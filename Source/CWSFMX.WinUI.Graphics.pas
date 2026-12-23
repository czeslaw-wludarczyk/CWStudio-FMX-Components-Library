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

unit CWSFMX.WinUI.Graphics;

{ Shared drawing helpers of the WinUI controls: per-corner CornerRadius,
  per-side Thickness (XAML CornerRadius / Thickness) and rounded rectangle
  paths with independent (also elliptical) corner radii.

  Rounded shapes are drawn as filled paths, anti-aliased by the FMX canvas, so
  the corners are smooth and everything outside the shape stays transparent
  (the parent, the form or the Mica backdrop shows through). }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Math.Vectors, System.Messaging,
  FMX.Types, FMX.Graphics, CWSFMX.WinUI.Theme;

type
  /// <summary>Tab list of a control built from internal parts. FMX puts only
  /// stored controls that are not content parts into a tab list, so the inner
  /// edit of a text box, the text boxes of a color picker or the rows of a
  /// settings expander (all Stored = False) are never reached with Tab. This
  /// list also takes the parts the control owns itself. Return it from
  /// GetTabListClass.</summary>
  TCWSFMXPartsTabList = class(TTabList)
  protected
    function IsAddable(const TabStop: IControl): Boolean; override;
  end;

  /// <summary>WinUI UIElement.XYFocusKeyboardNavigation: whether the arrow
  /// keys move the focus between the controls inside a container. Auto takes
  /// the setting of the containers further out; when all are Auto the arrows
  /// do not move the focus (the WinUI default).</summary>
  TCWSFMXXYFocusNavigation = (xyfAuto, xyfEnabled, xyfDisabled);

  /// <summary>A container with the XYFocusKeyboardNavigation setting
  /// (TCWSFMXScrollBox, TCWSFMXPanel, TCWSFMXFormWinUI).</summary>
  ICWSFMXXYFocusArea = interface
    ['{4C3B8E21-7A9D-4F0E-B6A5-2D8C1E9F3B70}']
    function GetXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
  end;

/// <summary>The container whose directional area holds AFocused: the outermost
/// container set to xyfEnabled with no xyfDisabled container between it and
/// AFocused; nil = the arrows do not move the focus.</summary>
function XYFocusAreaRoot(const AFocused: TFmxObject): TFmxObject;
/// <summary>The control the focus goes to from AFocused with the arrow key
/// AKey (vkLeft/vkUp/vkRight/vkDown), chosen from ACandidates with the WinUI
/// XY focus scoring (projection shadow, primary and secondary axis distance,
/// a 45 degree cone for Left/Right); nil = none in that direction.</summary>
function XYFocusFindTarget(const AFocused: TFmxObject; const ACandidates: TArray<TFmxObject>;
  const AKey: Word): TFmxObject;
/// <summary>Moves the focus from AFocused to the best control inside ARoot in
/// the direction of AKey. Controls in an xyfDisabled container are skipped.
/// True = the focus moved.</summary>
function XYFocusMove(const ARoot, AFocused: TFmxObject; const AKey: Word): Boolean;
/// <summary>Arrow key that the focused control left unhandled (call it from
/// AfterDialogKey or the form KeyDown). Moves the focus when AArea is the
/// directional area root of the focused control (AArea = the form: any root) and
/// sets Key to 0. Text input controls keep their arrows.</summary>
function XYFocusKeyDown(const AArea: TFmxObject; var Key: Word; const Shift: TShiftState): Boolean;

type

  /// <summary>Radius of each corner (XAML CornerRadius).</summary>
  // nodefault on a float property: without it the form file leaves out a 0,
  // whatever "stored" says, and the default of the owner would come back.
  TCWSFMXCornerRadius = class(TPersistent)
  private
    FTopLeft: Single;
    FTopRight: Single;
    FBottomRight: Single;
    FBottomLeft: Single;
    FDefault: Single;
    FOnChange: TNotifyEvent;
    procedure SetValue(const AIndex: Integer; const Value: Single);
    function GetValue(const AIndex: Integer): Single;
    function IsStored(const AIndex: Integer): Boolean;
    procedure Changed;
  public
    procedure Assign(Source: TPersistent); override;
    /// <summary>Same radius for all four corners.</summary>
    procedure SetAll(const AValue: Single);
    /// <summary>Default radius of the owner: sets all four corners to it, and a
    /// corner is streamed only when it differs from it (0 unless set).</summary>
    procedure SetDefault(const AValue: Single);
    function IsEmpty: Boolean;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property TopLeft: Single index 0 read GetValue write SetValue stored IsStored nodefault;
    property TopRight: Single index 1 read GetValue write SetValue stored IsStored nodefault;
    property BottomRight: Single index 2 read GetValue write SetValue stored IsStored nodefault;
    property BottomLeft: Single index 3 read GetValue write SetValue stored IsStored nodefault;
  end;

  /// <summary>Width of each side (XAML Thickness, e.g. BorderThickness).</summary>
  TCWSFMXThickness = class(TPersistent)
  private
    FLeft: Single;
    FTop: Single;
    FRight: Single;
    FBottom: Single;
    FDefault: Single;
    FOnChange: TNotifyEvent;
    procedure SetValue(const AIndex: Integer; const Value: Single);
    function GetValue(const AIndex: Integer): Single;
    function IsStored(const AIndex: Integer): Boolean;
    procedure Changed;
  public
    procedure Assign(Source: TPersistent); override;
    procedure SetAll(const AValue: Single);
    /// <summary>Default width of the owner: sets all four sides to it, and a
    /// side is streamed only when it differs from it (0 unless set).</summary>
    procedure SetDefault(const AValue: Single);
    function IsEmpty: Boolean;
    function AsRect: TRectF;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property Left: Single index 0 read GetValue write SetValue stored IsStored nodefault;
    property Top: Single index 1 read GetValue write SetValue stored IsStored nodefault;
    property Right: Single index 2 read GetValue write SetValue stored IsStored nodefault;
    property Bottom: Single index 3 read GetValue write SetValue stored IsStored nodefault;
  end;

  /// <summary>Theme background of a WinUI surface: none (transparent), a card
  /// (CardBackgroundFillColorDefault) or a layer (LayerFillColorDefault - the
  /// content frame of WinUI Gallery).</summary>
  TCWSFMXSurface = (wsfNone, wsfCard, wsfLayer);

  /// <summary>Placement of an element across the width its parent offers
  /// (WinUI FrameworkElement.HorizontalAlignment). Stretch fills the width up
  /// to the maximum width and, as in WinUI, centers the element when the
  /// maximum leaves room on both sides.</summary>
  TCWSFMXHorizontalAlignment = (whaStretch, whaLeft, whaCenter, whaRight);

  /// <summary>Corner radii of a shape as (rx, ry) per corner.</summary>
  TCWSFMXCornerRadii = record
    TopLeft: TPointF;
    TopRight: TPointF;
    BottomRight: TPointF;
    BottomLeft: TPointF;
    class function Create(const ARadius: TCWSFMXCornerRadius): TCWSFMXCornerRadii; overload; static;
    class function Create(const ATopLeft, ATopRight, ABottomRight, ABottomLeft: Single): TCWSFMXCornerRadii; overload; static;
    class function Uniform(const ARadius: Single): TCWSFMXCornerRadii; static;
    /// <summary>Radii of the inner edge of a border: each radius minus the
    /// adjacent border widths (never negative).</summary>
    function Deflate(const ABorder: TRectF): TCWSFMXCornerRadii;
    /// <summary>Scales the radii down so that they fit into ASize (CSS rule).</summary>
    function Fit(const ASize: TSizeF): TCWSFMXCornerRadii;
    function IsZero: Boolean;
  end;

/// <summary>Adds a closed rounded rectangle with independent corner radii to
/// APath. AClockwise = False adds the reversed contour - a hole when added
/// after a clockwise contour (any fill rule).</summary>
procedure AddRoundRect(const APath: TPathData; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii; const AClockwise: Boolean = True);

/// <summary>Like AddRoundRect, with smooth corners (continuous curvature, the
/// "corner smoothing" of Figma / iOS squircles). ASmoothing 0..1: 0 = circular
/// arcs (the WinUI corner, same shape as AddRoundRect), 0.6 = iOS. A smoothed
/// corner takes (1 + ASmoothing) * radius of each edge; the smoothing is
/// reduced where the side is too short for that.</summary>
procedure AddSmoothRoundRect(const APath: TPathData; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii; const ASmoothing: Single; const AClockwise: Boolean = True);

/// <summary>Fills a rounded rectangle and its border ring. Either color may be
/// Null. ABorder = border width of each side (Left, Top, Right, Bottom).</summary>
procedure DrawRoundRectBorder(const ACanvas: TCanvas; const ARect: TRectF;
  const ARadius: TCWSFMXCornerRadius; const ABorder: TRectF;
  const AFill, AStroke: TAlphaColor; const AOpacity: Single); overload;
procedure DrawRoundRectBorder(const ACanvas: TCanvas; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii; const ABorder: TRectF;
  const AFill, AStroke: TAlphaColor; const AOpacity: Single;
  const ASmoothing: Single = 0); overload;

/// <summary>Fills a rounded rectangle (same radius on all corners).</summary>
procedure FillRoundRect(const ACanvas: TCanvas; const ARect: TRectF; const ARadius: Single;
  const AColor: TAlphaColor; const AOpacity: Single = 1);

/// <summary>Color of selected text on a selection background, the Windows rule
/// (HighlightText on Highlight): white, as TextOnAccentFillColorSelectedText of
/// WinUI, unless the background is so light that black reads better (a light
/// custom accent, relative luminance above 0.4).</summary>
function SelectedTextColor(const ABackground: TAlphaColor): TAlphaColor;

type
  /// <summary>One layer of a CSS-like box shadow: vertical offset, blur
  /// radius (Gaussian, sigma = blur / 2) and black opacity.</summary>
  TCWSFMXShadowLayer = record
    OffsetY: Single;
    Blur: Single;
    Opacity: Single;
    class function Create(const AOffsetY, ABlur, AOpacity: Single): TCWSFMXShadowLayer; static;
  end;

  /// <summary>Gaussian drop shadow of a rounded rectangle, the way Fluent /
  /// WinUI elevation shadows look. Every shadow of the library is made this
  /// way (BoxShadowAlpha); the bitmap is cached and rebuilt only when the
  /// size, radius, scale or layers change. A tall shadow keeps only its top
  /// and bottom part and one middle row, stretched over the straight middle
  /// (the same pixels), so its cost does not grow with the height.</summary>
  TCWSFMXBoxShadow = class
  private
    FBitmap: TBitmap;
    FWidth, FHeight, FRadius, FScale: Single;
    FLayers: TArray<TCWSFMXShadowLayer>;
    FMargins: TRectF;
    FCapTop, FCapBottom: Integer;  // rows of the top / bottom part, 0 = whole
    FFullHeight: Integer;          // rows of the whole shadow
    FGeneration: Integer;          // CWSFMXBitmapGeneration of FBitmap
    procedure Build(const AWidth, AHeight, ARadius, AScale: Single);
  public
    destructor Destroy; override;
    /// <summary>Space the shadow needs around the rectangle (3 sigma).</summary>
    class function Extent(const ALayers: array of TCWSFMXShadowLayer): TRectF; static;
    /// <summary>Draws the shadow of ARect (corner radius ARadius) under it.</summary>
    procedure Draw(const ACanvas: TCanvas; const ARect: TRectF; const ARadius: Single;
      const ALayers: array of TCWSFMXShadowLayer; const AOpacity: Single);
  end;

  /// <summary>Sent (TMessageManager) on the main thread after the graphics
  /// device was lost and the library has restored what it can: its own caches,
  /// the title bar icon, the FMX style and the style books. FMX keeps the
  /// pixels of a TBitmap only on the device, so pictures of the application
  /// (TImage, TImageList, ProfilePicture...) are empty now and
  /// have to be loaded again. See also TCWSFMXFormWinUI.OnDeviceRestored.</summary>
  TCWSFMXDeviceRestoredMessage = class(TMessage);

var
  /// <summary>Changes whenever the pixels of all bitmaps were lost: a cached
  /// bitmap made under another number has to be made again.</summary>
  CWSFMXBitmapGeneration: Integer = 0;

/// <summary>Opacity (0..1) of a box shadow for every pixel of an
/// AWidth x AHeight image (row by row). ARect, ARadius and the layers are in
/// logical units, AScale = pixels per unit. Exact Gaussian blur of the
/// rounded rectangle: erf of the edges, the corner bands integrated in
/// slices (no effects, no Skia).</summary>
function BoxShadowAlpha(const AWidth, AHeight: Integer; const ARect: TRectF; const ARadius: Single;
  const ALayers: array of TCWSFMXShadowLayer; const AScale: Single = 1): TArray<Single>;

/// <summary>WinUI shadows measured on WinUI Gallery, light or dark theme:
/// flyouts and menus, the overlay pane of the NavigationView, dialogs.</summary>
function WinUIFlyoutShadow(const ADark: Boolean): TArray<TCWSFMXShadowLayer>;
function WinUIPaneShadow(const ADark: Boolean): TArray<TCWSFMXShadowLayer>;
function WinUIDialogShadow(const ADark: Boolean): TArray<TCWSFMXShadowLayer>;

/// <summary>Icon font of WinUI: Segoe Fluent Icons on Windows 11, Segoe MDL2
/// Assets on Windows 10.</summary>
function WinUISymbolFontFamily: string;

/// <summary>Text font of WinUI controls (Segoe UI Variable when installed).</summary>
function WinUITextFontFamily: string;

/// <summary>Segoe UI Variable optical size for a font size, as in the WinUI type
/// ramp: Small below 14 px (Caption), Text for 14 to 19 px (Body), Display from
/// 20 px (Subtitle and larger). Falls back to WinUITextFontFamily.</summary>
function WinUIFontFamilyForSize(const ASize: Single): string;

/// <summary>Draws single-line text (ellipsis when it does not fit).</summary>
procedure DrawWinUIText(const ACanvas: TCanvas; const ARect: TRectF; const AText: string;
  const AFamily: string; const ASize: Single; const AWeight: TFontWeight;
  const AColor: TAlphaColor; const AOpacity: Single;
  const AHAlign: TTextAlign = TTextAlign.Leading; const AVAlign: TTextAlign = TTextAlign.Center);

