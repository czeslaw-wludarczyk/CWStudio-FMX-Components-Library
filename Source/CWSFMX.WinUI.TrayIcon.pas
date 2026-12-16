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

unit CWSFMX.WinUI.TrayIcon;

{ TCWSFMXTrayIcon - an icon in the notification area of the task bar (system
  tray) for FMX, with the published interface of TTrayIcon of the VCL
  (Vcl.ExtCtrls): Visible, Hint, Icon, Icons + IconIndex, Animate,
  AnimateInterval, BalloonHint, BalloonTitle, BalloonTimeout, BalloonFlags,
  PopupMenu, ShowBalloonHint, Refresh, SetDefaultIcon and the mouse, click,
  balloon and animation events.

  The picture of the icon, first one that is set:

  1. VectorIcon: a TCWSFMXIcon (a glyph of Segoe Fluent Icons or a path
     imported from SVG), drawn in IconColor; IconColor Null picks black or
     white to match the light or dark task bar and follows a change of the
     Windows mode. The accent layer of a two-tone VectorIcon (AccentGlyph /
     AccentPath) is drawn in the Windows accent color, the shade that reads
     on the task bar (SystemAccentColorDark1 light, Light2 dark), and follows
     a change of the accent; with IconColor set both layers take IconColor.
  2. Icons[IconIndex]: a picture of an FMX image list.
  3. Icon: an FMX bitmap.
  4. The icon of the application (resource MAINICON of the executable).

  SetDefaultIcon shows Icon (or the application icon) until VectorIcon, Icons
  or IconIndex changes again, like the VCL. The picture is rendered at the
  small icon size of the DPI of the task bar (16 px at 100 %, 24 px at 150 %)
  and again when that DPI changes. Animate steps IconIndex through Icons every
  AnimateInterval ms (VectorIcon must be empty, it wins over Icons).

  Behavior of the VCL kept here: a right click (and Shift+F10 / the menu key
  on the focused icon) opens PopupMenu next to the pointer, after
  SetForegroundWindow, with a WM_NULL posted afterwards, so the menu closes
  when the user clicks elsewhere; the icon comes back when Explorer restarts
  (the TaskbarCreated message); it is removed when the component is
  destroyed or Windows ends the session. PopupMenu may be a TCWSFMXPopupMenu
  (the WinUI flyout) or a plain FMX TPopupMenu.

  The coordinates of the mouse events are FMX screen coordinates (the space
  of Screen.MousePos and TPopupMenu.Popup), not physical pixels as in the VCL.

  Shell_NotifyIcon with NOTIFYICON_VERSION_4: Enter or Space on the icon
  focused with the keyboard (Win+B) is a click, the tooltip is the standard
  one (NIF_SHOWTIP), the balloon is a Windows notification (toast) on
  Windows 10 and 11. In the Form Designer the icon is never shown. On other
  platforms the component keeps its properties and does nothing.

  Application in the tray (Windows only): HideToTray hides every visible form
  together with the task bar button, RestoreFromTray or a click on the icon
  (RestoreOnClick) brings them back. MinimizeToTray does it when the user
  minimizes the application. StartInTray starts the application with the icon
  only: the main form is created but not shown, so its OnShow fires the first
  time it comes out of the tray. Set StartInTray in the Object Inspector or in
  OnCreate of the form:

    TrayIcon1.StartInTray := FindCmdLineSwitch('tray');

  FMX puts the button on the task bar with the first form, so it can flash
  until the form is loaded. To avoid it, in the .dpr before CreateForm:

    if FindCmdLineSwitch('tray') then
      TCWSFMXTrayIcon.PrepareStartInTray;

  To send the application to the tray with the close button:

    procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    begin
      CanClose := FExiting;           // set by "Exit" of the tray menu
      if not CanClose then
        TrayIcon1.HideToTray;
    end;

    TrayIcon1.Hint := 'My application';
    TrayIcon1.VectorIcon.Glyph := #$E753;   // Cloud
    TrayIcon1.PopupMenu := TrayMenu;        // a TCWSFMXPopupMenu
    TrayIcon1.Visible := True;
    TrayIcon1.BalloonTitle := 'Backup';
    TrayIcon1.BalloonHint := 'The backup has finished.';
    TrayIcon1.BalloonFlags := bfInfo;
    TrayIcon1.ShowBalloonHint; }

interface

uses
  System.Classes, System.Types, System.UITypes, System.ImageList, System.Messaging,
  System.Generics.Collections, FMX.Types, FMX.Forms, FMX.Graphics, FMX.ImgList, FMX.Menus, CWSFMX.WinUI.Icon
  {$IFDEF MSWINDOWS}, Winapi.Messages{$ENDIF};

