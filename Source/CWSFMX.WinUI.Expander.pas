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

unit CWSFMX.WinUI.Expander;

{ TCWSFMXExpander - the WinUI 3 Expander (microsoft-ui-xaml controls/dev/
  Expander: Expander.xaml, Expander_themeresources.xaml, Expander.cpp,
  Expander.idl) for FMX (no styles, no Skia).

  Template and tokens:
  - the header is a ToggleButton (ExpanderHeaderDownStyle), MinHeight 48
    (ExpanderMinHeight), Padding 16,0,0,0 (ExpanderHeaderPadding), background
    ExpanderHeaderBackground = CardBackgroundFillColorDefault inside a 1 px
    ExpanderHeaderBorderBrush = CardStrokeColorDefault, ControlCornerRadius 4
    (top corners only while expanded down, bottom corners only while
    expanded up); the header text is TextFillColorPrimary (14 px, Segoe UI
    Variable Text), TextFillColorDisabled when disabled;
  - the chevron sits in a 32 x 32 border (ExpanderChevronButtonSize, margin
    20,0,8,0, ControlCornerRadius) whose background is
    SubtleFillColorTransparent, SubtleFillColorSecondary under the pointer and
    SubtleFillColorTertiary while pressed; the glyph is the 12 px
    AnimatedChevronUpDownSmall (fallback E70D / E70E): down while collapsed,
    up while expanded (the other way round for ExpandDirection = Up);
  - the content is a Border with ExpanderContentBackground =
    CardBackgroundFillColorSecondary, ExpanderContentBorderBrush =
    CardStrokeColorDefault, border 1,0,1,1 (ExpanderContentDownBorderThickness;
    1,1,1,0 for Up), the bottom corners rounded (the top ones for Up),
    Padding 16 (ExpanderContentPadding) and MinHeight 48;
  - expanding (ExpandDown / ExpandUp storyboards) the full height is taken at
    once and the content slides in from behind the header over 333 ms
    (KeySpline 0,0,0,1), clipped to its own row; collapsing (CollapseUp /
    CollapseDown) it slides back over 167 ms (KeySpline 1,1,0,1) and the row
    is removed at 167 ms (Down) or 200 ms (Up);
  - the chevron animation was recorded on WinUI Gallery (the Lottie source is
    not in the repository): it holds (190 ms before turning up, 240 ms
    before turning down), moves 2 px in the direction it points over ~45 ms,
    then turns 180 degrees through "<" (clockwise from down to up,
    counter-clockwise back) while it returns, ~95 ms, ease-out;
  - Space (on release) and Enter toggle the header, which is the tab stop
    (the Expander itself is not, IsTabStop False); the focus visual is the
    2 + 1 px ring 3 px around the header.
  WinUI does not bring the expander into view when it expands (Expander.cpp
  has no StartBringIntoView); a focused header in a TCWSFMXScrollBox is
  brought into view by the scroll box as for any control.

  USAGE

  Drop a TCWSFMXExpander (palette page CWStudio_Panels), set Header, then
  drop controls on it: they go into the content area (they are stored as
  children of the expander). Position them inside the content with Position
  or Align; Padding (16 by default) is the padding of the content area.
  The height follows the content: ContentHeight = 0 sizes the content area to
  its controls (lowest bottom edge + Padding.Bottom, at least 48 px);
  resizing an expanded expander in the designer sets ContentHeight. While
  collapsed the expander is 48 px high and the content controls are hidden
  (and skipped by Tab).

  In code:

    Exp := TCWSFMXExpander.Create(Self);
    Exp.Parent := Layout1;
    Exp.Align := TAlignLayout.Top;
    Exp.Header := 'This text is in the header';
    Lbl := TCWSFMXTextBlock.Create(Self);
    Lbl.Text := 'This is in the content';
    Lbl.Parent := Exp;            // goes into the content area
    Exp.IsExpanded := True; }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator;

