"""Compare an installation with complete Git snapshots without writing Git objects."""
import hashlib
import os
from pathlib import Path
import stat
import subprocess
import sys

FILES = ("SKILL.md", "GLOSSARY.md", "references")


def git(*args):
    return subprocess.check_output(
        ["git", "--no-replace-objects", "-C", str(Path(__file__).resolve().parent.parent),
         *args], stderr=subprocess.DEVNULL
    )


def installed(root):
    files = {}

    def visit(folder):
        for path in folder.iterdir():
            name = os.fsencode(path.relative_to(root))
            mode = path.lstat().st_mode
            if stat.S_ISDIR(mode):
                files[name] = b"040000 tree"
                visit(path)
            elif stat.S_ISREG(mode):
                oid = git("hash-object", "--no-filters", "--", str(path)).strip()
                files[name] = (b"100755" if mode & stat.S_IXUSR else b"100644") + b" blob " + oid
            else:
                sys.exit("安装停止：旧版含链接或特殊文件，请先人工核对。")

    if not stat.S_ISDIR(root.lstat().st_mode):
        sys.exit("安装停止：旧版目录类型异常。")
    visit(root)
    return files


def snapshot(commit):
    files = {}
    for entry in git("ls-tree", "-rz", "-t", commit, "--", *FILES).split(b"\0")[:-1]:
        info, name = entry.split(b"\t", 1)
        files[name] = b"040000 tree" if info.startswith(b"040000 ") else info
    return files


def check(location, root, commit, approved):
    local = installed(Path(root))
    target = snapshot(commit)
    digest = hashlib.sha256(commit.encode() + os.fsencode(location) + b"\0")
    for name, value in sorted(local.items()):
        digest.update(name + b"\0" + value + b"\0")
    review = digest.hexdigest()
    if approved:
        if approved != review:
            sys.exit("安装停止：复核摘要不符，旧版或目标已变化。")
    elif local != target:
        # Require a match to one entire revision, never a mixture of versions.
        history = git("rev-list", "--first-parent", "--max-count=64", commit, "--", *FILES)
        if not any(local == snapshot(rev) for rev in history.splitlines()):
            print("相对目标的差异（不输出文件内容）：", file=sys.stderr)
            for name in sorted(local.keys() | target.keys()):
                if local.get(name) != target.get(name):
                    label = "本地独有" if name not in target else "本地缺少" if name not in local else "不同"
                    print(label, ascii(os.fsdecode(name)), file=sys.stderr)
            print("复核摘要", review, file=sys.stderr)
            sys.exit("安装停止：无法匹配已知版本。请按 README 核对差异并保留本地规则。")
    print(review)


if __name__ == "__main__":
    try:
        check(*sys.argv[1:])
    except (OSError, subprocess.CalledProcessError, RecursionError):
        sys.exit("安装停止：无法完整检查旧版。")
