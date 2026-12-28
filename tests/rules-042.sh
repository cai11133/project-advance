#!/usr/bin/env bash
# Static contract checks. Actual agent behaviour needs a separate scenario run.
set -euo pipefail
cd "${1:-$(dirname "$0")/..}"
grep -Fq '背景、范围（含暂缓）、目标、产物、验收标准和执行清单' SKILL.md
grep -Fq '六项齐全且已获批就直接执行，不重复确认' SKILL.md
grep -Fq '先在原单补齐并读回，再改交付物' SKILL.md
guide=references/node-closeout.md
grep -Fq '已核实的重复实现列为评估候选' "$guide"
grep -Fq '未获精简授权或没有把握时保留原状' "$guide"
grep -Fq '未检查的项目不能写成无候选' "$guide"
grep -Fq '分别检查清场和精简记录，缺项先按实证补齐并读回' "$guide"
template=references/project-templates.md
grep -q '^## 任务单$' "$template"
grep -q '^- 清场：.*保留理由' "$template"
grep -q '^- 精简：.*风险和回退办法.*无精简候选' "$template"
echo '开工与收尾规则文本契约通过'
