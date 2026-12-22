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

unit CWSFMX.WinUI.DatePicker;

{ TCWSFMXDatePicker - WinUI 3 DatePicker for FMX (no styles, no Skia).

  Not the CalendarDatePicker (CWSFMX.WinUI.CalendarDatePicker): this is the
  WinUI DatePicker with the day, month and year columns. The closed picker is
  a button (DatePickerFlyoutButtonStyle) split into the columns of the locale
  (month, day, year for en-US; day, month, year for pl-PL) by 1 px dividers.
  A click, Space, Enter, F4 or Alt+Down opens the flyout of
  CWSFMX.WinUI.PickerPopup.Win over the box; its check button sets the date.
  The flyout needs Windows; elsewhere the picker only shows its date.

  PIXELS (measured at 100 % scaling on the WinUI Gallery DatePicker page, dark
  theme)

  - The box is 296 x 30 px (DatePickerThemeMinWidth). Columns month 134,
    day 79, year 79 px (weights 132 : 78 : 78), dividers
    ControlStrokeColorDefault (0x3C on the 0x2D fill).
  - The month text is left aligned (DatePickerHostMonthPadding 9,3,0,6), day
    and year centered; without a date the placeholders "month", "day" and
    "year" are TextFillColorSecondary (peak 0xCF).
  - Header 4 px above the box (DatePickerTopHeaderMargin).
  - Fill, border and their states are the ones of a Button. }

interface

uses
  System.Types, System.Classes, System.UITypes, System.SysUtils, FMX.Types, FMX.Controls,
  FMX.Graphics, CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.TextBox,
  CWSFMX.WinUI.PickerPopup.Win;

const
  WinUIDatePickerBoxWidth = 296;      // DatePickerThemeMinWidth
  WinUIDatePickerBoxHeight = 30;      // measured
  WinUIDatePickerHeaderGap = 4;       // DatePickerTopHeaderMargin 0,0,0,4

type
  /// <summary>How the month column shows a month.</summary>
  TCWSFMXMonthFormat = (mfFull, mfAbbreviated, mfNumber);

  TCWSFMXDatePickerBoxState = (dpbsNormal, dpbsPointerOver, dpbsPressed, dpbsDisabled);

  TCWSFMXDatePicker = class(TCWSFMXCustomTextBox)
  private
    FDate: TDate;
    FHasDate: Boolean;
    FMinYear: Integer;
    FMaxYear: Integer;
    FDayVisible: Boolean;
    FMonthVisible: Boolean;
    FYearVisible: Boolean;
    FMonthFormat: TCWSFMXMonthFormat;
    FPressed: Boolean;
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FFrameBitmap: TBitmap;
    FOnDateChanged: TNotifyEvent;
    {$IFDEF MSWINDOWS}
    FPopup: TCWSFMXDatePickerPopupWin;
    procedure PopupPicked(ADate: TDate);
    procedure PopupClosed(Sender: TObject);
    function BoxScreenRect: TRect;
    {$ENDIF}
    procedure SetDate(const Value: TDate);
    procedure SetHasDate(const Value: Boolean);
    procedure SetMinYear(const Value: Integer);
    procedure SetMaxYear(const Value: Integer);
    procedure SetDayVisible(const Value: Boolean);
    procedure SetMonthVisible(const Value: Boolean);
    procedure SetYearVisible(const Value: Boolean);
    procedure SetMonthFormat(const Value: TCWSFMXMonthFormat);
    function IsDateStored: Boolean;
    function BoxState: TCWSFMXDatePickerBoxState;
    function MonthText(const AMonth: Integer): string;
    function MonthNames: TArray<string>;
    function EffectiveMinYear: Integer;
    function EffectiveMaxYear: Integer;
    procedure PaintBoxFrame(const AState: TCWSFMXDatePickerBoxState);
    procedure PaintBoxText(const AState: TCWSFMXDatePickerBoxState);
    procedure PaintFocusVisual;
  protected
    function HeaderGap: Single; override;
    function DoGetUpdateRect: TRectF; override;
    procedure Paint; override;
    procedure FocusOnClick; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseLeave; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    procedure DoDateChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Opens the flyout. AKeyboard shows the focus rect in it.</summary>
    procedure DropDown(const AKeyboard: Boolean = False);
    procedure CloseUp;
    function IsDroppedDown: Boolean;
    /// <summary>No date: the placeholders show (SelectedDate = null).</summary>
    procedure ClearDate;
    /// <summary>The visible columns, left to right, in the order of the
    /// short date format of Windows.</summary>
    function ColumnOrder: TCWSFMXDatePartOrder;
  published
    /// <summary>The chosen date; setting it sets HasDate.</summary>
    property Date: TDate read FDate write SetDate stored IsDateStored;
    /// <summary>False shows the placeholders (no date chosen yet).</summary>
    property HasDate: Boolean read FHasDate write SetHasDate default False;
    /// <summary>First year of the year column; 0 = 100 years before this year.</summary>
    property MinYear: Integer read FMinYear write SetMinYear default 0;
    /// <summary>Last year of the year column; 0 = 100 years after this year.</summary>
    property MaxYear: Integer read FMaxYear write SetMaxYear default 0;
    property DayVisible: Boolean read FDayVisible write SetDayVisible default True;
    property MonthVisible: Boolean read FMonthVisible write SetMonthVisible default True;
    property YearVisible: Boolean read FYearVisible write SetYearVisible default True;
    /// <summary>Full name (the WinUI default), abbreviated name or number.</summary>
    property MonthFormat: TCWSFMXMonthFormat read FMonthFormat write SetMonthFormat default mfFull;
    property OnDateChanged: TNotifyEvent read FOnDateChanged write FOnDateChanged;
  end;

