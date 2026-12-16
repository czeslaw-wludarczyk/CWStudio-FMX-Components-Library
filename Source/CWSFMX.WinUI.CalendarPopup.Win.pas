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

unit CWSFMX.WinUI.CalendarPopup.Win;

{ Flyout of the WinUI 3 CalendarDatePicker on Windows: the popup window of
  CWSFMX.WinUI.PopupWindow.Win with the calendar of CWSFMX.WinUI.CalendarCore
  in it - the same drawing, behaviour and animations as TCWSFMXCalendarView.

  PIXELS (measured at 100 % scaling on the WinUI Gallery CalendarDatePicker
  page, dark theme)

  - The flyout is the 300 x 352 px calendar itself with the 1 px border of
    the flyout and the 8 px OverlayCornerRadius; nothing is added around it.
  - It opens 4 px under the box, centered on it, and flips over the box when
    the screen leaves no room below.
  - Surface 0x22 / 0x23 (the acrylic of the flyout over the page, which
    dithers between the two), border 0x3C, the strip behind the day names
    (x 3 to 296, y 53 to 94) 0x1F.
  - A click on a day picks it and closes the flyout; the header button zooms
    out to the months and the years, and a click on a month or a year does
    not close it.

  The background of the WinUI flyout is acrylic; this one is a solid color of
  the measured average (no Skia, no DWM backdrop for a layered window). }

interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, System.SysUtils,
  System.Classes, FMX.Types, FMX.Graphics, CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics,
  CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.PopupWindow.Win, CWSFMX.WinUI.CalendarCore,
  CWSFMX.WinUI.Animator;

const
  WinUICalendarPopupGap = 4;           // box to flyout, measured
  WinUICalendarPopupCornerRadius = 8;  // OverlayCornerRadius

type
  /// <summary>Look of the calendar flyout.</summary>
  TCWSFMXCalendarPopupStyle = record
    Palette: TCWSFMXPalette;
    Background: TAlphaColor;
    Border: TAlphaColor;
    /// <summary>Strip behind the day names.</summary>
    Band: TAlphaColor;
    Shadow: Boolean;
    /// <summary>Acrylic backdrop (Windows 11 with transparency effects on;
    /// Background otherwise).</summary>
    Acrylic: Boolean;
    /// <summary>Tint of the acrylic (AcrylicBackgroundFillColorDefault).</summary>
    AcrylicTint: TAlphaColor;
    /// <summary>Layer over the acrylic: the background of the CalendarView
    /// (ControlFillColorInputActive in the dark theme), Null for none.</summary>
    AcrylicFill: TAlphaColor;
    /// <summary>Defaults of the flyout in APalette colors.</summary>
    class function FromPalette(const APalette: TCWSFMXPalette): TCWSFMXCalendarPopupStyle; static;
  end;

  /// <summary>The flyout of a CalendarDatePicker.</summary>
  TCWSFMXCalendarPopupWin = class(TCWSFMXCustomPopupWin)
  private
    FCore: TCWSFMXCalendarCore;
    FStyle: TCWSFMXCalendarPopupStyle;
    FBoxRect: TRect;
    FTimerOn: Boolean; // subscribed to TCWSFMXAnimator
    FOnDatePicked: TProc<TDate>;
    procedure CoreInvalidate;
    procedure CoreDayActivated;
    procedure StartTimerIfNeeded;
    procedure AnimTick(const AFrameMs: Double);
    function ToView(const AValue: Integer): Single;
  protected
    procedure Measure; override;
    procedure RenderContent; override;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>; override;
    function SurfaceCornerRadius: Single; override;
    function HasShadow: Boolean; override;
    function ItemCount: Integer; override;
    function HandleKey(const AKey: Word): Boolean; override;
    function HandleWheel(const ADelta: Integer): Boolean; override;
    procedure AdjustPosition(var APoint: TPoint; const AWork: TRect); override;
    function WndProc(const AMsg: UINT; const AWParam: WPARAM;
      const ALParam: LPARAM): LRESULT; override;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Opens the flyout under (or over) the box.</summary>
    /// <param name="ABoxRect">The box of the picker in screen pixels.</param>
    procedure Popup(const AOwnerWnd: HWND; const ADate: TDate; const AMinDate, AMaxDate: TDate;
      const AFirstDayOfWeek: Integer; const ALocale: string; const AStyle: TCWSFMXCalendarPopupStyle;
      const ABoxRect: TRect);
    procedure Close; override;
    /// <summary>The calendar of the flyout.</summary>
    property Core: TCWSFMXCalendarCore read FCore;
    /// <summary>A day was picked: the flyout is already closed.</summary>
    property OnDatePicked: TProc<TDate> read FOnDatePicked write FOnDatePicked;
  end;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.Math, System.Math.Vectors;

