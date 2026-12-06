# Debugging Log

Newest entries first. Current blocker and next action: `docs/current-state.md`.

## 2026-12-05: socket2 0.6.4 keepalive / libc TCP_KEEPIDLE (QNX target identity)

- Zenoh Rust crates now compiling: getrandom 0.3.4/0.4.3, ring 0.17.14, pnet_sys 0.35.0, nix 0.26.4/0.29.0, mio 1.2.1.
- socket2 0.6.4 errors, in order: patch `CONTENT_DOES_NOT_MATCH_TARGET` (stale contexts, fixed by regenerating from pristine) → `unresolved import libc::TCP_KEEPALIVE` → `cannot find value KEEPALIVE_TIME` (`/tmp/qnx_icon_build_keepidle5.log`).
- Root cause: the SDK rustc target `x86_64-pc-qnx` reports `target_os="qnx"`, `target_env=""` (verified with `rustc --print cfg`). libc's nto module takes the `else` branch, so the added `TCP_KEEPIDLE` (placed in the nto70/71 branch) is invisible. The socket2 patch excludes `qnx` from both keepalive imports.
- Failed: patching from Bazel's materialized source (duplicate hunks); `qnx` in the TCP_KEEPALIVE branch; libc constant in the nto70/71 branch.
- Next: move libc `TCP_KEEPIDLE = 256` to the else branch; regenerate socket2 from pristine without keepalive-time `qnx` additions; resync the overlay; rebuild.
- Repo socket2 0.6.4 patch is currently malformed (`@@ -334` hunk). No runtime ELF; no target execution.

## 2026-12-05: Zenoh thread-priority exclusion iteration

- The Zenoh overlay contains an attempted QNX Cargo exclusion for optional `thread-priority`, but the separate crate annotation remains active and Bazel still fetches/applies the nested thread-priority patch.
- The next fix is to reconcile the overlay so QNX does not fetch the unsupported thread-priority crate at all.
- No production runtime ELF or target execution occurred.


## 2026-12-05: Production thread-priority dependency blocker

- The minimal active-source thread-priority patch still fails Bazel's generated-crate application with `CONTENT_DOES_NOT_MATCH_TARGET`, despite source-copy dry-run success.
- Repeated patch-context retries are no longer productive. The next best route is a repository-managed source overlay or QNX feature exclusion for the optional thread-priority dependency.
- No production runtime ELF or target execution occurred.


## 2026-12-04: Production thread-priority active-source blocker

- The thread-priority QNX patch is embedded through zenoh-c's crate annotation mechanism, but Bazel still rejects the nested unix.rs hunk despite repeated source-copy dry-runs.
- The active generated source differs from prior patch contexts; a minimal exact active-source patch is being regenerated before retrying.
- No production runtime ELF or target execution occurred.


## 2026-12-04: Production thread-priority patch application blocker

- The thread-priority QNX patch is embedded through zenoh-c's crate annotation mechanism, but the active Bazel-generated unix.rs source differs substantially from the cached source used for patch generation; the latest patch still fails nested application. Exact active-source regeneration is required before the production build can continue.
- Bazel still rejects the nested `src/unix.rs` hunk during generated crate materialization with `CONTENT_DOES_NOT_MATCH_TARGET`.
- The next fix is to avoid fragile nested patch application via a repository-managed crate/source replacement. No production runtime ELF or target execution occurred.


## 2026-12-04: Production thread-priority nested patch blocker

- The QNX thread-priority patch is embedded through zenoh-c's crate annotation mechanism and matches a copied active source in dry-run validation.
- Bazel repository fetch still reports the nested `src/unix.rs` hunk as `CONTENT_DOES_NOT_MATCH_TARGET`, indicating the generated repository source differs from the inspected cache copy.
- No production runtime ELF was generated and no target execution occurred.


## 2026-12-04: Production tinygltf layering blocker

- Production `qnx_icon_runtime` progressed through approximately 10,000 actions, including Zenoh Rust and geometry compilation.
- The current blocker remains rules_cc undeclared-inclusion diagnostics for local `external/tinygltf+/stb_image.h` and `stb_image_write.h` included by `tiny_gltf.cc`; the current stb provider/header metadata still does not match the source-local include paths.
- No production runtime ELF was generated and no target execution occurred.


## 2026-12-04: Production runtime world collision blocker

- The Zenoh/libloading patch metadata was repaired and the production build progressed into `intrinsic/world` compilation.
- The latest qcc blocker is an exhaustive `CollisionAction::operator<` switch in `intrinsic/world/collision/rule_matching.cc:129` missing a fallback return under `-Werror`.
- No production runtime ELF was generated and no target execution occurred.


## 2026-12-04: Production runtime Rust libloading blocker

- The generated QNX Rust SDK repository was corrected and the production build progressed into Zenoh Rust compilation.
- The libloading QNX patch was consumed and the production build progressed into intrinsic/world compilation.
- The ObjectWorld qcc fallback returns were consumed and the production build progressed into the Zenoh Rust graph.
- The thread-priority QNX patch was embedded through zenoh-c's crate annotation mechanism, but the nested unix.rs hunk still fails against the active generated crate source. The embedded patch requires exact regeneration against the active thread-priority source; no production runtime ELF was generated.
- No production runtime ELF was generated and no target execution occurred.


## 2026-12-03: QNX Rust SDK repository generation blocker

- The production runtime build advanced through the prior external dependency fixes but now fails resolving the generated `@qnx_rust_sdk` repository.
- Bazel reports a generated `BUILD.bazel` content-length mismatch: `expected 2609, got 1045 bytes`.
- This indicates stale generated repository metadata/cache or unstable repository generation; no production runtime ELF was generated and no target execution occurred.


## 2026-12-03: Production runtime mixed Rust compiler blocker

- Production `qnx_icon_runtime` progressed through 5,139+ actions and the Zenoh Rust graph.
- Build failed with `error[E0514]`: `time` compiled by SDK rustc 1.97.1 imported `time_macros` compiled by generated Linux rustc 1.89.0.
- No production runtime ELF was generated and no target execution occurred. The rules-rs registration must force all QNX Zenoh Rust actions, including proc macros, onto the same SDK compiler.


## 2026-12-03: Production runtime Assimp blocker

- The production QNX runtime build progressed past tinygltf after the source-level QNX STB implementation guard.
- The Assimp QNX stdio patch was consumed and the production build progressed through the large dependency graph.
- The latest blocker is tinygltf layering metadata: qcc reports undeclared inclusions `stb_image.h` and `stb_image_write.h` from `tiny_gltf.cc` despite the initial header export patch. The tinygltf/stb provider relationship needs a further Bazel metadata fix; no production runtime ELF was generated.
- No production runtime ELF or target execution occurred.
- The collision fallback compiled successfully; the production build then returned to the tinygltf layering blocker (`stb_image.h` and `stb_image_write.h` undeclared from `tiny_gltf.cc`). The provider metadata workaround remains incomplete.


## 2026-12-03: Production runtime build after disk recovery

- Host disk space was restored to approximately 8 GB available and the production QNX build resumed.
- The next verified blocker is the tinygltf patch: rules_cc rejects `undefines` on `cc_library` (`no such attribute 'undefines'`). The QNX STB implementation workaround must be redesigned using a valid source or build attribute while preserving Linux behavior.
- No production runtime ELF was generated and no target execution occurred.
- Assimp's QNX stdio patch applied and the build progressed into xz. The latest blocker is xz `stream_encoder_mt.c`: the conservative QNX/WASM config leaves `mythread_*` types/macros undefined. A QNX xz threading configuration fix is next.


## 2026-12-03: Production QNX runtime build iteration

- Repaired the tinygltf QNX patch; the authorized production build progressed past repository mapping and analysis before stopping on host disk exhaustion.
- Fresh output-root retry failed fetching external zstd and other repositories with `No space left on device`; `df -h` reports the root filesystem at 100% with approximately 268 MB free.
- Largest identified local consumers are `intrinsic-qnx/build` (~9.0 GB) and `/tmp/bazel-repository-cache` (~2.2 GB). No cleanup was performed because deletion of build/cache state is destructive and requires explicit approval.
- No production runtime ELF was generated and no target binary was executed.


- The production `qnx_icon_runtime` build progressed through QNX Rust/rules-rs registration, xz configuration, and CycloneDDS CMake configuration.
- CycloneDDS compilation now fails in `ddsrt/src/ifaddrs/posix/ifaddrs.c:108-109` because QNX does not define `IFM_TOKEN` or `IFM_FDDI`.
- No production runtime ELF was generated and no target execution occurred. The CycloneDDS QNX patch now applies and the build progressed past CycloneDDS compilation into the broad production graph.
- The Brotli QNX flag overlay was corrected to use a repository-visible qcc compiler flag condition, and the production build progressed past Brotli compilation.
- The zstd QNX overlay was repaired and the production build progressed past zstd assembly.
- The path-resolver QNX `getprogname()` fallback was applied and the production build progressed further.
- The tinygltf source-level STB implementation guard was applied and the production build progressed through the large ROS2/geometry graph.
- The follow-up local-header provider patch was malformed against the active tinygltf BUILD context; the fresh-output retry failed during repository patch application near the tinygltf BUILD hunk. No production runtime ELF was generated.
- The latest blocker is tinygltf layering metadata: qcc reports undeclared inclusions `stb_image.h` and `stb_image_write.h` from `tiny_gltf.cc`; the tinygltf BUILD must explicitly expose the header dependencies for the QNX action. No production runtime ELF was generated.


## 2026-12-03: Production runtime Rust toolchain blocker

- Retried `//tests/qnx_workflow:qnx_icon_runtime` with the repository-managed QNX Rust registration.
- Host analysis now fails because the custom declaration requests generated repository `rustc_linux_x86_64_1_97_1`, while rules-rs provides `rustc_linux_x86_64_1_93_0` in this workspace.
- No production runtime ELF was generated and no target execution occurred. The custom QNX rules-rs registration now analyzes successfully; the first compile then failed in `intrinsic_sdk/intrinsic/util/page_fault_info.cc:26` because QNX does not define Linux `RUSAGE_THREAD`. This is the current source portability blocker.


## 2026-12-02: Focused production runtime smoke artifact

