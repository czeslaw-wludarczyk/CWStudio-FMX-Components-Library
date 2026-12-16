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

unit CWSFMX.WinUI.Theme;

{ WinUI 3 / Windows 11 color palette and theme helpers.

  The color tokens are the <Color> resources of the "Default" (dark) and "Light"
  theme dictionaries in microsoft-ui-xaml, controls/dev/CommonStyles/
  Common_themeresources_any.xaml. A field is named like its WinUI resource
  without the word "Color": TextFillColorPrimary -> TextFillPrimary.

  Accent tokens follow the system accent color (Settings > Personalization >
  Colors) the same way WinUI does: dark theme uses SystemAccentColorLight2 /
  Light3, light theme uses SystemAccentColorDark1 / Dark2 / Dark3. An
  application can set an accent of its own (below).

  USAGE

  Controls of the library find their palette themselves. Use this unit to
  paint controls of your own in the same colors:

    Pal := FindPalette(Self);              // palette of the form, or the
                                           // system theme outside one
    Canvas.Fill.Color := Pal.CardBackgroundFillDefault;
    Canvas.Stroke.Color := Pal.CardStrokeDefault;

  On a TCWSFMXFormWinUI the same record is Form.Palette, refreshed before
  OnThemeChanged, so a form repaints its own drawing there. A palette for a
  theme and an accent of your own:

    Pal := TCWSFMXPalette.ForMode(True, TCWSFMXAccentColors.FromColor($FFC42B1C));

  An accent for the whole application (the .dpr, before Application.CreateForm;
  TAlphaColorRec.Null goes back to the system accent). The AccentColor of a
  control or of a form still wins; TCWSFMXAccentColors.Current is the result:

    CWSFMXSetAppAccentColor($FFC42B1C);

  Implement ICWSFMXPaletteClient in a control to be told about theme changes
  (the form calls NotifyPaletteClients on its tree), and ICWSFMXPaletteSource
  in a container to give its children a palette of its own. WithOpacity and
  BlendOver build the translucent and the laid-on-a-surface variants of a
  token the way the XAML brushes do. }

interface

uses
  System.UITypes, System.Messaging;

const
  { Design tokens of the WinUI Gallery "Design" pages. Components take their
    default sizes from these constants. }

  // Geometry (ControlCornerRadius / OverlayCornerRadius).
  WinUIControlCornerRadius = 4;   // in-page controls: buttons, text boxes, list items
  WinUIOverlayCornerRadius = 8;   // top-level containers: windows, flyouts, cards, dialogs

  // Spacing: 4 px grid.
  WinUISpacingCompact = 4;        // compact sizing
  WinUISpacingControls = 8;       // between controls, control + label
  WinUISpacingHeader = 12;        // control + header, surface and edge text, text sections
  WinUISpacingCard = 16;          // padding in list styles and cards
  WinUISpacingSections = 24;      // between content sections
  WinUISpacingPage = 36;          // padding on pages
  WinUISpacingPageSections = 48;  // between page sections with a title

  // Type ramp: size / line height (Segoe UI Variable optical size).
  WinUITypeCaptionSize = 12;           WinUITypeCaptionLineHeight = 16;           // Small, Regular
  WinUITypeBodySize = 14;              WinUITypeBodyLineHeight = 20;              // Text, Regular / SemiBold (Body Strong)
  WinUITypeBodyLargeSize = 18;         WinUITypeBodyLargeLineHeight = 24;         // Text, Regular / SemiBold
  WinUITypeSubtitleSize = 20;          WinUITypeSubtitleLineHeight = 28;          // Display, SemiBold
  WinUITypeTitleSize = 28;             WinUITypeTitleLineHeight = 36;             // Display, SemiBold
  WinUITypeTitleLargeSize = 40;        WinUITypeTitleLargeLineHeight = 52;        // Display, SemiBold
  WinUITypeDisplaySize = 68;           WinUITypeDisplayLineHeight = 92;           // Display, SemiBold

  // Control sizes (ControlContentThemeFontSize, standard control height).
  WinUIControlFontSize = WinUITypeBodySize;
  WinUIControlHeight = 32;

  // Keyboard focus visual (SystemFocusVisual): 2 px outer + 1 px inner ring.
  WinUIFocusStrokeOuterThickness = 2;
  WinUIFocusStrokeInnerThickness = 1;

  // Animation durations and easing of the WinUI control states
  // (Common_themeresources_any.xaml).
  WinUIControlFasterAnimationMs = 83;    // ControlFasterAnimationDuration
  WinUIControlFastAnimationMs = 167;     // ControlFastAnimationDuration
  WinUIControlNormalAnimationMs = 250;   // ControlNormalAnimationDuration

