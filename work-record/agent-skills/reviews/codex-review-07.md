# Codex review — agent-skills 07, restarted round 1

Reviewed `1eb22caa..424cf2e065dbd72e939131a7ad685ede9a2c4832` on
`ericlee4992/agents-md-trim`, in `/Users/ericlee06/.paseo/worktrees/1qmeipq9/agents-md-trim`.
The checkout was clean at the requested tip. Claude implemented; Codex independently reviewed under the updated
brief. The earlier review of `bb7cca8f` was stopped without a report; this report covers the final removal scope.

## Findings

None. No actionable P0–P3 findings in the reviewed changes.

## Rule-by-rule trim audit

Compared `git show 1eb22caa:AGENTS.md` with the final 136-line file, including the word diff. The non-Graft trim is
unchanged from the stopped round; the final revision removes its temporary Graft pointer. Line references below
are to the final tree unless explicitly marked as the old file.

| Removed, condensed or moved material | Where the requirement survives, or why removal is safe |
|---|---|
| Startup, ticket/spec/decision reads, reopening decisions, compaction and evidence distinctions | Preserved in `AGENTS.md:3–12`. |
| Detailed progress in the ticket; stable decisions in DECISIONS | The source-of-truth table still assigns these at `AGENTS.md:20–23`; `docs/DECISIONS.md:73` (T5) also retains the rule. |
| Second checkpoint description; checkpoint before starting another session | `AGENTS.md:37–41` requires continuous checkpoints and explicitly includes session end, branch and commit, verified/pending work, user decisions and next steps. Verification scope/results are required by `AGENTS.md:101–105` and `docs/DEVELOPMENT.md:9–14,50–55`. |
| STATE-top discipline, running-task process/log paths, archive preservation and unresolved work | Preserved at `AGENTS.md:30–35`; handoff checkout path remains at `AGENTS.md:40–41`. |
| T6's date; supplying the reviewer ticket/diff/decisions/evidence and re-reviewing fixes | Roles and independent clearance remain at `AGENTS.md:64–66`. Date/default history is in `docs/DECISIONS.md:74`; the mandatory `review-round` skill specifies brief contents at `.claude/skills/review-round/SKILL.md:42–58` and fixes/re-review at `:80–85`. |
| Tooling dates and Orca switch-back sentence | `docs/agents/tools-paseo.md:1–4`, `docs/agents/tools-buzz.md:3–6`, and `docs/agents/tools-orca.md:3–5` retain the provenance and switch instructions. Active routing remains at `AGENTS.md:87–89`. |
| Checkout layout's final mechanics pointer | The tooling pointer already names worktrees and handoff at `AGENTS.md:87–89`; concrete operations remain in `docs/agents/tools-paseo.md:32–44`. Layout and home-checkout handoff obligations remain at `AGENTS.md:92–97`. |
| Two test-scope bullets combined; full-suite escalation and explicit ticket reporting sentence | `AGENTS.md:101–106` preserves targeted scope, named tests/plans, simulator preparation, actual result inspection, reporting and the override of older tickets/specs/generic skills. `docs/DEVELOPMENT.md:9–14,24–55,58–75` retains selection, escalation and evidence requirements. Device installation alone still needs no full UI run. |
| Build-green sentence and pre-close caller/wiring checks | Build rule moved to `AGENTS.md:106`; caller/doc-comment agreement, reachable gated settings and actually sent mirrored messages moved to the mandatory pre-review self-check at `AGENTS.md:82–83`. No defect class was dropped from `:67–86`. |
| CI image, Xcode version and estimated duration | Image/version remain in `docs/DEVELOPMENT.md:440–448`. The old approximate 20-minute duration is an observation, not a gate. Local verification, CI on main, manual dispatch and investigating red runs remain at `AGENTS.md:111–113`. |
| Simulator screen-control bullet | Moved intact in substance to `AGENTS.md:131–132`; builds/tests still use xcodebuild. |
| TestFlight script description | `.claude/skills/testflight-release/SKILL.md:84–105` names archive/check/upload operations. Mandatory step 11 and the user's release/version/What's New/What to Test decisions remain at `AGENTS.md:114–116`. |
| Delete rules inside the SwiftUI/SwiftData bullet | Moved to `AGENTS.md:49–53`, preserving every listed nullify/cascade relationship, including history survival. |
| Repeated schema/backup and current-screen styling sentences | `AGENTS.md:117–118` retains schema/install checks; `:122–125` retains current-screen styling and real default/AccessibilityL captures. |
| ios-design link and rephrased skill disclaimer | `AGENTS.md:122–125` still says reference only, outdated, and never a reason for a change/finding. Removing its direct link does not remove the rule or the skill. |
| Build/test/install troubleshooting pointer | The table at `AGENTS.md:22–23` and `docs/DEVELOPMENT.md:3–5` direct agents to procedures and archived incidents; startup still requires the active ticket. |
| Scanner-matcher cross-review instruction | Obsolete for the removed on-device matcher; `docs/DECISIONS.md:261` (D88) records removal of that reader/matcher/harness. |
| Project Graft override and generated block | Intentionally removed under the user's explicit new scope. Graft navigation/setup directives are obsolete after uninstall. General startup/spec authority remains at `AGENTS.md:3–12,20`; caller/wiring checks remain at `:82–83`. No non-Graft product or workflow rule depended on the block. |

