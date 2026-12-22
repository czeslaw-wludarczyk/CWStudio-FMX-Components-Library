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

unit CWSFMX.WinUI.TimePicker;

{ TCWSFMXTimePicker - WinUI 3 TimePicker for FMX (no styles, no Skia).

  The closed picker is a button (TimePickerFlyoutButtonStyle) split into the
  hour, minute and (12-hour clock) AM / PM columns by 1 px dividers. A click,
  Space, Enter, F4 or Alt+Down opens the flyout of
  CWSFMX.WinUI.PickerPopup.Win over the box; its check button sets the
  time. The flyout needs Windows; elsewhere the picker only shows its time.

  PIXELS (measured at 100 % scaling on the WinUI Gallery TimePicker page, dark
  theme)

  - The box is 242 x 30 px (TimePickerThemeMinWidth; no minimum height: the
    19 px text line, the 0,3,0,6 padding and the border). Columns 79 / 80 /
    79 px, dividers ControlStrokeColorDefault (0x3C on the 0x2D fill).
  - Text 14 px centered in each column; without a time the placeholders
    "hour", "minute" and AM are TextFillColorSecondary (peak 0xCF).
  - Fill, border and their states are the ones of a Button:
    ControlFillColorDefault / Secondary / Tertiary / Disabled with the
    elevation border, the text TextFillColorSecondary while pressed. }

interface

uses
  System.Types, System.Classes, System.UITypes, System.SysUtils, FMX.Types, FMX.Controls,
  FMX.Graphics, CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.TextBox,
  CWSFMX.WinUI.PickerPopup.Win;

const
  WinUITimePickerDefaultWidth = 242;   // TimePickerThemeMinWidth
  WinUITimePickerHeight = 30;          // measured
  WinUITimePickerHeaderGap = 4;        // TimePickerTopHeaderMargin 0,0,0,4

type
  /// <summary>12-hour or 24-hour clock (ClockIdentifier of WinUI).</summary>
  TCWSFMXClockIdentifier = (ciAuto, ci12HourClock, ci24HourClock);

  TCWSFMXTimePickerState = (ctpsNormal, ctpsPointerOver, ctpsPressed, ctpsDisabled);

  TCWSFMXTimePicker = class(TCWSFMXCustomTextBox)
  private
    FTime: TTime;
    FHasTime: Boolean;
    FClockIdentifier: TCWSFMXClockIdentifier;
    FMinuteIncrement: Integer;
    FPressed: Boolean;
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FFrameBitmap: TBitmap;
    FOnTimeChanged: TNotifyEvent;
    {$IFDEF MSWINDOWS}
    FPopup: TCWSFMXTimePickerPopupWin;
    procedure PopupPicked(AHour, AMinute: Integer);
    procedure PopupClosed(Sender: TObject);
    function BoxScreenRect: TRect;
    {$ENDIF}
    procedure SetTime(const Value: TTime);
    procedure SetHasTime(const Value: Boolean);
    procedure SetClockIdentifier(const Value: TCWSFMXClockIdentifier);
    procedure SetMinuteIncrement(const Value: Integer);
    function IsTimeStored: Boolean;
    function BoxState: TCWSFMXTimePickerState;
    function AMText: string;
    function PMText: string;
    procedure PaintBoxFrame(const AState: TCWSFMXTimePickerState);
    procedure PaintBoxText(const AState: TCWSFMXTimePickerState);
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
    procedure DoTimeChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Opens the flyout. AKeyboard shows the focus rect in it.</summary>
    procedure DropDown(const AKeyboard: Boolean = False);
    procedure CloseUp;
    function IsDroppedDown: Boolean;
    /// <summary>No time: the placeholders show (SelectedTime = null).</summary>
    procedure ClearTime;
    /// <summary>True for the 24-hour clock (ClockIdentifier resolved).</summary>
    function Is24Hour: Boolean;
  published
    /// <summary>The chosen time; setting it sets HasTime.</summary>
    property Time: TTime read FTime write SetTime stored IsTimeStored;
    /// <summary>False shows the placeholders (no time chosen yet).</summary>
    property HasTime: Boolean read FHasTime write SetHasTime default False;
    /// <summary>ci12HourClock by default, as in WinUI; ciAuto takes the clock of the Windows time format.</summary>
    property ClockIdentifier: TCWSFMXClockIdentifier read FClockIdentifier
      write SetClockIdentifier default ci12HourClock;
    /// <summary>Step of the minute column (1..59).</summary>
    property MinuteIncrement: Integer read FMinuteIncrement write SetMinuteIncrement default 1;
    property OnTimeChanged: TNotifyEvent read FOnTimeChanged write FOnTimeChanged;
  end;

implementation

uses
  System.Math, System.DateUtils,
  {$IFDEF MSWINDOWS}Winapi.Windows, FMX.Platform.Win,{$ENDIF}
  FMX.Forms, CWSFMX.WinUI.ComboBox;

{ TCWSFMXTimePicker }

