# Manual QNX Target Testing

## Focused production application-layer runtime smoke

**Status:** MANUALLY TESTED - PASSED.

The user supplied QNX target output for:

```text
/tmp/intrinsic-qnx-tests/icon_in_process_runtime_smoke
```

reported one GoogleTest passing:

```text
IconInProcessRuntimeSmoke.ConstructsAndTearsDownApplicationLayerServer
```

This validates production `InProcessApplicationLayerServer`/`GrpcEnvelope` construction and teardown on QNX x86-64 through the approved runner. The same manifest run passed the proxy (2/2), reduced trajectory (1/1), and platform probe entries. Aggregate log: `test-results/qnx_tests_20261202_222053.log`.

## Milestone 12 full Session test

**Status:** MANUALLY TESTED - PASSED (human-provided).

The user supplied QNX target output for:

```text
/tmp/intrinsic-qnx-tests/session_test
```

reported 72 tests from 6 suites, with all 72 passing and 1 disabled test. This validates the full staged `cc_client::Session` test artifact on the reported QNX target. The controlled runner was separately blocked during deployment by target storage exhaustion, so this result is explicitly human-provided rather than runner-generated.

## Milestone 12 RTCL fake-session integration

**Status:** MANUALLY TESTED - PASSED.

The final cleaned QNX x86-64 artifact was executed through the approved manifest runner as `root` on target `192.168.122.63`:

```text
intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/testing/rtcl_controller_fake_session_test
```

All 60 `RtclControllerFakeSessionTest` cases passed. The same manifest run passed the two hardware-module proxy tests, the one reduced trajectory test, and the realtime/privilege probe. Aggregate log:

```text
test-results/qnx_tests_20261202_182942.log
```

This validates the staged in-process RTCL fake-session path and QNX stack-safe publish-output implementation. It does not validate the full production `RealtimeControlManager`/RTCL/Zenoh deployment graph.

## Milestone 12 operational status test

**Status:** MANUALLY TESTED - PASSED.

The human developer ran the cross-compiled QNX x86-64 artifact:

```text
intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/operational_status_test
```

All 19 `OperationalStatusTest` cases passed with exit status 0. This validates the operational-status conversion and formatting test suite on the reported QNX target. It does not validate the full `cc_client::Session` runtime, RTCL bridge, production ICON server, or target scheduling behavior.

## Milestone 10 realtime/privilege probe

**Status:** MANUALLY TESTED - PASSED with documented capability statuses.

The approved runner executed the probe on QNX 8.0.0 x86-64 as root. The latest manifest run was recorded in `test-results/qnx_tests_20261202_154456.log`, exited with status 0, and passed the probe plus the other manifest entries in one attempt. It reported:

```text
identity: PASS (QNX 8.0.0, x86pc, uid/euid 0)
cpu_count: PASS (2 online CPUs)
sched_get: PASS (SCHED_RR, priority 10)
sched_realtime_attempt: PASS (SCHED_FIFO, priority 1)
qnx_runmask: EXPECTED_UNSUPPORTED (errno 22)
rlimit_memlock: PASS (unlimited)
mlock/munlock: PASS
clock_monotonic: PASS (1 ms resolution)
malloc_guard: EXPECTED_UNSUPPORTED (QNX no-op implementation)
```

These results qualify the tested root/x86-64 target configuration. They do not claim CPU affinity enforcement, malloc-allocation enforcement, non-root privilege support, AArch64 support, or hard realtime determinism.


## Reduced OMTS-shaped QNX trajectory demo

**Status:** MANUALLY TESTED - PASSED.

Artifact:

```text
build/omts-demo-output/execroot/_main/bazel-out/k8-opt/bin/intrinsic_control/intrinsic/icon/hardware_modules/loopback/omts_shaped_joint_trajectory_test
```

