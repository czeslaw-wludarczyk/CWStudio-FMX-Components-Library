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

unit CWSFMX.WinUI.PersonPicture;

{ WinUI 3 PersonPicture (controls/dev/PersonPicture: PersonPicture.xaml,
  PersonPicture.cpp, PersonPicture_themeresources.xaml, InitialsGenerator.cpp),
  the FMX counterpart of the VCL TCWSAvatar.

  What the picture shows, in the order of WinUI:
  - IsGroup: the People glyph (E716);
  - ProfilePicture: the photo, scaled to fill the shape and center cropped
    (ImageBrush Stretch UniformToFill);
  - Initials, or the initials of DisplayName (InitialsGenerator: the first
    letter of the first and of the last word, a trailing group in brackets
    dropped, no initials for names in other scripts);
  - otherwise the Contact glyph (E77B).
  Template: an ellipse in PersonPictureEllipseFillThemeBrush
  (ControlAltFillColorQuarternary) with a 1 px PersonPictureEllipseFillStrokeBrush
  (CardStrokeColorDefault) edge; the initials in TextFillColorPrimary,
  SemiBold, 42 % of the size, centered on their ink (TextLineBounds Tight).
  The default size is 96 x 96. WinUI keeps the control square; here the
  picture is the square of the shorter side, centered.

  Badge (BadgeGrid, top right, margin 0,-4,-4,0, so it sticks out 4 px): a
  circle half the size of the picture in AccentFillColorDefault with the text
  in TextOnAccentFillColorPrimary at 60 % of the circle. BadgeImage wins over
  BadgeNumber (1..99, above that "99+"), which wins over BadgeGlyph.

  Extensions (as the VCL TCWSAvatar): Shape (ppsCircle, ppsRoundedRect with
  CornerRadius, ppsSquare); FillColor, BorderColor and ForegroundColor
  replace the theme colors. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme;

const
  // PersonPicture.xaml / PersonPicture.cpp
  WinUIPersonPictureSize = 96;              // DefaultPersonPictureStyle Width / Height
  WinUIPersonPictureInitialsScale = 0.42;   // OnSizeChanged: 42 % of the container
  WinUIPersonPictureBadgeScale = 0.5;       // badging plate 50 % of the control
  WinUIPersonPictureBadgeTextScale = 0.6;   // badge font 60 % of the plate
  WinUIPersonPictureBadgeOffset = 4;        // PersonPictureBadgeGridMargin 0,-4,-4,0
  WinUIPersonPictureStrokeThickness = 1;    // PersonPictureEllipseStrokeThickness
  WinUIPersonPictureContactGlyph = #$E77B;  // NoPhotoOrInitials: Contact
  WinUIPersonPictureGroupGlyph = #$E716;    // Group: People
  WinUIPersonPictureBadgeMax = 99;          // UpdateBadgeNumber: above it "99+"

type
  /// <summary>Outline of the picture: the WinUI circle, or the shapes of the
  /// VCL TCWSAvatar.</summary>
  TCWSFMXPersonPictureShape = (ppsCircle, ppsRoundedRect, ppsSquare);

  /// <summary>What the picture shows (CommonStates of the template).</summary>
  TCWSFMXPersonPictureKind = (ppkPhoto, ppkInitials, ppkContactGlyph, ppkGroup);

  /// <summary>WinUI 3 PersonPicture: a photo, initials or a person glyph in
  /// a circle, with an optional badge.</summary>
  TCWSFMXPersonPicture = class(TControl, ICWSFMXPaletteClient)
  private
    FDisplayName: string;
    FInitials: string;
    FIsGroup: Boolean;
    FProfilePicture: TBitmap;
    FPhotoCache: TBitmap;
    FBadgeNumber: Integer;
    FBadgeGlyph: string;
    FBadgeGlyphOffsetX: Single;
    FBadgeGlyphOffsetY: Single;
    FBadgeImage: TBitmap;
    FBadgeCache: TBitmap;
    FShape: TCWSFMXPersonPictureShape;
    FCornerRadius: Single;
    FFillColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FForegroundColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    procedure SetDisplayName(const AValue: string);
    procedure SetInitials(const AValue: string);
    procedure SetIsGroup(const AValue: Boolean);
    procedure SetProfilePicture(const AValue: TBitmap);
    procedure SetBadgeNumber(const AValue: Integer);
    procedure SetBadgeGlyph(const AValue: string);
    procedure SetBadgeGlyphOffsetX(const Value: Single);
    procedure SetBadgeGlyphOffsetY(const Value: Single);
    procedure SetBadgeImage(const AValue: TBitmap);
    procedure SetShape(const AValue: TCWSFMXPersonPictureShape);
    procedure SetCornerRadius(const AValue: Single);
    procedure SetFillColor(const AValue: TAlphaColor);
    procedure SetBorderColor(const AValue: TAlphaColor);
    procedure SetForegroundColor(const AValue: TAlphaColor);
    procedure ProfilePictureChanged(Sender: TObject);
    procedure BadgeImageChanged(Sender: TObject);
    function GetPalette: TCWSFMXPalette;
    function IsCornerRadiusStored: Boolean;
    procedure FillShape(const ARect: TRectF; const ABitmap: TBitmap; const AColor: TAlphaColor;
      const ACircle: Boolean);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure Paint; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    function GetDefaultSize: TSizeF; override;
    /// <summary>The badge sticks out 4 px above and right of the control.</summary>
    function DoGetUpdateRect: TRectF; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Photo, initials, contact glyph or group glyph.</summary>
    function Kind: TCWSFMXPersonPictureKind;
    /// <summary>The initials shown: Initials, or those of DisplayName.</summary>
    function ActualInitials: string;
    /// <summary>The square the picture is drawn in (the shorter side).</summary>
    function PictureRect: TRectF;
    /// <summary>The badge circle (empty without a badge).</summary>
    function BadgeRect: TRectF;
    /// <summary>The badge text: the number ("99+" above 99) or the glyph.</summary>
    function BadgeDisplayText: string;
    function HasBadge: Boolean;
    property Palette: TCWSFMXPalette read GetPalette;
  published
    /// <summary>Name of the person; gives the initials and the Hint-like
    /// automation name in WinUI.</summary>
    property DisplayName: string read FDisplayName write SetDisplayName;
    /// <summary>Initials shown instead of those of DisplayName.</summary>
    property Initials: string read FInitials write SetInitials;
    /// <summary>Shows the People glyph (a group) instead of a person.</summary>
    property IsGroup: Boolean read FIsGroup write SetIsGroup default False;
    /// <summary>The photo (ProfilePicture); filled into the shape and center
    /// cropped.</summary>
    property ProfilePicture: TBitmap read FProfilePicture write SetProfilePicture;
    /// <summary>Number on the badge; 0 (default) shows no number.</summary>
    property BadgeNumber: Integer read FBadgeNumber write SetBadgeNumber default 0;
    /// <summary>Glyph on the badge (Segoe Fluent Icons), e.g. #$E8BD.</summary>
    property BadgeGlyph: string read FBadgeGlyph write SetBadgeGlyph;
    /// <summary>Moves BadgeGlyph inside the badge (dp).</summary>
    property BadgeGlyphOffsetX: Single read FBadgeGlyphOffsetX write SetBadgeGlyphOffsetX;
    property BadgeGlyphOffsetY: Single read FBadgeGlyphOffsetY write SetBadgeGlyphOffsetY;
    /// <summary>Picture on the badge (BadgeImageSource); wins over the number
    /// and the glyph.</summary>
    property BadgeImage: TBitmap read FBadgeImage write SetBadgeImage;
    /// <summary>ppsCircle (WinUI, default), ppsRoundedRect, ppsSquare.</summary>
    property Shape: TCWSFMXPersonPictureShape read FShape write SetShape default ppsCircle;
    /// <summary>Corner radius of ppsRoundedRect (default 8).</summary>
    property CornerRadius: Single read FCornerRadius write SetCornerRadius stored IsCornerRadiusStored nodefault;
    /// <summary>Background (Null = ControlAltFillColorQuarternary).</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor default TAlphaColors.Null;
    /// <summary>Edge (Null = CardStrokeColorDefault).</summary>
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default TAlphaColors.Null;
    /// <summary>Initials and glyph (Null = TextFillColorPrimary, or black /
    /// white on a FillColor of your own).</summary>
    property ForegroundColor: TAlphaColor read FForegroundColor write SetForegroundColor default TAlphaColors.Null;
    property Align;
    property Anchors;
    property Cursor;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default False;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property PopupMenu;
    property Position;
    property ShowHint;
    property Size;
    property Visible;
    property Width;
    property OnClick;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnResize;
    property OnResized;
  end;

/// <summary>Draws AText (one line) centered on its ink in ARect, as a XAML
/// TextBlock with TextLineBounds Tight centered in its parent.</summary>
procedure DrawInkCenteredText(const ACanvas: TCanvas; const ARect: TRectF; const AText, AFamily: string;
  const ASize: Single; const AWeight: TFontWeight; const AColor: TAlphaColor; const AOpacity: Single);

implementation

uses
  System.SysUtils, System.Math, FMX.TextLayout, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.TableView;

const
  DefaultCornerRadius = 8;

procedure DrawInkCenteredText(const ACanvas: TCanvas; const ARect: TRectF; const AText, AFamily: string;
  const ASize: Single; const AWeight: TFontWeight; const AColor: TAlphaColor; const AOpacity: Single);
var
  Layout: TTextLayout;
  Path: TPathData;
  Ink: TRectF;
begin
  if (AText = '') or ARect.IsEmpty or (TAlphaColorRec(AColor).A = 0) then
    Exit;
  Layout := TTextLayoutManager.TextLayoutByCanvas(ACanvas.ClassType).Create(ACanvas);
  Path := TPathData.Create;
  try
    Layout.BeginUpdate;
    Layout.TopLeft := TPointF.Zero;
    Layout.MaxSize := TPointF.Create(10000, 10000);
    Layout.Text := AText;
    Layout.WordWrap := False;
    Layout.HorizontalAlign := TTextAlign.Leading;
    Layout.VerticalAlign := TTextAlign.Leading;
    Layout.Font.Family := AFamily;
    Layout.Font.Size := ASize;
    Layout.Font.StyleExt := TFontStyleExt.Create(AWeight);
    Layout.Color := AColor;
    Layout.Opacity := AOpacity;
    Layout.EndUpdate;
    // The outline of the glyphs gives their ink box; the layout moves so the
    // ink box is centered (a tight line box for capitals and icon glyphs).
    Layout.ConvertToPath(Path);
    Ink := Path.GetBounds;
    if Ink.IsEmpty then
      Ink := TRectF.Create(0, 0, Layout.TextWidth, Layout.TextHeight);
    Layout.TopLeft := TPointF.Create(ARect.CenterPoint.X - Ink.CenterPoint.X,
      ARect.CenterPoint.Y - Ink.CenterPoint.Y);
    Layout.RenderLayout(ACanvas);
  finally
    Path.Free;
    Layout.Free;
  end;
end;

/// <summary>The center square of ASource (UniformToFill of a square target).</summary>
function SquareCrop(const ASource: TBitmap): TBitmap;
var
  S: Integer;
  Src: TRectF;
begin
  Result := nil;
  if (ASource = nil) or ASource.IsEmpty then
    Exit;
  S := Min(ASource.Width, ASource.Height);
  Src := TRectF.Create(0, 0, S, S);
  Src.Offset((ASource.Width - S) / 2, (ASource.Height - S) / 2);
  Result := TBitmap.Create(S, S);
  if Result.Canvas.BeginScene then
  try
    Result.Canvas.Clear(TAlphaColors.Null);
    Result.Canvas.DrawBitmap(ASource, Src, TRectF.Create(0, 0, S, S), 1, False);
  finally
    Result.Canvas.EndScene;
  end;
end;

{ TCWSFMXPersonPicture }

constructor TCWSFMXPersonPicture.Create(AOwner: TComponent);
begin
  inherited;
  FCornerRadius := DefaultCornerRadius;
  FFillColor := TAlphaColors.Null;
  FBorderColor := TAlphaColors.Null;
  FForegroundColor := TAlphaColors.Null;
  FProfilePicture := TBitmap.Create;
  FProfilePicture.OnChange := ProfilePictureChanged;
  FBadgeImage := TBitmap.Create;
  FBadgeImage.OnChange := BadgeImageChanged;
  // IsTabStop False in the WinUI style.
  CanFocus := False;
  TabStop := False;
  HitTest := False;
end;

destructor TCWSFMXPersonPicture.Destroy;
begin
  FPhotoCache.Free;
  FBadgeCache.Free;
  FProfilePicture.Free;
  FBadgeImage.Free;
  inherited;
end;

function TCWSFMXPersonPicture.GetDefaultSize: TSizeF;
begin
  Result := TSizeF.Create(WinUIPersonPictureSize, WinUIPersonPictureSize);
end;

function TCWSFMXPersonPicture.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXPersonPicture.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXPersonPicture.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXPersonPicture.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXPersonPicture.DoGetUpdateRect: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  if HasBadge then
  begin
    Result.Top := Result.Top - WinUIPersonPictureBadgeOffset - 1;
    Result.Right := Result.Right + WinUIPersonPictureBadgeOffset + 1;
  end;
end;

function TCWSFMXPersonPicture.Kind: TCWSFMXPersonPictureKind;
begin
  if FIsGroup then
    Result := ppkGroup
  else if not FProfilePicture.IsEmpty then
    Result := ppkPhoto
  else if ActualInitials <> '' then
    Result := ppkInitials
  else
    Result := ppkContactGlyph;
end;

function TCWSFMXPersonPicture.ActualInitials: string;
begin
  if FInitials <> '' then
    Result := FInitials
  else
    Result := WinUIInitials(FDisplayName);
end;

function TCWSFMXPersonPicture.PictureRect: TRectF;
var
  S: Single;
begin
  S := Min(Width, Height);
  Result := TRectF.Create(0, 0, S, S);
  Result.Offset((Width - S) / 2, (Height - S) / 2);
end;

function TCWSFMXPersonPicture.HasBadge: Boolean;
begin
  Result := not FBadgeImage.IsEmpty or (FBadgeNumber > 0) or (FBadgeGlyph <> '');
end;

function TCWSFMXPersonPicture.BadgeDisplayText: string;
begin
  if not FBadgeImage.IsEmpty then
    Result := ''
  else if FBadgeNumber > WinUIPersonPictureBadgeMax then
    Result := IntToStr(WinUIPersonPictureBadgeMax) + '+'
  else if FBadgeNumber > 0 then
    Result := IntToStr(FBadgeNumber)
  else
    Result := FBadgeGlyph;
end;

function TCWSFMXPersonPicture.BadgeRect: TRectF;
var
  P: TRectF;
  D: Single;
begin
  if not HasBadge then
    Exit(TRectF.Empty);
  // BadgeGrid: top right of the control, margin 0,-4,-4,0; the plate is half
  // the size of the picture.
  P := PictureRect;
  D := P.Width * WinUIPersonPictureBadgeScale;
  Result := TRectF.Create(0, 0, D, D);
  Result.Offset(P.Right + WinUIPersonPictureBadgeOffset - D, P.Top - WinUIPersonPictureBadgeOffset);
end;

procedure TCWSFMXPersonPicture.FillShape(const ARect: TRectF; const ABitmap: TBitmap;
  const AColor: TAlphaColor; const ACircle: Boolean);
var
  Radius: Single;
begin
  if ABitmap <> nil then
  begin
    Canvas.Fill.Kind := TBrushKind.Bitmap;
    Canvas.Fill.Bitmap.Bitmap := ABitmap;
    Canvas.Fill.Bitmap.WrapMode := TWrapMode.TileStretch;
  end
  else
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := AColor;
  end;
  if ACircle or (FShape = ppsCircle) then
    Canvas.FillEllipse(ARect, AbsoluteOpacity)
  else
  begin
    if FShape = ppsSquare then
      Radius := 0
    else
      Radius := Min(FCornerRadius, ARect.Width / 2);
    Canvas.FillRect(ARect, Radius, Radius, AllCorners, AbsoluteOpacity);
  end;
  Canvas.Fill.Kind := TBrushKind.Solid;
end;

procedure TCWSFMXPersonPicture.Paint;
var
  Pal: TCWSFMXPalette;
  R, Inner, B: TRectF;
  Fill, Edge, Ink: TAlphaColor;
  Rec: TAlphaColorRec;
  FontSize, Radius: Single;
  Text: string;
begin
  R := PictureRect;
  if R.Width < 1 then
    Exit;
  Pal := Palette;
  // The base shape: background and its 1 px edge.
  if TAlphaColorRec(FFillColor).A > 0 then
    Fill := FFillColor
  else
    Fill := Pal.ControlAltFillQuarternary;
  if FBorderColor <> TAlphaColors.Null then
    Edge := FBorderColor
  else
    Edge := Pal.CardStrokeDefault;
  FillShape(R, nil, Fill, False);
  if TAlphaColorRec(Edge).A > 0 then
  begin
    Inner := R;
    Inner.Inflate(-WinUIPersonPictureStrokeThickness / 2, -WinUIPersonPictureStrokeThickness / 2);
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := Edge;
    Canvas.Stroke.Thickness := WinUIPersonPictureStrokeThickness;
    if FShape = ppsCircle then
      Canvas.DrawEllipse(Inner, AbsoluteOpacity)
    else
    begin
      if FShape = ppsSquare then
        Radius := 0
      else
        Radius := Max(0, Min(FCornerRadius, R.Width / 2) - WinUIPersonPictureStrokeThickness / 2);
      Canvas.DrawRect(Inner, Radius, Radius, AllCorners, AbsoluteOpacity);
    end;
  end;

  // Initials or glyph, or the photo over the whole shape.
  if FForegroundColor <> TAlphaColors.Null then
    Ink := FForegroundColor
  else if TAlphaColorRec(FFillColor).A >= 128 then
  begin
    Rec := TAlphaColorRec(FFillColor);
    if 0.2126 * Rec.R + 0.7152 * Rec.G + 0.0722 * Rec.B >= 140 then
      Ink := $E4000000
    else
      Ink := TAlphaColors.White;
  end
  else
    Ink := Pal.TextFillPrimary;
  FontSize := Max(1, R.Width * WinUIPersonPictureInitialsScale);
  case Kind of
    ppkPhoto:
      begin
        if FPhotoCache = nil then
          FPhotoCache := SquareCrop(FProfilePicture);
        if FPhotoCache <> nil then
          FillShape(R, FPhotoCache, 0, False);
      end;
    ppkInitials:
      DrawInkCenteredText(Canvas, R, ActualInitials, WinUIFontFamilyForSize(FontSize), FontSize,
        TFontWeight.Semibold, Ink, AbsoluteOpacity);
    ppkContactGlyph:
      DrawInkCenteredText(Canvas, R, WinUIPersonPictureContactGlyph, WinUISymbolFontFamily, FontSize,
        TFontWeight.Semibold, Ink, AbsoluteOpacity);
    ppkGroup:
      DrawInkCenteredText(Canvas, R, WinUIPersonPictureGroupGlyph, WinUISymbolFontFamily, FontSize,
        TFontWeight.Semibold, Ink, AbsoluteOpacity);
  end;

  // The badge: an accent circle with the number or glyph, or a picture.
  if HasBadge then
  begin
    B := BadgeRect;
    if not FBadgeImage.IsEmpty then
    begin
      if FBadgeCache = nil then
        FBadgeCache := SquareCrop(FBadgeImage);
      if FBadgeCache <> nil then
        FillShape(B, FBadgeCache, 0, True);
    end
    else
    begin
      FillShape(B, nil, Pal.AccentFillDefault, True);
      Text := BadgeDisplayText;
      FontSize := Max(1, B.Height * WinUIPersonPictureBadgeTextScale);
      if FBadgeNumber > 0 then
        DrawInkCenteredText(Canvas, B, Text, WinUIFontFamilyForSize(FontSize), FontSize,
          TFontWeight.Semibold, Pal.TextOnAccentFillPrimary, AbsoluteOpacity)
      else
      begin
        B.Offset(FBadgeGlyphOffsetX, FBadgeGlyphOffsetY);
        DrawInkCenteredText(Canvas, B, Text, WinUISymbolFontFamily, FontSize,
          TFontWeight.Semibold, Pal.TextOnAccentFillPrimary, AbsoluteOpacity);
      end;
    end;
  end;
end;

procedure TCWSFMXPersonPicture.SetDisplayName(const AValue: string);
begin
  if FDisplayName <> AValue then
  begin
    FDisplayName := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetInitials(const AValue: string);
begin
  if FInitials <> AValue then
  begin
    FInitials := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetIsGroup(const AValue: Boolean);
begin
  if FIsGroup <> AValue then
  begin
    FIsGroup := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetProfilePicture(const AValue: TBitmap);
begin
  FProfilePicture.Assign(AValue);
end;

procedure TCWSFMXPersonPicture.ProfilePictureChanged(Sender: TObject);
begin
  FreeAndNil(FPhotoCache);
  Repaint;
end;

procedure TCWSFMXPersonPicture.SetBadgeNumber(const AValue: Integer);
begin
  if FBadgeNumber <> Max(0, AValue) then
  begin
    // Repaint before and after: the badge area grows and shrinks the update rect.
    Repaint;
    FBadgeNumber := Max(0, AValue);
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetBadgeGlyph(const AValue: string);
begin
  if FBadgeGlyph <> AValue then
  begin
    Repaint;
    FBadgeGlyph := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetBadgeGlyphOffsetX(const Value: Single);
begin
  if not SameValue(FBadgeGlyphOffsetX, Value) then
  begin
    FBadgeGlyphOffsetX := Value;
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetBadgeGlyphOffsetY(const Value: Single);
begin
  if not SameValue(FBadgeGlyphOffsetY, Value) then
  begin
    FBadgeGlyphOffsetY := Value;
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetBadgeImage(const AValue: TBitmap);
begin
  FBadgeImage.Assign(AValue);
end;

procedure TCWSFMXPersonPicture.BadgeImageChanged(Sender: TObject);
begin
  FreeAndNil(FBadgeCache);
  Repaint;
end;

procedure TCWSFMXPersonPicture.SetShape(const AValue: TCWSFMXPersonPictureShape);
begin
  if FShape <> AValue then
  begin
    FShape := AValue;
    Repaint;
  end;
end;

function TCWSFMXPersonPicture.IsCornerRadiusStored: Boolean;
begin
  Result := not SameValue(FCornerRadius, DefaultCornerRadius);
end;

procedure TCWSFMXPersonPicture.SetCornerRadius(const AValue: Single);
begin
  if not SameValue(FCornerRadius, Max(0, AValue)) then
  begin
    FCornerRadius := Max(0, AValue);
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetFillColor(const AValue: TAlphaColor);
begin
  if FFillColor <> AValue then
  begin
    FFillColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetBorderColor(const AValue: TAlphaColor);
begin
  if FBorderColor <> AValue then
  begin
    FBorderColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXPersonPicture.SetForegroundColor(const AValue: TAlphaColor);
begin
  if FForegroundColor <> AValue then
  begin
    FForegroundColor := AValue;
    Repaint;
  end;
end;

end.