type  /// <summary>Theme requested by a WinUI3 form.</summary>
  TCWSFMXTheme = (wtSystem, wtLight, wtDark);

  /// <summary>The system accent color with its WinUI shades
  /// (SystemAccentColorLight3 .. SystemAccentColorDark3).</summary>
  TCWSFMXAccentColors = record
    Light3: TAlphaColor;
    Light2: TAlphaColor;
    Light1: TAlphaColor;
    Base: TAlphaColor;
    Dark1: TAlphaColor;
    Dark2: TAlphaColor;
    Dark3: TAlphaColor;
    /// <summary>Default Windows 11 blue (#0078D4).</summary>
    class function Default: TCWSFMXAccentColors; static;
    /// <summary>Accent palette of the current user (the exact shades Windows
    /// generated). Returns Default when it cannot be read or on other platforms.</summary>
    class function FromSystem: TCWSFMXAccentColors; static;
    /// <summary>The accent a control uses when nothing more specific is set: the
    /// application accent (CWSFMXSetAppAccentColor) when there is one, otherwise
    /// FromSystem.</summary>
    class function Current: TCWSFMXAccentColors; static;
    /// <summary>Shades computed from one color. An approximation of the Windows
    /// algorithm - use FromSystem for the real system shades.</summary>
    class function FromColor(const AColor: TAlphaColor): TCWSFMXAccentColors; static;
  end;

  /// <summary>Colors of a title bar button for every visual state.</summary>
  TCWSFMXButtonPalette = record
    NormalBackground: TAlphaColor;
    NormalForeground: TAlphaColor;
    HoverBackground: TAlphaColor;
    HoverForeground: TAlphaColor;
    PressedBackground: TAlphaColor;
    PressedForeground: TAlphaColor;
    DisabledForeground: TAlphaColor;
    InactiveForeground: TAlphaColor;
  end;

  /// <summary>Complete WinUI3 palette for one theme (light or dark).</summary>
  TCWSFMXPalette = record
    IsDark: Boolean;
    Accent: TCWSFMXAccentColors;

    { Window and title bar (not XAML resources: the caption buttons of a WinUI 3
      window are drawn by the windowing layer). }
    WindowBackground: TAlphaColor;
    TitleBarBackground: TAlphaColor;
    TitleBarInactiveBackground: TAlphaColor;
    TitleText: TAlphaColor;
    TitleTextInactive: TAlphaColor;
    Button: TCWSFMXButtonPalette;
    CloseButton: TCWSFMXButtonPalette;

    { Text }
    TextFillPrimary: TAlphaColor;
    TextFillSecondary: TAlphaColor;
    TextFillTertiary: TAlphaColor;
    TextFillDisabled: TAlphaColor;
    TextFillInverse: TAlphaColor;
    AccentTextFillPrimary: TAlphaColor;
    AccentTextFillSecondary: TAlphaColor;
    AccentTextFillTertiary: TAlphaColor;
    AccentTextFillDisabled: TAlphaColor;
    TextOnAccentFillSelectedText: TAlphaColor;
    TextOnAccentFillPrimary: TAlphaColor;
    TextOnAccentFillSecondary: TAlphaColor;
    TextOnAccentFillDisabled: TAlphaColor;

    { Control fills }
    ControlFillDefault: TAlphaColor;
    ControlFillSecondary: TAlphaColor;
    ControlFillTertiary: TAlphaColor;
    ControlFillQuarternary: TAlphaColor;
    ControlFillDisabled: TAlphaColor;
    ControlFillTransparent: TAlphaColor;
    ControlFillInputActive: TAlphaColor;
    ControlStrongFillDefault: TAlphaColor;
    ControlStrongFillDisabled: TAlphaColor;
    ControlSolidFillDefault: TAlphaColor;
    SubtleFillTransparent: TAlphaColor;
    SubtleFillSecondary: TAlphaColor;
    SubtleFillTertiary: TAlphaColor;
    SubtleFillDisabled: TAlphaColor;
    ControlAltFillTransparent: TAlphaColor;
    ControlAltFillSecondary: TAlphaColor;
    ControlAltFillTertiary: TAlphaColor;
    ControlAltFillQuarternary: TAlphaColor;
    ControlAltFillDisabled: TAlphaColor;
    ControlOnImageFillDefault: TAlphaColor;
    ControlOnImageFillSecondary: TAlphaColor;
    ControlOnImageFillTertiary: TAlphaColor;
    ControlOnImageFillDisabled: TAlphaColor;
    AccentFillDefault: TAlphaColor;
    AccentFillSecondary: TAlphaColor;
    AccentFillTertiary: TAlphaColor;
    AccentFillDisabled: TAlphaColor;
    /// <summary>Accent layer of a two-tone icon (TCWSFMXIcon.AccentGlyph /
    /// AccentPath) on a neutral surface: the AccentFillColorDefault shade
    /// (SystemAccentColorDark1 light, SystemAccentColorLight2 dark). Not a
    /// XAML resource.</summary>
    IconAccentFill: TAlphaColor;

    { Strokes }
    ControlStrokeDefault: TAlphaColor;
    ControlStrokeSecondary: TAlphaColor;
    ControlStrokeOnAccentDefault: TAlphaColor;
    ControlStrokeOnAccentSecondary: TAlphaColor;
    ControlStrokeOnAccentTertiary: TAlphaColor;
    ControlStrokeOnAccentDisabled: TAlphaColor;
    ControlStrokeForStrongFillWhenOnImage: TAlphaColor;
    CardStrokeDefault: TAlphaColor;
    CardStrokeDefaultSolid: TAlphaColor;
    ControlStrongStrokeDefault: TAlphaColor;
    ControlStrongStrokeDisabled: TAlphaColor;
    SurfaceStrokeDefault: TAlphaColor;
    SurfaceStrokeFlyout: TAlphaColor;
    SurfaceStrokeInverse: TAlphaColor;
    DividerStrokeDefault: TAlphaColor;
    FocusStrokeOuter: TAlphaColor;
    FocusStrokeInner: TAlphaColor;

    { Backgrounds }
    CardBackgroundFillDefault: TAlphaColor;
    CardBackgroundFillSecondary: TAlphaColor;
    CardBackgroundFillTertiary: TAlphaColor;
    SmokeFillDefault: TAlphaColor;
    LayerFillDefault: TAlphaColor;
    LayerFillAlt: TAlphaColor;
    LayerOnAcrylicFillDefault: TAlphaColor;
    LayerOnAccentAcrylicFillDefault: TAlphaColor;
    LayerOnMicaBaseAltFillDefault: TAlphaColor;
    LayerOnMicaBaseAltFillSecondary: TAlphaColor;
    LayerOnMicaBaseAltFillTertiary: TAlphaColor;
    LayerOnMicaBaseAltFillTransparent: TAlphaColor;
    SolidBackgroundFillBase: TAlphaColor;
    SolidBackgroundFillSecondary: TAlphaColor;
    SolidBackgroundFillTertiary: TAlphaColor;
    SolidBackgroundFillQuarternary: TAlphaColor;
    SolidBackgroundFillQuinary: TAlphaColor;
    SolidBackgroundFillSenary: TAlphaColor;
    SolidBackgroundFillTransparent: TAlphaColor;
    SolidBackgroundFillBaseAlt: TAlphaColor;
    /// <summary>Solid stand-in for the acrylic of flyouts and menus
    /// (fallback color of the WinUI acrylic brush).</summary>
    AcrylicBackgroundFillDefaultFallback: TAlphaColor;

    { Status }
    SystemFillAttention: TAlphaColor;
    SystemFillSuccess: TAlphaColor;
    SystemFillCaution: TAlphaColor;
    SystemFillCritical: TAlphaColor;
    SystemFillNeutral: TAlphaColor;
    SystemFillSolidNeutral: TAlphaColor;
    SystemFillAttentionBackground: TAlphaColor;
    SystemFillSuccessBackground: TAlphaColor;
    SystemFillCautionBackground: TAlphaColor;
    SystemFillCriticalBackground: TAlphaColor;
    SystemFillNeutralBackground: TAlphaColor;
    SystemFillSolidAttentionBackground: TAlphaColor;
    SystemFillSolidNeutralBackground: TAlphaColor;

    /// <summary>Light palette with the system accent color.</summary>
    class function Light: TCWSFMXPalette; overload; static;
    class function Light(const AAccent: TCWSFMXAccentColors): TCWSFMXPalette; overload; static;
    /// <summary>Dark palette with the system accent color.</summary>
    class function Dark: TCWSFMXPalette; overload; static;
    class function Dark(const AAccent: TCWSFMXAccentColors): TCWSFMXPalette; overload; static;
    class function ForMode(const ADark: Boolean): TCWSFMXPalette; overload; static;
    class function ForMode(const ADark: Boolean; const AAccent: TCWSFMXAccentColors): TCWSFMXPalette; overload; static;
  end;

  /// <summary>Implemented by a form that owns a WinUI palette (TCWSFMXFormWinUI).
  /// WinUI controls take their colors from the palette of their form.</summary>
  ICWSFMXPaletteSource = interface
    ['{6B0D5F7E-2C4A-4E8B-9A57-1F3C8D2E7B41}']
    function GetPalette: TCWSFMXPalette;
  end;

  /// <summary>Implemented by WinUI controls. The palette source calls
  /// PaletteChanged on every such control in its tree after a theme change.</summary>
  ICWSFMXPaletteClient = interface
    ['{A93E1C52-7D6B-4F08-B2E4-5C8F0A1D9E63}']
    procedure PaletteChanged;
  end;

  /// <summary>Sent through TMessageManager.DefaultManager (on the main thread)
  /// when CWSFMXSetAppAccentColor changes the application accent.
  /// TCWSFMXFormWinUI listens and repaints the forms that follow it.</summary>
  TCWSFMXAccentChangedMessage = class(System.Messaging.TMessage)
  private
    FColor: TAlphaColor;
  public
    constructor Create(const AColor: TAlphaColor);
    /// <summary>The new application accent (Null = the system accent).</summary>
    property Color: TAlphaColor read FColor;
  end;

