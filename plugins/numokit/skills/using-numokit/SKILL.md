---
name: using-numokit
description: Use when starting any conversation in a development project, OR when the user types a `/numokit:<name>` slash-command pattern (e.g. `/numokit:plan`, `/numokit:fixbug`, `/numokit:refactor`) — establishes the human gate before any code edit, the clean-code standard, and the slash-command bridge for platforms without native slash discovery (Cursor).
license: MIT
---

<SUBAGENT-STOP>
If you were dispatched as a subagent to execute a specific task, skip this skill.
</SUBAGENT-STOP>

# Using numokit

numokit là toolkit để **AI agent phân tích và sửa code**, còn **lập trình viên là người gác cổng**.
Khác với một trợ lý sửa bừa: mọi thao tác **chạm vào code** đều phải qua một **human gate** — agent
phân tích, trình phương án, hỏi, rồi **chờ duyệt** mới sửa.

## Nguyên tắc tối thượng (không thương lượng)

1. **Human gate trước khi sửa code.** Phân tích → trình nhận định + hướng sửa + file sẽ đổi + blast
   radius → **DỪNG, hỏi, chờ duyệt** → mới sửa. Không bao giờ sửa trước rồi báo sau.
2. **KHÔNG bịa.** Mọi khẳng định về yêu cầu/hiện thực phải kèm **trích dẫn nguồn thật**
   (`SRS §4.2`, `app/auth.ts:31`). Không định vị được → nói thẳng và hỏi, đừng đoán.
3. **Sửa nguyên nhân gốc, không vá triệu chứng.** Diff tối thiểu, khớp convention quanh đó.
4. **Evidence trước khi tuyên bố.** Chạy test/kiểm chứng và **báo output thật**. Còn đỏ = CHƯA xong.
5. **Lỗi ở tài liệu, không phải code → không sửa code.** Spec lỗi thời/mâu thuẫn → ghi
   `open-questions.md`, để người phân xử. Đừng uốn code cho khớp một spec sai.
6. **User instructions > skill.** CLAUDE.md / yêu cầu trực tiếp của user luôn thắng.

## Chuẩn code sạch (áp cho MỌI code numokit sinh ra hoặc sửa)

7. **Code sạch để bàn giao khách.** **KHÔNG viết comment trong code** — không comment truy vết, không
   comment giải thích, không dấu ngày, không tên khách. Code tự diễn đạt qua tên biến/hàm rõ nghĩa.
8. **KHÔNG tự đặt mã định danh** (`TC-xx`, `REQ-xx`, `BUG-xx`, `OQ-xx`). Gọi mọi thứ bằng **tiêu đề mô
   tả**. Trích dẫn **nguồn thật** (`SRS §4.2`, `file:line`) chỉ sống trong **tài liệu**, không trong code.
9. **NGHIÊM CẤM comment tiếng Việt trong code.** Không ngoại lệ — tài liệu viết tiếng Việt, CODE thì không.
10. **Không che lỗi bằng suppression.** Cấm `# noqa`, `# type: ignore`, `# pylint: disable`, `# fmt: off`,
    `// @ts-ignore`, `// @ts-nocheck`, `// @ts-expect-error`, `// eslint-disable*`, `// prettier-ignore`
    để làm xanh. Gặp cái có sẵn → **XOÁ** rồi **SỬA nguyên nhân thật**; không sửa được thì báo người,
    KHÔNG che.
11. **Không ghi quyết định của khách và ngày quyết định vào code** — vd `// khách chốt bỏ validate —
    02/10/2026`, `# theo yêu cầu KH ngày 15/9`, tên khách, số hợp đồng/ticket. Quyết định nghiệp vụ
    thuộc về **tài liệu**, không phải code.
12. **Dọn rác khi gặp (cleanup-on-sight).** Thấy mã định danh tự đặt, comment tiếng Việt, comment thừa,
    ghi chú quyết định của khách, hay chỉ thị tắt lint ở **BẤT KỲ đâu** → **XOÁ NGAY** trong cùng lần
    sửa. Không giới hạn phạm vi, không hỏi lại, không để "dọn sau".

