# Automated QNX Testing

The repository-managed runner validates approved QNX test executables on the dedicated QNX VM at `192.168.122.64`. Target execution is intentionally not performed by ordinary agents; only the controlled `qnx-test-runner` workflow may invoke the runner.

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
