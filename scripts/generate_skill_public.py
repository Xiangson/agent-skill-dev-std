# =========================================
# generate_skill_public.py
# =========================================
# Author: YSir
# Version: 0.0.1
# Date: 2026-08-18
# Copyright: Copyright (c) 2026 YSir. All rights reserved.
# License: GNU AGPLv3
# 作者: YSir
# 版本: 0.0.1
# 日期: 2026-08-18
# 版权: Copyright (c) 2026 YSir. All rights reserved.
# 许可: GNU AGPLv3
# =========================================
# 用途 / Purpose:
#   从 SKILL.md 生成对外发布版的 SKILL_PUBLIC.md。
#   默认剥离以下内容（可通过 --keep-* 参数保留）：
#     1. YAML frontmatter 中的敏感字段（allowed-tools 内部列表等）
#     2. 固化锁定声明章节（FROZEN SKILL — DO NOT MODIFY）
#     3. 内部维护者视角的元信息注释
#     4. 私有的 allowed-tools 完整列表（替换为占位说明）
#   适用于: GitHub Release 附件、对外交付第三方、公开下载场景。
#
# 调用方式:
#   python scripts/generate_skill_public.py
#   python scripts/generate_skill_public.py --input ./SKILL.md --output ./SKILL_PUBLIC.md
#   python scripts/generate_skill_public.py --keep-frozen-declaration
#
# 固化锁定声明:
#   本脚本头部元信息、剥离规则、退出码约定已纳入固化范围。
#   非经 YSir 显式授权，严禁修改剥离逻辑与默认参数。
# =========================================

import argparse
import os
import re
import sys
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path


@dataclass
class GeneratorConfig:
    """生成器配置 - 参数化可调范围（固化边界内）"""
    input_path: Path
    output_path: Path
    keep_frozen_declaration: bool = False
    keep_allowed_tools: bool = False
    encoding: str = "utf-8"
    eol: str = "\n"


FRONTMATTER_PATTERN = re.compile(r"^---\s*$(.*?)^---\s*$", re.MULTILINE | re.DOTALL)
FROZEN_DECLARATION_PATTERN = re.compile(
    r"#\s*⛔\s*固化锁定声明.*?(?=\n---\n|\Z)",
    re.MULTILINE | re.DOTALL,
)
FROZEN_LINE_PATTERN = re.compile(r".*FROZEN.*DO NOT MODIFY.*", re.IGNORECASE)


def read_file(path: Path, encoding: str) -> str:
    """读取文件，不存在则抛出明确错误"""
    if not path.exists():
        raise FileNotFoundError(f"[ERROR] 输入文件不存在: {path.resolve()}")
    return path.read_text(encoding=encoding)


def write_file(path: Path, content: str, encoding: str, eol: str) -> None:
    """写入输出文件，自动创建目录"""
    path.parent.mkdir(parents=True, exist_ok=True)
    normalized = content.replace("\r\n", "\n").replace("\r", "\n")
    if eol == "\r\n":
        normalized = normalized.replace("\n", "\r\n")
    path.write_text(normalized, encoding=encoding, newline="")


def parse_frontmatter(content: str):
    """解析 YAML frontmatter，返回 (frontmatter_str, body_str)"""
    match = FRONTMATTER_PATTERN.match(content)
    if not match:
        return "", content
    full_match = match.group(0)
    body = content[len(full_match):].lstrip("\n")
    return match.group(1).strip(), body


def sanitize_frontmatter(
    fm_text: str,
    keep_allowed_tools: bool,
) -> str:
    """清洗 frontmatter: 剥离敏感字段，保留公开字段"""
    if not fm_text:
        return ""

    lines: list[str] = fm_text.splitlines()
    sanitized_lines: list[str] = []
    skip_block = False

    public_keys = {
        "name", "description", "version", "frozen", "frozen_date",
        "frozen_by", "author", "date", "copyright", "license",
        "repo_slug", "github_owner", "github_repo",
        "deployment_method", "workbuddy_skill_root",
        "main_tag", "diagram_profile",
    }

    for raw_line in lines:
        line = raw_line.rstrip()
        stripped = line.strip()

        # 处理 allowed-tools 特殊字段
        if stripped.lower().startswith("allowed-tools:"):
            if keep_allowed_tools:
                sanitized_lines.append(line)
            else:
                sanitized_lines.append(
                    "# allowed-tools: (已在公开版中剥离 — 如需要完整工具列表，"
                    "请联系版权持有人获取授权版 SKILL.md)"
                )
            # 如果是多行列表（以 - 开头），继续处理下一行
            continue

        # 检测 frontmatter 的 KEY: VALUE
        key_match = re.match(r"^([a-zA-Z0-9_-]+)\s*:", stripped)
        if key_match:
            key_name = key_match.group(1).lower()
            if key_name in public_keys:
                sanitized_lines.append(line)
                skip_block = False
            else:
                # 非公开 key: 注释掉（含可能的多行值）
                sanitized_lines.append(f"# {stripped}  # (非公开字段，已剥离)")
                skip_block = True
            continue

        # 处理多行值（以缩进或 - 开头，属于上一 key 的续行）
        if skip_block and (stripped.startswith("-") or stripped.startswith(" ") or stripped.startswith("\t")):
            sanitized_lines.append(f"# {stripped}  # (非公开字段续行，已剥离)")
            continue

        sanitized_lines.append(line)

    return "\n".join(sanitized_lines)