constructor TCWSFMXTimePicker.Create(AOwner: TComponent);
begin
  inherited;
  if Edit <> nil then
  begin
    Edit.Visible := False;
    Edit.CanFocus := False;
    Edit.TabStop := False;
  end;
  FMinuteIncrement := 1;
  FClockIdentifier := ci12HourClock;
  CanFocus := True;
  TabStop := True;
  SetBounds(Position.X, Position.Y, WinUITimePickerDefaultWidth, WinUITimePickerHeight);
end;

destructor TCWSFMXTimePicker.Destroy;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
  begin
    FPopup.OnClosed := nil;
    FPopup.OnTimePicked := nil;
    FPopup.Close;
    FPopup.Free;
  end;
  {$ENDIF}
  FFrameBitmap.Free;
  inherited;
end;

function TCWSFMXTimePicker.IsTimeStored: Boolean;
begin
  Result := FHasTime;
end;

procedure TCWSFMXTimePicker.SetTime(const Value: TTime);
var
  T: TTime;
begin
  // Whole minutes of one day.
  T := Frac(Value);
  T := EncodeTime(HourOf(T), MinuteOf(T), 0, 0);
  if FHasTime and SameTime(T, FTime) then
    Exit;
  FTime := T;
  FHasTime := True;
  Repaint;
  if not (csLoading in ComponentState) then
    DoTimeChanged;
end;

procedure TCWSFMXTimePicker.SetHasTime(const Value: Boolean);
begin
  if FHasTime = Value then
    Exit;
  FHasTime := Value;
  Repaint;
  if not (csLoading in ComponentState) then
    DoTimeChanged;
end;

procedure TCWSFMXTimePicker.ClearTime;
begin
  HasTime := False;
end;

procedure TCWSFMXTimePicker.DoTimeChanged;
begin
  DoChange;
  if Assigned(FOnTimeChanged) then
    FOnTimeChanged(Self);
end;

procedure TCWSFMXTimePicker.SetClockIdentifier(const Value: TCWSFMXClockIdentifier);
begin
  if FClockIdentifier = Value then
    Exit;
  FClockIdentifier := Value;
  Repaint;
end;

procedure TCWSFMXTimePicker.SetMinuteIncrement(const Value: Integer);
begin
  FMinuteIncrement := EnsureRange(Value, 1, 59);
end;

function TCWSFMXTimePicker.Is24Hour: Boolean;
var
  F: string;
begin
  case FClockIdentifier of
    ci12HourClock: Result := False;
    ci24HourClock: Result := True;
  else
    // The 12-hour formats of Delphi carry an AM/PM specifier.
    F := LowerCase(FormatSettings.ShortTimeFormat);
    Result := (Pos('ampm', F) = 0) and (Pos('am/pm', F) = 0) and (Pos('a/p', F) = 0);
  end;
end;

function TCWSFMXTimePicker.AMText: string;
begin
  Result := FormatSettings.TimeAMString;
  if Result = '' then
    Result := 'AM';
end;

function TCWSFMXTimePicker.PMText: string;
begin
  Result := FormatSettings.TimePMString;
  if Result = '' then
    Result := 'PM';
end;

function TCWSFMXTimePicker.BoxState: TCWSFMXTimePickerState;
begin
  if not Enabled then
    Result := ctpsDisabled
  else if FPressed or IsDroppedDown then
    Result := ctpsPressed
  else if Hover then
    Result := ctpsPointerOver
  else
    Result := ctpsNormal;
end;

procedure TCWSFMXTimePicker.PaintBoxFrame(const AState: TCWSFMXTimePickerState);
var
  Pal: TCWSFMXPalette;
  R, Inner: TRectF;
  Fill, RingDefault, RingSecondary: TAlphaColor;
  RingMode: TCWSFMXRingMode;
begin
  Pal := Palette;
  case AState of
    ctpsPointerOver: Fill := Pal.ControlFillSecondary;
    ctpsPressed: Fill := Pal.ControlFillTertiary;
    ctpsDisabled: Fill := Pal.ControlFillDisabled;
  else
    if TAlphaColorRec(FillColor).A > 0 then
      Fill := FillColor
    else
      Fill := Pal.ControlFillDefault;
  end;
  RingDefault := Pal.ControlStrokeDefault;
  RingSecondary := TAlphaColors.Null;
  if AState in [ctpsNormal, ctpsPointerOver] then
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

procedure TCWSFMXTimePicker.PaintBoxText(const AState: TCWSFMXTimePickerState);
var
  Pal: TCWSFMXPalette;
  R, T: TRectF;
  Color: TAlphaColor;
  Texts: TArray<string>;
  Lefts, Rights: TArray<Single>;
  I, H: Integer;