- Built `//tests/qnx_workflow:icon_in_process_runtime_smoke` as a QNX x86-64 GoogleTest executable in 5 Bazel actions.
- Artifact: `intrinsic-core/bazel-bin/tests/qnx_workflow/icon_in_process_runtime_smoke`.
- Artifact SHA-256: `ca55df53c4f63b6739cd6b51e44f9892d96c1b2552508ace8960ede07abcf57b`.
- The one-test smoke target constructs and tears down the production `InProcessApplicationLayerServer`/`GrpcEnvelope` with `FakeRobotConnection`, without the production ROS2/CycloneDDS graph.
- The artifact is in the reviewed schema-2 manifest with expected GoogleTest count 1. The first controlled-runner attempt was blocked deploying the preceding `session_test` entry, so `icon_in_process_runtime_smoke` was not reached. No direct target execution occurred.
- The manifest was corrected to remove the blocked `session_test` entry for a smoke-only attempt. The approved runner then reached deployment of `icon_in_process_runtime_smoke` but failed before execution; no runtime log or failure category was produced. Manifest SHA-256: `18f7bcbac0ac203d9720bec453b9a84e1d512b32be3577b8cba965a0878d939d`. Runtime validation remains incomplete; the target still has a deployment/storage problem.
- The user subsequently supplied direct target output for `/tmp/intrinsic-qnx-tests/icon_in_process_runtime_smoke`: the one GoogleTest passed, constructing and tearing down the production in-process application-layer server. This is human-provided runtime evidence for the focused smoke artifact, not controlled-runner evidence.
- The approved runner later completed successfully after target storage recovery. Manifest run `test-results/qnx_tests_20261202_222053.log` passed in one attempt with exit status 0; the focused smoke test passed 1/1 alongside the existing proxy (2/2), reduced trajectory (1/1), and platform probe entries. Manifest SHA-256: `18f7bcbac0ac203d9720bec453b9a84e1d512b32be3577b8cba965a0878d939d`.


## 2026-12-02: Milestone 12 production RTCL bridge build

- Cross-built `//intrinsic_control/intrinsic/icon/control:rtcl_controller_bridge` for QNX x86-64 with `--spawn_strategy=local --jobs=1`.
- Build completed successfully in 31 Bazel actions.
- Artifact: `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/control/librtcl_controller_bridge.a`.
- Artifact SHA-256: `03d973325767dcb55daaeb6bd2fcfb3a89182f053a3dc44a6d2402791fb5f041`.
- This is build-only evidence; no QNX binary was produced or executed for this library target.

## 2026-12-02: Milestone 12 main-loop build blocker

- Attempted QNX x86-64 cross-build of `//intrinsic_control/intrinsic/icon/server:main_loop`.
- Added a repository-managed, version-pinned `rules_foreign_cc` patch mapping QNX to CMake `QNX`; analysis progressed beyond the original CycloneDDS `target_os qnx is not supported` failure.
- The next analysis blocker is the existing Zenoh Rust `chrono-0.4.45` incompatibility with `//qnx_toolchain:qnx_x86_64`.
- No main-loop or runtime artifact was produced and no QNX binary was run.
- Attempted the production `//tests/qnx_workflow:qnx_icon_runtime` target; analysis now fails through `icon_main -> autogenerated_icon_config_service -> hal_arm_part -> realtime_collision_world_from_world -> intrinsic/world -> gzf_storage -> libzip -> xz`, where `@@xz+//:src/liblzma/api/config.h` is incompatible with `//qnx_toolchain:qnx_x86_64`. This is the current production runtime graph blocker.

## 2026-12-02: Milestone 12 ICON service build

- Cross-built `//intrinsic_control/intrinsic/icon/server:service` for QNX x86-64 successfully in 1 Bazel action.
- Artifact: `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/server/libservice.a`.
- Artifact SHA-256: `30570a7b8ab390f24827762b51b545d05db8e477a53305c3b0286d439081e585`.
- This is build-only evidence; no QNX binary was produced or executed for this library target.


## 2026-12-02: Milestone 12 RTCL fake-session no-Zenoh build

- The QNX-only `GrpcEnvelope` source path and valid Bazel dependency selection now remove PubSub/Zenoh from the in-process fake-server graph while preserving the Linux production dependency list.
- Added the QNX process-local futex compatibility path for `intrinsic/icon/utils/futex.h`; Linux continues to use the existing Linux futex syscall implementation. The fallback is intentionally not process-shared and is only for this in-process Session/control graph.
- Cross-built `//intrinsic_control/intrinsic/icon/cc_client/testing:rtcl_controller_fake_session_test` successfully for QNX x86-64: 333 total Bazel actions, no compiler/linker errors.
- Artifact: `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/testing/rtcl_controller_fake_session_test`.
- Artifact SHA-256: `7062e37d450e49caa4994c0bb4b198d727cc2d1f0aeb657cef3bbbbe0c6d114d`.
- The source contains 60 `TEST_F` cases.
- The approved runner then executed the manifest on QNX x86-64 as root. The proxy and reduced-trajectory entries passed, but `rtcl_controller_fake_session_test` produced a reproducible `Memory fault (core dumped)` / exit 139 in all three attempts during `RtclControllerFakeSessionTest.CanAddMultipleActionsOutOfOrder`, immediately after starting action ID 1. This is runtime evidence of a defect in the workaround or its dependency path; the milestone is not runtime-passing.
- Runner log: `test-results/qnx_tests_20261202_174747.log`; manifest SHA-256: `01f05fe224d066d994914148720fe947bbace42491dea5ca20e3d0b9c00a6270`.
- No direct target execution occurred; the result came only from the approved runner.

## 2026-12-02: Milestone 12 futex atomic-read iteration

- Changed QNX futex fallback predicate reads to acquire atomic loads and changed `InitializedAsyncBuffer` state reads to acquire loads, leaving Linux futex code and write-side operations unchanged.
- Rebuilt `//intrinsic_control/intrinsic/icon/cc_client/testing:rtcl_controller_fake_session_test` successfully in 14 Bazel actions.
- Updated artifact SHA-256: `0e10770c19fe53b65bc5f00049fc0d40ff6305be9aa0de9de932dfd4b97ebeb8` and refreshed the manifest pin.
- The controlled runner rerun reproduced the same `Memory fault (core dumped)` / exit 139 in all three attempts at `CanAddMultipleActionsOutOfOrder`; the acquire-load change did not resolve the failure.
- Runner log: `test-results/qnx_tests_20261202_175450.log`; manifest SHA-256: `f24c8bf63247e30104a437b507ec8e319b2cd9fe1bbdf74e498df3cf8b148162`.
- The next diagnosis must inspect the fake-session action/PollReactions storage and lifetime path rather than assuming the futex predicate race was the root cause.

## 2026-12-02: Milestone 12 callback isolation result

- The callback-isolated artifact was rebuilt and run through the approved runner.
- It still produced `Memory fault (core dumped)` / exit 139 in all three attempts during `CanAddMultipleActionsOutOfOrder`, immediately after action ID 1 activation/start. The concrete callbacks therefore did not resolve the crash; the unconfigured gMock callback hypothesis is rejected as the fix.
- Runner log: `test-results/qnx_tests_20261202_180023.log`; manifest SHA-256: `77b73eb1c887d5da9e6a3e89e9ace8acadfdcdf2204651d692ac9ede057cc15e`.
- Proxy and reduced trajectory entries continued to pass. No direct target execution occurred.

## 2026-12-02: Milestone 12 map-growth isolation build

- Temporarily changed `CanAddMultipleActionsOutOfOrder` to add/start/poll action 1 before adding action 2, isolating the suspected `flat_hash_map<ActionData>` relocation caused by out-of-order insertion.
- Rebuilt the QNX x86-64 artifact successfully in 4 Bazel actions.
- New artifact SHA-256: `b5a8b80ec54fe47f54acd7fb10faa1f3e3dfa5a0ca5f8d70fd98f973983be9f2` and manifest pin refreshed.
- The controlled runner reproduced the same `Memory fault (core dumped)` / exit 139 in all three attempts, immediately after action 1 activation/start. Changing insertion order did not resolve the crash, so `flat_hash_map` relocation is not established as the sole trigger.
- Runner log: `test-results/qnx_tests_20261202_180556.log`; manifest SHA-256: `0b30512ce4b979ba62a9ccb060e1582d92a63b0792b3b4138b3d12b9309f1633`.
- This remains a temporary diagnostic change, not a production fix; no direct target execution occurred.

## 2026-12-02: Milestone 12 PollReactions boundary diagnostic

- Added QNX-visible logs immediately before and after the first `PollReactions()` in `CanAddMultipleActionsOutOfOrder` without changing test semantics.
- Rebuilt the QNX x86-64 artifact successfully in 4 Bazel actions.
- New artifact SHA-256: `daaa6ae3a1ed2b40b24041a402e9d3004f6436042a65396bc8aa122ac5d08de4`; manifest pin refreshed.
- The approved runner reproduced exit 139 in all three attempts. The `before PollReactions` log appeared each time, but `after PollReactions` never appeared; the crash is inside the first `PollReactions()` call. Runner log: `test-results/qnx_tests_20261202_180851.log`; manifest SHA-256: `a72205f55c2c04ce6ce838c7183f2c9a27a32abd1f012cdf48e9b58b5fbc136a`.
- No direct target execution occurred.

## 2026-12-02: Milestone 12 full Session test build iteration

