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

unit CWSFMX.WinUI.PickerPopup.Win;

{ Flyouts of the WinUI 3 TimePicker and DatePicker on Windows
  (TimePickerFlyoutPresenter, DatePickerFlyoutPresenter): the popup window of
  CWSFMX.WinUI.PopupWindow.Win with looping columns (LoopingSelector) and the
  accept / dismiss row. TCWSFMXPickerPopupWin holds everything the two share;
  TCWSFMXTimePickerPopupWin and TCWSFMXDatePickerPopupWin fill the columns and
  read the result.

  PIXELS (measured at 100 % scaling on the WinUI Gallery TimePicker and
  DatePicker pages, dark theme)

  - The flyout is as wide as the box (TimePicker 242 px, DatePicker 296 px)
    and lies over it, 397 px high: 1 px border, the 355 px list, a 1 px
    divider, the 39 px button row and the bottom border. Its highlight band
    (40 px) covers the box exactly, so the selected values sit where the box
    shows them. The band is 4 px in from the sides in the TimePicker and 5 px
    in the DatePicker.
  - Columns of the box and the flyout split the width between the 1 px border
    and the 1 px dividers by weight: TimePicker 1 : 1 : 1 (79 / 80 / 79 px),
    DatePicker month 132 : day 78 : year 78 (134 / 79 / 79 px). Dividers
    DividerStrokeColorDefault (0x3F over the surface, 0x5A over the band).
  - Items 40 px apart, text with the 0,3,0,6 padding of the box; the month
    column is left aligned (DatePickerFlyoutPresenterMonthPadding 9,3,0,6
    inside the 4 px item margin and the 2 px presenter margin).
  - The band is AccentFillColorDefault (0x4CC2FF), the text on it
    TextOnAccentFillColorPrimary. The selected item of each column adds a
    6 % black layer 6 px in from the column sides, rows 1 to 37 of the band.
  - Border SurfaceStrokeColorFlyout (0x22 over the surface).
  - The column with the keyboard focus has the two-stroke focus rect on its
    edges.

  BEHAVIOUR (LoopingSelector)

  - A column loops or not (the AM / PM and the year column do not).
  - A click on an item, the wheel, the arrow buttons that appear over the
    hovered column (34 px, Segoe glyphs EDDB / EDDC at 8 px, on the surface
    of the flyout itself) and the arrow keys scroll the column; the item that
    stops in the band is the selection.
  - Left / Right and Tab move the keyboard focus between the columns and the
    buttons, Enter or the check button accepts, Escape or the cross button
    dismisses. }

interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, System.SysUtils,
  System.Classes, FMX.Types, FMX.Graphics, CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics,
  CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.PopupWindow.Win, CWSFMX.WinUI.Animator;

const
  WinUITimePickerMinWidth = 242;          // TimePickerThemeMinWidth
  WinUIDatePickerMinWidth = 296;          // DatePickerThemeMinWidth
  WinUIPickerPopupItemHeight = 40;        // ...FlyoutPresenterItemHeight
  WinUIPickerPopupListHeight = 355;       // measured
  WinUIPickerPopupButtonRow = 41;         // AcceptDismissHostGridHeight
  WinUIPickerPopupHeight = 1 + WinUIPickerPopupListHeight + WinUIPickerPopupButtonRow;
  /// <summary>Top of the highlight band in the flyout (the list centered, rounded down).</summary>
  WinUIPickerPopupBandTop = 159;
  WinUITimePickerPopupBandInset = 4;      // measured
  WinUIDatePickerPopupBandInset = 5;      // measured
  WinUIPickerPopupArrowHeight = 34;       // LoopingSelectorUpDownButtonHeight
  WinUIPickerPopupArrowGlyph = 8;
  WinUIPickerPopupGlyphSize = 16;         // accept / dismiss glyphs
  WinUIPickerPopupCornerRadius = 8;       // OverlayCornerRadius
  WinUIPickerItemCornerRadius = 4;        // ControlCornerRadius
  /// <summary>Left padding of a left aligned (month) column in the box
  /// (DatePickerHostMonthPadding).</summary>
  WinUIPickerLeadingPadding = 9;
  WinUIPickerPopupScrollMs = 250;
  WinUIPickerPopupRepeatDelay = 250;      // RepeatButton
  WinUIPickerPopupRepeatInterval = 100;

