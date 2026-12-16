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

unit CWSFMX.WinUI.ProgressGauge;

{ TCWSFMXProgressGauge - a determinate circular progress (gauge) in the WinUI 3
  style, for FMX (no styles, no Skia). WinUI has no such control; it follows
  the determinate ProgressRing (CWSFMX.WinUI.Progress) and the WinUI tokens:

  - Shape: a full ring that starts at the top and runs clockwise (gsRing), or
    a half ring from the left end over the top to the right end (gsHalfRing);
  - Segments splits the ring into equal parts separated by SegmentGap pixels
    (parallel sided gaps; with Segments = 1 the ring is continuous); the
    indicator fills the segments continuously, so a segment can be partly
    filled;
  - Cap: gcRound (default, like the WinUI ProgressRing) or gcFlat (cut ends);
  - Thickness: 0 (default) is 10 % of the ring diameter;
  - colors: IndicatorColor (Null = AccentFillDefault, AccentColor also works),
    TrackColor (Null = ControlAltFillQuarternary, the light WinUI track),
    TextColor (Null = TextFillPrimary); disabled, the indicator and the text
    take AccentFillDisabled / TextFillDisabled;
  - the text in the middle: TextKind gtNone, gtPercent ('37%'), gtValue ('37'),
    gtValueOfMax ('37/100') or gtText (Text, where the tokens value, percent,
    min and max in curly braces are replaced); DecimalPlaces for the numbers; FontSize 0 (default)
    sizes the text to the ring, Segoe UI Variable Display SemiBold like the
    WinUI Title / Display ramp; OnGetText changes the final text;
  - a new Value slides there in 367 ms (the RepositionThemeAnimation curve of
    the ProgressBar), the number in the text counts along; Animations := False
    jumps.

  USAGE

    Gauge := TCWSFMXProgressGauge.Create(Self);
    Gauge.Parent := Self;
    Gauge.SetBounds(16, 16, 120, 120);
    Gauge.Segments := 12;
    Gauge.Cap := gcFlat;
    Gauge.IndicatorColor := TAlphaColors.Crimson;
    Gauge.Value := 37; }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Progress, CWSFMX.WinUI.Animator;

const
  WinUIProgressGaugeDefaultSize = 96;
  WinUIProgressGaugeDefaultGap = 4;
  WinUIProgressGaugeThicknessRatio = 0.1;   // of the ring diameter
  WinUIProgressGaugeMaxSegments = 360;

