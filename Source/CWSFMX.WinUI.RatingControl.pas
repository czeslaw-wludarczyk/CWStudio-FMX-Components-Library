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

unit CWSFMX.WinUI.RatingControl;

{ WinUI 3 RatingControl (controls/dev/RatingControl: RatingControl.xaml,
  RatingControl_themeresources.xaml, RatingControl.cpp).

  MaxRating stars (Segoe Fluent Icons E734 outline / E735 filled), rendered
  at 32 px and scaled to 16 px like WinUI, 8 px apart, 8 px above the vertical
  centre (in a 32 px high control they fill the top 16 px, as in WinUI Gallery); an optional Caption (12 px, TextFillSecondary)
  12 px after the last star.

  - Value: -1 = not rated, otherwise 1..MaxRating (fractions show a partly
    filled star). Filled stars are AccentFillColorDefault.
  - PlaceholderValue: shown (TextFillPrimary) while Value is -1, e.g. an
    average rating.
  - Pointer over: the stars up to the pointer show what a click would set,
    in AccentFillColorDefault. The empty stars keep their color (WinUI dims
    them to ControlAltFillColorTertiary, which nearly hides them); UnsetColor
    replaces TextFillColorSecondary. Each star owns half of the gaps beside
    it, so the pointer never falls between stars. With HalfRating the left
    half of a star gives x.5. A click sets the rating where the button is
    released; with IsClearEnabled (default False, as the rating cells of
    TCWSFMXTableView) a click on the current rating clears it.
  - Keyboard: Left / Right (or Down / Up) change the rating by one (by 0.5
    with HalfRating), Home clears (IsClearEnabled) or sets the lowest value,
    End sets MaxRating.
  - IsReadOnly: no pointer and keyboard input.

  The scale-under-the-pointer animation of the WinUI source never runs in
  WinUI 3 (the focal point is never updated), so the stars keep 16 px. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme;

const
  WinUIRatingFontSizeForRendering = 32;  // RatingControlFontSizeForRendering
  WinUIRatingStarSize = 16;              // rendered at 32 px, scale 0.5
  WinUIRatingItemSpacing = 8;            // RatingControlItemSpacing
  WinUIRatingCaptionSpacing = 12;        // c_captionSpacing
  WinUIRatingCaptionFontSize = 12;       // Caption FontSize
  WinUIRatingMinHeight = 32;             // MinHeight
  WinUIRatingStarsRaise = 8;           // stars sit 8 px above the vertical centre

type
  /// <summary>WinUI 3 RatingControl.</summary>
  TCWSFMXRatingControl = class(TControl, ICWSFMXPaletteClient)
  private
    FValue: Double;
    FPlaceholderValue: Double;
    FMaxRating: Integer;
    FIsClearEnabled: Boolean;
    FHalfRating: Boolean;
    FUnsetColor: TAlphaColor;
    FIsReadOnly: Boolean;
    FCaption: string;
    FAutoSize: Boolean;
    FAccentColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FPointerOver: Boolean;
    FPointerX: Single;
    FFocusVisual: Boolean;
    FPointerFocus: Boolean;
    FOnValueChanged: TNotifyEvent;
    procedure SetValue(const AValue: Double);
    procedure SetPlaceholderValue(const AValue: Double);
    procedure SetMaxRating(const AValue: Integer);
    procedure SetCaption(const AValue: string);
    procedure SetAutoSize(const AValue: Boolean);
    procedure SetIsReadOnly(const AValue: Boolean);
    procedure SetAccentColor(const AValue: TAlphaColor);
    procedure SetUnsetColor(const AValue: TAlphaColor);
    procedure SetHalfRating(const AValue: Boolean);
    function MinRating: Double;
    function HitRight: Single;
    function IsValueStored: Boolean;
    function IsPlaceholderStored: Boolean;
    function GetPalette: TCWSFMXPalette;
    function StarsTop: Single;
    /// <summary>Rating a click at X would set: the star that owns X (half of
    /// the gaps on each side), x.5 on its left half with HalfRating; 0 left of
    /// the control.</summary>
    function RatingAt(const X: Single): Double;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>Sets the rating the way a click or a key does (clear rules of
    /// SetRatingTo in RatingControl.cpp) and fires OnValueChanged.</summary>
    procedure SetRatingTo(const ARating: Double; const AFromMouse: Boolean);
    procedure Paint; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure EnabledChanged; override;
    function DoGetUpdateRect: TRectF; override;
    function GetDefaultSize: TSizeF; override;
  public
    constructor Create(AOwner: TComponent); override;
    /// <summary>Width of the stars: MaxRating * 16 + (MaxRating - 1) * 8.</summary>
    function RatingWidth: Single;
    /// <summary>Size WinUI gives the control (stars + caption, 32 high).</summary>
    function DesiredSize: TSizeF;
    procedure AdjustSize;
    /// <summary>For tests: show the pointer over the control at X.</summary>
    procedure SimulatePointer(const X: Single);
    property Palette: TCWSFMXPalette read GetPalette;
  published
    /// <summary>-1 = not rated; otherwise 1..MaxRating.</summary>
    property Value: Double read FValue write SetValue stored IsValueStored nodefault;
    /// <summary>Shown while Value is -1 (-1 = none).</summary>
    property PlaceholderValue: Double read FPlaceholderValue write SetPlaceholderValue
      stored IsPlaceholderStored nodefault;
    property MaxRating: Integer read FMaxRating write SetMaxRating default 5;
    /// <summary>A click on the current rating (Home from the keyboard) clears it.
    /// Default False: the hover preview equals the current value, so a click
    /// there would look like nothing and clear the rating.</summary>
    property IsClearEnabled: Boolean read FIsClearEnabled write FIsClearEnabled default False;
    /// <summary>The pointer and the keyboard set half stars.</summary>
    property HalfRating: Boolean read FHalfRating write SetHalfRating default False;
    /// <summary>Color of the empty stars; Null = TextFillColorSecondary.</summary>
    property UnsetColor: TAlphaColor read FUnsetColor write SetUnsetColor default TAlphaColors.Null;
    property IsReadOnly: Boolean read FIsReadOnly write SetIsReadOnly default False;
    property Caption: string read FCaption write SetCaption;
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>Accent of this control only; Null = the accent of the form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor default TAlphaColors.Null;
    property OnValueChanged: TNotifyEvent read FOnValueChanged write FOnValueChanged;
    property Align;
    property Anchors;
    property CanFocus default True;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default True;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property Position;
    property ShowHint;
    property Size;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property Width;
    property OnEnter;
    property OnExit;
    property OnResize;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Math.Vectors, CWSFMX.WinUI.Graphics;

const
  GlyphUnset = #$E734;    // FavoriteStar
  GlyphSet = #$E735;      // FavoriteStarFill
  NoValue = -1;

{ TCWSFMXRatingControl }

constructor TCWSFMXRatingControl.Create(AOwner: TComponent);
begin
  inherited;
  FValue := NoValue;
  FPlaceholderValue := NoValue;
  FMaxRating := 5;
  FIsClearEnabled := False;
  FUnsetColor := TAlphaColors.Null;
  FAutoSize := True;
  FAccentColor := TAlphaColors.Null;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  // A press that leaves the control still ends with its MouseUp (the value is
  // set or the preview cleared there).
  AutoCapture := True;
end;

function TCWSFMXRatingControl.GetDefaultSize: TSizeF;
begin
  Result := TSizeF.Create(5 * WinUIRatingStarSize + 4 * WinUIRatingItemSpacing, WinUIRatingMinHeight);
end;

function TCWSFMXRatingControl.IsValueStored: Boolean;
begin
  Result := FValue <> NoValue;
end;

function TCWSFMXRatingControl.IsPlaceholderStored: Boolean;
begin
  Result := FPlaceholderValue <> NoValue;
end;

function TCWSFMXRatingControl.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    if TAlphaColorRec(FAccentColor).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark, TCWSFMXAccentColors.FromColor(FAccentColor));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXRatingControl.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXRatingControl.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXRatingControl.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXRatingControl.SetAccentColor(const AValue: TAlphaColor);
begin
  if FAccentColor <> AValue then
  begin
    FAccentColor := AValue;
    PaletteChanged;
  end;
end;

procedure TCWSFMXRatingControl.SetUnsetColor(const AValue: TAlphaColor);
begin
  if FUnsetColor <> AValue then
  begin
    FUnsetColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXRatingControl.SetHalfRating(const AValue: Boolean);
begin
  if FHalfRating <> AValue then
  begin
    FHalfRating := AValue;
    // Without half stars a stored x.5 rounds up, as a click would.
    if not FHalfRating and (FValue > NoValue) and not (csLoading in ComponentState) then
      FValue := Min(FMaxRating, Ceil(FValue - 0.001));
    Repaint;
  end;
end;

function TCWSFMXRatingControl.MinRating: Double;
begin
  if FHalfRating then
    Result := 0.5
  else
    Result := 1;
end;

procedure TCWSFMXRatingControl.Loaded;
begin
  inherited;
  // Value and PlaceholderValue may stream before MaxRating.
  if FValue > FMaxRating then
    FValue := FMaxRating;
  if FPlaceholderValue > FMaxRating then
    FPlaceholderValue := FMaxRating;
  if FAutoSize then
    AdjustSize;
end;

procedure TCWSFMXRatingControl.SetValue(const AValue: Double);
var
  V: Double;
begin
  // CoerceValueBetweenMinAndMax: negative = unset, (0, 1] = 1 (0.5 with
  // HalfRating), above = MaxRating.
  if AValue < 0 then
    V := NoValue
  else if AValue <= MinRating then
    V := MinRating
  else if not (csLoading in ComponentState) and (AValue > FMaxRating) then
    V := FMaxRating
  else
    V := AValue;
  if FValue <> V then
  begin
    FValue := V;
    Repaint;
  end;
end;

procedure TCWSFMXRatingControl.SetPlaceholderValue(const AValue: Double);
var
  V: Double;
begin
  if AValue < 0 then
    V := NoValue
  else if not (csLoading in ComponentState) and (AValue > Max(1, FMaxRating)) then
    V := Max(1, FMaxRating)
  else
    V := AValue;
  if FPlaceholderValue <> V then
  begin
    FPlaceholderValue := V;
    Repaint;
  end;
end;

procedure TCWSFMXRatingControl.SetMaxRating(const AValue: Integer);
begin
  if (FMaxRating <> AValue) and (AValue >= 1) then
  begin
    FMaxRating := AValue;
    if not (csLoading in ComponentState) then
    begin
      if FValue > FMaxRating then
        FValue := FMaxRating;
      if FPlaceholderValue > FMaxRating then
        FPlaceholderValue := FMaxRating;
      if FAutoSize then
        AdjustSize;
    end;
    Repaint;
  end;
end;

procedure TCWSFMXRatingControl.SetCaption(const AValue: string);
begin
  if FCaption <> AValue then
  begin
    FCaption := AValue;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXRatingControl.SetAutoSize(const AValue: Boolean);
begin
  if FAutoSize <> AValue then
  begin
    FAutoSize := AValue;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
  end;
end;

procedure TCWSFMXRatingControl.SetIsReadOnly(const AValue: Boolean);
begin
  if FIsReadOnly <> AValue then
  begin
    FIsReadOnly := AValue;
    FPointerOver := False;
    Repaint;
  end;
end;

function TCWSFMXRatingControl.RatingWidth: Single;
begin
  Result := FMaxRating * WinUIRatingStarSize + (FMaxRating - 1) * WinUIRatingItemSpacing;
end;

function TCWSFMXRatingControl.DesiredSize: TSizeF;
begin
  Result.Width := RatingWidth;
  if FCaption <> '' then
    Result.Width := Result.Width + WinUIRatingCaptionSpacing +
      MeasureWinUIText(FCaption, WinUIFontFamilyForSize(WinUIRatingCaptionFontSize),
      WinUIRatingCaptionFontSize, TFontWeight.Regular);
  Result.Height := WinUIRatingMinHeight;
end;

procedure TCWSFMXRatingControl.AdjustSize;
var
  S: TSizeF;
begin
  S := DesiredSize;
  if Align in [TAlignLayout.None, TAlignLayout.Center, TAlignLayout.Scale, TAlignLayout.Fit] then
    SetSize(S.Width, S.Height)
  else if Align in [TAlignLayout.Left, TAlignLayout.Right, TAlignLayout.MostLeft, TAlignLayout.MostRight,
    TAlignLayout.VertCenter] then
    Width := S.Width
  else if Align in [TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop, TAlignLayout.MostBottom,
    TAlignLayout.HorzCenter] then
    Height := S.Height;
end;

function TCWSFMXRatingControl.StarsTop: Single;
begin
  // yTranslation = (ActualHeight - ActualRatingFontSize) / 2 puts the 32 px
  // glyph box (drawn at half size, Margin -8) 8 px above the centre: in
  // WinUI Gallery the stars of a 32 px high control fill its top 16 px.
  Result := Max(0, Round((Height - WinUIRatingStarSize) / 2) - WinUIRatingStarsRaise);
end;

function TCWSFMXRatingControl.HitRight: Single;
begin
  // The last star owns half a gap after it too (the caption starts later).
  Result := RatingWidth + WinUIRatingItemSpacing / 2;
end;

function TCWSFMXRatingControl.RatingAt(const X: Single): Double;
var
  Pitch: Single;
  I: Integer;
begin
  // Like the rating cells of TCWSFMXTableView: star I owns
  // [I * Pitch - Spacing / 2, (I + 1) * Pitch - Spacing / 2), the first one
  // from the left edge.
  if X < 0 then
    Exit(0);
  Pitch := WinUIRatingStarSize + WinUIRatingItemSpacing;
  I := EnsureRange(Floor((X + WinUIRatingItemSpacing / 2) / Pitch), 0, FMaxRating - 1);
  if FHalfRating and (X < I * Pitch + WinUIRatingStarSize / 2) then
    Result := I + 0.5
  else
    Result := I + 1;
end;

function TCWSFMXRatingControl.DoGetUpdateRect: TRectF;
begin
  // Focus visual (FocusVisualMargin -8,-7,-8,0) lies outside the bounds.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIRatingItemSpacing + 2, WinUIRatingItemSpacing + 2);
end;

procedure TCWSFMXRatingControl.Paint;
var
  Pal: TCWSFMXPalette;
  Shown: Double;
  Fore, Back: TAlphaColor;
  I: Integer;
  X0, Y0, Frac: Single;
  Saved: TCanvasSaveState;
  M: TMatrix;
  GlyphR, ClipR, CapR, FocusR: TRectF;
  Family: string;
begin
  Pal := Palette;
  Family := WinUISymbolFontFamily;

  // Foreground value and color (UpdateRatingItemsAppearance).
  Shown := 0;
  Fore := Pal.AccentFillDefault;
  if FPointerOver and not FIsReadOnly and AbsoluteEnabled then
  begin
    Shown := RatingAt(FPointerX);
    // AccentFillDefault also while nothing is rated: the WinUI
    // ControlAltFillTertiary (PointerOverUnselected) nearly hides the stars.
    Fore := Pal.AccentFillDefault;
  end
  else if FValue > NoValue then
    Shown := FValue
  else if FPlaceholderValue > NoValue then
  begin
    Shown := FPlaceholderValue;
    Fore := Pal.TextFillPrimary;            // Placeholder
  end;
  if TAlphaColorRec(FUnsetColor).A > 0 then
    Back := FUnsetColor
  else
    Back := Pal.TextFillSecondary;          // RatingControlUnselectedForeground
  if not AbsoluteEnabled then
  begin
    Fore := Pal.TextFillDisabled;
    Back := Pal.TextFillDisabled;
  end;

  Y0 := StarsTop;
  for I := 0 to FMaxRating - 1 do
  begin
    X0 := I * (WinUIRatingStarSize + WinUIRatingItemSpacing);
    // The glyph is laid out at 32 px and drawn at half size, like the
    // ScaleTransform of the WinUI star items.
    Saved := Canvas.SaveState;
    try
      M := TMatrix.CreateScaling(0.5, 0.5) * TMatrix.CreateTranslation(X0, Y0) * Canvas.Matrix;
      Canvas.SetMatrix(M);
      GlyphR := TRectF.Create(0, 0, WinUIRatingFontSizeForRendering, WinUIRatingFontSizeForRendering);
      DrawWinUIText(Canvas, GlyphR, GlyphUnset, Family, WinUIRatingFontSizeForRendering, TFontWeight.Regular,
        Back, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
      if Shown > I then
      begin
        Frac := Min(1, Shown - I);
        ClipR := GlyphR;
        ClipR.Right := ClipR.Left + ClipR.Width * Frac;
        Canvas.IntersectClipRect(ClipR);
        DrawWinUIText(Canvas, GlyphR, GlyphSet, Family, WinUIRatingFontSizeForRendering, TFontWeight.Regular,
          Fore, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
      end;
    finally
      Canvas.RestoreState(Saved);
    end;
  end;

  if FCaption <> '' then
  begin
    // Gallery shows the caption text 11 px after the last star (the 12 px
    // spacing includes 1 px of side bearing of the caption font).
    CapR := TRectF.Create(RatingWidth + WinUIRatingCaptionSpacing - 1, Y0, Width, Y0 + WinUIRatingStarSize);
    DrawWinUIText(Canvas, CapR, FCaption, WinUIFontFamilyForSize(WinUIRatingCaptionFontSize),
      WinUIRatingCaptionFontSize, TFontWeight.Regular, Pal.TextFillSecondary, AbsoluteOpacity,
      TTextAlign.Leading, TTextAlign.Center);
  end;

  // Keyboard focus visual: FocusVisualMargin -8,-7,-8,0 around the control.
  if IsFocused and FFocusVisual then
  begin
    FocusR := TRectF.Create(-8, -7, Width + 8, Height);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius),
      TRectF.Create(2, 2, 2, 2), TAlphaColors.Null, Pal.FocusStrokeOuter, AbsoluteOpacity);
    FocusR.Inflate(-2, -2);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius - 2),
      TRectF.Create(1, 1, 1, 1), TAlphaColors.Null, Pal.FocusStrokeInner, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXRatingControl.SetRatingTo(const ARating: Double; const AFromMouse: Boolean);