implementation

uses
  System.Math, System.DateUtils,
  {$IFDEF MSWINDOWS}Winapi.Windows, FMX.Platform.Win,{$ENDIF}
  FMX.Forms, CWSFMX.WinUI.ComboBox;

{ TCWSFMXDatePicker }

constructor TCWSFMXDatePicker.Create(AOwner: TComponent);
begin
  inherited;
  if Edit <> nil then
  begin
    Edit.Visible := False;
    Edit.CanFocus := False;
    Edit.TabStop := False;
  end;
  FDayVisible := True;
  FMonthVisible := True;
  FYearVisible := True;
  CanFocus := True;
  TabStop := True;
  SetBounds(Position.X, Position.Y, WinUIDatePickerBoxWidth, WinUIDatePickerBoxHeight);
end;

destructor TCWSFMXDatePicker.Destroy;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
  begin
    FPopup.OnClosed := nil;
    FPopup.OnDatePicked := nil;
    FPopup.Close;
    FPopup.Free;
  end;
  {$ENDIF}
  FFrameBitmap.Free;
  inherited;
end;

function TCWSFMXDatePicker.IsDateStored: Boolean;
begin
  Result := FHasDate;
end;

procedure TCWSFMXDatePicker.SetDate(const Value: TDate);
var
  D: TDate;
begin
  D := Trunc(Value);
  if FHasDate and (D = FDate) then
    Exit;
  FDate := D;
  FHasDate := True;
  Repaint;
  if not (csLoading in ComponentState) then
    DoDateChanged;
end;

procedure TCWSFMXDatePicker.SetHasDate(const Value: Boolean);
begin
  if FHasDate = Value then
    Exit;
  FHasDate := Value;
  Repaint;
  if not (csLoading in ComponentState) then
    DoDateChanged;
end;

procedure TCWSFMXDatePicker.ClearDate;
begin
  HasDate := False;
end;

procedure TCWSFMXDatePicker.DoDateChanged;
begin
  DoChange;
  if Assigned(FOnDateChanged) then
    FOnDateChanged(Self);
end;

procedure TCWSFMXDatePicker.SetMinYear(const Value: Integer);
begin
  FMinYear := EnsureRange(Value, 0, 9999);
end;

