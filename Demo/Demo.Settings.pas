unit Demo.Settings;

{ Settings of the demo kept between runs: the theme and the application accent
  color, in GetHomePath\CWStudio\WinUI3Demo\Settings.ini (TPath.GetHomePath).

    [Appearance]
    Theme=System | Light | Dark
    AccentColor=System | $AARRGGBB

  Command line switches (-light, -dark) still win over the file. }

interface

uses
  System.UITypes, CWSFMX.WinUI.Theme;

const
  { Accent color presets offered by the demo (Windows 11 accent colors). }
  AccentPresetCount = 6;
  AccentPresetNames: array[0..AccentPresetCount - 1] of string =
    ('Blue', 'Red', 'Green', 'Orange', 'Purple', 'Teal');
  AccentPresetColors: array[0..AccentPresetCount - 1] of TAlphaColor =
    ($FF0067C0, $FFC42B1C, $FF107C10, $FFF7630C, $FF8764B8, $FF038387);

/// <summary>Full path of Settings.ini.</summary>
function DemoSettingsFileName: string;
/// <summary>Reads the file; the defaults (System theme, System accent) when it
/// does not exist.</summary>
procedure LoadDemoSettings(out ATheme: TCWSFMXTheme; out AAccent: TAlphaColor);
procedure SaveDemoSettings(const ATheme: TCWSFMXTheme; const AAccent: TAlphaColor);

implementation

uses
  System.SysUtils, System.IniFiles, System.IOUtils;

const
  SectionName = 'Appearance';
  ThemeNames: array[TCWSFMXTheme] of string = ('System', 'Light', 'Dark');

function DemoSettingsFileName: string;
begin
  Result := TPath.Combine(TPath.GetHomePath, 'CWStudio\WinUI3Demo\Settings.ini');
end;

procedure LoadDemoSettings(out ATheme: TCWSFMXTheme; out AAccent: TAlphaColor);
var
  Ini: TMemIniFile;
  T: TCWSFMXTheme;
  Text: string;
  Value: Int64;
begin
  ATheme := wtSystem;
  AAccent := TAlphaColorRec.Null;
  if not TFile.Exists(DemoSettingsFileName) then
    Exit;
  Ini := TMemIniFile.Create(DemoSettingsFileName);
  try
    Text := Ini.ReadString(SectionName, 'Theme', 'System');
    for T := Low(TCWSFMXTheme) to High(TCWSFMXTheme) do
      if SameText(Text, ThemeNames[T]) then
        ATheme := T;
    Text := Ini.ReadString(SectionName, 'AccentColor', 'System');
    if (Text <> '') and not SameText(Text, 'System') and TryStrToInt64(Text, Value) then
      AAccent := TAlphaColor(Value);
  finally
    Ini.Free;
  end;
end;

procedure SaveDemoSettings(const ATheme: TCWSFMXTheme; const AAccent: TAlphaColor);
var
  Ini: TMemIniFile;
begin
  try
    ForceDirectories(ExtractFilePath(DemoSettingsFileName));
    Ini := TMemIniFile.Create(DemoSettingsFileName);
    try
      Ini.WriteString(SectionName, 'Theme', ThemeNames[ATheme]);
      if AAccent = TAlphaColorRec.Null then
        Ini.WriteString(SectionName, 'AccentColor', 'System')
      else
        Ini.WriteString(SectionName, 'AccentColor', '$' + IntToHex(Cardinal(AAccent), 8));
      Ini.UpdateFile;
    finally
      Ini.Free;
    end;
  except
    // Settings are a convenience; a read-only profile must not stop the demo.
  end;
end;

end.
