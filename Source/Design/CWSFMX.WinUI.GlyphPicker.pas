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

unit CWSFMX.WinUI.GlyphPicker;

{ The glyph picker of the design-time editors and the property editors of
  Glyph / GlyphFontFamily.

  A glyph is one character (code point) of a font: the private use area of
  Segoe Fluent Icons by default, any character of any installed font after
  choosing the font, or a character typed / pasted / given as hex code.

  TCWSFMXGlyphProperty works for any class with a published Glyph and a
  published GlyphFontFamily (or a TCWSFMXIcon with Glyph and FontFamily): the
  "..." button sets both. TCWSFMXGlyphFontProperty lists the installed fonts.

  TCWSFMXIconProperty is the editor of every Icon (TCWSFMXIcon) property:
  the "..." button opens the icon picker with three pages - a glyph of any
  font, a vector path from an SVG file / SVG text / path data, or a picture
  of the image list of the owner (its ImageIndex). The chosen source replaces
  the others, so the icon never holds two of them.

  Two-tone icons: the glyph page has an Accent glyph (AccentGlyph, drawn over
  the glyph in the accent color; "Grid picks the accent" makes a click in the
  grid set it), the SVG page a "Two-tone" option that imports the colored
  shapes of the file as AccentPath. The previews show the accent layer in the
  accent color of the IDE. An empty Accent box or "Two-tone" off removes the
  accent layer. }

interface

uses
  System.Classes, System.Types, System.UITypes, Winapi.Windows, FMX.Graphics,
  DesignIntf, DesignEditors;

type
  TCWSFMXGlyphProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    function GetValue: string; override;
    procedure SetValue(const Value: string); override;
    procedure Edit; override;
  end;

  TCWSFMXGlyphFontProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

  /// <summary>Editor of TCWSFMXIcon properties: sub properties plus the icon picker.</summary>
  TCWSFMXIconProperty = class(TClassProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    function GetValue: string; override;
    procedure Edit; override;
  end;

/// <summary>Draws a vector icon path with GDI+ (anti-aliased, even-odd like
/// the FMX canvas) into ARect of a VCL canvas; AViewBox empty = path bounds.</summary>
procedure DrawIconPathGdi(const ADC: HDC; const APath: TPathData; const AViewBox: TRectF;
  const ARect: TRect; const AColor: TColor);

/// <summary>Shows the glyph picker (modal). AGlyph is the chosen character,
/// AFont its font (empty = the icon font). AAllowFont = False hides the font list.</summary>
function PickGlyph(const ACurrent, ACurrentFont: string; out AGlyph, AFont: string;
  const AAllowFont: Boolean = True): Boolean;
/// <summary>Hex code of the character (code point) of a glyph; empty = none.</summary>
function GlyphToHex(const AGlyph: string): string;
/// <summary>Reads a hex code (E72D, $E72D, #$E72D, 0xE72D, U+1F600); empty = none.</summary>
function HexToGlyph(const AText: string; out AGlyph: string): Boolean;
/// <summary>A glyph as the editors show it: the hex code of its character.</summary>
function GlyphToText(const AGlyph: string): string;
/// <summary>Reverse of GlyphToText: one character as is, a hex code, else the
/// first character of the text (a glyph is always one character).</summary>
function TextToGlyph(const AText: string): string;
/// <summary>The default icon font installed here (Segoe Fluent Icons, MDL2 Assets).</summary>
function IconFontName: string;

implementation

uses
  Winapi.Messages, System.SysUtils, System.Math, System.TypInfo,
  System.Character, System.Generics.Collections, System.StrUtils, Winapi.GDIPAPI, Winapi.GDIPOBJ,
  FMX.Types, FMX.ImgList,
  Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Grids, Vcl.Graphics, Vcl.Dialogs,
  Vcl.Clipbrd,
  CWSFMX.WinUI.DesignTheme, CWSFMX.WinUI.Icon, CWSFMX.WinUI.SvgImport;

type
  // GDI+ has a TPathData of its own; the icons use the one of FMX.
  TPathData = FMX.Graphics.TPathData;
  TPersistentAccess = class(TPersistent);

{ --- Vector icon drawing (GDI+) ------------------------------------------- }

procedure DrawIconPathGdi(const ADC: HDC; const APath: TPathData; const AViewBox: TRectF;
  const ARect: TRect; const AColor: TColor);
var
  Space: TRectF;
  Scale, OX, OY: Single;
  G: TGPGraphics;
  P: TGPGraphicsPath;
  B: TGPSolidBrush;
  I: Integer;
  Last, P1, P2, P3: TGPPointF;
  RGB: Cardinal;

  function Map(const APoint: TPointF): TGPPointF;
  begin
    Result.X := OX + (APoint.X - Space.Left) * Scale;
    Result.Y := OY + (APoint.Y - Space.Top) * Scale;
  end;

begin
  if (APath = nil) or APath.IsEmpty or ARect.IsEmpty then
    Exit;
  if (AViewBox.Width > 0) and (AViewBox.Height > 0) then
    Space := AViewBox
  else
    Space := APath.GetBounds;
  if (Space.Width <= 0) or (Space.Height <= 0) then
    Exit;
  Scale := Min(ARect.Width / Space.Width, ARect.Height / Space.Height);
  OX := ARect.Left + (ARect.Width - Space.Width * Scale) / 2;
  OY := ARect.Top + (ARect.Height - Space.Height * Scale) / 2;
  G := TGPGraphics.Create(ADC);
  P := TGPGraphicsPath.Create(FillModeAlternate);
  RGB := ColorToRGB(AColor);
  B := TGPSolidBrush.Create(MakeColor(255, GetRValue(RGB), GetGValue(RGB), GetBValue(RGB)));
  try
    G.SetSmoothingMode(SmoothingModeAntiAlias);
    G.SetPixelOffsetMode(PixelOffsetModeHalf);
    I := 0;
    Last := MakePoint(0.0, 0.0);
    while I < APath.Count do
    begin
      case APath.Points[I].Kind of
        TPathPointKind.MoveTo:
          begin
            P.StartFigure;
            Last := Map(APath.Points[I].Point);
            Inc(I);
          end;
        TPathPointKind.LineTo:
          begin
            P1 := Map(APath.Points[I].Point);
            P.AddLine(Last, P1);
            Last := P1;
            Inc(I);
          end;
        TPathPointKind.CurveTo:
          begin
            if I + 2 >= APath.Count then
              Break;
            P1 := Map(APath.Points[I].Point);
            P2 := Map(APath.Points[I + 1].Point);
            P3 := Map(APath.Points[I + 2].Point);
            P.AddBezier(Last, P1, P2, P3);
            Last := P3;
            Inc(I, 3);
          end;
      else
        begin
          P.CloseFigure;
          Inc(I);
        end;
      end;
    end;
    G.FillPath(B, P);
  finally
    B.Free;
    P.Free;
    G.Free;
  end;
end;

const
  IconFonts: array[0..1] of string = ('Segoe Fluent Icons', 'Segoe MDL2 Assets');

function IconFontName: string;
var
  I: Integer;
begin
  for I := Low(IconFonts) to High(IconFonts) do
    if Screen.Fonts.IndexOf(IconFonts[I]) >= 0 then
      Exit(IconFonts[I]);
  Result := 'Segoe UI Symbol';
end;

function IsIconFont(const AName: string): Boolean;
var
  I: Integer;
begin
  for I := Low(IconFonts) to High(IconFonts) do
    if SameText(AName, IconFonts[I]) then
      Exit(True);
  Result := False;
end;

function IsSingleGlyph(const S: string): Boolean;
begin
  Result := ((Length(S) = 1) and not S[1].IsSurrogate) or
    ((Length(S) = 2) and S[1].IsHighSurrogate and S[2].IsLowSurrogate);
end;

function GlyphToHex(const AGlyph: string): string;
begin
  if AGlyph = '' then
    Result := ''
  else if (Length(AGlyph) >= 2) and AGlyph[1].IsHighSurrogate and AGlyph[2].IsLowSurrogate then
    Result := IntToHex(Char.ConvertToUtf32(AGlyph[1], AGlyph[2]), 4)
  else
    Result := IntToHex(Ord(AGlyph[1]), 4);
end;

function HexToGlyph(const AText: string; out AGlyph: string): Boolean;
var
  S: string;
  Code: Integer;
begin
  S := Trim(AText);
  if S = '' then
  begin
    AGlyph := '';
    Exit(True);
  end;
  if S.StartsWith('#$') then
    Delete(S, 1, 2)
  else if S.StartsWith('U+', True) or S.StartsWith('0x', True) then
    Delete(S, 1, 2)
  else if S.StartsWith('$') or S.StartsWith('#') then
    Delete(S, 1, 1);
  Result := (S <> '') and TryStrToInt('$' + S, Code) and (Code > 31) and (Code <= $10FFFF) and
    not ((Code >= $D800) and (Code <= $DFFF));
  if Result then
    AGlyph := Char.ConvertFromUtf32(Code);
end;

function FirstGlyph(const S: string): string;
begin
  if S = '' then
    Result := ''
  else if (Length(S) >= 2) and S[1].IsHighSurrogate and S[2].IsLowSurrogate then
    Result := Copy(S, 1, 2)
  else
    Result := S[1];
end;

function CodeOf(const AGlyph: string): Integer;
begin
  if (Length(AGlyph) >= 2) and AGlyph[1].IsHighSurrogate and AGlyph[2].IsLowSurrogate then
    Result := Char.ConvertToUtf32(AGlyph[1], AGlyph[2])
  else if AGlyph <> '' then
    Result := Ord(AGlyph[1])
  else
    Result := 0;
end;

function TextToGlyph(const AText: string): string;
var
  S: string;
begin
  S := Trim(AText);
  if (S = '') or IsSingleGlyph(S) then
    Exit(S);
  if not HexToGlyph(S, Result) then
    Result := FirstGlyph(S);
end;

function GlyphToText(const AGlyph: string): string;
begin
  Result := GlyphToHex(AGlyph);
end;

{ ---------------------------------------------------------------------------
  Glyph picker
  --------------------------------------------------------------------------- }

type
  TGlyphGrid = class(TDrawGrid)
  private
    FHotCol, FHotRow: Integer;
  protected
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
  end;

  TGlyphPreview = class(TCustomControl)
  private
    FGlyph: string;
    // Accent layer, drawn over FGlyph in the accent color.
    FAccentGlyph: string;
    FFontName: string;
  protected
    procedure Paint; override;
  end;

  TIconPage = (ipGlyph, ipSvg, ipImage);

  /// <summary>Tab strip of the icon picker (WinUI SelectorBar look).</summary>
  TIconTabs = class(TCustomControl)
  private
    FIndex: Integer;
    FHot: Integer;
    FOnChange: TNotifyEvent;
    function ItemRect(const AIndex: Integer): TRect;
    procedure SetIndex(const Value: Integer);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
  public
    constructor Create(AOwner: TComponent); override;
    property Index: Integer read FIndex write SetIndex;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  /// <summary>Large preview of the vector path with the small sizes beside it.</summary>
  TPathPreview = class(TCustomControl)
  private
    FPath: TPathData;
    // Accent layer, drawn over FPath in the accent color (not owned).
    FAccentPath: TPathData;
    FViewBox: TRectF;
  protected
    procedure Paint; override;
  end;

  TGlyphPicker = class(TForm)
  private
    { Icon mode: the tabs and the pages of the SVG path and the image list. }
    FIconMode: Boolean;
    FTabs: TIconTabs;
    FPages: array[TIconPage] of TPanel;
    FSvgText: TMemo;
    FViewBoxEdit: TEdit;
    FSvgInfo: TLabel;
    FSvgPreview: TPathPreview;
    FSvgPath: TPathData;
    FSvgAccentPath: TPathData;
    FSvgTwoTone: TCheckBox;
    FSvgViewBox: TRectF;
    FSvgValid: Boolean;
    { Accent layer of the glyph page (icon mode only). }
    FAccentCustom: TEdit;
    FPickAccent: TCheckBox;
    FImageList: FMX.ImgList.TCustomImageList;
    FImageGrid: TGlyphGrid;
    FImageBitmaps: TObjectList<Vcl.Graphics.TBitmap>;
    FImageIndex: Integer;
    FHasImageIndex: Boolean;
    procedure BuildGlyphPage(const AHost: TWinControl; const ACurrent, ACurrentFont: string);
    procedure BuildSvgPage;
    procedure BuildImagePage(const AOwnerName: string);
    procedure LoadImageBitmaps;
    procedure TabChange(Sender: TObject);
    procedure ShowPage(const APage: TIconPage);
    procedure ParseSvg;
    procedure SvgTextChange(Sender: TObject);
    procedure ViewBoxChange(Sender: TObject);
    procedure LoadSvgClick(Sender: TObject);
    procedure PasteSvgClick(Sender: TObject);
    procedure ClearSvgClick(Sender: TObject);
    procedure TwoToneClick(Sender: TObject);
    procedure AccentChange(Sender: TObject);
    procedure PickAccentClick(Sender: TObject);
    /// <summary>The glyph the grid shows as selected and sets: the accent
    /// glyph while "Grid picks the accent" is checked.</summary>
    function GridGlyph: string;
    procedure ImageDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
    procedure ImageSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);
    procedure ImageDblClick(Sender: TObject);
    function ImageAt(ACol, ARow: Integer): Integer;
  private
    FGrid: TGlyphGrid;
    FCodes: TArray<Integer>;
    FInfo: TLabel;
    FFontBox: TComboBox;
    FCustom: TEdit;
    FPreview: TGlyphPreview;
    FFontName: string;
    FUpdating: Boolean;
    FAllowFont: Boolean;
    FThemeNotifier: Integer;
    function S(const AValue: Integer): Integer;
    procedure LoadCodes;
    procedure ApplyFont;
    procedure SelectCode(const ACode: Integer);
    procedure UpdatePreview;
    procedure GridDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect; State: TGridDrawState);
    procedure GridSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);
    procedure GridDblClick(Sender: TObject);
    procedure FontChange(Sender: TObject);
    procedure CustomChange(Sender: TObject);
    procedure ThemeChanged(Sender: TObject);
    procedure ApplyColors;
    procedure BufferPaint;
    function CodeAt(ACol, ARow: Integer): Integer;
  public
    constructor CreatePicker(const ACurrent: string; const ACurrentFont: string;
      const AAllowFont: Boolean);
    /// <summary>The icon picker: AImages / AImageIndex are the picture of the
    /// owner (AHasImageIndex = False when the owner has none).</summary>
    constructor CreateIconPicker(const AIcon: TCWSFMXIcon; const AImages: FMX.ImgList.TCustomImageList;
      const AImageIndex: Integer; const AHasImageIndex: Boolean; const AOwnerName: string);
    destructor Destroy; override;
    function SelectedGlyph: string;
    /// <summary>The accent glyph of the glyph page; empty = none.</summary>
    function SelectedAccentGlyph: string;
    /// <summary>The chosen font; empty = the default icon font.</summary>
    function SelectedFont: string;
    function Page: TIconPage;
    property SvgPath: TPathData read FSvgPath;
    /// <summary>The colored shapes of a two-tone import; empty otherwise.</summary>
    property SvgAccentPath: TPathData read FSvgAccentPath;
    property SvgViewBox: TRectF read FSvgViewBox;
    property SvgValid: Boolean read FSvgValid;
    property ImageIndex: Integer read FImageIndex;
  end;

