# Intrinsic Core → QNX SDP 8.0 Porting Plan

## Scope and evidence

This document records the initial read-only dependency and portability analysis requested before source changes. No Intrinsic Core source files were modified and no tests or QNX binaries were executed.

Repository evidence collected from:

- Upstream checkout: `intrinsic-core`, revision `f93e479f` (`Internal changes from Intrinsic`).
- Project checkout: revision `0ad6d48` (`Initial QNX Intrinsic Core porting setup`).
- QNX SDP compiler: `/home/qachee/qnx800_2/host/linux/x86_64/usr/bin/qcc`.
- With `QNX_HOST=/home/qachee/qnx800_2/host/linux/x86_64` and `QNX_TARGET=/home/qachee/qnx800_2/target/qnx8`, `qcc -V` reports QNX 8.0 targets for `gcc_ntox86_64` and `gcc_ntoaarch64le`, including C++ variants.
- Bazel 9.3.2 is now installed on the development host. A host-side QNX C++ toolchain was added under `intrinsic-core/qnx_toolchain/` and registered in `MODULE.bazel`.

The QNX project instructions require host-side SDP cross-compilation and prohibit executing QNX binaries, deploying artifacts, connecting to a target, or starting QEMU. Those restrictions remain in force for all later stages.

## Candidate areas

### 1. ICON shared-memory IPC

The implementation is under:

- `intrinsic-core/intrinsic_control/intrinsic/icon/interprocess/shared_memory_manager/`
- `intrinsic-core/intrinsic_control/intrinsic/icon/interprocess/shared_memory_lockstep/`
- `intrinsic-core/intrinsic_control/intrinsic/icon/interprocess/`

The shared-memory manager is a substantial but important boundary. Its Bazel targets are split into useful layers:

- `segment_header`: shared metadata and process-shared semaphore state.
- `memory_segment`: mapping and lifetime wrapper.
- `domain_socket_utils`: Unix-domain-socket discovery/descriptor exchange.
- `shared_memory_manager`: allocation, mapping, and registration.
- `domain_socket_server`: server/threading and hardware-interface integration.
- `shared_memory_lockstep`: higher-level lockstep coordination.

Observed Linux/POSIX portability points:

- `shared_memory_manager.cc:168-175` calls Linux `memfd_create`, which has no direct Linux-compatible assumption that can be carried to QNX without verification. This is the first major porting wall in the shared-memory path.
- `shared_memory_manager.cc:201-216` and `memory_segment.cc:90-109` use `mmap(..., MAP_SHARED | MAP_LOCKED, ...)` and `mlock`; QNX support and exact flag semantics must be confirmed with the SDP headers/compiler before choosing a replacement.
- `domain_socket_utils.cc` uses Unix-domain sockets and `sys/file.h`; QNX socket support and required link options must be checked when compiling that layer.
- `binary_futex.cc:17-55` includes `<linux/futex.h>`, `<sys/syscall.h>`, and directly invokes `SYS_futex`. This is Linux-kernel-specific and should not be included in the first cross-compile target. It will require a QNX synchronization implementation, likely based on QNX-native synchronization/message primitives or a carefully scoped portable fallback.
- The shared-memory BUILD target explicitly carries `-lrt` for Linux POSIX shared-memory functions (`shared_memory_manager/BUILD:62-68`). This link option must be validated rather than copied blindly to QNX.

Conclusion: this is the highest-value area, but not the smallest first build. It should be decomposed and ported incrementally, beginning with metadata/lifetime components before descriptor exchange and futex synchronization.

### 2. Hardware abstraction interfaces

The HAL is under `intrinsic-core/intrinsic_control/intrinsic/icon/hal/`. Relevant interfaces include:

- `hardware_interface_handle.h`
- `hardware_module_interface.h`
- `hardware_interface_registry.h`
- `hardware_module_proxy.h`
- `interfaces/icon_state.fbs` and `interfaces/hardware_module_state.fbs`

`hardware_interface_handle.h` is primarily a FlatBuffers and shared-memory wrapper. It does not itself contain an obvious Linux syscall, but it depends on `memory_segment.h`, `clock.h`, `current_cycle.h`, and generated FlatBuffers code. It therefore sits above the shared-memory portability boundary rather than being an independent first target. The full HAL manager additionally introduces threading, services, module lifecycle, and IPC dependencies.

Conclusion: preserve the HAL contracts, but postpone implementation targets until the shared-memory segment API is available. Header-only interface review can proceed in parallel without changing source.

### 3. Kinematics

The core ICON kinematics algorithm target is:

- `intrinsic_control/intrinsic/icon/control/algorithms:axis_angle_kinematics`
- Implementation: `intrinsic_control/intrinsic/icon/control/algorithms/axis_angle_kinematics.cc/.h`
- Existing test: `axis_angle_kinematics_test.cc`

Its BUILD definition depends on Intrinsic EigenMath and Abseil logging/checking, but the implementation uses standard `<cmath>` and Eigen operations; the source scan found no Linux headers, futexes, sockets, shared-memory calls, or QNX-specific APIs in this target. It is a useful ICON-facing numerical component with a narrow dependency surface and an existing unit test. It also provides an early validation of the QNX C++/Eigen/Abseil toolchain without first taking on Linux kernel IPC.

The broader `intrinsic_kinematics/intrinsic/kinematics` target is not as small as it first appears. Its BUILD dependencies include ICON realtime status/annotation utilities, Abseil containers/status, EigenMath, pose/math utilities, and OR-Tools `strong_int`. The IK targets add multiple solver implementations, flags, and further numerical dependencies. They should follow only after the smaller numerical target and foundational type targets are understood.

