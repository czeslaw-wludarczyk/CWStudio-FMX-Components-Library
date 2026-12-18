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

unit CWSFMX.WinUI.CheckBox;

{ TCWSFMXCheckBox - WinUI 3 CheckBox for FMX (no styles, no Skia).

  Follows DefaultCheckBoxStyle of microsoft-ui-xaml (controls/dev/CommonStyles/
  CheckBox_themeresources.xaml): a 20 x 20 box with ControlCornerRadius 4 and a
  1 px stroke, 8 px between the box and the text, Padding 8,5,0,0, MinWidth 120
  and MinHeight 32. The states switch their colors at once (the XAML key frames
  are discrete), so the box has no colour transition.

  The check mark and the indeterminate bar are not font glyphs: WinUI draws
  them with an AnimatedIcon (AnimatedAcceptVisualSource), and the check draws
  itself on over ControlNormalAnimationDuration (clearing the box is immediate).
  Their geometry, the per-corner coverage tables, the pixels of the finished
  check mark and the easing were all measured on WinUI Gallery at 100 % scale,
  where every state matches it to one level out of 255 in the dark theme and to
  three in the light one.

  Colors come from the palette of the TCWSFMXFormWinUI form (or the system
  theme on other forms):

  - Unchecked: ControlAltFillSecondary / Tertiary (pointer over) / Quarternary
    (pressed) / Disabled inside ControlStrongStrokeDefault (pressed and
    disabled: ControlStrongStrokeDisabled).
  - Checked and indeterminate: AccentFillDefault / Secondary / Tertiary /
    Disabled, the glyph in TextOnAccentFillPrimary (pressed: Secondary,
    disabled: Disabled).
  - Text: TextFillPrimary, disabled TextFillDisabled.

  USAGE

  Drop the check box from the CWStudio_Buttons palette page on a form (best a
  TCWSFMXFormWinUI, so it follows the theme of the form), set Text and write
  the OnChange handler. In code:

    Chk := TCWSFMXCheckBox.Create(Self);
    Chk.Parent := Self;
    Chk.Text := 'Remember me';
    Chk.Checked := True;
    Chk.OnChange := CheckChange;

  AllowGrayed adds the indeterminate state, so a click walks unchecked ->
  checked -> indeterminate -> unchecked, as WinUI does with IsThreeState.
  State reads and writes all three values.

  AutoSize (default True) gives the check box the width WinUI gives it: the
  box, 8 px, the text, and never less than MinWidth 120.

  Colors. AccentColor gives this check box an accent of its own, TextColor
  the color of the text; both are Null by default, which means the WinUI
  token of the palette. The disabled state always keeps the WinUI tokens. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator;

const
  // CheckBox_themeresources.xaml
  WinUICheckBoxSize = 20;                                // CheckBoxSize
  WinUICheckBoxBorderWidth = 1;                          // CheckBoxBorderThickness
  WinUICheckBoxCornerRadius = WinUIControlCornerRadius;  // ControlCornerRadius
  { Outer arc radius of the rendered box, the same fit as the button: WinUI
    draws the 4 px ControlCornerRadius with anti-aliased corners of a 5.25 px
    arc (4 px on the inner edge of the 1 px stroke). }
  WinUICheckBoxRenderRadius = 5.25;
  WinUICheckBoxGlyphSize = 12;                           // CheckBoxGlyphSize
  WinUICheckBoxHeight = WinUIControlHeight;              // CheckBoxHeight
  WinUICheckBoxMinWidth = 120;                           // CheckBoxMinWidth
  WinUICheckBoxPaddingLeft = 8;                          // CheckBoxPadding 8,5,0,0
  WinUICheckBoxPaddingTop = 5;
  WinUICheckBoxTextHeight = WinUITypeBodyLineHeight;     // line box of 14 px text
  WinUICheckBoxFontSize = WinUIControlFontSize;
  WinUICheckBoxFocusMarginX = 7;                         // CheckBoxFocusVisualMargin
  WinUICheckBoxFocusMarginY = 3;
  { The check mark and the indeterminate bar of the WinUI AnimatedIcon
    (AnimatedAcceptVisualSource), measured on WinUI Gallery at 100 % scale.
    Coordinates are pixels inside the 20 x 20 box. }
  WinUICheckBoxMarkStartX = 5.55;
  WinUICheckBoxMarkStartY = 10.72;
  WinUICheckBoxMarkVertexX = 8.55;
  WinUICheckBoxMarkVertexY = 13.57;
  WinUICheckBoxMarkEndX = 14.3;
  WinUICheckBoxMarkEndY = 7.87;
  WinUICheckBoxMarkThickness = 1.25;
  WinUICheckBoxDashWidth = 8;
  WinUICheckBoxDashHeight = 1.224;
  { The bar is not quite centred: on Gallery it covers 0.651 of the row above
    the centre and 0.573 of the row below it. }
  WinUICheckBoxDashTop = 9.349;
  { The check draws itself on in ControlNormalAnimationDuration (measured on
    Gallery: the mark is complete about 250 ms after the click). }
  WinUICheckBoxMarkAnimationMs = WinUIControlNormalAnimationMs;

const
  { Coverage of the 4 px corner of the box, measured on WinUI Gallery at 100 %
    scale (dark theme, the checked box gives the outer coverage and the
    unchecked box the area inside the 1 px stroke). The four corners of the
    check box came out the same within the noise of the capture, unlike the
    corners of the WinUI button. }
  WinUICheckBoxCornerOuter: TCWSFMXCornerTables = (
    ((0, 0, 0.516, 0.865, 1), (0, 0.794, 0.951, 1, 1), (0.516, 0.951, 1, 1, 1),
     (0.87, 1, 1, 1, 1), (1, 1, 1, 1, 1)),
    ((0, 0, 0.511, 0.861, 1), (0, 0.798, 0.951, 1, 1), (0.511, 0.96, 1, 1, 1),
     (0.87, 1, 1, 1, 1), (1, 1, 1, 1, 1)),
    ((0, 0, 0.516, 0.865, 1), (0, 0.803, 0.96, 1, 1), (0.565, 0.915, 1, 1, 1),
     (0.87, 1, 1, 1, 1), (1, 1, 1, 1, 1)),
    ((0, 0, 0.511, 0.861, 1), (0, 0.812, 0.96, 1, 1), (0.565, 0.924, 1, 1, 1),
     (0.87, 1, 1, 1, 1), (1, 1, 1, 1, 1)));
  WinUICheckBoxCornerInner: TCWSFMXCornerTables = (
    ((0, 0, 0.019, 0.062, 0), (0, 0.041, 0.274, 0.782, 0.984), (0.019, 0.274, 1, 1, 1),
     (0.067, 0.782, 1, 1, 1), (0, 0.984, 1, 1, 1)),
    ((0, 0, 0.015, 0.058, 0), (0, 0.045, 0.274, 0.782, 0.984), (0.015, 0.283, 1, 1, 1),
     (0.067, 0.782, 1, 1, 1), (0, 0.984, 1, 1, 1)),
    ((0, 0, 0.019, 0.062, 0), (0, 0.049, 0.283, 0.782, 0.984), (0.067, 0.231, 1, 1, 1),
     (0.067, 0.782, 1, 1, 1), (0, 0.984, 1, 1, 1)),
    ((0, 0, 0.015, 0.058, 0), (0, 0.058, 0.283, 0.782, 0.984), (0.067, 0.24, 1, 1, 1),
     (0.067, 0.782, 1, 1, 1), (0, 0.984, 1, 1, 1)));

type
  /// <summary>One anti-aliased pixel of the check mark inside the 20 px box.</summary>
  TCWSFMXCheckMarkPixel = record
    X, Y: Byte;
    Coverage: Single;
  end;

const
  { The finished check mark, pixel by pixel from WinUI Gallery (dark theme, the
    coverage is the same in all three channels, so the mark is the glyph colour
    over the fill). Used at 100 % scale once the draw-on has finished; while it
    animates the mark is stroked as a path. }
  WinUICheckBoxMarkPixels: array[0..29] of TCWSFMXCheckMarkPixel = (
    (X: 14; Y: 6; Coverage: 0.137),
    (X: 13; Y: 7; Coverage: 0.337), (X: 14; Y: 7; Coverage: 1),
    (X: 12; Y: 8; Coverage: 0.329), (X: 13; Y: 8; Coverage: 1),
    (X: 14; Y: 8; Coverage: 0.475),
    (X: 11; Y: 9; Coverage: 0.322), (X: 12; Y: 9; Coverage: 1),
    (X: 13; Y: 9; Coverage: 0.482),
    (X: 4; Y: 10; Coverage: 0.227), (X: 5; Y: 10; Coverage: 0.961),
    (X: 6; Y: 10; Coverage: 0.255), (X: 10; Y: 10; Coverage: 0.314),
    (X: 11; Y: 10; Coverage: 1), (X: 12; Y: 10; Coverage: 0.490),
    (X: 5; Y: 11; Coverage: 0.557), (X: 6; Y: 11; Coverage: 0.961),
    (X: 7; Y: 11; Coverage: 0.255), (X: 9; Y: 11; Coverage: 0.310),
    (X: 10; Y: 11; Coverage: 1), (X: 11; Y: 11; Coverage: 0.494),
    (X: 6; Y: 12; Coverage: 0.557), (X: 7; Y: 12; Coverage: 0.961),
    (X: 8; Y: 12; Coverage: 0.478), (X: 9; Y: 12; Coverage: 1),
    (X: 10; Y: 12; Coverage: 0.502),
    (X: 7; Y: 13; Coverage: 0.557), (X: 8; Y: 13; Coverage: 1),
    (X: 9; Y: 13; Coverage: 0.506),
    (X: 8; Y: 14; Coverage: 0.263));
type
  /// <summary>Checked state of the box (IsChecked of WinUI, with the
  /// indeterminate value of a three state check box).</summary>
  TCWSFMXCheckState = (ccsUnchecked, ccsChecked, ccsGrayed);

  TCWSFMXCheckBoxVisualState = (cbxNormal, cbxPointerOver, cbxPressed, cbxDisabled);

  /// <summary>WinUI 3 CheckBox.</summary>
  TCWSFMXCheckBox = class(TControl, ICWSFMXPaletteClient)
  private
    FText: string;
    FState: TCWSFMXCheckState;
    FAllowGrayed: Boolean;
    FAutoSize: Boolean;
    { Color overrides (Null = the WinUI token of the palette). }
    FAccentColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FDown: Boolean;
    FKeyDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    // Focus visual kept while the form is inactive (DoDeactivate/DoActivate).
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FTextWidth: Single; // < 0: not measured
    FBox: TBitmap;      // pixel-exact box, 100 % scale
    FAnimations: Boolean;
    { Draw-on of the check mark (the WinUI AnimatedIcon). }
    FMarkFrom: Single;
    FMarkTo: Single;
    FMarkStart: Double;
    FTimer: TCWSFMXAnimationTimer;
    FOnChange: TNotifyEvent;
    procedure MarkChanged(const AAnimate: Boolean);
    procedure TimerTick(Sender: TObject);
    /// <summary>How much of the check mark is drawn (0 .. 1).</summary>
    function MarkProgress: Single;
    procedure SetText(const Value: string);
    procedure SetState(const Value: TCWSFMXCheckState);
    procedure SetChecked(const Value: Boolean);
    function GetChecked: Boolean;
    procedure SetAllowGrayed(const Value: Boolean);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    function GetPalette: TCWSFMXPalette;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>Width of Text in the control font (cached).</summary>
    function TextWidth: Single;
    /// <summary>Box of the check mark, 20 x 20, vertically centred.</summary>
    function BoxRect: TRectF;
    /// <summary>Fill and stroke of the box in AState.</summary>
    procedure BoxColors(const AState: TCWSFMXCheckBoxVisualState;
      out AFill, AStroke: TAlphaColor);
    /// <summary>Color of the check glyph in AState.</summary>
    function GlyphColor(const AState: TCWSFMXCheckBoxVisualState): TAlphaColor;
    /// <summary>Color of Text in AState.</summary>
    function TextColorOf(const AState: TCWSFMXCheckBoxVisualState): TAlphaColor;
    /// <summary>Draws the check mark of the box, AProgress (0 .. 1) of its
    /// length from the short arm to the tip.</summary>
    procedure PaintCheckMark(const ABox: TRectF; const AColor: TAlphaColor;
      const AProgress: Single);
    /// <summary>Draws the bar of the indeterminate state.</summary>
    procedure PaintDash(const ABox: TRectF; const AColor: TAlphaColor);
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
    procedure SetName(const NewName: TComponentName); override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    procedure DoChange; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    procedure DblClick; override;
    /// <summary>Walks the states the way a click does: unchecked -> checked ->
    /// indeterminate (only with AllowGrayed) -> unchecked.</summary>
    procedure Toggle;
    /// <summary>Size WinUI gives the check box for its text.</summary>
    function DesiredSize: TSizeF; virtual;
    /// <summary>Sets Width and Height to DesiredSize.</summary>
    procedure AdjustSize;
    /// <summary>Visual state used for painting.</summary>
    function VisualState: TCWSFMXCheckBoxVisualState;
    /// <summary>Theme palette used for painting.</summary>
    property Palette: TCWSFMXPalette read GetPalette;
    /// <summary>True while the keyboard focus rectangle is shown.</summary>
    property FocusVisual: Boolean read FFocusVisual;
  published
    property Text: string read FText write SetText;
    /// <summary>Checked state; writing False from the indeterminate state
    /// clears it.</summary>
    property Checked: Boolean read GetChecked write SetChecked default False;
    /// <summary>All three states (IsChecked of WinUI).</summary>
    property State: TCWSFMXCheckState read FState write SetState default ccsUnchecked;
    /// <summary>A click walks through the indeterminate state as well
    /// (IsThreeState of WinUI).</summary>
    property AllowGrayed: Boolean read FAllowGrayed write SetAllowGrayed default False;
    /// <summary>Width and Height follow the text (WinUI sizes a check box to
    /// its content, never under MinWidth 120).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>The check mark draws itself on, as the AnimatedIcon of WinUI
    /// does; False puts it there at once.</summary>
    property Animations: Boolean read FAnimations write FAnimations default True;
    /// <summary>Accent color of this check box only; Null (the default) takes
    /// the accent of the form. The checked box is painted with the WinUI
    /// shades generated from it.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor
      default TAlphaColors.Null;
    /// <summary>Color of Text; Null (the default) takes TextFillPrimary of the
    /// palette. The disabled state always uses the WinUI disabled token.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor
      default TAlphaColors.Null;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property Align;
    property Anchors;
    property CanFocus default True;
    property Cursor;
    property DragMode;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default True;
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
    property TabOrder;
    property TabStop default True;
    property TouchTargetExpansion;
    property Visible;
    property Width;
    property OnClick;
    property OnDblClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyUp;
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
  System.SysUtils, System.Math, FMX.Forms;

{ TCWSFMXCheckBox }

constructor TCWSFMXCheckBox.Create(AOwner: TComponent);
begin
  inherited;
  FAutoSize := True;
  FAnimations := True;
  FTextWidth := -1;
  FAccentColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  // Disabled colors come from the palette, not from FMX's DisabledOpacity.
  DisabledOpacity := 1;
  SetSize(WinUICheckBoxMinWidth, WinUICheckBoxHeight);
end;

destructor TCWSFMXCheckBox.Destroy;
begin
  FTimer.Free;
  FBox.Free;
  inherited;
end;

procedure TCWSFMXCheckBox.MarkChanged(const AAnimate: Boolean);
var
  Target: Single;
begin
  if FState = ccsChecked then
    Target := 1
  else
    Target := 0;
  // Only the draw-on is animated: on WinUI Gallery the mark vanishes with the
  // fill when the box is cleared (measured: gone within one frame).
  if not AAnimate or (Target = 0) or (csDesigning in ComponentState) or
    (csLoading in ComponentState) then
  begin
    FMarkFrom := Target;
    FMarkTo := Target;
  end
  else if Target <> FMarkTo then
  begin
    FMarkFrom := MarkProgress;
    FMarkTo := Target;
    FMarkStart := TCWSFMXAnimator.NowMs;
    if FTimer = nil then
    begin
      FTimer := TCWSFMXAnimationTimer.Create(Self);
      FTimer.OnTimer := TimerTick;
    end;
    FTimer.Enabled := True;
  end;
  Repaint;
end;

function TCWSFMXCheckBox.MarkProgress: Single;
var
  T: Single;
begin
  if FMarkFrom = FMarkTo then
    Exit(FMarkTo);
  // Int64, not UInt64: the difference of two tick counts in an unsigned
  // expression is computed in Single, where numbers of this size are 32 ms
  // apart, so the animation would stand still for half a second.
  T := (TCWSFMXAnimator.NowMs - FMarkStart) / WinUICheckBoxMarkAnimationMs;
  if T >= 1 then
  begin
    FMarkFrom := FMarkTo;
    Exit(FMarkTo);
  end;
  // The draw-on of the AnimatedIcon eases in and out; the control points are
  // fitted to frames sampled from WinUI Gallery.
  T := CubicBezier(0.55, 0, 0.3, 1, EnsureRange(T, 0, 1));
  Result := FMarkFrom + (FMarkTo - FMarkFrom) * T;
end;

procedure TCWSFMXCheckBox.TimerTick(Sender: TObject);
begin
  if MarkProgress = FMarkTo then
    FTimer.Enabled := False;
  Repaint;
end;

/// <summary>Position of the point of ALine closest to APoint, as a distance
/// from AStart along the two segments AStart - AVertex - AEnd.</summary>
function MarkArcPos(const APoint, AStart, AVertex, AEnd: TPointF;
  const ALen1: Single): Single;

  procedure Project(const A, B: TPointF; const ABase: Single;
    var ABest, ABestPos: Single);
  var
    D: TPointF;
    Len, T: Single;
    Q: TPointF;
  begin
    D := B - A;
    Len := D.Length;
    if Len <= 0 then
      Exit;
    T := EnsureRange(((APoint.X - A.X) * D.X + (APoint.Y - A.Y) * D.Y) / (Len * Len), 0, 1);
    Q := A + D * T;
    if Q.Distance(APoint) < ABest then
    begin
      ABest := Q.Distance(APoint);
      ABestPos := ABase + Len * T;
    end;
  end;

var
  Best, BestPos: Single;
begin
  Best := MaxSingle;
  BestPos := 0;
  Project(AStart, AVertex, 0, Best, BestPos);
  Project(AVertex, AEnd, ALen1, Best, BestPos);
  Result := BestPos;
end;

procedure TCWSFMXCheckBox.PaintCheckMark(const ABox: TRectF; const AColor: TAlphaColor;
  const AProgress: Single);
var
  P1, P2, P3, P: TPointF;
  L1, L2, Want, Reveal: Single;
  Path: TPathData;
  I: Integer;
  Px: TRectF;
begin
  if AProgress <= 0 then
    Exit;
  P1 := TPointF.Create(ABox.Left + WinUICheckBoxMarkStartX, ABox.Top + WinUICheckBoxMarkStartY);
  P2 := TPointF.Create(ABox.Left + WinUICheckBoxMarkVertexX, ABox.Top + WinUICheckBoxMarkVertexY);
  P3 := TPointF.Create(ABox.Left + WinUICheckBoxMarkEndX, ABox.Top + WinUICheckBoxMarkEndY);
  L1 := P1.Distance(P2);
  L2 := P2.Distance(P3);
  Want := (L1 + L2) * EnsureRange(AProgress, 0, 1);
  if IsPixelAligned(Canvas, Size.Size) and
    (Abs(ABox.Left - Round(ABox.Left)) < 0.001) and (Abs(ABox.Top - Round(ABox.Top)) < 0.001) then
  begin
    // The pixels of WinUI Gallery, as the glyph colour over the fill with the
    // measured coverage. The draw-on uncovers them along the path, one pixel
    // at a time, the way the AnimatedIcon wipes its mask - so the animation
    // ends exactly on the Gallery pixels, with no jump in the last frame.
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := AColor;
    for I := Low(WinUICheckBoxMarkPixels) to High(WinUICheckBoxMarkPixels) do
    begin
      // The wipe runs 1.5 px past the end of the path, so that at the end of
      // the animation every pixel of the table is fully there.
      Reveal := EnsureRange((L1 + L2 + 1.5) * EnsureRange(AProgress, 0, 1) + 0.5 - MarkArcPos(
        TPointF.Create(ABox.Left + WinUICheckBoxMarkPixels[I].X + 0.5,
        ABox.Top + WinUICheckBoxMarkPixels[I].Y + 0.5), P1, P2, P3, L1), 0, 1);
      if Reveal <= 0 then
        Continue;
      Px := TRectF.Create(ABox.Left + WinUICheckBoxMarkPixels[I].X,
        ABox.Top + WinUICheckBoxMarkPixels[I].Y, 0, 0);
      Px.Width := 1;
      Px.Height := 1;
      Canvas.FillRect(Px, 0, 0, [],
        AbsoluteOpacity * WinUICheckBoxMarkPixels[I].Coverage * Reveal);
    end;
    Exit;
  end;
  Path := TPathData.Create;
  try
    Path.MoveTo(P1);
    if Want <= L1 then
    begin
      P := P1 + (P2 - P1) * (Want / L1);
      Path.LineTo(P);
    end
    else
    begin
      Path.LineTo(P2);
      P := P2 + (P3 - P2) * ((Want - L1) / L2);
      Path.LineTo(P);
    end;
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := AColor;
    Canvas.Stroke.Thickness := WinUICheckBoxMarkThickness;
    Canvas.Stroke.Cap := TStrokeCap.Flat;
    Canvas.Stroke.Join := TStrokeJoin.Round;
    Canvas.DrawPath(Path, AbsoluteOpacity);
  finally
    Path.Free;
  end;
end;

procedure TCWSFMXCheckBox.PaintDash(const ABox: TRectF; const AColor: TAlphaColor);
var
  R: TRectF;
begin
  R := TRectF.Create(ABox.CenterPoint.X - WinUICheckBoxDashWidth / 2,
    ABox.Top + WinUICheckBoxDashTop,
    ABox.CenterPoint.X + WinUICheckBoxDashWidth / 2,
    ABox.Top + WinUICheckBoxDashTop + WinUICheckBoxDashHeight);
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := AColor;
  Canvas.FillRect(R, 0, 0, [], AbsoluteOpacity);
end;

procedure TCWSFMXCheckBox.Loaded;
begin
  inherited;
  MarkChanged(False);
  if FAutoSize then
    AdjustSize;
end;

procedure TCWSFMXCheckBox.SetName(const NewName: TComponentName);
var
  Old: string;
begin
  Old := Name;
  inherited;
  // A new component on the form shows its name, like the FMX controls do.
  if (csDesigning in ComponentState) and (FText = Old) and (FText <> Name) then
    Text := Name;
end;

procedure TCWSFMXCheckBox.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    FTextWidth := -1;
    if FAutoSize then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXCheckBox.SetState(const Value: TCWSFMXCheckState);
begin
  if FState <> Value then
  begin
    FState := Value;
    MarkChanged(FAnimations and not (csLoading in ComponentState));
    Repaint;
    if not (csLoading in ComponentState) then
      DoChange;
  end;
end;

function TCWSFMXCheckBox.GetChecked: Boolean;
begin
  Result := FState = ccsChecked;
end;

procedure TCWSFMXCheckBox.SetChecked(const Value: Boolean);
begin
  if Value then
    State := ccsChecked
  else
    State := ccsUnchecked;
end;

procedure TCWSFMXCheckBox.SetAllowGrayed(const Value: Boolean);
begin
  if FAllowGrayed <> Value then
  begin
    FAllowGrayed := Value;
    if not FAllowGrayed and (FState = ccsGrayed) then
      State := ccsUnchecked;
  end;
end;

procedure TCWSFMXCheckBox.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    if FAutoSize then
      AdjustSize;
  end;
end;

procedure TCWSFMXCheckBox.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    FPaletteValid := False;
    Repaint;
  end;
end;

procedure TCWSFMXCheckBox.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    Repaint;
  end;
end;

function TCWSFMXCheckBox.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    // AccentColor replaces the accent of the form for this control alone.
    if TAlphaColorRec(FAccentColor).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark,
        TCWSFMXAccentColors.FromColor(FAccentColor));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXCheckBox.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXCheckBox.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCheckBox.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXCheckBox.TextWidth: Single;
