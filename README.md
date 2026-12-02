# Nimble

Aplicación Qt para rehabilitación de coordinación ojo-mano: dispositivo háptico **3D Systems Touch**
(vía H3D/HAPI) y eye-tracker **Irisbond Hiru**. Solo Windows x64.

Antes (TFM) eran tres "perfiles" (PRODUCER / DEVELOPER / USER), un `.pro` de qmake, un instalador
de Visual Studio y mucho copiar y pegar DLLs. Ahora todo está en este repo: **un comando compila
el `.exe` y otro genera un único `NimbleSetup.exe`**.

## Qué va dentro del .exe y qué no

| Componente | Cómo se integra | Por qué |
|---|---|---|
| Qt 6.8 (Widgets, OpenGL, Network) | **estático**, Conan | open source → se compila como `.lib` |
| OpenCV 4 (core, imgproc, imgcodecs) | **estático**, Conan | ídem |
| yaml-cpp | **estático**, Conan | ídem |
| H3D / HAPI + H3DUtil (+ FreeImage, teem, OpenEXR, pthread…) | DLL junto al exe (`third_party/h3d`) | solo existen precompiladas (vc16) |
| Irisbond Hiru API (+ sfml, VideoMan…) | DLL junto al exe (`third_party/irisbond`) | SDK propietario, solo DLL |
| Runtime MSVC (msvcp140, vcruntime140…) | copiado junto al exe + VC_redist | las DLLs de H3D usan el CRT dinámico (`/MD`) |
| Driver Touch Device (hd.dll, servicio USB) | **subinstalador** | es un driver: hay que instalarlo |
| Irisbond Hiru / Irisbond runtime | **subinstalador** (silencioso) | instala drivers de la cámara y DLLs x64 (ffmpeg) |

Un `.exe` 100 % autónomo no es posible: H3D e Irisbond solo se distribuyen como DLL y el háptico y
el eye-tracker necesitan drivers. Lo que sí queda resuelto: ya no hace falta Qt, ni windeployqt, ni
las DLLs de OpenCV, yaml-cpp, GLEW o wxWidgets (estas dos últimas nunca las usaba el código).

## Compilar (en Windows)

Requisitos: **Visual Studio 2022** (carga "Desarrollo de escritorio con C++"), **CMake ≥ 3.21**,
**Python + Conan 2** (`pip install conan`). Para el instalador, además **Inno Setup 6**
(`winget install JRSoftware.InnoSetup`).

> Clona el repo en una unidad de Windows (p. ej. `C:\src\nimble`), no en `\\wsl$\…`.
> La primera vez Conan compila Qt desde el código fuente (≈ 1 h); después queda en caché.

```powershell
.\scripts\build.ps1              # -> dist\Nimble.exe (ya se puede ejecutar)
.\scripts\build.ps1 -Run         # compila y lo arranca
.\scripts\build.ps1 -Console     # con ventana de consola para ver los logs (cout)
.\scripts\build.ps1 -Installer   # además -> out\NimbleSetup-1.0.0.exe
```

O doble clic en `build.bat` (compila y genera el instalador).

A mano:

```powershell
conan install . --build=missing -s build_type=Release -s compiler.cppstd=17
cmake --preset conan-default
cmake --build --preset conan-release
cmake --install build --config Release --prefix dist
```

Para depurar, compila en Release o RelWithDebInfo; **Debug no funciona** porque las DLLs de H3D se
compilaron en Release con el CRT dinámico.

## Instalador

`installer/nimble.iss` (Inno Setup) genera un único `NimbleSetup-x.y.z.exe` que:

1. Copia Nimble a `C:\Program Files\Nimble` (exe, DLLs, `patterns/`) y crea los accesos directos.
2. Instala VC++ Redistributable x64 en silencio.
3. Instala Irisbond Hiru 1.0.5 e Irisbond 1.0.1 en silencio (se desmarca solo si ya está instalado).
4. Lanza el instalador del Touch Device Driver (interactivo, porque puede pedir reiniciar).
   También queda en `C:\Program Files\Nimble\Install` y en el menú Inicio.

Los subinstaladores no van en git (≈ 300 MB): ver `installer/redist/README.md`.

Las grabaciones se guardan por defecto en `Documentos\Nimble` (Program Files es de solo lectura).

## Estructura

```
CMakeLists.txt        build (MSVC x64)
conanfile.py          Qt / OpenCV / yaml-cpp estáticos
src/ inc/             código de Nimble
patterns/             patrones .bmp (se copian junto al exe)
resources/            icono + recurso de versión de Windows
third_party/h3d       cabeceras, .lib y DLLs de HAPI/H3DUtil (solo lo necesario)
third_party/irisbond  cabecera, .lib y DLLs de Irisbond Hiru
installer/            script de Inno Setup + subinstaladores
scripts/build.ps1     build de un solo comando
```

Las DLLs de `third_party/*/bin` se obtuvieron recorriendo las tablas de importación de
`HAPI_vc16.dll`, `H3DUtil_vc16.dll` e `IrisbondHiruAPI.dll`. Si se añade otra función del SDK y
falta una DLL al arrancar, cópiala a la carpeta `bin` del SDK correspondiente.