const
  // Expander_themeresources.xaml
  WinUIExpanderMinHeight = 48;                    // ExpanderMinHeight
  WinUIExpanderHeaderPaddingLeft = WinUISpacingCard; // ExpanderHeaderPadding 16,0,0,0
  WinUIExpanderChevronButtonSize = WinUIControlHeight; // ExpanderChevronButtonSize 32
  WinUIExpanderChevronMarginLeft = 20;            // ExpanderChevronMargin 20,0,8,0
  WinUIExpanderChevronMarginRight = WinUISpacingControls;
  WinUIExpanderChevronGlyphSize = 12;             // ExpanderChevronGlyphSize
  WinUIExpanderContentPadding = WinUISpacingCard; // ExpanderContentPadding 16
  WinUIExpanderFontSize = WinUIControlFontSize;   // ControlContentThemeFontSize
  WinUIExpanderFocusMargin = 3;                   // FocusVisualMargin -3
  // Expander.xaml storyboards
  WinUIExpanderExpandMs = 333;                    // ExpandDown / ExpandUp, KeySpline 0,0,0,1
  WinUIExpanderCollapseMs = 167;                  // CollapseUp / CollapseDown, KeySpline 1,1,0,1
  WinUIExpanderCollapseUpHideMs = 167;            // CollapseUp: Visibility Collapsed at 0.167
  WinUIExpanderCollapseDownHideMs = 200;          // CollapseDown: Visibility Collapsed at 0.2
  // AnimatedChevronUpDownSmall, recorded on WinUI Gallery (frames ~16 ms apart).
  WinUIExpanderChevronHoldUpMs = 190;     // turning up (Lottie Off -> On)
  WinUIExpanderChevronHoldDownMs = 240;   // turning down (On -> Off)
  WinUIExpanderChevronShiftMs = 45;
  WinUIExpanderChevronTurnMs = 95;
  WinUIExpanderChevronShift = 2;

  { The chevron at rest, 100 % scale, measured on WinUI Gallery: 8 x 6
    pixels, 2 px from the left of the 12 px icon box and 3 px from its top.
    Composition rasterizes the light glyph on a dark header and the dark glyph
    on a light header differently (the light theme one is symmetric and
    coarser), so each theme has its own coverage. }
  WinUIExpanderChevronInkWidth = 8;
  WinUIExpanderChevronInkHeight = 6;
  WinUIExpanderChevronDownCoverageLight: array[0..WinUIExpanderChevronInkHeight - 1,
    0..WinUIExpanderChevronInkWidth - 1] of Single = (
    (0.111, 0, 0, 0, 0, 0, 0, 0.094),
    (0.735, 0.561, 0, 0, 0, 0, 0.437, 0.829),
    (0.049, 0.766, 0.561, 0, 0, 0.437, 0.905, 0.156),
    (0, 0.049, 0.766, 0.561, 0.437, 0.905, 0.156, 0),
    (0, 0, 0.049, 0.766, 0.905, 0.156, 0, 0),
    (0, 0, 0, 0, 0, 0, 0, 0));
  WinUIExpanderChevronUpCoverageLight: array[0..WinUIExpanderChevronInkHeight - 1,
    0..WinUIExpanderChevronInkWidth - 1] of Single = (
    (0, 0, 0, 0.049, 0.049, 0, 0, 0),
    (0, 0, 0.094, 0.842, 0.842, 0.094, 0, 0),
    (0, 0.094, 0.842, 0.561, 0.437, 0.842, 0.094, 0),
    (0.094, 0.842, 0.561, 0, 0, 0.437, 0.842, 0.094),
    (0.780, 0.561, 0, 0, 0, 0, 0.437, 0.780),
    (0.111, 0, 0, 0, 0, 0, 0, 0.094));
  WinUIExpanderChevronDownCoverage: array[0..WinUIExpanderChevronInkHeight - 1,
    0..WinUIExpanderChevronInkWidth - 1] of Single = (
    (0.311, 0, 0, 0, 0, 0, 0, 0.222),
    (0.778, 0.524, 0, 0, 0, 0, 0.443, 0.854),
    (0.066, 0.764, 0.538, 0, 0, 0.453, 0.844, 0.142),
    (0, 0.052, 0.755, 0.547, 0.462, 0.835, 0.132, 0),
    (0, 0, 0.042, 0.741, 0.825, 0.123, 0, 0),
    (0, 0, 0, 0, 0.009, 0, 0, 0));
  WinUIExpanderChevronUpCoverage: array[0..WinUIExpanderChevronInkHeight - 1,
    0..WinUIExpanderChevronInkWidth - 1] of Single = (
    (0, 0, 0, 0.009, 0, 0, 0, 0),
    (0, 0, 0.108, 0.811, 0.783, 0.085, 0, 0),
    (0, 0.118, 0.821, 0.476, 0.505, 0.797, 0.094, 0),
    (0.127, 0.830, 0.467, 0, 0, 0.491, 0.807, 0.108),
    (0.840, 0.458, 0, 0, 0, 0, 0.481, 0.821),
    (0.203, 0, 0, 0, 0, 0, 0, 0.274));