begin
  if FTextWidth < 0 then
    FTextWidth := MeasureWinUIText(FText, WinUITextFontFamily, WinUICheckBoxFontSize,
      TFontWeight.Regular);
  Result := FTextWidth;
end;

function TCWSFMXCheckBox.DesiredSize: TSizeF;
begin
  Result.Width := WinUICheckBoxSize + WinUICheckBoxPaddingLeft + Ceil(TextWidth);
  Result.Width := Max(Result.Width, WinUICheckBoxMinWidth);
  Result.Height := WinUICheckBoxHeight;
end;

procedure TCWSFMXCheckBox.AdjustSize;
var
  S: TSizeF;
begin
  S := DesiredSize;
  case Align of
    TAlignLayout.None, TAlignLayout.Center, TAlignLayout.Scale, TAlignLayout.Fit:
      SetSize(S.Width, S.Height);
    TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop, TAlignLayout.MostBottom,
    TAlignLayout.HorzCenter:
      Height := S.Height;
    TAlignLayout.Left, TAlignLayout.Right, TAlignLayout.MostLeft, TAlignLayout.MostRight,
    TAlignLayout.VertCenter:
      Width := S.Width;
  end;
end;

function TCWSFMXCheckBox.VisualState: TCWSFMXCheckBoxVisualState;
begin
  if not AbsoluteEnabled then
    Result := cbxDisabled
  else if (FDown and IsMouseOver) or FKeyDown then
    Result := cbxPressed
  else if IsMouseOver or FDown then
    Result := cbxPointerOver
  else
    Result := cbxNormal;