type
  /// <summary>Look of the picker flyouts.</summary>
  TCWSFMXPickerPopupStyle = record
    Palette: TCWSFMXPalette;
    Background: TAlphaColor;
    Border: TAlphaColor;
    /// <summary>The highlight band and the text on it.</summary>
    Band: TAlphaColor;
    BandText: TAlphaColor;
    /// <summary>Layer of the selected item on the band.</summary>
    BandSelected: TAlphaColor;
    Shadow: Boolean;
    Acrylic: Boolean;
    AcrylicTint: TAlphaColor;
    class function FromPalette(const APalette: TCWSFMXPalette): TCWSFMXPickerPopupStyle; static;
  end;
  TCWSFMXTimePickerPopupStyle = TCWSFMXPickerPopupStyle;

  /// <summary>One column of the flyout (a LoopingSelector).</summary>
  TCWSFMXPickerColumn = record
    Labels: TArray<string>;
    Loop: Boolean;
    /// <summary>Left aligned with the month padding instead of centered.</summary>
    Leading: Boolean;
    /// <summary>Scroll position in items: the item at Pos sits in the band.
    /// Unwrapped for a looping column (any real number).</summary>
    Pos: Single;
    FromPos: Single;
    ToPos: Single;
    AnimStart: Double;
    Animating: Boolean;
    Left: Single;
    Right: Single;
    function Count: Integer; inline;
    /// <summary>Index of the item at the unwrapped position AK, -1 for none.</summary>
    function IndexOf(const AK: Integer): Integer;
    /// <summary>Index of the item the column is scrolling to.</summary>
    function Selected: Integer;
  end;

  TCWSFMXPickerPopupPart = (tppNone, tppItem, tppUp, tppDown, tppAccept, tppDismiss);

  /// <summary>Base of the TimePicker and DatePicker flyouts.</summary>
  TCWSFMXPickerPopupWin = class(TCWSFMXCustomPopupWin)
  private
    FStyle: TCWSFMXPickerPopupStyle;
    FBoxRect: TRect;
    FDesignWidth: Single;
    FBandInset: Single;
    FFocusColumn: Integer;
    FFocusVisible: Boolean;
    FHotColumn: Integer;
    FHotPart: TCWSFMXPickerPopupPart;
    FHotItem: Integer;
    FDownColumn: Integer;
    FDownPart: TCWSFMXPickerPopupPart;
    FDownItem: Integer;
    FAnimTimer: Boolean; // subscribed to TCWSFMXAnimator
    FRepeatTimer: Boolean;
    function ToView(const AValue: Integer): Single;
    function NowMs: Double;
    function ItemTop(const ACol: Integer; const AK: Integer): Single;
    function ListRect: TRectF;
    function UpRect(const ACol: Integer): TRectF;
    function DownRect(const ACol: Integer): TRectF;
    function AcceptRect: TRectF;
    function DismissRect: TRectF;
    procedure HitTest(const AX, AY: Single; out ACol: Integer;
      out APart: TCWSFMXPickerPopupPart; out AItem: Integer);
    procedure Step(const ACol, ADelta: Integer);
    function Tick: Boolean;
    procedure StartAnimTimer;
    procedure AnimTick(const AFrameMs: Double);
    procedure StopTimers;
    procedure PaintColumn(const ACanvas: TCanvas; const ACol: Integer; const AOnBand: Boolean);
    procedure PaintArrows(const ACanvas: TCanvas; const ACol: Integer);
    procedure PaintButton(const ACanvas: TCanvas; const ARect: TRectF; const AGlyph: string;
      const APart: TCWSFMXPickerPopupPart);
    procedure PaintFocus(const ACanvas: TCanvas; const ARect: TRectF);
  protected
    FColumns: TArray<TCWSFMXPickerColumn>;
    /// <summary>Starts a column at item ASelected.</summary>
    procedure InitColumn(const ACol: Integer; const ALabels: TArray<string>; const ALoop: Boolean;
      const ASelected: Integer; const ALeading: Boolean = False);
    /// <summary>Opens the flyout over the box once FColumns are filled.
    /// AWeights split the width between the columns.</summary>
    procedure OpenAt(const AOwnerWnd: HWND; const AStyle: TCWSFMXPickerPopupStyle;
      const ABoxRect: TRect; const AKeyboard: Boolean; const AMinWidth, ABandInset: Single;
      const AWeights: TArray<Single>);
    procedure ScrollTo(const ACol: Integer; const AK: Single);
    /// <summary>The column is scrolling to a new item (a click, a key, the wheel).</summary>
    procedure ColumnChanged(const ACol: Integer); virtual;
    /// <summary>Replaces the items of a column, keeping its selection where it fits.</summary>
    procedure SetColumnLabels(const ACol: Integer; const ALabels: TArray<string>);
    /// <summary>The check button or Enter: read the result, Close, report it.</summary>
    procedure Accept; virtual; abstract;
    procedure Measure; override;
    procedure RenderContent; override;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>; override;
    function SurfaceCornerRadius: Single; override;
    function HasShadow: Boolean; override;
    function ItemCount: Integer; override;
    function HandleKey(const AKey: Word): Boolean; override;
    function HandleWheel(const ADelta: Integer): Boolean; override;
    procedure AdjustPosition(var APoint: TPoint; const AWork: TRect); override;
    function WndProc(const AMsg: UINT; const AWParam: WPARAM;
      const ALParam: LPARAM): LRESULT; override;
  public
    /// <summary>A key that reached the owner instead of the keyboard hook
    /// (posted, not typed): handled like a typed one.</summary>
    function SendKey(const AKey: Word): Boolean;
    procedure Close; override;
  end;

  TCWSFMXTimePickedEvent = TProc<Integer, Integer>;

  /// <summary>The flyout of a TimePicker.</summary>
  TCWSFMXTimePickerPopupWin = class(TCWSFMXPickerPopupWin)
  private
    FIs24Hour: Boolean;
    FMinuteIncrement: Integer;
    FOnTimePicked: TCWSFMXTimePickedEvent;
  protected
    procedure Accept; override;
  public
    /// <summary>Opens the flyout over the box.</summary>
    /// <param name="AHour">0..23.</param>
    /// <param name="ABoxRect">The box of the picker in screen pixels.</param>
    /// <param name="AKeyboard">Opened from the keyboard: the focus rect shows.</param>
    procedure Popup(const AOwnerWnd: HWND; const AHour, AMinute: Integer; const A24Hour: Boolean;
      const AMinuteIncrement: Integer; const AAM, APM: string;
      const AStyle: TCWSFMXPickerPopupStyle; const ABoxRect: TRect; const AKeyboard: Boolean);
    /// <summary>Hour (0..23) and minute currently in the band.</summary>
    procedure GetTime(out AHour, AMinute: Integer);
    property OnTimePicked: TCWSFMXTimePickedEvent read FOnTimePicked write FOnTimePicked;
  end;

  /// <summary>A part of the date: the columns of a DatePicker in the order
  /// of the locale.</summary>
  TCWSFMXDatePart = (dpkDay, dpkMonth, dpkYear);
  TCWSFMXDatePartOrder = TArray<TCWSFMXDatePart>;

  /// <summary>The flyout of a DatePicker.</summary>
  TCWSFMXDatePickerPopupWin = class(TCWSFMXPickerPopupWin)
  private
    FOrder: TCWSFMXDatePartOrder;
    FDate: TDate;
    FMinYear: Integer;
    FDayFormat: string;
    FOnDatePicked: TProc<TDate>;
    function ColumnOf(const APart: TCWSFMXDatePart): Integer;
    function PartValue(const APart: TCWSFMXDatePart; out AValue: Integer): Boolean;
    function DayLabels(const AYear, AMonth: Integer): TArray<string>;
  protected
    procedure ColumnChanged(const ACol: Integer); override;
    procedure Accept; override;
  public
    /// <summary>Opens the flyout over the box.</summary>
    /// <param name="AOrder">The visible columns, left to right.</param>
    /// <param name="AMonthNames">The 12 labels of the month column.</param>
    procedure Popup(const AOwnerWnd: HWND; const ADate: TDate; const AMinYear, AMaxYear: Integer;
      const AOrder: TCWSFMXDatePartOrder; const AMonthNames: TArray<string>; const ADayFormat: string;
      const AStyle: TCWSFMXPickerPopupStyle; const ABoxRect: TRect; const AKeyboard: Boolean);
    /// <summary>The date currently in the band (hidden parts keep the
    /// date the flyout opened with).</summary>
    function GetDate: TDate;
    property OnDatePicked: TProc<TDate> read FOnDatePicked write FOnDatePicked;
  end;

{$ENDIF}

/// <summary>Columns of the box and the flyout: left and right edges of the
/// columns in a box AWidth wide with a 1 px border and 1 px dividers, the
/// room split by AWeights and rounded at the edges.</summary>
procedure PickerColumnEdges(const AWidth: Single; const AWeights: TArray<Single>;
  out ALefts, ARights: TArray<Single>);


implementation

uses
  System.Math{$IFDEF MSWINDOWS}, System.Math.Vectors, System.DateUtils{$ENDIF};

const
  RepeatTimerId = 2;

procedure PickerColumnEdges(const AWidth: Single; const AWeights: TArray<Single>;
  out ALefts, ARights: TArray<Single>);
var
  Avail, Total, Cum: Single;
  I, N: Integer;
