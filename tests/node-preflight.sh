#!/usr/bin/env bash
# Local fixtures only. Exercise the command actually shipped in the guide.
set -euo pipefail
refs=$(cd "${1:-$(dirname "$0")/../references}" && pwd)
for key in "${!GIT_@}"; do unset "$key"; done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_ALLOW_PROTOCOL=file
git init -q "$tmp/work"
cd "$tmp/work"
git config user.name test
git config user.email 'test''@example.invalid'
printf 'two\n' > preview
git add preview
git commit -qm base
base=$(git rev-parse HEAD)
printf 'three\n@@ not a diff header\n' > preview
git add preview
git diff --cached | grep -q '^@@ '
check() {
  local expected=$1 result=0
  shift
  python3 -B "$refs/check-node.py" "$@" > "$tmp/result" 2>&1 || result=$?
  if [[ $result != "$expected" ]]; then cat "$tmp/result"; exit 1; fi
  ! grep -q 'PRIVATE_FIXTURE' "$tmp/result" || exit 1
}
check 0 --staged
# The index can disagree with the working copy in either direction.
danger() { printf '%s%s\n' 'PRIVATE_FIXTURE' '@example.invalid'; }
danger > preview
check 0 --staged
git add preview
echo safe > preview
check 1 --staged
mkdir subdir
(cd subdir && GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=diff.relative GIT_CONFIG_VALUE_0=true check 1 --staged)
git commit -qm intermediate
git add preview
check 0 --staged
git commit -qm clean
sha=$(git rev-parse HEAD)
check 1 "$base" "$sha"
check 0 "$(git rev-parse HEAD^)" "$sha"
check 2 "$sha" "$base"
check 2 invalid "$sha"
test_file=$'+++ sample\nname'
for value in '+++ PRIVATE_FIXTURE' '@@ PRIVATE_FIXTURE'; do
  printf '%s%s\n' "$value" '@example.invalid' > "$test_file"
  git add -- "$test_file"
  check 1 --staged
done
printf 'safe\n' > "$test_file"
git add -- "$test_file"
check 0 --staged
printf '\0PRIVATE_FIXTURE' > binary
git add binary
check 1 --staged
git rm -q --cached binary
printf 'safe\n' > .env
git add -f .env
check 1 --staged
git rm -q --cached .env
ln -s preview link
git add link
check 1 --staged
git rm -q --cached link
printf '%s%s\n' '/Users' '/PRIVATE_FIXTURE' > preview
git add preview
check 1 --staged
printf '%s%s\n' '192.168' '.1.1 PRIVATE_FIXTURE' > preview
git add preview
check 1 --staged
for value in 'api_key''=PRIVATE_FIXTURE' 'password'': PRIVATE_FIXTURE' 'token''=PRIVATE_FIXTURE'; do
  printf '%s\n' "$value" > preview
  git add preview
  check 1 --staged
done
# A separate clean history for transport. No rejected fixture may be pushed.
git init -q "$tmp/send"
cd "$tmp/send"
git config user.name test
git config user.email 'test''@example.invalid'
git commit -qm seed --allow-empty
sha=$(git rev-parse HEAD)
branch=codex/node-3
line=$(grep '^git -c push.followTags=false push ' "$refs/node-closeout.md")
[[ "$line" == 'git -c push.followTags=false push --recurse-submodules=no "${remote:?}" "${sha:?}:refs/heads/${branch:?}"' ]]
for shell in bash zsh; do
  command -v "$shell" >/dev/null || { echo "缺少 $shell，未验证"; exit 1; }
  git init -q --bare "$tmp/$shell"
  git remote add "$shell" "$tmp/$shell"
  remote="$shell" sha="$sha" branch="$branch" "$shell" -c "$line"
  if remote="$shell" sha='' branch="$branch" "$shell" -c "$line" 2>/dev/null; then exit 1; fi
  [[ $(git ls-remote "$shell") == "$sha"$'\t'"refs/heads/$branch" ]]
done
bash "$refs/verify-node.sh" bash "$branch" "$sha" zsh "$branch" "$sha"
echo '节点预检和双 Shell 推送回归通过'
