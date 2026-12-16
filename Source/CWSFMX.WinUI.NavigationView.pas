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

unit CWSFMX.WinUI.NavigationView;

{ TCWSFMXNavigationView - the WinUI 3 NavigationView (as in WinUI 3 Gallery).

  A navigation pane with items, sub items, separators and section headers,
  footer items and the Settings item, a pane toggle (hamburger) and a back
  button, a pane title, a search box and a content area with an optional
  header. Controls dropped on it go to the content area.

  Display modes (PaneDisplayMode), from microsoft-ui-xaml NavigationView:
  - Left (Expanded): the open pane pushes the content; closed it is a 48 dp
    strip of icons.
  - LeftCompact: a 48 dp strip; the open pane overlays the content and closes
    on a click outside (light dismiss), on Escape and after choosing an item.
  - LeftMinimal: no pane while closed, only the floating buttons; the open
    pane slides in over the content.
  - Top: a horizontal bar above the content; items that do not fit go to the
    "More" menu; sub items open in a flyout.
  - Auto: Expanded from 1008 dp, Minimal below 641 dp, Compact in between
    (width of the control).

  Animations follow the WinUI templates: pane reveal 350 ms / 120 ms
  (cubic-bezier 0.1,0.9,0.2,1), push 200 ms (0,0.35,0.15,1), the selection
  indicator stretches inside the old item toward the new one (200 ms), then
  shrinks into place from the facing edge of the new item (400 ms; 600 ms in
  all, as in WinUI) - each pill stays in its own item as in WinUI, with no
  still moments, the chevron rotates 180 degrees.

  Colors come from the palette of TCWSFMXFormWinUI (WinUI theme tokens).
  Everything is drawn with the FMX canvas (no Skia).

  USAGE

  Drop the control from the CWStudio_Menus palette page and align it to the
  client area. Double click it (or "Edit Items...") to fill MenuItems and
  FooterMenuItems in the items editor; every item has Kind (nikItem,
  nikSeparator, nikHeader), Text, Glyph or ImageIndex and its own Items for
  sub items. Controls you drop on the view land in its content area.

    Nav.PaneDisplayMode := npdAuto;      // npdLeft, npdLeftCompact,
                                         // npdLeftMinimal, npdTop
    Nav.PaneTitle := 'My app';
    Nav.Header := 'Home';
    Nav.Images := ImageList1;            // for items with ImageIndex
    Nav.OnSelectionChanged := NavSelectionChanged;

  In the handler read SelectedItem (its Tag or TagString tells which page to
  show); SelectedItem can also be set from code. The Settings item and the
  search box are switched on by their own properties in the Object Inspector,
  as are the back button and the pane toggle. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.ImgList, FMX.Edit,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.ScrollBox, CWSFMX.WinUI.Icon, CWSFMX.WinUI.RoundedClip, CWSFMX.WinUI.Animator;

const
  // NavigationView_themeresources.xaml / NavigationView.xaml
  WinUINavItemHeight = 40;          // LayoutRoot 36 + margin 4,2
  WinUINavItemInsetX = 4;
  WinUINavItemInsetY = 2;
  WinUINavItemRadius = WinUIControlCornerRadius;           // ControlCornerRadius
  WinUINavContentCornerRadius = 8;                         // NavigationViewContentGridCornerRadius 8,0,0,0
  WinUINavIconColumn = 40;          // SmallerIconWidth
  WinUINavIconSize = 16;
  WinUINavFontSize = WinUIControlFontSize;
  WinUINavIndent = 31;              // c_itemIndentation
  WinUINavChevronBox = 40;
  WinUINavSeparatorHeight = 8;      // 1 + margin 0,3,0,4
  WinUINavHeaderHeight = 40;
  WinUINavPillLength = 16;
  WinUINavPillThickness = 3;
  WinUINavTopBarHeight = 48;
  WinUINavOverflowItemHeight = 36;
  WinUINavOpenPaneLength = 320;
  WinUINavCompactPaneLength = 48;
  WinUINavCompactThreshold = 641;
  WinUINavExpandedThreshold = 1008;

  WinUINavGlyphMenu = #$E700;
  WinUINavGlyphBack = #$E72B;
  WinUINavGlyphSearch = #$E721;
  WinUINavGlyphSettings = #$E713;
  WinUINavGlyphChevron = #$E70D;
  WinUINavGlyphMore = #$E712;

type
  TCWSFMXNavigationView = class;
  TCWSFMXNavItem = class;

  TCWSFMXNavItemKind = (nikItem, nikSeparator, nikHeader);

  /// <summary>PaneDisplayMode of WinUI NavigationView.</summary>
  TCWSFMXNavPaneDisplayMode = (npdAuto, npdLeft, npdLeftCompact, npdLeftMinimal, npdTop);

  /// <summary>Resolved layout (WinUI DisplayMode, plus Top).</summary>
  TCWSFMXNavDisplayMode = (ndmMinimal, ndmCompact, ndmExpanded, ndmTop);

  /// <summary>Look of the pane: WinUI NavigationView, or the rail of the
  /// Microsoft Store app (icon above the label, 72 dp wide, never opens).</summary>
  TCWSFMXNavPaneStyle = (npsWinUI, npsStore);

  TCWSFMXNavItemEvent = procedure(Sender: TObject; AItem: TCWSFMXNavItem) of object;
  TCWSFMXNavCancelEvent = procedure(Sender: TObject; var ACancel: Boolean) of object;
  TCWSFMXNavTextEvent = procedure(Sender: TObject; const AText: string) of object;

  /// <summary>Items of a navigation view or the sub items of an item.</summary>
  TCWSFMXNavItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TCWSFMXNavItem;
  protected
    procedure Update(Item: TCollectionItem); override;
    procedure Notify(Item: TCollectionItem; Action: TCollectionNotification); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TCWSFMXNavItem;
    function AddItem(const AText: string; const AGlyph: string = ''): TCWSFMXNavItem;
    function AddSeparator: TCWSFMXNavItem;
    function AddHeader(const AText: string): TCWSFMXNavItem;
    function NavigationView: TCWSFMXNavigationView;
    /// <summary>The item that owns this list (nil for MenuItems / FooterMenuItems).</summary>
    function ParentItem: TCWSFMXNavItem;
    function VisibleCount: Integer;
    property Items[Index: Integer]: TCWSFMXNavItem read GetItem; default;
  end;

  /// <summary>An item, a separator or a section header of the navigation view
  /// (NavigationViewItem, NavigationViewItemSeparator, NavigationViewItemHeader).</summary>
  TCWSFMXNavItem = class(TCollectionItem)
  private
    FKind: TCWSFMXNavItemKind;
    FText: string;
    FIcon: TCWSFMXIcon;
    FSelectedIcon: TCWSFMXIcon;
    FShowBadge: Boolean;
    FImageIndex: TImageIndex;
    FEnabled: Boolean;
    FVisible: Boolean;
    FSelectable: Boolean;
    FExpanded: Boolean;
    FHint: string;
    FTag: NativeInt;
    FTagString: string;
    FPageClass: string;
    FItems: TCWSFMXNavItems;
    FOnClick: TNotifyEvent;
    [Weak] FView: TCWSFMXNavigationView; // only the Settings item (no collection)
    { Runtime }
    FChevron: Single;         // 0 = collapsed (down), 1 = expanded (up)
    FChevronFrom: Single;
    FChevronStart: Double;
    FChevronAnimating: Boolean;
    FForceCollapsed: Boolean; // collapsed when the pane closed to compact
    procedure SetKind(const Value: TCWSFMXNavItemKind);
    procedure SetText(const Value: string);
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetSelectedIcon(const Value: TCWSFMXIcon);
    procedure SetShowBadge(const Value: Boolean);
    procedure IconChanged(Sender: TObject);
    function GetGlyph: string;
    procedure SetGlyph(const Value: string);
    function GetGlyphFontFamily: string;
    procedure SetGlyphFontFamily(const Value: string);
    procedure SetImageIndex(const Value: TImageIndex);
    procedure SetEnabled(const Value: Boolean);
    procedure SetVisible(const Value: Boolean);
    procedure SetSelectable(const Value: Boolean);
    procedure SetExpanded(const Value: Boolean);
    procedure SetItems(const Value: TCWSFMXNavItems);
    function GetIsSelected: Boolean;
    procedure SetIsSelected(const Value: Boolean);
    function IsItemsStored: Boolean;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    function NavigationView: TCWSFMXNavigationView;
    function ParentItem: TCWSFMXNavItem;
    /// <summary>0 for MenuItems / FooterMenuItems, 1 for their sub items, ...</summary>
    function Level: Integer;
    /// <summary>True when the item has visible sub items.</summary>
    function HasChildren: Boolean;
    function HasIcon: Boolean;
    /// <summary>Icon.FontFamily, or the icon font of WinUI when it is empty.</summary>
    function GlyphFamily: string;
    function IsSettings: Boolean;
    function IsFooter: Boolean;
    /// <summary>A descendant is the selected item (WinUI IsChildSelected).</summary>
    function IsChildSelected: Boolean;
    function IsAncestorOf(const AItem: TCWSFMXNavItem): Boolean;
    /// <summary>Enabled and all ancestors enabled.</summary>
    function IsEffectivelyEnabled: Boolean;
  published
    property Kind: TCWSFMXNavItemKind read FKind write SetKind default nikItem;
    property Text: string read FText write SetText;
    /// <summary>Icon, drawn in the text color: a character of an icon font
    /// (Segoe Fluent Icons unless Icon.FontFamily names another one, e.g.
    /// #$E80F Home) or a vector path imported from SVG.</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>PaneStyle npsStore: the icon of the selected item (e.g. the
    /// filled variant, #$EA8A for Home); empty = Icon.</summary>
    property SelectedIcon: TCWSFMXIcon read FSelectedIcon write SetSelectedIcon;
    /// <summary>PaneStyle npsStore: an accent dot at the top right of the
    /// icon (Microsoft Store: updates available).</summary>
    property ShowBadge: Boolean read FShowBadge write SetShowBadge default False;
    /// <summary>Icon.Glyph; kept for forms and code written before Icon.</summary>
    property Glyph: string read GetGlyph write SetGlyph stored False;
    /// <summary>Icon.FontFamily; kept for forms and code written before Icon.</summary>
    property GlyphFontFamily: string read GetGlyphFontFamily write SetGlyphFontFamily stored False;
    /// <summary>Picture from the Images of the view; shown when Icon is empty.</summary>
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex default -1;
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    property Visible: Boolean read FVisible write SetVisible default True;
    /// <summary>WinUI SelectsOnInvoked: False = clicking only expands / raises
    /// OnItemInvoked (Gallery group items).</summary>
    property Selectable: Boolean read FSelectable write SetSelectable default True;
    /// <summary>Sub items shown (WinUI IsExpanded).</summary>
    property Expanded: Boolean read FExpanded write SetExpanded default False;
    property IsSelected: Boolean read GetIsSelected write SetIsSelected default False;
    property Hint: string read FHint write FHint;
    property Tag: NativeInt read FTag write FTag default 0;
    property TagString: string read FTagString write FTagString;
    /// <summary>Class name of the page form (e.g. 'TPageHome') that a
    /// TCWSFMXFrame linked to the view shows when the item is selected.
    /// Empty = the frame does nothing for this item.</summary>
    property PageClass: string read FPageClass write FPageClass;
    /// <summary>Sub items (WinUI MenuItems of NavigationViewItem).</summary>
    property Items: TCWSFMXNavItems read FItems write SetItems stored IsItemsStored;
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
  end;

  TCWSFMXNavRow = record
    Item: TCWSFMXNavItem;
    Depth: Integer;
    Top: Single;
    Height: Single;
  end;

  TCWSFMXNavListKind = (nlkMenu, nlkFooter, nlkFlyout, nlkOverflow);

  /// <summary>Base of the internal parts (not streamed).</summary>
  TCWSFMXNavPart = class(TControl)
  private
    [Weak] FView: TCWSFMXNavigationView;
  public
    constructor CreatePart(const AView: TCWSFMXNavigationView; const AParent: TFmxObject);
    property View: TCWSFMXNavigationView read FView;
  end;

  /// <summary>Vertical list of items (pane menu / footer, flyout, More menu).</summary>
  TCWSFMXNavList = class(TCWSFMXNavPart)
  private
    FKind: TCWSFMXNavListKind;
    FRoots: TArray<TCWSFMXNavItem>;
    FRows: TArray<TCWSFMXNavRow>;
    FCompact: Boolean;
    FHover: Integer;
    FHoverChevron: Boolean;
    FPressed: Integer;
    FPressedChevron: Boolean;
    FContentHeight: Single;
    procedure AddRows(const AItems: TArray<TCWSFMXNavItem>; const ADepth: Integer; var Y: Single);
    function RowItemHeight: Single;
    /// <summary>Pane list of the Store style (rail items).</summary>
    function IsRail: Boolean;
    procedure PaintRailRow(const ACanvas: TCanvas; const ARow: Integer; const APalette: TCWSFMXPalette);
    function ChevronHit(const ARow: Integer; const X: Single): Boolean;
    procedure SetHover(const ARow: Integer; const AChevron: Boolean);
    procedure PaintRow(const ACanvas: TCanvas; const ARow: Integer; const APalette: TCWSFMXPalette);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseLeave; override;
  public
    constructor CreateList(const AView: TCWSFMXNavigationView; const AParent: TFmxObject;
      const AKind: TCWSFMXNavListKind);
    /// <summary>Rebuilds the rows from the items; returns the content height.</summary>
    function Rebuild: Single;
    function RowOf(const AItem: TCWSFMXNavItem): Integer;
    function RowAt(const Y: Single): Integer;
    /// <summary>Hover rectangle of a row (local coordinates).</summary>
    function RowRect(const ARow: Integer): TRectF;
    /// <summary>Width the rows need (flyout sizing).</summary>
    function DesiredWidth: Single;
    property Kind: TCWSFMXNavListKind read FKind;
    property Rows: TArray<TCWSFMXNavRow> read FRows;
    property Roots: TArray<TCWSFMXNavItem> read FRoots write FRoots;
    property Compact: Boolean read FCompact write FCompact;
    property ContentHeight: Single read FContentHeight;
  end;

  /// <summary>Pane toggle / back / search button.</summary>
  TCWSFMXNavButton = class(TCWSFMXNavPart)
  private
    FGlyph: string;
    FTitle: string;
    FInset: TRectF;
    FHover: Boolean;
    FPressed: Boolean;
    FOnClick: TNotifyEvent;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure EnabledChanged; override;
  public
    property Glyph: string read FGlyph write FGlyph;
    property Title: string read FTitle write FTitle;
    property Inset: TRectF read FInset write FInset;
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
  end;

  /// <summary>The search text box (WinUI AutoSuggestBox look).</summary>
  TCWSFMXNavSearchEdit = class(TEdit)
  private
    [Weak] FView: TCWSFMXNavigationView;
  protected
    function GetStyleObject(const Clone: Boolean): TFmxObject; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  end;

  TCWSFMXNavSearchBox = class(TCWSFMXNavPart)
  private
    FEdit: TCWSFMXNavSearchEdit;
    FHover: Boolean;
    FQueryHover: Boolean;
    function QueryRect: TRectF;
    procedure EditChangeTracking(Sender: TObject);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    constructor CreateBox(const AView: TCWSFMXNavigationView; const AParent: TFmxObject);
    procedure Restyle;
    property Edit: TCWSFMXNavSearchEdit read FEdit;
  end;

  /// <summary>The left pane: background, search, menu and footer lists.</summary>
  TCWSFMXNavPane = class(TCWSFMXNavPart)
  protected
    procedure Paint; override;
  end;

  /// <summary>Shadow of the overlaying pane (under the pane, not clipped).</summary>
  TCWSFMXNavShadow = class(TCWSFMXNavPart)
  private
    FShadow: TCWSFMXBoxShadow;
  protected
    procedure Paint; override;
  public
    destructor Destroy; override;
  end;

  TCWSFMXNavTopPart = (ntpItem, ntpMore, ntpFooter);

  TCWSFMXNavTopEntry = record
    Item: TCWSFMXNavItem;
    Part: TCWSFMXNavTopPart;
    Rect: TRectF;        // hover rectangle
    IconOnly: Boolean;
  end;

  /// <summary>The bar of the Top display mode.</summary>
  TCWSFMXNavTopBar = class(TCWSFMXNavPart)
  private
    FEntries: TArray<TCWSFMXNavTopEntry>;
    FOverflow: TArray<TCWSFMXNavItem>;
    FHover: Integer;
    FPressed: Integer;
    FTitleRect: TRectF;
    function EntryAt(const X, Y: Single): Integer;
    function ItemWidth(const AItem: TCWSFMXNavItem; const AIconOnly: Boolean): Single;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseLeave; override;
  public
    procedure LayoutBar;
    function EntryOf(const AItem: TCWSFMXNavItem): Integer;
    function MoreEntry: Integer;
    property Entries: TArray<TCWSFMXNavTopEntry> read FEntries;
    property Overflow: TArray<TCWSFMXNavItem> read FOverflow;
  end;

  /// <summary>Popup list of sub items (compact pane, Top mode) or of the
  /// items that did not fit the Top bar ("More").</summary>
  TCWSFMXNavFlyout = class(TCWSFMXNavPart)
  private
    FShadow: TCWSFMXBoxShadow;
    FScroll: TCWSFMXScrollBox;
    FList: TCWSFMXNavList;
  protected
    procedure Paint; override;
    /// <summary>Includes the shadow (drawn outside the bounds) in the repaint area.</summary>
    function DoGetUpdateRect: TRectF; override;
  public
    constructor CreateFlyout(const AView: TCWSFMXNavigationView; const AParent: TFmxObject);
    destructor Destroy; override;
    property List: TCWSFMXNavList read FList;
  end;

  /// <summary>Transparent layer for light dismiss.</summary>
  TCWSFMXNavDismissLayer = class(TCWSFMXNavPart)
  private
    FDown: Boolean;
  protected
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
  end;

  /// <summary>Draws the selection indicator ("pill") above the lists.</summary>
  TCWSFMXNavIndicator = class(TCWSFMXNavPart)
  protected
    procedure Paint; override;
  end;

  /// <summary>Content area: controls dropped on the navigation view go here.</summary>
  TCWSFMXNavContent = class(TContent)
  private
    FCornerRadius: Single;
    FClip: TCWSFMXRoundedClip;
    { Bitmap of the content while an inline (Expanded) pane moves: drawn at
      FShotX (local), clipped to FShotClip, instead of painting the controls. }
    FShot: TBitmap;
    FShotX: Single;
    FShotClip: TRectF;
    procedure SetCornerRadius(const Value: Single);
    procedure FreeShot;
  protected
    procedure PaintChildren; override;
  public
    destructor Destroy; override;
    /// <summary>Radius of the top-left corner the children are clipped to
    /// (the inner edge of the rounded ContentGrid); 0 = rectangular.</summary>
    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
  end;

  TCWSFMXNavPillAnim = (npaNone, npaStretch, npaSwap);

  /// <summary>Implemented by a component that follows a navigation view
  /// (TCWSFMXFrame). Register it with AddNavigationListener. The view calls
  /// it before raising its own events.</summary>
  ICWSFMXNavigationListener = interface
    ['{6B1E2F0A-5C2D-4E8B-9A41-3D7C0B9E2F51}']
    procedure NavSelectionChanged(const AView: TCWSFMXNavigationView; const AItem: TCWSFMXNavItem);
    /// <summary>The back button was clicked. True = handled, and
    /// OnBackRequested is not raised.</summary>
    function NavBackRequested(const AView: TCWSFMXNavigationView): Boolean;
    /// <summary>AItem (and its sub items) is about to be removed.</summary>
    procedure NavItemRemoving(const AView: TCWSFMXNavigationView; const AItem: TCWSFMXNavItem);
  end;

  /// <summary>WinUI 3 NavigationView.</summary>
  TCWSFMXNavigationView = class(TControl, ICWSFMXPaletteClient)
  private
    FMenuItems: TCWSFMXNavItems;
    FFooterMenuItems: TCWSFMXNavItems;
    FSettingsItem: TCWSFMXNavItem;
    FImages: TCustomImageList;
    FSelected: TCWSFMXNavItem;
    FFocused: TCWSFMXNavItem;
    FKeyboardFocus: Boolean;
    // Keyboard focus kept while the form is inactive (DoDeactivate/DoActivate).
    FActivationKeyboardFocus: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    // The focus comes from the pointer (MouseDown of the view or its lists).
    FPointerFocus: Boolean;
    // Back button or pane toggle that has the keyboard focus (nil = an item).
    FFocusPart: TCWSFMXNavButton;
    FPaneDisplayMode: TCWSFMXNavPaneDisplayMode;
    FPaneStyle: TCWSFMXNavPaneStyle;
    FDisplayMode: TCWSFMXNavDisplayMode;
    FDisplayModeKnown: Boolean;
    FOpenPaneLength: Single;
    FCompactPaneLength: Single;
    FCompactThreshold: Single;
    FExpandedThreshold: Single;
    FShowPane: Boolean;
    FShowPaneToggleButton: Boolean;
    FShowBackButton: Boolean;
    FBackEnabled: Boolean;
    FShowSettings: Boolean;
    FShowSearchBox: Boolean;
    FShowFooterSeparator: Boolean;
    FShowContentBackground: Boolean;
    FAlwaysShowHeader: Boolean;
    FAnimations: Boolean;
    FPaneTitle: string;
    FHeader: string;
    FSearchPlaceholder: string;
    FSettingsText: string;
    { Pane state }
    FPaneOpen: Boolean;          // IsPaneOpen (target)
    FPaneProgress: Single;       // 0 closed .. 1 open (eased value is computed)
    FPaneFrom: Single;
    { Clock of the pane animation (NowMs). FPaneStart = 0: the
      animation waits for its first painted frame (FPaneRequested = time of
      the request). }
    FPaneStart: Double;
    FPaneRequested: Double;
    FPaneMoved: Boolean;         // a frame past the start position was applied
    FPaneDirty: TRectF;          // area moved by the last applied pane frame
    FPaneDirtyValid: Boolean;
    FPaneDuration: Integer;
    FPaneInline: Boolean;        // inline easing (Expanded)
    FPaneAnimating: Boolean;
    FPaneFull: Boolean;          // ListSizeFull
    FWasForceClosed: Boolean;
    FHeaderFadeStart: Double;
    { Parts }
    FCreatingParts: Boolean;
    FContent: TCWSFMXNavContent;
    FDismiss: TCWSFMXNavDismissLayer;
    FPane: TCWSFMXNavPane;
    FShadow: TCWSFMXNavShadow;
    FMenuScroll: TCWSFMXScrollBox;
    FMenuList: TCWSFMXNavList;
    FFooterScroll: TCWSFMXScrollBox;
    FFooterList: TCWSFMXNavList;
    FSearch: TCWSFMXNavSearchBox;
    FSearchButton: TCWSFMXNavButton;
    FTopBar: TCWSFMXNavTopBar;
    FBackButton: TCWSFMXNavButton;
    FToggleButton: TCWSFMXNavButton;
    FIndicator: TCWSFMXNavIndicator;
    FFlyout: TCWSFMXNavFlyout;
    FFlyoutItem: TCWSFMXNavItem;  // nil + visible flyout = More menu
    FListSeparatorY: Single;
    FTimer: TCWSFMXAnimationTimer;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FLayingOut: Boolean;
    FUpdating: Integer;
    FPendingSelected: TCWSFMXNavItem;
    { Selection indicator }
    FPillItem: TCWSFMXNavItem;
    FPillLast: TRectF;
    FPillLastClip: TRectF;
    FPillFromClip: TRectF;
    { Item rects of the last drawn / animated-from pill: each pill is clipped
      to its own item, as the indicator of a NavigationViewItem in WinUI. }
    FPillLastItem: TRectF;
    FPillFromItem: TRectF;
    FPillLastValid: Boolean;
    FPillFrom: TRectF;
    FPillAnim: TCWSFMXNavPillAnim;
    FPillStart: Double;
    { Time of the last drawn pill frame: a frame that comes late (the UI
      thread was busy, e.g. building the newly selected page) moves
      FPillStart on, so no part of the animation is skipped. }
    FPillFrameMs: Double;
    FPillVertical: Boolean;
    { Events }
    FOnItemInvoked: TCWSFMXNavItemEvent;
    FOnSelectionChanged: TCWSFMXNavItemEvent;
    FListeners: TList<TComponent>;
    FOnItemExpanding: TCWSFMXNavItemEvent;
    FOnItemCollapsed: TCWSFMXNavItemEvent;
    FOnBackRequested: TNotifyEvent;
    FOnPaneOpening: TNotifyEvent;
    FOnPaneOpened: TNotifyEvent;
    FOnPaneClosing: TCWSFMXNavCancelEvent;
    FOnPaneClosed: TNotifyEvent;
    FOnDisplayModeChanged: TNotifyEvent;
    FOnSearchTextChanged: TCWSFMXNavTextEvent;
    FOnSearchSubmitted: TCWSFMXNavTextEvent;
    procedure CreateParts;
    function IsOpenPaneLengthStored: Boolean;
    function IsCompactPaneLengthStored: Boolean;
    function IsCompactThresholdStored: Boolean;
    function IsExpandedThresholdStored: Boolean;
    function IsSearchPlaceholderStored: Boolean;
    function IsSettingsTextStored: Boolean;
    procedure SetMenuItems(const Value: TCWSFMXNavItems);
    procedure SetFooterMenuItems(const Value: TCWSFMXNavItems);
    procedure SetImages(const Value: TCustomImageList);
    procedure SetPaneDisplayMode(const Value: TCWSFMXNavPaneDisplayMode);
    procedure SetPaneStyle(const Value: TCWSFMXNavPaneStyle);
    procedure SetOpenPaneLength(const Value: Single);
    procedure SetCompactPaneLength(const Value: Single);
    procedure SetCompactThreshold(const Value: Single);
    procedure SetExpandedThreshold(const Value: Single);
    procedure SetBoolProp(const AIndex: Integer; const Value: Boolean);
    function GetBoolProp(const AIndex: Integer): Boolean;
    /// <summary>Skips AutoHideScrollBar in forms saved before the option was removed.</summary>
    procedure ReadAutoHide(Reader: TReader);
    procedure SetPaneTitle(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetSearchPlaceholder(const Value: string);
    procedure SetSettingsText(const Value: string);
    procedure SetPaneOpen(const Value: Boolean);
    procedure SetSelectedItem(const Value: TCWSFMXNavItem);
    function GetSearchText: string;
    procedure SetSearchText(const Value: string);
    function GetIsSettingsSelected: Boolean;
    function GetPalette: TCWSFMXPalette;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
    { Layout }
    function ResolveDisplayMode: TCWSFMXNavDisplayMode;
    procedure UpdateDisplayMode(const AInitial: Boolean);
    function EffectiveOpenLength: Single;
    function PaneEased: Single;
    function IsOverlayMode: Boolean;
    function ShowHeaderNow: Boolean;
    function ContentRect: TRectF;
    /// <summary>Bounds of FContent for the content rectangle ACR.</summary>
    function ContentBounds(const ACR: TRectF): TRectF;
    function HeaderHeight: Single;
    /// <summary>AFrame = a frame of the pane animation: only the geometry that
    /// moves (pane, shadow, content position, toggle width), no relayout of
    /// the lists and no repaints (the caller invalidates once).</summary>
    procedure LayoutParts(const AFrame: Boolean = False);
    procedure LayoutPane(const AFullWidth: Single);
    /// <summary>Applies the pane position of the animation clock.</summary>
    procedure ApplyPaneFrame;
    /// <summary>One invalidation for a frame of the pane animation: the whole
    /// form when the view covers most of it (a Direct2D partial repaint costs
    /// more than a full one), otherwise the view.</summary>
    procedure InvalidatePaneFrame;
    /// <summary>What a frame of the pane animation moves in an overlay mode:
    /// the pane, its shadow and the buttons (local coordinates).</summary>
    function PaneFrameRect: TRectF;
    /// <summary>Inline (Expanded) pane animation: lays the content out once at
    /// its final bounds and takes its bitmap, which the frames slide.</summary>
    procedure BeginContentShot;
    procedure RebuildLists;
    procedure ScrollChanged(Sender: TObject; const OldViewportPosition,
      NewViewportPosition: TPointF; const ContentSizeChanged: Boolean);
    { Pane }
    procedure StartPaneAnimation(const AOpen: Boolean);
    procedure SetPaneState(const AOpen, AAnimate: Boolean);
    procedure ForceCollapseTopLevel;
    procedure RestoreTopLevel;
    procedure ToggleClick(Sender: TObject);
    procedure BackClick(Sender: TObject);
    procedure SearchButtonClick(Sender: TObject);
    procedure FocusSearch;
    { Flyout }
    procedure OpenFlyout(const AItem: TCWSFMXNavItem; const AAnchor: TRectF; const ABelow: Boolean);
    procedure OpenOverflow;
    procedure UpdateDismissLayer;
    { Indicator }
    function DisplayedItem(const AItem: TCWSFMXNavItem): TCWSFMXNavItem;
    function FindItemRect(const AItem: TCWSFMXNavItem; out ARect, AClip: TRectF;
      out AVertical, AOverflowStyle: Boolean): Boolean;
    function PillRectFor(const AItemRect: TRectF; const AVertical, AOverflowStyle: Boolean): TRectF;
    procedure UpdatePill(const AAnimate: Boolean = True);
    procedure PaintPill(const ACanvas: TCanvas);
    /// <summary>Invalidates what a frame of the pill animation changes: the
    /// pill and the items it moves between, not the whole indicator.</summary>
    procedure InvalidatePill;
    { Animation clock }
    procedure TimerTick(Sender: TObject);
    procedure UpdateTimer;
    function Animating: Boolean;
    function CanAnimate: Boolean;
    { Items }
    procedure ItemsChanged;
    procedure ItemRemoving(const AItem: TCWSFMXNavItem);
    procedure ChangeExpanded(const AItem: TCWSFMXNavItem; const AExpanded: Boolean);
    procedure DrawItemIcon(const ACanvas: TCanvas; const AItem: TCWSFMXNavItem;
      const ACenter: TPointF; const AColor: TAlphaColor; const AOpacity: Single;
      const ASize: Single = WinUINavIconSize; const ASelected: Boolean = False);
    /// <summary>Width of the closed pane: CompactPaneLength, or the 72 dp
    /// rail of the Store style.</summary>
    function RailLength: Single;
    function DisplayedRows: TArray<TCWSFMXNavItem>;
    procedure MoveFocus(const ADelta: Integer);
    /// <summary>The back button and the pane toggle that take the keyboard
    /// focus now (shown and enabled), in WinUI tab order.</summary>
    function FocusParts: TArray<TCWSFMXNavButton>;
    function FocusPartIndex: Integer;
    procedure FocusPart(const APart: TCWSFMXNavButton);
    /// <summary>Tab inside the view: back button, pane toggle, items. True =
    /// the focus moved inside the view.</summary>
    function TabInside(const AForward: Boolean): Boolean;
    procedure FocusEdge(const ALast: Boolean);
    /// <summary>Scrolls the list that shows the focused item (pane menu, footer
    /// or flyout) so the item is fully visible, as the WinUI ListView does for
    /// keyboard focus.</summary>
    procedure ScrollFocusedIntoView;
    procedure RepaintAll;
    function ListenerSnapshot: TArray<ICWSFMXNavigationListener>;
    procedure NotifySelectionListeners;
  protected
    procedure DefineProperties(Filer: TFiler); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure DoAddObject(const AObject: TFmxObject); override;
    procedure Loaded; override;
    procedure Paint; override;
    procedure AfterPaint; override;
    procedure Resize; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure EnabledChanged; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
  public
    /// <summary>The tab list of the content area, as TCustomScrollBox does. The
    /// controls of the pages are children of the internal content part, which
    /// is not stored, so FMX leaves it out of the tab order and Tab would never
    /// leave the view. With this, Tab goes from the view (its items) into the
    /// content and on to the next control of the form.</summary>
    function GetTabList: ITabList; override;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BeginUpdate; override;
    procedure EndUpdate; override;
    procedure OpenPane;
    /// <summary>Closes the pane (ALightly = light dismiss: OnPaneClosing can cancel it).</summary>
    procedure ClosePane(const ALightly: Boolean = False);
    procedure CloseFlyout;
    /// <summary>Invokes an item as a click would (selects, expands, closes an
    /// overlay pane). AChevron = the click hit the chevron (only expands).</summary>
    procedure InvokeItem(const AItem: TCWSFMXNavItem; const AChevron: Boolean = False);
    /// <summary>Adds a component that implements ICWSFMXNavigationListener.
    /// TCWSFMXFrame adds itself when its NavigationView is set.</summary>
    procedure AddNavigationListener(const AListener: TComponent);
    procedure RemoveNavigationListener(const AListener: TComponent);
    procedure Expand(const AItem: TCWSFMXNavItem);
    procedure Collapse(const AItem: TCWSFMXNavItem);
    /// <summary>Finds an item by Text (depth first, menu, footer).</summary>
    function FindItem(const AText: string): TCWSFMXNavItem;
    function IsTopLevelFlyoutMode: Boolean;
    /// <summary>PaneStyle = npsStore.</summary>
    function IsStoreStyle: Boolean;
    function ItemShowsChildrenInFlyout(const AItem: TCWSFMXNavItem; const AList: TCWSFMXNavList): Boolean;
    /// <summary>Current resolved display mode (Auto resolved by width).</summary>
    property DisplayMode: TCWSFMXNavDisplayMode read FDisplayMode;
    property SelectedItem: TCWSFMXNavItem read FSelected write SetSelectedItem;
    property FocusedItem: TCWSFMXNavItem read FFocused;
    /// <summary>Back button or pane toggle with the keyboard focus; nil when
    /// the focus is on the items.</summary>
    property FocusedPart: TCWSFMXNavButton read FFocusPart;
    property SettingsItem: TCWSFMXNavItem read FSettingsItem;
    property IsSettingsSelected: Boolean read GetIsSettingsSelected;
    property Palette: TCWSFMXPalette read GetPalette;
    property Content: TCWSFMXNavContent read FContent;
    property SearchText: string read GetSearchText write SetSearchText;
    property PaneProgress: Single read FPaneProgress;
    property PaneAnimating: Boolean read FPaneAnimating;
    property PillAnimation: TCWSFMXNavPillAnim read FPillAnim;
    property PillItem: TCWSFMXNavItem read FPillItem;
    property MenuList: TCWSFMXNavList read FMenuList;
    property FooterList: TCWSFMXNavList read FFooterList;
    property TopBar: TCWSFMXNavTopBar read FTopBar;
    property Flyout: TCWSFMXNavFlyout read FFlyout;
    property FlyoutItem: TCWSFMXNavItem read FFlyoutItem;
    property PaneControl: TCWSFMXNavPane read FPane;
    property ToggleButton: TCWSFMXNavButton read FToggleButton;
    property BackButton: TCWSFMXNavButton read FBackButton;
    property SearchBox: TCWSFMXNavSearchBox read FSearch;
  published
    property MenuItems: TCWSFMXNavItems read FMenuItems write SetMenuItems;
    property FooterMenuItems: TCWSFMXNavItems read FFooterMenuItems write SetFooterMenuItems;
    property Images: TCustomImageList read FImages write SetImages;
    property PaneDisplayMode: TCWSFMXNavPaneDisplayMode read FPaneDisplayMode write SetPaneDisplayMode default npdAuto;
    /// <summary>npsStore: the rail of the Microsoft Store app - 72 dp wide,
    /// items 62 dp high with the icon above the label, the selected item
    /// shows only its icon (SelectedIcon) in the accent color. The pane never
    /// opens (PaneDisplayMode is ignored), the pane toggle, back button and
    /// search box are hidden, sub items open in a flyout.</summary>
    property PaneStyle: TCWSFMXNavPaneStyle read FPaneStyle write SetPaneStyle default npsWinUI;
    /// <summary>WinUI IsPaneOpen.</summary>
    property PaneOpen: Boolean read FPaneOpen write SetPaneOpen default True;
    property OpenPaneLength: Single read FOpenPaneLength write SetOpenPaneLength stored IsOpenPaneLengthStored nodefault;
    property CompactPaneLength: Single read FCompactPaneLength write SetCompactPaneLength stored IsCompactPaneLengthStored nodefault;
    property CompactModeThresholdWidth: Single read FCompactThreshold write SetCompactThreshold stored IsCompactThresholdStored nodefault;
    property ExpandedModeThresholdWidth: Single read FExpandedThreshold write SetExpandedThreshold stored IsExpandedThresholdStored nodefault;
    /// <summary>WinUI IsPaneVisible.</summary>
    property ShowPane: Boolean index 0 read GetBoolProp write SetBoolProp default True;
    property ShowPaneToggleButton: Boolean index 1 read GetBoolProp write SetBoolProp default True;
    property ShowBackButton: Boolean index 2 read GetBoolProp write SetBoolProp default True;
    property BackEnabled: Boolean index 3 read GetBoolProp write SetBoolProp default False;
    property ShowSettings: Boolean index 4 read GetBoolProp write SetBoolProp default True;
    property ShowSearchBox: Boolean index 5 read GetBoolProp write SetBoolProp default True;
    /// <summary>Draws a 1 dp divider between the menu list and the footer
    /// list. Off by default; it is never added automatically.</summary>
    property ShowFooterSeparator: Boolean index 9 read GetBoolProp write SetBoolProp default False;
    /// <summary>Content on a LayerFillColorDefault card with a hairline border
    /// and a rounded top-left corner (WinUI Gallery look).</summary>
    property ShowContentBackground: Boolean index 6 read GetBoolProp write SetBoolProp default True;
    property AlwaysShowHeader: Boolean index 7 read GetBoolProp write SetBoolProp default True;
    property Animations: Boolean index 8 read GetBoolProp write SetBoolProp default True;
    property PaneTitle: string read FPaneTitle write SetPaneTitle;
    property Header: string read FHeader write SetHeader;
    property SearchPlaceholder: string read FSearchPlaceholder write SetSearchPlaceholder stored IsSearchPlaceholderStored;
    property SettingsText: string read FSettingsText write SetSettingsText stored IsSettingsTextStored;
    property Align;
    property Anchors;
    property ClipChildren;
    property Cursor;
    property Enabled;
    property Height;
    property Hint;
    property HitTest;
    property Locked;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property Position;
    property ShowHint;
    property Size;
    property TabOrder;
    property TabStop;
    property Visible;
    property Width;
    property OnItemInvoked: TCWSFMXNavItemEvent read FOnItemInvoked write FOnItemInvoked;
    property OnSelectionChanged: TCWSFMXNavItemEvent read FOnSelectionChanged write FOnSelectionChanged;
    property OnItemExpanding: TCWSFMXNavItemEvent read FOnItemExpanding write FOnItemExpanding;
    property OnItemCollapsed: TCWSFMXNavItemEvent read FOnItemCollapsed write FOnItemCollapsed;
    property OnBackRequested: TNotifyEvent read FOnBackRequested write FOnBackRequested;
    property OnPaneOpening: TNotifyEvent read FOnPaneOpening write FOnPaneOpening;
    property OnPaneOpened: TNotifyEvent read FOnPaneOpened write FOnPaneOpened;
    property OnPaneClosing: TCWSFMXNavCancelEvent read FOnPaneClosing write FOnPaneClosing;
    property OnPaneClosed: TNotifyEvent read FOnPaneClosed write FOnPaneClosed;
    property OnDisplayModeChanged: TNotifyEvent read FOnDisplayModeChanged write FOnDisplayModeChanged;
    property OnSearchTextChanged: TCWSFMXNavTextEvent read FOnSearchTextChanged write FOnSearchTextChanged;
    property OnSearchSubmitted: TCWSFMXNavTextEvent read FOnSearchSubmitted write FOnSearchSubmitted;
    property OnResize;
    property OnResized;
    property OnPainting;
    property OnPaint;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Math.Vectors, System.Diagnostics, FMX.Platform, FMX.Forms, FMX.Objects, FMX.Layouts, FMX.Styles.Objects, FMX.Effects, FMX.Ani,
  CWSFMX.WinUI.RailButton
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.CanvasD2D{$ENDIF};

{$IFDEF MSWINDOWS}
function WinGetKeyState(nVirtKey: Integer): SmallInt; stdcall; external 'user32.dll' name 'GetKeyState';
{$ENDIF}

// Shift held with the key being handled (Shift+Tab into the view).
function ShiftKeyDown: Boolean;
begin
{$IFDEF MSWINDOWS}
  Result := WinGetKeyState(vkShift) < 0;
{$ELSE}
  Result := False;
{$ENDIF}
end;

const
  PaneOpenOverlayMs = 350;
  PaneCloseOverlayMs = 120;
  PaneInlineMs = 200;
  { Longest wait for the content to settle before the pane starts moving. }
  PaneSettleMs = 150;
  { Same-level move: the old pill stretches to the edge of its item in
    PillGrowMs, then the new pill shrinks from the edge of its item in
    PillShrinkMs (fixed times, whatever the distance). }
  PillGrowMs = 200;
  PillShrinkMs = 400;
  { Different-level move (shrink away / grow in). }
  PillTotalMs = 600;
  { Longest frame step the pill animation takes; a longer gap (blocked UI
    thread) counts as one normal frame. WinUI runs the indicator on the
    compositor thread, so a busy UI thread never makes it jump. }
  PillMaxFrameGapMs = 34;
  PillFrameMs = 16;
  ChevronMs = 167;
  HeaderFadeDelayMs = 100;
  HeaderFadeMs = 100;
  DisabledOpacity = 0.55;
  SearchBoxHeight = WinUIControlHeight;
  SearchRowHeight = 40;
  SearchRowBottom = 8;
  SearchMinWidth = 216;
  FlyoutPadding = 2;
  FlyoutRadius = WinUIOverlayCornerRadius;

function NowMs: Double; inline;
begin
  Result := TCWSFMXAnimator.NowMs;
end;

function Clamp01(const AValue: Single): Single; inline;
begin
  Result := EnsureRange(AValue, 0, 1);
end;

function EaseOverlay(const T: Single): Single;
begin
  Result := CubicBezier(0.1, 0.9, 0.2, 1.0, T);
end;

function EaseInline(const T: Single): Single;
begin
  Result := CubicBezier(0.0, 0.35, 0.15, 1.0, T);
end;

function IsDarkPalette(const APalette: TCWSFMXPalette): Boolean;
var
  C: TAlphaColorRec;
begin
  C := TAlphaColorRec(APalette.TextFillPrimary);
  Result := (C.R + C.G + C.B) > 3 * 128;
end;

{ Expand/collapse chevron as WinUI draws it: AnimatedChevronUpDownSmall, a
  stroked "v" (7 x 3.5 dp, 1 dp stroke, round caps and join) in a 12 x 12 box,
  rotated by AAngle (radians, 0 = down). The E70D glyph at 8 dp is the fallback
  WinUI uses only without the animated icon and renders thinner. }
procedure DrawNavChevron(const ACanvas: TCanvas; const ACenter: TPointF; const AAngle: Single;
  const AColor: TAlphaColor; const AOpacity: Single);
const
  P: array[0..2] of TPointF = ((X: -3.543; Y: -1.793), (X: 0.02; Y: 1.707), (X: 3.489; Y: -1.715));
var
  Path: TPathData;
  S, C: Single;
  I: Integer;
  Q: TPointF;
begin
  SinCos(AAngle, S, C);
  Path := TPathData.Create;
  try
    for I := 0 to High(P) do
    begin
      Q := TPointF.Create(ACenter.X + P[I].X * C - P[I].Y * S, ACenter.Y + P[I].X * S + P[I].Y * C);
      if I = 0 then
        Path.MoveTo(Q)
      else
        Path.LineTo(Q);
    end;
    ACanvas.Stroke.Kind := TBrushKind.Solid;
    ACanvas.Stroke.Color := AColor;
    ACanvas.Stroke.Thickness := 1;
    ACanvas.Stroke.Cap := TStrokeCap.Round;
    ACanvas.Stroke.Join := TStrokeJoin.Round;
    ACanvas.Stroke.Dash := TStrokeDash.Solid;
    ACanvas.DrawPath(Path, AOpacity);
  finally
    Path.Free;
  end;
end;

{ ===========================================================================
  TCWSFMXNavItems
  =========================================================================== }

constructor TCWSFMXNavItems.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TCWSFMXNavItem);
end;

function TCWSFMXNavItems.GetItem(Index: Integer): TCWSFMXNavItem;
begin
  Result := TCWSFMXNavItem(inherited GetItem(Index));
end;

function TCWSFMXNavItems.Add: TCWSFMXNavItem;
begin
  Result := TCWSFMXNavItem(inherited Add);
end;

function TCWSFMXNavItems.AddItem(const AText, AGlyph: string): TCWSFMXNavItem;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Text := AText;
    Result.Glyph := AGlyph;
  finally
    EndUpdate;
  end;
end;

function TCWSFMXNavItems.AddSeparator: TCWSFMXNavItem;
begin
  Result := Add;
  Result.Kind := nikSeparator;
end;

function TCWSFMXNavItems.AddHeader(const AText: string): TCWSFMXNavItem;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Kind := nikHeader;
    Result.Text := AText;
  finally
    EndUpdate;
  end;
end;

function TCWSFMXNavItems.NavigationView: TCWSFMXNavigationView;
var
  O: TPersistent;
begin
  O := Owner;
  if O is TCWSFMXNavigationView then
    Result := TCWSFMXNavigationView(O)
  else if O is TCWSFMXNavItem then
    Result := TCWSFMXNavItem(O).NavigationView
  else
    Result := nil;
end;

function TCWSFMXNavItems.ParentItem: TCWSFMXNavItem;
begin
  if Owner is TCWSFMXNavItem then
    Result := TCWSFMXNavItem(Owner)
  else
    Result := nil;
end;

function TCWSFMXNavItems.VisibleCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to Count - 1 do
    if Items[I].Visible then
      Inc(Result);
end;

procedure TCWSFMXNavItems.Update(Item: TCollectionItem);
var
  V: TCWSFMXNavigationView;
begin
  inherited;
  V := NavigationView;
  if V <> nil then
    V.ItemsChanged;
end;

procedure TCWSFMXNavItems.Notify(Item: TCollectionItem; Action: TCollectionNotification);
var
  V: TCWSFMXNavigationView;
begin
  if Action in [cnExtracting, cnDeleting] then
  begin
    V := NavigationView;
    if V <> nil then
      V.ItemRemoving(TCWSFMXNavItem(Item));
  end;
  inherited;
end;

{ ===========================================================================
  TCWSFMXNavItem
  =========================================================================== }

constructor TCWSFMXNavItem.Create(Collection: TCollection);
begin
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  FSelectedIcon := TCWSFMXIcon.Create(Self);
  FSelectedIcon.OnChange := IconChanged;
  FImageIndex := -1;
  FEnabled := True;
  FVisible := True;
  FSelectable := True;
  FItems := TCWSFMXNavItems.Create(Self);
  inherited Create(Collection);
end;

destructor TCWSFMXNavItem.Destroy;
begin
  // Leave the collection first (the view forgets the item and its children).
  Collection := nil;
  FreeAndNil(FItems);
  FreeAndNil(FSelectedIcon);
  FreeAndNil(FIcon);
  inherited;
end;

procedure TCWSFMXNavItem.Assign(Source: TPersistent);
var
  Src: TCWSFMXNavItem;
begin
  if Source is TCWSFMXNavItem then
  begin
    Src := TCWSFMXNavItem(Source);
    FKind := Src.FKind;
    FText := Src.FText;
    FIcon.OnChange := nil;
    FIcon.Assign(Src.FIcon);
    FIcon.OnChange := IconChanged;
    FSelectedIcon.OnChange := nil;
    FSelectedIcon.Assign(Src.FSelectedIcon);
    FSelectedIcon.OnChange := IconChanged;
    FShowBadge := Src.FShowBadge;
    FImageIndex := Src.FImageIndex;
    FEnabled := Src.FEnabled;
    FVisible := Src.FVisible;
    FSelectable := Src.FSelectable;
    FExpanded := Src.FExpanded;
    FChevron := Ord(FExpanded);
    FHint := Src.FHint;
    FTag := Src.FTag;
    FTagString := Src.FTagString;
    FPageClass := Src.FPageClass;
    FOnClick := Src.FOnClick;
    FItems.Assign(Src.FItems);
    Changed(False);
  end
  else
    inherited;
end;

function TCWSFMXNavItem.GetDisplayName: string;
begin
  case FKind of
    nikSeparator: Result := '(separator)';
    nikHeader: Result := '[' + FText + ']';
  else
    Result := FText;
  end;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

function TCWSFMXNavItem.NavigationView: TCWSFMXNavigationView;
begin
  if Collection is TCWSFMXNavItems then
    Result := TCWSFMXNavItems(Collection).NavigationView
  else
    Result := FView;
end;

function TCWSFMXNavItem.ParentItem: TCWSFMXNavItem;
begin
  if Collection is TCWSFMXNavItems then
    Result := TCWSFMXNavItems(Collection).ParentItem
  else
    Result := nil;
end;

function TCWSFMXNavItem.Level: Integer;
var
  P: TCWSFMXNavItem;
begin
  Result := 0;
  P := ParentItem;
  while P <> nil do
  begin
    Inc(Result);
    P := P.ParentItem;
  end;
end;

function TCWSFMXNavItem.HasChildren: Boolean;
begin
  Result := (FKind = nikItem) and (FItems.VisibleCount > 0);
end;

function TCWSFMXNavItem.GlyphFamily: string;
begin
  Result := FIcon.GlyphFamily;
end;

function TCWSFMXNavItem.HasIcon: Boolean;
var
  V: TCWSFMXNavigationView;
begin
  Result := not FIcon.IsEmpty;
  if not Result and (FImageIndex >= 0) then
  begin
    V := NavigationView;
    Result := (V <> nil) and (V.Images <> nil) and (FImageIndex < V.Images.Count);
  end;
end;

function TCWSFMXNavItem.IsSettings: Boolean;
var
  V: TCWSFMXNavigationView;
begin
  V := NavigationView;
  Result := (V <> nil) and (V.FSettingsItem = Self);
end;

function TCWSFMXNavItem.IsFooter: Boolean;
var
  Root: TCWSFMXNavItem;
  V: TCWSFMXNavigationView;
begin
  Root := Self;
  while Root.ParentItem <> nil do
    Root := Root.ParentItem;
  V := NavigationView;
  Result := (V <> nil) and ((Root = V.FSettingsItem) or (Root.Collection = V.FFooterMenuItems));
end;

function TCWSFMXNavItem.IsAncestorOf(const AItem: TCWSFMXNavItem): Boolean;
var
  P: TCWSFMXNavItem;
begin
  Result := False;
  if AItem = nil then
    Exit;
  P := AItem.ParentItem;
  while P <> nil do
  begin
    if P = Self then
      Exit(True);
    P := P.ParentItem;
  end;
end;

function TCWSFMXNavItem.IsChildSelected: Boolean;
var
  V: TCWSFMXNavigationView;
begin
  V := NavigationView;
  Result := (V <> nil) and IsAncestorOf(V.FSelected);
end;

function TCWSFMXNavItem.IsEffectivelyEnabled: Boolean;
var
  P: TCWSFMXNavItem;
begin
  Result := FEnabled;
  P := ParentItem;
  while Result and (P <> nil) do
  begin
    Result := P.FEnabled;
    P := P.ParentItem;
  end;
end;

function TCWSFMXNavItem.IsItemsStored: Boolean;
begin
  Result := FItems.Count > 0;
end;

procedure TCWSFMXNavItem.SetKind(const Value: TCWSFMXNavItemKind);
begin
  if FKind <> Value then
  begin
    FKind := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXNavItem.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXNavItem.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXNavItem.IconChanged(Sender: TObject);
begin
  Changed(False);
end;

procedure TCWSFMXNavItem.SetSelectedIcon(const Value: TCWSFMXIcon);
begin
  FSelectedIcon.Assign(Value);
end;

procedure TCWSFMXNavItem.SetShowBadge(const Value: Boolean);
begin
  if FShowBadge <> Value then
  begin
    FShowBadge := Value;
    Changed(False);
  end;
end;

function TCWSFMXNavItem.GetGlyph: string;
begin
  Result := FIcon.Glyph;
end;

procedure TCWSFMXNavItem.SetGlyph(const Value: string);
begin
  FIcon.Glyph := Value;
end;

function TCWSFMXNavItem.GetGlyphFontFamily: string;
begin
  Result := FIcon.FontFamily;
end;

procedure TCWSFMXNavItem.SetGlyphFontFamily(const Value: string);
begin
  FIcon.FontFamily := Value;
end;

procedure TCWSFMXNavItem.SetImageIndex(const Value: TImageIndex);
begin
  if FImageIndex <> Value then
  begin
    FImageIndex := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXNavItem.SetEnabled(const Value: Boolean);
begin
  if FEnabled <> Value then
  begin
    FEnabled := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXNavItem.SetVisible(const Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXNavItem.SetSelectable(const Value: Boolean);
begin
  if FSelectable <> Value then
  begin
    FSelectable := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXNavItem.SetExpanded(const Value: Boolean);
var
  V: TCWSFMXNavigationView;
begin
  if FExpanded = Value then
    Exit;
  V := NavigationView;
  if (V <> nil) and not (csLoading in V.ComponentState) and not (csDestroying in V.ComponentState) then
    V.ChangeExpanded(Self, Value)
  else
  begin
    FExpanded := Value;
    FChevron := Ord(Value);
    Changed(False);
  end;
end;

procedure TCWSFMXNavItem.SetItems(const Value: TCWSFMXNavItems);
begin
  FItems.Assign(Value);
end;

function TCWSFMXNavItem.GetIsSelected: Boolean;
var
  V: TCWSFMXNavigationView;
begin
  V := NavigationView;
  Result := (V <> nil) and ((V.FSelected = Self) or (V.FPendingSelected = Self));
end;

procedure TCWSFMXNavItem.SetIsSelected(const Value: Boolean);
var
  V: TCWSFMXNavigationView;
begin
  V := NavigationView;
  if V = nil then
    Exit;
  if csLoading in V.ComponentState then
  begin
    if Value then
      V.FPendingSelected := Self
    else if V.FPendingSelected = Self then
      V.FPendingSelected := nil;
  end
  else if Value then
    V.SelectedItem := Self
  else if V.FSelected = Self then
    V.SelectedItem := nil;
end;

{ ===========================================================================
  TCWSFMXNavPart
  =========================================================================== }

constructor TCWSFMXNavPart.CreatePart(const AView: TCWSFMXNavigationView; const AParent: TFmxObject);
begin
  inherited Create(AView);
  FView := AView;
  Stored := False;
  Locked := True;
  SetAcceptsControls(False);
  Parent := AParent;
end;

{ ===========================================================================
  TCWSFMXNavList
  =========================================================================== }

constructor TCWSFMXNavList.CreateList(const AView: TCWSFMXNavigationView; const AParent: TFmxObject;
  const AKind: TCWSFMXNavListKind);
begin
  CreatePart(AView, AParent);
  FKind := AKind;
  FHover := -1;
  FPressed := -1;
  HitTest := True;
end;

function TCWSFMXNavList.RowItemHeight: Single;
begin
  if FKind = nlkOverflow then
    Result := WinUINavOverflowItemHeight
  else if IsRail then
    Result := WinUIRailItemHeight
  else
    Result := WinUINavItemHeight;
end;

function TCWSFMXNavList.IsRail: Boolean;
begin
  Result := (FKind in [nlkMenu, nlkFooter]) and View.IsStoreStyle;
end;

procedure TCWSFMXNavList.AddRows(const AItems: TArray<TCWSFMXNavItem>; const ADepth: Integer; var Y: Single);
var
  Item: TCWSFMXNavItem;
  Row: TCWSFMXNavRow;
  Children: TArray<TCWSFMXNavItem>;
  I: Integer;
begin
  for Item in AItems do
  begin
    if not Item.Visible then
      Continue;
    Row.Item := Item;
    Row.Depth := ADepth;
    Row.Top := Y;
    case Item.Kind of
      nikSeparator: Row.Height := WinUINavSeparatorHeight;
      nikHeader:
        if FCompact then
          Row.Height := 0
        else
          Row.Height := WinUINavHeaderHeight;
    else
      Row.Height := RowItemHeight;
    end;
    FRows := FRows + [Row];
    Y := Y + Row.Height;
    if Item.Expanded and Item.HasChildren and not View.ItemShowsChildrenInFlyout(Item, Self) then
    begin
      SetLength(Children, Item.Items.Count);
      for I := 0 to Item.Items.Count - 1 do
        Children[I] := Item.Items[I];
      AddRows(Children, ADepth + 1, Y);
    end;
  end;
end;

function TCWSFMXNavList.Rebuild: Single;
var
  Roots: TArray<TCWSFMXNavItem>;
  I: Integer;
  Y: Single;
  Old: TCWSFMXNavItem;
begin
  Old := nil;
  if (FHover >= 0) and (FHover < Length(FRows)) then
    Old := FRows[FHover].Item;
  FRows := nil;
  case FKind of
    nlkMenu:
      begin
        SetLength(Roots, View.MenuItems.Count);
        for I := 0 to View.MenuItems.Count - 1 do
          Roots[I] := View.MenuItems[I];
      end;
    nlkFooter:
      begin
        SetLength(Roots, View.FooterMenuItems.Count);
        for I := 0 to View.FooterMenuItems.Count - 1 do
          Roots[I] := View.FooterMenuItems[I];
        if View.ShowSettings then
          Roots := Roots + [View.SettingsItem];
      end;
  else
    Roots := FRoots;
  end;
  Y := 0;
  AddRows(Roots, 0, Y);
  FContentHeight := Y;
  FHover := RowOf(Old);
  if FPressed >= Length(FRows) then
    FPressed := -1;
  Result := Y;
end;

function TCWSFMXNavList.RowOf(const AItem: TCWSFMXNavItem): Integer;
var
  I: Integer;
begin
  if AItem <> nil then
    for I := 0 to High(FRows) do
      if FRows[I].Item = AItem then
        Exit(I);
  Result := -1;
end;

function TCWSFMXNavList.RowAt(const Y: Single): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FRows) do
    if (Y >= FRows[I].Top) and (Y < FRows[I].Top + FRows[I].Height) then
      Exit(I);
  Result := -1;
end;

function TCWSFMXNavList.RowRect(const ARow: Integer): TRectF;
var
  R: TCWSFMXNavRow;
begin
  R := FRows[ARow];
  // Store rail: the backplate, inset 4,0,4,4 in the 72 x 62 item.
  if IsRail and (R.Item.Kind = nikItem) then
    Exit(TCWSFMXRailMetrics.ForSize(rbsStandard).PlateRect(TRectF.Create(0, R.Top, Width, R.Top + R.Height)));
  // Every list, the Top overflow menu included: rounded rect inset 4,2.
  Result := TRectF.Create(WinUINavItemInsetX, R.Top + WinUINavItemInsetY,
    Width - WinUINavItemInsetX, R.Top + R.Height - WinUINavItemInsetY);
end;

function TCWSFMXNavList.ChevronHit(const ARow: Integer; const X: Single): Boolean;
begin
  Result := (ARow >= 0) and not FCompact and FRows[ARow].Item.HasChildren and
    not View.ItemShowsChildrenInFlyout(FRows[ARow].Item, Self) and
    (X >= Width - WinUINavItemInsetX - WinUINavChevronBox) and (X < Width - WinUINavItemInsetX);
end;

function TCWSFMXNavList.DesiredWidth: Single;
var
  Row: TCWSFMXNavRow;
  W: Single;
begin
  Result := 0;
  for Row in FRows do
  begin
    case Row.Item.Kind of
      nikSeparator: W := 0;
      nikHeader: W := 32 + MeasureWinUIText(Row.Item.Text, WinUITextFontFamily, WinUINavFontSize, TFontWeight.Semibold);
    else
      if FKind = nlkOverflow then
        W := 16 + IfThen(Row.Item.HasIcon, 16 + 12, 0) + 20
      else
        W := 2 * WinUINavItemInsetX + IfThen(Row.Item.HasIcon, WinUINavIconColumn, 8) + 4 + 8 + 14;
      W := W + MeasureWinUIText(Row.Item.Text, WinUITextFontFamily, WinUINavFontSize, TFontWeight.Regular);
      if Row.Item.HasChildren then
        W := W + WinUINavChevronBox - 14;
      W := W + Row.Depth * WinUINavIndent;
    end;
    Result := Max(Result, W);
  end;
end;

procedure TCWSFMXNavList.SetHover(const ARow: Integer; const AChevron: Boolean);
var
  NewHint: string;
begin
  if (ARow = FHover) and (AChevron = FHoverChevron) then
    Exit;
  FHover := ARow;
  FHoverChevron := AChevron;
  // Closed compact pane: the tool tip shows the item text (WinUI). The Store
  // rail shows the label, except on the selected item.
  if FCompact and (ARow >= 0) and (not IsRail or (FRows[ARow].Item = View.SelectedItem) or
    (FRows[ARow].Item.Hint <> '')) then
  begin
    NewHint := FRows[ARow].Item.Hint;
    if NewHint = '' then
      NewHint := FRows[ARow].Item.Text;
    Hint := NewHint;
    ShowHint := NewHint <> '';
  end
  else
  begin
    if (ARow >= 0) and (FRows[ARow].Item.Hint <> '') then
    begin
      Hint := FRows[ARow].Item.Hint;
      ShowHint := True;
    end
    else
      ShowHint := False;
  end;
  Repaint;
end;

procedure TCWSFMXNavList.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Row: Integer;
begin
  inherited;
  if Button <> TMouseButton.mbLeft then
    Exit;
  Row := RowAt(Y);
  if (Row >= 0) and ((FRows[Row].Item.Kind <> nikItem) or not FRows[Row].Item.IsEffectivelyEnabled
    or not View.Enabled) then
    Row := -1;
  FPressed := Row;
  FPressedChevron := ChevronHit(Row, X);
  View.FKeyboardFocus := False;
  View.FFocusPart := nil;
  if View.CanFocus and not View.IsFocused then
  begin
    View.FPointerFocus := True;
    try
      View.SetFocus;
    finally
      View.FPointerFocus := False;
    end;
  end;
  Repaint;
end;

procedure TCWSFMXNavList.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Row: Integer;
begin
  inherited;
  Row := RowAt(Y);
  if (Row >= 0) and (FRows[Row].Item.Kind <> nikItem) then
    Row := -1;
  SetHover(Row, ChevronHit(Row, X));
end;

procedure TCWSFMXNavList.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Row: Integer;
  Pressed: Integer;
  Item: TCWSFMXNavItem;
begin
  inherited;
  if Button <> TMouseButton.mbLeft then
    Exit;
  Pressed := FPressed;
  FPressed := -1;
  Repaint;
  Row := RowAt(Y);
  if (Pressed >= 0) and (Row = Pressed) and LocalRect.Contains(TPointF.Create(X, Y)) then
  begin
    Item := FRows[Row].Item;
    View.InvokeItem(Item, FPressedChevron and ChevronHit(Row, X));
  end;
end;

procedure TCWSFMXNavList.DoMouseLeave;
begin
  inherited;
  SetHover(-1, False);
end;

procedure TCWSFMXNavList.PaintRow(const ACanvas: TCanvas; const ARow: Integer; const APalette: TCWSFMXPalette);
var
  Row: TCWSFMXNavRow;
  Item: TCWSFMXNavItem;
  R, TextRect: TRectF;
  Selected, Hover, Pressed, Enabled: Boolean;
  Back, Fore: TAlphaColor;
  Opacity, X, ContentLeft, IconCX, ChevronCX, HeaderAlpha, Angle: Single;
  Center: TPointF;
begin
  Row := FRows[ARow];
  Item := Row.Item;
  Opacity := AbsoluteOpacity;
  if not View.Enabled then
    Opacity := Opacity * DisabledOpacity;
  ContentLeft := Row.Depth * WinUINavIndent;

  case Item.Kind of
    nikSeparator:
      begin
        ACanvas.Fill.Kind := TBrushKind.Solid;
        ACanvas.Fill.Color := APalette.DividerStrokeDefault;
        ACanvas.FillRect(TRectF.Create(ContentLeft, Row.Top + 3, Width, Row.Top + 4), Opacity);
        Exit;
      end;
    nikHeader:
      begin
        if Row.Height <= 0 then
          Exit;
        HeaderAlpha := 1;
        if View.FHeaderFadeStart > 0 then
          HeaderAlpha := EaseInline(Clamp01((NowMs - View.FHeaderFadeStart - HeaderFadeDelayMs) / HeaderFadeMs));
        DrawWinUIText(ACanvas, TRectF.Create(ContentLeft + 16, Row.Top, Width - 16, Row.Top + Row.Height - 1),
          Item.Text, WinUITextFontFamily, WinUINavFontSize, TFontWeight.Semibold,
          APalette.TextFillSecondary, Opacity * HeaderAlpha);
        Exit;
      end;
  end;

  Enabled := Item.IsEffectivelyEnabled and View.Enabled;
  Selected := Item = View.SelectedItem;
  Hover := Enabled and (ARow = FHover);
  Pressed := Enabled and (ARow = FPressed) and (FHover = FPressed);
  if Selected then
  begin
    if Pressed then
      Back := APalette.SubtleFillSecondary
    else if Hover then
      Back := APalette.SubtleFillTertiary
    else
      Back := APalette.SubtleFillSecondary;
  end
  else if Pressed then
    Back := APalette.SubtleFillTertiary
  else if Hover then
    Back := APalette.SubtleFillSecondary
  else
    Back := TAlphaColors.Null;
  if Pressed then
    Fore := APalette.TextFillSecondary
  else
    Fore := APalette.TextFillPrimary;
  if not Item.IsEffectivelyEnabled then
    Opacity := Opacity * DisabledOpacity;

  R := RowRect(ARow);
  FillRoundRect(ACanvas, R, WinUINavItemRadius, Back, Opacity);

  // Keyboard focus visual (2 px outer + 1 px inner stroke).
  if View.IsFocused and View.FKeyboardFocus and (View.FocusedItem = Item) and (View.FFocusPart = nil) then
  begin
    ACanvas.Stroke.Kind := TBrushKind.Solid;
    ACanvas.Stroke.Thickness := 2;
    ACanvas.Stroke.Color := APalette.FocusStrokeOuter;
    ACanvas.DrawRect(TRectF.Create(R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom - 1), WinUINavItemRadius, WinUINavItemRadius, AllCorners, AbsoluteOpacity);
    ACanvas.Stroke.Thickness := 1;
    ACanvas.Stroke.Color := APalette.FocusStrokeInner;
    ACanvas.DrawRect(TRectF.Create(R.Left + 2.5, R.Top + 2.5, R.Right - 2.5, R.Bottom - 2.5),
      WinUINavItemRadius - 2, WinUINavItemRadius - 2, AllCorners, AbsoluteOpacity);
  end;

  if FKind = nlkOverflow then
  begin
    // NavigationViewItemPresenter on the Top overflow menu.
    X := 16 + ContentLeft;
    if Item.HasIcon then
    begin
      View.DrawItemIcon(ACanvas, Item, TPointF.Create(X + 8, R.CenterPoint.Y), Fore, Opacity);
      X := X + 16 + 12;
    end;
    TextRect := TRectF.Create(X, R.Top, R.Right - 20 - IfThen(Item.HasChildren, 26, 0), R.Bottom);
  end
  else
  begin
    X := R.Left + ContentLeft;
    if Item.HasIcon then
    begin
      IconCX := X + WinUINavIconColumn / 2;
      View.DrawItemIcon(ACanvas, Item, TPointF.Create(IconCX, R.CenterPoint.Y), Fore, Opacity);
      X := X + WinUINavIconColumn;
    end
    else if FCompact then
    begin
      // No icon in the compact strip: the first letter keeps the item usable.
      DrawWinUIText(ACanvas, TRectF.Create(R.Left, R.Top, R.Left + WinUINavIconColumn, R.Bottom),
        Copy(Item.Text, 1, 1), WinUITextFontFamily, WinUINavFontSize, TFontWeight.Semibold, Fore, Opacity,
        TTextAlign.Center);
      X := X + 8;
    end
    else
      X := X + 8;
    TextRect := TRectF.Create(X + 4, R.Top - 1, R.Right - 14 - 8, R.Bottom + 1);
    if Item.HasChildren and not View.ItemShowsChildrenInFlyout(Item, Self) then
      TextRect.Right := TextRect.Right - (WinUINavChevronBox - 14);
  end;

  if not FCompact then
    DrawWinUIText(ACanvas, TextRect, Item.Text, WinUITextFontFamily, WinUINavFontSize,
      TFontWeight.Regular, Fore, Opacity);

  // Chevron rotating 0 -> 180 degrees.
  if not FCompact and Item.HasChildren and not View.ItemShowsChildrenInFlyout(Item, Self) then
  begin
    if FKind = nlkOverflow then
      ChevronCX := R.Right - 20
    else
      ChevronCX := R.Right - WinUINavChevronBox / 2;
    Center := TPointF.Create(ChevronCX, R.CenterPoint.Y);
    Angle := DegToRad(180 * Item.FChevron);
    if Hover and FHoverChevron then
      Fore := APalette.TextFillPrimary;
    DrawNavChevron(ACanvas, Center, Angle, Fore, Opacity);
  end;
end;

procedure TCWSFMXNavList.PaintRailRow(const ACanvas: TCanvas; const ARow: Integer; const APalette: TCWSFMXPalette);
var
  Row: TCWSFMXNavRow;
  Item: TCWSFMXNavItem;
  M: TCWSFMXRailMetrics;
  Plate: TRectF;
  State: TCWSFMXRailState;
  Opacity: Single;
  View: TCWSFMXNavigationView;
begin
  Row := FRows[ARow];
  Item := Row.Item;
  View := Self.View;
  Opacity := AbsoluteOpacity;
  if not View.Enabled then
    Opacity := Opacity * DisabledOpacity;
  case Item.Kind of
    nikSeparator:
      begin
        ACanvas.Fill.Kind := TBrushKind.Solid;
        ACanvas.Fill.Color := APalette.DividerStrokeDefault;
        ACanvas.FillRect(TRectF.Create(12, Row.Top + 3, Width - 12, Row.Top + 4), Opacity);
        Exit;
      end;
    nikHeader:
      Exit;
  end;
  M := TCWSFMXRailMetrics.ForSize(rbsStandard);
  Plate := RowRect(ARow);
  State.Enabled := Item.IsEffectivelyEnabled and View.Enabled;
  State.Selected := Item = View.SelectedItem;
  // A selected sub item (opened from the flyout) marks its top-level item.
  if not State.Selected and (View.SelectedItem <> nil) and Item.IsAncestorOf(View.SelectedItem) then
    State.Selected := True;
  State.Hover := State.Enabled and (ARow = FHover);
  State.Pressed := State.Enabled and (ARow = FPressed) and (FHover = FPressed);
  State.Badge := Item.ShowBadge;
  State.HideLabelWhenSelected := True;
  if not Item.IsEffectivelyEnabled then
    Opacity := Opacity * DisabledOpacity;

  FillRoundRect(ACanvas, Plate, M.Radius, RailBackColor(APalette, State), Opacity);
  DrawRailContent(ACanvas, Plate, M, APalette, Item.Text, State, APalette.AccentFillDefault, Opacity,
    procedure(const C: TCanvas; const ACenter: TPointF; const ASize: Single; const AColor: TAlphaColor;
      const AOpacity: Single; const ASelected: Boolean)
    begin
      View.DrawItemIcon(C, Item, ACenter, AColor, AOpacity, ASize, ASelected);
    end);
  if View.IsFocused and View.FKeyboardFocus and (View.FocusedItem = Item) and (View.FFocusPart = nil) then
    DrawRailFocus(ACanvas, Plate, M.Radius, APalette, AbsoluteOpacity);
end;

procedure TCWSFMXNavList.Paint;
var
  I: Integer;
  Pal: TCWSFMXPalette;
  Rail: Boolean;
begin
  Pal := View.Palette;
  Rail := IsRail;
  for I := 0 to High(FRows) do
    if Rail then
      PaintRailRow(Canvas, I, Pal)
    else
      PaintRow(Canvas, I, Pal);
end;

{ ===========================================================================
  TCWSFMXNavButton
  =========================================================================== }

procedure TCWSFMXNavButton.Paint;
var
  Pal: TCWSFMXPalette;
  R: TRectF;
  Back, Fore: TAlphaColor;
  State: TCanvasSaveState;
  O: Single;
begin
  Pal := View.Palette;
  R := TRectF.Create(FInset.Left, FInset.Top, Width - FInset.Right, Height - FInset.Bottom);
  O := AbsoluteOpacity;
  if not AbsoluteEnabled then
  begin
    Back := TAlphaColors.Null;
    Fore := Pal.TextFillDisabled;
  end
  else if FPressed and FHover then
  begin
    Back := Pal.SubtleFillTertiary;
    Fore := Pal.TextFillSecondary;
  end
  else if FHover then
  begin
    Back := Pal.SubtleFillSecondary;
    Fore := Pal.TextFillPrimary;
  end
  else
  begin
    Back := TAlphaColors.Null;
    Fore := Pal.TextFillPrimary;
  end;
  State := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(LocalRect);
    FillRoundRect(Canvas, R, WinUINavItemRadius, Back, O);
    // Keyboard focus visual, as on the items (2 px outer + 1 px inner stroke).
    if View.IsFocused and View.FKeyboardFocus and (View.FFocusPart = Self) then
    begin
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Thickness := 2;
      Canvas.Stroke.Color := Pal.FocusStrokeOuter;
      Canvas.DrawRect(TRectF.Create(R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom - 1),
        WinUINavItemRadius, WinUINavItemRadius, AllCorners, O);
      Canvas.Stroke.Thickness := 1;
      Canvas.Stroke.Color := Pal.FocusStrokeInner;
      Canvas.DrawRect(TRectF.Create(R.Left + 2.5, R.Top + 2.5, R.Right - 2.5, R.Bottom - 2.5),
        WinUINavItemRadius - 2, WinUINavItemRadius - 2, AllCorners, O);
    end;
    DrawWinUIText(Canvas, TRectF.Create(R.Left, R.Top, R.Left + 40, R.Bottom), FGlyph,
      WinUISymbolFontFamily, 16, TFontWeight.Regular, Fore, O, TTextAlign.Center);
    if FTitle <> '' then
      DrawWinUIText(Canvas, TRectF.Create(R.Left + 44, R.Top - 2, R.Left + 44 + 1000, R.Bottom - 2),
        FTitle, WinUITextFontFamily, WinUINavFontSize, TFontWeight.Semibold, Fore, O);
  finally
    Canvas.RestoreState(State);
  end;
end;

procedure TCWSFMXNavButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if Button = TMouseButton.mbLeft then
  begin
    FPressed := True;
    // Pointer on the back button / pane toggle of a focused view: the focus
    // moves there without a focus visual (WinUI FocusState.Pointer).
    if View.IsFocused and ((Self = View.FBackButton) or (Self = View.FToggleButton)) then
    begin
      View.FKeyboardFocus := False;
      View.FFocusPart := Self;
      View.RepaintAll;
    end;
    Repaint;
  end;
end;

procedure TCWSFMXNavButton.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Over: Boolean;
begin
  inherited;
  Over := LocalRect.Contains(TPointF.Create(X, Y));
  if Over <> FHover then
  begin
    FHover := Over;
    Repaint;
  end;
end;

procedure TCWSFMXNavButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasPressed: Boolean;
begin
  inherited;
  WasPressed := FPressed;
  FPressed := False;
  Repaint;
  if WasPressed and (Button = TMouseButton.mbLeft) and LocalRect.Contains(TPointF.Create(X, Y)) and
    AbsoluteEnabled and Assigned(FOnClick) then
    FOnClick(Self);
end;

procedure TCWSFMXNavButton.DoMouseEnter;
begin
  inherited;
  FHover := True;
  Repaint;
end;

procedure TCWSFMXNavButton.DoMouseLeave;
begin
  inherited;
  FHover := False;
  Repaint;
end;

procedure TCWSFMXNavButton.EnabledChanged;
begin
  inherited;
  Repaint;
end;

{ ===========================================================================
  TCWSFMXNavSearchEdit / TCWSFMXNavSearchBox
  =========================================================================== }

function TCWSFMXNavSearchEdit.GetStyleObject(const Clone: Boolean): TFmxObject;
var
  Root: TLayout;
  ContentArea: TLayout;
  Prompt: TText;
  Brush: TBrushObject;
  CaretColor: TColorObject;
  FontObj: TFontObject;
  Pal: TCWSFMXPalette;
begin
  if not Clone then
    Exit(inherited GetStyleObject(Clone));
  { A transparent edit: the search box draws the WinUI TextBox frame. }
  Pal := FindPalette(Self);
  Root := TLayout.Create(nil);
  Root.StyleName := 'CWSFMXNavSearchEditStyle';
  ContentArea := TLayout.Create(Root);
  ContentArea.Parent := Root;
  ContentArea.StyleName := 'content';
  ContentArea.Align := TAlignLayout.Client;
  ContentArea.Margins.Rect := TRectF.Create(10, 0, 4, 0);
  Prompt := TText.Create(Root);
  Prompt.Parent := Root;
  Prompt.StyleName := 'prompt';
  Prompt.Align := TAlignLayout.Client;
  Prompt.Margins.Rect := TRectF.Create(11, 0, 4, 1);
  Prompt.HitTest := False;
  Prompt.TextSettings.HorzAlign := TTextAlign.Leading;
  Prompt.TextSettings.Font.Family := WinUITextFontFamily;
  Prompt.TextSettings.Font.Size := WinUINavFontSize;
  Prompt.TextSettings.FontColor := Pal.TextFillSecondary;
  Prompt.TextSettings.WordWrap := False;
  Brush := TBrushObject.Create(Root);
  Brush.Parent := Root;
  Brush.StyleName := 'foreground';
  Brush.Brush.Kind := TBrushKind.Solid;
  Brush.Brush.Color := Pal.TextFillPrimary;
  Brush := TBrushObject.Create(Root);
  Brush.Parent := Root;
  Brush.StyleName := 'selection';
  Brush.Brush.Kind := TBrushKind.Solid;
  Brush.Brush.Color := WithOpacity(Pal.AccentFillDefault, 0.6);
  CaretColor := TColorObject.Create(Root);
  CaretColor.Parent := Root;
  CaretColor.StyleName := 'caretcolor';
  CaretColor.Color := Pal.TextFillPrimary;
  FontObj := TFontObject.Create(Root);
  FontObj.Parent := Root;
  FontObj.StyleName := 'font';
  FontObj.Font.Family := WinUITextFontFamily;
  FontObj.Font.Size := WinUINavFontSize;
  Result := Root;
end;

procedure TCWSFMXNavSearchEdit.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if (Key = vkReturn) and (FView <> nil) then
  begin
    Key := 0;
    if Assigned(FView.FOnSearchSubmitted) then
      FView.FOnSearchSubmitted(FView, Text);
    Exit;
  end;
  if (Key = vkEscape) and (FView <> nil) and (Text <> '') then
  begin
    Key := 0;
    Text := '';
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXNavSearchEdit.DoEnter;
begin
  inherited;
  if ParentControl <> nil then
    ParentControl.Repaint;
end;

procedure TCWSFMXNavSearchEdit.DoExit;
begin
  inherited;
  if ParentControl <> nil then
    ParentControl.Repaint;
end;

constructor TCWSFMXNavSearchBox.CreateBox(const AView: TCWSFMXNavigationView; const AParent: TFmxObject);
begin
  CreatePart(AView, AParent);
  HitTest := True;
  FEdit := TCWSFMXNavSearchEdit.Create(Self);
  FEdit.FView := AView;
  FEdit.Stored := False;
  FEdit.Locked := True;
  FEdit.Parent := Self;
  FEdit.Align := TAlignLayout.Client;
  FEdit.Margins.Rect := TRectF.Create(1, 1, 32, 1);
  FEdit.TextPrompt := AView.FSearchPlaceholder;
  FEdit.OnChangeTracking := EditChangeTracking;
end;

procedure TCWSFMXNavSearchBox.Restyle;
begin
  FEdit.NeedStyleLookup;
  FEdit.ApplyStyleLookup;
  Repaint;
end;

procedure TCWSFMXNavSearchBox.EditChangeTracking(Sender: TObject);
begin
  if Assigned(View.FOnSearchTextChanged) then
    View.FOnSearchTextChanged(View, FEdit.Text);
end;

function TCWSFMXNavSearchBox.QueryRect: TRectF;
begin
  Result := TRectF.Create(Width - 32, 0, Width, Height);
end;

procedure TCWSFMXNavSearchBox.Paint;
var
  Pal: TCWSFMXPalette;
  R: TRectF;
  Focused: Boolean;
  Back: TAlphaColor;
  O: Single;
  Q: TRectF;
  SaveState: TCanvasSaveState;
begin
  { WinUI TextBox: ControlFillColorDefault, 1 px ControlStrokeColorDefault
    border with a ControlStrongStroke bottom edge; focused: InputActive fill
    and a 2 px accent bottom edge. Radius 4. }
  Pal := View.Palette;
  O := AbsoluteOpacity;
  R := LocalRect;
  Focused := FEdit.IsFocused;
  if Focused then
    Back := Pal.ControlFillInputActive
  else if FHover then
    Back := Pal.ControlFillSecondary
  else
    Back := Pal.ControlFillDefault;
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(4), TRectF.Create(1, 1, 1, 1), Back,
    Pal.ControlStrokeDefault, O);
  Canvas.Fill.Kind := TBrushKind.Solid;
  SaveState := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(TRectF.Create(0, R.Bottom - 4, R.Right, R.Bottom));
    if Focused then
    begin
      Canvas.Fill.Color := Pal.AccentFillDefault;
      Canvas.FillRect(TRectF.Create(R.Left, R.Bottom - 2, R.Right, R.Bottom), 0, 0, AllCorners, O);
    end
    else
    begin
      Canvas.Fill.Color := Pal.ControlStrongStrokeDefault;
      Canvas.FillRect(TRectF.Create(R.Left + 2, R.Bottom - 1, R.Right - 2, R.Bottom), 0, 0, AllCorners, O);
    end;
  finally
    Canvas.RestoreState(SaveState);
  end;
  // Query button (E721).
  Q := QueryRect;
  Q.Inflate(-3, -3);
  if FQueryHover then
    FillRoundRect(Canvas, Q, 3, Pal.SubtleFillSecondary, O);
  DrawWinUIText(Canvas, Q, WinUINavGlyphSearch, WinUISymbolFontFamily, 12, TFontWeight.Regular,
    Pal.TextFillSecondary, O, TTextAlign.Center);
