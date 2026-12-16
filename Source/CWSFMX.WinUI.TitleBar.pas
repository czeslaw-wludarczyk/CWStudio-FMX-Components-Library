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

unit CWSFMX.WinUI.TitleBar;

{ WinUI 3 style title bar for FMX: window icon, title, caption buttons
  (minimize / maximize-restore / close) and user defined buttons, with
  configurable colors for the normal, hover, pressed, disabled and inactive states.

  USAGE

  TCWSFMXTitleBar is a palette component (CWStudio_Forms): drop it on a
  TCWSFMXFormWinUI and it registers as the form's TitleBar. It can be deleted
  and dropped again; a form without one keeps the native caption. The usual
  settings:

    TitleBar.ShowIcon := True;
    TitleBar.Icon := MyBitmap;           // empty = application icon
    TitleBar.Title := 'My app';          // empty = Caption of the form
    TitleBar.HeightMode := thmTall;      // thmStandard (32 px) or tall
    TitleBar.Colors.UseThemeColors := False;   // then the colors below
    TitleBar.Colors.Background := $FF1F3A5F;

  Buttons is a collection of your own caption buttons (Glyph, Hint, Width,
  Position left or right of the caption buttons, OnClick), drawn in the same
  style as minimize / maximize / close. SystemMenu is the themed window menu
  of the form (Alt+Space, the icon, right click on the caption).

  The three color groups - Colors (bar and title), ButtonColors (minimize,
  maximize and custom buttons) and CloseButtonColors - each have their own
  UseThemeColors: while it is True the group follows the palette, False takes
  the colors set in the group. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.SysUtils, System.Messaging,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Forms, FMX.Surfaces,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.SystemMenu, CWSFMX.WinUI.Icon;

const
  WinUIGlyphMinimize = #$E921;
  WinUIGlyphMaximize = #$E922;
  WinUIGlyphRestore  = #$E923;
  WinUIGlyphClose    = #$E8BB;

  WinUITitleBarDefaultHeight = 32;
  WinUITitleBarTallHeight = 48;
  WinUICaptionButtonDefaultWidth = 46;
  // Caption buttons of a tall WinUI 3 title bar (measured on WinUI Gallery).
  WinUICaptionButtonTallWidth = 48;
  WinUIIconFontSize = 10;
  WinUITitleFontSize = WinUITypeCaptionSize; // Caption
  WinUITitleFontFamily = 'Segoe UI';

type
  TCWSFMXButtonVisualState = (bvsNormal, bvsHover, bvsPressed, bvsDisabled);
  TCWSFMXTitleBarButtonKind = (tbkCustom, tbkMinimize, tbkMaximize, tbkClose);
  TCWSFMXTitleButtonPosition = (tbpRight, tbpLeft);
  TCWSFMXTitleAlignment = (ttaLeft, ttaCenter);
  /// <summary>WinUI 3 title bar sizes: thmStandard = 32 high with 46 wide caption
  /// buttons, thmTall = 48 high with 48 wide buttons (WinUI Gallery; for title
  /// bars with a search box or other content), thmCustom = Height / ButtonWidth
  /// as assigned.</summary>
  TCWSFMXTitleBarHeightMode = (thmStandard, thmTall, thmCustom);

  TCWSFMXTitleBar = class;

  /// <summary>Window operations the title bar needs from its form.</summary>
  ICWSFMXTitleBarHost = interface
    ['{A3E2B6F1-7D4C-4C55-9B0E-5E1F2D3C4B33}']
    function GetWindowCaption: string;
    procedure MinimizeWindow;
    procedure ToggleMaximizeWindow;
    procedure CloseWindow;
    /// <summary>A title bar was put on the form (or its Root changed to it).</summary>
    procedure TitleBarAttach(const ABar: TCWSFMXTitleBar);
    /// <summary>The title bar left the form or is being destroyed.</summary>
    procedure TitleBarDetach(const ABar: TCWSFMXTitleBar);
  end;

  /// <summary>Optional host part: keeps ShowMinimizeButton / ShowMaximizeButton in
  /// sync with the form's BorderIcons. Called when one of those properties changes.</summary>
  ICWSFMXTitleBarCaptionButtonsHost = interface
    ['{6C1F0E52-93B4-4D0A-A7E8-2F4B9D61C3A7}']
    procedure CaptionButtonShowChanged(const AKind: TCWSFMXTitleBarButtonKind; const AShow: Boolean);
  end;

  /// <summary>Base for color groups. While UseThemeColors is True the colors follow the
  /// active theme; assigning any color switches the group to custom colors.</summary>
  TCWSFMXColorSet = class(TPersistent)
  private
    FColors: TArray<TAlphaColor>;
    FThemeColors: TArray<TAlphaColor>;
    FUseThemeColors: Boolean;
    FOnChange: TNotifyEvent;
    procedure SetUseThemeColors(const Value: Boolean);
  protected
    function GetColor(Index: Integer): TAlphaColor;
    procedure SetColor(Index: Integer; const Value: TAlphaColor);
    function IsColorStored(Index: Integer): Boolean;
    procedure Changed;
    procedure SetThemeColors(const AColors: array of TAlphaColor);
  public
    constructor Create(const ACount: Integer); virtual;
    procedure Assign(Source: TPersistent); override;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property UseThemeColors: Boolean read FUseThemeColors write SetUseThemeColors default True;
  end;

  /// <summary>Colors of a title bar button in every visual state.</summary>
  TCWSFMXButtonColors = class(TCWSFMXColorSet)
  public
    constructor Create; reintroduce;
    procedure ApplyPalette(const APalette: TCWSFMXButtonPalette);
    function Background(const AState: TCWSFMXButtonVisualState): TAlphaColor;
    function Foreground(const AState: TCWSFMXButtonVisualState; const AWindowActive: Boolean): TAlphaColor;
  published
    property NormalBackground: TAlphaColor index 0 read GetColor write SetColor stored IsColorStored;
    property NormalForeground: TAlphaColor index 1 read GetColor write SetColor stored IsColorStored;
    property HoverBackground: TAlphaColor index 2 read GetColor write SetColor stored IsColorStored;
    property HoverForeground: TAlphaColor index 3 read GetColor write SetColor stored IsColorStored;
    property PressedBackground: TAlphaColor index 4 read GetColor write SetColor stored IsColorStored;
    property PressedForeground: TAlphaColor index 5 read GetColor write SetColor stored IsColorStored;
    property DisabledForeground: TAlphaColor index 6 read GetColor write SetColor stored IsColorStored;
    /// <summary>Glyph color when the window is not active.</summary>
    property InactiveForeground: TAlphaColor index 7 read GetColor write SetColor stored IsColorStored;
  end;

  /// <summary>Colors of the title bar surface and title text.</summary>
  TCWSFMXTitleBarColors = class(TCWSFMXColorSet)
  public
    constructor Create; reintroduce;
    procedure ApplyPalette(const APalette: TCWSFMXPalette);
  published
    property Background: TAlphaColor index 0 read GetColor write SetColor stored IsColorStored;
    property InactiveBackground: TAlphaColor index 1 read GetColor write SetColor stored IsColorStored;
    property Title: TAlphaColor index 2 read GetColor write SetColor stored IsColorStored;
    property InactiveTitle: TAlphaColor index 3 read GetColor write SetColor stored IsColorStored;
  end;

  TCWSFMXTitleBarButtonItem = class;

  /// <summary>Visual button placed on the title bar (caption or custom button).</summary>
  TCWSFMXTitleBarButton = class(TControl)
  private
    [Weak] FTitleBar: TCWSFMXTitleBar;
    FKind: TCWSFMXTitleBarButtonKind;
    FGlyph: string;
    FFontFamily: string;
    FFontSize: Single;
    // Vector icon of a custom button (owned by its item), used when Glyph is empty.
    FIcon: TCWSFMXIcon;
    FColors: TCWSFMXButtonColors;
    FNcHover: Boolean;
    FNcPressed: Boolean;
    // Cached ink centering of the glyph (see InkCenterOffset).
    FCenterKey: string;
    FCenterOffset: TPointF;
    procedure SetGlyph(const Value: string);
    procedure SetColors(const Value: TCWSFMXButtonColors);
    procedure SetFontFamily(const Value: string);
    procedure SetFontSize(const Value: Single);
    /// <summary>Color of the accent layer of Icon in that state.</summary>
    function IconAccent(const AState: TCWSFMXButtonVisualState; const AActive: Boolean): TAlphaColor;
  protected
    procedure Paint; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
  public
    constructor CreateButton(const ATitleBar: TCWSFMXTitleBar; const AKind: TCWSFMXTitleBarButtonKind);
    function VisualState: TCWSFMXButtonVisualState;
    /// <summary>State driven by non-client messages (maximize button / Snap Layouts).</summary>
    procedure SetNonClientState(const AHover, APressed: Boolean);
    property Kind: TCWSFMXTitleBarButtonKind read FKind;
    property Glyph: string read FGlyph write SetGlyph;
    property FontFamily: string read FFontFamily write SetFontFamily;
    property FontSize: Single read FFontSize write SetFontSize;
    /// <summary>Vector icon drawn when Glyph is empty (not owned); its accent
    /// layer is drawn with Glyph or the path.</summary>
    property Icon: TCWSFMXIcon read FIcon write FIcon;
    /// <summary>Colors used for painting (not owned).</summary>
    property Colors: TCWSFMXButtonColors read FColors write SetColors;
  end;

  /// <summary>User defined title bar button.</summary>
  TCWSFMXTitleBarButtonItem = class(TCollectionItem)
  private
    FButton: TCWSFMXTitleBarButton;
    FIcon: TCWSFMXIcon;
    FColors: TCWSFMXButtonColors;
    FParentColors: Boolean;
    FPosition: TCWSFMXTitleButtonPosition;
    FWidth: Single;
    FName: string;
    FTag: NativeInt;
    FOnClick: TNotifyEvent;
    function GetTitleBar: TCWSFMXTitleBar;
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure IconChanged(Sender: TObject);
    function GetGlyph: string;
    procedure SetGlyph(const Value: string);
    function GetFontFamily: string;
    procedure SetFontFamily(const Value: string);
    function GetFontSize: Single;
    procedure SetFontSize(const Value: Single);
    function GetHint: string;
    procedure SetHint(const Value: string);
    function GetVisible: Boolean;
    procedure SetVisible(const Value: Boolean);
    function GetEnabled: Boolean;
    procedure SetEnabled(const Value: Boolean);
    procedure SetWidth(const Value: Single);
    procedure SetPosition(const Value: TCWSFMXTitleButtonPosition);
    procedure SetParentColors(const Value: Boolean);
    procedure SetColors(const Value: TCWSFMXButtonColors);
    function IsWidthStored: Boolean;
    function IsFontSizeStored: Boolean;
    function IsColorsStored: Boolean;
    procedure ColorsChanged(Sender: TObject);
    procedure ButtonClick(Sender: TObject);
    procedure UpdateButtonColors;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    property Button: TCWSFMXTitleBarButton read FButton;
    property TitleBar: TCWSFMXTitleBar read GetTitleBar;
  published
    property Name: string read FName write FName;
    /// <summary>Icon of the button: a glyph of an icon font (e.g. #$E713
    /// Settings; Icon.FontFamily empty = title bar IconFontFamily), a short
    /// plain text, or a vector path imported from SVG. Icon.OffsetX / OffsetY
    /// move it inside this button, on top of TitleBar.GlyphOffsetX / Y.</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Icon.Glyph; kept for forms and code written before Icon.</summary>
    property Glyph: string read GetGlyph write SetGlyph stored False;
    /// <summary>Icon.FontFamily; kept for forms and code written before Icon.</summary>
    property FontFamily: string read GetFontFamily write SetFontFamily stored False;
    /// <summary>Size of the glyph and of the path in dp; 0 = the size of the caption glyphs.</summary>
    property FontSize: Single read GetFontSize write SetFontSize stored IsFontSizeStored;
    property Hint: string read GetHint write SetHint;
    property Width: Single read FWidth write SetWidth stored IsWidthStored;
    property Position: TCWSFMXTitleButtonPosition read FPosition write SetPosition default tbpRight;
    property Visible: Boolean read GetVisible write SetVisible default True;
    property Enabled: Boolean read GetEnabled write SetEnabled default True;
    /// <summary>True = use TitleBar.ButtonColors. Changing Colors sets it to False.</summary>
    property ParentColors: Boolean read FParentColors write SetParentColors default True;
    property Colors: TCWSFMXButtonColors read FColors write SetColors stored IsColorsStored;
    property Tag: NativeInt read FTag write FTag default 0;
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
  end;

  TCWSFMXTitleBarButtons = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TCWSFMXTitleBarButtonItem;
    procedure SetItem(Index: Integer; const Value: TCWSFMXTitleBarButtonItem);
    function GetTitleBar: TCWSFMXTitleBar;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(const ATitleBar: TCWSFMXTitleBar);
    function Add: TCWSFMXTitleBarButtonItem;
    function FindByName(const AName: string): TCWSFMXTitleBarButtonItem;
    property Items[Index: Integer]: TCWSFMXTitleBarButtonItem read GetItem write SetItem; default;
    property TitleBar: TCWSFMXTitleBar read GetTitleBar;
  end;

  TCWSFMXTitleBarButtonClickEvent = procedure(Sender: TObject; AItem: TCWSFMXTitleBarButtonItem) of object;

  /// <summary>WinUI 3 title bar. A palette component: drop it on a
  /// TCWSFMXFormWinUI (it aligns to the top and registers itself as the form's
  /// TitleBar). Without one the form keeps the native caption.</summary>
  TCWSFMXTitleBar = class(TControl)
  private
    [Unsafe] FHost: ICWSFMXTitleBarHost;
    FMinButton: TCWSFMXTitleBarButton;
    FMaxButton: TCWSFMXTitleBarButton;
    FCloseButton: TCWSFMXTitleBarButton;
    FButtons: TCWSFMXTitleBarButtons;
    FCaptionOverlay: TAlphaColor;
    FSystemMenu: TCWSFMXSystemMenu;
    FColors: TCWSFMXTitleBarColors;
    FButtonColors: TCWSFMXButtonColors;
    FCloseButtonColors: TCWSFMXButtonColors;
    FTitleOffsetX: Single;
    FTitleOffsetY: Single;
    FIconOffsetX: Single;
    FIconOffsetY: Single;
    FGlyphOffsetX: Single;
    FGlyphOffsetY: Single;
    FButtonSpacing: Single;
    FTitleCenterKey: string;
    FTitleCenterOffsetY: Single;
    FIcon: TBitmap;
    // The pixels of FIcon in memory: FMX keeps a bitmap only on the graphics
    // device and loses it with the device.
    FIconCopy: TBitmapSurface;
    FDeviceRestoredId: TMessageSubscriptionId;
    FDefaultIcon: TBitmap;
    FDefaultIconLoaded: Boolean;
    FDefaultIconGeneration: Integer;
    FTitle: string;
    FShowIcon: Boolean;
    FShowTitle: Boolean;
    FTitleAlignment: TCWSFMXTitleAlignment;
    FTitleFontFamily: string;
    FTitleFontSize: Single;
    FIconFontFamily: string;
    FButtonWidth: Single;
    FHeightMode: TCWSFMXTitleBarHeightMode;
    FShowMinimizeButton: Boolean;
    FShowMaximizeButton: Boolean;
    FShowCloseButton: Boolean;
    FAllowMinimize: Boolean;
    FAllowMaximize: Boolean;
    FAllowClose: Boolean;
    FWindowActive: Boolean;
    FWindowMaximized: Boolean;
    FUserVisible: Boolean;
    FHostHidden: Boolean;
    FContentLeft: Single;
    FContentRight: Single;
    FIconRect: TRectF;
    FPalette: TCWSFMXPalette;
    FOnButtonClick: TCWSFMXTitleBarButtonClickEvent;
    procedure SetCaptionOverlay(const Value: TAlphaColor);
    function GetBarHeight: Single;
    procedure SetBarHeight(const Value: Single);
    function IsBarHeightStored: Boolean;
    procedure SetHeightMode(const Value: TCWSFMXTitleBarHeightMode);
    function ModeHeight: Single;
    function ModeButtonWidth: Single;
    procedure SetButtons(const Value: TCWSFMXTitleBarButtons);
    procedure SetSystemMenu(const Value: TCWSFMXSystemMenu);
    procedure SetColors(const Value: TCWSFMXTitleBarColors);
    procedure SetButtonColors(const Value: TCWSFMXButtonColors);
    procedure SetCloseButtonColors(const Value: TCWSFMXButtonColors);
    procedure SetIcon(const Value: TBitmap);
    procedure SetTitle(const Value: string);
    procedure SetShowIcon(const Value: Boolean);
    procedure SetShowTitle(const Value: Boolean);
    procedure SetTitleAlignment(const Value: TCWSFMXTitleAlignment);
    procedure SetTitleFontFamily(const Value: string);
    procedure SetTitleFontSize(const Value: Single);
    function IsTitleFontFamilyStored: Boolean;
    function IsTitleFontSizeStored: Boolean;
    procedure SetIconFontFamily(const Value: string);
    procedure SetButtonWidth(const Value: Single);
    function IsButtonWidthStored: Boolean;
    procedure SetShowMinimizeButton(const Value: Boolean);
    procedure SetShowMaximizeButton(const Value: Boolean);
    procedure SetShowCloseButton(const Value: Boolean);
    procedure ColorsChanged(Sender: TObject);
    procedure IconChanged(Sender: TObject);
    function IsIconStored: Boolean;
    procedure SetTitleOffsetX(const Value: Single);
    procedure SetTitleOffsetY(const Value: Single);
    procedure SetIconOffsetX(const Value: Single);
    procedure SetIconOffsetY(const Value: Single);
    procedure SetGlyphOffsetX(const Value: Single);
    procedure SetGlyphOffsetY(const Value: Single);
    procedure SetButtonSpacing(const Value: Single);
    procedure CaptionButtonClick(Sender: TObject);
    procedure NotifyCaptionButtonShow(const AKind: TCWSFMXTitleBarButtonKind; const AShow: Boolean);
    function CreateCaptionButton(const AKind: TCWSFMXTitleBarButtonKind; const AGlyph: string): TCWSFMXTitleBarButton;
    function HasInteractiveChildAt(const AParent: TFmxObject; const APoint: TPointF): Boolean;
    procedure RepaintButtons;
    function FormAlignedWidth: Single;
    procedure SyncWidthToForm;
    procedure ConnectHost(const AHost: ICWSFMXTitleBarHost);
    procedure DisconnectFromHost;
  protected
    procedure Paint; override;
    procedure Resize; override;
    /// <summary>A NaN or infinite width or height (e.g. the value of an
    /// emptied NumberBox) keeps the current size: the bar lays out the caption
    /// buttons and the form content from its height. 0 is allowed.</summary>
    function DoSetSize(const ASize: TControlSize; const NewPlatformDefault: Boolean; ANewWidth, ANewHeight: Single;
      var ALastWidth, ALastHeight: Single): Boolean; override;
    procedure SetVisible(const Value: Boolean); override;
    procedure DoRootChanged; override;
    procedure DoButtonClick(const AItem: TCWSFMXTitleBarButtonItem); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Positions caption and custom buttons. Called automatically.</summary>
    procedure LayoutContent;
    /// <summary>Applies a theme palette to every color group that uses theme colors.</summary>
    procedure ApplyPalette(const APalette: TCWSFMXPalette);
    /// <summary>Classifies a point given in form client (dp) coordinates.</summary>
    function HitTestArea(const AFormPoint: TPointF): TCWSFMXHitArea;
    procedure SetWindowActive(const AActive: Boolean);
    procedure SetWindowMaximized(const AMaximized: Boolean);
    procedure SetMaxButtonNonClientState(const AHover, APressed: Boolean);
    /// <summary>Hides the bar while the host window has no custom chrome
    /// (Transparency = True, BorderStyle = None, other platforms), like the
    /// native caption of such a window. Independent of the Visible property,
    /// which is restored when the chrome comes back.</summary>
    procedure SetHostHidden(const AHidden: Boolean);
    property HostHidden: Boolean read FHostHidden;
    /// <summary>Caption buttons the host window allows (form BorderIcons / BorderStyle).
    /// A caption button is shown only when it is allowed here AND its ShowXxxButton
    /// property is True. When a button becomes allowed / disallowed its ShowXxxButton
    /// property follows, so the Object Inspector shows the real state.</summary>
    procedure SetCaptionButtonsAllowed(const AMinimize, AMaximize, AClose: Boolean);
    function EffectiveIconFontFamily: string;
    /// <summary>Icon actually drawn: Icon, or the application icon when Icon is empty.
    /// May return an empty bitmap (no application icon on this platform).</summary>
    function EffectiveIcon: TBitmap;
    procedure DeviceRestoredHandler(const Sender: TObject; const M: TMessage);
    function EffectiveTitle: string;
    property WindowActive: Boolean read FWindowActive;
    /// <summary>Last palette applied with ApplyPalette.</summary>
    property Palette: TCWSFMXPalette read FPalette;
    property WindowMaximized: Boolean read FWindowMaximized;
    property MinimizeButton: TCWSFMXTitleBarButton read FMinButton;
    property MaximizeButton: TCWSFMXTitleBarButton read FMaxButton;
    property CloseButton: TCWSFMXTitleBarButton read FCloseButton;
    /// <summary>Color painted under the caption buttons (minimize, maximize,
    /// close), above the title bar background - e.g. the smoke of a
    /// ContentDialog, which leaves the buttons themselves usable and bright,
    /// as the system caption buttons of WinUI. Null = none.</summary>
    property CaptionOverlay: TAlphaColor read FCaptionOverlay write SetCaptionOverlay;
  published
    /// <summary>Standard (32) or tall (48) WinUI 3 title bar. Sets Height and
    /// ButtonWidth; assigning another Height switches to thmCustom. Declared
    /// before Height and ButtonWidth so that it is loaded first.</summary>
    property HeightMode: TCWSFMXTitleBarHeightMode read FHeightMode write SetHeightMode default thmStandard;
    property Height: Single read GetBarHeight write SetBarHeight stored IsBarHeightStored;
    property Visible default True;
    property Align default TAlignLayout.Top;
    /// <summary>Empty = form Caption.</summary>
    property Title: string read FTitle write SetTitle;
    property ShowTitle: Boolean read FShowTitle write SetShowTitle default True;
    property ShowIcon: Boolean read FShowIcon write SetShowIcon default True;
    /// <summary>Empty = application icon (Project Options > Application > Icon),
    /// like the caption of a normal form. In the Form Designer the generic
    /// application icon stands in for it.</summary>
    property Icon: TBitmap read FIcon write SetIcon stored IsIconStored;
    /// <summary>Moves the icon of the window (dp) from its automatic position;
    /// the title stays.</summary>
    property IconOffsetX: Single read FIconOffsetX write SetIconOffsetX;
    property IconOffsetY: Single read FIconOffsetY write SetIconOffsetY;
    property TitleAlignment: TCWSFMXTitleAlignment read FTitleAlignment write SetTitleAlignment default ttaLeft;
    property TitleFontFamily: string read FTitleFontFamily write SetTitleFontFamily stored IsTitleFontFamilyStored;
    property TitleFontSize: Single read FTitleFontSize write SetTitleFontSize stored IsTitleFontSizeStored nodefault;
    /// <summary>Moves the title (dp) from its automatic position; the title is
    /// vertically centered on its capital letters.</summary>
    property TitleOffsetX: Single read FTitleOffsetX write SetTitleOffsetX;
    property TitleOffsetY: Single read FTitleOffsetY write SetTitleOffsetY;
    /// <summary>Moves the glyph inside every caption and custom button (dp). Glyphs
    /// are centered on their drawn pixels, so 0 is the visual center.</summary>
    property GlyphOffsetX: Single read FGlyphOffsetX write SetGlyphOffsetX;
    property GlyphOffsetY: Single read FGlyphOffsetY write SetGlyphOffsetY;
    /// <summary>Gap between neighbouring buttons (dp). 0 = buttons touch, like Windows 11.</summary>
    property ButtonSpacing: Single read FButtonSpacing write SetButtonSpacing;
    /// <summary>Empty = Segoe Fluent Icons (Windows 11) / Segoe MDL2 Assets (Windows 10).</summary>
    property IconFontFamily: string read FIconFontFamily write SetIconFontFamily;
    property ButtonWidth: Single read FButtonWidth write SetButtonWidth stored IsButtonWidthStored nodefault;
    property ShowMinimizeButton: Boolean read FShowMinimizeButton write SetShowMinimizeButton default True;
    property ShowMaximizeButton: Boolean read FShowMaximizeButton write SetShowMaximizeButton default True;
    property ShowCloseButton: Boolean read FShowCloseButton write SetShowCloseButton default True;
    property Colors: TCWSFMXTitleBarColors read FColors write SetColors;
    /// <summary>Colors of minimize/maximize and custom buttons with ParentColors = True.</summary>
    property ButtonColors: TCWSFMXButtonColors read FButtonColors write SetButtonColors;
    property CloseButtonColors: TCWSFMXButtonColors read FCloseButtonColors write SetCloseButtonColors;
    property Buttons: TCWSFMXTitleBarButtons read FButtons write SetButtons;
    /// <summary>Themed window system menu (Alt+Space, click on the icon, right
    /// click on the caption).</summary>
    property SystemMenu: TCWSFMXSystemMenu read FSystemMenu write SetSystemMenu;
    property OnButtonClick: TCWSFMXTitleBarButtonClickEvent read FOnButtonClick write FOnButtonClick;
  end;

implementation

uses
  System.Math, FMX.TextLayout, CWSFMX.WinUI.Graphics;

const
  IconSize = 16;
  IconMarginLeft = 16;
  IconMarginAfterButtons = 8;
  IconTitleSpacing = 12;
  TitleMarginRight = 8;

function IsVisibleColor(const AColor: TAlphaColor): Boolean; inline;
begin
  Result := TAlphaColorRec(AColor).A > 0;
end;

/// <summary>Offset that moves the ink (drawn pixels) of AText to the center of a
/// box of ABoxSize, when the text is laid out centered in that box. Font line
/// boxes are not symmetric (ascent <> descent, icon fonts have their own metrics),
/// so plain TTextAlign.Center leaves glyphs visibly off-center.</summary>
function InkCenterOffset(const ACanvas: TCanvas; const AText, AFamily: string;
  const ASize: Single; const ABoxSize: TSizeF): TPointF;
var
  Layout: TTextLayout;
  Path: TPathData;
  Ink: TRectF;
begin
  Result := TPointF.Zero;
  if (AText = '') or (ABoxSize.Width <= 0) or (ABoxSize.Height <= 0) then
    Exit;
  Layout := TTextLayoutManager.DefaultTextLayout.Create(ACanvas);
  try
    Layout.BeginUpdate;
    try
      Layout.Text := AText;
      Layout.Font.Family := AFamily;
      Layout.Font.Size := ASize;
      Layout.WordWrap := False;
      Layout.HorizontalAlign := TTextAlign.Center;
      Layout.VerticalAlign := TTextAlign.Center;
      Layout.TopLeft := TPointF.Zero;
      Layout.MaxSize := TPointF.Create(ABoxSize.Width, ABoxSize.Height);
    finally
      Layout.EndUpdate;
    end;
    Path := TPathData.Create;
    try
      Layout.ConvertToPath(Path);
      if Path.IsEmpty then
        Exit;
      Ink := Path.GetBounds;
    finally
      Path.Free;
    end;
  finally
    Layout.Free;
  end;
  if Ink.IsEmpty then
    Exit;
  Result := TPointF.Create(ABoxSize.Width / 2 - Ink.CenterPoint.X,
    ABoxSize.Height / 2 - Ink.CenterPoint.Y);
end;

{ TCWSFMXColorSet }

constructor TCWSFMXColorSet.Create(const ACount: Integer);
begin
  inherited Create;
  SetLength(FColors, ACount);
  SetLength(FThemeColors, ACount);
  FUseThemeColors := True;
end;

procedure TCWSFMXColorSet.Assign(Source: TPersistent);
begin
  if (Source is TCWSFMXColorSet) and (TCWSFMXColorSet(Source).ClassType = ClassType) then
  begin
    FColors := Copy(TCWSFMXColorSet(Source).FColors);
    FUseThemeColors := TCWSFMXColorSet(Source).FUseThemeColors;
    if FUseThemeColors then
      FColors := Copy(FThemeColors);
    Changed;
  end
  else
    inherited;
end;

procedure TCWSFMXColorSet.Changed;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TCWSFMXColorSet.GetColor(Index: Integer): TAlphaColor;
begin
  Result := FColors[Index];
end;

function TCWSFMXColorSet.IsColorStored(Index: Integer): Boolean;
begin
  Result := not FUseThemeColors;
end;

procedure TCWSFMXColorSet.SetColor(Index: Integer; const Value: TAlphaColor);
begin
  if (FColors[Index] = Value) and not FUseThemeColors then
    Exit;
  FColors[Index] := Value;
  FUseThemeColors := False;
  Changed;
end;

procedure TCWSFMXColorSet.SetThemeColors(const AColors: array of TAlphaColor);
var
  I: Integer;
begin
  for I := 0 to Min(Integer(High(AColors)), Length(FThemeColors) - 1) do
    FThemeColors[I] := AColors[I];
  if FUseThemeColors then
  begin
    FColors := Copy(FThemeColors);
    Changed;
  end;
end;

procedure TCWSFMXColorSet.SetUseThemeColors(const Value: Boolean);
begin
  if FUseThemeColors = Value then
    Exit;
  FUseThemeColors := Value;
  if Value then
    FColors := Copy(FThemeColors);
  Changed;
end;

{ TCWSFMXButtonColors }

constructor TCWSFMXButtonColors.Create;
begin
  inherited Create(8);
  ApplyPalette(TCWSFMXPalette.Light.Button);
end;

procedure TCWSFMXButtonColors.ApplyPalette(const APalette: TCWSFMXButtonPalette);
begin
  SetThemeColors([APalette.NormalBackground, APalette.NormalForeground,
    APalette.HoverBackground, APalette.HoverForeground,
    APalette.PressedBackground, APalette.PressedForeground,
    APalette.DisabledForeground, APalette.InactiveForeground]);
end;

function TCWSFMXButtonColors.Background(const AState: TCWSFMXButtonVisualState): TAlphaColor;
begin
  case AState of
    bvsHover: Result := HoverBackground;
    bvsPressed: Result := PressedBackground;
  else
    Result := NormalBackground;
  end;
end;

function TCWSFMXButtonColors.Foreground(const AState: TCWSFMXButtonVisualState;
  const AWindowActive: Boolean): TAlphaColor;
begin
  case AState of
    bvsHover: Result := HoverForeground;
    bvsPressed: Result := PressedForeground;
    bvsDisabled: Result := DisabledForeground;
  else
    if AWindowActive then
      Result := NormalForeground
    else
      Result := InactiveForeground;
  end;
end;

{ TCWSFMXTitleBarColors }

constructor TCWSFMXTitleBarColors.Create;
begin
  inherited Create(4);
  ApplyPalette(TCWSFMXPalette.Light);
end;

procedure TCWSFMXTitleBarColors.ApplyPalette(const APalette: TCWSFMXPalette);
begin
  SetThemeColors([APalette.TitleBarBackground, APalette.TitleBarInactiveBackground,
    APalette.TitleText, APalette.TitleTextInactive]);
end;

{ TCWSFMXTitleBarButton }

constructor TCWSFMXTitleBarButton.CreateButton(const ATitleBar: TCWSFMXTitleBar;
  const AKind: TCWSFMXTitleBarButtonKind);
begin
  inherited Create(nil);
  FTitleBar := ATitleBar;
  FKind := AKind;
  Stored := False;
  Locked := True;
  CanFocus := False;
  HitTest := True;
  Width := WinUICaptionButtonDefaultWidth;
  Parent := ATitleBar;
end;

procedure TCWSFMXTitleBarButton.DoMouseEnter;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXTitleBarButton.DoMouseLeave;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXTitleBarButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  // Treat a fast second click as a normal click (WinUI buttons have no double click).
  inherited MouseDown(Button, Shift - [ssDouble], X, Y);
  Repaint;
end;

procedure TCWSFMXTitleBarButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXTitleBarButton.Paint;
var
  R: TRectF;
  State: TCWSFMXButtonVisualState;
  Active: Boolean;
  Bg: TAlphaColor;
  Family, Key: string;
  Size: Single;
begin
  if FColors = nil then
    Exit;
  R := LocalRect;
  State := VisualState;
  Active := (FTitleBar = nil) or FTitleBar.WindowActive;

  Bg := FColors.Background(State);
  if IsVisibleColor(Bg) then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Bg;
    Canvas.FillRect(R, 0, 0, [], AbsoluteOpacity);
  end;

  if FGlyph <> '' then
  begin
    if FFontFamily <> '' then
      Family := FFontFamily
    else if FTitleBar <> nil then
      Family := FTitleBar.EffectiveIconFontFamily
    else
      Family := '';
    if FFontSize > 0 then
      Size := FFontSize
    else
      Size := WinUIIconFontSize;

    Key := Format('%s|%s|%g|%g|%g', [FGlyph, Family, Size, R.Width, R.Height]);
    if Key <> FCenterKey then
    begin
      FCenterOffset := InkCenterOffset(Canvas, FGlyph, Family, Size, R.Size);
      FCenterKey := Key;
    end;
    R.Offset(FCenterOffset);
    if FIcon <> nil then
      R := FIcon.OffsetRect(R);
    if FTitleBar <> nil then
      R.Offset(FTitleBar.GlyphOffsetX, FTitleBar.GlyphOffsetY);

    Canvas.Font.Family := Family;
    Canvas.Font.Size := Size;
    Canvas.Font.Style := [];
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := FColors.Foreground(State, Active);
    Canvas.FillText(R, FGlyph, False, AbsoluteOpacity, [], TTextAlign.Center, TTextAlign.Center);
    // The accent layer of the icon on the same cell (the offset of the glyph).
    if (FIcon <> nil) and (FIcon.Glyph = FGlyph) and FIcon.HasAccentGlyph then
    begin
      Canvas.Fill.Color := IconAccent(State, Active);
      Canvas.FillText(R, FIcon.AccentGlyph, False, AbsoluteOpacity, [], TTextAlign.Center, TTextAlign.Center);
    end;
  end
  else if (FIcon <> nil) and FIcon.HasPath then
  begin
    if FFontSize > 0 then
      Size := FFontSize
    else
      Size := WinUIIconFontSize;
    R := TRectF.Create(0, 0, Size, Size).CenterAt(LocalRect);
    R := TRectF.Create(Round(R.Left), Round(R.Top), Round(R.Left) + Size, Round(R.Top) + Size);
    R := FIcon.OffsetRect(R);
    if FTitleBar <> nil then
      R.Offset(FTitleBar.GlyphOffsetX, FTitleBar.GlyphOffsetY);
    DrawIconPathTwoTone(Canvas, FIcon.Path, FIcon.AccentPath, FIcon.ViewBoxRect, R,
      FColors.Foreground(State, Active), IconAccent(State, Active), AbsoluteOpacity);
  end;
end;

function TCWSFMXTitleBarButton.IconAccent(const AState: TCWSFMXButtonVisualState;
  const AActive: Boolean): TAlphaColor;
begin
  // One color when disabled, in an inactive window and outside a title bar.
  Result := FColors.Foreground(AState, AActive);
  if (FTitleBar <> nil) and AActive and (AState <> bvsDisabled) then
    Result := IconAccentColor(FTitleBar.Palette, Result);
end;

procedure TCWSFMXTitleBarButton.SetColors(const Value: TCWSFMXButtonColors);
begin
  if FColors <> Value then
  begin
    FColors := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBarButton.SetFontFamily(const Value: string);
begin
  if FFontFamily <> Value then
  begin
    FFontFamily := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBarButton.SetFontSize(const Value: Single);
begin
  if not SameValue(FFontSize, Value) then
  begin
    FFontSize := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBarButton.SetGlyph(const Value: string);
begin
  if FGlyph <> Value then
  begin
    FGlyph := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBarButton.SetNonClientState(const AHover, APressed: Boolean);
begin
  if (FNcHover <> AHover) or (FNcPressed <> APressed) then
  begin
    FNcHover := AHover;
    FNcPressed := APressed;
    Repaint;
  end;
end;

function TCWSFMXTitleBarButton.VisualState: TCWSFMXButtonVisualState;
begin
  if not AbsoluteEnabled then
    Result := bvsDisabled
  else if FNcPressed or (Pressed and IsMouseOver) then
    Result := bvsPressed
  else if FNcHover or (IsMouseOver and not Pressed) then
    Result := bvsHover
  else
    Result := bvsNormal;
end;

{ TCWSFMXTitleBarButtonItem }

constructor TCWSFMXTitleBarButtonItem.Create(Collection: TCollection);
begin
  FParentColors := True;
  FWidth := WinUICaptionButtonDefaultWidth;
  FColors := TCWSFMXButtonColors.Create;
  FColors.OnChange := ColorsChanged;
  FButton := TCWSFMXTitleBarButton.CreateButton((Collection as TCWSFMXTitleBarButtons).TitleBar, tbkCustom);
  FButton.OnClick := ButtonClick;
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  FButton.Icon := FIcon;
  inherited Create(Collection);
  if TitleBar <> nil then
    FColors.ApplyPalette(TitleBar.Palette.Button);
  UpdateButtonColors;
end;

destructor TCWSFMXTitleBarButtonItem.Destroy;
begin
  FreeAndNil(FButton);
  inherited;
  FColors.Free;
  FIcon.Free;
end;

procedure TCWSFMXTitleBarButtonItem.Assign(Source: TPersistent);
var
  Src: TCWSFMXTitleBarButtonItem;
begin
  if Source is TCWSFMXTitleBarButtonItem then
  begin
    Src := TCWSFMXTitleBarButtonItem(Source);
    FName := Src.Name;
    Icon := Src.Icon;
    FontSize := Src.FontSize;
    Hint := Src.Hint;
    Width := Src.Width;
    Position := Src.Position;
    Visible := Src.Visible;
    Enabled := Src.Enabled;
    Colors := Src.Colors;
    ParentColors := Src.ParentColors;
    FTag := Src.Tag;
    FOnClick := Src.OnClick;
  end
  else
    inherited;
end;

procedure TCWSFMXTitleBarButtonItem.ButtonClick(Sender: TObject);
begin
  if Assigned(FOnClick) then
    FOnClick(Self);
  if TitleBar <> nil then
    TitleBar.DoButtonClick(Self);
end;

procedure TCWSFMXTitleBarButtonItem.ColorsChanged(Sender: TObject);
begin
  // Custom colors assigned to the item -> stop following TitleBar.ButtonColors.
  if not FColors.UseThemeColors then
    FParentColors := False;
  UpdateButtonColors;
end;

function TCWSFMXTitleBarButtonItem.GetDisplayName: string;
begin
  if FName <> '' then
    Result := FName
  else if Hint <> '' then
    Result := Hint
  else
    Result := inherited GetDisplayName;
end;

function TCWSFMXTitleBarButtonItem.GetEnabled: Boolean;
begin
  Result := FButton.Enabled;
end;

function TCWSFMXTitleBarButtonItem.GetFontFamily: string;
begin
  Result := FIcon.FontFamily;
end;

function TCWSFMXTitleBarButtonItem.GetFontSize: Single;
begin
  Result := FButton.FontSize;
end;

function TCWSFMXTitleBarButtonItem.GetGlyph: string;
begin
  Result := FIcon.Glyph;
end;

procedure TCWSFMXTitleBarButtonItem.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXTitleBarButtonItem.IconChanged(Sender: TObject);
begin
  // The button paints Glyph with its font itself, and the path from Icon.
  FButton.Glyph := FIcon.Glyph;
  FButton.FontFamily := FIcon.FontFamily;
  FButton.Repaint;
end;

function TCWSFMXTitleBarButtonItem.GetHint: string;
begin
  Result := FButton.Hint;
end;

function TCWSFMXTitleBarButtonItem.GetTitleBar: TCWSFMXTitleBar;
begin
  if Collection is TCWSFMXTitleBarButtons then
    Result := TCWSFMXTitleBarButtons(Collection).TitleBar
  else
    Result := nil;
end;

function TCWSFMXTitleBarButtonItem.GetVisible: Boolean;
begin
  Result := FButton.Visible;
end;

function TCWSFMXTitleBarButtonItem.IsColorsStored: Boolean;
begin
  Result := not FParentColors;
end;

function TCWSFMXTitleBarButtonItem.IsFontSizeStored: Boolean;
begin
  Result := not SameValue(FButton.FontSize, 0);
end;

function TCWSFMXTitleBarButtonItem.IsWidthStored: Boolean;
begin
  Result := not SameValue(FWidth, WinUICaptionButtonDefaultWidth);
end;

procedure TCWSFMXTitleBarButtonItem.SetColors(const Value: TCWSFMXButtonColors);
begin
  FColors.Assign(Value);
end;

procedure TCWSFMXTitleBarButtonItem.SetEnabled(const Value: Boolean);
begin
  FButton.Enabled := Value;
  FButton.Repaint;
end;

procedure TCWSFMXTitleBarButtonItem.SetFontFamily(const Value: string);
begin
  FIcon.FontFamily := Value;
end;

procedure TCWSFMXTitleBarButtonItem.SetFontSize(const Value: Single);
begin
  FButton.FontSize := Value;
end;

procedure TCWSFMXTitleBarButtonItem.SetGlyph(const Value: string);
begin
  FIcon.Glyph := Value;
end;

procedure TCWSFMXTitleBarButtonItem.SetHint(const Value: string);
begin
  FButton.Hint := Value;
  FButton.ShowHint := Value <> '';
end;

procedure TCWSFMXTitleBarButtonItem.SetParentColors(const Value: Boolean);
begin
  if FParentColors <> Value then
  begin
    FParentColors := Value;
    UpdateButtonColors;
  end;
end;

procedure TCWSFMXTitleBarButtonItem.SetPosition(const Value: TCWSFMXTitleButtonPosition);
begin
  if FPosition <> Value then
  begin
    FPosition := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTitleBarButtonItem.SetVisible(const Value: Boolean);
begin
  if FButton.Visible <> Value then
  begin
    FButton.Visible := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTitleBarButtonItem.SetWidth(const Value: Single);
begin
  if not SameValue(FWidth, Value) then
  begin
    FWidth := Max(0, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXTitleBarButtonItem.UpdateButtonColors;
begin
  if FParentColors and (TitleBar <> nil) then
    FButton.Colors := TitleBar.ButtonColors
  else
    FButton.Colors := FColors;
  FButton.Repaint;
end;

{ TCWSFMXTitleBarButtons }

constructor TCWSFMXTitleBarButtons.Create(const ATitleBar: TCWSFMXTitleBar);
begin
  inherited Create(ATitleBar, TCWSFMXTitleBarButtonItem);
end;

function TCWSFMXTitleBarButtons.Add: TCWSFMXTitleBarButtonItem;
begin
  Result := TCWSFMXTitleBarButtonItem(inherited Add);
end;

function TCWSFMXTitleBarButtons.FindByName(const AName: string): TCWSFMXTitleBarButtonItem;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if SameText(Items[I].Name, AName) then
      Exit(Items[I]);
  Result := nil;
end;

function TCWSFMXTitleBarButtons.GetItem(Index: Integer): TCWSFMXTitleBarButtonItem;
begin
  Result := TCWSFMXTitleBarButtonItem(inherited GetItem(Index));
end;

function TCWSFMXTitleBarButtons.GetTitleBar: TCWSFMXTitleBar;
begin
  Result := TCWSFMXTitleBar(Owner);
end;

procedure TCWSFMXTitleBarButtons.SetItem(Index: Integer; const Value: TCWSFMXTitleBarButtonItem);
begin
  inherited SetItem(Index, Value);
end;

procedure TCWSFMXTitleBarButtons.Update(Item: TCollectionItem);
begin
  inherited;
  if TitleBar <> nil then
    TitleBar.LayoutContent;
end;

{ TCWSFMXTitleBar }

constructor TCWSFMXTitleBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FUserVisible := True;
  HitTest := False;
  CanFocus := False;
  Align := TAlignLayout.Top;
  Size.Height := WinUITitleBarDefaultHeight;

  FShowIcon := True;
  FShowTitle := True;
  FShowMinimizeButton := True;
  FShowMaximizeButton := True;
  FShowCloseButton := True;
  FAllowMinimize := True;
  FAllowMaximize := True;
  FAllowClose := True;
  FWindowActive := True;
  FButtonWidth := WinUICaptionButtonDefaultWidth;
  FTitleFontFamily := WinUITitleFontFamily;
  FTitleFontSize := WinUITitleFontSize;
  FPalette := TCWSFMXPalette.Light;

  FColors :=TCWSFMXTitleBarColors.Create;
  FColors.OnChange := ColorsChanged;
  FButtonColors := TCWSFMXButtonColors.Create;
  FButtonColors.OnChange := ColorsChanged;
  FCloseButtonColors := TCWSFMXButtonColors.Create;
  FCloseButtonColors.ApplyPalette(TCWSFMXPalette.Light.CloseButton);
  FCloseButtonColors.OnChange := ColorsChanged;

  FIcon := TBitmap.Create;
  FIcon.OnChange := IconChanged;
  FDeviceRestoredId := TMessageManager.DefaultManager.SubscribeToMessage(TCWSFMXDeviceRestoredMessage,
    DeviceRestoredHandler);

  FMinButton := CreateCaptionButton(tbkMinimize, WinUIGlyphMinimize);
  FMaxButton := CreateCaptionButton(tbkMaximize, WinUIGlyphMaximize);
  FCloseButton := CreateCaptionButton(tbkClose, WinUIGlyphClose);
  FCloseButton.Colors := FCloseButtonColors;

  FButtons := TCWSFMXTitleBarButtons.Create(Self);
  FSystemMenu := TCWSFMXSystemMenu.Create(Self);
end;

procedure TCWSFMXTitleBar.ConnectHost(const AHost: ICWSFMXTitleBarHost);
var
  MenuHost: ICWSFMXSystemMenuHost; // the form - not reference counted
begin
  MenuHost := nil;
  if FHost = AHost then
    Exit;
  FHost := AHost;
  // The form hosts the menu too.
  if AHost <> nil then
    Supports(AHost, ICWSFMXSystemMenuHost, MenuHost);
  FSystemMenu.Host := MenuHost;
  if AHost <> nil then
    AHost.TitleBarAttach(Self);
  SyncWidthToForm;
  LayoutContent;
end;

function TCWSFMXTitleBar.FormAlignedWidth: Single;
begin
  Result := Width;
  // A freshly dropped bar still has its default size until the form aligns it
  // (in the Form Designer that can take a while): with that width the right
  // aligned buttons land at a negative X and pile up on the left.
  if (FHost <> nil) and (Parent is TCommonCustomForm) and
    (Align in [TAlignLayout.Top, TAlignLayout.MostTop, TAlignLayout.Bottom,
      TAlignLayout.MostBottom, TAlignLayout.Client]) and
    (TCommonCustomForm(Parent).ClientWidth > 0) then
    Result := TCommonCustomForm(Parent).ClientWidth;
end;

procedure TCWSFMXTitleBar.SyncWidthToForm;
var
  W: Single;
begin
  if csLoading in ComponentState then
    Exit;
  W := FormAlignedWidth;
  if not SameValue(Width, W) then
    Width := W;
end;

procedure TCWSFMXTitleBar.DisconnectFromHost;
var
  Old: ICWSFMXTitleBarHost;
begin
  Old := FHost;
  if Old = nil then
    Exit;
  FHost := nil;
  if FSystemMenu <> nil then
    FSystemMenu.DisconnectHost;
  Old.TitleBarDetach(Self);
end;

procedure TCWSFMXTitleBar.DoRootChanged;
var
  Form: TObject;
  AHost: ICWSFMXTitleBarHost;
begin
  inherited;
  AHost := nil;
  if Root <> nil then
  begin
    Form := Root.GetObject;
    if (Form <> nil) and not Supports(Form, ICWSFMXTitleBarHost, AHost) then
      AHost := nil;
  end;
  if AHost = nil then
    DisconnectFromHost
  else
  begin
    if (FHost <> nil) and (FHost <> AHost) then
      DisconnectFromHost;
    ConnectHost(AHost);
  end;
end;

destructor TCWSFMXTitleBar.Destroy;
begin
  TMessageManager.DefaultManager.Unsubscribe(TCWSFMXDeviceRestoredMessage, FDeviceRestoredId);
  DisconnectFromHost;
  // Items own their button controls - free them before the children list goes.
  FreeAndNil(FButtons);
  FreeAndNil(FSystemMenu);
  inherited;
  FIcon.Free;
  FIconCopy.Free;
  FDefaultIcon.Free;
  FColors.Free;
  FButtonColors.Free;
  FCloseButtonColors.Free;
end;

function TCWSFMXTitleBar.CreateCaptionButton(const AKind: TCWSFMXTitleBarButtonKind;
  const AGlyph: string): TCWSFMXTitleBarButton;
begin
  Result := TCWSFMXTitleBarButton.CreateButton(Self, AKind);
  Result.Glyph := AGlyph;
  Result.Colors := FButtonColors;
  Result.OnClick := CaptionButtonClick;
end;

procedure TCWSFMXTitleBar.ApplyPalette(const APalette: TCWSFMXPalette);
var
  I: Integer;
begin
  FPalette := APalette;
  FColors.ApplyPalette(APalette);
  FButtonColors.ApplyPalette(APalette.Button);
  FCloseButtonColors.ApplyPalette(APalette.CloseButton);
  if FButtons <> nil then
    for I := 0 to FButtons.Count - 1 do
      FButtons[I].Colors.ApplyPalette(APalette.Button);
  Repaint;
  RepaintButtons;
end;

procedure TCWSFMXTitleBar.CaptionButtonClick(Sender: TObject);
begin
  if FHost = nil then
    Exit;
  if Sender = FMinButton then
    FHost.MinimizeWindow
  else if Sender = FMaxButton then
    FHost.ToggleMaximizeWindow
  else if Sender = FCloseButton then
    FHost.CloseWindow;
end;

procedure TCWSFMXTitleBar.ColorsChanged(Sender: TObject);
var
  I: Integer;
begin
  if (Sender = FButtonColors) and (FButtons <> nil) then
    for I := 0 to FButtons.Count - 1 do
      FButtons[I].UpdateButtonColors;
  Repaint;
  RepaintButtons;
end;

procedure TCWSFMXTitleBar.DoButtonClick(const AItem: TCWSFMXTitleBarButtonItem);
begin
  if Assigned(FOnButtonClick) then
    FOnButtonClick(Self, AItem);
end;

function TCWSFMXTitleBar.EffectiveIconFontFamily: string;
begin
  if FIconFontFamily <> '' then
    Result := FIconFontFamily
  else if TOSVersion.Check(10) and (TOSVersion.Build >= 22000) then
    Result := 'Segoe Fluent Icons'
  else
    Result := 'Segoe MDL2 Assets';
end;

function TCWSFMXTitleBar.EffectiveTitle: string;
begin
  if FTitle <> '' then
    Result := FTitle
  else if FHost <> nil then
    Result := FHost.GetWindowCaption
  else
    Result := '';
end;

function TCWSFMXTitleBar.GetBarHeight: Single;
begin
  Result := Size.Height;
end;

function TCWSFMXTitleBar.HasInteractiveChildAt(const AParent: TFmxObject; const APoint: TPointF): Boolean;
var
  I: Integer;
  Child: TFmxObject;
  Ctrl: TControl;
begin
  for I := AParent.ChildrenCount - 1 downto 0 do
  begin
    Child := AParent.Children[I];
    if not (Child is TControl) then
      Continue;
    Ctrl := TControl(Child);
    if not Ctrl.Visible then
      Continue;
    if Ctrl.HitTest and Ctrl.AbsoluteRect.Contains(APoint) then
      Exit(True);
    if HasInteractiveChildAt(Ctrl, APoint) then
      Exit(True);
  end;
  Result := False;
end;

function TCWSFMXTitleBar.HitTestArea(const AFormPoint: TPointF): TCWSFMXHitArea;
begin
  if not Visible or not AbsoluteRect.Contains(AFormPoint) then
    Exit(whaNone);
  if FMaxButton.Visible and FMaxButton.AbsoluteEnabled and FMaxButton.AbsoluteRect.Contains(AFormPoint) then
    Exit(whaMaxButton);
  if not FIconRect.IsEmpty and FIconRect.Contains(AbsoluteToLocal(AFormPoint)) then
    Exit(whaSysMenu);
  if HasInteractiveChildAt(Self, AFormPoint) then
    Exit(whaClient);
  Result := whaCaption;
end;

procedure TCWSFMXTitleBar.IconChanged(Sender: TObject);
begin
  FreeAndNil(FIconCopy);
  if not FIcon.IsEmpty and not (csDesigning in ComponentState) then
  begin
    FIconCopy := TBitmapSurface.Create;
    FIconCopy.Assign(FIcon);
  end;
  Repaint;
end;

procedure TCWSFMXTitleBar.DeviceRestoredHandler(const Sender: TObject; const M: TMessage);
var
  Pixels: TBitmapSurface;
begin
  // IconChanged makes a new copy from the restored icon.
  Pixels := FIconCopy;
  FIconCopy := nil;
  if Pixels <> nil then
  try
    FIcon.Assign(Pixels);
  finally
    Pixels.Free;
  end;
end;

procedure TCWSFMXTitleBar.SetTitleOffsetX(const Value: Single);
begin
  if not SameValue(FTitleOffsetX, Value) then
  begin
    FTitleOffsetX := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetTitleOffsetY(const Value: Single);
begin
  if not SameValue(FTitleOffsetY, Value) then
  begin
    FTitleOffsetY := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetIconOffsetX(const Value: Single);
begin
  if not SameValue(FIconOffsetX, Value) then
  begin
    FIconOffsetX := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetIconOffsetY(const Value: Single);
begin
  if not SameValue(FIconOffsetY, Value) then
  begin
    FIconOffsetY := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetGlyphOffsetX(const Value: Single);
begin
  if not SameValue(FGlyphOffsetX, Value) then
  begin
    FGlyphOffsetX := Value;
    RepaintButtons;
  end;
end;

procedure TCWSFMXTitleBar.SetGlyphOffsetY(const Value: Single);
begin
  if not SameValue(FGlyphOffsetY, Value) then
  begin
    FGlyphOffsetY := Value;
    RepaintButtons;
  end;
end;

procedure TCWSFMXTitleBar.SetButtonSpacing(const Value: Single);
begin
  if not SameValue(FButtonSpacing, Max(Value, 0)) then
  begin
    FButtonSpacing := Max(Value, 0);
    LayoutContent;
  end;
end;

function TCWSFMXTitleBar.IsIconStored: Boolean;
begin
  Result := not FIcon.IsEmpty;
end;

function TCWSFMXTitleBar.EffectiveIcon: TBitmap;
const
  // Loaded at 2x the drawn size, so it stays sharp up to 200 % scaling.
  DefaultIconPixels = IconSize * 2;
begin
  if not FIcon.IsEmpty then
    Exit(FIcon);
  if not FDefaultIconLoaded or (FDefaultIconGeneration <> CWSFMXBitmapGeneration) then
  begin
    FDefaultIconLoaded := True;
    FDefaultIconGeneration := CWSFMXBitmapGeneration;
    FreeAndNil(FDefaultIcon);
    FDefaultIcon := TBitmap.Create;
    if not LoadApplicationIcon(FDefaultIcon, DefaultIconPixels, csDesigning in ComponentState) then
      FDefaultIcon.SetSize(0, 0);
  end;
  Result := FDefaultIcon;
end;

function TCWSFMXTitleBar.ModeHeight: Single;
begin
  if FHeightMode = thmTall then
    Result := WinUITitleBarTallHeight
  else
    Result := WinUITitleBarDefaultHeight;
end;

function TCWSFMXTitleBar.ModeButtonWidth: Single;
begin
  if FHeightMode = thmTall then
    Result := WinUICaptionButtonTallWidth
  else
    Result := WinUICaptionButtonDefaultWidth;
end;

function TCWSFMXTitleBar.IsBarHeightStored: Boolean;
begin
  // Standard / tall heights follow from HeightMode.
  Result := FHeightMode = thmCustom;
end;

function TCWSFMXTitleBar.IsButtonWidthStored: Boolean;
begin
  Result := not SameValue(FButtonWidth, ModeButtonWidth);
end;

procedure TCWSFMXTitleBar.SetHeightMode(const Value: TCWSFMXTitleBarHeightMode);
begin
  if FHeightMode = Value then
    Exit;
  FHeightMode := Value;
  if Value <> thmCustom then
  begin
    FButtonWidth := ModeButtonWidth;
    Size.Height := ModeHeight;
    LayoutContent;
  end;
end;

function TCWSFMXTitleBar.IsTitleFontFamilyStored: Boolean;
begin
  Result := FTitleFontFamily <> WinUITitleFontFamily;
end;

function TCWSFMXTitleBar.IsTitleFontSizeStored: Boolean;
begin
  Result := not SameValue(FTitleFontSize, WinUITitleFontSize);
end;

procedure TCWSFMXTitleBar.LayoutContent;
var
  LeftX, RightX: Single;
  I: Integer;
  Item: TCWSFMXTitleBarButtonItem;
  FirstRight, FirstLeft: Boolean;

  procedure PlaceRight(const AButton: TCWSFMXTitleBarButton; const AWidth: Single);
  begin
    if not FirstRight then
      RightX := RightX - FButtonSpacing;
    FirstRight := False;
    RightX := RightX - AWidth;
    AButton.SetBounds(RightX, 0, AWidth, Height);
  end;

begin
  if (FMinButton = nil) or (FButtons = nil) then
    Exit;

  FMinButton.Visible := FShowMinimizeButton and FAllowMinimize;
  FMaxButton.Visible := FShowMaximizeButton and FAllowMaximize;
  FCloseButton.Visible := FShowCloseButton and FAllowClose;

  RightX := FormAlignedWidth;
  FirstRight := True;
  if FCloseButton.Visible then
    PlaceRight(FCloseButton, FButtonWidth);
  if FMaxButton.Visible then
    PlaceRight(FMaxButton, FButtonWidth);
  if FMinButton.Visible then
    PlaceRight(FMinButton, FButtonWidth);

  // Right custom buttons: first item is the leftmost one.
  for I := FButtons.Count - 1 downto 0 do
  begin
    Item := FButtons[I];
    if Item.Visible and (Item.Position = tbpRight) then
      PlaceRight(Item.Button, Item.Width);
  end;

  LeftX := 0;
  FirstLeft := True;
  for I := 0 to FButtons.Count - 1 do
  begin
    Item := FButtons[I];
    if Item.Visible and (Item.Position = tbpLeft) then
    begin
      if not FirstLeft then
        LeftX := LeftX + FButtonSpacing;
      FirstLeft := False;
      Item.Button.SetBounds(LeftX, 0, Item.Width, Height);
      LeftX := LeftX + Item.Width;
    end;
  end;

  FContentLeft := LeftX;
  FContentRight := Max(LeftX, RightX);
  Repaint;
end;

procedure TCWSFMXTitleBar.SetCaptionOverlay(const Value: TAlphaColor);
begin
  if FCaptionOverlay <> Value then
  begin
    FCaptionOverlay := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.Paint;
var
  R, TextRect: TRectF;
  OverlayRect: TRectF;
  Button: TCWSFMXTitleBarButton;
  X, TextWidth, CenteredX: Single;
  Bg, Fg: TAlphaColor;
  Caption, CenterKey: string;
  Layout: TTextLayout;
  IconBmp: TBitmap;
begin
  // Self-heal a stale size (see FormAlignedWidth): the next paint is laid out right.
  if not SameValue(Width, FormAlignedWidth) then
    SyncWidthToForm;
  R := LocalRect;
  if FWindowActive then
  begin
    Bg := FColors.Background;
    Fg := FColors.Title;
  end
  else
  begin
    Bg := FColors.InactiveBackground;
    Fg := FColors.InactiveTitle;
  end;

  if IsVisibleColor(Bg) then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Bg;
    Canvas.FillRect(R, 0, 0, [], AbsoluteOpacity);
  end;

  // Overlay under the caption buttons (they paint on top of it).
  if IsVisibleColor(FCaptionOverlay) then
  begin
    OverlayRect := TRectF.Empty;
    for Button in [FMinButton, FMaxButton, FCloseButton] do
      if (Button <> nil) and Button.Visible then
        if OverlayRect.IsEmpty then
          OverlayRect := Button.BoundsRect
        else
          OverlayRect := TRectF.Union(OverlayRect, Button.BoundsRect);
    if not OverlayRect.IsEmpty then
    begin
      Canvas.Fill.Kind := TBrushKind.Solid;
      Canvas.Fill.Color := FCaptionOverlay;
      Canvas.FillRect(OverlayRect, 0, 0, [], AbsoluteOpacity);
    end;
  end;

  if FContentLeft > 0 then
    X := FContentLeft + IconMarginAfterButtons
  else
    X := IconMarginLeft;

  FIconRect := TRectF.Empty;
  if FShowIcon then
    IconBmp := EffectiveIcon
  else
    IconBmp := nil;
  if (IconBmp <> nil) and not IconBmp.IsEmpty then
  begin
    FIconRect := TRectF.Create(X, (R.Height - IconSize) / 2, X + IconSize, (R.Height + IconSize) / 2);
    X := FIconRect.Right + IconTitleSpacing;
    // The offset moves the icon and its click area, not the title.
    FIconRect.Offset(FIconOffsetX, FIconOffsetY);
    Canvas.DrawBitmap(IconBmp, TRectF.Create(0, 0, IconBmp.Width, IconBmp.Height), FIconRect, AbsoluteOpacity, False);
  end;

  if not FShowTitle then
    Exit;
  Caption := EffectiveTitle;
  if Caption = '' then
    Exit;

  TextRect := TRectF.Create(X, 0, FContentRight - TitleMarginRight, R.Height);
  if TextRect.Width <= 0 then
    Exit;

  // Center on the capital letters ("H"), so the title does not move with the
  // text (descenders) and lines up with the icon and the button glyphs.
  CenterKey := Format('%s|%g|%g', [FTitleFontFamily, FTitleFontSize, R.Height]);
  if CenterKey <> FTitleCenterKey then
  begin
    FTitleCenterOffsetY := InkCenterOffset(Canvas, 'H', FTitleFontFamily, FTitleFontSize,
      TSizeF.Create(Max(R.Width, 1), R.Height)).Y;
    FTitleCenterKey := CenterKey;
  end;
  TextRect.Offset(FTitleOffsetX, FTitleCenterOffsetY + FTitleOffsetY);

  Layout := TTextLayoutManager.DefaultTextLayout.Create(Canvas);
  try
    Layout.BeginUpdate;
    try
      Layout.Text := Caption;
      Layout.Font.Family := FTitleFontFamily;
      Layout.Font.Size := FTitleFontSize;
      Layout.Color := Fg;
      Layout.Opacity := AbsoluteOpacity;
      Layout.WordWrap := False;
      Layout.Trimming := TTextTrimming.Character;
      Layout.HorizontalAlign := TTextAlign.Leading;
      Layout.VerticalAlign := TTextAlign.Center;
      Layout.TopLeft := TextRect.TopLeft;
      Layout.MaxSize := TPointF.Create(TextRect.Width, TextRect.Height);
    finally
      Layout.EndUpdate;
    end;

    if FTitleAlignment = ttaCenter then
    begin
      TextWidth := Layout.TextWidth;
      CenteredX := (R.Width - TextWidth) / 2;
      // Center on the whole bar when it fits, otherwise stay next to the icon.
      if (CenteredX >= TextRect.Left) and (CenteredX + TextWidth <= TextRect.Right) then
        Layout.TopLeft := TPointF.Create(CenteredX + FTitleOffsetX, TextRect.Top);
    end;

    Layout.RenderLayout(Canvas);
  finally
    Layout.Free;
  end;
end;

procedure TCWSFMXTitleBar.RepaintButtons;
var
  I: Integer;
begin
  for I := 0 to ChildrenCount - 1 do
    if Children[I] is TCWSFMXTitleBarButton then
      TCWSFMXTitleBarButton(Children[I]).Repaint;
end;

function TCWSFMXTitleBar.DoSetSize(const ASize: TControlSize; const NewPlatformDefault: Boolean;
  ANewWidth, ANewHeight: Single; var ALastWidth, ALastHeight: Single): Boolean;

  function Valid(const AValue, ACurrent: Single): Single;
  begin
    if IsNan(AValue) or IsInfinite(AValue) then
    begin
      if IsNan(ACurrent) or IsInfinite(ACurrent) then
        Result := 0
      else
        Result := ACurrent;
    end
    else
      Result := AValue;
  end;

begin
  Result := inherited DoSetSize(ASize, NewPlatformDefault, Valid(ANewWidth, ASize.Width),
    Valid(ANewHeight, ASize.Height), ALastWidth, ALastHeight);
end;

procedure TCWSFMXTitleBar.Resize;
begin
  inherited;
  LayoutContent;
end;

procedure TCWSFMXTitleBar.SetBarHeight(const Value: Single);
begin
  // NaN or infinity (e.g. the value of an emptied NumberBox) keeps the height.
  if IsNan(Value) or IsInfinite(Value) then
    Exit;
  if not SameValue(Size.Height, Value) then
  begin
    Size.Height := Max(0, Value);
    // A height that is not the one of the current mode is a custom height.
    if not SameValue(Size.Height, ModeHeight) then
      FHeightMode := thmCustom;
    LayoutContent;
  end;
end;

procedure TCWSFMXTitleBar.SetButtonColors(const Value: TCWSFMXButtonColors);
begin
  FButtonColors.Assign(Value);
end;

procedure TCWSFMXTitleBar.SetSystemMenu(const Value: TCWSFMXSystemMenu);
begin
  FSystemMenu.Assign(Value);
end;

procedure TCWSFMXTitleBar.SetButtons(const Value: TCWSFMXTitleBarButtons);
begin
  FButtons.Assign(Value);
end;

procedure TCWSFMXTitleBar.SetButtonWidth(const Value: Single);
begin
  if not SameValue(FButtonWidth, Value) then
  begin
    FButtonWidth := Max(0, Value);
    LayoutContent;
  end;
end;

procedure TCWSFMXTitleBar.SetCloseButtonColors(const Value: TCWSFMXButtonColors);
begin
  FCloseButtonColors.Assign(Value);
end;

procedure TCWSFMXTitleBar.SetColors(const Value: TCWSFMXTitleBarColors);
begin
  FColors.Assign(Value);
end;

procedure TCWSFMXTitleBar.SetIcon(const Value: TBitmap);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXTitleBar.SetIconFontFamily(const Value: string);
begin
  if FIconFontFamily <> Value then
  begin
    FIconFontFamily := Value;
    RepaintButtons;
  end;
end;

procedure TCWSFMXTitleBar.SetMaxButtonNonClientState(const AHover, APressed: Boolean);
begin
  FMaxButton.SetNonClientState(AHover, APressed);
end;

procedure TCWSFMXTitleBar.SetCaptionButtonsAllowed(const AMinimize, AMaximize,
  AClose: Boolean);
begin
  if (FAllowMinimize <> AMinimize) or (FAllowMaximize <> AMaximize) or
    (FAllowClose <> AClose) then
  begin
    // Only a changed permission overrides the Show flag, so e.g. a hidden close
    // button survives toggling biMinimize.
    if FAllowMinimize <> AMinimize then
      FShowMinimizeButton := AMinimize;
    if FAllowMaximize <> AMaximize then
      FShowMaximizeButton := AMaximize;
    if FAllowClose <> AClose then
      FShowCloseButton := AClose;
    FAllowMinimize := AMinimize;
    FAllowMaximize := AMaximize;
    FAllowClose := AClose;
    LayoutContent;
  end;
end;

procedure TCWSFMXTitleBar.NotifyCaptionButtonShow(const AKind: TCWSFMXTitleBarButtonKind;
  const AShow: Boolean);
var
  ButtonsHost: ICWSFMXTitleBarCaptionButtonsHost;
begin
  if Supports(FHost, ICWSFMXTitleBarCaptionButtonsHost, ButtonsHost) then
    ButtonsHost.CaptionButtonShowChanged(AKind, AShow);
end;

procedure TCWSFMXTitleBar.SetShowCloseButton(const Value: Boolean);
begin
  if FShowCloseButton <> Value then
  begin
    FShowCloseButton := Value and FAllowClose;
    LayoutContent;
  end;
end;

procedure TCWSFMXTitleBar.SetShowIcon(const Value: Boolean);
begin
  if FShowIcon <> Value then
  begin
    FShowIcon := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetShowMaximizeButton(const Value: Boolean);
begin
  if FShowMaximizeButton <> Value then
  begin
    FShowMaximizeButton := Value;
    // The form adds / removes biMaximize; it may refuse (tool window).
    NotifyCaptionButtonShow(tbkMaximize, Value);
    FShowMaximizeButton := Value and FAllowMaximize;
    LayoutContent;
  end;
end;

procedure TCWSFMXTitleBar.SetShowMinimizeButton(const Value: Boolean);
begin
  if FShowMinimizeButton <> Value then
  begin
    FShowMinimizeButton := Value;
    // The form adds / removes biMinimize; it may refuse (tool window).
    NotifyCaptionButtonShow(tbkMinimize, Value);
    FShowMinimizeButton := Value and FAllowMinimize;
    LayoutContent;
  end;
end;

procedure TCWSFMXTitleBar.SetShowTitle(const Value: Boolean);
begin
  if FShowTitle <> Value then
  begin
    FShowTitle := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetTitle(const Value: string);
begin
  if FTitle <> Value then
  begin
    FTitle := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetTitleAlignment(const Value: TCWSFMXTitleAlignment);
begin
  if FTitleAlignment <> Value then
  begin
    FTitleAlignment := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetTitleFontFamily(const Value: string);
begin
  if FTitleFontFamily <> Value then
  begin
    FTitleFontFamily := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetTitleFontSize(const Value: Single);
begin
  if not SameValue(FTitleFontSize, Value) then
  begin
    FTitleFontSize := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTitleBar.SetVisible(const Value: Boolean);
begin
  FUserVisible := Value;
  inherited SetVisible(Value and not FHostHidden);
end;

procedure TCWSFMXTitleBar.SetHostHidden(const AHidden: Boolean);
begin
  if FHostHidden <> AHidden then
  begin
    FHostHidden := AHidden;
    inherited SetVisible(FUserVisible and not FHostHidden);
  end;
end;

procedure TCWSFMXTitleBar.SetWindowActive(const AActive: Boolean);
begin
  if FWindowActive <> AActive then
  begin
    FWindowActive := AActive;
    Repaint;
    RepaintButtons;
  end;
end;

procedure TCWSFMXTitleBar.SetWindowMaximized(const AMaximized: Boolean);
begin
  FWindowMaximized := AMaximized;
  if AMaximized then
    FMaxButton.Glyph := WinUIGlyphRestore
  else
    FMaxButton.Glyph := WinUIGlyphMaximize;
end;

end.
