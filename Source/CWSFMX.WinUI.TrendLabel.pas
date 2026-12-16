//////////////////////////////////////////////////////////////////////////
//
//   CWStudio FMX Components Library
//   Created by Czesław Włudarczyk 2026 CWStudio
//
//   LICENSE: MIT with attribution requirement
//   Free to use, modify and distribute in any project, commercial or
//   non-commercial, provided that the copyright notice and this license
//   text are preserved. See the LICENSE file for the full terms.
//
//   ATTRIBUTION REQUIRED:
//   Any application built using CWStudio components MUST include
//   visible information about the author of the components inside
//   the application (e.g. in the About box, credits screen, or
//   splash screen), for example:
//
//       "Uses CWStudio components by Czesław Włudarczyk"
//
//   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND.
//
//////////////////////////////////////////////////////////////////////////

unit CWSFMX.WinUI.TrendLabel;

{ TCWSFMXTrendLabel - a badge / pill label in the WinUI 3 style for FMX (no
  styles, no Skia); the FMX counterpart of TCWSLabelTrend of the CWStudio VCL
  library.

  - The background is a rounded rectangle: CornerRadius sets each corner
    (default 4, ControlCornerRadius of WinUI), Capsule := True makes the ends
    half circles whatever the height; BorderColor / BorderWidth add a border.
  - LeftIcon and RightIcon put an icon before and / or after the text. Each
    side has the icon model of the whole library: a Segoe Fluent Icons glyph,
    a glyph of another font, an SVG path (Icon), or a picture of Images
    (ImageIndex) when Icon is empty. Glyphs and paths take the side's Color,
    or the text color.
  - Severity picks WinUI colors: lsAccent (default; AccentFillDefault with
    TextOnAccentFillPrimary), lsNeutral (SystemFillNeutralBackground, text
    color, CardStrokeDefault border), lsInformational, lsSuccess, lsCaution
    and lsCritical (SystemFillXxxBackground with SystemFillXxx text, as the
    trend colors of a dashboard). FillColor, TextColor and BorderColor
    override them (Null = the Severity color).
  - AutoSize (default True) fits the control to the icons and the text plus
    PaddingHorz / PaddingVert; without it the content is centred.
  - Font: FontFamily (empty = Segoe UI Variable), FontSize (default 12, the
    WinUI Caption ramp), FontWeight; IconSize 0 (default) follows FontSize.

  USAGE

    Trend := TCWSFMXTrendLabel.Create(Self);
    Trend.Parent := Self;
    Trend.Text := '+12,5 %';
    Trend.Severity := lsSuccess;
    Trend.Capsule := True;
    Trend.LeftIcon.Icon.Glyph := #$E74A;     // Up arrow }

interface

uses
  System.Classes, System.Types, System.UITypes, System.ImageList,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.ImgList,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Icon;

const
  WinUITrendLabelFontSize = WinUITypeCaptionSize;
  WinUITrendLabelCornerRadius = 4;      // ControlCornerRadius
  WinUITrendLabelPaddingHorz = 8;
  WinUITrendLabelPaddingVert = 2;
  WinUITrendLabelIconSpacing = 4;

type
  /// <summary>WinUI colors of the label.</summary>
  TCWSFMXTrendSeverity = (lsAccent, lsNeutral, lsInformational, lsSuccess, lsCaution, lsCritical);

  TCWSFMXTrendLabel = class;

  /// <summary>One icon of the label (LeftIcon or RightIcon).</summary>
  TCWSFMXTrendLabelIcon = class(TPersistent)
  private
    FLabel: TCWSFMXTrendLabel;
    FIcon: TCWSFMXIcon;
    FImageIndex: TImageIndex;
    FColor: TAlphaColor;
    FImageLink: TImageLink;
    { Copy of the Images picture: TCustomImageList.Bitmap ends the scene of
      the canvas, so it is taken between two paints. }
    FBitmap: TBitmap;
    FBitmapSize: TSizeF;
    FBitmapValid: Boolean;
    FBitmapGeneration: Integer;
    FBitmapQueued: Boolean;
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetImageIndex(const Value: TImageIndex);
    procedure SetColor(const Value: TAlphaColor);
    procedure IconChanged(Sender: TObject);
    procedure ImagesChanged(Sender: TObject);
  protected
    function GetOwner: TPersistent; override;
    procedure Changed;
    procedure ImagesAssigned;
  public
    constructor Create(const ALabel: TCWSFMXTrendLabel);
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// <summary>A picture of the owner's Images is chosen.</summary>
    function HasPicture: Boolean;
    /// <summary>The icon or a picture is set: the side takes room.</summary>
    function IsShown: Boolean;
  published
    /// <summary>Glyph or SVG path; wins over ImageIndex.</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Picture of the label's Images, shown when Icon is empty.</summary>
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex default -1;
    /// <summary>Color of the glyph / path; Null (default) is the text color.</summary>
    property Color: TAlphaColor read FColor write SetColor default TAlphaColors.Null;
  end;

  /// <summary>Badge label with icons on a rounded background.</summary>
  TCWSFMXTrendLabel = class(TControl, ICWSFMXPaletteClient)
  private
    FText: string;
    FSeverity: TCWSFMXTrendSeverity;
    FFillColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FBorderWidth: Single;
    FCornerRadius: TCWSFMXCornerRadius;
    FCapsule: Boolean;
    FPaddingHorz: Single;
    FPaddingVert: Single;
    FIconSpacing: Single;
    FIconSize: Single;
    FFontFamily: string;
    FFontSize: Single;
    FFontWeight: TFontWeight;
    FAutoSize: Boolean;
    FLeftIcon: TCWSFMXTrendLabelIcon;
    FRightIcon: TCWSFMXTrendLabelIcon;
    FImages: TCustomImageList;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FAlive: IInterface;
    FAdjusting: Boolean;
    procedure SetText(const Value: string);
    procedure SetSeverity(const Value: TCWSFMXTrendSeverity);
    procedure SetFillColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetBorderWidth(const Value: Single);
    procedure SetCornerRadius(const Value: TCWSFMXCornerRadius);
    procedure SetCapsule(const Value: Boolean);
    procedure SetPaddingHorz(const Value: Single);
    procedure SetPaddingVert(const Value: Single);
    procedure SetIconSpacing(const Value: Single);
    procedure SetIconSize(const Value: Single);
    procedure SetFontFamily(const Value: string);
    procedure SetFontSize(const Value: Single);
    procedure SetFontWeight(const Value: TFontWeight);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetLeftIcon(const Value: TCWSFMXTrendLabelIcon);
    procedure SetRightIcon(const Value: TCWSFMXTrendLabelIcon);
    procedure SetImages(const Value: TCustomImageList);
    procedure CornerRadiusChanged(Sender: TObject);
    function IsBorderWidthStored: Boolean;
    function IsPaddingHorzStored: Boolean;
    function IsPaddingVertStored: Boolean;
    function IsIconSpacingStored: Boolean;
    function IsIconSizeStored: Boolean;
    function IsFontSizeStored: Boolean;
    function GetPalette: TCWSFMXPalette;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>Re-measures (AutoSize) and repaints after a content change.</summary>
    procedure ContentChanged;
    procedure AdjustSize;
    function TextFamily: string;
    function TextWidth: Single;
    function EffectiveIconSize: Single;
    /// <summary>Width the side takes (0 when it shows nothing).</summary>
    function IconWidth(const ASide: TCWSFMXTrendLabelIcon): Single;
    /// <summary>Size the content needs, paddings included.</summary>
    function ContentSize: TSizeF;
    /// <summary>Colors of the background, the text and the border now.</summary>
    procedure GetColors(out AFill, AText, ABorder: TAlphaColor);
    function SideBitmap(const ASide: TCWSFMXTrendLabelIcon; const ASize: TSizeF): TBitmap;
    procedure PaintSide(const ASide: TCWSFMXTrendLabelIcon; const ARect: TRectF;
      const ATextColor: TAlphaColor);
    procedure Paint; override;
    procedure Loaded; override;
    procedure Resize; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure EnabledChanged; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Palette: TCWSFMXPalette read GetPalette;
  published
    /// <summary>Text between the icons.</summary>
    property Text: string read FText write SetText;
    /// <summary>WinUI colors (default lsAccent); FillColor / TextColor /
    /// BorderColor override them.</summary>
    property Severity: TCWSFMXTrendSeverity read FSeverity write SetSeverity default lsAccent;
    /// <summary>Background; Null (default) is the Severity color.</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor default TAlphaColors.Null;
    /// <summary>Text (and default icon) color; Null (default) is the Severity color.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor default TAlphaColors.Null;
    /// <summary>Border; Null (default) is the Severity border (only lsNeutral has one).</summary>
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default TAlphaColors.Null;
    /// <summary>Border width in pixels (default 1); drawn only with a border color.</summary>
    property BorderWidth: Single read FBorderWidth write SetBorderWidth stored IsBorderWidthStored nodefault;
    /// <summary>Radius of each corner (default 4).</summary>
    property CornerRadius: TCWSFMXCornerRadius read FCornerRadius write SetCornerRadius;
    /// <summary>Half circle ends whatever the height; CornerRadius is ignored.</summary>
    property Capsule: Boolean read FCapsule write SetCapsule default False;
    /// <summary>Space left and right of the content (default 8).</summary>
    property PaddingHorz: Single read FPaddingHorz write SetPaddingHorz stored IsPaddingHorzStored nodefault;
    /// <summary>Space above and below the content (default 2).</summary>
    property PaddingVert: Single read FPaddingVert write SetPaddingVert stored IsPaddingVertStored nodefault;
    /// <summary>Gap between an icon and the text (default 4).</summary>
    property IconSpacing: Single read FIconSpacing write SetIconSpacing stored IsIconSpacingStored nodefault;
    /// <summary>Icon box and glyph size; 0 (default) follows FontSize.</summary>
    property IconSize: Single read FIconSize write SetIconSize stored IsIconSizeStored;
    /// <summary>Text font; empty (default) is Segoe UI Variable.</summary>
    property FontFamily: string read FFontFamily write SetFontFamily;
    /// <summary>Text size (default 12, the WinUI Caption ramp).</summary>
    property FontSize: Single read FFontSize write SetFontSize stored IsFontSizeStored nodefault;
    property FontWeight: TFontWeight read FFontWeight write SetFontWeight default TFontWeight.Regular;
    /// <summary>Fits the size to the content (default True).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>Icon before the text.</summary>
    property LeftIcon: TCWSFMXTrendLabelIcon read FLeftIcon write SetLeftIcon;
    /// <summary>Icon after the text.</summary>
    property RightIcon: TCWSFMXTrendLabelIcon read FRightIcon write SetRightIcon;
    /// <summary>Pictures for LeftIcon.ImageIndex / RightIcon.ImageIndex.</summary>
    property Images: TCustomImageList read FImages write SetImages;
    property Align;
    property Anchors;
    property Cursor;
    property Enabled;
    property Height;
    property Hint;
    property HitTest;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property PopupMenu;
    property Position;
    property RotationAngle;
    property RotationCenter;
    property Scale;
    property ShowHint;
    property Size;
    property Visible;
    property Width;
    property OnClick;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnPainting;
    property OnPaint;
    property OnResize;
    property OnResized;
  end;

implementation

uses
  System.SysUtils, System.Math;

type
  /// <summary>Tells a queued picture fetch whether its label still exists.</summary>
  TTrendAliveFlag = class(TInterfacedObject)
  public
    Alive: Boolean;
  end;

function IsNull(const AColor: TAlphaColor): Boolean; inline;
begin
  Result := AColor = TAlphaColors.Null;
end;

{ TCWSFMXTrendLabelIcon }

constructor TCWSFMXTrendLabelIcon.Create(const ALabel: TCWSFMXTrendLabel);
begin
  inherited Create;
  FLabel := ALabel;
  // The side owns the icon: the icon picker finds ImageIndex here and Images
  // on the label (GetOwner).
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  FImageIndex := -1;
  FColor := TAlphaColors.Null;
  FImageLink := TImageLink.Create;
  FImageLink.OnChange := ImagesChanged;
end;

destructor TCWSFMXTrendLabelIcon.Destroy;
begin
  FImageLink.Free;
  FBitmap.Free;
  FIcon.Free;
  inherited;
end;

function TCWSFMXTrendLabelIcon.GetOwner: TPersistent;
begin
  Result := FLabel;
end;

procedure TCWSFMXTrendLabelIcon.Assign(Source: TPersistent);
begin
  if Source is TCWSFMXTrendLabelIcon then
  begin
    FIcon.Assign(TCWSFMXTrendLabelIcon(Source).FIcon);
    FColor := TCWSFMXTrendLabelIcon(Source).FColor;
    ImageIndex := TCWSFMXTrendLabelIcon(Source).FImageIndex;
    Changed;
  end
  else
    inherited;
end;

procedure TCWSFMXTrendLabelIcon.Changed;
begin
  FBitmapValid := False;
  if FLabel <> nil then
    FLabel.ContentChanged;
end;

procedure TCWSFMXTrendLabelIcon.ImagesAssigned;
begin
  // The link makes the list tell the side when its pictures change.
  FImageLink.Images := FLabel.Images;
  FImageLink.ImageIndex := FImageIndex;
  FBitmapValid := False;
end;

procedure TCWSFMXTrendLabelIcon.IconChanged(Sender: TObject);
begin
  Changed;
end;

procedure TCWSFMXTrendLabelIcon.ImagesChanged(Sender: TObject);
begin
  Changed;
end;

procedure TCWSFMXTrendLabelIcon.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXTrendLabelIcon.SetImageIndex(const Value: TImageIndex);
begin
  if FImageIndex <> Value then
  begin
    FImageIndex := Value;
    // The list only notifies links whose index changed.
    FImageLink.ImageIndex := Value;
    Changed;
  end;
end;

procedure TCWSFMXTrendLabelIcon.SetColor(const Value: TAlphaColor);
begin
  if FColor <> Value then
  begin
    FColor := Value;
    if FLabel <> nil then
      FLabel.Repaint;
  end;
end;

function TCWSFMXTrendLabelIcon.HasPicture: Boolean;
begin
  Result := (FLabel <> nil) and (FLabel.Images <> nil) and (FImageIndex >= 0) and
    (FImageIndex < FLabel.Images.Count);
end;

function TCWSFMXTrendLabelIcon.IsShown: Boolean;
begin
  Result := not FIcon.IsEmpty or HasPicture;
end;

{ TCWSFMXTrendLabel }

constructor TCWSFMXTrendLabel.Create(AOwner: TComponent);
var
  Flag: TTrendAliveFlag;
begin
  inherited;
  Flag := TTrendAliveFlag.Create;
  Flag.Alive := True;
  FAlive := Flag;
  FText := 'Label';
  FSeverity := lsAccent;
  FFillColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  FBorderColor := TAlphaColors.Null;
  FBorderWidth := 1;
  FCornerRadius := TCWSFMXCornerRadius.Create;
  FCornerRadius.SetDefault(WinUITrendLabelCornerRadius);
  FCornerRadius.OnChange := CornerRadiusChanged;
  FPaddingHorz := WinUITrendLabelPaddingHorz;
  FPaddingVert := WinUITrendLabelPaddingVert;
  FIconSpacing := WinUITrendLabelIconSpacing;
  FFontSize := WinUITrendLabelFontSize;
  FFontWeight := TFontWeight.Regular;
  FAutoSize := True;
  FLeftIcon := TCWSFMXTrendLabelIcon.Create(Self);
  FRightIcon := TCWSFMXTrendLabelIcon.Create(Self);
  CanFocus := False;
  TabStop := False;
  DisabledOpacity := 1;
  SetSize(48, 20);
  AdjustSize;
end;

destructor TCWSFMXTrendLabel.Destroy;
begin
  (FAlive as TTrendAliveFlag).Alive := False;
  FLeftIcon.Free;
  FRightIcon.Free;
  FCornerRadius.Free;
  inherited;
end;

procedure TCWSFMXTrendLabel.Loaded;
begin
  inherited;
  FLeftIcon.ImagesAssigned;
  FRightIcon.ImagesAssigned;
  AdjustSize;
end;

procedure TCWSFMXTrendLabel.Resize;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXTrendLabel.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FImages) then
  begin
    FImages := nil;
    FLeftIcon.ImagesAssigned;
    FRightIcon.ImagesAssigned;
    ContentChanged;
  end;