end;

function TCWSFMXCheckBox.BoxRect: TRectF;
var
  Top: Single;
begin
  Top := Round((Height - WinUICheckBoxSize) / 2);
  Result := TRectF.Create(0, Top, WinUICheckBoxSize, Top + WinUICheckBoxSize);
end;

procedure TCWSFMXCheckBox.BoxColors(const AState: TCWSFMXCheckBoxVisualState;
  out AFill, AStroke: TAlphaColor);
var
  Pal: TCWSFMXPalette;
begin
  Pal := Palette;
  if FState = ccsUnchecked then
  begin
    case AState of
      cbxPointerOver:
        begin
          AFill := Pal.ControlAltFillTertiary;
          AStroke := Pal.ControlStrongStrokeDefault;
        end;
      cbxPressed:
        begin
          AFill := Pal.ControlAltFillQuarternary;
          AStroke := Pal.ControlStrongStrokeDisabled;
        end;
      cbxDisabled:
        begin
          AFill := Pal.ControlAltFillDisabled;
          AStroke := Pal.ControlStrongStrokeDisabled;
        end;
    else
      AFill := Pal.ControlAltFillSecondary;
      AStroke := Pal.ControlStrongStrokeDefault;
    end;
  end
  else
  begin
    // Checked and indeterminate share the accent fills; the stroke has the
    // same color as the fill (CheckBoxCheckBackgroundStrokeChecked).
    case AState of
      cbxPointerOver: AFill := Pal.AccentFillSecondary;
      cbxPressed: AFill := Pal.AccentFillTertiary;
      cbxDisabled: AFill := Pal.AccentFillDisabled;
    else
      AFill := Pal.AccentFillDefault;
    end;
    if AState = cbxDisabled then
      AStroke := Pal.ControlStrongStrokeDisabled
    else
      AStroke := AFill;
  end;
