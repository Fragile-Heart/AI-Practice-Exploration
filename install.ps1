[CmdletBinding(SupportsShouldProcess = $true)]
param([switch]$Force)

$ErrorActionPreference = 'Stop'
$repository = 'Fragile-Heart/AI-Practice-Exploration'
$version = 'v0.2.0'

$target = (Get-Item -LiteralPath '.').FullName
$projectName = (Get-Item -LiteralPath '.').Name
$source = Join-Path $PSScriptRoot 'doc'
$local = Test-Path -LiteralPath (Join-Path $source 'AGENTS_TEMPLATE.md') -PathType Leaf
if ($local -and $target -eq $PSScriptRoot) {
    throw '请进入目标项目目录，再通过完整路径运行本脚本。'
}

# 左侧是安装位置，右侧是仓库 doc 目录下对应的模板。
$templates = [ordered]@{
    'README.md'       = 'README_TEMPLATE.md'
    'AGENTS.md'       = 'AGENTS_TEMPLATE.md'
    'doc/OVERVIEW.md' = 'OVERVIEW.md'
    'doc/DESIGN.md'   = 'DESIGN.md'
    'doc/PLAN.md'     = 'PLAN.md'
}

$pending = [ordered]@{}
foreach ($path in $templates.Keys) {
    $file = Join-Path $target $path
    if ((Test-Path -LiteralPath $file) -and -not $Force) {
        Write-Output "保留已有文件 $path"
        continue
    }
    if ($PSCmdlet.ShouldProcess($file, '安装项目模板')) {
        $pending[$path] = $templates[$path]
    }
}
if ($pending.Count -eq 0) { return }

# 仓库内的脚本直接读取工作区。单独下载的脚本从固定标签读取五份文档。
$archive = $null
$contents = [ordered]@{}
try {
    if ($local) {
        $version = 'local'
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
        if ($path -eq 'README.md') {
            # README 安装后位于项目根目录，比模板中的相对链接多一层 doc。
            $text = $text.Replace('](./', '](./doc/')
        }
        $contents[$path] = $text.Replace('[项目名称]', $projectName).Replace('[模板版本]', $version)
    }
} finally {
    if ($archive) { $archive.Dispose() }
}

# 全部模板读取成功后再写入。默认以独占创建方式保护目标项目已有文件。
$mode = if ($Force) { [IO.FileMode]::Create } else { [IO.FileMode]::CreateNew }
$utf8 = [Text.UTF8Encoding]::new($false)
foreach ($path in $contents.Keys) {
    $file = Join-Path $target $path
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
