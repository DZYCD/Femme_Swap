#requires -version 5.1
# PUKEY GODDESS SHOT TRICK - MovieSwap 一键安装脚手架
# 用法:
#   双击 install.cmd
#   或 powershell -ExecutionPolicy Bypass -File install.ps1 [-GamePath "游戏根目录"] [-DryRun] [-Uninstall]

param(
    [string]$GamePath = "",
    [switch]$DryRun,
    [switch]$Uninstall,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'
$Kit = $PSScriptRoot
$DropDir = Join-Path $Kit 'videos'
$CoreDir = Join-Path $Kit 'core'

function Say($msg, $color = 'Gray') { Write-Host $msg -ForegroundColor $color }
function Head($msg) { Write-Host ''; Write-Host ("=" * 62) -ForegroundColor DarkCyan; Write-Host $msg -ForegroundColor Cyan; Write-Host ("=" * 62) -ForegroundColor DarkCyan }
function Die($msg) { Write-Host ''; Write-Host ("[错误] " + $msg) -ForegroundColor Red; exit 1 }

# ---------------------------------------------------------------- 找游戏
function Find-Game {
    if ($GamePath -ne "") {
        if (Test-Path $GamePath) { return (Resolve-Path $GamePath).Path }
        Die "指定的路径不存在: $GamePath"
    }
    $steam = $null
    foreach ($k in @('HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'HKLM:\SOFTWARE\Valve\Steam')) {
        try {
            $p = (Get-ItemProperty -Path $k -ErrorAction Stop).SteamPath
            if ($p -and (Test-Path $p)) { $steam = $p; break }
        } catch { }
    }
    $libs = @()
    if ($steam) { $libs += $steam }
    if ($steam) {
        $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            $raw = Get-Content $vdf -Raw
            foreach ($m in [regex]::Matches($raw, '"path"\s+"([^"]+)"')) {
                $libs += ($m.Groups[1].Value -replace '\\\\', '\')
            }
        }
    }
    $libs += @('C:\Program Files (x86)\Steam', 'D:\Steam', 'D:\SteamLibrary', 'E:\SteamLibrary')
    foreach ($l in ($libs | Select-Object -Unique)) {
        $cand = Join-Path $l 'steamapps\common\PUKEY_GODDESS_SHOT_TRICK'
        $exe = Join-Path $cand 'PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64\PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe'
        if (Test-Path $exe) { return (Resolve-Path $cand).Path }
    }
    return $null
}

$game = Find-Game
if (-not $game) {
    Die "没找到游戏。请用 -GamePath 手动指定游戏根目录（含 PUKEY_GODDESS_SHOT_TRICK 文件夹和 exe 的那一层）。"
}

$win64 = Join-Path $game 'PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64'
$exe = Join-Path $win64 'PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe'
if (-not (Test-Path $exe)) { Die "游戏目录结构不对，找不到: $exe" }

$movieRoot = Join-Path $win64 'ue4ss\Mods\MovieSwap\Movies\Bacchus\Movie'
$famDir = Join-Path $movieRoot 'Fam'
$msDir = Join-Path $win64 'ue4ss\Mods\MovieSwap'

$verFile = Join-Path $Kit "VERSION"
$ver = if (Test-Path $verFile) { (Get-Content $verFile -Raw).Trim() } else { "v?" }
Head ("femme_swap " + $ver + "  ·  PUKEY GODDESS SHOT TRICK")
Say ("游戏目录 : " + $game)
Say ("Win64    : " + $win64)

$proc = Get-Process -Name "PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping" -ErrorAction SilentlyContinue
if ($proc -and -not $DryRun -and -not $Force) { Die "游戏正在运行，请先完全关闭游戏再安装。" }

# ---------------------------------------------------------------- 卸载
if ($Uninstall) {
    Head "卸载"
    $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $bak = Join-Path $env:TEMP ("pukey_movswap_backup_" + $stamp)
    New-Item -ItemType Directory -Force -Path $bak | Out-Null
    foreach ($n in @('dwmapi.dll', 'ue4ss')) {
        $t = Join-Path $win64 $n
        if (Test-Path $t) {
            if ($DryRun) { Say ("[预览] 会移动 " + $t + " -> " + $bak) }
            else { Move-Item $t $bak -Force; Say ("已移出 " + $n) 'Yellow' }
        }
    }
    Say ("备份位置: " + $bak) 'Green'
    Say "已恢复原状，游戏可正常启动。" 'Green'
    exit 0
}

# ---------------------------------------------------------------- 备份
Head "第 1 步 / 备份现有文件"
$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$bak = Join-Path $env:TEMP ("pukey_movswap_backup_" + $stamp)
if (-not $DryRun) {
    New-Item -ItemType Directory -Force -Path $bak | Out-Null
    foreach ($n in @('dwmapi.dll', 'ue4ss')) {
        $t = Join-Path $win64 $n
        if (Test-Path $t) { Copy-Item $t $bak -Recurse -Force; Say ("已备份 " + $n) }
    }
    Say ("备份目录: " + $bak) 'DarkGray'
} else { Say "[预览] 跳过备份" }

# ---------------------------------------------------------------- UE4SS
Head "第 2 步 / 安装 UE4SS"
$zip = Get-ChildItem $CoreDir -Filter "UE4SS*.zip" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $zip) { Die "core 目录里缺少 UE4SS 的 zip 包。" }
Say ("使用 " + $zip.Name)

$tmp = Join-Path $env:TEMP ("ue4ss_extract_" + $stamp)
if (Test-Path (Join-Path $win64 'ue4ss\UE4SS.dll')) {
    Say "已存在 UE4SS，将覆盖升级（保留其它 mod）" 'Yellow'
}
if (-not $DryRun) {
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    Expand-Archive -Path $zip.FullName -DestinationPath $tmp -Force
    $root = $tmp
    if (-not (Test-Path (Join-Path $root 'dwmapi.dll'))) {
        $inner = Get-ChildItem $root -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'dwmapi.dll') } | Select-Object -First 1
        if ($inner) { $root = $inner.FullName }
    }
    if (-not (Test-Path (Join-Path $root 'dwmapi.dll'))) { Die "UE4SS 包里没找到 dwmapi.dll，包不完整。" }
    try {
        Copy-Item (Join-Path $root 'dwmapi.dll') $win64 -Force
        Copy-Item (Join-Path $root 'ue4ss') $win64 -Recurse -Force
    } catch {
        Die "写入游戏目录失败，文件被占用。请完全退出游戏（含后台进程）后重试。`n$($_.Exception.Message)"
    }
    Say "UE4SS 已安装" 'Green'
} else { Say "[预览] 会解压 UE4SS 到 Win64" }

