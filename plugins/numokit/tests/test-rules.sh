#!/usr/bin/env bash
# Verify the non-negotiables actually appear where they must: the human gate before
# any code edit, the clean-code standard, and the per-skill safety rules.
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$HERE/.."
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); echo "  ok: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }
chk() { grep -q -- "$2" "$ROOT/$1" 2>/dev/null && ok "$3" || bad "$3 ($1)"; }
# Wrap-insensitive variant: the docs wrap at ~100 columns, so a sentence-length
# assertion would otherwise break whenever a line happens to fold.
chkw() { tr -s '[:space:]' ' ' < "$ROOT/$1" 2>/dev/null | grep -q -- "$2" && ok "$3" || bad "$3 ($1)"; }
has_file() { [[ -f "$ROOT/$1" ]] && ok "$2" || bad "missing $1"; }

ENTRY="skills/using-numokit/SKILL.md"

# The 6 core principles
chk "$ENTRY" "Human gate trước khi sửa code" "entry: human gate before editing code"
chk "$ENTRY" "KHÔNG bịa"                     "entry: no fabrication"
chk "$ENTRY" "nguyên nhân gốc"               "entry: fix root cause"
chk "$ENTRY" "Evidence trước khi tuyên bố"   "entry: evidence before claiming"
chk "$ENTRY" "open-questions.md"             "entry: spec faults route to open-questions"

# The clean-code standard (inherited from the handover rules)
chk "$ENTRY" "KHÔNG viết comment trong code"    "entry: no comments in code"
chk "$ENTRY" "KHÔNG tự đặt mã định danh"        "entry: no invented identifier codes"
chk "$ENTRY" "NGHIÊM CẤM comment tiếng Việt"    "entry: no Vietnamese comments"
chk "$ENTRY" "noqa"                             "entry: no lint suppressions"
chk "$ENTRY" "quyết định của khách"             "entry: no customer-decision notes"
chk "$ENTRY" "cleanup-on-sight"                 "entry: cleanup on sight"
chk "README.md" "NGHIÊM CẤM comment tiếng Việt" "README states the clean-code standard"

# Every code-touching skill must stop at a gate and refuse green-washing
for s in fixbug refactor cleanup; do
    chk "skills/$s/SKILL.md" "GATE" "$s stops at a human gate"
done
chk "skills/fixbug/SKILL.md"   "đỏ trước fix, xanh sau fix" "fixbug regression test is red-then-green"
chk "skills/fixbug/SKILL.md"   "KHÔNG làm xanh giả"         "fixbug forbids green-washing"
chk "skills/refactor/SKILL.md" "characterisation test"      "refactor requires a characterisation test"
chk "skills/refactor/SKILL.md" "KHÔNG đổi hành vi"          "refactor must not change behaviour"
chk "skills/refactor/SKILL.md" "hoàn tác"                   "refactor reverts a red step"
chk "skills/cleanup/SKILL.md"  "Báo cáo trước, xoá sau"     "cleanup reports before deleting"
chk "skills/cleanup/SKILL.md"  "SỬA nguyên nhân"            "cleanup pairs suppression removal with a fix"

# Knowledge graph (codebase-memory MCP): graph-first for locating code, with a mandatory
# fallback to grep. The graph must stay an accelerator — never a dependency.
chk "$ENTRY" "graph trước, grep sau"   "entry states the graph-first order"
chk "$ENTRY" "search_graph"            "entry names the symbol-lookup tool"
chk "$ENTRY" "trace_path"              "entry names the caller-walk tool"
chk "$ENTRY" "get_code_snippet"        "entry names the source-read tool"
chk "$ENTRY" "get_architecture"        "entry names the overview tool"
chk "$ENTRY" "check_index_coverage"    "entry requires coverage checks before citing"
chk "$ENTRY" "KHÔNG phải phụ thuộc"    "entry states the graph is not a dependency"
chk "$ENTRY" "ghi cứng một tiền tố"    "entry refuses to hardcode the MCP namespace"
chk "$ENTRY" "xác minh từ source thật" "entry requires citations verified against real source"
chk "$ENTRY" "ranh giới động"          "entry lists dynamic boundaries as a grep fallback"
chk "$ENTRY" "chuỗi literal"           "entry lists literal strings as a grep fallback"
chk "$ENTRY" "cần xác minh"            "entry keeps the unverified marker on fallbacks"
chk "$ENTRY" "\[graph\]"               "entry records graph provenance"
chk "$ENTRY" "\[grep\]"                "entry records grep provenance"

