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
unit CWSFMX.WinUI.ToolTip;

{ WinUI 3 ToolTip for the Hint of every FMX control.

  Drop one TCWSFMXToolTip anywhere in the application (the main form is a good
  place): from then on the Hint of any control (ShowHint, ParentShowHint and
  the "short|long" format of FMX, actions included) shows as a WinUI ToolTip
  on every form of the application, instead of the native Windows tooltip that
  FMX uses. Without a hint of its own a control shows the hint of the nearest
  parent that has one.

  Behavior from ToolTipService / ToolTip of microsoft-ui-xaml:
  - Opens 2 x SPI_GETMOUSEHOVERTIME (800 ms by default) after the pointer
    came to the control, 1.5 x when another tooltip was open less than 200 ms
    before (moving along a tool bar).
  - Placed above the pointer, centered, 20 px away (DEFAULT_MOUSE_OFFSET,
    PlacementMode Top); below it when there is no room.
  - Closes when the pointer leaves the control, on a mouse button, and after
    SPI_GETMESSAGEDURATION (5 s by default); it then stays closed until the
    pointer comes to another control.
  - The look of ToolTip_themeresources.xaml (CWSFMX.WinUI.ToolTipPopup.Win).

  Windows only; on other platforms the component does nothing and FMX shows
  its own hints. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.ToolTipPopup.Win{$ENDIF};

type
  /// <summary>Side of the pointer a tooltip opens on.</summary>
  TCWSFMXToolTipPlacement = (ttpTop, ttpBottom, ttpLeft, ttpRight);

  /// <summary>Lets the application change or cancel a tooltip right before it opens.</summary>
  TCWSFMXToolTipShowEvent = procedure(Sender: TObject; const AControl: TControl; var AText: string;
    var APlacement: TCWSFMXToolTipPlacement; var AShow: Boolean) of object;

  /// <summary>WinUI 3 ToolTip for the Hint of every control of the application.</summary>
  TCWSFMXToolTip = class(TComponent)
  private
    FEnabled: Boolean;
    FInitialDelay: Integer;
    FReshowDelay: Integer;
    FShowDuration: Integer;
    FPlacement: TCWSFMXToolTipPlacement;
    FMaxWidth: Single;
    FAcrylic: Boolean;
    FOnShowToolTip: TCWSFMXToolTipShowEvent;
    FTimer: TTimer;
    FTarget: TControl;
    FTargetText: string;
    FHoverStart: Int64;
    FOpenedAt: Int64;
    FLastOpenTick: Int64;
    FSuppressed: Boolean;
    FPinned: Boolean;
    {$IFDEF MSWINDOWS}
    FPopup: TCWSFMXToolTipPopupWin;
    FNeutered: TArray<THandle>;
    {$ENDIF}
    procedure SetEnabled(const Value: Boolean);
    function IsMaxWidthStored: Boolean;
    procedure TimerTick(Sender: TObject);
    procedure SetTarget(const AControl: TControl; const AText: string);
    function EffectiveInitialDelay: Integer;
    function EffectiveShowDuration: Integer;
    procedure OpenToolTip;
    procedure RestoreNativeHints;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Closes the open tooltip; it stays closed until the pointer
    /// moves to another control.</summary>
    procedure Hide;
    /// <summary>True while a tooltip is on screen.</summary>
    function IsOpen: Boolean;
    /// <summary>Opens the tooltip of AControl now, at a point in its local
    /// coordinates (as if the pointer were there). It stays open until Hide or
    /// a mouse button.</summary>
    procedure ShowFor(const AControl: TControl; const ALocalPoint: TPointF);
    /// <summary>The control whose tooltip is shown or about to be shown.</summary>
    property Target: TControl read FTarget;
  published
    /// <summary>False gives the hints back to FMX (the native tooltip).</summary>
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    /// <summary>Milliseconds until a tooltip opens; 0 = 2 x the system mouse
    /// hover time (WinUI).</summary>
    property InitialDelay: Integer read FInitialDelay write FInitialDelay default 0;
    /// <summary>Milliseconds until it opens right after another tooltip;
    /// 0 = 1.5 x the system mouse hover time (WinUI).</summary>
    property ReshowDelay: Integer read FReshowDelay write FReshowDelay default 0;
    /// <summary>Milliseconds a tooltip stays open; 0 = the system message
    /// duration (5 s by default, WinUI); -1 = until the pointer leaves.</summary>
    property ShowDuration: Integer read FShowDuration write FShowDuration default 0;
    /// <summary>Side of the pointer the tooltip opens on (WinUI default Top).</summary>
    property Placement: TCWSFMXToolTipPlacement read FPlacement write FPlacement default ttpTop;
    /// <summary>Width at which the text wraps, border and padding included (320).</summary>
    property MaxWidth: Single read FMaxWidth write FMaxWidth stored IsMaxWidthStored nodefault;
    /// <summary>Acrylic background (Windows 11 with transparency effects on).</summary>
    property Acrylic: Boolean read FAcrylic write FAcrylic default True;
    property OnShowToolTip: TCWSFMXToolTipShowEvent read FOnShowToolTip write FOnShowToolTip;
  end;

implementation

uses
  System.SysUtils, System.Math, FMX.Forms, FMX.Utils
  {$IFDEF MSWINDOWS}, Winapi.Windows, Winapi.CommCtrl, FMX.Platform.Win, CWSFMX.WinUI.Theme,
  CWSFMX.WinUI.PopupWindow.Win{$ENDIF};

const
  PollInterval = 50;
  BetweenShowDelay = 200;      // BETWEEN_SHOW_DELAY_MS
  DefaultHoverTime = 400;      // DEFAULT_SPI_GETMOUSEHOVERTIME
  DefaultShowSeconds = 5;      // DEFAULT_SHOW_DURATION_SECONDS
  DefaultMaxWidth = 320;

function NowTick: Int64;
begin
  Result := Int64(TThread.GetTickCount64);
end;

function SystemHoverTime: Integer;
{$IFDEF MSWINDOWS}
var
  Value: UINT;
{$ENDIF}
begin
  Result := DefaultHoverTime;
  {$IFDEF MSWINDOWS}
  if SystemParametersInfo(SPI_GETMOUSEHOVERTIME, 0, @Value, 0) and (Value > 0) then
    Result := Value;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}

