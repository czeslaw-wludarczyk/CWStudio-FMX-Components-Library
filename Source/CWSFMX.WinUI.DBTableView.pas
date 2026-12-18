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

unit CWSFMX.WinUI.DBTableView;

{ TCWSFMXDBTableView - the WinUI 3 TableView of TCWSFMXTableView showing a
  TDataSet, bound the way VCL TDBGrid is: a DataSource property and a
  TDataLink (FMX has no data-aware controls of its own; LiveBindings is the
  other way, this control does not need it).

  The look, the columns, the densities, the grid lines, the sorting header and
  the keyboard are the ones of TCWSFMXCustomTableView (CWSFMX.WinUI.TableView);
  the rows are the records of the dataset.

  As in TDBGrid, the selected row is the current record of the dataset: a
  click, the arrow keys, Page Up / Down, Home and End move the dataset cursor
  (DataSet.MoveBy / First / Last), and moving the cursor in code moves the
  selection. Only the records in view are read: the data link keeps a buffer
  of as many records as the body shows (TDataLink.BufferCount), so a table of
  a large dataset paints as fast as a small one. The mouse wheel and the
  scroll bar move through the records the same way (the wheel steps whole
  rows, there is no smooth pixel scrolling over a dataset). The scroll range
  comes from RecordCount; a dataset that does not know it (-1) scrolls through
  the buffer only.

  SelectionMode = tsmExtended selects several records, as dgMultiSelect of
  TDBGrid does: the selection is kept as bookmarks (SelectedBookmarks) and the
  current record is marked apart from it. Moving the cursor in code, with the
  wheel or the scroll bar then leaves the selection alone. A Shift range needs
  a dataset that knows RecNo.

  SelectionUnit = tsuCell selects cells of these records (one cell, a block or
  whole columns); Ctrl+C or CopyToClipboard copies them.

  Columns: without persistent columns the table shows every visible field of
  the dataset (header = DisplayLabel, width from DisplayWidth), rebuilt when
  the dataset opens or its fields change, and not stored in the form. Add
  columns in the Columns editor and set their FieldName to pick fields, order
  and widths yourself; an empty Header takes the DisplayLabel of the field.

  Sorting: a header click sets IndexFieldNames of datasets that publish it
  (TFDMemTable / TFDQuery / TFDTable, TClientDataSet), "Field" ascending and
  "Field:D" descending for FireDAC (other datasets sort ascending only), and
  clears it on the third click. Handle OnSort to sort any other way (set
  Handled). Calculated, lookup and BLOB fields do not sort.

  USAGE

    Table := TCWSFMXDBTableView.Create(Self);
    Table.Parent := Self;
    Table.SetBounds(16, 16, 480, 280);
    Table.DataSource := DataSource1;   // DataSource1.DataSet := FDMemTable1

  The DataSource unit (Data.DB) makes the runtime package require dbrtl. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.Generics.Collections, Data.DB,
  FMX.Types, FMX.Controls,
  CWSFMX.WinUI.TableView;

type
  TCWSFMXDBTableView = class;

  /// <summary>A column of a TCWSFMXDBTableView: a field of the dataset.</summary>
  TCWSFMXDBTableColumn = class(TCWSFMXTableColumn)
  private
    FFieldName: string;
    procedure SetFieldName(const Value: string);
    function GetField: TField;
  public
    procedure Assign(Source: TPersistent); override;
    /// <summary>The field shown, nil when the dataset is closed or has no
    /// field of that name.</summary>
    property Field: TField read GetField;
  published
    property FieldName: string read FFieldName write SetFieldName;
  end;

  /// <summary>Links a TCWSFMXDBTableView to its TDataSource.</summary>
  TCWSFMXTableDataLink = class(TDataLink)
  private
    FTable: TCWSFMXDBTableView;
  protected
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
    procedure DataSetScrolled(Distance: Integer); override;
    procedure LayoutChanged; override;
    procedure RecordChanged(Field: TField); override;
  public
    constructor Create(const ATable: TCWSFMXDBTableView);
  end;

  TCWSFMXDBTableSortEvent = procedure(Sender: TObject; const AColumn: TCWSFMXDBTableColumn;
    const ADirection: TCWSFMXTableSortDirection; var AHandled: Boolean) of object;

  /// <summary>WinUI 3 TableView bound to a TDataSource.</summary>
  TCWSFMXDBTableView = class(TCWSFMXCustomTableView)
  private
    FDataLink: TCWSFMXTableDataLink;
    FDefaultColumns: Boolean;
    FBuildingColumns: Boolean;
    FTopRow: Integer;
    { BeginRowAccess: the active record to restore, a stack for nesting. }
    FSavedRecords: TArray<Integer>;
    FSyncing: Boolean;
    { DoCellClick of a button: the cursor is on the row, the events read it. }
    FCursorAccess: Boolean;
    { The record of an open lookup list. }
    FLookupBookmark: TBookmark;
    FOnSort: TCWSFMXDBTableSortEvent;
    { tsmExtended. FMarks: the bookmarks of the selected records by their
      bytes. The bytes of a record may change when rows move (FMarksStale):
      then CompareBookmarks decides. }
    FMarks: TDictionary<string, TBookmark>;
    FMarksStale: Boolean;
    FMarksPrune: Boolean;
    { The Shift range: its records from the anchor to the end, the display
      rows of both, and the records selected before it (kept with Ctrl). }
    FRange: TList<TBookmark>;
    FRangeFrom: Integer;
    FRangeTo: Integer;
    FRangeStale: Boolean;
    FRangeBase: TArray<TBookmark>;
    { The cursor walks over records to read their bookmarks (BeginWalk): the
      linked controls and the scroll events of the dataset are quiet. }
    FWalking: Boolean;
    FWalkBeforeScroll: TDataSetNotifyEvent;
    FWalkAfterScroll: TDataSetNotifyEvent;
    FRefreshQueued: Boolean;
    { Which rows of the buffer are selected, read once for many paints. }
    FRowMarks: TArray<Boolean>;
    FRowMarksValid: Boolean;
    function HasMark(const AMark: TBookmark): Boolean;
    procedure AddMark(const AMark: TBookmark);
    procedure RemoveMark(const AMark: TBookmark);
    procedure PruneMarks;
    procedure RefreshMarks;
    procedure QueuedRefresh;
    procedure BeginWalk;
    procedure EndWalk;
    { Scrolls the buffer (ARows records) until the cursor is AOffset records
      below its top. }
    procedure KeepView(const AOffset, ARows: Integer);
    procedure StartRange(const ARow: Integer);
    procedure ExtendRange(const ARow: Integer);
    procedure MarksEdited(const ABefore: TArray<string>);
    procedure SortDataSet;
    { The cursor is on ARow is on ARow (moved there when needed); not while a row of
      the buffer is swapped in by BeginRowAccess. }
    function CursorTo(const ARow: Integer): Boolean;
    function GetDataSource: TDataSource;
    procedure SetDataSource(const Value: TDataSource);
    function GetDataSet: TDataSet;
    function IsColumnsStored: Boolean;
    function FieldOf(const AColumn: Integer): TField;
    procedure UpdateBufferCount;
    procedure BuildDefaultColumns;
    procedure ClearDefaultColumns;
  protected
    function CreateColumns: TCWSFMXTableColumns; override;
    function GetRowCount: Integer; override;
    function GetCellText(const AColumn, ARow: Integer): string; override;
    /// <summary>A numeric field gives its value (NULL = no value); other
    /// fields parse their display text.</summary>
    function GetCellNumber(const AColumn, ARow: Integer; out AValue: Double): Boolean; override;
    /// <summary>The record of ARow becomes the active record of the buffer
    /// (DataSet.Fields read it) until EndRowAccess.</summary>
    function BeginRowAccess(const ARow: Integer): Boolean; override;
    procedure EndRowAccess; override;
    /// <summary>A button click first moves the cursor to the row (Edit,
    /// Delete and Post act on the cursor record), then fires the events on
    /// the cursor record, so a handler may change or delete it.</summary>
    procedure DoCellClick(const AColumn: TCWSFMXTableColumn; const ARow, AElement: Integer); override;
    /// <summary>Also asks the dataset (CanModify) and the field (ReadOnly;
    /// a lookup field its key fields).</summary>
    function CanEditCell(const AColumn: TCWSFMXTableColumn; const ARow: Integer): Boolean; override;
    /// <summary>Edit, the field (empty = Clear; a lookup field writes its key
    /// fields), Post; a failed Post cancels the edit and raises.</summary>
    function SetCellValue(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
      const AValue: string): Boolean; override;
    /// <summary>Column.Items; empty for a lookup field: its LookupDataSet.</summary>
    /// <summary>The edit text of the field (Field.Text, EditFormat / OnGetText).</summary>
    function GetCellEditText(const AColumn, ARow: Integer): string; override;
    function GetLookupItems(const AColumn: TCWSFMXTableColumn; const ARow: Integer): TArray<string>; override;
    procedure LookupOpened(const ARow: Integer); override;
    function LookupRow(out ARow: Integer): Boolean; override;
    function GetColumnHeader(const AColumn: Integer): string; override;
    procedure ApplySort; override;
    procedure ColumnsChanged; override;
    procedure DataChanged; override;
    procedure ScrollVertically(const AOffset: Double); override;
    procedure SelectRow(const AIndex: Integer); override;
    procedure PickRow(const AIndex: Integer; const AShift: TShiftState; const ASelect: Boolean); override;
    procedure SelectionModeChanged(const AOld: TCWSFMXTableSelectionMode); override;
    /// <summary>Reads the bookmark of every record.</summary>
    procedure SelectAllRows; override;
    /// <summary>Walks over the selected records; the cursor and the view stay.</summary>
    procedure ReadSelectedRows(const AColumns: TArray<Integer>;
      const AProc: TProc<TArray<string>>); override;
    function GetSelectedCount: Integer; override;
    function MarksCurrentRow: Boolean; override;
    /// <summary>As in TDBGrid: a notch moves the current record by one row
    /// (Shift scrolls sideways).</summary>
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Loaded; override;
    procedure Resize; override;
    { Data link }
    procedure LinkActiveChanged;
    procedure LinkLayoutChanged;
    /// <summary>Reads where the buffer window and the cursor are and moves
    /// the scroll offset and the selection there.</summary>
    procedure SyncWithDataSet;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ScrollToRow(const ARow: Integer); override;
    function IsRowSelected(const ARow: Integer): Boolean; override;
    procedure ClearSelection; override;
    /// <summary>The selected records, in dataset order when the dataset
    /// compares bookmarks; in tsmSingle the current one. Records deleted
    /// since are left out. Safe to walk with DataSet.Bookmark := ...; that
    /// does not change the selection in tsmExtended.</summary>
    function SelectedBookmarks: TArray<TBookmark>;
    /// <summary>The dataset of DataSource (nil when none).</summary>
    property DataSet: TDataSet read GetDataSet;
    property DataLink: TCWSFMXTableDataLink read FDataLink;
    /// <summary>The columns were made from the fields (no persistent columns).</summary>
    property DefaultColumns: Boolean read FDefaultColumns;
  published
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property Columns stored IsColumnsStored;
    property SmoothScrolling default False;
    property RowColor;
    /// <summary>A header click asks for a sort; set AHandled to skip the
    /// built-in IndexFieldNames sort.</summary>
    property OnSort: TCWSFMXDBTableSortEvent read FOnSort write FOnSort;
  end;

implementation

uses
  System.Math, System.TypInfo, System.Variants, System.Generics.Defaults;

const
  { Width of a default column per character of Field.DisplayWidth, and the
    cell padding added to it. }
  DefaultCharWidth = 8;
  DefaultColumnPadding = 24;
  DefaultColumnMaxWidth = 320;

{ TCWSFMXDBTableColumn }

procedure TCWSFMXDBTableColumn.Assign(Source: TPersistent);
begin
  inherited;
  if Source is TCWSFMXDBTableColumn then
    FFieldName := TCWSFMXDBTableColumn(Source).FFieldName;
end;

procedure TCWSFMXDBTableColumn.SetFieldName(const Value: string);
begin
  if FFieldName <> Value then
  begin
    FFieldName := Value;
    Changed(False);
  end;
end;

function TCWSFMXDBTableColumn.GetField: TField;
var
  View: TCWSFMXCustomTableView;
begin
  Result := nil;
  View := Table;
  if (FFieldName <> '') and (View is TCWSFMXDBTableView) and
    (TCWSFMXDBTableView(View).DataSet <> nil) and TCWSFMXDBTableView(View).DataSet.Active then
    Result := TCWSFMXDBTableView(View).DataSet.FindField(FFieldName);
end;

{ TCWSFMXTableDataLink }

constructor TCWSFMXTableDataLink.Create(const ATable: TCWSFMXDBTableView);
begin
  inherited Create;
  FTable := ATable;
  VisualControl := True;
end;

procedure TCWSFMXTableDataLink.ActiveChanged;
begin
  if FTable <> nil then
    FTable.LinkActiveChanged;
end;

procedure TCWSFMXTableDataLink.DataSetChanged;
begin
  if FTable <> nil then
    FTable.DataChanged;
end;

procedure TCWSFMXTableDataLink.DataSetScrolled(Distance: Integer);
begin
  if FTable <> nil then
    FTable.SyncWithDataSet;
end;

procedure TCWSFMXTableDataLink.LayoutChanged;
begin
  if FTable <> nil then
    FTable.LinkLayoutChanged;
end;

procedure TCWSFMXTableDataLink.RecordChanged(Field: TField);
begin
  if FTable <> nil then
    FTable.Repaint;
end;

{ TCWSFMXDBTableView }

constructor TCWSFMXDBTableView.Create(AOwner: TComponent);
begin
  FDataLink := TCWSFMXTableDataLink.Create(Self);
  FMarks := TDictionary<string, TBookmark>.Create;
  FRange := TList<TBookmark>.Create;
  inherited;
  SmoothScrolling := False;
end;

destructor TCWSFMXDBTableView.Destroy;
begin
  TThread.RemoveQueuedEvents(QueuedRefresh);
  FDataLink.FTable := nil;
  FreeAndNil(FDataLink);
  inherited;
  FRange.Free;
  FMarks.Free;
end;

function TCWSFMXDBTableView.CreateColumns: TCWSFMXTableColumns;
begin
  Result := TCWSFMXTableColumns.Create(Self, TCWSFMXDBTableColumn);
end;

function TCWSFMXDBTableView.IsColumnsStored: Boolean;
begin
  Result := not FDefaultColumns;
end;

function TCWSFMXDBTableView.GetDataSource: TDataSource;
begin
  Result := FDataLink.DataSource;
end;

procedure TCWSFMXDBTableView.SetDataSource(const Value: TDataSource);
begin
  if Value = FDataLink.DataSource then
    Exit;
  if FDataLink.DataSource <> nil then
    FDataLink.DataSource.RemoveFreeNotification(Self);
  FDataLink.DataSource := Value;
  if Value <> nil then
    Value.FreeNotification(Self);
  LinkActiveChanged;
end;

function TCWSFMXDBTableView.GetDataSet: TDataSet;
begin
  if (FDataLink <> nil) and (FDataLink.DataSource <> nil) then
    Result := FDataLink.DataSource.DataSet
  else
    Result := nil;
end;

procedure TCWSFMXDBTableView.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FDataLink <> nil) and (AComponent = FDataLink.DataSource) then
    DataSource := nil;
