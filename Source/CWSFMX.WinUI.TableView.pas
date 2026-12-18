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

unit CWSFMX.WinUI.TableView;

{ TCWSFMXTableView - the WinUI 3 TableView (Microsoft.UI.Xaml.Controls.Tabular,
  shown by WinUI Gallery 3.0 as an experimental control) for FMX (no styles,
  no Skia).

  A table of rows and developer-defined columns: a header row that stays at
  the top and scrolls sideways with the cells, selection of one row or of
  several (SelectionMode) marked by the accent pill, or of cells
  (SelectionUnit), sorting by a click on a column header (ascending,
  descending, back to the source order), column resizing by dragging the
  right edge of a header, frozen leading columns, three densities, grid lines,
  row banding and a text for the empty table. Only the rows in view are
  painted, so a table of many thousands of rows scrolls as fast as one of ten;
  with VirtualMode they need not be in memory either.

  TCWSFMXCustomTableView holds everything except the data: a descendant tells
  it how many rows there are and what text a cell shows. TCWSFMXTableView
  keeps its own rows (the Rows strings, one line per row, cells separated by
  Delimiter, or Cells[] / AddRow in code); TCWSFMXDBTableView
  (CWSFMX.WinUI.DBTableView) shows a TDataSet through a TDataSource.

  USAGE

  Drop the table from the CWStudio_Grids palette page, add columns in the
  Columns editor and rows in Rows ("1;Item 1;Alpha;25" per line), or in code:

    Table := TCWSFMXTableView.Create(Self);
    Table.Parent := Self;
    Table.SetBounds(16, 16, 480, 280);
    Table.Columns.Add('ID', 80).CanSort := False;
    Table.Columns.Add('Name', 220);
    Table.AddRow(['1', 'Item 1']);
    Table.AddRow(['2', 'Item 2']);

  VirtualMode: the application keeps the rows, the table asks for the cells
  in view (the job of IItemsRangeInfo and ISupportIncrementalLoading in WinUI):

    Table.VirtualMode := True;
    Table.RowCount := 1000000;
    Table.OnGetCellText := TableGetCellText;      // AText, or ALoaded := False
    Table.OnRangeNeeded := TableRangeNeeded;      // load AFirst..ALast

  - OnGetCellText gives the text of a cell; loaded texts are cached (64 pages
    of 100 rows), so a repaint does not ask again. A cell with ALoaded False
    shows a grey bar, is not cached, cannot be edited and fires no cell events;
    its row can be selected.
  - OnRangeNeeded names the visible rows and one viewport on each side when
    they change. It never runs inside a paint or a property setter. Load the
    rows, then call InvalidateRows(AFirst, ALast).
  - OnLoadMore asks for rows behind the last one while HasMoreItems is True.
  - InvalidateRows forgets rows, RefreshData all of them. As everything else
    in the table they are for the UI thread only: a thread that loads rows
    calls them through TThread.Queue.
  - Sorting: a header click changes SortColumn / SortDirection and fires
    OnSorted; the application sorts its data there, then the table asks for
    the rows in view again. SelectedIndex stays, as only the application knows
    where the row went. Source and display rows are the same; OnCompare is not
    used. Set CanUserSortColumns False for data that cannot be sorted.
  - Editing writes through OnSetCellText, between OnCellValueChanging and
    OnCellValueChanged; without it no cell can be edited.
  - Rows are kept but not shown, AddRow and DeleteRow raise, Clear sets
    RowCount to 0, Cells reads OnGetCellText and writes OnSetCellText.

  Cells: OnGetCellStyle colors a cell (fill, text color, font style,
  alignment), OnDrawCell draws it (ADefaultDrawing / DefaultDrawCell, as in
  TDBGrid), OnCellClick reports a click on a cell or on a part of it
  (AElement: the buttons, stars ... of the column Kind; CellElementRects lays
  them out for painting and the hit test alike). GetHitInfo tells what is
  under a point.

  Keyboard: Up / Down / Page Up / Page Down / Home / End move the current row
  (and select it), Left / Right scroll sideways, Space selects the current
  row, Tab leaves the table.

  Editing (ReadOnly False): the text of a tckText cell is edited in a WinUI
  TextBox over the cell. A double click, a click on the current cell, F2 or
  typing opens it; Enter commits, Esc cancels, Tab / Shift+Tab commit and
  edit the next / previous editable cell, Up / Down commit and move the row,
  a click elsewhere, a sort or scrolling the cell out of view commits. The
  value goes through OnCellValueChanging (veto), the data (Cells, or Edit /
  Field.Text / Post) and OnCellValueChanged. EditCell, BeginEdit and EndEdit
  do the same in code.

  PIXELS (measured at 100 % scaling against WinUI Gallery 3.0.4, the TableView
  samples, dark and light theme)

  - Row and header height: 30 px Compact, 40 px Standard, 48 px Comfortable
    (the header has the height of a row), plus a 1 px line under every row
    while horizontal grid lines show. The header has no line of its own.
  - Outer border: 1 px DividerStrokeDefault, corner radius 4 (ControlCornerRadius);
    rows are transparent unless RowColor is set.
  - Header fill: SubtleFillSecondary; header text SemiBold 14 px TextFillPrimary,
    cell text Regular 14 px TextFillPrimary, both vertically centred, the ink
    starting 9 px after the left edge of the column.
  - Horizontal grid line: DividerStrokeDefault. Vertical grid line and the
    header separators: the last pixel of every column, black (light) or white
    (dark) at 16 % over what is under it (Gallery 68 over 32 dark, 204 over
    243 light; 79 over the header 45, 196 over 234).
  - Selected row: SubtleFillSecondary with the selection pill of
    SystemAccentColor, 3 x 16 px, 2 px from the inner left edge, vertically
    centred (12 px from the top of a Standard row).
  - Row banding: the odd rows (second, fourth ...) SubtleFillSecondary.

  Not measured (Gallery would have to be driven with the mouse): the pointer-
  over and pressed fills (the ListView tokens are used: SubtleFillSecondary /
  SubtleFillTertiary, selected SubtleFillTertiary while hovered; HoverColor
  replaces the pointer-over fill, pressed is HoverColor 20 % darker or lighter) and the sort
  indicator (drawn with the Up / Down glyphs of the icon font, 12 px, at the
  trailing edge of the header).

  Deviations from WinUI: the keyboard moves a current row, not a current
  cell, and the focus rectangle is drawn around that row (the current column
  is only remembered for editing). Grouping and filtering are not part of
  this control yet. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.Generics.Collections, System.ImageList,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.TextLayout, FMX.ImgList,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.ScrollBox, CWSFMX.WinUI.Icon,
  CWSFMX.WinUI.Virtualization
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.ListPopup.Win{$ENDIF};

const
  { Row (and header) height of each density, without the grid line. }
  WinUITableRowHeightCompact = 30;
  WinUITableRowHeightStandard = 40;
  WinUITableRowHeightComfortable = 48;
  WinUITableBorderWidth = 1;
  WinUITableGridLineWidth = 1;
  WinUITableCornerRadius = WinUIControlCornerRadius;
  { Left edge of the text in a cell (the origin of the text layout; the ink of
    most glyphs starts one pixel later). }
  WinUITableCellPaddingX = 8;
  { Right padding of a cell: text stops this far before the next column. }
  WinUITableCellPaddingRight = 12;
  { Opacity of the vertical grid lines and the header separators. }
  WinUITableVerticalLineOpacity = 0.16;
  { The selection pill (TabularSurfaceSelectionIndicatorBrush). }
  { tsuCell: the accent over a selected cell; the block gets a 1 px edge of it. }
  WinUITableSelectedCellOpacity = 0.3;
  WinUITableSelectionPillWidth = 3;
  WinUITableSelectionPillHeight = 16;
  WinUITableSelectionPillLeft = 2;
  WinUITableSelectionPillRadius = 1.5;
  { Sort indicator: glyph size and the box it sits in at the trailing edge. }
  WinUITableSortGlyphSize = 12;
  WinUITableSortBoxWidth = 16;
  WinUITableSortBoxMargin = 4;
  WinUITableSortGlyphUp = #$E74A;
  WinUITableSortGlyphDown = #$E74B;
  { Width of the resize gripper around the right edge of a header cell. }
  WinUITableGripperWidth = 8;
  { Column widths (TableViewColumn defaults). }
  WinUITableColumnDefaultWidth = 120;
  WinUITableColumnMinWidth = 20;
  { tckProgress (ProgressBar_themeresources.xaml of microsoft-ui-xaml): the
    3 px indicator (ProgressBarMinHeight, ProgressBarCornerRadius 1.5) over the
    1 px track (ProgressBarTrackHeight, ProgressBarTrackCornerRadius 0.5). }
  WinUITableProgressHeight = 3;
  WinUITableProgressTrackHeight = 1;
  WinUITableProgressRadius = 1.5;
  WinUITableProgressTrackRadius = 0.5;
  { tckRating (RatingControl): RatingControlFontSizeForRendering 32 drawn at
    half size, RatingControlItemSpacing 8, glyphs E735 (set) / E734 (unset). }
  WinUITableRatingStarSize = 16;
  WinUITableRatingSpacing = 8;
  WinUITableRatingMax = 5;
  WinUITableRatingLimit = 20;
  WinUITableRatingGlyphSet = #$E735;
  WinUITableRatingGlyphUnset = #$E734;
  { tckAvatar (PersonPicture): initials 42 % of the circle, SemiBold; the
    glyph E77B without initials; a 1 px CardStrokeColorDefault edge. }
  WinUITableAvatarSize = 32;
  WinUITableAvatarInitialsScale = 0.42;
  WinUITableAvatarGlyph = #$E77B;
  { Gap between a bar / circle and its text (WinUI control + label spacing). }
  WinUITableKindTextGap = 8;
  { Space above and below an avatar or a picture of automatic size. }
  WinUITableImageMargin = 4;
  { tckButtons: Button metrics (ButtonPadding 11,5,11,6, ControlCornerRadius 4,
    icon to text 8) with the 16 px FontIcon of a command; the buttons are
    32 px high (ControlHeight), lower in a compact row, 4 px apart. }
  WinUITableButtonHeight = 32;
  WinUITableButtonMargin = 4;
  WinUITableButtonPaddingX = 11;
  WinUITableButtonIconSize = 16;
  WinUITableButtonIconGap = 8;
  WinUITableButtonSpacing = 4;
  WinUITableButtonRadius = 4;
  { The bar of a cell whose data is not loaded yet (VirtualMode). }
  WinUITablePlaceholderHeight = 12;
  WinUITablePlaceholderRadius = 4;
  { Design time size of a new table: the BasicTable sample of WinUI Gallery. }
  WinUITableDefaultWidth = 480;
  WinUITableDefaultHeight = 280;

type
  TCWSFMXCustomTableView = class;
  TCWSFMXTableColumn = class;

  /// <summary>Row height of the table (TableViewDensity).</summary>
  TCWSFMXTableDensity = (tdCompact, tdStandard, tdComfortable);

  /// <summary>Which grid lines the body shows (GridLinesVisibility). The
  /// header separators always show.</summary>
  TCWSFMXTableGridLines = (tglAll, tglHorizontal, tglNone, tglVertical);

  /// <summary>Row selection (TableViewSelectionMode).</summary>
  /// <remarks>tsmExtended selects several rows: a click selects one row, Ctrl
  /// toggles a row, Shift selects a range, a drag selects the rows it passes,
  /// Ctrl+A selects all.</remarks>
  TCWSFMXTableSelectionMode = (tsmNone, tsmSingle, tsmExtended);

  /// <summary>What a click selects. tsuRow: the whole row (default).
  /// tsuCell: cells.</summary>
  /// <remarks>With tsuCell, tsmSingle selects one cell and tsmExtended a block:
  /// a drag, Shift + click or Shift + arrows; Ctrl+A selects all. Where a
  /// header does not sort (CanUserSortColumns or CanSort off), a click on it
  /// selects the column (Ctrl adds or removes one, Shift selects a range).
  /// Ctrl+C copies the cells, see SelectionText.</remarks>
  TCWSFMXTableSelectionUnit = (tsuRow, tsuCell);

  TCWSFMXTableSortDirection = (tsdNone, tsdAscending, tsdDescending);

  /// <summary>Order of the sort directions a header click goes through; the
  /// third click always restores the source order (SortCycle).</summary>
  TCWSFMXTableSortCycle = (tscAscendingFirst, tscDescendingFirst);

  /// <summary>What the cells of a column show.
  /// tckText: the display text.
  /// tckProgress: a WinUI ProgressBar of the cell value between MinValue and
  /// MaxValue (ShowText adds the percentage).
  /// tckRating: the stars of a WinUI RatingControl, the cell value of MaxRating
  /// (fractions fill a star partly).
  /// tckAvatar: a WinUI PersonPicture with the initials of the cell text
  /// (ShowText adds the name; OnGetCellImage gives a photo).
  /// tckImage: a picture of Images, the cell value being its index, or the
  /// bitmap of OnGetCellImage.
  /// tckButtons: the Buttons of the column in every row (OnGetCellButton
  /// hides, disables or changes one per row); a click fires the OnClick of the
  /// button, OnCellButtonClick and OnCellClick (AElement = button index).
  /// tckLookup: the text of the cell; with editing on a click opens the
  /// ComboBox list of Items (or OnGetLookupItems, or the list of a DB lookup
  /// field) and the chosen item is written to the cell.
  /// tckText (in a text box over the cell), tckRating and tckLookup can be
  /// edited when ReadOnly of the table and of the column are False (the table
  /// starts read-only).
  /// An empty value (or a NULL field) draws nothing.</summary>
  TCWSFMXTableCellKind = (tckText, tckProgress, tckRating, tckAvatar, tckImage, tckButtons, tckLookup);

  /// <summary>Part of the table under a point (GetHitInfo).</summary>
  TCWSFMXTableHitArea = (thaNone, thaHeader, thaGripper, thaCell, thaBody);

  /// <summary>Result of GetHitInfo. Column is the index in Columns,
  /// VisibleColumn the position among the visible columns, Element the part
  /// of the cell (-1 = the cell itself, 0.. = a button, a star ... of the
  /// column kind), CellRect the cell in local coordinates.</summary>
  TCWSFMXTableHitInfo = record
    Area: TCWSFMXTableHitArea;
    Column: Integer;
    VisibleColumn: Integer;
    Row: Integer;
    Element: Integer;
    CellRect: TRectF;
  end;

  /// <summary>State of a cell for OnGetCellStyle / OnDrawCell.
  /// tcsRowHot: the pointer is over the row; tcsHot: over this cell;
  /// tcsPressed: the cell is pressed; tcsCurrent: the keyboard row (the
  /// keyboard cell with SelectionUnit = tsuCell, where tcsSelected too is
  /// about this cell);
  /// tcsAlternate: a banded (odd) row while AlternatingRows is on.</summary>
  TCWSFMXTableCellState = (tcsSelected, tcsCurrent, tcsRowHot, tcsHot, tcsPressed, tcsFocused,
    tcsDisabled, tcsAlternate);
  TCWSFMXTableCellStates = set of TCWSFMXTableCellState;

  /// <summary>Look of one cell. Fill: Null = the row background only;
  /// TextColor: Null = the theme text color (a disabled table always uses
  /// the disabled color); FontStyle: fsBold, fsItalic, fsUnderline, fsStrikeOut;
  /// Alignment: the text, and the bar, avatar or picture of the cell (the
  /// stars, being parts the pointer can press later, follow Column.Alignment);
  /// Color: the bar, the filled stars or the avatar circle (starts as
  /// Column.Color; Null = the WinUI color).</summary>
  TCWSFMXTableCellStyle = record
    Fill: TAlphaColor;
    TextColor: TAlphaColor;
    FontStyle: TFontStyles;
    Alignment: TTextAlign;
    Color: TAlphaColor;
  end;

  /// <summary>Look of a cell button: tbsSubtle (SubtleButtonStyle, the default:
  /// no fill until the pointer is over it), tbsStandard (ControlFillColorDefault
  /// with a flat ControlStrokeColorDefault edge), tbsAccent (AccentButtonStyle).</summary>
  TCWSFMXTableButtonStyle = (tbsSubtle, tbsStandard, tbsAccent);

  TCWSFMXTableCellButton = class;

  /// <summary>A click on a cell button; Sender is the table, ARow the display row.</summary>
  TCWSFMXTableButtonClickEvent = procedure(Sender: TObject; const AButton: TCWSFMXTableCellButton;
    const ARow: Integer) of object;

  /// <summary>One button of a tckButtons column: an icon (glyph, path or the
  /// picture ImageIndex of the table Images), a text, or both.</summary>
  TCWSFMXTableCellButton = class(TCollectionItem)
  private
    FIcon: TCWSFMXIcon;
    FText: string;
    FImageIndex: Integer;
    FStyle: TCWSFMXTableButtonStyle;
    FVisible: Boolean;
    FEnabled: Boolean;
    FTag: NativeInt;
    FTextWidth: Single;
    FOnClick: TCWSFMXTableButtonClickEvent;
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetText(const Value: string);
    procedure SetImageIndex(const Value: Integer);
    procedure SetStyle(const Value: TCWSFMXTableButtonStyle);
    procedure SetVisible(const Value: Boolean);
    procedure SetEnabled(const Value: Boolean);
    procedure IconChanged(Sender: TObject);
    function GetColumn: TCWSFMXTableColumn;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// <summary>Width of Text (cached).</summary>
    function TextWidth: Single;
    property Column: TCWSFMXTableColumn read GetColumn;
  published
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    property Text: string read FText write SetText;
    /// <summary>Picture of the table Images, used while Icon is empty.</summary>
    property ImageIndex: Integer read FImageIndex write SetImageIndex default -1;
    property Style: TCWSFMXTableButtonStyle read FStyle write SetStyle default tbsSubtle;
    property Visible: Boolean read FVisible write SetVisible default True;
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    property Tag: NativeInt read FTag write FTag default 0;
    property OnClick: TCWSFMXTableButtonClickEvent read FOnClick write FOnClick;
  end;

  /// <summary>The buttons of a tckButtons column.</summary>
  TCWSFMXTableCellButtons = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TCWSFMXTableCellButton;
    procedure SetItem(Index: Integer; const Value: TCWSFMXTableCellButton);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TCWSFMXTableCellButton; overload;
    /// <summary>Adds a button with a glyph of the icon font and a text.</summary>
    function Add(const AGlyph: string; const AText: string = ''): TCWSFMXTableCellButton; overload;
    property Items[Index: Integer]: TCWSFMXTableCellButton read GetItem write SetItem; default;
  end;

  /// <summary>One column of a TCWSFMXTableView.</summary>
  TCWSFMXTableColumn = class(TCollectionItem)
  private
    FHeader: string;
    FWidth: Integer;
    FMinWidth: Integer;
    FMaxWidth: Integer;
    FCanResize: Boolean;
    FCanSort: Boolean;
    FSortCycle: TCWSFMXTableSortCycle;
    FAlignment: TTextAlign;
    FVisible: Boolean;
    FStretch: Boolean;
    FTag: NativeInt;
    FKind: TCWSFMXTableCellKind;
    FMinValue: Double;
    FMaxValue: Double;
    FMaxRating: Integer;
    FShowText: Boolean;
    FColor: TAlphaColor;
    FImageSize: Integer;
    FButtons: TCWSFMXTableCellButtons;
    FReadOnly: Boolean;
    FItems: TStrings;
    FHalfRating: Boolean;
    FCanClearRating: Boolean;
    FUnsetColor: TAlphaColor;
    procedure SetHalfRating(const Value: Boolean);
    procedure SetUnsetColor(const Value: TAlphaColor);
    procedure SetItems(const Value: TStrings);
    procedure SetReadOnly(const Value: Boolean);
    procedure ItemsChanged(Sender: TObject);
    procedure SetButtons(const Value: TCWSFMXTableCellButtons);
    procedure SetKind(const Value: TCWSFMXTableCellKind);
    procedure SetMinValue(const Value: Double);
    procedure SetMaxValue(const Value: Double);
    procedure SetMaxRating(const Value: Integer);
    procedure SetShowText(const Value: Boolean);
    procedure SetColor(const Value: TAlphaColor);
    procedure SetImageSize(const Value: Integer);
    function IsMinValueStored: Boolean;
    function IsMaxValueStored: Boolean;
    procedure SetHeader(const Value: string);
    procedure SetWidth(const Value: Integer);
    procedure SetMinWidth(const Value: Integer);
    procedure SetMaxWidth(const Value: Integer);
    procedure SetAlignment(const Value: TTextAlign);
    procedure SetVisible(const Value: Boolean);
    procedure SetStretch(const Value: Boolean);
    function GetTable: TCWSFMXCustomTableView;
    function GetSortDirection: TCWSFMXTableSortDirection;
  protected
    function GetDisplayName: string; override;
    function ClampWidth(const AValue: Integer): Integer;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    property Table: TCWSFMXCustomTableView read GetTable;
    /// <summary>Direction the table is sorted by this column (tsdNone when
    /// it is sorted by another column or not at all).</summary>
    property SortDirection: TCWSFMXTableSortDirection read GetSortDirection;
  published
    /// <summary>Text of the column header.</summary>
    property Header: string read FHeader write SetHeader;
    /// <summary>Width in pixels, the last pixel being the vertical grid line.</summary>
    property Width: Integer read FWidth write SetWidth default WinUITableColumnDefaultWidth;
    property MinWidth: Integer read FMinWidth write SetMinWidth default WinUITableColumnMinWidth;
    /// <summary>Largest width a drag may give the column; 0 = no limit.</summary>
    property MaxWidth: Integer read FMaxWidth write SetMaxWidth default 0;
    /// <summary>The user may drag the right edge of the header.</summary>
    property CanResize: Boolean read FCanResize write FCanResize default True;
    /// <summary>A header click sorts by this column.</summary>
    property CanSort: Boolean read FCanSort write FCanSort default True;
    property SortCycle: TCWSFMXTableSortCycle read FSortCycle write FSortCycle
      default tscAscendingFirst;
    /// <summary>Horizontal alignment of the cells and the header text.</summary>
    property Alignment: TTextAlign read FAlignment write SetAlignment default TTextAlign.Leading;
    property Visible: Boolean read FVisible write SetVisible default True;
    /// <summary>Width="*": the column takes the room the other columns leave
    /// (shared by all stretched columns), never less than Width.</summary>
    property Stretch: Boolean read FStretch write SetStretch default False;
    property Tag: NativeInt read FTag write FTag default 0;
    /// <summary>What the cells show (tckText = the display text).</summary>
    property Kind: TCWSFMXTableCellKind read FKind write SetKind default tckText;
    /// <summary>tckProgress: the values of an empty and a full bar.</summary>
    property MinValue: Double read FMinValue write SetMinValue stored IsMinValueStored;
    property MaxValue: Double read FMaxValue write SetMaxValue stored IsMaxValueStored nodefault;
    /// <summary>tckRating: the number of stars (1..20, WinUI MaxRating).</summary>
    property MaxRating: Integer read FMaxRating write SetMaxRating default WinUITableRatingMax;
    /// <summary>tckRating: an edit takes half stars (the left half of a star
    /// gives x.5).</summary>
    property HalfRating: Boolean read FHalfRating write SetHalfRating default False;
    /// <summary>tckRating: a click on the current value clears it (WinUI
    /// IsClearEnabled).</summary>
    property CanClearRating: Boolean read FCanClearRating write FCanClearRating default False;
    /// <summary>tckRating: color of the empty stars; Null = TextFillColorSecondary.</summary>
    property UnsetColor: TAlphaColor read FUnsetColor write SetUnsetColor default TAlphaColors.Null;
    /// <summary>tckProgress: the percentage after the bar; tckAvatar: the
    /// name after the circle.</summary>
    property ShowText: Boolean read FShowText write SetShowText default False;
    /// <summary>Color of the bar, the filled stars or the avatar circle;
    /// Null = the WinUI color (AccentFillColorDefault, ControlAltFillColorQuarternary).</summary>
    property Color: TAlphaColor read FColor write SetColor default TAlphaColors.Null;
    /// <summary>tckAvatar / tckImage: the size of the circle or the picture;
    /// 0 = from the row height (32 px in a Standard row).</summary>
    property ImageSize: Integer read FImageSize write SetImageSize default 0;
    /// <summary>tckButtons: the buttons of every cell, in order.</summary>
    property Buttons: TCWSFMXTableCellButtons read FButtons write SetButtons;
    /// <summary>The column cannot be edited even when the table can.</summary>
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;
    /// <summary>tckLookup: the items of the list (a DB lookup field without
    /// Items lists its LookupDataSet).</summary>
    property Items: TStrings read FItems write SetItems;
  end;

  TCWSFMXTableColumnClass = class of TCWSFMXTableColumn;

  /// <summary>The columns of a TCWSFMXTableView.</summary>
  TCWSFMXTableColumns = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TCWSFMXTableColumn;
    procedure SetItem(Index: Integer; const Value: TCWSFMXTableColumn);
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TCWSFMXTableColumn; overload;
    /// <summary>Adds a column with a header and a width.</summary>
    function Add(const AHeader: string; const AWidth: Integer = WinUITableColumnDefaultWidth): TCWSFMXTableColumn; overload;
    property Items[Index: Integer]: TCWSFMXTableColumn read GetItem write SetItem; default;
  end;

  TCWSFMXTableSortedEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ADirection: TCWSFMXTableSortDirection) of object;
  TCWSFMXTableColumnEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn) of object;
  /// <summary>ARow is the display row (TCWSFMXTableView.DisplayToSource gives
  /// the row of Cells / Rows; in the DB view the record of the row is the
  /// active one while the event runs).</summary>
  TCWSFMXTableGetCellStyleEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow: Integer; const AState: TCWSFMXTableCellStates; var AStyle: TCWSFMXTableCellStyle) of object;
  /// <summary>ARect is the whole cell (its last pixel is the vertical grid
  /// line, drawn after the event); the canvas is clipped to the cell and
  /// restored afterwards. Leave ADefaultDrawing True to draw the default
  /// content (text) after the event, or call DefaultDrawCell yourself.</summary>
  TCWSFMXTableDrawCellEvent = procedure(Sender: TObject; const ACanvas: TCanvas;
    const AColumn: TCWSFMXTableColumn; const ARow: Integer; const ARect: TRectF;
    const AState: TCWSFMXTableCellStates; const AStyle: TCWSFMXTableCellStyle;
    var ADefaultDrawing: Boolean) of object;
  /// <summary>A click on a cell (press and release on the same cell and
  /// element). AElement = -1 for the cell itself (the row is selected
  /// first), 0.. for a part of the column kind (the row is not selected).</summary>
  TCWSFMXTableCellClickEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow, AElement: Integer) of object;
  /// <summary>The picture of a tckImage or tckAvatar cell: AImageIndex is the
  /// index in Images (for tckImage the cell value, for tckAvatar -1); or set
  /// ABitmap (owned by the caller, e.g. a photo loaded from a blob field).
  /// An avatar picture is drawn inside the circle.</summary>
  TCWSFMXTableGetCellImageEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow: Integer; var AImageIndex: Integer; var ABitmap: TBitmap) of object;

  /// <summary>One button of a tckButtons cell in one row: hide it, disable it
  /// (a disabled button takes no pointer; a press there selects the row) or
  /// give it another text or glyph (AGlyph replaces the icon, e.g. E735 /
  /// E734 for a favourite on / off). Runs for painting and for every hit test
  /// (pointer moves), so keep it cheap and free of side effects.</summary>
  TCWSFMXTableGetCellButtonEvent = procedure(Sender: TObject; const AButton: TCWSFMXTableCellButton;
    const ARow: Integer; var AVisible, AEnabled: Boolean; var AText, AGlyph: string) of object;

  /// <summary>A cell is about to get a new value from the user (a star, an
  /// item of a lookup list): change AValue, or set AAccept False to keep the
  /// old one. An empty AValue clears the cell (NULL in a dataset).</summary>
  TCWSFMXTableCellValueEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow: Integer; var AValue: string; var AAccept: Boolean) of object;
  TCWSFMXTableCellEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow: Integer) of object;
  /// <summary>The list of a tckLookup cell; AItems starts with Column.Items.</summary>
  TCWSFMXTableGetLookupItemsEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow: Integer; const AItems: TStrings) of object;

  /// <summary>A button of a tckButtons cell as laid out for one row.</summary>
  TCWSFMXTableButtonSlot = record
    /// <summary>Empty when the button is hidden or does not fit.</summary>
    Rect: TRectF;
    Visible: Boolean;
    Enabled: Boolean;
    Text: string;
    /// <summary>A glyph of OnGetCellButton that replaces the icon.</summary>
    Glyph: string;
  end;

  /// <summary>Base of the WinUI TableView controls: columns, header, grid,
  /// selection, sorting UI, resizing, scrolling. Descendants supply the rows
  /// (GetRowCount, GetCellText) and do the sorting (ApplySort).</summary>
  TCWSFMXCustomTableView = class(TControl, ICWSFMXPaletteClient, ICWSFMXScrollBarHost)
  private
    FColumns: TCWSFMXTableColumns;
    FDensity: TCWSFMXTableDensity;
    FGridLines: TCWSFMXTableGridLines;
    FSelectionMode: TCWSFMXTableSelectionMode;
    FShowHeader: Boolean;
    FCanUserSortColumns: Boolean;
    FCanUserResizeColumns: Boolean;
    FFrozenColumns: Integer;
    FAlternatingRows: Boolean;
    FRowColor: TAlphaColor;
    FAlternatingRowColor: TAlphaColor;
    FHoverColor: TAlphaColor;
    FAccentColor: TAlphaColor;
    FEmptyText: string;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FLayout: TTextLayout;
    FLayoutCanvas: TClass;
    FLineHeight: Single;
    { Column layout (visible columns only, content coordinates). }
    FLayoutValid: Boolean;
    FVisCols: TArray<Integer>;
    FColLeft: TArray<Integer>;
    FColWidth: TArray<Integer>;
    FTotalWidth: Integer;
    FFrozenCount: Integer;
    FFrozenWidth: Integer;
    { State }
    FScrollX: Single;
    { Double: a Single holds every pixel up to 16,777,216 only (409,200
      standard rows). }
    FScrollY: Double;
    FSelectedIndex: Integer;
    { tsmExtended: the selected display rows, the row a Shift range starts
      from, and a press that became a drag over the rows. }
    FSelection: TCWSFMXIndexRanges;
    FAnchorIndex: Integer;
    FDragSelecting: Boolean;
    { tsuCell: a cell is selected when its row is selected (as in tsuRow) and
      its column is one of FCellColumns (indexes in Columns). The range of
      columns starts at FAnchorColumn. FColumnsPicked: whole columns were
      picked in the header. }
    FSelectionUnit: TCWSFMXTableSelectionUnit;
    FCellColumns: TArray<Integer>;
    FAnchorColumn: Integer;
    FColumnsPicked: Boolean;
    { BeginSelect / EndSelect: one OnSelectionChanged for rows and columns. }
    FSelectLock: Integer;
    FSelectPending: Boolean;
    FPressedShift: TShiftState;
    FCurrentIndex: Integer;
    FSortColumn: Integer;
    FSortDirection: TCWSFMXTableSortDirection;
    FHoverRow: Integer;
    FHoverHeader: Integer;
    FPressedRow: Integer;
    FPressedHeader: Integer;
    { The cell and its element under the pointer / pressed (visible column). }
    FHoverColumn: Integer;
    FHoverElement: Integer;
    FPressedColumn: Integer;
    FPressedElement: Integer;
    { Last pointer position: the hover follows the content when it scrolls. }
    FPointer: TPointF;
    FPointerKnown: Boolean;
    FOnGetCellStyle: TCWSFMXTableGetCellStyleEvent;
    FOnDrawCell: TCWSFMXTableDrawCellEvent;
    FOnCellClick: TCWSFMXTableCellClickEvent;
    FOnGetCellImage: TCWSFMXTableGetCellImageEvent;
    FOnGetCellButton: TCWSFMXTableGetCellButtonEvent;
    FReadOnly: Boolean;
    FOnCellValueChanging: TCWSFMXTableCellValueEvent;
    FOnCellValueChanged: TCWSFMXTableCellEvent;
    FOnGetLookupItems: TCWSFMXTableGetLookupItemsEvent;
    { The open lookup list: its column, items and row (see LookupOpened). }
    {$IFDEF MSWINDOWS}
    FLookupPopup: TCWSFMXListPopupWin;
    {$ENDIF}
    FLookupColumn: Integer;
    FLookupItems: TArray<string>;
    FLookupRow: Integer;
    FOnCellButtonClick: TCWSFMXTableButtonClickEvent;
    { In-cell text editing: the current column (index in Columns), the text
      box over the edited cell (TCWSFMXTableCellEditor) and its cell. Every
      change that could move the cell ends the edit first, so the display row
      stays valid while the box is open. }
    FCurrentColumn: Integer;
    FEditor: TControl;
    FEditing: Boolean;
    FEditColumn: Integer;
    FEditRow: Integer;
    FEditStartText: string;
    FEditCommitting: Boolean;
    FEditEnding: Boolean;
    { The press started on the current cell, or was the second of a double click. }
    FPressedOnCurrent: Boolean;
    FPressedDouble: Boolean;
    procedure SetCurrentColumn(const Value: Integer);
    function VisibleIndexOf(const AColumn: Integer): Integer;
    procedure ScrollToVisibleColumn(const AVisibleColumn: Integer);
    function CanEditText(const AColumn, ARow: Integer): Boolean;
    /// <summary>The current column when its cell can be edited, else the first
    /// editable column of the current row; -1 when none.</summary>
    function CurrentEditColumn: Integer;
    function StartEdit(const AColumn, ARow: Integer; const AText: string; const AReplace: Boolean): Boolean;
    procedure PlaceEditor;
    procedure EditNextCell(const AForward: Boolean);
    function LookupIsOpen: Boolean;
    procedure SetReadOnly(const Value: Boolean);
    procedure DrawLookupCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ARect: TRectF; const AState: TCWSFMXTableCellStates; const AStyle: TCWSFMXTableCellStyle;
      const AColor: TAlphaColor);
    function RatingHitRects(const AColumn: TCWSFMXTableColumn; const ACellRect: TRectF): TArray<TRectF>;
    function RatingElementValue(const AColumn: TCWSFMXTableColumn; const AElement: Integer): Double;
  private
    { Pictures of Images: TCustomImageList.Bitmap ends the paint scene, so the
      pictures are taken between paints (keyed index:width:height; a nil
      value is a picture asked for). }
    FImages: TCustomImageList;
    FImageLink: TImageLink;
    FImageCache: TObjectDictionary<string, TBitmap>;
    FImageCacheGeneration: Integer;
    FImageQueued: Boolean;
    FAlive: IInterface;
    FResizeColumn: Integer;
    FResizeStartX: Single;
    FResizeStartWidth: Integer;
    FResizeStartWidths: TArray<Integer>;
    FAutoFitColumns: Boolean;
    FFocusVisual: Boolean;
    FPointerFocus: Boolean;
    FDown: Boolean;
    { FHeaderDblClick: the press being handled is a double click in the
      header (no DblClick for it). FExitCount counts DoExit (also from a
      deactivation): a press whose handlers showed a modal window sees it
      change and starts nothing, its release went to the other window. }
    FHeaderDblClick: Boolean;
    FExitCount: Integer;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FUpdateCount: Integer;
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
    FWheelFrom: Double;
    FWheelTarget: Double;
    FWheelStart: Double;
    { DataChanged after rows were added at the end: no row moved, so an open
      edit and a press stay. }
    FRowsAppended: Boolean;
    FOnSelectionChanged: TNotifyEvent;
    FOnSorted: TCWSFMXTableSortedEvent;
    FOnColumnResized: TCWSFMXTableColumnEvent;
    procedure SetImages(const Value: TCustomImageList);
    procedure ImagesChanged(Sender: TObject);
    procedure ClearImageCache;
    function CachedImage(const AIndex: Integer; const ASize: TSizeF): TBitmap;
    procedure DrawPicture(const ABitmap: TBitmap; const ABox: TRectF; const AOpacity: Single);
    function TextWidthOf(const AText: string; const AStyles: TFontStyles): Single;
    function KindBox(const ARect: TRectF; const AWidth, AHeight: Single; const AAlign: TTextAlign): TRectF;
    function RatingStarRects(const AColumn: TCWSFMXTableColumn; const ARect: TRectF): TArray<TRectF>;
    procedure DrawProgressCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ARect: TRectF; const AState: TCWSFMXTableCellStates; const AStyle: TCWSFMXTableCellStyle;
      const ATextColor: TAlphaColor);
    procedure DrawRatingCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ARect: TRectF; const AState: TCWSFMXTableCellStates; const AStyle: TCWSFMXTableCellStyle);
    procedure DrawAvatarCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ARect: TRectF; const AState: TCWSFMXTableCellStates; const AStyle: TCWSFMXTableCellStyle;
      const ATextColor: TAlphaColor);
    procedure DrawImageCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ARect: TRectF; const AStyle: TCWSFMXTableCellStyle);
    procedure DrawButtonsCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ARect: TRectF; const AState: TCWSFMXTableCellStates);
    function ButtonHeight: Integer;
    function CellPicture(const AColumn: TCWSFMXTableColumn; const ARow, ADefaultIndex: Integer;
      const ASize: TSizeF): TBitmap;
    function KindImageSize(const AColumn: TCWSFMXTableColumn): Integer;
    procedure SetColumns(const Value: TCWSFMXTableColumns);
    procedure SetDensity(const Value: TCWSFMXTableDensity);
    procedure SetGridLines(const Value: TCWSFMXTableGridLines);
    procedure SetSelectionMode(const Value: TCWSFMXTableSelectionMode);
    procedure SetShowHeader(const Value: Boolean);
    procedure SetFrozenColumns(const Value: Integer);
    procedure SetAutoFitColumns(const Value: Boolean);
    procedure SetAlternatingRows(const Value: Boolean);
    procedure SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
    procedure SetRowColor(const Value: TAlphaColor);
    procedure SetAlternatingRowColor(const Value: TAlphaColor);
    procedure SetHoverColor(const Value: TAlphaColor);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetEmptyText(const Value: string);
    procedure SetSelectedIndex(const Value: Integer);
    procedure TimerTick(Sender: TObject);
    procedure AnimTick(const AFrameMs: Double);
    procedure SetAnimating(const AOn: Boolean);
    function PointerIn(const AArea: TRectF): Boolean;
    { GetScrollInfo in full precision. }
    procedure GetScrollMetrics(const AVertical: Boolean; out APosition, ARange, AViewport, AExtent: Double);
    procedure MoveTo(const AVertical: Boolean; const APosition: Double);
    procedure ClampScroll;
    { Top edge of a display row on screen (control coordinates). }
    function RowTop(const ARow: Integer): Single;
    procedure DrawPlaceholder(const AColumn: TCWSFMXTableColumn; const ARow: Integer; const ARect: TRectF);
    procedure EnsureLayout;
    { Shares ATotal pixels among the visible columns AFirst..ALast by AWeights
      (indexed by visible column) within their MinWidth / MaxWidth; the result
      goes to the same slots of AWidths. }
    procedure DistributeWidths(const AFirst, ALast, ATotal: Integer;
      const AWeights: TArray<Integer>; var AWidths: TArray<Integer>);
    { AutoFitColumns: a drag of the gripper of a column to ARequested pixels. }
    procedure ResizeFitted(const AVisibleColumn, ARequested: Integer);
    procedure FitColumnToContent(const AVisibleColumn: Integer);
    procedure UpdatePointerCursor;
    procedure CancelPointerStates;
    procedure EnsureTextLayout;
    procedure DrawText(const ARect: TRectF; const AText: string; const AWeight: TFontWeight;
      const AColor: TAlphaColor; const AAlign: TTextAlign; const AStyles: TFontStyles = []);
    function RowStateFill(const ARow: Integer): TAlphaColor;
    function CellStates(const ARow, AVisibleColumn: Integer): TCWSFMXTableCellStates;
    function ElementAt(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ACellRect: TRectF; const APoint: TPointF): Integer;
    /// <summary>Hover from the last pointer position (after a move or a
    /// scroll); True when it changed.</summary>
    function UpdateHover: Boolean;
    function ClearHover: Boolean;
    procedure DrawCorner(const AOrigin: TPointF; const ACorner: Integer; const AFill,
      ARing: TAlphaColor; const AOpacity: Single);
    procedure PaintRows(const AOpacity: Single);
    procedure PaintHeader(const AOpacity: Single);
    procedure PaintBorder(const AOpacity: Single);
    procedure PaintFocus(const AOpacity: Single);
    procedure PaintEmpty(const AOpacity: Single);
    procedure CycleSort(const AVisibleColumn: Integer);
    procedure SetCurrent(const AIndex: Integer; const ASelect: Boolean;
      const AShift: TShiftState = []);
    { A drag over the rows (tsmExtended) reached a point; above or below the
      body it goes on by one row. }
    procedure DragSelect(const APoint: TPointF);
    { tsuCell }
    procedure BeginSelect;
    procedure EndSelect;
    procedure SetSelectionUnit(const Value: TCWSFMXTableSelectionUnit);
    procedure SetCellColumns(const Value: TArray<Integer>);
    { No column yet: the current or the first one. }
    procedure NeedCellColumn;
    { The only column of a selection that shrank to one row. }
    procedure KeepOneCellColumn;
    function ColumnRange(const AFrom, ATo: Integer): TArray<Integer>;
    { Goes to a cell and selects it, with Shift the block from the anchor. }
    procedure SetCurrentCell(const AColumn, ARow: Integer; const AShift: TShiftState;
      const AShow: Boolean = True);
    { A cell or row about to be edited. }
    procedure SelectForEdit(const AColumn, ARow: Integer);
    procedure PickColumn(const AColumn: Integer; const AShift: TShiftState);
    function CanPickColumn(const AColumn: TCWSFMXTableColumn): Boolean;
    function CellKeyDown(const AKey: Word; const AShift: TShiftState; const APage: Integer): Boolean;
    procedure PaintCellEdges(const AVisibleColumn, ARow: Integer; const ACell: TRectF;
      const AClipLeft, AOpacity: Single);
    function GetSelectionRanges: TArray<TCWSFMXIndexRange>;
    { After a change of FSelection: SelectedIndex, and the event when the set
      is not the one of ABefore. }
    procedure SelectionEdited(const ABefore: TArray<TCWSFMXIndexRange>; const AIndex: Integer);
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
    procedure DefineProperties(Filer: TFiler); override;
    { Data (descendants) }
    /// <summary>Number of rows.</summary>
    function GetRowCount: Integer; virtual; abstract;
    /// <summary>Text of a cell. ARow is the display row (0 = top of the sorted
    /// table), AColumn an index into Columns.</summary>
    function GetCellText(const AColumn, ARow: Integer): string; virtual; abstract;
    /// <summary>Text of a column header (AColumn = index into Columns); the
    /// base returns Header.</summary>
    function GetColumnHeader(const AColumn: Integer): string; virtual;
    /// <summary>Sorts the rows by SortColumn / SortDirection (tsdNone = source
    /// order). The base calls it after a header click; keep the selected row
    /// selected (SelectedIndex may change).</summary>
    procedure ApplySort; virtual;
    /// <summary>A sort is complete (after OnSorted). The base does nothing.</summary>
    procedure SortDone; virtual;
    /// <summary>The cell has its data. The base returns True; a table that
    /// loads its rows late returns False for a cell that is not there yet: it
    /// shows a placeholder, has no parts, cannot be edited and fires no cell
    /// events.</summary>
    function IsCellLoaded(const AColumn, ARow: Integer): Boolean; virtual;
    /// <summary>The rows in view may have changed (a scroll, a resize, another
    /// density or row count). The base does nothing. Never called from Paint.</summary>
    procedure ViewChanged; virtual;
    /// <summary>The rows the body has room for, also past the last row; False
    /// when the body has no height.</summary>
    function GetVisibleRows(out AFirst, ALast: Integer): Boolean;
    /// <summary>The selection moved to another row (SelectedIndex already set).</summary>
    procedure SelectionChanged; virtual;
    /// <summary>tsmExtended: selects every row (SelectAll).</summary>
    procedure SelectAllRows; virtual;
    /// <summary>Calls AProc for every selected row from top to bottom, with
    /// the texts of AColumns (indexes in Columns).</summary>
    procedure ReadSelectedRows(const AColumns: TArray<Integer>;
      const AProc: TProc<TArray<string>>); virtual;
    /// <summary>Called by the columns when they change.</summary>
    procedure ColumnsChanged; virtual;
    function CreateColumns: TCWSFMXTableColumns; virtual;
    /// <summary>The rows changed: recount, keep the scroll position in range
    /// and repaint.</summary>
    procedure DataChanged; virtual;
    procedure SetSortState(const AColumn: Integer; const ADirection: TCWSFMXTableSortDirection);
    /// <summary>Scrolls the body to a pixel offset (already in range). A
    /// descendant whose rows come in a window (a dataset) moves the window
    /// instead.</summary>
    procedure ScrollVertically(const AOffset: Double); virtual;
    /// <summary>Sets the vertical offset with no side effects (a descendant
    /// telling the table where its data window is).</summary>
    procedure SetVerticalOffset(const AOffset: Double);
    /// <summary>The user picked a row (click, keyboard). The base selects it;
    /// a dataset view moves its cursor there.</summary>
    procedure SelectRow(const AIndex: Integer); virtual;
    /// <summary>tsmExtended: the user went to a row with AShift (Ctrl, Shift).
    /// ASelect = False only moves the current row (Ctrl + arrows).</summary>
    procedure PickRow(const AIndex: Integer; const AShift: TShiftState; const ASelect: Boolean); virtual;
    /// <summary>SelectionMode changed (already set): carries the selection over.</summary>
    procedure SelectionModeChanged(const AOld: TCWSFMXTableSelectionMode); virtual;
    function GetSelectedCount: Integer; virtual;
    /// <summary>tsmExtended: the current row shows a fill of its own while it
    /// is not selected (a dataset cursor). The base returns False.</summary>
    function MarksCurrentRow: Boolean; virtual;
    /// <summary>Writes SelectedIndex with no side effects.</summary>
    procedure SetSelectedIndexRaw(const AIndex: Integer);
    /// <summary>Sets the current (keyboard) row without selecting it.</summary>
    procedure SetCurrentIndex(const AIndex: Integer);
    { Geometry }
    function RowHeight: Integer;
    /// <summary>The accent that marks selected cells (tsuCell).</summary>
    function SelectedCellColor: TAlphaColor;
    function RowPitch: Integer;
    function HeaderHeight: Integer;
    /// <summary>Rows that fit in the body, the last one possibly cut.</summary>
    function VisibleRowCount: Integer;
    function InnerRect: TRectF;
    function HeaderRect: TRectF;
    function BodyRect: TRectF;
    /// <summary>Display row under a point of the body, -1 when none.</summary>
    function RowAt(const AY: Single): Integer;
    /// <summary>Visible column (index into the visible columns) under X, -1 when none.</summary>
    function VisibleColumnAt(const AX: Single): Integer;
    /// <summary>Visible column whose resize gripper is under X, -1 when none.</summary>
    function GripperAt(const AX: Single): Integer;
    /// <summary>Left edge of a visible column on screen (control coordinates).</summary>
    function ColumnScreenLeft(const AVisibleColumn: Integer): Single;
    function RowBackground(const ARow: Integer): TAlphaColor;
    /// <summary>Rects of the parts of a cell (buttons, stars ...) that the
    /// pointer can hover and press, in local coordinates; painting and the
    /// hit test both use them. The text kind has none.</summary>
    function CellElementRects(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ACellRect: TRectF): TArray<TRectF>; virtual;
    /// <summary>Makes ARow the row whose data the events read (the DB view
    /// moves the active record of its buffer); False when it cannot.</summary>
    function BeginRowAccess(const ARow: Integer): Boolean; virtual;
    procedure EndRowAccess; virtual;
    /// <summary>tckButtons: the buttons of a cell in ARow as laid out (index =
    /// button index); call inside BeginRowAccess (OnGetCellButton reads the row).</summary>
    function ButtonSlots(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ACellRect: TRectF): TArray<TCWSFMXTableButtonSlot>; virtual;
    /// <summary>Fires the OnClick of a pressed button, OnCellButtonClick and
    /// OnCellClick, inside BeginRowAccess.</summary>
    procedure DoCellClick(const AColumn: TCWSFMXTableColumn; const ARow, AElement: Integer); virtual;
    { Editing }
    /// <summary>The user may change the cell (its text, a star, a lookup
    /// list): the table and the column are not ReadOnly, the kind is tckText,
    /// tckRating or tckLookup; the DB view also asks the dataset and the field.
    /// Runs on pointer moves (hit test), so it stays cheap.</summary>
    function CanEditCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer): Boolean; virtual;
    /// <summary>Writes a value (text; empty = clear) to the data. The base
    /// cannot; TCWSFMXTableView writes Cells, the DB view the field.</summary>
    function SetCellValue(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const AValue: string): Boolean; virtual;
    /// <summary>OnCellValueChanging, SetCellValue, OnCellValueChanged.</summary>
    function CommitCellValue(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const AValue: string): Boolean;
    /// <summary>The text a cell editor starts with; called inside
    /// BeginRowAccess. The base gives the display text; the DB view the edit
    /// text of the field (Field.Text).</summary>
    function GetCellEditText(const AColumn, ARow: Integer): string; virtual;
    /// <summary>Commits an open edit before something moves its cell (a
    /// scroll, a sort, a press); a failed commit is shown and the edit dropped.</summary>
    procedure FinishEdit;
    /// <summary>Items of a lookup cell (Column.Items, then OnGetLookupItems).</summary>
    function GetLookupItems(const AColumn: TCWSFMXTableColumn; const ARow: Integer): TArray<string>; virtual;
    /// <summary>The lookup list of a cell opens: remember its row (the rows
    /// may change while the list is open).</summary>
    procedure LookupOpened(const ARow: Integer); virtual;
    /// <summary>The row the open list belongs to now; False when it is gone.</summary>
    function LookupRow(out ARow: Integer): Boolean; virtual;
    /// <summary>Takes the items of a lookup cell and remembers the cell for
    /// ApplyLookupItem; ASelected = the item of the cell text (-1 none).
    /// False when there are no items.</summary>
    function BeginLookup(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      out ASelected: Integer): Boolean;
    /// <summary>Opens the list of a tckLookup cell (Windows; needs a form).</summary>
    function OpenLookup(const AColumn: TCWSFMXTableColumn; const ARow: Integer): Boolean;
    /// <summary>The list item AIndex was chosen: writes it to the remembered row.</summary>
    procedure ApplyLookupItem(const AIndex: Integer);
    procedure CloseLookup;
    /// <summary>OnSelect / OnClosed of the list. The list calls Close (OnClosed)
    /// before it hands out the chosen item.</summary>
    procedure LookupSelect(const AIndex: Integer);
    procedure LookupClosed(Sender: TObject);
    /// <summary>The number of a cell for tckProgress / tckRating / tckImage;
    /// False when the cell is empty or not a number. The base parses the
    /// display text ('45', '45 %', '4.5' or '4,5'); the DB view reads
    /// numeric fields directly.</summary>
    function GetCellNumber(const AColumn, ARow: Integer; out AValue: Double): Boolean; virtual;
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
    procedure DblClick; override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    property RowColor: TAlphaColor read FRowColor write SetRowColor default TAlphaColors.Null;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Holds the repaint and the row recount until EndUpdate.</summary>
    procedure BeginUpdate; override;
    procedure EndUpdate; override;
    /// <summary>Scrolls so that a display row is fully in view.</summary>
    procedure ScrollToRow(const ARow: Integer); virtual;
    /// <summary>Sorts by a column (tsdNone = source order), as a header click does.</summary>
    procedure SortBy(const AColumn: TCWSFMXTableColumn; const ADirection: TCWSFMXTableSortDirection);
    /// <summary>Scroll offset and range along one axis (offset 0..Range). Past
    /// 16,777,216 px the values are rounded to what a Single holds; the table
    /// itself keeps the exact offset.</summary>
    procedure GetScrollInfo(const AVertical: Boolean; out APosition, ARange, AViewport, AExtent: Single);
    /// <summary>Scrolls to an offset (0..Range) along one axis.</summary>
    procedure SetScrollPosition(const AVertical: Boolean; const APosition: Single);
    /// <summary>Shows the thin scroll indicators and restarts the 2 s hide delay.</summary>
    procedure ShowIndicators;
    /// <summary>What is under a point in local coordinates.</summary>
    function GetHitInfo(const X, Y: Single): TCWSFMXTableHitInfo;
    /// <summary>The cell of a column (index in Columns) and a display row in
    /// local coordinates; empty when the column is hidden.</summary>
    function CellRect(const AColumn, ARow: Integer): TRectF;
    /// <summary>The default content of a cell (its text in AStyle); for
    /// OnDrawCell, e.g. the default text first and an overlay after it.</summary>
    procedure DefaultDrawCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const ARect: TRectF; const AState: TCWSFMXTableCellStates; const AStyle: TCWSFMXTableCellStyle);
    /// <summary>Opens the text editor on a tckText cell (AColumn = index in
    /// Columns, ARow = display row): the row becomes the current and selected
    /// row and the cell scrolls into view. False when the cell cannot be
    /// edited (ReadOnly, another kind, a hidden column ...).</summary>
    function EditCell(const AColumn, ARow: Integer): Boolean;
    /// <summary>EditCell on the current cell (F2); without a current column
    /// the first editable column.</summary>
    function BeginEdit: Boolean;
    /// <summary>Closes the editor; ACommit writes its text (OnCellValueChanging,
    /// the data, OnCellValueChanged). A failed write raises and leaves the
    /// editor open. True when no editor is open afterwards.</summary>
    function EndEdit(const ACommit: Boolean = True): Boolean;
    /// <summary>The text editor of a cell is open.</summary>
    property Editing: Boolean read FEditing;
    /// <summary>The edited cell (index in Columns, display row) while Editing.</summary>
    property EditColumn: Integer read FEditColumn;
    property EditRow: Integer read FEditRow;
    /// <summary>Column (index in Columns) of the current cell: the last
    /// clicked or edited one, -1 when none. F2 and typing edit the current
    /// cell.</summary>
    property CurrentColumn: Integer read FCurrentColumn write SetCurrentColumn;
    /// <summary>The cell under the pointer: display row, index in Columns
    /// and element (-1 when none).</summary>
    property HoverRow: Integer read FHoverRow;
    function HoverColumn: Integer;
    property HoverElement: Integer read FHoverElement;
    /// <summary>Number of rows.</summary>
    property RowCount: Integer read GetRowCount;
    /// <summary>Text of a cell in display order (AColumn = index into Columns).</summary>
    property DisplayText[const AColumn, ARow: Integer]: string read GetCellText;
    /// <summary>The display row is selected. A dataset table knows only the
    /// rows in view (see SelectedBookmarks).</summary>
    function IsRowSelected(const ARow: Integer): Boolean; virtual;
    /// <summary>The cell is selected; in tsuRow: its row.</summary>
    function IsCellSelected(const AColumn, ARow: Integer): Boolean;
    /// <summary>Selects every row or cell (tsmExtended only).</summary>
    procedure SelectAll;
    /// <summary>tsuCell: selects the cells between two corners (indexes in
    /// Columns, display rows) and goes to the second one; tsmSingle selects
    /// the first cell only.</summary>
    procedure SelectCells(const AFromColumn, AFromRow, AToColumn, AToRow: Integer);
    /// <summary>tsuCell with tsmExtended: selects whole columns; AKeep adds
    /// them to the columns selected so.</summary>
    procedure SelectColumns(const AFrom, ATo: Integer; const AKeep: Boolean = False);
    /// <summary>The visible columns with selected cells (indexes in Columns);
    /// in tsuRow every visible column. Empty when nothing is selected.</summary>
    function SelectedColumns: TArray<Integer>;
    /// <summary>Number of selected cells in the visible columns.</summary>
    function SelectedCellCount: Int64;
    /// <summary>The selected cells as text: a tab between columns, a line
    /// break after every row, as spreadsheets paste it (a text with a tab or
    /// a line break is quoted). One cell is its text only. A cell that
    /// VirtualMode has not loaded is empty.</summary>
    function SelectionText: string;
    /// <summary>SelectionText to the clipboard; False when nothing is selected.</summary>
    function CopyToClipboard: Boolean;
    procedure ClearSelection; virtual;
    /// <summary>Number of selected rows.</summary>
    property SelectedCount: Integer read GetSelectedCount;
    /// <summary>Selected row in display order, -1 when none. With several
    /// rows (tsmExtended) the one picked last, or the first one when that is
    /// not selected; writing it selects this row only.</summary>
    property SelectedIndex: Integer read FSelectedIndex write SetSelectedIndex;
    /// <summary>Row with the keyboard focus, in display order.</summary>
    property CurrentIndex: Integer read FCurrentIndex;
    /// <summary>Index into Columns of the sort column, -1 when not sorted.</summary>
    property SortColumn: Integer read FSortColumn;
    property SortDirection: TCWSFMXTableSortDirection read FSortDirection;
    property Palette: TCWSFMXPalette read GetPalette;
    property VerticalBar: TCWSFMXScrollBar read FVBar;
    property HorizontalBar: TCWSFMXScrollBar read FHBar;
    property IndicatorOpacity: Single read FIndicator;
    /// <summary>The keyboard focus rectangle is showing.</summary>
    property FocusVisual: Boolean read FFocusVisual;
  published
    property Columns: TCWSFMXTableColumns read FColumns write SetColumns;
    property Density: TCWSFMXTableDensity read FDensity write SetDensity default tdStandard;
    property GridLines: TCWSFMXTableGridLines read FGridLines write SetGridLines default tglAll;
    property SelectionMode: TCWSFMXTableSelectionMode read FSelectionMode write SetSelectionMode
      default tsmSingle;
    property SelectionUnit: TCWSFMXTableSelectionUnit read FSelectionUnit write SetSelectionUnit
      default tsuRow;
    /// <summary>HeadersVisibility: the column header row.</summary>
    property ShowHeader: Boolean read FShowHeader write SetShowHeader default True;
    property CanUserSortColumns: Boolean read FCanUserSortColumns write FCanUserSortColumns default True;
    property CanUserResizeColumns: Boolean read FCanUserResizeColumns write FCanUserResizeColumns
      default True;
    /// <summary>Number of leading columns that do not scroll sideways
    /// (FrozenEdge Leading).</summary>
    property FrozenColumns: Integer read FFrozenColumns write SetFrozenColumns default 0;
    /// <summary>Fits all columns to the table width: Width of a column is its
    /// proportional weight, MinWidth / MaxWidth are kept, Stretch is ignored. The
    /// last column has no gripper; dragging another one takes the space from the
    /// columns to its right. The table scrolls sideways only when the MinWidth
    /// of the columns do not fit.</summary>
    property AutoFitColumns: Boolean read FAutoFitColumns write SetAutoFitColumns default False;
    /// <summary>Banding: every second row gets AlternatingRowColor
    /// (TabularSurfaceRowBackgroundAlternatingBrush).</summary>
    property AlternatingRows: Boolean read FAlternatingRows write SetAlternatingRows default False;
    /// <summary>Fill of the banded rows; Null takes SubtleFillSecondary.</summary>
    property AlternatingRowColor: TAlphaColor read FAlternatingRowColor write SetAlternatingRowColor
      default TAlphaColors.Null;
    /// <summary>Fill of the row under the pointer (also a selected one);
    /// Null takes SubtleFillSecondary, or SubtleFillTertiary on the selected row.
    /// A pressed row gets this color 20 % darker (light color) or lighter
    /// (dark color).</summary>
    property HoverColor: TAlphaColor read FHoverColor write SetHoverColor default TAlphaColors.Null;
    /// <summary>Accent of this table only (the selection pill); Null takes the
    /// accent of the form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor default TAlphaColors.Null;
    /// <summary>Text shown in the body while the table has no rows (EmptyTemplate).</summary>
    property EmptyText: string read FEmptyText write SetEmptyText;
    property SmoothScrolling: Boolean read FSmoothScrolling write FSmoothScrolling default True;
    property OnSelectionChanged: TNotifyEvent read FOnSelectionChanged write FOnSelectionChanged;
    property OnSorted: TCWSFMXTableSortedEvent read FOnSorted write FOnSorted;
    property OnColumnResized: TCWSFMXTableColumnEvent read FOnColumnResized write FOnColumnResized;
    /// <summary>Fill, text color, font style and alignment of a cell.</summary>
    property OnGetCellStyle: TCWSFMXTableGetCellStyleEvent read FOnGetCellStyle write FOnGetCellStyle;
    /// <summary>Owner drawing of a cell (ADefaultDrawing, as in TDBGrid).</summary>
    property OnDrawCell: TCWSFMXTableDrawCellEvent read FOnDrawCell write FOnDrawCell;
    property OnCellClick: TCWSFMXTableCellClickEvent read FOnCellClick write FOnCellClick;
    property OnGetCellImage: TCWSFMXTableGetCellImageEvent read FOnGetCellImage write FOnGetCellImage;
    property OnGetCellButton: TCWSFMXTableGetCellButtonEvent read FOnGetCellButton write FOnGetCellButton;
    /// <summary>A click on any button of a tckButtons column (after the
    /// OnClick of the button, before OnCellClick).</summary>
    property OnCellButtonClick: TCWSFMXTableButtonClickEvent read FOnCellButtonClick write FOnCellButtonClick;
    /// <summary>No cell can be edited (default). With False the text of a
    /// tckText cell is edited in place, the stars of a tckRating column and
    /// the list of a tckLookup column change the value.</summary>
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default True;
    property OnCellValueChanging: TCWSFMXTableCellValueEvent read FOnCellValueChanging write FOnCellValueChanging;
    property OnCellValueChanged: TCWSFMXTableCellEvent read FOnCellValueChanged write FOnCellValueChanged;
    property OnGetLookupItems: TCWSFMXTableGetLookupItemsEvent read FOnGetLookupItems write FOnGetLookupItems;
    /// <summary>Pictures of tckImage cells (the cell value is the index).</summary>
    property Images: TCustomImageList read FImages write SetImages;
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

  TCWSFMXTableCompareEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow1, ARow2: Integer; var AResult: Integer) of object;

  /// <summary>VirtualMode: the text of a cell. Set ALoaded False when the data
  /// is not there yet: the cell shows a placeholder and is asked for again at
  /// the next paint or hit test, so return at once and load elsewhere
  /// (OnRangeNeeded). A loaded text is kept until InvalidateRows or
  /// RefreshData, or until the cache needs the room.</summary>
  TCWSFMXTableGetCellTextEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow: Integer; var AText: string; var ALoaded: Boolean) of object;
  /// <summary>VirtualMode: write AText (empty = clear) to the data. Raise to
  /// refuse it.</summary>
  TCWSFMXTableSetCellTextEvent = procedure(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow: Integer; const AText: string) of object;

  /// <summary>WinUI 3 TableView that keeps its own rows of text, or asks the
  /// application for the cells in view (VirtualMode). As every control it is
  /// used from the UI thread only: a thread that has loaded rows calls
  /// InvalidateRows through TThread.Queue.</summary>
  TCWSFMXTableView = class(TCWSFMXCustomTableView)
  private type
    { The cells of a row that were loaded, by column. }
    TCachedRow = record
      Texts: TArray<string>;
      Loaded: TArray<Boolean>;
    end;
  private
    FRows: TStringList;
    FData: TList<TArray<string>>;
    FDataValid: Boolean;
    FOrder: TArray<Integer>;
    FOrderValid: Boolean;
    FDelimiter: Char;
    FWritingRows: Boolean;
    FOnCompare: TCWSFMXTableCompareEvent;
    { The row of an open lookup list: source index and its line. }
    FLookupSource: Integer;
    FLookupLine: string;
    { VirtualMode }
    FVirtualMode: Boolean;
    FVirtualCount: Integer;
    FCache: TCWSFMXPageCache<TCachedRow>;
    FCacheColumns: TArray<Integer>;   // column IDs the cached rows belong to
    FNotifier: TCWSFMXRangeNotifier;  // OnRangeNeeded, OnLoadMore
    FOnGetCellText: TCWSFMXTableGetCellTextEvent;
    FOnSetCellText: TCWSFMXTableSetCellTextEvent;
    procedure SetVirtualMode(const Value: Boolean);
    procedure SetRowCount(const Value: Integer);
    function IsRowCountStored: Boolean;
    function GetHasMoreItems: Boolean;
    procedure SetHasMoreItems(const Value: Boolean);
    procedure SetOnGetCellText(const Value: TCWSFMXTableGetCellTextEvent);
    function GetOnRangeNeeded: TCWSFMXRangeNeededEvent;
    procedure SetOnRangeNeeded(const Value: TCWSFMXRangeNeededEvent);
    function GetOnLoadMore: TNotifyEvent;
    procedure SetOnLoadMore(const Value: TNotifyEvent);
    procedure CheckOwnRows;
    { The text of a cell from the cache or from OnGetCellText; False when it is
      not loaded or there is no such cell. }
    function FetchCell(const AColumn, ARow: Integer; out AText: string): Boolean;
    { What LookupRow compares: the line of a row. }
    function RowLine(const ARow: Integer): string;
    { The view of FNotifier, and what tells it that the view changed. }
    function GetVirtualView(out AFirst, ALast, ACount: Integer): Boolean;
    procedure QueueRange;
    procedure WriteCell(const AColumn, ARow: Integer; const Value: string; const AResort: Boolean);
    procedure RowsChanged(Sender: TObject);
    procedure SetRows(const Value: TStrings);
    function GetRows: TStrings;
    procedure SetDelimiter(const Value: Char);
    procedure EnsureData;
    procedure EnsureOrder;
    function GetCell(const AColumn, ARow: Integer): string;
    procedure SetCell(const AColumn, ARow: Integer; const Value: string);
    function GetSelectedRow: Integer;
    procedure SetSelectedRow(const Value: Integer);
    { tsmExtended: the selection as a flag per source row, to carry it over a
      new order of the rows. }
    function SelectionBySource(const ACount: Integer): TArray<Boolean>;
    procedure SetSelectionBySource(const AFlags: TArray<Boolean>; const AAnchor, ASelected: Integer);
    function JoinRow(const AValues: TArray<string>): string;
  protected
    procedure ColumnsChanged; override;
    procedure ViewChanged; override;
    procedure SortDone; override;
    function GetRowCount: Integer; override;
    function GetCellText(const AColumn, ARow: Integer): string; override;
    procedure ApplySort; override;
    /// <summary>In VirtualMode also needs OnSetCellText and a loaded cell.</summary>
    function CanEditCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer): Boolean; override;
    /// <summary>Writes Cells without sorting again: an edited row stays
    /// where it is until the next sort. In VirtualMode fires OnSetCellText and
    /// forgets the cached row.</summary>
    function SetCellValue(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const AValue: string): Boolean; override;
    procedure LookupOpened(const ARow: Integer); override;
    function LookupRow(out ARow: Integer): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Appends a row; returns its source index. Raises
    /// EInvalidOpException in VirtualMode (set RowCount).</summary>
    function AddRow(const AValues: array of string): Integer;
    /// <summary>Deletes a source row. Raises EInvalidOpException in VirtualMode
    /// (set RowCount and call RefreshData).</summary>
    procedure DeleteRow(const ARow: Integer);
    /// <summary>Removes all rows (the columns stay). In VirtualMode sets
    /// RowCount to 0; Rows stay as they are.</summary>
    procedure Clear;
    /// <summary>VirtualMode: the rows AFirst..ALast changed or have arrived:
    /// they are asked for again (OnGetCellText) when they are painted. The
    /// selection and the scroll position stay, OnRangeNeeded does not fire, so
    /// it is the call to make when the rows of OnRangeNeeded are loaded. An
    /// open edit in one of the rows is dropped. UI thread only.</summary>
    procedure InvalidateRows(const AFirst, ALast: Integer);
    /// <summary>VirtualMode: all the data changed (a filter, another order):
    /// forgets every cached row and asks for the range in view again
    /// (OnRangeNeeded, and OnLoadMore while HasMoreItems). The selected index
    /// and the scroll position stay as far as the rows reach. Not from
    /// OnRangeNeeded: it would fire again and again. UI thread only.</summary>
    procedure RefreshData;
    /// <summary>The cell has its data; False only in VirtualMode, while
    /// OnGetCellText says so (or when there is no such cell).</summary>
    function IsCellLoaded(const AColumn, ARow: Integer): Boolean; override;
    /// <summary>Source row shown at a display row (the same one in VirtualMode).</summary>
    function DisplayToSource(const ADisplayRow: Integer): Integer;
    /// <summary>Display row of a source row (-1 when out of range).</summary>
    function SourceToDisplay(const ASourceRow: Integer): Integer;
    /// <summary>Cell text by source row (the order rows were added in). In
    /// VirtualMode it reads OnGetCellText (empty while not loaded) and writes
    /// through OnSetCellText, without which a write raises
    /// EInvalidOpException.</summary>
    property Cells[const AColumn, ARow: Integer]: string read GetCell write SetCell;
    /// <summary>Selected source row, -1 when none.</summary>
    property SelectedRow: Integer read GetSelectedRow write SetSelectedRow;
    /// <summary>The selected rows from top to bottom, as display rows.</summary>
    function SelectedIndexes: TArray<Integer>;
    /// <summary>The selected rows from top to bottom, as source rows.</summary>
    function SelectedRows: TArray<Integer>;
    /// <summary>Selects the display rows AFrom..ATo (tsmExtended only); AKeep
    /// adds them to the selection. For cells see SelectCells.</summary>
    procedure SelectRange(const AFrom, ATo: Integer; const AKeep: Boolean = False);
  published
    /// <summary>The rows, one line each, cells separated by Delimiter. Not
    /// shown, but kept, in VirtualMode. Add many lines between
    /// Rows.BeginUpdate and Rows.EndUpdate, or with AddRow.</summary>
    property Rows: TStrings read GetRows write SetRows;
    /// <summary>The table keeps no rows: it has RowCount rows and asks
    /// OnGetCellText for the cells in view. Changing it clears the selection
    /// and scrolls to the top.</summary>
    property VirtualMode: Boolean read FVirtualMode write SetVirtualMode default False;
    /// <summary>Number of rows. Writable in VirtualMode; rows added at the end
    /// leave the cached ones, the selection and an open edit alone. Otherwise
    /// the number of Rows, and a value written waits for VirtualMode.</summary>
    property RowCount: Integer read GetRowCount write SetRowCount stored IsRowCountStored default 0;
    /// <summary>VirtualMode: more rows can be loaded behind the last one, so
    /// OnLoadMore fires (HasMoreItems of ISupportIncrementalLoading). Writing
    /// True again lets OnLoadMore fire once more, e.g. after a failed load.</summary>
    property HasMoreItems: Boolean read GetHasMoreItems write SetHasMoreItems default False;
    property Delimiter: Char read FDelimiter write SetDelimiter default ';';
    property RowColor;
    /// <summary>Compares two source rows for sorting (negative, 0, positive).
    /// Without a handler numbers compare as numbers, other text by
    /// CompareText; equal rows keep their source order.</summary>
    property OnCompare: TCWSFMXTableCompareEvent read FOnCompare write FOnCompare;
    property OnGetCellText: TCWSFMXTableGetCellTextEvent read FOnGetCellText write SetOnGetCellText;
    /// <summary>Without a handler no cell can be edited in VirtualMode.</summary>
    property OnSetCellText: TCWSFMXTableSetCellTextEvent read FOnSetCellText write FOnSetCellText;
    /// <summary>VirtualMode: the visible rows and one viewport before and
    /// after them, whenever that range changes (RangesChanged of
    /// IItemsRangeInfo). Fires from the message loop, at most every 100 ms
    /// while the table scrolls, the last range always. Load the rows and call
    /// InvalidateRows; loads of rows no longer in the range can be dropped.</summary>
    property OnRangeNeeded: TCWSFMXRangeNeededEvent read GetOnRangeNeeded write SetOnRangeNeeded;
    /// <summary>VirtualMode with HasMoreItems: the needed range reached the
    /// last row (or there are no rows yet). Fires once until RowCount changes,
    /// HasMoreItems is written or RefreshData runs. Load more rows, then raise
    /// RowCount, or set HasMoreItems False when there are none.</summary>
    property OnLoadMore: TNotifyEvent read GetOnLoadMore write SetOnLoadMore;
  end;