type
  TFindToolTips = record
    Owner: HWND;
    Found: TArray<HWND>;
  end;
  PFindToolTips = ^TFindToolTips;

function FindToolTipProc(AWnd: HWND; AParam: LPARAM): BOOL; stdcall;
var
  Name: array[0..63] of Char;
  Find: PFindToolTips;
begin
  Find := PFindToolTips(AParam);
  if (GetWindow(AWnd, GW_OWNER) = Find.Owner) and (GetClassName(AWnd, Name, Length(Name)) > 0) and
    SameText(Name, TOOLTIPS_CLASS) then
    Find.Found := Find.Found + [AWnd];
  Result := True;
end;

function NativeToolInfo(const AToolTip, AOwner: HWND): TToolInfo;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.cbSize := SizeOf(Result);
  Result.uFlags := TTF_SUBCLASS or TTF_IDISHWND or TTF_PARSELINKS;
  Result.hinst := HInstance;
  Result.hwnd := AOwner;
  Result.uId := AOwner;
end;

function ContainsHandle(const AList: TArray<THandle>; const AValue: THandle): Boolean;
var
  H: THandle;
begin
  for H in AList do
    if H = AValue then
      Exit(True);
  Result := False;
end;

function ButtonDown: Boolean;
begin
  Result := (GetAsyncKeyState(VK_LBUTTON) < 0) or (GetAsyncKeyState(VK_RBUTTON) < 0) or
    (GetAsyncKeyState(VK_MBUTTON) < 0);
end;

function FormUnderCursor(const ACursor: TPoint; const AIgnore: HWND): TCommonCustomForm;
var
  Wnd, Root: HWND;
  I: Integer;
  Form: TCommonCustomForm;