type
  /// <summary>Which way the content opens (WinUI ExpandDirection).</summary>
  TCWSFMXExpandDirection = (
    /// <summary>The content opens under the header.</summary>
    edDown,
    /// <summary>The content opens above the header (the header stays at the bottom).</summary>
    edUp);

  TCWSFMXExpander = class;

  /// <summary>Holds the content controls of a TCWSFMXExpander (they are stored
  /// as children of the expander) and clips them to the content row while the
  /// content slides.</summary>
  TCWSFMXExpanderContent = class(TContent)
  private
    FExpander: TCWSFMXExpander;
    FClip: TRectF;
  protected
    function GetClipRect: TRectF; override;
    procedure DoRealign; override;
    procedure ContentChanged; override;
  end;

  /// <summary>WinUI 3 Expander: a header that shows or hides the content under
  /// (or above) it.</summary>
  TCWSFMXExpander = class(TControl, ICWSFMXPaletteClient)
  private
    FContent: TCWSFMXExpanderContent;
    FHeader: string;
    FIsExpanded: Boolean;
    FExpandDirection: TCWSFMXExpandDirection;
    FAnimations: Boolean;
    FContentHeight: Single;
    FHeaderFillColor: TAlphaColor;
    FContentFillColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FOnExpanding: TNotifyEvent;
    FOnCollapsed: TNotifyEvent;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FCreating: Boolean;
    FLayingOut: Boolean;
    FLaidHeight: Single;
    FHot: Boolean;
    FDown: Boolean;
    FKeyDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FAnimating: Boolean;
    FAnimExpand: Boolean;
    FAnimStart: Double;
    FTimer: TCWSFMXAnimationTimer;
    procedure SetHeader(const AValue: string);
    procedure SetIsExpanded(const AValue: Boolean);
    procedure SetExpandDirection(const AValue: TCWSFMXExpandDirection);
    procedure SetContentHeight(const AValue: Single);
    procedure SetHeaderFillColor(const AValue: TAlphaColor);
    procedure SetContentFillColor(const AValue: TAlphaColor);
    procedure SetBorderColor(const AValue: TAlphaColor);
    procedure SetTextColor(const AValue: TAlphaColor);
    function GetPalette: TCWSFMXPalette;
    function IsContentHeightStored: Boolean;
    procedure TimerTick(Sender: TObject);
    procedure SetHot(const AValue: Boolean);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>Milliseconds since the running animation started.</summary>
    function AnimElapsed: Double;
    /// <summary>The content row is part of the layout (expanded, or collapsing
    /// before the row is removed).</summary>
    function ContentShown: Boolean;
    /// <summary>Slide of the content box (px, + = down) at this moment.</summary>
    function ContentOffset(const ARowHeight: Single): Single;
    /// <summary>Header rectangle in local coordinates.</summary>
    function HeaderRect: TRectF;
    /// <summary>Content row (where the content box lies when at rest).</summary>
    function ContentRowRect: TRectF;
    function ChevronButtonRect: TRectF;
    /// <summary>The 12 x 12 box of the chevron glyph.</summary>
    function ChevronGlyphRect: TRectF;
    function HeaderRadii: TCWSFMXCornerRadii;
    function ContentBorder: TRectF;
    procedure DrawChevron(const ACanvas: TCanvas; const AColor: TAlphaColor; const AOpacity: Single);
    procedure LayoutAll;
    function IsVerticalFill: Boolean;
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
    procedure DoRealign; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure PaddingChanged; override;
    procedure DoAddObject(const AObject: TFmxObject); override;
    procedure DoRemoveObject(const AObject: TFmxObject); override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DblClick; override;
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    procedure DoExpanding; virtual;
    procedure DoCollapsed; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>The content controls follow the header in the tab order.</summary>
    function GetTabList: ITabList; override;
    /// <summary>Height of the content area (with its border) at the current
    /// width: ContentHeight, or fitted to the content controls.</summary>
    function ContentBoxHeight: Single;
    /// <summary>Height when collapsed (the header) / expanded.</summary>
    function CollapsedHeight: Single;
    function ExpandedHeight: Single;
    /// <summary>Toggles IsExpanded (what a click on the header does).</summary>
    procedure Toggle;
    /// <summary>The host of the content controls.</summary>
    property ContentHost: TCWSFMXExpanderContent read FContent;
    property Palette: TCWSFMXPalette read GetPalette;
    /// <summary>True while the keyboard focus visual is shown.</summary>
    property FocusVisual: Boolean read FFocusVisual;
  published
    /// <summary>Text of the header.</summary>
    property Header: string read FHeader write SetHeader;
    /// <summary>The content is shown.</summary>
    property IsExpanded: Boolean read FIsExpanded write SetIsExpanded default False;
    /// <summary>Down: the content opens under the header; Up: above it.</summary>
    property ExpandDirection: TCWSFMXExpandDirection read FExpandDirection write SetExpandDirection
      default edDown;
    /// <summary>The content slides in and out, the chevron turns.</summary>
    property Animations: Boolean read FAnimations write FAnimations default True;
    /// <summary>Height of the content area with its border; 0 = fit the
    /// content controls (at least 48).</summary>
    property ContentHeight: Single read FContentHeight write SetContentHeight stored IsContentHeightStored;
    /// <summary>Header background; Null = CardBackgroundFillDefault.</summary>
    property HeaderFillColor: TAlphaColor read FHeaderFillColor write SetHeaderFillColor
      default TAlphaColors.Null;
    /// <summary>Content background; Null = CardBackgroundFillSecondary.</summary>
    property ContentFillColor: TAlphaColor read FContentFillColor write SetContentFillColor
      default TAlphaColors.Null;
    /// <summary>Border of the header and the content; Null = CardStrokeDefault.</summary>
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default TAlphaColors.Null;
    /// <summary>Header text and chevron; Null = TextFillPrimary.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor default TAlphaColors.Null;
    /// <summary>Raised when the expander starts to expand (WinUI Expanding).</summary>
    property OnExpanding: TNotifyEvent read FOnExpanding write FOnExpanding;
    /// <summary>Raised when the expander has collapsed (WinUI Collapsed).</summary>
    property OnCollapsed: TNotifyEvent read FOnCollapsed write FOnCollapsed;
    property Align;
    property Anchors;
    property CanFocus default True;
    property Cursor;
    property Enabled;
    property Height;
    property Hint;
    property Margins;
    property Opacity;
    property Padding;
    property ParentShowHint;
    property PopupMenu;
    property Position;
    property ShowHint;
    property Size;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property Width;
    property OnClick;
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
  System.SysUtils, System.Math, System.Math.Vectors, FMX.Ani, FMX.Effects;

{ TCWSFMXExpanderContent }

function TCWSFMXExpanderContent.GetClipRect: TRectF;
begin
  Result := FClip;
end;

procedure TCWSFMXExpanderContent.DoRealign;
begin
  // Aligns the content controls (Align = Top ...), then the expander.
  inherited;
end;

procedure TCWSFMXExpanderContent.ContentChanged;
begin
  inherited;
  // A content control was moved or resized: the fitted height may change.
  if FExpander <> nil then
    FExpander.LayoutAll;
end;

{ TCWSFMXExpander }

