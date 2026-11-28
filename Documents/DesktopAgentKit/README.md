# Mang bộ làm việc Apelin sang desktop

**Khả thi: có.** Nhưng mang theo, không sao chép nguyên xi: skill và `AGENTS.md` là văn bản dùng chung, còn bộ nhớ trong ứng dụng Apelin là cơ chế riêng, phải thay bằng file.

Repo này vốn là dự án iOS; chạy chính app Apelin trên desktop là không khả thi. Cái dùng được ở desktop là bộ thói quen làm việc.

## Cái nào mang sang được

| Thành phần | Cách mang | Ghi chú |
|---|---|---|
| Skill | Copy nguyên thư mục `SKILL.md` (có frontmatter `name`, `description`) | Cả 3 agent đọc cùng chuẩn này |
| `AGENTS.md` | Đặt ở gốc repo; dùng bản rút gọn, chỉ trỏ tới skill và tài liệu | Bản đầy trong repo ~300 KB, quá tải cho desktop |
| `MEMORY.md`, `HANDOFF.md` | File markdown trong repo, `AGENTS.md` bắt đọc đầu phiên / cập nhật cuối phiên | Thay cho bộ nhớ 32 KB của Apelin |
| Lệnh `/tieptuc` | Thay bằng đọc `HANDOFF.md` | Desktop không có lệnh riêng của Apelin |
| Thiết bị, màn hình, build iOS | Không mang | Chỉ có trên iPhone |

Nguyên tắc quan trọng nhất: **quy làm việc chỉ có một chỗ** — skill `sep-working-rules`. `AGENTS.md` và `MEMORY.md` chỉ trỏ tới đó, không chép lại. Desktop cũng vậy.

## Ba mục tiêu

- [Codex](codex.md) — skills ở `.agents/skills/`; `AGENTS.md` ở `~/.codex/` và gốc repo.
- [OpenCode](opencode.md) — skills ở `.opencode/skills/`; `AGENTS.md` ở `~/.config/opencode/` và gốc repo.
- [DeepSeek Harness](deepseek-harness.md) — skills ở `.dsh/skills/`; `AGENTS.md` ở `~/.dsh/` và gốc repo.

## Bộ nhớ: làm thay vì mang

Apelin lưu nhớ qua công cụ riêng (tối đa 64 bản ghi / 32 KB). Desktop không có công cụ đó, nên dùng:

- `MEMORY.md` — sự thật ổn định: sở thích, quyết định, nơi chứa quy tắc. Ngắn gọn.
- `HANDOFF.md` — việc đang làm: đầu việc, bước kế tiếp, cái chưa thử. Cập nhật sau mỗi mốc.

Có sẵn bản mẫu: `MEMORY.template.md`. Có thể chuyển file `memories.json` từ `apelin-memory-skills-2026-11-25.zip` sang hai file trên bằng `make-memory-md.py`. Dữ liệu chuyển sang là bản chụp thời điểm đó, phải rà lại trước khi dùng — bản ghi cũ có thể đã hết hạn.

## Đồng bộ hai máy

Không tự đồng bộ. Giữ bộ này trong một repo git riêng, kéo về desktop khi cần; trên iPhone dùng file zip export. Sau mỗi phiên làm việc, cập nhật `HANDOFF.md` rồi commit — đó là cách hai máy không lệch nhau.

## Kiểm tra nhanh sau khi cài

Hỏi agent: "đọc AGENTS.md, liệt kê skill đang thấy và tóm tắt MEMORY.md". Phải thấy `sep-working-rules` trong danh sách skill và thấy nội dung `MEMORY.md`. Nếu chỉ thấy skill mà không thấy nhớ, thiếu phần khai báo trong `AGENTS.md`.
