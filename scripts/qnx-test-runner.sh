#!/usr/bin/env bash
set -euo pipefail

# Manifest-driven runner. This is the only script permitted to deploy/run the
# manifest-listed QNX ELF tests on 192.168.122.63.
TARGET_HOST="192.168.122.63"
TARGET_USER="root"
SSH_KEY="${QNX_TEST_SSH_KEY:-$HOME/.ssh/qnx_test_ed25519}"
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PROJECT_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)
MANIFEST="${QNX_TEST_MANIFEST:-$PROJECT_ROOT/tests/qnx-test-manifest.json}"
RESULTS_DIR="${QNX_TEST_RESULTS_DIR:-$PROJECT_ROOT/test-results}"
REMOTE_DIR="/tmp/intrinsic-qnx-tests"
TIMEOUT_SECONDS="${QNX_TEST_TIMEOUT_SECONDS:-120}"
MAX_ATTEMPTS=3
SSH_OPTIONS=(-i "$SSH_KEY" -o BatchMode=yes -o ConnectTimeout=10)

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
[[ -f "$MANIFEST" ]] || fail "manifest not found: $MANIFEST"
[[ -r "$SSH_KEY" ]] || fail "SSH key is not readable: $SSH_KEY"
[[ "$TIMEOUT_SECONDS" =~ ^[1-9][0-9]*$ ]] || fail "timeout must be a positive integer"
command -v jq >/dev/null || fail "jq is required"
command -v file >/dev/null || fail "file is required"
mkdir -p "$RESULTS_DIR"

jq -e '.schema_version == 2 and .target.host == "192.168.122.63" and .target.architecture == "x86_64" and (.tests | length > 0)' "$MANIFEST" >/dev/null || fail "invalid manifest target/schema"
mapfile -t TESTS < <(jq -r '.tests[] | [.path,.remote_name,.sha256,.mode,(.expected_gtest_tests // 0 | tostring),((.expected_status // {}) | tojson)] | @tsv' "$MANIFEST")
[[ "${#TESTS[@]}" -gt 0 ]] || fail "manifest has no tests"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$RESULTS_DIR/qnx_tests_${TIMESTAMP}.log"
REMOTE="$TARGET_USER@$TARGET_HOST"
{
  printf 'QNX manifest test run\nTarget: %s\nManifest: %s\nTimeout: %ss\n' "$TARGET_HOST" "$MANIFEST" "$TIMEOUT_SECONDS"
  printf 'Manifest SHA256: '; sha256sum "$MANIFEST" | cut -d' ' -f1
} | tee "$LOG_FILE"