# Every skill with a code-locating step must be graph-aware AND keep its grep fallback
for s in impact plan-change fixbug refactor review-requirements spec-sync review-pr address-feedback; do
    grep -qE "search_graph|trace_path|get_code_snippet|get_architecture" "$ROOT/skills/$s/SKILL.md" \
        && ok "$s uses the graph to locate code" || bad "$s must use the graph"
    grep -qi "grep" "$ROOT/skills/$s/SKILL.md" \
        && ok "$s keeps a grep fallback" || bad "$s must keep a grep fallback"
    grep -q "#13" "$ROOT/skills/$s/SKILL.md" \
        && ok "$s points at the graph rule" || bad "$s must reference rule #13"
done

# The blast-radius walk is where the graph replaces a layer-by-layer grep
chk "skills/impact/SKILL.md"   "trace_path"                "impact walks callers through the graph"
chk "skills/impact/SKILL.md"   "KHÔNG thấy ranh giới động" "impact distrusts an empty graph result"
chk "skills/refactor/SKILL.md" "trace_path"                "refactor finds covering tests via the graph"
chk "skills/refactor/SKILL.md" "phải grep lại trước khi tin" "refactor verifies a claimed coverage gap"
chk "skills/spec-sync/SKILL.md" "tính năng ma"             "spec-sync greps for ghost features"
chk "skills/fixbug/SKILL.md"   "không phải nội dung chuỗi"  "fixbug greps for error strings"

# cleanup is a deliberate exception: everything it hunts is a literal string
chk "skills/cleanup/SKILL.md" "KHÔNG dùng knowledge graph" "cleanup deliberately stays on grep"
chk "skills/cleanup/SKILL.md" "ngoại lệ có chủ đích"       "cleanup marks that as deliberate"

# Customer-facing comments must not carry internal tool provenance
for s in review-pr address-feedback; do
    grep -q "KHÔNG đưa hậu tố" "$ROOT/skills/$s/SKILL.md" \
        && ok "$s keeps provenance out of the customer comment" \
        || bad "$s must keep [graph]/[grep] out of the customer comment"
done

# Commands must disclose the same contract
for c in plan impact spec-sync review review-pr fixbug refactor feedback; do
    grep -q "codebase-memory" "$ROOT/commands/$c.md" \
        && ok "/numokit:$c documents the graph" || bad "/numokit:$c must document the graph"
    chkw "commands/$c.md" "never a dependency" \
        "/numokit:$c states the graph is not a dependency"
done

chk "README.md" "codebase-memory"        "README documents the graph integration"
chk "README.md" "không phải phụ thuộc"   "README states the graph is optional"
chk "README.md" "check_index_coverage"   "README names the coverage check"

# /numokit:vote — three voters on three DIFFERENT sources. Same-source voters would fail
# the same way, so "3/3" would prove one mistake copied three times. The source split and
# the cross-source bans are what make a ballot worth counting.
VS="agents/issue-voter-spec.md"
VC="agents/issue-voter-code.md"
VT="skills/vote-issues/SKILL.md"

for a in "$VS" "$VC"; do
    n="$(basename "$a" .md)"
    has_file "$a" "$n agent exists"
    head -5 "$ROOT/$a" | grep -q "^name: $n" && ok "$n has frontmatter name" || bad "$n frontmatter name"
    grep -q "^tools: " "$ROOT/$a" && ok "$n declares its tools" || bad "$n must declare tools"
    if grep -qE "^tools: .*(Edit|Write|NotebookEdit)" "$ROOT/$a"; then
        bad "$n must not have write tools"
    else
        ok "$n is read-only (no Edit/Write)"
    fi
done