The approved runner manually executed the x86-64 QNX ELF on target `192.168.122.63` and the single GoogleTest passed. It is a deterministic five-stage 3-DOF command-reflection demo (`home`, `approach`, `grasp`, `load`, `retract`) with zero noise, finite-difference velocity, stale-command rejection, and cleanup checks. It demonstrates the QNX loopback control boundary, not the full OMTS Python/Gazebo/ROS2/GPU deployment.

## Milestone 8 Stage 8.2 cross-process proxy integration

**Status:** BUILD PASSED - NOT RUNTIME TESTED.

Artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hal/hardware_module_proxy_process_test
```

The current artifact was manually transferred and run as `root` on target `192.168.122.63`. Both GoogleTests passed. Stage 8.3 reached MotionEnabled, applied the command, observed state publication, and cleaned up; Stage 8.2 passed descriptor transfer, proxy attachment, remote ReadStatus, cleanup, and shutdown. The test required bounded transition polling and cross-process metadata-aware assertions. The current artifact checksum is `17670b4186e613b2b68b7e6c53591d8b2618230bcfcc71bfec6ddc8ebabad23c`. The latest test-only fix polls remote ReadStatus until MotionEnabled under a bounded deadline, treats observed MotionEnabled as completion, and validates only the meaningful cross-process publication update count; the parent/child cycle domains are intentionally independent. Manually rerun both tests.

## Milestone 8 loopback joint command/state integration

**Status:** MANUALLY TESTED - PASSED.

Artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hardware_modules/loopback/loopback_joint_command_state_integration_test
```

The test is QNX x86-64 cross-compiled and was manually run as `root` on target `192.168.122.64`. It passed the command position reflection, repeated commands, deterministic velocity/acceleration state, strict stale/current-cycle behavior, state update metadata, and nonmutation after stale application checks. The single GoogleTest passed.

## Loopback hardware module test

**Status:** MANUALLY TESTED - PASSED.