const
  PickerCols = 16;
  PickerCell = 40;
  ImageCols = 12;
  ImageCell = 48;
  TabCaptions: array[TIconPage] of string = ('Glyph', 'SVG path', 'Image list');

{ TIconTabs }

constructor TIconTabs.Create(AOwner: TComponent);
begin
  inherited;
  FHot := -1;
  ControlStyle := ControlStyle + [csOpaque];
end;

function TIconTabs.ItemRect(const AIndex: Integer): TRect;
var
  I, X, W: Integer;
  Style: TFontStyles;
begin
  Canvas.Font.Name := 'Segoe UI';
  Canvas.Font.Height := -MulDiv(14, CurrentPPI, 96);
  // Measured in bold, the font of the selected tab: the tabs keep their
  // place when another one is selected.
  Style := Canvas.Font.Style;
  Canvas.Font.Style := [fsBold];
  try
    X := MulDiv(16, CurrentPPI, 96);
    Result := TRect.Empty;
    for I := 0 to Ord(High(TIconPage)) do
    begin
      W := Canvas.TextWidth(TabCaptions[TIconPage(I)]) + MulDiv(24, CurrentPPI, 96);
      if I = AIndex then
        Exit(TRect.Create(X, 0, X + W, Height));
      Inc(X, W + MulDiv(4, CurrentPPI, 96));
    end;
  finally
    Canvas.Font.Style := Style;
  end;
end;

procedure TIconTabs.SetIndex(const Value: Integer);
begin
  if FIndex <> Value then
  begin
    FIndex := Value;
    Invalidate;
    if Assigned(FOnChange) then
      FOnChange(Self);
  end;
end;

