#!/usr/bin/env bash
set -euo pipefail

TARGET="root@192.168.122.63"
SSH_KEY="$HOME/.ssh/qnx_test_ed25519"
SCRIPT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PROJECT_ROOT=$(cd -- "$SCRIPT_DIR/.." && pwd)
BINARY="$PROJECT_ROOT/intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep/shared_memory_lockstep_test"
REMOTE_BINARY="shared_memory_lockstep_test"
RESULTS_DIR="$PROJECT_ROOT/test-results"
mkdir -p "$RESULTS_DIR"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
LOG_FILE="$RESULTS_DIR/lockstep_${TIMESTAMP}.log"
SSH_OPTIONS=(-i "$SSH_KEY" -o BatchMode=yes -o ConnectTimeout=10)

echo "=================================="
echo " QNX Shared Memory Lockstep Test"
echo "=================================="
if [ ! -f "$BINARY" ]; then
    echo "ERROR: Binary not found:"
    echo "$BINARY"
    exit 1
fi
file "$BINARY"
echo
echo "[1/3] Copying binary to QNX..."
COPY_LOG=$(mktemp)
trap 'rm -f "$COPY_LOG"' EXIT
set +e
scp "${SSH_OPTIONS[@]}" "$BINARY" "$TARGET:$REMOTE_BINARY" >"$COPY_LOG" 2>&1
COPY_EXIT=$?
set -e
if [ "$COPY_EXIT" -ne 0 ]; then
    cat "$COPY_LOG" >&2
    if grep -qi 'No space left on device' "$COPY_LOG"; then
        echo "WARNING: target has no space; continuing with the existing remote binary." >&2
    else
        echo "ERROR: binary deployment failed; refusing to run a possibly stale binary." >&2
        exit "$COPY_EXIT"
    fi
fi
echo
echo "[2/3] Executing test on QNX..."
set +e
ssh "${SSH_OPTIONS[@]}" "$TARGET" "./$REMOTE_BINARY" >"$LOG_FILE" 2>&1
EXIT_CODE=$?
set -e
echo
echo "[3/3] Test results:"
cat "$LOG_FILE"
echo
echo "=================================="
echo " Exit code: $EXIT_CODE"
echo " Log: $LOG_FILE"
echo "=================================="
if [ "$EXIT_CODE" -eq 0 ] && grep -q '\[  PASSED  \] 4 tests' "$LOG_FILE"; then
    echo "RESULT: PASSED"
else
    echo "RESULT: FAILED OR INCOMPLETE"
    exit 1
fi
