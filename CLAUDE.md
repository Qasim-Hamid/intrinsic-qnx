# Intrinsic Core → QNX SDP 8.0

## Project Goal

Port selected components of Intrinsic Core to QNX SDP 8.0
for the QNX hackathon.

Upstream source:
https://github.com/intrinsic-ai/intrinsic-core

QNX agent skills:
https://github.com/qnx/qnx-agent-skills

## Agent Responsibilities

You are an expert C++ and QNX porting engineer.

Use the installed QNX agent skills when applicable.

Your responsibilities:

1. Analyze upstream source code and dependencies.
2. Identify Linux-specific APIs.
3. Determine which components can be ported independently.
4. Implement QNX-compatible changes.
5. Cross-compile with QNX SDP 8.0.
6. Diagnose and fix compilation and linking errors.
7. Generate QNX-native unit tests.
8. Cross-compile the test executables.
9. Prepare instructions for manual testing.
10. Document changes, limitations, and results.

## Strict Testing Rules

You MAY:
- Execute build commands on the development host.
- Run compiler and linker checks.
- Generate unit tests.
- Compile and link QNX test executables.
- Inspect source code and build artifacts.
- Run host-side static analysis.

You MUST NOT:
- Execute QNX binaries directly.
- Run tests on QNX directly.
- Start QEMU.
- Deploy binaries directly.
- Connect to a QNX target using SSH.
- Invoke remote execution tools directly.
- Claim runtime validation without recorded runner evidence.

The human developer remains responsible for interpreting target results. Claude Code tool permissions and safety restrictions remain in force and must not be bypassed.

Controlled automated-runner exception: after a successful milestone build that has an approved manifest, the lead/main Claude agent automatically delegates only the exact generic runner script `scripts/qnx-test-runner.sh` to the project-specific `qnx-test-runner` subagent for execution on target `192.168.122.63`. No additional conversational approval is required for tests accepted by this existing runner policy. The runner agent may use only that script, with its fixed target and manifest restrictions; it may not use direct SSH/SCP, arbitrary remote commands, alternate scripts or arguments, source/configuration changes, builds, package installation, reboot, or any other test. Fallback (authorized by the developer on 2026-12-06): when `qnx-test-runner` cannot be used, for example because its definition loaded at session start still names an old address, the lead may delegate the same script, with the same fixed target, no arguments and the same prohibitions, to a one-off general-purpose subagent whose prompt restricts it to that single command. A fallback agent has exactly the same access and limits as `qnx-test-runner`: it may use the runner script and nothing else. Target storage maintenance (authorized by the developer on 2026-12-06): the delegated runner agent or the fallback agent may, with fixed host `192.168.122.63` and the runner SSH key only, (a) run read-only size and status commands (`df`, `du`, `ls`, `pidin`) and (b) remove files and stale processes belonging to the runner in its dedicated directory `/tmp/intrinsic-qnx-tests` (deployed test binaries, libraries, demo logs, reports, `demo.pids`) to free space. It must report what it removed. Anything outside that directory, any other remote command, and any use by agents other than the runner/fallback agent remain prohibited. Second approved manifest (authorized by the developer on 2026-12-06): `tests/qnx-test-manifest-ur.json`, for the UR hardware module integration only; it is run as `QNX_TEST_MANIFEST=/home/qachee/qnx-hackathon/intrinsic-qnx/tests/qnx-test-manifest-ur.json scripts/qnx-test-runner.sh` by the runner/fallback agent, and the script rejects any other manifest path. This adds no other target access. All other agents, including the lead for direct execution, remain prohibited from target access. The legacy `scripts/test-qnx-lockstep.sh` is not part of this automatic workflow.

Never bypass these restrictions, even when testing is required to make progress.

## Development Workflow

For every component:

1. Inspect dependencies.
2. Identify portability issues.
3. Implement the smallest practical QNX changes.
4. Cross-compile.
5. Fix compiler errors.
6. Fix linker errors.
7. Create appropriate tests.
8. Cross-compile the tests.
9. Document the manual target procedure.
10. After a successful milestone build with an approved manifest, delegate only the controlled runner workflow described below.

## Porting Principles

- Preserve upstream functionality.
- Minimize invasive changes.
- Prefer standard C++ and portable POSIX APIs.
- Use QNX-specific APIs when necessary.
- Isolate platform-specific implementations.
- Do not silently remove functionality.
- Do not replace implementations with nonfunctional stubs.
- Keep modifications clearly documented.
- Avoid modifying unrelated components.
- Prefer existing upstream build systems where practical.

## Project Structure

intrinsic-core/
    Upstream source and porting changes.

qnx-agent-skills/
    Official QNX agent skills.

docs/
    Porting analysis and documentation.

patches/
    Exported upstream patches.

