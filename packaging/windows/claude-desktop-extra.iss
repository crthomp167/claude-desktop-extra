; claude-desktop-extra.iss - Inno Setup installer for the Windows build.
;
; Compiled by scripts/windows/build-windows.sh --installer (or the Build Windows
; workflow) with ISCC.exe and these defines:
;   /DAppVersion=19.39161.8           upstream Claude Desktop version
;   /DAppArch=x64                     x64 or arm64
;   /DAppTree=<dir>                   the patched app files (the app\ folder's content)
;   /DStageDir=<dir>                  VERSION.txt, README-Windows.txt, Install.cmd,
;                                     Install-ClaudeExtra.ps1
;   /DOutputDir=<dir>                 where the setup .exe is written
;   /DOutputBaseFilename=<name>       setup .exe base name (no extension)
;
; Per-user install (no administrator rights): the app goes to
; %LOCALAPPDATA%\Programs\Claude Desktop Extra\app, the same folder the portable
; Install.cmd uses, so an existing install and its data carry over. User data
; (%APPDATA%\Claude*, %USERPROFILE%\.claude*) is never touched by the installer
; or its uninstaller. The installer is unsigned (the patched claude.exe cannot
; carry Anthropic's signature; see docs/windows.md, Code signing).

#ifndef AppVersion
  #error AppVersion must be defined
#endif
#ifndef AppArch
  #define AppArch "x64"
#endif
#ifndef AppTree
  #error AppTree must be defined
#endif
#ifndef StageDir
  #error StageDir must be defined
#endif
#ifndef OutputDir
  #define OutputDir "."
#endif
#ifndef OutputBaseFilename
  #define OutputBaseFilename "claude-desktop-extra-windows-setup"
#endif

#if AppArch == "arm64"
  #define ArchAllowed "arm64"
#else
  #define ArchAllowed "x64compatible"
#endif

[Setup]
AppId=ClaudeDesktopExtra
AppName=Claude Desktop Extra
AppVersion={#AppVersion}
AppVerName=Claude Desktop Extra {#AppVersion}
AppPublisher=claude-desktop-extra (unofficial)
AppPublisherURL=https://github.com/crthomp167/claude-desktop-extra
AppSupportURL=https://github.com/crthomp167/claude-desktop-extra/issues
AppUpdatesURL=https://github.com/crthomp167/claude-desktop-extra/releases
VersionInfoVersion={#AppVersion}.0
VersionInfoProductName=Claude Desktop Extra
VersionInfoDescription=Claude Desktop Extra {#AppVersion} installer
; Per-user install: no administrator rights, the portable Install.cmd folder.
PrivilegesRequired=lowest
DefaultDirName={localappdata}\Programs\Claude Desktop Extra
DefaultGroupName=Claude Desktop Extra
DisableProgramGroupPage=yes
DisableDirPage=auto
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBaseFilename}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed={#ArchAllowed}
ArchitecturesInstallIn64BitMode={#ArchAllowed}
UninstallDisplayName=Claude Desktop Extra {#AppVersion}
UninstallDisplayIcon={app}\app\claude.exe
CloseApplications=yes
RestartApplications=no
SetupLogging=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#AppTree}\*"; DestDir: "{app}\app"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#StageDir}\VERSION.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\README-Windows.txt"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\Install-ClaudeExtra.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\Install.cmd"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\Claude (Extra)"; Filename: "{app}\app\claude.exe"; WorkingDir: "{app}\app"; Comment: "Claude (claude-desktop-extra build)"
Name: "{group}\README (Windows)"; Filename: "{app}\README-Windows.txt"
Name: "{group}\{cm:UninstallProgram,Claude Desktop Extra}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Claude (Extra)"; Filename: "{app}\app\claude.exe"; WorkingDir: "{app}\app"; Tasks: desktopicon

[Run]
Filename: "{app}\app\claude.exe"; Description: "{cm:LaunchProgram,Claude (Extra)}"; WorkingDir: "{app}\app"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}\app"

[Code]
// The app is Claude Desktop Extra's own claude.exe, so the Restart Manager
// (CloseApplications) only closes that one. Nothing else is touched.
function InitializeSetup(): Boolean;
begin
  Result := True;
end;
