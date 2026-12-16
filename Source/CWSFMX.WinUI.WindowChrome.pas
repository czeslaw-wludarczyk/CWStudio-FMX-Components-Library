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

unit CWSFMX.WinUI.WindowChrome;

{ Platform abstraction for the custom window chrome (frame without native caption).
  The form talks only to ICWSFMXWindowChrome; the platform implementation lives in
  a separate unit (CWSFMX.WinUI.WindowChrome.Win on Windows). On platforms
  without an implementation CreateWindowChrome returns nil and the form keeps the
  native caption. }

interface

uses
  System.Types, System.UITypes, System.Classes, FMX.Forms, FMX.Graphics,
  CWSFMX.WinUI.Theme;

type
  /// <summary>What lies under a point of the custom title bar.</summary>
  TCWSFMXHitArea = (
    whaNone,       // outside the title bar
    whaClient,     // interactive control (button, edit, ...) - handled by FMX
    whaCaption,    // draggable caption area
    whaSysMenu,    // window icon - opens the system menu, double click closes
    whaMaxButton   // maximize/restore button - shows Windows 11 Snap Layouts
  );

  /// <summary>System backdrop material drawn by the OS behind the window content
  /// (Windows 11 22H2 and newer).</summary>
  TCWSFMXBackdrop = (
    wbdNone,       // solid theme color
    wbdMica,       // Mica - wallpaper tinted, the WinUI 3 default for app windows
    wbdMicaAlt,    // Mica Alt (stronger tint, used with tabbed title bars)
    wbdAcrylic     // Desktop Acrylic (blurred content behind the window)
  );

  /// <summary>Color of the one pixel window border (Windows 11).</summary>
  TCWSFMXBorderKind = (
    wbkSystem,     // OS default: accent color when "Show accent color on title bars
                   // and window borders" is on, otherwise a neutral border
    wbkNone,       // no border line
    wbkCustom      // BorderColor
  );

  /// <summary>Corner shape of the window (Windows 11).</summary>
  TCWSFMXWindowCorners = (
    wcDefault,     // OS decides (rounded for top level windows)
    wcSquare,
    wcRound,       // 8 px radius
    wcRoundSmall   // 4 px radius
  );

  /// <summary>Standard command behind a system menu entry.</summary>
  TCWSFMXSysCommandKind = (sckCustom, sckRestore, sckMove, sckSize, sckMinimize,
    sckMaximize, sckClose);

  /// <summary>What asked for the system menu.</summary>
  TCWSFMXSysMenuSource = (
    smsIcon,              // click on the window icon
    smsIconDblClick,      // double click on the window icon (classic: close)
    smsCaptionRightClick, // right click on the caption
    smsKeyboard           // Alt+Space
  );

  /// <summary>One row of a popup menu.</summary>
  TCWSFMXMenuEntry = record
    /// <summary>'&amp;' marks the accelerator character.</summary>
    Caption: string;
    ShortcutText: string;
    /// <summary>Character of the icon font, empty = none.</summary>
    Glyph: string;
    Enabled: Boolean;
    Checked: Boolean;
    IsSeparator: Boolean;
    IsDefault: Boolean;
    Kind: TCWSFMXSysCommandKind;
    /// <summary>WM_SYSCOMMAND identifier, 0 for entries that are not system commands.</summary>
    Command: Cardinal;
    /// <summary>Free for the owner of the menu.</summary>
    Tag: NativeInt;
    /// <summary>Picture shown when Glyph and IconPath are empty (not owned;
    /// the popup copies it when it opens).</summary>
    Image: TBitmap;
    /// <summary>Font of Glyph; empty = the icon font of the menu.</summary>
    GlyphFamily: string;
    /// <summary>Vector icon drawn in the text color when Glyph is empty (not
    /// owned; the popup copies it when it opens).</summary>
    IconPath: TPathData;
    /// <summary>Space of IconPath; empty = the bounds of the path.</summary>
    IconViewBox: TRectF;
    /// <summary>Accent layer of Glyph (a glyph of the same font on the same
    /// cell), drawn over it in the IconAccent color of the style.</summary>
    AccentGlyph: string;
    /// <summary>Accent layer of IconPath in the same IconViewBox (not owned;
    /// the popup copies it when it opens).</summary>
    AccentIconPath: TPathData;
    /// <summary>Moves the icon or the picture (dp), not the check mark.</summary>
    IconOffset: TPointF;
    class function Separator: TCWSFMXMenuEntry; static;
  end;

  /// <summary>Look of a popup menu: the WinUI 3 MenuFlyout.</summary>
  TCWSFMXMenuStyle = record
    Dark: Boolean;
    Background: TAlphaColor;
    Border: TAlphaColor;
    Text: TAlphaColor;
    DisabledText: TAlphaColor;
    /// <summary>Accent layer of two-tone icons of enabled items (disabled
    /// items draw it in DisabledText).</summary>
    IconAccent: TAlphaColor;
    ShortcutText: TAlphaColor;
    HoverBackground: TAlphaColor;
    PressedBackground: TAlphaColor;
    Separator: TAlphaColor;
    FontFamily: string;
    FontSize: Single;
    ShortcutFontSize: Single;
    /// <summary>Empty = Segoe Fluent Icons / Segoe MDL2 Assets.</summary>
    GlyphFontFamily: string;
    GlyphSize: Single;
    ItemHeight: Single;
    ItemCornerRadius: Single;
    /// <summary>Corner radius of the menu (OverlayCornerRadius).</summary>
    CornerRadius: Single;
    /// <summary>Drop shadow, Fluent 2 "shadow16" (used by Fluent menus):
    /// ambient 0 0 2px + key 0 8px 16px.</summary>
    Shadow: Boolean;
    ShadowAmbientOpacity: Single;
    ShadowAmbientBlur: Single;
    ShadowKeyOpacity: Single;
    ShadowKeyBlur: Single;
    ShadowKeyOffsetY: Single;
    /// <summary>Acrylic backdrop behind the menu, like the WinUI 3 MenuFlyout
    /// (Windows 11 with transparency effects on; Background otherwise).</summary>
    Acrylic: Boolean;
    /// <summary>MenuFlyout defaults (MenuFlyout_themeresources.xaml) in APalette colors.</summary>
    class function FromPalette(const APalette: TCWSFMXPalette): TCWSFMXMenuStyle; static;
  end;

  TCWSFMXMenuSelectEvent = procedure(const AIndex: Integer) of object;

  /// <summary>Callbacks from the platform chrome to the form.</summary>
  ICWSFMXWindowChromeClient = interface
    ['{6B0E7C55-2B5E-4C1E-9C7B-6F0A3E2D9A11}']
    /// <param name="AClientPoint">Point in logical (dp) form client coordinates.</param>
    function ChromeHitTest(const AClientPoint: TPointF): TCWSFMXHitArea;
    procedure ChromeActiveChanged(const AActive: Boolean);
    procedure ChromeMaximizedChanged(const AMaximized: Boolean);
    procedure ChromeMaxButtonState(const AHover, APressed: Boolean);
    procedure ChromeMaxButtonClick;
    procedure ChromeCaptionChanged;
    /// <summary>App theme (light / dark) or accent color changed in the OS.</summary>
    procedure ChromeSystemThemeChanged;
    /// <summary>The user asked for the system menu. Return True when the client
    /// shows its own menu (or handled the request); False lets the OS show the
    /// native one.</summary>
    /// <param name="AScreenPoint">Mouse position in screen pixels (right click only).</param>
    function ChromeSystemMenuRequest(const ASource: TCWSFMXSysMenuSource;
      const AScreenPoint: TPoint): Boolean;
  end;

  /// <summary>Custom window frame attached to a native window.</summary>
  ICWSFMXWindowChrome = interface
    ['{0D3F51A4-6C0B-4E5B-8E5D-2B7C1E4F8A22}']
    /// <summary>Hooks the current native window of the form. Safe to call repeatedly.</summary>
    procedure Attach;
    /// <summary>Unhooks the native window without touching its frame. Normally not needed:
    /// the hook removes itself on WM_NCDESTROY, so the custom frame stays until the
    /// window is gone (no native caption flash while closing).</summary>
    procedure Detach;
    /// <summary>Stops all callbacks to the client (call when the form is being destroyed).
    /// The window keeps the custom frame until it is destroyed.</summary>
    procedure DisconnectClient;
    function IsAttached: Boolean;
    function IsMaximized: Boolean;
    procedure Minimize;
    procedure ToggleMaximize;
    /// <summary>Tells the OS to draw frame/border/backdrop in dark or light mode.</summary>
    procedure SetDarkMode(const ADark: Boolean);
    /// <summary>System backdrop behind the content. The content must be drawn
    /// with a transparent background for the backdrop to show.</summary>
    procedure SetBackdrop(const ABackdrop: TCWSFMXBackdrop);
    /// <summary>True when the OS can draw ABackdrop for this window.</summary>
    function IsBackdropSupported(const ABackdrop: TCWSFMXBackdrop): Boolean;
    procedure SetBorder(const AKind: TCWSFMXBorderKind; const AColor: TAlphaColor);
    procedure SetCorners(const ACorners: TCWSFMXWindowCorners);

    /// <summary>Entries of the window system menu with their current enabled state.
    /// AUseSystemCaptions = True reads captions, order and application defined
    /// entries from the OS (localized).</summary>
    function GetSystemMenuEntries(const AUseSystemCaptions: Boolean): TArray<TCWSFMXMenuEntry>;
    /// <summary>Executes a system command (WM_SYSCOMMAND on Windows).</summary>
    procedure SysCommand(const ACommand: Cardinal);
    /// <summary>Logical (dp) client point -> screen pixels.</summary>
    function ClientToScreenPixels(const AClientPoint: TPointF): TPoint;
    /// <summary>Shows a themed popup menu that does not take the focus from the window.
    /// AOnSelect gets the index in AEntries after the menu closed.</summary>
    procedure ShowPopupMenu(const AEntries: TArray<TCWSFMXMenuEntry>; const AStyle: TCWSFMXMenuStyle;
      const AScreenPoint: TPoint; const AKeyboardCues: Boolean;
      const AOnSelect: TCWSFMXMenuSelectEvent; const AOnClosed: TNotifyEvent);
    procedure ClosePopupMenu;
    function IsPopupMenuVisible: Boolean;
    /// <summary>True right after the popup menu was dismissed: the click that
    /// closed it must not open it again.</summary>
    function PopupMenuJustClosed: Boolean;
  end;

