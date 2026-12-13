# _costmeter-gate-fix.ps1
# 修复 dsh-cost-meter 客户端入口 "门闩" 卡死：面板整体消失（无报错、插槽 0 占用）。
#
# 背景：lib/client.js 的 apply:w 依赖 sessions.byId[current].retainedBy.mainView > 0
# 才能加载 client.ui.js。DSH 0.2.3-alpha.3 后该判据不再成立，门闩永不释放，
# UI 主体从未被 import -> conversation.composer.dock 等插槽 children 为空。
# 修法：apply:w -> apply:d，立即加载 client.ui.js。
#
# 用法：
#   pwsh -File .\_costmeter-gate-fix.ps1            # 应用（幂等）
#   pwsh -File .\_costmeter-gate-fix.ps1 -Rollback  # 回滚
#   pwsh -File .\_costmeter-gate-fix.ps1 -Verify    # 只检查不改

[CmdletBinding()]
param(
    [switch]$Rollback,
    [switch]$Verify
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)

$profileDir = 'C:\Users\qiugo\.dsh\profiles\desktop'
$pkgDir     = Join-Path $profileDir 'node_modules\dsh-cost-meter'
$entry      = Join-Path $pkgDir 'lib\client.js'
$patchBak   = "$entry.orig-gate"

# 本地已解包的 1.9.106（含 billion-context 0.1.219 适配）
$stageDir   = 'C:\dsh工作区\日常\_costmeter-106\package'

function Get-PkgVersion([string]$dir) {
    $p = Join-Path $dir 'package.json'
    if (-not (Test-Path $p)) { return $null }
    $line = (Get-Content $p -Raw -Encoding utf8) -split "`n" |
            Where-Object { $_ -match '"version"' } | Select-Object -First 1
    if ($line -match '"version"\s*:\s*"([^"]+)"') { return $matches[1] }
    return $null
}

Write-Host "== 当前状态 =="
$ver = Get-PkgVersion $pkgDir
Write-Host "  installed : $ver"
Write-Host "  entry     : $entry"
if (-not (Test-Path $entry)) { throw "找不到 $entry" }
$src = [System.IO.File]::ReadAllText($entry)
Write-Host ("  patched   : " + $src.Contains('return{inject:o,apply:d}'))
Write-Host ("  orig-gate : " + (Test-Path $patchBak))

if ($Verify) { exit 0 }

if ($Rollback) {
    if (Test-Path $patchBak) {
        Copy-Item $patchBak $entry -Force
        Write-Host "已回滚：apply:d -> apply:w（原版门闩）"
    } else {
        Write-Host "没有 .orig-gate 备份，无法回滚"
    }
    Write-Host "回滚后重启 DSH 生效。"
    exit 0
}

# 1) 版本保障：非 1.9.106 且本地有解包镜像时，整目录替换
if ($ver -ne '1.9.106' -and (Test-Path $stageDir)) {
    Write-Host "版本 $ver -> 1.9.106，替换整包…"
    if (Test-Path $patchBak) { Copy-Item $patchBak "$patchBak.keep" -Force }
    Remove-Item $pkgDir -Recurse -Force
    Copy-Item $stageDir $pkgDir -Recurse -Force
    $depFile = Join-Path $profileDir 'package.json'
    $dep = [System.IO.File]::ReadAllText($depFile)
    $dep = [regex]::Replace($dep, '"dsh-cost-meter":\s*"[^"]+"', '"dsh-cost-meter": "1.9.106"')
    [System.IO.File]::WriteAllText($depFile, $dep, $utf8)
    Write-Host "  已替换并同步 package.json 依赖号"
} elseif ($ver -ne '1.9.106') {
    Write-Host "警告：版本为 $ver 且本地无解包镜像，跳过替换。"
}

# 2) 门闩补丁
if (-not (Test-Path $entry)) { throw "替换后找不到 $entry" }
$src = [System.IO.File]::ReadAllText($entry)
if ($src.Contains('return{inject:o,apply:d}')) {
    Write-Host "门闩补丁已存在，无需改动。"
} elseif ($src.Contains('return{inject:o,apply:w}')) {
    if (-not (Test-Path $patchBak)) { Copy-Item $entry $patchBak -Force }
    [System.IO.File]::WriteAllText($entry, $src.Replace('return{inject:o,apply:w}', 'return{inject:o,apply:d}'), $utf8)
    Write-Host "已打补丁：apply:w -> apply:d"
} else {
    Write-Host "警告：未匹配到 apply 尾串，新版本可能已改结构，需人工确认。"
}

Write-Host ""
Write-Host "完成。客户端插件热重载即生效；若未生效，重启 DSH。"
Write-Host "注意：pnpm-lock.yaml 仍锁 1.9.104 —— 执行 dsh plugin add/remove cost-meter 后会回退，届时重跑本脚本。"
