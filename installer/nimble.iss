; Instalador de Nimble (Inno Setup 6). Se genera con: scripts\build.ps1 -Installer
; Empaqueta build\dist + los sub-instaladores de esta carpeta (ver README.md).

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef DistDir
  #define DistDir "..\build\dist"
#endif
#define TouchDriver "Touch_Device_Driver_2023.10.11.exe"

[Setup]
AppId={{6F1B7C1E-2B7A-4C55-9E7E-6A3C0D5B9E11}
AppName=Nimble
AppVersion={#AppVersion}
AppPublisher=UC3M
DefaultDirName={autopf}\Nimble
DefaultGroupName=Nimble
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\Nimble.exe
SetupIconFile=..\resources\nimbleLogo.ico
OutputDir=..\build\out
OutputBaseFilename=NimbleSetup-{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
WizardStyle=modern

[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "irisbond"; Description: "Instalar Irisbond (eye tracker Hiru)"; GroupDescription: "Drivers:"
Name: "touchdriver"; Description: "Instalar Touch Device Driver (háptico 3D Systems)"; GroupDescription: "Drivers:"

[Files]
Source: "{#DistDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "VC_redist.x64.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall
Source: "Irisbond Hiru Setup 1.0.5_en.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall; Tasks: irisbond
Source: "Irisbond Setup 1.0.1_en.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall; Tasks: irisbond
; El driver Touch se queda en {app}\Install para poder reinstalarlo desde el menú Inicio
Source: "{#TouchDriver}"; DestDir: "{app}\Install"; Flags: ignoreversion

[Dirs]
; Carpeta de grabaciones
Name: "{userdocs}\Nimble"

[Icons]
Name: "{group}\Nimble"; Filename: "{app}\Nimble.exe"; WorkingDir: "{app}"
Name: "{group}\Instalar Touch Device Driver"; Filename: "{app}\Install\{#TouchDriver}"
Name: "{group}\{cm:UninstallProgram,Nimble}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Nimble"; Filename: "{app}\Nimble.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{tmp}\VC_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Instalando Visual C++ Redistributable..."
Filename: "{tmp}\Irisbond Hiru Setup 1.0.5_en.exe"; Parameters: "/S"; StatusMsg: "Instalando Irisbond Hiru..."; Tasks: irisbond
Filename: "{tmp}\Irisbond Setup 1.0.1_en.exe"; Parameters: "/S"; StatusMsg: "Instalando Irisbond..."; Tasks: irisbond
; Interactivo: es un driver y puede pedir reiniciar
Filename: "{app}\Install\{#TouchDriver}"; StatusMsg: "Instalando Touch Device Driver..."; Tasks: touchdriver
Filename: "{app}\Nimble.exe"; Description: "{cm:LaunchProgram,Nimble}"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent

[Code]
// Desmarca "Instalar Irisbond" si ya está instalado
var Defaulted: Boolean;

procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID = wpSelectTasks) and not Defaulted then
  begin
    Defaulted := True;
    if DirExists(ExpandConstant('{commonpf64}\Irisbond')) or DirExists(ExpandConstant('{commonpf32}\Irisbond')) then
      WizardSelectTasks('!irisbond');
  end;
end;
