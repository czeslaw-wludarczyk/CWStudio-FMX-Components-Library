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

unit CWSFMX.WinUI.MenuPopup.Win;

{ WinUI 3 MenuFlyout look-alike for Windows: a native popup window that never
  takes the activation from its owner (the title bar stays "active"), painted
  with the FMX canvas.

  - Layered window with per-pixel alpha: the rounded corners, the 1 px border
    and the drop shadow are drawn here, so the shadow is the small Fluent menu
    shadow ("shadow16") and not the large shadow DWM gives top level windows.
    Fully transparent pixels let the mouse through; a click on the shadow
    closes the menu.
  - The window is WS_EX_NOACTIVATE, so keyboard input still goes to the owner:
    a thread keyboard hook handles arrows / Enter / Escape / accelerators while
    the menu is open, a thread mouse hook closes it on a click elsewhere.
  - An item is chosen on button UP, like a native menu. That matters for
    SC_MOVE / SC_SIZE: their modal loops would take a pending button-up as
    "drag finished". }
interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, System.SysUtils,
  System.Classes, System.Generics.Collections, FMX.Graphics, CWSFMX.WinUI.WindowChrome,
  CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Icon, CWSFMX.WinUI.PopupWindow.Win;

type
  /// <summary>WinUI 3 MenuFlyout: the entries of a popup menu in a themed
  /// window of their own (CWSFMX.WinUI.PopupWindow.Win).</summary>
  TCWSFMXMenuPopupWin = class(TCWSFMXCustomPopupWin)
  private
    FEntries: TArray<TCWSFMXMenuEntry>;
    // Own copies of the entry images (Entry.Image is not owned).
    FImages: TArray<TBitmap>;
    // Own copies of the entry paths (Entry.IconPath is not owned).
    FPaths: TArray<TPathData>;
    // Own copies of the accent layers (Entry.AccentIconPath is not owned).
    FAccentPaths: TArray<TPathData>;
    FStyle: TCWSFMXMenuStyle;
    FKeyboardCues: Boolean;
    FHasGlyphColumn: Boolean;
    FShortcutWidth: Single;
    // Middle of the capitals of a caption relative to the middle of its item (pixels).
    FTextCenter: Single;
    // Vertical offsets of the glyphs already measured.
    FGlyphOffsets: TDictionary<string, Single>;
    function GlyphFamily: string;
    function GlyphOffset(const AGlyph: string; const AFamily: string = ''): Single;
    function EntryGlyphFamily(const AEntry: TCWSFMXMenuEntry): string;
    procedure FreeImages;
    function SelectAccelerator(const AChar: Char): Boolean;
  protected
    procedure Measure; override;
    procedure RenderContent; override;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>; override;
    function SurfaceCornerRadius: Single; override;
    function HasShadow: Boolean; override;
    function ItemCount: Integer; override;
    function IsSelectable(const AIndex: Integer): Boolean; override;
    function HandleKey(const AKey: Word): Boolean; override;
  public
    destructor Destroy; override;
    /// <param name="AScreenPoint">Top-left corner of the menu in screen pixels;
    /// moved to stay on the monitor.</param>
    /// <param name="AKeyboardCues">Underline the accelerator characters.</param>
    procedure Popup(const AOwnerWnd: HWND; const AEntries: TArray<TCWSFMXMenuEntry>;
      const AStyle: TCWSFMXMenuStyle; const AScreenPoint: TPoint; const AKeyboardCues: Boolean);
    procedure Close; override;
  end;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.Math, System.Character, FMX.Types;

const
  { MenuFlyout metrics (dp), MenuFlyout_themeresources.xaml }
  PresenterPaddingY = 2;       // MenuFlyoutPresenterThemePadding 0,2,0,2
  ItemMarginX = 4;             // MenuFlyoutItemMargin 4,2,4,2
  ItemMarginY = 2;
  ItemPaddingX = 11;           // MenuFlyoutItemThemePaddingNarrow 11,4,11,5
  GlyphColumnGap = 12;         // MenuFlyoutItemPlaceholderThemeThickness 28 = 16 icon + 12
  ShortcutGap = 24;            // keyboard accelerator text margin 24,..
  SeparatorHeight = 1;         // MenuFlyoutSeparatorHeight
  SeparatorPaddingY = 1;       // MenuFlyoutSeparatorThemePadding -4,1,-4,1
  MinMenuWidth = 96;           // FlyoutThemeMinWidth
  PresenterBorder = 1;         // MenuFlyoutPresenterBorderThemeThickness
  DisabledImageOpacity = 0.4;
  MapVkToChar = 2;

