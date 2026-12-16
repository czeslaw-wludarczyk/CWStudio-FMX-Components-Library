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

unit CWSFMX.WinUI.PropertyGrid;

{ A property grid for the design-time editors, the way the Object Inspector
  shows an object: one row per published property, sub properties under an
  expand chevron, values in bold when they differ from the default.

  The rows are the property editors of the IDE itself (IProperty from
  GetComponentProperties), so every property behaves as in the Object
  Inspector: value lists (enums, colors, fonts, image indexes), "..." dialogs
  (Glyph, Bitmap, strings), events that create their handler on a double
  click, shortcuts, sets. Colors come from the IDE theme (DesignColors). }

interface

uses
  Winapi.Windows, Winapi.Messages, System.Classes, System.SysUtils, System.Types, System.TypInfo,
  System.Generics.Collections, Vcl.Controls, Vcl.Grids, Vcl.Graphics, Vcl.Forms, Vcl.StdCtrls,
  DesignIntf, CWSFMX.WinUI.DesignScrollBar;

type
  TPropRow = class
  private
    FProp: IProperty;
    FName: string;
    FLevel: Integer;
    FExpanded: Boolean;
    FChildren: TObjectList<TPropRow>;
    FParent: TPropRow;
    FAttributes: TPropertyAttributes;
  public
    destructor Destroy; override;
    function HasChildren: Boolean;
    property Prop: IProperty read FProp;
    property Name: string read FName;
    property Level: Integer read FLevel;
  end;

const
  WM_PROPDROPDOWN = WM_USER + 310;

type
  TCWSPropertyGrid = class;

  TPropInplaceEdit = class(TInplaceEditList)
  private
    FClosingUp: Boolean;
    FAdjusting: Boolean;
    FLoadingText: Boolean;
    function PropGrid: TCWSPropertyGrid;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
  protected
    procedure CloseUp(Accept: Boolean); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoEditButtonClick; override;
    procedure DoGetPickListItems; override;
    procedure UpdateContents; override;
    procedure BoundsChanged; override;
    procedure DropDown; override;
    procedure WndProc(var Message: TMessage); override;
    procedure DblClick; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure ListMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
  public
    /// <summary>Sends the wheel to the open list; False when no list is open.</summary>
    function ScrollList(const AWheelDelta: Integer): Boolean;
    /// <summary>Closes the open list without taking its value.</summary>
    procedure CloseList;
  end;

  TCWSPropertyGrid = class(TCustomDrawGrid)
  private
    FDesigner: IDesigner;
    FObjects: TArray<TPersistent>;
    FRoots: TObjectList<TPropRow>;
    FRows: TList<TPropRow>;
    FKinds: TTypeKinds;
    FExclude: TArray<string>;
    FAddTo: TPropRow;
    FEditRow: TPropRow;
    FEditDirty: Boolean;
    FApplying: Boolean;
    FSplit: Integer;
    FHotRow: Integer;
    FLastRow: Integer;
    FIconFont: string;
    FOnRowChange: TNotifyEvent;
    FOnMethodEdited: TNotifyEvent;
    FEmptyText: string;
    FBar: TDesignScrollBar;
    FNoRedraw: Integer;
    FRedrawOff: Boolean;
    procedure BeginNoRedraw;
    procedure EndNoRedraw;
    procedure BarRange(out APos, AMax, APage: Integer);
    procedure BarScroll(APos: Integer);
    procedure AddProp(const AProp: IProperty);
    procedure Flatten;
    procedure FlattenRow(const ARow: TPropRow);
    procedure LoadChildren(const ARow: TPropRow);
    function RowAt(const AIndex: Integer): TPropRow;
    function IsBoolRow(const ARow: TPropRow): Boolean;
    function IsReadOnlyRow(const ARow: TPropRow): Boolean;
    function ChevronRect(const ARow: Integer): TRect;
    function CheckRect(const ARect: TRect): TRect;
    procedure ToggleBool(const ARow: TPropRow);
    procedure SetExpanded(const ARow: TPropRow; const AValue: Boolean);
    procedure CycleValue(const ARow: TPropRow);
    procedure EditDialog(const ARow: TPropRow; const ADblClick: Boolean = False);
    procedure FitColumns;
    procedure NotifyRowChange;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
  protected
    procedure TopLeftChanged; override;
  private
    function S(const AValue: Integer): Integer;
    procedure WMPropDropDown(var Message: TMessage); message WM_PROPDROPDOWN;
  protected
    function CreateEditor: TInplaceEdit; override;
    function CanEditShow: Boolean; override;
    function GetEditText(ACol, ARow: Longint): string; override;
    procedure SetEditText(ACol, ARow: Longint; const Value: string); override;
    function GetEditStyle(ACol, ARow: Longint): TEditStyle; override;
    function SelectCell(ACol, ARow: Longint): Boolean; override;
    procedure DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState); override;
    procedure DrawLines(const ACol: Integer; const ARect: TRect);
    procedure ColWidthsChanged; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Paint; override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure DblClick; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure KeyPress(var Key: Char); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure Click; override;
    procedure WndProc(var Message: TMessage); override;
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Shows the properties of AObjects (one or more of the same kind)
    /// whose kind is in AKinds, except the names in AExclude.</summary>
    procedure SetObjects(const AObjects: TArray<TPersistent>; const ADesigner: IDesigner;
      const AKinds: TTypeKinds; const AExclude: TArray<string>);
    /// <summary>Drops all rows (and the property editors with them).</summary>
    procedure Clear;
    /// <summary>Repaints the values after a change made elsewhere.</summary>
    procedure RefreshValues;
    /// <summary>Applies a value being typed.</summary>
    procedure ApplyEdit;
    function SelectedRow: TPropRow;
    function Shows(const AObject: TPersistent): Boolean;
    /// <summary>Width of the in-place editor: it stops before the scroll bar strip.</summary>
    function EditorWidth(const ACellWidth: Integer): Integer;
    property Color;
    property Font;
    property DefaultRowHeight;
    property Objects: TArray<TPersistent> read FObjects;
    property EmptyText: string read FEmptyText write FEmptyText;
    property OnRowChange: TNotifyEvent read FOnRowChange write FOnRowChange;
    /// <summary>After a double click made or opened an event handler.</summary>
    property OnMethodEdited: TNotifyEvent read FOnMethodEdited write FOnMethodEdited;
  end;

/// <summary>Appends a line to %TEMP%CWSFMXItemsEditor.log (diagnostics).</summary>
procedure LogEditor(const AText: string);

implementation