Cross-compiled artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hardware_modules/loopback/loopback_hardware_module_test
```

The test uses the no-zenoh loopback test target and validates initialization, eight advertised interfaces including `icon_state`, activation, deactivation, and shutdown. The human manually transferred and ran the x86-64 QNX artifact as `root`; the single GoogleTest passed. The initial run failed because the test harness omitted the runtime-provided `icon_state` interface; the rebuilt test corrected that setup. This does not validate the zenoh-dependent production module executable.

## Production gRPC health smoke client

**Status:** MANUALLY TESTED - PASSED.

The QNX x86-64 client artifact was manually copied to a QNX target and run while the loopback production module listened on port `50051`:

```text
bazel-bin/tests/qnx_workflow/hardware_module_health_smoke_client
```

Observed output:

```text
state_code=3
message=Hardware module initialized successfully and is waiting for a connection by a realtime control service.
```

The client successfully completed the `intrinsic_proto.services.v1.ServiceState/GetState` RPC. This was manual testing on target `192.168.122.64`, not the controlled runner target; no claim is made about the runner target. The returned state code is recorded as observed and is not reinterpreted here.

## Production lifecycle gRPC smoke client

**Status:** MANUALLY TESTED - PASSED.

Artifact:

```text
bazel-bin/tests/qnx_workflow/hardware_module_lifecycle_smoke_client
```

Manual target output on `192.168.122.64`:

```text
initial state_code=3
Enable ok=1 code=0 message=
after_enable state_code=3
Disable ok=0 code=14 message=Cannot disable hardware module directly. They are disabled automatically when an error is detected.
after_disable state_code=3
```

The expected `Disable` rejection was observed and the module remained available afterward. This validates the ServiceState lifecycle RPC behavior for the current standalone configuration.

The same target was then started with realtime mode enabled, `--realtime_core=0`, and `disable_malloc_guard: false`. It reached `Hardware Module Runtime started` and `gRPC server started on port 50051`. QNX reported CPU affinity as unsupported but continued without pinning, as designed. This manually validates the realtime startup path on target `192.168.122.64`; CPU affinity enforcement itself remains unvalidated.

## ICON BinaryFutex Milestone 5

**Status:** MANUALLY TESTED - PASSED.

Fresh human target results for the fork-before-server artifact: all five standalone tests and all three process tests passed. The expected socket retry occurred while the parent started the server and took approximately one second. No shared-memory cleanup warnings were emitted. General callers must still ensure external mappings are quiescent before manager teardown; this test explicitly cleans its child mappings.

Cross-compiled x86-64 artifacts:

```text
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/binary_futex_test
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/binary_futex_process_test
```

Human target procedure:

1. Transfer both artifacts to an x86-64 QNX 8.0 target with the required shared libraries. Run as a user permitted to create/lock shared memory (the prior manager evidence required `root`; privilege requirements must be confirmed manually).
2. Run `binary_futex_test` and record all test names, statuses, and exit code. Confirm post/try-wait, notification, timeout, close wakeup, and process-shared attribute tests.
3. Run `binary_futex_process_test`. Confirm descriptor transfer, 20 cross-process request/response rounds, and the final response timeout (`DeadlineExceeded`).
4. Confirm `CloseWakesChildAcrossProcesses`: the child blocks in `WaitFor`, the parent calls `Close`, the child reports/observes `Aborted`, exits successfully, and the parent reaps it before shared-memory manager/server teardown.
5. Repeat the process test several times. Check diagnostics for child failures and verify no orphan child, segment-cleanup-while-used, or teardown warnings remain. The child explicitly releases descriptor mappings before `_exit`; it intentionally does not destroy inherited manager/server objects after fork because the server owns parent threads. Any remaining warning indicates an external mapping/lifetime issue outside this test.
6. Record target architecture, QNX release, execution user, complete output, and exit status. Do not mark this milestone runtime-tested without those human-provided results.

AArch64 QNX artifacts and runtime behavior remain unvalidated. The documented Milestone 7 x86-64 scope is complete. The previously observed named-shm/shared-memory issue is outside Milestone 5 scope and should be tracked separately; it is not evidence against this BinaryFutex implementation.

## SharedMemoryLockstep Milestone 6

Status: MANUALLY TESTED - PASSED on QNX x86-64.

Human execution of the updated artifact via `scripts/test-qnx-lockstep.sh` on QNX x86-64 target `192.168.122.63` passed all 4 tests: creation/attachment and Connected tracking, timeout/Cancel/Reset, cross-process A/B alternation, and owner/peer detach before manager teardown. Exit code was 0, no shared-memory cleanup warning was emitted, and the script recorded `test-results/lockstep_20261124_182146.log` (absolute path: `/home/qachee/qnx-hackathon/intrinsic-qnx/test-results/lockstep_20261124_182146.log`). The shutdown gate, attachment rejection, baseline-aware waits, EINTR-safe semaphore handling, and conservative retention policy were exercised successfully. QNX tracing remains a no-op by design in the current port and is unrelated to lockstep synchronization.

AArch64 remains unvalidated. Repeat the procedure below on any additional target architecture before marking it validated.

## Milestone 7 HAL boundary

Status: MANUALLY TESTED - PASSED on QNX x86-64.

Human execution passed all 5 HAL boundary tests. The loopback implementation and production smoke validation are complete for the documented x86-64 scope.

Artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hal/hardware_interface_boundary_test
```

Final review found no critical or high-severity issues. Run the artifact on QNX only after transferring the freshly built x86-64 binary. Confirm all 5 tests pass, including metadata accounting with the required `icon_state` interface, strict-cycle stale/fresh behavior, validation errors, mutable/read-only visibility, and handle destruction ordering. Record complete output, target architecture, execution user, and exit status. Do not claim runtime validation from the host cross-build alone.

## ICON axis-angle kinematics test

**Status:** MANUALLY TESTED - PASSED