constructor TCWSFMXExpander.Create(AOwner: TComponent);
begin
  inherited;
  FAnimations := True;
  FHeaderFillColor := TAlphaColors.Null;
  FContentFillColor := TAlphaColors.Null;
  FBorderColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  AutoCapture := True;
  DisabledOpacity := 1;
  FCreating := True;
  try
    FContent := TCWSFMXExpanderContent.Create(Self);
    FContent.FExpander := Self;
    FContent.Stored := False;
    FContent.Locked := True;
    FContent.ClipChildren := True;
    FContent.HitTest := False;
    FContent.Visible := False;
    FContent.Parent := Self;
    Padding.DefaultValue := TRectF.Create(WinUIExpanderContentPadding, WinUIExpanderContentPadding,
      WinUIExpanderContentPadding, WinUIExpanderContentPadding);
    Padding.Rect := Padding.DefaultValue;
    FContent.Padding.Rect := Padding.Rect;
  finally
    FCreating := False;
  end;
  SetSize(300, WinUIExpanderMinHeight);
  FLaidHeight := WinUIExpanderMinHeight;
end;

destructor TCWSFMXExpander.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TCWSFMXExpander.Loaded;
begin
  inherited;
  LayoutAll;
end;

procedure TCWSFMXExpander.PaddingChanged;
begin
  inherited;
  if FContent <> nil then
  begin
    FContent.Padding.Rect := Padding.Rect;
    LayoutAll;
  end;
end;

procedure TCWSFMXExpander.DoAddObject(const AObject: TFmxObject);
begin
  if FCreating or (FContent = nil) or (AObject = FContent) or not (AObject is TControl) or
    (AObject is TEffect) or (AObject is TAnimation) then
    inherited
  else
  begin
    // Every control dropped on the expander is content.
    FContent.AddObject(AObject);
    // Dropped in the designer: open the content so it can be seen.
    if (csDesigning in ComponentState) and not (csLoading in ComponentState) and not FIsExpanded then
      IsExpanded := True;
    LayoutAll;
  end;
end;

procedure TCWSFMXExpander.DoRemoveObject(const AObject: TFmxObject);
begin
  inherited;
  if not (csDestroying in ComponentState) then
    LayoutAll;
end;

function TCWSFMXExpander.GetTabList: ITabList;
begin
  if FContent <> nil then
    Result := FContent.GetTabList
  else
    Result := inherited GetTabList;
end;

procedure TCWSFMXExpander.SetHeader(const AValue: string);
begin
  if FHeader <> AValue then
  begin
    FHeader := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXExpander.SetIsExpanded(const AValue: Boolean);
begin
  if FIsExpanded = AValue then
    Exit;
  FIsExpanded := AValue;
  if csLoading in ComponentState then
    Exit;
  // WinUI: Expanding before the state changes, Collapsed after it.
  if AValue then
    DoExpanding;
  if FAnimations and not (csDesigning in ComponentState) and Visible and ParentedVisible then
  begin
    FAnimating := True;
    FAnimExpand := AValue;
    FAnimStart := TCWSFMXAnimator.NowMs;
    if FTimer = nil then
    begin
      FTimer := TCWSFMXAnimationTimer.Create(Self);
      FTimer.OnTimer := TimerTick;
    end;
    FTimer.Enabled := True;
  end
  else
  begin
    FAnimating := False;
    if FTimer <> nil then
      FTimer.Enabled := False;
  end;
  LayoutAll;
  Repaint;
  if not AValue then
    DoCollapsed;
end;

procedure TCWSFMXExpander.Toggle;
begin
  IsExpanded := not IsExpanded;
end;

procedure TCWSFMXExpander.DoExpanding;
begin
  if Assigned(FOnExpanding) then
    FOnExpanding(Self);
end;

procedure TCWSFMXExpander.DoCollapsed;
begin
  if Assigned(FOnCollapsed) then
    FOnCollapsed(Self);
end;

procedure TCWSFMXExpander.SetExpandDirection(const AValue: TCWSFMXExpandDirection);
begin
  if FExpandDirection <> AValue then
  begin
    FExpandDirection := AValue;
    LayoutAll;
    Repaint;
  end;
end;

procedure TCWSFMXExpander.SetContentHeight(const AValue: Single);
begin
  if not SameValue(FContentHeight, Max(0, AValue), 0.001) then
  begin
    FContentHeight := Max(0, AValue);
    LayoutAll;
    Repaint;
  end;
end;

function TCWSFMXExpander.IsContentHeightStored: Boolean;
begin
  Result := FContentHeight > 0;
end;

procedure TCWSFMXExpander.SetHeaderFillColor(const AValue: TAlphaColor);
begin
  if FHeaderFillColor <> AValue then
  begin
    FHeaderFillColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXExpander.SetContentFillColor(const AValue: TAlphaColor);
begin
  if FContentFillColor <> AValue then
  begin
    FContentFillColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXExpander.SetBorderColor(const AValue: TAlphaColor);
begin
  if FBorderColor <> AValue then
  begin
    FBorderColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXExpander.SetTextColor(const AValue: TAlphaColor);
begin
  if FTextColor <> AValue then
  begin
    FTextColor := AValue;
    Repaint;
  end;
end;

function TCWSFMXExpander.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXExpander.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXExpander.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXExpander.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

{ Animation }

function TCWSFMXExpander.AnimElapsed: Double;
begin
  if FAnimating then
    Result := TCWSFMXAnimator.NowMs - FAnimStart
  else
    Result := High(Integer);
end;