Also checked unchanged obligations explicitly: README updates/privacy (`AGENTS.md:26–28`), Swift 5/domain/CloudKit
and entered-weight/history conventions (`:45–60`), one reviewer session (`:90–91`), ff-only merge/push/remote-tip
confirmation and no PR requirement (`:98–100`), reviewer reruns (`:107–110`), SwiftUI/SwiftData project overrides
and separate modernization findings (`:126–130`). No broken list nesting, code spans or links from reflow found.

## References and removal checks

- Searched live repository files, including hidden skills/config, excluding `work-record/`, `docs/archive/`, Git
  internals and dependencies. Graft references remain only in DEVELOPMENT's removal note and STATE's current
  removal bullets. No live use of the deleted Graft headings or anchor remains.
- References to Agent tooling, Checkout layout, Task-specific guides, delete rules, What the reviewer reruns,
  self-check, Start and resume, and Workflow and verification still reach the expected rules. In particular,
  `WorkoutTracker/Domain/MachineSettings.swift:8` still reaches the machine-owned cascade rule, and
  `docs/DEVELOPMENT.md:477` still reaches the vendored-skill overrides.
- The deleted `opencode.json` contained only the Graft MCP entry. The deleted `.ignore` contained only Graft search
  overrides. The `.gitignore` diff removes only the Graft comment and exclusion. No other live dependency on these
  deleted files was found. No app, server, build or test code changed.
- Parsed current and backed-up `~/.codex/config.toml` with `tomllib`: removing only `mcp_servers.graft` from the
  backup produces exactly the current parsed object; every unrelated value is unchanged.
- Parsed current and backed-up `~/.codex/hooks.json`: filtering only Graft entries from the backup produces exactly
  the current object, including preserved ordering and non-Graft metadata. Exactly four entries were removed:
  SessionStart, UserPromptSubmit, PostToolUse and Stop. Eleven entries remain; Orca and impeccable are preserved.
- Backup contains `config.toml`, `hooks.json`, and `hooks-graft/graft-hooks.cjs`. Verified absence of
  `~/.codex/hooks/graft/`, `~/graft`, `~/.local/bin/graft`, and
  `~/.local/lib/node_modules/@nanonets/graft`.
- Checked all six checkout paths returned by `git worktree list --porcelain`: home, agents-md-trim,
  release-cross-check, simple-unknown-machine, public-beta and release-build. None has a `graft/` directory.
- `which graft` returned `graft not found`, exit 1 (expected).

**Existing-session caveat:** this session still advertises six Graft MCP tools. Read-only process inventory also
shows six pre-existing `node /Users/ericlee06/.local/bin/graft mcp` processes (PIDs 14670, 23320, 56064, 75232, 98596,
91339). Their existence does not mean the executable or configuration remains on disk. The brief explicitly allows
this residual session state. No process was stopped or restarted, and no Graft command/tool was invoked in this
restarted round. Removal from fresh-session runtime has not been exercised.

## Verification

| Check | Actual result |
|---|---|
| Branch, HEAD and initial working tree | Requested branch and `424cf2e0`; clean |
| `git diff --check 1eb22caa..HEAD` | Exit 0 |
| `scripts/check-secrets.sh --all` | Exit 0, clean |
| Python relative Markdown-link and heading-fragment check, AGENTS + DEVELOPMENT | Exit 0; 28 links, including 3 fragments, zero errors |
| Live-reference searches and old/new rule comparison | Completed; surviving pointers retain their meaning |
| TOML/JSON parse, backup equivalence and filesystem absence checks | Exit 0; expected removals only |
| `which graft` | Exit 1, expected absence |
| Read-only process inventory | Exit 0; residual MCP processes recorded above |

No build, simulator preparation, unit/UI tests or xcresult inspection: docs/config-only scope explicitly requires
consistency/link checks, not app verification. No commits, pushes, installation or configuration edits were made;
the only authored file is this report.

Verified: final diff, rule preservation, links, secret scan, config equivalence, removed executable/package/hooks/caches.
Not verified: a newly started Codex session; termination of already-running MCP processes (explicitly outside scope).
Known flaky: none observed in these checks.

Verdict: clear
