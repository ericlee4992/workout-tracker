# 07 — Trim AGENTS.md (option B) and remove Graft

Status: **done** — Codex clear (round 1); merged into `main` 2026-12-04. Claude implemented; Codex reviewed (T6).
Type: task (docs only)
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/agents-md-trim` (Paseo workspace `wks_87f0e0c962efc164`), branch
`ericlee4992/agents-md-trim` off `origin/main` `1eb22caa`.

## The user's request (2026-12-04, their words)

> can we also do a agents.md doc audit? I feel like it's a little long right now. I think 150-200 lines is good. Can
> you see if there are any unnecessary things we can take out? Also what's the long section about graft? Also consult
> Fable

Then, after the audit: "lets do B." (option B: replace the Graft sections with a pointer, plus the safe trims), and
"is graft currently only isntaelld for Codex?", "is graft even working properly?", "would you say graft is worth using
though? is it helpful?" — and, after the answer below: **"ok. lets just compeltely get rid of graft"**.

## Audit

Claude's pass and an independent Fable 5.2 read (Paseo agent `50a811fa-7062-4103-ba25-5de5fb9575ad`, read-only; its
full answer is in the agent's log) agreed:
- AGENTS.md was 204 lines (15.9 KB); 49 were Graft — the 40-line block `graft init` generated on 2026-09-17 (generic,
  with claims wrong here: "kept in sync through git", "the top node IS the answer", "never re-read whole files", a
  monorepo bullet) and the project's 9-line paragraph overruling it.
- Must stay (other files or Codex depend on them by name): Start and resume; the self-check list; "What the reviewer
  reruns"; "Agent tooling"; one Codex session; Checkout layout; the delete rules (inside AGENTS.md:
  `MachineSettings.swift` cites "AGENTS.md's delete rules"); Task-specific guides; the README privacy rule; the
  "user's decisions" release sentence; ff-only merge, no PR; stored-weight, CloudKit, schema/backup rules.
- Option A (Graft only) → ~158; **B (A + safe trims) → ~150, chosen**; C (everything) → ~130.

## What changed (option B)

- **Graft (superseded — see "Graft removed" below):** both sections (49 lines) → one 5-line bullet under Task-specific guides: the four commands, "only after
  `graft build` in this checkout", "navigation candidates; source, callers, tests and `rg` establish facts", a link.
  DEVELOPMENT → *Graft code navigation* rewritten with what was checked (below) and **"do not rerun `graft init`"**
  (it would re-append the block and write ~25 files, `.claude/settings.json` among them).
- **Cut (duplicates or stale):** T6's date and "Give the reviewer…" (in DECISIONS T6 and `review-round`); Agent
  tooling's dates and the Orca switch-back sentence (in tools-paseo / tools-orca); the Checkout layout's last sentence
  (mechanics in tools-paseo); the second description of a checkpoint and "detailed progress in the ticket" (the table
  says it); CI's image/Xcode/duration (DEVELOPMENT → CI); the script half of the TestFlight bullet (in the skill);
  "Fonts, spacing and colour…" and "Schema changes follow…" inside the SwiftUI bullet (repeated nearby); the
  "Build/test/install failure" bullet (the table points at DEVELOPMENT; its "scanner matcher" half is stale since
  D88 removed the matcher).
- **Moved within AGENTS.md:** the delete rules to their own bullet under Code and data conventions; "check internal
  functions and doc comments against their callers; gated settings reachable; mirrored messages sent" into the
  self-check list as *wiring* (same words); `xcodebuild build` stays green → the Test scope bullet; the simulator
  screen-control line → Task-specific guides; the two test-scope bullets merged (the "overrides older tickets, specs
  or generic skills" sentence kept).
- **Kept on purpose:** the TestFlight step-11 clause (added by agent-skills 06 today); "Use one session per coherent
  task"; "a device install alone needs no full UI run" (not stated elsewhere).
- Reflowed to ~118 columns (the old text wrapped at ~95).

Result: **204 → 141 lines** (136 after the Graft removal below, which supersedes the Graft pointer) (no rule removed that is not stated elsewhere; see the list above).

## Is Graft working? (checked 2026-12-04, Graft 0.18.0; 0.30.1 available)

- Installed once for the user (`~/.local/bin/graft`), so any agent can run it. **Wired only for Codex:** an MCP
  server in `~/.codex/config.toml` and Graft's hooks in `~/.codex/hooks.json`. Claude: no MCP, hook or skill.
- **Works where an index was built:** in `release-cross-check` (built during agent-skills 06's review) `graft check`
  is OK and `graft ask "where is the stored weight normalizedKg computed" --source` returned `StoredWeight` in
  `Domain/WeightMath.swift` in 0.6 s.
- **Stale in the home checkout:** `graft check` exits 1 (135 changed symbols).
- **Misleading without an index:** in a new worktree (this one) `graft check` and `graft ask` print "no graft/ here —
  answering from /Users/ericlee06/graft", exit 0, and `ask "StoredWeight"` returns `(empty)` — an error read as
  absence. Each Paseo worktree starts without an index.
- **Deep layer never built:** 8,029 of 8,029 nodes "pending" — the "nodes that explain each system" do not exist.
- **Use:** no ticket or review outside the setup mentions running it; its own counters show 0 graph reads in 31
  sessions (they also show 0 source reads, so they are not reliable).

## Evidence

```
Verified: AGENTS.md 141 lines (was 204); every relative link in AGENTS.md and DEVELOPMENT.md resolves; names other
  files cite are unchanged (rg over the repo, work-record history excluded): "Agent tooling", "Checkout layout",
  "Task-specific guides", "delete rules", "What the reviewer reruns", self-check, Start and resume
