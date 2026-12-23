# =============================================================================
# OPERATOR 繁體中文漢化包 - 一鍵移除程式
# 提供兩種模式:
#   1. 僅移除漢化插件與翻譯檔（保留 BepInEx 供其他 Nexus Mods 使用）
#   2. 完整移除本漢化包安裝的所有元件（還原純淨遊戲目錄）
# =============================================================================

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"

function Find-OperatorDir {
    $steamRoots = New-Object System.Collections.Generic.List[string]

    $regChecks = @(
        @{ Path = "HKCU:\Software\Valve\Steam"; Name = "SteamPath" },
        @{ Path = "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam"; Name = "InstallPath" },
        @{ Path = "HKLM:\SOFTWARE\Valve\Steam"; Name = "InstallPath" }
    )
    foreach ($rc in $regChecks) {
        try {
            $val = (Get-ItemProperty -Path $rc.Path -Name $rc.Name -ErrorAction SilentlyContinue).($rc.Name)
            if (-not [string]::IsNullOrWhiteSpace($val)) {
                $normalized = ($val -replace '/', '\').TrimEnd('\')
                if ((Test-Path -LiteralPath $normalized) -and (-not $steamRoots.Contains($normalized))) {
                    $steamRoots.Add($normalized)
                }
            }
        } catch {
        }
    }

    $commonRoots = @(
        "C:\Program Files (x86)\Steam",
        "C:\Program Files\Steam",
        "C:\Steam",
        "C:\SteamLibrary",
        "D:\Steam",
        "D:\SteamLibrary",
        "E:\Steam",
        "E:\SteamLibrary",
        "F:\SteamLibrary"
    )
    foreach ($cr in $commonRoots) {
        if ((Test-Path -LiteralPath $cr) -and (-not $steamRoots.Contains($cr))) {
            $steamRoots.Add($cr)
        }
    }

    $libraryRoots = New-Object System.Collections.Generic.List[string]
    foreach ($sr in $steamRoots) {
        if (-not $libraryRoots.Contains($sr)) {
            $libraryRoots.Add($sr)
        }
        $vdfPath = Join-Path $sr "steamapps\libraryfolders.vdf"
        if (Test-Path -LiteralPath $vdfPath) {
            try {
                $vdfContent = Get-Content -LiteralPath $vdfPath -Raw -Encoding UTF8
                $regexMatches = [regex]::Matches($vdfContent, '"path"\s+"([^"]+)"')
                foreach ($m in $regexMatches) {
                    $libPath = ($m.Groups[1].Value -replace '\\\\', '\').TrimEnd('\')
                    if ((Test-Path -LiteralPath $libPath) -and (-not $libraryRoots.Contains($libPath))) {
                        $libraryRoots.Add($libPath)
                    }
                }
            } catch {
            }
        }
    }

    foreach ($lib in $libraryRoots) {
        $candidate = Join-Path $lib "steamapps\common\OPERATOR"
        $exePath = Join-Path $candidate "OPERATOR.exe"
        if (Test-Path -LiteralPath $exePath) {
            return $candidate
        }
    }
    return $null
}

function Remove-IfExists {
    param([string]$TargetPath)
    if (Test-Path -LiteralPath $TargetPath) {
        Remove-Item -LiteralPath $TargetPath -Recurse -Force
        Write-Host "  [已移除] $TargetPath" -ForegroundColor Gray
    }
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  OPERATOR 繁體中文漢化包 - 一鍵移除程式" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

$runningProc = Get-Process -Name "OPERATOR" -ErrorAction SilentlyContinue
if ($runningProc) {
    Write-Host "[警告] 偵測到 OPERATOR.exe 正在執行中，請先關閉遊戲再進行移除！" -ForegroundColor Yellow
    $ansRun = Read-Host "關閉遊戲後按 Enter 繼續，或輸入 N 取消"
    if ($ansRun -match '^[nN]') {
        exit 1
    }
}

$gameDir = Find-OperatorDir
if ($gameDir) {
    Write-Host "[偵測成功] 找到 OPERATOR 安裝目錄：" -ForegroundColor Green
    Write-Host "  $gameDir" -ForegroundColor White
    $confirm = Read-Host "是否從此目錄移除漢化？(直接按 Enter 或輸入 Y 確認，或貼上其他路徑)"
    if (-not [string]::IsNullOrWhiteSpace($confirm) -and ($confirm -notmatch '^[yY]$')) {
        $gameDir = $confirm.Trim().Trim('"').TrimEnd('\')
    }
} else {
    Write-Host "[未自動偵測到] 請輸入或拖曳 OPERATOR 資料夾路徑（內含 OPERATOR.exe）：" -ForegroundColor Yellow
    $manual = Read-Host "OPERATOR 資料夾路徑"
    $gameDir = $manual.Trim().Trim('"').TrimEnd('\')
}

if ([string]::IsNullOrWhiteSpace($gameDir) -or -not (Test-Path -LiteralPath (Join-Path $gameDir "OPERATOR.exe"))) {
    Write-Host "[錯誤] 在 '$gameDir' 中找不到 OPERATOR.exe。" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "請選擇移除方式：" -ForegroundColor Yellow
Write-Host "  [1] 僅移除漢化插件與繁體中文翻譯檔（保留 BepInEx 供其他 Mod 使用）"
Write-Host "  [2] 完整移除本漢化包安裝的所有元件（BepInEx + dotnet + winhttp.dll 等，還原純淨遊戲）"
Write-Host "  [0] 取消"
Write-Host ""
$choice = Read-Host "請輸入選項 (1 / 2 / 0)"

if ($choice -eq "1") {
    Write-Host ""
    Write-Host "正在移除 XUnity.AutoTranslator 與繁體中文翻譯檔..." -ForegroundColor Cyan
    Remove-IfExists (Join-Path $gameDir "BepInEx\plugins\XUnity.AutoTranslator")
    Remove-IfExists (Join-Path $gameDir "BepInEx\plugins\XUnity.ResourceRedirector")
    Remove-IfExists (Join-Path $gameDir "BepInEx\plugins\README (AutoTranslator).md")
    Remove-IfExists (Join-Path $gameDir "BepInEx\core\XUnity.Common.dll")
    Remove-IfExists (Join-Path $gameDir "BepInEx\Translation\zh-TW")
    Remove-IfExists (Join-Path $gameDir "BepInEx\operator_zhTW_manifest.txt")

    $cfgPath = Join-Path $gameDir "BepInEx\config\AutoTranslatorConfig.ini"
    $bakPath = "$cfgPath.bak"
    Remove-IfExists $cfgPath
    if (Test-Path -LiteralPath $bakPath) {
        Move-Item -LiteralPath $bakPath -Destination $cfgPath -Force
        Write-Host "  [已還原] AutoTranslatorConfig.ini.bak -> AutoTranslatorConfig.ini" -ForegroundColor DarkCyan
    }

    $transRoot = Join-Path $gameDir "BepInEx\Translation"
    if ((Test-Path -LiteralPath $transRoot) -and ((Get-ChildItem -LiteralPath $transRoot -Force | Measure-Object).Count -eq 0)) {
        Remove-IfExists $transRoot
    }

    Write-Host ""
    Write-Host "[完成] 已移除漢化插件與翻譯檔，BepInEx 本體已保留。" -ForegroundColor Green
} elseif ($choice -eq "2") {
    Write-Host ""
    Write-Host "[注意] 此操作將刪除整個 BepInEx 與 dotnet 資料夾；若您有裝其他 BepInEx Mod 也會一併移除。" -ForegroundColor Yellow
    $sure = Read-Host "確定要完整還原純淨遊戲目錄嗎？(Y/N)"
    if ($sure -notmatch '^[yY]$') {
        Write-Host "已取消移除。" -ForegroundColor Cyan
        exit 0
    }

    Write-Host ""
    Write-Host "正在完整移除 BepInEx 與漢化包檔案..." -ForegroundColor Cyan
    $targets = @(
        "BepInEx",
        "dotnet",
        "winhttp.dll",
        "doorstop_config.ini",
        ".doorstop_version",
        "changelog.txt"
    )
    foreach ($t in $targets) {
        Remove-IfExists (Join-Path $gameDir $t)
    }

    Write-Host ""
    Write-Host "[完成] 已移除全部漢化與 BepInEx 元件，遊戲目錄已還原為純淨狀態。" -ForegroundColor Green
} else {
    Write-Host "已取消移除。" -ForegroundColor Cyan
    exit 0
}

Write-Host ""
Read-Host "按 Enter 鍵關閉視窗"
