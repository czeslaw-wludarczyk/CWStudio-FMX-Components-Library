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

unit CWSFMX.WinUI.ScrollBox;

{ TCWSFMXScrollBox - FMX scroll box with WinUI 3 scroll bars (ScrollViewer).

  The bars are drawn over the content (the content is not shrunk) and follow
  the WinUI 3 ScrollBar template from microsoft-ui-xaml
  (controls/dev/CommonStyles/ScrollBar_themeresources.xaml,
  ScrollViewer_themeresources.xaml, ScrollViewer_Partial.cpp):

  - a needed bar is always visible as a thin 2 px indicator; it never hides
    on its own;
  - the pointer resting on a bar for 400 ms expands it: 6 px thumb, track and
    arrow buttons (track/arrows fade in over 83 ms, thumb grows over 167 ms,
    cubic-bezier 0,0,0,1); leaving it contracts it after 500 ms;
  - arrows scroll 16 px (repeat 250 ms / 50 ms), the track pages by one
    viewport, the wheel scrolls max(48, 15 % of the viewport) per notch.

  Colors come from the palette of the TCWSFMXFormWinUI form (or the system
  theme on other forms).

  Optional rounded surface (CornerRadius per corner, BorderThickness per side,
  Surface = card / layer background): drawn as an anti-aliased path, the
  corners outside it stay transparent. The content is clipped to the inner
  edge of the border, rounded corners included (a Direct2D layer with a
  rounded mask, CWSFMX.WinUI.RoundedClip), so it may reach into the corners
  as in WinUI. On a canvas without that clip (GPU, Skia) the content area is
  inset far enough that nothing reaches into the corners. Plain rectangles are
  clipped without the FMX ClipChildren layer (cheaper, see RoundedClip).

  USAGE

  Drop it from the CWStudio_ScrollBoxes palette page and put your controls
  inside, as with the FMX TScrollBox; the scroll bars appear by themselves
  when the content is larger than the box.

    Box := TCWSFMXScrollBox.Create(Self);
    Box.Parent := Self;
    Box.Align := TAlignLayout.Client;
    Box.Surface := wsfCard;                 // wsfNone, wsfCard, wsfLayer
    Box.CornerRadius.SetAll(8);
    Box.BorderThickness.SetAll(1);

  Surface draws the WinUI card or layer background behind the content;
  FillColor and BorderColor replace the tokens of the palette when they are
  set. Scrolling from code uses ViewportPosition of the FMX scroll box.

  CONTENT COLUMN (ContentMaxWidth, ContentAlignment)

  The layout of the Windows 11 Settings app: the ScrollViewer fills the page,
  so its scroll bar sits at the right edge of the window, and the content is
  a column with a maximum width (1000 in Settings) in the middle of it.

    Box.Align := TAlignLayout.Client;
    Box.Padding.Rect := TRectF.Create(56, 0, 56, 36);
    Box.ContentMaxWidth := 1000;
    Box.ContentAlignment := whaCenter;

  The content children that the content area aligns over its width (Align =
  Top, Bottom, Client, ... - TCWSFMXStackPanel with Align = Top included) get
  a column Min(viewport width - Padding, ContentMaxWidth) wide, placed by
  ContentAlignment; the rest of the width is added to the left / right
  padding of the content area. Controls with Align = None keep their
  positions. 0 (default) = no limit, the content is as wide as the viewport. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Layouts,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.RoundedClip, CWSFMX.WinUI.Animator;

const
  // ScrollBar_themeresources.xaml / ScrollViewer_themeresources.xaml
  WinUIScrollBarSize = 12;          // ScrollBarSize
  WinUIScrollBarMargin = 1;         // ScrollViewerScrollBarMargin
  WinUIScrollBarArrowSize = 12;     // arrow RepeatButton cell
  WinUIScrollBarArrowPadding = 4;   // ScrollBar*DecreaseMargin / IncreaseMargin
  WinUIScrollBarArrowFontSize = 8;  // ScrollBarButtonArrowIconFontSize
  WinUIScrollBarArrowPressedScale = 0.875;
  WinUIScrollBarThumbMinLength = 30;
  WinUIScrollBarThumbInset = 3;     // half of the transparent 6 px thumb stroke
  WinUIScrollBarTrackRadius = 6;
  WinUIScrollLineDelta = 16;        // ScrollViewerLineDelta

  WinUIScrollBarGlyphUp    = #$EDDB;
  WinUIScrollBarGlyphDown  = #$EDDC;
  WinUIScrollBarGlyphLeft  = #$EDD9;
  WinUIScrollBarGlyphRight = #$EDDA;

type
  TCWSFMXScrollBox = class;

  TCWSFMXScrollBarPart = (sbpNone, sbpDecreaseArrow, sbpDecreasePage, sbpThumb,
    sbpIncreasePage, sbpIncreaseArrow);

  /// <summary>What a TCWSFMXScrollBar needs from the control that scrolls:
  /// TCWSFMXScrollBox, or the multi-line text box (TCWSFMXMemo), whose inner
  /// FMX memo does the scrolling. The host keeps the indicator state - one
  /// opacity for both bars, the 2 s hide delay and the timer.</summary>
  ICWSFMXScrollBarHost = interface
    ['{6E0C2F3A-8B51-4D7E-9C36-1F4A2B7D5E90}']
    /// <summary>Scroll offset and range along one axis (offset 0..Range).</summary>
    procedure GetScrollInfo(const AVertical: Boolean; out APosition, ARange, AViewport, AExtent: Single);
    /// <summary>Scrolls to an offset (0..Range) along one axis.</summary>
    procedure SetScrollPosition(const AVertical: Boolean; const APosition: Single);
    /// <summary>Shows the thin indicators and restarts the hide delay.</summary>
    procedure ShowIndicators;
    /// <summary>A bar started or stopped something that needs the fast timer.</summary>
    procedure UpdateTimer;
    /// <summary>Stops a running smooth wheel animation (a bar was pressed).</summary>
    procedure StopWheel;
    /// <summary>Current indicator opacity of the bars (0 = hidden).</summary>
    function GetIndicatorOpacity: Single;
    /// <summary>False paints the bars disabled and lets them never expand.</summary>
    function GetScrollBarsEnabled: Boolean;
    function GetPalette: TCWSFMXPalette;
  end;

  /// <summary>One WinUI scroll bar of a TCWSFMXScrollBox or of another
  /// ICWSFMXScrollBarHost. Created by the host; not streamed.</summary>
  TCWSFMXScrollBar = class(TControl)
  private
    [Unsafe] FBox: ICWSFMXScrollBarHost;
    FVertical: Boolean;
    FPointerOver: Boolean;
    FHoverPart: TCWSFMXScrollBarPart;
    FPressedPart: TCWSFMXScrollBarPart;
    FLastAlong: Single;
    FDragOffset: Single;
    FRepeatNext: Double; // next arrow / page repeat (0 = none)
    { Expand animation: FExpand = thumb thickness progress (0 = 2 px, 1 = 6 px),
      FChrome = opacity of the track and the arrows. }
    FExpand: Single;
    FChrome: Single;
    FExpanded: Boolean;
    FExpandFrom: Single;
    FChromeFrom: Single;
    FAnimStart: Double;
    FAnimating: Boolean;
    FPendingChange: Boolean;
    FPendingAt: Double;
    function AlongOf(const X, Y: Single): Single;
    function BarLength: Single;
    function PartAt(const AAlong: Single): TCWSFMXScrollBarPart;
    procedure DoRepeat(const ANow: Double);
    procedure DoPartAction(const APart: TCWSFMXScrollBarPart);
    procedure SetHoverPart(const Value: TCWSFMXScrollBarPart);
    procedure EndPress;
    procedure RequestExpanded(const AExpanded: Boolean; const ADelay: Cardinal);
    procedure StartAnimation(const AExpanded: Boolean);
    procedure DrawArrow(const ACanvas: TCanvas; const APart: TCWSFMXScrollBarPart;
      const APalette: TCWSFMXPalette; const AOpacity: Single);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    constructor CreateForBox(const ABox: TCWSFMXScrollBox; const AVertical: Boolean);
    /// <summary>A bar owned by AOwner that scrolls AHost (usually the same
    /// object).</summary>
    constructor CreateForHost(const AOwner: TComponent; const AHost: ICWSFMXScrollBarHost;
      const AVertical: Boolean);
    /// <summary>Not hit-testable while the indicator is hidden (WinUI NoIndicator):
    /// content under the bar gets the clicks.</summary>
    function PointInObjectLocal(X, Y: Single): Boolean; override;
    /// <summary>Thumb position along the bar (local coordinates, stroke area
    /// included). False when there is nothing to scroll.</summary>
    function GetThumb(out AStart, ALength: Single): Boolean;
    /// <summary>Advances the animations. True while something still moves.</summary>
    function Tick(const ANow: Double): Boolean;
    /// <summary>Starts the collapse animation (indicator hidden).</summary>
    procedure ResetExpanded;
    /// <summary>Switches to the expanded / collapsed look without delay or
    /// animation (the pointer moving over the bar changes it again).</summary>
    procedure SetExpanded(const AExpanded: Boolean);
    property Vertical: Boolean read FVertical;
    property PointerOver: Boolean read FPointerOver;
    property PressedPart: TCWSFMXScrollBarPart read FPressedPart;
    property ExpandProgress: Single read FExpand;
    property ChromeOpacity: Single read FChrome;
  end;

  /// <summary>Scroll box with WinUI 3 overlay scroll bars.</summary>
  /// <summary>Scroll content that clips its children with a plain axis aligned
  /// clip instead of the FMX ClipChildren layer (a layer as large as the view).</summary>
  TCWSFMXScrollContent = class(TScrollContent)
  private
    FClip: TCWSFMXRoundedClip;
  protected
    procedure PaintChildren; override;
    /// <summary>Takes the padding of the content column for its current
    /// width (TCWSFMXScrollBox.ContentMaxWidth) before it aligns the children.</summary>
    procedure DoRealign; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

  TCWSFMXScrollBox = class(TCustomScrollBox, ICWSFMXPaletteClient, ICWSFMXScrollBarHost, ICWSFMXXYFocusArea)
  private
    FXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
    FClipContent: Boolean;
    FChildClip: TCWSFMXRoundedClip;
    FVBar: TCWSFMXScrollBar;
    FHBar: TCWSFMXScrollBar;
    FTimer: TTimer;       // pointer polling and delays (IdleInterval)
    FAnimating: Boolean;  // subscribed to TCWSFMXAnimator
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FSmoothScrolling: Boolean;
    FLayingOut: Boolean;
    FVHideAt: Double;
    FHHideAt: Double;
    { Indicator (thumb) opacity of both bars. }
    FIndicator: Single;
    FPointerArea: TControl;
    { Smooth wheel scrolling. }
    FWheelActive: Boolean;
    FWheelVertical: Boolean;
    FWheelFrom: Single;
    FWheelTarget: Single;
    FWheelStart: Double;
    { Rounded surface. }
    FCornerRadius: TCWSFMXCornerRadius;
    FBorderThickness: TCWSFMXThickness;
    FSurface: TCWSFMXSurface;
    FFillColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FContentInset: TRectF;
    { Keyboard focus on the box itself (TabStop = True). }
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    { Content column. }
    FContentMaxWidth: Single;
    FContentAlignment: TCWSFMXHorizontalAlignment;
    procedure SetContentMaxWidth(const Value: Single);
    procedure SetContentAlignment(const Value: TCWSFMXHorizontalAlignment);
    /// <summary>Padding of a content area AWidth wide: Padding plus the room
    /// the content column leaves on its left and right.</summary>
    function ContentPadding(const AWidth: Single): TRectF;
    /// <summary>Aligns the content again (new padding or column).</summary>
    procedure ContentColumnChanged;
    procedure AnimateTo(const AVertical: Boolean; const ATarget: Single);
    function ScrollForKey(const AKey: Word): Boolean;
    procedure PaintFocusVisual;
    function GetXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
    procedure ShapeChanged(Sender: TObject);
    procedure SetClipContent(const Value: Boolean);
    procedure SetCornerRadius(const Value: TCWSFMXCornerRadius);
    procedure SetBorderThickness(const Value: TCWSFMXThickness);
    procedure SetSurface(const Value: TCWSFMXSurface);
    procedure SetFillColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure TimerTick(Sender: TObject);
    procedure AnimTick(const AFrameMs: Double);
    procedure SetAnimating(const AOn: Boolean);
    procedure UpdateTimer;
    procedure LayoutBars;
    /// <summary>Skips AutoHideScrollBar (and its old name AutoHide) in forms
    /// saved before the option was removed.</summary>
    procedure ReadAutoHide(Reader: TReader);
    procedure SetPointerArea(const Value: TControl);
    function PointerOverArea: Boolean;
    /// <summary>SetScrollPosition without stopping the wheel animation.</summary>
    procedure MoveTo(const AVertical: Boolean; const APosition: Single);
    function SnapToPixels(const ARect: TRectF): TRectF;
    procedure PollMouse;
    function GetPalette: TCWSFMXPalette;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
    { ICWSFMXScrollBarHost }
    procedure StopWheel;
    function GetIndicatorOpacity: Single;
    function GetScrollBarsEnabled: Boolean;
  protected
    procedure DefineProperties(Filer: TFiler); override;
    function GetStyleObject(const Clone: Boolean): TFmxObject; override;
    function IsAddToContent(const AObject: TFmxObject): Boolean; override;
    procedure Loaded; override;
    procedure Paint; override;
    procedure DoRealign; override;
    procedure PaddingChanged; override;
    procedure PaintChildren; override;
    function CreateScrollContent: TScrollContent; override;
    procedure Resize; override;
    procedure DoAbsoluteChanged; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure EnabledChanged; override;
    procedure ViewportPositionChange(const OldViewportPosition, NewViewportPosition: TPointF;
      const ContentSizeChanged: Boolean); override;
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure DoMouseEnter; override;
    function GetCanFocus: Boolean; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    /// <summary>A control inside the box got the focus: brings it into view
    /// (WinUI BringIntoView on focus). Returns False, so the scroll boxes
    /// further out bring it into their view too (innermost first).</summary>
    function EnterChildren(AObject: IControl): Boolean; override;
    /// <summary>A key the focused control (the box or a control inside it) left
    /// unhandled: XY focus navigation when the box is the root of the
    /// directional area, else the WinUI ScrollViewer scroll keys.</summary>
    procedure AfterDialogKey(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Scrolls the minimum amount that shows AControl (a control
    /// inside the box) whole, with a small margin for its focus visual. A
    /// control larger than the viewport that already fills it stays put.</summary>
    procedure BringIntoView(const AControl: TControl);
    /// <summary>Scroll offset and range along one axis (offset 0..Range).</summary>
    procedure GetScrollInfo(const AVertical: Boolean; out APosition, ARange, AViewport, AExtent: Single);
    /// <summary>Scrolls to an offset (0..Range) along one axis.</summary>
    procedure SetScrollPosition(const AVertical: Boolean; const APosition: Single);
    /// <summary>Scrolls by a delta; stops a running wheel animation.</summary>
    procedure ScrollBy(const Dx, Dy: Single);
    /// <summary>Shows the thin indicators and restarts the 2 s hide delay.</summary>
    procedure ShowIndicators;
    /// <summary>Theme palette used for painting the bars.</summary>
    property Palette: TCWSFMXPalette read GetPalette;
    property VerticalBar: TCWSFMXScrollBar read FVBar;
    property HorizontalBar: TCWSFMXScrollBar read FHBar;
    /// <summary>Control whose area counts as "pointer over the box" for the
    /// indicators; nil (default) means the box itself. A navigation view sets
    /// its pane here so that its lists light up together.</summary>
    property PointerArea: TControl read FPointerArea write SetPointerArea;
    /// <summary>Current indicator opacity (0 = hidden).</summary>
    property IndicatorOpacity: Single read FIndicator;
    /// <summary>Distance of the content area from each edge (border + the part
    /// of the rounded corners that a rectangle would cut).</summary>
    property ContentInset: TRectF read FContentInset;
    property Content;
  published
    property Align;
    property Anchors;
    /// <summary>Radius of each corner. The corners outside it stay transparent.</summary>
    property CornerRadius: TCWSFMXCornerRadius read FCornerRadius write SetCornerRadius;
    /// <summary>Border width of each side (BorderColor, default CardStrokeColorDefault).</summary>
    property BorderThickness: TCWSFMXThickness read FBorderThickness write SetBorderThickness;
    /// <summary>Theme background: none (WinUI ScrollViewer default), card or layer.</summary>
    property Surface: TCWSFMXSurface read FSurface write SetSurface default wsfNone;
    /// <summary>Own background color; Null = the Surface theme color.</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor default TAlphaColors.Null;
    /// <summary>Own border color; Null = CardStrokeColorDefault of the theme.</summary>
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default TAlphaColors.Null;
    /// <summary>Clips the content (and the bars) to the box: to the inner edge of
    /// the rounded border when CornerRadius is set. Done without the FMX
    /// ClipChildren layer (see CWSFMX.WinUI.RoundedClip).</summary>
    property ClipChildren: Boolean read FClipContent write SetClipContent default True;
    property ClipParent;
    /// <summary>Largest width of the content column (0 = no limit, default):
    /// the content children aligned over the width (Align = Top, Client, ...)
    /// get Min(viewport width - Padding, ContentMaxWidth), while the box and its
    /// scroll bar keep the full width. Windows 11 Settings: 1000.</summary>
    property ContentMaxWidth: Single read FContentMaxWidth write SetContentMaxWidth;
    /// <summary>Placement of the content column when ContentMaxWidth leaves
    /// room: stretched (default; centered as in WinUI), left, centered or right.</summary>
    property ContentAlignment: TCWSFMXHorizontalAlignment read FContentAlignment
      write SetContentAlignment default whaStretch;
    property Cursor;
    property DisableMouseWheel;
    property DragMode;
    property Enabled;
    property EnableDragHighlight;
    property Height;
    property HelpContext;
    property HelpKeyword;
    property HelpType;
    property Hint;
    property HitTest;
    property Locked;
    property Margins;
    property Opacity;
    property Padding;
    property PopupMenu;
    property Position;
    property RotationAngle;
    property RotationCenter;
    property Scale;
    property ScrollDirections;
    property ShowScrollBars;
    property Size;
    /// <summary>Animates mouse wheel scrolling (WinUI scrolls the wheel smoothly).</summary>
    property SmoothScrolling: Boolean read FSmoothScrolling write FSmoothScrolling default True;
    /// <summary>WinUI XYFocusKeyboardNavigation: xyfEnabled lets the arrow keys
    /// move the focus between the controls inside (nearest in that direction);
    /// xyfDisabled blocks it for the box and its children; xyfAuto (default)
    /// follows the containers further out (all Auto = off, as in WinUI).</summary>
    property XYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation read FXYFocusKeyboardNavigation
      write FXYFocusKeyboardNavigation default xyfAuto;
    property StyleLookup;
    property TabOrder;
    /// <summary>WinUI ScrollViewer.IsTabStop (default False): True makes the box
    /// a tab stop of its own with the WinUI focus visual, for content without
    /// focusable controls (an image, text). The scroll keys work either way
    /// when a control inside the box has the focus and leaves them unhandled.</summary>
    property TabStop default False;
    property TouchTargetExpansion;
    property TouchTracking;
    property Visible;
    property Width;
    property ParentShowHint;
    property ShowHint;
    property OnApplyStyleLookup;
    property OnFreeStyle;
    property OnPainting;
    property OnPaint;
    property OnResize;
    property OnResized;
    property OnDragEnter;
    property OnDragLeave;
    property OnDragOver;
    property OnDragDrop;
    property OnDragEnd;
    property OnClick;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnViewportPositionChange;
    property OnHScrollChange;
    property OnVScrollChange;
    property OnCalcContentBounds;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Math.Vectors, FMX.Forms, FMX.Text;

const
  ExpandDelay = 400;          // ScrollBarExpandBeginTime
  ContractDelay = 500;        // ScrollBarContractBeginTime
  ExpandDuration = 167;       // ScrollBarExpandDuration
  OpacityDuration = 83;       // ScrollBarOpacityChangeDuration
  BarDropDelay = 250;         // grace before a bar that is no longer needed goes
  RepeatDelay = 250;          // RepeatButton.Delay (framework default)
  RepeatInterval = 50;        // RepeatButton.Interval in the template
  WheelDuration = 250;        // smooth wheel animation
  IdleInterval = 50;          // pointer polling; animations run on TCWSFMXAnimator

{ Signed: dcc32 converts an unsigned 64-bit difference to a float with a step
  of about 1 s, which froze every animation on Win32. }
function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

function Clamp01(const AValue: Single): Single; inline;
begin
  Result := EnsureRange(AValue, 0, 1);
end;

{ cubic-bezier(0,0,0,1): x(s) = s^3, y(s) = 3s^2 - 2s^3. }
function EaseExpand(const AProgress: Single): Single;
var
  S: Single;
begin
  S := Power(Clamp01(AProgress), 1 / 3);
  Result := 3 * S * S - 2 * S * S * S;
end;

function EaseOutCubic(const AProgress: Single): Single;
var
  P: Single;
begin
  P := 1 - Clamp01(AProgress);
  Result := 1 - P * P * P;
end;

function SymbolFontFamily: string;
begin
  if TOSVersion.Check(10, 0) and (TOSVersion.Build >= 22000) then
    Result := 'Segoe Fluent Icons'
  else
    Result := 'Segoe MDL2 Assets';
end;

{ TCWSFMXScrollBar }

constructor TCWSFMXScrollBar.CreateForBox(const ABox: TCWSFMXScrollBox; const AVertical: Boolean);
begin
  CreateForHost(ABox, ABox, AVertical);
end;

constructor TCWSFMXScrollBar.CreateForHost(const AOwner: TComponent;
  const AHost: ICWSFMXScrollBarHost; const AVertical: Boolean);
begin
  inherited Create(AOwner);
  FBox := AHost;
  FVertical := AVertical;
  Stored := False;
  Locked := True;
  CanFocus := False;
  AutoCapture := True;
  Visible := False;
end;

function TCWSFMXScrollBar.PointInObjectLocal(X, Y: Single): Boolean;
begin
  Result := (FBox <> nil) and ((FBox.GetIndicatorOpacity > 0) or (FPressedPart <> sbpNone)) and
    inherited PointInObjectLocal(X, Y);
end;

function TCWSFMXScrollBar.AlongOf(const X, Y: Single): Single;
begin
  if FVertical then
    Result := Y
  else
    Result := X;
end;

function TCWSFMXScrollBar.BarLength: Single;
begin
  if FVertical then
    Result := Height
  else
    Result := Width;
end;

function TCWSFMXScrollBar.GetThumb(out AStart, ALength: Single): Boolean;
var
  Pos, Range, Viewport, Extent, Track: Single;
begin
  AStart := 0;
  ALength := 0;
  Result := False;
  if FBox = nil then
    Exit;
  FBox.GetScrollInfo(FVertical, Pos, Range, Viewport, Extent);
  Track := BarLength - 2 * WinUIScrollBarArrowSize;
  if (Range <= 0) or (Extent <= 0) or (Track <= 0) then
    Exit;
  ALength := Min(Track, Max(WinUIScrollBarThumbMinLength, Track * Viewport / Extent));
  AStart := WinUIScrollBarArrowSize + (Track - ALength) * EnsureRange(Pos / Range, 0, 1);
  Result := True;
end;

function TCWSFMXScrollBar.PartAt(const AAlong: Single): TCWSFMXScrollBarPart;
var
  ThumbStart, ThumbLength: Single;
begin
  if AAlong < WinUIScrollBarArrowSize then
    Exit(sbpDecreaseArrow);
  if AAlong >= BarLength - WinUIScrollBarArrowSize then
    Exit(sbpIncreaseArrow);
  if not GetThumb(ThumbStart, ThumbLength) then
    Exit(sbpNone);
  if AAlong < ThumbStart then
    Result := sbpDecreasePage
  else if AAlong >= ThumbStart + ThumbLength then
    Result := sbpIncreasePage
  else
    Result := sbpThumb;
end;

procedure TCWSFMXScrollBar.DoPartAction(const APart: TCWSFMXScrollBarPart);
var
  Pos, Range, Viewport, Extent, Page: Single;
begin
  if FBox = nil then
    Exit;
  FBox.GetScrollInfo(FVertical, Pos, Range, Viewport, Extent);
  Page := Max(WinUIScrollLineDelta, Viewport);
  case APart of
    sbpDecreaseArrow: FBox.SetScrollPosition(FVertical, Pos - WinUIScrollLineDelta);
    sbpIncreaseArrow: FBox.SetScrollPosition(FVertical, Pos + WinUIScrollLineDelta);
    sbpDecreasePage: FBox.SetScrollPosition(FVertical, Pos - Page);
    sbpIncreasePage: FBox.SetScrollPosition(FVertical, Pos + Page);
  end;
end;

procedure TCWSFMXScrollBar.DoRepeat(const ANow: Double);
var
  Count: Integer;
begin
  if FRepeatNext = 0 then
    Exit;
  if not (FPressedPart in [sbpDecreaseArrow, sbpIncreaseArrow, sbpDecreasePage, sbpIncreasePage]) then
  begin
    FRepeatNext := 0;
    Exit;
  end;
  // Driven by the clock, not by a 50 ms TTimer (Windows timers fire every
  // ~62 ms); catches up at most a few missed repeats.
  Count := 0;
  while (ANow >= FRepeatNext) and (Count < 3) do
  begin
    // Like a RepeatButton: repeats only while the pointer is over it - the
    // page area shrinks until the thumb reaches the pointer.
    if PartAt(FLastAlong) = FPressedPart then
      DoPartAction(FPressedPart);
    FRepeatNext := FRepeatNext + RepeatInterval;
    Inc(Count);
  end;
  if ANow >= FRepeatNext then
    FRepeatNext := ANow + RepeatInterval;
end;

procedure TCWSFMXScrollBar.SetHoverPart(const Value: TCWSFMXScrollBarPart);
begin
  if FHoverPart <> Value then
  begin
    FHoverPart := Value;
    Repaint;
  end;
end;

procedure TCWSFMXScrollBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  ThumbStart, ThumbLength: Single;
begin
  inherited;
  if (Button <> TMouseButton.mbLeft) or (FBox = nil) or not FBox.GetScrollBarsEnabled then
    Exit;
  FBox.StopWheel;
  FLastAlong := AlongOf(X, Y);
  FPressedPart := PartAt(FLastAlong);
  case FPressedPart of
    sbpThumb:
      if GetThumb(ThumbStart, ThumbLength) then
        FDragOffset := FLastAlong - ThumbStart;
    sbpDecreaseArrow, sbpIncreaseArrow, sbpDecreasePage, sbpIncreasePage:
      begin
        DoPartAction(FPressedPart);
        FRepeatNext := NowMs + RepeatDelay;
      end;
  end;
  FBox.ShowIndicators;
  FBox.UpdateTimer;
  Repaint;
end;

procedure TCWSFMXScrollBar.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Pos, Range, Viewport, Extent, ThumbStart, ThumbLength, Free: Single;
begin
  inherited;
  if (FPressedPart <> sbpNone) and not (ssLeft in Shift) then
  begin
    // The pointer left the window with the button held (FMX moves to
    // -9999, -9999): keep the drag, ignore the position.
    if MouseLeftButtonDown then
      Exit;
    // A release the bar did not see (a modal window or another window took it).
    EndPress;
    ReleaseCapture;
  end;
  FLastAlong := AlongOf(X, Y);
  if (FPressedPart = sbpThumb) and (FBox <> nil) then
  begin
    FBox.GetScrollInfo(FVertical, Pos, Range, Viewport, Extent);
    if GetThumb(ThumbStart, ThumbLength) then
    begin
      Free := BarLength - 2 * WinUIScrollBarArrowSize - ThumbLength;
      if Free > 0 then
        FBox.SetScrollPosition(FVertical,
          (FLastAlong - FDragOffset - WinUIScrollBarArrowSize) / Free * Range);
    end;
    FBox.ShowIndicators;
  end;
  SetHoverPart(PartAt(FLastAlong));
end;

procedure TCWSFMXScrollBar.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  EndPress;
end;

procedure TCWSFMXScrollBar.EndPress;
begin
  FRepeatNext := 0;
  if FPressedPart <> sbpNone then
  begin
    FPressedPart := sbpNone;
    if not FPointerOver then
      RequestExpanded(False, ContractDelay);
    if FBox <> nil then
      FBox.ShowIndicators;
    Repaint;
  end;
end;

procedure TCWSFMXScrollBar.DoMouseEnter;
begin
  inherited;
  FPointerOver := True;
  // A disabled bar never expands.
  if (FBox = nil) or FBox.GetScrollBarsEnabled then
    RequestExpanded(True, ExpandDelay);
  if FBox <> nil then
    FBox.ShowIndicators;
end;

procedure TCWSFMXScrollBar.DoMouseLeave;
begin
  inherited;
  FPointerOver := False;
  SetHoverPart(sbpNone);
  // While a part is held the bar stays expanded; MouseUp collapses it.
  if FPressedPart = sbpNone then
    RequestExpanded(False, ContractDelay);
  if FBox <> nil then
    FBox.ShowIndicators;
end;

procedure TCWSFMXScrollBar.RequestExpanded(const AExpanded: Boolean; const ADelay: Cardinal);
begin
  if AExpanded = FExpanded then
    FPendingChange := False // cancel an opposite change that has not started yet
  else
  begin
    FPendingChange := True;
    FPendingAt := NowMs + ADelay;
  end;
  if FBox <> nil then
    FBox.UpdateTimer;
end;

procedure TCWSFMXScrollBar.StartAnimation(const AExpanded: Boolean);
begin
  FExpanded := AExpanded;
  FExpandFrom := FExpand;
  FChromeFrom := FChrome;
  FAnimStart := NowMs;
  FAnimating := True;
end;

procedure TCWSFMXScrollBar.ResetExpanded;
begin
  FPendingChange := False;
  if FExpanded or (FExpand > 0) or (FChrome > 0) then
    StartAnimation(False);
end;

procedure TCWSFMXScrollBar.SetExpanded(const AExpanded: Boolean);
begin
  FPendingChange := False;
  FAnimating := False;
  FExpanded := AExpanded;
  FExpand := Ord(AExpanded);
  FChrome := Ord(AExpanded);
  Repaint;
end;

function TCWSFMXScrollBar.Tick(const ANow: Double): Boolean;
var
  Elapsed, Target: Single;
begin
  if FPendingChange and (ANow >= FPendingAt) then
  begin
    FPendingChange := False;
    // Without a pointer on the bar (e.g. it left during the delay) stay collapsed.
    StartAnimation(not FExpanded);
  end;
  if FAnimating then
  begin
    Elapsed := ANow - FAnimStart;
    if FExpanded then
      Target := 1
    else
      Target := 0;
    FExpand := FExpandFrom + (Target - FExpandFrom) * EaseExpand(Elapsed / ExpandDuration);
    FChrome := FChromeFrom + (Target - FChromeFrom) * Clamp01(Elapsed / OpacityDuration);
    if Elapsed >= ExpandDuration then
    begin
      FExpand := Target;
      FChrome := Target;
      FAnimating := False;
    end;
    Repaint;
  end;
  DoRepeat(ANow);
  Result := FAnimating or FPendingChange or (FRepeatNext <> 0);
end;

procedure TCWSFMXScrollBar.DrawArrow(const ACanvas: TCanvas; const APart: TCWSFMXScrollBarPart;
  const APalette: TCWSFMXPalette; const AOpacity: Single);
var
  Cell: TRectF;
  Glyph: string;
  Pressed: Boolean;
  Len: Single;
begin
  Len := BarLength;
  // Glyph area: the 12x12 cell without the 4 px padding at the bar end.
  if FVertical then
  begin
    if APart = sbpDecreaseArrow then
    begin
      Cell := TRectF.Create(0, WinUIScrollBarArrowPadding, Width, WinUIScrollBarArrowSize);
      Glyph := WinUIScrollBarGlyphUp;
    end
    else
    begin
      Cell := TRectF.Create(0, Len - WinUIScrollBarArrowSize, Width, Len - WinUIScrollBarArrowPadding);
      Glyph := WinUIScrollBarGlyphDown;
    end;
  end
  else if APart = sbpDecreaseArrow then
  begin
    Cell := TRectF.Create(WinUIScrollBarArrowPadding, 0, WinUIScrollBarArrowSize, Height);
    Glyph := WinUIScrollBarGlyphLeft;
  end
  else
  begin
    Cell := TRectF.Create(Len - WinUIScrollBarArrowSize, 0, Len - WinUIScrollBarArrowPadding, Height);
    Glyph := WinUIScrollBarGlyphRight;
  end;

  // A RepeatButton whose pointer left during capture is back in Normal state.
  Pressed := (FPressedPart = APart) and (FHoverPart = APart);
  if not FBox.GetScrollBarsEnabled then
    ACanvas.Fill.Color := APalette.ControlStrongFillDisabled
  else if FHoverPart = APart then
    ACanvas.Fill.Color := APalette.TextFillSecondary
  else
    ACanvas.Fill.Color := APalette.ControlStrongFillDefault;
  ACanvas.Fill.Kind := TBrushKind.Solid;
  ACanvas.Font.Family := SymbolFontFamily;
  if Pressed then
    ACanvas.Font.Size := WinUIScrollBarArrowFontSize * WinUIScrollBarArrowPressedScale
  else
    ACanvas.Font.Size := WinUIScrollBarArrowFontSize;
  ACanvas.Font.Style := [];
  // Generous box: the glyph is centered on the cell, not clipped by it.
  Cell.Inflate(6, 6);
  ACanvas.FillText(Cell, Glyph, False, AOpacity, [], TTextAlign.Center, TTextAlign.Center);
end;

procedure TCWSFMXScrollBar.Paint;
var
  Palette: TCWSFMXPalette;
  Alpha, ThumbStart, ThumbLength, Near, Far, Thickness: Single;
  R: TRectF;
begin
  if (FBox = nil) or (csDesigning in ComponentState) then
    Exit;
  Alpha := FBox.GetIndicatorOpacity;
  if Alpha <= 0 then
    Exit;
  Palette := FBox.GetPalette;
  // Disabled ScrollBar: Root.Opacity 0.5 and the thumb faded out.
  if not FBox.GetScrollBarsEnabled then
    Alpha := Alpha * 0.5;

  // Track and arrows (expanded state only).
  if FChrome > 0 then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Palette.AcrylicBackgroundFillDefaultFallback;
    Canvas.FillRect(LocalRect, WinUIScrollBarTrackRadius, WinUIScrollBarTrackRadius, AllCorners,
      Alpha * FChrome);
    DrawArrow(Canvas, sbpDecreaseArrow, Palette, Alpha * FChrome);
    DrawArrow(Canvas, sbpIncreaseArrow, Palette, Alpha * FChrome);
  end;

  // Thumb: 2 px line 3 px from the outer edge (collapsed) growing to a
  // centered 6 px pill (expanded); the outer side stays at 9.
  if not FBox.GetScrollBarsEnabled or not GetThumb(ThumbStart, ThumbLength) then
    Exit;
  Thickness := 2 + 4 * FExpand;
  Far := WinUIScrollBarSize - WinUIScrollBarThumbInset;
  Near := Far - Thickness;
  if FVertical then
    R := TRectF.Create(Near, ThumbStart + WinUIScrollBarThumbInset, Far,
      ThumbStart + ThumbLength - WinUIScrollBarThumbInset)
  else
    R := TRectF.Create(ThumbStart + WinUIScrollBarThumbInset, Near,
      ThumbStart + ThumbLength - WinUIScrollBarThumbInset, Far);
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := Palette.ControlStrongFillDefault;
  Canvas.FillRect(R, Thickness / 2, Thickness / 2, AllCorners, Alpha);
end;

{ TCWSFMXScrollContent }

constructor TCWSFMXScrollContent.Create(AOwner: TComponent);
begin
  inherited;
  // TScrollContent turns ClipChildren on: that is a layer as large as the
  // view. PaintChildren clips without it; IsVisibleChild still skips the
  // children outside the view.
  ClipChildren := False;
end;

destructor TCWSFMXScrollContent.Destroy;
begin
  FClip.Free;
  inherited;
end;

procedure TCWSFMXScrollContent.PaintChildren;
var
  R: TRectF;
begin
  if FClip = nil then
    FClip := TCWSFMXRoundedClip.Create;
  R := ClipRect;
  FClip.BeginClip(Canvas, AbsoluteMatrix, R, R, TCWSFMXCornerRadii.Uniform(0));
  try
    inherited;
  finally
    FClip.EndClip;
  end;
end;

procedure TCWSFMXScrollContent.DoRealign;
var
  R: TRectF;
  SaveDisableAlign: Boolean;
begin
  { The column follows the width the content area has now, so the children
    get it in this same pass - also when the box lays out its content for a
    new size (InternalAlign) or for the snapshot of a Frame transition. }
  if ScrollBox is TCWSFMXScrollBox then
  begin
    R := TCWSFMXScrollBox(ScrollBox).ContentPadding(Width);
    if not R.EqualsTo(Padding.Rect, TEpsilon.Position) then
    begin
      // The Realign of the padding change is this one.
      SaveDisableAlign := FDisableAlign;
      FDisableAlign := True;
      try
        Padding.Rect := R;
      finally
        FDisableAlign := SaveDisableAlign;
      end;
    end;
  end;
  inherited;
end;

{ TCWSFMXScrollBox }

function TCWSFMXScrollBox.CreateScrollContent: TScrollContent;
begin
  Result := TCWSFMXScrollContent.Create(Self);
end;

procedure TCWSFMXScrollBox.SetClipContent(const Value: Boolean);
begin
  if FClipContent <> Value then
  begin
    FClipContent := Value;
    Repaint;
  end;
end;

procedure TCWSFMXScrollBox.PaintChildren;
var
  Border, Shape: TRectF;
  Inner: TCWSFMXCornerRadii;
begin
  if not FClipContent then
  begin
    inherited;
    PaintFocusVisual;
    Exit;
  end;
  if FChildClip = nil then
    FChildClip := TCWSFMXRoundedClip.Create;
  // The inner edge of the border: rounded corners cut the content too.
  Border := FBorderThickness.AsRect;
  Inner := TCWSFMXCornerRadii.Create(FCornerRadius).Fit(TSizeF.Create(Width, Height)).Deflate(Border);
  Shape := TRectF.Create(Border.Left, Border.Top, Width - Border.Right, Height - Border.Bottom);
  FChildClip.BeginClip(Canvas, AbsoluteMatrix, LocalRect, Shape, Inner);
  try
    inherited;
  finally
    FChildClip.EndClip;
  end;
  // Over the content and the bars, outside the clip.
  PaintFocusVisual;
end;


constructor TCWSFMXScrollBox.Create(AOwner: TComponent);
begin
  inherited;
  FSmoothScrolling := True;
  // WinUI ScrollViewer IsTabStop = False: focusable only when TabStop is set.
  CanFocus := True;
  TabStop := False;
  // The FMX clip (a layer) stays off; PaintChildren clips.
  inherited ClipChildren := False;
  FClipContent := True;
  FFillColor := TAlphaColors.Null;
  FBorderColor := TAlphaColors.Null;
  FCornerRadius := TCWSFMXCornerRadius.Create;
  FCornerRadius.OnChange := ShapeChanged;
  FBorderThickness := TCWSFMXThickness.Create;
  FBorderThickness.OnChange := ShapeChanged;
  FVBar := TCWSFMXScrollBar.CreateForBox(Self, True);
  FVBar.Parent := Self;
  FHBar := TCWSFMXScrollBar.CreateForBox(Self, False);
  FHBar.Parent := Self;
  if not (csDesigning in ComponentState) then
  begin
    FTimer := TTimer.Create(nil);
    FTimer.Interval := IdleInterval;
    FTimer.OnTimer := TimerTick;
    FTimer.Enabled := True;
  end;
end;

destructor TCWSFMXScrollBox.Destroy;
begin
  TCWSFMXAnimator.Unsubscribe(AnimTick);
  FreeAndNil(FTimer);
  inherited;
  FCornerRadius.Free;
  FChildClip.Free;
  FBorderThickness.Free;
end;

procedure TCWSFMXScrollBox.ShapeChanged(Sender: TObject);
var
  Inset: TRectF;
begin
  // With the rounded clip the content may reach into the corners (they cut
  // it, as in WinUI); without it the content keeps out of them.
  if RoundedClipAvailable then
    Inset := FBorderThickness.AsRect
  else
    Inset := RoundRectContentInset(FCornerRadius, FBorderThickness.AsRect);
  if not Inset.EqualsTo(FContentInset) then
  begin
    FContentInset := Inset;
    // The content area ('content' of the style) carries the inset as margins,
    // which TCustomScrollBox reads in ApplyStyle: rebuild the style.
    if not (csLoading in ComponentState) and not (csDestroying in ComponentState) then
    begin
      NeedStyleLookup;
      ApplyStyleLookup;
      RealignContent;
    end;
  end;
  LayoutBars;
  Repaint;
end;

procedure TCWSFMXScrollBox.Loaded;
begin
  inherited;
  // Properties streamed in: build the style with the final content inset.
  FContentInset := TRectF.Empty;
  ShapeChanged(nil);
end;

procedure TCWSFMXScrollBox.SetCornerRadius(const Value: TCWSFMXCornerRadius);
begin
  FCornerRadius.Assign(Value);
end;

procedure TCWSFMXScrollBox.SetBorderThickness(const Value: TCWSFMXThickness);
begin
  FBorderThickness.Assign(Value);
end;

procedure TCWSFMXScrollBox.SetSurface(const Value: TCWSFMXSurface);
begin
  if FSurface <> Value then
  begin
    FSurface := Value;
    Repaint;
  end;
end;

procedure TCWSFMXScrollBox.SetFillColor(const Value: TAlphaColor);
begin
  if FFillColor <> Value then
  begin
    FFillColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXScrollBox.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXScrollBox.Paint;
var
  FillColor, StrokeColor: TAlphaColor;
begin
  SurfaceColors(FSurface, Palette, FFillColor, FBorderColor, FillColor, StrokeColor);
  if FBorderThickness.IsEmpty then
    StrokeColor := TAlphaColors.Null;
  if (TAlphaColorRec(FillColor).A > 0) or (TAlphaColorRec(StrokeColor).A > 0) then
    DrawRoundRectBorder(Canvas, SnapToPixels(LocalRect), FCornerRadius, FBorderThickness.AsRect,
      FillColor, StrokeColor, AbsoluteOpacity);
  inherited; // design-time frame
end;

function TCWSFMXScrollBox.GetStyleObject(const Clone: Boolean): TFmxObject;
var
  Root, ContentArea: TLayout;
begin
  // Clone = False asks for a shared prototype that FMX does not free; a fresh
  // tree would leak, so that path is left to the style book.
  if (StyleLookup <> '') or not Clone then
    Exit(inherited GetStyleObject(Clone));
  // The WinUI ScrollViewer has no background and overlay bars: a bare
  // viewport ('content') is all that TCustomScrollBox needs. Independent of
  // the style book, so no style can add its own bars or background.
  Root := TLayout.Create(nil);
  Root.Align := TAlignLayout.Contents;
  ContentArea := TLayout.Create(Root);
  ContentArea.StyleName := 'content';
  ContentArea.Align := TAlignLayout.Client;
  // Keeps the rectangular content clip inside the border and rounded corners.
  ContentArea.Margins.Rect := FContentInset;
  ContentArea.Parent := Root;
  Result := Root;
end;

function TCWSFMXScrollBox.IsAddToContent(const AObject: TFmxObject): Boolean;
begin
  Result := not (AObject is TCWSFMXScrollBar) and inherited IsAddToContent(AObject);
end;

function TCWSFMXScrollBox.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXScrollBox.PaletteChanged;
begin
  FPaletteValid := False;
  FVBar.Repaint;
  FHBar.Repaint;
end;

procedure TCWSFMXScrollBox.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FPointerArea) then
    FPointerArea := nil;
end;

procedure TCWSFMXScrollBox.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXScrollBox.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXScrollBox.EnabledChanged;
begin
  inherited;
  FVBar.Repaint;
  FHBar.Repaint;
end;

procedure TCWSFMXScrollBox.GetScrollInfo(const AVertical: Boolean; out APosition, ARange,
  AViewport, AExtent: Single);
var
  Bounds: TRectF;
begin
  Bounds := ContentBounds;
  if AVertical then
  begin
    AViewport := ClientHeight;
    AExtent := Bounds.Height;
    ARange := Max(0, Bounds.Bottom - AViewport - Bounds.Top);
    APosition := ViewportPosition.Y - Bounds.Top;
  end
  else
  begin
    AViewport := ClientWidth;
    AExtent := Bounds.Width;
    ARange := Max(0, Bounds.Right - AViewport - Bounds.Left);
    APosition := ViewportPosition.X - Bounds.Left;
  end;
end;

procedure TCWSFMXScrollBox.SetScrollPosition(const AVertical: Boolean; const APosition: Single);
begin
  // An explicit position wins over a running wheel animation.
  FWheelActive := False;
  MoveTo(AVertical, APosition);
end;

procedure TCWSFMXScrollBox.MoveTo(const AVertical: Boolean; const APosition: Single);
var
  Pos, Range, Viewport, Extent: Single;
  Bounds: TRectF;
begin
  GetScrollInfo(AVertical, Pos, Range, Viewport, Extent);
  Bounds := ContentBounds;
  if AVertical then
    ViewportPosition := TPointF.Create(ViewportPosition.X, Bounds.Top + EnsureRange(APosition, 0, Range))
  else
    ViewportPosition := TPointF.Create(Bounds.Left + EnsureRange(APosition, 0, Range), ViewportPosition.Y);
end;

procedure TCWSFMXScrollBox.StopWheel;
begin
  FWheelActive := False;
end;

function TCWSFMXScrollBox.GetIndicatorOpacity: Single;
begin
  Result := FIndicator;
end;

function TCWSFMXScrollBox.GetScrollBarsEnabled: Boolean;
begin
  Result := AbsoluteEnabled;
end;

procedure TCWSFMXScrollBox.ScrollBy(const Dx, Dy: Single);
var
  Pos, Range, Viewport, Extent: Single;
begin
  FWheelActive := False;
  if Dy <> 0 then
  begin
    GetScrollInfo(True, Pos, Range, Viewport, Extent);
    SetScrollPosition(True, Pos - Dy);
  end;
  if Dx <> 0 then
  begin
    GetScrollInfo(False, Pos, Range, Viewport, Extent);
    SetScrollPosition(False, Pos - Dx);
  end;
end;

procedure TCWSFMXScrollBox.BringIntoView(const AControl: TControl);
const
  // Room for the focus visual (3 px outside the control) and a little air.
  ViewMargin = 4;

  // How far the viewport has to move along one axis (0 = already visible).
  function Offset(const ALow, AHigh, AViewLow, AViewHigh: Single): Single;
  begin
    Result := 0;
    if (ALow <= AViewLow) and (AHigh >= AViewHigh) then
      Exit;
    if ALow < AViewLow + ViewMargin then
      Result := ALow - (AViewLow + ViewMargin)
    else if AHigh > AViewHigh - ViewMargin then
      // Never so far that the start of the control leaves the viewport.
      Result := Min(AHigh - (AViewHigh - ViewMargin), ALow - (AViewLow + ViewMargin));
  end;

var
  View: TControl;
  TopLeft, BottomRight: TPointF;
  Dx, Dy: Single;
begin
  if (AControl = nil) or (AControl = Self) or ([csLoading, csDestroying, csDesigning] * ComponentState <> []) then
    Exit;
  View := ContentLayout;
  if View = nil then
    View := Self;
  if (View.Width <= 0) or (View.Height <= 0) then
    Exit;
  TopLeft := View.AbsoluteToLocal(AControl.LocalToAbsolute(TPointF.Zero));
  BottomRight := View.AbsoluteToLocal(AControl.LocalToAbsolute(TPointF.Create(AControl.Width, AControl.Height)));
  Dx := 0;
  Dy := 0;
  if ScrollDirections in [TScrollDirections.Both, TScrollDirections.Vertical] then
    Dy := Offset(TopLeft.Y, BottomRight.Y, 0, View.Height);
  if ScrollDirections in [TScrollDirections.Both, TScrollDirections.Horizontal] then
    Dx := Offset(TopLeft.X, BottomRight.X, 0, View.Width);
  if (Abs(Dx) >= 0.5) or (Abs(Dy) >= 0.5) then
    ScrollBy(-Dx, -Dy);
end;

function TCWSFMXScrollBox.GetXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
begin
  Result := FXYFocusKeyboardNavigation;
end;

procedure TCWSFMXScrollBox.AfterDialogKey(var Key: Word; Shift: TShiftState);
var
  Form: TCommonCustomForm;
  Focused, P: TFmxObject;
begin
  // Children first: an inner directional area moves the focus before this one
  // and an inner box scrolls before this one (WinUI scroll chaining).
  inherited;
  XYFocusKeyDown(Self, Key, Shift);
  if (Key = 0) or (Shift * [ssShift, ssAlt, ssCtrl, ssCommand] <> []) or
    (Root = nil) or not (Root.GetObject is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(Root.GetObject);
  if Form.Focused = nil then
    Exit;
  Focused := Form.Focused.GetObject;
  // The keys reach the box when it has the focus itself or when a control
  // inside it leaves them unhandled (WinUI routes KeyDown up to the
  // ScrollViewer). Text boxes keep their caret keys.
  if Supports(Focused, ITextInput) then
    Exit;
  P := Focused;
  while (P <> nil) and (P <> Self) do
    P := P.Parent;
  if (P = Self) and ScrollForKey(Key) then
  begin
    if Focused = Self then
      FFocusVisual := True;
    Key := 0;
  end;
end;

function TCWSFMXScrollBox.GetCanFocus: Boolean;
begin
  // WinUI ScrollViewer.IsTabStop: no focus (Tab or click) unless TabStop.
  Result := inherited GetCanFocus and TabStop;
end;

procedure TCWSFMXScrollBox.DoEnter;
begin
  inherited;
  // Tab shows the focus visual, code only after a key, a click never
  // (FocusState.Pointer); the return of the form activation: see DoActivate.
  if not FDeactivated then
    FFocusVisual := not MouseLeftButtonDown and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXScrollBox.DoExit;
begin
  inherited;
  if not FDeactivated then
    FFocusVisual := False;
  Repaint;
end;

procedure TCWSFMXScrollBox.DoDeactivate;
begin
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXScrollBox.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXScrollBox.AnimateTo(const AVertical: Boolean; const ATarget: Single);
var
  Pos, Range, Viewport, Extent: Single;
begin
  GetScrollInfo(AVertical, Pos, Range, Viewport, Extent);
  if FSmoothScrolling then
  begin
    FWheelVertical := AVertical;
    FWheelFrom := Pos;
    FWheelTarget := EnsureRange(ATarget, 0, Range);
    FWheelStart := NowMs;
    FWheelActive := True;
    UpdateTimer;
  end
  else
    SetScrollPosition(AVertical, ATarget);
  ShowIndicators;
end;

function TCWSFMXScrollBox.ScrollForKey(const AKey: Word): Boolean;
const
  // ScrollContentPresenter: ScrollViewerLineDelta.
  LineDelta = 16;
var
  VPos, VRange, VView, HPos, HRange, HView, Extent: Single;
  CanV, CanH: Boolean;

  // Current position of an axis, or the target of a running animation, so
  // repeated keys add up as the wheel does.
  function Base(const AVertical: Boolean; const APos: Single): Single;
  begin
    if FWheelActive and (FWheelVertical = AVertical) then
      Result := FWheelTarget
    else
      Result := APos;
  end;

  function Go(const AVertical: Boolean; const APos, ARange, ATarget: Single): Boolean;
  begin
    Result := Abs(EnsureRange(ATarget, 0, ARange) - APos) >= 0.5;
    if Result then
      AnimateTo(AVertical, ATarget);
  end;

begin
  Result := False;
  if not AbsoluteEnabled then
    Exit;
  GetScrollInfo(True, VPos, VRange, VView, Extent);
  GetScrollInfo(False, HPos, HRange, HView, Extent);
  CanV := (ScrollDirections <> TScrollDirections.Horizontal) and (VRange > 0);
  CanH := (ScrollDirections <> TScrollDirections.Vertical) and (HRange > 0);
  // WinUI ScrollViewer: arrows one line, PageUp / PageDown one viewport,
  // Home / End the start / end (horizontal when there is no vertical scroll).
  case AKey of
    vkUp:
      Result := CanV and Go(True, VPos, VRange, Base(True, VPos) - LineDelta);
    vkDown:
      Result := CanV and Go(True, VPos, VRange, Base(True, VPos) + LineDelta);
    vkLeft:
      Result := CanH and Go(False, HPos, HRange, Base(False, HPos) - LineDelta);
    vkRight:
      Result := CanH and Go(False, HPos, HRange, Base(False, HPos) + LineDelta);
    vkPrior:
      Result := CanV and Go(True, VPos, VRange, Base(True, VPos) - Max(LineDelta, VView));
    vkNext:
      Result := CanV and Go(True, VPos, VRange, Base(True, VPos) + Max(LineDelta, VView));
    vkHome:
      if CanV then
        Result := Go(True, VPos, VRange, 0)
      else
        Result := CanH and Go(False, HPos, HRange, 0);
    vkEnd:
      if CanV then
        Result := Go(True, VPos, VRange, VRange)
      else
        Result := CanH and Go(False, HPos, HRange, HRange);
  end;
end;

procedure TCWSFMXScrollBox.PaintFocusVisual;
const
  // Control.FocusVisualMargin 0: the 2 px + 1 px rings lie inside the bounds.
  PrimaryThickness = 2;
  SecondaryThickness = 1;
var
  R: TRectF;
  Radii: TCWSFMXCornerRadii;
begin
  if not (IsFocused and FFocusVisual) then
    Exit;
  // PaintChildren leaves the canvas in the space of the last child.
  Canvas.SetMatrix(AbsoluteMatrix);
  R := SnapToPixels(LocalRect);
  Radii := TCWSFMXCornerRadii.Create(FCornerRadius).Fit(TSizeF.Create(R.Width, R.Height));
  DrawRoundRectBorder(Canvas, R, Radii, TRectF.Create(PrimaryThickness, PrimaryThickness,
    PrimaryThickness, PrimaryThickness), TAlphaColors.Null, Palette.FocusStrokeOuter, AbsoluteOpacity);
  R.Inflate(-PrimaryThickness, -PrimaryThickness);
  Radii := Radii.Deflate(TRectF.Create(PrimaryThickness, PrimaryThickness, PrimaryThickness,
    PrimaryThickness));
  DrawRoundRectBorder(Canvas, R, Radii, TRectF.Create(SecondaryThickness, SecondaryThickness,
    SecondaryThickness, SecondaryThickness), TAlphaColors.Null, Palette.FocusStrokeInner, AbsoluteOpacity);
end;

function TCWSFMXScrollBox.EnterChildren(AObject: IControl): Boolean;
begin
  Result := inherited EnterChildren(AObject);
  if (AObject <> nil) and (AObject.GetObject is TControl) then
    BringIntoView(TControl(AObject.GetObject));
end;

procedure TCWSFMXScrollBox.DefineProperties(Filer: TFiler);
begin
  inherited;
  // Removed options: read and ignored, never written back.
  Filer.DefineProperty('AutoHide', ReadAutoHide, nil, False);
  Filer.DefineProperty('AutoHideScrollBar', ReadAutoHide, nil, False);
end;

procedure TCWSFMXScrollBox.ReadAutoHide(Reader: TReader);
begin
  Reader.ReadBoolean;
end;

procedure TCWSFMXScrollBox.SetPointerArea(const Value: TControl);
begin
  if FPointerArea <> Value then
  begin
    FPointerArea := Value;
    if Value <> nil then
      Value.FreeNotification(Self);
  end;
end;

function TCWSFMXScrollBox.PointerOverArea: Boolean;
var
  Area: TControl;
  P: TPointF;
begin
  { The pointer counts as "over the box" anywhere in the hover area, also over
    child controls, which get the mouse events themselves. }
  Area := FPointerArea;
  if (Area = nil) or (Area.Scene = nil) or not Area.ParentedVisible then
    Area := Self;
  if (Area.Scene = nil) or not Area.ParentedVisible then
    Exit(False);
  try
    P := Area.ScreenToLocal(Screen.MousePos);
  except
    Exit(False);
  end;
  Result := Area.LocalRect.Contains(P);
end;

procedure TCWSFMXScrollBox.ShowIndicators;
begin
  if (csDesigning in ComponentState) or not (FVBar.Visible or FHBar.Visible) then
    Exit;
  if FIndicator < 1 then
  begin
    // MouseIndicator: instant setters.
    FIndicator := 1;
    FVBar.Repaint;
    FHBar.Repaint;
  end;
  UpdateTimer;
end;

procedure TCWSFMXScrollBox.LayoutBars;
var
  Pos, Range, Viewport, Extent: Single;
  NeedV, NeedH, Design: Boolean;
  Now_: Double;
  Cell: Single;
  Border: TRectF;
  Inner: TCWSFMXCornerRadii;
  ClearTR, ClearBR, ClearBL: Single;

  { Distance from the corner along an edge after which the rounded inner
    edge is at least AMargin away from that edge (circle approximation). }
  function ArcClearance(const ARadius: TPointF; const AMargin: Single): Single;
  var
    R: Single;
  begin
    R := Max(ARadius.X, ARadius.Y);
    if R <= AMargin then
      Result := AMargin
    else
      Result := Max(AMargin, Ceil(R - Sqrt(R * R - Sqr(R - AMargin))));
  end;

begin
  if FLayingOut or (FVBar = nil) or (FHBar = nil) then
    Exit;
  FLayingOut := True;
  try
    Design := csDesigning in ComponentState;
    GetScrollInfo(True, Pos, Range, Viewport, Extent);
    NeedV := ShowScrollBars and not Design and (ScrollDirections <> TScrollDirections.Horizontal) and (Range > 0.5);
    GetScrollInfo(False, Pos, Range, Viewport, Extent);
    NeedH := ShowScrollBars and not Design and (ScrollDirections <> TScrollDirections.Vertical) and (Range > 0.5);
    { A bar that is no longer needed is kept for a moment. Rebuilding the
      content (expanding or collapsing sub items of a navigation view) drops
      the scroll range to zero and restores it in the same millisecond, and
      hiding the bar there and back is the blink that shows up as flicker.
      The timer calls this again, so the bar still goes once the content
      really fits. }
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
    Cell := WinUIScrollBarSize + 2 * WinUIScrollBarMargin;
    // Bars sit inside the border; their ends stay clear of the rounded corners.
    Border := FBorderThickness.AsRect;
    Inner := TCWSFMXCornerRadii.Create(FCornerRadius).Fit(TSizeF.Create(Width, Height)).Deflate(Border);
    ClearTR := ArcClearance(Inner.TopRight, WinUIScrollBarMargin);
    ClearBR := ArcClearance(Inner.BottomRight, WinUIScrollBarMargin);
    ClearBL := ArcClearance(Inner.BottomLeft, WinUIScrollBarMargin);

    FVBar.Visible := NeedV;
    if NeedV then
      FVBar.BoundsRect := SnapToPixels(TRectF.Create(
        Width - Border.Right - WinUIScrollBarMargin - WinUIScrollBarSize,
        Border.Top + ClearTR,
        Width - Border.Right - WinUIScrollBarMargin,
        Max(Border.Top + ClearTR, Height - Border.Bottom -
          IfThen(NeedH, Max(Cell + WinUIScrollBarMargin, ClearBR), ClearBR))));
    FHBar.Visible := NeedH;
    if NeedH then
      FHBar.BoundsRect := SnapToPixels(TRectF.Create(
        Border.Left + ClearBL,
        Height - Border.Bottom - WinUIScrollBarMargin - WinUIScrollBarSize,
        Max(Border.Left + ClearBL, Width - Border.Right -
          IfThen(NeedV, Max(Cell + WinUIScrollBarMargin, ClearBR), ClearBR)),
        Height - Border.Bottom - WinUIScrollBarMargin));
    // The bars always paint above the content.
    FVBar.BringToFront;
    FHBar.BringToFront;
    if not (NeedV or NeedH) then
    begin
      { No bar left on screen: the indicator dies with it, so a bar that comes
        back (the box grows past its content and shrinks again) starts hidden
        instead of fully lit from the activity before it went away. Not while
        the pointer is over the box: expanding or collapsing sub items makes
        the content cross the viewport height, and resetting there would blink
        the bar off and on again under a pointer that never left. }
      if not PointerOverArea then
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

function TCWSFMXScrollBox.SnapToPixels(const ARect: TRectF): TRectF;
var
  Scale: Single;
  TopLeft, BottomRight: TPointF;

  function Snap(const P: TPointF): TPointF;
  begin
    Result := TPointF.Create(Round(P.X * Scale) / Scale, Round(P.Y * Scale) / Scale);
  end;

begin
  // WinUI layout rounding: bar edges on whole device pixels even when the
  // box itself sits on a fractional position.
  Result := ARect;
  if Scene = nil then
    Exit;
  Scale := Scene.GetSceneScale;
  if Scale <= 0 then
    Exit;
  TopLeft := AbsoluteToLocal(Snap(LocalToAbsolute(ARect.TopLeft)));
  BottomRight := AbsoluteToLocal(Snap(LocalToAbsolute(ARect.BottomRight)));
  Result := TRectF.Create(TopLeft, BottomRight);
end;

procedure TCWSFMXScrollBox.DoAbsoluteChanged;
begin
  inherited;
  LayoutBars;
end;

procedure TCWSFMXScrollBox.DoRealign;
begin
  inherited;
  LayoutBars;
end;

procedure TCWSFMXScrollBox.PaddingChanged;
begin
  // Not inherited (Content.Padding := Padding): the content area takes
  // Padding plus the room of the column when it aligns (ContentPadding).
  ContentColumnChanged;
end;

function TCWSFMXScrollBox.ContentPadding(const AWidth: Single): TRectF;
var
  Available, Column, Start: Single;
begin
  Result := Padding.Rect;
  if FContentMaxWidth <= 0 then
    Exit;
  // The content area is as wide as the viewport: the bars lie over it.
  Available := AWidth - Result.Left - Result.Right;
  Column := Min(Available, FContentMaxWidth);
  if Column < Available then
  begin
    Start := AlignInSlot(FContentAlignment, 0, Available, Column);
    Result.Left := Result.Left + Start;
    Result.Right := Result.Right + Available - Column - Start;
  end;
end;

procedure TCWSFMXScrollBox.ContentColumnChanged;
begin
  if (Content is TCWSFMXScrollContent) and ([csLoading, csDestroying] * ComponentState = []) then
    TCWSFMXScrollContent(Content).Realign;
end;

procedure TCWSFMXScrollBox.SetContentMaxWidth(const Value: Single);
begin
  if not SameValue(FContentMaxWidth, Max(0, Value)) then
  begin
    FContentMaxWidth := Max(0, Value);
    ContentColumnChanged;
  end;
end;

procedure TCWSFMXScrollBox.SetContentAlignment(const Value: TCWSFMXHorizontalAlignment);
begin
  if FContentAlignment <> Value then
  begin
    FContentAlignment := Value;
    ContentColumnChanged;
  end;
end;

procedure TCWSFMXScrollBox.Resize;
begin
  inherited;
  LayoutBars;
end;

procedure TCWSFMXScrollBox.ViewportPositionChange(const OldViewportPosition,
  NewViewportPosition: TPointF; const ContentSizeChanged: Boolean);
begin
  inherited;
  if ContentSizeChanged then
    LayoutBars;
  // OnVScrollChange / OnHScrollChange are fired by TCustomScrollBox.InternalAlign.
  if not OldViewportPosition.EqualsTo(NewViewportPosition) then
    ShowIndicators;
  FVBar.Repaint;
  FHBar.Repaint;
end;

procedure TCWSFMXScrollBox.MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
var
  Vertical: Boolean;
  Pos, Range, Viewport, Extent, Step, Base: Single;
begin
  // Not inherited: TCustomScrollBox would scroll with its own step.
  if Assigned(OnMouseWheel) then
    OnMouseWheel(Self, Shift, WheelDelta, Handled);
  if Handled or DisableMouseWheel or (WheelDelta = 0) then
    Exit;

  GetScrollInfo(True, Pos, Range, Viewport, Extent);
  Vertical := (Range > 0) and (ScrollDirections <> TScrollDirections.Horizontal) and
    ([ssShift, ssHorizontal] * Shift = []);
  if not Vertical then
  begin
    GetScrollInfo(False, Pos, Range, Viewport, Extent);
    if (Range <= 0) or (ScrollDirections = TScrollDirections.Vertical) then
      Exit;
  end;

  // ScrollContentPresenter: min(viewport, delta * max(48, 15 % of viewport) / 120).
  Step := Min(Floor(Viewport), Round(Abs(WheelDelta) * Max(48, Round(Viewport * 0.15)) / 120));
  if WheelDelta > 0 then
    Step := -Step;

  if FWheelActive and (FWheelVertical = Vertical) then
    Base := FWheelTarget
  else
    Base := Pos;
  AnimateTo(Vertical, Base + Step);
  ShowIndicators;
  Handled := True;
end;

procedure TCWSFMXScrollBox.DoMouseEnter;
begin
  inherited;
  ShowIndicators;
end;

procedure TCWSFMXScrollBox.PollMouse;
var
  Over: Boolean;
begin
  if (Scene = nil) or not ParentedVisible then
    Exit;
  Over := PointerOverArea or FVBar.PointerOver or FHBar.PointerOver;
  { While the pointer is inside the hover area the bars stay up: every poll
    renews the hide delay, so the 2 s only start to run once it leaves. }
  if Over then
    ShowIndicators;
end;

procedure TCWSFMXScrollBox.UpdateTimer;
begin
  if FTimer = nil then
    Exit;
  SetAnimating(FWheelActive or (FVBar.PressedPart <> sbpNone) or
    (FHBar.PressedPart <> sbpNone));
end;

procedure TCWSFMXScrollBox.SetAnimating(const AOn: Boolean);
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

procedure TCWSFMXScrollBox.AnimTick(const AFrameMs: Double);
begin
  TimerTick(nil);
end;

procedure TCWSFMXScrollBox.TimerTick(Sender: TObject);
var
  Time: Double;
  Elapsed: Single;
  Busy: Boolean;
begin
  // While animating, the animator tick does all the work, once per frame.
  if (Sender <> nil) and FAnimating then
    Exit;
  Time := NowMs;
  PollMouse;
  // A bar waiting out its grace period has to be taken down by the timer.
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

end.