# The cross-source bans: each voter must refuse the other's material
chkw "$VS" "KHÔNG mở file nguồn"        "spec voter refuses to read source files"
chkw "$VS" "KHÔNG suy đáp án từ code"   "spec voter will not infer an answer from code"
chk  "$VS" "business_decision"          "spec voter flags a customer business decision"
chkw "$VS" "mơ hồ KHÔNG phải là đáp án" "spec voter treats ambiguous docs as not found"
chk  "$VS" "searched"                   "spec voter reports where it searched"
chkw "$VC" "KHÔNG mở" "code voter refuses to read the spec"
chkw "$VC" "KHÔNG có nghĩa" "code voter does not treat current behaviour as correct"
chk  "$VC" "current_behaviour"          "code voter separates behaviour from answer"
chk  "$VC" "looks_like_bug"             "code voter flags behaviour that looks like a bug"
chkw "$VC" "Tiền lệ là bằng chứng mạnh hơn" "code voter ranks precedent above behaviour"
chk  "$VC" "#13"                        "code voter follows the graph rule"
chk  "$VC" "ranh giới động"              "code voter keeps the dynamic-boundary fallback"
# The code voter is the only voter with Bash — it must be bounded to reading history
chkw "$VC" "never for commands with side effects" "code voter's shell is read-only"
grep -q "^tools: .*Bash" "$ROOT/$VC" && ok "code voter has Bash for git history" \
    || bad "code voter needs Bash to read history"
grep -q "^tools: .*Bash" "$ROOT/$VS" \
    && bad "spec voter must not have Bash — it has no history to read" \
    || ok "spec voter has no Bash (docs only)"

# The skill: source split, no priming, consensus means one answer, and the always-raise stop
chk  "$VT" "issue-voter-spec"           "vote dispatches the spec voter"
chk  "$VT" "issue-voter-code"           "vote dispatches the code voter"
chk  "$VT" "plan-reviewer"              "vote reuses the plan reviewer as third voter"
chkw "$VT" "NGUỒN KHÁC NHAU, nếu không phiếu vô nghĩa" "vote states why same-source voters are worthless"
chkw "$VT" "sai giống nhau"             "vote names correlated failure as the risk"
chkw "$VT" "KHÔNG mồi"                  "vote keeps guesses out of the briefs"
chkw "$VT" "không ai thấy phiếu ai"     "vote runs the voters blind to each other"
chkw "$VT" "CÙNG MỘT ĐÁP ÁN"            "vote requires one shared answer for consensus"
chkw "$VT" "Dưới 3 phiếu" "vote refuses to round up from two"
chkw "$VT" "KHÔNG thay được quyền quyết" "vote states consensus cannot replace a human decision"
chk  "$VT" "Luôn raise"                 "vote always raises the protected categories"
chkw "$VT" "không hoàn tác được"         "vote always raises destructive changes"
chkw "$VT" "KHÔNG tự phân xử"            "vote does not adjudicate a voter disagreement"
chkw "$VT" "tự đóng ba vai"              "vote refuses to fake a ballot by itself"
chkw "$VT" "rủi ro thấp hơn"             "vote does not report consensus as a guarantee"

# Raised issues split by who can actually decide
chkw "$VT" "hỏi review nội bộ\|Hỏi review nội bộ" "vote routes conflicts to internal review"
chkw "$VT" "Hỏi khách hàng"             "vote routes unspecified issues to the customer"
chkw "$VT" "xếp \*\*hỏi khách\*\*"      "vote defaults an unclear route to asking the customer"

chk "commands/vote.md" "vote-issues"              "vote command names its skill"
chkw "commands/vote.md" "different sources"       "vote command states the source split"
chkw "commands/vote.md" "never replaces a human decision" "vote command states the always-raise stop"
chk "README.md" "numokit:vote"                    "README documents the vote command"
chkw "README.md" "sai giống nhau"                 "README explains correlated failure"
chk "$ENTRY" "issue-voter-spec"                   "entry lists the voters"

# plan-reviewer: adversarial audit of the finished plan. Unlike requirement-reviewer it MUST
# see what it reviews, so the defence is different — verify every source itself, and measure
# impact before looking at the plan's own table.
PA="agents/plan-reviewer.md"
has_file "$PA" "plan-reviewer agent exists"
head -5 "$ROOT/$PA" | grep -q "^name: plan-reviewer" \
    && ok "plan-reviewer has frontmatter name" || bad "plan-reviewer frontmatter name"
grep -q "^tools: " "$ROOT/$PA" && ok "plan-reviewer declares its tools" \
    || bad "plan-reviewer must declare tools"
if grep -qE "^tools: .*(Edit|Write|NotebookEdit)" "$ROOT/$PA"; then
    bad "plan-reviewer must not have write tools"
else
    ok "plan-reviewer is read-only (no Edit/Write)"