Verified: graft behaviour above — commands and outputs in this ticket
Not verified: a fresh Claude or Codex session reading the new AGENTS.md (docs only; no build or tests are affected)
```

## Graft removed (the user's decision, 2026-12-04)

Why (told to the user): on the same question `rg` found the same 14 call sites in 0.05 s that `graft callers` did in
0.5 s; the static map misses SwiftUI/SwiftData wiring, where this project's defects live; every checkout needed its own
build; without one it answered from `~/graft`, exit 0, empty; its output asked the model to report "tokens saved"; its
hooks added text to every Codex prompt; nothing since the setup used it. No other project's instructions use it
(`~/illustrator-mcp`, `~/todo-app` were only listed in Graft's own `~/graft/workspace.json`).

Removed **outside the repository** (done, not on the branch):
- `npm uninstall -g @nanonets/graft` (0.18.0, 44 packages) — `which graft` → not found.
- `~/.codex/config.toml`: the `[mcp_servers.graft]` block; still parses (`tomllib`).
- `~/.codex/hooks.json`: Graft's 4 hooks (SessionStart, UserPromptSubmit, PostToolUse edit, Stop) — 15 → 11 hook
  entries; the Orca and impeccable hooks unchanged; valid JSON. `~/.codex/hooks/graft/` deleted.
- Backup of both files and the hook script: `~/.codex/backup-before-graft-removal-2026-12-04/`.
- `~/graft` (Graft's workspace cache) and the `graft/` index in the home checkout (45 MB), `release-build` had none,
  `public-beta`, and the three Paseo worktrees.

Removed **in the repository** (this branch): AGENTS.md's Graft pointer (the trim had already replaced the 49 lines);
`opencode.json` (its only entry was Graft's MCP server); `.ignore` (only Graft lines); the `.gitignore` Graft lines;
STATE's old "Graft index" note; DEVELOPMENT's Graft section → a short "Graft (removed 2026-12-04)" note saying what was
removed and why. Older tickets and STATE history keep their mentions (records of that period).

AGENTS.md: **136 lines**.

Codex round 1 had started on the pointer version (`bb7cca8f`) and was stopped at the scope change (no report); round 1
restarts on the branch with the removal.

## Codex review

Reviewer: Codex `8f45f6b8-a3a1-49ad-8197-3f5aab5cbb01` (Paseo, codex/gpt-6-astra, full access, high; workspace
`wks_87f0e0c962efc164`). Brief [07](../reviews/codex-review-07-prompt.md) (restarted for the removal scope).

### Codex round 1 — clear — [report](../reviews/codex-review-07.md)

No findings. It compared old and new AGENTS.md rule by rule (each cut stated elsewhere, with file:line, or stale);
checked every name other files point at; links and fragments in AGENTS.md and DEVELOPMENT.md (28, 0 errors);
`git diff --check` and the secret scan (exit 0); and that the Codex config and hooks equal the backup minus Graft's
entries only (TOML/JSON parsed, 15 → 11 hooks), with the program, package, hook script, `~/graft` and every
worktree's `graft/` gone. It noted six `graft mcp` processes left from Codex sessions opened before the removal →
stopped (`pkill -f "bin/graft mcp"`; `pgrep` → 0). Not verified: a newly started Codex session (expected: no Graft).
