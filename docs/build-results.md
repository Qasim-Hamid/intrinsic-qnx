# QNX Cross-Compilation Build Results

## Focused production application-layer runtime smoke

**Status:** MANUALLY TESTED - PASSED (human-provided).

The focused QNX x86-64 smoke artifact cross-built successfully:

```text
intrinsic-core/bazel-bin/tests/qnx_workflow/icon_in_process_runtime_smoke
```

The approved runner later passed the one-test smoke artifact after target storage recovery. The same manifest also passed the proxy (2/2), reduced trajectory (1/1), and platform probe entries. Aggregate log: `test-results/qnx_tests_20261202_222053.log`; manifest SHA-256: `18f7bcbac0ac203d9720bec453b9a84e1d512b32be3577b8cba965a0878d939d`.

## Milestone 12 full Session test

**Status:** MANUALLY TESTED - PASSED (human-provided).

The QNX x86-64 `session_test` artifact cross-built successfully and the user supplied target output reported:

```text
[==========] 72 tests from 6 test suites ran.
[  PASSED  ] 72 tests.
YOU HAVE 1 DISABLED TEST
```

The manifest now expects 72 tests, matching the observed GoogleTest count. Controlled-runner deployment remains blocked by target storage exhaustion; no runner-based runtime claim is made for this artifact.

## Milestone 12 RTCL fake-session integration

**Status:** MANUALLY TESTED - PASSED.

The final cleaned QNX x86-64 artifact cross-built successfully:

```text
//intrinsic_control/intrinsic/icon/cc_client/testing:rtcl_controller_fake_session_test
```

Artifact:

```text
intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/testing/rtcl_controller_fake_session_test
```

Final artifact SHA-256:

```text
46fb8962d70046f341b3c5acd1abbf539417285d8363513aaceb616ec4100007
```

The approved runner passed all 60 RTCL fake-session tests on QNX x86-64. The heap-backed `PublishOutputWithAdioNames` change removed the stack-frame memory fault observed before `PollReactions()` entered. This does not validate the full production RTCL/RealtimeControlManager graph.

## Milestone 12 operational status test

**Status:** MANUALLY TESTED - PASSED.

The QNX x86-64 `operational_status_test` artifact was cross-compiled successfully and then run on the target by the human developer. All 19 `OperationalStatusTest` cases passed with exit status 0. The result validates the operational-status library's conversion and formatting behavior on that target; it does not validate the full Session, RTCL, or production ICON control path.

Artifact:

```text
intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/operational_status_test
```

## ICON axis-angle kinematics — compile/link validation

**Status:** BUILD PASSED - NOT RUNTIME TESTED

**Date:** 2026-11-18

**Target:**

```text
//intrinsic_control/intrinsic/icon/control/algorithms:axis_angle_kinematics
```

**Output:**

```text
bazel-bin/intrinsic_control/intrinsic/icon/control/algorithms/libaxis_angle_kinematics.a
```

**Toolchain:**

- Bazel engine: 9.3.2 (`/usr/bin/bazel-real`)
- QNX SDP: `/home/qachee/qnx800_2`
- Target variant: `gcc_ntox86_64_cxx`
- Bazel target platform: `//qnx_toolchain:qnx_x86_64`
- Bazel execution platform: `//intrinsic_sdk/bazel:linux_x86_64`
- Build strategy: local

**Command shape:**

```bash
source ~/qnx800_2/qnxsdp-env.sh
bazel build \
  --platforms=//qnx_toolchain:qnx_x86_64 \
  --host_platform=//intrinsic_sdk/bazel:linux_x86_64 \
  --spawn_strategy=local \
  //intrinsic_control/intrinsic/icon/control/algorithms:axis_angle_kinematics
```

The library build completed with 96 actions. No QNX binary was executed, deployed, or runtime-tested.

## ICON axis-angle kinematics test executable

**Status:** MANUALLY TESTED - PASSED

The executable was cross-compiled successfully and later manually run by the human developer on a QNX x86-64 target. The complete output is recorded in `docs/manual-testing.md`.

The existing GoogleTest target was cross-compiled successfully:

```text
//intrinsic_control/intrinsic/icon/control/algorithms:axis_angle_kinematics_test
```

Output:

```text
bazel-bin/intrinsic_control/intrinsic/icon/control/algorithms/axis_angle_kinematics_test
```

`file` identifies it as an x86-64 QNX ELF executable with interpreter `/usr/lib/ldqnx-64.so.2`. Its recorded dynamic dependencies are:

```text
libregex.so.1
libc++.so.2
libm.so.3
libc.so.6
libgcc_s.so.1
```

The executable build completed successfully. The human developer subsequently deployed and executed it manually on a QNX x86-64 target; the single `AxisAngleKinematics.TestForwardBackward` test passed. They confirmed exit status `0`, ten consecutive successful runs, ten successful GoogleTest repetitions, resolved all recorded shared-library dependencies with `ldd`, confirmed QNX 8.0.0 x86_64 with `uname -a`, and measured approximately 0.10 seconds real time for one run. This is runtime validation of this test only, not of the full ICON component set or real-time performance.

## Shared-memory `segment_header` investigation

**Status:** BUILD FAILED

The first QNX build attempt for:

```text
//intrinsic_control/intrinsic/icon/interprocess/shared_memory_manager:segment_header
```

encountered several transitive portability issues. The following changes were applied:

- Removed Linux-private `<bits/time.h>` from `log_internal.cc`; QNX's standard `<time.h>` covers its use of `timespec` and `clock_gettime()`.
- Selected synchronous `StderrLogSink` for QNX in `log.cc`.
- Kept `RealtimeLogSink` and its `realtime_write_queue` dependency for Linux only.
- Excluded the Linux realtime logging path from the QNX `log` target dependency graph.
- Kept the Linux `binary_futex.cc` implementation unchanged and avoided reaching it through the QNX logging dependency graph.

The QNX build then progressed past:

```text
bits/time.h: No such file or directory
linux/futex.h: No such file or directory
intrinsic/platform/common/buffers/realtime_write_queue.h: No such file or directory
```

The `timeval` error was fixed by adding `<sys/time.h>` to `duration.h`. The next QNX compiler error was `-Werror=return-type` for `LogPriorityName` in `log_sink.cc`; a fallback `return "UNKNOWN"` was added after the switch.

The target now builds successfully:

```text
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/shared_memory_manager/libsegment_header.a
```

This is compile/link validation only. No QNX binary was produced as an executable, deployed, or runtime-tested for `segment_header`.

## Shared-memory `memory_segment` — compile/link validation

**Status:** BUILD PASSED - NOT RUNTIME TESTED

Target:

```text
//intrinsic_control/intrinsic/icon/interprocess/shared_memory_manager:memory_segment
```

Output:

```text
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/shared_memory_manager/libmemory_segment.a
```

QNX does not define Linux's `MAP_LOCKED`. The implementation now uses:

```cpp
#ifdef __QNX__
constexpr int kSharedMemoryMapFlags = MAP_SHARED;
#else
constexpr int kSharedMemoryMapFlags = MAP_SHARED | MAP_LOCKED;
#endif
```

The explicit `mlock()` call remains in place on both platforms. This preserves the page-lock attempt on QNX while avoiding the unavailable Linux mapping flag. Whether QNX permits `mlock()` for the target process still requires target privilege/configuration validation.

The library cross-compiled successfully. No QNX executable was produced, deployed, or executed for `memory_segment`.

## Shared-memory manager — compile/link validation

**Status:** BUILD PASSED - NOT RUNTIME TESTED

Target:

```text
//intrinsic_control/intrinsic/icon/interprocess/shared_memory_manager:shared_memory_manager
```

Output:

```text
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/shared_memory_manager/libshared_memory_manager.a
```

Changes required to reach a QNX build:

- Replaced Linux-only `memfd_create` with POSIX `shm_open` using a unique `/intrinsic_icon_` object name, `O_CREAT | O_EXCL | O_RDWR`, and mode `0600`.
- Immediately call `shm_unlink` after creation so the object is reclaimed when the transferred descriptors close.
- Kept `ftruncate`, `fstat`, `mmap`, and `mlock` as the shared-memory lifecycle operations.
- Used QNX `MAP_SHARED` while retaining Linux `MAP_SHARED | MAP_LOCKED`.
- Kept the native `flat_hash_map::insert` operation but made its pair type explicit with `std::make_pair` for QNX GCC compatibility.
- Fully qualified the `SegmentNameToFileDescriptorMap` accessor return type to avoid QNX GCC name-hiding diagnostics.

The static library cross-compiled successfully. The human developer first ran the functional test as `qnxuser`; segment creation reached `mlock()` and failed with `Operation not permitted`. They then ran the same executable as QNX `root`, and the same-process test passed. This confirms that the implementation and tested `shm_open`/mapping path work with the required target privilege, while normal `qnxuser` execution still requires privilege configuration. The human later confirmed both tests were listed and entered `TransfersDescriptorThroughDomainSocket`. The descriptor transfer succeeded: the server accepted the connection, sent one descriptor, and the client received one valid descriptor. The test then aborted during `DomainSocketServer` teardown because QNX returned `ENOTCONN` (`Socket is not connected`) for `shutdown()` on the listening socket.

