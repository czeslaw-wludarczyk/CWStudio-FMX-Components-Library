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

unit CWSFMX.WinUI.FormWizard;

{ Design-time wizards in File > New > Other > Delphi > CWStudio:
    - WinUI 3 FMX Application: new FMX project whose main form descends from
      TCWSFMXFormWinUI.
    - WinUI 3 FMX Form: new FMX form (descendant of TCWSFMXFormWinUI) added to
      the active project.
    - WinUI 3 FMX Dialog: new TCWSFMXDialogForm descendant, a ContentDialog
      designed as a form (CWSFMX.WinUI.DialogForm), added to the active project.
    - WinUI 3 FMX Page: new TCWSFMXPage descendant, a page shown by
      TCWSFMXFrame (CWSFMX.WinUI.Frame), added to the active project.
  All use the gallery category 'CWStudio.Delphi', shared with the CWStudio VCL
  templates from the Object Repository, so the IDE shows a single CWStudio node. }

interface

uses
  System.SysUtils, ToolsAPI;

type
  /// <summary>Common part of the CWStudio FMX repository wizards.</summary>
  TCWSFMXRepositoryWizard = class(TNotifierObject, IOTAWizard, IOTARepositoryWizard,
    IOTARepositoryWizard60, IOTARepositoryWizard80, IOTARepositoryWizard160)
  protected
    /// <summary>Name of the ICON resource shown in the gallery.</summary>
    function GetIconResourceName: string; virtual; abstract;
  public
    { IOTAWizard }
    function GetIDString: string; virtual; abstract;
    function GetName: string; virtual; abstract;
    function GetState: TWizardState;
    procedure Execute; virtual; abstract;
    { IOTARepositoryWizard }
    function GetAuthor: string;
    function GetComment: string; virtual; abstract;
    function GetPage: string;
    function GetGlyph: THandle;
    { IOTARepositoryWizard60 }
    function GetDesigner: string;
    { IOTARepositoryWizard80 }
    function GetGalleryCategory: IOTAGalleryCategory;
    function GetPersonality: string;
    { IOTARepositoryWizard160 }
    function GetFrameworkTypes: TArray<string>;
    function GetPlatforms: TArray<string>;
  end;

  /// <summary>File > New > Other > CWStudio > WinUI 3 FMX Form.</summary>
  TCWSFMXFormWizard = class(TCWSFMXRepositoryWizard, IOTAFormWizard, IOTAFormWizard100)
  protected
    function GetIconResourceName: string; override;
  public
    /// <summary>Visible only when a FireMonkey project is open.</summary>
    function IsVisible(Project: IOTAProject): Boolean;
    function GetIDString: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  /// <summary>File > New > Other > CWStudio > WinUI 3 FMX Dialog.</summary>
  TCWSFMXDialogWizard = class(TCWSFMXFormWizard)
  public
    function GetIDString: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  /// <summary>File > New > Other > CWStudio > WinUI 3 FMX Page.</summary>
  TCWSFMXPageWizard = class(TCWSFMXFormWizard)
  public
    function GetIDString: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  /// <summary>File > New > Other > CWStudio > WinUI 3 FMX Application.</summary>
  TCWSFMXProjectWizard = class(TCWSFMXRepositoryWizard, IOTAProjectWizard)
  protected
    function GetIconResourceName: string; override;
  public
    function GetIDString: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

/// <summary>Registers the gallery category and both wizards. Called from Register.</summary>
procedure RegisterWizards;

implementation

{ Icons: Res\CWSFMX.WinUI.Wizards.rc (CWSFMX_PROJECT_WIZARD, CWSFMX_FORM_WIZARD),
  the same CWStudio artwork as the VCL templates. Rebuild the .res with brcc32
  after changing the icons. }
{$R 'Res\CWSFMX.WinUI.Wizards.res'}

uses
  Winapi.Windows, PlatformAPI, System.Classes;

const
  // Same ID, parent and caption as the CWStudio VCL items in Repository.xml,
  // so both libraries share one "CWStudio" node in the gallery.
  GalleryCategoryID = 'CWStudio.Delphi';
  GalleryCategoryName = 'CWStudio';
  FormAncestorName = 'CWSFMXFormWinUI';
  DialogAncestorName = 'CWSFMXDialogForm';
  PageAncestorName = 'CWSFMXPage';
  FrameworkTypeOption = 'FrameworkType';

