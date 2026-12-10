; VectorRelay for Windows - per-user installer (no admin rights). build.py compiles it with:
;   iscc /DAppVersion=1.0.0 /DSourceDir=<dist\VectorRelay> /DOutputDir=<dist> /DIconFile=<build\vectorrelay.ico> vectorrelay.iss
; Installs to %LOCALAPPDATA%\Programs\VectorRelay (to "VectorRelay Desktop" next to it where that folder is already used by
; something else), adds VectorRelay to the Start menu (and optionally the desktop) and lists it
; in Settings > Apps. The window keeps its data (what you saved in it) in %LOCALAPPDATA%\VectorRelay, which
; uninstalling leaves in place so a reinstall finds it again.

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "dist\VectorRelay"
#endif
#ifndef OutputDir
  #define OutputDir "dist"
#endif
#ifndef IconFile
  #define IconFile "build\vectorrelay.ico"
#endif

[Setup]
AppId={{A89180CC-4B61-5770-A2BA-F1531E88B61D}
AppName=VectorRelay
AppVersion={#AppVersion}
AppVerName=VectorRelay {#AppVersion}
AppPublisher=Juwen Lie
AppPublisherURL=https://vector-relay.pages.dev/
AppSupportURL=https://github.com/juw12/vector-relay
DefaultDirName={code:InstallFolder}
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
OutputDir={#OutputDir}
OutputBaseFilename=VectorRelay-Windows-Setup
SetupIconFile={#IconFile}
UninstallDisplayIcon={app}\VectorRelay.exe
UninstallDisplayName=VectorRelay
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=no
SetupLogging=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{userprograms}\VectorRelay"; Filename: "{app}\VectorRelay.exe"; Comment: "See and steer the AI chats on your own PC from your phone"
Name: "{userdesktop}\VectorRelay"; Filename: "{app}\VectorRelay.exe"; Comment: "See and steer the AI chats on your own PC from your phone"; Tasks: desktopicon

[Run]
Filename: "{app}\VectorRelay.exe"; Description: "{cm:LaunchProgram,VectorRelay}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{app}\VectorRelay.exe"; Parameters: "--stop"; Flags: runhidden waituntilterminated; RunOnceId: "StopVectorRelay"

[Code]
function HasFiles(const Folder: String): Boolean;
var
  Found: TFindRec;
begin
  Result := False;
  if FindFirst(Folder + '\*', Found) then
  begin
    try
      repeat
        if (Found.Name <> '.') and (Found.Name <> '..') then
          Result := True;
      until Result or not FindNext(Found);
    finally
      FindClose(Found);
    end;
  end;
end;

function InstallFolder(Param: String): String;
begin
  { %LOCALAPPDATA%\Programs\VectorRelay. Where that folder already holds something that is not this app (the
    VectorRelay relay keeps its Python files there: juw12/projects#176), this app goes to "VectorRelay Desktop" next to
    it. An update stays in the folder the app was installed to. }
  Result := ExpandConstant('{autopf}\VectorRelay');
  if HasFiles(Result) and not FileExists(Result + '\VectorRelay.exe') then
    Result := Result + ' Desktop';
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  ResultCode: Integer;
begin
  Result := '';
  { Updating: close an open VectorRelay window first so its files can be replaced. }
  if FileExists(ExpandConstant('{app}\VectorRelay.exe')) then
    Exec(ExpandConstant('{app}\VectorRelay.exe'), '--stop', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Attempt: Integer;
  Folder: String;
begin
  { VectorRelay.exe ran from this folder a moment ago (--stop above, or a window that was just closed). Windows can
    hold its runtime files for a second or two after it ends, and they would stay behind. Try again for up to
    ten seconds. Only the app's own _internal folder is removed this way, never anything else in the folder;
    what a person saved is kept outside this folder and stays. }
  if CurUninstallStep <> usPostUninstall then
    Exit;
  Folder := ExpandConstant('{app}');
  for Attempt := 1 to 20 do
  begin
    if not DirExists(Folder) then
      Break;
    Sleep(500);
    DelTree(Folder + '\_internal', True, True, True);
    RemoveDir(Folder);
  end;
end;
