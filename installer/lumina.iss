; Inno Setup 6 script for Lumina.
;
; Per-user install (no admin prompt): the app, its Qt/mpv runtime and the icon
; land in %LOCALAPPDATA%\Programs\Lumina, so anything the user can run can also
; update it. File associations are registered by the executable itself
; (Lumina.exe --register-defaults --categories=...) so the installer, the app
; and scripts/register-defaults.ps1 can never disagree about the extension list.
;
; Build: powershell -File scripts\build-installer.ps1
; Manual: iscc installer\lumina.iss /DSourceDir=<repo>

#ifndef SourceDir
  #define SourceDir ".."
#endif
#ifndef MyAppVersion
  #define MyAppVersion "0.1.3"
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
Name: "associations"; Description: "Make Lumina my default media player (confirm in Windows)"; GroupDescription: "File types and Explorer integration"
Name: "associations\video"; Description: "Video formats (MP4, MKV, WebM, AVI, MOV, ...)"; GroupDescription: "File types and Explorer integration"
Name: "associations\audio"; Description: "Audio formats (MP3, FLAC, M4A, WAV, OGG, ...)"; GroupDescription: "File types and Explorer integration"
Name: "associations\playlist"; Description: "Playlists (M3U, M3U8, PLS, XSPF)"; GroupDescription: "File types and Explorer integration"
Name: "contextmenu"; Description: "Add ""Play with Lumina"" to File Explorer right-click menu"; GroupDescription: "File types and Explorer integration"
Name: "registerstartup"; Description: "Add Lumina to the Start menu"; GroupDescription: "Shortcuts"
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "Shortcuts"; Flags: unchecked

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
; Registration is done by the app so the extension list and per-format icons
; stay in sync with the binary.
Filename: "{app}\{#MyAppExeName}"; Parameters: "--register-defaults --categories={code:SelectedAssocCategories}"; \
  StatusMsg: "Registering media file types..."; Flags: runhidden waituntilterminated; \
  Check: HasSelectedAssocCategories
Filename: "{app}\{#MyAppExeName}"; Parameters: "--register-context-menu"; \
  StatusMsg: "Adding File Explorer context menu..."; Flags: runhidden waituntilterminated; \
  Tasks: contextmenu
; Windows protects existing per-extension UserChoice values. On Windows 11 this
; deep-links straight to Default apps > Lumina with a one-click "Set default" button.
Filename: "{app}\{#MyAppExeName}"; Parameters: "--set-defaults --categories={code:SelectedAssocCategories}"; \
  Description: "Open Windows Default apps to finish setting Lumina as default (one click on Windows 11)"; \
  Flags: postinstall skipifsilent; Check: HasSelectedAssocCategories
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#MyAppName}}"; \
  Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{app}\{#MyAppExeName}"; Parameters: "--unregister-defaults"; \
  Flags: runhidden waituntilterminated; RunOnceId: "LuminaUnregister"

[Code]
var
  AssocPage: TOutputMsgWizardPage;

function SelectedAssocCategories(Param: String): String;
var
  Cats: String;
begin
  Cats := '';
  if WizardIsTaskSelected('associations\video') then
    Cats := Cats + 'video,';
  if WizardIsTaskSelected('associations\audio') then
    Cats := Cats + 'audio,';
  if WizardIsTaskSelected('associations\playlist') then
    Cats := Cats + 'playlist,';
  if (Cats = '') and WizardIsTaskSelected('associations') then
    Cats := 'video,audio,playlist,';
  if (Length(Cats) > 0) and (Cats[Length(Cats)] = ',') then
    Delete(Cats, Length(Cats), 1);
  Result := Cats;
end;

function HasSelectedAssocCategories(): Boolean;
begin
  Result := SelectedAssocCategories('') <> '';
end;

function InitializeSetup(): Boolean;
begin
  Result := True;
end;

procedure InitializeWizard();
begin
  AssocPage := CreateOutputMsgPage(wpSelectTasks,
    'Default media player',
    'One click to finish in Windows Settings',
    'Lumina registers every format category you selected along with per-format ' +
    'Explorer icons. File types without a prior Windows default open in Lumina ' +
    'immediately.' + #13#10#13#10 +
    'For formats already assigned to another app, Windows requires your ' +
    'confirmation. On the final page, keep "Open Windows Default apps" checked. ' +
    'On Windows 11 this jumps straight to Lumina''s Default apps page — click ' +
    '"Set default" at the top once to confirm all selected types.' + #13#10#13#10 +
    'No administrator rights are needed: everything is stored for your user only.');
end;

function ShouldSkipPage(PageID: Integer): Boolean;
begin
  Result := False;
  if (AssocPage <> nil) and (PageID = AssocPage.ID) then
    Result := not HasSelectedAssocCategories();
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
    { The uninstaller's [UninstallRun] already removed per-user keys and context menus. }
  end;
end;
