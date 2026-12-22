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

unit CWSFMX.WinUI.ComboBox;

{ TCWSFMXComboBox - WinUI 3 ComboBox for FMX (no styles, no Skia).

  The control is a TCWSFMXCustomTextBox (CWSFMX.WinUI.TextBox): the header,
  the placeholder, the layout and the palette come from that base, and the
  drop down list is the themed popup window of CWSFMX.WinUI.ListPopup.Win.
  The box itself is not a text box, though - it is painted like a Button:
  measured on WinUI Gallery, the closed ComboBox and a Button have the same
  frame apart from the anti-aliasing of the four corners (see PIXELS), the
  ControlElevationBorderBrush border (its ControlStrokeSecondary
  edge at the top in the dark theme, at the bottom in the light one) and not
  the TextControlElevationBorderBrush of a TextBox, which has a strong bottom
  edge and the accent underline while focused.

  Follows DefaultComboBoxStyle of microsoft-ui-xaml (controls/dev/ComboBox):

  - Fill: ComboBoxBackground (ControlFillDefault), PointerOver
    (ControlFillSecondary), Pressed (ControlFillTertiary), Disabled
    (ControlFillDisabled).
  - Border: ControlElevationBorderBrush at rest and under the pointer, a flat
    ControlStrokeDefault while pressed or disabled.
  - Text: TextFillPrimary, Secondary while pressed, Disabled when disabled;
    the placeholder TextFillSecondary.
  - Chevron (DropDownGlyph): the 12 x 12 icon of the drop down controls, in
    TextFillSecondary (Tertiary while pressed, Disabled when disabled).
  - The keyboard focus draws the SystemFocusVisual of WinUI, a 2 px outer and
    a 1 px inner ring 3 px outside the box, like a Button; the box keeps its
    own border.

  PIXELS (measured at 100 % scaling against WinUI Gallery, dark theme, a
  200 x 32 box)

  - Frame: the top border is ControlStrokeSecondary (0x35 over the 0x20 page
    in the dark theme) and the bottom one ControlStrokeDefault (0x30), the
    same two values a Gallery Button shows, so the frame is painted with
    DrawPixelElevationChrome - the painter of the button. The straight edges
    and the fill then match the Gallery ComboBox pixel for pixel; its four
    corners do not, by up to 5 levels over the 8 anti-aliased pixels of a
    corner (its row 0 reads 20 20 29 31 34, a Button and this control read
    20 20 24 2D 34): the Gallery ComboBox carries slightly more coverage in
    the corner than the Gallery Button, and the shared painter follows the
    button. Everything else of a 200 x 32 box is identical, the whole diff
    against the Gallery ComboBox being 76 of 6400 pixels, 32 of them in the
    corners and the rest single levels of glyph anti-aliasing.
  - Text: the ink of the placeholder starts at x = 13 (origin 12: 1 px border
    + 11 px padding) and covers rows 10..20 of the 32 px box: ComboBoxPadding
    is asymmetric (5 px over the text, 7 px under it), so the text sits 1 px
    over the middle of the box.
  - Chevron: the ink covers 8 x 5 px at x 176..183 of a 200 px box, so the
    12 px icon box ends 14 px before the right edge and is centered in the
    height.
  - The drop down list is measured in CWSFMX.WinUI.ListPopup.Win.
  - Hover: 65 of 6400 pixels differ from Gallery, 35 of them in the corners,
    none by more than 5 levels - the fill, the border, the text and the
    chevron all read the same values as Gallery (text peak 0xD0, chevron
    0xB8).
  - Pressed: 96 pixels, 31 of them in the corners, none over 4 levels. The
    text of a pressed box is TextFillTertiary and the chevron stays
    TextFillSecondary, only its glyph changing - both measured, see
    PaintBoxText.
  - The disabled state and the light theme follow the WinUI tokens; they have
    no Gallery capture to diff against yet.

  EDITABLE (IsEditable = True, the editable ComboBox of WinUI)

  The inner edit of the base comes forward and the box takes text from the
  keyboard; the chevron moves into a drop down button on the right. Measured
  on the editable Gallery sample (a 200 x 32 box):

  - Frame: the ComboBox frame at rest and under the pointer (top 0x35, bottom
    0x30, fill 0x2D / hover 0x32 in the dark theme). While the box has the
    focus the inner text box of the template adds its own focused frame over
    that one: the fill then reads 0x22 - ControlFillInputActive over the
    ControlFillDefault of the combo, not over the page, which would read 0x1F
    - and the border 0x43 at the top and 0x3F at the sides, the two 1 px
    borders over each other, under the 2 px accent edge. Rest, hover, the
    button states and the focused frame all match Gallery except for the
    corner anti-aliasing of the closed box above (32 to 37 pixels, max 5).
  - Drop down button: 30 x 24 px with a 4 px margin, no fill at rest,
    SubtleFillSecondary (0x3E) under the pointer and SubtleFillTertiary
    (0x3A) while pressed. Its chevron keeps its shape and TextFillSecondary
    while the button is pressed - only the closed box, where the whole
    control is the button, shrinks the glyph.
  - Text: the editable template starts its text 1 px further right than a
    TextBox (the ink of '10' covers x 12..24), which LayoutEdit adds.
  - The list opens under the box instead of over it, and flips above it when
    the screen leaves no room below.
  - Enter and leaving the box submit the text through OnTextSubmitted; a text
    that matches an item selects it.

  USAGE

  Drop the combo box from the CWStudio_Edits palette page on a form (best a
  TCWSFMXFormWinUI, so it follows the theme of the form) and fill Items. In
  code:

    Combo := TCWSFMXComboBox.Create(Self);
    Combo.Parent := Self;
    Combo.Width := 200;
    Combo.Header := 'Colors';
    Combo.PlaceholderText := 'Pick a color';
    Combo.Items.Add('Blue');
    Combo.Items.Add('Green');
    Combo.ItemIndex := 0;
    Combo.OnChange := ColorChanged;

  ItemIndex is the selection (-1 = none, which shows PlaceholderText), Text
  the selected string. OnChange is fired when the selection changes, whether
  from the list, from the keyboard or from code.

  KEYBOARD

  F4, Alt+Down, Space and Enter open the list; Escape closes it without
  changing the selection, Enter takes the item the arrows are on. With the
  list closed, Up and Down move the selection by one item, Home and End go to
  the first and the last one, and a letter selects the next item that starts
  with it.

  Single column of strings, not editable: IsEditable of WinUI (a ComboBox with
  a text box in it) is not implemented. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.TextBox
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.ListPopup.Win{$ENDIF};

const
  { ComboBox_themeresources.xaml and the measurements in the unit header. }
  WinUIComboBoxHeight = WinUIControlHeight;            // ComboBoxThemeMinHeight 32
  WinUIComboBoxPaddingLeft = 11;                       // ComboBoxPadding, measured
  { ComboBoxPadding is asymmetric (5 px over the text, 7 px under it), so the
    text of the box sits 1 px over the middle of the 32 px frame. Measured on
    Gallery: the ink of the text covers the rows 10..20 of the box, while a
    centred text covers 11..21. }
  WinUIComboBoxPaddingTop = 5;
  WinUIComboBoxPaddingBottom = 7;
  WinUIComboBoxChevronSize = WinUIChevronSize;         // DropDownGlyph icon box
  { Distance of the right edge of the icon box from the right edge of the
    frame (measured on Gallery: the 8 ink columns end 16 px before it). }
  WinUIComboBoxChevronMargin = 14;
  { Drop down button of an editable box (IsEditable). Measured on Gallery: its
    fill covers 30 x 24 px, 4 px from the right, the top and the bottom edge of
    the frame, with the chevron in the same place as in a closed box. }
  WinUIComboBoxButtonWidth = 30;
  WinUIComboBoxButtonMargin = 4;
  { The text of an editable box starts 1 px further right than the text of a
    TextBox: measured on Gallery, the ink of '10' covers x 12..24 of a 200 px
    box, the same glyph bitmaps as ours one pixel to the right. }
  WinUIComboBoxEditOffsetX = 1;
  WinUIComboBoxBorderWidth = 1;
  WinUIComboBoxCornerRadius = WinUIControlCornerRadius;
  WinUIComboBoxFontSize = WinUIControlFontSize;
  { SystemFocusVisual, as on a Button. }
  WinUIComboBoxFocusMargin = 3;
  { Design time width of a new combo box. }
  WinUIComboBoxDefaultWidth = 200;

type
  /// <summary>Visual state of the closed box.</summary>
  TCWSFMXComboBoxState = (ccbsNormal, ccbsPointerOver, ccbsPressed, ccbsDisabled);

  /// <summary>TextSubmitted of WinUI: the user typed a text in an editable
  /// box and pressed Enter, or left the box. Set AHandled to keep the text
  /// the code put in the box; otherwise the typed text stays in it.</summary>
  TCWSFMXComboBoxTextSubmittedEvent = procedure(Sender: TObject; const AText: string;
    var AHandled: Boolean) of object;

  /// <summary>WinUI 3 ComboBox: a list of strings in a box that drops the list
  /// down.</summary>
  TCWSFMXComboBox = class(TCWSFMXCustomTextBox)
  private
    FItems: TStrings;
    FItemIndex: Integer;
    FPressed: Boolean;
    FFocusVisual: Boolean;
    // Focus visual kept while the form is inactive (DoDeactivate/DoActivate).
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FFrameBitmap: TBitmap;
    FIsEditable: Boolean;
    { The text the box held when it last took the focus or submitted, so a
      leave only submits a text the user really changed. }
    FSubmittedText: string;
    { True while the selection writes its text into the inner edit: the change
      of the edit is then not a change of the box, which DoSelectionChange
      reports on its own. }
    FSyncingEdit: Boolean;
    FOnTextSubmitted: TCWSFMXComboBoxTextSubmittedEvent;
    {$IFDEF MSWINDOWS}
    FPopup: TCWSFMXListPopupWin;
    procedure PopupSelect(const AIndex: Integer);
    procedure PopupClosed(Sender: TObject);
    {$ENDIF}
    procedure SetIsEditable(const Value: Boolean);
    /// <summary>Puts the text of the selection in the inner edit.</summary>
    procedure UpdateEditText;
    /// <summary>Enter or a lost focus in an editable box: fires
    /// OnTextSubmitted and, unhandled, keeps the typed text.</summary>
    procedure SubmitText;
    procedure ItemsChanged(Sender: TObject);
    procedure SetItems(const Value: TStrings);
    procedure SetItemIndex(const Value: Integer);
    function GetSelectedText: string;
    procedure SetSelectedText(const Value: string);
    /// <summary>Selects the next item that starts with AChar.</summary>
    function SelectByChar(const AChar: Char): Boolean;
    /// <summary>Moves the selection by ADelta items, without wrapping.</summary>
    procedure MoveSelection(const ADelta: Integer);
    function BoxScreenRect: TRect;
  protected
    /// <summary>State the box is painted in.</summary>
    function BoxState: TCWSFMXComboBoxState;
    /// <summary>Icon box of the chevron inside the frame.</summary>
    function ChevronRect: TRectF;
    function DoGetUpdateRect: TRectF; override;
    procedure Paint; override;
    /// <summary>Editable box: the frame of the base (the TextBox one) while it
    /// has the focus, the button frame of the ComboBox otherwise.</summary>
    procedure PaintFrame(const AState: TCWSFMXTextBoxState); override;
    { The drop down button of the editable box is the inner button of the
      base: the same 30 x 24 fill, 4 px from the edges, with the chevron of
      the ComboBox drawn over it. }
    function InnerButtonVisible: Boolean; override;
    function InnerButtonRect: TRectF; override;
    function InnerButtonGlyph: string; override;
    procedure InnerButtonUp(const AInside: Boolean); override;
    procedure LayoutEdit; override;
    procedure PaintBoxFrame(const AState: TCWSFMXComboBoxState);
    procedure PaintBoxText(const AState: TCWSFMXComboBoxState);
    procedure PaintFocusVisual;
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
    /// <summary>The form may stream ItemIndex before Items, so the index is
    /// only kept while loading and clamped against the list here.</summary>
    procedure Loaded; override;
    /// <summary>The selection changed (OnChange).</summary>
    procedure DoSelectionChange; virtual;
    procedure DoChange; override;
    procedure DoChangeTracking; override;
  public
    procedure EditKeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure EditFocusChanged(const AFocused: Boolean); override;
    /// <summary>Opens the drop down list.</summary>
    procedure DropDown;
    /// <summary>Closes the drop down list without changing the selection.</summary>
    procedure CloseUp;
    function IsDroppedDown: Boolean;
    /// <summary>Text of the selected item; setting it selects the item with
    /// that text (and clears the selection when there is none).</summary>
    property Text: string read GetSelectedText write SetSelectedText;




  published
    /// <summary>IsEditable of WinUI: the box holds a text box the user can
    /// type in, with the drop down button on its right. The typed text is
    /// kept as it is; `OnTextSubmitted` is fired when the user presses Enter
    /// or leaves the box.</summary>
    property IsEditable: Boolean read FIsEditable write SetIsEditable default False;
    /// <summary>The strings of the list.</summary>
    property Items: TStrings read FItems write SetItems;
    /// <summary>Index of the selected item, -1 for none (the placeholder is
    /// shown instead).</summary>
    property ItemIndex: Integer read FItemIndex write SetItemIndex default -1;
    { An editable box holds text of its own, so it publishes the properties of
      the inner edit the base keeps public. }
    property MaxLength;
    property ReadOnly;
    property OnChangeTracking;
    /// <summary>The user submitted a typed text (Enter or a lost focus) in an
    /// editable box.</summary>
    property OnTextSubmitted: TCWSFMXComboBoxTextSubmittedEvent read FOnTextSubmitted
      write FOnTextSubmitted;
  end;

implementation

uses
  System.SysUtils, System.Math,
  {$IFDEF MSWINDOWS}Winapi.Windows, FMX.Platform.Win,{$ENDIF}
  FMX.Forms;

{ TCWSFMXComboBox }

constructor TCWSFMXComboBox.Create(AOwner: TComponent);
begin
  inherited;
  FItemIndex := -1;
  FItems := TStringList.Create;
  TStringList(FItems).OnChange := ItemsChanged;
  { The box itself is the tab stop: there is no editable text in it, so the
    inner edit of the base never takes the focus. }
  if Edit <> nil then
  begin
    Edit.Visible := False;
    Edit.CanFocus := False;
    Edit.TabStop := False;
  end;
  CanFocus := True;
  TabStop := True;
  SetBounds(Position.X, Position.Y, WinUIComboBoxDefaultWidth, WinUIComboBoxHeight);
end;

destructor TCWSFMXComboBox.Destroy;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
  begin
    FPopup.OnSelect := nil;
    FPopup.OnClosed := nil;
    FPopup.Close;
    FPopup.Free;
  end;
  {$ENDIF}
  FFrameBitmap.Free;
  FItems.Free;
  inherited;
end;

procedure TCWSFMXComboBox.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

procedure TCWSFMXComboBox.ItemsChanged(Sender: TObject);
begin
  { While the form streams the items in one by one the index of the form is
    not clamped: it belongs to the whole list, which Loaded then checks. }
  if not (csLoading in ComponentState) and (FItemIndex > FItems.Count - 1) then
    FItemIndex := FItems.Count - 1;
  Repaint;
end;

procedure TCWSFMXComboBox.Loaded;
begin
  inherited;
  if FItemIndex < -1 then
    FItemIndex := -1;
  if FItemIndex > FItems.Count - 1 then
    FItemIndex := FItems.Count - 1;
  UpdateEditText;
  Repaint;
end;

procedure TCWSFMXComboBox.SetItemIndex(const Value: Integer);
var
  Index: Integer;
begin
  if csLoading in ComponentState then
  begin
    { Items may still be on their way: Loaded clamps the index. }
    FItemIndex := Value;
    Exit;
  end;
  Index := Value;
  if Index < -1 then
    Index := -1;
  if Index > FItems.Count - 1 then
    Index := FItems.Count - 1;
  if FItemIndex = Index then
    Exit;
  FItemIndex := Index;
  UpdateEditText;
  Repaint;
  DoSelectionChange;
end;

function TCWSFMXComboBox.GetSelectedText: string;
begin
  { An editable box holds a text of its own, which needs to match no item at
    all; a list box shows the selected item. }
  if FIsEditable and (Edit <> nil) then
    Exit(Edit.Text);
  if (FItemIndex >= 0) and (FItemIndex < FItems.Count) then
    Result := FItems[FItemIndex]
  else
    Result := '';
end;

procedure TCWSFMXComboBox.SetSelectedText(const Value: string);
var
  Index: Integer;
begin
  Index := FItems.IndexOf(Value);
  if FIsEditable and (Edit <> nil) then
  begin
    if Index >= 0 then
      ItemIndex := Index
    else
    begin
      ItemIndex := -1;
      Edit.Text := Value;
    end;
    FSubmittedText := Edit.Text;
    Repaint;
    Exit;
  end;
  ItemIndex := Index;
end;

procedure TCWSFMXComboBox.DoSelectionChange;
begin
  DoChange;
end;

procedure TCWSFMXComboBox.DoChange;
begin
  { The text the selection writes into the inner edit is not a change of its
    own: DoSelectionChange fires OnChange for it. }
  if FSyncingEdit then
    Exit;
  inherited;
end;

procedure TCWSFMXComboBox.DoChangeTracking;
begin
  if FSyncingEdit then
    Exit;
  inherited;
end;

procedure TCWSFMXComboBox.MoveSelection(const ADelta: Integer);
var
  Index: Integer;
begin
  if FItems.Count = 0 then
    Exit;
  if FItemIndex < 0 then
    if ADelta > 0 then
      Index := 0
    else
      Index := FItems.Count - 1
  else
    Index := EnsureRange(FItemIndex + ADelta, 0, FItems.Count - 1);
  ItemIndex := Index;
end;

function TCWSFMXComboBox.SelectByChar(const AChar: Char): Boolean;
var
  I, Index: Integer;
  Prefix: string;
begin
  Result := False;
  if (FItems.Count = 0) or (AChar < ' ') then
    Exit;
  Prefix := UpperCase(AChar);
  for I := 1 to FItems.Count do
  begin
    Index := (FItemIndex + I + FItems.Count) mod FItems.Count;
    if UpperCase(Copy(FItems[Index], 1, 1)) = Prefix then
    begin
      ItemIndex := Index;
      Exit(True);
    end;
  end;
end;

function TCWSFMXComboBox.BoxState: TCWSFMXComboBoxState;
begin
  if not Enabled then
    Result := ccbsDisabled
  else if FPressed or IsDroppedDown then
    Result := ccbsPressed
  else if Hover then
    Result := ccbsPointerOver
  else
    Result := ccbsNormal;
end;

function TCWSFMXComboBox.ChevronRect: TRectF;
var
  R: TRectF;
begin
  R := FrameRect;
  Result := TRectF.Create(R.Right - WinUIComboBoxChevronMargin - WinUIComboBoxChevronSize,
    R.Top + Round((R.Height - WinUIComboBoxChevronSize) / 2), R.Right - WinUIComboBoxChevronMargin, 0);
  Result.Bottom := Result.Top + WinUIComboBoxChevronSize;
end;

procedure TCWSFMXComboBox.PaintBoxFrame(const AState: TCWSFMXComboBoxState);
var
  Pal: TCWSFMXPalette;
  R, Inner: TRectF;
  Fill, RingDefault, RingSecondary: TAlphaColor;
  RingMode: TCWSFMXRingMode;
begin
  Pal := Palette;
  case AState of
    ccbsPointerOver: Fill := Pal.ControlFillSecondary;
    ccbsPressed: Fill := Pal.ControlFillTertiary;
    ccbsDisabled: Fill := Pal.ControlFillDisabled;
  else
    if TAlphaColorRec(FillColor).A > 0 then
      Fill := FillColor
    else
      Fill := Pal.ControlFillDefault;
  end;

  RingDefault := Pal.ControlStrokeDefault;
  RingSecondary := TAlphaColors.Null;
  if AState in [ccbsNormal, ccbsPointerOver] then
  begin
    RingSecondary := Pal.ControlStrokeSecondary;
    // The gradient of ControlElevationBorderBrush runs the other way in the
    // two themes (measured on Gallery, as on a Button).
    if Pal.IsDark then
      RingMode := crmTop
    else
      RingMode := crmBottom;
  end
  else
    // ComboBoxBorderBrushPressed / Disabled are a flat ControlStrokeDefault.
    RingMode := crmFlat;

  R := FrameRect;
  if IsPixelAligned(Canvas, Size.Size) and SameValue(R.Top, Round(R.Top), 0.001) then
  begin
    // 100 % scale on whole pixels: the exact WinUI pixels of the button frame.
    DrawPixelElevationChrome(Canvas, FFrameBitmap, R.TopLeft, Round(R.Width), Round(R.Height),
      Fill, RingDefault, RingSecondary, RingMode, False, AbsoluteOpacity);
    Exit;
  end;
  // Other scales: the fill inside the border, the border over it.
  Inner := R;
  Inner.Inflate(-WinUIComboBoxBorderWidth, -WinUIComboBoxBorderWidth);
  DrawRoundRectBorder(Canvas, Inner, TCWSFMXCornerRadii.Uniform(WinUIComboBoxCornerRadius -
    WinUIComboBoxBorderWidth), TRectF.Empty, Fill, TAlphaColors.Null, AbsoluteOpacity);
  if RingMode <> crmNone then
    DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIComboBoxCornerRadius),
      TRectF.Create(WinUIComboBoxBorderWidth, WinUIComboBoxBorderWidth, WinUIComboBoxBorderWidth,
      WinUIComboBoxBorderWidth), TAlphaColors.Null, RingDefault, AbsoluteOpacity);