type
  /// <summary>In-memory source handed to the IDE by the creators.</summary>
  TCWSFMXSourceFile = class(TInterfacedObject, IOTAFile)
  private
    FSource: string;
  public
    constructor Create(const ASource: string);
    function GetSource: string;
    function GetAge: TDateTime;
  end;

  TCWSFMXFormKind = (fkForm, fkDialog, fkPage);

  /// <summary>Creates the unit (.pas) and form file (.fmx) of a new WinUI form.</summary>
  TCWSFMXFormCreator = class(TInterfacedObject, IOTACreator, IOTAModuleCreator)
  private
    FOwner: IOTAModule;
    FMainForm: Boolean;
    FKind: TCWSFMXFormKind;
    FFormIdent: string;
  public
    constructor Create(const AOwner: IOTAModule; const AMainForm: Boolean;
      const AKind: TCWSFMXFormKind = fkForm);
    /// <summary>Name the IDE gave the new form (set in NewFormFile).</summary>
    property FormIdent: string read FFormIdent;
    { IOTACreator }
    function GetCreatorType: string;
    function GetExisting: Boolean;
    function GetFileSystem: string;
    function GetOwner: IOTAModule;
    function GetUnnamed: Boolean;
    { IOTAModuleCreator }
    function GetAncestorName: string;
    function GetImplFileName: string;
    function GetIntfFileName: string;
    function GetFormName: string;
    function GetMainForm: Boolean;
    function GetShowForm: Boolean;
    function GetShowSource: Boolean;
    function NewFormFile(const FormIdent, AncestorIdent: string): IOTAFile;
    function NewImplSource(const ModuleIdent, FormIdent, AncestorIdent: string): IOTAFile;
    function NewIntfSource(const ModuleIdent, FormIdent, AncestorIdent: string): IOTAFile;
    procedure FormCreated(const FormEditor: IOTAFormEditor);
  end;

  /// <summary>Creates a new FMX application project with a WinUI main form.</summary>
  TCWSFMXProjectCreator = class(TInterfacedObject, IOTACreator, IOTAProjectCreator,
    IOTAProjectCreator50, IOTAProjectCreator80, IOTAProjectCreator160, IOTAProjectCreator190)
  public
    { IOTACreator }
    function GetCreatorType: string;
    function GetExisting: Boolean;
    function GetFileSystem: string;
    function GetOwner: IOTAModule;
    function GetUnnamed: Boolean;
    { IOTAProjectCreator }
    function GetFileName: string;
    function GetOptionFileName: string;
    function GetShowSource: Boolean;
    procedure NewDefaultModule;
    function NewOptionSource(const ProjectName: string): IOTAFile;
    procedure NewProjectResource(const Project: IOTAProject);
    function NewProjectSource(const ProjectName: string): IOTAFile;
    { IOTAProjectCreator50 }
    procedure NewDefaultProjectModule(const Project: IOTAProject);
    { IOTAProjectCreator80 }
    function GetProjectPersonality: string;
    { IOTAProjectCreator160 }
    function GetFrameworkType: string;
    function GetPlatforms: TArray<string>;
    function GetPreferredPlatform: string;
    procedure SetInitialOptions(const NewProject: IOTAProject);
    { IOTAProjectCreator190 }
    function GetSupportedPlatforms: TArray<string>;
  end;