/// <summary>Initials of a name as the WinUI PersonPicture makes them
/// (InitialsGenerator): one trailing (), [] or {} group dropped, the first
/// letter of the first and of the last word, upper case; one word gives one
/// letter. Empty when the name is empty or not written in Latin, Greek or
/// Cyrillic letters (the avatar then shows the person glyph).</summary>
function WinUIInitials(const ADisplayName: string): string;

implementation

uses
  {$IFDEF MSWINDOWS}Winapi.Windows, FMX.Platform.Win,{$ENDIF}
  System.Math, System.Character, System.Generics.Defaults, System.Variants, FMX.Forms, FMX.Platform,
  CWSFMX.WinUI.TextBox, CWSFMX.WinUI.Animator;

{$IFDEF MSWINDOWS}
type
  // Winapi.Windows comes after FMX.Graphics here.
  TBitmap = FMX.Graphics.TBitmap;
{$ENDIF}

type
  /// <summary>Tells a queued picture fetch whether its table still exists.</summary>
  TTableAliveFlag = class(TInterfacedObject)
  public
    Alive: Boolean;
  end;

  /// <summary>The WinUI TextBox over an edited cell: Enter commits, Esc
  /// cancels, Tab / Shift+Tab commit and edit the next / previous editable
  /// cell, Up / Down commit and move the current row, losing the focus commits.</summary>
  TCWSFMXTableCellEditor = class(TCWSFMXTextBox)
  private
    FTable: TCWSFMXCustomTableView;
    function InActivation: Boolean;
  public
    procedure EditDialogKey(var Key: Word; Shift: TShiftState); override;
    procedure EditKeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure EditFocusChanged(const AFocused: Boolean); override;
  end;