/// <summary>Sets the accent of the whole application. Priority: the AccentColor
/// of a control, then of its form, then this one, then the Windows accent.
/// TAlphaColorRec.Null goes back to the system accent. Call it in the .dpr
/// before Application.CreateForm, or later: open forms are updated.</summary>
procedure CWSFMXSetAppAccentColor(const AColor: TAlphaColor);

/// <summary>The application accent set by CWSFMXSetAppAccentColor
/// (TAlphaColorRec.Null when the system accent is followed).</summary>
function CWSFMXAppAccentColor: TAlphaColor;

/// <summary>Palette for a control: the palette of the nearest ICWSFMXPaletteSource
/// in AObject's parent chain, otherwise the system theme palette.</summary>
function FindPalette(const AObject: TObject): TCWSFMXPalette;

/// <summary>Calls ICWSFMXPaletteClient.PaletteChanged on all descendants of ARoot
/// (a TFmxObject).</summary>
procedure NotifyPaletteClients(const ARoot: TObject);

/// <summary>True when Windows "app mode" is set to dark. Always False on other platforms.</summary>
function IsSystemDarkMode: Boolean;

/// <summary>Resolves wtSystem to the current OS setting.</summary>
function ResolveDarkMode(const ATheme: TCWSFMXTheme): Boolean;

/// <summary>AColor with its alpha multiplied by AOpacity (a XAML brush with Opacity).</summary>
function WithOpacity(const AColor: TAlphaColor; const AOpacity: Single): TAlphaColor;

/// <summary>AForeground drawn over the opaque ABackground, as one opaque color.</summary>
function BlendOver(const AForeground, ABackground: TAlphaColor): TAlphaColor;

/// <summary>Re-registers FMX's own 'Windows' and 'Surface' devices with the
/// size FMX uses when it loads a form (the desktop window, landscape). The RTL
/// registers them once at startup from the primary monitor; when the screen
/// size later differs (a portrait primary monitor, a resolution change) no
/// registered device matches, and every form load makes
/// TDeviceInfo.SelectDevices create a new ThisDevice and lose the previous one
/// (a leak per form). The library calls this at startup, before each outermost
/// CWSFMXBeginFormLoad and on WM_DISPLAYCHANGE, so plain forms no longer leak.
/// Cheap when nothing changed. Does nothing inside the Delphi IDE.</summary>
procedure CWSFMXSyncDevices;

/// <summary>Optional safety net, no longer required: CWSFMXSyncDevices already
/// keeps the RTL device list matching the display. Call before a form is
/// loaded from its .fmx (and CWSFMXEndFormLoad after, in a finally). It
/// repairs the device list first and CWSFMXEndFormLoad frees any ThisDevice
/// the RTL still lost during the load. TCWSFMXFormWinUI, TCWSFMXDialogForm,
/// TCWSFMXPage and the pages of TCWSFMXFrame do it themselves. Calls may
/// nest.</summary>
procedure CWSFMXBeginFormLoad;
procedure CWSFMXEndFormLoad;

implementation

uses
  {$IFDEF MSWINDOWS}
  Winapi.Windows, Winapi.Messages, System.Classes, System.Win.Registry, System.Win.Devices,
  {$ENDIF}
  System.SysUtils, System.Devices, System.Generics.Collections, FMX.Types;

var
  AppAccentColor: TAlphaColor;   // TAlphaColorRec.Null (0) = the system accent
  FormLoadDepth: Integer;
  FormLoadDevices: TList<TDeviceInfo>;
  {$IFDEF MSWINDOWS}
  SyncPending: Boolean;
  {$ENDIF}

function IsRegisteredDevice(const ADevice: TDeviceInfo): Boolean;
var
  I: Integer;
begin
  for I := 0 to TDeviceInfo.DeviceCount - 1 do
    if TDeviceInfo.Devices[I] = ADevice then
      Exit(True);
  Result := False;
end;

procedure NoteFormLoadDevice;
var
  D: TDeviceInfo;
begin
  D := TDeviceInfo.ThisDevice;
  if (D <> nil) and (FormLoadDevices.IndexOf(D) < 0) then
    FormLoadDevices.Add(D);
end;

{$IFDEF MSWINDOWS}
procedure ForgetFormLoadDevice(const ADevice: TDeviceInfo);
begin
  // A device freed here must not stay in the list: EndFormLoad would free it twice.
  if FormLoadDevices <> nil then
    FormLoadDevices.Remove(ADevice);