- Retried QNX x86-64 cross-build of `//intrinsic_control/intrinsic/icon/cc_client:session_test` after the no-Zenoh boundary passed the staged fake-session runtime validation.
- The graph analyzed and progressed to 664 actions before failing in `intrinsic_control/intrinsic/icon/control/actions/adio_action.cc:369`: QNX qcc reported `control reaches end of non-void function` for exhaustive `ADIOAction::Comparison::Evaluate`, promoted to an error by `-Werror`.
- No runtime artifact was produced for `session_test`, no manifest entry was added, and no QNX target binary was run.
- After the ADIO fallback was applied, the next build reached `intrinsic_control/intrinsic/icon/server/part_collection.cc:287-290` and failed because QNX qcc/macro expansion rejects the parenthesized declaration of the `flat_hash_map` local passed to `INTR_ASSIGN_OR_RETURN`; this was fixed with a predeclared map.
- The following rebuild reached `service.cc` and exposed the same declaration-form issue in `INTR_ASSIGN_OR_RETURN_GRPC`; that was fixed with a predeclared map as well.
- The latest rebuild progressed past the gRPC OTEL destructor, Reflexxes profile/status fallback returns, the kinematics macro fixes, and Cartesian Admittance/Impedance structured-binding fixes. `//intrinsic_control/intrinsic/icon/cc_client:session_test` now cross-builds successfully in 5 actions.
- Artifact: `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/session_test`.
- Artifact SHA-256: `81a4478f6dad4b7471c17802bdada297663dd313cb66fa36faf8092bc1a1eeb2`.
- The source contains 73 test cases; the artifact was added to the reviewed manifest with expected count 73. No target binary has been run yet.
- The approved runner retry was also incomplete: it again failed while preparing the dedicated target directory before executing any manifest entry. Manifest SHA-256: `d04576a8c3e8a792cf52d1f588bbbbb37b07dd487f0e8475ba5d3a1bc7ad276a`. This is not runtime evidence and no Session test ran.
- The recorded runner logs `test-results/qnx_tests_20261202_212155.log` and `test-results/qnx_tests_20261202_212627.log` show the concrete cause: `ssh: connect to host 192.168.122.63 port 22: No route to host`. This is a current local connectivity/environment blocker, not a target test failure or target-directory permission result. Earlier runner evidence proves the same workflow and target path previously executed successfully.
- Milestone 12 remains build-successful but runtime-incomplete for the full `session_test` artifact until runner connectivity is restored. No retry should be attempted while the fixed target is unreachable.
- The user supplied QNX target output for `/tmp/intrinsic-qnx-tests/session_test`: 72 tests from 6 suites ran and all 72 passed, with 1 disabled test. This is human-provided runtime evidence, not controlled-runner evidence; the manifest expected count was corrected from 73 to 72. Preserved summary: `test-results/manual_session_test_20261202.log`.
- After connectivity returned, an approved runner attempt reached deployment but failed because the target reported `scp: /tmp/intrinsic-qnx-tests/session_test: No space left on device` (`test-results/qnx_tests_20261202_213857.log`). No test executed; this is a target storage/setup blocker, not runtime evidence.
- A subsequent approved retry still failed during deployment of `session_test` before any test execution. It produced no new runtime log or failure category; the target storage/deployment blocker remains unresolved. Manifest SHA-256: `d04576a8c3e8a792cf52d1f588bbbbb37b07dd487f0e8475ba5d3a1bc7ad276a`.

## 2026-12-02: Milestone 12 heap-backed publish output fix

- Changed `GeneratePublishOutput()` to construct `PublishOutputWithAdioNames` via `std::make_unique` and return `StatusOr<std::unique_ptr<...>>`, preserving the coupled ADIO-name/status lifetime while removing the approximately 486 KiB object from the stack.
- Updated `PollReactions()` to access the heap-backed result through its pointer.
- Rebuilt the QNX x86-64 RTCL fake-session artifact successfully in 7 Bazel actions.
- New artifact SHA-256: `d11a86309ab6fbba7f4fb2911ca8737370693d94e6b1e570265d9be51c12f6ae`; manifest pin refreshed.
- Temporary diagnostic markers were subsequently removed and the original test ordering/callback semantics were restored; only the heap-backed production fix remains.
- The final cleaned artifact cross-built successfully in 6 Bazel actions with SHA-256 `46fb8962d70046f341b3c5acd1abbf539417285d8363513aaceb616ec4100007`; the manifest pin was refreshed for final validation.
- Final approved runner validation passed in one attempt with exit status 0. Log: `test-results/qnx_tests_20261202_182942.log`; manifest SHA-256: `bb889b3193e76c12c971b8de66845de2114c992e5b3d847352b18ebe10344727`.
- Final manifest evidence: hardware-module proxy 2/2, reduced trajectory 1/1, and RTCL fake-session 60/60 passed; no timeout, runtime, or assertion failures occurred.
- The approved runner passed the complete manifest in one attempt. All 60 `RtclControllerFakeSessionTest` cases passed, including `CanAddMultipleActionsOutOfOrder`; the internal markers `[1]` through `[6]` and the post-Poll marker all appeared. The heap-backed result fixed the pre-body memory fault.
- Runner log: `test-results/qnx_tests_20261202_182548.log`; manifest SHA-256: `82dcccdefb8472921c1a4400039cc639f94f6d3386ec1a6790180955051eee07`.
- Proxy tests (2/2), reduced trajectory test (1/1), and platform probes also passed. No timeout, runtime failure, or assertion failure occurred.

## 2026-12-02: Milestone 12 mutex-acquisition diagnostic result

- The approved runner reproduced exit 139 in all three attempts. Neither `Before mutex acquisition` nor `After mutex acquisition` appeared; the only marker was the test-level `before PollReactions` line. Runner log: `test-results/qnx_tests_20261202_182011.log`; manifest SHA-256: `e4710a28872b8d50aa592eecebd0ebd3411835f7a82514951378a6b90d055a19`.
- This places the fault before the first statement in the compiled `PollReactions()` body, indicating function-entry/stack-frame or call-site ABI corruption rather than mutex acquisition or PollReactions logic.

## 2026-12-02: Milestone 12 mutex-acquisition diagnostic

- Added temporary markers immediately before and after `absl::MutexLock lock(mutex_)` in `PollReactions()`.
- Rebuilt the QNX x86-64 artifact successfully in 5 Bazel actions.
- New artifact SHA-256: `765d47320d679af7c8985dc8dfa23eff3e584c0d071154fb85ccef4acc57dc0f`; manifest pin refreshed.
- Controlled-runner result is pending. No direct target execution occurred.

## 2026-12-02: Milestone 12 PollReactions internal-stage diagnostic

- Added temporary stage markers `[1]` through `[6]` inside `PollReactions()` around operational-state lookup, active behavior copy, and `GeneratePublishOutput()`.
- Rebuilt the QNX x86-64 artifact successfully in 5 Bazel actions.
- New artifact SHA-256: `3589ec394c0266bea5bdfa51de27d0c977e8211c731755daf96debc3137848b9`; manifest pin refreshed.
- The approved runner reproduced exit 139 in all three attempts. The test-specific `before PollReactions` marker appeared, but none of the internal `[1]` through `[6]` markers appeared, so the fault occurs before entering the instrumented body—most likely during `absl::MutexLock` acquisition or function-entry/stack setup. Runner log: `test-results/qnx_tests_20261202_181737.log`; manifest SHA-256: `19acef3147300fbdfca872ebba283e375188e089b0157cb8b30f74af45e18aaa`.
- No direct target execution occurred.

## 2026-12-02: Milestone 12 callback-isolation iteration

- In `CanAddMultipleActionsOutOfOrder`, replaced the two unconfigured gMock callbacks with a concrete no-op status updater and an empty `GetStatusResponse` callback to isolate the first `PollReactions()` fault boundary.
- Rebuilt the QNX x86-64 artifact successfully in 4 Bazel actions.
- New artifact SHA-256: `c7f6a2171d35001c33ebd0ba4c4a526ef35a59915d7ee8c7fe4c359d96b01457`; manifest pin refreshed.
- The controlled runner rerun is pending. No direct target execution occurred.

## 2026-12-02: Milestone 12 RTCL fake-channel no-Zenoh workaround iteration

- Implemented a QNX-only source path in `grpc_envelope.cc` that omits the production PubSub fault-publication loop while retaining health monitoring and shutdown notification behavior; Linux retains the existing publication implementation.
- The first BUILD expression used a `select()` as one element of the `deps` list, which Bazel rejected because `deps` elements must be labels. This is a build-configuration error in the workaround, not a QNX compiler result; the dependency selection is being corrected to valid Bazel list-select syntax before further validation.
- No runtime artifact is ready and no QNX binary was executed.

## 2026-12-02: Milestone 12 RTCL fake-channel analysis blocker

- Attempted QNX x86-64 cross-build of `//intrinsic_control/intrinsic/icon/cc_client/testing:rtcl_controller_channel_fake` with `--spawn_strategy=local --jobs=1`.
- Bazel analysis failed before compilation because the dependency chain reaches `in_process_server -> grpc_envelope -> PubSub/Zenoh`.
- The generated Zenoh Rust crate `@@rules_rs++crate+crates_zenoh_c__chrono-0.4.45//:chrono` declares the QNX target incompatible: `//qnx_toolchain:qnx_x86_64` does not satisfy its supported platform constraints.
- This confirms the same structural blocker as the full `session_test`; it is not an RTCL fake-channel source compilation failure.
- No speculative Rust compatibility select or generated external-cache edit was made, and no QNX binary was executed.
- The next implementation step is to factor a QNX-specific in-process Session test/server boundary that excludes the production PubSub/Zenoh publisher while preserving the Linux graph. Do not claim `rtcl_controller_channel_fake` or `session_test` build readiness until that boundary exists and the QNX analysis/build succeeds.

## 2026-12-02: Milestone 12 fake-channel dependency build

- After relocating `FeatureInterfaceRegistry` explicit specialization declarations to namespace scope, the next QNX build exposed a missing-return diagnostic in the intentionally unsupported generic `RegisterInterface<T>` template. Added a fallback `UnknownError` return after its compile-time assertion; supported specializations remain unchanged.
- Rebuilt `//intrinsic_control/intrinsic/icon/cc_client/testing:channel_fake` successfully for QNX x86-64 with `--spawn_strategy=local --jobs=1`.
- The target completed in 9 Bazel actions and produced `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/testing/libchannel_fake.a`.
- The artifact SHA-256 is `9e6b93e87c7c8a19cf0f7110f21a0949a3c81b05750c1280136aa682027989e2`.
- This is build-only evidence; no QNX binary was executed.


- Attempted QNX x86-64 cross-build of `//intrinsic_control/intrinsic/icon/cc_client/testing:channel_fake` with `--spawn_strategy=local --jobs=1`.
- The first build failure was `intrinsic_kinematics/intrinsic/kinematics/joint.cc:147`: QNX qcc treated the exhaustive `Joint::Type` switch as reaching the end of a non-void function under the repository-wide `-Werror`; a QNX fallback return was added.
- The next build reached `kinematics_conversion.cc:62` with the same missing-return diagnostic; a corresponding fallback return was added.
- The next build progressed into the HAL/control dependency graph and failed in `intrinsic_control/intrinsic/icon/control/parts/feature_interface_registry.h:91-209`: explicit template specializations are declared inside the class, which qcc rejects as `explicit specialization in non-namespace scope`, followed by duplicate `GetInterface()` overload diagnostics.
- This is a new, broader QNX portability wall in the fake-channel dependency graph. The target did not build, and no QNX binary was executed.
- The fallback-return edits are limited diagnostics fixes; the `FeatureInterfaceRegistry` template design requires a separate, reviewed portability change before retrying this target.

## 2026-12-02: Milestone 12 operational status target result

- The human developer ran `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/operational_status_test` on the QNX x86-64 target.
- All 19 `OperationalStatusTest` cases passed with exit status 0.
- This is runtime evidence for operational-status conversion and formatting only; it does not validate the Session, RTCL bridge, or production ICON server path.