{ TCWSFMXTableCellEditor }

function TCWSFMXTableCellEditor.InActivation: Boolean;
begin
  // A form that is deactivated takes the focus away for a while: no commit.
  Result := (Root is TCommonCustomForm) and
    (TFmxFormState.Activation in TCommonCustomForm(Root).FormState);
end;

procedure TCWSFMXTableCellEditor.EditDialogKey(var Key: Word; Shift: TShiftState);
begin
  if (FTable = nil) or not FTable.FEditing then
    Exit;
  case Key of
    vkReturn:
      begin
        Key := 0;
        FTable.EndEdit(True);
      end;
    vkEscape:
      begin
        Key := 0;
        FTable.EndEdit(False);
      end;
    vkTab:
      if Shift * [ssCtrl, ssAlt] = [] then
      begin
        Key := 0;
        FTable.EditNextCell(not (ssShift in Shift));
      end;
  end;
end;

procedure TCWSFMXTableCellEditor.EditKeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Row: Integer;
begin
  if (FTable = nil) or not FTable.FEditing or ((Key <> vkUp) and (Key <> vkDown)) then
    Exit;
  Row := FTable.FEditRow;
  if Key = vkUp then
    Dec(Row)
  else
    Inc(Row);
  Key := 0;
  KeyChar := #0;
  if FTable.EndEdit(True) then
  begin
    FTable.FFocusVisual := True;
    FTable.SetCurrent(Max(0, Row), True);
  end;
end;

procedure TCWSFMXTableCellEditor.EditFocusChanged(const AFocused: Boolean);
begin
  inherited;
  if not AFocused and (FTable <> nil) and FTable.FEditing and not FTable.FEditEnding and
    not InActivation then
    FTable.FinishEdit;
end;

function WinUIInitials(const ADisplayName: string): string;

  function IsStandard(const C: Char): Boolean;
  begin
    // Basic Latin to Latin Extended-B, IPA, Greek, Cyrillic, Latin Extended Additional.
    Result := (Ord(C) < $0250) or ((Ord(C) >= $0370) and (Ord(C) <= $052F)) or
      ((Ord(C) >= $1E00) and (Ord(C) <= $1EFF)) or ((Ord(C) >= $0300) and (Ord(C) <= $036F));
  end;

  function IsAsciiPunctuation(const C: Char): Boolean;
  begin
    Result := ((C >= '!') and (C <= '/')) or ((C >= ':') and (C <= '@')) or
      ((C >= '[') and (C <= '`')) or ((C >= '{') and (C <= '~'));
  end;

  function FirstFull(const AWord: string): string;
  var
    I: Integer;
  begin
    Result := '';
    I := 1;
    while (I <= Length(AWord)) and IsAsciiPunctuation(AWord[I]) do
      Inc(I);
    if I > Length(AWord) then
      Exit;
    Result := AWord[I];
    Inc(I);
    // The base letter keeps its combining marks.
    while (I <= Length(AWord)) and (Ord(AWord[I]) >= $0300) and (Ord(AWord[I]) <= $036F) do
    begin
      Result := Result + AWord[I];
      Inc(I);
    end;
    Result := Result.ToUpper;
  end;

var
  Name: string;
  Words: TArray<string>;
  Parts: TList<string>;
  W: string;
  I: Integer;
  Close, Open: Char;
begin
  Result := '';
  Name := Trim(ADisplayName);
  // One trailing group in brackets: "Jan Kowalski (IT)".
  if Name <> '' then
  begin
    Close := Name[Length(Name)];
    case Close of
      ')': Open := '(';
      ']': Open := '[';
      '}': Open := '{';
    else
      Open := #0;
    end;
    if Open <> #0 then
    begin
      I := Name.LastIndexOf(Open);
      if I >= 0 then
        Name := Trim(Copy(Name, 1, I));
    end;
  end;
  if Name = '' then
    Exit;
  for I := 1 to Min(3, Length(Name)) do
    if not IsStandard(Name[I]) then
      Exit;
  Words := Name.Split([' ']);
  Parts := TList<string>.Create;
  try
    for W in Words do
      if W <> '' then
        Parts.Add(W);
    if Parts.Count = 0 then
      Exit;
    Result := FirstFull(Parts[0]);
    if Parts.Count > 1 then
      Result := Result + FirstFull(Parts[Parts.Count - 1]);
  finally
    Parts.Free;
  end;
end;

const
  BarDropDelay = 250;         // see TCWSFMXScrollBox.LayoutBars
  OpacityDuration = 83;       // ScrollBarOpacityChangeDuration
  WheelDuration = 250;        // smooth wheel animation
  IdleInterval = 50;          // pointer polling; animations run on TCWSFMXAnimator
  KeyScrollStep = 48;         // Left / Right

function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

function Clamp01(const AValue: Single): Single; inline;
begin
  Result := EnsureRange(AValue, 0, 1);
end;

function PressedFromHover(const AHover: TAlphaColor): TAlphaColor;
const
  Shift = 0.2;    // 20 % toward black (light color) or white (dark color)
var
  C: TAlphaColorRec;
  Target: Byte;
begin
  // The pressed fill of a custom HoverColor: the same alpha, the RGB moved
  // toward black when the color is light, toward white when it is dark
  // (luminance 0.2126 R + 0.7152 G + 0.0722 B, threshold 140, the rule of
  // TextColor on a custom FillColor).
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

function EaseOutCubic(const AProgress: Single): Single;
var
  P: Single;
begin
  P := 1 - Clamp01(AProgress);
  Result := 1 - P * P * P;
end;

{ TCWSFMXTableCellButton }

constructor TCWSFMXTableCellButton.Create(Collection: TCollection);
begin
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  FImageIndex := -1;
  FVisible := True;
  FEnabled := True;
  FTextWidth := -1;
  inherited;
end;

destructor TCWSFMXTableCellButton.Destroy;
begin
  FreeAndNil(FIcon);
  inherited;
end;

procedure TCWSFMXTableCellButton.Assign(Source: TPersistent);
var
  S: TCWSFMXTableCellButton;
begin
  if Source is TCWSFMXTableCellButton then
  begin
    S := TCWSFMXTableCellButton(Source);
    FIcon.Assign(S.FIcon);
    FText := S.FText;
    FTextWidth := -1;
    FImageIndex := S.FImageIndex;
    FStyle := S.FStyle;
    FVisible := S.FVisible;
    FEnabled := S.FEnabled;
    FTag := S.FTag;
    FOnClick := S.FOnClick;
    Changed(False);
  end
  else
    inherited;
end;

function TCWSFMXTableCellButton.GetDisplayName: string;
begin
  Result := FText;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

function TCWSFMXTableCellButton.GetColumn: TCWSFMXTableColumn;
begin
  Result := nil;
  if (Collection is TOwnedCollection) and (TOwnedCollection(Collection).Owner is TCWSFMXTableColumn) then
    Result := TCWSFMXTableColumn(TOwnedCollection(Collection).Owner);
end;

function TCWSFMXTableCellButton.TextWidth: Single;
begin
  if FTextWidth < 0 then
    FTextWidth := MeasureWinUIText(FText, WinUIFontFamilyForSize(WinUIControlFontSize),
      WinUIControlFontSize, TFontWeight.Regular);
  Result := FTextWidth;
end;

procedure TCWSFMXTableCellButton.IconChanged(Sender: TObject);
begin
  Changed(False);
end;

procedure TCWSFMXTableCellButton.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXTableCellButton.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    FTextWidth := -1;
    Changed(False);
  end;
end;