type
  /// <summary>Icon of the balloon (notification): none, information,
  /// warning or error (NIIF_NONE, NIIF_INFO, NIIF_WARNING, NIIF_ERROR).</summary>
  TCWSFMXBalloonFlags = (bfNone, bfInfo, bfWarning, bfError);

  /// <summary>Icon in the notification area of the task bar (system tray),
  /// the FMX counterpart of TTrayIcon of the VCL.</summary>
  TCWSFMXTrayIcon = class(TComponent)
  private
    FVisible: Boolean;
    FHint: string;
    FIcon: TBitmap;
    FVectorIcon: TCWSFMXIcon;
    FIconColor: TAlphaColor;
    FImageLink: TImageLink;
    FIconIndex: Integer;
    FAnimate: Boolean;
    FAnimateInterval: Cardinal;
    FBalloonHint: string;
    FBalloonTitle: string;
    FBalloonTimeout: Integer;
    FBalloonFlags: TCWSFMXBalloonFlags;
    FPopupMenu: TPopupMenu;
    { SetDefaultIcon: Icon or the application icon until the picture changes. }
    FDefaultIcon: Boolean;
    FOnClick: TNotifyEvent;
    FOnDblClick: TNotifyEvent;
    FOnMouseDown: TMouseEvent;
    FOnMouseUp: TMouseEvent;
    FOnMouseMove: TMouseMoveEvent;
    FOnBalloonClick: TNotifyEvent;
    FOnBalloonClose: TNotifyEvent;
    FOnAnimate: TNotifyEvent;
    FMinimizeToTray: Boolean;
    FStartInTray: Boolean;
    FRestoreOnClick: Boolean;
    FInTray: Boolean;
    FOnHideToTray: TNotifyEvent;
    FOnRestoreFromTray: TNotifyEvent;
    {$IFDEF MSWINDOWS}
    FWnd: THandle;
    FAdded: Boolean;
    FIconHandle: THandle;
    FIconShared: Boolean;
    FIconSize: Integer;
    FClicked: Boolean;
    FMouseContextMenu: Boolean;
    FLastKeySelect: UInt64;
    FAccentChangedId: TMessageSubscriptionId;
    { Application in the tray. }
    FHiddenForms: TList<TCommonCustomForm>; // without the main form
    FActiveForm: TCommonCustomForm;         // active when the forms were hidden
    FStartMainForm: TCommonCustomForm;      // held back by StartInTray
    FRestoring: Boolean;
    FMinimizeHook: THandle;
    FMainCaptionId: TMessageSubscriptionId;
    FFormsCreatedId: TMessageSubscriptionId;
    FBeforeShownId: TMessageSubscriptionId;
    procedure MainCaptionHandler(const Sender: TObject; const M: System.Messaging.TMessage);
    procedure FormsCreatedHandler(const Sender: TObject; const M: System.Messaging.TMessage);
    procedure BeforeShownHandler(const Sender: TObject; const M: System.Messaging.TMessage);
    class procedure HideAppWindow;
    class procedure ShowAppWindow;
    procedure FinishRestore;
    procedure UpdateMinimizeHook;
    procedure DoClick;
    procedure AccentChangedHandler(const Sender: TObject; const M: System.Messaging.TMessage);
    procedure WndProc(var Message: TMessage);
    procedure HandleTrayEvent(const AEvent: Cardinal; const AAnchor: TPoint);
    procedure AllocateWindow;
    function NotifyShell(const AMessage: Cardinal): Boolean;
    procedure AddIcon;
    procedure RemoveIcon;
    procedure RebuildIcon;
    procedure FreeIconHandle;
    procedure UpdateIcon;
    procedure UpdateTimer;
    procedure ShowPopupMenu(const AScreenPixel: TPoint);
    function RenderVectorIcon(const ASize: Integer): TBitmap;
    {$ENDIF}
    function GetImages: TCustomImageList;
    procedure SetImages(const Value: TCustomImageList);
    procedure SetVisible(const Value: Boolean);
    procedure SetHint(const Value: string);
    procedure SetIcon(const Value: TBitmap);
    procedure SetVectorIcon(const Value: TCWSFMXIcon);
    procedure SetIconColor(const Value: TAlphaColor);
    procedure SetIconIndex(const Value: Integer);
    procedure SetAnimate(const Value: Boolean);
    procedure SetAnimateInterval(const Value: Cardinal);
    procedure SetPopupMenu(const Value: TPopupMenu);
    procedure SetMinimizeToTray(const Value: Boolean);
    procedure BitmapChanged(Sender: TObject);
    procedure VectorIconChanged(Sender: TObject);
    procedure ImagesChanged(Sender: TObject);
    procedure IconChanged;
  protected
    /// <summary>Neither designing, loading nor destroying: the icon may be
    /// shown and rendered.</summary>
    function IsLive: Boolean;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    /// <summary>Called every AnimateInterval ms while Animate is on: fires
    /// OnAnimate and moves IconIndex to the next picture of Icons.</summary>
    procedure DoAnimate; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Renders the picture again and updates the icon and its tooltip
    /// in the notification area.</summary>
    procedure Refresh;
    /// <summary>Shows Icon, or the application icon when Icon is empty, until
    /// VectorIcon, Icons or IconIndex changes.</summary>
    procedure SetDefaultIcon;
    /// <summary>Shows BalloonHint with BalloonTitle and BalloonFlags as a
    /// balloon (a notification on Windows 10 and 11). The icon must be
    /// visible.</summary>
    procedure ShowBalloonHint; virtual;
    /// <summary>Removes the balloon shown by ShowBalloonHint.</summary>
    procedure HideBalloonHint;
    /// <summary>Hides the visible forms and the task bar button of the
    /// application; only the icon in the notification area stays (Visible is
    /// set to True). Called before the main form is shown for the first time,
    /// for example in its OnCreate, it works like StartInTray.</summary>
    procedure HideToTray;
    /// <summary>Shows the task bar button, the main form and the forms hidden
    /// by HideToTray, and brings the application to the front. Show of the main
    /// form does the same.</summary>
    procedure RestoreFromTray;
    /// <summary>Hides the task bar button before the first form exists. FMX
    /// creates it with the first form, so with StartInTray alone it can flash
    /// while the form loads. Call it in the .dpr before Application.CreateForm,
    /// only when the application starts in the tray; the main form, once
    /// shown, brings the button back.</summary>
    class procedure PrepareStartInTray;
    /// <summary>The application is hidden in the notification area.</summary>
    property InTray: Boolean read FInTray;
  published
    /// <summary>Shows the icon in the notification area (never in the Form Designer).
    /// False while the application is in the tray restores it, otherwise the
    /// user could not reach it any more.</summary>
    property Visible: Boolean read FVisible write SetVisible default False;
    /// <summary>Minimizing the application hides it in the notification area
    /// (HideToTray) instead of leaving its button on the task bar.</summary>
    property MinimizeToTray: Boolean read FMinimizeToTray write SetMinimizeToTray default False;
    /// <summary>The application starts in the notification area: no window, no
    /// task bar button. Read once, when Application.Run is about to show the
    /// main form; OnCreate of the form may still change it. Leave Visible of
    /// the main form False, a form with True shows itself while it loads.</summary>
    property StartInTray: Boolean read FStartInTray write FStartInTray default False;
    /// <summary>While the application is in the tray, a click on the icon (or
    /// Enter / Space) restores it, after OnClick.</summary>
    property RestoreOnClick: Boolean read FRestoreOnClick write FRestoreOnClick default True;
    /// <summary>Tooltip of the icon; Windows shows up to 127 characters.</summary>
    property Hint: string read FHint write SetHint;
    /// <summary>Picture of the icon when VectorIcon and Icons give none;
    /// scaled to the small icon size.</summary>
    property Icon: TBitmap read FIcon write SetIcon;
    /// <summary>Vector picture (glyph of an icon font or SVG path) drawn in
    /// IconColor; wins over Icons and Icon.</summary>
    property VectorIcon: TCWSFMXIcon read FVectorIcon write SetVectorIcon;
    /// <summary>Color of VectorIcon; Null = black on a light task bar, white
    /// on a dark one, the accent layer in the application accent
    /// (CWSFMXSetAppAccentColor) or the Windows accent color. A color
    /// set here draws both layers.</summary>
    property IconColor: TAlphaColor read FIconColor write SetIconColor default TAlphaColors.Null;
    /// <summary>Pictures for IconIndex and Animate.</summary>
    property Icons: TCustomImageList read GetImages write SetImages;
    /// <summary>Picture of Icons shown when VectorIcon is empty.</summary>
    property IconIndex: Integer read FIconIndex write SetIconIndex default 0;
    /// <summary>Steps IconIndex through Icons every AnimateInterval ms.</summary>
    property Animate: Boolean read FAnimate write SetAnimate default False;
    /// <summary>Milliseconds between two pictures of the animation.</summary>
    property AnimateInterval: Cardinal read FAnimateInterval write SetAnimateInterval default 1000;
    /// <summary>Text of the balloon (up to 255 characters).</summary>
    property BalloonHint: string read FBalloonHint write FBalloonHint;
    /// <summary>Title of the balloon (up to 63 characters).</summary>
    property BalloonTitle: string read FBalloonTitle write FBalloonTitle;
    /// <summary>Milliseconds the balloon stays; kept for the VCL, Windows
    /// Vista and later use the accessibility setting instead.</summary>
    property BalloonTimeout: Integer read FBalloonTimeout write FBalloonTimeout default 10000;
    /// <summary>Icon of the balloon.</summary>
    property BalloonFlags: TCWSFMXBalloonFlags read FBalloonFlags write FBalloonFlags default bfNone;
    /// <summary>Menu of a right click; a TCWSFMXPopupMenu opens as the WinUI flyout.</summary>
    property PopupMenu: TPopupMenu read FPopupMenu write SetPopupMenu;
    /// <summary>Left button released over the icon, or Enter / Space on the
    /// icon focused with the keyboard.</summary>
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
    property OnDblClick: TNotifyEvent read FOnDblClick write FOnDblClick;
    /// <summary>X, Y: the pointer in FMX screen coordinates.</summary>
    property OnMouseDown: TMouseEvent read FOnMouseDown write FOnMouseDown;
    /// <summary>X, Y: the pointer in FMX screen coordinates.</summary>
    property OnMouseUp: TMouseEvent read FOnMouseUp write FOnMouseUp;
    /// <summary>X, Y: the pointer in FMX screen coordinates.</summary>
    property OnMouseMove: TMouseMoveEvent read FOnMouseMove write FOnMouseMove;
    /// <summary>The user clicked the balloon (the notification).</summary>
    property OnBalloonClick: TNotifyEvent read FOnBalloonClick write FOnBalloonClick;
    /// <summary>The balloon closed without a click: timed out, dismissed or
    /// hidden.</summary>
    property OnBalloonClose: TNotifyEvent read FOnBalloonClose write FOnBalloonClose;
    /// <summary>Every step of the animation, before IconIndex moves on.</summary>
    property OnAnimate: TNotifyEvent read FOnAnimate write FOnAnimate;
    /// <summary>The application went to the tray, also at the start with StartInTray.</summary>
    property OnHideToTray: TNotifyEvent read FOnHideToTray write FOnHideToTray;
    /// <summary>The application came back from the tray.</summary>
    property OnRestoreFromTray: TNotifyEvent read FOnRestoreFromTray write FOnRestoreFromTray;
  end;

