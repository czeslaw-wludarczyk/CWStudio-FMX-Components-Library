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

unit CWSFMX.WinUI.TextBox;

{ TCWSFMXCustomTextBox and TCWSFMXTextBox - WinUI 3 TextBox for FMX (no
  styles, no Skia).

  TCWSFMXCustomTextBox is the shared base of the WinUI text controls: it paints
  the frame, the header and the placeholder, hosts the inner TEdit and leaves
  one button inside the box on its right to the descendant - the DeleteButton
  of TCWSFMXTextBox here, the RevealButton of TCWSFMXPasswordBox in
  CWSFMX.WinUI.PasswordBox. The published Text and CharCase belong to
  TCWSFMXTextBox, because a PasswordBox publishes its text as Password.

  Follows DefaultTextBoxStyle of microsoft-ui-xaml (controls/dev/CommonStyles/
  TextBox_themeresources.xaml): a Border with ControlCornerRadius 4 and a 1 px
  TextControlElevationBorderBrush, TextControlThemeMinHeight 32, Padding
  10,5,6,6, the 14 px ControlContentThemeFontSize, an optional Header 8 px
  above the box (TextBoxTopHeaderMargin) and the "clear" button of the
  template (DeleteButton: a 30 px column, the 12 px E894 glyph, inner margin
  0,4,4,4, and a fill measured at 28 x 24 px), shown while the box has the
  focus and holds some text.

  Text input itself is an FMX TEdit inside the control (transparent, with its
  own style objects), so the caret, the selection, the clipboard, undo and IME
  are the ones of the platform; everything that is painted - fill, border,
  header, placeholder, clear button - is drawn here from the WinUI tokens.

  Colors come from the palette of the TCWSFMXFormWinUI form (or the system
  theme on other forms):

  - Fill: ControlFillDefault / Secondary (pointer over) / InputActive
    (focused) / Disabled.
  - Border: ControlStrokeDefault on the sides and the top; the bottom edge is
    ControlStrongStrokeDefault (1 px) at rest and the accent (2 px) while the
    box has the focus - TextControlBorderThemeThicknessFocused 1,1,1,2. The
    disabled border is ControlStrokeDefault all round.
  - Text TextFillPrimary, header TextFillPrimary, placeholder
    TextFillSecondary, all TextFillDisabled when disabled.
  - Selection: AccentFillSelectedTextBackground (the base system accent).
  - Clear button: SubtleFillSecondary (pointer over) / Tertiary (pressed), the
    glyph in TextFillSecondary / Tertiary (pressed).

  The style of the inner edit is applied on the first paint, not the moment the
  palette changes: a style applied while the control is off screen - on a tab
  page that has not been shown yet - leaves the edit with no text objects while
  FMX keeps it as styled, so the text would stay invisible until something
  restyled it (seen on the demo pages: the text showed only after switching
  the page a second time).

  USAGE

  Drop the text box from the CWStudio_Edits palette page on a form (best a
  TCWSFMXFormWinUI, so it follows the theme of the form) and set Text or
  PlaceholderText. In code:

    Box := TCWSFMXTextBox.Create(Self);
    Box.Parent := Self;
    Box.Width := 240;
    Box.PlaceholderText := 'Enter your name';
    Box.Header := 'Name';
    Box.OnChangeTracking := NameChanged;

  Header puts a label above the box and makes the control taller by the header
  line and the 8 px gap; an empty Header (the default) leaves the box alone.
  Height always follows that layout, so set only Width.

  ShowClearButton (default True) is the DeleteButton of the WinUI template: it
  appears while the box has the focus and holds text, and a click clears the
  text and keeps the focus. ReadOnly hides it.

  Colors. AccentColor gives this box an accent of its own (the focused bottom
  edge and the selection), TextColor the color of the text and FillColor the
  fill of the box at rest; all are Null by default, which means the WinUI
  token of the palette. The disabled state always keeps the WinUI tokens.

  PIXELS (measured at 100 % scaling against WinUI Gallery, a 32 px box)

  - Frame: the rendered box was diffed against four Gallery captures (dark and
    light, at rest and focused) plus one hovered dark capture. The maximum
    delta over the corners, the side edges and the bottom edge is 3 of 255 on
    at most nine pixels of a state, and everything else is within 2 levels.
  - Text: the ink of 'Hmg' starts at x = 12 (the text origin is x = 11: 1 px
    border + Padding 10) and covers rows 11..23, as on Gallery, and it does
    not move when the focused bottom edge grows to 2 px.
  - Clear button: its hovered and pressed fill covers 28 x 24 px, from 32 px
    to 4 px before the right edge of the frame and 4 px from its top and
    bottom, and the 10 ink columns of the glyph end 11 px before the right
    edge - all as measured on Gallery. The 30 px DeleteButton of the XAML with
    the inner margin 0,4,4,4 would give a 26 px fill starting 30 px from the
    edge, which does not reconcile with the capture, so the painted rect
    follows the measurement. The hovered fill is SubtleFillSecondary and the
    pressed one SubtleFillTertiary, matching Gallery exactly in the dark
    theme. Where the text is clipped once the button is visible is not
    measured; it follows the XAML column (30 px plus border and padding).
  - The disabled state has no Gallery reference yet; its colors come from the
    XAML tokens only.

  Selection: the opaque AccentFillSelectedTextBackground with the selected
  text repainted on it in the Windows HighlightText color (white, as
  TextOnAccentFillSelectedText; black on a light custom accent), see
  SelectedTextColor. FMX itself paints all text in one color.

  Deviations from WinUI: the FMX text layout rounds the glyph advances on
  its own, so a word
  drifts by about 1 px every few characters (in 'Hmg' the 'g' lands one pixel
  left of Gallery), and the caret keeps the FMX line box: 20 px instead of the
  19 px of WinUI, one pixel higher at the top.

  Single line only: the multi-line TextBox (AcceptsReturn) is TCWSFMXMemo in
  CWSFMX.WinUI.Memo, which draws the same frame around an FMX TMemo, and the
  PasswordBox is TCWSFMXPasswordBox. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Edit, FMX.Text.TextEditor,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics;

const
  // TextBox_themeresources.xaml + Common_themeresources.xaml
  WinUITextBoxHeight = WinUIControlHeight;                 // TextControlThemeMinHeight
  WinUITextBoxBorderWidth = 1;                             // TextControlBorderThemeThickness
  { TextControlBorderThemeThicknessFocused 1,1,1,2: the focused bottom edge. }
  WinUITextBoxFocusedBorderWidth = 2;
  WinUITextBoxCornerRadius = WinUIControlCornerRadius;     // ControlCornerRadius
  { Outer arc radius of the rendered border, the same fit as the button: WinUI
    draws the 4 px ControlCornerRadius with anti-aliased corners of a 5.25 px
    arc (4 px on the inner edge of the 1 px border). }
  WinUITextBoxRenderRadius = 5.25;
  // TextControlThemePadding 10,5,6,6
  WinUITextBoxPaddingLeft = 10;
  WinUITextBoxPaddingTop = 5;
  WinUITextBoxPaddingRight = 6;
  WinUITextBoxPaddingBottom = 6;
  { Vertical offset of the inner edit. Measured in a 32 px box: the ink of
    'Hmg' covers rows 11..23 on WinUI Gallery and rows 12..24 without this
    offset. The caret keeps the FMX line box, so it covers rows 5..24 where
    Gallery draws 6..24. Only measured at the 32 px height. }
  WinUITextBoxTextOffsetY = -1;
  WinUITextBoxFontSize = WinUIControlFontSize;             // ControlContentThemeFontSize
  WinUITextBoxTextHeight = WinUITypeBodyLineHeight;        // line box of 14 px text
  WinUITextBoxHeaderGap = 8;                               // TextBoxTopHeaderMargin 0,0,0,8
  WinUITextBoxClearWidth = 30;                             // DeleteButton Width
  WinUITextBoxClearMargin = 4;                             // TextBoxInnerButtonMargin 0,4,4,4
  WinUITextBoxIconFontSize = 12;                           // TextBoxIconFontSize
  WinUITextBoxClearGlyph = #$E894;                         // Clear (Segoe Fluent Icons)
  { Width of the painted button, measured on WinUI Gallery: the hovered and the
    pressed fill of the clear button covers 28 x 24 px and ends 4 px before
    the right, the top and the bottom edge of the frame, so it starts 32 px
    from the right edge. The 30 px DeleteButton of the XAML with the inner
    margin 0,4,4,4 would give 26 px starting at 30 px; the capture wins. }
  WinUITextBoxClearFillWidth = 28;
  { TextControlElevationBorderBrush is a gradient over 2 px from the bottom
    edge: ControlStrongStrokeDefault up to 1 px, ControlStrokeDefault at 2 px.
    The focused brush has both stops at the end, so its 2 px edge is solid. }
  WinUITextBoxElevationHeight = 2;
  { Design time width of a new text box. WinUI leaves the width to the app
    (TextControlThemeMinWidth only keeps the box from collapsing), so this is
    a convenience, not a WinUI token. }
  WinUITextBoxDefaultWidth = 240;

const
  { Coverage tables of the frame, measured on WinUI Gallery at 100 % scale
    from four captures of the same 64 x 32 box (dark / light, at rest and
    with the focus): the shape of the 4 px corner, the area inside the 1 px
    border, and the part of the border that belongs to the bottom edge of
    TextControlElevationBorderBrush. The focused state has tables of its own
    because its bottom border is 2 px. [corner: 0 TL, 1 TR, 2 BL, 3 BR]
    [row from the horizontal edge, column from the vertical one].
    Eight values of the bottom edge tables were corrected by hand afterwards,
    from the diff of the rendered box against the same captures; what is left
    is a maximum delta of 3 of 255 over the whole frame. }
  { Coverage of the 4 px corner of the frame. }
  WinUITextBoxCornerOuter: TCWSFMXCornerTables = (
    (
     (0, 0, 0.439, 0.816, 0.929),
     (0, 0.745, 0.977, 1, 1),
     (0.439, 1, 0.929, 1, 1),
     (0.816, 1, 1, 1, 1),
     (0.929, 1, 1, 1, 1)),
    (
     (0, 0, 0.439, 0.816, 0.929),
     (0, 0.755, 0.977, 0.961, 1),
     (0.439, 1, 1, 1, 1),
     (0.816, 0.961, 1, 1, 1),
     (0.929, 1, 1, 1, 1)),
    (
     (0, 0, 0.439, 0.816, 0.929),
     (0, 0.745, 0.977, 1, 1),
     (0.439, 1, 0.929, 1, 1),
     (0.816, 1, 1, 1, 1),
     (0.929, 1, 1, 1, 1)),
    (
     (0, 0, 0.439, 0.816, 0.929),
     (0, 0.755, 0.977, 0.961, 1),
     (0.439, 1, 1, 1, 1),
     (0.816, 0.961, 1, 1, 1),
     (0.929, 1, 1, 1, 1)));

  { Coverage inside the 1 px border. }
  WinUITextBoxCornerInner: TCWSFMXCornerTables = (
    (
     (0, 0, 0.006, 0.019, 0),
     (0, 0, 0.213, 0.787, 1),
     (0.006, 0.31, 0.929, 1, 1),
     (0.019, 0.787, 1, 1, 1),
     (0, 1, 1, 1, 1)),
    (
     (0, 0, 0.006, 0.019, 0),
     (0, 0.026, 0.213, 0.794, 1),
     (0.006, 0.361, 1, 1, 1),
     (0.019, 0.794, 1, 1, 1),
     (0, 1, 1, 1, 1)),
    (
     (0, 0, 0, 0.034, 0.021),
     (0, 0.018, 0.273, 0.739, 0.991),
     (0.006, 0.362, 0.919, 1, 1),
     (0.019, 0.793, 1, 1, 1),
     (0, 1, 1, 1, 1)),
    (
     (0, 0, 0, 0.034, 0.021),
     (0, 0.023, 0.237, 0.792, 0.991),
     (0.006, 0.316, 1, 1, 1),
     (0.019, 0.84, 1, 1, 1),
     (0, 1, 1, 1, 1)));

  { Part of the border painted in the bottom edge colour. }
  WinUITextBoxCornerEdge: TCWSFMXCornerTables = (
    (
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0)),
    (
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0)),
    (
     (0, 0, 0.433, 0.782, 0.966),
     (0, 0.379, 0.351, 0.087, 0.009),
     (0, 0.01, 0.01, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0)),
    (
     (0, 0, 0.433, 0.782, 0.966),
     (0, 0.368, 0.322, 0.094, 0.009),
     (0, 0, 0, 0, 0),
     (0, 0.011, 0, 0, 0),
     (0, 0, 0, 0, 0)));

  { Inside the border while focused (2 px bottom edge). }
  WinUITextBoxCornerInnerFocus: TCWSFMXCornerTables = (
    (
     (0, 0, 0.006, 0.019, 0),
     (0, 0, 0.213, 0.787, 1),
     (0.006, 0.31, 0.929, 1, 1),
     (0.019, 0.787, 1, 1, 1),
     (0, 1, 1, 1, 1)),
    (
     (0, 0, 0.006, 0.019, 0),
     (0, 0.026, 0.213, 0.794, 1),
     (0.006, 0.361, 1, 1, 1),
     (0.019, 0.794, 1, 1, 1),
     (0, 1, 1, 1, 1)),
    (
     (0, 0, 0, 0, 0.007),
     (0, 0.052, 0.006, 0, 0),
     (0.009, 0, 0.349, 0.776, 1),
     (0, 0.328, 1, 1, 1),
     (0.017, 0.773, 1, 1, 1)),
    (
     (0, 0, 0, 0, 0.007),
     (0, 0, 0.006, 0.01, 0),
     (0.009, 0, 0.33, 0.776, 1),
     (0, 0.336, 1, 1, 1),
     (0.017, 0.773, 1, 1, 1)));

  { The 2 px accent bottom edge in the corner, focused. }
  WinUITextBoxCornerEdgeFocus: TCWSFMXCornerTables = (
    (
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0)),
    (
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0)),
    (
     (0, 0, 0.41, 0.79, 0.970),
     (0, 0.652, 1, 1, 1),
     (0, 0, 0.001, 0, 0),
     (0, 0, 0, 0, 0),
     (0.003, 0, 0, 0, 0)),
    (
     (0, 0, 0.41, 0.79, 0.970),
     (0, 0.630, 1, 1, 1),
     (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0),
     (0.003, 0, 0, 0, 0)));