/// <summary>Caption without the '&amp;' markers; AAccelIndex = zero based index of
/// the accelerator character in the result, -1 when there is none.</summary>
function StripAccelerator(const ACaption: string; out AAccelIndex: Integer): string;
var
  I: Integer;
  Builder: TStringBuilder;
begin
  AAccelIndex := -1;
  if Pos('&', ACaption) = 0 then
    Exit(ACaption);
  Builder := TStringBuilder.Create(Length(ACaption));
  try
    I := 1;
    while I <= Length(ACaption) do
    begin
      if (ACaption[I] = '&') and (I < Length(ACaption)) then
      begin
        // '&&' is a literal ampersand.
        if (ACaption[I + 1] <> '&') and (AAccelIndex < 0) then
          AAccelIndex := Builder.Length;
        Inc(I);
      end;
      Builder.Append(ACaption[I]);
      Inc(I);
    end;
    Result := Builder.ToString;
  finally
    Builder.Free;
  end;
end;

{ TCWSFMXMenuPopupWin }

destructor TCWSFMXMenuPopupWin.Destroy;
begin
  FOnSelect := nil;
  FOnClosed := nil;
  Close;
  FreeImages;
  FGlyphOffsets.Free;
  inherited;
end;

function TCWSFMXMenuPopupWin.GlyphOffset(const AGlyph, AFamily: string): Single;
var
  Top, Bottom: Single;
  Family, Key: string;
begin
  if AGlyph = '' then
    Exit(0);
  Family := AFamily;
  if Family = '' then
    Family := GlyphFamily;
  Key := AGlyph + '/' + Family;
  if FGlyphOffsets.TryGetValue(Key, Result) then
    Exit;
  if InkRange(AGlyph, Family, S(FStyle.GlyphSize), Top, Bottom) then
    Result := Round(-(Top + Bottom) / 2)
  else
    Result := 0;
  FGlyphOffsets.Add(Key, Result);
end;

function TCWSFMXMenuPopupWin.EntryGlyphFamily(const AEntry: TCWSFMXMenuEntry): string;
begin
  if AEntry.GlyphFamily <> '' then
    Result := AEntry.GlyphFamily
  else
    Result := GlyphFamily;
end;

procedure TCWSFMXMenuPopupWin.FreeImages;
var
  I: Integer;
begin
  for I := 0 to High(FImages) do
    FImages[I].Free;
  FImages := nil;
  for I := 0 to High(FPaths) do
    FPaths[I].Free;
  FPaths := nil;
  for I := 0 to High(FAccentPaths) do
    FAccentPaths[I].Free;
  FAccentPaths := nil;
end;
function TCWSFMXMenuPopupWin.GlyphFamily: string;
begin
  if FStyle.GlyphFontFamily <> '' then
    Result := FStyle.GlyphFontFamily
  else if IsWindows11 then
    Result := 'Segoe Fluent Icons'
  else
    Result := 'Segoe MDL2 Assets';
end;

procedure TCWSFMXMenuPopupWin.Measure;
var
  I, AccelIndex: Integer;
  TextWidth, MaxText, ContentWidth, Y: Single;
  CapTop, Baseline: Single;
  E: TRectF;
