# MiniCPM-o 5.5 Windows 一鍵安裝（非官方）。所有東西都只放在這個資料夾裡。
param(
  [string]$ModelDir = '',     # 已經有模型檔的資料夾（跟官方 Hugging Face 頁面同樣的排法）
  [string]$EngineZip = '',    # 用本機的引擎壓縮檔（測試用）
  [switch]$Yes,               # 不問，直接同意下載（測試用）
  [switch]$NoShortcut,
  [switch]$CheckOnly          # 只檢查電腦，不安裝
)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$root = $PSScriptRoot; $rt = Join-Path $root 'runtime'; $dl = Join-Path $rt 'download'
$UiCommit  = 'd793664583d5d84aa72bc9d38a6a27bf8a0e81c3'
$EngineUrl = 'https://github.com/emilyduet/minicpm-o-5.5-windows/releases/download/v1.0/engine-win-cuda12-rtx5090.zip'
$EngineSha = '59B40110402F070A6803E9798B8A87C953E2F45CF7D8CA4775E67FC95871AAB6'
$PyUrl = 'https://api.nuget.org/v3-flatcontainer/python/3.12.10/python.3.12.10.nupkg'; $PySha = '0EB85C2DFCCCCF1B17352DE4C397F69194035B7D37149EACC16F1147D93DE3B8'
$NodeUrl = 'https://nodejs.org/dist/v22.24.0/node-v22.24.0-win-x64.zip'; $NodeSha = '4263B6F719B291CEEC663D4416100E745429F3981E76EB97D362409E635E3366'
$NeedVramMiB = 28000   # 我們實測載入後用 27,082 MiB
function Step($t) { Write-Host ''; Write-Host "== $t" -ForegroundColor Cyan }
function Fail($t) { Write-Host ''; Write-Host "停下來了：$t" -ForegroundColor Red; exit 1 }
function Run([string]$exe, [string[]]$a, [string]$dir = $root) {
  Push-Location -LiteralPath $dir
  try { & $exe @a; if ($LASTEXITCODE -ne 0) { Fail "$(Split-Path $exe -Leaf) $($a[0]) 失敗（代碼 $LASTEXITCODE）。再點一次「安裝.bat」會從停下來的地方接著做。" } } finally { Pop-Location }
}
$Curl = Join-Path $env:SystemRoot 'System32\curl.exe'; if (-not (Test-Path -LiteralPath $Curl)) { $Curl = 'curl.exe' }   # 固定用 Windows 內建的；PATH 裡別家的舊版遇到斷線會謊報抓完
function Get-Checked([string]$url, [string]$file, [string]$sha, [long]$size, [string]$label) {
  if (Test-Path -LiteralPath $file) { if ((Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -eq $sha) { Write-Host "  已有     $label"; return }; Remove-Item -LiteralPath $file }
  New-Item -ItemType Directory -Force (Split-Path $file) | Out-Null
  Write-Host "  下載     $label"
  $part = "$file.part"; $idle = 0
  while ($true) {
    $have = 0; if (Test-Path -LiteralPath $part) { $have = (Get-Item -LiteralPath $part).Length }
    if ($have -gt $size) { Remove-Item -LiteralPath $part; $have = 0 }
    if ($have -eq $size) { break }                       # 已經抓完就不要再問伺服器（會回 416）
    if ($have -gt 0) { Write-Host ("  接著抓   已有 {0:N0} / {1:N0} MB" -f ($have / 1MB), ($size / 1MB)) }
    & $Curl -L --fail -C - --connect-timeout 30 --progress-bar -o $part $url; $c = $LASTEXITCODE   # 不用 --retry：斷了就由這個迴圈重新接
    $now = 0; if (Test-Path -LiteralPath $part) { $now = (Get-Item -LiteralPath $part).Length }
    if ($now -eq $size) { break }
    if ($c -eq 33) { Remove-Item -LiteralPath $part -ErrorAction SilentlyContinue }   # 伺服器不給續傳：只能重抓
    if ($now -gt $have) { $idle = 0 } else { $idle++ }   # 有抓到東西就不算失敗
    if ($idle -ge 5) { Fail "$label 下載失敗（連 5 次都沒抓到東西，curl 代碼 $c）：$url`n檢查網路後再點一次「安裝.bat」，會從 $([int]($now / 1MB)) MB 接著抓。" }
    Start-Sleep -Seconds 5
  }
  if ((Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash -ne $sha) { Remove-Item -LiteralPath $part; Fail "$label 整個抓完了，但內容不對（檢查碼不符），已刪掉。再點一次「安裝.bat」重抓。" }
  Move-Item -LiteralPath $part $file
}

Write-Host 'MiniCPM-o 5.5 Windows 一鍵安裝（非官方）' -ForegroundColor Green
Write-Host '模型、引擎、視訊網頁都是 OpenBMB 的作品。這一包只用內建的預設聲音，不能複製聲音。'

Step '1/6 檢查這台電腦'
if (-not [Environment]::Is64BitOperatingSystem) { Fail '需要 64 位元的 Windows 10 或 11。' }
$smi = Get-Command nvidia-smi.exe -ErrorAction SilentlyContinue
if (-not $smi) { Fail '找不到 NVIDIA 顯示卡驅動程式。這一包需要 NVIDIA 顯示卡。' }
$gpu = (& $smi.Source --query-gpu=name,memory.total,memory.used,driver_version --format=csv,noheader,nounits | Select-Object -First 1).Split(',') | ForEach-Object { $_.Trim() }
$vram = [int]$gpu[1]; $used = [int]$gpu[2]
Write-Host "  顯示卡：$($gpu[0])，記憶體 $([math]::Round($vram/1024,1)) GB（現在已用 $([math]::Round($used/1024,1)) GB），驅動程式 $($gpu[3])"
if ($vram -lt $NeedVramMiB) { Fail "顯示卡記憶體不夠。模型載入後要用約 27 GB，這張卡只有 $([math]::Round($vram/1024,1)) GB。`n我們只在單張 RTX 5090（32 GB）測過；24 GB 的卡目前放不下，還沒有解法。沒有安裝任何東西。" }
if ($gpu[0] -notmatch '5090') { Write-Host '  注意：編好的引擎只在 RTX 5090 測過，別張卡可能開不起來。' -ForegroundColor Yellow }
if ($vram - $used -lt 27500) { Write-Host '  注意：顯示卡現在被別的程式占用，啟動前要先關掉遊戲和其他 AI 程式。' -ForegroundColor Yellow }
foreach ($d in 'vcruntime140.dll', 'vcruntime140_1.dll', 'msvcp140.dll') {
  if (-not (Test-Path "$env:SystemRoot\System32\$d")) { Fail "少了 Microsoft Visual C++ 執行階段。請先到 https://aka.ms/vs/17/release/vc_redist.x64.exe 下載安裝，再點一次「安裝.bat」。" }
}
if ($root.Length -gt 100) { Fail "資料夾路徑太長（$($root.Length) 個字），請搬到短一點的位置，例如 D:\MiniCPM-o。" }
$list = Get-Content -LiteralPath "$root\models.json" -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $ModelDir) { $ModelDir = Join-Path $root 'models' }
elseif ($ModelDir -match '[^\x00-\x7F]') { Fail "模型資料夾的路徑裡有中文，引擎開不了：$ModelDir`n請把模型放在全英文的路徑（例如 D:\models）。安裝資料夾本身可以有中文。" }
$todo = ($list.files | Where-Object { $f = Join-Path $ModelDir $_.path; -not ((Test-Path -LiteralPath $f) -and ((Get-Item -LiteralPath $f).Length -eq $_.size)) } | Measure-Object size -Sum).Sum
if (-not $todo) { $todo = 0 }
$needGb = [math]::Ceiling($todo / 1GB) + 5
$drive = Get-PSDrive ((Resolve-Path -LiteralPath $root).Path.Substring(0, 1)); $freeGb = [math]::Floor($drive.Free / 1GB)
Write-Host "  硬碟：$($drive.Name): 還有 $freeGb GB，這次安裝要用約 $needGb GB"
if ($freeGb -lt $needGb) { Fail "硬碟空間不夠：$($drive.Name): 需要 $needGb GB，只剩 $freeGb GB。沒有安裝任何東西。" }
if ($CheckOnly) { Write-Host ''; Write-Host '檢查通過。' -ForegroundColor Green; exit 0 }

Step '2/6 請你同意下載'
Write-Host "  模型（$([math]::Round($todo/1GB,2)) GB 還沒抓；全部 24.66 GB）"
Write-Host "    來源：https://huggingface.co/$($list.repo)（OpenBMB 官方，Apache-2.0）"
Write-Host '  官方視訊網頁（約 40 MB）'
Write-Host '    來源：https://github.com/OpenBMB/MiniCPM-o-Demo（官方沒有放授權檔，只下載到你的電腦給你自己用）'
Write-Host '  引擎（約 580 MB；官方 llama.cpp-omni 的 Windows 版，MIT，含 NVIDIA CUDA 執行檔）'
Write-Host '    來源：https://github.com/emilyduet/minicpm-o-5.5-windows/releases'
Write-Host '  Python 3.12（nuget.org）、Node.js 22（nodejs.org）和它們的套件（約 150 MB）'
Write-Host '  全部只放在這個資料夾，不會改系統設定。網路中斷再點一次會接著抓。'
if (-not $Yes) { $ans = Read-Host '  同意就輸入 Y 再按 Enter（其他鍵取消）'; if ($ans -notmatch '^[Yy]') { Write-Host '已取消，沒有安裝任何東西。'; exit 0 } }

Step '3/6 工具（Python 和 Node.js，只放在這個資料夾）'
New-Item -ItemType Directory -Force $dl | Out-Null
Get-Checked $PyUrl "$dl\python.zip" $PySha 14515433 'Python 3.12.10'
Get-Checked $NodeUrl "$dl\node.zip" $NodeSha 35732120 'Node.js 22.24.0'
$tar = "$env:SystemRoot\System32\tar.exe"
if (-not (Test-Path -LiteralPath "$rt\python\python.exe")) {
  $tmp = "$rt\python.tmp"; if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force }; New-Item -ItemType Directory -Force $tmp | Out-Null
  Run $tar @('-xf', "$dl\python.zip", '-C', $tmp, 'tools')
  Move-Item -LiteralPath "$tmp\tools" "$rt\python"; Remove-Item -LiteralPath $tmp -Recurse -Force
}
if (-not (Test-Path -LiteralPath "$rt\node\node.exe")) { New-Item -ItemType Directory -Force "$rt\node" | Out-Null; Run $tar @('-xf', "$dl\node.zip", '-C', "$rt\node", '--strip-components', '1') }
$env:PYTHONNOUSERSITE = '1'; $env:PYTHONUTF8 = '1'; $env:PIP_CACHE_DIR = "$rt\cache\pip"; $env:PIP_CONFIG_FILE = 'nul'
$env:npm_config_cache = "$rt\cache\npm"; $env:npm_config_update_notifier = 'false'
$py = "$rt\python\python.exe"
& $py -m pip --version *> $null; if ($LASTEXITCODE -ne 0) { Run $py @('-m', 'ensurepip', '--default-pip') }
Run $py @('-m', 'pip', 'install', '--quiet', '--disable-pip-version-check', '--no-warn-script-location', '-r', "$root\requirements.txt")
Write-Host '  好了'

