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

unit CWSFMX.WinUI.SectionProgress;

{ TCWSFMXSectionProgress - a progress bar split into sections, each with a
  value, a color and a name, with a legend, for FMX (no styles, no Skia).
  WinUI has no such control; it follows the WinUI tokens and the type ramp.

  - Sections: the collection with Text, Value, Color, BorderColor, ValueText
    and Visible ("Edit Sections..." in the designer);
  - Shape: spBar (default) - one bar divided in proportion to the values;
    spBars - a bar per section next to each other; spLines - a thin line with a
    track per section; spPie - a pie; spCircle - a ring with CenterText inside;
  - Orientation: the direction of the bars and lines. Vertical ones grow from
    the bottom up; spPie and spCircle ignore it;
  - Maximum: 0 (default) - the sections fill the whole bar, pie or ring and the
    largest one fills its bar or line. A Maximum above that leaves the rest as
    a track;
  - Cap: scRound (default) rounds the ends of the whole bar, scRoundAll the
    ends of every section, scFlat none. A ring has no ends, so scRound rounds
    every section there; a pie has no caps;
  - SectionGap, StrokeSize (thickness of the bar, the lines and the ring),
    CornerRadius, BorderWidth; 0 in StrokeSize and CornerRadius is automatic;
  - colors: the Color of the section, else FillColor, else the automatic colors
    (accent, success, caution, critical and four more for the light and the
    dark theme); the same for the border: BorderColor, Null = no border, and
    BorderWidth;
  - ShowValues writes the value on every section (ShowValue of a section hides
    one); ValueKind, ValueTextSize, ValueColor (also of one section). The
    values stand all on the sections or, when one of them does not fit there,
    all outside next to them (spPie, spCircle, spBars); spLines has them after
    the lines, and spBar leaves out one that does not fit;
  - the legend: ShowLegend, LegendPosition, LegendColumns, LegendValues, sizes
    and colors; OnGetValueText changes the text of a value;
  - a changed value slides in 367 ms (the curve of the ProgressBar);
    Animations := False jumps.

  USAGE

    Progress := TCWSFMXSectionProgress.Create(Self);
    Progress.Parent := Self;
    Progress.SetBounds(16, 16, 760, 64);
    Progress.Sections.Add('New', 52);
    Progress.Sections.Add('Accepted', 27);
    Progress.Sections.Add('Reserve list', 13, TAlphaColors.Gold);
    Progress.Sections.Add('Rejected', 8); }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator;

const
  WinUISectionProgressDefaultWidth = 400;
  WinUISectionProgressDefaultHeight = 64;
  WinUISectionProgressBarSize = 8;         // StrokeSize 0 of spBar
  WinUISectionProgressLineSize = 4;        // StrokeSize 0 of spLines
  WinUISectionProgressRingRatio = 0.12;    // StrokeSize 0 of spCircle, of the diameter
  WinUISectionProgressBarsRadius = 4;      // CornerRadius 0 of spBars (ControlCornerRadius)