begin
  if FGlyphOffsets = nil then
    FGlyphOffsets := TDictionary<string, Single>.Create;
  FHasGlyphColumn := False;
  FShortcutWidth := 0;
  MaxText := 0;
  for I := 0 to High(FEntries) do
  begin
    if FEntries[I].IsSeparator then
      Continue;
    if (FEntries[I].Glyph <> '') or FEntries[I].Checked or (FImages[I] <> nil) or
      (FPaths[I] <> nil) then
      FHasGlyphColumn := True;
    TextWidth := MeasureTextWidth(StripAccelerator(FEntries[I].Caption, AccelIndex),
      FStyle.FontFamily, S(FStyle.FontSize));
    MaxText := Max(MaxText, TextWidth);
    FShortcutWidth := Max(FShortcutWidth, MeasureTextWidth(FEntries[I].ShortcutText,
      FStyle.FontFamily, S(FStyle.ShortcutFontSize)));
  end;

  ContentWidth := S(ItemPaddingX) * 2 + MaxText;
  if FHasGlyphColumn then
    ContentWidth := ContentWidth + S(Max(FStyle.GlyphSize, 16) + GlyphColumnGap);
  if FShortcutWidth > 0 then
    ContentWidth := ContentWidth + S(ShortcutGap) + FShortcutWidth;
  // The border of MenuFlyoutPresenter sits outside its padding.
  FWidth := Ceil(Max(ContentWidth + S(ItemMarginX + PresenterBorder) * 2, S(MinMenuWidth)));

  SetLength(FItemRects, Length(FEntries));
  Y := S(PresenterBorder) + S(PresenterPaddingY);
  for I := 0 to High(FEntries) do
    if FEntries[I].IsSeparator then
    begin
      FItemRects[I] := TRectF.Create(S(PresenterBorder), Y, FWidth - S(PresenterBorder),
        Y + S(SeparatorHeight + SeparatorPaddingY * 2));
      Y := FItemRects[I].Bottom;
    end
    else
    begin
      Y := Y + S(ItemMarginY);
      FItemRects[I] := TRectF.Create(S(PresenterBorder + ItemMarginX), Y,
        FWidth - S(PresenterBorder + ItemMarginX), Y + S(FStyle.ItemHeight));
      Y := FItemRects[I].Bottom + S(ItemMarginY);
    end;
  FHeight := Ceil(Y + S(PresenterPaddingY) + S(PresenterBorder));

  // Middle of the capitals of a caption drawn centered in its item.
  FGlyphOffsets.Clear;
  if InkRange('H', FStyle.FontFamily, S(FStyle.FontSize), CapTop, Baseline) then
    FTextCenter := (CapTop + Baseline) / 2
  else
    FTextCenter := 0;

  if OwnShadow then
  begin
    E := TCWSFMXBoxShadow.Extent(ShadowLayers);
    FMargin := Ceil(Max(Max(E.Left, E.Right), Max(E.Top, E.Bottom)));
  end
  else
    FMargin := 0;
end;

function TCWSFMXMenuPopupWin.ShadowLayers: TArray<TCWSFMXShadowLayer>;
begin
  // Window pixels: ambient and key layer of the style (Fluent shadow16).
  Result := [TCWSFMXShadowLayer.Create(0, S(FStyle.ShadowAmbientBlur), FStyle.ShadowAmbientOpacity),
    TCWSFMXShadowLayer.Create(S(FStyle.ShadowKeyOffsetY), S(FStyle.ShadowKeyBlur), FStyle.ShadowKeyOpacity)];
end;


procedure TCWSFMXMenuPopupWin.RenderContent;
var
  Bitmap: TBitmap;
  Canvas: TCanvas;
  Data: TBitmapData;
  I, Y, AccelIndex: Integer;
  R, Box, ImageRect: TRectF;
  X, Radius, Thickness, GlyphBox, Opacity, TextShift: Single;
  Entry: TCWSFMXMenuEntry;
  TextColor, ShortcutColor, AccentColor: TAlphaColor;
  Caption, Glyph, Family: string;