end;

procedure TCWSFMXNavSearchBox.Resize;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXNavSearchBox.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Q: Boolean;
begin
  inherited;
  Q := QueryRect.Contains(TPointF.Create(X, Y));
  if Q <> FQueryHover then
  begin
    FQueryHover := Q;
    Repaint;
  end;
end;

procedure TCWSFMXNavSearchBox.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if (Button = TMouseButton.mbLeft) and QueryRect.Contains(TPointF.Create(X, Y)) then
  begin
    if Assigned(View.FOnSearchSubmitted) then
      View.FOnSearchSubmitted(View, FEdit.Text);
  end
  else
    FEdit.SetFocus;
end;

procedure TCWSFMXNavSearchBox.DoMouseEnter;
begin
  inherited;
  FHover := True;
  Repaint;
end;

procedure TCWSFMXNavSearchBox.DoMouseLeave;
begin
  inherited;
  FHover := False;
  FQueryHover := False;
  Repaint;
end;

{ ===========================================================================
  TCWSFMXNavPane
  =========================================================================== }

procedure TCWSFMXNavPane.Paint;
var
  Pal: TCWSFMXPalette;
  R: TRectF;
begin
  Pal := View.Palette;
  // Overlaying pane: acrylic (solid fallback), 1 dp divider border, right
  // corners rounded 8. The shadow is drawn by TCWSFMXNavShadow (the pane
  // clips its children, so it cannot paint outside itself).
  if View.IsOverlayMode and (View.FPaneProgress > 0) then
  begin
    R := LocalRect;
    DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Create(0, 8, 8, 0), TRectF.Create(1, 1, 1, 1),
      Pal.AcrylicBackgroundFillDefaultFallback, Pal.DividerStrokeDefault, AbsoluteOpacity);
  end;
  // Divider between the menu and the footer (ShowFooterSeparator).
  if View.FListSeparatorY > 0 then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Pal.DividerStrokeDefault;
    Canvas.FillRect(TRectF.Create(0, View.FListSeparatorY, Width, View.FListSeparatorY + 1), 0, 0,
      AllCorners, AbsoluteOpacity);
  end;
