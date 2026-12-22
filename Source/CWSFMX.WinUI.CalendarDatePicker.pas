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

unit CWSFMX.WinUI.CalendarDatePicker;

{ TCWSFMXCalendarDatePicker - WinUI 3 CalendarDatePicker for FMX (no styles,
  no Skia).

  The closed picker is painted like the closed ComboBox (a Button frame, 32 px
  high): the date or the placeholder text on the left and the calendar glyph
  on the right. A click, Space, Enter, F4 or Alt+Down opens the flyout of
  CWSFMX.WinUI.CalendarPopup.Win, the calendar of TCWSFMXCalendarView; picking
  a day closes it and sets the date. The flyout needs Windows; elsewhere the
  picker only shows its date. }

interface

uses
  System.Types, System.Classes, System.UITypes, System.SysUtils, FMX.Types, FMX.Controls,
  FMX.Graphics, CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.TextBox,
  CWSFMX.WinUI.CalendarCore
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.CalendarPopup.Win{$ENDIF};

const
  WinUIDatePickerDefaultWidth = 111;
  WinUIDatePickerPaddingLeft = 12;
  WinUIDatePickerGlyphLeft = 22;   // glyph box from the right edge
  WinUIDatePickerGlyphSize = 12;

type
  TCWSFMXDatePickerState = (cdpsNormal, cdpsPointerOver, cdpsPressed, cdpsDisabled);

  TCWSFMXCalendarDatePicker = class(TCWSFMXCustomTextBox)
  private
    FDate: TDate;
    FMinDate: TDate;
    FMaxDate: TDate;
    FDateFormat: string;
    FLocale: string;
    FFirstDayOfWeek: TCWSFMXFirstDayOfWeek;
    FPressed: Boolean;
    FFocusVisual: Boolean;
    // Focus visual kept while the form is inactive (DoDeactivate/DoActivate).
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FFrameBitmap: TBitmap;
    FOnDateChanged: TNotifyEvent;
    {$IFDEF MSWINDOWS}
    FPopup: TCWSFMXCalendarPopupWin;
    procedure PopupPicked(ADate: TDate);
    procedure PopupClosed(Sender: TObject);
    function BoxScreenRect: TRect;
    {$ENDIF}
    procedure SetDate(const Value: TDate);
    procedure SetMinDate(const Value: TDate);
    procedure SetMaxDate(const Value: TDate);
    procedure SetDateFormat(const Value: string);
    procedure SetLocale(const Value: string);
    procedure SetFirstDayOfWeek(const Value: TCWSFMXFirstDayOfWeek);
    function IsDateStored: Boolean;
    function IsMinDateStored: Boolean;
    function IsMaxDateStored: Boolean;
    function BoxState: TCWSFMXDatePickerState;
    function GlyphRect: TRectF;
    function DateText: string;
    procedure PaintBoxFrame(const AState: TCWSFMXDatePickerState);
    procedure PaintBoxText(const AState: TCWSFMXDatePickerState);
    procedure PaintFocusVisual;
  protected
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
    /// <summary>Opens the calendar flyout.</summary>
    procedure DropDown;
    procedure CloseUp;
    function IsDroppedDown: Boolean;
  published
    /// <summary>The chosen date; 0 = none (the placeholder is shown).</summary>
    property Date: TDate read FDate write SetDate stored IsDateStored;
    /// <summary>Format of the date text (FormatDateTime); empty takes the short date of Windows.</summary>
    property DateFormat: string read FDateFormat write SetDateFormat;
    property FirstDayOfWeek: TCWSFMXFirstDayOfWeek read FFirstDayOfWeek write SetFirstDayOfWeek
      default fdwSystem;
    /// <summary>Locale name of the day and month names, for example en-US; empty takes the locale of the user.</summary>
    property Locale: string read FLocale write SetLocale;
    /// <summary>Earliest selectable date; 0 = 100 years back from today.</summary>
    property MinDate: TDate read FMinDate write SetMinDate stored IsMinDateStored;
    /// <summary>Latest selectable date; 0 = 100 years ahead of today.</summary>
    property MaxDate: TDate read FMaxDate write SetMaxDate stored IsMaxDateStored;
    property OnDateChanged: TNotifyEvent read FOnDateChanged write FOnDateChanged;
  end;

implementation

uses
  System.Math, System.DateUtils,
  {$IFDEF MSWINDOWS}Winapi.Windows, FMX.Platform.Win,{$ENDIF}
  FMX.Forms, CWSFMX.WinUI.ComboBox;

{ TCWSFMXCalendarDatePicker }

constructor TCWSFMXCalendarDatePicker.Create(AOwner: TComponent);
begin
  inherited;
  if Edit <> nil then
  begin
    Edit.Visible := False;
    Edit.CanFocus := False;
    Edit.TabStop := False;
  end;
  PlaceholderText := 'Pick a date';
  CanFocus := True;
  TabStop := True;
  SetBounds(Position.X, Position.Y, WinUIDatePickerDefaultWidth, WinUIComboBoxHeight);