begin
  Bitmap := TBitmap.Create(FWidth, FHeight);
  try
    Canvas := Bitmap.Canvas;
    if not Canvas.BeginScene then
      Exit;
    try
      Canvas.Clear(SurfaceFill(FStyle.Background));
      Canvas.Fill.Kind := TBrushKind.Solid;

      Radius := S(FStyle.ItemCornerRadius);
      GlyphBox := S(Max(FStyle.GlyphSize, 16));
      for I := 0 to High(FEntries) do
      begin
        Entry := FEntries[I];
        R := FItemRects[I];
        if Entry.IsSeparator then
        begin
          Canvas.Fill.Color := FStyle.Separator;
          Canvas.FillRect(TRectF.Create(R.Left, R.Top + S(SeparatorPaddingY), R.Right,
            R.Top + S(SeparatorPaddingY + SeparatorHeight)), 0, 0, AllCorners, 1);
          Continue;
        end;

        if Entry.Enabled and (I = FHot) then
        begin
          if I = FPressed then
            Canvas.Fill.Color := FStyle.PressedBackground
          else
            Canvas.Fill.Color := FStyle.HoverBackground;
          Canvas.FillRect(R, Radius, Radius, AllCorners, 1);
        end;

        if Entry.Enabled then
        begin
          TextColor := FStyle.Text;
          ShortcutColor := FStyle.ShortcutText;
          AccentColor := FStyle.IconAccent;
        end
        else
        begin
          TextColor := FStyle.DisabledText;
          ShortcutColor := FStyle.DisabledText;
          AccentColor := FStyle.DisabledText;
        end;

        X := R.Left + S(ItemPaddingX);
        if FHasGlyphColumn then
        begin
          if Entry.Checked then
          begin
            Glyph := WinUIGlyphCheckMark;
            Family := GlyphFamily;
          end
          else
          begin
            Glyph := Entry.Glyph;
            Family := EntryGlyphFamily(Entry);
          end;
          Box := TRectF.Create(X, R.Top, X + GlyphBox, R.Bottom);
          if not Entry.Checked then
            Box.Offset(S(Entry.IconOffset.X), S(Entry.IconOffset.Y));
          if not Entry.Checked and (Glyph = '') and (FPaths[I] <> nil) then
          begin
            ImageRect := TRectF.Create(0, 0, S(FStyle.GlyphSize), S(FStyle.GlyphSize));
            ImageRect := ImageRect.CenterAt(Box);
            ImageRect := TRectF.Create(Round(ImageRect.Left), Round(ImageRect.Top),
              Round(ImageRect.Left) + Round(ImageRect.Width), Round(ImageRect.Top) + Round(ImageRect.Height));
            DrawIconPathTwoTone(Canvas, FPaths[I], FAccentPaths[I], Entry.IconViewBox, ImageRect,
              TextColor, AccentColor, 1);
          end
          else if not Entry.Checked and (Glyph = '') and (FImages[I] <> nil) and not FImages[I].IsEmpty then
          begin
            ImageRect := TRectF.Create(0, 0, S(FStyle.GlyphSize), S(FStyle.GlyphSize));
            ImageRect := ImageRect.CenterAt(Box);
            ImageRect := TRectF.Create(Round(ImageRect.Left), Round(ImageRect.Top),
              Round(ImageRect.Left) + Round(ImageRect.Width), Round(ImageRect.Top) + Round(ImageRect.Height));
            if Entry.Enabled then
              Opacity := 1
            else
              Opacity := DisabledImageOpacity;
            Canvas.DrawBitmap(FImages[I], FImages[I].BoundsF, ImageRect, Opacity, False);
          end
          else
          begin
            // The ink of the glyph, not its font line box, is centered in the
            // item (icon fonts sit higher in the line).
            Box.Offset(0, GlyphOffset(Glyph, Family));
            DrawTextIn(Canvas, Box, Glyph, Family, S(FStyle.GlyphSize), TextColor, TTextAlign.Center);
            // The accent layer on the same cell: the offset of the main glyph.
            if not Entry.Checked and (Glyph <> '') and (Entry.AccentGlyph <> '') then
              DrawTextIn(Canvas, Box, Entry.AccentGlyph, Family, S(FStyle.GlyphSize), AccentColor,
                TTextAlign.Center);
          end;
          X := X + GlyphBox + S(GlyphColumnGap);
        end;

        Caption := StripAccelerator(Entry.Caption, AccelIndex);
        if not FKeyboardCues then
          AccelIndex := -1;
        // Capitals centered in the item, like the title of the title bar.
        TextShift := -Round(FTextCenter);
        DrawTextIn(Canvas, TRectF.Create(X, R.Top + TextShift, R.Right - S(ItemPaddingX), R.Bottom + TextShift), Caption,
          FStyle.FontFamily, S(FStyle.FontSize), TextColor, TTextAlign.Leading, AccelIndex);

        if Entry.ShortcutText <> '' then
          DrawTextIn(Canvas, TRectF.Create(R.Right - S(ItemPaddingX) - FShortcutWidth - 1, R.Top + TextShift,
            R.Right - S(ItemPaddingX), R.Bottom + TextShift), Entry.ShortcutText, FStyle.FontFamily,
            S(FStyle.ShortcutFontSize), ShortcutColor, TTextAlign.Trailing);
      end;

      // MenuFlyoutPresenterBorderThemeThickness = 1, OverlayCornerRadius.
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