implementation

uses
  System.SysUtils, System.Math
  {$IFDEF MSWINDOWS}, Winapi.Windows, Winapi.ShellAPI, Winapi.DwmApi, System.Win.Registry, FMX.Platform,
  FMX.Platform.Win, FMX.Platform.Screen.Win, CWSFMX.WinUI.PopupMenu, CWSFMX.WinUI.Theme{$ENDIF};

type
  { Winapi.Windows declares a TBitmap record too. }
  TBitmap = FMX.Graphics.TBitmap;

{$IFDEF MSWINDOWS}

const
  TrayIconId = 1;
  AnimateTimerId = 1;
  MinTimerInterval = 10; // USER_TIMER_MINIMUM
  WM_CWSFMX_TRAY = WM_USER + 1;
  WM_CWSFMX_MINIMIZED = WM_USER + 2; // the application was minimized
  WM_CWSFMX_RESTORED = WM_USER + 3;  // the main form was shown by the application
  { Enter on the focused icon sends NIN_KEYSELECT twice in a row. }
  KeySelectRepeatMs = 100;
  LightTaskbarIconColor = $E4000000; // WinUI TextFillColorPrimary of the light theme
  DarkTaskbarIconColor = TAlphaColors.White;
  BalloonInfoFlags: array[TCWSFMXBalloonFlags] of DWORD = (NIIF_NONE, NIIF_INFO, NIIF_WARNING, NIIF_ERROR);

var
  GTaskbarCreated: Cardinal = 0;
  { The task bar button of the application is hidden. }
  GAppWindowHidden: Boolean = False;
  { Windows of the icons with MinimizeToTray, by their WinEvent hook. }
  GMinimizeHooks: TDictionary<THandle, THandle> = nil;

/// <summary>A cloaked window is shown and painted as usual, but not composed on
/// the screen (Windows 8 and later; does nothing on older systems).</summary>
procedure CloakForm(const AForm: TCommonCustomForm; const ACloak: Boolean);
const
  DwmaCloak = 13; // DWMWA_CLOAK
var
  Value: BOOL;
begin
  Value := ACloak;
  DwmSetWindowAttribute(FormToHWND(AForm), DwmaCloak, @Value, SizeOf(Value));
end;

/// <summary>Paints the whole form now and lets it appear. Windows drops the
/// content of a hidden window: without this it would be white until FMX paints.</summary>
procedure PaintAndUncloakForm(const AForm: TCommonCustomForm);
begin
  try
    RedrawWindow(FormToHWND(AForm), nil, 0, RDW_INVALIDATE or RDW_UPDATENOW or RDW_ALLCHILDREN);
    DwmFlush;
  finally
    CloakForm(AForm, False);
  end;
end;

/// <summary>A window of the application starts to be minimized, whatever did it:
/// the caption button, the task bar button, Win+Down or WindowState.</summary>
procedure MinimizeEventProc(hWinEventHook: THandle; event: DWORD; hwnd: HWND; idObject, idChild: Longint;
  idEventThread, dwmsEventTime: DWORD); stdcall;
var
  Wnd: THandle;
begin
  if (GMinimizeHooks <> nil) and GMinimizeHooks.TryGetValue(hWinEventHook, Wnd) then
    PostMessage(Wnd, WM_CWSFMX_MINIMIZED, 0, 0);
end;

/// <summary>Small icon size in pixels at the DPI of the task bar.</summary>
function TrayIconPixelSize: Integer;
var
  Dpi: Cardinal;
  Tray: HWND;
begin
  Result := 0;
  if TOSVersion.Check(10) and (TOSVersion.Build >= 14393) then
  begin
    Dpi := 0;
    Tray := Winapi.Windows.FindWindow('Shell_TrayWnd', nil);
    if Tray <> 0 then
      Dpi := GetDpiForWindow(Tray);
    if Dpi = 0 then
      Dpi := GetDpiForSystem;
    Result := GetSystemMetricsForDpi(SM_CXSMICON, Dpi);
  end;
  if Result <= 0 then
    Result := GetSystemMetrics(SM_CXSMICON);
  if Result <= 0 then
    Result := 16;
end;

function IsTaskbarLight: Boolean;
const
  PersonalizeKey = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize';
  SystemUsesLightTheme = 'SystemUsesLightTheme';
var
  Reg: TRegistry;
begin
  Result := False;
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly(PersonalizeKey) and Reg.ValueExists(SystemUsesLightTheme) then
      Result := Reg.ReadInteger(SystemUsesLightTheme) <> 0;
  finally
    Reg.Free;
  end;
end;

/// <summary>Physical screen pixels to FMX screen coordinates.</summary>
function ScreenPixelToFmx(const APoint: TPoint): TPointF;
var
  Service: IFMXMultiDisplayService;
  Obj: TObject;
begin
  if TPlatformServices.Current.SupportsPlatformService(IFMXMultiDisplayService, Service) then
  begin
    Obj := Service as TObject;
    if Obj is TWinMultiDisplay then
      Exit(TWinMultiDisplay(Obj).PxToDp(APoint));
  end;
  Result := TPointF.Create(APoint);
end;

function CursorPosFmx: TPointF;
var
  P: TPoint;
begin
  if not GetCursorPos(P) then
    P := TPoint.Create(0, 0);
  Result := ScreenPixelToFmx(P);
end;

function KeyShiftState: TShiftState;
begin
  Result := [];
  if GetKeyState(VK_SHIFT) < 0 then
    Include(Result, ssShift);
  if GetKeyState(VK_CONTROL) < 0 then
    Include(Result, ssCtrl);
  if GetKeyState(VK_MENU) < 0 then
    Include(Result, ssAlt);
end;