end;

procedure TCWSFMXDBTableView.Loaded;
begin
  inherited;
  LinkActiveChanged;
end;

procedure TCWSFMXDBTableView.Resize;
begin
  inherited;
  UpdateBufferCount;
end;

function TCWSFMXDBTableView.FieldOf(const AColumn: Integer): TField;
begin
  Result := nil;
  if (AColumn >= 0) and (AColumn < Columns.Count) and (Columns[AColumn] is TCWSFMXDBTableColumn) then
    Result := TCWSFMXDBTableColumn(Columns[AColumn]).Field;
end;

procedure TCWSFMXDBTableView.UpdateBufferCount;
begin
  if (FDataLink = nil) or (FDataLink.DataSource = nil) then
    Exit;
  // The records in view, plus the one cut at the bottom.
  FDataLink.BufferCount := VisibleRowCount + 1;
end;

{ Columns from the fields }

procedure TCWSFMXDBTableView.ClearDefaultColumns;
begin
  if not FDefaultColumns then
    Exit;
  FBuildingColumns := True;
  try
    Columns.Clear;
  finally
    FBuildingColumns := False;
  end;
  FDefaultColumns := False;
end;

procedure TCWSFMXDBTableView.BuildDefaultColumns;
var
  DS: TDataSet;
  I: Integer;
  Field: TField;
  Col: TCWSFMXDBTableColumn;
