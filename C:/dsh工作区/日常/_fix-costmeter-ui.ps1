# 修复 cost-meter 面板不显示（余额 / 每对话成本空白）
# 原因：宿主从 app.asar 换成 app 目录后，浏览器仍持有旧版本的客户端插件 bundle。
# 必须在 DeepSeek Harness 完全退出后运行。

$ErrorActionPreference = 'Stop'

$running = Get-Process -Name 'DeepSeek Harness' -ErrorAction SilentlyContinue
if ($running) {
    Write-Host "DeepSeek Harness 仍在运行（PID: $($running.Id -join ', ')）。" -ForegroundColor Yellow
    Write-Host "请完全退出（托盘也要退）后再运行本脚本。" -ForegroundColor Yellow
    Read-Host "按回车退出"
    exit 1
}

$base = 'C:\Users\qiugo\AppData\Roaming\@deepseek-ai\dsh-desktop'
$targets = @('Code Cache', 'Cache', 'GPUCache', 'GrShaderCache', 'DawnGraphiteCache', 'DawnWebGPUCache', 'ShaderCache')

foreach ($t in $targets) {
    $p = Join-Path $base $t
    if (Test-Path $p) {
        $size = [math]::Round(((Get-ChildItem $p -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum) / 1MB, 1)
        Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host ("removed {0,-20} {1} MB" -f $t, $size) -ForegroundColor Green
    }
}

Write-Host ""
Write-Host "客户端缓存已清空（Local Storage 和登录状态保留）。" -ForegroundColor Cyan
Write-Host "现在重新打开 DeepSeek Harness，cost-meter 会重新加载最新 bundle。" -ForegroundColor Cyan
Read-Host "按回车退出"