uses
  System.Math, System.UITypes, System.StrUtils, System.Generics.Defaults, System.IOUtils, DesignEditors, VCLEditors,
  CWSFMX.WinUI.DesignTheme;

type
  TListBoxAccess = class(TCustomListBox);

const
  ChevronRight = #$E76C;
  ChevronDown = #$E70D;
  CheckMark = #$E73E;

{ --- Error log -------------------------------------------------------------
  Property editors of other packages may fail in ways the Object Inspector
  hides; every failure is written to %TEMP%CWSFMXItemsEditor.log with the
  property and the action, so it can be traced. }

function AddrText(const AAddr: Pointer): string;
var
  Module: HMODULE;
begin
  { Module and offset: the offset of our own package is looked up in its map. }
  Module := FindHInstance(AAddr);
  if Module = 0 then
    Exit(Format('%p', [AAddr]));
  Result := Format('%s+%x', [ExtractFileName(GetModuleName(Module)), NativeUInt(AAddr) - NativeUInt(Module)]);
end;

procedure LogEditor(const AText: string);
begin
  try
    TFile.AppendAllText(TPath.Combine(TPath.GetTempPath, 'CWSFMXItemsEditor.log'),
      FormatDateTime('yyyy-mm-dd hh:nn:ss.zzz', Now) + '  ' + AText + sLineBreak, TEncoding.UTF8);
  except
    // logging must never fail the editor
  end;
end;

procedure LogError(const AWhere: string; const ARow: TPropRow; const E: Exception);
var
  Name: string;
begin
  Name := '';
  if ARow <> nil then
    Name := ARow.FName;
  try
    TFile.AppendAllText(TPath.Combine(TPath.GetTempPath, 'CWSFMXItemsEditor.log'),
      Format('%s  %s  [%s]  %s: %s  (at %s)', [FormatDateTime('yyyy-mm-dd hh:nn:ss', Now),
      AWhere, Name, E.ClassName, E.Message, AddrText(ExceptAddr)]) + sLineBreak, TEncoding.UTF8);
  except
    // logging must never fail the editor
  end;
end;

{ --- Drop-down host --------------------------------------------------------
  IPropertyHost for the editors with their own drop down (paCustomDropDown:
  image index, date, gestures): the control is shown in a borderless window
  under the value until the editor calls CloseDropDown, the window loses the
  activation or Esc is pressed. }

type
  TPropDropHost = class(TInterfacedObject, IPropertyHost, IPropertyHost20)
  private
    FGrid: TCWSPropertyGrid;
    FForm: TForm;
    FClosed: Boolean;
    procedure FormDeactivate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor Create(const AGrid: TCWSPropertyGrid);
    procedure DropDownControl(Control: TPersistent);
    procedure CloseDropDown;
    function GetDropDownWidth: Integer;
  end;

constructor TPropDropHost.Create(const AGrid: TCWSPropertyGrid);
begin
  inherited Create;
  FGrid := AGrid;
end;

function TPropDropHost.GetDropDownWidth: Integer;
begin
  Result := FGrid.ColWidths[1];
end;

procedure TPropDropHost.CloseDropDown;
begin
  FClosed := True;
  if (FForm <> nil) and FForm.HandleAllocated then
    PostMessage(FForm.Handle, WM_NULL, 0, 0); // wakes the loop
end;

procedure TPropDropHost.FormDeactivate(Sender: TObject);
begin
  CloseDropDown;
end;

procedure TPropDropHost.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    Key := 0;
    CloseDropDown;
  end;
end;

procedure TPropDropHost.DropDownControl(Control: TPersistent);
var
  Msg: TMsg;
  Ctrl: TControl;
  Cell, Work: TRect;
  P: TPoint;
  W, H: Integer;
begin
  if not (Control is TControl) or (FForm <> nil) then
    Exit;
  Ctrl := TControl(Control);
  FForm := TForm.CreateNew(nil);
  try
    FForm.BorderStyle := bsNone;
    FForm.PopupMode := pmExplicit;
    FForm.PopupParent := GetParentForm(FGrid);
    FForm.KeyPreview := True;
    FForm.OnKeyDown := FormKeyDown;
    FForm.Color := DesignColors.Window;
    W := Max(Ctrl.Width, 16);
    H := Max(Ctrl.Height, 16);
    FForm.ClientWidth := W;
    FForm.ClientHeight := H;
    Ctrl.Parent := FForm;
    Ctrl.SetBounds(0, 0, W, H);
    Ctrl.Visible := True;
    Cell := FGrid.CellRect(1, FGrid.Row);
    P := FGrid.ClientToScreen(Point(Cell.Left, Cell.Bottom));
    Work := Screen.MonitorFromPoint(P).WorkareaRect;
    if P.X + FForm.Width > Work.Right then
      P.X := Max(Work.Left, Work.Right - FForm.Width);
    if P.Y + FForm.Height > Work.Bottom then
      P.Y := FGrid.ClientToScreen(Point(0, Cell.Top)).Y - FForm.Height;
    FForm.SetBounds(P.X, P.Y, FForm.Width, FForm.Height);
    FClosed := False;
    FForm.Show;
    FForm.OnDeactivate := FormDeactivate;
    if (Ctrl is TWinControl) and TWinControl(Ctrl).CanFocus then
      TWinControl(Ctrl).SetFocus;
    while not FClosed and FForm.Visible and not Application.Terminated and
      not (csDestroying in FGrid.ComponentState) do
    begin
      { A click anywhere else closes it, like any drop down. }
      if PeekMessage(Msg, 0, 0, 0, PM_NOREMOVE) then
        case Msg.message of
          WM_LBUTTONDOWN, WM_RBUTTONDOWN, WM_MBUTTONDOWN,
          WM_NCLBUTTONDOWN, WM_NCRBUTTONDOWN, WM_NCMBUTTONDOWN:
            if (Msg.hwnd <> FForm.Handle) and not IsChild(FForm.Handle, Msg.hwnd) then
              Break;
        end;
      Application.HandleMessage;
    end;
  finally
    FForm.OnDeactivate := nil;
    { The control belongs to the property editor: hand it back unparented
      (unless the editor already freed it). }
    if (FForm.ControlCount > 0) and (FForm.Controls[0] = Ctrl) then
    begin
      Ctrl.Visible := False;
      Ctrl.Parent := nil;
    end;
    FreeAndNil(FForm);
  end;
end;

{ TPropRow }

destructor TPropRow.Destroy;
begin
  FChildren.Free;
  FProp := nil;
  inherited;
end;

function TPropRow.HasChildren: Boolean;
begin
  Result := paSubProperties in FAttributes;
