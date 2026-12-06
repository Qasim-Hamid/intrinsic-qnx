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

## UR simulator status (2026-12-06)
- Docker image `universalrobots/ursim_e-series:latest` pulled (host disk now 86%). `docker run -d --name ursim -e ROBOT_MODEL=UR5 -p 29999:29999 -p 30001-30004:30001-30004 universalrobots/ursim_e-series` starts; RTDE (port 30004) answers the protocol-version handshake within seconds (reply `00045601`). The container is stopped when not in use.
- Not done: running the QNX `ur_module_main` against it. Open points: the module config (`UniversalRobotsModuleConfig`: `robot_ip` = host `192.168.122.1`, `reverse_interface.reverse_ip` = the VM `192.168.122.63` so the robot can connect back), putting the simulated robot in remote control with power on and brake release, the ICON part config for a UR5e on `ur_module` (the loopback configs use the loopback module's parts), and a runner entry. The module is built for 500 Hz and drives the realtime clock; expect jitter through Docker and the VM bridge, so a functional check is the realistic goal.
- Iteration cost: each runner run executes the whole manifest (~70 min). A small separate approved manifest for the UR entries would make iteration practical; this changes the approved runner policy, so it needs your decision.

## UR module against URSim: functional PASS (2026-12-06)
The real Universal Robots hardware module (QNX build) with ICON on the VM connected to URSim over the bridge, powered on, released brakes, started the robot program and reached `Motion Enabled`; clean shutdown. Runner evidence: `test-results/qnx_tests_20261206_133927.log` (attempt 1). Two code changes were needed (patch 0008: configurable file paths, evaluation-order fix for the clock pointer) and three config corrections (see `docs/debugging-log.md`). Open: no motion commanded yet, timing warnings (not hard real time through docker), real robot untested.

Update 2026-12-06 (later): a commanded motion also works. ICON on QNX drove the simulated UR5 through the real UR module: joint 1 moved +0.05 rad and back, arrival error 0.00002 rad (runner `test-results/qnx_tests_20261206_135808.log`, attempt 1). Timing warnings remain (500 Hz module through docker/bridge).

## aarch64 build (2026-12-06)
The full ICON runtime now cross-compiles for QNX aarch64 (see `docs/build-results.md`). Compile/link only; needs an aarch64 QNX target (e.g. Raspberry Pi) for any runtime evidence, and the runner's x86-64 ELF check must be extended before it can deploy aarch64 binaries.