end;

const
  // Room around the pane for its shadow (TCWSFMXBoxShadow.Extent of
  // WinUIPaneShadow: 9 at the sides).
  ShadowSpread = 12;

destructor TCWSFMXNavShadow.Destroy;
begin
  FShadow.Free;
  inherited;
end;

procedure TCWSFMXNavShadow.Paint;
var
  R: TRectF;
  E: Single;
  State: TCanvasSaveState;
begin
  // Overlay pane shadow (WinUIPaneShadow), fading with the pane.
  if not View.IsOverlayMode or (View.FPaneProgress <= 0) then
    Exit;
  E := Clamp01(View.FPaneProgress);
  if FShadow = nil then
    FShadow := TCWSFMXBoxShadow.Create;
  R := TRectF.Create(ShadowSpread, ShadowSpread, Width - ShadowSpread, Height - ShadowSpread);
  // Always the shadow of the open pane, aligned to its right edge: the
  // cached bitmap is reused while the pane slides (the rest lies under the
  // opaque pane).
  R.Left := R.Right - Max(R.Width, View.FOpenPaneLength);
  // Clipped to the NavigationView (no shadow left of / above / below it).
  State := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(TRectF.Create(-Position.X, -Position.Y, Width, View.Height - Position.Y));
    FShadow.Draw(Canvas, R, 8, WinUIPaneShadow(IsDarkPalette(View.Palette)), E * AbsoluteOpacity);
  finally
    Canvas.RestoreState(State);
  end;