Step '4/6 引擎（已經編好，不用裝 Visual Studio）'
if (-not (Test-Path -LiteralPath "$root\engine\.ready")) {
  if ($EngineZip) { $zip = $EngineZip } else { $zip = "$dl\engine.zip"; Get-Checked $EngineUrl $zip $EngineSha 581735950 '引擎' }
  Run $tar @('-xf', $zip, '-C', $root)
  New-Item -ItemType File "$root\engine\.ready" | Out-Null
}
Write-Host '  好了'

Step '5/6 官方視訊網頁（直接從 OpenBMB 下載）'
$ui = "$root\demo"
if (-not (Test-Path -LiteralPath "$ui\.ready")) {
  Run $py @('-X', 'utf8', "$root\get_demo.py", $ui)
  $env:PATH = "$rt\node;$env:PATH"
  Run "$rt\node\node.exe" @("$rt\node\node_modules\npm\bin\npm-cli.js", 'ci', '--no-audit', '--no-fund', '--loglevel', 'error') "$ui\app\playground"
  $env:VITE_PLAYGROUND_DEFAULT_API = 'http://127.0.0.1:9529'; $env:VITE_PLAYGROUND_ALLOW_FC = '0'; $env:VITE_CLIENT_TRACE_UPLOAD = '0'
  Run "$rt\node\node.exe" @('node_modules/vite/bin/vite.js', 'build', '--logLevel', 'error') "$ui\app\playground"
  New-Item -ItemType File "$ui\.ready" | Out-Null
}
Write-Host '  好了'

Step '6/6 模型（從 huggingface.co/openbmb 下載，最久的一步）'
Run $py @('-X', 'utf8', "$root\download.py", $ModelDir, "$root\models.json")

$cfg = [ordered]@{ models = $ModelDir } | ConvertTo-Json
[IO.File]::WriteAllText("$root\config.json", $cfg, (New-Object Text.UTF8Encoding($false)))
Remove-Item -LiteralPath $dl, "$rt\cache" -Recurse -Force -ErrorAction SilentlyContinue
if (-not $NoShortcut) {
  $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'MiniCPM-o 5.5 即時視訊.lnk'))
  $lnk.TargetPath = "$root\啟動.bat"; $lnk.WorkingDirectory = $root; $lnk.Save(); Write-Host '  桌面捷徑做好了'
}
Write-Host ''; Write-Host '安裝完成。點桌面的「MiniCPM-o 5.5 即時視訊」或這裡的「啟動.bat」就能用。' -ForegroundColor Green
