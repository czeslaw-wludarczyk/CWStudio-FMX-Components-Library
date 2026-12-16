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

unit CWSFMX.WinUI.WindowChrome.Win;

{ Windows implementation of the WinUI3 window chrome.

  How it works (same technique as Windows Terminal / WinUI AppWindow):
  - The window keeps its native WS_OVERLAPPEDWINDOW style, so the OS still
    provides the drop shadow, rounded corners (Windows 11), Aero Snap,
    Win+Arrow shortcuts, minimize/maximize animations and the system menu.
  - WM_NCCALCSIZE removes only the caption: the client area starts at the top
    edge of the window, left/right/bottom keep the invisible native resize borders.
  - WM_NCHITTEST maps the FMX title bar to HTCAPTION (drag, double click,
    snapping to screen edges), HTSYSMENU (icon) and HTMAXBUTTON (maximize
    button - this is what makes Windows 11 show the Snap Layouts flyout).
  - Because HTMAXBUTTON turns the maximize button into non-client area, its
    hover/pressed/click state is driven from WM_NCMOUSE* messages. }

interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, System.Classes,
  FMX.Forms, FMX.Graphics, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.MenuPopup.Win;

type
  TCWSFMXWindowChromeWin = class(TInterfacedObject, ICWSFMXWindowChrome)
  private
    [Unsafe] FForm: TCommonCustomForm;
    [Unsafe] FClient: ICWSFMXWindowChromeClient;
    FWnd: HWND;
    FOldWndProc: Pointer;
    FDarkMode: Boolean;
    FMaxHover: Boolean;
    FMaxPressed: Boolean;
    FTrackingNcLeave: Boolean;
    FLastActive: Boolean;
    FLastMaximized: Boolean;
    FBackdrop: TCWSFMXBackdrop;
    FBackdropApplied: Boolean;
    FWasMaximized: Boolean;
    FSizeRedrawPending: Boolean;   // WM_SIZE asked for a paint at the end of WM_WINDOWPOSCHANGED
    FInPosChanged: Integer;
    FFirstPaintDone: Boolean;      // FMX has painted the window at least once
    FZoomPaintPending: Boolean;    // maximize / restore: CWSFMXLiveResizeCount raised until the next paint
    FBorderKind: TCWSFMXBorderKind;
    FBorderColor: TAlphaColor;
    FCorners: TCWSFMXWindowCorners;
    FMenuPopup: TCWSFMXMenuPopupWin;
    function WndProc(const AMsg: UINT; const AWParam: WPARAM; const ALParam: LPARAM): LRESULT;
    function CallOldProc(const AMsg: UINT; const AWParam: WPARAM; const ALParam: LPARAM): LRESULT;
    procedure Unhook;
    function HandleNcCalcSize(const ALParam: LPARAM): LRESULT;
    function HandleNcHitTest(const ALParam: LPARAM): LRESULT;
    function ResizeBorderThickness: Integer;
    function PixelScale: Single;
    procedure AdjustForAutoHideTaskbar(var ARect: TRect);
    procedure SetMaxButtonState(const AHover, APressed: Boolean);
    procedure TrackNcLeave;
    procedure ApplyDarkMode;
    procedure ApplyBackdrop;
    procedure ApplyBorder;
    procedure ApplyCorners;
    function RequestSystemMenu(const ASource: TCWSFMXSysMenuSource; const AScreenPoint: TPoint): Boolean;
    procedure NotifyMaximized;
    procedure RefreshFrame;
    procedure FillStartupBackground(const ADC: HDC);
    procedure EndZoomPaint;
  public
    constructor Create(const AForm: TCommonCustomForm; const AClient: ICWSFMXWindowChromeClient);
    destructor Destroy; override;
    { ICWSFMXWindowChrome }
    procedure Attach;
    procedure Detach;
    procedure DisconnectClient;
    function IsAttached: Boolean;
    function IsMaximized: Boolean;
    procedure Minimize;
    procedure ToggleMaximize;
    procedure SetDarkMode(const ADark: Boolean);
    procedure SetBackdrop(const ABackdrop: TCWSFMXBackdrop);
    function IsBackdropSupported(const ABackdrop: TCWSFMXBackdrop): Boolean;
    procedure SetBorder(const AKind: TCWSFMXBorderKind; const AColor: TAlphaColor);
    procedure SetCorners(const ACorners: TCWSFMXWindowCorners);
    function GetSystemMenuEntries(const AUseSystemCaptions: Boolean): TArray<TCWSFMXMenuEntry>;
    procedure SysCommand(const ACommand: Cardinal);
    function ClientToScreenPixels(const AClientPoint: TPointF): TPoint;
    procedure ShowPopupMenu(const AEntries: TArray<TCWSFMXMenuEntry>; const AStyle: TCWSFMXMenuStyle;
      const AScreenPoint: TPoint; const AKeyboardCues: Boolean;
      const AOnSelect: TCWSFMXMenuSelectEvent; const AOnClosed: TNotifyEvent);
    procedure ClosePopupMenu;
    function IsPopupMenuVisible: Boolean;
    function PopupMenuJustClosed: Boolean;
  end;

/// <summary>Loads the application icon (resource MAINICON of the executable, the
/// icon set in Project Options > Application) into ABitmap at ASize x ASize pixels.
/// AGeneric = True loads the generic Windows application icon instead (used in the
/// Form Designer, where the executable is the IDE).</summary>
function LoadWindowsAppIcon(const ABitmap: TBitmap; const ASize: Integer;
  const AGeneric: Boolean): Boolean;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.SysUtils, Winapi.DwmApi, Winapi.UxTheme, Winapi.ShellAPI, Winapi.MultiMon,
  FMX.Platform.Win, CWSFMX.WinUI.RoundedClip;