Conclusion: `axis_angle_kinematics` is the smallest useful component to cross-compile first. It is meaningful to ICON/control, has a focused BUILD target and test, and isolates toolchain/dependency issues from the known Linux-only IPC work.

## Recommended porting sequence

### Phase 0 — Toolchain and build plumbing (no source changes yet)

1. Establish the host-side QNX SDP environment using the verified `QNX_HOST` and `QNX_TARGET` values.
2. Determine whether the upstream Bazel graph can be used with QNX C++ toolchain rules. `bazel` is currently absent, so the first implementation step must either install/provide the approved host build tooling or create a narrowly scoped cross-compile harness that does not alter upstream source.
3. Confirm availability/locations of EigenMath, Abseil, FlatBuffers, and generated headers in the selected build path.

### Phase 1 — First cross-compile: ICON axis-angle kinematics

**Target:** `//intrinsic_control/intrinsic/icon/control/algorithms:axis_angle_kinematics`

**Status:** MANUALLY TESTED - PASSED

The host-side Bazel/QNX toolchain now compiles the library for `gcc_ntox86_64`. The produced archive is `bazel-bin/intrinsic_control/intrinsic/icon/control/algorithms/libaxis_angle_kinematics.a`. The AArch64 variant has not yet been built. Compile the existing test executable later, but do not execute it on QNX. Cross-compile (but do not execute) its existing test executable. This phase should identify baseline issues such as C++ standard selection, Eigen alignment/compiler options, Abseil linkage, and QNX header compatibility without requiring shared memory or Linux syscalls.

### Phase 2 — Shared-memory metadata foundation

**Targets:** `segment_header`, then `memory_segment`.

**Current status:** `segment_header`, `memory_segment`, both `shared_memory_manager` tests, and the initial QNX POSIX `BinaryFutex` tests are MANUALLY TESTED - PASSED when run as QNX `root`. The unprivileged `qnxuser` run still fails at `mlock()` with `Operation not permitted`. Cross-process BinaryFutex synchronization remains open. Details are recorded in `docs/porting-progress.md`, `docs/build-results.md`, `docs/shared-memory-target-test.md`, and `docs/binary-futex-target-test.md`.

Before editing, compile small probes against QNX SDP headers for `sem_t`, process-shared semaphore attributes, `mmap`, `MAP_SHARED`, `MAP_LOCKED`, `mlock`, `ftruncate`, and descriptor-based `fstat`. Record command output in `docs/build-results.md` when this phase begins. Avoid claiming support based only on the generic platform skill.

Likely source decision points:

- Replace or redesign `memfd_create` in the manager using a verified QNX-supported named shared-memory or file-backed mapping mechanism.
- Verify whether `MAP_LOCKED` is available and whether `mlock` has the required privilege/limit behavior on the target; keep the real-time page-locking intent rather than silently dropping it.
- Confirm process-shared semaphore behavior for the segment header.

### Phase 3 — Descriptor exchange and manager

**Targets:** `domain_socket_utils`, `shared_memory_manager`, then `domain_socket_server`.

Validate Unix-domain socket address structures, descriptor passing, filesystem/path behavior, and QNX socket linkage. The existing `-lrt` link option must be tested against actual QNX link output. Keep the manager and socket server separate so failures identify either shared-memory creation or IPC exchange.

### Phase 4 — Lockstep and realtime synchronization

**Targets:** `shared_memory_lockstep`, then the futex-based primitives.

`binary_futex` is the largest platform-specific blocker because it directly includes Linux futex headers and uses the Linux syscall ABI. Select a QNX-native synchronization design only after measuring the required semantics: process-private versus process-shared operation, timeout/deadline behavior, wake-one versus wake-all, close/unblock behavior, and real-time allocation/blocking constraints. Add a platform-isolated implementation rather than weakening the Linux implementation globally.

### Phase 5 — HAL interfaces and hardware module layers

Once segment access and synchronization are available, cross-compile `hardware_interface_handle`, registry/proxy code, and the simplest fake/loopback hardware module. Then address module manager/server dependencies. Hardware device drivers and fieldbus implementations should remain out of scope until the core HAL contracts build.

### Phase 6 — Kinematics types and IK

Proceed from foundational kinematics types (`kinematics`, `state_values`, `model_interface`, `group`) to the solver interfaces and individual IK solvers. Defer calibrated/runtime-dependent implementations and OR-Tools-heavy paths until the core numerical and type dependencies are proven on QNX.

## Key risks and validation gates

- **Build-system risk:** The source uses Bazel macros and external repositories extensively; the host currently lacks `bazel`. Do not begin broad source porting until the approved cross-build route is reproducible.
- **Linux ABI risk:** `memfd_create` and futex syscalls are explicit Linux dependencies, not generic POSIX calls.
- **Real-time semantics risk:** `MAP_LOCKED`, `mlock`, process-shared synchronization, and wakeup deadlines affect correctness and determinism. A compile-only substitution is not sufficient.
- **Dependency risk:** HAL and full kinematics targets pull in generated FlatBuffers/Protobuf code, Abseil, EigenMath, OR-Tools, and Intrinsic utility libraries.
- **Runtime boundary:** Every QNX executable produced by later phases must stop at cross-compilation. Target execution, deployment, QEMU, and runtime claims are reserved for the human developer.

## Initial decision

Start with `axis_angle_kinematics` as the smallest meaningful cross-compilation unit. It provides an ICON/control result with no identified Linux-specific API and an existing test target. In parallel, prepare a separate evidence-driven design for the shared-memory path, beginning with `segment_header` and `memory_segment`; do not attempt the full manager, futex, or HAL server in the first porting change.