/// <summary>Width of single-line text.</summary>
function MeasureWinUIText(const AText: string; const AFamily: string; const ASize: Single;
  const AWeight: TFontWeight): Single;

/// <summary>CSS / XAML KeySpline cubic-bezier(x1, y1, x2, y2) easing of
/// AProgress (0..1).</summary>
function CubicBezier(const X1, Y1, X2, Y2, AProgress: Single): Single;

/// <summary>Inset (per side) that keeps a rectangular content area inside
/// the rounded inner edge of the border: border width plus the part of the
/// corner arc a square corner would cut (r * (1 - 1/sqrt 2)), rounded up.</summary>
function RoundRectContentInset(const ARadius: TCWSFMXCornerRadius; const ABorder: TRectF): TRectF;

/// <summary>WinUI arrange along one axis: the start of an element ALength
/// long (already limited by its minimum / maximum) inside a slot that starts
/// at ASlotStart and is ASlotLength long. whaStretch and whaCenter center a
/// shorter element, whaLeft / whaRight put it at the start / end of the slot.
/// An element as long as the slot or longer starts at the slot start. The
/// offset is rounded to whole units, so the borders of the element stay sharp.</summary>
function AlignInSlot(const AAlignment: TCWSFMXHorizontalAlignment; const ASlotStart, ASlotLength,
  ALength: Single): Single;

/// <summary>The primary (left) mouse button is down now (the real state, with
/// swapped buttons respected). A drag uses it to tell the MouseMove FMX makes
/// when the pointer leaves the window (Shift [] at -9999, -9999, button still
/// held) from a release the control never saw. False off Windows.</summary>
function MouseLeftButtonDown: Boolean;

{ Keyboard focus visual (WinUI FocusState and the last input device). WinUI
  draws the focus visual only for keyboard focus: focus taken with the
  pointer never shows it, and focus set from code (Focus(Programmatic), also
  the focus a ContentDialog gives back when it closes) shows it only when
  the last input of the user was a key. A dialog closed with a click leaves
  no focus rectangle; closed with Esc or Enter it shows one on the element
  that gets the focus back. The input of the windows of the application is
  watched (a message hook of the main thread on Windows): a key (not a
  modifier alone) makes the last input the keyboard, a press of a mouse
  button, pen or touch the pointer. }

/// <summary>The last input of the user in the application was a key, not a
/// pointer press. A control shows its focus visual when it gets the focus and
/// this is True (and the focus was not taken with the pointer). Before any
/// input False. Off Windows always True (the previous behavior).</summary>
function LastInputWasKeyboard: Boolean;

type
  /// <summary>The focus visual of a control across a deactivation of its
  /// form. FMX calls DoExit when the form loses the activation and DoEnter
  /// when it gets it back. DoDeactivate saves the visual, DoActivate restores
  /// it: as it was when the user did nothing in the application meanwhile
  /// (switched to another application and back), and by the last input when
  /// he did (a dialog or another form of the application, closed with a
  /// click or with a key).</summary>
  TCWSFMXActivationFocus = record
  private
    FVisible: Boolean;
    FInput: Cardinal;
  public
    procedure Save(const AVisible: Boolean);
    function Restore: Boolean;
  end;

/// <summary>Fill and stroke colors of a surface in a palette. Non-Null
/// AFillColor / AStrokeColor override the theme colors.</summary>
procedure SurfaceColors(const ASurface: TCWSFMXSurface; const APalette: TCWSFMXPalette;
  const AFillColor, AStrokeColor: TAlphaColor; out AFill, AStroke: TAlphaColor);

{ Pixel-exact WinUI corners. WinUI (composition) anti-aliases the 4 px corners
  of a 1 px bordered control with this coverage at 100 % scale. Solved per
  pixel (least squares) from the Accent and Standard buttons of WinUI Gallery
  in the light and the dark theme. Its rasterizer is not symmetric, so every
  corner has its own table: [corner (TL, TR, BL, BR), row from the horizontal
  edge, column from the vertical edge]. Outer = coverage of the shape,
  Inner = of the area inside the border, Fill = of a shape without a border
  (composition rasterizes the lone fill a little thinner). Secondary = weight
  of ControlStrokeSecondary in the border of the two corners on the elevation
  edge ([left / right, row, column]); in the corners the gradient does not
  follow the rows of the straight edges. }
const
  WinUICornerSize = 5;
  WinUICornerOuter: array[0..3, 0..WinUICornerSize - 1, 0..WinUICornerSize - 1] of Single = (
    ((0, 0, 0.197, 0.637, 0.97), (0, 0.711, 1, 1, 1), (0.231, 1, 1, 1, 1), (0.609, 1, 1, 1, 1),
     (0.97, 1, 1, 1, 1)),
    ((0, 0, 0.231, 0.647, 0.97), (0, 0.699, 1, 1, 1), (0.197, 1, 1, 1, 1), (0.592, 1, 1, 1, 1),
     (0.97, 1, 1, 1, 1)),
    ((0, 0, 0.262, 0.691, 0.977), (0, 0.722, 0.981, 0.995, 1), (0.198, 0.982, 1, 1, 1),
     (0.593, 1, 1, 1, 1), (0.97, 1, 1, 1, 1)),
    ((0, 0, 0.225, 0.683, 0.977), (0, 0.709, 0.984, 0.995, 1), (0.233, 0.984, 1, 1, 1),
     (0.605, 1, 1, 1, 1), (0.97, 1, 1, 1, 1)));
  WinUICornerInner: array[0..3, 0..WinUICornerSize - 1, 0..WinUICornerSize - 1] of Single = (
    ((0, 0, 0, 0, 0), (0, 0.019, 0.251, 0.773, 0.986), (0, 0.272, 1, 1, 1), (0, 0.766, 1, 1, 1),
     (0, 0.994, 1, 1, 1)),
    ((0, 0, 0, 0, 0), (0, 0.01, 0.251, 0.815, 0.986), (0, 0.314, 1, 1, 1), (0, 0.813, 1, 1, 1),
     (0, 1, 1, 1, 1)),
    ((0, 0, 0, 0, 0), (0, 0, 0.142, 0.757, 0.969), (0, 0.186, 1, 1, 1), (0, 0.812, 1, 1, 1),
     (0, 1, 1, 1, 1)),
    ((0, 0, 0, 0, 0), (0, 0, 0.177, 0.795, 0.969), (0, 0.196, 1, 1, 1), (0, 0.814, 1, 1, 1),
     (0, 1, 1, 1, 1)));
  WinUICornerFill: array[0..3, 0..WinUICornerSize - 1, 0..WinUICornerSize - 1] of Single = (
    ((0, 0, 0.185, 0.619, 0.97), (0, 0.697, 1, 1, 1), (0.222, 1, 1, 1, 1), (0.592, 1, 1, 1, 1),
     (0.97, 1, 1, 1, 1)),
    ((0, 0, 0.222, 0.634, 0.97), (0, 0.681, 1, 1, 1), (0.185, 1, 1, 1, 1), (0.573, 1, 1, 1, 1),
     (0.97, 1, 1, 1, 1)),
    ((0, 0, 0.222, 0.634, 0.97), (0, 0.697, 1, 1, 1), (0.185, 1, 1, 1, 1), (0.576, 1, 1, 1, 1),
     (0.97, 1, 1, 1, 1)),
    ((0, 0, 0.185, 0.619, 0.97), (0, 0.681, 1, 1, 1), (0.222, 1, 1, 1, 1), (0.589, 1, 1, 1, 1),
     (0.97, 1, 1, 1, 1)));
  WinUICornerSecondary: array[0..1, 0..WinUICornerSize - 1, 0..WinUICornerSize - 1] of Single = (
    ((1, 1, 1, 0.95, 1), (0.75, 0.6, 0.45, 0.45, 0.75), (0.15, 0.05, 0.25, 0.25, 0.25), (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0)),
    ((1, 1, 1, 1, 1), (0.75, 0.6, 0.45, 0.5, 0.75), (0.15, 0.05, 0.25, 0.25, 0.25), (0, 0, 0, 0, 0),
     (0, 0, 0, 0, 0)));

type
  /// <summary>Premultiplied color in 0..1, the format of the FMX bitmap pixels.</summary>
  TCWSFMXPremul = record
    A, R, G, B: Single;
  end;

  /// <summary>Coverage of one corner, [row from the horizontal edge, column
  /// from the vertical edge].</summary>
  TCWSFMXCornerTable = array[0..WinUICornerSize - 1, 0..WinUICornerSize - 1] of Single;
  /// <summary>Coverage of the four corners, in the order top left, top right,
  /// bottom left, bottom right.</summary>
  TCWSFMXCornerTables = array[0..3] of TCWSFMXCornerTable;

function Premul(const AColor: TAlphaColor): TCWSFMXPremul;
function PremulLerp(const A, B: TCWSFMXPremul; const T: Single): TCWSFMXPremul;
function PremulToColor(const P: TCWSFMXPremul): TAlphaColor;

/// <summary>True when ACanvas draws a control of ASize 1:1 on whole pixels, so
/// the pixel tables above give the exact WinUI pixels.</summary>
function IsPixelAligned(const ACanvas: TCanvas; const ASize: TSizeF): Boolean;

/// <summary>Pixel-exact rounded rectangle of AWidth x AHeight pixels with a
/// 1 px border and the WinUI 4 px corners, drawn at AOrigin (whole pixels).
/// ABitmap caches the pixels and is created when nil.</summary>
/// AOuter / AInner hold the coverage of one corner (the control passes the
/// table measured for its own shape); row = distance from the horizontal edge,
/// column = from the vertical edge.
procedure DrawPixelRoundRect(const ACanvas: TCanvas; var ABitmap: TBitmap;
  const AOrigin: TPointF; const AWidth, AHeight: Integer;
  const AFill, ARing: TAlphaColor; const AOuter, AInner: TCWSFMXCornerTables;
  const AOpacity: Single);
/// <summary>Pixel-exact chrome of a WinUI text control: the fill inside a 1 px
/// border (BackgroundSizing InnerBorderEdge) whose bottom AEdgeRows rows are
/// painted in AEdge - the TextControlElevationBorderBrush, which gives the
/// bottom edge ControlStrongStrokeDefault at rest and a 2 px accent while the
/// control has the focus. AOuter, AInner and AEdgeMix hold the coverage of a
/// corner (total, inside the border, and the part of the border that belongs
/// to the bottom edge). Only at 100 % scale on whole pixels.</summary>
procedure DrawPixelChrome(const ACanvas: TCanvas; var ABitmap: TBitmap;
  const AOrigin: TPointF; const AWidth, AHeight: Integer;
  const AFill, ARing, AEdge: TAlphaColor; const AEdgeRows: Integer;
  const AOuter, AInner, AEdgeMix: TCWSFMXCornerTables; const AOpacity: Single);

type
  /// <summary>Border of a WinUI control: none, one flat color, or
  /// ControlElevationBorderBrush with its ControlStrokeSecondary edge at the
  /// bottom (buttons in the light theme) or at the top (dark theme).</summary>
  TCWSFMXRingMode = (crmNone, crmFlat, crmBottom, crmTop);

const
  /// <summary>ControlElevationBorderBrush is a gradient over 3 px from its
  /// edge (MappingMode Absolute): ControlStrokeSecondary up to 1 px,
  /// ControlStrokeDefault from 3 px on.</summary>
  WinUIElevationHeight = 3;
  WinUIElevationBorderWidth = 1;

const
  { Chevron of the WinUI controls that drop something down (DropDownButton,
    ComboBox, SplitButton): the AnimatedChevronDownSmall icon, 12 x 12.
    Coverage measured at 100 % scale on WinUI Gallery, identical in the light
    and the dark theme once the token color is taken out. Normal / pointer
    over: 8 x 6 pixels, 2 px from the left of the icon box and 3 px from its
    top. Pressed: the Lottie animation moves it down 2 px and flattens it. }
  WinUIChevronSize = 12;
  WinUIChevronInkWidth = 8;
  WinUIChevronCoverage: array[0..5, 0..WinUIChevronInkWidth - 1] of Single = (
    (0.094, 0, 0, 0, 0, 0, 0, 0.094),
    (0.784, 0.437, 0, 0, 0, 0, 0.437, 0.784),
    (0.094, 0.843, 0.437, 0, 0, 0.437, 0.843, 0.094),
    (0, 0.094, 0.843, 0.437, 0.437, 0.843, 0.094, 0),
    (0, 0, 0.094, 0.843, 0.843, 0.094, 0, 0),
    (0, 0, 0, 0.047, 0.047, 0, 0, 0));
  WinUIChevronPressedCoverage: array[0..4, 0..WinUIChevronInkWidth - 1] of Single = (
    (0.2, 0, 0, 0, 0, 0, 0, 0.2),
    (0.719, 0.562, 0, 0, 0, 0, 0.562, 0.719),
    (0.045, 0.768, 0.562, 0, 0, 0.562, 0.768, 0.045),
    (0, 0.045, 0.768, 0.562, 0.562, 0.768, 0.045, 0),
    (0, 0, 0.045, 0.768, 0.768, 0.045, 0, 0));

/// <summary>Draws the 12 x 12 chevron of the drop down controls into ABox, in
/// the measured pixels at 100 % scale and as a stroke at other scales.</summary>
procedure DrawWinUIChevronDown(const ACanvas: TCanvas; const ABox: TRectF;
  const AColor: TAlphaColor; const APressed: Boolean; const AOpacity: Single);

const
  { Arrow of a scroll bar button (CaretUpSolid8 / CaretDownSolid8): a solid
    triangle, 8 x 6 pixels. Coverage measured at 100 % scale on the scroll bar
    of the WinUI Gallery navigation pane, the up arrow read top down; the down
    arrow is the same table upside down. }
  WinUICaretInkWidth = 8;
  WinUICaretInkHeight = 6;
  WinUICaretCoverage: array[0..WinUICaretInkHeight - 1, 0..WinUICaretInkWidth - 1] of Single = (
    (0, 0, 0.35, 0.92, 0.92, 0.36, 0, 0),
    (0, 0, 0.89, 0.99, 0.99, 0.89, 0, 0),
    (0, 0.70, 1, 1, 1, 1, 0.70, 0),
    (0.34, 1, 1, 1, 1, 1, 1, 0.35),
    (0.89, 1, 1, 1, 1, 1, 1, 0.89),
    (0.88, 1, 1, 1, 1, 1, 1, 0.89));

