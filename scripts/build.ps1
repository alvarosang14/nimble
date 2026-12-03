<#
.SYNOPSIS
  Builds Nimble (Windows x64, MSVC) and optionally the NimbleSetup.exe installer.
.EXAMPLE
  .\scripts\build.ps1 -Setup        # install dev dependencies + Qt (once)
  .\scripts\build.ps1               # build -> build\dist\Nimble.exe
  .\scripts\build.ps1 -Installer    # also -> build\out\NimbleSetup-<ver>.exe
  .\scripts\build.ps1 -Clean -Run   # delete build\, rebuild and launch Nimble
  Everything generated goes to build\ (CMake files, dist\, out\).
#>
param(
    [switch]$Setup,
    [switch]$Installer,
    [switch]$Run,
    [switch]$Clean,
    [switch]$Console,
    [string]$Version = "1.0.0",
    [string]$QtVersion = "6.8.3",
    [string]$QtRoot = $(if ($env:QT_ROOT) { $env:QT_ROOT } else { "C:\Qt" })
)
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot

function Assert-ExitCode($what) {
    if ($LASTEXITCODE) { throw "$what failed (exit code $LASTEXITCODE)" }
}

function Update-SessionPath {
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
                [Environment]::GetEnvironmentVariable("Path", "User")
}

function Install-Qt {
    # Official prebuilt Qt (shared DLLs), downloaded with aqtinstall:
    # https://github.com/miurahr/aqtinstall  -  Qt itself: https://www.qt.io/download-open-source
    $ErrorActionPreference = "Continue"
    py -m pip install --upgrade aqtinstall
    Assert-ExitCode "pip install aqtinstall"
    Push-Location $env:TEMP   # aqt writes aqtinstall.log in the current folder
    py -m aqt install-qt windows desktop $QtVersion win64_msvc2022_64 -O $QtRoot
    $code = $LASTEXITCODE
    Pop-Location
    if ($code) { throw "aqt install-qt failed (exit code $code)" }
}

function Install-DevDependencies {
    $ErrorActionPreference = "Continue"
    $flags = "-e", "--source", "winget", "--accept-source-agreements",
             "--accept-package-agreements", "--disable-interactivity"

    winget install --id Microsoft.VisualStudio.2022.BuildTools @flags --override "--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
    winget install --id Kitware.CMake @flags
    winget install --id Python.Python.3.11 @flags
    winget install --id JRSoftware.InnoSetup @flags

    Update-SessionPath
    py -m pip install --upgrade conan
    Assert-ExitCode "pip install conan"
    Install-Qt
    Write-Host "`nDev dependencies installed (Qt in $QtRoot\$QtVersion). Open a NEW terminal before building." -ForegroundColor Green
}

function Find-Qt {
    $dir = Join-Path $QtRoot "$QtVersion\msvc2022_64"
    if (-not (Test-Path "$dir\lib\cmake\Qt6\Qt6Config.cmake")) {
        throw "Qt $QtVersion (msvc2022_64) not found in $QtRoot. Run: .\scripts\build.ps1 -Setup  (or -QtRoot <folder>)"
    }
    return $dir
}

function Remove-BuildOutputs {
    Remove-Item -Recurse -Force build -ErrorAction SilentlyContinue
}

function Invoke-Conan {
    # Native tools write progress to stderr; with "Stop" PS 5.1 would abort on it.
    # Failures are detected through exit codes (Assert-ExitCode) instead.
    $ErrorActionPreference = "Continue"
    conan profile path default *> $null
    if ($LASTEXITCODE) {
        conan profile detect --force
        Assert-ExitCode "conan profile detect"
    }
    conan install . --build=missing -s build_type=Release -s compiler.cppstd=17 -s compiler.runtime=dynamic
    Assert-ExitCode "conan install"
}

function Invoke-CMake {
    # Native tools write progress to stderr; with "Stop" PS 5.1 would abort on it.
    # Failures are detected through exit codes (Assert-ExitCode) instead.
    $ErrorActionPreference = "Continue"
    $qt = Find-Qt
    $console = if ($Console) { "ON" } else { "OFF" }
    cmake -S . -B build "-DCMAKE_TOOLCHAIN_FILE=build/generators/conan_toolchain.cmake" `
          "-DCMAKE_PREFIX_PATH=$($qt -replace '\\','/')" "-DNIMBLE_CONSOLE=$console"
    Assert-ExitCode "cmake configure"
    cmake --build build --config Release
    Assert-ExitCode "cmake build"
    Remove-Item -Recurse -Force build\dist -ErrorAction SilentlyContinue
    cmake --install build --config Release --prefix build\dist
    Assert-ExitCode "cmake install"
}

function Find-ISCC {
    $iscc = @((Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source,
              "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
              "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe") |
            Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
    if (-not $iscc) { throw "Inno Setup 6 not found. Run: .\scripts\build.ps1 -Setup" }
    return $iscc
}

function Assert-Redistributables {
    $missing = "VC_redist.x64.exe", "Irisbond Hiru Setup 1.0.5_en.exe",
               "Irisbond Setup 1.0.1_en.exe", "Touch_Device_Driver_2023.10.11.exe" |
               Where-Object { -not (Test-Path "installer\$_") }
    if ($missing) { throw "Missing in installer\: $($missing -join ', ')" }
}

function New-Installer {
    # Native tools write progress to stderr; with "Stop" PS 5.1 would abort on it.
    # Failures are detected through exit codes (Assert-ExitCode) instead.
    $ErrorActionPreference = "Continue"
    $iscc = Find-ISCC
    Assert-Redistributables
    & $iscc "/DAppVersion=$Version" "/DDistDir=$Root\build\dist" "installer\nimble.iss"
    Assert-ExitCode "ISCC"
    Write-Host "Installer: build\out\NimbleSetup-$Version.exe" -ForegroundColor Green
}

function Start-Nimble {
    Start-Process -FilePath "build\dist\Nimble.exe" -WorkingDirectory "build\dist"
}

function Main {
    Set-Location $Root
    if ($Setup)     { Install-DevDependencies; return }
    if ($Clean)     { Remove-BuildOutputs }
    Invoke-Conan
    Invoke-CMake
    if ($Installer) { New-Installer }
    if ($Run)       { Start-Nimble }
}

Main