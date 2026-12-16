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

unit CWSFMX.WinUI.Slider;

{ TCWSFMXSlider - WinUI 3 Slider for FMX (no styles, no Skia).

  Follows DefaultSliderStyle of microsoft-ui-xaml (controls/dev/CommonStyles/
  Slider_themeresources.xaml):

  - the slider area is 32 px across (SliderHorizontalHeight): 14 px, a 4 px
    track with 2 px corners, 14 px;
  - the thumb is an 18 px box whose border reaches 2 px out (a 22 px disc,
    corner radius 10) in ControlSolidFillDefault with the 1 px
    ControlElevationBorderBrush ring, and a 12 px accent dot scaled to 0.86
    at rest, 1.167 under the pointer and while disabled, 0.71 while pressed
    (ControlFast / ControlNormal animation, ControlFastOutSlowInKeySpline);
  - the header sits above with a 4 px gap (SliderTopHeaderMargin);
  - tick marks: 4 px outside the track, 4 px long (SliderOutsideTickBar), or
    inside the track (inline, ControlFillInputActive).

  Measured on WinUI Gallery 3.0.4 at 100 %: the 22 px disc and the track are
  centred on whole pixels, the thumb centre is rounded to a whole pixel (layout
  rounding), the header line is 19 px.

  Colors come from the palette of the TCWSFMXFormWinUI form (or the system
  theme on other forms):

  - track: ControlStrongFillDefault, disabled ControlStrongFillDisabled;
  - the value part of the track and the dot: AccentFillDefault / Secondary
    (pointer over) / Tertiary (pressed) / Disabled;
  - header: TextFillPrimary, disabled TextFillDisabled.

  USAGE

  Drop the slider from the CWStudio_Buttons palette page on a form, set
  Minimum, Maximum, Value and write the OnChange handler. In code:

    S := TCWSFMXSlider.Create(Self);
    S.Parent := Self;
    S.Header := 'Volume';
    S.Maximum := 100;
    S.Value := 40;
    S.OnChange := VolumeChange;

  Pressing anywhere on the slider moves the thumb there and drags it. The
  arrow keys change the value by SmallChange, Page Up / Page Down by
  LargeChange, Home / End go to Minimum / Maximum. Values set by the user snap
  to StepFrequency (or to the ticks with SnapsTo = sstTicks). }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator;

const
  // Slider_themeresources.xaml
  WinUISliderAreaSize = 32;            // SliderHorizontalHeight / SliderVerticalWidth
  WinUISliderPreContentMargin = 14;    // SliderPreContentMargin
  WinUISliderPostContentMargin = 14;   // SliderPostContentMargin
  WinUISliderTrackSize = 4;            // SliderTrackThemeHeight
  WinUISliderTrackRadius = 2;          // SliderTrackCornerRadius
  WinUISliderThumbSize = 18;           // SliderHorizontalThumbWidth / Height
  WinUISliderThumbOuterMargin = 2;     // Border Margin -2 of the thumb template
  WinUISliderThumbRadius = 10;         // SliderThumbCornerRadius
  WinUISliderInnerThumbSize = 12;      // SliderInnerThumbWidth / Height
  WinUISliderScaleNormal = 0.86;       // the dot at rest
  WinUISliderScalePointerOver = 1.167;
  WinUISliderScalePressed = 0.71;
  WinUISliderScaleDisabled = 1.167;
  WinUISliderTickLength = 4;           // SliderOutsideTickBarThemeHeight
  WinUISliderTickGap = 4;              // TopTickBar Margin 0,0,0,4 / BottomTickBar 0,4,0,0
  WinUISliderTickWidth = 1;
  WinUISliderHeaderGap = 4;            // SliderTopHeaderMargin 0,0,0,4
  WinUISliderHeaderLineHeight = 19;    // measured on Gallery (TextBlock, 14 px)
  WinUISliderFocusMargin = 7;          // FocusVisualMargin -7,0,-7,0
  WinUISliderDefaultLength = 200;      // the width of the Gallery samples

