# numokit — AI dev toolkit

> Một plugin, một namespace `/numokit:*` — agent **phân tích & sửa code**, lập trình viên **gác cổng**.
> Mọi thao tác chạm code đều dừng ở một **human gate** trước khi sửa.

## Triết lý

1. **Human gate trước khi sửa code.** Phân tích → trình nhận định + hướng sửa + file sẽ đổi + blast
   radius → **DỪNG, hỏi, chờ duyệt** → mới sửa. Không bao giờ sửa trước rồi báo sau.
2. **Không bịa.** Mọi khẳng định kèm **trích dẫn nguồn thật** (`SRS §4.2`, `app/auth.ts:31`).
   Không định vị được → nói thẳng và hỏi.
3. **Sửa nguyên nhân gốc, không vá triệu chứng.** Diff tối thiểu, khớp convention quanh đó.
4. **Evidence trước khi tuyên bố.** Chạy test và **báo output thật**. Còn đỏ = CHƯA xong.
5. **Lỗi ở tài liệu thì không sửa code.** Spec lỗi thời → `open-questions.md`, để người phân xử.
6. **Code sạch để bàn giao khách** — xem chuẩn dưới đây.

## Chuẩn code sạch (áp cho mọi code numokit sinh ra hoặc sửa)

7. **KHÔNG comment trong code** — không comment truy vết/giải thích, không dấu ngày, không tên khách.
8. **KHÔNG tự đặt mã định danh** (`TC-xx`, `REQ-xx`, `BUG-xx`, `OQ-xx`). Dùng tiêu đề mô tả.
   Trích dẫn nguồn thật chỉ sống trong **tài liệu**, không trong code.
9. **NGHIÊM CẤM comment tiếng Việt trong code.** Tài liệu viết tiếng Việt, CODE thì không.
10. **Không che lỗi bằng suppression** (`# noqa`, `# type: ignore`, `// @ts-ignore`,
    `// eslint-disable*`…). Gặp cái có sẵn → XOÁ **rồi sửa nguyên nhân thật**; không sửa được thì
    báo người, KHÔNG che.
11. **Không ghi quyết định của khách / ngày quyết định vào code.** Quyết định nghiệp vụ thuộc về tài liệu.
12. **Dọn rác khi gặp (cleanup-on-sight)** — thấy ở **BẤT KỲ đâu** là XOÁ NGAY trong cùng lần sửa.

## Các lệnh

| Lệnh | Việc | Chạm code? |
|---|---|---|
| `/numokit:plan <task>` | Phân tích task → đo ảnh hưởng 6 hạng mục → so khớp spec → **peer review bản plan** → `plan-<slug>.md` 🚦 | không |
| `/numokit:impact <thay đổi>` | Đo blast radius: module · API · schema · vùng dùng chung · test · tài liệu | không |
| `/numokit:spec-sync [phạm vi]` | Dò code đã trôi khỏi tài liệu (hai chiều) → `spec-drift.md` | không |
| `/numokit:review <nhánh\|PR>` | Đối chiếu code vừa làm với **yêu cầu của khách** → verdict từng yêu cầu, **peer review 2 lượt** | không |
| `/numokit:review-pr <link PR>` | Nhận xét PR từ link: mô tả PR ↔ diff ↔ spec → comment **song ngữ en/jp**, không tự đăng | không |
| `/numokit:fixbug <mô tả bug>` | Chẩn đoán → **hỏi (gate)** → sửa root cause + regression test → xác minh | **CÓ** |
| `/numokit:refactor <mục tiêu>` | Đo ảnh hưởng → lưới an toàn → **gate** → sửa từng bước xanh | **CÓ** |
| `/numokit:cleanup [phạm vi]` | Quét sạch theo luật #7–#12 → báo cáo → **gate** → xoá | **CÓ** |
| `/numokit:feedback <link PR>` | Nhận feedback khách → **gate** → sửa code → trả lời **song ngữ en/jp**, không tự đăng | **CÓ** |
| `/numokit:vote [nguồn]` | **3 agent tra 3 nguồn khác nhau** → bỏ phiếu vấn đề chưa rõ; 3/3 → đã rõ, dưới 3 → raise | không |
| `/numokit:batch <N task>` | **≤ 3 task/lượt**: plan → soát → bỏ phiếu → **gate** → N agent code **song song**, mỗi task 1 worktree + 1 nhánh → peer review → nhánh thật + `pr-<slug>.md` | **CÓ** |
| `/numokit:publish [phạm vi]` | Đẩy artifact đã xong lên **Obsidian vault** dùng chung + sinh index | không |

