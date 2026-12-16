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
unit CWSFMX.WinUI.ToolTipPopup.Win;

{ The window of a WinUI 3 ToolTip (ToolTip_themeresources.xaml): text 12 px
  TextFillColorPrimary wrapped at MaxWidth 320, Padding 9,6,9,8, a 1 px
  SurfaceStrokeColorFlyout border, ControlCornerRadius 4 and the in-app
  acrylic background (AcrylicInAppFillColorDefault), on the popup window of
  the library (CWSFMX.WinUI.PopupWindow.Win).

  A tooltip never takes the mouse or the keyboard: it installs no hooks, does
  not close an open menu, and lets the pointer through (HTTRANSPARENT).

  Placement as ToolTip::PerformPlacement: the dock rectangle (the pointer, or
  the owner bounds) is inflated by the offset and the tooltip goes above it,
  centered (Top, the default), or on the side given; it flips to the other
  side when there is no room, and stays on the monitor. }

interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, FMX.Types, FMX.Graphics, FMX.TextLayout,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.PopupWindow.Win;

const
  WinUIToolTipFontSize = 12;            // ToolTipContentThemeFontSize
  WinUIToolTipMaxWidth = 320;           // ToolTipMaxWidth
  WinUIToolTipPaddingLeft = 9;          // ToolTipBorderPadding 9,6,9,8
  WinUIToolTipPaddingTop = 6;
  WinUIToolTipPaddingRight = 9;
  WinUIToolTipPaddingBottom = 8;
  WinUIToolTipMouseOffset = 20;         // DEFAULT_MOUSE_OFFSET
  WinUIToolTipKeyboardOffset = 12;      // DEFAULT_KEYBOARD_OFFSET

type
  /// <summary>Side of the dock rectangle the tooltip opens on.</summary>
  TCWSFMXToolTipSide = (tsTop, tsBottom, tsLeft, tsRight);

  /// <summary>Colors and metrics of a tooltip, in design units.</summary>
  TCWSFMXToolTipStyle = record
    Background: TAlphaColor;
    Border: TAlphaColor;
    Text: TAlphaColor;
    FontFamily: string;
    FontSize: Single;
    MaxWidth: Single;
    CornerRadius: Single;
    Acrylic: Boolean;
    ShadowKeyOpacity: Single;
    ShadowKeyBlur: Single;
    ShadowKeyOffsetY: Single;
    /// <summary>The WinUI ToolTip in APalette colors.</summary>
    class function FromPalette(const APalette: TCWSFMXPalette): TCWSFMXToolTipStyle; static;
  end;

  TCWSFMXToolTipPopupWin = class(TCWSFMXCustomPopupWin)
  private
    FText: string;
    FStyle: TCWSFMXToolTipStyle;
    FDock: TRect;
    FPlacement: TCWSFMXToolTipSide;
    FTextRect: TRectF;
    function NewLayout: TTextLayout;
  protected
    procedure Measure; override;
    procedure RenderContent; override;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>; override;
    function SurfaceCornerRadius: Single; override;
    function ItemCount: Integer; override;
    procedure AdjustPosition(var APoint: TPoint; const AWork: TRect); override;
    function WndProc(const AMsg: UINT; const AWParam: WPARAM; const ALParam: LPARAM): LRESULT; override;
  public
    constructor Create;
    /// <summary>Shows AText next to ADock (screen pixels, already inflated by
    /// the offset), on the APlacement side.</summary>
    procedure Popup(const AOwnerWnd: HWND; const AText: string; const AStyle: TCWSFMXToolTipStyle;
      const ADock: TRect; const APlacement: TCWSFMXToolTipSide);
    /// <summary>The window handle (0 when closed).</summary>
    property Handle: HWND read FWnd;
  end;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.SysUtils, System.Math;

{ TCWSFMXToolTipStyle }

class function TCWSFMXToolTipStyle.FromPalette(const APalette: TCWSFMXPalette): TCWSFMXToolTipStyle;
var
  Menu: TCWSFMXMenuStyle;