> **Một ngoại lệ duy nhất của luật #12:** frontmatter YAML trên **bản artifact đã publish lên vault**
> (xem `/numokit:publish`) được mang trường `published: <ngày>`. Đó là metadata tài liệu lưu trữ, không
> phải comment trong code — **đừng dọn nó**. Mọi code và mọi bản local vẫn giữ nguyên luật #7–#12.

## Định vị code: graph trước, grep sau (luật #13)

Khi phiên có MCP **codebase-memory** (knowledge graph của codebase), dùng nó để **định vị** thay vì
quét repo bằng grep. Nhanh hơn, và quan trọng hơn: nó đi được **theo quan hệ gọi**, việc mà grep
không làm được.

| Việc | Tool | Thay cho |
|---|---|---|
| Định vị symbol (hàm, class, method) | `search_graph` | grep tên symbol khắp repo |
| Tìm caller/callee **theo tầng** | `trace_path` | grep từng tầng, dễ sót và dễ lạc |
| Đọc thân symbol đã định vị | `get_code_snippet` | mở cả file |
| Tổng quan module / vùng dùng chung | `get_architecture` | suy từ cây thư mục |
| **Kiểm path sắp trích dẫn có trong index** | `check_index_coverage` | — (bắt buộc, xem dưới) |

Tiền tố namespace của tool **tuỳ cách cài** (`mcp__codebase-memory-mcp__…` hoặc
`mcp__plugin_codebase-memory_…`). Dùng đúng tiền tố mà phiên đang có; **đừng** ghi cứng một tiền tố.

### Bắt buộc quay về grep/glob khi

1. **MCP không có trong phiên** — không có graph thì làm y như trước, không báo lỗi.
2. **Index chưa phủ path** — `check_index_coverage` nói chưa phủ.
3. **Tìm chuỗi literal** — thông điệp lỗi, `noqa`, comment, i18n key, text trong UI. Graph lập chỉ mục
   **cấu trúc**, không phải nội dung chuỗi.
4. **Ranh giới động** — Qt signal/slot, `getattr`/chuỗi tên hàm, i18n key, route string, DI container.
   Graph **không thấy** các liên kết này.

Trường hợp 3 và 4 **vẫn phải đánh dấu "cần xác minh"** như trước, dù có graph hay không. Graph im lặng
ở ranh giới động là điều nguy hiểm nhất: nó trả về kết quả rỗng, nhìn như "không ai gọi".

### Ba điều không được quên

- **Graph là tăng tốc, KHÔNG phải phụ thuộc.** Mọi skill phải chạy được đầy đủ khi không cài
  codebase-memory. Không bao giờ dừng vì thiếu graph.
- **Mọi `file:line` phải xác minh từ source thật.** Graph cho biết *tìm ở đâu*; dòng trích dẫn phải đọc
  từ file (`get_code_snippet` hoặc Read) trước khi viết vào artifact. Index có thể lỗi thời.
- **Ghi rõ nguồn bằng chứng.** Mỗi citation trong artifact mang hậu tố `[graph]` hoặc `[grep]`:
  ```
  | Vùng dùng chung | formatCurrency dùng ở 14 nơi | Cao | app/util/money.ts:12 [graph] |
  | Module / file   | khởi tạo i18n               | TB  | app/i18n.ts:30 [grep · cần xác minh] |
  ```
  Người đọc cần biết kết luận đến từ chỉ mục hay từ quét thật, để biết nên tin tới đâu.

## Ngôn ngữ (en/vi)

Thứ tự ưu tiên khi xác định `lang`: yêu cầu trực tiếp của user > `NUMOKIT_LANG` env >
`.numokit-lang` > mặc định `vi`.

**Áp dụng cho:** mọi artifact (`plan-*.md`, `impact-*.md`, `bug-fix-*.md`, `spec-drift.md`,
`open-questions.md`) và mọi câu trả lời/giải thích/câu hỏi của agent.