procedure TCWSFMXTableCellButton.SetImageIndex(const Value: Integer);
begin
  if FImageIndex <> Max(-1, Value) then
  begin
    FImageIndex := Max(-1, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXTableCellButton.SetStyle(const Value: TCWSFMXTableButtonStyle);
begin
  if FStyle <> Value then
  begin
    FStyle := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableCellButton.SetVisible(const Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableCellButton.SetEnabled(const Value: Boolean);
begin
  if FEnabled <> Value then
  begin
    FEnabled := Value;
    Changed(False);
  end;
end;

{ TCWSFMXTableCellButtons }

function TCWSFMXTableCellButtons.Add: TCWSFMXTableCellButton;
begin
  Result := TCWSFMXTableCellButton(inherited Add);
end;

function TCWSFMXTableCellButtons.Add(const AGlyph, AText: string): TCWSFMXTableCellButton;
begin
  Result := Add;
  Result.Icon.Glyph := AGlyph;
  Result.Text := AText;
end;

function TCWSFMXTableCellButtons.GetItem(Index: Integer): TCWSFMXTableCellButton;
begin
  Result := TCWSFMXTableCellButton(inherited GetItem(Index));
end;

procedure TCWSFMXTableCellButtons.SetItem(Index: Integer; const Value: TCWSFMXTableCellButton);
begin
  inherited SetItem(Index, Value);
end;

procedure TCWSFMXTableCellButtons.Update(Item: TCollectionItem);
begin
  inherited;
  // A button changes the look (and the layout) of its column.
  if Owner is TCWSFMXTableColumn then
    TCWSFMXTableColumn(Owner).Changed(False);
end;

{ TCWSFMXTableColumn }

constructor TCWSFMXTableColumn.Create(Collection: TCollection);
begin
  FWidth := WinUITableColumnDefaultWidth;
  FMinWidth := WinUITableColumnMinWidth;
  FCanResize := True;
  FCanSort := True;
  FAlignment := TTextAlign.Leading;
  FVisible := True;
  FMaxValue := 100;
  FMaxRating := WinUITableRatingMax;
  FColor := TAlphaColors.Null;
  FUnsetColor := TAlphaColors.Null;
  FButtons := TCWSFMXTableCellButtons.Create(Self, TCWSFMXTableCellButton);
  FItems := TStringList.Create;
  TStringList(FItems).OnChange := ItemsChanged;
  inherited;
end;

destructor TCWSFMXTableColumn.Destroy;
begin
  FreeAndNil(FButtons);
  FreeAndNil(FItems);
  inherited;
end;

procedure TCWSFMXTableColumn.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

procedure TCWSFMXTableColumn.SetReadOnly(const Value: Boolean);
begin
  if FReadOnly <> Value then
  begin
    FReadOnly := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.ItemsChanged(Sender: TObject);
begin
  Changed(False);
end;

procedure TCWSFMXTableColumn.SetButtons(const Value: TCWSFMXTableCellButtons);
begin
  FButtons.Assign(Value);
end;

procedure TCWSFMXTableColumn.Assign(Source: TPersistent);
var
  S: TCWSFMXTableColumn;
begin
  if Source is TCWSFMXTableColumn then
  begin
    S := TCWSFMXTableColumn(Source);
    FHeader := S.FHeader;
    FWidth := S.FWidth;
    FMinWidth := S.FMinWidth;
    FMaxWidth := S.FMaxWidth;
    FCanResize := S.FCanResize;
    FCanSort := S.FCanSort;
    FSortCycle := S.FSortCycle;
    FAlignment := S.FAlignment;
    FVisible := S.FVisible;
    FStretch := S.FStretch;
    FTag := S.FTag;
    FKind := S.FKind;
    FMinValue := S.FMinValue;
    FMaxValue := S.FMaxValue;
    FMaxRating := S.FMaxRating;
    FShowText := S.FShowText;
    FColor := S.FColor;
    FImageSize := S.FImageSize;
    FButtons.Assign(S.FButtons);
    FReadOnly := S.FReadOnly;
    FItems.Assign(S.FItems);
    FHalfRating := S.FHalfRating;
    FCanClearRating := S.FCanClearRating;
    FUnsetColor := S.FUnsetColor;
    Changed(False);
  end
  else
    inherited;
end;

procedure TCWSFMXTableColumn.SetKind(const Value: TCWSFMXTableCellKind);
begin
  if FKind <> Value then
  begin
    FKind := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetMinValue(const Value: Double);
begin
  if not SameValue(FMinValue, Value) then
  begin
    FMinValue := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetMaxValue(const Value: Double);
begin
  if not SameValue(FMaxValue, Value) then
  begin
    FMaxValue := Value;
    Changed(False);
  end;
end;

function TCWSFMXTableColumn.IsMinValueStored: Boolean;
begin
  Result := not SameValue(FMinValue, 0);
end;

function TCWSFMXTableColumn.IsMaxValueStored: Boolean;
begin
  Result := not SameValue(FMaxValue, 100);
end;

procedure TCWSFMXTableColumn.SetMaxRating(const Value: Integer);
var
  V: Integer;
begin
  V := EnsureRange(Value, 1, WinUITableRatingLimit);
  if FMaxRating <> V then
  begin
    FMaxRating := V;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetHalfRating(const Value: Boolean);
begin
  if FHalfRating <> Value then
  begin
    FHalfRating := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetUnsetColor(const Value: TAlphaColor);
begin
  if FUnsetColor <> Value then
  begin
    FUnsetColor := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetShowText(const Value: Boolean);
begin
  if FShowText <> Value then
  begin
    FShowText := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetColor(const Value: TAlphaColor);
begin
  if FColor <> Value then
  begin
    FColor := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetImageSize(const Value: Integer);
begin
  if FImageSize <> Max(0, Value) then
  begin
    FImageSize := Max(0, Value);
    Changed(False);
  end;
end;

function TCWSFMXTableColumn.GetDisplayName: string;
begin
  if FHeader <> '' then
    Result := FHeader
  else
    Result := inherited GetDisplayName;
end;

function TCWSFMXTableColumn.GetTable: TCWSFMXCustomTableView;
begin
  if (Collection <> nil) and (Collection.Owner is TCWSFMXCustomTableView) then
    Result := TCWSFMXCustomTableView(Collection.Owner)
  else
    Result := nil;
end;

function TCWSFMXTableColumn.GetSortDirection: TCWSFMXTableSortDirection;
begin
  if (Table <> nil) and (Table.SortColumn = Index) then
    Result := Table.SortDirection
  else
    Result := tsdNone;
end;

function TCWSFMXTableColumn.ClampWidth(const AValue: Integer): Integer;
begin
  Result := Max(AValue, Max(1, FMinWidth));
  if FMaxWidth > 0 then
    Result := Min(Result, Max(FMaxWidth, FMinWidth));
end;

procedure TCWSFMXTableColumn.SetHeader(const Value: string);
begin
  if FHeader <> Value then
  begin
    FHeader := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetWidth(const Value: Integer);
begin
  if FWidth <> Value then
  begin
    FWidth := Max(1, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetMinWidth(const Value: Integer);
begin
  if FMinWidth <> Value then
  begin
    FMinWidth := Max(1, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetMaxWidth(const Value: Integer);
begin
  if FMaxWidth <> Value then
  begin
    FMaxWidth := Max(0, Value);
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetAlignment(const Value: TTextAlign);
begin
  if FAlignment <> Value then
  begin
    FAlignment := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetVisible(const Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXTableColumn.SetStretch(const Value: Boolean);
begin
  if FStretch <> Value then
  begin
    FStretch := Value;
    Changed(False);
  end;
end;

{ TCWSFMXTableColumns }

function TCWSFMXTableColumns.Add: TCWSFMXTableColumn;
begin
  Result := TCWSFMXTableColumn(inherited Add);
end;

function TCWSFMXTableColumns.Add(const AHeader: string; const AWidth: Integer): TCWSFMXTableColumn;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Header := AHeader;
    Result.Width := AWidth;
  finally
    EndUpdate;
  end;
end;

function TCWSFMXTableColumns.GetItem(Index: Integer): TCWSFMXTableColumn;
begin
  Result := TCWSFMXTableColumn(inherited GetItem(Index));
end;

procedure TCWSFMXTableColumns.SetItem(Index: Integer; const Value: TCWSFMXTableColumn);
begin
  inherited SetItem(Index, Value);
end;

procedure TCWSFMXTableColumns.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TCWSFMXCustomTableView then
    TCWSFMXCustomTableView(Owner).ColumnsChanged;
end;

{ TCWSFMXCustomTableView }

constructor TCWSFMXCustomTableView.Create(AOwner: TComponent);
begin
  inherited;
  FSelection := TCWSFMXIndexRanges.Create;
  FAnchorIndex := -1;
  FAnchorColumn := -1;
  FColumns := CreateColumns;
  FDensity := tdStandard;
  FGridLines := tglAll;
  FSelectionMode := tsmSingle;
  FReadOnly := True;
  FLookupColumn := -1;
  FLookupRow := -1;
  FCurrentColumn := -1;
  FEditColumn := -1;
  FEditRow := -1;
  FShowHeader := True;
  FCanUserSortColumns := True;
  FCanUserResizeColumns := True;
  FRowColor := TAlphaColors.Null;
  FAlternatingRowColor := TAlphaColors.Null;
  FHoverColor := TAlphaColors.Null;
  FAccentColor := TAlphaColors.Null;
  FSelectedIndex := -1;
  FCurrentIndex := -1;
  FSortColumn := -1;
  FHoverRow := -1;
  FHoverHeader := -1;
  FPressedRow := -1;
  FPressedHeader := -1;
  FHoverColumn := -1;
  FHoverElement := -1;
  FPressedColumn := -1;
  FPressedElement := -1;
  FResizeColumn := -1;
  FSmoothScrolling := True;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  AutoCapture := True;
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
  SetBounds(Position.X, Position.Y, WinUITableDefaultWidth, WinUITableDefaultHeight);
  FAlive := TTableAliveFlag.Create;
  TTableAliveFlag(FAlive as TObject).Alive := True;
  FImageCache := TObjectDictionary<string, TBitmap>.Create([doOwnsValues]);
  // IgnoreIndex: every change of the list repaints, not only one index.
  FImageLink := TImageLink.Create;
  FImageLink.IgnoreIndex := True;
  FImageLink.OnChange := ImagesChanged;
end;

destructor TCWSFMXCustomTableView.Destroy;
begin
  {$IFDEF MSWINDOWS}
  if FLookupPopup <> nil then
  begin
    FLookupPopup.OnSelect := nil;
    FLookupPopup.OnClosed := nil;
    FLookupPopup.Close;
    FreeAndNil(FLookupPopup);
  end;
  {$ENDIF}
  // The editor goes with the children; nothing may be written from its exit.
  FEditing := False;
  if FEditor <> nil then
    TCWSFMXTableCellEditor(FEditor).FTable := nil;
  TTableAliveFlag(FAlive as TObject).Alive := False;
  FAlive := nil;
  TCWSFMXAnimator.Unsubscribe(AnimTick);
  FreeAndNil(FTimer);
  FImageLink.Free;
  FImageCache.Free;
  FreeAndNil(FSelection);
  FLayout.Free;
  FColumns.Free;
  inherited;
end;

procedure TCWSFMXCustomTableView.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FImages) then
    Images := nil;
end;

procedure TCWSFMXCustomTableView.SetImages(const Value: TCustomImageList);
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

procedure TCWSFMXCustomTableView.ImagesChanged(Sender: TObject);
begin
  ClearImageCache;
  Repaint;
end;

procedure TCWSFMXCustomTableView.ClearImageCache;
begin
  if FImageCache <> nil then
    FImageCache.Clear;
end;

function TCWSFMXCustomTableView.CachedImage(const AIndex: Integer; const ASize: TSizeF): TBitmap;
var
  Key: string;
  AliveRef: IInterface;
begin
  Result := nil;
  if (FImages = nil) or (AIndex < 0) or (AIndex >= FImages.Count) or (ASize.Width < 1) then
    Exit;
  if FImageCacheGeneration <> CWSFMXBitmapGeneration then
  begin
    FImageCacheGeneration := CWSFMXBitmapGeneration;
    FImageCache.Clear;
  end;
  Key := Format('%d:%d:%d', [AIndex, Round(ASize.Width), Round(ASize.Height)]);
  if FImageCache.TryGetValue(Key, Result) then
    Exit; // nil while asked for (or when the list had no picture)
  FImageCache.Add(Key, nil);
  if FImageQueued then
    Exit;
  // TCustomImageList.Bitmap draws in a scene of its own, which would end the
  // scene of this paint: every picture asked for is taken after the paint.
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
      // AliveRef keeps the flag alive even when the table is gone by now.
      if not TTableAliveFlag(AliveRef as TObject).Alive then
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

procedure TCWSFMXCustomTableView.DrawPicture(const ABitmap: TBitmap; const ABox: TRectF;
  const AOpacity: Single);
var
  Scale: Single;
  Dst: TRectF;
begin
  if (ABitmap = nil) or ABitmap.IsEmpty or ABox.IsEmpty then
    Exit;
  // The whole picture in the box, aspect ratio kept, on whole pixels.
  Scale := Min(ABox.Width / ABitmap.Width, ABox.Height / ABitmap.Height);
  Dst := TRectF.Create(0, 0, ABitmap.Width * Scale, ABitmap.Height * Scale);
  Dst.Offset(ABox.Left + Round((ABox.Width - Dst.Width) / 2),
    ABox.Top + Round((ABox.Height - Dst.Height) / 2));
  Canvas.DrawBitmap(ABitmap, TRectF.Create(0, 0, ABitmap.Width, ABitmap.Height), Dst, AOpacity, False);
end;

function TCWSFMXCustomTableView.CreateColumns: TCWSFMXTableColumns;
begin
  Result := TCWSFMXTableColumns.Create(Self, TCWSFMXTableColumn);
end;

procedure TCWSFMXCustomTableView.BeginUpdate;
begin
  inherited;
  Inc(FUpdateCount);
end;

procedure TCWSFMXCustomTableView.EndUpdate;
begin
  inherited;
  if FUpdateCount > 0 then
  begin
    Dec(FUpdateCount);
    if FUpdateCount = 0 then
      DataChanged;
  end;
end;

function TCWSFMXCustomTableView.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    if TAlphaColorRec(FAccentColor).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark,
        TCWSFMXAccentColors.FromColor(FAccentColor));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXCustomTableView.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
  FVBar.Repaint;
  FHBar.Repaint;
end;

procedure TCWSFMXCustomTableView.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCustomTableView.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCustomTableView.Loaded;
begin
  inherited;
  FPaletteValid := False;
  FLayoutValid := False;
  DataChanged;
end;

procedure TCWSFMXCustomTableView.Resize;
begin
  inherited;
  FLayoutValid := False;
  LayoutBars;
  // Keep the offsets in range after the viewport grew.
  ClampScroll;
  PlaceEditor;
  ViewChanged;
end;

procedure TCWSFMXCustomTableView.ClampScroll;
var
  Pos, Range, Viewport, Extent: Double;
begin
  GetScrollMetrics(True, Pos, Range, Viewport, Extent);
  FScrollY := EnsureRange(FScrollY, 0, Range);
  GetScrollMetrics(False, Pos, Range, Viewport, Extent);
  FScrollX := EnsureRange(FScrollX, 0, Range);
end;

procedure TCWSFMXCustomTableView.ColumnsChanged;
var
  I: Integer;
begin
  CloseLookup;
  FLayoutValid := False;
  if FSortColumn >= FColumns.Count then
  begin
    FSortColumn := -1;
    FSortDirection := tsdNone;
  end;
  if FCurrentColumn >= FColumns.Count then
    FCurrentColumn := -1;
  if FAnchorColumn >= FColumns.Count then
    FAnchorColumn := -1;
  for I := High(FCellColumns) downto 0 do
    if FCellColumns[I] >= FColumns.Count then
      Delete(FCellColumns, I, 1);
  if csLoading in ComponentState then
    Exit;
  LayoutBars;
  ClampScroll;
  // A resized column moves the editor; a removed or hidden one closes it.
  PlaceEditor;
  Repaint;
end;

procedure TCWSFMXCustomTableView.DataChanged;
var
  Count: Integer;
begin
  if (FUpdateCount > 0) or (csLoading in ComponentState) then
    Exit;
  Count := GetRowCount;
  if FSelectedIndex >= Count then
    FSelectedIndex := -1;
  if FCurrentIndex >= Count then
    FCurrentIndex := Count - 1;
  if FSelection.Truncate(Count) and (FSelectedIndex < 0) then
    FSelectedIndex := FSelection.FirstIndex;
  if FAnchorIndex >= Count then
    FAnchorIndex := -1;
  if not FRowsAppended then
  begin
    FPressedRow := -1;
    FPressedColumn := -1;
    FPressedElement := -1;
  end;
  LayoutBars;
  ClampScroll;
  { Rows that change under an open editor may put another row at its place:
    the edit is dropped (its own write is not such a change). }
  if FEditing and not FEditCommitting and not FRowsAppended then
    EndEdit(False);
  UpdateHover;
  Repaint;
  ViewChanged;
end;

procedure TCWSFMXCustomTableView.SetColumns(const Value: TCWSFMXTableColumns);
begin
  FColumns.Assign(Value);
end;

procedure TCWSFMXCustomTableView.SetDensity(const Value: TCWSFMXTableDensity);
begin
  if FDensity <> Value then
  begin
    FDensity := Value;
    DataChanged;
  end;
end;

procedure TCWSFMXCustomTableView.SetGridLines(const Value: TCWSFMXTableGridLines);
begin
  if FGridLines <> Value then
  begin
    FGridLines := Value;
    DataChanged;
  end;
end;

procedure TCWSFMXCustomTableView.SetSelectionMode(const Value: TCWSFMXTableSelectionMode);
var
  Old: TCWSFMXTableSelectionMode;
begin
  if FSelectionMode <> Value then
  begin
    Old := FSelectionMode;
    FSelectionMode := Value;
    FDragSelecting := False;
    BeginSelect;
    try
      SelectionModeChanged(Old);
      if FSelectionUnit = tsuCell then
        KeepOneCellColumn;
    finally
      EndSelect;
    end;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.SelectionModeChanged(const AOld: TCWSFMXTableSelectionMode);
var
  Several: Boolean;
begin
  Several := FSelection.Count > 1;
  FSelection.Clear;
  FAnchorIndex := -1;
  if FSelectionMode = tsmNone then
    SelectedIndex := -1
  else if FSelectionMode = tsmExtended then
  begin
    FSelection.Add(FSelectedIndex);
    FAnchorIndex := FSelectedIndex;
  end
  else if Several then
    // Only SelectedIndex is left of several rows.
    SelectionChanged;
end;

function TCWSFMXCustomTableView.IsRowSelected(const ARow: Integer): Boolean;
begin
  if FSelectionMode = tsmExtended then
    Result := FSelection.Contains(ARow)
  else
    Result := (ARow >= 0) and (ARow = FSelectedIndex);
end;

function TCWSFMXCustomTableView.GetSelectedCount: Integer;
begin
  if FSelectionMode = tsmExtended then
    Result := FSelection.Count
  else
    Result := Ord(FSelectedIndex >= 0);
end;

function TCWSFMXCustomTableView.MarksCurrentRow: Boolean;
begin
  Result := False;
end;

procedure TCWSFMXCustomTableView.SetSelectedIndexRaw(const AIndex: Integer);
begin
  FSelectedIndex := AIndex;
end;

function TCWSFMXCustomTableView.GetSelectionRanges: TArray<TCWSFMXIndexRange>;
var
  I: Integer;
begin
  SetLength(Result, FSelection.RangeCount);
  for I := 0 to High(Result) do
    Result[I] := FSelection[I];
end;

procedure TCWSFMXCustomTableView.SelectionEdited(const ABefore: TArray<TCWSFMXIndexRange>;
  const AIndex: Integer);
var
  I: Integer;
  Same: Boolean;
begin
  if FSelection.Contains(AIndex) then
    FSelectedIndex := AIndex
  else
    FSelectedIndex := FSelection.FirstIndex;
  Same := Length(ABefore) = FSelection.RangeCount;
  if Same then
    for I := 0 to High(ABefore) do
      if (ABefore[I].First <> FSelection[I].First) or (ABefore[I].Last <> FSelection[I].Last) then
      begin
        Same := False;
        Break;
      end;
  Repaint;
  if not Same then
    SelectionChanged;
end;

procedure TCWSFMXCustomTableView.PickRow(const AIndex: Integer; const AShift: TShiftState;
  const ASelect: Boolean);
var
  Before: TArray<TCWSFMXIndexRange>;
begin
  if not ASelect or (AIndex < 0) or (AIndex >= GetRowCount) then
    Exit;
  Before := GetSelectionRanges;
  if (ssShift in AShift) and (FAnchorIndex >= 0) then
  begin
    if not (ssCtrl in AShift) then
      FSelection.Clear;
    FSelection.AddRange(Min(FAnchorIndex, AIndex), Max(FAnchorIndex, AIndex));
  end
  else
  begin
    if not (ssCtrl in AShift) then
    begin
      FSelection.Clear;
      FSelection.Add(AIndex);
    end
    else if not FSelection.Remove(AIndex) then
      FSelection.Add(AIndex);
    FAnchorIndex := AIndex;
  end;
  SelectionEdited(Before, AIndex);
end;

procedure TCWSFMXCustomTableView.SelectAllRows;
var
  Before: TArray<TCWSFMXIndexRange>;
begin
  if (FSelectionMode <> tsmExtended) or (GetRowCount = 0) then
    Exit;
  Before := GetSelectionRanges;
  FSelection.AddRange(0, GetRowCount - 1);
  SelectionEdited(Before, FCurrentIndex);
end;

procedure TCWSFMXCustomTableView.ClearSelection;
var
  Before: TArray<TCWSFMXIndexRange>;
begin
  if FSelectionMode <> tsmExtended then
  begin
    SelectedIndex := -1;
    Exit;
  end;
  Before := GetSelectionRanges;
  FSelection.Clear;
  FAnchorIndex := -1;
  SelectionEdited(Before, -1);
end;

{ Cells (SelectionUnit = tsuCell) }

procedure TCWSFMXCustomTableView.BeginSelect;
begin
  Inc(FSelectLock);
end;

procedure TCWSFMXCustomTableView.EndSelect;
begin
  Dec(FSelectLock);
  if (FSelectLock = 0) and FSelectPending then
  begin
    FSelectPending := False;
    SelectionChanged;
  end;
end;

procedure TCWSFMXCustomTableView.SetSelectionUnit(const Value: TCWSFMXTableSelectionUnit);
begin
  if FSelectionUnit = Value then
    Exit;
  FinishEdit;
  BeginSelect;
  try
    FSelectionUnit := Value;
    FDragSelecting := False;
    FAnchorColumn := -1;
    FCellColumns := nil;
    FColumnsPicked := False;
    if FSelectionMode = tsmExtended then
      ClearSelection
    else
      KeepOneCellColumn;
  finally
    EndSelect;
  end;
  Repaint;
end;

procedure TCWSFMXCustomTableView.SetCellColumns(const Value: TArray<Integer>);
var
  I: Integer;
  Same: Boolean;
begin
  Same := Length(Value) = Length(FCellColumns);
  if Same then
    for I := 0 to High(Value) do
      Same := Same and (Value[I] = FCellColumns[I]);
  if Same then
    Exit;
  FCellColumns := Value;
  Repaint;
  SelectionChanged;
end;

procedure TCWSFMXCustomTableView.NeedCellColumn;
begin
  if (FSelectionUnit <> tsuCell) or (Length(FCellColumns) > 0) then
    Exit;
  EnsureLayout;
  if Length(FVisCols) = 0 then
    Exit;
  if VisibleIndexOf(FCurrentColumn) < 0 then
    FCurrentColumn := FVisCols[0];
  FCellColumns := [FCurrentColumn];
  FAnchorColumn := FCurrentColumn;
  FColumnsPicked := False;
end;

procedure TCWSFMXCustomTableView.KeepOneCellColumn;
begin
  FCellColumns := nil;
  FColumnsPicked := False;
  if SelectedCount > 0 then
    NeedCellColumn;
end;

function TCWSFMXCustomTableView.ColumnRange(const AFrom, ATo: Integer): TArray<Integer>;
var
  First, Last: Integer;
begin
  // In the order of the screen; a hidden end counts as the other one.
  First := VisibleIndexOf(AFrom);
  Last := VisibleIndexOf(ATo);
  if First < 0 then
    First := Last;
  if Last < 0 then
    Last := First;
  if First < 0 then
    Exit(nil);
  Result := Copy(FVisCols, Min(First, Last), Abs(Last - First) + 1);
end;

procedure TCWSFMXCustomTableView.SetCurrentCell(const AColumn, ARow: Integer;
  const AShift: TShiftState; const AShow: Boolean);
var
  Shift: TShiftState;
begin
  if (GetRowCount = 0) or (VisibleIndexOf(AColumn) < 0) then
    Exit;
  FinishEdit;
  Shift := [];
  if (FSelectionMode = tsmExtended) and (ssShift in AShift) then
    Shift := [ssShift];
  BeginSelect;
  try
    if (Shift = []) or (FAnchorColumn < 0) or (SelectedCount = 0) then
    begin
      FAnchorColumn := AColumn;
      if (Shift <> []) and (VisibleIndexOf(FCurrentColumn) >= 0) then
        FAnchorColumn := FCurrentColumn;
    end;
    FCurrentColumn := AColumn;
    FColumnsPicked := False;
    if FSelectionMode <> tsmNone then
      SetCellColumns(ColumnRange(FAnchorColumn, AColumn));
    SetCurrent(ARow, True, Shift);
  finally
    EndSelect;
  end;
  if AShow then
    ScrollToVisibleColumn(VisibleIndexOf(AColumn));
end;

procedure TCWSFMXCustomTableView.SelectForEdit(const AColumn, ARow: Integer);
begin
  if FSelectionUnit = tsuCell then
    SetCurrentCell(AColumn, ARow, [])
  else
    SetCurrent(ARow, True);
end;

function TCWSFMXCustomTableView.CanPickColumn(const AColumn: TCWSFMXTableColumn): Boolean;
begin
  Result := (FSelectionUnit = tsuCell) and (FSelectionMode = tsmExtended) and
    not (FCanUserSortColumns and AColumn.CanSort);
end;

procedure TCWSFMXCustomTableView.PickColumn(const AColumn: Integer; const AShift: TShiftState);
var
  Cols: TArray<Integer>;
  I: Integer;
begin
  if FColumnsPicked and (ssShift in AShift) and (FAnchorColumn >= 0) then
  begin
    I := FAnchorColumn;
    SelectColumns(I, AColumn, ssCtrl in AShift);
    FAnchorColumn := I;
    Exit;
  end;
  if FColumnsPicked and (ssCtrl in AShift) and IsCellSelected(AColumn, Max(0, FCurrentIndex)) then
  begin
    // Ctrl on a selected column takes it out.
    Cols := nil;
    for I in FCellColumns do
      if I <> AColumn then
        Cols := Cols + [I];
    if Cols = nil then
      ClearSelection
    else
      SetCellColumns(Cols);
    FCurrentColumn := AColumn;
    FAnchorColumn := AColumn;
    Exit;
  end;
  SelectColumns(AColumn, AColumn, ssCtrl in AShift);
end;

procedure TCWSFMXCustomTableView.SelectColumns(const AFrom, ATo: Integer; const AKeep: Boolean);
var
  Cols, Added: TArray<Integer>;
  Col: Integer;
begin
  if (FSelectionUnit <> tsuCell) or (FSelectionMode <> tsmExtended) or (GetRowCount = 0) then
    Exit;
  Added := ColumnRange(AFrom, ATo);
  if Added = nil then
    Exit;
  FinishEdit;
  BeginSelect;
  try
    if AKeep and FColumnsPicked and (SelectedCount > 0) then
    begin
      // In the order of the screen.
      Cols := nil;
      for Col in FVisCols do
        if TArray.Contains<Integer>(FCellColumns, Col) or TArray.Contains<Integer>(Added, Col) then
          Cols := Cols + [Col];
    end
    else
      Cols := Added;
    SetCellColumns(Cols);
    SelectAllRows;
    FColumnsPicked := True;
    FCurrentColumn := ATo;
    FAnchorColumn := AFrom;
  finally
    EndSelect;
  end;
  Repaint;
end;

procedure TCWSFMXCustomTableView.SelectAll;
begin
  if (FSelectionMode <> tsmExtended) or (GetRowCount = 0) then
    Exit;
  BeginSelect;
  try
    if FSelectionUnit = tsuCell then
    begin
      EnsureLayout;
      SetCellColumns(Copy(FVisCols));
      FColumnsPicked := True;
    end;
    SelectAllRows;
  finally
    EndSelect;
  end;
end;

procedure TCWSFMXCustomTableView.SelectCells(const AFromColumn, AFromRow, AToColumn, AToRow: Integer);
begin
  if (FSelectionUnit <> tsuCell) or (FSelectionMode = tsmNone) or (VisibleIndexOf(AFromColumn) < 0) or
    (VisibleIndexOf(AToColumn) < 0) then
    Exit;
  BeginSelect;
  try
    SetCurrentCell(AFromColumn, AFromRow, []);
    if (FSelectionMode = tsmExtended) and ((AFromColumn <> AToColumn) or (AFromRow <> AToRow)) then
      SetCurrentCell(AToColumn, AToRow, [ssShift]);
  finally
    EndSelect;
  end;
end;

function TCWSFMXCustomTableView.IsCellSelected(const AColumn, ARow: Integer): Boolean;
begin
  Result := ((FSelectionUnit = tsuRow) or TArray.Contains<Integer>(FCellColumns, AColumn)) and
    IsRowSelected(ARow);
end;

function TCWSFMXCustomTableView.SelectedColumns: TArray<Integer>;
var
  Col: Integer;
begin
  Result := nil;
  if SelectedCount = 0 then
    Exit;
  EnsureLayout;
  if FSelectionUnit = tsuRow then
    Exit(Copy(FVisCols));
  for Col in FVisCols do
    if TArray.Contains<Integer>(FCellColumns, Col) then
      Result := Result + [Col];
end;

function TCWSFMXCustomTableView.SelectedCellCount: Int64;
begin
  Result := Int64(SelectedCount) * Length(SelectedColumns);
end;

procedure TCWSFMXCustomTableView.ReadSelectedRows(const AColumns: TArray<Integer>;
  const AProc: TProc<TArray<string>>);

  procedure ReadRow(const ARow: Integer);
  var
    Texts: TArray<string>;
    I: Integer;
  begin
    SetLength(Texts, Length(AColumns));
    for I := 0 to High(AColumns) do
      Texts[I] := GetCellText(AColumns[I], ARow);
    AProc(Texts);
  end;

var
  Range: TCWSFMXIndexRange;
  Row: Integer;
begin
  if FSelectionMode <> tsmExtended then
  begin
    if FSelectedIndex >= 0 then
      ReadRow(FSelectedIndex);
    Exit;
  end;
  // A copy: OnGetCellText may change the selection.
  for Range in GetSelectionRanges do
    for Row := Range.First to Range.Last do
      ReadRow(Row);
end;

function TCWSFMXCustomTableView.SelectionText: string;
var
  Cols: TArray<Integer>;
  Builder: TStringBuilder;
  One: Boolean;
begin
  Cols := SelectedColumns;
  if Cols = nil then
    Exit('');
  One := SelectedCellCount = 1;
  Builder := TStringBuilder.Create;
  try
    ReadSelectedRows(Cols,
      procedure(ATexts: TArray<string>)
      var
        I: Integer;
        Text: string;
      begin
        for I := 0 to High(ATexts) do
        begin
          if I > 0 then
            Builder.Append(#9);
          Text := ATexts[I];
          if not One and (Text.IndexOfAny([#9, #10, #13]) >= 0) then
            Text := '"' + Text.Replace('"', '""') + '"';
          Builder.Append(Text);
        end;
        if not One then
          Builder.Append(sLineBreak);
      end);
    Result := Builder.ToString;
  finally
    Builder.Free;
  end;
end;

function TCWSFMXCustomTableView.CopyToClipboard: Boolean;
var
  Clipboard: IFMXClipboardService;
begin
  Result := (SelectedCellCount > 0) and
    TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, Clipboard);
  if Result then
    Clipboard.SetClipboard(SelectionText);
end;

function TCWSFMXCustomTableView.CellKeyDown(const AKey: Word; const AShift: TShiftState;
  const APage: Integer): Boolean;
var
  Col, Row, LastRow: Integer;
begin
  Result := False;
  if ssAlt in AShift then
    Exit;
  if ssCtrl in AShift then
    case AKey of
      vkA:
        begin
          if ssShift in AShift then
            Exit;
          SelectAll;
          Exit(FSelectionMode = tsmExtended);
        end;
      vkC, vkInsert:
        Exit(not (ssShift in AShift) and CopyToClipboard);
    end;
  if not (AKey in [vkUp, vkDown, vkLeft, vkRight, vkPrior, vkNext, vkHome, vkEnd, vkSpace]) then
    Exit;
  EnsureLayout;
  LastRow := GetRowCount - 1;
  if (LastRow < 0) or (Length(FVisCols) = 0) then
    Exit;
  Col := VisibleIndexOf(FCurrentColumn);
  Row := Max(0, FCurrentIndex);
  if Col < 0 then
    // No current cell yet: the first key goes to one.
    Col := 0
  else
    case AKey of
      vkUp: Dec(Row);
      vkDown: Row := Min(Row, LastRow - 1) + 1;
      vkLeft: Dec(Col);
      vkRight: Inc(Col);
      vkPrior: Dec(Row, APage);
      vkNext: Inc(Row, Min(APage, LastRow - Row));
      vkHome:
        begin
          Col := 0;
          if ssCtrl in AShift then
            Row := 0;
        end;
      vkEnd:
        begin
          Col := High(FVisCols);
          if ssCtrl in AShift then
            Row := LastRow;
        end;
    end;
  SetCurrentCell(FVisCols[EnsureRange(Col, 0, High(FVisCols))], EnsureRange(Row, 0, LastRow), AShift);
  Result := True;
end;

function TCWSFMXCustomTableView.SelectedCellColor: TAlphaColor;
begin
  if AbsoluteEnabled then
    Result := Palette.Accent.Base
  else
    Result := Palette.AccentFillDisabled;
end;

procedure TCWSFMXCustomTableView.PaintCellEdges(const AVisibleColumn, ARow: Integer;
  const ACell: TRectF; const AClipLeft, AOpacity: Single);
var
  R: TRectF;

  procedure Edge(const ALeft, ATop, ARight, ABottom: Single);
  begin
    if ARight > ALeft then
      Canvas.FillRect(TRectF.Create(ALeft, ATop, ARight, ABottom), 0, 0, [], AOpacity);
  end;

  function Selected(const AColumn, ADisplayRow: Integer): Boolean;
  begin
    Result := (AColumn >= 0) and (AColumn <= High(FVisCols)) and
      IsCellSelected(FVisCols[AColumn], ADisplayRow);
  end;

begin
  // The edge of the selected block: the sides with no selected neighbour.
  R := ACell;
  R.Left := Max(R.Left, AClipLeft);
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := SelectedCellColor;
  if not Selected(AVisibleColumn, ARow - 1) then
    Edge(R.Left, R.Top, R.Right, R.Top + 1);
  if not Selected(AVisibleColumn, ARow + 1) then
    Edge(R.Left, R.Bottom - 1, R.Right, R.Bottom);
  if (ACell.Left >= AClipLeft) and not Selected(AVisibleColumn - 1, ARow) then
    Edge(R.Left, R.Top, R.Left + 1, R.Bottom);
  if not Selected(AVisibleColumn + 1, ARow) then
    Edge(Max(R.Left, R.Right - 1), R.Top, R.Right, R.Bottom);
end;

procedure TCWSFMXCustomTableView.SetShowHeader(const Value: Boolean);
begin
  if FShowHeader <> Value then
  begin
    FShowHeader := Value;
    DataChanged;
  end;
end;

procedure TCWSFMXCustomTableView.SetFrozenColumns(const Value: Integer);
begin
  if FFrozenColumns <> Max(0, Value) then
  begin
    FFrozenColumns := Max(0, Value);
    FLayoutValid := False;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.SetAutoFitColumns(const Value: Boolean);
begin
  if FAutoFitColumns <> Value then
  begin
    FAutoFitColumns := Value;
    FLayoutValid := False;
    if csLoading in ComponentState then
      Exit;
    LayoutBars;
    ClampScroll;
    PlaceEditor;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.SetAlternatingRows(const Value: Boolean);
begin
  if FAlternatingRows <> Value then
  begin
    FAlternatingRows := Value;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
begin
  if AField <> Value then
  begin
    AField := Value;
    FPaletteValid := False;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.SetRowColor(const Value: TAlphaColor);
begin
  SetColorOverride(FRowColor, Value);
end;

procedure TCWSFMXCustomTableView.SetAlternatingRowColor(const Value: TAlphaColor);
begin
  SetColorOverride(FAlternatingRowColor, Value);
end;

procedure TCWSFMXCustomTableView.SetHoverColor(const Value: TAlphaColor);
begin
  SetColorOverride(FHoverColor, Value);
end;

procedure TCWSFMXCustomTableView.SetAccentColor(const Value: TAlphaColor);
begin
  SetColorOverride(FAccentColor, Value);
end;

procedure TCWSFMXCustomTableView.SetEmptyText(const Value: string);
begin
  if FEmptyText <> Value then
  begin
    FEmptyText := Value;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.SetSelectedIndex(const Value: Integer);
var
  V: Integer;
begin
  if FSelectionUnit = tsuCell then
    if FSelectionMode = tsmExtended then
      FCellColumns := nil;
  V := Value;
  if (V < 0) or (V >= GetRowCount) or (FSelectionMode = tsmNone) then
    V := -1;
  if V >= 0 then
  begin
    FCurrentIndex := V;
    NeedCellColumn;
  end;
  if FSelectionMode = tsmExtended then
  begin
    if V >= 0 then
      PickRow(V, [], True)
    else
      ClearSelection;
    Exit;
  end;
  if FSelectedIndex = V then
    Exit;
  FSelectedIndex := V;
  SelectionChanged;
  Repaint;
end;

procedure TCWSFMXCustomTableView.SetCurrentIndex(const AIndex: Integer);
begin
  if FCurrentIndex <> AIndex then
  begin
    FCurrentIndex := AIndex;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.SelectionChanged;
begin
  if FSelectLock > 0 then
  begin
    FSelectPending := True;
    Exit;
  end;
  if Assigned(FOnSelectionChanged) then
    FOnSelectionChanged(Self);
end;

procedure TCWSFMXCustomTableView.ApplySort;
begin
end;

procedure TCWSFMXCustomTableView.SortDone;
begin
end;

function TCWSFMXCustomTableView.IsCellLoaded(const AColumn, ARow: Integer): Boolean;
begin
  Result := True;
end;

procedure TCWSFMXCustomTableView.ViewChanged;
begin
end;

function TCWSFMXCustomTableView.GetColumnHeader(const AColumn: Integer): string;
begin
  Result := FColumns[AColumn].Header;
end;

procedure TCWSFMXCustomTableView.SetSortState(const AColumn: Integer;
  const ADirection: TCWSFMXTableSortDirection);
begin
  if (ADirection = tsdNone) or (AColumn < 0) or (AColumn >= FColumns.Count) then
  begin
    FSortColumn := -1;
    FSortDirection := tsdNone;
  end
  else
  begin
    FSortColumn := AColumn;
    FSortDirection := ADirection;
  end;
end;

procedure TCWSFMXCustomTableView.SortBy(const AColumn: TCWSFMXTableColumn;
  const ADirection: TCWSFMXTableSortDirection);
begin
  FinishEdit;
  if AColumn = nil then
    SetSortState(-1, tsdNone)
  else
    SetSortState(AColumn.Index, ADirection);
  ApplySort;
  if Assigned(FOnSorted) then
    FOnSorted(Self, AColumn, FSortDirection);
  SortDone;
  Repaint;
end;

procedure TCWSFMXCustomTableView.CycleSort(const AVisibleColumn: Integer);
var
  Col: TCWSFMXTableColumn;
  Dir, First, Second: TCWSFMXTableSortDirection;
begin
  Col := FColumns[FVisCols[AVisibleColumn]];
  if Col.SortCycle = tscDescendingFirst then
  begin
    First := tsdDescending;
    Second := tsdAscending;
  end
  else
  begin
    First := tsdAscending;
    Second := tsdDescending;
  end;
  if FSortColumn <> Col.Index then
    Dir := First
  else if FSortDirection = First then
    Dir := Second
  else
    Dir := tsdNone;
  SortBy(Col, Dir);
end;

{ Geometry }

function TCWSFMXCustomTableView.RowHeight: Integer;
begin
  case FDensity of
    tdCompact: Result := WinUITableRowHeightCompact;
    tdComfortable: Result := WinUITableRowHeightComfortable;
  else
    Result := WinUITableRowHeightStandard;
  end;
end;

function TCWSFMXCustomTableView.RowPitch: Integer;
begin
  Result := RowHeight;
  if FGridLines in [tglAll, tglHorizontal] then
    Inc(Result, WinUITableGridLineWidth);
end;

function TCWSFMXCustomTableView.HeaderHeight: Integer;
begin
  if FShowHeader then
    Result := RowHeight
  else
    Result := 0;
end;

function TCWSFMXCustomTableView.VisibleRowCount: Integer;
begin
  Result := Max(1, Ceil(BodyRect.Height / RowPitch));
end;

function TCWSFMXCustomTableView.GetVisibleRows(out AFirst, ALast: Integer): Boolean;
var
  Top, Height: Int64;
begin
  Top := Round(FScrollY);
  Height := Ceil(BodyRect.Height);
  AFirst := Top div RowPitch;
  ALast := Min(MaxInt, (Top + Height - 1) div RowPitch);
  Result := Height > 0;
end;

function TCWSFMXCustomTableView.RowTop(const ARow: Integer): Single;
begin
  // The difference first, in whole pixels: a Single cannot hold the two offsets.
  Result := BodyRect.Top + Integer(EnsureRange(Int64(ARow) * RowPitch - Round(FScrollY), -MaxInt, MaxInt));
end;

function TCWSFMXCustomTableView.InnerRect: TRectF;
begin
  Result := LocalRect;
  Result.Inflate(-WinUITableBorderWidth, -WinUITableBorderWidth);
end;

function TCWSFMXCustomTableView.HeaderRect: TRectF;
begin
  Result := InnerRect;
  Result.Bottom := Result.Top + HeaderHeight;
end;

function TCWSFMXCustomTableView.BodyRect: TRectF;
begin
  Result := InnerRect;
  Result.Top := Result.Top + HeaderHeight;
  if Result.Bottom < Result.Top then
    Result.Bottom := Result.Top;
end;

procedure TCWSFMXCustomTableView.EnsureLayout;
var
  I, N, X, Extra, StretchCount, Share: Integer;
  Col: TCWSFMXTableColumn;
begin
  if FLayoutValid then
    Exit;
  N := 0;
  SetLength(FVisCols, FColumns.Count);
  for I := 0 to FColumns.Count - 1 do
    if FColumns[I].Visible then
    begin
      FVisCols[N] := I;
      Inc(N);
    end;
  SetLength(FVisCols, N);
  SetLength(FColLeft, N);
  SetLength(FColWidth, N);
  StretchCount := 0;
  FTotalWidth := 0;
  for I := 0 to N - 1 do
  begin
    Col := FColumns[FVisCols[I]];
    FColWidth[I] := Col.ClampWidth(Col.Width);
    Inc(FTotalWidth, FColWidth[I]);
    if Col.Stretch then
      Inc(StretchCount);
  end;
  { AutoFitColumns: the widths are weights of the viewport width (the scroll
    bars are overlays, so the viewport does not change with them). }
  if FAutoFitColumns and (N > 0) then
    DistributeWidths(0, N - 1, Trunc(InnerRect.Width), Copy(FColWidth), FColWidth)
  // Width="*": the room left in the viewport goes to the stretched columns.
  else
  begin
    Extra := Trunc(InnerRect.Width) - FTotalWidth;
    if (StretchCount > 0) and (Extra > 0) then
      for I := 0 to N - 1 do
        if FColumns[FVisCols[I]].Stretch then
        begin
          Share := Extra div StretchCount;
          Dec(StretchCount);
          Dec(Extra, Share);
          Inc(FColWidth[I], Share);
        end;
  end;
  X := 0;
  for I := 0 to N - 1 do
  begin
    FColLeft[I] := X;
    Inc(X, FColWidth[I]);
  end;
  FTotalWidth := X;
  FFrozenCount := Min(FFrozenColumns, N);
  FFrozenWidth := 0;
  for I := 0 to FFrozenCount - 1 do
    Inc(FFrozenWidth, FColWidth[I]);
  FLayoutValid := True;
end;

procedure TCWSFMXCustomTableView.DistributeWidths(const AFirst, ALast, ATotal: Integer;
  const AWeights: TArray<Integer>; var AWidths: TArray<Integer>);
var
  I, Count, Best, Left: Integer;
  Rem, WeightSum, Lo, Hi, Share: Int64;
  Pinned, Bumped: TArray<Boolean>;
  Fixed: TArray<Integer>;
  Frac: TArray<Int64>;
  Violation: Double;
  AnyLow, AnyHigh, Again: Boolean;
  Col: TCWSFMXTableColumn;
begin
  Count := ALast - AFirst + 1;
  if Count <= 0 then
    Exit;
  SetLength(Pinned, Count);
  SetLength(Bumped, Count);
  SetLength(Fixed, Count);
  SetLength(Frac, Count);
  { Columns whose share leaves their limits are pinned at the limit and the rest
    shares what remains (the sign of the total violation says which side to pin). }
  repeat
    Rem := ATotal;
    WeightSum := 0;
    for I := 0 to Count - 1 do
      if Pinned[I] then
        Dec(Rem, Fixed[I])
      else
        Inc(WeightSum, Max(1, AWeights[AFirst + I]));
    if WeightSum = 0 then
      Break;
    Violation := 0;
    AnyLow := False;
    AnyHigh := False;
    for I := 0 to Count - 1 do
      if not Pinned[I] then
      begin
        Col := FColumns[FVisCols[AFirst + I]];
        Lo := Col.ClampWidth(0);
        Hi := Col.ClampWidth(MaxInt);
        Share := Rem * Max(1, AWeights[AFirst + I]);
        if Share < Lo * WeightSum then
        begin
          AnyLow := True;
          Violation := Violation + (Lo - Share / WeightSum);
        end
        else if Share > Hi * WeightSum then
        begin
          AnyHigh := True;
          Violation := Violation + (Hi - Share / WeightSum);
        end;
      end;
    Again := AnyLow or AnyHigh;
    if Again then
      for I := 0 to Count - 1 do
        if not Pinned[I] then
        begin
          Col := FColumns[FVisCols[AFirst + I]];
          Lo := Col.ClampWidth(0);
          Hi := Col.ClampWidth(MaxInt);
          Share := Rem * Max(1, AWeights[AFirst + I]);
          if (Share < Lo * WeightSum) and (Violation >= 0) then
          begin
            Pinned[I] := True;
            Fixed[I] := Lo;
          end
          else if (Share > Hi * WeightSum) and (Violation <= 0) then
          begin
            Pinned[I] := True;
            Fixed[I] := Hi;
          end;
        end;
  until not Again;
  // Whole pixels: the floors, then the left over pixels to the largest fractions.
  Left := Rem;
  for I := 0 to Count - 1 do
    if Pinned[I] then
      AWidths[AFirst + I] := Fixed[I]
    else
    begin
      Share := Rem * Max(1, AWeights[AFirst + I]);
      AWidths[AFirst + I] := Share div WeightSum;
      Frac[I] := Share mod WeightSum;
      Dec(Left, AWidths[AFirst + I]);
    end;
  while Left > 0 do
  begin
    Best := -1;
    for I := 0 to Count - 1 do
      if not Pinned[I] and not Bumped[I] and ((Best < 0) or (Frac[I] > Frac[Best])) then
        Best := I;
    if Best < 0 then
      Break;
    Bumped[Best] := True;
    Inc(AWidths[AFirst + Best]);
    Dec(Left);
  end;
end;

procedure TCWSFMXCustomTableView.ResizeFitted(const AVisibleColumn, ARequested: Integer);
var
  I, N, NewWidth, Room, MinRight, MaxRight: Integer;
  Widths: TArray<Integer>;
  Col: TCWSFMXTableColumn;
  Differs: Boolean;
begin
  EnsureLayout;
  N := Length(FVisCols);
  if (AVisibleColumn < 0) or (AVisibleColumn >= N - 1) or (Length(FResizeStartWidths) <> N) then
    Exit;
  Widths := Copy(FResizeStartWidths);
  Room := 0;
  MinRight := 0;
  MaxRight := 0;
  for I := AVisibleColumn + 1 to N - 1 do
  begin
    Col := FColumns[FVisCols[I]];
    Inc(Room, FResizeStartWidths[I]);
    Inc(MinRight, Col.ClampWidth(0));
    MaxRight := Min(Int64(MaxRight) + Col.ClampWidth(MaxInt), MaxInt div 2);
  end;
  // The columns to the right take what the column gives up, within their limits.
  Room := Room + FResizeStartWidths[AVisibleColumn];
  NewWidth := Min(ARequested, Room - MinRight);
  NewWidth := Max(NewWidth, Room - MaxRight);
  NewWidth := FColumns[FVisCols[AVisibleColumn]].ClampWidth(NewWidth);
  Widths[AVisibleColumn] := NewWidth;
  DistributeWidths(AVisibleColumn + 1, N - 1, Max(0, Room - NewWidth), FResizeStartWidths, Widths);
  Differs := False;
  for I := 0 to N - 1 do
    if Widths[I] <> FColWidth[I] then
      Differs := True;
  if not Differs then
    Exit;
  // The widths become the weights: the layout stays as it is shown.
  FColumns.BeginUpdate;
  try
    for I := 0 to N - 1 do
    begin
      Col := FColumns[FVisCols[I]];
      Col.Stretch := False;
      Col.Width := Widths[I];
    end;
  finally
    FColumns.EndUpdate;
  end;
end;

procedure TCWSFMXCustomTableView.FitColumnToContent(const AVisibleColumn: Integer);
var
  Col: TCWSFMXTableColumn;
  Need, OldWidth, First, Last, Row, Count, Extra: Integer;
  Style: TCWSFMXTableCellStyle;
begin
  { Double click on the gripper: the column takes the width of its header and
    of the text of the rows in view (DataGrid column auto size; the rows out of
    view are not read, a virtual or data-aware table may not have them). Only
    text is measured: progress, rating, avatar, image and button columns keep
    their width. }
  EnsureLayout;
  if (AVisibleColumn < 0) or (AVisibleColumn > High(FVisCols)) then
    Exit;
  Col := FColumns[FVisCols[AVisibleColumn]];
  if not (Col.Kind in [tckText, tckLookup]) then
    Exit;
  OldWidth := FColWidth[AVisibleColumn];
  // The header text is Semibold: measured bold, a pixel or two to spare.
  if FSortColumn = Col.Index then
    Extra := WinUITableCellPaddingX + Max(WinUITableCellPaddingRight, WinUITableGridLineWidth +
      2 * WinUITableSortBoxMargin + WinUITableSortBoxWidth)
  else
    Extra := WinUITableCellPaddingX + WinUITableCellPaddingRight;
  Need := Ceil(TextWidthOf(GetColumnHeader(Col.Index), [TFontStyle.fsBold])) + Extra;
  Count := GetRowCount;
  if (Count > 0) and GetVisibleRows(First, Last) then
    for Row := Max(0, First) to Min(Last, Count - 1) do
    begin
      if not IsCellLoaded(Col.Index, Row) or not BeginRowAccess(Row) then
        Continue;
      try
        Style.Fill := TAlphaColors.Null;
        Style.TextColor := TAlphaColors.Null;
        Style.FontStyle := [];
        Style.Alignment := Col.Alignment;
        Style.Color := Col.Color;
        if Assigned(FOnGetCellStyle) then
          FOnGetCellStyle(Self, Col, Row, CellStates(Row, AVisibleColumn), Style);
        Extra := WinUITableCellPaddingX + WinUITableCellPaddingRight;
        // An editable lookup cell shows the chevron at the trailing edge.
        if (Col.Kind = tckLookup) and CanEditCell(Col, Row) then
          Inc(Extra, WinUITableGridLineWidth + WinUIChevronSize);
        Need := Max(Need, Ceil(TextWidthOf(GetCellText(Col.Index, Row), Style.FontStyle)) + Extra);
      finally
        EndRowAccess;
      end;
    end;
  if FAutoFitColumns then
  begin
    // The columns to the right give or take the difference, as with a drag.
    FResizeStartWidths := Copy(FColWidth);
    ResizeFitted(AVisibleColumn, Need);
  end
  else
  begin
    Need := Col.ClampWidth(Need);
    if Need <> Col.Width then
    begin
      Col.Stretch := False;
      Col.Width := Need;
    end;
  end;
  EnsureLayout;
  if (AVisibleColumn <= High(FColWidth)) and (FColWidth[AVisibleColumn] <> OldWidth) and
    Assigned(FOnColumnResized) then
    FOnColumnResized(Self, Col);
end;

procedure TCWSFMXCustomTableView.UpdatePointerCursor;
var
  OverGripper: Boolean;
begin
  // The resize cursor over a gripper of the header, the default one elsewhere.
  OverGripper := FPointerKnown and AbsoluteEnabled and not (FVBar.PointerOver or FHBar.PointerOver) and
    FShowHeader and HeaderRect.Contains(FPointer) and (GripperAt(FPointer.X) >= 0);
  if OverGripper then
    Cursor := crSizeWE
  else
    Cursor := crDefault;
end;

procedure TCWSFMXCustomTableView.CancelPointerStates;
var
  Col: TCWSFMXTableColumn;
begin
  { The press ends without its release: a modal window or another window took
    the release, or the focus went away. A column resize keeps the width it
    reached (as when the button is let go); a pressed header or row does not
    click. }
  FDown := False;
  FDragSelecting := False;
  FPressedOnCurrent := False;
  FPressedDouble := False;
  FPressedHeader := -1;
  FPressedRow := -1;
  FPressedColumn := -1;
  FPressedElement := -1;
  Col := nil;
  if FResizeColumn >= 0 then
  begin
    if FResizeColumn <= High(FVisCols) then
      Col := FColumns[FVisCols[FResizeColumn]];
    FResizeColumn := -1;
  end;
  ReleaseCapture;
  UpdatePointerCursor;
  Repaint;
  if (Col <> nil) and Assigned(FOnColumnResized) then
    FOnColumnResized(Self, Col);
end;

function TCWSFMXCustomTableView.ColumnScreenLeft(const AVisibleColumn: Integer): Single;
begin
  EnsureLayout;
  Result := InnerRect.Left + FColLeft[AVisibleColumn];
  if AVisibleColumn >= FFrozenCount then
    Result := Result - Round(FScrollX);
end;

function TCWSFMXCustomTableView.VisibleColumnAt(const AX: Single): Integer;
var
  I: Integer;
  L: Single;
begin
  EnsureLayout;
  // Frozen columns lie over the scrolled ones.
  for I := 0 to FFrozenCount - 1 do
  begin
    L := ColumnScreenLeft(I);
    if (AX >= L) and (AX < L + FColWidth[I]) then
      Exit(I);
  end;
  for I := FFrozenCount to High(FVisCols) do
  begin
    L := ColumnScreenLeft(I);
    if (AX >= L) and (AX < L + FColWidth[I]) and (AX >= InnerRect.Left + FFrozenWidth) then
      Exit(I);
  end;
  Result := -1;
end;

function TCWSFMXCustomTableView.GripperAt(const AX: Single): Integer;
var
  I: Integer;
  Edge: Single;
begin
  Result := -1;
  if not FCanUserResizeColumns then
    Exit;
  EnsureLayout;
  for I := High(FVisCols) downto 0 do
  begin
    // The right edge of the last column is the edge of the table.
    if FAutoFitColumns and (I = High(FVisCols)) then
      Continue;
    if not FColumns[FVisCols[I]].CanResize then
      Continue;
    Edge := ColumnScreenLeft(I) + FColWidth[I];
    if (I >= FFrozenCount) and (Edge <= InnerRect.Left + FFrozenWidth) then
      Continue;
    if Abs(AX - Edge) <= WinUITableGripperWidth / 2 then
      Exit(I);
  end;
end;

function TCWSFMXCustomTableView.RowAt(const AY: Single): Integer;
var
  Body: TRectF;
  Offset: Double;
begin
  Body := BodyRect;
  if (AY < Body.Top) or (AY >= Body.Bottom) then
    Exit(-1);
  Offset := AY - Body.Top;
  Offset := Offset + Round(FScrollY);
  Result := Trunc(Offset / RowPitch);
  // The grid line under a row belongs to the row; past the last row is nothing.
  if (Result < 0) or (Result >= GetRowCount) then
    Result := -1;
end;

function TCWSFMXCustomTableView.RowStateFill(const ARow: Integer): TAlphaColor;
var
  Pal: TCWSFMXPalette;
  Selected, Hover, Pressed: Boolean;
begin
  { The fill of the selected, pointer-over and pressed states; Null when
    the row has none of them. }
  Pal := Palette;
  // tsuCell: the cells show the selection, not the row.
  Selected := (FSelectionUnit = tsuRow) and IsRowSelected(ARow);
  Hover := (ARow = FHoverRow) and AbsoluteEnabled;
  Pressed := (ARow = FPressedRow) and Hover and (FPressedElement < 0);
  if Hover and (TAlphaColorRec(FHoverColor).A > 0) then
    if Pressed then
      Exit(PressedFromHover(FHoverColor))
    else
      Exit(FHoverColor);
  if Selected then
  begin
    if Hover and not Pressed then
      Exit(Pal.SubtleFillTertiary);
    Exit(Pal.SubtleFillSecondary);
  end;
  if Pressed then
    Exit(Pal.SubtleFillTertiary);
  if Hover then
    Exit(Pal.SubtleFillSecondary);
  if (FSelectionMode = tsmExtended) and (ARow = FCurrentIndex) and MarksCurrentRow then
    Exit(Pal.SubtleFillTertiary);
  Result := TAlphaColors.Null;
end;

function TCWSFMXCustomTableView.RowBackground(const ARow: Integer): TAlphaColor;
begin
  Result := RowStateFill(ARow);
  if TAlphaColorRec(Result).A > 0 then
    Exit;
  if FAlternatingRows and Odd(ARow) then
  begin
    if TAlphaColorRec(FAlternatingRowColor).A > 0 then
      Exit(FAlternatingRowColor);
    Exit(Palette.SubtleFillSecondary);
  end;
  Result := FRowColor;
end;

function TCWSFMXCustomTableView.CellStates(const ARow, AVisibleColumn: Integer): TCWSFMXTableCellStates;
begin
  Result := [];
  if IsCellSelected(FVisCols[AVisibleColumn], ARow) then
    Include(Result, tcsSelected);
  if (ARow = FCurrentIndex) and
    ((FSelectionUnit = tsuRow) or (FVisCols[AVisibleColumn] = FCurrentColumn)) then
    Include(Result, tcsCurrent);
  if IsFocused then
    Include(Result, tcsFocused);
  if FAlternatingRows and Odd(ARow) then
    Include(Result, tcsAlternate);
  if not AbsoluteEnabled then
    Exit(Result + [tcsDisabled]);
  if ARow = FHoverRow then
  begin
    Include(Result, tcsRowHot);
    if AVisibleColumn = FHoverColumn then
    begin
      Include(Result, tcsHot);
      if (ARow = FPressedRow) and (AVisibleColumn = FPressedColumn) then
        Include(Result, tcsPressed);
    end;
  end;
end;

function CellContentRect(const ARect: TRectF): TRectF;
begin
  Result := TRectF.Create(ARect.Left + WinUITableCellPaddingX, ARect.Top,
    ARect.Right - WinUITableCellPaddingRight, ARect.Bottom);
end;

function TCWSFMXCustomTableView.CellElementRects(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ACellRect: TRectF): TArray<TRectF>;
var
  Slots: TArray<TCWSFMXTableButtonSlot>;
  I: Integer;
begin
  { Parts: the buttons; the stars of an editable rating (one slice each);
    the whole cell of an editable lookup. A disabled button has an empty
    rect: WinUI gives it no input, so a press there falls through to the row,
    as a press on a read-only cell does. }
  Result := nil;
  case AColumn.Kind of
    tckRating:
      begin
        if CanEditCell(AColumn, ARow) then
          Result := RatingHitRects(AColumn, ACellRect);
        Exit;
      end;
    tckLookup:
      begin
        {$IFDEF MSWINDOWS}
        if CanEditCell(AColumn, ARow) then
          Result := [TRectF.Create(ACellRect.Left, ACellRect.Top, ACellRect.Right - WinUITableGridLineWidth,
            ACellRect.Bottom)];
        {$ENDIF}
        Exit;
      end;
    tckButtons: ;
  else
    Exit;
  end;
  Slots := ButtonSlots(AColumn, ARow, ACellRect);
  SetLength(Result, Length(Slots));
  for I := 0 to High(Slots) do
    if Slots[I].Visible and Slots[I].Enabled then
      Result[I] := Slots[I].Rect
    else
      Result[I] := TRectF.Empty;
end;

function TCWSFMXCustomTableView.RatingHitRects(const AColumn: TCWSFMXTableColumn;
  const ACellRect: TRectF): TArray<TRectF>;
var
  Stars: TArray<TRectF>;
  Bounds: TArray<Single>;
  I, N: Integer;
  Mid: Single;
begin
  { One slice per star (two with HalfRating), as high as the cell. A star
    owns half of each gap next to it; the first and the last star reach the
    edges of the cell, so the pointer never falls between the parts while the
    stars show a value. }
  Stars := RatingStarRects(AColumn, ACellRect);
  N := Length(Stars);
  if N = 0 then
    Exit(nil);
  SetLength(Bounds, N + 1);
  Bounds[0] := ACellRect.Left;
  Bounds[N] := ACellRect.Right - WinUITableGridLineWidth;
  for I := 1 to N - 1 do
    Bounds[I] := (Stars[I - 1].Right + Stars[I].Left) / 2;
  if AColumn.HalfRating then
  begin
    SetLength(Result, 2 * N);
    for I := 0 to N - 1 do
    begin
      Mid := Stars[I].CenterPoint.X;
      Result[2 * I] := TRectF.Create(Bounds[I], ACellRect.Top, Mid, ACellRect.Bottom);
      Result[2 * I + 1] := TRectF.Create(Mid, ACellRect.Top, Bounds[I + 1], ACellRect.Bottom);
    end;
  end
  else
  begin
    SetLength(Result, N);
    for I := 0 to N - 1 do
      Result[I] := TRectF.Create(Bounds[I], ACellRect.Top, Bounds[I + 1], ACellRect.Bottom);
  end;
end;

function TCWSFMXCustomTableView.RatingElementValue(const AColumn: TCWSFMXTableColumn;
  const AElement: Integer): Double;
begin
  if AColumn.HalfRating then
    Result := (AElement + 1) / 2
  else
    Result := AElement + 1;
end;

function TCWSFMXCustomTableView.ButtonHeight: Integer;
begin
  Result := Max(16, Min(WinUITableButtonHeight, RowHeight - 2 * WinUITableButtonMargin));
end;

function TCWSFMXCustomTableView.ButtonSlots(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
  const ACellRect: TRectF): TArray<TCWSFMXTableButtonSlot>;
var
  I, N, Shown: Integer;
  B: TCWSFMXTableCellButton;
  Widths: TArray<Single>;
  Total, X, W, H: Single;
  Content, Box: TRectF;
  HasIcon: Boolean;
  Full: Boolean;
begin
  { WinUI buttons in a row: icon only = a square of the button height; with a
    text 11 px padding, the 16 px icon and 8 px to the text. The group is
    placed by the alignment of the column; a button that does not fit is
    hidden (never half drawn and pressed). }
  N := AColumn.Buttons.Count;
  SetLength(Result, N);
  SetLength(Widths, N);
  H := ButtonHeight;
  Total := 0;
  Shown := 0;
  for I := 0 to N - 1 do
  begin
    B := AColumn.Buttons[I];
    Result[I].Rect := TRectF.Empty;
    Result[I].Visible := B.Visible;
    Result[I].Enabled := B.Enabled;
    Result[I].Text := B.Text;
    Result[I].Glyph := '';
    if Assigned(FOnGetCellButton) then
      FOnGetCellButton(Self, B, ARow, Result[I].Visible, Result[I].Enabled, Result[I].Text,
        Result[I].Glyph);
    if not Result[I].Visible then
      Continue;
    HasIcon := (Result[I].Glyph <> '') or not B.Icon.IsEmpty or
      ((B.ImageIndex >= 0) and (FImages <> nil));
    if Result[I].Text = '' then
      W := H
    else
    begin
      if Result[I].Text = B.Text then
        W := B.TextWidth
      else
        W := MeasureWinUIText(Result[I].Text, WinUIFontFamilyForSize(WinUIControlFontSize),
          WinUIControlFontSize, TFontWeight.Regular);
      W := 2 * WinUITableButtonPaddingX + W;
      if HasIcon then
        W := W + WinUITableButtonIconSize + WinUITableButtonIconGap;
    end;
    Widths[I] := Ceil(W);
    if Shown > 0 then
      Total := Total + WinUITableButtonSpacing;
    Total := Total + Widths[I];
    Inc(Shown);
  end;
  if Shown = 0 then
    Exit;
  Content := CellContentRect(ACellRect);
  Box := KindBox(Content, Total, H, AColumn.Alignment);
  X := Box.Left;
  Full := False;
  for I := 0 to N - 1 do
  begin
    if not Result[I].Visible then
      Continue;
    // Once one does not fit, the rest are hidden too (the order stays).
    if Full or (X + Widths[I] > Content.Right + 0.5) then
    begin
      Full := True;
      Result[I].Visible := False;
      Continue;
    end;
    Result[I].Rect := TRectF.Create(X, Box.Top, X + Widths[I], Box.Top + H);
    X := X + Widths[I] + WinUITableButtonSpacing;
  end;
end;

function TCWSFMXCustomTableView.BeginRowAccess(const ARow: Integer): Boolean;
begin
  Result := (ARow >= 0) and (ARow < GetRowCount);
end;

procedure TCWSFMXCustomTableView.EndRowAccess;
begin
end;

function TCWSFMXCustomTableView.ElementAt(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
  const ACellRect: TRectF; const APoint: TPointF): Integer;
var
  Rects: TArray<TRectF>;
  I: Integer;
begin
  Result := -1;
  if not IsCellLoaded(AColumn.Index, ARow) or not BeginRowAccess(ARow) then
    Exit;
  try
    Rects := CellElementRects(AColumn, ARow, ACellRect);
  finally
    EndRowAccess;
  end;
  // The last one is on top.
  for I := High(Rects) downto 0 do
    if not Rects[I].IsEmpty and Rects[I].Contains(APoint) then
      Exit(I);
end;

function TCWSFMXCustomTableView.GetHitInfo(const X, Y: Single): TCWSFMXTableHitInfo;
var
  P: TPointF;
  L, Top: Single;
begin
  Result.Area := thaNone;
  Result.Column := -1;
  Result.VisibleColumn := -1;
  Result.Row := -1;
  Result.Element := -1;
  Result.CellRect := TRectF.Empty;
  P := TPointF.Create(X, Y);
  if not LocalRect.Contains(P) then
    Exit;
  EnsureLayout;
  if FShowHeader and HeaderRect.Contains(P) then
  begin
    Result.VisibleColumn := GripperAt(X);
    if Result.VisibleColumn >= 0 then
      Result.Area := thaGripper
    else
    begin
      Result.VisibleColumn := VisibleColumnAt(X);
      Result.Area := thaHeader;
    end;
  end
  else
  begin
    Result.Row := RowAt(Y);
    if Result.Row < 0 then
      Exit;
    Result.Area := thaBody;
    Result.VisibleColumn := VisibleColumnAt(X);
    if Result.VisibleColumn >= 0 then
    begin
      Result.Area := thaCell;
      L := ColumnScreenLeft(Result.VisibleColumn);
      Top := RowTop(Result.Row);
      Result.CellRect := TRectF.Create(L, Top, L + FColWidth[Result.VisibleColumn], Top + RowHeight);
      Result.Element := ElementAt(FColumns[FVisCols[Result.VisibleColumn]], Result.Row,
        Result.CellRect, P);
    end;
  end;
  if Result.VisibleColumn >= 0 then
    Result.Column := FVisCols[Result.VisibleColumn];
end;

function TCWSFMXCustomTableView.CellRect(const AColumn, ARow: Integer): TRectF;
var
  I: Integer;
  L, Top: Single;
begin
  Result := TRectF.Empty;
  EnsureLayout;
  for I := 0 to High(FVisCols) do
    if FVisCols[I] = AColumn then
    begin
      L := ColumnScreenLeft(I);
      Top := RowTop(ARow);
      Exit(TRectF.Create(L, Top, L + FColWidth[I], Top + RowHeight));
    end;
end;

function TCWSFMXCustomTableView.HoverColumn: Integer;
begin
  if (FHoverColumn >= 0) and (FHoverColumn <= High(FVisCols)) then
    Result := FVisCols[FHoverColumn]
  else
    Result := -1;
end;

function TCWSFMXCustomTableView.ClearHover: Boolean;
begin
  Result := (FHoverRow >= 0) or (FHoverHeader >= 0) or (FHoverColumn >= 0) or (FHoverElement >= 0);
  FHoverRow := -1;
  FHoverHeader := -1;
  FHoverColumn := -1;
  FHoverElement := -1;
end;

function TCWSFMXCustomTableView.UpdateHover: Boolean;
var
  Info: TCWSFMXTableHitInfo;
  Row, Head, Col, Element: Integer;
begin
  Row := -1;
  Head := -1;
  Col := -1;
  Element := -1;
  if FPointerKnown and AbsoluteEnabled and not (FVBar.PointerOver or FHBar.PointerOver) and
    not (csLoading in ComponentState) then
  begin
    Info := GetHitInfo(FPointer.X, FPointer.Y);
    case Info.Area of
      thaHeader:
        Head := Info.VisibleColumn;
      thaCell, thaBody:
        begin
          Row := Info.Row;
          Col := Info.VisibleColumn;
          Element := Info.Element;
        end;
    end;
  end;
  Result := (Row <> FHoverRow) or (Head <> FHoverHeader) or (Col <> FHoverColumn) or
    (Element <> FHoverElement);
  FHoverRow := Row;
  FHoverHeader := Head;
  FHoverColumn := Col;
  FHoverElement := Element;
end;

procedure TCWSFMXCustomTableView.DoCellClick(const AColumn: TCWSFMXTableColumn;
  const ARow, AElement: Integer);
var
  B: TCWSFMXTableCellButton;
  Count: Integer;
  Old: Double;
  Value: string;
  Lookup: Boolean;
begin
  // A placeholder is no data to click on; the row itself can be selected.
  if not IsCellLoaded(AColumn.Index, ARow) or not BeginRowAccess(ARow) then
    Exit;
  Count := GetRowCount;
  Lookup := False;
  try
    if (AColumn.Kind = tckButtons) and (AElement >= 0) and (AElement < AColumn.Buttons.Count) then
    begin
      B := AColumn.Buttons[AElement];
      if Assigned(B.OnClick) then
        B.OnClick(Self, B, ARow);
      if Assigned(FOnCellButtonClick) then
        FOnCellButtonClick(Self, B, ARow);
    end
    else if (AColumn.Kind = tckRating) and (AElement >= 0) and CanEditCell(AColumn, ARow) then
    begin
      // With CanClearRating a click on the current value clears it (IsClearEnabled).
      Value := FloatToStr(RatingElementValue(AColumn, AElement));
      if AColumn.CanClearRating and GetCellNumber(AColumn.Index, ARow, Old) and
        SameValue(Old, RatingElementValue(AColumn, AElement)) then
        Value := '';
      CommitCellValue(AColumn, ARow, Value);
    end
    else if (AColumn.Kind = tckLookup) and (AElement >= 0) then
    begin
      Lookup := True;
      {$IFDEF MSWINDOWS}
      // The click that closed the list must not open it again.
      if (FLookupPopup <> nil) and FLookupPopup.JustClosed then
        Lookup := False;
      {$ENDIF}
      // A lookup cell is edited on its row: it is selected first.
      SelectForEdit(AColumn.Index, ARow);
    end;
    // A button handler that added or deleted rows leaves ARow naming another row.
    if Assigned(FOnCellClick) and (GetRowCount = Count) then
      FOnCellClick(Self, AColumn, ARow, AElement);
    if Lookup and (GetRowCount = Count) then
      OpenLookup(AColumn, ARow);
  finally
    EndRowAccess;
  end;
end;

{ Editing }

function TCWSFMXCustomTableView.CanEditCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer): Boolean;
begin
  Result := not FReadOnly and not AColumn.ReadOnly and AbsoluteEnabled and
    (AColumn.Kind in [tckText, tckRating, tckLookup]);
end;

function TCWSFMXCustomTableView.SetCellValue(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const AValue: string): Boolean;
begin
  Result := False;
end;

function TCWSFMXCustomTableView.CommitCellValue(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const AValue: string): Boolean;
var
  Value: string;
  Accept: Boolean;
begin
  Result := False;
  if not CanEditCell(AColumn, ARow) then
    Exit;
  Value := AValue;
  Accept := True;
  if Assigned(FOnCellValueChanging) then
    FOnCellValueChanging(Self, AColumn, ARow, Value, Accept);
  if not Accept then
    Exit;
  Result := SetCellValue(AColumn, ARow, Value);
  if not Result then
    Exit;
  if Assigned(FOnCellValueChanged) then
    FOnCellValueChanged(Self, AColumn, ARow);
  UpdateHover;
  Repaint;
end;

function TCWSFMXCustomTableView.GetCellEditText(const AColumn, ARow: Integer): string;
begin
  Result := GetCellText(AColumn, ARow);
end;

procedure TCWSFMXCustomTableView.SetCurrentColumn(const Value: Integer);
begin
  if (Value < -1) or (Value >= FColumns.Count) then
    Exit;
  if FCurrentColumn <> Value then
  begin
    FinishEdit;
    FCurrentColumn := Value;
  end;
end;

function TCWSFMXCustomTableView.VisibleIndexOf(const AColumn: Integer): Integer;
var
  I: Integer;
begin
  EnsureLayout;
  for I := 0 to High(FVisCols) do
    if FVisCols[I] = AColumn then
      Exit(I);
  Result := -1;
end;

procedure TCWSFMXCustomTableView.ScrollToVisibleColumn(const AVisibleColumn: Integer);
var
  Left, Right, ViewLeft, ViewWidth: Single;
begin
  EnsureLayout;
  // A frozen column is always in view.
  if (AVisibleColumn < FFrozenCount) or (AVisibleColumn > High(FVisCols)) then
    Exit;
  Left := FColLeft[AVisibleColumn];
  Right := Left + FColWidth[AVisibleColumn];
  ViewLeft := FScrollX + FFrozenWidth;
  ViewWidth := InnerRect.Width - FFrozenWidth;
  if (Left < ViewLeft) or (Right - Left > ViewWidth) then
    MoveTo(False, Left - FFrozenWidth)
  else if Right > ViewLeft + ViewWidth then
    MoveTo(False, Right - FFrozenWidth - ViewWidth);
end;

function TCWSFMXCustomTableView.CanEditText(const AColumn, ARow: Integer): Boolean;
begin
  Result := (AColumn >= 0) and (AColumn < FColumns.Count) and (ARow >= 0) and (ARow < GetRowCount) and
    (FColumns[AColumn].Kind = tckText) and FColumns[AColumn].Visible and
    not (csDesigning in ComponentState) and CanEditCell(FColumns[AColumn], ARow);
end;

function TCWSFMXCustomTableView.EditCell(const AColumn, ARow: Integer): Boolean;
begin
  Result := StartEdit(AColumn, ARow, '', False);
end;

function TCWSFMXCustomTableView.CurrentEditColumn: Integer;
var
  I: Integer;
begin
  Result := -1;
  if FCurrentIndex < 0 then
    Exit;
  if CanEditText(FCurrentColumn, FCurrentIndex) then
    Exit(FCurrentColumn);
  // tsuCell: typing on a read-only cell does not edit another one.
  if (FSelectionUnit = tsuCell) and (FCurrentColumn >= 0) then
    Exit;
  EnsureLayout;
  for I := 0 to High(FVisCols) do
    if CanEditText(FVisCols[I], FCurrentIndex) then
      Exit(FVisCols[I]);
end;

function TCWSFMXCustomTableView.BeginEdit: Boolean;
var
  Col: Integer;
begin
  Col := CurrentEditColumn;
  Result := (Col >= 0) and StartEdit(Col, FCurrentIndex, '', False);
end;

function TCWSFMXCustomTableView.StartEdit(const AColumn, ARow: Integer; const AText: string;
  const AReplace: Boolean): Boolean;
var
  Editor: TCWSFMXTableCellEditor;
  Text: string;
begin
  Result := False;
  if not EndEdit(True) or not CanEditText(AColumn, ARow) then
    Exit;
  CloseLookup;
  // The edited row is the current and selected one (the DB cursor moves there).
  SelectForEdit(AColumn, ARow);
  if (FCurrentIndex <> ARow) or not CanEditText(AColumn, ARow) then
    Exit;
  FCurrentColumn := AColumn;
  ScrollToVisibleColumn(VisibleIndexOf(AColumn));
  if not BeginRowAccess(ARow) then
    Exit;
  try
    Text := GetCellEditText(AColumn, ARow);
  finally
    EndRowAccess;
  end;
  if FEditor = nil then
  begin
    Editor := TCWSFMXTableCellEditor.Create(Self);
    Editor.FTable := Self;
    Editor.Stored := False;
    Editor.Locked := True;
    Editor.Visible := False;
    Editor.Parent := Self;
    FEditor := Editor;
  end;
  Editor := TCWSFMXTableCellEditor(FEditor);
  FEditColumn := AColumn;
  FEditRow := ARow;
  FEditStartText := Text;
  FEditing := True;
  Editor.TextAlign := FColumns[AColumn].Alignment;
  if AReplace then
    Editor.Text := AText
  else
    Editor.Text := Text;
  PlaceEditor;
  if not FEditing then
    Exit;
  Editor.Visible := True;
  Editor.SetFocus;
  if AReplace then
  begin
    Editor.SelStart := Length(Editor.Text);
    Editor.SelLength := 0;
  end
  else
    Editor.SelectAll;
  ClearHover;
  Repaint;
  Result := True;
end;

function TCWSFMXCustomTableView.EndEdit(const ACommit: Boolean): Boolean;
var
  Editor: TCWSFMXTableCellEditor;
  Text: string;
  Refocus: Boolean;
begin
  Result := True;
  if not FEditing or FEditEnding then
    Exit;
  Editor := TCWSFMXTableCellEditor(FEditor);
  FEditEnding := True;
  try
    Text := Editor.Text;
    if ACommit and (Text <> FEditStartText) and (FEditColumn < FColumns.Count) then
    begin
      FEditCommitting := True;
      try
        // A veto (OnCellValueChanging) keeps the old value and closes the editor.
        CommitCellValue(FColumns[FEditColumn], FEditRow, Text);
      finally
        FEditCommitting := False;
      end;
    end;
    FEditing := False;
    Refocus := Editor.Edit.IsFocused;
    // The table takes the focus back before the box goes, so it is not lost.
    if Refocus and CanFocus then
      SetFocus;
    Editor.Visible := False;
  finally
    FEditEnding := False;
  end;
  UpdateHover;
  Repaint;
end;

procedure TCWSFMXCustomTableView.FinishEdit;
begin
  if not FEditing then
    Exit;
  try
    EndEdit(True);
  except
    Application.HandleException(Self);
    EndEdit(False);
  end;
end;

procedure TCWSFMXCustomTableView.PlaceEditor;
var
  R, Inner: TRectF;
  Vis: Integer;
  ViewLeft, H: Single;
begin
  if not FEditing then
    Exit;
  if (FEditColumn >= FColumns.Count) or (FEditRow >= GetRowCount) or not FColumns[FEditColumn].Visible then
  begin
    EndEdit(False);
    Exit;
  end;
  Vis := VisibleIndexOf(FEditColumn);
  R := CellRect(FEditColumn, FEditRow);
  R.Right := R.Right - WinUITableGridLineWidth;
  Inner := InnerRect;
  ViewLeft := Inner.Left;
  if Vis >= FFrozenCount then
    ViewLeft := ViewLeft + FFrozenWidth;
  // Scrolled out of the body (up, down or under the frozen columns): commit.
  if (Vis < 0) or (R.Top < BodyRect.Top) or (R.Bottom > BodyRect.Bottom) or
    (R.Right <= ViewLeft + WinUITableCellPaddingX) or (R.Left >= Inner.Right - WinUITableCellPaddingX) then
  begin
    FinishEdit;
    Exit;
  end;
  R.Left := Max(R.Left, ViewLeft);
  R.Right := Min(R.Right, Inner.Right);
  { The 32 px WinUI TextBox, centred in the row; a compact row gets a lower one. }
  H := Min(WinUITextBoxHeight, RowHeight);
  FEditor.SetBounds(R.Left, R.Top + Round((RowHeight - H) / 2), R.Width, H);
end;

procedure TCWSFMXCustomTableView.EditNextCell(const AForward: Boolean);
var
  Vis, Row, Step, Count, I: Integer;
begin
  if not FEditing then
    Exit;
  Vis := VisibleIndexOf(FEditColumn);
  Row := FEditRow;
  if not EndEdit(True) then
    Exit;
  if AForward then
    Step := 1
  else
    Step := -1;
  Count := Length(FVisCols);
  // The next editable column of the row, then of the next rows (WinUI order).
  for I := 1 to Count * 2 do
  begin
    Inc(Vis, Step);
    if Vis >= Count then
    begin
      Vis := 0;
      Inc(Row);
    end
    else if Vis < 0 then
    begin
      Vis := Count - 1;
      Dec(Row);
    end;
    if (Row < 0) or (Row >= GetRowCount) then
      Break;
    if CanEditText(FVisCols[Vis], Row) then
    begin
      StartEdit(FVisCols[Vis], Row, '', False);
      Exit;
    end;
  end;
  // No cell left: the table keeps the focus on the row.
  FFocusVisual := True;
  Repaint;
end;

function TCWSFMXCustomTableView.GetLookupItems(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer): TArray<string>;
var
  List: TStringList;
begin
  List := TStringList.Create;
  try
    List.Assign(AColumn.Items);
    if Assigned(FOnGetLookupItems) then
      FOnGetLookupItems(Self, AColumn, ARow, List);
    Result := List.ToStringArray;
  finally
    List.Free;
  end;
end;

procedure TCWSFMXCustomTableView.LookupOpened(const ARow: Integer);
begin
  FLookupRow := ARow;
end;

function TCWSFMXCustomTableView.LookupRow(out ARow: Integer): Boolean;
begin
  ARow := FLookupRow;
  Result := (ARow >= 0) and (ARow < GetRowCount);
end;

function TCWSFMXCustomTableView.OpenLookup(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer): Boolean;
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Wnd: HWND;
  R: TRectF;
  P1, P2: TPoint;
  TopLeft, BottomRight: TPointF;
  Scale: Single;
  Selected: Integer;
{$ENDIF}
begin
  Result := False;
  {$IFDEF MSWINDOWS}
  if not (Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(Root);
  if Form.Handle = nil then
    Exit;
  if not BeginLookup(AColumn, ARow, Selected) then
    Exit;
  { The cell is the box of the ComboBox: the list puts the selected item on
    it, as wide as the column. }
  R := CellRect(AColumn.Index, ARow);
  R.Right := R.Right - WinUITableGridLineWidth;
  Wnd := FormToHWND(Form);
  TopLeft := LocalToAbsolute(R.TopLeft);
  BottomRight := LocalToAbsolute(R.BottomRight);
  Scale := Form.Handle.Scale;
  P1 := TPoint.Create(Round(TopLeft.X * Scale), Round(TopLeft.Y * Scale));
  P2 := TPoint.Create(Round(BottomRight.X * Scale), Round(BottomRight.Y * Scale));
  Winapi.Windows.ClientToScreen(Wnd, P1);
  Winapi.Windows.ClientToScreen(Wnd, P2);
  if FLookupPopup = nil then
    FLookupPopup := TCWSFMXListPopupWin.Create;
  FLookupPopup.OnSelect := LookupSelect;
  FLookupPopup.OnClosed := LookupClosed;
  FLookupPopup.Popup(Wnd, FLookupItems, Selected, TCWSFMXListPopupStyle.FromPalette(Palette),
    TRect.Create(P1, P2), False);
  Repaint;
  Result := True;
  {$ENDIF}
end;

function TCWSFMXCustomTableView.BeginLookup(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
  out ASelected: Integer): Boolean;
var
  Items: TArray<string>;
  Current: string;
  I: Integer;
begin
  Result := False;
  ASelected := -1;
  if not BeginRowAccess(ARow) then
    Exit;
  try
    Items := GetLookupItems(AColumn, ARow);
    Current := GetCellText(AColumn.Index, ARow);
  finally
    EndRowAccess;
  end;
  if Length(Items) = 0 then
    Exit;
  for I := 0 to High(Items) do
    if Items[I] = Current then
    begin
      ASelected := I;
      Break;
    end;
  FLookupColumn := AColumn.Index;
  FLookupItems := Items;
  LookupOpened(ARow);
  Result := True;
end;

procedure TCWSFMXCustomTableView.ApplyLookupItem(const AIndex: Integer);
var
  Row: Integer;
begin
  if (AIndex < 0) or (AIndex > High(FLookupItems)) or (FLookupColumn < 0) or
    (FLookupColumn >= FColumns.Count) or (FColumns[FLookupColumn].Kind <> tckLookup) then
    Exit;
  try
    if LookupRow(Row) then
      CommitCellValue(FColumns[FLookupColumn], Row, FLookupItems[AIndex]);
  finally
    FLookupColumn := -1;
    FLookupRow := -1;
  end;
end;

procedure TCWSFMXCustomTableView.LookupSelect(const AIndex: Integer);
begin
  // Runs in the window procedure of the list: no exception may leave it.
  try
    ApplyLookupItem(AIndex);
  except
    Application.HandleException(Self);
  end;
end;

procedure TCWSFMXCustomTableView.LookupClosed(Sender: TObject);
begin
  { The popup closes before it hands out the chosen item (Select), so the
    cell stays remembered here; ApplyLookupItem and BeginLookup reset it. }
  Repaint;
end;

function TCWSFMXCustomTableView.LookupIsOpen: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FLookupPopup <> nil) and FLookupPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXCustomTableView.SetReadOnly(const Value: Boolean);
begin
  if FReadOnly = Value then
    Exit;
  FReadOnly := Value;
  if FReadOnly then
    EndEdit(False);
  // Stars and lists become parts (or stop being parts) under a resting pointer.
  UpdateHover;
  Repaint;
end;

procedure TCWSFMXCustomTableView.CloseLookup;
begin
  {$IFDEF MSWINDOWS}
  if (FLookupPopup <> nil) and FLookupPopup.Visible then
    FLookupPopup.Close;
  {$ENDIF}
  FLookupColumn := -1;
  FLookupRow := -1;
end;

{ Painting }

procedure TCWSFMXCustomTableView.EnsureTextLayout;
begin
  if (FLayout <> nil) and (FLayoutCanvas = Canvas.ClassType) then
    Exit;
  FreeAndNil(FLayout);
  FLayoutCanvas := Canvas.ClassType;
  FLayout := TTextLayoutManager.TextLayoutByCanvas(Canvas.ClassType).Create(Canvas);
  FLayout.BeginUpdate;
  try
    FLayout.WordWrap := False;
    FLayout.Trimming := TTextTrimming.Character;
    FLayout.HorizontalAlign := TTextAlign.Leading;
    FLayout.VerticalAlign := TTextAlign.Leading;
    FLayout.Font.Family := WinUIFontFamilyForSize(WinUIControlFontSize);
    FLayout.Font.Size := WinUIControlFontSize;
    FLayout.MaxSize := TPointF.Create(10000, 1000);
    FLayout.Text := 'Ag';
  finally
    FLayout.EndUpdate;
  end;
  FLineHeight := FLayout.TextHeight;
end;

procedure TCWSFMXCustomTableView.DrawText(const ARect: TRectF; const AText: string;
  const AWeight: TFontWeight; const AColor: TAlphaColor; const AAlign: TTextAlign;
  const AStyles: TFontStyles);
var
  Top, Left, W: Single;
  Weight: TFontWeight;
  Slant: TFontSlant;
begin
  if (AText = '') or (ARect.Width <= 0) or (TAlphaColorRec(AColor).A = 0) then
    Exit;
  EnsureTextLayout;
  { Whole-pixel origin: FMX draws the same glyphs as WinUI only when the
    layout starts on a pixel, so the text is centred by hand. }
  Top := ARect.Top + Round((ARect.Height - FLineHeight) / 2);
  Left := Round(ARect.Left);
  FLayout.BeginUpdate;
  try
    Weight := AWeight;
    if (TFontStyle.fsBold in AStyles) and (Weight < TFontWeight.Bold) then
      Weight := TFontWeight.Bold;
    if TFontStyle.fsItalic in AStyles then
      Slant := TFontSlant.Italic
    else
      Slant := TFontSlant.Regular;
    FLayout.Font.StyleExt := TFontStyleExt.Create(Weight, Slant, TFontStretch.Regular,
      AStyles * [TFontStyle.fsUnderline, TFontStyle.fsStrikeOut]);
    FLayout.Text := AText;
    FLayout.Color := AColor;
    FLayout.MaxSize := TPointF.Create(Max(0, ARect.Width), ARect.Height);
    FLayout.TopLeft := TPointF.Create(Left, Top);
  finally
    FLayout.EndUpdate;
  end;
  if AAlign <> TTextAlign.Leading then
  begin
    W := Ceil(FLayout.TextWidth);
    if W < ARect.Width then
    begin
      if AAlign = TTextAlign.Trailing then
        Left := Round(ARect.Right - W)
      else
        Left := Round(ARect.Left + (ARect.Width - W) / 2);
      FLayout.TopLeft := TPointF.Create(Left, Top);
    end;
  end;
  FLayout.RenderLayout(Canvas);
end;

procedure TCWSFMXCustomTableView.DefaultDrawCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ARect: TRectF; const AState: TCWSFMXTableCellStates;
  const AStyle: TCWSFMXTableCellStyle);
var
  Color: TAlphaColor;
begin
  if tcsDisabled in AState then
    Color := Palette.TextFillDisabled
  else if TAlphaColorRec(AStyle.TextColor).A > 0 then
    Color := AStyle.TextColor
  else
    Color := Palette.TextFillPrimary;
  case AColumn.Kind of
    tckText:
      DrawText(TRectF.Create(ARect.Left + WinUITableCellPaddingX, ARect.Top,
        ARect.Right - WinUITableCellPaddingRight, ARect.Bottom), GetCellText(AColumn.Index, ARow),
        TFontWeight.Regular, Color, AStyle.Alignment, AStyle.FontStyle);
    tckProgress:
      DrawProgressCell(AColumn, ARow, ARect, AState, AStyle, Color);
    tckRating:
      DrawRatingCell(AColumn, ARow, ARect, AState, AStyle);
    tckAvatar:
      DrawAvatarCell(AColumn, ARow, ARect, AState, AStyle, Color);
    tckImage:
      DrawImageCell(AColumn, ARow, ARect, AStyle);
    tckButtons:
      DrawButtonsCell(AColumn, ARow, ARect, AState);
    tckLookup:
      DrawLookupCell(AColumn, ARow, ARect, AState, AStyle, Color);
  end;
end;

function TCWSFMXCustomTableView.TextWidthOf(const AText: string; const AStyles: TFontStyles): Single;
var
  Weight: TFontWeight;
  Slant: TFontSlant;
begin
  EnsureTextLayout;
  Weight := TFontWeight.Regular;
  if TFontStyle.fsBold in AStyles then
    Weight := TFontWeight.Bold;
  Slant := TFontSlant.Regular;
  if TFontStyle.fsItalic in AStyles then
    Slant := TFontSlant.Italic;
  FLayout.BeginUpdate;
  try
    FLayout.Font.StyleExt := TFontStyleExt.Create(Weight, Slant);
    FLayout.Text := AText;
    FLayout.MaxSize := TPointF.Create(10000, 1000);
  finally
    FLayout.EndUpdate;
  end;
  Result := Ceil(FLayout.TextWidth);
end;

function TCWSFMXCustomTableView.KindBox(const ARect: TRectF; const AWidth, AHeight: Single;
  const AAlign: TTextAlign): TRectF;
var
  X: Single;
begin
  { A box of AWidth x AHeight in the content of a cell, on whole pixels,
    vertically centred, placed by the alignment. }
  case AAlign of
    TTextAlign.Center:
      X := ARect.Left + Round((ARect.Width - AWidth) / 2);
    TTextAlign.Trailing:
      X := ARect.Right - AWidth;
  else
    X := ARect.Left;
  end;
  X := Round(Max(X, ARect.Left));
  Result := TRectF.Create(X, 0, X + AWidth, AHeight);
  Result.Offset(0, ARect.Top + Round((ARect.Height - AHeight) / 2));
end;

function TCWSFMXCustomTableView.KindImageSize(const AColumn: TCWSFMXTableColumn): Integer;
begin
  if AColumn.ImageSize > 0 then
    Result := AColumn.ImageSize
  else
    Result := Min(WinUITableAvatarSize, RowHeight - 2 * WinUITableImageMargin);
end;

procedure TCWSFMXCustomTableView.DrawProgressCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ARect: TRectF; const AState: TCWSFMXTableCellStates;
  const AStyle: TCWSFMXTableCellStyle; const ATextColor: TAlphaColor);
var
  Pal: TCWSFMXPalette;
  Value, Frac: Double;
  Content, Track, Bar: TRectF;
  Reserve, Top: Single;
  Fore, Back: TAlphaColor;
begin
  if (AColumn.MaxValue <= AColumn.MinValue) or not GetCellNumber(AColumn.Index, ARow, Value) then
    Exit;
  Pal := Palette;
  Frac := EnsureRange((Value - AColumn.MinValue) / (AColumn.MaxValue - AColumn.MinValue), 0, 1);
  Content := CellContentRect(ARect);
  if AColumn.ShowText then
  begin
    // The percentage at the trailing edge, in room for "100 %".
    Reserve := TextWidthOf('100 %', AStyle.FontStyle) + WinUITableKindTextGap;
    DrawText(TRectF.Create(Content.Right - Reserve + WinUITableKindTextGap, Content.Top, Content.Right,
      Content.Bottom), Format('%d %%', [Round(Frac * 100)]), TFontWeight.Regular, ATextColor,
      TTextAlign.Trailing, AStyle.FontStyle);
    Content.Right := Content.Right - Reserve;
  end;
  if Content.Width < 1 then
    Exit;
  if tcsDisabled in AState then
  begin
    Fore := Pal.AccentFillDisabled;
    Back := Pal.ControlStrongStrokeDisabled;
  end
  else
  begin
    if TAlphaColorRec(AStyle.Color).A > 0 then
      Fore := AStyle.Color
    else
      Fore := Pal.AccentFillDefault;
    Back := Pal.ControlStrongStrokeDefault;
  end;
  // ProgressBar: the 1 px track centred in the 3 px indicator row.
  Top := Round((ARect.Top + ARect.Bottom - WinUITableProgressHeight) / 2);
  Track := TRectF.Create(Round(Content.Left), Top + 1, Round(Content.Right), Top + 1 + WinUITableProgressTrackHeight);
  FillRoundRect(Canvas, Track, WinUITableProgressTrackRadius, Back, AbsoluteOpacity);
  Bar := TRectF.Create(Track.Left, Top, Track.Left + Round(Frac * Track.Width), Top + WinUITableProgressHeight);
  if Bar.Width > 0 then
    FillRoundRect(Canvas, Bar, Min(WinUITableProgressRadius, Bar.Width / 2), Fore, AbsoluteOpacity);
end;

function TCWSFMXCustomTableView.RatingStarRects(const AColumn: TCWSFMXTableColumn;
  const ARect: TRectF): TArray<TRectF>;
var
  Box: TRectF;
  I, N: Integer;
begin
  { The star boxes of RatingControl: 16 px, 8 px apart, placed by the
    alignment of the column (they become parts the pointer presses once
    ratings can be edited, and the hit test cannot see OnGetCellStyle). }
  N := AColumn.MaxRating;
  Box := KindBox(CellContentRect(ARect), N * WinUITableRatingStarSize + (N - 1) * WinUITableRatingSpacing,
    WinUITableRatingStarSize, AColumn.Alignment);
  SetLength(Result, N);
  for I := 0 to N - 1 do
  begin
    Result[I] := TRectF.Create(0, 0, WinUITableRatingStarSize, WinUITableRatingStarSize);
    Result[I].Offset(Box.Left + I * (WinUITableRatingStarSize + WinUITableRatingSpacing), Box.Top);
  end;
end;

procedure TCWSFMXCustomTableView.DrawRatingCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ARect: TRectF; const AState: TCWSFMXTableCellStates;
  const AStyle: TCWSFMXTableCellStyle);
var
  Pal: TCWSFMXPalette;
  Value, Fill: Double;
  Stars: TArray<TRectF>;
  I: Integer;
  SetColor, UnsetColor: TAlphaColor;
  State: TCanvasSaveState;
  Editable: Boolean;
begin
  Editable := CanEditCell(AColumn, ARow);
  // An editable empty cell shows its unset stars (they take the click).
  if not GetCellNumber(AColumn.Index, ARow, Value) then
    if Editable then
      Value := 0
    else
      Exit;
  Pal := Palette;
  if tcsDisabled in AState then
  begin
    SetColor := Pal.TextFillDisabled;
    UnsetColor := Pal.TextFillDisabled;
  end
  else
  begin
    if TAlphaColorRec(AStyle.Color).A > 0 then
      SetColor := AStyle.Color
    else
      SetColor := Pal.AccentFillDefault;        // RatingControlSelectedForeground
    if TAlphaColorRec(AColumn.UnsetColor).A > 0 then
      UnsetColor := AColumn.UnsetColor
    else
      UnsetColor := Pal.TextFillSecondary;      // RatingControlUnselectedForeground
    { Pointer over an editable rating: the value under the pointer in
      AccentFillColorDefault. The empty stars keep their color: the WinUI
      pointer-over color (ControlAltFillColorTertiary) nearly hides them. }
    if Editable and (tcsHot in AState) and (FHoverElement >= 0) then
      Value := RatingElementValue(AColumn, FHoverElement);
  end;
  Stars := RatingStarRects(AColumn, ARect);
  for I := 0 to High(Stars) do
  begin
    Fill := EnsureRange(Value - I, 0, 1);
    if Fill < 1 then
      DrawIconGlyph(Canvas, Stars[I], WinUITableRatingGlyphUnset, '', WinUITableRatingStarSize,
        UnsetColor, AbsoluteOpacity);
    if Fill >= 1 then
      DrawIconGlyph(Canvas, Stars[I], WinUITableRatingGlyphSet, '', WinUITableRatingStarSize,
        SetColor, AbsoluteOpacity)
    else if Fill > 0 then
    begin
      // A part of a star: the set glyph cut at the fraction.
      State := Canvas.SaveState;
      try
        Canvas.IntersectClipRect(TRectF.Create(Stars[I].Left, Stars[I].Top,
          Stars[I].Left + Fill * Stars[I].Width, Stars[I].Bottom));
        DrawIconGlyph(Canvas, Stars[I], WinUITableRatingGlyphSet, '', WinUITableRatingStarSize,
          SetColor, AbsoluteOpacity);
      finally
        Canvas.RestoreState(State);
      end;
    end;
  end;
end;

function TCWSFMXCustomTableView.CellPicture(const AColumn: TCWSFMXTableColumn;
  const ARow, ADefaultIndex: Integer; const ASize: TSizeF): TBitmap;
var
  Index: Integer;
begin
  Result := nil;
  Index := ADefaultIndex;
  if Assigned(FOnGetCellImage) then
    FOnGetCellImage(Self, AColumn, ARow, Index, Result);
  if Result = nil then
    Result := CachedImage(Index, ASize);
end;

procedure TCWSFMXCustomTableView.DrawAvatarCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ARect: TRectF; const AState: TCWSFMXTableCellStates;
  const AStyle: TCWSFMXTableCellStyle; const ATextColor: TAlphaColor);
var
  Pal: TCWSFMXPalette;
  Name, Initials: string;
  Content, Circle, Inner: TRectF;
  D: Integer;
  W, FontSize: Single;
  Fill, Ink: TAlphaColor;
  Rec: TAlphaColorRec;
  Photo: TBitmap;
begin
  Name := GetCellText(AColumn.Index, ARow);
  Photo := CellPicture(AColumn, ARow, -1, TSizeF.Create(KindImageSize(AColumn), KindImageSize(AColumn)));
  if (Trim(Name) = '') and (Photo = nil) then
    Exit;
  Pal := Palette;
  D := KindImageSize(AColumn);
  Content := CellContentRect(ARect);
  W := D;
  if AColumn.ShowText then
    W := Content.Width; // circle and name start at the leading edge
  Circle := KindBox(Content, W, D, AStyle.Alignment);
  Circle.Right := Circle.Left + D;
  if (Photo <> nil) and not Photo.IsEmpty then
  begin
    // The photo inside the circle (PersonPicture ProfilePicture).
    Canvas.Fill.Kind := TBrushKind.Bitmap;
    Canvas.Fill.Bitmap.Bitmap := Photo;
    Canvas.Fill.Bitmap.WrapMode := TWrapMode.TileStretch;
    Canvas.FillEllipse(Circle, AbsoluteOpacity);
    Canvas.Fill.Kind := TBrushKind.Solid;
  end
  else
  begin
    // PersonPictureEllipseFillThemeBrush, edge PersonPictureEllipseFillStrokeBrush.
    if TAlphaColorRec(AStyle.Color).A > 0 then
      Fill := AStyle.Color
    else
      Fill := Pal.ControlAltFillQuarternary;
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Fill;
    Canvas.FillEllipse(Circle, AbsoluteOpacity);
    Inner := Circle;
    Inner.Inflate(-0.5, -0.5);
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := Pal.CardStrokeDefault;
    Canvas.Stroke.Thickness := 1;
    Canvas.DrawEllipse(Inner, AbsoluteOpacity);
    // Initials: TextFillColorPrimary, or black / white on a color of your own.
    if tcsDisabled in AState then
      Ink := Pal.TextFillDisabled
    else if (TAlphaColorRec(AStyle.Color).A >= 128) then
    begin
      Rec := TAlphaColorRec(AStyle.Color);
      if 0.2126 * Rec.R + 0.7152 * Rec.G + 0.0722 * Rec.B >= 140 then
        Ink := $E4000000
      else
        Ink := TAlphaColors.White;
    end
    else
      Ink := Pal.TextFillPrimary;
    FontSize := Max(1, D * WinUITableAvatarInitialsScale);
    Initials := WinUIInitials(Name);
    if Initials <> '' then
      DrawWinUIText(Canvas, Circle, Initials, WinUIFontFamilyForSize(FontSize), FontSize,
        TFontWeight.Semibold, Ink, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center)
    else
      DrawIconGlyph(Canvas, Circle, WinUITableAvatarGlyph, '', FontSize, Ink, AbsoluteOpacity);
  end;
  if AColumn.ShowText then
    DrawText(TRectF.Create(Circle.Right + WinUITableKindTextGap, Content.Top, Content.Right, Content.Bottom),
      Name, TFontWeight.Regular, ATextColor, TTextAlign.Leading, AStyle.FontStyle);
end;

procedure TCWSFMXCustomTableView.DrawLookupCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ARect: TRectF; const AState: TCWSFMXTableCellStates;
  const AStyle: TCWSFMXTableCellStyle; const AColor: TAlphaColor);