fi
chkw "$PA" "KHÔNG kết luận một khẳng định nào trong plan là đúng trước khi tự đọc nguồn" \
    "plan-reviewer verifies every claim against source first"
chk  "$PA" "Trích dẫn bịa"          "plan-reviewer treats a fabricated citation as the worst fault"
chkw "$PA" "Tự đo ảnh hưởng, rồi mới so" "plan-reviewer measures impact before reading the plan's table"
chk  "$PA" "KHÔNG viết lại plan"    "plan-reviewer never rewrites the plan"
chk  "$PA" "Đã có đáp án"           "plan-reviewer finds questions already answered in the sources"
chk  "$PA" "Cần người trả lời"      "plan-reviewer keeps questions that genuinely need a human"
chk  "$PA" "Thiếu câu hỏi"          "plan-reviewer flags ambiguities the plan failed to ask about"
chkw "$PA" "lãng phí thời gian của người duyệt" "plan-reviewer states why a needless question costs"
chk  "$PA" "NGOÀI phạm vi"          "plan-reviewer checks the out-of-scope list"
chk  "$PA" "#13"                    "plan-reviewer follows the graph rule"
chk  "$PA" "ranh giới động"          "plan-reviewer keeps the dynamic-boundary fallback"

PL="skills/plan-change/SKILL.md"
chk  "$PL" "plan-reviewer"          "plan dispatches the plan reviewer"
chk  "$PL" "numokit:plan-reviewer"  "plan uses the namespaced agent name"
chk  "$PL" "Peer review bắt buộc"   "plan runs peer review by default"
chkw "$PL" "bị bản plan thuyết phục" "plan names the risk specific to reviewing a document"
chkw "$PL" "tự mở từng nguồn"        "plan requires the reviewer to open sources itself"
chk  "$PL" "Trích dẫn bịa"          "plan handles a fabricated citation"
chk  "$PL" "KHÔNG tự phân xử"       "plan does not adjudicate a severity disagreement"
chkw "$PL" "KHÔNG chứng minh plan đúng" "plan does not treat a clean review as proof"
chk  "$PL" "tự đóng cả hai vai"     "plan refuses to fake peer review by itself"
chk  "$PL" "KHÔNG chạy"             "plan discloses a run without peer review"

# Questions must each carry a status, and an answered one must not be put to the human
chkw "$PL" "KHÔNG được hỏi người"   "plan does not ask what the sources already answer"
chk  "$PL" "Đã có đáp án"           "plan marks questions answered from the sources"
chk  "$PL" "Cần người trả lời"      "plan marks questions that need a human"
chk  "$PL" "Hỏi lại cho rõ"         "plan marks malformed questions"
chkw "$PL" "không nên được đánh" "plan blocks APPROVED while a step waits on a question"
chk  "commands/plan.md" "plan-reviewer" "plan command names the reviewer agent"
chk  "commands/plan.md" "already answered in the sources" "plan command states the question triage"

# Peer review: an independent second scoring, launched before any verdict exists so the
# brief cannot carry a conclusion, with disagreements escalated instead of reconciled.
AG="agents/requirement-reviewer.md"
has_file "$AG" "requirement-reviewer agent exists"
head -5 "$ROOT/$AG" | grep -q "^name: requirement-reviewer" \
    && ok "requirement-reviewer has frontmatter name" || bad "requirement-reviewer frontmatter name"
grep -q "^tools: " "$ROOT/$AG" && ok "requirement-reviewer declares its tools" \
    || bad "requirement-reviewer must declare tools"
# The peer must stay read-only: granting Edit/Write would let a reviewer rewrite what it reviews.
if grep -qE "^tools: .*(Edit|Write|NotebookEdit)" "$ROOT/$AG"; then
    bad "requirement-reviewer must not have write tools"
else
    ok "requirement-reviewer is read-only (no Edit/Write)"
fi
chk "$AG" "Chấm độc lập"            "peer scores independently"
chk "$AG" "Brief bị nhiễm"          "peer ignores a contaminated brief"
chk "$AG" "brief_contaminated"      "peer reports a contaminated brief"
chk "$AG" "KHÔNG bịa yêu cầu từ code" "peer refuses to infer requirements from the code"
chk "$AG" "Đạt là verdict khó nhất" "peer treats Đạt as the hardest verdict"
chk "$AG" "Không kiểm được"         "peer has an unverifiable verdict"