type
  TCWSFMXSliderOrientation = (soHorizontal, soVertical);
  /// <summary>Where the tick marks go (TickPlacement of WinUI).</summary>
  TCWSFMXSliderTickPlacement = (stpNone, stpTopLeft, stpBottomRight, stpOutside, stpInline);
  /// <summary>What a value set by the user snaps to (SnapsTo of WinUI).</summary>
  TCWSFMXSliderSnapsTo = (sstStepValues, sstTicks);
  TCWSFMXSliderVisualState = (svNormal, svPointerOver, svPressed, svDisabled);

  /// <summary>WinUI 3 Slider.</summary>
  TCWSFMXSlider = class(TControl, ICWSFMXPaletteClient)
  private
    FValue: Double;
    FMinimum: Double;
    FMaximum: Double;
    FStepFrequency: Double;
    FSmallChange: Double;
    FLargeChange: Double;
    FTickFrequency: Double;
    FTickPlacement: TCWSFMXSliderTickPlacement;
    FSnapsTo: TCWSFMXSliderSnapsTo;
    FOrientation: TCWSFMXSliderOrientation;
    FDirectionReversed: Boolean;
    FHeader: string;
    FAutoSize: Boolean;
    FAnimations: Boolean;
    FAccentColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FOnChange: TNotifyEvent;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    { The dot: scale animation. }
    FScaleFrom: Single;
    FScaleTo: Single;
    FScaleStart: Double;
    FScaleMs: Integer;
    FScaleValid: Boolean;
    FTimer: TCWSFMXAnimationTimer;
    procedure SetValue(const AValue: Double);
    procedure SetMinimum(const AValue: Double);
    procedure SetMaximum(const AValue: Double);
    procedure SetStepFrequency(const AValue: Double);
    procedure SetTickFrequency(const AValue: Double);
    procedure SetTickPlacement(const AValue: TCWSFMXSliderTickPlacement);
    procedure SetOrientation(const AValue: TCWSFMXSliderOrientation);
    procedure SetDirectionReversed(const AValue: Boolean);
    procedure SetHeader(const AValue: string);
    procedure SetAutoSize(const AValue: Boolean);
    procedure SetAccentColor(const AValue: TAlphaColor);
    procedure SetTextColor(const AValue: TAlphaColor);
    function IsMaximumStored: Boolean;
    function IsMinimumStored: Boolean;
    function IsValueStored: Boolean;
    function IsStepStored: Boolean;
    function IsSmallChangeStored: Boolean;
    function IsLargeChangeStored: Boolean;
    function IsTickFrequencyStored: Boolean;
    function GetPalette: TCWSFMXPalette;
    procedure StartTimer;
    procedure TimerTick(Sender: TObject);
    /// <summary>Scale of the dot in AState and the time WinUI takes to get there.</summary>
    procedure StateScale(const AState: TCWSFMXSliderVisualState; out AScale: Single;
      out ADurationMs: Integer);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>Height of the header with its gap, 0 without a header.</summary>
    function HeaderHeight: Single;
    /// <summary>The 32 px slider area under the header.</summary>
    function AreaRect: TRectF;
    /// <summary>The whole track.</summary>
    function TrackRect: TRectF;
    /// <summary>Length the thumb centre travels along (the track minus the thumb).</summary>
    function TravelLength: Single;
    /// <summary>Position of the value on the travel, 0 = start, 1 = end, in
    /// the direction of the track (left to right, bottom to top; reversed with
    /// IsDirectionReversed).</summary>
    function ValueFraction(const AValue: Double): Single;
    /// <summary>Centre of the thumb for AValue, on a whole pixel.</summary>
    function ThumbCenter(const AValue: Double): TPointF;
    /// <summary>The value under a point of the control.</summary>
    function ValueAt(const APoint: TPointF): Double;
    /// <summary>The value part of the track (from the start to the thumb).</summary>
    function ValueTrackRect: TRectF;
    /// <summary>Current scale of the dot.</summary>
    function DotScale: Single;
    /// <summary>Starts the dot animation towards the current visual state.</summary>
    procedure StateChanged(const AAnimate: Boolean = True);
    procedure PaintTicks(const AColor: TAlphaColor);
    procedure PaintThumb(const ACenter: TPointF; const ADotColor: TAlphaColor);
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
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
    /// <summary>AValue snapped to the steps (or ticks) and kept in range.</summary>
    function SnapValue(const AValue: Double): Double;
    /// <summary>Size WinUI gives the slider across its track (the length is
    /// the application's).</summary>
    function DesiredThickness: Single;
    /// <summary>Sets Height (Width when vertical) to DesiredThickness.</summary>
    procedure AdjustSize;
    function VisualState: TCWSFMXSliderVisualState;
    property Palette: TCWSFMXPalette read GetPalette;
    property FocusVisual: Boolean read FFocusVisual;
  published
    /// <summary>Lowest value (Minimum of WinUI).</summary>
    property Minimum: Double read FMinimum write SetMinimum stored IsMinimumStored;
    /// <summary>Highest value (Maximum of WinUI), default 100.</summary>
    property Maximum: Double read FMaximum write SetMaximum stored IsMaximumStored nodefault;
    /// <summary>Current value, kept between Minimum and Maximum.</summary>
    property Value: Double read FValue write SetValue stored IsValueStored;
    /// <summary>The values the user can pick are Minimum + n * StepFrequency
    /// (default 1; 0 = any value).</summary>
    property StepFrequency: Double read FStepFrequency write SetStepFrequency stored IsStepStored nodefault;
    /// <summary>Change of an arrow key (default 1).</summary>
    property SmallChange: Double read FSmallChange write FSmallChange stored IsSmallChangeStored nodefault;
    /// <summary>Change of Page Up / Page Down (default 10).</summary>
    property LargeChange: Double read FLargeChange write FLargeChange stored IsLargeChangeStored nodefault;
    /// <summary>Distance between tick marks in value units; 0 (default) shows none.</summary>
    property TickFrequency: Double read FTickFrequency write SetTickFrequency stored IsTickFrequencyStored;
    /// <summary>Where the tick marks are drawn (default inline, inside the track).</summary>
    property TickPlacement: TCWSFMXSliderTickPlacement read FTickPlacement write SetTickPlacement
      default stpInline;
    /// <summary>Values set by the user snap to StepFrequency or to the ticks.</summary>
    property SnapsTo: TCWSFMXSliderSnapsTo read FSnapsTo write FSnapsTo default sstStepValues;
    property Orientation: TCWSFMXSliderOrientation read FOrientation write SetOrientation
      default soHorizontal;
    /// <summary>Minimum on the right (horizontal) or at the top (vertical).</summary>
    property IsDirectionReversed: Boolean read FDirectionReversed write SetDirectionReversed
      default False;
    /// <summary>Text above the slider (Header of WinUI); empty hides it.</summary>
    property Header: string read FHeader write SetHeader;
    /// <summary>Height (Width when vertical) follows the header and the slider area.</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>The dot of the thumb grows and shrinks over time.</summary>
    property Animations: Boolean read FAnimations write FAnimations default True;
    /// <summary>Accent of this slider only; Null (default) takes the accent of the form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor default TAlphaColors.Null;
    /// <summary>Color of the header; Null (default) takes TextFillPrimary.
    /// The disabled state keeps the WinUI token.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor default TAlphaColors.Null;
    /// <summary>Fires when Value changes (ValueChanged of WinUI).</summary>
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

