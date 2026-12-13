; MyTools 的 Windows 安装包脚本，由 `scripts/package-windows.ps1` 调用 ISCC 时传入的
; 定义：MyAppVersion、MyAppNumericVersion、MyArch、SourceExe、IconFile、OutputDir，
; 64 位构建另外传入 Is64Bit。

#ifndef MyAppVersion
  #error 需要 /DMyAppVersion=<版本号>
#endif
#ifndef MyAppNumericVersion
  #error 需要 /DMyAppNumericVersion=<四段数字版本>
#endif
#ifndef MyArch
  #error 需要 /DMyArch=x86|x64
#endif
#ifndef SourceExe
  #error 需要 /DSourceExe=<可执行文件>
#endif
#ifndef IconFile
  #error 需要 /DIconFile=<ico 文件>
#endif
#ifndef OutputDir
  #define OutputDir "dist"
#endif

[Setup]
; 固定的 AppId：升级时靠它认出同一个应用，不要改。
AppId={{6F2C1E4B-9A3D-4E7C-8B21-5C0D7A9E3F18}
AppName=MyTools
AppVersion={#MyAppVersion}
AppVerName=MyTools {#MyAppVersion}
AppPublisher=Tail Rangers
AppPublisherURL=https://github.com/Tail-Rangers/mytools
AppSupportURL=https://github.com/Tail-Rangers/mytools-release
VersionInfoVersion={#MyAppNumericVersion}
VersionInfoProductName=MyTools
VersionInfoDescription=MyTools 安装程序
VersionInfoCompany=Tail Rangers
DefaultDirName={autopf}\MyTools
DefaultGroupName=MyTools
DisableProgramGroupPage=yes
; 装到当前用户目录，不需要管理员权限，也不会弹 UAC。
PrivilegesRequired=lowest
; 64 位安装包不在 32 位系统上安装；32 位安装包两种系统都能装。
#ifdef Is64Bit
ArchitecturesAllowed=x64
#endif
OutputDir={#OutputDir}
OutputBaseFilename=MyTools-{#MyAppVersion}-windows-{#MyArch}-setup
SetupIconFile={#IconFile}
UninstallDisplayIcon={app}\MyTools.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
MinVersion=10.0

; 只有英文界面：Inno Setup 6 不自带简体中文的 .isl，需要时另行引入。

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceExe}"; DestDir: "{app}"; DestName: "MyTools.exe"; Flags: ignoreversion
Source: "{#IconFile}"; DestDir: "{app}"; DestName: "AppIcon.ico"; Flags: ignoreversion

[Icons]
Name: "{group}\MyTools"; Filename: "{app}\MyTools.exe"
Name: "{group}\卸载 MyTools"; Filename: "{uninstallexe}"
Name: "{autodesktop}\MyTools"; Filename: "{app}\MyTools.exe"; Tasks: desktopicon

[Run]
; 应用常驻托盘、启动后不弹窗口，所以默认不自动启动，交给用户在开始菜单里打开。
Filename: "{app}\MyTools.exe"; Description: "{cm:LaunchProgram,MyTools}"; Flags: nowait postinstall skipifsilent unchecked