end;

function TCWSFMXCheckBox.GlyphColor(const AState: TCWSFMXCheckBoxVisualState): TAlphaColor;
var
  Pal: TCWSFMXPalette;
begin
  Pal := Palette;
  case AState of
    cbxPressed: Result := Pal.TextOnAccentFillSecondary;
    cbxDisabled: Result := Pal.TextOnAccentFillDisabled;
  else
    Result := Pal.TextOnAccentFillPrimary;
  end;
end;

function TCWSFMXCheckBox.TextColorOf(const AState: TCWSFMXCheckBoxVisualState): TAlphaColor;
begin
  if AState = cbxDisabled then
    Result := Palette.TextFillDisabled
  else if TAlphaColorRec(FTextColor).A > 0 then
    Result := FTextColor
  else
    Result := Palette.TextFillPrimary;
end;

function TCWSFMXCheckBox.DoGetUpdateRect: TRectF;
begin
  // Room for the focus rectangle outside the bounds.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUICheckBoxFocusMarginX + 1, WinUICheckBoxFocusMarginY + 1);
end;

procedure TCWSFMXCheckBox.Paint;
var
  Pal: TCWSFMXPalette;
  St: TCWSFMXCheckBoxVisualState;
  Fill, Stroke: TAlphaColor;
  Box, TextR, FocusR: TRectF;