/// <summary>A copy of ABitmap fitted (aspect kept, centered) into ASize x ASize pixels.</summary>
function FitBitmap(const ABitmap: TBitmap; const ASize: Integer): TBitmap;
var
  Src, Dest: TRectF;
begin
  Result := TBitmap.Create(ASize, ASize);
  try
    if Result.Canvas.BeginScene then
    try
      Result.Canvas.Clear(TAlphaColors.Null);
      Src := TRectF.Create(0, 0, ABitmap.Width, ABitmap.Height);
      Dest := Src.FitInto(TRectF.Create(0, 0, ASize, ASize));
      Result.Canvas.DrawBitmap(ABitmap, Src, Dest, 1, False);
    finally
      Result.Canvas.EndScene;
    end;
  except
    Result.Free;
    raise;
  end;
end;

/// <summary>Straight (not premultiplied) value of a color channel.</summary>
function Unpremultiply(const AChannel, AAlpha: Cardinal): Cardinal; inline;
begin
  Result := AChannel * 255 div AAlpha;
  if Result > 255 then
    Result := 255;
end;

/// <summary>HICON from an FMX bitmap (premultiplied BGRA); 0 on failure.</summary>
function BitmapToIcon(const ABitmap: TBitmap): HICON;
var
  W, H, X, Y: Integer;
  Info: TBitmapInfo;
  Bits: Pointer;
  DC: HDC;
  ColorBmp, MaskBmp: HBITMAP;
  MaskBits: TBytes;
  Data: TBitmapData;
  Src, Dest: PCardinal;
  Pixel, A: Cardinal;
  IconInfo: TIconInfo;
begin
  Result := 0;
  W := ABitmap.Width;
  H := ABitmap.Height;
  if (W <= 0) or (H <= 0) then
    Exit;
  FillChar(Info, SizeOf(Info), 0);
  Info.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
  Info.bmiHeader.biWidth := W;
  Info.bmiHeader.biHeight := -H; // top-down
  Info.bmiHeader.biPlanes := 1;
  Info.bmiHeader.biBitCount := 32;
  Info.bmiHeader.biCompression := BI_RGB;
  Bits := nil;
  DC := GetDC(0);
  try
    ColorBmp := CreateDIBSection(DC, Info, DIB_RGB_COLORS, Bits, 0, 0);
  finally
    ReleaseDC(0, DC);
  end;
  if ColorBmp = 0 then
    Exit;
  try
    if (Bits = nil) or not ABitmap.Map(TMapAccess.Read, Data) then
      Exit;
    try
      // An icon wants straight alpha; FMX bitmaps are premultiplied.
      for Y := 0 to H - 1 do
      begin
        Src := Data.GetScanline(Y);
        Dest := PCardinal(PByte(Bits) + Y * W * 4);
        for X := 0 to W - 1 do
        begin
          Pixel := Src^;
          A := Pixel shr 24;
          if A = 0 then
            Dest^ := 0
          else if A = 255 then
            Dest^ := Pixel
          else
            Dest^ := (A shl 24) or (Unpremultiply((Pixel shr 16) and $FF, A) shl 16) or
              (Unpremultiply((Pixel shr 8) and $FF, A) shl 8) or Unpremultiply(Pixel and $FF, A);
          Inc(Src);
          Inc(Dest);
        end;
      end;
    finally
      ABitmap.Unmap(Data);
    end;
    // The mask is ignored for a 32-bit icon with alpha, but must exist.
    SetLength(MaskBits, ((W + 15) div 16) * 2 * H);
    MaskBmp := CreateBitmap(W, H, 1, 1, Pointer(MaskBits));
    if MaskBmp = 0 then
      Exit;
    try
      IconInfo.fIcon := True;
      IconInfo.xHotspot := 0;
      IconInfo.yHotspot := 0;
      IconInfo.hbmMask := MaskBmp;
      IconInfo.hbmColor := ColorBmp;
      Result := CreateIconIndirect(IconInfo);
    finally
      DeleteObject(MaskBmp);
    end;
  finally
    DeleteObject(ColorBmp);
  end;
end;

/// <summary>The application icon (MAINICON of the executable), else the
/// generic one of Windows (shared: must not be destroyed).</summary>
function LoadApplicationIcon(const ASize: Integer; out AShared: Boolean): HICON;
begin
  AShared := False;
  Result := LoadImage(MainInstance, 'MAINICON', IMAGE_ICON, ASize, ASize, LR_DEFAULTCOLOR);
  if Result = 0 then
  begin
    Result := LoadImage(0, IDI_APPLICATION, IMAGE_ICON, ASize, ASize, LR_SHARED);
    AShared := True;
  end;
end;

{$ENDIF}

{ TCWSFMXTrayIcon }

constructor TCWSFMXTrayIcon.Create(AOwner: TComponent);
begin
  inherited;
  FAnimateInterval := 1000;
  FRestoreOnClick := True;
  FBalloonTimeout := 10000;
  FIconColor := TAlphaColors.Null;
  FIcon := TBitmap.Create;
  FIcon.OnChange := BitmapChanged;
  FVectorIcon := TCWSFMXIcon.Create(Self);
  FVectorIcon.OnChange := VectorIconChanged;
  FImageLink := TImageLink.Create;
  FImageLink.IgnoreIndex := True;
  FImageLink.OnChange := ImagesChanged;
  {$IFDEF MSWINDOWS}
  FAccentChangedId := TMessageManager.DefaultManager.SubscribeToMessage(TCWSFMXAccentChangedMessage,
    AccentChangedHandler);
  FHiddenForms := TList<TCommonCustomForm>.Create;
  if not (csDesigning in ComponentState) then
  begin
    FMainCaptionId := TMessageManager.DefaultManager.SubscribeToMessage(TMainCaptionChangedMessage,
      MainCaptionHandler);
    FFormsCreatedId := TMessageManager.DefaultManager.SubscribeToMessage(TFormsCreatedMessage,
      FormsCreatedHandler);
    FBeforeShownId := TMessageManager.DefaultManager.SubscribeToMessage(TFormBeforeShownMessage,
      BeforeShownHandler);
  end;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
procedure TCWSFMXTrayIcon.AccentChangedHandler(const Sender: TObject; const M: System.Messaging.TMessage);
begin
  // The application accent changed: the accent layer follows it.
  if FAdded and IsLive and (FIconColor = TAlphaColors.Null) and not FVectorIcon.IsEmpty and
    FVectorIcon.HasAccent then
    UpdateIcon;
end;
{$ENDIF}

destructor TCWSFMXTrayIcon.Destroy;
begin
  {$IFDEF MSWINDOWS}
  TMessageManager.DefaultManager.Unsubscribe(TCWSFMXAccentChangedMessage, FAccentChangedId);
  // Without the icon nothing would bring the hidden application back.
  if FInTray and (Application <> nil) and not Application.Terminated and (Application.MainForm <> nil) and
    not (csDestroying in Application.MainForm.ComponentState) then
    RestoreFromTray;
  if not (csDesigning in ComponentState) then
  begin
    TMessageManager.DefaultManager.Unsubscribe(TMainCaptionChangedMessage, FMainCaptionId);
    TMessageManager.DefaultManager.Unsubscribe(TFormsCreatedMessage, FFormsCreatedId);
    TMessageManager.DefaultManager.Unsubscribe(TFormBeforeShownMessage, FBeforeShownId);
  end;
  UpdateMinimizeHook; // csDestroying: removes it
  if FWnd <> 0 then
  begin
    KillTimer(FWnd, AnimateTimerId);
    RemoveIcon;
    DeallocateHWnd(FWnd);
    FWnd := 0;
  end;
  FreeIconHandle;
  FreeAndNil(FHiddenForms);
  {$ENDIF}
  FImageLink.OnChange := nil;
  FreeAndNil(FImageLink);
  FreeAndNil(FVectorIcon);
  FreeAndNil(FIcon);
  inherited;
