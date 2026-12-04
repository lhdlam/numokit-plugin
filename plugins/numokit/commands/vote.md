---
name: "numokit:vote"
description: Open a vote on the project's unresolved issues — three subagents each judge every issue from a different source and vote. Unanimous 3/3 on the same answer settles it with all three citations; anything less is raised, split into "ask internally" and "ask the customer". A business decision, a destructive change or a suspected bug is always raised, even at 3/3. Read-only.
category: Development
tags: [numokit, vote, open-questions, consensus, peer-review]
---

Invoke the `vote-issues` skill using the Skill tool, passing the source the user named. With no
argument it gathers from `open-questions.md`, the still-open questions in `plan-*.md`, the undecided
rows of `spec-drift.md` and the unclear items in `pr-feedback-*.md`.

Unresolved issues sit for weeks because each one costs somebody a trip through the docs and the code.
This runs that trip three times in parallel, from three different starting points, and votes.

**Three different sources, or the vote means nothing.** Three agents with the same prompt and the same
material fail the same way, and "3/3 agree" then proves only that one mistake was copied three times.
So the voters are split by source and forbidden from each other's ground:

| Voter | Source | Its question | Forbidden |
|---|---|---|---|
| `issue-voter-spec` | requirement docs, approved plans, customer material | *has anyone specified this?* | **must not open source files** |
| `issue-voter-code` | source, tests, `git log`, past PRs, migrations | *what does it do today — and was this settled before?* | **must not open the spec** |
| `plan-reviewer` | plan, scope, spec drift, `open-questions.md` | *was this already settled in the plan's context?* | — |

Each voter's blindness to the others' material is exactly what makes its vote worth counting. Briefs
carry the issue and that voter's own sources — no guesses, no other votes, no conclusion of the
caller's. They run in parallel and none sees another's ballot.

**Consensus means the same answer, not three agents each saying "found it".** Three different answers
is a disagreement, however confident each one is. Anything under 3/3 is raised — no rounding up from
two.

Raised issues are split, because the two kinds go to different people:

- **Ask internally** — the voters found material but it conflicts: contradictory docs, inconsistent
  code, a suspected bug. There is enough in-house to adjudicate.
- **Ask the customer** — nothing specifies it, or it is a business decision. Nobody in-house has the
  standing to decide, and the skill drafts the question ready to send.

**Consensus never replaces a human decision.** Three things are raised even at 3/3: a **business
decision** (pricing, calculation rules, business flow, terms), anything touching **data, auth or
permissions**, and a **current behaviour that looks like a bug** — three agents agreeing that the code
does X does not make X correct. Without that stop, the command would become a way for agents to settle
things on the customer's behalf and call it consensus, which is the thing numokit exists to prevent.

Output is `vote-<slug>.md` (`> Review: PENDING`) with the consensus group carrying all three citations,
the two raise groups, and the always-raise group. It edits no code and no documents, and it reports the
3/3 group as **lower risk, not a guarantee** — three agents can still all miss a document nobody
indexed. On a platform without subagents it stops rather than playing all three roles itself.
