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

unit CWSFMX.WinUI.AppVersion;

(* TCWSFMXAppVersion - the version of the application as a non-visual component.

  It reads the version information that Delphi puts into the executable
  (Project > Options > Version Info, "Include version information in
  project"): Major, Minor, Release, Build, FileVersion, ProductVersion,
  ProductName, CompanyName, LegalCopyright, FileDescription and, with
  VersionString, any other key. FileName reads another EXE or DLL instead.

  Text is Format with its placeholders filled in (case does not matter):

    {version}      Major.Minor.Release, e.g. 1.0.16
    {fullversion}  Major.Minor.Release.Build, e.g. 1.0.16.0
    {major} {minor} {release} {build}
    {productversion} {product} {company} {copyright} {description}

  Control shows Text in a control: in its Text (TCWSFMXTextBlock, TLabel,
  a button...), else its Title (TCWSFMXTitleBar, TCWSFMXInfoBar) or its Header
  (TCWSFMXSettingsCard).

    AppVersion1.Control := VersionText;             // "Version 1.0.16"
    Caption := 'My application ' + AppVersion1.Version;
    if AppVersion1.CompareTo('1.2.0') < 0 then ...  // older than 1.2.0

  Without version information IsAvailable is False, the numbers are 0, the
  texts empty, and Control keeps its text. The same holds in the Form Designer
  as long as FileName is empty: the running program is the IDE there.

  On platforms other than Windows the version comes from the application
  service of FMX; only the numbers and ProductName are known there. *)

interface

uses
  System.Classes, System.SysUtils, FMX.Controls;

const
  CWSFMXAppVersionDefaultFormat = 'Version {version}';

type
  /// <summary>Version of the application, read from the version information of
  /// the executable.</summary>
  TCWSFMXAppVersion = class(TComponent)
  private
    FFileName: string;
    FFormat: string;
    FControl: TControl;
    FRead: Boolean;
    FAvailable: Boolean;
    FNumbers: array[0..3] of Integer;
    FData: TBytes;
    FProductName: string;
    procedure SetFileName(const Value: string);
    procedure SetFormat(const Value: string);
    procedure SetControl(const Value: TControl);
    function IsFormatStored: Boolean;
    function GetNumber(const Index: Integer): Integer;
    function GetVersion: string;
    function GetFileVersion: string;
    function GetProductVersion: string;
    function GetProductName: string;
    function GetCompanyName: string;
    function GetLegalCopyright: string;
    function GetFileDescription: string;
    function GetText: string;
    procedure NeedVersion;
    procedure ReadVersion;
    procedure UpdateControl;
  protected
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    /// <summary>Reads the version again and updates Control.</summary>
    procedure Refresh;
    /// <summary>The file has version information.</summary>
    function IsAvailable: Boolean;
    /// <summary>A key of the version information, e.g. 'Comments' or
    /// 'InternalName'; empty when there is none (always empty on platforms
    /// other than Windows).</summary>
    function VersionString(const AName: string): string;
    /// <summary>Compares with a version such as '1.2' or '1.2.3.4' (missing
    /// parts are 0): below 0 = this version is older, 0 = equal, above 0 =
    /// newer.</summary>
    function CompareTo(const AVersion: string): Integer;
    property Major: Integer index 0 read GetNumber;
    property Minor: Integer index 1 read GetNumber;
    property Release: Integer index 2 read GetNumber;
    property Build: Integer index 3 read GetNumber;
    /// <summary>Major.Minor.Release.</summary>
    property Version: string read GetVersion;
    /// <summary>Major.Minor.Release.Build.</summary>
    property FileVersion: string read GetFileVersion;
    /// <summary>ProductVersion as typed in the project options; FileVersion
    /// when it is empty.</summary>
    property ProductVersion: string read GetProductVersion;
    property ProductName: string read GetProductName;
    property CompanyName: string read GetCompanyName;
    property LegalCopyright: string read GetLegalCopyright;
    property FileDescription: string read GetFileDescription;
    /// <summary>Format with the placeholders filled in; empty without version
    /// information.</summary>
    property Text: string read GetText;
  published
    /// <summary>EXE or DLL to read; empty = the running application.</summary>
    property FileName: string read FFileName write SetFileName;
    /// <summary>Template of Text, default 'Version {version}'. Placeholders:
    /// {version} {fullversion} {major} {minor} {release} {build}
    /// {productversion} {product} {company} {copyright} {description}.</summary>
    property Format: string read FFormat write SetFormat stored IsFormatStored;
    /// <summary>Control that shows Text at run time, in its Text, Title or
    /// Header property.</summary>
    property Control: TControl read FControl write SetControl;
  end;

implementation

uses
  System.TypInfo
  {$IFDEF MSWINDOWS}, Winapi.Windows{$ELSE}, FMX.Platform{$ENDIF};

const
  TextPropertyNames: array[0..2] of string = ('Text', 'Title', 'Header');

type
  TVersionNumbers = array[0..3] of Integer;

/// <summary>'1.2.3.4' as numbers; missing or invalid parts are 0.</summary>
function ParseVersion(const AText: string): TVersionNumbers;
var
  Parts: TArray<string>;
  I: Integer;
begin
  Parts := AText.Trim.Split(['.']);
  for I := 0 to High(Result) do
    if I < Length(Parts) then
      Result[I] := StrToIntDef(Parts[I].Trim, 0)
    else
      Result[I] := 0;
end;

{ TCWSFMXAppVersion }

constructor TCWSFMXAppVersion.Create(AOwner: TComponent);
begin
  inherited;
  FFormat := CWSFMXAppVersionDefaultFormat;
end;

procedure TCWSFMXAppVersion.Loaded;
begin
  inherited;
  UpdateControl;
end;

procedure TCWSFMXAppVersion.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FControl) then
    FControl := nil;