begin
  Pal := Palette;
  St := VisualState;
  BoxColors(St, Fill, Stroke);
  Box := BoxRect;

  if IsPixelAligned(Canvas, Size.Size) and (Abs(Box.Top - Round(Box.Top)) < 0.001) then
    // 100 % scale on whole pixels: the exact WinUI pixels.
    DrawPixelRoundRect(Canvas, FBox, Box.TopLeft, WinUICheckBoxSize, WinUICheckBoxSize,
      Fill, Stroke, WinUICheckBoxCornerOuter, WinUICheckBoxCornerInner, AbsoluteOpacity)
  else
    DrawRoundRectBorder(Canvas, Box, TCWSFMXCornerRadii.Uniform(WinUICheckBoxRenderRadius),
      TRectF.Create(WinUICheckBoxBorderWidth, WinUICheckBoxBorderWidth, WinUICheckBoxBorderWidth,
      WinUICheckBoxBorderWidth), Fill, Stroke, AbsoluteOpacity);

  // The marks of the WinUI AnimatedIcon: the check draws itself on, the
  // indeterminate bar appears at once.
  if FState = ccsGrayed then
    PaintDash(Box, GlyphColor(St))
  else
    PaintCheckMark(Box, GlyphColor(St), MarkProgress);

  // Text: the content presenter sits at Padding 8,5 and keeps the line box of
  // the WinUI body text (VerticalContentAlignment Top).
  if FText <> '' then
  begin
    TextR := TRectF.Create(Box.Right + WinUICheckBoxPaddingLeft, WinUICheckBoxPaddingTop,
      Width, WinUICheckBoxPaddingTop + WinUICheckBoxTextHeight);
    DrawWinUIText(Canvas, TextR, FText, WinUITextFontFamily, WinUICheckBoxFontSize,
      TFontWeight.Regular, TextColorOf(St), AbsoluteOpacity, TTextAlign.Leading,
      TTextAlign.Center);
  end;

  // Keyboard focus visual: 2 px outer + 1 px inner ring, 7 x 3 px outside.
  if IsFocused and FFocusVisual then
  begin
    FocusR := LocalRect;
    FocusR.Inflate(WinUICheckBoxFocusMarginX, WinUICheckBoxFocusMarginY);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUICheckBoxCornerRadius +
      WinUICheckBoxFocusMarginY), TRectF.Create(WinUIFocusStrokeOuterThickness,
      WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness),
      TAlphaColors.Null, Pal.FocusStrokeOuter, AbsoluteOpacity);
    FocusR.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUICheckBoxCornerRadius +
      WinUICheckBoxFocusMarginY - WinUIFocusStrokeOuterThickness),
      TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
      WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness), TAlphaColors.Null,
      Pal.FocusStrokeInner, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXCheckBox.Toggle;