const
  { Segoe Fluent Icons / Segoe MDL2 Assets glyphs of the system commands. }
  WinUIGlyphSysRestore  = #$E923;
  WinUIGlyphSysMove     = #$E7C2;
  WinUIGlyphSysSize     = #$E740;
  WinUIGlyphSysMinimize = #$E921;
  WinUIGlyphSysMaximize = #$E922;
  WinUIGlyphSysClose    = #$E8BB;
  WinUIGlyphCheckMark   = #$E73E;

  { Default sizes of the themed popup menu (dp). }
  WinUIMenuDefaultFontSize = 12;
  WinUIMenuDefaultGlyphSize = 12;
  WinUIMenuDefaultItemHeight = 24;

/// <summary>Returns the chrome implementation for the current platform or nil when unsupported.</summary>
function CreateWindowChrome(const AForm: TCommonCustomForm;
  const AClient: ICWSFMXWindowChromeClient): ICWSFMXWindowChrome;

/// <summary>Loads the application icon (what a normal form shows in its caption)
/// into ABitmap at ASize x ASize pixels. ADesigning = True loads the generic
/// application icon, because in the Form Designer the running executable is the IDE.
/// Returns False when the platform has no application icon.</summary>
function LoadApplicationIcon(const ABitmap: TBitmap; const ASize: Integer;
  const ADesigning: Boolean): Boolean;