procedure TCWSFMXDatePicker.SetMaxYear(const Value: Integer);
begin
  FMaxYear := EnsureRange(Value, 0, 9999);
end;

procedure TCWSFMXDatePicker.SetDayVisible(const Value: Boolean);
begin
  if FDayVisible = Value then
    Exit;
  FDayVisible := Value;
  Repaint;
end;

procedure TCWSFMXDatePicker.SetMonthVisible(const Value: Boolean);
begin
  if FMonthVisible = Value then
    Exit;
  FMonthVisible := Value;
  Repaint;
end;

procedure TCWSFMXDatePicker.SetYearVisible(const Value: Boolean);
begin
  if FYearVisible = Value then
    Exit;
  FYearVisible := Value;
  Repaint;
end;

procedure TCWSFMXDatePicker.SetMonthFormat(const Value: TCWSFMXMonthFormat);
begin
  if FMonthFormat = Value then
    Exit;
  FMonthFormat := Value;
  Repaint;
end;

function TCWSFMXDatePicker.EffectiveMinYear: Integer;
begin
  if FMinYear > 0 then
    Result := FMinYear
  else
    Result := YearOf(System.SysUtils.Date) - 100;
  Result := Max(1, Result);
end;

function TCWSFMXDatePicker.EffectiveMaxYear: Integer;
begin
  if FMaxYear > 0 then
    Result := FMaxYear
  else
    Result := YearOf(System.SysUtils.Date) + 100;
  Result := Min(9999, Max(Result, EffectiveMinYear));
end;

function TCWSFMXDatePicker.MonthText(const AMonth: Integer): string;
begin
  case FMonthFormat of
    mfAbbreviated: Result := FormatSettings.ShortMonthNames[AMonth];
    mfNumber: Result := IntToStr(AMonth);
  else
    Result := FormatSettings.LongMonthNames[AMonth];
  end;
end;

function TCWSFMXDatePicker.MonthNames: TArray<string>;
var
  I: Integer;
begin
  SetLength(Result, 12);
  for I := 1 to 12 do
    Result[I - 1] := MonthText(I);
end;

function TCWSFMXDatePicker.ColumnOrder: TCWSFMXDatePartOrder;
var
  F: string;
  P: array[TCWSFMXDatePart] of Integer;
  Part: TCWSFMXDatePart;
  I, J: Integer;
  Tmp: TCWSFMXDatePart;
begin
  // The order of d, M and y in the short date format of Windows.
  F := LowerCase(FormatSettings.ShortDateFormat);
  P[dpkDay] := Pos('d', F);
  P[dpkMonth] := Pos('m', F);
  P[dpkYear] := Pos('y', F);
  Result := [];
  for Part := Low(TCWSFMXDatePart) to High(TCWSFMXDatePart) do
    if ((Part = dpkDay) and FDayVisible) or ((Part = dpkMonth) and FMonthVisible) or
      ((Part = dpkYear) and FYearVisible) then
    begin
      if P[Part] = 0 then
        P[Part] := MaxInt - 3 + Ord(Part);
      Result := Result + [Part];
    end;
  for I := 1 to High(Result) do
    for J := I downto 1 do
      if P[Result[J]] < P[Result[J - 1]] then
      begin
        Tmp := Result[J];
        Result[J] := Result[J - 1];
        Result[J - 1] := Tmp;
      end;
end;

function TCWSFMXDatePicker.HeaderGap: Single;
begin
  Result := WinUIDatePickerHeaderGap;
end;

procedure TCWSFMXDatePicker.PaintBoxText(const AState: TCWSFMXDatePickerBoxState);
var
  Pal: TCWSFMXPalette;
  R, T: TRectF;
  Color: TAlphaColor;
  Order: TCWSFMXDatePartOrder;
  Weights, Lefts, Rights: TArray<Single>;
  Text: string;
  I: Integer;