procedure TCWSFMXExpander.TimerTick(Sender: TObject);
var
  Total: Int64;
begin
  if FAnimExpand then
    Total := WinUIExpanderExpandMs
  else if FExpandDirection = edDown then
    Total := WinUIExpanderCollapseUpHideMs
  else
    Total := WinUIExpanderCollapseDownHideMs;
  Total := Max(Total, WinUIExpanderChevronHoldDownMs + WinUIExpanderChevronShiftMs + WinUIExpanderChevronTurnMs);
  if AnimElapsed >= Total then
  begin
    FAnimating := False;
    FTimer.Enabled := False;
  end;
  LayoutAll;
  Repaint;
end;

function TCWSFMXExpander.ContentShown: Boolean;
var
  Hide: Int64;
begin
  if FIsExpanded then
    Exit(True);
  if not FAnimating or FAnimExpand then
    Exit(False);
  if FExpandDirection = edDown then
    Hide := WinUIExpanderCollapseUpHideMs
  else
    Hide := WinUIExpanderCollapseDownHideMs;
  Result := AnimElapsed < Hide;
end;

function TCWSFMXExpander.ContentOffset(const ARowHeight: Single): Single;
var
  T, Gone: Single;
begin
  // Gone = part of the content hidden behind the header (0..1).
  Gone := 0;
  if FAnimating then
  begin
    if FAnimExpand then
    begin
      T := EnsureRange(AnimElapsed / WinUIExpanderExpandMs, 0, 1);
      Gone := 1 - CubicBezier(0, 0, 0, 1, T);
    end
    else
    begin
      T := EnsureRange(AnimElapsed / WinUIExpanderCollapseMs, 0, 1);
      Gone := CubicBezier(1, 1, 0, 1, T);
    end;
  end;
  // Whole pixels, as the composition offsets the content of WinUI.
  Result := Round(Gone * ARowHeight);
  if FExpandDirection = edDown then
    Result := -Result;
end;

{ Layout }

function TCWSFMXExpander.IsVerticalFill: Boolean;
begin
  Result := Align in [TAlignLayout.Client, TAlignLayout.Contents, TAlignLayout.Left, TAlignLayout.Right,
    TAlignLayout.MostLeft, TAlignLayout.MostRight, TAlignLayout.VertCenter, TAlignLayout.Vertical,
    TAlignLayout.Fit, TAlignLayout.FitLeft, TAlignLayout.FitRight];
end;

function TCWSFMXExpander.ContentBoxHeight: Single;
var
  I: Integer;
  C: TControl;
  Extent: Single;
begin
  if FContentHeight > 0 then
    Exit(FContentHeight);
  Extent := 0;
  if FContent <> nil then
    for I := 0 to FContent.ControlsCount - 1 do
    begin
      C := FContent.Controls[I];
      if C.Visible then
        Extent := Max(Extent, C.Position.Y + C.Height + C.Margins.Bottom);
    end;
  // The content controls, the bottom padding and the one horizontal border
  // line (bottom for Down, top for Up); MinHeight 48.
  Result := Max(WinUIExpanderMinHeight, Ceil(Extent + Padding.Bottom - 0.01) + 1);
end;

function TCWSFMXExpander.CollapsedHeight: Single;
begin
  Result := WinUIExpanderMinHeight;
end;

function TCWSFMXExpander.ExpandedHeight: Single;
begin
  Result := WinUIExpanderMinHeight + ContentBoxHeight;
end;

function TCWSFMXExpander.HeaderRect: TRectF;
begin
  if FExpandDirection = edDown then
    Result := TRectF.Create(0, 0, Width, Min(Height, WinUIExpanderMinHeight))
  else
    Result := TRectF.Create(0, Max(0, Height - WinUIExpanderMinHeight), Width, Height);
end;

function TCWSFMXExpander.ContentRowRect: TRectF;
begin
  if FExpandDirection = edDown then
    Result := TRectF.Create(0, WinUIExpanderMinHeight, Width, Max(WinUIExpanderMinHeight, Height))
  else
    Result := TRectF.Create(0, 0, Width, Max(0, Height - WinUIExpanderMinHeight));
end;

function TCWSFMXExpander.ContentBorder: TRectF;
begin
  if FExpandDirection = edDown then
    Result := TRectF.Create(1, 0, 1, 1)     // ExpanderContentDownBorderThickness
  else
    Result := TRectF.Create(1, 1, 1, 0);    // ExpanderContentUpBorderThickness
end;

function TCWSFMXExpander.HeaderRadii: TCWSFMXCornerRadii;
const
  R = WinUIControlCornerRadius;
begin
  // ExpandDown / ExpandUp set the header corners to the top / bottom ones.
  if not FIsExpanded then
    Result := TCWSFMXCornerRadii.Uniform(R)
  else if FExpandDirection = edDown then
    Result := TCWSFMXCornerRadii.Create(R, R, 0, 0)
  else
    Result := TCWSFMXCornerRadii.Create(0, 0, R, R);
end;

function TCWSFMXExpander.ChevronButtonRect: TRectF;
var
  H: TRectF;
  Right, Top: Single;
begin
  H := HeaderRect;
  Right := H.Right - 1 - WinUIExpanderChevronMarginRight;
  // Centered in the header inside its 1 px border.
  Top := H.Top + 1 + Round((H.Height - 2 - WinUIExpanderChevronButtonSize) / 2);
  Result := TRectF.Create(Right - WinUIExpanderChevronButtonSize, Top, Right,
    Top + WinUIExpanderChevronButtonSize);
