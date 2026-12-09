---
name: batch-tasks
description: Run up to three dev tasks through the full numokit pipeline in one go — plan each, have an independent plan-reviewer audit each plan, vote on the questions still open, stop at a human gate, then implement the approved tasks in PARALLEL, each in its own git worktree on its own branch, each peer-reviewed by an independent subagent, each verified with build/lint/type-check plus the tests of the area it touched. Produces one real branch and one PR description per task for the developer to check out and run the full suite against. Never merges, never pushes, never opens a PR, never runs the full suite. Use via /numokit:batch &lt;danh sách task&gt;.
license: MIT
---

# Batch — nhiều task, mỗi task một nhánh

Mục tiêu: nhận **nhiều task** cùng lúc, đưa cả nhóm qua trọn pipeline numokit, và giao lại cho sư phụ
**mỗi task một nhánh thật** — đã review, đã build được — để sư phụ tự checkout và chạy full suite.

> **Lệnh này SỬA CODE.** Nó chạy **hai lượt**: lượt một chỉ đọc và dựng plan, dừng ở human gate; lượt
> hai mới sửa code. Không bao giờ merge, không push, không mở PR, không chạy full suite.

## Ba điều quyết định lệnh này có an toàn hay không — đọc trước

### 1. Fan-out không được xoá human gate, chỉ được dịch nó

Luật #1 của numokit là **human gate trước khi sửa code**. Một lệnh phóng N agent tự code sẽ xoá sạch
luật đó nếu không cẩn thận. Nên gate **không bị bỏ**, nó được **dịch về đúng một chỗ**: sau khi plan
xong và bỏ phiếu xong, **trước** khi bất kỳ task nào bắt đầu sửa code.

Vì vậy skill này cố tình chạy **hai lượt**:

| Lượt | Làm gì | Sửa code |
|---|---|---|
| **Lượt 1** | plan N task · `plan-reviewer` soát · bỏ phiếu · dò xung đột | **không** |
| 🚦 | sư phụ đọc, sửa, duyệt từng plan | — |
| **Lượt 2** | dựng worktree · N implementer song song · peer review · fix · kiểm · PR description | **có** |

Lượt 2 bị **hook `pre-tool-gate.sh` chặn** khi còn `plan-*.md` nào chưa `> Review: APPROVED`. Đó là
chặn thật ở tầng hook, không phải lời hứa trong tài liệu.

**Muốn bỏ một task khỏi lô:** xoá `plan-<slug>.md` của nó. Hook đòi **mọi** plan đang có phải được
duyệt, nên một plan còn PENDING sẽ chặn cả lô — xoá là cách rút task ra, không phải để nó treo.

### 2. N agent trên cùng một working tree sẽ phá nhau

Không thể cho nhiều agent `git checkout` qua lại trên một checkout: chúng ghi đè file của nhau, và
`git stash` của agent này làm mất code của agent kia. Mỗi task phải có **một `git worktree` riêng** —
thư mục riêng, nhánh riêng, dùng chung `.git`.

Skill này **tự `git worktree add -b`**, không dùng cơ chế worktree tự động của Agent tool, vì sư phụ
cần **tên nhánh đoán được** để checkout. Tên nhánh do skill đặt và báo trước ở gate.

Dùng chung `.git` còn có một lợi ích thật: nhánh **có sẵn trong repo chính ngay**, nên sư phụ
`git checkout <nhánh>` được mà **không cần push**.

### 3. Task phụ thuộc nhau mà chạy song song thì vỡ âm thầm

Task B sửa hàm mà task A vừa đổi signature → merge xong hỏng, nhưng **cả hai nhánh đều xanh khi test
riêng**. Không ai phát hiện tới lúc quá muộn. Nên trước khi fan-out, **bắt buộc** so blast radius của
N plan với nhau; chồng nhau thì nhóm đó **chuyển sang chạy tuần tự, nhánh xếp tầng** (bước 4).

## Luật cứng

1. **Tối đa 3 task một lượt.** Nhiều hơn → DỪNG, báo chi phí, đề nghị sư phụ chọn 3 ưu tiên hoặc chạy
   nhiều lô nối nhau. Không tự chia lô rồi chạy hết.
2. **Gate ở giữa là bắt buộc.** Không có đường tắt, không có cờ bỏ qua. Plan chưa `APPROVED` thì không
   một dòng code nào được sửa.
3. **Mỗi task một worktree, một nhánh.** Implementer **không được** ra khỏi worktree của mình.
4. **KHÔNG merge, KHÔNG push, KHÔNG `gh pr create`.** Sinh **file** PR description, không mở PR.
5. **KHÔNG chạy full suite.** Chỉ build · lint · type-check · test của vùng vừa sửa. Full suite là
   việc của sư phụ, và báo cáo phải nói rõ phần nào **chưa** chạy.
