; Inno Setup 6 script for Lumina.
;
; Per-user install (no admin prompt): the app, its Qt/mpv runtime and the icon
; land in %LOCALAPPDATA%\Programs\Lumina, so anything the user can run can also
; update it. File associations are registered by the executable itself
; (Lumina.exe --register-defaults) so the installer, the app and
; scripts/register-defaults.ps1 can never disagree about the extension list.
;
; Build: powershell -File scripts\build-installer.ps1
; Manual: iscc installer\lumina.iss /DSourceDir=<repo>

#ifndef SourceDir
  #define SourceDir ".."
#endif
#ifndef MyAppVersion
  #define MyAppVersion "0.1.1"
#endif

#define MyAppName "Lumina"
#define MyAppPublisher "Lumina"
#define MyAppExeName "Lumina.exe"
#define MyAppId "Lumina.Media"

[Setup]
AppId={{7E4B1E7C-3C11-4D6E-9C1A-6C0F0C5E9A21}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
VersionInfoVersion={#MyAppVersion}
VersionInfoProductName={#MyAppName}
VersionInfoDescription=Lumina media player installer
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=commandline
OutputDir={#SourceDir}\dist
OutputBaseFilename=Lumina-{#MyAppVersion}-Setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
SetupIconFile={#SourceDir}\src\resources\icons\lumina.ico
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}
ShowLanguageDialog=no
CloseApplications=yes
RestartApplications=no
ChangesAssociations=yes
AllowNoIcons=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "associations"; Description: "Make Lumina my default media player for supported formats (confirm in Windows)"; GroupDescription: "File types"
Name: "registerstartup"; Description: "Add Lumina to the Start menu"; GroupDescription: "Shortcuts"

[Files]
; Executable and its runtime. The build directory is the output of
; windeployqt, so every Qt plugin and DLL the app needs is already there.
Source: "{#SourceDir}\build\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\build\*.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\build\platforms\*"; DestDir: "{app}\platforms"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\imageformats\*"; DestDir: "{app}\imageformats"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\iconengines\*"; DestDir: "{app}\iconengines"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\networkinformation\*"; DestDir: "{app}\networkinformation"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\tls\*"; DestDir: "{app}\tls"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\generic\*"; DestDir: "{app}\generic"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\qml\*"; DestDir: "{app}\qml"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\LICENSES\*"; DestDir: "{app}\LICENSES"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\docs\default-app.md"; DestDir: "{app}\docs"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: registerstartup
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
; Registration is done by the app so the extension list cannot drift from the
; one compiled into the binary.
Filename: "{app}\{#MyAppExeName}"; Parameters: "--register-defaults"; \
  StatusMsg: "Registering media file types..."; Flags: runhidden waituntilterminated; \
  Tasks: associations
; Windows protects existing per-extension UserChoice values. The visible
; post-install action opens Lumina's Default apps page for the user's approval.
; Silent installations register Lumina but cannot silently replace those choices.
Filename: "{app}\{#MyAppExeName}"; Parameters: "--set-defaults"; \
  Description: "Finish choosing Lumina as default in Windows Settings"; \
  Flags: postinstall skipifsilent; Tasks: associations
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#MyAppName}}"; \
  Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{app}\{#MyAppExeName}"; Parameters: "--unregister-defaults"; \
  Flags: runhidden waituntilterminated; RunOnceId: "LuminaUnregister"

[Code]
var
  AssocPage: TOutputMsgWizardPage;

function InitializeSetup(): Boolean;
begin
  Result := True;
end;

procedure InitializeWizard();
begin
  AssocPage := CreateOutputMsgPage(wpSelectTasks,
    'Default media player',
    'Lumina registers the formats it can play',
    'Select the file-types option to register every supported video, audio ' +
    'and playlist format. Types without a prior Windows choice open with ' +
    'Lumina immediately.' + #13#10#13#10 +
    'Windows protects defaults already assigned to another app. On the final ' +
    'page, keep "Finish choosing Lumina as default" checked. Windows will ' +
    'open Default apps > Lumina; click "Set defaults" there to confirm ' +
    'the remaining supported formats.' + #13#10#13#10 +
    'No administrator rights are needed: everything is stored for your user only.');
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    { Registration runs through [Run] so a failure surfaces in the log. }
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
  begin
    { The uninstaller's [UninstallRun] already removed the per-user keys. }
  end;
end;