end;

function TCWSFMXExpander.ChevronGlyphRect: TRectF;
var
  B: TRectF;
  Off: Single;
begin
  B := ChevronButtonRect;
  Off := (WinUIExpanderChevronButtonSize - WinUIExpanderChevronGlyphSize) / 2;
  Result := TRectF.Create(B.Left + Off, B.Top + Off, B.Left + Off + WinUIExpanderChevronGlyphSize,
    B.Top + Off + WinUIExpanderChevronGlyphSize);
end;

procedure TCWSFMXExpander.LayoutAll;
var
  NewH, OldH, RowH, Off: Single;
  Row, Box, Host: TRectF;
  Border: TRectF;
  Shown: Boolean;
begin
  if FLayingOut or (FContent = nil) or (csLoading in ComponentState) or
    (csDestroying in ComponentState) then
    Exit;
  FLayingOut := True;
  try
    Shown := ContentShown;
    // The height: the header, plus the content row while it is shown (it is
    // taken at once when expanding and given back when the row is removed).
    if not IsVerticalFill then
    begin
      NewH := WinUIExpanderMinHeight;
      if Shown then
        NewH := NewH + ContentBoxHeight;
      OldH := Height;
      if not SameValue(OldH, NewH, 0.01) then
      begin
        // Opening up keeps the header in place (as WinUI with
        // VerticalAlignment Bottom, the way Gallery shows it).
        if (FExpandDirection = edUp) and (Align = TAlignLayout.None) then
          SetBounds(Position.X, Position.Y + OldH - NewH, Width, NewH)
        else
          Height := NewH;
      end;
    end;
    FLaidHeight := Height;

    Row := ContentRowRect;
    RowH := Row.Height;
    Off := ContentOffset(RowH);
    Box := Row;
    Box.Offset(0, Off);
    Border := ContentBorder;
    Host := TRectF.Create(Box.Left + Border.Left, Box.Top + Border.Top, Box.Right - Border.Right,
      Box.Bottom - Border.Bottom);
    FContent.Visible := Shown and (RowH > 0);
    FContent.SetBounds(Host.Left, Host.Top, Max(0, Host.Width), Max(0, Host.Height));
    // Clip the content controls to the row (they slide behind the header).
    FContent.FClip := TRectF.Create(Row.Left - Host.Left, Row.Top - Host.Top, Row.Right - Host.Left,
      Row.Bottom - Host.Top);
    FContent.FClip.Intersect(TRectF.Create(0, 0, Max(0, Host.Width), Max(0, Host.Height)));
  finally
    FLayingOut := False;
  end;
end;

procedure TCWSFMXExpander.DoRealign;
begin
  inherited;
  LayoutAll;
end;

procedure TCWSFMXExpander.Resize;
begin
  inherited;
  if FLayingOut or FCreating or (csLoading in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  // The height was changed from outside (the designer, code): while expanded
  // it sets the content height; collapsed the expander keeps the header height.
  if FIsExpanded and not FAnimating and not IsVerticalFill and
    (Abs(Height - FLaidHeight) >= 0.5) then
    FContentHeight := Max(WinUIExpanderMinHeight, Height - WinUIExpanderMinHeight);
  LayoutAll;
end;

{ Painting }

function TCWSFMXExpander.DoGetUpdateRect: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIExpanderFocusMargin + 1, WinUIExpanderFocusMargin + 1);
end;

procedure TCWSFMXExpander.DrawChevron(const ACanvas: TCanvas; const AColor: TAlphaColor;
  const AOpacity: Single);
var
  G: TRectF;
  M: TMatrix;
  Up, Turning: Boolean;
  T, Angle, Shift, S, C, CX, CY, K, Hold: Single;
  I, J, X0, Y0: Integer;
  Cov: Single;
  Path: TPathData;
  Pts: array[0..2] of TPointF;
  Rest: Boolean;