begin
  Pal := Palette;
  R := FrameRect;
  Order := ColumnOrder;
  if Length(Order) = 0 then
    Exit;
  if FHasDate then
    case AState of
      dpbsPressed: Color := Pal.TextFillSecondary;
      dpbsDisabled: Color := Pal.TextFillDisabled;
    else
      if TAlphaColorRec(TextColor).A > 0 then
        Color := TextColor
      else
        Color := Pal.TextFillPrimary;
    end
  else if AState = dpbsDisabled then
    Color := Pal.TextFillDisabled
  else
    // DatePickerButtonForegroundDefault: the placeholders.
    Color := Pal.TextFillSecondary;

  SetLength(Weights, Length(Order));
  for I := 0 to High(Order) do
    if Order[I] = dpkMonth then
      Weights[I] := 132
    else
      Weights[I] := 78;
  PickerColumnEdges(R.Width, Weights, Lefts, Rights);
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := Pal.ControlStrokeDefault;
  for I := 0 to High(Order) do
  begin
    case Order[I] of
      dpkDay:
        if FHasDate then Text := IntToStr(DayOf(FDate)) else Text := 'day';
      dpkMonth:
        if FHasDate then Text := MonthText(MonthOf(FDate)) else Text := 'month';
    else
      if FHasDate then Text := IntToStr(YearOf(FDate)) else Text := 'year';
    end;
    // DatePickerHostPadding 0,3,0,6 inside the border; the month
    // DatePickerHostMonthPadding 9,3,0,6, left aligned (its ink measured
    // 1 px further right than the padding gives: 12 px from the frame).
    T := TRectF.Create(R.Left + Lefts[I], R.Top + 1 + 3, R.Left + Rights[I], R.Bottom - 1 - 6);
    if Order[I] = dpkMonth then
    begin
      T.Left := T.Left + WinUIPickerLeadingPadding + 1;
      DrawWinUIText(Canvas, T, Text, WinUITextFontFamily, WinUIComboBoxFontSize,
        TFontWeight.Regular, Color, AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
    end
    else
      DrawWinUIText(Canvas, T, Text, WinUITextFontFamily, WinUIComboBoxFontSize,
        TFontWeight.Regular, Color, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
    if I < High(Order) then
      Canvas.FillRect(TRectF.Create(R.Left + Rights[I], R.Top + 1, R.Left + Rights[I] + 1,
        R.Bottom - 1), 0, 0, AllCorners, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXDatePicker.Paint;
var
  St: TCWSFMXDatePickerBoxState;
  HeaderColor: TAlphaColor;
begin
  St := BoxState;
  if Header <> '' then
  begin
    if St = dpbsDisabled then
      HeaderColor := Palette.TextFillDisabled
    else
      HeaderColor := Palette.TextFillPrimary;
    DrawWinUIText(Canvas, TRectF.Create(0, 0, Width, WinUITextBoxTextHeight), Header,
      WinUITextFontFamily, WinUIComboBoxFontSize, TFontWeight.Regular, HeaderColor,
      AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
  end;
  PaintBoxFrame(St);
  PaintBoxText(St);
  if IsFocused and FFocusVisual then
    PaintFocusVisual;
end;

function TCWSFMXDatePicker.BoxState: TCWSFMXDatePickerBoxState;
begin
  if not Enabled then
    Result := dpbsDisabled
  else if FPressed or IsDroppedDown then
    Result := dpbsPressed
  else if Hover then
    Result := dpbsPointerOver
  else
    Result := dpbsNormal;
end;

procedure TCWSFMXDatePicker.PaintBoxFrame(const AState: TCWSFMXDatePickerBoxState);
var
  Pal: TCWSFMXPalette;
  R, Inner: TRectF;
  Fill, RingDefault, RingSecondary: TAlphaColor;
  RingMode: TCWSFMXRingMode;
begin
  Pal := Palette;
  case AState of
    dpbsPointerOver: Fill := Pal.ControlFillSecondary;
    dpbsPressed: Fill := Pal.ControlFillTertiary;
    dpbsDisabled: Fill := Pal.ControlFillDisabled;
  else
    if TAlphaColorRec(FillColor).A > 0 then
      Fill := FillColor
    else
      Fill := Pal.ControlFillDefault;
  end;
  RingDefault := Pal.ControlStrokeDefault;
  RingSecondary := TAlphaColors.Null;
  if AState in [dpbsNormal, dpbsPointerOver] then
  begin
    RingSecondary := Pal.ControlStrokeSecondary;
    if Pal.IsDark then
      RingMode := crmTop
    else
      RingMode := crmBottom;
  end
  else
    RingMode := crmFlat;

  R := FrameRect;
  if IsPixelAligned(Canvas, Size.Size) and SameValue(R.Top, Round(R.Top), 0.001) then
  begin
    DrawPixelElevationChrome(Canvas, FFrameBitmap, R.TopLeft, Round(R.Width), Round(R.Height),
      Fill, RingDefault, RingSecondary, RingMode, False, AbsoluteOpacity);
    Exit;
  end;
  Inner := R;
  Inner.Inflate(-WinUIComboBoxBorderWidth, -WinUIComboBoxBorderWidth);
  DrawRoundRectBorder(Canvas, Inner, TCWSFMXCornerRadii.Uniform(WinUIComboBoxCornerRadius -
    WinUIComboBoxBorderWidth), TRectF.Empty, Fill, TAlphaColors.Null, AbsoluteOpacity);
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIComboBoxCornerRadius),
    TRectF.Create(WinUIComboBoxBorderWidth, WinUIComboBoxBorderWidth, WinUIComboBoxBorderWidth,
    WinUIComboBoxBorderWidth), TAlphaColors.Null, RingDefault, AbsoluteOpacity);
end;

function TCWSFMXDatePicker.DoGetUpdateRect: TRectF;
begin
  // The focus visual lies outside the bounds. FMX widens the rect only while
  // the control is focused, so on exit the ring would stay on the screen.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIComboBoxFocusMargin + 1, WinUIComboBoxFocusMargin + 1);
end;

procedure TCWSFMXDatePicker.PaintFocusVisual;
var
  Pal: TCWSFMXPalette;
  FocusR: TRectF;
begin
  Pal := Palette;
  FocusR := FrameRect;
  FocusR.Inflate(WinUIComboBoxFocusMargin, WinUIComboBoxFocusMargin);
  DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIComboBoxCornerRadius +
    WinUIComboBoxFocusMargin), TRectF.Create(WinUIFocusStrokeOuterThickness,
    WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness),
    TAlphaColors.Null, Pal.FocusStrokeOuter, AbsoluteOpacity);
  FocusR.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
  DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIComboBoxCornerRadius +
    WinUIComboBoxFocusMargin - WinUIFocusStrokeOuterThickness),
    TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
    WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness),
    TAlphaColors.Null, Pal.FocusStrokeInner, AbsoluteOpacity);
