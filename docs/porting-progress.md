# Intrinsic Core QNX Porting Progress

## Current component status

| Component | Status | Notes |
|---|---|---|
| ICON axis-angle kinematics | MANUALLY TESTED - PASSED | x86-64 QNX executable passed the existing test, repeated runs, dependency checks, and manual target validation. |
| Milestone 12 operational status test | MANUALLY TESTED - PASSED | Human QNX x86-64 run passed all 19 `OperationalStatusTest` cases. This validates operational-status conversion/formatting only, not the full Session or RTCL path. |
| ICON shared-memory `segment_header` | BUILD PASSED - NOT RUNTIME TESTED | QNX build passes the Linux futex and realtime logging dependency walls; the static library builds successfully. |
| ICON shared-memory `memory_segment` | MANUALLY TESTED - PASSED | Same-process manager test passed as QNX `root`; unprivileged `qnxuser` previously failed at `mlock()` with `Operation not permitted`. |
| ICON shared-memory manager | MANUALLY TESTED - PASSED | Both same-process and Unix-domain-socket descriptor-transfer tests passed on QNX 8.0.0 x86_64 as `root`; `qnxuser` still lacks the required `mlock` privilege. |
| ICON BinaryFutex POSIX implementation | MANUALLY TESTED - PASSED | Human QNX x86-64 run passed all 5 standalone and all 3 cross-process tests, including request/response, timeout, close wakeup, and child teardown. No shared-memory cleanup warnings were emitted in the final fresh run; the initial one-second socket-connect retry is expected after fork-before-server startup. Manager closes futexes but does not destroy process-shared pthread objects; arbitrary external mappings still require caller quiescence. AArch64 unvalidated. |
| ICON shared-memory Lockstep | MANUALLY TESTED - PASSED | Approved `scripts/test-qnx-lockstep.sh` run on QNX x86-64 target `192.168.122.63` passed all 4 tests with exit code 0 and no cleanup warning; log: `test-results/lockstep_20261124_181629.log`. Shutdown gating, baseline-aware waits, attachment rejection, and conservative retention are manually validated on x86-64; AArch64 remains unvalidated. |
| Milestone 7 HAL boundary | MANUALLY TESTED - PASSED | Human QNX x86-64 run passed all 5 HAL boundary tests: advertisement/retrieval, mutability, metadata/required accounting, validation errors, strict-cycle stale/fresh behavior, and destruction ordering. Loopback implementation and production smoke validation are complete for the documented x86-64 configuration. |
| Loopback hardware module test | MANUALLY TESTED - PASSED | Human manually ran the x86-64 QNX artifact as root. The no-zenoh test passed its initialization, eight interface registrations including `icon_state`, activation, deactivation, and shutdown assertions. The initial run exposed the missing test-harness `icon_state` registration; the rebuilt test corrected that setup. |
| Milestone 10 realtime/privilege probe | MANUALLY TESTED - PASSED with capability classifications | Rebuilt probe passed in the approved manifest run on QNX x86-64 as root; log `test-results/qnx_tests_20261202_154456.log`. Scheduling, memlock, clock, runmask, and malloc-guard capability results are recorded; unsupported runmask/malloc guard remain explicit limitations. |
| Reduced OMTS-shaped QNX trajectory demo | MANUALLY TESTED - PASSED | Approved runner on QNX x86-64 target 192.168.122.63 passed the reduced five-stage 3-DOF command-reflection test. It is a reduced software-in-loop demo, not the full OMTS deployment. |
| Milestone 8 Stage 8.2/8.3 proxy integration | MANUALLY TESTED - PASSED | Human manually ran the QNX x86-64 artifact as root on target 192.168.122.63. Both tests passed: cross-process command/state flow with MotionEnabled, ApplyCommand, publication, and cleanup; and descriptor transfer/remote ReadStatus/cleanup. |
| Milestone 8 loopback joint command/state integration | MANUALLY TESTED - PASSED | Human manually ran the QNX x86-64 artifact as root. The command/state integration test passed, including repeated command reflection, deterministic zero-period velocity/acceleration behavior, strict stale/current-cycle semantics, state metadata, and nonmutation after stale application. |
| Loopback hardware module production executable | MANUALLY TESTED - PASSED | Human manually started the QNX x86-64 production executable with `--realtime=true --realtime_core=0`, `disable_malloc_guard: false`, and `--grpc_server_port=50051`. The module initialized, shared-memory/domain-socket runtime started, inspection was explicitly skipped as unsupported on QNX, realtime/malloc-guard threads started, and the gRPC server started. QNX affinity was unsupported and logged as non-fatal; logger connectivity was unavailable but non-fatal. Health/lifecycle clients completed the ServiceState RPC checks on target 192.168.122.64. |
| Milestone 12 RTCL fake-session integration | MANUALLY TESTED - PASSED | Final cleaned QNX x86-64 artifact passed all 60 `RtclControllerFakeSessionTest` cases through the approved runner; the heap-backed publish-output fix removed the reproducible pre-body memory fault. Proxy (2/2), reduced trajectory (1/1), and platform probe entries also passed in the same manifest run. |
| Milestone 12 production application-layer smoke | MANUALLY TESTED - PASSED | Approved runner passed the one-test `icon_in_process_runtime_smoke` after target storage recovery; it constructed and tore down the production `InProcessApplicationLayerServer`/`GrpcEnvelope`. The same manifest passed proxy (2/2), reduced trajectory (1/1), and platform probe entries. |
| Milestone 12 full Session test | MANUALLY TESTED - PASSED (human-provided) | Human-provided QNX target output reported 72/72 tests passed across 6 suites, with 1 disabled test. The controlled runner remains blocked by target storage/deployment failure; this status relies on the supplied target output. |
| Production `//tests/qnx_workflow:qnx_icon_runtime` (full ICON runtime) | MANUALLY TESTED - PASSED (standalone startup only) | Developer run on QNX 2026-12-05 (`batch14` binary): main loop started, gRPC listening on 8128; non-realtime, no hardware modules or parts. Ctrl+C shutdown reported main loop exit status OK. Client RPCs, hardware connection and realtime mode not yet tested. Log: `test-results/qnx_icon_runtime_manual_startup_20261205.log`. |
| Milestone 14 ICON runtime + loopback hardware module | MANUALLY TESTED - PASSED | Developer run 2026-12-05 on 192.168.122.63: two processes over shared memory, motion enabled for ~32 s without faults, clean shutdown. Non-realtime; no arm part (command interface ignored via opt-in test setting); timing not measured. |
| Milestone 15 regression of earlier milestone tests | MANUALLY TESTED - PASSED | Developer run 2026-12-05: 15/15 binaries, 180 tests. First pass failed one stale velocity expectation (test fixed). Log: `test-results/m15_regression_manual_20261205.log`. |