end;

var
  InIDEChecked, InIDE: Boolean;

function RunningInIDE: Boolean;
begin
  // Asked before every form load: check the exe name once.
  if not InIDEChecked then
  begin
    InIDE := SameText(ExtractFileName(ParamStr(0)), 'bds.exe');
    InIDEChecked := True;
  end;
  Result := InIDE;
end;

procedure CWSFMXSyncDevices;
const
  DeviceIDs: array[0..1] of string = (sWinDesktopDevice, sWinSurfaceDevice);
var
  R: TRect;
  W, H, T: Integer;
  Size: TSize;
  Dev, This: TDeviceInfo;
  ThisReplaced, Changed: Boolean;
  Cls: TDeviceInfo.TDeviceClass;
  Excl: Boolean;
  ID: string;
begin
  if RunningInIDE then
    Exit;
  if not GetWindowRect(GetDesktopWindow, R) then
    Exit;
  // Exactly what FMX does in TCommonCustomForm.GetDeltaStreams.
  W := R.Width;
  H := R.Height;
  if H > W then
  begin
    T := W;
    W := H;
    H := T;
  end;
  if (W <= 0) or (H <= 0) then
    Exit;
  Size := TSize.Create(W, H);
  This := TDeviceInfo.ThisDevice;
  ThisReplaced := False;
  Changed := False;
  for ID in DeviceIDs do
  begin
    Dev := TDeviceInfo.DeviceByID[ID];
    if (Dev = nil) or (Dev.Platform <> TOSVersion.TPlatform.pfWindows) then
      Continue;
    if (Dev.MinPhysicalScreenSize = Size) and (Dev.MaxPhysicalScreenSize = Size) and
       (Dev.MinLogicalScreenSize = Size) and (Dev.MaxLogicalScreenSize = Size) and
       (Dev.PixelsPerInch = 96) then
      Continue;
    Changed := True;
    Cls := Dev.DeviceClass;
    Excl := Dev.Exclusive;
    if Dev = This then
      ThisReplaced := True;
    ForgetFormLoadDevice(Dev);
    TDeviceInfo.RemoveDevice(ID); // the list owns its devices: this frees Dev
    // FMX's own devices carry no attributes, so none are copied (FAttributes is private).
    TDeviceInfo.AddDevice(Cls, ID, Size, Size, TOSVersion.TPlatform.pfWindows, 96, Excl);
  end;
  if ThisReplaced then
    // This is dangling now: never touch it, point ThisDevice at the new device.
    TDeviceInfo.ThisDevice := TDeviceInfo.DeviceByID[sWinDesktopDevice]
  else if (This <> nil) and not IsRegisteredDevice(This) then
  begin
    // An orphan left by earlier mismatched loads: nobody else owns it.
    if FormLoadDepth = 0 then
    begin
      ForgetFormLoadDevice(This);
      This.Free;
      TDeviceInfo.ThisDevice := TDeviceInfo.DeviceByID[sWinDesktopDevice];
    end
    else if Changed then
    begin
      // Inside a load: leave it to EndFormLoad, which frees noted orphans.
      NoteFormLoadDevice;
      TDeviceInfo.ThisDevice := TDeviceInfo.DeviceByID[sWinDesktopDevice];
    end;
  end;
end;

type
  TDisplayWatcher = class
  private
    FWnd: HWND;
    procedure WndProc(var Msg: TMessage);
  public
    constructor Create;
    destructor Destroy; override;
  end;

var
  DisplayWatcher: TDisplayWatcher;

constructor TDisplayWatcher.Create;
begin
  inherited Create;
  FWnd := AllocateHWnd(WndProc);
end;

destructor TDisplayWatcher.Destroy;
begin
  if FWnd <> 0 then
    DeallocateHWnd(FWnd);
  inherited;
end;

procedure TDisplayWatcher.WndProc(var Msg: TMessage);
begin
  if Msg.Msg = WM_DISPLAYCHANGE then
  begin
    if FormLoadDepth = 0 then
      CWSFMXSyncDevices
    else
      SyncPending := True;
    Msg.Result := 0;
  end
  else
    Msg.Result := DefWindowProc(FWnd, Msg.Msg, Msg.WParam, Msg.LParam);
end;
{$ELSE}
procedure CWSFMXSyncDevices;
begin
end;
{$ENDIF}

procedure CWSFMXBeginFormLoad;
begin
  if FormLoadDevices = nil then
    FormLoadDevices := TList<TDeviceInfo>.Create;
  if FormLoadDepth = 0 then
    CWSFMXSyncDevices;
  NoteFormLoadDevice;
  Inc(FormLoadDepth);
end;

procedure CWSFMXEndFormLoad;
var
  D, Current: TDeviceInfo;
begin
  if (FormLoadDepth = 0) or (FormLoadDevices = nil) then
    Exit;
  // Every ThisDevice seen inside the outermost load is noted: a nested load
  // may replace one too. Only FMX's SelectDevices replaces ThisDevice, and it
  // never frees the one it replaces.
  NoteFormLoadDevice;
  Dec(FormLoadDepth);
  if FormLoadDepth > 0 then
    Exit;
  Current := TDeviceInfo.ThisDevice;
  // Registered devices are never freed; the list holds no pointer that
  // CWSFMXSyncDevices freed (it forgets them).
  for D in FormLoadDevices do
    if (D <> Current) and not IsRegisteredDevice(D) then
      D.Free;
  FormLoadDevices.Clear;
  {$IFDEF MSWINDOWS}
  if SyncPending then
  begin
    SyncPending := False;
    CWSFMXSyncDevices;
  end;
  {$ENDIF}
end;

function FindPalette(const AObject: TObject): TCWSFMXPalette;
var
  Obj: TFmxObject;
  Source: ICWSFMXPaletteSource;
begin
  if AObject is TFmxObject then
  begin
    Obj := TFmxObject(AObject).Parent;
    while Obj <> nil do
    begin
      if Supports(Obj, ICWSFMXPaletteSource, Source) then
        Exit(Source.GetPalette);
      Obj := Obj.Parent;
    end;
  end;
  Result := TCWSFMXPalette.ForMode(IsSystemDarkMode);
end;

procedure NotifyPaletteClients(const ARoot: TObject);
var
  Root: TFmxObject;
  Client: ICWSFMXPaletteClient;
  I: Integer;
