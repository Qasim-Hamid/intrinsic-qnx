# Milestone 18: reduced machine-tending demo (UR5e, simulated)

Requested 2026-12-05: the developer asked for the longest current task to be
worked autonomously while they are less available.

Goal: ICON on QNX runs real-time control of a simulated UR5e through a
pick / load / return cycle. This is not full OMTS: no perception, MoveIt,
behaviour trees or Gazebo.

Working limits (stated to the developer): no commits or pushes, no new VMs or
large downloads, nothing deleted, nothing run on the QNX target; builds with two
low-priority jobs; stop building before free disk drops below about 3 GB.

| Step | Content | Status |
|---|---|---|
| A | World server: upstream UR5e scene object served over the standard ObjectWorldService gRPC interface (ICON unchanged) | BUILD PASSED - NOT RUNTIME TESTED: `//intrinsic_control/intrinsic/icon/control/services:qnx_world_server` |
| B | Arm part configured against the loopback module | BUILD PASSED - NOT RUNTIME TESTED: `scripts/qnx_{icon,loopback_module}_tending.textproto` |
| C | Client on port 8128 commanding a motion | BUILD PASSED - NOT RUNTIME TESTED: `//tests/qnx_workflow:qnx_tending_client`, package `build/m19-tending/` |
| D | Tending sequence with digital I/O for gripper and machine | BUILD PASSED - NOT RUNTIME TESTED: opt-in loopback digital I/O, `loopback_joint_command_state_integration_test`, `adio` part in the tending config, gripper/vise handshakes in the client. Joint angles are illustrative, not collision checked |
| E | 500 Hz and timing | PORTING: `scripts/qnx_*_tending_500hz.textproto`; two cycles passed on the Linux host (non-realtime, so no timing evidence). QNX timing needs a target run |

## Findings

- The ICON server needs no change: it takes the world service address from
  `intrinsic_runtime.interfaces` in its config.
- The loopback module (before step D) advertised the arm part's position command,
  states, payload, limits and safety status. It had no digital I/O (added in
  step D) and has no force-torque interface.
- QNX test runner (tried 2026-12-05): stopped at local validation (manifest
  artifact missing). The runner also targets .63; the VM is now .64.
- Disk: 14 GB free after removing unused Docker images and build cache
  (developer authorized).

## Host (Linux) end-to-end result, 2026-12-05

`scripts/host_tending_e2e.sh`: world server, loopback module, ICON
(`--non_realtime`, mlockall skipped) and client. `--mode=status` OK;
`--mode=tend --cycles=2` OK: all 8 waypoints and 4 gripper/vise confirmations
per cycle (9.8 s and 7.7 s). Both loopback tests passed. This is not QNX
runtime evidence.

Defects found and fixed by the host run:
- Linux build broken by the port: `SharedMemoryManager::AddLockstep` depended
  on QNX-only includes and members.
- New digital I/O test did not advertise `icon_state` before `Init`.
- Client did not call `ResetWatcherLoopState()` between motions.

Seen in the ICON log, not fatal: the jogging service rejects the `adio` part
("not compatible with any of the Slots"); one "Timed out reading from Part
status queue".

## QNX unit tests (2026-12-05)

Runner PASSED 9/9 on the VM, including the loopback digital I/O tests and the
shared-memory tests (`test-results/qnx_tests_20261205_223319.log`). The end-to-end demo below is still to be run.

## QNX target run

Package `build/m19-tending/`, commands in its `RUN.md`.
