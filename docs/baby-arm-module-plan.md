# Baby Robot Arm hardware module - scope (2026-12-06, plan only, no code)

Source read: https://github.com/qnx/Baby-Robot-Arm-with-Gamepad-Control (README, `PCA9685.py`, `arm_control.py`, `arm_controller_node.py`). Facts below come from those files; items marked UNKNOWN were not verified.

## What the arm is
- 6 hobby servos on a PCA9685 (I2C, address 0x40, `smbus` bus number 1 in `PCA9685.py`), channels 0..5 = base, shoulder, elbow, wrist pitch, wrist roll, gripper (code comments; the README lists a different roll/pitch order - inconsistent).
- Servo range per joint in code: 270 deg (base, shoulder, elbow), 180 deg (wrist x2, gripper). PWM limits (counts at 50 Hz): 602-1012 for joints 0-4, 620-930 for the gripper. A joint position of 0..100 % maps linearly onto min..max pulse.
- Control loop in the repo: 50 Hz, exponential smoothing (factor 0.075), servos released after 5 s without input. Open loop: no sensor of any kind, so the true arm position is never known.
- Gamepad input via QNX HIDDI, IK via KDL (`ik_solver`), all ROS2 Jazzy nodes. None of that is needed for an ICON module.

## Mapping to ICON
A hardware module (like `loopback_hardware_module` and the UR module) advertises interfaces; ICON's arm part reads/writes them.
- Command: `joint_position_command` (6 DoF) -> convert radians to pulse counts per joint, write channel registers.
- State: `joint_position_state` and `joint_velocity_state` can only be the last commanded (smoothed) value. This must be documented as "commanded, not measured"; ICON's arrival checks would pass trivially.
- Also needed by the arm part: `joint_system_limits` (the loopback module advertises it) and a kinematic model for the world server (`ur5e_scene_object.gzf` equivalent). UNKNOWN: the repo has `3dmodels/` (STL parts for printing) and an IK solver config but no URDF/scene object ICON can use; a simple 5/6-link model would have to be authored and its link lengths measured.
- Safety/fault: no feedback to detect a stalled servo; use software limits (from the repo's min/max) and release servos (all-off, `disable_all_pwm`) on shutdown or when ICON stops.

## I2C on QNX (checked in the SDK)
`<hw/i2c.h>` ships in the SDP 8.0 target headers: `devctl()` with `DCMD_I2C_SEND` / `DCMD_I2C_RECV` / `DCMD_I2C_SENDRECV` on `/dev/i2cN` (`i2c_send_t` has `slave` address, `len`, `stop`). A C++ module can write PCA9685 registers directly this way, no Python. UNKNOWN (needs the target): whether the Pi image has the I2C resource manager running, the device node name (`/dev/i2c1`?), and whether the Pi 5 is supported by the QNX BSP at all (not confirmed from any source I read).

## Proposed work (ordered)
1. Module skeleton for aarch64 + a host/unit test that checks radians -> pulse mapping and limit clamping (no hardware).
2. PCA9685 register layer over `devctl` with an injectable bus interface (fake for tests).
3. ICON config for the module (6-joint arm part), a measured simple kinematic model, 50 Hz control period (not the 500 Hz of the UR module).
4. Bring-up on a real Pi (the developer runs it; the runner VM is x86_64 and has no I2C).
5. Safety: servos released on stop, limits enforced in the module, documented "open loop" caveat.

Effort estimate: module and tests are small; the kinematic model and the QNX-on-Pi I2C bring-up are the unknowns that decide the schedule.

## Progress 2026-12-06: step 1-2 done (hardware independent)
`intrinsic_control/intrinsic/icon/hardware_modules/baby_arm/` (patch `patches/0011-*`): `servo_mapping` (radians <-> PCA9685 pulse, clamp + report, validation) and `pca9685` (register layer over an `I2cBus` interface, sequences from the repo's `PCA9685.py`), with `servo_mapping_test` (8 tests) and `pca9685_test` (7 tests, fake bus asserts exact register writes, e.g. 50 Hz prescale 121).
Evidence: host (Linux) run of both targets PASSED (15/15, Bazel log). Cross-compiles for QNX x86_64 and aarch64 with 0 errors. NOT run on QNX or any hardware (not in the runner manifests). Still open: devctl I2C bus, ICON module wrapper, kinematic model, Pi bring-up.