var
  R, Old: Double;
begin
  Old := FValue;
  R := EnsureRange(ARating, 0, FMaxRating);
  // The base case, and "no rating and Left pressed": nothing happens.
  if (Old > NoValue) or (R <> 0) then
  begin
    if not FIsClearEnabled and (R <= 0) then
      Value := MinRating
    else if SameValue(R, Old) and FIsClearEnabled and ((R <> FMaxRating) or AFromMouse) then
      // A click on the current rating clears it.
      Value := NoValue
    else if R > 0 then
      Value := R
    else
      Value := NoValue;
    if Assigned(FOnValueChanged) then
      FOnValueChanged(Self);
  end;
end;

procedure TCWSFMXRatingControl.SimulatePointer(const X: Single);
begin
  FPointerOver := True;
  FPointerX := X;
  Repaint;
end;

procedure TCWSFMXRatingControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FPointerFocus := True;
  FFocusVisual := False;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
end;

procedure TCWSFMXRatingControl.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FIsReadOnly then
    Exit;
  // The pointer left the window with the button held (FMX moves to
  // -9999, -9999): keep the preview.
  if Pressed and not (ssLeft in Shift) and MouseLeftButtonDown then
    Exit;
  // Over the stars only (the background StackPanel), or while dragging.
  if (X < HitRight) or Pressed then
  begin
    FPointerOver := True;
    FPointerX := X;
  end
  else
    FPointerOver := False;
  Repaint;
