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
unit CWSFMX.WinUI.GridPopup.Win;

{ WinUI 3 Flyout with a GridView of swatches / icons (the color flyout of the
  SplitButton page of WinUI Gallery) as a native popup window of its own:
  same window, acrylic, border and shadow as the MenuFlyout
  (CWSFMX.WinUI.MenuPopup.Win), the cells laid out like an ItemsWrapGrid with
  MaximumRowsOrColumns columns.

  Metrics measured on WinUI Gallery (100 %): FlyoutContentPadding 16,15,16,17,
  GridView Padding 0,0,0,10, a GridViewItem container is the item plus 6 px
  around it (44 for a 32 px swatch) with Margin 0,0,4,4. The selected item has
  a 2 px accent ring with a 1 px ControlSolidFillDefault ring inside it and the
  SubtleFillTertiary background. }

interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, System.Types, System.UITypes, System.SysUtils, System.Classes,
  FMX.Graphics, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.PopupWindow.Win;

const
  WinUIGridFlyoutPaddingLeft = 16;     // FlyoutContentPadding 16,15,16,17
  WinUIGridFlyoutPaddingTop = 15;
  WinUIGridFlyoutPaddingRight = 16;
  WinUIGridFlyoutPaddingBottom = 17;
  WinUIGridViewPaddingBottom = 10;     // GridView Padding 0,0,0,10
  WinUIGridItemInset = 6;              // container 44 around a 32 px item
  WinUIGridItemGap = 4;                // GridViewItem Margin 0,0,4,4
  WinUIGridItemCornerRadius = 4;       // ControlCornerRadius
  WinUIGridSelectedRing = 2;           // GridViewItemSelectedBorderThickness
  WinUIGridSelectedInnerRing = 1;

type
  /// <summary>One cell of the grid: a color swatch, an icon, or both.</summary>
  TCWSFMXGridCell = record
    /// <summary>Swatch color; TAlphaColors.Null = no swatch.</summary>
    Color: TAlphaColor;
    Glyph: string;
    GlyphFamily: string;
    /// <summary>Vector icon (not owned: the popup copies it).</summary>
    IconPath: TPathData;
    IconViewBox: TRectF;
    /// <summary>Accent layers of Glyph / IconPath (the path not owned), drawn
    /// in Menu.IconAccent of the style; in IconColor when it is set.</summary>
    AccentGlyph: string;
    AccentIconPath: TPathData;
    /// <summary>Moves the icon (dp), not the swatch.</summary>
    IconOffset: TPointF;
    /// <summary>Icon color; TAlphaColors.Null = the text color of the theme.</summary>
    IconColor: TAlphaColor;
    Enabled: Boolean;
  end;

  TCWSFMXGridStyle = record
    Menu: TCWSFMXMenuStyle;          // window: background, border, shadow, acrylic
    Columns: Integer;
    ItemSize: Single;
    IconSize: Single;
    Selected: Integer;
    SelectedBackground: TAlphaColor;
    SelectedHoverBackground: TAlphaColor;
    SelectedRing: TAlphaColor;
    SelectedInnerRing: TAlphaColor;
    Icon: TAlphaColor;
    DisabledIcon: TAlphaColor;
    FocusOuter: TAlphaColor;
    FocusInner: TAlphaColor;
  end;

  /// <summary>The grid flyout window.</summary>
  TCWSFMXGridPopupWin = class(TCWSFMXCustomPopupWin)
  private
    FCells: TArray<TCWSFMXGridCell>;
    FPaths: TArray<TPathData>;
    FAccentPaths: TArray<TPathData>;
    FStyle: TCWSFMXGridStyle;
    FColumns: Integer;
    // Cell with the keyboard focus (-1 = none) and whether its ring shows.
    FFocus: Integer;
    FFocusVisible: Boolean;
    procedure FreePaths;
    procedure MoveFocus(const ADelta: Integer; const AVertical: Boolean);
  protected
    procedure Measure; override;
    procedure RenderContent; override;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>; override;
    function SurfaceCornerRadius: Single; override;
    function HasShadow: Boolean; override;
    function ItemCount: Integer; override;
    function IsSelectable(const AIndex: Integer): Boolean; override;
    function HandleKey(const AKey: Word): Boolean; override;
    function ItemAt(const AX, AY: Integer): Integer; override;
  public
    destructor Destroy; override;
    /// <param name="AScreenPoint">Top-left corner of the flyout in screen pixels.</param>
    /// <param name="AKeyboard">Opened from the keyboard: the focus ring shows
    /// on the selected cell (or the first one) at once.</param>
    procedure Popup(const AOwnerWnd: HWND; const ACells: TArray<TCWSFMXGridCell>;
      const AStyle: TCWSFMXGridStyle; const AScreenPoint: TPoint; const AKeyboard: Boolean);
    /// <summary>A key that reached the owner control instead of the keyboard
    /// hook (e.g. posted keys); True = handled.</summary>
    function OwnerKey(const AKey: Word): Boolean;
    procedure Close; override;
    /// <summary>Cell with the keyboard focus. For tests.</summary>
    property Focus: Integer read FFocus;
  end;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.Math, FMX.Types, CWSFMX.WinUI.Icon;