# ---------------------------------------------------------------- mods.txt
Head "第 3 步 / 配置 mods.txt"
$modsTxt = Join-Path $win64 'ue4ss\Mods\mods.txt'
$blocked = @('CheatManagerEnablerMod', 'ConsoleCommandsMod', 'ConsoleEnablerMod')
$enabledMods = @('MovieSwap', 'FamSwap')

function Set-ModLines {
    param([string[]]$Lines)
    $out = New-Object System.Collections.Generic.List[string]
    $seen = @{}
    foreach ($l in $Lines) {
        if ([string]::IsNullOrWhiteSpace($l)) { continue }
        $m = [regex]::Match($l, '^\s*([A-Za-z0-9_]+)\s*:\s*([01])\s*$')
        if ($m.Success) {
            $name = $m.Groups[1].Value
            if ($blocked -contains $name) { $l = "$name : 0" }
            if ($enabledMods -contains $name) { $l = "$name : 1" }
            $seen[$name] = $true
        }
        $out.Add($l)
    }
    foreach ($mod in $enabledMods) {
        if (-not $seen.ContainsKey($mod)) {
            $idx = $out.FindIndex({ param($x) $x -match '^\s*;' })
            if ($idx -lt 0) { $out.Add("$mod : 1") } else { $out.Insert($idx, "$mod : 1") }
        }
    }
    return $out
}