/// <summary>Glyph of a standard system command, empty for sckCustom.</summary>
function SysCommandGlyph(const AKind: TCWSFMXSysCommandKind): string;

implementation

{$IFDEF MSWINDOWS}
uses
  CWSFMX.WinUI.WindowChrome.Win;
{$ENDIF}

function CreateWindowChrome(const AForm: TCommonCustomForm;
  const AClient: ICWSFMXWindowChromeClient): ICWSFMXWindowChrome;
begin
{$IFDEF MSWINDOWS}
  Result := TCWSFMXWindowChromeWin.Create(AForm, AClient);
{$ELSE}
  Result := nil;
{$ENDIF}
end;

function LoadApplicationIcon(const ABitmap: TBitmap; const ASize: Integer;
  const ADesigning: Boolean): Boolean;
begin
{$IFDEF MSWINDOWS}
  Result := LoadWindowsAppIcon(ABitmap, ASize, ADesigning);
{$ELSE}
  Result := False;
{$ENDIF}
end;

function SysCommandGlyph(const AKind: TCWSFMXSysCommandKind): string;
begin
  case AKind of
    sckRestore: Result := WinUIGlyphSysRestore;
    sckMove: Result := WinUIGlyphSysMove;
    sckSize: Result := WinUIGlyphSysSize;
    sckMinimize: Result := WinUIGlyphSysMinimize;
    sckMaximize: Result := WinUIGlyphSysMaximize;
    sckClose: Result := WinUIGlyphSysClose;
  else
    Result := '';
  end;
