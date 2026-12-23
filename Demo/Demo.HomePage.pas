unit Demo.HomePage;

{ Parts of the Home page of the demo, measured on the Home page of WinUI 3
  Gallery 3.0.4 (100 % scale, light and dark theme):

  - TDemoHomePicture: the hero picture. Two pictures (dark and light theme) are
    linked as RCDATA resources (WinUI3Demo.dproj, Images\HomeHero*.jpg). They are
    3200 x 680 px for 1600 x 340 dp, sharp up to 200 % scale. The last 40 dp fade
    out (the opacity mask of Gallery goes from 300 to 340 dp), so the page
    background or the Mica backdrop shows under them.
  - TDemoHomeCard: a TCWSFMXButton (focus, keyboard, click) painted as a tile of
    the hero or as a sample card. Text is the title and Icon the icon.
  - TDemoHomeTilePanel: the TCWSFMXAcrylicPanel under a tile, which shows the
    hero picture (HomeHeroPicture of the form) blurred.

  The structure of the page (hero, tile row, section headers) is designed in
  Demo.MainForm.fmx. The form creates the tiles and the cards. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Surfaces,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Button,
  CWSFMX.WinUI.TextBlock, CWSFMX.WinUI.AcrylicPanel;

const
  // HomePageHeader.xaml, Tile.xaml, ItemTemplates.xaml (ControlItemTemplate).
  HomeMargin = 36;
  HomeSpacing = 12;
  HomeHeroHeight = 400;
  HomeTileWidth = 232;
  HomeTileHeight = 172;
  HomeTileTop = 23;           // in the tile row, which starts at 182
  HomeCardWidth = 300;
  HomeCardHeight = 96;
  HomeSectionTop = 424;       // first section header
  HomeSectionSpacing = 36;    // between a card row and the next header
  HomeSectionCardsTop = 34;   // header 22 + spacing 12

type
  /// <summary>Hero picture of one theme.</summary>
  TDemoHomePicture = class
  private const
    PixelsPerDp = 2;
    PictureHeight = 340;  // dp
    FadeHeight = 40;      // dp
    { Part of the picture left of a narrower hero: the calm left side goes
      first, so the art stays in view. }
    CropAnchor = 0.7;
  private
    FPicture: TBitmap;
    FDark: Boolean;
    procedure FadeOut(const ASurface: TBitmapSurface);
    /// <summary>Picture pixels under ARect (dp) of a hero AHeroWidth wide.</summary>
    function SourceRect(const ARect: TRectF; const AHeroWidth: Single): TRectF;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Loads the picture of the theme when it is not there yet; AForce
    /// loads it again (the graphics device was lost).</summary>
    procedure Load(const ADark: Boolean; const AForce: Boolean = False);
    procedure Paint(const ACanvas: TCanvas; const AWidth, AOpacity: Single);
  end;

  /// <summary>Tile or sample card of the Home page. A tile is transparent: it
  /// lies on a TDemoHomeTilePanel.</summary>
  TDemoHomeCard = class(TCWSFMXButton)
  private const
    Radius = 8;
  private
    FDescription: TCWSFMXTextBlock;
    FTile: Boolean;
    FExternalLink: Boolean;
    procedure PaintTile(const AState: TCWSFMXButtonState);
    procedure PaintCard(const AState: TCWSFMXButtonState);
    procedure PaintIconPlate(const ARect: TRectF);
    procedure PaintFocus;
  protected
    procedure Paint; override;
  public
    constructor CreateCard(const AOwner: TComponent; const ADescription: string);
    constructor CreateTile(const AOwner: TComponent; const ADescription: string; const AExternalLink: Boolean);
  end;

  /// <summary>Background of a tile: the hero picture shows through blurred.</summary>
  TDemoHomeTilePanel = class(TCWSFMXAcrylicPanel)
  public
    constructor CreatePanel(const AOwner: TComponent; const APicture: TControl; const ATile: TDemoHomeCard);
  end;

/// <summary>Opens AUrl in the browser of the user.</summary>
procedure OpenWebPage(const AUrl: string);

implementation

uses
  {$IFDEF MSWINDOWS}
  Winapi.Windows, Winapi.ShellAPI,
  {$ENDIF}
  System.SysUtils, System.Math, CWSFMX.WinUI.Icon;

procedure OpenWebPage(const AUrl: string);
begin
  {$IFDEF MSWINDOWS}
  ShellExecute(0, 'open', PChar(AUrl), nil, nil, SW_SHOWNORMAL);
  {$ENDIF}
end;

{ TDemoHomePicture }

constructor TDemoHomePicture.Create;
begin
  inherited;
  FPicture := FMX.Graphics.TBitmap.Create;
end;

destructor TDemoHomePicture.Destroy;
begin
  FPicture.Free;
  inherited;
end;

procedure TDemoHomePicture.Load(const ADark: Boolean; const AForce: Boolean);
const
  Names: array[Boolean] of string = ('HomeHeroLight', 'HomeHeroDark');
var
  Stream: TResourceStream;
  Surface: TBitmapSurface;
begin
  if not AForce and (FDark = ADark) and not FPicture.IsEmpty then
    Exit;
  FDark := ADark;
  Surface := TBitmapSurface.Create;
  try
    Stream := TResourceStream.Create(HInstance, Names[ADark], RT_RCDATA);
    try
      if not TBitmapCodecManager.LoadFromStream(Stream, Surface) then
        Exit;
    finally
      Stream.Free;
    end;
    // The pixels are changed here, not in the bitmaps: those are on the GPU.
    FadeOut(Surface);
    FPicture.Assign(Surface);
  finally
    Surface.Free;
  end;
end;

procedure TDemoHomePicture.FadeOut(const ASurface: TBitmapSurface);
var
  X, Y, Rows, Alpha: Integer;
  P: PByte;
begin
  Rows := FadeHeight * PixelsPerDp;
  for Y := ASurface.Height - Rows to ASurface.Height - 1 do
  begin
    Alpha := Round((ASurface.Height - Y - 0.5) / Rows * 255);
    P := ASurface.Scanline[Y];
    // Premultiplied: the colors go down with the opacity.
    for X := 0 to ASurface.Width * 4 - 1 do
    begin
      P^ := P^ * Alpha div 255;
      Inc(P);
    end;
  end;
end;

function TDemoHomePicture.SourceRect(const ARect: TRectF; const AHeroWidth: Single): TRectF;
var
  Scale, Left, Top: Single;
begin
  // Picture pixels per dp: a hero wider than the picture enlarges it.
  Scale := Min(PixelsPerDp, FPicture.Width / AHeroWidth);
  Left := (FPicture.Width - AHeroWidth * Scale) * CropAnchor;
  Top := FPicture.Height - PictureHeight * Scale;
  Result := TRectF.Create(Left + ARect.Left * Scale, Top + ARect.Top * Scale, Left + ARect.Right * Scale,
    Top + ARect.Bottom * Scale);
end;

procedure TDemoHomePicture.Paint(const ACanvas: TCanvas; const AWidth, AOpacity: Single);
var
  R: TRectF;
begin
  if FPicture.IsEmpty or (AWidth <= 0) then
    Exit;
  R := TRectF.Create(0, 0, AWidth, PictureHeight);
  ACanvas.DrawBitmap(FPicture, SourceRect(R, AWidth), R, AOpacity);
end;

{ TDemoHomeCard }

constructor TDemoHomeCard.CreateCard(const AOwner: TComponent; const ADescription: string);
begin
  Create(AOwner);
  AutoSize := False;
  SetBounds(0, 0, HomeCardWidth, HomeCardHeight);
  FDescription := TCWSFMXTextBlock.Create(Self);
  FDescription.HitTest := False;
  FDescription.Style := tbsCaption;
  FDescription.Foreground := tfSecondary;
  FDescription.TextTrimming := ttWordEllipsis;
  FDescription.AutoSize := False;
  FDescription.SetBounds(65, 35, 226, 52);
  FDescription.Text := ADescription;
  FDescription.Parent := Self;
  FDescription.Anchors := [TAnchorKind.akLeft, TAnchorKind.akTop, TAnchorKind.akRight];
end;

constructor TDemoHomeCard.CreateTile(const AOwner: TComponent; const ADescription: string;
  const AExternalLink: Boolean);
begin
  CreateCard(AOwner, ADescription);
  FTile := True;
  FExternalLink := AExternalLink;
  SetBounds(0, 0, HomeTileWidth, HomeTileHeight);
  FDescription.SetBounds(24, 99, 184, 49);
end;

procedure TDemoHomeCard.Paint;
begin
  if FTile then
    PaintTile(VisualState)
  else
    PaintCard(VisualState);
  if IsFocused and FocusVisual then
    PaintFocus;
end;

procedure TDemoHomeCard.PaintTile(const AState: TCWSFMXButtonState);
const
  GlyphOpenInNewWindow = #$E8A7;
var
  Pal: TCWSFMXPalette;
  Stroke: TAlphaColor;
begin
  Pal := Palette;
  // HyperlinkButton: SubtleFill over the acrylic, the border over both.
  Stroke := Pal.ControlStrokeDefault;
  case AState of
    cbstPointerOver:
      begin
        FillRoundRect(Canvas, LocalRect, Radius, Pal.SubtleFillSecondary, AbsoluteOpacity);
        Stroke := Pal.ControlStrokeSecondary;
      end;
    cbstPressed: FillRoundRect(Canvas, LocalRect, Radius, Pal.SubtleFillTertiary, AbsoluteOpacity);
  end;
  DrawRoundRectBorder(Canvas, LocalRect, TCWSFMXCornerRadii.Uniform(Radius), TRectF.Create(1, 1, 1, 1),
    TAlphaColors.Null, Stroke, AbsoluteOpacity);

  PaintIconPlate(TRectF.Create(PointF(24, 24), 36, 36));
  DrawWinUIText(Canvas, TRectF.Create(PointF(24, 77), 184, 19), Text, WinUITextFontFamily, 14,
    TFontWeight.Semibold, Pal.TextFillPrimary, AbsoluteOpacity);
  if FExternalLink then
    DrawIconGlyph(Canvas, TRectF.Create(PointF(206, 146), 14, 14), GlyphOpenInNewWindow, '', 14,
      Pal.TextFillSecondary, AbsoluteOpacity);
end;

procedure TDemoHomeCard.PaintCard(const AState: TCWSFMXButtonState);
var
  Pal: TCWSFMXPalette;
  Radii: TCWSFMXCornerRadii;
  Border: TRectF;
  TitleColor: TAlphaColor;
begin
  Pal := Palette;
  Radii := TCWSFMXCornerRadii.Uniform(Radius);
  Border := TRectF.Create(1, 1, 1, 1);
  DrawRoundRectBorder(Canvas, LocalRect, Radii, Border, Pal.ControlFillDefault, Pal.CardStrokeDefault,
    AbsoluteOpacity);
  TitleColor := Pal.TextFillPrimary;
  // GridViewItem: its fill and border lie over the card, the title turns gray.
  case AState of
    cbstPointerOver:
      begin
        FillRoundRect(Canvas, LocalRect, Radius, Pal.SubtleFillSecondary, AbsoluteOpacity);
        DrawRoundRectBorder(Canvas, LocalRect, Radii, Border, TAlphaColors.Null, Pal.ControlStrokeOnAccentTertiary,
          AbsoluteOpacity);
        TitleColor := Pal.TextFillSecondary;
      end;
    cbstPressed:
      begin
        FillRoundRect(Canvas, LocalRect, Radius, Pal.SubtleFillTertiary, AbsoluteOpacity);
        TitleColor := Pal.TextFillSecondary;
      end;
  end;
  PaintIconPlate(TRectF.Create(PointF(17, 21), 32, 32));
  DrawWinUIText(Canvas, TRectF.Create(PointF(65, 16), 226, 19), Text, WinUITextFontFamily, 14,
    TFontWeight.Semibold, TitleColor, AbsoluteOpacity);
end;

procedure TDemoHomeCard.PaintIconPlate(const ARect: TRectF);
var
  Pal: TCWSFMXPalette;
begin
  // Gallery shows a colored picture here: the menu icon on the accent color.
  Pal := Palette;
  FillRoundRect(Canvas, ARect, 6, Pal.AccentFillDefault, AbsoluteOpacity);
  Icon.Paint(Canvas, ARect, Pal.TextOnAccentFillPrimary, AbsoluteOpacity, ARect.Width * 0.5625);
end;

procedure TDemoHomeCard.PaintFocus;

  procedure Ring(const AInflate, AThickness: Single; const AColor: TAlphaColor);
  var
    R: TRectF;
  begin
    R := LocalRect;
    R.Inflate(AInflate, AInflate);
    DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(Radius + AInflate),
      TRectF.Create(AThickness, AThickness, AThickness, AThickness), TAlphaColors.Null, AColor, AbsoluteOpacity);
  end;

begin
  // The focus visual of the button, around the larger corners.
  Ring(WinUIFocusVisualMargin, WinUIFocusPrimaryThickness, Palette.FocusStrokeOuter);
  Ring(WinUIFocusVisualMargin - WinUIFocusPrimaryThickness, WinUIFocusSecondaryThickness, Palette.FocusStrokeInner);
end;

{ TDemoHomeTilePanel }

constructor TDemoHomeTilePanel.CreatePanel(const AOwner: TComponent; const APicture: TControl;
  const ATile: TDemoHomeCard);
begin
  Create(AOwner);
  SetBounds(0, 0, ATile.Width, ATile.Height);
  // The circular corner and the border of the button on it.
  CornerSmoothing := 0;
  CornerRadius.SetAll(TDemoHomeCard.Radius);
  BorderThickness.SetAll(0);
  // The focus frame of the button lies outside of the tile.
  ClipChildren := False;
  BackdropSource := APicture;
  ATile.Align := TAlignLayout.Client;
  ATile.Parent := Self;
end;

end.