The destructor now treats `ENOTCONN` as a benign shutdown result while still logging other shutdown errors. The rebuilt executable was run on the QNX target as `root`; both tests passed. The server sent one descriptor and the client received one valid descriptor. Details are recorded in `docs/shared-memory-target-test.md`.

## QNX POSIX BinaryFutex test

**Status:** MANUALLY TESTED - PASSED

The QNX POSIX `BinaryFutex` library and test executables cross-compile for x86-64. Fresh human target execution passed all standalone and cross-process assertions without shared-memory cleanup warnings. AArch64 remains unvalidated.

Targets:

```text
//intrinsic_control/intrinsic/icon/interprocess:binary_futex_test
//intrinsic_control/intrinsic/icon/interprocess:binary_futex_process_test
```

Expected artifacts:

```text
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/binary_futex_test
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/binary_futex_process_test
```

Build command:

```bash
source ~/qnx800_2/qnxsdp-env.sh
/usr/bin/bazel-real build \
  --platforms=//qnx_toolchain:qnx_x86_64 \
  --host_platform=//intrinsic_sdk/bazel:linux_x86_64 \
  --spawn_strategy=local \
  //intrinsic_control/intrinsic/icon/interprocess:binary_futex_test \
  //intrinsic_control/intrinsic/icon/interprocess:binary_futex_process_test
```

The tests cover standalone post/wait/timeout/close behavior and QNX final-address process-shared construction, repeated cross-process round trips, final timeout, cross-process close wakeup, and child teardown/reaping.

Fresh human target feedback for the fork-before-server artifact: all five standalone tests and all three process tests passed, including the expected final `DeadlineExceeded`, cross-process close wakeup, and repeated round trips. No shared-memory cleanup warnings were emitted. The child initially retried socket connection until the parent server was ready; this expected startup delay took approximately one second. General callers must still ensure external mappings are quiescent before manager teardown because the manager does not destroy process-shared pthread objects.

Previous single-process target evidence below predates the final-address Milestone 5 changes and must not be treated as validation of the current artifacts.

The QNX POSIX `BinaryFutex` test executable was cross-compiled and manually run as `root` on the QNX 8.0.0 x86-64 target. Five tests passed in 33 ms:

- post and try-wait;
- waiter/poster notification;
- timeout;
- close waking a waiter;
- process-shared attribute construction.

This validates the initial functional behavior of the QNX implementation. Cross-process synchronization through shared memory and performance equivalence remain untested. Full output is recorded in `docs/binary-futex-target-test.md`.

## SharedMemoryLockstep Milestone 6

**Status:** MANUALLY TESTED - PASSED on QNX x86-64

The updated QNX x86-64 library and test cross-compile successfully after adding shutdown gating, attachment rejection, baseline-aware reference waits, EINTR-safe semaphore handling, and conservative retention when quiescence cannot be proven. The approved `scripts/test-qnx-lockstep.sh` run on target `192.168.122.63` passed all 4 lockstep tests with exit code 0 and no shared-memory cleanup warning; log: `test-results/lockstep_20261124_181629.log`. AArch64 remains unvalidated.

Targets:

```text
//intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep:shared_memory_lockstep
//intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep:shared_memory_lockstep_test
```

Artifacts:

```text
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep/libshared_memory_lockstep.a
bazel-bin/intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep/shared_memory_lockstep_test
```

Build command:

```bash
source ~/qnx800_2/qnxsdp-env.sh
/usr/bin/bazel-real build \
  --platforms=//qnx_toolchain:qnx_x86_64 \
  --host_platform=//intrinsic_sdk/bazel:linux_x86_64 \
  --spawn_strategy=local \
  //intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep:shared_memory_lockstep \
  //intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep:shared_memory_lockstep_test
```

## Loopback hardware module test

**Status:** MANUALLY TESTED - PASSED on QNX x86-64

Target:

```text
//intrinsic_control/intrinsic/icon/hardware_modules/loopback:loopback_hardware_module_test
```

Artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hardware_modules/loopback/loopback_hardware_module_test
```

The QNX x86-64 test cross-compiled successfully with the serialized host command (`--jobs=1`) after adding a direct no-zenoh test target. The test covers loopback initialization, eight interface registrations including the runtime-provided `icon_state`, activation, deactivation, and shutdown without the zenoh-dependent production runtime wrapper. BoringSSL assembly was disabled only for QNX through a repository-managed platform select; Linux assembly remains unchanged. The human manually ran the transferred artifact as QNX `root`; the single GoogleTest passed. The initial run failed with `NOT_FOUND` for `icon_state`, which was corrected in the test harness before the passing rebuild. This is runtime validation of the standalone loopback test, not of the zenoh-dependent production module executable.

## Loopback hardware module production executable

**Status:** MANUALLY TESTED - PASSED on QNX x86-64

Target:

```text
//intrinsic_control/intrinsic/icon/hardware_modules/loopback:loopback_hardware_module_main
```

Artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hardware_modules/loopback/loopback_hardware_module_main
```

The QNX x86-64 production executable cross-compiled successfully with serialized qcc actions. The QNX build uses an explicit unsupported inspection-publisher implementation to avoid the zenoh/Rust graph; core hardware-module runtime, shared-memory IPC, remote triggers, and gRPC lifecycle remain in the executable. The human manually started the executable with `--realtime=true --realtime_core=0`, `disable_malloc_guard: false`, and `--grpc_server_port=50051`; initialization, shared-memory/domain-socket startup, realtime thread setup, malloc-guard thread setup, and gRPC server startup succeeded. QNX reported unsupported CPU affinity and continued without pinning, as designed. Logger connectivity was unavailable in the standalone target environment but was non-fatal. No automated runner was used.

## Production gRPC health smoke client

**Status:** MANUALLY TESTED - PASSED on QNX x86-64

Target:

```text
//tests/qnx_workflow:hardware_module_health_smoke_client
```

Artifact:

```text
bazel-bin/tests/qnx_workflow/hardware_module_health_smoke_client
```

The QNX x86-64 client cross-compiled successfully and manually completed the `intrinsic_proto.services.v1.ServiceState/GetState` RPC against the running loopback production module. The human observed `state_code=3` and the expected initialized/waiting message on target `192.168.122.64`. This is manual validation on the developer-selected target, not the controlled runner target.

## Production lifecycle gRPC smoke client

**Status:** MANUALLY TESTED - PASSED on QNX x86-64

Target:

```text
//tests/qnx_workflow:hardware_module_lifecycle_smoke_client
```

Artifact:

```text
bazel-bin/tests/qnx_workflow/hardware_module_lifecycle_smoke_client
```

The QNX x86-64 lifecycle client cross-compiled and manually completed the ServiceState GetState, Enable, and Disable RPC sequence against the loopback production module on target `192.168.122.64`. GetState returned state code 3 before and after Enable; Enable returned OK; Disable returned the expected `UNAVAILABLE` status code 14 and explanatory message; the module remained available afterward. A subsequent realtime production launch with `--realtime=true --realtime_core=0` and `disable_malloc_guard: false` also reached `Hardware Module Runtime started` and `gRPC server started on port 50051`; unsupported CPU affinity was logged as non-fatal as designed.

## Milestone 8 loopback joint command/state integration

**Status:** MANUALLY TESTED - PASSED on QNX x86-64

Target:

```text
//intrinsic_control/intrinsic/icon/hardware_modules/loopback:loopback_joint_command_state_integration_test
```

Artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hardware_modules/loopback/loopback_joint_command_state_integration_test
```

The QNX x86-64 integration test cross-compiled successfully with serialized qcc actions after adding direct interface/trait dependencies and review fixes for strict-cycle failure status, state nonmutation, update metadata, and cycle isolation. It exercises loopback command reflection, repeated commands, deterministic zero-period velocity/acceleration state, and stale/current-cycle behavior. The first manual run exposed an invalid NaN expectation; production `ApplyCommand()` now returns deterministic zero velocity when no control period is configured. The human manually ran the rebuilt artifact as root on QNX x86-64 and the single GoogleTest passed.

## Milestone 8 Stage 8.2 cross-process proxy integration

**Status:** BUILD PASSED - NOT RUNTIME TESTED

Target:

```text
//intrinsic_control/intrinsic/icon/hal:hardware_module_proxy_process_test
```

Artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hal/hardware_module_proxy_process_test
```

