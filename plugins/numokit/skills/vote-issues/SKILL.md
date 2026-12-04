---
name: vote-issues
description: Open a vote on the unresolved issues in a project — three independent subagents each judge every issue from a DIFFERENT source (requirement documents, implementation and history, plan and scope context) and vote. Unanimous 3/3 on the same answer accepts the issue as settled with all three citations; anything less is raised for a human to settle internally or to ask the customer. A business decision, a destructive change or a suspected bug is always raised, even at 3/3. Read-only. Use via /numokit:vote [nguồn vấn đề].
license: MIT
---

# Vote — bỏ phiếu các vấn đề chưa rõ

Mục tiêu: một đống **vấn đề chưa rõ** (câu hỏi treo, lệch spec chưa phân xử, điểm mơ hồ) thường nằm chờ
rất lâu, vì mỗi cái đòi người đi tra tài liệu và code. Lệnh này cho **ba agent tra song song từ ba nguồn
khác nhau** rồi bỏ phiếu: cái nào cả ba cùng tìm ra **cùng một đáp án** thì coi như đã rõ; cái nào không
thì đưa lên người, **kèm sẵn mọi thứ ba agent đã tìm được** để người quyết nhanh.

> **CHỈ ĐỌC.** Không sửa code, không sửa tài liệu, không tự chốt quyết định nghiệp vụ.

## Hai điều quyết định lệnh này có giá trị hay không — đọc trước

### 1. Ba agent phải tra NGUỒN KHÁC NHAU, nếu không phiếu vô nghĩa

Ba agent cùng prompt, cùng nguồn sẽ **sai giống nhau**. Khi đó "3/3 đồng thuận" không chứng minh gì cả
— nó chỉ chứng minh ba bản sao của một lỗi. Vì vậy ba voter bị **chia nguồn và cấm lẫn sân**:

| Voter | Nguồn | Câu hỏi nó trả lời | Bị cấm |
|---|---|---|---|
| `issue-voter-spec` | tài liệu yêu cầu, plan đã duyệt, tài liệu khách | *"đã có ai quy định chưa?"* | **không mở file nguồn** |
| `issue-voter-code` | source, test, `git log`, PR cũ, migration | *"hiện làm gì? từng được quyết chưa?"* | **không mở spec** |
| `plan-reviewer` | plan, phạm vi, lệch spec, `open-questions.md` | *"trong ngữ cảnh kế hoạch thì vấn đề này đã được chốt chưa?"* | — |

Sự mù của mỗi voter với nguồn của voter khác **chính là** thứ làm phiếu có giá trị. Đừng "giúp" chúng
bằng cách nhồi thêm ngữ cảnh ngoài phần việc của chúng.

### 2. Đồng thuận KHÔNG thay được quyền quyết của người

Ba agent **không có quyền** quyết thay khách hàng. Dù 3/3, các loại sau **luôn** phải đưa lên người:

- **Quyết định nghiệp vụ của khách** — giá, quy tắc tính, luồng nghiệp vụ, điều khoản
  (`business_decision: true`)
- **Dữ liệu / bảo mật / không hoàn tác được** — xoá dữ liệu, tắt xác thực, bỏ kiểm tra quyền, migration
  phá dữ liệu
- **Hành vi hiện tại trông như bug** (`looks_like_bug: true`) — ba agent đồng thuận rằng "code đang làm
  X" không biến X thành đúng

> Nếu bỏ chặn này, lệnh trở thành cách để agent tự chốt thay khách bằng cách gọi đó là "đồng thuận".
> Đó đúng là thứ numokit tồn tại để ngăn.

## Luật cứng

1. **Ba nguồn khác nhau** (xem trên). Brief của mỗi voter chỉ chứa **vấn đề + nguồn của riêng nó**.
2. **KHÔNG mồi.** Brief không chứa phỏng đoán đáp án, không chứa phiếu của voter khác, không chứa kết
   luận của chính mình. Ba voter chạy **song song**, không ai thấy phiếu ai.
3. **Đồng thuận phải là CÙNG MỘT ĐÁP ÁN**, không phải cùng nói "có đáp án". Ba đáp án khác nhau = bất
   đồng, dù cả ba đều tìm được.