type
  /// <summary>Full ring or a half ring (gauge) open at the bottom.</summary>
  TCWSFMXGaugeShape = (gsRing, gsHalfRing);
  /// <summary>Ends of the segments and of the indicator.</summary>
  TCWSFMXGaugeCap = (gcRound, gcFlat);
  /// <summary>What the text in the middle shows.</summary>
  TCWSFMXGaugeTextKind = (gtNone, gtPercent, gtValue, gtValueOfMax, gtText);

  TCWSFMXGaugeTextEvent = procedure(Sender: TObject; const AValue: Double;
    var AText: string) of object;

  /// <summary>Circular determinate progress with segments and a text.</summary>
  TCWSFMXProgressGauge = class(TCWSFMXCustomProgress)
  private
    FShape: TCWSFMXGaugeShape;
    FSegments: Integer;
    FSegmentGap: Single;
    FThickness: Single;
    FCap: TCWSFMXGaugeCap;
    FIndicatorColor: TAlphaColor;
    FTrackColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FTextKind: TCWSFMXGaugeTextKind;
    FText: string;
    FDecimalPlaces: Integer;
    FFontSize: Single;
    FFontWeight: TFontWeight;
    FOnGetText: TCWSFMXGaugeTextEvent;
    { The indicator slides from FSlideFrom to the value fraction. }
    FSlideFrom: Double;
    FSlideStart: Double;
    FSlideActive: Boolean;
    procedure SetShape(const AValue: TCWSFMXGaugeShape);
    procedure SetSegments(const AValue: Integer);
    procedure SetSegmentGap(const AValue: Single);
    procedure SetThickness(const AValue: Single);
    procedure SetCap(const AValue: TCWSFMXGaugeCap);
    procedure SetIndicatorColor(const AValue: TAlphaColor);
    procedure SetTrackColor(const AValue: TAlphaColor);
    procedure SetTextColor(const AValue: TAlphaColor);
    procedure SetTextKind(const AValue: TCWSFMXGaugeTextKind);
    procedure SetText(const AValue: string);
    procedure SetDecimalPlaces(const AValue: Integer);
    procedure SetFontSize(const AValue: Single);
    procedure SetFontWeight(const AValue: TFontWeight);
    function IsSegmentGapStored: Boolean;
    function IsThicknessStored: Boolean;
    function IsFontSizeStored: Boolean;
    procedure FillArcBand(const ACenter: TPointF; const ARadius, AThickness: Single;
      const ASegFrom, ASegTo, AGapFrom, AGapTo, AFrom, ATo: Single; const AColor: TAlphaColor);
    procedure StrokeArc(const ACenter: TPointF; const ARadius, AThickness: Single;
      const AFrom, ATo: Single; const AColor: TAlphaColor);
  protected
    function NeedsTimer: Boolean; override;
    procedure ValueChanged(const AOldFraction: Double); override;
    procedure Paint; override;
    procedure Loaded; override;
    /// <summary>Center, middle radius and thickness of the ring for the size.</summary>
    procedure GetGeometry(out ACenter: TPointF; out ARadius, AThickness: Single);
    /// <summary>Indicator fraction now (during the slide too), 0..1.</summary>
    function DisplayFraction: Double;
    /// <summary>Text for a value fraction, before OnGetText.</summary>
    function FormatText(const AFraction: Double): string; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    /// <summary>The text shown now.</summary>
    function DisplayText: string;
  published
    /// <summary>Full ring (default) or a half ring open at the bottom.</summary>
    property Shape: TCWSFMXGaugeShape read FShape write SetShape default gsRing;
    /// <summary>Number of equal segments, 1 (default) = a continuous ring.</summary>
    property Segments: Integer read FSegments write SetSegments default 1;
    /// <summary>Width of the gaps between the segments, in pixels (default 4).</summary>
    property SegmentGap: Single read FSegmentGap write SetSegmentGap stored IsSegmentGapStored nodefault;
    /// <summary>Ring thickness in pixels; 0 (default) is 10 % of the diameter.</summary>
    property Thickness: Single read FThickness write SetThickness stored IsThicknessStored;
    /// <summary>Round (default, WinUI ProgressRing) or flat segment ends.</summary>
    property Cap: TCWSFMXGaugeCap read FCap write SetCap default gcRound;
    /// <summary>Indicator color; Null (default) is the accent (AccentFillDefault).</summary>
    property IndicatorColor: TAlphaColor read FIndicatorColor write SetIndicatorColor
      default TAlphaColors.Null;
    /// <summary>Color of the unfilled part; Null (default) is ControlAltFillQuarternary.</summary>
    property TrackColor: TAlphaColor read FTrackColor write SetTrackColor default TAlphaColors.Null;
    /// <summary>Text color; Null (default) is TextFillPrimary.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor default TAlphaColors.Null;
    /// <summary>What the text shows: percent (default), the value, value/max, Text or nothing.</summary>
    property TextKind: TCWSFMXGaugeTextKind read FTextKind write SetTextKind default gtPercent;
    /// <summary>Text for gtText; {value}, {percent}, {min} and {max} are replaced.</summary>
    property Text: string read FText write SetText;
    /// <summary>Decimal places of the numbers in the text (default 0).</summary>
    property DecimalPlaces: Integer read FDecimalPlaces write SetDecimalPlaces default 0;
    /// <summary>Font size; 0 (default) sizes the text to the ring.</summary>
    property FontSize: Single read FFontSize write SetFontSize stored IsFontSizeStored;
    /// <summary>Font weight (default SemiBold, the WinUI Title ramp).</summary>
    property FontWeight: TFontWeight read FFontWeight write SetFontWeight default TFontWeight.Semibold;
    /// <summary>Changes the final text (AValue is the value shown now).</summary>
    property OnGetText: TCWSFMXGaugeTextEvent read FOnGetText write FOnGetText;
  end;