end;

{ ===========================================================================
  TCWSFMXNavTopBar
  =========================================================================== }

function TCWSFMXNavTopBar.ItemWidth(const AItem: TCWSFMXNavItem; const AIconOnly: Boolean): Single;
var
  TextW: Single;
begin
  case AItem.Kind of
    nikSeparator: Exit(8);
    nikHeader: Exit(24 + MeasureWinUIText(AItem.Text, WinUITextFontFamily, WinUINavFontSize, TFontWeight.Semibold));
  end;
  if AIconOnly or (AItem.Text = '') then
    Exit(40); // IconOnly: 36 x 36 rect with margin 2
  TextW := MeasureWinUIText(AItem.Text, WinUITextFontFamily, WinUINavFontSize, TFontWeight.Regular);
  if AItem.HasIcon then
    Result := 12 + 16 + 8 + TextW + 12
  else
    Result := 12 + TextW + 12;
  if AItem.HasChildren then
    Result := Result + WinUINavChevronBox - 16;
  Result := Result + 2 * WinUINavItemInsetX;
end;

procedure TCWSFMXNavTopBar.LayoutBar;
var
  V: TCWSFMXNavigationView;
  X, Right, Avail, Total, W, SearchW: Single;
  Items: TArray<TCWSFMXNavItem>;
  Widths: TArray<Single>;
  InPrimary: TArray<Boolean>;
  SelRoot, Item: TCWSFMXNavItem;
  I, SelIndex: Integer;
  Footer: TArray<TCWSFMXNavItem>;
  Entry: TCWSFMXNavTopEntry;
  NeedMore: Boolean;
  Used: Single;

  procedure AddEntry(const AItem: TCWSFMXNavItem; const APart: TCWSFMXNavTopPart;
    const AX, AW: Single; const AIconOnly: Boolean);
  begin
    Entry.Item := AItem;
    Entry.Part := APart;
    Entry.IconOnly := AIconOnly;
    Entry.Rect := TRectF.Create(AX + WinUINavItemInsetX, WinUINavItemInsetY,
      AX + AW - WinUINavItemInsetX, WinUINavTopBarHeight - WinUINavItemInsetY);
    if APart = ntpMore then
      Entry.Rect := TRectF.Create(AX, 4, AX + 40, 44)
    else if AIconOnly then
      Entry.Rect := TRectF.Create(AX + 2, 6, AX + 38, 42);
    FEntries := FEntries + [Entry];
  end;

begin
  V := View;
  FEntries := nil;
  FOverflow := nil;
  X := 4; // TopNavGrid margin 4,0
  if V.ShowBackButton then
    X := X + 40;
  FTitleRect := TRectF.Empty;
  if V.PaneTitle <> '' then
  begin
    W := MeasureWinUIText(V.PaneTitle, WinUITextFontFamily, WinUINavFontSize, TFontWeight.Semibold);
    FTitleRect := TRectF.Create(X + 16, 0, X + 16 + W, WinUINavTopBarHeight);
    X := X + W + 32;
  end;

  // Right side: footer items (icon only when they have an icon) and search.
  Right := Width - 4;
  for I := 0 to V.FooterMenuItems.Count - 1 do
    if V.FooterMenuItems[I].Visible then
      Footer := Footer + [V.FooterMenuItems[I]];
  if V.ShowSettings then
    Footer := Footer + [V.SettingsItem];
  for I := High(Footer) downto 0 do
  begin
    // Only Settings is icon-only in Top (its Content is nil there).
    W := ItemWidth(Footer[I], Footer[I].IsSettings);
    Right := Right - W;
    AddEntry(Footer[I], ntpFooter, Right, W, Footer[I].IsSettings);
  end;
  SearchW := 0;
  if V.ShowSearchBox then
    SearchW := SearchMinWidth + 8;
  Right := Right - SearchW;
  if V.FSearch.Parent = Self then
  begin
    V.FSearch.Visible := V.ShowSearchBox;
    V.FSearch.SetBounds(Right + 4, (WinUINavTopBarHeight - SearchBoxHeight) / 2, SearchMinWidth, SearchBoxHeight);
  end;
  Right := Right - 48; // PaneCustomContent MinWidth

  // Primary items: keep the order; when they do not fit, the rest go to the
  // More menu, but the selected (top-level) item always stays visible.
  for I := 0 to V.MenuItems.Count - 1 do
    if V.MenuItems[I].Visible then
      Items := Items + [V.MenuItems[I]];
  SetLength(Widths, Length(Items));
  SetLength(InPrimary, Length(Items));
  Total := 0;
  for I := 0 to High(Items) do
  begin
    Widths[I] := ItemWidth(Items[I], False);
    Total := Total + Widths[I];
  end;
  Avail := Right - X;
  NeedMore := Total > Avail;
  SelRoot := V.SelectedItem;
  while (SelRoot <> nil) and (SelRoot.ParentItem <> nil) do
    SelRoot := SelRoot.ParentItem;
  SelIndex := -1;
  for I := 0 to High(Items) do
    if Items[I] = SelRoot then
      SelIndex := I;
  if not NeedMore then
    for I := 0 to High(Items) do
      InPrimary[I] := True
  else
  begin
    Avail := Avail - 40;
    Used := 0;
    if SelIndex >= 0 then
    begin
      Used := Widths[SelIndex];
      InPrimary[SelIndex] := True; // also when it lies after the first item that does not fit
    end;
    for I := 0 to High(Items) do
    begin
      if I = SelIndex then
      begin
        InPrimary[I] := True;
        Continue;
      end;
      if Used + Widths[I] <= Avail then
      begin
        InPrimary[I] := True;
        Used := Used + Widths[I];
      end
      else
        Break; // keep the original order: everything after goes to More
    end;
    // Items after the first one that did not fit go to More (except the selected).
    for I := 0 to High(Items) do
      if not InPrimary[I] then
      begin
        for SelIndex := I + 1 to High(Items) do
          if (Items[SelIndex] <> SelRoot) then
            InPrimary[SelIndex] := False;
        Break;
      end;
    // Separators / headers at the end of the primary list are useless.
  end;
  for I := 0 to High(Items) do
  begin
    Item := Items[I];
    if InPrimary[I] then
    begin
      AddEntry(Item, ntpItem, X, Widths[I], False);
      X := X + Widths[I];
    end
    else if Item.Kind = nikItem then
      FOverflow := FOverflow + [Item];
  end;
  if NeedMore and (Length(FOverflow) > 0) then
    AddEntry(nil, ntpMore, X, 40, True);
  if FHover >= Length(FEntries) then
    FHover := -1;
  FPressed := -1;
end;

function TCWSFMXNavTopBar.EntryOf(const AItem: TCWSFMXNavItem): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FEntries) do
    if (FEntries[I].Item = AItem) and (AItem <> nil) then
      Exit(I);
  Result := -1;
end;

function TCWSFMXNavTopBar.MoreEntry: Integer;
var
  I: Integer;
begin
  for I := 0 to High(FEntries) do
    if FEntries[I].Part = ntpMore then
      Exit(I);
  Result := -1;
end;

function TCWSFMXNavTopBar.EntryAt(const X, Y: Single): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FEntries) do
    if FEntries[I].Rect.Contains(TPointF.Create(X, Y)) then
    begin
      if (FEntries[I].Item <> nil) and (FEntries[I].Item.Kind <> nikItem) then
        Exit(-1);
      Exit(I);
    end;
  Result := -1;
end;

procedure TCWSFMXNavTopBar.Paint;
var
  Pal: TCWSFMXPalette;
  I: Integer;
  E: TCWSFMXNavTopEntry;
  Item: TCWSFMXNavItem;
  Back, Fore: TAlphaColor;
  Hover, Pressed, Enabled: Boolean;
  O, X: Single;
  R: TRectF;
begin
  Pal := View.Palette;
  if not FTitleRect.IsEmpty then
    DrawWinUIText(Canvas, FTitleRect, View.PaneTitle, WinUITextFontFamily, WinUINavFontSize,
      TFontWeight.Semibold, Pal.TextFillPrimary, AbsoluteOpacity);
  for I := 0 to High(FEntries) do
  begin
    E := FEntries[I];
    Item := E.Item;
    O := AbsoluteOpacity;
    if not View.Enabled then
      O := O * DisabledOpacity;
    R := E.Rect;
    if (Item <> nil) and (Item.Kind = nikSeparator) then
    begin
      Canvas.Fill.Kind := TBrushKind.Solid;
      Canvas.Fill.Color := Pal.DividerStrokeDefault;
      X := R.Left - WinUINavItemInsetX + 3;
      Canvas.FillRect(TRectF.Create(X, (WinUINavTopBarHeight - 24) / 2, X + 1, (WinUINavTopBarHeight + 24) / 2),
        0, 0, AllCorners, O);
      Continue;
    end;
    if (Item <> nil) and (Item.Kind = nikHeader) then
    begin
      DrawWinUIText(Canvas, TRectF.Create(R.Left + 8, R.Top, R.Right, R.Bottom), Item.Text,
        WinUITextFontFamily, WinUINavFontSize, TFontWeight.Semibold, Pal.TextFillSecondary, O);
      Continue;
    end;
    Enabled := ((Item = nil) or Item.IsEffectivelyEnabled) and View.Enabled;
    Hover := Enabled and (I = FHover);
    Pressed := Enabled and (I = FPressed) and (FHover = FPressed);
    // Top: selected items have no background, only the pill.
    if Pressed then
      Back := Pal.SubtleFillTertiary
    else if Hover then
      Back := Pal.SubtleFillSecondary
    else
      Back := TAlphaColors.Null;
    if (Item <> nil) and not Item.IsEffectivelyEnabled then
      Fore := Pal.TextFillDisabled
    else if Pressed then
      Fore := Pal.TextFillSecondary
    else
      Fore := Pal.TextFillPrimary;
    FillRoundRect(Canvas, R, WinUINavItemRadius, Back, O);
    if E.Part = ntpMore then
    begin
      DrawWinUIText(Canvas, R, WinUINavGlyphMore, WinUISymbolFontFamily, 16, TFontWeight.Regular,
        Fore, O, TTextAlign.Center);
      Continue;
    end;
    if View.IsFocused and View.FKeyboardFocus and (View.FocusedItem = Item) and (View.FFocusPart = nil) then
    begin
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Thickness := 2;
      Canvas.Stroke.Color := Pal.FocusStrokeOuter;
      Canvas.DrawRect(TRectF.Create(R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom - 1), WinUINavItemRadius, WinUINavItemRadius, AllCorners, O);
    end;
    if E.IconOnly or (Item.Text = '') then
    begin
      View.DrawItemIcon(Canvas, Item, R.CenterPoint, Fore, O);
      Continue;
    end;
    X := R.Left + 12;
    if Item.HasIcon then
    begin
      View.DrawItemIcon(Canvas, Item, TPointF.Create(X + 8, R.CenterPoint.Y), Fore, O);
      X := X + 16 + 8;
    end;
    DrawWinUIText(Canvas, TRectF.Create(X, R.Top - 1, R.Right - 12 - IfThen(Item.HasChildren, 24, 0), R.Bottom + 1),
      Item.Text, WinUITextFontFamily, WinUINavFontSize, TFontWeight.Regular, Fore, O);
    if Item.HasChildren then
      DrawNavChevron(Canvas, TPointF.Create(R.Right - 20, R.CenterPoint.Y), 0, Fore, O);
  end;
