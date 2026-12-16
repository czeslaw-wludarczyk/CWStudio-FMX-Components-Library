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

unit CWSFMX.WinUI.FrameDesign;

{ Design-time support of TCWSFMXFrame: the drop-down list of the page
  classes for TCWSFMXNavItem.PageClass and TCWSFMXFrame.SettingsPageClass.
  It lists the forms of the active project ('T' + form name, the IDE naming
  rule) except the form being edited. The value can also be typed. }

interface

uses
  System.Classes, System.SysUtils, DesignIntf, DesignEditors;

type
  TCWSFMXPageClassProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

implementation

uses
  ToolsAPI;

{ TCWSFMXPageClassProperty }

function TCWSFMXPageClassProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paValueList, paSortList, paRevertable, paMultiSelect];
end;

procedure TCWSFMXPageClassProperty.GetValues(Proc: TGetStrProc);
var
  Project: IOTAProject;
  Info: IOTAModuleInfo;
  Root: TComponent;
  I: Integer;
begin
  Project := GetActiveProject;
  if Project = nil then
    Exit;
  Root := nil;
  if Designer <> nil then
    Root := Designer.Root;
  for I := 0 to Project.GetModuleCount - 1 do
  begin
    Info := Project.GetModule(I);
    if (Info = nil) or (Info.FormName = '') or (Info.ModuleType <> omtForm) then
      Continue;
    // The form that holds the frame is not a page of it.
    if (Root <> nil) and SameText(Info.FormName, Root.Name) then
      Continue;
    Proc('T' + Info.FormName);
  end;
end;

end.