begin
  // Measured 79 / 80 / 79 in 242 (1 : 1 : 1) and 134 / 79 / 79 in 296
  // (132 : 78 : 78): the columns split the room between the border and the
  // dividers by weight, rounded at their edges.
  N := Length(AWeights);
  SetLength(ALefts, N);
  SetLength(ARights, N);
  if N = 0 then
    Exit;
  Total := 0;
  for I := 0 to N - 1 do
    Total := Total + AWeights[I];
  if Total <= 0 then
    Total := 1;
  Avail := AWidth - 2 - (N - 1);
  Cum := 0;
  for I := 0 to N - 1 do
  begin
    ALefts[I] := 1 + Round(Cum * Avail / Total) + I;
    Cum := Cum + AWeights[I];
    ARights[I] := 1 + Round(Cum * Avail / Total) + I;
  end;
end;

{$IFDEF MSWINDOWS}

{ TCWSFMXPickerPopupStyle }

class function TCWSFMXPickerPopupStyle.FromPalette(
  const APalette: TCWSFMXPalette): TCWSFMXPickerPopupStyle;
begin
  Result := Default(TCWSFMXPickerPopupStyle);
  Result.Palette := APalette;
  Result.Shadow := True;
  Result.Acrylic := True;
  Result.AcrylicTint := APalette.AcrylicBackgroundFillDefaultFallback;
  Result.Background := APalette.AcrylicBackgroundFillDefaultFallback;
  Result.Border := APalette.SurfaceStrokeFlyout;
  Result.Band := APalette.AccentFillDefault;
  Result.BandText := APalette.TextOnAccentFillPrimary;
  // Measured: 0x4CC2FF becomes 0x48B7F0 under the selected item.
  Result.BandSelected := TAlphaColor($0F000000);
end;

{ TCWSFMXPickerColumn }

function TCWSFMXPickerColumn.Count: Integer;
begin
  Result := Length(Labels);
end;

function TCWSFMXPickerColumn.IndexOf(const AK: Integer): Integer;
var
  N: Integer;
begin
  N := Count;
  if N = 0 then
    Exit(-1);
  if Loop then
    Result := ((AK mod N) + N) mod N
  else if (AK >= 0) and (AK < N) then
    Result := AK
  else
    Result := -1;
end;

function TCWSFMXPickerColumn.Selected: Integer;
begin
  Result := Max(0, IndexOf(Round(ToPos)));
end;

{ TCWSFMXPickerPopupWin }

function TCWSFMXPickerPopupWin.ToView(const AValue: Integer): Single;
begin
  Result := AValue / FScale;
end;

function TCWSFMXPickerPopupWin.NowMs: Double;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

procedure TCWSFMXPickerPopupWin.InitColumn(const ACol: Integer; const ALabels: TArray<string>;
  const ALoop: Boolean; const ASelected: Integer; const ALeading: Boolean);
var
  Sel: Integer;
begin
  Sel := EnsureRange(ASelected, 0, Max(0, Length(ALabels) - 1));
  FColumns[ACol] := Default(TCWSFMXPickerColumn);
  FColumns[ACol].Labels := ALabels;
  FColumns[ACol].Loop := ALoop;
  FColumns[ACol].Leading := ALeading;
  FColumns[ACol].Pos := Sel;
  FColumns[ACol].FromPos := Sel;
  FColumns[ACol].ToPos := Sel;
end;

procedure TCWSFMXPickerPopupWin.OpenAt(const AOwnerWnd: HWND;
  const AStyle: TCWSFMXPickerPopupStyle; const ABoxRect: TRect; const AKeyboard: Boolean;
  const AMinWidth, ABandInset: Single; const AWeights: TArray<Single>);
var
  I: Integer;
  Lefts, Rights: TArray<Single>;
begin
  FStyle := AStyle;
  FBoxRect := ABoxRect;
  FBandInset := ABandInset;
  FFocusColumn := 0;
  FFocusVisible := AKeyboard;
  FHotColumn := -1;
  FHotPart := tppNone;
  FHotItem := -1;
  FDownColumn := -1;
  FDownPart := tppNone;
  FDownItem := -1;
  FTrackingLeave := False;

  PrepareBackdrop(FStyle.Acrylic, FStyle.AcrylicTint);
  PrepareScale(AOwnerWnd);
  FDesignWidth := Max(AMinWidth, ABoxRect.Width / FScale);
  PickerColumnEdges(FDesignWidth, AWeights, Lefts, Rights);
  for I := 0 to High(FColumns) do
  begin
    FColumns[I].Left := Lefts[I];
    FColumns[I].Right := Rights[I];
  end;
  Measure;
  BuildMaskAndShadow;
  // The band lies over the box.
  ShowAt(AOwnerWnd, TPoint.Create(ABoxRect.Left,
    Round((ABoxRect.Top + ABoxRect.Bottom) / 2 - S(WinUIPickerPopupBandTop +
    WinUIPickerPopupItemHeight / 2))));
end;

procedure TCWSFMXPickerPopupWin.ColumnChanged(const ACol: Integer);
begin
end;

procedure TCWSFMXPickerPopupWin.SetColumnLabels(const ACol: Integer;
  const ALabels: TArray<string>);
var
  Sel: Integer;
begin
  if (ACol < 0) or (ACol > High(FColumns)) or (Length(ALabels) = 0) then
    Exit;
  if Length(ALabels) = FColumns[ACol].Count then
  begin
    FColumns[ACol].Labels := ALabels;
    Exit;
  end;
  // A new count changes what the unwrapped positions mean: the column stops
  // on its selection (clamped to the new count).
  Sel := Min(FColumns[ACol].Selected, Length(ALabels) - 1);
  FColumns[ACol].Labels := ALabels;
  FColumns[ACol].Animating := False;
  FColumns[ACol].Pos := Sel;
  FColumns[ACol].FromPos := Sel;
  FColumns[ACol].ToPos := Sel;
end;

procedure TCWSFMXPickerPopupWin.StopTimers;
begin
  if FAnimTimer then
    TCWSFMXAnimator.Unsubscribe(AnimTick);
  if FWnd <> 0 then
  begin
    if FRepeatTimer then
      KillTimer(FWnd, RepeatTimerId);
  end;
  FAnimTimer := False;
  FRepeatTimer := False;
end;

procedure TCWSFMXPickerPopupWin.Close;
begin
  StopTimers;
  inherited;
end;

function TCWSFMXPickerPopupWin.SendKey(const AKey: Word): Boolean;
begin
  Result := Visible and HandleKey(AKey);
end;

procedure TCWSFMXPickerPopupWin.Measure;
var
  E: TRectF;
begin
  FWidth := Round(S(FDesignWidth));
  FHeight := Round(S(WinUIPickerPopupHeight));
  SetLength(FItemRects, 0);
  if OwnShadow then
  begin
    E := TCWSFMXBoxShadow.Extent(ShadowLayers);
    FMargin := Ceil(Max(Max(E.Left, E.Right), Max(E.Top, E.Bottom)));
  end
  else
    FMargin := 0;
end;

