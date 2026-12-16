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

unit CWSFMX.WinUI.DesignTheme;

{ Colors and theming of the design-time windows (VCL forms inside the IDE).

  The IDE themes its own forms through IOTAIDEThemingServices: a form class
  registered with RegisterFormClass gets the VCL style hooks of the IDE theme
  (edits, scroll bars, tree views), and ApplyTheme sets the colors of the
  controls without hooks (labels, panels). Everything the editors paint
  themselves takes its colors from TDesignColors, read from the style of the
  IDE at paint time, so a light, dark or mountain mist IDE looks right.

  TDesignThemeNotifier calls back when the user switches the IDE theme while
  an editor is open. }

interface

uses
  Winapi.Windows, System.Classes, System.UITypes, Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.Themes, ToolsAPI;

type
  /// <summary>Colors of the design-time windows, from the IDE theme.</summary>
  TDesignColors = record
    /// <summary>Background of lists, grids and edits.</summary>
    Window: TColor;
    Text: TColor;
    /// <summary>Background of the window around the lists (tool bar, header).</summary>
    Panel: TColor;
    PanelText: TColor;
    /// <summary>Secondary text: hints, read-only values, captions of groups.</summary>
    SubtleText: TColor;
    /// <summary>Thin lines between rows and around panes.</summary>
    Line: TColor;
    /// <summary>Background of a row or button under the pointer.</summary>
    Hover: TColor;
    /// <summary>Selected row while the list has the focus.</summary>
    Selected: TColor;
    SelectedText: TColor;
    /// <summary>Selected row of a list without the focus.</summary>
    SelectedInactive: TColor;
    /// <summary>The accent of the theme (focus mark, check boxes).</summary>
    Accent: TColor;
    Dark: Boolean;
  end;

  /// <summary>Calls OnChanged after the IDE theme changed.</summary>
  TDesignThemeNotifier = class(TNotifierObject, IOTANotifier, INTAIDEThemingServicesNotifier)
  private
    FOnChanged: TNotifyEvent;
    FIndex: Integer;
    FSender: TObject;
  protected
    procedure ChangingTheme;
    procedure ChangedTheme;
  public
    /// <summary>Registers a notifier that calls AOnChanged(ASender); the result is
    /// the handle for UnregisterThemeNotifier.</summary>
    class function Register(const ASender: TObject; const AOnChanged: TNotifyEvent): Integer;
  end;

/// <summary>Style of the IDE (StyleServices of the theming service, or the system look).</summary>
function DesignStyle: TCustomStyleServices;
function DesignColors: TDesignColors;
/// <summary>Registers the form class with the IDE theming (once per class) so the
/// VCL style hooks of the IDE theme apply; call before the form is created.</summary>
procedure RegisterThemedForm(const AClass: TCustomFormClass);
/// <summary>Applies the IDE theme to a form and all its controls.</summary>
procedure ApplyDesignTheme(const AForm: TCustomForm);
procedure UnregisterThemeNotifier(const AIndex: Integer);
/// <summary>Mix of two colors: AAmount 0 = A, 1 = B.</summary>
function BlendColor(const A, B: TColor; const AAmount: Single): TColor;
/// <summary>Font of the icons drawn by the editors (Segoe Fluent Icons or MDL2).</summary>
function DesignIconFont: string;

implementation

uses
  System.SysUtils, System.Generics.Collections, Winapi.Dwmapi;

var
  RegisteredClasses: TList<TClass>;

function ThemingServices(out AServices: IOTAIDEThemingServices): Boolean;
begin
  Result := Supports(BorlandIDEServices, IOTAIDEThemingServices, AServices);
end;

function DesignStyle: TCustomStyleServices;
var
  Services: IOTAIDEThemingServices;
begin
  Result := nil;
  if ThemingServices(Services) and Services.IDEThemingEnabled then
    Result := Services.StyleServices;
  if Result = nil then
    Result := StyleServices;
end;

function BlendColor(const A, B: TColor; const AAmount: Single): TColor;
var
  CA, CB: TColorRef;
  T: Single;