const
  // Window properties used by the subclass. comctl32 SetWindowSubclass is not
  // used on purpose: FMX applications usually run without the comctl32 v6
  // manifest, where SetWindowSubclass is not exported by name.
  PropChrome = 'CWSFMX.WinUI.Chrome';
  PropOldWndProc = 'CWSFMX.WinUI.OldWndProc';
  ABM_GETAUTOHIDEBAREX = $0000000B;
  MainIconResource = 'MAINICON';

  { DWM attributes of Windows 11; not declared by every Winapi.DwmApi version. }
  DwmaWindowCornerPreference = 33;
  DwmaBorderColor = 34;
  DwmaSystemBackdropType = 38;
  DwmColorDefault = $FFFFFFFF;
  DwmColorNone = $FFFFFFFE;
  DwmBackdropNone = 1;
  DwmBackdropMica = 2;
  DwmBackdropAcrylic = 3;
  DwmBackdropMicaAlt = 4;
  FirstWindows11Build = 22000;
  FirstBackdropBuild = 22621; // Windows 11 22H2
  WholeWindowMargin = 32767;  // taller than any window
  DwmColorizationColorChanged = $0320; // WM_DWMCOLORIZATIONCOLORCHANGED

/// <summary>Renders AIcon into a 32-bit premultiplied BGRA bitmap.</summary>
function IconToBitmap(const AIcon: HICON; const ABitmap: TBitmap; const ASize: Integer): Boolean;
var
  Info: TBitmapInfo;
  Bits: Pointer;
  Dib: HBITMAP;
  DC: HDC;
  OldObj: HGDIOBJ;
  Data: TBitmapData;
  Pixels: PCardinal;
  I, Y: Integer;
  HasAlpha: Boolean;
begin
  Result := False;
  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
  Info.bmiHeader.biWidth := ASize;
  Info.bmiHeader.biHeight := -ASize; // top-down
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Info.bmiHeader.biCompression := BI_RGB;
  DC := CreateCompatibleDC(0);
  if DC = 0 then
    Exit;
  try
    Dib := CreateDIBSection(DC, Info, DIB_RGB_COLORS, Bits, 0, 0);
    if (Dib = 0) or (Bits = nil) then
      Exit;
    try
      FillChar(Bits^, ASize * ASize * 4, 0);
      OldObj := SelectObject(DC, Dib);
      try
        // On a zeroed 32-bit DIB DrawIconEx produces premultiplied alpha.
        if not DrawIconEx(DC, 0, 0, AIcon, ASize, ASize, 0, 0, DI_NORMAL) then
          Exit;
        GdiFlush;
      finally
        SelectObject(DC, OldObj);
      end;

      // Legacy icons without an alpha channel: make the drawn pixels opaque.
      Pixels := Bits;
      HasAlpha := False;
      for I := 0 to ASize * ASize - 1 do
      begin
        if Pixels^ shr 24 <> 0 then
        begin
          HasAlpha := True;
          Break;
        end;
        Inc(Pixels);
      end;
      if not HasAlpha then
      begin
        Pixels := Bits;
        for I := 0 to ASize * ASize - 1 do
        begin
          if Pixels^ and $00FFFFFF <> 0 then
            Pixels^ := Pixels^ or $FF000000;
          Inc(Pixels);
        end;
      end;

      ABitmap.SetSize(ASize, ASize);
      if not ABitmap.Map(TMapAccess.Write, Data) then
        Exit;
      try
        // FMX bitmaps on Windows are premultiplied BGRA, the same layout as the DIB.
        for Y := 0 to ASize - 1 do
          Move(PByte(Bits)[Y * ASize * 4], Data.GetScanline(Y)^, ASize * 4);
      finally
        ABitmap.Unmap(Data);
      end;
      Result := True;
    finally
      DeleteObject(Dib);
    end;
  finally
    DeleteDC(DC);
  end;
end;

function LoadWindowsAppIcon(const ABitmap: TBitmap; const ASize: Integer;
  const AGeneric: Boolean): Boolean;
var
  Icon: HICON;
  Shared: Boolean;
begin
  Result := False;
  if (ABitmap = nil) or (ASize <= 0) then
    Exit;
  Icon := 0;
  Shared := False;
  if not AGeneric then
    Icon := LoadImage(GetModuleHandle(nil), MainIconResource, IMAGE_ICON, ASize, ASize, LR_DEFAULTCOLOR);
  if Icon = 0 then
  begin
    Icon := LoadImage(0, IDI_APPLICATION, IMAGE_ICON, ASize, ASize, LR_SHARED);
    Shared := True;
  end;
  if Icon = 0 then
    Exit;
  try
    Result := IconToBitmap(Icon, ABitmap, ASize);
  finally
    // Shared (system) icons must not be destroyed.
    if not Shared then
      DestroyIcon(Icon);
  end;
end;

