# Sub-installers (not in git)

`installer/nimble.iss` packs these files into `NimbleSetup.exe`. They are too big for git
(~300 MB), so put them here by hand before running `build.ps1 -Installer`:

| File | Where to get it | How it runs |
|---|---|---|
| `VC_redist.x64.exe` | https://aka.ms/vs/17/release/vc_redist.x64.exe | silent |
| `Irisbond Hiru Setup 1.0.5_en.exe` | `Irisbond_x64_UC3M.zip` → `x64/` (from the tutor / Irisbond) | silent (`/S`) |
| `Irisbond Setup 1.0.1_en.exe` | `IrisbondAPI.zip` → `IrisbondAPI/x86/` | silent (`/S`) |
| `Touch_Device_Driver_2023.10.11.exe` | https://support.3dsystems.com/s/article/Haptic-Device-Drivers | interactive (driver + reboot) |