begin
  CA := ColorToRGB(A);
  CB := ColorToRGB(B);
  T := AAmount;
  if T < 0 then
    T := 0
  else if T > 1 then
    T := 1;
  Result := RGB(
    Round(GetRValue(CA) + (GetRValue(CB) - GetRValue(CA)) * T),
    Round(GetGValue(CA) + (GetGValue(CB) - GetGValue(CA)) * T),
    Round(GetBValue(CA) + (GetBValue(CB) - GetBValue(CA)) * T));
end;

function Luma(const AColor: TColor): Integer;
var
  C: TColorRef;
begin
  C := ColorToRGB(AColor);
  Result := (GetRValue(C) * 299 + GetGValue(C) * 587 + GetBValue(C) * 114) div 1000;
end;

function DesignColors: TDesignColors;
var
  Style: TCustomStyleServices;
begin
  Style := DesignStyle;
  Result.Window := Style.GetSystemColor(clWindow);
  Result.Text := Style.GetSystemColor(clWindowText);
  Result.Panel := Style.GetSystemColor(clBtnFace);
  Result.PanelText := Style.GetSystemColor(clBtnText);
  Result.Dark := Luma(Result.Window) < 128;
  Result.SubtleText := BlendColor(Result.Text, Result.Window, 0.45);
  Result.Line := BlendColor(Result.Window, Result.Text, 0.14);
  Result.Hover := BlendColor(Result.Window, Result.Text, 0.07);
  Result.Accent := Style.GetSystemColor(clHighlight);
  Result.Selected := Result.Accent;
  Result.SelectedText := Style.GetSystemColor(clHighlightText);
  Result.SelectedInactive := BlendColor(Result.Window, Result.Text, 0.13);
end;

procedure RegisterThemedForm(const AClass: TCustomFormClass);
var
  Services: IOTAIDEThemingServices;
begin
  if RegisteredClasses = nil then
    RegisteredClasses := TList<TClass>.Create;
  if RegisteredClasses.Contains(AClass) then
    Exit;
  RegisteredClasses.Add(AClass);
  if ThemingServices(Services) then
    Services.RegisterFormClass(AClass);
end;

procedure ApplyDesignTheme(const AForm: TCustomForm);
const
  DWMWA_USE_IMMERSIVE_DARK_MODE = 20;
var
  Services: IOTAIDEThemingServices;
  Dark: BOOL;
begin
  if ThemingServices(Services) then
  begin
    { As the editors of the IDE do: register (again) and apply. }
    Services.RegisterFormClass(TCustomFormClass(AForm.ClassType));
    if Services.IDEThemingEnabled then
      Services.ApplyTheme(AForm);
  end;
  { A dark title bar with a dark theme (Windows 10 2004 and later). }
  Dark := DesignColors.Dark;
  DwmSetWindowAttribute(AForm.Handle, DWMWA_USE_IMMERSIVE_DARK_MODE, @Dark, SizeOf(Dark));
end;

procedure UnregisterThemeNotifier(const AIndex: Integer);
var
  Services: IOTAIDEThemingServices;
begin
  if (AIndex >= 0) and ThemingServices(Services) then
    Services.RemoveNotifier(AIndex);
end;

function DesignIconFont: string;
begin
  if Screen.Fonts.IndexOf('Segoe Fluent Icons') >= 0 then
    Result := 'Segoe Fluent Icons'
  else
    Result := 'Segoe MDL2 Assets';
end;

{ TDesignThemeNotifier }

class function TDesignThemeNotifier.Register(const ASender: TObject;
  const AOnChanged: TNotifyEvent): Integer;
var
  Services: IOTAIDEThemingServices;
  Notifier: TDesignThemeNotifier;
begin
  Result := -1;
  if not ThemingServices(Services) then
    Exit;
  Notifier := TDesignThemeNotifier.Create;
  Notifier.FSender := ASender;
  Notifier.FOnChanged := AOnChanged;
  Result := Services.AddNotifier(Notifier);
  Notifier.FIndex := Result;
end;

procedure TDesignThemeNotifier.ChangingTheme;
begin
end;

procedure TDesignThemeNotifier.ChangedTheme;
begin
  if Assigned(FOnChanged) then
    FOnChanged(FSender);
end;

initialization

finalization
  RegisteredClasses.Free;

end.
