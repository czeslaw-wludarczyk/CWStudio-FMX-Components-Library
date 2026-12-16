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

unit CWSFMX.WinUI.ItemsEditor;

{ The items editor of TCWSFMXPopupMenu (flyout menu) and TCWSFMXNavigationView.

  A non-modal window of the IDE: the tree of the items on the left (with their
  glyphs, drawn in their own font), a tool bar to add items, sub items,
  separators and headers, delete, move and indent them, and on the right a
  property grid with every property and event of the selected item, edited
  by the property editors of the IDE (Glyph opens the glyph picker with the
  font list). The window follows the IDE theme.

  One window per component: opening it again brings it to the front. It
  closes itself when the component is deleted or its form is closed. The
  kinds of items come through a TItemsSource: TMenuSource (TMenuItem children
  of the menu, new items are TCWSFMXMenuItem, older TMenuItem items can be
  converted), TNavSource (the MenuItems and FooterMenuItems collections) and
  TTableSource (the Columns of a table view, the Buttons of each column as its
  sub items; the DB view adds a column per field with "Add fields"). }

interface

uses
  System.Classes, FMX.Menus, DesignIntf, CWSFMX.WinUI.NavigationView, CWSFMX.WinUI.TableView,
  CWSFMX.WinUI.SplitButton, CWSFMX.WinUI.ListView, CWSFMX.WinUI.SectionProgress;

/// <summary>Opens (or brings to the front) the items editor of a popup menu.</summary>
procedure EditPopupMenuItems(const AMenu: TPopupMenu; const ADesigner: IDesigner;
  const ASelect: TPersistent = nil);
/// <summary>Opens (or brings to the front) the items editor of a navigation view.</summary>
procedure EditNavigationViewItems(const AView: TCWSFMXNavigationView; const ADesigner: IDesigner;
  const ASelect: TPersistent = nil);
/// <summary>Opens (or brings to the front) the columns editor of a table view
/// (columns, and the buttons of each column as its sub items).</summary>
procedure EditTableViewColumns(const ATable: TCWSFMXCustomTableView; const ADesigner: IDesigner;
  const ASelect: TPersistent = nil);
/// <summary>Opens (or brings to the front) the grid items editor of a split button.</summary>
procedure EditSplitButtonGridItems(const AButton: TCWSFMXSplitButton; const ADesigner: IDesigner;
  const ASelect: TPersistent = nil);
/// <summary>Opens (or brings to the front) the sections editor of a section progress.</summary>
procedure EditProgressSections(const AProgress: TCWSFMXSectionProgress; const ADesigner: IDesigner;
  const ASelect: TPersistent = nil);
/// <summary>Opens (or brings to the front) the item template designer of a
/// list view: the elements of ItemTemplate in the tree, a preview of an item
/// where they are moved and sized with the mouse, and the property grid.</summary>
procedure EditListViewTemplate(const AView: TCWSFMXListView; const ADesigner: IDesigner;
  const ASelect: TPersistent = nil);

implementation

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Types, System.UITypes,
  System.Math, System.TypInfo, System.Generics.Collections, System.Math.Vectors, FMX.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Graphics, FMX.Platform,
  FMX.Types, CWSFMX.WinUI.PopupMenu, CWSFMX.WinUI.DesignTheme, CWSFMX.WinUI.PropertyGrid,
  CWSFMX.WinUI.GlyphPicker, CWSFMX.WinUI.DesignScrollBar, CWSFMX.WinUI.Icon,
  Data.DB, CWSFMX.WinUI.DBTableView, CWSFMX.WinUI.GridFlyout;

const
  WM_REFRESHITEMS = WM_APP + 311;
  WM_CLOSEEDITOR = WM_APP + 312;

  IconAdd = #$E710;
  IconSubItem = #$E8A4;      // List with an indented bullet: a sub item
  IconSeparator = #$E76F;    // GripperBarHorizontal
  IconHeader = #$E8D2;       // Font
  IconDelete = #$E74D;
  IconUp = #$E74A;
  IconDown = #$E74B;
  IconOutdent = #$E76B;      // ChevronLeft
  IconIndent = #$E76C;       // ChevronRight
  IconChevronRight = #$E76C;
  IconChevronDown = #$E70D;