The human developer manually transferred the x86-64 QNX executable to the QNX target at `192.168.122.63` and ran it over SSH as `qnxuser`.

Observed output:

```text
Running main() from gmock_main.cc
[==========] Running 1 test from 1 test suite.
[----------] Global test environment set-up.
[----------] 1 test from AxisAngleKinematics
[ RUN      ] AxisAngleKinematics.TestForwardBackward
[       OK ] AxisAngleKinematics.TestForwardBackward (98 ms)
[----------] 1 test from AxisAngleKinematics (98 ms total)
[----------] Global test environment tear-down
[==========] 1 test from 1 test suite ran. (98 ms total)
[  PASSED  ] 1 test.
```

The human-provided result demonstrates that the manually deployed `axis_angle_kinematics_test` executable ran successfully on the QNX target and its one GoogleTest case passed. The developer also confirmed exit status `0`, ran the executable ten consecutive times with all ten runs passing, listed the available test, ran GoogleTest repetition for ten iterations with all ten passing, verified all dynamic dependencies with `ldd`, confirmed the target as QNX 8.0.0 x86_64 with `uname -a`, and measured one run at approximately 0.10 seconds real time. This session did not perform the SSH connection, deployment, or target execution.

### Additional manual checks completed

- Direct run returned exit status `0`.
- Ten consecutive process invocations passed.
- `--gtest_list_tests` reported the expected `AxisAngleKinematics.TestForwardBackward` case.
- `--gtest_repeat=10 --gtest_break_on_failure` completed ten passing iterations.
- `ldd` resolved `libregex.so.1`, `libc++.so.2`, `libm.so.3`, `libc.so.6`, and `libgcc_s.so.1` from the QNX target filesystem.
- `uname -a` confirmed `QNX 8.0.0` and `x86_64` (`x86pc`).
- A timed run completed in approximately `0.10s real`, `0.09s user`, and `0.00s system`.

These checks provide repeatability, dependency-resolution, architecture, and basic timing evidence for this test executable. They do not establish real-time performance or validate other ICON components.

### Reproduction outline

1. Cross-compile the test on Ubuntu with the QNX x86-64 platform:

   ```bash
   source ~/qnx800_2/qnxsdp-env.sh
   /usr/bin/bazel-real build \
     --platforms=//qnx_toolchain:qnx_x86_64 \
     --host_platform=//intrinsic_sdk/bazel:linux_x86_64 \
     --spawn_strategy=local \
     //intrinsic_control/intrinsic/icon/control/algorithms:axis_angle_kinematics_test
   ```

2. Transfer `bazel-bin/intrinsic_control/intrinsic/icon/control/algorithms/axis_angle_kinematics_test` to a QNX x86-64 target.
3. Run the executable manually on the target.
4. Record the complete test output and exit status.

No claim is made here about broader ICON functionality, other architectures, or components not covered by this test.

## Production ICON runtime (`qnx_icon_runtime`) — NOT RUNTIME TESTED

Not in the runner manifest: it is a long-running server, and the runner only supports `gtest` and `json_probe` modes. Manual procedure (developer):

1. Copy `build/m13-runtime-output/qnx_icon_runtime.stripped` and `lib/*.so` to one directory on the target (about 137 MiB free needed; earlier runner attempts hit target storage limits).
2. `LD_LIBRARY_PATH=$PWD/lib ./qnx_icon_runtime.stripped --help` — confirms loading, shared libraries and static constructors (flags are defined in `icon_main.cc`).
3. A real server start needs a robot/hardware-module configuration; not yet written or validated.

Ported behaviour needing runtime checks: zenoh shared memory (`/dev/shmem`, lockfiles, mlock privilege), UDP destination address (IP_RECVDSTADDR) and IPv6 multicast, TCP keepalive, pnet BPF backend, serial ports (`/dev/ser*`), thread priorities, `ctor` initialisation.
Known limitation: binding a Zenoh socket to a network interface is unsupported on QNX (warning only).