function TCWSFMXPickerPopupWin.ItemCount: Integer;
begin
  Result := 0;
end;

function TCWSFMXPickerPopupWin.HasShadow: Boolean;
begin
  Result := FStyle.Shadow;
end;

function TCWSFMXPickerPopupWin.SurfaceCornerRadius: Single;
begin
  Result := WinUIPickerPopupCornerRadius;
end;

function TCWSFMXPickerPopupWin.ShadowLayers: TArray<TCWSFMXShadowLayer>;
var
  Base: TArray<TCWSFMXShadowLayer>;
  I: Integer;
begin
  Base := WinUIFlyoutShadow(FStyle.Palette.IsDark);
  SetLength(Result, Length(Base));
  for I := 0 to High(Base) do
    Result[I] := TCWSFMXShadowLayer.Create(S(Base[I].OffsetY), S(Base[I].Blur), Base[I].Opacity);
end;

procedure TCWSFMXPickerPopupWin.AdjustPosition(var APoint: TPoint; const AWork: TRect);
begin
  // Kept on the work area; the band then no longer matches the box.
  if APoint.Y + FHeight > AWork.Bottom then
    APoint.Y := AWork.Bottom - FHeight;
  if APoint.Y < AWork.Top then
    APoint.Y := AWork.Top;
end;

{ Geometry (design units, surface coordinates) }

function TCWSFMXPickerPopupWin.ListRect: TRectF;
begin
  Result := TRectF.Create(1, 1, FDesignWidth - 1, 1 + WinUIPickerPopupListHeight);
end;

function TCWSFMXPickerPopupWin.ItemTop(const ACol: Integer; const AK: Integer): Single;
begin
  Result := WinUIPickerPopupBandTop + (AK - FColumns[ACol].Pos) * WinUIPickerPopupItemHeight;
end;

function TCWSFMXPickerPopupWin.UpRect(const ACol: Integer): TRectF;
var
  L: TRectF;
begin
  L := ListRect;
  Result := TRectF.Create(FColumns[ACol].Left, L.Top, FColumns[ACol].Right,
    L.Top + WinUIPickerPopupArrowHeight);
end;

function TCWSFMXPickerPopupWin.DownRect(const ACol: Integer): TRectF;
var
  L: TRectF;
begin
  L := ListRect;
  Result := TRectF.Create(FColumns[ACol].Left, L.Bottom - WinUIPickerPopupArrowHeight,
    FColumns[ACol].Right, L.Bottom);
end;

function TCWSFMXPickerPopupWin.AcceptRect: TRectF;
var
  Top, Mid: Single;
begin
  // AcceptDismissHostGrid: two halves; both buttons take
  // DatePickerFlyoutPresenterDismissMargin (2,4,4,4). Measured: the glyphs
  // sit 1 px lower than a 4 px top margin gives.
  Top := 1 + WinUIPickerPopupListHeight;
  Mid := Round(FDesignWidth / 2);
  Result := TRectF.Create(1 + 2, Top + 5, Mid - 4, Top + 5 + 32);
end;

function TCWSFMXPickerPopupWin.DismissRect: TRectF;
var
  Top, Mid: Single;
begin
  Top := 1 + WinUIPickerPopupListHeight;
  Mid := Round(FDesignWidth / 2);
  Result := TRectF.Create(Mid + 2, Top + 5, FDesignWidth - 1 - 4, Top + 5 + 32);
end;

procedure TCWSFMXPickerPopupWin.HitTest(const AX, AY: Single; out ACol: Integer;
  out APart: TCWSFMXPickerPopupPart; out AItem: Integer);
var
  I, K: Integer;
  P: TPointF;
begin
  ACol := -1;
  APart := tppNone;
  AItem := -1;
  P := TPointF.Create(AX, AY);
  if AcceptRect.Contains(P) then
    APart := tppAccept
  else if DismissRect.Contains(P) then
    APart := tppDismiss
  else if ListRect.Contains(P) then
    for I := 0 to High(FColumns) do
      if (AX >= FColumns[I].Left) and (AX < FColumns[I].Right) then
      begin
        ACol := I;
        if UpRect(I).Contains(P) then
          APart := tppUp
        else if DownRect(I).Contains(P) then
          APart := tppDown
        else
        begin
          K := Floor(FColumns[I].Pos + (AY - WinUIPickerPopupBandTop) /
            WinUIPickerPopupItemHeight);
          if FColumns[I].IndexOf(K) >= 0 then
          begin
            APart := tppItem;
            AItem := K;
          end;
        end;
        Break;
      end;
end;

{ Scrolling }

procedure TCWSFMXPickerPopupWin.ScrollTo(const ACol: Integer; const AK: Single);
var
  Target: Single;
begin
  Target := AK;
  if not FColumns[ACol].Loop then
    Target := EnsureRange(Target, 0, FColumns[ACol].Count - 1);
  if SameValue(Target, FColumns[ACol].ToPos, 0.001) then
    Exit;
  FColumns[ACol].FromPos := FColumns[ACol].Pos;
  FColumns[ACol].ToPos := Target;
  FColumns[ACol].AnimStart := NowMs;
  FColumns[ACol].Animating := True;
  StartAnimTimer;
  ColumnChanged(ACol);
  Redraw;
end;

procedure TCWSFMXPickerPopupWin.Step(const ACol, ADelta: Integer);
begin
  if (ACol < 0) or (ACol > High(FColumns)) then
    Exit;
  ScrollTo(ACol, Round(FColumns[ACol].ToPos) + ADelta);
end;

procedure TCWSFMXPickerPopupWin.StartAnimTimer;
begin
  if (FWnd <> 0) and not FAnimTimer then
  begin
    // Frames from the shared animator (display refresh), not a 15 ms WM_TIMER.
    FAnimTimer := True;
    TCWSFMXAnimator.Subscribe(AnimTick);
  end;
end;

procedure TCWSFMXPickerPopupWin.AnimTick(const AFrameMs: Double);
begin
  if (FWnd = 0) or not Tick then
  begin
    TCWSFMXAnimator.Unsubscribe(AnimTick);
    FAnimTimer := False;
  end;
end;

function TCWSFMXPickerPopupWin.Tick: Boolean;
var
  I, N: Integer;
  T: Single;
  Shift: Single;
begin
  Result := False;
  for I := 0 to High(FColumns) do
    if FColumns[I].Animating then
    begin
      T := Min(1, (NowMs - FColumns[I].AnimStart) / WinUIPickerPopupScrollMs);
      FColumns[I].Pos := FColumns[I].FromPos + (FColumns[I].ToPos - FColumns[I].FromPos) *
        CubicBezier(0.1, 0.9, 0.2, 1, T);
      if T >= 1 then
      begin
        FColumns[I].Animating := False;
        FColumns[I].Pos := FColumns[I].ToPos;
        // Back into 0..Count-1 so the unwrapped position never runs away.
        N := FColumns[I].Count;
        if FColumns[I].Loop and (N > 0) then
        begin
          Shift := Floor(FColumns[I].Pos / N) * N;
          FColumns[I].Pos := FColumns[I].Pos - Shift;
          FColumns[I].ToPos := FColumns[I].ToPos - Shift;
          FColumns[I].FromPos := FColumns[I].FromPos - Shift;
        end;
      end
      else
        Result := True;
    end;
  Redraw;
