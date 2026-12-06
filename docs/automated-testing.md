# Automated QNX Testing

The repository-managed runner validates approved QNX test executables on the dedicated QNX VM at `192.168.122.63`. Target execution is intentionally not performed by ordinary agents; only the controlled `qnx-test-runner` workflow may invoke the runner. Fallback authorized by the developer on 2026-12-06: if `qnx-test-runner` cannot be used (for example its definition, loaded at session start, names an old address), the lead may delegate the same script, with no arguments and the same fixed target, to a one-off general-purpose subagent restricted to that single command (no direct SSH/SCP, other scripts, edits, builds or installs). A fallback agent has exactly the same access and limits as `qnx-test-runner`: the runner script and nothing else, so it can run only what the manifest modes (`gtest`, `json_probe`) allow. Record the result as runner evidence and note that the fallback was used.

Target storage maintenance (authorized by the developer on 2026-12-06): the runner agent or fallback agent may run read-only size/status commands (`df`, `du`, `ls`, `pidin`) on the VM and may remove files and stale processes belonging to the runner in `/tmp/intrinsic-qnx-tests` (deployed binaries, libraries, demo logs, reports, `demo.pids`) to free space, reporting what it removed. Nothing outside that directory may be removed, and no other agent has target access. The runner script itself now empties `/tmp/intrinsic-qnx-tests` (keeping only `demo.pids`) at the start of every run with one fixed command, and logs `df` for that directory, so earlier deployments cannot fill the disk. Typical use of manual cleanup: after `No space left on device` during deployment (the VM's `/tmp` is on the 1.9 GB `/data` disk), clear the directory and re-run the runner.

## Approved manifests

Two manifests are approved (developer decision 2026-12-06): `tests/qnx-test-manifest.json` (default, full) and `tests/qnx-test-manifest-ur.json` (UR hardware-module integration, small, for fast iteration). Select the second with `QNX_TEST_MANIFEST=<absolute path>`; the script rejects every other path. Same target, same modes, same restrictions.

## Manifest

`tests/qnx-test-manifest.json` uses schema version 2. Every entry contains an explicit `mode`:

- `gtest` preserves the existing GoogleTest invocation (`--gtest_color=no`) and checks the expected passing test count.
- `json_probe` runs the executable without arguments, validates every output line as JSON with `jq`, and checks that each probe has an allowed status in `expected_status`. The probe set must match the map exactly; extra, missing, malformed, or unexpected-status lines fail the entry.

The manifest includes the approved M10 privilege probe under `build/m10-probe-output/execroot/_main/bazel-out/k8-opt/bin` and retains the existing M8 and OMTS GoogleTest entries. Checksums are pinned to the currently present artifacts. The runner accepts output trees under `intrinsic-core/bazel-bin`, the approved M10 output root, and the existing M8/OMTS output roots.

## Workflow

1. Cross-compile the listed QNX test targets on the host.
2. Confirm artifact paths and refresh checksums when binaries change. The helper currently generates the legacy GTest-only shape, so review or update the explicit schema-2 fields manually:

   ```bash
   python3 -I scripts/generate-test-manifest.py
   ```

3. Review `tests/qnx-test-manifest.json`, including each explicit mode and expected status map.
4. Delegate only the exact `scripts/qnx-test-runner.sh` to `qnx-test-runner`.
5. Inspect `test-results/` and update milestone documentation.

Before any deployment, the runner validates checksums, regular executable QNX x86-64 ELF type, safe names, approved output roots, and mode-specific manifest fields. It uses `/tmp/intrinsic-qnx-tests` on the target, applies a timeout, retries at most three times, and categorizes timeout, runtime, and assertion failures. Remote commands are fixed by the script; manifest values are not interpreted as arbitrary shell commands. The runner does not install packages, change target configuration, reboot, or delete unrelated target files.

## Workflow smoke test

Target:

```text
//tests/qnx_workflow:qnx_workflow_smoke_test
```

Expected manifest entry after building:

```text
tests/qnx_workflow/qnx_workflow_smoke_test
```

Expected GoogleTest count: 3.

The legacy `scripts/test-qnx-lockstep.sh` is not part of the automated workflow and must not be invoked by Claude agents. The smoke test validates QNX compilation, basic ABI properties, and standard-library behavior; it must not be host-executed because its QNX assertion intentionally fails on non-QNX hosts.

After a successful milestone build and manifest review, the lead automatically delegates the exact generic runner script to `qnx-test-runner`; no additional conversational approval is requested under the existing runner policy. Target execution is restricted to that agent and the fixed VM. Results are runtime evidence only when the script exits successfully and every manifest test passes its mode-specific validation. All other agents remain prohibited from direct target access, and Claude Code permissions and safety restrictions remain in force.

## `preload_probe` mode (2026-12-06)

Runs a pinned test binary with a pinned `LD_PRELOAD` library (used for the realtime allocation checker, `tools/rtmalloc`). Manifest entry fields: `preload` and `support_libs` (each `path`, `remote_name`, `sha256`; files must be x86-64 shared objects under `build/rtmalloc`), `env` (keys must match `^RTMALLOC_[A-Z0-9_]+$`, values `^[A-Za-z0-9._-]+$`), `expected_output` (fixed strings that must appear) and `forbidden_output` (must not appear). The remote command has one fixed shape: `env LD_LIBRARY_PATH=<remote dir> LD_PRELOAD=<remote dir>/<so> <env> <remote dir>/<test>`. Remote names must start with an alphanumeric character and be unique across tests and libraries. gtest and json_probe behaviour is unchanged. Independent review found no critical or high issues; its medium findings (env allowlist, name rules and uniqueness, absolute library path) were fixed. Known residual items: the remote directory is in world-writable `/tmp`, artifacts are not re-hashed after validation, and expected output is a substring match over merged stdout/stderr.

## `demo_probe` mode (2026-12-06)

Runs a multi-process demo on the target and asserts on each process's output. Used for the tending demo under the realtime allocation checker (entries `qnx_world_server.stripped` = idle baseline, `qnx_tending_client.stripped` = demo with client).

- **Files:** `demo_probe.files[]` (`path`, `remote_name`, `sha256`, `kind` = `exec` | `lib` | `data`). Paths must resolve under `build/m19-tending` or `build/rtmalloc`; checksums, ELF type (x86-64 executable / shared object) and a 16 MiB limit for data files are checked before deployment. A remote name must always refer to the same file across the whole manifest; each file is copied once.
- **Services** (started in order, each with a `ready` marker that must appear in its log within `ready_timeout` seconds): `name` (`^[a-z][a-z0-9_]*$`), `binary` (must be in `files`), `args` (allowlist `^[A-Za-z0-9._=/:@-]+$`; `@DIR@` becomes the remote directory), `preload` (boolean, uses `demo_probe.preload`), optional `report` (file name, passed as `RTMALLOC_REPORT`).
- **Client** (optional): runs the entry's own `remote_name` with `args`, killed after `timeout_seconds`; a non-zero exit fails the entry. `idle_seconds` adds a wait after the client (or for the whole run when there is no client).
- **Stop:** services get SIGTERM in reverse start order (SIGKILL after 25 s) - SIGTERM because background jobs of a non-interactive shell ignore SIGINT. ICON, the module and the world server all handle SIGTERM.
- **Output:** the remote script prints `===== <name> =====` sections (each service log, the client, `<name>.report` for allocation reports). `expected_output` / `forbidden_output` map a section name to fixed strings. Nothing is copied back from the target; all evidence arrives through the runner's output.
- **Fixed shape:** the script is generated by `build_demo_script`; every manifest value is allowlist-validated and quoted with jq `@sh`. The total time per entry is capped at 300 s. Stop any manually started demo processes on the VM first: the demo uses ports 8128, 17081 and 50051.
- Verified on the host with stand-in services (generator, ordering, SIGTERM shutdown, readiness failure, cleanup) and with stand-in `ssh`/`scp` (validation, single deployment, remote command shape). Not yet run on QNX.
- Review follow-up (independent review, no critical issues; one high fixed): a service that dies after becoming ready is now detected (liveness check and exit status at shutdown; crash statuses >= 128 other than SIGTERM fail the entry, RC 94); stale processes from a cut session are removed via `demo.pids` (only if the pid still runs the recorded binary); watchdog subshells no longer hold the ssh pipe; section headers are preceded by a blank line; section keys must name a service, `client` or `<service>.report`; `report` must match `^rt_[a-z0-9_]+[.]txt$` and may not collide with a deployed name; `binary` must be an `exec` file; the entry time budget must cover the sum of ready timeouts, client timeout, idle time, 25 s per service and 30 s margin; checksums are re-verified immediately before each copy. Host-tested with stand-in services (normal, mid-run crash with and without a client, log without trailing newline) and 9 deliberately invalid manifests (all rejected before any copy).