end;

{ Palette }

function TCWSFMXTrendLabel.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXTrendLabel.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXTrendLabel.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXTrendLabel.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXTrendLabel.EnabledChanged;
begin
  inherited;
  Repaint;
end;

{ Measuring }

function TCWSFMXTrendLabel.TextFamily: string;
begin
  if FFontFamily <> '' then
    Result := FFontFamily
  else
    Result := WinUIFontFamilyForSize(FFontSize);
end;

function TCWSFMXTrendLabel.TextWidth: Single;
begin
  if FText = '' then
    Result := 0
  else
    Result := Ceil(MeasureWinUIText(FText, TextFamily, FFontSize, FFontWeight));
end;

function TCWSFMXTrendLabel.EffectiveIconSize: Single;
begin
  if FIconSize > 0 then
    Result := FIconSize
  else
    Result := FFontSize;
end;

function TCWSFMXTrendLabel.IconWidth(const ASide: TCWSFMXTrendLabelIcon): Single;
begin
  if ASide.IsShown then
    Result := EffectiveIconSize
  else
    Result := 0;
end;

function TCWSFMXTrendLabel.ContentSize: TSizeF;
var
  W, LW, TW, RW, LineH: Single;
  Count: Integer;
begin
  LW := IconWidth(FLeftIcon);
  TW := TextWidth;
  RW := IconWidth(FRightIcon);
  Count := 0;
  W := 0;
  if LW > 0 then begin W := W + LW; Inc(Count); end;
  if TW > 0 then begin W := W + TW; Inc(Count); end;
  if RW > 0 then begin W := W + RW; Inc(Count); end;
  if Count > 1 then
    W := W + FIconSpacing * (Count - 1);
  // The WinUI ramp: 12 px text on a 16 px line (4/3 of the size).
  LineH := Ceil(FFontSize * 4 / 3);
  Result.Width := Ceil(W + 2 * FPaddingHorz);
  Result.Height := Ceil(Max(LineH, EffectiveIconSize) + 2 * FPaddingVert);
