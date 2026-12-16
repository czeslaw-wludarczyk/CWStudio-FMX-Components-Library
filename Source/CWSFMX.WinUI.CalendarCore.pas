//////////////////////////////////////////////////////////////////////////
//
//  CWStudio FMX Components Library - WinUI 3 style controls
//
//////////////////////////////////////////////////////////////////////////

unit CWSFMX.WinUI.CalendarCore;

{ Control independent core of the WinUI CalendarView: state (displayed period,
  mode, selection, hover / pressed / focus item), painting, hit testing and the
  mouse / keyboard / wheel behaviour. TCWSFMXCalendarView (a control) and the
  flyout of TCWSFMXCalendarDatePicker (a native popup window that cannot host
  FMX controls) both draw and drive the same core.

  Layout (100 % scale, measured on WinUI Gallery): the view is 300 x 352 px.
  The header row holds the mode button and the previous / next buttons, a
  divider lies under it. Month mode: a row of day names and 6 weeks of 40 px
  day cells on a 42 px pitch. Year and decade mode: 4 x 4 items in a grid of
  73.5 x 74 px cells. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.SysUtils, FMX.Types, FMX.Graphics,
  CWSFMX.WinUI.Theme;

type
  /// <summary>What the view shows: the days of a month, the months of a year or
  /// the years of a decade.</summary>
  TCWSFMXCalendarMode = (cmMonth, cmYear, cmDecade);

  /// <summary>How days are selected.</summary>
  TCWSFMXCalendarSelectionMode = (csmNone, csmSingle);

  /// <summary>First day of the week of a calendar.</summary>
  TCWSFMXFirstDayOfWeek = (fdwSystem, fdwMonday, fdwTuesday, fdwWednesday, fdwThursday, fdwFriday,
    fdwSaturday, fdwSunday);

  /// <summary>The change of the view that runs: the zoom of a change of mode or the slide of a paged year or decade.</summary>
  TCWSFMXCalendarTransition = (ctNone, ctZoomOut, ctZoomIn, ctSlide);

  /// <summary>Part of the view under a point.</summary>
  TCWSFMXCalendarPart = (cpNone, cpHeader, cpPrevious, cpNext, cpItem);

  /// <summary>Address of a part: the part and, for an item, its index.</summary>
  TCWSFMXCalendarHit = record
    Part: TCWSFMXCalendarPart;
    Item: Integer;
    class function Make(const APart: TCWSFMXCalendarPart; const AItem: Integer = -1): TCWSFMXCalendarHit; static;
    function Equals(const AOther: TCWSFMXCalendarHit): Boolean;
  end;

  TCWSFMXCalendarCore = class
  public const
    ViewWidth = 300;
    ViewHeight = 352;
    HeaderButtonRect: TRectF = (Left: 8; Top: 7; Right: 212; Bottom: 43);
    PreviousButtonRect: TRectF = (Left: 218; Top: 7; Right: 252; Bottom: 43);
    NextButtonRect: TRectF = (Left: 258; Top: 7; Right: 292; Bottom: 43);
    DividerY = 50;
    DayNamesY = 54;
    DayNamesHeight = 40;
    DayGridX = 4;
    DayGridY = 98;
    DayCellSize = 40;
    DayCellPitch = 42;
    DayRows = 6;
    ItemGridX = 3;
    ItemGridY = 54;
    ItemCellWidth = 73.5;
    ItemCellHeight = 74;
  strict private
    FMode: TCWSFMXCalendarMode;
    FFirstRow: TDate;          // first day of the top week row (month mode)
    FYear: Integer;            // year shown in year mode
    FDecade: Integer;          // first year of the decade shown in decade mode
    FSelectedDate: TDate;      // 0 = none
    FSelectionMode: TCWSFMXCalendarSelectionMode;
    FFocusDate: TDate;
    FMinDate: TDate;
    FMaxDate: TDate;
    FFirstDayOfWeek: Integer;  // 1 = Monday ... 7 = Sunday (ISO, DayOfTheWeek)
    FToday: TDate;
    FHot: TCWSFMXCalendarHit;
    FPressed: TCWSFMXCalendarHit;
    FFocused: Boolean;
    FFocusVisible: Boolean;
    FDayNames: array[0..6] of string;
    FMonthNames: array[1..12] of string;
    FMonthAbbr: array[1..12] of string;
    FLocale: string;
    FScratch: array of TBitmap;   // one bitmap per shape of a paint pass: the canvas keeps the texture of each
    FScratchUsed: Integer;
    FCellBitmap: TBitmap;
    FOnInvalidate: TProc;
    FOnSelectionChanged: TProc;
    FOnDisplayChanged: TProc;
    // Animation. The month grid scrolls: FScrollFrom is the distance in px the grid starts away from its
    // place and eases to 0; FCurScroll is its value at the last UpdateAnimation. A change of mode (zoom)
    // or the paging of a year or a decade (slide) fades or moves a snapshot of the content as it was.
    FAnimate: Boolean;
    FScrollFrom: Single;
    FScrollStart: Double;
    FCurScroll: Single;
    FTransition: TCWSFMXCalendarTransition;
    FTransitionStart: Double;
    FSlideDir: Integer;
    FSnapshot: TBitmap;
    FHasPaint: Boolean;
    FPaintScale: Single;
    FLastPalette: TCWSFMXPalette;
    FLastExact: Boolean;
    FMouseX: Single;
    FMouseY: Single;
    FMouseIn: Boolean;
    FWheelAcc: Single;
    FShowBorder: Boolean;
    FShowGroupLabels: Boolean;
    FBandColor: TAlphaColor;
    FScaleOverride: Single;
    FOnDayActivated: TProc;
    procedure UpdateAnimation;
    procedure ScrollTo(const ANewFirstRow: TDate);
    procedure BeginZoom(const AZoomOut: Boolean);
    procedure BeginSlide(const ADir: Integer);
    procedure ChangeMode(const AMode: TCWSFMXCalendarMode; const AAnimated: Boolean);
    function CaptureSnapshot: Boolean;
    procedure RefreshHot;
    function ShownDate: TDate;
    procedure PaintParts(const ACanvas: TCanvas; const AOrigin: TPointF; const APalette: TCWSFMXPalette;
      const AExact: Boolean; const AOpacity: Single; const AChrome, AContent: Boolean;
      const AContentOpacity: Single);
    procedure SetMode(const AValue: TCWSFMXCalendarMode);
    procedure SetSelectedDate(const AValue: TDate);
    procedure SetFirstDayOfWeek(const AValue: Integer);
    procedure SetFocused(const AValue: Boolean);
    procedure SetLocale(const AValue: string);
    function GetDisplayDate: TDate;
    procedure SetDisplayDate(const AValue: TDate);
    procedure SetMinDate(const AValue: TDate);
    procedure SetMaxDate(const AValue: TDate);
    procedure SetToday(const AValue: TDate);
    /// <summary>A bitmap of AWidth x AHeight for one shape of the current paint pass.</summary>
    function ScratchBitmap(const AWidth, AHeight: Integer): TBitmap;
    procedure Invalidate;
    procedure DisplayChanged;
    procedure LoadDayNames;
    procedure SetHot(const AHit: TCWSFMXCalendarHit);
    function WeekStart(const ADate: TDate): TDate;
    function ClampDate(const ADate: TDate): TDate;
    function ItemCount: Integer;
    function ItemDate(const AIndex: Integer): TDate;
    function ItemIndexOfDate(const ADate: TDate): Integer;
    function ItemEnabled(const AIndex: Integer): Boolean;
    function ItemOutOfScope(const AIndex: Integer): Boolean;
    function ItemRect(const AIndex: Integer): TRectF;
    function ItemCircleRect(const AIndex: Integer): TRectF;
    function ItemText(const AIndex: Integer): string;
    function ItemGroupLabel(const AIndex: Integer): string;
    function HeaderText: string;
    function HeaderEnabled: Boolean;
    function NavigationEnabled(const ANext: Boolean): Boolean;
    function IsCurrentItem(const AIndex: Integer): Boolean;
    function IsSelectedItem(const AIndex: Integer): Boolean;
    function IsFocusItem(const AIndex: Integer): Boolean;
    procedure ActivateItem(const AIndex: Integer);
    procedure Navigate(const ANext: Boolean);
    procedure MoveFocus(const ADays, AMonths: Integer);
    procedure EnsureVisible(const ADate: TDate);
    procedure PaintDayCircles(const ACanvas: TCanvas; const ARect: TRectF; const AHover, ATodayFill: TAlphaColor;
      const ARing: TAlphaColor; const AIsToday, ASelected: Boolean; const AExact: Boolean;
      const AOpacity: Single);
    procedure PaintItemCircle(const ACanvas: TCanvas; const ARect: TRectF; const AColor: TAlphaColor;
      const AExact: Boolean; const AOpacity: Single);
    procedure FillCornerRect(const ACanvas: TCanvas; const ARect: TRectF; const AColor: TAlphaColor;
      const AExact: Boolean; const AOpacity: Single);
    procedure PaintBorder(const ACanvas: TCanvas; const ARect: TRectF; const AColor: TAlphaColor;
      const AExact: Boolean; const AOpacity: Single);
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>First day of the week of the Windows locale (1 = Monday ... 7 = Sunday).</summary>
    class function SystemFirstDay(const ALocale: string = ''): Integer; static;

    /// <summary>Draws the view with its top left corner at AOrigin. AExact draws the
    /// measured pixels (100 % scale, whole pixels); otherwise vector shapes.</summary>
    procedure Paint(const ACanvas: TCanvas; const AOrigin: TPointF; const APalette: TCWSFMXPalette;
      const AExact: Boolean; const AOpacity: Single);

    /// <summary>Part of the view under (X, Y), in view coordinates.</summary>
    function HitTest(const X, Y: Single): TCWSFMXCalendarHit;

    procedure MouseMove(const X, Y: Single);
    procedure MouseDown(const X, Y: Single);
    procedure MouseUp(const X, Y: Single);
    procedure MouseLeave;
    /// <summary>Scrolls by whole weeks (month mode) or pages (year, decade).</summary>
    procedure MouseWheel(const ADelta: Integer);
    /// <summary>Handles a navigation key; True when it was used.</summary>
    function KeyDown(var AKey: Word; const AShift: TShiftState): Boolean;

    /// <summary>Shows today's month in month mode with nothing hot or pressed.</summary>
    procedure ResetView;

    /// <summary>True while a scroll, zoom or slide runs; the host calls Tick on a timer of about 15 ms
    /// and repaints until it returns False.</summary>
    function Animating: Boolean;
    /// <summary>Advances the animation clock; True while it still runs.</summary>
    function Tick: Boolean;
    /// <summary>Animates scrolling and the change of the view; on by default.</summary>
    property Animate: Boolean read FAnimate write FAnimate;

    property Mode: TCWSFMXCalendarMode read FMode write SetMode;
    /// <summary>The month shown in month mode (any date of it), the year in year
    /// mode and the decade in decade mode.</summary>
    property DisplayDate: TDate read GetDisplayDate write SetDisplayDate;
    property SelectedDate: TDate read FSelectedDate write SetSelectedDate;
    property SelectionMode: TCWSFMXCalendarSelectionMode read FSelectionMode write FSelectionMode;
    property MinDate: TDate read FMinDate write SetMinDate;
    property MaxDate: TDate read FMaxDate write SetMaxDate;
    /// <summary>1 = Monday ... 7 = Sunday.</summary>
    property FirstDayOfWeek: Integer read FFirstDayOfWeek write SetFirstDayOfWeek;
    property Today: TDate read FToday write SetToday;
    /// <summary>Locale name of the day and month names ('en-US'); empty takes the one of the user.</summary>
    property Locale: string read FLocale write SetLocale;
    property Focused: Boolean read FFocused write SetFocused;
    property FocusVisible: Boolean read FFocusVisible write FFocusVisible;
    property OnInvalidate: TProc read FOnInvalidate write FOnInvalidate;
    property OnSelectionChanged: TProc read FOnSelectionChanged write FOnSelectionChanged;
    property OnDisplayChanged: TProc read FOnDisplayChanged write FOnDisplayChanged;
    /// <summary>A day was picked in month mode (also the one that is already selected).</summary>
    property OnDayActivated: TProc read FOnDayActivated write FOnDayActivated;
    /// <summary>Draws the 1 px border of the view (the flyout of a date picker draws its own).</summary>
    property ShowBorder: Boolean read FShowBorder write FShowBorder;
    /// <summary>Month names over the first day of a month and the like (IsGroupLabelVisible); the flyout of a date picker has none.</summary>
    property ShowGroupLabels: Boolean read FShowGroupLabels write FShowGroupLabels;
    /// <summary>Color of the strip behind the day names; Null (the default) paints none.</summary>
    property BandColor: TAlphaColor read FBandColor write FBandColor;
    /// <summary>Pixels per design unit of the canvas when the host draws through a matrix (a popup); 0 takes the scale of the canvas.</summary>
    property ScaleOverride: Single read FScaleOverride write FScaleOverride;
  end;

implementation

uses
  System.Math, System.Math.Vectors, System.DateUtils, Winapi.Windows, FMX.Utils, FMX.TextLayout,
  CWSFMX.WinUI.Graphics, CWSFMX.WinUI.CalendarTables, CWSFMX.WinUI.Animator;

const
  WinUICalendarHeaderTextSize = WinUITypeBodySize;
  WinUICalendarDayNameSize = WinUITypeCaptionSize;
  WinUICalendarGroupLabelSize = 8;
  WinUICalendarHeaderPadding = 8;
  // WinUI lays the day name blocks out by the width of the full names, which puts the centers of
  // the short names up to 3 px off the columns of the days; measured on WinUI Gallery (en-US).
  WinUICalendarDayNameShift: array[0..6] of Single = (0, 1, 3, 3, 4, 2, 1);
  // Timing measured on WinUI Gallery: the month grid scrolls ~220 ms with an ease-out; a change of mode fades
  // the old content out in 100 ms (scale 1 to 0.8 going up, 1 to 1.2 going down) and fades the new one in
  // from 150 ms on, over 250 ms, from the opposite scale; a paged year slides by 3 rows in ~220 ms.
  WinUICalendarScrollMs = 220;
  WinUICalendarZoomOutMs = 100;
  WinUICalendarZoomInDelayMs = 150;
  WinUICalendarZoomInMs = 250;
  WinUICalendarZoomFar = 1.2;
  WinUICalendarZoomNear = 0.8;
  WinUICalendarSlideMs = 220;
  WinUICalendarSlideDistance = 222;
  WinUICalendarMaxScroll = 14 * 42;

{ TCWSFMXCalendarHit }

class function TCWSFMXCalendarHit.Make(const APart: TCWSFMXCalendarPart; const AItem: Integer): TCWSFMXCalendarHit;
begin
  Result.Part := APart;
  Result.Item := AItem;
end;

function TCWSFMXCalendarHit.Equals(const AOther: TCWSFMXCalendarHit): Boolean;
begin
  Result := (Part = AOther.Part) and (Item = AOther.Item);
end;

{ Locale }

function LocaleText(const AType: Cardinal; const ALocale: string): string;
var
  Buf: array[0..127] of WideChar;
  Name: PWideChar;
begin
  if ALocale = '' then
    Name := nil
  else
    Name := PWideChar(ALocale);
  if GetLocaleInfoEx(Name, AType, @Buf[0], Length(Buf)) > 0 then
    Result := PWideChar(@Buf[0])
  else
    Result := '';
end;

function SystemFirstDayOfWeek(const ALocale: string = ''): Integer;
var
  S: string;
begin
  // LOCALE_IFIRSTDAYOFWEEK: 0 = Monday ... 6 = Sunday.
  S := LocaleText(LOCALE_IFIRSTDAYOFWEEK, ALocale);
  Result := StrToIntDef(S, 6) + 1;
end;

{ TCWSFMXCalendarCore }

class function TCWSFMXCalendarCore.SystemFirstDay(const ALocale: string): Integer;
begin
  Result := SystemFirstDayOfWeek(ALocale);
end;

constructor TCWSFMXCalendarCore.Create;
begin
  inherited Create;
  FMode := cmMonth;
  FToday := Date;
  FFirstDayOfWeek := SystemFirstDayOfWeek;
  FMinDate := EncodeDate(YearOf(FToday) - 100, 1, 1);
  FMaxDate := EncodeDate(YearOf(FToday) + 100, 12, 31);
  FAnimate := True;
  FShowBorder := True;
  FShowGroupLabels := True;
  FPaintScale := 1;
  FSelectionMode := csmSingle;
  FFocusDate := FToday;
  FHot := TCWSFMXCalendarHit.Make(cpNone);
  FPressed := TCWSFMXCalendarHit.Make(cpNone);
  LoadDayNames;
  ResetView;
end;

destructor TCWSFMXCalendarCore.Destroy;
var
  I: Integer;
begin
  FSnapshot.Free;
  for I := 0 to High(FScratch) do
    FScratch[I].Free;
  inherited;
end;

function TCWSFMXCalendarCore.ScratchBitmap(const AWidth, AHeight: Integer): FMX.Graphics.TBitmap;
begin
  // The canvas caches the texture of a bitmap, so a bitmap redrawn with other
  // pixels in the same paint pass would show its first pixels again: every
  // shape of the pass gets a bitmap of its own.
  if FScratchUsed >= Length(FScratch) then
  begin
    SetLength(FScratch, FScratchUsed + 1);
    FScratch[FScratchUsed] := FMX.Graphics.TBitmap.Create;
  end;
  Result := FScratch[FScratchUsed];
  Inc(FScratchUsed);
  if (Result.Width <> AWidth) or (Result.Height <> AHeight) then
    Result.SetSize(AWidth, AHeight);
end;

procedure TCWSFMXCalendarCore.LoadDayNames;
var
  I: Integer;
  S: string;
begin
  // LOCALE_SSHORTESTDAYNAME1 .. 7 = Monday .. Sunday.
  for I := 0 to 6 do
  begin
    S := LocaleText(LOCALE_SSHORTESTDAYNAME1 + I, FLocale);
    if S = '' then
      S := Copy(FormatSettings.ShortDayNames[((I + 1) mod 7) + 1], 1, 2);
    FDayNames[I] := S;
  end;
  for I := 1 to 12 do
  begin
    S := LocaleText(LOCALE_SMONTHNAME1 + I - 1, FLocale);
    if S = '' then
      S := FormatSettings.LongMonthNames[I];
    FMonthNames[I] := S;
    S := LocaleText(LOCALE_SABBREVMONTHNAME1 + I - 1, FLocale);
    if S = '' then
      S := FormatSettings.ShortMonthNames[I];
    FMonthAbbr[I] := S;
  end;
end;

procedure TCWSFMXCalendarCore.Invalidate;
begin
  if Assigned(FOnInvalidate) then
    FOnInvalidate();
end;

procedure TCWSFMXCalendarCore.DisplayChanged;
begin
  if Assigned(FOnDisplayChanged) then
    FOnDisplayChanged();
end;

function TCWSFMXCalendarCore.WeekStart(const ADate: TDate): TDate;
var
  Back: Integer;
begin
  Back := (DayOfTheWeek(ADate) - FFirstDayOfWeek + 7) mod 7;
  Result := ADate - Back;
end;

function TCWSFMXCalendarCore.ClampDate(const ADate: TDate): TDate;
begin
  Result := Trunc(ADate);
  if Result < FMinDate then
    Result := FMinDate
  else if Result > FMaxDate then
    Result := FMaxDate;
end;

procedure TCWSFMXCalendarCore.ResetView;
begin
  FMode := cmMonth;
  FHot := TCWSFMXCalendarHit.Make(cpNone);
  FPressed := TCWSFMXCalendarHit.Make(cpNone);
  if FSelectedDate <> 0 then
    FFocusDate := FSelectedDate
  else
    FFocusDate := ClampDate(FToday);
  SetDisplayDate(FFocusDate);
end;

{ Display period }

function TCWSFMXCalendarCore.GetDisplayDate: TDate;
begin
  case FMode of
    cmYear: Result := EncodeDate(FYear, 1, 1);
    cmDecade: Result := EncodeDate(FDecade, 1, 1);
  else
    // The header names the month of the third row, as WinUI does while scrolling.
    Result := FFirstRow + 14;
  end;
end;

procedure TCWSFMXCalendarCore.SetDisplayDate(const AValue: TDate);
var
  D: TDate;
begin
  D := ClampDate(AValue);
  case FMode of
    cmYear: FYear := YearOf(D);
    cmDecade: FDecade := YearOf(D) - YearOf(D) mod 10;
  else
    FFirstRow := WeekStart(StartOfTheMonth(D));
  end;
  FScrollFrom := 0;
  FCurScroll := 0;
  FTransition := ctNone;
  Invalidate;
  DisplayChanged;
end;

procedure TCWSFMXCalendarCore.SetMode(const AValue: TCWSFMXCalendarMode);
begin
  ChangeMode(AValue, False);
end;

procedure TCWSFMXCalendarCore.ChangeMode(const AMode: TCWSFMXCalendarMode; const AAnimated: Boolean);
var
  Year: Integer;
begin
  if AMode = FMode then
    Exit;
  Year := YearOf(GetDisplayDate);
  FTransition := ctNone;
  if AAnimated then
    BeginZoom(Ord(AMode) > Ord(FMode));
  FScrollFrom := 0;
  FCurScroll := 0;
  FMode := AMode;
  case FMode of
    cmYear: FYear := Year;
    cmDecade: FDecade := Year - Year mod 10;
  end;
  FHot := TCWSFMXCalendarHit.Make(cpNone);
  Invalidate;
  DisplayChanged;
end;

procedure TCWSFMXCalendarCore.SetSelectedDate(const AValue: TDate);
var
  D: TDate;
begin
  if AValue = 0 then
    D := 0
  else
    D := ClampDate(AValue);
  if D = FSelectedDate then
    Exit;
  FSelectedDate := D;
  if D <> 0 then
    FFocusDate := D;
  Invalidate;
  if Assigned(FOnSelectionChanged) then
    FOnSelectionChanged();
end;

procedure TCWSFMXCalendarCore.SetFirstDayOfWeek(const AValue: Integer);
var
  D: TDate;
begin
  if (AValue = FFirstDayOfWeek) or (AValue < 1) or (AValue > 7) then
    Exit;
  D := GetDisplayDate;
  FFirstDayOfWeek := AValue;
  if FMode = cmMonth then
    FFirstRow := WeekStart(StartOfTheMonth(D));
  FScrollFrom := 0;
  FCurScroll := 0;
  Invalidate;
end;

procedure TCWSFMXCalendarCore.SetMinDate(const AValue: TDate);
begin
  FMinDate := Trunc(AValue);
  Invalidate;
end;

procedure TCWSFMXCalendarCore.SetMaxDate(const AValue: TDate);
begin
  FMaxDate := Trunc(AValue);
  Invalidate;
end;

procedure TCWSFMXCalendarCore.SetToday(const AValue: TDate);
begin
  FToday := Trunc(AValue);
  Invalidate;
end;

procedure TCWSFMXCalendarCore.SetLocale(const AValue: string);
begin
  if AValue = FLocale then
    Exit;
  FLocale := AValue;
  LoadDayNames;
  FFirstDayOfWeek := SystemFirstDayOfWeek(FLocale);
  FScrollFrom := 0;
  FCurScroll := 0;
  FFirstRow := WeekStart(StartOfTheMonth(GetDisplayDate));
  Invalidate;
end;

procedure TCWSFMXCalendarCore.SetFocused(const AValue: Boolean);
begin
  if AValue = FFocused then
    Exit;
  FFocused := AValue;
  if not FFocused then
    FFocusVisible := False;
  Invalidate;
end;

procedure TCWSFMXCalendarCore.SetHot(const AHit: TCWSFMXCalendarHit);
begin
  if AHit.Equals(FHot) then
    Exit;
  FHot := AHit;
  Invalidate;
end;

{ Animation }

function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

/// <summary>Cubic ease-out of U in 0..1.</summary>
function EaseOut(const U: Single): Single;
begin
  if U <= 0 then
    Result := 0
  else if U >= 1 then
    Result := 1
  else
    Result := 1 - Power(1 - U, 3);
end;

function TCWSFMXCalendarCore.Animating: Boolean;
begin
  UpdateAnimation;
  Result := (FScrollFrom <> 0) or (FTransition <> ctNone);
end;

function TCWSFMXCalendarCore.Tick: Boolean;
begin
  Result := Animating;
  // The item under a still pointer changes while the content moves.
  RefreshHot;
  Invalidate;
end;

procedure TCWSFMXCalendarCore.UpdateAnimation;
var
  Elapsed: Double;
  U: Single;
begin
  if FScrollFrom <> 0 then
  begin
    U := (NowMs - FScrollStart) / WinUICalendarScrollMs;
    if U >= 1 then
    begin
      FScrollFrom := 0;
      FCurScroll := 0;
    end
    else
      FCurScroll := FScrollFrom * (1 - EaseOut(U));
  end
  else
    FCurScroll := 0;
  if FTransition <> ctNone then
  begin
    Elapsed := NowMs - FTransitionStart;
    if (FTransition = ctSlide) and (Elapsed >= WinUICalendarSlideMs) then
      FTransition := ctNone
    else if (FTransition <> ctSlide) and (Elapsed >= WinUICalendarZoomInDelayMs + WinUICalendarZoomInMs) then
      FTransition := ctNone;
  end;
end;

procedure TCWSFMXCalendarCore.ScrollTo(const ANewFirstRow: TDate);
var
  Shift: Single;
begin
  if Trunc(ANewFirstRow) = Trunc(FFirstRow) then
    Exit;
  UpdateAnimation;
  Shift := (Trunc(ANewFirstRow) - Trunc(FFirstRow)) / 7 * DayCellPitch;
  FFirstRow := ANewFirstRow;
  // The grid starts where the old rows were and eases to its place.
  if FAnimate and FHasPaint and (Abs(FCurScroll + Shift) <= WinUICalendarMaxScroll) then
  begin
    FScrollFrom := FCurScroll + Shift;
    FCurScroll := FScrollFrom;
    FScrollStart := NowMs;
  end
  else
  begin
    FScrollFrom := 0;
    FCurScroll := 0;
  end;
  RefreshHot;
end;

function TCWSFMXCalendarCore.CaptureSnapshot: Boolean;
var
  S: Single;
  Saved: Integer;
begin
  Result := False;
  if not FHasPaint then
    Exit;
  S := FPaintScale;
  if FSnapshot = nil then
    FSnapshot := FMX.Graphics.TBitmap.Create;
  FSnapshot.SetSize(Ceil(ViewWidth * S), Ceil(ViewHeight * S));
  Saved := FScratchUsed;
  FScratchUsed := 0;
  if FSnapshot.Canvas.BeginScene then
  try
    FSnapshot.Canvas.Clear(TAlphaColors.Null);
    FSnapshot.Canvas.SetMatrix(TMatrix.CreateScaling(S, S));
    PaintParts(FSnapshot.Canvas, PointF(0, 0), FLastPalette, FLastExact, 1, False, True, 1);
    Result := True;
  finally
    FSnapshot.Canvas.EndScene;
    FScratchUsed := Saved;
  end;
end;

procedure TCWSFMXCalendarCore.BeginZoom(const AZoomOut: Boolean);
begin
  FTransition := ctNone;
  if not (FAnimate and CaptureSnapshot) then
    Exit;
  FTransitionStart := NowMs;
  if AZoomOut then
    FTransition := ctZoomOut
  else
    FTransition := ctZoomIn;
end;

procedure TCWSFMXCalendarCore.BeginSlide(const ADir: Integer);
begin
  FTransition := ctNone;
  if not (FAnimate and CaptureSnapshot) then
    Exit;
  FTransitionStart := NowMs;
  FSlideDir := ADir;
  FTransition := ctSlide;
end;

procedure TCWSFMXCalendarCore.RefreshHot;
begin
  if FMouseIn then
    SetHot(HitTest(FMouseX, FMouseY))
  else
    SetHot(TCWSFMXCalendarHit.Make(cpNone));
end;

function TCWSFMXCalendarCore.ShownDate: TDate;
begin
  // The month the header names while the grid scrolls: the one of the third visible row.
  Result := FFirstRow - 7 * Round(FCurScroll / DayCellPitch) + 14;
end;

{ Items }

function TCWSFMXCalendarCore.ItemCount: Integer;
begin
  if FMode = cmMonth then
    Result := DayRows * 7
  else
    Result := 16;
end;

function TCWSFMXCalendarCore.ItemDate(const AIndex: Integer): TDate;
begin
  case FMode of
    cmYear:
      if AIndex < 12 then
        Result := EncodeDate(FYear, AIndex + 1, 1)
      else
        Result := EncodeDate(FYear + 1, AIndex - 11, 1);
    cmDecade: Result := EncodeDate(FDecade - 2 + AIndex, 1, 1);
  else
    Result := FFirstRow + AIndex;
  end;
end;

function TCWSFMXCalendarCore.ItemIndexOfDate(const ADate: TDate): Integer;
begin
  case FMode of
    cmYear:
      if YearOf(ADate) = FYear then
        Result := MonthOf(ADate) - 1
      else if (YearOf(ADate) = FYear + 1) and (MonthOf(ADate) <= 4) then
        Result := 11 + MonthOf(ADate)
      else
        Result := -1;
    cmDecade:
      begin
        Result := YearOf(ADate) - (FDecade - 2);
        if (Result < 0) or (Result > 15) then
          Result := -1;
      end;
  else
    Result := Trunc(ADate) - Trunc(FFirstRow);
    if (Result < 0) or (Result >= ItemCount) then
      Result := -1;
  end;
end;

function TCWSFMXCalendarCore.ItemEnabled(const AIndex: Integer): Boolean;
var
  D: TDate;
begin
  D := ItemDate(AIndex);
  case FMode of
    cmYear: Result := (EndOfTheMonth(D) >= FMinDate) and (D <= FMaxDate);
    cmDecade: Result := (EndOfTheYear(D) >= FMinDate) and (D <= FMaxDate);
  else
    Result := (D >= FMinDate) and (D <= FMaxDate);
  end;
end;

function TCWSFMXCalendarCore.ItemOutOfScope(const AIndex: Integer): Boolean;
var
  D, Shown: TDate;
begin
  D := ItemDate(AIndex);
  case FMode of
    cmYear: Result := AIndex >= 12;
    cmDecade: Result := (AIndex < 2) or (AIndex > 11);
  else
    Shown := ShownDate;
    Result := (MonthOf(D) <> MonthOf(Shown)) or (YearOf(D) <> YearOf(Shown));
  end;
end;

function TCWSFMXCalendarCore.ItemRect(const AIndex: Integer): TRectF;
var
  Col, Row: Integer;
begin
  if FMode = cmMonth then
  begin
    // Rows above and below the 6 shown ones exist while the grid scrolls.
    Row := Floor(AIndex / 7);
    Col := AIndex - Row * 7;
    Result := TRectF.Create(DayGridX + Col * DayCellPitch, DayGridY + Row * DayCellPitch + Round(FCurScroll),
      DayGridX + Col * DayCellPitch + DayCellSize, DayGridY + Row * DayCellPitch + DayCellSize + Round(FCurScroll));
    Exit;
  end;
  Col := AIndex mod 4;
  Row := AIndex div 4;
  Result := TRectF.Create(ItemGridX + Round(Col * ItemCellWidth), ItemGridY + Row * ItemCellHeight,
    ItemGridX + Round((Col + 1) * ItemCellWidth), ItemGridY + (Row + 1) * ItemCellHeight);
end;

function TCWSFMXCalendarCore.ItemCircleRect(const AIndex: Integer): TRectF;
var
  R: TRectF;
  CX, CY: Single;
begin
  R := ItemRect(AIndex);
  if FMode = cmMonth then
    Exit(R);
  CX := Round((R.Left + R.Right) / 2);
  CY := R.Top + 36;
  Result := TRectF.Create(CX - CalendarItemCircle / 2, CY - CalendarItemCircle / 2,
    CX + CalendarItemCircle / 2, CY + CalendarItemCircle / 2);
end;

function TCWSFMXCalendarCore.ItemText(const AIndex: Integer): string;
var
  D: TDate;
begin
  D := ItemDate(AIndex);
  case FMode of
    cmYear: Result := FMonthAbbr[MonthOf(D)];
    cmDecade: Result := IntToStr(YearOf(D));
  else
    Result := IntToStr(DayOf(D));
  end;
end;

function TCWSFMXCalendarCore.ItemGroupLabel(const AIndex: Integer): string;
var
  D: TDate;
begin
  Result := '';
  if not FShowGroupLabels then
    Exit;
  D := ItemDate(AIndex);
  case FMode of
    cmMonth:
      if DayOf(D) = 1 then
        Result := FMonthAbbr[MonthOf(D)];
    cmYear:
      if (AIndex = 0) or (AIndex = 12) then
        Result := IntToStr(YearOf(D));
  end;
end;

function TCWSFMXCalendarCore.IsCurrentItem(const AIndex: Integer): Boolean;
var
  D: TDate;
begin
  D := ItemDate(AIndex);
  case FMode of
    cmYear: Result := (YearOf(D) = YearOf(FToday)) and (MonthOf(D) = MonthOf(FToday));
    cmDecade: Result := YearOf(D) = YearOf(FToday);
  else
    Result := Trunc(D) = Trunc(FToday);
  end;
end;

function TCWSFMXCalendarCore.IsSelectedItem(const AIndex: Integer): Boolean;
begin
  Result := (FMode = cmMonth) and (FSelectedDate <> 0) and (Trunc(ItemDate(AIndex)) = Trunc(FSelectedDate));
end;

function TCWSFMXCalendarCore.IsFocusItem(const AIndex: Integer): Boolean;
begin
  if FMode = cmMonth then
    Result := Trunc(ItemDate(AIndex)) = Trunc(FFocusDate)
  else
    Result := ItemIndexOfDate(FFocusDate) = AIndex;
end;

function TCWSFMXCalendarCore.HeaderText: string;
var
  D: TDate;
begin
  if FMode = cmMonth then
    D := ShownDate
  else
    D := GetDisplayDate;
  case FMode of
    cmYear: Result := IntToStr(FYear);
    cmDecade: Result := Format('%d - %d', [FDecade, FDecade + 9]);
  else
    Result := FMonthNames[MonthOf(D)] + ' ' + IntToStr(YearOf(D));
  end;
end;

function TCWSFMXCalendarCore.HeaderEnabled: Boolean;
begin
  Result := FMode <> cmDecade;
end;

function TCWSFMXCalendarCore.NavigationEnabled(const ANext: Boolean): Boolean;
var
  D: TDate;
begin
  case FMode of
    cmYear:
      if ANext then
        Result := EncodeDate(FYear + 1, 1, 1) <= FMaxDate
      else
        Result := EncodeDate(FYear - 1, 12, 31) >= FMinDate;
    cmDecade:
      if ANext then
        Result := EncodeDate(FDecade + 10, 1, 1) <= FMaxDate
      else
        Result := EncodeDate(FDecade - 1, 12, 31) >= FMinDate;
  else
    D := GetDisplayDate;
    if ANext then
      Result := StartOfTheMonth(IncMonth(D, 1)) <= FMaxDate
    else
      Result := EndOfTheMonth(IncMonth(D, -1)) >= FMinDate;
  end;
end;

procedure TCWSFMXCalendarCore.Navigate(const ANext: Boolean);
var
  Dir: Integer;
begin
  if not NavigationEnabled(ANext) then
    Exit;
  Dir := IfThen(ANext, 1, -1);
  case FMode of
    cmYear:
      begin
        BeginSlide(Dir);
        Inc(FYear, Dir);
      end;
    cmDecade:
      begin
        BeginSlide(Dir);
        Inc(FDecade, 10 * Dir);
      end;
  else
    ScrollTo(WeekStart(StartOfTheMonth(IncMonth(GetDisplayDate, Dir))));
  end;
  Invalidate;
  DisplayChanged;
end;

procedure TCWSFMXCalendarCore.EnsureVisible(const ADate: TDate);
var
  Index: Integer;
  Y: Integer;
begin
  case FMode of
    cmYear:
      begin
        Y := YearOf(ADate);
        if Y <> FYear then
        begin
          BeginSlide(Sign(Y - FYear));
          FYear := Y;
        end;
      end;
    cmDecade:
      begin
        Y := YearOf(ADate) - YearOf(ADate) mod 10;
        if Y <> FDecade then
        begin
          BeginSlide(Sign(Y - FDecade));
          FDecade := Y;
        end;
      end;
  else
    // Scrolls just far enough to bring the week of the date into view.
    Index := ItemIndexOfDate(ADate);
    if Index < 0 then
    begin
      if ADate < FFirstRow then
        ScrollTo(WeekStart(ADate))
      else
        ScrollTo(WeekStart(ADate) - 7 * (DayRows - 1));
    end;
  end;
  Invalidate;
  DisplayChanged;
end;

procedure TCWSFMXCalendarCore.ActivateItem(const AIndex: Integer);
var
  D: TDate;
begin
  if ((FMode <> cmMonth) and ((AIndex < 0) or (AIndex >= ItemCount))) or not ItemEnabled(AIndex) then
    Exit;
  D := ItemDate(AIndex);
  FFocusDate := D;
  case FMode of
    cmMonth:
      if FSelectionMode = csmSingle then
      begin
        // Picking a day of another month turns the view to it.
        if ItemOutOfScope(AIndex) then
          ScrollTo(WeekStart(StartOfTheMonth(D)));
        SetSelectedDate(D);
        DisplayChanged;
        if Assigned(FOnDayActivated) then
          FOnDayActivated();
      end;
    cmYear:
      begin
        BeginZoom(False);
        FMode := cmMonth;
        FScrollFrom := 0;
        FCurScroll := 0;
        FFirstRow := WeekStart(StartOfTheMonth(D));
        Invalidate;
        DisplayChanged;
      end;
    cmDecade:
      begin
        BeginZoom(False);
        FMode := cmYear;
        FYear := YearOf(D);
        Invalidate;
        DisplayChanged;
      end;
  end;
end;

procedure TCWSFMXCalendarCore.MoveFocus(const ADays, AMonths: Integer);
var
  D: TDate;
begin
  case FMode of
    cmYear:
      D := IncMonth(FFocusDate, ADays + AMonths * 12);
    cmDecade:
      D := IncYear(FFocusDate, ADays + AMonths * 10);
  else
    D := FFocusDate + ADays;
    if AMonths <> 0 then
      D := IncMonth(D, AMonths);
  end;
  FFocusDate := ClampDate(D);
  if (FMode = cmMonth) and (AMonths <> 0) then
  begin
    // Page keys turn to the month of the new focus date.
    ScrollTo(WeekStart(StartOfTheMonth(FFocusDate)));
    Invalidate;
    DisplayChanged;
  end
  else
    EnsureVisible(FFocusDate);
end;

{ Hit testing and mouse }

function TCWSFMXCalendarCore.HitTest(const X, Y: Single): TCWSFMXCalendarHit;
var
  I, Row, Col: Integer;
  P: TPointF;
begin
  P := PointF(X, Y);
  Result := TCWSFMXCalendarHit.Make(cpNone);
  if HeaderButtonRect.Contains(P) then
    Exit(TCWSFMXCalendarHit.Make(cpHeader));
  if PreviousButtonRect.Contains(P) then
    Exit(TCWSFMXCalendarHit.Make(cpPrevious));
  if NextButtonRect.Contains(P) then
    Exit(TCWSFMXCalendarHit.Make(cpNext));
  if Y < DividerY then
    Exit;
  if FMode = cmMonth then
  begin
    // The grid may be scrolling, so the row is worked out from the offset; the scroll viewer clips it.
    if (Y < DayGridY - 1) or (Y >= DayGridY + DayRows * DayCellPitch - 3) then
      Exit;
    Row := Floor((Y - DayGridY - Round(FCurScroll)) / DayCellPitch);
    Col := Floor((X - DayGridX) / DayCellPitch);
    if (Col < 0) or (Col > 6) then
      Exit;
    I := Row * 7 + Col;
    if ItemRect(I).Contains(P) then
      Exit(TCWSFMXCalendarHit.Make(cpItem, I));
    Exit;
  end;
  for I := 0 to ItemCount - 1 do
    if ItemRect(I).Contains(P) then
      Exit(TCWSFMXCalendarHit.Make(cpItem, I));
end;

procedure TCWSFMXCalendarCore.MouseMove(const X, Y: Single);
begin
  FMouseX := X;
  FMouseY := Y;
  FMouseIn := True;
  SetHot(HitTest(X, Y));
end;

procedure TCWSFMXCalendarCore.MouseDown(const X, Y: Single);
begin
  FMouseX := X;
  FMouseY := Y;
  FMouseIn := True;
  FHot := HitTest(X, Y);
  FPressed := FHot;
  FFocusVisible := False;
  Invalidate;
end;

procedure TCWSFMXCalendarCore.MouseUp(const X, Y: Single);
var
  Hit, Was: TCWSFMXCalendarHit;
begin
  FMouseX := X;
  FMouseY := Y;
  FMouseIn := True;
  Was := FPressed;
  FPressed := TCWSFMXCalendarHit.Make(cpNone);
  Hit := HitTest(X, Y);
  FHot := Hit;
  Invalidate;
  if not Hit.Equals(Was) then
    Exit;
  case Hit.Part of
    cpHeader:
      if HeaderEnabled then
        ChangeMode(TCWSFMXCalendarMode(Ord(FMode) + 1), FAnimate);
    cpPrevious: Navigate(False);
    cpNext: Navigate(True);
    cpItem: ActivateItem(Hit.Item);
  end;
end;

procedure TCWSFMXCalendarCore.MouseLeave;
begin
  FMouseIn := False;
  SetHot(TCWSFMXCalendarHit.Make(cpNone));
end;

procedure TCWSFMXCalendarCore.MouseWheel(const ADelta: Integer);
var
  Steps: Integer;
  Target: TDate;
begin
  // One notch (120) scrolls one week; the view stays inside the date range. A touchpad sends
  // fractions of a notch, which add up.
  FWheelAcc := FWheelAcc - ADelta / 120;
  Steps := Trunc(FWheelAcc);
  FWheelAcc := FWheelAcc - Steps;
  if Steps = 0 then
    Exit;
  case FMode of
    cmMonth:
      begin
        Target := FFirstRow + 7 * Steps;
        if Target + 14 > FMaxDate then
          Target := WeekStart(FMaxDate) - 14
        else if Target + 14 < FMinDate then
          Target := WeekStart(FMinDate) - 14;
        ScrollTo(Target);
      end;
    cmYear: Navigate(Steps > 0);
    cmDecade: Navigate(Steps > 0);
  end;
  Invalidate;
  DisplayChanged;
end;

function TCWSFMXCalendarCore.KeyDown(var AKey: Word; const AShift: TShiftState): Boolean;
var
  Row, Col: Integer;
begin
  Result := True;
  FFocusVisible := True;
  Row := IfThen(FMode = cmMonth, 7, 4);
  Col := 1;
  case AKey of
    vkLeft: MoveFocus(-Col, 0);
    vkRight: MoveFocus(Col, 0);
    vkUp: MoveFocus(-Row, 0);
    vkDown: MoveFocus(Row, 0);
    vkPrior: MoveFocus(0, -1);
    vkNext: MoveFocus(0, 1);
    vkHome:
      if FMode = cmMonth then
      begin
        FFocusDate := ClampDate(StartOfTheMonth(FFocusDate));
        EnsureVisible(FFocusDate);
      end;
    vkEnd:
      if FMode = cmMonth then
      begin
        FFocusDate := ClampDate(EndOfTheMonth(FFocusDate));
        EnsureVisible(FFocusDate);
      end;
    vkReturn, vkSpace:
      begin
        ActivateItem(ItemIndexOfDate(FFocusDate));
      end;
  else
    Result := False;
    FFocusVisible := FFocusVisible and FFocused;
  end;
  if Result then
    Invalidate;
end;

{ Painting }

function ScalePremul(const AColor: TCWSFMXPremul; const AFactor: Single): TCWSFMXPremul;
begin
  Result.A := AColor.A * AFactor;
  Result.R := AColor.R * AFactor;
  Result.G := AColor.G * AFactor;
  Result.B := AColor.B * AFactor;
end;

/// <summary>Source over destination, both premultiplied.</summary>
function OverPremul(const ASource, ADest: TCWSFMXPremul): TCWSFMXPremul;
begin
  Result.A := ASource.A + ADest.A * (1 - ASource.A);
  Result.R := ASource.R + ADest.R * (1 - ASource.A);
  Result.G := ASource.G + ADest.G * (1 - ASource.A);
  Result.B := ASource.B + ADest.B * (1 - ASource.A);
end;

function ExactTextWidth(const AText, AFamily: string; const ASize: Single; const AWeight: TFontWeight): Single;
var
  Layout: TTextLayout;
begin
  if AText = '' then
    Exit(0);
  Layout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Layout.BeginUpdate;
    Layout.MaxSize := TPointF.Create(10000, 1000);
    Layout.Text := AText;
    Layout.WordWrap := False;
    Layout.Font.Family := AFamily;
    Layout.Font.Size := ASize;
    Layout.Font.StyleExt := TFontStyleExt.Create(AWeight);
    Layout.EndUpdate;
    Result := Layout.TextWidth;
  finally
    Layout.Free;
  end;
end;

/// <summary>Draws text in a block of Ceil(width) x ALineHeight centered (or left aligned) in ABox with
/// Round, so the glyphs start on whole pixels the way WinUI places them.</summary>
procedure DrawBlockText(const ACanvas: TCanvas; const ABox: TRectF; const AText, AFamily: string;
  const ASize: Single; const AWeight: TFontWeight; const AColor: TAlphaColor; const AOpacity: Single;
  const ALineHeight: Integer; const ACenter: Boolean; const AShiftX: Single = 0; const AFractional: Boolean = False);
var
  W: Single;
  X, Y: Single;
begin
  W := ExactTextWidth(AText, AFamily, ASize, AWeight);
  if ACenter then
    if AFractional then
      X := ABox.Left + Max(ABox.Width - W, 0) / 2
    else
      X := Floor(ABox.Left + Max(ABox.Width - W, 0) / 2 + 0.5)
  else
    X := ABox.Left;
  X := X + AShiftX;
  Y := ABox.Top + Round((ABox.Height - ALineHeight) / 2);
  DrawWinUIText(ACanvas, TRectF.Create(X, Y, X + Ceil(W) + 2, Y + ALineHeight), AText, AFamily, ASize, AWeight, AColor,
    AOpacity, TTextAlign.Leading, TTextAlign.Leading);
end;

function HasColor(const AColor: TAlphaColor): Boolean;
begin
  Result := TAlphaColorRec(AColor).A > 0;
end;

procedure TCWSFMXCalendarCore.FillCornerRect(const ACanvas: TCanvas; const ARect: TRectF; const AColor: TAlphaColor;
  const AExact: Boolean; const AOpacity: Single);
var
  W, H, X, Y, CX, CY, Corner: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  Fill: TCWSFMXPremul;
  C: Single;
begin
  if not HasColor(AColor) then
    Exit;
  if not AExact then
  begin
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    ACanvas.FillRect(ARect, WinUIControlCornerRadius, WinUIControlCornerRadius, AllCorners, AOpacity);
    Exit;
  end;
  W := Round(ARect.Width);
  H := Round(ARect.Height);
  FCellBitmap := ScratchBitmap(W, H);
  Fill := Premul(AColor);
  if not FCellBitmap.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to H - 1 do
    begin
      Line := Data.GetScanline(Y);
      CY := Min(Y, H - 1 - Y);
      for X := 0 to W - 1 do
      begin
        CX := Min(X, W - 1 - X);
        if (CX < WinUICornerSize) and (CY < WinUICornerSize) then
        begin
          Corner := Ord(X > W - 1 - X) + 2 * Ord(Y > H - 1 - Y);
          C := WinUICornerFill[Corner, CY, CX];
        end
        else
          C := 1;
        Line[X] := PremulToColor(ScalePremul(Fill, C));
      end;
    end;
  finally
    FCellBitmap.Unmap(Data);
  end;
  ACanvas.DrawBitmap(FCellBitmap, TRectF.Create(0, 0, W, H), ARect, AOpacity, True);
end;

procedure TCWSFMXCalendarCore.PaintBorder(const ACanvas: TCanvas; const ARect: TRectF; const AColor: TAlphaColor;
  const AExact: Boolean; const AOpacity: Single);
var
  W, H, X, Y, CX, CY, Corner: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  Ring: TCWSFMXPremul;
  O, I: Single;
begin
  if not HasColor(AColor) then
    Exit;
  if not AExact then
  begin
    ACanvas.Stroke.Kind := TBrushKind.Solid;
    ACanvas.Stroke.Thickness := 1;
    ACanvas.Stroke.Color := AColor;
    ACanvas.DrawRect(TRectF.Create(ARect.Left + 0.5, ARect.Top + 0.5, ARect.Right - 0.5, ARect.Bottom - 0.5),
      WinUIControlCornerRadius, WinUIControlCornerRadius, AllCorners, AOpacity);
    Exit;
  end;
  W := Round(ARect.Width);
  H := Round(ARect.Height);
  FCellBitmap := ScratchBitmap(W, H);
  Ring := Premul(AColor);
  if not FCellBitmap.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to H - 1 do
    begin
      Line := Data.GetScanline(Y);
      CY := Min(Y, H - 1 - Y);
      for X := 0 to W - 1 do
      begin
        CX := Min(X, W - 1 - X);
        if (CX < WinUICornerSize) and (CY < WinUICornerSize) then
        begin
          Corner := Ord(X > W - 1 - X) + 2 * Ord(Y > H - 1 - Y);
          O := WinUICornerOuter[Corner, CY, CX];
          I := WinUICornerInner[Corner, CY, CX];
        end
        else if (CX = 0) or (CY = 0) then
        begin
          O := 1;
          I := 0;
        end
        else
        begin
          O := 0;
          I := 0;
        end;
        Line[X] := PremulToColor(ScalePremul(Ring, O - I));
      end;
    end;
  finally
    FCellBitmap.Unmap(Data);
  end;
  ACanvas.DrawBitmap(FCellBitmap, TRectF.Create(0, 0, W, H), ARect, AOpacity, True);
end;

procedure TCWSFMXCalendarCore.PaintDayCircles(const ACanvas: TCanvas; const ARect: TRectF;
  const AHover, ATodayFill, ARing: TAlphaColor; const AIsToday, ASelected, AExact: Boolean;
  const AOpacity: Single);
const
  N = CalendarDayCircle;
  Q = N div 2;
var
  X, Y, QX, QY: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  P, Base: TCWSFMXPremul;
begin
  if not AExact then
  begin
    ACanvas.Fill.Kind := TBrushKind.Solid;
    if HasColor(AHover) then
    begin
      ACanvas.Fill.Color := AHover;
      ACanvas.FillEllipse(ARect, AOpacity);
    end;
    if AIsToday then
    begin
      ACanvas.Fill.Color := ATodayFill;
      ACanvas.FillEllipse(ARect, AOpacity);
    end;
    if ASelected then
    begin
      ACanvas.Stroke.Kind := TBrushKind.Solid;
      ACanvas.Stroke.Thickness := 1;
      ACanvas.Stroke.Color := ARing;
      ACanvas.DrawEllipse(TRectF.Create(ARect.Left + 0.5, ARect.Top + 0.5, ARect.Right - 0.5, ARect.Bottom - 0.5), AOpacity);
    end;
    Exit;
  end;
  FCellBitmap := ScratchBitmap(N, N);
  if not FCellBitmap.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to N - 1 do
    begin
      Line := Data.GetScanline(Y);
      QY := Min(Y, N - 1 - Y);
      for X := 0 to N - 1 do
      begin
        QX := Min(X, N - 1 - X);
        P := Default(TCWSFMXPremul);
        if HasColor(AHover) then
          P := OverPremul(ScalePremul(Premul(AHover), WinUICalendarCircle40[QY, QX]), P);
        if AIsToday then
        begin
          Base := ScalePremul(Premul(ATodayFill), WinUICalendarCircle40[QY, QX]);
          // A selected today has a dark line (the fill darkened to almost black) between the fill and
          // the ring.
          if ASelected then
          begin
            Base.R := Base.R * (1 - WinUICalendarGap40[QY, QX]);
            Base.G := Base.G * (1 - WinUICalendarGap40[QY, QX]);
            Base.B := Base.B * (1 - WinUICalendarGap40[QY, QX]);
          end;
          P := OverPremul(Base, P);
        end;
        if ASelected then
          P := OverPremul(ScalePremul(Premul(ARing), WinUICalendarRing40[QY, QX]), P);
        Line[X] := PremulToColor(P);
      end;
    end;
  finally
    FCellBitmap.Unmap(Data);
  end;
  ACanvas.DrawBitmap(FCellBitmap, TRectF.Create(0, 0, N, N), ARect, AOpacity, True);
end;

procedure TCWSFMXCalendarCore.PaintItemCircle(const ACanvas: TCanvas; const ARect: TRectF; const AColor: TAlphaColor;
  const AExact: Boolean; const AOpacity: Single);
const
  N = CalendarItemCircle;
var
  X, Y, QX, QY: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  Fill: TCWSFMXPremul;
begin
  if not HasColor(AColor) then
    Exit;
  if not AExact then
  begin
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    ACanvas.FillEllipse(ARect, AOpacity);
    Exit;
  end;
  FCellBitmap := ScratchBitmap(N, N);
  Fill := Premul(AColor);
  if not FCellBitmap.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to N - 1 do
    begin
      Line := Data.GetScanline(Y);
      QY := Min(Y, N - 1 - Y);
      for X := 0 to N - 1 do
      begin
        QX := Min(X, N - 1 - X);
        Line[X] := PremulToColor(ScalePremul(Fill, WinUICalendarCircle56[QY, QX]));
      end;
    end;
  finally
    FCellBitmap.Unmap(Data);
  end;
  ACanvas.DrawBitmap(FCellBitmap, TRectF.Create(0, 0, N, N), ARect, AOpacity, True);
end;

procedure TCWSFMXCalendarCore.PaintParts(const ACanvas: TCanvas; const AOrigin: TPointF; const APalette: TCWSFMXPalette;
  const AExact: Boolean; const AOpacity: Single; const AChrome, AContent: Boolean;
  const AContentOpacity: Single);
var
  Fam14, Fam12, Fam9, FamDay: string;
  I, Row, R0, R1: Integer;
  COp: Single;
  State: TCanvasSaveState;

  function At(const ARect: TRectF): TRectF;
  begin
    Result := ARect;
    Result.Offset(AOrigin);
  end;

  procedure PaintButtonFill(const ARect: TRectF; const AHit: TCWSFMXCalendarHit);
  var
    Fill: TRectF;
  begin
    // The fill of a header button lies 1 px inside its bounds.
    Fill := ARect;
    Fill.Inflate(-1, -1);
    if AHit.Equals(FPressed) then
      FillCornerRect(ACanvas, At(Fill), APalette.SubtleFillTertiary, AExact, AOpacity)
    else if AHit.Equals(FHot) then
      FillCornerRect(ACanvas, At(Fill), APalette.SubtleFillSecondary, AExact, AOpacity);
  end;

  procedure PaintNavigation(const ARect: TRectF; const ANext: Boolean);
  var
    Hit: TCWSFMXCalendarHit;
    Color: TAlphaColor;
    Box: TRectF;
    Enabled: Boolean;
  begin
    if ANext then
      Hit := TCWSFMXCalendarHit.Make(cpNext)
    else
      Hit := TCWSFMXCalendarHit.Make(cpPrevious);
    Enabled := NavigationEnabled(ANext);
    if Enabled then
    begin
      PaintButtonFill(ARect, Hit);
      if Hit.Equals(FPressed) or Hit.Equals(FHot) then
        Color := APalette.TextFillTertiary
      else
        Color := APalette.TextFillPrimary;
    end
    else
      Color := APalette.TextFillDisabled;
    Box := TRectF.Create(0, 0, WinUICaretInkWidth, WinUICaretInkHeight);
    Box.SetLocation(Round((ARect.Left + ARect.Right) / 2) - WinUICaretInkWidth / 2,
      Round((ARect.Top + ARect.Bottom) / 2) - WinUICaretInkHeight / 2);
    DrawWinUICaret(ACanvas, At(Box), Color, not ANext, AOpacity);
  end;

  procedure PaintHeader;
  var
    R: TRectF;
    Color: TAlphaColor;
  begin
    R := HeaderButtonRect;
    if HeaderEnabled then
    begin
      PaintButtonFill(R, TCWSFMXCalendarHit.Make(cpHeader));
      if FPressed.Part = cpHeader then
        Color := APalette.TextFillSecondary
      else
        Color := APalette.TextFillPrimary;
    end
    else
      Color := APalette.TextFillDisabled;
    R.Left := R.Left + WinUICalendarHeaderPadding + 1;
    DrawBlockText(ACanvas, At(R), HeaderText, Fam14, WinUICalendarHeaderTextSize, TFontWeight.SemiBold, Color,
      AOpacity, WinUITypeBodyLineHeight, False);
  end;

  procedure PaintDayNames;
  var
    Col: Integer;
    R: TRectF;
  begin
    for Col := 0 to 6 do
    begin
      R := TRectF.Create(DayGridX + Col * DayCellPitch, DayNamesY, DayGridX + Col * DayCellPitch + DayCellSize,
        DayNamesY + DayNamesHeight);
      DrawBlockText(ACanvas, At(R), FDayNames[(FFirstDayOfWeek - 1 + Col) mod 7], Fam12, WinUICalendarDayNameSize,
        TFontWeight.SemiBold, APalette.TextFillPrimary, COp, WinUITypeCaptionLineHeight, True,
        WinUICalendarDayNameShift[Col]);
    end;
  end;

  procedure PaintItem(const AIndex: Integer);
  var
    Cell, Circle, TextRect, LabelRect: TRectF;
    Hit: TCWSFMXCalendarHit;
    IsHot, IsPressed, Enabled, Today, Selected: Boolean;
    Hover, TodayFill, Ring, TextColor: TAlphaColor;
    GroupText: string;
    Focus: TRectF;
  begin
    Cell := ItemRect(AIndex);
    if (FMode = cmMonth) and ((Cell.Bottom <= DayGridY - 1) or (Cell.Top >= DayGridY + DayRows * DayCellPitch - 3)) then
      Exit;

    Circle := ItemCircleRect(AIndex);
    Hit := TCWSFMXCalendarHit.Make(cpItem, AIndex);
    Enabled := ItemEnabled(AIndex);
    IsHot := Enabled and Hit.Equals(FHot);
    IsPressed := Enabled and Hit.Equals(FPressed) and IsHot;
    Today := IsCurrentItem(AIndex);
    Selected := IsSelectedItem(AIndex) and Enabled;
    Hover := TAlphaColors.Null;
    TodayFill := TAlphaColors.Null;
    Ring := APalette.AccentFillDefault;
    TextColor := APalette.TextFillPrimary;
    if ItemOutOfScope(AIndex) then
      TextColor := APalette.TextFillSecondary;
    if not Enabled then
      TextColor := APalette.TextFillDisabled
    else if Today then
    begin
      if IsPressed then
      begin
        TodayFill := APalette.AccentFillTertiary;
        TextColor := APalette.TextOnAccentFillSecondary;
      end
      else
      begin
        if IsHot then
          TodayFill := APalette.AccentFillSecondary
        else
          TodayFill := APalette.AccentFillDefault;
        TextColor := APalette.TextOnAccentFillPrimary;
      end;
    end
    else
    begin
      if IsPressed then
        Hover := APalette.SubtleFillTertiary
      else if IsHot then
        Hover := APalette.SubtleFillSecondary;
      if IsPressed then
        Ring := APalette.AccentFillTertiary
      else if IsHot then
        Ring := APalette.AccentFillSecondary;
      if Selected then
        if IsPressed then
          TextColor := APalette.AccentTextFillSecondary
        else
          TextColor := APalette.AccentTextFillPrimary
      else if IsPressed then
        TextColor := APalette.TextFillSecondary;
    end;
    if FMode = cmMonth then
    begin
      if HasColor(Hover) or (Today and Enabled) or Selected then
        PaintDayCircles(ACanvas, At(Circle), Hover, TodayFill, Ring, Today and Enabled, Selected, AExact, COp)
    end
    else if Today and Enabled then
      PaintItemCircle(ACanvas, At(Circle), TodayFill, AExact, COp)
    else
      PaintItemCircle(ACanvas, At(Circle), Hover, AExact, COp);
    TextRect := Circle;
    if FMode <> cmMonth then
    begin
      // WinUI centers the text in the (fractional) cell, not in the circle.
      TextRect.Left := ItemGridX + (AIndex mod 4) * ItemCellWidth;
      TextRect.Right := ItemGridX + (AIndex mod 4 + 1) * ItemCellWidth;
      TextRect.Offset(0, 1);
    end;
    DrawBlockText(ACanvas, At(TextRect), ItemText(AIndex), FamDay, WinUIControlFontSize, TFontWeight.Regular, TextColor,
      COp, WinUITypeBodyLineHeight, True, 0, FMode <> cmMonth);
    GroupText := ItemGroupLabel(AIndex);
    if GroupText <> '' then
    begin
      if FMode = cmMonth then
        LabelRect := TRectF.Create(Cell.Left, Cell.Top + 3, Cell.Right, Cell.Top + 15)
      else
        LabelRect := TRectF.Create(Cell.Left, Circle.Top + 10, Cell.Right, Circle.Top + 22);
      DrawBlockText(ACanvas, At(LabelRect), GroupText, Fam9, WinUICalendarGroupLabelSize, TFontWeight.SemiBold,
        TextColor, COp, 12, True);
    end;
    if FFocused and FFocusVisible and IsFocusItem(AIndex) then
    begin
      Focus := Circle;
      Focus.Inflate(-1, -1);
      ACanvas.Stroke.Kind := TBrushKind.Solid;
      ACanvas.Stroke.Thickness := 2;
      ACanvas.Stroke.Color := APalette.FocusStrokeOuter;
      ACanvas.DrawEllipse(At(Focus), COp);
    end;
  end;

var
  Border, Line: TRectF;
begin
  COp := AOpacity * AContentOpacity;
  Fam14 := WinUIFontFamilyForSize(WinUITypeBodySize);
  Fam12 := WinUIFontFamilyForSize(WinUITypeCaptionSize);
  Fam9 := WinUIFontFamilyForSize(WinUICalendarGroupLabelSize);
  FamDay := WinUIFontFamilyForSize(WinUITypeSubtitleSize);
  if AChrome then
  begin
    // Border of the view.
    if FShowBorder then
    begin
      Border := At(TRectF.Create(0, 0, ViewWidth, ViewHeight));
      PaintBorder(ACanvas, Border, APalette.ControlStrokeDefault, AExact, AOpacity);
    end;
    // Header and its divider.
    PaintHeader;
    PaintNavigation(PreviousButtonRect, False);
    PaintNavigation(NextButtonRect, True);
    Line := At(TRectF.Create(1, DividerY, ViewWidth - 1, DividerY + 1));
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := APalette.ControlStrokeDefault;
    ACanvas.FillRect(Line, 0, 0, [], AOpacity);
  end;
  if not AContent then
    Exit;
  if FMode = cmMonth then
  begin
    if HasColor(FBandColor) then
    begin
      ACanvas.Fill.Kind := TBrushKind.Solid;
      ACanvas.Fill.Color := FBandColor;
      ACanvas.FillRect(At(TRectF.Create(3, DayNamesY - 1, ViewWidth - 3, DayNamesY + DayNamesHeight + 1)), 0, 0, [], COp);
    end;
    PaintDayNames;
    // The grid scrolls inside a viewer; rows above and below the 6 shown ones come into it.
    State := ACanvas.SaveState;
    try
      ACanvas.IntersectClipRect(At(TRectF.Create(3, DayGridY - 1, ViewWidth - 3, DayGridY + DayRows * DayCellPitch - 3)));
      R0 := Floor((DayGridY - 1 - DayCellSize - DayGridY - Round(FCurScroll)) / DayCellPitch);
      R1 := Ceil((DayGridY + DayRows * DayCellPitch - DayGridY - Round(FCurScroll)) / DayCellPitch);
      for Row := R0 to R1 do
        for I := 0 to 6 do
          PaintItem(Row * 7 + I);
    finally
      ACanvas.RestoreState(State);
    end;
  end
  else
    for I := 0 to ItemCount - 1 do
      PaintItem(I);
end;

procedure TCWSFMXCalendarCore.Paint(const ACanvas: TCanvas; const AOrigin: TPointF; const APalette: TCWSFMXPalette;
  const AExact: Boolean; const AOpacity: Single);
var
  ContentRect, Region: TRectF;
  Center: TPointF;
  State: TCanvasSaveState;
  Saved: TMatrix;
  T: Double;
  U, Scale, Op, Dy: Single;

  // The snapshot of the content as it was, scaled about the center of the content and moved by DY.
  procedure DrawSnapshot(const ARegion: TRectF; const AScale, ADy, AAlpha: Single);
  var
    Src, Dst: TRectF;
  begin
    if (FSnapshot = nil) or (AAlpha <= 0) then
      Exit;
    State := ACanvas.SaveState;
    try
      ACanvas.IntersectClipRect(ContentRect);
      Src := TRectF.Create(ARegion.Left * FPaintScale, ARegion.Top * FPaintScale, Min(ARegion.Right * FPaintScale, FSnapshot.Width),
        Min(ARegion.Bottom * FPaintScale, FSnapshot.Height));
      Dst := ARegion;
      Dst.Offset(AOrigin);
      Dst.Left := Center.X + (Dst.Left - Center.X) * AScale;
      Dst.Right := Center.X + (Dst.Right - Center.X) * AScale;
      Dst.Top := Center.Y + (Dst.Top - Center.Y) * AScale + ADy;
      Dst.Bottom := Center.Y + (Dst.Bottom - Center.Y) * AScale + ADy;
      ACanvas.DrawBitmap(FSnapshot, Src, Dst, AOpacity * AAlpha, False);
    finally
      ACanvas.RestoreState(State);
    end;
  end;

  // The live content scaled about the center of the content and moved by DY.
  procedure DrawLive(const AScale, ADy, AAlpha: Single);
  begin
    if AAlpha <= 0 then
      Exit;
    State := ACanvas.SaveState;
    Saved := ACanvas.Matrix;
    try
      ACanvas.IntersectClipRect(ContentRect);
      ACanvas.SetMatrix(TMatrix.CreateTranslation(-Center.X, -Center.Y) * TMatrix.CreateScaling(AScale, AScale) *
        TMatrix.CreateTranslation(Center.X, Center.Y + ADy) * Saved);
      PaintParts(ACanvas, AOrigin, APalette, AExact, AOpacity, False, True, AAlpha);
    finally
      ACanvas.SetMatrix(Saved);
      ACanvas.RestoreState(State);
    end;
  end;

begin
  if FScaleOverride > 0 then
    FPaintScale := FScaleOverride
  else
    FPaintScale := ACanvas.Scale;
  FLastPalette := APalette;
  FLastExact := AExact;
  FHasPaint := True;
  UpdateAnimation;
  FScratchUsed := 0;
  if FTransition = ctNone then
  begin
    PaintParts(ACanvas, AOrigin, APalette, AExact, AOpacity, True, True, 1);
    Exit;
  end;
  ContentRect := TRectF.Create(AOrigin.X + 1, AOrigin.Y + DividerY + 1, AOrigin.X + ViewWidth - 1,
    AOrigin.Y + ViewHeight - 1);
  Center := PointF((ContentRect.Left + ContentRect.Right) / 2, (ContentRect.Top + ContentRect.Bottom) / 2);
  PaintParts(ACanvas, AOrigin, APalette, AExact, AOpacity, True, False, 1);
  T := NowMs - FTransitionStart;
  case FTransition of
    ctSlide:
      begin
        // Old and new content form one continuous grid that moves by the distance of a page.
        U := EaseOut(T / WinUICalendarSlideMs);
        Dy := Round(FSlideDir * WinUICalendarSlideDistance * U);
        // The row both pages share is drawn by the new content only, or it would be drawn twice.
        if FSlideDir > 0 then
          Region := TRectF.Create(0, DividerY + 1, ViewWidth, ItemGridY + 3 * ItemCellHeight)
        else
          Region := TRectF.Create(0, ItemGridY + ItemCellHeight, ViewWidth, ViewHeight);
        DrawSnapshot(Region, 1, -Dy, 1);
        DrawLive(1, WinUICalendarSlideDistance * FSlideDir - Dy, 1);
      end;
    ctZoomOut, ctZoomIn:
      if T < WinUICalendarZoomOutMs then
      begin
        U := EaseOut(T / WinUICalendarZoomOutMs);
        if FTransition = ctZoomOut then
          Scale := 1 + (WinUICalendarZoomNear - 1) * U
        else
          Scale := 1 + (WinUICalendarZoomFar - 1) * U;
        DrawSnapshot(TRectF.Create(0, DividerY + 1, ViewWidth, ViewHeight), Scale, 0, 1 - U);
      end
      else if T >= WinUICalendarZoomInDelayMs then
      begin
        U := EaseOut((T - WinUICalendarZoomInDelayMs) / WinUICalendarZoomInMs);
        if FTransition = ctZoomOut then
          Scale := WinUICalendarZoomFar + (1 - WinUICalendarZoomFar) * U
        else
          Scale := WinUICalendarZoomNear + (1 - WinUICalendarZoomNear) * U;
        Op := U;
        Dy := 0;
        DrawLive(Scale, Dy, Op);
      end;
  end;
end;

end.