end;

{ TCWSFMXMenuEntry }

class function TCWSFMXMenuEntry.Separator: TCWSFMXMenuEntry;
begin
  Result := Default(TCWSFMXMenuEntry);
  Result.IsSeparator := True;
end;

{ TCWSFMXMenuStyle }

class function TCWSFMXMenuStyle.FromPalette(const APalette: TCWSFMXPalette): TCWSFMXMenuStyle;
begin
  Result.Dark := APalette.IsDark;
  // MenuFlyoutPresenterBackground is acrylic in WinUI; this is its fallback color.
  Result.Background := APalette.AcrylicBackgroundFillDefaultFallback;
  Result.Border := APalette.SurfaceStrokeFlyout;
  Result.Text := APalette.TextFillPrimary;
  Result.DisabledText := APalette.TextFillDisabled;
  Result.IconAccent := APalette.IconAccentFill;
  Result.ShortcutText := APalette.TextFillSecondary;
  Result.HoverBackground := APalette.SubtleFillSecondary;
  Result.PressedBackground := APalette.SubtleFillTertiary;
  Result.Separator := APalette.DividerStrokeDefault;
  Result.FontFamily := 'Segoe UI';
  // Size of the Windows system menu (Segoe UI 9 pt); WinUI MenuFlyout uses 14.
  Result.FontSize := WinUIMenuDefaultFontSize;
  Result.ShortcutFontSize := WinUIMenuDefaultFontSize;
  Result.GlyphFontFamily := '';
  Result.GlyphSize := WinUIMenuDefaultGlyphSize;
  Result.ItemHeight := WinUIMenuDefaultItemHeight;
  Result.ItemCornerRadius := WinUIControlCornerRadius;   // ControlCornerRadius
  Result.CornerRadius := WinUIOverlayCornerRadius;       // OverlayCornerRadius
  Result.Shadow := True;
  // The same shadow as WinUIFlyoutShadow (measured on WinUI Gallery): one
  // short key layer, no ambient layer.
  Result.ShadowAmbientBlur := 0;
  Result.ShadowAmbientOpacity := 0;
  Result.ShadowKeyBlur := 8;
  Result.ShadowKeyOffsetY := 4;
  Result.Acrylic := True; // MenuFlyoutPresenterBackground is acrylic
  if APalette.IsDark then
    Result.ShadowKeyOpacity := 0.24
  else
    Result.ShadowKeyOpacity := 0.11;
end;

end.