const
  FormFileTemplate =
    'object %0:s: T%0:s'#13#10 +
    '  Left = 0'#13#10 +
    '  Top = 0'#13#10 +
    '  Caption = ''%0:s'''#13#10 +
    '  ClientHeight = 480'#13#10 +
    '  ClientWidth = 640'#13#10 +
    '  FormFactor.Width = 320'#13#10 +
    '  FormFactor.Height = 480'#13#10 +
    '  FormFactor.Devices = [Desktop]'#13#10 +
    '  TitleBar = TitleBar1'#13#10 +
    '  DesignerMasterStyle = 0'#13#10 +
    '  object TitleBar1: TCWSFMXTitleBar'#13#10 +
    '    Align = Top'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

  ImplSourceTemplate =
    'unit %0:s;'#13#10 +
    #13#10 +
    'interface'#13#10 +
    #13#10 +
    'uses'#13#10 +
    '  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,'#13#10 +
    '  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs,'#13#10 +
    '  CWSFMX.WinUI.Theme, CWSFMX.WinUI.TitleBar, CWSFMX.WinUI.Form;'#13#10 +
    #13#10 +
    'type'#13#10 +
    '  T%1:s = class(T%2:s)'#13#10 +
    '    TitleBar1: TCWSFMXTitleBar;'#13#10 +
    '  private'#13#10 +
    '    { Private declarations }'#13#10 +
    '  public'#13#10 +
    '    { Public declarations }'#13#10 +
    '  end;'#13#10 +
    #13#10 +
    'var'#13#10 +
    '  %1:s: T%1:s;'#13#10 +
    #13#10 +
    'implementation'#13#10 +
    #13#10 +
    '{$R *.fmx}'#13#10 +
    #13#10 +
    'end.'#13#10;

  // A ContentDialog designed as a form: the client area is the dialog card.
  DialogFormFileTemplate =
    'object %0:s: T%0:s'#13#10 +
    '  Left = 0'#13#10 +
    '  Top = 0'#13#10 +
    '  Caption = ''%0:s'''#13#10 +
    '  ClientHeight = 230'#13#10 +
    '  ClientWidth = 400'#13#10 +
    '  FormFactor.Width = 320'#13#10 +
    '  FormFactor.Height = 480'#13#10 +
    '  FormFactor.Devices = [Desktop]'#13#10 +
    '  Title = ''Dialog title'''#13#10 +
    '  PrimaryButtonText = ''OK'''#13#10 +
    '  CloseButtonText = ''Cancel'''#13#10 +
    '  DefaultButton = cdbPrimary'#13#10 +
    '  DesignerMasterStyle = 0'#13#10 +
    '  object TextBox1: TCWSFMXTextBox'#13#10 +
    '    Align = Top'#13#10 +
    '    Size.Height = 60.000000000000000000'#13#10 +
    '    Size.PlatformDefault = False'#13#10 +
    '    Header = ''Name'''#13#10 +
    '    PlaceholderText = ''Enter a name'''#13#10 +
    '    TabOrder = 0'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

  DialogImplSourceTemplate =
    'unit %0:s;'#13#10 +
    #13#10 +
    '{ A WinUI 3 ContentDialog designed as a form. In the designer the form looks'#13#10 +
    '  like the open dialog: the controls go between the title and the buttons.'#13#10 +
    '  Title, Content, the button texts and PreviewTheme are properties of the form.'#13#10 +
    #13#10 +
    '    Dlg := T%1:s.Create(Self);'#13#10 +
    '    try'#13#10 +
    '      if Dlg.Execute(Self) = cdrPrimary then'#13#10 +
    '        ShowMessage(Dlg.TextBox1.Text);'#13#10 +
    '    finally'#13#10 +
    '      Dlg.Free;'#13#10 +
    '    end;'#13#10 +
    #13#10 +
    '  ExecuteAsync(Self, procedure(const AResult: TCWSFMXContentDialogResult) ...)'#13#10 +
    '  does not wait; with FreeOnClose := True the dialog frees itself. }'#13#10 +
    #13#10 +
    'interface'#13#10 +
    #13#10 +
    'uses'#13#10 +
    '  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,'#13#10 +
    '  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics,'#13#10 +
    '  CWSFMX.WinUI.ContentDialog, CWSFMX.WinUI.DialogForm, CWSFMX.WinUI.TextBox;'#13#10 +
    #13#10 +
    'type'#13#10 +
    '  T%1:s = class(T%2:s)'#13#10 +
    '    TextBox1: TCWSFMXTextBox;'#13#10 +
    '  private'#13#10 +
    '    { Private declarations }'#13#10 +
    '  public'#13#10 +
    '    { Public declarations }'#13#10 +
    '  end;'#13#10 +
    #13#10 +
    'var'#13#10 +
    '  %1:s: T%1:s;'#13#10 +
    #13#10 +
    'implementation'#13#10 +
    #13#10 +
    '{$R *.fmx}'#13#10 +
    #13#10 +
    'end.'#13#10;

  // A page shown by TCWSFMXFrame: a title in the WinUI Gallery page margins.
  PageFormFileTemplate =
    'object %0:s: T%0:s'#13#10 +
    '  Left = 0'#13#10 +
    '  Top = 0'#13#10 +
    '  Caption = ''%0:s'''#13#10 +
    '  ClientHeight = 600'#13#10 +
    '  ClientWidth = 800'#13#10 +
    '  FormFactor.Width = 320'#13#10 +
    '  FormFactor.Height = 480'#13#10 +
    '  FormFactor.Devices = [Desktop]'#13#10 +
    '  DesignerMasterStyle = 0'#13#10 +
    '  object TitleBlock: TCWSFMXTextBlock'#13#10 +
    '    Align = Top'#13#10 +
    '    Margins.Left = 36.000000000000000000'#13#10 +
    '    Margins.Top = 32.000000000000000000'#13#10 +
    '    Margins.Right = 36.000000000000000000'#13#10 +
    '    Text = ''%0:s'''#13#10 +
    '    Style = tbsTitle'#13#10 +
    '  end'#13#10 +
    'end'#13#10;

  PageImplSourceTemplate =
    'unit %0:s;'#13#10 +
    #13#10 +
    '{ A page shown by a TCWSFMXFrame (WinUI Frame). Design it as a form; the'#13#10 +
    '  frame moves its controls into itself, the form is never shown as a window.'#13#10 +
    '  The wizard took the form out of the auto-create list. Set the PageClass'#13#10 +
    '  of a NavigationView item to T%1:s, or call'#13#10 +
    '  Frame1.Navigate(T%1:s). OnNavigatedTo runs each time the page is shown. }'#13#10 +
    #13#10 +
    'interface'#13#10 +
    #13#10 +
    'uses'#13#10 +
    '  System.SysUtils, System.Types, System.UITypes, System.Classes, System.Variants,'#13#10 +
    '  System.Rtti, FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics,'#13#10 +
    '  CWSFMX.WinUI.Frame, CWSFMX.WinUI.TextBlock;'#13#10 +
    #13#10 +
    'type'#13#10 +
    '  T%1:s = class(T%2:s)'#13#10 +
    '    TitleBlock: TCWSFMXTextBlock;'#13#10 +
    '  private'#13#10 +
    '    { Private declarations }'#13#10 +
    '  public'#13#10 +
    '    { Public declarations }'#13#10 +
    '  end;'#13#10 +
    #13#10 +
    'var'#13#10 +
    '  %1:s: T%1:s;'#13#10 +
    #13#10 +
    'implementation'#13#10 +
    #13#10 +
    '{$R *.fmx}'#13#10 +
    #13#10 +
    'initialization'#13#10 +
    '  // The frame finds the page by its class name (NavigationView PageClass).'#13#10 +
    '  System.Classes.RegisterClass(T%1:s);'#13#10 +
    #13#10 +
    'end.'#13#10;

  // The IDE adds the main form unit and Application.CreateForm itself.
  ProjectSourceTemplate =
    'program %0:s;'#13#10 +
    #13#10 +
    'uses'#13#10 +
    '  System.StartUpCopy,'#13#10 +
    '  FMX.Forms;'#13#10 +
    #13#10 +
    '{$R *.res}'#13#10 +
    #13#10 +
    'begin'#13#10 +
    '  Application.Initialize;'#13#10 +
    '  Application.Run;'#13#10 +
    'end.'#13#10;