end;

procedure TCWSFMXNavTopBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if Button <> TMouseButton.mbLeft then
    Exit;
  FPressed := EntryAt(X, Y);
  if (FPressed >= 0) and (FEntries[FPressed].Item <> nil) and
    not FEntries[FPressed].Item.IsEffectivelyEnabled then
    FPressed := -1;
  View.FKeyboardFocus := False;
  View.FFocusPart := nil;
  if View.CanFocus and not View.IsFocused then
  begin
    View.FPointerFocus := True;
    try
      View.SetFocus;
    finally
      View.FPointerFocus := False;
    end;
  end;
  Repaint;
end;

procedure TCWSFMXNavTopBar.MouseMove(Shift: TShiftState; X, Y: Single);
var
  H: Integer;
begin
  inherited;
  H := EntryAt(X, Y);
  if H <> FHover then
  begin
    FHover := H;
    if (H >= 0) and (FEntries[H].Item <> nil) and (FEntries[H].IconOnly or (FEntries[H].Item.Hint <> '')) then
    begin
      if FEntries[H].Item.Hint <> '' then
        Hint := FEntries[H].Item.Hint
      else
        Hint := FEntries[H].Item.Text;
      ShowHint := Hint <> '';
    end
    else
      ShowHint := False;
    Repaint;
  end;
end;

procedure TCWSFMXNavTopBar.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  P, H: Integer;
begin
  inherited;
  if Button <> TMouseButton.mbLeft then
    Exit;
  P := FPressed;
  FPressed := -1;
  Repaint;
  H := EntryAt(X, Y);
  if (P < 0) or (H <> P) then
    Exit;
  if FEntries[P].Part = ntpMore then
  begin
    if View.FFlyout.Visible and (View.FFlyoutItem = nil) then
      View.CloseFlyout
    else
      View.OpenOverflow;
  end
  else
    View.InvokeItem(FEntries[P].Item);
end;

procedure TCWSFMXNavTopBar.DoMouseLeave;
begin
  inherited;
  FHover := -1;
  Repaint;
end;

{ ===========================================================================
  TCWSFMXNavFlyout
  =========================================================================== }

constructor TCWSFMXNavFlyout.CreateFlyout(const AView: TCWSFMXNavigationView; const AParent: TFmxObject);
begin
  CreatePart(AView, AParent);
  HitTest := True;
  FScroll := TCWSFMXScrollBox.Create(Self);
  FScroll.Stored := False;
  FScroll.Locked := True;
  FScroll.Parent := Self;
  FScroll.ScrollDirections := TCustomScrollBox.TScrollDirections.Vertical;
  // The whole flyout is the hover area of its list.
  FScroll.PointerArea := Self;
  FScroll.OnViewportPositionChange := AView.ScrollChanged;
  FList := TCWSFMXNavList.CreateList(AView, FScroll, nlkFlyout);
  Visible := False;
end;

destructor TCWSFMXNavFlyout.Destroy;
begin
  FShadow.Free;
  inherited;
end;

function TCWSFMXNavFlyout.DoGetUpdateRect: TRectF;
var
  E: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  if not Result.IsEmpty then
  begin
    E := TCWSFMXBoxShadow.Extent(WinUIFlyoutShadow(False));
    Result.Inflate(E.Left * AbsoluteScale.X, E.Top * AbsoluteScale.Y,
      E.Right * AbsoluteScale.X, E.Bottom * AbsoluteScale.Y);
  end;
end;

procedure TCWSFMXNavFlyout.Paint;
var
  Pal: TCWSFMXPalette;
  Dark: Boolean;
begin
  Pal := View.Palette;
  Dark := IsDarkPalette(Pal);
  // FlyoutPresenter: acrylic (solid fallback), 1 dp SurfaceStrokeColorFlyout,
  // radius 8, WinUIFlyoutShadow.
  if FShadow = nil then
    FShadow := TCWSFMXBoxShadow.Create;
  FShadow.Draw(Canvas, LocalRect, FlyoutRadius, WinUIFlyoutShadow(Dark), AbsoluteOpacity);
  DrawRoundRectBorder(Canvas, LocalRect, TCWSFMXCornerRadii.Uniform(FlyoutRadius), TRectF.Create(1, 1, 1, 1),
    Pal.AcrylicBackgroundFillDefaultFallback, Pal.SurfaceStrokeFlyout, AbsoluteOpacity);
end;

{ ===========================================================================
  TCWSFMXNavDismissLayer / TCWSFMXNavIndicator
  =========================================================================== }

procedure TCWSFMXNavDismissLayer.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  FDown := True;
  // A flyout closes on press; the overlay pane on release (WinUI light dismiss).
  if View.FFlyout.Visible then
  begin
    View.CloseFlyout;
    FDown := False;
  end;
end;

procedure TCWSFMXNavDismissLayer.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FDown then
  begin
    FDown := False;
    if View.IsOverlayMode and View.PaneOpen then
      View.ClosePane(True);
  end;
end;

{ TCWSFMXNavContent }

destructor TCWSFMXNavContent.Destroy;
begin
  FClip.Free;
  FreeShot;
  inherited;
end;

procedure TCWSFMXNavContent.FreeShot;
begin
  FreeAndNil(FShot);
end;

procedure TCWSFMXNavContent.SetCornerRadius(const Value: Single);
begin
  if not SameValue(FCornerRadius, Value) then
  begin
    FCornerRadius := Value;
    Repaint;
  end;
end;

procedure TCWSFMXNavContent.PaintChildren;
var
  Radii: TCWSFMXCornerRadii;
  Clip: TCWSFMXRoundedClip;
begin
  if FClip = nil then
    FClip := TCWSFMXRoundedClip.Create;
  if (FShot <> nil) and not InPaintTo then
  begin
    { The inline pane moves (BeginContentShot): the bitmap of the content,
      rounded corner included, slides with the pane edge; the controls keep
      their final bounds and are not painted. Clipped to the content card up
      to the right edge of the view, with the rounded corner of the card. }
    if (FCornerRadius > 0) and (FShotClip.Width > FCornerRadius) and (FShotClip.Height > FCornerRadius) then
      Radii := TCWSFMXCornerRadii.Create(FCornerRadius, 0, 0, 0)
    else
      Radii := TCWSFMXCornerRadii.Uniform(0);
    FClip.BeginClip(Canvas, AbsoluteMatrix, FShotClip, TRectF.Create(FShotClip.Left, FShotClip.Top,
      FShotClip.Right + FCornerRadius, FShotClip.Bottom + FCornerRadius), Radii);
    try
      Canvas.SetMatrix(AbsoluteMatrix);
      CWSFMXDrawSnapshot(Canvas, FShot, TPointF.Create(FShotX, 0), 1);
    finally
      FClip.EndClip;
    end;
    Exit;
  end;
  { The rounded corner of the ContentGrid clips the page too (a page that
    scrolls under it, a page with a background of its own). Only the top-left
    corner is rounded: the shape reaches past the other three edges. }
  { ClipChildren is off: FMX would clip with a layer of the whole content
    area (about 5 ms a frame at 4K); BeginClip uses one rounded layer, or a
    plain axis aligned clip when the corner is square. }
  if (FCornerRadius > 0) and (Width > FCornerRadius) and (Height > FCornerRadius) then
    Radii := TCWSFMXCornerRadii.Create(FCornerRadius, 0, 0, 0)
  else
    Radii := TCWSFMXCornerRadii.Uniform(0);
  // Painted into a bitmap (snapshot): a clip of its own, so the layer FClip
  // keeps for the window stays.
  if InPaintTo then
    Clip := TCWSFMXRoundedClip.Create
  else
    Clip := FClip;
  try
    Clip.BeginClip(Canvas, AbsoluteMatrix, LocalRect,
      TRectF.Create(0, 0, Width + FCornerRadius, Height + FCornerRadius), Radii);
    try
      inherited;
    finally
      Clip.EndClip;
    end;
  finally
    if Clip <> FClip then
      Clip.Free;
  end;
end;

procedure TCWSFMXNavIndicator.Paint;
begin
  View.PaintPill(Canvas);
end;

{ ===========================================================================
  TCWSFMXNavigationView
  =========================================================================== }

constructor TCWSFMXNavigationView.Create(AOwner: TComponent);
begin
  inherited;
  FMenuItems := TCWSFMXNavItems.Create(Self);
  FFooterMenuItems := TCWSFMXNavItems.Create(Self);
  FSettingsItem := TCWSFMXNavItem.Create(nil);
  FSettingsItem.FView := Self;
  FSettingsItem.FText := 'Settings';
  FSettingsItem.FIcon.Glyph := WinUINavGlyphSettings;
  FSettingsText := 'Settings';
  FSearchPlaceholder := 'Search';
  FPaneDisplayMode := npdAuto;
  FOpenPaneLength := WinUINavOpenPaneLength;
  FCompactPaneLength := WinUINavCompactPaneLength;
  FCompactThreshold := WinUINavCompactThreshold;
  FExpandedThreshold := WinUINavExpandedThreshold;
  FShowPane := True;
  FShowPaneToggleButton := True;
  FShowBackButton := True;
  FShowSettings := True;
  FShowSearchBox := True;
  FShowContentBackground := True;
  FAlwaysShowHeader := True;
  FAnimations := True;
  FPaneOpen := True;
  FPaneProgress := 1;
  FPaneFull := True;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  // 800 dp wide: LeftCompact in Auto mode, so a freshly dropped control shows
  // its pane strip in the designer (640 would be Minimal: only the buttons).
  SetBounds(0, 0, 800, 480);
  CreateParts;
  FTimer := TCWSFMXAnimationTimer.Create(Self);
  FTimer.OnTimer := TimerTick;
  // The size above was set before the parts existed: lay them out now. A
  // control dropped in the designer gets no resize afterwards (only a new
  // position), streamed controls are laid out again in Loaded.
  UpdateDisplayMode(True);
end;

destructor TCWSFMXNavigationView.Destroy;
begin
  // Calls queued by ItemRemoving / SearchButtonClick must not run on a freed view.
  TThread.RemoveQueuedEvents(ItemsChanged);
  TThread.RemoveQueuedEvents(FocusSearch);
  FreeAndNil(FTimer);
  FreeAndNil(FListeners);
  FSelected := nil;
  FPillItem := nil;
  FFocused := nil;
  FFlyoutItem := nil;
  inherited;
  FreeAndNil(FMenuItems);
  FreeAndNil(FFooterMenuItems);
  FreeAndNil(FSettingsItem);
end;

procedure TCWSFMXNavigationView.CreateParts;

  function NewScroll(const AParent: TFmxObject): TCWSFMXScrollBox;
  begin
    Result := TCWSFMXScrollBox.Create(Self);
    Result.Stored := False;
    Result.Locked := True;
    Result.Parent := AParent;
    Result.ScrollDirections := TCustomScrollBox.TScrollDirections.Vertical;
    // Hovering anywhere over the pane lights the bars of both lists.
    Result.PointerArea := FPane;
    Result.OnViewportPositionChange := ScrollChanged;
  end;

begin
  FCreatingParts := True;
  try
    // Z-order: content, dismiss layer, pane, top bar, buttons, indicator, flyout.
    FContent := TCWSFMXNavContent.Create(Self);
    FContent.Stored := False;
    FContent.Locked := True;
    FContent.HitTest := False;
    // Clipped in TCWSFMXNavContent.PaintChildren without the FMX layer.
    FContent.ClipChildren := False;
    FContent.Parent := Self;

    FDismiss := TCWSFMXNavDismissLayer.CreatePart(Self, Self);
    FDismiss.HitTest := True;
    FDismiss.Visible := False;

    FShadow := TCWSFMXNavShadow.CreatePart(Self, Self);
    FShadow.HitTest := False;
    FShadow.Visible := False;

    FPane := TCWSFMXNavPane.CreatePart(Self, Self);
    FPane.ClipChildren := True;
    FPane.HitTest := False;
    FMenuScroll := NewScroll(FPane);
    FMenuList := TCWSFMXNavList.CreateList(Self, FMenuScroll, nlkMenu);
    FFooterScroll := NewScroll(FPane);
    FFooterList := TCWSFMXNavList.CreateList(Self, FFooterScroll, nlkFooter);
    FSearch := TCWSFMXNavSearchBox.CreateBox(Self, FPane);
    FSearchButton := TCWSFMXNavButton.CreatePart(Self, FPane);
    FSearchButton.Glyph := WinUINavGlyphSearch;
    FSearchButton.Inset := TRectF.Create(4, 2, 4, 2);
    FSearchButton.HitTest := True;
    FSearchButton.OnClick := SearchButtonClick;

    FTopBar := TCWSFMXNavTopBar.CreatePart(Self, Self);
    FTopBar.HitTest := True;
    FTopBar.FHover := -1;
    FTopBar.FPressed := -1;
    FTopBar.Visible := False;

    FBackButton := TCWSFMXNavButton.CreatePart(Self, Self);
    FBackButton.Glyph := WinUINavGlyphBack;
    FBackButton.Inset := TRectF.Create(4, 2, 4, 2);
    FBackButton.HitTest := True;
    FBackButton.Enabled := False;
    FBackButton.OnClick := BackClick;

    FToggleButton := TCWSFMXNavButton.CreatePart(Self, Self);
    FToggleButton.Glyph := WinUINavGlyphMenu;
    FToggleButton.Inset := TRectF.Create(4, 2, 4, 2);
    FToggleButton.HitTest := True;
    FToggleButton.OnClick := ToggleClick;

    FIndicator := TCWSFMXNavIndicator.CreatePart(Self, Self);
    FIndicator.HitTest := False;

    FFlyout := TCWSFMXNavFlyout.CreateFlyout(Self, Self);
  finally
    FCreatingParts := False;
  end;
end;

function TCWSFMXNavigationView.GetTabList: ITabList;
begin
  if FContent <> nil then
    Result := FContent.GetTabList
  else
    Result := inherited GetTabList;
end;

procedure TCWSFMXNavigationView.DoAddObject(const AObject: TFmxObject);
begin
  if not FCreatingParts and (FContent <> nil) and (AObject <> FContent) and
    not (AObject is TCWSFMXNavPart) and not (AObject is TEffect) and not (AObject is TAnimation) then
    FContent.AddObject(AObject)
  else
    inherited;
end;

procedure TCWSFMXNavigationView.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FListeners <> nil) then
    FListeners.Remove(AComponent);
  if (Operation = opRemove) and (AComponent = FImages) then
  begin
    FImages := nil;
    RepaintAll;
  end;
end;

procedure TCWSFMXNavigationView.Loaded;
begin
  inherited;
  if FPendingSelected <> nil then
  begin
    FSelected := FPendingSelected;
    FPendingSelected := nil;
  end;
  FSettingsItem.FText := FSettingsText;
  FSearch.Edit.TextPrompt := FSearchPlaceholder;
  FDisplayModeKnown := False;
  UpdateDisplayMode(True);
  RebuildLists;
  LayoutParts;
  UpdatePill(False);
end;

procedure TCWSFMXNavigationView.BeginUpdate;
begin
  inherited;
  Inc(FUpdating);
end;

procedure TCWSFMXNavigationView.EndUpdate;
begin
  inherited;
  if FUpdating > 0 then
  begin
    Dec(FUpdating);
    if FUpdating = 0 then
      ItemsChanged;
  end;
end;

{ --- Properties ------------------------------------------------------------ }

function TCWSFMXNavigationView.IsOpenPaneLengthStored: Boolean;
begin
  Result := not SameValue(FOpenPaneLength, WinUINavOpenPaneLength);
end;

function TCWSFMXNavigationView.IsCompactPaneLengthStored: Boolean;
begin
  Result := not SameValue(FCompactPaneLength, WinUINavCompactPaneLength);
end;

function TCWSFMXNavigationView.IsCompactThresholdStored: Boolean;
begin
  Result := not SameValue(FCompactThreshold, WinUINavCompactThreshold);
end;

function TCWSFMXNavigationView.IsExpandedThresholdStored: Boolean;
begin
  Result := not SameValue(FExpandedThreshold, WinUINavExpandedThreshold);
end;

function TCWSFMXNavigationView.IsSearchPlaceholderStored: Boolean;
begin
  Result := FSearchPlaceholder <> 'Search';
end;

function TCWSFMXNavigationView.IsSettingsTextStored: Boolean;
begin
  Result := FSettingsText <> 'Settings';
end;

procedure TCWSFMXNavigationView.SetMenuItems(const Value: TCWSFMXNavItems);
begin
  FMenuItems.Assign(Value);
end;

procedure TCWSFMXNavigationView.SetFooterMenuItems(const Value: TCWSFMXNavItems);
begin
  FFooterMenuItems.Assign(Value);
end;

procedure TCWSFMXNavigationView.SetImages(const Value: TCustomImageList);
begin
  if FImages <> Value then
  begin
    if FImages <> nil then
      FImages.RemoveFreeNotification(Self);
    FImages := Value;
    if FImages <> nil then
      FImages.FreeNotification(Self);
    ItemsChanged;
  end;
end;

procedure TCWSFMXNavigationView.SetPaneDisplayMode(const Value: TCWSFMXNavPaneDisplayMode);
begin
  if FPaneDisplayMode <> Value then
  begin
    FPaneDisplayMode := Value;
    if csLoading in ComponentState then
      Exit;
    CloseFlyout;
    UpdateDisplayMode(False);
    ItemsChanged;
    UpdatePill(False);
  end;
end;

procedure TCWSFMXNavigationView.SetPaneStyle(const Value: TCWSFMXNavPaneStyle);
begin
  if FPaneStyle <> Value then
  begin
    FPaneStyle := Value;
    if csLoading in ComponentState then
      Exit;
    CloseFlyout;
    // The mode may stay Compact while the rows and the pane change.
    FDisplayModeKnown := False;
    UpdateDisplayMode(False);
    ItemsChanged;
    UpdatePill(False);
  end;
end;

function TCWSFMXNavigationView.IsStoreStyle: Boolean;
begin
  Result := FPaneStyle = npsStore;
end;

function TCWSFMXNavigationView.RailLength: Single;
begin
  if FPaneStyle = npsStore then
    Result := WinUIRailItemWidth
  else
    Result := FCompactPaneLength;
end;

procedure TCWSFMXNavigationView.SetOpenPaneLength(const Value: Single);
begin
  if not SameValue(FOpenPaneLength, Value) then
  begin
    FOpenPaneLength := Max(0, Value);
    LayoutParts;
  end;
end;

procedure TCWSFMXNavigationView.SetCompactPaneLength(const Value: Single);
begin
  if not SameValue(FCompactPaneLength, Value) then
  begin
    FCompactPaneLength := Max(0, Value);
    LayoutParts;
  end;
end;

procedure TCWSFMXNavigationView.SetCompactThreshold(const Value: Single);
begin
  if not SameValue(FCompactThreshold, Value) then
  begin
    FCompactThreshold := Value;
    if not (csLoading in ComponentState) then
      UpdateDisplayMode(False);
  end;
end;

procedure TCWSFMXNavigationView.SetExpandedThreshold(const Value: Single);
begin
  if not SameValue(FExpandedThreshold, Value) then
  begin
    FExpandedThreshold := Value;
    if not (csLoading in ComponentState) then
      UpdateDisplayMode(False);
  end;
end;

function TCWSFMXNavigationView.GetBoolProp(const AIndex: Integer): Boolean;
begin
  case AIndex of
    0: Result := FShowPane;
    1: Result := FShowPaneToggleButton;
    2: Result := FShowBackButton;
    3: Result := FBackEnabled;
    4: Result := FShowSettings;
    5: Result := FShowSearchBox;
    6: Result := FShowContentBackground;
    7: Result := FAlwaysShowHeader;
    8: Result := FAnimations;
    9: Result := FShowFooterSeparator;
  else
    Result := False;
  end;
end;

procedure TCWSFMXNavigationView.SetBoolProp(const AIndex: Integer; const Value: Boolean);
begin
  if GetBoolProp(AIndex) = Value then
    Exit;
  case AIndex of
    0: FShowPane := Value;
    1: FShowPaneToggleButton := Value;
    2: FShowBackButton := Value;
    3: FBackEnabled := Value;
    4: FShowSettings := Value;
    5: FShowSearchBox := Value;
    6: FShowContentBackground := Value;
    7: FAlwaysShowHeader := Value;
    8: FAnimations := Value;
    9: FShowFooterSeparator := Value;
  end;
  if AIndex = 3 then
    FBackButton.Enabled := Value;
  if not (csLoading in ComponentState) then
  begin
    ItemsChanged;
    Repaint;
  end;
end;

procedure TCWSFMXNavigationView.DefineProperties(Filer: TFiler);
begin
  inherited;
  // Removed option: read and ignored, never written back.
  Filer.DefineProperty('AutoHideScrollBar', ReadAutoHide, nil, False);
end;

procedure TCWSFMXNavigationView.ReadAutoHide(Reader: TReader);
begin
  Reader.ReadBoolean;
end;

procedure TCWSFMXNavigationView.SetPaneTitle(const Value: string);
begin
  if FPaneTitle <> Value then
  begin
    FPaneTitle := Value;
    LayoutParts;
    RepaintAll;
  end;
end;

procedure TCWSFMXNavigationView.SetHeader(const Value: string);
begin
  if FHeader <> Value then
  begin
    FHeader := Value;
    LayoutParts;
    Repaint;
  end;
end;

procedure TCWSFMXNavigationView.SetSearchPlaceholder(const Value: string);
begin
  FSearchPlaceholder := Value;
  FSearch.Edit.TextPrompt := Value;
end;

procedure TCWSFMXNavigationView.SetSettingsText(const Value: string);
begin
  if FSettingsText <> Value then
  begin
    FSettingsText := Value;
    FSettingsItem.FText := Value;
    ItemsChanged;
  end;
end;

function TCWSFMXNavigationView.GetSearchText: string;
begin
  Result := FSearch.Edit.Text;
end;

procedure TCWSFMXNavigationView.SetSearchText(const Value: string);
begin
  FSearch.Edit.Text := Value;
end;

function TCWSFMXNavigationView.GetIsSettingsSelected: Boolean;
begin
  Result := (FSelected <> nil) and (FSelected = FSettingsItem);
end;

procedure TCWSFMXNavigationView.SetPaneOpen(const Value: Boolean);
begin
  if csLoading in ComponentState then
  begin
    FPaneOpen := Value;
    FPaneProgress := Ord(Value);
    FPaneFull := Value;
    Exit;
  end;
  if Value then
    OpenPane
  else
    ClosePane;
end;

procedure TCWSFMXNavigationView.SetSelectedItem(const Value: TCWSFMXNavItem);
begin
  if FSelected = Value then
    Exit;
  if (Value <> nil) and (Value.Kind <> nikItem) then
    Exit;
  FSelected := Value;
  if FDisplayMode = ndmTop then
    FTopBar.LayoutBar; // the selected item must be visible in the bar
  RepaintAll;
  UpdatePill(True);
  if csLoading in ComponentState then
    Exit;
  NotifySelectionListeners;
  if Assigned(FOnSelectionChanged) then
    FOnSelectionChanged(Self, FSelected);
end;

procedure TCWSFMXNavigationView.AddNavigationListener(const AListener: TComponent);
begin
  if (AListener = nil) or not Supports(AListener, ICWSFMXNavigationListener) then
    Exit;
  if FListeners = nil then
    FListeners := TList<TComponent>.Create;
  if FListeners.IndexOf(AListener) < 0 then
  begin
    FListeners.Add(AListener);
    AListener.FreeNotification(Self);
  end;
end;

procedure TCWSFMXNavigationView.RemoveNavigationListener(const AListener: TComponent);
begin
  if (FListeners <> nil) and (FListeners.Remove(AListener) >= 0) then
    AListener.RemoveFreeNotification(Self);
end;

function TCWSFMXNavigationView.ListenerSnapshot: TArray<ICWSFMXNavigationListener>;
var
  L: ICWSFMXNavigationListener;
  C: TComponent;
begin
  // A copy: a listener may add or remove listeners while it is called.
  Result := nil;
  if FListeners = nil then
    Exit;
  for C in FListeners do
    if Supports(C, ICWSFMXNavigationListener, L) then
      Result := Result + [L];
end;

procedure TCWSFMXNavigationView.NotifySelectionListeners;
var
  L: ICWSFMXNavigationListener;
