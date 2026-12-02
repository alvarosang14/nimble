<#
.SYNOPSIS
  Builds Nimble (Windows x64, MSVC) and optionally the single NimbleSetup.exe installer.

.DESCRIPTION
  1. conan install  -> Qt 6, OpenCV and yaml-cpp built as STATIC .lib (first run: ~1 h, then cached)
  2. cmake configure + build (Release)
  3. cmake --install -> dist\  (Nimble.exe + SDK DLLs + MSVC runtime + patterns)  <- runnable as-is
  4. (-Installer) Inno Setup -> out\NimbleSetup-<version>.exe

  Requirements: Visual Studio 2022 (Desktop C++), CMake >= 3.21, Python + Conan 2
  (pip install conan), Inno Setup 6 only for -Installer.

.EXAMPLE
  .\scripts\build.ps1               # build + dist\
  .\scripts\build.ps1 -Installer    # build + dist\ + out\NimbleSetup-1.0.0.exe
  .\scripts\build.ps1 -Run          # build and launch dist\Nimble.exe
#>
param(
    [switch]$Installer,
    [switch]$Run,
    [switch]$Console,           # build Nimble with a console window (shows std::cout log)
    [switch]$Clean,
    [string]$Version = "1.0.0"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

function Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Need($cmd, $hint) {
    if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) { throw "'$cmd' not found. $hint" }
}

if ($Root.StartsWith("\\")) {
    throw "The repo is on a network/WSL path ($Root). Clone it on a Windows drive (e.g. C:\src\nimble): MSVC and Qt do not build from \\wsl$ paths."
}

Need conan "Install it with: pip install conan"
Need cmake "Install CMake or use the one from Visual Studio (Developer PowerShell)."

# Qt has very deep paths: warn if Windows long paths are disabled
$lp = Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" -Name LongPathsEnabled -ErrorAction SilentlyContinue
if (-not $lp -or $lp.LongPathsEnabled -ne 1) {
    Write-Warning "Windows long paths are disabled. If the Qt build fails with 'path too long', run as admin:`n  New-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem -Name LongPathsEnabled -Value 1 -PropertyType DWORD -Force"
}

if ($Clean) {
    Step "Cleaning build\ dist\ out\"
    Remove-Item -Recurse -Force build, dist, out -ErrorAction SilentlyContinue
}

Step "Conan profile"
conan profile path default *> $null
if ($LASTEXITCODE -ne 0) { conan profile detect --force }

Step "Conan: dependencies as static libraries (first time takes a while)"
conan install . --build=missing `
    -s build_type=Release `
    -s compiler.cppstd=17 `
    -s compiler.runtime=dynamic
if ($LASTEXITCODE -ne 0) { throw "conan install failed" }

Step "CMake configure"
$consoleFlag = if ($Console) { "ON" } else { "OFF" }
cmake --preset conan-default -DNIMBLE_CONSOLE=$consoleFlag
if ($LASTEXITCODE -ne 0) { throw "cmake configure failed" }

Step "CMake build (Release)"
cmake --build --preset conan-release
if ($LASTEXITCODE -ne 0) { throw "build failed" }

Step "Install to dist\"
Remove-Item -Recurse -Force dist -ErrorAction SilentlyContinue
cmake --install build --config Release --prefix dist
if ($LASTEXITCODE -ne 0) { throw "cmake --install failed" }
Write-Host "dist\Nimble.exe ready." -ForegroundColor Green

if ($Installer) {
    Step "Installer (Inno Setup)"
    $iscc = (Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source
    if (-not $iscc) {
        $iscc = @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
                  "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
                  "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
    }
    if (-not $iscc) { throw "Inno Setup 6 not found. Install it with: winget install JRSoftware.InnoSetup" }

    $redist = Join-Path $Root "installer\redist"
    $required = "VC_redist.x64.exe", "Irisbond Hiru Setup 1.0.5_en.exe", "Irisbond Setup 1.0.1_en.exe", "Touch_Device_Driver_2023.10.11.exe"
    $missing = $required | Where-Object { -not (Test-Path (Join-Path $redist $_)) }
    if ($missing) { throw "Missing sub-installers in installer\redist\: $($missing -join ', ') (see installer\redist\README.md)" }

    & $iscc "/DAppVersion=$Version" "/DDistDir=$Root\dist" "installer\nimble.iss"
    if ($LASTEXITCODE -ne 0) { throw "ISCC failed" }
    Write-Host "Installer: out\NimbleSetup-$Version.exe" -ForegroundColor Green
}

if ($Run) {
    Step "Launching Nimble"
    Start-Process -FilePath "$Root\dist\Nimble.exe" -WorkingDirectory "$Root\dist"
}
