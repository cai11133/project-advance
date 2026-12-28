#!/usr/bin/env python3
"""Offline preflight for staged blobs or every commit in an outgoing range."""
import re
import subprocess
import sys

# Flag candidates, never print file names, matching lines or Git diagnostics.
RISK = re.compile(
    rb"(?<![\w.+%-])[\w.+%-]+@[\w.-]+\.[a-z]{2,}|/(?:Users|home)/|[a-z]:[\\/]Users[\\/]"
    rb"|-----BEGIN [A-Z ]*PRIVATE KEY-----|gh[pousr]_[a-z0-9]{20,}|AKIA[A-Z0-9]{16}"
    rb"|(?:password|secret|token|api[_-]?key)[\x22\x27]?\s*[:=]\s*\S"
    rb"|https?://[^/\s]+@|\b(?:10|192\.168|172\.(?:1[6-9]|2\d|3[01]))\.\d+\.",
    re.I,
)
RAW = ["--raw", "-z", "--no-abbrev", "--no-renames", "--no-ext-diff",
       "--no-textconv", "--no-relative", "--ignore-submodules=none"]


def git(*args):
    return subprocess.check_output(
        ["git", "--no-replace-objects", *args], stderr=subprocess.DEVNULL
    )


def scan(raw):
    fields = raw.split(b"\0")
    if fields.pop() or len(fields) % 2:
        raise ValueError
    for header, path in zip(fields[::2], fields[1::2]):
        _, mode, _, oid, status = header.split()
        if status == b"D":
            continue
        if status not in (b"A", b"M", b"T"):
            raise ValueError
        if mode not in (b"100644", b"100755") or RISK.search(path):
            return False
        if re.search(rb"(?:^|/)\.env(?:[./]|$)", path, re.I):
            return False
        if int(git("cat-file", "-s", oid)) > 8 * 1024 * 1024:
            return False
        content = git("cat-file", "blob", oid)
        if b"\0" in content or RISK.search(content):
            return False
    return True


def check(args):
    if args == ["--staged"]:
        return scan(git("diff", "--cached", *RAW))
    if len(args) != 2:
        raise ValueError
    base, tip = args
    for sha in args:
        if not re.fullmatch(r"[0-9a-f]{40}(?:[0-9a-f]{24})?", sha):
            raise ValueError
        if git("rev-parse", "--verify", sha + "^{commit}").strip() != sha.encode():
            raise ValueError
    git("merge-base", "--is-ancestor", base, tip)
    for commit in git("rev-list", base + ".." + tip).splitlines():
        if not scan(git("diff-tree", "--root", "-m", "-r", "--no-commit-id", *RAW, commit)):
            return False
    return True


if __name__ == "__main__":
    try:
        if not check(sys.argv[1:]):
            sys.exit("命中风险或需人工检查的文件。停止推送，私下复核。")
    except (ValueError, OSError, subprocess.CalledProcessError):
        print("无法完成核验。检查仓库、暂存区或基线和目标的完整提交号。", file=sys.stderr)
        sys.exit(2)
    print("文件预检通过。仍须核对授权、提交元数据和实际差异。")
