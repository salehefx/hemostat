param(
  [string]$Version = '0.1.0',
  [string]$Root = 'D:\Projects\vc'
)
$ErrorActionPreference = 'Stop'
$name = "Hemostat-$Version-win64"
$stage = Join-Path $Root "dist\$name"
$dist = Join-Path $Root 'dist'
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage, "$stage\assets", "$stage\engine\bin", "$stage\engine\licenses" | Out-Null

Copy-Item "$Root\hemostat.exe" "$stage\hemostat.exe"
Copy-Item "$Root\assets\logo.png" "$stage\assets\logo.png"
Copy-Item "$Root\engine\bin\ffmpeg.exe" "$stage\engine\bin\ffmpeg.exe"
Copy-Item "$Root\engine\bin\ffprobe.exe" "$stage\engine\bin\ffprobe.exe"
Copy-Item "$Root\engine\bin\hemostat_worker.exe" "$stage\engine\bin\hemostat_worker.exe"
Copy-Item "$Root\engine\BUILD_INFO.txt" "$stage\engine\BUILD_INFO.txt"
Copy-Item "$Root\engine\ENGINE_INFO.md" "$stage\engine\ENGINE_INFO.md"
Copy-Item "$Root\engine\licenses\*" "$stage\engine\licenses\"
Copy-Item "$Root\README.txt" "$stage\README.txt"
Copy-Item "$Root\THIRD-PARTY-NOTICES.txt" "$stage\THIRD-PARTY-NOTICES.txt"

$zip = Join-Path $dist "$name.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal
"staged: $stage"
"zip: $zip ($((Get-Item $zip).Length) bytes)"
Get-ChildItem $stage -Recurse -File | ForEach-Object { "{0,10}  {1}" -f $_.Length, $_.FullName.Substring($stage.Length + 1) }