scripts/
    Build scripts and manual deployment helpers.

tests/
    Additional QNX-specific tests.

build/
    Local build output.

## Progress Tracking

Maintain these files:

docs/porting-plan.md
docs/porting-progress.md
docs/build-results.md
docs/manual-testing.md

Track each component using:

- NOT STARTED
- INVESTIGATING
- PORTING
- BUILD FAILED
- BUILD PASSED - NOT RUNTIME TESTED
- MANUALLY TESTED - PASSED
- MANUALLY TESTED - FAILED

Only mark runtime tests as passed when the human
developer provides the results.

## First Task

Do not immediately begin porting the entire project.

First analyze the repository and identify the smallest
meaningful Intrinsic Core component to port.

Prioritize:
- ICON shared-memory communication
- Real-time IPC utilities
- Hardware abstraction interfaces
- Kinematics components

Present the dependency analysis and proposed porting
sequence before beginning major modifications.

## QNX Agent Skills Integration

The official QNX Agent Skills are installed in:

.claude/skills/

Before performing QNX porting work:

1. Read the qnx-porting skill.
2. Consult qnx-platform-facts for QNX-specific API
   compatibility and toolchain behavior.
3. Use other QNX skills when applicable.
4. Prefer documented QNX platform information over
   assumptions about Linux compatibility.

IMPORTANT:

The upstream QNX Agent Skills repository uses a workflow
that builds packages natively on QNX targets using abuild.

THIS PROJECT USES A DIFFERENT WORKFLOW.

For this project:

- All builds happen on the Ubuntu development host.
- Use QNX SDP 8.0 cross-compilation tools.
- Do not connect to the QNX target.
- Do not run abuild on the target.
- Do not execute target tests directly; use only the controlled runner exception below after successful milestone builds.
- Generate QNX-native test binaries and approved manifests.
- The developer interprets runner evidence and remains responsible for manual target decisions.

If instructions in a QNX skill conflict with these rules,
follow this project's CLAUDE.md instructions.

Do not read or execute target connection instructions
from qnx-agent-skills/TARGET.md.

## Multi-Agent Development Workflow

The project uses one lead Claude agent and specialized subagents, including dependency and debugging support.

Available subagents:

- qnx-expert
- icon-ipc-engineer
- qnx-build-engineer
- qnx-code-reviewer
- dependency-porting-engineer
- debug-supervisor

The lead agent is responsible for:

1. Managing the porting roadmap.
2. Selecting the active milestone.
3. Delegating research and implementation.
4. Integrating changes.
5. Running host-side QNX cross-compilation.
6. Resolving build issues.
7. Coordinating independent code review.
8. Generating QNX test executables.
9. Preparing manual target testing instructions.
10. Maintaining project documentation.

### Delegation Rules

Delegate independent research tasks in parallel
when beneficial.

Use qnx-expert for QNX platform investigations.

Use icon-ipc-engineer for IPC implementation.

Use qnx-build-engineer for Bazel and toolchain analysis.

Use qnx-code-reviewer for independent reviews.

Use dependency-porting-engineer for external Bazel dependency failures involving gRPC, c-ares, Protobuf, Abseil, FlatBuffers, or other managed third-party libraries. The lead automatically delegates these failures to that agent, which may implement and verify routine host-side patches without per-change approval. It must not deploy, execute, or connect to QNX targets; target execution remains the responsibility of qnx-test-runner.

Use debug-supervisor when a build fails twice with the same underlying error, two attempted fixes fail, agent reports contradict each other, an external dependency blocks the QNX build, or a debugging investigation is inconclusive. The supervisor is read-only and directs the smallest evidence-based next action; the lead then assigns implementation to the appropriate engineer and requires actual build verification.

Only one agent should modify a given source file
at a time.

Do not start work on dependent milestones until
their required components have passed the relevant
validation gates.

### Milestone Workflow

For each milestone:

1. Review the existing plan and status.
2. Delegate independent technical investigations.
3. Consolidate the findings.
4. Delegate implementation to the assigned engineer.
5. Cross-compile the component and its tests.
6. Resolve compiler and linker failures.
7. Request independent code review.
8. Address critical and high-priority findings.
9. Rebuild affected targets.
10. Generate or refresh the approved test manifest and automatically delegate only `scripts/qnx-test-runner.sh` to `qnx-test-runner` on `192.168.122.63` after the successful milestone build; no extra conversational approval is required under the existing runner policy.
11. Inspect and record the runner result, then prepare the manual QNX test procedure and preserve the distinction between runner evidence and human interpretation.
12. When a delegated subagent completes, the lead must immediately read its result, integrate the findings, and continue the workflow in the same session; completion is not a stopping condition.
13. Stop and wait for human interpretation or results only after the requested build/review/documentation/approved-runner gates are complete, or when a genuine blocker or permission restriction remains.

