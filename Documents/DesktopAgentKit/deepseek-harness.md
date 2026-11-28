# DeepSeek Harness (dsh)

Đường dẫn theo tài liệu chính thức trong repo `deepseek-ai/deepseek-harness`.

## Skill

Tên skill phải kebab-case (`^[a-z0-9]+(?:-[a-z0-9]+)*$`). Nhận cả dạng thư mục `<name>/SKILL.md` và file rời `<name>.md`; **không** hỗ trợ tìm `**/SKILL.md` lồng sâu. Frontmatter có `name`, `description`; có thể thêm `whenToUse`, `disable-model-invocation`, `user-invocable` (mặc định đều `true`) và `metadata`.

Thứ tự ưu tiên khi trùng tên (thấp hơn thắng):

| Rank | Nguồn | Đường dẫn |
|---|---|---|
| 100 | project-dsh | `<projectRoot>/.dsh/skills/` |
| 200 | project-agents | `<projectRoot>/.agents/skills/` |
| 300 | custom | `Config.customSkillDirs` |
| 400 | user-dsh | `<dshHome>/skills/` (mặc định `~/.dsh/skills/`) |
| 500 | user-agents | `<agentsHome>/skills/` (mặc định `~/.agents/skills/`) |
| 600 | bundled | `Config.bundledSkillDir` |

Gốc dự án là tổng gần nhất có `.git`; không có thì dùng cwd. Chọn `.dsh/skills/` cho bộ của Apelin để không đụng skill chung của các agent khác.

Agent thấy qua công cụ `skill({ name })`; danh mục ban đầu chỉ gồm tên và mô tả. Sửa nội dung `SKILL.md` có hiệu quả ở lần gọi sau.

## Hướng dẫn cố định

Plugin `dsh-agent-instructions` (có trong `dsh-base`) nạp:

1. Toàn cục: `$DSH_HOME/AGENTS.md` (~/.dsh/AGENTS.md), rồi `~/.agents/AGENTS.md`.
2. Dự án: từ gốc git xuống tới cwd, mỗi cấp đọc `AGENTS.md` / `CLAUDE.md`, cộng overlay `AGENTS.local.md` / `CLAUDE.local.md`.

Mỗi chuỗi giới hạn 65.536 byte. Tên file phải đúng chữ thường như trên; plugin không hiểu `@path` import hay `.claude/rules/`.

## Bộ nhớ

Không có kho nhớ riêng. Thêm vào `~/.dsh/AGENTS.md` hoặc `AGENTS.md` gốc repo:

```
Đọc MEMORY.md và HANDOFF.md ở gốc repo trước khi làm việc; cập nhật HANDOFF.md sau mỗi mốc.
```

## Kiểm tra

```sh
npx dsh headless "list available skills and summarize AGENTS.md"
```

Phải thấy `sep-working-rules` trong danh sách skill. Nếu profile tắt plugin chỉ dẫn, bật lại hàng `@deepseek-ai/dsh-agent-instructions` trong profile.
