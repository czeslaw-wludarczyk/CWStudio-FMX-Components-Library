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

unit CWSFMX.WinUI.PasswordBox;

{ TCWSFMXPasswordBox - WinUI 3 PasswordBox for FMX (no styles, no Skia).

  Follows DefaultPasswordBoxStyle of microsoft-ui-xaml (controls/dev/
  CommonStyles/PasswordBox_themeresources.xaml). The frame is the one of the
  TextBox - the same Border, the same tokens, the same 1 px border with the
  2 px accent bottom edge while focused - so this control is a
  TCWSFMXCustomTextBox with the RevealButton of the PasswordBox template in
  place of the DeleteButton of the TextBox. Measured on WinUI Gallery, the
  frame of its PasswordBox is identical to the frame of its TextBox, pixel for
  pixel in both themes.

  Password holds the text, PasswordChar the character it is shown with
  (U+25CF, the WinUI dot, by default) and RevealMode the ButtonStates of the
  template:

  - cprmPeek (the default, PasswordRevealMode.Peek of WinUI): the reveal
    button appears while the box has the focus and holds text, and the
    password is shown as long as that button is held down.
  - cprmHidden: no reveal button, the text always masked.
  - cprmVisible: no reveal button, the text always in the clear.

  RevealButton (from the XAML): the 12 px F78D glyph of Segoe Fluent Icons in
  a 30 px column with the inner margin 0,4,4,4. Its background is
  SubtleFillSecondary under the pointer and SubtleFillTertiary while pressed,
  with the glyph in TextFillSecondary / Tertiary, the same tokens as the clear
  button of the TextBox; the checked (revealing) state has no visual state of
  its own in the XAML, so the button looks the same while it reveals.

  PIXELS (measured at 100 % scaling against WinUI Gallery, a 32 px box)

  - Frame: identical to TCWSFMXTextBox, which is diffed against Gallery; the
    Gallery PasswordBox frame and the Gallery TextBox frame match exactly.
  - Reveal button: the fill of the button covers 26 x 22 px, 5 px from the
    right, the top and the bottom edge of the frame - 1 px smaller on every
    side than the clear button of the TextBox, because the ButtonLayoutGrid of
    this template has no BackgroundSizing and paints its background inside its
    1 px border. The 12 ink columns of the glyph end 12 px before the right
    edge of the frame.
  - Dots: 6 px wide over rows 14..19 of a 32 px box, inside the rows 11..23 the
    text of a TextBox covers. Gallery puts them on non-integer advances - the
    first six of 'Hmgabc' start at x = 12, 20, 29, 38, 46 and 55, a pitch of
    about 8.6 px, while FMX rounds every advance and puts them at 12, 20, 29,
    37, 46 and 54: the same place for the first three, then 1 px of drift per
    few characters, the same deviation as the text of a TextBox.

  USAGE

    Box := TCWSFMXPasswordBox.Create(Self);
    Box.Parent := Self;
    Box.Width := 240;
    Box.Header := 'Password';
    Box.PlaceholderText := 'Enter your password';
    Box.OnChangeTracking := PasswordChanged;

  CLIPBOARD

  FMX only keeps the text of an edit out of the clipboard while the edit is
  masked, and it is not while the password is revealed, so the inner edit of
  this box swallows Ctrl+C, Ctrl+X, Ctrl+Insert and Shift+Delete at all times
  (TextCopyAllowed is False). TCustomEdit.CopyToClipboard is not virtual, so a
  direct call to it - including the Copy item of the default FMX context menu
  of the edit - still copies a revealed password.

  Everything else - Header, PlaceholderText, ReadOnly, MaxLength, TextAlign,
  AccentColor, TextColor, FillColor, OnChange, OnChangeTracking - works as in
  TCWSFMXTextBox. Single line only. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.TextBox;

const
  { PasswordBox_themeresources.xaml. }
  WinUIPasswordBoxRevealGlyph = #$F78D;      // RevealButton (Segoe Fluent Icons)
  { The character WinUI masks the password with (BLACK CIRCLE). }
  WinUIPasswordBoxChar = #$25CF;
  { The ButtonLayoutGrid of this template has no BackgroundSizing, so its
    background stays inside the 1 px border of the button: the painted rect is
    1 px smaller on every side than the one of the TextBox DeleteButton.
    Measured on WinUI Gallery: 26 x 22 px, 5 px from the edges of the frame. }
  WinUIPasswordBoxButtonInset = 1;

type
  /// <summary>PasswordRevealMode of WinUI.</summary>
  TCWSFMXPasswordRevealMode = (cprmPeek, cprmHidden, cprmVisible);

  /// <summary>WinUI 3 PasswordBox.</summary>
  TCWSFMXPasswordBox = class(TCWSFMXCustomTextBox)
  private
    FRevealMode: TCWSFMXPasswordRevealMode;
    FRevealing: Boolean;
    FOnReveal: TNotifyEvent;
    function GetPassword: string;
    procedure SetPassword(const Value: string);
    function GetPasswordChar: Char;
    procedure SetPasswordChar(const Value: Char);
    procedure SetRevealMode(const Value: TCWSFMXPasswordRevealMode);
    /// <summary>Masks or unmasks the inner edit for the current mode and peek,
    /// keeping the caret and the selection where they were.</summary>
    procedure UpdateMasking;
    procedure SetRevealing(const Value: Boolean);
  protected
    /// <summary>True while the RevealButton of the template is shown: mode
    /// cprmPeek, the box has the focus and holds text.</summary>
    function InnerButtonVisible: Boolean; override;
    /// <summary>The rect of the TextBox button, shrunk by 1 px on every side
    /// (see WinUIPasswordBoxButtonInset).</summary>
    function InnerButtonRect: TRectF; override;
    function InnerButtonGlyph: string; override;
    /// <summary>False: a password box never hands its text to the clipboard,
    /// not even while it reveals it.</summary>
    function TextCopyAllowed: Boolean; override;
    /// <summary>Press and hold reveals the password.</summary>
    procedure InnerButtonDown; override;
    procedure InnerButtonUp(const AInside: Boolean); override;
    procedure EnabledChanged; override;
    /// <summary>The password started or stopped being revealed.</summary>
    procedure DoReveal; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    procedure EditFocusChanged(const AFocused: Boolean); override;
    /// <summary>True while the password is shown in the clear: mode
    /// cprmVisible, or the reveal button held down in cprmPeek.</summary>
    function Revealed: Boolean;
  published
    /// <summary>The password (Text of the inner edit).</summary>
    property Password: string read GetPassword write SetPassword;
    property ReadOnly;
    property MaxLength;
    property TextAlign;
    property OnChangeTracking;
    /// <summary>The character the password is shown with; U+25CF, the dot of
    /// WinUI, by default.</summary>
    property PasswordChar: Char read GetPasswordChar write SetPasswordChar
      default WinUIPasswordBoxChar;
    /// <summary>PasswordRevealMode of WinUI: cprmPeek shows the reveal button
    /// and reveals while it is held down, cprmHidden never reveals and
    /// cprmVisible always shows the text.</summary>
    property RevealMode: TCWSFMXPasswordRevealMode read FRevealMode
      write SetRevealMode default cprmPeek;
    /// <summary>The password started or stopped being revealed.</summary>
    property OnReveal: TNotifyEvent read FOnReveal write FOnReveal;
  end;

implementation

{ TCWSFMXPasswordBox }

constructor TCWSFMXPasswordBox.Create(AOwner: TComponent);
begin
  inherited;
  FRevealMode := cprmPeek;
  if Edit <> nil then
  begin
    Edit.PasswordChar := WinUIPasswordBoxChar;
    Edit.Password := True;
  end;
end;

function TCWSFMXPasswordBox.Revealed: Boolean;
begin
  Result := (FRevealMode = cprmVisible) or
    ((FRevealMode = cprmPeek) and FRevealing);
end;

procedure TCWSFMXPasswordBox.UpdateMasking;
var
  Masked: Boolean;
  Start, Len: Integer;
begin
  if Edit = nil then
    Exit;
  Masked := not Revealed;
  if Edit.Password = Masked then
    Exit;
  { Password is a property of the edit model: changing it rebuilds the text
    layout, so the caret and the selection are put back by hand. }
  Start := Edit.SelStart;
  Len := Edit.SelLength;
  Edit.Password := Masked;
  Edit.SelStart := Start;
  Edit.SelLength := Len;
  Repaint;
end;

procedure TCWSFMXPasswordBox.SetRevealing(const Value: Boolean);
begin
  if FRevealing = Value then
    Exit;
  FRevealing := Value;
  UpdateMasking;
  DoReveal;
end;

function TCWSFMXPasswordBox.InnerButtonVisible: Boolean;
begin
  Result := (FRevealMode = cprmPeek) and Enabled and not ReadOnly and
    (Text <> '') and (Edit <> nil) and Edit.IsFocused;
end;

function TCWSFMXPasswordBox.InnerButtonRect: TRectF;
begin
  Result := inherited InnerButtonRect;
  if not Result.IsEmpty then
    Result.Inflate(-WinUIPasswordBoxButtonInset, -WinUIPasswordBoxButtonInset);
end;

function TCWSFMXPasswordBox.InnerButtonGlyph: string;
begin
  Result := WinUIPasswordBoxRevealGlyph;
end;

function TCWSFMXPasswordBox.TextCopyAllowed: Boolean;
begin
  Result := False;
end;

procedure TCWSFMXPasswordBox.InnerButtonDown;
begin
  SetRevealing(True);
end;

procedure TCWSFMXPasswordBox.InnerButtonUp(const AInside: Boolean);
begin
  SetRevealing(False);
  SetFocus;
end;

procedure TCWSFMXPasswordBox.EditFocusChanged(const AFocused: Boolean);
begin
  if not AFocused then
    SetRevealing(False);
  inherited;
end;

procedure TCWSFMXPasswordBox.EnabledChanged;
begin
  if not Enabled then
    SetRevealing(False);
  inherited;
end;

procedure TCWSFMXPasswordBox.DoReveal;
begin
  if Assigned(FOnReveal) then
    FOnReveal(Self);
end;

function TCWSFMXPasswordBox.GetPassword: string;
begin
  Result := Text;
end;

procedure TCWSFMXPasswordBox.SetPassword(const Value: string);
begin
  Text := Value;
end;

function TCWSFMXPasswordBox.GetPasswordChar: Char;
begin
  if Edit <> nil then
    Result := Edit.PasswordChar
  else
    Result := WinUIPasswordBoxChar;
end;

procedure TCWSFMXPasswordBox.SetPasswordChar(const Value: Char);
begin
  if Edit = nil then
    Exit;
  if Edit.PasswordChar = Value then
    Exit;
  Edit.PasswordChar := Value;
  Repaint;
end;

procedure TCWSFMXPasswordBox.SetRevealMode(const Value: TCWSFMXPasswordRevealMode);
begin
  if FRevealMode = Value then
    Exit;
  FRevealMode := Value;
  FRevealing := False;
  UpdateMasking;
  LayoutEdit;
  Repaint;
end;

end.