5 lệnh đầu **chỉ đọc**, chạy thoải mái. 5 lệnh sửa code **đều dừng ở human gate**.
Hai lệnh đưa nội dung ra ngoài cũng luôn phải xác nhận: `review-pr` **không bao giờ tự đăng comment**,
`publish` **không bao giờ tự đẩy** — cả hai đều trình bản nháp / bảng kế hoạch để duyệt trước.

## Cài đặt

### Claude Code
```
/plugin add marketplace github:lhdlam/numokit-plugin
/plugin install numokit@lhdlam-numokit
```

### Cursor
Slash `/numokit:X` xử qua rule bridge (đọc `commands/X.md`). Lưu ý: Cursor không có PreToolUse hook
cưỡng chế → **gate là advisory** (agent tự giác kiểm dòng `> Review:`).

## Quy trình điển hình

```
/numokit:plan "thêm export CSV"     → phân tích + đo ảnh hưởng + raise lệch spec   🚦 duyệt
        ↓
hiện thực theo "Các bước đề xuất"   (hoặc /numokit:fixbug · /numokit:refactor)
        ↓
/numokit:review <nhánh>             → đối chiếu code vừa làm với yêu cầu khách  🚦 duyệt
        ↓
/numokit:impact <nhánh>             → đo lại blast radius thực tế của diff
        ↓
/numokit:cleanup <phạm vi>          → dọn sạch trước khi bàn giao               🚦 duyệt
        ↓
/numokit:publish                    → đẩy artifact lên vault cho cả team đọc    🚦 duyệt
```

## Artifact & review gate

Artifact sống trong `${NUMOKIT_ROOT:-docs/numokit}/`: `plan-*.md`, `impact-*.md`, `spec-drift.md`,
`review-*.md`, `pr-review-*.md`, `pr-feedback-*.md`, `bug-fix-*.md`, `refactor-*.md`, `cleanup-*.md`, `open-questions.md`.

Mỗi artifact kết thúc bằng `> Review: PENDING`; người duyệt đổi thành `> Review: APPROVED`.

**Gate có điều kiện:** lập plan là **tùy chọn** — chưa có plan thì `fixbug`/`refactor`/`cleanup` chạy
bình thường. Nhưng **đã lập plan thì phải duyệt**: `hooks/pre-tool-gate.sh` chặn 3 lệnh sửa code khi
còn `plan-*.md` ở trạng thái `PENDING`. Plan hết dùng thì xoá file.

## Knowledge graph (tùy chọn) — định vị code nhanh hơn

Nếu phiên có MCP **codebase-memory**, các skill có bước tìm code sẽ dùng knowledge graph thay vì quét
repo bằng grep. Không cài thì **mọi thứ chạy y như cũ** — graph là tăng tốc, không phải phụ thuộc.

| Việc | Tool | Thay cho |
|---|---|---|
| Định vị symbol | `search_graph` | grep tên khắp repo |
| Caller/callee **theo tầng** | `trace_path` | grep từng tầng, dễ sót |
| Đọc thân symbol | `get_code_snippet` | mở cả file |
| Tổng quan module | `get_architecture` | suy từ cây thư mục |
| Kiểm path sắp trích dẫn | `check_index_coverage` | — (bắt buộc) |

Tiền tố namespace tuỳ cách cài (`mcp__codebase-memory-mcp__…` hoặc `mcp__plugin_codebase-memory_…`) —
skill dùng đúng tiền tố phiên đang có, không ghi cứng.

**Bắt buộc quay về grep khi:** không có MCP · index chưa phủ path · tìm **chuỗi literal** (thông điệp
lỗi, `noqa`, comment, i18n key) · **ranh giới động** (Qt signal/slot, DI, `getattr`, route string).

