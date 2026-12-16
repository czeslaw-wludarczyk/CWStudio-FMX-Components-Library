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

unit CWSFMX.WinUI.Form;

{ TCWSFMXFormWinUI - FMX form with a WinUI 3 / Windows 11 style custom title bar.

  Usage: change the ancestor of your form from TForm to TCWSFMXFormWinUI
  (and add CWSFMX.WinUI.Form to uses). The title bar is aligned to the
  top of the client area; the rest of the form is free for your controls.

  On Windows the native caption is removed but the native frame is kept,
  so window shadow, rounded corners, Aero Snap (dragging to screen edges),
  Snap Layouts (hover over maximize), Win+Arrow keys and all window
  animations work exactly like in native Windows 11 apps. The system menu
  (Alt+Space, right click on the caption, click on the icon) is replaced by
  a themed one - see TitleBar.SystemMenu.

  USAGE

  File > New > Other > Delphi > CWStudio gives a ready WinUI 3 form; for an
  existing form change its ancestor and the class line of the .fmx designer
  file is kept. Then:

    Theme := wtSystem;                 // wtLight, wtDark
    AccentColor := TAlphaColors.Null;  // Null = the application accent
                                       // (CWSFMXSetAppAccentColor), else
                                       // the Windows accent color
    Backdrop := wbdMica;               // Windows 11 22H2+ material; the
                                       // wbd* and wc* names come from
                                       // CWSFMX.WinUI.WindowChrome
    Corners := wcDefault;
    OnThemeChanged := FormThemeChanged;

  AccentColor gives the whole form (every control in it) an accent of your
  own, with the WinUI shades generated from the color; a single button or
  dialog can still override it with its own AccentColor. Left Null, the form
  takes the accent of the application, if CWSFMXSetAppAccentColor set one,
  and the Windows accent otherwise. Palette holds all
  WinUI color tokens of the current theme - use it to paint your own
  controls, and repaint them in OnThemeChanged. IsDarkTheme tells which
  theme is in force, IsCustomChromeActive whether the custom title bar is
  really on (it is a Windows feature), IsBackdropActive whether the OS draws
  the material. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.SysUtils, System.Messaging,
  FMX.Types, FMX.Forms, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.TitleBar, CWSFMX.WinUI.WindowChrome,
  CWSFMX.WinUI.SystemMenu, CWSFMX.WinUI.Graphics;

type
  TCWSFMXFormWinUI = class(TForm, ICWSFMXTitleBarHost, ICWSFMXTitleBarCaptionButtonsHost,
    ICWSFMXWindowChromeClient, ICWSFMXSystemMenuHost, ICWSFMXPaletteSource, ICWSFMXXYFocusArea)
  private
    FXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
    FTitleBar: TCWSFMXTitleBar;
    FChrome: ICWSFMXWindowChrome;
    FTheme: TCWSFMXTheme;
    FUseThemeBackground: Boolean;
    FIsDarkTheme: Boolean;
    FPalette: TCWSFMXPalette;
    FAccentColor: TAlphaColor;
    FBackdrop: TCWSFMXBackdrop;
    FBorderKind: TCWSFMXBorderKind;
    FBorderColor: TAlphaColor;
    FCorners: TCWSFMXWindowCorners;
    FOnThemeChanged: TNotifyEvent;
    FOnDeviceRestored: TNotifyEvent;
    FDeviceRestoredId: TMessageSubscriptionId;
    FAccentChangedId: TMessageSubscriptionId;
    procedure DeviceRestoredHandler(const Sender: TObject; const M: TMessage);
    procedure AccentChangedHandler(const Sender: TObject; const M: TMessage);
    { ICWSFMXXYFocusArea }
    function GetXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
    procedure SetTitleBar(const Value: TCWSFMXTitleBar);
    function GetSystemMenu: TCWSFMXSystemMenu;
    procedure SetTheme(const Value: TCWSFMXTheme);
    procedure SetUseThemeBackground(const Value: Boolean);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetBackdrop(const Value: TCWSFMXBackdrop);
    procedure SetBorderKind(const Value: TCWSFMXBorderKind);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetCorners(const Value: TCWSFMXWindowCorners);
    procedure AttachChrome;
    procedure ApplyFrame;
    function CanMinimize: Boolean;
    function CanMaximize: Boolean;
    function CanClose: Boolean;
    procedure UpdateCaptionButtons;
    { ICWSFMXTitleBarHost }
    function GetWindowCaption: string;
    procedure MinimizeWindow;
    procedure ToggleMaximizeWindow;
    procedure CloseWindow;
    procedure TitleBarAttach(const ABar: TCWSFMXTitleBar);
    procedure TitleBarDetach(const ABar: TCWSFMXTitleBar);
    { ICWSFMXTitleBarCaptionButtonsHost }
    procedure CaptionButtonShowChanged(const AKind: TCWSFMXTitleBarButtonKind; const AShow: Boolean);
    { ICWSFMXWindowChromeClient }
    function ChromeHitTest(const AClientPoint: TPointF): TCWSFMXHitArea;
    procedure ChromeActiveChanged(const AActive: Boolean);
    procedure ChromeMaximizedChanged(const AMaximized: Boolean);
    procedure ChromeMaxButtonState(const AHover, APressed: Boolean);
    procedure ChromeMaxButtonClick;
    procedure ChromeCaptionChanged;
    procedure ChromeSystemThemeChanged;
    function ChromeSystemMenuRequest(const ASource: TCWSFMXSysMenuSource;
      const AScreenPoint: TPoint): Boolean;
    { ICWSFMXSystemMenuHost }
    function GetSystemMenuChrome: ICWSFMXWindowChrome;
    function GetSystemMenuPalette: TCWSFMXPalette;
    function GetSystemMenuAnchor: TPointF;
    { ICWSFMXPaletteSource }
    function GetPalette: TCWSFMXPalette;
  protected
    procedure CreateHandle; override;
    procedure DestroyHandle; override;
    procedure GetDeltaStreams(Proc: TGetStreamProc); override;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    /// <summary>Called by FMX after BorderIcons / BorderStyle change (also in the
    /// Form Designer, where the inherited part does nothing).</summary>
    procedure Recreate; override;
    procedure DoThemeChanged; virtual;
    procedure DoDeviceRestored; virtual;
  public
    /// <summary>After the FMX handling: an arrow key nobody used moves the focus
    /// (XY focus navigation) when the focused control is in an enabled area.</summary>
    procedure KeyDown(var Key: Word; var KeyChar: System.WideChar; Shift: TShiftState); override;
    procedure InitializeNewForm; override;
    destructor Destroy; override;
    /// <summary>Re-applies the current theme to the title bar, window background and frame.</summary>
    procedure ApplyTheme;
    /// <summary>True when the custom chrome is active (native caption hidden).</summary>
    function IsCustomChromeActive: Boolean;
    /// <summary>True when the OS draws the Backdrop material behind the form
    /// (Windows 11 22H2+, custom chrome active, UseThemeBackground = True).</summary>
    function IsBackdropActive: Boolean;
    /// <summary>Resolved theme (wtSystem -> OS setting).</summary>
    property IsDarkTheme: Boolean read FIsDarkTheme;
    /// <summary>All WinUI 3 color tokens of the current theme and accent color -
    /// use them to paint your own controls. Refreshed before OnThemeChanged.</summary>
    property Palette: TCWSFMXPalette read FPalette;
    /// <summary>Themed window system menu (Alt+Space, icon, right click on the
    /// caption). Same object as TitleBar.SystemMenu, where it is set up in the
    /// Object Inspector.</summary>
    property SystemMenu: TCWSFMXSystemMenu read GetSystemMenu;
  published
    property TitleBar: TCWSFMXTitleBar read FTitleBar write SetTitleBar;
    property Theme: TCWSFMXTheme read FTheme write SetTheme default wtSystem;
    /// <summary>Paints the form background with the WinUI theme color (Fill), or
    /// leaves it transparent for the Backdrop material.</summary>
    property UseThemeBackground: Boolean read FUseThemeBackground write SetUseThemeBackground default True;
    /// <summary>Accent color of the palette. Null (default) = the system accent
    /// color with the shades generated by Windows.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor default TAlphaColorRec.Null;
    /// <summary>System material behind the content (Mica is what WinUI Gallery
    /// uses). Drawn by the OS compositor. Needs Windows 11 22H2; older systems
    /// show the solid theme color.</summary>
    property Backdrop: TCWSFMXBackdrop read FBackdrop write SetBackdrop default wbdNone;
    /// <summary>Window border line (Windows 11): system default / none / BorderColor.</summary>
    property BorderKind: TCWSFMXBorderKind read FBorderKind write SetBorderKind default wbkSystem;
    /// <summary>Used when BorderKind = wbkCustom. Assigning a color selects wbkCustom.</summary>
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default TAlphaColorRec.Null;
    /// <summary>Corner shape of the window (Windows 11).</summary>
    property Corners: TCWSFMXWindowCorners read FCorners write SetCorners default wcDefault;
    /// <summary>WinUI XYFocusKeyboardNavigation of the page root: xyfEnabled lets
    /// the arrow keys move the focus to the nearest control in that direction
    /// in the whole form (controls that use the arrows themselves, such as text
    /// boxes, sliders or lists, keep them). Default xyfAuto = off, as in WinUI.
    /// TCWSFMXScrollBox and TCWSFMXPanel have the same property for parts of
    /// the form.</summary>
    property XYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation read FXYFocusKeyboardNavigation
      write FXYFocusKeyboardNavigation default xyfAuto;
    property OnThemeChanged: TNotifyEvent read FOnThemeChanged write FOnThemeChanged;
    /// <summary>The graphics device was lost and is back (driver reset, virtual
    /// GPU under load). The library, the FMX style and the style books are
    /// restored already; load the pictures of the application again here
    /// (TImage, TImageList, ProfilePicture): FMX lost them.</summary>
    property OnDeviceRestored: TNotifyEvent read FOnDeviceRestored write FOnDeviceRestored;
  end;

implementation

{$IFDEF MSWINDOWS}
uses
  // Makes partial repaints of the Direct2D canvas cost the dirty area only.
  CWSFMX.WinUI.CanvasD2D;
{$ENDIF}

{ TCWSFMXFormWinUI }

function TCWSFMXFormWinUI.GetXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
begin
  Result := FXYFocusKeyboardNavigation;
end;

procedure TCWSFMXFormWinUI.KeyDown(var Key: Word; var KeyChar: System.WideChar; Shift: TShiftState);
begin
  inherited;
  // The focused control and AfterDialogKey (scroll boxes and panels with
  // their own area) had the key first; what is left moves the focus.
  if (Key <> 0) and (KeyChar = #0) then
    XYFocusKeyDown(Self, Key, Shift);
end;

procedure TCWSFMXFormWinUI.InitializeNewForm;
begin
  inherited;
  FTheme := wtSystem;
  FUseThemeBackground := True;
  FAccentColor := TAlphaColorRec.Null;
  FBorderColor := TAlphaColorRec.Null;

  // The title bar is a separate component (TCWSFMXTitleBar) dropped on the form;
  // it registers itself through TitleBarAttach.
  if not (csDesigning in ComponentState) then
    FChrome := CreateWindowChrome(Self, Self);

  FDeviceRestoredId := TMessageManager.DefaultManager.SubscribeToMessage(TCWSFMXDeviceRestoredMessage,
    DeviceRestoredHandler);
  FAccentChangedId := TMessageManager.DefaultManager.SubscribeToMessage(TCWSFMXAccentChangedMessage,
    AccentChangedHandler);

  ApplyTheme;
  AttachChrome;
end;

procedure TCWSFMXFormWinUI.AccentChangedHandler(const Sender: TObject; const M: TMessage);
begin
  // The application accent only matters while the form has no accent of its own.
  if ([csDestroying, csLoading] * ComponentState = []) and (FAccentColor = TAlphaColorRec.Null) then
    ApplyTheme;
end;

procedure TCWSFMXFormWinUI.DeviceRestoredHandler(const Sender: TObject; const M: TMessage);
begin
  if [csDestroying, csLoading] * ComponentState = [] then
    DoDeviceRestored;
end;

procedure TCWSFMXFormWinUI.DoDeviceRestored;
begin
  if Assigned(FOnDeviceRestored) then
    FOnDeviceRestored(Self);
end;

procedure TCWSFMXFormWinUI.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FTitleBar) then
    FTitleBar := nil;
end;

procedure TCWSFMXFormWinUI.TitleBarAttach(const ABar: TCWSFMXTitleBar);
begin
  if (ABar = nil) or (FTitleBar = ABar) then
    Exit;
  if (FTitleBar <> nil) and (FTitleBar <> ABar) then
    FTitleBar.Parent := nil; // the form has one title bar
  FTitleBar := ABar;
  FTitleBar.FreeNotification(Self);
  if csLoading in ComponentState then
    Exit; // Loaded finishes the setup
  ApplyTheme;
  UpdateCaptionButtons;
  FTitleBar.LayoutContent;
  AttachChrome;
end;

procedure TCWSFMXFormWinUI.TitleBarDetach(const ABar: TCWSFMXTitleBar);
begin
  if FTitleBar <> ABar then
    Exit;
  FTitleBar := nil;
  if csDestroying in ComponentState then
    Exit;
  // Without a title bar the native caption comes back.
  if FChrome <> nil then
    FChrome.Detach;
end;

destructor TCWSFMXFormWinUI.Destroy;
begin
  TMessageManager.DefaultManager.Unsubscribe(TCWSFMXAccentChangedMessage, FAccentChangedId);
  TMessageManager.DefaultManager.Unsubscribe(TCWSFMXDeviceRestoredMessage, FDeviceRestoredId);
  if FTitleBar <> nil then
    FTitleBar.SystemMenu.DisconnectHost;
  // Keep the hook (custom frame) until WM_NCDESTROY, only stop the callbacks
  // into this half-destroyed form.
  if FChrome <> nil then
    FChrome.DisconnectClient;
  inherited; // frees FTitleBar and with it the system menu
  FChrome := nil;
end;

function TCWSFMXFormWinUI.GetSystemMenu: TCWSFMXSystemMenu;
begin
  if FTitleBar <> nil then
    Result := FTitleBar.SystemMenu
  else
    Result := nil;
end;

procedure TCWSFMXFormWinUI.AttachChrome;
begin
  // No title bar on the form = nothing to replace the caption with, the
  // native one stays.
  if (FChrome <> nil) and (FTitleBar <> nil) and IsHandleAllocated then
  begin
    FChrome.Attach;
    ApplyFrame;
    // Windows without a caption (Transparency = True is a borderless layered
    // window, BorderStyle = None) get no custom chrome: like in a plain FMX
    // form nothing of the caption is shown then.
    if FTitleBar <> nil then
      FTitleBar.SetHostHidden(not FChrome.IsAttached);
  end;
end;

procedure TCWSFMXFormWinUI.ApplyFrame;
begin
  if FChrome = nil then
    Exit;
  FChrome.SetDarkMode(FIsDarkTheme);
  if FUseThemeBackground then
    FChrome.SetBackdrop(FBackdrop)
  else
    FChrome.SetBackdrop(wbdNone);
  FChrome.SetBorder(FBorderKind, FBorderColor);
  FChrome.SetCorners(FCorners);
end;

procedure TCWSFMXFormWinUI.CreateHandle;
begin
  inherited;
  AttachChrome;
end;

procedure TCWSFMXFormWinUI.DestroyHandle;
begin
  // Intentionally no FChrome.Detach: the window procedure unhooks itself on
  // WM_NCDESTROY. Detaching earlier lets Windows recalc the frame of the
  // still visible window and the native caption flashes during closing.
  inherited;
end;

procedure TCWSFMXFormWinUI.GetDeltaStreams(Proc: TGetStreamProc);
begin
  // Frees the TDeviceInfo FMX loses here (see CWSFMXBeginFormLoad).
  CWSFMXBeginFormLoad;
  try
    inherited;
  finally
    CWSFMXEndFormLoad;
  end;
end;

procedure TCWSFMXFormWinUI.Loaded;
begin
  inherited;
  ApplyTheme;
  UpdateCaptionButtons;
  if FTitleBar <> nil then
  begin
    // No custom chrome on this platform -> keep the native caption only.
    if not (csDesigning in ComponentState) and (FChrome = nil) then
      FTitleBar.SetHostHidden(True);
    // Older forms may store TitleBar.ShowMinimizeButton/ShowMaximizeButton = False
    // with the icon still in BorderIcons: the title bar setting wins.
    if CanMinimize and not FTitleBar.ShowMinimizeButton then
      BorderIcons := BorderIcons - [TBorderIcon.biMinimize];
    if CanMaximize and not FTitleBar.ShowMaximizeButton then
      BorderIcons := BorderIcons - [TBorderIcon.biMaximize];
    FTitleBar.LayoutContent;
    // The handle may exist already (created before the title bar was loaded).
    AttachChrome;
  end;
end;

procedure TCWSFMXFormWinUI.CaptionButtonShowChanged(const AKind: TCWSFMXTitleBarButtonKind;
  const AShow: Boolean);
var
  Icon: TBorderIcon;
begin
  if [csLoading, csDestroying] * ComponentState <> [] then
    Exit;
  case AKind of
    tbkMinimize: Icon := TBorderIcon.biMinimize;
    tbkMaximize: Icon := TBorderIcon.biMaximize;
  else
    Exit; // the close button has no own border icon (biSystemMenu covers all)
  end;
  // Recreate (called by the BorderIcons setter) updates the title bar again.
  if AShow then
    BorderIcons := BorderIcons + [Icon]
  else
    BorderIcons := BorderIcons - [Icon];
end;

procedure TCWSFMXFormWinUI.Recreate;
begin
  inherited;
  UpdateCaptionButtons;
end;

function TCWSFMXFormWinUI.CanClose: Boolean;
begin
  // Like Windows: without the system menu there are no caption buttons at all.
  Result := TBorderIcon.biSystemMenu in BorderIcons;
end;

function TCWSFMXFormWinUI.CanMinimize: Boolean;
begin
  // Tool windows have only the close button.
  Result := CanClose and (TBorderIcon.biMinimize in BorderIcons) and
    not (BorderStyle in [TFmxFormBorderStyle.ToolWindow, TFmxFormBorderStyle.SizeToolWin]);
end;

function TCWSFMXFormWinUI.CanMaximize: Boolean;
begin
  Result := CanClose and (TBorderIcon.biMaximize in BorderIcons) and
    not (BorderStyle in [TFmxFormBorderStyle.ToolWindow, TFmxFormBorderStyle.SizeToolWin]);
end;

procedure TCWSFMXFormWinUI.UpdateCaptionButtons;
begin
  if FTitleBar <> nil then
    FTitleBar.SetCaptionButtonsAllowed(CanMinimize, CanMaximize, CanClose);
end;

function TCWSFMXFormWinUI.IsBackdropActive: Boolean;
begin
  Result := (FBackdrop <> wbdNone) and FUseThemeBackground and (FChrome <> nil) and
    FChrome.IsBackdropSupported(FBackdrop);
end;

procedure TCWSFMXFormWinUI.ApplyTheme;
var
  Accent: TCWSFMXAccentColors;
  BarPalette: TCWSFMXPalette;
begin
  FIsDarkTheme := ResolveDarkMode(FTheme);
  if FAccentColor = TAlphaColorRec.Null then
    Accent := TCWSFMXAccentColors.Current
  else
    Accent := TCWSFMXAccentColors.FromColor(FAccentColor);
  FPalette := TCWSFMXPalette.ForMode(FIsDarkTheme, Accent);

  BarPalette := FPalette;
  if IsBackdropActive then
  begin
    // The material shows through wherever nothing is painted.
    BarPalette.TitleBarBackground := TAlphaColorRec.Null;
    BarPalette.TitleBarInactiveBackground := TAlphaColorRec.Null;
  end;
  if FTitleBar <> nil then
    FTitleBar.ApplyPalette(BarPalette);

  if FUseThemeBackground then
  begin
    // A solid fill keeps FMX from painting the 'backgroundstyle' of the style
    // book; a fully transparent one clears the form to transparent pixels,
    // which is where the OS composes the backdrop material.
    Fill.Kind := TBrushKind.Solid;
    if IsBackdropActive then
      Fill.Color := TAlphaColorRec.Null
    else
      Fill.Color := FPalette.WindowBackground;
  end;
  ApplyFrame;
  // WinUI controls (scroll box, ...) repaint with the new palette.
  NotifyPaletteClients(Self);
  DoThemeChanged;
end;

procedure TCWSFMXFormWinUI.DoThemeChanged;
begin
  if Assigned(FOnThemeChanged) and not (csLoading in ComponentState) then
    FOnThemeChanged(Self);
end;

function TCWSFMXFormWinUI.IsCustomChromeActive: Boolean;
begin
  Result := (FChrome <> nil) and FChrome.IsAttached;
end;

procedure TCWSFMXFormWinUI.SetTheme(const Value: TCWSFMXTheme);
begin
  if FTheme <> Value then
  begin
    FTheme := Value;
    if not (csLoading in ComponentState) then
      ApplyTheme;
  end;
end;

procedure TCWSFMXFormWinUI.SetTitleBar(const Value: TCWSFMXTitleBar);
begin
  if FTitleBar = Value then
    Exit;
  if Value = nil then
  begin
    if FTitleBar <> nil then
      FTitleBar.Parent := nil;
    Exit;
  end;
  // Choosing a bar in the Object Inspector puts it on this form.
  if Value.Parent = nil then
    Value.Parent := Self;
  TitleBarAttach(Value);
end;

procedure TCWSFMXFormWinUI.SetUseThemeBackground(const Value: Boolean);
begin
  if FUseThemeBackground <> Value then
  begin
    FUseThemeBackground := Value;
    if not (csLoading in ComponentState) then
      ApplyTheme;
  end;
end;

procedure TCWSFMXFormWinUI.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    if not (csLoading in ComponentState) then
      ApplyTheme;
  end;
end;

procedure TCWSFMXFormWinUI.SetBackdrop(const Value: TCWSFMXBackdrop);
begin
  if FBackdrop <> Value then
  begin
    FBackdrop := Value;
    if not (csLoading in ComponentState) then
      ApplyTheme;
  end;
end;

procedure TCWSFMXFormWinUI.SetBorderKind(const Value: TCWSFMXBorderKind);
begin
  if FBorderKind <> Value then
  begin
    FBorderKind := Value;
    ApplyFrame;
  end;
end;

procedure TCWSFMXFormWinUI.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    // While loading BorderKind is streamed on its own.
    if not (csLoading in ComponentState) then
      FBorderKind := wbkCustom;
    ApplyFrame;
  end;
end;

procedure TCWSFMXFormWinUI.SetCorners(const Value: TCWSFMXWindowCorners);
begin
  if FCorners <> Value then
  begin
    FCorners := Value;
    ApplyFrame;
  end;
end;

{ ICWSFMXTitleBarHost }

function TCWSFMXFormWinUI.GetWindowCaption: string;
begin
  Result := Caption;
end;

procedure TCWSFMXFormWinUI.MinimizeWindow;
begin
  if not CanMinimize then
    Exit;
  if IsCustomChromeActive then
    FChrome.Minimize
  else
    WindowState := TWindowState.wsMinimized;
end;

procedure TCWSFMXFormWinUI.ToggleMaximizeWindow;
begin
  if not CanMaximize then
    Exit;
  if IsCustomChromeActive then
    FChrome.ToggleMaximize
  else if WindowState = TWindowState.wsMaximized then
    WindowState := TWindowState.wsNormal
  else
    WindowState := TWindowState.wsMaximized;
end;

procedure TCWSFMXFormWinUI.CloseWindow;
begin
  Close;
end;

{ ICWSFMXWindowChromeClient }

function TCWSFMXFormWinUI.ChromeHitTest(const AClientPoint: TPointF): TCWSFMXHitArea;
begin
  if FTitleBar = nil then
    Result := whaNone
  else
    Result := FTitleBar.HitTestArea(AClientPoint);
end;

procedure TCWSFMXFormWinUI.ChromeActiveChanged(const AActive: Boolean);
begin
  if FTitleBar <> nil then
    FTitleBar.SetWindowActive(AActive);
end;

procedure TCWSFMXFormWinUI.ChromeMaximizedChanged(const AMaximized: Boolean);
begin
  if FTitleBar <> nil then
  begin
    FTitleBar.SetWindowMaximized(AMaximized);
    FTitleBar.SetMaxButtonNonClientState(False, False);
  end;
end;

procedure TCWSFMXFormWinUI.ChromeMaxButtonState(const AHover, APressed: Boolean);
begin
  if FTitleBar <> nil then
    FTitleBar.SetMaxButtonNonClientState(AHover, APressed);
end;

procedure TCWSFMXFormWinUI.ChromeMaxButtonClick;
begin
  ToggleMaximizeWindow;
end;

procedure TCWSFMXFormWinUI.ChromeCaptionChanged;
begin
  if FTitleBar <> nil then
    FTitleBar.Repaint;
end;

procedure TCWSFMXFormWinUI.ChromeSystemThemeChanged;
begin
  // App mode or accent color changed: both end up in the palette.
  if (FTheme = wtSystem) or (FAccentColor = TAlphaColorRec.Null) then
    ApplyTheme;
end;

function TCWSFMXFormWinUI.ChromeSystemMenuRequest(const ASource: TCWSFMXSysMenuSource;
  const AScreenPoint: TPoint): Boolean;
begin
  Result := (SystemMenu <> nil) and SystemMenu.HandleRequest(ASource, AScreenPoint);
end;

{ ICWSFMXSystemMenuHost }

function TCWSFMXFormWinUI.GetSystemMenuChrome: ICWSFMXWindowChrome;
begin
  Result := FChrome;
end;

function TCWSFMXFormWinUI.GetSystemMenuPalette: TCWSFMXPalette;
begin
  Result := FPalette;
end;

function TCWSFMXFormWinUI.GetPalette: TCWSFMXPalette;
begin
  Result := FPalette;
end;

function TCWSFMXFormWinUI.GetSystemMenuAnchor: TPointF;
begin
  // Below the title bar at the left edge, where Windows opens the native menu.
  if (FTitleBar <> nil) and FTitleBar.Visible then
    Result := TPointF.Create(0, FTitleBar.Height)
  else
    Result := TPointF.Zero;
end;

end.