REV="skills/review-requirements/SKILL.md"
chk "$REV" "requirement-reviewer"   "review launches the peer reviewer"
chk "$REV" "Peer review bắt buộc"   "review runs peer review by default"
chk "$REV" "trước khi tự chấm"      "peer is launched before the first verdict exists"
chk "$REV" "KHÔNG đưa vào brief"    "review keeps verdicts out of the brief"
chk "$REV" "KHÔNG tự phân xử"       "review does not adjudicate a disagreement"
chk "$REV" "thận trọng hơn"         "review takes the conservative verdict on dispute"
chk "$REV" "Trùng verdict không chứng minh là đúng" "review does not treat agreement as proof"
chk "$REV" "CÓ CHỦ ĐÍCH"            "review states the duplicated work is deliberate"
chk "$REV" "no-peer"                "review documents how to skip peer review"
chk "$REV" "KHÔNG chạy"             "review discloses a run without peer review"
# The agent name must carry the plugin namespace or the dispatch silently fails to resolve
chk "$REV" "numokit:requirement-reviewer" "review dispatches the namespaced agent name"
chk "$REV" "không có Agent tool"    "review handles a platform without subagents"
chk "$REV" "cùng một lớp ý định"    "review refuses to fake peer review by itself"
chk "commands/review.md" "requirement-reviewer" "review command names the peer agent"
chk "commands/review.md" "more conservative"    "review command states the dispute rule"

# review must never bend the requirement to fit the code
chk "skills/review-requirements/SKILL.md" "KHÔNG nới yêu cầu cho khớp code" "review never softens a requirement"
chk "skills/review-requirements/SKILL.md" "bằng chứng HAI PHÍA" "review cites both requirement and code"
chk "skills/review-requirements/SKILL.md" "Không kiểm được" "review has an unverifiable verdict"
chk "skills/review-requirements/SKILL.md" "Thừa" "review flags scope creep"
chk "skills/review-requirements/SKILL.md" "KHÔNG bịa yêu cầu" "review refuses to infer requirements from the code"
chk "skills/review-requirements/SKILL.md" "spec-sync" "review documents how it differs from spec-sync"

# review-pr: bilingual, short, evidence-bound, and never posts on its own
chk "skills/review-pr/SKILL.md" "日本語"            "review-pr drafts in Japanese too"
chk "skills/review-pr/SKILL.md" "ENGLISH"           "review-pr drafts in English too"
chk "skills/review-pr/SKILL.md" "KHÔNG dùng \`lang\`" "review-pr comment language overrides lang"
chk "skills/review-pr/SKILL.md" "tối đa 7 mục"      "review-pr caps the number of points"
chk "skills/review-pr/SKILL.md" "KHÔNG tự đăng"     "review-pr never posts without approval"
chk "skills/review-pr/SKILL.md" "Im lặng không phải là đồng ý" "review-pr treats silence as refusal"
chk "skills/review-pr/SKILL.md" "Thay đổi không khai báo" "review-pr flags undisclosed changes"
chk "skills/review-pr/SKILL.md" "hạ thành"          "review-pr demotes unevidenced points to questions"
chk "commands/review-pr.md" "never posts"           "review-pr command states it never posts"
chk "skills/review-pr/SKILL.md" "ĐỐI TƯỢNG ĐỌC LÀ KHÁCH HÀNG" "review-pr writes for the customer"
chk "skills/review-pr/SKILL.md" "ビジネス敬体"        "review-pr uses business keigo"
chk "skills/review-pr/SKILL.md" "クッション言葉"       "review-pr cushions how issues are raised"
chk "skills/review-pr/SKILL.md" "GIỮ NỘI BỘ, KHÔNG gửi khách" "review-pr keeps style nits internal"
chk "skills/review-pr/SKILL.md" "để nội bộ" "review-pr defaults an unclear point to internal"
chk "commands/review-pr.md" "for the customer to read" "review-pr command states the audience"

