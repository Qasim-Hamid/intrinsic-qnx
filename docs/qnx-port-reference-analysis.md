# Analysis of Existing Host-Side and On-Target QNX Ports

## Sources inspected

The local QNX ports trees were inspected read-only:

```text
/home/qachee/qnx-hackathon/qnx_ports/build-files/ports
/home/qachee/qnx-hackathon/qnx_ports/aports
```

Relevant examples included `abseil-cpp`, `boost`, `libportal`, and `libgcrypt`.

## Reusable host-side build conventions

The `abseil-cpp` port provides a strong reference for host-side QNX CMake builds:

- Require `QNX_HOST` and `QNX_TARGET` before configuring.
- Set `CMAKE_SYSTEM_NAME=QNX`.
- Use `$QNX_HOST/usr/bin/qcc` for C and assembly and `$QNX_HOST/usr/bin/q++` for C++.
- Select the target compiler variant with `-Vgcc_nto${CMAKE_SYSTEM_PROCESSOR}`.
- Use architecture-specific `nto*-ar` and `nto*-ranlib` tools.
- Define `_QNX_SOURCE`.
- Add the generic QNX SDK root, architecture-specific SDK root, and optional architecture-specific staging root to CMake's find roots.
- Add staging include and library paths explicitly when dependencies are installed outside the base SDP.

The local Abseil port's `common.mk` expresses this model as:

```text
CMAKE_FIND_ROOT_PATH := $(QNX_TARGET);$(QNX_TARGET)/$(CPUVARDIR);$(INSTALL_ROOT)/$(CPUVARDIR)
-I$(QNX_TARGET)/$(PREFIX)/include
-I$(INSTALL_ROOT)/$(PREFIX)/include
-D_QNX_SOURCE
```

This corroborates the Bazel setup's separation between generic SDK headers and architecture-specific runtime/toolchain files. It also supports the decision to use the QNX compiler variant for target selection rather than passing GNU `--sysroot` flags, which QNX `qcc` rejects in this project.

## Dependency and target-testing lessons

The Abseil README says:

- The host-side ports are supported from a Linux host.
- GoogleTest should be built/installed into the same SDP or staging area before building tests.
- `muslflt` may be useful for consistent math behavior and some test expectations.
- Target testing may require package-specific data such as the timezone database (`TZDIR`).
- Target test deployment copies binaries and required libraries separately.

These are useful patterns, but they are not universal requirements for `axis_angle_kinematics_test`: the manually tested executable resolved its QNX system dependencies from the target and passed without a separate library bundle or timezone-data setup.

## On-target aports evidence for ICON IPC

The aports tree adds important negative evidence:

- `extra/libportal/APKBUILD:7` contains the maintainer note `need to figure out memfd_create on QNX`. This shows that an existing QNX port still treats `memfd_create` as unresolved rather than assuming a drop-in implementation.
- `extra/libgcrypt/0001-qnx-mlock-noop.patch` excludes `__QNX__` from its `HAVE_MLOCK` path and comments that enabling it requires checking and enabling the relevant `procmngr` capability. This indicates that QNX `mlock` behavior is privilege/configuration-dependent; successful compilation alone is not sufficient evidence for page locking.
- The local aports search found no entries for `MAP_LOCKED`, `shm_open`, `PTHREAD_PROCESS_SHARED`, or a futex replacement. Their absence does not prove those APIs are unavailable, but it means the existing port collection does not answer ICON's semantic requirements.

These findings make the ICON shared-memory plan more conservative:

1. Keep Linux `memfd_create` as an explicit unresolved design wall.
2. Do not silently turn `mlock` into a no-op or assume it works with Linux semantics.
3. Probe and manually validate QNX page-lock permissions/configuration before preserving the real-time page-fault guarantee.
4. Treat process-shared synchronization and futex replacement as separate evidence-gathering tasks.

## IPC relevance

The existing Boost Interprocess QNX patch inspected only adds `<fcntl.h>` under `__QNX__`; it is not proof that Boost's complete interprocess implementation matches ICON's required semantics.

The next shared-memory phase still needs direct QNX compile/link probes and human-run target tests for:

- `mmap`, `munmap`, `MAP_SHARED`, and `MAP_LOCKED`.
- `mlock`/page-lock behavior and required `procmngr` configuration.
- `ftruncate` and `fstat` on the selected backing object.
- Process-shared semaphore behavior.
- A QNX replacement for Linux `memfd_create`.

## Conclusion

The local QNX ports materially strengthen the build approach and provide reusable toolchain/staging conventions. The on-target aports also confirm that two important ICON questions—`memfd_create` and usable `mlock` semantics—remain open in the broader QNX porting ecosystem. They should be used as build-system and risk references, while the IPC API decisions remain evidence-driven through focused QNX probes and target validation.