type
  /// <summary>One bar, a bar or a line per section, a pie or a ring.</summary>
  TCWSFMXSectionShape = (spBar, spBars, spLines, spPie, spCircle);
  /// <summary>Round ends of the whole bar, of every section, or straight ends.</summary>
  TCWSFMXSectionCap = (scRound, scRoundAll, scFlat);
  TCWSFMXSectionLegendPosition = (lgBottom, lgTop, lgLeft, lgRight);
  /// <summary>The second line of a legend item.</summary>
  TCWSFMXSectionLegendValues = (lvValue, lvPercent, lvValueAndPercent, lvNone);
  TCWSFMXSectionMarker = (smCircle, smSquare);

  /// <summary>One section of the progress.</summary>
  TCWSFMXProgressSection = class(TCollectionItem)
  private
    FText: string;
    FValue: Double;
    FValueText: string;
    FColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FBorderWidth: Single;
    FShowValue: Boolean;
    FValueColor: TAlphaColor;
    FVisible: Boolean;
    FTag: NativeInt;
    { The value shown slides from FFrom to FTarget. }
    FFrom: Double;
    FTarget: Double;
    procedure SetText(const AValue: string);
    procedure SetValue(const AValue: Double);
    procedure SetValueText(const AValue: string);
    procedure SetColor(const AValue: TAlphaColor);
    procedure SetBorderColor(const AValue: TAlphaColor);
    procedure SetBorderWidth(const AValue: Single);
    procedure SetShowValue(const AValue: Boolean);
    procedure SetValueColor(const AValue: TAlphaColor);
    function IsBorderWidthStored: Boolean;
    procedure SetVisible(const AValue: Boolean);
    function IsValueStored: Boolean;
    function EffectiveValue: Double;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
  published
    /// <summary>Name in the legend.</summary>
    property Text: string read FText write SetText;
    /// <summary>Size of the section; a negative value counts as 0.</summary>
    property Value: Double read FValue write SetValue stored IsValueStored;
    /// <summary>Text of the value in the legend and on the section; empty = the
    /// number as LegendValues and ValueKind say.</summary>
    property ValueText: string read FValueText write SetValueText;
    /// <summary>Fill; Null = FillColor of the control or an automatic color.</summary>
    property Color: TAlphaColor read FColor write SetColor default TAlphaColors.Null;
    /// <summary>Border; Null = BorderColor of the control.</summary>
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default TAlphaColors.Null;
    /// <summary>Border width; -1 (default) = BorderWidth of the control.</summary>
    property BorderWidth: Single read FBorderWidth write SetBorderWidth stored IsBorderWidthStored nodefault;
    /// <summary>False hides the value of this section when ShowValues is on.</summary>
    property ShowValue: Boolean read FShowValue write SetShowValue default True;
    /// <summary>Color of the value on or next to the section; Null = ValueColor
    /// of the control.</summary>
    property ValueColor: TAlphaColor read FValueColor write SetValueColor default TAlphaColors.Null;
    /// <summary>False leaves the section out of the progress and the legend.</summary>
    property Visible: Boolean read FVisible write SetVisible default True;
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  TCWSFMXProgressSections = class(TOwnedCollection)
  private
    FOnChange: TNotifyEvent;
    function GetItem(Index: Integer): TCWSFMXProgressSection;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(const AOwner: TPersistent);
    function Add: TCWSFMXProgressSection; overload;
    function Add(const AText: string; const AValue: Double;
      const AColor: TAlphaColor = TAlphaColors.Null): TCWSFMXProgressSection; overload;
    /// <summary>Sum of the values of the visible sections.</summary>
    function Total: Double;
    property Items[Index: Integer]: TCWSFMXProgressSection read GetItem; default;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TCWSFMXSectionTextEvent = procedure(Sender: TObject; const ASection: TCWSFMXProgressSection;
    var AText: string) of object;

  /// <summary>Progress split into sections, with a legend.</summary>
  TCWSFMXSectionProgress = class(TControl, ICWSFMXPaletteClient)
  private const
    MetricCount = 9;
    ColorCount = 7;
    AccentIndex = 5;
  private type
    TSections = TArray<TCWSFMXProgressSection>;
    TLegendLayout = record
      Items: TSections;
      Columns: Integer;
      Rows: Integer;
      ItemWidth: Single;     // needed by the widest item
      ItemHeight: Single;
      RowGap: Single;
      Width: Single;
      Height: Single;
    end;
  private
    FSections: TCWSFMXProgressSections;
    FShape: TCWSFMXSectionShape;
    FOrientation: TOrientation;
    FCap: TCWSFMXSectionCap;
    FMaximum: Double;
    FShowLegend: Boolean;
    FLegendPosition: TCWSFMXSectionLegendPosition;
    FLegendColumns: Integer;
    FLegendValues: TCWSFMXSectionLegendValues;
    FLegendMarker: TCWSFMXSectionMarker;
    FShowValues: Boolean;
    FValueKind: TCWSFMXSectionLegendValues;
    FDecimalPlaces: Integer;
    FCenterText: string;
    FAnimations: Boolean;
    FMetrics: array[0..MetricCount - 1] of Single;
    FColors: array[0..ColorCount - 1] of TAlphaColor;
    FOnGetValueText: TCWSFMXSectionTextEvent;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FTimer: TCWSFMXAnimationTimer;
    FSlideStart: Double;
    FSlideActive: Boolean;
    procedure SetSections(const AValue: TCWSFMXProgressSections);
    procedure SetShape(const AValue: TCWSFMXSectionShape);
    procedure SetOrientation(const AValue: TOrientation);
    procedure SetCap(const AValue: TCWSFMXSectionCap);
    procedure SetMaximum(const AValue: Double);
    procedure SetShowLegend(const AValue: Boolean);
    procedure SetLegendPosition(const AValue: TCWSFMXSectionLegendPosition);
    procedure SetLegendColumns(const AValue: Integer);
    procedure SetLegendValues(const AValue: TCWSFMXSectionLegendValues);
    procedure SetLegendMarker(const AValue: TCWSFMXSectionMarker);
    procedure SetShowValues(const AValue: Boolean);
    procedure SetValueKind(const AValue: TCWSFMXSectionLegendValues);
    procedure SetDecimalPlaces(const AValue: Integer);
    procedure SetCenterText(const AValue: string);
    procedure SetAnimations(const AValue: Boolean);
    function GetMetric(const AIndex: Integer): Single;
    procedure SetMetric(const AIndex: Integer; const AValue: Single);
    function IsMetricStored(const AIndex: Integer): Boolean;
    function GetColor(const AIndex: Integer): TAlphaColor;
    procedure SetColor(const AIndex: Integer; const AValue: TAlphaColor);
    function IsMaximumStored: Boolean;
    procedure ReadZeroMetrics(Reader: TReader);
    function GetPalette: TCWSFMXPalette;
    procedure SectionsChanged(Sender: TObject);
    procedure SettleValues;
    procedure TimerTick(Sender: TObject);
    function SlideProgress: Double;
    function ShownValue(const ASection: TCWSFMXProgressSection): Double;
    function VisibleSections: TSections;
    /// <summary>The sections with a length now, and the sum of their values.</summary>
    function ShownSections(out ASum: Double): TSections;
    function FormatNumber(const AValue: Double): string;
    function Dim(const AColor: TAlphaColor): TAlphaColor;
    function BorderOf(const ASection: TCWSFMXProgressSection): TAlphaColor;
    function BorderWidthOf(const ASection: TCWSFMXProgressSection): Single;
    function TrackFill: TAlphaColor;
    function ValueTextOf(const ASection: TCWSFMXProgressSection; const AKind: TCWSFMXSectionLegendValues): string;
    /// <summary>The text on the section; empty = none.</summary>
    function OnSectionText(const ASection: TCWSFMXProgressSection): string;
    /// <summary>Font size of the values in AThickness pixels; 0 = they do not fit.</summary>
    function ValueFontSize(const AThickness: Single): Single;
    function ValueWidth(const AText: string; const ASize: Single): Single;
    function WidestValue(const ASize: Single): Single;
    /// <summary>Font size of the values across an upright bar: the automatic one
    /// shrinks until the widest value fits.</summary>
    function UprightValueSize(const AThickness: Single): Single;
    procedure PaintValue(const ACenter: TPointF; const AText: string; const ASize: Single;
      const AColor: TAlphaColor);
    /// <summary>True = the value fits on the bar, or there is none.</summary>
    function ValueFitsIn(const ARect: TRectF; const ASection: TCWSFMXProgressSection;
      const ASize: Single): Boolean;
    /// <summary>The value in the middle of a bar, if it fits there.</summary>
    procedure PaintValueIn(const ARect: TRectF; const ASection: TCWSFMXProgressSection; const ASize: Single);
    function ValueColorOn(const ASection: TCWSFMXProgressSection): TAlphaColor;
    function ValueColorBeside(const ASection: TCWSFMXProgressSection): TAlphaColor;
    function Snap(const AValue: Single): Single;
    function MeasureLegend: TLegendLayout;
    procedure PaintLegend(const ARect: TRectF; const ALayout: TLegendLayout);
    procedure PaintPiece(const ARect: TRectF; const ARadius: Single; const ARoundStart, ARoundEnd: Boolean;
      const AFill, ABorder: TAlphaColor; const ABorderWidth: Single);
    procedure GetAxes(const AArea: TRectF; out ALength, ACross: Single);
    function AxisRect(const AArea: TRectF; const AFrom, ATo, ACrossFrom, ACrossTo: Single): TRectF;
    procedure PaintBar(const AArea: TRectF);
    procedure PaintBars(const AArea: TRectF);
    procedure PaintRound(const AArea: TRectF);
    procedure PaintSlice(const ACenter: TPointF; const AInner, AOuter, AFrom, ATo, AGap: Single;
      const AWhole, ARound: Boolean; const AFill, ABorder: TAlphaColor; const ABorderWidth: Single);
    /// <summary>Font size of the values of spPie and spCircle.</summary>
    function RoundValueSize: Single;
    /// <summary>Inner radius; AWide = an automatic ring has room for the values.</summary>
    function RingInner(const AOuter: Single; const AWide: Boolean): Single;
    /// <summary>Where a value lies on its slice, from the center; False = it
    /// does not fit there.</summary>
    function RoundValueFits(const AText: string; const ASize, AInner, AOuter, AFrom, ATo: Single;
      const AWhole: Boolean; out APoint: TPointF): Boolean;
    /// <summary>True = every value fits on its slice. Looks at the final values,
    /// so nothing jumps during a slide.</summary>
    function RoundValuesFit(const AOuter: Single; const AWide: Boolean): Boolean;
    /// <summary>Values next to their slices, moved apart where they would overlap.</summary>
    procedure PaintOutsideValues(const ACenter: TPointF; const AOuter: Single; const ASections: TSections;
      const AAngles: TArray<Single>);
    procedure PaintCenterText(const ACenter: TPointF; const AInner: Single);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure DefineProperties(Filer: TFiler); override;
    procedure Loaded; override;
    procedure Paint; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Fill color a section has now (its own, FillColor or automatic).</summary>
    function SectionColor(const ASection: TCWSFMXProgressSection): TAlphaColor;
    /// <summary>Text of the value in the legend.</summary>
    function SectionValueText(const ASection: TCWSFMXProgressSection): string;
    property Palette: TCWSFMXPalette read GetPalette;
  published
    property Sections: TCWSFMXProgressSections read FSections write SetSections;
    property Shape: TCWSFMXSectionShape read FShape write SetShape default spBar;
    /// <summary>Direction of the bars and lines (not of spPie and spCircle).</summary>
    property Orientation: TOrientation read FOrientation write SetOrientation default TOrientation.Horizontal;
    property Cap: TCWSFMXSectionCap read FCap write SetCap default scRound;
    /// <summary>Value of the full progress; 0 (default) = the sum of the
    /// sections (spBars, spLines: the largest section).</summary>
    property Maximum: Double read FMaximum write SetMaximum stored IsMaximumStored;
    /// <summary>Gap between the sections in pixels (default 3).</summary>
    property SectionGap: Single index 0 read GetMetric write SetMetric stored IsMetricStored nodefault;
    /// <summary>Thickness of the bars, lines and the ring; 0 (default) = 8 px
    /// (spBar), the whole slot (spBars), 4 px (spLines), 12 % of the diameter (spCircle).</summary>
    property StrokeSize: Single index 1 read GetMetric write SetMetric stored IsMetricStored;
    /// <summary>Border width of the sections without a BorderWidth (default 1);
    /// drawn only with a BorderColor.</summary>
    property BorderWidth: Single index 2 read GetMetric write SetMetric stored IsMetricStored nodefault;
    /// <summary>Radius of the round ends of bars and lines; 0 (default) = half
    /// circles, 4 px for spBars.</summary>
    property CornerRadius: Single index 3 read GetMetric write SetMetric stored IsMetricStored;
    /// <summary>Fill of the sections without a Color; Null (default) = automatic colors.</summary>
    property FillColor: TAlphaColor index 0 read GetColor write SetColor default TAlphaColors.Null;
    /// <summary>Border of the sections without a BorderColor; Null (default) = none.</summary>
    property BorderColor: TAlphaColor index 1 read GetColor write SetColor default TAlphaColors.Null;
    /// <summary>The part without a section; Null (default) = ControlAltFillQuarternary.</summary>
    property TrackColor: TAlphaColor index 2 read GetColor write SetColor default TAlphaColors.Null;
    /// <summary>Accent of this control only; Null (default) = the accent of the form.</summary>
    property AccentColor: TAlphaColor index AccentIndex read GetColor write SetColor default TAlphaColors.Null;
    /// <summary>Writes the values on the sections (default False). The automatic
    /// StrokeSize of spBar and spCircle grows to make room for them.</summary>
    property ShowValues: Boolean read FShowValues write SetShowValues default False;
    /// <summary>What ShowValues writes: the value (default), the percent or both.</summary>
    property ValueKind: TCWSFMXSectionLegendValues read FValueKind write SetValueKind default lvValue;
    /// <summary>Font size of the values on the sections; 0 (default) = 12, less
    /// in a thin bar.</summary>
    property ValueTextSize: Single index 8 read GetMetric write SetMetric stored IsMetricStored;
    /// <summary>Color of the values and percents on the sections; Null (default)
    /// = black or white, whichever reads better on the section, and TextFillPrimary
    /// next to it.</summary>
    property ValueColor: TAlphaColor index 6 read GetColor write SetColor default TAlphaColors.Null;
    property ShowLegend: Boolean read FShowLegend write SetShowLegend default True;
    property LegendPosition: TCWSFMXSectionLegendPosition read FLegendPosition write SetLegendPosition
      default lgBottom;
    /// <summary>Columns of the legend; 0 (default) = as many as fit above or
    /// below the progress, one beside it.</summary>
    property LegendColumns: Integer read FLegendColumns write SetLegendColumns default 0;
    property LegendValues: TCWSFMXSectionLegendValues read FLegendValues write SetLegendValues default lvValue;
    property LegendMarker: TCWSFMXSectionMarker read FLegendMarker write SetLegendMarker default smCircle;
    /// <summary>Gap between the progress and the legend (default 12).</summary>
    property LegendSpacing: Single index 4 read GetMetric write SetMetric stored IsMetricStored nodefault;
    /// <summary>Font size of the names (default 12).</summary>
    property LegendTextSize: Single index 5 read GetMetric write SetMetric stored IsMetricStored;
    /// <summary>Font size of the values (default 18).</summary>
    property LegendValueSize: Single index 6 read GetMetric write SetMetric stored IsMetricStored;
    /// <summary>Size of the color markers (default 10).</summary>
    property LegendMarkerSize: Single index 7 read GetMetric write SetMetric stored IsMetricStored nodefault;
    /// <summary>Color of the names; Null (default) = TextFillSecondary.</summary>
    property LegendTextColor: TAlphaColor index 3 read GetColor write SetColor default TAlphaColors.Null;
    /// <summary>Color of the values and of CenterText; Null (default) = TextFillPrimary.</summary>
    property LegendValueColor: TAlphaColor index 4 read GetColor write SetColor default TAlphaColors.Null;
    /// <summary>Decimal places of the numbers (default 0).</summary>
    property DecimalPlaces: Integer read FDecimalPlaces write SetDecimalPlaces default 0;
    /// <summary>Text inside the ring of spCircle; the tokens total, max and
    /// count in curly braces are replaced.</summary>
    property CenterText: string read FCenterText write SetCenterText;
    property Animations: Boolean read FAnimations write SetAnimations default True;
    property Align;
    property Anchors;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default False;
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
    /// <summary>Changes the text of a value, in the legend and on the section.</summary>
    property OnGetValueText: TCWSFMXSectionTextEvent read FOnGetValueText write FOnGetValueText;
    property OnClick;
    property OnPainting;
    property OnPaint;
    property OnResize;
    property OnResized;
  end;