/// <summary>Draws the solid caret of a scroll bar button centered in ABox, in
/// the measured pixels at 100 % scale and as a triangle at other scales.
/// AUp draws the up arrow, otherwise the down arrow. AScale is the DPI scale
/// of the surface: a popup window scales its pixels itself, so its canvas
/// carries no scaling matrix to read the scale from.</summary>
procedure DrawWinUICaret(const ACanvas: TCanvas; const ABox: TRectF;
  const AColor: TAlphaColor; const AUp: Boolean; const AOpacity: Single;
  const AScale: Single = 1);

/// <summary>Pixel-exact chrome of a WinUI control whose border is
/// ControlElevationBorderBrush (a button, the closed box of a ComboBox): the
/// fill inside a 1 px border, the corners from the WinUICorner tables and the
/// gradient of the elevation edge. AFillUnderRing lays the (translucent)
/// border over the fill, the way the accent styles paint it. Only at 100 %
/// scale on whole pixels.</summary>
procedure DrawPixelElevationChrome(const ACanvas: TCanvas; var ABitmap: TBitmap;
  const AOrigin: TPointF; const AWidth, AHeight: Integer;
  const AFill, ARingDefault, ARingSecondary: TAlphaColor;
  const ARingMode: TCWSFMXRingMode; const AFillUnderRing: Boolean; const AOpacity: Single);

/// <summary>Like DrawPixelElevationChrome, for a background and a border that
/// are two layers (SplitButton: background Grids clipped by the rounded root,
/// border Grids over them): the fill has the anti-aliased outer shape, the
/// border is laid over it.</summary>
procedure DrawPixelLayeredChrome(const ACanvas: TCanvas; var ABitmap: TBitmap;
  const AOrigin: TPointF; const AWidth, AHeight: Integer;
  const AFill, ARingDefault, ARingSecondary: TAlphaColor;
  const ARingMode: TCWSFMXRingMode; const AOpacity: Single);

/// <summary>Renders AControl (a TControl) and its children into a new bitmap
/// the way the window shows them: one bitmap pixel per device pixel
/// (BitmapScale = scale of the scene), transparent where nothing is painted,
/// so a Mica backdrop shows through where the bitmap is drawn. The control
/// keeps its parent while it is painted (palettes and inherited values
/// resolve as on screen); the opacity of its ancestors is included. Called
/// outside a paint. nil = not possible (no scene, empty, larger than the
/// largest bitmap, or an ancestor that scales or rotates).</summary>
function CWSFMXSnapshotControl(const AControl: TFmxObject): TBitmap; overload;
/// <summary>The same for a part of the control: ARegion in device pixels from
/// its top-left corner (transparent where it reaches beyond the control).</summary>
function CWSFMXSnapshotControl(const AControl: TFmxObject; const ARegion: TRect): TBitmap; overload;

/// <summary>Draws a bitmap of CWSFMXSnapshotControl with its top-left corner
/// at ATopLeft (coordinates of the current canvas matrix). The corner is
/// moved to the nearest device pixel, so the pixels are copied 1:1.</summary>
procedure CWSFMXDrawSnapshot(const ACanvas: TCanvas; const ASnapshot: TBitmap;
  const ATopLeft: TPointF; const AOpacity: Single);

implementation

uses
  System.SysUtils, System.Math, FMX.Utils, FMX.TextLayout, FMX.Platform, FMX.Controls, FMX.Forms,
  FMX.Text, CWSFMX.WinUI.RoundedClip;

{ TCWSFMXPartsTabList }

function TCWSFMXPartsTabList.IsAddable(const TabStop: IControl): Boolean;
var
  Host: IControl;
  Part: TFmxObject;
begin
  Result := inherited IsAddable(TabStop);
  if Result or not Supports(Controller, IControl, Host) then
    Exit;
  // An internal part: not stored and owned by the control of this list.
  Part := TabStop.GetObject;
  Result := not Part.Stored and (Part.Owner <> nil) and (Part.Owner = Host.GetObject);
end;

{ XY focus navigation (WinUI XYFocus, XYFocusAlgorithms.cpp / AlgorithmHelper.cpp) }

type
  TXYRange = record
    First, Second: Double;
  end;

var
  // WinUI keeps the "manifolds" (the band the focus travels in) between
  // consecutive arrow moves, so Down, Down, Up comes back to the same control.
  XYLastTarget: TFmxObject;
  XYHManifold, XYVManifold: TXYRange;

function XYRange(const AFirst, ASecond: Double): TXYRange;
begin
  Result.First := AFirst;
  Result.Second := ASecond;
end;

function XYModeOf(const AObject: TFmxObject): TCWSFMXXYFocusNavigation;
var
  Area: ICWSFMXXYFocusArea;
begin
  if Supports(AObject, ICWSFMXXYFocusArea, Area) then
    Result := Area.GetXYFocusKeyboardNavigation
  else
    Result := xyfAuto;
end;

function XYFocusAreaRoot(const AFocused: TFmxObject): TFmxObject;
var
  P: TFmxObject;
begin
  Result := nil;
  P := AFocused;
  while P <> nil do
  begin
    case XYModeOf(P) of
      // A disabled container blocks its children; an enabled area inside it
      // still works on its own.
      xyfDisabled: Exit;
      xyfEnabled: Result := P;
    end;
    P := P.Parent;
  end;
end;

// True when AChild is AParent or lies inside it.
function XYContains(const AParent, AChild: TFmxObject): Boolean;
var
  P: TFmxObject;
begin
  P := AChild;
  while P <> nil do
  begin
    if P = AParent then
      Exit(True);
    P := P.Parent;
  end;
  Result := False;
end;

function XYIsArrow(const AKey: Word): Boolean; inline;
begin
  Result := (AKey = vkLeft) or (AKey = vkRight) or (AKey = vkUp) or (AKey = vkDown);
end;

function XYPercentInShadow(const AReference, APotential: TXYRange): Double;
var
  Shadow, Potential, Reference, Compare: Double;
begin
  if (AReference.First > APotential.Second) or (AReference.Second <= APotential.First) then
    Exit(0);
  Shadow := Abs(Min(AReference.Second, APotential.Second) - Max(AReference.First, APotential.First));
  Potential := Abs(APotential.Second - APotential.First);
  Reference := Abs(AReference.Second - AReference.First);
  Compare := Min(Reference, Potential);
  if Compare <> 0 then
    Result := Min(Shadow / Compare, 1)
  else
    Result := 1;
end;

function XYPrimaryDistance(const AKey: Word; const B, C: TRectF): Double;
var
  Overlap: Boolean;
begin
  Result := -1;
  if B.EqualsTo(C) then
    Exit;
  Overlap := B.IntersectsWith(C);
  if (AKey = vkLeft) and ((C.Right <= B.Left) or (Overlap and (C.Left <= B.Left))) then
    Result := Abs(B.Left - C.Right)
  else if (AKey = vkRight) and ((C.Left >= B.Right) or (Overlap and (C.Right >= B.Right))) then
    Result := Abs(C.Left - B.Right)
  else if (AKey = vkUp) and ((C.Bottom <= B.Top) or (Overlap and (C.Top <= B.Top))) then
    Result := Abs(B.Top - C.Bottom)
  else if (AKey = vkDown) and ((C.Top >= B.Bottom) or (Overlap and (C.Bottom >= B.Bottom))) then
    Result := Abs(C.Top - B.Bottom);
end;

function XYSecondaryDistance(const AKey: Word; const B, C: TRectF): Double;
begin
  if (AKey = vkLeft) or (AKey = vkRight) then
  begin
    if C.Top < B.Top then
      Result := Abs(B.Top - C.Bottom)
    else
      Result := Abs(C.Top - B.Bottom);
  end
  else if C.Left < B.Left then
    Result := Abs(B.Left - C.Right)
  else
    Result := Abs(C.Left - B.Right);
end;

// WinUI looks left / right inside a 45 degree cone from the edge of the
// focused control (not up / down). An axis-aligned candidate meets the cone
// when its vertical extent overlaps the cone at the candidate's far edge.
function XYInCone(const AKey: Word; const B, C: TRectF): Boolean;
var
  Spread: Double;
begin
  if AKey = vkLeft then
    Spread := (B.Left - 1) - C.Left
  else if AKey = vkRight then
    Spread := C.Right - (B.Right + 1)
  else
    Exit(True);
  if Spread < 0 then
    Exit(False);
  Result := (C.Bottom >= B.Top - Spread) and (C.Top <= B.Bottom + Spread);
end;

function XYFocusFindTarget(const AFocused: TFmxObject; const ACandidates: TArray<TFmxObject>;
  const AKey: Word): TFmxObject;
const
  InShadowThreshold = 0.25;
  InShadowThresholdForSecondaryAxis = 0.02;
  PrimaryAxisDistanceWeight = 15;
  SecondaryAxisDistanceWeight = 1;
  PercentInManifoldShadowWeight = 10000;
  PercentInShadowWeight = 50;
var
  B, C, Extent: TRectF;
  Candidate: TFmxObject;
  MaxDistance, Primary, Secondary, InShadow, InManifold, Score, Best: Double;
  Reference, Potential, Manifold: TXYRange;
begin
  Result := nil;
  if not (AFocused is TControl) or not XYIsArrow(AKey) then
    Exit;
  B := TControl(AFocused).AbsoluteRect;
  // The manifolds belong to the control the last arrow move went to.
  if XYLastTarget <> AFocused then
  begin
    XYHManifold := XYRange(-1, -1);
    XYVManifold := XYRange(-1, -1);
  end;
  if XYVManifold.Second < 0 then
    XYVManifold := XYRange(B.Left, B.Right);
  if XYHManifold.Second < 0 then
    XYHManifold := XYRange(B.Top, B.Bottom);
  // WinUI: the larger side of the root bounds; here the extent of everything
  // taking part, so candidates scrolled out of view still score.
  Extent := B;
  for Candidate in ACandidates do
    if Candidate is TControl then
      Extent := TRectF.Union(Extent, TControl(Candidate).AbsoluteRect);
  MaxDistance := Max(Extent.Width, Extent.Height) + 1;
  Best := 0;
  for Candidate in ACandidates do
  begin
    if (Candidate = AFocused) or not (Candidate is TControl) then
      Continue;
    C := TControl(Candidate).AbsoluteRect;
    if C.IsEmpty or ((C.Left <= B.Left) and (C.Top <= B.Top) and (C.Right >= B.Right) and
      (C.Bottom >= B.Bottom)) or not XYInCone(AKey, B, C) then
      Continue;
    if (AKey = vkLeft) or (AKey = vkRight) then
    begin
      Reference := XYRange(B.Top, B.Bottom);
      Potential := XYRange(C.Top, C.Bottom);
      Manifold := XYHManifold;
    end
    else
    begin
      Reference := XYRange(B.Left, B.Right);
      Potential := XYRange(C.Left, C.Right);
      Manifold := XYVManifold;
    end;
    Primary := XYPrimaryDistance(AKey, B, C);
    if Primary < 0 then
      Continue;
    Secondary := XYSecondaryDistance(AKey, B, C);
    InManifold := 0;
    InShadow := XYPercentInShadow(Reference, Potential);
    if InShadow >= InShadowThresholdForSecondaryAxis then
    begin
      InManifold := XYPercentInShadow(Manifold, Potential);
      Secondary := MaxDistance;
    end;
    Primary := MaxDistance - Primary;
    Secondary := MaxDistance - Secondary;
    if InShadow >= InShadowThreshold then
    begin
      InShadow := 1;
      Primary := Primary * 2;
    end;
    Score := InShadow * PercentInShadowWeight + Primary * PrimaryAxisDistanceWeight +
      Secondary * SecondaryAxisDistanceWeight + InManifold * PercentInManifoldShadowWeight;
    if Score > Best then
    begin
      Best := Score;
      Result := Candidate;
    end;
  end;
  if Result <> nil then
  begin
    // UpdateManifolds
    C := TControl(Result).AbsoluteRect;
    if (AKey = vkLeft) or (AKey = vkRight) then
    begin
      XYHManifold := XYRange(Max(Max(C.Top, B.Top), XYHManifold.First),
        Min(Min(C.Bottom, B.Bottom), XYHManifold.Second));
      if XYHManifold.Second <= XYHManifold.First then
        XYHManifold := XYRange(C.Top, C.Bottom);
      XYVManifold := XYRange(C.Left, C.Right);
    end
    else
    begin
      XYVManifold := XYRange(Max(Max(C.Left, B.Left), XYVManifold.First),
        Min(Min(C.Right, B.Right), XYVManifold.Second));
      if XYVManifold.Second <= XYVManifold.First then
        XYVManifold := XYRange(C.Left, C.Right);
      XYHManifold := XYRange(C.Top, C.Bottom);
    end;
  end;
end;

function XYFocusMove(const ARoot, AFocused: TFmxObject; const AKey: Word): Boolean;
var
  Candidates: TArray<TFmxObject>;

  procedure Collect(const AParent: TFmxObject);
  var
    I: Integer;
    C: TControl;
  begin
    for I := 0 to AParent.ChildrenCount - 1 do
      if AParent.Children[I] is TControl then
      begin
        C := TControl(AParent.Children[I]);
        if not C.Visible or not C.AbsoluteEnabled then
          Continue;
        // A disabled area takes no focus from the arrows (its own enabled
        // area inside is a separate area).
        if (C <> AFocused) and (XYModeOf(C) = xyfDisabled) and not XYContains(C, AFocused) then
          Continue;
        if C.CanFocus and C.TabStop and (C <> AFocused) and not XYContains(C, AFocused) then
        begin
          if C.ParentedVisible and not C.AbsoluteRect.IsEmpty then
            Candidates := Candidates + [C];
          Continue;
        end;
        Collect(C);
      end;
  end;

var
  Target: TFmxObject;
begin
  Result := False;
  if (ARoot = nil) or not (AFocused is TControl) then
    Exit;
  Candidates := nil;
  Collect(ARoot);
  Target := XYFocusFindTarget(AFocused, Candidates, AKey);
  if Target = nil then
    Exit;
  TControl(Target).SetFocus;
  Result := TControl(Target).IsFocused;
  if Result then
    XYLastTarget := Target;
end;

function XYFocusKeyDown(const AArea: TFmxObject; var Key: Word; const Shift: TShiftState): Boolean;
var
  Form: TCommonCustomForm;
  Focused: TFmxObject;
  Root: TFmxObject;