var
  Content, Box: TRectF;
  Chevron: Boolean;
begin
  { The text; an editable cell shows the 12 px ComboBox chevron at the
    trailing edge while its row is under the pointer or selected, or its list
    is open. }
  Content := CellContentRect(ARect);
  Chevron := not (tcsDisabled in AState) and
    (([tcsRowHot, tcsSelected] * AState <> []) or (LookupIsOpen and (FLookupColumn = AColumn.Index) and (FLookupRow = ARow))) and
    CanEditCell(AColumn, ARow);
  if Chevron then
  begin
    Box := TRectF.Create(0, 0, WinUIChevronSize, WinUIChevronSize);
    Box.SetLocation(Round(ARect.Right - WinUITableGridLineWidth - WinUITableCellPaddingRight - WinUIChevronSize + 4),
      ARect.Top + Round((ARect.Height - WinUIChevronSize) / 2));
    DrawWinUIChevronDown(Canvas, Box, Palette.TextFillSecondary, False, AbsoluteOpacity);
    Content.Right := Box.Left - 4;
  end;
  DrawText(Content, GetCellText(AColumn.Index, ARow), TFontWeight.Regular, AColor, AStyle.Alignment,
    AStyle.FontStyle);
end;

procedure TCWSFMXCustomTableView.DrawButtonsCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ARect: TRectF; const AState: TCWSFMXTableCellStates);
var
  Pal: TCWSFMXPalette;
  Slots: TArray<TCWSFMXTableButtonSlot>;
  I: Integer;
  B: TCWSFMXTableCellButton;
  Off, Hot, Down: Boolean;
  Fill, Stroke, Fore: TAlphaColor;
  R, IconBox, TextBox: TRectF;
  Pic: TBitmap;