implementation

uses
  System.SysUtils, System.Math;

const
  SlideMs = 367;             // RepositionThemeAnimation
  ArcStepDeg = 1.5;
  CapSteps = 12;             // points of a round end of the ring
  MarkerGap = 6;             // marker to name
  LegendItemGap = 16;        // between the columns
  LegendRowGap = 8;
  LineHeightRatio = 1.334;   // line height of the WinUI type ramp
  SideLegendMaxShare = 0.6;  // of the width, a legend beside the progress
  DisabledAlpha = 0.4;

  { Values on the sections. }
  ValueAutoSize = 12;
  ValueMinSize = 7;          // a smaller automatic size is not drawn
  ValueHeightRatio = 0.75;   // height of the digits
  ValuePadding = 3;          // to the ends of the section
  ValueGap = 6;              // next to a bar or a line
  OutsideGap = 5;            // circle to a value next to it
  OutsideMinShare = 0.5;     // the circle keeps at least this part of its size

  { Indexes of the metric and color properties. }
  MetricGap = 0;
  MetricStroke = 1;
  MetricBorder = 2;
  MetricRadius = 3;
  MetricLegendSpacing = 4;
  MetricTextSize = 5;
  MetricValueSize = 6;
  MetricMarkerSize = 7;
  MetricOnSectionSize = 8;
  DefaultMetrics: array[0..8] of Single = (3, 0, 1, 0, 12, 12, 18, 10, 0);

  ColorFill = 0;
  ColorBorder = 1;
  ColorTrack = 2;
  ColorLegendText = 3;
  ColorLegendValue = 4;
  ColorOnSection = 6;

  // Automatic colors after accent, success, caution and critical: light, dark.
  MoreColors: array[Boolean, 0..3] of TAlphaColor = (
    ($FF744DA9, $FF038387, $FFCA5010, $FF69797E),
    ($FFB4A0FF, $FF4DD5C4, $FFFF9F5A, $FFA0AEB2));

function IsNull(const AColor: TAlphaColor): Boolean; inline;
begin
  Result := AColor = TAlphaColors.Null;
end;

{ TCWSFMXProgressSection }

constructor TCWSFMXProgressSection.Create(Collection: TCollection);
begin
  FColor := TAlphaColors.Null;
  FBorderColor := TAlphaColors.Null;
  FBorderWidth := -1;
  FShowValue := True;
  FValueColor := TAlphaColors.Null;
  FVisible := True;
  inherited;
end;

procedure TCWSFMXProgressSection.Assign(Source: TPersistent);
var
  Section: TCWSFMXProgressSection;
begin
  if Source is TCWSFMXProgressSection then
  begin
    Section := TCWSFMXProgressSection(Source);
    FText := Section.Text;
    FValue := Section.Value;
    FValueText := Section.ValueText;
    FColor := Section.Color;
    FBorderColor := Section.BorderColor;
    FBorderWidth := Section.BorderWidth;
    FShowValue := Section.ShowValue;
    FValueColor := Section.ValueColor;
    FVisible := Section.Visible;
    FTag := Section.Tag;
    Changed(False);
  end
  else
    inherited;
end;

function TCWSFMXProgressSection.GetDisplayName: string;
begin
  if FText <> '' then
    Result := FText
  else
    Result := inherited GetDisplayName;
end;

function TCWSFMXProgressSection.IsValueStored: Boolean;
begin
  Result := FValue <> 0;
end;

function TCWSFMXProgressSection.EffectiveValue: Double;
begin
  if FVisible then
    Result := Max(0, FValue)
  else
    Result := 0;
end;

procedure TCWSFMXProgressSection.SetText(const AValue: string);
begin
  if FText <> AValue then
  begin
    FText := AValue;
    Changed(False);
  end;
end;

procedure TCWSFMXProgressSection.SetValue(const AValue: Double);
begin
  if FValue <> AValue then
  begin
    FValue := AValue;
    Changed(False);
  end;
end;

procedure TCWSFMXProgressSection.SetValueText(const AValue: string);
begin
  if FValueText <> AValue then
  begin
    FValueText := AValue;
    Changed(False);
  end;
end;

procedure TCWSFMXProgressSection.SetColor(const AValue: TAlphaColor);
begin
  if FColor <> AValue then
  begin
    FColor := AValue;
    Changed(False);
  end;
end;

procedure TCWSFMXProgressSection.SetBorderColor(const AValue: TAlphaColor);
begin
  if FBorderColor <> AValue then
  begin
    FBorderColor := AValue;
    Changed(False);
  end;
end;

function TCWSFMXProgressSection.IsBorderWidthStored: Boolean;
begin
  Result := FBorderWidth <> -1;
end;

procedure TCWSFMXProgressSection.SetBorderWidth(const AValue: Single);
var
  V: Single;
begin
  V := AValue;
  if V < 0 then
    V := -1;
  if FBorderWidth <> V then
  begin
    FBorderWidth := V;
    Changed(False);
  end;
end;

procedure TCWSFMXProgressSection.SetShowValue(const AValue: Boolean);
begin
  if FShowValue <> AValue then
  begin
    FShowValue := AValue;
    Changed(False);
  end;
end;

procedure TCWSFMXProgressSection.SetValueColor(const AValue: TAlphaColor);
begin
  if FValueColor <> AValue then
  begin
    FValueColor := AValue;
    Changed(False);
  end;
end;

procedure TCWSFMXProgressSection.SetVisible(const AValue: Boolean);
begin
  if FVisible <> AValue then
  begin
    FVisible := AValue;
    Changed(False);
  end;
end;

{ TCWSFMXProgressSections }

constructor TCWSFMXProgressSections.Create(const AOwner: TPersistent);
begin
  inherited Create(AOwner, TCWSFMXProgressSection);
end;

function TCWSFMXProgressSections.GetItem(Index: Integer): TCWSFMXProgressSection;
begin
  Result := TCWSFMXProgressSection(inherited GetItem(Index));
end;

function TCWSFMXProgressSections.Add: TCWSFMXProgressSection;
begin
  Result := TCWSFMXProgressSection(inherited Add);
end;

function TCWSFMXProgressSections.Add(const AText: string; const AValue: Double;
  const AColor: TAlphaColor): TCWSFMXProgressSection;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Text := AText;
    Result.Value := AValue;
    Result.Color := AColor;
  finally
    EndUpdate;
  end;
end;

function TCWSFMXProgressSections.Total: Double;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    Result := Result + Items[I].EffectiveValue;
end;

procedure TCWSFMXProgressSections.Update(Item: TCollectionItem);
begin
  inherited;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

{ TCWSFMXSectionProgress }

constructor TCWSFMXSectionProgress.Create(AOwner: TComponent);
var
  I: Integer;
begin
  inherited;
  for I := 0 to MetricCount - 1 do
    FMetrics[I] := DefaultMetrics[I];
  for I := 0 to ColorCount - 1 do
    FColors[I] := TAlphaColors.Null;
  FShowLegend := True;
  FAnimations := True;
  FOrientation := TOrientation.Horizontal;
  FSections := TCWSFMXProgressSections.Create(Self);
  FSections.OnChange := SectionsChanged;
  // Like the other progress controls: clicks reach the control below.
  HitTest := False;
  CanFocus := False;
  TabStop := False;
  DisabledOpacity := 1;
  SetSize(WinUISectionProgressDefaultWidth, WinUISectionProgressDefaultHeight);
end;

destructor TCWSFMXSectionProgress.Destroy;
begin
  FTimer.Free;
  FSections.OnChange := nil;
  FSections.Free;
  inherited;
end;

procedure TCWSFMXSectionProgress.Loaded;
begin
  inherited;
  SettleValues;
end;

procedure TCWSFMXSectionProgress.SetSections(const AValue: TCWSFMXProgressSections);
begin
  FSections.Assign(AValue);
end;

procedure TCWSFMXSectionProgress.SetShape(const AValue: TCWSFMXSectionShape);
begin
  if FShape <> AValue then
  begin
    FShape := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetOrientation(const AValue: TOrientation);
begin
  if FOrientation <> AValue then
  begin
    FOrientation := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetCap(const AValue: TCWSFMXSectionCap);
begin
  if FCap <> AValue then
  begin
    FCap := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetMaximum(const AValue: Double);
var
  V: Double;
begin
  V := Max(0, AValue);
  if FMaximum <> V then
  begin
    FMaximum := V;
    Repaint;
  end;
end;

function TCWSFMXSectionProgress.IsMaximumStored: Boolean;
begin
  Result := FMaximum <> 0;
end;

