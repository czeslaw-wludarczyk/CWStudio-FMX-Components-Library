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

unit CWSFMX.WinUI.ListView;

{ TCWSFMXListView - the WinUI 3 ListView for FMX (no styles, no Skia).

  A vertical list of items that scrolls, with the four selection modes of
  WinUI (None, Single, Multiple with check boxes, Extended with Ctrl / Shift),
  the rounded item backplate with the accent selection pill, the overlay
  scroll bar of the library and keyboard navigation. Only the items in view
  are painted, so a list of a million items scrolls as fast as one of ten.

  DATA

  - Items: a collection edited in the designer or in code (Text, Detail,
    Icon, ImageIndex and free Values "Name=Value"), or
  - VirtualMode: ItemCount items whose data OnGetItem fills in when an item
    is painted (nothing is copied; the selection is kept by index).

  VIRTUAL MODE

  The list keeps no items, not even the ones in view: OnGetItem is asked
  again at every paint, so it answers from memory and a Repaint always shows
  the data of now. Data that comes late (a database, a service) is loaded
  around that:

  - OnRangeNeeded tells which items will be needed, the visible ones and a
    viewport before and after them (IItemsRangeInfo of WinUI). Start loading
    them, in a thread for example, and call InvalidateItems when they are
    there.
  - Until then OnGetItem sets AItem.Loaded := False. Such an item shows
    placeholders where the elements of the template will be. It can be
    selected; OnGetElement, OnDrawItem and OnElementClick wait for the data.
  - HasMoreItems and OnLoadMore add items at the end while the user scrolls
    (ISupportIncrementalLoading). Both events run from the message loop.

  The selection is a set of index ranges (SelectedRanges): all of 1,000,000
  items, or all but three, cost a few records. For the same reason SelectAll
  and a Shift range take every item in them without asking OnGetItem, so
  items that are not Enabled are selected too; a click on one is refused.

    procedure TForm1.ListGetItem(Sender: TObject; const AIndex: Integer;
      const AItem: TCWSFMXListItem);
    var
      Name: string;
    begin
      AItem.Loaded := FNames.TryGetValue(AIndex, Name);
      AItem.Text := Name;
    end;

  ITEM TEMPLATE

  ItemTemplate describes how an item looks: its height, the padding of the
  content and a list of Elements laid out in the content area - text, icon,
  picture, avatar (PersonPicture), shape and button. Each element takes its
  value from the item (Binding: Text, Detail, Icon, Image or a named Value)
  or shows a fixed one, and sits at Left / Top / Width / Height of the
  template as designed at DesignWidth, anchored to the left, to the right,
  stretched or centered when the list is wider or narrower. Preset fills the
  template with a ready layout (text, text + detail, icon + text, the
  Contacts sample of WinUI Gallery, picture + two lines). Without elements an
  item shows its Text. OnGetElement changes an element per item (text,
  color, visibility), OnDrawItem draws the content itself.

  USAGE

    List := TCWSFMXListView.Create(Self);
    List.Parent := Self;
    List.SetBounds(16, 16, 350, 320);
    List.ItemTemplate.Preset := lpContact;
    List.Items.Add('Kendall Collins', 'Adatum Corporation');
    List.Items.Add('Henry Ross', 'Adventure Works Cycles');

  Keyboard: Up / Down / Page Up / Page Down / Home / End move the focused
  item (Single: the selection follows), Shift extends an Extended selection,
  Ctrl moves the focus only, Space selects or toggles, Ctrl+A selects all
  (Multiple, Extended), Enter fires OnItemClick.

  PIXELS (measured at 100 % scaling against WinUI Gallery 3.0, the ListView
  samples, dark theme)

  - Item: 40 px high (ListViewItemMinHeight), content padding 16 / 12
    (ListViewItem Padding 16,0,12,0); the Contacts sample is 50 px high.
  - Backplate: inset 4 px left and right and 2 px top and bottom, corner
    radius 4 (ListViewItemCornerRadius); transparent at rest,
    SubtleFillSecondary when hovered or selected, SubtleFillTertiary pressed
    or hovered while selected.
  - Selection pill (Single, Extended): AccentFillDefault, 3 x 16 px, radius
    1.5, at the left edge of the backplate, vertically centered.
  - Multiple: no pill; a 20 x 20 check box (radius 3) 14 px from the left of
    the item, ControlAltFillSecondary with a ControlStrongStrokeDefault edge,
    AccentFillDefault with a 1 px TextOnAccentFillPrimary check when
    selected; the content moves 28 px to the right.
  - Text: 14 px Segoe UI Variable, the ink of "H" 17 px from the item edge.

  Not measured (Gallery would have to be driven with the mouse or the
  keyboard): the pointer-over and pressed fills (the tokens of
  ListViewItem_themeresources.xaml are used), the keyboard focus rectangle
  (drawn around the backplate) and the selection animation. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Generics.Collections, System.ImageList,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.TextLayout, FMX.ImgList,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.ScrollBox, CWSFMX.WinUI.Icon,
  CWSFMX.WinUI.TextBlock, CWSFMX.WinUI.Virtualization;

const
  { ListViewItem (ListViewItem_themeresources.xaml, measured on Gallery). }
  WinUIListItemHeight = 40;
  WinUIListItemPaddingLeft = 16;
  WinUIListItemPaddingRight = 12;
  WinUIListBackplateInsetX = 4;
  WinUIListBackplateInsetY = 2;
  WinUIListItemCornerRadius = 4;
  WinUIListPillWidth = 3;
  WinUIListPillHeight = 16;
  WinUIListPillRadius = 1.5;
  WinUIListCheckBoxSize = 20;
  WinUIListCheckBoxLeft = 14;
  WinUIListCheckBoxRadius = 3;
  { Multiple: the content moves right by the check box and its gap. }
  WinUIListMultiContentShift = 28;
  WinUIListDisabledOpacity = 0.3;
  { Template defaults: the width of the Basic ListView sample of Gallery. }
  WinUIListDesignWidth = 350;
  WinUIListDefaultWidth = 350;
  WinUIListDefaultHeight = 320;
  WinUIListIconSize = 16;
  WinUIListAvatarInitialsScale = 0.42;
  WinUIListAvatarGlyph = #$E77B;
  WinUIListButtonRadius = 4;

type
  TCWSFMXListView = class;
  TCWSFMXListTemplate = class;

  /// <summary>ListViewSelectionMode.</summary>
  TCWSFMXListSelectionMode = (lsmNone, lsmSingle, lsmMultiple, lsmExtended);

  /// <summary>What an element of the item template shows.</summary>
  TCWSFMXListElementKind = (lekText, lekIcon, lekImage, lekAvatar, lekShape, lekButton);

  /// <summary>Where an element takes its value from: lbNone shows the fixed
  /// value of the element (Text, Icon, ImageIndex), the others a field of
  /// the item (lbValue: Values[ValueName]).</summary>
  TCWSFMXListBinding = (lbNone, lbText, lbDetail, lbIcon, lbImage, lbValue);

  /// <summary>How an element follows the width of the list: fixed to the left
  /// or the right edge of the content, stretched between both, or centered.</summary>
  TCWSFMXListAnchor = (laLeft, laRight, laStretch, laCenter);

  TCWSFMXListShape = (lshRectangle, lshEllipse);

  /// <summary>Ready layouts of ItemTemplate. lpCustom: the elements as edited.</summary>
  TCWSFMXListPreset = (lpText, lpTextDetail, lpIconText, lpContact, lpImageText, lpCustom);

  TCWSFMXListItemState = (lisHover, lisPressed, lisSelected, lisFocused, lisDisabled);
  TCWSFMXListItemStates = set of TCWSFMXListItemState;

  /// <summary>One item of TCWSFMXListView.Items (or the item OnGetItem fills
  /// in VirtualMode).</summary>
  TCWSFMXListItem = class(TCollectionItem)
  private
    FText: string;
    FDetail: string;
    FIcon: TCWSFMXIcon;
    FImageIndex: TImageIndex;
    FValues: TStrings;
    FEnabled: Boolean;
    FSelected: Boolean;
    FLoaded: Boolean;
    FTag: NativeInt;
    FData: TObject;
    { The only place that changes FSelected: it keeps the count of the collection. }
    procedure MarkSelected(const Value: Boolean);
    procedure SetLoaded(const Value: Boolean);
    procedure SetText(const Value: string);
    procedure SetDetail(const Value: string);
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetImageIndex(const Value: TImageIndex);
    procedure SetValues(const Value: TStrings);
    procedure SetEnabled(const Value: Boolean);
    procedure SetSelected(const Value: Boolean);
    procedure SubChanged(Sender: TObject);
    function GetValue(const AName: string): string;
    procedure SetValue(const AName, Value: string);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// <summary>Empties the item (the scratch item of VirtualMode).</summary>
    procedure Clear;
    function ListView: TCWSFMXListView;
    /// <summary>A value of Values by name.</summary>
    property Value[const AName: string]: string read GetValue write SetValue;
    /// <summary>The data of the item is there. Set it False in OnGetItem while
    /// it is being loaded: the item shows placeholders (True again for every
    /// OnGetItem; not streamed).</summary>
    property Loaded: Boolean read FLoaded write SetLoaded;
    /// <summary>Any object of yours; not owned, not streamed.</summary>
    property Data: TObject read FData write FData;
  published
    property Text: string read FText write SetText;
    property Detail: string read FDetail write SetDetail;
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex default -1;
    /// <summary>Extra fields as "Name=Value" lines, shown by elements bound to lbValue.</summary>
    property Values: TStrings read FValues write SetValues;
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    property Selected: Boolean read FSelected write SetSelected default False;
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  TCWSFMXListItems = class(TOwnedCollection)
  private
    FSelectedCount: Integer;
    function GetItem(const AIndex: Integer): TCWSFMXListItem;
  protected
    procedure Notify(Item: TCollectionItem; Action: System.Classes.TCollectionNotification); override;
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TCWSFMXListItem; overload;
    function Add(const AText: string; const ADetail: string = ''): TCWSFMXListItem; overload;
    function ListView: TCWSFMXListView;
    property Items[const AIndex: Integer]: TCWSFMXListItem read GetItem; default;
  end;

  /// <summary>One element of the item template.</summary>
  TCWSFMXListElement = class(TCollectionItem)
  private
    FName: string;
    FKind: TCWSFMXListElementKind;
    FBinding: TCWSFMXListBinding;
    FValueName: string;
    FText: string;
    FIcon: TCWSFMXIcon;
    FImageIndex: TImageIndex;
    FLeft: Single;
    FTop: Single;
    FWidth: Single;
    FHeight: Single;
    FAnchor: TCWSFMXListAnchor;
    FTextStyle: TCWSFMXTextBlockStyle;
    FForeground: TCWSFMXTextForeground;
    FColor: TAlphaColor;
    FTextAlign: TTextAlign;
    FVertAlign: TTextAlign;
    FWordWrap: Boolean;
    FTrimming: TCWSFMXTextTrimming;
    FIconSize: Single;
    FShape: TCWSFMXListShape;
    FCornerRadius: Single;
    FVisible: Boolean;
    procedure SetName(const Value: string);
    procedure SetKind(const Value: TCWSFMXListElementKind);
    procedure SetBinding(const Value: TCWSFMXListBinding);
    procedure SetValueName(const Value: string);
    procedure SetText(const Value: string);
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetImageIndex(const Value: TImageIndex);
    procedure SetBound(const AIndex: Integer; const Value: Single);
    procedure SetAnchor(const Value: TCWSFMXListAnchor);
    procedure SetTextStyle(const Value: TCWSFMXTextBlockStyle);
    procedure SetForeground(const Value: TCWSFMXTextForeground);
    procedure SetColor(const Value: TAlphaColor);
    procedure SetTextAlign(const Value: TTextAlign);
    procedure SetVertAlign(const Value: TTextAlign);
    procedure SetWordWrap(const Value: Boolean);
    procedure SetTrimming(const Value: TCWSFMXTextTrimming);
    procedure SetIconSize(const Value: Single);
    procedure SetShape(const Value: TCWSFMXListShape);
    procedure SetCornerRadius(const Value: Single);
    procedure SetVisible(const Value: Boolean);
    procedure IconChanged(Sender: TObject);
    function IsIconSizeStored: Boolean;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    function Template: TCWSFMXListTemplate;
    /// <summary>Rect of the element in an item whose content area (the item
    /// minus the template padding) is AContent; ADesignWidth is the content
    /// width the template was designed at.</summary>
    function LayoutRect(const AContent: TRectF; const ADesignWidth: Single): TRectF;
    /// <summary>Sets Left, Top, Width and Height at once.</summary>
    procedure SetBounds(const ALeft, ATop, AWidth, AHeight: Single);
  published
    /// <summary>Name of the element (events and the template editor).</summary>
    property Name: string read FName write SetName;
    property Kind: TCWSFMXListElementKind read FKind write SetKind default lekText;
    property Binding: TCWSFMXListBinding read FBinding write SetBinding default lbText;
    /// <summary>Name in the item Values for Binding lbValue.</summary>
    property ValueName: string read FValueName write SetValueName;
    /// <summary>Fixed text (Binding lbNone); the caption of a button.</summary>
    property Text: string read FText write SetText;
    /// <summary>Fixed icon of an icon or a button element (Binding lbNone).</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Fixed picture of Images (Binding lbNone).</summary>
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex default -1;
    property Left: Single index 0 read FLeft write SetBound;
    property Top: Single index 1 read FTop write SetBound;
    property Width: Single index 2 read FWidth write SetBound;
    property Height: Single index 3 read FHeight write SetBound;
    property Anchor: TCWSFMXListAnchor read FAnchor write SetAnchor default laLeft;
    /// <summary>Type ramp style of a text element.</summary>
    property TextStyle: TCWSFMXTextBlockStyle read FTextStyle write SetTextStyle default tbsBody;
    /// <summary>Theme color of text and icons (Color overrides it).</summary>
    property Foreground: TCWSFMXTextForeground read FForeground write SetForeground default tfPrimary;
    /// <summary>Own color of the text, icon, shape or avatar fill; Null takes
    /// the theme (Foreground, ControlStrongFillDefault for a shape).</summary>
    property Color: TAlphaColor read FColor write SetColor default TAlphaColors.Null;
    property TextAlign: TTextAlign read FTextAlign write SetTextAlign default TTextAlign.Leading;
    property VertAlign: TTextAlign read FVertAlign write SetVertAlign default TTextAlign.Center;
    property WordWrap: Boolean read FWordWrap write SetWordWrap default False;
    property Trimming: TCWSFMXTextTrimming read FTrimming write SetTrimming default ttCharacterEllipsis;
    /// <summary>Glyph size of an icon or a button icon.</summary>
    property IconSize: Single read FIconSize write SetIconSize stored IsIconSizeStored;
    property Shape: TCWSFMXListShape read FShape write SetShape default lshRectangle;
    /// <summary>Corner radius of a shape, a picture or a button.</summary>
    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
    property Visible: Boolean read FVisible write SetVisible default True;
  end;

  TCWSFMXListElements = class(TOwnedCollection)
  private
    function GetItem(const AIndex: Integer): TCWSFMXListElement;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TCWSFMXListElement; overload;
    function Add(const AKind: TCWSFMXListElementKind; const AName: string;
      const ALeft, ATop, AWidth, AHeight: Single): TCWSFMXListElement; overload;
    function Find(const AName: string): TCWSFMXListElement;
    function Template: TCWSFMXListTemplate;
    property Items[const AIndex: Integer]: TCWSFMXListElement read GetItem; default;
  end;

  /// <summary>How the items of a TCWSFMXListView look (ItemTemplate).</summary>
  TCWSFMXListTemplate = class(TPersistent)
  private
    FOwner: TCWSFMXListView;
    FItemHeight: Integer;
    FPaddingLeft: Integer;
    FPaddingRight: Integer;
    FDesignWidth: Integer;
    FElements: TCWSFMXListElements;
    FPreset: TCWSFMXListPreset;
    FApplying: Boolean;
    FDefaultElements: TCWSFMXListElements;
    procedure SetItemHeight(const Value: Integer);
    procedure SetPaddingLeft(const Value: Integer);
    procedure SetPaddingRight(const Value: Integer);
    procedure SetDesignWidth(const Value: Integer);
    procedure SetElements(const Value: TCWSFMXListElements);
    procedure SetPreset(const Value: TCWSFMXListPreset);
  protected
    function GetOwner: TPersistent; override;
    procedure Changed(const AElementsChanged: Boolean);
  public
    constructor Create(const AOwner: TCWSFMXListView);
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// <summary>Replaces the elements (and the item height) with a ready layout.</summary>
    procedure ApplyPreset(const APreset: TCWSFMXListPreset);
    /// <summary>The elements painted: Elements, or one text bound to Text when
    /// Elements is empty.</summary>
    function EffectiveElements: TCWSFMXListElements;
    /// <summary>Content width the elements were designed at.</summary>
    function DesignContentWidth: Single;
    property ListView: TCWSFMXListView read FOwner;
  published
    property Preset: TCWSFMXListPreset read FPreset write SetPreset default lpText;
    /// <summary>Height of an item. Elements as high as the item follow a new
    /// height; when all the others are centered in the item (the icon of
    /// lpIconText), they stay centered.</summary>
    property ItemHeight: Integer read FItemHeight write SetItemHeight default WinUIListItemHeight;
    property PaddingLeft: Integer read FPaddingLeft write SetPaddingLeft default WinUIListItemPaddingLeft;
    property PaddingRight: Integer read FPaddingRight write SetPaddingRight default WinUIListItemPaddingRight;
    /// <summary>Width of the list the element bounds were designed at.</summary>
    property DesignWidth: Integer read FDesignWidth write SetDesignWidth default WinUIListDesignWidth;
    property Elements: TCWSFMXListElements read FElements write SetElements;
  end;

  /// <summary>VirtualMode: fill AItem with the data of item AIndex. It comes
  /// empty and is asked for at every paint, so answer from memory; when the
  /// data is not there yet, set AItem.Loaded False and load it (OnRangeNeeded).</summary>
  TCWSFMXListGetItemEvent = procedure(Sender: TObject; const AIndex: Integer;
    const AItem: TCWSFMXListItem) of object;
  TCWSFMXListItemEvent = procedure(Sender: TObject; const AIndex: Integer) of object;
  TCWSFMXListElementEvent = procedure(Sender: TObject; const AIndex: Integer;
    const AElement: TCWSFMXListElement) of object;
  /// <summary>Changes an element for one item: its text (or the value it
  /// shows), its color and whether it shows.</summary>
  TCWSFMXListGetElementEvent = procedure(Sender: TObject; const AIndex: Integer;
    const AItem: TCWSFMXListItem; const AElement: TCWSFMXListElement; var AText: string;
    var AColor: TAlphaColor; var AVisible: Boolean) of object;
  /// <summary>Draws the content of an item (ARect: the item content area, the
  /// backplate and the selection marks are already painted). Leave
  /// ADefaultDrawing True to paint the template elements after it.</summary>
  TCWSFMXListDrawItemEvent = procedure(Sender: TObject; const ACanvas: TCanvas;
    const AIndex: Integer; const AItem: TCWSFMXListItem; const ARect: TRectF;
    const AState: TCWSFMXListItemStates; var ADefaultDrawing: Boolean) of object;

  /// <summary>WinUI 3 ListView. As every control it is used from the UI thread
  /// only: a thread that has loaded items calls InvalidateItems through
  /// TThread.Queue.</summary>
  TCWSFMXListView = class(TControl, ICWSFMXPaletteClient, ICWSFMXScrollBarHost)
  private type
    { Where the capitals lie in a line of text, from the top of the line. }
    TCapitals = record
      Measured: Boolean;
      Line: Single;       // height of the line, 0 when there is no outline
      Top: Single;
      Baseline: Single;
    end;
  private
    FItems: TCWSFMXListItems;
    FTemplate: TCWSFMXListTemplate;
    FVirtualMode: Boolean;
    FItemCount: Integer;
    FVirtualSelected: TCWSFMXIndexRanges;
    FNotifier: TCWSFMXRangeNotifier;  // OnRangeNeeded, OnLoadMore
    FScratch: TCWSFMXListItems;
    FScratchIndex: Integer;
    FSelectionMode: TCWSFMXListSelectionMode;
    FSelectionFollowsFocus: Boolean;
    FHoverColor: TAlphaColor;
    FAccentColor: TAlphaColor;
    FEmptyText: string;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FLayout: TTextLayout;
    FLayoutCanvas: TClass;
    { The capitals of each text style, measured once per FLayout. }
    FCapitals: array[TCWSFMXTextBlockStyle] of TCapitals;
    { State }
    FScrollY: Double;     // a Single is too coarse for a million items
    FCurrentIndex: Integer;
    FAnchorIndex: Integer;
    FHoverIndex: Integer;
    FHoverElement: Integer;
    FPressedIndex: Integer;
    FPressedElement: Integer;
    FPointer: TPointF;
    FPointerKnown: Boolean;
    FFocusVisual: Boolean;
    FPointerFocus: Boolean;
    FDown: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FUpdateCount: Integer;
    FSelectionChanging: Integer;
    FSelectionDirty: Boolean;
    { Pictures of Images (see TCWSFMXTableView: TCustomImageList.Bitmap ends
      the paint scene, so pictures are taken between paints). }
    FImages: TCustomImageList;
    FImageLink: TImageLink;
    FImageCache: TObjectDictionary<string, TBitmap>;
    FImageQueued: Boolean;
    FAlive: IInterface;
    { Pixels of the Multiple check boxes, one picture per fill and edge color:
      D2D draws a frame later, so a picture must not change once drawn. }
    FBoxCache: TObjectDictionary<UInt64, TBitmap>;
    FCacheGeneration: Integer;   // CWSFMXBitmapGeneration of both caches
    { Scroll bar and its indicator, as in TCWSFMXScrollBox. }
    FVBar: TCWSFMXScrollBar;
    FTimer: TTimer;       // pointer polling and delays (IdleInterval)
    FAnimating: Boolean;  // subscribed to TCWSFMXAnimator
    FLayingOut: Boolean;
    FVHideAt: Double;
    FIndicator: Single;
    FSmoothScrolling: Boolean;
    FWheelActive: Boolean;
    FWheelFrom: Double;
    FWheelTarget: Double;
    FWheelStart: Double;
    FOnGetItem: TCWSFMXListGetItemEvent;
    FOnItemClick: TCWSFMXListItemEvent;
    FOnElementClick: TCWSFMXListElementEvent;
    FOnGetElement: TCWSFMXListGetElementEvent;
    FOnDrawItem: TCWSFMXListDrawItemEvent;
    FOnSelectionChanged: TNotifyEvent;
    procedure SetItems(const Value: TCWSFMXListItems);
    procedure SetTemplate(const Value: TCWSFMXListTemplate);
    procedure SetVirtualMode(const Value: Boolean);
    procedure SetItemCount(const Value: Integer);
    function GetHasMoreItems: Boolean;
    procedure SetHasMoreItems(const Value: Boolean);
    function GetOnRangeNeeded: TCWSFMXRangeNeededEvent;
    procedure SetOnRangeNeeded(const Value: TCWSFMXRangeNeededEvent);
    function GetOnLoadMore: TNotifyEvent;
    procedure SetOnLoadMore(const Value: TNotifyEvent);
    { The items in view (ALast may lie behind the last one); False without height. }
    function GetVisibleItems(out AFirst, ALast: Integer): Boolean;
    { The view of FNotifier, and what tells it that the view changed. }
    function GetVirtualView(out AFirst, ALast, ACount: Integer): Boolean;
    procedure QueueRange;
    procedure SetSelectionMode(const Value: TCWSFMXListSelectionMode);
    procedure SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
    procedure SetHoverColor(const Value: TAlphaColor);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetEmptyText(const Value: string);
    procedure SetImages(const Value: TCustomImageList);
    procedure ImagesChanged(Sender: TObject);
    function GetSelectedIndex: Integer;
    procedure SetSelectedIndex(const Value: Integer);
    function GetSelected(const AIndex: Integer): Boolean;
    procedure SetSelected(const AIndex: Integer; const Value: Boolean);
    function GetSelectedCount: Integer;
    function GetItemCount: Integer;
    function GetItemData(const AIndex: Integer): TCWSFMXListItem;
    function IsItemEnabled(const AIndex: Integer): Boolean;
    function IsItemLoaded(const AIndex: Integer): Boolean;
    procedure CheckCaches;
    function CachedImage(const AIndex: Integer; const ASize: TSizeF): TBitmap;
    procedure TimerTick(Sender: TObject);
    procedure AnimTick(const AFrameMs: Double);
    procedure SetAnimating(const AOn: Boolean);
    function PointerIn(const AArea: TRectF): Boolean;
    { GetScrollInfo of the vertical axis, not rounded to Single. }
    procedure GetScrollMetrics(out APosition, ARange, AViewport, AExtent: Double);
    procedure MoveTo(const APosition: Double);
    procedure ClampScroll;
    procedure EnsureTextLayout(const ACanvas: TCanvas);
    function Capitals(const ACanvas: TCanvas; const AStyle: TCWSFMXTextBlockStyle): TCapitals;
    function UpdateHover: Boolean;
    function ClearHover: Boolean;
    function ItemFill(const AIndex: Integer; const AStates: TCWSFMXListItemStates): TAlphaColor;
    function ItemStates(const AIndex: Integer): TCWSFMXListItemStates;
    procedure PaintItem(const AIndex: Integer; const ARect: TRectF; const AOpacity: Single);
    procedure PaintItemOn(const ACanvas: TCanvas; const AIndex: Integer; const AItem: TCWSFMXListItem;
      const ARect: TRectF; const AStates: TCWSFMXListItemStates; const AOpacity: Single);
    { The content of an item that is not loaded. }
    procedure PaintPlaceholders(const ACanvas: TCanvas; const AIndex: Integer; const AContent: TRectF;
      const AOpacity: Single);
    procedure DrawBoxPixels(const ACanvas: TCanvas; const AOrigin: TPointF; const AFill, ARing: TAlphaColor; const AOpacity: Single);
    procedure PaintCheckBox(const ACanvas: TCanvas; const ABox: TRectF; const AChecked: Boolean; const AStates: TCWSFMXListItemStates;
      const AOpacity: Single);
    procedure PaintFocus(const AOpacity: Single);
    procedure PaintEmpty(const AOpacity: Single);
    function ElementColor(const AElement: TCWSFMXListElement; const AOverride: TAlphaColor): TAlphaColor;
    procedure DrawElementText(const ACanvas: TCanvas; const ARect: TRectF; const AElement: TCWSFMXListElement;
      const AText: string; const AColor: TAlphaColor; const AOpacity: Single; const AAlign: TTextAlign);
    procedure DrawPicture(const ACanvas: TCanvas; const ABitmap: TBitmap; const ABox: TRectF; const ARadius: Single;
      const AEllipse: Boolean; const AOpacity: Single);
    function BeginSelectionChange: Boolean;
    procedure EndSelectionChange;
    procedure SelectionModified;
    procedure SetItemSelectedRaw(const AIndex: Integer; const Value: Boolean);
    procedure ClearSelectionRaw;
    procedure SelectOnly(const AIndex: Integer);
    procedure SelectRange(const AFrom, ATo: Integer; const AKeep: Boolean);
    procedure ClickItem(const AIndex: Integer; const AShift: TShiftState);
    procedure MoveCurrent(const AIndex: Integer; const AShift: TShiftState);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
    { ICWSFMXScrollBarHost }
    procedure UpdateTimer;
    procedure StopWheel;
    function GetIndicatorOpacity: Single;
    function GetScrollBarsEnabled: Boolean;
    function GetPalette: TCWSFMXPalette;
  protected
    procedure ItemsChanged; virtual;
    procedure TemplateChanged; virtual;
    procedure ItemSelectedChanged(const AItem: TCWSFMXListItem);
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure LayoutBars;
    procedure Paint; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BeginUpdate; override;
    procedure EndUpdate; override;
    /// <summary>Scroll offset and range (vertical only; the horizontal axis has none).</summary>
    procedure GetScrollInfo(const AVertical: Boolean; out APosition, ARange, AViewport, AExtent: Single);
    procedure SetScrollPosition(const AVertical: Boolean; const APosition: Single);
    /// <summary>Shows the thin scroll indicator.</summary>
    procedure ShowIndicators;
    { Geometry }
    function ItemHeight: Integer;
    /// <summary>Rect of an item in local coordinates (it may be out of view).</summary>
    function ItemRect(const AIndex: Integer): TRectF;
    /// <summary>The rounded backplate of an item.</summary>
    function BackplateRect(const AIndex: Integer): TRectF;
    /// <summary>The content area of an item: the item minus the template
    /// padding and, in Multiple mode, the check box.</summary>
    function ContentRect(const AIndex: Integer): TRectF;
    /// <summary>Item under a point in local coordinates, -1 when none.</summary>
    function ItemAt(const X, Y: Single): Integer;
    /// <summary>Index into the effective elements of the button under a point
    /// of item AIndex, -1 when none or while the item is not loaded.</summary>
    function ElementAt(const AIndex: Integer; const X, Y: Single): Integer;
    /// <summary>Scrolls so that an item is fully in view.</summary>
    procedure ScrollIntoView(const AIndex: Integer);
    /// <summary>First item in view.</summary>
    function TopIndex: Integer;
    { Selection }
    /// <summary>Selects every Enabled item (Multiple, Extended). In VirtualMode
    /// every item: OnGetItem is not asked for Enabled.</summary>
    procedure SelectAll;
    procedure ClearSelection;
    /// <summary>Indexes of the selected items in ascending order. With many
    /// selected items SelectedRanges is much shorter.</summary>
    function SelectedIndices: TArray<Integer>;
    /// <summary>The selected items as ranges of indexes, ascending, with a gap
    /// between two of them (SelectedRanges of WinUI). A copy: it does not
    /// follow the selection.</summary>
    function SelectedRanges: TArray<TCWSFMXIndexRange>;
    { Data }
    /// <summary>The data of an item: the item of Items, or in VirtualMode a
    /// scratch item that OnGetItem filled (valid until the next call).</summary>
    property ItemData[const AIndex: Integer]: TCWSFMXListItem read GetItemData;
    /// <summary>VirtualMode: all the data changed (a filter, another order):
    /// repaints the items and asks for the range in view again (OnRangeNeeded,
    /// and OnLoadMore while HasMoreItems). The selected indexes stay. Not from
    /// OnRangeNeeded: it would fire again and again.</summary>
    procedure RefreshItems;
    /// <summary>VirtualMode: the items AFirst..ALast changed or have arrived:
    /// repaints the ones in view. OnRangeNeeded does not fire, so it is the
    /// call to make when the items of OnRangeNeeded are loaded.</summary>
    procedure InvalidateItems(const AFirst, ALast: Integer);
    { Painting helpers }
    /// <summary>Template editor: paints AItem as an item laid out at ARect on
    /// ACanvas, with the backplate of AStates (lisSelected, lisHover,
    /// lisPressed) and the check box of the Multiple mode. AItem nil = a
    /// sample with the element names as texts.</summary>
    procedure PaintPreviewItem(const ACanvas: TCanvas; const ARect: TRectF; const AItem: TCWSFMXListItem;
      const AStates: TCWSFMXListItemStates);
    /// <summary>The content area of an item laid out at ARect.</summary>
    function ContentRectAt(const ARect: TRectF): TRectF;
    /// <summary>Where AElement lies in an item laid out at ARect.</summary>
    function ElementRectAt(const AElement: TCWSFMXListElement; const ARect: TRectF): TRectF;
    /// <summary>Solid background behind the list in the template preview.</summary>
    function PreviewBackground: TAlphaColor;
    /// <summary>Paints the elements of the template for AItem into AContent
    /// (the template editor uses it for its preview).</summary>
    procedure PaintElements(const ACanvas: TCanvas; const AIndex: Integer; const AItem: TCWSFMXListItem;
      const AContent: TRectF; const AStates: TCWSFMXListItemStates; const AOpacity: Single);
    /// <summary>Number of items (Items.Count, or ItemCount in VirtualMode).</summary>
    property Count: Integer read GetItemCount;
    /// <summary>First selected item, -1 when none; setting selects only it.</summary>
    property SelectedIndex: Integer read GetSelectedIndex write SetSelectedIndex;
    property Selected[const AIndex: Integer]: Boolean read GetSelected write SetSelected;
    property SelectedCount: Integer read GetSelectedCount;
    /// <summary>Item with the keyboard focus, -1 when none.</summary>
    property CurrentIndex: Integer read FCurrentIndex;
    property HoverIndex: Integer read FHoverIndex;
    property HoverElement: Integer read FHoverElement;
    property Palette: TCWSFMXPalette read GetPalette;
    property VerticalBar: TCWSFMXScrollBar read FVBar;
    property ScrollOffset: Double read FScrollY;
    property FocusVisual: Boolean read FFocusVisual;
  published
    property Items: TCWSFMXListItems read FItems write SetItems;
    property ItemTemplate: TCWSFMXListTemplate read FTemplate write SetTemplate;
    /// <summary>The items come from OnGetItem (ItemCount of them) instead of Items.</summary>
    property VirtualMode: Boolean read FVirtualMode write SetVirtualMode default False;
    property ItemCount: Integer read FItemCount write SetItemCount default 0;
    /// <summary>VirtualMode: more items can be loaded behind the last one, so
    /// OnLoadMore fires (HasMoreItems of ISupportIncrementalLoading). Writing
    /// True again lets OnLoadMore fire once more, e.g. after a failed load.</summary>
    property HasMoreItems: Boolean read GetHasMoreItems write SetHasMoreItems default False;
    property SelectionMode: TCWSFMXListSelectionMode read FSelectionMode write SetSelectionMode
      default lsmSingle;
    /// <summary>Single mode: moving the focus with the keyboard selects
    /// (SingleSelectionFollowsFocus).</summary>
    property SelectionFollowsFocus: Boolean read FSelectionFollowsFocus write FSelectionFollowsFocus
      default True;
    /// <summary>Fill of the item under the pointer; Null takes SubtleFillSecondary
    /// (SubtleFillTertiary on a selected item). Pressed: 20 % darker or lighter.</summary>
    property HoverColor: TAlphaColor read FHoverColor write SetHoverColor default TAlphaColors.Null;
    /// <summary>Accent of this list only (the pill, the check boxes); Null
    /// takes the accent of the form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor default TAlphaColors.Null;
    /// <summary>Text shown while the list has no items.</summary>
    property EmptyText: string read FEmptyText write SetEmptyText;
    property Images: TCustomImageList read FImages write SetImages;
    property SmoothScrolling: Boolean read FSmoothScrolling write FSmoothScrolling default True;
    property OnGetItem: TCWSFMXListGetItemEvent read FOnGetItem write FOnGetItem;
    /// <summary>VirtualMode: the visible items and one viewport before and
    /// after them, whenever that range changes (RangesChanged of
    /// IItemsRangeInfo). Fires from the message loop, at most every 100 ms
    /// while the list scrolls, the last range always. Load the items and call
    /// InvalidateItems; loads of items no longer in the range can be dropped.</summary>
    property OnRangeNeeded: TCWSFMXRangeNeededEvent read GetOnRangeNeeded write SetOnRangeNeeded;
    /// <summary>VirtualMode with HasMoreItems: the needed range reached the
    /// last item (or there are no items yet). Fires once until ItemCount
    /// changes, HasMoreItems is written or RefreshItems runs. Load more items,
    /// then raise ItemCount, or set HasMoreItems False when there are none.</summary>
    property OnLoadMore: TNotifyEvent read GetOnLoadMore write SetOnLoadMore;
    property OnItemClick: TCWSFMXListItemEvent read FOnItemClick write FOnItemClick;
    property OnElementClick: TCWSFMXListElementEvent read FOnElementClick write FOnElementClick;
    property OnGetElement: TCWSFMXListGetElementEvent read FOnGetElement write FOnGetElement;
    property OnDrawItem: TCWSFMXListDrawItemEvent read FOnDrawItem write FOnDrawItem;
    property OnSelectionChanged: TNotifyEvent read FOnSelectionChanged write FOnSelectionChanged;
    property Align;
    property Anchors;
    property CanFocus default True;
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
    property TabStop default True;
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
  System.SysUtils, System.Math, System.Math.Vectors, System.UIConsts, FMX.Forms, CWSFMX.WinUI.TableView, CWSFMX.WinUI.Animator
  {$IFDEF MSWINDOWS}, FMX.Canvas.D2D{$ENDIF};

type
  /// <summary>Tells a queued picture fetch whether its list still exists.</summary>
  TListAliveFlag = class(TInterfacedObject)
  public
    Alive: Boolean;
  end;

const
  BarDropDelay = 250;         // see TCWSFMXScrollBox.LayoutBars
  WheelDuration = 250;        // smooth wheel animation
  IdleInterval = 50;          // pointer polling; animations run on TCWSFMXAnimator

  { The check mark of a selected Multiple check box at 100 % (Gallery, dark
    theme): a 1 px polyline, coverage per pixel, offsets from the box. }
  CheckPixels: array[0..34] of record X, Y: Byte; C: Single; end = (
    (X: 14; Y: 6; C: 0.184), (X: 15; Y: 6; C: 0.803),
    (X: 13; Y: 7; C: 0.184), (X: 14; Y: 7; C: 0.868), (X: 15; Y: 7; C: 0.184),
    (X: 12; Y: 8; C: 0.184), (X: 13; Y: 8; C: 0.868), (X: 14; Y: 8; C: 0.184),
    (X: 11; Y: 9; C: 0.184), (X: 12; Y: 9; C: 0.868), (X: 13; Y: 9; C: 0.184),
    (X: 4; Y: 10; C: 0.803), (X: 5; Y: 10; C: 0.184), (X: 10; Y: 10; C: 0.184),
    (X: 11; Y: 10; C: 0.868), (X: 12; Y: 10; C: 0.184),
    (X: 4; Y: 11; C: 0.184), (X: 5; Y: 11; C: 0.868), (X: 6; Y: 11; C: 0.184),
    (X: 9; Y: 11; C: 0.184), (X: 10; Y: 11; C: 0.868), (X: 11; Y: 11; C: 0.184),
    (X: 5; Y: 12; C: 0.184), (X: 6; Y: 12; C: 0.868), (X: 7; Y: 12; C: 0.184),
    (X: 8; Y: 12; C: 0.184), (X: 9; Y: 12; C: 0.868), (X: 10; Y: 12; C: 0.184),
    (X: 6; Y: 13; C: 0.184), (X: 7; Y: 13; C: 0.868), (X: 8; Y: 13; C: 0.868),
    (X: 9; Y: 13; C: 0.184),
    (X: 7; Y: 14; C: 0.184), (X: 8; Y: 14; C: 0.184),
    (X: 0; Y: 0; C: 0));

  { Corners of the Multiple check box (radius 3) at 100 %, measured on Gallery
    (dark theme): the outer coverage from a selected box (accent fill, no
    edge), the coverage inside the 1 px edge from an unselected one. Order:
    top left, top right, bottom left, bottom right; row = distance from the
    horizontal edge, column = from the vertical edge. }
  ListCheckBoxCornerOuter: TCWSFMXCornerTables = (
    ((0, 0.2, 0.686, 1, 1), (0.229, 1, 1, 1, 1), (0.648, 1, 1, 1, 1), (1, 1, 1, 1, 1), (1, 1, 1, 1, 1)),
    ((0, 0.233, 0.695, 1, 1), (0.2, 1, 1, 1, 1), (0.633, 1, 1, 1, 1), (1, 1, 1, 1, 1), (1, 1, 1, 1, 1)),
    ((0, 0.229, 0.695, 1, 1), (0.205, 1, 1, 1, 1), (0.638, 1, 1, 1, 1), (1, 1, 1, 1, 1), (1, 1, 1, 1, 1)),
    ((0, 0.205, 0.686, 1, 1), (0.233, 1, 1, 1, 1), (0.652, 1, 1, 1, 1), (1, 1, 1, 1, 1), (1, 1, 1, 1, 1)));
  ListCheckBoxCornerInner: TCWSFMXCornerTables = (
    ((0, 0.099, 0.093, 0.032, 0), (0.095, 0.096, 0.744, 0.984, 1), (0.104, 0.744, 1, 1, 1),
     (0.032, 0.984, 1, 1, 1), (0, 1, 1, 1, 1)),
    ((0, 0.1, 0.143, 0.032, 0), (0.083, 0.128, 0.744, 0.984, 1), (0.018, 0.744, 1, 1, 1),
     (0.016, 0.984, 1, 1, 1), (0, 1, 1, 1, 1)),
    ((0, 0.079, 0.127, 0.016, 0), (0.088, 0.144, 0.76, 0.984, 1), (0.039, 0.744, 1, 1, 1),
     (0.032, 0.984, 1, 1, 1), (0, 1, 1, 1, 1)),
    ((0, 0.072, 0.061, 0.016, 0), (0.076, 0.16, 0.76, 0.984, 1), (0.077, 0.76, 1, 1, 1),
     (0.016, 0.984, 1, 1, 1), (0, 1, 1, 1, 1)));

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

function PressedFromHover(const AHover: TAlphaColor): TAlphaColor;
const
  Shift = 0.2;
var
  C: TAlphaColorRec;
  Target: Byte;
begin
  // As TCWSFMXTableView: the same alpha, the RGB 20 % toward black (light
  // color) or white (dark color).
  C := TAlphaColorRec(AHover);
  if 0.2126 * C.R + 0.7152 * C.G + 0.0722 * C.B >= 140 then
    Target := 0
  else
    Target := 255;
  C.R := Round(C.R + (Target - C.R) * Shift);
  C.G := Round(C.G + (Target - C.G) * Shift);
  C.B := Round(C.B + (Target - C.B) * Shift);
  Result := C.Color;
end;

function ForegroundColor(const APalette: TCWSFMXPalette; const AForeground: TCWSFMXTextForeground): TAlphaColor;
begin
  case AForeground of
    tfSecondary: Result := APalette.TextFillSecondary;
    tfTertiary: Result := APalette.TextFillTertiary;
    tfAccentPrimary: Result := APalette.AccentTextFillPrimary;
    tfAccentSecondary: Result := APalette.AccentTextFillSecondary;
  else
    Result := APalette.TextFillPrimary;
  end;
end;

function KindName(const AKind: TCWSFMXListElementKind): string;
const
  Names: array[TCWSFMXListElementKind] of string = ('Text', 'Icon', 'Image', 'Avatar', 'Shape', 'Button');
begin
  Result := Names[AKind];
end;

{ TCWSFMXListItem }

constructor TCWSFMXListItem.Create(Collection: TCollection);
begin
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := SubChanged;
  FValues := TStringList.Create;
  TStringList(FValues).OnChange := SubChanged;
  FImageIndex := -1;
  FEnabled := True;
  FLoaded := True;
  inherited;
end;

destructor TCWSFMXListItem.Destroy;
var
  View: TCWSFMXListView;
begin
  View := ListView;
  if FSelected and (View <> nil) then
  begin
    MarkSelected(False);
    View.ItemSelectedChanged(Self);
  end;
  inherited;
  FValues.Free;
  FIcon.Free;
end;

procedure TCWSFMXListItem.Assign(Source: TPersistent);
var
  Src: TCWSFMXListItem;
begin
  if Source is TCWSFMXListItem then
  begin
    Src := TCWSFMXListItem(Source);
    FText := Src.FText;
    FDetail := Src.FDetail;
    FIcon.Assign(Src.FIcon);
    FImageIndex := Src.FImageIndex;
    FValues.Assign(Src.FValues);
    FEnabled := Src.FEnabled;
    FLoaded := Src.FLoaded;
    FTag := Src.FTag;
    FData := Src.FData;
    Changed(False);
  end
  else
    inherited;
end;

procedure TCWSFMXListItem.Clear;
begin
  FText := '';
  FDetail := '';
  FIcon.OnChange := nil;
  FIcon.Clear;
  FIcon.OnChange := SubChanged;
  FImageIndex := -1;
  TStringList(FValues).OnChange := nil;
  FValues.Clear;
  TStringList(FValues).OnChange := SubChanged;
  FEnabled := True;
  FLoaded := True;
  MarkSelected(False);
  FTag := 0;
  FData := nil;
end;

function TCWSFMXListItem.ListView: TCWSFMXListView;
begin
  if (Collection is TCWSFMXListItems) then
    Result := TCWSFMXListItems(Collection).ListView
  else
    Result := nil;
end;

function TCWSFMXListItem.GetDisplayName: string;
begin
  if FText <> '' then
    Result := FText
  else
    Result := inherited GetDisplayName;
end;

procedure TCWSFMXListItem.SubChanged(Sender: TObject);
begin
  Changed(False);
end;

procedure TCWSFMXListItem.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListItem.SetDetail(const Value: string);
begin
  if FDetail <> Value then
  begin
    FDetail := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListItem.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXListItem.SetImageIndex(const Value: TImageIndex);
begin
  if FImageIndex <> Value then
  begin
    FImageIndex := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListItem.SetValues(const Value: TStrings);
begin
  FValues.Assign(Value);
end;

function TCWSFMXListItem.GetValue(const AName: string): string;
begin
  Result := FValues.Values[AName];
end;

procedure TCWSFMXListItem.SetValue(const AName, Value: string);
begin
  FValues.Values[AName] := Value;
end;

procedure TCWSFMXListItem.SetEnabled(const Value: Boolean);
begin
  if FEnabled <> Value then
  begin
    FEnabled := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListItem.SetSelected(const Value: Boolean);
var
  View: TCWSFMXListView;
begin
  if FSelected = Value then
    Exit;
  MarkSelected(Value);
  View := ListView;
  if View <> nil then
    View.ItemSelectedChanged(Self);
end;

procedure TCWSFMXListItem.MarkSelected(const Value: Boolean);
begin
  if FSelected = Value then
    Exit;
  FSelected := Value;
  if Collection is TCWSFMXListItems then
    if Value then
      Inc(TCWSFMXListItems(Collection).FSelectedCount)
    else
      Dec(TCWSFMXListItems(Collection).FSelectedCount);
end;

procedure TCWSFMXListItem.SetLoaded(const Value: Boolean);
begin
  if FLoaded <> Value then
  begin
    FLoaded := Value;
    Changed(False);
  end;
end;

{ TCWSFMXListItems }

function TCWSFMXListItems.Add: TCWSFMXListItem;
begin
  Result := TCWSFMXListItem(inherited Add);
end;

function TCWSFMXListItems.Add(const AText, ADetail: string): TCWSFMXListItem;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Text := AText;
    Result.Detail := ADetail;
  finally
    EndUpdate;
  end;
end;

function TCWSFMXListItems.GetItem(const AIndex: Integer): TCWSFMXListItem;
begin
  Result := TCWSFMXListItem(inherited GetItem(AIndex));
end;

function TCWSFMXListItems.ListView: TCWSFMXListView;
begin
  if GetOwner is TCWSFMXListView then
    Result := TCWSFMXListView(GetOwner)
  else
    Result := nil;
end;

procedure TCWSFMXListItems.Notify(Item: TCollectionItem; Action: System.Classes.TCollectionNotification);
begin
  inherited;
  // An item can come and go selected (its Collection is writable).
  if (Item is TCWSFMXListItem) and TCWSFMXListItem(Item).FSelected then
    case Action of
      cnAdded: Inc(FSelectedCount);
      cnExtracting: Dec(FSelectedCount);
    end;
end;

procedure TCWSFMXListItems.Update(Item: TCollectionItem);
begin
  inherited;
  if ListView <> nil then
    ListView.ItemsChanged;
end;

{ TCWSFMXListElement }

constructor TCWSFMXListElement.Create(Collection: TCollection);
begin
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  FBinding := lbText;
  FImageIndex := -1;
  FWidth := 100;
  FHeight := 20;
  FTextStyle := tbsBody;
  FColor := TAlphaColors.Null;
  FTextAlign := TTextAlign.Leading;
  FVertAlign := TTextAlign.Center;
  FTrimming := ttCharacterEllipsis;
  FIconSize := WinUIListIconSize;
  FVisible := True;
  inherited;
end;

destructor TCWSFMXListElement.Destroy;
begin
  inherited;
  FIcon.Free;
end;

procedure TCWSFMXListElement.Assign(Source: TPersistent);
var
  Src: TCWSFMXListElement;
begin
  if Source is TCWSFMXListElement then
  begin
    Src := TCWSFMXListElement(Source);
    FName := Src.FName;
    FKind := Src.FKind;
    FBinding := Src.FBinding;
    FValueName := Src.FValueName;
    FText := Src.FText;
    FIcon.Assign(Src.FIcon);
    FImageIndex := Src.FImageIndex;
    FLeft := Src.FLeft;
    FTop := Src.FTop;
    FWidth := Src.FWidth;
    FHeight := Src.FHeight;
    FAnchor := Src.FAnchor;
    FTextStyle := Src.FTextStyle;
    FForeground := Src.FForeground;
    FColor := Src.FColor;
    FTextAlign := Src.FTextAlign;
    FVertAlign := Src.FVertAlign;
    FWordWrap := Src.FWordWrap;
    FTrimming := Src.FTrimming;
    FIconSize := Src.FIconSize;
    FShape := Src.FShape;
    FCornerRadius := Src.FCornerRadius;
    FVisible := Src.FVisible;
    Changed(False);
  end
  else
    inherited;
end;

function TCWSFMXListElement.Template: TCWSFMXListTemplate;
begin
  if Collection is TCWSFMXListElements then
    Result := TCWSFMXListElements(Collection).Template
  else
    Result := nil;
end;

function TCWSFMXListElement.GetDisplayName: string;
begin
  if FName <> '' then
    Result := FName
  else
    Result := KindName(FKind);
end;

function TCWSFMXListElement.LayoutRect(const AContent: TRectF; const ADesignWidth: Single): TRectF;
var
  L, R, RightGap: Single;
begin
  RightGap := ADesignWidth - FLeft - FWidth;
  case FAnchor of
    laRight:
      begin
        R := AContent.Right - RightGap;
        L := R - FWidth;
      end;
    laStretch:
      begin
        L := AContent.Left + FLeft;
        R := Max(L, AContent.Right - RightGap);
      end;
    laCenter:
      begin
        L := AContent.Left + FLeft + Round((AContent.Width - ADesignWidth) / 2);
        R := L + FWidth;
      end;
  else
    L := AContent.Left + FLeft;
    R := L + FWidth;
  end;
  // Whole pixels: text and pictures then match WinUI.
  Result := TRectF.Create(Round(L), Round(AContent.Top + FTop), Round(R),
    Round(AContent.Top + FTop + FHeight));
end;

procedure TCWSFMXListElement.SetBounds(const ALeft, ATop, AWidth, AHeight: Single);
begin
  FLeft := ALeft;
  FTop := ATop;
  FWidth := Max(0, AWidth);
  FHeight := Max(0, AHeight);
  Changed(False);
end;

procedure TCWSFMXListElement.IconChanged(Sender: TObject);
begin
  Changed(False);
end;

function TCWSFMXListElement.IsIconSizeStored: Boolean;
begin
  Result := not SameValue(FIconSize, WinUIListIconSize);
end;

procedure TCWSFMXListElement.SetName(const Value: string);
begin
  if FName <> Value then
  begin
    FName := Value;
    Changed(False);
  end;
end;

function ElementDefaultBinding(const AKind: TCWSFMXListElementKind): TCWSFMXListBinding;
begin
  case AKind of
    lekIcon: Result := lbIcon;
    lekImage: Result := lbImage;
    lekShape, lekButton: Result := lbNone;
  else
    Result := lbText;
  end;
end;

procedure TCWSFMXListElement.SetKind(const Value: TCWSFMXListElementKind);
begin
  if FKind <> Value then
  begin
    { A new kind takes its own binding when the element still had the one of
      its old kind (a text element made an icon binds the item Icon). Not
      while loading: Binding is streamed after Kind, or not at all when it
      is the default lbText. }
    if (FBinding = ElementDefaultBinding(FKind)) and not ((Template <> nil) and (Template.ListView <> nil) and
      (csLoading in Template.ListView.ComponentState)) then
      FBinding := ElementDefaultBinding(Value);
    FKind := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetBinding(const Value: TCWSFMXListBinding);
begin
  if FBinding <> Value then
  begin
    FBinding := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetValueName(const Value: string);
begin
  if FValueName <> Value then
  begin
    FValueName := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXListElement.SetImageIndex(const Value: TImageIndex);
begin
  if FImageIndex <> Value then
  begin
    FImageIndex := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetBound(const AIndex: Integer; const Value: Single);
begin
  case AIndex of
    0: if SameValue(FLeft, Value) then Exit else FLeft := Value;
    1: if SameValue(FTop, Value) then Exit else FTop := Value;
    2: if SameValue(FWidth, Value) then Exit else FWidth := Max(0, Value);
  else
    if SameValue(FHeight, Value) then Exit else FHeight := Max(0, Value);
  end;
  Changed(False);
end;

procedure TCWSFMXListElement.SetAnchor(const Value: TCWSFMXListAnchor);
begin
  if FAnchor <> Value then
  begin
    FAnchor := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetTextStyle(const Value: TCWSFMXTextBlockStyle);
begin
  if FTextStyle <> Value then
  begin
    FTextStyle := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetForeground(const Value: TCWSFMXTextForeground);
begin
  if FForeground <> Value then
  begin
    FForeground := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetColor(const Value: TAlphaColor);
begin
  if FColor <> Value then
  begin
    FColor := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetTextAlign(const Value: TTextAlign);
begin
  if FTextAlign <> Value then
  begin
    FTextAlign := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetVertAlign(const Value: TTextAlign);
begin
  if FVertAlign <> Value then
  begin
    FVertAlign := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetWordWrap(const Value: Boolean);
begin
  if FWordWrap <> Value then
  begin
    FWordWrap := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetTrimming(const Value: TCWSFMXTextTrimming);
begin
  if FTrimming <> Value then
  begin
    FTrimming := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetIconSize(const Value: Single);
begin
  if not SameValue(FIconSize, Value) then
  begin
    FIconSize := Max(1, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetShape(const Value: TCWSFMXListShape);
begin
  if FShape <> Value then
  begin
    FShape := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetCornerRadius(const Value: Single);
begin
  if not SameValue(FCornerRadius, Value) then
  begin
    FCornerRadius := Max(0, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXListElement.SetVisible(const Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Changed(False);
  end;
end;

{ TCWSFMXListElements }

function TCWSFMXListElements.Add: TCWSFMXListElement;
begin
  Result := TCWSFMXListElement(inherited Add);
end;

function TCWSFMXListElements.Add(const AKind: TCWSFMXListElementKind; const AName: string;
  const ALeft, ATop, AWidth, AHeight: Single): TCWSFMXListElement;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.FKind := AKind;
    Result.FName := AName;
    Result.FBinding := ElementDefaultBinding(AKind);
    Result.SetBounds(ALeft, ATop, AWidth, AHeight);
  finally
    EndUpdate;
  end;
end;

function TCWSFMXListElements.Find(const AName: string): TCWSFMXListElement;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if SameText(Items[I].Name, AName) then
      Exit(Items[I]);
  Result := nil;
end;

function TCWSFMXListElements.GetItem(const AIndex: Integer): TCWSFMXListElement;
begin
  Result := TCWSFMXListElement(inherited GetItem(AIndex));
end;

function TCWSFMXListElements.Template: TCWSFMXListTemplate;
begin
  if GetOwner is TCWSFMXListTemplate then
    Result := TCWSFMXListTemplate(GetOwner)
  else
    Result := nil;
end;

procedure TCWSFMXListElements.Update(Item: TCollectionItem);
begin
  inherited;
  if Template <> nil then
    Template.Changed(True);
end;

{ TCWSFMXListTemplate }

constructor TCWSFMXListTemplate.Create(const AOwner: TCWSFMXListView);
begin
  inherited Create;
  FOwner := AOwner;
  FItemHeight := WinUIListItemHeight;
  FPaddingLeft := WinUIListItemPaddingLeft;
  FPaddingRight := WinUIListItemPaddingRight;
  FDesignWidth := WinUIListDesignWidth;
  FElements := TCWSFMXListElements.Create(Self, TCWSFMXListElement);
  FDefaultElements := TCWSFMXListElements.Create(nil, TCWSFMXListElement);
end;

destructor TCWSFMXListTemplate.Destroy;
begin
  FDefaultElements.Free;
  FElements.Free;
  inherited;
end;

procedure TCWSFMXListTemplate.Assign(Source: TPersistent);
var
  Src: TCWSFMXListTemplate;
begin
  if Source is TCWSFMXListTemplate then
  begin
    Src := TCWSFMXListTemplate(Source);
    FApplying := True;
    try
      FItemHeight := Src.FItemHeight;
      FPaddingLeft := Src.FPaddingLeft;
      FPaddingRight := Src.FPaddingRight;
      FDesignWidth := Src.FDesignWidth;
      FElements.Assign(Src.FElements);
      FPreset := Src.FPreset;
    finally
      FApplying := False;
    end;
    Changed(False);
  end
  else
    inherited;
end;

function TCWSFMXListTemplate.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

procedure TCWSFMXListTemplate.Changed(const AElementsChanged: Boolean);
begin
  // An edited element makes the template a custom one.
  if AElementsChanged and not FApplying and (FOwner <> nil) and
    not (csLoading in FOwner.ComponentState) then
    FPreset := lpCustom;
  if FOwner <> nil then
    FOwner.TemplateChanged;
end;

function TCWSFMXListTemplate.DesignContentWidth: Single;
begin
  Result := Max(1, FDesignWidth - FPaddingLeft - FPaddingRight);
end;

function TCWSFMXListTemplate.EffectiveElements: TCWSFMXListElements;
var
  E: TCWSFMXListElement;
begin
  if FElements.Count > 0 then
    Exit(FElements);
  // Without elements an item shows its text, stretched and centered.
  if FDefaultElements.Count = 0 then
  begin
    E := FDefaultElements.Add;
    E.FName := 'Text';
    E.FAnchor := laStretch;
  end
  else
    E := FDefaultElements[0];
  E.FLeft := 0;
  E.FTop := 0;
  E.FWidth := DesignContentWidth;
  E.FHeight := FItemHeight;
  Result := FDefaultElements;
end;

procedure TCWSFMXListTemplate.ApplyPreset(const APreset: TCWSFMXListPreset);
var
  W: Single;
  E: TCWSFMXListElement;
begin
  if APreset = lpCustom then
  begin
    FPreset := lpCustom;
    Exit;
  end;
  FApplying := True;
  FElements.BeginUpdate;
  try
    FElements.Clear;
    W := DesignContentWidth;
    case APreset of
      lpText:
        begin
          FItemHeight := WinUIListItemHeight;
          FElements.Add(lekText, 'Text', 0, 0, W, FItemHeight).FAnchor := laStretch;
        end;
      lpTextDetail:
        begin
          // Two lines of the Contacts sample without the picture.
          FItemHeight := 50;
          E := FElements.Add(lekText, 'Text', 0, 6, W, 19);
          E.FAnchor := laStretch;
          E.FTextStyle := tbsBodyStrong;
          E.FVertAlign := TTextAlign.Leading;
          E := FElements.Add(lekText, 'Detail', 0, 25, W, 19);
          E.FBinding := lbDetail;
          E.FAnchor := laStretch;
          E.FForeground := tfSecondary;
          E.FVertAlign := TTextAlign.Leading;
        end;
      lpIconText:
        begin
          // 16 px icon, 12 px to the text (the NavigationViewItem spacing).
          FItemHeight := WinUIListItemHeight;
          FElements.Add(lekIcon, 'Icon', 0, 12, 16, 16);
          FElements.Add(lekText, 'Text', 28, 0, W - 28, FItemHeight).FAnchor := laStretch;
        end;
      lpContact:
        begin
          { The Contacts template of WinUI Gallery: a 32 px picture with a
            margin of 6, the name (BaseTextBlockStyle) and the company
            (BodyTextBlockStyle) 12 px after it, 6 px from the top and the
            bottom of the 50 px item. }
          FItemHeight := 50;
          FElements.Add(lekAvatar, 'Picture', 6, 9, 32, 32);
          E := FElements.Add(lekText, 'Name', 56, 6, W - 56, 19);
          E.FAnchor := laStretch;
          E.FTextStyle := tbsBodyStrong;
          E.FVertAlign := TTextAlign.Leading;
          E := FElements.Add(lekText, 'Company', 56, 25, W - 56, 19);
          E.FBinding := lbDetail;
          E.FAnchor := laStretch;
          E.FVertAlign := TTextAlign.Leading;
        end;
      lpImageText:
        begin
          FItemHeight := 64;
          E := FElements.Add(lekImage, 'Image', 0, 8, 48, 48);
          E.FCornerRadius := WinUIControlCornerRadius;
          E := FElements.Add(lekText, 'Text', 60, 12, W - 60, 19);
          E.FAnchor := laStretch;
          E.FTextStyle := tbsBodyStrong;
          E.FVertAlign := TTextAlign.Leading;
          E := FElements.Add(lekText, 'Detail', 60, 33, W - 60, 19);
          E.FBinding := lbDetail;
          E.FAnchor := laStretch;
          E.FForeground := tfSecondary;
          E.FVertAlign := TTextAlign.Leading;
        end;
    end;
    FPreset := APreset;
  finally
    FElements.EndUpdate;
    FApplying := False;
  end;
  Changed(False);
end;

procedure TCWSFMXListTemplate.SetPreset(const Value: TCWSFMXListPreset);
begin
  // While loading the elements come from the stream.
  if (FOwner <> nil) and (csLoading in FOwner.ComponentState) then
    FPreset := Value
  else if FPreset <> Value then
    ApplyPreset(Value);
end;

procedure TCWSFMXListTemplate.SetItemHeight(const Value: Integer);
const
  Eps = 0.01;
var
  I, Old: Integer;
  E: TCWSFMXListElement;
  Recenter: Boolean;

  function IsFull: Boolean;
  begin
    Result := SameValue(E.FTop, 0, Eps) and SameValue(E.FHeight, Old, Eps);
  end;

begin
  if FItemHeight = Max(1, Value) then
    Exit;
  Old := FItemHeight;
  FItemHeight := Max(1, Value);
  // While loading the bounds of the elements come from the stream.
  if (FOwner = nil) or not (csLoading in FOwner.ComponentState) then
  begin
    { A layout with other elements (two lines of text beside a picture) stays
      as it was designed: its parts would move apart. }
    Recenter := True;
    for I := 0 to FElements.Count - 1 do
    begin
      E := FElements[I];
      if not IsFull and not SameValue(E.FTop * 2 + E.FHeight, Old, Eps) then
        Recenter := False;
    end;
    for I := 0 to FElements.Count - 1 do
    begin
      E := FElements[I];
      if IsFull then
        E.FHeight := FItemHeight
      else if Recenter then
        E.FTop := (FItemHeight - E.FHeight) / 2;
    end;
  end;
  Changed(False);
end;

procedure TCWSFMXListTemplate.SetPaddingLeft(const Value: Integer);
begin
  if FPaddingLeft <> Value then
  begin
    FPaddingLeft := Max(0, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXListTemplate.SetPaddingRight(const Value: Integer);
begin
  if FPaddingRight <> Value then
  begin
    FPaddingRight := Max(0, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXListTemplate.SetDesignWidth(const Value: Integer);
begin
  if FDesignWidth <> Value then
  begin
    FDesignWidth := Max(FPaddingLeft + FPaddingRight + 1, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXListTemplate.SetElements(const Value: TCWSFMXListElements);
begin
  FElements.Assign(Value);
end;

{ TCWSFMXListView }

constructor TCWSFMXListView.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TCWSFMXListItems.Create(Self, TCWSFMXListItem);
  FTemplate := TCWSFMXListTemplate.Create(Self);
  FScratch := TCWSFMXListItems.Create(nil, TCWSFMXListItem);
  FScratch.Add;
  FScratchIndex := -1;
  FVirtualSelected := TCWSFMXIndexRanges.Create;
  FNotifier := TCWSFMXRangeNotifier.Create(Self, GetVirtualView);
  FSelectionMode := lsmSingle;
  FSelectionFollowsFocus := True;
  FHoverColor := TAlphaColors.Null;
  FAccentColor := TAlphaColors.Null;
  FCurrentIndex := -1;
  FAnchorIndex := -1;
  FHoverIndex := -1;
  FHoverElement := -1;
  FPressedIndex := -1;
  FPressedElement := -1;
  FSmoothScrolling := True;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  AutoCapture := True;
  FVBar := TCWSFMXScrollBar.CreateForHost(Self, Self, True);
  FVBar.Parent := Self;
  if not (csDesigning in ComponentState) then
  begin
    FTimer := TTimer.Create(nil);
    FTimer.Interval := IdleInterval;
    FTimer.OnTimer := TimerTick;
    FTimer.Enabled := True;
  end;
  SetBounds(Position.X, Position.Y, WinUIListDefaultWidth, WinUIListDefaultHeight);
  FAlive := TListAliveFlag.Create;
  TListAliveFlag(FAlive as TObject).Alive := True;
  FImageCache := TObjectDictionary<string, TBitmap>.Create([doOwnsValues]);
  FBoxCache := TObjectDictionary<UInt64, TBitmap>.Create([doOwnsValues]);
  FImageLink := TImageLink.Create;
  FImageLink.IgnoreIndex := True;
  FImageLink.OnChange := ImagesChanged;
end;

destructor TCWSFMXListView.Destroy;
begin
  TListAliveFlag(FAlive as TObject).Alive := False;
  FAlive := nil;
  TCWSFMXAnimator.Unsubscribe(AnimTick);
  FreeAndNil(FTimer);
  FVirtualMode := False;
  FreeAndNil(FNotifier);
  FreeAndNil(FVirtualSelected);
  FImageLink.Free;
  FImageCache.Free;
  FLayout.Free;
  FBoxCache.Free;
  // Items first: a selected item tells the view when it goes.
  FreeAndNil(FItems);
  FScratch.Free;
  FTemplate.Free;
  inherited;
end;

procedure TCWSFMXListView.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FImages) then
    Images := nil;
end;

procedure TCWSFMXListView.SetImages(const Value: TCustomImageList);
begin
  if FImages <> Value then
  begin
    if FImages <> nil then
      FImages.RemoveFreeNotification(Self);
    FImages := Value;
    if FImages <> nil then
      FImages.FreeNotification(Self);
    FImageLink.Images := FImages;
    ImagesChanged(nil);
  end;
end;

procedure TCWSFMXListView.ImagesChanged(Sender: TObject);
begin
  if FImageCache <> nil then
    FImageCache.Clear;
  Repaint;
end;

procedure TCWSFMXListView.CheckCaches;
begin
  if FCacheGeneration = CWSFMXBitmapGeneration then
    Exit;
  FCacheGeneration := CWSFMXBitmapGeneration;
  FImageCache.Clear;
  FBoxCache.Clear;
end;

function TCWSFMXListView.CachedImage(const AIndex: Integer; const ASize: TSizeF): TBitmap;
var
  Key: string;
  AliveRef: IInterface;
begin
  Result := nil;
  if (FImages = nil) or (AIndex < 0) or (AIndex >= FImages.Count) or (ASize.Width < 1) then
    Exit;
  CheckCaches;
  Key := Format('%d:%d:%d', [AIndex, Round(ASize.Width), Round(ASize.Height)]);
  if FImageCache.TryGetValue(Key, Result) then
    Exit;
  FImageCache.Add(Key, nil);
  if FImageQueued then
    Exit;
  FImageQueued := True;
  AliveRef := FAlive;
  TThread.ForceQueue(nil,
    procedure
    var
      Pair: TPair<string, TBitmap>;
      Keys: TArray<string>;
      Parts: TArray<string>;
      K: string;
      Src, Pic: TBitmap;
      Index: Integer;
      Fetched: Boolean;
    begin
      if not TListAliveFlag(AliveRef as TObject).Alive then
        Exit;
      FImageQueued := False;
      if FImages = nil then
        Exit;
      Keys := nil;
      for Pair in FImageCache do
        if Pair.Value = nil then
          Keys := Keys + [Pair.Key];
      Fetched := False;
      for K in Keys do
      begin
        Parts := K.Split([':']);
        Index := StrToInt(Parts[0]);
        if Index >= FImages.Count then
          Continue;
        Src := FImages.Bitmap(TSizeF.Create(StrToInt(Parts[1]), StrToInt(Parts[2])), Index);
        if (Src = nil) or Src.IsEmpty then
          Continue;
        Pic := TBitmap.Create;
        Pic.Assign(Src);
        FImageCache.AddOrSetValue(K, Pic);
        Fetched := True;
      end;
      if Fetched then
        Repaint;
    end);
end;

procedure TCWSFMXListView.BeginUpdate;
begin
  inherited;
  Inc(FUpdateCount);
end;

procedure TCWSFMXListView.EndUpdate;
begin
  inherited;
  if FUpdateCount > 0 then
  begin
    Dec(FUpdateCount);
    if FUpdateCount = 0 then
      ItemsChanged;
  end;
end;

function TCWSFMXListView.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    if TAlphaColorRec(FAccentColor).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark, TCWSFMXAccentColors.FromColor(FAccentColor));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXListView.PaletteChanged;
begin
  FPaletteValid := False;
  FBoxCache.Clear;
  Repaint;
  FVBar.Repaint;
end;

procedure TCWSFMXListView.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXListView.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXListView.Loaded;
begin
  inherited;
  FPaletteValid := False;
  ItemsChanged;
end;

procedure TCWSFMXListView.Resize;
begin
  inherited;
  LayoutBars;
  ClampScroll;
  QueueRange;
end;

procedure TCWSFMXListView.ClampScroll;
var
  Pos, Range, Viewport, Extent: Double;
begin
  GetScrollMetrics(Pos, Range, Viewport, Extent);
  if FScrollY > Range then
    FScrollY := Range;
  if FScrollY < 0 then
    FScrollY := 0;
end;

procedure TCWSFMXListView.ItemsChanged;
var
  N: Integer;
begin
  if (FUpdateCount > 0) or (csLoading in ComponentState) or (FItems = nil) then
    Exit;
  FScratchIndex := -1;
  N := GetItemCount;
  if FCurrentIndex >= N then
    FCurrentIndex := N - 1;
  if FAnchorIndex >= N then
    FAnchorIndex := N - 1;
  ClampScroll;
  LayoutBars;
  UpdateHover;
  Repaint;
  FVBar.Repaint;
  QueueRange;
end;

procedure TCWSFMXListView.TemplateChanged;
begin
  if csLoading in ComponentState then
    Exit;
  ItemsChanged;
end;

procedure TCWSFMXListView.RefreshItems;
begin
  FScratchIndex := -1;
  FNotifier.Reset;
  ItemsChanged;
end;

procedure TCWSFMXListView.InvalidateItems(const AFirst, ALast: Integer);
var
  First, Last: Integer;
begin
  if not FVirtualMode then
    Exit;
  if (FScratchIndex >= AFirst) and (FScratchIndex <= ALast) then
    FScratchIndex := -1;
  if (FUpdateCount = 0) and GetVisibleItems(First, Last) and (AFirst <= Last) and (ALast >= First) then
  begin
    UpdateHover;
    Repaint;
  end;
end;

function TCWSFMXListView.GetVisibleItems(out AFirst, ALast: Integer): Boolean;
var
  Top, Bottom: Int64;
begin
  Top := Round(FScrollY);
  Bottom := Top + Ceil(Height);
  AFirst := Top div ItemHeight;
  ALast := Min(MaxInt, (Bottom - 1) div ItemHeight);
  Result := Bottom > Top;
end;

function TCWSFMXListView.GetVirtualView(out AFirst, ALast, ACount: Integer): Boolean;
begin
  ACount := FItemCount;
  Result := GetVisibleItems(AFirst, ALast) and FVirtualMode and (FUpdateCount = 0);
end;

procedure TCWSFMXListView.QueueRange;
begin
  if FVirtualMode and (FUpdateCount = 0) and
    ([csLoading, csDesigning, csDestroying] * ComponentState = []) then
    FNotifier.Queue;
end;

function TCWSFMXListView.GetHasMoreItems: Boolean;
begin
  Result := FNotifier.HasMoreItems;
end;

procedure TCWSFMXListView.SetHasMoreItems(const Value: Boolean);
begin
  FNotifier.HasMoreItems := Value;
  QueueRange;
end;

function TCWSFMXListView.GetOnRangeNeeded: TCWSFMXRangeNeededEvent;
begin
  Result := FNotifier.OnRangeNeeded;
end;

procedure TCWSFMXListView.SetOnRangeNeeded(const Value: TCWSFMXRangeNeededEvent);
begin
  FNotifier.OnRangeNeeded := Value;
  QueueRange;
end;

function TCWSFMXListView.GetOnLoadMore: TNotifyEvent;
begin
  Result := FNotifier.OnLoadMore;
end;

procedure TCWSFMXListView.SetOnLoadMore(const Value: TNotifyEvent);
begin
  FNotifier.OnLoadMore := Value;
  QueueRange;
end;

procedure TCWSFMXListView.SetItems(const Value: TCWSFMXListItems);
begin
  FItems.Assign(Value);
end;

procedure TCWSFMXListView.SetTemplate(const Value: TCWSFMXListTemplate);
begin
  FTemplate.Assign(Value);
end;

procedure TCWSFMXListView.SetVirtualMode(const Value: Boolean);
begin
  if FVirtualMode <> Value then
  begin
    FVirtualMode := Value;
    FVirtualSelected.Clear;
    FNotifier.Reset;
    FCurrentIndex := -1;
    FAnchorIndex := -1;
    ItemsChanged;
  end;
end;

procedure TCWSFMXListView.SetItemCount(const Value: Integer);
var
  Dropped: Boolean;
begin
  if FItemCount = Max(0, Value) then
    Exit;
  FItemCount := Max(0, Value);
  Dropped := FVirtualSelected.Truncate(FItemCount);
  FNotifier.CountChanged;
  ItemsChanged;
  if Dropped then
    SelectionModified;
end;

procedure TCWSFMXListView.SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
begin
  if AField <> Value then
  begin
    AField := Value;
    FPaletteValid := False;
    Repaint;
  end;
end;

procedure TCWSFMXListView.SetHoverColor(const Value: TAlphaColor);
begin
  SetColorOverride(FHoverColor, Value);
end;

procedure TCWSFMXListView.SetAccentColor(const Value: TAlphaColor);
begin
  SetColorOverride(FAccentColor, Value);
end;

procedure TCWSFMXListView.SetEmptyText(const Value: string);
begin
  if FEmptyText <> Value then
  begin
    FEmptyText := Value;
    Repaint;
  end;
end;

function TCWSFMXListView.GetItemCount: Integer;
begin
  if FVirtualMode then
    Result := FItemCount
  else if FItems <> nil then
    Result := FItems.Count
  else
    Result := 0;
end;

function TCWSFMXListView.GetItemData(const AIndex: Integer): TCWSFMXListItem;
begin
  if (AIndex < 0) or (AIndex >= GetItemCount) then
    Exit(nil);
  if not FVirtualMode then
    Exit(FItems[AIndex]);
  Result := FScratch[0];
  if FScratchIndex = AIndex then
    Exit;
  Result.Clear;
  FScratchIndex := AIndex;
  if Assigned(FOnGetItem) then
    FOnGetItem(Self, AIndex, Result);
  Result.MarkSelected(GetSelected(AIndex));
end;

function TCWSFMXListView.IsItemEnabled(const AIndex: Integer): Boolean;
var
  Item: TCWSFMXListItem;
begin
  Item := GetItemData(AIndex);
  Result := (Item <> nil) and Item.Enabled;
end;

function TCWSFMXListView.IsItemLoaded(const AIndex: Integer): Boolean;
var
  Item: TCWSFMXListItem;
begin
  Item := GetItemData(AIndex);
  Result := (Item <> nil) and Item.Loaded;
end;

{ Selection }

function TCWSFMXListView.BeginSelectionChange: Boolean;
begin
  Inc(FSelectionChanging);
  Result := True;
end;

procedure TCWSFMXListView.EndSelectionChange;
begin
  Dec(FSelectionChanging);
  if (FSelectionChanging = 0) and FSelectionDirty then
  begin
    FSelectionDirty := False;
    FScratchIndex := -1;
    Repaint;
    if Assigned(FOnSelectionChanged) and not (csLoading in ComponentState) then
      FOnSelectionChanged(Self);
  end;
end;

procedure TCWSFMXListView.SelectionModified;
begin
  FSelectionDirty := True;
  if FSelectionChanging = 0 then
  begin
    BeginSelectionChange;
    EndSelectionChange;
  end;
end;

procedure TCWSFMXListView.ItemSelectedChanged(const AItem: TCWSFMXListItem);
var
  I: Integer;
begin
  if csDestroying in ComponentState then
    Exit;
  // Selected set on an item (code, the designer, loading): keep the mode's rules.
  if AItem.FSelected and not (csLoading in ComponentState) then
  begin
    if FSelectionMode = lsmNone then
    begin
      AItem.MarkSelected(False);
      Exit;
    end;
    if FSelectionMode = lsmSingle then
    begin
      I := 0;
      while FItems.FSelectedCount > 1 do
      begin
        if FItems[I] <> AItem then
          FItems[I].MarkSelected(False);
        Inc(I);
      end;
    end;
  end;
  SelectionModified;
end;

procedure TCWSFMXListView.SetItemSelectedRaw(const AIndex: Integer; const Value: Boolean);
begin
  if (AIndex < 0) or (AIndex >= GetItemCount) then
    Exit;
  if FVirtualMode then
  begin
    if Value then
      FSelectionDirty := FVirtualSelected.Add(AIndex) or FSelectionDirty
    else
      FSelectionDirty := FVirtualSelected.Remove(AIndex) or FSelectionDirty;
  end
  else if FItems[AIndex].FSelected <> Value then
  begin
    FItems[AIndex].MarkSelected(Value);
    FSelectionDirty := True;
  end;
end;

procedure TCWSFMXListView.ClearSelectionRaw;
var
  I: Integer;
begin
  if GetSelectedCount = 0 then
    Exit;
  FSelectionDirty := True;
  if FVirtualMode then
  begin
    FVirtualSelected.Clear;
    Exit;
  end;
  I := 0;
  while FItems.FSelectedCount > 0 do
  begin
    FItems[I].MarkSelected(False);
    Inc(I);
  end;
end;

function TCWSFMXListView.GetSelected(const AIndex: Integer): Boolean;
begin
  if (AIndex < 0) or (AIndex >= GetItemCount) then
    Exit(False);
  if FVirtualMode then
    Result := FVirtualSelected.Contains(AIndex)
  else
    Result := FItems[AIndex].FSelected;
end;

procedure TCWSFMXListView.SetSelected(const AIndex: Integer; const Value: Boolean);
begin
  if (AIndex < 0) or (AIndex >= GetItemCount) or (GetSelected(AIndex) = Value) then
    Exit;
  if Value and (FSelectionMode = lsmNone) then
    Exit;
  BeginSelectionChange;
  try
    if Value and (FSelectionMode = lsmSingle) then
      ClearSelectionRaw;
    SetItemSelectedRaw(AIndex, Value);
  finally
    EndSelectionChange;
  end;
end;

function TCWSFMXListView.GetSelectedIndex: Integer;
begin
  if FVirtualMode then
    Exit(FVirtualSelected.FirstIndex);
  if GetSelectedCount = 0 then
    Exit(-1);
  Result := 0;
  while not FItems[Result].FSelected do
    Inc(Result);
end;

procedure TCWSFMXListView.SetSelectedIndex(const Value: Integer);
begin
  if FSelectionMode = lsmNone then
    Exit;
  BeginSelectionChange;
  try
    ClearSelectionRaw;
    SetItemSelectedRaw(Value, True);
    if (Value >= 0) and (Value < GetItemCount) then
    begin
      FCurrentIndex := Value;
      FAnchorIndex := Value;
    end;
  finally
    EndSelectionChange;
  end;
end;

function TCWSFMXListView.GetSelectedCount: Integer;
begin
  if FVirtualMode then
    Result := FVirtualSelected.Count
  else if FItems <> nil then
    Result := FItems.FSelectedCount
  else
    Result := 0;
end;

function TCWSFMXListView.SelectedIndices: TArray<Integer>;
var
  Range: TCWSFMXIndexRange;
  I, N: Integer;
begin
  SetLength(Result, GetSelectedCount);
  N := 0;
  if FVirtualMode then
  begin
    for Range in FVirtualSelected do
      for I := Range.First to Range.Last do
      begin
        Result[N] := I;
        Inc(N);
      end;
    Exit;
  end;
  I := 0;
  while N < Length(Result) do
  begin
    if FItems[I].FSelected then
    begin
      Result[N] := I;
      Inc(N);
    end;
    Inc(I);
  end;
end;

function TCWSFMXListView.SelectedRanges: TArray<TCWSFMXIndexRange>;
var
  Index, N: Integer;
begin
  if FVirtualMode then
  begin
    SetLength(Result, FVirtualSelected.RangeCount);
    for N := 0 to High(Result) do
      Result[N] := FVirtualSelected[N];
    Exit;
  end;
  Result := nil;
  N := 0;
  for Index in SelectedIndices do
    if (N > 0) and (Result[N - 1].Last = Index - 1) then
      Result[N - 1].Last := Index
    else
    begin
      if N = Length(Result) then
        SetLength(Result, Max(4, N * 2));
      Result[N] := TCWSFMXIndexRange.Create(Index, Index);
      Inc(N);
    end;
  SetLength(Result, N);
end;

procedure TCWSFMXListView.SelectAll;
begin
  if not (FSelectionMode in [lsmMultiple, lsmExtended]) then
    Exit;
  BeginSelectionChange;
  try
    SelectRange(0, GetItemCount - 1, True);
  finally
    EndSelectionChange;
  end;
end;

procedure TCWSFMXListView.ClearSelection;
begin
  BeginSelectionChange;
  try
    ClearSelectionRaw;
  finally
    EndSelectionChange;
  end;
end;

procedure TCWSFMXListView.SetSelectionMode(const Value: TCWSFMXListSelectionMode);
var
  First, I: Integer;
begin
  if FSelectionMode = Value then
    Exit;
  FSelectionMode := Value;
  if csLoading in ComponentState then
    Exit;
  BeginSelectionChange;
  try
    case Value of
      lsmNone: ClearSelectionRaw;
      lsmSingle:
        begin
          // Single keeps the first selected item only.
          First := GetSelectedIndex;
          if FVirtualMode then
            FVirtualSelected.RemoveRange(First + 1, MaxInt)
          else
          begin
            I := First + 1;
            while FItems.FSelectedCount > 1 do
            begin
              FItems[I].MarkSelected(False);
              Inc(I);
            end;
          end;
        end;
    end;
    FSelectionDirty := True; // the check boxes come and go
  finally
    EndSelectionChange;
  end;
end;

procedure TCWSFMXListView.SelectOnly(const AIndex: Integer);
begin
  ClearSelectionRaw;
  SetItemSelectedRaw(AIndex, True);
end;

procedure TCWSFMXListView.SelectRange(const AFrom, ATo: Integer; const AKeep: Boolean);
var
  I: Integer;
begin
  if not AKeep then
    ClearSelectionRaw;
  if FVirtualMode then
  begin
    { The range at once. Enabled is not looked at: that would be an OnGetItem
      for every item, loaded or not. }
    FSelectionDirty := FVirtualSelected.AddRange(Min(AFrom, ATo), Min(Max(AFrom, ATo), GetItemCount - 1)) or
      FSelectionDirty;
    Exit;
  end;
  for I := Min(AFrom, ATo) to Max(AFrom, ATo) do
    if IsItemEnabled(I) then
      SetItemSelectedRaw(I, True);
end;

procedure TCWSFMXListView.ClickItem(const AIndex: Integer; const AShift: TShiftState);
begin
  if (AIndex < 0) or (AIndex >= GetItemCount) or not IsItemEnabled(AIndex) then
    Exit;
  BeginSelectionChange;
  try
    case FSelectionMode of
      lsmSingle:
        if (ssCtrl in AShift) and GetSelected(AIndex) then
          SetItemSelectedRaw(AIndex, False)
        else
          SelectOnly(AIndex);
      lsmMultiple:
        SetItemSelectedRaw(AIndex, not GetSelected(AIndex));
      lsmExtended:
        if (ssShift in AShift) and (FAnchorIndex >= 0) then
          SelectRange(FAnchorIndex, AIndex, ssCtrl in AShift)
        else if ssCtrl in AShift then
          SetItemSelectedRaw(AIndex, not GetSelected(AIndex))
        else
          SelectOnly(AIndex);
    end;
    if not ((FSelectionMode = lsmExtended) and (ssShift in AShift) and (FAnchorIndex >= 0)) then
      FAnchorIndex := AIndex;
    FCurrentIndex := AIndex;
  finally
    EndSelectionChange;
  end;
  Repaint;
  if Assigned(FOnItemClick) then
    FOnItemClick(Self, AIndex);
end;

procedure TCWSFMXListView.MoveCurrent(const AIndex: Integer; const AShift: TShiftState);
var
  N, I: Integer;
begin
  N := GetItemCount;
  if N = 0 then
    Exit;
  I := EnsureRange(AIndex, 0, N - 1);
  FCurrentIndex := I;
  BeginSelectionChange;
  try
    case FSelectionMode of
      lsmSingle:
        if FSelectionFollowsFocus and not (ssCtrl in AShift) and IsItemEnabled(I) then
        begin
          SelectOnly(I);
          FAnchorIndex := I;
        end;
      lsmExtended:
        if ssShift in AShift then
        begin
          if FAnchorIndex < 0 then
            FAnchorIndex := I;
          SelectRange(FAnchorIndex, I, ssCtrl in AShift);
        end
        else if not (ssCtrl in AShift) and IsItemEnabled(I) then
        begin
          SelectOnly(I);
          FAnchorIndex := I;
        end;
    end;
  finally
    EndSelectionChange;
  end;
  ScrollIntoView(I);
  Repaint;
end;

{ Geometry }

function TCWSFMXListView.ItemHeight: Integer;
begin
  Result := FTemplate.ItemHeight;
end;

function TCWSFMXListView.ItemRect(const AIndex: Integer): TRectF;
var
  Top: Single;
begin
  // The difference first, in whole pixels: a Single cannot hold the two offsets.
  Top := Integer(EnsureRange(Int64(AIndex) * ItemHeight - Round(FScrollY), -MaxInt, MaxInt));
  Result := TRectF.Create(0, Top, Width, Top + ItemHeight);
end;

function TCWSFMXListView.BackplateRect(const AIndex: Integer): TRectF;
begin
  Result := ItemRect(AIndex);
  Result.Inflate(-WinUIListBackplateInsetX, -WinUIListBackplateInsetY);
end;

function TCWSFMXListView.ContentRect(const AIndex: Integer): TRectF;
begin
  Result := ContentRectAt(ItemRect(AIndex));
end;

function TCWSFMXListView.ContentRectAt(const ARect: TRectF): TRectF;
begin
  Result := ARect;
  Result.Left := Result.Left + FTemplate.PaddingLeft;
  if FSelectionMode = lsmMultiple then
    Result.Left := Result.Left + WinUIListMultiContentShift;
  Result.Right := Max(Result.Left, Result.Right - FTemplate.PaddingRight);
end;

function TCWSFMXListView.ItemAt(const X, Y: Single): Integer;
var
  Index: Int64;
begin
  if (X < 0) or (X >= Width) or (Y < 0) or (Y >= Height) then
    Exit(-1);
  Index := (Round(FScrollY) + Trunc(Y)) div ItemHeight;
  if Index < GetItemCount then
    Result := Index
  else
    Result := -1;
end;

function TCWSFMXListView.ElementAt(const AIndex: Integer; const X, Y: Single): Integer;
var
  Elements: TCWSFMXListElements;
  Content: TRectF;
  I: Integer;
  E: TCWSFMXListElement;
begin
  Result := -1;
  if (AIndex < 0) or (AIndex >= GetItemCount) then
    Exit;
  Elements := FTemplate.EffectiveElements;
  Content := ContentRect(AIndex);
  for I := Elements.Count - 1 downto 0 do
  begin
    E := Elements[I];
    if E.Visible and (E.Kind = lekButton) and
      E.LayoutRect(Content, FTemplate.DesignContentWidth).Contains(TPointF.Create(X, Y)) then
    begin
      if IsItemLoaded(AIndex) then
        Result := I;
      Exit;
    end;
  end;
end;

function TCWSFMXListView.TopIndex: Integer;
begin
  Result := Min(Trunc(FScrollY / ItemHeight), Max(0, GetItemCount - 1));
end;

procedure TCWSFMXListView.ScrollIntoView(const AIndex: Integer);
var
  Top, Bottom: Double;
begin
  if (AIndex < 0) or (AIndex >= GetItemCount) then
    Exit;
  FWheelActive := False;
  Top := Int64(AIndex) * ItemHeight;
  Bottom := Top + ItemHeight;
  if Top < FScrollY then
    MoveTo(Top)
  else if Bottom > FScrollY + Height then
    MoveTo(Bottom - Height);
end;

{ Painting }

procedure TCWSFMXListView.EnsureTextLayout(const ACanvas: TCanvas);
begin
  if (FLayout <> nil) and (FLayoutCanvas = ACanvas.ClassType) then
    Exit;
  FreeAndNil(FLayout);
  FLayoutCanvas := ACanvas.ClassType;
  FLayout := TTextLayoutManager.TextLayoutByCanvas(ACanvas.ClassType).Create(ACanvas);
  FillChar(FCapitals, SizeOf(FCapitals), 0);
end;

function TCWSFMXListView.Capitals(const ACanvas: TCanvas; const AStyle: TCWSFMXTextBlockStyle): TCapitals;
var
  Layout: TTextLayout;
  Path: TPathData;
  Ink: TRectF;
  Size: Single;
  Weight: TFontWeight;
begin
  if not FCapitals[AStyle].Measured then
  begin
    FCapitals[AStyle].Measured := True;
    {$IFDEF MSWINDOWS}
    { GDI+ moves the glyphs off their outline to fit pixels; there the
      centered line is right and Line stays 0. }
    if not (ACanvas is TCustomCanvasD2D) then
      Exit(FCapitals[AStyle]);
    {$ENDIF}
    WinUITextBlockStyleFont(AStyle, Size, Weight);
    Path := nil;
    Layout := TTextLayoutManager.TextLayoutByCanvas(ACanvas.ClassType).Create(ACanvas);
    try
      Path := TPathData.Create;
      Layout.BeginUpdate;
      Layout.MaxSize := TPointF.Create(10000, 10000);
      Layout.WordWrap := False;
      Layout.Font.Family := WinUIFontFamilyForSize(Size);
      Layout.Font.Size := Size;
      Layout.Font.StyleExt := TFontStyleExt.Create(Weight, TFontSlant.Regular, TFontStretch.Regular, []);
      Layout.Text := 'H';
      Layout.EndUpdate;
      // FMX has no font metrics; the outline of "H" gives the cap height and the baseline.
      Layout.ConvertToPath(Path);
      Ink := Path.GetBounds;
      if not Ink.IsEmpty then
      begin
        FCapitals[AStyle].Line := Layout.TextHeight;
        FCapitals[AStyle].Top := Ink.Top;
        FCapitals[AStyle].Baseline := Ink.Bottom;
      end;
    finally
      Path.Free;
      Layout.Free;
    end;
  end;
  Result := FCapitals[AStyle];
end;

/// <summary>Y on the nearest device pixel of ACanvas (any scaling).</summary>
function SnapToPixelY(const ACanvas: TCanvas; const Y: Single): Single;
var
  M: TMatrix;
  Factor: Single;
begin
  M := ACanvas.Matrix;
  Factor := M.m22 * ACanvas.Scale;
  if (Factor <= 0) or not SameValue(M.m12, 0, 0.001) or not SameValue(M.m21, 0, 0.001) then
    Exit(Round(Y));
  Result := (Floor(Y * Factor + M.m32 * ACanvas.Scale + 0.5) - M.m32 * ACanvas.Scale) / Factor;
end;

function TCWSFMXListView.ItemStates(const AIndex: Integer): TCWSFMXListItemStates;
begin
  Result := [];
  if not (AbsoluteEnabled and IsItemEnabled(AIndex)) then
    Include(Result, lisDisabled)
  else
  begin
    if AIndex = FHoverIndex then
      Include(Result, lisHover);
    if (AIndex = FPressedIndex) and (FPressedElement < 0) and (FHoverIndex = AIndex) then
      Include(Result, lisPressed);
  end;
  if GetSelected(AIndex) then
    Include(Result, lisSelected);
  if IsFocused and FFocusVisual and (AIndex = FCurrentIndex) then
    Include(Result, lisFocused);
end;

function TCWSFMXListView.ItemFill(const AIndex: Integer; const AStates: TCWSFMXListItemStates): TAlphaColor;
var
  Pal: TCWSFMXPalette;
  Custom: Boolean;
begin
  Pal := Palette;
  Custom := TAlphaColorRec(FHoverColor).A > 0;
  { ListViewItemBackground*: transparent at rest, SubtleFillSecondary hovered
    or selected, SubtleFillTertiary pressed or hovered while selected, and
    SubtleFillSecondary again when a selected item is pressed. }
  if lisDisabled in AStates then
  begin
    if lisSelected in AStates then
      Result := Pal.SubtleFillSecondary
    else
      Result := TAlphaColors.Null;
  end
  else if lisPressed in AStates then
  begin
    if Custom then
      Result := PressedFromHover(FHoverColor)
    else if lisSelected in AStates then
      Result := Pal.SubtleFillSecondary
    else
      Result := Pal.SubtleFillTertiary;
  end
  else if lisHover in AStates then
  begin
    if Custom then
      Result := FHoverColor
    else if lisSelected in AStates then
      Result := Pal.SubtleFillTertiary
    else
      Result := Pal.SubtleFillSecondary;
  end
  else if lisSelected in AStates then
    Result := Pal.SubtleFillSecondary
  else
    Result := TAlphaColors.Null;
end;

procedure TCWSFMXListView.DrawBoxPixels(const ACanvas: TCanvas; const AOrigin: TPointF; const AFill, ARing: TAlphaColor;
  const AOpacity: Single);
var
  Key: UInt64;
  Pic: TBitmap;
begin
  CheckCaches;
  Key := (UInt64(AFill) shl 32) or ARing;
  if FBoxCache.TryGetValue(Key, Pic) then
  begin
    ACanvas.DrawBitmap(Pic, TRectF.Create(0, 0, Pic.Width, Pic.Height),
      TRectF.Create(AOrigin.X, AOrigin.Y, AOrigin.X + Pic.Width, AOrigin.Y + Pic.Height), AOpacity, True);
    Exit;
  end;
  // First use of these colors: DrawPixelRoundRect fills the picture and draws it.
  Pic := nil;
  if TAlphaColorRec(ARing).A > 0 then
    DrawPixelRoundRect(ACanvas, Pic, AOrigin, WinUIListCheckBoxSize, WinUIListCheckBoxSize, AFill, ARing,
      ListCheckBoxCornerOuter, ListCheckBoxCornerInner, AOpacity)
  else
    DrawPixelRoundRect(ACanvas, Pic, AOrigin, WinUIListCheckBoxSize, WinUIListCheckBoxSize, AFill, ARing,
      ListCheckBoxCornerOuter, ListCheckBoxCornerOuter, AOpacity);
  if Pic <> nil then
    FBoxCache.Add(Key, Pic);
end;

procedure TCWSFMXListView.PaintCheckBox(const ACanvas: TCanvas; const ABox: TRectF; const AChecked: Boolean;
  const AStates: TCWSFMXListItemStates; const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  Fill, Ring, Check: TAlphaColor;
  I: Integer;
  Path: TPathData;
  Pixels: Boolean;
begin
  Pal := Palette;
  // 100 % on whole pixels: the measured corners and check mark of Gallery.
  Pixels := IsPixelAligned(ACanvas, TSizeF.Create(2, 2)) and SameValue(Frac(ABox.Left), 0) and
    SameValue(Frac(ABox.Top), 0);
  if AChecked then
  begin
    // ListViewItemCheckBoxSelected*: the accent, no separate edge.
    if lisDisabled in AStates then
      Fill := Pal.AccentFillDisabled
    else if lisPressed in AStates then
      Fill := Pal.AccentFillTertiary
    else if lisHover in AStates then
      Fill := Pal.AccentFillSecondary
    else
      Fill := Pal.AccentFillDefault;
    if Pixels then
      DrawBoxPixels(ACanvas, ABox.TopLeft, Fill, TAlphaColors.Null, AOpacity)
    else
      FillRoundRect(ACanvas, ABox, WinUIListCheckBoxRadius, Fill, AOpacity);
    if lisDisabled in AStates then
      Check := Pal.TextOnAccentFillDisabled
    else if lisPressed in AStates then
      Check := Pal.TextOnAccentFillSecondary
    else
      Check := Pal.TextOnAccentFillPrimary;
    if Pixels then
    begin
      // The measured pixels of the check mark (see CheckPixels).
      ACanvas.Fill.Kind := TBrushKind.Solid;
      for I := Low(CheckPixels) to High(CheckPixels) - 1 do
      begin
        ACanvas.Fill.Color := Check;
        ACanvas.FillRect(TRectF.Create(ABox.Left + CheckPixels[I].X, ABox.Top + CheckPixels[I].Y,
          ABox.Left + CheckPixels[I].X + 1, ABox.Top + CheckPixels[I].Y + 1), 0, 0, [],
          AOpacity * CheckPixels[I].C);
      end;
    end
    else
    begin
      Path := TPathData.Create;
      try
        Path.MoveTo(TPointF.Create(ABox.Left + 4.5, ABox.Top + 10.5));
        Path.LineTo(TPointF.Create(ABox.Left + 7.75, ABox.Top + 13.75));
        Path.LineTo(TPointF.Create(ABox.Left + 15.5, ABox.Top + 6.5));
        ACanvas.Stroke.Kind := TBrushKind.Solid;
        ACanvas.Stroke.Color := Check;
        ACanvas.Stroke.Thickness := 1;
        ACanvas.Stroke.Cap := TStrokeCap.Flat;
        ACanvas.Stroke.Join := TStrokeJoin.Miter;
        ACanvas.DrawPath(Path, AOpacity);
      finally
        Path.Free;
      end;
    end;
  end
  else
  begin
    // ListViewItemCheckBox*: ControlAltFillSecondary inside a 1 px edge.
    if lisDisabled in AStates then
      Ring := Pal.ControlStrongStrokeDisabled
    else
      Ring := Pal.ControlStrongStrokeDefault;
    Fill := Pal.ControlAltFillSecondary;
    if Pixels then
      DrawBoxPixels(ACanvas, ABox.TopLeft, Fill, Ring, AOpacity)
    else
      DrawRoundRectBorder(ACanvas, ABox, TCWSFMXCornerRadii.Uniform(WinUIListCheckBoxRadius),
        TRectF.Create(1, 1, 1, 1), Fill, Ring, AOpacity);
  end;
end;

function TCWSFMXListView.ElementColor(const AElement: TCWSFMXListElement;
  const AOverride: TAlphaColor): TAlphaColor;
begin
  if TAlphaColorRec(AOverride).A > 0 then
    Result := AOverride
  else
    Result := ForegroundColor(Palette, AElement.Foreground);
end;

procedure TCWSFMXListView.DrawElementText(const ACanvas: TCanvas; const ARect: TRectF;
  const AElement: TCWSFMXListElement; const AText: string; const AColor: TAlphaColor;
  const AOpacity: Single; const AAlign: TTextAlign);
var
  Size: Single;
  Weight: TFontWeight;
  Top, Left, W, H: Single;
  Caps: TCapitals;
begin
  if (AText = '') or (ARect.Width <= 0) or (ARect.Height <= 0) or (TAlphaColorRec(AColor).A = 0) then
    Exit;
  EnsureTextLayout(ACanvas);
  WinUITextBlockStyleFont(AElement.TextStyle, Size, Weight);
  FLayout.BeginUpdate;
  try
    FLayout.Font.Family := WinUIFontFamilyForSize(Size);
    FLayout.Font.Size := Size;
    FLayout.Font.StyleExt := TFontStyleExt.Create(Weight, TFontSlant.Regular, TFontStretch.Regular, []);
    FLayout.WordWrap := AElement.WordWrap;
    case AElement.Trimming of
      ttNone: FLayout.Trimming := TTextTrimming.None;
      ttWordEllipsis: FLayout.Trimming := TTextTrimming.Word;
    else
      FLayout.Trimming := TTextTrimming.Character;
    end;
    if AElement.WordWrap then
      FLayout.HorizontalAlign := AAlign
    else
      FLayout.HorizontalAlign := TTextAlign.Leading;
    FLayout.VerticalAlign := TTextAlign.Leading;
    FLayout.Text := AText;
    FLayout.Color := AColor;
    FLayout.Opacity := AOpacity;
    FLayout.MaxSize := TPointF.Create(ARect.Width, IfThen(AElement.WordWrap, ARect.Height, 10000));
    FLayout.TopLeft := ARect.TopLeft;
  finally
    FLayout.EndUpdate;
  end;
  { Whole-pixel origin: FMX draws the same glyphs as WinUI only when the
    layout starts on a pixel, so the text is aligned by hand. }
  H := FLayout.TextHeight;
  case AElement.VertAlign of
    TTextAlign.Center:
      begin
        Top := ARect.Top + Round((ARect.Height - H) / 2);
        { One line: the capitals and digits are centered, not the line, which
          has more room above them than below. The baseline goes on a device
          pixel, where the text renderer puts it anyway. Text with line breaks
          or a taller fallback font keeps its line centered. }
        Caps := Capitals(ACanvas, AElement.TextStyle);
        if not AElement.WordWrap and (Caps.Line > 0) and SameValue(H, Caps.Line, 0.01) then
          Top := SnapToPixelY(ACanvas, ARect.Top + (ARect.Height + Caps.Baseline - Caps.Top) / 2) -
            Caps.Baseline;
      end;
    TTextAlign.Trailing: Top := ARect.Top + Round(ARect.Height - H);
  else
    Top := ARect.Top;
  end;
  Left := ARect.Left;
  if not AElement.WordWrap and (AAlign <> TTextAlign.Leading) then
  begin
    W := Ceil(FLayout.TextWidth);
    if W < ARect.Width then
      if AAlign = TTextAlign.Trailing then
        Left := Round(ARect.Right - W)
      else
        Left := Round(ARect.Left + (ARect.Width - W) / 2);
  end;
  FLayout.TopLeft := TPointF.Create(Left, Top);
  if not AElement.WordWrap then
  begin
    // One line: keep the height of the line, clip to the element box.
    FLayout.MaxSize := TPointF.Create(ARect.Right - Left, Max(H, 1));
  end;
  FLayout.RenderLayout(ACanvas);
end;

procedure TCWSFMXListView.DrawPicture(const ACanvas: TCanvas; const ABitmap: TBitmap; const ABox: TRectF; const ARadius: Single;
  const AEllipse: Boolean; const AOpacity: Single);
var
  Scale: Single;
  Dst: TRectF;
  Path: TPathData;
begin
  if (ABitmap = nil) or ABitmap.IsEmpty or ABox.IsEmpty then
    Exit;
  if AEllipse or (ARadius > 0) then
  begin
    // The picture fills the shape (UniformToFill), clipped to its corners.
    Path := TPathData.Create;
    try
      if AEllipse then
        Path.AddEllipse(ABox)
      else
        AddRoundRect(Path, ABox, TCWSFMXCornerRadii.Uniform(ARadius));
      ACanvas.Fill.Kind := TBrushKind.Bitmap;
      ACanvas.Fill.Bitmap.Bitmap := ABitmap;
      ACanvas.Fill.Bitmap.WrapMode := TWrapMode.TileStretch;
      ACanvas.FillPath(Path, AOpacity);
      ACanvas.Fill.Kind := TBrushKind.Solid;
    finally
      Path.Free;
    end;
    Exit;
  end;
  // The whole picture in the box, aspect ratio kept, on whole pixels.
  Scale := Min(ABox.Width / ABitmap.Width, ABox.Height / ABitmap.Height);
  Dst := TRectF.Create(0, 0, ABitmap.Width * Scale, ABitmap.Height * Scale);
  Dst.Offset(ABox.Left + Round((ABox.Width - Dst.Width) / 2), ABox.Top + Round((ABox.Height - Dst.Height) / 2));
  ACanvas.DrawBitmap(ABitmap, TRectF.Create(0, 0, ABitmap.Width, ABitmap.Height), Dst, AOpacity, False);
end;

procedure TCWSFMXListView.PaintElements(const ACanvas: TCanvas; const AIndex: Integer;
  const AItem: TCWSFMXListItem; const AContent: TRectF; const AStates: TCWSFMXListItemStates;
  const AOpacity: Single);
var
  Elements: TCWSFMXListElements;
  Pal: TCWSFMXPalette;
  I, Index: Integer;
  E: TCWSFMXListElement;
  R, Circle: TRectF;
  Text, Initials: string;
  Color, Fill, Ink: TAlphaColor;
  Show: Boolean;
  D, FontSize: Single;
  Pic: TBitmap;
  Glyph: TCWSFMXIcon;
  Rec: TAlphaColorRec;

  function BoundText: string;
  begin
    case E.Binding of
      lbText: Result := AItem.Text;
      lbDetail: Result := AItem.Detail;
      lbValue: Result := AItem.Values.Values[E.ValueName];
      lbIcon: Result := AItem.Icon.Glyph;
      lbImage: if AItem.ImageIndex >= 0 then Result := IntToStr(AItem.ImageIndex) else Result := '';
    else
      Result := E.Text;
    end;
  end;

  function BoundImage: Integer;
  begin
    case E.Binding of
      lbNone: Result := E.ImageIndex;
      lbValue: Result := StrToIntDef(Text, -1);
    else
      Result := AItem.ImageIndex;
    end;
  end;

  function IconAccent(const AInk: TAlphaColor): TAlphaColor;
  begin
    // The accent layer of a two-tone icon: one color for a disabled item and
    // for an element with a color of its own.
    Result := IconAccentColor(Pal, AInk, (lisDisabled in AStates) or (TAlphaColorRec(Color).A > 0));
  end;

begin
  if AItem = nil then
    Exit;
  Pal := Palette;
  Elements := FTemplate.EffectiveElements;
  for I := 0 to Elements.Count - 1 do
  begin
    E := Elements[I];
    if not E.Visible then
      Continue;
    Text := BoundText;
    Color := E.Color;
    Show := True;
    if Assigned(FOnGetElement) then
      FOnGetElement(Self, AIndex, AItem, E, Text, Color, Show);
    if not Show then
      Continue;
    R := E.LayoutRect(AContent, FTemplate.DesignContentWidth);
    if (R.Width <= 0) or (R.Height <= 0) then
      Continue;
    case E.Kind of
      lekText:
        { A text element shows what it has: the bound text, else its own
          Text, else its own Icon. Bound to Icon it wants an icon: the icon
          of the item, else its own Icon, else its own Text. }
        if (E.Binding = lbIcon) and not AItem.Icon.IsEmpty then
          AItem.Icon.PaintTwoTone(ACanvas, E.Icon.OffsetRect(R), ElementColor(E, Color), IconAccent(ElementColor(E, Color)), AOpacity,
            E.IconSize)
        else if (E.Binding = lbIcon) and not E.Icon.IsEmpty then
          E.Icon.PaintTwoTone(ACanvas, R, ElementColor(E, Color), IconAccent(ElementColor(E, Color)), AOpacity,
            E.IconSize)
        else
        begin
          if (Text = '') or (E.Binding in [lbIcon, lbImage]) then
            Text := E.Text;
          if Text <> '' then
            DrawElementText(ACanvas, R, E, Text, ElementColor(E, Color), AOpacity, E.TextAlign)
          else if not E.Icon.IsEmpty then
            E.Icon.PaintTwoTone(ACanvas, R, ElementColor(E, Color), IconAccent(ElementColor(E, Color)), AOpacity,
              E.IconSize);
        end;
      lekIcon:
        begin
          { The icon of the item when bound to it, otherwise the own Icon of
            the element; a glyph from text only when the element has none.
            The offset of the element moves every icon of the column, the
            offset of an item its own icon on top of that. }
          if (E.Binding = lbIcon) and not AItem.Icon.IsEmpty then
            AItem.Icon.PaintTwoTone(ACanvas, E.Icon.OffsetRect(R), ElementColor(E, Color), IconAccent(ElementColor(E, Color)), AOpacity,
              E.IconSize)
          else if (E.Binding in [lbIcon, lbImage]) and (AItem.ImageIndex >= 0) then
            DrawPicture(ACanvas, CachedImage(AItem.ImageIndex, R.Size),
              AItem.Icon.OffsetRect(E.Icon.OffsetRect(R)), 0, False, AOpacity)
          else if (E.Binding in [lbText, lbDetail, lbValue]) and (Text <> '') then
            // A glyph per item from a text or Values (font: the Icon FontFamily).
            DrawIconGlyph(ACanvas, E.Icon.OffsetRect(R), FirstCodePoint(Text), E.Icon.FontFamily, E.IconSize,
              ElementColor(E, Color), AOpacity)
          else if not E.Icon.IsEmpty then
            E.Icon.PaintTwoTone(ACanvas, R, ElementColor(E, Color), IconAccent(ElementColor(E, Color)), AOpacity,
              E.IconSize);
        end;
      lekImage:
        begin
          Index := BoundImage;
          if Index >= 0 then
            DrawPicture(ACanvas, CachedImage(Index, R.Size), R, E.CornerRadius, E.Shape = lshEllipse, AOpacity);
        end;
      lekAvatar:
        begin
          // PersonPicture: a circle with the picture, the initials or the person glyph.
          D := Min(R.Width, R.Height);
          Circle := TRectF.Create(0, 0, D, D);
          Circle.Offset(R.Left + Round((R.Width - D) / 2), R.Top + Round((R.Height - D) / 2));
          Pic := nil;
          if AItem.ImageIndex >= 0 then
            Pic := CachedImage(AItem.ImageIndex, Circle.Size);
          if Pic <> nil then
            DrawPicture(ACanvas, Pic, Circle, 0, True, AOpacity)
          else
          begin
            if TAlphaColorRec(Color).A > 0 then
              Fill := Color
            else
              Fill := Pal.ControlAltFillQuarternary;
            ACanvas.Fill.Kind := TBrushKind.Solid;
            ACanvas.Fill.Color := Fill;
            ACanvas.FillEllipse(Circle, AOpacity);
            Circle.Inflate(-0.5, -0.5);
            ACanvas.Stroke.Kind := TBrushKind.Solid;
            ACanvas.Stroke.Color := Pal.CardStrokeDefault;
            ACanvas.Stroke.Thickness := 1;
            ACanvas.DrawEllipse(Circle, AOpacity);
            Circle.Inflate(0.5, 0.5);
            if TAlphaColorRec(Color).A >= 128 then
            begin
              Rec := TAlphaColorRec(Color);
              if 0.2126 * Rec.R + 0.7152 * Rec.G + 0.0722 * Rec.B >= 140 then
                Ink := $E4000000
              else
                Ink := TAlphaColors.White;
            end
            else
              Ink := Pal.TextFillPrimary;
            FontSize := Max(1, D * WinUIListAvatarInitialsScale);
            Initials := WinUIInitials(Text);
            if Initials <> '' then
              DrawWinUIText(ACanvas, Circle, Initials, WinUIFontFamilyForSize(FontSize), FontSize,
                TFontWeight.Semibold, Ink, AOpacity, TTextAlign.Center, TTextAlign.Center)
            else
              DrawIconGlyph(ACanvas, Circle, WinUIListAvatarGlyph, '', FontSize, Ink, AOpacity);
          end;
        end;
      lekShape:
        begin
          // A shape bound to a value shows only when the value is set; a
          // value that is a color ("#FF0078D4", "Red") paints it.
          if (E.Binding <> lbNone) and (Text = '') then
            Continue;
          Fill := Color;
          if (TAlphaColorRec(Fill).A = 0) and (E.Binding <> lbNone) then
            try
              Fill := StringToAlphaColor(Text);
            except
              Fill := TAlphaColors.Null;
            end;
          if TAlphaColorRec(Fill).A = 0 then
            Fill := Pal.ControlStrongFillDefault;
          ACanvas.Fill.Kind := TBrushKind.Solid;
          ACanvas.Fill.Color := Fill;
          if E.Shape = lshEllipse then
            ACanvas.FillEllipse(R, AOpacity)
          else
            FillRoundRect(ACanvas, R, E.CornerRadius, Fill, AOpacity);
        end;
      lekButton:
        begin
          // A subtle button: SubtleFillSecondary hovered, Tertiary pressed.
          if not (lisDisabled in AStates) and (AIndex >= 0) and (AIndex = FHoverIndex) and
            (FHoverElement = I) then
          begin
            if (FPressedIndex = AIndex) and (FPressedElement = I) then
              Fill := Pal.SubtleFillTertiary
            else
              Fill := Pal.SubtleFillSecondary;
            FillRoundRect(ACanvas, R, IfThen(E.CornerRadius > 0, E.CornerRadius, WinUIListButtonRadius),
              Fill, AOpacity);
          end;
          Glyph := nil;
          if (E.Binding = lbIcon) and not AItem.Icon.IsEmpty then
            Glyph := AItem.Icon
          else if not E.Icon.IsEmpty then
            Glyph := E.Icon;
          // ButtonForegroundPressed of the subtle style: TextFillSecondary.
          if (FPressedIndex = AIndex) and (FPressedElement = I) and (TAlphaColorRec(Color).A = 0) then
            Ink := Pal.TextFillSecondary
          else
            Ink := ElementColor(E, Color);
          if Glyph = AItem.Icon then
            R := E.Icon.OffsetRect(R);
          if Glyph <> nil then
            Glyph.PaintTwoTone(ACanvas, R, Ink, IconAccent(Ink), AOpacity, E.IconSize)
          else if Text <> '' then
            DrawElementText(ACanvas, R, E, Text, Ink, AOpacity, TTextAlign.Center);
        end;
    end;
  end;
end;

procedure TCWSFMXListView.PaintPlaceholders(const ACanvas: TCanvas; const AIndex: Integer;
  const AContent: TRectF; const AOpacity: Single);
var
  Elements: TCWSFMXListElements;
  E: TCWSFMXListElement;
  I: Integer;
  R: TRectF;
  W, Line, Radius, FontSize: Single;
  Weight: TFontWeight;
  Color: TAlphaColor;
  Ellipse: Boolean;

  function Centered(const AWidth, AHeight: Single): TRectF;
  begin
    Result := TRectF.Create(TPointF.Create(R.Left + Round((R.Width - AWidth) / 2),
      R.Top + Round((R.Height - AHeight) / 2)), AWidth, AHeight);
  end;

begin
  { The bars of TCWSFMXTableView for the texts, 40 .. 80 % of the element, so
    that a page of them reads as text and not as a block; the other elements
    as the form they will have. A button appears when it can be clicked. }
  Color := Palette.ControlAltFillQuarternary;
  Elements := FTemplate.EffectiveElements;
  for I := 0 to Elements.Count - 1 do
  begin
    E := Elements[I];
    if not E.Visible or (E.Kind = lekButton) then
      Continue;
    R := E.LayoutRect(AContent, FTemplate.DesignContentWidth);
    Radius := E.CornerRadius;
    Ellipse := E.Kind = lekAvatar;
    case E.Kind of
      lekText:
        begin
          // Where the first line of the text will be (about 4/3 of the font size).
          WinUITextBlockStyleFont(E.TextStyle, FontSize, Weight);
          Line := Min(R.Height, Round(FontSize * 4 / 3));
          case E.VertAlign of
            TTextAlign.Center: R.Top := R.Top + Round((R.Height - Line) / 2);
            TTextAlign.Trailing: R.Top := R.Bottom - Line;
          end;
          R.Bottom := R.Top + Line;
          W := Round(R.Width * (40 + 10 * ((Int64(AIndex) * 3 + I * 7) mod 5)) / 100);
          case E.TextAlign of
            TTextAlign.Center: R.Left := R.Left + Round((R.Width - W) / 2);
            TTextAlign.Trailing: R.Left := R.Right - W;
          end;
          R.Right := R.Left + W;
          R := Centered(W, Min(Line, WinUITablePlaceholderHeight));
          Radius := WinUITablePlaceholderRadius;
        end;
      lekIcon:
        begin
          W := Min(E.IconSize, Min(R.Width, R.Height));
          R := Centered(W, W);
          Radius := WinUITablePlaceholderRadius;
        end;
      lekAvatar:
        begin
          W := Min(R.Width, R.Height);
          R := Centered(W, W);
        end;
      lekImage, lekShape:
        Ellipse := E.Shape = lshEllipse;
    end;
    if (R.Width < 1) or (R.Height < 1) then
      Continue;
    if Ellipse then
    begin
      ACanvas.Fill.Kind := TBrushKind.Solid;
      ACanvas.Fill.Color := Color;
      ACanvas.FillEllipse(R, AOpacity);
    end
    else
      FillRoundRect(ACanvas, R, Min(Radius, Min(R.Width, R.Height) / 2), Color, AOpacity);
  end;
end;

procedure TCWSFMXListView.PaintItem(const AIndex: Integer; const ARect: TRectF; const AOpacity: Single);
begin
  PaintItemOn(Canvas, AIndex, GetItemData(AIndex), ARect, ItemStates(AIndex), AOpacity);
end;

procedure TCWSFMXListView.PaintItemOn(const ACanvas: TCanvas; const AIndex: Integer;
  const AItem: TCWSFMXListItem; const ARect: TRectF; const AStates: TCWSFMXListItemStates;
  const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  States: TCWSFMXListItemStates;
  Back: TRectF;
  Fill: TAlphaColor;
  Pill, Box, Content: TRectF;
  Item: TCWSFMXListItem;
  Op: Single;
  Default: Boolean;
  SaveState: TCanvasSaveState;
begin
  Pal := Palette;
  Item := AItem;
  States := AStates;
  Back := ARect;
  Back.Inflate(-WinUIListBackplateInsetX, -WinUIListBackplateInsetY);
  Fill := ItemFill(AIndex, States);
  if TAlphaColorRec(Fill).A > 0 then
    FillRoundRect(ACanvas, Back, WinUIListItemCornerRadius, Fill, AOpacity);
  // The pill marks the selection in Single and Extended mode.
  if (lisSelected in States) and (FSelectionMode in [lsmSingle, lsmExtended]) then
  begin
    Pill := TRectF.Create(Back.Left, Back.Top + Round((Back.Height - WinUIListPillHeight) / 2),
      Back.Left + WinUIListPillWidth, 0);
    Pill.Bottom := Pill.Top + WinUIListPillHeight;
    if lisDisabled in States then
      FillRoundRect(ACanvas, Pill, WinUIListPillRadius, Pal.AccentFillDisabled, AOpacity)
    else
      FillRoundRect(ACanvas, Pill, WinUIListPillRadius, Pal.AccentFillDefault, AOpacity);
  end;
  if FSelectionMode = lsmMultiple then
  begin
    Box := TRectF.Create(ARect.Left + WinUIListCheckBoxLeft,
      ARect.Top + Round((ARect.Height - WinUIListCheckBoxSize) / 2), 0, 0);
    Box.Width := WinUIListCheckBoxSize;
    Box.Height := WinUIListCheckBoxSize;
    PaintCheckBox(ACanvas, Box, lisSelected in States, States, AOpacity);
  end;
  // The content of a disabled item: ListViewItemDisabledThemeOpacity.
  Op := AOpacity;
  if lisDisabled in States then
    Op := Op * WinUIListDisabledOpacity;
  Content := ContentRectAt(ARect);
  SaveState := ACanvas.SaveState;
  try
    ACanvas.IntersectClipRect(TRectF.Create(ARect.Left, ARect.Top, ARect.Right, ARect.Bottom));
    Default := (Item = nil) or Item.Loaded;
    if not Default then
      PaintPlaceholders(ACanvas, AIndex, Content, Op)
    else if Assigned(FOnDrawItem) and (AIndex >= 0) then
      FOnDrawItem(Self, ACanvas, AIndex, Item, Content, States, Default);
    if Default then
      PaintElements(ACanvas, AIndex, Item, Content, States, Op);
  finally
    ACanvas.RestoreState(SaveState);
  end;
end;

function TCWSFMXListView.ElementRectAt(const AElement: TCWSFMXListElement; const ARect: TRectF): TRectF;
begin
  Result := AElement.LayoutRect(ContentRectAt(ARect), FTemplate.DesignContentWidth);
end;

function TCWSFMXListView.PreviewBackground: TAlphaColor;
begin
  Result := Palette.SolidBackgroundFillBase;
end;

procedure TCWSFMXListView.PaintPreviewItem(const ACanvas: TCanvas; const ARect: TRectF;
  const AItem: TCWSFMXListItem; const AStates: TCWSFMXListItemStates);
var
  Samples: TCWSFMXListItems;
  Sample: TCWSFMXListItem;
  E: TCWSFMXListElement;
  I: Integer;
begin
  if AItem <> nil then
  begin
    PaintItemOn(ACanvas, -1, AItem, ARect, AStates, 1);
    Exit;
  end;
  // No items yet: every bound element shows its own name.
  Samples := TCWSFMXListItems.Create(nil, TCWSFMXListItem);
  try
    Sample := Samples.Add;
    Sample.Text := 'Text';
    Sample.Detail := 'Detail';
    for I := 0 to FTemplate.Elements.Count - 1 do
    begin
      E := FTemplate.Elements[I];
      case E.Binding of
        lbText: if E.Name <> '' then Sample.Text := E.Name;
        lbDetail: if E.Name <> '' then Sample.Detail := E.Name;
        lbValue: if E.ValueName <> '' then Sample.Values.Values[E.ValueName] := E.ValueName;
      end;
    end;
    PaintItemOn(ACanvas, -1, Sample, ARect, AStates, 1);
  finally
    Samples.Free;
  end;
end;

procedure TCWSFMXListView.PaintFocus(const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  R, Thick: TRectF;
  OnItem: Boolean;
begin
  if not (IsFocused and FFocusVisual) then
    Exit;
  Pal := Palette;
  OnItem := (FCurrentIndex >= 0) and (FCurrentIndex < GetItemCount);
  if OnItem then
  begin
    // Around the backplate (not measured on Gallery).
    R := BackplateRect(FCurrentIndex);
    R.Inflate(WinUIFocusStrokeOuterThickness - 1, WinUIFocusStrokeOuterThickness - 1);
  end
  else
    R := LocalRect;
  Thick := TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
    WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness);
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIListItemCornerRadius + 1), Thick,
    TAlphaColors.Null, Pal.FocusStrokeOuter, AOpacity);
  R.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
  Thick := TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
    WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness);
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIListItemCornerRadius - 1), Thick,
    TAlphaColors.Null, Pal.FocusStrokeInner, AOpacity);
end;

procedure TCWSFMXListView.PaintEmpty(const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  Color: TAlphaColor;
begin
  if (GetItemCount > 0) or (FEmptyText = '') then
    Exit;
  Pal := Palette;
  if AbsoluteEnabled then
    Color := Pal.TextFillSecondary
  else
    Color := Pal.TextFillDisabled;
  DrawWinUIText(Canvas, TRectF.Create(0, 0, Width, Height), FEmptyText,
    WinUIFontFamilyForSize(WinUIControlFontSize), WinUIControlFontSize, TFontWeight.Regular, Color,
    AOpacity, TTextAlign.Center, TTextAlign.Center);
end;

procedure TCWSFMXListView.Paint;
var
  Op: Single;
  First, Last, I: Integer;
  SaveState: TCanvasSaveState;
begin
  inherited;
  Op := AbsoluteOpacity;
  FScratchIndex := -1;
  if GetItemCount > 0 then
  begin
    SaveState := Canvas.SaveState;
    try
      Canvas.IntersectClipRect(LocalRect);
      First := Max(0, Trunc(FScrollY / ItemHeight));
      Last := Min(Int64(GetItemCount) - 1, Trunc((FScrollY + Height) / ItemHeight));
      for I := First to Last do
        PaintItem(I, ItemRect(I), Op);
    finally
      Canvas.RestoreState(SaveState);
    end;
  end;
  PaintEmpty(Op);
  PaintFocus(Op);
  if (csDesigning in ComponentState) and (GetItemCount = 0) and (FEmptyText = '') then
  begin
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := Palette.ControlStrokeDefault;
    Canvas.Stroke.Dash := TStrokeDash.Dash;
    Canvas.Stroke.Thickness := 1;
    Canvas.DrawRect(TRectF.Create(0.5, 0.5, Width - 0.5, Height - 0.5), 0, 0, AllCorners, Op);
    Canvas.Stroke.Dash := TStrokeDash.Solid;
    DrawWinUIText(Canvas, LocalRect, 'Add items in the Items property', WinUIFontFamilyForSize(WinUIControlFontSize),
      WinUIControlFontSize, TFontWeight.Regular, Palette.TextFillSecondary, Op, TTextAlign.Center, TTextAlign.Center);
  end;
end;

{ Scrolling }

procedure TCWSFMXListView.GetScrollInfo(const AVertical: Boolean; out APosition, ARange, AViewport,
  AExtent: Single);
var
  Pos, Range, Viewport, Extent: Double;
begin
  if AVertical then
  begin
    GetScrollMetrics(Pos, Range, Viewport, Extent);
    APosition := Pos;
    ARange := Range;
    AViewport := Viewport;
    AExtent := Extent;
  end
  else
  begin
    APosition := 0;
    ARange := 0;
    AViewport := Width;
    AExtent := Width;
  end;
end;

procedure TCWSFMXListView.GetScrollMetrics(out APosition, ARange, AViewport, AExtent: Double);
begin
  AViewport := Height;
  AExtent := Int64(GetItemCount) * ItemHeight;
  APosition := FScrollY;
  ARange := Max(0, AExtent - AViewport);
end;

procedure TCWSFMXListView.SetScrollPosition(const AVertical: Boolean; const APosition: Single);
var
  Pos, Range, Viewport, Extent: Double;
begin
  if not AVertical then
    Exit;
  FWheelActive := False;
  GetScrollMetrics(Pos, Range, Viewport, Extent);
  // The caller (the scroll bar) had the values of GetScrollInfo.
  MoveTo(WinUIExactScrollPosition(APosition, Pos, Range));
end;

procedure TCWSFMXListView.MoveTo(const APosition: Double);
var
  Pos, Range, Viewport, Extent, V: Double;
begin
  GetScrollMetrics(Pos, Range, Viewport, Extent);
  V := EnsureRange(APosition, 0, Range);
  if SameValue(V, FScrollY) then
    Exit;
  FScrollY := V;
  UpdateHover;
  ShowIndicators;
  Repaint;
  FVBar.Repaint;
  QueueRange;
end;

procedure TCWSFMXListView.StopWheel;
begin
  FWheelActive := False;
end;

function TCWSFMXListView.GetIndicatorOpacity: Single;
begin
  Result := FIndicator;
end;

function TCWSFMXListView.GetScrollBarsEnabled: Boolean;
begin
  Result := AbsoluteEnabled;
end;

function TCWSFMXListView.PointerIn(const AArea: TRectF): Boolean;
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

procedure TCWSFMXListView.ShowIndicators;
begin
  if (csDesigning in ComponentState) or not FVBar.Visible then
    Exit;
  if FIndicator < 1 then
  begin
    FIndicator := 1;
    FVBar.Repaint;
  end;
  UpdateTimer;
end;

procedure TCWSFMXListView.LayoutBars;
var
  Pos, Range, Viewport, Extent: Double;
  NeedV: Boolean;
  Now_: Double;
  Inset: Single;
begin
  if FLayingOut or (FVBar = nil) then
    Exit;
  FLayingOut := True;
  try
    GetScrollMetrics(Pos, Range, Viewport, Extent);
    NeedV := not (csDesigning in ComponentState) and (Range > 0.5);
    { The grace of TCWSFMXScrollBox: a bar no longer needed stays a moment. }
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
    Inset := WinUIScrollBarMargin;
    FVBar.Visible := NeedV;
    if NeedV then
      FVBar.BoundsRect := TRectF.Create(Width - Inset - WinUIScrollBarSize, Inset, Width - Inset,
        Max(Inset, Height - Inset));
    FVBar.BringToFront;
    if not NeedV then
    begin
      if not PointerIn(LocalRect) then
      begin
        FIndicator := 0;
        FVBar.ResetExpanded;
      end;
    end
    else
      FIndicator := 1;
  finally
    FLayingOut := False;
  end;
end;

procedure TCWSFMXListView.MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
var
  Pos, Range, Viewport, Extent, Step, Base: Double;
begin
  inherited;
  if Handled or (WheelDelta = 0) then
    Exit;
  GetScrollMetrics(Pos, Range, Viewport, Extent);
  if Range <= 0 then
    Exit;
  // ScrollContentPresenter: min(viewport, delta * max(48, 15 % of viewport) / 120).
  Step := Min(Floor(Viewport), Round(Abs(WheelDelta) * Max(48, Round(Viewport * 0.15)) / 120));
  if WheelDelta > 0 then
    Step := -Step;
  if FSmoothScrolling then
  begin
    if FWheelActive then
      Base := FWheelTarget
    else
      Base := Pos;
    FWheelFrom := Pos;
    FWheelTarget := EnsureRange(Base + Step, 0, Range);
    FWheelStart := NowMs;
    FWheelActive := True;
    UpdateTimer;
  end
  else
  begin
    FWheelActive := False;
    MoveTo(Pos + Step);
  end;
  ShowIndicators;
  Handled := True;
end;

procedure TCWSFMXListView.UpdateTimer;
begin
  if FTimer = nil then
    Exit;
  SetAnimating(FWheelActive or (FVBar.PressedPart <> sbpNone));
end;

procedure TCWSFMXListView.SetAnimating(const AOn: Boolean);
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

procedure TCWSFMXListView.AnimTick(const AFrameMs: Double);
begin
  TimerTick(nil);
end;

procedure TCWSFMXListView.TimerTick(Sender: TObject);
var
  Time: Double;
  Elapsed: Single;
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
  if PointerIn(LocalRect) or FVBar.PointerOver then
    ShowIndicators
  else
  begin
    // The pointer left while the bar had it: no leave event for the list.
    FPointerKnown := False;
    if ClearHover then
      Repaint;
  end;
  if FVHideAt <> 0 then
    LayoutBars;
  if FWheelActive then
  begin
    Elapsed := Time - FWheelStart;
    MoveTo(FWheelFrom + (FWheelTarget - FWheelFrom) * EaseOutCubic(Elapsed / WheelDuration));
    if Elapsed >= WheelDuration then
      FWheelActive := False;
  end;
  if FVBar.Tick(Time) then
    SetAnimating(True)
  else
    UpdateTimer;
end;

{ Pointer }

function TCWSFMXListView.ClearHover: Boolean;
begin
  Result := (FHoverIndex >= 0) or (FHoverElement >= 0);
  FHoverIndex := -1;
  FHoverElement := -1;
end;

function TCWSFMXListView.UpdateHover: Boolean;
var
  Index, Element: Integer;
begin
  Index := -1;
  Element := -1;
  if FPointerKnown and AbsoluteEnabled and not FVBar.PointerOver then
  begin
    Index := ItemAt(FPointer.X, FPointer.Y);
    if (Index >= 0) and not IsItemEnabled(Index) then
      Index := -1;
    if Index >= 0 then
      Element := ElementAt(Index, FPointer.X, FPointer.Y);
  end;
  Result := (Index <> FHoverIndex) or (Element <> FHoverElement);
  FHoverIndex := Index;
  FHoverElement := Element;
end;

procedure TCWSFMXListView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FPointerFocus := True;
  FFocusVisual := False;
  if Button = TMouseButton.mbLeft then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  { AutoCapture takes the pointer for every button, and FMX sends no release
    for a right click that opened the PopupMenu: the next click in the window
    would come here instead of its own control. }
  if Button <> TMouseButton.mbLeft then
    ReleaseCapture;
  if (Button <> TMouseButton.mbLeft) or not AbsoluteEnabled then
    Exit;
  FWheelActive := False;
  FPointer := TPointF.Create(X, Y);
  FPointerKnown := True;
  UpdateHover;
  FPressedIndex := ItemAt(X, Y);
  if (FPressedIndex >= 0) and not IsItemEnabled(FPressedIndex) then
    FPressedIndex := -1;
  FPressedElement := -1;
  if FPressedIndex >= 0 then
    FPressedElement := ElementAt(FPressedIndex, X, Y);
  Repaint;
end;

procedure TCWSFMXListView.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  { A press whose release the list did not see (an OnDblClick handler showed
    a modal window, another window took the release): the item is not
    pressed any more and the capture goes. The pointer leaving the window
    with the button held (FMX moves to -9999, -9999) keeps the press. }
  if FDown and not (ssLeft in Shift) and not MouseLeftButtonDown then
  begin
    FDown := False;
    FPressedIndex := -1;
    FPressedElement := -1;
    ReleaseCapture;
    Repaint;
  end;
  FPointer := TPointF.Create(X, Y);
  FPointerKnown := True;
  if UpdateHover then
    Repaint;
end;

procedure TCWSFMXListView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Index, Element: Integer;
  Elements: TCWSFMXListElements;
begin
  FDown := False;
  if (Button = TMouseButton.mbLeft) and (FPressedIndex >= 0) then
  begin
    Index := FPressedIndex;
    Element := FPressedElement;
    FPressedIndex := -1;
    FPressedElement := -1;
    if ItemAt(X, Y) = Index then
    begin
      if Element >= 0 then
      begin
        // A button of the template takes the click; the selection stays.
        if ElementAt(Index, X, Y) = Element then
        begin
          Elements := FTemplate.EffectiveElements;
          if Assigned(FOnElementClick) and (Element < Elements.Count) then
            FOnElementClick(Self, Index, Elements[Element]);
        end;
      end
      else
        ClickItem(Index, Shift);
    end;
  end;
  FPressedIndex := -1;
  FPressedElement := -1;
  Repaint;
  inherited;
end;

procedure TCWSFMXListView.DoMouseLeave;
begin
  inherited;
  FPointerKnown := False;
  if ClearHover then
    Repaint;
end;

{ Keyboard and focus }

procedure TCWSFMXListView.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Page, Current: Integer;
  Handled: Boolean;
begin
  inherited;
  if not AbsoluteEnabled or (GetItemCount = 0) then
    Exit;
  Current := FCurrentIndex;
  if Current < 0 then
    Current := Max(0, GetSelectedIndex);
  Page := Max(1, Trunc(Height / ItemHeight) - 1);
  Handled := True;
  if (KeyChar = ' ') or (Key = vkSpace) then
  begin
    // Space selects (Single, Extended) or toggles (Multiple, Ctrl+Space).
    FCurrentIndex := Current;
    if IsItemEnabled(Current) then
    begin
      BeginSelectionChange;
      try
        case FSelectionMode of
          lsmSingle:
            if (ssCtrl in Shift) and GetSelected(Current) then
              SetItemSelectedRaw(Current, False)
            else
              SelectOnly(Current);
          lsmMultiple:
            SetItemSelectedRaw(Current, not GetSelected(Current));
          lsmExtended:
            if ssCtrl in Shift then
              SetItemSelectedRaw(Current, not GetSelected(Current))
            else
              SelectOnly(Current);
        end;
        FAnchorIndex := Current;
      finally
        EndSelectionChange;
      end;
    end;
    ScrollIntoView(Current);
  end
  else
    case Key of
      vkUp: MoveCurrent(Current - 1, Shift);
      vkDown: MoveCurrent(IfThen(FCurrentIndex < 0, Current, Current + 1), Shift);
      vkPrior: MoveCurrent(Current - Page, Shift);
      vkNext: MoveCurrent(Current + Min(Page, GetItemCount - 1 - Current), Shift);
      vkHome: MoveCurrent(0, Shift);
      vkEnd: MoveCurrent(GetItemCount - 1, Shift);
      vkReturn:
        begin
          FCurrentIndex := Current;
          if IsItemEnabled(Current) and Assigned(FOnItemClick) then
            FOnItemClick(Self, Current);
        end;
      vkA:
        if (ssCtrl in Shift) and (FSelectionMode in [lsmMultiple, lsmExtended]) then
          SelectAll
        else
          Handled := False;
    else
      Handled := False;
    end;
  if Handled then
  begin
    FFocusVisual := True;
    Key := 0;
    KeyChar := #0;
    Repaint;
  end;
end;

procedure TCWSFMXListView.DoEnter;
begin
  inherited;
  // Focus gained while the pointer is down is pointer focus: no rectangle.
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  if (FCurrentIndex < 0) and (GetItemCount > 0) then
  begin
    FCurrentIndex := GetSelectedIndex;
    if FCurrentIndex < 0 then
      FCurrentIndex := TopIndex;
  end;
  Repaint;
end;

procedure TCWSFMXListView.DoExit;
begin
  inherited;
  FFocusVisual := False;
  Repaint;
end;

procedure TCWSFMXListView.DoDeactivate;
begin
  // FMX calls DoExit here and DoEnter from DoActivate: not a new focus.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXListView.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXListView.EnabledChanged;
begin
  inherited;
  ClearHover;
  Repaint;
  FVBar.Repaint;
end;

end.
