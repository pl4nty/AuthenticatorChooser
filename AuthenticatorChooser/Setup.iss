; Inno Setup script for AuthenticatorChooser, compiled in CI.
; ISCC is invoked with /DArch=win-x64|win-arm64, /DSourceExe=<absolute path to signed exe> and /DAppVersion=<version>.

#define AppName "AuthenticatorChooser"
#define AppExeName "AuthenticatorChooser.exe"
#define AppPublisher "Ben Hutchison"

#if Arch == "win-arm64"
  #define ArchId "arm64"
#else
  #define ArchId "x64compatible"
#endif

[Setup]
AppId={{ce8383a4-bdac-4d97-b0a6-8fc582b4c102}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed={#ArchId}
ArchitecturesInstallIn64BitMode={#ArchId}
UninstallDisplayIcon={app}\{#AppExeName}
; Emit the installer into the publish folder so it's uploaded alongside the main binary.
OutputDir=bin\Release\net8.0-windows\{#Arch}\publish
OutputBaseFilename={#AppName}-{#AppVersion}-{#Arch}-Setup
Compression=lzma2
SolidCompression=yes

[Files]
Source: "{#SourceExe}"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
; A standard user installs with a different admin account, so {userstartup} would be the wrong user's folder
Name: "{commonstartup}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Parameters: "{code:GetArguments}"

[Run]
; UIAccess programs can only be started by an unelevated process using ShellExecute, because CreateProcess fails with ERROR_ELEVATION_REQUIRED
Filename: "{app}\{#AppExeName}"; Parameters: "{code:GetArguments}"; Description: "Start {#AppName} now"; Flags: nowait runasoriginaluser shellexec

[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/im {#AppExeName} /f"; Flags: runhidden; RunOnceId: "StopApp"

; https://github.com/DomGries/InnoDependencyInstaller - downloads and installs the .NET Desktop Runtime 8 if it's missing
#include "CodeDependencies.iss"

[Code]
var
  ArgumentsPage: TInputQueryWizardPage;

function GetArguments(Param: String): String;
begin
  Result := ArgumentsPage.Values[0];
end;

<event('InitializeWizard')>
procedure CreateArgumentsPage;
begin
  ArgumentsPage := CreateInputQueryPage(wpSelectDir, 'Options', 'Customize how {#AppName} runs for all users of this computer.',
    'Optionally enter command-line arguments, such as --skip-all-non-security-key-options.');
  ArgumentsPage.Add('Arguments:', False);
  // Silent installs can use /Arguments="...", and upgrades keep the previous value
  ArgumentsPage.Values[0] := ExpandConstant('{param:Arguments|' + GetPreviousData('Arguments', '') + '}');
end;

procedure RegisterPreviousData(PreviousDataKey: Integer);
begin
  SetPreviousData(PreviousDataKey, 'Arguments', ArgumentsPage.Values[0]);
end;

function InitializeSetup: Boolean;
begin
  Dependency_AddDotNet80Desktop;
  Result := True;
end;

// Restart Manager can't close instances in other users' sessions, which would make upgrades fail because the file is in use
<event('PrepareToInstall')>
function StopApp(var NeedsRestart: Boolean): String;
var
  ResultCode: Integer;
begin
  Exec(ExpandConstant('{sys}\taskkill.exe'), '/im {#AppExeName} /f', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
end;