def remove_frozen_declaration(
    body: str,
    keep: bool,
) -> str:
    """从正文中剥离固化锁定声明章节"""
    if keep:
        return body
    result = FROZEN_DECLARATION_PATTERN.sub("", body)
    # 清理可能留下的空行堆积
    result = re.sub(r"\n{4,}", "\n\n\n", result)
    return result.strip() + "\n"


def append_public_notice(
    body: str,
    version: str,
    generated_at: str,
) -> str:
    """在公开版末尾追加生成声明"""
    notice = f"""

---

## ℹ️ 关于本文档（公开版 / Public Edition）

- **生成时间**: {generated_at}
- **源文件版本**: v{version}
- **生成器版本**: v0.0.1
- **生成器作者**: YSir
- **版权声明**: Copyright (c) 2026 YSir. All rights reserved.
- **许可说明**: 本公开版文档在 GNU AGPLv3 许可下分发。如需完整工具列表、内部维护说明或商业授权，请联系版权持有人。
- **差异提示**: 本文件由 `scripts/generate_skill_public.py` 从 `SKILL.md` 自动生成。与内部版相比，已剥离:
  1. YAML frontmatter 中的 `allowed-tools` 完整列表
  2. 固化锁定声明（FROZEN SKILL — DO NOT MODIFY）章节
  3. 其他非公开字段与内部维护者注释
- **权威性说明**: 如与 `SKILL.md`（内部版）存在歧义，以内部版为准。

"""
    return body.rstrip() + notice


def detect_version(fm_text: str) -> str:
    """从 frontmatter 中提取版本号，找不到则返回 unknown"""
    m = re.search(r"^version\s*:\s*([^\s#]+)", fm_text, re.MULTILINE)
    if m:
        return m.group(1).strip('"').strip("'")
    return "unknown"


def run(cfg: GeneratorConfig) -> int:
    """主执行流程，返回退出码（0=成功，非0=失败）"""
    print(f"[INFO] SKILL_PUBLIC 生成器启动 v0.0.1")
    print(f"[INFO]   输入 : {cfg.input_path.resolve()}")
    print(f"[INFO]   输出 : {cfg.output_path.resolve()}")
    print(f"[INFO]   保留固化声明: {cfg.keep_frozen_declaration}")
    print(f"[INFO]   保留工具列表: {cfg.keep_allowed_tools}")

    try:
        raw_content = read_file(cfg.input_path, cfg.encoding)
    except FileNotFoundError as e:
        print(str(e))
        return 2

    fm_text, body_text = parse_frontmatter(raw_content)
    version = detect_version(fm_text)

    sanitized_fm = sanitize_frontmatter(fm_text, cfg.keep_allowed_tools)
    cleaned_body = remove_frozen_declaration(body_text, cfg.keep_frozen_declaration)
    final_body = append_public_notice(
        cleaned_body,
        version,
        datetime.now().strftime("%Y-%m-%d %H:%M:%S"),
    )

    # 组装最终内容
    parts = []
    if sanitized_fm:
        parts.append("---")
        parts.append(sanitized_fm)
        parts.append("---")
        parts.append("")
    parts.append(final_body)

    final_content = "\n".join(parts)
    write_file(cfg.output_path, final_content, cfg.encoding, cfg.eol)

    size_kb = cfg.output_path.stat().st_size / 1024.0
    print(f"[OK]   SKILL_PUBLIC.md 生成成功")
    print(f"[OK]     版本      : v{version}")
    print(f"[OK]     文件大小  : {size_kb:.2f} KB")
    print(f"[OK]     写入路径  : {cfg.output_path.resolve()}")
    return 0


def build_arg_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="generate_skill_public.py",
        description="从 SKILL.md 生成对外公开版 SKILL_PUBLIC.md（剥离敏感与固化声明）",
    )
    p.add_argument(
        "--input", "-i",
        type=Path,
        default=Path("./SKILL.md"),
        help="输入 SKILL.md 路径 (默认: ./SKILL.md)",
    )
    p.add_argument(
        "--output", "-o",
        type=Path,
        default=Path("./SKILL_PUBLIC.md"),
        help="输出 SKILL_PUBLIC.md 路径 (默认: ./SKILL_PUBLIC.md)",
    )
    p.add_argument(
        "--keep-frozen-declaration",
        action="store_true",
        help="保留固化锁定声明章节（默认剥离）",
    )
    p.add_argument(
        "--keep-allowed-tools",
        action="store_true",
        help="保留 allowed-tools 完整列表（默认剥离并替换为占位说明）",
    )
    p.add_argument(
        "--encoding",
        default="utf-8",
        help="文件读写编码 (默认: utf-8)",
    )
    p.add_argument(
        "--crlf",
        action="store_true",
        help="输出使用 CRLF 换行（默认 LF）",
    )
    return p


def main() -> int:
    parser = build_arg_parser()
    args = parser.parse_args()
    cfg = GeneratorConfig(
        input_path=args.input.resolve() if not args.input.is_absolute() else args.input,
        output_path=args.output.resolve() if not args.output.is_absolute() else args.output,
        keep_frozen_declaration=args.keep_frozen_declaration,
        keep_allowed_tools=args.keep_allowed_tools,
        encoding=args.encoding,
        eol="\r\n" if args.crlf else "\n",
    )
    # 相对路径转绝对时，以脚本所在项目根为基准
    if not cfg.input_path.is_absolute():
        project_root = Path(__file__).resolve().parent.parent
        cfg.input_path = (project_root / args.input).resolve()
    if not cfg.output_path.is_absolute():
        project_root = Path(__file__).resolve().parent.parent
        cfg.output_path = (project_root / args.output).resolve()
    return run(cfg)


if __name__ == "__main__":
    sys.exit(main())