procedure TIconTabs.Paint;
var
  Colors: TDesignColors;
  I, Bar: Integer;
  R, Box: TRect;
  Text: string;
begin
  Colors := DesignColors;
  Canvas.Brush.Color := Colors.Panel;
  Canvas.FillRect(ClientRect);
  Canvas.Pen.Color := Colors.Line;
  Canvas.MoveTo(0, Height - 1);
  Canvas.LineTo(Width, Height - 1);
  for I := 0 to Ord(High(TIconPage)) do
  begin
    R := ItemRect(I);
    Box := R;
    InflateRect(Box, 0, -MulDiv(6, CurrentPPI, 96));
    if (I = FHot) and (I <> FIndex) then
    begin
      Canvas.Brush.Color := Colors.Hover;
      Canvas.Pen.Color := Colors.Hover;
      Canvas.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, MulDiv(6, CurrentPPI, 96), MulDiv(6, CurrentPPI, 96));
    end;
    Canvas.Brush.Style := bsClear;
    if I = FIndex then
    begin
      Canvas.Font.Style := [fsBold];
      Canvas.Font.Color := Colors.PanelText;
    end
    else
    begin
      Canvas.Font.Style := [];
      Canvas.Font.Color := Colors.SubtleText;
    end;
    Text := TabCaptions[TIconPage(I)];
    DrawText(Canvas.Handle, PChar(Text), Length(Text), R, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    Canvas.Brush.Style := bsSolid;
    if I = FIndex then
    begin
      // The accent pill under the selected tab, as in the WinUI SelectorBar.
      Bar := MulDiv(3, CurrentPPI, 96);
      Canvas.Brush.Color := Colors.Accent;
      Canvas.Pen.Color := Colors.Accent;
      Canvas.RoundRect(R.Left + MulDiv(12, CurrentPPI, 96), Height - Bar - 1, R.Right - MulDiv(12, CurrentPPI, 96),
        Height - 1, Bar, Bar);
    end;
  end;
end;

procedure TIconTabs.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited;
  for I := 0 to Ord(High(TIconPage)) do
    if ItemRect(I).Contains(Point(X, Y)) then
      Index := I;
end;

procedure TIconTabs.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  I, Hot: Integer;
begin
  inherited;
  Hot := -1;
  for I := 0 to Ord(High(TIconPage)) do
    if ItemRect(I).Contains(Point(X, Y)) then
      Hot := I;
  if Hot <> FHot then
  begin
    FHot := Hot;
    Invalidate;
  end;
end;

procedure TIconTabs.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  if FHot >= 0 then
  begin
    FHot := -1;
    Invalidate;
  end;
end;

{ TPathPreview }

procedure TPathPreview.Paint;
var
  Colors: TDesignColors;
  R, Big: TRect;
  X, Side, I: Integer;
  Space: TRectF;
const
  Small: array[0..2] of Integer = (16, 20, 24);

  procedure DrawIcon(const ABox: TRect);
  begin
    DrawIconPathGdi(Canvas.Handle, FPath, Space, ABox, Colors.Text);
    if (FAccentPath <> nil) and not FAccentPath.IsEmpty then
      DrawIconPathGdi(Canvas.Handle, FAccentPath, Space, ABox, Colors.Accent);
  end;

begin
  Colors := DesignColors;
  R := ClientRect;
  Canvas.Brush.Color := Colors.Window;
  Canvas.Pen.Color := Colors.Line;
  Canvas.RoundRect(R.Left, R.Top, R.Right, R.Bottom, MulDiv(8, CurrentPPI, 96), MulDiv(8, CurrentPPI, 96));
  if (FPath = nil) or FPath.IsEmpty then
    Exit;
  // Without a view box the two layers are fitted together, as the controls do.
  Space := FViewBox;
  if ((Space.Width <= 0) or (Space.Height <= 0)) and (FAccentPath <> nil) and not FAccentPath.IsEmpty then
    Space := TRectF.Union(FPath.GetBounds, FAccentPath.GetBounds);
  // The icon at 96 px with its view box outlined, then the sizes of the controls.
  Side := MulDiv(96, CurrentPPI, 96);
  Big := TRect.Create(R.Left + MulDiv(16, CurrentPPI, 96), R.Top + (R.Height - Side) div 2, 0, 0);
  Big.Right := Big.Left + Side;
  Big.Bottom := Big.Top + Side;
  Canvas.Pen.Color := BlendColor(Colors.Window, Colors.Line, 0.6);
  Canvas.Pen.Style := psDot;
  Canvas.Brush.Style := bsClear;
  Canvas.Rectangle(Big.Left - 1, Big.Top - 1, Big.Right + 1, Big.Bottom + 1);
  Canvas.Pen.Style := psSolid;
  Canvas.Brush.Style := bsSolid;
  DrawIcon(Big);
  X := Big.Right + MulDiv(24, CurrentPPI, 96);
  for I := Low(Small) to High(Small) do
  begin
    Side := MulDiv(Small[I], CurrentPPI, 96);
    DrawIcon(TRect.Create(X, R.Top + (R.Height - Side) div 2, X + Side, R.Top + (R.Height - Side) div 2 + Side));
    Inc(X, Side + MulDiv(16, CurrentPPI, 96));
  end;
end;

{ TGlyphGrid }

procedure TGlyphGrid.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  C, R: Integer;
begin
  inherited;
  MouseToCell(X, Y, C, R);
  if (C <> FHotCol) or (R <> FHotRow) then
  begin
    // Only the cell left and the cell entered: a whole repaint flickers.
    if (FHotCol >= 0) and (FHotRow >= 0) then
      InvalidateCell(FHotCol, FHotRow);
    FHotCol := C;
    FHotRow := R;
    if (C >= 0) and (R >= 0) then
      InvalidateCell(C, R);
  end;
end;

procedure TGlyphGrid.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  if (FHotCol >= 0) and (FHotRow >= 0) then
    InvalidateCell(FHotCol, FHotRow);
  FHotCol := -1;
  FHotRow := -1;
end;

{ TGlyphPreview }

procedure TGlyphPreview.Paint;
var
  Colors: TDesignColors;
  R: TRect;
begin
  Colors := DesignColors;
  R := ClientRect;
  Canvas.Brush.Color := Colors.Window;
  Canvas.Pen.Color := Colors.Line;
  Canvas.RoundRect(R.Left, R.Top, R.Right, R.Bottom, ScaleValue(8), ScaleValue(8));
  if FGlyph = '' then
    Exit;
  Canvas.Font.Name := FFontName;
  Canvas.Font.Height := -MulDiv(R.Height, 55, 100);
  Canvas.Font.Color := Colors.Text;
  Canvas.Brush.Style := bsClear;
  DrawText(Canvas.Handle, PChar(FGlyph), Length(FGlyph), R,
    DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  if FAccentGlyph <> '' then
  begin
    // The layer glyph on the same cell, in the accent color.
    Canvas.Font.Color := Colors.Accent;
    DrawText(Canvas.Handle, PChar(FAccentGlyph), Length(FAccentGlyph), R,
      DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  end;
end;

{ TGlyphPicker }

function TGlyphPicker.S(const AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, CurrentPPI, 96);
end;

constructor TGlyphPicker.CreatePicker(const ACurrent: string; const ACurrentFont: string;
  const AAllowFont: Boolean);
begin
  CreateNew(nil);
  FAllowFont := AAllowFont;
  FImageIndex := -1;
  Caption := 'Select glyph';
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu];
  Position := poScreenCenter;
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  ClientWidth := S(PickerCols * PickerCell + 40);
  ClientHeight := S(600);
  Constraints.MinWidth := S(420);
  Constraints.MinHeight := S(360);
  BuildGlyphPage(Self, ACurrent, ACurrentFont);
  ApplyFont;
  ApplyDesignTheme(Self);
  BufferPaint;
  ApplyColors;
  FThemeNotifier := TDesignThemeNotifier.Register(Self, ThemeChanged);
end;

constructor TGlyphPicker.CreateIconPicker(const AIcon: TCWSFMXIcon;
  const AImages: FMX.ImgList.TCustomImageList; const AImageIndex: Integer;
  const AHasImageIndex: Boolean; const AOwnerName: string);
var
  P: TIconPage;
  Start: TIconPage;
begin
  CreateNew(nil);
  FIconMode := True;
  FAllowFont := True;
  FImageList := AImages;
  FHasImageIndex := AHasImageIndex;
  FImageIndex := AImageIndex;
  FSvgPath := TPathData.Create;
  FSvgAccentPath := TPathData.Create;
  FImageBitmaps := TObjectList<Vcl.Graphics.TBitmap>.Create(True);
  Caption := 'Select icon';
  BorderStyle := bsSizeable;
  BorderIcons := [biSystemMenu];
  Position := poScreenCenter;
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  ClientWidth := S(PickerCols * PickerCell + 40);
  ClientHeight := S(640);
  Constraints.MinWidth := S(520);
  Constraints.MinHeight := S(420);

  FTabs := TIconTabs.Create(Self);
  FTabs.Parent := Self;
  FTabs.Align := alTop;
  FTabs.Height := S(44);
  for P := Low(TIconPage) to High(TIconPage) do
  begin
    FPages[P] := TPanel.Create(Self);
    FPages[P].Parent := Self;
    FPages[P].Align := alClient;
    FPages[P].BevelOuter := bvNone;
    FPages[P].ParentBackground := False;
    FPages[P].Visible := False;
  end;

  BuildGlyphPage(FPages[ipGlyph], AIcon.Glyph, AIcon.FontFamily);
  BuildSvgPage;
  BuildImagePage(AOwnerName);

  // The page of the source the icon has now.
  if AIcon.HasGlyph then
    Start := ipGlyph
  else if AIcon.HasPath then
    Start := ipSvg
  else if AHasImageIndex and (AImageIndex >= 0) then
    Start := ipImage
  else
    Start := ipGlyph;
  FUpdating := True;
  try
    FAccentCustom.Text := GlyphToText(AIcon.AccentGlyph);
  finally
    FUpdating := False;
  end;
  if AIcon.HasPath then
  begin
    FUpdating := True;
    try
      if AIcon.HasAccentPath then
      begin
        // Both layers as an SVG document: black the path, blue the accent.
        FSvgText.Text := '<svg xmlns="http://www.w3.org/2000/svg"' +
          IfThen(AIcon.ViewBox <> '', ' viewBox="' + AIcon.ViewBox + '"', '') + '>' + sLineBreak +
          '  <path d="' + AIcon.PathData + '"/>' + sLineBreak +
          '  <path fill="#0078D4" d="' + AIcon.AccentPathData + '"/>' + sLineBreak + '</svg>';
        FSvgTwoTone.Checked := True;
      end
      else
        FSvgText.Text := AIcon.PathData;
      FViewBoxEdit.Text := AIcon.ViewBox;
    finally
      FUpdating := False;
    end;
    ParseSvg;
  end;

  ApplyFont;
  ApplyDesignTheme(Self);
  BufferPaint;
  ApplyColors;
  FThemeNotifier := TDesignThemeNotifier.Register(Self, ThemeChanged);
  FTabs.OnChange := TabChange;
  FTabs.Index := Ord(Start);
  ShowPage(Start);
end;

procedure TGlyphPicker.BuildGlyphPage(const AHost: TWinControl; const ACurrent, ACurrentFont: string);
var
  TopPanel, Bottom: TPanel;
  B: TButton;
  L: TLabel;
  I, X: Integer;
begin
  TopPanel := TPanel.Create(Self);
  TopPanel.Parent := AHost;
  TopPanel.Align := alTop;
  TopPanel.BevelOuter := bvNone;
  TopPanel.Height := S(92);
  TopPanel.Padding.SetBounds(S(16), S(12), S(16), S(8));
  TopPanel.ParentBackground := False;

  FPreview := TGlyphPreview.Create(Self);
  FPreview.Parent := TopPanel;
  FPreview.SetBounds(S(16), S(12), S(68), S(68));

  X := S(100);
  FFontBox := TComboBox.Create(Self);
  L := TLabel.Create(Self);
  L.Parent := TopPanel;
  L.Caption := 'Font';
  L.SetBounds(X, S(14), S(60), S(16));
  FFontBox.Parent := TopPanel;
  FFontBox.Style := csDropDownList;
  FFontBox.SetBounds(X + S(60), S(10), S(300), S(24));
  FFontBox.DropDownCount := 24;
  FFontBox.Items.Add('(default) ' + IconFontName);
  if FAllowFont then
    for I := 0 to Screen.Fonts.Count - 1 do
      if not Screen.Fonts[I].StartsWith('@') then
        FFontBox.Items.Add(Screen.Fonts[I]);
  FFontBox.ItemIndex := 0;
  if FAllowFont and (ACurrentFont <> '') and not SameText(ACurrentFont, IconFontName) then
  begin
    I := FFontBox.Items.IndexOf(ACurrentFont);
    if I < 0 then
      I := FFontBox.Items.Add(ACurrentFont); // not installed here: keep it
    FFontBox.ItemIndex := I;
  end;
  FFontBox.Enabled := FAllowFont;
  FFontBox.OnChange := FontChange;

  L := TLabel.Create(Self);
  L.Parent := TopPanel;
  L.Caption := 'Glyph';
  L.SetBounds(X, S(50), S(60), S(16));
  FCustom := TEdit.Create(Self);
  FCustom.Parent := TopPanel;
  FCustom.SetBounds(X + S(60), S(46), S(120), S(24));
  FCustom.ShowHint := True;
  FCustom.Hint := 'One character (typed or pasted) or its hex code' + sLineBreak +
    '(E72D, U+1F600, 0xE72D). Empty = no glyph.';
  FCustom.OnChange := CustomChange;
  L := TLabel.Create(Self);
  L.Parent := TopPanel;
  L.Caption := 'type a character or a hex code, or pick one below';
  L.SetBounds(X + S(190), S(50), S(300), S(16));
  L.Tag := 1; // subtle text

  if FIconMode then
  begin
    // Accent layer: a glyph of the same font over the glyph, in the accent color.
    TopPanel.Height := S(124);
    L := TLabel.Create(Self);
    L.Parent := TopPanel;
    L.Caption := 'Accent';
    L.SetBounds(X, S(86), S(60), S(16));
    FAccentCustom := TEdit.Create(Self);
    FAccentCustom.Parent := TopPanel;
    FAccentCustom.SetBounds(X + S(60), S(82), S(120), S(24));
    FAccentCustom.ShowHint := True;
    FAccentCustom.Hint := 'Accent layer of a two-tone icon: a glyph of the same font drawn' + sLineBreak +
      'over the glyph in the accent color of the theme. Empty = one color.';
    FAccentCustom.OnChange := AccentChange;
    FPickAccent := TCheckBox.Create(Self);
    FPickAccent.Parent := TopPanel;
    FPickAccent.Caption := 'Grid picks the accent';
    FPickAccent.SetBounds(X + S(190), S(84), S(200), S(20));
    FPickAccent.OnClick := PickAccentClick;
  end;

  Bottom := TPanel.Create(Self);
  Bottom.Parent := Self;
  Bottom.Align := alBottom;
  Bottom.Height := S(52);
  Bottom.BevelOuter := bvNone;
  Bottom.ParentBackground := False;

  FInfo := TLabel.Create(Self);
  FInfo.Parent := Bottom;
  FInfo.SetBounds(S(16), S(18), S(360), S(16));
  FInfo.Tag := 1;

  B := TButton.Create(Self);
  B.Parent := Bottom;
  B.Caption := 'OK';
  B.ModalResult := mrOk;
  B.Default := True;
  B.SetBounds(Bottom.Width - S(196), S(12), S(88), S(28));
  B.Anchors := [akRight, akTop];

  B := TButton.Create(Self);
  B.Parent := Bottom;
  B.Caption := 'Cancel';
  B.ModalResult := mrCancel;
  B.Cancel := True;
  B.SetBounds(Bottom.Width - S(100), S(12), S(88), S(28));
  B.Anchors := [akRight, akTop];

  FGrid := TGlyphGrid.Create(Self);
  FGrid.Parent := AHost;
  FGrid.Align := alClient;
  FGrid.AlignWithMargins := True;
  FGrid.Margins.SetBounds(S(16), 0, S(16), 0);
  FGrid.BorderStyle := bsNone;
  FGrid.FixedCols := 0;
  FGrid.FixedRows := 0;
  FGrid.ColCount := PickerCols;
  FGrid.DefaultColWidth := S(PickerCell);
  FGrid.DefaultRowHeight := S(PickerCell);
  FGrid.GridLineWidth := 0;
  FGrid.DefaultDrawing := False;
  FGrid.Options := [goThumbTracking];
  FGrid.Font.Size := 15;
  FGrid.FHotCol := -1;
  FGrid.FHotRow := -1;
  FGrid.OnDrawCell := GridDrawCell;
  FGrid.OnSelectCell := GridSelectCell;
  FGrid.OnDblClick := GridDblClick;

  FUpdating := True;
  try
    FCustom.Text := GlyphToText(ACurrent);
  finally
    FUpdating := False;
  end;
end;

procedure TGlyphPicker.BuildSvgPage;
var
  Page, Bar: TPanel;
  B: TButton;
  L: TLabel;
  X: Integer;

  function AddButton(const ACaption: string; const AWidth: Integer; const AClick: TNotifyEvent): TButton;
  begin
    Result := TButton.Create(Self);
    Result.Parent := Bar;
    Result.Caption := ACaption;
    Result.SetBounds(X, S(8), S(AWidth), S(28));
    Result.OnClick := AClick;
    Inc(X, S(AWidth) + S(8));
  end;

begin
  Page := FPages[ipSvg];
  Page.Padding.SetBounds(S(16), S(12), S(16), S(8));

  FSvgPreview := TPathPreview.Create(Self);
  FSvgPreview.Parent := Page;
  FSvgPreview.Align := alTop;
  FSvgPreview.Height := S(128);
  FSvgPreview.FPath := FSvgPath;
  FSvgPreview.FAccentPath := FSvgAccentPath;

  Bar := TPanel.Create(Self);
  Bar.Parent := Page;
  Bar.Align := alTop;
  Bar.Top := S(200);
  Bar.Height := S(92);
  Bar.BevelOuter := bvNone;
  Bar.ParentBackground := False;
  X := 0;
  B := AddButton('Load SVG file...', 120, LoadSvgClick);
  B.Hint := 'Takes every filled shape of the file (path, rect, circle, ellipse,' + sLineBreak +
    'polygon, polyline) with its transforms, in the view box of the file.';
  B.ShowHint := True;
  AddButton('Paste', 80, PasteSvgClick);
  AddButton('Clear', 80, ClearSvgClick);
  L := TLabel.Create(Self);
  L.Parent := Bar;
  L.Caption := 'View box';
  L.SetBounds(X + S(8), S(14), S(60), S(16));
  FViewBoxEdit := TEdit.Create(Self);
  FViewBoxEdit.Parent := Bar;
  FViewBoxEdit.SetBounds(X + S(72), S(10), S(130), S(24));
  FViewBoxEdit.ShowHint := True;
  FViewBoxEdit.Hint := 'Space of the path, "left top width height" (0 0 24 24 for the' + sLineBreak +
    'Fluent System Icons). Empty: the outline fills the icon box.';
  FViewBoxEdit.OnChange := ViewBoxChange;
  FSvgTwoTone := TCheckBox.Create(Self);
  FSvgTwoTone.Parent := Bar;
  FSvgTwoTone.Caption := 'Two-tone: colored shapes become the accent layer';
  FSvgTwoTone.SetBounds(0, S(44), S(420), S(20));
  FSvgTwoTone.ShowHint := True;
  FSvgTwoTone.Hint := 'Black, white, gray and uncolored shapes: the color of the control.' + sLineBreak +
    'Shapes in a color (blue, #0078D4, rgb(), ...): the accent color of the theme.';
  FSvgTwoTone.OnClick := TwoToneClick;
  FSvgInfo := TLabel.Create(Self);
  FSvgInfo.Parent := Bar;
  FSvgInfo.SetBounds(0, S(68), S(600), S(16));
  FSvgInfo.Tag := 1;
  FSvgInfo.Anchors := [akLeft, akTop, akRight];

  FSvgText := TMemo.Create(Self);
  FSvgText.Parent := Page;
  FSvgText.Align := alClient;
  FSvgText.ScrollBars := ssVertical;
  FSvgText.WordWrap := True;
  FSvgText.Font.Name := 'Consolas';
  FSvgText.Font.Size := 9;
  FSvgText.OnChange := SvgTextChange;
  // Bar above the memo: alTop controls stack in their Top order.
  Bar.Top := FSvgPreview.Top + FSvgPreview.Height + 1;
  ParseSvg;
end;

procedure TGlyphPicker.BuildImagePage(const AOwnerName: string);
var
  Page: TPanel;
  L: TLabel;
begin
  Page := FPages[ipImage];
  Page.Padding.SetBounds(S(16), S(12), S(16), S(8));
  if not FHasImageIndex or (FImageList = nil) or (FImageList.Count = 0) then
  begin
    L := TLabel.Create(Self);
    L.Parent := Page;
    L.Align := alTop;
    L.WordWrap := True;
    L.Tag := 1;
    if not FHasImageIndex then
      L.Caption := AOwnerName + ' has no ImageIndex: its icon is the glyph or the path only.'
    else if FImageList = nil then
      L.Caption := 'No image list: set Images of ' + AOwnerName + ' (or of the control it belongs to) first.'
    else
      L.Caption := 'The image list of ' + AOwnerName + ' is empty.';
    Exit;
  end;
  L := TLabel.Create(Self);
  L.Parent := Page;
  L.Align := alTop;
  L.Caption := FImageList.Name + ': the first cell is "no picture". A picture is used when the icon has no glyph and no path.';
  L.Tag := 1;
  L.AlignWithMargins := True;
  L.Margins.SetBounds(0, 0, 0, S(8));
  LoadImageBitmaps;
  FImageGrid := TGlyphGrid.Create(Self);
  FImageGrid.Parent := Page;
  FImageGrid.Align := alClient;
  FImageGrid.BorderStyle := bsNone;
  FImageGrid.FixedCols := 0;
  FImageGrid.FixedRows := 0;
  FImageGrid.ColCount := ImageCols;
  FImageGrid.DefaultColWidth := S(ImageCell);
  FImageGrid.DefaultRowHeight := S(ImageCell);
  FImageGrid.GridLineWidth := 0;
  FImageGrid.DefaultDrawing := False;
  FImageGrid.Options := [goThumbTracking];
  FImageGrid.RowCount := Max(1, (FImageList.Count + 1 + ImageCols - 1) div ImageCols);
  FImageGrid.FHotCol := -1;
  FImageGrid.FHotRow := -1;
  FImageGrid.OnDrawCell := ImageDrawCell;
  FImageGrid.OnSelectCell := ImageSelectCell;
  FImageGrid.OnDblClick := ImageDblClick;
  FUpdating := True;
  try
    FImageGrid.Col := (FImageIndex + 1) mod ImageCols;
    FImageGrid.Row := (FImageIndex + 1) div ImageCols;
  finally
    FUpdating := False;
  end;
end;

procedure TGlyphPicker.LoadImageBitmaps;
var
  I, Y, Side: Integer;
  Src: FMX.Graphics.TBitmap;
  Data: FMX.Graphics.TBitmapData;
  Bmp: Vcl.Graphics.TBitmap;
begin
  // Pictures of the FMX image list as 32-bit premultiplied VCL bitmaps.
  Side := S(32);
  for I := 0 to FImageList.Count - 1 do
  begin
    Bmp := nil;
    try
      Src := FImageList.Bitmap(TSizeF.Create(Side, Side), I);
      if (Src <> nil) and not Src.IsEmpty and Src.Map(TMapAccess.Read, Data) then
      try
        Bmp := Vcl.Graphics.TBitmap.Create;
        Bmp.PixelFormat := pf32bit;
        Bmp.SetSize(Src.Width, Src.Height);
        for Y := 0 to Src.Height - 1 do
          Move(Data.GetScanline(Y)^, Bmp.ScanLine[Y]^, Src.Width * 4);
        Bmp.AlphaFormat := afPremultiplied;
      finally
        Src.Unmap(Data);
      end;
    except
      FreeAndNil(Bmp);
    end;
    FImageBitmaps.Add(Bmp);
  end;
end;

function TGlyphPicker.ImageAt(ACol, ARow: Integer): Integer;
var
  I: Integer;
begin
  // Cell 0 is "no picture" (-1).
  I := ARow * ImageCols + ACol;
  if (ACol < 0) or (ARow < 0) or (FImageList = nil) or (I > FImageList.Count) then
    Result := -2
  else
    Result := I - 1;
end;

procedure TGlyphPicker.ImageDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect;
  State: TGridDrawState);
var
  C: Vcl.Graphics.TCanvas;
  Colors: TDesignColors;
  Index: Integer;
  Box: TRect;
  Bmp: Vcl.Graphics.TBitmap;
  Text: string;
begin
  Colors := DesignColors;
  C := FImageGrid.Canvas;
  C.Brush.Color := Colors.Window;
  C.FillRect(Rect);
  Index := ImageAt(ACol, ARow);
  if Index = -2 then
    Exit;
  Box := Rect;
  InflateRect(Box, -S(3), -S(3));
  if Index = FImageIndex then
  begin
    C.Brush.Color := Colors.Selected;
    C.Pen.Color := Colors.Selected;
    C.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, S(6), S(6));
  end
  else if (ACol = FImageGrid.FHotCol) and (ARow = FImageGrid.FHotRow) then
  begin
    C.Brush.Color := Colors.Hover;
    C.Pen.Color := Colors.Hover;
    C.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, S(6), S(6));
  end;
  if Index = -1 then
  begin
    C.Font.Name := 'Segoe UI';
    C.Font.Height := -S(12);
    if Index = FImageIndex then
      C.Font.Color := Colors.SelectedText
    else
      C.Font.Color := Colors.SubtleText;
    C.Brush.Style := bsClear;
    Text := 'none';
    DrawText(C.Handle, PChar(Text), Length(Text), Rect, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    C.Brush.Style := bsSolid;
    Exit;
  end;
  if Index < FImageBitmaps.Count then
  begin
    Bmp := FImageBitmaps[Index];
    if Bmp <> nil then
      C.Draw(Rect.Left + (Rect.Width - Bmp.Width) div 2, Rect.Top + (Rect.Height - Bmp.Height) div 2, Bmp);
  end;
end;

procedure TGlyphPicker.ImageSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);
var
  Index: Integer;