begin
  DS := DataSet;
  if (Columns.Count > 0) and not FDefaultColumns then
    Exit; // persistent columns
  FBuildingColumns := True;
  Columns.BeginUpdate;
  try
    Columns.Clear;
    FDefaultColumns := False;
    if (DS <> nil) and DS.Active then
    begin
      for I := 0 to DS.FieldCount - 1 do
      begin
        Field := DS.Fields[I];
        if not Field.Visible then
          Continue;
        Col := TCWSFMXDBTableColumn(Columns.Add);
        Col.FieldName := Field.FieldName;
        Col.Width := Min(DefaultColumnMaxWidth, Max(WinUITableColumnMinWidth,
          Field.DisplayWidth * DefaultCharWidth + DefaultColumnPadding));
        if Field.Alignment = taRightJustify then
          Col.Alignment := TTextAlign.Trailing
        else if Field.Alignment = taCenter then
          Col.Alignment := TTextAlign.Center;
      end;
      FDefaultColumns := Columns.Count > 0;
    end;
  finally
    Columns.EndUpdate;
    FBuildingColumns := False;
  end;
end;

procedure TCWSFMXDBTableView.ColumnsChanged;
begin
  // A column the user added or changed makes the columns persistent.
  if FDefaultColumns and not FBuildingColumns and not (csLoading in ComponentState) then
    FDefaultColumns := False;
  inherited;
end;

procedure TCWSFMXDBTableView.LinkActiveChanged;
begin
  CloseLookup;
  // Bookmarks belong to the open dataset.
  ClearSelection;
  if csLoading in ComponentState then
    Exit;
  if (DataSet <> nil) and DataSet.Active then
  begin
    BuildDefaultColumns;
    UpdateBufferCount;
  end
  else
  begin
    ClearDefaultColumns;
    SetSortState(-1, tsdNone);
  end;
  FTopRow := 0;
  SetVerticalOffset(0);
  DataChanged;
