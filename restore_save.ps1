#requires -version 5.1
# 还原存档：把真实存档退回到「隔离启动」拍下的快照状态。
# 会先把当前存档另存一份（pre_restore_时间戳），可以反悔。

param(
    [string]$Snapshot = "",
    [switch]$List,
    [switch]$Yes
)

$ErrorActionPreference = 'Stop'
$Kit = $PSScriptRoot
$ProjectName = 'PUKEY_GODDESS_SHOT_TRICK'
$SaveRoot = Join-Path $Kit 'save_backups'
$RealSaved = Join-Path (Join-Path $env:LOCALAPPDATA $ProjectName) 'Saved'

function Say($m, $c = 'Gray') { Write-Host $m -ForegroundColor $c }
function Head($m) { Write-Host ''; Write-Host ("=" * 62) -ForegroundColor DarkCyan; Write-Host $m -ForegroundColor Cyan; Write-Host ("=" * 62) -ForegroundColor DarkCyan }
function Die($m) { Write-Host ''; Write-Host ("[错误] " + $m) -ForegroundColor Red; exit 1 }

Head "还原存档"

if (-not (Test-Path $SaveRoot)) { Die "还没有任何快照。先用「isolated_start.cmd」启动一次游戏。" }

$snaps = @(Get-ChildItem $SaveRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike 'pre_restore_*' } | Sort-Object Name -Descending)
if ($snaps.Count -eq 0) { Die "快照目录是空的。" }

if ($List) {
    Say "可用快照："
    foreach ($s in $snaps) {
        $fp = ''
        $mk = Join-Path $s.FullName 'fingerprint.txt'
        if (Test-Path $mk) { $fp = (Get-Content $mk -Raw).Trim() }
        Say ("  " + $s.Name + "   " + $fp) 'White'
    }
    exit 0
}

$target = $null
if ($Snapshot -ne "") {
    $target = $snaps | Where-Object { $_.Name -eq $Snapshot } | Select-Object -First 1
    if (-not $target) { Die ("找不到快照: " + $Snapshot + "  （用 -List 查看）") }
} else {
    $target = $snaps[0]
}

Say ("使用快照 : " + $target.FullName)
if (-not (Test-Path (Join-Path $target.FullName 'Saved'))) { Die "该快照里没有 Saved 目录。" }

if (Get-Process -Name "PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping" -ErrorAction SilentlyContinue) {
    Die "游戏正在运行，请先完全退出再还原（否则文件被占用）。"
}

if (-not $Yes) {
    Say ""
    Say "这会用快照覆盖当前的真实存档目录：" 'Yellow'
    Say ("  " + $RealSaved) 'Yellow'
    $ans = Read-Host "确认？输入 y 继续"
    if ($ans -notmatch '^[yY]') { Say "已取消。"; exit 0 }
}

# 先保住当前状态
if (Test-Path $RealSaved) {
    $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $keep = Join-Path $SaveRoot ("pre_restore_" + $stamp)
    New-Item -ItemType Directory -Force -Path $keep | Out-Null
    Copy-Item $RealSaved (Join-Path $keep 'Saved') -Recurse -Force
    Say ("当前状态已另存: " + $keep) 'DarkGray'
    Remove-Item $RealSaved -Recurse -Force
}

$parent = Split-Path $RealSaved -Parent
New-Item -ItemType Directory -Force -Path $parent | Out-Null
Copy-Item (Join-Path $target.FullName 'Saved') $RealSaved -Recurse -Force

Say ""
Say ("已还原到快照: " + $target.Name) 'Green'
Say "提示: Steam 云如果开着，下次同步可能又把它覆盖回来；彻底隔离请在 Steam 里关闭该游戏的『Steam 云』。" 'Yellow'