begin
  case FState of
    ccsUnchecked: State := ccsChecked;
    ccsChecked:
      if FAllowGrayed then
        State := ccsGrayed
      else
        State := ccsUnchecked;
  else
    State := ccsUnchecked;
  end;
end;

procedure TCWSFMXCheckBox.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSFMXCheckBox.DblClick;
begin
  inherited;
  { Without this the box would keep its state on every other click of someone
    clicking fast: FMX sends DblClick instead of Click for the second one. }
  Click;
end;

procedure TCWSFMXCheckBox.Click;
begin
  Toggle;
  inherited;
end;

procedure TCWSFMXCheckBox.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  // The release of a double click never came: see TCWSFMXButton.MouseDown.
  if DoubleClick then
    inherited MouseUp(Button, Shift, X, Y);
  // Focus taken with the pointer: no focus rectangle (WinUI FocusState.Pointer).
  FPointerFocus := True;
  FFocusVisual := False;
  // FDown before inherited: FMX may set the focus inside it, and focus taken
  // while the pointer is down must not show the focus rectangle.
  if Button = TMouseButton.mbLeft then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  Repaint;
end;

procedure TCWSFMXCheckBox.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FDown then
    Repaint;
end;

procedure TCWSFMXCheckBox.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FDown := False;
  Repaint;
  inherited;