> Hai trường hợp cuối **vẫn đánh dấu "cần xác minh"**. Graph không thấy ranh giới động nên nó trả về
> **rỗng** — mà rỗng trông y như "không ai gọi". Đó là cách bỏ sót nguy hiểm nhất, nên ở các vùng này
> skill grep thêm dù graph đã trả lời.

Mọi `file:line` vẫn **xác minh từ source thật** (index có thể lỗi thời), và mỗi citation trong artifact
mang hậu tố `[graph]` hoặc `[grep]` để người đọc biết nên tin tới đâu:

```
| Vùng dùng chung | formatCurrency dùng ở 14 nơi | Cao | app/util/money.ts:12 [graph] |
| Module / file   | khởi tạo i18n               | TB  | app/i18n.ts:30 [grep · cần xác minh] |
```

Hai ngoại lệ có chủ đích:

- **`/numokit:cleanup` không dùng graph** — cả 6 nhóm nó tìm đều là chuỗi literal trong comment và
  directive, graph lập chỉ mục cấu trúc nên không thấy.
- **Comment gửi khách** (`review-pr`, `feedback`) **không mang hậu tố `[graph]`/`[grep]`** — nguồn bằng
  chứng là thông tin nội bộ, chỉ nằm trong ghi chú và bản nháp lưu lại.

## Bỏ phiếu vấn đề chưa rõ — `/numokit:vote`

Vấn đề chưa rõ nằm chờ hàng tuần vì mỗi cái tốn một người đi tra tài liệu rồi tra code. Lệnh này chạy
chuyến đi đó **ba lần song song, từ ba điểm xuất phát khác nhau**, rồi bỏ phiếu.

### Ba nguồn khác nhau, không phải ba bản sao

Ba agent cùng prompt, cùng nguồn sẽ **sai giống nhau** — "3/3 đồng thuận" khi đó chỉ chứng minh một lỗi
được sao ba lần. Nên ba voter bị chia nguồn và **cấm lẫn sân**:

| Voter | Nguồn | Câu hỏi nó trả lời | Bị cấm |
|---|---|---|---|
| `issue-voter-spec` | tài liệu yêu cầu, plan đã duyệt, tài liệu khách | *đã có ai quy định chưa?* | **không mở file nguồn** |
| `issue-voter-code` | source, test, `git log`, PR cũ, migration | *hiện làm gì? từng được quyết chưa?* | **không mở spec** |
| `plan-reviewer` | plan, phạm vi, lệch spec, `open-questions.md` | *trong ngữ cảnh kế hoạch đã chốt chưa?* | — |

Sự mù của mỗi voter với nguồn của voter khác **chính là** thứ làm phiếu có giá trị. Brief chỉ chứa vấn
đề + nguồn của riêng nó — không phỏng đoán, không phiếu của ai khác. Ba agent chạy song song, không ai
thấy phiếu ai.

### Kiểm phiếu

| | Kết quả | Xử lý |
|---|---|---|
| 3/3 **cùng một đáp án** | ✅ Đồng thuận | ghi đáp án + **cả ba trích dẫn** |
| 3/3 nhưng **đáp án khác nhau** | 🔀 Mâu thuẫn | raise — nêu từng phía |
| 2/3 | ⚖ Thiếu phiếu | raise — ai không tìm được, đã tìm ở đâu |
| 1/3 · 0/3 | ❓ Không có nguồn | raise — **thường phải hỏi khách** |

**Đồng thuận là CÙNG MỘT ĐÁP ÁN**, không phải cùng nói "tìm được". Dưới 3 phiếu thì raise — không làm
tròn từ 2.

### Raise chia hai luồng

| Loại | Dấu hiệu | Đưa cho ai |
|---|---|---|
| **Hỏi review nội bộ** | voter **tìm thấy** nhưng mâu thuẫn; tài liệu tự mâu thuẫn; code không nhất quán; nghi bug | dev lead / BA |
| **Hỏi khách hàng** | **không nguồn nào** quy định; là quyết định nghiệp vụ | khách — skill soạn sẵn câu hỏi |

### Đồng thuận không thay được quyền quyết của người

