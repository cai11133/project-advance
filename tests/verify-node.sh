#!/usr/bin/env bash
set -euo pipefail

tool=${1:-"$(cd "$(dirname "$0")/.." && pwd)/references/verify-node.sh"}
[[ -f "$tool" ]] || { echo "缺少核验工具" >&2; exit 1; }
# 测试只能访问本地夹具，不继承调用方仓库、配置、模板或传输命令。
for name in "${!GIT_@}"; do unset "$name"; done
export GIT_CONFIG_GLOBAL=/dev/null GIT_ALLOW_PROTOCOL=file
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_NOSYSTEM=1 HOME="$tmp"
git init -q "$tmp/work"
cd "$tmp/work"
git config user.name test
git config user.email test@example.invalid
for remote in a b; do
  git init -q --bare "$tmp/$remote"
  git remote add "$remote" "$tmp/$remote"
done
git commit -qm first --allow-empty
first=$(git rev-parse HEAD)
git push -q a HEAD:refs/heads/node
git commit -qm second --allow-empty
second=$(git rev-parse HEAD)
echo keep > scratch
check() {
  local want=$1 got=0
  shift
  bash "$tool" "$@" > "$tmp/log" 2>&1 || got=$?
  [[ "$got" == "$want" ]] || { cat "$tmp/log"; exit 1; }
  [[ "$(cat scratch)" == keep ]]
}
check 0 a node "$first"
check 1 a node "$first" b node "$second"
git push -q b HEAD:refs/heads/node
check 0 a node "$first" b node "$second"
check 1 a node "$second" b node "$second"
check 1 a missing "$first"
check 1 a "bad..ref" "$first"
check 1 a node 0000000000000000000000000000000000000000
check 1 a node "$first" b node "$first"
check 1 a node "${first:0:8}"
check 1 a node "$first" a node "$first"
check 1
check 1 a node
check 1 nonexistent node "$first"
git remote set-url --push a "$tmp/b"
check 1 a node "$first"
git remote set-url --push a "$tmp/a"
git remote set-url --add --push a "$tmp/b"
check 1 a node "$first"
git remote add alias-b "$tmp/b"
check 1 b node "$second" alias-b node "$second"
git remote set-url b "$tmp/offline"
check 1 b node "$second"
[[ "$(git --git-dir="$tmp/a" rev-parse refs/heads/node)" == "$first" ]]
[[ "$(git --git-dir="$tmp/b" rev-parse refs/heads/node)" == "$second" ]]
echo "核验测试通过"