end;

procedure TCWSFMXTrendLabel.AdjustSize;
var
  S: TSizeF;
begin
  if not FAutoSize or FAdjusting or (csLoading in ComponentState) then
    Exit;
  S := ContentSize;
  FAdjusting := True;
  try
    case Align of
      TAlignLayout.None, TAlignLayout.Center:
        SetSize(S.Width, S.Height);
      TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop, TAlignLayout.MostBottom,
      TAlignLayout.Horizontal, TAlignLayout.HorzCenter:
        Height := S.Height;
      TAlignLayout.Left, TAlignLayout.Right, TAlignLayout.MostLeft, TAlignLayout.MostRight,
      TAlignLayout.Vertical, TAlignLayout.VertCenter:
        Width := S.Width;
    end;
  finally
    FAdjusting := False;
  end;
end;

procedure TCWSFMXTrendLabel.ContentChanged;
begin
  if csLoading in ComponentState then
    Exit;
  AdjustSize;
  Repaint;
end;

{ Painting }

procedure TCWSFMXTrendLabel.GetColors(out AFill, AText, ABorder: TAlphaColor);
var
  Pal: TCWSFMXPalette;
begin
  Pal := Palette;
  ABorder := TAlphaColors.Null;
  case FSeverity of
    lsNeutral:
      begin
        AFill := Pal.SystemFillNeutralBackground;
        AText := Pal.TextFillPrimary;
        ABorder := Pal.CardStrokeDefault;
      end;
    lsInformational:
      begin
        AFill := Pal.SystemFillAttentionBackground;
        AText := Pal.SystemFillAttention;
      end;
    lsSuccess:
      begin
        AFill := Pal.SystemFillSuccessBackground;
        AText := Pal.SystemFillSuccess;
      end;
    lsCaution:
      begin
        AFill := Pal.SystemFillCautionBackground;
        AText := Pal.SystemFillCaution;
      end;
    lsCritical:
      begin
        AFill := Pal.SystemFillCriticalBackground;
        AText := Pal.SystemFillCritical;
      end;
  else
    AFill := Pal.AccentFillDefault;
    AText := Pal.TextOnAccentFillPrimary;
  end;
  if not IsNull(FFillColor) then
    AFill := FFillColor;
  if not IsNull(FTextColor) then
    AText := FTextColor;
  if not IsNull(FBorderColor) then
    ABorder := FBorderColor;
  if not AbsoluteEnabled then
  begin
    // Disabled: the WinUI disabled tokens, whatever the colors are.
    if FSeverity = lsAccent then
    begin
      AFill := Pal.AccentFillDisabled;
      AText := Pal.TextOnAccentFillDisabled;
    end
    else
    begin
      AFill := Pal.ControlFillDisabled;
      AText := Pal.TextFillDisabled;
    end;
    if not IsNull(ABorder) then
      ABorder := Pal.ControlStrokeDefault;
  end;
