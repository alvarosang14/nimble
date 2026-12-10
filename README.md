# Nimble

Aplicación Windows x64 (Qt + háptico H3D + eye-tracker Irisbond).

## Preparar el PC (una vez)

```powershell
.\scripts\build.ps1 -Setup
```

En windows hay varios compiladores para cpp (https://code.visualstudio.com/docs/languages/cpp). Entre ellos destaca 
+ MSCV: Ofical de windows que se instala junto al vscode aunque podemos elegir solo instalr las herramientas y asi evitar instalar todo el IDE y poder usar asi vscode en vez de vs. [VS 2022 Build Tools](https://visualstudio.microsoft.com/visual-cpp-build-tools/)
+ MinGW: Nos proporciona una suite similar a linux. Muy recomendable si se viene del mundo linux.
+ Clang: Muy usado en linux pero poco en windows. Sule poder instalarse junto a una de las dos herramientas anteriores para hacerlo transparente a nosotros.

> Otras dependencias son: [CMake](https://cmake.org/download/), [Python](https://www.python.org/downloads/) (Conan), [Inno Setup](https://jrsoftware.org/isdl.php) y [Qt 6.8.3](https://www.qt.io/download-open-source)

## Compilar

Doble clic en `build.bat` (programa + instalador), o:

```powershell
.\scripts\build.ps1              # build\dist\Nimble.exe
.\scripts\build.ps1 -Installer   # + build\out\NimbleSetup-1.0.0.exe
```

Opciones: `-Clean` (borra `build\` y recompila desde cero).

Con `-Installer`, `VC_redist.x64.exe` y el Touch Device Driver se descargan solos en `installer\` (si no están ya); los instaladores de Irisbond van en git.
