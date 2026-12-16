program WinUI3Demo;

uses
  System.StartUpCopy,
  System.SysUtils,
  System.UITypes,
  FMX.Forms,
  CWSFMX.WinUI.Theme in '..\Source\CWSFMX.WinUI.Theme.pas',
  CWSFMX.WinUI.WindowChrome in '..\Source\CWSFMX.WinUI.WindowChrome.pas',
  CWSFMX.WinUI.MenuPopup.Win in '..\Source\CWSFMX.WinUI.MenuPopup.Win.pas',
  CWSFMX.WinUI.WindowChrome.Win in '..\Source\CWSFMX.WinUI.WindowChrome.Win.pas',
  CWSFMX.WinUI.SystemMenu in '..\Source\CWSFMX.WinUI.SystemMenu.pas',
  CWSFMX.WinUI.TitleBar in '..\Source\CWSFMX.WinUI.TitleBar.pas',
  CWSFMX.WinUI.Form in '..\Source\CWSFMX.WinUI.Form.pas',
  CWSFMX.WinUI.TrayIcon in '..\Source\CWSFMX.WinUI.TrayIcon.pas',
  Demo.MainForm in 'Demo.MainForm.pas' {MainForm},
  Demo.HomePage in 'Demo.HomePage.pas',
  Demo.SignInDialog in 'Demo.SignInDialog.pas' {SignInDialog},
  Demo.FramePageHome in 'Demo.FramePageHome.pas' {FramePageHome},
  Demo.FramePageDetails in 'Demo.FramePageDetails.pas' {FramePageDetails},
  Demo.FramePageSettings in 'Demo.FramePageSettings.pas' {FramePageSettings},
  Demo.Settings in 'Demo.Settings.pas';

{$R *.res}
{$R *.dres}

var
  SavedTheme: TCWSFMXTheme;
  SavedAccent: TAlphaColor;

begin
  ReportMemoryLeaksOnShutdown := True;
  Application.Initialize;
  // The saved accent color is set before the first form, so that its first paint has it.
  LoadDemoSettings(SavedTheme, SavedAccent);
  CWSFMXSetAppAccentColor(SavedAccent);
  // -tray: no task bar button while the form loads (see TMainForm.ApplyPopupMenuSwitches).
  if FindCmdLineSwitch('tray') then
    TCWSFMXTrayIcon.PrepareStartInTray;
  Application.CreateForm(TMainForm, MainFormInstance);
  Application.Run;
end.