begin
  Result := False;
  if (Key = 0) or not XYIsArrow(Key) or (Shift * [ssShift, ssAlt, ssCtrl, ssCommand] <> []) then
    Exit;
  if AArea is TCommonCustomForm then
    Form := TCommonCustomForm(AArea)
  else if (AArea <> nil) and (AArea.Root <> nil) and (AArea.Root.GetObject is TCommonCustomForm) then
    Form := TCommonCustomForm(AArea.Root.GetObject)
  else
    Exit;
  if Form.Focused = nil then
    Exit;
  Focused := Form.Focused.GetObject;
  // Text boxes keep the caret keys even when they leave them unhandled.
  if Supports(Focused, ITextInput) then
    Exit;
  Root := XYFocusAreaRoot(Focused);
  if (Root = nil) or ((Root <> AArea) and not (AArea is TCommonCustomForm)) then
    Exit;
  Result := XYFocusMove(Root, Focused, Key);
  if Result then
    Key := 0;
end;

{$IFDEF MSWINDOWS}
function WinGetAsyncKeyState(vKey: Integer): SmallInt; stdcall; external 'user32.dll' name 'GetAsyncKeyState';
function WinGetSystemMetrics(nIndex: Integer): Integer; stdcall; external 'user32.dll' name 'GetSystemMetrics';
{$ENDIF}

function MouseLeftButtonDown: Boolean;
{$IFDEF MSWINDOWS}
const
  VK_LBUTTON = 1;
  VK_RBUTTON = 2;
  SM_SWAPBUTTON = 23;
var
  Key: Integer;
begin
  // GetAsyncKeyState reads the physical buttons.
  if WinGetSystemMetrics(SM_SWAPBUTTON) <> 0 then
    Key := VK_RBUTTON
  else
    Key := VK_LBUTTON;
  Result := WinGetAsyncKeyState(Key) < 0;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

{ Last input device }

var
  // Last counted input was a key; counter of the counted inputs.
  GLastInputKeyboard: Boolean;
  GInputSerial: Cardinal;

{$IFDEF MSWINDOWS}
type
  TWinMsg = record
    Wnd: NativeUInt;
    Message: Cardinal;
    WParam: NativeUInt;
    LParam: NativeInt;
    Time: Cardinal;
    Pt: TPoint;
  end;
  PWinMsg = ^TWinMsg;
  TWinHookProc = function(Code: Integer; WParam: NativeUInt; LParam: NativeInt): NativeInt; stdcall;

function WinSetWindowsHookEx(idHook: Integer; lpfn: TWinHookProc; hmod: NativeUInt;
  dwThreadId: Cardinal): NativeUInt; stdcall; external 'user32.dll' name 'SetWindowsHookExW';
function WinUnhookWindowsHookEx(hhk: NativeUInt): LongBool; stdcall;
  external 'user32.dll' name 'UnhookWindowsHookEx';
function WinCallNextHookEx(hhk: NativeUInt; nCode: Integer; wParam: NativeUInt;
  lParam: NativeInt): NativeInt; stdcall; external 'user32.dll' name 'CallNextHookEx';
function WinGetCurrentThreadId: Cardinal; stdcall; external 'kernel32.dll' name 'GetCurrentThreadId';

var
  GInputHook: NativeUInt;

function InputHookProc(Code: Integer; WParam: NativeUInt; LParam: NativeInt): NativeInt; stdcall;
const
  HC_ACTION = 0;
  PM_REMOVE = 1;
  WM_KEYDOWN = $0100;
  WM_SYSKEYDOWN = $0104;
  WM_POINTERDOWN = $0246;
var
  Msg: PWinMsg;

  function IsModifier(const AKey: NativeUInt): Boolean;
  begin
    case AKey of
      vkShift, vkControl, vkMenu, vkLWin, vkRWin, vkLShift, vkRShift, vkLControl, vkRControl,
      vkLMenu, vkRMenu:
        Result := True;
    else
      Result := False;
    end;
  end;

begin
  // WH_GETMESSAGE: every message the thread takes from its queue, whichever
  // window (form, dialog, popup) it is for, before it is dispatched - so the
  // state is up to date when the key or the click moves the focus.
  if (Code = HC_ACTION) and (WParam = PM_REMOVE) and (LParam <> 0) then
  begin
    Msg := PWinMsg(LParam);
    case Msg.Message of
      WM_KEYDOWN, WM_SYSKEYDOWN:
        // A modifier alone moves no focus (Alt of Alt+Tab, Ctrl of Ctrl+click).
        if not IsModifier(Msg.WParam) then
        begin
          GLastInputKeyboard := True;
          Inc(GInputSerial);
        end;
      $0201, $0203, $0204, $0206, $0207, $0209, $020B, $020D,   // WM_xBUTTONDOWN / DBLCLK
      $00A1, $00A3, $00A4, $00A6, $00A7, $00A9, $00AB, $00AD,   // WM_NCxBUTTONDOWN / DBLCLK
      WM_POINTERDOWN:
        begin
          GLastInputKeyboard := False;
          Inc(GInputSerial);
        end;
    end;
  end;
  Result := WinCallNextHookEx(GInputHook, Code, WParam, LParam);
end;
{$ENDIF}

function LastInputWasKeyboard: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := GLastInputKeyboard;
  {$ELSE}
  Result := True;
  {$ENDIF}
end;

{ TCWSFMXActivationFocus }

procedure TCWSFMXActivationFocus.Save(const AVisible: Boolean);
begin
  FVisible := AVisible;
  FInput := GInputSerial;
end;

function TCWSFMXActivationFocus.Restore: Boolean;
begin
  if FInput = GInputSerial then
    Result := FVisible
  else
    Result := LastInputWasKeyboard;
end;

const
  // Control point distance of a cubic Bezier quarter ellipse.
  Kappa = 0.5522847498;

{ TCWSFMXCornerRadius }

procedure TCWSFMXCornerRadius.Assign(Source: TPersistent);
begin
  if Source is TCWSFMXCornerRadius then
  begin
    FTopLeft := TCWSFMXCornerRadius(Source).FTopLeft;
    FTopRight := TCWSFMXCornerRadius(Source).FTopRight;
    FBottomRight := TCWSFMXCornerRadius(Source).FBottomRight;
    FBottomLeft := TCWSFMXCornerRadius(Source).FBottomLeft;
    Changed;
  end
  else
    inherited;
end;

procedure TCWSFMXCornerRadius.Changed;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TCWSFMXCornerRadius.GetValue(const AIndex: Integer): Single;
begin
  case AIndex of
    0: Result := FTopLeft;
    1: Result := FTopRight;
    2: Result := FBottomRight;
  else
    Result := FBottomLeft;
  end;
end;

