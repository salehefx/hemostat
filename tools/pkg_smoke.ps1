param(
  [string]$Version = '0.1.2',
  [string]$Zip = ''
)
$ErrorActionPreference = 'Stop'
$name = "Hemostat-$Version-win64"
if ($Zip.Length -eq 0) { $Zip = "D:\Projects\vc\dist\$name.zip" }
$testRoot = 'C:\Users\Saleh\AppData\Local\Temp\opencode\hemostat-pkg-test'
if (Test-Path $testRoot) { Remove-Item $testRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $testRoot | Out-Null
Expand-Archive -Path $Zip -DestinationPath $testRoot -Force
$appDir = Join-Path $testRoot $name
foreach ($d in @("$appDir\vcruntime140.dll", "$appDir\engine\bin\vcruntime140.dll")) {
  if (-not (Test-Path $d)) { throw "missing bundled runtime: $d" }
}
"bundled runtime present next to UI and worker"
$outDir = Join-Path $testRoot 'out'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
. 'D:\Projects\vc\tools\ui_common.ps1'
$exe = Join-Path $appDir 'hemostat.exe'
$fixture = 'D:\Projects\vc\tests\fixtures\noise-960x540-8s.mp4'
try {
  Kill-Hemostat
  Set-Ini "out_dir=$outDir`nvideo_preset=5`nvideo_custom_text=1`nencoder=1`nkeep_audio=0`n"
  Start-App $exe
  Shot $script:Hwnd 'pkg-idle'
  Add-Files 675 122 $fixture
  Start-Sleep -Milliseconds 900
  Topmost $script:Hwnd
  Shot $script:Hwnd 'pkg-ready'
  Topmost $script:Hwnd
  Click 665 578 100
  $out = Join-Path $outDir 'noise-960x540-8s_shrunk.mp4'
  $ok = Wait-File $out 60
  "packaged encode ok: $ok alive=$(-not $script:Proc.HasExited)"
  if ($ok) {
    Start-Sleep -Milliseconds 420
    Shot $script:Hwnd 'pkg-done'
    "output: $((Get-Item $out).Length) bytes"
  }
  "appExited=$($script:Proc.HasExited)"
  "app dir files after run: " + ((Get-ChildItem $appDir -Recurse -File | Measure-Object).Count)
} catch {
  "PKG ERROR: $($_.Exception.Message)"
} finally {
  UnTopmost $script:Hwnd
  Kill-Hemostat
  # leave temp test dir for inspection but remove our ini override
  Set-Ini ''
}