end;

procedure TCWSFMXDBTableView.LinkLayoutChanged;
begin
  if FDefaultColumns then
    BuildDefaultColumns;
  DataChanged;
end;

{ Rows }

function TCWSFMXDBTableView.GetRowCount: Integer;
var
  DS: TDataSet;
begin
  Result := 0;
  if (FDataLink = nil) or not FDataLink.Active then
    Exit;
  DS := DataSet;
  Result := DS.RecordCount;
  // Datasets that do not know their size: the records in the buffer.
  if Result < 0 then
    Result := FTopRow + FDataLink.RecordCount;
  // An appended record is not counted yet.
  if DS.State = dsInsert then
    Result := Max(Result, FTopRow + FDataLink.RecordCount);
end;

function TCWSFMXDBTableView.GetCellNumber(const AColumn, ARow: Integer; out AValue: Double): Boolean;
var
  Field: TField;
begin
  Field := FieldOf(AColumn);
  if not (Field is TNumericField) then
    Exit(inherited GetCellNumber(AColumn, ARow, AValue));
  Result := False;
  AValue := 0;
  if not BeginRowAccess(ARow) then
    Exit;
  try
    Result := not Field.IsNull;
    if Result then
      AValue := Field.AsFloat;
  finally
    EndRowAccess;
  end;
end;

function TCWSFMXDBTableView.BeginRowAccess(const ARow: Integer): Boolean;
var
  Index: Integer;
begin
  Result := False;
  if (FDataLink = nil) or not FDataLink.Active then
    Exit;
  if FCursorAccess and (ARow = FTopRow + FDataLink.ActiveRecord) then
  begin
    // The cursor record is the row; nothing to move or restore (-1). Other
    // rows read in a handler are swapped in as usual.
    FSavedRecords := FSavedRecords + [-1];
    Exit(True);
  end;
  Index := ARow - FTopRow;
  if (Index < 0) or (Index >= FDataLink.RecordCount) then
    Exit;
  FSavedRecords := FSavedRecords + [FDataLink.ActiveRecord];
  FDataLink.ActiveRecord := Index;
  Result := True;
end;

procedure TCWSFMXDBTableView.EndRowAccess;
var
  Last: Integer;
begin
  Last := High(FSavedRecords);
  if Last < 0 then
    Exit;
  if (FSavedRecords[Last] >= 0) and (FDataLink <> nil) and FDataLink.Active then
    FDataLink.ActiveRecord := FSavedRecords[Last];
  SetLength(FSavedRecords, Last);
end;

function TCWSFMXDBTableView.CursorTo(const ARow: Integer): Boolean;
begin
  Result := False;
  if (FDataLink = nil) or not FDataLink.Active then
    Exit;
  if (Length(FSavedRecords) > 0) and not FCursorAccess then
    Exit;
  if FTopRow + FDataLink.ActiveRecord <> ARow then
    SelectRow(ARow);
  Result := FTopRow + FDataLink.ActiveRecord = ARow;
end;

function TCWSFMXDBTableView.CanEditCell(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer): Boolean;
var
  Field: TField;
begin
  Result := inherited and (FDataLink <> nil) and FDataLink.Active and not FDataLink.ReadOnly and
    DataSet.CanModify;
  if not Result then
    Exit;
  Field := FieldOf(AColumn.Index);
  // Calculated and aggregate values are not stored in the record.
  Result := (Field <> nil) and not Field.ReadOnly and not (Field.FieldKind in [fkCalculated, fkAggregate]);
  if Result and (Field.FieldKind = fkLookup) then
    Result := (Field.LookupDataSet <> nil) and (Field.KeyFields <> '');
  if Result and (Field.FieldKind = fkData) then
    Result := Field.CanModify;
end;

function TCWSFMXDBTableView.SetCellValue(const AColumn: TCWSFMXTableColumn; const ARow: Integer;
  const AValue: string): Boolean;
var
  Field: TField;
  DS: TDataSet;
  Key: Variant;
begin
  Result := False;
  Field := FieldOf(AColumn.Index);
  if (Field = nil) or not CursorTo(ARow) then
    Exit;
  DS := DataSet;
  Key := Null;
  if Field.FieldKind = fkLookup then
  begin
    // The key of the chosen item; an item the lookup dataset lacks is not written.
    if AValue <> '' then
    begin
      Key := Field.LookupDataSet.Lookup(Field.LookupResultField, AValue, Field.LookupKeyFields);
      if VarIsNull(Key) or VarIsEmpty(Key) then
        Exit;
    end;
  end;
  DS.Edit;
  try
    if Field.FieldKind = fkLookup then
      DS.FieldValues[Field.KeyFields] := Key
    else if AValue = '' then
      Field.Clear
    else
      // Text: the field parses it as typed (EditMask, OnSetText, the locale).
      Field.Text := AValue;
    DS.Post;
  except
    DS.Cancel;
    raise;
  end;
  Result := True;
end;

function TCWSFMXDBTableView.GetCellEditText(const AColumn, ARow: Integer): string;
var
  Field: TField;
begin
  // Inside BeginRowAccess: the field reads the record of ARow.
  Field := FieldOf(AColumn);
  if Field <> nil then
    Result := Field.Text
  else
    Result := inherited;
end;

function TCWSFMXDBTableView.GetLookupItems(const AColumn: TCWSFMXTableColumn;
  const ARow: Integer): TArray<string>;
var
  Field, ResultField: TField;
  Lookup: TDataSet;
  Mark: TBookmark;
begin
  Field := FieldOf(AColumn.Index);
  if (AColumn.Items.Count = 0) and (Field <> nil) and (Field.FieldKind = fkLookup) and
    (Field.LookupDataSet <> nil) and Field.LookupDataSet.Active then
  begin
    // The list of the lookup dataset; its cursor stays where it was.
    Result := nil;
    Lookup := Field.LookupDataSet;
    ResultField := Lookup.FieldByName(Field.LookupResultField);
    Lookup.DisableControls;
    try
      Mark := Lookup.GetBookmark;
      try
        Lookup.First;
        while not Lookup.Eof do
        begin
          Result := Result + [ResultField.AsString];
          Lookup.Next;
        end;
        if Lookup.BookmarkValid(Mark) then
          Lookup.GotoBookmark(Mark);
      finally
        Lookup.FreeBookmark(Mark);
      end;
    finally
      Lookup.EnableControls;
    end;
    Result := inherited GetLookupItems(AColumn, ARow) + Result;
  end
  else
    Result := inherited;