{ TCWSFMXCalendarPopupStyle }

class function TCWSFMXCalendarPopupStyle.FromPalette(
  const APalette: TCWSFMXPalette): TCWSFMXCalendarPopupStyle;
begin
  Result := Default(TCWSFMXCalendarPopupStyle);
  Result.Palette := APalette;
  Result.Shadow := True;
  Result.Acrylic := True;
  Result.AcrylicTint := APalette.AcrylicBackgroundFillDefaultFallback;
  if APalette.IsDark then
  begin
    { Measured on Gallery: the acrylic of the flyout reads 0x22 / 0x23 over
      the page (with the faint noise of acrylic), its border 0x3C and the
      strip of the day names 0x1F (flat). 0x22 is the CalendarView background
      (ControlFillColorInputActive, 1E at 70 %) over the acrylic (about 0x2D):
      0.7 * 0x1E + 0.3 * 0x2D = 0x22. }
    Result.Background := TAlphaColor($FF222222);
    Result.AcrylicFill := APalette.ControlFillInputActive;
    Result.Border := TAlphaColor($FF3C3C3C);
    Result.Band := TAlphaColor($FF1F1F1F);
  end
  else
  begin
    Result.Background := APalette.AcrylicBackgroundFillDefaultFallback;
    Result.AcrylicFill := TAlphaColors.Null;
    Result.Border := APalette.SurfaceStrokeFlyout;
    Result.Band := TAlphaColors.Null;
  end;
end;

{ TCWSFMXCalendarPopupWin }

constructor TCWSFMXCalendarPopupWin.Create;
begin
  inherited Create;
  FCore := TCWSFMXCalendarCore.Create;
  FCore.ShowBorder := False;
  FCore.ShowGroupLabels := False;
  FCore.OnInvalidate := CoreInvalidate;
  FCore.OnDayActivated := CoreDayActivated;
end;

destructor TCWSFMXCalendarPopupWin.Destroy;
begin
  TCWSFMXAnimator.Unsubscribe(AnimTick);
  inherited;
  FCore.Free;
end;

function TCWSFMXCalendarPopupWin.ToView(const AValue: Integer): Single;
begin
  Result := AValue / FScale;
end;

procedure TCWSFMXCalendarPopupWin.Popup(const AOwnerWnd: HWND; const ADate: TDate;
  const AMinDate, AMaxDate: TDate; const AFirstDayOfWeek: Integer; const ALocale: string;
  const AStyle: TCWSFMXCalendarPopupStyle; const ABoxRect: TRect);
begin
  Close;
  FStyle := AStyle;
  FBoxRect := ABoxRect;
  FHot := -1;
  FPressed := -1;
  FTrackingLeave := False;
  FCore.Animate := False;
  FCore.Locale := ALocale;
  if AMinDate <> 0 then
    FCore.MinDate := AMinDate;
  if AMaxDate <> 0 then
    FCore.MaxDate := AMaxDate;
  FCore.FirstDayOfWeek := AFirstDayOfWeek;
  FCore.Today := Date;
  FCore.Mode := cmMonth;
  FCore.SelectedDate := ADate;
  if ADate <> 0 then
    FCore.DisplayDate := ADate
  else
    FCore.DisplayDate := Date;
  FCore.BandColor := AStyle.Band;
  FCore.Focused := True;
  FCore.FocusVisible := False;
  FCore.Animate := True;

  PrepareBackdrop(FStyle.Acrylic, FStyle.AcrylicTint);
  PrepareScale(AOwnerWnd);
  FCore.ScaleOverride := FScale;
  Measure;
  BuildMaskAndShadow;
  ShowAt(AOwnerWnd, TPoint.Create(ABoxRect.Left + (ABoxRect.Width - FWidth) div 2,
    ABoxRect.Bottom + Round(S(WinUICalendarPopupGap))));