if ($DryRun) {
    Say "[预览] 会关闭 3 个示例 mod 并启用 MovieSwap"
} elseif (Test-Path $modsTxt) {
    $new = Set-ModLines -Lines (Get-Content $modsTxt)
    Set-Content -Path $modsTxt -Value $new -Encoding UTF8
    Say "mods.txt 已更新" 'Green'
} else {
    $new = Set-ModLines -Lines @()
    Set-Content -Path $modsTxt -Value $new -Encoding UTF8
    Say "已生成 mods.txt" 'Green'
}

# ---------------------------------------------------------------- MovieSwap
Head "第 4 步 / 安装 MovieSwap"
$msSrc = Join-Path $CoreDir 'MovieSwap'
if (-not (Test-Path (Join-Path $msSrc 'Scripts\main.lua'))) { Die "core\MovieSwap\Scripts\main.lua 缺失。" }
if (-not $DryRun) {
    New-Item -ItemType Directory -Force -Path (Join-Path $msDir 'Scripts') | Out-Null
    Copy-Item (Join-Path $msSrc 'Scripts\main.lua') (Join-Path $msDir 'Scripts\main.lua') -Force
    if (-not (Test-Path (Join-Path $msDir 'enabled.txt'))) { Set-Content -Path (Join-Path $msDir 'enabled.txt') -Value '' -NoNewline -Encoding UTF8 }
    Say "MovieSwap 已安装" 'Green'
} else { Say "[预览] 会复制 MovieSwap" }

# ---------------------------------------------------------------- FamSwap（立绘）
Head "第 4b 步 / 安装 FamSwap（吧台立绘 + 桌面静图）"
$fsSrc = Join-Path $CoreDir 'FamSwap'
$fsDir = Join-Path $win64 'ue4ss\Mods\FamSwap'
$artSrc = Join-Path $Kit 'art'
if (Test-Path (Join-Path $fsSrc 'Scripts\main.lua')) {
    if (-not $DryRun) {
        New-Item -ItemType Directory -Force -Path (Join-Path $fsDir 'Scripts') | Out-Null
        Copy-Item (Join-Path $fsSrc 'Scripts\main.lua') (Join-Path $fsDir 'Scripts\main.lua') -Force
        [System.IO.File]::WriteAllBytes((Join-Path $fsDir 'enabled.txt'), @())
        if (Test-Path (Join-Path $fsSrc 'settings.lua')) {
            Copy-Item (Join-Path $fsSrc 'settings.lua') (Join-Path $fsDir 'settings.lua') -Force
        }
        Say "FamSwap 已安装（GameMode=idle，视频优先）" 'Green'
        $want = @('bar.png', 'bar.jpg', 'game.png', 'game.jpg')
        $artFiles = @(Get-ChildItem $artSrc -File -ErrorAction SilentlyContinue | Where-Object { $want -contains $_.Name })
        if ($artFiles.Count -eq 0) {
            Say "art里没有 bar.png / game.png，跳过（游戏保持原立绘）" 'DarkGray'
        } else {
            foreach ($a in $artFiles) {
                Copy-Item $a.FullName (Join-Path $fsDir $a.Name) -Force
                Say ("已投放立绘: " + $a.Name) 'Green'
            }
        }
    } else { Say "[预览] 会安装 FamSwap 并投放立绘" }
} else { Say "core\FamSwap 缺失，跳过" 'Yellow' }

# ---------------------------------------------------------------- 投放视频
Head "第 5 步 / 投放视频"