end;

procedure TCWSFMXComboBox.PaintBoxText(const AState: TCWSFMXComboBoxState);
var
  Pal: TCWSFMXPalette;
  R: TRectF;
  Color, Chevron: TAlphaColor;
  Content: string;
begin
  Pal := Palette;
  R := FrameRect;
  R.Left := R.Left + WinUIComboBoxBorderWidth + WinUIComboBoxPaddingLeft;
  R.Right := ChevronRect.Left;
  { The padding of the template is asymmetric: the text is centred in the box
    minus 5 px on top and 7 px at the bottom, 1 px over the middle. }
  R.Top := R.Top + WinUIComboBoxPaddingTop;
  R.Bottom := R.Bottom - WinUIComboBoxPaddingBottom;

  Content := GetSelectedText;
  if Content <> '' then
  begin
    case AState of
      { Measured on Gallery: the text of a pressed box is TextFillTertiary
        (its peak reads 0x99 over the 0x27 pressed fill, an alpha of 0.53),
        not the Secondary of the rest state (0.77). }
      ccbsPressed: Color := Pal.TextFillTertiary;
      ccbsDisabled: Color := Pal.TextFillDisabled;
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
      ccbsDisabled: Color := Pal.TextFillDisabled;
      ccbsPressed: Color := Pal.TextFillTertiary;
    else
      Color := Pal.TextFillSecondary;
    end;
  end;
  if Content <> '' then
    DrawWinUIText(Canvas, R, Content, WinUITextFontFamily, WinUIComboBoxFontSize,
      TFontWeight.Regular, Color, AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);

  case AState of
    { The chevron keeps TextFillSecondary while the box is pressed - only its
      shape changes (the pressed glyph of DrawWinUIChevronDown). Measured on
      Gallery: 0xA7 over the 0x27 fill, which is Secondary at the coverage of
      the pressed glyph; Tertiary could not reach that value at all. }
    ccbsDisabled: Chevron := Pal.TextFillDisabled;
  else
    Chevron := Pal.TextFillSecondary;
  end;
  DrawWinUIChevronDown(Canvas, ChevronRect, Chevron, AState = ccbsPressed, AbsoluteOpacity);
