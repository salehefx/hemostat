param(
  [string]$Version = '0.1.2',
  [string]$Root = 'D:\Projects\vc'
)
$ErrorActionPreference = 'Stop'
$name = "Hemostat-$Version-win64"
$stage = Join-Path $Root "dist\$name"
$dist = Join-Path $Root 'dist'
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage, "$stage\assets", "$stage\engine\bin", "$stage\engine\licenses" | Out-Null

# The Blood-compiled exes import VCRUNTIME140.dll, which is not part of Windows. Bundle the
# Microsoft VC++ runtime DLL next to hemostat.exe and next to hemostat_worker.exe so the
# portable archive runs on a clean Windows 10/11 machine with no VC++ Redistributable.
function Find-VcRuntime {
  $candidates = @()
  $vsRoots = @("${env:ProgramFiles(x86)}\Microsoft Visual Studio", "$env:ProgramFiles\Microsoft Visual Studio") | Where-Object { Test-Path $_ }
  foreach ($vs in $vsRoots) {
    $candidates += Get-ChildItem $vs -Recurse -Filter 'vcruntime140.dll' -ErrorAction SilentlyContinue |
      Where-Object { $_.FullName -match '\\VC\\Redist\\MSVC\\[^\\]+\\x64\\Microsoft\.VC[^\\]+\.CRT\\vcruntime140\.dll$' } |
      Sort-Object FullName -Descending | Select-Object -ExpandProperty FullName
  }
  $candidates += "$env:SystemRoot\System32\vcruntime140.dll"
  foreach ($c in $candidates) { if ($c -and (Test-Path $c)) { return $c } }
  return $null
}
$vcrt = Find-VcRuntime
if (-not $vcrt) { throw 'vcruntime140.dll not found (looked in Visual Studio redist folders and System32).' }
Write-Host "runtime dll: $vcrt"

Copy-Item "$Root\hemostat.exe" "$stage\hemostat.exe"
Copy-Item $vcrt "$stage\vcruntime140.dll"
Copy-Item "$Root\assets\logo.png" "$stage\assets\logo.png"
Copy-Item "$Root\engine\bin\ffmpeg.exe" "$stage\engine\bin\ffmpeg.exe"
Copy-Item "$Root\engine\bin\ffprobe.exe" "$stage\engine\bin\ffprobe.exe"
Copy-Item "$Root\engine\bin\hemostat_worker.exe" "$stage\engine\bin\hemostat_worker.exe"
Copy-Item $vcrt "$stage\engine\bin\vcruntime140.dll"
Copy-Item "$Root\engine\BUILD_INFO.txt" "$stage\engine\BUILD_INFO.txt"
Copy-Item "$Root\engine\ENGINE_INFO.md" "$stage\engine\ENGINE_INFO.md"
Copy-Item "$Root\engine\licenses\*" "$stage\engine\licenses\"
Copy-Item "$Root\README.txt" "$stage\README.txt"
Copy-Item "$Root\THIRD-PARTY-NOTICES.txt" "$stage\THIRD-PARTY-NOTICES.txt"

# Portability gate: every DLL imported by the shipped exes must be a Windows system DLL or
# bundled right next to that exe. This catches missing runtimes before zipping.
$readobj = 'C:\Program Files\LLVM\bin\llvm-readobj.exe'
if (Test-Path $readobj) {
  $exes = @(
    @{ Exe = "$stage\hemostat.exe"; Dir = $stage },
    @{ Exe = "$stage\engine\bin\hemostat_worker.exe"; Dir = "$stage\engine\bin" },
    @{ Exe = "$stage\engine\bin\ffmpeg.exe"; Dir = "$stage\engine\bin" },
    @{ Exe = "$stage\engine\bin\ffprobe.exe"; Dir = "$stage\engine\bin" }
  )
  foreach ($e in $exes) {
    $out = & $readobj --coff-imports $e.Exe 2>&1 | Out-String
    $dlls = $out -split "`n" | Where-Object { $_ -match 'Name: .*\.dll' } | ForEach-Object { ($_ -replace '.*Name:\s*', '').Trim() } | Sort-Object -Unique
    foreach ($d in $dlls) {
      $isSystem = ($d -match '^(api-ms-win-|ext-ms-win-)') -or (Test-Path "$env:SystemRoot\System32\$d")
      if (-not $isSystem -and -not (Test-Path (Join-Path $e.Dir $d))) {
        throw "Missing runtime dependency: $d (imported by $($e.Exe)) is neither a Windows DLL nor bundled beside the exe."
      }
    }
    Write-Host ("deps ok: {0} -> {1}" -f (Split-Path $e.Exe -Leaf), ($dlls -join ', '))
  }
} else {
  if (-not (Test-Path "$stage\vcruntime140.dll") -or -not (Test-Path "$stage\engine\bin\vcruntime140.dll")) {
    throw 'vcruntime140.dll missing from staged release.'
  }
}

$zip = Join-Path $dist "$name.zip"
if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path $stage -DestinationPath $zip -CompressionLevel Optimal
"staged: $stage"
"zip: $zip ($((Get-Item $zip).Length) bytes)"
Get-ChildItem $stage -Recurse -File | ForEach-Object { "{0,10}  {1}" -f $_.Length, $_.FullName.Substring($stage.Length + 1) }