begin
  if not (ARoot is TFmxObject) then
    Exit;
  Root := TFmxObject(ARoot);
  for I := 0 to Root.ChildrenCount - 1 do
  begin
    if Supports(Root.Children[I], ICWSFMXPaletteClient, Client) then
      Client.PaletteChanged;
    NotifyPaletteClients(Root.Children[I]);
  end;
end;

const
  // Close button colors are identical in both themes (WinUI3 CaptionButton resources).
  CloseHoverBackground   = TAlphaColor($FFC42B1C);
  ClosePressedBackground = TAlphaColor($E6C42B1C);

function WithOpacity(const AColor: TAlphaColor; const AOpacity: Single): TAlphaColor;
var
  Alpha: Integer;
begin
  Result := AColor;
  Alpha := Round(TAlphaColorRec(AColor).A * AOpacity);
  if Alpha < 0 then
    Alpha := 0
  else if Alpha > 255 then
    Alpha := 255;
  TAlphaColorRec(Result).A := Alpha;
end;

function BlendOver(const AForeground, ABackground: TAlphaColor): TAlphaColor;
var
  F, B: TAlphaColorRec;
  A: Integer;

  function Mix(const AFore, ABack: Byte): Byte;
  begin
    Result := (AFore * A + ABack * (255 - A) + 127) div 255;
  end;

begin
  F := TAlphaColorRec(AForeground);
  B := TAlphaColorRec(ABackground);
  A := F.A;
  TAlphaColorRec(Result).A := 255;
  TAlphaColorRec(Result).R := Mix(F.R, B.R);
  TAlphaColorRec(Result).G := Mix(F.G, B.G);
  TAlphaColorRec(Result).B := Mix(F.B, B.B);
end;

{ TCWSFMXAccentColors }

class function TCWSFMXAccentColors.Default: TCWSFMXAccentColors;
begin
  Result.Light3 := TAlphaColor($FF99EBFF);
  Result.Light2 := TAlphaColor($FF4CC2FF);
  Result.Light1 := TAlphaColor($FF0091F8);
  Result.Base   := TAlphaColor($FF0078D4);
  Result.Dark1  := TAlphaColor($FF0067C0);
  Result.Dark2  := TAlphaColor($FF003E92);
  Result.Dark3  := TAlphaColor($FF001A68);
end;

class function TCWSFMXAccentColors.FromColor(const AColor: TAlphaColor): TCWSFMXAccentColors;
var
  Opaque: TAlphaColor;

  function Toward(const ATarget: TAlphaColor; const AAmount: Single): TAlphaColor;
  begin
    Result := BlendOver(WithOpacity(ATarget, AAmount), Opaque);
  end;

begin
  Opaque := AColor or TAlphaColor($FF000000);
  Result.Base := Opaque;
  Result.Light1 := Toward(TAlphaColors.White, 0.20);
  Result.Light2 := Toward(TAlphaColors.White, 0.42);
  Result.Light3 := Toward(TAlphaColors.White, 0.64);
  Result.Dark1 := Toward(TAlphaColors.Black, 0.14);
  Result.Dark2 := Toward(TAlphaColors.Black, 0.36);
  Result.Dark3 := Toward(TAlphaColors.Black, 0.56);
end;

class function TCWSFMXAccentColors.Current: TCWSFMXAccentColors;
begin
  if AppAccentColor <> TAlphaColorRec.Null then
    Result := FromColor(AppAccentColor)
  else
    Result := FromSystem;
end;

constructor TCWSFMXAccentChangedMessage.Create(const AColor: TAlphaColor);
begin
  inherited Create;
  FColor := AColor;
end;

procedure CWSFMXSetAppAccentColor(const AColor: TAlphaColor);
begin
  if AColor = AppAccentColor then
    Exit;
  AppAccentColor := AColor;
  TMessageManager.DefaultManager.SendMessage(nil, TCWSFMXAccentChangedMessage.Create(AColor), True);
end;

function CWSFMXAppAccentColor: TAlphaColor;
begin
  Result := AppAccentColor;
end;

class function TCWSFMXAccentColors.FromSystem: TCWSFMXAccentColors;
{$IFDEF MSWINDOWS}
const
  AccentKey = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Accent';
  AccentPaletteValue = 'AccentPalette';
  ShadeCount = 7;
var
  Reg: TRegistry;
  // 8 RGBA entries: Light3, Light2, Light1, Accent, Dark1, Dark2, Dark3, (unused).
  Data: array[0..31] of Byte;

  function Shade(const AIndex: Integer): TAlphaColor;
  begin
    TAlphaColorRec(Result).A := 255;
    TAlphaColorRec(Result).R := Data[AIndex * 4];
    TAlphaColorRec(Result).G := Data[AIndex * 4 + 1];
    TAlphaColorRec(Result).B := Data[AIndex * 4 + 2];
  end;

begin
  Result := Default;
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if not Reg.OpenKeyReadOnly(AccentKey) or not Reg.ValueExists(AccentPaletteValue) then
      Exit;
    if Reg.GetDataSize(AccentPaletteValue) < ShadeCount * 4 then
      Exit;
    FillChar(Data, SizeOf(Data), 0);
    try
      if Reg.ReadBinaryData(AccentPaletteValue, Data, SizeOf(Data)) < ShadeCount * 4 then
        Exit;
    except
      on ERegistryException do
        Exit; // unexpected value type or size - keep the default accent
    end;
    Result.Light3 := Shade(0);
    Result.Light2 := Shade(1);
    Result.Light1 := Shade(2);
    Result.Base   := Shade(3);
    Result.Dark1  := Shade(4);
    Result.Dark2  := Shade(5);
    Result.Dark3  := Shade(6);
  finally
    Reg.Free;
  end;
end;
{$ELSE}
begin
  Result := Default;
end;
{$ENDIF}

{ TCWSFMXPalette }

class function TCWSFMXPalette.Light: TCWSFMXPalette;
begin
  Result := Light(TCWSFMXAccentColors.Current);
end;

