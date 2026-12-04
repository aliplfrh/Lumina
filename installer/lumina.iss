; Inno Setup script for Lumina (per-user install, no admin required).
; Build with: iscc installer\lumina.iss (from repo root or pass /DMySourceDir=...)

#define MyAppName "Lumina"
#define MyAppVersion "0.1.0"
#define MyAppPublisher "Lumina"
#define MyAppExeName "Lumina.exe"

[Setup]
AppId={{8C1F4B21-4B9A-4D6E-9B7B-LUMINA0001}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputBaseFilename=Lumina-Setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\{#MyAppExeName}
UninstallDisplayName={#MyAppName}
ChangesAssociations=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "indonesian"; MessagesFile: "compiler:Languages\Indonesian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
Name: "associations"; Description: "Register {#MyAppName} as a media player (user confirms defaults in Windows)"; GroupDescription: "{cm:FileTypeSection}"

[Files]
Source: "{#SourceDir}\build\Lumina.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\build\*.dll"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\qml\*"; DestDir: "{app}\qml"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\platforms\*"; DestDir: "{app}\platforms"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\imageformats\*"; DestDir: "{app}\imageformats"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\iconengines\*"; DestDir: "{app}\iconengines"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\networkinformation\*"; DestDir: "{app}\networkinformation"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\tls\*"; DestDir: "{app}\tls"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\build\generic\*"; DestDir: "{app}\generic"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\LICENSES\*"; DestDir: "{app}\LICENSES"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#SourceDir}\installer\file-associations.txt"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Registry]
Root: HKCU; Subkey: "Software\Classes\Applications\{#MyAppExeName}"; ValueType: string; ValueName: ""; ValueData: "{#MyAppName}"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\Applications\{#MyAppExeName}\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\{#MyAppExeName}"" ""%1"""; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\RegisteredApplications"; ValueType: string; ValueName: "{#MyAppName}"; ValueData: "Software\{#MyAppName}\Capabilities"; Flags: uninsdeletevalue

[Code]
var
  AssocPage: TInputOptionWizardPage;

procedure RegisterAssociations();
var
  Lines: TArrayOfString;
  I, J: Integer;
  Ext: String;
  Parts: TArrayOfString;
begin
  if not LoadStringsFromFile(ExpandConstant('{app}\file-associations.txt'), Lines) then
    Exit;
  RegWriteString(HKCU, 'Software\Classes\Lumina.Media', '', 'Lumina media file');
  RegWriteString(HKCU, 'Software\Classes\Lumina.Media\DefaultIcon', '', ExpandConstant('{app}\{#MyAppExeName},0'));
  RegWriteString(HKCU, 'Software\Classes\Lumina.Media\shell\open\command', '',
    ExpandConstant('"{app}\{#MyAppExeName}" "%1"'));
  for I := 0 to GetArrayLength(Lines) - 1 do
  begin
    Ext := Trim(Lines[I]);
    if (Ext <> '') and (Ext[1] <> ';') and (Ext[1] <> '#') then
    begin
      if not RegKeyExists(HKCU, 'Software\Classes\' + Ext + '\OpenWithProgids') then
        RegCreateKey(HKCU, 'Software\Classes\' + Ext + '\OpenWithProgids');
      RegWriteString(HKCU, 'Software\Classes\' + Ext + '\OpenWithProgids', 'Lumina.Media', '');
      RegWriteString(HKCU, 'Software\Classes\' + Ext, '', 'Lumina.Media');
      RegWriteString(HKCU, 'Software\Lumina\Capabilities\FileAssociations', Ext, 'Lumina.Media');
    end;
  end;
end;

procedure InitializeWizard();
begin
  AssocPage := CreateInputOptionPage(wpSelectTasks, 'Media associations', 'Default player',
    'Register Lumina for video, audio and playlist files', True, False);
  AssocPage.Add('Register media file associations');
  AssocPage.Values[0] := True;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    if AssocPage.Values[0] then
      RegisterAssociations();
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
end;