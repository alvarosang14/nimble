# Uso:
#   .\scripts\build.ps1 -Setup        instala herramientas y Qt (solo la primera vez)
#   .\scripts\build.ps1               compila -> build\dist\Nimble.exe
#   .\scripts\build.ps1 -Installer    además crea el instalador en build\out
#   .\scripts\build.ps1 -Clean        borra build\ y recompila desde cero
param(
    [switch]$Setup,
    [switch]$Installer,
    [switch]$Clean
)
Set-Location (Split-Path $PSScriptRoot)

# Ejecuta un programa y para el script si falla
function Exec {
    & $args[0] $args[1..$args.Count]
    if ($LASTEXITCODE) { throw "Ha fallado: $args" }
}

function Setup {
    $w = "-e", "--source", "winget", "--accept-source-agreements", "--accept-package-agreements"
    winget install Microsoft.VisualStudio.2022.BuildTools @w --override "--quiet --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
    winget install Kitware.CMake @w
    winget install Python.Python.3.11 @w
    winget install JRSoftware.InnoSetup @w

    $py = "$env:LOCALAPPDATA\Programs\Python\Python311"
    Exec $py\python.exe -m pip install --upgrade conan aqtinstall
    Exec $py\Scripts\conan.exe profile detect --exist-ok
    Push-Location $env:TEMP
    Exec $py\python.exe -m aqt install-qt windows desktop 6.8.3 win64_msvc2022_64 -O C:/Qt
    Pop-Location
    Write-Host "Listo. Abre una terminal nueva y ejecuta .\scripts\build.ps1" -ForegroundColor Green
}

function Clean {
    Remove-Item -Recurse -Force build -ErrorAction SilentlyContinue
}

function Build {
    Exec conan install . --build=missing
    Exec cmake --preset conan-default
    Exec cmake --build --preset conan-release
    Exec cmake --install build --config Release
}

function Installer {
    Invoke-WebRequest -Uri "https://learn.microsoft.com/es-es/cpp/windows/latest-supported-vc-redist?view=msvc-180#latest-supported-redistributable-version" -OutFile "third_party\drivers\vc_redist.x64.exe"
    Invoke-WebRequest -Uri "https://s3.amazonaws.com/dl.3dsystems.com/binaries/Sensable/driver/Touch_Device_Driver_2023.10.11.exe" -OutFile "third_party\drivers\3d_touch_driver.exe"
    
    $iscc = "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
    Exec $iscc scripts\nimble.iss
    Write-Host "Instalador creado en build\out" -ForegroundColor Green
}

if ($Setup) { Setup; return }
if ($Clean) { Clean }
Build
if ($Installer) { Installer }
