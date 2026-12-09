#requires -version 5.1
# 隔离启动：先给真实存档拍一张快照，再启动游戏。
# 玩完关掉游戏，运行「restore_save.cmd」就能把存档退回到启动前的状态。

param(
    [string]$GamePath = "",
    [switch]$Force,
    [switch]$NoLaunch
)

$ErrorActionPreference = 'Stop'
$Kit = $PSScriptRoot
$ProjectName = 'PUKEY_GODDESS_SHOT_TRICK'
$SaveRoot = Join-Path $Kit 'save_backups'
$RealSaved = Join-Path (Join-Path $env:LOCALAPPDATA $ProjectName) 'Saved'

function Say($m, $c = 'Gray') { Write-Host $m -ForegroundColor $c }
function Head($m) { Write-Host ''; Write-Host ("=" * 62) -ForegroundColor DarkCyan; Write-Host $m -ForegroundColor Cyan; Write-Host ("=" * 62) -ForegroundColor DarkCyan }
function Die($m) { Write-Host ''; Write-Host ("[错误] " + $m) -ForegroundColor Red; exit 1 }

function Find-Game {
    if ($GamePath -ne "") {
        if (Test-Path $GamePath) { return (Resolve-Path $GamePath).Path }
        Die "指定的路径不存在: $GamePath"
    }
    $steam = $null
    foreach ($k in @('HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam')) {
        try { $p = (Get-ItemProperty -Path $k -ErrorAction Stop).SteamPath; if ($p -and (Test-Path $p)) { $steam = $p; break } } catch { }
    }
    $libs = @()
    if ($steam) {
        $libs += $steam
        $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            foreach ($m in [regex]::Matches((Get-Content $vdf -Raw), '"path"\s+"([^"]+)"')) { $libs += ($m.Groups[1].Value -replace '\\\\', '\') }
        }
    }
    foreach ($l in ($libs | Select-Object -Unique)) {
        $cand = Join-Path $l 'steamapps\common\PUKEY_GODDESS_SHOT_TRICK'
        if (Test-Path (Join-Path $cand 'PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64\PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe')) { return (Resolve-Path $cand).Path }
    }
    return $null
}

function Get-SavedFingerprint {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return 'none' }
    $files = Get-ChildItem $Path -Recurse -File -ErrorAction SilentlyContinue
    if (-not $files) { return 'empty' }
    $max = ($files | Measure-Object LastWriteTime -Maximum).Maximum
    return ("" + $files.Count + "|" + $files.Length + "|" + $max.Ticks)
}

Head "隔离启动 · 存档快照"

$game = Find-Game
if (-not $game) { Die "没找到游戏，请用 -GamePath 指定。" }
$win64 = Join-Path $game 'PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64'
$exe = Join-Path $win64 'PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe'

if (Get-Process -Name "PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping" -ErrorAction SilentlyContinue) {
    Die "游戏已经在运行。请先完全退出。"
}

Say ("游戏      : " + $game)
Say ("真实存档  : " + $RealSaved)
Say ("快照保存到: " + $SaveRoot)

if (-not (Test-Path $RealSaved)) {
    Say ""
    Say "真实存档目录还不存在（可能没玩过）。将不创建快照。" 'Yellow'
} else {
    New-Item -ItemType Directory -Force -Path $SaveRoot | Out-Null
    $fp = Get-SavedFingerprint $RealSaved
    $latest = Get-ChildItem $SaveRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
    $need = $true
    if ($latest) {
        $marker = Join-Path $latest.FullName 'fingerprint.txt'
        if (Test-Path $marker) {
            $old = (Get-Content $marker -Raw).Trim()
            if ($old -eq $fp) { $need = $false }
        }
    }
    if ($need) {
        $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $dir = Join-Path $SaveRoot $stamp
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
        Copy-Item $RealSaved (Join-Path $dir 'Saved') -Recurse -Force
        Set-Content -Path (Join-Path $dir 'fingerprint.txt') -Value $fp -Encoding UTF8
        Say ("已创建快照: " + $dir) 'Green'
    } else {
        Say ("存档自上次快照后没变化，跳过（" + $latest.Name + "）") 'DarkGray'
    }
}

# Steam 云提示
try {
    $steamUser = (Get-ItemProperty 'HKCU:\Software\Valve\Steam\ActiveProcess' -ErrorAction Stop).ActiveUser
    $steamPath = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction Stop).SteamPath
    if ($steamUser -and $steamUser -ne 0 -and $steamPath) {
        $remote = Join-Path $steamPath ("userdata\" + $steamUser + "\4150720")
        if (Test-Path $remote) {
            Say ""
            Say "Steam 云存档目录存在：" 'Yellow'
            Say ("  " + $remote) 'DarkGray'
            Say "  想在云端也完全不留痕：Steam 库 → 右键游戏 → 属性 → 通用 → 取消勾选『Steam 云』" 'DarkGray'
        }
    }
} catch { }

Say ""
Say "正在启动游戏..." 'White'
Say "玩完请完全退出游戏，然后运行「restore_save.cmd」。" 'White'
if ($NoLaunch) {
    Say "[NoLaunch] 只做快照，不启动游戏" 'DarkGray'
} else {
    Start-Process -FilePath $exe -WorkingDirectory $win64
}