Ba loại **luôn raise dù 3/3**:

- **Quyết định nghiệp vụ của khách** — giá, quy tắc tính, luồng nghiệp vụ, điều khoản
- **Dữ liệu / bảo mật / không hoàn tác được**
- **Hành vi hiện tại trông như bug** — ba agent đồng thuận rằng "code đang làm X" **không** biến X thành đúng

> Bỏ chặn này là biến lệnh thành cách agent tự chốt thay khách rồi gọi đó là "đồng thuận" — đúng thứ
> numokit tồn tại để ngăn.

Và 3/3 là **rủi ro thấp hơn, không phải bảo đảm**: ba agent vẫn có thể cùng bỏ sót một tài liệu không
ai index.

## Nhiều task một lượt — `/numokit:batch`

Chạy từng task một nghĩa là trả tiền cho cùng một ngữ cảnh nhiều lần. Lệnh này nhận **tối đa 3 task**,
đưa cả nhóm qua trọn pipeline, và giao lại **mỗi task một nhánh thật** — đã review, đã build được — để
developer tự checkout và chạy full suite.

```
/numokit:batch <N task>
        │
   ┌────┴── LƯỢT 1 · chỉ đọc ──────────────────────┐
   │  plan từng task  →  plan-reviewer soát        │
   │  bỏ phiếu (chỉ task còn câu hỏi)              │
   │  dò xung đột giữa các plan                    │
   └────┬───────────────────────────────────────────┘
   🚦 GATE — người đọc N plan, câu hỏi còn treo, bản đồ xung đột
   ┌────┴── LƯỢT 2 · song song, mỗi task 1 worktree ┐
   │  task-implementer → requirement-reviewer       │
   │  → fix 1 vòng → build/lint/test vùng đụng tới  │
   │  → pr-<slug>.md                                │
   └────┬───────────────────────────────────────────┘
   nhánh thật trong repo chính + bảng tổng kết
        │
   dev:  git checkout <nhánh> && <full suite>
```

### Ba điều giữ nó an toàn

**1. Gate được dịch, không bị bỏ.** Luật #1 là human gate trước khi sửa code; một lệnh phóng N agent tự
code sẽ xoá sạch luật đó. Nên gate về **đúng một chỗ**: sau plan + bỏ phiếu, trước khi bất kỳ task nào
sửa code. Lượt 2 bị `pre-tool-gate.sh` **chặn thật** khi còn `plan-*.md` chưa APPROVED — chặn ở tầng
hook, không phải lời hứa trong tài liệu. Rút một task khỏi lô = **xoá plan của nó**; một plan PENDING
chặn cả lô.

**2. Mỗi task một `git worktree`.** Nhiều agent không dùng chung một checkout được — chúng ghi đè file
của nhau, và `git stash` của agent này làm mất code của agent kia. Skill tự `git worktree add -b` (thay
vì worktree tự động) để tên nhánh **đoán được** và báo trước ở gate. Dùng chung `.git` nên nhánh **có
sẵn trong repo chính** — không cần push.

**3. Task đụng nhau không chạy song song.** Task B sửa hàm mà task A vừa đổi signature → hai nhánh
**đều xanh khi test riêng** rồi vỡ lúc merge; đó là kiểu lỗi tệ nhất vì không gì bắt được nó sớm. Nhóm
chồng nhau chuyển sang **xếp tầng**: nhánh sau dựng trên nhánh trước, không dựng trên `main`.

> ⚠ GitHub chỉ tự chuyển base của nhánh xếp tầng khi nhánh nền **bị xoá**. numokit từng mắc bẫy này
> thật: một PR xếp tầng merge vào nhánh trung gian, tính năng không bao giờ lên `main` dù GitHub báo
> "merged". Nên PR description của nhánh xếp tầng **mở đầu** bằng cảnh báo thứ tự merge.

### Kiểm tra chia đôi

| | Ai chạy |
|---|---|
| build · lint · type-check | **agent** — không pass thì đánh dấu 🔴 rõ ràng |
| test của vùng vừa sửa | **agent** |
| **full suite** | **developer**, trong terminal |