var
  GalleryCategory: IOTAGalleryCategory;

function SupportedPlatforms: TArray<string>;
begin
  Result := [cWin32Platform, cWin64Platform];
end;

{ TCWSFMXSourceFile }

constructor TCWSFMXSourceFile.Create(const ASource: string);
begin
  inherited Create;
  FSource := ASource;
end;

function TCWSFMXSourceFile.GetAge: TDateTime;
begin
  Result := -1;
end;

function TCWSFMXSourceFile.GetSource: string;
begin
  Result := FSource;
end;

{ TCWSFMXFormCreator }

constructor TCWSFMXFormCreator.Create(const AOwner: IOTAModule; const AMainForm: Boolean;
  const AKind: TCWSFMXFormKind);
begin
  inherited Create;
  FOwner := AOwner;
  FMainForm := AMainForm;
  FKind := AKind;
end;

function TCWSFMXFormCreator.GetCreatorType: string;
begin
  Result := sForm;
end;

function TCWSFMXFormCreator.GetExisting: Boolean;
begin
  Result := False;
end;

function TCWSFMXFormCreator.GetFileSystem: string;
begin
  Result := '';
end;

function TCWSFMXFormCreator.GetOwner: IOTAModule;
begin
  Result := FOwner;
  if Result = nil then
    Result := GetActiveProject;