{ TCWSFMXGridPopupWin }

destructor TCWSFMXGridPopupWin.Destroy;
begin
  FreePaths;
  inherited;
end;

procedure TCWSFMXGridPopupWin.FreePaths;
var
  I: Integer;
begin
  for I := 0 to High(FPaths) do
    FPaths[I].Free;
  FPaths := nil;
  for I := 0 to High(FAccentPaths) do
    FAccentPaths[I].Free;
  FAccentPaths := nil;
end;

procedure TCWSFMXGridPopupWin.Popup(const AOwnerWnd: HWND; const ACells: TArray<TCWSFMXGridCell>;
  const AStyle: TCWSFMXGridStyle; const AScreenPoint: TPoint; const AKeyboard: Boolean);
var
  I: Integer;
begin
  Close;
  if Length(ACells) = 0 then
    Exit;
  FCells := Copy(ACells);
  SetLength(FPaths, Length(FCells));
  SetLength(FAccentPaths, Length(FCells));
  for I := 0 to High(FCells) do
  begin
    FPaths[I] := nil;
    FAccentPaths[I] := nil;
    if (FCells[I].IconPath <> nil) and not FCells[I].IconPath.IsEmpty then
    begin
      FPaths[I] := TPathData.Create;
      FPaths[I].Assign(FCells[I].IconPath);
      if (FCells[I].AccentIconPath <> nil) and not FCells[I].AccentIconPath.IsEmpty then
      begin
        FAccentPaths[I] := TPathData.Create;
        FAccentPaths[I].Assign(FCells[I].AccentIconPath);
      end;
    end;
    FCells[I].IconPath := nil;
    FCells[I].AccentIconPath := nil;
  end;
  FStyle := AStyle;
  FColumns := Max(1, Min(FStyle.Columns, Length(FCells)));
  FHot := -1;
  FPressed := -1;
  FTrackingLeave := False;
  if (FStyle.Selected >= 0) and (FStyle.Selected < Length(FCells)) then
    FFocus := FStyle.Selected
  else
    FFocus := 0;
  FFocusVisible := AKeyboard;

  PrepareBackdrop(FStyle.Menu.Acrylic, FStyle.Menu.Background);
  PrepareScale(AOwnerWnd);
  Measure;
  BuildMaskAndShadow;
  ShowAt(AOwnerWnd, AScreenPoint);
end;

function TCWSFMXGridPopupWin.OwnerKey(const AKey: Word): Boolean;
begin
  Result := Visible and HandleKey(AKey);
end;

procedure TCWSFMXGridPopupWin.Close;
begin
  inherited;
  FreePaths;
end;

procedure TCWSFMXGridPopupWin.Measure;
var
  I, Rows, Border: Integer;
  Container, Pitch: Single;
  X, Y: Single;
  E: TRectF;
begin
  Border := Max(1, Round(S(1)));
  Container := FStyle.ItemSize + 2 * WinUIGridItemInset;
  Pitch := Container + WinUIGridItemGap;
  Rows := (Length(FCells) + FColumns - 1) div FColumns;
  FWidth := Ceil(2 * Border + S(WinUIGridFlyoutPaddingLeft + FColumns * Pitch + WinUIGridFlyoutPaddingRight));
  FHeight := Ceil(2 * Border + S(WinUIGridFlyoutPaddingTop + Rows * Pitch + WinUIGridViewPaddingBottom +
    WinUIGridFlyoutPaddingBottom));

  SetLength(FItemRects, Length(FCells));
  for I := 0 to High(FCells) do
  begin
    // Whole pixels, so every swatch has the same edges.
    X := Border + Round(S(WinUIGridFlyoutPaddingLeft + (I mod FColumns) * Pitch));
    Y := Border + Round(S(WinUIGridFlyoutPaddingTop + (I div FColumns) * Pitch));
    FItemRects[I] := TRectF.Create(X, Y, X + Round(S(Container)), Y + Round(S(Container)));
  end;

  if OwnShadow then
  begin
    E := TCWSFMXBoxShadow.Extent(ShadowLayers);
    FMargin := Ceil(Max(Max(E.Left, E.Right), Max(E.Top, E.Bottom)));
  end
  else
    FMargin := 0;