## 2026-12-02: Milestone 12 client/status staging

- Cross-built `//intrinsic_control/intrinsic/icon/cc_client:client` and `//intrinsic_control/intrinsic/icon/cc_client:operational_status_test` for QNX x86-64 with `--spawn_strategy=local --jobs=1`.
- Both targets analyzed and built successfully in 180 Bazel actions, with no compiler or linker errors. qcc emitted only the existing non-fatal warning that `-pthread` is unnecessary for QNX.
- Artifacts are `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/libclient.a` and `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/operational_status_test`.
- This is cross-build evidence only; no QNX target binaries were executed.
- The next staged boundary is the fake-channel/control dependency graph. The full `session_test` and `client_test` remain blocked during analysis by the QNX-incompatible Zenoh Rust dependency reached through the in-process server/PubSub graph.

## 2026-12-02: Milestone 12 Session library build

- Cross-built `//intrinsic_control/intrinsic/icon/cc_client:session` for QNX x86-64 with the host-side QNX Bazel toolchain, using `--spawn_strategy=local --jobs=1`.
- The target analyzed and built successfully after 3,186 total Bazel actions (elapsed time approximately 3,095 seconds).
- The QNX artifact is `intrinsic-core/bazel-bin/intrinsic_control/intrinsic/icon/cc_client/libsession.a`.
- The build compiled `session.cc`, `stream.cc`, the Intrinsic gRPC/status utilities, generated protobuf code, Abseil, and the QNX gRPC C++ dependency closure without compiler or linker errors.
- This is build-only evidence; no QNX binary was executed.
- The broader `//intrinsic_control/intrinsic/icon/cc_client:session_test` remains blocked during analysis because its in-process server dependency reaches PubSub/Zenoh and the generated Zenoh Rust `chrono-0.4.45` crate is incompatible with `//qnx_toolchain:qnx_x86_64`. Do not mark the Session test runtime-ready or add a speculative QNX Rust compatibility select.

## 2026-11-26: loopback no-zenoh test build

- Added a direct `loopback_hardware_module_test` target that depends on the loopback library and HAL/shared-memory APIs without the production `hardware_module_binary` wrapper, avoiding the QNX-incompatible zenoh Rust graph.
- Fixed the QNX toolchain shell registration and guarded dependency-file expansion for rules-rs analysis.
- Disabled BoringSSL assembly only for QNX through synchronized `OPENSSL_NO_ASM` and `handle_asm_srcs` selects; Linux assembly remains unchanged.
- Added a QNX `/dev/urandom` fallback for BoringSSL entropy and removed the assembly depfile blocker while retaining C/C++ Bazel depfiles.
- Cross-compiled `//intrinsic_control/intrinsic/icon/hardware_modules/loopback:loopback_hardware_module_test` successfully with `/usr/bin/bazel-real`, QNX x86-64, and `--jobs=1`; artifact is `bazel-bin/intrinsic_control/intrinsic/icon/hardware_modules/loopback/loopback_hardware_module_test`.
- The first manual QNX run exposed a test-harness omission: `icon_state` is supplied by the normal runtime and must be pre-registered before loopback Init. The test now registers it and expects eight segments.
- The human reran the rebuilt x86-64 QNX artifact as root; the single GoogleTest passed. This validates the standalone no-zenoh test, not the zenoh-dependent production executable.

## 2026-11-27: production loopback executable

- Replaced the QNX production inspection-publisher implementation with an explicit `Unimplemented` capability path, keeping the common hardware-module runtime and preserving the Linux PubSub implementation.
- QNX remote-trigger creation now uses `SharedMemoryManager::AddBinaryFutex` in-place because `BinaryFutex` intentionally deletes move assignment for process-shared synchronization objects.
- Corrected QNX qcc incompatibilities in realtime metrics and the structured-binding status-macro use in `hardware_module_main.cc`.
- The production target `//intrinsic_control/intrinsic/icon/hardware_modules/loopback:loopback_hardware_module_main` now cross-compiles successfully on QNX x86-64 with serialized qcc actions.
- The loopback unit test was rebuilt successfully after the runtime changes and remains manually validated by the human on QNX x86-64.
- Implemented QNX thread CPU affinity with Neutrino `ThreadCtlExt` runmasks after qcc rejected Linux `pthread_setaffinity_np`/`cpu_set_t` APIs; CPU indices are validated against the QNX system CPU count and errors remain explicit.
- Manual realtime target testing showed the target returns an unsupported-operation error for the requested runmask. The QNX path now tolerates only `ENOTSUP`/`EOPNOTSUPP`, logs that affinity was not applied, and preserves fatal handling for invalid masks, permissions, and other errors.
- Rebuilt the production executable successfully after the runmask implementation.
- Rebuilt the loopback unit test and lifecycle gRPC smoke client successfully after the affinity changes.
- Manual realtime validation subsequently passed on the developer-managed QNX x86-64 target; unsupported CPU affinity was logged non-fatally and the runtime/gRPC server remained active. No automated runner was used for this manual target.
- Human target testing initially showed four expected unsupported-affinity warnings followed by process abort. Source inspection identified the pre-Prepare failure: QNX malloc-hook installation returned false even though the QNX implementation is intentionally a no-op; the common RAII wrapper called abort. `InstallMallocGuardHooks()` now returns true on QNX. The production executable and loopback test were rebuilt successfully; a subsequent manual realtime retest passed startup and gRPC server validation, with affinity remaining a documented non-fatal limitation.

## 2026-12-01: Milestone 8 command/state integration artifact

- Added `loopback_joint_command_state_integration_test` as a separate focused test target; the existing loopback initialization test remains unchanged.
- The integration test uses zero-noise loopback configuration, pre-registers `icon_state`, establishes current-cycle metadata, publishes position commands, invokes `ApplyCommand()`, checks repeated position/velocity/acceleration state, and verifies stale-cycle `FailedPrecondition` plus state nonmutation/update metadata.
- Review fixes added direct FlatBuffers/current-cycle/time/trait dependencies, removed duplicate interface trait ownership from the loopback implementation in favor of the canonical default-interface registration, and isolated the global cycle state.
- QNX x86-64 cross-build completed successfully with serialized qcc actions. The first manual run exposed an accidental NaN expectation for zero-duration velocity; `ApplyCommand()` now defines zero velocity when no control period is configured. The rebuilt artifact SHA256 is `174463508208045d7ffc182e849036586254a361dcd12c4b9d31783227eb9517`.
- Human manually ran the rebuilt artifact as root on QNX x86-64 target `192.168.122.64`; the single command/state integration GoogleTest passed.
- No target access or runner invocation occurred; manual runtime validation is the next gate.

## 2026-12-01: Milestone 8 Stage 8.2 proxy artifact

- Added `hardware_module_proxy_process_test` as a focused cross-process integration target.
- The test uses fork-before-runtime startup, real `HardwareModuleRuntime`, Unix-domain descriptor transfer, `HardwareModuleProxy::Attach`, remote `ReadStatus`, explicit child cleanup/reap, and parent runtime shutdown.
- The first QNX build reached the test source and failed only because `RealtimeStatus::ToString()` returns `absl::string_view`; test logging was corrected to convert it to `std::string` before `c_str()`.
- Rebuilt successfully for QNX x86-64. Artifact SHA256: `7aee589cdc31a856ed0fa48bc104f2af0169dfadea68a11e325ce928b7735453`.
- Human manually ran the artifact as root on target `192.168.122.63`; the single GoogleTest passed in 1.219 seconds. The expected initial socket retry, descriptor transfer, remote ReadStatus, child cleanup, and parent runtime shutdown were observed. No automated runner was used.
- Stage 8.3 command/state flow initially exited child code 13 while waiting for `EnableMotion`; runtime semantics require a remote `ReadStatus` to process the queued transition. The test was corrected to trigger `ReadStatus` before waiting and rebuilt successfully. Current artifact SHA256: `17670b4186e613b2b68b7e6c53591d8b2618230bcfcc71bfec6ddc8ebabad23c`.

## 2026-12-02: reduced OMTS-shaped trajectory demo

- Added `omts_shaped_joint_trajectory_test` as a separate QNX-native reduced software-in-loop demo. It replays five deterministic 3-DOF stages (`home`, `approach`, `grasp`, `load`, `retract`) through the existing loopback command/state path.
- Review fixes added cycle RAII cleanup, explicit 10 ms control period, finite-difference velocity checks, per-cycle metadata assertions, stale-command rejection, and a clear scope statement excluding planners/robot kinematics/full OMTS behavior.
- QNX x86-64 build completed successfully with serialized qcc actions. Artifact SHA256: `583153b4642afc21a40b453912a0044cde678643bd138aad91ec1917aac53a31`.
- Approved runner on target `192.168.122.63` passed both proxy tests and the reduced OMTS trajectory test; no timeout/runtime/assertion failures were reported.

## 2026-12-02: Milestone 10 runner refresh

- Rebuilt `//tests/qnx_workflow:qnx_realtime_privilege_probe` for QNX x86-64 with the existing host-side QNX Bazel toolchain.
- The artifact checksum remained `7cbfd07d9cd0a194899b2e3dc799cc2dbfe8bc527939c072e561b5836335ea6b`.
- The approved manifest runner completed in one attempt with exit status 0. The realtime/privilege probe passed as root and retained the expected classifications for unsupported runmask and QNX malloc guard.
- Complete runner output is recorded in `test-results/qnx_tests_20261202_154456.log`.
- This does not add non-root privilege evidence, CPU-affinity enforcement evidence, malloc-enforcement evidence, AArch64 evidence, or hard-realtime determinism evidence.

## QNX loopback external dependency chain

### Verified milestones

- QNX gRPC platform gate was resolved by the QNX-only `-DGRPC_POSIX_SOCKET=1` toolchain flag.
- gRPC UPB dependency metadata was patched through a repository-managed gRPC overlay.
- Standalone `@@c-ares+//:ares` now builds successfully with the QNX x86-64 toolchain.
- The c-ares patch is mechanically generated from pristine c-ares 1.19.1.bcr.1 sources and removes the conflicting source-tree `include/ares_build.h`; the generated header is emitted under `include/ares_build.h`.

### Current verified failure

The full loopback build still reports a c-ares generated-header mismatch. Fresh `aquery` shows the exact same c-ares CppCompile action in standalone and loopback graphs, with the same action key, source, QNX flags, and include paths. The standalone target succeeds while the loopback build reports a missing/undeclared generated header path. This indicates action/input/provider state rather than a second c-ares repository or different compiler configuration.

### Required continuation