begin
  { Button / SubtleButtonStyle / AccentButtonStyle brushes of WinUI. The
    standard border is the flat ControlStrokeColorDefault, not the elevation
    gradient of a full Button (too small to tell apart at 1 px in a row). }
  Pal := Palette;
  Slots := ButtonSlots(AColumn, ARow, ARect);
  for I := 0 to High(Slots) do
  begin
    if not Slots[I].Visible then
      Continue;
    B := AColumn.Buttons[I];
    R := Slots[I].Rect;
    Off := not Slots[I].Enabled or (tcsDisabled in AState);
    Hot := not Off and (tcsHot in AState) and (FHoverElement = I);
    Down := Hot and (FPressedRow = ARow) and (FPressedColumn = FHoverColumn) and
      (FPressedElement = I);
    Stroke := TAlphaColors.Null;
    case B.Style of
      tbsStandard:
        begin
          if Off then
            Fill := Pal.ControlFillDisabled
          else if Down then
            Fill := Pal.ControlFillTertiary
          else if Hot then
            Fill := Pal.ControlFillSecondary
          else
            Fill := Pal.ControlFillDefault;
          Stroke := Pal.ControlStrokeDefault;
        end;
      tbsAccent:
        if Off then
          Fill := Pal.AccentFillDisabled
        else if Down then
          Fill := Pal.AccentFillTertiary
        else if Hot then
          Fill := Pal.AccentFillSecondary
        else
          Fill := Pal.AccentFillDefault;
    else
      if Off then
        Fill := Pal.SubtleFillDisabled
      else if Down then
        Fill := Pal.SubtleFillTertiary
      else if Hot then
        Fill := Pal.SubtleFillSecondary
      else
        Fill := Pal.SubtleFillTransparent;
    end;
    if B.Style = tbsAccent then
    begin
      if Off then
        Fore := Pal.TextOnAccentFillDisabled
      else if Down then
        Fore := Pal.TextOnAccentFillSecondary
      else
        Fore := Pal.TextOnAccentFillPrimary;
    end
    else if Off then
      Fore := Pal.TextFillDisabled
    else if Down then
      Fore := Pal.TextFillSecondary
    else
      Fore := Pal.TextFillPrimary;
    if TAlphaColorRec(Stroke).A > 0 then
    begin
      FillRoundRect(Canvas, R, WinUITableButtonRadius, Stroke);
      R.Inflate(-1, -1);
      FillRoundRect(Canvas, R, WinUITableButtonRadius - 1, Fill);
      R.Inflate(1, 1);
    end
    else if TAlphaColorRec(Fill).A > 0 then
      FillRoundRect(Canvas, R, WinUITableButtonRadius, Fill);
    // Icon: centred without a text, else 11 px from the left edge.
    if Slots[I].Text = '' then
      IconBox := TRectF.Create(0, 0, WinUITableButtonIconSize, WinUITableButtonIconSize)
        .CenterAt(R)
    else
      IconBox := TRectF.Create(R.Left + WinUITableButtonPaddingX, 0,
        R.Left + WinUITableButtonPaddingX + WinUITableButtonIconSize, WinUITableButtonIconSize);
    IconBox.SetLocation(Round(IconBox.Left), R.Top + Round((R.Height - WinUITableButtonIconSize) / 2));
    TextBox := TRectF.Create(R.Left + WinUITableButtonPaddingX, R.Top,
      R.Right - WinUITableButtonPaddingX + 2, R.Bottom);
    if Slots[I].Glyph <> '' then
    begin
      DrawIconGlyph(Canvas, B.Icon.OffsetRect(IconBox), Slots[I].Glyph, B.Icon.GlyphFamily, WinUITableButtonIconSize, Fore, 1);
      TextBox.Left := IconBox.Right + WinUITableButtonIconGap;
    end
    else if not B.Icon.IsEmpty then
    begin
      // Accent layer: one color when disabled and on the accent fill.
      B.Icon.PaintTwoTone(Canvas, IconBox, Fore, IconAccentColor(Pal, Fore, Off or (B.Style = tbsAccent)), 1,
        WinUITableButtonIconSize);
      TextBox.Left := IconBox.Right + WinUITableButtonIconGap;
    end
    else if (B.ImageIndex >= 0) and (FImages <> nil) then
    begin
      Pic := CachedImage(B.ImageIndex, IconBox.Size);
      if Pic <> nil then
        DrawPicture(Pic, B.Icon.OffsetRect(IconBox), IfThen(Off, 0.4, 1));
      TextBox.Left := IconBox.Right + WinUITableButtonIconGap;
    end;
    DrawText(TextBox, Slots[I].Text, TFontWeight.Regular, Fore, TTextAlign.Leading, []);
  end;
end;

procedure TCWSFMXCustomTableView.DrawImageCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ARect: TRectF; const AStyle: TCWSFMXTableCellStyle);
var
  Value: Double;
  Index, S: Integer;
  Bmp: TBitmap;
begin
  Index := -1;
  if GetCellNumber(AColumn.Index, ARow, Value) then
    Index := Round(Value);
  S := KindImageSize(AColumn);
  Bmp := CellPicture(AColumn, ARow, Index, TSizeF.Create(S, S));
  DrawPicture(Bmp, KindBox(CellContentRect(ARect), S, S, AStyle.Alignment), AbsoluteOpacity);
end;

procedure TCWSFMXCustomTableView.DrawPlaceholder(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer; const ARect: TRectF);
var
  Content: TRectF;
  W: Single;
begin
  { A bar where the text will be, 40 .. 80 % of the cell, so that a page of
    them reads as text and not as a block. }
  Content := CellContentRect(ARect);
  W := Round(Content.Width * (40 + 10 * ((Int64(ARow) * 3 + AColumn.Index * 7) mod 5)) / 100);
  if W >= 1 then
    FillRoundRect(Canvas, KindBox(Content, W, WinUITablePlaceholderHeight, AColumn.Alignment),
      Min(WinUITablePlaceholderRadius, W / 2), Palette.ControlAltFillQuarternary, AbsoluteOpacity);
