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

unit CWSFMX.WinUI.PopupWindow.Win;

{ Shared window of the WinUI 3 flyouts on Windows: a native popup that never
  takes the activation from its owner (the title bar of the owner stays
  "active"), painted with the FMX canvas.

  TCWSFMXCustomPopupWin holds everything that a MenuFlyout
  (CWSFMX.WinUI.MenuPopup.Win) and the drop down list of a ComboBox
  (CWSFMX.WinUI.ListPopup.Win) share:

  - Layered window with per-pixel alpha: the rounded corners, the 1 px border
    and the drop shadow are drawn here, so the shadow is the small Fluent
    flyout shadow and not the large shadow DWM gives top level windows.
    Fully transparent pixels let the mouse through; a click on the shadow
    closes the popup.
  - The window is WS_EX_NOACTIVATE, so keyboard input still goes to the owner:
    a thread keyboard hook handles the keys while the popup is open, a thread
    mouse hook closes it on a click elsewhere and feeds the wheel to the popup
    while the pointer is over it.
  - An item is chosen on button UP, like a native menu. That matters for
    SC_MOVE / SC_SIZE: their modal loops would take a pending button-up as
    "drag finished".

  A descendant supplies the content: Measure (surface size, item rects and the
  shadow margin), RenderContent (the pixels of the surface), ShadowLayers and
  SurfaceCornerRadius. It then calls ShowAt to put the window on screen.

  Acrylic backdrop (PrepareBackdrop, Windows 11 with transparency effects on):
  the window is not layered but a plain popup with the acrylic blur of the
  accent policy (SetWindowCompositionAttribute). The DWM backdrop types
  (DWMWA_SYSTEMBACKDROP_TYPE) cannot be used: a WS_EX_NOACTIVATE window is
  never active and DWM shows their solid inactive fallback. The tint of the
  acrylic is the background color of the surface (the GradientColor of the
  accent; its RGB sets the look, its alpha hardly matters and an RGB of 0
  gives a black surface). The content is painted on a transparent background
  (SurfaceFill) and blitted with its premultiplied alpha in WM_PAINT; DWM
  blends it over the acrylic. DWM rounds the corners and draws the shadow;
  there is no shadow margin. }

interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, System.SysUtils,
  System.Classes, FMX.Types, FMX.Graphics, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.Graphics;

type
  /// <summary>Base of the themed popup windows of the library. One popup of a
  /// process is open at a time; opening another closes the previous one.</summary>
  TCWSFMXCustomPopupWin = class
  protected
    FWnd: HWND;
    /// <summary>Rect of every item in surface pixels.</summary>
    FItemRects: TArray<TRectF>;
    FScale: Single;
    // Surface (pixels) and the transparent space around it for the shadow.
    FWidth: Integer;
    FHeight: Integer;
    FMargin: Integer;
    // Coverage of the rounded surface shape (0..1) per surface pixel.
    FMask: TArray<Single>;
    // Shadow opacity (0..255) per window pixel.
    FShadow: TArray<Byte>;
    // Rendered content, premultiplied BGRA, FWidth x FHeight.
    FContent: TBytes;
    FHot: Integer;
    FPressed: Integer;
    FTrackingLeave: Boolean;
    FWasClosed: Boolean;
    FClosedTick: Cardinal;
    /// <summary>The popup was closed by a click outside it, so the owner of
    /// that click must not take it as a request to open the popup again.</summary>
    FCloseByClick: Boolean;
    /// <summary>A level of a cascade (a submenu): the root of the cascade owns the
    /// hooks and the keyboard, so this window installs none.</summary>
    FChained: Boolean;
    /// <summary>The window has the acrylic backdrop (see PrepareBackdrop).</summary>
    FAcrylic: Boolean;
    FAcrylicTint: TAlphaColor;
    /// <summary>The window is WS_EX_TOPMOST (see Topmost).</summary>
    FTopmost: Boolean;
    FOnSelect: TCWSFMXMenuSelectEvent;
    FOnClosed: TNotifyEvent;
    /// <summary>ADesignValue in surface pixels (design value x DPI scale).</summary>
    function S(const AValue: Single): Single; inline;
    function WindowWidth: Integer; inline;
    function WindowHeight: Integer; inline;

    { Supplied by the descendant }
    /// <summary>Fills FWidth, FHeight, FItemRects and FMargin.</summary>
    procedure Measure; virtual; abstract;
    /// <summary>Paints the surface into FContent (FWidth x FHeight BGRA).</summary>
    procedure RenderContent; virtual; abstract;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>; virtual; abstract;
    /// <summary>Corner radius of the surface, in design units.</summary>
    function SurfaceCornerRadius: Single; virtual; abstract;
    function HasShadow: Boolean; virtual;
    function ItemCount: Integer; virtual;
    /// <summary>True when the item can be chosen (enabled, not a separator).</summary>
    function IsSelectable(const AIndex: Integer): Boolean; virtual;

    { Window }
    procedure BuildMaskAndShadow;
    procedure Present;
    /// <summary>Blits the content (acrylic window) into ADC.</summary>
    procedure PaintSurface(const ADC: HDC);
    /// <summary>Asks for the acrylic backdrop; it is used only where the system
    /// can show it (AcrylicAvailable). Call before Measure: an acrylic window
    /// has no shadow margin (FMargin must stay 0, see OwnShadow).</summary>
    /// <param name="ATint">Background color of the surface; the tint of the acrylic.</param>
    procedure PrepareBackdrop(const AAcrylic: Boolean; const ATint: TAlphaColor);
    /// <summary>True when the shadow is drawn here (and needs FMargin); false
    /// for no shadow and for the acrylic window, whose shadow DWM draws.</summary>
    function OwnShadow: Boolean;
    /// <summary>Background to clear the surface with: AColor, or transparent
    /// over the acrylic (which carries AColor as its tint).</summary>
    function SurfaceFill(const AColor: TAlphaColor): TAlphaColor;
    procedure Redraw;
    function InsideSurface(const AX, AY: Integer): Boolean;
    /// <summary>Index of the item at a point in surface pixels, -1 for none.</summary>
    function ItemAt(const AX, AY: Integer): Integer; virtual;
    procedure SetHot(const AIndex: Integer);
    procedure MoveHot(const ADelta: Integer);
    procedure HotEdge(const AFirst: Boolean);
    procedure Select(const AIndex: Integer); virtual;
    /// <summary>Scale of the owner window; call before Measure.</summary>
    procedure PrepareScale(const AOwnerWnd: HWND);
    /// <summary>Creates and shows the window with its surface top left corner at
    /// AScreenPoint (screen pixels), moved to stay on the monitor. Call after
    /// Measure and BuildMaskAndShadow.</summary>
    procedure ShowAt(const AOwnerWnd: HWND; const AScreenPoint: TPoint);
    /// <summary>Lets the descendant move the surface before it is shown (the
    /// drop down of a ComboBox keeps its box covered). AWork is the work area
    /// of the monitor.</summary>
    procedure AdjustPosition(var APoint: TPoint; const AWork: TRect); virtual;
    /// <summary>True for the window of this popup and, in a cascade, for the windows of
    /// its submenus: a click on them is not a click outside.</summary>
    function OwnsWindow(const AWnd: HWND): Boolean; virtual;
    procedure InstallHooks;
    procedure RemoveHooks;
    function WndProc(const AMsg: UINT; const AWParam: WPARAM; const ALParam: LPARAM): LRESULT; virtual;
    /// <summary>True when the key was handled (and must not reach the owner).</summary>
    function HandleKey(const AKey: Word): Boolean; virtual;
    /// <summary>True lets the key (down and up) through to the focused
    /// control of the owner: a list under a text box that keeps typing (the
    /// AutoSuggestBox). False here: a popup owns the keyboard.</summary>
    function PassKey(const AKey: Word): Boolean; virtual;
    /// <summary>Wheel over the popup. True when it was used (and swallowed).</summary>
    function HandleWheel(const ADelta: Integer): Boolean; virtual;
  public
    destructor Destroy; override;
    procedure Close; virtual;
    function Visible: Boolean;
    /// <summary>True for a short moment after the popup was closed: the click
    /// that closed it must not open it again.</summary>
    function JustClosed: Boolean;
    /// <summary>The window opens topmost (WS_EX_TOPMOST), above the topmost
    /// windows of the system: the menu of a notification area icon, which has
    /// to show over the task bar and the overflow flyout of the hidden icons.
    /// Off for the flyouts inside the application, which would otherwise float
    /// over other applications. Read when the window is shown.</summary>
    property Topmost: Boolean read FTopmost write FTopmost;
    property OnSelect: TCWSFMXMenuSelectEvent read FOnSelect write FOnSelect;
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
  end;

