#!/usr/bin/env bash
# Static contract checks. Actual agent behaviour needs a separate scenario run.
set -euo pipefail
cd "${1:-$(dirname "$0")/..}"
grep -Fq '背景、范围（含暂缓）、目标、产物、验收标准和执行清单' SKILL.md
grep -Fq '六项齐全且已获批就直接执行，不重复确认' SKILL.md
grep -Fq '原单补齐并读回，再改交付物' SKILL.md
grep -Fq '本轮已明确批准本地实施时' SKILL.md
grep -Fq '不改只读原单、不另建主记录' SKILL.md
grep -Fq '仅获准只读检查时不得实施' SKILL.md
grep -Fq '正式收尾仍须按指南写入并读回' SKILL.md
if grep -q '^compatibility:' SKILL.md; then exit 1; fi
grep -q '^## 运行要求与验证范围$' SKILL.md
grep -Fq '节点推送预检需要 Python 3 和 Git' SKILL.md
guide=references/node-closeout.md
grep -Fq '已核实的重复实现列为评估候选' "$guide"
grep -Fq '未获精简授权或没有把握时保留原状' "$guide"
grep -Fq '全部查完且无候选时' "$guide"
grep -Fq '整体结论记为「待核实」，不得判为无候选或标记节点完成' "$guide"
grep -Fq '不进入自动提交、推送或清场' "$guide"
grep -Fq '分别检查清场和精简记录，缺项先按实证补齐并读回' "$guide"
template=references/project-templates.md
grep -q '^## 任务单$' "$template"
grep -q '^- 清场：.*保留理由' "$template"
grep -q '^- 精简：.*风险和回退办法.*无精简候选' "$template"
grep -Fq '检查不完整写已查范围、未查项、原因和下一步，整体待核实' "$template"
echo '开工与收尾规则文本契约通过'