### Run 1 (developer, 2026-12-05) — loads, stops at configuration

`./qnx_icon_runtime.stripped` with no flags: process began, logged "Reading ICON config", then exited with `NOT_FOUND ... '/etc/intrinsic/runtime_config.pb'`. Shows loading, shared libraries, static initialisation and logging work. Server startup not yet validated.

### Run 2 (pending) — standalone server, no hardware

Config `scripts/qnx_icon_smoke.textproto`:

`./qnx_icon_runtime.stripped --config_pbtxt_file=qnx_icon_smoke.textproto --use_runtime_asset_fallback=false --non_realtime --icon_server_port=8128`

`--use_runtime_asset_fallback=false` avoids connecting to GeometryService. `disable_malloc_guard` is set only to keep this first start minimal.

### Run 2 results (developer, 2026-12-05, binary b2605547…)

- Without `--non_realtime`/port flags: config read, factory returned `INVALID_ARGUMENT` (no CPU affinity); in-process server started.
- With the full command: Zenoh session created (imw_zenoh 2.1.3), GPIO and jogging services started, gRPC server listening on `0.0.0.0:8128`. ICON main loop FAILED: `Policy: 3 ... priority: 0 does not make sense for this policy` (part status publishing thread).

### Run 3 (pending)

Rebuilt binary (`batch14`, stripped sha256 b69e65c1…), same command. Fix: non-realtime threads use priority 10 on QNX.

### Run 3 results (developer, 2026-12-05, `batch14`) — standalone startup PASSED

`ICON main loop started`, hardware preparation succeeded (none configured), "entered RT mode", `Started ICON Server listening on 0.0.0.0:8128`. A first retry used the old binary by mistake. Scope: non-realtime, no hardware/parts. Shutdown not yet reported. Log: `test-results/qnx_icon_runtime_manual_startup_20261205.log`.

### Run 3 shutdown (developer, 2026-12-05)

SIGINT: main loop exit status OK, modules deactivated, sessions closed. One `Timed out reading from Part status queue` error about 1 s later: the publisher thread finishing its 1 s read timeout after the loop stopped (platform-independent code in `realtime_control_manager.cc`; inferred from source). Return to the shell prompt was not shown in the pasted output.

## Milestone 14 — ICON runtime + loopback hardware module (pending developer run)

Artifacts in `build/m14-loopback-demo/` (module rebuilt 2026-12-05) plus the `batch14` runtime. Both non-realtime, 100 Hz, ICON drives the clock.

1. `./loopback_hardware_module_main.stripped --module_config_file=qnx_loopback_module.textproto --logger_connection_timeout=0s --grpc_server_port=50051`
2. `./qnx_icon_runtime.stripped --config_pbtxt_file=qnx_icon_loopback.textproto --use_runtime_asset_fallback=false --non_realtime --icon_server_port=8128`

Expect `Successfully connected to hardware module 'loopback_module'`, then `ICON main loop started`. Stop ICON first, then the module.

### M14 run 1 (developer, 2026-12-05) — shared-memory connection works, main loop not started

ICON connected to `loopback_module` and received 29 shared-memory descriptors over the domain socket; module stopped cleanly (code 0). ICON factory failed: required interface `joint_position_command` unused. Using it needs an arm part with kinematics from an ObjectWorldService (not available on target). Added opt-in `LoopbackConfig.allow_unused_joint_position_command` (default false); the module then ignores commands. Developer confirmed ICON returned to the prompt after Ctrl+C.

### M14 run 2 results (developer, 2026-12-05) — MANUALLY TESTED - PASSED

ICON + loopback module: shared-memory connection, prepare/activate/auto-enable motion (20 ms), about 32 s with motion enabled and no fault messages, clean shutdown of both (ICON exit status OK, module code 0). Scope: non-realtime, no robot part, commands ignored, cycle timing not measured. Log: `test-results/qnx_icon_loopback_manual_20261205.log`.