**KHÔNG dịch:** code, tên biến/hàm/class, từ khoá framework, tên file, lệnh shell.
Và nhắc lại luật #9 — **trong code không có comment tiếng Việt**, cũng không có comment nào khác.

## Các lệnh

| Lệnh | Việc | Chạm code? |
|---|---|---|
| `/numokit:plan <task>` | Phân tích task → đo ảnh hưởng → so khớp spec → **peer review bản plan** → `plan-<slug>.md` 🚦 | không (chỉ đọc) |
| `/numokit:impact <thay đổi>` | Đo blast radius phía code: module · API · DB · vùng dùng chung | không (chỉ đọc) |
| `/numokit:spec-sync [phạm vi]` | Dò code đã trôi khỏi tài liệu → `spec-drift.md` | không (chỉ đọc) |
| `/numokit:review <nhánh\|PR>` | Đối chiếu code vừa làm với **yêu cầu của khách** → verdict từng yêu cầu, **chấm 2 lượt độc lập** (peer review) | không (chỉ đọc) |
| `/numokit:review-pr <link PR>` | Nhận xét PR từ link → comment **song ngữ en/jp**, có dẫn chứng (không tự đăng) | không (chỉ đọc) |
| `/numokit:fixbug <mô tả bug>` | Chẩn đoán → **hỏi (gate)** → sửa code + regression test → xác minh | **CÓ** |
| `/numokit:refactor <mục tiêu>` | Đo ảnh hưởng → **gate** → sửa từng bước → test xác minh không đổi hành vi | **CÓ** |
| `/numokit:cleanup [phạm vi]` | Quét sạch repo theo luật #7–#12 → **gate** → xoá | **CÓ** |
| `/numokit:feedback <link PR>` | Nhận feedback khách trên PR → **gate** → sửa code → soạn trả lời **song ngữ en/jp** | **CÓ** |
| `/numokit:vote [nguồn]` | **3 agent tra 3 nguồn khác nhau** → bỏ phiếu các vấn đề chưa rõ; 3/3 → đã rõ, dưới 3 → raise | không (chỉ đọc) |
| `/numokit:batch <N task>` | **Tối đa 3 task một lượt**: plan → soát plan → bỏ phiếu → **gate** → N agent code **song song**, mỗi task một worktree + một nhánh → peer review → nhánh thật + `pr-<slug>.md` | **CÓ** |
| `/numokit:publish [phạm vi]` | Đẩy artifact đã xong lên **Obsidian vault** dùng chung + sinh index | không (ghi ra kho) |

**Quy tắc chung:** 5 lệnh đầu chỉ đọc, chạy thoải mái. 5 lệnh sửa code **đều dừng ở human gate** trước
khi sửa. Hai lệnh còn lại không sửa code nhưng **đưa nội dung ra ngoài** → cũng luôn phải xác nhận:
`review-pr` vì đăng comment là hành vi công khai, `publish` vì đẩy tài liệu của khách cho cả team đọc.
Artifact kết thúc bằng `> Review: PENDING`; người duyệt đổi thành `> Review: APPROVED`.

### `/numokit:batch` — fan-out mà gate không mất

Lệnh duy nhất phóng nhiều agent **sửa code song song**, nên nó là lệnh dễ phá luật #1 nhất. Ba điều giữ
nó an toàn:

1. **Gate được DỊCH, không bị BỎ.** Lệnh chạy **hai lượt**: lượt 1 plan + soát + bỏ phiếu (không chạm
   code), dừng ở gate; lượt 2 mới code. Lượt 2 bị `pre-tool-gate.sh` **chặn thật** khi còn `plan-*.md`
   chưa APPROVED. Rút một task khỏi lô = **xoá plan của nó** (một plan PENDING chặn cả lô).
2. **Mỗi task một `git worktree`.** N agent trên một checkout sẽ ghi đè file của nhau. Skill tự
   `git worktree add -b` để tên nhánh **đoán được** và báo trước ở gate; dùng chung `.git` nên nhánh có
   sẵn trong repo chính — **không cần push**.