end;

procedure TCWSFMXDBTableView.LookupOpened(const ARow: Integer);
begin
  inherited;
  FLookupBookmark := nil;
  if CursorTo(ARow) then
    FLookupBookmark := DataSet.Bookmark;
end;

function TCWSFMXDBTableView.LookupRow(out ARow: Integer): Boolean;
begin
  // Back to the record the list was opened on, if it still exists.
  ARow := -1;
  Result := (FLookupBookmark <> nil) and (FDataLink <> nil) and FDataLink.Active and
    DataSet.BookmarkValid(FLookupBookmark);
  if not Result then
    Exit;
  DataSet.Bookmark := FLookupBookmark;
  ARow := FTopRow + FDataLink.ActiveRecord;
end;

procedure TCWSFMXDBTableView.DoCellClick(const AColumn: TCWSFMXTableColumn;
  const ARow, AElement: Integer);
begin
  if (AElement < 0) or (FDataLink = nil) or not FDataLink.Active then
  begin
    inherited;
    Exit;
  end;
  SelectRow(ARow);
  // The cursor could not reach the row (a filter, a failed Post ...).
  if FTopRow + FDataLink.ActiveRecord <> ARow then
    Exit;
  FCursorAccess := True;
  try
    inherited;
  finally
    FCursorAccess := False;
  end;
end;

function TCWSFMXDBTableView.GetCellText(const AColumn, ARow: Integer): string;
var
  Field: TField;
  Index, Old: Integer;
begin
  Result := '';
  if (FDataLink = nil) or not FDataLink.Active then
    Exit;
  Index := ARow - FTopRow;
  if (Index < 0) or (Index >= FDataLink.RecordCount) then
    Exit;
  Field := FieldOf(AColumn);
  if Field = nil then
    Exit;
  Old := FDataLink.ActiveRecord;
  FDataLink.ActiveRecord := Index;
  try
    Result := Field.DisplayText;
  finally
    FDataLink.ActiveRecord := Old;
  end;
end;

function TCWSFMXDBTableView.GetColumnHeader(const AColumn: Integer): string;
var
  Field: TField;
begin
  Result := inherited GetColumnHeader(AColumn);
  if Result <> '' then
    Exit;
  Field := FieldOf(AColumn);
  if Field <> nil then
    Result := Field.DisplayLabel
  else if Columns[AColumn] is TCWSFMXDBTableColumn then
    Result := TCWSFMXDBTableColumn(Columns[AColumn]).FieldName;
end;

procedure TCWSFMXDBTableView.SyncWithDataSet;
var
  DS: TDataSet;
  RecNo, Cursor: Integer;
  Offset: Double;
begin
  if (FDataLink = nil) or not FDataLink.Active or FSyncing then
    Exit;
  FSyncing := True;
  try
    DS := DataSet;
    { The first record of the buffer: RecNo of the cursor minus its place
      in the buffer. Datasets without RecNo keep the buffer at the top. }
    RecNo := DS.RecNo;
    if RecNo > 0 then
      FTopRow := Max(0, RecNo - 1 - FDataLink.ActiveRecord)
    else
      FTopRow := 0;
    Cursor := FTopRow + FDataLink.ActiveRecord;
    // Another control moved the cursor off the edited record: the edit is dropped.
    if Editing and (Cursor <> EditRow) then
      EndEdit(False);
    { The buffer holds one record more than fits (the row cut at the
      bottom); when the cursor sits there, scroll it fully into view. }
    Offset := FTopRow * RowPitch;
    if (Cursor + 1) * RowPitch > Offset + BodyRect.Height then
      Offset := (Cursor + 1) * RowPitch - BodyRect.Height;
    SetVerticalOffset(Max(0, Offset));
    FRowMarksValid := False;
    if SelectionMode = tsmSingle then
      SelectedIndex := Cursor
    else
    begin
      SetCurrentIndex(Cursor);
      if SelectionMode = tsmExtended then
        SetSelectedIndexRaw(IfThen(IsRowSelected(Cursor), Cursor, -1));
    end;
    ShowIndicators;
    Repaint;
  finally
    FSyncing := False;
  end;
end;

procedure TCWSFMXDBTableView.DataChanged;
begin
  FRowMarksValid := False;
  if not FWalking then
  begin
    // Records may have been moved, added or deleted.
    FMarksStale := True;
    FMarksPrune := True;
    FRangeStale := True;
    // Not here: the dataset is in the middle of its own change.
    if (FMarks.Count > 0) and not FRefreshQueued and not (csDestroying in ComponentState) then
    begin
      FRefreshQueued := True;
      TThread.ForceQueue(nil, QueuedRefresh);
    end;
  end;
  if (FDataLink <> nil) and FDataLink.Active and not (csLoading in ComponentState) then
  begin
    UpdateBufferCount;
    inherited;
    SyncWithDataSet;
  end
  else
    inherited;
end;

procedure TCWSFMXDBTableView.ScrollVertically(const AOffset: Double);
var
  Target: Integer;
begin
  if (FDataLink = nil) or not FDataLink.Active then
    Exit;
  // The cursor leaves the edited record: the edit is written first.
  FinishEdit;
  { The window follows the cursor, as in TDBGrid: moving the window moves
    the current record by the same number of rows. }
  Target := Floor(AOffset / RowPitch);
  // Down from a window scrolled by part of a row: at least one row.
  if (AOffset > FTopRow * RowPitch) and (Target <= FTopRow) then
    Target := FTopRow + 1;
  if Target <> FTopRow then
    DataSet.MoveBy(Target - FTopRow);
end;

procedure TCWSFMXDBTableView.SelectRow(const AIndex: Integer);
var
  DS: TDataSet;
  Cursor: Integer;