end;

function TCWSFMXGridPopupWin.ShadowLayers: TArray<TCWSFMXShadowLayer>;
begin
  Result := [TCWSFMXShadowLayer.Create(0, S(FStyle.Menu.ShadowAmbientBlur), FStyle.Menu.ShadowAmbientOpacity),
    TCWSFMXShadowLayer.Create(S(FStyle.Menu.ShadowKeyOffsetY), S(FStyle.Menu.ShadowKeyBlur),
    FStyle.Menu.ShadowKeyOpacity)];
end;

function TCWSFMXGridPopupWin.SurfaceCornerRadius: Single;
begin
  Result := FStyle.Menu.CornerRadius;
end;

function TCWSFMXGridPopupWin.HasShadow: Boolean;
begin
  Result := FStyle.Menu.Shadow;
end;

function TCWSFMXGridPopupWin.ItemCount: Integer;
begin
  Result := Length(FCells);
end;

function TCWSFMXGridPopupWin.IsSelectable(const AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < Length(FCells)) and FCells[AIndex].Enabled;
end;

function TCWSFMXGridPopupWin.ItemAt(const AX, AY: Integer): Integer;
var
  I: Integer;
begin
  // Cells sit side by side: the base class matches rows only.
  if InsideSurface(AX, AY) then
    for I := 0 to High(FItemRects) do
      if FItemRects[I].Contains(TPointF.Create(AX + 0.5, AY + 0.5)) then
        Exit(I);
  Result := -1;
end;

procedure TCWSFMXGridPopupWin.MoveFocus(const ADelta: Integer; const AVertical: Boolean);
var
  Index: Integer;
begin
  { The first arrow only shows the focus ring where the focus already is,
    like a GridView that got the focus from a pointer click. }
  if not FFocusVisible then
  begin
    FFocusVisible := True;
    Redraw;
    Exit;
  end;
  Index := FFocus;
  repeat
    if AVertical then
      Index := Index + ADelta * FColumns
    else
      Index := Index + ADelta;
    // A GridView does not wrap: the focus stops at the edges.
    if (Index < 0) or (Index >= Length(FCells)) then
      Exit;
    if not AVertical and ((Index div FColumns) <> (FFocus div FColumns)) then
      Exit;
  until IsSelectable(Index);
  FFocus := Index;
  Redraw;
end;

function TCWSFMXGridPopupWin.HandleKey(const AKey: Word): Boolean;
var
  I: Integer;
begin
  Result := True;
  case AKey of
    VK_ESCAPE: Close;
    VK_LEFT: MoveFocus(-1, False);
    VK_RIGHT: MoveFocus(1, False);
    VK_UP: MoveFocus(-1, True);
    VK_DOWN: MoveFocus(1, True);
    VK_HOME, VK_END:
      begin
        FFocusVisible := True;
        if AKey = VK_HOME then
        begin
          for I := 0 to High(FCells) do
            if IsSelectable(I) then
            begin
              FFocus := I;
              Break;
            end;
        end
        else
          for I := High(FCells) downto 0 do
            if IsSelectable(I) then
            begin
              FFocus := I;
              Break;
            end;
        Redraw;
      end;
    VK_RETURN, VK_SPACE: Select(FFocus);
  else
    Result := False;
  end;
end;

procedure TCWSFMXGridPopupWin.RenderContent;
var
  Bitmap: TBitmap;
  Canvas: TCanvas;
  Data: TBitmapData;
  I, Y: Integer;
  R, Box: TRectF;
  Radius, Thickness, Ring, Inner, Opacity: Single;
  Fill, Color, AccentColor: TAlphaColor;
  Cell: TCWSFMXGridCell;

  function Shrink(const ARect: TRectF; const D: Single): TRectF;
  begin
    Result := TRectF.Create(ARect.Left + D, ARect.Top + D, ARect.Right - D, ARect.Bottom - D);
  end;

  procedure DrawRing(const ARect: TRectF; const AOuter, AInner: TAlphaColor);
  begin
    // Outer ring on the edge of the container, inner ring right inside it.
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Thickness := Ring;
    Canvas.Stroke.Color := AOuter;
    Canvas.DrawRect(Shrink(ARect, Ring / 2), Radius - Ring / 2,
      Radius - Ring / 2, AllCorners, 1);
    Canvas.Stroke.Thickness := Inner;
    Canvas.Stroke.Color := AInner;
    Canvas.DrawRect(Shrink(ARect, Ring + Inner / 2), Max(0, Radius - Ring - Inner / 2), Max(0, Radius - Ring - Inner / 2), AllCorners, 1);
  end;