type
  TItemKind = (ikItem, ikSeparator, ikHeader);

  { --- Sources ------------------------------------------------------------- }

  /// <summary>One kind of item the tool bar adds with its own button.</summary>
  TAddChoice = record
    Icon, Text, Hint: string;
  end;

  /// <summary>What the editor edits: the items of one component.</summary>
  TItemsSource = class
  protected
    FDesigner: IDesigner;
    FAddChoice: Integer;
  public
    constructor Create(const ADesigner: IDesigner);
    function Root: TComponent; virtual; abstract;
    function KindName: string; virtual; abstract;
    /// <summary>Top level nodes that are no items (nav: MenuItems, FooterMenuItems).</summary>
    function Groups: TArray<TPersistent>; virtual;
    function GroupCaption(const AGroup: TPersistent): string; virtual;
    function IsGroup(const AObject: TPersistent): Boolean;
    /// <summary>Items under AParent: nil = top level of a source without groups.</summary>
    function Children(const AParent: TPersistent): TArray<TPersistent>; virtual; abstract;
    /// <summary>The item or group above AItem; nil = top level of a source without groups.</summary>
    function ParentOf(const AItem: TPersistent): TPersistent; virtual; abstract;
    function Caption(const AItem: TPersistent): string; virtual; abstract;
    function Detail(const AItem: TPersistent): string; virtual;
    function Glyph(const AItem: TPersistent; out AFont: string): string; virtual; abstract;
    function Kind(const AItem: TPersistent): TItemKind; virtual; abstract;
    function IsHidden(const AItem: TPersistent): Boolean; virtual; abstract;
    function IsDisabled(const AItem: TPersistent): Boolean; virtual; abstract;
    function CanHaveChildren(const AItem: TPersistent): Boolean; virtual;
    function SupportsHeaders: Boolean; virtual;
    function Add(const AKind: TItemKind; const AParent: TPersistent; const AIndex: Integer): TPersistent;
      virtual; abstract;
    procedure Delete(const AItem: TPersistent); virtual; abstract;
    /// <summary>Puts AItem under AParent at AIndex (of the children of AParent).</summary>
    procedure Move(const AItem, AParent: TPersistent; const AIndex: Integer); virtual; abstract;
    function GridExclude: TArray<string>; virtual;
    function IndexOf(const AItem: TPersistent): Integer;
    function IsAncestor(const AAncestor, AItem: TPersistent): Boolean;
    function SupportsSeparators: Boolean; virtual;
    /// <summary>Names of the items and sub items in the tool bar ('item', 'sub item').</summary>
    function ItemNoun: string; virtual;
    function ChildNoun: string; virtual;
    /// <summary>AItem may be put under AParent (nil = top level).</summary>
    function CanMove(const AItem, AParent: TPersistent): Boolean; virtual;
    /// <summary>Where "add item" puts the new item when ASelected is
    /// selected; False = after ASelected among its siblings.</summary>
    function AddPlace(const ASelected: TPersistent; out AParent: TPersistent; out AIndex: Integer): Boolean;
      virtual;
    /// <summary>One more tool bar command of the source (e.g. add the fields
    /// of a dataset); False = none.</summary>
    function ExtraCommand(out AIcon, AText, AHint: string): Boolean; virtual;
    /// <summary>Runs it; returns the item to select (nil = keep).</summary>
    function RunExtraCommand: TPersistent; virtual;
    /// <summary>The object the grid shows while the group AGroup is selected
    /// (nil = none, the grid then asks to add items).</summary>
    function GroupObject(const AGroup: TPersistent): TPersistent; virtual;
    /// <summary>Kinds of items with a tool bar button each, instead of the one
    /// add button (empty = the add button). Add reads AddChoice.</summary>
    function AddChoices: TArray<TAddChoice>; virtual;
    property AddChoice: Integer read FAddChoice write FAddChoice;
    { Preview (the item template designer): a picture the items lie on, where
      they are moved and sized with the mouse. }
    function HasPreview: Boolean; virtual;
    /// <summary>Size of the preview in design pixels (before the zoom).</summary>
    function PreviewSize: TSize; virtual;
    /// <summary>Paints the preview at AZoom into ABitmap; the caller sized it
    /// to PreviewSize * AZoom.</summary>
    procedure RenderPreview(const ABitmap: Vcl.Graphics.TBitmap; const AZoom: Integer); virtual;
    /// <summary>Where AItem lies on the preview, in design pixels; an empty
    /// rect = not on the preview.</summary>
    function PreviewRect(const AItem: TPersistent): TRect; virtual;
    /// <summary>Moves and sizes AItem so that PreviewRect gives ARect.</summary>
    procedure SetPreviewRect(const AItem: TPersistent; const ARect: TRect); virtual;
    /// <summary>Vertical guide lines of the preview (design pixels).</summary>
    function PreviewGuides: TArray<Integer>; virtual;
  end;

  TMenuSource = class(TItemsSource)
  private
    FMenu: TPopupMenu;
    function Container(const AParent: TPersistent): TFmxObject;
  public
    constructor Create(const AMenu: TPopupMenu; const ADesigner: IDesigner);
    function Root: TComponent; override;
    function KindName: string; override;
    function Children(const AParent: TPersistent): TArray<TPersistent>; override;
    function ParentOf(const AItem: TPersistent): TPersistent; override;
    function Caption(const AItem: TPersistent): string; override;
    function Detail(const AItem: TPersistent): string; override;
    function Glyph(const AItem: TPersistent; out AFont: string): string; override;
    function Kind(const AItem: TPersistent): TItemKind; override;
    function IsHidden(const AItem: TPersistent): Boolean; override;
    function IsDisabled(const AItem: TPersistent): Boolean; override;
    function CanHaveChildren(const AItem: TPersistent): Boolean; override;
    function Add(const AKind: TItemKind; const AParent: TPersistent; const AIndex: Integer): TPersistent;
      override;
    procedure Delete(const AItem: TPersistent); override;
    procedure Move(const AItem, AParent: TPersistent; const AIndex: Integer); override;
  end;

  TNavSource = class(TItemsSource)
  private
    FView: TCWSFMXNavigationView;
    function ItemsOf(const AParent: TPersistent): TCWSFMXNavItems;
  public
    constructor Create(const AView: TCWSFMXNavigationView; const ADesigner: IDesigner);
    function Root: TComponent; override;
    function KindName: string; override;
    function Groups: TArray<TPersistent>; override;
    function GroupCaption(const AGroup: TPersistent): string; override;
    function Children(const AParent: TPersistent): TArray<TPersistent>; override;
    function ParentOf(const AItem: TPersistent): TPersistent; override;
    function Caption(const AItem: TPersistent): string; override;
    function Glyph(const AItem: TPersistent; out AFont: string): string; override;
    function Kind(const AItem: TPersistent): TItemKind; override;
    function IsHidden(const AItem: TPersistent): Boolean; override;
    function IsDisabled(const AItem: TPersistent): Boolean; override;
    function CanHaveChildren(const AItem: TPersistent): Boolean; override;
    function SupportsHeaders: Boolean; override;
    function Add(const AKind: TItemKind; const AParent: TPersistent; const AIndex: Integer): TPersistent;
      override;
    procedure Delete(const AItem: TPersistent); override;
    procedure Move(const AItem, AParent: TPersistent; const AIndex: Integer); override;
    function GridExclude: TArray<string>; override;
  end;

  /// <summary>The columns of a TCWSFMXTableView / TCWSFMXDBTableView, with the
  /// Buttons of each column as its sub items.</summary>
  TTableSource = class(TItemsSource)
  private
    FTable: TCWSFMXCustomTableView;
    function DataSetOf: TDataSet;
  public
    constructor Create(const ATable: TCWSFMXCustomTableView; const ADesigner: IDesigner);
    function Root: TComponent; override;
    function KindName: string; override;
    function Children(const AParent: TPersistent): TArray<TPersistent>; override;
    function ParentOf(const AItem: TPersistent): TPersistent; override;
    function Caption(const AItem: TPersistent): string; override;
    function Detail(const AItem: TPersistent): string; override;
    function Glyph(const AItem: TPersistent; out AFont: string): string; override;
    function Kind(const AItem: TPersistent): TItemKind; override;
    function IsHidden(const AItem: TPersistent): Boolean; override;
    function IsDisabled(const AItem: TPersistent): Boolean; override;
    function CanHaveChildren(const AItem: TPersistent): Boolean; override;
    function SupportsSeparators: Boolean; override;
    function ItemNoun: string; override;
    function ChildNoun: string; override;
    function CanMove(const AItem, AParent: TPersistent): Boolean; override;
    function AddPlace(const ASelected: TPersistent; out AParent: TPersistent; out AIndex: Integer): Boolean;
      override;
    function Add(const AKind: TItemKind; const AParent: TPersistent; const AIndex: Integer): TPersistent;
      override;
    procedure Delete(const AItem: TPersistent); override;
    procedure Move(const AItem, AParent: TPersistent; const AIndex: Integer); override;
    function GridExclude: TArray<string>; override;
    function ExtraCommand(out AIcon, AText, AHint: string): Boolean; override;
    function RunExtraCommand: TPersistent; override;
  end;

  /// <summary>The GridItems of a TCWSFMXSplitButton (color swatches and icons).</summary>
  TGridSource = class(TItemsSource)
  private
    FButton: TCWSFMXSplitButton;
  public
    constructor Create(const AButton: TCWSFMXSplitButton; const ADesigner: IDesigner);
    function Root: TComponent; override;
    function KindName: string; override;
    function Children(const AParent: TPersistent): TArray<TPersistent>; override;
    function ParentOf(const AItem: TPersistent): TPersistent; override;
    function Caption(const AItem: TPersistent): string; override;
    function Detail(const AItem: TPersistent): string; override;
    function Glyph(const AItem: TPersistent; out AFont: string): string; override;
    function Kind(const AItem: TPersistent): TItemKind; override;
    function IsHidden(const AItem: TPersistent): Boolean; override;
    function IsDisabled(const AItem: TPersistent): Boolean; override;
    function CanHaveChildren(const AItem: TPersistent): Boolean; override;
    function SupportsSeparators: Boolean; override;
    function CanMove(const AItem, AParent: TPersistent): Boolean; override;
    function Add(const AKind: TItemKind; const AParent: TPersistent; const AIndex: Integer): TPersistent;
      override;
    procedure Delete(const AItem: TPersistent); override;
    procedure Move(const AItem, AParent: TPersistent; const AIndex: Integer); override;
    function ExtraCommand(out AIcon, AText, AHint: string): Boolean; override;
    function RunExtraCommand: TPersistent; override;
  end;

  /// <summary>The Sections of a TCWSFMXSectionProgress.</summary>
  TSectionSource = class(TItemsSource)
  private
    FProgress: TCWSFMXSectionProgress;
  public
    constructor Create(const AProgress: TCWSFMXSectionProgress; const ADesigner: IDesigner);
    function Root: TComponent; override;
    function KindName: string; override;
    function Children(const AParent: TPersistent): TArray<TPersistent>; override;
    function ParentOf(const AItem: TPersistent): TPersistent; override;
    function Caption(const AItem: TPersistent): string; override;
    function Detail(const AItem: TPersistent): string; override;
    function Glyph(const AItem: TPersistent; out AFont: string): string; override;
    function Kind(const AItem: TPersistent): TItemKind; override;
    function IsHidden(const AItem: TPersistent): Boolean; override;
    function IsDisabled(const AItem: TPersistent): Boolean; override;
    function CanHaveChildren(const AItem: TPersistent): Boolean; override;
    function SupportsSeparators: Boolean; override;
    function CanMove(const AItem, AParent: TPersistent): Boolean; override;
    function Add(const AKind: TItemKind; const AParent: TPersistent; const AIndex: Integer): TPersistent;
      override;
    procedure Delete(const AItem: TPersistent); override;
    procedure Move(const AItem, AParent: TPersistent; const AIndex: Integer); override;
    function ItemNoun: string; override;
  end;

  /// <summary>The ItemTemplate of a TCWSFMXListView: the template is the one
  /// group (its properties in the grid), the elements are its items, and the
  /// preview shows an item to move and size them on.</summary>
  TTemplateSource = class(TItemsSource)
  private
    FView: TCWSFMXListView;
    function Template: TCWSFMXListTemplate;
    function SampleItem: TCWSFMXListItem;
    function ItemBounds: TRectF;
  public
    constructor Create(const AView: TCWSFMXListView; const ADesigner: IDesigner);
    function Root: TComponent; override;
    function KindName: string; override;
    function Groups: TArray<TPersistent>; override;
    function GroupCaption(const AGroup: TPersistent): string; override;
    function GroupObject(const AGroup: TPersistent): TPersistent; override;
    function AddChoices: TArray<TAddChoice>; override;
    function Children(const AParent: TPersistent): TArray<TPersistent>; override;
    function ParentOf(const AItem: TPersistent): TPersistent; override;
    function Caption(const AItem: TPersistent): string; override;
    function Detail(const AItem: TPersistent): string; override;
    function Glyph(const AItem: TPersistent; out AFont: string): string; override;
    function Kind(const AItem: TPersistent): TItemKind; override;
    function IsHidden(const AItem: TPersistent): Boolean; override;
    function IsDisabled(const AItem: TPersistent): Boolean; override;
    function CanHaveChildren(const AItem: TPersistent): Boolean; override;
    function SupportsSeparators: Boolean; override;
    function ItemNoun: string; override;
    function ChildNoun: string; override;
    function CanMove(const AItem, AParent: TPersistent): Boolean; override;
    function Add(const AKind: TItemKind; const AParent: TPersistent; const AIndex: Integer): TPersistent;
      override;
    procedure Delete(const AItem: TPersistent); override;
    procedure Move(const AItem, AParent: TPersistent; const AIndex: Integer); override;
    function GridExclude: TArray<string>; override;
    function ExtraCommand(out AIcon, AText, AHint: string): Boolean; override;
    function RunExtraCommand: TPersistent; override;
    function HasPreview: Boolean; override;
    function PreviewSize: TSize; override;
    procedure RenderPreview(const ABitmap: Vcl.Graphics.TBitmap; const AZoom: Integer); override;
    function PreviewRect(const AItem: TPersistent): TRect; override;
    procedure SetPreviewRect(const AItem: TPersistent; const ARect: TRect); override;
    function PreviewGuides: TArray<Integer>; override;
  end;

  { --- Controls ------------------------------------------------------------ }

  /// <summary>Flat tool bar button: an icon of Segoe Fluent Icons and an optional caption.</summary>
  TIconButton = class(TGraphicControl)
  private
    FIcon: string;
    FText: string;
    FHot: Boolean;
    FDown: Boolean;
    FChecked: Boolean;
    FTab: Boolean;
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    function IdealWidth: Integer;
    property Icon: string read FIcon write FIcon;
    property Text: string read FText write FText;
    property Checked: Boolean read FChecked write FChecked;
    /// <summary>Drawn as a tab: an accent line under the checked one.</summary>
    property Tab: Boolean read FTab write FTab;
  end;

  TItemsTree = class;

  /// <summary>A row of the items tree. Same shape as the members of TItemNode
  /// the editor uses, so the editor reads like it did with a TTreeView.</summary>
  TItemNode = class
  private
    FTree: TItemsTree;
    FParent: TItemNode;
    FChildren: TObjectList<TItemNode>;
    FData: Pointer;
    FText: string;
    FExpanded: Boolean;
    procedure SetText(const Value: string);
    procedure SetExpanded(const Value: Boolean);
    function GetLevel: Integer;
    function GetSelected: Boolean;
  public
    constructor Create(const ATree: TItemsTree; const AParent: TItemNode);
    destructor Destroy; override;
    function HasChildren: Boolean;
    /// <summary>The next node in tree order, collapsed ones included.</summary>
    function GetNext: TItemNode;
    /// <summary>Expands the parents and scrolls the node into view.</summary>
    procedure MakeVisible;
    /// <summary>The row of the node in client coordinates (empty when it is
    /// not shown); ATextOnly is ignored, the whole row is returned.</summary>
    function DisplayRect(const ATextOnly: Boolean): TRect;
    property Data: Pointer read FData write FData;
    property Text: string read FText write SetText;
    property Expanded: Boolean read FExpanded write SetExpanded;
    property Level: Integer read GetLevel;
    property Parent: TItemNode read FParent;
    property Selected: Boolean read GetSelected;
  end;

  TItemNodes = class
  private
    FTree: TItemsTree;
    FRoots: TObjectList<TItemNode>;
    FUpdateCount: Integer;
    function GetCount: Integer;
  public
    constructor Create(const ATree: TItemsTree);
    destructor Destroy; override;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure Clear;
    function GetFirstNode: TItemNode;
    /// <summary>A new last root node (ASibling is ignored, as nil in TItemNodes).</summary>
    function AddObject(const ASibling: TItemNode; const AText: string; const AData: Pointer): TItemNode;
    function AddChildObject(const AParent: TItemNode; const AText: string; const AData: Pointer): TItemNode;
    property Count: Integer read GetCount;
  end;

  TItemsTreeChangeEvent = procedure(Sender: TObject; Node: TItemNode) of object;
  TItemsTreeDrawEvent = procedure(Sender: TObject; ACanvas: TCanvas; Node: TItemNode;
    const ARect: TRect; AHot: Boolean) of object;

  /// <summary>The tree of the items editor: drawn in full by the editor
  /// (OnDrawNode) through an off-screen bitmap, with its own hover and a thin
  /// overlay scroll bar. A native TreeView flickers under the IDE style hooks.</summary>
  TItemsTree = class(TCustomControl)
  private
    FItems: TItemNodes;
    FRows: TList<TItemNode>;
    FSelected: TItemNode;
    FHot: TItemNode;
    FTop: Integer;
    FRowHeight: Integer;
    FIndent: Integer;
    FBuffer: TBitmap;
    FBar: TDesignScrollBar;
    FOnChange: TItemsTreeChangeEvent;
    FOnDrawNode: TItemsTreeDrawEvent;
    procedure SetSelected(const Value: TItemNode);
    procedure SetTop(Value: Integer);
    function PageRows: Integer;
    function MaxTop: Integer;
    function RowOf(const ANode: TItemNode): Integer;
    procedure BarRange(out APos, AMax, APage: Integer);
    procedure BarScroll(APos: Integer);
    procedure InvalidateNode(const ANode: TItemNode);
    procedure NodesChanged;
    procedure NodeRemoved(const ANode: TItemNode);
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure DblClick; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function GetNodeAt(X, Y: Integer): TItemNode;
    property Items: TItemNodes read FItems;
    property Selected: TItemNode read FSelected write SetSelected;
    property Indent: Integer read FIndent write FIndent;
    property Canvas;
    property Color;
    property Font;
    property OnChange: TItemsTreeChangeEvent read FOnChange write FOnChange;
    property OnDrawNode: TItemsTreeDrawEvent read FOnDrawNode write FOnDrawNode;
    property OnKeyDown;
    property OnMouseDown;
  end;

  TPreviewSelectEvent = procedure(Sender: TObject; const AItem: TPersistent) of object;

  /// <summary>The preview of the item template designer: the picture of the
  /// source at a whole zoom, the outlines of its items, and the selected one
  /// with eight handles. Drag an item to move it, a handle to size it; the
  /// arrow keys move the selected item by a pixel (Shift: size it).</summary>
  TTemplatePreview = class(TCustomControl)
  private type
    TDragMode = (dmNone, dmMove, dmLeft, dmTop, dmRight, dmBottom, dmTopLeft, dmTopRight,
      dmBottomLeft, dmBottomRight);
  private
    FSource: TItemsSource;
    FPicture: Vcl.Graphics.TBitmap;
    FBuffer: Vcl.Graphics.TBitmap;
    FZoom: Integer;
    FSelected: TPersistent;
    FDrag: TDragMode;
    FDragStart: TPoint;
    FDragRect: TRect;
    FDragged: Boolean;
    FValid: Boolean;
    FOnSelect: TPreviewSelectEvent;
    FOnChanged: TNotifyEvent;
    function Origin: TPoint;
    function ScreenRect(const ADesign: TRect): TRect;
    function HandleRects(const R: TRect): TArray<TRect>;
    function ModeAt(const X, Y: Integer; out AItem: TPersistent): TDragMode;
    procedure SetSelected(const Value: TPersistent);
    procedure Render;
    procedure ApplyRect(const ARect: TRect);
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>The source changed: paint its picture again.</summary>
    procedure Rebuild;
    /// <summary>Height the preview needs at its largest zoom.</summary>
    function IdealHeight: Integer;
    property Source: TItemsSource read FSource write FSource;
    property Selected: TPersistent read FSelected write SetSelected;
    property OnSelect: TPreviewSelectEvent read FOnSelect write FOnSelect;
    /// <summary>A drag or a key moved or sized an item (once per drag).</summary>
    property OnChanged: TNotifyEvent read FOnChanged write FOnChanged;
  end;

  { --- The window ---------------------------------------------------------- }

  TCWSItemsEditor = class(TForm, IDesignNotification)
  private
    FSource: TItemsSource;
    FRootKey: Pointer;
    FDesigner: IDesigner;
    FTree: TItemsTree;
    FGrid: TCWSPropertyGrid;
    FToolBar: TPanel;
    FButtons: TList<TIconButton>;
    FAddItem, FAddChild, FAddSeparator, FAddHeader, FDelete, FUp, FDown, FOutdent, FIndent,
    FTabProps, FTabEvents, FExtra: TIconButton;
    FTabBar: TPanel;
    FInfo: TPanel;
    FInfoName: TLabel;
    FInfoType: TLabel;
    FLeftPane: TPanel;
    FRightPane: TPanel;
    FSplitter: TSplitter;
    FEvents: Boolean;
    FLoading: Boolean;
    FSyncing: Boolean;
    FClosing: Boolean;
    FRefreshPosted: Boolean;
    FThemeNotifier: Integer;
    FIconFont: string;
    FPreviewPane: TPanel;
    FPreview: TTemplatePreview;
    function S(const AValue: Integer): Integer;
    procedure Build;
    function AddButton(const AIcon, AText, AHint: string; const AOnClick: TNotifyEvent): TIconButton;
    procedure AddGap;
    procedure LayoutToolBar;
    procedure ApplyColors;
    procedure ThemeChanged(Sender: TObject);
    procedure FillTree(const ASelect: TPersistent);
    procedure FillNodes(const AParent: TItemNode; const AObject: TPersistent);
    function NodeOf(const AObject: TPersistent): TItemNode;
    function SelectedObject: TPersistent;
    function SelectedItem: TPersistent;
    procedure ShowSelected;
    procedure ShowGrid;
    procedure UpdateButtons;
    procedure UpdateInfo;
    procedure ItemsChanged(const ASelect: TPersistent);
    procedure AddKind(const AKind: TItemKind; const AsChild: Boolean);
    procedure TreeChange(Sender: TObject; Node: TItemNode);
    procedure TreeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure TreeMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure TreeDrawNode(Sender: TObject; ACanvas: TCanvas; Node: TItemNode; const ARect: TRect;
      AHot: Boolean);
    function ChevronRect(const ANode: TItemNode): TRect;
    procedure GridRowChange(Sender: TObject);
    procedure GridMethodEdited(Sender: TObject);
    procedure PreviewSelect(Sender: TObject; const AItem: TPersistent);
    procedure PreviewChanged(Sender: TObject);
    function GridTarget: TPersistent;
    procedure AddItemClick(Sender: TObject);
    procedure AddChoiceClick(Sender: TObject);
    procedure AddChildClick(Sender: TObject);
    procedure AddSeparatorClick(Sender: TObject);
    procedure AddHeaderClick(Sender: TObject);
    procedure ExtraClick(Sender: TObject);
    procedure DeleteClick(Sender: TObject);
    procedure UpClick(Sender: TObject);
    procedure DownClick(Sender: TObject);
    procedure OutdentClick(Sender: TObject);
    procedure IndentClick(Sender: TObject);
    procedure TabClick(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormResize(Sender: TObject);
    procedure WMRefreshItems(var Message: TMessage); message WM_REFRESHITEMS;
    procedure WMCloseEditor(var Message: TMessage); message WM_CLOSEEDITOR;
    procedure PostRefresh;
    function DesignerSelects(const AItem: TPersistent): Boolean;
    function StructureMatches: Boolean;
    function NodeText(const AObject: TPersistent): string;
    procedure UpdateNodeTexts;
    procedure CloseLater;
    { IDesignNotification }
    procedure ItemDeleted(const ADesigner: IDesigner; AItem: TPersistent);
    procedure ItemInserted(const ADesigner: IDesigner; AItem: TPersistent);
    procedure ItemsModified(const ADesigner: IDesigner);
    procedure SelectionChanged(const ADesigner: IDesigner; const ASelection: IDesignerSelections);
    procedure DesignerOpened(const ADesigner: IDesigner; AResurrecting: Boolean);
    procedure DesignerClosed(const ADesigner: IDesigner; AGoingDormant: Boolean);
  public
    constructor CreateEditor(const ASource: TItemsSource; const ADesigner: IDesigner);
    destructor Destroy; override;
    procedure SelectObject(const AObject: TPersistent);
  end;

var
  OpenEditors: TDictionary<Pointer, TCWSItemsEditor>;
  LastBounds: TRect;

{ ===========================================================================
  Sources
  =========================================================================== }

{ TItemsSource }

constructor TItemsSource.Create(const ADesigner: IDesigner);
begin
  inherited Create;
  FDesigner := ADesigner;
end;

function TItemsSource.Groups: TArray<TPersistent>;
begin
  Result := nil;
end;

function TItemsSource.GroupCaption(const AGroup: TPersistent): string;
begin
  Result := '';
end;

function TItemsSource.IsGroup(const AObject: TPersistent): Boolean;
var
  G: TPersistent;
begin
  for G in Groups do
    if G = AObject then
      Exit(True);
  Result := False;
end;

function TItemsSource.Detail(const AItem: TPersistent): string;
begin
  Result := '';
end;

function TItemsSource.CanHaveChildren(const AItem: TPersistent): Boolean;
begin
  Result := Kind(AItem) = ikItem;
end;

function TItemsSource.SupportsHeaders: Boolean;
begin
  Result := False;
end;

function TItemsSource.GridExclude: TArray<string>;
begin
  Result := nil;
end;

function TItemsSource.SupportsSeparators: Boolean;
begin
  Result := True;
end;

function TItemsSource.ItemNoun: string;
begin
  Result := 'item';
end;

function TItemsSource.ChildNoun: string;
begin
  Result := 'sub item';
end;

function TItemsSource.CanMove(const AItem, AParent: TPersistent): Boolean;
begin
  Result := True;
end;

function TItemsSource.AddPlace(const ASelected: TPersistent; out AParent: TPersistent;
  out AIndex: Integer): Boolean;
begin
  AParent := nil;
  AIndex := 0;
  Result := False;
end;

function TItemsSource.ExtraCommand(out AIcon, AText, AHint: string): Boolean;
begin
  Result := False;
end;

function TItemsSource.RunExtraCommand: TPersistent;
begin
  Result := nil;
end;

function TItemsSource.AddChoices: TArray<TAddChoice>;
begin
  Result := nil;
end;

function TItemsSource.GroupObject(const AGroup: TPersistent): TPersistent;
begin
  Result := nil;
end;

function TItemsSource.HasPreview: Boolean;
begin
  Result := False;
end;

function TItemsSource.PreviewSize: TSize;
begin
  Result := TSize.Create(0, 0);
end;

procedure TItemsSource.RenderPreview(const ABitmap: Vcl.Graphics.TBitmap; const AZoom: Integer);
begin
end;

function TItemsSource.PreviewRect(const AItem: TPersistent): TRect;
begin
  Result := TRect.Empty;
end;

procedure TItemsSource.SetPreviewRect(const AItem: TPersistent; const ARect: TRect);
begin
end;

function TItemsSource.PreviewGuides: TArray<Integer>;
begin
  Result := nil;
end;

function TItemsSource.IndexOf(const AItem: TPersistent): Integer;
var
  List: TArray<TPersistent>;
  I: Integer;
begin
  List := Children(ParentOf(AItem));
  for I := 0 to High(List) do
    if List[I] = AItem then
      Exit(I);
  Result := -1;
end;

function TItemsSource.IsAncestor(const AAncestor, AItem: TPersistent): Boolean;
var
  P: TPersistent;
begin
  P := ParentOf(AItem);
  while P <> nil do
  begin
    if P = AAncestor then
      Exit(True);
    if IsGroup(P) then
      Break;
    P := ParentOf(P);
  end;
  Result := False;
end;

function ShortCutText(const AShortCut: TShortCut): string;
var
  Service: IFMXMenuService;
begin
  Result := '';
  if (AShortCut <> 0) and TPlatformServices.Current.SupportsPlatformService(IFMXMenuService, Service) then
    Result := Service.ShortCutToText(AShortCut);
end;

{ TMenuSource }

constructor TMenuSource.Create(const AMenu: TPopupMenu; const ADesigner: IDesigner);
begin
  inherited Create(ADesigner);
  FMenu := AMenu;
end;

function TMenuSource.Root: TComponent;
begin
  Result := FMenu;
end;

function TMenuSource.KindName: string;
begin
  Result := 'Flyout menu items';
end;

function TMenuSource.Container(const AParent: TPersistent): TFmxObject;
begin
  if AParent is TMenuItem then
    Result := TMenuItem(AParent)
  else
    Result := FMenu;
end;

function TMenuSource.Children(const AParent: TPersistent): TArray<TPersistent>;
var
  I: Integer;
begin
  Result := nil;
  if AParent is TMenuItem then
  begin
    SetLength(Result, TMenuItem(AParent).ItemsCount);
    for I := 0 to High(Result) do
      Result[I] := TMenuItem(AParent).Items[I];
  end
  else
  begin
    SetLength(Result, FMenu.ItemsCount);
    for I := 0 to High(Result) do
      Result[I] := FMenu.Items[I];
  end;
end;

function TMenuSource.ParentOf(const AItem: TPersistent): TPersistent;
var
  P: TFmxObject;
begin
  Result := nil;
  if not (AItem is TMenuItem) then
    Exit;
  { The items of a popup menu are children of its content (TPopupMenuContent). }
  P := TMenuItem(AItem).Parent;
  while (P <> nil) and not (P is TMenuItem) and not (P is TPopupMenu) do
    P := P.Parent;
  if P is TMenuItem then
    Result := P;
end;

function TMenuSource.Caption(const AItem: TPersistent): string;
begin
  Result := TMenuItem(AItem).Text;
  if Result = '' then
    Result := '(no text)';
end;

function TMenuSource.Detail(const AItem: TPersistent): string;
var
  Item: TMenuItem;
begin
  Item := TMenuItem(AItem);
  Result := '';
  if Item.ShortCut <> 0 then
    Result := ShortCutText(Item.ShortCut);
  if not (AItem is TCWSFMXMenuItem) then
  begin
    if Result <> '' then
      Result := Result + '   ';
    Result := Result + 'TMenuItem';
  end;
end;

function TMenuSource.Glyph(const AItem: TPersistent; out AFont: string): string;
begin
  AFont := '';
  if AItem is TCWSFMXMenuItem then
  begin
    Result := TCWSFMXMenuItem(AItem).Glyph;
    AFont := TCWSFMXMenuItem(AItem).GlyphFontFamily;
  end
  else
    Result := '';
end;

function TMenuSource.Kind(const AItem: TPersistent): TItemKind;
begin
  if TMenuItem(AItem).Text = '-' then
    Result := ikSeparator
  else
    Result := ikItem;
end;

function TMenuSource.IsHidden(const AItem: TPersistent): Boolean;
begin
  Result := not TMenuItem(AItem).Visible;
end;

function TMenuSource.IsDisabled(const AItem: TPersistent): Boolean;
begin
  Result := not TMenuItem(AItem).Enabled;
end;

function TMenuSource.CanHaveChildren(const AItem: TPersistent): Boolean;
begin
  Result := (AItem is TMenuItem) and (Kind(AItem) = ikItem);
end;

function TMenuSource.Add(const AKind: TItemKind; const AParent: TPersistent;
  const AIndex: Integer): TPersistent;
var
  Item: TMenuItem;
begin
  { Through the designer, so that the IDE knows the item (name, Structure,
    undo, streaming) like any item of its own. }
  Item := TMenuItem(FDesigner.CreateChild(TCWSFMXMenuItem, Container(AParent)));
  if AKind = ikSeparator then
    Item.Text := '-'
  else
    Item.Text := Item.Name;
  Move(Item, AParent, AIndex);
  Result := Item;
end;

procedure TMenuSource.Delete(const AItem: TPersistent);
begin
  AItem.Free;
end;

procedure TMenuSource.Move(const AItem, AParent: TPersistent; const AIndex: Integer);
var
  Item: TMenuItem;
  Target: TFmxObject;
  List: TArray<TPersistent>;
begin
  Item := TMenuItem(AItem);
  Target := Container(AParent);
  if ParentOf(Item) <> AParent then
    Item.Parent := Target;
  List := Children(AParent);
  if (AIndex >= 0) and (AIndex < Length(List)) and (List[AIndex] <> Item) then
    Item.Index := TFmxObject(List[AIndex]).Index;
end;


constructor TNavSource.Create(const AView: TCWSFMXNavigationView; const ADesigner: IDesigner);
begin
  inherited Create(ADesigner);
  FView := AView;
end;

function TNavSource.Root: TComponent;
begin
  Result := FView;
end;

function TNavSource.KindName: string;
begin
  Result := 'Navigation view items';
end;

function TNavSource.Groups: TArray<TPersistent>;
begin
  Result := [FView.MenuItems, FView.FooterMenuItems];
end;

function TNavSource.GroupCaption(const AGroup: TPersistent): string;
begin
  if AGroup = FView.FooterMenuItems then
    Result := 'Footer items'
  else
    Result := 'Menu items';
end;

function TNavSource.ItemsOf(const AParent: TPersistent): TCWSFMXNavItems;
begin
  if AParent is TCWSFMXNavItem then
    Result := TCWSFMXNavItem(AParent).Items
  else if AParent is TCWSFMXNavItems then
    Result := TCWSFMXNavItems(AParent)
  else
    Result := FView.MenuItems;
end;

function TNavSource.Children(const AParent: TPersistent): TArray<TPersistent>;
var
  Items: TCWSFMXNavItems;
  I: Integer;
begin
  Items := ItemsOf(AParent);
  SetLength(Result, Items.Count);
  for I := 0 to Items.Count - 1 do
    Result[I] := Items[I];
end;

function TNavSource.ParentOf(const AItem: TPersistent): TPersistent;
var
  Item: TCWSFMXNavItem;
begin
  Result := nil;
  if not (AItem is TCWSFMXNavItem) then
    Exit;
  Item := TCWSFMXNavItem(AItem);
  if Item.ParentItem <> nil then
    Result := Item.ParentItem
  else
    Result := Item.Collection;
end;

function TNavSource.Caption(const AItem: TPersistent): string;
begin
  Result := TCWSFMXNavItem(AItem).Text;
  if (Result = '') and (Kind(AItem) <> ikSeparator) then
    Result := '(no text)';
end;

function TNavSource.Glyph(const AItem: TPersistent; out AFont: string): string;
begin
  Result := TCWSFMXNavItem(AItem).Glyph;
  AFont := TCWSFMXNavItem(AItem).GlyphFontFamily;
end;

function TNavSource.Kind(const AItem: TPersistent): TItemKind;
begin
  case TCWSFMXNavItem(AItem).Kind of
    nikSeparator: Result := ikSeparator;
    nikHeader: Result := ikHeader;
  else
    Result := ikItem;
  end;
end;

function TNavSource.IsHidden(const AItem: TPersistent): Boolean;
begin
  Result := not TCWSFMXNavItem(AItem).Visible;
end;

function TNavSource.IsDisabled(const AItem: TPersistent): Boolean;
begin
  Result := not TCWSFMXNavItem(AItem).Enabled;
end;

function TNavSource.CanHaveChildren(const AItem: TPersistent): Boolean;
begin
  Result := (AItem is TCWSFMXNavItems) or
    ((AItem is TCWSFMXNavItem) and (TCWSFMXNavItem(AItem).Kind = nikItem));
end;

function TNavSource.SupportsHeaders: Boolean;
begin
  Result := True;
end;

function TNavSource.Add(const AKind: TItemKind; const AParent: TPersistent;
  const AIndex: Integer): TPersistent;
var
  Items: TCWSFMXNavItems;
  Item: TCWSFMXNavItem;
  Index: Integer;
begin
  Items := ItemsOf(AParent);
  Index := Max(0, Min(AIndex, Items.Count));
  Item := TCWSFMXNavItem(Items.Insert(Index));
  case AKind of
    ikSeparator: Item.Kind := nikSeparator;
    ikHeader:
      begin
        Item.Kind := nikHeader;
        Item.Text := 'Header';
      end;
  else
    Item.Text := 'Item' + IntToStr(Index + 1);
  end;
  if AParent is TCWSFMXNavItem then
    TCWSFMXNavItem(AParent).Expanded := True;
  Result := Item;
end;

procedure TNavSource.Delete(const AItem: TPersistent);
begin
  AItem.Free;
end;

procedure TNavSource.Move(const AItem, AParent: TPersistent; const AIndex: Integer);
var
  Item: TCWSFMXNavItem;
  Items: TCWSFMXNavItems;
begin
  Item := TCWSFMXNavItem(AItem);
  Items := ItemsOf(AParent);
  { TCollectionItem.Collection moves the item itself (with its sub items,
    event handlers and everything) to the other collection. }
  if Item.Collection <> Items then
    Item.Collection := Items;
  Item.Index := Max(0, Min(AIndex, Items.Count - 1));
  if AParent is TCWSFMXNavItem then
    TCWSFMXNavItem(AParent).Expanded := True;
end;

function TNavSource.GridExclude: TArray<string>;
begin
  Result := ['Items']; // the tree edits them
end;

{ TTableSource }

const
  { Tree glyphs of the column kinds (Segoe Fluent Icons). }
  TableKindGlyphs: array[TCWSFMXTableCellKind] of string = (
    #$E8D2,   // tckText: Font
    #$E9D2,   // tckProgress: Diagnostic (bars)
    #$E735,   // tckRating: FavoriteStarFill
    #$E77B,   // tckAvatar: Contact
    #$EB9F,   // tckImage: Photo
    #$E8A4,   // tckButtons: a list of commands
    #$E70D);  // tckLookup: ChevronDown
  TableKindNames: array[TCWSFMXTableCellKind] of string = (
    'Text', 'Progress', 'Rating', 'Avatar', 'Image', 'Buttons', 'Lookup');
  TableButtonStyleNames: array[TCWSFMXTableButtonStyle] of string = ('', 'Standard', 'Accent');

constructor TTableSource.Create(const ATable: TCWSFMXCustomTableView; const ADesigner: IDesigner);
begin
  inherited Create(ADesigner);
  FTable := ATable;
end;

function TTableSource.DataSetOf: TDataSet;
begin
  Result := nil;
  if FTable is TCWSFMXDBTableView then
    Result := TCWSFMXDBTableView(FTable).DataSet;
end;

function TTableSource.Root: TComponent;
begin
  Result := FTable;
end;

function TTableSource.KindName: string;
begin
  Result := 'Columns';
end;

function TTableSource.Children(const AParent: TPersistent): TArray<TPersistent>;
var
  I: Integer;
  Buttons: TCWSFMXTableCellButtons;
begin
  Result := nil;
  if AParent = nil then
  begin
    SetLength(Result, FTable.Columns.Count);
    for I := 0 to FTable.Columns.Count - 1 do
      Result[I] := FTable.Columns[I];
  end
  else if AParent is TCWSFMXTableColumn then
  begin
    Buttons := TCWSFMXTableColumn(AParent).Buttons;
    SetLength(Result, Buttons.Count);
    for I := 0 to Buttons.Count - 1 do
      Result[I] := Buttons[I];
  end;
end;

function TTableSource.ParentOf(const AItem: TPersistent): TPersistent;
begin
  if AItem is TCWSFMXTableCellButton then
    Result := TCWSFMXTableCellButton(AItem).Column
  else
    Result := nil;
end;

function TTableSource.Caption(const AItem: TPersistent): string;
begin
  if AItem is TCWSFMXTableColumn then
  begin
    Result := TCWSFMXTableColumn(AItem).Header;
    if (Result = '') and (AItem is TCWSFMXDBTableColumn) then
      Result := TCWSFMXDBTableColumn(AItem).FieldName;
    if Result = '' then
      Result := Format('(column %d)', [TCWSFMXTableColumn(AItem).Index]);
  end
  else
  begin
    Result := TCWSFMXTableCellButton(AItem).Text;
    if Result = '' then
      Result := Format('(button %d)', [TCWSFMXTableCellButton(AItem).Index]);
  end;
end;

function TTableSource.Detail(const AItem: TPersistent): string;
var
  Col: TCWSFMXTableColumn;
begin
  if AItem is TCWSFMXTableColumn then
  begin
    Col := TCWSFMXTableColumn(AItem);
    Result := TableKindNames[Col.Kind];
    // A DB column with a header of its own still tells its field.
    if (Col is TCWSFMXDBTableColumn) and (Col.Header <> '') and (TCWSFMXDBTableColumn(Col).FieldName <> '') then
      Result := TCWSFMXDBTableColumn(Col).FieldName + '   ' + Result;
    if Col.Stretch then
      Result := Result + '   *'
    else
      Result := Result + Format('   %d px', [Col.Width]);
  end
  else
    Result := TableButtonStyleNames[TCWSFMXTableCellButton(AItem).Style];
end;

function TTableSource.Glyph(const AItem: TPersistent; out AFont: string): string;
begin
  AFont := '';
  if AItem is TCWSFMXTableColumn then
    Result := TableKindGlyphs[TCWSFMXTableColumn(AItem).Kind]
  else
  begin
    Result := TCWSFMXTableCellButton(AItem).Icon.Glyph;
    AFont := TCWSFMXTableCellButton(AItem).Icon.FontFamily;
  end;
end;

function TTableSource.Kind(const AItem: TPersistent): TItemKind;
begin
  Result := ikItem;
end;

function TTableSource.IsHidden(const AItem: TPersistent): Boolean;
begin
  if AItem is TCWSFMXTableColumn then
    Result := not TCWSFMXTableColumn(AItem).Visible
  else
    Result := not TCWSFMXTableCellButton(AItem).Visible;
end;

function TTableSource.IsDisabled(const AItem: TPersistent): Boolean;
begin
  Result := (AItem is TCWSFMXTableCellButton) and not TCWSFMXTableCellButton(AItem).Enabled;
end;

function TTableSource.CanHaveChildren(const AItem: TPersistent): Boolean;
begin
  // Every column may get buttons (a first one makes it a tckButtons column).
  Result := AItem is TCWSFMXTableColumn;
end;

function TTableSource.SupportsSeparators: Boolean;
begin
  Result := False;
end;

function TTableSource.ItemNoun: string;
begin
  Result := 'column';
end;

function TTableSource.ChildNoun: string;
begin
  Result := 'button';
end;

function TTableSource.CanMove(const AItem, AParent: TPersistent): Boolean;
begin
  // Columns stay columns, buttons stay in a column.
  if AItem is TCWSFMXTableColumn then
    Result := AParent = nil
  else
    Result := AParent is TCWSFMXTableColumn;
end;

function TTableSource.AddPlace(const ASelected: TPersistent; out AParent: TPersistent;
  out AIndex: Integer): Boolean;
begin
  // "Column" on a selected button adds a column after the column of the button.
  Result := ASelected is TCWSFMXTableCellButton;
  AParent := nil;
  AIndex := 0;
  if Result then
    AIndex := TCWSFMXTableCellButton(ASelected).Column.Index + 1;
end;

function TTableSource.Add(const AKind: TItemKind; const AParent: TPersistent;
  const AIndex: Integer): TPersistent;
var
  Col: TCWSFMXTableColumn;
  Button: TCWSFMXTableCellButton;
  Index: Integer;
begin
  if AParent is TCWSFMXTableColumn then
  begin
    Col := TCWSFMXTableColumn(AParent);
    Index := Max(0, Min(AIndex, Col.Buttons.Count));
    Button := TCWSFMXTableCellButton(Col.Buttons.Insert(Index));
    Button.Icon.Glyph := #$E70F; // Edit
    Col.Kind := tckButtons;
    Result := Button;
  end
  else
  begin
    Index := Max(0, Min(AIndex, FTable.Columns.Count));
    Col := TCWSFMXTableColumn(FTable.Columns.Insert(Index));
    Col.Header := 'Column' + IntToStr(Index + 1);
    Result := Col;
  end;
end;

procedure TTableSource.Delete(const AItem: TPersistent);
begin
  AItem.Free;
end;

procedure TTableSource.Move(const AItem, AParent: TPersistent; const AIndex: Integer);
var
  Button: TCWSFMXTableCellButton;
  Buttons: TCWSFMXTableCellButtons;
begin
  if not CanMove(AItem, AParent) then
    Exit;
  if AItem is TCWSFMXTableColumn then
    TCWSFMXTableColumn(AItem).Index := Max(0, Min(AIndex, FTable.Columns.Count - 1))
  else
  begin
    Button := TCWSFMXTableCellButton(AItem);
    Buttons := TCWSFMXTableColumn(AParent).Buttons;
    if Button.Collection <> Buttons then
    begin
      Button.Collection := Buttons;
      TCWSFMXTableColumn(AParent).Kind := tckButtons;
    end;
    Button.Index := Max(0, Min(AIndex, Buttons.Count - 1));
  end;
end;

function TTableSource.GridExclude: TArray<string>;
begin
  Result := ['Buttons']; // the tree edits them
end;

function TTableSource.ExtraCommand(out AIcon, AText, AHint: string): Boolean;
begin
  Result := FTable is TCWSFMXDBTableView;
  AIcon := #$E8F4;   // NewFolder: a set of new columns
  AText := 'Add fields';
  AHint := 'Add a column for every field of the dataset that has none';
end;

function TTableSource.RunExtraCommand: TPersistent;
var
  DS: TDataSet;
  Names: TStringList;
  Used: TStringList;
  Name: string;
  I: Integer;
  Col: TCWSFMXDBTableColumn;
begin
  Result := nil;
  DS := DataSetOf;
  if DS = nil then
    Exit;
  Names := TStringList.Create;
  Used := TStringList.Create;
  try
    Used.CaseSensitive := False;
    for I := 0 to FTable.Columns.Count - 1 do
      if FTable.Columns[I] is TCWSFMXDBTableColumn then
        Used.Add(TCWSFMXDBTableColumn(FTable.Columns[I]).FieldName);
    // Persistent fields, or the field defs of a closed dataset.
    DS.GetFieldNames(Names);
    FTable.Columns.BeginUpdate;
    try
      for Name in Names do
      begin
        if Used.IndexOf(Name) >= 0 then
          Continue;
        Col := TCWSFMXDBTableColumn(FTable.Columns.Add);
        Col.FieldName := Name;
        if Result = nil then
          Result := Col;
      end;
    finally
      FTable.Columns.EndUpdate;
    end;
  finally
    Used.Free;
    Names.Free;
  end;
end;

{ TGridSource }

constructor TGridSource.Create(const AButton: TCWSFMXSplitButton; const ADesigner: IDesigner);
begin
  inherited Create(ADesigner);
  FButton := AButton;
end;

function TGridSource.Root: TComponent;
begin
  Result := FButton;
end;

function TGridSource.KindName: string;
begin
  Result := 'Grid Items';
end;

function TGridSource.Children(const AParent: TPersistent): TArray<TPersistent>;
var
  I: Integer;
begin
  Result := nil;
  if AParent <> nil then
    Exit;
  SetLength(Result, FButton.GridItems.Count);
  for I := 0 to FButton.GridItems.Count - 1 do
    Result[I] := FButton.GridItems[I];
end;

function TGridSource.ParentOf(const AItem: TPersistent): TPersistent;
begin
  Result := nil;
end;

function TGridSource.Caption(const AItem: TPersistent): string;
var
  Item: TCWSFMXGridItem;
begin
  Item := TCWSFMXGridItem(AItem);
  Result := Item.Text;
  if Result = '' then
    Result := Format('(item %d)', [Item.Index]);
end;

function TGridSource.Detail(const AItem: TPersistent): string;
var
  Item: TCWSFMXGridItem;
begin
  Item := TCWSFMXGridItem(AItem);
  Result := '';
  if Item.Color <> TAlphaColors.Null then
    Result := '#' + IntToHex(Item.Color, 8);
  if Item.Icon.HasGlyph then
    Result := Trim(Result + '   ' + GlyphToHex(Item.Icon.Glyph))
  else if Item.Icon.HasPath then
    Result := Trim(Result + '   path');
end;

function TGridSource.Glyph(const AItem: TPersistent; out AFont: string): string;
var
  Item: TCWSFMXGridItem;
begin
  Item := TCWSFMXGridItem(AItem);
  AFont := Item.Icon.FontFamily;
  Result := Item.Icon.Glyph;
  if (Result = '') and (Item.Color <> TAlphaColors.Null) then
  begin
    AFont := '';
    Result := #$E790; // Color
  end;
end;

function TGridSource.Kind(const AItem: TPersistent): TItemKind;
begin
  Result := ikItem;
end;

function TGridSource.IsHidden(const AItem: TPersistent): Boolean;
begin
  Result := False;
end;

function TGridSource.IsDisabled(const AItem: TPersistent): Boolean;
begin
  Result := not TCWSFMXGridItem(AItem).Enabled;
end;

function TGridSource.CanHaveChildren(const AItem: TPersistent): Boolean;
begin
  Result := False;
end;

function TGridSource.SupportsSeparators: Boolean;
begin
  Result := False;
end;

function TGridSource.CanMove(const AItem, AParent: TPersistent): Boolean;
begin
  Result := AParent = nil;
end;

function TGridSource.Add(const AKind: TItemKind; const AParent: TPersistent;
  const AIndex: Integer): TPersistent;
var
  Item: TCWSFMXGridItem;
begin
  Item := TCWSFMXGridItem(FButton.GridItems.Insert(Max(0, Min(AIndex, FButton.GridItems.Count))));
  // A new cell is a gray swatch until it gets a color or an icon.
  Item.Color := TAlphaColors.Gray;
  Result := Item;
end;

procedure TGridSource.Delete(const AItem: TPersistent);
begin
  AItem.Free;
end;

procedure TGridSource.Move(const AItem, AParent: TPersistent; const AIndex: Integer);
begin
  if AParent = nil then
    TCWSFMXGridItem(AItem).Index := Max(0, Min(AIndex, FButton.GridItems.Count - 1));
end;

function TGridSource.ExtraCommand(out AIcon, AText, AHint: string): Boolean;
begin
  Result := True;
  AIcon := #$E8B9;   // Emoji2: an icon
  AText := 'Add icon';
  AHint := 'Pick a glyph and add a cell with it';
end;

function TGridSource.RunExtraCommand: TPersistent;
var
  Glyph, Font: string;
  Item: TCWSFMXGridItem;
begin
  Result := nil;
  if not PickGlyph('', '', Glyph, Font) or (Glyph = '') then
    Exit;
  Item := FButton.GridItems.AddGlyph(Glyph, '', Font);
  Result := Item;
end;

{ TSectionSource }

constructor TSectionSource.Create(const AProgress: TCWSFMXSectionProgress; const ADesigner: IDesigner);
begin
  inherited Create(ADesigner);
  FProgress := AProgress;
end;

function TSectionSource.Root: TComponent;
begin
  Result := FProgress;
end;

function TSectionSource.KindName: string;
begin
  Result := 'Sections';
end;

function TSectionSource.Children(const AParent: TPersistent): TArray<TPersistent>;
var
  I: Integer;
begin
  Result := nil;
  if AParent <> nil then
    Exit;
  SetLength(Result, FProgress.Sections.Count);
  for I := 0 to FProgress.Sections.Count - 1 do
    Result[I] := FProgress.Sections[I];
end;

function TSectionSource.ParentOf(const AItem: TPersistent): TPersistent;
begin
  Result := nil;
end;

function TSectionSource.Caption(const AItem: TPersistent): string;
var
  Item: TCWSFMXProgressSection;
begin
  Item := TCWSFMXProgressSection(AItem);
  Result := Item.Text;
  if Result = '' then
    Result := Format('(section %d)', [Item.Index]);
end;

function TSectionSource.Detail(const AItem: TPersistent): string;
var
  Section: TCWSFMXProgressSection;
begin
  Section := TCWSFMXProgressSection(AItem);
  Result := FloatToStr(Section.Value);
  if Section.Color <> TAlphaColors.Null then
    Result := Result + '   #' + IntToHex(Section.Color, 8);
end;

function TSectionSource.Glyph(const AItem: TPersistent; out AFont: string): string;
begin
  AFont := '';
  Result := #$E790; // Color
end;

function TSectionSource.Kind(const AItem: TPersistent): TItemKind;
begin
  Result := ikItem;
end;

function TSectionSource.IsHidden(const AItem: TPersistent): Boolean;
begin
  Result := not TCWSFMXProgressSection(AItem).Visible;
end;

function TSectionSource.IsDisabled(const AItem: TPersistent): Boolean;
begin
  Result := False;
end;

function TSectionSource.CanHaveChildren(const AItem: TPersistent): Boolean;
begin
  Result := False;
end;

function TSectionSource.SupportsSeparators: Boolean;
begin
  Result := False;
end;

function TSectionSource.CanMove(const AItem, AParent: TPersistent): Boolean;
begin
  Result := AParent = nil;
end;

function TSectionSource.Add(const AKind: TItemKind; const AParent: TPersistent;
  const AIndex: Integer): TPersistent;
var
  Item: TCWSFMXProgressSection;
begin
  Item := TCWSFMXProgressSection(FProgress.Sections.Insert(Max(0, Min(AIndex, FProgress.Sections.Count))));
  // A new section can be seen at once; its color is the next automatic one.
  Item.Text := Format('Section %d', [FProgress.Sections.Count]);
  Item.Value := 10;
  Result := Item;
end;

procedure TSectionSource.Delete(const AItem: TPersistent);
begin
  AItem.Free;
end;

procedure TSectionSource.Move(const AItem, AParent: TPersistent; const AIndex: Integer);
begin
  if AParent = nil then
    TCWSFMXProgressSection(AItem).Index := Max(0, Min(AIndex, FProgress.Sections.Count - 1));
end;

function TSectionSource.ItemNoun: string;
begin
  Result := 'section';
end;

{ TTemplateSource }

const
  ElementKindNames: array[TCWSFMXListElementKind] of string =
    ('text', 'icon', 'image', 'avatar', 'shape', 'button');
  ElementBindingNames: array[TCWSFMXListBinding] of string =
    ('', 'Text', 'Detail', 'Icon', 'Image', 'Value');
  ElementKindGlyphs: array[TCWSFMXListElementKind] of string =
    (#$E8D2,   // Font
     #$E8B9,   // Emoji2
     #$EB9F,   // Photo
     #$E77B,   // Contact
     #$E790,   // Color
     #$E8A4);  // a command

constructor TTemplateSource.Create(const AView: TCWSFMXListView; const ADesigner: IDesigner);
begin
  inherited Create(ADesigner);
  FView := AView;
end;

function TTemplateSource.Template: TCWSFMXListTemplate;
begin
  Result := FView.ItemTemplate;
end;

function TTemplateSource.SampleItem: TCWSFMXListItem;
begin
  // The first item shows real data; without items the elements show their names.
  if not FView.VirtualMode and (FView.Items.Count > 0) then
    Result := FView.Items[0]
  else
    Result := nil;
end;

function TTemplateSource.ItemBounds: TRectF;
begin
  Result := TRectF.Create(0, 0, Template.DesignWidth, Template.ItemHeight);
end;

function TTemplateSource.Root: TComponent;
begin
  Result := FView;
end;

function TTemplateSource.KindName: string;
begin
  Result := 'Item Template';
end;

function TTemplateSource.Groups: TArray<TPersistent>;
begin
  Result := [Template];
end;

function TTemplateSource.GroupCaption(const AGroup: TPersistent): string;
const
  PresetNames: array[TCWSFMXListPreset] of string =
    ('text', 'text and detail', 'icon and text', 'contact', 'image and text', 'custom');
begin
  Result := Format('Item template (%s, %d px)', [PresetNames[Template.Preset], Template.ItemHeight]);
end;

function TTemplateSource.GroupObject(const AGroup: TPersistent): TPersistent;
begin
  if AGroup = Template then
    Result := Template
  else
    Result := nil;
end;

function TTemplateSource.Children(const AParent: TPersistent): TArray<TPersistent>;
var
  I: Integer;
begin
  Result := nil;
  if AParent <> Template then
    Exit;
  SetLength(Result, Template.Elements.Count);
  for I := 0 to Template.Elements.Count - 1 do
    Result[I] := Template.Elements[I];
end;

function TTemplateSource.ParentOf(const AItem: TPersistent): TPersistent;
begin
  if AItem is TCWSFMXListElement then
    Result := Template
  else
    Result := nil;
end;

function TTemplateSource.Caption(const AItem: TPersistent): string;
var
  E: TCWSFMXListElement;
begin
  E := TCWSFMXListElement(AItem);
  Result := E.Name;
  if Result = '' then
    Result := Format('(element %d)', [E.Index]);
end;

function TTemplateSource.Detail(const AItem: TPersistent): string;
var
  E: TCWSFMXListElement;
begin
  E := TCWSFMXListElement(AItem);
  Result := ElementKindNames[E.Kind];
  case E.Binding of
    lbNone: ;
    lbValue: Result := Result + ' = Values[' + E.ValueName + ']';
  else
    Result := Result + ' = ' + ElementBindingNames[E.Binding];
  end;
  Result := Result + Format('   %g, %g, %g x %g', [E.Left, E.Top, E.Width, E.Height]);
end;

function TTemplateSource.Glyph(const AItem: TPersistent; out AFont: string): string;
var
  E: TCWSFMXListElement;
begin
  E := TCWSFMXListElement(AItem);
  AFont := '';
  if (E.Kind in [lekIcon, lekButton]) and E.Icon.HasGlyph then
  begin
    AFont := E.Icon.FontFamily;
    Result := E.Icon.Glyph;
  end
  else
    Result := ElementKindGlyphs[E.Kind];
end;

function TTemplateSource.Kind(const AItem: TPersistent): TItemKind;
begin
  Result := ikItem;
end;

function TTemplateSource.IsHidden(const AItem: TPersistent): Boolean;
begin
  Result := not TCWSFMXListElement(AItem).Visible;
end;

function TTemplateSource.IsDisabled(const AItem: TPersistent): Boolean;
begin
  Result := False;
end;

function TTemplateSource.CanHaveChildren(const AItem: TPersistent): Boolean;
begin
  Result := False;
end;

function TTemplateSource.SupportsSeparators: Boolean;
begin
  Result := False;
end;

function TTemplateSource.ItemNoun: string;
begin
  Result := 'element';
end;

function TTemplateSource.ChildNoun: string;
begin
  Result := 'element';
end;

function TTemplateSource.CanMove(const AItem, AParent: TPersistent): Boolean;
begin
  Result := AParent = Template;
end;

function TTemplateSource.AddChoices: TArray<TAddChoice>;
const
  Hints: array[TCWSFMXListElementKind] of string = (
    'Add a text: the item Text, Detail or Values[ValueName], or a fixed Text',
    'Add an icon: the item Icon, or its own Icon (Glyph or SVG path)',
    'Add a picture of Images: the item ImageIndex, or its own ImageIndex',
    'Add a person picture: the item picture or the initials of its Text',
    'Add a rectangle or an ellipse in Color (or a color from Values)',
    'Add a subtle button with an icon or a caption (OnElementClick)');
var
  K: TCWSFMXListElementKind;
  Choice: TAddChoice;
begin
  Result := nil;
  for K := Low(TCWSFMXListElementKind) to High(TCWSFMXListElementKind) do
  begin
    Choice.Icon := ElementKindGlyphs[K];
    Choice.Text := UpperCase(Copy(ElementKindNames[K], 1, 1)) + Copy(ElementKindNames[K], 2, MaxInt);
    Choice.Hint := Hints[K];
    Result := Result + [Choice];
  end;
end;

function TTemplateSource.Add(const AKind: TItemKind; const AParent: TPersistent;
  const AIndex: Integer): TPersistent;
var
  E: TCWSFMXListElement;
  Kind: TCWSFMXListElementKind;
  Prefix, Name: string;
  N: Integer;
  W, H, CW, IH: Single;
begin
  Kind := TCWSFMXListElementKind(EnsureRange(AddChoice, Ord(Low(TCWSFMXListElementKind)),
    Ord(High(TCWSFMXListElementKind))));
  Prefix := ElementKindNames[Kind];
  Prefix := UpperCase(Copy(Prefix, 1, 1)) + Copy(Prefix, 2, MaxInt);
  N := 1;
  repeat
    Name := Prefix + IntToStr(N);
    Inc(N);
  until Template.Elements.Find(Name) = nil;
  CW := Template.DesignContentWidth;
  IH := Template.ItemHeight;
  // The size WinUI gives such a part of an item, vertically centered.
  case Kind of
    lekText: begin W := 120; H := 20; end;
    lekIcon: begin W := 16; H := 16; end;
    lekImage: begin W := Max(16, IH - 16); H := W; end;
    lekAvatar: begin W := 32; H := 32; end;
    lekShape: begin W := 24; H := 24; end;
  else
    begin W := 32; H := 32; end;   // button
  end;
  W := Min(W, CW);
  H := Min(H, IH);
  E := Template.Elements.Add(Kind, Name, 0, Round((IH - H) / 2), W, H);
  case Kind of
    lekIcon:
      E.Icon.Glyph := #$E734;   // FavoriteStar: visible until it gets its own icon
    lekButton:
      begin
        // At the right edge, as the commands of an item usually are.
        E.Anchor := laRight;
        E.Left := CW - W;
        E.Icon.Glyph := #$E712;   // More
      end;
  end;
  E.Index := Max(0, Min(AIndex, Template.Elements.Count - 1));
  Result := E;
end;

procedure TTemplateSource.Delete(const AItem: TPersistent);
begin
  AItem.Free;
end;

procedure TTemplateSource.Move(const AItem, AParent: TPersistent; const AIndex: Integer);
begin
  if AParent = Template then
    TCWSFMXListElement(AItem).Index := Max(0, Min(AIndex, Template.Elements.Count - 1));
end;

function TTemplateSource.GridExclude: TArray<string>;
begin
  Result := ['Elements'];
end;

function TTemplateSource.ExtraCommand(out AIcon, AText, AHint: string): Boolean;
begin
  Result := True;
  AIcon := #$E72C;   // Refresh
  AText := 'Apply preset';
  AHint := 'Replace the elements by the ones of the Preset chosen in the template properties';
end;

function TTemplateSource.RunExtraCommand: TPersistent;
var
  Preset: TCWSFMXListPreset;
begin
  Result := nil;
  Preset := Template.Preset;
  if Preset = lpCustom then
    Preset := lpText;
  Template.ApplyPreset(Preset);
  if Template.Elements.Count > 0 then
    Result := Template.Elements[0];
end;

function TTemplateSource.HasPreview: Boolean;
begin
  Result := True;
end;

function TTemplateSource.PreviewSize: TSize;
begin
  Result := TSize.Create(Max(1, Template.DesignWidth), Max(1, Template.ItemHeight));
end;

procedure TTemplateSource.RenderPreview(const ABitmap: Vcl.Graphics.TBitmap; const AZoom: Integer);
var
  Pic: FMX.Graphics.TBitmap;
  Data: FMX.Graphics.TBitmapData;
  Size: TSize;
  Y: Integer;
begin
  Size := PreviewSize;
  Pic := FMX.Graphics.TBitmap.Create(Size.cx * AZoom, Size.cy * AZoom);
  try
    if Pic.Canvas.BeginScene then
    try
      Pic.Canvas.Clear(FView.PreviewBackground);
      Pic.Canvas.SetMatrix(TMatrix.CreateScaling(AZoom, AZoom));
      FView.PaintPreviewItem(Pic.Canvas, ItemBounds, SampleItem, []);
    finally
      Pic.Canvas.EndScene;
    end;
    ABitmap.PixelFormat := pf32bit;
    ABitmap.SetSize(Pic.Width, Pic.Height);
    if Pic.Map(FMX.Graphics.TMapAccess.Read, Data) then
    try
      // Both are BGRA, top down; the background makes every pixel opaque.
      for Y := 0 to Pic.Height - 1 do
        System.Move(Data.GetScanline(Y)^, ABitmap.ScanLine[Y]^, Pic.Width * 4);
    finally
      Pic.Unmap(Data);
    end;
  finally
    Pic.Free;
  end;
end;

function TTemplateSource.PreviewRect(const AItem: TPersistent): TRect;
var
  R: TRectF;
begin
  if not (AItem is TCWSFMXListElement) then
    Exit(TRect.Empty);
  R := FView.ElementRectAt(TCWSFMXListElement(AItem), ItemBounds);
  Result := TRect.Create(Round(R.Left), Round(R.Top), Round(R.Right), Round(R.Bottom));
end;

procedure TTemplateSource.SetPreviewRect(const AItem: TPersistent; const ARect: TRect);
var
  E: TCWSFMXListElement;
  Cur: TRect;
begin
  if not (AItem is TCWSFMXListElement) then
    Exit;
  E := TCWSFMXListElement(AItem);
  { Every anchor places the element linearly in Left, Top, Width and Height
    (slope 1), so the change on the preview is the change of the bounds. }
  Cur := PreviewRect(E);
  E.SetBounds(E.Left + ARect.Left - Cur.Left, E.Top + ARect.Top - Cur.Top,
    Max(1, E.Width + ARect.Width - Cur.Width), Max(1, E.Height + ARect.Height - Cur.Height));
end;

function TTemplateSource.PreviewGuides: TArray<Integer>;
var
  R: TRectF;
begin
  R := FView.ContentRectAt(ItemBounds);
  Result := [Round(R.Left), Round(R.Right)];
end;

{ ===========================================================================
  Controls
  =========================================================================== }

{ TIconButton }

constructor TIconButton.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csCaptureMouse] - [csDoubleClicks];
  ShowHint := True;
end;

function TIconButton.IdealWidth: Integer;
begin
  Result := ScaleValue(32);
  if FText <> '' then
  begin
    Canvas.Font := Font;
    Result := ScaleValue(36) + Canvas.TextWidth(FText);
    if FIcon = '' then
      Result := ScaleValue(20) + Canvas.TextWidth(FText);
  end;
end;

procedure TIconButton.Paint;
var
  Colors: TDesignColors;
  R, IconBox, TextBox: TRect;
  Fore, Back: TColor;
begin
  Colors := DesignColors;
  R := ClientRect;
  Back := Colors.Panel;
  if Enabled and not FTab and (FDown or FChecked) then
    Back := BlendColor(Colors.Panel, Colors.Text, 0.14)
  else if Enabled and FHot then
    Back := BlendColor(Colors.Panel, Colors.Text, 0.08);
  Canvas.Brush.Color := Colors.Panel;
  Canvas.FillRect(R);
  if Back <> Colors.Panel then
  begin
    Canvas.Brush.Color := Back;
    Canvas.Pen.Color := Back;
    Canvas.RoundRect(R.Left, R.Top, R.Right, R.Bottom, ScaleValue(8), ScaleValue(8));
  end;
  if Enabled then
    Fore := Colors.PanelText
  else
    Fore := BlendColor(Colors.PanelText, Colors.Panel, 0.6);
  if FTab and not FChecked and Enabled then
    Fore := BlendColor(Colors.PanelText, Colors.Panel, 0.35);
  Canvas.Brush.Style := bsClear;
  if FIcon <> '' then
  begin
    if FText = '' then
      IconBox := R
    else
      IconBox := TRect.Create(R.Left + ScaleValue(8), R.Top, R.Left + ScaleValue(28), R.Bottom);
    Canvas.Font.Name := DesignIconFont;
    Canvas.Font.Height := -ScaleValue(14);
    Canvas.Font.Style := [];
    Canvas.Font.Color := Fore;
    DrawText(Canvas.Handle, PChar(FIcon), Length(FIcon), IconBox,
      DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  end;
  if FText <> '' then
  begin
    Canvas.Font := Font;
    Canvas.Font.Color := Fore;
    if FTab and FChecked then
      Canvas.Font.Style := [fsBold];
    if FIcon <> '' then
      TextBox := TRect.Create(R.Left + ScaleValue(30), R.Top, R.Right - ScaleValue(6), R.Bottom)
    else
      TextBox := TRect.Create(R.Left + ScaleValue(10), R.Top, R.Right - ScaleValue(10), R.Bottom);
    DrawText(Canvas.Handle, PChar(FText), Length(FText), TextBox,
      DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  end;
  if FTab and FChecked then
  begin
    Canvas.Brush.Style := bsSolid;
    Canvas.Brush.Color := Colors.Accent;
    Canvas.Pen.Color := Colors.Accent;
    Canvas.RoundRect(R.Left + ScaleValue(10), R.Bottom - ScaleValue(3), R.Right - ScaleValue(10), R.Bottom,
      ScaleValue(3), ScaleValue(3));
  end;
  Canvas.Brush.Style := bsSolid;
end;

procedure TIconButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if (Button = mbLeft) and Enabled then
  begin
    FDown := True;
    Invalidate;
  end;
end;

procedure TIconButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  WasDown: Boolean;
begin
  WasDown := FDown;
  FDown := False;
  Invalidate;
  inherited;
  { inherited fires Click when released over the button. }
  if not WasDown then
    Exit;
end;

procedure TIconButton.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  FHot := True;
  Invalidate;
end;

procedure TIconButton.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  FHot := False;
  FDown := False;
  Invalidate;
end;

procedure TIconButton.CMEnabledChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

{ TItemNode }

constructor TItemNode.Create(const ATree: TItemsTree; const AParent: TItemNode);
begin
  inherited Create;
  FTree := ATree;
  FParent := AParent;
  FChildren := TObjectList<TItemNode>.Create(True);
  FExpanded := True;
end;

destructor TItemNode.Destroy;
begin
  FTree.NodeRemoved(Self);
  FChildren.Free;
  inherited;
end;

function TItemNode.HasChildren: Boolean;
begin
  Result := FChildren.Count > 0;
end;

function TItemNode.GetLevel: Integer;
var
  P: TItemNode;
begin
  Result := 0;
  P := FParent;
  while P <> nil do
  begin
    Inc(Result);
    P := P.FParent;
  end;
end;

function TItemNode.GetSelected: Boolean;
begin
  Result := FTree.FSelected = Self;
end;

function TItemNode.GetNext: TItemNode;
var
  Node: TItemNode;
  Siblings: TObjectList<TItemNode>;
  I: Integer;
begin
  if FChildren.Count > 0 then
    Exit(FChildren[0]);
  Node := Self;
  while Node <> nil do
  begin
    if Node.FParent <> nil then
      Siblings := Node.FParent.FChildren
    else
      Siblings := FTree.FItems.FRoots;
    I := Siblings.IndexOf(Node);
    if I + 1 < Siblings.Count then
      Exit(Siblings[I + 1]);
    Node := Node.FParent;
  end;
  Result := nil;
end;

procedure TItemNode.SetText(const Value: string);
begin
  if FText = Value then
    Exit;
  FText := Value;
  FTree.InvalidateNode(Self);
end;

procedure TItemNode.SetExpanded(const Value: Boolean);
begin
  if FExpanded = Value then
    Exit;
  FExpanded := Value;
  FTree.NodesChanged;
end;

procedure TItemNode.MakeVisible;
var
  P: TItemNode;
  Row: Integer;
begin
  P := FParent;
  while P <> nil do
  begin
    if not P.FExpanded then
    begin
      P.FExpanded := True;
      FTree.NodesChanged;
    end;
    P := P.FParent;
  end;
  Row := FTree.RowOf(Self);
  if Row < 0 then
    Exit;
  if Row < FTree.FTop then
    FTree.SetTop(Row)
  else if Row >= FTree.FTop + FTree.PageRows then
    FTree.SetTop(Row - FTree.PageRows + 1);
end;

function TItemNode.DisplayRect(const ATextOnly: Boolean): TRect;
var
  Row: Integer;
begin
  Row := FTree.RowOf(Self);
  if Row < 0 then
    Exit(TRect.Empty);
  Result := TRect.Create(0, (Row - FTree.FTop) * FTree.FRowHeight, FTree.ClientWidth,
    (Row - FTree.FTop + 1) * FTree.FRowHeight);
end;

{ TItemNodes }

constructor TItemNodes.Create(const ATree: TItemsTree);
begin
  inherited Create;
  FTree := ATree;
  FRoots := TObjectList<TItemNode>.Create(True);
end;

destructor TItemNodes.Destroy;
begin
  Inc(FUpdateCount); // no rebuilds while the nodes go
  FRoots.Free;
  inherited;
end;

procedure TItemNodes.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TItemNodes.EndUpdate;
begin
  Dec(FUpdateCount);
  if FUpdateCount = 0 then
    FTree.NodesChanged;
end;

procedure TItemNodes.Clear;
begin
  BeginUpdate;
  try
    FTree.FSelected := nil; // silently, as the nodes go
    FTree.FHot := nil;
    FRoots.Clear;
  finally
    EndUpdate;
  end;
end;

function TItemNodes.GetFirstNode: TItemNode;
begin
  if FRoots.Count > 0 then
    Result := FRoots[0]
  else
    Result := nil;
end;

function TItemNodes.GetCount: Integer;
var
  Node: TItemNode;
begin
  Result := 0;
  Node := GetFirstNode;
  while Node <> nil do
  begin
    Inc(Result);
    Node := Node.GetNext;
  end;
end;

function TItemNodes.AddObject(const ASibling: TItemNode; const AText: string;
  const AData: Pointer): TItemNode;
begin
  Result := TItemNode.Create(FTree, nil);
  Result.FText := AText;
  Result.FData := AData;
  FRoots.Add(Result);
  FTree.NodesChanged;
end;

function TItemNodes.AddChildObject(const AParent: TItemNode; const AText: string;
  const AData: Pointer): TItemNode;
begin
  if AParent = nil then
    Exit(AddObject(nil, AText, AData));
  Result := TItemNode.Create(FTree, AParent);
  Result.FText := AText;
  Result.FData := AData;
  AParent.FChildren.Add(Result);
  FTree.NodesChanged;
end;

{ TItemsTree }

constructor TItemsTree.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csOpaque] - [csAcceptsControls];
  TabStop := True;
  FItems := TItemNodes.Create(Self);
  FRows := TList<TItemNode>.Create;
  FBuffer := TBitmap.Create;
  FBar := TDesignScrollBar.Create(Self);
  FBar.OnGetRange := BarRange;
  FBar.OnScroll := BarScroll;
  FRowHeight := 30;
  FIndent := 18;
end;

destructor TItemsTree.Destroy;
begin
  FreeAndNil(FBar);
  FOnChange := nil;
  FOnDrawNode := nil;
  FSelected := nil;
  FHot := nil;
  FreeAndNil(FItems);
  FRows.Free;
  FBuffer.Free;
  inherited;
end;

procedure TItemsTree.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  inherited;
  FRowHeight := MulDiv(FRowHeight, M, D);
end;

procedure TItemsTree.NodeRemoved(const ANode: TItemNode);
begin
  if FRows <> nil then
    FRows.Remove(ANode);
  if FHot = ANode then
    FHot := nil;
  if FSelected = ANode then
    FSelected := nil;
end;

procedure TItemsTree.NodesChanged;

  procedure AddRows(const AList: TObjectList<TItemNode>);
  var
    Node: TItemNode;
  begin
    for Node in AList do
    begin
      FRows.Add(Node);
      if Node.FExpanded then
        AddRows(Node.FChildren);
    end;
  end;

begin
  if (FItems = nil) or (FItems.FUpdateCount > 0) then
    Exit;
  FRows.Clear;
  AddRows(FItems.FRoots);
  if (FHot <> nil) and (FRows.IndexOf(FHot) < 0) then
    FHot := nil;
  SetTop(FTop);
  Invalidate;
end;

function TItemsTree.RowOf(const ANode: TItemNode): Integer;
begin
  Result := FRows.IndexOf(ANode);
end;

function TItemsTree.PageRows: Integer;
begin
  Result := Max(1, ClientHeight div Max(1, FRowHeight));
end;

function TItemsTree.MaxTop: Integer;
begin
  Result := Max(0, FRows.Count - PageRows);
end;

procedure TItemsTree.SetTop(Value: Integer);
begin
  Value := Max(0, Min(Value, MaxTop));
  if Value <> FTop then
  begin
    FTop := Value;
    Invalidate;
  end;
end;

procedure TItemsTree.Resize;
begin
  inherited;
  SetTop(FTop);
  { Thumb length and position follow the height: repaint all of it, not
    only the strip the resize uncovered. }
  Invalidate;
end;

function TItemsTree.GetNodeAt(X, Y: Integer): TItemNode;
var
  Row: Integer;
begin
  Result := nil;
  if (Y < 0) or (X < 0) or (X >= ClientWidth) then
    Exit;
  Row := FTop + Y div Max(1, FRowHeight);
  if (Row >= 0) and (Row < FRows.Count) then
    Result := FRows[Row];
end;

procedure TItemsTree.InvalidateNode(const ANode: TItemNode);
var
  R: TRect;
begin
  if (ANode = nil) or not HandleAllocated then
    Exit;
  R := ANode.DisplayRect(False);
  if not R.IsEmpty then
    InvalidateRect(Handle, R, False);
end;

procedure TItemsTree.SetSelected(const Value: TItemNode);
var
  Old: TItemNode;
begin
  if Value = FSelected then
    Exit;
  Old := FSelected;
  FSelected := Value;
  InvalidateNode(Old);
  InvalidateNode(FSelected);
  if Assigned(FOnChange) then
    FOnChange(Self, FSelected);
end;

{ --- Scroll bar ------------------------------------------------------------
  TDesignScrollBar (CWSFMX.WinUI.DesignScrollBar): the WinUI bar of the
  CWSFMX controls, shared with the property grid. Position = first row. }

procedure TItemsTree.BarRange(out APos, AMax, APage: Integer);
begin
  APos := FTop;
  AMax := MaxTop;
  APage := PageRows;
end;

procedure TItemsTree.BarScroll(APos: Integer);
begin
  SetTop(APos);
end;

procedure TItemsTree.Paint;
var
  C: TCanvas;
  Clip, R: TRect;
  Row, Last: Integer;
begin
  { Everything into the bitmap first, then one copy: no flicker. }
  if (FBuffer.Width <> ClientWidth) or (FBuffer.Height <> ClientHeight) then
    FBuffer.SetSize(Max(1, ClientWidth), Max(1, ClientHeight));
  Clip := Canvas.ClipRect;
  C := FBuffer.Canvas;
  C.Brush.Style := bsSolid;
  C.Brush.Color := Color;
  C.FillRect(Clip);
  Last := Min(FRows.Count - 1, FTop + PageRows);
  for Row := FTop to Last do
  begin
    R := TRect.Create(0, (Row - FTop) * FRowHeight, ClientWidth, (Row - FTop + 1) * FRowHeight);
    if not R.IntersectsWith(Clip) then
      Continue;
    C.Font := Font;
    C.Brush.Style := bsSolid;
    C.Brush.Color := Color;
    C.FillRect(R);
    if Assigned(FOnDrawNode) then
      FOnDrawNode(Self, C, FRows[Row], R, FRows[Row] = FHot);
  end;
  FBar.Paint(C);
  BitBlt(Canvas.Handle, Clip.Left, Clip.Top, Clip.Width, Clip.Height, C.Handle, Clip.Left, Clip.Top,
    SRCCOPY);
end;

procedure TItemsTree.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TItemsTree.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  Message.Result := DLGC_WANTARROWS;
end;

procedure TItemsTree.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Node: TItemNode;
begin
  if CanFocus and not Focused then
    SetFocus;
  if FBar.MouseDown(Button, X, Y) then
    Exit;
  Node := GetNodeAt(X, Y);
  if (Node <> nil) and (Button in [mbLeft, mbRight]) then
    Selected := Node;
  inherited;
end;

procedure TItemsTree.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  Node, Old: TItemNode;
begin
  inherited;
  if FBar.MouseMove(X, Y) or FBar.IsOver(X) then
    Node := nil
  else
    Node := GetNodeAt(X, Y);
  if Node <> FHot then
  begin
    Old := FHot;
    FHot := Node;
    InvalidateNode(Old);
    InvalidateNode(FHot);
  end;
end;

procedure TItemsTree.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if FBar.MouseUp then
    Exit;
  inherited;
end;

procedure TItemsTree.CMMouseLeave(var Message: TMessage);
var
  Old: TItemNode;
begin
  inherited;
  Old := FHot;
  FHot := nil;
  InvalidateNode(Old);
end;

procedure TItemsTree.DblClick;
begin
  inherited;
  if (FSelected <> nil) and FSelected.HasChildren then
    FSelected.Expanded := not FSelected.Expanded;
end;

function TItemsTree.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
begin
  Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
  if not Result then
  begin
    SetTop(FTop - Sign(WheelDelta) * 3);
    Result := True;
  end;
end;

procedure TItemsTree.KeyDown(var Key: Word; Shift: TShiftState);
var
  Row: Integer;
begin
  inherited; // OnKeyDown first: the editor takes its shortcuts
  if Key = 0 then
    Exit;
  Row := RowOf(FSelected);
  case Key of
    VK_UP:
      Row := Max(0, Row - 1);
    VK_DOWN:
      Row := Min(FRows.Count - 1, Row + 1);
    VK_PRIOR:
      Row := Max(0, Row - PageRows);
    VK_NEXT:
      Row := Min(FRows.Count - 1, Row + PageRows);
    VK_HOME:
      Row := 0;
    VK_END:
      Row := FRows.Count - 1;
    VK_LEFT, VK_SUBTRACT:
      if FSelected <> nil then
        if FSelected.HasChildren and FSelected.Expanded then
          FSelected.Expanded := False
        else if FSelected.Parent <> nil then
          Row := RowOf(FSelected.Parent);
    VK_RIGHT, VK_ADD:
      if (FSelected <> nil) and FSelected.HasChildren then
        if not FSelected.Expanded then
          FSelected.Expanded := True
        else
          Row := RowOf(FSelected.FChildren[0]);
  else
    Exit;
  end;
  Key := 0;
  if (Row >= 0) and (Row < FRows.Count) then
  begin
    Selected := FRows[Row];
    FRows[Row].MakeVisible;
  end;
end;

procedure TItemsTree.DoEnter;
begin
  inherited;
  InvalidateNode(FSelected);
end;

procedure TItemsTree.DoExit;
begin
  inherited;
  InvalidateNode(FSelected);
end;

{ ===========================================================================
  The window
  =========================================================================== }

{ TTemplatePreview }

constructor TTemplatePreview.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse] - [csDoubleClicks];
  TabStop := True;
  FPicture := Vcl.Graphics.TBitmap.Create;
  FBuffer := Vcl.Graphics.TBitmap.Create;
  FZoom := 1;
end;

destructor TTemplatePreview.Destroy;
begin
  FBuffer.Free;
  FPicture.Free;
  inherited;
end;

function TTemplatePreview.IdealHeight: Integer;
begin
  // Room for the zoom 2 and the margins.
  if FSource = nil then
    Result := ScaleValue(80)
  else
    Result := FSource.PreviewSize.cy * 2 + ScaleValue(32);
end;

procedure TTemplatePreview.Rebuild;
begin
  FValid := False;
  Invalidate;
end;

procedure TTemplatePreview.Resize;
begin
  inherited;
  Rebuild;
end;

procedure TTemplatePreview.Render;
var
  Size: TSize;
begin
  FValid := True;
  if FSource = nil then
    Exit;
  Size := FSource.PreviewSize;
  if (Size.cx <= 0) or (Size.cy <= 0) then
    Exit;
  // The largest whole zoom (1 to 3) that fits: whole pixels stay sharp.
  FZoom := Max(1, Min(3, Min((ClientWidth - ScaleValue(32)) div Size.cx,
    (ClientHeight - ScaleValue(16)) div Size.cy)));
  FSource.RenderPreview(FPicture, FZoom);
end;

function TTemplatePreview.Origin: TPoint;
begin
  Result := TPoint.Create(ScaleValue(16), Max(ScaleValue(8), (ClientHeight - FPicture.Height) div 2));
end;

function TTemplatePreview.ScreenRect(const ADesign: TRect): TRect;
var
  O: TPoint;
begin
  O := Origin;
  Result := TRect.Create(O.X + ADesign.Left * FZoom, O.Y + ADesign.Top * FZoom,
    O.X + ADesign.Right * FZoom, O.Y + ADesign.Bottom * FZoom);
end;

function TTemplatePreview.HandleRects(const R: TRect): TArray<TRect>;
var
  H, CX, CY: Integer;

  function Box(const X, Y: Integer): TRect;
  begin
    Result := TRect.Create(X - H, Y - H, X + H + 1, Y + H + 1);
  end;

begin
  // In the order of TDragMode from dmLeft on.
  H := ScaleValue(3);
  CX := (R.Left + R.Right) div 2;
  CY := (R.Top + R.Bottom) div 2;
  Result := [Box(R.Left, CY), Box(CX, R.Top), Box(R.Right, CY), Box(CX, R.Bottom),
    Box(R.Left, R.Top), Box(R.Right, R.Top), Box(R.Left, R.Bottom), Box(R.Right, R.Bottom)];
end;

function TTemplatePreview.ModeAt(const X, Y: Integer; out AItem: TPersistent): TDragMode;
var
  P: TPoint;
  R: TRect;
  Rects: TArray<TRect>;
  Items: TArray<TPersistent>;
  Group: TPersistent;
  I: Integer;
begin
  AItem := nil;
  Result := dmNone;
  if FSource = nil then
    Exit;
  P := TPoint.Create(X, Y);
  if FSelected <> nil then
  begin
    R := ScreenRect(FSource.PreviewRect(FSelected));
    Rects := HandleRects(R);
    for I := 0 to High(Rects) do
      if Rects[I].Contains(P) then
      begin
        AItem := FSelected;
        Exit(TDragMode(Ord(dmLeft) + I));
      end;
    R.Inflate(1, 1);
    if R.Contains(P) then
    begin
      AItem := FSelected;
      Exit(dmMove);
    end;
  end;
  // The topmost element: painted last.
  Items := nil;
  if Length(FSource.Groups) > 0 then
    for Group in FSource.Groups do
      Items := Items + FSource.Children(Group)
  else
    Items := FSource.Children(nil);
  for I := High(Items) downto 0 do
  begin
    R := ScreenRect(FSource.PreviewRect(Items[I]));
    if not R.IsEmpty then
    begin
      R.Inflate(1, 1);
      if R.Contains(P) then
      begin
        AItem := Items[I];
        Exit(dmMove);
      end;
    end;
  end;
end;

procedure TTemplatePreview.SetSelected(const Value: TPersistent);
begin
  if FSelected <> Value then
  begin
    FSelected := Value;
    FDrag := dmNone;
    Invalidate;
  end;
end;

procedure TTemplatePreview.Paint;
var
  Colors: TDesignColors;
  C: Vcl.Graphics.TCanvas;
  O: TPoint;
  R, H: TRect;
  X: Integer;
  Items: TArray<TPersistent>;
  Group, Item: TPersistent;
begin
  if not FValid then
    Render;
  Colors := DesignColors;
  if (FBuffer.Width <> ClientWidth) or (FBuffer.Height <> ClientHeight) then
    FBuffer.SetSize(Max(1, ClientWidth), Max(1, ClientHeight));
  C := FBuffer.Canvas;
  C.Brush.Style := bsSolid;
  C.Brush.Color := Colors.Window;
  C.FillRect(ClientRect);
  if (FSource <> nil) and (FPicture.Width > 0) then
  begin
    O := Origin;
    C.Draw(O.X, O.Y, FPicture);
    C.Brush.Style := bsClear;
    // The item.
    C.Pen.Style := psSolid;
    C.Pen.Width := 1;
    C.Pen.Color := Colors.Line;
    C.Rectangle(O.X - 1, O.Y - 1, O.X + FPicture.Width + 1, O.Y + FPicture.Height + 1);
    // The content area (padding of the template).
    C.Pen.Style := psDot;
    C.Pen.Color := BlendColor(Colors.Accent, Colors.Window, 0.5);
    for X in FSource.PreviewGuides do
    begin
      C.MoveTo(O.X + X * FZoom, O.Y);
      C.LineTo(O.X + X * FZoom, O.Y + FPicture.Height);
    end;
    // Every element.
    Items := nil;
    if Length(FSource.Groups) > 0 then
      for Group in FSource.Groups do
        Items := Items + FSource.Children(Group)
    else
      Items := FSource.Children(nil);
    C.Pen.Color := BlendColor(Colors.Text, Colors.Window, 0.55);
    for Item in Items do
      if Item <> FSelected then
      begin
        R := ScreenRect(FSource.PreviewRect(Item));
        if not R.IsEmpty then
          C.Rectangle(R.Left, R.Top, R.Right, R.Bottom);
      end;
    // The selected one with its handles.
    if FSelected <> nil then
    begin
      R := ScreenRect(FSource.PreviewRect(FSelected));
      C.Pen.Style := psSolid;
      C.Pen.Color := Colors.Accent;
      C.Rectangle(R.Left - 1, R.Top - 1, R.Right + 1, R.Bottom + 1);
      C.Brush.Style := bsSolid;
      C.Brush.Color := Colors.Window;
      for H in HandleRects(R) do
        C.Rectangle(H.Left, H.Top, H.Right, H.Bottom);
      if Focused then
      begin
        C.Brush.Color := Colors.Accent;
        for H in HandleRects(R) do
          C.FillRect(TRect.Create(H.Left + 1, H.Top + 1, H.Right - 1, H.Bottom - 1));
      end;
    end;
  end;
  Canvas.Draw(0, 0, FBuffer);
end;

procedure TTemplatePreview.ApplyRect(const ARect: TRect);
begin
  if (FSource = nil) or (FSelected = nil) or (FSource.PreviewRect(FSelected) = ARect) then
    Exit;
  FSource.SetPreviewRect(FSelected, ARect);
  FDragged := True;
  Rebuild;
  Update;
end;

procedure TTemplatePreview.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  Item: TPersistent;
  Mode: TDragMode;
begin
  inherited;
  if CanFocus then
    SetFocus;
  if Button <> mbLeft then
    Exit;
  Mode := ModeAt(X, Y, Item);
  if Item <> FSelected then
  begin
    FSelected := Item;
    Invalidate;
    if Assigned(FOnSelect) then
      FOnSelect(Self, Item);
  end;
  FDragged := False;
  if Item <> nil then
  begin
    FDrag := Mode;
    FDragStart := TPoint.Create(X, Y);
    FDragRect := FSource.PreviewRect(Item);
  end
  else
    FDrag := dmNone;
end;

procedure TTemplatePreview.MouseMove(Shift: TShiftState; X, Y: Integer);
const
  Cursors: array[TDragMode] of TCursor = (crDefault, crSizeAll, crSizeWE, crSizeNS, crSizeWE,
    crSizeNS, crSizeNWSE, crSizeNESW, crSizeNESW, crSizeNWSE);
var
  Item: TPersistent;
  DX, DY: Integer;
  R: TRect;
begin
  inherited;
  if FDrag = dmNone then
  begin
    Cursor := Cursors[ModeAt(X, Y, Item)];
    Exit;
  end;
  DX := Round((X - FDragStart.X) / FZoom);
  DY := Round((Y - FDragStart.Y) / FZoom);
  R := FDragRect;
  case FDrag of
    dmMove: R.Offset(DX, DY);
    dmLeft: R.Left := Min(R.Left + DX, R.Right - 1);
    dmTop: R.Top := Min(R.Top + DY, R.Bottom - 1);
    dmRight: R.Right := Max(R.Right + DX, R.Left + 1);
    dmBottom: R.Bottom := Max(R.Bottom + DY, R.Top + 1);
    dmTopLeft:
      begin
        R.Left := Min(R.Left + DX, R.Right - 1);
        R.Top := Min(R.Top + DY, R.Bottom - 1);
      end;
    dmTopRight:
      begin
        R.Right := Max(R.Right + DX, R.Left + 1);
        R.Top := Min(R.Top + DY, R.Bottom - 1);
      end;
    dmBottomLeft:
      begin
        R.Left := Min(R.Left + DX, R.Right - 1);
        R.Bottom := Max(R.Bottom + DY, R.Top + 1);
      end;
    dmBottomRight:
      begin
        R.Right := Max(R.Right + DX, R.Left + 1);
        R.Bottom := Max(R.Bottom + DY, R.Top + 1);
      end;
  end;
  ApplyRect(R);
end;

procedure TTemplatePreview.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  FDrag := dmNone;
  if FDragged then
  begin
    FDragged := False;
    if Assigned(FOnChanged) then
      FOnChanged(Self);
  end;
end;

procedure TTemplatePreview.KeyDown(var Key: Word; Shift: TShiftState);
var
  R: TRect;
  DX, DY: Integer;
begin
  inherited;
  if (FSelected = nil) or (FSource = nil) then
    Exit;
  DX := 0;
  DY := 0;
  case Key of
    VK_LEFT: DX := -1;
    VK_RIGHT: DX := 1;
    VK_UP: DY := -1;
    VK_DOWN: DY := 1;
  else
    Exit;
  end;
  Key := 0;
  R := FSource.PreviewRect(FSelected);
  if ssShift in Shift then
  begin
    R.Right := Max(R.Left + 1, R.Right + DX);
    R.Bottom := Max(R.Top + 1, R.Bottom + DY);
  end
  else
    R.Offset(DX, DY);
  FDragged := False;
  ApplyRect(R);
  if FDragged then
  begin
    FDragged := False;
    if Assigned(FOnChanged) then
      FOnChanged(Self);
  end;
end;

procedure TTemplatePreview.DoEnter;
begin
  inherited;
  Invalidate;
end;

procedure TTemplatePreview.DoExit;
begin
  inherited;
  Invalidate;
end;

procedure TTemplatePreview.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TTemplatePreview.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  Message.Result := DLGC_WANTARROWS;
end;

constructor TCWSItemsEditor.CreateEditor(const ASource: TItemsSource; const ADesigner: IDesigner);
begin
  CreateNew(nil);
  FSource := ASource;
  FRootKey := Pointer(ASource.Root);
  FDesigner := ADesigner;
  FButtons := TList<TIconButton>.Create;
  FIconFont := IconFontName;
  FThemeNotifier := -1;
  Build;
  RegisterDesignNotification(Self);
  FThemeNotifier := TDesignThemeNotifier.Register(Self, ThemeChanged);
end;

destructor TCWSItemsEditor.Destroy;
begin
  { The tree deletes its nodes while it is destroyed and may report a
    selection change: nothing of the editor may run then. }
  FClosing := True;
  if FTree <> nil then
  begin
    FTree.OnChange := nil;
    FTree.OnDrawNode := nil;
    FTree.OnMouseDown := nil;
    FTree.OnKeyDown := nil;
  end;
  if FGrid <> nil then
    FGrid.OnRowChange := nil;
  UnregisterDesignNotification(Self);
  UnregisterThemeNotifier(FThemeNotifier);
  if OpenEditors <> nil then
    OpenEditors.Remove(FRootKey);
  if FGrid <> nil then
    FGrid.Clear;
  FButtons.Free;
  FSource.Free;
  inherited;
end;

function TCWSItemsEditor.S(const AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, CurrentPPI, 96);
end;

function TCWSItemsEditor.AddButton(const AIcon, AText, AHint: string;
  const AOnClick: TNotifyEvent): TIconButton;
begin
  Result := TIconButton.Create(Self);
  Result.Parent := FToolBar;
  Result.Icon := AIcon;
  Result.Text := AText;
  Result.Hint := AHint;
  Result.OnClick := AOnClick;
  FButtons.Add(Result);
end;

procedure TCWSItemsEditor.AddGap;
begin
  FButtons.Add(nil);
end;

procedure TCWSItemsEditor.LayoutToolBar;
var
  B: TIconButton;
  X, W: Integer;
begin
  X := S(8);
  for B in FButtons do
  begin
    if B = nil then
    begin
      Inc(X, S(12));
      Continue;
    end;
    if not B.Visible then
      Continue;
    W := B.IdealWidth;
    B.SetBounds(X, S(8), W, S(32));
    Inc(X, W + S(2));
  end;
end;

function AnArticle(const ANoun: string): string;
begin
  if (ANoun <> '') and CharInSet(ANoun[1], ['a', 'e', 'i', 'o', 'u']) then
    Result := 'an ' + ANoun
  else
    Result := 'a ' + ANoun;
end;

procedure TCWSItemsEditor.Build;
var
  Choices: TArray<TAddChoice>;
  I: Integer;
  Title, Noun, ChildNoun, ExtraIcon, ExtraText, ExtraHint: string;
begin
  Title := FSource.Root.Name;
  Caption := Title + ' - ' + FSource.KindName;
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu, biMaximize];
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  KeyPreview := True;
  { Above the IDE like its own design windows, never lost behind it. }
  if Application.MainForm <> nil then
  begin
    PopupMode := pmExplicit;
    PopupParent := Application.MainForm;
  end;
  if LastBounds.IsEmpty then
  begin
    Position := poScreenCenter;
    ClientWidth := S(860);
    ClientHeight := S(560);
  end
  else
  begin
    Position := poDesigned;
    BoundsRect := LastBounds;
  end;
  Constraints.MinWidth := S(560);
  Constraints.MinHeight := S(360);
  OnClose := FormClose;
  OnResize := FormResize;

  { Tool bar }
  FToolBar := TPanel.Create(Self);
  FToolBar.Parent := Self;
  FToolBar.Align := alTop;
  FToolBar.Height := S(48);
  FToolBar.BevelOuter := bvNone;
  FToolBar.ParentBackground := False;
  Noun := FSource.ItemNoun;
  ChildNoun := FSource.ChildNoun;
  FAddItem := AddButton(IconAdd, UpperCase(Copy(Noun, 1, 1)) + Copy(Noun, 2, MaxInt),
    'Add ' + AnArticle(Noun) + ' after the selected one (Ins)', AddItemClick);
  FAddChild := AddButton(IconSubItem, UpperCase(Copy(ChildNoun, 1, 1)) + Copy(ChildNoun, 2, MaxInt),
    'Add ' + AnArticle(ChildNoun) + ' to the selected ' + Noun + ' (Ctrl+Ins)', AddChildClick);
  { Sources with kinds of items: one add button per kind. }
  Choices := FSource.AddChoices;
  if Length(Choices) > 0 then
  begin
    FAddItem.Visible := False;
    FAddChild.Visible := False;
    for I := 0 to High(Choices) do
      AddButton(Choices[I].Icon, Choices[I].Text, Choices[I].Hint, AddChoiceClick).Tag := I;
  end;
  FAddSeparator := AddButton(IconSeparator, 'Separator', 'Add a separator after the selected item',
    AddSeparatorClick);
  FAddSeparator.Visible := FSource.SupportsSeparators;
  FAddHeader := AddButton(IconHeader, 'Header', 'Add a section header after the selected item',
    AddHeaderClick);
  FAddHeader.Visible := FSource.SupportsHeaders;
  if FSource.ExtraCommand(ExtraIcon, ExtraText, ExtraHint) then
    FExtra := AddButton(ExtraIcon, ExtraText, ExtraHint, ExtraClick);
  AddGap;
  FDelete := AddButton(IconDelete, '', 'Delete the selected item (Del)', DeleteClick);
  AddGap;
  FUp := AddButton(IconUp, '', 'Move up (Ctrl+Up)', UpClick);
  FDown := AddButton(IconDown, '', 'Move down (Ctrl+Down)', DownClick);
  FOutdent := AddButton(IconOutdent, '', 'Move out of the parent item (Ctrl+Left)', OutdentClick);
  FIndent := AddButton(IconIndent, '', 'Make it a sub item of the item above (Ctrl+Right)', IndentClick);

  { Preview of the source (item template designer) under the tool bar. }
  if FSource.HasPreview then
  begin
    FPreviewPane := TPanel.Create(Self);
    FPreviewPane.Parent := Self;
    FPreviewPane.Align := alTop;
    FPreviewPane.Top := FToolBar.Top + FToolBar.Height;
    FPreviewPane.BevelOuter := bvNone;
    FPreviewPane.ParentBackground := False;
    FPreviewPane.Padding.SetBounds(S(8), 0, S(8), S(8));
    FPreview := TTemplatePreview.Create(Self);
    FPreview.Parent := FPreviewPane;
    FPreview.Align := alClient;
    FPreview.Source := FSource;
    FPreview.OnSelect := PreviewSelect;
    FPreview.OnChanged := PreviewChanged;
    FPreviewPane.Height := FPreview.IdealHeight + S(8);
    if LastBounds.IsEmpty then
      ClientHeight := ClientHeight + FPreviewPane.Height;
  end;

  { Left: the tree }
  FLeftPane := TPanel.Create(Self);
  FLeftPane.Parent := Self;
  FLeftPane.Align := alLeft;
  FLeftPane.Width := S(330);
  FLeftPane.BevelOuter := bvNone;
  FLeftPane.ParentBackground := False;
  FLeftPane.Padding.SetBounds(S(8), 0, 0, S(8));

  FTree := TItemsTree.Create(Self);
  FTree.Parent := FLeftPane;
  FTree.Align := alClient;
  FTree.Indent := S(18);
  FTree.OnChange := TreeChange;
  FTree.OnKeyDown := TreeKeyDown;
  FTree.OnMouseDown := TreeMouseDown;
  FTree.OnDrawNode := TreeDrawNode;

  FSplitter := TSplitter.Create(Self);
  FSplitter.Parent := Self;
  FSplitter.Align := alLeft;
  FSplitter.Left := FLeftPane.Width + 1;
  FSplitter.Width := S(6);
  FSplitter.MinSize := S(200);
  FSplitter.Beveled := False;

  { Right: tabs, grid, description }
  FRightPane := TPanel.Create(Self);
  FRightPane.Parent := Self;
  FRightPane.Align := alClient;
  FRightPane.BevelOuter := bvNone;
  FRightPane.ParentBackground := False;
  FRightPane.Padding.SetBounds(0, 0, S(8), S(8));

  FTabBar := TPanel.Create(Self);
  FTabBar.Parent := FRightPane;
  FTabBar.Align := alTop;
  FTabBar.Height := S(36);
  FTabBar.BevelOuter := bvNone;
  FTabBar.ParentBackground := False;
  FTabProps := TIconButton.Create(Self);
  FTabProps.Parent := FTabBar;
  FTabProps.Tab := True;
  FTabProps.Text := 'Properties';
  FTabProps.Checked := True;
  FTabProps.OnClick := TabClick;
  FTabProps.SetBounds(0, S(2), FTabProps.IdealWidth, S(32));
  FTabEvents := TIconButton.Create(Self);
  FTabEvents.Parent := FTabBar;
  FTabEvents.Tab := True;
  FTabEvents.Text := 'Events';
  FTabEvents.OnClick := TabClick;
  FTabEvents.SetBounds(FTabProps.Width + S(4), S(2), FTabEvents.IdealWidth, S(32));

  FInfo := TPanel.Create(Self);
  FInfo.Parent := FRightPane;
  FInfo.Align := alBottom;
  FInfo.Height := S(46);
  FInfo.BevelOuter := bvNone;
  FInfo.ParentBackground := False;
  FInfoName := TLabel.Create(Self);
  FInfoName.Parent := FInfo;
  FInfoName.SetBounds(S(10), S(6), S(400), S(16));
  FInfoName.Font.Style := [fsBold];
  FInfoName.Anchors := [akLeft, akTop, akRight];
  FInfoType := TLabel.Create(Self);
  FInfoType.Parent := FInfo;
  FInfoType.SetBounds(S(10), S(24), S(400), S(16));
  FInfoType.Anchors := [akLeft, akTop, akRight];

  FGrid := TCWSPropertyGrid.Create(Self);
  FGrid.Parent := FRightPane;
  FGrid.Align := alClient;
  FGrid.DefaultRowHeight := S(26);
  FGrid.OnRowChange := GridRowChange;
  FGrid.OnMethodEdited := GridMethodEdited;

  LayoutToolBar;
  ApplyDesignTheme(Self);
  ApplyColors;
end;

procedure TCWSItemsEditor.ApplyColors;
var
  Colors: TDesignColors;
begin
  Colors := DesignColors;
  Color := Colors.Panel;
  FToolBar.Color := Colors.Panel;
  FLeftPane.Color := Colors.Panel;
  FRightPane.Color := Colors.Panel;
  FTabBar.Color := Colors.Panel;
  FInfo.Color := Colors.Panel;
  if FPreviewPane <> nil then
  begin
    FPreviewPane.Color := Colors.Panel;
    FPreview.Invalidate;
  end;
  FTree.Color := Colors.Window;
  FTree.Font.Color := Colors.Text;
  FGrid.Color := Colors.Window;
  FGrid.Font.Color := Colors.Text;
  FInfoName.Font.Color := Colors.PanelText;
  FInfoType.Font.Color := BlendColor(Colors.PanelText, Colors.Panel, 0.4);
  Invalidate;
  FTree.Invalidate;
  FGrid.Invalidate;
end;

procedure TCWSItemsEditor.ThemeChanged(Sender: TObject);
begin
  ApplyDesignTheme(Self);
  ApplyColors;
end;

procedure TCWSItemsEditor.FormResize(Sender: TObject);
begin
  if FLeftPane <> nil then
    FLeftPane.Width := Min(FLeftPane.Width, ClientWidth - S(260));
end;

procedure TCWSItemsEditor.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  FGrid.ApplyEdit;
  if WindowState = wsNormal then
    LastBounds := BoundsRect;
  Action := caFree;
end;

{ --- Tree ----------------------------------------------------------------- }

/// <summary>The icon of an item that may have a vector one (nil when none).</summary>
function ItemIconOf(const AObject: TPersistent): TCWSFMXIcon;
begin
  if AObject is TCWSFMXMenuItem then
    Result := TCWSFMXMenuItem(AObject).Icon
  else if AObject is TCWSFMXNavItem then
    Result := TCWSFMXNavItem(AObject).Icon
  else if AObject is TCWSFMXTableCellButton then
    Result := TCWSFMXTableCellButton(AObject).Icon
  else
    Result := nil;
end;

function TCWSItemsEditor.NodeText(const AObject: TPersistent): string;
var
  Font: string;
  Icon: TCWSFMXIcon;
begin
  { Everything the custom draw shows: a node whose text changes repaints
    alone, so a refresh never has to repaint the whole tree. }
  if FSource.IsGroup(AObject) then
    Exit(FSource.GroupCaption(AObject));
  Result := FSource.Caption(AObject) + #9 + FSource.Glyph(AObject, Font) + #9 + Font + #9 +
    FSource.Detail(AObject) + #9 + BoolToStr(FSource.IsHidden(AObject)) +
    BoolToStr(FSource.IsDisabled(AObject)) + IntToStr(Ord(FSource.Kind(AObject)));
  // The vector icon is drawn too, so a new path repaints the node.
  Icon := ItemIconOf(AObject);
  if Icon <> nil then
    Result := Result + #9 + Icon.PathData + Icon.ViewBox;
end;

procedure TCWSItemsEditor.UpdateNodeTexts;
var
  Node: TItemNode;
  Text: string;
begin
  Node := FTree.Items.GetFirstNode;
  while Node <> nil do
  begin
    Text := NodeText(TPersistent(Node.Data));
    if Node.Text <> Text then
      Node.Text := Text;
    Node := Node.GetNext;
  end;
end;

procedure TCWSItemsEditor.FillNodes(const AParent: TItemNode; const AObject: TPersistent);
var
  Child: TPersistent;
  Node: TItemNode;
begin
  for Child in FSource.Children(AObject) do
  begin
    Node := FTree.Items.AddChildObject(AParent, NodeText(Child), Child);
    FillNodes(Node, Child);
  end;
end;

procedure TCWSItemsEditor.FillTree(const ASelect: TPersistent);
var
  Group: TPersistent;
  Node: TItemNode;
  Collapsed: TList<TPersistent>;
  N: TItemNode;
begin
  Collapsed := TList<TPersistent>.Create;
  FLoading := True;
  FTree.Items.BeginUpdate;
  try
    N := FTree.Items.GetFirstNode;
    while N <> nil do
    begin
      if N.HasChildren and not N.Expanded then
        Collapsed.Add(TPersistent(N.Data));
      N := N.GetNext;
    end;
    FTree.Items.Clear;
    if Length(FSource.Groups) > 0 then
      for Group in FSource.Groups do
      begin
        Node := FTree.Items.AddObject(nil, NodeText(Group), Group);
        FillNodes(Node, Group);
      end
    else
      FillNodes(nil, nil);
    N := FTree.Items.GetFirstNode;
    while N <> nil do
    begin
      if N.HasChildren then
        N.Expanded := not Collapsed.Contains(TPersistent(N.Data));
      N := N.GetNext;
    end;
    Node := NodeOf(ASelect);
    if (Node = nil) and (FTree.Items.Count > 0) then
      Node := FTree.Items.GetFirstNode;
    if Node <> nil then
    begin
      N := Node.Parent;
      while N <> nil do
      begin
        N.Expanded := True;
        N := N.Parent;
      end;
    end;
    FTree.Selected := Node;
  finally
    FTree.Items.EndUpdate;
    FLoading := False;
    Collapsed.Free;
  end;
  if FTree.Selected <> nil then
    FTree.Selected.MakeVisible;
  { No ShowSelected here: a refresh after a change made elsewhere must not
    rebuild the grid nor move the selection of the designer. }
end;

function TCWSItemsEditor.NodeOf(const AObject: TPersistent): TItemNode;
begin
  Result := nil;
  if AObject = nil then
    Exit;
  Result := FTree.Items.GetFirstNode;
  while (Result <> nil) and (Result.Data <> AObject) do
    Result := Result.GetNext;
end;

function TCWSItemsEditor.SelectedObject: TPersistent;
begin
  if FTree.Selected <> nil then
    Result := TPersistent(FTree.Selected.Data)
  else
    Result := nil;
end;

function TCWSItemsEditor.SelectedItem: TPersistent;
begin
  Result := SelectedObject;
  if (Result <> nil) and FSource.IsGroup(Result) then
    Result := nil;
end;

procedure TCWSItemsEditor.SelectObject(const AObject: TPersistent);
var
  Node: TItemNode;
begin
  Node := NodeOf(AObject);
  if Node <> nil then
  begin
    FTree.Selected := Node;
    Node.MakeVisible;
  end;
end;

procedure TCWSItemsEditor.ShowGrid;
var
  Item: TPersistent;
begin
  Item := GridTarget;
  if Item = nil then
  begin
    FGrid.Clear;
    if SelectedObject <> nil then
      FGrid.EmptyText := FSource.GroupCaption(SelectedObject) + ': add items with the buttons above.'
    else
      FGrid.EmptyText := 'No items yet: add one with the buttons above.';
    FGrid.Invalidate;
  end
  else if FEvents then
    FGrid.SetObjects([Item], FDesigner, tkMethods, FSource.GridExclude)
  else
    FGrid.SetObjects([Item], FDesigner, tkProperties, FSource.GridExclude);
  UpdateInfo;
end;

procedure TCWSItemsEditor.ShowSelected;
begin
  { The Object Inspector does not follow: the items are edited here. }
  ShowGrid;
  UpdateButtons;
  if FPreview <> nil then
    FPreview.Selected := SelectedItem;
end;

procedure TCWSItemsEditor.UpdateButtons;
var
  Item, Parent: TPersistent;
  Index: Integer;
  List: TArray<TPersistent>;
begin
  Item := SelectedItem;
  Index := -1;
  List := nil;
  Parent := nil;
  if Item <> nil then
  begin
    Parent := FSource.ParentOf(Item);
    List := FSource.Children(Parent);
    Index := FSource.IndexOf(Item);
  end;
  FAddChild.Enabled := (Item <> nil) and FSource.CanHaveChildren(Item);
  FDelete.Enabled := Item <> nil;
  FUp.Enabled := Index > 0;
  FDown.Enabled := (Index >= 0) and (Index < High(List));
  FOutdent.Enabled := (Parent <> nil) and not FSource.IsGroup(Parent) and
    FSource.CanMove(Item, FSource.ParentOf(Parent));
  FIndent.Enabled := (Index > 0) and FSource.CanHaveChildren(List[Index - 1]) and
    FSource.CanMove(Item, List[Index - 1]);
end;

procedure TCWSItemsEditor.UpdateInfo;
var
  Row: TPropRow;
  T: PTypeInfo;
begin
  Row := FGrid.SelectedRow;
  if Row = nil then
  begin
    if SelectedItem <> nil then
    begin
      FInfoName.Caption := FSource.Caption(SelectedItem);
      FInfoType.Caption := SelectedItem.ClassName;
    end
    else
    begin
      FInfoName.Caption := '';
      FInfoType.Caption := '';
    end;
    Exit;
  end;
  FInfoName.Caption := Row.Name;
  T := nil;
  try
    T := Row.Prop.GetPropType;
  except
  end;
  if T <> nil then
    FInfoType.Caption := string(T^.Name)
  else
    FInfoType.Caption := '';
end;

function TCWSItemsEditor.GridTarget: TPersistent;
begin
  { The selected item, or the object of a selected group (the item template
    of a list view). }
  Result := SelectedItem;
  if (Result = nil) and (SelectedObject <> nil) then
    Result := FSource.GroupObject(SelectedObject);
end;

procedure TCWSItemsEditor.PreviewSelect(Sender: TObject; const AItem: TPersistent);
begin
  FGrid.ApplyEdit;
  if AItem <> nil then
    SelectObject(AItem)
  else if Length(FSource.Groups) > 0 then
    SelectObject(FSource.Groups[0]);
end;

procedure TCWSItemsEditor.PreviewChanged(Sender: TObject);
begin
  { The designer marks the form changed and sends ItemsModified: the tree,
    the grid values and the preview follow in WMRefreshItems. }
  if FDesigner <> nil then
    FDesigner.Modified;
end;

procedure TCWSItemsEditor.GridMethodEdited(Sender: TObject);
begin
  { As the Object Inspector: the code editor takes over, the editor goes. }
  PostMessage(Handle, WM_CLOSE, 0, 0);
end;

procedure TCWSItemsEditor.GridRowChange(Sender: TObject);
begin
  UpdateInfo;
end;

procedure TCWSItemsEditor.TreeChange(Sender: TObject; Node: TItemNode);
begin
  if FLoading or FClosing then
    Exit;
  FGrid.ApplyEdit;
  ShowSelected;
end;

function TCWSItemsEditor.ChevronRect(const ANode: TItemNode): TRect;
var
  R: TRect;
begin
  R := ANode.DisplayRect(False);
  Result := TRect.Create(R.Left + S(4) + ANode.Level * S(18), R.Top,
    R.Left + S(4) + ANode.Level * S(18) + S(18), R.Bottom);
end;

procedure TCWSItemsEditor.TreeMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  Node: TItemNode;
begin
  if ssDouble in Shift then
    Exit; // the double click itself toggles (TItemsTree.DblClick)
  Node := FTree.GetNodeAt(X, Y);
  if (Node <> nil) and Node.HasChildren and PtInRect(ChevronRect(Node), Point(X, Y)) then
    Node.Expanded := not Node.Expanded;
end;

procedure TCWSItemsEditor.TreeDrawNode(Sender: TObject; ACanvas: TCanvas; Node: TItemNode;
  const ARect: TRect; AHot: Boolean);
var
  Colors: TDesignColors;
  C: TCanvas;
  R, Box, TextBox: TRect;
  Obj: TPersistent;
  Text, Glyph, GlyphFont, Detail: string;
  Back, Fore: TColor;
  Selected: Boolean;
  Kind: TItemKind;
  X, Y: Integer;
  Icon: TCWSFMXIcon;
  IconBox: TRect;
  Space: TRectF;
  AccentInk: TColor;
begin
  if FClosing or (Node.Data = nil) then
    Exit;
  Colors := DesignColors;
  C := ACanvas;
  R := ARect;
  Obj := TPersistent(Node.Data);
  Selected := Node.Selected;

  Back := Colors.Window;
  if Selected then
  begin
    if FTree.Focused then
      Back := BlendColor(Colors.Window, Colors.Accent, 0.22)
    else
      Back := Colors.SelectedInactive;
  end
  else if AHot then
    Back := Colors.Hover;
  C.Brush.Color := Colors.Window;
  C.FillRect(R);
  Box := R;
  InflateRect(Box, -S(2), -S(1));
  if Back <> Colors.Window then
  begin
    C.Brush.Color := Back;
    C.Pen.Color := Back;
    C.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, S(6), S(6));
  end;
  if Selected then
  begin
    C.Brush.Color := Colors.Accent;
    C.Pen.Color := Colors.Accent;
    C.RoundRect(Box.Left, Box.Top + S(7), Box.Left + S(3), Box.Bottom - S(7), S(3), S(3));
  end;
  C.Brush.Style := bsClear;

  { Chevron }
  if Node.HasChildren then
  begin
    C.Font.Name := DesignIconFont;
    C.Font.Height := -S(9);
    C.Font.Style := [];
    C.Font.Color := Colors.SubtleText;
    if Node.Expanded then
      Text := IconChevronDown
    else
      Text := IconChevronRight;
    Box := ChevronRect(Node);
    DrawText(C.Handle, PChar(Text), 1, Box, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  end;
  X := ChevronRect(Node).Right + S(2);

  if FSource.IsGroup(Obj) then
  begin
    C.Font := FTree.Font;
    C.Font.Style := [fsBold];
    C.Font.Color := Colors.Text;
    Text := UpperCase(Node.Text);
    TextBox := TRect.Create(X, R.Top, R.Right - S(8), R.Bottom);
    DrawText(C.Handle, PChar(Text), -1, TextBox, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    C.Brush.Style := bsSolid;
    Exit;
  end;

  Kind := FSource.Kind(Obj);
  if Kind = ikSeparator then
  begin
    Y := (R.Top + R.Bottom) div 2;
    C.Pen.Color := BlendColor(Colors.Window, Colors.Text, 0.35);
    C.MoveTo(X + S(4), Y);
    C.LineTo(R.Right - S(16), Y);
    C.Brush.Style := bsSolid;
    Exit;
  end;

  Fore := Colors.Text;
  if FSource.IsDisabled(Obj) or FSource.IsHidden(Obj) then
    Fore := Colors.SubtleText;

  { Glyph column, in the font of the item. }
  Glyph := FSource.Glyph(Obj, GlyphFont);
  if GlyphFont = '' then
    GlyphFont := FIconFont;
  Box := TRect.Create(X, R.Top, X + S(24), R.Bottom);
  if (Kind = ikItem) and (Glyph <> '') then
  begin
    C.Font.Name := GlyphFont;
    C.Font.Height := -S(16);
    C.Font.Style := [];
    C.Font.Color := Fore;
    DrawText(C.Handle, PChar(Glyph), Length(Glyph), Box, DT_CENTER or DT_VCENTER or DT_SINGLELINE or
      DT_NOPREFIX);
    // The accent layer of a two-tone icon on the same cell.
    Icon := ItemIconOf(Obj);
    if (Icon <> nil) and (Icon.Glyph = Glyph) and Icon.HasAccentGlyph then
    begin
      if Fore = Colors.Text then
        C.Font.Color := Colors.Accent;
      DrawText(C.Handle, PChar(Icon.AccentGlyph), Length(Icon.AccentGlyph), Box,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    end;
  end
  else if Kind = ikItem then
  begin
    // A vector icon (Icon.Path), drawn like the glyph: 16 px in the text color.
    Icon := ItemIconOf(Obj);
    if (Icon <> nil) and Icon.HasPath then
    begin
      IconBox := TRect.Create(Box.Left + (Box.Width - S(16)) div 2, Box.Top + (Box.Height - S(16)) div 2,
        Box.Left + (Box.Width - S(16)) div 2 + S(16), Box.Top + (Box.Height - S(16)) div 2 + S(16));
      Space := Icon.ViewBoxRect;
      if Icon.HasAccentPath and ((Space.Width <= 0) or (Space.Height <= 0)) then
        Space := TRectF.Union(Icon.Path.GetBounds, Icon.AccentPath.GetBounds);
      DrawIconPathGdi(C.Handle, Icon.Path, Space, IconBox, Fore);
      if Icon.HasAccentPath then
      begin
        AccentInk := Fore;
        if Fore = Colors.Text then
          AccentInk := Colors.Accent;
        DrawIconPathGdi(C.Handle, Icon.AccentPath, Space, IconBox, AccentInk);
      end;
    end;
  end;
  X := Box.Right + S(8);

  C.Font := FTree.Font;
  C.Font.Color := Fore;
  if Kind = ikHeader then
  begin
    C.Font.Style := [fsBold];
    C.Font.Color := Colors.SubtleText;
  end;
  Text := FSource.Caption(Obj);
  Detail := FSource.Detail(Obj);
  if FSource.IsHidden(Obj) then
    Detail := Trim(Detail + '   hidden');
  if FSource.IsDisabled(Obj) then
    Detail := Trim(Detail + '   disabled');
  TextBox := TRect.Create(X, R.Top, R.Right - S(10), R.Bottom);
  if Detail <> '' then
  begin
    C.Font.Style := [];
    TextBox.Right := TextBox.Right - C.TextWidth(Detail) - S(12);
    if Kind = ikHeader then
      C.Font.Style := [fsBold];
  end;
  DrawText(C.Handle, PChar(Text), -1, TextBox, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or
    DT_END_ELLIPSIS);
  if Detail <> '' then
  begin
    C.Font.Style := [];
    C.Font.Color := Colors.SubtleText;
    TextBox := TRect.Create(TextBox.Right + S(12), R.Top, R.Right - S(10), R.Bottom);
    DrawText(C.Handle, PChar(Detail), -1, TextBox, DT_RIGHT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  end;
  C.Brush.Style := bsSolid;
end;

procedure TCWSItemsEditor.TreeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  case Key of
    VK_INSERT:
      if ssCtrl in Shift then
        AddChildClick(nil)
      else
        AddItemClick(nil);
    VK_DELETE:
      DeleteClick(nil);
    VK_UP:
      if ssCtrl in Shift then
        UpClick(nil)
      else
        Exit;
    VK_DOWN:
      if ssCtrl in Shift then
        DownClick(nil)
      else
        Exit;
    VK_LEFT:
      if ssCtrl in Shift then
        OutdentClick(nil)
      else
        Exit;
    VK_RIGHT:
      if ssCtrl in Shift then
        IndentClick(nil)
      else
        Exit;
  else
    Exit;
  end;
  Key := 0;
end;

{ --- Commands ------------------------------------------------------------- }

procedure TCWSItemsEditor.ItemsChanged(const ASelect: TPersistent);
begin
  if FDesigner <> nil then
    FDesigner.Modified;
  FillTree(ASelect);
  ShowSelected;
end;

procedure TCWSItemsEditor.AddKind(const AKind: TItemKind; const AsChild: Boolean);
var
  Sel, Parent, Item: TPersistent;
  Index: Integer;
begin
  FGrid.ApplyEdit;
  Sel := SelectedObject;
  if AsChild then
  begin
    if (SelectedItem = nil) or not FSource.CanHaveChildren(SelectedItem) then
      Exit;
    Parent := SelectedItem;
    Index := Length(FSource.Children(Parent));
  end
  else if (Sel <> nil) and FSource.IsGroup(Sel) then
  begin
    Parent := Sel;
    Index := Length(FSource.Children(Parent));
  end
  else if (Sel <> nil) and FSource.AddPlace(Sel, Parent, Index) then
  begin
    // Parent and Index come from the source (a column after the column of a selected button).
  end
  else if Sel <> nil then
  begin
    Parent := FSource.ParentOf(Sel);
    Index := FSource.IndexOf(Sel) + 1;
  end
  else
  begin
    if Length(FSource.Groups) > 0 then
      Parent := FSource.Groups[0]
    else
      Parent := nil;
    Index := Length(FSource.Children(Parent));
  end;
  FGrid.Clear;
  Item := FSource.Add(AKind, Parent, Index);
  ItemsChanged(Item);
end;

procedure TCWSItemsEditor.AddChoiceClick(Sender: TObject);
begin
  FSource.AddChoice := TComponent(Sender).Tag;
  AddKind(ikItem, False);
end;

procedure TCWSItemsEditor.AddItemClick(Sender: TObject);
begin
  AddKind(ikItem, False);
end;

procedure TCWSItemsEditor.AddChildClick(Sender: TObject);
begin
  AddKind(ikItem, True);
end;

procedure TCWSItemsEditor.AddSeparatorClick(Sender: TObject);
begin
  AddKind(ikSeparator, False);
end;

procedure TCWSItemsEditor.AddHeaderClick(Sender: TObject);
begin
  if FSource.SupportsHeaders then
    AddKind(ikHeader, False);
end;

procedure TCWSItemsEditor.ExtraClick(Sender: TObject);
var
  Item: TPersistent;
begin
  FGrid.ApplyEdit;
  FGrid.Clear;
  Item := FSource.RunExtraCommand;
  if Item = nil then
    Item := SelectedObject;
  ItemsChanged(Item);
end;

function TCWSItemsEditor.DesignerSelects(const AItem: TPersistent): Boolean;
var
  List: IDesignerSelections;
  I: Integer;
begin
  Result := False;
  if FDesigner = nil then
    Exit;
  List := CreateSelectionList;
  FDesigner.GetSelections(List);
  for I := 0 to List.Count - 1 do
    if List[I] = AItem then
      Exit(True);
end;

procedure TCWSItemsEditor.DeleteClick(Sender: TObject);
var
  Item, Next, Parent: TPersistent;
  List: TArray<TPersistent>;
  Index: Integer;
begin
  Item := SelectedItem;
  if Item = nil then
    Exit;
  Parent := FSource.ParentOf(Item);
  List := FSource.Children(Parent);
  Index := FSource.IndexOf(Item);
  if Index + 1 < Length(List) then
    Next := List[Index + 1]
  else if Index > 0 then
    Next := List[Index - 1]
  else
    Next := Parent;
  { Nothing may point at the item when it goes: the grid, the Object Inspector. }
  FGrid.Clear;
  if DesignerSelects(Item) then
  begin
    FSyncing := True;
    try
      FDesigner.SelectComponent(FSource.Root);
    finally
      FSyncing := False;
    end;
  end;
  FSource.Delete(Item);
  ItemsChanged(Next);
end;

procedure TCWSItemsEditor.UpClick(Sender: TObject);
var
  Item: TPersistent;
  Index: Integer;
begin
  Item := SelectedItem;
  if Item = nil then
    Exit;
  Index := FSource.IndexOf(Item);
  if Index <= 0 then
    Exit;
  FGrid.ApplyEdit;
  FSource.Move(Item, FSource.ParentOf(Item), Index - 1);
  ItemsChanged(Item);
end;

procedure TCWSItemsEditor.DownClick(Sender: TObject);
var
  Item: TPersistent;
  Index: Integer;
begin
  Item := SelectedItem;
  if Item = nil then
    Exit;
  Index := FSource.IndexOf(Item);
  if (Index < 0) or (Index >= High(FSource.Children(FSource.ParentOf(Item)))) then
    Exit;
  FGrid.ApplyEdit;
  FSource.Move(Item, FSource.ParentOf(Item), Index + 1);
  ItemsChanged(Item);
end;

procedure TCWSItemsEditor.OutdentClick(Sender: TObject);
var
  Item, Parent: TPersistent;
begin
  Item := SelectedItem;
  if Item = nil then
    Exit;
  Parent := FSource.ParentOf(Item);
  if (Parent = nil) or FSource.IsGroup(Parent) or not FSource.CanMove(Item, FSource.ParentOf(Parent)) then
    Exit;
  FGrid.ApplyEdit;
  FSource.Move(Item, FSource.ParentOf(Parent), FSource.IndexOf(Parent) + 1);
  ItemsChanged(Item);
end;

procedure TCWSItemsEditor.IndentClick(Sender: TObject);
var
  Item, Prev: TPersistent;
  Index: Integer;
  List: TArray<TPersistent>;
begin
  Item := SelectedItem;
  if Item = nil then
    Exit;
  List := FSource.Children(FSource.ParentOf(Item));
  Index := FSource.IndexOf(Item);
  if Index <= 0 then
    Exit;
  Prev := List[Index - 1];
  if not FSource.CanHaveChildren(Prev) or FSource.IsAncestor(Item, Prev) or
    not FSource.CanMove(Item, Prev) then
    Exit;
  FGrid.ApplyEdit;
  FSource.Move(Item, Prev, Length(FSource.Children(Prev)));
  ItemsChanged(Item);
end;

procedure TCWSItemsEditor.TabClick(Sender: TObject);
begin
  FGrid.ApplyEdit;
  FEvents := Sender = FTabEvents;
  FTabProps.Checked := not FEvents;
  FTabEvents.Checked := FEvents;
  FTabProps.Invalidate;
  FTabEvents.Invalidate;
  ShowGrid;
end;

{ --- Designer notifications ----------------------------------------------- }

procedure TCWSItemsEditor.PostRefresh;
begin
  if FRefreshPosted or FClosing or not HandleAllocated then
    Exit;
  FRefreshPosted := True;
  PostMessage(Handle, WM_REFRESHITEMS, 0, 0);
end;

procedure TCWSItemsEditor.CloseLater;
begin
  if FClosing then
    Exit;
  FClosing := True;
  FGrid.Clear;
  FLoading := True;
  try
    FTree.Items.Clear; // its nodes point at items that are going
  finally
    FLoading := False;
  end;
  if HandleAllocated then
    PostMessage(Handle, WM_CLOSEEDITOR, 0, 0);
end;

procedure TCWSItemsEditor.WMRefreshItems(var Message: TMessage);
var
  Item: TPersistent;
begin
  FRefreshPosted := False;
  if FClosing then
    Exit;
  { Same items in the same places: only the captions and glyphs may differ. }
  if StructureMatches then
    UpdateNodeTexts
  else
    FillTree(SelectedObject);
  UpdateButtons;
  { The grid keeps its row, its open sub properties and its editor while it
    still shows the selected item; an item gone elsewhere (Object Inspector,
    undo) takes it away. Never SelectComponent here: the change may come from
    the form designer itself. }
  Item := GridTarget;
  if (Item <> nil) and (Length(FGrid.Objects) = 1) and FGrid.Shows(Item) then
    FGrid.RefreshValues
  else
    ShowGrid;
  if FPreview <> nil then
  begin
    FPreviewPane.Height := FPreview.IdealHeight + S(8);
    FPreview.Selected := SelectedItem;
    FPreview.Rebuild;
  end;
end;

function TCWSItemsEditor.StructureMatches: Boolean;
var
  Node: TItemNode;
  Expected: TList<TPersistent>;
  Levels: TList<Integer>;
  Group: TPersistent;
  I: Integer;

  procedure Collect(const AObject: TPersistent; const ALevel: Integer);
  var
    Child: TPersistent;
  begin
    for Child in FSource.Children(AObject) do
    begin
      Expected.Add(Child);
      Levels.Add(ALevel);
      Collect(Child, ALevel + 1);
    end;
  end;

begin
  Expected := TList<TPersistent>.Create;
  Levels := TList<Integer>.Create;
  try
    if Length(FSource.Groups) > 0 then
      for Group in FSource.Groups do
      begin
        Expected.Add(Group);
        Levels.Add(0);
        Collect(Group, 1);
      end
    else
      Collect(nil, 0);
    Result := FTree.Items.Count = Expected.Count;
    if not Result then
      Exit;
    Node := FTree.Items.GetFirstNode;
    for I := 0 to Expected.Count - 1 do
    begin
      if (Node = nil) or (Node.Data <> Expected[I]) or (Node.Level <> Levels[I]) then
        Exit(False);
      Node := Node.GetNext;
    end;
  finally
    Levels.Free;
    Expected.Free;
  end;
end;

procedure TCWSItemsEditor.WMCloseEditor(var Message: TMessage);
begin
  Release;
end;

procedure TCWSItemsEditor.ItemDeleted(const ADesigner: IDesigner; AItem: TPersistent);
begin
  if FClosing then
    Exit;
  if (FPreview <> nil) and (FPreview.Selected = AItem) then
    FPreview.Selected := nil;
  if AItem = FSource.Root then
  begin
    CloseLater;
    Exit;
  end;
  if FGrid.Shows(AItem) then
    FGrid.Clear;
  if NodeOf(AItem) <> nil then
  begin
    { The node must not be drawn any more: its object is going. }
    FLoading := True;
    try
      NodeOf(AItem).Data := nil;
      FTree.Items.Clear;
    finally
      FLoading := False;
    end;
    PostRefresh;
  end;
end;

procedure TCWSItemsEditor.ItemInserted(const ADesigner: IDesigner; AItem: TPersistent);
begin
  if (ADesigner = FDesigner) and not FClosing then
    PostRefresh;
end;

procedure TCWSItemsEditor.ItemsModified(const ADesigner: IDesigner);
begin
  if (ADesigner = FDesigner) and not FClosing then
    PostRefresh;
end;

procedure TCWSItemsEditor.SelectionChanged(const ADesigner: IDesigner;
  const ASelection: IDesignerSelections);
var
  Node: TItemNode;
begin
  if (ADesigner <> FDesigner) or FSyncing or FClosing or (ASelection = nil) or
    (ASelection.Count <> 1) then
    Exit;
  Node := NodeOf(ASelection[0]);
  if (Node <> nil) and (Node <> FTree.Selected) then
  begin
    FSyncing := True;
    try
      FTree.Selected := Node;
      Node.MakeVisible;
    finally
      FSyncing := False;
    end;
  end;
end;

procedure TCWSItemsEditor.DesignerOpened(const ADesigner: IDesigner; AResurrecting: Boolean);
begin
end;

procedure TCWSItemsEditor.DesignerClosed(const ADesigner: IDesigner; AGoingDormant: Boolean);
begin
  if ADesigner = FDesigner then
    CloseLater;
end;

{ ===========================================================================
  Entry points
  =========================================================================== }

procedure OpenEditor(const ARoot: TComponent; const ASource: TItemsSource; const ADesigner: IDesigner;
  const ASelect: TPersistent);
var
  Editor: TCWSItemsEditor;
begin
  if OpenEditors = nil then
    OpenEditors := TDictionary<Pointer, TCWSItemsEditor>.Create;
  if OpenEditors.TryGetValue(Pointer(ARoot), Editor) and not Editor.FClosing then
  begin
    ASource.Free;
    if ASelect <> nil then
      Editor.SelectObject(ASelect);
    Editor.Show;
    Editor.BringToFront;
    Exit;
  end;
  RegisterThemedForm(TCWSItemsEditor);
  Editor := TCWSItemsEditor.CreateEditor(ASource, ADesigner);
  OpenEditors.AddOrSetValue(Pointer(ARoot), Editor);
  Editor.FillTree(ASelect);
  Editor.ShowSelected;
  Editor.Show;
end;

procedure EditPopupMenuItems(const AMenu: TPopupMenu; const ADesigner: IDesigner;
  const ASelect: TPersistent);
begin
  OpenEditor(AMenu, TMenuSource.Create(AMenu, ADesigner), ADesigner, ASelect);
end;

procedure EditNavigationViewItems(const AView: TCWSFMXNavigationView; const ADesigner: IDesigner;
  const ASelect: TPersistent);
begin
  OpenEditor(AView, TNavSource.Create(AView, ADesigner), ADesigner, ASelect);
end;

procedure EditTableViewColumns(const ATable: TCWSFMXCustomTableView; const ADesigner: IDesigner;
  const ASelect: TPersistent);
begin
  OpenEditor(ATable, TTableSource.Create(ATable, ADesigner), ADesigner, ASelect);
end;

procedure EditSplitButtonGridItems(const AButton: TCWSFMXSplitButton; const ADesigner: IDesigner;
  const ASelect: TPersistent);
begin
  OpenEditor(AButton, TGridSource.Create(AButton, ADesigner), ADesigner, ASelect);
end;

procedure EditProgressSections(const AProgress: TCWSFMXSectionProgress; const ADesigner: IDesigner;
  const ASelect: TPersistent);
begin
  OpenEditor(AProgress, TSectionSource.Create(AProgress, ADesigner), ADesigner, ASelect);
end;

procedure EditListViewTemplate(const AView: TCWSFMXListView; const ADesigner: IDesigner;
  const ASelect: TPersistent);
begin
  OpenEditor(AView, TTemplateSource.Create(AView, ADesigner), ADesigner, ASelect);
end;

procedure CloseAllEditors;
var
  Editors: TArray<TCWSItemsEditor>;
  Editor: TCWSItemsEditor;
begin
  if OpenEditors = nil then
    Exit;
  Editors := OpenEditors.Values.ToArray;
  for Editor in Editors do
    Editor.Free;
  FreeAndNil(OpenEditors);
end;

initialization

finalization
  { The package is unloaded: no window of its code may stay. }
  CloseAllEditors;

end.