implementation

uses
  System.SysUtils, System.Math;

const
  SlideMs = WinUIProgressBarRepositionMs;
  // Arc points every ArcStepDeg degrees (sub-pixel smooth up to ~600 px).
  ArcStepDeg = 1.5;

function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

function IsNull(const AColor: TAlphaColor): Boolean; inline;
begin
  Result := AColor = TAlphaColors.Null;
end;

{ TCWSFMXProgressGauge }

constructor TCWSFMXProgressGauge.Create(AOwner: TComponent);
begin
  inherited;
  FSegments := 1;
  FSegmentGap := WinUIProgressGaugeDefaultGap;
  FCap := gcRound;
  FIndicatorColor := TAlphaColors.Null;
  FTrackColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  FTextKind := gtPercent;
  FFontWeight := TFontWeight.Semibold;
  SetSize(WinUIProgressGaugeDefaultSize, WinUIProgressGaugeDefaultSize);
end;

procedure TCWSFMXProgressGauge.Loaded;
begin
  inherited;
  FSlideActive := False;
end;

function TCWSFMXProgressGauge.IsSegmentGapStored: Boolean;
begin
  Result := FSegmentGap <> WinUIProgressGaugeDefaultGap;
end;

function TCWSFMXProgressGauge.IsThicknessStored: Boolean;
begin
  Result := FThickness <> 0;
end;

function TCWSFMXProgressGauge.IsFontSizeStored: Boolean;
begin
  Result := FFontSize <> 0;
end;

procedure TCWSFMXProgressGauge.SetShape(const AValue: TCWSFMXGaugeShape);
begin
  if FShape <> AValue then
  begin
    FShape := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetSegments(const AValue: Integer);
var
  V: Integer;
begin
  V := EnsureRange(AValue, 1, WinUIProgressGaugeMaxSegments);
  if FSegments <> V then
  begin
    FSegments := V;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetSegmentGap(const AValue: Single);
var
  V: Single;
begin
  V := Max(0, AValue);
  if FSegmentGap <> V then
  begin
    FSegmentGap := V;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetThickness(const AValue: Single);
var
  V: Single;
begin
  V := Max(0, AValue);
  if FThickness <> V then
  begin
    FThickness := V;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetCap(const AValue: TCWSFMXGaugeCap);
begin
  if FCap <> AValue then
  begin
    FCap := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetIndicatorColor(const AValue: TAlphaColor);
begin
  if FIndicatorColor <> AValue then
  begin
    FIndicatorColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetTrackColor(const AValue: TAlphaColor);
begin
  if FTrackColor <> AValue then
  begin
    FTrackColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetTextColor(const AValue: TAlphaColor);
begin
  if FTextColor <> AValue then
  begin
    FTextColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetTextKind(const AValue: TCWSFMXGaugeTextKind);
begin
  if FTextKind <> AValue then
  begin
    FTextKind := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetText(const AValue: string);
begin
  if FText <> AValue then
  begin
    FText := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetDecimalPlaces(const AValue: Integer);
var
  V: Integer;
begin
  V := EnsureRange(AValue, 0, 6);
  if FDecimalPlaces <> V then
  begin
    FDecimalPlaces := V;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetFontSize(const AValue: Single);
var
  V: Single;
begin
  V := Max(0, AValue);
  if FFontSize <> V then
  begin
    FFontSize := V;
    Repaint;
  end;
end;

procedure TCWSFMXProgressGauge.SetFontWeight(const AValue: TFontWeight);
begin
  if FFontWeight <> AValue then
  begin
    FFontWeight := AValue;
    Repaint;
  end;
end;

function TCWSFMXProgressGauge.NeedsTimer: Boolean;
begin
  // Time based: FSlideActive is cleared only when painted.
  Result := FSlideActive and (NowMs - FSlideStart < SlideMs + 50);
