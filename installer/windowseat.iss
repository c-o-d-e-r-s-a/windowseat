; WindowSeat setup (Inno Setup 6). Does as little as possible: copies the files, then Install.ps1 does the real setup.
; Build: ISCC.exe /DAppVersion=1.2.3 installer\windowseat.iss   ->   dist\Windowseat-Setup.exe
; Silent switches (winget, scripts): /VERYSILENT /SUPPRESSMSGBOXES /NORESTART

#ifndef AppVersion
  #define AppVersion "0.0.0-dev"
#endif

[Setup]
; Never change AppId: it is how upgrades and the uninstall entry find an existing install.
AppId={{2710DE41-F86E-403A-8AD8-6AA27212B24F}
AppName=WindowSeat
AppVersion={#AppVersion}
AppPublisher=Saad Agaria
AppPublisherURL=https://github.com/c-o-d-e-r-s-a/windowseat
; The folder name stays "Windowseat" (existing installs, the scheduled task and Install.ps1 use it).
DefaultDirName={localappdata}\Programs\Windowseat
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Welcome -> Install -> Finish: no folder, group or ready pages.
DisableWelcomePage=no
DisableDirPage=yes
DisableProgramGroupPage=yes
DisableReadyPage=yes
ShowLanguageDialog=no
WizardStyle=modern
SetupIconFile=..\assets\windowseat.ico
UninstallDisplayIcon={app}\windowseat.ico
UninstallDisplayName=WindowSeat
; App.ps1 holds this mutex while its window is open; Setup and the uninstaller then ask the user to close it.
AppMutex=Local\WindowseatApp
OutputDir=..\dist
OutputBaseFilename=Windowseat-Setup
Compression=lzma2
SolidCompression=yes

; Inno ships no Hindi, Indonesian or Simplified Chinese; those users see English here (the app itself is translated).
[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"
Name: "german"; MessagesFile: "compiler:Languages\German.isl"
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "japanese"; MessagesFile: "compiler:Languages\Japanese.isl"
Name: "korean"; MessagesFile: "compiler:Languages\Korean.isl"
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"

[CustomMessages]
english.InstallFailed=WindowSeat could not finish setup. You can find the reason in this file:%n%n%1
spanish.InstallFailed=WindowSeat no pudo terminar la instalación. Puede ver el motivo en este archivo:%n%n%1
brazilianportuguese.InstallFailed=O WindowSeat não conseguiu concluir a instalação. Veja o motivo neste arquivo:%n%n%1
french.InstallFailed=WindowSeat n'a pas pu terminer l'installation. Vous trouverez la raison dans ce fichier :%n%n%1
german.InstallFailed=WindowSeat konnte die Einrichtung nicht abschließen. Den Grund finden Sie in dieser Datei:%n%n%1
russian.InstallFailed=Не удалось завершить установку WindowSeat. Причину можно найти в этом файле:%n%n%1
japanese.InstallFailed=WindowSeat のセットアップを完了できませんでした。原因は次のファイルで確認できます:%n%n%1
korean.InstallFailed=WindowSeat 설정을 완료하지 못했습니다. 이유는 다음 파일에서 확인할 수 있습니다:%n%n%1
arabic.InstallFailed=تعذّر على WindowSeat إكمال الإعداد. يمكنك معرفة السبب في هذا الملف:%n%n%1
turkish.InstallFailed=WindowSeat kurulumu tamamlanamadı. Nedenini bu dosyada bulabilirsiniz:%n%n%1

; The files go flat into {app}, the layout Install.ps1 itself creates. No media, ever.
[Files]
Source: "..\src\*.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\src\WsCaption.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\locales\*.json"; DestDir: "{app}\locales"; Flags: ignoreversion
Source: "..\assets\windowseat.ico"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\packs\starter\release.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\packs\starter\pack.csv"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\docs\wallpaper-sites.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\docs\my-recommendations.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\NOTICE"; DestDir: "{app}"; Flags: ignoreversion

; Finish page checkbox (ticked by default); skipped for silent installs, so winget never opens the app.
[Run]
Filename: "{sys}\conhost.exe"; Parameters: "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File ""{app}\App.ps1"""; Description: "{cm:LaunchProgram,WindowSeat}"; WorkingDir: "{sys}"; Flags: nowait postinstall skipifsilent

; Uninstall.ps1 removes the task, shortcuts, config, state and log, and also deletes {app}. Inno's uninstaller runs from a
; temporary copy of itself, so that is safe; [UninstallDelete] only covers a failed script.
[UninstallRun]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\Uninstall.ps1"" -Silent"; WorkingDir: "{sys}"; Flags: runhidden waituntilterminated; RunOnceId: "WindowSeatUninstall"

[UninstallDelete]
Type: filesandordirs; Name: "{app}"

[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
begin
  if CurStep = ssPostInstall then
  begin
    { App.ps1's About page reads this file. }
    SaveStringToFile(ExpandConstant('{app}\VERSION'), '{#AppVersion}', False);
    if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
      '-NoProfile -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\Install.ps1') + '" -Silent',
      ExpandConstant('{sys}'), SW_HIDE, ewWaitUntilTerminated, ResultCode) or (ResultCode <> 0) then
      SuppressibleMsgBox(FmtMessage(CustomMessage('InstallFailed'), [ExpandConstant('{localappdata}\Windowseat\windowseat.log')]),
        mbError, MB_OK, IDOK);
  end;
end;