begin
  Bitmap := TBitmap.Create(FWidth, FHeight);
  try
    Canvas := Bitmap.Canvas;
    if not Canvas.BeginScene then
      Exit;
    try
      Canvas.Clear(SurfaceFill(FStyle.Menu.Background));
      Canvas.Fill.Kind := TBrushKind.Solid;
      Radius := S(WinUIGridItemCornerRadius);
      Ring := Max(1, Round(S(WinUIGridSelectedRing)));
      Inner := Max(1, Round(S(WinUIGridSelectedInnerRing)));

      for I := 0 to High(FCells) do
      begin
        Cell := FCells[I];
        R := FItemRects[I];

        // Container background.
        Fill := TAlphaColors.Null;
        if not Cell.Enabled then
          Fill := TAlphaColors.Null
        else if I = FPressed then
          Fill := FStyle.Menu.PressedBackground
        else if I = FStyle.Selected then
        begin
          if I = FHot then
            Fill := FStyle.SelectedHoverBackground
          else
            Fill := FStyle.SelectedBackground;
        end
        else if I = FHot then
          Fill := FStyle.Menu.HoverBackground;
        if Fill <> TAlphaColors.Null then
        begin
          Canvas.Fill.Color := Fill;
          Canvas.FillRect(R, Radius, Radius, AllCorners, 1);
        end;

        // The item: swatch and / or icon, centered.
        if Cell.Enabled then
          Opacity := 1
        else
          Opacity := 0.4;
        Box := TRectF.Create(0, 0, Round(S(FStyle.ItemSize)), Round(S(FStyle.ItemSize)));
        Box.Offset(R.Left + Round((R.Width - Box.Width) / 2), R.Top + Round((R.Height - Box.Height) / 2));
        if Cell.Color <> TAlphaColors.Null then
        begin
          Canvas.Fill.Color := Cell.Color;
          Canvas.FillRect(Box, Radius, Radius, AllCorners, Opacity);
        end;
        if Cell.IconColor <> TAlphaColors.Null then
          Color := Cell.IconColor
        else if Cell.Enabled then
          Color := FStyle.Icon
        else
          Color := FStyle.DisabledIcon;
        // The accent layer: one color with an own icon color, disabled or on a swatch.
        if (Cell.IconColor = TAlphaColors.Null) and Cell.Enabled and (Cell.Color = TAlphaColors.Null) then
          AccentColor := FStyle.Menu.IconAccent
        else
          AccentColor := Color;
        if Cell.Glyph <> '' then
        begin
          Box.Offset(S(Cell.IconOffset.X), S(Cell.IconOffset.Y));
          if Cell.GlyphFamily <> '' then
            DrawIconGlyphTwoTone(Canvas, Box, Cell.Glyph, Cell.AccentGlyph, Cell.GlyphFamily,
              S(FStyle.IconSize), Color, AccentColor, Opacity)
          else
            DrawIconGlyphTwoTone(Canvas, Box, Cell.Glyph, Cell.AccentGlyph, DefaultGlyphFamily,
              S(FStyle.IconSize), Color, AccentColor, Opacity);
        end
        else if FPaths[I] <> nil then
        begin
          Box := TRectF.Create(0, 0, S(FStyle.IconSize), S(FStyle.IconSize));
          Box.Offset(R.Left + (R.Width - Box.Width) / 2 + S(Cell.IconOffset.X),
            R.Top + (R.Height - Box.Height) / 2 + S(Cell.IconOffset.Y));
          DrawIconPathTwoTone(Canvas, FPaths[I], FAccentPaths[I], Cell.IconViewBox, Box, Color,
            AccentColor, Opacity);
        end;

        // Rings: the keyboard focus wins over the selection.
        if FFocusVisible and (I = FFocus) then
          DrawRing(R, FStyle.FocusOuter, FStyle.FocusInner)
        else if I = FStyle.Selected then
          DrawRing(R, FStyle.SelectedRing, FStyle.SelectedInnerRing);
      end;

      Thickness := Max(1, Round(S(1)));
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Thickness := Thickness;
      Canvas.Stroke.Color := FStyle.Menu.Border;
      Canvas.DrawRect(TRectF.Create(Thickness / 2, Thickness / 2, FWidth - Thickness / 2,
        FHeight - Thickness / 2), S(FStyle.Menu.CornerRadius), S(FStyle.Menu.CornerRadius), AllCorners, 1);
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

{$ENDIF}

end.