procedure TCWSFMXSectionProgress.SetShowLegend(const AValue: Boolean);
begin
  if FShowLegend <> AValue then
  begin
    FShowLegend := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetLegendPosition(const AValue: TCWSFMXSectionLegendPosition);
begin
  if FLegendPosition <> AValue then
  begin
    FLegendPosition := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetLegendColumns(const AValue: Integer);
var
  V: Integer;
begin
  V := Max(0, AValue);
  if FLegendColumns <> V then
  begin
    FLegendColumns := V;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetLegendValues(const AValue: TCWSFMXSectionLegendValues);
begin
  if FLegendValues <> AValue then
  begin
    FLegendValues := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetLegendMarker(const AValue: TCWSFMXSectionMarker);
begin
  if FLegendMarker <> AValue then
  begin
    FLegendMarker := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetShowValues(const AValue: Boolean);
begin
  if FShowValues <> AValue then
  begin
    FShowValues := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetValueKind(const AValue: TCWSFMXSectionLegendValues);
begin
  if FValueKind <> AValue then
  begin
    FValueKind := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetDecimalPlaces(const AValue: Integer);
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

procedure TCWSFMXSectionProgress.SetCenterText(const AValue: string);
begin
  if FCenterText <> AValue then
  begin
    FCenterText := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXSectionProgress.SetAnimations(const AValue: Boolean);
begin
  if FAnimations <> AValue then
  begin
    FAnimations := AValue;
    if not FAnimations then
      SettleValues;
  end;
end;

function TCWSFMXSectionProgress.GetMetric(const AIndex: Integer): Single;
begin
  Result := FMetrics[AIndex];
end;

procedure TCWSFMXSectionProgress.SetMetric(const AIndex: Integer; const AValue: Single);
var
  V: Single;
begin
  V := Max(0, AValue);
  if AIndex in [MetricTextSize, MetricValueSize] then
    V := Max(1, V);
  if FMetrics[AIndex] <> V then
  begin
    FMetrics[AIndex] := V;
    Repaint;
  end;
end;

function TCWSFMXSectionProgress.IsMetricStored(const AIndex: Integer): Boolean;
begin
  Result := FMetrics[AIndex] <> DefaultMetrics[AIndex];
end;

{ Version 1.0.19 wrote the metrics that are 0 as a bit mask; such forms still load. }

procedure TCWSFMXSectionProgress.ReadZeroMetrics(Reader: TReader);
var
  I, Mask: Integer;
begin
  Mask := Reader.ReadInteger;
  for I := 0 to MetricCount - 1 do
    if Mask and (1 shl I) <> 0 then
      SetMetric(I, 0);
end;

procedure TCWSFMXSectionProgress.DefineProperties(Filer: TFiler);
begin
  inherited;
  Filer.DefineProperty('ZeroMetrics', ReadZeroMetrics, nil, False);
end;

function TCWSFMXSectionProgress.GetColor(const AIndex: Integer): TAlphaColor;
begin
  Result := FColors[AIndex];
end;

procedure TCWSFMXSectionProgress.SetColor(const AIndex: Integer; const AValue: TAlphaColor);
begin
  if FColors[AIndex] <> AValue then
  begin
    FColors[AIndex] := AValue;
    if AIndex = AccentIndex then
      FPaletteValid := False;
    Repaint;
  end;
end;

function TCWSFMXSectionProgress.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    if TAlphaColorRec(FColors[AccentIndex]).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark,
        TCWSFMXAccentColors.FromColor(FColors[AccentIndex]));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXSectionProgress.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXSectionProgress.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXSectionProgress.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

{ Values and their slide }

function TCWSFMXSectionProgress.SlideProgress: Double;
var
  T: Double;
begin
  if not FSlideActive then
    Exit(1);
  T := (TCWSFMXAnimator.NowMs - FSlideStart) / SlideMs;
  if T >= 1 then
    Result := 1
  else
    Result := CubicBezier(0.1, 0.9, 0.2, 1, Max(0, T));
end;

function TCWSFMXSectionProgress.ShownValue(const ASection: TCWSFMXProgressSection): Double;
begin
  Result := ASection.FFrom + (ASection.FTarget - ASection.FFrom) * SlideProgress;
end;

procedure TCWSFMXSectionProgress.SettleValues;
var
  I: Integer;
begin
  FSlideActive := False;
  if FTimer <> nil then
    FTimer.Enabled := False;
  for I := 0 to FSections.Count - 1 do
  begin
    FSections[I].FTarget := FSections[I].EffectiveValue;
    FSections[I].FFrom := FSections[I].FTarget;
  end;
  Repaint;
end;

procedure TCWSFMXSectionProgress.SectionsChanged(Sender: TObject);
var
  I: Integer;
  Moved: Boolean;
  T: Double;
  Section: TCWSFMXProgressSection;
begin
  if csLoading in ComponentState then
    Exit;
  // The designer shows a still frame: no timers in the IDE.
  if not FAnimations or (csDesigning in ComponentState) or not ParentedVisible then
  begin
    SettleValues;
    Exit;
  end;
  Moved := False;
  for I := 0 to FSections.Count - 1 do
    Moved := Moved or (FSections[I].FTarget <> FSections[I].EffectiveValue);
  if Moved then
  begin
    // From where every section is now, also in the middle of a slide.
    T := SlideProgress;
    for I := 0 to FSections.Count - 1 do
    begin
      Section := FSections[I];
      Section.FFrom := Section.FFrom + (Section.FTarget - Section.FFrom) * T;
      Section.FTarget := Section.EffectiveValue;
    end;
    FSlideStart := TCWSFMXAnimator.NowMs;
    FSlideActive := True;
    if FTimer = nil then
    begin
      FTimer := TCWSFMXAnimationTimer.Create(Self);
      FTimer.OnTimer := TimerTick;
    end;
    FTimer.Enabled := True;
  end;
  Repaint;
end;

procedure TCWSFMXSectionProgress.TimerTick(Sender: TObject);
begin
  if SlideProgress >= 1 then
    SettleValues
  else if ParentedVisible then
    Repaint;
end;

function TCWSFMXSectionProgress.VisibleSections: TSections;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to FSections.Count - 1 do
    if FSections[I].Visible then
      Result := Result + [FSections[I]];
end;

function TCWSFMXSectionProgress.ShownSections(out ASum: Double): TSections;
var
  I: Integer;
  V: Double;
begin
  Result := nil;
  ASum := 0;
  for I := 0 to FSections.Count - 1 do
  begin
    V := ShownValue(FSections[I]);
    if V > 0 then
    begin
      Result := Result + [FSections[I]];
      ASum := ASum + V;
    end;
  end;
end;

{ Texts and colors }

function TCWSFMXSectionProgress.FormatNumber(const AValue: Double): string;
begin
  if FDecimalPlaces > 0 then
    Result := FormatFloat('0.' + StringOfChar('0', FDecimalPlaces), AValue)
  else
    Result := FormatFloat('0', AValue);
end;

function TCWSFMXSectionProgress.SectionValueText(const ASection: TCWSFMXProgressSection): string;
begin
  Result := ValueTextOf(ASection, FLegendValues);
end;

function TCWSFMXSectionProgress.ValueTextOf(const ASection: TCWSFMXProgressSection;
  const AKind: TCWSFMXSectionLegendValues): string;
var
  Whole: Double;
  Percent: string;
begin
  if AKind = lvNone then
    Exit('');
  if ASection.ValueText <> '' then
    Result := ASection.ValueText
  else
  begin
    Whole := Max(FMaximum, FSections.Total);
    if Whole > 0 then
      Percent := FormatNumber(Max(0, ASection.Value) / Whole * 100) + '%'
    else
      Percent := FormatNumber(0) + '%';
    case AKind of
      lvPercent: Result := Percent;
      lvValueAndPercent: Result := FormatNumber(ASection.Value) + ' (' + Percent + ')';
    else
      Result := FormatNumber(ASection.Value);
    end;
  end;
  if Assigned(FOnGetValueText) then
    FOnGetValueText(Self, ASection, Result);
end;

function TCWSFMXSectionProgress.SectionColor(const ASection: TCWSFMXProgressSection): TAlphaColor;
var
  N: Integer;
begin
  if not IsNull(ASection.Color) then
    Exit(ASection.Color);
  if not IsNull(FColors[ColorFill]) then
    Exit(FColors[ColorFill]);
  N := ASection.Index mod 8;
  case N of
    0: Result := Palette.AccentFillDefault;
    1: Result := Palette.SystemFillSuccess;
    2: Result := Palette.SystemFillCaution;
    3: Result := Palette.SystemFillCritical;
  else
    Result := MoreColors[Palette.IsDark, N - 4];
  end;
end;

function TCWSFMXSectionProgress.BorderOf(const ASection: TCWSFMXProgressSection): TAlphaColor;
begin
  Result := ASection.BorderColor;
  if IsNull(Result) then
    Result := FColors[ColorBorder];
end;

function TCWSFMXSectionProgress.BorderWidthOf(const ASection: TCWSFMXProgressSection): Single;
begin
  Result := ASection.BorderWidth;
  if Result < 0 then
    Result := FMetrics[MetricBorder];
end;

function TCWSFMXSectionProgress.TrackFill: TAlphaColor;
begin
  Result := FColors[ColorTrack];
  if IsNull(Result) then
    Result := Palette.ControlAltFillQuarternary;
end;

function TCWSFMXSectionProgress.Dim(const AColor: TAlphaColor): TAlphaColor;
begin
  // Disabled, the sections fade but can still be told apart.
  Result := AColor;
  if not AbsoluteEnabled then
    TAlphaColorRec(Result).A := Round(TAlphaColorRec(Result).A * DisabledAlpha);
