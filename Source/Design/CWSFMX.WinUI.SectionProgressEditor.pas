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

unit CWSFMX.WinUI.SectionProgressEditor;

{ Design time of TCWSFMXSectionProgress: a double click, the verb
  "Edit Sections..." and the "..." button of Sections open the items editor
  (CWSFMX.WinUI.ItemsEditor) on the sections. }

interface

uses
  DesignIntf, DesignEditors;

type
  TCWSFMXSectionProgressEditor = class(TComponentEditor)
  public
    procedure ExecuteVerb(Index: Integer); override;
    function GetVerb(Index: Integer): string; override;
    function GetVerbCount: Integer; override;
  end;

  /// <summary>Sections of a section progress: "..." opens the editor.</summary>
  TCWSFMXProgressSectionsProperty = class(TClassProperty)
  public
    procedure Edit; override;
    function GetAttributes: TPropertyAttributes; override;
    function GetValue: string; override;
  end;

implementation

uses
  System.Classes, System.SysUtils, CWSFMX.WinUI.SectionProgress, CWSFMX.WinUI.ItemsEditor;

{ TCWSFMXSectionProgressEditor }

procedure TCWSFMXSectionProgressEditor.ExecuteVerb(Index: Integer);
begin
  if Index = 0 then
    EditProgressSections(Component as TCWSFMXSectionProgress, Designer);
end;

function TCWSFMXSectionProgressEditor.GetVerb(Index: Integer): string;
begin
  Result := 'Edit Sections...';
end;

function TCWSFMXSectionProgressEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

{ TCWSFMXProgressSectionsProperty }

procedure TCWSFMXProgressSectionsProperty.Edit;
var
  Sections: TCWSFMXProgressSections;
  Select: TPersistent;
begin
  Sections := TCWSFMXProgressSections(GetOrdValue);
  if (Sections = nil) or not (Sections.Owner is TCWSFMXSectionProgress) then
    Exit;
  Select := nil;
  if Sections.Count > 0 then
    Select := Sections[0];
  EditProgressSections(TCWSFMXSectionProgress(Sections.Owner), Designer, Select);
end;

function TCWSFMXProgressSectionsProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paDialog, paReadOnly];
end;

function TCWSFMXProgressSectionsProperty.GetValue: string;
var
  Sections: TCollection;
begin
  Sections := TCollection(GetOrdValue);
  if Sections <> nil then
    Result := Format('(%d sections)', [Sections.Count])
  else
    Result := '';
end;

end.
