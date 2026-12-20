[Setup]
AppId=WheelWorks.Family
AppName=Wheel Works
AppVersion=0.35.0
AppPublisher=Wheel Works
DefaultDirName={localappdata}\Programs\Wheel Works
DefaultGroupName=Wheel Works
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\WheelWorks.ico
SetupIconFile=..\build\WheelWorks.ico
OutputDir=..\build
OutputBaseFilename=WheelWorks-Setup
Compression=lzma2/fast
SolidCompression=yes
WizardStyle=modern
DisableProgramGroupPage=yes
[Languages]
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"
[Tasks]
Name: "desktopicon"; Description: "Создать ярлык на рабочем столе"
[Files]
Source: "..\build\WheelWorks.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\build\WheelWorks.ico"; DestDir: "{app}"; Flags: ignoreversion
[Icons]
Name: "{autoprograms}\Wheel Works"; Filename: "{app}\WheelWorks.exe"; WorkingDir: "{app}"; IconFilename: "{app}\WheelWorks.ico"
Name: "{autodesktop}\Wheel Works"; Filename: "{app}\WheelWorks.exe"; WorkingDir: "{app}"; IconFilename: "{app}\WheelWorks.ico"; Tasks: desktopicon
[Run]
Filename: "{app}\WheelWorks.exe"; Description: "Запустить Wheel Works"; Flags: nowait postinstall skipifsilent