end;

function TCWSFMXSectionProgress.Snap(const AValue: Single): Single;
var
  S: Single;
begin
  // Whole device pixels keep the straight ends and the gaps sharp.
  S := Canvas.Scale;
  if S <= 0 then
    S := 1;
  Result := Round(AValue * S) / S;
end;

{ Legend }

function TCWSFMXSectionProgress.MeasureLegend: TLegendLayout;
var
  Section: TCWSFMXProgressSection;
  W, TextSize, ValueSize: Single;
begin
  Result := Default(TLegendLayout);
  if not FShowLegend then
    Exit;
  Result.Items := VisibleSections;
  if Length(Result.Items) = 0 then
    Exit;
  TextSize := FMetrics[MetricTextSize];
  ValueSize := FMetrics[MetricValueSize];
  W := 0;
  for Section in Result.Items do
  begin
    W := Max(W, MeasureWinUIText(Section.Text, WinUIFontFamilyForSize(TextSize), TextSize,
      TFontWeight.Regular));
    if FLegendValues <> lvNone then
      W := Max(W, MeasureWinUIText(SectionValueText(Section), WinUIFontFamilyForSize(ValueSize), ValueSize,
        TFontWeight.Semibold));
  end;
  Result.ItemWidth := Ceil(W) + 1 + FMetrics[MetricMarkerSize] + MarkerGap;
  Result.ItemHeight := Max(FMetrics[MetricMarkerSize], Ceil(TextSize * LineHeightRatio));
  if FLegendValues <> lvNone then
    Result.ItemHeight := Result.ItemHeight + Ceil(ValueSize * LineHeightRatio);

  if FLegendPosition in [lgBottom, lgTop] then
  begin
    Result.Columns := FLegendColumns;
    if Result.Columns = 0 then
      Result.Columns := Max(1, Trunc((Width + LegendItemGap) / (Result.ItemWidth + LegendItemGap)));
    Result.Columns := Min(Result.Columns, Length(Result.Items));
    Result.Width := Width;
  end
  else
  begin
    Result.Columns := EnsureRange(FLegendColumns, 1, Length(Result.Items));
    Result.Width := Min(Width * SideLegendMaxShare,
      Result.Columns * (Result.ItemWidth + LegendItemGap) - LegendItemGap);
  end;
  Result.Rows := (Length(Result.Items) + Result.Columns - 1) div Result.Columns;
  // In a low control the rows move together before any is left out.
  Result.RowGap := LegendRowGap;
  if Result.Rows > 1 then
    Result.RowGap := EnsureRange((Height - Result.Rows * Result.ItemHeight) / (Result.Rows - 1), 0, LegendRowGap);
  Result.Height := Result.Rows * (Result.ItemHeight + Result.RowGap) - Result.RowGap;
end;

procedure TCWSFMXSectionProgress.PaintLegend(const ARect: TRectF; const ALayout: TLegendLayout);
var
  I: Integer;
  Step, X, Y, Marker, NameHeight, Right, Radius, TextSize, ValueSize: Single;
  Section: TCWSFMXProgressSection;
  NameColor, ValueColor: TAlphaColor;
  MarkerRect: TRectF;
  MarkerBorder: Single;
begin
  TextSize := FMetrics[MetricTextSize];
  ValueSize := FMetrics[MetricValueSize];
  Marker := FMetrics[MetricMarkerSize];
  NameColor := FColors[ColorLegendText];
  if IsNull(NameColor) then
    NameColor := Palette.TextFillSecondary;
  ValueColor := FColors[ColorLegendValue];
  if IsNull(ValueColor) then
    ValueColor := Palette.TextFillPrimary;
  if not AbsoluteEnabled then
  begin
    NameColor := Palette.TextFillDisabled;
    ValueColor := Palette.TextFillDisabled;
  end;
  NameHeight := Max(Marker, Ceil(TextSize * LineHeightRatio));
  // Columns of equal width; beside the progress the last one has no gap after it.
  if FLegendPosition in [lgBottom, lgTop] then
    Step := ARect.Width / ALayout.Columns
  else
    Step := (ARect.Width + LegendItemGap) / ALayout.Columns;
  for I := 0 to High(ALayout.Items) do
  begin
    Section := ALayout.Items[I];
    X := Snap(ARect.Left + (I mod ALayout.Columns) * Step);
    Y := Snap(ARect.Top + (I div ALayout.Columns) * (ALayout.ItemHeight + ALayout.RowGap));
    Right := Min(ARect.Right, X + Step - MarkerGap);
    // A row that does not fit is left out; nothing is painted outside the control.
    if (Y + ALayout.ItemHeight > Height + 1) or (X + Marker > Width) then
      Break;
    if Marker > 0 then
    begin
      MarkerRect := TRectF.Create(TPointF.Create(X, Y + (NameHeight - Marker) / 2), Marker, Marker);
      if FLegendMarker = smCircle then
        Radius := Marker / 2
      else
        Radius := Min(2, Marker / 2);
      MarkerBorder := Min(BorderWidthOf(Section), Marker / 4);
      DrawRoundRectBorder(Canvas, MarkerRect, TCWSFMXCornerRadii.Uniform(Radius),
        TRectF.Create(MarkerBorder, MarkerBorder, MarkerBorder, MarkerBorder),
        Dim(SectionColor(Section)), Dim(BorderOf(Section)), AbsoluteOpacity);
    end;
    X := X + Marker + MarkerGap;
    if Right <= X then
      Continue;
    DrawWinUIText(Canvas, TRectF.Create(X, Y, Right, Y + NameHeight), Section.Text,
      WinUIFontFamilyForSize(TextSize), TextSize, TFontWeight.Regular, NameColor, AbsoluteOpacity);
    if FLegendValues <> lvNone then
      DrawWinUIText(Canvas, TRectF.Create(X, Y + NameHeight, Right, Y + ALayout.ItemHeight),
        SectionValueText(Section), WinUIFontFamilyForSize(ValueSize), ValueSize, TFontWeight.Semibold,
        ValueColor, AbsoluteOpacity);
  end;
end;

{ Values on the sections }

function TCWSFMXSectionProgress.OnSectionText(const ASection: TCWSFMXProgressSection): string;
begin
  if FShowValues and ASection.Visible and ASection.ShowValue then
    Result := ValueTextOf(ASection, FValueKind)
  else
    Result := '';
end;

function TCWSFMXSectionProgress.ValueFontSize(const AThickness: Single): Single;
begin
  Result := FMetrics[MetricOnSectionSize];
  if Result > 0 then
  begin
    if Result * ValueHeightRatio > AThickness then
      Result := 0;
  end
  else
  begin
    Result := Min(ValueAutoSize, AThickness * ValueHeightRatio);
    if Result < ValueMinSize then
      Result := 0;
  end;
end;

function TCWSFMXSectionProgress.ValueWidth(const AText: string; const ASize: Single): Single;
begin
  Result := MeasureWinUIText(AText, WinUIFontFamilyForSize(ASize), ASize, TFontWeight.Semibold);
end;

function TCWSFMXSectionProgress.WidestValue(const ASize: Single): Single;
var
  I: Integer;
  S: string;
begin
  Result := 0;
  if ASize <= 0 then
    Exit;
  for I := 0 to FSections.Count - 1 do
  begin
    S := OnSectionText(FSections[I]);
    if S <> '' then
      Result := Max(Result, ValueWidth(S, ASize));
  end;
end;

function TCWSFMXSectionProgress.UprightValueSize(const AThickness: Single): Single;
var
  W: Single;
begin
  Result := FMetrics[MetricOnSectionSize];
  if Result > 0 then
    Exit;
  Result := ValueAutoSize;
  W := WidestValue(Result) + 1;
  if W > AThickness then
    Result := Result * AThickness / W;
  if Result < ValueMinSize then
    Result := 0;
end;

function TCWSFMXSectionProgress.ValueColorOn(const ASection: TCWSFMXProgressSection): TAlphaColor;
begin
  if not AbsoluteEnabled then
    Result := Palette.TextFillDisabled
  else if not IsNull(ASection.ValueColor) then
    Result := ASection.ValueColor
  else if not IsNull(FColors[ColorOnSection]) then
    Result := FColors[ColorOnSection]
  else
    Result := SelectedTextColor(SectionColor(ASection));
end;

function TCWSFMXSectionProgress.ValueColorBeside(const ASection: TCWSFMXProgressSection): TAlphaColor;
begin
  if not AbsoluteEnabled then
    Result := Palette.TextFillDisabled
  else if not IsNull(ASection.ValueColor) then
    Result := ASection.ValueColor
  else if not IsNull(FColors[ColorOnSection]) then
    Result := FColors[ColorOnSection]
  else
    Result := Palette.TextFillPrimary;
end;

procedure TCWSFMXSectionProgress.PaintValue(const ACenter: TPointF; const AText: string; const ASize: Single;
  const AColor: TAlphaColor);
var
  W: Single;
begin
  W := ValueWidth(AText, ASize) / 2 + 2;
  DrawWinUIText(Canvas, TRectF.Create(ACenter.X - W, ACenter.Y - ASize, ACenter.X + W, ACenter.Y + ASize),
    AText, WinUIFontFamilyForSize(ASize), ASize, TFontWeight.Semibold, AColor, AbsoluteOpacity,
    TTextAlign.Center, TTextAlign.Center);
end;

function TCWSFMXSectionProgress.ValueFitsIn(const ARect: TRectF; const ASection: TCWSFMXProgressSection;
  const ASize: Single): Boolean;
