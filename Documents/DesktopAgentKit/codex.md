# Codex CLI / Codex desktop

Đường dẫn theo tài liệu chính thức của OpenAI (`build-skills.md`, `agents-md.md`).

## Skill

Đặt mỗi skill thành một thư mục `<id>/SKILL.md`, có frontmatter `name` và `description`.

| Phạm vi | Đường dẫn |
|---|---|
| Repo | `$CWD/.agents/skills/` và mỗi thư mục từ cwd lên tới gốc git |
| Người dùng | `$HOME/.agents/skills/` |
| Máy | `/etc/codex/skills/` |
| Hệ thống | skill đi kèm Codex (`skill-creator`, `skill-installer`) |

**Không phải `.codex/skills/`** — `.codex/` là thư mục cấu hình, còn skill đọc từ `.agents/skills/`.

Gọi skill bằng `$skill-name` hoặc lệnh `/skills`; cũng tự gọi khi `description` khớp công việc. Codex tự nhận diện skill mới; nếu chưa hiện thì khởi động lại.

Tắt một skill mà không xóa: trong `~/.codex/config.toml`:

```toml
[[skills.config]]
path = "/path/to/skill/SKILL.md"
enabled = false
```

## Hướng dẫn cố định

| Phạm vi | Đường dẫn |
|---|---|
| Toàn cục | `~/.codex/AGENTS.md` (hoặc `AGENTS.override.md` nếu cần override tạm) |
| Dự án | `AGENTS.md` ở gốc repo, rồi từng thư mục tới cwd |
| Override | `AGENTS.override.md` trong thư mục con |

Nối từ gốc xuống cwd; file gần hơn thắng. Mặc định dừng ở 32 KiB (`project_doc_max_bytes` trong `~/.codex/config.toml`) — nên dùng bản `AGENTS.md` rút gọn, không dán bản 300 KB.

## Bộ nhớ

Codex không có kho nhớ riêng. Trong `~/.codex/AGENTS.md` hoặc `AGENTS.md` của repo, thêm một dòng:

```
Đọc MEMORY.md và HANDOFF.md ở gốc repo trước khi làm việc; cập nhật HANDOFF.md sau mỗi mốc.
```

Rồi đặt `MEMORY.md` và `HANDOFF.md` như mô tả trong `README.md`.

## Kiểm tra

```sh
codex --ask-for-approval never "Summarize the current instructions and list the skills you see."
```

Kết quả phải có `sep-working-rules` và nội dung của `MEMORY.md`. Nếu muốn audit file nào đã nạp: `codex -c log_dir=./.codex-log`, xem `.codex-log/codex-tui.log`.