end;

procedure TCWSFMXDatePicker.FocusOnClick;
begin
  if CanFocus then
    inherited SetFocus;
end;

procedure TCWSFMXDatePicker.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FFocusVisual := False;
  if (Button = TMouseButton.mbLeft) and Enabled then
    FPressed := True;
  inherited;
  Repaint;
end;

procedure TCWSFMXDatePicker.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasPressed: Boolean;
begin
  WasPressed := FPressed;
  FPressed := False;
  inherited;
  if WasPressed and (Button = TMouseButton.mbLeft) and Enabled and
    LocalRect.Contains(TPointF.Create(X, Y)) then
  begin
    {$IFDEF MSWINDOWS}
    if (FPopup <> nil) and FPopup.JustClosed then
    begin
      Repaint;
      Exit;
    end;
    {$ENDIF}
    DropDown;
  end;
  Repaint;
end;

procedure TCWSFMXDatePicker.DoMouseLeave;
begin
  FPressed := False;
  inherited;
end;

procedure TCWSFMXDatePicker.DoEnter;
begin
  inherited;
  // Tab shows the focus visual, code only after a key, a click never (the
  // click clears it in MouseDown); the activation coming back: DoActivate.
  if not FDeactivated then
    FFocusVisual := LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXDatePicker.DoDeactivate;