6. **Fix đúng một vòng** sau peer review. Vấn đề còn lại ghi vào PR description, không review lại.
7. **KHÔNG tự phân xử.** Xung đột giữa các task, câu hỏi bỏ phiếu không chốt, implementer lệch plan →
   nêu ra, người quyết.
8. **Báo cáo đúng sự thật.** Nhánh đỏ thì nói đỏ. Không bao giờ viết "tests pass" khi chỉ chạy một
   phần.

## Bước 0 — Thu task và chốt phạm vi lô

Arg = danh sách task. Nhận: nhiều dòng user dán trực tiếp · file danh sách (`tasks.md`) · nhiều
nhánh/tag git · mục chưa làm trong `${NUMOKIT_ROOT:-docs/numokit}/open-questions.md`.

**Tách task gộp.** Một dòng chứa hai việc không liên quan → hai task. Gộp lại sẽ ra một nhánh không
review được và một blast radius vô nghĩa.

Đếm task:

| Số task | Xử lý |
|---|---|
| 1 | nói thẳng: dùng `/numokit:plan` + `/numokit:fixbug` nhẹ hơn, nhưng vẫn chạy nếu sư phụ muốn |
| 2–3 | chạy |
| > 3 | **DỪNG** — báo số agent dự kiến, đề nghị chọn 3 ưu tiên hoặc chạy nhiều lô |

Đặt `slug` cho từng task: ngắn, kebab-case, từ nội dung task. Tên nhánh mặc định
`feat/<slug>`; task sửa bug → `fix/<slug>`. Nhánh đã tồn tại → **DỪNG**, hỏi sư phụ, **không bao giờ
ghi đè nhánh đang có**.

## Bước 1 — Plan từng task

