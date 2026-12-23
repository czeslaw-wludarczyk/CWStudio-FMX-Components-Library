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

unit CWSFMX.WinUI.Reg;

{ Design-time registration. RegisterCustomModule makes the Object Inspector
  show the published properties of TCWSFMXFormWinUI (TitleBar, Theme, ...) and
  TCWSFMXDialogForm (Title, button texts, ...) for forms that inherit from them. RegisterWizards adds the WinUI 3 FMX Application
  and Form wizards to File > New > Other > CWStudio. The initialization
  section puts the logo and the version (CWSFMX.WinUI.Version) on the IDE
  splash screen and in the Help > About box, like the CWStudio VCL library.

  The controls use the palette pages of the CWStudio VCL library
  (CWStudio_Buttons, CWStudio_ScrollBoxes, ...). FMX controls descend from
  FMX.Controls.TControl, so the IDE shows them only on FMX forms, next to the
  VCL ones that show only on VCL forms. Icons: Res\CWSFMX.WinUI.Palette.rc. }

interface

procedure Register;

implementation

{$R 'Res\CWSFMX.WinUI.Palette.dcr'}
{$R 'Res\CWSFMX.WinUI.Splash.res'}

uses
  System.Classes, System.SysUtils, Vcl.Graphics, FMX.Menus, DesignIntf, DesignEditors, ToolsAPI, FMX.Controls,
  CWSFMX.WinUI.Form, CWSFMX.WinUI.TitleBar, CWSFMX.WinUI.ScrollBox, CWSFMX.WinUI.NavigationView, CWSFMX.WinUI.ContentDialog, CWSFMX.WinUI.DialogForm,
  CWSFMX.WinUI.Button, CWSFMX.WinUI.DropDownButton, CWSFMX.WinUI.CheckBox,
  CWSFMX.WinUI.ToggleSwitch, CWSFMX.WinUI.Slider, CWSFMX.WinUI.RadioButton, CWSFMX.WinUI.Progress, CWSFMX.WinUI.ProgressGauge, CWSFMX.WinUI.SectionProgress, CWSFMX.WinUI.TrendLabel, CWSFMX.WinUI.TextBlock,
  CWSFMX.WinUI.ToggleButton, CWSFMX.WinUI.HyperlinkButton, CWSFMX.WinUI.SplitButton, CWSFMX.WinUI.InfoBar, CWSFMX.WinUI.Panel, CWSFMX.WinUI.AcrylicPanel, CWSFMX.WinUI.RatingControl, CWSFMX.WinUI.RailButton, CWSFMX.WinUI.NumberBox, CWSFMX.WinUI.RepeatButton, CWSFMX.WinUI.AutoSuggestBox, CWSFMX.WinUI.ToolTip, CWSFMX.WinUI.SettingsCard, CWSFMX.WinUI.TextBox, CWSFMX.WinUI.PasswordBox, CWSFMX.WinUI.Memo,
  CWSFMX.WinUI.ComboBox, CWSFMX.WinUI.CalendarView, CWSFMX.WinUI.CalendarDatePicker, CWSFMX.WinUI.TimePicker, CWSFMX.WinUI.DatePicker, CWSFMX.WinUI.PopupMenu,
  CWSFMX.WinUI.TableView, CWSFMX.WinUI.DBTableView, CWSFMX.WinUI.ListView, CWSFMX.WinUI.Icon, CWSFMX.WinUI.SystemMenu,
  CWSFMX.WinUI.FormWizard, CWSFMX.WinUI.Frame, CWSFMX.WinUI.FrameDesign,
  CWSFMX.WinUI.NavigationViewEditor, CWSFMX.WinUI.PopupMenuEditor, CWSFMX.WinUI.GlyphPicker,
  CWSFMX.WinUI.TableViewEditor, CWSFMX.WinUI.SplitButtonEditor, CWSFMX.WinUI.SectionProgressEditor, CWSFMX.WinUI.ListViewEditor, CWSFMX.WinUI.GridFlyout, CWSFMX.WinUI.Version,
  CWSFMX.WinUI.InfoBadge, CWSFMX.WinUI.MenuBar, CWSFMX.WinUI.CommandBar, CWSFMX.WinUI.ColorPicker,
  CWSFMX.WinUI.PersonPicture, CWSFMX.WinUI.Expander, CWSFMX.WinUI.TrayIcon, CWSFMX.WinUI.StackPanel, CWSFMX.WinUI.AppVersion;