var
  S: string;
  PadX, PadY: Single;
begin
  Result := True;
  S := OnSectionText(ASection);
  if S = '' then
    Exit;
  // Some space to the ends of the section; across it the text may fill the bar.
  PadX := 0;
  PadY := 0;
  if FOrientation = TOrientation.Horizontal then
    PadX := 2 * ValuePadding
  else
    PadY := ValuePadding;
  Result := (ASize > 0) and (ValueWidth(S, ASize) + PadX <= ARect.Width)
    and (ASize * ValueHeightRatio + PadY <= ARect.Height);
end;

procedure TCWSFMXSectionProgress.PaintValueIn(const ARect: TRectF; const ASection: TCWSFMXProgressSection;
  const ASize: Single);
var
  S: string;
begin
  S := OnSectionText(ASection);
  if (S <> '') and ValueFitsIn(ARect, ASection, ASize) then
    PaintValue(ARect.CenterPoint, S, ASize, ValueColorOn(ASection));
end;

{ Bars and lines }

procedure TCWSFMXSectionProgress.GetAxes(const AArea: TRectF; out ALength, ACross: Single);
begin
  if FOrientation = TOrientation.Horizontal then
  begin
    ALength := AArea.Width;
    ACross := AArea.Height;
  end
  else
  begin
    ALength := AArea.Height;
    ACross := AArea.Width;
  end;
end;

function TCWSFMXSectionProgress.AxisRect(const AArea: TRectF;
  const AFrom, ATo, ACrossFrom, ACrossTo: Single): TRectF;
begin
  // Along the orientation from its start (left or bottom), and across it.
  if FOrientation = TOrientation.Horizontal then
    Result := TRectF.Create(AArea.Left + AFrom, AArea.Top + ACrossFrom, AArea.Left + ATo, AArea.Top + ACrossTo)
  else
    Result := TRectF.Create(AArea.Left + ACrossFrom, AArea.Bottom - ATo, AArea.Left + ACrossTo,
      AArea.Bottom - AFrom);
  Result := TRectF.Create(Snap(Result.Left), Snap(Result.Top), Snap(Result.Right), Snap(Result.Bottom));
end;

procedure TCWSFMXSectionProgress.PaintPiece(const ARect: TRectF; const ARadius: Single;
  const ARoundStart, ARoundEnd: Boolean; const AFill, ABorder: TAlphaColor; const ABorderWidth: Single);
var
  RStart, REnd, B: Single;
  Radii: TCWSFMXCornerRadii;
begin
  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  RStart := 0;
  REnd := 0;
  if ARoundStart then
    RStart := ARadius;
  if ARoundEnd then
    REnd := ARadius;
  // Corners: top left, top right, bottom right, bottom left.
  if FOrientation = TOrientation.Horizontal then
    Radii := TCWSFMXCornerRadii.Create(RStart, REnd, REnd, RStart)
  else
    Radii := TCWSFMXCornerRadii.Create(REnd, REnd, RStart, RStart);
  B := 0;
  if not IsNull(ABorder) then
    B := Min(ABorderWidth, Min(ARect.Width, ARect.Height) / 3);
  DrawRoundRectBorder(Canvas, ARect, Radii.Fit(TSizeF.Create(ARect.Width, ARect.Height)),
    TRectF.Create(B, B, B, B), AFill, ABorder, AbsoluteOpacity);
end;

procedure TCWSFMXSectionProgress.PaintBar(const AArea: TRectF);
var
  Parts: TSections;
  Sum, Whole: Double;
  Len, Cross, Thick, Radius, Gap, Free, Start, Finish, C0, TextSize: Single;
  R: TRectF;
  I, Pieces: Integer;
  HasTrack: Boolean;
begin
  GetAxes(AArea, Len, Cross);
  Thick := FMetrics[MetricStroke];
  if Thick = 0 then
  begin
    Thick := WinUISectionProgressBarSize;
    TextSize := Max(ValueAutoSize, FMetrics[MetricOnSectionSize]);
    if WidestValue(TextSize) > 0 then
    begin
      if FOrientation = TOrientation.Horizontal then
        Thick := Max(Thick, Ceil(TextSize * LineHeightRatio) + 4)
      else
        Thick := Max(Thick, Ceil(WidestValue(TextSize)) + 2 * ValuePadding);
    end;
  end;
  Thick := Min(Thick, Cross);
  C0 := (Cross - Thick) / 2;
  Radius := FMetrics[MetricRadius];
  if Radius = 0 then
    Radius := Thick / 2;
  Parts := ShownSections(Sum);
  if Sum <= 0 then
  begin
    PaintPiece(AxisRect(AArea, 0, Len, C0, C0 + Thick), Radius, FCap <> scFlat, FCap <> scFlat,
      Dim(TrackFill), TAlphaColors.Null, 0);
    Exit;
  end;
  Whole := Max(FMaximum, Sum);
  HasTrack := Whole - Sum > Whole * 1E-9;
  Pieces := Length(Parts) + Ord(HasTrack);
  Gap := FMetrics[MetricGap];
  // Many sections in a short bar: the gaps take at most half of it.
  if Pieces > 1 then
    Gap := Min(Gap, Len / 2 / (Pieces - 1));
  Free := Len - Gap * (Pieces - 1);
  if FOrientation = TOrientation.Horizontal then
    TextSize := ValueFontSize(Thick)
  else
    TextSize := UprightValueSize(Thick);
  Start := 0;
  for I := 0 to High(Parts) do
  begin
    Finish := Start + Free * ShownValue(Parts[I]) / Whole;
    R := AxisRect(AArea, Start, Finish, C0, C0 + Thick);
    PaintPiece(R, Radius,
      (FCap = scRoundAll) or ((FCap = scRound) and (I = 0)),
      (FCap = scRoundAll) or ((FCap = scRound) and (I = Pieces - 1)),
      Dim(SectionColor(Parts[I])), Dim(BorderOf(Parts[I])), BorderWidthOf(Parts[I]));
    PaintValueIn(R, Parts[I], TextSize);
    Start := Finish + Gap;
  end;
  if HasTrack then
    PaintPiece(AxisRect(AArea, Start, Len, C0, C0 + Thick), Radius, FCap = scRoundAll, FCap <> scFlat,
      Dim(TrackFill), TAlphaColors.Null, 0);
end;

procedure TCWSFMXSectionProgress.PaintBars(const AArea: TRectF);
var
  Items: TSections;
  I: Integer;
  Whole, Target: Double;
  Len, Cross, Gap, Slot, Thick, Radius, C0, TextSize, OutsideSize, Room, Finish, W: Single;
  IsLine, Outside, RoundStart, RoundEnd: Boolean;
  R: TRectF;
  S: string;
begin
  Items := VisibleSections;
  if Length(Items) = 0 then
  begin
    PaintBar(AArea);
    Exit;
  end;
  IsLine := FShape = spLines;
  GetAxes(AArea, Len, Cross);
  Whole := FMaximum;
  for I := 0 to High(Items) do
    Whole := Max(Whole, ShownValue(Items[I]));
  Gap := Min(FMetrics[MetricGap], Cross / 2 / Length(Items));
  Slot := (Cross - Gap * (Length(Items) - 1)) / Length(Items);
  Thick := FMetrics[MetricStroke];
  if Thick = 0 then
  begin
    if IsLine then
      Thick := WinUISectionProgressLineSize
    else
      Thick := Slot;
  end;
  Thick := Min(Thick, Slot);
  Radius := FMetrics[MetricRadius];
  if Radius = 0 then
  begin
    if IsLine then
      Radius := Thick / 2
    else
      Radius := WinUISectionProgressBarsRadius;
  end;
  Radius := Min(Radius, Thick / 2);
  // A bar stands on its base: scRound rounds only the far end. A line has two ends.
  RoundEnd := FCap <> scFlat;
  RoundStart := (FCap = scRoundAll) or (RoundEnd and IsLine);
  // A value on its bar has the thickness of the bar, one outside the whole slot.
  if FOrientation = TOrientation.Vertical then
  begin
    TextSize := UprightValueSize(Thick);
    OutsideSize := UprightValueSize(Slot);
  end
  else
  begin
    TextSize := ValueFontSize(Thick);
    OutsideSize := ValueFontSize(Slot);
  end;
  { All values on the bars or all after them, never a mix. Decided by the final
    values, so nothing jumps during a slide. }
  Outside := IsLine;
  if not IsLine and FShowValues then
  begin
    Target := FMaximum;
    for I := 0 to High(Items) do
      Target := Max(Target, Items[I].EffectiveValue);
    for I := 0 to High(Items) do
    begin
      Finish := 0;
      if Target > 0 then
        Finish := Len * Items[I].EffectiveValue / Target;
      if not ValueFitsIn(AxisRect(AArea, 0, Finish, 0, Thick), Items[I], TextSize) then
        Outside := True;
    end;
  end;
  Room := 0;
  if Outside and (WidestValue(OutsideSize) > 0) then
  begin
    // The bars and lines end before the values.
    if FOrientation = TOrientation.Horizontal then
      Room := Ceil(WidestValue(OutsideSize)) + ValueGap
    else
      Room := Ceil(OutsideSize * LineHeightRatio) + ValueGap / 2;
    if Room > Len / 2 then
      Room := 0;
  end;
  // No room after the bars: the values that fit stay on them.
  Outside := Room > 0;
  Len := Len - Room;
  for I := 0 to High(Items) do
  begin
    C0 := I * (Slot + Gap) + (Slot - Thick) / 2;
    if IsLine or not IsNull(FColors[ColorTrack]) then
      PaintPiece(AxisRect(AArea, 0, Len, C0, C0 + Thick), Radius, RoundStart, RoundEnd, Dim(TrackFill),
        TAlphaColors.Null, 0);
    if Whole > 0 then
      Finish := Len * ShownValue(Items[I]) / Whole
    else
      Finish := 0;
    R := AxisRect(AArea, 0, Finish, C0, C0 + Thick);
    PaintPiece(R, Radius, RoundStart, RoundEnd, Dim(SectionColor(Items[I])), Dim(BorderOf(Items[I])),
      BorderWidthOf(Items[I]));
    S := OnSectionText(Items[I]);
    if S = '' then
      Continue;
    if not Outside then
    begin
      if not IsLine then
        PaintValueIn(R, Items[I], TextSize);
    end
    else if FOrientation = TOrientation.Horizontal then
    begin
      // After the end of a bar; the values of the lines, which have a track, in a column.
      W := ValueWidth(S, OutsideSize);
      if IsLine then
        Finish := AArea.Right - W / 2
      else
        Finish := R.Right + ValueGap + W / 2;
      PaintValue(TPointF.Create(Finish, AArea.Top + C0 + Thick / 2), S, OutsideSize, ValueColorBeside(Items[I]));
    end
    else if ValueWidth(S, OutsideSize) <= Slot + Gap then
    begin
      if IsLine then
        Finish := AArea.Top + OutsideSize * LineHeightRatio / 2
      else
        Finish := R.Top - OutsideSize * LineHeightRatio / 2;
      PaintValue(TPointF.Create(AArea.Left + C0 + Thick / 2, Finish), S, OutsideSize, ValueColorBeside(Items[I]));
    end;
  end;
