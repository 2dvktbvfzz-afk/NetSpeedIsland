# 清理 Synapse 画布中 "C:\Users\qiugo\Downloads\ds工作区" 的残留卡片
# 必须在 DeepSeek Harness 完全退出后运行，否则会被运行中的进程写回。
# 用法：右键 → 使用 PowerShell 运行；或 pwsh -File 本文件

$ErrorActionPreference = 'Stop'

$running = Get-Process -Name 'DeepSeek Harness' -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "检测到 DeepSeek Harness 仍在运行（PID: $($running.Id -join ', ')）。" -ForegroundColor Yellow
    Write-Host "请完全退出 DSH 后再运行本脚本，否则改动会被进程写回。" -ForegroundColor Yellow
    Read-Host "按回车退出"
    exit 1
}

$sf = 'C:\Users\qiugo\.dsh\synapse\workspaces.json'
$wf = 'C:\Users\qiugo\.dsh\storages\workspace.json'
$stamp = Get-Date -Format 'yyyyMMddHHmmss'

# --- synapse ---
if (Test-Path $sf) {
    Copy-Item $sf "$sf.bak-$stamp" -Force
    $j = Get-Content $sf -Raw -Encoding UTF8 | ConvertFrom-Json
    $before = @($j.workspaces).Count
    $j.workspaces = @($j.workspaces | Where-Object { $_.cwd -notlike '*Downloads\ds*' })
    $after = @($j.workspaces).Count
    $out = $j | ConvertTo-Json -Depth 100 -Compress
    [System.IO.File]::WriteAllText($sf, $out, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "synapse: workspaces $before -> $after" -ForegroundColor Green
}

# --- workspace index（幂等，已清理过则无变化）---
if (Test-Path $wf) {
    Copy-Item $wf "$wf.bak-$stamp" -Force
    $lines = [System.Collections.Generic.List[string]](Get-Content $wf -Encoding UTF8)
    $start = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^\s*"3e651973-c90f-43ae-99dc-48fd19be881b":\s*\{') { $start = $i; break }
    }
    if ($start -ge 0) {
        $end = -1
        for ($k = $start + 1; $k -lt $lines.Count; $k++) {
            if ($lines[$k] -match '^\s{6}\},\s*$') { $end = $k; break }
        }
        if ($end -gt $start) { $lines.RemoveRange($start, $end - $start + 1) }
        for ($i = $lines.Count - 1; $i -ge 0; $i--) {
            if ($lines[$i] -match '"3e651973-c90f-43ae-99dc-48fd19be881b"') { $lines.RemoveAt($i) }
        }
        [System.IO.File]::WriteAllLines($wf, $lines, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "workspace.json: 已移除该工作区条目" -ForegroundColor Green
    } else {
        Write-Host "workspace.json: 无残留，跳过" -ForegroundColor DarkGray
    }
}

# --- 校验 ---
$chkS = Get-Content $sf -Raw -Encoding UTF8
$chkW = Get-Content $wf -Raw -Encoding UTF8
Write-Host ""
Write-Host "synapse 仍含 Downloads: $($chkS -match 'Downloads')"
Write-Host "workspace.json 仍含 Downloads: $($chkW -match 'Downloads')"
Write-Host ""
Write-Host "完成。现在可以重新打开 DSH。" -ForegroundColor Cyan
Read-Host "按回车退出"