procedure TCWSFMXCornerRadius.SetValue(const AIndex: Integer; const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if SameValue(GetValue(AIndex), V) then
    Exit;
  case AIndex of
    0: FTopLeft := V;
    1: FTopRight := V;
    2: FBottomRight := V;
  else
    FBottomLeft := V;
  end;
  Changed;
end;

function TCWSFMXCornerRadius.IsStored(const AIndex: Integer): Boolean;
begin
  Result := GetValue(AIndex) <> FDefault;
end;

procedure TCWSFMXCornerRadius.SetDefault(const AValue: Single);
begin
  FDefault := AValue;
  SetAll(AValue);
end;

procedure TCWSFMXCornerRadius.SetAll(const AValue: Single);
begin
  FTopLeft := Max(0, AValue);
  FTopRight := FTopLeft;
  FBottomRight := FTopLeft;
  FBottomLeft := FTopLeft;
  Changed;
end;

function TCWSFMXCornerRadius.IsEmpty: Boolean;
begin
  Result := (FTopLeft = 0) and (FTopRight = 0) and (FBottomRight = 0) and (FBottomLeft = 0);
end;

{ TCWSFMXThickness }

procedure TCWSFMXThickness.Assign(Source: TPersistent);
begin
  if Source is TCWSFMXThickness then
  begin
    FLeft := TCWSFMXThickness(Source).FLeft;
    FTop := TCWSFMXThickness(Source).FTop;
    FRight := TCWSFMXThickness(Source).FRight;
    FBottom := TCWSFMXThickness(Source).FBottom;
    Changed;
  end
  else
    inherited;
end;

procedure TCWSFMXThickness.Changed;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TCWSFMXThickness.GetValue(const AIndex: Integer): Single;
begin
  case AIndex of
    0: Result := FLeft;
    1: Result := FTop;
    2: Result := FRight;
  else
    Result := FBottom;
  end;
end;

procedure TCWSFMXThickness.SetValue(const AIndex: Integer; const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if SameValue(GetValue(AIndex), V) then
    Exit;
  case AIndex of
    0: FLeft := V;
    1: FTop := V;
    2: FRight := V;
  else
    FBottom := V;
  end;
  Changed;
end;

function TCWSFMXThickness.IsStored(const AIndex: Integer): Boolean;
begin
  Result := GetValue(AIndex) <> FDefault;
end;

procedure TCWSFMXThickness.SetDefault(const AValue: Single);
begin
  FDefault := AValue;
  SetAll(AValue);
end;

procedure TCWSFMXThickness.SetAll(const AValue: Single);
begin
  FLeft := Max(0, AValue);
  FTop := FLeft;
  FRight := FLeft;
  FBottom := FLeft;
  Changed;
end;

function TCWSFMXThickness.IsEmpty: Boolean;
begin
  Result := (FLeft = 0) and (FTop = 0) and (FRight = 0) and (FBottom = 0);
end;

function TCWSFMXThickness.AsRect: TRectF;
begin
  Result := TRectF.Create(FLeft, FTop, FRight, FBottom);
end;

{ TCWSFMXCornerRadii }

class function TCWSFMXCornerRadii.Create(const ARadius: TCWSFMXCornerRadius): TCWSFMXCornerRadii;
begin
  Result.TopLeft := TPointF.Create(ARadius.TopLeft, ARadius.TopLeft);
  Result.TopRight := TPointF.Create(ARadius.TopRight, ARadius.TopRight);
  Result.BottomRight := TPointF.Create(ARadius.BottomRight, ARadius.BottomRight);
  Result.BottomLeft := TPointF.Create(ARadius.BottomLeft, ARadius.BottomLeft);
end;

class function TCWSFMXCornerRadii.Create(const ATopLeft, ATopRight, ABottomRight,
  ABottomLeft: Single): TCWSFMXCornerRadii;
begin
  Result.TopLeft := TPointF.Create(ATopLeft, ATopLeft);
  Result.TopRight := TPointF.Create(ATopRight, ATopRight);
  Result.BottomRight := TPointF.Create(ABottomRight, ABottomRight);
  Result.BottomLeft := TPointF.Create(ABottomLeft, ABottomLeft);
end;

class function TCWSFMXCornerRadii.Uniform(const ARadius: Single): TCWSFMXCornerRadii;
begin
  Result := Create(ARadius, ARadius, ARadius, ARadius);
end;

function TCWSFMXCornerRadii.Deflate(const ABorder: TRectF): TCWSFMXCornerRadii;

  function Inner(const R: TPointF; const AX, AY: Single): TPointF;
  begin
    Result := TPointF.Create(Max(0, R.X - AX), Max(0, R.Y - AY));
  end;

begin
  Result.TopLeft := Inner(TopLeft, ABorder.Left, ABorder.Top);
  Result.TopRight := Inner(TopRight, ABorder.Right, ABorder.Top);
  Result.BottomRight := Inner(BottomRight, ABorder.Right, ABorder.Bottom);
  Result.BottomLeft := Inner(BottomLeft, ABorder.Left, ABorder.Bottom);
end;

function TCWSFMXCornerRadii.Fit(const ASize: TSizeF): TCWSFMXCornerRadii;
var
  F: Single;

  procedure Limit(const ASum, AAvailable: Single);
  begin
    if (ASum > 0) and (ASum > AAvailable) then
      F := Min(F, Max(0, AAvailable) / ASum);
  end;

begin
  F := 1;
  Limit(TopLeft.X + TopRight.X, ASize.Width);
  Limit(BottomLeft.X + BottomRight.X, ASize.Width);
  Limit(TopLeft.Y + BottomLeft.Y, ASize.Height);
  Limit(TopRight.Y + BottomRight.Y, ASize.Height);
  Result.TopLeft := TopLeft * F;
  Result.TopRight := TopRight * F;
  Result.BottomRight := BottomRight * F;
  Result.BottomLeft := BottomLeft * F;
end;

function TCWSFMXCornerRadii.IsZero: Boolean;
begin
  Result := (TopLeft.X <= 0) and (TopLeft.Y <= 0) and (TopRight.X <= 0) and (TopRight.Y <= 0) and
    (BottomRight.X <= 0) and (BottomRight.Y <= 0) and (BottomLeft.X <= 0) and (BottomLeft.Y <= 0);
end;

{ Paths }

procedure AddRoundRect(const APath: TPathData; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii; const AClockwise: Boolean);
var
  R: TCWSFMXCornerRadii;
  Corners: array[0..3] of TPointF;   // TL, TR, BR, BL
  Radii: array[0..3] of TPointF;
  // Each corner: the point on the edge before it and after it (clockwise).
  Before, After: array[0..3] of TPointF;
  I, C: Integer; // I: step of the clockwise walk, C: corner index

  procedure Arc(const AFrom, ACorner, ATo: TPointF);
  begin
    if AFrom.EqualsTo(ACorner) or ATo.EqualsTo(ACorner) then
      APath.LineTo(ATo)
    else
      APath.CurveTo(AFrom + (ACorner - AFrom) * Kappa, ATo + (ACorner - ATo) * Kappa, ATo);
  end;

begin
  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  R := ARadii.Fit(ARect.Size);
  Corners[0] := ARect.TopLeft;
  Corners[1] := TPointF.Create(ARect.Right, ARect.Top);
  Corners[2] := ARect.BottomRight;
  Corners[3] := TPointF.Create(ARect.Left, ARect.Bottom);
  Radii[0] := R.TopLeft;
  Radii[1] := R.TopRight;
  Radii[2] := R.BottomRight;
  Radii[3] := R.BottomLeft;
  // Clockwise (y down): TL -> TR -> BR -> BL.
  Before[0] := TPointF.Create(ARect.Left, ARect.Top + Radii[0].Y);
  After[0] := TPointF.Create(ARect.Left + Radii[0].X, ARect.Top);
  Before[1] := TPointF.Create(ARect.Right - Radii[1].X, ARect.Top);
  After[1] := TPointF.Create(ARect.Right, ARect.Top + Radii[1].Y);
  Before[2] := TPointF.Create(ARect.Right, ARect.Bottom - Radii[2].Y);
  After[2] := TPointF.Create(ARect.Right - Radii[2].X, ARect.Bottom);
  Before[3] := TPointF.Create(ARect.Left + Radii[3].X, ARect.Bottom);
  After[3] := TPointF.Create(ARect.Left, ARect.Bottom - Radii[3].Y);

  if AClockwise then
  begin
    APath.MoveTo(After[0]);
    for I := 1 to 4 do
    begin
      C := I mod 4;
      APath.LineTo(Before[C]);
      Arc(Before[C], Corners[C], After[C]);
    end;
  end
  else
  begin
    // Counter-clockwise: down the left edge to BL, then BR, TR, back to TL.
    APath.MoveTo(Before[0]);
    for C := 3 downto 0 do
    begin
      APath.LineTo(After[C]);
      Arc(After[C], Corners[C], Before[C]);
    end;
  end;
  APath.ClosePath;
end;

procedure AddSmoothRoundRect(const APath: TPathData; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii; const ASmoothing: Single; const AClockwise: Boolean);
type
  TCorner = record
    C, UIn, VOut: TPointF;  // corner point, direction into it, direction out of it
    RIn, ROut: Single;      // radius along the incoming and the outgoing edge
  end;
var
  R: TCWSFMXCornerRadii;
  Corners: array[0..3] of TCorner;  // clockwise: TL, TR, BR, BL
  Order: array[0..3] of Integer;
  Limit: Single;
  I: Integer;

  function MakeCorner(const AC, AIn, AOut: TPointF; const ARIn, AROut: Single): TCorner;
  begin
    Result.C := AC;
    Result.UIn := AIn;
    Result.VOut := AOut;
    Result.RIn := ARIn;
    Result.ROut := AROut;
  end;

  function Reversed(const ACorner: TCorner): TCorner;
  begin
    // Walked the other way: in along -out, out along -in.
    Result := MakeCorner(ACorner.C, -ACorner.VOut, -ACorner.UIn, ACorner.ROut, ACorner.RIn);
  end;

  function Smoothing(const ACorner: TCorner): Single;
  var
    RMax: Single;
  begin
    // The corner uses (1 + s) * r of each edge, at most half the shorter side.
    RMax := Max(ACorner.RIn, ACorner.ROut);
    if RMax <= 0 then
      Exit(0);
    Result := EnsureRange(Min(ASmoothing, Limit / RMax - 1), 0, 1);
  end;

  // A point of the corner in its unit frame: SU along the incoming edge
  // (negative before the corner), SV along the outgoing one.
  function Map(const ACorner: TCorner; const SU, SV: Single): TPointF;
  begin
    Result := ACorner.C + ACorner.UIn * (SU * ACorner.RIn) + ACorner.VOut * (SV * ACorner.ROut);
  end;

  function StartPoint(const ACorner: TCorner): TPointF;
  begin
    Result := Map(ACorner, -(1 + Smoothing(ACorner)), 0);
  end;

  function EndPoint(const ACorner: TCorner): TPointF;
  begin
    Result := Map(ACorner, 0, 1 + Smoothing(ACorner));
  end;

  procedure AddCorner(const ACorner: TCorner);
  var
    S, P, ArcRad, ArcSection, Alpha, P34, Beta, A, B, C, D, K: Single;
    P1, P2, R1, R2: TPointF;
  begin
    if (ACorner.RIn <= 0) or (ACorner.ROut <= 0) then
    begin
      APath.LineTo(ACorner.C);
      Exit;
    end;
    S := Smoothing(ACorner);
    // Figma corner smoothing, radius 1 (unit frame).
    P := 1 + S;
    ArcRad := DegToRad(90 * (1 - S));
    ArcSection := Sin(ArcRad / 2) * Sqrt(2);
    Alpha := DegToRad((90 - 90 * (1 - S)) / 2);
    P34 := Tan(Alpha / 2);
    Beta := DegToRad(45 * S);
    C := P34 * Cos(Beta);
    D := C * Tan(Beta);
    B := (P - ArcSection - C - D) / 3;
    A := 2 * B;
    P1 := TPointF.Create(-(P - A - B - C), D);
    P2 := TPointF.Create(-D, P - A - B - C);
    if S > 0 then
      APath.CurveTo(Map(ACorner, -(P - A), 0), Map(ACorner, -(P - A - B), 0), Map(ACorner, P1.X, P1.Y));
    // The circular arc of the middle, as one cubic: center (-1, 1).
    R1 := P1 - TPointF.Create(-1, 1);
    R2 := P2 - TPointF.Create(-1, 1);
    K := 4 / 3 * Tan(ArcRad / 4);
    APath.CurveTo(Map(ACorner, P1.X - R1.Y * K, P1.Y + R1.X * K),
      Map(ACorner, P2.X + R2.Y * K, P2.Y - R2.X * K), Map(ACorner, P2.X, P2.Y));
    if S > 0 then
      APath.CurveTo(Map(ACorner, 0, P - A - B), Map(ACorner, 0, P - A), Map(ACorner, 0, P));
  end;

begin
  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  R := ARadii.Fit(ARect.Size);
  Limit := Min(ARect.Width, ARect.Height) / 2;
  // Clockwise (y down): TL (in -y, out +x), TR (in +x, out +y), BR (in +y,
  // out -x), BL (in -x, out -y).
  Corners[0] := MakeCorner(ARect.TopLeft, TPointF.Create(0, -1), TPointF.Create(1, 0),
    R.TopLeft.Y, R.TopLeft.X);
  Corners[1] := MakeCorner(TPointF.Create(ARect.Right, ARect.Top), TPointF.Create(1, 0),
    TPointF.Create(0, 1), R.TopRight.X, R.TopRight.Y);
  Corners[2] := MakeCorner(ARect.BottomRight, TPointF.Create(0, 1), TPointF.Create(-1, 0),
    R.BottomRight.Y, R.BottomRight.X);
  Corners[3] := MakeCorner(TPointF.Create(ARect.Left, ARect.Bottom), TPointF.Create(-1, 0),
    TPointF.Create(0, -1), R.BottomLeft.X, R.BottomLeft.Y);
  if AClockwise then
  begin
    Order[0] := 1; Order[1] := 2; Order[2] := 3; Order[3] := 0;
  end
  else
  begin
    for I := 0 to 3 do
      Corners[I] := Reversed(Corners[I]);
    Order[0] := 3; Order[1] := 2; Order[2] := 1; Order[3] := 0;
  end;
  // Start where the TL corner ends, walk the four corners back to it.
  if (Corners[0].RIn > 0) and (Corners[0].ROut > 0) then
    APath.MoveTo(EndPoint(Corners[0]))
  else
    APath.MoveTo(Corners[0].C);
  for I := 0 to 3 do
  begin
    if (Corners[Order[I]].RIn > 0) and (Corners[Order[I]].ROut > 0) then
      APath.LineTo(StartPoint(Corners[Order[I]]));
    AddCorner(Corners[Order[I]]);
  end;
  APath.ClosePath;
end;

procedure DrawRoundRectBorder(const ACanvas: TCanvas; const ARect: TRectF;
  const ARadius: TCWSFMXCornerRadius; const ABorder: TRectF;
  const AFill, AStroke: TAlphaColor; const AOpacity: Single);
begin
  DrawRoundRectBorder(ACanvas, ARect, TCWSFMXCornerRadii.Create(ARadius), ABorder, AFill,
    AStroke, AOpacity);
end;

procedure DrawRoundRectBorder(const ACanvas: TCanvas; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii; const ABorder: TRectF;
  const AFill, AStroke: TAlphaColor; const AOpacity: Single; const ASmoothing: Single);
var
  Outer, Inner: TCWSFMXCornerRadii;
  InnerRect: TRectF;
  Path: TPathData;
  HasBorder: Boolean;

  procedure AddShape(const AR: TRectF; const ARad: TCWSFMXCornerRadii; const AClockwise: Boolean);
  begin
    if ASmoothing > 0 then
      AddSmoothRoundRect(Path, AR, ARad, ASmoothing, AClockwise)
    else
      AddRoundRect(Path, AR, ARad, AClockwise);
  end;

begin
  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  Outer := ARadii.Fit(ARect.Size);
  InnerRect := TRectF.Create(ARect.Left + ABorder.Left, ARect.Top + ABorder.Top,
    ARect.Right - ABorder.Right, ARect.Bottom - ABorder.Bottom);
  Inner := Outer.Deflate(ABorder);
  HasBorder := (TAlphaColorRec(AStroke).A > 0) and
    ((ABorder.Left > 0) or (ABorder.Top > 0) or (ABorder.Right > 0) or (ABorder.Bottom > 0));

  Path := TPathData.Create;
  try
    ACanvas.Fill.Kind := TBrushKind.Solid;
    // Background inside the border (WinUI: Background under BorderBrush).
    if (TAlphaColorRec(AFill).A > 0) and (InnerRect.Width > 0) and (InnerRect.Height > 0) then
    begin
      AddShape(InnerRect, Inner, True);
      ACanvas.Fill.Color := AFill;
      ACanvas.FillPath(Path, AOpacity);
    end;
    // Border ring: outer contour + reversed inner contour (a hole).
    if HasBorder then
    begin
      Path.Clear;
      AddShape(ARect, Outer, True);
      if (InnerRect.Width > 0) and (InnerRect.Height > 0) then
        AddShape(InnerRect, Inner, False);
      ACanvas.Fill.Color := AStroke;
      ACanvas.FillPath(Path, AOpacity);
    end;
  finally
    Path.Free;
  end;
end;

function SelectedTextColor(const ABackground: TAlphaColor): TAlphaColor;

  function Channel(const AValue: Byte): Double;
  var
    C: Double;
  begin
    C := AValue / 255;
    if C <= 0.03928 then
      Result := C / 12.92
    else
      Result := Power((C + 0.055) / 1.055, 2.4);
  end;

var
  L: Double;
begin
  L := 0.2126 * Channel(TAlphaColorRec(ABackground).R) + 0.7152 * Channel(TAlphaColorRec(ABackground).G) +
    0.0722 * Channel(TAlphaColorRec(ABackground).B);
  // White stays as long as it keeps a contrast of about 2.3:1 (relative luminance up to 0.4):
  // the plain WCAG pick would already turn the default accent blue (L 0.18) black.
  if L <= 0.4 then
    Result := TAlphaColors.White
  else
    Result := TAlphaColors.Black;
end;

procedure FillRoundRect(const ACanvas: TCanvas; const ARect: TRectF; const ARadius: Single;
  const AColor: TAlphaColor; const AOpacity: Single);
begin
  if (TAlphaColorRec(AColor).A = 0) or (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  ACanvas.Fill.Kind := TBrushKind.Solid;
  ACanvas.Fill.Color := AColor;
  ACanvas.FillRect(ARect, Min(ARadius, Min(ARect.Width, ARect.Height) / 2),
    Min(ARadius, Min(ARect.Width, ARect.Height) / 2), AllCorners, AOpacity);
end;

{ TCWSFMXShadowLayer }

class function TCWSFMXShadowLayer.Create(const AOffsetY, ABlur, AOpacity: Single): TCWSFMXShadowLayer;
begin
  Result.OffsetY := AOffsetY;
  Result.Blur := ABlur;
  Result.Opacity := AOpacity;
end;

{ Box shadows }

// Abramowitz & Stegun 7.1.26, max error 1.5e-7.
function Erf(const X: Single): Single;
var
  T, Y, A: Single;
begin
  A := Abs(X);
  T := 1 / (1 + 0.3275911 * A);
  Y := 1 - (((((1.061405429 * T - 1.453152027) * T) + 1.421413741) * T - 0.284496736) * T +
    0.254829592) * T * Exp(-A * A);
  if X < 0 then
    Result := -Y
  else
    Result := Y;
end;

function BoxShadowAlpha(const AWidth, AHeight: Integer; const ARect: TRectF; const ARadius: Single;
  const ALayers: array of TCWSFMXShadowLayer; const AScale: Single): TArray<Single>;
const
  MaxSlices = 16;
var
  Layer: TCWSFMXShadowLayer;
  R: TRectF;
  K, Rad, Slice, T, DY, Inset, P, Sum: Single;
  N, J, X, Y: Integer;
  PX, PY, MidX, MidY: TArray<Single>;
  BandX, BandY: array of TArray<Single>;
  Clear: TArray<Single>;

  // Part of the Gaussian at P (1 / (sigma * sqrt 2) = K) between A and B.
  function Cover(const AP, AA, AB: Single): Single;
  begin
    Result := 0.5 * (Erf((AP - AA) * K) - Erf((AP - AB) * K));
  end;

begin
  SetLength(Result, AWidth * AHeight);
  SetLength(Clear, AWidth * AHeight);
  for X := 0 to High(Clear) do
    Clear[X] := 1;
  SetLength(PX, AWidth);
  SetLength(PY, AHeight);
  for X := 0 to AWidth - 1 do
    PX[X] := (X + 0.5) / AScale;
  for Y := 0 to AHeight - 1 do
    PY[Y] := (Y + 0.5) / AScale;
  SetLength(MidX, AWidth);
  SetLength(MidY, AHeight);
  for Layer in ALayers do
  begin
    if Layer.Opacity <= 0 then
      Continue;
    K := 1 / (Max(0.5 / AScale, Layer.Blur / 2) * Sqrt(2));
    R := ARect;
    R.Offset(0, Layer.OffsetY);
    Rad := Max(0, Min(ARadius, Min(R.Width, R.Height) / 2));
    { The blurred shape is the integral of its rows: the straight middle part
      is a product of two erf edges, each corner band (top and bottom,
      mirrored, ARadius high) is integrated in thin slices whose row is
      narrower by the corner inset. }
    if Rad > 0 then
      N := EnsureRange(Ceil(Rad * AScale / 1.5), 1, MaxSlices)
    else
      N := 0;
    Slice := Rad / Max(1, N);
    for X := 0 to AWidth - 1 do
      MidX[X] := Cover(PX[X], R.Left, R.Right);
    for Y := 0 to AHeight - 1 do
      MidY[Y] := Cover(PY[Y], R.Top + Rad, R.Bottom - Rad);
    SetLength(BandX, N);
    SetLength(BandY, N);
    for J := 0 to N - 1 do
    begin
      T := R.Top + (J + 0.5) * Slice;          // middle of the slice
      DY := Rad - (T - R.Top);
      Inset := Rad - Sqrt(Max(0, Rad * Rad - DY * DY));
      SetLength(BandX[J], AWidth);
      SetLength(BandY[J], AHeight);
      for X := 0 to AWidth - 1 do
        BandX[J][X] := Cover(PX[X], R.Left + Inset, R.Right - Inset);
      for Y := 0 to AHeight - 1 do
        BandY[J][Y] := Cover(PY[Y], R.Top + J * Slice, R.Top + (J + 1) * Slice) +
          Cover(PY[Y], R.Bottom - (J + 1) * Slice, R.Bottom - J * Slice);
    end;
    for Y := 0 to AHeight - 1 do
      for X := 0 to AWidth - 1 do
      begin
        Sum := MidX[X] * MidY[Y];
        for J := 0 to N - 1 do
          Sum := Sum + BandX[J][X] * BandY[J][Y];
        P := Layer.Opacity * EnsureRange(Sum, 0, 1);
        // Layers on top of each other: multiply the transparency.
        Clear[Y * AWidth + X] := Clear[Y * AWidth + X] * (1 - P);
      end;
  end;
  for X := 0 to High(Result) do
    Result[X] := 1 - Clear[X];
end;

function WinUIFlyoutShadow(const ADark: Boolean): TArray<TCWSFMXShadowLayer>;
begin
  // Measured on WinUI Gallery (NavigationView flyout, MenuFlyout): a short
  // shadow, about 9 px, slightly lower; nothing visible above the flyout.
  if ADark then
    Result := [TCWSFMXShadowLayer.Create(4, 8, 0.24)]
  else
    Result := [TCWSFMXShadowLayer.Create(4, 8, 0.11)];
end;

function WinUIPaneShadow(const ADark: Boolean): TArray<TCWSFMXShadowLayer>;
begin
  // Measured on WinUI Gallery (NavigationView pane over the content):
  // about 5 px along the edge.
  if ADark then
    Result := [TCWSFMXShadowLayer.Create(0, 6, 0.25)]
  else
    Result := [TCWSFMXShadowLayer.Create(0, 6, 0.11)];
end;

function WinUIDialogShadow(const ADark: Boolean): TArray<TCWSFMXShadowLayer>;
begin
  // Measured on WinUI Gallery (ContentDialog): a key shadow 16 lower with
  // blur 32 (gone about 32 px from the edge, weak above the dialog) and a
  // narrow ambient one around it.
  if ADark then
    Result := [TCWSFMXShadowLayer.Create(16, 32, 0.44), TCWSFMXShadowLayer.Create(0, 8, 0.13)]
  else
    Result := [TCWSFMXShadowLayer.Create(16, 32, 0.20), TCWSFMXShadowLayer.Create(0, 8, 0.06)];
end;

{ TCWSFMXBoxShadow }

destructor TCWSFMXBoxShadow.Destroy;
begin
  FBitmap.Free;
  inherited;
end;

class function TCWSFMXBoxShadow.Extent(const ALayers: array of TCWSFMXShadowLayer): TRectF;
var
  L: TCWSFMXShadowLayer;
  Reach: Single;
begin
  Result := TRectF.Empty;
  for L in ALayers do
  begin
    // A Gaussian is invisible beyond 3 sigma (sigma = blur / 2).
    Reach := Ceil(1.5 * L.Blur);
    Result.Left := Max(Result.Left, Reach);
    Result.Right := Max(Result.Right, Reach);
    Result.Top := Max(Result.Top, Reach - L.OffsetY);
    Result.Bottom := Max(Result.Bottom, Reach + L.OffsetY);
  end;
end;

procedure TCWSFMXBoxShadow.Build(const AWidth, AHeight, ARadius, AScale: Single);
const
  MidRows = 4;
var
  W, H, X, Y: Integer;
  Reach, Rad, Bottom: Single;
  L: TCWSFMXShadowLayer;
  Alpha: TArray<Single>;
  Data: TBitmapData;
  Line: PAlphaColorArray;
begin
  FWidth := AWidth;
  FHeight := AHeight;
  FRadius := ARadius;
  FScale := AScale;
  FMargins := Extent(FLayers);
  W := Max(1, Ceil((AWidth + FMargins.Left + FMargins.Right) * AScale));
  H := Max(1, Ceil((AHeight + FMargins.Top + FMargins.Bottom) * AScale));
  FFullHeight := H;
  FGeneration := CWSFMXBitmapGeneration;
  { Rows farther than 6 sigma (+ offset) from the corner bands are all the
    same (the erf terms are 1 to far below one 8-bit step): only the top and
    bottom parts are computed, with MidRows such rows between them. The
    bottom part is computed on a box moved up by a whole number of rows, so
    its pixels are exactly those of the full image. }
  Reach := 0;
  for L in FLayers do
    Reach := Max(Reach, 3 * L.Blur + Abs(L.OffsetY));
  Rad := Max(0, Min(ARadius, Min(AWidth, AHeight) / 2));
  FCapTop := Ceil((FMargins.Top + Rad + Reach) * AScale);
  FCapBottom := Ceil((FMargins.Bottom + Rad + Reach) * AScale);
  if FCapTop + MidRows + FCapBottom < H then
  begin
    Bottom := FMargins.Top + AHeight - (H - (FCapTop + MidRows + FCapBottom)) / AScale;
    H := FCapTop + MidRows + FCapBottom;
  end
  else
  begin
    FCapTop := 0;
    FCapBottom := 0;
    Bottom := FMargins.Top + AHeight;
  end;
  Alpha := BoxShadowAlpha(W, H, TRectF.Create(FMargins.Left, FMargins.Top,
    FMargins.Left + AWidth, Bottom), ARadius, FLayers, AScale);
  if FBitmap = nil then
    FBitmap := TBitmap.Create;
  FBitmap.SetSize(W, H);
  if FBitmap.Map(TMapAccess.Write, Data) then
  try
    for Y := 0 to H - 1 do
    begin
      Line := Data.GetScanline(Y);
      for X := 0 to W - 1 do
        // Black: the same in premultiplied and straight alpha.
        Line[X] := TAlphaColor(Cardinal(Round(Alpha[Y * W + X] * 255)) shl 24);
    end;
  finally
    FBitmap.Unmap(Data);
  end;
end;

procedure TCWSFMXBoxShadow.Draw(const ACanvas: TCanvas; const ARect: TRectF; const ARadius: Single;
  const ALayers: array of TCWSFMXShadowLayer; const AOpacity: Single);
var
  Changed: Boolean;
  I, W, H: Integer;
  Scale, RowH, Y1, Y2: Single;
  Dest: TRectF;
begin
  if (AOpacity <= 0) or ARect.IsEmpty then
    Exit;
  Scale := Max(1, ACanvas.Scale);
  Changed := (FBitmap = nil) or (FGeneration <> CWSFMXBitmapGeneration) or not SameValue(FWidth, ARect.Width, 0.01) or
    not SameValue(FHeight, ARect.Height, 0.01) or not SameValue(FRadius, ARadius, 0.01) or
    not SameValue(FScale, Scale, 0.01) or (Length(FLayers) <> Length(ALayers));
  if not Changed then
    for I := 0 to High(ALayers) do
      if (FLayers[I].OffsetY <> ALayers[I].OffsetY) or (FLayers[I].Blur <> ALayers[I].Blur) or
        (FLayers[I].Opacity <> ALayers[I].Opacity) then
      begin
        Changed := True;
        Break;
      end;
  if Changed then
  begin
    SetLength(FLayers, Length(ALayers));
    for I := 0 to High(ALayers) do
      FLayers[I] := ALayers[I];
    Build(ARect.Width, ARect.Height, ARadius, Scale);
  end;
  Dest := TRectF.Create(ARect.Left - FMargins.Left, ARect.Top - FMargins.Top,
    ARect.Right + FMargins.Right, ARect.Bottom + FMargins.Bottom);
  if FCapTop = 0 then
  begin
    ACanvas.DrawBitmap(FBitmap, TRectF.Create(0, 0, FBitmap.Width, FBitmap.Height), Dest,
      AOpacity, False);
    Exit;
  end;
  { Top part, the middle rows stretched, bottom part; the seams fall on the
    same rows as in the whole image (row R of FFullHeight at Dest.Top +
    R * Dest.Height / FFullHeight). }
  RowH := Dest.Height / FFullHeight;
  W := FBitmap.Width;
  H := FBitmap.Height;
  Y1 := Dest.Top + FCapTop * RowH;
  Y2 := Dest.Top + (FFullHeight - FCapBottom) * RowH;
  ACanvas.DrawBitmap(FBitmap, TRectF.Create(0, 0, W, FCapTop),
    TRectF.Create(Dest.Left, Dest.Top, Dest.Right, Y1), AOpacity, False);
  ACanvas.DrawBitmap(FBitmap, TRectF.Create(0, FCapTop + 1, W, H - FCapBottom - 1),
    TRectF.Create(Dest.Left, Y1, Dest.Right, Y2), AOpacity, False);
  ACanvas.DrawBitmap(FBitmap, TRectF.Create(0, H - FCapBottom, W, H),
    TRectF.Create(Dest.Left, Y2, Dest.Right, Dest.Bottom), AOpacity, False);
end;

function WinUISymbolFontFamily: string;
begin
  if TOSVersion.Check(10, 0) and (TOSVersion.Build >= 22000) then
    Result := 'Segoe Fluent Icons'
  else
    Result := 'Segoe MDL2 Assets';
end;

var
  GTextFont: string;

function WinUITextFontFamily: string;
var
  FontService: IFMXSystemFontService;
begin
  if GTextFont = '' then
  begin
    if TOSVersion.Check(10, 0) and (TOSVersion.Build >= 22000) then
      GTextFont := 'Segoe UI Variable Text'
    else if TPlatformServices.Current.SupportsPlatformService(IFMXSystemFontService, FontService) then
      GTextFont := FontService.GetDefaultFontFamilyName
    else
      GTextFont := 'Segoe UI';
  end;
  Result := GTextFont;
end;

function WinUIFontFamilyForSize(const ASize: Single): string;
begin
  Result := WinUITextFontFamily;
  if not Result.EndsWith(' Text') then
    Exit;
  if ASize < WinUITypeBodySize then
    Result := Copy(Result, 1, Length(Result) - 5) + ' Small'
  else if ASize >= WinUITypeSubtitleSize then
    Result := Copy(Result, 1, Length(Result) - 5) + ' Display';
end;

procedure DrawWinUIText(const ACanvas: TCanvas; const ARect: TRectF; const AText: string;
  const AFamily: string; const ASize: Single; const AWeight: TFontWeight;
  const AColor: TAlphaColor; const AOpacity: Single; const AHAlign, AVAlign: TTextAlign);
var
  Layout: TTextLayout;
begin
  if (AText = '') or (ARect.Width <= 0) or (TAlphaColorRec(AColor).A = 0) then
    Exit;
  Layout := TTextLayoutManager.TextLayoutByCanvas(ACanvas.ClassType).Create(ACanvas);
  try
    Layout.BeginUpdate;
    Layout.TopLeft := ARect.TopLeft;
    Layout.MaxSize := TPointF.Create(ARect.Width, ARect.Height);
    Layout.Text := AText;
    Layout.WordWrap := False;
    Layout.Trimming := TTextTrimming.Character;
    Layout.HorizontalAlign := AHAlign;
    Layout.VerticalAlign := AVAlign;
    Layout.Font.Family := AFamily;
    Layout.Font.Size := ASize;
    Layout.Font.StyleExt := TFontStyleExt.Create(AWeight);
    Layout.Color := AColor;
    Layout.Opacity := AOpacity;
    Layout.EndUpdate;
    Layout.RenderLayout(ACanvas);
  finally
    Layout.Free;
  end;
end;

function MeasureWinUIText(const AText: string; const AFamily: string; const ASize: Single;
  const AWeight: TFontWeight): Single;
var
  Layout: TTextLayout;
begin
  if AText = '' then
    Exit(0);
  Layout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Layout.BeginUpdate;
    Layout.MaxSize := TPointF.Create(10000, 1000);
    Layout.Text := AText;
    Layout.WordWrap := False;
    Layout.Font.Family := AFamily;
    Layout.Font.Size := ASize;
    Layout.Font.StyleExt := TFontStyleExt.Create(AWeight);
    Layout.EndUpdate;
    Result := Ceil(Layout.TextWidth);
  finally
    Layout.Free;
  end;
end;

function CubicBezier(const X1, Y1, X2, Y2, AProgress: Single): Single;
var
  T, X, DX, Lo, Hi: Single;
  I: Integer;

  function Coord(const A1, A2, S: Single): Single; inline;
  begin
    // B(s) = 3(1-s)^2 s a1 + 3(1-s) s^2 a2 + s^3
    Result := 3 * Sqr(1 - S) * S * A1 + 3 * (1 - S) * S * S * A2 + S * S * S;
  end;

begin
  if AProgress <= 0 then
    Exit(0);
  if AProgress >= 1 then
    Exit(1);
  // Solve x(t) = AProgress: Newton with a bisection fallback.
  T := AProgress;
  for I := 1 to 8 do
  begin
    X := Coord(X1, X2, T) - AProgress;
    if Abs(X) < 1E-4 then
      Break;
    DX := 3 * Sqr(1 - T) * X1 + 6 * (1 - T) * T * (X2 - X1) + 3 * T * T * (1 - X2);
    if Abs(DX) < 1E-6 then
      Break;
    T := T - X / DX;
  end;
  if (T < 0) or (T > 1) or (Abs(Coord(X1, X2, T) - AProgress) > 1E-3) then
  begin
    Lo := 0;
    Hi := 1;
    T := AProgress;
    for I := 1 to 30 do
    begin
      X := Coord(X1, X2, T);
      if Abs(X - AProgress) < 1E-5 then
        Break;
      if X < AProgress then
        Lo := T
      else
        Hi := T;
      T := (Lo + Hi) / 2;
    end;
  end;
  Result := Coord(Y1, Y2, T);
end;

function RoundRectContentInset(const ARadius: TCWSFMXCornerRadius; const ABorder: TRectF): TRectF;
const
  CutFactor = 1 - 0.70710678118654752; // 1 - 1/Sqrt(2)
var
  Inner: TCWSFMXCornerRadii;

  function Cut(const R: TPointF): Single;
  begin
    Result := Ceil(Max(R.X, R.Y) * CutFactor - 0.001);
  end;

begin
  Inner := TCWSFMXCornerRadii.Create(ARadius).Deflate(ABorder);
  Result.Left := ABorder.Left + Max(Cut(Inner.TopLeft), Cut(Inner.BottomLeft));
  Result.Top := ABorder.Top + Max(Cut(Inner.TopLeft), Cut(Inner.TopRight));
  Result.Right := ABorder.Right + Max(Cut(Inner.TopRight), Cut(Inner.BottomRight));
  Result.Bottom := ABorder.Bottom + Max(Cut(Inner.BottomLeft), Cut(Inner.BottomRight));
end;

function AlignInSlot(const AAlignment: TCWSFMXHorizontalAlignment; const ASlotStart, ASlotLength,
  ALength: Single): Single;
var
  Free: Single;
begin
  Free := ASlotLength - ALength;
  if Free <= 0 then
    Exit(ASlotStart);
  case AAlignment of
    whaLeft: Result := ASlotStart;
    whaRight: Result := ASlotStart + Round(Free);
  else
    // Stretch limited by the maximum width: centered, as in WinUI.
    Result := ASlotStart + Round(Free / 2);
  end;
end;

procedure SurfaceColors(const ASurface: TCWSFMXSurface; const APalette: TCWSFMXPalette;
  const AFillColor, AStrokeColor: TAlphaColor; out AFill, AStroke: TAlphaColor);
begin
  case ASurface of
    wsfCard: AFill := APalette.CardBackgroundFillDefault;
    wsfLayer: AFill := APalette.LayerFillDefault;
  else
    AFill := TAlphaColors.Null;
  end;
  AStroke := APalette.CardStrokeDefault;
  if AFillColor <> TAlphaColors.Null then
    AFill := AFillColor;
  if AStrokeColor <> TAlphaColors.Null then
    AStroke := AStrokeColor;
end;

function Premul(const AColor: TAlphaColor): TCWSFMXPremul;
var
  C: TAlphaColorRec;
begin
  C.Color := AColor;
  Result.A := C.A / 255;
  Result.R := C.R / 255 * Result.A;
  Result.G := C.G / 255 * Result.A;
  Result.B := C.B / 255 * Result.A;
end;

function PremulLerp(const A, B: TCWSFMXPremul; const T: Single): TCWSFMXPremul;
begin
  Result.A := A.A + (B.A - A.A) * T;
  Result.R := A.R + (B.R - A.R) * T;
  Result.G := A.G + (B.G - A.G) * T;
  Result.B := A.B + (B.B - A.B) * T;
end;

function PremulToColor(const P: TCWSFMXPremul): TAlphaColor;
begin
  // Premultiplied BGRA, the format of FMX bitmaps.
  Result := (Cardinal(EnsureRange(Round(P.A * 255), 0, 255)) shl 24) or
    (Cardinal(EnsureRange(Round(P.R * 255), 0, 255)) shl 16) or
    (Cardinal(EnsureRange(Round(P.G * 255), 0, 255)) shl 8) or
    Cardinal(EnsureRange(Round(P.B * 255), 0, 255));
end;

function IsPixelAligned(const ACanvas: TCanvas; const ASize: TSizeF): Boolean;
const
  Eps = 0.001;
var
  M: TMatrix;
begin
  M := ACanvas.Matrix;
  Result := SameValue(ACanvas.Scale, 1, Eps) and SameValue(M.m11, 1, Eps) and SameValue(M.m22, 1, Eps) and
    (Abs(M.m12) < Eps) and (Abs(M.m21) < Eps) and (Abs(M.m31 - Round(M.m31)) < Eps) and
    (Abs(M.m32 - Round(M.m32)) < Eps) and (Abs(ASize.Width - Round(ASize.Width)) < Eps) and
    (Abs(ASize.Height - Round(ASize.Height)) < Eps) and (ASize.Width >= 2) and (ASize.Height >= 2);
end;

procedure DrawPixelRoundRect(const ACanvas: TCanvas; var ABitmap: TBitmap;
  const AOrigin: TPointF; const AWidth, AHeight: Integer;
  const AFill, ARing: TAlphaColor; const AOuter, AInner: TCWSFMXCornerTables;
  const AOpacity: Single);
var
  X, Y, CX, CY, Corner: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  Fill, Ring, Edge, Px: TCWSFMXPremul;
  O, I: Single;
  HasRing: Boolean;
begin
  if (AWidth < 2) or (AHeight < 2) then
    Exit;
  if ABitmap = nil then
    ABitmap := TBitmap.Create;
  if (ABitmap.Width <> AWidth) or (ABitmap.Height <> AHeight) then
    ABitmap.SetSize(AWidth, AHeight);
  Fill := Premul(AFill);
  Ring := Premul(ARing);
  HasRing := TAlphaColorRec(ARing).A > 0;
  if not ABitmap.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to AHeight - 1 do
    begin
      Line := Data.GetScanline(Y);
      CY := Min(Y, AHeight - 1 - Y);
      for X := 0 to AWidth - 1 do
      begin
        CX := Min(X, AWidth - 1 - X);
        if (CX < WinUICornerSize) and (CY < WinUICornerSize) then
        begin
          Corner := Ord(X > AWidth - 1 - X) + 2 * Ord(Y > AHeight - 1 - Y);
          O := AOuter[Corner, CY, CX];
          if HasRing then
            I := AInner[Corner, CY, CX]
          else
            I := O;
        end
        else
        begin
          O := 1;
          if HasRing and ((CX = 0) or (CY = 0)) then
            I := 0
          else
            I := 1;
        end;
        // The border lies over the fill (the fill of the WinUI check box and
        // of its track reaches under the 1 px stroke).
        Edge.A := Ring.A + Fill.A * (1 - Ring.A);
        Edge.R := Ring.R + Fill.R * (1 - Ring.A);
        Edge.G := Ring.G + Fill.G * (1 - Ring.A);
        Edge.B := Ring.B + Fill.B * (1 - Ring.A);
        Px.A := Fill.A * I + Edge.A * (O - I);
        Px.R := Fill.R * I + Edge.R * (O - I);
        Px.G := Fill.G * I + Edge.G * (O - I);
        Px.B := Fill.B * I + Edge.B * (O - I);
        Line[X] := PremulToColor(Px);
      end;
    end;
  finally
    ABitmap.Unmap(Data);
  end;
  ACanvas.DrawBitmap(ABitmap, TRectF.Create(0, 0, AWidth, AHeight),
    TRectF.Create(AOrigin.X, AOrigin.Y, AOrigin.X + AWidth, AOrigin.Y + AHeight), AOpacity, True);
end;

procedure DrawPixelChrome(const ACanvas: TCanvas; var ABitmap: TBitmap;
  const AOrigin: TPointF; const AWidth, AHeight: Integer;
  const AFill, ARing, AEdge: TAlphaColor; const AEdgeRows: Integer;
  const AOuter, AInner, AEdgeMix: TCWSFMXCornerTables; const AOpacity: Single);
var
  X, Y, CX, CY, Corner: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  Fill, Ring, Edge, Px: TCWSFMXPremul;
  O, I, D, R: Single;
begin
  if (AWidth < 2) or (AHeight < 2) then
    Exit;
  if ABitmap = nil then
    ABitmap := TBitmap.Create;
  if (ABitmap.Width <> AWidth) or (ABitmap.Height <> AHeight) then
    ABitmap.SetSize(AWidth, AHeight);
  Fill := Premul(AFill);
  Ring := Premul(ARing);
  Edge := Premul(AEdge);
  if not ABitmap.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to AHeight - 1 do
    begin
      Line := Data.GetScanline(Y);
      CY := Min(Y, AHeight - 1 - Y);
      for X := 0 to AWidth - 1 do
      begin
        CX := Min(X, AWidth - 1 - X);
        if (CX < WinUICornerSize) and (CY < WinUICornerSize) then
        begin
          Corner := Ord(X > AWidth - 1 - X) + 2 * Ord(Y > AHeight - 1 - Y);
          O := AOuter[Corner, CY, CX];
          I := AInner[Corner, CY, CX];
          D := AEdgeMix[Corner, CY, CX];
        end
        else if (Y >= AHeight - AEdgeRows) then
        begin
          // The bottom edge of the elevation border, over the whole width.
          O := 1; I := 0; D := 1;
        end
        else if (CX = 0) or (CY = 0) then
        begin
          O := 1; I := 0; D := 0;
        end
        else
        begin
          O := 1; I := 1; D := 0;
        end;
        R := O - I - D;
        if R < 0 then
          R := 0;
        { The three areas do not overlap (the fill lies inside the border), so
          the premultiplied colors add up. }
        Px.A := Fill.A * I + Ring.A * R + Edge.A * D;
        Px.R := Fill.R * I + Ring.R * R + Edge.R * D;
        Px.G := Fill.G * I + Ring.G * R + Edge.G * D;
        Px.B := Fill.B * I + Ring.B * R + Edge.B * D;
        Line[X] := PremulToColor(Px);
      end;
    end;
  finally
    ABitmap.Unmap(Data);
  end;
  ACanvas.DrawBitmap(ABitmap, TRectF.Create(0, 0, AWidth, AHeight),
    TRectF.Create(AOrigin.X, AOrigin.Y, AOrigin.X + AWidth, AOrigin.Y + AHeight), AOpacity, True);
end;

procedure DrawPixelElevationChrome(const ACanvas: TCanvas; var ABitmap: TBitmap;
  const AOrigin: TPointF; const AWidth, AHeight: Integer;
  const AFill, ARingDefault, ARingSecondary: TAlphaColor;
  const ARingMode: TCWSFMXRingMode; const AFillUnderRing: Boolean; const AOpacity: Single);
var
  X, Y, CX, CY, Corner: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  Fill, RingDef, RingSec, RowRing, Edge, Px: TCWSFMXPremul;
  O, I, Dist, T: Single;
  OnElevationEdge: Boolean;

  // Color of the border pixels: the ring over the fill (accent) or alone (standard).
  function EdgeOf(const ARing: TCWSFMXPremul): TCWSFMXPremul;
  begin
    if ARingMode = crmNone then
      Result := Fill
    else if AFillUnderRing then
    begin
      Result.A := ARing.A + Fill.A * (1 - ARing.A);
      Result.R := ARing.R + Fill.R * (1 - ARing.A);
      Result.G := ARing.G + Fill.G * (1 - ARing.A);
      Result.B := ARing.B + Fill.B * (1 - ARing.A);
    end
    else
      Result := ARing;
  end;

begin
  if (AWidth < 2) or (AHeight < 2) then
    Exit;
  if ABitmap = nil then
    ABitmap := TBitmap.Create;
  if (ABitmap.Width <> AWidth) or (ABitmap.Height <> AHeight) then
    ABitmap.SetSize(AWidth, AHeight);
  Fill := Premul(AFill);
  RingDef := Premul(ARingDefault);
  RingSec := Premul(ARingSecondary);
  if not ABitmap.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to AHeight - 1 do
    begin
      Line := Data.GetScanline(Y);
      // ControlElevationBorderBrush: Secondary up to 1 px from the edge,
      // blending into Default at 3 px (pixel centres).
      case ARingMode of
        crmBottom, crmTop:
          begin
            if ARingMode = crmBottom then
              Dist := AHeight - (Y + 0.5)
            else
              Dist := Y + 0.5;
            T := EnsureRange((Dist - WinUIElevationBorderWidth) /
              (WinUIElevationHeight - WinUIElevationBorderWidth), 0, 1);
            RowRing := PremulLerp(RingSec, RingDef, T);
          end;
        crmFlat:
          RowRing := RingDef;
      else
        FillChar(RowRing, SizeOf(RowRing), 0);
      end;
      CY := Min(Y, AHeight - 1 - Y);
      OnElevationEdge := ((ARingMode = crmBottom) and (Y > AHeight - 1 - Y)) or
        ((ARingMode = crmTop) and (Y <= AHeight - 1 - Y));
      for X := 0 to AWidth - 1 do
      begin
        CX := Min(X, AWidth - 1 - X);
        if (CX < WinUICornerSize) and (CY < WinUICornerSize) then
        begin
          Corner := Ord(X > AWidth - 1 - X) + 2 * Ord(Y > AHeight - 1 - Y);
          if ARingMode = crmNone then
          begin
            O := WinUICornerFill[Corner, CY, CX];
            I := O;
          end
          else
          begin
            O := WinUICornerOuter[Corner, CY, CX];
            I := WinUICornerInner[Corner, CY, CX];
          end;
          if OnElevationEdge then
            Edge := EdgeOf(PremulLerp(RingDef, RingSec,
              WinUICornerSecondary[Ord(X > AWidth - 1 - X), CY, CX]))
          else
            Edge := EdgeOf(RowRing);
        end
        else
        begin
          O := 1;
          if (CX = 0) or (CY = 0) then
            I := 0
          else
            I := 1;
          Edge := EdgeOf(RowRing);
        end;
        Px.A := Fill.A * I + Edge.A * (O - I);
        Px.R := Fill.R * I + Edge.R * (O - I);
        Px.G := Fill.G * I + Edge.G * (O - I);
        Px.B := Fill.B * I + Edge.B * (O - I);
        Line[X] := PremulToColor(Px);
      end;
    end;
  finally
    ABitmap.Unmap(Data);
  end;
  ACanvas.DrawBitmap(ABitmap, TRectF.Create(0, 0, AWidth, AHeight),
    TRectF.Create(AOrigin.X, AOrigin.Y, AOrigin.X + AWidth, AOrigin.Y + AHeight), AOpacity, True);
end;

const
  { Coverage of a corner pixel (CX, CY counted from the corner) by the
    background of a SplitButton, read on WinUI Gallery (checked
    ToggleSplitButton, blue channel: fill and ring are both 255 there). The
    four corners are mirror images. }
  WinUISplitCornerCoverage: array[0..WinUICornerSize - 1, 0..WinUICornerSize - 1] of Single = (
    (0, 0.004, 0.40, 0.78, 1),
    (0.004, 0.93, 1, 1, 1),
    (0.40, 1, 1, 1, 1),
    (0.78, 1, 1, 1, 1),
    (1, 1, 1, 1, 1));

procedure DrawPixelLayeredChrome(const ACanvas: TCanvas; var ABitmap: TBitmap;
  const AOrigin: TPointF; const AWidth, AHeight: Integer;
  const AFill, ARingDefault, ARingSecondary: TAlphaColor;
  const ARingMode: TCWSFMXRingMode; const AOpacity: Single);
var
  X, Y, CX, CY, Corner: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  Fill, RingDef, RingSec, RowRing, Ring, FillPx, RingPx, Px: TCWSFMXPremul;
  FillCov, O, I, Dist, T: Single;
  OnElevationEdge: Boolean;
begin
  if (AWidth < 2) or (AHeight < 2) then
    Exit;
  if ABitmap = nil then
    ABitmap := TBitmap.Create;
  if (ABitmap.Width <> AWidth) or (ABitmap.Height <> AHeight) then
    ABitmap.SetSize(AWidth, AHeight);
  Fill := Premul(AFill);
  RingDef := Premul(ARingDefault);
  RingSec := Premul(ARingSecondary);
  if not ABitmap.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to AHeight - 1 do
    begin
      Line := Data.GetScanline(Y);
      case ARingMode of
        crmBottom, crmTop:
          begin
            if ARingMode = crmBottom then
              Dist := AHeight - (Y + 0.5)
            else
              Dist := Y + 0.5;
            T := EnsureRange((Dist - WinUIElevationBorderWidth) /
              (WinUIElevationHeight - WinUIElevationBorderWidth), 0, 1);
            RowRing := PremulLerp(RingSec, RingDef, T);
          end;
        crmFlat:
          RowRing := RingDef;
      else
        FillChar(RowRing, SizeOf(RowRing), 0);
      end;
      CY := Min(Y, AHeight - 1 - Y);
      OnElevationEdge := ((ARingMode = crmBottom) and (Y > AHeight - 1 - Y)) or
        ((ARingMode = crmTop) and (Y <= AHeight - 1 - Y));
      for X := 0 to AWidth - 1 do
      begin
        CX := Min(X, AWidth - 1 - X);
        Ring := RowRing;
        if (CX < WinUICornerSize) and (CY < WinUICornerSize) then
        begin
          Corner := Ord(X > AWidth - 1 - X) + 2 * Ord(Y > AHeight - 1 - Y);
          FillCov := WinUISplitCornerCoverage[CY, CX];
          O := WinUICornerOuter[Corner, CY, CX];
          I := WinUICornerInner[Corner, CY, CX];
          if OnElevationEdge and (ARingMode in [crmBottom, crmTop]) then
            Ring := PremulLerp(RingDef, RingSec, WinUICornerSecondary[Ord(X > AWidth - 1 - X), CY, CX]);
        end
        else
        begin
          FillCov := 1;
          O := 1;
          if (CX = 0) or (CY = 0) then
            I := 0
          else
            I := 1;
        end;
        if ARingMode = crmNone then
          FillChar(RingPx, SizeOf(RingPx), 0)
        else
        begin
          RingPx.A := Ring.A * (O - I);
          RingPx.R := Ring.R * (O - I);
          RingPx.G := Ring.G * (O - I);
          RingPx.B := Ring.B * (O - I);
        end;
        FillPx.A := Fill.A * FillCov;
        FillPx.R := Fill.R * FillCov;
        FillPx.G := Fill.G * FillCov;
        FillPx.B := Fill.B * FillCov;
        // The border over the background (source over, premultiplied).
        Px.A := RingPx.A + FillPx.A * (1 - RingPx.A);
        Px.R := RingPx.R + FillPx.R * (1 - RingPx.A);
        Px.G := RingPx.G + FillPx.G * (1 - RingPx.A);
        Px.B := RingPx.B + FillPx.B * (1 - RingPx.A);
        Line[X] := PremulToColor(Px);
      end;
    end;
  finally
    ABitmap.Unmap(Data);
  end;
  ACanvas.DrawBitmap(ABitmap, TRectF.Create(0, 0, AWidth, AHeight),
    TRectF.Create(AOrigin.X, AOrigin.Y, AOrigin.X + AWidth, AOrigin.Y + AHeight), AOpacity, True);
end;


procedure DrawWinUIChevronDown(const ACanvas: TCanvas; const ABox: TRectF;
  const AColor: TAlphaColor; const APressed: Boolean; const AOpacity: Single);
var
  X0, Y0, I, J, Rows: Integer;
  Cov: Single;
  Path: TPathData;
  M: TMatrix;
begin
  M := ACanvas.Matrix;
  if (Abs(M.m11 - 1) < 0.001) and (Abs(M.m22 - 1) < 0.001) and (Abs(M.m12) < 0.001) and
    (Abs(M.m21) < 0.001) and (Abs(M.m31 - Round(M.m31)) < 0.001) and
    (Abs(M.m32 - Round(M.m32)) < 0.001) then
  begin
    // 100 %: the measured pixels of the Lottie chevron.
    X0 := Round(ABox.Left) + 2;
    if APressed then
    begin
      Y0 := Round(ABox.Top) + 5;
      Rows := Length(WinUIChevronPressedCoverage);
    end
    else
    begin
      Y0 := Round(ABox.Top) + 3;
      Rows := Length(WinUIChevronCoverage);
    end;
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    for J := 0 to Rows - 1 do
      for I := 0 to WinUIChevronInkWidth - 1 do
      begin
        if APressed then
          Cov := WinUIChevronPressedCoverage[J, I]
        else
          Cov := WinUIChevronCoverage[J, I];
        if Cov > 0 then
          ACanvas.FillRect(TRectF.Create(X0 + I, Y0 + J, X0 + I + 1, Y0 + J + 1), 0, 0, [],
            AOpacity * Cov);
      end;
    Exit;
  end;

  // Other scales: the same chevron as an anti-aliased stroke.
  Path := TPathData.Create;
  try
    Y0 := 0;
    if APressed then
      Y0 := 2;
    Path.MoveTo(TPointF.Create(ABox.Left + 2.5, ABox.Top + 4 + Y0));
    Path.LineTo(TPointF.Create(ABox.Left + 6, ABox.Top + 7.5 + Y0));
    Path.LineTo(TPointF.Create(ABox.Left + 9.5, ABox.Top + 4 + Y0));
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

procedure DrawWinUICaret(const ACanvas: TCanvas; const ABox: TRectF;
  const AColor: TAlphaColor; const AUp: Boolean; const AOpacity: Single;
  const AScale: Single = 1);
var
  X0, Y0, I, J, Row: Integer;
  Cov, Mid, W, H: Single;
  Path: TPathData;
  M: TMatrix;
begin
  M := ACanvas.Matrix;
  if (Abs(AScale - 1) < 0.01) and
    (Abs(M.m11 - 1) < 0.001) and (Abs(M.m22 - 1) < 0.001) and (Abs(M.m12) < 0.001) and
    (Abs(M.m21) < 0.001) and (Abs(M.m31 - Round(M.m31)) < 0.001) and
    (Abs(M.m32 - Round(M.m32)) < 0.001) then
  begin
    // 100 %: the measured pixels of the caret.
    X0 := Round(ABox.Left + (ABox.Width - WinUICaretInkWidth) / 2);
    Y0 := Round(ABox.Top + (ABox.Height - WinUICaretInkHeight) / 2);
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    for J := 0 to WinUICaretInkHeight - 1 do
    begin
      if AUp then
        Row := J
      else
        Row := WinUICaretInkHeight - 1 - J;
      for I := 0 to WinUICaretInkWidth - 1 do
      begin
        Cov := WinUICaretCoverage[Row, I];
        if Cov > 0 then
          ACanvas.FillRect(TRectF.Create(X0 + I, Y0 + J, X0 + I + 1, Y0 + J + 1), 0, 0, [],
            AOpacity * Cov);
      end;
    end;
    Exit;
  end;

  // Other scales: the same caret as an anti-aliased triangle.
  Path := TPathData.Create;
  try
    Mid := ABox.Left + ABox.Width / 2;
    W := WinUICaretInkWidth * AScale;
    H := WinUICaretInkHeight * AScale;
    if AUp then
    begin
      Path.MoveTo(TPointF.Create(Mid, ABox.CenterPoint.Y - H / 2));
      Path.LineTo(TPointF.Create(Mid + W / 2, ABox.CenterPoint.Y + H / 2));
      Path.LineTo(TPointF.Create(Mid - W / 2, ABox.CenterPoint.Y + H / 2));
    end
    else
    begin
      Path.MoveTo(TPointF.Create(Mid, ABox.CenterPoint.Y + H / 2));
      Path.LineTo(TPointF.Create(Mid + W / 2, ABox.CenterPoint.Y - H / 2));
      Path.LineTo(TPointF.Create(Mid - W / 2, ABox.CenterPoint.Y - H / 2));
    end;
    Path.ClosePath;
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    ACanvas.FillPath(Path, AOpacity);
  finally
    Path.Free;
  end;
end;

{ Snapshots }

function CWSFMXSnapshotControl(const AControl: TFmxObject): TBitmap;
var
  Control: TControl;
  S: Single;
begin
  Result := nil;
  if not (AControl is TControl) then
    Exit;
  Control := TControl(AControl);
  if Control.Scene = nil then
    Exit;
  S := Control.Scene.GetSceneScale;
  if S <= 0 then
    S := 1;
  Result := CWSFMXSnapshotControl(AControl, TRect.Create(0, 0, Ceil(Control.Width * S - 0.001),
    Ceil(Control.Height * S - 0.001)));
end;

function CWSFMXSnapshotControl(const AControl: TFmxObject; const ARegion: TRect): TBitmap;
var
  Control: TControl;
  S: Single;
  W, H, MaxSize: Integer;
  M: TMatrix;
  P: TPointF;
begin
  Result := nil;
  if not (AControl is TControl) then
    Exit;
  Control := TControl(AControl);
  if (Control.Scene = nil) or (Control.Width < 1) or (Control.Height < 1) then
    Exit;
  S := Control.Scene.GetSceneScale;
  if S <= 0 then
    S := 1;
  W := ARegion.Width;
  H := ARegion.Height;
  MaxSize := TCanvasManager.DefaultCanvas.GetAttribute(TCanvasAttribute.MaxBitmapSize);
  if (W < 1) or (H < 1) or ((MaxSize > 0) and ((W > MaxSize) or (H > MaxSize))) then
    Exit;
  { PaintTo places the control at the position given, under the parent
    given. The parent stays the real one, and the position cancels the
    absolute offset of the parent, so the absolute matrix of the control is
    the identity while it paints into the bitmap. }
  P := TPointF.Zero;
  if Control.ParentControl <> nil then
  begin
    M := Control.ParentControl.AbsoluteMatrix;
    if not (SameValue(M.m11, 1, 1E-5) and SameValue(M.m22, 1, 1E-5) and IsZero(M.m12, 1E-5) and
      IsZero(M.m21, 1E-5)) then
      Exit;
    P := TPointF.Create(-M.m31, -M.m32);
  end;
  P := P - TPointF.Create(ARegion.Left / S, ARegion.Top / S);
  { Rounded clips (TCWSFMXRoundedClip) keep one Direct2D layer as large as
    their render target. Painted into the bitmap with that layer they would
    make one for the bitmap (a new 4K surface per clip: 125 ms for the demo
    shell content) and drop the one of the window, which the next window
    paint makes again (as long). Turned off they clipped with a rectangle, and
    the frames of an animation showed square corners (a card with ClipContent
    whose children fill it). In an offscreen paint each clip pushes a layer
    of its own, as small as what it clips, and keeps the one of the window:
    the bitmap is rounded exactly as the window paints it. }
  Result := TBitmap.Create(W, H);
  try
    Result.BitmapScale := S;
    if Result.Canvas.BeginScene then
    try
      BeginOffscreenPaint;
      try
        Result.Canvas.Clear(TAlphaColors.Null);
        Control.PaintTo(Result.Canvas, TRectF.Create(P.X, P.Y, P.X + Control.Width, P.Y + Control.Height),
          Control.Parent);
      finally
        EndOffscreenPaint;
      end;
    finally
      Result.Canvas.EndScene;
    end
    else
      FreeAndNil(Result);
  except
    FreeAndNil(Result);
    raise;
  end;
end;

procedure CWSFMXDrawSnapshot(const ACanvas: TCanvas; const ASnapshot: TBitmap;
  const ATopLeft: TPointF; const AOpacity: Single);
var
  M: TMatrix;
  S, BS: Single;
  AbsPt, Snapped, TL: TPointF;
  Exact: Boolean;
begin
  if (ASnapshot = nil) or ASnapshot.IsEmpty or (AOpacity <= 0) then
    Exit;
  BS := ASnapshot.BitmapScale;
  if BS <= 0 then
    BS := 1;
  S := ACanvas.Scale;
  M := ACanvas.Matrix;
  TL := ATopLeft;
  // A canvas matrix that only moves: the corner on a whole device pixel.
  Exact := SameValue(M.m11, 1, 1E-5) and SameValue(M.m22, 1, 1E-5) and IsZero(M.m12, 1E-5) and
    IsZero(M.m21, 1E-5) and (S > 0);
  if Exact then
  begin
    AbsPt := TPointF.Create(TL.X + M.m31, TL.Y + M.m32);
    Snapped := TPointF.Create(Round(AbsPt.X * S) / S, Round(AbsPt.Y * S) / S);
    TL := TL + (Snapped - AbsPt);
  end;
  // Nearest neighbour only when bitmap and canvas pixels match one to one.
  ACanvas.DrawBitmap(ASnapshot, TRectF.Create(0, 0, ASnapshot.Width, ASnapshot.Height),
    TRectF.Create(TL.X, TL.Y, TL.X + ASnapshot.Width / BS, TL.Y + ASnapshot.Height / BS), AOpacity,
    Exact and SameValue(S, BS, 1E-4));
end;

{$IFDEF MSWINDOWS}
initialization
  // WH_GETMESSAGE of the main thread (the thread of the forms).
  GInputHook := WinSetWindowsHookEx(3, InputHookProc, 0, WinGetCurrentThreadId);

finalization
  if GInputHook <> 0 then
    WinUnhookWindowsHookEx(GInputHook);
  GInputHook := 0;
{$ENDIF}

end.