end;

{ TPropInplaceEdit }

function TPropInplaceEdit.PropGrid: TCWSPropertyGrid;
begin
  Result := TCWSPropertyGrid(Grid);
end;

procedure TPropInplaceEdit.CloseUp(Accept: Boolean);
begin
  FClosingUp := True;
  try
    inherited;
  finally
    FClosingUp := False;
  end;
end;

procedure TPropInplaceEdit.KeyDown(var Key: Word; Shift: TShiftState);
begin
  if not ListVisible then
    case Key of
      VK_RETURN:
        begin
          PropGrid.ApplyEdit;
          SelectAll;
          Key := 0;
          Exit;
        end;
      VK_ESCAPE:
        begin
          PropGrid.FEditDirty := False;
          UpdateContents;
          SelectAll;
          Key := 0;
          Exit;
        end;
    end;
  inherited;
end;

procedure TPropInplaceEdit.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  { The pick list takes the focus while it is open: that is no leaving. }
  if not ListVisible and ((PickList = nil) or not PickList.HandleAllocated or
    (Message.FocusedWnd <> PickList.Handle)) then
    PropGrid.ApplyEdit;
end;

procedure TPropInplaceEdit.DoEditButtonClick;
begin
  PropGrid.EditDialog(PropGrid.SelectedRow);
end;

procedure TPropInplaceEdit.DoGetPickListItems;
var
  Row: TPropRow;
  List: TStringList;
  Items: TStrings;
begin
  Row := PropGrid.SelectedRow;
  Items := PickList.Items;
  Items.BeginUpdate;
  List := TStringList.Create;
  try
    Items.Clear;
    if Row <> nil then
    begin
      try
        Row.Prop.GetValues(List.Append);
      except
        on E: Exception do
          LogError('GetValues', Row, E);
      end;
      if paSortList in Row.FAttributes then
        List.Sort;
      Items.Assign(List);
    end;
  finally
    List.Free;
    Items.EndUpdate;
  end;
  { Read again on every drop down: event handlers and components come and go. }
  PickListLoaded := False;
end;

procedure TPropInplaceEdit.UpdateContents;
var
  Row: TPropRow;
begin
  { Loading clears the text first and then sets it: both raise EN_CHANGE,
    which reaches SetEditText and (paAutoUpdate) would apply an empty value. }
  FLoadingText := True;
  try
    inherited;
  finally
    FLoadingText := False;
  end;
  Row := PropGrid.SelectedRow;
  ReadOnly := (Row = nil) or (paReadOnly in Row.FAttributes);
  Color := DesignColors.Window;
  Font.Color := DesignColors.Text;
  if (Row <> nil) and Supports(Row.Prop, IProperty70) and
    not (Row.Prop as IProperty70).IsDefault then
    Font.Style := [fsBold]
  else
    Font.Style := [];
end;

procedure TPropInplaceEdit.BoundsChanged;
var
  R: TRect;
  DC: HDC;
  Old: HGDIOBJ;
  Metrics: TTextMetric;
  TextHeight: Integer;
begin
  { The grid places the editor over the whole cell: give back the bottom
    pixel, so the row line stays visible under the edited value. }
  if not FAdjusting and ((Height > 4) or (Width <> PropGrid.EditorWidth(Width))) then
  begin
    FAdjusting := True;
    try
      SetWindowPos(Handle, 0, 0, 0, PropGrid.EditorWidth(Width), PropGrid.RowHeights[PropGrid.Row] - 1,
        SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE);
    finally
      FAdjusting := False;
    end;
  end;
  { Text where the grid draws it: same left inset, centered vertically. }
  DC := GetDC(0);
  try
    Old := SelectObject(DC, Font.Handle);
    GetTextMetrics(DC, Metrics);
    SelectObject(DC, Old);
  finally
    ReleaseDC(0, DC);
  end;
  TextHeight := Metrics.tmHeight;
  R := Rect(PropGrid.S(5), Max(0, (ClientHeight - TextHeight) div 2), ClientWidth - 2, ClientHeight);
  if EditStyle <> esSimple then
    Dec(R.Right, ButtonWidth + 2);
  SendStructMessage(Handle, EM_SETRECTNP, 0, R);
  SendMessage(Handle, EM_SCROLLCARET, 0, 0);
end;

function TPropInplaceEdit.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
begin
  { An open list scrolls itself, as in the Object Inspector. The grid would
    move the selected row under the open list and the choice would go to
    another property. }
  Result := ScrollList(WheelDelta);
  if not Result then
    Result := inherited;
end;

function TPropInplaceEdit.ScrollList(const AWheelDelta: Integer): Boolean;
var
  List: TCustomListBox;
  Pt: TPoint;
begin
  Result := ListVisible and (ActiveList is TCustomListBox);
  if not Result then
    Exit;
  { Through TopIndex: a wheel message sent to the VCL list box would come back
    here (the form gives the wheel to the focused control, the editor). }
  List := TCustomListBox(ActiveList);
  if AWheelDelta > 0 then
    List.TopIndex := Max(0, List.TopIndex - 3)
  else
    List.TopIndex := List.TopIndex + 3;
  Pt := List.ScreenToClient(Mouse.CursorPos);
  ListMouseMove(List, [], Pt.X, Pt.Y);
end;

procedure TPropInplaceEdit.ListMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
var
  List: TCustomListBox;
  I: Integer;
begin
  { Hot tracking, as a combo box list: the item under the pointer is the
    selected one (the native list box does not track). }
  if not (Sender is TCustomListBox) then
    Exit;
  List := TCustomListBox(Sender);
  if not PtInRect(List.ClientRect, Point(X, Y)) then
    Exit;
  I := List.ItemAtPos(Point(X, Y), True);
  if (I >= 0) and (I <> List.ItemIndex) then
    List.ItemIndex := I;
end;

procedure TPropInplaceEdit.CloseList;
begin
  if ListVisible then
    CloseUp(False);
end;

procedure TPropInplaceEdit.DblClick;
begin
  PropGrid.DblClick;
end;

procedure TPropInplaceEdit.DropDown;
var
  Row: TPropRow;
begin
  { An editor with its own drop down (image index, date...) shows it through
    the host; a value list uses the pick list. }
  Row := PropGrid.SelectedRow;
  if (Row <> nil) and (paCustomDropDown in Row.FAttributes) then
  begin
    { Not from inside MouseDown: the button still holds the mouse capture. }
    StopTracking;
    PostMessage(PropGrid.Handle, WM_PROPDROPDOWN, 0, 0);
  end
  else
  begin
    inherited;
    if ActiveList is TCustomListBox then
      TListBoxAccess(ActiveList).OnMouseMove := ListMouseMove;
  end;