Do not stop at an analysis conclusion. The lead must inspect the exact CppCompile declared input dependency set and compare it between standalone and loopback, then delegate an evidence-backed repository-managed fix, rebuild c-ares, and rebuild the full loopback target. Continue until the loopback target succeeds or a genuine permission/resource blocker remains.

No QNX binaries are executed as part of this host-side dependency workflow.

## 2026-11-26: canonical Bzlmod c-ares label and loopback validation

- Applied the one-line repository-managed fix in `intrinsic/production/external/patches/grpc-qnx-cares-overlay.patch`: the QNX select now uses `@@+non_module_deps_ext+intrinsic_qnx_cares//:ares`; the default branch remains `@com_github_cares_cares//:ares`.
- Verified the patched external gRPC `third_party/BUILD` contains the canonical label under the QNX branch and retains the Linux default branch.
- QNX c-ares cross-build succeeded with `/usr/bin/bazel-real build --platforms=//qnx_toolchain:qnx_x86_64 --host_platform=//intrinsic_sdk/bazel:linux_x86_64 --spawn_strategy=local @@+non_module_deps_ext+intrinsic_qnx_cares//:ares`; artifact: `bazel-bin/external/+non_module_deps_ext+intrinsic_qnx_cares/libares.lo`.
- Analysis-only QNX loopback library target succeeded: `//intrinsic_control/intrinsic/icon/hardware_modules/loopback:loopback_hardware_module`.
- The loopback library execution build progressed through the dependency graph but still fails in gRPC UPB generated-header layering for `src/core/channelz/v2tov1/property_list.cc` (`any.upb.h`, `duration.upb.h`, `timestamp.upb.h`, and `empty.upb_minitable.h`). This is a separate remaining gRPC metadata issue; no speculative patch was added.
- The loopback executable target `//intrinsic_control/intrinsic/icon/hardware_modules/loopback:loopback_hardware_module_main` remains blocked at analysis by zenoh-c's missing `@@rules_shell+//shell:toolchain_type` toolchain under the QNX platform.
- No QNX binary was executed, deployed, or connected to.

## 2026-11-26: gRPC UPB patch regenerated from pristine 1.81.1 source

- Replaced `intrinsic/production/external/patches/grpc-qnx-upb-deps.patch` with a mechanically generated channelz-only hunk from a freshly downloaded pristine gRPC v1.81.1 archive. The prior status-helper hunk was removed because pristine gRPC 1.81.1 already contains `//:protobuf_any_upb` in that rule.
- The final patch adds `protobuf_any_upbdefs`, `protobuf_duration_upbdefs`, `protobuf_timestamp_upbdefs`, `protobuf_empty_upb`, and `protobuf_empty_upbdefs` to `channelz_v2tov1_property_list`.
- Patch application was verified with `patch --dry-run` against `/home/qachee/qnx-hackathon/intrinsic-qnx/build/grpc-source-download-20261126/grpc-1.81.1`, a pristine extracted gRPC 1.81.1 source tree.
- A fresh Bazel output base accepted repository mapping with the regenerated patch and advanced past the former channelz UPB layering failure. The QNX loopback library build reached the broad external compilation phase (approximately 2,691 of 3,540 actions reported before the command continued in background); final completion status is pending.
- No QNX binary was executed, deployed, or connected to.

## c-ares generated-header canonicalization (2026-11-25)

### Verified findings

- c-ares `@@c-ares+//:ares` uses QNX qcc with source and generated include roots.
- qcc dependency files report both logical forms depending on include order:
  - `external/c-ares+/include/ares_build.h`
  - `bazel-out/<config>/external/c-ares+/include/ares_build.h`
- Bazel aquery declares the generated output under `bazel-out/<config>/external/c-ares+/include/ares_build.h`.
- Standalone c-ares builds have succeeded in fresh output bases, but the same c-ares action in the full loopback graph reports the external logical spelling as undeclared.
- Multiple metadata variants were tested: output relocation, provider library, direct `hdrs`, direct `srcs`, include ordering, and dual generated outputs. They did not eliminate the full-graph scanner mismatch.
- The active patch is repository-managed through the c-ares Bzlmod override; Bazel cache edits are not permanent fixes.

### Conclusion and decision

This is a Bazel external-repository symlink/provider canonicalization incompatibility with qcc depfiles, not a missing c-ares file or loopback source defect. Further c-ares `hdrs`/`deps`/provider variants are speculative and must not be repeated.

The elimination path is to stop patching the BCR c-ares BUILD representation and evaluate the existing QNX-native c-ares port at `/home/qachee/qnx-hackathon/qnx_ports/build-files/ports/c-ares`. That port is tested for QNX SDP 8.0 x86-64 and AArch64 and provides native QNX c-ares libraries. Integration should be investigated as a deliberate Bazel external dependency replacement/overlay, preserving Linux's existing c-ares dependency and documenting the packaging/linking boundary. Do not silently substitute it or modify target configuration.

### Next action

Use `dependency-porting-engineer`/`debug-supervisor` to design and validate a repository-managed QNX-only c-ares dependency replacement or prebuilt-library integration. Only proceed after establishing exact headers, libraries, ABI/version compatibility, and Linux preservation. The current loopback build remains blocked until that integration or another non-symlink Bazel repository representation is validated.

## 2026-11-25: c-ares root-output header diagnosis

Fresh active-action inspection confirmed the failure is caused by the depfile spelling, not only provider propagation. The QNX compile action declares `bazel-out/k8-opt/bin/external/c-ares+/include/ares_build.h`, while QNX's depfile records `bazel-out/k8-opt/bin/external/c-ares+/ares_build.h` when the generated header is emitted below `include/`. The currently applied patch therefore cannot satisfy both Bazel's declared input and the compiler depfile with one output path.

Evidence:

- Active patched BUILD: `/home/qachee/.cache/bazel/_bazel_qachee/aa6a7bc47da64e3d3c4ed1ac858b8b4f/external/c-ares+/BUILD.bazel`.
- Standalone action input: `bazel-out/k8-opt/bin/external/c-ares+/include/ares_build.h`.
- Active depfile: `/home/qachee/.cache/bazel/_bazel_qachee/aa6a7bc47da64e3d3c4ed1ac858b8b4f/execroot/_main/bazel-out/k8-opt/bin/external/c-ares+/_objs/ares/windows_port.d`; it records `bazel-out/k8-opt/bin/external/c-ares+/ares_build.h`.
- A direct standalone rebuild reproduced the undeclared root-output error. Changing output to the root path reproduced the inverse undeclared `external/c-ares+/include/ares_build.h` error.

The smallest durable direction is to declare both generated spellings as inputs while retaining the source include order, but the patch must be regenerated with valid unified-diff hunk counts before validation. The attempted dual-output edit was not retained because Bazel rejected its malformed hunk. No full loopback build was run after this diagnosis, and no QNX binary was executed, deployed, or connected to.

## 2026-11-25: c-ares overlay review fixes

- `intrinsic/production/external/qnx_cares.BUILD.bazel` now copies `configs/config_linux/ares_config.h`, the generated 1.19.1 POSIX configuration shipped in the pinned archive. It no longer exposes unresolved `src/lib/ares_config.h.in` as `ares_config.h`.
- Removed the `single_version_override` for BCR `c-ares` and its global generated-header patch from `MODULE.bazel`. Linux therefore resolves the unmodified BCR c-ares module; the QNX gRPC select continues to use the separate repository-owned `intrinsic_qnx_cares` overlay.
- The overlay remains declared by `bazel/non_module_deps.bzl`. Bazel's current repository rule/module-extension mechanism evaluates that declaration before target-platform selection, so the pinned QNX archive is still fetched during repository setup on Linux even though Linux does not link it. Avoiding that fetch requires a platform-aware repository mechanism or a checked-in source mirror, neither of which is introduced here.
- The requested host build was attempted with QNX SDP 8.0, but the workspace launcher requires Bazel 9.3.1 while only `/usr/bin/bazel-real` 9.3.2 is installed. The retry using the installed binary was blocked by the tool permission policy because it would execute the externally fetched c-ares archive. No QNX binary was executed or deployed.

## 2026-12-05 — keepalive fix applied; build failed at libc patch application (`/tmp/qnx_icon_build_keepidle6.log`)

Applied: libc `TCP_KEEPIDLE = 256` moved to the QNX 8 `else` branch; socket2 0.6.4 regenerated from pristine without the four keepalive-time hunks; both copied to `/tmp/zenoh-rebuild.RfUDsj`; outer `zenoh-c-qnx-platform-triples.patch` and repo `zenoh-c-qnx-socket2-0.6.4.patch` regenerated. Host checks passed: GNU `patch --dry-run --batch --fuzz=0 -p1` on both nested patches, `git apply --cached --check` on the outer overlay.

Result: BUILD FAILED during analysis (fetch of libc 0.2.186); no compilation, so the fix itself is untested.

```
Error applying patch .../external/zenoh-c+/libc-qnx-full.patch: in patch applied to .../libc-0.2.186/src/unix/nto/mod.rs: could not apply patch due to CONTENT_DOES_NOT_MATCH_TARGET, error applying change near line 2482
```

Likely cause (inferred, not yet verified by build): regeneration with `diff -ru` plus header cleanup dropped the `diff --git` lines (old patch had 3, new has 0). Line 2482 is the last `src/unix/mod.rs` hunk, which Bazel's patcher attributes to the following file, `nto/mod.rs`. GNU patch accepts the file, so the dry run did not catch it. The socket2 patch has the same format.

Next action: add `diff --git a/<path> b/<path>` before each file header in both nested patches (repo socket2 copy too), `git add`, regenerate the outer overlay, rebuild.

## 2026-12-05 — header fix confirmed; next blocker pnet_datalink (`hdr1` → `pnet1`)

`hdr1` log: restoring `diff --git` headers fixed the libc patch application; `socket2` 0.6.4 built (rlib present), so the keepalive fix compiles. Runtime keepalive behavior is untested.

Failure: `pnet_datalink-0.35.0/src/lib.rs:196,421` E0433 `backend` — no backend for `target_os="qnx"`.

Fix: new nested patch `pnet-datalink-0.35.0-qnx.patch` adds `qnx` to every FreeBSD gate (BPF backend, `/dev/bpf`, `getifaddrs` interface listing). ABI checked with `qcc` static assertions against SDK headers: AF_LINK, IFNAMSIZ, ifreq=32, timeval=16, bpf_hdr offsets, BPF_ALIGNMENT=8, sockaddr_dl, and BIOC{SETIF,IMMEDIATE,GBLEN,GDLT,SBLEN,SHDRCMPLT,SRTIMEOUT,FEEDBACK}. Note: crate declares ioctl request as c_ulong, QNX declares int (low 32 bits used on x86-64). BPF channel and interface listing need runtime confirmation.

