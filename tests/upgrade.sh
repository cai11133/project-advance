#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
unset SKILL_INSTALL_DIR SKILL_REVIEW_SHA256
mkdir -p "$HOME" "$tmp/repo"
cp -R scripts references SKILL.md GLOSSARY.md "$tmp/repo/"
cd "$tmp/repo"
git init -q
git config user.name Test
git config user.email test.invalid
git add .
git commit -qm old
old=$(git rev-parse HEAD)
install_skill() { bash scripts/install.sh "$@" >"$tmp/out" 2>&1; }
blocked() {
  cp -R "$target" "$tmp/saved"
  if install_skill "$@"; then echo '意外覆盖'; exit 1; fi
  diff -r "$tmp/saved" "$target"
  rm -rf "$tmp/saved"
  test ! -e "$HOME/.agents/.project-advance-install.lock"
}
target="$HOME/.agents/skills/project-advance"
install_skill
cmp SKILL.md "$target/SKILL.md"
printf '\nnext\n' >> SKILL.md
git commit -qam next
install_skill
cmp SKILL.md "$target/SKILL.md"
printf '\nprivate-fixture\n' >> "$target/SKILL.md"
blocked
grep -q '不同.*SKILL.md' "$tmp/out"
if grep -q private-fixture "$tmp/out"; then exit 1; fi
review=$(awk '/^复核摘要 /{print $2}' "$tmp/out")
test "${#review}" = 64
SKILL_REVIEW_SHA256="$review" blocked "$old"
mkdir -p "$HOME/.codex/skills"
other="$HOME/.codex/skills/project-advance"
mv "$target" "$other"
if SKILL_REVIEW_SHA256="$review" install_skill; then exit 1; fi
grep -q 复核摘要不符 "$tmp/out"
mv "$other" "$tmp/away"
if SKILL_REVIEW_SHA256="$review" install_skill; then exit 1; fi
grep -q 旧版已不存在 "$tmp/out"
test ! -e "$target"
mv "$tmp/away" "$target"
touch "$target/.extra"
blocked
grep -q 本地独有 "$tmp/out"
SKILL_REVIEW_SHA256="$review" blocked
rm "$target/.extra"
mv "$target/GLOSSARY.md" "$tmp/glossary"
blocked
grep -q 本地缺少 "$tmp/out"
ln -s "$tmp/glossary" "$target/GLOSSARY.md"
blocked
grep -q 特殊文件 "$tmp/out"
rm "$target/GLOSSARY.md"
mv "$tmp/glossary" "$target/GLOSSARY.md"
SKILL_REVIEW_SHA256="$review" install_skill
backup=$(sed -n 's/^旧版备份位置：//p' "$tmp/out")
grep -q private-fixture "$backup/SKILL.md"
cmp SKILL.md "$target/SKILL.md"
# Simulate an edit at the rename boundary. The previous directory must return.
mkdir "$tmp/bin"
cat > "$tmp/bin/mv" <<'SH'
#!/bin/sh
/bin/mv "$@" || exit 1
case "$2" in */previous) echo concurrent >> "$2/SKILL.md";; esac
SH
chmod +x "$tmp/bin/mv"
if PATH="$tmp/bin:$PATH" install_skill; then exit 1; fi
grep -q concurrent "$target/SKILL.md"
grep -q 复核摘要不符 "$tmp/out"
test ! -e "$HOME/.agents/.project-advance-install.lock"
# A replacement that is no longer a directory must also survive cleanup.
cp SKILL.md "$target/SKILL.md"
cat > "$tmp/bin/mv" <<'SH'
#!/bin/sh
case "$2" in
  */previous)
    /bin/mv "$1" "$1.aside" || exit 1
    echo replacement > "$1" ;;
esac
/bin/mv "$@"
SH
if PATH="$tmp/bin:$PATH" install_skill; then exit 1; fi
test -f "$target"
grep -q replacement "$target"
cmp SKILL.md "$target.aside/SKILL.md"
rm "$target"
mv "$target.aside" "$target"
cat > "$tmp/bin/mv" <<'SH'
#!/bin/sh
/bin/mv "$@" || exit 1
case "$2" in */previous) mkdir "$1" && echo keep > "$1/user.txt";; esac
SH
if PATH="$tmp/bin:$PATH" install_skill; then exit 1; fi
grep -q 目标重新出现 "$tmp/out"
grep -q keep "$target/user.txt"
test ! -e "$target/next"
backup=$(sed -n 's/^旧版备份位置：//p' "$tmp/out")
cmp SKILL.md "$backup/SKILL.md"
echo '升级保护与恢复通过'