end;

function TCWSFMXProgressGauge.DisplayFraction: Double;
var
  Target, T: Double;
begin
  Target := Fraction(Value);
  if not FSlideActive then
    Exit(Target);
  T := (NowMs - FSlideStart) / SlideMs;
  if T >= 1 then
  begin
    FSlideActive := False;
    Result := Target;
  end
  else
    Result := FSlideFrom + (Target - FSlideFrom) * CubicBezier(0.1, 0.9, 0.2, 1, T);
end;

procedure TCWSFMXProgressGauge.ValueChanged(const AOldFraction: Double);
begin
  if AnimationsRunning and not (csLoading in ComponentState) then
  begin
    if FSlideActive then
      FSlideFrom := DisplayFraction
    else
      FSlideFrom := AOldFraction;
    FSlideStart := NowMs;
    FSlideActive := True;
    UpdateTimer;
  end
  else
    FSlideActive := False;
  Repaint;
end;

function TCWSFMXProgressGauge.FormatText(const AFraction: Double): string;

  function Num(const AValue: Double): string;
  begin
    if FDecimalPlaces > 0 then
      Result := FormatFloat('0.' + StringOfChar('0', FDecimalPlaces), AValue)
    else
      Result := FormatFloat('0', AValue);
  end;

var
  V: Double;
begin
  V := Minimum + (Maximum - Minimum) * AFraction;
  case FTextKind of
    gtPercent: Result := Num(AFraction * 100) + '%';
    gtValue: Result := Num(V);
    gtValueOfMax: Result := Num(V) + '/' + Num(Maximum);
    gtText:
      begin
        Result := FText;
        Result := StringReplace(Result, '{value}', Num(V), [rfReplaceAll, rfIgnoreCase]);
        Result := StringReplace(Result, '{percent}', Num(AFraction * 100), [rfReplaceAll, rfIgnoreCase]);
        Result := StringReplace(Result, '{min}', Num(Minimum), [rfReplaceAll, rfIgnoreCase]);
        Result := StringReplace(Result, '{max}', Num(Maximum), [rfReplaceAll, rfIgnoreCase]);
      end;
  else
    Result := '';
  end;
end;

function TCWSFMXProgressGauge.DisplayText: string;
var
  F: Double;
begin
  F := DisplayFraction;
  Result := FormatText(F);
  if Assigned(FOnGetText) then
    FOnGetText(Self, Minimum + (Maximum - Minimum) * F, Result);
end;

procedure TCWSFMXProgressGauge.GetGeometry(out ACenter: TPointF; out ARadius, AThickness: Single);
var
  Outer: Single;
begin
  if FShape = gsRing then
  begin
    Outer := Min(Width, Height) / 2;
    ACenter := TPointF.Create(Width / 2, Height / 2);
  end
  else
  begin
    // The half ring stands on the bottom edge, centred horizontally.
    Outer := Min(Width / 2, Height);
    ACenter := TPointF.Create(Width / 2, (Height + Outer) / 2);
  end;
  Outer := Max(0, Outer);
  if FThickness > 0 then
    AThickness := Min(FThickness, Outer)
  else
    AThickness := Outer * 2 * WinUIProgressGaugeThicknessRatio;
  ARadius := Outer - AThickness / 2;
end;

procedure TCWSFMXProgressGauge.FillArcBand(const ACenter: TPointF; const ARadius, AThickness: Single;
  const ASegFrom, ASegTo, AGapFrom, AGapTo, AFrom, ATo: Single; const AColor: TAlphaColor);
{ A flat ended piece AFrom..ATo of the segment ASegFrom..ASegTo (centre line
  angles in degrees, clockwise from +X). AGapFrom / AGapTo are the half gaps at
  the segment ends in pixels: at every radius the end moves along the ring by
  that distance, so the gaps have parallel sides. }