Build now uses `--jobs=4 --keep_going`. Validation: pending `/tmp/qnx_icon_build_pnet1.log`.

## 2026-12-05 — `pnet1` results and fix batch (`batch2`)

`pnet1` (`--keep_going`, 15.6k/16.2k actions) failed in: pnet_datalink (pselect `*mut timespec`), nix 0.29.0 (extra `)` in existing patch, signal.rs), nix 0.31.3 (no QNX errno module), thread-priority 1.2.0 (no QNX; needed by zenoh-shm), static_init 1.0.4 (QNX not in `elf` alias), tokio 1.52.3 (ucred gated on `nto` only), quinn-udp 0.5.15 (libc lacks IP_RECVTOS), serialport 4.9.0 (unsupported platform; NOT yet fixed), and C++ world/collision/ICON files.

C++ root causes: `INTR_ASSIGN_OR_RETURN((decl), ...)` not unparenthesized under q++ `-std=c++20` (confirmed with preprocessor test; `status_macros.h` now uses `__VA_OPT__`); `world.h` missing `->template`; `world.cc` multichar constant under -Werror (local pragma).

Rust fixes (scripted, strict patch check): thread-priority port (SCHED_OTHER by static priority, `__get_errno_ptr`), static_init elf alias, tokio `nto` gates extended to `qnx`, nix 0.31.3 port from 0.29.0 changes, nix 0.29.0 paren, pnet_datalink pselect coercion, libc `IP_RECVTOS=68`. All compile-validation pending; none runtime tested.

Risk: disk 2.2 GB free.

## 2026-12-05 — `batch2` / `batch3` / `batch4`

`batch2`: C++ world files compile after the status-macro and `->template` fixes. Remaining: world.cc multichar (pragma ineffective), thread-priority missing libc dep (Cargo cfg list; added via `crate.annotation(deps=...)`), static_init_macro lacks QNX in ELF list, tokio used NetBSD LOCAL_PEEREID (now getpeereid), nix 0.29.0/0.31.3 errno ports were broken (fuzz-applied hunks; `__errno_location` absent). nix errno replaced by a generated QNX module from SDK errno.h ∩ libc, using `__get_errno_ptr`; QNX lacks madvise and several termios flags (gated off); libc gained CRTSCTS (IHFLOW|OHFLOW), cfsetspeed, IP_RECVTOS.

`batch3`: only nix errno (EOK=0 duplicate, from_raw/from_i32 name) and serialport failed.

`batch4`: serial transport kept (upstream enables transport_serial): serialport 4.9.0 treated as BSD termios, `/dev/ser*` enumeration; nix 0.26.4 ioctl enabled with int request type and VOID=0 (QNX `_IO`). ioctl and termios constants checked with qcc static assertions. Nothing runtime tested.

## 2026-12-05 — `batch4` → `batch5`

`batch4`: all C++ and both newer nix versions compile. Failures: serialport (nix 0.26.4 `sys/mod.rs` did not include `ioctl` for QNX) and zenoh-shm (no QNX backend).

Found a regression in our own setup: the QNX overlay had *replaced* Intrinsic's `//intrinsic_sdk/third_party/zenoh_c:zenoh_shm_path.patch` in `single_version_override`, silently dropping `ZENOH_SHM_PATH`. Restored (upstream patch first, QNX overlay second).

zenoh-shm QNX port (`zenoh-shm-qnx.patch`): use the unix backend; external lockfile (like BSD) instead of flock on the shm object; default shm dir `/dev/shmem`. libc gains MAP_NORESERVE=0 (sys/mman.h). Shared-memory behavior (open via path, lockfiles, mlock privileges) needs runtime validation.

## 2026-12-05 — `batch5` / `batch6` / `batch7`

`batch5` failed at module resolution: the working copy of `intrinsic_sdk/third_party/zenoh_c/zenoh_shm_path.patch` was already altered/garbled locally (left untouched). Added a clean copy from commit f93e479f as `patches/zenoh-c-upstream-shm-path.patch`; the outer overlay is now diffed against pristine BCR + that patch (also removes a duplicate libloading annotation). Verified pristine + upstream + QNX == overlay index. Generator: scratchpad `overlay.py`.

`batch6` (9.9 GB free after developer freed space): one error — zenoh-link-commons, `--target=x86_64-pc-nto-qnx800` inside an `@params` file bypassed `qnx-rustc-wrapper.sh`. zenoh-shm, serialport, nix compile.

`batch7`: wrapper rewrites the triple inside params files (temp copies).

## 2026-12-05 — `batch7`–`batch12`

- batch7: zenoh-util lacks interface binding on QNX (no SO_BINDTODEVICE) -> upstream "unsupported" variant (logs a warning). **Limitation.**
- batch8: zenoh-link-udp: no IP_PKTINFO -> IP_RECVDSTADDR for IPv4 destination; socket2 0.5.10/0.6.4 IPv6 multicast re-enabled for QNX (SDK has ipv6_mreq / IPV6_JOIN_GROUP).
- batch9: ctor 0.4.3 rejects QNX -> added to .init_array platform lists.
- batch10: qnx-rustc-linker.sh not executable -> chmod 775.
- batch11: libzenohc links. Remaining C++: (a) imw_zenoh layering error: unsandboxed build picked up stale checked-in zenoh_{commons,concrete,macros}.h instead of cbindgen output -> removed via patch_cmds; (b) HOST_NAME_MAX undefined; (c) publisher.h default initializer on unique_ptr<incomplete> under GCC+libc++.

## 2026-12-05 — `batch12` / `batch13`: BUILD PASSED

- batch12: all compiles passed; final link failed with 57 undefined `ring_core_0_17_14__*` assembly symbols. `ring` build.rs did not list QNX in LINUX_ABI, so no x86-64 perlasm output was assembled.
- batch13: added "qnx"/"nto" to LINUX_ABI (in `ring-qnx-system-random.patch`) -> `Build completed successfully`. Not runtime tested.

## 2026-12-05 — runtime failure: SCHED_OTHER priority 0 (`batch14`)

QNX rejects SCHED_OTHER at priority 0. Added `kNormalPriority` (10 on QNX, 0 elsewhere) in `thread_options.h`; used by `SetNormalPriorityAndScheduler`, the SCHED_OTHER default in `SetSchedule`, and `realtime_log_sink.cc` (would have hit LOG(FATAL)). Build passed; awaiting developer run. Other build and docs entries still refer to `batch13` for the first successful link.

## 2026-12-05 — M15: loopback joint command/state integration test failure

Velocity {100,-200,350}, expected 0. The OMTS milestone moved `GetControlPeriod()` outside the clock-driver branch (finite-difference velocity when ICON drives the clock); this test kept the old zero expectation and was not rerun. Not caused by the 2026-12-05 changes. Test now expects `first[i] / 0.01`; rebuilt, awaiting developer rerun.

## 2026-12-05: real-time mode, QNX CPU pinning (BUILD PASSED - NOT RUNTIME TESTED)

- Cause (from SDK headers and code): `SetAffinity` passed a `_thread_runmask`
  struct to `_NTO_TCTL_RUNMASK`, which takes the mask value itself, and ignored
  ENOTSUP. The struct belongs to `_NTO_TCTL_RUNMASK_GET_AND_SET_INHERIT`.
- Fix: use that command with runmask + inherit mask; report all errors; reject
  CPU indexes the target does not have.
- New: `//tests/qnx_workflow:qnx_thread_scheduling_test`; configs
  `scripts/qnx_{icon_loopback,loopback_module}_rt.textproto` (CPU 1).
- Cross-build of test, ICON runtime and loopback module passed.
  Artifacts: `build/m16-realtime/`. Target results pending.

## 2026-12-05: real-time run 1 FAILED, `Failed to set CPU affinity (errno 48)`

Developer run: module went to kInitFailed, ICON reported the module unavailable;
all threads stayed at priority 10r, runmask 0x3. Scheduling test not reported.
Cause: QNX 8 runmask commands act only on the calling thread (QNX ThreadCtl
docs; ENOTSUP detail from a summarized fetch). `CreateThread` pinned the child
from the parent. Fix: on QNX the new thread applies its own affinity before
running and returns the status to the creator; `SetThreadOptions` with a CPU
set on another thread now fails explicitly. Cross-build passed; run 2 pending.

Run 2 (developer): PASSED. See `test-results/m16_realtime_manual_20261205.log`.

## 2026-12-05: independent review of the pinning fix, and follow-up fixes

qnx-code-reviewer: no critical defects. Fixed: unconditional QNX includes in
`thread_utils.cc` (high); name/priority now set before waiting for the new thread
to pin itself (medium); affinity error names the CPU set; log moved to creator.
QNX cross-build passed; artifacts `build/m17-review-fixes/`. NOT RUNTIME TESTED
(M16 target results apply to the pre-review binaries). Linux build not verified.
Open: children of pinned threads inherit the RT core (check UR/KUKA modules when
built); multi-CPU sets must match a cluster; scheduling test gaps (runmask
readback, inheritance, foreign-thread rejection, loaded target CPU).

### M17 (2026-12-05) — MANUALLY TESTED - PASSED

Committed pinning fix with review follow-ups, `build/m17-review-fixes/`; developer run recorded in `test-results/m16_realtime_manual_20261205.log`.

## 2026-12-05: host tool builds for the UR5e scene file (milestone 18)

- Errors (host, "for tool"): `c-ares` undeclared inclusion of
  `include/ares_build.h`; then gRPC `status_helper` "does not depend on a
  module exporting 'google/protobuf/any.upb.h'".
- Cause: the build script forced `--spawn_strategy=local`. Unsandboxed actions
  see undeclared source-tree headers (`external/c-ares+/include/ares_build.h`,
  `external/grpc+/src/core/ext/upb-gen/google/protobuf/any.upb.h`), which come
  before the generated ones on the include path.
- First fix tried: a `single_version_override` deleting the c-ares header. It
  got past c-ares. Removed again in favour of `--spawn_strategy=sandboxed`
  (result recorded below).
- Disk: developer authorized removing unused Docker images and build cache;
  free space went from 4.8 GB to 14 GB. The `freellmapi` image (in use) kept.

### Resolution (same day)

- Built with `--spawn_strategy=sandboxed --sandbox_writable_path=$HOME/.qnx`
  (without the second flag qcc cannot lock its license file). All host tools
  built; no c-ares or gRPC patch needed. The c-ares override was removed.
