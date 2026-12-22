#!/usr/bin/env bash
# 在项目目录只读核验已批准的远端。参数按「远端名 分支名 完整提交」成组传入。
set -euo pipefail
export GIT_TERMINAL_PROMPT=0

stop() {
  printf '未通过，保留现场：%s\n' "$1" >&2
  exit 1
}

[[ $# == 3 || $# == 6 ]] || stop '需要一组或两组参数'
previous=
while (( $# )); do
  remote=$1 branch=$2 sha=$3
  shift 3
  [[ "$remote" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]*$ ]] || stop '远端名无效'
  ref="refs/heads/$branch"
  git check-ref-format "$ref" || stop '分支名无效'
  [[ "$sha" =~ ^[0-9a-f]{40}$ || "$sha" =~ ^[0-9a-f]{64}$ ]] || stop '需要完整提交 ID'
  [[ "$(git rev-parse --verify "$sha^{commit}" 2>/dev/null)" == "$sha" ]] || stop '本地无法确认该提交'

  fetch=$(git remote get-url --all "$remote" 2>/dev/null) || stop '无法确认读取地址'
  push=$(git remote get-url --push --all "$remote" 2>/dev/null) || stop '无法确认推送地址'
  [[ -n "$fetch" && "$fetch" != *$'\n'* && "$fetch" == "$push" ]] || stop '读写地址不唯一或不一致'
  [[ "$fetch" != "$previous" ]] || stop '重复的远端地址'
  previous=$fetch

  result=$(git ls-remote --refs --exit-code "$remote" "$ref" 2>/dev/null) || stop "$remote 查询失败或分支不存在"
  [[ "$result" == "$sha"$'\t'"$ref" ]] || stop "$remote 分支与预期提交不符"
  printf '已核对 %s %s %s\n' "$remote" "$ref" "$sha"
done