Với **mỗi** task, chạy đúng quy trình của `plan-change` (skill `numokit:plan-change`): đo blast radius
(graph trước, grep sau — luật #13), so khớp spec, nêu câu hỏi, sinh
`${NUMOKIT_ROOT:-docs/numokit}/plan-<slug>.md` với `> Review: PENDING`.

Làm **tuần tự**, không song song. Plan sau cần biết plan trước đụng vào đâu, và chính các bảng blast
radius này là đầu vào của bước 4.

## Bước 2 — `plan-reviewer` soát từng plan

Với mỗi plan, phóng `numokit:plan-reviewer` (song song được — các plan độc lập với nhau ở bước này).

Brief gồm: đường dẫn plan · phạm vi code · `lang`. **KHÔNG** kèm nhận định của mình về plan — nó phải
tự đọc nguồn trước khi kết luận, đó là lý do nó tồn tại.

Trích dẫn `fabricated` trong plan → **lỗi nặng nhất**. Nêu riêng ở gate, đừng để lẫn vào danh sách
chung.

## Bước 3 — Bỏ phiếu các câu hỏi còn treo

**Chỉ** cho task **còn** câu hỏi sau bước 2. Task mà `plan-reviewer` đã tìm ra đáp án cho mọi câu hỏi
thì **bỏ qua bước này** — tiết kiệm 3 agent cho task đó, và bỏ phiếu một câu đã có đáp án là tốn
token để xác nhận thứ đã biết.

Chạy theo đúng luật của `vote-issues`: ba voter **ba nguồn khác nhau**, cấm lẫn sân, không ai thấy
phiếu ai. 3/3 cùng một đáp án → coi như đã rõ. Dưới 3 → raise.

**Ba loại luôn raise dù 3/3** vẫn nguyên: quyết định nghiệp vụ của khách · dữ liệu/bảo mật/không hoàn
tác được · hành vi trông như bug. Lệnh này **không** được dùng đồng thuận để tự chốt thay khách rồi
code theo.

Câu hỏi bị raise → ghi vào plan ở trạng thái ⚠, và **implementer sẽ để lại phần phụ thuộc nó**, không
đoán.

## Bước 4 — Dò xung đột giữa các task

Đây là bước dễ bỏ mà bỏ thì hỏng âm thầm. Lấy bảng blast radius của N plan, so với nhau:

| Mức | Dấu hiệu | Xử lý |
|---|---|---|
| **Chồng nặng** | sửa cùng **file**, cùng **symbol**, cùng **schema/migration**, cùng **API công khai** | **xếp tầng** — chạy tuần tự |
| **Chồng nhẹ** | chỉ đụng cùng vùng dùng chung mà **không** sửa nó (chỉ đọc/gọi) | song song, ghi cảnh báo |
| **Không chồng** | không giao nhau | song song |

Chồng nặng → nhóm task đó **chuyển sang tuần tự với nhánh xếp tầng**: task sau dựng trên nhánh task
trước, **không** dựng trên `main`.

Xếp tầng, **không** gộp một nhánh: gộp thì mất khả năng review riêng từng task, mà "mỗi task một
nhánh" là điều sư phụ cần.

> **Bẫy đã mắc thật trong chính numokit.** Nhánh xếp tầng merge vào nhánh trung gian chứ không vào
> `main`, nên tính năng không bao giờ lên `main` dù GitHub báo "merged". GitHub chỉ tự chuyển base của
> nhánh xếp tầng khi nhánh nền **bị xoá**. Vì vậy PR description của **mọi** nhánh xếp tầng phải mở
> đầu bằng cảnh báo ở bước 11 — không phải một dòng ghi chú cuối file.

Thứ tự chạy trong nhóm xếp tầng chọn theo blast radius: task **rộng nhất chạy trước**, để task hẹp
dựng trên nền đã ổn định.

## Bước 5 — 🚦 GATE

**DỪNG. Không sửa một dòng code nào.** Trình cho sư phụ, gọn, trong một lượt:

1. **N plan** — đường dẫn từng `plan-<slug>.md`
2. **Kết quả `plan-reviewer`** từng plan — số trích dẫn khớp / sai / **bịa**, blast radius plan bỏ sót
3. **Câu hỏi còn treo** — cái nào bỏ phiếu đã chốt, cái nào **raise** (và raise thuộc luồng *hỏi nội
   bộ* hay *hỏi khách*)
4. **Bản đồ xung đột** — task nào chạy song song, nhóm nào **xếp tầng** và **thứ tự merge**
5. **Tên nhánh dự kiến** từng task
6. **Chi phí lượt 2** — số agent dự kiến

Rồi nói rõ việc sư phụ cần làm: đọc plan, sửa nếu cần, đổi `> Review: PENDING` → `> Review: APPROVED`
ở **mọi** plan muốn chạy, **xoá** plan của task muốn rút khỏi lô, rồi gọi lại `/numokit:batch`.

Lượt 2 bắt đầu bằng việc **đọc lại** từng plan để lấy bản sư phụ đã sửa. Plan có thể đã khác lúc sinh
ra — dùng bản trong bộ nhớ là code theo một kế hoạch không ai duyệt.

## Bước 6 — Dựng worktree và nhánh

Với mỗi task đã duyệt, nền `main` (hoặc nhánh task trước nếu xếp tầng):

```bash
git worktree add -b <nhánh> "<thư-mục-worktree>/<slug>" <nền>
```

`<thư-mục-worktree>` mặc định `${NUMOKIT_WORKTREES:-<repo>/../.numokit-worktrees}` — **ngoài** repo,
để git không coi nó là file của repo.

Lệnh lỗi (nhánh đã có, thư mục không rỗng, repo đang dở merge/rebase) → **DỪNG task đó**, không chữa
bằng `-f`, báo sư phụ. Không bao giờ `git worktree add -f` và không bao giờ ghi đè nhánh đang có.

## Bước 7 — Fan-out: N implementer song song

Phóng một `numokit:task-implementer` cho **mỗi** task, **song song** (nhóm xếp tầng thì tuần tự theo
thứ tự bước 4).

Brief mỗi implementer gồm **đúng**:

- đường dẫn **worktree của nó** — nơi duy nhất nó được ghi
- **tên nhánh** đã tạo sẵn
- **đường dẫn tuyệt đối tới plan đã duyệt** — plan nằm ở repo chính, **chưa commit**, nên
  **worktree không thấy nó**. Phải đưa đường dẫn tuyệt đối, không đưa đường dẫn tương đối.
- đáp án **đã chốt** từ bỏ phiếu, và danh sách câu hỏi **bị raise** (để nó **để lại**, không đoán)
- nhánh nền
- `lang`

**KHÔNG** kèm: plan của task khác, đường dẫn worktree của task khác, kết quả của implementer khác.

## Bước 8 — Peer review từng nhánh

Xong một task thì phóng ngay `numokit:requirement-reviewer` cho nhánh đó — **không** chờ các task
khác xong. Task nào xong trước thì review trước.

Brief gồm: **danh sách yêu cầu của task** (từ plan) · diff của nhánh · `lang`. **KHÔNG** kèm báo cáo
của implementer, **không** kèm nhận định của mình. Reviewer phải đọc diff bằng mắt mình — một brief
mang theo kết luận thì nó chỉ còn xác nhận kết luận đó.

Reviewer là **read-only**: nó không sửa thứ nó review.

## Bước 9 — Fix đúng một vòng

Đưa phát hiện của reviewer về **chính implementer của task đó** (giữ ngữ cảnh, không phóng agent mới),
chỉ những mục **thuộc phạm vi plan**.

**Một vòng, không review lại.** Còn lại ghi vào PR description ở mục *Chưa xử lý*. Vòng thứ hai nhân
đôi chi phí mà hiệu quả giảm mạnh, và có những thứ chỉ sư phụ quyết được.

Phát hiện **ngoài** phạm vi plan → **không** fix. Ghi vào *Ngoài phạm vi* của PR description. Đó là
task mới, không phải phần thêm vào task này.

## Bước 10 — Kiểm trước khi giao

Trong worktree của từng task, theo thứ tự, dừng ở lỗi đầu tiên:

1. build
2. lint / format
3. type-check
4. **test của vùng vừa sửa**

Không có lệnh tương ứng trong repo → ghi `không có lệnh`, **không** bịa ra một lệnh.

**Đỏ → vẫn giao nhánh, nhưng đánh dấu rõ 🔴 ở bảng tổng kết và ở đầu PR description**, kèm output
thật. Xoá nhánh đỏ là xoá công việc; giấu nhánh đỏ là báo cáo sai.

**Full suite KHÔNG chạy.** Mọi báo cáo phải ghi rõ điều đó.

## Bước 11 — PR description từng task

Sinh `${NUMOKIT_ROOT:-docs/numokit}/pr-<slug>.md`:

```
# <tiêu đề task>

<CẢNH BÁO XẾP TẦNG — chỉ khi có, và phải ở ngay đây:>
> ⚠ Nhánh này dựng trên `<nhánh nền>`, KHÔNG dựng trên `main`.
> Merge `<nhánh nền>` trước. GitHub chỉ tự chuyển base của nhánh này khi
> nhánh nền bị xoá — merge xong mà không xoá thì nhánh này vẫn trỏ sai.

## Nhánh
`<nhánh>` ← `<nền>`

## Làm gì
<2–4 câu: thay đổi gì, vì sao>

## Thay đổi
| File | Làm gì |

## Yêu cầu ↔ hiện thực
| Yêu cầu (plan) | Verdict | Dẫn chứng |

## Peer review
<khớp / lệch / đã fix trong một vòng>

## Đã kiểm
| Bước | Kết quả | Lệnh |
| build | xanh | <lệnh thật> |
| test vùng đụng tới | xanh | <lệnh thật> |

## CHƯA kiểm
- **Full suite — chưa chạy.** Chạy: `<lệnh full suite của repo>`
- <phần khác chưa kiểm>

## Chưa xử lý
<phát hiện của reviewer không fix trong vòng một>

## Ngoài phạm vi
<thấy mà không sửa — file:line>

> Review: PENDING
```

Luật #12 vẫn áp: không dấu ngày, không tên khách, không số hợp đồng, không ghi chú quyết định của
khách. Mỗi citation mang hậu tố `[graph]` hoặc `[grep]`.

## Bước 12 — Dọn worktree, giao nhánh

Worktree đã commit hết → `git worktree remove "<đường dẫn>"`. Nhánh **vẫn còn** trong repo chính vì
dùng chung `.git` — đó là mục đích.

Worktree còn thay đổi **chưa commit** → **KHÔNG xoá**, không `--force`. Báo đường dẫn để sư phụ tự
xem. Xoá bằng `--force` là xoá code chưa ai nhìn.

Bảng tổng kết cuối, theo `lang`:

| Task | Nhánh | Nền | Trạng thái | Kiểm | PR desc |
|---|---|---|---|---|---|
| <slug> | `feat/<slug>` | `main` | xong | 🟢 | `pr-<slug>.md` |
| <slug> | `fix/<slug>` | `feat/<khác>` ⚠ xếp tầng | xong một phần | 🔴 build đỏ | `pr-<slug>.md` |

Kèm **thứ tự merge** nếu có nhánh xếp tầng, và lệnh sư phụ cần chạy cho từng nhánh:

```bash
git checkout <nhánh> && <lệnh full suite của repo>
```

Nói thẳng một câu cuối: **3 task song song không nhanh gấp 3** — bước 1 tuần tự, và gate chờ người.
Lợi ích thật là nhận **3 nhánh đã review và đã build được** trong một lượt, không phải chạy 3 lượt.

## Đầu ra

- `plan-<slug>.md` × N (lượt 1, `> Review: PENDING`)
- `vote-<slug>.md` nếu có bỏ phiếu
- **nhánh git thật** × N trong repo chính, checkout được ngay, **không push**
- `pr-<slug>.md` × N (`> Review: PENDING`) — **file**, không phải PR đã mở
- bảng tổng kết kèm thứ tự merge và phần **chưa kiểm**

Không merge, không push, không mở PR, không chạy full suite.