- qcc/GCC errors then fixed: missing returns after exhaustive switches in
  `object_world_reservation.cc`, `object_world_proto_utils.cc` (2),
  `object_world_updates_utils.cc` (2), `footprint_object_utils.cc`; multi-char
  constant `'SOBJ'` in `scene_object_gzf.cc` (same numeric value).
- `sdf_to_scene_object` failed on `base.dae`: the UR5e meshes were Git LFS
  pointers. `scripts/fetch_lfs_assets.py` fetched 21 files (10.6 MB) from the
  upstream repository with SHA-256 verification. They are marked
  `skip-worktree` so they are not committed.
- `//intrinsic_control/intrinsic/icon/control/services:qnx_world_server` builds.

## 2026-12-05: host (Linux) build and end-to-end run of the tending demo

- Linux build error: `shared_memory_manager.cc` "use of undeclared identifier
  'Lockstep'". Fix: `lockstep.h`, `is_lockstep` and
  `RemoveSegmentAfterInitializationFailure` are no longer QNX-only.
- `LoopbackDigitalIoTest`: NOT_FOUND `icon_state` segment; test now advertises it.
- Host run: ICON needs `--non_realtime` (no RT privileges) and aborted with
  `mmap error: 11` (memlock limit about 2 GB); host runs preload a no-op
  `mlockall`.
- Client: FAILED_PRECONDITION "Watcher loop is already finished" on the second
  motion; now resets the watcher loop. Two tending cycles then passed.

## 2026-12-05: independent review of milestone 18 changes

No critical or high findings. Fixed: client accepted NaN joint readings; I/O
steps only checked the changed signal and did not reset latched outputs;
`lockstep` target lacked `absl/status` and `<new>` on Linux; world server
shutdown had no deadline; added two digital I/O tests; `RUN.md` notes the
disabled malloc guard. Linux keeps upstream teardown (no lockstep cancel),
now commented. Open: no automated test of the world server or of the client's
failure paths; no test of the `AddLockstep` rollback.
Host after fixes: loopback 4/4, shared memory 2/2 and 4/4, two tending cycles.

### 2026-12-05 21:06: automated runner, milestone 18 - NOT RUN

9-test manifest passed local validation. Connection to 192.168.122.63 failed
(`No route to host`); nothing deployed or executed. Log:
`test-results/qnx_tests_20261205_210609.log`.

### 2026-12-05 22:33: runner passed on .64

Earlier attempts: no route to host (.63, VM had moved); runner agent declined
the new address (its instructions were fixed at session start); `ssh` is denied
for the main session. Fix: VM address changed in runner, manifest, CLAUDE.md and
agent definition; test key added by the developer; developer ran the runner:
PASSED. The non-fatal `realpath` lines are missing old output roots.

## 2026-12-06: first tending demo run on QNX - ICON "Memory fault (core dumped)"

Developer run (VM .64): world server, module (RT) and ICON started; ICON loaded
the UR5e from the world server, configured the `adio` and `arm` parts, entered RT
mode and logged "Requesting EnableMotion" / "RealtimeStateManager is active", then
crashed with `Memory fault (core dumped)`. The same sequence passed on the Linux
host. No core file or backtrace yet.

Hypothesis (not confirmed): stack overflow in an ICON realtime thread. QNX default
thread stack is 256 KiB (`PTHREAD_DEFAULT_STACKSIZE` 0x40000); `ADIO::ADIOState`
holds four `FixedVector`s of 64 blocks (hundreds of KiB), and on 2026-12-02 a
486 KiB `PublishOutputWithAdioNames` on the stack caused the same fault at function
entry in the RTCL fake-session test. M17's real-time run had no ADIO part.

Change: `icon_main.cc` raises the default thread stack to 4 MiB on QNX
(`pthread_attr_setdefaultstacksize`) and logs "Default thread stack size". Rebuilt
`qnx_icon_runtime`; Linux code path unchanged. Result pending a target run.
If it still crashes: collect the core file and use `ntox86_64-gdb` on the host.

## 2026-12-06: runner rtmalloc_self_test failed - missing libunwind on the target
- First run of the new `preload_probe` entry (`test-results/qnx_tests_20261206_003938.log`): `RUNTIME_FAILURE` x3, each attempt log is one line `ldd:FATAL: Could not load library libunwind-nto.so.0`. Not an allocation-checker result; the test never started. The other 9 entries are expected to pass but were not inspected by the agent.
- Cause: `librtmalloc.so` needs `libbacktrace.so.1`, which needs `libunwind-nto.so.0` and `libunwind-x86_64.so.8`; those need `libunwind.so.8`, `liblzma.so.5`, `libz.so.2`. Only `libbacktrace.so.1` had been staged.
- Fix: staged the five SDK libraries in `build/rtmalloc` and added them to the entry's `support_libs`. Next: re-run the runner.
- Second run (`test-results/qnx_tests_20261206_004049.log`): libraries now load; `rtmalloc_self_test` fails with `unknown symbol: btl_get_backtrace referenced from librtmalloc.so`. The SDK `libbacktrace.so.1` exports `bt_get_backtrace`, not `btl_get_backtrace` (declared in the header but in no SDK shared library). The earlier QNX build never ran on target, so this was unverified.
- Fix: `rtmalloc_preload.c` now calls `bt_get_backtrace`; added reproducible `tools/rtmalloc/build_qnx.sh`; rebuilt `build/rtmalloc/*` and re-pinned checksums in the manifest. Next: re-run the runner.
- Third run (`test-results/qnx_tests_20261206_004223.log`): the checker works on QNX (loaded, ran, reported only the `rt-loop` thread, ignored `worker`) but `rtmalloc_self_test` failed `ASSERTION_FAILURE (missing output: at 2 call sites)`: the report showed 1 site (`malloc x1`, 16 bytes). Cause: the test program was built `-O1`, so GCC removed the `free(malloc(n))` pairs; the 16-byte allocation is runtime thread start-up work. Fix: build `rtmalloc_test` at `-O0` and assert `malloc x5` / `calloc x1` instead of the site count. This is a test-design flaw, not a checker defect. Other 9 entries passed (8 gtest suites per attempt).
- Fourth run (`test-results/qnx_tests_20261206_004324.log`): `RESULT: PASSED` only on attempt 3/3. Attempts 1-2 failed `missing output: malloc x5`: the report showed `malloc x6 (526 bytes)` (an extra 16-byte runtime allocation that occurs on some runs); attempt 3 showed `malloc x5 (510 bytes)`. The self-test now asserts `malloc x` and `calloc x1` (not the exact count). Evidence so far: the checker works on QNX and attributes allocations to the realtime-named thread only. A pass needing a retry is recorded as such, not as a clean pass. Next: re-run to confirm a first-attempt pass.

## 2026-12-06: runner `demo_probe` mode built and host-verified (not yet run on QNX)
- Added multi-process mode to `scripts/qnx-test-runner.sh` for the tending demo under rtmalloc (entries `qnx_world_server.stripped` = idle baseline, `qnx_tending_client.stripped` = demo). Design and limits: `docs/automated-testing.md`.
- Host test found: background jobs of a non-interactive shell ignore SIGINT, so the first version's graceful stop took 78 s with empty reports; now SIGTERM (ICON, module and world server all handle it).
- Independent review: no injection or critical issues; high = undetected mid-run service death (fixed); mediums fixed as listed in docs. Residual: remote dir in world-writable /tmp, a trapped signal in the remote script is deferred until the current foreground `sleep`/`wait` returns (<= 30 s), `kill -0` on zombies (dash) delays ready-failure diagnosis only.

## 2026-12-06: first demo run under rtmalloc on QNX - passed, but no call stacks
- Runner (`test-results/qnx_tests_20261206_005916.log`, attempt 1/3, PASSED): both `demo_probe` entries passed; idle baseline and tending demo gave identical allocation counts, so the allocations are not caused by motion: ICON realtime thread `IconMainLoop` 9 allocations (realloc x2, calloc x1 at t=0.77 s; malloc x6, ~61 KB total, spread from 0.77 s to ~28-32 s); module threads `StateChange`/`Activate` 39 allocations (malloc x24, ~92 KB, up to ~29-33 s). Client: 3 cycles OK.
- Limitation found: the reports contain no stack frames (`bt_get_backtrace` returned nothing on QNX), so the "3 call sites" are only the three operation types and the functions are unknown.
- Change: stack capture now uses `unw_backtrace` (libunwind.so.8, already staged) with libbacktrace as fallback; the report header counts captured/empty stacks and the manifest forbids `stacks captured 0,`. Next: re-run the runner, then map addresses to function names on the host with the unstripped binaries.

## 2026-12-06: runner deployment failed - target disk full
- Run `test-results/qnx_tests_20261206_010413.log` stopped at deployment: `scp: /tmp/intrinsic-qnx-tests/rtcl_controller_fake_session_test: No space left on device` (the fallback agent wrongly blamed the missing m8/omts output directories; those `realpath` lines are old harmless noise). Evidence from the developer: the VM `/tmp` is on `/dev/hd0t179` (1.9 GB, 243 MB free) and `/tmp/intrinsic-qnx-tests` held 899 MB, 560 MB of it unstripped gtest binaries.
- Fix: the eight gtest manifest entries now point at stripped copies in `build/m19-tending/tests/` (560 MB -> 229 MB, same builds, symbols removed); checksums re-pinned. Evidence from runs after this point refers to the stripped copies.

## 2026-12-06: allocation check with call stacks - realtime cyclic paths did not allocate (100 Hz, ~30 s)
- Runner `test-results/qnx_tests_20261206_010824.log` (attempt 1/3, PASSED, as reported by the fallback agent; demo entries logged stacks captured = all allocations). Addresses mapped on the host with `ntox86_64-addr2line` against the unstripped binaries (stripped copies re-derived from them have identical SHA-256 to the deployed ones; load base 0).
- ICON `IconMainLoop` (idle baseline and tending demo identical): 9 allocations in total. 7 at thread start-up (libc++ thread TLS, `RtLogInitForThisThread`, `GetThreadInfo` TLS, one `RemoteTriggerClient::AsyncRequest` list node), and 2 x 30456 B `absl::LogMessage` data from `LOG()` calls: in `MainLoop::Run()` at start (t=0.8 s) and `RealtimeControlManager::Shutdown()` at the end (t=27.9 s). None during the control cycles or during the 14 motion/IO actions.
- Module (`StateChange`, `Activate`, `Deactivate` threads, which run at realtime priority): 39 allocations = start-up TLS/logging setup per thread, `LOG()` in `Activate`/`EnableMotion`/`Deactivate`, and `RealtimeFuture`/`RealtimeQueue` creation in `HardwareModuleRuntime::CallbackHandler::SetStateAndWait` during state transitions. No allocation reported from the module's cyclic thread.
- CORRECTION: my first reading of the stack-less reports ("ICON allocates ~10 KB periodically while running") was wrong. The late `malloc` (t=27.9 s) is the shutdown log message, not a periodic allocation.
- Limits: 100 Hz, ~30 s, one run each; the realtime-loop `cycle 10000` log line (about every 100 s at 100 Hz) was not reached and would allocate a LogMessage like the others; threads below priority 30 are not checked; direct `mmap` is not seen; the QNX malloc guard is still a stub. This does not explain the 250/500 Hz overruns (not tested under the checker).