const
  DwmaWindowCornerPreference = 33;
  DwmCornerDoNotRound = 1;

/// <summary>True on Windows 11 or newer.</summary>
function IsWindows11: Boolean;
/// <summary>True when a popup can show the acrylic backdrop: Windows 11 with
/// the transparency effects of the personalization settings on.</summary>
function AcrylicAvailable: Boolean;
/// <summary>Width of AText in a font, in pixels.</summary>
function MeasureTextWidth(const AText, AFamily: string; const ASize: Single): Single;
/// <summary>Draws AText vertically centered in ARect. AUnderlineIndex underlines
/// one character (the accelerator of a menu caption).</summary>
procedure DrawTextIn(const ACanvas: TCanvas; const ARect: TRectF; const AText, AFamily: string;
  const ASize: Single; const AColor: TAlphaColor; const AAlign: TTextAlign;
  const AUnderlineIndex: Integer = -1);
/// <summary>Vertical extent of the visible pixels ("ink") of AText drawn
/// vertically centered in a box, relative to the middle of that box.</summary>
function InkRange(const AText, AFamily: string; const ASize: Single; out ATop, ABottom: Single): Boolean;
/// <summary>Anti-aliased coverage (0..1) of the pixel centered at AX, AY by a
/// rounded rectangle.</summary>
function RoundRectCoverage(const AX, AY: Single; const ARect: TRectF; const ARadius: Single): Single;
/// <summary>Segoe Fluent Icons on Windows 11, Segoe MDL2 Assets before it.</summary>
function DefaultGlyphFamily: string;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.Math, Winapi.DwmApi, Winapi.MultiMon, FMX.TextLayout;

const
  PopupClassName = 'CWSFMX.WinUI.Popup';
  // Same window procedure, with the system drop shadow (acrylic windows).
  PopupShadowClassName = 'CWSFMX.WinUI.PopupShadow';
  ReopenGuardMs = 250;
  FirstWindows11Build = 22000;

  DwmaBorderColor = 34;
  DwmColorNone = $FFFFFFFE;
  DwmCornerRound = 2;
  DwmCornerRoundSmall = 3;
  // DWMWCP_ROUNDSMALL is 4 px; above that DWMWCP_ROUND (8 px) is closer.
  SmallCornerLimit = 6;
  WcaAccentPolicy = 19;
  AccentEnableAcrylicBlurBehind = 4;
  AccentDrawAllBorders = 2;
  { Alpha of the GradientColor. Measured on Windows 11 over a red background:
    $40 to $FF with the light fallback color all give a near white surface
    with a faint red; a tiny alpha ($01) gives a flat gray instead. }
  AcrylicTintAlpha = $CC;
  PersonalizeKey = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize';