class function TCWSFMXPalette.Light(const AAccent: TCWSFMXAccentColors): TCWSFMXPalette;
begin
  Result.IsDark := False;
  Result.Accent := AAccent;

  Result.WindowBackground := TAlphaColor($FFF3F3F3);
  Result.TitleBarBackground := TAlphaColor($FFF3F3F3);
  Result.TitleBarInactiveBackground := TAlphaColor($FFF3F3F3);
  Result.TitleText := TAlphaColor($E4000000);
  Result.TitleTextInactive := TAlphaColor($5C000000);

  Result.Button.NormalBackground := TAlphaColors.Null;
  Result.Button.NormalForeground := TAlphaColor($E4000000);
  Result.Button.HoverBackground := TAlphaColor($09000000);
  Result.Button.HoverForeground := TAlphaColor($E4000000);
  Result.Button.PressedBackground := TAlphaColor($06000000);
  Result.Button.PressedForeground := TAlphaColor($9E000000);
  Result.Button.DisabledForeground := TAlphaColor($5C000000);
  Result.Button.InactiveForeground := TAlphaColor($5C000000);

  Result.CloseButton := Result.Button;
  Result.CloseButton.HoverBackground := CloseHoverBackground;
  Result.CloseButton.HoverForeground := TAlphaColors.White;
  Result.CloseButton.PressedBackground := ClosePressedBackground;
  Result.CloseButton.PressedForeground := TAlphaColor($B3FFFFFF);

  Result.TextFillPrimary := TAlphaColor($E4000000);
  Result.TextFillSecondary := TAlphaColor($9E000000);
  Result.TextFillTertiary := TAlphaColor($72000000);
  Result.TextFillDisabled := TAlphaColor($5C000000);
  Result.TextFillInverse := TAlphaColor($FFFFFFFF);
  Result.AccentTextFillPrimary := AAccent.Dark2;
  Result.AccentTextFillSecondary := AAccent.Dark3;
  Result.AccentTextFillTertiary := AAccent.Dark1;
  Result.AccentTextFillDisabled := TAlphaColor($5C000000);
  Result.TextOnAccentFillSelectedText := TAlphaColor($FFFFFFFF);
  Result.TextOnAccentFillPrimary := TAlphaColor($FFFFFFFF);
  Result.TextOnAccentFillSecondary := TAlphaColor($B3FFFFFF);
  Result.TextOnAccentFillDisabled := TAlphaColor($FFFFFFFF);

  Result.ControlFillDefault := TAlphaColor($B3FFFFFF);
  Result.ControlFillSecondary := TAlphaColor($80F9F9F9);
  Result.ControlFillTertiary := TAlphaColor($4DF9F9F9);
  Result.ControlFillQuarternary := TAlphaColor($C2F3F3F3);
  Result.ControlFillDisabled := TAlphaColor($4DF9F9F9);
  Result.ControlFillTransparent := TAlphaColor($00FFFFFF);
  Result.ControlFillInputActive := TAlphaColor($FFFFFFFF);
  Result.ControlStrongFillDefault := TAlphaColor($72000000);
  Result.ControlStrongFillDisabled := TAlphaColor($51000000);
  Result.ControlSolidFillDefault := TAlphaColor($FFFFFFFF);
  Result.SubtleFillTransparent := TAlphaColor($00FFFFFF);
  Result.SubtleFillSecondary := TAlphaColor($09000000);
  Result.SubtleFillTertiary := TAlphaColor($06000000);
  Result.SubtleFillDisabled := TAlphaColor($00FFFFFF);
  Result.ControlAltFillTransparent := TAlphaColor($00FFFFFF);
  Result.ControlAltFillSecondary := TAlphaColor($06000000);
  Result.ControlAltFillTertiary := TAlphaColor($0F000000);
  Result.ControlAltFillQuarternary := TAlphaColor($18000000);
  Result.ControlAltFillDisabled := TAlphaColor($00FFFFFF);
  Result.ControlOnImageFillDefault := TAlphaColor($C9FFFFFF);
  Result.ControlOnImageFillSecondary := TAlphaColor($FFF3F3F3);
  Result.ControlOnImageFillTertiary := TAlphaColor($FFEBEBEB);
  Result.ControlOnImageFillDisabled := TAlphaColor($00FFFFFF);
  Result.AccentFillDefault := AAccent.Dark1;
  Result.AccentFillSecondary := WithOpacity(AAccent.Dark1, 0.9);
  Result.AccentFillTertiary := WithOpacity(AAccent.Dark1, 0.8);
  Result.AccentFillDisabled := TAlphaColor($37000000);
  Result.IconAccentFill := AAccent.Dark1;

  Result.ControlStrokeDefault := TAlphaColor($0F000000);
  Result.ControlStrokeSecondary := TAlphaColor($29000000);
  Result.ControlStrokeOnAccentDefault := TAlphaColor($14FFFFFF);
  Result.ControlStrokeOnAccentSecondary := TAlphaColor($66000000);
  Result.ControlStrokeOnAccentTertiary := TAlphaColor($37000000);
  Result.ControlStrokeOnAccentDisabled := TAlphaColor($0F000000);
  Result.ControlStrokeForStrongFillWhenOnImage := TAlphaColor($59FFFFFF);
  Result.CardStrokeDefault := TAlphaColor($0F000000);
  Result.CardStrokeDefaultSolid := TAlphaColor($FFEBEBEB);
  Result.ControlStrongStrokeDefault := TAlphaColor($72000000);
  Result.ControlStrongStrokeDisabled := TAlphaColor($37000000);
  Result.SurfaceStrokeDefault := TAlphaColor($66757575);
  Result.SurfaceStrokeFlyout := TAlphaColor($0F000000);
  Result.SurfaceStrokeInverse := TAlphaColor($15FFFFFF);
  Result.DividerStrokeDefault := TAlphaColor($0F000000);
  Result.FocusStrokeOuter := TAlphaColor($E4000000);
  Result.FocusStrokeInner := TAlphaColor($B3FFFFFF);

  Result.CardBackgroundFillDefault := TAlphaColor($B3FFFFFF);
  Result.CardBackgroundFillSecondary := TAlphaColor($80F6F6F6);
  Result.CardBackgroundFillTertiary := TAlphaColor($FFFFFFFF);
  Result.SmokeFillDefault := TAlphaColor($4D000000);
  Result.LayerFillDefault := TAlphaColor($80FFFFFF);
  Result.LayerFillAlt := TAlphaColor($FFFFFFFF);
  Result.LayerOnAcrylicFillDefault := TAlphaColor($40FFFFFF);
  Result.LayerOnAccentAcrylicFillDefault := TAlphaColor($40FFFFFF);
  Result.LayerOnMicaBaseAltFillDefault := TAlphaColor($B3FFFFFF);
  Result.LayerOnMicaBaseAltFillSecondary := TAlphaColor($0A000000);
  Result.LayerOnMicaBaseAltFillTertiary := TAlphaColor($FFF9F9F9);
  Result.LayerOnMicaBaseAltFillTransparent := TAlphaColor($00000000);
  Result.SolidBackgroundFillBase := TAlphaColor($FFF3F3F3);
  Result.SolidBackgroundFillSecondary := TAlphaColor($FFEEEEEE);
  Result.SolidBackgroundFillTertiary := TAlphaColor($FFF9F9F9);
  Result.SolidBackgroundFillQuarternary := TAlphaColor($FFFFFFFF);
  Result.SolidBackgroundFillQuinary := TAlphaColor($FFFDFDFD);
  Result.SolidBackgroundFillSenary := TAlphaColor($FFFFFFFF);
  Result.SolidBackgroundFillTransparent := TAlphaColor($00F3F3F3);
  Result.SolidBackgroundFillBaseAlt := TAlphaColor($FFDADADA);
  Result.AcrylicBackgroundFillDefaultFallback := TAlphaColor($FFF9F9F9);

  Result.SystemFillAttention := AAccent.Dark1;
  Result.SystemFillSuccess := TAlphaColor($FF0F7B0F);
  Result.SystemFillCaution := TAlphaColor($FF9D5D00);
  Result.SystemFillCritical := TAlphaColor($FFC42B1C);
  Result.SystemFillNeutral := TAlphaColor($72000000);
  Result.SystemFillSolidNeutral := TAlphaColor($FF8A8A8A);
  Result.SystemFillAttentionBackground := TAlphaColor($80F6F6F6);
  Result.SystemFillSuccessBackground := TAlphaColor($FFDFF6DD);
  Result.SystemFillCautionBackground := TAlphaColor($FFFFF4CE);
  Result.SystemFillCriticalBackground := TAlphaColor($FFFDE7E9);
  Result.SystemFillNeutralBackground := TAlphaColor($06000000);
  Result.SystemFillSolidAttentionBackground := TAlphaColor($FFF7F7F7);
  Result.SystemFillSolidNeutralBackground := TAlphaColor($FFF3F3F3);