begin
  Menu := TCWSFMXMenuStyle.FromPalette(APalette);
  // AcrylicInAppFillColorDefault has the fallback of the flyout acrylic
  // (F9F9F9 light, 2C2C2C dark).
  Result.Background := APalette.AcrylicBackgroundFillDefaultFallback;
  Result.Border := APalette.SurfaceStrokeFlyout;           // ToolTipBorderBrush
  Result.Text := APalette.TextFillPrimary;                 // ToolTipForegroundBrush
  Result.FontFamily := WinUIFontFamilyForSize(WinUIToolTipFontSize);
  Result.FontSize := WinUIToolTipFontSize;
  Result.MaxWidth := WinUIToolTipMaxWidth;
  Result.CornerRadius := WinUIControlCornerRadius;         // ControlCornerRadius
  Result.Acrylic := True;
  Result.ShadowKeyOpacity := Menu.ShadowKeyOpacity;
  Result.ShadowKeyBlur := Menu.ShadowKeyBlur;
  Result.ShadowKeyOffsetY := Menu.ShadowKeyOffsetY;
end;

{ TCWSFMXToolTipPopupWin }

constructor TCWSFMXToolTipPopupWin.Create;
begin
  inherited Create;
  // No hooks and no "one popup at a time": a tooltip leaves menus and the
  // keyboard alone.
  FChained := True;
  FHot := -1;
  FPressed := -1;
end;

procedure TCWSFMXToolTipPopupWin.Popup(const AOwnerWnd: HWND; const AText: string;
  const AStyle: TCWSFMXToolTipStyle; const ADock: TRect; const APlacement: TCWSFMXToolTipSide);
begin
  Close;
  if AText = '' then
    Exit;
  FText := AText;
  FStyle := AStyle;
  FDock := ADock;
  FPlacement := APlacement;
  PrepareBackdrop(FStyle.Acrylic, FStyle.Background);
  PrepareScale(AOwnerWnd);
  Measure;
  BuildMaskAndShadow;
  ShowAt(AOwnerWnd, ADock.CenterPoint);
end;

function TCWSFMXToolTipPopupWin.NewLayout: TTextLayout;
begin
  Result := TTextLayoutManager.DefaultTextLayout.Create;
  Result.BeginUpdate;
  Result.Text := FText;
  Result.WordWrap := True;
  Result.HorizontalAlign := TTextAlign.Leading;
  Result.VerticalAlign := TTextAlign.Leading;
  Result.Font.Family := FStyle.FontFamily;
  Result.Font.Size := S(FStyle.FontSize);
  Result.Color := FStyle.Text;
end;

procedure TCWSFMXToolTipPopupWin.Measure;
var
  Layout: TTextLayout;
  Border: Integer;
  MaxText, TextW, TextH: Single;
  E: TRectF;
begin
  Border := Max(1, Round(S(1)));
  // MaxWidth holds the border and the padding too.
  MaxText := Max(S(20), S(FStyle.MaxWidth - WinUIToolTipPaddingLeft - WinUIToolTipPaddingRight) - 2 * Border);
  Layout := NewLayout;
  try
    Layout.MaxSize := TPointF.Create(MaxText, 100000);
    Layout.EndUpdate;
    TextW := Min(MaxText, Ceil(Layout.TextWidth));
    TextH := Ceil(Layout.TextHeight);
  finally
    Layout.Free;
  end;
  FWidth := Ceil(TextW + S(WinUIToolTipPaddingLeft + WinUIToolTipPaddingRight)) + 2 * Border;
  FHeight := Ceil(TextH + S(WinUIToolTipPaddingTop + WinUIToolTipPaddingBottom)) + 2 * Border;
  FTextRect := TRectF.Create(Border + Round(S(WinUIToolTipPaddingLeft)), Border + Round(S(WinUIToolTipPaddingTop)),
    FWidth - Border - Round(S(WinUIToolTipPaddingRight)) + 1, FHeight);
  SetLength(FItemRects, 0);
  if OwnShadow then
  begin
    E := TCWSFMXBoxShadow.Extent(ShadowLayers);
    FMargin := Ceil(Max(Max(E.Left, E.Right), Max(E.Top, E.Bottom)));
  end
  else
    FMargin := 0;
end;

function TCWSFMXToolTipPopupWin.ShadowLayers: TArray<TCWSFMXShadowLayer>;
begin
  Result := [TCWSFMXShadowLayer.Create(S(FStyle.ShadowKeyOffsetY), S(FStyle.ShadowKeyBlur), FStyle.ShadowKeyOpacity)];