var
  Path: TPathData;
  RIn, ROut: Single;

  procedure Ends(const AR: Single; out A, B: Single);
  begin
    A := AFrom;
    B := ATo;
    if AR <= 0 then
      Exit;
    if AGapFrom > 0 then
      A := Max(A, ASegFrom + RadToDeg(ArcSin(Min(1, AGapFrom / AR))));
    if AGapTo > 0 then
      B := Min(B, ASegTo - RadToDeg(ArcSin(Min(1, AGapTo / AR))));
    if B < A then
    begin
      A := (A + B) / 2;
      B := A;
    end;
  end;

  function Pt(const AR, AAngle: Single): TPointF;
  begin
    Result := TPointF.Create(ACenter.X + AR * Cos(DegToRad(AAngle)),
      ACenter.Y + AR * Sin(DegToRad(AAngle)));
  end;

  procedure AddArcPoints(const AR, A, B: Single; const AFirst: Boolean);
  var
    N, I: Integer;
    P: TPointF;
  begin
    N := Max(1, Ceil(Abs(B - A) / ArcStepDeg));
    for I := 0 to N do
    begin
      P := Pt(AR, A + (B - A) * I / N);
      if AFirst and (I = 0) then
        Path.MoveTo(P)
      else
        Path.LineTo(P);
    end;
  end;

var
  OA, OB, IA, IB: Single;
begin
  if (TAlphaColorRec(AColor).A = 0) or (ATo <= AFrom) then
    Exit;
  RIn := ARadius - AThickness / 2;
  ROut := ARadius + AThickness / 2;
  Ends(ROut, OA, OB);
  Ends(RIn, IA, IB);
  if (OB - OA) <= 0.001 then
    Exit;
  Path := TPathData.Create;
  try
    AddArcPoints(ROut, OA, OB, True);
    AddArcPoints(Max(0, RIn), IB, IA, False);
    Path.ClosePath;
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := AColor;
    Canvas.FillPath(Path, AbsoluteOpacity);
  finally
    Path.Free;
  end;
end;

procedure TCWSFMXProgressGauge.StrokeArc(const ACenter: TPointF; const ARadius, AThickness: Single;
  const AFrom, ATo: Single; const AColor: TAlphaColor);
var
  Path: TPathData;
begin
  if (TAlphaColorRec(AColor).A = 0) or (ATo < AFrom) then
    Exit;
  Path := TPathData.Create;
  try
    if ATo - AFrom >= 359.99 then
      Path.AddEllipse(TRectF.Create(ACenter.X - ARadius, ACenter.Y - ARadius,
        ACenter.X + ARadius, ACenter.Y + ARadius))
    else
      Path.AddArc(ACenter, TPointF.Create(ARadius, ARadius), AFrom, Max(0.01, ATo - AFrom));
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := AColor;
    Canvas.Stroke.Thickness := AThickness;
    Canvas.Stroke.Cap := TStrokeCap.Round;
    Canvas.Stroke.Join := TStrokeJoin.Round;
    Canvas.Stroke.Dash := TStrokeDash.Solid;
    Canvas.DrawPath(Path, AbsoluteOpacity);
  finally
    Path.Free;
  end;
end;

procedure TCWSFMXProgressGauge.Paint;
var
  Pal: TCWSFMXPalette;
  C: TPointF;
  R, Th, StartAngle, Sweep, SegSweep, V, A, B, HalfGap, CapDeg, GapDeg, GapFrom, GapTo: Single;
  Indicator, Track, TextCol: TAlphaColor;
  I: Integer;
  GapAtStart, GapAtEnd: Boolean;
  S, Family: string;
  Size, MaxW, W, Inner: Single;
  TextRect: TRectF;
  VAlign: TTextAlign;
