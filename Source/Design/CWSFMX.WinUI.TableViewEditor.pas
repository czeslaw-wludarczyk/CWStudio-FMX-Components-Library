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

unit CWSFMX.WinUI.TableViewEditor;

{ Design time of TCWSFMXTableView and TCWSFMXDBTableView: a double click on
  the table, its "Edit Columns..." verb and the "..." button of Columns (and
  of the Buttons of a column) open the columns editor (CWSFMX.WinUI.ItemsEditor).
  FieldName of a DB column lists the fields of the dataset. }

interface

uses
  System.Classes, DesignIntf, DesignEditors;

type
  TCWSFMXTableViewEditor = class(TComponentEditor)
  public
    procedure Edit; override;
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  /// <summary>Columns of a table and Buttons of a column: "..." opens the editor.</summary>
  TCWSFMXTableCollectionProperty = class(TClassProperty)
  public
    procedure Edit; override;
    function GetAttributes: TPropertyAttributes; override;
    function GetValue: string; override;
  end;

  /// <summary>FieldName of a TCWSFMXDBTableColumn: the fields of the dataset.</summary>
  TCWSFMXTableFieldNameProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

implementation

uses
  System.SysUtils, Data.DB, CWSFMX.WinUI.TableView, CWSFMX.WinUI.DBTableView, CWSFMX.WinUI.ItemsEditor;

{ TCWSFMXTableViewEditor }

procedure TCWSFMXTableViewEditor.Edit;
begin
  ExecuteVerb(0);
end;

procedure TCWSFMXTableViewEditor.ExecuteVerb(Index: Integer);
begin
  if Index = 0 then
    EditTableViewColumns(Component as TCWSFMXCustomTableView, Designer);
end;

function TCWSFMXTableViewEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Edit Columns...';
end;

function TCWSFMXTableViewEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

{ TCWSFMXTableCollectionProperty }

procedure TCWSFMXTableCollectionProperty.Edit;
var
  Value: TObject;
  Table: TCWSFMXCustomTableView;
  Select: TPersistent;
  Column: TCWSFMXTableColumn;
begin
  Value := TObject(GetOrdValue);
  Table := nil;
  Select := nil;
  if Value is TCWSFMXTableColumns then
  begin
    if TCWSFMXTableColumns(Value).Owner is TCWSFMXCustomTableView then
      Table := TCWSFMXCustomTableView(TCWSFMXTableColumns(Value).Owner);
    if TCWSFMXTableColumns(Value).Count > 0 then
      Select := TCWSFMXTableColumns(Value)[0];
  end
  else if Value is TCWSFMXTableCellButtons then
  begin
    // The buttons of a column: the tree opens on the first one, or the column.
    if TCWSFMXTableCellButtons(Value).Owner is TCWSFMXTableColumn then
    begin
      Column := TCWSFMXTableColumn(TCWSFMXTableCellButtons(Value).Owner);
      Table := Column.Table;
      if TCWSFMXTableCellButtons(Value).Count > 0 then
        Select := TCWSFMXTableCellButtons(Value)[0]
      else
        Select := Column;
    end;
  end;
  if Table <> nil then
    EditTableViewColumns(Table, Designer, Select);
end;

function TCWSFMXTableCollectionProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paDialog, paReadOnly];
end;

function TCWSFMXTableCollectionProperty.GetValue: string;
var
  Value: TObject;
begin
  Value := TObject(GetOrdValue);
  if Value is TCWSFMXTableColumns then
    Result := Format('(%d columns)', [TCollection(Value).Count])
  else if Value is TCollection then
    Result := Format('(%d buttons)', [TCollection(Value).Count])
  else
    Result := '';
end;

{ TCWSFMXTableFieldNameProperty }

function TCWSFMXTableFieldNameProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paValueList, paSortList, paMultiSelect];
end;

procedure TCWSFMXTableFieldNameProperty.GetValues(Proc: TGetStrProc);
var
  Column: TPersistent;
  Table: TCWSFMXCustomTableView;
  DS: TDataSet;
  Names: TStringList;
  Name: string;
begin
  Column := GetComponent(0);
  if not (Column is TCWSFMXDBTableColumn) then
    Exit;
  Table := TCWSFMXDBTableColumn(Column).Table;
  if not (Table is TCWSFMXDBTableView) then
    Exit;
  DS := TCWSFMXDBTableView(Table).DataSet;
  if DS = nil then
    Exit;
  Names := TStringList.Create;
  try
    // Persistent fields, or the field defs of a closed dataset.
    DS.GetFieldNames(Names);
    for Name in Names do
      Proc(Name);
  finally
    Names.Free;
  end;
end;

end.