begin
  Index := ImageAt(ACol, ARow);
  CanSelect := (Index <> -2) or FUpdating;
  if (Index <> -2) and not FUpdating then
  begin
    FImageIndex := Index;
    FImageGrid.Invalidate;
  end;
end;

procedure TGlyphPicker.ImageDblClick(Sender: TObject);
begin
  if ImageAt(FImageGrid.Col, FImageGrid.Row) <> -2 then
    ModalResult := mrOk;
end;

procedure TGlyphPicker.TabChange(Sender: TObject);
begin
  ShowPage(TIconPage(FTabs.Index));
end;

procedure TGlyphPicker.ShowPage(const APage: TIconPage);
var
  P: TIconPage;
begin
  for P := Low(TIconPage) to High(TIconPage) do
    FPages[P].Visible := P = APage;
  case APage of
    ipGlyph:
      UpdatePreview;
    ipSvg:
      ParseSvg;
    ipImage:
      if FImageList <> nil then
        FInfo.Caption := Format('%s   ·   picture %d', [FImageList.Name, FImageIndex])
      else
        FInfo.Caption := '';
  end;
end;

function TGlyphPicker.Page: TIconPage;
begin
  if FIconMode then
    Result := TIconPage(FTabs.Index)
  else
    Result := ipGlyph;