const
  DefaultMaximum = 100;
  DefaultStep = 1;
  DefaultSmallChange = 1;
  DefaultLargeChange = 10;
  Epsilon = 1E-9;

{ TCWSFMXSlider }

constructor TCWSFMXSlider.Create(AOwner: TComponent);
begin
  inherited;
  // The drag goes on outside the control and ends where the button is released.
  AutoCapture := True;
  FMaximum := DefaultMaximum;
  FStepFrequency := DefaultStep;
  FSmallChange := DefaultSmallChange;
  FLargeChange := DefaultLargeChange;
  FTickPlacement := stpInline;
  FAutoSize := True;
  FAnimations := True;
  FAccentColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  // Disabled colors come from the palette, not from FMX's DisabledOpacity.
  DisabledOpacity := 1;
  SetSize(WinUISliderDefaultLength, WinUISliderAreaSize);
end;

destructor TCWSFMXSlider.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TCWSFMXSlider.Loaded;
begin
  inherited;
  // Minimum, Maximum and Value may stream in any order.
  if FMaximum < FMinimum then
    FMaximum := FMinimum;
  FValue := EnsureRange(FValue, FMinimum, FMaximum);
  StateChanged(False);
  if FAutoSize then
    AdjustSize;
end;

function TCWSFMXSlider.IsMinimumStored: Boolean;
begin
  Result := FMinimum <> 0;
end;

function TCWSFMXSlider.IsMaximumStored: Boolean;
begin
  Result := FMaximum <> DefaultMaximum;
end;

function TCWSFMXSlider.IsValueStored: Boolean;
begin
  Result := FValue <> 0;
end;

function TCWSFMXSlider.IsStepStored: Boolean;
begin
  Result := FStepFrequency <> DefaultStep;
end;

function TCWSFMXSlider.IsSmallChangeStored: Boolean;
begin
  Result := FSmallChange <> DefaultSmallChange;
end;

function TCWSFMXSlider.IsLargeChangeStored: Boolean;
begin
  Result := FLargeChange <> DefaultLargeChange;
end;

function TCWSFMXSlider.IsTickFrequencyStored: Boolean;
begin
  Result := FTickFrequency <> 0;
end;

procedure TCWSFMXSlider.SetValue(const AValue: Double);
var
  V: Double;
begin
  if csLoading in ComponentState then
    V := AValue
  else
    V := EnsureRange(AValue, FMinimum, FMaximum);
  if SameValue(V, FValue, Epsilon) then
    Exit;
  FValue := V;
  Repaint;
  if not (csLoading in ComponentState) then
    DoChange;
end;

procedure TCWSFMXSlider.SetMinimum(const AValue: Double);
begin
  if FMinimum = AValue then
    Exit;
  FMinimum := AValue;
  if csLoading in ComponentState then
    Exit;
  if FMaximum < FMinimum then
    FMaximum := FMinimum;
  if FValue < FMinimum then
    Value := FMinimum
  else
    Repaint;