end;

function TCWSFMXFormCreator.GetUnnamed: Boolean;
begin
  Result := True;
end;

function TCWSFMXFormCreator.GetAncestorName: string;
begin
  case FKind of
    fkDialog: Result := DialogAncestorName;
    fkPage: Result := PageAncestorName;
  else
    Result := FormAncestorName;
  end;
end;

function TCWSFMXFormCreator.GetImplFileName: string;
begin
  Result := '';
end;

function TCWSFMXFormCreator.GetIntfFileName: string;
begin
  Result := '';
end;

function TCWSFMXFormCreator.GetFormName: string;
begin
  Result := '';
end;

function TCWSFMXFormCreator.GetMainForm: Boolean;
begin
  Result := FMainForm;
end;

function TCWSFMXFormCreator.GetShowForm: Boolean;
begin
  Result := True;
end;

function TCWSFMXFormCreator.GetShowSource: Boolean;
begin
  Result := True;
end;

function TCWSFMXFormCreator.NewFormFile(const FormIdent, AncestorIdent: string): IOTAFile;
begin
  FFormIdent := FormIdent;
  case FKind of
    fkDialog: Result := TCWSFMXSourceFile.Create(Format(DialogFormFileTemplate, [FormIdent]));
    fkPage: Result := TCWSFMXSourceFile.Create(Format(PageFormFileTemplate, [FormIdent]));
  else
    Result := TCWSFMXSourceFile.Create(Format(FormFileTemplate, [FormIdent]));
  end;
end;

function TCWSFMXFormCreator.NewImplSource(const ModuleIdent, FormIdent,
  AncestorIdent: string): IOTAFile;
begin
  case FKind of
    fkDialog: Result := TCWSFMXSourceFile.Create(
      Format(DialogImplSourceTemplate, [ModuleIdent, FormIdent, DialogAncestorName]));
    fkPage: Result := TCWSFMXSourceFile.Create(
      Format(PageImplSourceTemplate, [ModuleIdent, FormIdent, PageAncestorName]));
  else
    Result := TCWSFMXSourceFile.Create(
      Format(ImplSourceTemplate, [ModuleIdent, FormIdent, FormAncestorName]));
  end;
end;

function TCWSFMXFormCreator.NewIntfSource(const ModuleIdent, FormIdent,
  AncestorIdent: string): IOTAFile;
begin
  Result := nil;
end;

procedure TCWSFMXFormCreator.FormCreated(const FormEditor: IOTAFormEditor);
begin
end;

{ TCWSFMXProjectCreator }

function TCWSFMXProjectCreator.GetCreatorType: string;
begin
  Result := sApplication;
end;

function TCWSFMXProjectCreator.GetExisting: Boolean;
begin
  Result := False;
end;

function TCWSFMXProjectCreator.GetFileSystem: string;
begin
  Result := '';
end;

function TCWSFMXProjectCreator.GetOwner: IOTAModule;
var
  ModuleServices: IOTAModuleServices;
begin
  Result := nil;
  if Supports(BorlandIDEServices, IOTAModuleServices, ModuleServices) then
    Result := ModuleServices.MainProjectGroup;
end;

function TCWSFMXProjectCreator.GetUnnamed: Boolean;
begin
  Result := True;
end;

function TCWSFMXProjectCreator.GetFileName: string;
begin
  Result := '';
end;

function TCWSFMXProjectCreator.GetOptionFileName: string;
begin
  Result := '';
end;

function TCWSFMXProjectCreator.GetShowSource: Boolean;
begin
  Result := False;
end;

procedure TCWSFMXProjectCreator.NewDefaultModule;
begin
end;

function TCWSFMXProjectCreator.NewOptionSource(const ProjectName: string): IOTAFile;
begin
  Result := nil;
end;

procedure TCWSFMXProjectCreator.NewProjectResource(const Project: IOTAProject);
begin
end;

