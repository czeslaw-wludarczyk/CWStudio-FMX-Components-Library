unit Demo.FramePageSettings;

{ Page of the Frame demo (page 36): the page of the Settings item
  (TCWSFMXFrame.SettingsPageClass). NavigationCacheMode = ncmRequired. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics,
  CWSFMX.WinUI.Frame, CWSFMX.WinUI.TextBlock, CWSFMX.WinUI.ToggleSwitch;

type
  TFramePageSettings = class(TCWSFMXPage)
    TitleBlock: TCWSFMXTextBlock;
    SoundSwitch: TCWSFMXToggleSwitch;
    UpdatesSwitch: TCWSFMXToggleSwitch;
  end;

implementation

{$R *.fmx}

initialization
  RegisterClass(TFramePageSettings);

end.