# address-feedback: judge the feedback, never silently skip, gate before editing
chk "skills/address-feedback/SKILL.md" "không phải MỆNH LỆNH"      "feedback is judged, not executed"
chk "skills/address-feedback/SKILL.md" "im lặng bỏ qua"            "every comment gets a status"
chk "skills/address-feedback/SKILL.md" "HUMAN GATE"                "address-feedback gates before editing"
chk "skills/address-feedback/SKILL.md" "KHÔNG bịa là đã sửa"       "never claims an unverified fix"
chk "skills/address-feedback/SKILL.md" "TUYỆT ĐỐI không tự làm"    "destructive feedback stops for the user"
chk "skills/address-feedback/SKILL.md" "inline"                    "collects inline review comments too"
chk "skills/address-feedback/SKILL.md" "KHÔNG tự đăng"             "address-feedback never posts on its own"
chk "skills/address-feedback/SKILL.md" "現状維持"                   "reply has a kept-as-is status in Japanese"
chk "hooks/pre-tool-gate.sh" "address-feedback"                    "gate hook covers address-feedback"

# publish-vault: one-way, never guesses the customer, quarantines drafts, scans for secrets
chk "skills/publish-vault/SKILL.md" "Một chiều"            "publish is one-way (never reads back)"
chk "skills/publish-vault/SKILL.md" "Không tự publish"     "publish waits for confirmation"
chk "skills/publish-vault/SKILL.md" "KHÔNG đoán khách"     "publish never guesses the customer folder"
chk "skills/publish-vault/SKILL.md" "phân quyền"           "publish explains the permission boundary"
chk "skills/publish-vault/SKILL.md" "_draft/"              "publish quarantines unapproved drafts"
chk "skills/publish-vault/SKILL.md" "Quét rủi ro"          "publish scans for secrets before copying"
chk "skills/publish-vault/SKILL.md" "Không ghi đè thầm"    "publish never overwrites silently"
chk "skills/publish-vault/SKILL.md" "Không xoá gì trên vault" "publish never deletes from the shared store"
chk "skills/publish-vault/SKILL.md" ".obsidian/"           "publish leaves the obsidian config alone"
chk "skills/publish-vault/SKILL.md" "đường dẫn đầy"        "publish uses full-path wikilinks"
chk "skills/publish-vault/SKILL.md" "NUMOKIT_VAULT"        "publish reads the vault path from the env"
chk "commands/publish.md" "publish-vault"                  "publish command names its skill"
chk "commands/publish.md" "One-way"                        "publish command states it is one-way"

# The vault frontmatter date is a deliberate, documented exception to rule #12
chk "$ENTRY" "ngoại lệ duy nhất"                   "entry documents the frontmatter date exception"
chk "skills/publish-vault/SKILL.md" "Ngoại lệ"     "publish marks its date field as an exception"
chk "skills/publish-vault/SKILL.md" "Đừng \"dọn\" frontmatter" "publish warns later runs not to strip it"
chk "skills/cleanup/SKILL.md" "frontmatter"        "cleanup knows not to strip vault frontmatter"

# Read-only skills must say so
for s in plan-change impact spec-sync review-requirements review-pr; do
    grep -qiE "CHỈ ĐỌC|read-only" "$ROOT/skills/$s/SKILL.md" \
        && ok "$s declares itself read-only" || bad "$s must declare read-only"
done
chk "skills/spec-sync/SKILL.md" "KHÔNG tự phân xử" "spec-sync does not adjudicate"
chk "skills/plan-change/SKILL.md" "cần xác minh"   "plan admits insufficient evidence"
chk "skills/impact/SKILL.md"      "cần xác minh"   "impact admits insufficient evidence"

# /numokit:batch — N tasks in parallel. Three things make it safe rather than a way to
# fan out N unsupervised agents: the human gate survives (moved, not removed), each task
# gets its own worktree, and overlapping tasks are never run in parallel.
BT="skills/batch-tasks/SKILL.md"
TI="agents/task-implementer.md"
BC="commands/batch.md"

has_file "$BT" "batch-tasks skill exists"
has_file "$TI" "task-implementer agent exists"
head -5 "$ROOT/$TI" | grep -q "^name: task-implementer" && ok "task-implementer has frontmatter name" \
                                                        || bad "task-implementer frontmatter name"

# task-implementer is the ONLY agent allowed to write. Every other agent reviews, and a
# reviewer that can edit what it reviews is not a reviewer.
grep -qE "^tools: .*Edit" "$ROOT/$TI" && ok "task-implementer can write code" \
                                      || bad "task-implementer needs Edit to implement"
