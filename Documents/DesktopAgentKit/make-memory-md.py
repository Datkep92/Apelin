#!/usr/bin/env python3
"""Convert an Apelin memories.json export into MEMORY.md and HANDOFF.md.

Usage:
    unzip -p apelin-memory-skills-2026-11-25.zip export/memories.json \
      | python3 make-memory-md.py - --out /path/to/repo
"""

import argparse
import json
import sys
from pathlib import Path

MEMORY_HEADER = """# Memory

Sự thật ổn định, đọc đầu mỗi phiên. Quy làm việc chỉ có một chỗ: skill
`sep-working-rules`; file này chỉ trỏ tới đó. Không lưu mật khẩu hay token.

"""

HANDOFF_HEADER = """# Handoff

Việc đang mở, đọc đầu phiên và cập nhật sau mỗi mốc. Việc xong chuyển sang
`MEMORY.md` rồi bỏ khỏi đây. Đây là bản chuyển từ Apelin — hãy rà lại.

"""


def clean(text):
    return str(text or "").strip()


def render_memory(records):
    out = [MEMORY_HEADER]
    kept = [
        r for r in records
        if r.get("kind") != "handoff" and r.get("status") != "done"
    ]
    for r in kept:
        out.append("## " + (clean(r.get("title")) or "Untitled"))
        out.append("")
        out.append(clean(r.get("body")))
        out.append("")
    return "\n".join(out).rstrip() + "\n", len(kept)


def render_handoff(records):
    out = [HANDOFF_HEADER]
    kept = [
        r for r in records
        if r.get("kind") == "handoff" and r.get("status") != "done"
    ]
    for r in kept:
        out.append("## " + (clean(r.get("title")) or "Untitled"))
        out.append("")
        body = clean(r.get("body"))
        if body:
            out.append(body)
            out.append("")
        steps = r.get("nextSteps") or []
        if steps:
            out.append("Bước kế tiếp:")
            out.append("")
            for step in steps:
                out.append("- " + clean(step))
            out.append("")
        files = r.get("affectedFiles") or []
        if files:
            out.append("File liên quan: " + ", ".join(clean(f) for f in files))
            out.append("")
        commit = clean(r.get("commit"))
        if commit:
            out.append("Commit: " + commit)
            out.append("")
    return "\n".join(out).rstrip() + "\n", len(kept)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", help="memories.json path, or - for stdin")
    parser.add_argument("--out", default=".", help="output directory")
    args = parser.parse_args()

    if args.input == "-":
        data = json.load(sys.stdin)
    else:
        data = json.loads(Path(args.input).read_text(encoding="utf-8"))

    records = data.get("records", [])
    memory_text, memory_count = render_memory(records)
    handoff_text, handoff_count = render_handoff(records)

    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    (out / "MEMORY.md").write_text(memory_text, encoding="utf-8")
    (out / "HANDOFF.md").write_text(handoff_text, encoding="utf-8")
    print("MEMORY.md: %d records; HANDOFF.md: %d active handoffs" %
          (memory_count, handoff_count))


if __name__ == "__main__":
    main()
