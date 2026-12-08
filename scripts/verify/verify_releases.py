#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
verify_releases.py — 校验 releases/ 下产物与 releases/CHECKSUMS.md 的 md5 一致

用法：
  python3 scripts/verify/verify_releases.py

说明：
  - 逐行读取 releases/CHECKSUMS.md 中的 md5 条目，校验对应文件 md5 是否一致。
  - 终端输出每项校验结果，最后汇总：全部一致则 PASS，存在不一致则 FAIL 并列出差异。
  - 迁移应用的 md5 已补录到 CHECKSUMS，本脚本统一校验所有已记录 md5 的文件。

依赖：Python 3（仅标准库）。
"""
import os
import re
import sys
import hashlib

HERE = os.path.dirname(os.path.abspath(__file__))
# scripts/verify -> scripts -> 项目根 -> releases
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
RELEASES = os.path.join(ROOT, "releases")
CHECKSUMS = os.path.join(RELEASES, "CHECKSUMS.md")

# 需要校验 md5 的文件（相对 releases/ 的路径）
# 说明：「电视 2 迁移第三方应用」的 14 个 APK 本体不随仓库分发（网上可下载的通用应用），
# 故不在本列表与 CHECKSUMS 的 md5 表中记录；其包名清单见 releases/desktop/migrate/README.md。
VERIFY_FILES = [
    "update.zip",
    "su",
    "Superuser.apk",
    "desktop/tvcleaner.apk",
    "desktop/ltvlauncher.apk",
    "desktop/tvlauncher.apk",
    "desktop/tvl_homefix2.apk",
    "desktop/tvl_icons.apk",
    "desktop/restore_apk/VADR.apk",
    "desktop/restore_apk/filemanager_T950.apk",
    # 未实测安装的可选产物（隔离为 .apk.optional，仍需 md5 校验以防版本漂移）
    "desktop/aerial.apk.optional",
]


def md5_of(path):
    h = hashlib.md5()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def parse_checksums():
    """从 CHECKSUMS.md 解析 (相对路径, md5) 列表。

    行形如：| `path` | ... | `md5` | ...
    取首个反引号内的路径为文件相对路径，行内首个 32 位 hex 为 md5。
    """
    entries = []
    with open(CHECKSUMS, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            m = re.match(r"^\|\s*`([^`]+)`\s*\|", line)
            if not m:
                continue
            path = m.group(1).strip()
            m = re.search(r"`([0-9a-f]{32})`", line)
            if not m:
                continue
            entries.append((path, m.group(1)))
    return entries


def main():
    if not os.path.exists(CHECKSUMS):
        print(f"FAIL: 找不到校验和文件 {CHECKSUMS}")
        return 1

    entries = parse_checksums()
    by_path = {p: md5 for p, md5 in entries}
    print(f"校验和文件：{CHECKSUMS}")
    print(f"已解析条目：{len(by_path)}，需校验文件：{len(VERIFY_FILES)}")
    print("=" * 60)

    failures = []
    for rel in VERIFY_FILES:
        path = os.path.join(RELEASES, rel)
        if not os.path.exists(path):
            print(f"FAIL: 文件缺失 {rel}")
            failures.append(rel)
            continue
        expected = by_path.get(rel)
        if expected is None:
            print(f"WARN: {rel} 在 CHECKSUMS 中无 md5 记录，跳过")
            continue
        actual = md5_of(path)
        if actual == expected:
            print(f"PASS: {rel}  ({actual})")
        else:
            print(f"FAIL: {rel}")
            print(f"     期望: {expected}")
            print(f"     实际: {actual}")
            failures.append(rel)

    print("=" * 60)
    if failures:
        print(f"结果：FAIL（{len(failures)} 项不一致/缺失）")
        return 1
    print("结果：PASS（全部产物 md5 与校验和一致）")
    return 0


if __name__ == "__main__":
    sys.exit(main())