The QNX x86-64 proxy integration test cross-compiled successfully after fixing test-only string-view logging and removing the loopback/TestHardwareModule duplicate registry symbol by using the existing TestHardwareModule only. It uses fork-before-runtime startup, real HardwareModuleRuntime, domain-socket descriptor transfer, HardwareModuleProxy attachment, remote ReadStatus, child cleanup/reap, and parent runtime shutdown. The Stage 8.3 command/state extension is included in the same target. The current artifact was manually run as root on QNX x86-64 target `192.168.122.63` and both GoogleTests passed. The command/state flow reached MotionEnabled, ApplyCommand, state publication, and cleanup; the descriptor-transfer/ReadStatus test also passed. The command/state flow was corrected after initial child exit codes 13, 16, and 17 by adding bounded transition polling, removing invalid async-response waiting, and correcting cross-process metadata/stale-contract assertions. Additional diagnostic logging was made QNX-compatible by materializing string views before C-string formatting.

## Milestone 10 realtime/privilege probe

**Status:** MANUALLY TESTED - PASSED with documented capability statuses

Artifact:

```text
build/m10-probe-output/execroot/_main/bazel-out/k8-opt/bin/tests/qnx_workflow/qnx_realtime_privilege_probe
```

The approved runner executed the JSON probe on QNX 8.0.0 x86-64 as root. The latest manifest run was `test-results/qnx_tests_20261202_154456.log`; it exited with status 0 and passed in one attempt. It reported identity, two online CPUs, current `SCHED_RR` policy/priority, successful `SCHED_FIFO` transition to priority 1, unsupported QNX runmask (`EXPECTED_UNSUPPORTED`, errno 22), unlimited memlock limits, successful `mlock`/`munlock`, 1 ms monotonic clock resolution, and QNX malloc guard as an explicit no-op (`EXPECTED_UNSUPPORTED`). These results qualify the tested root configuration only and do not claim CPU affinity or malloc enforcement.

## Reduced OMTS-shaped QNX trajectory demo

**Status:** BUILD PASSED - NOT RUNTIME TESTED

Target:

```text
//intrinsic_control/intrinsic/icon/hardware_modules/loopback:omts_shaped_joint_trajectory_test
```

Artifact:

```text
build/omts-demo-output/execroot/_main/bazel-out/k8-opt/bin/intrinsic_control/intrinsic/icon/hardware_modules/loopback/omts_shaped_joint_trajectory_test
```

The QNX x86-64 artifact cross-compiled successfully with serialized qcc actions and passed the approved runner on target `192.168.122.63`. It is a reduced OMTS-shaped software-in-loop demo: a deterministic five-stage, zero-noise, 3-DOF joint command reflection sequence using the existing loopback HAL path. It does not include OMTS Python, Gazebo, ROS2, MoveIt, GPU perception, or the full Intrinsic cluster deployment.

## Milestone 7 HAL boundary

**Status:** MANUALLY TESTED - PASSED on QNX x86-64

Human target execution passed all 5 HAL boundary tests. The loopback implementation and production smoke validation are complete for the documented x86-64 configuration.

Target:

```text
//intrinsic_control/intrinsic/icon/hal:hardware_interface_boundary_test
```

Artifact:

```text
bazel-bin/intrinsic_control/intrinsic/icon/hal/hardware_interface_boundary_test
```

The QNX x86-64 test cross-compiles successfully. The test covers registry advertisement/retrieval, mutable/read-only visibility, metadata and required-interface accounting (including `icon_state`), validation errors, strict-cycle stale/fresh behavior, and handle destruction ordering. Final independent review found no critical or high-severity issues. The loopback implementation and production smoke validation are complete for the documented x86-64 scope.

## Issues encountered and solutions

### 1. Bazel version mismatch

The workspace requires Bazel 9.3.1, while the installed Ubuntu engine was Bazel 9.3.2. The engine was close enough for toolchain analysis and this target build, but version alignment should be addressed before relying on the setup broadly.

### 2. QNX SDK environment was missing from Bazel actions

Sourcing `qnxsdp-env.sh` made direct `qcc` probes work, but Bazel actions initially ran without the QNX environment and reported that `QNX_HOST` and `QNX_TARGET` were unset.

**Solution:** `intrinsic-core/local.bazelrc` forwards these variables and the relevant configuration paths with `--action_env`:

- `QNX_HOST`
- `QNX_TARGET`
- `QNX_CONFIGURATION`
- `QNX_CONFIGURATION_EXCLUSIVE`
- `PATH` including QNX host and common binaries

### 3. QNX license visibility in Bazel actions

The direct compiler probe confirmed the local QNX SDP 8.0 Education license was valid. Bazel still initially reported failure to open `/etc/qnxlicenses.lck` because the action environment did not include the QNX configuration variables and complete PATH.