end;

procedure TCWSFMXRatingControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if (Button = TMouseButton.mbLeft) and not FIsReadOnly and AbsoluteEnabled and
    not (csDesigning in ComponentState) and (X < HitRight) then
    // Dragging off the left side gives 0: clear (IsClearEnabled) or the lowest value.
    SetRatingTo(RatingAt(X), True);
  FPointerOver := (X >= 0) and (X < HitRight) and (Y >= 0) and (Y <= Height);
  Repaint;
end;

procedure TCWSFMXRatingControl.DoMouseLeave;
begin
  inherited;
  if not Pressed then
  begin
    FPointerOver := False;
    Repaint;
  end;
end;

procedure TCWSFMXRatingControl.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Current: Double;
  Step: Double;
begin
  Step := IfThen(FHalfRating, 0.5, 1);
  if not FIsReadOnly and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    if FValue = NoValue then
      Current := 0
    else
      Current := FValue;
    case Key of
      vkLeft, vkDown:
        begin
          FFocusVisual := True;
          SetRatingTo(Current - Step, False);
          Key := 0;
          Exit;
        end;
      vkRight, vkUp:
        begin
          FFocusVisual := True;
          SetRatingTo(Current + Step, False);
          Key := 0;
          Exit;
        end;
      vkHome:
        begin
          SetRatingTo(0, False);
          Key := 0;
          Exit;
        end;
      vkEnd:
        begin
          SetRatingTo(FMaxRating, False);
          Key := 0;
          Exit;
        end;
    end;
  end;
  if Key = vkTab then
    FFocusVisual := True;
  inherited;
end;

procedure TCWSFMXRatingControl.DoEnter;
begin
  inherited;
  FFocusVisual := not FPointerFocus and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXRatingControl.DoExit;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXRatingControl.EnabledChanged;
begin
  inherited;
  Repaint;
end;

end.