function TCWSFMXProjectCreator.NewProjectSource(const ProjectName: string): IOTAFile;
begin
  Result := TCWSFMXSourceFile.Create(Format(ProjectSourceTemplate, [ProjectName]));
end;

/// <summary>Marks the project as FireMonkey (dproj: FrameworkType=FMX). Without it the
/// IDE asks whether to enable FireMonkey when the first FMX unit is added.</summary>
procedure AssignFMXFramework(const Project: IOTAProject);
var
  Configurations: IOTAProjectOptionsConfigurations;
begin
  if (Project = nil) or SameText(Project.FrameworkType, sFrameworkTypeFMX) then
    Exit;
  if Supports(Project.ProjectOptions, IOTAProjectOptionsConfigurations, Configurations) and
    (Configurations.BaseConfiguration <> nil) then
    Configurations.BaseConfiguration.Value[FrameworkTypeOption] := sFrameworkTypeFMX;
end;

procedure TCWSFMXProjectCreator.NewDefaultProjectModule(const Project: IOTAProject);
begin
  // Intentionally empty. The main form is created by TCWSFMXProjectWizard.Execute
  // after the IDE has finished constructing the project; creating it here (while
  // the project is still being built) let the FMX designer open too early.
end;

function TCWSFMXProjectCreator.GetProjectPersonality: string;
begin
  Result := sDelphiPersonality;
end;

function TCWSFMXProjectCreator.GetFrameworkType: string;
begin
  Result := sFrameworkTypeFMX;
end;

function TCWSFMXProjectCreator.GetPlatforms: TArray<string>;
begin
  Result := SupportedPlatforms;
end;

function TCWSFMXProjectCreator.GetPreferredPlatform: string;
begin
  Result := cWin32Platform;
end;

procedure TCWSFMXProjectCreator.SetInitialOptions(const NewProject: IOTAProject);
begin
  AssignFMXFramework(NewProject);
end;

function TCWSFMXProjectCreator.GetSupportedPlatforms: TArray<string>;
begin
  Result := SupportedPlatforms;
end;

{ TCWSFMXRepositoryWizard }

function TCWSFMXRepositoryWizard.GetState: TWizardState;
begin
  Result := [wsEnabled];
end;

function TCWSFMXRepositoryWizard.GetAuthor: string;
begin
  Result := 'CWStudio';
end;

function TCWSFMXRepositoryWizard.GetPage: string;
begin
  Result := GalleryCategoryName;
end;

function TCWSFMXRepositoryWizard.GetGlyph: THandle;
begin
  // Shared icon from this package's resources; 0 falls back to the IDE icon.
  Result := LoadImage(HInstance, PChar(GetIconResourceName), IMAGE_ICON, 0, 0,
    LR_DEFAULTSIZE or LR_SHARED);
end;

function TCWSFMXFormWizard.GetIconResourceName: string;
begin
  Result := 'CWSFMX_FORM_WIZARD';
end;

function TCWSFMXProjectWizard.GetIconResourceName: string;
begin
  Result := 'CWSFMX_PROJECT_WIZARD';
end;

function TCWSFMXRepositoryWizard.GetDesigner: string;
begin
  Result := dFMX;
end;

function TCWSFMXRepositoryWizard.GetGalleryCategory: IOTAGalleryCategory;
begin
  Result := GalleryCategory;
end;

function TCWSFMXRepositoryWizard.GetPersonality: string;
begin
  Result := sDelphiPersonality;
end;

function TCWSFMXRepositoryWizard.GetFrameworkTypes: TArray<string>;
begin
  Result := [sFrameworkTypeFMX];
end;

function TCWSFMXRepositoryWizard.GetPlatforms: TArray<string>;
begin
  Result := SupportedPlatforms;
end;

{ TCWSFMXFormWizard }

function TCWSFMXFormWizard.GetIDString: string;
begin
  Result := 'CWStudio.FMX.WinUI.FormWizard';
end;

function TCWSFMXFormWizard.GetName: string;
begin
  Result := 'WinUI 3 FMX Form';
end;

function TCWSFMXFormWizard.GetComment: string;
begin
  Result := 'FMX form with a WinUI 3 style title bar (TCWSFMXFormWinUI descendant).';
end;