end;

destructor TCWSFMXCalendarDatePicker.Destroy;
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

function TCWSFMXCalendarDatePicker.IsDateStored: Boolean;
begin
  Result := FDate <> 0;
end;

function TCWSFMXCalendarDatePicker.IsMinDateStored: Boolean;
begin
  Result := FMinDate <> 0;
end;

function TCWSFMXCalendarDatePicker.IsMaxDateStored: Boolean;
begin
  Result := FMaxDate <> 0;
end;

procedure TCWSFMXCalendarDatePicker.SetDate(const Value: TDate);
var
  D: TDate;
begin
  D := Trunc(Value);
  if D = FDate then
    Exit;
  FDate := D;
  Repaint;
  if not (csLoading in ComponentState) then
    DoDateChanged;
end;

procedure TCWSFMXCalendarDatePicker.DoDateChanged;
begin
  DoChange;
  if Assigned(FOnDateChanged) then
    FOnDateChanged(Self);
end;

procedure TCWSFMXCalendarDatePicker.SetMinDate(const Value: TDate);
begin
  FMinDate := Trunc(Value);
end;

procedure TCWSFMXCalendarDatePicker.SetMaxDate(const Value: TDate);
begin
  FMaxDate := Trunc(Value);
end;

procedure TCWSFMXCalendarDatePicker.SetDateFormat(const Value: string);
begin
  if FDateFormat = Value then
    Exit;
  FDateFormat := Value;
  Repaint;
end;

procedure TCWSFMXCalendarDatePicker.SetLocale(const Value: string);
begin
  FLocale := Value;
end;

procedure TCWSFMXCalendarDatePicker.SetFirstDayOfWeek(const Value: TCWSFMXFirstDayOfWeek);
begin
  FFirstDayOfWeek := Value;
end;

function TCWSFMXCalendarDatePicker.DateText: string;
begin
  if FDate = 0 then
    Exit('');
  if FDateFormat <> '' then
    Result := FormatDateTime(FDateFormat, FDate)
  else
    Result := DateToStr(FDate);
end;

function TCWSFMXCalendarDatePicker.BoxState: TCWSFMXDatePickerState;
begin
  if not Enabled then
    Result := cdpsDisabled
  else if FPressed or IsDroppedDown then
    Result := cdpsPressed
  else if Hover then
    Result := cdpsPointerOver
  else
    Result := cdpsNormal;
end;

function TCWSFMXCalendarDatePicker.GlyphRect: TRectF;
var
  R: TRectF;
begin
  R := FrameRect;
  Result := TRectF.Create(R.Right - WinUIDatePickerGlyphLeft, 0,
    R.Right - WinUIDatePickerGlyphLeft + WinUIDatePickerGlyphSize, 0);
  Result.Top := R.Top + (R.Height - WinUIDatePickerGlyphSize) / 2;
  Result.Bottom := Result.Top + WinUIDatePickerGlyphSize;
end;

procedure TCWSFMXCalendarDatePicker.PaintBoxFrame(const AState: TCWSFMXDatePickerState);
var
  Pal: TCWSFMXPalette;
  R, Inner: TRectF;
  Fill, RingDefault, RingSecondary: TAlphaColor;
  RingMode: TCWSFMXRingMode;
begin
  Pal := Palette;
  case AState of
    cdpsPointerOver: Fill := Pal.ControlFillSecondary;
    cdpsPressed: Fill := Pal.ControlFillTertiary;
    cdpsDisabled: Fill := Pal.ControlFillDisabled;
  else
    if TAlphaColorRec(FillColor).A > 0 then
      Fill := FillColor
    else
      Fill := Pal.ControlFillDefault;
  end;
  RingDefault := Pal.ControlStrokeDefault;
  RingSecondary := TAlphaColors.Null;
  if AState in [cdpsNormal, cdpsPointerOver] then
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

procedure TCWSFMXCalendarDatePicker.PaintBoxText(const AState: TCWSFMXDatePickerState);
var
  Pal: TCWSFMXPalette;
  R: TRectF;
  Color: TAlphaColor;
  Content: string;