end;

function TCWSFMXTrayIcon.IsLive: Boolean;
begin
  Result := ComponentState * [csDesigning, csLoading, csDestroying] = [];
end;

procedure TCWSFMXTrayIcon.Loaded;
begin
  inherited;
  {$IFDEF MSWINDOWS}
  if FVisible and IsLive then
    AddIcon;
  UpdateMinimizeHook;
  // Early, so that the task bar button does not flash at the start.
  if FStartInTray and IsLive and (Application.MainForm = nil) then
    HideAppWindow;
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if Operation <> opRemove then
    Exit;
  if AComponent = FPopupMenu then
    FPopupMenu := nil;
  if (FImageLink <> nil) and (AComponent = FImageLink.Images) then
    FImageLink.Images := nil;
  {$IFDEF MSWINDOWS}
  if AComponent is TCommonCustomForm then
  begin
    if FHiddenForms <> nil then
      FHiddenForms.Remove(TCommonCustomForm(AComponent));
    if AComponent = FActiveForm then
      FActiveForm := nil;
  end;
  {$ENDIF}
end;

function TCWSFMXTrayIcon.GetImages: TCustomImageList;
begin
  Result := TCustomImageList(FImageLink.Images);
end;

procedure TCWSFMXTrayIcon.SetImages(const Value: TCustomImageList);
begin
  if FImageLink.Images = Value then
    Exit;
  if FImageLink.Images <> nil then
    FImageLink.Images.RemoveFreeNotification(Self);
  // Fires ImagesChanged.
  FImageLink.Images := Value;
  if Value <> nil then
    Value.FreeNotification(Self);
end;

procedure TCWSFMXTrayIcon.SetPopupMenu(const Value: TPopupMenu);
begin
  if FPopupMenu = Value then
    Exit;
  if FPopupMenu <> nil then
    FPopupMenu.RemoveFreeNotification(Self);
  FPopupMenu := Value;
  if FPopupMenu <> nil then
    FPopupMenu.FreeNotification(Self);
end;

procedure TCWSFMXTrayIcon.SetVisible(const Value: Boolean);
begin
  if FVisible = Value then
    Exit;
  FVisible := Value;
  {$IFDEF MSWINDOWS}
  if not IsLive then
    Exit;
  if FVisible then
    AddIcon
  else
  begin
    RestoreFromTray;
    RemoveIcon;
  end;
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.SetMinimizeToTray(const Value: Boolean);
begin
  if FMinimizeToTray = Value then
    Exit;
  FMinimizeToTray := Value;
  {$IFDEF MSWINDOWS}
  UpdateMinimizeHook;
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.SetHint(const Value: string);
begin
  if FHint = Value then
    Exit;
  FHint := Value;
  {$IFDEF MSWINDOWS}
  if FAdded then
    NotifyShell(NIM_MODIFY);
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.SetIcon(const Value: TBitmap);
begin
  // Assign fires BitmapChanged.
  FIcon.Assign(Value);
end;

procedure TCWSFMXTrayIcon.SetVectorIcon(const Value: TCWSFMXIcon);
begin
  FVectorIcon.Assign(Value);
end;

procedure TCWSFMXTrayIcon.SetIconColor(const Value: TAlphaColor);
begin
  if FIconColor = Value then
    Exit;
  FIconColor := Value;
  if not FVectorIcon.IsEmpty then
    IconChanged;
end;

procedure TCWSFMXTrayIcon.SetIconIndex(const Value: Integer);
begin
  if FIconIndex = Value then
    Exit;
  FIconIndex := Value;
  FDefaultIcon := False;
  IconChanged;
end;

procedure TCWSFMXTrayIcon.SetAnimate(const Value: Boolean);
begin
  if FAnimate = Value then
    Exit;
  FAnimate := Value;
  {$IFDEF MSWINDOWS}
  UpdateTimer;
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.SetAnimateInterval(const Value: Cardinal);
begin
  if FAnimateInterval = Value then
    Exit;
  FAnimateInterval := Value;
  {$IFDEF MSWINDOWS}
  UpdateTimer;
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.BitmapChanged(Sender: TObject);
begin
  IconChanged;
end;

procedure TCWSFMXTrayIcon.VectorIconChanged(Sender: TObject);
begin
  FDefaultIcon := False;
  IconChanged;
end;

procedure TCWSFMXTrayIcon.ImagesChanged(Sender: TObject);
begin
  FDefaultIcon := False;
  IconChanged;
end;

procedure TCWSFMXTrayIcon.IconChanged;
begin
  {$IFDEF MSWINDOWS}
  // Hidden icons render when they are added.
  if FAdded and IsLive then
    UpdateIcon;
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.Refresh;
begin
  {$IFDEF MSWINDOWS}
  if FAdded and IsLive then
    UpdateIcon;
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.SetDefaultIcon;
begin
  FDefaultIcon := True;
  IconChanged;
end;

procedure TCWSFMXTrayIcon.DoAnimate;
var
  Images: TCustomImageList;
begin
  if Assigned(FOnAnimate) then
    FOnAnimate(Self);
  Images := GetImages;
  if (Images <> nil) and (FIconIndex < Images.Count - 1) then
    IconIndex := FIconIndex + 1
  else
    IconIndex := 0;
end;

procedure TCWSFMXTrayIcon.ShowBalloonHint;
{$IFDEF MSWINDOWS}
var
  Data: TNotifyIconData;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if not FAdded then
    Exit;
  FillChar(Data, SizeOf(Data), 0);
  Data.cbSize := TNotifyIconData.SizeOf;
  Data.Wnd := FWnd;
  Data.uID := TrayIconId;
  Data.uFlags := NIF_INFO;
  StrPLCopy(Data.szInfo, FBalloonHint, Length(Data.szInfo) - 1);
  StrPLCopy(Data.szInfoTitle, FBalloonTitle, Length(Data.szInfoTitle) - 1);
  Data.dwInfoFlags := BalloonInfoFlags[FBalloonFlags];
  // uTimeout shares its place with uVersion; only NIM_SETVERSION reads uVersion.
  Data.uTimeout := Cardinal(Max(0, FBalloonTimeout));
  Shell_NotifyIcon(NIM_MODIFY, @Data);
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.HideBalloonHint;
{$IFDEF MSWINDOWS}
var
  Data: TNotifyIconData;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if not FAdded then
    Exit;
  // NIF_INFO with an empty text removes the balloon.
  FillChar(Data, SizeOf(Data), 0);
  Data.cbSize := TNotifyIconData.SizeOf;
  Data.Wnd := FWnd;
  Data.uID := TrayIconId;
  Data.uFlags := NIF_INFO;
  Shell_NotifyIcon(NIM_MODIFY, @Data);
  {$ENDIF}