## Latest segment-header investigation

### Completed changes

- Removed the Linux-private `<bits/time.h>` include from `intrinsic_control/intrinsic/icon/utils/log_internal.cc`; QNX's standard `<time.h>` is sufficient for the file's `timespec` and `clock_gettime()` usage.
- Added the QNX platform condition to the ICON interprocess BUILD package.
- Changed the QNX `log` target to avoid the Linux `realtime_log_sink` implementation.
- QNX logging now selects the existing synchronous `StderrLogSink`; Linux continues to select `RealtimeLogSink`.
- The Linux `binary_futex.cc` implementation and `realtime_write_queue` dependency are no longer reached while analyzing/building the QNX `segment_header` target.

### Evidence

The QNX build progressed beyond these previous errors:

```text
fatal error: bits/time.h: No such file or directory
fatal error: linux/futex.h: No such file or directory
fatal error: intrinsic/platform/common/buffers/realtime_write_queue.h: No such file or directory
```

The `timeval` issue was fixed by adding the public POSIX include `<sys/time.h>` to `duration.h`. The next compiler issue was a missing fallback return in `LogPriorityName`; adding `return "UNKNOWN"` after the switch resolved it without changing behavior for known priorities.

The QNX `segment_header` library now cross-compiles successfully:

```text
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/shared_memory_manager/libsegment_header.a
```

### Current status

```text
BUILD PASSED - NOT RUNTIME TESTED
```

No QNX binary was executed or deployed for `segment_header`. The human developer remains responsible for target testing.

## Milestone 16: real-time mode, ICON + loopback module (2026-12-05)

Status: MANUALLY TESTED - PASSED (developer-run, QNX x86-64 VM, 2 CPUs).
Scheduling test 4/4; real-time threads SCHED_FIFO 40/45 pinned to CPU 1; about
152 s run at 100 Hz; minimum headroom 8982 us of 10000 us at cycle 10000; page
fault counts 0; clean shutdown. Not covered: wake-up jitter, load, joint motion,
malloc guard (disabled), client RPCs.
Evidence: `test-results/m16_realtime_manual_20261205.log`.

Review follow-up (M17): MANUALLY TESTED - PASSED (developer run 2026-12-05: scheduling test 4/4, about 168 s real-time run, minimum headroom 9107 us of 10000 us at cycle 10000, clean shutdown).

### M18 reduced tending demo (2026-12-05): BUILD PASSED - NOT RUNTIME TESTED

See `docs/tending-demo-plan.md`. Target run pending: `build/m19-tending/RUN.md`.

### M18 unit tests on QNX (2026-12-05): MANUALLY TESTED - PASSED

Digital I/O loopback tests, shared-memory manager/lockstep tests after the
portability change, thread scheduling test and earlier milestone regression
tests: 9/9 passed on the VM (`test-results/qnx_tests_20261205_223319.log`). Tending demo end to end: BUILD PASSED - NOT RUNTIME TESTED.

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
