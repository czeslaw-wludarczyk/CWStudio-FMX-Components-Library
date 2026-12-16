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

unit CWSFMX.WinUI.SplitButtonEditor;

{ Design time of TCWSFMXSplitButton / TCWSFMXToggleSplitButton: the verb
  "Edit Grid Items..." and the "..." button of GridItems open the items editor
  (CWSFMX.WinUI.ItemsEditor) on the cells of the grid flyout. A double click
  still makes the OnClick handler. }

interface

uses
  System.Classes, DesignIntf, DesignEditors;

type
  TCWSFMXSplitButtonEditor = class(TDefaultEditor)
  public
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  /// <summary>GridItems of a split button: "..." opens the editor.</summary>
  TCWSFMXGridItemsProperty = class(TClassProperty)
  public
    procedure Edit; override;
    function GetAttributes: TPropertyAttributes; override;
    function GetValue: string; override;
  end;

implementation

uses
  System.SysUtils, CWSFMX.WinUI.SplitButton, CWSFMX.WinUI.GridFlyout, CWSFMX.WinUI.ItemsEditor;

{ TCWSFMXSplitButtonEditor }

procedure TCWSFMXSplitButtonEditor.ExecuteVerb(Index: Integer);
begin
  if Index = 0 then
    EditSplitButtonGridItems(Component as TCWSFMXSplitButton, Designer);
end;

function TCWSFMXSplitButtonEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Edit Grid Items...';
end;

function TCWSFMXSplitButtonEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

{ TCWSFMXGridItemsProperty }

procedure TCWSFMXGridItemsProperty.Edit;
var
  Items: TCWSFMXGridItems;
  Select: TPersistent;
begin
  Items := TCWSFMXGridItems(GetOrdValue);
  if (Items = nil) or not (Items.Owner is TCWSFMXSplitButton) then
    Exit;
  Select := nil;
  if Items.Count > 0 then
    Select := Items[0];
  EditSplitButtonGridItems(TCWSFMXSplitButton(Items.Owner), Designer, Select);
end;

function TCWSFMXGridItemsProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paDialog, paReadOnly];
end;

function TCWSFMXGridItemsProperty.GetValue: string;
var
  Items: TCollection;
begin
  Items := TCollection(GetOrdValue);
  if Items <> nil then
    Result := Format('(%d items)', [Items.Count])
  else
    Result := '';
end;

end.
