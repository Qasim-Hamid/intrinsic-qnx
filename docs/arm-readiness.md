# Readiness for a real arm and for ARM (aarch64) - status 2026-12-06

## Done on x86_64 (QNX VM, runner evidence)
- ICON + loopback module + world server + tending client run end to end (simulated UR5e), 100/250 Hz stable, 500 Hz functional.
- No allocations in realtime control cycles (rtmalloc, 100/250 Hz). Timer-tick wake-up latency fixed (sleep-then-spin).
- 10-minute soak at 250 Hz (~112k cycles): min headroom +719 us, no overruns.
- Fault injection: module killed or frozen -> ICON fails safe and shuts down (after BinaryFutex robust/bounded-lock fix).
- Real UR hardware module (`universal_robots`, RTDE) cross-compiles and links for QNX; not run against a simulator or robot.
- Thread stack default raised to 4 MiB; shared memory, lockstep, scheduling tests pass.

## Before connecting a real robot (not done)
1. Replace the loopback module with a real vendor hardware module (HAL interface, e.g. UR RTDE) built for QNX; the loopback module only echoes commands.
2. Safety: waypoints in the tending client are illustrative and not collision checked; add real world/collision model, speed/force limits, e-stop path, and a watchdog on module loss. Test only with the robot's own safety system active and at low speed.
3. Real-time hygiene: `disable_malloc_guard: true` is still needed because the QNX malloc guard is a stub; add a repeatable no-allocation test (rtmalloc via runner) as a gate.
4. Pin ICON main loop and module threads to different cores (see 500 Hz starvation); the spin-wait needs a dedicated core. Do not use one CPU.
5. Run a longer soak (hours) at the chosen rate; the 10-minute run is done.
6. Test the UR module against a UR simulator (e.g. docker `universalrobots/ursim_e-series`, not pulled: host disk 92% full) before a real arm.

## Before moving to ARM (aarch64)
1. Add an aarch64 QNX platform/toolchain in Bazel (`aarch64-unknown-nto-qnx800`); rebuild the Rust/Zenoh overlays (target triple gating on `qnx`).
2. Re-check x86-specific code: the rtmalloc/benchmark tools, any inline asm, `ntox86_64-*` tool names in scripts, ELF checks in `qnx-test-runner.sh` (x86-64 only).
3. Re-measure timer tick and wake-up latency (`tests/rt_bench/rt_latency`); the 1.5 ms spin margin assumes a 1 ms tick.
4. Re-run the whole manifest on an aarch64 target; update the runner target and ELF machine check.
5. Disk: target images are small (the x86 VM `/tmp` is ~1.9 GB); keep binaries stripped.
