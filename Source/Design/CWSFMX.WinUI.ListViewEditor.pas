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

unit CWSFMX.WinUI.ListViewEditor;

{ Design time of TCWSFMXListView: the verb "Edit Item Template..." and the
  "..." buttons of ItemTemplate and ItemTemplate.Elements open the item
  template designer (CWSFMX.WinUI.ItemsEditor): the elements in a tree, an
  item of the list in a preview where they are moved and sized with the
  mouse, and their properties in the grid. A double click still makes the
  OnItemClick handler. }

interface

uses
  System.Classes, DesignIntf, DesignEditors;

type
  TCWSFMXListViewEditor = class(TDefaultEditor)
  protected
    procedure EditProperty(const Prop: IProperty; var Continue: Boolean); override;
  public
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  /// <summary>ItemTemplate of a list view: sub properties, and "..." opens
  /// the template designer.</summary>
  TCWSFMXListTemplateProperty = class(TClassProperty)
  public
    procedure Edit; override;
    function GetAttributes: TPropertyAttributes; override;
  end;

  /// <summary>ItemTemplate.Elements: "..." opens the template designer.</summary>
  TCWSFMXListElementsProperty = class(TClassProperty)
  public
    procedure Edit; override;
    function GetAttributes: TPropertyAttributes; override;
    function GetValue: string; override;
  end;

implementation

uses
  System.SysUtils, CWSFMX.WinUI.ListView, CWSFMX.WinUI.ItemsEditor;

procedure OpenTemplate(const AView: TCWSFMXListView; const ADesigner: IDesigner);
var
  Select: TPersistent;
begin
  // The first element, or the template itself while it has none.
  if AView.ItemTemplate.Elements.Count > 0 then
    Select := AView.ItemTemplate.Elements[0]
  else
    Select := AView.ItemTemplate;
  EditListViewTemplate(AView, ADesigner, Select);
end;

{ TCWSFMXListViewEditor }

procedure TCWSFMXListViewEditor.EditProperty(const Prop: IProperty; var Continue: Boolean);
begin
  // A double click makes the OnItemClick handler.
  if SameText(Prop.GetName, 'OnItemClick') then
  begin
    Prop.Edit;
    Continue := False;
  end;
end;

procedure TCWSFMXListViewEditor.ExecuteVerb(Index: Integer);
begin
  if Index = 0 then
    OpenTemplate(Component as TCWSFMXListView, Designer);
end;

function TCWSFMXListViewEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Edit Item Template...';
end;

function TCWSFMXListViewEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

{ TCWSFMXListTemplateProperty }

procedure TCWSFMXListTemplateProperty.Edit;
var
  Template: TCWSFMXListTemplate;
begin
  Template := TCWSFMXListTemplate(GetOrdValue);
  if (Template <> nil) and (Template.ListView <> nil) then
    OpenTemplate(Template.ListView, Designer);
end;

function TCWSFMXListTemplateProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paDialog, paSubProperties, paReadOnly];
end;

{ TCWSFMXListElementsProperty }

procedure TCWSFMXListElementsProperty.Edit;
var
  Elements: TCWSFMXListElements;
begin
  Elements := TCWSFMXListElements(GetOrdValue);
  if (Elements <> nil) and (Elements.Template <> nil) and (Elements.Template.ListView <> nil) then
    OpenTemplate(Elements.Template.ListView, Designer);
end;

function TCWSFMXListElementsProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paDialog, paReadOnly];
end;

function TCWSFMXListElementsProperty.GetValue: string;
var
  Elements: TCollection;
begin
  Elements := TCollection(GetOrdValue);
  if Elements <> nil then
    Result := Format('(%d elements)', [Elements.Count])
  else
    Result := '';
end;

end.