type
  TAccentPolicy = record
    AccentState: DWORD;
    AccentFlags: DWORD;
    GradientColor: DWORD;
    AnimationId: DWORD;
  end;
  TWindowCompositionAttribData = record
    Attribute: DWORD;
    Data: Pointer;
    SizeOfData: ULONG;
  end;
  TSetWindowCompositionAttribute = function(AWnd: HWND;
    var AData: TWindowCompositionAttribData): BOOL; stdcall;

var
  GClassRegistered: Boolean = False;
  GShadowClassRegistered: Boolean = False;
  GActive: TCWSFMXCustomPopupWin = nil;
  GMouseHook: HHOOK = 0;
  GKeyHook: HHOOK = 0;
  GForegroundHook: THandle = 0;
  GSetWindowCompositionAttribute: Pointer = nil;
  GCompositionLoaded: Boolean = False;

function IsWindows11: Boolean;
begin
  Result := TOSVersion.Check(10) and (TOSVersion.Build >= FirstWindows11Build);
end;

function SetWindowCompositionAttributeProc: Pointer;
begin
  // Undocumented user32 export: looked up, never linked.
  if not GCompositionLoaded then
  begin
    GCompositionLoaded := True;
    GSetWindowCompositionAttribute := GetProcAddress(GetModuleHandle(user32),
      'SetWindowCompositionAttribute');
  end;
  Result := GSetWindowCompositionAttribute;
end;

function TransparencyEffectsOn: Boolean;
var
  Key: HKEY;
  Value, ValueType, Size: DWORD;
begin
  Result := True;
  if RegOpenKeyEx(HKEY_CURRENT_USER, PersonalizeKey, 0, KEY_READ, Key) <> ERROR_SUCCESS then
    Exit;
  try
    Size := SizeOf(Value);
    if (RegQueryValueEx(Key, 'EnableTransparency', nil, @ValueType, @Value, @Size) = ERROR_SUCCESS) and
      (ValueType = REG_DWORD) then
      Result := Value <> 0;
  finally
    RegCloseKey(Key);
  end;
end;

function AcrylicAvailable: Boolean;
begin
  Result := IsWindows11 and (SetWindowCompositionAttributeProc <> nil) and TransparencyEffectsOn;
end;

function DefaultGlyphFamily: string;
begin
  if IsWindows11 then
    Result := 'Segoe Fluent Icons'
  else
    Result := 'Segoe MDL2 Assets';
end;

function MeasureTextWidth(const AText, AFamily: string; const ASize: Single): Single;
var
  Layout: TTextLayout;
begin
  if AText = '' then
    Exit(0);
  Layout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    Layout.BeginUpdate;
    try
      Layout.Text := AText;
      Layout.Font.Family := AFamily;
      Layout.Font.Size := ASize;
      Layout.WordWrap := False;
      Layout.MaxSize := TPointF.Create(10000, 1000);
    finally
      Layout.EndUpdate;
    end;
    Result := Layout.TextWidth;
  finally
    Layout.Free;
  end;
end;

procedure DrawTextIn(const ACanvas: TCanvas; const ARect: TRectF; const AText, AFamily: string;
  const ASize: Single; const AColor: TAlphaColor; const AAlign: TTextAlign;
  const AUnderlineIndex: Integer = -1);
var
  Layout: TTextLayout;
  UnderlineFont: TFont;
begin
  if (AText = '') or (ARect.Width <= 0) then
    Exit;
  UnderlineFont := nil;
  Layout := TTextLayoutManager.DefaultTextLayout.Create(ACanvas);
  try
    Layout.BeginUpdate;
    try
      Layout.Text := AText;
      Layout.Font.Family := AFamily;
      Layout.Font.Size := ASize;
      Layout.Color := AColor;
      Layout.WordWrap := False;
      Layout.Trimming := TTextTrimming.Character;
      Layout.HorizontalAlign := AAlign;
      Layout.VerticalAlign := TTextAlign.Center;
      Layout.TopLeft := ARect.TopLeft;
      Layout.MaxSize := TPointF.Create(ARect.Width, ARect.Height);
      if (AUnderlineIndex >= 0) and (AUnderlineIndex < Length(AText)) then
      begin
        UnderlineFont := TFont.Create;
        UnderlineFont.Family := AFamily;
        UnderlineFont.Size := ASize;
        UnderlineFont.Style := [TFontStyle.fsUnderline];
        Layout.AddAttribute(TTextRange.Create(AUnderlineIndex, 1),
          TTextAttribute.Create(UnderlineFont, AColor));
      end;
    finally
      Layout.EndUpdate;
    end;
    Layout.RenderLayout(ACanvas);
  finally
    Layout.Free;
    UnderlineFont.Free;
  end;
end;

function InkRange(const AText, AFamily: string; const ASize: Single; out ATop, ABottom: Single): Boolean;
const
  InkAlphaThreshold = 64;
var
  Bitmap: TBitmap;
  Data: TBitmapData;
  W, H, X, Y, FirstRow, LastRow: Integer;
  RowHasInk: Boolean;