4. **Dưới 3 phiếu → raise.** Không làm tròn, không "2/3 là đủ rồi".
5. **Ba loại luôn raise dù 3/3** (xem trên).
6. **KHÔNG tự phân xử khi các voter mâu thuẫn.** Trình bày từng phía kèm dẫn chứng; người quyết.
7. **Không sửa gì.** Kết quả là báo cáo, không phải phiên sửa tài liệu hay code.

## Bước 0 — Thu thập vấn đề

Arg = nguồn vấn đề. Không có arg → tìm theo thứ tự, gộp tất cả tìm được:

| Nguồn | Lấy gì |
|---|---|
| `${NUMOKIT_ROOT:-docs/numokit}/open-questions.md` | toàn bộ mục |
| `plan-*.md` | mục **Câu hỏi** còn ở ❓ hoặc ⚠ (bỏ qua ✅ — đã có đáp án) |
| `spec-drift.md` | dòng **Cần phân xử** |
| `pr-feedback-*.md` | mục **Cần làm rõ** / **Cần user quyết** |
| user dán trực tiếp | nguyên văn |

Không tìm được vấn đề nào → báo "không có vấn đề nào đang chờ", DỪNG.

**Tách vấn đề gộp.** Một mục chứa nhiều câu hỏi → tách thành nhiều vấn đề; gộp lại sẽ ra phiếu nửa vời.

Quá nhiều vấn đề (vd > 15) → hỏi user chọn nhóm ưu tiên. Bỏ phiếu 50 vấn đề một lượt sinh báo cáo
không ai đọc, và tốn gấp ba token mỗi vấn đề.

## Bước 1 — Mở cuộc bỏ phiếu

Với **mỗi** vấn đề, phóng **ba** agent (Agent tool), **song song**:

- `numokit:issue-voter-spec`
- `numokit:issue-voter-code`
- `numokit:plan-reviewer` — brief ở chế độ bỏ phiếu: *xét một vấn đề cụ thể trong ngữ cảnh plan/phạm
  vi/lệch spec*, kèm đường dẫn plan và `open-questions.md`

Brief mỗi voter gồm **đúng**: nguyên văn vấn đề · nguồn thuộc phần việc của nó · `lang`.
**KHÔNG** kèm: phỏng đoán, phiếu của voter khác, nhận định của mình.

Nền không có Agent tool (Cursor…) → **không bỏ phiếu được**. Nói rõ, và **tuyệt đối không tự đóng ba
vai** — một agent tự trả lời ba lần vẫn là một nguồn, gọi đó là đồng thuận là tự lừa mình. Khi đó:
DỪNG, báo user chạy trên nền có subagent.

## Bước 2 — Kiểm phiếu

Với mỗi vấn đề, đặt ba phiếu cạnh nhau. **So nội dung đáp án, không so nhãn verdict.**

| Tình huống | Kết quả | Xử lý |
|---|---|---|
| 3/3 `có đáp án` + **cùng một đáp án** | ✅ **Đồng thuận** | ghi đáp án + **cả ba trích dẫn** (một từ mỗi nguồn) |
| 3/3 `có đáp án` nhưng **đáp án khác nhau** | 🔀 **Mâu thuẫn** | raise — nêu rõ từng phía nói gì, kèm dẫn chứng |
| 2/3 có đáp án | ⚖ **Thiếu phiếu** | raise — nêu ai không tìm được và **đã tìm ở đâu** |
| 1/3 hoặc 0/3 | ❓ **Không có nguồn** | raise — **loại này thường phải hỏi khách** |
| Có `business_decision` hoặc `looks_like_bug` hoặc chạm dữ liệu/bảo mật | 🛑 **Luôn raise** | raise **dù 3/3** |

Voter trả `ngoài phạm vi của tôi` → **không tính là phiếu chống**, nhưng cũng **không tính là đồng
thuận**: vấn đề đó chỉ còn 2 nguồn khả dụng, nên tối đa là ⚖ **Thiếu phiếu**. Nói rõ trong báo cáo.