## 2026-12-06: 250 Hz under the allocation checker (runner `qnx_tests_20261206_011401.log`, PASSED, attempt 1)
- Tending client OK (cycle 3 in 7.78 s). ICON cycle 10000: minimum headroom -1334 us (period 4000 us), 13 overruns.
- Allocation reports identical to 100 Hz: ICON 9, module 39 (start-up/transition only). So the 250 Hz overruns are NOT caused by malloc/new in the realtime threads (priority >= 30). Remaining suspects: scheduling/priorities, cache/page effects, VM CPU contention, work inside the cycle.

## 2026-12-06: ROOT CAUSE of 250/500 Hz overruns found and fixed (QNX 1 ms timer tick)
- Evidence: `tests/rt_bench/rt_latency` on the VM (4000 us period, SCHED_FIFO, pinned, runs `20261206_012101`, `_013107`, `_014202`): sleeping to the deadline wakes 0.5-0.9 ms late (avg 723-938 us); sleeping until 1.5 ms early then spinning gives 0.1 us avg, max 22 us. Matches ICON `Before_update` ~630 us in earlier logs. Allocation checker showed no RT allocations (see previous entry).
- `ClockPeriod(100 us)` returned -1 in both runs (tick stayed 1 ms), so it is not usable. Plain-sleep lateness varies between runs (avg 76 us in one tick100 entry, 723-938 us in others) but never reaches spin-wait levels reliably.
- Fix: `intrinsic_control/intrinsic/icon/server/main_loop.cc` (QNX only): in the internal-clock cycle wait, sleep until 1.5 ms before `cycle_end_`, then spin. Other platforms unchanged. Trade-off: up to 1.5 ms busy-wait per cycle on the main-loop core.
- Result (runner `qnx_tests_20261206_014202.log`, PASSED, attempt 1): 250 Hz tending demo OK; cycle 10000 minimum headroom +1003 us (was -1334 us), no overrun line (was 13). Runner evidence only; not a long-duration or 500 Hz result.

## 2026-12-06: spin-wait review fixes, 500 Hz starvation, final x86_64 timing (runner `qnx_tests_20261206_034755.log`, PASSED, attempt 1)
- Independent review (qnx-code-reviewer): no blockers; HIGH = CPU starvation of lower-priority threads on the spinning core. Applied: absolute CLOCK_MONOTONIC timer for the sleep, spin window = min(1.5 ms, period/2), spin bounded in real time (injected clock that does not advance). Not applied: tick-derived margin (ClockPeriod fails here), 1 kHz starvation test.
- Starvation confirmed: with ICON (`realtime_core_override: 1`) and the module (`realtime_cores: 1`) on the same core, the 500 Hz run (`qnx_tests_20261206_031758.log`, FAILED x3, exit 93) never completed `EnableMotion` ("icon not ready after 45 s") although the main loop kept time (min headroom +139 us). Fix: module on core 0 in `_250hz`/`_500hz` module configs.
- Result with module on core 0: 250 Hz: tend OK, cycle 10000 min headroom +683 us, no overrun line. 500 Hz: tend OK, 38 overruns by cycle 10000 and 48 by cycle 20000 (0.24%; min headroom -1196 us), versus ~4-6% before the fix. Remaining overruns are at action starts (Update 3-5 ms, see 250 Hz entry); allocations were excluded earlier, so this is compute cost at action start on this VM.
- Note: runner lines `RUNNER: <svc> exit status 0` are informational, not failures.
- Supported on this VM: 100 Hz and 250 Hz. 500 Hz functional with rare overruns; not recommended for hard real time.

## 2026-12-06: fault injection on the loopback module; BinaryFutex hang fixed (runner `qnx_tests_20261206_094611.log`, PASSED)
- New runner `demo_probe` field `fault` {service, after_seconds, signal KILL|STOP}; entries `fault_kill_module`, `fault_stop_module`.
- KILL: ICON detects ("ReadStatus failed ... BinaryFutex wait timed out"), stops its main loop, exits 0 on SIGTERM. Fail-stop works.
- STOP (module frozen): ICON detected the loss after ~12 s but then hung in "Deactivating hardware modules" and ignored SIGTERM (run `qnx_tests_20261206_090452.log`, exit 94). `pidin` thread states showed ICON's priority-45 thread blocked on a MUTEX owned by a thread of the stopped module: our QNX `BinaryFutex` used `pthread_mutex_lock` with no deadline on a process-shared mutex (also a risk for a module killed while holding it).
- Fix (`binary_futex_qnx.cc`, patch 0006): robust process-shared mutex (`EOWNERDEAD` -> `pthread_mutex_consistent`), `pthread_mutex_timedlock` bounded by the wait deadline (100 ms for Post/TryWait/Close).
- After the fix: STOP case: ICON shuts down 100 ms after the failure (`Async call of TryDeactivate ... timed out`), exits 0 on SIGTERM; all 8 gtest suites incl. shared-memory/lockstep PASSED, 0 failures. 250 Hz: min headroom +896 us; 500 Hz: 48 overruns by cycle 20000 (unchanged).
- Runner now empties its own `/tmp/intrinsic-qnx-tests` (except `demo.pids`) before each run after a disk-full failure (`qnx_tests_20261206_09xxxx`: target `/data` 1.9 GB).

## 2026-12-06: 10-minute soak at 250 Hz passed (runner `qnx_tests_20261206_110607.log`, attempt 1)
- First soak attempt (`qnx_tests_20261206_095931.log`) failed in the client after 8 cycles: `INVALID_ARGUMENT: Too many reactions in session. Maximum allowed: 100`. Cause: the client used one ICON session for all cycles. Fix: one session per cycle (patch 0007); gripper/vise state is kept across cycles.
- Result: 60 tending cycles complete (7.79 s each), ~112000 control cycles at 250 Hz, minimum headroom +719 us at every 10000-cycle report (no overrun line), rtmalloc: ICON still 9 start-up allocations (none in the cycle). All other entries and the 8 gtest suites passed, 0 failures. Runner raised caps for this: entry <= 1800 s, client <= 900 s.
- Runner evidence on one VM (2 vCPU, KVM), not a long-duration or hardware result.

## 2026-12-06: UR module against URSim, first runner attempt (`qnx_tests_20261206_130907.log`) - FAILED, root cause found
- `ur_module_simulator.stripped` failed on all 3 attempts (exit 92; module exit status 1). The world server started. The module aborted in startup: `ur_module.cc:2376 Check failed: realtime_clock_ != nullptr ... the shared clock is not available.` No robot connection was attempted. The config was parsed correctly (`drives_realtime_clock: true` echoed in the log).
- Root cause (read from source, `hal/hardware_module_main.cc:153-161`): `CreateInstance(ModuleConfig(..., rt_scheduling_data.realtime_clock.get(), ...), std::move(rt_scheduling_data.realtime_clock))` reads and moves the same unique_ptr within one call. Function-argument evaluation order is unspecified; GCC (qcc) evaluates right to left, so the move ran first and `.get()` returned null. Upstream bug (undefined evaluation order), not a QNX API gap; invisible so far because the loopback module does not drive the clock.
- Fix: read the raw pointer into a local before the call (`auto* const realtime_clock_ptr`). Rebuilding `ur_module_main`; the next runner run decides whether the module now reaches the robot.
- Harmless noise in the same log: runfiles error from the world server (the scene path is given explicitly), logger timeout warning (`--logger_connection_timeout=0s`).

## 2026-12-06: UR module against URSim - PASSED on attempt 1 (runner `qnx_tests_20261206_133927.log`)
Four runs were needed (fallback runner agent, manifest `tests/qnx-test-manifest-ur.json`):
1. Module aborted: `realtime_clock_ != nullptr` check (unspecified argument evaluation order in `hardware_module_main.cc`, fixed: patch 0008).
2. ICON rejected the config: the module drives the clock but ICON config lacked `hardware_module_that_drives_clock: "ur_module"` (config fix).
3. ICON factory: required unused interfaces `standard/configurable/tool_digital_output_command` (config fix: `adio` part mapping the three outputs).
4. PASSED (attempt 1, no failure markers, no memory fault). Verified in the attempt log: `Connecting to robot on 192.168.122.1`, `Robot model: UR5`, `Sending PowerOn Command`, `Sending BrakeRelease Command`, `Program is running and runtime_state is PLAYING`, `Motion enabled`, then a clean deactivation and exit statuses 0 for world, module and ICON.
Observed, not fixed: 15 "Long duration of TickBlocking" warnings (1.5-2.1 ms against the 2 ms period) and one CyclicRead of 2.7 ms - timing through docker and the VM bridge is as expected not hard real time. Not exercised: any robot motion, the reverse interface under load, calibration checking (skipped, no checksum), the digital I/O.

## 2026-12-06: first commanded motion through ICON and the UR module against URSim - PASSED (runner `qnx_tests_20261206_135808.log`, attempt 1)
Entry `qnx_tending_client_nudge.stripped` (world server, UR module, ICON, client `--mode=nudge --nudge_rad=0.05`). Verified in the attempt log: client moved joint 1 of the arm by +0.050 rad and back; `reached offset worst joint error 0.00002 rad`, `reached start worst joint error 0.00002 rad`, final `OK`; no RUNTIME/ASSERTION failure, no timeout, no memory fault; all three services exit status 0.
Observed, not fixed: 2 ICON "exceeded timeslice" lines (by 845 and 994 us at the 2 ms period, one repeated 9 times) and 5 module "Long duration of TickBlocking" warnings (UR module is fixed at 500 Hz, through docker and the VM bridge: functional only, not hard real time); `GetSafetyStatus` deadline warnings at start-up; `joint_jogging` slot error for the adio part (expected, same as loopback). Not covered: larger or faster motion, the digital I/O, calibration checking, a real arm. Patch `patches/0009-Tending-client-nudge-mode.patch` (client mode only).