begin
  // FMX calls DoExit here and DoEnter from DoActivate: not a new focus, so
  // the visual comes back as it was.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXDatePicker.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXDatePicker.DoExit;
begin
  FFocusVisual := False;
  CloseUp;
  inherited;
  Repaint;
end;

procedure TCWSFMXDatePicker.EnabledChanged;
begin
  if not Enabled then
  begin
    FPressed := False;
    CloseUp;
  end;
  inherited;
end;

procedure TCWSFMXDatePicker.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if not Enabled then
  begin
    inherited;
    Exit;
  end;
  {$IFDEF MSWINDOWS}
  if IsDroppedDown and FPopup.SendKey(Key) then
  begin
    Key := 0;
    KeyChar := #0;
    Repaint;
    Exit;
  end;
  {$ENDIF}
  FFocusVisual := True;
  case Key of
    vkF4, vkSpace, vkReturn:
      begin
        DropDown(True);
        Key := 0;
        KeyChar := #0;
        Exit;
      end;
    vkDown, vkUp:
      if ssAlt in Shift then
      begin
        DropDown(True);
        Key := 0;
        Exit;
      end;
  end;
  if KeyChar = ' ' then
  begin
    DropDown(True);
    KeyChar := #0;
    Exit;
  end;
  inherited;
  Repaint;
end;

function TCWSFMXDatePicker.IsDroppedDown: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXDatePicker.CloseUp;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
    FPopup.Close;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
function TCWSFMXDatePicker.BoxScreenRect: TRect;
var
  Form: TCommonCustomForm;
  Wnd: HWND;
  R: TRectF;
  TopLeft, BottomRight: TPointF;
  Scale: Single;
  P1, P2: TPoint;
begin
  Result := TRect.Empty;
  if not (Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(Root);
  if Form.Handle = nil then
    Exit;
  Wnd := FormToHWND(Form);
  R := FrameRect;
  TopLeft := LocalToAbsolute(R.TopLeft);
  BottomRight := LocalToAbsolute(R.BottomRight);
  Scale := Form.Handle.Scale;
  P1 := TPoint.Create(Round(TopLeft.X * Scale), Round(TopLeft.Y * Scale));
  P2 := TPoint.Create(Round(BottomRight.X * Scale), Round(BottomRight.Y * Scale));
  Winapi.Windows.ClientToScreen(Wnd, P1);
  Winapi.Windows.ClientToScreen(Wnd, P2);
  Result := TRect.Create(P1, P2);
end;

procedure TCWSFMXDatePicker.PopupPicked(ADate: TDate);
begin
  Date := ADate;
end;

procedure TCWSFMXDatePicker.PopupClosed(Sender: TObject);
begin
  Repaint;
end;
{$ENDIF}


procedure TCWSFMXDatePicker.DropDown(const AKeyboard: Boolean);
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Box: TRect;
  D: TDate;
  Order: TCWSFMXDatePartOrder;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if not Enabled or not (Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(Root);
  if Form.Handle = nil then
    Exit;
  Order := ColumnOrder;
  if Length(Order) = 0 then
    Exit;
  Box := BoxScreenRect;
  if Box.IsEmpty then
    Exit;
  // Without a date the flyout starts at today, like WinUI.
  if FHasDate then
    D := FDate
  else
    D := System.SysUtils.Date;
  D := EnsureRange(D, EncodeDate(EffectiveMinYear, 1, 1), EncodeDate(EffectiveMaxYear, 12, 31));
  if FPopup = nil then
    FPopup := TCWSFMXDatePickerPopupWin.Create;
  FPopup.OnDatePicked := PopupPicked;
  FPopup.OnClosed := PopupClosed;
  FPopup.Popup(FormToHWND(Form), D, EffectiveMinYear, EffectiveMaxYear, Order, MonthNames, '%d',
    TCWSFMXPickerPopupStyle.FromPalette(Palette), Box, AKeyboard);
  Repaint;
  {$ENDIF}
end;

end.