end;

procedure TCWSFMXSlider.SetMaximum(const AValue: Double);
begin
  if FMaximum = AValue then
    Exit;
  FMaximum := AValue;
  if csLoading in ComponentState then
    Exit;
  if FMinimum > FMaximum then
    FMinimum := FMaximum;
  if FValue > FMaximum then
    Value := FMaximum
  else
    Repaint;
end;

procedure TCWSFMXSlider.SetStepFrequency(const AValue: Double);
begin
  FStepFrequency := Max(0, AValue);
end;

procedure TCWSFMXSlider.SetTickFrequency(const AValue: Double);
begin
  if FTickFrequency <> AValue then
  begin
    FTickFrequency := Max(0, AValue);
    Repaint;
  end;
end;

procedure TCWSFMXSlider.SetTickPlacement(const AValue: TCWSFMXSliderTickPlacement);
begin
  if FTickPlacement <> AValue then
  begin
    FTickPlacement := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSlider.SetOrientation(const AValue: TCWSFMXSliderOrientation);
var
  W: Single;
begin
  if FOrientation = AValue then
    Exit;
  FOrientation := AValue;
  if not (csLoading in ComponentState) then
  begin
    // The length goes to the other side.
    W := Width;
    SetSize(Height, W);
    if FAutoSize then
      AdjustSize;
  end;
  Repaint;
end;

procedure TCWSFMXSlider.SetDirectionReversed(const AValue: Boolean);
begin
  if FDirectionReversed <> AValue then
  begin
    FDirectionReversed := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSlider.SetHeader(const AValue: string);
begin
  if FHeader <> AValue then
  begin
    FHeader := AValue;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXSlider.SetAutoSize(const AValue: Boolean);
begin
  if FAutoSize <> AValue then
  begin
    FAutoSize := AValue;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
  end;
end;

procedure TCWSFMXSlider.SetAccentColor(const AValue: TAlphaColor);
begin
  if FAccentColor <> AValue then
  begin
    FAccentColor := AValue;
    FPaletteValid := False;
    Repaint;
  end;
end;

procedure TCWSFMXSlider.SetTextColor(const AValue: TAlphaColor);
begin
  if FTextColor <> AValue then
  begin
    FTextColor := AValue;
    Repaint;
  end;
end;

function TCWSFMXSlider.GetPalette: TCWSFMXPalette;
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

procedure TCWSFMXSlider.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXSlider.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXSlider.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXSlider.HeaderHeight: Single;
begin
  if FHeader = '' then
    Result := 0
  else
    Result := WinUISliderHeaderLineHeight + WinUISliderHeaderGap;
end;

function TCWSFMXSlider.DesiredThickness: Single;
begin
  if FOrientation = soHorizontal then
    Result := HeaderHeight + WinUISliderAreaSize
  else
    Result := WinUISliderAreaSize;
end;

procedure TCWSFMXSlider.AdjustSize;
begin
  if FOrientation = soHorizontal then
  begin
    if not (Align in [TAlignLayout.Left, TAlignLayout.Right, TAlignLayout.MostLeft,
      TAlignLayout.MostRight, TAlignLayout.Client, TAlignLayout.Contents, TAlignLayout.VertCenter]) then
      Height := DesiredThickness;
  end
  else if not (Align in [TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop,
    TAlignLayout.MostBottom, TAlignLayout.Client, TAlignLayout.Contents, TAlignLayout.HorzCenter]) then
    // A header above a vertical slider may be wider than the slider area.
    Width := Max(WinUISliderAreaSize, Ceil(MeasureWinUIText(FHeader, WinUITextFontFamily,
      WinUIControlFontSize, TFontWeight.Regular)));
end;

function TCWSFMXSlider.AreaRect: TRectF;
begin
  if FOrientation = soHorizontal then
    Result := TRectF.Create(0, HeaderHeight, Width, HeaderHeight + WinUISliderAreaSize)
  else
    Result := TRectF.Create(0, HeaderHeight, WinUISliderAreaSize, Height);
end;

function TCWSFMXSlider.TrackRect: TRectF;
var
  A: TRectF;
begin
  A := AreaRect;
  if FOrientation = soHorizontal then
    Result := TRectF.Create(A.Left, A.Top + WinUISliderPreContentMargin, A.Right,
      A.Top + WinUISliderPreContentMargin + WinUISliderTrackSize)
  else
    Result := TRectF.Create(A.Left + WinUISliderPreContentMargin, A.Top,
      A.Left + WinUISliderPreContentMargin + WinUISliderTrackSize, A.Bottom);
end;

function TCWSFMXSlider.TravelLength: Single;
var
  T: TRectF;