end;

function TCWSFMXComboBox.DoGetUpdateRect: TRectF;
begin
  // The focus visual lies outside the bounds. FMX widens the rect only while
  // the control is focused, so on exit the ring would stay on the screen.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIComboBoxFocusMargin + 1, WinUIComboBoxFocusMargin + 1);
end;

procedure TCWSFMXComboBox.PaintFocusVisual;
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

function TCWSFMXComboBox.InnerButtonVisible: Boolean;
begin
  // The drop down button belongs to the editable box only.
  Result := FIsEditable;
end;

function TCWSFMXComboBox.InnerButtonRect: TRectF;
var
  R: TRectF;
begin
  if not InnerButtonVisible then
    Exit(TRectF.Empty);
  { Measured on Gallery: the fill of the drop down button covers 30 x 24 px,
    4 px from the right, the top and the bottom edge of the frame - 2 px wider
    than the DeleteButton of a TextBox. }
  R := ContentBand;
  Result := TRectF.Create(R.Right - WinUIComboBoxButtonMargin - WinUIComboBoxButtonWidth,
    R.Top + WinUIComboBoxButtonMargin, R.Right - WinUIComboBoxButtonMargin,
    R.Bottom - WinUIComboBoxButtonMargin);
end;

function TCWSFMXComboBox.InnerButtonGlyph: string;
begin
  // The chevron is painted by DrawWinUIChevronDown, not as a glyph.
  Result := '';