end;

{ Pie and ring }

procedure TCWSFMXSectionProgress.PaintSlice(const ACenter: TPointF; const AInner, AOuter, AFrom, ATo, AGap: Single;
  const AWhole, ARound: Boolean; const AFill, ABorder: TAlphaColor; const ABorderWidth: Single);
{ AFrom and ATo in degrees, clockwise from +X. The ends move in by half the gap
  in pixels at every radius, so the gaps have parallel sides. AWhole = the full
  circle, without ends. }
var
  Path: TPathData;
  Border, HalfGap, RIn, ROut: Single;
  First, Built: Boolean;

  procedure Add(const AR, AAngle: Single);
  var
    P: TPointF;
  begin
    P := TPointF.Create(ACenter.X + AR * Cos(DegToRad(AAngle)), ACenter.Y + AR * Sin(DegToRad(AAngle)));
    if First then
      Path.MoveTo(P)
    else
      Path.LineTo(P);
    First := False;
  end;

  procedure AddArc(const AR, A, B: Single);
  var
    I, N: Integer;
  begin
    N := Max(1, Ceil(Abs(B - A) / ArcStepDeg));
    for I := 0 to N do
      Add(AR, A + (B - A) * I / N);
  end;

  function GapAngle(const AR: Single): Single;
  begin
    if AR <= HalfGap then
      Result := 90
    else
      Result := RadToDeg(ArcSin(HalfGap / AR));
  end;

  { False = nothing is left of the slice. }
  function BuildRound: Boolean;
  var
    R, Half, A, B, CapAngle, T: Single;
    I: Integer;
  begin
    R := (RIn + ROut) / 2;
    Half := (ROut - RIn) / 2;
    A := AFrom + GapAngle(R);
    B := ATo - GapAngle(R);
    Result := B > A;
    if not Result then
      Exit;
    // A section shorter than its two caps gets flatter ones.
    CapAngle := Min(RadToDeg(Half / R), (B - A) / 2);
    A := A + CapAngle;
    B := B - CapAngle;
    AddArc(ROut, A, B);
    for I := 1 to CapSteps - 1 do
    begin
      T := Pi * I / CapSteps;
      Add(R + Half * Cos(T), B + CapAngle * Sin(T));
    end;
    AddArc(RIn, B, A);
    for I := CapSteps - 1 downto 1 do
    begin
      T := Pi * I / CapSteps;
      Add(R + Half * Cos(T), A - CapAngle * Sin(T));
    end;
  end;

  function BuildFlat: Boolean;
  var
    A, B, S, D: Single;
  begin
    A := AFrom + GapAngle(ROut);
    B := ATo - GapAngle(ROut);
    Result := B > A;
    if not Result then
      Exit;
    AddArc(ROut, A, B);
    if RIn > 0 then
    begin
      A := AFrom + GapAngle(RIn);
      B := ATo - GapAngle(RIn);
      if B < A then
      begin
        A := (AFrom + ATo) / 2;
        B := A;
      end;
      AddArc(RIn, B, A);
    end
    else
    begin
      // The tip of a pie slice: where its two moved sides meet.
      S := Sin(DegToRad((ATo - AFrom) / 2));
      D := 0;
      if S > 0.001 then
        D := Min(HalfGap / S, ROut);
      Add(D, (AFrom + ATo) / 2);
    end;
  end;

begin
  if ATo <= AFrom then
    Exit;
  // The border lies inside the slice: its stroke is centred on the outline.
  Border := 0;
  if not IsNull(ABorder) then
    Border := Min(ABorderWidth, (AOuter - AInner) / 3);
  HalfGap := (AGap + Border) / 2;
  ROut := AOuter - Border / 2;
  RIn := 0;
  if AInner > 0 then
    RIn := AInner + Border / 2;
  if ROut <= RIn then
    Exit;
  Path := TPathData.Create;
  try
    First := True;
    if not AWhole then
    begin
      if ARound and (RIn > 0) then
        Built := BuildRound
      else
        Built := BuildFlat;
      if not Built then
        Exit;
      Path.ClosePath;
    end
    else
    begin
      AddArc(ROut, 0, 360);
      Path.ClosePath;
      if RIn > 0 then
      begin
        // The other direction makes a hole.
        First := True;
        AddArc(RIn, 360, 0);
        Path.ClosePath;
      end;
    end;
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := AFill;
    Canvas.FillPath(Path, AbsoluteOpacity);
    if Border > 0 then
    begin
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Color := ABorder;
      Canvas.Stroke.Thickness := Border;
      Canvas.Stroke.Cap := TStrokeCap.Flat;
      Canvas.Stroke.Join := TStrokeJoin.Round;
      Canvas.Stroke.Dash := TStrokeDash.Solid;
      Canvas.DrawPath(Path, AbsoluteOpacity);
    end;
  finally
    Path.Free;
  end;
end;

function TCWSFMXSectionProgress.RingInner(const AOuter: Single; const AWide: Boolean): Single;
var
  Thick: Single;
begin
  if FShape <> spCircle then
    Exit(0);
  Thick := FMetrics[MetricStroke];
  if Thick = 0 then
  begin
    Thick := AOuter * 2 * WinUISectionProgressRingRatio;
    // Room for the widest value, as long as the ring keeps a hole.
    if AWide and FShowValues then
      Thick := Max(Thick, Min(AOuter * 0.6,
        WidestValue(Max(ValueAutoSize, FMetrics[MetricOnSectionSize])) + 2 * ValuePadding));
  end;
  Result := Max(0, AOuter - Thick);
end;

function TCWSFMXSectionProgress.RoundValueFits(const AText: string; const ASize, AInner, AOuter, AFrom, ATo: Single;
  const AWhole: Boolean; out APoint: TPointF): Boolean;
var
  R, Middle, HalfW, HalfH, Dist, Angle, Limit: Single;
  Q: TPointF;
  I, J: Integer;
begin
  Middle := (AFrom + ATo) / 2;
  if AInner > 0 then
    R := (AInner + AOuter) / 2
  else if AWhole then
    R := 0
  else
    // Further out in a narrow slice, where it is wider.
    R := AOuter * EnsureRange(0.72 - (ATo - AFrom) / 1200, 0.55, 0.72);
  APoint := TPointF.Create(R * Cos(DegToRad(Middle)), R * Sin(DegToRad(Middle)));
  if ASize * ValueHeightRatio > AOuter - AInner then
    Exit(False);
  HalfW := ValueWidth(AText, ASize) / 2;
  HalfH := ASize * ValueHeightRatio / 2;
  // The corners and the middles of the sides of the text have to lie on the slice.
  Limit := (ATo - AFrom) / 2;
  for I := -1 to 1 do
    for J := -1 to 1 do
    begin
      Q := TPointF.Create(APoint.X + I * HalfW, APoint.Y + J * HalfH);
      Dist := Sqrt(Sqr(Q.X) + Sqr(Q.Y));
      if (Dist > AOuter - 1) or ((AInner > 0) and (Dist < AInner + 1)) then
        Exit(False);
      if AWhole then
        Continue;
      Angle := RadToDeg(ArcTan2(Q.Y, Q.X)) - Middle;
      while Angle > 180 do
        Angle := Angle - 360;
      while Angle < -180 do
        Angle := Angle + 360;
      if Abs(Angle) > Limit then
        Exit(False);
    end;
  Result := True;
end;

function TCWSFMXSectionProgress.RoundValuesFit(const AOuter: Single; const AWide: Boolean): Boolean;
var
  I: Integer;
  Whole, V: Double;
  Angle, Next, Inner: Single;
  S: string;
  P: TPointF;