**Solution:** forward the QNX configuration variables and restart the Bazel server so actions receive the updated environment. License credentials are not stored in this repository.

### 4. Missing QNX C++ and math runtime libraries at link time

The first attempt to link `axis_angle_kinematics_test` compiled all objects but failed with unresolved libc++, C++ ABI, and math symbols such as `std::__2::*`, `operator delete`, and `sqrt`.

**Solution:** verify a direct QNX `qcc -Vgcc_ntox86_64_cxx` probe with `-lc++ -lm`, then add `-lc++ -lm` to the toolchain's enabled QNX link feature. The test executable then linked successfully. Bazel emitted harmless warnings that `-pthread` is unnecessary for QNX.

### 5. Unsupported sysroot flags

Bazel generated `--sysroot=/home/qachee/qnx800_2/target/qnx/x86_64`, which QNX `qcc` rejected as an unknown option. Direct probes also confirmed that `-isysroot` is unsupported.

**Solution:** do not set Bazel `builtin_sysroot` to the architecture-specific path. QNX `qcc` selects the target sysroot from its `-Vgcc_ntox86_64_cxx` or `-Vgcc_ntoaarch64le_cxx` variant.

### 5. QNX dependency-file generation incompatibility

The normal Bazel compile form, including `-MD -MF <depfile>`, caused qcc to report:

```text
Can't specify -P, -C, -E, -c or -S with -o and have multiple files
```

**Solution:** add a toolchain dependency-file feature that emits:

```text
-Wp,-MD,<depfile>
```

This was verified with a standalone qcc object compilation and then used successfully by Bazel.

### 6. Unsupported Clang/GCC warning options

The upstream `.bazelrc` applied options that QNX's GCC frontend rejected:

- `-Wthread-safety-beta`
- `-Wno-everything`
- `-Wno-nullability-completeness`
- `-Qunused-arguments`

**Solution:** remove these options from the cross-build path. The QNX toolchain supplies its own warning behavior; this does not change Intrinsic source code.

### 7. Bazel absolute include validation

After compilation began, Bazel rejected QNX system and C++ headers as non-builtin absolute includes.

**Solution:** list the QNX SDK system/C++ include roots, relevant QNX subdirectories, and the QNX GCC builtin include directory in `cxx_builtin_include_directories` in `qnx_toolchain/qnx_toolchain_config.bzl`.

Verified roots include:

```text
/home/qachee/qnx800_2/target/qnx/usr/include
/home/qachee/qnx800_2/target/qnx/usr/include/c++/v1
/home/qachee/qnx800_2/target/qnx/usr/include/c++/v1/__config
/home/qachee/qnx800_2/target/qnx/usr/include/c++/v1/__type_traits
/home/qachee/qnx800_2/target/qnx/usr/include/c++/v1/__availability
/home/qachee/qnx800_2/target/qnx/usr/include/sys
/home/qachee/qnx800_2/target/qnx/usr/include/x86_64
/home/qachee/qnx800_2/host/linux/x86_64/usr/lib/gcc/x86_64-pc-nto-qnx8.0.0/12.2.0/include
```

## Reusable porting guidance

1. Verify direct `qcc` compilation before debugging Bazel.
2. Treat Bazel's host environment and action environment separately.
3. Use QNX compiler variants to select the sysroot instead of GNU sysroot flags.
4. Expect qcc to reject Clang-specific warning controls inherited from Linux builds.
5. Check dependency-file generation early; qcc needs the preprocessor `-Wp,-MD,...` form for this Bazel setup.
6. Add every implicit QNX SDK include root to the toolchain metadata before interpreting absolute-include errors as source problems.
7. Keep validation at compile/link time. Target execution remains a human-only step under this project.

## 2026-12-05 — keepalive fix applied; build failed at libc patch application (`/tmp/qnx_icon_build_keepidle6.log`)

Applied: libc `TCP_KEEPIDLE = 256` moved to the QNX 8 `else` branch; socket2 0.6.4 regenerated from pristine without the four keepalive-time hunks; both copied to `/tmp/zenoh-rebuild.RfUDsj`; outer `zenoh-c-qnx-platform-triples.patch` and repo `zenoh-c-qnx-socket2-0.6.4.patch` regenerated. Host checks passed: GNU `patch --dry-run --batch --fuzz=0 -p1` on both nested patches, `git apply --cached --check` on the outer overlay.

Result: BUILD FAILED during analysis (fetch of libc 0.2.186); no compilation, so the fix itself is untested.

