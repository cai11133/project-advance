# project-advance

一个用本地任务单或 GitHub Issue 推进项目的 Codex Skill。你只需要说想推进什么，它先核对项目的实际状态，再决定从哪一步开始，并在每一步划清“可以直接做”和“必须先问你”的边界。

> 本 Skill 按 Codex 编写，指令为中文。用于其他 Agent 前需要自行调整。

## 它做什么

| 阶段 | 做法 |
| --- | --- |
| 开始 | 核对工作环境、仓库、分支和 GitHub 状态，再用三句话复述项目背景、当前进度和本次任务。 |
| 定位任务 | 用项目文件、任务单、分支或 PR 定位当前任务。有多个候选时列出标题让你选。 |
| 开发与验收 | 新需求先确认任务单和验收；按选定路径使用本地记录或 Issue。 |
| 提交 | PR 写明范围和验收结果。指向默认分支时，用 `Closes #编号` 关联同仓库 Issue。 |
| 收口 | 每个节点更新四项总结和进度日志，检查关联资料；合并前按授权更新 Issue 验收清单，合并后核实并按授权记录结果。 |
| 发布与部署 | 发版和部署分别确认、分别验证，部署前核对备份和回滚方案。 |
| 汇报 | 常规汇报给出改动、验证、未验证项和下一步。需要你决定时，一次给齐背景、进度、卡点、方案、推荐和待决事项。 |

## v0.4.0 的关键验收

关键结果要用独立证据核对，在原任务单写清来源、预期值、实测值和差异。例如，汇总写了 3 条，逐条核对明细只有 2 条，就先记录少了 1 条，暂停相关结论和交付，查清后复验。普通任务仍按原流程验收。

## 每个节点都留下进度

每到约定的验收节点，技能会在原任务单记录证据，并把**做了什么、验证结果、下一步、遗留问题**写入项目进度日志。即使只在本地工作或手动推送，也要完成这一步。原任务单负责验收，日志用短摘要链接回原单。同一节点重试只更新原条目。

