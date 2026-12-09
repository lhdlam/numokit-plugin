#!/usr/bin/env bash
# Drive the conditional plan gate for real: code-touching skills must be blocked
# only while a plan is PENDING, and read-only skills must never be blocked.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$HERE/.."
HOOK="$ROOT/hooks/pre-tool-gate.sh"
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }

command -v jq >/dev/null 2>&1 || { echo "  skip: jq missing — gate is fail-open without it"; echo "PASS=0 FAIL=0"; exit 0; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/docs/numokit"

gate() {
    ( cd "$TMP" && printf '{"tool_name":"Skill","tool_input":{"skill":"numokit:%s"}}' "$1" \
        | bash "$HOOK" >/dev/null 2>&1; echo $? )
}

# No plan → everything allowed. For batch-tasks this is what lets its FIRST pass
# (plan + review + vote, no code touched) run at all.
for s in fixbug refactor cleanup address-feedback batch-tasks; do
    [[ "$(gate "$s")" == "0" ]] && ok "no plan: $s allowed" || bad "no plan must not block $s"
done

# Pending plan → code-touching skills blocked. For batch-tasks this is the real
# enforcement of its mid-pipeline gate: the fan-out pass cannot start while any
# plan it just wrote is still PENDING.
printf '# Plan: x\n> Review: PENDING\n' > "$TMP/docs/numokit/plan-x.md"
for s in fixbug refactor cleanup address-feedback batch-tasks; do
    [[ "$(gate "$s")" == "1" ]] && ok "pending plan: $s blocked" || bad "pending plan must block $s"
done

# Read-only skills are never gated, even with a pending plan
for s in plan-change impact spec-sync review-requirements review-pr vote-issues; do
    [[ "$(gate "$s")" == "0" ]] && ok "pending plan: read-only $s still allowed" \
                                || bad "read-only $s must never be blocked"
done

# Approved → allowed again
printf '# Plan: x\n> Review: APPROVED\n' > "$TMP/docs/numokit/plan-x.md"
[[ "$(gate fixbug)" == "0" ]] && ok "approved plan: fixbug allowed" || bad "approved plan must allow fixbug"
[[ "$(gate batch-tasks)" == "0" ]] && ok "approved plan: batch-tasks fan-out allowed" \
                                   || bad "approved plan must allow the batch fan-out pass"

# Any one pending among several blocks. This is exactly why dropping a task from a
# batch means DELETING its plan: leaving it PENDING holds up the whole batch.
printf '# Plan: y\n> Review: PENDING\n' > "$TMP/docs/numokit/plan-y.md"
[[ "$(gate fixbug)" == "1" ]] && ok "one of several plans pending: fixbug blocked" \
                              || bad "must block when any plan is pending"
[[ "$(gate batch-tasks)" == "1" ]] && ok "one plan pending blocks the whole batch" \
                                   || bad "one pending plan must block batch-tasks"

# Deleting the stale plan unblocks
rm "$TMP/docs/numokit/plan-y.md"
[[ "$(gate fixbug)" == "0" ]] && ok "deleting a stale plan unblocks fixbug" \
                              || bad "deleting a stale plan must unblock"
[[ "$(gate batch-tasks)" == "0" ]] && ok "deleting a dropped task's plan unblocks the batch" \
                                   || bad "deleting a plan must unblock batch-tasks"

# Unknown skill and non-Skill tools are never touched
[[ "$(gate something-else)" == "0" ]] && ok "unknown skill is not gated" || bad "unknown skill must not be gated"
printf '{"tool_name":"Bash","tool_input":{}}' | bash "$HOOK" >/dev/null 2>&1 \
    && ok "non-Skill tool calls pass through" || bad "non-Skill tool calls must pass through"

echo "---"; echo "PASS=$PASS FAIL=$FAIL"
[[ "$FAIL" -eq 0 ]]
