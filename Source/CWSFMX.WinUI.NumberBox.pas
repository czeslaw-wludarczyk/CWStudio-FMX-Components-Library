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

unit CWSFMX.WinUI.NumberBox;

{ WinUI 3 NumberBox (controls/dev/NumberBox: NumberBox.xaml,
  NumberBox_themeresources.xaml, NumberBox.cpp).

  A TCWSFMXTextBox (header, placeholder, clear button) that holds a number:

  - Value: Double, NaN = empty. The text is parsed and the value committed
    on Enter and when the box loses the focus; with AcceptsExpression the
    text may be an expression (+ - * / ^, parentheses, unary minus).
  - Minimum / Maximum clamp the value (IsWrapEnabled wraps the steps
    instead); ValidationMode nbvInvalidInputOverwritten puts the last value
    back when the text is not a number, nbvDisabled leaves the text.
  - Up / Down keys and the mouse wheel (while focused) step by SmallChange,
    Page Up / Page Down by LargeChange.
  - SpinButtonPlacementMode nbsInline shows the up and down RepeatButtons
    inside the box: 32 px wide, 4 px from the frame (the up button has a
    4 px margin on both sides), transparent until the pointer is over them,
    12 px chevrons E70E / E70D; the text column ends 72 px before the right
    edge. Holding a button repeats the step (250 ms delay and interval, the RepeatButton defaults).
  - FractionDigits: -1 shows the shortest text of the value; 0.. fixes the
    number of decimals (the value is rounded to them). }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.TextBox;

const
  WinUINumberBoxSpinColumn = 72;       // SpinButtonsColumn.Width (text column ends here)
  WinUINumberBoxSpinWidth = 32;        // NumberBoxSpinButtonStyle MinWidth
  WinUINumberBoxSpinMargin = 4;        // UpSpinButton Margin 4, DownSpinButton 0,4,4,4
  WinUINumberBoxSpinGlyphSize = 12;    // NumberBoxSpinButtonStyle FontSize
  WinUINumberBoxRepeatDelay = 250;     // RepeatButton.Delay
  WinUINumberBoxRepeatInterval = 250;  // RepeatButton.Interval