end;

procedure TCWSFMXAppVersion.NeedVersion;
begin
  if not FRead then
  begin
    FRead := True;
    ReadVersion;
  end;
end;

{$IFDEF MSWINDOWS}

procedure TCWSFMXAppVersion.ReadVersion;
var
  Name: string;
  Size, Dummy: DWORD;
  Info: PVSFixedFileInfo;
  Len: UINT;
begin
  FAvailable := False;
  FillChar(FNumbers, SizeOf(FNumbers), 0);
  FData := nil;
  Name := FFileName;
  if Name = '' then
  begin
    // The running program is the IDE, not the application.
    if csDesigning in ComponentState then
      Exit;
    Name := ParamStr(0);
  end;
  Size := GetFileVersionInfoSize(PChar(Name), Dummy);
  if Size = 0 then
    Exit;
  SetLength(FData, Size);
  if not GetFileVersionInfo(PChar(Name), 0, Size, FData) or
    not VerQueryValue(FData, '\', Pointer(Info), Len) or (Len < SizeOf(TVSFixedFileInfo)) then
  begin
    FData := nil;
    Exit;
  end;
  FNumbers[0] := HiWord(Info.dwFileVersionMS);
  FNumbers[1] := LoWord(Info.dwFileVersionMS);
  FNumbers[2] := HiWord(Info.dwFileVersionLS);
  FNumbers[3] := LoWord(Info.dwFileVersionLS);
  FAvailable := True;
end;

function TCWSFMXAppVersion.VersionString(const AName: string): string;
type
  TTranslation = packed record
    Language: Word;
    CodePage: Word;
  end;
  PTranslation = ^TTranslation;
var
  Translation: PTranslation;
  Len: UINT;
  Count, I: Integer;

  function Query(const ALanguage, ACodePage: Word; out AValue: string): Boolean;
  var
    Value: PChar;
    ValueLen: UINT;
  begin
    AValue := '';
    if VerQueryValue(FData, PChar(System.SysUtils.Format('\StringFileInfo\%.4x%.4x\%s',
      [ALanguage, ACodePage, AName])), Pointer(Value), ValueLen) and (ValueLen > 0) then
      AValue := Value;
    Result := AValue <> '';
  end;

begin
  Result := '';
  NeedVersion;
  if not FAvailable or (AName = '') then
    Exit;
  if VerQueryValue(FData, '\VarFileInfo\Translation', Pointer(Translation), Len) then
  begin
    Count := Len div SizeOf(TTranslation);
    for I := 0 to Count - 1 do
    begin
      if Query(Translation.Language, Translation.CodePage, Result) then
        Exit;
      Inc(Translation);
    end;
  end;
  // Files whose translation table does not match their strings: US English,
  // Windows 1252 and Unicode.
  if not Query($0409, $04E4, Result) then
    Query($0409, $04B0, Result);
end;

{$ELSE}

procedure TCWSFMXAppVersion.ReadVersion;
var
  Service: IFMXApplicationService;
  Numbers: TVersionNumbers;
  I: Integer;
begin
  FAvailable := False;
  FillChar(FNumbers, SizeOf(FNumbers), 0);
  FProductName := '';
  if (FFileName <> '') or (csDesigning in ComponentState) or
    not TPlatformServices.Current.SupportsPlatformService(IFMXApplicationService, Service) or
    (Service.AppVersion = '') then
    Exit;
  Numbers := ParseVersion(Service.AppVersion);
  for I := 0 to High(FNumbers) do
    FNumbers[I] := Numbers[I];
  FProductName := Service.DefaultTitle;
  FAvailable := True;
end;

function TCWSFMXAppVersion.VersionString(const AName: string): string;
begin
  Result := '';
end;

{$ENDIF}

procedure TCWSFMXAppVersion.Refresh;
begin
  FRead := False;
  UpdateControl;
end;

function TCWSFMXAppVersion.IsAvailable: Boolean;
begin
  NeedVersion;
  Result := FAvailable;
end;

function TCWSFMXAppVersion.CompareTo(const AVersion: string): Integer;
var
  Other: TVersionNumbers;
  I: Integer;
begin
  NeedVersion;
  Other := ParseVersion(AVersion);
  Result := 0;
  for I := 0 to High(Other) do
    if FNumbers[I] <> Other[I] then
    begin
      if FNumbers[I] < Other[I] then
        Exit(-1);
      Exit(1);
    end;
end;

function TCWSFMXAppVersion.GetNumber(const Index: Integer): Integer;
begin
  NeedVersion;
  Result := FNumbers[Index];
end;

function TCWSFMXAppVersion.GetVersion: string;
begin
  if IsAvailable then
    Result := System.SysUtils.Format('%d.%d.%d', [Major, Minor, Release])
  else
    Result := '';
end;

function TCWSFMXAppVersion.GetFileVersion: string;
begin
  if IsAvailable then
    Result := System.SysUtils.Format('%d.%d.%d.%d', [Major, Minor, Release, Build])
  else
    Result := '';
end;

function TCWSFMXAppVersion.GetProductVersion: string;
begin
  Result := VersionString('ProductVersion');
  if Result = '' then
    Result := FileVersion;
end;

function TCWSFMXAppVersion.GetProductName: string;
begin
  Result := VersionString('ProductName');
  if Result = '' then
    Result := FProductName;
end;

function TCWSFMXAppVersion.GetCompanyName: string;
begin
  Result := VersionString('CompanyName');
end;

function TCWSFMXAppVersion.GetLegalCopyright: string;
begin
  Result := VersionString('LegalCopyright');
end;

function TCWSFMXAppVersion.GetFileDescription: string;
begin
  Result := VersionString('FileDescription');
end;

function TCWSFMXAppVersion.GetText: string;
var
  P, Start: Integer;

  function Placeholder(const AName: string; out AValue: string): Boolean;
  const
    Names: array[0..10] of string = ('version', 'fullversion', 'major', 'minor', 'release', 'build',
      'productversion', 'product', 'company', 'copyright', 'description');
  var
    I: Integer;
  begin
    for I := 0 to High(Names) do
      if SameText(AName, Names[I]) then
      begin
        case I of
          0: AValue := Version;
          1: AValue := FileVersion;
          2..5: AValue := IntToStr(GetNumber(I - 2));
          6: AValue := ProductVersion;
          7: AValue := ProductName;
          8: AValue := CompanyName;
          9: AValue := LegalCopyright;
          10: AValue := FileDescription;
        end;
        Exit(True);
      end;
    Result := False;
  end;

var
  Value: string;
  Stop: Integer;
begin
  Result := '';
  if not IsAvailable then
    Exit;
  // One pass, so a brace inside a value is never taken for a placeholder.
  P := 1;
  while P <= Length(FFormat) do
  begin
    Start := Pos('{', FFormat, P);
    if Start = 0 then
      Break;
    Stop := Pos('}', FFormat, Start);
    if Stop = 0 then
      Break;
    if Placeholder(Copy(FFormat, Start + 1, Stop - Start - 1), Value) then
    begin
      Result := Result + Copy(FFormat, P, Start - P) + Value;
      P := Stop + 1;
    end
    else
    begin
      // Not a placeholder: the brace is plain text.
      Result := Result + Copy(FFormat, P, Start - P + 1);
      P := Start + 1;
    end;
  end;
  Result := Result + Copy(FFormat, P, MaxInt);
end;

procedure TCWSFMXAppVersion.UpdateControl;
var
  Name: string;
  Info: PPropInfo;
begin
  // Never in the Form Designer: the text of the control is stored in the form.
  if (FControl = nil) or ([csLoading, csDesigning, csDestroying] * ComponentState <> []) or
    not IsAvailable then
    Exit;
  for Name in TextPropertyNames do
  begin
    Info := GetPropInfo(FControl, Name, [tkUString]);
    if (Info <> nil) and (Info.SetProc <> nil) then
    begin
      SetStrProp(FControl, Info, Text);
      Exit;
    end;
  end;
end;

function TCWSFMXAppVersion.IsFormatStored: Boolean;
begin
  Result := FFormat <> CWSFMXAppVersionDefaultFormat;
end;

procedure TCWSFMXAppVersion.SetFileName(const Value: string);
begin
  if FFileName <> Value then
  begin
    FFileName := Value;
    Refresh;
  end;
end;

procedure TCWSFMXAppVersion.SetFormat(const Value: string);
begin
  if FFormat <> Value then
  begin
    FFormat := Value;
    UpdateControl;
  end;
end;

procedure TCWSFMXAppVersion.SetControl(const Value: TControl);
begin
  if FControl <> Value then
  begin
    if FControl <> nil then
      FControl.RemoveFreeNotification(Self);
    FControl := Value;
    if FControl <> nil then
      FControl.FreeNotification(Self);
    UpdateControl;
  end;
end;

end.