begin
  T := TrackRect;
  if FOrientation = soHorizontal then
    Result := Max(0, T.Width - WinUISliderThumbSize)
  else
    Result := Max(0, T.Height - WinUISliderThumbSize);
end;

function TCWSFMXSlider.ValueFraction(const AValue: Double): Single;
begin
  if FMaximum - FMinimum <= Epsilon then
    Result := 0
  else
    Result := EnsureRange((AValue - FMinimum) / (FMaximum - FMinimum), 0, 1);
  if FDirectionReversed then
    Result := 1 - Result;
end;

function TCWSFMXSlider.ThumbCenter(const AValue: Double): TPointF;
var
  T: TRectF;
  F: Single;
begin
  T := TrackRect;
  F := ValueFraction(AValue);
  // Layout rounding: the thumb lands on whole pixels.
  if FOrientation = soHorizontal then
    Result := TPointF.Create(Round(T.Left + WinUISliderThumbSize / 2 + F * TravelLength),
      T.CenterPoint.Y)
  else
    Result := TPointF.Create(T.CenterPoint.X,
      Round(T.Bottom - WinUISliderThumbSize / 2 - F * TravelLength));
end;

function TCWSFMXSlider.ValueAt(const APoint: TPointF): Double;
var
  T: TRectF;
  F: Double;
begin
  T := TrackRect;
  if TravelLength <= 0 then
    F := 0
  else if FOrientation = soHorizontal then
    F := (APoint.X - T.Left - WinUISliderThumbSize / 2) / TravelLength
  else
    F := (T.Bottom - WinUISliderThumbSize / 2 - APoint.Y) / TravelLength;
  F := EnsureRange(F, 0, 1);
  if FDirectionReversed then
    F := 1 - F;
  Result := FMinimum + F * (FMaximum - FMinimum);
end;

function TCWSFMXSlider.SnapValue(const AValue: Double): Double;
var
  Step: Double;
begin
  if (FSnapsTo = sstTicks) and (FTickFrequency > 0) then
    Step := FTickFrequency
  else
    Step := FStepFrequency;
  Result := AValue;
  if Step > 0 then
  begin
    Result := FMinimum + Round((AValue - FMinimum) / Step) * Step;
    // The maximum is always reachable, also when the range is no multiple of the step.
    if (FMaximum - AValue < Step / 2) and (AValue > FMinimum) then
      Result := Max(Result, Min(FMaximum, AValue));
    if Abs(FMaximum - AValue) < Abs(Result - AValue) then
      Result := FMaximum;
  end;
  Result := EnsureRange(Result, FMinimum, FMaximum);
end;

function TCWSFMXSlider.ValueTrackRect: TRectF;
var
  T: TRectF;
  C: TPointF;
begin
  T := TrackRect;
  C := ThumbCenter(FValue);
  Result := T;
  if FOrientation = soHorizontal then
  begin
    if FDirectionReversed then
      Result.Left := C.X
    else
      Result.Right := C.X;
  end
  else if FDirectionReversed then
    Result.Bottom := C.Y
  else
    Result.Top := C.Y;
end;

function TCWSFMXSlider.VisualState: TCWSFMXSliderVisualState;
begin
  if not AbsoluteEnabled then
    Result := svDisabled
  else if FDown then
    Result := svPressed
  else if IsMouseOver then
    Result := svPointerOver
  else
    Result := svNormal;
end;

procedure TCWSFMXSlider.StateScale(const AState: TCWSFMXSliderVisualState; out AScale: Single;
  out ADurationMs: Integer);
begin
  case AState of
    svPointerOver:
      begin
        AScale := WinUISliderScalePointerOver;
        ADurationMs := WinUIControlNormalAnimationMs;
      end;
    svPressed:
      begin
        AScale := WinUISliderScalePressed;
        ADurationMs := WinUIControlNormalAnimationMs;
      end;
    svDisabled:
      begin
        AScale := WinUISliderScaleDisabled;
        ADurationMs := WinUIControlFastAnimationMs;
      end;
  else
    AScale := WinUISliderScaleNormal;
    ADurationMs := WinUIControlFastAnimationMs;
  end;
end;

function TCWSFMXSlider.DotScale: Single;
var
  T: Single;
begin
  if not FScaleValid or not FAnimations then
    Exit(FScaleTo);
  // Int64, not UInt64: see the tick trap in CWSFMX.WinUI.ToggleSwitch.
  T := (TCWSFMXAnimator.NowMs - FScaleStart) / Max(1, FScaleMs);
  if T >= 1 then
    Result := FScaleTo
  else
    // ControlFastOutSlowInKeySpline 0,0,0,1.
    Result := FScaleFrom + (FScaleTo - FScaleFrom) * CubicBezier(0, 0, 0, 1, EnsureRange(T, 0, 1));
end;

