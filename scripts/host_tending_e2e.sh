#!/bin/bash
# SUFFIX=_500hz selects the 500 Hz configs.
# Host (Linux) end-to-end run of the tending demo on the loopback module.
# Needs the five demo targets built for //intrinsic_sdk/bazel:linux_x86_64
# (bazel-bin must point at that build). Runs ICON non-realtime and skips
# mlockall, so it checks configuration and logic only, never timing or QNX.
ROOT=$(cd "$(dirname "$0")/.." && pwd)
B=$ROOT/intrinsic-core/bazel-bin
L=${LOG_DIR:-$ROOT/build/host-e2e}
mkdir -p "$L"
gcc -shared -fPIC -o "$L/nolock.so" "$ROOT/scripts/host_nolock.c" || exit 1
pids=()
cleanup() { for ((i=${#pids[@]}-1;i>=0;i--)); do kill -INT ${pids[i]} 2>/dev/null; sleep 3; done; sleep 2; for p in "${pids[@]}"; do kill -KILL $p 2>/dev/null; done; }
export LD_PRELOAD=$L/nolock.so
trap cleanup EXIT
rm -f $L/*.log
timeout -s KILL 200 $B/intrinsic_control/intrinsic/icon/control/services/qnx_world_server > $L/world.log 2>&1 & pids+=($!)
for i in $(seq 30); do grep -q 'World server ready' $L/world.log && break; sleep 1; done
grep -q 'World server ready' $L/world.log || { echo "world server not ready"; exit 1; }
timeout -s KILL 190 $B/intrinsic_control/intrinsic/icon/hardware_modules/loopback/loopback_hardware_module_main --module_config_file=$ROOT/scripts/qnx_loopback_module_tending${SUFFIX:-}.textproto --logger_connection_timeout=0s --grpc_server_port=50051 > $L/module.log 2>&1 & pids+=($!)
sleep 4
timeout -s KILL 180 $B/tests/qnx_workflow/qnx_icon_runtime --config_pbtxt_file=$ROOT/scripts/qnx_icon_tending${SUFFIX:-}.textproto --use_runtime_asset_fallback=false --non_realtime --icon_server_port=8128 > $L/icon.log 2>&1 & pids+=($!)
for i in $(seq 40); do ss -ltn | grep -q ':8128\b' && break; sleep 1; done
sleep 5
echo "== status"; timeout 40 $B/tests/qnx_workflow/qnx_tending_client --mode=status > $L/status.log 2>&1; echo "status rc=$?"; cat $L/status.log | tail -30
echo "== tend"; timeout 90 $B/tests/qnx_workflow/qnx_tending_client --mode=tend --cycles=2 > $L/tend.log 2>&1; echo "tend rc=$?"; tail -40 $L/tend.log
echo "== alive"; for p in "${pids[@]}"; do kill -0 $p 2>/dev/null && echo yes || echo NO; done