begin
  for L in ListenerSnapshot do
    L.NavSelectionChanged(Self, FSelected);
end;

{ --- Palette --------------------------------------------------------------- }

function TCWSFMXNavigationView.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXNavigationView.PaletteChanged;
begin
  FPaletteValid := False;
  FSearch.Restyle;
  RepaintAll;
end;

procedure TCWSFMXNavigationView.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXNavigationView.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXNavigationView.EnabledChanged;
begin
  inherited;
  RepaintAll;
end;

procedure TCWSFMXNavigationView.RepaintAll;
begin
  Repaint;
  if FPane <> nil then
  begin
    FPane.Repaint;
    FMenuList.Repaint;
    FFooterList.Repaint;
    FTopBar.Repaint;
    FToggleButton.Repaint;
    FBackButton.Repaint;
    FSearchButton.Repaint;
    FSearch.Repaint;
    FIndicator.Repaint;
    FFlyout.Repaint;
    FFlyout.List.Repaint;
  end;
end;

{ --- Display mode and layout ----------------------------------------------- }

function TCWSFMXNavigationView.ResolveDisplayMode: TCWSFMXNavDisplayMode;
begin
  // The Store rail is a closed compact pane that never opens.
  if FPaneStyle = npsStore then
    Exit(ndmCompact);
  case FPaneDisplayMode of
    npdLeft: Result := ndmExpanded;
    npdLeftCompact: Result := ndmCompact;
    npdLeftMinimal: Result := ndmMinimal;
    npdTop: Result := ndmTop;
  else
    if Width >= FExpandedThreshold then
      Result := ndmExpanded
    else if (Width > 0) and (Width < FCompactThreshold) then
      Result := ndmMinimal
    else
      Result := ndmCompact;
  end;
end;

procedure TCWSFMXNavigationView.UpdateDisplayMode(const AInitial: Boolean);
var
  NewMode: TCWSFMXNavDisplayMode;
  Changed, WasOpen, Cancel: Boolean;
begin
  if (FPane = nil) or FCreatingParts then
    Exit;
  NewMode := ResolveDisplayMode;
  Changed :=not FDisplayModeKnown or (NewMode <> FDisplayMode);
  if not Changed then
  begin
    LayoutParts;
    Exit;
  end;
  WasOpen := FPaneOpen and FDisplayModeKnown and (FDisplayMode <> ndmTop);
  FDisplayMode := NewMode;
  FDisplayModeKnown := True;
  CloseFlyout;
  // NavigationView::UpdateAdaptiveLayout: Expanded opens the pane (unless the
  // user closed it), Compact / Minimal close it. No animation.
  case NewMode of
    ndmExpanded:
      if AInitial then
        SetPaneState(FPaneOpen, False)
      else
        SetPaneState(not FWasForceClosed, False);
    ndmCompact, ndmMinimal:
      SetPaneState(False, False);
    ndmTop:
      SetPaneState(False, False);
  end;
  // WinUI closes / opens the pane through ClosePane / OpenPane: raise the events.
  if not AInitial and not (csLoading in ComponentState) then
  begin
    if WasOpen and not FPaneOpen then
    begin
      Cancel := False;
      if Assigned(FOnPaneClosing) then
        FOnPaneClosing(Self, Cancel); // a forced close: Cancel is ignored
      if Assigned(FOnPaneClosed) then
        FOnPaneClosed(Self);
    end
    else if not WasOpen and FPaneOpen then
    begin
      if Assigned(FOnPaneOpening) then
        FOnPaneOpening(Self);
      if Assigned(FOnPaneOpened) then
        FOnPaneOpened(Self);
    end;
  end;
  if NewMode = ndmTop then
  begin
    if FSearch.Parent <> FTopBar then
      FSearch.Parent := FTopBar;
  end
  else if FSearch.Parent <> FPane then
    FSearch.Parent := FPane;
  RebuildLists;
  LayoutParts;
  UpdatePill(False);
  if not AInitial or not (csLoading in ComponentState) then
    if Assigned(FOnDisplayModeChanged) then
      FOnDisplayModeChanged(Self);
end;

function TCWSFMXNavigationView.EffectiveOpenLength: Single;
begin
  Result := Max(0, Min(Width, FOpenPaneLength));
  Result := Max(Result, RailLength);
end;

function TCWSFMXNavigationView.PaneEased: Single;
var
  T: Single;
begin
  if not FPaneAnimating then
    Exit(FPaneProgress);
  // Not started yet: the first frame shows the start position.
  if FPaneStart = 0 then
    Exit(FPaneFrom);
  T := Clamp01((NowMs - FPaneStart) / FPaneDuration);
  if FPaneInline then
    Result := FPaneFrom + (Ord(FPaneOpen) - FPaneFrom) * EaseInline(T)
  else
    Result := FPaneFrom + (Ord(FPaneOpen) - FPaneFrom) * EaseOverlay(T);
end;

function TCWSFMXNavigationView.IsOverlayMode: Boolean;
begin
  Result := FDisplayMode in [ndmCompact, ndmMinimal];
end;

function TCWSFMXNavigationView.ShowHeaderNow: Boolean;
begin
  Result := (FHeader <> '') and (FAlwaysShowHeader or (FDisplayMode = ndmMinimal));
end;

function TCWSFMXNavigationView.HeaderHeight: Single;
begin
  if ShowHeaderNow then
    Result := 44 + 36 // NavigationViewHeaderMargin top 44, MinHeight 36
  else
    Result := 0;
end;

function TCWSFMXNavigationView.ContentRect: TRectF;
var
  L, C, E: Single;
begin
  L := EffectiveOpenLength;
  C := RailLength;
  Result := LocalRect;
  if FDisplayMode = ndmTop then
    Result.Top := WinUINavTopBarHeight
  else if FShowPane then
    case FDisplayMode of
      ndmExpanded:
        begin
          // FPaneProgress: one value per tick, so the content and the pane
          // edge move together.
          E := FPaneProgress;
          Result.Left := C + (L - C) * E;
        end;
      ndmCompact:
        Result.Left := C;
    end;
end;

function TCWSFMXNavigationView.ContentBounds(const ACR: TRectF): TRectF;
var
  Side: Single;
begin
  Side := IfThen(FShowContentBackground and (FDisplayMode in [ndmCompact, ndmExpanded]), 1, 0);
  Result := TRectF.Create(ACR.Left + Side, ACR.Top + IfThen(FShowContentBackground, 1, 0) + HeaderHeight, 0, 0);
  Result.Width := Max(0, ACR.Width - Side);
  Result.Height := Max(0, ACR.Height - IfThen(FShowContentBackground, 1, 0) - HeaderHeight);
end;

procedure TCWSFMXNavigationView.Resize;
begin
  inherited;
  if not (csLoading in ComponentState) then
    UpdateDisplayMode(False);
end;

procedure TCWSFMXNavigationView.RebuildLists;
var
  H: Single;
begin
  if FMenuList = nil then
    Exit;
  FMenuList.Compact := (FDisplayMode in [ndmCompact, ndmExpanded]) and not FPaneFull;
  FFooterList.Compact := FMenuList.Compact;
  FMenuList.Rebuild;
  FFooterList.Rebuild;
  if FFlyout.Visible then
  begin
    FFlyout.List.Rebuild;
    // Grand-children expanded inside the flyout: resize it to the new rows.
    H := Min(FFlyout.List.ContentHeight + 2 * FlyoutPadding + 2, Height - 8);
    FFlyout.SetBounds(FFlyout.Position.X, Max(4, Min(FFlyout.Position.Y, Height - H - 4)), FFlyout.Width, H);
    FFlyout.FScroll.SetBounds(1, 1 + FlyoutPadding, FFlyout.Width - 2, H - 2 - 2 * FlyoutPadding);
    FFlyout.List.SetBounds(0, 0, FFlyout.Width - 2, FFlyout.List.ContentHeight);
    FFlyout.FScroll.RealignContent;
  end;
end;

procedure TCWSFMXNavigationView.LayoutPane(const AFullWidth: Single);
var
  Y, Bottom, H, MenuH, FooterH, W, BtnRows, Gap: Single;
  ListWidth: Single;
begin
  ListWidth := AFullWidth;
  // Rows above the lists: buttons area, search. PaneContentGrid margin -1,3
  // (spec 1.4): the rows start at 3; the buttons float at 4 (ButtonHolderGrid).
  Y := 3;
  BtnRows := 0;
  if FPaneStyle = npsStore then
  begin
    // Microsoft Store: the first item starts at the top of the content card,
    // the last footer item ends at the bottom; no buttons, no search.
    FSearch.Visible := False;
    FSearchButton.Visible := False;
    Y := 0;
    Bottom := FPane.Height;
  end
  else
  begin
    if FDisplayMode = ndmMinimal then
    begin
      if FShowPaneToggleButton or FShowBackButton or (FPaneTitle <> '') then
        BtnRows := 40;
    end
    else
    begin
      if FShowBackButton then
        BtnRows := BtnRows + 40;
      if FShowPaneToggleButton or (FPaneTitle <> '') then
        BtnRows := BtnRows + 40;
    end;
    Y := Y + BtnRows;
    FSearch.Visible := FShowSearchBox and FPaneFull;
    FSearchButton.Visible := FShowSearchBox and not FPaneFull;
    if FShowSearchBox then
    begin
      if FPaneFull then
        FSearch.SetBounds(16, Y + (SearchRowHeight - SearchBoxHeight) / 2, Max(0, ListWidth - 32), SearchBoxHeight)
      else
        FSearchButton.SetBounds(0, Y, RailLength, SearchRowHeight);
      Y := Y + SearchRowHeight + SearchRowBottom;
    end;
    if BtnRows = 0 then
      Y := Max(Y, 3);
    Bottom := FPane.Height - 3;
  end;
  H := Max(0, Bottom - Y);
  MenuH := FMenuList.ContentHeight;
  FooterH := FFooterList.ContentHeight;
  // A divider between the two lists only when the user asked for one; it
  // needs a 3 px gap between the menu list and the footer list.
  if FShowFooterSeparator and (MenuH > 0) and (FooterH > 0) then
    Gap := 3
  else
    Gap := 0;
  // NavigationView::UpdatePaneLayout
  if FooterH = 0 then
    MenuH := H
  else if MenuH = 0 then
    FooterH := Min(FooterH, H)
  else if H >= MenuH + FooterH + Gap then
    MenuH := H - FooterH - Gap
  else
  begin
    if MenuH <= H / 2 then
      FooterH := H - MenuH - Gap
    else if FooterH <= H / 2 then
      MenuH := H - FooterH - Gap
    else
    begin
      MenuH := (H - Gap) / 2;
      FooterH := (H - Gap) / 2;
    end;
  end;
  FMenuScroll.SetBounds(0, Y, ListWidth, Max(0, MenuH));
  W := ListWidth;
  FMenuList.SetBounds(0, 0, W, FMenuList.ContentHeight);
  if Gap > 0 then
    FListSeparatorY := Bottom - FooterH - 2
  else
    FListSeparatorY := 0;
  FFooterScroll.Visible := FFooterList.ContentHeight > 0;
  FFooterScroll.SetBounds(0, Bottom - FooterH, ListWidth, Max(0, FooterH));
  FFooterList.SetBounds(0, 0, W, FFooterList.ContentHeight);
  FMenuScroll.RealignContent;
  FFooterScroll.RealignContent;
  // Footer list anchored to the bottom (VerticalAnchorRatio = 1).
end;

procedure TCWSFMXNavigationView.LayoutParts(const AFrame: Boolean);
var
  L, C, E, PaneX, PaneW: Single;
  CR, CB: TRectF;
  ShowButtons: Boolean;
  ToggleW: Single;
begin
  if FLayingOut or (FPane = nil) or (csDestroying in ComponentState) then
    Exit;
  FLayingOut := True;
  try
    L := EffectiveOpenLength;
    C := RailLength;
    E := FPaneProgress;
    CR := ContentRect;
    // Content area (below the header).
    CB := ContentBounds(CR);
    if FContent.FShot <> nil then
    begin
      if AFrame then
      begin
        // A frame of the inline pane: the content keeps its (final) bounds,
        // its bitmap moves to where the content would be now.
        FContent.FShotX := CB.Left - FContent.Position.X;
        FContent.FShotClip := TRectF.Create(FContent.FShotX, CB.Top - FContent.Position.Y,
          FContent.FShotX + CB.Width, CB.Top - FContent.Position.Y + CB.Height);
      end
      else
        // A full layout (the end, a resize, a new target): the live content.
        FContent.FreeShot;
    end;
    if FContent.FShot = nil then
      FContent.SetBounds(CB.Left, CB.Top, CB.Width, CB.Height);
    // Inner edge of the 8 px corner behind the 1 px border; the header (when
    // shown) lies in that corner instead.
    if FShowContentBackground and (FDisplayMode in [ndmCompact, ndmExpanded]) and (HeaderHeight = 0) then
      FContent.CornerRadius := WinUINavContentCornerRadius - 1
    else
      FContent.CornerRadius := 0;

    if FDisplayMode = ndmTop then
    begin
      FPane.Visible := False;
      FShadow.Visible := False;
      FToggleButton.Visible := False;
      FTopBar.Visible := True;
      FTopBar.SetBounds(0, 0, Width, WinUINavTopBarHeight);
      FTopBar.LayoutBar;
      FBackButton.Visible := FShowBackButton;
      FBackButton.Inset := TRectF.Create(4, 2, 4, 2);
      FBackButton.SetBounds(0, 4, 48, 40);
    end
    else
    begin
      FTopBar.Visible := False;
      ShowButtons := FShowPane and (FPaneStyle <> npsStore);
      // Pane geometry (reveal / slide).
      case FDisplayMode of
        ndmMinimal:
          begin
            // Revealed from the left edge of the NavigationView (SplitView
            // overlay clip animation), never drawn outside the control.
            PaneW := L * E;
            PaneX := 0;
          end;
      else
        PaneW := C + (L - C) * E;
        PaneX := 0;
      end;
      FPane.Visible := FShowPane and ((FDisplayMode <> ndmMinimal) or (E > 0) or FPaneAnimating);
      FPane.SetBounds(PaneX, 0, Max(0, PaneW), Height);
      FShadow.Visible := FPane.Visible and IsOverlayMode and (E > 0);
      if FShadow.Visible then
      begin
        FShadow.SetBounds(PaneX - ShadowSpread, -ShadowSpread, Max(0, PaneW) + 2 * ShadowSpread,
          Height + 2 * ShadowSpread);
        if not AFrame then
          FShadow.Repaint;
      end;
      // The lists do not depend on the pane position (only on FPaneFull).
      if not AFrame then
        if FPaneFull then
          LayoutPane(L)
        else
          LayoutPane(C);
      // Buttons (ZIndex above everything, floating in Minimal).
      FBackButton.Visible := ShowButtons and FShowBackButton;
      FToggleButton.Visible := ShowButtons and (FShowPaneToggleButton or (FPaneTitle <> ''));
      if FPaneTitle <> '' then
        FToggleButton.Title := FPaneTitle
      else
        FToggleButton.Title := '';
      if FDisplayMode = ndmMinimal then
      begin
        FBackButton.Inset := TRectF.Create(4, 2, 0, 2);
        FBackButton.SetBounds(0, 4, 44, 40);
        ToggleW := 48;
        if (FPaneTitle <> '') and (E > 0) then
          ToggleW := Max(48, L - IfThen(FShowBackButton, 40, 0));
        FToggleButton.SetBounds(IfThen(FShowBackButton, 40, 0), 4, ToggleW, 40);
      end
      else
      begin
        FBackButton.Inset := TRectF.Create(4, 2, 4, 2);
        FBackButton.SetBounds(0, 4, Max(48, C), 40);
        ToggleW := Max(48, C);
        if (FPaneTitle <> '') and FPaneFull then
          ToggleW := Max(ToggleW, PaneW);
        FToggleButton.SetBounds(0, 4 + IfThen(FShowBackButton, 40, 0), ToggleW, 40);
      end;
    end;
    if not AFrame then
    begin
      FIndicator.SetBounds(0, 0, Width, Height);
      UpdateDismissLayer;
      FIndicator.Repaint;
      Repaint;
    end;
  finally
    FLayingOut := False;
  end;
end;

procedure TCWSFMXNavigationView.ApplyPaneFrame;
var
  P, Scale, C, L, Edge: Single;
  Before: TRectF;
begin
  if not FPaneAnimating or (FPaneStart = 0) then
    Exit;
  P := Clamp01(PaneEased);
  { The pane edge on whole device pixels (WinUI layout rounding). The content
    then moves by whole pixels too: controls in it that snap to pixels (scroll
    bars of TCWSFMXScrollBox) keep their local bounds instead of moving and
    realigning their parent in every frame, which FMX follows with a few
    deferred realigns and extra partial repaints from its scroll animation
    timer. A frame that would land on the same pixel is not painted. }
  if (Scene <> nil) and (Scene.GetSceneScale > 0) then
  begin
    Scale := Scene.GetSceneScale;
    C := RailLength;
    L := EffectiveOpenLength;
    if L - C > 0.5 then
    begin
      Edge := LocalToAbsolute(TPointF.Create(C + (L - C) * P, 0)).X;
      Edge := Round(Edge * Scale) / Scale;
      P := Clamp01((AbsoluteToLocal(TPointF.Create(Edge, 0)).X - C) / (L - C));
    end;
  end;
  if SameValue(P, FPaneProgress, 0.0001) then
    Exit;
  Before := PaneFrameRect;
  FPaneProgress := P;
  FPaneMoved := True;
  LayoutParts(True);
  // Where the pane was and where it is now (InvalidatePaneFrame).
  FPaneDirty := TRectF.Union(Before, PaneFrameRect);
  FPaneDirtyValid := True;
end;

function TCWSFMXNavigationView.PaneFrameRect: TRectF;

  procedure Add(const AControl: TControl);
  begin
    if (AControl <> nil) and AControl.Visible then
      Result := TRectF.Union(Result, AControl.BoundsRect);
  end;

begin
  Result := TRectF.Empty;
  Add(FPane);
  Add(FShadow);
  Add(FToggleButton);
  Add(FBackButton);
end;

procedure TCWSFMXNavigationView.BeginContentShot;
var
  Saved: Single;
  CB: TRectF;
begin
  FContent.FreeShot;
  if not FPaneAnimating or not FPaneInline or (FDisplayMode <> ndmExpanded) or not FShowPane or
    (csDesigning in ComponentState) or (FContent.ChildrenCount = 0) then
    Exit;
  { WinUI (SplitView, inline) lays the content out at its final width when
    the pane starts to move and slides it (ContentTransform): one layout here
    instead of one in every frame, and the frames draw one bitmap instead of
    the content tree. What changes in the content meanwhile shows at the end
    (200 ms). Without a bitmap the content follows the pane as before. }
  Saved := FPaneProgress;
  FPaneProgress := Ord(FPaneOpen);
  try
    CB := ContentBounds(ContentRect);
  finally
    FPaneProgress := Saved;
  end;
  FContent.SetBounds(CB.Left, CB.Top, CB.Width, CB.Height);
  FContent.FShot := CWSFMXSnapshotControl(FContent);
  // The bitmap at the start position (or, without one, the content back at
  // the start bounds).
  LayoutParts(True);
end;

procedure TCWSFMXNavigationView.InvalidatePaneFrame;
var
  Form: TCommonCustomForm;
  R: TRectF;
  P0, P1: TPointF;
begin
{$IFDEF MSWINDOWS}
  { With the fast Direct2D clip of CWSFMX.WinUI.CanvasD2D a partial repaint
    costs about its area. An overlay pane moves over a content that stays:
    only where the pane, its shadow and the buttons were and are now (the
    lists, chevrons and the selection pill lie in the pane). An inline pane
    moves the content: the view. }
  if CWSFMXFastD2DClipInstalled and GlobalCWSFMXUseFastD2DClip then
  begin
    if IsOverlayMode and (Scene <> nil) then
    begin
      if FPaneDirtyValid then
        R := FPaneDirty
      else
        R := PaneFrameRect;
      FPaneDirtyValid := False;
      if not R.IsEmpty then
      begin
        R.Inflate(2, 2);
        P0 := LocalToAbsolute(R.TopLeft);
        P1 := LocalToAbsolute(R.BottomRight);
        Scene.AddUpdateRect(TRectF.Create(P0, P1));
      end;
    end
    else
    begin
      // The view rectangle, not Repaint: the update rectangle of a control
      // spans its children, and a page in the content may hold a control far
      // outside it (the content clips them).
      FPaneDirtyValid := False;
      if Scene <> nil then
        Scene.AddUpdateRect(AbsoluteRect)
      else
        Repaint;
    end;
    Exit;
  end;
{$ENDIF}
  FPaneDirtyValid := False;
  { FMX on Direct2D paints a part of a window through a layer as large as the
    whole window (TCanvasD2D.SetClipRects), which costs more than painting all
    of it; the parts of the view (pane, shadow, lists, indicator, content)
    asked for one partial repaint each. }
  if (Root <> nil) and (Root.GetObject is TCommonCustomForm) then
  begin
    Form := TCommonCustomForm(Root.GetObject);
    R := AbsoluteRect;
    if 2 * R.Width * R.Height >= Form.ClientWidth * Form.ClientHeight then
    begin
      Form.Invalidate;
      Exit;
    end;
  end;
  Repaint;
end;

procedure TCWSFMXNavigationView.AfterPaint;
begin
  inherited;
  { The first frame of the animation (the start position, after the lists
    were rebuilt for the new size) is painted: the clock starts now, so the
    slow first paint does not eat the start of the motion. }
  if FPaneAnimating and (FPaneStart = 0) then
    FPaneStart := NowMs
  { The content got its final size at the request, and controls in it can
    realign a moment later (FMX TTabControl and scroll boxes do it from their
    animation timer), which repaints the content once more at the start
    position. Until the first moved frame is applied, each such paint restarts
    the clock, so it is not counted as a frame of the motion. Bounded, so
    a view that keeps repainting cannot hold the pane back. }
  else if FPaneAnimating and not FPaneMoved and (NowMs - FPaneRequested < PaneSettleMs) then
    FPaneStart := NowMs;
end;

procedure TCWSFMXNavigationView.ScrollChanged(Sender: TObject; const OldViewportPosition,
  NewViewportPosition: TPointF; const ContentSizeChanged: Boolean);
begin
  if FIndicator <> nil then
    FIndicator.Repaint;
end;

procedure TCWSFMXNavigationView.UpdateDismissLayer;
var
  Need: Boolean;
begin
  Need := FFlyout.Visible or (IsOverlayMode and FPaneOpen and FShowPane);
  FDismiss.Visible := Need;
  if Need then
    FDismiss.SetBounds(0, 0, Width, Height);
end;

procedure TCWSFMXNavigationView.Paint;
var
  Pal: TCWSFMXPalette;
  CR: TRectF;
  Radii: TCWSFMXCornerRadii;
  Border: TRectF;
  HeaderLeft: Single;
begin
  // Clip layers as large as the window are made before the pane changes the
  // content width (see WarmLayers): FMX clips and the content corner nest.
  WarmLayers(Canvas, 6);
  Pal := Palette;
  CR := ContentRect;
  if FShowContentBackground then
  begin
    // ContentGrid: LayerFillColorDefault, CardStrokeColorDefault 1,1,0,0 and
    // a rounded top-left corner; Minimal / Top: top hairline only.
    if FDisplayMode in [ndmCompact, ndmExpanded] then
    begin
      Radii := TCWSFMXCornerRadii.Create(WinUINavContentCornerRadius, 0, 0, 0);
      Border := TRectF.Create(1, 1, 0, 0);
    end
    else
    begin
      Radii := TCWSFMXCornerRadii.Uniform(0);
      Border := TRectF.Create(0, 1, 0, 0);
    end;
    // Closing inline, the content reaches past the right edge for a moment;
    // the card has no border or corner there.
    DrawRoundRectBorder(Canvas, CR, Radii, Border, Pal.LayerFillDefault, Pal.CardStrokeDefault, AbsoluteOpacity);
  end;
  if ShowHeaderNow then
  begin
    if FDisplayMode = ndmMinimal then
      HeaderLeft := IfThen(FShowPaneToggleButton or (FPaneTitle <> ''), 40, 0) +
        IfThen(FShowBackButton, 40, 0) - 24
    else
      HeaderLeft := 56;
    HeaderLeft := Max(HeaderLeft, 16);
    DrawWinUIText(Canvas, TRectF.Create(CR.Left + HeaderLeft, CR.Top + 44, CR.Right - 16, CR.Top + 80),
      FHeader, WinUITextFontFamily, 28, TFontWeight.Semibold, Pal.TextFillPrimary, AbsoluteOpacity,
      TTextAlign.Leading, TTextAlign.Center);
  end;
  if (csDesigning in ComponentState) and not Locked then
  begin
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Thickness := 1;
    Canvas.Stroke.Dash := TStrokeDash.Dash;
    Canvas.Stroke.Color := $A0909090;
    Canvas.DrawRect(LocalRect, 0, 0, AllCorners, 1);
    Canvas.Stroke.Dash := TStrokeDash.Solid;
  end;