procedure TCWSFMXSlider.StateChanged(const AAnimate: Boolean);
var
  Target: Single;
  Ms: Integer;
begin
  StateScale(VisualState, Target, Ms);
  if not AAnimate or not FScaleValid or not FAnimations or (csDesigning in ComponentState) then
  begin
    FScaleFrom := Target;
    FScaleTo := Target;
  end
  else if Target <> FScaleTo then
  begin
    FScaleFrom := DotScale;
    FScaleTo := Target;
    FScaleMs := Ms;
    FScaleStart := TCWSFMXAnimator.NowMs;
    StartTimer;
  end;
  FScaleValid := True;
  Repaint;
end;

procedure TCWSFMXSlider.StartTimer;
begin
  if FTimer = nil then
  begin
    FTimer := TCWSFMXAnimationTimer.Create(Self);
    FTimer.OnTimer := TimerTick;
  end;
  FTimer.Enabled := True;
end;

procedure TCWSFMXSlider.TimerTick(Sender: TObject);
begin
  if TCWSFMXAnimator.NowMs - FScaleStart >= FScaleMs then
    FTimer.Enabled := False;
  Repaint;
end;

function TCWSFMXSlider.DoGetUpdateRect: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  // The focus visual reaches 7 px beyond the ends.
  Result.Inflate(WinUISliderFocusMargin + 1, WinUISliderFocusMargin + 1);
end;

procedure TCWSFMXSlider.PaintTicks(const AColor: TAlphaColor);
var
  T: TRectF;
  V: Double;
  C: TPointF;
  Bars: array of TRectF;
  R: TRectF;
  Count, I: Integer;

  procedure AddBars(const ACenter: TPointF);
  begin
    // A 1 px tick on the whole pixel to the right of (below) the centre.
    if FOrientation = soHorizontal then
    begin
      if FTickPlacement in [stpTopLeft, stpOutside] then
        Bars := Bars + [TRectF.Create(ACenter.X, T.Top - WinUISliderTickGap - WinUISliderTickLength,
          ACenter.X + WinUISliderTickWidth, T.Top - WinUISliderTickGap)];
      if FTickPlacement in [stpBottomRight, stpOutside] then
        Bars := Bars + [TRectF.Create(ACenter.X, T.Bottom + WinUISliderTickGap,
          ACenter.X + WinUISliderTickWidth, T.Bottom + WinUISliderTickGap + WinUISliderTickLength)];
      if FTickPlacement = stpInline then
        Bars := Bars + [TRectF.Create(ACenter.X, T.Top, ACenter.X + WinUISliderTickWidth, T.Bottom)];
    end
    else
    begin
      if FTickPlacement in [stpTopLeft, stpOutside] then
        Bars := Bars + [TRectF.Create(T.Left - WinUISliderTickGap - WinUISliderTickLength, ACenter.Y,
          T.Left - WinUISliderTickGap, ACenter.Y + WinUISliderTickWidth)];
      if FTickPlacement in [stpBottomRight, stpOutside] then
        Bars := Bars + [TRectF.Create(T.Right + WinUISliderTickGap, ACenter.Y,
          T.Right + WinUISliderTickGap + WinUISliderTickLength, ACenter.Y + WinUISliderTickWidth)];
      if FTickPlacement = stpInline then
        Bars := Bars + [TRectF.Create(T.Left, ACenter.Y, T.Right, ACenter.Y + WinUISliderTickWidth)];
    end;
  end;