type
  TCWSFMXNumberBoxSpinMode = (nbsHidden, nbsInline);
  TCWSFMXNumberBoxValidation = (nbvInvalidInputOverwritten, nbvDisabled);
  TCWSFMXNumberBoxSpinPart = (nbpNone, nbpUp, nbpDown);

  /// <summary>WinUI 3 NumberBox.</summary>
  TCWSFMXNumberBox = class(TCWSFMXTextBox)
  private
    FValue: Double;
    FMinimum: Double;
    FMaximum: Double;
    FSmallChange: Double;
    FLargeChange: Double;
    FAcceptsExpression: Boolean;
    FIsWrapEnabled: Boolean;
    FSpinMode: TCWSFMXNumberBoxSpinMode;
    FValidation: TCWSFMXNumberBoxValidation;
    FFractionDigits: Integer;
    FSpinHot: TCWSFMXNumberBoxSpinPart;
    FSpinDown: TCWSFMXNumberBoxSpinPart;
    FRepeatTimer: TTimer;
    FUpdatingText: Boolean;
    FOnValueChanged: TNotifyEvent;
    procedure SetValue(const AValue: Double);
    procedure SetMinimum(const AValue: Double);
    procedure SetMaximum(const AValue: Double);
    procedure SetSpinMode(const AValue: TCWSFMXNumberBoxSpinMode);
    procedure SetFractionDigits(const AValue: Integer);
    function IsValueStored: Boolean;
    function IsMinimumStored: Boolean;
    function IsMaximumStored: Boolean;
    function IsSmallChangeStored: Boolean;
    function IsLargeChangeStored: Boolean;
    procedure RepeatTimerFired(Sender: TObject);
    procedure SetSpinState(const AHot, ADown: TCWSFMXNumberBoxSpinPart);
    function SpinAt(const X, Y: Single): TCWSFMXNumberBoxSpinPart;
    function SpinEnabled(const APart: TCWSFMXNumberBoxSpinPart): Boolean;
    function CoerceValue(const AValue: Double): Double;
    function RoundValue(const AValue: Double): Double;
    procedure UpdateTextToValue;
  protected
    function InnerButtonRect: TRectF; override;
    function HeaderTextTop: Single; override;
    procedure LayoutEdit; override;
    procedure Paint; override;
    procedure Loaded; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure DoMouseLeave; override;
    procedure DoValueChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure EditFocusChanged(const AFocused: Boolean); override;
    procedure EditKeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure EditDialogKey(var Key: Word; Shift: TShiftState); override;
    /// <summary>Parses the text (an expression with AcceptsExpression) and
    /// commits it to Value, as WinUI does on Enter and on losing the focus.</summary>
    procedure ValidateInput;
    /// <summary>Adds AChange to Value (wraps with IsWrapEnabled).</summary>
    procedure StepValue(const AChange: Double);
    /// <summary>Rect of the up or the down spin button (empty while hidden).</summary>
    function SpinButtonRect(const APart: TCWSFMXNumberBoxSpinPart): TRectF;
    /// <summary>For tests: show a spin button hovered or pressed.</summary>
    procedure SetSpinTestState(const AHot, ADown: TCWSFMXNumberBoxSpinPart);
    /// <summary>Evaluates an expression of numbers, + - * / ^ and parentheses;
    /// NaN when it is not valid.</summary>
    class function Evaluate(const AText: string): Double; static;
  published
    /// <summary>The number; NaN = empty.</summary>
    property Value: Double read FValue write SetValue stored IsValueStored nodefault;
    property Minimum: Double read FMinimum write SetMinimum stored IsMinimumStored nodefault;
    property Maximum: Double read FMaximum write SetMaximum stored IsMaximumStored nodefault;
    property SmallChange: Double read FSmallChange write FSmallChange stored IsSmallChangeStored nodefault;
    property LargeChange: Double read FLargeChange write FLargeChange stored IsLargeChangeStored nodefault;
    property AcceptsExpression: Boolean read FAcceptsExpression write FAcceptsExpression default False;
    property IsWrapEnabled: Boolean read FIsWrapEnabled write FIsWrapEnabled default False;
    property SpinButtonPlacementMode: TCWSFMXNumberBoxSpinMode read FSpinMode write SetSpinMode
      default nbsHidden;
    property ValidationMode: TCWSFMXNumberBoxValidation read FValidation write FValidation
      default nbvInvalidInputOverwritten;
    /// <summary>-1 = shortest text of the value; otherwise fixed decimals.</summary>
    property FractionDigits: Integer read FFractionDigits write SetFractionDigits default -1;
    property OnValueChanged: TNotifyEvent read FOnValueChanged write FOnValueChanged;
  end;

implementation

uses
  System.SysUtils, System.Math, CWSFMX.WinUI.Graphics;

const
  GlyphUp = #$E70E;     // ChevronUp
  GlyphDown = #$E70D;   // ChevronDown
  DefaultMin = -MaxDouble;
  DefaultMax = MaxDouble;

{ Expression parser (NumberBoxParser: + - * / ^, parentheses, unary minus) }

type
  TExprParser = record
    S: string;
    P: Integer;
    Ok: Boolean;
    procedure SkipSpaces;
    function Peek: Char;
    function ParseNumber: Double;
    function ParsePrimary: Double;
    function ParseUnary: Double;
    function ParsePower: Double;
    function ParseTerm: Double;
    function ParseExpr: Double;
  end;

procedure TExprParser.SkipSpaces;
begin
  while (P <= Length(S)) and (S[P] = ' ') do
    Inc(P);
end;

function TExprParser.Peek: Char;
begin
  SkipSpaces;
  if P <= Length(S) then
    Result := S[P]
  else
    Result := #0;
end;

function TExprParser.ParseNumber: Double;
var
  Start: Integer;
  Num: string;
