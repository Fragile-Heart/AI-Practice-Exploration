[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch]$Force,
    [switch]$AppendRules
)

$ErrorActionPreference = 'Stop'
$repository = 'Fragile-Heart/AI-Practice-Exploration'
$version = 'v0.3.0'
if ($AppendRules -and $Force) { throw '-AppendRules 与 -Force 不能同时使用。' }

$target = (Get-Item -LiteralPath '.').FullName
$projectName = (Get-Item -LiteralPath '.').Name
$source = Join-Path $PSScriptRoot 'doc'
$local = Test-Path -LiteralPath (Join-Path $source 'AGENTS_TEMPLATE.md') -PathType Leaf
if ($local -and $target -eq $PSScriptRoot) {
    throw '请进入目标项目目录，再通过完整路径运行本脚本。'
}

# 左侧是安装位置，右侧是仓库 doc 目录下对应的模板。
$templates = [ordered]@{
    'AGENTS.md'       = 'AGENTS_TEMPLATE.md'
    'doc/OVERVIEW.md' = 'OVERVIEW.md'
    'doc/PLAN.md'     = 'PLAN.md'
}

$doc = Join-Path $target 'doc'
if (Test-Path -LiteralPath $doc) {
    $item = Get-Item -LiteralPath $doc -Force
    if (-not $item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'doc 必须是项目内的普通目录，未写入模板。'
    }
}

$marker = '<!-- AI-Practice-Exploration:begin '
$append = $false
$pending = [ordered]@{}
foreach ($path in $templates.Keys) {
    $file = Join-Path $target $path
    $action = '安装项目模板'
    if (Test-Path -LiteralPath $file) {
        $item = Get-Item -LiteralPath $file -Force
        if ($item.PSIsContainer -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "目标不是普通文件，未写入模板 $file"
        }
        if ($Force) {
            $action = '覆盖已有文件'
        } elseif ($path -eq 'AGENTS.md' -and -not [IO.File]::ReadAllText($file).Contains($marker)) {
            if (-not $AppendRules) {
                Write-Warning '保留原 AGENTS.md，本版 AI 规则尚未接入。可用 -AppendRules 追加待核对的规则，原文不变。'
                continue
            }
            $append = $true
            $action = '保留原文，追加待核对的 AI 规则'
        } else {
            Write-Output "保留已有文件 $path"
            continue
        }
    }
    if ($PSCmdlet.ShouldProcess($file, $action)) {
        $pending[$path] = $templates[$path]
    }
}
if ($pending.Count -eq 0) { return }

# 本地仓库直接读取模板。单独下载的脚本读取同一版本的源码包。
$archive = $null
$contents = [ordered]@{}
try {
    if ($local) {
        $version = "$version local"
    } else {
        Add-Type -AssemblyName System.IO.Compression
        $url = "https://github.com/$repository/archive/refs/tags/$version.zip"
        $response = Invoke-WebRequest -Uri $url -UseBasicParsing
        $archive = [IO.Compression.ZipArchive]::new($response.RawContentStream, [IO.Compression.ZipArchiveMode]::Read)
        if (-not $archive.Entries.Count) { throw '下载的压缩包为空。' }
        $root = $archive.Entries[0].FullName.Split('/')[0]
    }

    foreach ($path in $pending.Keys) {
        $name = $pending[$path]
        if ($local) {
            $text = [IO.File]::ReadAllText((Join-Path $source $name))
        } else {
            $entry = $archive.GetEntry("$root/doc/$name")
            if (-not $entry) { throw "版本 $version 缺少模板 doc/$name" }
            $reader = [IO.StreamReader]::new($entry.Open(), [Text.Encoding]::UTF8)
            try { $text = $reader.ReadToEnd() } finally { $reader.Dispose() }
        }
        if ([string]::IsNullOrWhiteSpace($text)) { throw "空模板 doc/$name" }
        if ($path -eq 'AGENTS.md' -and -not $text.Contains($marker)) {
            throw 'AI 规则模板缺少标记，请检查脚本与模板是否为同一版本。'
        }
        $contents[$path] = $text.Replace('[项目名称]', $projectName).Replace('[模板版本]', $version)
    }
} finally {
    if ($archive) { $archive.Dispose() }
}

# 全部模板读取成功后再写入。默认以独占创建方式保护目标项目已有文件。
$mode = if ($Force) { [IO.FileMode]::Create } else { [IO.FileMode]::CreateNew }
$utf8 = [Text.UTF8Encoding]::new($false, $true)
foreach ($path in $contents.Keys) {
    $file = Join-Path $target $path
    if ($append -and $path -eq 'AGENTS.md') {
        # 独占打开后复查，避免并发重复追加。直接在末尾写入，保留原始字节和 BOM。
        $stream = [IO.File]::Open($file, [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite)
        try {
            $reader = [IO.StreamReader]::new($stream, $utf8, $false, 4096, $true)
            try { $original = $reader.ReadToEnd() } finally { $reader.Dispose() }
            if ($original.Contains($marker)) { continue }
            if ($original.Contains([char]0)) { throw '请先将 AGENTS.md 转为 UTF-8。' }
            $notice = '> **接入待核对**　先比对原规则与下方提案，保留兼容约束，冲突交由用户决定。核对完成前不改业务代码。完成后移除此提示，保留下方边界标记。'
            $bytes = $utf8.GetBytes("`n`n$notice`n`n" + $contents[$path])
            $stream.Position = $stream.Length
            $stream.Write($bytes, 0, $bytes.Length)
        } finally {
            $stream.Dispose()
        }
        Write-Warning '已追加规则，尚待核对。请在目标项目的新对话中让 AI 先核对原有规则。'
        continue
    }
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file)) | Out-Null
    $stream = [IO.File]::Open($file, $mode, [IO.FileAccess]::Write)
    try {
        $bytes = $utf8.GetBytes($contents[$path])
        $stream.Write($bytes, 0, $bytes.Length)
    } finally {
        $stream.Dispose()
    }
    Write-Output "已安装 $path"
}