begin
  if (FTickPlacement = stpNone) or (FTickFrequency <= 0) or (FMaximum - FMinimum <= Epsilon) then
    Exit;
  T := TrackRect;
  // Minimum + n * TickFrequency only: like the WinUI TickBar there is no extra
  // tick at Maximum (Gallery, -50..50: the last tick is 40).
  Count := 0;
  V := FMinimum;
  while (V <= FMaximum + Epsilon) and (Count < 1000) do
  begin
    C := ThumbCenter(V);
    AddBars(C);
    Inc(Count);
    V := FMinimum + Count * FTickFrequency;
  end;
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := AColor;
  for I := 0 to High(Bars) do
  begin
    R := Bars[I];
    Canvas.FillRect(R, 0, 0, AllCorners, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXSlider.PaintThumb(const ACenter: TPointF; const ADotColor: TAlphaColor);
var
  Pal: TCWSFMXPalette;
  Outer, Inner, Dot: TRectF;
  Path: TPathData;
  Half, R, D, H: Single;
  Edge, Body: TAlphaColor;
  P0, P1: TGradientPoint;
begin
  Pal := Palette;
  Half := WinUISliderThumbSize / 2 + WinUISliderThumbOuterMargin;
  // SliderThumbCornerRadius is 10, but Gallery renders the 22 px thumb as a
  // full circle (row 2 from the top is 12 px wide, a radius 10 corner gives
  // 14), so the radius is half the size.
  R := Half;
  Outer := TRectF.Create(ACenter.X - Half, ACenter.Y - Half, ACenter.X + Half, ACenter.Y + Half);
  Inner := Outer;
  Inner.Inflate(-WinUIElevationBorderWidth, -WinUIElevationBorderWidth);
  // The body inside the ring (Border BackgroundSizing InnerBorderEdge).
  FillRoundRect(Canvas, Inner, R - WinUIElevationBorderWidth,
    Pal.ControlSolidFillDefault, AbsoluteOpacity);
  // ControlElevationBorderBrush: ControlStrokeSecondary on the top edge in
  // the dark theme and on the bottom edge in the light one, over 3 px.
  Path := TPathData.Create;
  try
    AddRoundRect(Path, Outer, TCWSFMXCornerRadii.Uniform(R), True);
    AddRoundRect(Path, Inner, TCWSFMXCornerRadii.Uniform(R - WinUIElevationBorderWidth), False);
    H := Outer.Height;
    if Pal.IsDark then
    begin
      Edge := Pal.ControlStrokeSecondary;
      Body := Pal.ControlStrokeDefault;
    end
    else
    begin
      Edge := Pal.ControlStrokeDefault;
      Body := Pal.ControlStrokeSecondary;
    end;
    Canvas.Fill.Kind := TBrushKind.Gradient;
    Canvas.Fill.Gradient.Style := TGradientStyle.Linear;
    Canvas.Fill.Gradient.StartPosition.Point := TPointF.Create(0, 0);
    Canvas.Fill.Gradient.StopPosition.Point := TPointF.Create(0, 1);
    Canvas.Fill.Gradient.Points.Clear;
    P0 := TGradientPoint(Canvas.Fill.Gradient.Points.Add);
    P1 := TGradientPoint(Canvas.Fill.Gradient.Points.Add);
    if Pal.IsDark then
    begin
      // Secondary up to 1 px from the top, Default from 3 px on.
      P0.IntColor := Edge;
      P0.Offset := WinUIElevationBorderWidth / H;
      P1.IntColor := Body;
      P1.Offset := WinUIElevationHeight / H;
    end
    else
    begin
      P0.IntColor := Edge;
      P0.Offset := 1 - WinUIElevationHeight / H;
      P1.IntColor := Body;
      P1.Offset := 1 - WinUIElevationBorderWidth / H;
    end;
    Canvas.FillPath(Path, AbsoluteOpacity);
    Canvas.Fill.Kind := TBrushKind.Solid;
  finally
    Path.Free;
  end;
  // The accent dot.
  D := WinUISliderInnerThumbSize * DotScale;
  Dot := TRectF.Create(ACenter.X - D / 2, ACenter.Y - D / 2, ACenter.X + D / 2, ACenter.Y + D / 2);
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := ADotColor;
  Canvas.FillEllipse(Dot, AbsoluteOpacity);
end;

procedure TCWSFMXSlider.Paint;
var
  Pal: TCWSFMXPalette;
  St: TCWSFMXSliderVisualState;
  Track, ValueR, FocusR: TRectF;
  TrackColor, ValueColor, TickColor, TextColor: TAlphaColor;
  Target: Single;
  Ms: Integer;
begin
  Pal := Palette;
  St := VisualState;
  // A state change FMX did not report (EnabledChanged comes before
  // AbsoluteEnabled is updated): take it at once.
  StateScale(St, Target, Ms);
  if FScaleValid and (Target <> FScaleTo) and (St = svDisabled) then
  begin
    FScaleFrom := Target;
    FScaleTo := Target;
  end;

  case St of
    svPointerOver: ValueColor := Pal.AccentFillSecondary;
    svPressed: ValueColor := Pal.AccentFillTertiary;
    svDisabled: ValueColor := Pal.AccentFillDisabled;
  else
    ValueColor := Pal.AccentFillDefault;
  end;
  if St = svDisabled then
  begin
    TrackColor := Pal.ControlStrongFillDisabled;
    TickColor := Pal.ControlStrongFillDisabled;
    TextColor := Pal.TextFillDisabled;
  end
  else
  begin
    TrackColor := Pal.ControlStrongFillDefault;
    TickColor := Pal.ControlStrongFillDefault;
    if TAlphaColorRec(FTextColor).A > 0 then
      TextColor := FTextColor
    else
      TextColor := Pal.TextFillPrimary;
  end;

  if FHeader <> '' then
    DrawWinUIText(Canvas, TRectF.Create(0, 0, Width, WinUISliderHeaderLineHeight), FHeader,
      WinUITextFontFamily, WinUIControlFontSize, TFontWeight.Regular, TextColor, AbsoluteOpacity,
      TTextAlign.Leading, TTextAlign.Center);

  Track := TrackRect;
  FillRoundRect(Canvas, Track, WinUISliderTrackRadius, TrackColor, AbsoluteOpacity);
  ValueR := ValueTrackRect;
  if (ValueR.Width > 0) and (ValueR.Height > 0) then
    FillRoundRect(Canvas, ValueR, WinUISliderTrackRadius, ValueColor, AbsoluteOpacity);
  if FTickPlacement = stpInline then
    PaintTicks(Pal.ControlFillInputActive)
  else
    PaintTicks(TickColor);

  PaintThumb(ThumbCenter(FValue), ValueColor);

  // Keyboard focus visual around the slider area (FocusBorder).
  if IsFocused and FFocusVisual then
  begin
    FocusR := AreaRect;
    if FOrientation = soHorizontal then
      FocusR.Inflate(WinUISliderFocusMargin, 0)
    else
      FocusR.Inflate(WinUISliderFocusMargin, 0);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius),
      TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
      WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness), TAlphaColors.Null,
      Pal.FocusStrokeOuter, AbsoluteOpacity);
    FocusR.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(Max(0, WinUIControlCornerRadius -
      WinUIFocusStrokeOuterThickness)), TRectF.Create(WinUIFocusStrokeInnerThickness,
      WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness),
      TAlphaColors.Null, Pal.FocusStrokeInner, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXSlider.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSFMXSlider.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  // Focus taken with the pointer: no focus rectangle (WinUI FocusState.Pointer).
  FPointerFocus := True;
  FFocusVisual := False;
  if Button = TMouseButton.mbLeft then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  if Button = TMouseButton.mbLeft then
  begin
    // The thumb jumps to the pointer and follows it.
    Value := SnapValue(ValueAt(TPointF.Create(X, Y)));
    StateChanged(FAnimations);
  end;
