# Nimble

Aplicación Windows x64 (Qt + háptico H3D + eye-tracker Irisbond).

## Preparar el PC (una vez)

```powershell
.\scripts\build.ps1 -Setup
```

Instala [VS 2022 Build Tools](https://visualstudio.microsoft.com/visual-cpp-build-tools/),
[CMake](https://cmake.org/download/), [Python](https://www.python.org/downloads/) (Conan + aqtinstall),
[Inno Setup](https://jrsoftware.org/isdl.php) y [Qt 6.8.3](https://www.qt.io/download-open-source) en `C:\Qt`.
Si falta Qt, el build lo descarga solo.

## Compilar

Doble clic en `build.bat` (programa + instalador), o:

```powershell
.\scripts\build.ps1              # build\dist\Nimble.exe
.\scripts\build.ps1 -Installer   # + build\out\NimbleSetup-1.0.0.exe
```

Opciones: `-Clean` (borra `build\` y recompila desde cero).

Para el instalador, copia antes a `installer\` los [sub-instaladores](installer/README.md) (no están en git).
