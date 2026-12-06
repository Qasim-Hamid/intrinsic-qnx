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
# Only two manifests are approved (developer decision 2026-12-06): the full manifest and the small UR-integration manifest.
case "$(realpath -m -- "$MANIFEST")" in
  "$PROJECT_ROOT/tests/qnx-test-manifest.json"|"$PROJECT_ROOT/tests/qnx-test-manifest-ur.json") ;;
  *) echo "ERROR: manifest is not an approved manifest: $MANIFEST" >&2; exit 2 ;;
esac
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
mapfile -t TESTS < <(jq -r '.tests[] | [.path,.remote_name,.sha256,.mode,(.expected_gtest_tests // 0 | tostring),((.expected_status // {}) | tojson),((.preload_probe // .demo_probe // {}) | tojson)] | @tsv' "$MANIFEST")
[[ "${#TESTS[@]}" -gt 0 ]] || fail "manifest has no tests"

TIMESTAMP=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$RESULTS_DIR/qnx_tests_${TIMESTAMP}.log"
REMOTE="$TARGET_USER@$TARGET_HOST"
{
  printf 'QNX manifest test run\nTarget: %s\nManifest: %s\nTimeout: %ss\n' "$TARGET_HOST" "$MANIFEST" "$TIMEOUT_SECONDS"
  printf 'Manifest SHA256: '; sha256sum "$MANIFEST" | cut -d' ' -f1
} | tee "$LOG_FILE"