begin
  if (FDataLink = nil) or not FDataLink.Active then
    Exit;
  DS := DataSet;
  if DS.State in dsEditModes then
    DS.CheckBrowseMode;
  if AIndex <= 0 then
    DS.First
  else if (DS.RecordCount > 0) and (AIndex >= DS.RecordCount - 1) then
    DS.Last
  else
  begin
    Cursor := FTopRow + FDataLink.ActiveRecord;
    if AIndex <> Cursor then
      DS.MoveBy(AIndex - Cursor);
  end;
end;

{ Several selected records }

function MarkKey(const AMark: TBookmark): string;
begin
  SetLength(Result, (Length(AMark) + 1) div 2);
  if Result <> '' then
  begin
    Result[High(Result)] := #0;
    Move(AMark[0], Result[Low(Result)], Length(AMark));
  end;
end;

function TCWSFMXDBTableView.HasMark(const AMark: TBookmark): Boolean;
var
  Mark: TBookmark;
begin
  if (Length(AMark) = 0) or (FMarks.Count = 0) then
    Exit(False);
  Result := FMarks.ContainsKey(MarkKey(AMark));
  // TDataSet itself calls all bookmarks equal, also nil: no help from it.
  if Result or not FMarksStale or (DataSet.CompareBookmarks(nil, AMark) = 0) then
    Exit;
  for Mark in FMarks.Values do
    if DataSet.CompareBookmarks(Mark, AMark) = 0 then
      Exit(True);
end;

procedure TCWSFMXDBTableView.AddMark(const AMark: TBookmark);
begin
  if (Length(AMark) > 0) and not HasMark(AMark) then
    FMarks.Add(MarkKey(AMark), AMark);
end;

procedure TCWSFMXDBTableView.RemoveMark(const AMark: TBookmark);
var
  Pair: TPair<string, TBookmark>;
begin
  FMarks.Remove(MarkKey(AMark));
  if FMarksStale and (DataSet.CompareBookmarks(nil, AMark) <> 0) then
    for Pair in FMarks.ToArray do
      if DataSet.CompareBookmarks(Pair.Value, AMark) = 0 then
        FMarks.Remove(Pair.Key);
end;

procedure TCWSFMXDBTableView.PruneMarks;
var
  Pair: TPair<string, TBookmark>;
begin
  if not FMarksPrune or (FDataLink = nil) or not FDataLink.Active then
    Exit;
  FMarksPrune := False;
  for Pair in FMarks.ToArray do
    if not DataSet.BookmarkValid(Pair.Value) then
      FMarks.Remove(Pair.Key);
end;

procedure TCWSFMXDBTableView.BeginWalk;
var
  DS: TDataSet;
begin
  DS := DataSet;
  FWalking := True;
  FWalkBeforeScroll := DS.BeforeScroll;
  FWalkAfterScroll := DS.AfterScroll;
  DS.BeforeScroll := nil;
  DS.AfterScroll := nil;
  DS.DisableControls;
end;

procedure TCWSFMXDBTableView.EndWalk;
var
  DS: TDataSet;
begin
  DS := DataSet;
  try
    DS.BeforeScroll := FWalkBeforeScroll;
    DS.AfterScroll := FWalkAfterScroll;
    DS.EnableControls;
  finally
    FWalking := False;
  end;
end;

procedure TCWSFMXDBTableView.KeepView(const AOffset, ARows: Integer);
var
  Moved: Integer;
begin
  // To the last record of the view, to the first one, and back.
  Moved := DataSet.MoveBy(ARows - 1 - AOffset);
  Moved := Moved + DataSet.MoveBy(-AOffset - Moved);
  DataSet.MoveBy(-Moved);
end;

procedure TCWSFMXDBTableView.QueuedRefresh;
begin
  FRefreshQueued := False;
  if FMarksStale then
    RefreshMarks;
end;

procedure TCWSFMXDBTableView.RefreshMarks;
var
  DS: TDataSet;
  Cursor, Mark: TBookmark;
  Old: TArray<TPair<string, TBookmark>>;
  Pair: TPair<string, TBookmark>;
  Fresh: TDictionary<string, TBookmark>;
  Base: TArray<TBookmark>;
  Offset, Rows: Integer;
begin
  { After rows have moved (a sort, a deleted record ...): the bookmarks are
    read again, as they may hold the position of the record. }
  if (SelectionMode <> tsmExtended) or (FMarks.Count = 0) or (FDataLink = nil) or
    not FDataLink.Active then
    Exit;
  DS := DataSet;
  if DS.IsEmpty or (DS.State <> dsBrowse) or DS.ControlsDisabled or (Length(FSavedRecords) > 0) then
    Exit;
  FMarksPrune := True;
  PruneMarks;
  Old := FMarks.ToArray;
  Offset := FDataLink.ActiveRecord;
  Rows := FDataLink.RecordCount;
  Fresh := TDictionary<string, TBookmark>.Create;
  try
    BeginWalk;
    try
      Cursor := DS.Bookmark;
      FMarks.Clear;
      for Pair in Old do
      begin
        DS.Bookmark := Pair.Value;
        Mark := DS.Bookmark;
        Fresh.AddOrSetValue(Pair.Key, Mark);
        FMarks.AddOrSetValue(MarkKey(Mark), Mark);
      end;
      DS.Bookmark := Cursor;
      KeepView(Offset, Rows);
    finally
      EndWalk;
    end;
    Base := nil;
    for Mark in FRangeBase do
      if Fresh.ContainsKey(MarkKey(Mark)) then
        Base := Base + [Fresh[MarkKey(Mark)]];
    FRangeBase := Base;
    FMarksStale := False;
  finally
    Fresh.Free;
  end;
  SyncWithDataSet;
end;

procedure TCWSFMXDBTableView.StartRange(const ARow: Integer);
begin
  // The cursor is on ARow.
  FRange.Clear;
  FRange.Add(DataSet.Bookmark);
  FRangeFrom := ARow;
  FRangeTo := ARow;
  FRangeStale := False;
end;

procedure TCWSFMXDBTableView.ExtendRange(const ARow: Integer);
var
  DS: TDataSet;
  Cursor, OldTop, Rows, Step, Moved: Integer;

  procedure GoBy(const ADistance: Integer);
  begin
    if ADistance <> 0 then
      Inc(Cursor, DS.MoveBy(ADistance));
  end;