```
Error applying patch .../external/zenoh-c+/libc-qnx-full.patch: in patch applied to .../libc-0.2.186/src/unix/nto/mod.rs: could not apply patch due to CONTENT_DOES_NOT_MATCH_TARGET, error applying change near line 2482
```

Likely cause (inferred, not yet verified by build): regeneration with `diff -ru` plus header cleanup dropped the `diff --git` lines (old patch had 3, new has 0). Line 2482 is the last `src/unix/mod.rs` hunk, which Bazel's patcher attributes to the following file, `nto/mod.rs`. GNU patch accepts the file, so the dry run did not catch it. The socket2 patch has the same format.

Next action: add `diff --git a/<path> b/<path>` before each file header in both nested patches (repo socket2 copy too), `git add`, regenerate the outer overlay, rebuild.

## 2026-12-05 — Production ICON runtime: BUILD PASSED - NOT RUNTIME TESTED

Target `//tests/qnx_workflow:qnx_icon_runtime`, log `/tmp/qnx_icon_build_batch13.log` (`--spawn_strategy=local --jobs=4 --bazelrc=/dev/null`). Earlier failures and fixes: `docs/debugging-log.md`.

- ELF 64-bit x86-64 PIE, interpreter `/usr/lib/ldqnx-64.so.2`.
- NEEDED: `libm.so.3 libc++.so.2 libsocket.so.4 libc.so.6 libgcc_s.so.1` plus the built `librosidl_typesupport_introspection_{c,cpp}_identifier.so` (no RUNPATH: needs `LD_LIBRARY_PATH`).
- Saved copy: `build/m13-runtime-output/` (unstripped 305 MiB, stripped 137 MiB, `lib/`, `SHA256SUMS`).
- Link warnings: SDK `crtn.o` lacks `.note.GNU-stack`, and GNU_STACK is RWE (executable stack). Not yet addressed.
- Incremental result: this was not verified by a from-scratch rebuild.

## 2026-12-05 — earlier milestone targets against commit 207d8a26: BUILD PASSED - NOT RUNTIME TESTED

29 targets (IPC futex/lockstep/shared memory, HAL, loopback, kinematics test, controller bridge, server libs, cc_client and session tests, `//tests/qnx_workflow:all` incl. the runtime) built for QNX x86-64. Incremental build, `--bazelrc=/dev/null`; the only uncommitted paths in `intrinsic-core` are not referenced by build files. AArch64, a from-scratch build and the default `.bazelrc` were not checked. Earlier runtime results apply to the earlier binaries, not these rebuilds.

## 2026-12-05: milestone 18 reduced tending demo — BUILD PASSED - NOT RUNTIME TESTED

QNX (qcc, sandboxed host actions) builds: `qnx_world_server`,
`qnx_icon_runtime`, `qnx_tending_client`, `loopback_hardware_module_main`,
and tests `qnx_thread_scheduling_test`,
`loopback_joint_command_state_integration_test`, `shared_memory_manager_test`,
`shared_memory_lockstep_test`. Package: `build/m19-tending/`.
Host (Linux, not QNX evidence): loopback 2/2, shared memory 2/2 and 4/4 tests
passed; end-to-end tending run completed 2 cycles.

Runtime: the 9 tests above passed on the QNX VM via the approved runner (`test-results/qnx_tests_20261205_223319.log`).

## 2026-12-06: approved runner on the VM at 192.168.122.63
- The runner pin was moved from .64 to .63 (script, manifest, CLAUDE.md, agent file, docs) after the developer moved the VM.
- `qnx-test-runner` refused: its definition is loaded at session start and still said .64. At the developer's direct instruction in chat, a one-off general-purpose agent ran only `scripts/qnx-test-runner.sh`.
- Result: Attempt 1/3, `RESULT: PASSED` (reported by the agent; the log file itself has no RESULT line). Log `test-results/qnx_tests_20261206_003157.log`, manifest SHA256 2217b8d3...; checked in the log: 8 gtest suites `[  PASSED  ]`, 0 `[  FAILED`.
- Notes: the script prints `realpath` errors for stale `build/m8-ipc-output` and `build/omts-demo-output` paths (no effect on the result); the RTCL fake-session warning about `not_trigger` is expected log noise, not a failure.
- New `qnx-test-runner` sessions load the .63 definition.

