[Setup]
AppId=CoreyRo.Serum.Desktop
AppName=Serum
AppVersion={#SerumVersion}
AppPublisher=Corey Rodems
VersionInfoVersion={#SerumVersion}.0
VersionInfoDescription=Serum IDE Setup
DefaultDirName={localappdata}\Programs\Serum Desktop
DisableDirPage=no
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=Serum-Setup-windows-x86_64
SetupIconFile={#Payload}\assets\Serum.ico
WizardStyle=modern
DisableWelcomePage=no
WizardImageFile={#Art}\panel.bmp,{#Art}\panel-2.bmp,{#Art}\panel-3.bmp
WizardSmallImageFile={#Art}\badge.bmp,{#Art}\badge-2.bmp,{#Art}\badge-3.bmp
UninstallDisplayIcon={app}\Serum.exe
Compression=lzma2
SolidCompression=yes
CloseApplications=no
DisableProgramGroupPage=yes

[Messages]
WelcomeLabel1=Welcome to Serum
WelcomeLabel2=Install the Serum IDE {#SerumVersion} preview for your Windows account.%n%nClose Serum before continuing. You can choose the installation folder on the next page.
FinishedHeadingLabel=Serum is ready
FinishedLabel=Open Serum from the Start menu or launch Serum.exe from the installation folder.
FinishedLabelNoIcons=Open Serum.exe from the installation folder.

[Tasks]
Name: "startmenu"; Description: "Create a Start menu shortcut"

[Files]
Source: "{#Art}\serum-files.txt"; DestDir: "{app}"
Source: "{#Payload}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{userprograms}\Serum Desktop\Serum"; Filename: "{app}\Serum.exe"; WorkingDir: "{app}"; Tasks: startmenu

[Code]
function CheckUpgradeFiles(Target: String): String;
var
  Incoming, Previous: TArrayOfString;
  I, J: Integer;
  Name, Path, Expected: String;
begin
  Result := 'Unable to verify files for this update. Repair the installation from a trusted backup.';
  ExtractTemporaryFile('serum-files.txt');
  if not LoadStringsFromFile(ExpandConstant('{tmp}\serum-files.txt'), Incoming) or
     not LoadStringsFromFile(AddBackslash(Target) + 'serum-files.txt', Previous) then exit;
  for I := 0 to GetArrayLength(Incoming) - 1 do begin
    Name := Copy(Incoming[I], 67, MaxInt);
    Path := AddBackslash(Target) + Name;
    if FileExists(Path) then begin
      Expected := '';
      for J := 0 to GetArrayLength(Previous) - 1 do
        if CompareText(Name, Copy(Previous[J], 67, MaxInt)) = 0 then
          Expected := Copy(Previous[J], 1, 64);
      if (Expected = '') or (CompareText(GetSHA256OfFile(Path), Expected) <> 0) then begin
        Result := 'Back up and move the changed or unrelated file before updating: ' + Path;
        exit;
      end;
    end;
  end;
  Result := '';
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  RuntimeInstalled: Cardinal;
  Target, Existing, InstalledVersion: String;
  Entry: TFindRec;
  Marker: AnsiString;
  Current, Candidate: Int64;
begin
  if not RegQueryDWordValue(HKLM32, 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64',
     'Installed', RuntimeInstalled) or (RuntimeInstalled <> 1) then begin
    Result := 'Install the Microsoft Visual C++ v14 Redistributable (x64) from https://aka.ms/vc14/vc_redist.x64.exe and retry.';
    exit;
  end;
  Target := ExpandConstant('{app}');
  if RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Uninstall\CoreyRo.Serum.Desktop_is1',
     'InstallLocation', Existing) then begin
    if CompareText(RemoveBackslashUnlessRoot(Existing), RemoveBackslashUnlessRoot(Target)) <> 0 then begin
      Result := 'Serum is already installed in ' + Existing + '. Update it there or uninstall it first.';
      exit;
    end;
    if not LoadStringFromFile(AddBackslash(Target) + '.serum-inno-install', Marker) or
       (Trim(String(Marker)) <> 'CoreyRo/Serum') then begin
      Result := 'The Serum ownership marker is missing or invalid. Choose a clean installation after uninstalling the registered copy.';
      exit;
    end;
    if not RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Uninstall\CoreyRo.Serum.Desktop_is1',
       'DisplayVersion', InstalledVersion) or not StrToVersion(InstalledVersion, Current) or
       not StrToVersion('{#SerumVersion}', Candidate) or (ComparePackedVersion(Current, Candidate) > 0) then
      Result := 'Close this installer and use the same or a newer Serum version.'
    else
      Result := CheckUpgradeFiles(Target);
    exit;
  end;
  if FindFirst(AddBackslash(Target) + '*', Entry) then
  try
    repeat
      if (Entry.Name <> '.') and (Entry.Name <> '..') then begin
        Result := 'Choose an empty folder for Serum.';
        exit;
      end;
    until not FindNext(Entry);
  finally
    FindClose(Entry);
  end;
end;