end;

class function TCWSFMXPalette.Dark: TCWSFMXPalette;
begin
  Result := Dark(TCWSFMXAccentColors.Current);
end;

class function TCWSFMXPalette.Dark(const AAccent: TCWSFMXAccentColors): TCWSFMXPalette;
begin
  Result.IsDark := True;
  Result.Accent := AAccent;

  Result.WindowBackground := TAlphaColor($FF202020);
  Result.TitleBarBackground := TAlphaColor($FF202020);
  Result.TitleBarInactiveBackground := TAlphaColor($FF202020);
  Result.TitleText := TAlphaColors.White;
  Result.TitleTextInactive := TAlphaColor($5DFFFFFF);

  Result.Button.NormalBackground := TAlphaColors.Null;
  Result.Button.NormalForeground := TAlphaColors.White;
  Result.Button.HoverBackground := TAlphaColor($0FFFFFFF);
  Result.Button.HoverForeground := TAlphaColors.White;
  Result.Button.PressedBackground := TAlphaColor($0AFFFFFF);
  Result.Button.PressedForeground := TAlphaColor($C5FFFFFF);
  Result.Button.DisabledForeground := TAlphaColor($5DFFFFFF);
  Result.Button.InactiveForeground := TAlphaColor($5DFFFFFF);

  Result.CloseButton := Result.Button;
  Result.CloseButton.HoverBackground := CloseHoverBackground;
  Result.CloseButton.HoverForeground := TAlphaColors.White;
  Result.CloseButton.PressedBackground := ClosePressedBackground;
  Result.CloseButton.PressedForeground := TAlphaColor($B3FFFFFF);

  Result.TextFillPrimary := TAlphaColor($FFFFFFFF);
  Result.TextFillSecondary := TAlphaColor($C5FFFFFF);
  Result.TextFillTertiary := TAlphaColor($87FFFFFF);
  Result.TextFillDisabled := TAlphaColor($5DFFFFFF);
  Result.TextFillInverse := TAlphaColor($E4000000);
  Result.AccentTextFillPrimary := AAccent.Light3;
  Result.AccentTextFillSecondary := AAccent.Light3;
  Result.AccentTextFillTertiary := AAccent.Light2;
  Result.AccentTextFillDisabled := TAlphaColor($5DFFFFFF);
  Result.TextOnAccentFillSelectedText := TAlphaColor($FFFFFFFF);
  Result.TextOnAccentFillPrimary := TAlphaColor($FF000000);
  Result.TextOnAccentFillSecondary := TAlphaColor($80000000);
  Result.TextOnAccentFillDisabled := TAlphaColor($87FFFFFF);

  Result.ControlFillDefault := TAlphaColor($0FFFFFFF);
  Result.ControlFillSecondary := TAlphaColor($15FFFFFF);
  Result.ControlFillTertiary := TAlphaColor($08FFFFFF);
  Result.ControlFillQuarternary := TAlphaColor($0FFFFFFF);
  Result.ControlFillDisabled := TAlphaColor($0BFFFFFF);
  Result.ControlFillTransparent := TAlphaColor($00FFFFFF);
  Result.ControlFillInputActive := TAlphaColor($B31E1E1E);
  Result.ControlStrongFillDefault := TAlphaColor($8BFFFFFF);
  Result.ControlStrongFillDisabled := TAlphaColor($3FFFFFFF);
  Result.ControlSolidFillDefault := TAlphaColor($FF454545);
  Result.SubtleFillTransparent := TAlphaColor($00FFFFFF);
  Result.SubtleFillSecondary := TAlphaColor($0FFFFFFF);
  Result.SubtleFillTertiary := TAlphaColor($0AFFFFFF);
  Result.SubtleFillDisabled := TAlphaColor($00FFFFFF);
  Result.ControlAltFillTransparent := TAlphaColor($00FFFFFF);
  Result.ControlAltFillSecondary := TAlphaColor($19000000);
  Result.ControlAltFillTertiary := TAlphaColor($0BFFFFFF);
  Result.ControlAltFillQuarternary := TAlphaColor($12FFFFFF);
  Result.ControlAltFillDisabled := TAlphaColor($00FFFFFF);
  Result.ControlOnImageFillDefault := TAlphaColor($B31C1C1C);
  Result.ControlOnImageFillSecondary := TAlphaColor($FF1A1A1A);
  Result.ControlOnImageFillTertiary := TAlphaColor($FF131313);
  Result.ControlOnImageFillDisabled := TAlphaColor($FF1E1E1E);
  Result.AccentFillDefault := AAccent.Light2;
  Result.AccentFillSecondary := WithOpacity(AAccent.Light2, 0.9);
  Result.AccentFillTertiary := WithOpacity(AAccent.Light2, 0.8);
  Result.AccentFillDisabled := TAlphaColor($28FFFFFF);
  Result.IconAccentFill := AAccent.Light2;

  Result.ControlStrokeDefault := TAlphaColor($12FFFFFF);
  Result.ControlStrokeSecondary := TAlphaColor($18FFFFFF);
  Result.ControlStrokeOnAccentDefault := TAlphaColor($14FFFFFF);
  Result.ControlStrokeOnAccentSecondary := TAlphaColor($23000000);
  Result.ControlStrokeOnAccentTertiary := TAlphaColor($37000000);
  Result.ControlStrokeOnAccentDisabled := TAlphaColor($33000000);
  Result.ControlStrokeForStrongFillWhenOnImage := TAlphaColor($6B000000);
  Result.CardStrokeDefault := TAlphaColor($19000000);
  Result.CardStrokeDefaultSolid := TAlphaColor($FF1C1C1C);
  Result.ControlStrongStrokeDefault := TAlphaColor($8BFFFFFF);
  Result.ControlStrongStrokeDisabled := TAlphaColor($28FFFFFF);
  Result.SurfaceStrokeDefault := TAlphaColor($66757575);
  Result.SurfaceStrokeFlyout := TAlphaColor($33000000);
  Result.SurfaceStrokeInverse := TAlphaColor($0F000000);
  Result.DividerStrokeDefault := TAlphaColor($15FFFFFF);
  Result.FocusStrokeOuter := TAlphaColor($FFFFFFFF);
  Result.FocusStrokeInner := TAlphaColor($B3000000);

  Result.CardBackgroundFillDefault := TAlphaColor($0DFFFFFF);
  Result.CardBackgroundFillSecondary := TAlphaColor($08FFFFFF);
  Result.CardBackgroundFillTertiary := TAlphaColor($12FFFFFF);
  Result.SmokeFillDefault := TAlphaColor($4D000000);
  Result.LayerFillDefault := TAlphaColor($4C3A3A3A);
  Result.LayerFillAlt := TAlphaColor($0DFFFFFF);
  Result.LayerOnAcrylicFillDefault := TAlphaColor($09FFFFFF);
  Result.LayerOnAccentAcrylicFillDefault := TAlphaColor($09FFFFFF);
  Result.LayerOnMicaBaseAltFillDefault := TAlphaColor($733A3A3A);
  Result.LayerOnMicaBaseAltFillSecondary := TAlphaColor($0FFFFFFF);
  Result.LayerOnMicaBaseAltFillTertiary := TAlphaColor($FF2C2C2C);
  Result.LayerOnMicaBaseAltFillTransparent := TAlphaColor($00FFFFFF);
  Result.SolidBackgroundFillBase := TAlphaColor($FF202020);
  Result.SolidBackgroundFillSecondary := TAlphaColor($FF1C1C1C);
  Result.SolidBackgroundFillTertiary := TAlphaColor($FF282828);
  Result.SolidBackgroundFillQuarternary := TAlphaColor($FF2C2C2C);
  Result.SolidBackgroundFillQuinary := TAlphaColor($FF333333);
  Result.SolidBackgroundFillSenary := TAlphaColor($FF373737);
  Result.SolidBackgroundFillTransparent := TAlphaColor($00202020);
  Result.SolidBackgroundFillBaseAlt := TAlphaColor($FF0A0A0A);
  Result.AcrylicBackgroundFillDefaultFallback := TAlphaColor($FF2C2C2C);

  Result.SystemFillAttention := AAccent.Light2;
  Result.SystemFillSuccess := TAlphaColor($FF6CCB5F);
  Result.SystemFillCaution := TAlphaColor($FFFCE100);
  Result.SystemFillCritical := TAlphaColor($FFFF99A4);
  Result.SystemFillNeutral := TAlphaColor($8BFFFFFF);
  Result.SystemFillSolidNeutral := TAlphaColor($FF9D9D9D);
  Result.SystemFillAttentionBackground := TAlphaColor($08FFFFFF);
  Result.SystemFillSuccessBackground := TAlphaColor($FF393D1B);
  Result.SystemFillCautionBackground := TAlphaColor($FF433519);
  Result.SystemFillCriticalBackground := TAlphaColor($FF442726);
  Result.SystemFillNeutralBackground := TAlphaColor($08FFFFFF);
  Result.SystemFillSolidAttentionBackground := TAlphaColor($FF2E2E2E);
  Result.SystemFillSolidNeutralBackground := TAlphaColor($FF2E2E2E);