end;

function TCWSFMXTrendLabel.SideBitmap(const ASide: TCWSFMXTrendLabelIcon; const ASize: TSizeF): TBitmap;
var
  Alive: IInterface;
begin
  if ASide.FBitmapValid and (ASide.FBitmap <> nil) and (ASide.FBitmapGeneration = CWSFMXBitmapGeneration) and
    SameValue(ASide.FBitmapSize.Width, ASize.Width, 0.01) and
    SameValue(ASide.FBitmapSize.Height, ASize.Height, 0.01) then
    Exit(ASide.FBitmap);
  Result := nil;
  // TCustomImageList.Bitmap needs a scene of its own: fetch it after this
  // paint and draw the label again.
  if ASide.FBitmapQueued then
    Exit;
  ASide.FBitmapQueued := True;
  Alive := FAlive;
  TThread.ForceQueue(nil,
    procedure
    var
      Src: TBitmap;
    begin
      if not (Alive as TTrendAliveFlag).Alive then
        Exit;
      ASide.FBitmapQueued := False;
      if not ASide.HasPicture then
        Exit;
      Src := FImages.Bitmap(ASize, ASide.FImageIndex);
      if (Src = nil) or Src.IsEmpty then
        Exit;
      if ASide.FBitmap = nil then
        ASide.FBitmap := TBitmap.Create;
      ASide.FBitmap.Assign(Src);
      ASide.FBitmapSize := ASize;
      ASide.FBitmapValid := True;
      ASide.FBitmapGeneration := CWSFMXBitmapGeneration;
      Repaint;
    end);