end;

procedure TGlyphPicker.ParseSvg;
var
  Text: string;
  Info: TCWSFMXSvgInfo;
  VB: TRectF;
  Fmt: TFormatSettings;
begin
  if FSvgText = nil then
    Exit;
  Text := Trim(FSvgText.Text);
  FSvgPath.Clear;
  FSvgAccentPath.Clear;
  FSvgValid := False;
  Fmt := TFormatSettings.Invariant;
  if Text = '' then
    FSvgInfo.Caption := 'Load or paste an SVG file, or paste the path data of an icon (the d attribute).'
  else if Text.StartsWith('<') then
  begin
    if FSvgTwoTone.Checked then
      FSvgValid := SvgToPath(Text, FSvgPath, FSvgAccentPath, scmTwoTone, Info)
    else
      FSvgValid := SvgToPath(Text, FSvgPath, Info);
    if FSvgValid then
    begin
      // The view box of the file, unless one was typed for it.
      if not TryStringToViewBox(FViewBoxEdit.Text, VB) then
      begin
        FUpdating := True;
        try
          FViewBoxEdit.Text := ViewBoxToString(Info.ViewBox);
        finally
          FUpdating := False;
        end;
      end;
      FSvgInfo.Caption := Format('SVG: %d shape(s) taken', [Info.ShapeCount]);
      if Info.StrokeCount > 0 then
        FSvgInfo.Caption := FSvgInfo.Caption + Format(' (%d stroke(s) outlined)', [Info.StrokeCount]);
      if Info.SkippedCount > 0 then
        FSvgInfo.Caption := FSvgInfo.Caption + Format(', %d left out (no fill or stroke, text or image)', [Info.SkippedCount]);
      if FSvgTwoTone.Checked then
        FSvgInfo.Caption := FSvgInfo.Caption + Format('; %d in the accent layer (colored shapes).',
          [Info.AccentShapeCount])
      else
        FSvgInfo.Caption := FSvgInfo.Caption + '. Drawn in the color of the control (colors of the file are ignored).';
    end
    else
      FSvgInfo.Caption := 'No filled or stroked shape found.';
  end
  else
  begin
    FSvgValid := SvgPathDataToPath(Text, FSvgPath);
    if FSvgValid then
      FSvgInfo.Caption := Format('Path data: %d points.', [FSvgPath.Count])
    else
      FSvgInfo.Caption := 'This is not valid SVG path data.';
  end;
  if not TryStringToViewBox(FViewBoxEdit.Text, FSvgViewBox) then
    FSvgViewBox := TRectF.Empty;
  if not FSvgValid then
  begin
    FSvgPath.Clear;
    FSvgAccentPath.Clear;
  end;
  FSvgPreview.FViewBox := FSvgViewBox;
  FSvgPreview.Invalidate;
  if FInfo <> nil then
    if FSvgValid then
      FInfo.Caption := 'Vector path   ·   view box ' + IfThen(ViewBoxToString(FSvgViewBox) = '', 'fitted to the outline',
        ViewBoxToString(FSvgViewBox))
    else
      FInfo.Caption := 'no path';
