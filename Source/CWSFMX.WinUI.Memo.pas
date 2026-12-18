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

unit CWSFMX.WinUI.Memo;

{ TCWSFMXMemo - the multi-line WinUI 3 TextBox (AcceptsReturn="True") for FMX
  (no styles, no Skia).

  WinUI has no control of its own for multi-line text: it is the TextBox of
  DefaultTextBoxStyle with AcceptsReturn and, usually, TextWrapping="Wrap".
  The single-line TCWSFMXTextBox hosts an FMX TEdit, which cannot hold more
  than one line, so the multi-line box is this separate control around an FMX
  TMemo, named after the Delphi pair TEdit / TMemo.

  The frame is the one of TCWSFMXTextBox, drawn from the same tokens and the
  same corner tables (CWSFMX.WinUI.TextBox): a 1 px TextControlElevationBorder
  with ControlCornerRadius 4, the strong bottom edge at rest and the 2 px
  accent edge while focused, Padding 10,5,6,6, the 14 px body font and an
  optional Header 8 px above the box. Unlike the single-line box the frame
  takes the whole height of the control below the header, and the text starts
  at the top. WinUI hides the DeleteButton ("clear") of the template while
  AcceptsReturn is set, so this box has no inner button.

  Text input is an FMX TMemo inside the control (transparent, with its own
  style objects and no scroll bars of its own), so the caret, the selection,
  undo, the clipboard and IME are the ones of the platform. The scroll bars
  are the WinUI bars of TCWSFMXScrollBox (TCWSFMXScrollBar, through
  ICWSFMXScrollBarHost), drawn over the text inside the border: a 2 px
  indicator while the pointer is over the box or the text scrolls, hidden 2 s
  later, expanded with the track and the arrows when the pointer rests on it.
  The mouse wheel scrolls smoothly by max(48, 15 % of the viewport) per notch,
  as the ScrollViewer of the template does.

  Colors come from the palette of the TCWSFMXFormWinUI form (or the system
  theme on other forms), exactly as for TCWSFMXTextBox: ControlFillDefault /
  Secondary / InputActive / Disabled, ControlStrokeDefault with the bottom edge
  ControlStrongStrokeDefault or the accent, TextFillPrimary / Secondary
  (placeholder) / Disabled, selection AccentFillSelectedTextBackground.

  USAGE

  Drop the memo from the CWStudio_Edits palette page on a form and size it; in
  code:

    Notes := TCWSFMXMemo.Create(Self);
    Notes.Parent := Self;
    Notes.SetBounds(16, 16, 320, 120);
    Notes.Header := 'Notes';
    Notes.PlaceholderText := 'Type a few lines';
    Notes.Lines.Add('First line');

  Enter starts a new line (a default button of the form does not take it) and
  Tab moves the focus, as in WinUI. WordWrap (TextWrapping, default True)
  wraps long lines at the right edge; False keeps them and adds a horizontal
  scroll bar. The height is the application's: a Header makes the control
  taller by the header line and its gap, so the box itself keeps its size.

  AccentColor, TextColor and FillColor override the tokens for this box, as on
  TCWSFMXTextBox. A needed scroll bar is always visible (thin until the
  pointer rests on it).

  PIXELS (measured at 100 % scaling against WinUI Gallery, the multi-line
  TextBox sample)

  - Line height: 18.62 px for the 14 px Segoe UI text, on WinUI and in the FMX
    memo alike (three lines make the Gallery box 69 px tall: 13 px of border
    and padding plus 3 x 18.62).
  - The first line sits where the single-line box puts its text: the ink of
    'l' and 'H' starts on rows 10 and 11 of the box and the descender of 'g'
    ends on row 23, on Gallery and here. The third line starts on the same
    row as on Gallery (47); the second lands one row lower (29 against 28),
    because FMX rounds the fractional line positions its own way.
  - The left border, the fill and the focused 2 px accent edge of the 69 px
    box read the same values as the Gallery capture (sampled in column 20 on
    every row of the box).

  Deviations from WinUI: as for TCWSFMXTextBox, FMX draws the selected text in
  the normal text color and rounds glyph advances on its own. WinUI grows a
  box without a fixed Height with its text; this control keeps the Height it
  is given and scrolls instead. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Memo, FMX.Edit, FMX.Text.TextEditor,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.TextBox, CWSFMX.WinUI.ScrollBox;

const
  { Design time size of a new memo. WinUI leaves the size to the app, so this
    is a convenience, not a WinUI token. }
  WinUIMemoDefaultWidth = 240;
  WinUIMemoDefaultHeight = 96;
  { Vertical offset of the inner memo against the top padding, so that the ink
    of the first line lands on the rows WinUI Gallery shows (see PIXELS). }
  WinUIMemoTextOffsetY = 0;
  { Line pitch of the 14 px body text, measured on WinUI Gallery (a box of
    three lines is 13 + 3 x 18.62 = 69 px tall); the FMX memo has the same. }
  WinUIMemoLineHeight = 18.62;

type
  TCWSFMXMemo = class;

  /// <summary>The TMemo inside a TCWSFMXMemo: no frame and no scroll bars of
  /// its own, the colors of the WinUI palette, and its pointer and focus
  /// changes handed to the memo box.</summary>
  TCWSFMXMemoEdit = class(TMemo)
  private
    FBox: TCWSFMXMemo;
    FOldContentPaint: TOnPaintEvent;
    function TextEditor: TTextEditor;
    procedure ContentPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
  protected
    /// <summary>Wraps the content painting of the styled memo in ContentPaint
    /// (again after every new style).</summary>
    procedure Painting; override;
    function GetStyleObject(const Clone: Boolean): TFmxObject; override;
    /// <summary>Takes Enter before a default button of the form does: FMX
    /// hands a dialog key to the focused control first, and a
    /// TCWSFMXButton with Default = True clicks on Enter in its own
    /// DialogKey, which runs before the KeyDown of this memo.</summary>
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    /// <summary>Fire OnKeyDown / OnKeyUp of the memo box before the memo
    /// handles the key: the keys go to this inner memo, not to the box.</summary>
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    function ShowContextMenu(const ScreenPosition: TPointF): Boolean; override;
    property Box: TCWSFMXMemo read FBox;
  end;

  /// <summary>WinUI 3 multi-line TextBox (AcceptsReturn) around an FMX TMemo,
  /// with the WinUI overlay scroll bars.</summary>
  TCWSFMXMemo = class(TControl, ICWSFMXPaletteClient, ICWSFMXScrollBarHost)
  private
    FMemo: TCWSFMXMemoEdit;
    FHeader: string;
    FPlaceholderText: string;
    FAccentColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FFillColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FEditStyleValid: Boolean;
    FHover: Boolean;
    FFrame: TBitmap;
    FOnChange: TNotifyEvent;
    FOnChangeTracking: TNotifyEvent;
    { Scroll bars and their indicator, as in TCWSFMXScrollBox. }
    FVBar: TCWSFMXScrollBar;
    FHBar: TCWSFMXScrollBar;
    FTimer: TTimer;       // pointer polling and delays (IdleInterval)
    FAnimating: Boolean;  // subscribed to TCWSFMXAnimator
    FLayingOut: Boolean;
    FVHideAt: Double;
    FHHideAt: Double;
    FIndicator: Single;
    FSmoothScrolling: Boolean;
    FWheelActive: Boolean;
    FWheelVertical: Boolean;
    FWheelFrom: Single;
    FWheelTarget: Single;
    FWheelStart: Double;
    procedure MemoChange(Sender: TObject);
    procedure MemoChangeTracking(Sender: TObject);
    procedure MemoViewportChange(Sender: TObject; const OldViewportPosition,
      NewViewportPosition: TPointF; const ContentSizeChanged: Boolean);
    function GetLines: TStrings;
    procedure SetLines(const Value: TStrings);
    function GetText: string;
    procedure SetText(const Value: string);
    function GetReadOnly: Boolean;
    procedure SetReadOnly(const Value: Boolean);
    function GetMaxLength: Integer;
    procedure SetMaxLength(const Value: Integer);
    function GetCharCase: TEditCharCase;
    procedure SetCharCase(const Value: TEditCharCase);
    function GetTextAlign: TTextAlign;
    procedure SetTextAlign(const Value: TTextAlign);
    function GetWordWrap: Boolean;
    procedure SetWordWrap(const Value: Boolean);
    function GetSelStart: Integer;
    procedure SetSelStart(const Value: Integer);
    function GetSelLength: Integer;
    procedure SetSelLength(const Value: Integer);
    function GetSelText: string;
    procedure SetHeader(const Value: string);
    procedure SetPlaceholderText(const Value: string);
    procedure SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    procedure SetFillColor(const Value: TAlphaColor);
    procedure TimerTick(Sender: TObject);
    procedure AnimTick(const AFrameMs: Double);
    procedure SetAnimating(const AOn: Boolean);
    procedure LayoutBars;
    function PointerIn(const AArea: TRectF): Boolean;
    /// <summary>The pointer is over the box (the frame, not the header): the
    /// scroll indicators stay up.</summary>
    function PointerOverBox: Boolean;
    /// <summary>Sets the pointer-over state of the frame. The bars are child
    /// controls, so the pointer moving from the text onto a bar leaves the
    /// inner memo while it is still over the control: that keeps the
    /// state.</summary>
    procedure SetHover(const AHover: Boolean);
    procedure MoveTo(const AVertical: Boolean; const APosition: Single);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
    { ICWSFMXScrollBarHost }
    procedure UpdateTimer;
    procedure StopWheel;
    function GetIndicatorOpacity: Single;
    function GetScrollBarsEnabled: Boolean;
    function GetPalette: TCWSFMXPalette;
    /// <summary>Skips AutoHideScrollBar in forms saved before the option was removed.</summary>
    procedure ReadAutoHide(Reader: TReader);
  protected
/// <summary>Takes the internal parts (Stored = False) into the tab order.</summary>
    function GetTabListClass: TTabListClass; override;
    procedure DefineProperties(Filer: TFiler); override;
    /// <summary>Height of the header line and its gap (0 without a header).</summary>
    function HeaderHeight: Single;
    /// <summary>The Border of the WinUI template: everything under the header.</summary>
    function FrameRect: TRectF;
    /// <summary>Puts the inner memo inside the border and the padding.</summary>
    procedure LayoutMemo;
    procedure RestyleMemo;
    procedure ApplyMemoStyle;
    procedure PaintFrame(const AState: TCWSFMXTextBoxState);
    procedure PaintPlaceholder(const AState: TCWSFMXTextBoxState);
    procedure Paint; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure EnabledChanged; override;
    procedure DoChange; virtual;
    procedure DoChangeTracking; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Called by the inner memo when it takes or loses the focus.</summary>
    procedure MemoFocusChanged(const AFocused: Boolean);
    /// <summary>Called by the inner memo for every key it gets, before it
    /// handles the key: fires OnKeyDown / OnKeyUp of the box (WinUI raises
    /// TextBox.KeyDown / KeyUp). A handler that clears Key and KeyChar keeps
    /// the key from the memo.</summary>
    procedure MemoKeyDownEvent(var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure MemoKeyUpEvent(var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    /// <summary>Called by the inner memo when the pointer enters or leaves it.</summary>
    procedure MemoHoverChanged(const AHover: Boolean);
    /// <summary>Puts the keyboard focus in the text.</summary>
    procedure SetFocus; reintroduce;
    procedure SelectAll;
    procedure Clear;
    /// <summary>Scroll offset and range along one axis (offset 0..Range).</summary>
    procedure GetScrollInfo(const AVertical: Boolean; out APosition, ARange, AViewport, AExtent: Single);
    /// <summary>Scrolls to an offset (0..Range) along one axis.</summary>
    procedure SetScrollPosition(const AVertical: Boolean; const APosition: Single);
    /// <summary>Shows the thin scroll indicators and restarts the 2 s hide delay.</summary>
    procedure ShowIndicators;
    /// <summary>Visual state used for painting.</summary>
    function VisualState: TCWSFMXTextBoxState;
    /// <summary>The TMemo that holds the text.</summary>
    property Memo: TCWSFMXMemoEdit read FMemo;
    /// <summary>Theme palette used for painting.</summary>
    property Palette: TCWSFMXPalette read GetPalette;
    property VerticalBar: TCWSFMXScrollBar read FVBar;
    property HorizontalBar: TCWSFMXScrollBar read FHBar;
    /// <summary>Current indicator opacity of the scroll bars (0 = hidden).</summary>
    property IndicatorOpacity: Single read FIndicator;
    /// <summary>All lines as one string, separated by line breaks.</summary>
    property Text: string read GetText write SetText;
    property SelStart: Integer read GetSelStart write SetSelStart;
    property SelLength: Integer read GetSelLength write SetSelLength;
    property SelText: string read GetSelText;
  published
    /// <summary>The text, one string per line.</summary>
    property Lines: TStrings read GetLines write SetLines;
    /// <summary>Label above the box (Header of WinUI); empty hides it.</summary>
    property Header: string read FHeader write SetHeader;
    /// <summary>Text shown while the memo is empty (PlaceholderText).</summary>
    property PlaceholderText: string read FPlaceholderText write SetPlaceholderText;
    property ReadOnly: Boolean read GetReadOnly write SetReadOnly default False;
    property MaxLength: Integer read GetMaxLength write SetMaxLength default 0;
    property CharCase: TEditCharCase read GetCharCase write SetCharCase
      default TEditCharCase.ecNormal;
    property TextAlign: TTextAlign read GetTextAlign write SetTextAlign
      default TTextAlign.Leading;
    /// <summary>TextWrapping="Wrap": long lines break at the right edge. False
    /// keeps them whole and scrolls horizontally.</summary>
    property WordWrap: Boolean read GetWordWrap write SetWordWrap default True;
    /// <summary>Animates mouse wheel scrolling, as WinUI does.</summary>
    property SmoothScrolling: Boolean read FSmoothScrolling write FSmoothScrolling default True;
    /// <summary>Accent color of this memo only (the focused bottom edge and the
    /// selection); Null (the default) takes the accent of the form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor
      default TAlphaColors.Null;
    /// <summary>Color of the text; Null (the default) takes TextFillPrimary.
    /// The disabled state always uses the WinUI token.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor
      default TAlphaColors.Null;
    /// <summary>Fill of the box at rest; Null (the default) takes
    /// ControlFillDefault.</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor
      default TAlphaColors.Null;
    /// <summary>The text has changed and the memo has lost the focus.</summary>
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// <summary>The text changes while it is typed.</summary>
    property OnChangeTracking: TNotifyEvent read FOnChangeTracking write FOnChangeTracking;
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

implementation

uses
  System.SysUtils, System.Math, FMX.Forms, FMX.Layouts, FMX.Styles.Objects, FMX.Memo.Style.New,
  CWSFMX.WinUI.Animator;

const
  BarDropDelay = 250;         // see TCWSFMXScrollBox.LayoutBars
  OpacityDuration = 83;       // ScrollBarOpacityChangeDuration
  WheelDuration = 250;        // smooth wheel animation
  IdleInterval = 50;          // pointer polling; animations run on TCWSFMXAnimator

function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

function Clamp01(const AValue: Single): Single; inline;
begin
  Result := EnsureRange(AValue, 0, 1);
end;

function EaseOutCubic(const AProgress: Single): Single;
var
  P: Single;
begin
  P := 1 - Clamp01(AProgress);
  Result := 1 - P * P * P;
end;

{ TCWSFMXMemoEdit }

function TCWSFMXMemoEdit.TextEditor: TTextEditor;
begin
  if Presentation is TStyledMemo then
    Result := TStyledMemo(Presentation).Editor
  else
    Result := nil;
end;

procedure TCWSFMXMemoEdit.Painting;
begin
  inherited;
  HookEditorContent(TextEditor, FOldContentPaint, ContentPaint);
end;

procedure TCWSFMXMemoEdit.ContentPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
begin
  if Assigned(FOldContentPaint) then
    FOldContentPaint(Sender, Canvas, ARect);
  { FMX paints the whole text in one color over the selection; Windows (and
    WinUI) paints the selected text in the HighlightText color. }
  if IsFocused and (SelLength > 0) then
    PaintSelectedEditorText(TextEditor, Canvas, ARect);
end;

function TCWSFMXMemoEdit.GetStyleObject(const Clone: Boolean): TFmxObject;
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
  { A transparent memo with no scroll bars: the memo box paints the WinUI
    frame, the placeholder and the WinUI scroll bars, so the style carries the
    viewport and the text colors only. }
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
  Root.StyleName := 'CWSFMXMemoEditStyle';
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

procedure TCWSFMXMemoEdit.DialogKey(var Key: Word; Shift: TShiftState);
var
  LKey: Word;
  LChar: WideChar;
begin
  { AcceptsReturn: Enter starts a new line, so it never reaches a default
    button. Ctrl+Enter and Alt+Enter stay dialog keys. A read only memo has
    nothing to insert and leaves Enter to the form. }
  if (Key = vkReturn) and (Shift * [ssAlt, ssCtrl, ssCommand] = []) and not ReadOnly and
    IsFocused then
  begin
    LKey := Key;
    LChar := #0;
    KeyDown(LKey, LChar, Shift);
    Key := 0;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXMemoEdit.KeyDown(var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if FBox <> nil then
  begin
    FBox.MemoKeyDownEvent(Key, KeyChar, Shift);
    if (Key = 0) and (KeyChar = #0) then
      Exit;
  end;
  inherited;
end;

procedure TCWSFMXMemoEdit.KeyUp(var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if FBox <> nil then
  begin
    FBox.MemoKeyUpEvent(Key, KeyChar, Shift);
    if (Key = 0) and (KeyChar = #0) then
      Exit;
  end;
  inherited;
end;

procedure TCWSFMXMemoEdit.DoEnter;
begin
  inherited;
  if FBox <> nil then
    FBox.MemoFocusChanged(True);
end;

function TCWSFMXMemoEdit.ShowContextMenu(const ScreenPosition: TPointF): Boolean;
begin
  Result := inherited;
  { FMX sends no release for the right click that opened the menu: the pointer
    stays captured and the next click in the window would come here. }
  if Result and (Root <> nil) then
    Root.SetCaptured(nil);
end;

procedure TCWSFMXMemoEdit.DoExit;
begin
  inherited;
  if FBox <> nil then
    FBox.MemoFocusChanged(False);
end;

procedure TCWSFMXMemoEdit.DoMouseEnter;
begin
  inherited;
  if FBox <> nil then
    FBox.MemoHoverChanged(True);
end;

procedure TCWSFMXMemoEdit.DoMouseLeave;
begin
  inherited;
  if FBox <> nil then
    FBox.MemoHoverChanged(False);
end;

{ TCWSFMXMemo }

constructor TCWSFMXMemo.Create(AOwner: TComponent);
begin
  inherited;
  FAccentColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  FFillColor := TAlphaColors.Null;
  FSmoothScrolling := True;
  CanFocus := False;   // the inner memo is the tab stop
  TabStop := False;
  AutoCapture := True;
  HitTest := True;
  FMemo := TCWSFMXMemoEdit.Create(Self);
  FMemo.FBox := Self;
  FMemo.Stored := False;
  FMemo.Locked := True;
  FMemo.Parent := Self;
  FMemo.ShowScrollBars := False;
  // The box scrolls the wheel itself, smoothly and with the WinUI step.
  FMemo.DisableMouseWheel := True;
  FMemo.WordWrap := True;
  FMemo.OnChange := MemoChange;
  FMemo.OnChangeTracking := MemoChangeTracking;
  FMemo.OnViewportPositionChange := MemoViewportChange;
  FVBar := TCWSFMXScrollBar.CreateForHost(Self, Self, True);
  FVBar.Parent := Self;
  FHBar := TCWSFMXScrollBar.CreateForHost(Self, Self, False);
  FHBar.Parent := Self;
  if not (csDesigning in ComponentState) then
  begin
    FTimer := TTimer.Create(nil);
    FTimer.Interval := IdleInterval;
    FTimer.OnTimer := TimerTick;
    FTimer.Enabled := True;
  end;
  SetBounds(Position.X, Position.Y, WinUIMemoDefaultWidth, WinUIMemoDefaultHeight);
  LayoutMemo;
end;

destructor TCWSFMXMemo.Destroy;
begin
  TCWSFMXAnimator.Unsubscribe(AnimTick);
  FreeAndNil(FTimer);
  FFrame.Free;
  inherited;
end;

function TCWSFMXMemo.GetPalette: TCWSFMXPalette;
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

procedure TCWSFMXMemo.PaletteChanged;
begin
  FPaletteValid := False;
  RestyleMemo;
  Repaint;
  FVBar.Repaint;
  FHBar.Repaint;
end;

procedure TCWSFMXMemo.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
  RestyleMemo;
end;

procedure TCWSFMXMemo.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
  RestyleMemo;
end;

procedure TCWSFMXMemo.Loaded;
begin
  inherited;
  FPaletteValid := False;
  LayoutMemo;
  RestyleMemo;
  LayoutBars;
end;

procedure TCWSFMXMemo.RestyleMemo;
begin
  if FMemo = nil then
    Exit;
  FEditStyleValid := False;
  { As in TCWSFMXTextBox: a style applied while the control is off screen (a
    tab page not shown yet) leaves the memo without text objects, so wait for
    the first paint. }
  if not ParentedVisible then
    Exit;
  ApplyMemoStyle;
end;

procedure TCWSFMXMemo.ApplyMemoStyle;
begin
  if FMemo = nil then
    Exit;
  FEditStyleValid := True;
  FMemo.NeedStyleLookup;
  FMemo.ApplyStyleLookup;
end;

function TCWSFMXMemo.HeaderHeight: Single;
begin
  if FHeader = '' then
    Result := 0
  else
    Result := WinUITextBoxTextHeight + WinUITextBoxHeaderGap;
end;

function TCWSFMXMemo.FrameRect: TRectF;
begin
  Result := TRectF.Create(0, Min(HeaderHeight, Height), Width, Height);
end;

procedure TCWSFMXMemo.LayoutMemo;
var
  R: TRectF;
begin
  if FMemo = nil then
    Exit;
  R := FrameRect;
  R.Inflate(-WinUITextBoxBorderWidth, -WinUITextBoxBorderWidth);
  { The ContentElement (a ScrollViewer) carries Padding 10,5,6,6. The focused
    2 px bottom edge must not move the text, so the layout never follows the
    border of the state. }
  R.Left := R.Left + WinUITextBoxPaddingLeft;
  R.Right := R.Right - WinUITextBoxPaddingRight;
  R.Top := R.Top + WinUITextBoxPaddingTop + WinUIMemoTextOffsetY;
  R.Bottom := R.Bottom - WinUITextBoxPaddingBottom;
  if R.Right < R.Left then
    R.Right := R.Left;
  if R.Bottom < R.Top then
    R.Bottom := R.Top;
  FMemo.SetBounds(R.Left, R.Top, R.Width, R.Height);
end;

procedure TCWSFMXMemo.Resize;
begin
  inherited;
  LayoutMemo;
  LayoutBars;
  Repaint;
end;

function TCWSFMXMemo.VisualState: TCWSFMXTextBoxState;
begin
  if not Enabled then
    Result := ctbsDisabled
  else if (FMemo <> nil) and FMemo.IsFocused then
    Result := ctbsFocused
  else if FHover then
    Result := ctbsPointerOver
  else
    Result := ctbsNormal;
end;

procedure TCWSFMXMemo.PaintFrame(const AState: TCWSFMXTextBoxState);
var
  R, Inner: TRectF;
  Fill, Ring, RingBottom: TAlphaColor;
  Thickness: Single;
  Radii: TCWSFMXCornerRadii;
  SaveState: TCanvasSaveState;
  Path: TPathData;
  Pal: TCWSFMXPalette;
begin
  { The colors of TCWSFMXCustomTextBox.FrameColors. }
  Pal := Palette;
  case AState of
    ctbsPointerOver: Fill := Pal.ControlFillSecondary;
    ctbsFocused: Fill := Pal.ControlFillInputActive;
    ctbsDisabled: Fill := Pal.ControlFillDisabled;
  else
    if TAlphaColorRec(FFillColor).A > 0 then
      Fill := FFillColor
    else
      Fill := Pal.ControlFillDefault;
  end;
  Ring := Pal.ControlStrokeDefault;
  case AState of
    ctbsDisabled: RingBottom := Pal.ControlStrokeDefault;
    ctbsFocused: RingBottom := Pal.AccentFillDefault;
  else
    RingBottom := Pal.ControlStrongStrokeDefault;
  end;
  if AState = ctbsFocused then
    Thickness := WinUITextBoxFocusedBorderWidth
  else
    Thickness := WinUITextBoxBorderWidth;
  R := FrameRect;
  if (R.Height < 2 * WinUICornerSize) or (R.Width < 2 * WinUICornerSize) then
    Exit;
  if IsPixelAligned(Canvas, Size.Size) and SameValue(R.Top, Round(R.Top), 0.001) and
    SameValue(R.Height, Round(R.Height), 0.001) then
  begin
    // 100 % scale on whole pixels: the exact WinUI pixels of the text box.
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

procedure TCWSFMXMemo.PaintPlaceholder(const AState: TCWSFMXTextBoxState);
var
  Color: TAlphaColor;
  R: TRectF;
begin
  if (FMemo = nil) or (FPlaceholderText = '') or (FMemo.Text <> '') then
    Exit;
  if AState = ctbsDisabled then
    Color := Palette.TextFillDisabled
  else
    Color := Palette.TextFillSecondary;
  R := FMemo.BoundsRect;
  R.Bottom := Min(R.Bottom, R.Top + WinUIMemoLineHeight);
  DrawWinUIText(Canvas, R, FPlaceholderText, WinUITextFontFamily, WinUITextBoxFontSize,
    TFontWeight.Regular, Color, AbsoluteOpacity, FMemo.TextSettings.HorzAlign,
    TTextAlign.Leading);
end;

procedure TCWSFMXMemo.Paint;
var
  St: TCWSFMXTextBoxState;
  HeaderColor: TAlphaColor;
begin
  if not FEditStyleValid then
    ApplyMemoStyle;
  St := VisualState;
  if FHeader <> '' then
  begin
    if St = ctbsDisabled then
      HeaderColor := Palette.TextFillDisabled
    else
      HeaderColor := Palette.TextFillPrimary;
    DrawWinUIText(Canvas, TRectF.Create(0, 0, Width, WinUITextBoxTextHeight), FHeader,
      WinUITextFontFamily, WinUITextBoxFontSize, TFontWeight.Regular, HeaderColor,
      AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
  end;
  PaintFrame(St);
  PaintPlaceholder(St);
end;

procedure TCWSFMXMemo.MemoKeyDownEvent(var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if Assigned(OnKeyDown) then
    OnKeyDown(Self, Key, KeyChar, Shift);
end;

procedure TCWSFMXMemo.MemoKeyUpEvent(var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if Assigned(OnKeyUp) then
    OnKeyUp(Self, Key, KeyChar, Shift);
end;

procedure TCWSFMXMemo.MemoFocusChanged(const AFocused: Boolean);
begin
  Repaint;
end;

procedure TCWSFMXMemo.MemoHoverChanged(const AHover: Boolean);
begin
  SetHover(AHover);
end;

procedure TCWSFMXMemo.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  // A click on the border or the padding puts the caret in the text.
  if (Button = TMouseButton.mbLeft) and Enabled and (FMemo <> nil) then
    FMemo.SetFocus;
end;

procedure TCWSFMXMemo.DoMouseEnter;
begin
  inherited;
  ShowIndicators;
  SetHover(True);
end;

procedure TCWSFMXMemo.DoMouseLeave;
begin
  inherited;
  SetHover(False);
end;

procedure TCWSFMXMemo.EnabledChanged;
begin
  inherited;
  if FMemo <> nil then
    FMemo.Enabled := Enabled;
  RestyleMemo;
  Repaint;
  FVBar.Repaint;
  FHBar.Repaint;
end;

procedure TCWSFMXMemo.SetFocus;
begin
  if FMemo <> nil then
    FMemo.SetFocus;
end;

procedure TCWSFMXMemo.SelectAll;
begin
  if FMemo <> nil then
    FMemo.SelectAll;
end;

procedure TCWSFMXMemo.Clear;
begin
  if FMemo <> nil then
    FMemo.Lines.Clear;
end;

procedure TCWSFMXMemo.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSFMXMemo.DoChangeTracking;
begin
  if Assigned(FOnChangeTracking) then
    FOnChangeTracking(Self);
end;

procedure TCWSFMXMemo.MemoChange(Sender: TObject);
begin
  DoChange;
end;

procedure TCWSFMXMemo.MemoChangeTracking(Sender: TObject);
begin
  LayoutBars;
  Repaint;
  DoChangeTracking;
end;

procedure TCWSFMXMemo.MemoViewportChange(Sender: TObject; const OldViewportPosition,
  NewViewportPosition: TPointF; const ContentSizeChanged: Boolean);
begin
  if ContentSizeChanged then
    LayoutBars;
  if not OldViewportPosition.EqualsTo(NewViewportPosition) then
    ShowIndicators;
  FVBar.Repaint;
  FHBar.Repaint;
end;

{ Scrolling }

procedure TCWSFMXMemo.GetScrollInfo(const AVertical: Boolean; out APosition, ARange,
  AViewport, AExtent: Single);
var
  Bounds: TRectF;
  View: TSizeF;
begin
  APosition := 0;
  ARange := 0;
  AViewport := 0;
  AExtent := 0;
  if FMemo = nil then
    Exit;
  Bounds := FMemo.ContentBounds;
  View := FMemo.ViewportSize;
  if AVertical then
  begin
    AViewport := View.Height;
    AExtent := Bounds.Height;
    ARange := Max(0, Bounds.Bottom - AViewport - Bounds.Top);
    APosition := FMemo.ViewportPosition.Y - Bounds.Top;
  end
  else
  begin
    AViewport := View.Width;
    AExtent := Bounds.Width;
    ARange := Max(0, Bounds.Right - AViewport - Bounds.Left);
    APosition := FMemo.ViewportPosition.X - Bounds.Left;
  end;
end;

procedure TCWSFMXMemo.SetScrollPosition(const AVertical: Boolean; const APosition: Single);
begin
  FWheelActive := False;
  MoveTo(AVertical, APosition);
end;

procedure TCWSFMXMemo.MoveTo(const AVertical: Boolean; const APosition: Single);
var
  Pos, Range, Viewport, Extent: Single;
  Bounds: TRectF;
begin
  if FMemo = nil then
    Exit;
  GetScrollInfo(AVertical, Pos, Range, Viewport, Extent);
  Bounds := FMemo.ContentBounds;
  if AVertical then
    FMemo.ViewportPosition := TPointF.Create(FMemo.ViewportPosition.X,
      Bounds.Top + EnsureRange(APosition, 0, Range))
  else
    FMemo.ViewportPosition := TPointF.Create(Bounds.Left + EnsureRange(APosition, 0, Range),
      FMemo.ViewportPosition.Y);
end;

procedure TCWSFMXMemo.StopWheel;
begin
  FWheelActive := False;
end;

function TCWSFMXMemo.GetIndicatorOpacity: Single;
begin
  Result := FIndicator;
end;

procedure TCWSFMXMemo.DefineProperties(Filer: TFiler);
begin
  inherited;
  // Removed option: read and ignored, never written back.
  Filer.DefineProperty('AutoHideScrollBar', ReadAutoHide, nil, False);
end;

procedure TCWSFMXMemo.ReadAutoHide(Reader: TReader);
begin
  Reader.ReadBoolean;
end;

function TCWSFMXMemo.GetScrollBarsEnabled: Boolean;
begin
  Result := AbsoluteEnabled;
end;

function TCWSFMXMemo.PointerIn(const AArea: TRectF): Boolean;
var
  P: TPointF;
begin
  if (Scene = nil) or not ParentedVisible then
    Exit(False);
  try
    P := ScreenToLocal(Screen.MousePos);
  except
    Exit(False);
  end;
  Result := AArea.Contains(P);
end;

function TCWSFMXMemo.PointerOverBox: Boolean;
begin
  Result := PointerIn(FrameRect);
end;

procedure TCWSFMXMemo.SetHover(const AHover: Boolean);
var
  Value: Boolean;
begin
  Value := AHover or (not (csDesigning in ComponentState) and PointerIn(LocalRect));
  if FHover = Value then
    Exit;
  FHover := Value;
  Repaint;
end;

procedure TCWSFMXMemo.ShowIndicators;
begin
  if (csDesigning in ComponentState) or not (FVBar.Visible or FHBar.Visible) then
    Exit;
  if FIndicator < 1 then
  begin
    FIndicator := 1;
    FVBar.Repaint;
    FHBar.Repaint;
  end;
  UpdateTimer;
end;

procedure TCWSFMXMemo.LayoutBars;
var
  Pos, Range, Viewport, Extent: Single;
  NeedV, NeedH: Boolean;
  Now_: Double;
  R: TRectF;
  Inset, Cell: Single;
begin
  if FLayingOut or (FVBar = nil) or (FHBar = nil) or (FMemo = nil) then
    Exit;
  FLayingOut := True;
  try
    GetScrollInfo(True, Pos, Range, Viewport, Extent);
    NeedV := not (csDesigning in ComponentState) and (Range > 0.5);
    GetScrollInfo(False, Pos, Range, Viewport, Extent);
    NeedH := not (csDesigning in ComponentState) and not FMemo.WordWrap and (Range > 0.5);
    { The grace of TCWSFMXScrollBox: a bar that is no longer needed is kept
      for a moment, so a content change that drops the range to zero and
      restores it does not blink the bar. The timer takes it down later. }
    Now_ := NowMs;
    if NeedV then
      FVHideAt := 0
    else if FVBar.Visible then
    begin
      if FVHideAt = 0 then
        FVHideAt := Now_;
      NeedV := Now_ - FVHideAt < BarDropDelay;
    end
    else
      FVHideAt := 0;
    if NeedH then
      FHHideAt := 0
    else if FHBar.Visible then
    begin
      if FHHideAt = 0 then
        FHHideAt := Now_;
      NeedH := Now_ - FHHideAt < BarDropDelay;
    end
    else
      FHHideAt := 0;
    { The bars lie inside the 1 px border with the 1 px ScrollViewerScrollBar
      margin (the ContentElement of the template has Margin = BorderThickness);
      1 px from the 3 px inner corner arc is enough to clear it. }
    R := FrameRect;
    Inset := WinUITextBoxBorderWidth + WinUIScrollBarMargin;
    Cell := WinUIScrollBarSize + WinUIScrollBarMargin;
    FVBar.Visible := NeedV;
    if NeedV then
      FVBar.BoundsRect := TRectF.Create(R.Right - Inset - WinUIScrollBarSize, R.Top + Inset,
        R.Right - Inset, Max(R.Top + Inset, R.Bottom - Inset - IfThen(NeedH, Cell, 0)));
    FHBar.Visible := NeedH;
    if NeedH then
      FHBar.BoundsRect := TRectF.Create(R.Left + Inset, R.Bottom - Inset - WinUIScrollBarSize,
        Max(R.Left + Inset, R.Right - Inset - IfThen(NeedV, Cell, 0)), R.Bottom - Inset);
    FVBar.BringToFront;
    FHBar.BringToFront;
    if not (NeedV or NeedH) then
    begin
      // See TCWSFMXScrollBox.LayoutBars: reset only with the pointer outside.
      if not PointerOverBox then
      begin
        FIndicator := 0;
        FVBar.ResetExpanded;
        FHBar.ResetExpanded;
      end;
    end
    else
      FIndicator := 1;
  finally
    FLayingOut := False;
  end;
end;

procedure TCWSFMXMemo.MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
var
  Vertical: Boolean;
  Pos, Range, Viewport, Extent, Step, Base: Single;
begin
  inherited;
  if Handled or (WheelDelta = 0) or (FMemo = nil) then
    Exit;
  GetScrollInfo(True, Pos, Range, Viewport, Extent);
  Vertical := (Range > 0) and ([ssShift, ssHorizontal] * Shift = []);
  if not Vertical then
  begin
    GetScrollInfo(False, Pos, Range, Viewport, Extent);
    if Range <= 0 then
      Exit;
  end;
  // ScrollContentPresenter: min(viewport, delta * max(48, 15 % of viewport) / 120).
  Step := Min(Floor(Viewport), Round(Abs(WheelDelta) * Max(48, Round(Viewport * 0.15)) / 120));
  if WheelDelta > 0 then
    Step := -Step;
  if FSmoothScrolling then
  begin
    if FWheelActive and (FWheelVertical = Vertical) then
      Base := FWheelTarget
    else
      Base := Pos;
    FWheelVertical := Vertical;
    FWheelFrom := Pos;
    FWheelTarget := EnsureRange(Base + Step, 0, Range);
    FWheelStart := NowMs;
    FWheelActive := True;
    UpdateTimer;
  end
  else
    SetScrollPosition(Vertical, Pos + Step);
  ShowIndicators;
  Handled := True;
end;

procedure TCWSFMXMemo.UpdateTimer;
begin
  if FTimer = nil then
    Exit;
  SetAnimating(FWheelActive or (FVBar.PressedPart <> sbpNone) or
    (FHBar.PressedPart <> sbpNone));
end;

procedure TCWSFMXMemo.SetAnimating(const AOn: Boolean);
begin
  { While something moves the frames come from the shared animator (display
    refresh); the 50 ms timer only polls the pointer and runs out delays. }
  if AOn = FAnimating then
    Exit;
  FAnimating := AOn;
  if AOn then
    TCWSFMXAnimator.Subscribe(AnimTick, Self)
  else
    TCWSFMXAnimator.Unsubscribe(AnimTick);
end;

procedure TCWSFMXMemo.AnimTick(const AFrameMs: Double);
begin
  TimerTick(nil);
end;

procedure TCWSFMXMemo.TimerTick(Sender: TObject);
var
  Time: Double;
  Elapsed: Single;
  Busy: Boolean;
begin
  // While animating, the animator tick does all the work, once per frame.
  if (Sender <> nil) and FAnimating then
    Exit;
  if (Scene = nil) or not ParentedVisible then
  begin
    SetAnimating(False);
    Exit;
  end;
  Time := NowMs;
  // While the pointer is over the box the bars stay up.
  if PointerOverBox or FVBar.PointerOver or FHBar.PointerOver then
    ShowIndicators;
  { A pointer that left the control while a bar had it (no leave event for
    the box itself) drops the pointer-over state here. }
  if FHover and not (FVBar.PointerOver or FHBar.PointerOver) then
    SetHover(False);
  if (FVHideAt <> 0) or (FHHideAt <> 0) then
    LayoutBars;

  if FWheelActive then
  begin
    Elapsed := Time - FWheelStart;
    MoveTo(FWheelVertical, FWheelFrom + (FWheelTarget - FWheelFrom) *
      EaseOutCubic(Elapsed / WheelDuration));
    if Elapsed >= WheelDuration then
      FWheelActive := False;
  end;


  Busy := FVBar.Tick(Time);
  Busy := FHBar.Tick(Time) or Busy;
  if Busy then
    SetAnimating(True)
  else
    UpdateTimer;
end;

{ Properties that live in the inner memo }

function TCWSFMXMemo.GetLines: TStrings;
begin
  Result := FMemo.Lines;
end;

procedure TCWSFMXMemo.SetLines(const Value: TStrings);
begin
  FMemo.Lines.Assign(Value);
end;

function TCWSFMXMemo.GetText: string;
begin
  Result := FMemo.Text;
end;

procedure TCWSFMXMemo.SetText(const Value: string);
begin
  FMemo.Text := Value;
end;

function TCWSFMXMemo.GetReadOnly: Boolean;
begin
  Result := FMemo.ReadOnly;
end;

procedure TCWSFMXMemo.SetReadOnly(const Value: Boolean);
begin
  FMemo.ReadOnly := Value;
end;

function TCWSFMXMemo.GetMaxLength: Integer;
begin
  Result := FMemo.MaxLength;
end;

procedure TCWSFMXMemo.SetMaxLength(const Value: Integer);
begin
  FMemo.MaxLength := Value;
end;

function TCWSFMXMemo.GetCharCase: TEditCharCase;
begin
  Result := FMemo.CharCase;
end;

procedure TCWSFMXMemo.SetCharCase(const Value: TEditCharCase);
begin
  FMemo.CharCase := Value;
end;

function TCWSFMXMemo.GetTextAlign: TTextAlign;
begin
  Result := FMemo.TextSettings.HorzAlign;
end;

procedure TCWSFMXMemo.SetTextAlign(const Value: TTextAlign);
begin
  if FMemo.TextSettings.HorzAlign <> Value then
  begin
    FMemo.TextSettings.HorzAlign := Value;
    Repaint;
  end;
end;

function TCWSFMXMemo.GetWordWrap: Boolean;
begin
  Result := FMemo.WordWrap;
end;

procedure TCWSFMXMemo.SetWordWrap(const Value: Boolean);
begin
  if FMemo.WordWrap <> Value then
  begin
    FMemo.WordWrap := Value;
    LayoutBars;
  end;
end;

function TCWSFMXMemo.GetSelStart: Integer;
begin
  Result := FMemo.SelStart;
end;

procedure TCWSFMXMemo.SetSelStart(const Value: Integer);
begin
  FMemo.SelStart := Value;
end;

function TCWSFMXMemo.GetSelLength: Integer;
begin
  Result := FMemo.SelLength;
end;

procedure TCWSFMXMemo.SetSelLength(const Value: Integer);
begin
  FMemo.SelLength := Value;
end;

function TCWSFMXMemo.GetSelText: string;
begin
  Result := FMemo.SelText;
end;

procedure TCWSFMXMemo.SetHeader(const Value: string);
var
  OldHeight: Single;
begin
  if FHeader = Value then
    Exit;
  OldHeight := HeaderHeight;
  FHeader := Value;
  { The header is added above the box, so the box keeps its size. While the
    form loads, the streamed Height already holds it. }
  if not (csLoading in ComponentState) then
    Height := Height + HeaderHeight - OldHeight;
  LayoutMemo;
  LayoutBars;
  Repaint;
end;

procedure TCWSFMXMemo.SetPlaceholderText(const Value: string);
begin
  if FPlaceholderText <> Value then
  begin
    FPlaceholderText := Value;
    Repaint;
  end;
end;

procedure TCWSFMXMemo.SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
begin
  if AField = Value then
    Exit;
  AField := Value;
  FPaletteValid := False;
  RestyleMemo;
  Repaint;
end;

procedure TCWSFMXMemo.SetAccentColor(const Value: TAlphaColor);
begin
  SetColorOverride(FAccentColor, Value);
end;

procedure TCWSFMXMemo.SetTextColor(const Value: TAlphaColor);
begin
  SetColorOverride(FTextColor, Value);
end;

procedure TCWSFMXMemo.SetFillColor(const Value: TAlphaColor);
begin
  SetColorOverride(FFillColor, Value);
end;


{ TCWSFMXMemo tab order }

function TCWSFMXMemo.GetTabListClass: TTabListClass;
begin
  Result := TCWSFMXPartsTabList;
end;

end.