# Validate every artifact locally before any deployment.
# check_shared_object REL SHA: an approved, pinned x86-64 QNX shared object (preload_probe only).
check_shared_object() {
  local rel=$1 sha=$2 resolved root ok=0 fo
  [[ "$rel" != /* && "$rel" != *..* ]] || fail "manifest path is unsafe: $rel"
  resolved=$(realpath -e -- "$PROJECT_ROOT/$rel") || fail "artifact does not exist: $rel"
  root=$(realpath -e -- "$PROJECT_ROOT/build/rtmalloc") || fail "approved root missing: build/rtmalloc"
  [[ "$resolved" == "$root/"* ]] || fail "shared object escapes build/rtmalloc: $rel"
  [[ -f "$resolved" && ! -L "$resolved" ]] || fail "shared object is not a regular file: $rel"
  [[ "$sha" =~ ^[0-9a-f]{64}$ ]] || fail "invalid checksum: $rel"
  fo=$(file -b -- "$resolved")
  [[ "$fo" == *"ELF 64-bit"* && "$fo" == *"x86-64"* && "$fo" == *"shared object"* ]] || fail "not an x86-64 shared object: $rel ($fo)"
  [[ "$(sha256sum "$resolved" | cut -d' ' -f1)" == "$sha" ]] || fail "checksum mismatch for $rel"
}

# check_demo_file REL SHA KIND: a pinned file under build/m19-tending or build/rtmalloc (demo_probe only).
check_demo_file() {
  local rel=$1 sha=$2 kind=$3 resolved root r proj ok=0 fo
  [[ "$rel" != /* && "$rel" != *..* ]] || fail "manifest path is unsafe: $rel"
  resolved=$(realpath -e -- "$PROJECT_ROOT/$rel") || fail "artifact does not exist: $rel"
  proj=$(realpath -e -- "$PROJECT_ROOT")
  for r in build/m19-tending build/rtmalloc; do
    root=$(realpath -e -- "$PROJECT_ROOT/$r") || continue
    [[ "$root" == "$proj/"* && "$resolved" == "$root/"* ]] && ok=1
  done
  (( ok == 1 )) || fail "demo file escapes approved directories: $rel"
  [[ -f "$resolved" ]] || fail "demo file is not a regular file: $rel"
  [[ "$sha" =~ ^[0-9a-f]{64}$ ]] || fail "invalid checksum: $rel"
  fo=$(file -b -- "$resolved")
  case "$kind" in
    exec) [[ "$fo" == *"ELF 64-bit"* && "$fo" == *"x86-64"* && "$fo" == *"executable"* ]] || fail "not an x86-64 executable: $rel" ;;
    lib) [[ "$fo" == *"ELF 64-bit"* && "$fo" == *"x86-64"* && "$fo" == *"shared object"* ]] || fail "not an x86-64 shared object: $rel" ;;
    data) (( $(stat -c %s -- "$resolved") <= 16777216 )) || fail "data file too large: $rel" ;;
    *) fail "unknown demo file kind: $kind" ;;
  esac
  [[ "$(sha256sum "$resolved" | cut -d' ' -f1)" == "$sha" ]] || fail "checksum mismatch for $rel"
}

# build_demo_script DEMO_JSON CLIENT_BINARY: prints the fixed remote /bin/sh script for a demo_probe entry.
# Every value interpolated below was validated against a strict allowlist and is shell-quoted with jq @sh.
build_demo_script() {
  local d=$1 cbin=$2 i count pre
  pre=$(jq -r '.preload // ""' <<<"$d")
  printf '#!/bin/sh\nD=%s\n' "$(jq -rn --arg d "$REMOTE_DIR" '$d|@sh')"
  cat <<'EOS'
cd "$D" || exit 90
LD_LIBRARY_PATH="$D"; export LD_LIBRARY_PATH
PIDS=""; RC=0; NAMES=""; REPORTS=""; CP=""; FAULT_NAME=""; FAULT_SIG=""
fail_rc() { [ "$RC" -eq 0 ] && RC=$1; return 0; }
# Remove processes left by an earlier attempt whose session was cut (only if the pid still runs our binary).
if [ -f "$D/demo.pids" ]; then
  while read -r sp sb; do
    pidin -p "$sp" 2>/dev/null | grep -F -e "$sb" >/dev/null && kill -KILL "$sp" 2>/dev/null
  done < "$D/demo.pids"
  rm -f "$D/demo.pids"
  sleep 2
fi
stop_all() {
  for e in $PIDS; do
    p=${e%%:*}; n=${e#*:}
    [ -n "$FAULT_NAME" ] && { echo "RUNNER: thread states of $n before shutdown"; pidin -p "$p" 2>&1 | head -40; }
    if [ "$n" = "$FAULT_NAME" ]; then
      [ "$FAULT_SIG" = STOP ] && kill -CONT "$p" 2>/dev/null
    else
      kill -0 "$p" 2>/dev/null || { echo "RUNNER: $n was not running at shutdown"; fail_rc 94; }
    fi
    kill -TERM "$p" 2>/dev/null
    ( sleep 25 >/dev/null 2>&1; kill -KILL "$p" 2>/dev/null ) >/dev/null 2>&1 </dev/null &
    wd=$!
    wait "$p" 2>/dev/null; st=$?
    kill "$wd" 2>/dev/null
    echo "RUNNER: $n exit status $st"
    if [ "$st" -ge 128 ] && [ "$st" -ne 143 ] && [ "$n" != "$FAULT_NAME" ]; then fail_rc 94; fi
  done
  PIDS=""
}
dump() {
  for n in $NAMES; do echo; echo "===== $n ====="; cat "$D/$n.log" 2>/dev/null; done
  for r in $REPORTS; do echo; echo "===== ${r%%:*}.report ====="; cat "$D/${r#*:}" 2>/dev/null; done
  [ -n "$FAULT_NAME" ] && { echo; echo "===== fault ====="; cat "$D/fault.log" 2>/dev/null; }
  echo
}
finish() {
  trap '' HUP TERM INT
  [ -n "$CP" ] && kill -KILL "$CP" 2>/dev/null
  stop_all
  dump
  rm -f "$D/demo.pids"
  exit "$RC"
}
trap 'fail_rc 96; finish' HUP TERM INT
wait_ready() {
  i=0
  while ! grep -qF -e "$2" "$D/$1.log" 2>/dev/null; do
    kill -0 "$3" 2>/dev/null || { echo "RUNNER: $1 exited before ready"; return 92; }
    i=$((i+1))
    [ "$i" -ge "$4" ] && { echo "RUNNER: $1 not ready after $4 s"; return 93; }
    sleep 1
  done
  return 0
}
EOS
  count=$(jq '.services | length' <<<"$d")
  for ((i = 0; i < count; i++)); do
    jq -r --argjson i "$i" --arg dir "$REMOTE_DIR" --arg pre "$pre" '
      .services[$i] as $s
      | ("rm -f \"$D/" + $s.name + ".log\"" + (if $s.report then " \"$D/" + $s.report + "\"" else "" end)),
        ("env" + (if $s.preload then " LD_PRELOAD=\"$D/" + $pre + "\"" else "" end)
          + (if $s.report then " RTMALLOC_REPORT=\"$D/" + $s.report + "\"" else "" end)
          + " \"$D/" + $s.binary + "\""
          + ([$s.args[] | gsub("@DIR@"; $dir) | " " + @sh] | join(""))
          + " > \"$D/" + $s.name + ".log\" 2>&1 &"),
        ("P=$!; PIDS=\"$P:" + $s.name + " $PIDS\"; NAMES=\"$NAMES " + $s.name + "\"; P_" + $s.name + "=$P; echo \"$P " + $s.binary + "\" >> \"$D/demo.pids\""
          + (if $s.report then "; REPORTS=\"$REPORTS " + $s.name + ":" + $s.report + "\"" else "" end)),
        ("wait_ready " + $s.name + " " + ($s.ready | @sh) + " \"$P\" " + ($s.ready_timeout | tostring) + " || { RC=$?; finish; }")
    ' <<<"$d"
  done
  if jq -e '.fault' >/dev/null <<<"$d"; then
    jq -r '.fault as $f
      | "rm -f \"$D/fault.log\"",
        "FAULT_NAME=" + ($f.service | @sh) + "; FAULT_SIG=" + ($f.signal | @sh),
        "( sleep " + ($f.after_seconds | tostring) + " >/dev/null 2>&1; echo \"fault: SIG" + $f.signal + " sent to " + $f.service + "\" >> \"$D/fault.log\"; kill -" + $f.signal + " \"$P_" + $f.service + "\" 2>/dev/null ) >/dev/null 2>&1 </dev/null &"
    ' <<<"$d"
  fi
  if jq -e '.client' >/dev/null <<<"$d"; then
    jq -r --arg bin "$cbin" --arg dir "$REMOTE_DIR" '
      .client as $c
      | "rm -f \"$D/client.log\"",
        ("\"$D/" + $bin + "\"" + ([$c.args[] | gsub("@DIR@"; $dir) | " " + @sh] | join("")) + " > \"$D/client.log\" 2>&1 &"),
        "CP=$!; NAMES=\"$NAMES client\"",
        ("( sleep " + (($c.timeout_seconds // 120) | tostring) + " >/dev/null 2>&1; kill -KILL \"$CP\" 2>/dev/null ) >/dev/null 2>&1 </dev/null &"),
        "WD=$!",
        "wait \"$CP\"; CRC=$?",
        "kill \"$WD\" 2>/dev/null",
        "CP=\"\"",
        "[ \"$CRC\" -eq 0 ] || { echo \"RUNNER: client exit $CRC\"; fail_rc 95; }"
    ' <<<"$d"
  fi
  jq -r '(.idle_seconds // 0) | if . > 0 then "sleep " + tostring else empty end' <<<"$d"
  echo 'finish'
}

# demo_section LOG NAME: prints the lines of one "===== NAME =====" section of a demo log.
demo_section() { awk -v n="===== $2 =====" '$0 == n {f = 1; next} /^===== / {f = 0} f' "$1"; }

for row in "${TESTS[@]}"; do
  IFS=$'\t' read -r rel remote_name expected_sha mode expected_count expected_status extra <<<"$row"
  [[ "$rel" != /* && "$rel" != *..* ]] || fail "manifest path is unsafe: $rel"
  binary="$PROJECT_ROOT/$rel"
  resolved=$(realpath -e -- "$binary") || fail "artifact does not exist: $rel"
  approved=0
  for output_root in intrinsic-core/bazel-bin build/m10-probe-output/execroot/_main/bazel-out/k8-opt/bin build/m8-ipc-output/execroot/_main/bazel-out/k8-opt/bin build/omts-demo-output/execroot/_main/bazel-out/k8-opt/bin build/rtmalloc build/m19-tending; do
    root=$(realpath -e -- "$PROJECT_ROOT/$output_root") || continue
    [[ "$resolved" == "$root/"* ]] && approved=1
  done
  (( approved == 1 )) || fail "artifact escapes an approved Bazel output tree: $rel"
  [[ -f "$resolved" && ! -L "$resolved" && -x "$resolved" ]] || fail "artifact is not a regular executable: $rel"
  [[ "$remote_name" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || fail "unsafe remote name: $remote_name"
  [[ "$expected_sha" =~ ^[0-9a-f]{64}$ ]] || fail "invalid checksum: $rel"
  case "$mode" in
    gtest) [[ "$expected_count" =~ ^[1-9][0-9]*$ ]] || fail "invalid expected test count: $rel" ;;
    json_probe)
      [[ "$expected_status" != "{}" ]] || fail "json_probe has no expected status map: $rel"
      jq -e 'type == "object" and (to_entries | all(.[]; (.key | test("^[A-Za-z0-9._-]+$")) and (.value | type == "array" and length > 0 and all(.[]; type == "string"))))' <<<"$expected_status" >/dev/null || fail "invalid expected status map: $rel"
      ;;
    preload_probe)
      # Fixed command shape: env LD_LIBRARY_PATH='$REMOTE_DIR' LD_PRELOAD=./<so> <approved env> ./<test>
      jq -e '
        def name: type == "string" and test("^[A-Za-z0-9][A-Za-z0-9._-]*$");
        def file: type == "object" and (.path | type == "string") and (.remote_name | name) and (.sha256 | type == "string");
        (keys - ["preload","support_libs","env","expected_output","forbidden_output"]) == []
        and (.preload | file)
        and ((.support_libs // []) | type == "array" and all(.[]; file))
        and ((.env // {}) | type == "object" and all(to_entries[]; (.key | test("^RTMALLOC_[A-Z0-9_]+$")) and (.value | type == "string" and test("^[A-Za-z0-9._-]+$"))))
        and ((.expected_output // []) | type == "array" and length > 0 and all(.[]; type == "string" and length > 0 and length < 200 and (test("[\u0001-\u001f]") | not)))
        and ((.forbidden_output // []) | type == "array" and all(.[]; type == "string" and length > 0 and length < 200 and (test("[\u0001-\u001f]") | not)))
      ' <<<"$extra" >/dev/null || fail "invalid preload_probe definition: $rel"
      check_shared_object "$(jq -r '.preload.path' <<<"$extra")" "$(jq -r '.preload.sha256' <<<"$extra")"
      while IFS=$'\t' read -r lp ls; do check_shared_object "$lp" "$ls"; done < <(jq -r '(.support_libs // [])[] | [.path,.sha256] | @tsv' <<<"$extra")
      ;;
    demo_probe)
      # Fixed remote script generated by build_demo_script; see docs/automated-testing.md.
      jq -e '
        def nl: contains("\n") | not;
        def name: type == "string" and test("^[A-Za-z0-9][A-Za-z0-9._-]*$") and nl;
        def tok: type == "string" and test("^[A-Za-z0-9._=/:@-]+$") and nl;
        def txt: type == "string" and length > 0 and length < 120 and test("^[A-Za-z0-9 ._:,()=/-]+$") and nl and (test("^-") | not);
        def chk: type == "string" and length > 0 and length < 200 and (test("[\u0001-\u001f]") | not) and (contains("\\") | not);
        def secs($max): type == "number" and . >= 0 and . <= $max and . == floor;
        (keys - ["timeout_seconds","files","preload","services","client","idle_seconds","fault","expected_output","forbidden_output"]) == []
        and (.timeout_seconds | secs(1800) and . > 0)
        and (.files | type == "array" and length > 0 and all(.[]; type == "object" and (.path | type == "string") and (.remote_name | name) and (.sha256 | type == "string") and (.kind | IN("exec","lib","data"))))
        and ((.preload // "") as $p | $p == "" or ([.files[] | select(.kind == "lib" and .remote_name == $p)] | length == 1))
        and ([.files[] | select(.kind == "exec") | .remote_name] as $ex | [.files[].remote_name] as $fn
             | (.services | type == "array" and length >= 0 and all(.[];
                 (.name | type == "string" and test("^[a-z][a-z0-9_]*$") and . != "client" and nl)
                 and (.binary as $b | any($ex[]; . == $b))
                 and ((.name + ".log") as $lg | any($fn[]; . == $lg) | not)
                 and (.args | type == "array" and all(.[]; tok))
                 and (.preload | type == "boolean")
                 and ((.report // "rt_a.txt") | type == "string" and test("^rt_[a-z0-9_]+[.]txt$") and (. as $r | any($fn[]; . == $r) | not))
                 and (.ready | txt) and (.ready_timeout | secs(180) and . >= 1))))
        and ((.services | map(.name) | length) == (.services | map(.name) | unique | length))
        and (([.services[] | select(.preload)] | length) == 0 or (.preload // "") != "")
        and ((.client // {args: []}) | (.args | type == "array" and all(.[]; tok)) and ((.timeout_seconds // 1) | secs(900) and . >= 1))
        and ((.idle_seconds // 0) | secs(120))
        and ([.services[].name] as $sn | (.fault // null) | . == null or ((keys - ["service","after_seconds","signal"]) == [] and (.signal | IN("KILL","STOP")) and (.after_seconds | secs(120) and . >= 1) and (.service as $s | any($sn[]; . == $s))))
        and ((.expected_output // {}) | length > 0)
        and ([.services[].name, "client"] + (if .fault then ["fault"] else [] end) + [.services[] | select(.report) | .name + ".report"]) as $keys
        | all(((.expected_output // {}), (.forbidden_output // {})) | to_entries[]; (.key as $k | any($keys[]; . == $k)) and (.value | type == "array" and all(.[]; chk)))
        and (.timeout_seconds >= ([.services[].ready_timeout] | add) + ((.client.timeout_seconds) // 0) + (.idle_seconds // 0) + 25 * (.services | length) + 30)
      ' <<<"$extra" >/dev/null || fail "invalid demo_probe definition (schema, section keys or time budget): $rel"
      while IFS=$'\t' read -r xp xs xk; do check_demo_file "$xp" "$xs" "$xk"; done < <(jq -r '.files[] | [.path,.sha256,.kind] | @tsv' <<<"$extra")
      ;;
    *) fail "unsupported manifest mode for $rel: $mode" ;;
  esac
  file_output=$(file -b -- "$resolved")
  [[ "$file_output" == *"ELF 64-bit"* && "$file_output" == *"x86-64"* && "$file_output" == *"executable"* ]] || fail "not an x86-64 QNX ELF executable: $rel ($file_output)"
  actual_sha=$(sha256sum "$resolved" | cut -d' ' -f1)
  [[ "$actual_sha" == "$expected_sha" ]] || fail "checksum mismatch for $rel"
done

# A deployed name must always refer to the same file: nothing may overwrite another entry's binary.
jq -e '[ (.tests[] | [.remote_name, .sha256]),
          (.tests[] | .preload_probe // empty | ([.preload] + (.support_libs // []))[] | [.remote_name, .sha256]),
          (.tests[] | .demo_probe // empty | .files[] | [.remote_name, .sha256]) ]
        | (map(.[0]) | unique | length) == (unique | length)' "$MANIFEST" >/dev/null || fail "a remote name maps to more than one file in the manifest"

# The remote commands are fixed and contain no user-controlled shell text.
# Storage maintenance (developer-authorized 2026-12-06): the runner's own dedicated directory is emptied before
# each run (except demo.pids, needed to clean up stale demo processes) so earlier deployments cannot fill the disk.
ssh "${SSH_OPTIONS[@]}" "$REMOTE" "mkdir -p '$REMOTE_DIR' && for f in '$REMOTE_DIR'/*; do case \"\$f\" in */demo.pids|'$REMOTE_DIR'/\\*) ;; *) rm -rf \"\$f\" ;; esac; done; df -h '$REMOTE_DIR' | tail -1" >>"$LOG_FILE" 2>&1 || fail "could not prepare dedicated target directory"
declare -A DEPLOYED=()
deploy_file() {
  local rel=$1 name=$2 sha=$3 f
  [[ -z "${DEPLOYED[$name]:-}" ]] || return 0
  f=$(realpath -e -- "$PROJECT_ROOT/$rel") || fail "artifact does not exist: $rel"
  [[ "$(sha256sum "$f" | cut -d' ' -f1)" == "$sha" ]] || fail "checksum changed before deployment: $rel"
  scp "${SSH_OPTIONS[@]}" "$f" "$REMOTE:$REMOTE_DIR/$name" >>"$LOG_FILE" 2>&1 || fail "deployment failed: $rel"
  DEPLOYED[$name]=1
}
for row in "${TESTS[@]}"; do
  IFS=$'\t' read -r rel remote_name dsha mode _ _ extra <<<"$row"
  deploy_file "$rel" "$remote_name" "$dsha"
  case "$mode" in
    preload_probe) while IFS=$'\t' read -r xp xn xs; do deploy_file "$xp" "$xn" "$xs"; done < <(jq -r '[.preload] + (.support_libs // []) | .[] | [.path,.remote_name,.sha256] | @tsv' <<<"$extra") ;;
    demo_probe) while IFS=$'\t' read -r xp xn xs; do deploy_file "$xp" "$xn" "$xs"; done < <(jq -r '.files[] | [.path,.remote_name,.sha256] | @tsv' <<<"$extra") ;;
  esac