end;

procedure TPropInplaceEdit.WndProc(var Message: TMessage);
begin
  try
    inherited;
  except
    on E: Exception do
    begin
      LogError(Format('Edit message $%x', [Message.Msg]), PropGrid.SelectedRow, E);
      raise;
    end;
  end;
end;

{ TCWSPropertyGrid }

constructor TCWSPropertyGrid.Create(AOwner: TComponent);
begin
  inherited;
  FRoots := TObjectList<TPropRow>.Create(True);
  FRows := TList<TPropRow>.Create;
  FIconFont := DesignIconFont;
  FHotRow := -1;
  FEmptyText := 'Select an item to see its properties.';
  BorderStyle := bsNone;
  DefaultDrawing := False;
  ColCount := 2;
  RowCount := 1;
  FixedCols := 0;
  FixedRows := 0;
  GridLineWidth := 0;
  DefaultRowHeight := 24;
  FSplit := 150;
  Options := [goEditing, goAlwaysShowEditor, goThumbTracking, goTabs];
  TabStops[0] := False; // Tab goes from value to value
  { The WinUI overlay bar of the CWSFMX controls instead of the native one. }
  ScrollBars := ssNone;
  FBar := TDesignScrollBar.Create(Self);
  FBar.OnGetRange := BarRange;
  FBar.OnScroll := BarScroll;
  { Painted through an off-screen bitmap: refreshes and hover do not flicker. }
  DoubleBuffered := True;
end;

destructor TCWSPropertyGrid.Destroy;
begin
  { The in-place editor is destroyed after the rows and loses the focus
    then: nothing may be applied any more. }
  FreeAndNil(FBar);
  FEditDirty := False;
  FEditRow := nil;
  FRows.Free;
  FRoots.Free;
  inherited;
end;

function TCWSPropertyGrid.S(const AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, CurrentPPI, 96);
end;

procedure TCWSPropertyGrid.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  inherited;
  FSplit := MulDiv(FSplit, M, D);
  FitColumns;
end;

function TCWSPropertyGrid.CreateEditor: TInplaceEdit;
var
  Edit: TPropInplaceEdit;
begin
  Edit := TPropInplaceEdit.Create(Self);
  Edit.DropDownRows := 14;
  Edit.BorderStyle := bsNone;
  Result := Edit;
end;

procedure TCWSPropertyGrid.FitColumns;
begin
  if ColCount < 2 then
    Exit;
  FSplit := Max(S(60), Min(FSplit, ClientWidth - S(60)));
  ColWidths[0] := FSplit;
  ColWidths[1] := Max(S(40), ClientWidth - FSplit);
end;

procedure TCWSPropertyGrid.ColWidthsChanged;
begin
  if ColWidths[0] <> FSplit then
  begin
    FSplit := ColWidths[0];
    ColWidths[1] := Max(S(40), ClientWidth - FSplit);
  end;
  inherited;
end;

procedure TCWSPropertyGrid.Resize;
begin
  inherited;
  FitColumns;
  { Thumb length and position follow the height: repaint all of it, not
    only the strip the resize uncovered. }
  Invalidate;
end;

procedure TCWSPropertyGrid.Clear;
begin
  FEditDirty := False;
  FEditRow := nil;
  if EditorMode then
    HideEditor;
  FRows.Clear;
  FRoots.Clear;
  FObjects := nil;
  RowCount := 1;
  Invalidate;
end;

procedure TCWSPropertyGrid.AddProp(const AProp: IProperty);
var
  Row: TPropRow;
  Name: string;
begin
  Name := AProp.GetName;
  if (FAddTo = nil) and (IndexText(Name, FExclude) >= 0) then
    Exit;
  Row := TPropRow.Create;
  Row.FProp := AProp;
  Row.FName := Name;
  Row.FAttributes := AProp.GetAttributes;
  Row.FParent := FAddTo;
  if FAddTo = nil then
    FRoots.Add(Row)
  else
  begin
    Row.FLevel := FAddTo.FLevel + 1;
    FAddTo.FChildren.Add(Row);
  end;
end;

procedure TCWSPropertyGrid.SetObjects(const AObjects: TArray<TPersistent>;
  const ADesigner: IDesigner; const AKinds: TTypeKinds; const AExclude: TArray<string>);
var
  Selection: IDesignerSelections;
  Obj: TPersistent;
begin
  Clear;
  FObjects := AObjects;
  FDesigner := ADesigner;
  FKinds := AKinds;
  FExclude := AExclude;
  if Length(AObjects) = 0 then
    Exit;
  Selection := CreateSelectionList;
  for Obj in AObjects do
    Selection.Add(Obj);
  FAddTo := nil;
  GetComponentProperties(Selection, AKinds, ADesigner, AddProp);
  FRoots.Sort(TComparer<TPropRow>.Construct(
    function(const A, B: TPropRow): Integer
    begin
      Result := CompareText(A.FName, B.FName);
    end));
  Flatten;
  Col := 1; // first: SelectCell refuses every move while Col is 0
  Row := 0;
  FLastRow := 0;
  if Assigned(FOnRowChange) then
    FOnRowChange(Self);
end;

procedure TCWSPropertyGrid.LoadChildren(const ARow: TPropRow);
var
  Saved: TPropRow;
begin
  if ARow.FChildren <> nil then
    Exit;
  ARow.FChildren := TObjectList<TPropRow>.Create(True);
  Saved := FAddTo;
  FAddTo := ARow;
  try
    try
      ARow.FProp.GetProperties(AddProp);
    except
      on E: Exception do
        LogError('GetProperties', ARow, E);
    end;
  finally
    FAddTo := Saved;
  end;
end;

procedure TCWSPropertyGrid.FlattenRow(const ARow: TPropRow);
var
  Child: TPropRow;
begin
  FRows.Add(ARow);
  if ARow.FExpanded and (ARow.FChildren <> nil) then
    for Child in ARow.FChildren do
      FlattenRow(Child);
end;

procedure TCWSPropertyGrid.Flatten;
var
  Root: TPropRow;
  Keep: TPropRow;
  I: Integer;
begin
  Keep := SelectedRow;
  FRows.Clear;
  for Root in FRoots do
    FlattenRow(Root);
  if EditorMode then
    HideEditor;
  RowCount := Max(1, FRows.Count);
  I := FRows.IndexOf(Keep);
  if I >= 0 then
    Row := I;
  Invalidate;
  if (FRows.Count > 0) and Focused then
    ShowEditor;