begin
  SkipSpaces;
  Start := P;
  while (P <= Length(S)) and CharInSet(S[P], ['0'..'9', '.', ',']) do
    Inc(P);
  Num := Copy(S, Start, P - Start);
  if (Num = '') or not TryStrToFloat(Num.Replace(',', '.'), Result, TFormatSettings.Invariant) then
  begin
    Ok := False;
    Result := 0;
  end;
end;

function TExprParser.ParsePrimary: Double;
begin
  if Peek = '(' then
  begin
    Inc(P);
    Result := ParseExpr;
    if Peek = ')' then
      Inc(P)
    else
      Ok := False;
  end
  else
    Result := ParseNumber;
end;

function TExprParser.ParseUnary: Double;
begin
  if Peek = '-' then
  begin
    Inc(P);
    Result := -ParseUnary;
  end
  else if Peek = '+' then
  begin
    Inc(P);
    Result := ParseUnary;
  end
  else
    Result := ParsePower;
end;

function TExprParser.ParsePower: Double;
var
  Exponent: Double;
begin
  Result := ParsePrimary;
  if Peek = '^' then
  begin
    Inc(P);
    Exponent := ParseUnary;   // right associative
    Result := Power(Result, Exponent);
  end;
end;

function TExprParser.ParseTerm: Double;
var
  Op: Char;
  R: Double;
begin
  Result := ParseUnary;
  while Ok and CharInSet(Peek, ['*', '/']) do
  begin
    Op := Peek;
    Inc(P);
    R := ParseUnary;
    if Op = '*' then
      Result := Result * R
    else if R = 0 then
      Ok := False
    else
      Result := Result / R;
  end;
end;

function TExprParser.ParseExpr: Double;
var
  Op: Char;
begin
  Result := ParseTerm;
  while Ok and CharInSet(Peek, ['+', '-']) do
  begin
    Op := Peek;
    Inc(P);
    if Op = '+' then
      Result := Result + ParseTerm
    else
      Result := Result - ParseTerm;
  end;
end;

{ TCWSFMXNumberBox }

constructor TCWSFMXNumberBox.Create(AOwner: TComponent);
begin
  inherited;
  FValue := NaN;
  FMinimum := DefaultMin;
  FMaximum := DefaultMax;
  FSmallChange := 1;
  FLargeChange := 10;
  FFractionDigits := -1;
  FRepeatTimer := TTimer.Create(Self);
  FRepeatTimer.Enabled := False;
  FRepeatTimer.OnTimer := RepeatTimerFired;
end;

destructor TCWSFMXNumberBox.Destroy;
begin
  FRepeatTimer.Enabled := False;
  inherited;
end;

class function TCWSFMXNumberBox.Evaluate(const AText: string): Double;
var
  Parser: TExprParser;
begin
  Parser.S := Trim(AText);
  Parser.P := 1;
  Parser.Ok := Parser.S <> '';
  Result := NaN;
  if not Parser.Ok then
    Exit;
  Result := Parser.ParseExpr;
  Parser.SkipSpaces;
  if not Parser.Ok or (Parser.P <= Length(Parser.S)) or IsNan(Result) or IsInfinite(Result) then
    Result := NaN;
end;

function TCWSFMXNumberBox.IsValueStored: Boolean;
begin
  Result := not IsNan(FValue);
end;

function TCWSFMXNumberBox.IsMinimumStored: Boolean;
begin
  Result := FMinimum <> DefaultMin;
end;

function TCWSFMXNumberBox.IsMaximumStored: Boolean;
begin
  Result := FMaximum <> DefaultMax;
end;

function TCWSFMXNumberBox.IsSmallChangeStored: Boolean;
begin
  Result := FSmallChange <> 1;
end;

function TCWSFMXNumberBox.IsLargeChangeStored: Boolean;
begin
  Result := FLargeChange <> 10;
end;

function TCWSFMXNumberBox.RoundValue(const AValue: Double): Double;
begin
  if (FFractionDigits >= 0) and not IsNan(AValue) then
    Result := RoundTo(AValue, -FFractionDigits)
  else
    Result := AValue;
end;