end;

function TCWSFMXCustomTableView.GetCellNumber(const AColumn, ARow: Integer; out AValue: Double): Boolean;
var
  S: string;
begin
  S := GetCellText(AColumn, ARow);
  S := S.Replace('%', '').Replace(' ', '').Replace(#$A0, '').Replace(#$202F, '');
  if S = '' then
    Exit(False);
  Result := TryStrToFloat(S, AValue) or TryStrToFloat(S, AValue, TFormatSettings.Invariant);
end;

procedure TCWSFMXCustomTableView.DrawCorner(const AOrigin: TPointF; const ACorner: Integer;
  const AFill, ARing: TAlphaColor; const AOpacity: Single);
var
  R, C: Integer;
  X, Y, Fill, Ring: Single;
begin
  { The 5 x 5 pixels of a corner (WinUICornerOuter / Inner coverage, the
    tables of the 4 px WinUI corners): the fill inside the border, the ring
    over it. AOrigin is the outer corner pixel. }
  for R := 0 to WinUICornerSize - 1 do
    for C := 0 to WinUICornerSize - 1 do
    begin
      if ACorner in [0, 2] then
        X := AOrigin.X + C
      else
        X := AOrigin.X - C;
      if ACorner in [0, 1] then
        Y := AOrigin.Y + R
      else
        Y := AOrigin.Y - R;
      Fill := WinUICornerInner[ACorner, R, C];
      Ring := WinUICornerOuter[ACorner, R, C] - Fill;
      Canvas.Fill.Kind := TBrushKind.Solid;
      if (Fill > 0) and (TAlphaColorRec(AFill).A > 0) then
      begin
        Canvas.Fill.Color := AFill;
        Canvas.FillRect(TRectF.Create(X, Y, X + 1, Y + 1), 0, 0, [], AOpacity * Fill);
      end;
      if Ring > 0 then
      begin
        Canvas.Fill.Color := ARing;
        Canvas.FillRect(TRectF.Create(X, Y, X + 1, Y + 1), 0, 0, [], AOpacity * Ring);
      end;
    end;
end;

procedure TCWSFMXCustomTableView.PaintRows(const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  Body, Inner, RowR, CellR, Pill: TRectF;
  Pitch, RowH, First, Row, Count: Integer;
  SY: Int64;
  Y, L: Single;
  Back, VLine, CellMark: TAlphaColor;
  HLines, VLines, Access: Boolean;
  State: TCanvasSaveState;

  procedure PaintCells(const AFrom, ATo: Integer; const AClipLeft: Single);
  var
    State: TCanvasSaveState;
  var
    I: Integer;
    Col: TCWSFMXTableColumn;
    States: TCWSFMXTableCellStates;
    Style: TCWSFMXTableCellStyle;
    Overlay: TAlphaColor;
    Default, CellLoaded: Boolean;
  begin
    for I := AFrom to ATo do
    begin
      L := ColumnScreenLeft(I);
      if (L >= Inner.Right) or (L + FColWidth[I] <= AClipLeft) then
        Continue;
      Col := FColumns[FVisCols[I]];
      CellR := TRectF.Create(L, RowR.Top, L + FColWidth[I], RowR.Bottom);
      States := CellStates(Row, I);
      Style.Fill := TAlphaColors.Null;
      Style.TextColor := TAlphaColors.Null;
      Style.FontStyle := [];
      Style.Alignment := Col.Alignment;
      Style.Color := Col.Color;
      CellLoaded := IsCellLoaded(Col.Index, Row);
      if Access and CellLoaded and Assigned(FOnGetCellStyle) then
        FOnGetCellStyle(Self, Col, Row, States, Style);
      State := Canvas.SaveState;
      try
        Canvas.IntersectClipRect(TRectF.Create(Max(L, AClipLeft), RowR.Top,
          Min(L + FColWidth[I], Inner.Right), RowR.Bottom));
        if TAlphaColorRec(Style.Fill).A > 0 then
        begin
          // The cell color, then the row state again so hover and selection show on it.
          Canvas.Fill.Kind := TBrushKind.Solid;
          Canvas.Fill.Color := Style.Fill;
          Canvas.FillRect(CellR, 0, 0, [], AOpacity);
          Overlay := RowStateFill(Row);
          if TAlphaColorRec(Overlay).A > 0 then
          begin
            Canvas.Fill.Color := Overlay;
            Canvas.FillRect(CellR, 0, 0, [], AOpacity);
          end;
        end;
        if (FSelectionUnit = tsuCell) and (tcsSelected in States) then
        begin
          Canvas.Fill.Kind := TBrushKind.Solid;
          Canvas.Fill.Color := WithOpacity(CellMark, WinUITableSelectedCellOpacity);
          Canvas.FillRect(CellR, 0, 0, [], AOpacity);
        end;
        Default := CellLoaded;
        if not CellLoaded then
          DrawPlaceholder(Col, Row, CellR)
        else if Access and Assigned(FOnDrawCell) then
          FOnDrawCell(Self, Canvas, Col, Row, CellR, States, Style, Default);
        // The cell under an open editor shows the editor only.
        if Default and not (FEditing and (Row = FEditRow) and (Col.Index = FEditColumn)) then
          DefaultDrawCell(Col, Row, CellR, States, Style);
      finally
        Canvas.RestoreState(State);
      end;
      // AutoFitColumns: the right edge of the last column is the table border.
      if VLines and not (FAutoFitColumns and (I = High(FVisCols))) then
      begin
        Canvas.Fill.Color := VLine;
        Canvas.FillRect(TRectF.Create(L + FColWidth[I] - WinUITableGridLineWidth, RowR.Top,
          L + FColWidth[I], RowR.Bottom), 0, 0, [], AOpacity);
      end;
      if (FSelectionUnit = tsuCell) and (tcsSelected in States) then
        PaintCellEdges(I, Row, CellR, AClipLeft, AOpacity);
    end;
  end;

begin
  Count := GetRowCount;
  if Count = 0 then
    Exit;
  Pal := Palette;
  EnsureLayout;
  Inner := InnerRect;
  Body := BodyRect;
  RowH := RowHeight;
  Pitch := RowPitch;
  HLines := FGridLines in [tglAll, tglHorizontal];
  VLines := FGridLines in [tglAll, tglVertical];
  if Pal.IsDark then
    VLine := WithOpacity(TAlphaColors.White, WinUITableVerticalLineOpacity)
  else
    VLine := WithOpacity(TAlphaColors.Black, WinUITableVerticalLineOpacity);
  CellMark := SelectedCellColor;
  SY := Round(FScrollY);
  First := SY div Pitch;
  State := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(Body);
    Canvas.Fill.Kind := TBrushKind.Solid;
    Row := First;
    Y := Body.Top + Integer(Int64(First) * Pitch - SY);
    while (Row < Count) and (Y < Body.Bottom) do
    begin
      RowR := TRectF.Create(Inner.Left, Y, Inner.Right, Y + RowH);
      Back := RowBackground(Row);
      if TAlphaColorRec(Back).A > 0 then
      begin
        Canvas.Fill.Color := Back;
        Canvas.FillRect(RowR, 0, 0, [], AOpacity);
      end;
      // Scrolled columns, clipped at the frozen edge, then the frozen ones.
      Access := (Assigned(FOnGetCellStyle) or Assigned(FOnDrawCell)) and BeginRowAccess(Row);
      try
        PaintCells(FFrozenCount, High(FVisCols), Inner.Left + FFrozenWidth);
        PaintCells(0, FFrozenCount - 1, Inner.Left);
      finally
        if Access then
          EndRowAccess;
      end;
      if (FSelectionUnit = tsuRow) and IsRowSelected(Row) then
      begin
        Pill := TRectF.Create(0, 0, WinUITableSelectionPillWidth, WinUITableSelectionPillHeight);
        Pill.Offset(Inner.Left + WinUITableSelectionPillLeft,
          RowR.Top + (RowH - WinUITableSelectionPillHeight) div 2);
        if AbsoluteEnabled then
          FillRoundRect(Canvas, Pill, WinUITableSelectionPillRadius, Pal.Accent.Base, AOpacity)
        else
          FillRoundRect(Canvas, Pill, WinUITableSelectionPillRadius, Pal.AccentFillDisabled, AOpacity);
      end;
      if HLines then
      begin
        Canvas.Fill.Color := Pal.DividerStrokeDefault;
        Canvas.FillRect(TRectF.Create(Inner.Left, RowR.Bottom, Inner.Right,
          RowR.Bottom + WinUITableGridLineWidth), 0, 0, [], AOpacity);
      end;
      Inc(Row);
      Y := Y + Pitch;
    end;
  finally
    Canvas.RestoreState(State);
  end;
end;

procedure TCWSFMXCustomTableView.PaintHeader(const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  Head, Inner, CellR, GlyphR: TRectF;
  Fill, TextColor, Sep, Overlay: TAlphaColor;
  Edge: Single;
  State: TCanvasSaveState;

  procedure PaintCells(const AFrom, ATo: Integer; const AClipLeft: Single);
  var
    State: TCanvasSaveState;
  var
    I: Integer;
    L: Single;
    Col: TCWSFMXTableColumn;
    Dir: TCWSFMXTableSortDirection;
  begin
    for I := AFrom to ATo do
    begin
      L := ColumnScreenLeft(I);
      if (L >= Inner.Right) or (L + FColWidth[I] <= AClipLeft) then
        Continue;
      Col := FColumns[FVisCols[I]];
      State := Canvas.SaveState;
      try
        Canvas.IntersectClipRect(TRectF.Create(Max(L, AClipLeft), Head.Top,
          Min(L + FColWidth[I], Inner.Right), Head.Bottom));
        Overlay := TAlphaColors.Null;
        if AbsoluteEnabled and ((FCanUserSortColumns and Col.CanSort) or CanPickColumn(Col)) and
          (FResizeColumn < 0) then
          if (I = FPressedHeader) and (I = FHoverHeader) then
            Overlay := Pal.SubtleFillSecondary
          else if (I = FHoverHeader) and (FPressedHeader < 0) then
            Overlay := Pal.SubtleFillTertiary;
        if TAlphaColorRec(Overlay).A > 0 then
        begin
          Canvas.Fill.Color := Overlay;
          Canvas.FillRect(TRectF.Create(L, Head.Top, L + FColWidth[I] - WinUITableGridLineWidth,
            Head.Bottom), 0, 0, [], AOpacity);
        end;
        CellR := TRectF.Create(L + WinUITableCellPaddingX, Head.Top,
          L + FColWidth[I] - WinUITableCellPaddingRight, Head.Bottom);
        Dir := tsdNone;
        if FSortColumn = FVisCols[I] then
          Dir := FSortDirection;
        if Dir <> tsdNone then
        begin
          GlyphR := TRectF.Create(0, 0, WinUITableSortBoxWidth, WinUITableSortBoxWidth);
          GlyphR.Offset(L + FColWidth[I] - WinUITableGridLineWidth - WinUITableSortBoxMargin -
            WinUITableSortBoxWidth, Head.Top + (Head.Height - WinUITableSortBoxWidth) / 2);
          GlyphR := TRectF.Create(Round(GlyphR.Left), Round(GlyphR.Top), Round(GlyphR.Right),
            Round(GlyphR.Bottom));
          if Dir = tsdAscending then
            DrawWinUIText(Canvas, GlyphR, WinUITableSortGlyphUp, WinUISymbolFontFamily,
              WinUITableSortGlyphSize, TFontWeight.Regular, TextColor, AOpacity,
              TTextAlign.Center, TTextAlign.Center)
          else
            DrawWinUIText(Canvas, GlyphR, WinUITableSortGlyphDown, WinUISymbolFontFamily,
              WinUITableSortGlyphSize, TFontWeight.Regular, TextColor, AOpacity,
              TTextAlign.Center, TTextAlign.Center);
          CellR.Right := Min(CellR.Right, GlyphR.Left - WinUITableSortBoxMargin);
        end;
        DrawText(CellR, GetColumnHeader(Col.Index), TFontWeight.Semibold, TextColor, Col.Alignment);
      finally
        Canvas.RestoreState(State);
      end;
      // Header separator: the last pixel of the column, always shown.
      Edge := L + FColWidth[I];
      if (Edge <= Inner.Right) and not (FAutoFitColumns and (I = High(FVisCols))) then
      begin
        Canvas.Fill.Color := Sep;
        Canvas.FillRect(TRectF.Create(Edge - WinUITableGridLineWidth, Head.Top, Edge, Head.Bottom),
          0, 0, [], AOpacity);
      end;
    end;
  end;

begin
  if not FShowHeader then
    Exit;
  Pal := Palette;
  EnsureLayout;
  Inner := InnerRect;
  Head := HeaderRect;
  Fill := Pal.SubtleFillSecondary;
  if AbsoluteEnabled then
    TextColor := Pal.TextFillPrimary
  else
    TextColor := Pal.TextFillDisabled;
  if Pal.IsDark then
    Sep := WithOpacity(TAlphaColors.White, WinUITableVerticalLineOpacity)
  else
    Sep := WithOpacity(TAlphaColors.Black, WinUITableVerticalLineOpacity);
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := Fill;
  { The header fill between the top corners; the corner pixels are drawn
    with the border. }
  Canvas.FillRect(TRectF.Create(Inner.Left + WinUICornerSize - 1, Head.Top,
    Inner.Right - WinUICornerSize + 1, Head.Top + WinUICornerSize - 1), 0, 0, [], AOpacity);
  Canvas.FillRect(TRectF.Create(Inner.Left, Head.Top + WinUICornerSize - 1, Inner.Right,
    Head.Bottom), 0, 0, [], AOpacity);
  State := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(Head);
    PaintCells(FFrozenCount, High(FVisCols), Inner.Left + FFrozenWidth);
    PaintCells(0, FFrozenCount - 1, Inner.Left);
  finally
    Canvas.RestoreState(State);
  end;
end;

procedure TCWSFMXCustomTableView.PaintBorder(const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  R: TRectF;
  Ring, TopFill: TAlphaColor;
  S: Integer;
begin
  Pal := Palette;
  R := LocalRect;
  Ring := Pal.DividerStrokeDefault;
  S := WinUICornerSize;
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := Ring;
  Canvas.FillRect(TRectF.Create(R.Left + S, R.Top, R.Right - S, R.Top + 1), 0, 0, [], AOpacity);
  Canvas.FillRect(TRectF.Create(R.Left + S, R.Bottom - 1, R.Right - S, R.Bottom), 0, 0, [], AOpacity);
  Canvas.FillRect(TRectF.Create(R.Left, R.Top + S, R.Left + 1, R.Bottom - S), 0, 0, [], AOpacity);
  Canvas.FillRect(TRectF.Create(R.Right - 1, R.Top + S, R.Right, R.Bottom - S), 0, 0, [], AOpacity);
  if FShowHeader then
    TopFill := Pal.SubtleFillSecondary
  else
    TopFill := TAlphaColors.Null;
  DrawCorner(TPointF.Create(R.Left, R.Top), 0, TopFill, Ring, AOpacity);
  DrawCorner(TPointF.Create(R.Right - 1, R.Top), 1, TopFill, Ring, AOpacity);
  DrawCorner(TPointF.Create(R.Left, R.Bottom - 1), 2, TAlphaColors.Null, Ring, AOpacity);
  DrawCorner(TPointF.Create(R.Right - 1, R.Bottom - 1), 3, TAlphaColors.Null, Ring, AOpacity);
end;

procedure TCWSFMXCustomTableView.PaintEmpty(const AOpacity: Single);
var
  Body: TRectF;
  Pal: TCWSFMXPalette;
  W: Single;
begin
  if (GetRowCount > 0) or (FEmptyText = '') then
    Exit;
  Pal := Palette;
  Body := BodyRect;
  W := Min(Body.Width, MeasureWinUIText(FEmptyText, WinUIFontFamilyForSize(WinUIControlFontSize),
    WinUIControlFontSize, TFontWeight.Regular));
  Body.Left := Body.Left + Round((Body.Width - W) / 2);
  Body.Right := Body.Left + W;
  if AbsoluteEnabled then
    DrawText(Body, FEmptyText, TFontWeight.Regular, Pal.TextFillSecondary, TTextAlign.Leading)
  else
    DrawText(Body, FEmptyText, TFontWeight.Regular, Pal.TextFillDisabled, TTextAlign.Leading);
end;

procedure TCWSFMXCustomTableView.PaintFocus(const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  R, Body, Cell: TRectF;
  Thick: TRectF;
  OnRow: Boolean;
  State: TCanvasSaveState;
begin
  if not (IsFocused and FFocusVisual) then
    Exit;
  Pal := Palette;
  Body := BodyRect;
  OnRow := (FCurrentIndex >= 0) and (FCurrentIndex < GetRowCount);
  if OnRow then
  begin
    // TableViewRowFocusVisualMargin 0,-1,0,-1: over the grid lines around the row.
    R := TRectF.Create(InnerRect.Left, RowTop(FCurrentIndex) - 1, InnerRect.Right, 0);
    R.Bottom := R.Top + RowHeight + 2;
    if (FSelectionUnit = tsuCell) and (VisibleIndexOf(FCurrentColumn) >= 0) then
    begin
      Cell := CellRect(FCurrentColumn, FCurrentIndex);
      R.Left := Max(R.Left, Cell.Left - 1);
      R.Right := Min(R.Right, Cell.Right);
    end;
  end
  else
    R := LocalRect;
  State := Canvas.SaveState;
  try
    if OnRow then
      Canvas.IntersectClipRect(TRectF.Create(Body.Left, Body.Top - 1, Body.Right, Body.Bottom));
    Thick := TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
      WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness);
    DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUITableCornerRadius), Thick,
      TAlphaColors.Null, Pal.FocusStrokeOuter, AOpacity);
    R.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
    Thick := TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
      WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness);
    DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUITableCornerRadius -
      WinUIFocusStrokeOuterThickness), Thick, TAlphaColors.Null, Pal.FocusStrokeInner, AOpacity);
  finally
    Canvas.RestoreState(State);
  end;
end;

procedure TCWSFMXCustomTableView.Paint;
var
  Op: Single;
begin
  inherited;
  Op := AbsoluteOpacity;
  PaintRows(Op);
  PaintEmpty(Op);
  PaintHeader(Op);
  PaintBorder(Op);
  PaintFocus(Op);
  if (csDesigning in ComponentState) and (FColumns.Count = 0) then
    DrawText(BodyRect, 'Add columns in the Columns property', TFontWeight.Regular,
      Palette.TextFillSecondary, TTextAlign.Center);
end;

{ Scrolling }

procedure TCWSFMXCustomTableView.GetScrollInfo(const AVertical: Boolean; out APosition, ARange,
  AViewport, AExtent: Single);
var
  Pos, Range, Viewport, Extent: Double;
begin
  GetScrollMetrics(AVertical, Pos, Range, Viewport, Extent);
  APosition := Pos;
  ARange := Range;
  AViewport := Viewport;
  AExtent := Extent;
end;

procedure TCWSFMXCustomTableView.GetScrollMetrics(const AVertical: Boolean; out APosition, ARange,
  AViewport, AExtent: Double);
begin
  EnsureLayout;
  if AVertical then
  begin
    AViewport := BodyRect.Height;
    AExtent := Int64(GetRowCount) * RowPitch;
    APosition := FScrollY;
  end
  else
  begin
    AViewport := InnerRect.Width;
    AExtent := FTotalWidth;
    APosition := FScrollX;
  end;
  ARange := Max(0, AExtent - AViewport);
end;

procedure TCWSFMXCustomTableView.SetScrollPosition(const AVertical: Boolean; const APosition: Single);
var
  Pos, Range, Viewport, Extent: Double;
begin
  FWheelActive := False;
  GetScrollMetrics(AVertical, Pos, Range, Viewport, Extent);
  // The caller (the scroll bar) had the values of GetScrollInfo.
  MoveTo(AVertical, WinUIExactScrollPosition(APosition, Pos, Range));
end;

procedure TCWSFMXCustomTableView.MoveTo(const AVertical: Boolean; const APosition: Double);
var
  Pos, Range, Viewport, Extent, V: Double;
  X: Single;
begin
  GetScrollMetrics(AVertical, Pos, Range, Viewport, Extent);
  V := EnsureRange(APosition, 0, Range);
  if AVertical then
  begin
    if SameValue(V, FScrollY) then
      Exit;
    ScrollVertically(V);
  end
  else
  begin
    X := V;
    if SameValue(X, FScrollX) then
      Exit;
    FScrollX := X;
    PlaceEditor;
    UpdateHover;
    ShowIndicators;
    Repaint;
    FVBar.Repaint;
    FHBar.Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.ScrollVertically(const AOffset: Double);
begin
  FScrollY := AOffset;
  PlaceEditor;
  UpdateHover;
  ShowIndicators;
  Repaint;
  FVBar.Repaint;
  FHBar.Repaint;
  ViewChanged;
end;

procedure TCWSFMXCustomTableView.SetVerticalOffset(const AOffset: Double);
begin
  if SameValue(FScrollY, AOffset) then
    Exit;
  FScrollY := AOffset;
  PlaceEditor;
  UpdateHover;
  Repaint;
  FVBar.Repaint;
  ViewChanged;
end;

procedure TCWSFMXCustomTableView.SelectRow(const AIndex: Integer);
begin
  if FSelectionMode = tsmSingle then
    SelectedIndex := AIndex;
end;

procedure TCWSFMXCustomTableView.ScrollToRow(const ARow: Integer);
var
  Top, Bottom, View: Double;
begin
  if (ARow < 0) or (ARow >= GetRowCount) then
    Exit;
  FWheelActive := False;
  Top := Int64(ARow) * RowPitch;
  Bottom := Top + RowPitch;
  View := BodyRect.Height;
  if Top < FScrollY then
    MoveTo(True, Top)
  else if Bottom > FScrollY + View then
    MoveTo(True, Bottom - View);
end;

procedure TCWSFMXCustomTableView.StopWheel;
begin
  FWheelActive := False;
end;

function TCWSFMXCustomTableView.GetIndicatorOpacity: Single;
begin
  Result := FIndicator;
end;

procedure TCWSFMXCustomTableView.DefineProperties(Filer: TFiler);
begin
  inherited;
  // Removed option: read and ignored, never written back.
  Filer.DefineProperty('AutoHideScrollBar', ReadAutoHide, nil, False);
end;

procedure TCWSFMXCustomTableView.ReadAutoHide(Reader: TReader);
begin
  Reader.ReadBoolean;
end;

function TCWSFMXCustomTableView.GetScrollBarsEnabled: Boolean;
begin
  Result := AbsoluteEnabled;
end;

function TCWSFMXCustomTableView.PointerIn(const AArea: TRectF): Boolean;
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

procedure TCWSFMXCustomTableView.ShowIndicators;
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

procedure TCWSFMXCustomTableView.LayoutBars;
var
  Pos, Range, Viewport, Extent: Single;
  NeedV, NeedH: Boolean;
  Now_: Double;
  Inner, Body: TRectF;
  Inset, Cell: Single;
begin
  if FLayingOut or (FVBar = nil) or (FHBar = nil) then
    Exit;
  FLayingOut := True;
  try
    GetScrollInfo(True, Pos, Range, Viewport, Extent);
    NeedV := not (csDesigning in ComponentState) and (Range > 0.5);
    GetScrollInfo(False, Pos, Range, Viewport, Extent);
    NeedH := not (csDesigning in ComponentState) and (Range > 0.5);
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
    { Overlay bars inside the border: the vertical one beside the rows (the
      header stays clear), the horizontal one along the bottom. }
    Inner := InnerRect;
    Body := BodyRect;
    Inset := WinUIScrollBarMargin;
    Cell := WinUIScrollBarSize + WinUIScrollBarMargin;
    FVBar.Visible := NeedV;
    if NeedV then
      FVBar.BoundsRect := TRectF.Create(Inner.Right - Inset - WinUIScrollBarSize, Body.Top + Inset,
        Inner.Right - Inset, Max(Body.Top + Inset, Inner.Bottom - Inset - IfThen(NeedH, Cell, 0)));
    FHBar.Visible := NeedH;
    if NeedH then
      FHBar.BoundsRect := TRectF.Create(Inner.Left + Inset, Inner.Bottom - Inset - WinUIScrollBarSize,
        Max(Inner.Left + Inset, Inner.Right - Inset - IfThen(NeedV, Cell, 0)), Inner.Bottom - Inset);
    FVBar.BringToFront;
    FHBar.BringToFront;
    if not (NeedV or NeedH) then
    begin
      if not PointerIn(LocalRect) then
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

procedure TCWSFMXCustomTableView.MouseWheel(Shift: TShiftState; WheelDelta: Integer;
  var Handled: Boolean);
var
  Vertical: Boolean;
  Pos, Range, Viewport, Extent, Step, Base: Double;
begin
  inherited;
  if Handled or (WheelDelta = 0) then
    Exit;
  GetScrollMetrics(True, Pos, Range, Viewport, Extent);
  Vertical := (Range > 0) and ([ssShift, ssHorizontal] * Shift = []);
  if not Vertical then
  begin
    GetScrollMetrics(False, Pos, Range, Viewport, Extent);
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
  begin
    FWheelActive := False;
    MoveTo(Vertical, Pos + Step);
  end;
  ShowIndicators;
  Handled := True;
end;

procedure TCWSFMXCustomTableView.UpdateTimer;
begin
  if FTimer = nil then
    Exit;
  SetAnimating(FWheelActive or (FVBar.PressedPart <> sbpNone) or
    (FHBar.PressedPart <> sbpNone));
end;

procedure TCWSFMXCustomTableView.SetAnimating(const AOn: Boolean);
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

procedure TCWSFMXCustomTableView.AnimTick(const AFrameMs: Double);
begin
  TimerTick(nil);
end;

procedure TCWSFMXCustomTableView.TimerTick(Sender: TObject);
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
  // A drag held above or below the rows goes on (every 50 ms).
  if FDragSelecting and (Sender <> nil) and FPointerKnown and
    ((FPointer.Y < BodyRect.Top) or (FPointer.Y >= BodyRect.Bottom) or
    ((FSelectionUnit = tsuCell) and ((FPointer.X < BodyRect.Left) or (FPointer.X >= BodyRect.Right)))) then
    DragSelect(FPointer);
  Time := NowMs;
  if PointerIn(LocalRect) or FVBar.PointerOver or FHBar.PointerOver then
    ShowIndicators
  else if not FDragSelecting then
  begin
    // The pointer left while a bar had it: no leave event for the table.
    // (A drag over the edge keeps its pointer, or it would go on only once.)
    FPointerKnown := False;
    if ClearHover then
      Repaint;
  end;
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

{ Pointer }

procedure TCWSFMXCustomTableView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Col, ExitCount: Integer;
  Info: TCWSFMXTableHitInfo;
  InHeader: Boolean;
begin
  // A press anywhere in the table ends an open edit (it commits).
  FinishEdit;
  // A press of the left button ends an earlier one whose release never came.
  if (Button = TMouseButton.mbLeft) and (FDown or (FResizeColumn >= 0)) then
    CancelPointerStates;
  InHeader := FShowHeader and HeaderRect.Contains(TPointF.Create(X, Y));
  { FMX raises DblClick from the second press (inherited MouseDown). A double
    click in the header (a sort area or a gripper) is not on a row: no
    OnDblClick, so a handler that opens the row does not run for it. }
  FHeaderDblClick := InHeader and (Button = TMouseButton.mbLeft) and (ssDouble in Shift);
  ExitCount := FExitCount;
  FPointerFocus := True;
  FFocusVisual := False;
  if Button = TMouseButton.mbLeft then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
    FHeaderDblClick := False;
  end;
  { AutoCapture takes the pointer for every button, and FMX sends no release
    for a right click that opened the PopupMenu: the next click in the window
    would come here instead of its own control. }
  if Button <> TMouseButton.mbLeft then
    ReleaseCapture;
  { An OnMouseDown or OnDblClick handler showed a modal window (an edit
    dialog) or moved the focus away: the release of this press went to the
    other window. Nothing starts, or a resize would follow the pointer with
    no button down. }
  if FExitCount <> ExitCount then
  begin
    CancelPointerStates;
    Exit;
  end;
  if (Button <> TMouseButton.mbLeft) or not AbsoluteEnabled then
    Exit;
  FWheelActive := False;
  if InHeader then
  begin
    Col := GripperAt(X);
    if Col >= 0 then
    begin
      if ssDouble in Shift then
      begin
        // Double click on a gripper: the column fits its content (DataGrid, Explorer).
        FitColumnToContent(Col);
        UpdatePointerCursor;
      end
      else
      begin
        FResizeColumn := Col;
        FResizeStartX := X;
        FResizeStartWidth := FColWidth[Col];
        FResizeStartWidths := Copy(FColWidth);
      end;
    end
    else
      FPressedHeader := VisibleColumnAt(X);
  end
  else
  begin
    Info := GetHitInfo(X, Y);
    if Info.Area in [thaCell, thaBody] then
    begin
      FPressedRow := Info.Row;
      FPressedColumn := Info.VisibleColumn;
      FPressedElement := Info.Element;
      { WinUI starts an edit with a double click or a click on the current
        cell; the first click of a double click arrives as Click, the second
        as a press with ssDouble (see the FMX DblClick trap). }
      FPressedOnCurrent := (Info.Area = thaCell) and (Info.Row = FCurrentIndex) and
        (Info.Column = FCurrentColumn) and IsCellSelected(Info.Column, Info.Row);
      FPressedDouble := ssDouble in Shift;
      FPressedShift := Shift * [ssShift, ssCtrl];
      FDragSelecting := False;
      { tsmExtended: such a click changes the selection, it does not edit. }
      if (FSelectionMode = tsmExtended) and ((FPressedShift <> []) or (SelectedCount > 1) or
        ((FSelectionUnit = tsuCell) and (SelectedCellCount > 1))) then
      begin
        FPressedOnCurrent := False;
        FPressedDouble := FPressedDouble and (FPressedShift = []);
      end;
    end;
  end;
  Repaint;
end;

procedure TCWSFMXCustomTableView.MouseMove(Shift: TShiftState; X, Y: Single);
var
  NewWidth: Integer;
  Col: TCWSFMXTableColumn;
  P: TPointF;
begin
  inherited;
  if (FDown or (FResizeColumn >= 0)) and not (ssLeft in Shift) then
  begin
    // The pointer left the window with the button held (FMX moves to
    // -9999, -9999): keep the drag, ignore the position.
    if MouseLeftButtonDown then
      Exit;
    // A release the table did not see (a modal window or another window took it).
    CancelPointerStates;
  end;
  P := TPointF.Create(X, Y);
  FPointer := P;
  FPointerKnown := True;
  if FResizeColumn >= 0 then
  begin
    if FAutoFitColumns then
    begin
      ResizeFitted(FResizeColumn, FResizeStartWidth + Round(X - FResizeStartX));
      Exit;
    end;
    Col := FColumns[FVisCols[FResizeColumn]];
    NewWidth := Col.ClampWidth(FResizeStartWidth + Round(X - FResizeStartX));
    if NewWidth <> Col.Width then
    begin
      Col.Stretch := False;
      Col.Width := NewWidth;
    end;
    Exit;
  end;
  if (FSelectionMode = tsmExtended) and (ssLeft in Shift) and
    (FDragSelecting or ((FPressedRow >= 0) and (FPressedElement < 0))) then
    DragSelect(P);
  UpdatePointerCursor;
  if UpdateHover then
    Repaint;
end;

procedure TCWSFMXCustomTableView.DragSelect(const APoint: TPointF);
var
  Body: TRectF;
  Row, Col: Integer;