begin
  Result := False;
  ATop := 0;
  ABottom := 0;
  if (AText = '') or (ASize <= 0) then
    Exit;
  H := Ceil(ASize * 3);
  W := Ceil(ASize * 2 * Max(1, Length(AText)) + 4);
  Bitmap := TBitmap.Create(W, H);
  try
    if not Bitmap.Canvas.BeginScene then
      Exit;
    try
      Bitmap.Canvas.Clear(TAlphaColorRec.Null);
      DrawTextIn(Bitmap.Canvas, TRectF.Create(0, 0, W, H), AText, AFamily, ASize,
        TAlphaColorRec.Black, TTextAlign.Center);
    finally
      Bitmap.Canvas.EndScene;
    end;
    if not Bitmap.Map(TMapAccess.Read, Data) then
      Exit;
    try
      FirstRow := -1;
      LastRow := -1;
      for Y := 0 to H - 1 do
      begin
        RowHasInk := False;
        for X := 0 to W - 1 do
          if TAlphaColorRec(Data.GetPixel(X, Y)).A >= InkAlphaThreshold then
          begin
            RowHasInk := True;
            Break;
          end;
        if RowHasInk then
        begin
          if FirstRow < 0 then
            FirstRow := Y;
          LastRow := Y;
        end;
      end;
    finally
      Bitmap.Unmap(Data);
    end;
    if FirstRow < 0 then
      Exit;
    ATop := FirstRow - H / 2;
    ABottom := LastRow + 1 - H / 2;
    Result := True;
  finally
    Bitmap.Free;
  end;
end;

function RoundRectCoverage(const AX, AY: Single; const ARect: TRectF; const ARadius: Single): Single;
var
  DX, DY, Distance: Single;
begin
  DX := Max(Max(ARect.Left + ARadius - AX, AX - (ARect.Right - ARadius)), 0);
  DY := Max(Max(ARect.Top + ARadius - AY, AY - (ARect.Bottom - ARadius)), 0);
  if (DX > 0) and (DY > 0) then
    Distance := Sqrt(DX * DX + DY * DY) - ARadius
  else
    Distance := Max(DX, DY) - ARadius;
  Result := EnsureRange(0.5 - Distance, 0, 1);
end;