begin
  G := ChevronGlyphRect;
  // The chevron points up while expanded down / collapsed up (Lottie "On").
  Up := FIsExpanded xor (FExpandDirection = edUp);
  Angle := 0;
  Shift := 0;
  Turning := False;
  if FAnimating then
  begin
    T := AnimElapsed;
    if Up then
      Hold := WinUIExpanderChevronHoldUpMs
    else
      Hold := WinUIExpanderChevronHoldDownMs;
    if T < Hold then
      // Still the old glyph.
      Up := not Up
    else if T < Hold + WinUIExpanderChevronShiftMs then
    begin
      // Moves 2 px the way it points (down before turning up, up before
      // turning down).
      Up := not Up;
      Turning := True;
      K := (T - Hold) / WinUIExpanderChevronShiftMs;
      Shift := WinUIExpanderChevronShift * K;
      if Up then
        Shift := -Shift;
      if Up then
        Angle := 180;
    end
    else if T < Hold + WinUIExpanderChevronShiftMs + WinUIExpanderChevronTurnMs then
    begin
      Turning := True;
      K := (T - Hold - WinUIExpanderChevronShiftMs) / WinUIExpanderChevronTurnMs;
      K := 1 - Sqr(1 - K);   // ease-out, as recorded
      // Down (0) to up (180) clockwise through "<" (90), back the other way.
      if Up then
      begin
        Angle := 180 * K;
        Shift := WinUIExpanderChevronShift * (1 - K);
      end
      else
      begin
        Angle := 180 * (1 - K);
        Shift := -WinUIExpanderChevronShift * (1 - K);
      end;
    end;
  end;

  M := ACanvas.Matrix;
  Rest := not Turning and (Abs(M.m11 - 1) < 0.001) and (Abs(M.m22 - 1) < 0.001) and (Abs(M.m12) < 0.001) and
    (Abs(M.m21) < 0.001) and (Abs(M.m31 + G.Left - Round(M.m31 + G.Left)) < 0.001) and
    (Abs(M.m32 + G.Top - Round(M.m32 + G.Top)) < 0.001);
  if Rest then
  begin
    // 100 %: the measured pixels of the Gallery chevron.
    X0 := Round(G.Left) + 2;
    Y0 := Round(G.Top) + 3;
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    for J := 0 to WinUIExpanderChevronInkHeight - 1 do
      for I := 0 to WinUIExpanderChevronInkWidth - 1 do
      begin
        if Palette.IsDark then
        begin
          if Up then
            Cov := WinUIExpanderChevronUpCoverage[J, I]
          else
            Cov := WinUIExpanderChevronDownCoverage[J, I];
        end
        else if Up then
          Cov := WinUIExpanderChevronUpCoverageLight[J, I]
        else
          Cov := WinUIExpanderChevronDownCoverageLight[J, I];
        if Cov > 0 then
          ACanvas.FillRect(TRectF.Create(X0 + I, Y0 + J, X0 + I + 1, Y0 + J + 1), 0, 0, [], AOpacity * Cov);
      end;
    Exit;
  end;

  if not Turning and Up then
    Angle := 180;
  // A 1 px stroke: the down chevron around the middle of its ink, turned.
  CX := G.Left + 6;
  CY := G.Top + 5.6;
  Pts[0] := TPointF.Create(-3.5, -1.9);
  Pts[1] := TPointF.Create(0, 1.6);
  Pts[2] := TPointF.Create(3.5, -1.9);
  SinCos(DegToRad(Angle), S, C);
  Path := TPathData.Create;
  try
    for I := 0 to 2 do
    begin
      Pts[I] := TPointF.Create(CX + Pts[I].X * C - Pts[I].Y * S, CY + Shift + Pts[I].X * S + Pts[I].Y * C);
      if I = 0 then
        Path.MoveTo(Pts[I])
      else
        Path.LineTo(Pts[I]);
    end;
    ACanvas.Stroke.Kind := TBrushKind.Solid;
    ACanvas.Stroke.Color := AColor;
    ACanvas.Stroke.Thickness := 1;
    ACanvas.Stroke.Cap := TStrokeCap.Round;
    ACanvas.Stroke.Join := TStrokeJoin.Round;
    ACanvas.DrawPath(Path, AOpacity);
  finally
    Path.Free;
  end;
end;

procedure TCWSFMXExpander.Paint;
var
  Pal: TCWSFMXPalette;
  HeadR, Row, Box, ChevR, TextR, FocusR: TRectF;
  HeaderFill, ContentFill, Stroke, Fore, ChevBack: TAlphaColor;
  Radii, BoxRadii: TCWSFMXCornerRadii;
  Op, Off: Single;
  State: TCanvasSaveState;
  LineBox: Single;
const
  R = WinUIControlCornerRadius;
begin
  Pal := Palette;
  Op := AbsoluteOpacity;
  HeaderFill := FHeaderFillColor;
  if HeaderFill = TAlphaColors.Null then
    HeaderFill := Pal.CardBackgroundFillDefault;
  ContentFill := FContentFillColor;
  if ContentFill = TAlphaColors.Null then
    ContentFill := Pal.CardBackgroundFillSecondary;
  Stroke := FBorderColor;
  if Stroke = TAlphaColors.Null then
    Stroke := Pal.CardStrokeDefault;
  if not AbsoluteEnabled then
    Fore := Pal.TextFillDisabled
  else if FTextColor <> TAlphaColors.Null then
    Fore := FTextColor
  else
    Fore := Pal.TextFillPrimary;

  // Content: the box slides inside its row, clipped to it.
  if ContentShown then
  begin
    Row := ContentRowRect;
    if Row.Height > 0 then
    begin
      Off := ContentOffset(Row.Height);
      Box := Row;
      Box.Offset(0, Off);
      if FExpandDirection = edDown then
        BoxRadii := TCWSFMXCornerRadii.Create(0, 0, R, R)
      else
        BoxRadii := TCWSFMXCornerRadii.Create(R, R, 0, 0);
      State := Canvas.SaveState;
      try
        Canvas.IntersectClipRect(Row);
        DrawRoundRectBorder(Canvas, Box, BoxRadii, ContentBorder, ContentFill, Stroke, Op);
      finally
        Canvas.RestoreState(State);
      end;
    end;
  end;

  // Header (the toggle button): background inside a 1 px border.
  HeadR := HeaderRect;
  Radii := HeaderRadii;
  DrawRoundRectBorder(Canvas, HeadR, Radii, TRectF.Create(1, 1, 1, 1), HeaderFill, Stroke, Op);

  // Chevron button: transparent at rest, subtle fills under the pointer.
  ChevR := ChevronButtonRect;
  ChevBack := TAlphaColors.Null;
  if AbsoluteEnabled then
  begin
    if (FDown and FHot) or FKeyDown then
      ChevBack := Pal.SubtleFillTertiary
    else if FHot or FDown then
      ChevBack := Pal.SubtleFillSecondary;
  end;
  if ChevBack <> TAlphaColors.Null then
    FillRoundRect(Canvas, ChevR, WinUIControlCornerRadius, ChevBack, Op);
  DrawChevron(Canvas, Fore, Op);

  // Header text: 16 px from the inner left edge, on whole pixels, vertically
  // centered on the line box of a 14 px line.
  if FHeader <> '' then
  begin
    LineBox := 19;
    TextR := TRectF.Create(HeadR.Left + 1 + WinUIExpanderHeaderPaddingLeft,
      HeadR.Top + Round((HeadR.Height - LineBox) / 2 + 0.01),
      ChevR.Left - WinUIExpanderChevronMarginLeft, 0);
    TextR.Bottom := TextR.Top + LineBox;
    DrawWinUIText(Canvas, TextR, FHeader, WinUIFontFamilyForSize(WinUIExpanderFontSize),
      WinUIExpanderFontSize, TFontWeight.Regular, Fore, Op, TTextAlign.Leading, TTextAlign.Center);
  end;

  // Keyboard focus visual around the header (FocusVisualMargin -3).
  if FFocusVisual and IsFocused then
  begin
    FocusR := HeadR;
    FocusR.Inflate(WinUIExpanderFocusMargin, WinUIExpanderFocusMargin);
    Radii := TCWSFMXCornerRadii.Create(Radii.TopLeft.X + WinUIExpanderFocusMargin,
      Radii.TopRight.X + WinUIExpanderFocusMargin, Radii.BottomRight.X + WinUIExpanderFocusMargin,
      Radii.BottomLeft.X + WinUIExpanderFocusMargin);
    DrawRoundRectBorder(Canvas, FocusR, Radii, TRectF.Create(WinUIFocusStrokeOuterThickness,
      WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness),
      TAlphaColors.Null, Pal.FocusStrokeOuter, Op);
    FocusR.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
    Radii := Radii.Deflate(TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
      WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness));
    DrawRoundRectBorder(Canvas, FocusR, Radii, TRectF.Create(WinUIFocusStrokeInnerThickness,
      WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness),
      TAlphaColors.Null, Pal.FocusStrokeInner, Op);
  end;