end;

function TCWSPropertyGrid.RowAt(const AIndex: Integer): TPropRow;
begin
  if (AIndex >= 0) and (AIndex < FRows.Count) then
    Result := FRows[AIndex]
  else
    Result := nil;
end;

function TCWSPropertyGrid.SelectedRow: TPropRow;
begin
  Result := RowAt(Row);
end;

function TCWSPropertyGrid.Shows(const AObject: TPersistent): Boolean;
var
  Obj: TPersistent;
begin
  for Obj in FObjects do
    if Obj = AObject then
      Exit(True);
  Result := False;
end;

function TCWSPropertyGrid.IsBoolRow(const ARow: TPropRow): Boolean;
var
  T: PTypeInfo;
begin
  Result := False;
  if (ARow = nil) or (paSubProperties in ARow.FAttributes) then
    Exit;
  { Set elements are True / False too. }
  if (ARow.FParent <> nil) and (ARow.FParent.FProp.GetPropType <> nil) and
    (ARow.FParent.FProp.GetPropType^.Kind = tkSet) then
    Exit(True);
  T := ARow.FProp.GetPropType;
  Result := (T <> nil) and (T^.Kind = tkEnumeration) and
    (GetTypeData(T)^.BaseType^ = TypeInfo(Boolean));
end;

function TCWSPropertyGrid.IsReadOnlyRow(const ARow: TPropRow): Boolean;
begin
  Result := (paReadOnly in ARow.FAttributes) and
    not ((paDialog in ARow.FAttributes) or (paValueList in ARow.FAttributes) or
    (paCustomDropDown in ARow.FAttributes));
end;

function TCWSPropertyGrid.CanEditShow: Boolean;
var
  R: TPropRow;
begin
  R := SelectedRow;
  Result := (Col = 1) and (R <> nil) and not IsBoolRow(R) and not IsReadOnlyRow(R) and
    inherited CanEditShow;
  if Result then
    FEditRow := R;
end;

function TCWSPropertyGrid.GetEditStyle(ACol, ARow: Longint): TEditStyle;
var
  R: TPropRow;
begin
  R := RowAt(ARow);
  if R = nil then
    Result := esSimple
  else if paDialog in R.FAttributes then
    Result := esEllipsis
  else if (paValueList in R.FAttributes) or (paCustomDropDown in R.FAttributes) then
    Result := esPickList
  else
    Result := esSimple;
end;

function TCWSPropertyGrid.GetEditText(ACol, ARow: Longint): string;
var
  R: TPropRow;
begin
  R := RowAt(ARow);
  Result := '';
  if R = nil then
    Exit;
  try
    if not R.FProp.GetEditValue(Result) then
      Result := R.FProp.GetValue;
  except
    on E: Exception do
    begin
      LogError('GetEditValue', R, E);
      Result := '';
    end;
  end;
end;

procedure TCWSPropertyGrid.SetEditText(ACol, ARow: Longint; const Value: string);
var
  R: TPropRow;
begin
  R := RowAt(ARow);
  if (R = nil) or FApplying then
    Exit;
  if (InplaceEditor is TPropInplaceEdit) and TPropInplaceEdit(InplaceEditor).FLoadingText then
    Exit;
  FEditRow := R;
  FEditDirty := True;
  if ((InplaceEditor is TPropInplaceEdit) and TPropInplaceEdit(InplaceEditor).FClosingUp) or
    (paAutoUpdate in R.FAttributes) then
    ApplyEdit;
end;

procedure TCWSPropertyGrid.ApplyEdit;
var
  R: TPropRow;
  Text: string;
begin
  if not FEditDirty or FApplying or (FEditRow = nil) or
    { The row may be gone (children reloaded): compare the pointer before
      touching it. }
    (FRows.IndexOf(FEditRow) < 0) or (FEditRow.FProp = nil) or
    (InplaceEditor = nil) or (csDestroying in ComponentState) then
    Exit;
  R := FEditRow;
  Text := InplaceEditor.Text;
  FEditDirty := False;
  FApplying := True;
  try
    try
      R.FProp.SetValue(Text);
    except
      on E: Exception do
      begin
        LogError('SetValue ' + QuotedStr(Text), R, E);
        Application.ShowException(E);
        InplaceEditor.Text := GetEditText(1, Row);
      end;
    end;
    try
      R.FAttributes := R.FProp.GetAttributes;
    except
      on E: Exception do
        LogError('GetAttributes', R, E);
    end;
    if (paVolatileSubProperties in R.FAttributes) and (R.FChildren <> nil) then
    begin
      FreeAndNil(R.FChildren);
      if R.FExpanded then
        LoadChildren(R);
      Flatten;
    end;
  finally
    FApplying := False;
  end;
  RefreshValues;
end;

procedure TCWSPropertyGrid.RefreshValues;
begin
  { Reload the editor only when the value differs from what it shows: a value
    applied while typing (paAutoUpdate, e.g. Text) must not reset the text
    and its selection after every key. }
  if (InplaceEditor <> nil) and EditorMode and not FEditDirty and
    (InplaceEditor.Text <> GetEditText(Col, Row)) then
    InvalidateEditor;
  Invalidate;
end;

function TCWSPropertyGrid.SelectCell(ACol, ARow: Longint): Boolean;
begin
  { The names are never the current cell: the value is, so the editor is
    always there. A click on a name moves the row in MouseDown; the grid's
    own drag selection would otherwise put the current cell back on the name
    when the button is released, and hide the editor. }
  if ACol = 0 then
    Exit(False);
  if ARow <> Row then
  begin
    { A list left open would give its value to the new row. }
    if InplaceEditor is TPropInplaceEdit then
      TPropInplaceEdit(InplaceEditor).CloseList;
    ApplyEdit;
    { The selection is drawn over the whole row, the grid repaints only the
      current cell: the name of the old row would stay highlighted. }
    InvalidateRow(Row);
    InvalidateRow(ARow);
  end;
  Result := inherited SelectCell(ACol, ARow);
end;

procedure TCWSPropertyGrid.NotifyRowChange;
begin
  if Row <> FLastRow then
  begin
    FLastRow := Row;
    if Assigned(FOnRowChange) then
      FOnRowChange(Self);
  end;
end;

procedure TCWSPropertyGrid.Click;
begin
  inherited;
  NotifyRowChange;
end;