end;

procedure TCWSFMXComboBox.InnerButtonUp(const AInside: Boolean);
begin
  inherited;
  if not AInside then
    Exit;
  {$IFDEF MSWINDOWS}
  // The click that closed the list must not open it again.
  if (FPopup <> nil) and FPopup.JustClosed then
    Exit;
  {$ENDIF}
  if IsDroppedDown then
    CloseUp
  else
    DropDown;
end;

procedure TCWSFMXComboBox.LayoutEdit;
begin
  inherited;
  if FIsEditable and (Edit <> nil) then
    // The text column of the editable template starts 1 px further right.
    Edit.Position.X := Edit.Position.X + WinUIComboBoxEditOffsetX;
end;

procedure TCWSFMXComboBox.PaintFrame(const AState: TCWSFMXTextBoxState);
begin
  { The editable box keeps the frame of the ComboBox at rest and under the
    pointer (measured on Gallery: top 0x35, bottom 0x30, as on a Button).
    While it has the focus the inner text box of the template adds its own
    focused frame over that one: measured on Gallery, the fill reads 0x22
    (ControlFillInputActive over the ControlFillDefault of the combo, not over
    the page, which would read 0x1F) and the border 0x43 at the top and 0x3F
    at the sides - the two 1 px borders over each other - under the 2 px
    accent edge. }
  if not FIsEditable then
    inherited
  else if AState <> ctbsFocused then
    PaintBoxFrame(BoxState)
  else
  begin
    PaintBoxFrame(ccbsNormal);
    inherited;
  end;