done

for attempt in $(seq 1 "$MAX_ATTEMPTS"); do
  printf '\nAttempt %d/%d\n' "$attempt" "$MAX_ATTEMPTS" | tee -a "$LOG_FILE"
  run_failed=0
  for row in "${TESTS[@]}"; do
    IFS=$'\t' read -r _ remote_name _ mode expected_count expected_status extra <<<"$row"
    test_log="$RESULTS_DIR/${TIMESTAMP}_${remote_name}_attempt${attempt}.log"
    set +e
    if [[ "$mode" == gtest ]]; then
      timeout --signal=KILL "$TIMEOUT_SECONDS" ssh "${SSH_OPTIONS[@]}" "$REMOTE" "cd '$REMOTE_DIR' && './$remote_name' --gtest_color=no" >"$test_log" 2>&1
    elif [[ "$mode" == preload_probe ]]; then
      # Every value below was validated against ^[A-Za-z0-9._-]+$ before deployment.
      env_words=""
      while IFS=$'\t' read -r ek ev; do env_words+=" $ek='$ev'"; done < <(jq -r '(.env // {}) | to_entries[] | [.key,.value] | @tsv' <<<"$extra")
      preload_name=$(jq -r '.preload.remote_name' <<<"$extra")
      timeout --signal=KILL "$TIMEOUT_SECONDS" ssh "${SSH_OPTIONS[@]}" "$REMOTE" "cd '$REMOTE_DIR' && env LD_LIBRARY_PATH='$REMOTE_DIR' LD_PRELOAD='$REMOTE_DIR/$preload_name'$env_words './$remote_name'" >"$test_log" 2>&1
    elif [[ "$mode" == demo_probe ]]; then
      # Fixed generated script; only validated, @sh-quoted manifest values appear in it.
      demo_script="$RESULTS_DIR/${TIMESTAMP}_${remote_name}_demo.sh"
      build_demo_script "$extra" "$remote_name" >"$demo_script" && \
        [[ "$(tail -n 1 "$demo_script")" == finish ]] && \
        demo_timeout=$(jq -er '.timeout_seconds' <<<"$extra") && \
        scp "${SSH_OPTIONS[@]}" "$demo_script" "$REMOTE:$REMOTE_DIR/demo_${remote_name}.sh" >"$test_log" 2>&1 && \
        timeout --signal=KILL "$((demo_timeout + 30))" ssh "${SSH_OPTIONS[@]}" "$REMOTE" "cd '$REMOTE_DIR' && sh './demo_${remote_name}.sh'" >>"$test_log" 2>&1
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
    elif [[ "$mode" == preload_probe ]]; then
      while IFS= read -r want; do
        grep -qF -- "$want" "$test_log" || { printf 'ASSERTION_FAILURE: %s (missing output: %s)\n' "$remote_name" "$want" | tee -a "$LOG_FILE"; run_failed=1; }
      done < <(jq -r '.expected_output[]' <<<"$extra")
      while IFS= read -r bad; do
        ! grep -qF -- "$bad" "$test_log" || { printf 'ASSERTION_FAILURE: %s (forbidden output present: %s)\n' "$remote_name" "$bad" | tee -a "$LOG_FILE"; run_failed=1; }
      done < <(jq -r '(.forbidden_output // [])[]' <<<"$extra")
    elif [[ "$mode" == demo_probe ]]; then
      while IFS=$'\t' read -r sect want; do
        demo_section "$test_log" "$sect" | grep -F -- "$want" >/dev/null || { printf 'ASSERTION_FAILURE: %s (section %s missing output: %s)\n' "$remote_name" "$sect" "$want" | tee -a "$LOG_FILE"; run_failed=1; }
      done < <(jq -r '(.expected_output // {}) | to_entries[] | .key as $k | .value[] | [$k, .] | @tsv' <<<"$extra")
      while IFS=$'\t' read -r sect bad; do
        ! demo_section "$test_log" "$sect" | grep -F -- "$bad" >/dev/null || { printf 'ASSERTION_FAILURE: %s (section %s forbidden output present: %s)\n' "$remote_name" "$sect" "$bad" | tee -a "$LOG_FILE"; run_failed=1; }
      done < <(jq -r '(.forbidden_output // {}) | to_entries[] | .key as $k | .value[] | [$k, .] | @tsv' <<<"$extra")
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