end;

procedure TCWSFMXTrendLabel.PaintSide(const ASide: TCWSFMXTrendLabelIcon; const ARect: TRectF;
  const ATextColor: TAlphaColor);
var
  Color: TAlphaColor;
  Bmp: TBitmap;
  Src, Dst: TRectF;
  Scale: Single;
begin
  if not ASide.Icon.IsEmpty then
  begin
    if IsNull(ASide.Color) or not AbsoluteEnabled then
      Color := ATextColor
    else
      Color := ASide.Color;
    // Accent layer: one color with an icon color of its own and when disabled.
    ASide.Icon.PaintTwoTone(Canvas, ARect, Color, IconAccentColor(Palette, Color,
      not IsNull(ASide.Color) or not AbsoluteEnabled), AbsoluteOpacity, EffectiveIconSize);
    Exit;
  end;
  if not ASide.HasPicture then
    Exit;
  Bmp := SideBitmap(ASide, ARect.Size);
  if (Bmp = nil) or Bmp.IsEmpty then
    Exit;
  Src := TRectF.Create(0, 0, Bmp.Width, Bmp.Height);
  Scale := Min(ARect.Width / Bmp.Width, ARect.Height / Bmp.Height);
  Dst := TRectF.Create(0, 0, Bmp.Width * Scale, Bmp.Height * Scale);
  Dst.Offset(ARect.Left + Round((ARect.Width - Dst.Width) / 2),
    ARect.Top + Round((ARect.Height - Dst.Height) / 2));
  Canvas.DrawBitmap(Bmp, Src, ASide.Icon.OffsetRect(Dst), AbsoluteOpacity, False);
