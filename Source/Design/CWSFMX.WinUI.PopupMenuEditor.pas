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

unit CWSFMX.WinUI.PopupMenuEditor;

{ Design time of TCWSFMXPopupMenu: a double click on the menu (or on one of
  its items in the Structure view) and the "Items Editor..." verb open the
  items editor (CWSFMX.WinUI.ItemsEditor). New items are TCWSFMXMenuItem, so
  every item has a Glyph with its own font. }

interface

uses
  System.Classes, DesignIntf, DesignEditors;

type
  TCWSFMXPopupMenuEditor = class(TComponentEditor)
  public
    procedure Edit; override;
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

implementation

uses
  FMX.Types, FMX.Menus, CWSFMX.WinUI.ItemsEditor;

{ TCWSFMXPopupMenuEditor }

function TCWSFMXPopupMenuEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

function TCWSFMXPopupMenuEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Items Editor...';
end;

procedure TCWSFMXPopupMenuEditor.Edit;
begin
  ExecuteVerb(0);
end;

procedure TCWSFMXPopupMenuEditor.ExecuteVerb(Index: Integer);
var
  Root: TFmxObject;
begin
  { The editor of the whole menu, also from one of its items. }
  if not (Component is TFmxObject) then
    Exit;
  Root := TFmxObject(Component);
  while (Root <> nil) and not (Root is TPopupMenu) do
    Root := Root.Parent;
  if Root = nil then
    Exit;
  if Component is TMenuItem then
    EditPopupMenuItems(TPopupMenu(Root), Designer, Component)
  else
    EditPopupMenuItems(TPopupMenu(Root), Designer);
end;

end.