begin
  Result := nil;
  Wnd := WindowFromPoint(ACursor);
  if (Wnd = 0) or (Wnd = AIgnore) then
    Exit;
  Root := GetAncestor(Wnd, GA_ROOT);
  for I := 0 to Screen.FormCount - 1 do
  begin
    Form := Screen.Forms[I];
    if (Form.Handle <> nil) and (FormToHWND(Form) = Root) then
      Exit(Form);
  end;
end;

{$ENDIF}

/// <summary>The control under APoint (screen, FMX units) with a hint, and its short text.</summary>
function HintControlAt(const AForm: TCommonCustomForm; const APoint: TPointF; out AText: string): TControl;
var
  Obj, Hinted: IControl;
  Ctrl: TFmxObject;
begin
  Result := nil;
  AText := '';
  Obj := AForm.ObjectAtPoint(APoint);
  if Obj = nil then
    Exit;
  Ctrl := Obj.GetObject;
  while Ctrl <> nil do
  begin
    if (Ctrl is TControl) and Supports(Ctrl, IControl, Hinted) and Hinted.HasHint then
    begin
      AText := GetShortHint(Hinted.GetHintString);
      if AText <> '' then
        Exit(TControl(Ctrl));
    end;
    Ctrl := Ctrl.Parent;
  end;
end;

{ TCWSFMXToolTip }

constructor TCWSFMXToolTip.Create(AOwner: TComponent);
begin
  inherited;
  FEnabled := True;
  FPlacement := ttpTop;
  FMaxWidth := DefaultMaxWidth;
  FAcrylic := True;
  if not (csDesigning in ComponentState) then
  begin
    FTimer := TTimer.Create(nil);
    FTimer.Interval := PollInterval;
    FTimer.OnTimer := TimerTick;
    FTimer.Enabled := FEnabled;
  end;
end;

destructor TCWSFMXToolTip.Destroy;
begin
  FTimer.Free;
  SetTarget(nil, '');
  {$IFDEF MSWINDOWS}
  FPopup.Free;
  {$ENDIF}
  RestoreNativeHints;
  inherited;
end;

procedure TCWSFMXToolTip.Loaded;
begin
  inherited;
  if FTimer <> nil then
    FTimer.Enabled := FEnabled;
end;

procedure TCWSFMXToolTip.SetEnabled(const Value: Boolean);
begin
  if FEnabled <> Value then
  begin
    FEnabled := Value;
    if FTimer <> nil then
      FTimer.Enabled := FEnabled;
    if not FEnabled then
    begin
      Hide;
      SetTarget(nil, '');
      RestoreNativeHints;
    end;
  end;
end;

function TCWSFMXToolTip.IsMaxWidthStored: Boolean;
begin
  Result := not SameValue(FMaxWidth, DefaultMaxWidth);
end;

procedure TCWSFMXToolTip.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FTarget) then
  begin
    FTarget := nil;
    Hide;
  end;
end;

procedure TCWSFMXToolTip.SetTarget(const AControl: TControl; const AText: string);
begin
  if FTarget <> AControl then
  begin
    if FTarget <> nil then
      FTarget.RemoveFreeNotification(Self);
    FTarget := AControl;
    if FTarget <> nil then
      FTarget.FreeNotification(Self);
  end;
  FTargetText := AText;
  FHoverStart := NowTick;
  FSuppressed := False;
end;

function TCWSFMXToolTip.IsOpen: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXToolTip.Hide;
begin
  FPinned := False;
  {$IFDEF MSWINDOWS}
  if IsOpen then
  begin
    FPopup.Close;
    FLastOpenTick := NowTick;
  end;
  {$ENDIF}
  FSuppressed := True;
end;

function TCWSFMXToolTip.EffectiveInitialDelay: Integer;
var
  Reshow: Boolean;
begin
  // ToolTipService::GetInitialShowDelay, mouse: 2x hover time, 1.5x to reshow.
  Reshow := (FLastOpenTick > 0) and (FHoverStart - FLastOpenTick < BetweenShowDelay);
  if Reshow then
  begin
    if FReshowDelay > 0 then
      Exit(FReshowDelay);
    Result := Round(1.5 * SystemHoverTime);
  end
  else if FInitialDelay > 0 then
    Result := FInitialDelay
  else
    Result := 2 * SystemHoverTime;