begin
  GetGeometry(C, R, Th);
  if (R <= 0) or (Th <= 0) then
    Exit;
  Pal := Palette;
  if not AbsoluteEnabled then
    Indicator := Pal.AccentFillDisabled
  else if IsNull(FIndicatorColor) then
    Indicator := Pal.AccentFillDefault
  else
    Indicator := FIndicatorColor;
  if IsNull(FTrackColor) then
    Track := Pal.ControlAltFillQuarternary
  else
    Track := FTrackColor;
  if not AbsoluteEnabled then
    TextCol := Pal.TextFillDisabled
  else if IsNull(FTextColor) then
    TextCol := Pal.TextFillPrimary
  else
    TextCol := FTextColor;

  if FShape = gsRing then
  begin
    StartAngle := -90;
    Sweep := 360;
  end
  else
  begin
    StartAngle := 180;
    Sweep := 180;
  end;
  SegSweep := Sweep / FSegments;
  V := StartAngle + Sweep * DisplayFraction;
  HalfGap := FSegmentGap / 2;

  for I := 0 to FSegments - 1 do
  begin
    A := StartAngle + I * SegSweep;
    B := A + SegSweep;
    // Gaps between segments; the full ring also has one at the top.
    GapAtStart := (FSegments > 1) and ((I > 0) or (FShape = gsRing));
    GapAtEnd := (FSegments > 1) and ((I < FSegments - 1) or (FShape = gsRing));
    if FCap = gcFlat then
    begin
      // Track and indicator share the cut at the value: no seam of track color.
      GapFrom := 0;
      GapTo := 0;
      if GapAtStart then
        GapFrom := HalfGap;
      if GapAtEnd then
        GapTo := HalfGap;
      if V > A then
        FillArcBand(C, R, Th, A, B, GapFrom, GapTo, A, Min(B, V), Indicator);
      if V < B then
        FillArcBand(C, R, Th, A, B, GapFrom, GapTo, Max(A, V), B, Track);
    end
    else
    begin
      // Round caps: the ends move in by the cap radius (and the half gap), so
      // the caps of the half ring end on its baseline.
      CapDeg := RadToDeg(Th / 2 / R);
      GapDeg := RadToDeg(HalfGap / R);
      if (FSegments = 1) and (FShape = gsRing) then
      begin
        StrokeArc(C, R, Th, A, B, Track);
        if V > A then
          StrokeArc(C, R, Th, A, Min(V, B - 0.01), Indicator);
      end
      else
      begin
        if GapAtStart then
          A := A + GapDeg + CapDeg
        else
          A := A + CapDeg;
        if GapAtEnd then
          B := B - GapDeg - CapDeg
        else
          B := B - CapDeg;
        if B < A then
        begin
          A := (A + B) / 2;
          B := A;
        end;
        StrokeArc(C, R, Th, A, B, Track);
        if V > StartAngle + I * SegSweep then
          StrokeArc(C, R, Th, A, Max(A, Min(V, B)), Indicator);
      end;
    end;
  end;

  if FTextKind = gtNone then
    Exit;
  S := DisplayText;
  if S = '' then
    Exit;
  Inner := Max(0, R - Th / 2);
  if FShape = gsRing then
  begin
    MaxW := Inner * 2 * 0.8;
    Size := Inner * 0.72;
  end
  else
  begin
    MaxW := Inner * 2 * 0.78;
    Size := Inner * 0.7;
  end;
  if FFontSize > 0 then
    Size := FFontSize;
  if Size < 1 then
    Exit;
  Family := WinUIFontFamilyForSize(Size);
  if FFontSize = 0 then
  begin
    // Auto size: shrink until the text fits in the ring.
    W := MeasureWinUIText(S, Family, Size, FFontWeight);
    if (W > MaxW) and (W > 0) then
    begin
      Size := Max(1, Size * MaxW / W);
      Family := WinUIFontFamilyForSize(Size);
    end;
  end;
  if FShape = gsRing then
    TextRect := TRectF.Create(C.X - Inner, C.Y - Inner, C.X + Inner, C.Y + Inner)
  else
    // The text stands on the baseline of the half ring.
    TextRect := TRectF.Create(C.X - Inner, C.Y - Inner, C.X + Inner, C.Y + Size * 0.12);
  if FShape = gsRing then
    VAlign := TTextAlign.Center
  else
    VAlign := TTextAlign.Trailing;
  DrawWinUIText(Canvas, TextRect, S, Family, Size, FFontWeight, TextCol, AbsoluteOpacity,
    TTextAlign.Center, VAlign);
end;

end.