end;

class procedure TCWSFMXTrayIcon.PrepareStartInTray;
begin
  {$IFDEF MSWINDOWS}
  HideAppWindow;
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.HideToTray;
{$IFDEF MSWINDOWS}
var
  I: Integer;
  Form: TCommonCustomForm;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if FInTray or (csDesigning in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  if Application.MainForm = nil then
  begin
    // Application.Run has not shown the main form yet.
    FStartInTray := True;
    Exit;
  end;
  Visible := True;
  FInTray := True;
  FActiveForm := Screen.ActiveForm;
  if FActiveForm <> nil then
    FActiveForm.FreeNotification(Self);
  FHiddenForms.Clear;
  for I := 0 to Screen.FormCount - 1 do
  begin
    Form := Screen.Forms[I];
    if Form.Visible and (Form <> Application.MainForm) and (Form.FormStyle <> TFormStyle.Popup) then
    begin
      FHiddenForms.Add(Form);
      Form.FreeNotification(Self);
    end;
  end;
  // Otherwise Hide of one form activates the next one.
  Screen.ActiveForm := nil;
  for Form in FHiddenForms.ToArray do
    Form.Hide;
  Form := Application.MainForm;
  if Form.Visible then
  begin
    { FMX minimizes the application and shows its window on every
      WM_WINDOWPOSCHANGED of a minimized main form (TPlatformWin.MinimizeApp),
      also of a hidden one: the task bar button would come back. The form is
      restored first, cloaked, so that nothing shows on the screen. }
    CloakForm(Form, True);
    try
      if IsIconic(ApplicationHWND) then
        ShowWindow(ApplicationHWND, SW_SHOWNOACTIVATE);
      if IsIconic(FormToHWND(Form)) then
        ShowWindow(FormToHWND(Form), SW_SHOWNOACTIVATE);
      Form.Hide;
    finally
      CloakForm(Form, False);
    end;
  end;
  HideAppWindow;
  if Assigned(FOnHideToTray) then
    FOnHideToTray(Self);
  {$ENDIF}
end;

procedure TCWSFMXTrayIcon.RestoreFromTray;
begin
  {$IFDEF MSWINDOWS}
  if not FInTray or FRestoring then
    Exit;
  FRestoring := True;
  try
    // BeforeShownHandler ends the tray state before the window shows up.
    if Application.MainForm <> nil then
      Application.MainForm.Show;
    FInTray := False;
    ShowAppWindow;
  finally
    FRestoring := False;
    // Also after an exception: the main form must not stay cloaked.
    FinishRestore;
  end;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}

procedure TCWSFMXTrayIcon.MainCaptionHandler(const Sender: TObject; const M: System.Messaging.TMessage);
begin
  { TApplication.CreateMainForm sends this message between assigning MainForm
    and showing it. Without a main form it shows nothing; TFormsCreatedMessage
    follows at once and gives the form back. }
  if FStartInTray and IsLive and not Application.Terminated and (FStartMainForm = nil) and
    (FFormsCreatedId <> 0) and (Application.MainForm <> nil) and (Sender = Application.MainForm) and
    not Application.MainForm.Visible and (TFmxFormState.WasNotShown in Application.MainForm.FormState) then
  begin
    FStartMainForm := Application.MainForm;
    Application.MainForm := nil;
  end;
end;

procedure TCWSFMXTrayIcon.FormsCreatedHandler(const Sender: TObject; const M: System.Messaging.TMessage);
begin
  if FStartMainForm <> nil then
  begin
    Application.MainForm := FStartMainForm;
    FStartMainForm := nil;
    HideToTray;
  end;
end;

procedure TCWSFMXTrayIcon.BeforeShownHandler(const Sender: TObject; const M: System.Messaging.TMessage);
var
  Form: TCommonCustomForm;
  Placement: TWindowPlacement;
begin
  if not GAppWindowHidden or (csDestroying in ComponentState) and not FRestoring then
    Exit;
  Form := TFormBeforeShownMessage(M).Value;
  // Another form (a dialog of the tray menu) leaves the application in the tray.
  if (Form = nil) or (Form <> Application.MainForm) then
    Exit;
  if Form.WindowState = TWindowState.wsMinimized then
  begin
    // Show would minimize the application again.
    Placement.length := SizeOf(Placement);
    if GetWindowPlacement(FormToHWND(Form), Placement) and (Placement.flags and WPF_RESTORETOMAXIMIZED <> 0) then
      Form.WindowState := TWindowState.wsMaximized
    else
      Form.WindowState := TWindowState.wsNormal;
  end;
  // Uncloaked by FinishRestore, when the form is restored and painted.
  if FInTray then
    CloakForm(Form, True);
  ShowAppWindow;
  if FInTray and not FRestoring then
  begin
    // The application called Show itself: the rest follows when it is done.
    FInTray := False;
    PostMessage(FWnd, WM_CWSFMX_RESTORED, 0, 0);
  end;
end;

{ FMX puts one window of zero size on the task bar, the owner of all forms
  (ApplicationHWND). Hiding it removes the button; the forms stay as they are. }
class procedure TCWSFMXTrayIcon.HideAppWindow;
begin
  ShowWindow(ApplicationHWND, SW_HIDE);
  GAppWindowHidden := True;
end;

class procedure TCWSFMXTrayIcon.ShowAppWindow;
begin
  if not GAppWindowHidden then
    Exit;
  GAppWindowHidden := False;
  // Restores a minimized window too.
  ShowWindow(ApplicationHWND, SW_SHOWNOACTIVATE);
end;

procedure TCWSFMXTrayIcon.FinishRestore;
var
  Form: TCommonCustomForm;
begin
  { Showing a main form that was minimized, FMX minimizes the application
    again (TPlatformWin.MinimizeApp in WM_WINDOWPOSCHANGED) before it
    restores the form. }
  if IsIconic(ApplicationHWND) then
    ShowWindow(ApplicationHWND, SW_SHOWNOACTIVATE);
  if Application.MainForm <> nil then
    PaintAndUncloakForm(Application.MainForm);
  for Form in FHiddenForms.ToArray do
    // OnShow of a form may free another one.
    if FHiddenForms.Contains(Form) then
    begin
      CloakForm(Form, True);
      try
        Form.Show;
      finally
        if FHiddenForms.Contains(Form) then
          PaintAndUncloakForm(Form);
      end;
    end;
  FHiddenForms.Clear;
  Form := FActiveForm;
  FActiveForm := nil;
  if (Form = nil) or not Form.Visible then
    Form := Application.MainForm;
  if (Form <> nil) and Form.Visible then
  begin
    Form.Activate;
    SetForegroundWindow(FormToHWND(Form));
  end;
  if Assigned(FOnRestoreFromTray) and not (csDestroying in ComponentState) then
    FOnRestoreFromTray(Self);
end;