function ChromeWndProc(hWnd: HWND; uMsg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  Chrome: TCWSFMXWindowChromeWin;
  OldProc: Pointer;
begin
  Chrome := TCWSFMXWindowChromeWin(GetProp(hWnd, PropChrome));
  if Chrome <> nil then
    Exit(Chrome.WndProc(uMsg, wParam, lParam));
  // Chrome already detached but another subclass was installed on top of ours.
  OldProc := Pointer(GetProp(hWnd, PropOldWndProc));
  if OldProc <> nil then
    Result := CallWindowProc(OldProc, hWnd, uMsg, wParam, lParam)
  else
    Result := DefWindowProc(hWnd, uMsg, wParam, lParam);
end;

{ TCWSFMXWindowChromeWin }

constructor TCWSFMXWindowChromeWin.Create(const AForm: TCommonCustomForm;
  const AClient: ICWSFMXWindowChromeClient);
begin
  inherited Create;
  FForm := AForm;
  FClient := AClient;
  FLastActive := True;
end;

destructor TCWSFMXWindowChromeWin.Destroy;
begin
  FreeAndNil(FMenuPopup);
  Detach;
  inherited;
end;

procedure TCWSFMXWindowChromeWin.Attach;
var
  Wnd: HWND;
begin
  if FForm = nil then
    Exit;
  Wnd := FormToHWND(FForm);
  if (Wnd = 0) or (Wnd = FWnd) then
    Exit;
  Detach;
  // Borderless / tool windows keep their own look.
  if (GetWindowLong(Wnd, GWL_STYLE) and WS_CAPTION) <> WS_CAPTION then
    Exit;
  FOldWndProc := Pointer(GetWindowLongPtr(Wnd, GWLP_WNDPROC));
  if FOldWndProc = nil then
    Exit;
  SetProp(Wnd, PropOldWndProc, THandle(FOldWndProc));
  SetProp(Wnd, PropChrome, THandle(Self));
  SetWindowLongPtr(Wnd, GWLP_WNDPROC, LONG_PTR(@ChromeWndProc));
  FWnd := Wnd;
  FMaxHover := False;
  FMaxPressed := False;
  FTrackingNcLeave := False;
  FBackdropApplied := False;
  ApplyDarkMode;
  ApplyBackdrop;
  ApplyBorder;
  ApplyCorners;
  RefreshFrame;
  NotifyMaximized;
  // A window attached while hidden gets its startup background in
  // WM_ERASEBKGND until FMX has painted it (see FillStartupBackground).
  FFirstPaintDone := IsWindowVisible(Wnd);
end;

procedure TCWSFMXWindowChromeWin.FillStartupBackground(const ADC: HDC);
var
  R: TRect;
  Color: TAlphaColor;
  Brush: HBRUSH;
begin
  // FMX paints a new window only after it is shown (WM_PAINT after
  // ShowWindow) and its first frame takes ~100 ms. Until then DWM composes
  // the uninitialized redirection surface - white - and fades it in with the
  // open animation. ShowWindow sends WM_ERASEBKGND synchronously, before DWM
  // composes the window, so the surface is filled here with what the first
  // frame will look like underneath the controls: the open animation then
  // fades in an empty window of the right color.
  Winapi.Windows.GetClientRect(FWnd, R);
  if FBackdropApplied then
  begin
    // GDI black has alpha 0: in the extended frame DWM shows the backdrop.
    FillRect(ADC, R, GetStockObject(BLACK_BRUSH));
    Exit;
  end;
  Color := TAlphaColorRec.Null;
  if (FForm is TCustomForm) and (TCustomForm(FForm).Fill.Kind = TBrushKind.Solid) then
    Color := TCustomForm(FForm).Fill.Color;
  if TAlphaColorRec(Color).A < $FF then
  begin
    // Transparent / gradient / bitmap fill: the WinUI window background.
    if FDarkMode then
      Color := $FF202020
    else
      Color := $FFF3F3F3;
  end;
  Brush := CreateSolidBrush(RGB(TAlphaColorRec(Color).R, TAlphaColorRec(Color).G, TAlphaColorRec(Color).B));
  FillRect(ADC, R, Brush);
  DeleteObject(Brush);
end;

procedure TCWSFMXWindowChromeWin.Detach;
begin
  if FWnd = 0 then
    Exit;
  ClosePopupMenu;
  EndZoomPaint;
  // No SWP_FRAMECHANGED here: recalculating the frame of a visible window
  // would show the native caption for a moment (e.g. in the close animation).
  Unhook;
  FWnd := 0;
end;

procedure TCWSFMXWindowChromeWin.EndZoomPaint;
begin
  if not FZoomPaintPending then
    Exit;
  FZoomPaintPending := False;
  Dec(CWSFMXLiveResizeCount);
end;

procedure TCWSFMXWindowChromeWin.DisconnectClient;
begin
  if FMenuPopup <> nil then
  begin
    FMenuPopup.OnSelect := nil;
    FMenuPopup.OnClosed := nil;
    FMenuPopup.Close;
  end;
  FClient := nil;
  FForm := nil;
end;

procedure TCWSFMXWindowChromeWin.Unhook;
begin
  if not IsWindow(FWnd) then
    Exit;
  RemoveProp(FWnd, PropChrome);
  if Pointer(GetWindowLongPtr(FWnd, GWLP_WNDPROC)) = @ChromeWndProc then
  begin
    // We are on top of the chain - restore the original procedure.
    SetWindowLongPtr(FWnd, GWLP_WNDPROC, LONG_PTR(FOldWndProc));
    RemoveProp(FWnd, PropOldWndProc);
  end;
  // Otherwise ChromeWndProc stays in the chain and forwards via PropOldWndProc.
end;

function TCWSFMXWindowChromeWin.CallOldProc(const AMsg: UINT; const AWParam: WPARAM;
  const ALParam: LPARAM): LRESULT;
begin
  Result := CallWindowProc(FOldWndProc, FWnd, AMsg, AWParam, ALParam);
end;

function TCWSFMXWindowChromeWin.IsAttached: Boolean;
begin
  Result := FWnd <> 0;
end;

function TCWSFMXWindowChromeWin.IsMaximized: Boolean;
begin
  Result := (FWnd <> 0) and IsZoomed(FWnd);
end;

procedure TCWSFMXWindowChromeWin.Minimize;
begin
  if FWnd <> 0 then
    PostMessage(FWnd, WM_SYSCOMMAND, SC_MINIMIZE, 0);
end;

procedure TCWSFMXWindowChromeWin.ToggleMaximize;
begin
  if FWnd = 0 then
    Exit;
  if IsZoomed(FWnd) then
    PostMessage(FWnd, WM_SYSCOMMAND, SC_RESTORE, 0)
  else
    PostMessage(FWnd, WM_SYSCOMMAND, SC_MAXIMIZE, 0);
end;

procedure TCWSFMXWindowChromeWin.SetDarkMode(const ADark: Boolean);
begin
  FDarkMode := ADark;
  ApplyDarkMode;
end;

procedure TCWSFMXWindowChromeWin.ApplyDarkMode;
var
  Value: BOOL;
begin
  if (FWnd = 0) or not TOSVersion.Check(10) then
    Exit;
  Value := FDarkMode;
  // Ignored on systems without support; the call is harmless there.
  DwmSetWindowAttribute(FWnd, DWMWA_USE_IMMERSIVE_DARK_MODE, @Value, SizeOf(Value));
end;

function TCWSFMXWindowChromeWin.IsBackdropSupported(const ABackdrop: TCWSFMXBackdrop): Boolean;
begin
  Result := (ABackdrop = wbdNone) or (TOSVersion.Check(10) and (TOSVersion.Build >= FirstBackdropBuild));
end;

procedure TCWSFMXWindowChromeWin.SetBackdrop(const ABackdrop: TCWSFMXBackdrop);
begin
  FBackdrop := ABackdrop;
  ApplyBackdrop;
end;

procedure TCWSFMXWindowChromeWin.ApplyBackdrop;
const
  BackdropTypes: array[TCWSFMXBackdrop] of Integer = (DwmBackdropNone, DwmBackdropMica,
    DwmBackdropMicaAlt, DwmBackdropAcrylic);
var
  Value: Integer;
  Margins: TMargins;
  Active: Boolean;
begin
  if (FWnd = 0) or not IsBackdropSupported(wbdMica) then
    Exit;
  Active := FBackdrop <> wbdNone;
  if not Active and not FBackdropApplied then
    Exit; // never touched - keep the plain frame
  Value := BackdropTypes[FBackdrop];
  DwmSetWindowAttribute(FWnd, DwmaSystemBackdropType, @Value, SizeOf(Value));
  // The backdrop is composed only where the frame extends into the client
  // area, and only where the content leaves pixels transparent. The frame is
  // extended from the BOTTOM edge over the whole window: with a top margin
  // (or -1, the "sheet of glass") DWM also draws the native caption in the top
  // band - the accent colored strip and its own caption buttons would show
  // through the transparent title bar.
  FillChar(Margins, SizeOf(Margins), 0);
  if Active then
    Margins.cyBottomHeight := WholeWindowMargin;
  DwmExtendFrameIntoClientArea(FWnd, Margins);
  FBackdropApplied := Active;
end;

procedure TCWSFMXWindowChromeWin.SetBorder(const AKind: TCWSFMXBorderKind; const AColor: TAlphaColor);
begin
  FBorderKind := AKind;
  FBorderColor := AColor;
  ApplyBorder;
end;

procedure TCWSFMXWindowChromeWin.ApplyBorder;
var
  Value: COLORREF;
begin
  if (FWnd = 0) or not (TOSVersion.Check(10) and (TOSVersion.Build >= FirstWindows11Build)) then
    Exit;
  case FBorderKind of
    wbkNone: Value := DwmColorNone;
    wbkCustom: Value := RGB(TAlphaColorRec(FBorderColor).R, TAlphaColorRec(FBorderColor).G,
      TAlphaColorRec(FBorderColor).B);
  else
    Value := DwmColorDefault;
  end;
  DwmSetWindowAttribute(FWnd, DwmaBorderColor, @Value, SizeOf(Value));
end;

procedure TCWSFMXWindowChromeWin.SetCorners(const ACorners: TCWSFMXWindowCorners);
begin
  FCorners := ACorners;
  ApplyCorners;
end;

procedure TCWSFMXWindowChromeWin.ApplyCorners;
var
  Value: Integer;
begin
  if (FWnd = 0) or not (TOSVersion.Check(10) and (TOSVersion.Build >= FirstWindows11Build)) then
    Exit;
  // DWM_WINDOW_CORNER_PREFERENCE has the same order as TCWSFMXWindowCorners.
  Value := Ord(FCorners);
  DwmSetWindowAttribute(FWnd, DwmaWindowCornerPreference, @Value, SizeOf(Value));
end;

function TCWSFMXWindowChromeWin.GetSystemMenuEntries(
  const AUseSystemCaptions: Boolean): TArray<TCWSFMXMenuEntry>;
var
  Entries: TArray<TCWSFMXMenuEntry>;

  function KindOf(const ACommand: Cardinal): TCWSFMXSysCommandKind;
  begin
    case ACommand and $FFF0 of
      SC_RESTORE: Result := sckRestore;
      SC_MOVE: Result := sckMove;
      SC_SIZE: Result := sckSize;
      SC_MINIMIZE: Result := sckMinimize;
      SC_MAXIMIZE: Result := sckMaximize;
      SC_CLOSE: Result := sckClose;
    else
      Result := sckCustom;
    end;
  end;

  procedure Add(const ACaption, AShortcut: string; const ACommand: Cardinal);
  var
    Entry: TCWSFMXMenuEntry;
  begin
    Entry := Default(TCWSFMXMenuEntry);
    Entry.Caption := ACaption;
    Entry.ShortcutText := AShortcut;
    Entry.Command := ACommand;
    Entry.Kind := KindOf(ACommand);
    Entry.Glyph := SysCommandGlyph(Entry.Kind);
    Entry.Enabled := True;
    Entries := Entries + [Entry];
  end;

  procedure AddDefaults;
  begin
    Add('&Restore', '', SC_RESTORE);
    Add('&Move', '', SC_MOVE);
    Add('&Size', '', SC_SIZE);
    Add('Mi&nimize', '', SC_MINIMIZE);
    Add('Ma&ximize', '', SC_MAXIMIZE);
    Entries := Entries + [TCWSFMXMenuEntry.Separator];
    Add('&Close', 'Alt+F4', SC_CLOSE);
  end;

  procedure AddFromMenu(const AMenu: HMENU);
  var
    I, TabPos: Integer;
    Info: TMenuItemInfo;
    Buffer: array[0..511] of Char;
    Text, Shortcut: string;
  begin
    for I := 0 to GetMenuItemCount(AMenu) - 1 do
    begin
      FillChar(Info, SizeOf(Info), 0);
      Info.cbSize := SizeOf(Info);
      Info.fMask := MIIM_FTYPE or MIIM_STATE or MIIM_ID or MIIM_SUBMENU or MIIM_STRING;
      Buffer[0] := #0;
      Info.dwTypeData := @Buffer[0];
      Info.cch := Length(Buffer);
      if not GetMenuItemInfo(AMenu, I, True, Info) then
        Continue;
      if (Info.fType and MFT_SEPARATOR) <> 0 then
      begin
        Entries := Entries + [TCWSFMXMenuEntry.Separator];
        Continue;
      end;
      if Info.hSubMenu <> 0 then
        Continue; // submenus are not supported by the themed menu
      Text := PChar(@Buffer[0]);
      Shortcut := '';
      TabPos := Pos(#9, Text);
      if TabPos > 0 then
      begin
        Shortcut := Trim(Copy(Text, TabPos + 1, MaxInt));
        Text := Copy(Text, 1, TabPos - 1);
      end;
      Add(Text, Shortcut, Info.wID);
      Entries[High(Entries)].Enabled := (Info.fState and (MFS_GRAYED or MFS_DISABLED)) = 0;
      Entries[High(Entries)].Checked := (Info.fState and MFS_CHECKED) <> 0;
      Entries[High(Entries)].IsDefault := (Info.fState and MFS_DEFAULT) <> 0;
    end;
  end;

var
  Menu: HMENU;
  I: Integer;
  Style: NativeInt;
  Zoomed, Minimized, CanSize, CanMinimize, CanMaximize, CanClose: Boolean;
begin
  Entries := nil;
  if FWnd = 0 then
    Exit(nil);

  Menu := 0;
  if AUseSystemCaptions then
    // False = the window's own copy, including entries the application appended.
    Menu := GetSystemMenu(FWnd, False);
  if (Menu <> 0) and (GetMenuItemCount(Menu) > 0) then
    AddFromMenu(Menu)
  else
    AddDefaults;

  // Windows refreshes the state of the system menu only while it tracks the
  // native menu, so the standard entries follow the window styles directly.
  Style := GetWindowLong(FWnd, GWL_STYLE);
  Zoomed := IsZoomed(FWnd);
  Minimized := IsIconic(FWnd);
  CanSize := (Style and WS_THICKFRAME) <> 0;
  CanMinimize := (Style and WS_MINIMIZEBOX) <> 0;
  CanMaximize := (Style and WS_MAXIMIZEBOX) <> 0;
  CanClose := (GetClassLong(FWnd, GCL_STYLE) and CS_NOCLOSE) = 0;
  for I := 0 to High(Entries) do
    case Entries[I].Kind of
      sckRestore: Entries[I].Enabled := Zoomed or Minimized;
      sckMove: Entries[I].Enabled := not Zoomed;
      sckSize: Entries[I].Enabled := CanSize and not Zoomed and not Minimized;
      sckMinimize: Entries[I].Enabled := CanMinimize and not Minimized;
      sckMaximize: Entries[I].Enabled := CanMaximize and not Zoomed;
      sckClose: Entries[I].Enabled := CanClose;
    end;
  Result := Entries;
end;

procedure TCWSFMXWindowChromeWin.SysCommand(const ACommand: Cardinal);
begin
  // lParam = 0 selects the keyboard variant of SC_MOVE / SC_SIZE, like the native menu.
  if FWnd <> 0 then
    PostMessage(FWnd, WM_SYSCOMMAND, ACommand, 0);
end;

function TCWSFMXWindowChromeWin.ClientToScreenPixels(const AClientPoint: TPointF): TPoint;
var
  Scale: Single;
begin
  Scale := PixelScale;
  Result := TPoint.Create(Round(AClientPoint.X * Scale), Round(AClientPoint.Y * Scale));
  if FWnd <> 0 then
    Winapi.Windows.ClientToScreen(FWnd, Result);
end;

procedure TCWSFMXWindowChromeWin.ShowPopupMenu(const AEntries: TArray<TCWSFMXMenuEntry>;
  const AStyle: TCWSFMXMenuStyle; const AScreenPoint: TPoint; const AKeyboardCues: Boolean;
  const AOnSelect: TCWSFMXMenuSelectEvent; const AOnClosed: TNotifyEvent);
begin
  if FWnd = 0 then
    Exit;
  if FMenuPopup = nil then
    FMenuPopup := TCWSFMXMenuPopupWin.Create;
  // Close first: the previous owner gets its OnClosed before the handlers change.
  FMenuPopup.Close;
  FMenuPopup.OnSelect := AOnSelect;
  FMenuPopup.OnClosed := AOnClosed;
  FMenuPopup.Popup(FWnd, AEntries, AStyle, AScreenPoint, AKeyboardCues);
end;

procedure TCWSFMXWindowChromeWin.ClosePopupMenu;
begin
  if FMenuPopup <> nil then
    FMenuPopup.Close;
end;

function TCWSFMXWindowChromeWin.IsPopupMenuVisible: Boolean;
begin
  Result := (FMenuPopup <> nil) and FMenuPopup.Visible;
end;

function TCWSFMXWindowChromeWin.PopupMenuJustClosed: Boolean;
begin
  Result := (FMenuPopup <> nil) and FMenuPopup.JustClosed;
end;

function TCWSFMXWindowChromeWin.RequestSystemMenu(const ASource: TCWSFMXSysMenuSource;
  const AScreenPoint: TPoint): Boolean;
begin
  Result := (FClient <> nil) and FClient.ChromeSystemMenuRequest(ASource, AScreenPoint);
end;

procedure TCWSFMXWindowChromeWin.RefreshFrame;
begin
  SetWindowPos(FWnd, 0, 0, 0, 0, 0,
    SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE or SWP_NOOWNERZORDER);
end;

function TCWSFMXWindowChromeWin.PixelScale: Single;
begin
  if (FForm <> nil) and (FForm.Handle <> nil) then
    Result := FForm.Handle.Scale
  else
    Result := 1;
  if Result <= 0 then
    Result := 1;
end;

function TCWSFMXWindowChromeWin.ResizeBorderThickness: Integer;
var
  Dpi: UINT;
begin
  Dpi := 0;
  if TOSVersion.Check(10) then
    Dpi := GetDpiForWindow(FWnd);
  if Dpi = 0 then
    Result := GetSystemMetrics(SM_CYSIZEFRAME) + GetSystemMetrics(SM_CXPADDEDBORDER)
  else
    Result := GetSystemMetricsForDpi(SM_CYSIZEFRAME, Dpi) + GetSystemMetricsForDpi(SM_CXPADDEDBORDER, Dpi);
end;

procedure TCWSFMXWindowChromeWin.AdjustForAutoHideTaskbar(var ARect: TRect);
var
  Data: TAppBarData;
  MonitorInfo: TMonitorInfo;

  function HasAutoHideBar(const AEdge: UINT): Boolean;
  var
    EdgeData: TAppBarData;
  begin
    FillChar(EdgeData, SizeOf(EdgeData), 0);
    EdgeData.cbSize := SizeOf(EdgeData);
    EdgeData.uEdge := AEdge;
    EdgeData.rc := MonitorInfo.rcMonitor;
    Result := SHAppBarMessage(ABM_GETAUTOHIDEBAREX, EdgeData) <> 0;
  end;

begin
  // A maximized window that covers the whole monitor would block an
  // auto-hide taskbar from sliding in - leave one pixel free on its edge.
  FillChar(Data, SizeOf(Data), 0);
  Data.cbSize := SizeOf(Data);
  if (SHAppBarMessage(ABM_GETSTATE, Data) and ABS_AUTOHIDE) = 0 then
    Exit;
  MonitorInfo.cbSize := SizeOf(MonitorInfo);
  if not GetMonitorInfo(MonitorFromWindow(FWnd, MONITOR_DEFAULTTONEAREST), @MonitorInfo) then
    Exit;
  if HasAutoHideBar(ABE_BOTTOM) then
    Dec(ARect.Bottom)
  else if HasAutoHideBar(ABE_LEFT) then
    Inc(ARect.Left)
  else if HasAutoHideBar(ABE_TOP) then
    Inc(ARect.Top)
  else if HasAutoHideBar(ABE_RIGHT) then
    Dec(ARect.Right);
end;

function TCWSFMXWindowChromeWin.HandleNcCalcSize(const ALParam: LPARAM): LRESULT;
var
  Params: PNCCalcSizeParams;
  OriginalTop: Integer;
begin
  Params := PNCCalcSizeParams(ALParam);
  OriginalTop := Params.rgrc[0].Top;
  // Default processing computes the native left/right/bottom borders...
  Result := DefWindowProc(FWnd, WM_NCCALCSIZE, 1, ALParam);
  if Result <> 0 then
    Exit;
  // ...and we take back the caption: client area starts at the window top.
  Params.rgrc[0].Top := OriginalTop;
  if IsZoomed(FWnd) then
  begin
    // A maximized window is positioned partially off-screen by the frame size.
    Inc(Params.rgrc[0].Top, ResizeBorderThickness);
    AdjustForAutoHideTaskbar(Params.rgrc[0]);
  end;
end;

function TCWSFMXWindowChromeWin.HandleNcHitTest(const ALParam: LPARAM): LRESULT;
var
  P: TPoint;
  ClientRect: TRect;
  Border: Integer;
  Scale: Single;
begin
  // Native resize borders (left/right/bottom) are outside of the client area.
  Result := CallOldProc(WM_NCHITTEST, 0, ALParam);
  if Result <> HTCLIENT then
    Exit;

  P := TPoint.Create(SmallInt(LoWord(DWORD(ALParam))), SmallInt(HiWord(DWORD(ALParam))));
  Winapi.Windows.ScreenToClient(FWnd, P);

  // Top resize border lies inside our client area.
  if not IsZoomed(FWnd) then
  begin
    Border := ResizeBorderThickness;
    if P.Y < Border then
    begin
      GetClientRect(FWnd, ClientRect);
      if P.X < Border * 2 then
        Exit(HTTOPLEFT);
      if P.X >= ClientRect.Right - Border * 2 then
        Exit(HTTOPRIGHT);
      Exit(HTTOP);
    end;
  end;

  if FClient = nil then
    Exit(HTCLIENT);
  Scale := PixelScale;
  case FClient.ChromeHitTest(TPointF.Create(P.X / Scale, P.Y / Scale)) of
    whaCaption: Result := HTCAPTION;
    whaSysMenu: Result := HTSYSMENU;
    whaMaxButton: Result := HTMAXBUTTON;
  else
    Result := HTCLIENT;
  end;
end;

procedure TCWSFMXWindowChromeWin.SetMaxButtonState(const AHover, APressed: Boolean);
begin
  if (FMaxHover = AHover) and (FMaxPressed = APressed) then
    Exit;
  FMaxHover := AHover;
  FMaxPressed := APressed;
  if FClient <> nil then
    FClient.ChromeMaxButtonState(AHover, APressed);
end;

procedure TCWSFMXWindowChromeWin.TrackNcLeave;
var
  Tme: TTrackMouseEvent;
begin
  if FTrackingNcLeave then
    Exit;
  Tme.cbSize := SizeOf(Tme);
  Tme.dwFlags := TME_LEAVE or TME_NONCLIENT;
  Tme.hwndTrack := FWnd;
  Tme.dwHoverTime := HOVER_DEFAULT;
  FTrackingNcLeave := TrackMouseEvent(Tme);
end;

procedure TCWSFMXWindowChromeWin.NotifyMaximized;
var
  Maximized: Boolean;
begin
  Maximized := IsZoomed(FWnd);
  if Maximized = FLastMaximized then
    Exit;
  FLastMaximized := Maximized;
  if FClient <> nil then
    FClient.ChromeMaximizedChanged(Maximized);
end;

function TCWSFMXWindowChromeWin.WndProc(const AMsg: UINT; const AWParam: WPARAM;
  const ALParam: LPARAM): LRESULT;
var
  Wnd: HWND;
  OldProc: Pointer;
  WasPressed: Boolean;
  ScreenPoint: TPoint;
  MinMax: PMinMaxInfo;
begin
  ScreenPoint := TPoint.Create(SmallInt(LoWord(DWORD(ALParam))), SmallInt(HiWord(DWORD(ALParam))));
  case AMsg of
    WM_NCCALCSIZE:
      if AWParam <> 0 then
        Exit(HandleNcCalcSize(ALParam));

    WM_GETMINMAXINFO:
      begin
        Result := CallOldProc(AMsg, AWParam, ALParam);
        // FMX sets the minimum from Constraints but leaves the default maximum,
        // about the size of the screen. A minimum above it (a large MinWidth
        // or MinHeight at 175 %) makes the limits contradict: dragging the left
        // or top edge, Windows places the window for the maximum and then
        // grows it to the minimum, so it jumps by the difference and leaves
        // the screen.
        MinMax := PMinMaxInfo(ALParam);
        if MinMax.ptMaxTrackSize.X < MinMax.ptMinTrackSize.X then
          MinMax.ptMaxTrackSize.X := MinMax.ptMinTrackSize.X;
        if MinMax.ptMaxTrackSize.Y < MinMax.ptMinTrackSize.Y then
          MinMax.ptMaxTrackSize.Y := MinMax.ptMinTrackSize.Y;
        Exit;
      end;

    WM_NCHITTEST:
      Exit(HandleNcHitTest(ALParam));

    WM_NCMOUSEMOVE:
      if AWParam = HTMAXBUTTON then
      begin
        TrackNcLeave;
        SetMaxButtonState(True, FMaxPressed);
        Exit(0);
      end
      else
        SetMaxButtonState(False, False);

    WM_NCMOUSELEAVE:
      begin
        FTrackingNcLeave := False;
        SetMaxButtonState(False, False);
      end;

    WM_NCLBUTTONDOWN, WM_NCLBUTTONDBLCLK:
      if AWParam = HTMAXBUTTON then
      begin
        // Do not let DefWindowProc start its own (classic) button tracking.
        SetMaxButtonState(True, True);
        Exit(0);
      end
      else if AWParam = HTSYSMENU then
      begin
        // Window icon: themed system menu, double click closes. Not handled
        // by the client -> DefWindowProc shows the native menu.
        if (AMsg = WM_NCLBUTTONDOWN) and RequestSystemMenu(smsIcon, ScreenPoint) then
          Exit(0);
        if (AMsg = WM_NCLBUTTONDBLCLK) and RequestSystemMenu(smsIconDblClick, ScreenPoint) then
          Exit(0);
      end;

    WM_NCLBUTTONUP:
      if AWParam = HTMAXBUTTON then
      begin
        WasPressed := FMaxPressed;
        SetMaxButtonState(True, False);
        if WasPressed and (FClient <> nil) then
          FClient.ChromeMaxButtonClick;
        Exit(0);
      end;

    WM_NCRBUTTONDOWN, WM_NCRBUTTONDBLCLK:
      // Swallowed: DefWindowProc would wait for the button-up in its own loop
      // and then show the native system menu.
      if (AWParam = HTMAXBUTTON) or (AWParam = HTCAPTION) or (AWParam = HTSYSMENU) then
        Exit(0);

    WM_NCRBUTTONUP:
      if AWParam = HTMAXBUTTON then
        // Caption buttons have no context menu (like WinUI 3 windows).
        Exit(0)
      else if (AWParam = HTCAPTION) or (AWParam = HTSYSMENU) then
      begin
        if RequestSystemMenu(smsCaptionRightClick, ScreenPoint) then
          Exit(0);
        // Client has no menu of its own: DefWindowProc shows the native one.
        Exit(CallOldProc(WM_CONTEXTMENU, WPARAM(FWnd), ALParam));
      end;

    WM_SYSCOMMAND:
      case AWParam and $FFF0 of
        SC_KEYMENU:
          // lParam = character: Alt+Space. While the themed menu is open,
          // releasing Alt must not activate anything behind it.
          if IsPopupMenuVisible then
            Exit(0)
          else if (ALParam = VK_SPACE) and RequestSystemMenu(smsKeyboard, TPoint.Zero) then
            Exit(0);
        SC_MOUSEMENU:
          if RequestSystemMenu(smsIcon, TPoint.Zero) then
            Exit(0);
      end;

    WM_MOVE, WM_KILLFOCUS, WM_CANCELMODE:
      ClosePopupMenu;

    WM_ACTIVATEAPP:
      if AWParam = 0 then
        ClosePopupMenu;

    DwmColorizationColorChanged:
      if FClient <> nil then
        FClient.ChromeSystemThemeChanged;

    WM_NCACTIVATE:
      begin
        if AWParam = 0 then
          ClosePopupMenu;
        if (FClient <> nil) and (FLastActive <> (AWParam <> 0)) then
        begin
          FLastActive := AWParam <> 0;
          FClient.ChromeActiveChanged(FLastActive);
        end;
        // lParam = -1: activate/deactivate without repainting the (hidden) native caption.
        Exit(CallOldProc(AMsg, AWParam, LPARAM(-1)));
      end;

    WM_SIZE:
      begin
        ClosePopupMenu;
        Result := CallOldProc(AMsg, AWParam, ALParam);
        NotifyMaximized;
        // FMX repaints asynchronously (WM_PAINT after the sizing message), so
        // during a live resize the content trails the window frame and the
        // backdrop DWM already stretched. Paint now, within the size step.
        // Not for maximize / restore: DWM animates those itself.
        // WM_SIZE comes from inside WM_WINDOWPOSCHANGED, before FMX has set
        // the form bounds (TWinWindowHandle.WMWindowPosChanged): a paint here
        // was followed by a second full paint for the same step. The paint
        // waits for the end of WM_WINDOWPOSCHANGED then.
        if (FBackdrop <> wbdNone) and (AWParam = SIZE_RESTORED) and not FWasMaximized then
        begin
          if FInPosChanged > 0 then
            FSizeRedrawPending := True
          else
            RedrawWindow(FWnd, nil, 0, RDW_INVALIDATE or RDW_UPDATENOW or RDW_NOERASE);
        end;
        // Maximize / restore: DWM animates the old content of the window
        // until FMX presents the first frame of the new size, and shows that
        // old frame unscaled in the corner of the new window if the frame is
        // late. The render target is new; warming window-sized clip layers
        // in that first paint (WarmLayers, CWSFMX.WinUI.RoundedClip) made it
        // 2-4x slower (430 ms instead of 125 ms at 4K), longer than the
        // animation. That paint is treated like a live resize step (small
        // layers, no warming); a later paint warms the layers.
        if not FZoomPaintPending and ((AWParam = SIZE_MAXIMIZED) or
          ((AWParam = SIZE_RESTORED) and FWasMaximized)) then
        begin
          FZoomPaintPending := True;
          Inc(CWSFMXLiveResizeCount);
        end;
        FWasMaximized := AWParam = SIZE_MAXIMIZED;
        Exit;
      end;

    WM_WINDOWPOSCHANGED:
      begin
        Inc(FInPosChanged);
        try
          Result := CallOldProc(AMsg, AWParam, ALParam);
        finally
          Dec(FInPosChanged);
        end;
        if FSizeRedrawPending and (FInPosChanged = 0) then
        begin
          FSizeRedrawPending := False;
          RedrawWindow(FWnd, nil, 0, RDW_INVALIDATE or RDW_UPDATENOW or RDW_NOERASE);
        end;
        Exit;
      end;

    WM_ERASEBKGND:
      // Until the first FMX frame only; later erases stay FMX's (no erase,
      // no flicker on resize).
      if not FFirstPaintDone and (AWParam <> 0) then
      begin
        FillStartupBackground(HDC(AWParam));
        Exit(1);
      end;

    WM_PAINT:
      if not FFirstPaintDone or FZoomPaintPending then
      begin
        try
          Result := CallOldProc(AMsg, AWParam, ALParam);
        finally
          FFirstPaintDone := True;
          EndZoomPaint;
        end;
        Exit;
      end;

    WM_SETTEXT:
      begin
        Result := CallOldProc(AMsg, AWParam, ALParam);
        if FClient <> nil then
          FClient.ChromeCaptionChanged;
        Exit;
      end;

    WM_SETTINGCHANGE:
      if (ALParam <> 0) and (lstrcmpi(PChar(ALParam), 'ImmersiveColorSet') = 0) and (FClient <> nil) then
        FClient.ChromeSystemThemeChanged;

    WM_NCDESTROY:
      begin
        ClosePopupMenu;
        Wnd := FWnd;
        OldProc := FOldWndProc;
        Unhook;
        FWnd := 0;
        Exit(CallWindowProc(OldProc, Wnd, AMsg, AWParam, ALParam));
      end;
  end;
  Result := CallOldProc(AMsg, AWParam, ALParam);
end;

{$ENDIF}

end.
