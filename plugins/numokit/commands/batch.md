---
name: "numokit:batch"
description: Run up to three dev tasks through the whole numokit pipeline in one go — plan each, audit each plan with an independent reviewer, vote on what is still open, stop at a human gate, then implement the approved tasks in parallel, each in its own git worktree on its own branch, each peer-reviewed and each verified with build/lint/type-check plus the tests of the area it touched. Hands back one real branch and one PR description per task. Never merges, never pushes, never opens a PR, never runs the full suite.
category: Development
tags: [numokit, batch, parallel, worktree, peer-review, human-gate]
---

Invoke the `batch-tasks` skill using the Skill tool, passing the task list the user gave.

Running several tasks one at a time means paying for the same context over and over. This runs them as
one pipeline: plan all of them, audit each plan, settle what can be settled, then build in parallel.

**It runs in two passes, and the split is the whole point.** Pass one plans and reads — no code is
touched. It stops at a human gate. Pass two implements. Rule #1 of numokit is a human gate before any
code edit; a command that fans out N self-coding agents would erase that rule, so the gate is not
removed, it is **moved to one place**: after planning and voting, before any task starts editing.

Pass two is **blocked by `pre-tool-gate.sh`** while any `plan-*.md` still lacks
`> Review: APPROVED` — enforced at the hook, not promised in prose. To drop a task from the batch,
delete its plan; a plan left PENDING blocks the whole batch.

**Each task gets its own `git worktree`.** Several agents cannot share one checkout — they overwrite
each other's files, and one agent's `git stash` loses another's work. The skill runs
`git worktree add -b` itself rather than using automatic worktree isolation, because the branch name
has to be predictable enough to check out, and it is announced at the gate. Sharing one `.git` means
the branch **already exists in the main repo**, so there is nothing to push.

**Tasks that touch the same file or symbol are not run in parallel.** Task B changing a function whose
signature task A just changed produces two branches that are both green in isolation and broken once
merged — the worst kind of failure, because nothing catches it until late. Overlapping tasks are
**stacked**: the later branch is based on the earlier one, not on `main`, and every stacked PR
description opens with the merge-order warning. GitHub only retargets a stacked branch when its base
is **deleted** — a trap numokit itself fell into once.

**Verification is split deliberately.** Agents run build, lint, type-check and the tests of the area
they touched; the **full suite stays with the developer**. A branch that cannot even build should
never reach a human, but a report claiming "tests pass" off a partial run is worse than no report.
Every PR description states what was run and what was **not**.

Default limit is **three tasks** (~18 agents). More than that stops and asks rather than quietly
fanning out.

Output per task: a real branch in the main repo, checked out in one command, plus
`pr-<slug>.md` (`> Review: PENDING`) carrying requirements-versus-implementation, peer-review result,
what was verified, what was not, what was left unfixed and what was out of scope. It never merges,
never pushes, never opens a PR and never runs the full suite.
