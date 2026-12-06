# Current State — authoritative handoff

## 2026-12-05 evening: milestone 18 (reduced tending demo) - BUILD PASSED - NOT RUNTIME TESTED

- Everything is uncommitted. Target package: `build/m19-tending/` (`RUN.md`).
- `tests/qnx-test-manifest.json`: 9 tests, current checksums. Runner attempt
  failed before deployment: `No route to host` to 192.168.122.63
  (`test-results/qnx_tests_20261205_210609.log`). VM last seen at .64.
- Build: `--spawn_strategy=sandboxed --sandbox_writable_path=$HOME/.qnx`
  (unsandboxed builds pick up undeclared headers). Use `--jobs=1` for the final
  links; two parallel links exhausted memory.
- UR5e meshes: `scripts/fetch_lfs_assets.py`; the 21 files are `skip-worktree`.
- Host check (not QNX evidence): `scripts/host_tending_e2e.sh`.
- Runner on .64: PASSED 9/9 (`test-results/qnx_tests_20261205_223319.log`). Next: developer runs `RUN.md` (world server, module, ICON, client).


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

## 2026-12-06: malloc guard is a no-op on QNX

`intrinsic_control/intrinsic/icon/utils/malloc_guard_qnx.cc` (earlier port step)
implements the whole malloc guard API as stubs: `IsMallocGuarded()` and
`AreMallocGuardHooksInstalled()` return false and `SetGlobalMallocGuardReaction`
does nothing. Setting `disable_malloc_guard: false` therefore detects nothing on
QNX, so no allocation-free real-time evidence exists, and the 250 Hz overrun cause
(possible allocation at action start) cannot be checked with the guard. Real
options: an LD_PRELOAD malloc interposer that logs calls from the ICON realtime
thread, or porting the PLT-hook guard to QNX ELF. Neither is started.

## 2026-12-06: rtmalloc allocation diagnostic (host-built, awaiting target run)

Goal: evidence whether ICON/module realtime threads allocate (QNX malloc guard is a
stub). Feasibility checked on the host: QNX `ldqnx-64.so.2` supports LD_PRELOAD;
`qnx_icon_runtime` imports `malloc`/`free`/`_Znwm` dynamically from libc/libc++ (no
custom allocator); SDK has libbacktrace. `tools/rtmalloc/rtmalloc_preload.c` wraps
malloc/calloc/realloc/posix_memalign/memalign/aligned_alloc, flags threads running
SCHED_FIFO/RR at priority >= 30 (or a name prefix), records call sites in fixed tables
and reports at exit / SIGUSR1. Host test (Linux): reports only the realtime-named
thread. Cross-built `build/rtmalloc/` and packaged into `build/m19-tending/`
(`librtmalloc.so`, `rtmalloc_test`, `lib/libbacktrace.so.1`, `RTMALLOC.md`).
Next: developer runs RTMALLOC.md steps 1-3 on the VM; then map addresses with
`ntox86_64-addr2line` against the unstripped binary. Limits: allocations made inside
libc via internal calls are not seen; zero results cover only the paths that ran.