end;

function TCWSFMXToolTip.EffectiveShowDuration: Integer;
{$IFDEF MSWINDOWS}
var
  Seconds: UINT;
{$ENDIF}
begin
  if FShowDuration <> 0 then
    Exit(FShowDuration);
  Result := DefaultShowSeconds * 1000;
  {$IFDEF MSWINDOWS}
  if SystemParametersInfo(SPI_GETMESSAGEDURATION, 0, @Seconds, 0) and (Seconds > 0) then
    Result := Seconds * 1000;
  {$ENDIF}
end;

procedure TCWSFMXToolTip.RestoreNativeHints;
{$IFDEF MSWINDOWS}
var
  ToolTip: THandle;
  Info: TToolInfo;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  // Gives the tool back to the native tooltip of each form FMX made.
  for ToolTip in FNeutered do
    if IsWindow(ToolTip) then
    begin
      Info := NativeToolInfo(ToolTip, GetWindow(ToolTip, GW_OWNER));
      Info.lpszText := '';
      SendMessage(ToolTip, TTM_ADDTOOL, 0, LPARAM(@Info));
    end;
  FNeutered := nil;
  {$ENDIF}
end;

procedure TCWSFMXToolTip.TimerTick(Sender: TObject);
{$IFDEF MSWINDOWS}
var
  Cursor: TPoint;
  Form: TCommonCustomForm;
  Ctrl: TControl;
  Text: string;
  Find: TFindToolTips;
  ToolTip: HWND;
  Info: TToolInfo;
  PopupWnd: HWND;
  Duration: Integer;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if not FEnabled or (csDesigning in ComponentState) then
    Exit;
  if FPinned then
  begin
    if ButtonDown then
      Hide;
    Exit;
  end;
  if not GetCursorPos(Cursor) then
    Exit;
  PopupWnd := 0;
  if FPopup <> nil then
    PopupWnd := FPopup.Handle;
  Form := FormUnderCursor(Cursor, PopupWnd);
  Ctrl := nil;
  Text := '';
  if Form <> nil then
  begin
    { FMX shows hints with a native tooltip window owned by the form (subclass
      of the form, so it opens by itself): remove its tool. }
    Find.Owner := FormToHWND(Form);
    Find.Found := nil;
    EnumThreadWindows(GetCurrentThreadId, @FindToolTipProc, LPARAM(@Find));
    for ToolTip in Find.Found do
      if not ContainsHandle(FNeutered, ToolTip) then
      begin
        Info := NativeToolInfo(ToolTip, Find.Owner);
        SendMessage(ToolTip, TTM_DELTOOL, 0, LPARAM(@Info));
        FNeutered := FNeutered + [ToolTip];
      end;
    Ctrl := HintControlAt(Form, Screen.MousePos, Text);
  end
  else if (PopupWnd <> 0) and (WindowFromPoint(Cursor) = PopupWnd) then
    Exit; // over the tooltip itself: keep it

  if ButtonDown then
  begin
    // A press closes the tooltip; it opens again only on another control.
    FPinned := False;
    if IsOpen then
      Hide;
    if Ctrl <> FTarget then
      SetTarget(Ctrl, Text);
    FSuppressed := True;
    Exit;
  end;

  if (Ctrl <> FTarget) or (Text <> FTargetText) then
  begin
    if IsOpen then
    begin
      FPopup.Close;
      FLastOpenTick := NowTick;
    end;
    SetTarget(Ctrl, Text);
    Exit;
  end;

  if (FTarget = nil) or FSuppressed then
    Exit;

  if IsOpen then
  begin
    FLastOpenTick := NowTick;
    Duration := EffectiveShowDuration;
    if (Duration > 0) and (NowTick - FOpenedAt >= Duration) then
      Hide;
    Exit;
  end;

  if NowTick - FHoverStart >= EffectiveInitialDelay then
    OpenToolTip;
  {$ENDIF}
end;