end;

procedure TGlyphPicker.SvgTextChange(Sender: TObject);
begin
  if FUpdating then
    Exit;
  // A new document brings its own view box.
  if Trim(FSvgText.Text).StartsWith('<') then
  begin
    FUpdating := True;
    try
      FViewBoxEdit.Text := '';
    finally
      FUpdating := False;
    end;
  end;
  ParseSvg;
end;

procedure TGlyphPicker.ViewBoxChange(Sender: TObject);
begin
  if not FUpdating then
    ParseSvg;
end;

procedure TGlyphPicker.TwoToneClick(Sender: TObject);
begin
  if not FUpdating then
    ParseSvg;
end;

procedure TGlyphPicker.AccentChange(Sender: TObject);
begin
  if FUpdating then
    Exit;
  if FPickAccent.Checked and (SelectedAccentGlyph <> '') then
    SelectCode(CodeOf(SelectedAccentGlyph));
  UpdatePreview;
  FGrid.Invalidate;
end;

procedure TGlyphPicker.PickAccentClick(Sender: TObject);
begin
  // The selection of the grid follows the glyph it now sets.
  if GridGlyph <> '' then
    SelectCode(CodeOf(GridGlyph));
  FGrid.Invalidate;
end;

function TGlyphPicker.GridGlyph: string;
begin
  if (FPickAccent <> nil) and FPickAccent.Checked then
    Result := SelectedAccentGlyph
  else
    Result := SelectedGlyph;
end;

function TGlyphPicker.SelectedAccentGlyph: string;
begin
  if FAccentCustom = nil then
    Result := ''
  else
    Result := TextToGlyph(FAccentCustom.Text);
end;

procedure TGlyphPicker.LoadSvgClick(Sender: TObject);
var
  Dialog: TOpenDialog;
  Lines: TStringList;
begin
  Dialog := TOpenDialog.Create(Self);
  Lines := TStringList.Create;
  try
    Dialog.Filter := 'SVG files (*.svg)|*.svg|All files (*.*)|*.*';
    Dialog.Options := Dialog.Options + [ofFileMustExist];
    if not Dialog.Execute(Handle) then
      Exit;
    Lines.LoadFromFile(Dialog.FileName, TEncoding.UTF8);
    FSvgText.Text := Lines.Text;
  finally
    Lines.Free;
    Dialog.Free;
  end;
end;

procedure TGlyphPicker.PasteSvgClick(Sender: TObject);
begin
  if Clipboard.HasFormat(CF_UNICODETEXT) then
    FSvgText.Text := Clipboard.AsText;
end;

procedure TGlyphPicker.ClearSvgClick(Sender: TObject);
begin
  FUpdating := True;
  try
    FViewBoxEdit.Text := '';
  finally
    FUpdating := False;
  end;
  FSvgText.Text := '';
end;

destructor TGlyphPicker.Destroy;
begin
  UnregisterThemeNotifier(FThemeNotifier);
  inherited;
  FImageBitmaps.Free;
  FSvgAccentPath.Free;
  FSvgPath.Free;
end;

procedure TGlyphPicker.ApplyColors;
var
  Colors: TDesignColors;
  I: Integer;