end;

function TCWSFMXToolTipPopupWin.SurfaceCornerRadius: Single;
begin
  Result := FStyle.CornerRadius;
end;

function TCWSFMXToolTipPopupWin.ItemCount: Integer;
begin
  Result := 0;
end;

procedure TCWSFMXToolTipPopupWin.AdjustPosition(var APoint: TPoint; const AWork: TRect);
var
  W, H: Integer;
  Side: TCWSFMXToolTipSide;

  function Fits(const ASide: TCWSFMXToolTipSide): Boolean;
  begin
    case ASide of
      tsTop: Result := FDock.Top - H >= AWork.Top;
      tsBottom: Result := FDock.Bottom + H <= AWork.Bottom;
      tsLeft: Result := FDock.Left - W >= AWork.Left;
    else
      Result := FDock.Right + W <= AWork.Right;
    end;
  end;

begin
  W := FWidth;
  H := FHeight;
  // The preferred side, else the opposite one (QueryRelativePosition).
  Side := FPlacement;
  if not Fits(Side) then
    case Side of
      tsTop: if Fits(tsBottom) then Side := tsBottom;
      tsBottom: if Fits(tsTop) then Side := tsTop;
      tsLeft: if Fits(tsRight) then Side := tsRight;
      tsRight: if Fits(tsLeft) then Side := tsLeft;
    end;
  case Side of
    tsTop, tsBottom:
      begin
        APoint.X := FDock.Left + (FDock.Width - W) div 2;
        if Side = tsTop then
          APoint.Y := FDock.Top - H
        else
          APoint.Y := FDock.Bottom;
      end;
  else
    APoint.Y := FDock.Top + (FDock.Height - H) div 2;
    if Side = tsLeft then
      APoint.X := FDock.Left - W
    else
      APoint.X := FDock.Right;
  end;
  APoint.X := EnsureRange(APoint.X, AWork.Left, Max(AWork.Left, AWork.Right - W));
  APoint.Y := EnsureRange(APoint.Y, AWork.Top, Max(AWork.Top, AWork.Bottom - H));
end;

procedure TCWSFMXToolTipPopupWin.RenderContent;
var
  Bitmap: TBitmap;
  Canvas: TCanvas;
  Data: TBitmapData;
  Layout: TTextLayout;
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
      Layout := TTextLayoutManager.TextLayoutByCanvas(Canvas.ClassType).Create(Canvas);
      try
        Layout.BeginUpdate;
        Layout.Text := FText;
        Layout.WordWrap := True;
        Layout.HorizontalAlign := TTextAlign.Leading;
        Layout.VerticalAlign := TTextAlign.Leading;
        Layout.Font.Family := FStyle.FontFamily;
        Layout.Font.Size := S(FStyle.FontSize);
        Layout.Color := FStyle.Text;
        Layout.TopLeft := FTextRect.TopLeft;
        Layout.MaxSize := TPointF.Create(FTextRect.Width, FTextRect.Height);
        Layout.EndUpdate;
        Layout.RenderLayout(Canvas);
      finally
        Layout.Free;
      end;
      Thickness := Max(1, Round(S(1)));
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Thickness := Thickness;
      Canvas.Stroke.Color := FStyle.Border;
      Canvas.DrawRect(TRectF.Create(Thickness / 2, Thickness / 2, FWidth - Thickness / 2,
        FHeight - Thickness / 2), S(FStyle.CornerRadius), S(FStyle.CornerRadius), AllCorners, 1);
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

function TCWSFMXToolTipPopupWin.WndProc(const AMsg: UINT; const AWParam: WPARAM;
  const ALParam: LPARAM): LRESULT;
begin
  case AMsg of
    // The pointer goes through to the window under the tooltip.
    WM_NCHITTEST:
      Exit(HTTRANSPARENT);
    WM_MOUSEMOVE, WM_MOUSELEAVE, WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_RBUTTONDOWN, WM_LBUTTONUP,
    WM_RBUTTONUP:
      Exit(0);
  end;
  Result := inherited WndProc(AMsg, AWParam, ALParam);
end;

{$ENDIF}

end.