begin
  Result := True;
  Whole := Max(FMaximum, FSections.Total);
  if not FShowValues or (Whole <= 0) then
    Exit;
  Inner := RingInner(AOuter, AWide);
  Angle := -90;
  for I := 0 to FSections.Count - 1 do
  begin
    V := FSections[I].EffectiveValue;
    if V <= 0 then
      Continue;
    Next := Angle + 360 * V / Whole;
    S := OnSectionText(FSections[I]);
    if (S <> '') and not RoundValueFits(S, RoundValueSize, Inner, AOuter, Angle, Next, V >= Whole, P) then
      Exit(False);
    Angle := Next;
  end;
end;

procedure TCWSFMXSectionProgress.PaintOutsideValues(const ACenter: TPointF; const AOuter: Single;
  const ASections: TSections; const AAngles: TArray<Single>);
const
  MaxPasses = 200;
var
  Angles, Widths: TArray<Single>;
  Texts: TArray<string>;
  Size, HalfH, Turn: Single;

  function Center(const AIndex: Integer): TPointF;
  var
    C, S, D: Single;
  begin
    // The nearer side of the text keeps OutsideGap to the circle.
    C := Cos(DegToRad(Angles[AIndex]));
    S := Sin(DegToRad(Angles[AIndex]));
    D := AOuter + OutsideGap + Widths[AIndex] / 2 * Abs(C) + HalfH * Abs(S);
    Result := TPointF.Create(D * C, D * S);
  end;

  function Overlap(const A, B: Integer): Boolean;
  var
    P, Q: TPointF;
  begin
    P := Center(A);
    Q := Center(B);
    Result := (Abs(P.X - Q.X) < (Widths[A] + Widths[B]) / 2 + 3) and (Abs(P.Y - Q.Y) < 2 * HalfH + 3);
  end;

var
  I, J, N, Pass: Integer;
  Moved: Boolean;
begin
  N := Length(ASections);
  Size := RoundValueSize;
  HalfH := Size * ValueHeightRatio / 2;
  Angles := Copy(AAngles);
  SetLength(Widths, N);
  SetLength(Texts, N);
  for I := 0 to N - 1 do
  begin
    Texts[I] := OnSectionText(ASections[I]);
    Widths[I] := ValueWidth(Texts[I], Size);
  end;
  // Neighbours that overlap move apart along the circle, half a degree each.
  if N > 1 then
    for Pass := 1 to MaxPasses do
    begin
      Moved := False;
      for I := 0 to N - 1 do
      begin
        J := (I + 1) mod N;
        // The way from I on to J; the far way round would push them together.
        Turn := Angles[J] - Angles[I];
        if J < I then
          Turn := Turn + 360;
        if (Turn <= 180) and Overlap(I, J) then
        begin
          Angles[I] := Angles[I] - 0.5;
          Angles[J] := Angles[J] + 0.5;
          Moved := True;
        end;
      end;
      if not Moved then
        Break;
    end;
  for I := 0 to N - 1 do
    PaintValue(ACenter + Center(I), Texts[I], Size, ValueColorBeside(ASections[I]));
end;

procedure TCWSFMXSectionProgress.PaintRound(const AArea: TRectF);
var
  Parts, OutsideParts: TSections;
  OutsideAngles: TArray<Single>;
  I: Integer;
  Sum, Whole: Double;
  Full, Outer, Inner, Gap, Angle, Next: Single;
  Pieces: Integer;
  C, P: TPointF;
  HasTrack, Rounded, Outside, Wide: Boolean;
  S: string;
begin
  Full := Min(AArea.Width, AArea.Height) / 2;
  Outer := Full;
  Wide := RoundValuesFit(Full, True);
  // All values on the slices or all around the circle, never a mix. A ring that
  // is too small for its values keeps its normal thickness.
  Outside := not Wide and not RoundValuesFit(Full, False);
  if Outside then
  begin
    // A smaller circle leaves room for the values around it.
    Outer := Min(AArea.Width / 2 - WidestValue(RoundValueSize), AArea.Height / 2 - RoundValueSize * ValueHeightRatio)
      - OutsideGap - 1;
    Outer := Min(Outer, Full);
    if Outer < Full * OutsideMinShare then
    begin
      Outer := Full;
      Outside := False;
      Wide := True;
    end;
  end;
  C := AArea.CenterPoint;
  Inner := RingInner(Outer, Wide);
  Parts := ShownSections(Sum);
  Whole := Max(FMaximum, Sum);
  HasTrack := (Sum <= 0) or (Whole - Sum > Whole * 1E-9);
  Pieces := Length(Parts) + Ord(HasTrack);
  // As in the bar, the gaps take at most half of the circle.
  Gap := Min(FMetrics[MetricGap], Pi * (Outer + Inner) / 2 / Max(1, Pieces));
  Rounded := FCap <> scFlat;
  // Clockwise from the top.
  Angle := -90;
  for I := 0 to High(Parts) do
  begin
    Next := Angle + 360 * ShownValue(Parts[I]) / Whole;
    PaintSlice(C, Inner, Outer, Angle, Next, Gap, Pieces = 1, Rounded, Dim(SectionColor(Parts[I])),
      Dim(BorderOf(Parts[I])), BorderWidthOf(Parts[I]));
    Angle := Next;
  end;
  if HasTrack then
    PaintSlice(C, Inner, Outer, Angle, 270, Gap, Pieces = 1, Rounded, Dim(TrackFill), TAlphaColors.Null, 0);

  // The values after all slices: a neighbour never covers one.
  OutsideParts := nil;
  OutsideAngles := nil;
  Angle := -90;
  for I := 0 to High(Parts) do
  begin
    Next := Angle + 360 * ShownValue(Parts[I]) / Whole;
    S := OnSectionText(Parts[I]);
    if S <> '' then
    begin
      if Outside then
      begin
        OutsideParts := OutsideParts + [Parts[I]];
        OutsideAngles := OutsideAngles + [(Angle + Next) / 2];
      end
      else
      begin
        // Without room around a tiny circle the value stays on it in any case.
        RoundValueFits(S, RoundValueSize, Inner, Outer, Angle, Next, Pieces = 1, P);
        PaintValue(C + P, S, RoundValueSize, ValueColorOn(Parts[I]));
      end;
    end;
    Angle := Next;
  end;
  if OutsideParts <> nil then
    PaintOutsideValues(C, Outer, OutsideParts, OutsideAngles);
  if Inner > 0 then
    PaintCenterText(C, Inner);
end;

function TCWSFMXSectionProgress.RoundValueSize: Single;
begin
  Result := FMetrics[MetricOnSectionSize];
  if Result = 0 then
    Result := ValueAutoSize;
end;

procedure TCWSFMXSectionProgress.PaintCenterText(const ACenter: TPointF; const AInner: Single);
var
  S: string;
  Size, W, MaxWidth: Single;
  TextColor: TAlphaColor;
begin
  if FCenterText = '' then
    Exit;
  S := StringReplace(FCenterText, '{total}', FormatNumber(FSections.Total), [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '{max}', FormatNumber(Max(FMaximum, FSections.Total)), [rfReplaceAll, rfIgnoreCase]);
  S := StringReplace(S, '{count}', IntToStr(Length(VisibleSections)), [rfReplaceAll, rfIgnoreCase]);
  // The size follows the ring and shrinks until the text fits.
  Size := AInner * 0.6;
  if Size < 1 then
    Exit;
  MaxWidth := AInner * 2 * 0.8;
  W := MeasureWinUIText(S, WinUIFontFamilyForSize(Size), Size, TFontWeight.Semibold);
  if W > MaxWidth then
    Size := Max(1, Size * MaxWidth / W);
  TextColor := FColors[ColorLegendValue];
  if IsNull(TextColor) then
    TextColor := Palette.TextFillPrimary;
  if not AbsoluteEnabled then
    TextColor := Palette.TextFillDisabled;
  DrawWinUIText(Canvas, TRectF.Create(ACenter.X - AInner, ACenter.Y - AInner, ACenter.X + AInner,
    ACenter.Y + AInner), S, WinUIFontFamilyForSize(Size), Size, TFontWeight.Semibold, TextColor,
    AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
end;

procedure TCWSFMXSectionProgress.Paint;
var
  Legend: TLegendLayout;
  Area, LegendRect: TRectF;
  Space: Single;
begin
  Area := LocalRect;
  Legend := MeasureLegend;
  if Legend.Columns > 0 then
  begin
    Space := FMetrics[MetricLegendSpacing];
    LegendRect := Area;
    case FLegendPosition of
      lgBottom:
        begin
          LegendRect.Top := Max(Area.Top, Area.Bottom - Legend.Height);
          Area.Bottom := LegendRect.Top - Space;
        end;
      lgTop:
        begin
          LegendRect.Bottom := Area.Top + Legend.Height;
          Area.Top := LegendRect.Bottom + Space;
        end;
      lgLeft:
        begin
          LegendRect.Right := Area.Left + Legend.Width;
          Area.Left := LegendRect.Right + Space;
        end;
      lgRight:
        begin
          LegendRect.Left := Area.Right - Legend.Width;
          Area.Right := LegendRect.Left - Space;
        end;
    end;
    if FLegendPosition in [lgLeft, lgRight] then
    begin
      LegendRect.Top := Max(0, (Height - Legend.Height) / 2);
      LegendRect.Bottom := LegendRect.Top + Legend.Height;
    end;
    PaintLegend(LegendRect, Legend);
  end;
  if (Area.Right - Area.Left < 1) or (Area.Bottom - Area.Top < 1) then
    Exit;
  case FShape of
    spBar: PaintBar(Area);
    spBars, spLines: PaintBars(Area);
  else
    PaintRound(Area);
  end;
end;

end.