begin
  Colors := DesignColors;
  Color := Colors.Panel;
  FGrid.Color := Colors.Window;
  if FImageGrid <> nil then
    FImageGrid.Color := Colors.Window;
  for I := 0 to ComponentCount - 1 do
    if Components[I] is TLabel then
      if TLabel(Components[I]).Tag = 1 then
        TLabel(Components[I]).Font.Color := Colors.SubtleText
      else
        TLabel(Components[I]).Font.Color := Colors.PanelText
    else if Components[I] is TPanel then
      TPanel(Components[I]).Color := Colors.Panel;
  Invalidate;
end;

procedure TGlyphPicker.BufferPaint;
var
  I: Integer;
begin
  // The panels paint their labels, the grids every glyph: painted straight to
  // the screen they flicker on each hover. The edit boxes and buttons keep
  // direct painting (buffered, the themed ones lose their borders).
  for I := 0 to ComponentCount - 1 do
    if (Components[I] is TWinControl) and not ((Components[I] is TPanel) or
      (Components[I] is TCustomGrid) or (Components[I] is TCustomControl)) then
      TWinControl(Components[I]).ParentDoubleBuffered := False;
  for I := 0 to ComponentCount - 1 do
    if (Components[I] is TPanel) or (Components[I] is TCustomGrid) or
      (Components[I] is TGlyphPreview) or (Components[I] is TPathPreview) or (Components[I] is TIconTabs) then
      TWinControl(Components[I]).DoubleBuffered := True;
end;

procedure TGlyphPicker.ThemeChanged(Sender: TObject);
begin
  ApplyDesignTheme(Self);
  ApplyColors;
end;

procedure TGlyphPicker.ApplyFont;
begin
  if FFontBox.ItemIndex <= 0 then
    FFontName := IconFontName
  else
    FFontName := FFontBox.Items[FFontBox.ItemIndex];
  FGrid.Font.Name := FFontName;
  FPreview.FFontName := FFontName;
  LoadCodes;
  FGrid.RowCount := Max(1, (Length(FCodes) + PickerCols - 1) div PickerCols);
  FGrid.Invalidate;
  CustomChange(nil);
end;

procedure TGlyphPicker.LoadCodes;
var
  DC: HDC;
  OldFont: HFONT;
  F: TFont;
  Code, R, I: Integer;
  Ch: Char;
  Index: Word;
  List: TList<Integer>;
  Size: DWORD;
  Ranges: PGlyphSet;
  Range: ^TWCRange;
begin
  { An icon font: its private use area, where GetGlyphIndices drops the codes
    the font does not have. Any other font: every character it has. }
  List := TList<Integer>.Create;
  F := TFont.Create;
  DC := CreateCompatibleDC(0);
  try
    F.Name := FFontName;
    F.Size := 12;
    OldFont := SelectObject(DC, F.Handle);
    if IsIconFont(FFontName) then
    begin
      for Code := $E700 to $F8FF do
      begin
        Ch := Char(Code);
        if (GetGlyphIndicesW(DC, @Ch, 1, @Index, GGI_MARK_NONEXISTING_GLYPHS) = 1) and (Index <> $FFFF) then
          List.Add(Code);
      end;
    end
    else
    begin
      Size := GetFontUnicodeRanges(DC, nil);
      if Size > 0 then
      begin
        GetMem(Ranges, Size);
        try
          if GetFontUnicodeRanges(DC, Ranges) > 0 then
            for R := 0 to Integer(Ranges.cRanges) - 1 do
            begin
              Range := @Ranges.ranges[0];
              Inc(Range, R);
              for I := 0 to Word(Range.cGlyphs) - 1 do
              begin
                Code := Ord(Range.wcLow) + I;
                if (Code > 32) and not ((Code >= $7F) and (Code <= $A0)) and
                  not ((Code >= $D800) and (Code <= $DFFF)) and (Code <= $FFFF) then
                  List.Add(Code);
              end;
            end;
        finally
          FreeMem(Ranges);
        end;
      end;
    end;
    SelectObject(DC, OldFont);
    FCodes := List.ToArray;
  finally
    DeleteDC(DC);
    F.Free;
    List.Free;
  end;
end;

function TGlyphPicker.CodeAt(ACol, ARow: Integer): Integer;
var
  I: Integer;
begin
  I := ARow * PickerCols + ACol;
  if (ACol >= 0) and (ARow >= 0) and (I < Length(FCodes)) then
    Result := FCodes[I]
  else
    Result := 0;
end;

procedure TGlyphPicker.SelectCode(const ACode: Integer);
var
  I: Integer;
begin
  FUpdating := True;
  try
    for I := 0 to High(FCodes) do
      if FCodes[I] = ACode then
      begin
        FGrid.Col := I mod PickerCols;
        FGrid.Row := I div PickerCols;
        Break;
      end;
  finally
    FUpdating := False;
  end;
end;

procedure TGlyphPicker.UpdatePreview;
var
  Glyph: string;
begin
  Glyph := SelectedGlyph;
  FPreview.FGlyph := Glyph;
  FPreview.FAccentGlyph := '';
  if Glyph <> '' then
    FPreview.FAccentGlyph := SelectedAccentGlyph;
  FPreview.FFontName := FFontName;
  FPreview.Invalidate;
  if Glyph = '' then
    FInfo.Caption := FFontName + '   ·   no glyph'
  else
    FInfo.Caption := Format('%s   ·   U+%s', [FFontName, GlyphToHex(Glyph)]);
  if FPreview.FAccentGlyph <> '' then
    FInfo.Caption := FInfo.Caption + Format('   ·   accent U+%s', [GlyphToHex(FPreview.FAccentGlyph)]);
end;

procedure TGlyphPicker.GridDrawCell(Sender: TObject; ACol, ARow: Integer; Rect: TRect;
  State: TGridDrawState);
var
  Code: Integer;
  Text: string;
  C: TCanvas;
  Colors: TDesignColors;
  Box: TRect;
  Selected: Boolean;
begin
  Colors := DesignColors;
  C := FGrid.Canvas;
  { Set here, not on the grid: the IDE theme (ApplyTheme) replaces the fonts
    of the controls with its own UI font, which has no icons. }
  C.Font.Name := FFontName;
  C.Font.Height := -S(PickerCell * 45 div 100);
  C.Brush.Color := Colors.Window;
  C.FillRect(Rect);
  Code := CodeAt(ACol, ARow);
  if Code = 0 then
    Exit;
  Box := Rect;
  InflateRect(Box, -S(2), -S(2));
  Selected := (ACol = FGrid.Col) and (ARow = FGrid.Row) and (GridGlyph <> '') and
    (Char.ConvertFromUtf32(Code) = GridGlyph);
  if Selected then
  begin
    C.Brush.Color := Colors.Selected;
    C.Pen.Color := Colors.Selected;
    C.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, S(6), S(6));
    C.Font.Color := Colors.SelectedText;
  end
  else
  begin
    if (ACol = FGrid.FHotCol) and (ARow = FGrid.FHotRow) then
    begin
      C.Brush.Color := Colors.Hover;
      C.Pen.Color := Colors.Hover;
      C.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, S(6), S(6));
    end;
    C.Font.Color := Colors.Text;
  end;
  Text := Char.ConvertFromUtf32(Code);
  C.Brush.Style := bsClear;
  DrawText(C.Handle, PChar(Text), Length(Text), Rect, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  C.Brush.Style := bsSolid;
end;

procedure TGlyphPicker.GridSelectCell(Sender: TObject; ACol, ARow: Integer; var CanSelect: Boolean);
var
  Code: Integer;
begin
  Code := CodeAt(ACol, ARow);
  CanSelect := (Code <> 0) or FUpdating; // SelectCode moves Col, then Row
  if (Code <> 0) and not FUpdating then
  begin
    FUpdating := True;
    try
      if (FPickAccent <> nil) and FPickAccent.Checked then
        FAccentCustom.Text := IntToHex(Code, 4)
      else
        FCustom.Text := IntToHex(Code, 4);
    finally
      FUpdating := False;
    end;
    UpdatePreview;
    FGrid.Invalidate;
  end;
end;

procedure TGlyphPicker.GridDblClick(Sender: TObject);
begin
  if CodeAt(FGrid.Col, FGrid.Row) <> 0 then
    ModalResult := mrOk;
end;

procedure TGlyphPicker.FontChange(Sender: TObject);
begin
  ApplyFont;
end;

procedure TGlyphPicker.CustomChange(Sender: TObject);
var
  Glyph: string;
begin
  if FUpdating then
    Exit;
  Glyph := GridGlyph;
  if Glyph <> '' then
    SelectCode(CodeOf(Glyph));
  UpdatePreview;
  FGrid.Invalidate;
end;

function TGlyphPicker.SelectedGlyph: string;
begin
  Result := TextToGlyph(FCustom.Text);
end;

function TGlyphPicker.SelectedFont: string;
begin
  if not FAllowFont or (FFontBox.ItemIndex <= 0) then
    Result := ''
  else
    Result := FFontBox.Items[FFontBox.ItemIndex];
end;

function PickGlyph(const ACurrent, ACurrentFont: string; out AGlyph, AFont: string;
  const AAllowFont: Boolean): Boolean;
var
  Picker: TGlyphPicker;
begin
  RegisterThemedForm(TGlyphPicker);
  Picker := TGlyphPicker.CreatePicker(ACurrent, ACurrentFont, AAllowFont);
  try
    Result := Picker.ShowModal = mrOk;
    if Result then
    begin
      AGlyph := Picker.SelectedGlyph;
      AFont := Picker.SelectedFont;
    end;
  finally
    Picker.Free;
  end;
end;

{ TCWSFMXGlyphProperty }

function FontPropOf(const AObject: TPersistent): PPropInfo;
begin
  if AObject is TCWSFMXIcon then
    Result := GetPropInfo(AObject, 'FontFamily')
  else
    Result := GetPropInfo(AObject, 'GlyphFontFamily');
  if (Result <> nil) and ((Result.PropType^.Kind <> tkUString) or (Result.SetProc = nil)) then
    Result := nil;
end;

function TCWSFMXGlyphProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paDialog, paRevertable, paMultiSelect];
end;

