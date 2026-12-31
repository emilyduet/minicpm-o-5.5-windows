# 解除安裝：只刪這個資料夾裡安裝程式放進來的東西和桌面捷徑。
param([switch]$Yes, [switch]$KeepModels)
$ErrorActionPreference = 'Stop'; $root = $PSScriptRoot
Write-Host 'MiniCPM-o 5.5 解除安裝' -ForegroundColor Cyan
Write-Host "會刪掉：$root 裡的 runtime、engine、demo、log、output、config.json，和桌面捷徑。"
$m = Join-Path $root 'models'
$link = (Test-Path -LiteralPath $m) -and ((Get-Item -LiteralPath $m -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)
if (Test-Path -LiteralPath $m) { if ($link) { Write-Host 'models 是連到別處的連結：只拿掉連結，不動裡面的模型檔。' } elseif ($KeepModels) { Write-Host '模型檔（models，約 25 GB）保留。' } else { Write-Host '模型檔（models，約 25 GB）也會刪掉。要保留請改跑：解除安裝.bat -KeepModels' } }
Write-Host '放在別的資料夾的模型（安裝時用 -ModelDir 指定的）不會動。'
if (-not $Yes) { $a = Read-Host '確定就輸入 Y 再按 Enter'; if ($a -notmatch '^[Yy]') { Write-Host '已取消。'; exit 0 } }
Get-Process llama-omni-server -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($root, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force
foreach ($d in 'runtime', 'engine', 'demo', 'log', 'output') { $p = Join-Path $root $d; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Recurse -Force; Write-Host "  已刪 $d" } }
if (Test-Path -LiteralPath $m) {
  if ($link) { [IO.Directory]::Delete($m, $false); Write-Host '  已拿掉 models 連結' }
  elseif (-not $KeepModels) { Remove-Item -LiteralPath $m -Recurse -Force; Write-Host '  已刪 models' }
}
$c = Join-Path $root 'config.json'; if (Test-Path -LiteralPath $c) { Remove-Item -LiteralPath $c }
$lnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'MiniCPM-o 5.5 即時視訊.lnk'; if (Test-Path -LiteralPath $lnk) { Remove-Item -LiteralPath $lnk; Write-Host '  已刪桌面捷徑' }
Write-Host ''; Write-Host '解除安裝完成。剩下的安裝程式檔案很小，把這個資料夾整個刪掉就乾淨了。' -ForegroundColor Green
