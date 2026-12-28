#define MyAppName "DeGlitch"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "DeGlitch"
#define MyAppExeName "de_glitch.exe"
#define ReleaseDir "D:\Studio Projects\de_glitch\build\windows\x64\runner\Release"

[Setup]
AppId={{B8A07B43-9B17-4BD7-8E0E-E29D4B9CE810}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\DeGlitch
DefaultGroupName=DeGlitch
UninstallDisplayName=DeGlitch
UninstallDisplayIcon={app}\{#MyAppExeName}
OutputDir=D:\Studio Projects\de_glitch\dist\windows
OutputBaseFilename=DeGlitch-Setup-1.0.0-x64
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
PrivilegesRequired=admin
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
DisableProgramGroupPage=yes
CloseApplications=yes
RestartIfNeededByRun=no

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked

[Files]
; Package the complete Flutter release directory, including data, plugin DLLs,
; the WireGuard helper executable, and the native tunnel runtime DLLs.
; Exclude development linker outputs and sensitive configuration/key file types.
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs; Excludes: "*.lib,*.exp,*.pdb,*.key,*.pem,*.ppk,*.p12,*.pfx,*.p8,*.jks,*.keystore,*.mobileprovision,*.conf,*.env*,*.secret*,*.credentials*,*.zip,*serviceAccount*.json,*service-account*.json,*firebase-adminsdk*.json,google-services.json,GoogleService-Info.plist"

[Icons]
Name: "{autoprograms}\DeGlitch"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\DeGlitch"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "Launch DeGlitch"; Flags: postinstall nowait skipifsilent