/// <summary>Paints the selected text of a FMX text editor (the presentation
/// of TEdit and TMemo) again in the Windows HighlightText color
/// (SelectedTextColor of the selection fill); FMX paints all text in one
/// color over the selection.</summary>
procedure PaintSelectedEditorText(const AEditor: TTextEditor; const ACanvas: TCanvas; const ARect: TRectF);
/// <summary>Puts ANewPaint on the content of the editor, keeping its old
/// handler in AOldPaint (a new style sets the old one back).</summary>
procedure HookEditorContent(const AEditor: TTextEditor; var AOldPaint: TOnPaintEvent;
  const ANewPaint: TOnPaintEvent);

type
  TCWSFMXTextBoxState = (ctbsNormal, ctbsPointerOver, ctbsFocused, ctbsDisabled);

  TCWSFMXCustomTextBox = class;

  /// <summary>The TEdit inside a TCWSFMXCustomTextBox: no frame of its own, the
  /// colors of the WinUI palette, and its pointer and focus changes handed to
  /// the text box.</summary>
  TCWSFMXTextBoxEdit = class(TEdit)
  private
    FBox: TCWSFMXCustomTextBox;
    FOldContentPaint: TOnPaintEvent;
    function TextEditor: TTextEditor;
    procedure ContentPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
  protected
    /// <summary>Wraps the content painting of the styled edit in ContentPaint
    /// (again after every new style).</summary>
    procedure Painting; override;
    function GetStyleObject(const Clone: Boolean): TFmxObject; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    function ShowContextMenu(const ScreenPosition: TPointF): Boolean; override;
    property Box: TCWSFMXCustomTextBox read FBox;
  end;

  /// <summary>Shared base of the WinUI 3 text controls: the frame, the header,
  /// the placeholder, the hosted edit and one optional button inside the box
  /// on its right (the DeleteButton of a TextBox, the RevealButton of a
  /// PasswordBox). The button itself comes from the descendant.</summary>
  TCWSFMXCustomTextBox = class(TControl, ICWSFMXPaletteClient)
  private
    FEdit: TCWSFMXTextBoxEdit;
    FHeader: string;
    FAutoSize: Boolean;
    { Color overrides (Null = the WinUI token of the palette). }
    FAccentColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FFillColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    { False when the inner edit still waits for its style: a style applied while
      the control is off screen (a hidden tab page) never reaches the edit. }
    FEditStyleValid: Boolean;
    FHover: Boolean;
    FInnerHover: Boolean;
    FInnerDown: Boolean;
    { The pointer was pressed on the button and the control holds the capture,
      which stays true while it is dragged off the button. }
    FInnerCaptured: Boolean;
    FFrame: TBitmap;    // pixel-exact fill and border, 100 % scale
    FOnChange: TNotifyEvent;
    FOnChangeTracking: TNotifyEvent;
    procedure EditChange(Sender: TObject);
    procedure EditChangeTracking(Sender: TObject);
    function GetText: string;
    procedure SetText(const Value: string);
    function GetPlaceholderText: string;
    procedure SetPlaceholderText(const Value: string);
    function GetReadOnly: Boolean;
    procedure SetReadOnly(const Value: Boolean);
    function GetMaxLength: Integer;
    procedure SetMaxLength(const Value: Integer);
    function GetCharCase: TEditCharCase;
    procedure SetCharCase(const Value: TEditCharCase);
    function GetTextAlign: TTextAlign;
    procedure SetTextAlign(const Value: TTextAlign);
    function GetSelStart: Integer;
    procedure SetSelStart(const Value: Integer);
    function GetSelLength: Integer;
    procedure SetSelLength(const Value: Integer);
    function GetSelText: string;
    procedure SetHeader(const Value: string);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    procedure SetFillColor(const Value: TAlphaColor);
    function GetPalette: TCWSFMXPalette;
    procedure SetInnerButtonState(const AHover, ADown: Boolean);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