begin
  Pal := Palette;
  R := FrameRect;
  R.Left := R.Left + WinUIDatePickerPaddingLeft;
  R.Right := GlyphRect.Left;
  { Measured on Gallery: a pressed box draws its text and glyph in TextFillSecondary
    (peak 0xCE), not the Tertiary of the ComboBox.
    The text sits 1 px over the middle of the box. }
  R.Bottom := R.Bottom - 2;
  Content := DateText;
  if Content <> '' then
  begin
    case AState of
      cdpsPressed: Color := Pal.TextFillSecondary;
      cdpsDisabled: Color := Pal.TextFillDisabled;
    else
      if TAlphaColorRec(TextColor).A > 0 then
        Color := TextColor
      else
        Color := Pal.TextFillPrimary;
    end;
  end
  else
  begin
    Content := PlaceholderText;
    case AState of
      cdpsDisabled: Color := Pal.TextFillDisabled;
      cdpsPressed: Color := Pal.TextFillSecondary;
    else
      Color := Pal.TextFillPrimary;
    end;
  end;
  if Content <> '' then
    DrawWinUIText(Canvas, R, Content, WinUITextFontFamily, WinUIComboBoxFontSize,
      TFontWeight.Regular, Color, AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
  if AState = cdpsDisabled then
    Color := Pal.TextFillDisabled
  else if AState = cdpsPressed then
    Color := Pal.TextFillSecondary
  else
    Color := Pal.TextFillSecondary;
  DrawWinUIText(Canvas, GlyphRect, #$E787, WinUISymbolFontFamily, WinUIDatePickerGlyphSize,
    TFontWeight.Regular, Color, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
end;

function TCWSFMXCalendarDatePicker.DoGetUpdateRect: TRectF;
begin
  // The focus visual lies outside the bounds. FMX widens the rect only while
  // the control is focused, so on exit the ring would stay on the screen.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIComboBoxFocusMargin + 1, WinUIComboBoxFocusMargin + 1);
end;

procedure TCWSFMXCalendarDatePicker.PaintFocusVisual;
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

procedure TCWSFMXCalendarDatePicker.Paint;
var
  St: TCWSFMXDatePickerState;
  HeaderColor: TAlphaColor;
begin
  St := BoxState;
  if Header <> '' then
  begin
    if St = cdpsDisabled then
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

procedure TCWSFMXCalendarDatePicker.FocusOnClick;
begin
  if CanFocus then
    inherited SetFocus;
end;

procedure TCWSFMXCalendarDatePicker.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FFocusVisual := False;
  if (Button = TMouseButton.mbLeft) and Enabled then
    FPressed := True;
  inherited;
  Repaint;
end;

procedure TCWSFMXCalendarDatePicker.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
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

procedure TCWSFMXCalendarDatePicker.DoMouseLeave;
begin
  FPressed := False;
  inherited;
end;

procedure TCWSFMXCalendarDatePicker.DoEnter;
begin
  inherited;
  // Tab shows the focus visual, code only after a key, a click never (the
  // click clears it in MouseDown); the activation coming back: DoActivate.
  if not FDeactivated then
    FFocusVisual := LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXCalendarDatePicker.DoDeactivate;
begin
  // FMX calls DoExit here (which drops the focus visual) and DoEnter from
  // DoActivate: not a new focus, so the visual comes back as it was.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXCalendarDatePicker.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXCalendarDatePicker.DoExit;
begin
  FFocusVisual := False;
  CloseUp;
  inherited;
  Repaint;
end;

procedure TCWSFMXCalendarDatePicker.EnabledChanged;
begin
  if not Enabled then
  begin
    FPressed := False;
    CloseUp;
  end;
  inherited;
end;

procedure TCWSFMXCalendarDatePicker.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if not Enabled then
  begin
    inherited;
    Exit;
  end;
  FFocusVisual := True;
  case Key of
    vkF4, vkSpace, vkReturn:
      begin
        DropDown;
        Key := 0;
        KeyChar := #0;
        Exit;
      end;
    vkDown, vkUp:
      if ssAlt in Shift then
      begin
        DropDown;
        Key := 0;
        Exit;
      end;
    vkDelete, vkBack:
      begin
        Date := 0;
        Key := 0;
        Exit;
      end;
  end;
  inherited;
end;

function TCWSFMXCalendarDatePicker.IsDroppedDown: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXCalendarDatePicker.CloseUp;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
    FPopup.Close;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
function TCWSFMXCalendarDatePicker.BoxScreenRect: TRect;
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

procedure TCWSFMXCalendarDatePicker.PopupPicked(ADate: TDate);
begin
  Date := ADate;
end;

procedure TCWSFMXCalendarDatePicker.PopupClosed(Sender: TObject);
begin
  Repaint;
end;
{$ENDIF}

procedure TCWSFMXCalendarDatePicker.DropDown;
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Box: TRect;
  First: Integer;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if not Enabled or not (Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(Root);
  if Form.Handle = nil then
    Exit;
  Box := BoxScreenRect;
  if Box.IsEmpty then
    Exit;
  if FFirstDayOfWeek = fdwSystem then
    First := TCWSFMXCalendarCore.SystemFirstDay(FLocale)
  else
    First := Ord(FFirstDayOfWeek);
  if FPopup = nil then
    FPopup := TCWSFMXCalendarPopupWin.Create;
  FPopup.OnDatePicked := PopupPicked;
  FPopup.OnClosed := PopupClosed;
  FPopup.Popup(FormToHWND(Form), FDate, FMinDate, FMaxDate, First, FLocale,
    TCWSFMXCalendarPopupStyle.FromPalette(Palette), Box);
  Repaint;
  {$ENDIF}
end;

end.