Nhánh không build nổi thì không nên tới tay người. Nhưng báo "tests pass" sau khi chỉ chạy một phần thì
tệ hơn là không báo — nên mọi `pr-<slug>.md` có mục **CHƯA kiểm** ghi rõ phần chưa chạy và lệnh để chạy.

### `task-implementer` — agent duy nhất viết code

Bốn agent review của numokit đều **chỉ đọc**. `task-implementer` là ngoại lệ duy nhất, nên luật của nó
chặt hơn: không ra khỏi worktree của mình (ghi ra ngoài là phá một task đang chạy song song), chỉ làm
đúng phần plan đã duyệt (thấy thứ khác đáng sửa thì ghi `out_of_scope`, không sửa), **không merge,
không push, không mở PR**, và câu hỏi chưa có đáp án thì **để lại** chứ không đoán.

**3 task song song không nhanh gấp 3** — lượt 1 tuần tự và gate chờ người. Lợi ích thật là nhận 3 nhánh
đã review và đã build được trong một lượt.

## Peer review — hai kiểu, cho hai nguy cơ khác nhau

| | `requirement-reviewer` → `/numokit:review` | `plan-reviewer` → `/numokit:plan` |
|---|---|---|
| Kiểu | **chấm độc lập** rồi so hai bảng | **đọc ngược** bản plan để tìm lỗi |
| Thấy kết luận lượt đầu? | **KHÔNG** (bị cấm) | **CÓ** — plan chính là đối tượng review |
| Nguy cơ | bị mồi bằng verdict | **bị bản plan thuyết phục** |
| Chống bằng | brief sạch, phóng trước khi chấm | buộc tự mở từng nguồn; tự đo ảnh hưởng **trước** khi xem bảng của plan |

Cả hai **chỉ đọc** — không Edit/Write, vì agent review không được sửa thứ mình review.

### `plan-reviewer` — soát bản plan vừa tạo

Plan do chính agent phân tích task viết ra, nên nó mang đúng điểm mù của agent đó: ảnh hưởng không nghĩ
tới cũng là ảnh hưởng không biết mình đã sót.

| Nó kiểm | Vì sao |
|---|---|
| **Từng trích dẫn**, mở nguồn thật | Trích dẫn **bịa** là lỗi nặng nhất — mà trích dẫn trông đúng định dạng lại là thứ dễ bịa nhất |
| **Tự đo blast radius trước**, rồi mới so | Xem bảng của plan trước thì chỉ xác nhận những ô đã có. API công khai và ranh giới động là hai chỗ hay sót nhất |
| **Ba loại câu hỏi** + chiều ngược | xem dưới |
| **"NGOÀI phạm vi"** | cắt một việc *bắt buộc* ra khỏi phạm vi làm plan trông gọn mà đẩy rủi ro về sau |

**Soát câu hỏi** — mỗi câu trong plan nhận một trạng thái:

| | Nghĩa | Kèm |
|---|---|---|
| ✅ **Đã có đáp án** | trả lời được từ nguồn sẵn có | **đáp án + trích dẫn** — người duyệt không phải trả lời |
| ❓ **Cần người trả lời** | thật sự không có nguồn | **đã tìm ở đâu** |
| ⚠ **Hỏi lại cho rõ** | mơ hồ / hỏi nhầm chỗ | vấn đề của câu hỏi |
| ➕ **Thiếu câu hỏi** | chỗ mơ hồ plan **không** hỏi mà đáng hỏi | peer bổ sung |

> Một câu hỏi mà đáp án nằm ngay trong tài liệu là **lãng phí thời gian người duyệt** — và tệ hơn, làm
> họ mất tin vào những câu hỏi còn lại.

Plan **không nên được đánh `APPROVED`** khi một bước hiện thực phụ thuộc trực tiếp vào câu hỏi còn ở ❓
hoặc ⚠. Và `plan-reviewer` không tìm ra lỗi **không** chứng minh plan đúng — nó chỉ hạ rủi ro.

## `requirement-reviewer` — `/numokit:review` chấm hai lượt

Agent vừa viết code biết mình **định** làm gì, nên nó đọc diff qua lớp ý định đó và thấy yêu cầu đã
thoả ở chỗ thực ra chưa. Tự review là tự xác nhận. Nên `/numokit:review` mở thêm một agent
`requirement-reviewer` chấm lại độc lập.

