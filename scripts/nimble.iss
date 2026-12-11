#define AppVersion   "1.0.0"
#define VCRedist     "VC_redist.x64.exe"
#define IrisbondHiru "Irisbond Hiru Setup 1.0.5_en.exe"
#define IrisbondDuo  "Irisbond Setup 1.0.2_en.exe"
#define TouchDriver  "Touch_Device_Driver_2023.10.11.exe"
#define Deps         "..\installer"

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
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern

[Languages]
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "en"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "irisbond"; Description: "Instalar Irisbond (eye tracker Hiru)"; GroupDescription: "Drivers:"; Check: not IrisbondInstalled
Name: "touchdriver"; Description: "Instalar Touch Device Driver (háptico 3D Systems)"; GroupDescription: "Drivers:"

[Files]
Source: "..\build\dist\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#Deps}\{#VCRedist}"; DestDir: "{tmp}"; Flags: deleteafterinstall
Source: "{#Deps}\{#IrisbondHiru}"; DestDir: "{tmp}"; Flags: deleteafterinstall; Tasks: irisbond
Source: "{#Deps}\{#IrisbondDuo}"; DestDir: "{tmp}"; Flags: deleteafterinstall; Tasks: irisbond
Source: "{#Deps}\{#TouchDriver}"; DestDir: "{app}\Install"; Flags: ignoreversion

[Icons]
Name: "{group}\Nimble"; Filename: "{app}\Nimble.exe"; WorkingDir: "{app}"
Name: "{group}\Instalar Touch Device Driver"; Filename: "{app}\Install\{#TouchDriver}"
Name: "{group}\{cm:UninstallProgram,Nimble}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Nimble"; Filename: "{app}\Nimble.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{tmp}\{#VCRedist}"; Parameters: "/install /quiet /norestart"; StatusMsg: "Instalando Visual C++ Redistributable..."
Filename: "{tmp}\{#IrisbondHiru}"; Parameters: "/S"; StatusMsg: "Instalando Irisbond Hiru..."; Tasks: irisbond
Filename: "{tmp}\{#IrisbondDuo}"; Parameters: "/S"; StatusMsg: "Instalando Irisbond..."; Tasks: irisbond
Filename: "{app}\Install\{#TouchDriver}"; StatusMsg: "Instalando Touch Device Driver..."; Tasks: touchdriver; AfterInstall: CopyHdDll
Filename: "{app}\Nimble.exe"; Description: "{cm:LaunchProgram,Nimble}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: files; Name: "{app}\hd.dll"

[Code]
function IrisbondInstalled: Boolean;
begin
  Result := DirExists(ExpandConstant('{commonpf64}\Irisbond\Irisbond Hiru Libraries')) and
            DirExists(ExpandConstant('{commonpf32}\Irisbond\Irisbond Duo Drivers'));
end;

// HAPI necesita hd.dll (OpenHaptics) para detectar el Touch. El driver solo la
// deja dentro de su demo, así que la copiamos junto a Nimble.exe.
procedure CopyHdDll;
var
  Src, Dst: String;
begin
  Src := ExpandConstant('{commonpf64}\3D Systems\Touch Device Drivers\OpenHaptics_Demos\HapticDemo\HapticDemo_Data\Plugins\x86_64\hd.dll');
  Dst := ExpandConstant('{app}\hd.dll');
  if FileExists(Src) and not FileExists(Dst) then
    FileCopy(Src, Dst, False);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    CopyHdDll;
end;