end;

{ Painting }

procedure TCWSFMXPickerPopupWin.PaintColumn(const ACanvas: TCanvas; const ACol: Integer;
  const AOnBand: Boolean);
var
  C: TCWSFMXPickerColumn;
  K, KFirst, KLast, Idx: Integer;
  Top: Single;
  R: TRectF;
  Pal: TCWSFMXPalette;
  Color: TAlphaColor;
  IsHot, IsDown: Boolean;
begin
  C := FColumns[ACol];
  Pal := FStyle.Palette;
  KFirst := Floor(C.Pos - WinUIPickerPopupBandTop / WinUIPickerPopupItemHeight) - 1;
  KLast := Ceil(C.Pos + (WinUIPickerPopupListHeight - WinUIPickerPopupBandTop) /
    WinUIPickerPopupItemHeight) + 1;
  for K := KFirst to KLast do
  begin
    Idx := C.IndexOf(K);
    if Idx < 0 then
      Continue;
    Top := ItemTop(ACol, K);
    IsHot := (FHotColumn = ACol) and (FHotPart = tppItem) and (FHotItem = K);
    IsDown := IsHot and (FDownColumn = ACol) and (FDownPart = tppItem) and (FDownItem = K);
    if AOnBand then
      Color := FStyle.BandText
    else
    begin
      // LoopingSelectorItem: hover SubtleFillSecondary, pressed Tertiary with
      // secondary text, inside the 4,2,4,2 item margin.
      if IsHot then
      begin
        R := TRectF.Create(C.Left + 4, Top + 2, C.Right - 4, Top + WinUIPickerPopupItemHeight - 2);
        if IsDown then
          FillRoundRect(ACanvas, R, WinUIPickerItemCornerRadius, Pal.SubtleFillTertiary, 1)
        else
          FillRoundRect(ACanvas, R, WinUIPickerItemCornerRadius, Pal.SubtleFillSecondary, 1);
      end;
      if IsDown then
        Color := Pal.TextFillSecondary
      else
        Color := Pal.TextFillPrimary;
    end;
    // ...FlyoutPresenterItemPadding 0,3,0,6; a left aligned (month) column
    // has the 9 px month padding inside the 4 px item margin and the 2 px
    // margin of the presenter.
    R := TRectF.Create(C.Left, Top + 3, C.Right, Top + WinUIPickerPopupItemHeight - 6);
    if C.Leading then
    begin
      R.Left := C.Left + 4 + 2 + WinUIPickerLeadingPadding;
      DrawWinUIText(ACanvas, R, C.Labels[Idx], WinUITextFontFamily, WinUIControlFontSize,
        TFontWeight.Regular, Color, 1, TTextAlign.Leading, TTextAlign.Center);
    end
    else
      DrawWinUIText(ACanvas, R, C.Labels[Idx], WinUITextFontFamily, WinUIControlFontSize,
        TFontWeight.Regular, Color, 1, TTextAlign.Center, TTextAlign.Center);
  end;
end;

procedure TCWSFMXPickerPopupWin.PaintArrows(const ACanvas: TCanvas; const ACol: Integer);
var
  Pal: TCWSFMXPalette;

  procedure PaintArrow(const ARect: TRectF; const AGlyph: string;
    const APart: TCWSFMXPickerPopupPart);
  var
    Hot, Down: Boolean;
    Color: TAlphaColor;
    G: TRectF;
    Size: Single;
  begin
    Hot := (FHotColumn = ACol) and (FHotPart = APart);
    Down := Hot and (FDownColumn = ACol) and (FDownPart = APart);
    // LoopingSelectorUpDownButtonBackground (the acrylic of the flyout) is the
    // background of the outer Grid and stays; only the inner RootBorder turns
    // transparent under the pointer. It is the surface itself: the items are
    // not painted under it (PaintColumn), and no box of its own shows.
    if Hot then
      Color := Pal.TextFillPrimary
    else
      Color := Pal.TextFillSecondary;
    Size := WinUIPickerPopupArrowGlyph;
    if Down then
      Size := Size * 0.875;   // LoopingSelectorUpDownButtonScalePressed
    G := ARect;
    DrawWinUIText(ACanvas, G, AGlyph, WinUISymbolFontFamily, Size, TFontWeight.Regular, Color, 1,
      TTextAlign.Center, TTextAlign.Center);
  end;