begin
  DS := DataSet;
  OldTop := FTopRow;
  Rows := FDataLink.RecordCount;
  Cursor := FTopRow + FDataLink.ActiveRecord;
  BeginWalk;
  try
    if FRangeStale and (FRange.Count > 0) then
    begin
      // The rows may have moved: the anchor is found by its bookmark.
      if DS.BookmarkValid(FRange[0]) and (DS.RecNo > 0) then
      begin
        DS.Bookmark := FRange[0];
        Cursor := DS.RecNo - 1;
      end;
      FRange.Clear;
    end;
    if FRange.Count = 0 then
      StartRange(Cursor);
    Step := Sign(ARow - FRangeFrom);
    // The part of the old range that stays: up to ARow, or only the anchor.
    if (Step = 0) or (Step <> Sign(FRangeTo - FRangeFrom)) then
      FRangeTo := FRangeFrom
    else if Abs(ARow - FRangeFrom) < Abs(FRangeTo - FRangeFrom) then
      FRangeTo := ARow;
    FRange.Count := Abs(FRangeTo - FRangeFrom) + 1;
    if FRangeTo <> ARow then
    begin
      GoBy(FRangeTo - Cursor);
      while Cursor <> ARow do
      begin
        Moved := DS.MoveBy(Step);
        if Moved = 0 then
          Break;
        Inc(Cursor, Moved);
        FRange.Add(DS.Bookmark);
        FRangeTo := Cursor;
      end;
    end
    else
      GoBy(ARow - Cursor);
    // The rows stay where they were on the screen when ARow was in view.
    if (DS.RecNo > 0) and (Cursor >= OldTop) and (Cursor < OldTop + Rows) then
      KeepView(Cursor - OldTop, Rows);
  finally
    EndWalk;
  end;
  // One scroll for the whole way.
  if Assigned(DS.AfterScroll) then
    DS.AfterScroll(DS);
end;

procedure TCWSFMXDBTableView.MarksEdited(const ABefore: TArray<string>);
var
  Same: Boolean;
  Key: string;
  Cursor: Integer;
begin
  FRowMarksValid := False;
  Cursor := -1;
  if (FDataLink <> nil) and FDataLink.Active then
    Cursor := FTopRow + FDataLink.ActiveRecord;
  if not IsRowSelected(Cursor) then
    Cursor := -1;
  SetSelectedIndexRaw(Cursor);
  Same := Length(ABefore) = FMarks.Count;
  if Same then
    for Key in ABefore do
      if not FMarks.ContainsKey(Key) then
      begin
        Same := False;
        Break;
      end;
  Repaint;
  if not Same then
    SelectionChanged;
end;

procedure TCWSFMXDBTableView.PickRow(const AIndex: Integer; const AShift: TShiftState;
  const ASelect: Boolean);
var
  Before: TArray<string>;
  Mark: TBookmark;
begin
  if (FDataLink = nil) or not FDataLink.Active or DataSet.IsEmpty then
    Exit;
  if DataSet.State in dsEditModes then
    DataSet.CheckBrowseMode;
  if FMarksStale and ASelect and (ssCtrl in AShift) then
    RefreshMarks;
  if ASelect and (ssShift in AShift) then
  begin
    Before := FMarks.Keys.ToArray;
    ExtendRange(AIndex);
    FMarks.Clear;
    if ssCtrl in AShift then
      for Mark in FRangeBase do
        AddMark(Mark)
    else
    begin
      FRangeBase := nil;
      FMarksStale := False;
    end;
    for Mark in FRange do
      AddMark(Mark);
    MarksEdited(Before);
    Exit;
  end;
  SelectRow(AIndex);
  if not ASelect then
    Exit;
  Before := FMarks.Keys.ToArray;
  Mark := DataSet.Bookmark;
  if not (ssCtrl in AShift) then
  begin
    FMarks.Clear;
    FMarksStale := False;
    AddMark(Mark);
  end
  else if HasMark(Mark) then
    RemoveMark(Mark)
  else
    AddMark(Mark);
  FRangeBase := FMarks.Values.ToArray;
  StartRange(FTopRow + FDataLink.ActiveRecord);
  MarksEdited(Before);
end;

procedure TCWSFMXDBTableView.SelectAllRows;
var
  DS: TDataSet;
  Before: TArray<string>;
  Cursor, Mark: TBookmark;
  Offset, Rows: Integer;
begin
  if (SelectionMode <> tsmExtended) or (FDataLink = nil) or not FDataLink.Active or
    DataSet.IsEmpty then
    Exit;
  DS := DataSet;
  DS.CheckBrowseMode;
  Before := FMarks.Keys.ToArray;
  Offset := FDataLink.ActiveRecord;
  Rows := FDataLink.RecordCount;
  BeginWalk;
  try
    Cursor := DS.Bookmark;
    FMarks.Clear;
    FMarksStale := False;
    DS.First;
    while not DS.Eof do
    begin
      Mark := DS.Bookmark;
      FMarks.AddOrSetValue(MarkKey(Mark), Mark);
      DS.Next;
    end;
    DS.Bookmark := Cursor;
    KeepView(Offset, Rows);
  finally
    EndWalk;
  end;
  FRangeBase := FMarks.Values.ToArray;
  MarksEdited(Before);
end;

procedure TCWSFMXDBTableView.ClearSelection;
var
  Before: TArray<string>;
begin
  if FMarks = nil then
    Exit;
  Before := FMarks.Keys.ToArray;
  FMarks.Clear;
  FMarksStale := False;
  FRange.Clear;
  FRangeBase := nil;
  if SelectionMode = tsmExtended then
    MarksEdited(Before);
end;

procedure TCWSFMXDBTableView.SelectionModeChanged(const AOld: TCWSFMXTableSelectionMode);
begin
  FMarks.Clear;
  FMarksStale := False;
  FRange.Clear;
  FRangeBase := nil;
  inherited;
  if (FDataLink = nil) or not FDataLink.Active or (csLoading in ComponentState) then
    Exit;
  // The current record stays the selected one.
  if (SelectionMode = tsmExtended) and (AOld = tsmSingle) and not DataSet.IsEmpty then
  begin
    AddMark(DataSet.Bookmark);
    StartRange(FTopRow + FDataLink.ActiveRecord);
    FRangeBase := FMarks.Values.ToArray;
  end;
  SyncWithDataSet;
end;