end;

{ Pointer and keyboard }

procedure TCWSFMXExpander.SetHot(const AValue: Boolean);
begin
  if FHot <> AValue then
  begin
    FHot := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXExpander.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  InHeader: Boolean;
begin
  InHeader := HeaderRect.Contains(TPointF.Create(X, Y));
  FPointerFocus := True;
  FFocusVisual := False;
  if (Button = TMouseButton.mbLeft) and InHeader then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  SetHot(InHeader);
  Repaint;
end;

procedure TCWSFMXExpander.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  SetHot(HeaderRect.Contains(TPointF.Create(X, Y)));
end;

procedure TCWSFMXExpander.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasDown: Boolean;
begin
  WasDown := FDown;
  FDown := False;
  inherited;
  // A click on the header toggles (also the second click of a double click:
  // MouseDown / MouseUp come for it, Click does not).
  if WasDown and (Button = TMouseButton.mbLeft) and HeaderRect.Contains(TPointF.Create(X, Y)) and
    AbsoluteEnabled then
    Toggle;
  Repaint;
end;

procedure TCWSFMXExpander.DblClick;
begin
  // The toggle is done in MouseUp for every click.
  inherited;
end;

procedure TCWSFMXExpander.DialogKey(var Key: Word; Shift: TShiftState);
begin
  // The focused header takes Enter and Space before the content controls
  // (TControl.DialogKey hands Enter to the children: a default button in
  // the content would take it).
  if IsFocused and (Shift * [ssAlt, ssCtrl, ssShift] = []) and AbsoluteEnabled then
  begin
    if Key = vkReturn then
    begin
      Key := 0;
      FFocusVisual := True;
      Toggle;
      Exit;
    end;
    if Key = vkSpace then
    begin
      Key := 0;
      FFocusVisual := True;
      FKeyDown := True;
      Repaint;
      Exit;
    end;
  end;
  inherited;
end;

procedure TCWSFMXExpander.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if (Key = vkTab) or (Key = vkUp) or (Key = vkDown) or (Key = vkLeft) or (Key = vkRight) then
    if not FFocusVisual then
    begin
      FFocusVisual := True;
      Repaint;
    end;
  // The character of Space (the key itself was taken in DialogKey).
  if (KeyChar = ' ') and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    if not FKeyDown and AbsoluteEnabled then
    begin
      FKeyDown := True;
      Repaint;
    end;
    KeyChar := #0;
    Key := 0;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXExpander.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if FKeyDown and ((Key = vkSpace) or (KeyChar = ' ')) then
  begin
    FKeyDown := False;
    Key := 0;
    KeyChar := #0;
    if AbsoluteEnabled then
      Toggle;
    Repaint;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXExpander.DoMouseLeave;
begin
  inherited;
  SetHot(False);
end;

procedure TCWSFMXExpander.DoEnter;
begin
  inherited;
  // Focus from the keyboard (Tab) shows the focus visual, focus from code only
  // after a key; focus taken with the pointer never (WinUI FocusState.Pointer).
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXExpander.DoExit;
begin
  inherited;
  FFocusVisual := False;
  FKeyDown := False;
  Repaint;
end;

procedure TCWSFMXExpander.DoDeactivate;
begin
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXExpander.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXExpander.EnabledChanged;
begin
  inherited;
  FDown := False;
  FKeyDown := False;
  Repaint;
end;

end.