end;

procedure TCWSFMXCalendarPopupWin.Close;
begin
  if FTimerOn then
    TCWSFMXAnimator.Unsubscribe(AnimTick);
  FTimerOn := False;
  inherited;
end;

procedure TCWSFMXCalendarPopupWin.Measure;
var
  E: TRectF;
begin
  FWidth := Round(S(TCWSFMXCalendarCore.ViewWidth));
  FHeight := Round(S(TCWSFMXCalendarCore.ViewHeight));
  SetLength(FItemRects, 0);
  if OwnShadow then
  begin
    E := TCWSFMXBoxShadow.Extent(ShadowLayers);
    FMargin := Ceil(Max(Max(E.Left, E.Right), Max(E.Top, E.Bottom)));
  end
  else
    FMargin := 0;
end;

function TCWSFMXCalendarPopupWin.ItemCount: Integer;
begin
  Result := 0;
end;

function TCWSFMXCalendarPopupWin.HasShadow: Boolean;
begin
  Result := FStyle.Shadow;
end;

function TCWSFMXCalendarPopupWin.SurfaceCornerRadius: Single;
begin
  Result := WinUICalendarPopupCornerRadius;
end;

function TCWSFMXCalendarPopupWin.ShadowLayers: TArray<TCWSFMXShadowLayer>;
var
  Base: TArray<TCWSFMXShadowLayer>;
  I: Integer;
begin
  Base := WinUIFlyoutShadow(FStyle.Palette.IsDark);
  SetLength(Result, Length(Base));
  for I := 0 to High(Base) do
    Result[I] := TCWSFMXShadowLayer.Create(S(Base[I].OffsetY), S(Base[I].Blur), Base[I].Opacity);
end;

procedure TCWSFMXCalendarPopupWin.AdjustPosition(var APoint: TPoint; const AWork: TRect);
begin
  // No room under the box: the flyout goes over it, the same distance away.
  if APoint.Y + FHeight > AWork.Bottom then
    APoint.Y := FBoxRect.Top - Round(S(WinUICalendarPopupGap)) - FHeight;
end;

procedure TCWSFMXCalendarPopupWin.RenderContent;
var
  Bitmap: TBitmap;
  Canvas: TCanvas;
  Data: TBitmapData;
  Y: Integer;
  Thickness: Single;
begin
  Bitmap := TBitmap.Create(FWidth, FHeight);
  try
    Canvas := Bitmap.Canvas;
    if not Canvas.BeginScene then
      Exit;
    try
      Canvas.Clear(SurfaceFill(FStyle.Background));
      if (SurfaceFill(FStyle.Background) = TAlphaColors.Null) and
        (TAlphaColorRec(FStyle.AcrylicFill).A > 0) then
      begin
        // The CalendarView background over the acrylic.
        Canvas.Fill.Kind := TBrushKind.Solid;
        Canvas.Fill.Color := FStyle.AcrylicFill;
        Canvas.FillRect(TRectF.Create(0, 0, FWidth, FHeight), 0, 0, AllCorners, 1);
      end;
      Canvas.SetMatrix(TMatrix.CreateScaling(FScale, FScale));
      FCore.Paint(Canvas, PointF(0, 0), FStyle.Palette, SameValue(FScale, 1, 0.001), 1);
      Canvas.SetMatrix(TMatrix.Identity);
      Thickness := Max(1, Round(S(1)));
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Thickness := Thickness;
      Canvas.Stroke.Color := FStyle.Border;
      Canvas.DrawRect(TRectF.Create(Thickness / 2, Thickness / 2, FWidth - Thickness / 2,
        FHeight - Thickness / 2), S(WinUICalendarPopupCornerRadius), S(WinUICalendarPopupCornerRadius),
        AllCorners, 1);
    finally
      Canvas.EndScene;
    end;

    SetLength(FContent, FWidth * FHeight * 4);
    if Bitmap.Map(TMapAccess.Read, Data) then
    try
      for Y := 0 to FHeight - 1 do
        Move(Data.GetScanline(Y)^, FContent[Y * FWidth * 4], FWidth * 4);
    finally
      Bitmap.Unmap(Data);
    end;
  finally
    Bitmap.Free;
  end;