## Bước 3 — Phân luồng việc raise: hỏi nội bộ hay hỏi khách?

Đây là phần giúp người đỡ mất thời gian nhất — **đừng gộp hai loại này lại**:

| Loại | Dấu hiệu | Đưa cho ai |
|---|---|---|
| **Hỏi review nội bộ** | các voter **tìm thấy** nhưng mâu thuẫn; tài liệu tự mâu thuẫn; code không nhất quán; nghi bug | **dev lead / BA** — có đủ dữ kiện trong nhà để phân xử |
| **Hỏi khách hàng** | **không nguồn nào** quy định; là quyết định nghiệp vụ; tài liệu không bao giờ nói tới | **khách** — không ai trong nhà có quyền quyết |

Không chắc một vấn đề thuộc luồng nào → xếp **hỏi khách** và nói rõ là chưa chắc. Hỏi khách một câu
thừa còn nhẹ hơn tự quyết thay khách một câu.

Với nhóm **hỏi khách**, soạn sẵn câu hỏi ở dạng **đưa được cho khách ngay**: ngắn, một câu hỏi một ý,
nêu rõ vì sao cần hỏi và hệ quả của mỗi lựa chọn nếu biết. Chưa dịch sang en/jp ở đây — muốn gửi khách
thì dùng `/numokit:review-pr` hoặc `/numokit:feedback` (hai lệnh đó lo phần song ngữ và giọng văn).

## Bước 4 — Sinh `vote-<slug>.md`

Trong `${NUMOKIT_ROOT:-docs/numokit}/`:

```
# Vote: <phạm vi / nguồn vấn đề>

## Tổng quan
N vấn đề — X đồng thuận / Y mâu thuẫn / Z thiếu phiếu / W không có nguồn
Luôn raise dù đồng thuận: V vấn đề

## Đồng thuận 3/3            (coi như đã rõ)
| Vấn đề | Đáp án | spec | code | plan |
|---|---|---|---|---|
| <...> | <đáp án> | [SRS §4.2] | app/report.ts:88 [graph] | plan-xxx.md → Trong phạm vi |

## Cần hỏi review nội bộ
| Vấn đề | spec nói | code nói | plan nói | Vì sao chưa quyết được |

## Cần hỏi khách hàng
| Vấn đề | Đã tìm ở đâu | Câu hỏi đề xuất gửi khách |

## Luôn raise dù 3/3
| Vấn đề | Lý do (nghiệp vụ / dữ liệu-bảo mật / nghi bug) | Ba voter nói gì |

## Ghi chú
- Voter trả "ngoài phạm vi": <vấn đề nào, voter nào>
- Vùng cần xác minh (ranh giới động): <...>
> Review: PENDING
```

Mỗi citation mang hậu tố `[graph]` hoặc `[grep]` (luật #13). KHÔNG thêm dấu ngày, tên khách, số hợp
đồng hay ghi chú quyết định của khách.

## Bước 5 — Bàn giao

Tóm tắt theo `lang`: bao nhiêu vấn đề **đã rõ** (người không cần làm gì), bao nhiêu **cần hỏi nội bộ**,
bao nhiêu **cần hỏi khách**, và **mọi mục 🛑 luôn raise**.

Nói thẳng một câu: **đồng thuận 3/3 là rủi ro thấp hơn, KHÔNG phải bảo đảm.** Ba agent vẫn có thể cùng
bỏ sót một tài liệu không ai index, hay một nhánh code không ai đọc.

Sau đó:
- Đồng thuận → ghi đáp án vào `open-questions.md` (mục đã giải quyết) hoặc cập nhật ❓ → ✅ trong plan
- Hỏi nội bộ → đưa dev lead/BA
- Hỏi khách → gửi qua `/numokit:review-pr` hoặc `/numokit:feedback` nếu đi theo PR

## Đầu ra
`vote-<slug>.md` (`> Review: PENDING`): nhóm đồng thuận kèm ba trích dẫn, nhóm hỏi nội bộ, nhóm hỏi
khách kèm câu hỏi soạn sẵn, và nhóm luôn raise. Không sửa code, không sửa tài liệu.