## M15 — regression run of earlier milestone tests with rebuilt binaries (pending developer run)

Bundle `build/m15-regression.tar.gz` (15 stripped test binaries from commit 207d8a26 plus `run_tests.sh`; 102 MiB compressed, 357 MiB unpacked). On the target: unpack, run `./m15-regression/run_tests.sh`, report `summary.txt` and the logs of any failure.

### M15 results (developer, 2026-12-05): 14/15 binaries passed (179 tests); 1 FAILED

`loopback_joint_command_state_integration_test` exited 1 (cause not yet analysed; it passed in its earlier milestone run). Log: `test-results/m15_regression_manual_20261205.log`.

### M15 rerun (developer, 2026-12-05) — MANUALLY TESTED - PASSED

Corrected `loopback_joint_command_state_integration_test` passed (1/1). Overall 15/15 binaries, 180 tests, on QNX 192.168.122.63. The change after commit 207d8a26 is test-only.

## Milestone 16: real-time mode, ICON + loopback module (2026-12-05)

Status: MANUALLY TESTED - PASSED (developer-run, QNX x86-64 VM, 2 CPUs).
Scheduling test 4/4; real-time threads SCHED_FIFO 40/45 pinned to CPU 1; about
152 s run at 100 Hz; minimum headroom 8982 us of 10000 us at cycle 10000; page
fault counts 0; clean shutdown. Not covered: wake-up jitter, load, joint motion,
malloc guard (disabled), client RPCs.
Evidence: `test-results/m16_realtime_manual_20261205.log`.

Procedure: copy `build/m16-realtime/` to the target, set
`LD_LIBRARY_PATH=$PWD/lib`, run `qnx_thread_scheduling_test.stripped`, then
`loopback_hardware_module_main.stripped --module_config_file=qnx_loopback_module_rt.textproto --realtime=true --logger_connection_timeout=0s --grpc_server_port=50051`
and `qnx_icon_runtime.stripped --config_pbtxt_file=qnx_icon_loopback_rt.textproto --use_runtime_asset_fallback=false --icon_server_port=8128`.

### M17 (2026-12-05) — MANUALLY TESTED - PASSED

Committed pinning fix with review follow-ups, `build/m17-review-fixes/`; developer run recorded in `test-results/m16_realtime_manual_20261205.log`.

### 2026-12-05 21:06: automated runner, milestone 18 - NOT RUN

9-test manifest passed local validation. Connection to 192.168.122.63 failed
(`No route to host`); nothing deployed or executed. Log:
`test-results/qnx_tests_20261205_210609.log`.

### 2026-12-05 22:33: approved runner on 192.168.122.64 - MANUALLY TESTED - PASSED

Developer ran `scripts/qnx-test-runner.sh` (attempt 1 of 3): `RESULT: PASSED`.
Log: `test-results/qnx_tests_20261205_223319.log` (manifest SHA256 855596f9...). All 9 manifest tests passed on QNX 8.0.0
x86pc (2 CPUs): `qnx_realtime_privilege_probe`, `hardware_module_proxy_process_test`
(2), `omts_shaped_joint_trajectory_test` (1), `rtcl_controller_fake_session_test`
(60), `icon_in_process_runtime_smoke` (1), `loopback_joint_command_state_integration_test`
(4, incl. the 3 digital I/O tests), `shared_memory_manager_test` (2),
`shared_memory_lockstep_test` (4), `qnx_thread_scheduling_test` (4).
This covers the unit tests only. The multi-process tending demo
(`build/m19-tending/RUN.md`) is still NOT RUN on QNX.

## 2026-12-06: Milestone 18 tending demo on QNX - developer-run result

