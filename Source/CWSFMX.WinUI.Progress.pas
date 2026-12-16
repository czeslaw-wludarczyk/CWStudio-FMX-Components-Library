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

unit CWSFMX.WinUI.Progress;

{ TCWSFMXProgressBar and TCWSFMXProgressRing - WinUI 3 progress controls for
  FMX (no styles, no Skia).

  ProgressBar follows controls/dev/ProgressBar of microsoft-ui-xaml
  (ProgressBar.xaml, ProgressBar_themeresources.xaml, ProgressBar.cpp):

  - a 3 px bar (ProgressBarMinHeight) with 1.5 px corners, centred
    vertically in the control, over a 1 px track (ProgressBarTrackHeight,
    0.5 px corners) in ControlStrongStrokeDefault;
  - determinate: the indicator is Value / range of the width, AccentFillDefault;
    a new value slides the end of the indicator there (RepositionThemeAnimation);
  - ShowPaused / ShowError turn the indicator SystemFillCaution /
    SystemFillCritical in 167 ms;
  - indeterminate: no track, two indicators of 40 % and 60 % of the width run
    across in a 2 s loop (KeySpline 0.4,0,0.6,1); paused / error show one full
    indicator in the caution / critical color.

  ProgressRing follows controls/dev/ProgressRing (the Lottie animations
  AnimatedVisuals/ProgressRingIndeterminate.cpp and ProgressRingDeterminate.cpp):

  - default size 32 x 32, the ring is drawn in the largest centred square;
  - indeterminate (default): an arc on a circle of radius 35/80 of the size,
    stroke 7.5/80, round caps; over 2 s it grows from the top to half a turn
    while the whole ring turns 450 degrees, then its tail catches up while it
    turns another 450 degrees;
  - determinate: an arc from the top, clockwise, radius 14.16/32 and stroke
    2.655/32 of the size; a higher value plays the arc there at the speed of
    the Lottie timeline (2 s for a full turn), a lower one jumps;
  - IsActive = False hides the ring (Inactive state, opacity 0);
  - Background (BackgroundColor) is a full ring under the arc, transparent by
    default (ControlFillColorTransparent).

  Measured on WinUI Gallery 3.0.4 at 100 %, dark: the bar track is exactly the
  middle row of the 3 px bar, the bar lies on whole pixels; the determinate
  ring at 60 x 60 has its outer edge 29 px from the centre (r 26.55 + 2.5).

  Colors come from the palette of the TCWSFMXFormWinUI form (or the system
  theme on other forms); AccentColor overrides the accent of one control.

  USAGE

    Bar := TCWSFMXProgressBar.Create(Self);
    Bar.Parent := Self;
    Bar.Width := 200;
    Bar.Value := 40;              // determinate, 0..100
    Bar.IsIndeterminate := True;  // or busy

    Ring := TCWSFMXProgressRing.Create(Self);
    Ring.Parent := Self;          // indeterminate and active by default
    Ring.IsActive := False;       // hides it }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator;

const
  // ProgressBar_themeresources.xaml
  WinUIProgressBarHeight = 3;              // ProgressBarMinHeight
  WinUIProgressBarRadius = 1.5;            // ProgressBarCornerRadius
  WinUIProgressBarTrackHeight = 1;         // ProgressBarTrackHeight
  WinUIProgressBarTrackRadius = 0.5;       // ProgressBarTrackCornerRadius
  WinUIProgressBarDefaultWidth = 130;      // the width of the Gallery samples
  WinUIProgressBarDefaultHeight = 16;
  WinUIProgressBarLoopMs = 2000;           // the indeterminate storyboard
  WinUIProgressBarRepositionMs = 367;      // RepositionThemeAnimation
  // ProgressRing.xaml and the Lottie sources
  WinUIProgressRingDefaultSize = 32;
  WinUIProgressRingLoopMs = 2000;          // c_durationTicks of both animations

type
  /// <summary>Common part of the progress controls: range, value, palette
  /// and the animation timer.</summary>
  TCWSFMXCustomProgress = class(TControl, ICWSFMXPaletteClient)
  private
    FMinimum: Double;
    FMaximum: Double;
    FValue: Double;
    FAnimations: Boolean;
    FAccentColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FTimer: TCWSFMXAnimationTimer;
    procedure SetMinimum(const AValue: Double);
    procedure SetMaximum(const AValue: Double);
    procedure SetValue(const AValue: Double);
    procedure SetAccentColor(const AValue: TAlphaColor);
    procedure SetAnimations(const AValue: Boolean);
    function IsMaximumStored: Boolean;
    function IsMinimumStored: Boolean;
    function IsValueStored: Boolean;
    function GetPalette: TCWSFMXPalette;
    procedure TimerTick(Sender: TObject);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    FIsIndeterminate: Boolean;
    FLoopStart: Double;
    procedure SetIsIndeterminate(const AValue: Boolean); virtual;
    /// <summary>Milliseconds since the loop started.</summary>
    function LoopTime: Double;
    /// <summary>Value as a fraction of the range, 0..1.</summary>
    function Fraction(const AValue: Double): Double;
    /// <summary>True while something moves; the timer runs only then.</summary>
    function NeedsTimer: Boolean; virtual; abstract;
    /// <summary>Starts or stops the timer as NeedsTimer says.</summary>
    procedure UpdateTimer;
    /// <summary>Called when Value, Minimum or Maximum changes the value fraction.</summary>
    procedure ValueChanged(const AOldFraction: Double); virtual;
    function AnimationsRunning: Boolean;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure VisibleChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Palette: TCWSFMXPalette read GetPalette;
  published
    /// <summary>Lowest value (Minimum of WinUI).</summary>
    property Minimum: Double read FMinimum write SetMinimum stored IsMinimumStored;
    /// <summary>Highest value (Maximum of WinUI), default 100.</summary>
    property Maximum: Double read FMaximum write SetMaximum stored IsMaximumStored nodefault;
    /// <summary>Current value, kept between Minimum and Maximum.</summary>
    property Value: Double read FValue write SetValue stored IsValueStored;
    /// <summary>Changes and the indeterminate motion are animated. Off, the
    /// indeterminate states show a still frame.</summary>
    property Animations: Boolean read FAnimations write SetAnimations default True;
    /// <summary>Accent of this control only; Null (default) takes the accent of the form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor default TAlphaColors.Null;
    property Align;
    property Anchors;
    property Enabled;
    property Height;
    property Hint;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property Position;
    property RotationAngle;
    property RotationCenter;
    property Scale;
    property ShowHint;
    property Size;
    property Visible;
    property Width;
    property OnClick;
    property OnPainting;
    property OnPaint;
    property OnResize;
    property OnResized;
  end;

  /// <summary>WinUI 3 ProgressBar.</summary>
  TCWSFMXProgressBar = class(TCWSFMXCustomProgress)
  private
    FShowPaused: Boolean;
    FShowError: Boolean;
    { Determinate: the visible end slides from FSlideFrom to the value. }
    FSlideFrom: Single;
    FSlideStart: Double;
    FSlideActive: Boolean;
    { Indicator color: from FColorFrom to the state color. }
    FColorFrom: TAlphaColor;
    FColorTo: TAlphaColor;
    FColorStart: Double;
    FColorActive: Boolean;
    FColorValid: Boolean;
    { Indeterminate paused / error: the full indicator slides in. }
    FHaltStart: Double;
    procedure SetShowPaused(const AValue: Boolean);
    procedure SetShowError(const AValue: Boolean);
    function StateColor: TAlphaColor;
    function CurrentColor: TAlphaColor;
    procedure StateChanged;
  protected
    procedure SetIsIndeterminate(const AValue: Boolean); override;
    function NeedsTimer: Boolean; override;
    procedure ValueChanged(const AOldFraction: Double); override;
    /// <summary>The 3 px bar, centred vertically on whole pixels.</summary>
    function BarRect: TRectF;
    /// <summary>Width the determinate indicator has for the value.</summary>
    function IndicatorWidth: Single;
    /// <summary>Right end of the determinate indicator now (during the slide too).</summary>
    function VisibleIndicatorEnd: Single;
    procedure Paint; override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// <summary>Busy without a known amount of work (IsIndeterminate of WinUI).</summary>
    property IsIndeterminate: Boolean read FIsIndeterminate write SetIsIndeterminate default False;
    /// <summary>The progress is paused: caution color (ShowPaused of WinUI).</summary>
    property ShowPaused: Boolean read FShowPaused write SetShowPaused default False;
    /// <summary>The progress failed: critical color, wins over ShowPaused.</summary>
    property ShowError: Boolean read FShowError write SetShowError default False;
  end;

  /// <summary>WinUI 3 ProgressRing.</summary>
  TCWSFMXProgressRing = class(TCWSFMXCustomProgress)
  private
    FIsActive: Boolean;
    FBackgroundColor: TAlphaColor;
    { Determinate: the arc plays from FPlayFrom to the value fraction. }
    FPlayFrom: Double;
    FPlayStart: Double;
    FPlayActive: Boolean;
    procedure SetIsActive(const AValue: Boolean);
    procedure SetBackgroundColor(const AValue: TAlphaColor);
    /// <summary>Progress of the determinate Lottie timeline now, 0..1.</summary>
    function DeterminateProgress: Double;
    procedure DrawArc(const ACenter: TPointF; const ARadius, AStroke: Single;
      const AStartFraction, AEndFraction, ARotation: Single; const AColor: TAlphaColor);
  protected
    procedure SetIsIndeterminate(const AValue: Boolean); override;
    function NeedsTimer: Boolean; override;
    procedure ValueChanged(const AOldFraction: Double); override;
    procedure Paint; override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// <summary>Busy without a known amount of work (default; IsIndeterminate of WinUI).</summary>
    property IsIndeterminate: Boolean read FIsIndeterminate write SetIsIndeterminate default True;
    /// <summary>Shows the ring (default); False hides it.</summary>
    property IsActive: Boolean read FIsActive write SetIsActive default True;
    /// <summary>Full ring under the arc (Background of WinUI); Null (default) draws none.</summary>
    property BackgroundColor: TAlphaColor read FBackgroundColor write SetBackgroundColor
      default TAlphaColors.Null;
  end;

implementation

uses
  System.SysUtils, System.Math;

const
  DefaultMaximum = 100;
  Epsilon = 1E-9;

function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

function LerpColor(const AFrom, ATo: TAlphaColor; const T: Single): TAlphaColor;
begin
  Result := PremulToColor(PremulLerp(Premul(AFrom), Premul(ATo), EnsureRange(T, 0, 1)));
end;

{ TCWSFMXCustomProgress }

constructor TCWSFMXCustomProgress.Create(AOwner: TComponent);
begin
  inherited;
  FMaximum := DefaultMaximum;
  FAnimations := True;
  FAccentColor := TAlphaColors.Null;
  // IsHitTestVisible False in WinUI: clicks reach the control below.
  HitTest := False;
  CanFocus := False;
  TabStop := False;
  DisabledOpacity := 1;
  FLoopStart := NowMs;
end;

destructor TCWSFMXCustomProgress.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TCWSFMXCustomProgress.Loaded;
begin
  inherited;
  // Minimum, Maximum and Value may stream in any order.
  if FMaximum < FMinimum then
    FMaximum := FMinimum;
  FValue := EnsureRange(FValue, FMinimum, FMaximum);
  FLoopStart := NowMs;
  UpdateTimer;
end;

function TCWSFMXCustomProgress.IsMinimumStored: Boolean;
begin
  Result := FMinimum <> 0;
end;

function TCWSFMXCustomProgress.IsMaximumStored: Boolean;
begin
  Result := FMaximum <> DefaultMaximum;
end;

function TCWSFMXCustomProgress.IsValueStored: Boolean;
begin
  Result := FValue <> 0;
end;

function TCWSFMXCustomProgress.Fraction(const AValue: Double): Double;
begin
  if FMaximum - FMinimum <= Epsilon then
    Result := 0
  else
    Result := EnsureRange((AValue - FMinimum) / (FMaximum - FMinimum), 0, 1);
end;

procedure TCWSFMXCustomProgress.ValueChanged(const AOldFraction: Double);
begin
  Repaint;
end;

procedure TCWSFMXCustomProgress.SetValue(const AValue: Double);
var
  V, Old: Double;
begin
  if csLoading in ComponentState then
  begin
    FValue := AValue;
    Exit;
  end;
  V := EnsureRange(AValue, FMinimum, FMaximum);
  if SameValue(V, FValue, Epsilon) then
    Exit;
  Old := Fraction(FValue);
  FValue := V;
  ValueChanged(Old);
end;

procedure TCWSFMXCustomProgress.SetMinimum(const AValue: Double);
var
  Old: Double;
begin
  if FMinimum = AValue then
    Exit;
  if csLoading in ComponentState then
  begin
    FMinimum := AValue;
    Exit;
  end;
  Old := Fraction(FValue);
  FMinimum := AValue;
  if FMaximum < FMinimum then
    FMaximum := FMinimum;
  FValue := EnsureRange(FValue, FMinimum, FMaximum);
  ValueChanged(Old);
end;

procedure TCWSFMXCustomProgress.SetMaximum(const AValue: Double);
var
  Old: Double;
begin
  if FMaximum = AValue then
    Exit;
  if csLoading in ComponentState then
  begin
    FMaximum := AValue;
    Exit;
  end;
  Old := Fraction(FValue);
  FMaximum := AValue;
  if FMinimum > FMaximum then
    FMinimum := FMaximum;
  FValue := EnsureRange(FValue, FMinimum, FMaximum);
  ValueChanged(Old);
end;

procedure TCWSFMXCustomProgress.SetIsIndeterminate(const AValue: Boolean);
begin
  if FIsIndeterminate = AValue then
    Exit;
  FIsIndeterminate := AValue;
  FLoopStart := NowMs;
  UpdateTimer;
  Repaint;
end;

procedure TCWSFMXCustomProgress.SetAnimations(const AValue: Boolean);
begin
  if FAnimations = AValue then
    Exit;
  FAnimations := AValue;
  FLoopStart := NowMs;
  UpdateTimer;
  Repaint;
end;

procedure TCWSFMXCustomProgress.SetAccentColor(const AValue: TAlphaColor);
begin
  if FAccentColor <> AValue then
  begin
    FAccentColor := AValue;
    PaletteChanged;
  end;
end;

function TCWSFMXCustomProgress.GetPalette: TCWSFMXPalette;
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

procedure TCWSFMXCustomProgress.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXCustomProgress.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCustomProgress.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCustomProgress.VisibleChanged;
begin
  inherited;
  UpdateTimer;
end;

function TCWSFMXCustomProgress.AnimationsRunning: Boolean;
begin
  // The designer shows a still frame: no timers in the IDE.
  Result := FAnimations and not (csDesigning in ComponentState);
end;

function TCWSFMXCustomProgress.LoopTime: Double;
begin
  Result := NowMs - FLoopStart;
end;

procedure TCWSFMXCustomProgress.UpdateTimer;
var
  Run: Boolean;
begin
  Run := Visible and AnimationsRunning and not (csLoading in ComponentState) and NeedsTimer;
  if Run and (FTimer = nil) then
  begin
    FTimer := TCWSFMXAnimationTimer.Create(Self);
    FTimer.OnTimer := TimerTick;
  end;
  if FTimer <> nil then
    FTimer.Enabled := Run;
end;

procedure TCWSFMXCustomProgress.TimerTick(Sender: TObject);
begin
  // A hidden page or parent: nothing to paint.
  if ParentedVisible then
    Repaint;
  if not NeedsTimer then
    FTimer.Enabled := False;
end;

{ TCWSFMXProgressBar }

constructor TCWSFMXProgressBar.Create(AOwner: TComponent);
begin
  inherited;
  SetSize(WinUIProgressBarDefaultWidth, WinUIProgressBarDefaultHeight);
end;

procedure TCWSFMXProgressBar.Loaded;
begin
  inherited;
  FColorValid := False;
  FSlideActive := False;
end;

function TCWSFMXProgressBar.StateColor: TAlphaColor;
var
  Pal: TCWSFMXPalette;
begin
  Pal := Palette;
  if FShowError then
    Result := Pal.SystemFillCritical
  else if FShowPaused then
    Result := Pal.SystemFillCaution
  else
    Result := Pal.AccentFillDefault;
end;

function TCWSFMXProgressBar.CurrentColor: TAlphaColor;
var
  T: Single;
begin
  // The palette may change at any time: the target is always the state color.
  FColorTo := StateColor;
  if not FColorValid then
  begin
    FColorFrom := FColorTo;
    FColorValid := True;
    FColorActive := False;
  end;
  if not FColorActive then
    Exit(FColorTo);
  T := (NowMs - FColorStart) / WinUIControlFastAnimationMs;
  if T >= 1 then
  begin
    FColorActive := False;
    Result := FColorTo;
  end
  else
    Result := LerpColor(FColorFrom, FColorTo, T);
end;

procedure TCWSFMXProgressBar.StateChanged;
var
  Was: TAlphaColor;
begin
  if FColorValid and AnimationsRunning then
  begin
    Was := CurrentColor;
    FColorFrom := Was;
    FColorStart := NowMs;
    FColorActive := True;
  end
  else
    FColorValid := False;
  // Indeterminate paused / error: the full indicator comes in again.
  FHaltStart := NowMs;
  if FIsIndeterminate and not (FShowPaused or FShowError) then
    FLoopStart := NowMs;
  UpdateTimer;
  Repaint;
end;

procedure TCWSFMXProgressBar.SetShowPaused(const AValue: Boolean);
begin
  if FShowPaused <> AValue then
  begin
    FShowPaused := AValue;
    StateChanged;
  end;
end;

procedure TCWSFMXProgressBar.SetShowError(const AValue: Boolean);
begin
  if FShowError <> AValue then
  begin
    FShowError := AValue;
    StateChanged;
  end;
end;

procedure TCWSFMXProgressBar.SetIsIndeterminate(const AValue: Boolean);
begin
  if FIsIndeterminate = AValue then
    Exit;
  FSlideActive := False;
  FHaltStart := NowMs;
  inherited;
end;

function TCWSFMXProgressBar.NeedsTimer: Boolean;

  function ColorMoving: Boolean;
  begin
    // Time based: the flags are cleared only when painted.
    Result := FColorActive and (NowMs - FColorStart < WinUIControlFastAnimationMs + 50);
  end;

begin
  if FIsIndeterminate then
    // The loop runs forever; paused / error stop once the indicator is in.
    Result := not (FShowPaused or FShowError) or (NowMs - FHaltStart < 800) or ColorMoving
  else
    Result := (FSlideActive and (NowMs - FSlideStart < WinUIProgressBarRepositionMs + 50)) or
      ColorMoving;
end;

function TCWSFMXProgressBar.BarRect: TRectF;
var
  Top: Single;
begin
  // Centred, on whole pixels (layout rounding).
  Top := Floor((Height - WinUIProgressBarHeight) / 2 + 0.5);
  Result := TRectF.Create(0, Top, Width, Top + WinUIProgressBarHeight);
end;

function TCWSFMXProgressBar.IndicatorWidth: Single;
begin
  Result := Width * Fraction(FValue);
end;

function TCWSFMXProgressBar.VisibleIndicatorEnd: Single;
var
  T: Single;
begin
  Result := IndicatorWidth;
  if not FSlideActive then
    Exit;
  T := (NowMs - FSlideStart) / WinUIProgressBarRepositionMs;
  if T >= 1 then
    FSlideActive := False
  else
    // RepositionThemeAnimation: the offset eases out to zero.
    Result := FSlideFrom + (Result - FSlideFrom) * CubicBezier(0.1, 0.9, 0.2, 1, T);
end;

procedure TCWSFMXProgressBar.ValueChanged(const AOldFraction: Double);
var
  FromEnd: Single;
begin
  if not FIsIndeterminate and AnimationsRunning and not (csLoading in ComponentState) then
  begin
    if FSlideActive then
      FromEnd := VisibleIndicatorEnd
    else
      FromEnd := Width * AOldFraction;
    FSlideFrom := FromEnd;
    FSlideStart := NowMs;
    FSlideActive := True;
    UpdateTimer;
  end;
  Repaint;
end;

procedure TCWSFMXProgressBar.Paint;
var
  Bar, Track, R: TRectF;
  Color: TAlphaColor;
  W, X, T, E: Single;
  State: TCanvasSaveState;

  procedure FillIndicator(const ALeft, AWidth: Single);
  begin
    if AWidth <= 0 then
      Exit;
    R := TRectF.Create(ALeft, Bar.Top, ALeft + AWidth, Bar.Bottom);
    FillRoundRect(Canvas, R, WinUIProgressBarRadius, Color, AbsoluteOpacity);
  end;

begin
  Bar := BarRect;
  W := Width;
  Color := CurrentColor;
  State := Canvas.SaveState;
  try
    // The Border clip of the template: nothing outside the control.
    Canvas.IntersectClipRect(TRectF.Create(0, 0, W, Height));
    if not FIsIndeterminate then
    begin
      Track := TRectF.Create(0, Bar.Top + (WinUIProgressBarHeight - WinUIProgressBarTrackHeight) / 2,
        W, Bar.Top + (WinUIProgressBarHeight + WinUIProgressBarTrackHeight) / 2);
      FillRoundRect(Canvas, Track, WinUIProgressBarTrackRadius, Palette.ControlStrongStrokeDefault,
        AbsoluteOpacity);
      // The indicator stays anchored at the left edge; only its right end
      // slides to the new value (up and down alike).
      E := VisibleIndicatorEnd;
      FillIndicator(0, E);
    end
    else if FShowPaused or FShowError then
    begin
      // IndeterminatePaused / IndeterminateError: one full width indicator
      // comes in from -150 % of 60 % to 0 (0.167 s .. 0.75 s, KeySpline 0,0,0,1).
      if AnimationsRunning then
        T := ((NowMs - FHaltStart) - 167) / (750 - 167)
      else
        T := 1;
      if T >= 0 then
      begin
        X := -0.9 * W * (1 - CubicBezier(0, 0, 0, 1, EnsureRange(T, 0, 1)));
        FillIndicator(X, W);
      end;
    end
    else
    begin
      if AnimationsRunning then
        T := FMod(LoopTime, WinUIProgressBarLoopMs) / 1000
      else
        T := 0.9;  // a still frame with both indicators in sight
      // Indicator 1: 40 %, from -100 % to 300 % of its width in 1.5 s.
      if T < 1.5 then
      begin
        X := -0.4 * W + 1.6 * W * CubicBezier(0.4, 0, 0.6, 1, T / 1.5);
        FillIndicator(X, 0.4 * W);
      end;
      // Indicator 2: 60 %, from -150 % to 166 % of its width, 0.75 s .. 2 s.
      if T >= 0.75 then
      begin
        X := -0.9 * W + (0.996 * W + 0.9 * W) * CubicBezier(0.4, 0, 0.6, 1, (T - 0.75) / 1.25);
        FillIndicator(X, 0.6 * W);
      end;
    end;
  finally
    Canvas.RestoreState(State);
  end;
end;

{ TCWSFMXProgressRing }

type
  TRingKey = record
    P, V: Single;
  end;

const
  // TrimEnd keyframes of ProgressRingDeterminate (progress, value).
  DeterminateKeys: array[0..5] of TRingKey = (
    (P: 0.00833333; V: 0.0001), (P: 0.25; V: 0.25), (P: 0.5; V: 0.5),
    (P: 0.75; V: 0.75), (P: 0.98333335; V: 0.96666666), (P: 0.99166667; V: 1));
  // CubicBezierEasingFunction_0 of both Lottie animations.
  LottieX1 = 0.167; LottieY1 = 0.167; LottieX2 = 0.833; LottieY2 = 0.833;

function LottieEase(const T: Single): Single;
begin
  Result := CubicBezier(LottieX1, LottieY1, LottieX2, LottieY2, EnsureRange(T, 0, 1));
end;

constructor TCWSFMXProgressRing.Create(AOwner: TComponent);
begin
  inherited;
  FIsIndeterminate := True;
  FIsActive := True;
  FBackgroundColor := TAlphaColors.Null;
  SetSize(WinUIProgressRingDefaultSize, WinUIProgressRingDefaultSize);
end;

procedure TCWSFMXProgressRing.Loaded;
begin
  inherited;
  // Like OnApplyTemplate: the arc plays from 0 to the value.
  FPlayFrom := 0;
  FPlayStart := NowMs;
  FPlayActive := not FIsIndeterminate and AnimationsRunning;
  UpdateTimer;
end;

procedure TCWSFMXProgressRing.SetIsActive(const AValue: Boolean);
begin
  if FIsActive = AValue then
    Exit;
  FIsActive := AValue;
  FLoopStart := NowMs;
  UpdateTimer;
  Repaint;
end;

procedure TCWSFMXProgressRing.SetIsIndeterminate(const AValue: Boolean);
begin
  if FIsIndeterminate = AValue then
    Exit;
  FPlayActive := False;
  inherited;
end;

procedure TCWSFMXProgressRing.SetBackgroundColor(const AValue: TAlphaColor);
begin
  if FBackgroundColor <> AValue then
  begin
    FBackgroundColor := AValue;
    Repaint;
  end;
end;

function TCWSFMXProgressRing.NeedsTimer: Boolean;
begin
  // Time based: FPlayActive is cleared only when painted.
  Result := FIsActive and (FIsIndeterminate or (FPlayActive and
    (NowMs - FPlayStart < (Fraction(FValue) - FPlayFrom) * WinUIProgressRingLoopMs + 50)));
end;

function TCWSFMXProgressRing.DeterminateProgress: Double;
var
  Target, T: Double;
begin
  Target := Fraction(FValue);
  if not FPlayActive then
    Exit(Target);
  // PlayAsync(from, to): the Lottie timeline runs at its own speed, 2 s for 0..1.
  T := (NowMs - FPlayStart) / WinUIProgressRingLoopMs;
  Result := FPlayFrom + T;
  if Result >= Target then
  begin
    FPlayActive := False;
    Result := Target;
  end;
end;

procedure TCWSFMXProgressRing.ValueChanged(const AOldFraction: Double);
var
  NewF: Double;
begin
  NewF := Fraction(FValue);
  if not FIsIndeterminate and AnimationsRunning and not (csLoading in ComponentState) then
  begin
    if FPlayActive then
      FPlayFrom := Min(DeterminateProgress, AOldFraction)
    else
      FPlayFrom := AOldFraction;
    // Higher: play forward; lower: SetProgress, a jump.
    FPlayActive := NewF > FPlayFrom;
    FPlayStart := NowMs;
    UpdateTimer;
  end
  else
    FPlayActive := False;
  Repaint;
end;

procedure TCWSFMXProgressRing.DrawArc(const ACenter: TPointF; const ARadius, AStroke: Single;
  const AStartFraction, AEndFraction, ARotation: Single; const AColor: TAlphaColor);
var
  Path: TPathData;
  Start, Sweep: Single;
begin
  if (TAlphaColorRec(AColor).A = 0) or (AEndFraction < AStartFraction) then
    Exit;
  // The Composition ellipse starts at the top and runs clockwise.
  Start := -90 + ARotation + AStartFraction * 360;
  Sweep := Max(0.01, (AEndFraction - AStartFraction) * 360);
  Path := TPathData.Create;
  try
    Path.AddArc(ACenter, TPointF.Create(ARadius, ARadius), Start, Sweep);
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := AColor;
    Canvas.Stroke.Thickness := AStroke;
    Canvas.Stroke.Cap := TStrokeCap.Round;
    Canvas.Stroke.Join := TStrokeJoin.Round;
    Canvas.Stroke.Dash := TStrokeDash.Solid;
    Canvas.DrawPath(Path, AbsoluteOpacity);
  finally
    Path.Free;
  end;
end;

procedure TCWSFMXProgressRing.Paint;
var
  Side, Radius, Stroke, P, Rot, Trim: Single;
  C: TPointF;
  Accent: TAlphaColor;
  I: Integer;
  Path: TPathData;
begin
  if not FIsActive then
    Exit;  // Inactive: LayoutRoot.Opacity 0
  Side := Min(Width, Height);
  if Side <= 0 then
    Exit;
  C := TPointF.Create(Width / 2, Height / 2);
  Accent := Palette.AccentFillDefault;
  if FIsIndeterminate then
  begin
    // 80 x 80 Lottie: radius 7 x 5, stroke 1.5 x 5.
    Radius := Side * 35 / 80;
    Stroke := Side * 7.5 / 80;
  end
  else
  begin
    // 32 x 32 Lottie: radius 8 x 1.77, stroke 1.5 x 1.77.
    Radius := Side * 8 * 1.77 / 32;
    Stroke := Side * 1.5 * 1.77 / 32;
  end;

  if TAlphaColorRec(FBackgroundColor).A > 0 then
  begin
    Path := TPathData.Create;
    try
      Path.AddEllipse(TRectF.Create(C.X - Radius, C.Y - Radius, C.X + Radius, C.Y + Radius));
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Color := FBackgroundColor;
      Canvas.Stroke.Thickness := Stroke;
      Canvas.Stroke.Dash := TStrokeDash.Solid;
      Canvas.DrawPath(Path, AbsoluteOpacity);
    finally
      Path.Free;
    end;
  end;

  if FIsIndeterminate then
  begin
    if AnimationsRunning then
      P := FMod(LoopTime, WinUIProgressRingLoopMs) / WinUIProgressRingLoopMs
    else
      P := 0.3;  // a still frame: a quarter turn arc
    if P < 0.5 then
    begin
      // Arc grows from the start to half a turn, the ring turns 0 -> 450.
      Rot := 450 * LottieEase(P / 0.5);
      Trim := 0.0001 + (0.5 - 0.0001) * LottieEase(P / 0.5);
      DrawArc(C, Radius, Stroke, 0, Trim, Rot, Accent);
    end
    else
    begin
      // The tail catches up, the ring turns 450 -> 900.
      Rot := 450 + 450 * LottieEase((P - 0.5) / 0.5);
      Trim := 0.5 * LottieEase((P - 0.5) / 0.5);
      DrawArc(C, Radius, Stroke, Trim, 0.5, Rot, Accent);
    end;
  end
  else
  begin
    P := DeterminateProgress;
    // ShapeVisibilityAnimation: nothing before the first frame.
    if P < DeterminateKeys[0].P then
      Exit;
    Trim := 1;
    for I := 1 to High(DeterminateKeys) do
      if P <= DeterminateKeys[I].P then
      begin
        Trim := DeterminateKeys[I - 1].V + (DeterminateKeys[I].V - DeterminateKeys[I - 1].V) *
          LottieEase((P - DeterminateKeys[I - 1].P) / (DeterminateKeys[I].P - DeterminateKeys[I - 1].P));
        Break;
      end;
    DrawArc(C, Radius, Stroke, 0, Trim, 0, Accent);
  end;
end;

end.