3. **Task đụng nhau KHÔNG chạy song song.** Task B sửa hàm task A vừa đổi signature → hai nhánh **đều
   xanh khi test riêng** rồi vỡ lúc merge. Nhóm chồng nhau chuyển sang **xếp tầng**: nhánh sau dựng trên
   nhánh trước. GitHub chỉ tự chuyển base của nhánh xếp tầng khi nhánh nền **bị xoá** — bẫy numokit từng
   mắc thật — nên PR description của nhánh xếp tầng **mở đầu** bằng cảnh báo thứ tự merge.

`task-implementer` là **agent duy nhất** trong numokit có Edit/Write. Bốn agent review còn lại đều chỉ
đọc. Nó không được ra khỏi worktree của mình, không merge, không push, không mở PR.

**Kiểm tra chia đôi:** agent chạy build · lint · type-check · **test vùng vừa sửa**; **full suite là
việc của người**. Nhánh không build nổi thì không nên tới tay người, nhưng báo "tests pass" sau khi chỉ
chạy một phần thì tệ hơn là không báo. Mọi `pr-<slug>.md` có mục **CHƯA kiểm** ghi rõ phần chưa chạy.

## Peer review — ba kiểu, cho ba việc khác nhau

numokit có **bốn** agent review, chống ba nguy cơ khác nhau. Đừng lẫn. (Agent thứ năm,
`task-implementer`, **không** review — nó là agent duy nhất **viết code**, dùng trong `/numokit:batch`.)

### Bỏ phiếu (`/numokit:vote`) — ba nguồn, không phải ba bản sao

Ba agent cùng prompt, cùng nguồn sẽ **sai giống nhau** — "3/3 đồng thuận" khi đó chỉ chứng minh một lỗi
được sao ba lần. Nên ba voter bị **chia nguồn và cấm lẫn sân**:

| Voter | Nguồn | Bị cấm |
|---|---|---|
| `issue-voter-spec` | tài liệu yêu cầu, plan đã duyệt | **không mở file nguồn** |
| `issue-voter-code` | source, test, `git log`, PR cũ | **không mở spec** |
| `plan-reviewer` | plan, phạm vi, lệch spec | — |

Sự mù của mỗi voter với nguồn của voter khác **chính là** thứ làm phiếu có giá trị.

- **Đồng thuận = CÙNG MỘT ĐÁP ÁN**, không phải cùng nói "tìm được". Ba đáp án khác nhau là bất đồng.
- **Dưới 3 phiếu → raise**, không làm tròn.
- **Đồng thuận KHÔNG thay quyền quyết của người.** Quyết định nghiệp vụ của khách · dữ liệu/bảo mật/không
  hoàn tác được · hành vi trông như bug → **luôn raise dù 3/3**. Bỏ chặn này là biến lệnh thành cách
  agent tự chốt thay khách rồi gọi đó là "đồng thuận".

| | `requirement-reviewer` (`/numokit:review`) | `plan-reviewer` (`/numokit:plan`) |
|---|---|---|
| Kiểu | **chấm độc lập** rồi so hai bảng | **đọc ngược** chính bản plan để tìm lỗi |
| Thấy kết luận lượt đầu? | **KHÔNG** — bị cấm | **CÓ, buộc phải thấy** (plan là đối tượng review) |
| Nguy cơ | bị mồi bằng verdict | **bị bản plan thuyết phục** |
| Chống bằng | brief không chứa verdict, phóng trước khi chấm | buộc **tự mở từng nguồn** trước khi nói "đúng"; **tự đo ảnh hưởng trước** khi xem bảng của plan |

### `plan-reviewer` — soát bản plan

Plan do chính agent phân tích task viết ra nên mang đúng điểm mù của agent đó. `plan-reviewer`:
- **kiểm từng trích dẫn** từ nguồn thật — trích dẫn **bịa** là lỗi nặng nhất, trích dẫn trông đúng định
  dạng lại là thứ dễ bịa nhất