writers=""
for a in "$ROOT"/agents/*.md; do
    n="$(basename "$a" .md)"
    [[ "$n" == "task-implementer" ]] && continue
    grep -qE "^tools: .*(Edit|Write|NotebookEdit)" "$a" && writers+="$n "
done
[[ -z "$writers" ]] && ok "task-implementer is the only agent with write tools" \
                    || bad "these agents must not write: $writers"

# The gate is moved, not removed — and it is enforced at the hook, not just in prose
chkw "$BT" "Fan-out không được xoá human gate" "batch states the gate is moved, not removed"
chkw "$BT" "hai lượt"                          "batch runs in two passes"
chkw "$BT" "pre-tool-gate"                     "batch names the hook that enforces its gate"
grep -q "batch-tasks" "$ROOT/hooks/pre-tool-gate.sh" \
    && ok "pre-tool-gate gates batch-tasks" || bad "pre-tool-gate must gate batch-tasks"
chkw "$BT" "Không có đường tắt"                "batch gate has no bypass flag"

# Worktree isolation: N agents cannot share one checkout
chkw "$BT" "git worktree add -b"               "batch creates an explicit worktree per task"
chkw "$BT" "tên nhánh đoán được"               "batch explains why it names branches itself"
chkw "$TI" "không ra khỏi worktree"            "implementer must stay in its own worktree"
chkw "$BT" "không bao giờ ghi đè nhánh đang có" "batch never clobbers an existing branch"
chkw "$BT" "KHÔNG xoá"                         "batch refuses to remove a dirty worktree"

# Overlapping tasks are stacked, never parallel — and the stacking trap is documented
chkw "$BT" "chuyển sang tuần tự"               "overlapping tasks are run sequentially"
chkw "$BT" "dựng trên nhánh task trước"        "stacked branches are based on the previous task"
chkw "$BT" "KHÔNG dựng trên"                   "stacked PR description warns it is not based on main"
chkw "$BT" "bị xoá"                            "batch documents the GitHub retarget-on-delete trap"
chkw "$BT" "rộng nhất chạy trước"              "batch orders a stacked group by blast radius"

# Verification split: agent checks build/lint/area tests, the human runs the full suite
chkw "$BT" "KHÔNG chạy full suite"             "batch never runs the full suite"
chkw "$TI" "KHÔNG chạy full suite"             "implementer never runs the full suite"
chk  "$TI" "full_suite_run"                    "implementer reports it did not run the full suite"
chkw "$BT" "CHƯA kiểm"                         "PR description states what was NOT verified"
chkw "$TI" "Đỏ thì nói đỏ"                     "implementer reports red honestly"
chkw "$TI" "không sửa expected cho khớp actual" "implementer must not green-wash"

# Scope: the plan is a contract, and one fix round only
chkw "$TI" "CHỈ làm đúng phần plan nói"        "implementer stays inside the approved plan"
chk  "$TI" "out_of_scope"                      "implementer reports what it deliberately left alone"
chkw "$TI" "KHÔNG merge"                       "implementer never merges or pushes"
chkw "$BT" "Fix đúng một vòng"                 "batch fixes exactly one round"
chkw "$BT" "KHÔNG tự phân xử"                  "batch does not adjudicate conflicts itself"
chkw "$BT" "Tối đa 3 task"                     "batch caps the batch at three tasks"

# It hands back branches, not merges or PRs
chkw "$BT" "KHÔNG merge"                       "batch never merges"
chkw "$BT" "gh pr create"                      "batch names the PR command it refuses to run"
chkw "$BC" "never runs the full suite"         "batch command states the full suite stays with the dev"

# Unanswered questions must stay unanswered, not be guessed at
chkw "$TI" "KHÔNG tự đoán"                     "implementer does not guess an unresolved question"
chk  "$TI" "blocked"                           "implementer reports what it could not do"
chkw "$BT" "luôn raise dù 3/3"                 "batch keeps the always-raise rule from vote"

# No invented identifier codes leaked into numokit's own docs
if grep -rqE "TC-[A-Z0-9]{2}|REQ-[0-9]{2}|BUG-[A-Z0-9]{2}|OQ-[0-9]" \
     --include="*.md" "$ROOT" 2>/dev/null; then
    bad "numokit docs contain invented identifier codes"
else
    ok "numokit docs carry no invented identifier codes"
fi

echo "---"; echo "PASS=$PASS FAIL=$FAIL"
[[ "$FAIL" -eq 0 ]]