$known = @(
    'AllianceArts_logo_VI_short',
    'T_EVENT_010_090',
    'T_FAM_BOW_A',
    'T_FAM_CHEERS_A_TYPEA',
    'T_FAM_CHEERS_A_TYPEA_Still',
    'T_FAM_CHEERS_A_TYPEB',
    'T_FAM_CHEERS_A_TYPEC_01',
    'T_FAM_DRINK_A_KEY',
    'T_FAM_DRINK_A_TYPEA_01',
    'T_FAM_DRINK_A_TYPEA_02',
    'T_FAM_DRINK_A_TYPEC_01',
    'T_FAM_DRINK_A_TYPEC_02',
    'T_FAM_DRINK_B_TYPEA_01',
    'T_FAM_DRINK_B_TYPEA_02',
    'T_FAM_PUKE_A_03',
    'T_FAM_RESULT_A_TYPEA_02',
    'T_FAM_RESULT_A_TYPEB_02',
    'T_FAM_RESULT_A_TYPEC',
    'T_FAM_SHUFFLE_A_TYPEB',
    'T_FAM_STANDBY_A_TYPEA_01',
    'T_FAM_STANDBY_A_TYPEA_02',
    'T_FAM_STANDBY_A_TYPEA_03',
    'T_FAM_STANDBY_A_TYPEA_04',
    'T_FAM_STANDBY_A_TYPEA_05',
    'T_FAM_STANDBY_A_TYPEA_06',
    'T_FAM_STANDBY_A_TYPEA_07',
    'T_FAM_STANDBY_A_TYPEA_08',
    'T_FAM_STANDBY_A_TYPEA_09',
    'T_FAM_STANDBY_A_TYPEA_10',
    'T_FAM_STANDBY_A_TYPEA_11',
    'T_FAM_STANDBY_A_TYPEA_12',
    'T_FAM_STANDBY_A_TYPEA_13',
    'T_FAM_STANDBY_A_TYPEA_14',
    'T_FAM_STANDBY_A_TYPEA_15',
    'T_FAM_STANDBY_A_TYPEA_MABATAKI',
    'T_FAM_STANDBY_A_TYPEB',
    'T_FAM_STANDBY_A_TYPEB_02',
    'T_FAM_STANDBY_A_TYPEC_01',
    'T_FAM_STANDBY_A_TYPEC_03',
    'T_FAM_STANDBY_A_TYPEC_04',
    'T_FAM_STANDBY_A_TYPEC_05',
    'T_FAM_STANDBY_A_TYPEC_06',
    'T_FAM_STANDBY_A_TYPEC_07',
    'T_FAM_SUGGEST_A_TYPEA',
    'T_FAM_SUGGEST_A_TYPEB',
    'T_FAM_SUGGEST_A_TYPEC',
    'T_FAM_WIN_A_TYPEB',
    'T_FAM_YES_A_TYPEA',
    'T_FAM_YES_A_TYPEB',
    'T_FAM_YES_A_TYPEC',
    'T_PLAYER_BLOODVOMIT_A',
    'T_PLAYER_HAMMER_A',
    'T_PLAYER_ICEPICK_A',
    'T_PLAYER_LIGHTER_A',
    'T_PLAYER_PRAY_A',
    'T_PLAYER_PRAY_SOUL_A',
    'T_PLAYER_TWOHAND_A',
    'T_PRERENDER_CRIME',
    'T_PRERENDER_DOOR_OPEN',
    'T_PRERENDER_TITLE',
    'T_PRERENDER_TOILET_STAIRS'
)

if (-not (Test-Path $DropDir)) { New-Item -ItemType Directory -Force -Path $DropDir | Out-Null }
$files = @(Get-ChildItem $DropDir -Recurse -File -Filter *.mp4 -ErrorAction SilentlyContinue)
if ($files.Count -eq 0) {
    Say "投放文件夹里没有 mp4。" 'Yellow'
    Say ("把视频放到: " + $DropDir) 'Yellow'
} else {
    Say ("发现 " + $files.Count + " 个 mp4") 'White'
}