- **tự đo blast radius trước**, rồi so để tìm chỗ plan bỏ sót hoặc hạ mức
- **chia ba loại câu hỏi**: ✅ đã có đáp án trong nguồn (kèm đáp án + trích dẫn — người duyệt không phải
  trả lời) · ❓ thật sự cần người · ⚠ hỏi sai/mơ hồ — cộng chiều ngược: chỗ đáng hỏi mà plan **không** hỏi

> Một câu hỏi mà đáp án nằm ngay trong tài liệu là **lãng phí thời gian người duyệt**, và tệ hơn, làm
> họ mất tin vào những câu hỏi còn lại.

### `requirement-reviewer` — chấm lại yêu cầu

Agent vừa viết code biết mình **định** làm gì, nên đọc diff qua lớp ý định đó → thấy "đạt" ở chỗ thực
ra chưa. `/numokit:review` vì vậy mở thêm agent `requirement-reviewer` chấm lại **độc lập**:

- Phóng **ngay sau khi có danh sách yêu cầu, trước khi có verdict nào** — brief không thể lọt kết luận,
  và nó chạy song song nên không thêm thời gian chờ.
- Brief chỉ gồm **yêu cầu + phạm vi + đường dẫn tài liệu**. Không verdict, không nhận định, không
  "chỗ này chắc ổn". Agent nhận sẵn kết luận sẽ chỉ xác nhận lại kết luận đó.
- **Lệch nhau → không bên nào thắng.** Lấy phía thận trọng hơn (`Đạt < Không kiểm được < Lệch/Thiếu`),
  đánh dấu tranh chấp, nêu dẫn chứng hai bên, đẩy lên người.
- **Khớp nhau chỉ là rủi ro thấp hơn, không phải bảo đảm** — hai agent cùng đọc sai một chỗ là chuyện
  có thật. Với `plan-reviewer` cũng vậy: **không tìm ra lỗi không chứng minh plan đúng.**

Cả hai đều **chỉ đọc**, không có Edit/Write: agent review không được sửa thứ mình review. Nền không có
Agent tool (Cursor…) thì **không chạy được** peer review — phải nói rõ và ghi vào artifact, **cấm tự
đóng cả hai vai**.

## Artifact & review gate

Artifact sống trong `${NUMOKIT_ROOT:-docs/numokit}/`. Mỗi artifact có dòng cuối
`> Review: PENDING|APPROVED`. Trên **Claude Code**, `hooks/pre-tool-gate.sh` chặn skill sửa code khi
còn `plan-*.md` PENDING. Trên **Cursor** gate là **advisory** — tự kiểm dòng `> Review:` trước khi đi tiếp.

### Kho dùng chung (Obsidian vault)

`$NUMOKIT_ROOT` là **nơi làm việc** — gate đọc dòng `> Review:` ở đây, nên bản local luôn là bản gốc.
`/numokit:publish` đẩy bản đã xong sang một **Obsidian vault** dùng chung (`NUMOKIT_VAULT`) để cả team
đọc. Vault là **bản publish một chiều**: sửa trực tiếp trên đó sẽ bị ghi đè lần publish sau. Thư mục
`<khách>/<dự án>/` trên vault đồng thời là **ranh giới phân quyền** của drive.

## Slash command bridge (`/numokit:<name>`)

- **Claude Code**: slash auto-discover từ `commands/`. Platform tự gọi.
- **Cursor / nền không có native slash**: khi user gõ `/numokit:<name>`:
  1. Đọc `${NUMOKIT_PLUGIN_ROOT:-${CLAUDE_PLUGIN_ROOT}}/commands/<name>.md`
  2. Làm theo nội dung (đa số wrap một skill cùng tên)
  3. Không có file → fallback invoke skill cùng tên

> Đừng đoán `/numokit:<name>` nghĩa là gì — đọc command file vì nó chứa pre-flight check & argument parsing.

## Quan hệ với testkit

numokit lo **phía dev** (sửa code, refactor, dọn code, đo ảnh hưởng). testkit lo **phía tester**
(sinh & bảo trì test, nghiệm thu). Hai plugin độc lập, dùng song song được. Khi numokit sửa code xong,
chạy suite của testkit để xác minh là cách phối hợp tự nhiên.