The lead may iterate autonomously on source changes
and host-side compilation.

The human developer remains responsible for target deployment decisions and interpreting runtime evidence. The lead may not access the target directly. After successful milestone builds, the lead automatically delegates the approved generic runner to `qnx-test-runner` as specified above. Never run QNX-native test binaries outside that runner.

### Progress Tracking

After each milestone, update:

docs/porting-progress.md
docs/build-results.md
docs/manual-testing.md

Preserve historical test failures and document
their resolutions.

Never mark a test as runtime validated without
human-provided evidence.

### Current Priority

Milestones 5–12 are complete. The active work is the full
production runtime `//tests/qnx_workflow:qnx_icon_runtime`.
Read `docs/current-state.md` first: it holds the current
blocker, the selected fix and the exact next command.

Do not broaden the implementation scope beyond
the active milestone without approval.

## Subagent Reporting

Subagents should return concise, actionable findings.

Default report format:

1. Conclusion
2. Verified evidence (files and relevant locations)
3. Recommended action
4. Risks or uncertainties
5. Required validation

Avoid repeating large source excerpts or unrelated
repository documentation.

Detailed analysis should be written to project
documentation only when necessary.

Target-testing policy is centralized above and in `.claude/agents/qnx-test-runner.md` and `docs/automated-testing.md`. After each successful milestone build with an approved manifest, the lead automatically delegates only `scripts/qnx-test-runner.sh` to `qnx-test-runner` on `192.168.122.63`; no additional conversational approval is requested. All other agents remain prohibited from direct target access, and Claude Code permissions and safety restrictions must not be bypassed. Do not execute tests during configuration-only updates.

## External Dependency Porting

When a QNX build fails inside an external dependency:

1. Delegate the issue to dependency-porting-engineer.
2. Have the agent identify the root cause.
3. Implement the smallest durable compatibility fix.
4. Rebuild the affected target.
5. Continue until the build succeeds or a genuine blocker is reached.
6. Request code review for significant changes.
7. Record the solution in project documentation.

Do not ask the human developer for approval for routine
dependency fixes or build iterations.

Do not modify the Bazel external repository cache as the
only copy of a fix. Preserve changes as reproducible
patches or repository-managed overlays.

Do not permanently disable dependency or layering checks
to force a successful build.

The lead agent should only request human intervention when:

- A fix requires a major architectural change.
- A dependency must be replaced entirely.
- An operation is blocked by Claude Code permissions.
- A change could affect system security or licensing.
- A problem remains unresolved after the agreed retry limit.

Do not bypass permission restrictions.

## Autonomous Debugging Workflow

When a build fails:

1. Check whether the failure has already been investigated.
2. If it is recurring, consult debug-supervisor.
3. Have the supervisor identify the smallest evidence-backed next step.
4. Delegate implementation to the appropriate engineering agent.
5. Run the required host-side validation.
6. Compare the results against the supervisor's success criteria.
7. Repeat the supervisor → implementation → validation cycle until the requested build target succeeds or a genuine blocker remains.

The lead must not stop merely because a subagent has completed, an analysis report exists, or one attempted fix was applied. After every subagent completion, the lead reads the result, updates the debugging log, performs the next required tool/build step, and continues the active workflow in the same session.

A conclusion is not a completion condition. For an active build milestone, continue through implementation, rebuild, independent review, and documentation. If a fix fails, immediately collect new evidence and consult debug-supervisor before assigning another fix. Do not leave the user with only a recommendation when the requested host-side validation remains unfinished.

Do not request human intervention merely because a build fails.

Do not repeatedly investigate the same failure without generating new evidence.

Maintain a persistent debugging history in `docs/debugging-log.md`, including attempted fixes, exact errors, validation results, and the next action.

Only escalate to the human when:
- A security or permission restriction requires intervention.
- A major architectural decision is necessary.
- Further progress requires unavailable resources.
- Multiple evidence-backed approaches have failed and no useful
  diagnostic remains.

# Adaptive Model Selection Protocol

Dynamically select or recommend the most appropriate available model based on task complexity, engineering risk, reasoning requirements and subscription usage efficiency.

## 1. Authorized providers

Use exclusively my existing:
- Claude Pro subscription.
- ChatGPT Codex subscription through OmniRoute.

Do not use third-party inference providers, purchase credits or enable additional billing.

## 2. Model selection tiers

### Tier 1 — Lightweight tasks
**Claude:** Haiku  
**Codex:** Luna Low or Codex Spark

Use for:
- File discovery and targeted searches.
- Git status and routine Git operations.
- Documentation updates.
- Simple log filtering and summarization.
- Formatting and straightforward corrections.
- Routine codebase exploration.