$copied = 0; $unknown = @(); $big = @()
foreach ($f in $files) {
    $rel = $f.FullName.Substring($DropDir.Length).TrimStart('\')
    $dir = [System.IO.Path]::GetDirectoryName($rel)
    if ([string]::IsNullOrEmpty($dir)) { $dest = Join-Path $famDir $f.Name }
    else { $dest = Join-Path $movieRoot (Join-Path $dir $f.Name) }

    $stem = [System.IO.Path]::GetFileNameWithoutExtension($f.Name)
    if ($known -notcontains $stem) { $unknown += $f.Name }
    if ((Get-Item $f.FullName).Length -lt 20KB) { $big += $f.Name }

    if ($DryRun) { Say ("[预览] " + $rel + "  ->  " + $dest) 'DarkGray' }
    else {
        New-Item -ItemType Directory -Force -Path (Split-Path $dest -Parent) | Out-Null
        Copy-Item $f.FullName $dest -Force
        $copied++
    }
}

if ($unknown.Count -gt 0) {
    Say ""; Say "以下文件名在游戏里找不到同名视频，不会被替换：" 'Yellow'
    $unknown | ForEach-Object { Say ("  ! " + $_) 'Yellow' }
    Say "（名字见 README.md 的「可替换清单」或 docs\original_videos.txt）" 'DarkGray'
}
if ($big.Count -gt 0) {
    Say ""; Say "以下文件小于 20KB，可能没生成完整：" 'Yellow'
    $big | ForEach-Object { Say ("  ! " + $_) 'Yellow' }
}

# ---------------------------------------------------------------- 存档基线快照
Head "第 6 步 / 存档基线快照"
$realSaved = Join-Path (Join-Path $env:LOCALAPPDATA 'PUKEY_GODDESS_SHOT_TRICK') 'Saved'
$saveRoot = Join-Path $Kit 'save_backups'
if (Test-Path $realSaved) {
    if (-not $DryRun) {
        New-Item -ItemType Directory -Force -Path $saveRoot | Out-Null
        $snap = Join-Path $saveRoot ("baseline_" + $stamp)
        if (-not (Test-Path $snap)) {
            Copy-Item $realSaved (Join-Path $snap 'Saved') -Recurse -Force -ErrorAction SilentlyContinue
            $files = Get-ChildItem (Join-Path $snap 'Saved') -Recurse -File -ErrorAction SilentlyContinue
            $fp = if ($files) { "" + $files.Count + "|" + $files.Length + "|" + ($files | Measure-Object LastWriteTime -Maximum).Maximum.Ticks } else { 'empty' }
            Set-Content -Path (Join-Path $snap 'fingerprint.txt') -Value $fp -Encoding UTF8
            Say ("已保存存档基线: " + $snap) 'Green'
        } else { Say "基线已存在，跳过" 'DarkGray' }
    } else { Say "[预览] 会保存一份存档基线" }
} else {
    Say "还没有存档目录（没玩过），跳过" 'DarkGray'
}
Say "mod 本身不会写存档；要彻底隔离，用「isolated_start.cmd」进游戏、玩完用「restore_save.cmd」回退。" 'DarkGray'

# ---------------------------------------------------------------- 完成
Head "完成"
if ($DryRun) { Say "预览模式，未做任何修改。" 'Cyan'; exit 0 }
Say ("已投放 " + $copied + " 个视频") 'Green'
Say ""
Say "进游戏后：" 'White'
Say "  1. 走到吧台触发对应动作，即刻生效" 'White'
Say "  2. 后加视频不用重启，游戏里按 F11 重新扫描" 'White'
Say "  3. 想看替换日志：Win64\ue4ss\UE4SS.log 里搜 [MovieSwap]" 'White'
Say ""
Say ("替换目录: " + $msDir + "\Movies") 'DarkGray'
Say ("卸载运行: uninstall.cmd") 'DarkGray'