procedure TCWSPropertyGrid.SetExpanded(const ARow: TPropRow; const AValue: Boolean);
begin
  if (ARow = nil) or not ARow.HasChildren or (ARow.FExpanded = AValue) then
    Exit;
  ApplyEdit;
  if AValue then
    LoadChildren(ARow);
  ARow.FExpanded := AValue;
  Flatten;
end;

procedure TCWSPropertyGrid.ToggleBool(const ARow: TPropRow);
var
  Value: string;
begin
  if (ARow = nil) or (paReadOnly in ARow.FAttributes) then
    Exit;
  try
    Value := ARow.FProp.GetValue;
    if SameText(Value, 'True') then
      ARow.FProp.SetValue('False')
    else
      ARow.FProp.SetValue('True');
  except
    on E: Exception do
    begin
      LogError('Toggle', ARow, E);
      Application.ShowException(E);
    end;
  end;
  RefreshValues;
end;

procedure TCWSPropertyGrid.CycleValue(const ARow: TPropRow);
var
  List: TStringList;
  I: Integer;
begin
  List := TStringList.Create;
  try
    try
      ARow.FProp.GetValues(List.Append);
      if List.Count = 0 then
        Exit;
      I := List.IndexOf(ARow.FProp.GetValue);
      ARow.FProp.SetValue(List[(I + 1) mod List.Count]);
    except
      on E: Exception do
      begin
        LogError('Cycle', ARow, E);
        Application.ShowException(E);
      end;
    end;
  finally
    List.Free;
  end;
  RefreshValues;
end;

procedure TCWSPropertyGrid.EditDialog(const ARow: TPropRow; const ADblClick: Boolean);
var
  P80: IProperty80;
  Host: IPropertyHost;
begin
  if ARow = nil then
    Exit;
  ApplyEdit;
  Host := TPropDropHost.Create(Self);
  try
    if Supports(ARow.FProp, IProperty80, P80) then
      P80.Edit(Host, ADblClick)
    else
      ARow.FProp.Edit;
  except
    on E: Exception do
    begin
      LogError('Edit', ARow, E);
      Application.ShowException(E);
    end;
  end;
  if csDestroying in ComponentState then
    Exit; // the window closed meanwhile
  if FRows.IndexOf(ARow) < 0 then
    Exit; // the dialog changed the rows
  ARow.FAttributes := ARow.FProp.GetAttributes;
  if (paVolatileSubProperties in ARow.FAttributes) and (ARow.FChildren <> nil) then
  begin
    FreeAndNil(ARow.FChildren);
    if ARow.FExpanded then
      LoadChildren(ARow);
    Flatten;
  end;
  RefreshValues;
end;

function TCWSPropertyGrid.ChevronRect(const ARow: Integer): TRect;
var
  R: TRect;
  P: TPropRow;
begin
  P := RowAt(ARow);
  R := CellRect(0, ARow);
  if P = nil then
    Exit(TRect.Empty);
  Result := TRect.Create(R.Left + S(4) + P.FLevel * S(14), R.Top,
    R.Left + S(4) + P.FLevel * S(14) + S(16), R.Bottom);
end;

function TCWSPropertyGrid.CheckRect(const ARect: TRect): TRect;
var
  Size: Integer;
begin
  Size := S(16);
  Result := TRect.Create(ARect.Left + S(8), ARect.Top + (ARect.Height - Size) div 2,
    ARect.Left + S(8) + Size, ARect.Top + (ARect.Height - Size) div 2 + Size);
end;

procedure TCWSPropertyGrid.DrawCell(ACol, ARow: Longint; ARect: TRect; AState: TGridDrawState);
var
  SavedDC: Integer;
  Colors: TDesignColors;
  P: TPropRow;
  C: TCanvas;
  Selected: Boolean;
  Text: string;
  R, Box: TRect;
  Drawing: ICustomPropertyDrawing;
  P70: IProperty70;
  Back: TColor;