end;

procedure TCWSFMXCheckBox.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  // FMX on Windows delivers Space as Key 0 with KeyChar ' ' (WM_CHAR).
  if ((Key = vkSpace) or (KeyChar = ' ')) and not FKeyDown then
  begin
    FKeyDown := True;
    FFocusVisual := True;
    Repaint;
    Key := 0;
    KeyChar := #0;
  end;
end;

procedure TCWSFMXCheckBox.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if ((Key = vkSpace) or (KeyChar = ' ')) and FKeyDown then
  begin
    FKeyDown := False;
    KeyChar := #0;
    Repaint;
    Key := 0;
    Click;
  end;
end;

procedure TCWSFMXCheckBox.DoMouseEnter;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXCheckBox.DoMouseLeave;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXCheckBox.DoEnter;
begin
  inherited;
  // FMX may set the focus around MouseDown in either order: focus gained while
  // the pointer is down is pointer focus, which shows no focus rectangle.
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXCheckBox.DoDeactivate;
begin
  // FMX calls DoExit here and DoEnter from DoActivate: not a new focus.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXCheckBox.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXCheckBox.DoExit;
begin
  inherited;
  FFocusVisual := False;
  FKeyDown := False;
  Repaint;
end;

procedure TCWSFMXCheckBox.EnabledChanged;
begin
  inherited;
  FDown := False;
  FKeyDown := False;
  Repaint;
end;

end.