function TCWSFMXFormWizard.IsVisible(Project: IOTAProject): Boolean;
begin
  // Like the IDE's own form items: a form needs an open FMX project to be added
  // to, so without a project (gallery listing projects) the item is hidden.
  Result := (Project <> nil) and SameText(Project.FrameworkType, sFrameworkTypeFMX);
end;

procedure TCWSFMXFormWizard.Execute;
var
  ModuleServices: IOTAModuleServices;
begin
  if Supports(BorlandIDEServices, IOTAModuleServices, ModuleServices) then
    ModuleServices.CreateModule(TCWSFMXFormCreator.Create(nil, False));
end;

{ TCWSFMXDialogWizard }

function TCWSFMXDialogWizard.GetIDString: string;
begin
  Result := 'CWStudio.FMX.WinUI.DialogWizard';
end;

function TCWSFMXDialogWizard.GetName: string;
begin
  Result := 'WinUI 3 FMX Dialog';
end;

function TCWSFMXDialogWizard.GetComment: string;
begin
  Result := 'WinUI 3 ContentDialog designed as a form (TCWSFMXDialogForm descendant).';
end;

procedure TCWSFMXDialogWizard.Execute;
var
  ModuleServices: IOTAModuleServices;
begin
  if Supports(BorlandIDEServices, IOTAModuleServices, ModuleServices) then
    ModuleServices.CreateModule(TCWSFMXFormCreator.Create(nil, False, fkDialog));
end;

{ TCWSFMXPageWizard }

function TCWSFMXPageWizard.GetIDString: string;
begin
  Result := 'CWStudio.FMX.WinUI.PageWizard';
end;

function TCWSFMXPageWizard.GetName: string;
begin
  Result := 'WinUI 3 FMX Page';
end;

function TCWSFMXPageWizard.GetComment: string;
begin
  Result := 'WinUI 3 page designed as a form, shown by TCWSFMXFrame (TCWSFMXPage descendant).';
end;

{ Removes "Application.CreateForm(TName, Name);" from the source of the
  active project. The IDE adds that line when it adds a form to a project
  (with "Auto create forms" on); a page is created by TCWSFMXFrame instead.
  The editor buffer holds UTF-8, so the positions are byte offsets. }
function RemoveAutoCreate(const AFormIdent: string): Boolean;
var
  Project: IOTAProject;
  Editor: IOTASourceEditor;
  Reader: IOTAEditReader;
  Writer: IOTAEditWriter;
  Buffer: TBytes;
  Chunk: array[0..16383] of AnsiChar;
  Read, Pos, I: Integer;
  Text, Line: string;
  Bytes: TBytes;
  StartByte, EndByte, LineStart, LineEnd: Integer;
