# Current State — authoritative handoff

Last updated: 2026-12-05. Read this first in a fresh Claude or Codex session; do not replay old transcripts.

## Objective

Produce and validate the full production ICON runtime ELF for QNX 8.0 x86-64:
`//tests/qnx_workflow:qnx_icon_runtime` (in `intrinsic-core/`).

## Completed and runtime-validated (do not repeat)

Milestones 5–12: BinaryFutex, shared-memory manager/lockstep, HAL boundary, loopback module and production executable, realtime probe, reduced trajectory demo, proxy integration, RTCL fake-session 60/60, application-layer smoke, full Session 72/72 (human-provided). Evidence: `docs/porting-progress.md`, `test-results/`.

## Production runtime status: standalone startup MANUALLY TESTED - PASSED

`qnx_icon_runtime` built on 2026-12-05 (`batch13`). Saved copy with checksums: `build/m13-runtime-output/`. Details: `docs/build-results.md`.

## Next steps

Done (developer-run): standalone startup/shutdown, and ICON + loopback module over shared memory with motion enabled (M14, commands ignored).

1. Independent code review.
2. Client RPC against ICON port 8128.
3. Realtime mode (`--realtime`; needs CPU affinity, previously reported unsupported on QNX).
4. Joint motion: needs an arm part plus an ObjectWorldService for kinematics.

## Critical platform fact: QNX Rust target identity

Bazel passes `--target=x86_64-pc-nto-qnx800`; `qnx-rustc-wrapper.sh` rewrites it to the SDK target `x86_64-pc-qnx`. Verified with `rustc --print cfg --target x86_64-pc-qnx`:

```
target_os="qnx"   target_env=""   target_family="unix"
```

So code compiled for QNX sees `target_os = "qnx"`, never `target_os = "nto"` / `target_env = "nto80"`. In libc's `src/unix/nto/mod.rs` the `cfg_if! { if nto70|nto71 {...} else {...} }` takes the **else** branch. Every crate patch must gate on `target_os = "qnx"`. Do not globally remap the target identity.

## Rebuild command

```
cd intrinsic-core && /usr/bin/bazel-real --bazelrc=/dev/null build //tests/qnx_workflow:qnx_icon_runtime \
  --platforms=//qnx_toolchain:qnx_x86_64 --host_platform=//intrinsic_sdk/bazel:linux_x86_64 \
  --spawn_strategy=local --jobs=4 --verbose_failures > /tmp/qnx_icon_build_<tag>.log 2>&1
```

## Temporary resources (in /tmp — not durable)

- `/tmp/zenoh-rebuild.RfUDsj/` — overlay working tree; durable copy is `intrinsic-core/intrinsic/production/external/patches/zenoh-c-qnx-platform-triples.patch` (applies after `zenoh-c-upstream-shm-path.patch`).
- Patch generator scripts in the session scratchpad.

## Outstanding risks

- All ports are compile/link validated only.
- Disk about 8.7 GB free.
- `intrinsic_sdk/third_party/zenoh_c/zenoh_shm_path.patch` and `BUILD.bazel` carry older local edits (patch is garbled); left untouched and no longer used by the zenoh-c override.
- Session tests 72/72 rest on human-provided output.

## Git state

Committed locally on branch `qnx-port` in both repos (not pushed). `intrinsic-core` base is upstream `f93e479f`; its commit is exported to `patches/0001-*.patch`.