const
  { Same page names as CWStudio_Reg.pas of the VCL library. }
  PageButtons = 'CWStudio_Buttons';
  PagePanels = 'CWStudio_Panels';
  PageEdits = 'CWStudio_Edits';
  PageProgress = 'CWStudio_ProgressBars';
  { No such page in the VCL library. }
  PageDateTime = 'CWStudio_DateTime';
  PageScrollBoxes = 'CWStudio_ScrollBoxes';
  PageMenus = 'CWStudio_Menus';
  PageForms = 'CWStudio_Forms';
  PageGrids = 'CWStudio_Grids';
  PageLabels = 'CWStudio_Labels';
  PageListBoxes = 'CWStudio_ListBoxes';
  PageShapes = 'CWStudio_Shapes';

procedure Register;
begin
  RegisterCustomModule(TCWSFMXFormWinUI, TCustomModule);
  RegisterCustomModule(TCWSFMXDialogForm, TCustomModule);
  RegisterCustomModule(TCWSFMXPage, TCustomModule);
  RegisterComponents(PageButtons, [TCWSFMXButton, TCWSFMXRepeatButton, TCWSFMXDropDownButton, TCWSFMXToggleButton,
    TCWSFMXHyperlinkButton, TCWSFMXSplitButton, TCWSFMXToggleSplitButton, TCWSFMXCheckBox,
    TCWSFMXToggleSwitch, TCWSFMXSlider, TCWSFMXRadioButton, TCWSFMXRadioButtons,
    TCWSFMXRatingControl, TCWSFMXRailButton]);
  RegisterComponents(PageProgress, [TCWSFMXProgressBar, TCWSFMXProgressRing, TCWSFMXProgressGauge,
    TCWSFMXSectionProgress]);
  { Sections editor: double click, "Edit Sections..." and the "..." button of Sections. }
  RegisterComponentEditor(TCWSFMXSectionProgress, TCWSFMXSectionProgressEditor);
  RegisterPropertyEditor(TypeInfo(TCWSFMXProgressSections), TCWSFMXSectionProgress, 'Sections',
    TCWSFMXProgressSectionsProperty);
  { Grid items editor: "Edit Grid Items..." and the "..." button of GridItems. }
  RegisterComponentEditor(TCWSFMXSplitButton, TCWSFMXSplitButtonEditor);
  RegisterPropertyEditor(TypeInfo(TCWSFMXGridItems), TCWSFMXSplitButton, 'GridItems',
    TCWSFMXGridItemsProperty);
  RegisterComponents(PageEdits, [TCWSFMXTextBox, TCWSFMXPasswordBox, TCWSFMXNumberBox, TCWSFMXAutoSuggestBox, TCWSFMXMemo, TCWSFMXComboBox,
    TCWSFMXColorPicker]);
  RegisterComponents(PageDateTime, [TCWSFMXCalendarView, TCWSFMXCalendarDatePicker, TCWSFMXDatePicker,
    TCWSFMXTimePicker]);
  RegisterComponents(PageScrollBoxes, [TCWSFMXScrollBox]);
  RegisterComponents(PageLabels, [TCWSFMXTextBlock, TCWSFMXTrendLabel, TCWSFMXInfoBadge]);
  RegisterComponents(PagePanels, [TCWSFMXPanel, TCWSFMXAcrylicPanel, TCWSFMXStackPanel, TCWSFMXExpander, TCWSFMXSettingsExpander,
    TCWSFMXSettingsCard, TCWSFMXInfoBar]);
  RegisterComponents(PageGrids, [TCWSFMXTableView, TCWSFMXDBTableView]);
  RegisterComponents(PageListBoxes, [TCWSFMXListView]);
  RegisterComponents(PageShapes, [TCWSFMXPersonPicture]);
  RegisterComponentEditor(TCWSFMXListView, TCWSFMXListViewEditor);
  RegisterPropertyEditor(TypeInfo(TCWSFMXListTemplate), TCWSFMXListView, 'ItemTemplate',
    TCWSFMXListTemplateProperty);
  RegisterPropertyEditor(TypeInfo(TCWSFMXListElements), TCWSFMXListTemplate, 'Elements',
    TCWSFMXListElementsProperty);
  { Columns editor (CWSFMX.WinUI.ItemsEditor): double click / "Edit Columns..."
    and the "..." button of Columns and of the Buttons of a column. }
  RegisterComponentEditor(TCWSFMXCustomTableView, TCWSFMXTableViewEditor);
  RegisterPropertyEditor(TypeInfo(TCWSFMXTableColumns), TCWSFMXCustomTableView, 'Columns',
    TCWSFMXTableCollectionProperty);
  RegisterPropertyEditor(TypeInfo(TCWSFMXTableCellButtons), TCWSFMXTableColumn, 'Buttons',
    TCWSFMXTableCollectionProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSFMXDBTableColumn, 'FieldName', TCWSFMXTableFieldNameProperty);
  RegisterComponents(PageMenus, [TCWSFMXNavigationView, TCWSFMXFrame, TCWSFMXPopupMenu, TCWSFMXMenuBar,
    TCWSFMXCommandBar]);
  { Frame: the page classes of the project in PageClass and SettingsPageClass. }
  RegisterPropertyEditor(TypeInfo(string), TCWSFMXNavItem, 'PageClass', TCWSFMXPageClassProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSFMXFrame, 'SettingsPageClass', TCWSFMXPageClassProperty);
  { Items editor (CWSFMX.WinUI.ItemsEditor): the menu and its items in the Structure view. }
  RegisterComponentEditor(TCWSFMXPopupMenu, TCWSFMXPopupMenuEditor);
  RegisterComponentEditor(TCWSFMXMenuItem, TCWSFMXPopupMenuEditor);
  { Non-visual: GroupDescendentsWith keeps it off the palette of VCL forms. }
  GroupDescendentsWith(TCWSFMXContentDialog, FMX.Controls.TControl);
  GroupDescendentsWith(TCWSFMXToolTip, FMX.Controls.TControl);
  GroupDescendentsWith(TCWSFMXTrayIcon, FMX.Controls.TControl);
  GroupDescendentsWith(TCWSFMXAppVersion, FMX.Controls.TControl);
  RegisterComponents(PageForms, [TCWSFMXContentDialog, TCWSFMXTitleBar, TCWSFMXToolTip, TCWSFMXTrayIcon,
    TCWSFMXAppVersion]);
  { Items editor: double click / "Edit Items..." and the "..." button of
    MenuItems, FooterMenuItems and the Items of every item. }
  RegisterComponentEditor(TCWSFMXNavigationView, TCWSFMXNavigationViewEditor);
  { Every Icon (TCWSFMXIcon): the icon picker (glyph of any font, SVG path,
    picture of the image list) and, inside it, the glyph picker and the font list. }
  RegisterPropertyEditor(TypeInfo(TCWSFMXIcon), nil, '', TCWSFMXIconProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSFMXIcon, 'Glyph', TCWSFMXGlyphProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSFMXIcon, 'AccentGlyph', TCWSFMXGlyphProperty);
  RegisterPropertyEditor(TypeInfo(string), TCWSFMXIcon, 'FontFamily', TCWSFMXGlyphFontProperty);
  { TextBlock FontFamily: the same list of installed fonts (empty = Segoe UI
    Variable with the WinUI optical size). }
  RegisterPropertyEditor(TypeInfo(string), TCWSFMXTextBlock, 'FontFamily', TCWSFMXGlyphFontProperty);
  { The names from before Icon still load old forms, but are not shown. }
  UnlistPublishedProperty(TCWSFMXButton, 'Glyph');
  UnlistPublishedProperty(TCWSFMXButton, 'GlyphFontFamily');
  UnlistPublishedProperty(TCWSFMXButton, 'IconPath');
  { A hyperlink always paints with the subtle backgrounds. }
  UnlistPublishedProperty(TCWSFMXHyperlinkButton, 'ButtonStyle');
  UnlistPublishedProperty(TCWSFMXSplitButton, 'ButtonStyle');
  UnlistPublishedProperty(TCWSFMXToggleSplitButton, 'ButtonStyle');
  UnlistPublishedProperty(TCWSFMXMenuItem, 'Glyph');
  UnlistPublishedProperty(TCWSFMXMenuItem, 'GlyphFontFamily');
  UnlistPublishedProperty(TCWSFMXNavItem, 'Glyph');
  UnlistPublishedProperty(TCWSFMXNavItem, 'GlyphFontFamily');
  UnlistPublishedProperty(TCWSFMXSystemMenuItem, 'Glyph');
  UnlistPublishedProperty(TCWSFMXTitleBarButtonItem, 'Glyph');
  UnlistPublishedProperty(TCWSFMXTitleBarButtonItem, 'FontFamily');
  RegisterPropertyEditor(TypeInfo(TCWSFMXNavItems), nil, '', TCWSFMXNavItemsProperty);
  RegisterWizards;