end;

procedure TCWSFMXTrendLabel.Paint;
var
  Fill, TextCol, Border: TAlphaColor;
  R, IconRect: TRectF;
  Radii: TCWSFMXCornerRadii;
  B, LW, TW, RW, W, X, IconTop, IS_: Single;
  First: Boolean;
begin
  R := LocalRect;
  if (R.Width <= 0) or (R.Height <= 0) then
    Exit;
  GetColors(Fill, TextCol, Border);

  if FCapsule then
    Radii := TCWSFMXCornerRadii.Uniform(R.Height / 2)
  else
    Radii := TCWSFMXCornerRadii.Create(FCornerRadius);
  Radii := Radii.Fit(R.Size);
  if IsNull(Border) or (TAlphaColorRec(Border).A = 0) then
    B := 0
  else
    B := FBorderWidth;
  DrawRoundRectBorder(Canvas, R, Radii, TRectF.Create(B, B, B, B), Fill, Border, AbsoluteOpacity);

  // Content: left icon, text, right icon, centred as one block.
  LW := IconWidth(FLeftIcon);
  TW := TextWidth;
  RW := IconWidth(FRightIcon);
  W := LW + TW + RW;
  if (LW > 0) and ((TW > 0) or (RW > 0)) then
    W := W + FIconSpacing;
  if (TW > 0) and (RW > 0) then
    W := W + FIconSpacing;
  X := Round((R.Width - W) / 2);
  IS_ := EffectiveIconSize;
  IconTop := Round((R.Height - IS_) / 2);
  First := True;

  if LW > 0 then
  begin
    IconRect := TRectF.Create(X, IconTop, X + IS_, IconTop + IS_);
    PaintSide(FLeftIcon, IconRect, TextCol);
    X := X + LW;
    First := False;
  end;
  if TW > 0 then
  begin
    if not First then
      X := X + FIconSpacing;
    // A little wider than measured: never an ellipsis from rounding.
    DrawWinUIText(Canvas, TRectF.Create(X, 0, X + TW + 2, R.Height), FText, TextFamily, FFontSize,
      FFontWeight, TextCol, AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
    X := X + TW;
    First := False;
  end;
  if RW > 0 then
  begin
    if not First then
      X := X + FIconSpacing;
    IconRect := TRectF.Create(X, IconTop, X + IS_, IconTop + IS_);
    PaintSide(FRightIcon, IconRect, TextCol);
  end;
end;

{ Properties }

function TCWSFMXTrendLabel.IsBorderWidthStored: Boolean;
begin
  Result := FBorderWidth <> 1;
end;

function TCWSFMXTrendLabel.IsPaddingHorzStored: Boolean;
begin
  Result := FPaddingHorz <> WinUITrendLabelPaddingHorz;
end;

function TCWSFMXTrendLabel.IsPaddingVertStored: Boolean;
begin
  Result := FPaddingVert <> WinUITrendLabelPaddingVert;
end;

function TCWSFMXTrendLabel.IsIconSpacingStored: Boolean;
begin
  Result := FIconSpacing <> WinUITrendLabelIconSpacing;
end;

function TCWSFMXTrendLabel.IsIconSizeStored: Boolean;
begin
  Result := FIconSize <> 0;
end;

function TCWSFMXTrendLabel.IsFontSizeStored: Boolean;
begin
  Result := FFontSize <> WinUITrendLabelFontSize;
end;

procedure TCWSFMXTrendLabel.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetSeverity(const Value: TCWSFMXTrendSeverity);
begin
  if FSeverity <> Value then
  begin
    FSeverity := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTrendLabel.SetFillColor(const Value: TAlphaColor);
begin
  if FFillColor <> Value then
  begin
    FFillColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTrendLabel.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTrendLabel.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTrendLabel.SetBorderWidth(const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if FBorderWidth <> V then
  begin
    FBorderWidth := V;
    Repaint;
  end;
end;

procedure TCWSFMXTrendLabel.SetCornerRadius(const Value: TCWSFMXCornerRadius);
begin
  FCornerRadius.Assign(Value);
end;

procedure TCWSFMXTrendLabel.CornerRadiusChanged(Sender: TObject);
begin
  Repaint;
end;

procedure TCWSFMXTrendLabel.SetCapsule(const Value: Boolean);
begin
  if FCapsule <> Value then
  begin
    FCapsule := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTrendLabel.SetPaddingHorz(const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if FPaddingHorz <> V then
  begin
    FPaddingHorz := V;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetPaddingVert(const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if FPaddingVert <> V then
  begin
    FPaddingVert := V;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetIconSpacing(const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if FIconSpacing <> V then
  begin
    FIconSpacing := V;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetIconSize(const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if FIconSize <> V then
  begin
    FIconSize := V;
    FLeftIcon.FBitmapValid := False;
    FRightIcon.FBitmapValid := False;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetFontFamily(const Value: string);
begin
  if FFontFamily <> Value then
  begin
    FFontFamily := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetFontSize(const Value: Single);
var
  V: Single;
begin
  V := Max(1, Value);
  if FFontSize <> V then
  begin
    FFontSize := V;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetFontWeight(const Value: TFontWeight);
begin
  if FFontWeight <> Value then
  begin
    FFontWeight := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTrendLabel.SetLeftIcon(const Value: TCWSFMXTrendLabelIcon);
begin
  FLeftIcon.Assign(Value);
end;

procedure TCWSFMXTrendLabel.SetRightIcon(const Value: TCWSFMXTrendLabelIcon);
begin
  FRightIcon.Assign(Value);
end;

procedure TCWSFMXTrendLabel.SetImages(const Value: TCustomImageList);
begin
  if FImages <> Value then
  begin
    if FImages <> nil then
      FImages.RemoveFreeNotification(Self);
    FImages := Value;
    if FImages <> nil then
      FImages.FreeNotification(Self);
    FLeftIcon.ImagesAssigned;
    FRightIcon.ImagesAssigned;
    ContentChanged;
  end;
end;

end.
