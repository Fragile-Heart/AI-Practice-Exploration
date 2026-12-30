# AI coding 项目模板

在支持 `AGENTS.md` 的工具里描述一个想法或一项改动。AI 整理方案、提出开发顺序，你审查每个阶段的详细设计，再授权实现。

空项目初始只安装三份文件。点击文件名可以预览模板。

| 目标项目中的位置 | 用途 |
| --- | --- |
| [doc/OVERVIEW.md](./doc/OVERVIEW.md) | 看全局。了解目标、技术选型、模块协作和重要取舍 |
| [doc/PLAN.md](./doc/PLAN.md) | 看进度。审查路线和当前设计，跟踪授权、验收及下一步 |
| [AGENTS.md](./doc/AGENTS_TEMPLATE.md) | AI 的工作规则和经过核实的项目约束 |

有合适的项目文档就继续使用。缺少详细设计时按需创建 `doc/design/*.md`，项目具备可用能力后按需维护 `README.md`。

## 安装到当前目录

在**目标项目根目录**打开 PowerShell。若本仓库与目标项目同级，直接运行下面一行。其他位置可用脚本的完整路径。

```powershell
& '..\AI-Practice-Exploration\install.ps1'
```

默认只补缺失文件，保留已有代码、文档和 Git 配置。可加 `-WhatIf` 预览。仅在确定要重写上表中的三个文件时才使用 `-Force`。

### 已有项目或旧版模板

已有自定义或旧版 `AGENTS.md` 时，默认保留原文并提示新规则尚未接入。要接入可在安装命令末尾加 `-AppendRules`，把待核对的规则追加到原文件（UTF-8）。重复执行不会再次追加。

在新对话中说“核对项目规则，然后给文档上传加上重复检测”。AI 先核对新旧约束，冲突交给你决定，再沿着上传流程检查代码、数据和测试。原有总览、计划和旧版详细设计继续使用，无需先重写整个项目的文档。

### 从私有 GitHub 仓库安装

发布 `v0.3.0` 标签后，可使用已登录且有仓库读取权限的 GitHub CLI。以下命令只在系统临时目录克隆模板，目标项目内不会多出一个 Git 仓库。

```powershell
$source = Join-Path $env:TEMP ("ai-practice-" + [guid]::NewGuid().ToString('N'))
gh repo clone Fragile-Heart/AI-Practice-Exploration $source -- --depth 1 --branch v0.3.0
if ($LASTEXITCODE -ne 0) { throw '下载失败，请检查登录权限和版本标签。' }
try {
    & (Join-Path $source 'install.ps1')
} finally {
    if ((Resolve-Path -LiteralPath $source).Path -eq [IO.Path]::GetFullPath($source)) {
        Remove-Item -LiteralPath $source -Recurse -Force
    }
}
```

## 从一句话开始

新项目可以直接说“我想做一个能按内容检索本地文档的工具”。

1. **审查方向。** 看总览和计划，确认范围、模块分工和开发顺序。已有项目只审查增量方案。
2. **审查当前阶段。** 从计划打开详细设计，先看变化、影响和取舍，按需查看技术细节。可以提出调整，或说“本阶段设计通过，开始开发”。
3. **查看结果。** AI 验证后更新进度、实际结果和下一步。下一阶段重新审查。换对话说“继续”会沿用已有进度和授权范围。