begin
  Colors := DesignColors;
  C := Canvas;
  P := RowAt(ARow);
  C.Font := Font;
  C.Brush.Color := Colors.Window;
  C.FillRect(ARect);
  if P = nil then
  begin
    if (ARow = 0) and (ACol = 0) and (FRows.Count = 0) then
    begin
      C.Font.Color := Colors.SubtleText;
      R := TRect.Create(S(12), ARect.Top, ClientWidth, ARect.Bottom);
      C.Brush.Style := bsClear;
      DrawText(C.Handle, PChar(FEmptyText), -1, R, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
      C.Brush.Style := bsSolid;
    end;
    Exit;
  end;

  Selected := ARow = Row;
  Back := Colors.Window;
  if Selected then
  begin
    if Focused or ((InplaceEditor <> nil) and InplaceEditor.Focused) then
      Back := BlendColor(Colors.Window, Colors.Accent, 0.18)
    else
      Back := Colors.SelectedInactive;
  end
  else if ARow = FHotRow then
    Back := Colors.Hover;
  if Selected and (ACol = 1) and (InplaceEditor <> nil) and InplaceEditor.Visible then
    Back := Colors.Window; // the strip right of the editor, under the scroll bar
  C.Brush.Color := Back;
  C.FillRect(ARect);
  if Selected and (ACol = 0) then
  begin
    C.Brush.Color := Colors.Accent;
    C.FillRect(TRect.Create(ARect.Left, ARect.Top + S(4), ARect.Left + S(3), ARect.Bottom - S(4)));
    C.Brush.Color := Back;
  end;
  C.Brush.Style := bsClear;

  if ACol = 0 then
  begin
    if P.HasChildren then
    begin
      R := ChevronRect(ARow);
      C.Font.Name := FIconFont;
      C.Font.Height := -S(9);
      C.Font.Color := Colors.SubtleText;
      if P.FExpanded then
        Text := ChevronDown
      else
        Text := ChevronRight;
      DrawText(C.Handle, PChar(Text), 1, R, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
      C.Font := Font;
    end;
    R := ARect;
    R.Left := ChevronRect(ARow).Right + S(4);
    R.Right := R.Right - S(4);
    C.Font.Color := Colors.Text;
    if (P.FLevel > 0) then
      C.Font.Color := BlendColor(Colors.Text, Colors.Window, 0.15);
    Text := P.FName;
    DrawText(C.Handle, PChar(Text), -1, R, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or
      DT_END_ELLIPSIS);
  end
  else
  begin
    R := ARect;
    R.Left := R.Left + S(6);
    R.Right := R.Right - S(4);
    C.Font.Color := Colors.Text;
    if IsReadOnlyRow(P) then
      C.Font.Color := Colors.SubtleText;
    if Supports(P.FProp, IProperty70, P70) and not P70.IsDefault then
      C.Font.Style := [fsBold];
    try
      Text := P.FProp.GetValue;
    except
      Text := '';
    end;
    if IsBoolRow(P) then
    begin
      Box := CheckRect(ARect);
      if SameText(Text, 'True') then
      begin
        C.Brush.Style := bsSolid;
        C.Brush.Color := Colors.Accent;
        C.Pen.Color := Colors.Accent;
        C.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, S(4), S(4));
        C.Font.Name := FIconFont;
        C.Font.Style := [];
        C.Font.Height := -S(11);
        C.Font.Color := Colors.SelectedText;
        C.Brush.Style := bsClear;
        DrawText(C.Handle, PChar(string(CheckMark)), 1, Box, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
      end
      else
      begin
        C.Brush.Style := bsSolid;
        C.Brush.Color := Back;
        C.Pen.Color := Colors.SubtleText;
        C.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, S(4), S(4));
      end;
      C.Font := Font;
      C.Font.Color := Colors.SubtleText;
      C.Brush.Style := bsClear;
      R.Left := Box.Right + S(8);
      DrawText(C.Handle, PChar(Text), -1, R, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    end
    else if Supports(P.FProp, ICustomPropertyDrawing, Drawing) then
    begin
      C.Brush.Style := bsSolid;
      C.Brush.Color := Back;
      { Editors of the IDE may leave a clip region or other state in the DC
        (the event editors do): it would hide the row lines of every cell
        drawn after. Save and restore the whole DC around them. }
      SavedDC := SaveDC(C.Handle);
      try
        try
          Drawing.PropDrawValue(C, R, Selected);
        except
          DrawText(C.Handle, PChar(Text), -1, R, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or
            DT_END_ELLIPSIS);
        end;
      finally
        RestoreDC(C.Handle, SavedDC);
        C.Refresh;
      end;
    end
    else
      DrawText(C.Handle, PChar(Text), -1, R, DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX or
        DT_END_ELLIPSIS);
  end;
  C.Brush.Style := bsSolid;
  DrawLines(ACol, ARect);
end;

procedure TCWSPropertyGrid.DrawLines(const ACol: Integer; const ARect: TRect);
var
  C: TCanvas;
begin
  { Last, over the value: custom value drawing (image lists, colors) fills
    its whole rectangle and would cover them. Filled rectangles, not pen
    lines: the pen of the canvas may be left in any state by that drawing. }
  C := Canvas;
  C.Brush.Style := bsSolid;
  C.Brush.Color := DesignColors.Line;
  C.FillRect(TRect.Create(ARect.Left, ARect.Bottom - 1, ARect.Right, ARect.Bottom));
  if ACol = 0 then
    C.FillRect(TRect.Create(ARect.Right - 1, ARect.Top, ARect.Right, ARect.Bottom));
end;

{ --- Scroll bar ------------------------------------------------------------
  TDesignScrollBar (CWSFMX.WinUI.DesignScrollBar): the WinUI bar of the
  CWSFMX controls, shared with the items tree. Position = top row. }

procedure TCWSPropertyGrid.BarRange(out APos, AMax, APage: Integer);
begin
  APage := Max(1, ClientHeight div Max(1, DefaultRowHeight));
  AMax := Max(0, RowCount - APage);
  APos := TopRow;
end;

procedure TCWSPropertyGrid.BarScroll(APos: Integer);
var
  Pos, MaxPos, Page: Integer;
begin
  BarRange(Pos, MaxPos, Page);
  APos := EnsureRange(APos, 0, MaxPos);
  if APos <> TopRow then
  begin
    BeginNoRedraw;
    try
      TopRow := APos;
    finally
      EndNoRedraw;
    end;
  end;
end;

function TCWSPropertyGrid.EditorWidth(const ACellWidth: Integer): Integer;
begin
  { The editor is a child window: the bar painted on the grid would end
    under it. }
  Result := ACellWidth;
  if (FBar <> nil) and FBar.NeedBar and (InplaceEditor <> nil) then
    Result := Max(S(20), Min(ACellWidth, FBar.BarRect.Left - InplaceEditor.Left));
end;

procedure TCWSPropertyGrid.BeginNoRedraw;
begin
  { The grid scrolls with ScrollWindowEx, which copies the overlay scroll bar
    (track, arrows) together with the rows. With drawing off the copy never
    reaches the screen; EndNoRedraw paints everything once. }
  if (FNoRedraw = 0) and HandleAllocated and IsWindowVisible(Handle) then
  begin
    SendMessage(Handle, WM_SETREDRAW, WPARAM(False), 0);
    FRedrawOff := True;
  end;
  Inc(FNoRedraw);
end;

procedure TCWSPropertyGrid.EndNoRedraw;
begin
  Dec(FNoRedraw);
  { WM_SETREDRAW True sets WS_VISIBLE: only when it was turned off here. }
  if (FNoRedraw = 0) and FRedrawOff and HandleAllocated then
  begin
    FRedrawOff := False;
    SendMessage(Handle, WM_SETREDRAW, WPARAM(True), 0);
    { Invalidations made while drawing was off may be lost: all of it. }
    RedrawWindow(Handle, nil, 0, RDW_INVALIDATE or RDW_ERASE or RDW_FRAME or RDW_ALLCHILDREN or
      RDW_UPDATENOW);
  end;
end;

function TCWSPropertyGrid.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean;
begin
  if (InplaceEditor is TPropInplaceEdit) and TPropInplaceEdit(InplaceEditor).ScrollList(WheelDelta) then
    Exit(True);
  BeginNoRedraw;
  try
    Result := inherited;
  finally
    EndNoRedraw;
  end;
end;

procedure TCWSPropertyGrid.Paint;
var
  R: TRect;
begin
  inherited;
  { TCustomGrid skips the focused cell while the editor is shown (it's
    under the editor): its row line and the strip right of the editor would
    stay unpainted. Draw it here, the editor covers the rest. }
  if EditorMode and (Row < RowCount) and (Col < ColCount) then
  begin
    R := CellRect(Col, Row);
    if not R.IsEmpty and RectVisible(Canvas.Handle, R) then
      DrawCell(Col, Row, R, [gdSelected, gdFocused]);
  end;
  if FBar <> nil then
    FBar.Paint(Canvas);
end;

procedure TCWSPropertyGrid.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (FBar <> nil) and FBar.MouseUp then
    Exit;
  inherited;
end;

procedure TCWSPropertyGrid.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  C, R: Integer;
  P: TPropRow;
begin
  if (FBar <> nil) and FBar.MouseDown(Button, X, Y) then
  begin
    if CanFocus and not Focused and not ((InplaceEditor <> nil) and InplaceEditor.Focused) then
      SetFocus;
    Exit;
  end;
  MouseToCell(X, Y, C, R);
  P := RowAt(R);
  { Rebuilding the rows (HideEditor in Flatten / Clear) turns the editor mode
    off, and TCustomGrid then opens the editor only on a click on the current
    cell: a click on another row would just select it. One click edits. }
  if (P <> nil) and (Button = mbLeft) and CanFocus then
  begin
    if not Focused and not ((InplaceEditor <> nil) and InplaceEditor.Focused) then
      SetFocus;
    if not EditorMode then
      ShowEditor;
  end;
  if (P <> nil) and (C = 0) then
  begin
    { A name: the row of its value becomes current and the editor opens
      there at once (SelectCell keeps the current cell off the names). }
    if CanFocus and not Focused and not ((InplaceEditor <> nil) and InplaceEditor.Focused) then
      SetFocus;
    if R <> Row then
      Row := R;
    if Col <> 1 then
      Col := 1;
    if (Button = mbLeft) and P.HasChildren and PtInRect(ChevronRect(R), Point(X, Y)) then
      SetExpanded(P, not P.FExpanded)
    else if EditorMode and (InplaceEditor <> nil) and InplaceEditor.CanFocus then
      InplaceEditor.SetFocus;
    NotifyRowChange;
    Exit;
  end;
  inherited;
  if (P <> nil) and (C = 1) and IsBoolRow(P) and (Button = mbLeft) and
    PtInRect(CheckRect(CellRect(1, R)), Point(X, Y)) then
    ToggleBool(P);
end;

procedure TCWSPropertyGrid.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  C, R: Integer;
begin
  if (FBar <> nil) and FBar.MouseMove(X, Y) then
    Exit;
  inherited;
  MouseToCell(X, Y, C, R);
  if R <> FHotRow then
  begin
    if FHotRow >= 0 then
      InvalidateRow(FHotRow);
    FHotRow := R;
    if FHotRow >= 0 then
      InvalidateRow(FHotRow);
  end;
end;

procedure TCWSPropertyGrid.TopLeftChanged;
var
  Pt: TPoint;
  C, R: Integer;
begin
  if InplaceEditor is TPropInplaceEdit then
    TPropInplaceEdit(InplaceEditor).CloseList; // it would stay where the row was
  inherited;
  { The grid scrolls by copying pixels: the hover and the editor row would
    be copied to the wrong place. Take the row under the pointer again and
    paint everything. }
  Pt := ScreenToClient(Mouse.CursorPos);
  if PtInRect(ClientRect, Pt) then
  begin
    MouseToCell(Pt.X, Pt.Y, C, R);
    FHotRow := R;
  end
  else
    FHotRow := -1;
  { Scrolls not wrapped in BeginNoRedraw (a click on a half row, the
    editor): painted at once, in the same message as the copy. }
  Invalidate;
  if HandleAllocated and (FNoRedraw = 0) then
    RedrawWindow(Handle, nil, 0, RDW_INVALIDATE or RDW_UPDATENOW or RDW_ALLCHILDREN);
end;

procedure TCWSPropertyGrid.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1; // every cell paints its whole rectangle
end;

procedure TCWSPropertyGrid.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  if FHotRow >= 0 then
    InvalidateRow(FHotRow);
  FHotRow := -1;
end;

procedure TCWSPropertyGrid.DblClick;
var
  P: TPropRow;
  Pt: TPoint;
  C, R: Integer;
begin
  inherited;
  P := SelectedRow;
  if P = nil then
    Exit;
  Pt := ScreenToClient(Mouse.CursorPos);
  MouseToCell(Pt.X, Pt.Y, C, R);
  if (C = 0) and P.HasChildren then
  begin
    SetExpanded(P, not P.FExpanded);
    Exit;
  end;
  if IsBoolRow(P) then
    Exit; // a single click toggles it
  if P.FProp.GetPropType <> nil then
    if P.FProp.GetPropType^.Kind = tkMethod then
    begin
      { The handler: made (or shown) in the code editor, as in the Object Inspector. }
      EditDialog(P, True);
      if Assigned(FOnMethodEdited) then
        FOnMethodEdited(Self);
      Exit;
    end;
  if (paDialog in P.FAttributes) or (paCustomDropDown in P.FAttributes) then
    EditDialog(P, True)
  else if paValueList in P.FAttributes then
    CycleValue(P);
end;

procedure TCWSPropertyGrid.KeyDown(var Key: Word; Shift: TShiftState);
var
  P: TPropRow;
begin
  P := SelectedRow;
  case Key of
    VK_LEFT, VK_SUBTRACT:
      if (P <> nil) and P.FExpanded then
      begin
        SetExpanded(P, False);
        Key := 0;
      end
      else if (P <> nil) and (P.FParent <> nil) and (Key = VK_LEFT) then
      begin
        Row := FRows.IndexOf(P.FParent);
        Key := 0;
      end;
    VK_RIGHT, VK_ADD:
      if (P <> nil) and P.HasChildren and not P.FExpanded then
      begin
        SetExpanded(P, True);
        Key := 0;
      end;
  end;
  if Key = VK_LEFT then
    Key := 0;
  if Key <> 0 then
  begin
    BeginNoRedraw;
    try
      inherited;
    finally
      EndNoRedraw;
    end;
  end;
end;

procedure TCWSPropertyGrid.KeyPress(var Key: Char);
begin
  if (Key = ' ') and IsBoolRow(SelectedRow) then
  begin
    ToggleBool(SelectedRow);
    Key := #0;
    Exit;
  end;
  inherited;
end;

procedure TCWSPropertyGrid.DoEnter;
begin
  inherited;
  { Entered with Tab or a click: the editor of the current row, at once. }
  if (FRows.Count > 0) and not EditorMode then
    ShowEditor;
end;

procedure TCWSPropertyGrid.DoExit;
begin
  ApplyEdit;
  inherited;
  Invalidate;
end;

procedure TCWSPropertyGrid.WMPropDropDown(var Message: TMessage);
var
  R: TPropRow;
begin
  R := SelectedRow;
  if (R <> nil) and (paCustomDropDown in R.FAttributes) then
    EditDialog(R);
end;

procedure TCWSPropertyGrid.WndProc(var Message: TMessage);
begin
  try
    inherited;
  except
    on E: Exception do
    begin
      LogError(Format('Grid message $%x', [Message.Msg]), SelectedRow, E);
      raise;
    end;
  end;
end;

end.