begin
  Pal := Palette;
  R := FrameRect;
  if Is24Hour then
    SetLength(Texts, 2)
  else
    SetLength(Texts, 3);
  if FHasTime then
  begin
    H := HourOf(FTime);
    if Is24Hour then
      Texts[0] := Format('%.2d', [H])
    else if H mod 12 = 0 then
      Texts[0] := '12'
    else
      Texts[0] := IntToStr(H mod 12);
    Texts[1] := Format('%.2d', [MinuteOf(FTime)]);
    if not Is24Hour then
      if H >= 12 then
        Texts[2] := PMText
      else
        Texts[2] := AMText;
    case AState of
      ctpsPressed: Color := Pal.TextFillSecondary;
      ctpsDisabled: Color := Pal.TextFillDisabled;
    else
      if TAlphaColorRec(TextColor).A > 0 then
        Color := TextColor
      else
        Color := Pal.TextFillPrimary;
    end;
  end
  else
  begin
    // TimePickerButtonForegroundDefault: the placeholders.
    Texts[0] := 'hour';
    Texts[1] := 'minute';
    if not Is24Hour then
      Texts[2] := AMText;
    if AState = ctpsDisabled then
      Color := Pal.TextFillDisabled
    else
      Color := Pal.TextFillSecondary;
  end;

  if Length(Texts) = 2 then
    PickerColumnEdges(R.Width, [1, 1], Lefts, Rights)
  else
    PickerColumnEdges(R.Width, [1, 1, 1], Lefts, Rights);
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := Pal.ControlStrokeDefault;
  for I := 0 to High(Texts) do
  begin
    // TimePickerHostPadding 0,3,0,6 inside the border.
    T := TRectF.Create(R.Left + Lefts[I], R.Top + 1 + 3, R.Left + Rights[I], R.Bottom - 1 - 6);
    DrawWinUIText(Canvas, T, Texts[I], WinUITextFontFamily, WinUIComboBoxFontSize,
      TFontWeight.Regular, Color, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
    if I < High(Texts) then
      Canvas.FillRect(TRectF.Create(R.Left + Rights[I], R.Top + 1, R.Left + Rights[I] + 1,
        R.Bottom - 1), 0, 0, AllCorners, AbsoluteOpacity);
  end;
end;

function TCWSFMXTimePicker.DoGetUpdateRect: TRectF;
begin
  // The focus visual lies outside the bounds. FMX widens the rect only while
  // the control is focused, so on exit the ring would stay on the screen.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIComboBoxFocusMargin + 1, WinUIComboBoxFocusMargin + 1);
end;

procedure TCWSFMXTimePicker.PaintFocusVisual;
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

function TCWSFMXTimePicker.HeaderGap: Single;
begin
  Result := WinUITimePickerHeaderGap;
end;

procedure TCWSFMXTimePicker.Paint;
var
  St: TCWSFMXTimePickerState;
  HeaderColor: TAlphaColor;
begin
  St := BoxState;
  if Header <> '' then
  begin
    if St = ctpsDisabled then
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

procedure TCWSFMXTimePicker.FocusOnClick;
begin
  if CanFocus then
    inherited SetFocus;
end;

procedure TCWSFMXTimePicker.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FFocusVisual := False;
  if (Button = TMouseButton.mbLeft) and Enabled then
    FPressed := True;
  inherited;
  Repaint;
end;

procedure TCWSFMXTimePicker.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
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

procedure TCWSFMXTimePicker.DoMouseLeave;
begin
  FPressed := False;
  inherited;
end;

procedure TCWSFMXTimePicker.DoEnter;
begin
  inherited;
  // Tab shows the focus visual, code only after a key, a click never (the
  // click clears it in MouseDown); the activation coming back: DoActivate.
  if not FDeactivated then
    FFocusVisual := LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXTimePicker.DoDeactivate;
begin
  // FMX calls DoExit here and DoEnter from DoActivate: not a new focus, so
  // the visual comes back as it was.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXTimePicker.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXTimePicker.DoExit;
begin
  FFocusVisual := False;
  CloseUp;
  inherited;
  Repaint;
end;

procedure TCWSFMXTimePicker.EnabledChanged;
begin
  if not Enabled then
  begin
    FPressed := False;
    CloseUp;
  end;
  inherited;
end;

procedure TCWSFMXTimePicker.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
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

function TCWSFMXTimePicker.IsDroppedDown: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXTimePicker.CloseUp;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
    FPopup.Close;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
function TCWSFMXTimePicker.BoxScreenRect: TRect;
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

procedure TCWSFMXTimePicker.PopupPicked(AHour, AMinute: Integer);
begin
  Time := EncodeTime(AHour, AMinute, 0, 0);
end;

procedure TCWSFMXTimePicker.PopupClosed(Sender: TObject);
begin
  Repaint;
end;
{$ENDIF}

procedure TCWSFMXTimePicker.DropDown(const AKeyboard: Boolean);
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Box: TRect;
  T: TTime;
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
  // Without a time the flyout starts at the current time, like WinUI.
  if FHasTime then
    T := FTime
  else
    T := System.SysUtils.Time;
  if FPopup = nil then
    FPopup := TCWSFMXTimePickerPopupWin.Create;
  FPopup.OnTimePicked := PopupPicked;
  FPopup.OnClosed := PopupClosed;
  FPopup.Popup(FormToHWND(Form), HourOf(T), MinuteOf(T), Is24Hour, FMinuteIncrement,
    AMText, PMText, TCWSFMXPickerPopupStyle.FromPalette(Palette), Box, AKeyboard);
  Repaint;
  {$ENDIF}
end;

end.