end;

{ --- Pane ----------------------------------------------------------------- }

function TCWSFMXNavigationView.CanAnimate: Boolean;
begin
  Result := FAnimations and not (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    (Scene <> nil);
end;

procedure TCWSFMXNavigationView.ForceCollapseTopLevel;
var
  I: Integer;
  Item: TCWSFMXNavItem;
begin
  // NavigationViewItem.ForceCollapse: top-level items collapse when the pane
  // closes to the compact strip and come back expanded when it opens.
  for I := 0 to FMenuItems.Count - 1 do
  begin
    Item := FMenuItems[I];
    if Item.FExpanded then
    begin
      Item.FForceCollapsed := True;
      Item.FExpanded := False;
      Item.FChevron := 0;
    end;
  end;
  for I := 0 to FFooterMenuItems.Count - 1 do
  begin
    Item := FFooterMenuItems[I];
    if Item.FExpanded then
    begin
      Item.FForceCollapsed := True;
      Item.FExpanded := False;
      Item.FChevron := 0;
    end;
  end;
end;

procedure TCWSFMXNavigationView.RestoreTopLevel;

  procedure Restore(const AItems: TCWSFMXNavItems);
  var
    I: Integer;
  begin
    for I := 0 to AItems.Count - 1 do
      if AItems[I].FForceCollapsed then
      begin
        AItems[I].FForceCollapsed := False;
        AItems[I].FExpanded := True;
        AItems[I].FChevron := 1;
      end;
  end;

begin
  Restore(FMenuItems);
  Restore(FFooterMenuItems);
end;

procedure TCWSFMXNavigationView.SetPaneState(const AOpen, AAnimate: Boolean);
var
  WasFull: Boolean;
begin
  // Freeze the current position before the target changes (PaneEased
  // interpolates toward FPaneOpen), so reversing mid-animation does not jump.
  if FPaneAnimating then
    FPaneProgress := Clamp01(PaneEased);
  WasFull := FPaneFull;
  FPaneOpen := AOpen and (FPaneStyle <> npsStore);
  if FDisplayMode = ndmTop then
  begin
    FPaneOpen := False;
    FPaneProgress := 0;
    FPaneAnimating := False;
    FPaneFull := True;
    Exit;
  end;
  // ListSizeFull at the start of opening, ListSizeCompact at the start of
  // closing (Minimal always full).
  if FDisplayMode = ndmMinimal then
    FPaneFull := True
  else
    FPaneFull := FPaneOpen;
  if not FPaneFull and WasFull then
    ForceCollapseTopLevel
  else if FPaneFull and not WasFull then
  begin
    RestoreTopLevel;
    FHeaderFadeStart := NowMs;
  end;
  if AAnimate and CanAnimate then
    StartPaneAnimation(FPaneOpen)
  else
  begin
    FPaneAnimating := False;
    FPaneProgress := Ord(FPaneOpen);
  end;
  if not AAnimate then
    FHeaderFadeStart := 0;
  RebuildLists;
  LayoutParts;
  FPaneDirtyValid := False;
  if FPaneAnimating then
    BeginContentShot;
  UpdatePill(AAnimate);
  UpdateTimer;
  if FPaneAnimating then
    InvalidatePaneFrame;
end;

procedure TCWSFMXNavigationView.StartPaneAnimation(const AOpen: Boolean);
begin
  FPaneFrom := FPaneProgress;
  // The clock starts at the first painted frame (AfterPaint).
  FPaneStart := 0;
  FPaneRequested := NowMs;
  FPaneMoved := False;
  FPaneInline := FDisplayMode = ndmExpanded;
  if FPaneInline then
    FPaneDuration := PaneInlineMs
  else if AOpen then
    FPaneDuration := PaneOpenOverlayMs
  else
    FPaneDuration := PaneCloseOverlayMs;
  FPaneAnimating := True;
  FPaneProgress := FPaneFrom;
end;

procedure TCWSFMXNavigationView.OpenPane;
begin
  if FPaneOpen or (FDisplayMode = ndmTop) or not FShowPane or (FPaneStyle = npsStore) then
  begin
    if csLoading in ComponentState then
      FPaneOpen := True;
    Exit;
  end;
  FWasForceClosed := False;
  CloseFlyout;
  if Assigned(FOnPaneOpening) then
    FOnPaneOpening(Self);
  SetPaneState(True, True);
  if not FPaneAnimating and Assigned(FOnPaneOpened) then
    FOnPaneOpened(Self);
end;

procedure TCWSFMXNavigationView.ClosePane(const ALightly: Boolean);
var
  Cancel: Boolean;
begin
  if not FPaneOpen then
    Exit;
  if Assigned(FOnPaneClosing) then
  begin
    Cancel := False;
    FOnPaneClosing(Self, Cancel);
    if Cancel and ALightly then
      Exit;
  end;
  SetPaneState(False, True);
  if not FPaneAnimating and Assigned(FOnPaneClosed) then
    FOnPaneClosed(Self);
end;

procedure TCWSFMXNavigationView.ToggleClick(Sender: TObject);
begin
  // m_wasForceClosed: a pane the user closed with the hamburger in Expanded
  // stays closed when the width changes the mode and comes back to Expanded.
  if FPaneOpen and (FDisplayMode = ndmExpanded) then
    FWasForceClosed := True;
  if FPaneOpen then
    ClosePane
  else
    OpenPane;
end;

procedure TCWSFMXNavigationView.BackClick(Sender: TObject);
var
  L: ICWSFMXNavigationListener;
begin
  for L in ListenerSnapshot do
    if L.NavBackRequested(Self) then
      Exit;
  if Assigned(FOnBackRequested) then
    FOnBackRequested(Self);
end;

procedure TCWSFMXNavigationView.SearchButtonClick(Sender: TObject);
begin
  OpenPane;
  TThread.ForceQueue(nil, FocusSearch);
end;

procedure TCWSFMXNavigationView.FocusSearch;
begin
  if FSearch.Visible then
    FSearch.Edit.SetFocus;
end;

{ --- Flyout --------------------------------------------------------------- }

function TCWSFMXNavigationView.IsTopLevelFlyoutMode: Boolean;
begin
  Result := (FDisplayMode = ndmTop) or ((FDisplayMode in [ndmCompact, ndmExpanded]) and not FPaneFull);
end;

function TCWSFMXNavigationView.ItemShowsChildrenInFlyout(const AItem: TCWSFMXNavItem;
  const AList: TCWSFMXNavList): Boolean;
begin
  // ShouldRepeaterShowInFlyout = (isClosedCompact and IsTopLevelItem) or IsOnTopPrimary
  Result := (AList <> nil) and (AList.Kind in [nlkMenu, nlkFooter]) and AList.Compact and
    (AItem.ParentItem = nil);
end;

procedure TCWSFMXNavigationView.OpenFlyout(const AItem: TCWSFMXNavItem; const AAnchor: TRectF;
  const ABelow: Boolean);
var
  Roots: TArray<TCWSFMXNavItem>;
  I: Integer;
  H, W, X, Y: Single;
begin
  FFlyoutItem := AItem;
  Roots := nil;
  if AItem <> nil then
    for I := 0 to AItem.Items.Count - 1 do
      Roots := Roots + [AItem.Items[I]];
  FFlyout.List.FKind := nlkFlyout;
  FFlyout.List.Roots := Roots;
  FFlyout.List.Compact := False;
  FFlyout.List.Rebuild;
  W := EnsureRange(FFlyout.List.DesiredWidth + 2 + 1, 160, 320); // + border + rounding
  H := Min(FFlyout.List.ContentHeight + 2 * FlyoutPadding + 2, Height - 8);
  if ABelow then
  begin
    X := AAnchor.Left;
    Y := AAnchor.Bottom + 4;
  end
  else
  begin
    X := AAnchor.Right + 4;
    Y := AAnchor.Top - WinUINavItemInsetY - 4; // container top, presenter margin 0,-4
  end;
  X := Min(X, Width - W - 4);
  Y := Max(4, Min(Y, Height - H - 4));
  FFlyout.SetBounds(X, Y, W, H);
  FFlyout.FScroll.SetBounds(1, 1 + FlyoutPadding, W - 2, H - 2 - 2 * FlyoutPadding);
  FFlyout.List.SetBounds(0, 0, W - 2, FFlyout.List.ContentHeight);
  FFlyout.FScroll.RealignContent;
  FFlyout.Visible := True;
  FFlyout.BringToFront;
  UpdateDismissLayer;
  FDismiss.Index := FFlyout.Index - 1;
  UpdatePill(True);
end;

procedure TCWSFMXNavigationView.OpenOverflow;
var
  More: Integer;
  R: TRectF;
  W, H: Single;
begin
  More := FTopBar.MoreEntry;
  if More < 0 then
    Exit;
  FFlyoutItem := nil;
  FFlyout.List.FKind := nlkOverflow;
  FFlyout.List.Roots := FTopBar.Overflow;
  FFlyout.List.Compact := False;
  FFlyout.List.Rebuild;
  W := EnsureRange(FFlyout.List.DesiredWidth + 2 + 1, 160, 320); // + border + rounding
  H := Min(FFlyout.List.ContentHeight + 2 * FlyoutPadding + 2, Height - 8);
  R := FTopBar.Entries[More].Rect;
  // BottomEdgeAlignedRight
  FFlyout.SetBounds(Max(4, Min(R.Right - W, Width - W - 4)), R.Bottom + 4, W, H);
  FFlyout.FScroll.SetBounds(1, 1 + FlyoutPadding, W - 2, H - 2 - 2 * FlyoutPadding);
  FFlyout.List.SetBounds(0, 0, W - 2, FFlyout.List.ContentHeight);
  FFlyout.FScroll.RealignContent;
  FFlyout.Visible := True;
  FFlyout.BringToFront;
  UpdateDismissLayer;
  FDismiss.Index := FFlyout.Index - 1;
  UpdatePill(True);
end;

procedure TCWSFMXNavigationView.CloseFlyout;
begin
  if (FFlyout = nil) or not FFlyout.Visible then
    Exit;
  FFlyout.Visible := False;
  FFlyoutItem := nil;
  FFlyout.List.Roots := nil;
  FFlyout.List.Rebuild;
  // Dismiss layer back under the pane.
  FDismiss.Index := FContent.Index + 1;
  UpdateDismissLayer;
  UpdatePill(True);
end;

{ --- Items ---------------------------------------------------------------- }

procedure TCWSFMXNavigationView.ItemsChanged;
begin
  if (FUpdating > 0) or (csLoading in ComponentState) or (csDestroying in ComponentState) or (FMenuList = nil) then
    Exit;
  FSettingsItem.FText := FSettingsText;
  RebuildLists;
  LayoutParts;
  RepaintAll;
  UpdatePill(False);
end;

procedure TCWSFMXNavigationView.ItemRemoving(const AItem: TCWSFMXNavItem);

  function Affects(const AOther: TCWSFMXNavItem): Boolean;
  begin
    Result := (AOther <> nil) and ((AOther = AItem) or AItem.IsAncestorOf(AOther));
  end;

var
  Roots: TArray<TCWSFMXNavItem>;
  I: Integer;
  L: ICWSFMXNavigationListener;
begin
  if csDestroying in ComponentState then
    Exit;
  for L in ListenerSnapshot do
    L.NavItemRemoving(Self, AItem);
  if Affects(FSelected) then
    FSelected := nil;
  if Affects(FPendingSelected) then
    FPendingSelected := nil;
  if Affects(FPillItem) then
  begin
    FPillItem := nil;
    FPillAnim := npaNone;
    FPillLastValid := False;
  end;
  if Affects(FFocused) then
    FFocused := nil;
  if Affects(FFlyoutItem) or (FFlyout.Visible and (FFlyoutItem = nil)) then
  begin
    FFlyout.Visible := False;
    FFlyoutItem := nil;
    FFlyout.List.Roots := nil;
  end;
  // An open flyout keeps its own roots (the children of FFlyoutItem).
  Roots := FFlyout.List.Roots;
  for I := High(Roots) downto 0 do
    if Affects(Roots[I]) then
      Delete(Roots, I, 1);
  FFlyout.List.Roots := Roots;
  // Rows still point at the item until the next rebuild.
  FMenuList.FRows := nil;
  FFooterList.FRows := nil;
  FFlyout.List.FRows := nil;
  FMenuList.FHover := -1;
  FFooterList.FHover := -1;
  FMenuList.FPressed := -1;
  FFooterList.FPressed := -1;
  FTopBar.FEntries := nil;
  FTopBar.FHover := -1;
  FTopBar.FPressed := -1;
  FTopBar.FOverflow := nil;
  if FUpdating = 0 then
    TThread.ForceQueue(nil, ItemsChanged);
end;

procedure TCWSFMXNavigationView.ChangeExpanded(const AItem: TCWSFMXNavItem; const AExpanded: Boolean);
begin
  if AExpanded and Assigned(FOnItemExpanding) then
    FOnItemExpanding(Self, AItem);
  AItem.FExpanded := AExpanded;
  AItem.FForceCollapsed := False;
  if CanAnimate then
  begin
    AItem.FChevronFrom := AItem.FChevron;
    AItem.FChevronStart := NowMs;
    AItem.FChevronAnimating := True;
  end
  else
    AItem.FChevron := Ord(AExpanded);
  // Children show / hide without animation (WinUI); the pill moves to the
  // parent when the selected child gets hidden.
  RebuildLists;
  LayoutParts;
  RepaintAll;
  UpdatePill(True);
  UpdateTimer;
  if not AExpanded and Assigned(FOnItemCollapsed) then
    FOnItemCollapsed(Self, AItem);
end;

procedure TCWSFMXNavigationView.Expand(const AItem: TCWSFMXNavItem);
begin
  if AItem <> nil then
    AItem.Expanded := True;
end;

procedure TCWSFMXNavigationView.Collapse(const AItem: TCWSFMXNavItem);
begin
  if AItem <> nil then
    AItem.Expanded := False;
end;

function TCWSFMXNavigationView.FindItem(const AText: string): TCWSFMXNavItem;

  function Search(const AItems: TCWSFMXNavItems): TCWSFMXNavItem;
  var
    I: Integer;
  begin
    for I := 0 to AItems.Count - 1 do
    begin
      if SameText(AItems[I].Text, AText) and (AItems[I].Kind = nikItem) then
        Exit(AItems[I]);
      Result := Search(AItems[I].Items);
      if Result <> nil then
        Exit;
    end;
    Result := nil;
  end;

begin
  Result := Search(FMenuItems);
  if Result = nil then
    Result := Search(FFooterMenuItems);
  if (Result = nil) and SameText(AText, FSettingsItem.Text) then
    Result := FSettingsItem;
end;

procedure TCWSFMXNavigationView.InvokeItem(const AItem: TCWSFMXNavItem; const AChevron: Boolean);
var
  InFlyout, ChildrenInFlyout: Boolean;
  List: TCWSFMXNavList;
  Row: Integer;
  R: TRectF;
  E: Integer;
begin
  if (AItem = nil) or (AItem.Kind <> nikItem) or not AItem.IsEffectivelyEnabled or not Enabled then
    Exit;
  FFocused := AItem;
  if AChevron then
  begin
    AItem.Expanded := not AItem.Expanded;
    Exit;
  end;
  InFlyout := FFlyout.Visible and (FFlyout.List.RowOf(AItem) >= 0);
  // Order (WinUI): ItemInvoked, SelectionChanged, Expanding / Collapsed, pane close.
  if Assigned(FOnItemInvoked) then
    FOnItemInvoked(Self, AItem);
  if Assigned(AItem.FOnClick) then
    AItem.FOnClick(AItem);
  if AItem.Selectable then
    SelectedItem := AItem;
  if AItem.HasChildren then
  begin
    // Children of a top-level item in the compact strip / the Top bar open in a flyout.
    ChildrenInFlyout := False;
    List := nil;
    if not InFlyout then
    begin
      if FDisplayMode = ndmTop then
      begin
        E := FTopBar.EntryOf(AItem);
        if E >= 0 then
        begin
          ChildrenInFlyout := True;
          if FFlyout.Visible and (FFlyoutItem = AItem) then
            CloseFlyout
          else
          begin
            R := FTopBar.Entries[E].Rect;
            OpenFlyout(AItem, R, True);
          end;
        end;
      end
      else
      begin
        if FMenuList.RowOf(AItem) >= 0 then
          List := FMenuList
        else if FFooterList.RowOf(AItem) >= 0 then
          List := FFooterList;
        if (List <> nil) and ItemShowsChildrenInFlyout(AItem, List) then
        begin
          ChildrenInFlyout := True;
          if FFlyout.Visible and (FFlyoutItem = AItem) then
            CloseFlyout
          else
          begin
            Row := List.RowOf(AItem);
            R := List.RowRect(Row);
            R.TopLeft := AbsoluteToLocal(List.LocalToAbsolute(R.TopLeft));
            R.BottomRight := AbsoluteToLocal(List.LocalToAbsolute(R.BottomRight));
            R.Right := RailLength - 4;
            OpenFlyout(AItem, R, False);
          end;
        end;
      end;
    end;
    if not ChildrenInFlyout then
      AItem.Expanded := not AItem.Expanded;
  end
  else
  begin
    if FFlyout.Visible then
      CloseFlyout;
    // NavigationView::OnItemInvoked: a leaf closes the overlay pane.
    if FPaneOpen and IsOverlayMode then
      ClosePane;
  end;
end;

procedure TCWSFMXNavigationView.DrawItemIcon(const ACanvas: TCanvas; const AItem: TCWSFMXNavItem;
  const ACenter: TPointF; const AColor: TAlphaColor; const AOpacity: Single;
  const ASize: Single; const ASelected: Boolean);
var
  R: TRectF;
  Accent: TAlphaColor;
begin
  // Accent layer of a two-tone icon: one color when the item is disabled and
  // for the selected item of the Store rail, whose icon is in the accent color.
  Accent := IconAccentColor(Palette, AColor, ASelected or not AItem.IsEffectivelyEnabled or not Enabled);
  // The vector icon wins over the picture of Images; SelectedIcon (when set)
  // replaces both for the selected item.
  if ASelected and not AItem.SelectedIcon.IsEmpty then
    PaintRailIcon(ACanvas, AItem.SelectedIcon, ACenter, ASize, AColor, AOpacity, Accent)
  else if not AItem.Icon.IsEmpty then
    PaintRailIcon(ACanvas, AItem.Icon, ACenter, ASize, AColor, AOpacity, Accent)
  else if (AItem.ImageIndex >= 0) and (FImages <> nil) and (AItem.ImageIndex < FImages.Count) then
  begin
    R := TRectF.Create(ACenter.X - ASize / 2, ACenter.Y - ASize / 2, ACenter.X + ASize / 2, ACenter.Y + ASize / 2);
    FImages.Draw(ACanvas, AItem.Icon.OffsetRect(R), AItem.ImageIndex, AOpacity);
  end;
end;

{ --- Selection indicator --------------------------------------------------- }

function TCWSFMXNavigationView.FindItemRect(const AItem: TCWSFMXNavItem; out ARect, AClip: TRectF;
  out AVertical, AOverflowStyle: Boolean): Boolean;

  function FromList(const AList: TCWSFMXNavList; const AScroll: TControl): Boolean;
  var
    Row: Integer;
    R: TRectF;
  begin
    Result := False;
    if (AList = nil) or not AList.ParentControl.Visible then
      Exit;
    Row := AList.RowOf(AItem);
    if Row < 0 then
      Exit;
    R := AList.RowRect(Row);
    ARect.TopLeft := AbsoluteToLocal(AList.LocalToAbsolute(R.TopLeft));
    ARect.BottomRight := AbsoluteToLocal(AList.LocalToAbsolute(R.BottomRight));
    AClip.TopLeft := AbsoluteToLocal(AScroll.LocalToAbsolute(TPointF.Zero));
    AClip.BottomRight := AbsoluteToLocal(AScroll.LocalToAbsolute(TPointF.Create(AScroll.Width, AScroll.Height)));
    AVertical := True;
    AOverflowStyle := AList.Kind = nlkOverflow;
    Result := True;
  end;

var
  E: Integer;
begin
  Result := False;
  AVertical := True;
  AOverflowStyle := False;
  if AItem = nil then
    Exit;
  // No pill in flyouts (WinUI): while a flyout is open the selection stays
  // shown on its parent in the pane / top bar.
  if FDisplayMode = ndmTop then
  begin
    E := FTopBar.EntryOf(AItem);
    if E < 0 then
      Exit;
    ARect.TopLeft := AbsoluteToLocal(FTopBar.LocalToAbsolute(FTopBar.Entries[E].Rect.TopLeft));
    ARect.BottomRight := AbsoluteToLocal(FTopBar.LocalToAbsolute(FTopBar.Entries[E].Rect.BottomRight));
    AClip := FTopBar.BoundsRect;
    AVertical := False;
    Exit(True);
  end;
  if not FPane.Visible then
    Exit;
  Result := FromList(FMenuList, FMenuScroll) or FromList(FFooterList, FFooterScroll);
  if Result then
  begin
    // The pane clips its children (reveal animation).
    AClip.Intersect(FPane.BoundsRect);
  end;
end;

function TCWSFMXNavigationView.PillRectFor(const AItemRect: TRectF; const AVertical,
  AOverflowStyle: Boolean): TRectF;
var
  C: TPointF;
begin
  C := AItemRect.CenterPoint;
  if AVertical and not AOverflowStyle and (FPaneStyle = npsStore) then
    // Store rail: 4 x 24 at the left edge of the backplate, 1 dp above its centre.
    Result := TCWSFMXRailMetrics.ForSize(rbsStandard).PillRect(AItemRect, rppLeft)
  else if not AVertical then
    // Top: 16 x 3, bottom-centred, 4 dp above the bottom of the item rect.
    Result := TRectF.Create(C.X - WinUINavPillLength / 2, AItemRect.Bottom - 4 - WinUINavPillThickness,
      C.X + WinUINavPillLength / 2, AItemRect.Bottom - 4)
  else if AOverflowStyle then
    // Overflow menu: 2 x 24 at x 4.
    Result := TRectF.Create(AItemRect.Left + 4, C.Y - 12, AItemRect.Left + 6, C.Y + 12)
  else
    // Left: 3 x 16 at the left edge of the item rect, vertically centred.
    Result := TRectF.Create(AItemRect.Left, C.Y - WinUINavPillLength / 2,
      AItemRect.Left + WinUINavPillThickness, C.Y + WinUINavPillLength / 2);
end;

function TCWSFMXNavigationView.DisplayedItem(const AItem: TCWSFMXNavItem): TCWSFMXNavItem;
var
  R, C: TRectF;
  V, O: Boolean;
begin
  // The selected item, or its lowest visible ancestor (hidden child -> parent).
  Result := AItem;
  while Result <> nil do
  begin
    if FindItemRect(Result, R, C, V, O) then
      Exit;
    Result := Result.ParentItem;
  end;
end;

procedure TCWSFMXNavigationView.UpdatePill(const AAnimate: Boolean);
var
  NewItem: TCWSFMXNavItem;
  R, C: TRectF;
  V, O: Boolean;
begin
  if FIndicator = nil then
    Exit;
  NewItem := DisplayedItem(FSelected);
  if NewItem <> FPillItem then
  begin
    if AAnimate and CanAnimate and (FPillItem <> nil) and (NewItem <> nil) and FPillLastValid then
    begin
      FPillFrom := FPillLast;
      FPillFromClip := FPillLastClip;
      FPillFromItem := FPillLastItem;
      FPillStart := NowMs;
      FPillFrameMs := FPillStart;
      if FindItemRect(NewItem, R, C, V, O) then
      begin
        FPillVertical := V;
        // Same level = same X (left) / same Y (top): stretch; otherwise swap.
        if (V and SameValue(PillRectFor(R, V, O).Left, FPillFrom.Left, 0.5)) or
          (not V and SameValue(PillRectFor(R, V, O).Top, FPillFrom.Top, 0.5)) then
          FPillAnim := npaStretch
        else
          FPillAnim := npaSwap;
      end
      else
        FPillAnim := npaNone;
    end
    else
      FPillAnim := npaNone;
    FPillItem := NewItem;
    if NewItem = nil then
      FPillLastValid := False;
  end;
  UpdateTimer;
  FIndicator.Repaint;
end;

procedure TCWSFMXNavigationView.InvalidatePill;
var
  R, ItemR, Clip: TRectF;
  V, O, Any: Boolean;
  P0, P1: TPointF;

  procedure Add(const ARect: TRectF);
  begin
    if (ARect.Width <= 0) and (ARect.Height <= 0) then
      Exit;
    if Any then
      R := TRectF.Union(R, ARect)
    else
      R := ARect;
    Any := True;
  end;

begin
  {$IFDEF MSWINDOWS}
  { With the fast Direct2D clip a partial repaint costs about its area: the
    pill moves only inside the item it leaves and the item it reaches (the
    indicator itself covers the whole view, a 4K repaint per frame). }
  if CWSFMXFastD2DClipInstalled and GlobalCWSFMXUseFastD2DClip and (Scene <> nil) then
  begin
    Any := False;
    R := TRectF.Empty;
    if FPillAnim <> npaNone then
    begin
      Add(FPillFrom);
      Add(FPillFromItem);
    end;
    if FPillLastValid then
    begin
      Add(FPillLast);
      Add(FPillLastItem);
    end;
    if (FPillItem <> nil) and FindItemRect(FPillItem, ItemR, Clip, V, O) then
    begin
      Add(ItemR);
      Add(PillRectFor(ItemR, V, O));
    end;
    if Any then
    begin
      // The indicator lies at 0,0 of the view: its rectangles are the view's.
      R.Inflate(2, 2);
      P0 := LocalToAbsolute(R.TopLeft);
      P1 := LocalToAbsolute(R.BottomRight);
      Scene.AddUpdateRect(TRectF.Create(P0, P1));
    end;
    Exit;
  end;
  {$ENDIF}
  FIndicator.Repaint;
end;

procedure TCWSFMXNavigationView.PaintPill(const ACanvas: TCanvas);
var
  ItemR, Clip, ToR, R, FromR: TRectF;
  V, O: Boolean;
  T, P: Single;
  Grow: TRectF;
  Now: Double;
  State: TCanvasSaveState;
  Color: TAlphaColor;
  Opacity: Single;

  procedure DrawPill(const ARect: TRectF; const AOpacity: Single);
  begin
    if (ARect.Width <= 0) or (ARect.Height <= 0) then
      Exit;
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := Color;
    ACanvas.FillRect(ARect, Min(2, ARect.Width / 2), Min(2, ARect.Height / 2), AllCorners, AOpacity);
  end;

begin
  if FPillItem = nil then
    Exit;
  if not FindItemRect(FPillItem, ItemR, Clip, V, O) then
  begin
    FPillLastValid := False;
    Exit;
  end;
  Color := Palette.AccentFillDefault;
  Opacity := AbsoluteOpacity;
  if not Enabled then
    Opacity := Opacity * DisabledOpacity;
  ToR := PillRectFor(ItemR, V, O);
  State := ACanvas.SaveState;
  try
    if FPillAnim = npaNone then
    begin
      ACanvas.IntersectClipRect(Clip);
      DrawPill(ToR, Opacity);
      FPillLast := ToR;
      FPillLastClip := Clip;
      FPillLastItem := ItemR;
      FPillLastValid := True;
      Exit;
    end;
    Now := NowMs;
    if Now - FPillFrameMs > PillMaxFrameGapMs then
      FPillStart := FPillStart + (Now - FPillFrameMs - PillFrameMs);
    FPillFrameMs := Now;
    T := Now - FPillStart;
    FromR := FPillFrom;
    if FPillAnim = npaStretch then
    begin
      // As in WinUI each pill stays inside its own item (measured on WinUI
      // Gallery): first the old pill stretches toward the new item up to the
      // edge of the old item, then the new pill starts stretched from the
      // facing edge of the new item and shrinks to its place. The pill never
      // travels over the items in between. Unlike the WinUI template, whose
      // stretch spans the whole distance and so leaves still moments that
      // grow with it, the two phases take fixed times, so the motion is
      // continuous for any distance.
      if T < PillGrowMs then
      begin
        P := CubicBezier(0.4, 0, 1, 1, T / PillGrowMs);
        R := FromR;
        Grow := FPillFromItem;
        if V then
        begin
          if ToR.Top >= FromR.Top then
            R.Bottom := FromR.Bottom + Max(0, Grow.Bottom - FromR.Bottom) * P
          else
            R.Top := FromR.Top - Max(0, FromR.Top - Grow.Top) * P;
        end
        else if ToR.Left >= FromR.Left then
          R.Right := FromR.Right + Max(0, Grow.Right - FromR.Right) * P
        else
          R.Left := FromR.Left - Max(0, FromR.Left - Grow.Left) * P;
        FPillLastClip := FPillFromClip;
        FPillLastItem := FPillFromItem;
      end
      else
      begin
        P := CubicBezier(0.2, 0, 0, 1, Clamp01((T - PillGrowMs) / PillShrinkMs));
        R := ToR;
        if V then
        begin
          if ToR.Top >= FromR.Top then
            R.Top := ItemR.Top + (ToR.Top - ItemR.Top) * P
          else
            R.Bottom := ItemR.Bottom - (ItemR.Bottom - ToR.Bottom) * P;
        end
        else if ToR.Left >= FromR.Left then
          R.Left := ItemR.Left + (ToR.Left - ItemR.Left) * P
        else
          R.Right := ItemR.Right - (ItemR.Right - ToR.Right) * P;
        FPillLastClip := Clip;
        FPillLastItem := ItemR;
      end;
      ACanvas.IntersectClipRect(FPillLastClip);
      DrawPill(R, Opacity);
      FPillLast := R;
      FPillLastValid := True;
    end
    else
    begin
      // Different level: the old pill shrinks away, the new one grows in.
      P := CubicBezier(0.1, 0.9, 0.2, 1.0, Clamp01(T / PillTotalMs));
      R := FromR;
      if V then
      begin
        if ToR.Top >= FromR.Top then
          R.Top := FromR.Bottom - FromR.Height * (1 - P)
        else
          R.Bottom := FromR.Top + FromR.Height * (1 - P);
      end
      else
        R.Right := FromR.Left + FromR.Width * (1 - P);
      DrawPill(R, Opacity);
      R := ToR;
      if V then
      begin
        if ToR.Top >= FromR.Top then
          R.Bottom := ToR.Top + ToR.Height * P
        else
          R.Top := ToR.Bottom - ToR.Height * P;
      end
      else
        R.Right := ToR.Left + ToR.Width * P;
      ACanvas.IntersectClipRect(Clip);
      DrawPill(R, Opacity);
      FPillLast := ToR;
      FPillLastClip := Clip;
      FPillLastItem := ItemR;
      FPillLastValid := True;
    end;
    if (T >= PillTotalMs) or ((FPillAnim = npaStretch) and (T >= PillGrowMs + PillShrinkMs)) then
    begin
      FPillAnim := npaNone;
      FPillLast := ToR;
      FPillLastClip := Clip;
      FPillLastItem := ItemR;
    end;
  finally
    ACanvas.RestoreState(State);
  end;
end;

{ --- Animation clock ------------------------------------------------------- }

function TCWSFMXNavigationView.Animating: Boolean;

  function AnyChevron(const AItems: TCWSFMXNavItems): Boolean;
  var
    I: Integer;
  begin
    for I := 0 to AItems.Count - 1 do
      if AItems[I].FChevronAnimating or AnyChevron(AItems[I].Items) then
        Exit(True);
    Result := False;
  end;

begin
  Result := FPaneAnimating or (FPillAnim <> npaNone) or
    ((FHeaderFadeStart > 0) and (NowMs - FHeaderFadeStart < HeaderFadeDelayMs + HeaderFadeMs + 50)) or
    AnyChevron(FMenuItems) or AnyChevron(FFooterMenuItems);
end;

procedure TCWSFMXNavigationView.UpdateTimer;
begin
  if FTimer <> nil then
    FTimer.Enabled := Animating;
end;

procedure TCWSFMXNavigationView.TimerTick(Sender: TObject);
var
  Now: Double;
  Clock: Double;
  Opened, PaneFrame: Boolean;

  procedure TickChevrons(const AItems: TCWSFMXNavItems);
  var
    I: Integer;
    Item: TCWSFMXNavItem;
    P: Single;
  begin
    for I := 0 to AItems.Count - 1 do
    begin
      Item := AItems[I];
      if Item.FChevronAnimating then
      begin
        P := Clamp01((Now - Item.FChevronStart) / ChevronMs);
        Item.FChevron := Item.FChevronFrom + (Ord(Item.FExpanded) - Item.FChevronFrom) *
          CubicBezier(0.167, 0.167, 0, 1, P);
        if P >= 1 then
        begin
          Item.FChevron := Ord(Item.FExpanded);
          Item.FChevronAnimating := False;
        end;
      end;
      TickChevrons(Item.Items);
    end;
  end;

begin
  Now := NowMs;
  PaneFrame := FPaneAnimating;
  if FPaneAnimating then
  begin
    Clock := Now;
    { The clock starts when the first frame is painted (AfterPaint); a view
      that is not painted (hidden) does not hold the animation. After that
      the animation follows the clock: a slow (e.g. 4K) window drops frames
      instead of slowing down. The position is applied here, outside the
      paint: what the moved parts invalidate (realign, scroll bars) joins the
      one full repaint below instead of asking for a second, partial one. }
    if (FPaneStart = 0) and (Clock - FPaneRequested > 250) then
      FPaneStart := Clock;
    if (FPaneStart > 0) and (Clock - FPaneStart < FPaneDuration) then
      ApplyPaneFrame
    else if FPaneStart > 0 then
    begin
      FPaneAnimating := False;
      FPaneProgress := Ord(FPaneOpen);
      Opened := FPaneOpen;
      LayoutParts;
      UpdatePill(False); // e.g. Minimal: the pane is hidden now
      if Opened then
      begin
        if Assigned(FOnPaneOpened) then
          FOnPaneOpened(Self);
      end
      else if Assigned(FOnPaneClosed) then
        FOnPaneClosed(Self);
    end;
  end;
  TickChevrons(FMenuItems);
  TickChevrons(FFooterMenuItems);
  if PaneFrame then
    // One invalidation covers the pane, the lists and the indicator.
    InvalidatePaneFrame
  else
  begin
    FMenuList.Repaint;
    FFooterList.Repaint;
    if FFlyout.Visible then
      FFlyout.List.Repaint;
    InvalidatePill;
  end;
  // Ends the pill animation also when nothing paints (hidden view); PaintPill
  // draws the final position then.
  if (FPillAnim <> npaNone) and (Now - FPillStart >= PillTotalMs + 100) then
    FPillAnim := npaNone;
  if (FHeaderFadeStart > 0) and (Now - FHeaderFadeStart >= HeaderFadeDelayMs + HeaderFadeMs + 50) then
    FHeaderFadeStart := 0;
  UpdateTimer;
end;

{ --- Keyboard -------------------------------------------------------------- }

function TCWSFMXNavigationView.DisplayedRows: TArray<TCWSFMXNavItem>;
var
  Row: TCWSFMXNavRow;
  E: TCWSFMXNavTopEntry;
begin
  Result := nil;
  if FFlyout.Visible then
  begin
    for Row in FFlyout.List.Rows do
      if (Row.Item.Kind = nikItem) and Row.Item.IsEffectivelyEnabled then
        Result := Result + [Row.Item];
    Exit;
  end;
  if FDisplayMode = ndmTop then
  begin
    for E in FTopBar.Entries do
      if (E.Item <> nil) and (E.Item.Kind = nikItem) and E.Item.IsEffectivelyEnabled then
        Result := Result + [E.Item];
    Exit;
  end;
  if not FPane.Visible then
    Exit;
  for Row in FMenuList.Rows do
    if (Row.Item.Kind = nikItem) and Row.Item.IsEffectivelyEnabled then
      Result := Result + [Row.Item];
  for Row in FFooterList.Rows do
    if (Row.Item.Kind = nikItem) and Row.Item.IsEffectivelyEnabled then
      Result := Result + [Row.Item];
end;

procedure TCWSFMXNavigationView.MoveFocus(const ADelta: Integer);
var
  Items: TArray<TCWSFMXNavItem>;
  I, Index: Integer;
begin
  Items := DisplayedRows;
  if Length(Items) = 0 then
    Exit;
  Index := -1;
  for I := 0 to High(Items) do
    if Items[I] = FFocused then
      Index := I;
  if Index < 0 then
  begin
    for I := 0 to High(Items) do
      if Items[I] = DisplayedItem(FSelected) then
        Index := I;
    if Index < 0 then
      Index := 0;
  end
  else
    Index := EnsureRange(Index + ADelta, 0, High(Items));
  FFocusPart := nil;
  FFocused := Items[Index];
  FKeyboardFocus := True;
  ScrollFocusedIntoView;
  RepaintAll;
end;

function TCWSFMXNavigationView.FocusParts: TArray<TCWSFMXNavButton>;

  procedure Add(const AButton: TCWSFMXNavButton);
  begin
    if (AButton <> nil) and AButton.Visible and AButton.AbsoluteEnabled and
      (AButton.Width > 0) and (AButton.Height > 0) then
      Result := Result + [AButton];
  end;

begin
  Result := nil;
  if FFlyout.Visible then
    Exit;
  // WinUI tab order of the pane: back button, pane toggle, then the items.
  Add(FBackButton);
  Add(FToggleButton);
end;

function TCWSFMXNavigationView.FocusPartIndex: Integer;
var
  Parts: TArray<TCWSFMXNavButton>;
  I: Integer;
begin
  Result := -1;
  if FFocusPart = nil then
    Exit;
  Parts := FocusParts;
  for I := 0 to High(Parts) do
    if Parts[I] = FFocusPart then
      Exit(I);
end;

procedure TCWSFMXNavigationView.FocusPart(const APart: TCWSFMXNavButton);
begin
  FFocusPart := APart;
  FKeyboardFocus := True;
  RepaintAll;
end;

function TCWSFMXNavigationView.TabInside(const AForward: Boolean): Boolean;
var
  Parts: TArray<TCWSFMXNavButton>;
  Index: Integer;
begin
  Result := False;
  Parts := FocusParts;
  Index := FocusPartIndex;
  if FFocusPart <> nil then
  begin
    if Index < 0 then
      // The focused button was hidden or disabled meanwhile: on to the items.
      Index := High(Parts);
    if AForward then
    begin
      if Index < High(Parts) then
        FocusPart(Parts[Index + 1])
      else
      begin
        if Length(DisplayedRows) = 0 then
          Exit;
        FFocusPart := nil;
        MoveFocus(0);
      end;
      Result := True;
    end
    else if Index > 0 then
    begin
      FocusPart(Parts[Index - 1]);
      Result := True;
    end;
  end
  else if not AForward and (Length(Parts) > 0) then
  begin
    FocusPart(Parts[High(Parts)]);
    Result := True;
  end;
end;

procedure TCWSFMXNavigationView.DialogKey(var Key: Word; Shift: TShiftState);
begin
  // Before inherited: TControl.DialogKey hands the key to every child, so a
  // default button on a page in the content took Enter away from the
  // focused item or button of the view.
  if IsFocused and (Key = vkTab) and ((Shift - [ssShift]) = []) and TabInside(not (ssShift in Shift)) then
  begin
    Key := 0;
    Exit;
  end;
  if IsFocused and (Key = vkReturn) and (Shift = []) then
  begin
    if (FFocusPart <> nil) and (FocusPartIndex >= 0) then
    begin
      // The back button / pane toggle.
      FKeyboardFocus := True;
      if Assigned(FFocusPart.OnClick) then
        FFocusPart.OnClick(FFocusPart);
      RepaintAll;
      Key := 0;
      Exit;
    end;
    if FFocused <> nil then
    begin
      FFocusPart := nil;
      FKeyboardFocus := True;
      InvokeItem(FFocused);
      Key := 0;
      Exit;
    end;
  end;
  inherited;
end;

procedure TCWSFMXNavigationView.FocusEdge(const ALast: Boolean);
var
  Items: TArray<TCWSFMXNavItem>;
begin
  Items := DisplayedRows;
  if Length(Items) = 0 then
    Exit;
  FFocusPart := nil;
  if ALast then
    FFocused := Items[High(Items)]
  else
    FFocused := Items[0];
  FKeyboardFocus := True;
  ScrollFocusedIntoView;
  RepaintAll;
end;

procedure TCWSFMXNavigationView.ScrollFocusedIntoView;

  function Reveal(const AList: TCWSFMXNavList; const AScroll: TCWSFMXScrollBox): Boolean;
  var
    Row: Integer;
    Top, Bottom, Pos, Range, Viewport, Extent: Single;
  begin
    Row := AList.RowOf(FFocused);
    Result := Row >= 0;
    if not Result or (AScroll = nil) then
      Exit;
    AScroll.GetScrollInfo(True, Pos, Range, Viewport, Extent);
    if Viewport <= 0 then
      Exit;
    Top := AList.Position.Y + AList.Rows[Row].Top;
    Bottom := Top + AList.Rows[Row].Height;
    if Top < Pos then
      AScroll.SetScrollPosition(True, Top)
    else if Bottom > Pos + Viewport then
      AScroll.SetScrollPosition(True, Bottom - Viewport);
  end;

begin
  if FFocused = nil then
    Exit;
  if FFlyout.Visible then
    Reveal(FFlyout.List, FFlyout.FScroll)
  else if not Reveal(FMenuList, FMenuScroll) then
    Reveal(FFooterList, FFooterScroll);
end;

procedure TCWSFMXNavigationView.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Parts: TArray<TCWSFMXNavButton>;
  Rows: TArray<TCWSFMXNavItem>;
  Part: TCWSFMXNavButton;
  Index: Integer;
begin
  inherited;
  // A character-only call (Key = 0, KeyChar = ' ') still has to reach the Space handling below.
  if (Key = 0) and (KeyChar = #0) then
    Exit;
  // Keyboard focus on the back button or the pane toggle.
  if (FFocusPart <> nil) and (FocusPartIndex < 0) then
    FFocusPart := nil; // hidden or disabled meanwhile: the items again
  if FFocusPart <> nil then
  begin
    Parts := FocusParts;
    Index := FocusPartIndex;
    if (Key = vkReturn) or ((KeyChar = ' ') and not (ssAlt in Shift)) then
    begin
      // Enter / Space click the button (the toggle opens or closes the pane).
      FKeyboardFocus := True;
      Part := FFocusPart;
      if Assigned(Part.OnClick) then
        Part.OnClick(Part);
      Key := 0;
      KeyChar := #0;
      RepaintAll;
      Exit;
    end;
    if (Key = vkUp) or ((Key = vkLeft) and (FDisplayMode = ndmTop)) then
    begin
      if Index > 0 then
        FocusPart(Parts[Index - 1])
      else
        FocusPart(FFocusPart);
      Key := 0;
      Exit;
    end;
    if (Key = vkDown) or ((Key = vkRight) and (FDisplayMode = ndmTop)) then
    begin
      // XY focus: the next button below, then the first item.
      if Index < High(Parts) then
        FocusPart(Parts[Index + 1])
      else if Length(DisplayedRows) > 0 then
        FocusEdge(False)
      else
        FocusPart(FFocusPart);
      Key := 0;
      Exit;
    end;
    if Key in [vkLeft, vkRight] then
    begin
      // Collapse / expand belong to the items.
      FocusPart(FFocusPart);
      Key := 0;
      Exit;
    end;
  end;
  case Key of
    vkUp, vkLeft:
      if (Key = vkLeft) and (ssAlt in Shift) then
      begin
        if FPaneOpen and IsOverlayMode then
          ClosePane(True);
        Key := 0;
      end
      else if (Key = vkLeft) and (FDisplayMode <> ndmTop) then
      begin
        // Extension: Left collapses the item or goes to its parent.
        if (FFocused <> nil) and FFocused.Expanded and FFocused.HasChildren then
          FFocused.Expanded := False
        else if (FFocused <> nil) and (FFocused.ParentItem <> nil) then
        begin
          FFocused := FFocused.ParentItem;
          ScrollFocusedIntoView;
          RepaintAll;
        end;
        FKeyboardFocus := True;
        Key := 0;
      end
      else
      begin
        // Up from the first item goes to the pane toggle / back button.
        Parts := FocusParts;
        Rows := DisplayedRows;
        if (Length(Parts) > 0) and FKeyboardFocus and ((Length(Rows) = 0) or (Rows[0] = FFocused)) then
          FocusPart(Parts[High(Parts)])
        else
          MoveFocus(-1);
        Key := 0;
      end;
    vkDown, vkRight:
      if (Key = vkRight) and (FDisplayMode <> ndmTop) then
      begin
        // Extension: Right expands the item (opens the flyout in the compact strip).
        if (FFocused <> nil) and FFocused.HasChildren then
        begin
          if ((FMenuList.RowOf(FFocused) >= 0) and ItemShowsChildrenInFlyout(FFocused, FMenuList)) or
            ((FFooterList.RowOf(FFocused) >= 0) and ItemShowsChildrenInFlyout(FFocused, FFooterList)) then
          begin
            if not FFlyout.Visible then
              InvokeItem(FFocused);
          end
          else if not FFocused.Expanded then
            FFocused.Expanded := True;
        end;
        FKeyboardFocus := True;
        Key := 0;
      end
      else
      begin
        MoveFocus(1);
        Key := 0;
      end;
    vkHome:
      begin
        FocusEdge(False);
        Key := 0;
      end;
    vkEnd:
      begin
        FocusEdge(True);
        Key := 0;
      end;
    vkReturn:
      if FFocused <> nil then
      begin
        FKeyboardFocus := True;
        InvokeItem(FFocused);
        Key := 0;
      end;
    vkEscape:
      begin
        if FFlyout.Visible then
          CloseFlyout
        else if FPaneOpen and IsOverlayMode then
          ClosePane(True);
        Key := 0;
      end;
  end;
  if (KeyChar = ' ') and (FFocused <> nil) and not (ssAlt in Shift) then
  begin
    FKeyboardFocus := True;
    InvokeItem(FFocused);
    KeyChar := #0;
  end;
end;

procedure TCWSFMXNavigationView.DoDeactivate;
begin
  // FMX calls DoExit here (which drops the keyboard focus) and DoEnter from
  // DoActivate: not a new focus, so the focus comes back as it was
  // (or follows the last input, see TCWSFMXActivationFocus).
  FActivationKeyboardFocus.Save(FKeyboardFocus);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXNavigationView.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FKeyboardFocus := FActivationKeyboardFocus.Restore;
    RepaintAll;
  end;
end;

procedure TCWSFMXNavigationView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  // A click on the view itself (FMX focuses it here): pointer focus, no visual.
  FPointerFocus := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
end;

procedure TCWSFMXNavigationView.DoEnter;
var
  Parts: TArray<TCWSFMXNavButton>;
begin
  inherited;
  // DoActivate after a deactivation calls DoEnter too: DoActivate restores the
  // focus as it was.
  if FDeactivated or FPointerFocus then
    Exit;
  // Focus from the keyboard (Tab) or from code goes to a part. Without
  // this the view took the focus with nothing focused inside and Tab seemed to
  // do nothing. WinUI order: Tab lands on the back button / pane toggle first,
  // the next Tab on the selected item (or the first one); Shift+Tab from the
  // content comes back to the selected item.
  Parts := FocusParts;
  if (Length(Parts) > 0) and (not ShiftKeyDown or (Length(DisplayedRows) = 0)) then
  begin
    if ShiftKeyDown then
      FocusPart(Parts[High(Parts)])
    else
      FocusPart(Parts[0]);
  end
  else
  begin
    FFocusPart := nil;
    MoveFocus(0);
  end;
  // Focus from code shows the focus visual only after a key (WinUI
  // FocusState.Programmatic follows the last input device).
  if not LastInputWasKeyboard then
  begin
    FKeyboardFocus := False;
    RepaintAll;
  end;
end;

procedure TCWSFMXNavigationView.DoExit;
begin
  inherited;
  FKeyboardFocus := False;
  RepaintAll;
end;

end.
