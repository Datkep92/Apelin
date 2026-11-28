# OpenCode CLI / desktop

Đường dẫn theo tài liệu chính thức của OpenCode (`skills`, `instructions`).

## Skill

Mỗi skill là `<id>/SKILL.md`, frontmatter `name` và `description` (bắt buộc).

| Phạm vi | Đường dẫn |
|---|---|
| Repo | `.opencode/skills/<id>/SKILL.md` |
| Tương thích repo | `.claude/skills/`, `.agents/skills/` |
| Toàn cục | `~/.config/opencode/skills/`, `~/.claude/skills/`, `~/.agents/skills/` |

OpenCode tìm từ thư mục hiện tại lên tới gốc filesystem, bỏ qua thư mục ẩn và `node_modules`, dừng sau 6 cấp. Có thể khai thêm nguồn qua mảng `skills` trong config (đường dẫn local hoặc catalog HTTP).

Gọi skill bằng `@skill-id` hoặc để agent tự chọn theo `description`. Khi có nhiều skill, chỉ tên và mô tả được nạp ban đầu; nội dung đầy đủ chỉ đọc khi dùng.

## Hướng dẫn cố định

- Toàn cục: `~/.config/opencode/AGENTS.md`.
- Dự án: `AGENTS.md` ở gốc, áp dụng cho mọi file trong repo.
- Có thể khai thêm file chỉ dẫn qua mảng `instructions` trong config; `CLAUDE.md` cũng được chấp nhận.
- Dùng bản rút gọn, có dòng trỏ tới skill và file nhớ.

## Bộ nhớ

OpenCode không có kho nhớ riêng. Thêm vào `AGENTS.md`:

```
Đọc MEMORY.md và HANDOFF.md ở gốc repo trước khi làm việc; cập nhật HANDOFF.md sau mỗi mốc.
```

## Kiểm tra

Hỏi OpenCode: "list the skills you can use and summarize AGENTS.md". Phải thấy `sep-working-rules`. Nếu có cấu hình permissions, cho phép công cụ `skill` (`allow`) nếu agent không tự nạp được nội dung skill.