Developer-provided output (VM 192.168.122.64, 100 Hz, `--realtime=true`, four
processes: world server, loopback module, ICON, client). Package
`build/m19-tending` with `qnx_icon_runtime.stripped` including the 4 MiB default
thread stack change (ICON log: "Default thread stack size: 4194304 bytes").

- Client `--mode=status`: parts (2) adio, arm; ENABLED; 14 action types; OK.
- Client `--mode=tend --cycles=3`: 3 cycles of 8 waypoints each, every waypoint
  worst joint error 0.00000 rad, gripper/vise confirmations (closed/open) as
  expected, cycle times 9.99 s, 7.97 s, 7.97 s; final OK. ICON session finished
  cleanly (session 0 cleaned up).
- ICON cycle 10000: minimum headroom 3561 us of 10000 us; page faults 0.
- Earlier run with the previous binary (default 256 KiB stacks): ICON
  "Memory fault (core dumped)" right after "RealtimeStateManager is active".
  After the stack change the same configuration ran to completion. The stack
  cause is strongly supported by this before/after but the overflowing thread
  was not identified (no core analysed).
- Benign log noise: "Contexts are not equal" warnings (parallel part context),
  "No explicit limits ... Using fallback limits", failed GetSafetyStatus during
  startup, `joint_jogging` slot error for adio (expected).
- Not covered: 500 Hz, malloc guard (disabled in these configs), real hardware.
  Simulated arm only; waypoints not collision checked.

## 2026-12-06: Milestone 18 tending demo at 500 Hz on QNX - functional pass, timing FAILED

Developer-provided output (VM 192.168.122.64, `_500hz` configs, period 2000 us).

- Functional: client `--mode=tend --cycles=3` passed (all waypoints 0.00000 rad,
  all gripper/vise confirmations, cycle times 9.74 s, 7.70 s, 7.70 s). No crash.
- Timing: NOT met. ICON "minimum headroom" -1696 us at cycles 10000, 20000 and
  30000. Overruns: 592 (cycle 10000), 1075 (20000), 1253 (30000), i.e. about 4%
  of cycles. Page faults 0.
- Cycle anatomy from the "exceeded timeslice" lines: Before_update ~630 us and
  Update ~1330-1480 us in the common case (about 2.0 ms, at the period); during
  motion Update rises to ~2900 us (overrun ~1.5 ms). The module's own timing was
  not logged.
- Conclusion: on this VM (emulated, 2 CPUs; KVM use unverified) ICON needs about
  2 ms per cycle, so 500 Hz is not sustainable; 100 Hz (headroom 3561 us of
  10000 us) is the validated rate. Not a correctness failure.
- Next: try 250 Hz (4000 us) with `qnx_*_tending_250hz.textproto`. Possible
  causes of the 630 us Before_update and the motion spikes were not investigated.

## 2026-12-06: Milestone 18 tending demo at 250 Hz on QNX - functional pass, 21 overruns

Developer-provided output (VM 192.168.122.64, `_250hz` configs, period 4000 us).

- Functional: `--mode=tend --cycles=3` passed (all waypoints 0.00000 rad, all
  gripper/vise confirmations, cycle times 9.84 s, 7.79 s, 7.80 s). No crash.
- Timing: ICON cycle 10000: minimum headroom -2040 us (worst cycle ~6.0 ms),
  21 overruns in 10000 cycles (0.2%, vs 5.9% at 500 Hz), page faults 0. Only
  the cycle-10000 report was captured before ICON was stopped.
- Every logged overrun coincides with a `Started Action` of a point_to_point_move
  (Update 3.2-5.2 ms, Before_update ~740 us); steady-state cycles fit the period.
  Likely cause: trajectory/action setup work inside the realtime update, possibly
  allocation (malloc guard is disabled in these configs). Not verified.
- Rate summary on this VM: 100 Hz headroom 3561 us of 10000 us (validated);
  250 Hz fits in steady state but overruns at action starts; 500 Hz not sustainable.
