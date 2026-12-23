& {
  [Console]::OutputEncoding=[Text.Encoding]::UTF8
  $ErrorActionPreference='Stop'
  try{[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12}catch{}
  $bepUrl='https://builds.bepinex.dev/projects/bepinex_be/794/BepInEx-Unity.IL2CPP-win-x64-6.0.0-be.794%2B54792c7.zip'
  $xuaUrl='https://github.com/bbepis/XUnity.AutoTranslator/releases/download/v5.6.4/XUnity.AutoTranslator-BepInEx-IL2CPP-5.6.4.zip'
  $cppCoreUrl='https://nuget.samboy.dev/v3/package/samboy063.cpp2il.core/2022.1.0-development.1788/samboy063.cpp2il.core.2022.1.0-development.1788.nupkg'
  $libCppUrl='https://nuget.samboy.dev/v3/package/samboy063.libcpp2il/2022.1.0-development.1788/samboy063.libcpp2il.2022.1.0-development.1788.nupkg'
  if(Get-Process -Name 'OPERATOR' -ErrorAction SilentlyContinue){Write-Host '[警告] 請先關閉 OPERATOR.exe 再安裝。' -ForegroundColor Yellow;return}
  $roots=[System.Collections.Generic.List[string]]::new()
  foreach($r in @(@{P='HKCU:\Software\Valve\Steam';N='SteamPath'},@{P='HKLM:\SOFTWARE\WOW6432Node\Valve\Steam';N='InstallPath'})){
    try{$v=(Get-ItemProperty -LiteralPath $r.P -Name $r.N -ErrorAction SilentlyContinue).($r.N);if($v){$v=($v -replace '/','\').TrimEnd('\');if((Test-Path -LiteralPath $v)-and -not $roots.Contains($v)){$roots.Add($v)}}}catch{}
  }
  foreach($c in @('C:\Program Files (x86)\Steam','C:\SteamLibrary','D:\Steam','D:\SteamLibrary','E:\Steam','E:\SteamLibrary')){if((Test-Path -LiteralPath $c)-and -not $roots.Contains($c)){$roots.Add($c)}}
  $libs=[System.Collections.Generic.List[string]]::new()
  foreach($sr in $roots){
    if(-not $libs.Contains($sr)){$libs.Add($sr)}
    $vdf=Join-Path $sr 'steamapps\libraryfolders.vdf'
    if(Test-Path -LiteralPath $vdf){foreach($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw -Encoding UTF8),'"path"\s+"([^"]+)"')){$lp=($m.Groups[1].Value -replace '\\\\','\').TrimEnd('\');if((Test-Path -LiteralPath $lp)-and -not $libs.Contains($lp)){$libs.Add($lp)}}}
  }
  $gameDir=$null
  foreach($l in $libs){$cand=Join-Path $l 'steamapps\common\OPERATOR';if(Test-Path -LiteralPath (Join-Path $cand 'OPERATOR.exe')){$gameDir=$cand;break}}
  if($gameDir){
    Write-Host "[偵測成功] $gameDir" -ForegroundColor Green
    $in=Read-Host '按 Enter 確認，或貼上其他 OPERATOR 資料夾路徑'
    if(-not [string]::IsNullOrWhiteSpace($in)){$gameDir=$in.Trim().Trim('"').TrimEnd('\')}
  }else{
    $gameDir=(Read-Host '請貼上或拖曳 OPERATOR 資料夾路徑（含 OPERATOR.exe）').Trim().Trim('"').TrimEnd('\')
  }
  if([string]::IsNullOrWhiteSpace($gameDir)-or -not (Test-Path -LiteralPath (Join-Path $gameDir 'OPERATOR.exe'))){Write-Host "[錯誤] 找不到 OPERATOR.exe：$gameDir" -ForegroundColor Red;return}
  if((Test-Path -LiteralPath (Join-Path $gameDir 'MelonLoader'))-or (Test-Path -LiteralPath (Join-Path $gameDir 'version.dll'))){
    Write-Host '[警告] 偵測到 MelonLoader/version.dll，不建議與 BepInEx 混用。' -ForegroundColor Yellow
    if((Read-Host '仍要繼續？(Y/N)') -notmatch '^[yY]$'){Write-Host '已取消。';return}
  }
  $tmp=Join-Path ([IO.Path]::GetTempPath()) ('op_zhtw_'+[guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $tmp -Force|Out-Null
  try{
    $bz=Join-Path $tmp 'bep.zip';$xz=Join-Path $tmp 'xua.zip';$cz=Join-Path $tmp 'cpp_core.zip';$lz=Join-Path $tmp 'libcpp.zip'
    Write-Host '(1/4) 下載 BepInEx 6 IL2CPP #794...' -ForegroundColor Cyan
    Invoke-WebRequest -Uri $bepUrl -OutFile $bz -UseBasicParsing
    Write-Host '(2/4) 下載 XUnity.AutoTranslator v5.6.4...' -ForegroundColor Cyan
    Invoke-WebRequest -Uri $xuaUrl -OutFile $xz -UseBasicParsing
    Write-Host '(3/4) 下載 Cpp2IL 1788 (Unity 6.7 v112 修正)...' -ForegroundColor Cyan
    Invoke-WebRequest -Uri $cppCoreUrl -OutFile $cz -UseBasicParsing
    Invoke-WebRequest -Uri $libCppUrl -OutFile $lz -UseBasicParsing
    Write-Host '(4/4) 解壓縮並套用繁體中文設定與詞庫...' -ForegroundColor Cyan
    Expand-Archive -LiteralPath $bz -DestinationPath $gameDir -Force
    Expand-Archive -LiteralPath $xz -DestinationPath $gameDir -Force
    Expand-Archive -LiteralPath $cz -DestinationPath (Join-Path $tmp 'cc') -Force
    Expand-Archive -LiteralPath $lz -DestinationPath (Join-Path $tmp 'lc') -Force
    Copy-Item -LiteralPath (Join-Path $tmp 'cc\lib\netstandard2.0\Cpp2IL.Core.dll') -Destination (Join-Path $gameDir 'BepInEx\core\Cpp2IL.Core.dll') -Force
    Copy-Item -LiteralPath (Join-Path $tmp 'lc\lib\net6.0\LibCpp2IL.dll') -Destination (Join-Path $gameDir 'BepInEx\core\LibCpp2IL.dll') -Force
  }finally{Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue}
  $interopDir=Join-Path $gameDir 'BepInEx\interop'
  if(Test-Path -LiteralPath $interopDir){Remove-Item -LiteralPath $interopDir -Recurse -Force -ErrorAction SilentlyContinue}
  $cfgDir=Join-Path $gameDir 'BepInEx\config'
  $txtDir=Join-Path $gameDir 'BepInEx\Translation\zh-TW\Text'
  New-Item -ItemType Directory -Path $cfgDir,$txtDir -Force|Out-Null
  $cfgPath=Join-Path $cfgDir 'AutoTranslatorConfig.ini'
  if(Test-Path -LiteralPath $cfgPath){Copy-Item -LiteralPath $cfgPath -Destination "$cfgPath.bak" -Force;Write-Host '[備份] AutoTranslatorConfig.ini.bak' -ForegroundColor DarkCyan}
  $ini=@'
[Service]
Endpoint=GoogleTranslateV2
FallbackEndpoint=GoogleTranslate

[General]
Language=zh-TW
FromLanguage=en

[Files]
Directory=Translation\{Lang}\Text
OutputFile=Translation\{Lang}\Text\_AutoGeneratedTranslations.txt
SubstitutionFile=Translation\{Lang}\Text\_Substitutions.txt
PreprocessorsFile=Translation\{Lang}\Text\_Preprocessors.txt
PostprocessorsFile=Translation\{Lang}\Text\_Postprocessors.txt

[TextFrameworks]
EnableUGUI=True
EnableUIElements=True
EnableNGUI=True
EnableTextMeshPro=True
EnableTextMesh=False
EnableIMGUI=False

[Behaviour]
MaxCharactersPerTranslation=400
IgnoreWhitespaceInDialogue=True
IgnoreWhitespaceInNGUI=True
MinDialogueChars=20
ForceSplitTextAfterCharacters=0
EnableUIResizing=True
ForceUIResizing=False
EnableBatching=True
UseStaticTranslations=False
OverrideFont=Microsoft JhengHei
OverrideFontTextMeshPro=
FallbackFontTextMeshPro=Microsoft JhengHei
HandleRichText=True
HtmlEntityPreprocessing=True
EnableSilentMode=False
'@
$manual=@'
MAIN MENU=主選單
LONE WOLF=單人行動
Lone Wolf=單人行動
HOST GAME=建立房間
Host Game=建立房間
Create a lobby=建立房間大廳
Find a squad=尋找小隊
MODDED CLIENT=已載入模組
SERVER BROWSER=伺服器列表
Server Browser=伺服器列表
EDIT LOADOUT=編輯武裝配置
Edit Loadout=編輯武裝配置
TUTORIAL=教學模式
Tutorial=教學模式
REPLAYS=回放紀錄
Replays=回放紀錄
ACHIEVEMENTS=成就
Achievements=成就
SETTINGS=設定
Settings=設定
CREDITS=製作人員
Credits=製作人員
EXIT=離開
Exit=離開
QUIT=離開遊戲
SUBMIT BUG REPORTS=回報錯誤
Submit Bug Reports=回報錯誤
DISMISS=關閉
Dismiss=關閉
MAJOR UPDATE V10=V10 大型更新
Major Update V10=V10 大型更新
Please clear your GPU shader cache for the most optimal experience.=請清除顯示卡著色器快取以獲得最佳遊戲體驗。
> BETA / EARLY ACCESS=> 測試版 / 搶先體驗
r:"^([0-9]+) ONLINE$"=$1 人在線上
PLAY=開始遊戲
CONTINUE=繼續遊戲
RESUME=繼續遊戲
PAUSE=暫停
BACK=返回
CONFIRM=確認
CANCEL=取消
APPLY=套用
SAVE=儲存
LOAD=載入
DELETE=刪除
RESET=重設
DEFAULT=預設
READY=準備就緒
LOBBY=大廳
CO-OP=合作模式
MULTIPLAYER=多人連線
START MISSION=開始任務
RETURN TO ARMORY=返回軍械庫
GENERAL=一般
GAMEPLAY=遊戲性
GRAPHICS=畫質
DISPLAY=顯示
VIDEO=影像
AUDIO=音效
CONTROLS=操作
KEYBINDS=按鍵綁定
RESOLUTION=解析度
FULLSCREEN=全螢幕
BORDERLESS=無邊框視窗
WINDOWED=視窗化
VSync=垂直同步
Field of View=視野範圍
Upscaler=升頻技術
Frame Generation=影格生成
Master Volume=主音量
Mouse Sensitivity=滑鼠靈敏度
Chamber Round=拉槍機上膛
Check Chamber=檢查槍膛
Reload=重新裝填
Retention Reload=保留彈匣換彈
Fire Mode=射擊模式
Safe=保險
Semi-Auto=半自動
Full Auto=全自動
High Ready=高戒備持槍
Low Ready=低戒備持槍
Night Vision=夜視鏡
Active Operations=現役行動
Simulation Mode=模擬模式
Target Package=目標簡報包
Infil=滲透點
Exfil=撤離點
Armory=軍械庫
Shooting Range=射擊靶場
Weapon Customization=武器改裝
Upper Receiver=上機匣
Lower Receiver=下機匣
Handguard=護木
Flash Hider=防火帽
Suppressor=滅音器
Charging Handle=拉機柄
Magazine=彈匣
Red Dot=紅點瞄具
Holographic=全像瞄具
Riser=瞄具增高座
Pressure Switch=線控鼠尾開關
Character Customization=角色自訂
Plate Carrier=攜板背心
Magazine Pouch=彈匣袋
'@
  $post=@'
充電手柄=拉機柄
充電把手=拉機柄
上接收器=上機匣
下接收器=下機匣
閃光隱藏器=防火帽
閃光消焰器=防火帽
消焰器=防火帽
抑制器=滅音器
盤子載體=攜板背心
板載體=攜板背心
雜誌袋=彈匣袋
彈夾=彈匣
高準備=高戒備
低準備=低戒備
瞄準鏡立管=瞄具增高座
手槍握把=手槍式握把
壓力開關=線控鼠尾開關
護手=護木
全息=全像
激光=雷射
夜視儀=夜視鏡
鼠標=滑鼠
分辨率=解析度
默認=預設
保存=儲存
設置=設定
加載=載入
'@
  $nb=New-Object Text.UTF8Encoding($false);$wb=New-Object Text.UTF8Encoding($true)
  [IO.File]::WriteAllText($cfgPath,(($ini -replace '\r?\n',"`r`n")+"`r`n"),$nb)
  [IO.File]::WriteAllText((Join-Path $txtDir 'Operator_Manual_zhTW.txt'),(($manual -replace '\r?\n',"`r`n")+"`r`n"),$wb)
  [IO.File]::WriteAllText((Join-Path $txtDir '_Postprocessors.txt'),(($post -replace '\r?\n',"`r`n")+"`r`n"),$wb)
  Write-Host "`n[安裝完成] OPERATOR 繁體中文漢化已就緒！" -ForegroundColor Green
  Write-Host '首啟請保持連線等待 1~3 分鐘產生 IL2CPP 對應檔。' -ForegroundColor Yellow
  Write-Host '快捷鍵：ALT+0 設定 | ALT+T 切換中英 | ALT+R 重載 | ALT+U 手動抓字' -ForegroundColor Cyan
}