# Validate every artifact locally before any deployment.
for row in "${TESTS[@]}"; do
  IFS=$'\t' read -r rel remote_name expected_sha mode expected_count expected_status <<<"$row"
  [[ "$rel" != /* && "$rel" != *..* ]] || fail "manifest path is unsafe: $rel"
  binary="$PROJECT_ROOT/$rel"
  resolved=$(realpath -e -- "$binary") || fail "artifact does not exist: $rel"
  approved=0
  for output_root in intrinsic-core/bazel-bin build/m10-probe-output/execroot/_main/bazel-out/k8-opt/bin build/m8-ipc-output/execroot/_main/bazel-out/k8-opt/bin build/omts-demo-output/execroot/_main/bazel-out/k8-opt/bin; do
    root=$(realpath -e -- "$PROJECT_ROOT/$output_root") || continue
    [[ "$resolved" == "$root/"* ]] && approved=1
  done
  (( approved == 1 )) || fail "artifact escapes an approved Bazel output tree: $rel"
  [[ -f "$resolved" && ! -L "$resolved" && -x "$resolved" ]] || fail "artifact is not a regular executable: $rel"
  [[ "$remote_name" =~ ^[A-Za-z0-9._-]+$ ]] || fail "unsafe remote name: $remote_name"
  [[ "$expected_sha" =~ ^[0-9a-f]{64}$ ]] || fail "invalid checksum: $rel"
  case "$mode" in
    gtest) [[ "$expected_count" =~ ^[1-9][0-9]*$ ]] || fail "invalid expected test count: $rel" ;;
    json_probe)
      [[ "$expected_status" != "{}" ]] || fail "json_probe has no expected status map: $rel"
      jq -e 'type == "object" and (to_entries | all(.[]; (.key | test("^[A-Za-z0-9._-]+$")) and (.value | type == "array" and length > 0 and all(.[]; type == "string"))))' <<<"$expected_status" >/dev/null || fail "invalid expected status map: $rel"
      ;;
    *) fail "unsupported manifest mode for $rel: $mode" ;;
  esac
  file_output=$(file -b -- "$resolved")
  [[ "$file_output" == *"ELF 64-bit"* && "$file_output" == *"x86-64"* && "$file_output" == *"executable"* ]] || fail "not an x86-64 QNX ELF executable: $rel ($file_output)"
  actual_sha=$(sha256sum "$resolved" | cut -d' ' -f1)
  [[ "$actual_sha" == "$expected_sha" ]] || fail "checksum mismatch for $rel"
done

# The remote commands are fixed and contain no user-controlled shell text.
ssh "${SSH_OPTIONS[@]}" "$REMOTE" "mkdir -p '$REMOTE_DIR'" >>"$LOG_FILE" 2>&1 || fail "could not prepare dedicated target directory"
for row in "${TESTS[@]}"; do
  IFS=$'\t' read -r rel remote_name _ _ _ _ <<<"$row"
  deploy_binary=$(realpath -e -- "$PROJECT_ROOT/$rel") || fail "artifact does not exist: $rel"
  scp "${SSH_OPTIONS[@]}" "$deploy_binary" "$REMOTE:$REMOTE_DIR/$remote_name" >>"$LOG_FILE" 2>&1 || fail "deployment failed: $rel"
done

for attempt in $(seq 1 "$MAX_ATTEMPTS"); do
  printf '\nAttempt %d/%d\n' "$attempt" "$MAX_ATTEMPTS" | tee -a "$LOG_FILE"
  run_failed=0
  for row in "${TESTS[@]}"; do
    IFS=$'\t' read -r _ remote_name _ mode expected_count expected_status <<<"$row"
    test_log="$RESULTS_DIR/${TIMESTAMP}_${remote_name}_attempt${attempt}.log"
    set +e
    if [[ "$mode" == gtest ]]; then
      timeout --signal=KILL "$TIMEOUT_SECONDS" ssh "${SSH_OPTIONS[@]}" "$REMOTE" "cd '$REMOTE_DIR' && './$remote_name' --gtest_color=no" >"$test_log" 2>&1
    else
      timeout --signal=KILL "$TIMEOUT_SECONDS" ssh "${SSH_OPTIONS[@]}" "$REMOTE" "cd '$REMOTE_DIR' && './$remote_name'" >"$test_log" 2>&1
    fi
    exit_code=$?
    set -e
    cat "$test_log" >>"$LOG_FILE"
    if (( exit_code == 124 || exit_code == 137 )); then
      printf 'TIMEOUT: %s\n' "$remote_name" | tee -a "$LOG_FILE"; run_failed=1; continue
    elif (( exit_code != 0 )); then
      printf 'RUNTIME_FAILURE: %s (exit %d)\n' "$remote_name" "$exit_code" | tee -a "$LOG_FILE"; run_failed=1; continue
    fi
    if [[ "$mode" == gtest ]]; then
      passed=$(grep -Eo '\[  PASSED  \] [0-9]+ tests?\.' "$test_log" | tail -1 || true)
      [[ "$passed" == "[  PASSED  ] $expected_count tests." || "$passed" == "[  PASSED  ] $expected_count test." ]] || {
        printf 'ASSERTION_FAILURE: %s (expected %s)\n' "$remote_name" "$expected_count" | tee -a "$LOG_FILE"; run_failed=1;
      }
    else
      # Validate every output line and require exactly the approved probe/status map.
      jq -s -e --argjson expected "$expected_status" 'length > 0 and all(.[]; type == "object" and (.probe | type == "string") and (.status | type == "string") and (.status as $s | $expected[.probe] | type == "array" and index($s) != null)) and (map(.probe) | sort) == ($expected | keys | sort)' "$test_log" >/dev/null || {
        printf 'ASSERTION_FAILURE: %s (invalid JSON probe output/status map)\n' "$remote_name" | tee -a "$LOG_FILE"; run_failed=1;
      }
    fi
  done
  (( run_failed == 0 )) && { printf 'RESULT: PASSED\nLog: %s\n' "$LOG_FILE"; exit 0; }
  (( attempt < MAX_ATTEMPTS )) && sleep 1
done
printf 'RESULT: FAILED after %d attempts\nLog: %s\n' "$MAX_ATTEMPTS" "$LOG_FILE" >&2
exit 1