end;

procedure TCWSFMXSlider.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FDown and not (ssLeft in Shift) then
  begin
    // The pointer left the window with the button held (FMX moves to
    // -9999, -9999): keep the drag, ignore the position.
    if MouseLeftButtonDown then
      Exit;
    // A release the control did not see (another window took the capture).
    FDown := False;
    StateChanged(FAnimations);
  end;
  if FDown then
    Value := SnapValue(ValueAt(TPointF.Create(X, Y)));
end;

procedure TCWSFMXSlider.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if FDown and (Button = TMouseButton.mbLeft) then
  begin
    FDown := False;
    StateChanged(FAnimations);
  end;
  inherited;
end;

procedure TCWSFMXSlider.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Step, Target: Double;
  Increase: Integer;
begin
  inherited;
  if Key = 0 then
    Exit;
  Increase := 0;
  Target := FValue;
  case Key of
    vkRight, vkUp:
      Increase := 1;
    vkLeft, vkDown:
      Increase := -1;
    vkPrior:
      Target := FValue + FLargeChange;
    vkNext:
      Target := FValue - FLargeChange;
    vkHome:
      Target := FMinimum;
    vkEnd:
      Target := FMaximum;
  else
    Exit;
  end;
  if Increase <> 0 then
  begin
    // The arrows follow the direction on screen (right and up go to the
    // maximum unless the direction is reversed).
    if FDirectionReversed then
      Increase := -Increase;
    Target := FValue + Increase * FSmallChange;
  end;
  Target := SnapValue(Target);
  if SameValue(Target, FValue, Epsilon) and (Key <> vkHome) and (Key <> vkEnd) then
  begin
    // A change smaller than the step: move by one step.
    if (FSnapsTo = sstTicks) and (FTickFrequency > 0) then
      Step := FTickFrequency
    else
      Step := FStepFrequency;
    if (Key = vkPrior) or ((Increase > 0) and not FDirectionReversed) or
      ((Increase < 0) and FDirectionReversed) then
      Target := SnapValue(FValue + Step)
    else
      Target := SnapValue(FValue - Step);
  end;
  FFocusVisual := True;
  Value := Target;
  Repaint;
  Key := 0;
end;

procedure TCWSFMXSlider.DoMouseEnter;
begin
  inherited;
  StateChanged(FAnimations);
end;

procedure TCWSFMXSlider.DoMouseLeave;
begin
  inherited;
  StateChanged(FAnimations);
end;

procedure TCWSFMXSlider.DoEnter;
begin
  inherited;
  // Focus gained while the pointer is down is pointer focus: no rectangle.
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXSlider.DoDeactivate;
begin
  // FMX calls DoExit here and DoEnter from DoActivate: not a new focus.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXSlider.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXSlider.DoExit;
begin
  inherited;
  FFocusVisual := False;
  Repaint;
end;

procedure TCWSFMXSlider.EnabledChanged;
begin
  inherited;
  FDown := False;
  StateChanged(False);
end;

end.