## 2026-12-06: second approved runner run on .63 (fallback agent)
- Log `test-results/qnx_tests_20261206_003505.log`, manifest SHA256 2217b8d3...; attempt 1/3, `RESULT: PASSED`, exit 0 (as reported by the agent). Checked in the log: 8 gtest suites PASSED, 0 FAILED; `malloc_guard` probe `EXPECTED_UNSUPPORTED` (stub guard, expected). Same `realpath` warnings for the two stale output dirs as before.
- This run does not test allocations in the realtime loop; that needs the rtmalloc checks (`build/m19-tending/RTMALLOC.md`), which the runner cannot execute.

## 2026-12-06: runner `preload_probe` mode and rtmalloc self-test on .63
- New runner mode `preload_probe` (see `docs/automated-testing.md`), independently reviewed; manifest entry `rtmalloc_self_test` runs `build/rtmalloc/rtmalloc_test` under `LD_PRELOAD=librtmalloc.so` with the unwind libraries staged.
- Final run `test-results/qnx_tests_20261206_004414.log`: attempt 1/3, `RESULT: PASSED`, exit 0 (as reported by the fallback agent). Checked in the log: no ASSERTION_FAILURE/RUNTIME_FAILURE/TIMEOUT, 8 gtest suites PASSED, 0 FAILED. The report attributes 7 allocations at 2 call sites (`malloc x6`, `calloc x1`) to thread `rt-loop` only; thread `worker` is absent.
- Evidence level: the allocation checker works on QNX (loads with its libraries, classifies by thread name, reports call sites). It says nothing yet about allocations in the ICON/module realtime loops. Earlier runs the same day failed for missing libunwind libraries, a missing `btl_get_backtrace` symbol, and an over-strict test assertion; see `docs/debugging-log.md`.

## 2026-12-06: real Universal Robots hardware module builds for QNX x86_64
- `//intrinsic_control/intrinsic/icon/hardware_modules/universal_robots:{rtde_ur_driver,ur_module,ur_module_main}` cross-compile and link (BUILD PASSED - NOT RUNTIME TESTED). Fixes: `urcl-qnx-endian.patch` (QNX branch in `portable_endian.h`, `<net/netbyte.h>`), wired by a `single_version_override` for `universal-robots-client-library` 2.17.0; fallback returns after exhaustive switches in `ur_module.cc` and `ur_prefilter_factory_core.cc`. Exported as `patches/0005-Build-UR-module-for-QNX.patch`.
- Not tested: no UR simulator or robot has been connected. A software simulator (docker `universalrobots/ursim_e-series`, ~2 GB) was not pulled: host disk is 92% full.

## 2026-12-06: ICON production runtime cross-compiles for QNX aarch64 (BUILD PASSED - NOT RUNTIME TESTED)
`//tests/qnx_workflow:qnx_icon_runtime` with `--platforms=//qnx_toolchain:qnx_aarch64le`: 334 MB ELF (machine AArch64), 0 errors, Bazel "Build completed successfully" (verified in the log, not only the exit code). Also the lockstep test builds for aarch64 (20 MB).
Changes (patch `patches/0010-Build-ICON-runtime-for-QNX-aarch64.patch`): `qnx-rustc-wrapper.sh` maps `aarch64-unknown-nto-qnx800` to the SDK target `aarch64-unknown-qnx`; new `qnx-rustc-linker-aarch64.sh`; aarch64 Rust stdlib group and triple registered in `qnx_toolchain`; `qnx_aarch64le` platform gained the `@rules_rs//rs/platforms/constraints:qnx800` constraint (without it the Rust crates were "incompatible"); `getrandom-0.2.17-qnx.patch` wired through `zenoh-c-qnx-platform-triples.patch` (aarch64 pulls this older getrandom, which the x86_64 build did not).
Not done: no aarch64 target to run on (the runner VM is x86_64), so no runtime evidence; the loopback/UR module binaries and the test binaries have not been built for aarch64 yet.

## 2026-12-06: aarch64 module/client/world-server binaries and package (BUILD PASSED - NOT RUNTIME TESTED)
Built with `--platforms=//qnx_toolchain:qnx_aarch64le` (Bazel "Build completed successfully", 0 errors, verified in the log): `ur_module_main` (118 MB), `loopback_hardware_module_main` (108 MB), `qnx_tending_client` (100 MB), `qnx_world_server` (254 MB); all ELF machine AArch64. Package `build/aarch64/` (stripped with `aarch64-unknown-nto-qnx8.0.0-strip`, 383 MB, with `lib/` aarch64 rosidl libraries, configs, UR script/recipes, `SHA256SUMS`, `RUN-aarch64.md`; not committed, regenerate with the steps in that file's header). The UR config has `CHANGE_ME` IP placeholders. No aarch64 target exists in this project; no runtime evidence.