/// <summary>Takes the internal parts (Stored = False) into the tab order.</summary>
    function GetTabListClass: TTabListClass; override;
    /// <summary>Height of the header line and its gap (0 without a header).</summary>
    function HeaderHeight: Single;
    /// <summary>Top of the header text line (0 here; the NumberBox header,
    /// a presenter of its own in WinUI, sits 1 px higher).</summary>
    function HeaderTextTop: Single; virtual;
    /// <summary>Gap between the header and the box (TextBoxTopHeaderMargin, 8 here).</summary>
    function HeaderGap: Single; virtual;
    /// <summary>The Border of the WinUI template: the box itself, under the
    /// header.</summary>
    function FrameRect: TRectF;
    /// <summary>The 32 px band of the frame the text and the inner button sit
    /// in: the frame itself at the WinUI height, centered in a taller frame.</summary>
    function ContentBand: TRectF;
    /// <summary>Rect of the button inside the box, the one the fill of the
    /// template button covers (empty while there is no button). A descendant
    /// whose button paints its background inside its 1 px border shrinks this
    /// rect.</summary>
    function InnerButtonRect: TRectF; virtual;
    /// <summary>True while that button is shown. False in this class: a plain
    /// box has no button.</summary>
    function InnerButtonVisible: Boolean; virtual;
    /// <summary>Glyph of that button (Segoe Fluent Icons); empty hides it.</summary>
    function InnerButtonGlyph: string; virtual;
    /// <summary>False keeps the text out of the clipboard: the inner edit then
    /// swallows Ctrl+C, Ctrl+X and Shift+Delete. True here.</summary>
    function TextCopyAllowed: Boolean; virtual;
    /// <summary>The button was pressed with the left button.</summary>
    procedure InnerButtonDown; virtual;
    /// <summary>The press ended; AInside tells whether the pointer was still
    /// over the button, which is what makes it a click.</summary>
    procedure InnerButtonUp(const AInside: Boolean); virtual;
    /// <summary>Fill, border and the color of the bottom edge in AState.</summary>
    procedure FrameColors(const AState: TCWSFMXTextBoxState;
      out AFill, ARing, ARingBottom: TAlphaColor); virtual;
    /// <summary>Puts the inner edit inside the border and the padding.</summary>
    procedure LayoutEdit; virtual;
    /// <summary>Gives the inner edit the colors of the palette.</summary>
    procedure RestyleEdit;
    procedure ApplyEditStyle;
    procedure PaintFrame(const AState: TCWSFMXTextBoxState); virtual;
    procedure PaintPlaceholder(const AState: TCWSFMXTextBoxState); virtual;
    procedure PaintInnerButton(const AState: TCWSFMXTextBoxState);
    procedure Paint; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure EnabledChanged; override;
    procedure DoChange; virtual;
    procedure DoChangeTracking; virtual;
    /// <summary>Where a click on the box puts the keyboard focus: in the inner
    /// edit here, in the control itself for a ComboBox that is not
    /// editable.</summary>
    procedure FocusOnClick; virtual;
    /// <summary>True while the pointer is over the control or its inner
    /// edit.</summary>
    property Hover: Boolean read FHover;
    /// <summary>True while the pointer is held down on the inner button.</summary>
    property InnerDown: Boolean read FInnerDown;
    /// <summary>True while the pointer is over the inner button.</summary>
    property InnerHover: Boolean read FInnerHover;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Called by the inner edit when it takes or loses the focus.</summary>
    procedure EditFocusChanged(const AFocused: Boolean); virtual;
    /// <summary>A key reached the inner edit. A descendant that needs keys of
    /// its own (the editable ComboBox: F4, Alt+Down, Esc, Enter, the arrows)
    /// handles them here and clears Key; the edit then never sees them.</summary>
    procedure EditKeyDown(var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState); virtual;
    /// <summary>A dialog key (Tab, Enter, Esc ...) reached the focused inner
    /// edit. The form asks the focused control before it moves the focus on
    /// Tab and before KeyDown, so a descendant that keeps Tab (a cell editor)
    /// handles it here and clears Key.</summary>
    procedure EditDialogKey(var Key: Word; Shift: TShiftState); virtual;
    /// <summary>Called by the inner edit for every key it gets, before it
    /// handles the key: fires OnKeyDown / OnKeyUp of the box. The keys go to
    /// the inner edit, not to the box, so without this the events of the box
    /// never run (WinUI raises TextBox.KeyDown / KeyUp). A handler that clears
    /// Key and KeyChar keeps the key from the edit.</summary>
    procedure EditKeyDownEvent(var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure EditKeyUpEvent(var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    /// <summary>Called by the inner edit when the pointer enters or leaves it.</summary>
    procedure EditHoverChanged(const AHover: Boolean);
    /// <summary>Height WinUI gives the control: the box and, with a header,
    /// the header line and its 8 px gap.</summary>
    function DesiredHeight: Single;
    /// <summary>Puts the keyboard focus in the text.</summary>
    procedure SetFocus; reintroduce;
    procedure SelectAll;
    procedure Clear;
    /// <summary>Visual state used for painting.</summary>
    function VisualState: TCWSFMXTextBoxState;
    /// <summary>The TEdit that holds the text.</summary>
    property Edit: TCWSFMXTextBoxEdit read FEdit;
    /// <summary>Theme palette used for painting.</summary>
    property Palette: TCWSFMXPalette read GetPalette;
    property SelStart: Integer read GetSelStart write SetSelStart;
    property SelLength: Integer read GetSelLength write SetSelLength;
    property SelText: string read GetSelText;
    { Published by the descendants: a TextBox publishes Text and CharCase, a
      PasswordBox publishes the same text as Password instead, and a ComboBox
      publishes neither - nor the properties of the inner edit below, which
      only a box with editable text has. }
    property Text: string read GetText write SetText;
    property CharCase: TEditCharCase read GetCharCase write SetCharCase;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly default False;
    property MaxLength: Integer read GetMaxLength write SetMaxLength default 0;
    property TextAlign: TTextAlign read GetTextAlign write SetTextAlign
      default TTextAlign.Leading;
    /// <summary>The text changes while it is typed.</summary>
    property OnChangeTracking: TNotifyEvent read FOnChangeTracking write FOnChangeTracking;
  published
    /// <summary>Label above the box (Header of WinUI); empty hides it.</summary>
    property Header: string read FHeader write SetHeader;
    /// <summary>True: the height is fixed to the WinUI box (32 px, plus the
    /// header). False (default): any height, the box fills it below the header
    /// and the text stays centered in it.</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default False;
    /// <summary>Text shown while the box is empty (PlaceholderText).</summary>
    property PlaceholderText: string read GetPlaceholderText write SetPlaceholderText;
    /// <summary>Accent color of this text box only (the focused bottom edge
    /// and the selection); Null (the default) takes the accent of the
    /// form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor
      default TAlphaColors.Null;
    /// <summary>Color of the text; Null (the default) takes TextFillPrimary of
    /// the palette. The disabled state always uses the WinUI token.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor
      default TAlphaColors.Null;
    /// <summary>Fill of the box at rest; Null (the default) takes
    /// ControlFillDefault. The pointer over, focused and disabled fills stay
    /// the WinUI tokens.</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor
      default TAlphaColors.Null;
    /// <summary>The text has changed and the box has lost the focus (for a
    /// ComboBox: the selection changed).</summary>
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property Align;
    property Anchors;
    property Cursor;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default True;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property PopupMenu;
    property Position;
    property ShowHint;
    property Size;
    property TabOrder;
    property Visible;
    property Width;
    property OnClick;
    property OnDblClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnPainting;
    property OnPaint;
    property OnResize;
    property OnResized;
  end;

  /// <summary>WinUI 3 TextBox: the base box plus the DeleteButton of the
  /// template, which clears the text.</summary>
  TCWSFMXTextBox = class(TCWSFMXCustomTextBox)
  private
    FShowClearButton: Boolean;
    FOnClear: TNotifyEvent;
    function GetPassword: Boolean;
    procedure SetPassword(const Value: Boolean);
    procedure SetShowClearButton(const Value: Boolean);
  protected
    /// <summary>True while the DeleteButton of the template is shown: the box
    /// has the focus and holds text, and the button is not turned off.</summary>
    function InnerButtonVisible: Boolean; override;
    function InnerButtonGlyph: string; override;
    /// <summary>A click clears the text and keeps the focus.</summary>
    procedure InnerButtonUp(const AInside: Boolean); override;
    procedure DoClear; virtual;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Text;
    property CharCase;
    property ReadOnly;
    property MaxLength;
    property TextAlign;
    property OnChangeTracking;
    /// <summary>Hides the characters, as a PasswordBox does. A real
    /// TCWSFMXPasswordBox has the reveal button of WinUI as well.</summary>
    property Password: Boolean read GetPassword write SetPassword default False;
    /// <summary>The DeleteButton of the WinUI template: clears the text while
    /// the box has the focus and holds some.</summary>
    property ShowClearButton: Boolean read FShowClearButton write SetShowClearButton
      default True;
    /// <summary>The clear button was clicked.</summary>
    property OnClear: TNotifyEvent read FOnClear write FOnClear;
  end;

implementation

uses
  System.SysUtils, System.Math, FMX.Objects, FMX.Layouts, FMX.Styles.Objects, FMX.Edit.Style.New,
  FMX.Text.LinesLayout, FMX.TextLayout;

{ Selected text }

procedure PaintSelectedEditorText(const AEditor: TTextEditor; const ACanvas: TCanvas; const ARect: TRectF);
var
  Region: TRegion;
  Lines: TLinesLayout;
  Back, Fore, Old: TAlphaColor;
  I, J: Integer;
  State: TCanvasSaveState;
  Layout: TTextLayout;
begin
  if AEditor = nil then
    Exit;
  Region := AEditor.GetVisibleSelectionRegion;
  if Length(Region) = 0 then
    Exit;
  Lines := AEditor.LinesLayout;
  Back := AEditor.SelectionFill.Color;
  Fore := SelectedTextColor(Back or TAlphaColor($FF000000));
  for I := Low(Region) to High(Region) do
  begin
    if (Region[I].Width <= 0) or (Region[I].Height <= 0) then
      Continue;
    State := ACanvas.SaveState;
    try
      // One clip per saved state: the Direct2D canvas pushes a layer for every
      // IntersectClipRect but pops only one when the state is restored, and a
      // second push breaks EndDraw (the whole repainted area stays black).
      ACanvas.IntersectClipRect(TRectF.Intersect(ARect, Region[I]));
      for J := Max(0, Lines.FirstVisibleLineIndex) to Min(Lines.LastVisibleLineIndex, Lines.Count - 1) do
      begin
        Layout := Lines[J].Layout;
        if (Layout = nil) or not Lines[J].Rect.IntersectsWith(Region[I]) then
          Continue;
        // A text layout reads its color when it draws, so the swap costs no new layout.
        Old := Layout.Color;
        Layout.Color := Fore;
        try
          Lines[J].Render(ACanvas);
        finally
          Layout.Color := Old;
        end;
      end;
    finally
      ACanvas.RestoreState(State);
    end;
  end;
end;

procedure HookEditorContent(const AEditor: TTextEditor; var AOldPaint: TOnPaintEvent; const ANewPaint: TOnPaintEvent);
var
  Content: TControl;
begin
  if AEditor = nil then
    Exit;
  Content := AEditor.Content;
  if Content = nil then
    Exit;
  if (TMethod(Content.OnPaint).Code <> TMethod(ANewPaint).Code) or
    (TMethod(Content.OnPaint).Data <> TMethod(ANewPaint).Data) then
  begin
    AOldPaint := Content.OnPaint;
    Content.OnPaint := ANewPaint;
  end;
end;

{ TCWSFMXTextBoxEdit }

function TCWSFMXTextBoxEdit.TextEditor: TTextEditor;
begin
  if Presentation is TStyledEdit then
    Result := TStyledEdit(Presentation).Editor
  else
    Result := nil;
end;

procedure TCWSFMXTextBoxEdit.Painting;
begin
  inherited;
  HookEditorContent(TextEditor, FOldContentPaint, ContentPaint);
end;

procedure TCWSFMXTextBoxEdit.ContentPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
begin
  if Assigned(FOldContentPaint) then
    FOldContentPaint(Sender, Canvas, ARect);
  { FMX paints the whole text in one color over the selection; Windows (and
    WinUI) paints the selected text in the HighlightText color. }
  if IsFocused and (SelLength > 0) then
    PaintSelectedEditorText(TextEditor, Canvas, ARect);
end;

function TCWSFMXTextBoxEdit.GetStyleObject(const Clone: Boolean): TFmxObject;
var
  Root: TLayout;
  ContentArea: TLayout;
  Brush: TBrushObject;
  CaretColor: TColorObject;
  FontObj: TFontObject;
  Pal: TCWSFMXPalette;
  Fore: TAlphaColor;
begin
  if not Clone then
    Exit(inherited GetStyleObject(Clone));
  { A transparent edit: the text box paints the WinUI frame, the placeholder
    and the clear button, so the style carries the text colors only. }
  if FBox <> nil then
    Pal := FBox.Palette
  else
    Pal := FindPalette(Self);
  Fore := Pal.TextFillPrimary;
  if FBox <> nil then
  begin
    if not FBox.Enabled then
      Fore := Pal.TextFillDisabled
    else if TAlphaColorRec(FBox.TextColor).A > 0 then
      Fore := FBox.TextColor;
  end;
  Root := TLayout.Create(nil);
  Root.StyleName := 'CWSFMXTextBoxEditStyle';
  ContentArea := TLayout.Create(Root);
  ContentArea.Parent := Root;
  ContentArea.StyleName := 'content';
  ContentArea.Align := TAlignLayout.Client;
  Brush := TBrushObject.Create(Root);
  Brush.Parent := Root;
  Brush.StyleName := 'foreground';
  Brush.Brush.Kind := TBrushKind.Solid;
  Brush.Brush.Color := Fore;
  Brush := TBrushObject.Create(Root);
  Brush.Parent := Root;
  Brush.StyleName := 'selection';
  Brush.Brush.Kind := TBrushKind.Solid;
  // AccentFillColorSelectedTextBackground: the base system accent.
  Brush.Brush.Color := Pal.Accent.Base;
  CaretColor := TColorObject.Create(Root);
  CaretColor.Parent := Root;
  CaretColor.StyleName := 'caretcolor';
  CaretColor.Color := Fore;
  FontObj := TFontObject.Create(Root);
  FontObj.Parent := Root;
  FontObj.StyleName := 'font';
  FontObj.Font.Family := WinUITextFontFamily;
  FontObj.Font.Size := WinUITextBoxFontSize;
  Result := Root;
end;

procedure TCWSFMXTextBoxEdit.KeyDown(var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if FBox <> nil then
  begin
    FBox.EditKeyDownEvent(Key, KeyChar, Shift);
    if (Key = 0) and (KeyChar = #0) then
      Exit;
    FBox.EditKeyDown(Key, KeyChar, Shift);
    if (Key = 0) and (KeyChar = #0) then
      Exit;
  end;
  { A box that keeps its text out of the clipboard (a password box) swallows
    the copy and cut shortcuts, because FMX.Edit only blocks them while the
    edit itself is masked - and it is not while the password is revealed. }
  if (FBox <> nil) and not FBox.TextCopyAllowed and
     (((ssCtrl in Shift) and ((Key = vkC) or (Key = vkX) or (Key = vkInsert))) or
      ((ssShift in Shift) and (Key = vkDelete))) then
  begin
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXTextBoxEdit.KeyUp(var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if FBox <> nil then
  begin
    FBox.EditKeyUpEvent(Key, KeyChar, Shift);
    if (Key = 0) and (KeyChar = #0) then
      Exit;
  end;
  inherited;
end;

procedure TCWSFMXTextBoxEdit.DialogKey(var Key: Word; Shift: TShiftState);
begin
  if FBox <> nil then
  begin
    FBox.EditDialogKey(Key, Shift);
    if Key = 0 then
      Exit;
  end;
  inherited;
end;

procedure TCWSFMXTextBoxEdit.DoEnter;
begin
  inherited;
  if FBox <> nil then
    FBox.EditFocusChanged(True);
end;

function TCWSFMXTextBoxEdit.ShowContextMenu(const ScreenPosition: TPointF): Boolean;
begin
  Result := inherited;
  { FMX sends no release for the right click that opened the menu: the pointer
    stays captured and the next click in the window would come here. }
  if Result and (Root <> nil) then
    Root.SetCaptured(nil);
end;

procedure TCWSFMXTextBoxEdit.DoExit;
begin
  inherited;
  if FBox <> nil then
    FBox.EditFocusChanged(False);
end;

procedure TCWSFMXTextBoxEdit.DoMouseEnter;
begin
  inherited;
  if FBox <> nil then
    FBox.EditHoverChanged(True);
end;

procedure TCWSFMXTextBoxEdit.DoMouseLeave;
begin
  inherited;
  if FBox <> nil then
    FBox.EditHoverChanged(False);
end;

{ TCWSFMXCustomTextBox }

constructor TCWSFMXCustomTextBox.Create(AOwner: TComponent);
begin
  inherited;
  FAccentColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  FFillColor := TAlphaColors.Null;
  CanFocus := False;   // the inner edit is the tab stop
  TabStop := False;
  AutoCapture := True;
  HitTest := True;
  FEdit := TCWSFMXTextBoxEdit.Create(Self);
  FEdit.FBox := Self;
  FEdit.Stored := False;
  FEdit.Locked := True;
  FEdit.Parent := Self;
  FEdit.OnChange := EditChange;
  FEdit.OnChangeTracking := EditChangeTracking;
  SetBounds(Position.X, Position.Y, WinUITextBoxDefaultWidth, WinUITextBoxHeight);
  LayoutEdit;
end;

destructor TCWSFMXCustomTextBox.Destroy;
begin
  FFrame.Free;
  inherited;
end;

function TCWSFMXCustomTextBox.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    // AccentColor replaces the accent of the form for this control alone.
    if TAlphaColorRec(FAccentColor).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark,
        TCWSFMXAccentColors.FromColor(FAccentColor));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXCustomTextBox.PaletteChanged;
begin
  FPaletteValid := False;
  RestyleEdit;
  Repaint;
end;

procedure TCWSFMXCustomTextBox.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
  RestyleEdit;
end;

procedure TCWSFMXCustomTextBox.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
  RestyleEdit;
end;

procedure TCWSFMXCustomTextBox.Loaded;
begin
  inherited;
  FPaletteValid := False;
  if FAutoSize then
    Height := DesiredHeight;
  LayoutEdit;
  RestyleEdit;
end;

procedure TCWSFMXCustomTextBox.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    if FAutoSize and not (csLoading in ComponentState) then
      Height := DesiredHeight;
    LayoutEdit;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTextBox.RestyleEdit;
begin
  if FEdit = nil then
    Exit;
  FEditStyleValid := False;
  { A style applied while the control is not on screen - on a tab page that has
    not been shown yet - leaves the edit with no text objects, and FMX keeps it
    as styled, so the text stays invisible until something restyles it. Wait
    for the first paint instead. }
  if not ParentedVisible then
    Exit;
  ApplyEditStyle;
end;

procedure TCWSFMXCustomTextBox.ApplyEditStyle;
begin
  if FEdit = nil then
    Exit;
  FEditStyleValid := True;
  FEdit.NeedStyleLookup;
  FEdit.ApplyStyleLookup;
end;

function TCWSFMXCustomTextBox.HeaderHeight: Single;
begin
  if FHeader = '' then
    Result := 0
  else
    Result := WinUITextBoxTextHeight + HeaderGap;
end;

function TCWSFMXCustomTextBox.DesiredHeight: Single;
begin
  Result := HeaderHeight + WinUITextBoxHeight;
end;

function TCWSFMXCustomTextBox.FrameRect: TRectF;
begin
  Result := TRectF.Create(0, HeaderHeight, Width, Height);
  if FAutoSize and (Result.Height > WinUITextBoxHeight) then
    Result.Bottom := Result.Top + WinUITextBoxHeight;
end;

function TCWSFMXCustomTextBox.HeaderGap: Single;
begin
  Result := WinUITextBoxHeaderGap;
end;

function TCWSFMXCustomTextBox.HeaderTextTop: Single;
begin
  Result := 0;
end;

function TCWSFMXCustomTextBox.ContentBand: TRectF;
begin
  Result := FrameRect;
  if Result.Height > WinUITextBoxHeight then
  begin
    Result.Top := Result.Top + Round((Result.Height - WinUITextBoxHeight) / 2);
    Result.Bottom := Result.Top + WinUITextBoxHeight;
  end;
end;

function TCWSFMXCustomTextBox.InnerButtonVisible: Boolean;
begin
  Result := False;
end;

function TCWSFMXCustomTextBox.InnerButtonGlyph: string;
begin
  Result := '';
end;

function TCWSFMXCustomTextBox.TextCopyAllowed: Boolean;
begin
  Result := True;
end;

procedure TCWSFMXCustomTextBox.InnerButtonDown;
begin
end;

procedure TCWSFMXCustomTextBox.InnerButtonUp(const AInside: Boolean);
begin
end;

function TCWSFMXCustomTextBox.InnerButtonRect: TRectF;
var
  R: TRectF;
begin
  if not InnerButtonVisible then
    Exit(TRectF.Empty);
  R := ContentBand;
  { DeleteButton: the second column of the template grid, with the inner margin
    0,4,4,4 of ButtonLayoutGrid. The painted rect was measured on WinUI
    Gallery (28 x 24 px, 4 px from the right, the top and the bottom edge of
    the frame); the 30 px of the XAML is the width of the column, not of the
    fill. }
  Result := TRectF.Create(R.Right - WinUITextBoxClearMargin - WinUITextBoxClearFillWidth,
    R.Top + WinUITextBoxClearMargin,
    R.Right - WinUITextBoxClearMargin,
    R.Bottom - WinUITextBoxClearMargin);
end;

procedure TCWSFMXCustomTextBox.LayoutEdit;
var
  R: TRectF;
begin
  if FEdit = nil then
    Exit;
  R := ContentBand;
  R.Inflate(-WinUITextBoxBorderWidth, -WinUITextBoxBorderWidth);
  { The ContentElement of the template carries Padding 10,5,6,6; the text is
    centred in the line box, so the edit keeps the full inner height and the
    horizontal padding only. The focused 2 px bottom edge must not move the
    text, so this layout never follows the border of the state. }
  R.Left := R.Left + WinUITextBoxPaddingLeft;
  R.Right := R.Right - WinUITextBoxPaddingRight;
  if InnerButtonVisible then
    { The text column of the template ends where the 30 px button column
      starts, and keeps the border margin and the right padding. }
    R.Right := FrameRect.Right - WinUITextBoxClearWidth -
      WinUITextBoxBorderWidth - WinUITextBoxPaddingRight;
  if R.Right < R.Left then
    R.Right := R.Left;
  FEdit.SetBounds(R.Left, R.Top + WinUITextBoxTextOffsetY, R.Width, R.Height);
end;

procedure TCWSFMXCustomTextBox.Resize;
begin
  inherited;
  LayoutEdit;
  Repaint;
end;

function TCWSFMXCustomTextBox.VisualState: TCWSFMXTextBoxState;
begin
  if not Enabled then
    Result := ctbsDisabled
  else if (FEdit <> nil) and FEdit.IsFocused then
    Result := ctbsFocused
  else if FHover then
    Result := ctbsPointerOver
  else
    Result := ctbsNormal;
end;

procedure TCWSFMXCustomTextBox.FrameColors(const AState: TCWSFMXTextBoxState;
  out AFill, ARing, ARingBottom: TAlphaColor);
var
  Pal: TCWSFMXPalette;
begin
  Pal := Palette;
  case AState of
    ctbsPointerOver: AFill := Pal.ControlFillSecondary;
    ctbsFocused: AFill := Pal.ControlFillInputActive;
    ctbsDisabled: AFill := Pal.ControlFillDisabled;
  else
    if TAlphaColorRec(FFillColor).A > 0 then
      AFill := FFillColor
    else
      AFill := Pal.ControlFillDefault;
  end;
  ARing := Pal.ControlStrokeDefault;
  case AState of
    // TextControlBorderBrushDisabled is a flat ControlStrokeColorDefault.
    ctbsDisabled: ARingBottom := Pal.ControlStrokeDefault;
    ctbsFocused: ARingBottom := Pal.AccentFillDefault;
  else
    ARingBottom := Pal.ControlStrongStrokeDefault;
  end;
end;

procedure TCWSFMXCustomTextBox.PaintFrame(const AState: TCWSFMXTextBoxState);
var
  R, Inner: TRectF;
  Fill, Ring, RingBottom: TAlphaColor;
  Thickness: Single;
  Radii: TCWSFMXCornerRadii;
  SaveState: TCanvasSaveState;
  Path: TPathData;
begin
  FrameColors(AState, Fill, Ring, RingBottom);
  if AState = ctbsFocused then
    Thickness := WinUITextBoxFocusedBorderWidth
  else
    Thickness := WinUITextBoxBorderWidth;
  R := FrameRect;
  if IsPixelAligned(Canvas, Size.Size) and SameValue(R.Top, Round(R.Top), 0.001) then
  begin
    // 100 % scale on whole pixels: the exact WinUI pixels.
    if AState = ctbsFocused then
      DrawPixelChrome(Canvas, FFrame, R.TopLeft, Round(R.Width), Round(R.Height),
        Fill, Ring, RingBottom, WinUITextBoxFocusedBorderWidth, WinUITextBoxCornerOuter,
        WinUITextBoxCornerInnerFocus, WinUITextBoxCornerEdgeFocus, AbsoluteOpacity)
    else
      DrawPixelChrome(Canvas, FFrame, R.TopLeft, Round(R.Width), Round(R.Height),
        Fill, Ring, RingBottom, WinUITextBoxBorderWidth, WinUITextBoxCornerOuter,
        WinUITextBoxCornerInner, WinUITextBoxCornerEdge, AbsoluteOpacity);
    Exit;
  end;
  { Other scales: the fill inside the border (BackgroundSizing
    InnerBorderEdge), the border over it, and the bottom edge of the elevation
    border clipped to the rounded shape. }
  Radii := TCWSFMXCornerRadii.Uniform(WinUITextBoxRenderRadius);
  Inner := R;
  Inner.Inflate(-WinUITextBoxBorderWidth, -WinUITextBoxBorderWidth);
  DrawRoundRectBorder(Canvas, Inner, TCWSFMXCornerRadii.Uniform(WinUITextBoxRenderRadius -
    WinUITextBoxBorderWidth), TRectF.Empty, Fill, TAlphaColors.Null, AbsoluteOpacity);
  DrawRoundRectBorder(Canvas, R, Radii, TRectF.Create(WinUITextBoxBorderWidth,
    WinUITextBoxBorderWidth, WinUITextBoxBorderWidth, WinUITextBoxBorderWidth),
    TAlphaColors.Null, Ring, AbsoluteOpacity);
  SaveState := Canvas.SaveState;
  Path := TPathData.Create;
  try
    AddRoundRect(Path, R, Radii);
    Canvas.IntersectClipRect(TRectF.Create(R.Left, R.Bottom - Thickness, R.Right, R.Bottom));
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := RingBottom;
    Canvas.FillPath(Path, AbsoluteOpacity);
  finally
    Path.Free;
    Canvas.RestoreState(SaveState);
  end;
end;

procedure TCWSFMXCustomTextBox.PaintPlaceholder(const AState: TCWSFMXTextBoxState);
var
  Color: TAlphaColor;
begin
  if (FEdit = nil) or (FEdit.Text <> '') or (FEdit.TextPrompt = '') then
    Exit;
  if AState = ctbsDisabled then
    Color := Palette.TextFillDisabled
  else
    Color := Palette.TextFillSecondary;
  DrawWinUIText(Canvas, FEdit.BoundsRect, FEdit.TextPrompt, WinUITextFontFamily,
    WinUITextBoxFontSize, TFontWeight.Regular, Color, AbsoluteOpacity,
    FEdit.TextSettings.HorzAlign, TTextAlign.Center);
end;

procedure TCWSFMXCustomTextBox.PaintInnerButton(const AState: TCWSFMXTextBoxState);
var
  R: TRectF;
  Back, Glyph: TAlphaColor;
  Pal: TCWSFMXPalette;
begin
  R := InnerButtonRect;
  if R.IsEmpty then
    Exit;
  Pal := Palette;
  Back := TAlphaColors.Null;
  Glyph := Pal.TextFillSecondary;
  if FInnerDown then
  begin
    Back := Pal.SubtleFillTertiary;
    Glyph := Pal.TextFillTertiary;
  end
  else if FInnerHover then
    Back := Pal.SubtleFillSecondary;
  if TAlphaColorRec(Back).A > 0 then
    FillRoundRect(Canvas, R, WinUITextBoxCornerRadius, Back, AbsoluteOpacity);
  if InnerButtonGlyph <> '' then
    DrawWinUIText(Canvas, R, InnerButtonGlyph, WinUISymbolFontFamily,
      WinUITextBoxIconFontSize, TFontWeight.Regular, Glyph, AbsoluteOpacity,
      TTextAlign.Center, TTextAlign.Center);
end;

procedure TCWSFMXCustomTextBox.Paint;
var
  St: TCWSFMXTextBoxState;
  HeaderColor: TAlphaColor;
begin
  if not FEditStyleValid then
    ApplyEditStyle;
  St := VisualState;
  if FHeader <> '' then
  begin
    if St = ctbsDisabled then
      HeaderColor := Palette.TextFillDisabled
    else
      HeaderColor := Palette.TextFillPrimary;
    DrawWinUIText(Canvas, TRectF.Create(0, HeaderTextTop, Width, HeaderTextTop + WinUITextBoxTextHeight), FHeader,
      WinUITextFontFamily, WinUITextBoxFontSize, TFontWeight.Regular, HeaderColor,
      AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
  end;
  PaintFrame(St);
  PaintPlaceholder(St);
  PaintInnerButton(St);
end;

procedure TCWSFMXCustomTextBox.EditFocusChanged(const AFocused: Boolean);
begin
  LayoutEdit;
  Repaint;
end;

procedure TCWSFMXCustomTextBox.EditKeyDown(var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  // Nothing here: a plain text box leaves every key to its edit.
end;

procedure TCWSFMXCustomTextBox.EditDialogKey(var Key: Word; Shift: TShiftState);
begin
  // Nothing here: the form handles the dialog keys of a plain text box.
end;

procedure TCWSFMXCustomTextBox.EditKeyDownEvent(var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Assigned(OnKeyDown) then
    OnKeyDown(Self, Key, KeyChar, Shift);
end;

procedure TCWSFMXCustomTextBox.EditKeyUpEvent(var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Assigned(OnKeyUp) then
    OnKeyUp(Self, Key, KeyChar, Shift);
end;

procedure TCWSFMXCustomTextBox.EditHoverChanged(const AHover: Boolean);
begin
  if FHover = AHover then
    Exit;
  FHover := AHover;
  Repaint;
end;

procedure TCWSFMXCustomTextBox.SetInnerButtonState(const AHover, ADown: Boolean);
begin
  if (FInnerHover = AHover) and (FInnerDown = ADown) then
    Exit;
  FInnerHover := AHover;
  FInnerDown := ADown;
  Repaint;
end;

procedure TCWSFMXCustomTextBox.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if (Button = TMouseButton.mbLeft) and InnerButtonRect.Contains(TPointF.Create(X, Y)) then
  begin
    FInnerCaptured := True;
    SetInnerButtonState(True, True);
    InnerButtonDown;
    Exit;
  end;
  // A click on the border or the padding puts the caret in the text.
  if (Button = TMouseButton.mbLeft) and Enabled then
    FocusOnClick;
end;

procedure TCWSFMXCustomTextBox.FocusOnClick;
begin
  if FEdit <> nil then
    FEdit.SetFocus;
end;

procedure TCWSFMXCustomTextBox.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Over: Boolean;
begin
  inherited;
  Over := InnerButtonRect.Contains(TPointF.Create(X, Y));
  if FInnerCaptured then
  begin
    { Dragged off the pressed button and back on it, as in WinUI: the button
      lets go and takes the press again, so a peek ends and starts again. }
    if Over <> FInnerDown then
    begin
      SetInnerButtonState(Over, Over);
      if Over then
        InnerButtonDown
      else
        InnerButtonUp(False);
    end;
  end
  else
    SetInnerButtonState(Over, False);
  if not FHover then
  begin
    FHover := True;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTextBox.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasCaptured, Inside: Boolean;
begin
  Inside := InnerButtonRect.Contains(TPointF.Create(X, Y));
  WasCaptured := FInnerCaptured;
  FInnerCaptured := False;
  SetInnerButtonState(Inside, False);
  { The press always ends here, even when it was dragged off the button: only
    a release over the button counts as a click. }
  if WasCaptured and (Button = TMouseButton.mbLeft) then
    InnerButtonUp(Inside);
  inherited;
end;

procedure TCWSFMXCustomTextBox.DoMouseEnter;
begin
  inherited;
  FHover := True;
  Repaint;
end;

procedure TCWSFMXCustomTextBox.DoMouseLeave;
var
  WasCaptured: Boolean;
begin
  inherited;
  FHover := False;
  WasCaptured := FInnerCaptured or FInnerDown;
  FInnerCaptured := False;
  SetInnerButtonState(False, False);
  if WasCaptured then
    InnerButtonUp(False);
  Repaint;
end;

procedure TCWSFMXCustomTextBox.EnabledChanged;
begin
  inherited;
  if FEdit <> nil then
    FEdit.Enabled := Enabled;
  RestyleEdit;
  LayoutEdit;
  Repaint;
end;

procedure TCWSFMXCustomTextBox.SetFocus;
begin
  if FEdit <> nil then
    FEdit.SetFocus;
end;

procedure TCWSFMXCustomTextBox.SelectAll;
begin
  if FEdit <> nil then
    FEdit.SelectAll;
end;

procedure TCWSFMXCustomTextBox.Clear;
begin
  if FEdit <> nil then
    FEdit.Text := '';
end;

procedure TCWSFMXCustomTextBox.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSFMXCustomTextBox.DoChangeTracking;
begin
  if Assigned(FOnChangeTracking) then
    FOnChangeTracking(Self);
end;

procedure TCWSFMXCustomTextBox.EditChange(Sender: TObject);
begin
  DoChange;
end;

procedure TCWSFMXCustomTextBox.EditChangeTracking(Sender: TObject);
begin
  LayoutEdit;
  Repaint;
  DoChangeTracking;
end;

{ Published properties that live in the inner edit }

function TCWSFMXCustomTextBox.GetText: string;
begin
  if FEdit <> nil then
    Result := FEdit.Text
  else
    Result := '';
end;

procedure TCWSFMXCustomTextBox.SetText(const Value: string);
begin
  if FEdit <> nil then
    FEdit.Text := Value;
end;

function TCWSFMXCustomTextBox.GetPlaceholderText: string;
begin
  if FEdit <> nil then
    Result := FEdit.TextPrompt
  else
    Result := '';
end;

procedure TCWSFMXCustomTextBox.SetPlaceholderText(const Value: string);
begin
  if (FEdit <> nil) and (FEdit.TextPrompt <> Value) then
  begin
    // The text box paints the placeholder itself, so the edit only stores it.
    FEdit.TextPrompt := Value;
    Repaint;
  end;
end;

function TCWSFMXCustomTextBox.GetReadOnly: Boolean;
begin
  Result := (FEdit <> nil) and FEdit.ReadOnly;
end;

procedure TCWSFMXCustomTextBox.SetReadOnly(const Value: Boolean);
begin
  if (FEdit <> nil) and (FEdit.ReadOnly <> Value) then
  begin
    FEdit.ReadOnly := Value;
    LayoutEdit;
    Repaint;
  end;
end;

function TCWSFMXCustomTextBox.GetMaxLength: Integer;
begin
  if FEdit <> nil then
    Result := FEdit.MaxLength
  else
    Result := 0;
end;

procedure TCWSFMXCustomTextBox.SetMaxLength(const Value: Integer);
begin
  if FEdit <> nil then
    FEdit.MaxLength := Value;
end;

function TCWSFMXCustomTextBox.GetCharCase: TEditCharCase;
begin
  if FEdit <> nil then
    Result := FEdit.CharCase
  else
    Result := TEditCharCase.ecNormal;
end;

procedure TCWSFMXCustomTextBox.SetCharCase(const Value: TEditCharCase);
begin
  if FEdit <> nil then
    FEdit.CharCase := Value;
end;

function TCWSFMXCustomTextBox.GetTextAlign: TTextAlign;
begin
  if FEdit <> nil then
    Result := FEdit.TextSettings.HorzAlign
  else
    Result := TTextAlign.Leading;
end;

procedure TCWSFMXCustomTextBox.SetTextAlign(const Value: TTextAlign);
begin
  if (FEdit <> nil) and (FEdit.TextSettings.HorzAlign <> Value) then
  begin
    FEdit.TextSettings.HorzAlign := Value;
    Repaint;
  end;
end;

function TCWSFMXCustomTextBox.GetSelStart: Integer;
begin
  if FEdit <> nil then
    Result := FEdit.SelStart
  else
    Result := 0;
end;

procedure TCWSFMXCustomTextBox.SetSelStart(const Value: Integer);
begin
  if FEdit <> nil then
    FEdit.SelStart := Value;
end;

function TCWSFMXCustomTextBox.GetSelLength: Integer;
begin
  if FEdit <> nil then
    Result := FEdit.SelLength
  else
    Result := 0;
end;

procedure TCWSFMXCustomTextBox.SetSelLength(const Value: Integer);
begin
  if FEdit <> nil then
    FEdit.SelLength := Value;
end;

function TCWSFMXCustomTextBox.GetSelText: string;
begin
  if FEdit <> nil then
    Result := FEdit.SelText
  else
    Result := '';
end;

procedure TCWSFMXCustomTextBox.SetHeader(const Value: string);
var
  OldHeader: Single;
begin
  if FHeader = Value then
    Exit;
  OldHeader := HeaderHeight;
  FHeader := Value;
  if FAutoSize then
    Height := DesiredHeight
  else if not (csLoading in ComponentState) then
    // The box keeps its height: the control grows / shrinks by the header.
    Height := Height + HeaderHeight - OldHeader;
  LayoutEdit;
  Repaint;
end;

procedure TCWSFMXCustomTextBox.SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
begin
  if AField = Value then
    Exit;
  AField := Value;
  FPaletteValid := False;
  RestyleEdit;
  Repaint;
end;

procedure TCWSFMXCustomTextBox.SetAccentColor(const Value: TAlphaColor);
begin
  SetColorOverride(FAccentColor, Value);
end;

procedure TCWSFMXCustomTextBox.SetTextColor(const Value: TAlphaColor);
begin
  SetColorOverride(FTextColor, Value);
end;

procedure TCWSFMXCustomTextBox.SetFillColor(const Value: TAlphaColor);
begin
  SetColorOverride(FFillColor, Value);
end;

{ TCWSFMXTextBox }

constructor TCWSFMXTextBox.Create(AOwner: TComponent);
begin
  inherited;
  FShowClearButton := True;
end;

function TCWSFMXTextBox.InnerButtonVisible: Boolean;
begin
  Result := FShowClearButton and Enabled and not ReadOnly and (Text <> '') and
    (Edit <> nil) and Edit.IsFocused;
end;

function TCWSFMXTextBox.InnerButtonGlyph: string;
begin
  Result := WinUITextBoxClearGlyph;
end;

procedure TCWSFMXTextBox.InnerButtonUp(const AInside: Boolean);
begin
  if not AInside then
    Exit;
  Clear;
  SetFocus;
  DoClear;
end;

procedure TCWSFMXTextBox.DoClear;
begin
  if Assigned(FOnClear) then
    FOnClear(Self);
end;

function TCWSFMXTextBox.GetPassword: Boolean;
begin
  Result := (Edit <> nil) and Edit.Password;
end;

procedure TCWSFMXTextBox.SetPassword(const Value: Boolean);
begin
  if Edit <> nil then
    Edit.Password := Value;
end;

procedure TCWSFMXTextBox.SetShowClearButton(const Value: Boolean);
begin
  if FShowClearButton = Value then
    Exit;
  FShowClearButton := Value;
  LayoutEdit;
  Repaint;
end;


{ TCWSFMXCustomTextBox tab order }

function TCWSFMXCustomTextBox.GetTabListClass: TTabListClass;
begin
  Result := TCWSFMXPartsTabList;
end;

end.