function TCWSFMXMenuPopupWin.IsSelectable(const AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex <= High(FEntries)) and not FEntries[AIndex].IsSeparator and
    FEntries[AIndex].Enabled;
end;

function TCWSFMXMenuPopupWin.SelectAccelerator(const AChar: Char): Boolean;
var
  I, AccelIndex: Integer;
  Caption: string;
begin
  for I := 0 to High(FEntries) do
  begin
    if not IsSelectable(I) then
      Continue;
    Caption := StripAccelerator(FEntries[I].Caption, AccelIndex);
    if (AccelIndex >= 0) and (Caption.Chars[AccelIndex].ToUpper = AChar.ToUpper) then
    begin
      Select(I);
      Exit(True);
    end;
  end;
  Result := False;
end;


function TCWSFMXMenuPopupWin.SurfaceCornerRadius: Single;
begin
  Result := FStyle.CornerRadius;
end;

function TCWSFMXMenuPopupWin.HasShadow: Boolean;
begin
  Result := FStyle.Shadow;
end;

function TCWSFMXMenuPopupWin.ItemCount: Integer;
begin
  Result := Length(FEntries);
end;

function TCWSFMXMenuPopupWin.HandleKey(const AKey: Word): Boolean;
var
  CharCode: Cardinal;
begin
  Result := inherited HandleKey(AKey);
  if Result then
    Exit;
  CharCode := MapVirtualKey(AKey, MapVkToChar) and $7FFF;
  Result := (CharCode <> 0) and SelectAccelerator(Char(CharCode));
end;

procedure TCWSFMXMenuPopupWin.Popup(const AOwnerWnd: HWND; const AEntries: TArray<TCWSFMXMenuEntry>;
  const AStyle: TCWSFMXMenuStyle; const AScreenPoint: TPoint; const AKeyboardCues: Boolean);
var
  I: Integer;
begin
  Close;
  if Length(AEntries) = 0 then
    Exit;

  FEntries := Copy(AEntries);
  SetLength(FImages, Length(FEntries));
  SetLength(FPaths, Length(FEntries));
  SetLength(FAccentPaths, Length(FEntries));
  for I := 0 to High(FEntries) do
  begin
    FImages[I] := nil;
    FPaths[I] := nil;
    FAccentPaths[I] := nil;
    if (FEntries[I].Image <> nil) and not FEntries[I].Image.IsEmpty then
    begin
      FImages[I] := TBitmap.Create;
      FImages[I].Assign(FEntries[I].Image);
    end;
    FEntries[I].Image := nil;
    if (FEntries[I].IconPath <> nil) and not FEntries[I].IconPath.IsEmpty then
    begin
      FPaths[I] := TPathData.Create;
      FPaths[I].Assign(FEntries[I].IconPath);
    end;
    FEntries[I].IconPath := nil;
    if (FPaths[I] <> nil) and (FEntries[I].AccentIconPath <> nil) and
      not FEntries[I].AccentIconPath.IsEmpty then
    begin
      FAccentPaths[I] := TPathData.Create;
      FAccentPaths[I].Assign(FEntries[I].AccentIconPath);
    end;
    FEntries[I].AccentIconPath := nil;
  end;
  FStyle := AStyle;
  FKeyboardCues := AKeyboardCues;
  FHot := -1;
  FPressed := -1;
  FTrackingLeave := False;

  PrepareBackdrop(FStyle.Acrylic, FStyle.Background);
  PrepareScale(AOwnerWnd);
  Measure;
  BuildMaskAndShadow;
  ShowAt(AOwnerWnd, AScreenPoint);
end;

procedure TCWSFMXMenuPopupWin.Close;
begin
  inherited;
  FreeImages;
end;

{$ENDIF}

end.