end;

procedure TCWSFMXCalendarPopupWin.CoreInvalidate;
begin
  Redraw;
  StartTimerIfNeeded;
end;

procedure TCWSFMXCalendarPopupWin.StartTimerIfNeeded;
begin
  if (FWnd <> 0) and not FTimerOn and FCore.Animating then
  begin
    // Frames from the shared animator (display refresh), not a 15 ms WM_TIMER.
    FTimerOn := True;
    TCWSFMXAnimator.Subscribe(AnimTick);
  end;
end;

procedure TCWSFMXCalendarPopupWin.AnimTick(const AFrameMs: Double);
begin
  if (FWnd = 0) or not FCore.Tick then
  begin
    TCWSFMXAnimator.Unsubscribe(AnimTick);
    FTimerOn := False;
  end;
end;

procedure TCWSFMXCalendarPopupWin.CoreDayActivated;
var
  Handler: TProc<TDate>;
  Picked: TDate;
begin
  // A day was chosen: the flyout closes and hands the date over.
  Picked := FCore.SelectedDate;
  Handler := FOnDatePicked;
  Close;
  if Assigned(Handler) then
    Handler(Picked);
end;

function TCWSFMXCalendarPopupWin.HandleKey(const AKey: Word): Boolean;
var
  Key: Word;
  Shift: TShiftState;
begin
  if AKey = VK_ESCAPE then
  begin
    Close;
    Exit(True);
  end;
  Key := AKey;
  Shift := [];
  if GetKeyState(VK_SHIFT) < 0 then
    Include(Shift, ssShift);
  if GetKeyState(VK_CONTROL) < 0 then
    Include(Shift, ssCtrl);
  Result := FCore.KeyDown(Key, Shift);
  StartTimerIfNeeded;
end;

function TCWSFMXCalendarPopupWin.HandleWheel(const ADelta: Integer): Boolean;
begin
  FCore.MouseWheel(ADelta);
  StartTimerIfNeeded;
  Result := True;
end;

function TCWSFMXCalendarPopupWin.WndProc(const AMsg: UINT; const AWParam: WPARAM;
  const ALParam: LPARAM): LRESULT;
var
  Tme: TTrackMouseEvent;
  X, Y: Integer;
begin
  X := SmallInt(LoWord(DWORD(ALParam))) - FMargin;
  Y := SmallInt(HiWord(DWORD(ALParam))) - FMargin;
  case AMsg of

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
        if InsideSurface(X, Y) then
          FCore.MouseMove(ToView(X), ToView(Y))
        else
          FCore.MouseLeave;
        Exit(0);
      end;

    WM_MOUSELEAVE:
      begin
        FTrackingLeave := False;
        FCore.MouseLeave;
        Exit(0);
      end;

    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_RBUTTONDOWN:
      begin
        // A click on the shadow counts as a click outside the flyout.
        if not InsideSurface(X, Y) then
        begin
          Close;
          Exit(0);
        end;
        if AMsg <> WM_RBUTTONDOWN then
          FCore.MouseDown(ToView(X), ToView(Y));
        Exit(0);
      end;

    WM_LBUTTONUP:
      begin
        FCore.MouseUp(ToView(X), ToView(Y));
        StartTimerIfNeeded;
        Exit(0);
      end;

    WM_RBUTTONUP:
      Exit(0);
  end;
  Result := inherited WndProc(AMsg, AWParam, ALParam);
end;

{$ENDIF}

end.