```
Bước 1  trích danh sách yêu cầu
Bước 2  ──▶ phóng requirement-reviewer   (chưa có verdict nào → brief không thể nhiễm)
Bước 3  tự đọc diff, tự chấm             (song song, không ngồi đợi)
Bước 4  thu kết quả peer → đối chiếu từng yêu cầu
```

| Tình huống | Xử lý |
|---|---|
| Hai bên **khớp** | verdict vững hơn — nhưng **chỉ là rủi ro thấp hơn, không phải bảo đảm** |
| Hai bên **lệch** | không ai thắng: lấy phía thận trọng (`Đạt < Không kiểm được < Lệch/Thiếu`), đánh dấu 🔀, nêu dẫn chứng hai bên, đẩy lên người |
| Peer tìm ra mục mình **bỏ sót** | nhập vào báo cáo, ghi rõ do peer phát hiện |
| Brief lọt kết luận | peer review lượt đó **không đáng tin** — báo cáo phải nói thẳng |

Brief đưa cho peer chỉ gồm **yêu cầu + phạm vi + đường dẫn tài liệu**. Không verdict, không nhận định —
agent nhận sẵn kết luận sẽ chỉ xác nhận lại kết luận đó, và peer review mất sạch giá trị.

`--no-peer` chạy một lượt; báo cáo khi đó **ghi rõ là không có peer review**.

## Kho nội bộ dùng chung (Obsidian)

Artifact local chỉ người chạy lệnh thấy. `/numokit:publish` đẩy bản đã xong sang một **Obsidian vault**
dùng chung để cả team đọc:

```
$NUMOKIT_ROOT  (local, gate đọc ở đây)  ──publish──▶  $NUMOKIT_VAULT/<khách>/<dự án>/
```

| Biến / file | Việc |
|---|---|
| `NUMOKIT_VAULT` | đường dẫn vault (thường nằm trên Google Drive / OneDrive của công ty) |
| `.numokit-vault` | hai dòng `customer:` / `project:` ở gốc repo — để lệnh không phải hỏi lại |

- **Một chiều.** Vault là bản publish; sửa trực tiếp trên đó sẽ bị ghi đè lần sau.
- **`<khách>/` là ranh giới phân quyền** của drive — nên lệnh **không bao giờ đoán** tên khách.
- Bản còn `PENDING` vào `_draft/` kèm banner cảnh báo, để không ai đọc nhầm nhận định chưa duyệt.
- Mỗi bản publish có frontmatter (khách · dự án · loại · PR · trạng thái · ngày) để Obsidian lọc/sắp,
  cộng wikilink sang các artifact cùng PR, cộng `index.md` tự sinh.
- Quét secret / đường dẫn máy / dữ liệu cá nhân trước khi đẩy; thấy thì **giữ lại và báo**, không tự xoá.

Lưu ý khi sync: loại `.obsidian/workspace.json` khỏi sync (nó là trạng thái cửa sổ của từng người, sync
sẽ xung đột liên tục), và **chọn một** cơ chế sync — drive **hoặc** git, không chồng cả hai.

## Ngôn ngữ (en/vi)

Ưu tiên: yêu cầu trực tiếp của user > `NUMOKIT_LANG` env > `.numokit-lang` > `vi`.
Áp cho **artifact và giao tiếp**. **Ngoại lệ:** comment của `/numokit:review-pr` và `/numokit:feedback` luôn song ngữ **en/jp**, không theo `lang`. Code, tên định danh, từ khoá framework luôn tiếng Anh — và nhắc lại
luật #9: **trong code không có comment nào cả**.

## Quan hệ với testkit

numokit lo **phía dev** (sửa code, refactor, dọn code, đo ảnh hưởng, dò spec drift).
[testkit](https://github.com/lhdlam/testkit-plugin) lo **phía tester** (sinh & bảo trì test, nghiệm thu).
Hai plugin **độc lập**, dùng song song được: numokit sửa code xong → chạy suite của testkit để xác minh.

## License

MIT.