begin
  Body := BodyRect;
  if GetRowCount = 0 then
    Exit;
  Col := -1;
  if FSelectionUnit = tsuCell then
  begin
    // Past the left or right edge the block goes on by one column.
    if not FDragSelecting and (FPressedColumn < 0) then
      Exit;
    Col := VisibleIndexOf(FCurrentColumn);
    if APoint.X < Body.Left then
      Col := Max(0, Col - 1)
    else if APoint.X >= Body.Right then
      Col := Min(High(FVisCols), Col + 1)
    else
    begin
      Col := VisibleColumnAt(APoint.X);
      if Col < 0 then
        Col := High(FVisCols);
    end;
  end;
  if APoint.Y < Body.Top then
    Row := Max(0, FCurrentIndex - 1)
  else if APoint.Y >= Body.Bottom then
    Row := Min(GetRowCount - 1, FCurrentIndex + 1)
  else
  begin
    Row := RowAt(APoint.Y);
    if Row < 0 then
      Row := GetRowCount - 1; // below the last row
  end;
  if FSelectionUnit = tsuCell then
  begin
    if not FDragSelecting then
    begin
      if (Row = FPressedRow) and (Col = FPressedColumn) and Body.Contains(APoint) then
        Exit;
      FDragSelecting := True;
      if not (ssShift in FPressedShift) then
        SetCurrentCell(FVisCols[FPressedColumn], FPressedRow, [], False);
    end
    else if (Row = FCurrentIndex) and (FVisCols[Col] = FCurrentColumn) then
      Exit;
    // A column scrolls into view only past the edge, or it would run from the pointer.
    SetCurrentCell(FVisCols[Col], Row, [ssShift],
      (APoint.X < Body.Left) or (APoint.X >= Body.Right));
    Exit;
  end;
  if not FDragSelecting then
  begin
    if (Row = FPressedRow) and Body.Contains(TPointF.Create(Body.Left, APoint.Y)) then
      Exit;
    // The pressed row starts the range, unless Shift goes on with an earlier one.
    FDragSelecting := True;
    if not (ssShift in FPressedShift) then
      SetCurrent(FPressedRow, True, FPressedShift);
  end
  else if Row = FCurrentIndex then
    Exit;
  SetCurrent(Row, True, FPressedShift + [ssShift]);
end;

procedure TCWSFMXCustomTableView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Row, Head, Element, VisCol: Integer;
  Col: TCWSFMXTableColumn;
  Info: TCWSFMXTableHitInfo;
begin
  FDown := False;
  if FResizeColumn >= 0 then
  begin
    Col := nil;
    if FResizeColumn <= High(FVisCols) then
      Col := FColumns[FVisCols[FResizeColumn]];
    FResizeColumn := -1;
    FPointer := TPointF.Create(X, Y);
    FPointerKnown := True;
    UpdatePointerCursor;
    if (Col <> nil) and Assigned(FOnColumnResized) then
      FOnColumnResized(Self, Col);
  end
  else if FPressedHeader >= 0 then
  begin
    Head := -1;
    if HeaderRect.Contains(TPointF.Create(X, Y)) then
      Head := VisibleColumnAt(X);
    if (Head = FPressedHeader) and FCanUserSortColumns and
      FColumns[FVisCols[Head]].CanSort then
    begin
      FPressedHeader := -1;
      CycleSort(Head);
    end
    else if (Head >= 0) and (Head = FPressedHeader) and CanPickColumn(FColumns[FVisCols[Head]]) then
      PickColumn(FVisCols[Head], Shift * [ssShift, ssCtrl]);
  end
  else if FDragSelecting then
    // The rows were selected on the way; the release is no click.
    FDragSelecting := False
  else if FPressedRow >= 0 then
  begin
    Info := GetHitInfo(X, Y);
    Row := FPressedRow;
    Element := FPressedElement;
    VisCol := FPressedColumn;
    FPressedRow := -1;
    FPressedColumn := -1;
    FPressedElement := -1;
    { RatingControl takes the value where the pointer is released: a press
      on a star of an editable rating ends on any star of the same cell. }
    if (Element >= 0) and (Info.Area = thaCell) and (Info.Row = Row) and
      (Info.VisibleColumn = VisCol) and (Info.Element >= 0) and
      (FColumns[Info.Column].Kind = tckRating) then
      Element := Info.Element;
    // A part of the cell (a button ...) takes the click; the row stays as it is.
    if (Element < 0) and (Info.Row = Row) then
      if FSelectionUnit = tsuRow then
        SetCurrent(Row, True, FPressedShift)
      else if VisCol >= 0 then
        SetCurrentCell(FVisCols[VisCol], Row, FPressedShift, False);
    if (Info.Area = thaCell) and (Info.Row = Row) and (Info.VisibleColumn = VisCol) and
      (Info.Element = Element) then
    begin
      FCurrentColumn := Info.Column;
      DoCellClick(FColumns[Info.Column], Row, Element);
      if (Element < 0) and (FPressedOnCurrent or FPressedDouble) and CanEditText(Info.Column, Row) then
        StartEdit(Info.Column, Row, '', False);
    end;
  end;
  FPressedOnCurrent := False;
  FPressedDouble := False;
  FPressedHeader := -1;
  FPressedRow := -1;
  FPressedColumn := -1;
  FPressedElement := -1;
  Repaint;
  inherited;
end;

procedure TCWSFMXCustomTableView.DblClick;
begin
  // See MouseDown: a double click in the header is not the double click of a row.
  if FHeaderDblClick then
    Exit;
  inherited;
end;

procedure TCWSFMXCustomTableView.DoMouseLeave;
begin
  inherited;
  { With the capture the table gets a leave only when the pointer leaves the
    window (the press goes on). A leave during a press without the capture
    means the capture is gone: another control or window took the release. }
  if (FDown or (FResizeColumn >= 0)) and
    ((Root = nil) or (Root.Captured = nil) or (Root.Captured.GetObject <> Self)) then
    CancelPointerStates;
  if FResizeColumn < 0 then
    Cursor := crDefault;
  FPointerKnown := False;
  if ClearHover then
    Repaint;
end;

{ Keyboard and focus }

procedure TCWSFMXCustomTableView.SetCurrent(const AIndex: Integer; const ASelect: Boolean;
  const AShift: TShiftState);
var
  Count, Row: Integer;
begin
  Count := GetRowCount;
  if Count = 0 then
    Exit;
  Row := EnsureRange(AIndex, 0, Count - 1);
  // A Shift range with no start yet starts from the current row.
  if (ssShift in AShift) and (FAnchorIndex < 0) then
    FAnchorIndex := FCurrentIndex;
  FCurrentIndex := Row;
  if FSelectionMode = tsmExtended then
    PickRow(Row, AShift, ASelect)
  else if ASelect then
    SelectRow(FCurrentIndex);
  ScrollToRow(FCurrentIndex);
  Repaint;
end;

procedure TCWSFMXCustomTableView.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Page, Col: Integer;
  Handled, Select: Boolean;
begin
  inherited;
  if not AbsoluteEnabled then
    Exit;
  { Typing on the current cell starts an edit with the typed character
    (Space keeps selecting the row); F2 edits the text as it is. }
  // Ctrl+Alt stays allowed: AltGr types letters such as ą or ł.
  if (KeyChar > ' ') and not (ssCommand in Shift) then
  begin
    Col := CurrentEditColumn;
    if (Col >= 0) and StartEdit(Col, FCurrentIndex, KeyChar, True) then
      KeyChar := #0;
    Exit;
  end;
  if (Key = vkF2) and (Shift = []) then
  begin
    if BeginEdit then
      Key := 0;
    Exit;
  end;
  if Key = 0 then
    Exit;
  Page := Max(1, Trunc(BodyRect.Height / RowPitch) - 1);
  Handled := True;
  // tsmExtended: Ctrl moves the current row and leaves the selection alone.
  Select := (FSelectionMode <> tsmExtended) or (Shift * [ssCtrl, ssShift] <> [ssCtrl]);
  if FSelectionUnit = tsuCell then
    Handled := CellKeyDown(Key, Shift, Page)
  else
    case Key of
      vkUp: SetCurrent(Max(0, FCurrentIndex - 1), Select, Shift);
      vkDown: SetCurrent(FCurrentIndex + 1, Select, Shift);
      vkPrior: SetCurrent(Max(0, FCurrentIndex - Page), Select, Shift);
      // Not past the last row: near MaxInt rows the sum would overflow.
      vkNext: SetCurrent(FCurrentIndex + Min(Page, GetRowCount - 1 - FCurrentIndex), Select, Shift);
      vkHome: SetCurrent(0, Select, Shift);
      vkEnd: SetCurrent(GetRowCount - 1, Select, Shift);
      vkLeft: MoveTo(False, FScrollX - KeyScrollStep);
      vkRight: MoveTo(False, FScrollX + KeyScrollStep);
      vkSpace: SetCurrent(Max(0, FCurrentIndex), True, Shift);
      vkA:
        if (FSelectionMode = tsmExtended) and (Shift * [ssCtrl, ssShift, ssAlt] = [ssCtrl]) then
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

procedure TCWSFMXCustomTableView.DoEnter;
begin
  inherited;
  // Focus gained while the pointer is down is pointer focus: no rectangle.
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  if (FCurrentIndex < 0) and (GetRowCount > 0) then
    if FSelectedIndex >= 0 then
      FCurrentIndex := FSelectedIndex
    else
      FCurrentIndex := Min(Trunc(FScrollY / RowPitch), GetRowCount - 1);
  Repaint;
end;

procedure TCWSFMXCustomTableView.DoExit;
begin
  inherited;
  // Also from a deactivation (a modal window, another application).
  Inc(FExitCount);
  if FDown or (FResizeColumn >= 0) then
    CancelPointerStates;
  FFocusVisual := False;
  Repaint;
end;

procedure TCWSFMXCustomTableView.DoDeactivate;
begin
  // FMX calls DoExit here and DoEnter from DoActivate: not a new focus.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXCustomTableView.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXCustomTableView.EnabledChanged;
begin
  inherited;
  if not AbsoluteEnabled then
  begin
    EndEdit(False);
    if FDown or (FResizeColumn >= 0) then
      CancelPointerStates;
  end;
  ClearHover;
  Repaint;
  FVBar.Repaint;
  FHBar.Repaint;
end;

{ TCWSFMXTableView }

constructor TCWSFMXTableView.Create(AOwner: TComponent);
begin
  inherited;
  FDelimiter := ';';
  FLookupSource := -1;
  FRows := TStringList.Create;
  FRows.OnChange := RowsChanged;
  FData := TList<TArray<string>>.Create;
  FCache := TCWSFMXPageCache<TCachedRow>.Create;
  FNotifier := TCWSFMXRangeNotifier.Create(Self, GetVirtualView);
end;

destructor TCWSFMXTableView.Destroy;
begin
  FVirtualMode := False;
  FreeAndNil(FNotifier);
  FreeAndNil(FCache);
  FreeAndNil(FData);
  FreeAndNil(FRows);
  inherited;
end;

{ VirtualMode }

procedure TCWSFMXTableView.SetVirtualMode(const Value: Boolean);
begin
  if FVirtualMode = Value then
    Exit;
  if not (csLoading in ComponentState) then
  begin
    // The other data has other rows: nothing of these is the same there.
    FinishEdit;
    CloseLookup;
    SelectedIndex := -1;
    FCurrentIndex := -1;
  end;
  FVirtualMode := Value;
  FOrder := nil;
  FOrderValid := False;
  FCache.Clear;
  FNotifier.Reset;
  SetVerticalOffset(0);
  DataChanged;
end;

procedure TCWSFMXTableView.SetRowCount(const Value: Integer);
var
  Count: Integer;
begin
  Count := Max(0, Value);
  if FVirtualCount = Count then
    Exit;
  FCache.Invalidate(Count, MaxInt);
  FRowsAppended := Count > FVirtualCount;
  try
    FVirtualCount := Count;
    FNotifier.CountChanged;
    if FVirtualMode then
      DataChanged;
  finally
    FRowsAppended := False;
  end;
end;

function TCWSFMXTableView.IsRowCountStored: Boolean;
begin
  Result := FVirtualMode;
end;

function TCWSFMXTableView.GetHasMoreItems: Boolean;
begin
  Result := FNotifier.HasMoreItems;
end;

procedure TCWSFMXTableView.SetHasMoreItems(const Value: Boolean);
begin
  FNotifier.HasMoreItems := Value;
  QueueRange;
end;

procedure TCWSFMXTableView.SetOnGetCellText(const Value: TCWSFMXTableGetCellTextEvent);
begin
  FOnGetCellText := Value;
  FCache.Clear;
  if FVirtualMode then
    Repaint;
end;

function TCWSFMXTableView.GetOnRangeNeeded: TCWSFMXRangeNeededEvent;
begin
  Result := FNotifier.OnRangeNeeded;
end;

procedure TCWSFMXTableView.SetOnRangeNeeded(const Value: TCWSFMXRangeNeededEvent);
begin
  FNotifier.OnRangeNeeded := Value;
  QueueRange;
end;

function TCWSFMXTableView.GetOnLoadMore: TNotifyEvent;
begin
  Result := FNotifier.OnLoadMore;
end;

procedure TCWSFMXTableView.SetOnLoadMore(const Value: TNotifyEvent);
begin
  FNotifier.OnLoadMore := Value;
  QueueRange;
end;

procedure TCWSFMXTableView.CheckOwnRows;
begin
  if FVirtualMode then
    raise EInvalidOpException.Create('The rows belong to the application in VirtualMode; set RowCount.');
end;

function TCWSFMXTableView.FetchCell(const AColumn, ARow: Integer; out AText: string): Boolean;
var
  Row: TCachedRow;
  Text: string;
begin
  AText := '';
  if (ARow < 0) or (ARow >= FVirtualCount) or (AColumn < 0) or (AColumn >= Columns.Count) then
    Exit(False);
  if FCache.TryGet(ARow, Row) and (AColumn < Length(Row.Loaded)) and Row.Loaded[AColumn] then
  begin
    AText := Row.Texts[AColumn];
    Exit(True);
  end;
  if not Assigned(FOnGetCellText) then
    Exit(True);
  Text := '';
  Result := True;
  FOnGetCellText(Self, Columns[AColumn], ARow, Text, Result);
  if not Result then
    Exit;
  AText := Text;
  // The handler may have changed the rows or the cache: look again.
  if ARow >= FVirtualCount then
    Exit;
  FCache.TryGet(ARow, Row);
  if AColumn >= Length(Row.Loaded) then
  begin
    SetLength(Row.Texts, Max(AColumn + 1, Columns.Count));
    SetLength(Row.Loaded, Length(Row.Texts));
  end;
  Row.Texts[AColumn] := Text;
  Row.Loaded[AColumn] := True;
  FCache.Put(ARow, Row);
end;

function TCWSFMXTableView.IsCellLoaded(const AColumn, ARow: Integer): Boolean;
var
  Text: string;
begin
  Result := not FVirtualMode or FetchCell(AColumn, ARow, Text);
end;

procedure TCWSFMXTableView.InvalidateRows(const AFirst, ALast: Integer);
var
  First, Last: Integer;
begin
  if not FVirtualMode then
    Exit;
  FCache.Invalidate(AFirst, ALast);
  if FEditing and not FEditCommitting and (FEditRow >= AFirst) and (FEditRow <= ALast) then
    EndEdit(False);
  if (FUpdateCount = 0) and GetVisibleRows(First, Last) and (AFirst <= Last) and (ALast >= First) then
  begin
    UpdateHover;
    Repaint;
  end;
end;

procedure TCWSFMXTableView.RefreshData;
begin
  FCache.Clear;
  FNotifier.Reset;
  DataChanged;
end;

procedure TCWSFMXTableView.ColumnsChanged;
var
  I: Integer;
  Same: Boolean;
begin
  { The cached texts go by column index: they stay while a column is resized
    or restyled, and go when one is added, removed or moved. }
  Same := Length(FCacheColumns) = Columns.Count;
  if Same then
    for I := 0 to Columns.Count - 1 do
      Same := Same and (FCacheColumns[I] = Columns[I].ID);
  if not Same then
  begin
    SetLength(FCacheColumns, Columns.Count);
    for I := 0 to Columns.Count - 1 do
      FCacheColumns[I] := Columns[I].ID;
    if FCache <> nil then
      FCache.Clear;
  end;
  inherited;
end;

procedure TCWSFMXTableView.SortDone;
begin
  inherited;
  // The application has sorted its data in OnSorted: other rows are in view.
  if FVirtualMode then
    RefreshData;
end;

procedure TCWSFMXTableView.ViewChanged;
begin
  inherited;
  QueueRange;
end;

procedure TCWSFMXTableView.QueueRange;
begin
  if FVirtualMode and (FUpdateCount = 0) and
    ([csLoading, csDesigning, csDestroying] * ComponentState = []) then
    FNotifier.Queue;
end;

function TCWSFMXTableView.GetVirtualView(out AFirst, ALast, ACount: Integer): Boolean;
begin
  ACount := FVirtualCount;
  Result := GetVisibleRows(AFirst, ALast) and FVirtualMode and (FUpdateCount = 0);
end;

{ Own rows }

function TCWSFMXTableView.GetRows: TStrings;
begin
  Result := FRows;
end;

procedure TCWSFMXTableView.SetRows(const Value: TStrings);
begin
  FRows.Assign(Value);
end;

procedure TCWSFMXTableView.SetDelimiter(const Value: Char);
begin
  if FDelimiter <> Value then
  begin
    FDelimiter := Value;
    RowsChanged(nil);
  end;
end;

procedure TCWSFMXTableView.RowsChanged(Sender: TObject);
var
  Source, Anchor: Integer;
  Flags: TArray<Boolean>;
begin
  if FWritingRows then
    Exit;
  if FVirtualMode then
  begin
    // Kept for later, not shown: the virtual rows do not change.
    FDataValid := False;
    Exit;
  end;
  // Keep the selected source row selected when the rows are only reordered.
  Source := -1;
  Anchor := -1;
  if FUpdateCount = 0 then
  begin
    Source := SelectedRow;
    if SelectionMode = tsmExtended then
    begin
      Anchor := DisplayToSource(FAnchorIndex);
      Flags := SelectionBySource(FRows.Count);
    end;
  end;
  FDataValid := False;
  FOrderValid := False;
  if FUpdateCount = 0 then
  begin
    if SelectionMode = tsmExtended then
      SetSelectionBySource(Flags, Anchor, Source)
    else if (Source >= 0) and (Source < FRows.Count) then
      FSelectedIndex := SourceToDisplay(Source)
    else
      FSelectedIndex := -1;
  end;
  DataChanged;
end;

procedure TCWSFMXTableView.EnsureData;
var
  I: Integer;
begin
  // The base constructor asks for the rows before this one has made the list.
  if FDataValid or (FData = nil) then
    Exit;
  FData.Clear;
  FData.Capacity := FRows.Count;
  for I := 0 to FRows.Count - 1 do
    FData.Add(FRows[I].Split([FDelimiter]));
  FDataValid := True;
end;

function TCWSFMXTableView.JoinRow(const AValues: TArray<string>): string;
begin
  Result := string.Join(FDelimiter, AValues);
end;

procedure TCWSFMXTableView.EnsureOrder;
var
  I, Col: Integer;
  Desc, ByEvent: Boolean;
  Texts: TArray<string>;
  Numbers: TArray<Double>;
  IsNumber: TArray<Boolean>;
begin
  if FOrderValid or (FData = nil) then
    Exit;
  EnsureData;
  SetLength(FOrder, FData.Count);
  for I := 0 to High(FOrder) do
    FOrder[I] := I;
  if (SortColumn >= 0) and (SortDirection <> tsdNone) then
  begin
    Col := SortColumn;
    Desc := SortDirection = tsdDescending;
    ByEvent := Assigned(FOnCompare);
    if not ByEvent then
    begin
      // Every cell is read and parsed once, not in each comparison.
      SetLength(Texts, FData.Count);
      SetLength(Numbers, FData.Count);
      SetLength(IsNumber, FData.Count);
      for I := 0 to High(Texts) do
      begin
        Texts[I] := GetCell(Col, I);
        IsNumber[I] := TryStrToFloat(Texts[I], Numbers[I]);
      end;
    end;
    // Stable: equal rows keep their source order.
    TArray.Sort<Integer>(FOrder, TComparer<Integer>.Construct(
      function(const L, R: Integer): Integer
      begin
        Result := 0;
        if ByEvent then
          FOnCompare(Self, Columns[Col], L, R, Result)
        // Two numbers compare as numbers, any other pair as text.
        else if IsNumber[L] and IsNumber[R] then
          Result := CompareValue(Numbers[L], Numbers[R])
        else
          Result := CompareText(Texts[L], Texts[R]);
        if Desc then
          Result := -Result;
        if Result = 0 then
          Result := CompareValue(L, R);
      end));
  end;
  FOrderValid := True;
end;

function TCWSFMXTableView.GetRowCount: Integer;
begin
  if FVirtualMode then
    Exit(FVirtualCount);
  EnsureData;
  if FData = nil then
    Exit(0);
  Result := FData.Count;
end;

function TCWSFMXTableView.GetCell(const AColumn, ARow: Integer): string;
var
  Values: TArray<string>;
begin
  if FVirtualMode then
  begin
    FetchCell(AColumn, ARow, Result);
    Exit;
  end;
  EnsureData;
  Result := '';
  if (FData = nil) or (ARow < 0) or (ARow >= FData.Count) then
    Exit;
  Values := FData[ARow];
  if (AColumn >= 0) and (AColumn < Length(Values)) then
    Result := Values[AColumn];
end;

procedure TCWSFMXTableView.SetCell(const AColumn, ARow: Integer; const Value: string);
begin
  if not FVirtualMode then
  begin
    WriteCell(AColumn, ARow, Value, True);
    Exit;
  end;
  if (ARow < 0) or (ARow >= FVirtualCount) or (AColumn < 0) or (AColumn >= Columns.Count) then
    Exit;
  if not Assigned(FOnSetCellText) then
    raise EInvalidOpException.Create('Cells are written through OnSetCellText in VirtualMode.');
  FOnSetCellText(Self, Columns[AColumn], ARow, Value);
  InvalidateRows(ARow, ARow);
end;

function TCWSFMXTableView.CanEditCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer): Boolean;
begin
  Result := inherited;
  if Result and FVirtualMode then
    Result := Assigned(FOnSetCellText) and IsCellLoaded(AColumn.Index, ARow);
end;

function TCWSFMXTableView.SetCellValue(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
  const AValue: string): Boolean;
var
  Source: Integer;
begin
  if FVirtualMode then
  begin
    Result := Assigned(FOnSetCellText);
    if Result then
    begin
      FOnSetCellText(Self, AColumn, ARow, AValue);
      FCache.Invalidate(ARow, ARow);
    end;
    Exit;
  end;
  // The rows are delimited lines: a delimiter in a value would split the cell.
  if Pos(FDelimiter, AValue) > 0 then
    raise EArgumentException.CreateFmt('A cell cannot hold the delimiter "%s".', [FDelimiter]);
  Source := DisplayToSource(ARow);
  Result := Source >= 0;
  if Result then
    WriteCell(AColumn.Index, Source, AValue, False);
end;

function TCWSFMXTableView.RowLine(const ARow: Integer): string;
var
  Values: TArray<string>;
  I: Integer;
begin
  if not FVirtualMode then
    Exit(FRows[ARow]);
  SetLength(Values, Columns.Count);
  for I := 0 to High(Values) do
    FetchCell(I, ARow, Values[I]);
  Result := string.Join(#31, Values);   // unit separator: not a character of a cell
end;

procedure TCWSFMXTableView.LookupOpened(const ARow: Integer);
begin
  inherited;
  FLookupSource := DisplayToSource(ARow);
  if FLookupSource >= 0 then
    FLookupLine := RowLine(FLookupSource);
end;

function TCWSFMXTableView.LookupRow(out ARow: Integer): Boolean;
var
  Count: Integer;
begin
  // The row is found by its source index, and only while its line is the same.
  ARow := -1;
  if FVirtualMode then
    Count := FVirtualCount
  else
    Count := FRows.Count;
  Result := (FLookupSource >= 0) and (FLookupSource < Count) and (RowLine(FLookupSource) = FLookupLine);
  if Result then
  begin
    ARow := SourceToDisplay(FLookupSource);
    Result := ARow >= 0;
  end;
end;

procedure TCWSFMXTableView.WriteCell(const AColumn, ARow: Integer; const Value: string;
  const AResort: Boolean);
var
  Values: TArray<string>;
begin
  EnsureData;
  if (ARow < 0) or (ARow >= FData.Count) or (AColumn < 0) then
    Exit;
  Values := FData[ARow];
  if AColumn >= Length(Values) then
    SetLength(Values, AColumn + 1);
  Values[AColumn] := Value;
  FData[ARow] := Values;
  FWritingRows := True;
  try
    FRows[ARow] := JoinRow(Values);
  finally
    FWritingRows := False;
  end;
  if AResort and (AColumn = SortColumn) then
    FOrderValid := False;
  Repaint;
end;

function TCWSFMXTableView.GetCellText(const AColumn, ARow: Integer): string;
begin
  Result := GetCell(AColumn, DisplayToSource(ARow));
end;

function TCWSFMXTableView.DisplayToSource(const ADisplayRow: Integer): Integer;
begin
  if FVirtualMode then
  begin
    if (ADisplayRow >= 0) and (ADisplayRow < FVirtualCount) then
      Result := ADisplayRow
    else
      Result := -1;
    Exit;
  end;
  EnsureOrder;
  if (ADisplayRow >= 0) and (ADisplayRow < Length(FOrder)) then
    Result := FOrder[ADisplayRow]
  else
    Result := -1;
end;

function TCWSFMXTableView.SourceToDisplay(const ASourceRow: Integer): Integer;
var
  I: Integer;
begin
  // The same mapping in both directions.
  if FVirtualMode then
    Exit(DisplayToSource(ASourceRow));
  EnsureOrder;
  // Not sorted: every row is at its own place.
  if (ASourceRow >= 0) and (ASourceRow < Length(FOrder)) and (FOrder[ASourceRow] = ASourceRow) then
    Exit(ASourceRow);
  for I := 0 to High(FOrder) do
    if FOrder[I] = ASourceRow then
      Exit(I);
  Result := -1;
end;

function TCWSFMXTableView.SelectionBySource(const ACount: Integer): TArray<Boolean>;
var
  Range: TCWSFMXIndexRange;
  I, Source: Integer;
begin
  Result := nil;
  SetLength(Result, ACount);
  for Range in FSelection do
    for I := Range.First to Range.Last do
    begin
      Source := DisplayToSource(I);
      if (Source >= 0) and (Source < ACount) then
        Result[Source] := True;
    end;
end;

procedure TCWSFMXTableView.SetSelectionBySource(const AFlags: TArray<Boolean>;
  const AAnchor, ASelected: Integer);
var
  I: Integer;
begin
  EnsureOrder;
  FSelection.Clear;
  for I := 0 to High(FOrder) do
    if (FOrder[I] < Length(AFlags)) and AFlags[FOrder[I]] then
      FSelection.Add(I);
  FAnchorIndex := SourceToDisplay(AAnchor);
  FSelectedIndex := SourceToDisplay(ASelected);
  if not FSelection.Contains(FSelectedIndex) then
    FSelectedIndex := FSelection.FirstIndex;
end;

function TCWSFMXTableView.SelectedIndexes: TArray<Integer>;
var
  Range: TCWSFMXIndexRange;
  I, N: Integer;
begin
  if SelectionMode <> tsmExtended then
  begin
    if FSelectedIndex < 0 then
      Exit(nil);
    Exit(TArray<Integer>.Create(FSelectedIndex));
  end;
  SetLength(Result, FSelection.Count);
  N := 0;
  for Range in FSelection do
    for I := Range.First to Range.Last do
    begin
      Result[N] := I;
      Inc(N);
    end;
end;

function TCWSFMXTableView.SelectedRows: TArray<Integer>;
var
  I: Integer;
begin
  Result := SelectedIndexes;
  for I := 0 to High(Result) do
    Result[I] := DisplayToSource(Result[I]);
end;

procedure TCWSFMXTableView.SelectRange(const AFrom, ATo: Integer; const AKeep: Boolean);
var
  Before: TArray<TCWSFMXIndexRange>;
  Last: Integer;
begin
  if SelectionMode <> tsmExtended then
    Exit;
  Before := GetSelectionRanges;
  if not AKeep then
    FSelection.Clear;
  Last := Min(Max(AFrom, ATo), GetRowCount - 1);
  NeedCellColumn;
  if FSelection.AddRange(Min(AFrom, ATo), Last) then
    FAnchorIndex := EnsureRange(AFrom, 0, Last);
  SelectionEdited(Before, ATo);
end;

function TCWSFMXTableView.GetSelectedRow: Integer;
begin
  if FSelectedIndex < 0 then
    Result := -1
  else
    Result := DisplayToSource(FSelectedIndex);
end;

procedure TCWSFMXTableView.SetSelectedRow(const Value: Integer);
begin
  SelectedIndex := SourceToDisplay(Value);
  if SelectedIndex >= 0 then
    ScrollToRow(SelectedIndex);
end;

procedure TCWSFMXTableView.ApplySort;
var
  Source, Current, Anchor: Integer;
  Flags: TArray<Boolean>;
begin
  if FVirtualMode then
  begin
    { The application sorts (OnSorted); only it can tell where the selected
      row went, so SelectedIndex stays. SortDone asks for the rows again. }
    FCache.Clear;
    Exit;
  end;
  Source := GetSelectedRow;
  Current := DisplayToSource(FCurrentIndex);
  Anchor := DisplayToSource(FAnchorIndex);
  if SelectionMode = tsmExtended then
    Flags := SelectionBySource(GetRowCount);
  FOrderValid := False;
  EnsureOrder;
  if SelectionMode = tsmExtended then
    SetSelectionBySource(Flags, Anchor, Source)
  else if Source >= 0 then
    FSelectedIndex := SourceToDisplay(Source);
  if Current >= 0 then
    FCurrentIndex := SourceToDisplay(Current);
end;

function TCWSFMXTableView.AddRow(const AValues: array of string): Integer;
var
  Values: TArray<string>;
  Line: string;
  I, Source, Anchor: Integer;
  Sorted: Boolean;
  Flags: TArray<Boolean>;
begin
  CheckOwnRows;
  SetLength(Values, Length(AValues));
  for I := 0 to High(AValues) do
    Values[I] := AValues[I];
  Line := JoinRow(Values);
  // Rows that are not split yet, or split differently: RowsChanged starts over.
  if not FDataValid or (FData.Count <> FRows.Count) or FRows.Sorted then
    Exit(FRows.Add(Line));
  { Only the new row is split and put behind the others; RowsChanged would
    split them all. The line is split, not AValues taken: a value with a
    delimiter gives two cells, as it does in Rows. }
  Sorted := (SortColumn >= 0) and (SortDirection <> tsdNone);
  Source := -1;
  Anchor := -1;
  if Sorted and (FUpdateCount = 0) then
  begin
    Source := SelectedRow;
    if SelectionMode = tsmExtended then
    begin
      Anchor := DisplayToSource(FAnchorIndex);
      Flags := SelectionBySource(FData.Count);
    end;
  end;
  FWritingRows := True;
  try
    Result := FRows.Add(Line);
  finally
    FWritingRows := False;
  end;
  FData.Add(Line.Split([FDelimiter]));
  if Sorted then
    FOrderValid := False
  else if FOrderValid then
  begin
    SetLength(FOrder, FData.Count);
    FOrder[High(FOrder)] := High(FOrder);
  end;
  // The new row may have come in above the selected one.
  if Source >= 0 then
    if SelectionMode = tsmExtended then
      SetSelectionBySource(Flags, Anchor, Source)
    else
      FSelectedIndex := SourceToDisplay(Source);
  DataChanged;
end;

procedure TCWSFMXTableView.DeleteRow(const ARow: Integer);
var
  Flags: TArray<Boolean>;
  Anchor, Source: Integer;
begin
  CheckOwnRows;
  if (SelectionMode <> tsmExtended) or (FSelection.Count = 0) or (FUpdateCount > 0) or
    (ARow < 0) or (ARow >= FRows.Count) then
  begin
    FRows.Delete(ARow);
    Exit;
  end;
  // The other selected rows stay selected: the ones behind ARow move up by one.
  Flags := SelectionBySource(FRows.Count);
  Anchor := DisplayToSource(FAnchorIndex);
  Source := SelectedRow;
  FRows.Delete(ARow);
  System.Delete(Flags, ARow, 1);
  if Anchor = ARow then
    Anchor := -1
  else if Anchor > ARow then
    Dec(Anchor);
  if Source = ARow then
    Source := -1
  else if Source > ARow then
    Dec(Source);
  SetSelectionBySource(Flags, Anchor, Source);
  Repaint;
end;

procedure TCWSFMXTableView.Clear;
begin
  if FVirtualMode then
    RowCount := 0
  else
    FRows.Clear;
end;

end.