begin
  Result := False;
  if AFormIdent = '' then
    Exit;
  Project := GetActiveProject;
  if Project = nil then
    Exit;
  Editor := nil;
  for I := 0 to Project.GetModuleFileCount - 1 do
    if Supports(Project.GetModuleFileEditor(I), IOTASourceEditor, Editor) and
      SameText(ExtractFileExt(Editor.FileName), '.dpr') then
      Break
    else
      Editor := nil;
  if Editor = nil then
    Exit;
  // Whole buffer as UTF-8 bytes.
  Buffer := nil;
  Reader := Editor.CreateReader;
  Pos := 0;
  repeat
    Read := Reader.GetText(Pos, @Chunk[0], Length(Chunk));
    if Read > 0 then
    begin
      SetLength(Buffer, Length(Buffer) + Read);
      Move(Chunk[0], Buffer[Length(Buffer) - Read], Read);
      Inc(Pos, Read);
    end;
  until Read < Length(Chunk);
  Reader := nil;
  Text := TEncoding.UTF8.GetString(Buffer);
  Line := Format('Application.CreateForm(T%0:s, %0:s);', [AFormIdent]);
  I := Text.IndexOf(Line, 0); // 0 based
  if I < 0 then
    Exit;
  // The whole line: from the line start to the start of the next line.
  LineStart := I;
  while (LineStart > 0) and not CharInSet(Text.Chars[LineStart - 1], [#10, #13]) do
    Dec(LineStart);
  LineEnd := I + Length(Line);
  while (LineEnd < Text.Length) and CharInSet(Text.Chars[LineEnd], [' ', #9]) do
    Inc(LineEnd);
  if (LineEnd < Text.Length) and (Text.Chars[LineEnd] = #13) then
    Inc(LineEnd);
  if (LineEnd < Text.Length) and (Text.Chars[LineEnd] = #10) then
    Inc(LineEnd);
  Bytes := TEncoding.UTF8.GetBytes(Text.Substring(0, LineStart));
  StartByte := Length(Bytes);
  Bytes := TEncoding.UTF8.GetBytes(Text.Substring(0, LineEnd));
  EndByte := Length(Bytes);
  Writer := Editor.CreateUndoableWriter;
  Writer.CopyTo(StartByte);
  Writer.DeleteTo(EndByte);
  Writer := nil;
  Result := True;
end;

procedure TCWSFMXPageWizard.Execute;
var
  ModuleServices: IOTAModuleServices;
  Creator: TCWSFMXFormCreator;
  CreatorRef: IOTAModuleCreator;
  FormIdent: string;
begin
  if not Supports(BorlandIDEServices, IOTAModuleServices, ModuleServices) then
    Exit;
  Creator := TCWSFMXFormCreator.Create(nil, False, fkPage);
  CreatorRef := Creator; // keeps the object alive while its name is read
  ModuleServices.CreateModule(CreatorRef);
  FormIdent := Creator.FormIdent;
  CreatorRef := nil;
  // The frame creates the page: take it out of the auto-create list. The
  // IDE may add the line only after CreateModule returned: try again once
  // the message queue has run.
  try
    if not RemoveAutoCreate(FormIdent) then
      TThread.ForceQueue(nil,
        procedure
        begin
          try
            RemoveAutoCreate(FormIdent);
          except
            // Never break the IDE: the page then stays auto-created, which works too.
          end;
        end);
  except
  end;
end;

{ TCWSFMXProjectWizard }

function TCWSFMXProjectWizard.GetIDString: string;
begin
  Result := 'CWStudio.FMX.WinUI.ProjectWizard';
end;

function TCWSFMXProjectWizard.GetName: string;
begin
  Result := 'WinUI 3 FMX Application';
end;

function TCWSFMXProjectWizard.GetComment: string;
begin
  Result := 'FMX application whose main form has a WinUI 3 style title bar (TCWSFMXFormWinUI).';
end;

procedure TCWSFMXProjectWizard.Execute;
var
  ModuleServices: IOTAModuleServices;
  Project: IOTAProject;
begin
  if not Supports(BorlandIDEServices, IOTAModuleServices, ModuleServices) then
    Exit;
  if not Supports(ModuleServices.CreateModule(TCWSFMXProjectCreator.Create),
    IOTAProject, Project) then
    Exit;
  AssignFMXFramework(Project);
  ModuleServices.CreateModule(TCWSFMXFormCreator.Create(Project, True));
end;

{ Registration }

procedure FindOrCreateGalleryCategory;
var
  Manager: IOTAGalleryCategoryManager;
  Parent: IOTAGalleryCategory;
begin
  GalleryCategory := nil;
  if not Supports(BorlandIDEServices, IOTAGalleryCategoryManager, Manager) then
    Exit;
  GalleryCategory := Manager.FindCategory(GalleryCategoryID);
  if GalleryCategory <> nil then
    Exit;
  Parent := Manager.FindCategory(sCategoryDelphiNew);
  if Parent <> nil then
    GalleryCategory := Manager.AddCategory(Parent, GalleryCategoryID, GalleryCategoryName)
  else
    GalleryCategory := Manager.AddCategory(GalleryCategoryID, GalleryCategoryName);
end;

procedure RegisterWizards;
begin
  // A failure here must never prevent the components from being installed.
  try
    FindOrCreateGalleryCategory;
  except
    GalleryCategory := nil;
  end;
  RegisterPackageWizard(TCWSFMXProjectWizard.Create);
  RegisterPackageWizard(TCWSFMXFormWizard.Create);
  RegisterPackageWizard(TCWSFMXDialogWizard.Create);
  RegisterPackageWizard(TCWSFMXPageWizard.Create);
end;

initialization

// The category is shared with other CWStudio items (VCL templates), so it is
// never deleted here; only the reference is released.
finalization
  GalleryCategory := nil;

end.
