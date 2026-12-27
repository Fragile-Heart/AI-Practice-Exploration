# AI coding 项目模板

在空项目中安装会得到五份 Markdown 文件。点击文件名可以直接阅读模板原文。

| 安装到项目的位置 | 打开它能了解什么 |
| --- | --- |
| [README.md](./doc/README_TEMPLATE.md) | 项目做什么，怎样运行和测试 |
| [doc/OVERVIEW.md](./doc/OVERVIEW.md) | 项目边界、架构图、模块职责和核心流程 |
| [doc/DESIGN.md](./doc/DESIGN.md) | 具体功能的调用约定、技术约束和异常处理 |
| [doc/PLAN.md](./doc/PLAN.md) | 已完成什么、下一步做什么、怎么验收 |
| [AGENTS.md](./doc/AGENTS_TEMPLATE.md) | AI 如何判断阶段，什么时候可以改代码 |

## 怎么用

在支持 `AGENTS.md` 的工具里打开目标项目，直接说你的想法或当前任务。

- **新项目**　“我想做一个能按内容检索本地文档的工具。” 先看总览，调整方向后再审查近期设计和计划。确认后说“按这个方案开始开发”。
- **已有项目**　“继续做文档检索，先解决重复结果。” AI 对照计划、已有代码和测试，从当前进度继续。

## 安装到当前目录

在目标项目根目录打开 PowerShell。已有同名文件默认保留，包括已有的 `AGENTS.md`。需要合并时请对照上表中的模板。

**本地使用**　如果目标项目和本仓库在同一个父目录下，直接运行以下命令。其他位置可以用脚本的完整路径。

```powershell
& '..\AI-Practice-Exploration\install.ps1'
```

**从 GitHub 安装**　发布 `v0.2.0` 标签后，可在目标项目中运行以下命令。

```powershell
$installer = Join-Path $env:TEMP 'ai-practice-install.ps1'
Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/Fragile-Heart/AI-Practice-Exploration/v0.2.0/install.ps1' -OutFile $installer
powershell -NoProfile -File $installer
```

加 `-WhatIf` 可预览写入路径。仅在确定要替换同名文件时使用 `-Force`。脚本不会创建 Git 仓库，也不会清理旧版安装留下的文件。
