# =============================================================================
# OPERATOR 繁體中文（台灣軍武術語）漢化包 - 一鍵安裝程式
# 適用版本: OPERATOR V10 (Unity 6.6 IL2CPP x64, Steam AppID: 1913370)
# 內建元件: BepInEx 6 IL2CPP (#794) + XUnity.AutoTranslator v5.6.4 (IL2CPP)
# =============================================================================

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"

try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} catch {
}

$BepInExUrl = "https://builds.bepinex.dev/projects/bepinex_be/794/BepInEx-Unity.IL2CPP-win-x64-6.0.0-be.794%2B54792c7.zip"
$XUnityUrl  = "https://github.com/bbepis/XUnity.AutoTranslator/releases/download/v5.6.4/XUnity.AutoTranslator-BepInEx-IL2CPP-5.6.4.zip"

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

function Copy-TreePreservingUserFile {
    param(
        [string]$SourceDir,
        [string]$DestDir,
        [string]$PreserveRelativePath
    )
    $srcFull = [System.IO.Path]::GetFullPath($SourceDir).TrimEnd('\')
    $items = Get-ChildItem -LiteralPath $srcFull -Recurse -Force
    foreach ($item in $items) {
        $rel = $item.FullName.Substring($srcFull.Length).TrimStart('\')
        $target = Join-Path $DestDir $rel
        if ($item.PSIsContainer) {
            if (-not (Test-Path -LiteralPath $target)) {
                New-Item -ItemType Directory -Path $target -Force | Out-Null
            }
        } else {
            if (-not [string]::IsNullOrEmpty($PreserveRelativePath) -and
                $rel.Equals($PreserveRelativePath, [System.StringComparison]::OrdinalIgnoreCase) -and
                (Test-Path -LiteralPath $target)) {
                Write-Host "  [保留] 既有翻譯快取: $rel" -ForegroundColor DarkGray
                continue
            }
            $parentDir = Split-Path -Path $target -Parent
            if (-not (Test-Path -LiteralPath $parentDir)) {
                New-Item -ItemType Directory -Path $parentDir -Force | Out-Null
            }
            Copy-Item -LiteralPath $item.FullName -Destination $target -Force
        }
    }
}

Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  OPERATOR 繁體中文漢化包 - 一鍵安裝程式 (Taiwan zh-TW)" -ForegroundColor Cyan
Write-Host "  BepInEx 6 IL2CPP #794 + XUnity.AutoTranslator v5.6.4" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

# 檢查遊戲是否正在執行
$runningProc = Get-Process -Name "OPERATOR" -ErrorAction SilentlyContinue
if ($runningProc) {
    Write-Host "[警告] 偵測到 OPERATOR.exe 正在執行中！" -ForegroundColor Yellow
    Write-Host "請先關閉遊戲再繼續安裝，以免檔案被鎖定導致安裝失敗。" -ForegroundColor Yellow
    $ansRun = Read-Host "關閉遊戲後按 Enter 繼續，或輸入 N 取消"
    if ($ansRun -match '^[nN]') {
        exit 1
    }
}

# 自動偵測 OPERATOR 安裝路徑
$gameDir = Find-OperatorDir
if ($gameDir) {
    Write-Host "[偵測成功] 找到 OPERATOR 安裝目錄：" -ForegroundColor Green
    Write-Host "  $gameDir" -ForegroundColor White
    $confirm = Read-Host "確定安裝到此目錄嗎？(直接按 Enter 或輸入 Y 確認，或貼上其他路徑)"
    if (-not [string]::IsNullOrWhiteSpace($confirm) -and ($confirm -notmatch '^[yY]$')) {
        $gameDir = $confirm.Trim().Trim('"').TrimEnd('\')
    }
} else {
    Write-Host "[未自動偵測到] 找不到 Steam 的 OPERATOR 安裝目錄。" -ForegroundColor Yellow
    Write-Host "請在 Steam 對 OPERATOR 按右鍵 -> 管理 -> 瀏覽本機檔案，然後將資料夾路徑貼上（或拖曳資料夾到此視窗）："
    $manual = Read-Host "OPERATOR 資料夾路徑"
    $gameDir = $manual.Trim().Trim('"').TrimEnd('\')
}

if ([string]::IsNullOrWhiteSpace($gameDir) -or -not (Test-Path -LiteralPath (Join-Path $gameDir "OPERATOR.exe"))) {
    Write-Host ""
    Write-Host "[錯誤] 在 '$gameDir' 中找不到 OPERATOR.exe，請確認路徑是否正確。" -ForegroundColor Red
    exit 1
}

# 檢查 MelonLoader 衝突
$hasMelonDir = Test-Path -LiteralPath (Join-Path $gameDir "MelonLoader")
$hasVersionDll = Test-Path -LiteralPath (Join-Path $gameDir "version.dll")
if ($hasMelonDir -or $hasVersionDll) {
    Write-Host ""
    Write-Host "[衝突警告] 偵測到遊戲目錄內已有 MelonLoader 相關檔案：" -ForegroundColor Yellow
    if ($hasMelonDir) { Write-Host "  - MelonLoader 資料夾" -ForegroundColor Yellow }
    if ($hasVersionDll) { Write-Host "  - version.dll" -ForegroundColor Yellow }
    Write-Host "BepInEx 與 MelonLoader 不建議同時混用，可能會導致遊戲無法啟動或閃退。" -ForegroundColor Yellow
    $ansConflict = Read-Host "是否仍要繼續安裝？(Y/N，預設 N)"
    if ($ansConflict -notmatch '^[yY]$') {
        Write-Host "已取消安裝。" -ForegroundColor Cyan
        exit 0
    }
}

# 判斷 FullPack (離線) 或 LightPack (線上自動下載) 模式
$payloadDir = Join-Path $PSScriptRoot "payload"
$configBepDir = Join-Path $PSScriptRoot "config\BepInEx"
$isFullPack = Test-Path -LiteralPath (Join-Path $payloadDir "winhttp.dll")

# 先備份既有的 AutoTranslatorConfig.ini
$existingCfg = Join-Path $gameDir "BepInEx\config\AutoTranslatorConfig.ini"
if (Test-Path -LiteralPath $existingCfg) {
    $bakCfg = "$existingCfg.bak"
    Copy-Item -LiteralPath $existingCfg -Destination $bakCfg -Force
    Write-Host "[備份] 已將既有設定檔備份至: BepInEx\config\AutoTranslatorConfig.ini.bak" -ForegroundColor DarkCyan
}

Write-Host ""
if ($isFullPack) {
    Write-Host "[離線完整包模式] 正在安裝 BepInEx 6、XUnity.AutoTranslator 與繁體中文設定..." -ForegroundColor Cyan
    Copy-TreePreservingUserFile -SourceDir $payloadDir -DestDir $gameDir -PreserveRelativePath "BepInEx\Translation\zh-TW\Text\_AutoGeneratedTranslations.txt"
} else {
    Write-Host "[線上輕量包模式] 未偵測到離線 payload，正在從官方來源下載必要元件..." -ForegroundColor Cyan
    if (-not (Test-Path -LiteralPath (Join-Path $configBepDir "config\AutoTranslatorConfig.ini"))) {
        Write-Host "[錯誤] 找不到 config\BepInEx\config\AutoTranslatorConfig.ini，請確認壓縮檔已完整解壓縮。" -ForegroundColor Red
        exit 1
    }

    $tempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("operator_zhTW_" + [System.Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
    try {
        $bepZip = Join-Path $tempDir "BepInEx-IL2CPP.zip"
        $xuaZip = Join-Path $tempDir "XUnity-AutoTranslator-IL2CPP.zip"

        Write-Host "  (1/4) 正在下載 BepInEx 6 IL2CPP (#794)..." -ForegroundColor White
        Invoke-WebRequest -Uri $BepInExUrl -OutFile $bepZip -UseBasicParsing

        Write-Host "  (2/4) 正在下載 XUnity.AutoTranslator v5.6.4 (IL2CPP)..." -ForegroundColor White
        Invoke-WebRequest -Uri $XUnityUrl -OutFile $xuaZip -UseBasicParsing

        Write-Host "  (3/4) 正在解壓縮 BepInEx 與 XUnity.AutoTranslator 到遊戲目錄..." -ForegroundColor White
        Expand-Archive -LiteralPath $bepZip -DestinationPath $gameDir -Force
        Expand-Archive -LiteralPath $xuaZip -DestinationPath $gameDir -Force

        Write-Host "  (4/4) 正在套用 OPERATOR 繁體中文設定與精翻詞庫..." -ForegroundColor White
        Copy-TreePreservingUserFile -SourceDir $configBepDir -DestDir (Join-Path $gameDir "BepInEx") -PreserveRelativePath "Translation\zh-TW\Text\_AutoGeneratedTranslations.txt"
    } finally {
        if (Test-Path -LiteralPath $tempDir) {
            Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

# 寫入安裝清單供移除程式識別
$manifestPath = Join-Path $gameDir "BepInEx\operator_zhTW_manifest.txt"
$manifestContent = @(
    "pack=OPERATOR_zhTW"
    "mode=" + ($(if ($isFullPack) { "FullPack" } else { "LightPack" }))
    "bepinex_build=6.0.0-be.794+54792c7"
    "xunity_version=5.6.4"
    "installed_at=" + (Get-Date -Format "yyyy-MM-dd HH:mm:ss")
    "files=winhttp.dll,doorstop_config.ini,.doorstop_version,changelog.txt,dotnet,BepInEx"
) -join "`r`n"
[System.IO.File]::WriteAllText($manifestPath, $manifestContent + "`r`n", (New-Object System.Text.UTF8Encoding($true)))

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  安裝完成！OPERATOR 繁體中文漢化已就緒" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""
Write-Host "重要提醒：" -ForegroundColor Yellow
Write-Host "  1. 第一次啟動遊戲時，請「保持網路連線」，BepInEx 會自動產生 IL2CPP"
Write-Host "     對應檔（跳出黑色主控台視窗屬正常現象），約需 1 到 3 分鐘，請耐心等待。"
Write-Host "  2. 之後每次啟動都會很快。"
Write-Host "  3. 若遇 Windows「智慧型應用程式控制」擋住 GameAssembly.dll，請參考"
Write-Host "     README_繁體中文說明.md。"
Write-Host ""
Write-Host "遊戲內快捷鍵：" -ForegroundColor Cyan
Write-Host "  ALT + 0   開啟 / 關閉 XUnity.AutoTranslator 設定視窗"
Write-Host "  ALT + T   即時切換 中文 / 英文原文"
Write-Host "  ALT + R   重新載入翻譯詞庫（修改 .txt 後立即生效）"
Write-Host "  ALT + U   手動掃描目前畫面上未被自動抓取的文字"
Write-Host ""
Write-Host "祝你在 OPERATOR 行動順利！" -ForegroundColor Green
Write-Host ""
Read-Host "按 Enter 鍵關閉視窗"
