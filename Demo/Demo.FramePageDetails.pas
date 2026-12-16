unit Demo.FramePageDetails;

{ Page of the Frame demo (page 36). NavigationCacheMode = ncmDisabled: every
  navigation creates a new instance and the frame frees it after leaving.
  The parameter of Navigate arrives in OnNavigatedTo. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  System.Rtti, FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics,
  CWSFMX.WinUI.Frame, CWSFMX.WinUI.TextBlock, CWSFMX.WinUI.Button;

type
  TFramePageDetails = class(TCWSFMXPage)
    TitleBlock: TCWSFMXTextBlock;
    ParameterBlock: TCWSFMXTextBlock;
    BackButton: TCWSFMXButton;
    procedure CWSFMXPageNavigatedTo(Sender: TObject; const AParameter: TValue;
      AMode: TCWSFMXNavigationMode);
    procedure BackButtonClick(Sender: TObject);
  end;

var
  /// <summary>Instances created so far (the page is not cached).</summary>
  FramePageDetailsCreated: Integer;

implementation

{$R *.fmx}

const
  ModeNames: array[TCWSFMXNavigationMode] of string = ('New', 'Back', 'Forward', 'Refresh');

procedure TFramePageDetails.CWSFMXPageNavigatedTo(Sender: TObject; const AParameter: TValue;
  AMode: TCWSFMXNavigationMode);
var
  Param: string;
begin
  if AParameter.IsEmpty then
    Param := '(none)'
  else
    Param := AParameter.ToString;
  if AMode = nmNew then
    Inc(FramePageDetailsCreated);
  ParameterBlock.Text := Format('Parameter: %s. Mode: %s. Instances created so far: %d.',
    [Param, ModeNames[AMode], FramePageDetailsCreated]);
  BackButton.Enabled := Frame.CanGoBack;
end;

procedure TFramePageDetails.BackButtonClick(Sender: TObject);
begin
  // Frees this page (ncmDisabled) after the click: the frame defers it.
  Frame.GoBack;
end;

initialization
  RegisterClass(TFramePageDetails);

end.