end;

class function TCWSFMXPalette.ForMode(const ADark: Boolean): TCWSFMXPalette;
begin
  Result := ForMode(ADark, TCWSFMXAccentColors.Current);
end;

class function TCWSFMXPalette.ForMode(const ADark: Boolean;
  const AAccent: TCWSFMXAccentColors): TCWSFMXPalette;
begin
  if ADark then
    Result := Dark(AAccent)
  else
    Result := Light(AAccent);
end;

function IsSystemDarkMode: Boolean;
{$IFDEF MSWINDOWS}
const
  PersonalizeKey = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize';
  AppsUseLightTheme = 'AppsUseLightTheme';
var
  Reg: TRegistry;
begin
  Result := False;
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly(PersonalizeKey) and Reg.ValueExists(AppsUseLightTheme) then
      Result := Reg.ReadInteger(AppsUseLightTheme) = 0;
  finally
    Reg.Free;
  end;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

function ResolveDarkMode(const ATheme: TCWSFMXTheme): Boolean;
begin
  case ATheme of
    wtLight: Result := False;
    wtDark: Result := True;
  else
    Result := IsSystemDarkMode;
  end;
end;

initialization
  {$IFDEF MSWINDOWS}
  // Not in the IDE: it would change the device list of the form designer.
  if not RunningInIDE then
  begin
    CWSFMXSyncDevices;
    DisplayWatcher := TDisplayWatcher.Create;
  end;
  {$ENDIF}

finalization
  {$IFDEF MSWINDOWS}
  DisplayWatcher.Free;
  {$ENDIF}
  FormLoadDevices.Free;

end.