procedure TCWSFMXTrayIcon.UpdateMinimizeHook;
begin
  if FMinimizeToTray and IsLive then
  begin
    if FMinimizeHook <> 0 then
      Exit;
    AllocateWindow;
    FMinimizeHook := SetWinEventHook(EVENT_SYSTEM_MINIMIZESTART, EVENT_SYSTEM_MINIMIZESTART, 0,
      MinimizeEventProc, GetCurrentProcessId, GetCurrentThreadId, WINEVENT_OUTOFCONTEXT);
    if FMinimizeHook <> 0 then
    begin
      if GMinimizeHooks = nil then
        GMinimizeHooks := TDictionary<THandle, THandle>.Create;
      GMinimizeHooks.AddOrSetValue(FMinimizeHook, FWnd);
    end;
  end
  else if FMinimizeHook <> 0 then
  begin
    UnhookWinEvent(FMinimizeHook);
    if GMinimizeHooks <> nil then
      GMinimizeHooks.Remove(FMinimizeHook);
    FMinimizeHook := 0;
  end;
end;

procedure TCWSFMXTrayIcon.DoClick;
var
  WasInTray: Boolean;
begin
  // OnClick may hide the application itself: that click does not restore it.
  WasInTray := FInTray;
  if Assigned(FOnClick) then
    FOnClick(Self);
  if WasInTray and FRestoreOnClick then
    RestoreFromTray;
end;

procedure TCWSFMXTrayIcon.AllocateWindow;
begin
  if FWnd = 0 then
    FWnd := AllocateHWnd(WndProc);
end;

function TCWSFMXTrayIcon.NotifyShell(const AMessage: Cardinal): Boolean;
var
  Data: TNotifyIconData;
begin
  FillChar(Data, SizeOf(Data), 0);
  Data.cbSize := TNotifyIconData.SizeOf;
  Data.Wnd := FWnd;
  Data.uID := TrayIconId;
  if AMessage <> NIM_DELETE then
  begin
    // NIF_SHOWTIP: with NOTIFYICON_VERSION_4 the standard tooltip needs it.
    Data.uFlags := NIF_MESSAGE or NIF_ICON or NIF_TIP or NIF_SHOWTIP;
    Data.uCallbackMessage := WM_CWSFMX_TRAY;
    Data.hIcon := FIconHandle;
    StrPLCopy(Data.szTip, FHint, Length(Data.szTip) - 1);
  end;
  Result := Shell_NotifyIcon(AMessage, @Data);
  if Result and (AMessage = NIM_ADD) then
  begin
    Data.uVersion := NOTIFYICON_VERSION_4;
    Shell_NotifyIcon(NIM_SETVERSION, @Data);
  end;
end;

procedure TCWSFMXTrayIcon.AddIcon;
begin
  AllocateWindow;
  if FWnd = 0 then
    Exit;
  RebuildIcon;
  // Fails while Explorer is not running; TaskbarCreated adds it later.
  FAdded := NotifyShell(NIM_ADD);
  UpdateTimer;
end;

procedure TCWSFMXTrayIcon.RemoveIcon;
begin
  if FAdded then
    NotifyShell(NIM_DELETE);
  FAdded := False;
  UpdateTimer;
end;

procedure TCWSFMXTrayIcon.UpdateIcon;
var
  OldIcon: THandle;
  OldShared: Boolean;
begin
  // The shell copies the icon: the old one is freed after the new one is in.
  OldIcon := FIconHandle;
  OldShared := FIconShared;
  FIconHandle := 0;
  FIconShared := False;
  RebuildIcon;
  NotifyShell(NIM_MODIFY);
  if (OldIcon <> 0) and not OldShared then
    DestroyIcon(OldIcon);
end;

procedure TCWSFMXTrayIcon.FreeIconHandle;
begin
  if (FIconHandle <> 0) and not FIconShared then
    DestroyIcon(FIconHandle);
  FIconHandle := 0;
  FIconShared := False;
end;

function TCWSFMXTrayIcon.RenderVectorIcon(const ASize: Integer): TBitmap;
var
  Color, Accent: TAlphaColor;
  Light: Boolean;
begin
  Color := FIconColor;
  Accent := FIconColor;
  if Color = TAlphaColors.Null then
  begin
    Light := IsTaskbarLight;
    if Light then
      Color := LightTaskbarIconColor
    else
      Color := DarkTaskbarIconColor;
    // The accent shade of the palette of the task bar theme.
    Accent := Color;
    if FVectorIcon.HasAccent then
      Accent := TCWSFMXPalette.ForMode(not Light, TCWSFMXAccentColors.Current).IconAccentFill;
  end;
  Result := TBitmap.Create(ASize, ASize);
  try
    if Result.Canvas.BeginScene then
    try
      Result.Canvas.Clear(TAlphaColors.Null);
      // The bitmap is in pixels and the icon is 16 dp: PaintTwoTone moves by
      // the offset itself, the rectangle by the rest of the scaled offset.
      FVectorIcon.PaintTwoTone(Result.Canvas, FVectorIcon.OffsetRect(TRectF.Create(0, 0, ASize, ASize),
        ASize / 16 - 1), Color, Accent, 1);
    finally
      Result.Canvas.EndScene;
    end;
  except
    Result.Free;
    raise;
  end;
end;

procedure TCWSFMXTrayIcon.RebuildIcon;
var
  Size: Integer;
  Images: TCustomImageList;
  Source: TBitmap;
  Rendered, Fitted: TBitmap;
  NewIcon: HICON;
  Shared: Boolean;
begin
  Size := TrayIconPixelSize;
  Rendered := nil;
  Fitted := nil;
  NewIcon := 0;
  Shared := False;
  try
    Source := nil;
    if not FDefaultIcon then
    begin
      Images := GetImages;
      if not FVectorIcon.IsEmpty then
      begin
        Rendered := RenderVectorIcon(Size);
        Source := Rendered;
      end
      else if (Images <> nil) and (FIconIndex >= 0) and (FIconIndex < Images.Count) then
        // Owned by the image list (its cache).
        Source := Images.Bitmap(TSizeF.Create(Size, Size), FIconIndex);
    end;
    if (Source = nil) and not FIcon.IsEmpty then
      Source := FIcon;
    if Source <> nil then
    begin
      if (Source.Width <> Size) or (Source.Height <> Size) then
      begin
        Fitted := FitBitmap(Source, Size);
        Source := Fitted;
      end;
      NewIcon := BitmapToIcon(Source);
    end;
  finally
    Fitted.Free;
    Rendered.Free;
  end;
  if NewIcon = 0 then
    NewIcon := LoadApplicationIcon(Size, Shared);
  FreeIconHandle;
  FIconHandle := NewIcon;
  FIconShared := Shared;
  FIconSize := Size;
end;

procedure TCWSFMXTrayIcon.UpdateTimer;
var
  Interval: Cardinal;
begin
  if FWnd = 0 then
    Exit;
  KillTimer(FWnd, AnimateTimerId);
  if FAnimate and FAdded and IsLive then
  begin
    Interval := FAnimateInterval;
    if Interval < MinTimerInterval then
      Interval := MinTimerInterval;
    SetTimer(FWnd, AnimateTimerId, Interval, nil);
  end;
end;

procedure TCWSFMXTrayIcon.ShowPopupMenu(const AScreenPixel: TPoint);
var
  P: TPointF;
  Menu: TCWSFMXPopupMenu;
  OldTopmost: Boolean;