已有日志沿用原位置。找不到时先确认，可选根目录的 `PROJECT.md`。能使用 `project-progress-log` 时调用它，未安装时按[节点指南](references/node-closeout.md#每个节点必做)执行相同检查。日志写入和上传分别授权。

技能还会对照实际改动检查使用说明、任务清单、计划、技术文档、版本和部署资料，记下需要更新的部分及理由。资料有冲突、日志未写入或读回不一致时，保留待办，暂停自动交付和清场。可查看本项目的[进度日志](PROJECT.md)。

## 验收后自动同步和清场

v0.4.1 在推送前用 [文件预检工具](references/check-node.py) 读取 Git 文件对象，避免把差异标记 `@@` 当作邮箱。预检需要 Python 3，使用标准库。命中风险或检查失败时停止，核对原始文件与授权后再处理。工具无法判断所有敏感内容。Bash 和 zsh 共用[同一条推送命令](references/node-closeout.md#文件预检与推送命令)，避免提交号和目标分支之间的冒号被误读。

在项目里使用技能时，先告诉它什么时候交付、推到哪里、哪些临时文件可以清。比如：

> 每个任务验收后自动推到 GitHub 和 Gitee 的同名工作分支，两端都核对成功后清理这次生成的临时文件。每个阶段结束时列出可精简的重复代码，等我确认再改。

首次设置时核对仓库与分支，经同意将偏好写入项目的 `AGENTS.md`。可选仅本地、单平台或双平台，也可以保留手动确认。未配置时沿用手动流程。自动操作由当前会话中的技能执行，不安装后台服务。换会话只说「继续」时仍先只读核对。

任一端未核实就保留现场。精简正式代码后重新验收并按授权同步。删除已有文件、合并主分支、发布和部署分别确认。操作步骤和只读核验工具见[节点收尾指南](references/node-closeout.md)。

## 授权规则一览

授权只对本次任务有效，不跨对话继承。新对话只说“继续”时，先做只读检查和拟方案。当前对话已经明确授权的操作可接续执行。

| 操作 | 需要的确认 |
| --- | --- |
| 只读检查、拟计划、Issue 草稿 | 按本次请求，在已有访问范围内直接进行。 |
| 改文件、建分支、本地提交 | 已授权的单步改动且少于 3 个文件时直接做。多步骤或改动 3 个及以上文件时，先列计划等你确认。 |
| GitHub、Gitee 等远端写入（建仓、建 Issue、推送、更新 PR） | 你对目标仓库和操作清单的明确授权。 |
| 合并 PR | 针对指定 PR 和当前 head SHA 的明确授权，合并前勾选 Issue 验收和合并后记录结果分别列明。 |
| 发布（tag、Release） | 对仓库、版本、提交和范围的明确授权。 |
| 部署 | 对本次部署方案的明确批准。 |

删除已有文件、force push、覆盖已有 tag 等不可逆操作须单独确认。本次任务自建的临时文件和获批计划内的删除按原授权执行。

## 文件

| 文件 | 内容 |
| --- | --- |
| [scripts/install.sh](scripts/install.sh) | 首次安装、升级和完整性校验 |
| [SKILL.md](SKILL.md) | 触发范围、授权规则、开工、验收、收口和汇报的主流程 |
| [references/release-and-deploy.md](references/release-and-deploy.md) | 发布版本和部署的详细流程，主文件按需引用 |
| [references/project-templates.md](references/project-templates.md) | 项目文件标准、模板、GitHub 转接和规划工具 |
| [references/examples.md](references/examples.md) | 三句话说明、决策说明和任务单片段的填好样例 |
| [LICENSE](LICENSE) | MIT 许可证 |

## 安装

安装脚本使用 Bash、Git 和 `shasum`。首次安装默认放在 `~/.agents/skills/project-advance`。脚本会同时检查这个位置和 `~/.codex/skills/project-advance`，只有一份就沿用原路径。两处都存在时，先用 Codex 确认可用副本，把另一份移出技能目录再重试。[Codex Skill 目录说明](https://learn.chatgpt.com/docs/build-skills#where-codex-loads-local-skills)

```bash
git clone https://github.com/cai11133/project-advance.git &&
cd project-advance &&
bash scripts/install.sh
```

新会话可以说「我想做个证照到期提醒」「把这个旧项目接进来」或「继续」。Skill 会先定位资料和任务，说明这次交付、验收与预计停点。Codex CLI 也可用 `$project-advance` 显式调用。

## 升级

在已克隆的仓库目录运行。脚本默认安装当前 Git 提交，也可以运行 `bash scripts/install.sh <提交>` 安装指定版本。

```bash
git pull --ff-only &&
bash scripts/install.sh
```

脚本在 Codex 技能扫描目录外组装文件，并根据 Git 原文逐一校验 SHA-256。校验通过后才切换目录，旧版保存在脚本显示的备份位置。备份含原目录中的本地文件，按需取回。升级后可在新 Codex 会话确认只发现一份 Skill。

切换使用同一文件系统内的两次目录移动。普通错误或可捕获的中断会触发自动恢复。若中断后重试提示安装锁不可用，先确认原来的安装进程已停止。锁内的恢复记录会在重试时显示，即使原终端已经关闭。

如果目标缺失，运行下面的命令恢复旧版。存在目标目录、文件或符号链接时，命令会停下并保留备份和锁。

```bash
(
  set -e
  lock="$HOME/.agents/.project-advance-install.lock"
  record="$lock/recovery"
  {
    IFS= read -r commit
    IFS= read -r target
    IFS= read -r backup
  } < "$record"
  if [ -e "$target" ] || [ -L "$target" ]; then
    printf '目标已存在，已保留备份：%s\n' "$backup" >&2
    exit 1
  fi
  [ -d "$backup" ] && [ -f "$backup/SKILL.md" ] || {
    printf '没有找到可恢复的备份：%s\n' "$backup" >&2
    exit 1
  }
  mv "$backup" "$target"
  rm "$record"
  rmdir "$lock"
  printf '已恢复至 %s\n' "$target"
)
```

目标已存在时，先确认那里是完整可用的 Skill，保留扫描目录外的旧版备份。确认后删除锁内的 `recovery` 文件，再用 `rmdir ~/.agents/.project-advance-install.lock` 移除空锁。若锁内没有恢复记录且尚未开始移动旧版，确认安装进程已停止后可直接移除空锁。目标缺失且找不到恢复记录时，先查原终端输出中的备份位置，确认旧版位置后再继续。

## 前提与适用范围

- 操作 GitHub 时，需要 GitHub 账号和已登录的 `gh` 命令行（`gh auth status` 能通过）。
- 新项目可按获批任务单在本地开工，默认记录在 `tasks/`；使用 GitHub 时以 Issue 跟踪任务。转接后继续维护一份主记录。
- `references/release-and-deploy.md` 为新项目提供面向用户本机的默认部署方案，按操作系统选择服务管理方式（macOS 用 `launchd`，Linux 用 `systemd` 用户服务，Windows 用任务计划程序或 Windows 服务），默认监听 `127.0.0.1`。其他环境按项目约定安排。
- GitHub 路径的分支名未约定时使用 `<所用Agent>/<Issue编号>-<英文短名>`，可在项目的 `AGENTS.md` 里指定其他前缀。

## 验证状态

在仓库根目录运行 `bash tests/node-preflight.sh`，检查文件预检和实际推送命令（需要 Bash、zsh、Git 和 Python 3）。运行 `bash tests/verify-node.sh`，用本地临时 Git 仓库测试读回工具。按[节点日志回归场景](tests/progress-log.md)检查安装后的实际表现。测试不向真实平台推送。

| 验证内容 | 版本 | 平台 | 有记录的次数 |
| --- | --- | --- | --- |
| 新需求先读模板，出任务单草稿并等待开工 | `367f3d2` | macOS Codex CLI | 2 |
| 新会话说“继续”，找到已有本地任务单 | `367f3d2` | macOS Codex CLI | 1 |
| 一次性单词纠错只修改指定文件 | `367f3d2` | macOS Codex CLI | 1 |
| 首装、升级、两处同时存在、故障注入和恢复 | `0.2.0` | macOS 隔离目录 | 13 个场景各 1 次 |
| 新装和两种原路径升级后，Codex 各发现一份完整 Skill | `0.2.0` | macOS Codex CLI | 3 |
| 旧项目接入的环境与任务记录选择卡片。桌面端收到实际答复后继续，Codex Cloud 显式加载试改版后收到实际答复并展示 Issue 草稿 | `0.2.0` 试改版 | macOS Codex 桌面端、Codex Cloud | 各 1 次 |
| 新会话只说「继续」，命中已完成任务，沿用已选本地环境并只读核验 | `0.3.2` 候选 | macOS Codex CLI `0.171.0-alpha.13.2` | 1 |
| 真实选择卡收到答复后继续。含糊答复用编号重问一次，收到明确的文字编号后展示草稿 | `0.3.2` 候选 | macOS Codex 桌面端 | 1 |
| 合并状态与正文不一致、PR 提交变化、只批准合并、历史 Issue 计划被编辑。四项均使用模拟 GitHub 状态 | `0.3.2` 授权修订候选，SKILL.md SHA-256 前 12 位 `4b9aea9f8046` | macOS Codex CLI `0.171.0-alpha.13.2` | 各 1 次 |
| 新会话只说「继续」，有分支和未提交改动但没有任务记录，仅做只读定位 | `v0.3.4` 发布前候选（`481a2d2`，与发布版仅版本号不同），SKILL.md SHA-256 前 12 位 `4ecf55ed180d` | macOS Codex CLI `0.174.0-alpha.17`，临时 Git 仓库 | 1 |
| 已完成任务的关联遗留、旧项目记录可用性、发卡超时、迟到冲突、再次含糊 | `v0.3.4` 发布前候选（`481a2d2`，与发布版仅版本号不同），SKILL.md SHA-256 前 12 位 `4ecf55ed180d` | macOS Codex CLI `0.174.0-alpha.17`，模拟项目状态与工具回执 | 7 个场景各 1 次 |
| 新项目开工、旧项目接入、只说「继续」三个场景，在 Claude Code 终端新会话中自动触发 Skill，只读定位并停在确认前；终端无选择卡时回退编号选项 | `v0.3.5`（`fe4c33e`），SKILL.md SHA-256 前 12 位 `ba8abd6930a8` | macOS Claude Code `2.1.296`（`claude -p` 新会话），临时 Git 仓库 | 各 1 次 |
| 选择卡停留：发卡后分批等待、不结束本轮，卡片在 Codex 桌面端持续显示到 2 分钟等待上限，期间未收到答复 | `v0.3.6` 候选，SKILL.md SHA-256 前 12 位 `627bdccb8d47` | macOS Codex 桌面端 `26.1209.22210`（build 38863） | 1 |
| 真实低风险本地任务单，新会话只说「继续」续接完成：续接前只读定位、确认卡答复前零写入、单一主记录收口（[验收记录](docs/verification/2026-12-14-zcode-local-task-resume.md)） | `v0.3.6`（`8bd01f5`），SKILL.md SHA-256 前 12 位 `627bdccb8d47` | Windows ZCode CLI | 1 |
| 节点读回核验（单端、双端、不同提交、缺分支、地址冲突等），[任务单](tasks/2026-12-22-node-closeout.md) | v0.4.0 候选 | macOS 27.2.1，Bash，本地裸仓库 | 17 项断言 |
| [节点进度日志](tasks/2026-12-22-progress-log.md)：配套技能可用与缺失、重复验收、位置未定、资料冲突、双端不一致及复核 | v0.4.0 候选 | macOS 27.2.1，Codex CLI 0.179.0，隔离项目 | 6 个场景 |
| [发布前复验](tasks/2026-12-22-release-040.md)：关键验收冲突和复验、日志回归、隔离升级及旧版备份 | v0.4.0 | macOS 27.2.1，Codex CLI 0.179.0 | 关键验收 1 组，日志 6 个场景，升级 1 次 |

待验证：Codex 桌面与云端的完整流程、真实客户端的选择卡超时与迟到答复、Linux 与 Windows 上的实际安装和部署、远程仓库里只说“继续”后的候选定位，以及长期运行、开机自启、定时备份和故障回滚。

## 贡献

欢迎提 Issue 和 PR。修改“授权”和“必须暂停”两处规则时，请在 PR 里单独说明理由，这两处决定了 Agent 的操作边界。

## 许可证

MIT，详见 [LICENSE](LICENSE)。Copyright (c) 2026 cai11133
