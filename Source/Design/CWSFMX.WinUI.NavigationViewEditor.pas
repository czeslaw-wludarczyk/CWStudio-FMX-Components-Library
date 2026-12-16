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

unit CWSFMX.WinUI.NavigationViewEditor;

{ Design time of TCWSFMXNavigationView: a double click on the component, its
  "Edit Items..." verb and the "..." button of MenuItems / FooterMenuItems /
  Items in the Object Inspector open the items editor
  (CWSFMX.WinUI.ItemsEditor). }

interface

uses
  System.Classes, DesignIntf, DesignEditors,
  CWSFMX.WinUI.NavigationView;

type
  TCWSFMXNavigationViewEditor = class(TComponentEditor)
  public
    procedure Edit; override;
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  TCWSFMXNavItemsProperty = class(TClassProperty)
  public
    procedure Edit; override;
    function GetAttributes: TPropertyAttributes; override;
    function GetValue: string; override;
  end;

implementation

uses
  System.SysUtils, CWSFMX.WinUI.ItemsEditor;

{ TCWSFMXNavigationViewEditor }

procedure TCWSFMXNavigationViewEditor.Edit;
begin
  ExecuteVerb(0);
end;

procedure TCWSFMXNavigationViewEditor.ExecuteVerb(Index: Integer);
begin
  if Index = 0 then
    EditNavigationViewItems(Component as TCWSFMXNavigationView, Designer);
end;

function TCWSFMXNavigationViewEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Edit Items...';
end;

function TCWSFMXNavigationViewEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

{ TCWSFMXNavItemsProperty }

procedure TCWSFMXNavItemsProperty.Edit;
var
  Items: TCWSFMXNavItems;
  Select: TPersistent;
begin
  Items := TCWSFMXNavItems(GetOrdValue);
  if (Items = nil) or (Items.NavigationView = nil) then
    Exit;
  { The tree opens on the edited collection: its first item, the item that
    owns it, or the MenuItems / FooterMenuItems group itself. }
  if Items.Count > 0 then
    Select := Items[0]
  else if Items.ParentItem <> nil then
    Select := Items.ParentItem
  else
    Select := Items;
  EditNavigationViewItems(Items.NavigationView, Designer, Select);
end;

function TCWSFMXNavItemsProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paDialog, paReadOnly];
end;

function TCWSFMXNavItemsProperty.GetValue: string;
var
  Items: TCWSFMXNavItems;
begin
  Items := TCWSFMXNavItems(GetOrdValue);
  if Items = nil then
    Result := ''
  else
    Result := Format('(%d items)', [Items.Count]);
end;

end.