function TCWSFMXDBTableView.GetSelectedCount: Integer;
begin
  if SelectionMode <> tsmExtended then
    Exit(inherited);
  PruneMarks;
  Result := FMarks.Count;
end;

function TCWSFMXDBTableView.MarksCurrentRow: Boolean;
begin
  Result := True;
end;

function TCWSFMXDBTableView.IsRowSelected(const ARow: Integer): Boolean;
var
  I, Old: Integer;
begin
  if SelectionMode <> tsmExtended then
    Exit(inherited);
  Result := False;
  if (FDataLink = nil) or not FDataLink.Active or (FMarks.Count = 0) then
    Exit;
  if not FRowMarksValid or (Length(FRowMarks) <> FDataLink.RecordCount) then
  begin
    SetLength(FRowMarks, FDataLink.RecordCount);
    Old := FDataLink.ActiveRecord;
    try
      for I := 0 to High(FRowMarks) do
      begin
        FDataLink.ActiveRecord := I;
        FRowMarks[I] := HasMark(DataSet.Bookmark);
      end;
    finally
      FDataLink.ActiveRecord := Old;
    end;
    FRowMarksValid := True;
  end;
  I := ARow - FTopRow;
  Result := (I >= 0) and (I < Length(FRowMarks)) and FRowMarks[I];
end;

function TCWSFMXDBTableView.SelectedBookmarks: TArray<TBookmark>;
var
  DS: TDataSet;
begin
  Result := nil;
  if (FDataLink = nil) or not FDataLink.Active or DataSet.IsEmpty then
    Exit;
  DS := DataSet;
  if SelectionMode = tsmSingle then
    Exit(TArray<TBookmark>.Create(DS.Bookmark));
  PruneMarks;
  Result := FMarks.Values.ToArray;
  if Length(Result) > 1 then
    TArray.Sort<TBookmark>(Result, TComparer<TBookmark>.Construct(
      function(const L, R: TBookmark): Integer
      begin
        Result := DS.CompareBookmarks(L, R);
      end));
end;

procedure TCWSFMXDBTableView.ReadSelectedRows(const AColumns: TArray<Integer>;
  const AProc: TProc<TArray<string>>);
var
  DS: TDataSet;
  Marks: TArray<TBookmark>;
  Cursor, Mark: TBookmark;
  Offset, Rows: Integer;

  procedure ReadRecord;
  var
    Texts: TArray<string>;
    Field: TField;
    I: Integer;
  begin
    SetLength(Texts, Length(AColumns));
    for I := 0 to High(AColumns) do
    begin
      Field := FieldOf(AColumns[I]);
      if Field <> nil then
        Texts[I] := Field.DisplayText;
    end;
    AProc(Texts);
  end;

begin
  if (FDataLink = nil) or not FDataLink.Active or DataSet.IsEmpty then
    Exit;
  DS := DataSet;
  if SelectionMode = tsmSingle then
  begin
    ReadRecord;
    Exit;
  end;
  // The walk leaves the cursor record: an edit of it is written first.
  DS.CheckBrowseMode;
  Marks := SelectedBookmarks;
  Offset := FDataLink.ActiveRecord;
  Rows := FDataLink.RecordCount;
  BeginWalk;
  try
    Cursor := DS.Bookmark;
    try
      for Mark in Marks do
      begin
        DS.Bookmark := Mark;
        ReadRecord;
      end;
    finally
      DS.Bookmark := Cursor;
      KeepView(Offset, Rows);
    end;
  finally
    EndWalk;
  end;
end;

procedure TCWSFMXDBTableView.MouseWheel(Shift: TShiftState; WheelDelta: Integer;
  var Handled: Boolean);
var
  Rows: Integer;
begin
  if (FDataLink = nil) or not FDataLink.Active or (WheelDelta = 0) or
    ([ssShift, ssHorizontal] * Shift <> []) then
  begin
    inherited;
    Exit;
  end;
  if Assigned(OnMouseWheel) then
  begin
    OnMouseWheel(Self, Shift, WheelDelta, Handled);
    if Handled then
      Exit;
  end;
  // The cursor leaves the edited record: the edit is written first.
  FinishEdit;
  Rows := Max(1, Round(Abs(WheelDelta) / 120));
  if WheelDelta > 0 then
    Rows := -Rows;
  if DataSet.State in dsEditModes then
    DataSet.CheckBrowseMode;
  DataSet.MoveBy(Rows);
  ShowIndicators;
  Handled := True;
end;

procedure TCWSFMXDBTableView.ScrollToRow(const ARow: Integer);
begin
  // The dataset keeps the cursor inside the buffer, which is what is in view.
end;

procedure TCWSFMXDBTableView.ApplySort;
begin
  SortDataSet;
  RefreshMarks;
end;

procedure TCWSFMXDBTableView.SortDataSet;
var
  DS: TDataSet;
  Col: TCWSFMXDBTableColumn;
  Field: TField;
  Handled, FireDAC: Boolean;
  Value: string;
  C: TClass;
begin
  DS := DataSet;
  Col := nil;
  if (SortColumn >= 0) and (Columns[SortColumn] is TCWSFMXDBTableColumn) then
    Col := TCWSFMXDBTableColumn(Columns[SortColumn]);
  Handled := False;
  if Assigned(FOnSort) then
    FOnSort(Self, Col, SortDirection, Handled);
  if Handled or (DS = nil) or not DS.Active or not IsPublishedProp(DS, 'IndexFieldNames') then
    Exit;
  Value := '';
  if (Col <> nil) and (SortDirection <> tsdNone) then
  begin
    Field := Col.Field;
    if (Field = nil) or (Field.FieldKind <> fkData) or Field.IsBlob then
    begin
      SetSortState(-1, tsdNone);
      Exit;
    end;
    FireDAC := False;
    C := DS.ClassType;
    while C <> nil do
    begin
      if C.ClassName = 'TFDDataSet' then
      begin
        FireDAC := True;
        Break;
      end;
      C := C.ClassParent;
    end;
    Value := Field.FieldName;
    if SortDirection = tsdDescending then
    begin
      if FireDAC then
        Value := Value + ':D'
      else
        SetSortState(Col.Index, tsdAscending);
    end;
  end;
  SetStrProp(DS, 'IndexFieldNames', Value);
end;

end.
