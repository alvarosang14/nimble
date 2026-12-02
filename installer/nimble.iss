; Nimble - single installer (Inno Setup 6)
;
; Packs the output of `cmake --install` (dist/) and chains the installers that
; cannot be avoided because they install drivers / proprietary runtimes:
;   * VC++ Redistributable x64 (silent, WiX)
;   * Irisbond Hiru + Irisbond runtime (eye tracker, NSIS)
;   * 3D Systems Touch Device Driver (haptic device, NSIS - interactive because it may ask to reboot)
;
; Build it with scripts\build.ps1 -Installer, or by hand:
;   ISCC.exe installer\nimble.iss

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef DistDir
  #define DistDir "..\dist"
#endif
#define RedistDir "redist"

#define VcRedist      "VC_redist.x64.exe"
#define IrisHiruSetup "Irisbond Hiru Setup 1.0.5_en.exe"
#define IrisSetup     "Irisbond Setup 1.0.1_en.exe"
#define TouchDriver   "Touch_Device_Driver_2023.10.11.exe"

[Setup]
AppId={{6F1B7C1E-2B7A-4C55-9E7E-6A3C0D5B9E11}
AppName=Nimble
AppVersion={#AppVersion}
AppPublisher=UC3M
DefaultDirName={autopf}\Nimble
DefaultGroupName=Nimble
UninstallDisplayIcon={app}\Nimble.exe
SetupIconFile=..\resources\nimbleLogo.ico
OutputDir=..\out
OutputBaseFilename=NimbleSetup-{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Drivers and Program Files need admin rights
PrivilegesRequired=admin
WizardStyle=modern
DisableProgramGroupPage=yes

[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
; Irisbond: unchecked automatically when it is already installed (see [Code])
Name: "irisbond"; Description: "Instalar Irisbond (eye tracker Hiru)"; GroupDescription: "Drivers y software de hardware:"
Name: "touchdriver"; Description: "Instalar Touch Device Driver (dispositivo háptico 3D Systems)"; GroupDescription: "Drivers y software de hardware:"

[Files]
; Application: Nimble.exe + SDK DLLs + MSVC runtime + patterns
Source: "{#DistDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
; Sub-installers: extracted to a temp folder only when needed
Source: "{#RedistDir}\{#VcRedist}";      DestDir: "{tmp}"; Flags: deleteafterinstall
Source: "{#RedistDir}\{#IrisHiruSetup}"; DestDir: "{tmp}"; Flags: deleteafterinstall; Tasks: irisbond
Source: "{#RedistDir}\{#IrisSetup}";     DestDir: "{tmp}"; Flags: deleteafterinstall; Tasks: irisbond
; The touch driver is also kept in {app}\Install so it can be (re)installed later
Source: "{#RedistDir}\{#TouchDriver}";   DestDir: "{app}\Install"; Flags: ignoreversion

[Dirs]
; Default folder for recordings (see MainWindow.cpp)
Name: "{userdocs}\Nimble"

[Icons]
Name: "{group}\Nimble"; Filename: "{app}\Nimble.exe"; WorkingDir: "{app}"
Name: "{group}\Instalar Touch Device Driver"; Filename: "{app}\Install\{#TouchDriver}"
Name: "{group}\{cm:UninstallProgram,Nimble}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Nimble"; Filename: "{app}\Nimble.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
; 1) MSVC runtime (also shipped app-local, this is a safety net for the Irisbond/H3D DLLs)
Filename: "{tmp}\{#VcRedist}"; Parameters: "/install /quiet /norestart"; StatusMsg: "Instalando Visual C++ Redistributable..."; Flags: waituntilterminated
; 2) Irisbond (NSIS installers -> /S = silent)
Filename: "{tmp}\{#IrisHiruSetup}"; Parameters: "/S"; StatusMsg: "Instalando Irisbond Hiru..."; Flags: waituntilterminated; Tasks: irisbond
Filename: "{tmp}\{#IrisSetup}";     Parameters: "/S"; StatusMsg: "Instalando Irisbond..."; Flags: waituntilterminated; Tasks: irisbond
; 3) Touch Device Driver: interactive (driver install + possible reboot prompt)
Filename: "{app}\Install\{#TouchDriver}"; StatusMsg: "Instalando Touch Device Driver..."; Flags: waituntilterminated; Tasks: touchdriver
; Launch Nimble at the end
Filename: "{app}\Nimble.exe"; Description: "{cm:LaunchProgram,Nimble}"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent

[Code]
var
  TasksDefaulted: Boolean;

function IrisbondInstalled(): Boolean;
begin
  Result := DirExists(ExpandConstant('{commonpf64}\Irisbond')) or
            DirExists(ExpandConstant('{commonpf32}\Irisbond'));
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if (CurPageID = wpSelectTasks) and (not TasksDefaulted) then
  begin
    TasksDefaulted := True;
    if IrisbondInstalled() then
      WizardSelectTasks('!irisbond');
  end;
end;
