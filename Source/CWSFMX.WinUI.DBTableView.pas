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
  System.Classes, System.Types, System.UITypes, Data.DB,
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
    { The cursor is on ARow (moved there when needed); not while a row of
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
  System.SysUtils, System.Math, System.TypInfo, System.Variants;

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
  inherited;
  SmoothScrolling := False;
end;

destructor TCWSFMXDBTableView.Destroy;
begin
  FDataLink.FTable := nil;
  FreeAndNil(FDataLink);
  inherited;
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
    if SelectionMode = tsmSingle then
      SelectedIndex := Cursor
    else
      SetCurrentIndex(Cursor);
    ShowIndicators;
    Repaint;
  finally
    FSyncing := False;
  end;
end;

procedure TCWSFMXDBTableView.DataChanged;
begin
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