begin
  if FPopupMenu = nil then
    Exit;
  P := ScreenPixelToFmx(AScreenPixel);
  { The known trick of a notification icon menu: the application must be in
    the foreground, or the menu does not close when the user clicks
    elsewhere; WM_NULL afterwards makes the next click on the icon work.
    The hidden window is enough and does not raise a form. }
  SetForegroundWindow(FWnd);
  FPopupMenu.PopupComponent := Owner;
  if FPopupMenu is TCWSFMXPopupMenu then
  begin
    { The task bar and the overflow flyout of the hidden icons ("^") are
      topmost: a flyout that is not would open under them. The flyout reads
      Topmost when it opens, so the old value comes back at once. (A plain
      FMX TPopupMenu is a popup form, which FMX makes topmost itself.) }
    Menu := TCWSFMXPopupMenu(FPopupMenu);
    OldTopmost := Menu.Topmost;
    Menu.Topmost := True;
    try
      Menu.Popup(P.X, P.Y);
    finally
      Menu.Topmost := OldTopmost;
    end;
  end
  else
    FPopupMenu.Popup(P.X, P.Y);
  PostMessage(FWnd, WM_NULL, 0, 0);
end;

procedure TCWSFMXTrayIcon.HandleTrayEvent(const AEvent: Cardinal; const AAnchor: TPoint);
var
  P: TPointF;
  Pixel: TPoint;
  Tick: UInt64;

  procedure MouseDown(const AButton: TMouseButton; const AShift: TShiftState);
  begin
    if Assigned(FOnMouseDown) then
    begin
      P := CursorPosFmx;
      FOnMouseDown(Self, AButton, KeyShiftState + AShift, P.X, P.Y);
    end;
  end;

  procedure MouseUp(const AButton: TMouseButton; const AShift: TShiftState);
  begin
    if Assigned(FOnMouseUp) then
    begin
      P := CursorPosFmx;
      FOnMouseUp(Self, AButton, KeyShiftState + AShift, P.X, P.Y);
    end;
  end;

begin
  case AEvent of
    WM_MOUSEMOVE:
      if Assigned(FOnMouseMove) then
      begin
        P := CursorPosFmx;
        FOnMouseMove(Self, KeyShiftState, P.X, P.Y);
      end;
    WM_LBUTTONDOWN:
      begin
        MouseDown(TMouseButton.mbLeft, [ssLeft]);
        FClicked := True;
      end;
    WM_LBUTTONUP:
      begin
        if FClicked then
        begin
          FClicked := False;
          DoClick;
        end;
        MouseUp(TMouseButton.mbLeft, [ssLeft]);
      end;
    WM_RBUTTONDOWN:
      MouseDown(TMouseButton.mbRight, [ssRight]);
    WM_RBUTTONUP:
      begin
        MouseUp(TMouseButton.mbRight, [ssRight]);
        // WM_CONTEXTMENU follows: open at the pointer.
        FMouseContextMenu := True;
      end;
    WM_MBUTTONDOWN:
      MouseDown(TMouseButton.mbMiddle, [ssMiddle]);
    WM_MBUTTONUP:
      MouseUp(TMouseButton.mbMiddle, [ssMiddle]);
    WM_LBUTTONDBLCLK, WM_RBUTTONDBLCLK, WM_MBUTTONDBLCLK:
      if Assigned(FOnDblClick) then
        FOnDblClick(Self);
    WM_CONTEXTMENU:
      begin
        // Right click, or Shift+F10 / the menu key on the focused icon.
        if not FMouseContextMenu or not GetCursorPos(Pixel) then
          Pixel := AAnchor;
        FMouseContextMenu := False;
        ShowPopupMenu(Pixel);
      end;
    NIN_KEYSELECT:
      begin
        Tick := TThread.GetTickCount64;
        if Tick - FLastKeySelect >= KeySelectRepeatMs then
        begin
          FLastKeySelect := Tick;
          DoClick;
        end;
      end;
    NIN_BALLOONUSERCLICK:
      if Assigned(FOnBalloonClick) then
        FOnBalloonClick(Self);
    NIN_BALLOONTIMEOUT, NIN_BALLOONHIDE:
      if Assigned(FOnBalloonClose) then
        FOnBalloonClose(Self);
  end;
end;

procedure TCWSFMXTrayIcon.WndProc(var Message: TMessage);
var
  Anchor: TPoint;
begin
  try
    if Message.Msg = WM_CWSFMX_TRAY then
    begin
      // NOTIFYICON_VERSION_4: LOWORD(lParam) = event, wParam = anchor point.
      Anchor := TPoint.Create(SmallInt(LoWord(Cardinal(Message.WParam))),
        SmallInt(HiWord(Cardinal(Message.WParam))));
      HandleTrayEvent(LoWord(Cardinal(Message.LParam)), Anchor);
      Message.Result := 0;
      Exit;
    end;
    if (GTaskbarCreated <> 0) and (Cardinal(Message.Msg) = GTaskbarCreated) then
    begin
      // Explorer restarted, or the DPI of the task bar changed.
      FAdded := False;
      if FVisible and IsLive then
        AddIcon;
      Message.Result := 0;
      Exit;
    end;
    case Message.Msg of
      WM_CWSFMX_MINIMIZED:
        // Only the whole application, and only if it still is minimized.
        if FMinimizeToTray and (Application.MainForm <> nil) and Application.MainForm.Visible and
          (IsIconic(ApplicationHWND) or IsIconic(FormToHWND(Application.MainForm))) then
          HideToTray;
      WM_CWSFMX_RESTORED:
        if not FInTray then
          FinishRestore;
      WM_TIMER:
        if Message.WParam = AnimateTimerId then
        begin
          if FAdded then
            DoAnimate;
        end
        else
          Message.Result := DefWindowProc(FWnd, Message.Msg, Message.WParam, Message.LParam);
      WM_QUERYENDSESSION:
        Message.Result := 1;
      WM_ENDSESSION:
        begin
          if Message.WParam <> 0 then
            RemoveIcon;
          Message.Result := 0;
        end;
      WM_SETTINGCHANGE, WM_DISPLAYCHANGE:
        begin
          // Light / dark task bar (auto IconColor) or another icon size.
          if FAdded and IsLive and ((TrayIconPixelSize <> FIconSize) or
            ((Message.Msg = WM_SETTINGCHANGE) and (Message.LParam <> 0) and
            (FIconColor = TAlphaColors.Null) and not FVectorIcon.IsEmpty and
            (string(PChar(Message.LParam)) = 'ImmersiveColorSet'))) then
            UpdateIcon;
          Message.Result := DefWindowProc(FWnd, Message.Msg, Message.WParam, Message.LParam);
        end;
      WM_DWMCOLORIZATIONCOLORCHANGED:
        begin
          // The Windows accent color changed: the accent layer follows it.
          if FAdded and IsLive and (FIconColor = TAlphaColors.Null) and not FVectorIcon.IsEmpty and
            FVectorIcon.HasAccent then
            UpdateIcon;
          Message.Result := DefWindowProc(FWnd, Message.Msg, Message.WParam, Message.LParam);
        end;
    else
      Message.Result := DefWindowProc(FWnd, Message.Msg, Message.WParam, Message.LParam);
    end;
  except
    Application.HandleException(Self);
  end;
end;

{$ENDIF}

initialization
  {$IFDEF MSWINDOWS}
  GTaskbarCreated := RegisterWindowMessage('TaskbarCreated');
  {$ENDIF}

finalization
  {$IFDEF MSWINDOWS}
  FreeAndNil(GMinimizeHooks);
  {$ENDIF}

end.
