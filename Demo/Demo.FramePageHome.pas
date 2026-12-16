unit Demo.FramePageHome;

{ Page of the Frame demo (page 36). A form of its own: TCWSFMXFrame moves
  its controls into the frame. The banner reaches into the top-left corner,
  so the rounded clip of the NavigationView content is visible. The note
  keeps its text when you come back (NavigationCacheMode = ncmEnabled). }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,
  System.Rtti, FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Objects,
  CWSFMX.WinUI.Frame, CWSFMX.WinUI.TextBlock, CWSFMX.WinUI.TextBox, CWSFMX.WinUI.Button;

type
  TFramePageHome = class(TCWSFMXPage)
    Banner: TRectangle;
    BannerTitle: TCWSFMXTextBlock;
    BannerText: TCWSFMXTextBlock;
    NoteBox: TCWSFMXTextBox;
    DetailsButton: TCWSFMXButton;
    VisitsBlock: TCWSFMXTextBlock;
    procedure DetailsButtonClick(Sender: TObject);
    procedure CWSFMXPageNavigatedTo(Sender: TObject; const AParameter: TValue;
      AMode: TCWSFMXNavigationMode);
  private
    FVisits: Integer;
  end;

implementation

{$R *.fmx}

uses
  Demo.FramePageDetails;

procedure TFramePageHome.CWSFMXPageNavigatedTo(Sender: TObject; const AParameter: TValue;
  AMode: TCWSFMXNavigationMode);
begin
  Inc(FVisits);
  VisitsBlock.Text := Format('Shown %d time(s), same instance (the page is cached).', [FVisits]);
end;

procedure TFramePageHome.DetailsButtonClick(Sender: TObject);
begin
  // A navigation with a parameter, from a control of the page itself.
  Frame.Navigate(TFramePageDetails, TValue.From<Integer>(42));
end;

initialization
  RegisterClass(TFramePageHome);

end.