begin
  Pal := FStyle.Palette;
  if FColumns[ACol].Loop or (FColumns[ACol].Count > 1) then
  begin
    PaintArrow(UpRect(ACol), #$EDDB, tppUp);
    PaintArrow(DownRect(ACol), #$EDDC, tppDown);
  end;
end;

procedure TCWSFMXPickerPopupWin.PaintButton(const ACanvas: TCanvas; const ARect: TRectF;
  const AGlyph: string; const APart: TCWSFMXPickerPopupPart);
var
  Pal: TCWSFMXPalette;
  Hot, Down: Boolean;
begin
  Pal := FStyle.Palette;
  Hot := FHotPart = APart;
  Down := Hot and (FDownPart = APart);
  // DateTimePickerFlyoutButtonStyle: transparent, SubtleFillSecondary under
  // the pointer, Tertiary pressed; the glyph stays TextFillPrimary.
  if Down then
    FillRoundRect(ACanvas, ARect, WinUIPickerItemCornerRadius, Pal.SubtleFillTertiary, 1)
  else if Hot then
    FillRoundRect(ACanvas, ARect, WinUIPickerItemCornerRadius, Pal.SubtleFillSecondary, 1);
  DrawWinUIText(ACanvas, ARect, AGlyph, WinUISymbolFontFamily, WinUIPickerPopupGlyphSize,
    TFontWeight.Regular, Pal.TextFillPrimary, 1, TTextAlign.Center, TTextAlign.Center);
end;

procedure TCWSFMXPickerPopupWin.PaintFocus(const ACanvas: TCanvas; const ARect: TRectF);
var
  R: TRectF;
begin
  R := ARect;
  DrawRoundRectBorder(ACanvas, R, TCWSFMXCornerRadii.Uniform(WinUIPickerItemCornerRadius),
    TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
    WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness), TAlphaColors.Null,
    FStyle.Palette.FocusStrokeOuter, 1);
  R.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
  DrawRoundRectBorder(ACanvas, R, TCWSFMXCornerRadii.Uniform(WinUIPickerItemCornerRadius -
    WinUIFocusStrokeOuterThickness), TRectF.Create(WinUIFocusStrokeInnerThickness,
    WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness),
    TAlphaColors.Null, FStyle.Palette.FocusStrokeInner, 1);
end;

procedure TCWSFMXPickerPopupWin.RenderContent;
var
  Bitmap: TBitmap;
  Canvas: TCanvas;
  Data: TBitmapData;
  Y, I: Integer;
  Thickness: Single;
  L, Band, R: TRectF;
  State: TCanvasSaveState;
  ColState: TCanvasSaveState;
  Pal: TCWSFMXPalette;
begin
  Pal := FStyle.Palette;
  Bitmap := TBitmap.Create(FWidth, FHeight);
  try
    Canvas := Bitmap.Canvas;
    if not Canvas.BeginScene then
      Exit;
    try
      Canvas.Clear(SurfaceFill(FStyle.Background));
      Canvas.SetMatrix(TMatrix.CreateScaling(FScale, FScale));
      L := ListRect;
      Band := TRectF.Create(FBandInset, WinUIPickerPopupBandTop,
        FDesignWidth - FBandInset,
        WinUIPickerPopupBandTop + WinUIPickerPopupItemHeight);

      // The columns.
      State := Canvas.SaveState;
      try
        Canvas.IntersectClipRect(L);
        for I := 0 to High(FColumns) do
          if I = FHotColumn then
          begin
            // The arrow buttons of the hovered column cover its items with the
            // background of the flyout: nothing is painted under them.
            ColState := Canvas.SaveState;
            try
              Canvas.IntersectClipRect(TRectF.Create(L.Left, UpRect(I).Bottom, L.Right,
                DownRect(I).Top));
              PaintColumn(Canvas, I, False);
            finally
              Canvas.RestoreState(ColState);
            end;
          end
          else
            PaintColumn(Canvas, I, False);
      finally
        Canvas.RestoreState(State);
      end;

      // The band, the selected items on it and their text in the band color
      // (MonochromaticOverlayPresenter).
      FillRoundRect(Canvas, Band, WinUIPickerItemCornerRadius, FStyle.Band, 1);
      // The selected item layer, 6 px in from the column sides. Measured on
      // both Gallery pickers, its corners are whole pixels: a looping column
      // has rows 1 (2 px in) to 36 of the band, cut square at the bottom; a
      // column that does not loop has rows 2 to 37, 1 px in on the first and
      // the last row.
      Canvas.Fill.Kind := TBrushKind.Solid;
      Canvas.Fill.Color := FStyle.BandSelected;
      for I := 0 to High(FColumns) do
      begin
        R := TRectF.Create(FColumns[I].Left + 6, Band.Top, FColumns[I].Right - 6, Band.Top);
        if FColumns[I].Loop then
        begin
          Canvas.FillRect(TRectF.Create(R.Left + 2, R.Top + 1, R.Right - 2, R.Top + 2), 1);
          Canvas.FillRect(TRectF.Create(R.Left, R.Top + 2, R.Right, R.Top + 37), 1);
        end
        else
        begin
          Canvas.FillRect(TRectF.Create(R.Left + 1, R.Top + 2, R.Right - 1, R.Top + 3), 1);
          Canvas.FillRect(TRectF.Create(R.Left, R.Top + 3, R.Right, R.Top + 37), 1);
          Canvas.FillRect(TRectF.Create(R.Left + 1, R.Top + 37, R.Right - 1, R.Top + 38), 1);
        end;
      end;
      State := Canvas.SaveState;
      try
        Canvas.IntersectClipRect(Band);
        for I := 0 to High(FColumns) do
          PaintColumn(Canvas, I, True);
      finally
        Canvas.RestoreState(State);
      end;

      // Arrows over the hovered column.
      if (FHotColumn >= 0) and (FHotColumn <= High(FColumns)) then
      begin
        State := Canvas.SaveState;
        try
          Canvas.IntersectClipRect(L);
          PaintArrows(Canvas, FHotColumn);
        finally
          Canvas.RestoreState(State);
        end;
      end;

      // Dividers between the columns and over the button row.
      Canvas.Fill.Kind := TBrushKind.Solid;
      Canvas.Fill.Color := Pal.DividerStrokeDefault;
      for I := 0 to High(FColumns) - 1 do
        Canvas.FillRect(TRectF.Create(FColumns[I].Right, L.Top, FColumns[I].Right + 1, L.Bottom),
          0, 0, AllCorners, 1);
      Canvas.FillRect(TRectF.Create(1, L.Bottom, FDesignWidth - 1, L.Bottom + 1), 0, 0, AllCorners, 1);

      PaintButton(Canvas, AcceptRect, #$E8FB, tppAccept);
      PaintButton(Canvas, DismissRect, #$E711, tppDismiss);

      if FFocusVisible and (FFocusColumn >= 0) and (FFocusColumn <= High(FColumns)) then
        PaintFocus(Canvas, TRectF.Create(FColumns[FFocusColumn].Left, L.Top,
          FColumns[FFocusColumn].Right, L.Bottom))
      else if FFocusVisible and (FFocusColumn = Length(FColumns)) then
        PaintFocus(Canvas, AcceptRect)
      else if FFocusVisible and (FFocusColumn = Length(FColumns) + 1) then
        PaintFocus(Canvas, DismissRect);

      Canvas.SetMatrix(TMatrix.Identity);
      Thickness := Max(1, Round(S(1)));
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Thickness := Thickness;
      Canvas.Stroke.Color := FStyle.Border;
      Canvas.DrawRect(TRectF.Create(Thickness / 2, Thickness / 2, FWidth - Thickness / 2,
        FHeight - Thickness / 2), S(WinUIPickerPopupCornerRadius),
        S(WinUIPickerPopupCornerRadius), AllCorners, 1);
    finally
      Canvas.EndScene;
    end;

    SetLength(FContent, FWidth * FHeight * 4);
    if Bitmap.Map(TMapAccess.Read, Data) then
    try
      for Y := 0 to FHeight - 1 do
        Move(Data.GetScanline(Y)^, FContent[Y * FWidth * 4], FWidth * 4);
    finally
      Bitmap.Unmap(Data);
    end;
  finally
    Bitmap.Free;
  end;
end;

{ Input }

function TCWSFMXPickerPopupWin.HandleKey(const AKey: Word): Boolean;
var
  Last: Integer;
begin
  Result := True;
  // Focus stops: the columns, then the accept and the dismiss button.
  Last := Length(FColumns) + 1;
  case AKey of
    VK_ESCAPE:
      Close;
    VK_RETURN:
      if FFocusColumn = Last then
        Close
      else
        Accept;
    VK_SPACE:
      if FFocusColumn = Last then
        Close
      else if FFocusColumn = Last - 1 then
        Accept;
    VK_UP:
      begin
        FFocusVisible := True;
        Step(FFocusColumn, -1);
      end;
    VK_DOWN:
      begin
        FFocusVisible := True;
        Step(FFocusColumn, 1);
      end;
    VK_PRIOR:
      begin
        FFocusVisible := True;
        Step(FFocusColumn, -5);
      end;
    VK_NEXT:
      begin
        FFocusVisible := True;
        Step(FFocusColumn, 5);
      end;
    VK_HOME, VK_END:
      if FFocusColumn <= High(FColumns) then
      begin
        FFocusVisible := True;
        if AKey = VK_HOME then
          ScrollTo(FFocusColumn, Round(FColumns[FFocusColumn].ToPos) -
            FColumns[FFocusColumn].Selected)
        else
          ScrollTo(FFocusColumn, Round(FColumns[FFocusColumn].ToPos) -
            FColumns[FFocusColumn].Selected + FColumns[FFocusColumn].Count - 1);
      end;
    VK_LEFT:
      begin
        FFocusVisible := True;
        if FFocusColumn > 0 then
          Dec(FFocusColumn);
        Redraw;
      end;
    VK_RIGHT:
      begin
        FFocusVisible := True;
        if FFocusColumn < High(FColumns) then
          Inc(FFocusColumn);
        Redraw;
      end;
    VK_TAB:
      begin
        FFocusVisible := True;
        if GetKeyState(VK_SHIFT) < 0 then
          FFocusColumn := (FFocusColumn + Last) mod (Last + 1)
        else
          FFocusColumn := (FFocusColumn + 1) mod (Last + 1);
        Redraw;
      end;
  else
    Result := False;
  end;
end;

function TCWSFMXPickerPopupWin.HandleWheel(const ADelta: Integer): Boolean;
var
  P: TPoint;
  Col, Item: Integer;
  Part: TCWSFMXPickerPopupPart;
  Notches: Integer;
begin
  Result := True;
  if FWnd = 0 then
    Exit;
  GetCursorPos(P);
  Winapi.Windows.ScreenToClient(FWnd, P);
  HitTest(ToView(P.X - FMargin), ToView(P.Y - FMargin), Col, Part, Item);
  if Col < 0 then
    Exit;
  Notches := -ADelta div WHEEL_DELTA;
  if Notches = 0 then
    Notches := -Sign(ADelta);
  Step(Col, Notches);
end;

function TCWSFMXPickerPopupWin.WndProc(const AMsg: UINT; const AWParam: WPARAM;
  const ALParam: LPARAM): LRESULT;
var
  Tme: TTrackMouseEvent;
  X, Y, Col, Item: Integer;
  Part: TCWSFMXPickerPopupPart;
  WasCol, WasItem: Integer;
  WasPart: TCWSFMXPickerPopupPart;
begin
  X := SmallInt(LoWord(DWORD(ALParam))) - FMargin;
  Y := SmallInt(HiWord(DWORD(ALParam))) - FMargin;
  case AMsg of
    WM_TIMER:
      begin
        if AWParam = RepeatTimerId then
        begin
          if (FWnd <> 0) and FRepeatTimer then
          begin
            // After the first delay the button repeats faster.
            SetTimer(FWnd, RepeatTimerId, WinUIPickerPopupRepeatInterval, nil);
            if (FDownPart = tppUp) and (FHotPart = tppUp) and (FHotColumn = FDownColumn) then
              Step(FDownColumn, -1)
            else if (FDownPart = tppDown) and (FHotPart = tppDown) and (FHotColumn = FDownColumn) then
              Step(FDownColumn, 1);
          end;
          Exit(0);
        end;
      end;

    WM_MOUSEMOVE:
      begin
        if not FTrackingLeave then
        begin
          Tme.cbSize := SizeOf(Tme);
          Tme.dwFlags := TME_LEAVE;
          Tme.hwndTrack := FWnd;
          Tme.dwHoverTime := HOVER_DEFAULT;
          FTrackingLeave := TrackMouseEvent(Tme);
        end;
        if InsideSurface(X, Y) then
          HitTest(ToView(X), ToView(Y), Col, Part, Item)
        else
        begin
          Col := -1;
          Part := tppNone;
          Item := -1;
        end;
        if (Col <> FHotColumn) or (Part <> FHotPart) or (Item <> FHotItem) then
        begin
          FHotColumn := Col;
          FHotPart := Part;
          FHotItem := Item;
          Redraw;
        end;
        Exit(0);
      end;

    WM_MOUSELEAVE:
      begin
        FTrackingLeave := False;
        FHotColumn := -1;
        FHotPart := tppNone;
        FHotItem := -1;
        Redraw;
        Exit(0);
      end;

    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_RBUTTONDOWN:
      begin
        // A click on the shadow counts as a click outside the flyout.
        if not InsideSurface(X, Y) then
        begin
          Close;
          Exit(0);
        end;
        if AMsg = WM_RBUTTONDOWN then
          Exit(0);
        SetCapture(FWnd);
        HitTest(ToView(X), ToView(Y), Col, Part, Item);
        FHotColumn := Col;
        FHotPart := Part;
        FHotItem := Item;
        FDownColumn := Col;
        FDownPart := Part;
        FDownItem := Item;
        FFocusVisible := False;
        if Col >= 0 then
          FFocusColumn := Col;
        if Part in [tppUp, tppDown] then
        begin
          if Part = tppUp then
            Step(Col, -1)
          else
            Step(Col, 1);
          FRepeatTimer := SetTimer(FWnd, RepeatTimerId, WinUIPickerPopupRepeatDelay, nil) <> 0;
        end;
        Redraw;
        Exit(0);
      end;

    WM_LBUTTONUP:
      begin
        if GetCapture = FWnd then
          ReleaseCapture;
        if FRepeatTimer and (FWnd <> 0) then
          KillTimer(FWnd, RepeatTimerId);
        FRepeatTimer := False;
        WasCol := FDownColumn;
        WasPart := FDownPart;
        WasItem := FDownItem;
        FDownColumn := -1;
        FDownPart := tppNone;
        FDownItem := -1;
        HitTest(ToView(X), ToView(Y), Col, Part, Item);
        if (Part = WasPart) and (Col = WasCol) and (Item = WasItem) then
          case Part of
            tppItem:
              ScrollTo(Col, Item);
            tppAccept:
              begin
                Accept;
                Exit(0);
              end;
            tppDismiss:
              begin
                Close;
                Exit(0);
              end;
          end;
        if FWnd <> 0 then
          Redraw;
        Exit(0);
      end;

    WM_RBUTTONUP:
      Exit(0);
  end;
  Result := inherited WndProc(AMsg, AWParam, ALParam);
end;

{ TCWSFMXTimePickerPopupWin }

procedure TCWSFMXTimePickerPopupWin.Popup(const AOwnerWnd: HWND; const AHour, AMinute: Integer;
  const A24Hour: Boolean; const AMinuteIncrement: Integer; const AAM, APM: string;
  const AStyle: TCWSFMXPickerPopupStyle; const ABoxRect: TRect; const AKeyboard: Boolean);
var
  I, N: Integer;
  Hours, Minutes: TArray<string>;
begin
  Close;
  FIs24Hour := A24Hour;
  FMinuteIncrement := EnsureRange(AMinuteIncrement, 1, 59);
  if A24Hour then
  begin
    SetLength(FColumns, 2);
    SetLength(Hours, 24);
    for I := 0 to 23 do
      Hours[I] := Format('%.2d', [I]);
    InitColumn(0, Hours, True, EnsureRange(AHour, 0, 23));
  end
  else
  begin
    SetLength(FColumns, 3);
    // 12, 1, 2 .. 11: the index is the hour mod 12.
    SetLength(Hours, 12);
    Hours[0] := '12';
    for I := 1 to 11 do
      Hours[I] := IntToStr(I);
    InitColumn(0, Hours, True, EnsureRange(AHour, 0, 23) mod 12);
  end;
  N := (60 + FMinuteIncrement - 1) div FMinuteIncrement;
  SetLength(Minutes, N);
  for I := 0 to N - 1 do
    Minutes[I] := Format('%.2d', [I * FMinuteIncrement]);
  InitColumn(1, Minutes, True, Min(N - 1, EnsureRange(AMinute, 0, 59) div FMinuteIncrement));
  if A24Hour then
    OpenAt(AOwnerWnd, AStyle, ABoxRect, AKeyboard, WinUITimePickerMinWidth,
      WinUITimePickerPopupBandInset, [1, 1])
  else
  begin
    InitColumn(2, [AAM, APM], False, Ord(EnsureRange(AHour, 0, 23) >= 12));
    OpenAt(AOwnerWnd, AStyle, ABoxRect, AKeyboard, WinUITimePickerMinWidth,
      WinUITimePickerPopupBandInset, [1, 1, 1]);
  end;
end;

procedure TCWSFMXTimePickerPopupWin.GetTime(out AHour, AMinute: Integer);
begin
  AHour := 0;
  AMinute := 0;
  if Length(FColumns) < 2 then
    Exit;
  AHour := FColumns[0].Selected;
  if not FIs24Hour and (Length(FColumns) > 2) then
    AHour := AHour + 12 * FColumns[2].Selected;
  AMinute := Min(59, FColumns[1].Selected * FMinuteIncrement);
end;

procedure TCWSFMXTimePickerPopupWin.Accept;
var
  H, M: Integer;
  Handler: TCWSFMXTimePickedEvent;
begin
  GetTime(H, M);
  Handler := FOnTimePicked;
  Close;
  if Assigned(Handler) then
    Handler(H, M);
end;

{ TCWSFMXDatePickerPopupWin }

function TCWSFMXDatePickerPopupWin.ColumnOf(const APart: TCWSFMXDatePart): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FOrder) do
    if FOrder[I] = APart then
      Exit(I);
  Result := -1;
end;

function TCWSFMXDatePickerPopupWin.PartValue(const APart: TCWSFMXDatePart;
  out AValue: Integer): Boolean;
var
  Col: Integer;
  Y, M, D: Word;
begin
  DecodeDate(FDate, Y, M, D);
  Col := ColumnOf(APart);
  Result := Col >= 0;
  case APart of
    dpkDay:
      if Result then AValue := FColumns[Col].Selected + 1 else AValue := D;
    dpkMonth:
      if Result then AValue := FColumns[Col].Selected + 1 else AValue := M;
  else
    if Result then AValue := FMinYear + FColumns[Col].Selected else AValue := Y;
  end;
end;

function TCWSFMXDatePickerPopupWin.DayLabels(const AYear, AMonth: Integer): TArray<string>;
var
  I, N: Integer;
begin
  N := DaysInAMonth(AYear, AMonth);
  SetLength(Result, N);
  for I := 0 to N - 1 do
    Result[I] := Format(FDayFormat, [I + 1]);
end;

procedure TCWSFMXDatePickerPopupWin.Popup(const AOwnerWnd: HWND; const ADate: TDate;
  const AMinYear, AMaxYear: Integer; const AOrder: TCWSFMXDatePartOrder;
  const AMonthNames: TArray<string>; const ADayFormat: string;
  const AStyle: TCWSFMXPickerPopupStyle; const ABoxRect: TRect; const AKeyboard: Boolean);
var
  I: Integer;
  Y, M, D: Word;
  Years: TArray<string>;
  Weights: TArray<Single>;
begin
  Close;
  FDate := Trunc(ADate);
  FOrder := Copy(AOrder);
  if Length(FOrder) = 0 then
    FOrder := [dpkMonth, dpkDay, dpkYear];
  FDayFormat := ADayFormat;
  if FDayFormat = '' then
    FDayFormat := '%d';
  DecodeDate(FDate, Y, M, D);
  FMinYear := Min(AMinYear, AMaxYear);
  SetLength(Years, Max(AMinYear, AMaxYear) - FMinYear + 1);
  for I := 0 to High(Years) do
    Years[I] := IntToStr(FMinYear + I);

  SetLength(FColumns, Length(FOrder));
  SetLength(Weights, Length(FOrder));
  for I := 0 to High(FOrder) do
    case FOrder[I] of
      dpkDay:
        begin
          // DayColumn 78*, loops.
          InitColumn(I, DayLabels(Y, M), True, D - 1);
          Weights[I] := 78;
        end;
      dpkMonth:
        begin
          // MonthColumn 132*, loops, left aligned.
          InitColumn(I, AMonthNames, True, M - 1, True);
          Weights[I] := 132;
        end;
    else
      // YearColumn 78*, does not loop.
      InitColumn(I, Years, False, Y - FMinYear);
      Weights[I] := 78;
    end;
  OpenAt(AOwnerWnd, AStyle, ABoxRect, AKeyboard, WinUIDatePickerMinWidth,
    WinUIDatePickerPopupBandInset, Weights);
end;

procedure TCWSFMXDatePickerPopupWin.ColumnChanged(const ACol: Integer);
var
  DayCol, Y, M: Integer;
begin
  // A new month or year: the day column gets the days of that month.
  if (ACol < 0) or (ACol > High(FOrder)) or (FOrder[ACol] = dpkDay) then
    Exit;
  DayCol := ColumnOf(dpkDay);
  if DayCol < 0 then
    Exit;
  PartValue(dpkYear, Y);
  PartValue(dpkMonth, M);
  SetColumnLabels(DayCol, DayLabels(Y, M));
end;

function TCWSFMXDatePickerPopupWin.GetDate: TDate;
var
  Y, M, D: Integer;
begin
  PartValue(dpkYear, Y);
  PartValue(dpkMonth, M);
  PartValue(dpkDay, D);
  Y := EnsureRange(Y, 1, 9999);
  M := EnsureRange(M, 1, 12);
  Result := EncodeDate(Y, M, EnsureRange(D, 1, DaysInAMonth(Y, M)));
end;

procedure TCWSFMXDatePickerPopupWin.Accept;
var
  D: TDate;
  Handler: TProc<TDate>;
begin
  D := GetDate;
  Handler := FOnDatePicked;
  Close;
  if Assigned(Handler) then
    Handler(D);
end;

{$ENDIF}

end.