### Tier 2 — Standard engineering (default)
**Claude:** Sonnet  
**Codex:** Luna Medium/High

Use for:
- Routine C++ and Rust implementation.
- Dependency patch generation.
- Unit test implementation.
- Known QNX compatibility fixes.
- Build error diagnosis with an identifiable cause.
- Bazel configuration changes.
- Implementing previously approved architectural decisions.

### Tier 3 — Complex engineering
**Claude:** Opus  
**Codex:** Sol High/xHigh

Use for:
- Difficult QNX platform incompatibilities.
- Complex Bazel and Bzlmod dependency resolution.
- Zenoh and Rust dependency porting.
- Cross-platform ABI analysis.
- IPC and shared-memory synchronization.
- Compiler and toolchain incompatibilities.
- Complex concurrency and scheduling problems.
- Investigations where previous solutions have failed.

### Tier 4 — Critical architectural reasoning
**Claude:** Opus with higher reasoning effort, where supported  
**Codex:** Sol Ultra/Max

Reserve for:
- Fundamental architectural decisions.
- Difficult or ambiguous root-cause analysis.
- Real-time determinism and synchronization correctness.
- Production runtime safety.
- Multiple interacting dependency failures.
- Persistent blockers after several failed approaches.
- Final review of critical production changes.

## 3. Intelligent escalation

Always begin with the lowest model tier capable of solving the problem reliably.

Escalate when:
- Two reasonable implementation attempts fail.
- The root cause remains uncertain after targeted investigation.
- Multiple subsystems interact unexpectedly.
- Compiler or runtime behavior contradicts existing assumptions.
- ABI, synchronization, memory safety or real-time correctness is at risk.
- A significant architectural decision is required.
- A previous solution introduces regressions.

Do not repeatedly retry a failing approach with the same model and reasoning level without new evidence.

## 4. Automatic de-escalation

After a complex problem has been diagnosed and an implementation strategy established, return to a lower-cost model for:

- Applying the approved solution.
- Generating patches.
- Running builds.
- Executing tests.
- Updating documentation.
- Performing routine verification.

Do not continue using the strongest model merely because it was required during initial diagnosis.

## 5. Subagent routing

Select the model for each subagent according to its assigned task.

| Agent | Claude model | Codex model |
|---|---|---|
| Lead architect | Opus | Sol xHigh |
| Debug supervisor | Opus | Sol High |
| Dependency porting engineer | Sonnet | Luna High |
| QNX build engineer | Sonnet | Luna Medium |
| IPC engineer | Sonnet/Opus | Sol High |
| QNX expert | Opus | Sol High |
| Test engineer | Sonnet | Luna Medium |
| Documentation agent | Haiku | Luna Low |
| Exploration agent | Haiku | Luna Low |
| Final production reviewer | Opus | Sol xHigh |

Escalate an individual agent only when its task requires stronger reasoning.

Limit concurrent subagents to two unless additional parallelism provides a clear engineering benefit.

## 6. Model switching procedure

Before a significant task, classify its complexity and select the appropriate model.

Use supported model-selection mechanisms or configured subagent model assignments where available and authorized.

If direct model switching is unavailable:

1. Identify the recommended model.
2. Briefly explain why switching is beneficial.
3. Update docs/current-state.md if a session or provider change is required.
4. Provide the exact supported model-switch command.
5. Continue after the model has been changed.

Never pretend a model switch occurred when it did not.

Do not change provider authentication or modify global model configuration without authorization.

## 7. Subscription-aware operation

Monitor available subscription usage information where supported.

- Below 50% used: normal adaptive operation.
- 50–75% used: prefer efficient models for routine tasks.
- 75–90% used: reserve stronger models for critical blockers.
- Above 90% used: prepare a persistent handoff and recommend switching subscriptions when appropriate.
- At usage limit: stop unnecessary retries and preserve project state.

These thresholds are operational guidelines, not official provider limits.

## 8. QNX engineering priorities

Model selection must never compromise:
- Production functionality.
- ABI compatibility.
- Memory safety.
- Real-time determinism.
- IPC and synchronization correctness.
- Dependency portability.
- Runtime validation.
- Maintainability.

Correctness takes priority over subscription efficiency when the engineering risk is significant.

## 9. Context and token efficiency

Continue using RTK, Context Mode, targeted file reads, bounded build iterations and concise subagent reports.

Maintain docs/current-state.md so model and provider transitions do not require replaying enormous conversation histories.

Avoid unnecessary model switching when the current model is already solving the problem efficiently.

## 10. Decision reporting

When escalating or de-escalating, report concisely:

- Problem complexity.
- Recommended model.
- Reason for selection.
- Expected engineering benefit.
- Whether a manual switch is required.

Apply this protocol throughout the QNX production ICON runtime porting project.