function PopupWndProc(hWnd: HWND; uMsg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  Popup: TCWSFMXCustomPopupWin;
begin
  Popup := TCWSFMXCustomPopupWin(GetWindowLongPtr(hWnd, GWLP_USERDATA));
  if (Popup <> nil) and (Popup.FWnd = hWnd) then
    Result := Popup.WndProc(uMsg, wParam, lParam)
  else
    Result := DefWindowProc(hWnd, uMsg, wParam, lParam);
end;

procedure RegisterPopupClass;
var
  WndClass: TWndClassEx;
begin
  if GClassRegistered and GShadowClassRegistered then
    Exit;
  FillChar(WndClass, SizeOf(WndClass), 0);
  WndClass.cbSize := SizeOf(WndClass);
  WndClass.lpfnWndProc := @PopupWndProc;
  WndClass.hInstance := HInstance;
  WndClass.hCursor := LoadCursor(0, IDC_ARROW);
  if not GClassRegistered then
  begin
    WndClass.lpszClassName := PopupClassName;
    GClassRegistered := RegisterClassEx(WndClass) <> 0;
  end;
  if not GShadowClassRegistered then
  begin
    WndClass.style := CS_DROPSHADOW;
    WndClass.lpszClassName := PopupShadowClassName;
    GShadowClassRegistered := RegisterClassEx(WndClass) <> 0;
  end;
end;

type
  PMouseHookStructEx = ^TMouseHookStructEx;
  TMouseHookStructEx = record
    Base: TMouseHookStruct;
    mouseData: DWORD;
  end;

function MouseHookProc(nCode: Integer; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  Hook: HHOOK;
  Wheel: Integer;
begin
  Hook := GMouseHook;
  if (nCode = HC_ACTION) and (GActive <> nil) then
    case wParam of
      WM_MOUSEWHEEL, WM_MOUSEHWHEEL:
        if GActive.OwnsWindow(PMouseHookStruct(lParam).hwnd) then
        begin
          // The owner never sees a wheel that belongs to the open popup.
          if wParam = WM_MOUSEWHEEL then
          begin
            Wheel := SmallInt(HiWord(PMouseHookStructEx(lParam).mouseData));
            if GActive.HandleWheel(Wheel) then
              Exit(1);
          end;
          Exit(1);
        end
        else
          GActive.Close;

      WM_LBUTTONDOWN, WM_RBUTTONDOWN, WM_MBUTTONDOWN, WM_XBUTTONDOWN,
      WM_LBUTTONDBLCLK, WM_RBUTTONDBLCLK, WM_MBUTTONDBLCLK,
      WM_NCLBUTTONDOWN, WM_NCRBUTTONDOWN, WM_NCMBUTTONDOWN, WM_NCXBUTTONDOWN,
      WM_NCLBUTTONDBLCLK, WM_NCRBUTTONDBLCLK, WM_NCMBUTTONDBLCLK:
        // The click goes on to its window, like with a native menu.
        if not GActive.OwnsWindow(PMouseHookStruct(lParam).hwnd) then
        begin
          { The owner is about to see this very click: it closed the popup,
            so it must not open it again. JustClosed hands that out once. }
          GActive.FCloseByClick := True;
          GActive.Close;
        end;
    end;
  Result := CallNextHookEx(Hook, nCode, wParam, lParam);
end;

procedure ForegroundEventProc(AHook: THandle; AEvent: DWORD; AWnd: HWND;
  AObject, AChild: Longint; AThread, ATime: DWORD); stdcall;
begin
  // Out of context: called from this thread's message loop. Only other
  // processes are reported (WINEVENT_SKIPOWNPROCESS).
  if GActive <> nil then
    GActive.Close;
end;

function KeyHookProc(nCode: Integer; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
const
  KeyUpBit = 31;   // transition state: 1 = key is being released
  AltDownBit = 29; // context code: 1 = Alt is held
var
  Hook: HHOOK;
begin
  Hook := GKeyHook;
  if (nCode <> HC_ACTION) or (GActive = nil) then
    Exit(CallNextHookEx(Hook, nCode, wParam, lParam));

  case Word(wParam) of
    // Modifiers pass untouched: a swallowed key-up would leave them "stuck".
    VK_SHIFT, VK_CONTROL, VK_MENU, VK_LWIN, VK_RWIN:
      Exit(CallNextHookEx(Hook, nCode, wParam, lParam));
  end;

  if GActive.PassKey(Word(wParam)) then
    Exit(CallNextHookEx(Hook, nCode, wParam, lParam));

  // Key-up is swallowed, never acted on. Tested before the Alt check: releasing
  // Space after Alt+Space still reports Alt and would close the fresh popup.
  if ((lParam shr KeyUpBit) and 1) = 1 then
    Exit(1);

  // Alt+F4, Alt+Tab, Alt+Space again: close and let the key through.
  if ((lParam shr AltDownBit) and 1) = 1 then
  begin
    GActive.Close;
    Exit(CallNextHookEx(Hook, nCode, wParam, lParam));
  end;

  GActive.HandleKey(Word(wParam));
  Result := 1;
end;

{ TCWSFMXCustomPopupWin }

destructor TCWSFMXCustomPopupWin.Destroy;
begin
  FOnSelect := nil;
  FOnClosed := nil;
  Close;
  inherited;
end;

function TCWSFMXCustomPopupWin.S(const AValue: Single): Single;
begin
  Result := AValue * FScale;
end;

function TCWSFMXCustomPopupWin.WindowWidth: Integer;
begin
  Result := FWidth + 2 * FMargin;
end;

function TCWSFMXCustomPopupWin.WindowHeight: Integer;
begin
  Result := FHeight + 2 * FMargin;
end;

function TCWSFMXCustomPopupWin.HasShadow: Boolean;
begin
  Result := True;
end;

function TCWSFMXCustomPopupWin.ItemCount: Integer;
begin
  Result := Length(FItemRects);
end;

function TCWSFMXCustomPopupWin.IsSelectable(const AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < ItemCount);
end;

function TCWSFMXCustomPopupWin.Visible: Boolean;
begin
  Result := FWnd <> 0;
end;

function TCWSFMXCustomPopupWin.JustClosed: Boolean;
begin
  { Only the click that dismissed the popup is swallowed, and only once: the
    owner asks here while handling that very click. A time window alone would
    also swallow the next click of someone clicking quickly, which is why the
    flag is taken away here instead of waiting for the window to run out. The
    window only drops a flag nobody came to fetch, after a click that
    dismissed the popup somewhere else. }
  Result := FWasClosed and FCloseByClick and (GetTickCount - FClosedTick < ReopenGuardMs);
  if Result then
  begin
    FCloseByClick := False;
    FWasClosed := False;
  end;
end;

procedure TCWSFMXCustomPopupWin.PrepareScale(const AOwnerWnd: HWND);
var
  Dpi: UINT;
begin
  Dpi := 0;
  if TOSVersion.Check(10) and (AOwnerWnd <> 0) then
    Dpi := GetDpiForWindow(AOwnerWnd);
  if Dpi = 0 then
    FScale := 1
  else
    FScale := Dpi / 96;
end;

procedure TCWSFMXCustomPopupWin.BuildMaskAndShadow;
var
  X, Y, W, H: Integer;
  Radius: Single;
  Surface: TRectF;
  Alpha: TArray<Single>;
begin
  Radius := S(SurfaceCornerRadius);

  SetLength(FMask, FWidth * FHeight);
  for Y := 0 to FHeight - 1 do
    for X := 0 to FWidth - 1 do
      FMask[Y * FWidth + X] := RoundRectCoverage(X + 0.5, Y + 0.5,
        TRectF.Create(0, 0, FWidth, FHeight), Radius);

  W := WindowWidth;
  H := WindowHeight;
  SetLength(FShadow, W * H);
  FillChar(FShadow[0], Length(FShadow), 0);
  if not OwnShadow then
    Exit;

  // The same Gaussian shadow as every other shadow of the library
  // (BoxShadowAlpha), in window pixels.
  Surface := TRectF.Create(FMargin, FMargin, FMargin + FWidth, FMargin + FHeight);
  Alpha := BoxShadowAlpha(W, H, Surface, Radius, ShadowLayers);
  for X := 0 to W * H - 1 do
    FShadow[X] := EnsureRange(Round(Alpha[X] * 255), 0, 255);
end;

procedure TCWSFMXCustomPopupWin.Present;
var
  W, H, X, Y, MX, MY, Src, Dst: Integer;
  Info: TBitmapInfo;
  Bits: PByte;
  Dib: HBITMAP;
  DC, ScreenDC: HDC;
  OldObj: HGDIOBJ;
  Size: TSize;
  Origin: TPoint;
  Blend: TBlendFunction;
  Cover, Shadow: Single;
begin
  if (FWnd = 0) or (Length(FContent) < FWidth * FHeight * 4) then
    Exit;
  if FAcrylic then
  begin
    // Not layered: the content goes on screen in WM_PAINT.
    InvalidateRect(FWnd, nil, False);
    UpdateWindow(FWnd);
    Exit;
  end;
  W := WindowWidth;
  H := WindowHeight;

  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
  Info.bmiHeader.biWidth := W;
  Info.bmiHeader.biHeight := -H; // top-down
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Info.bmiHeader.biCompression := BI_RGB;
  ScreenDC := GetDC(0);
  DC := CreateCompatibleDC(ScreenDC);
  try
    Dib := CreateDIBSection(DC, Info, DIB_RGB_COLORS, Pointer(Bits), 0, 0);
    if (Dib = 0) or (Bits = nil) then
      Exit;
    OldObj := SelectObject(DC, Dib);
    try
      // Premultiplied BGRA: the content over the black shadow.
      for Y := 0 to H - 1 do
        for X := 0 to W - 1 do
        begin
          Dst := (Y * W + X) * 4;
          Shadow := FShadow[Y * W + X];
          MX := X - FMargin;
          MY := Y - FMargin;
          if (MX >= 0) and (MX < FWidth) and (MY >= 0) and (MY < FHeight) then
            Cover := FMask[MY * FWidth + MX]
          else
            Cover := 0;
          if Cover > 0 then
          begin
            Src := (MY * FWidth + MX) * 4;
            Bits[Dst] := Round(FContent[Src] * Cover);
            Bits[Dst + 1] := Round(FContent[Src + 1] * Cover);
            Bits[Dst + 2] := Round(FContent[Src + 2] * Cover);
            Bits[Dst + 3] := Round(FContent[Src + 3] * Cover + Shadow * (1 - Cover));
          end
          else
          begin
            Bits[Dst] := 0;
            Bits[Dst + 1] := 0;
            Bits[Dst + 2] := 0;
            Bits[Dst + 3] := Round(Shadow);
          end;
        end;

      Size.cx := W;
      Size.cy := H;
      Origin := TPoint.Zero;
      Blend.BlendOp := AC_SRC_OVER;
      Blend.BlendFlags := 0;
      Blend.SourceConstantAlpha := 255;
      Blend.AlphaFormat := AC_SRC_ALPHA;
      UpdateLayeredWindow(FWnd, ScreenDC, nil, @Size, DC, @Origin, 0, @Blend, ULW_ALPHA);
    finally
      SelectObject(DC, OldObj);
      DeleteObject(Dib);
    end;
  finally
    DeleteDC(DC);
    ReleaseDC(0, ScreenDC);
  end;
end;

procedure TCWSFMXCustomPopupWin.PaintSurface(const ADC: HDC);
var
  I, Count: Integer;
  Info: TBitmapInfo;
  Bits: PByte;
  Dib: HBITMAP;
  MemDC: HDC;
  OldObj: HGDIOBJ;
  Cover: Single;
begin
  Count := FWidth * FHeight;
  if (Count = 0) or (Length(FContent) < Count * 4) then
    Exit;
  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
  Info.bmiHeader.biWidth := FWidth;
  Info.bmiHeader.biHeight := -FHeight; // top-down
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Info.bmiHeader.biCompression := BI_RGB;
  MemDC := CreateCompatibleDC(ADC);
  try
    Dib := CreateDIBSection(MemDC, Info, DIB_RGB_COLORS, Pointer(Bits), 0, 0);
    if (Dib = 0) or (Bits = nil) then
      Exit;
    OldObj := SelectObject(MemDC, Dib);
    try
      { Premultiplied BGRA: DWM blends it over the acrylic blur with its alpha.
        Outside the rounded shape it is fully transparent (DWM clips the
        corners with nearly the same radius). }
      Move(FContent[0], Bits^, Count * 4);
      if Length(FMask) = Count then
        for I := 0 to Count - 1 do
        begin
          Cover := FMask[I];
          if Cover < 1 then
          begin
            Bits[I * 4] := Round(Bits[I * 4] * Cover);
            Bits[I * 4 + 1] := Round(Bits[I * 4 + 1] * Cover);
            Bits[I * 4 + 2] := Round(Bits[I * 4 + 2] * Cover);
            Bits[I * 4 + 3] := Round(Bits[I * 4 + 3] * Cover);
          end;
        end;
      BitBlt(ADC, 0, 0, FWidth, FHeight, MemDC, 0, 0, SRCCOPY);
    finally
      SelectObject(MemDC, OldObj);
      DeleteObject(Dib);
    end;
  finally
    DeleteDC(MemDC);
  end;
end;

procedure TCWSFMXCustomPopupWin.PrepareBackdrop(const AAcrylic: Boolean; const ATint: TAlphaColor);
begin
  FAcrylic := AAcrylic and AcrylicAvailable;
  FAcrylicTint := ATint;
end;

function TCWSFMXCustomPopupWin.OwnShadow: Boolean;
begin
  Result := HasShadow and not FAcrylic;
end;

function TCWSFMXCustomPopupWin.SurfaceFill(const AColor: TAlphaColor): TAlphaColor;
begin
  if FAcrylic then
    Result := TAlphaColors.Null
  else
    Result := AColor;
end;

procedure TCWSFMXCustomPopupWin.Redraw;
begin
  if FWnd = 0 then
    Exit;
  RenderContent;
  Present;
end;

function TCWSFMXCustomPopupWin.InsideSurface(const AX, AY: Integer): Boolean;
begin
  Result := (AX >= 0) and (AX < FWidth) and (AY >= 0) and (AY < FHeight);
end;

function TCWSFMXCustomPopupWin.ItemAt(const AX, AY: Integer): Integer;
var
  I: Integer;
begin
  if InsideSurface(AX, AY) then
    for I := 0 to High(FItemRects) do
      if (AY >= FItemRects[I].Top) and (AY < FItemRects[I].Bottom) then
        Exit(I);
  Result := -1;
end;

procedure TCWSFMXCustomPopupWin.SetHot(const AIndex: Integer);
begin
  if FHot <> AIndex then
  begin
    FHot := AIndex;
    Redraw;
  end;
end;

procedure TCWSFMXCustomPopupWin.MoveHot(const ADelta: Integer);
var
  I, Index, Count: Integer;
begin
  Count := ItemCount;
  if Count = 0 then
    Exit;
  Index := FHot;
  if Index < 0 then
    if ADelta > 0 then
      Index := -1
    else
      Index := Count;
  for I := 1 to Count do
  begin
    Index := (Index + ADelta + Count) mod Count;
    if IsSelectable(Index) then
    begin
      SetHot(Index);
      Exit;
    end;
  end;
end;

procedure TCWSFMXCustomPopupWin.HotEdge(const AFirst: Boolean);
begin
  FHot := -1;
  if AFirst then
    MoveHot(1)
  else
    MoveHot(-1);
end;

procedure TCWSFMXCustomPopupWin.Select(const AIndex: Integer);
var
  Handler: TCWSFMXMenuSelectEvent;
begin
  if not IsSelectable(AIndex) then
    Exit;
  Handler := FOnSelect;
  Close;
  if Assigned(Handler) then
    Handler(AIndex);
end;

function TCWSFMXCustomPopupWin.HandleKey(const AKey: Word): Boolean;
begin
  Result := True;
  case AKey of
    VK_ESCAPE: Close;
    VK_DOWN: MoveHot(1);
    VK_UP: MoveHot(-1);
    VK_HOME: HotEdge(True);
    VK_END: HotEdge(False);
    VK_RETURN: Select(FHot);
  else
    Result := False;
  end;
end;

function TCWSFMXCustomPopupWin.PassKey(const AKey: Word): Boolean;
begin
  Result := False;
end;

function TCWSFMXCustomPopupWin.HandleWheel(const ADelta: Integer): Boolean;
begin
  Result := False;
end;

procedure TCWSFMXCustomPopupWin.AdjustPosition(var APoint: TPoint; const AWork: TRect);
begin
  // The menu flyouts keep the point they were given.
end;

function TCWSFMXCustomPopupWin.OwnsWindow(const AWnd: HWND): Boolean;
begin
  Result := (FWnd <> 0) and (AWnd = FWnd);
end;

procedure TCWSFMXCustomPopupWin.InstallHooks;
begin
  GActive := Self;
  if GMouseHook = 0 then
    GMouseHook := SetWindowsHookEx(WH_MOUSE, @MouseHookProc, 0, GetCurrentThreadId);
  if GKeyHook = 0 then
    GKeyHook := SetWindowsHookEx(WH_KEYBOARD, @KeyHookProc, 0, GetCurrentThreadId);
  { The hooks above only see this thread: a click in another application or a
    switch with the task bar goes unnoticed. Like a native menu, the popup
    closes as soon as a window of another process comes to the foreground. }
  if GForegroundHook = 0 then
    GForegroundHook := SetWinEventHook(EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, 0,
      @ForegroundEventProc, 0, 0, WINEVENT_OUTOFCONTEXT or WINEVENT_SKIPOWNPROCESS);
end;

procedure TCWSFMXCustomPopupWin.RemoveHooks;
begin
  if GActive <> Self then
    Exit;
  GActive := nil;
  if GMouseHook <> 0 then
  begin
    UnhookWindowsHookEx(GMouseHook);
    GMouseHook := 0;
  end;
  if GKeyHook <> 0 then
  begin
    UnhookWindowsHookEx(GKeyHook);
    GKeyHook := 0;
  end;
  if GForegroundHook <> 0 then
  begin
    UnhookWinEvent(GForegroundHook);
    GForegroundHook := 0;
  end;
end;

procedure TCWSFMXCustomPopupWin.ShowAt(const AOwnerWnd: HWND; const AScreenPoint: TPoint);
var
  MonitorInfo: TMonitorInfo;
  Work: TRect;
  Pos: TPoint;
  Corner: Integer;
  BorderColor: DWORD;
  ExStyle: DWORD;
  ClassName: string;
  Accent: TAccentPolicy;
  Data: TWindowCompositionAttribData;
  SetComposition: TSetWindowCompositionAttribute;
begin
  RegisterPopupClass;
  if not GClassRegistered then
    Exit;

  // Position of the surface; the window is larger by the shadow margin.
  Pos := AScreenPoint;
  MonitorInfo.cbSize := SizeOf(MonitorInfo);
  if GetMonitorInfo(MonitorFromPoint(AScreenPoint, MONITOR_DEFAULTTONEAREST), @MonitorInfo) then
  begin
    Work := MonitorInfo.rcWork;
    AdjustPosition(Pos, Work);
    if Pos.X + FWidth > Work.Right then
      Pos.X := Work.Right - FWidth;
    if Pos.X < Work.Left then
      Pos.X := Work.Left;
    if Pos.Y + FHeight > Work.Bottom then
      Pos.Y := Max(Work.Top, AScreenPoint.Y - FHeight); // open upwards
    if Pos.Y < Work.Top then
      Pos.Y := Work.Top;
  end;

  { Not WS_EX_TOPMOST: an owned window stays above its owner anyway, and a
    topmost one would float over other applications. Only a menu opened from
    the notification area asks for it (Topmost): the task bar and the overflow
    flyout of the hidden icons are topmost and would cover it. }
  ExStyle := WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE;
  if FTopmost then
    ExStyle := ExStyle or WS_EX_TOPMOST;
  ClassName := PopupClassName;
  if FAcrylic then
  begin
    if HasShadow and GShadowClassRegistered then
      ClassName := PopupShadowClassName;
  end
  else
    ExStyle := ExStyle or WS_EX_LAYERED;
  FWnd := CreateWindowEx(ExStyle, PChar(ClassName), nil, WS_POPUP, Pos.X - FMargin, Pos.Y - FMargin,
    WindowWidth, WindowHeight, AOwnerWnd, 0, HInstance, nil);
  if FWnd = 0 then
    Exit;
  SetWindowLongPtr(FWnd, GWLP_USERDATA, LONG_PTR(Self));
  if FAcrylic then
  begin
    // DWM rounds the corners and draws the shadow; the border is the content's.
    if SurfaceCornerRadius <= 0 then
      Corner := DwmCornerDoNotRound
    else if SurfaceCornerRadius < SmallCornerLimit then
      Corner := DwmCornerRoundSmall
    else
      Corner := DwmCornerRound;
    DwmSetWindowAttribute(FWnd, DwmaWindowCornerPreference, @Corner, SizeOf(Corner));
    BorderColor := DwmColorNone;
    DwmSetWindowAttribute(FWnd, DwmaBorderColor, @BorderColor, SizeOf(BorderColor));
    // GradientColor is AABBGGRR; the content is drawn over it with alpha.
    Accent.AccentState := AccentEnableAcrylicBlurBehind;
    Accent.AccentFlags := AccentDrawAllBorders;
    Accent.GradientColor := (DWORD(AcrylicTintAlpha) shl 24) or
      (DWORD(TAlphaColorRec(FAcrylicTint).B) shl 16) or
      (DWORD(TAlphaColorRec(FAcrylicTint).G) shl 8) or TAlphaColorRec(FAcrylicTint).R;
    Accent.AnimationId := 0;
    Data.Attribute := WcaAccentPolicy;
    Data.Data := @Accent;
    Data.SizeOfData := SizeOf(Accent);
    @SetComposition := SetWindowCompositionAttributeProc;
    SetComposition(FWnd, Data);
  end
  else if IsWindows11 then
  begin
    // Shape, border and shadow are drawn here.
    Corner := DwmCornerDoNotRound;
    DwmSetWindowAttribute(FWnd, DwmaWindowCornerPreference, @Corner, SizeOf(Corner));
  end;

  RenderContent;
  Present;
  FWasClosed := False;
  FCloseByClick := False;
  ShowWindow(FWnd, SW_SHOWNOACTIVATE);
  if FTopmost then
    // On top of the topmost band, over a topmost window that rose meanwhile.
    SetWindowPos(FWnd, HWND_TOPMOST, 0, 0, 0, 0, SWP_NOMOVE or SWP_NOSIZE or SWP_NOACTIVATE);
  if not FChained then
    InstallHooks;
end;

procedure TCWSFMXCustomPopupWin.Close;
var
  Wnd: HWND;
begin
  if FWnd = 0 then
    Exit;
  Wnd := FWnd;
  FWnd := 0;
  RemoveHooks;
  SetWindowLongPtr(Wnd, GWLP_USERDATA, 0);
  DestroyWindow(Wnd);
  FContent := nil;
  FShadow := nil;
  FMask := nil;
  FWasClosed := True;
  FClosedTick := GetTickCount;
  if Assigned(FOnClosed) then
    FOnClosed(Self);
end;

function TCWSFMXCustomPopupWin.WndProc(const AMsg: UINT; const AWParam: WPARAM;
  const ALParam: LPARAM): LRESULT;
var
  Tme: TTrackMouseEvent;
  X, Y, Index: Integer;
  DC: HDC;
  PS: TPaintStruct;
begin
  // Surface coordinates: the window has the shadow margin around the surface.
  X := SmallInt(LoWord(DWORD(ALParam))) - FMargin;
  Y := SmallInt(HiWord(DWORD(ALParam))) - FMargin;
  case AMsg of
    WM_MOUSEACTIVATE:
      Exit(MA_NOACTIVATE);

    WM_ERASEBKGND:
      if FAcrylic then
        Exit(1);

    WM_PAINT:
      if FAcrylic then
      begin
        DC := BeginPaint(FWnd, PS);
        try
          PaintSurface(DC);
        finally
          EndPaint(FWnd, PS);
        end;
        Exit(0);
      end;

    WM_MOUSEMOVE:
      begin
        if not FTrackingLeave then
        begin
          Tme.cbSize := SizeOf(Tme);
          Tme.dwFlags := TME_LEAVE;
          Tme.hwndTrack := FWnd;
          Tme.dwHoverTime := HOVER_DEFAULT;
          FTrackingLeave := TrackMouseEvent(Tme);
        end;
        Index := ItemAt(X, Y);
        if not IsSelectable(Index) then
          Index := -1;
        SetHot(Index);
        Exit(0);
      end;

    WM_MOUSELEAVE:
      begin
        FTrackingLeave := False;
        FPressed := -1;
        SetHot(-1);
        Exit(0);
      end;

    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_RBUTTONDOWN:
      begin
        // A click on the shadow counts as a click outside the popup.
        if not InsideSurface(X, Y) then
        begin
          Close;
          Exit(0);
        end;
        if AMsg <> WM_RBUTTONDOWN then
        begin
          FPressed := ItemAt(X, Y);
          Redraw;
        end;
        Exit(0);
      end;

    WM_LBUTTONUP, WM_RBUTTONUP:
      begin
        Index := ItemAt(X, Y);
        FPressed := -1;
        if IsSelectable(Index) then
          Select(Index) // closes the window
        else
          Redraw;
        Exit(0);
      end;
  end;
  Result := DefWindowProc(FWnd, AMsg, AWParam, ALParam);
end;

initialization

finalization
  if GClassRegistered then
    Winapi.Windows.UnregisterClass(PopupClassName, HInstance);
  if GShadowClassRegistered then
    Winapi.Windows.UnregisterClass(PopupShadowClassName, HInstance);

{$ENDIF}

end.