procedure TCWSFMXToolTip.OpenToolTip;
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Text: string;
  Side: TCWSFMXToolTipPlacement;
  Show: Boolean;
  Cursor: TPoint;
  Dock: TRect;
  Offset: Integer;
  Style: TCWSFMXToolTipStyle;
  Dpi: UINT;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if (FTarget = nil) or (FTarget.Root = nil) or not (FTarget.Root.GetObject is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(FTarget.Root.GetObject);
  if Form.Handle = nil then
    Exit;
  Text := FTargetText;
  Side := FPlacement;
  Show := True;
  if Assigned(FOnShowToolTip) then
    FOnShowToolTip(Self, FTarget, Text, Side, Show);
  if not Show or (Text = '') then
  begin
    FSuppressed := True;
    Exit;
  end;
  if FPopup = nil then
    FPopup := TCWSFMXToolTipPopupWin.Create;
  Style := TCWSFMXToolTipStyle.FromPalette(FindPalette(FTarget));
  Style.MaxWidth := FMaxWidth;
  Style.Acrylic := FAcrylic and AcrylicAvailable;
  // The pointer, inflated by DEFAULT_MOUSE_OFFSET (in pixels of the form).
  GetCursorPos(Cursor);
  Dpi := GetDpiForWindow(FormToHWND(Form));
  if Dpi = 0 then
    Dpi := 96;
  Offset := Round(WinUIToolTipMouseOffset * Dpi / 96);
  Dock := TRect.Create(Cursor.X - Offset, Cursor.Y - Offset, Cursor.X + Offset, Cursor.Y + Offset);
  FPopup.Popup(FormToHWND(Form), Text, Style, Dock, TCWSFMXToolTipSide(Ord(Side)));
  FOpenedAt := NowTick;
  FLastOpenTick := FOpenedAt;
  {$ENDIF}
end;

procedure TCWSFMXToolTip.ShowFor(const AControl: TControl; const ALocalPoint: TPointF);
{$IFDEF MSWINDOWS}
var
  Hinted: IControl;
  Form: TCommonCustomForm;
  P: TPointF;
  Text: string;
  Style: TCWSFMXToolTipStyle;
  Dpi: UINT;
  Offset: Integer;
  Scale: Single;
  Pt: TPoint;
  Side: TCWSFMXToolTipPlacement;
  Show: Boolean;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if (AControl = nil) or (AControl.Root = nil) or not (AControl.Root.GetObject is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(AControl.Root.GetObject);
  if Form.Handle = nil then
    Exit;
  Text := '';
  if Supports(AControl, IControl, Hinted) then
    Text := GetShortHint(Hinted.GetHintString);
  Side := FPlacement;
  Show := True;
  if Assigned(FOnShowToolTip) then
    FOnShowToolTip(Self, AControl, Text, Side, Show);
  if not Show or (Text = '') then
    Exit;
  SetTarget(AControl, Text);
  if FPopup = nil then
    FPopup := TCWSFMXToolTipPopupWin.Create;
  Style := TCWSFMXToolTipStyle.FromPalette(FindPalette(AControl));
  Style.MaxWidth := FMaxWidth;
  Style.Acrylic := FAcrylic and AcrylicAvailable;
  Dpi := GetDpiForWindow(FormToHWND(Form));
  if Dpi = 0 then
    Dpi := 96;
  Scale := Dpi / 96;
  // Client point (dp) to screen pixels.
  P := AControl.LocalToAbsolute(ALocalPoint);
  Pt := TPoint.Create(Round(P.X * Scale), Round(P.Y * Scale));
  Winapi.Windows.ClientToScreen(FormToHWND(Form), Pt);
  Offset := Round(WinUIToolTipMouseOffset * Scale);
  FPopup.Popup(FormToHWND(Form), Text, Style,
    TRect.Create(Pt.X - Offset, Pt.Y - Offset, Pt.X + Offset, Pt.Y + Offset), TCWSFMXToolTipSide(Ord(Side)));
  // Stays open (the pointer is elsewhere) until Hide.
  FPinned := True;
  FOpenedAt := NowTick;
  FLastOpenTick := FOpenedAt;
  {$ENDIF}
end;

end.
