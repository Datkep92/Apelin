# 00 Project Status Log

> Log làm việc để người tiếp theo biết “đang ở đâu”. Cập nhật mỗi buổi làm việc.

## Last update
- Cập nhật theo `CA_NHAN_HOA.md` §9 và handoff `active` (ghi ngày 30/11/2026).
- Branch: `main`
- State: máy đang chạy **0.4.109 / build 296**; giữ nguyên, chưa cài lại.

## Current active task
- Sửa nút Thử báo đỏ sai. Bản `0.4.110` (`c93203c`) bị CI `46254011821` đỏ ở Host tests: lỗi 500 tạm vẫn trả `unavailable`. Gốc: hàm tiện ích `complete` ném lỗi bọc trước khi chính sách thử lại thấy `providerFailure`, nên lỗi tạm không được thử lại.
- Đã sửa, bump **0.4.111 / build 295** (`ce39b9d`, tài liệu `bd22de5`), đã đẩy CI. **Kết quả CI chưa có** — không nói là xanh.
- Kiểm được: `git diff --check`, cổng cú pháp Swift, đối chiếu mã thư viện xác nhận lỗi 500 thuộc nhóm server có thể thử lại.

## Next likely step
- Theo dõi CI 0.4.111: đỏ thì đọc log job lỗi, sửa gốc rồi bump/push ngay; xanh cả ba job thì tag `v0.4.111`, đối chiếu `SHA256SUMS`, cài rồi nhờ Sếp bấm Thử một model đang dùng.
- **Không tag/cài trước khi CI xanh.** Chưa kiểm chứng: kết quả CI, gọi endpoint thật, bấm nút trên màn hình.

Nguồn chi tiết: `../../CA_NHAN_HOA.md` §9 (đọc từ dòng `## 9.`) và handoff `active` — không chép lịch sử vào đây.

## History index
- Personalization registry: `../../CA_NHAN_HOA.md` §6.
- Project docs: `README.md`.
- Architecture: `../../ARCHITECTURE.md`.