end;

{ IDE splash screen and Help > About box }

const
  SplashResName = 'CWSFMX_SPLASH';

var
  AboutBoxIndex: Integer = -1;
  { The About box keeps the handle, so the bitmap lives until finalization. }
  AboutBitmap: Vcl.Graphics.TBitmap = nil;

function LoadSplashBitmap: Vcl.Graphics.TBitmap;
begin
  Result := Vcl.Graphics.TBitmap.Create;
  try
    Result.LoadFromResourceName(HInstance, SplashResName);
  except
    Result.Free;
    raise;
  end;
end;

procedure RegisterSplashScreen;
var
  Bmp: Vcl.Graphics.TBitmap;
begin
  { Assigned only while the IDE starts; a package installed later skips it. }
  if not Assigned(SplashScreenServices) then
    Exit;
  Bmp := LoadSplashBitmap;
  try
    SplashScreenServices.AddPluginBitmap(CWSFMXCaption, Bmp.Handle, False, CWSFMXVersionLabel);
  finally
    Bmp.Free;
  end;
end;

procedure RegisterAboutBox;
var
  AboutServices: IOTAAboutBoxServices;
begin
  if not Supports(BorlandIDEServices, IOTAAboutBoxServices, AboutServices) then
    Exit;
  AboutBitmap := LoadSplashBitmap;
  AboutBoxIndex := AboutServices.AddPluginInfo(CWSFMXCaption,
    'CWStudio FMX Components Library ' + CWSFMXVersionFull + sLineBreak +
    'Modern Windows 11 / WinUI 3 style FireMonkey components for Delphi.' + sLineBreak +
    CWSFMXCopyright, AboutBitmap.Handle, False, CWSFMXVersionLabel);
end;

procedure UnregisterAboutBox;
var
  AboutServices: IOTAAboutBoxServices;
begin
  if (AboutBoxIndex <> -1) and Supports(BorlandIDEServices, IOTAAboutBoxServices, AboutServices) then
    AboutServices.RemovePluginInfo(AboutBoxIndex);
  AboutBoxIndex := -1;
  FreeAndNil(AboutBitmap);
end;

initialization
  RegisterSplashScreen;
  RegisterAboutBox;

finalization
  UnregisterAboutBox;

end.