end;

procedure TCWSFMXComboBox.EditKeyDown(var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if not FIsEditable or not Enabled then
    Exit;
  FFocusVisual := False;
  case Key of
    vkF4:
      begin
        if IsDroppedDown then
          CloseUp
        else
          DropDown;
        Key := 0;
        KeyChar := #0;
      end;
    vkDown, vkUp:
      begin
        if ssAlt in Shift then
        begin
          if IsDroppedDown then
            CloseUp
          else
            DropDown;
        end
        else if IsDroppedDown then
          Exit   // the open list takes the arrows itself (keyboard hook)
        else
        begin
          if Key = vkDown then
            MoveSelection(1)
          else
            MoveSelection(-1);
          if Edit <> nil then
            Edit.SelectAll;
        end;
        Key := 0;
        KeyChar := #0;
      end;
    vkEscape:
      if IsDroppedDown then
      begin
        CloseUp;
        Key := 0;
        KeyChar := #0;
      end;
    vkReturn:
      begin
        if IsDroppedDown then
          CloseUp;
        SubmitText;
        Key := 0;
        KeyChar := #0;
      end;
  end;
end;

procedure TCWSFMXComboBox.EditFocusChanged(const AFocused: Boolean);
begin
  if AFocused then
  begin
    if Edit <> nil then
      FSubmittedText := Edit.Text;
  end
  else
  begin
    SubmitText;
    CloseUp;
  end;
  inherited;
end;

procedure TCWSFMXComboBox.Paint;
var
  St: TCWSFMXComboBoxState;
  HeaderColor, Chevron: TAlphaColor;
begin
  if FIsEditable then
  begin
    { The base paints the header, the frame (through PaintFrame above), the
      placeholder and the fill of the drop down button; the chevron of the
      ComboBox goes over it. }
    inherited;
    St := BoxState;
    { Measured on Gallery: the chevron of an editable box keeps its shape and
      its TextFillSecondary while the drop down button is pressed - only the
      fill of the button changes. The closed box, where the whole control is
      the button, shrinks the glyph instead. }
    if St = ccbsDisabled then
      Chevron := Palette.TextFillDisabled
    else
      Chevron := Palette.TextFillSecondary;
    DrawWinUIChevronDown(Canvas, ChevronRect, Chevron, False, AbsoluteOpacity);
    Exit;
  end;
  St := BoxState;
  if Header <> '' then
  begin
    if St = ccbsDisabled then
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

procedure TCWSFMXComboBox.FocusOnClick;
begin
  { An editable box puts the caret in its text, like a TextBox; a list box is
    the tab stop itself and its (hidden) edit never takes the focus. }
  if FIsEditable then
    inherited
  else if CanFocus then
    inherited SetFocus;
end;

procedure TCWSFMXComboBox.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  { The focus ring belongs to the keyboard: a click focuses the box without
    it, like a WinUI Button. }
  FFocusVisual := False;
  { In an editable box only the drop down button presses the box; the base
    handles it and the rest of the box belongs to the text. }
  if (Button = TMouseButton.mbLeft) and Enabled and not FIsEditable then
    FPressed := True;
  inherited;
  Repaint;
end;

procedure TCWSFMXComboBox.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasPressed: Boolean;
begin
  WasPressed := FPressed and not FIsEditable;
  FPressed := False;
  inherited;
  if WasPressed and (Button = TMouseButton.mbLeft) and Enabled and
    LocalRect.Contains(TPointF.Create(X, Y)) then
  begin
    {$IFDEF MSWINDOWS}
    // The click that closed the list must not open it again.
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

procedure TCWSFMXComboBox.DoMouseLeave;
begin
  FPressed := False;
  inherited;
end;

procedure TCWSFMXComboBox.DoEnter;
begin
  inherited;
  // Tab shows the focus visual, code only after a key, a click never (the
  // click clears it in MouseDown); the activation coming back: DoActivate.
  // The editable box shows the text box focus instead.
  if not FDeactivated and not FIsEditable then
    FFocusVisual := LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXComboBox.SetIsEditable(const Value: Boolean);
begin
  if FIsEditable = Value then
    Exit;
  FIsEditable := Value;
  CloseUp;
  if Edit <> nil then
  begin
    Edit.Visible := Value;
    Edit.CanFocus := Value;
    Edit.TabStop := Value;
  end;
  { Only one of the two takes the focus: the box itself when it is a list, the
    inner edit when the text can be typed. }
  CanFocus := not Value;
  TabStop := not Value;
  if Value then
    UpdateEditText;
  LayoutEdit;
  Repaint;
end;

procedure TCWSFMXComboBox.UpdateEditText;
var
  S: string;
begin
  if (Edit = nil) or not FIsEditable then
    Exit;
  if (FItemIndex >= 0) and (FItemIndex < FItems.Count) then
    S := FItems[FItemIndex]
  else
    S := '';
  if Edit.Text <> S then
  begin
    FSyncingEdit := True;
    try
      Edit.Text := S;
    finally
      FSyncingEdit := False;
    end;
  end;
  FSubmittedText := Edit.Text;
end;

procedure TCWSFMXComboBox.SubmitText;
var
  Typed: string;
  Handled: Boolean;
  Index: Integer;
begin
  if (Edit = nil) or not FIsEditable then
    Exit;
  Typed := Edit.Text;
  if Typed = FSubmittedText then
    Exit;
  FSubmittedText := Typed;
  { A typed text that is one of the items selects it, as in WinUI. }
  Index := FItems.IndexOf(Typed);
  if Index >= 0 then
    ItemIndex := Index
  else if FItemIndex <> -1 then
  begin
    FItemIndex := -1;
    DoSelectionChange;
  end;
  Handled := False;
  if Assigned(FOnTextSubmitted) then
    FOnTextSubmitted(Self, Typed, Handled);
  { Unhandled, the typed text stays in the box - the handler may have put
    another one in it. }
  if Handled then
    FSubmittedText := Edit.Text;
  Repaint;
end;

procedure TCWSFMXComboBox.DoDeactivate;
begin
  // FMX calls DoExit here (which drops the focus visual) and DoEnter from
  // DoActivate: not a new focus, so the visual comes back as it was.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXComboBox.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXComboBox.DoExit;
begin
  FFocusVisual := False;
  CloseUp;
  inherited;
  Repaint;
end;

procedure TCWSFMXComboBox.EnabledChanged;
begin
  if not Enabled then
  begin
    FPressed := False;
    CloseUp;
  end;
  inherited;
end;

procedure TCWSFMXComboBox.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if not Enabled then
  begin
    inherited;
    Exit;
  end;
  // Every key that reaches the box comes from the keyboard: show the ring.
  FFocusVisual := True;
  case Key of
    vkF4:
      begin
        if IsDroppedDown then
          CloseUp
        else
          DropDown;
        Key := 0;
        Exit;
      end;
    vkDown:
      begin
        if ssAlt in Shift then
          DropDown
        else
          MoveSelection(1);
        Key := 0;
        Exit;
      end;
    vkUp:
      begin
        if ssAlt in Shift then
          DropDown
        else
          MoveSelection(-1);
        Key := 0;
        Exit;
      end;
    vkHome:
      begin
        if FItems.Count > 0 then
          ItemIndex := 0;
        Key := 0;
        Exit;
      end;
    vkEnd:
      begin
        if FItems.Count > 0 then
          ItemIndex := FItems.Count - 1;
        Key := 0;
        Exit;
      end;
    vkSpace, vkReturn:
      begin
        DropDown;
        Key := 0;
        KeyChar := #0;
        Exit;
      end;
  end;
  if (KeyChar >= ' ') and SelectByChar(KeyChar) then
  begin
    KeyChar := #0;
    Exit;
  end;
  inherited;
end;

function TCWSFMXComboBox.IsDroppedDown: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXComboBox.CloseUp;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
    FPopup.Close;
  {$ENDIF}
end;

function TCWSFMXComboBox.BoxScreenRect: TRect;
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Wnd: HWND;
  R: TRectF;
  TopLeft, BottomRight: TPointF;
  Scale: Single;
  P1, P2: TPoint;
{$ENDIF}
begin
  Result := TRect.Empty;
  {$IFDEF MSWINDOWS}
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
  {$ENDIF}
end;

procedure TCWSFMXComboBox.DropDown;
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Wnd: HWND;
  Style: TCWSFMXListPopupStyle;
  Box: TRect;
  Strings: TArray<string>;
  I: Integer;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if not Enabled or (FItems.Count = 0) or not (Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(Root);
  if Form.Handle = nil then
    Exit;
  Wnd := FormToHWND(Form);
  Box := BoxScreenRect;
  if Box.IsEmpty then
    Exit;

  SetLength(Strings, FItems.Count);
  for I := 0 to FItems.Count - 1 do
    Strings[I] := FItems[I];
  Style := TCWSFMXListPopupStyle.FromPalette(Palette);

  if FPopup = nil then
    FPopup := TCWSFMXListPopupWin.Create;
  FPopup.OnSelect := PopupSelect;
  FPopup.OnClosed := PopupClosed;
  { Measured on Gallery: the list of an editable box opens under the box
    instead of over it, the list of a closed box puts the selected item on
    the box. }
  FPopup.Popup(Wnd, Strings, FItemIndex, Style, Box, FIsEditable);
  Repaint;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
procedure TCWSFMXComboBox.PopupSelect(const AIndex: Integer);
begin
  ItemIndex := AIndex;
end;

procedure TCWSFMXComboBox.PopupClosed(Sender: TObject);
begin
  Repaint;
end;
{$ENDIF}

end.