function TCWSFMXNumberBox.CoerceValue(const AValue: Double): Double;
begin
  Result := AValue;
  if IsNan(Result) or (csLoading in ComponentState) then
    Exit;
  if Result > FMaximum then
    Result := FMaximum
  else if Result < FMinimum then
    Result := FMinimum;
end;

procedure TCWSFMXNumberBox.SetValue(const AValue: Double);
var
  V: Double;
begin
  V := CoerceValue(RoundValue(AValue));
  if (IsNan(V) and IsNan(FValue)) or (V = FValue) then
  begin
    // Same value: the text still goes back to it (an invalid text is overwritten).
    UpdateTextToValue;
    Exit;
  end;
  FValue := V;
  UpdateTextToValue;
  Repaint;
  if not (csLoading in ComponentState) then
    DoValueChanged;
end;

procedure TCWSFMXNumberBox.SetMinimum(const AValue: Double);
begin
  if FMinimum <> AValue then
  begin
    FMinimum := AValue;
    if FMaximum < FMinimum then
      FMaximum := FMinimum;
    if not (csLoading in ComponentState) then
      SetValue(FValue);
    Repaint;
  end;
end;

procedure TCWSFMXNumberBox.SetMaximum(const AValue: Double);
begin
  if FMaximum <> AValue then
  begin
    FMaximum := AValue;
    if FMinimum > FMaximum then
      FMinimum := FMaximum;
    if not (csLoading in ComponentState) then
      SetValue(FValue);
    Repaint;
  end;
end;

procedure TCWSFMXNumberBox.SetSpinMode(const AValue: TCWSFMXNumberBoxSpinMode);
begin
  if FSpinMode <> AValue then
  begin
    FSpinMode := AValue;
    LayoutEdit;
    Repaint;
  end;
end;

procedure TCWSFMXNumberBox.SetFractionDigits(const AValue: Integer);
begin
  if FFractionDigits <> AValue then
  begin
    FFractionDigits := Max(-1, AValue);
    if not (csLoading in ComponentState) then
      SetValue(FValue);
  end;
end;

procedure TCWSFMXNumberBox.Loaded;
begin
  inherited;
  FValue := CoerceValue(RoundValue(FValue));
  UpdateTextToValue;
end;

procedure TCWSFMXNumberBox.UpdateTextToValue;
var
  S: string;
begin
  if IsNan(FValue) then
    S := ''
  else if FFractionDigits >= 0 then
    S := FormatFloat('0.' + StringOfChar('0', FFractionDigits), FValue).TrimRight(['.', ','])
  else
    S := FloatToStr(FValue);
  if (FFractionDigits = 0) and not IsNan(FValue) then
    S := FormatFloat('0', FValue);
  FUpdatingText := True;
  try
    Text := S;
  finally
    FUpdatingText := False;
  end;
end;

procedure TCWSFMXNumberBox.ValidateInput;
var
  S: string;
  V: Double;
begin
  S := Trim(Text);
  if S = '' then
  begin
    SetValue(NaN);
    Exit;
  end;
  if FAcceptsExpression then
    V := Evaluate(S)
  else if not TryStrToFloat(S, V) and not TryStrToFloat(S, V, TFormatSettings.Invariant) then
    V := NaN;
  if IsNan(V) then
  begin
    if FValidation = nbvInvalidInputOverwritten then
      UpdateTextToValue;   // the last valid value comes back
    Exit;
  end;
  SetValue(V);
end;

procedure TCWSFMXNumberBox.StepValue(const AChange: Double);
var
  V: Double;
begin
  // Text typed and not committed yet counts first, as in WinUI.
  ValidateInput;
  if IsNan(FValue) then
    V := 0
  else
    V := FValue;
  V := V + AChange;
  if FIsWrapEnabled and (FMinimum <> DefaultMin) and (FMaximum <> DefaultMax) then
  begin
    if V > FMaximum then
      V := FMinimum
    else if V < FMinimum then
      V := FMaximum;
  end;
  SetValue(V);
  if (Edit <> nil) and Edit.IsFocused then
    Edit.SelStart := Length(Text);
end;