function TCWSFMXGlyphProperty.GetValue: string;
begin
  Result := GlyphToText(GetStrValue);
end;

procedure TCWSFMXGlyphProperty.SetValue(const Value: string);
begin
  SetStrValue(TextToGlyph(Value));
end;

procedure TCWSFMXGlyphProperty.Edit;
var
  Glyph, FontName, CurrentFont: string;
  Info: PPropInfo;
  I: Integer;
  HasFont: Boolean;
begin
  Info := FontPropOf(GetComponent(0));
  HasFont := Info <> nil;
  CurrentFont := '';
  if HasFont then
    CurrentFont := GetStrProp(GetComponent(0), Info);
  if not PickGlyph(GetStrValue, CurrentFont, Glyph, FontName, HasFont) then
    Exit;
  if HasFont then
    for I := 0 to PropCount - 1 do
    begin
      Info := FontPropOf(GetComponent(I));
      if Info <> nil then
        SetStrProp(GetComponent(I), Info, FontName);
    end;
  SetStrValue(Glyph); // tells the designer of both changes
end;

{ TCWSFMXGlyphFontProperty }

function TCWSFMXGlyphFontProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paValueList, paSortList, paRevertable, paMultiSelect];
end;

procedure TCWSFMXGlyphFontProperty.GetValues(Proc: TGetStrProc);
var
  I: Integer;
begin
  for I := 0 to Screen.Fonts.Count - 1 do
    if not Screen.Fonts[I].StartsWith('@') then
      Proc(Screen.Fonts[I]);
end;

{ TCWSFMXIconProperty }

/// <summary>The object that holds the ImageIndex of the icon: its owner, when
/// the owner publishes one.</summary>
function ImageIndexPropOf(const AIcon: TCWSFMXIcon): PPropInfo;
begin
  Result := nil;
  if AIcon.Owner = nil then
    Exit;
  Result := GetPropInfo(AIcon.Owner, 'ImageIndex');
  if (Result <> nil) and ((Result.PropType^.Kind <> tkInteger) or (Result.SetProc = nil)) then
    Result := nil;
end;

/// <summary>The image list that ImageIndex refers to: Images of the owner, or of
/// the control / collection / menu the owner belongs to.</summary>
function ImagesOf(const AIcon: TCWSFMXIcon): FMX.ImgList.TCustomImageList;
var
  O: TPersistent;
  Info: PPropInfo;
  Obj: TObject;
  Depth: Integer;
begin
  Result := nil;
  O := AIcon.Owner;
  Depth := 0;
  while (O <> nil) and (Depth < 10) do
  begin
    Info := GetPropInfo(O, 'Images');
    if (Info <> nil) and (Info.PropType^.Kind = tkClass) then
    begin
      Obj := GetObjectProp(O, Info);
      if Obj is FMX.ImgList.TCustomImageList then
        Exit(FMX.ImgList.TCustomImageList(Obj));
    end;
    if O is TFmxObject then
      O := TFmxObject(O).Parent
    else if O is TCollectionItem then
    begin
      if TCollectionItem(O).Collection <> nil then
        O := TPersistentAccess(TCollectionItem(O).Collection).GetOwner
      else
        O := nil;
    end
    else
      O := TPersistentAccess(O).GetOwner;
    Inc(Depth);
  end;
end;

function OwnerNameOf(const AIcon: TCWSFMXIcon): string;
begin
  if AIcon.Owner is TComponent then
    Result := TComponent(AIcon.Owner).Name
  else if AIcon.Owner <> nil then
    Result := AIcon.Owner.GetNamePath
  else
    Result := '';
  if Result = '' then
    Result := 'the item';
end;

function TCWSFMXIconProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paSubProperties, paDialog, paReadOnly, paMultiSelect];
end;

function TCWSFMXIconProperty.GetValue: string;
var
  Icon: TCWSFMXIcon;
begin
  Icon := TCWSFMXIcon(GetOrdValue);
  if Icon = nil then
    Exit('');
  if Icon.HasGlyph then
  begin
    Result := 'Glyph ' + GlyphToHex(Icon.Glyph);
    if Icon.FontFamily <> '' then
      Result := Result + ' (' + Icon.FontFamily + ')';
  end
  else if Icon.HasPath then
  begin
    Result := 'Path';
    if Icon.ViewBox <> '' then
      Result := Result + ' (' + Icon.ViewBox + ')';
  end
  else
    Result := '(none)';
  if Icon.HasAccent then
    Result := Result + ' + accent';
end;

procedure TCWSFMXIconProperty.Edit;
var
  Icon, Target: TCWSFMXIcon;
  Picker: TGlyphPicker;
  IndexInfo: PPropInfo;
  Index, I: Integer;
begin
  Icon := TCWSFMXIcon(GetOrdValue);
  if Icon = nil then
    Exit;
  IndexInfo := ImageIndexPropOf(Icon);
  if IndexInfo <> nil then
    Index := GetOrdProp(Icon.Owner, IndexInfo)
  else
    Index := -1;
  RegisterThemedForm(TGlyphPicker);
  Picker := TGlyphPicker.CreateIconPicker(Icon, ImagesOf(Icon), Index, IndexInfo <> nil, OwnerNameOf(Icon));
  try
    if Picker.ShowModal <> mrOk then
      Exit;
    if (Picker.Page = ipImage) and ((IndexInfo = nil) or (Picker.FImageGrid = nil)) then
      Exit;
    if (Picker.Page = ipSvg) and not Picker.SvgValid and (Trim(Picker.FSvgText.Text) <> '') then
      Exit;
    // The chosen source replaces the others on every selected object.
    for I := 0 to PropCount - 1 do
    begin
      Target := TCWSFMXIcon(GetOrdValueAt(I));
      if Target = nil then
        Continue;
      IndexInfo := ImageIndexPropOf(Target);
      Target.BeginUpdate;
      try
        case Picker.Page of
          ipGlyph:
            begin
              Target.Path.Clear;
              Target.AccentPath.Clear;
              Target.ViewBox := '';
              Target.Glyph := Picker.SelectedGlyph;
              if Picker.SelectedGlyph <> '' then
              begin
                Target.AccentGlyph := Picker.SelectedAccentGlyph;
                Target.FontFamily := Picker.SelectedFont;
              end
              else
              begin
                Target.AccentGlyph := '';
                Target.FontFamily := '';
              end;
            end;
          ipSvg:
            begin
              Target.Glyph := '';
              Target.AccentGlyph := '';
              Target.FontFamily := '';
              Target.Path := Picker.SvgPath;
              Target.AccentPath := Picker.SvgAccentPath;
              Target.ViewBox := ViewBoxToString(Picker.SvgViewBox);
            end;
          ipImage:
            Target.Clear;
        end;
      finally
        Target.EndUpdate;
      end;
      if IndexInfo <> nil then
        if Picker.Page = ipImage then
          SetOrdProp(Target.Owner, IndexInfo, Picker.ImageIndex)
        else if not Target.IsEmpty then
          SetOrdProp(Target.Owner, IndexInfo, -1);
    end;
    Modified;
  finally
    Picker.Free;
  end;
end;

end.