procedure TCWSFMXNumberBox.DoValueChanged;
begin
  if Assigned(FOnValueChanged) then
    FOnValueChanged(Self);
end;

procedure TCWSFMXNumberBox.EditFocusChanged(const AFocused: Boolean);
begin
  inherited;
  if not AFocused and not (csDestroying in ComponentState) then
    ValidateInput;
end;

procedure TCWSFMXNumberBox.EditKeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if Shift * [ssAlt, ssCtrl] = [] then
    case Key of
      vkUp:
        begin
          StepValue(FSmallChange);
          Key := 0;
          Exit;
        end;
      vkDown:
        begin
          StepValue(-FSmallChange);
          Key := 0;
          Exit;
        end;
      vkPrior:
        begin
          StepValue(FLargeChange);
          Key := 0;
          Exit;
        end;
      vkNext:
        begin
          StepValue(-FLargeChange);
          Key := 0;
          Exit;
        end;
    end;
  inherited;
end;

procedure TCWSFMXNumberBox.EditDialogKey(var Key: Word; Shift: TShiftState);
begin
  if (Key = vkReturn) and (Shift = []) then
  begin
    ValidateInput;
    if Edit <> nil then
      Edit.SelStart := Length(Text);
    Key := 0;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXNumberBox.MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
begin
  // The wheel steps the value only while the box has the focus.
  if not Handled and (Edit <> nil) and Edit.IsFocused and not ReadOnly then
  begin
    if WheelDelta > 0 then
      StepValue(FSmallChange)
    else if WheelDelta < 0 then
      StepValue(-FSmallChange);
    Handled := True;
    Exit;
  end;
  inherited;
end;

function TCWSFMXNumberBox.SpinButtonRect(const APart: TCWSFMXNumberBoxSpinPart): TRectF;
var
  R: TRectF;
begin
  if (FSpinMode <> nbsInline) or (APart = nbpNone) then
    Exit(TRectF.Empty);
  R := ContentBand;
  { Grid columns Auto, Auto after the text: the down button (Margin 0,4,4,4)
    ends 4 px from the right edge, the up button (Margin 4) 4 px before it. }
  Result := TRectF.Create(R.Right - WinUINumberBoxSpinMargin - WinUINumberBoxSpinWidth,
    R.Top + WinUINumberBoxSpinMargin, R.Right - WinUINumberBoxSpinMargin,
    R.Bottom - WinUINumberBoxSpinMargin);
  if APart = nbpUp then
    Result.Offset(-WinUINumberBoxSpinWidth - WinUINumberBoxSpinMargin, 0);
end;

function TCWSFMXNumberBox.SpinAt(const X, Y: Single): TCWSFMXNumberBoxSpinPart;
begin
  if SpinButtonRect(nbpUp).Contains(TPointF.Create(X, Y)) then
    Result := nbpUp
  else if SpinButtonRect(nbpDown).Contains(TPointF.Create(X, Y)) then
    Result := nbpDown
  else
    Result := nbpNone;
end;

function TCWSFMXNumberBox.SpinEnabled(const APart: TCWSFMXNumberBoxSpinPart): Boolean;
begin
  // UpdateSpinButtonEnabled: off at the limit unless wrapping.
  Result := AbsoluteEnabled and not ReadOnly;
  if not Result or FIsWrapEnabled or IsNan(FValue) then
    Exit;
  if APart = nbpUp then
    Result := FValue < FMaximum
  else
    Result := FValue > FMinimum;
end;

function TCWSFMXNumberBox.HeaderTextTop: Single;
begin
  // Measured on WinUI Gallery: 1 px above the header of a TextBox.
  Result := -1;
end;

function TCWSFMXNumberBox.InnerButtonRect: TRectF;
begin
  Result := inherited InnerButtonRect;
  if (FSpinMode = nbsInline) and not Result.IsEmpty then
    Result.Offset(-WinUINumberBoxSpinColumn, 0);
end;

procedure TCWSFMXNumberBox.LayoutEdit;
begin
  inherited;
  if (FSpinMode = nbsInline) and (Edit <> nil) then
    Edit.Width := Max(0, Edit.Width - WinUINumberBoxSpinColumn);
end;

procedure TCWSFMXNumberBox.SetSpinState(const AHot, ADown: TCWSFMXNumberBoxSpinPart);
begin
  if (FSpinHot <> AHot) or (FSpinDown <> ADown) then
  begin
    FSpinHot := AHot;
    FSpinDown := ADown;
    Repaint;
  end;
end;

procedure TCWSFMXNumberBox.SetSpinTestState(const AHot, ADown: TCWSFMXNumberBoxSpinPart);
begin
  SetSpinState(AHot, ADown);
end;

procedure TCWSFMXNumberBox.RepeatTimerFired(Sender: TObject);
begin
  FRepeatTimer.Interval := WinUINumberBoxRepeatInterval;
  if (FSpinDown <> nbpNone) and (FSpinDown = FSpinHot) and SpinEnabled(FSpinDown) then
  begin
    if FSpinDown = nbpUp then
      StepValue(FSmallChange)
    else
      StepValue(-FSmallChange);
  end;
end;

procedure TCWSFMXNumberBox.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Part: TCWSFMXNumberBoxSpinPart;
begin
  Part := SpinAt(X, Y);
  if (Part <> nbpNone) and (Button = TMouseButton.mbLeft) then
  begin
    if SpinEnabled(Part) then
    begin
      SetSpinState(Part, Part);
      if Part = nbpUp then
        StepValue(FSmallChange)
      else
        StepValue(-FSmallChange);
      FRepeatTimer.Interval := WinUINumberBoxRepeatDelay;
      FRepeatTimer.Enabled := True;
    end;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXNumberBox.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Part: TCWSFMXNumberBoxSpinPart;
begin
  inherited;
  Part := SpinAt(X, Y);
  if FSpinDown <> nbpNone then
    SetSpinState(Part, FSpinDown)
  else
    SetSpinState(Part, nbpNone);
end;

procedure TCWSFMXNumberBox.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FRepeatTimer.Enabled := False;
  if FSpinDown <> nbpNone then
  begin
    SetSpinState(SpinAt(X, Y), nbpNone);
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXNumberBox.DoMouseLeave;
begin
  inherited;
  if FSpinDown = nbpNone then
    SetSpinState(nbpNone, nbpNone);
end;

procedure TCWSFMXNumberBox.Paint;
var
  Pal: TCWSFMXPalette;
  Part: TCWSFMXNumberBoxSpinPart;
  R, GlyphR: TRectF;
  Fill, Fore: TAlphaColor;
begin
  inherited;
  if FSpinMode <> nbsInline then
    Exit;
  Pal := Palette;
  for Part := nbpUp to nbpDown do
  begin
    R := SpinButtonRect(Part);
    // Gallery shows the 12 px chevrons 1 px above the centre of the button.
    GlyphR := R;
    GlyphR.Offset(0, -1);
    Fill := TAlphaColors.Null;
    if not SpinEnabled(Part) then
      Fore := Pal.TextFillDisabled
    else if FSpinDown = Part then
    begin
      Fill := Pal.SubtleFillTertiary;
      Fore := Pal.TextFillTertiary;
    end
    else if FSpinHot = Part then
    begin
      Fill := Pal.SubtleFillSecondary;
      Fore := Pal.TextFillSecondary;
    end
    else
      Fore := Pal.TextFillSecondary;
    if TAlphaColorRec(Fill).A > 0 then
      FillRoundRect(Canvas, R, WinUIControlCornerRadius, Fill, AbsoluteOpacity);
    if Part = nbpUp then
      DrawWinUIText(Canvas, GlyphR, GlyphUp, WinUISymbolFontFamily, WinUINumberBoxSpinGlyphSize,
        TFontWeight.Regular, Fore, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center)
    else
      DrawWinUIText(Canvas, GlyphR, GlyphDown, WinUISymbolFontFamily, WinUINumberBoxSpinGlyphSize,
        TFontWeight.Regular, Fore, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
  end;
end;

end.
