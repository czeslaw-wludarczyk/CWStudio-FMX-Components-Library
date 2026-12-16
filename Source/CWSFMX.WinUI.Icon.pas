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

unit CWSFMX.WinUI.Icon;

{ The vector icon of every control of the library that shows an icon (button,
  menu item, navigation item, system menu item, title bar button, table view
  cell button).

  TCWSFMXIcon is the WinUI IconElement without the bitmap: one of

  - Glyph: one character of an icon font, Segoe Fluent Icons unless FontFamily
    names another installed font (FontIcon);
  - Path: a vector outline, for example imported from an SVG file (PathIcon).
    ViewBox is the coordinate space of the path ("0 0 24 24" for the Fluent
    System Icons): the path keeps its place inside it, so icons of one set
    line up. An empty ViewBox fits the outline itself into the icon box.

  Glyph wins over Path. Both are drawn in the color of the control state, like
  a WinUI icon, so they follow the theme. A picture from an image list is not
  part of the icon: the owner keeps its Images / ImageIndex and uses it when
  the icon is empty.

    Button1.Icon.Glyph := #$E74D;                             // Delete
    Button1.Icon.LoadFromSvgFile('C:\Icons\star_24_regular.svg');
    Button1.Icon.SetPathData('M12 2 L22 22 L2 22 Z', '0 0 24 24');

  OffsetX / OffsetY move the icon (dp) without moving anything else of the
  control, for a glyph or an SVG that is not centered in its own box:

    TitleBar.Buttons[0].Icon.OffsetY := -1;

  TWO-TONE ICONS (LAYERS)

  Like the icons of the Windows 11 context menu (the blue arrow of "Paste
  shortcut", the blue gear of "Display settings"), an icon has two layers:

  - the foreground layer: Glyph or Path, drawn in the color of the control
    state (as above);
  - the accent layer: AccentGlyph (a character of the same font, drawn on the
    same cell: Segoe Fluent Icons designs its layer glyphs to stack) or
    AccentPath (in the same ViewBox as Path), drawn over the foreground layer
    in the accent color of the theme (TCWSFMXPalette.IconAccentFill), so it
    follows the Windows accent color.

  The rule of the foreground layer picks the accent layer: with a Glyph the
  accent layer is AccentGlyph, with a Path it is AccentPath; the other one is
  kept but not drawn. The accent layer needs a foreground layer: IsEmpty looks
  at the foreground layer only, and an accent layer alone draws nothing.

  The controls draw the accent layer in their foreground color (one color,
  as WinUI does) when the control is disabled and when the icon lies on an
  accent-colored surface (accent button, checked toggle, selected item with an
  accent fill), where the accent would vanish. Paint draws both layers in one
  color; PaintTwoTone takes the accent color.

    // An SVG: black / gray / uncolored shapes = foreground, colored = accent.
    Item.Icon.LoadFromSvgFile('paste.svg', scmTwoTone);
    // Path data by hand: the foreground first (it clears the accent).
    Item.Icon.SetPathData('M4 3h10v18H4Z', '0 0 24 24');
    Item.Icon.SetAccentPathData('M14 14h7v7h-7Z');
    // Glyphs: two glyphs of the same font, drawn on the same cell (a layered
    // icon font has one glyph per layer).
    Item.Icon.Glyph := Outline;
    Item.Icon.AccentGlyph := AccentPart; }

interface

uses
  System.Classes, System.Types, System.UITypes, System.SysUtils,
  FMX.Types, FMX.Graphics, CWSFMX.WinUI.Theme, CWSFMX.WinUI.SvgImport;

type
  /// <summary>Glyph of an icon font or vector path (the foreground layer),
  /// with an optional accent layer drawn over it in the accent color.</summary>
  TCWSFMXIcon = class(TPersistent)
  private
    FOwner: TPersistent;
    FGlyph: string;
    FAccentGlyph: string;
    FFontFamily: string;
    FPath: TPathData;
    FAccentPath: TPathData;
    FViewBox: string;
    FViewBoxRect: TRectF;
    FOffsetX: Single;
    FOffsetY: Single;
    FUpdateCount: Integer;
    FChangedWhileUpdating: Boolean;
    FOnChange: TNotifyEvent;
    procedure SetGlyph(const Value: string);
    procedure SetAccentGlyph(const Value: string);
    procedure SetFontFamily(const Value: string);
    procedure SetPath(const Value: TPathData);
    procedure SetAccentPath(const Value: TPathData);
    procedure SetViewBox(const Value: string);
    procedure SetOffsetX(const Value: Single);
    procedure SetOffsetY(const Value: Single);
    procedure PathChanged(Sender: TObject);
    function IsPathStored: Boolean;
    function IsAccentPathStored: Boolean;
    function GetPathData: string;
    function GetAccentPathData: string;
    function DoLoadFromSvg(const ASvg: string; const AMode: TCWSFMXSvgColorMode;
      out AInfo: TCWSFMXSvgInfo): Boolean;
  protected
    function GetOwner: TPersistent; override;
    procedure Changed; virtual;
  public
    constructor Create(const AOwner: TPersistent);
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    procedure BeginUpdate;
    procedure EndUpdate;
    /// <summary>Removes the glyph and the path, with the accent layer. OffsetX
    /// and OffsetY stay: they also move the picture of an image list.</summary>
    procedure Clear;
    /// <summary>Removes the accent layer (AccentGlyph and AccentPath).</summary>
    procedure ClearAccent;
    /// <summary>Neither a glyph nor a path (the foreground layer; the accent
    /// layer alone is not drawn).</summary>
    function IsEmpty: Boolean;
    function HasGlyph: Boolean;
    function HasPath: Boolean;
    function HasAccentGlyph: Boolean;
    function HasAccentPath: Boolean;
    /// <summary>The icon draws an accent layer: AccentGlyph with a Glyph,
    /// AccentPath with a Path (and no Glyph).</summary>
    function HasAccent: Boolean;
    /// <summary>FontFamily, or Segoe Fluent Icons when it is empty.</summary>
    function GlyphFamily: string;
    /// <summary>Sets the path from SVG path data (any SVG syntax) and the
    /// viewBox; the glyph and the accent layer are cleared. False for invalid
    /// data.</summary>
    function SetPathData(const AData: string; const AViewBox: string = ''): Boolean;
    /// <summary>Sets AccentPath from SVG path data in the space of ViewBox
    /// (call it after SetPathData); an empty text clears it. False for
    /// invalid data.</summary>
    function SetAccentPathData(const AData: string): Boolean;
    /// <summary>Takes every filled shape and the outline of every stroke of an
    /// SVG document as the path and its viewBox; the glyph and the accent
    /// layer are cleared. False when the SVG has neither a fill nor a stroke.</summary>
    function LoadFromSvg(const ASvg: string): Boolean; overload;
    function LoadFromSvg(const ASvg: string; out AInfo: TCWSFMXSvgInfo): Boolean; overload;
    /// <summary>scmTwoTone: the shapes in a chromatic color become AccentPath,
    /// the black, white, gray and uncolored ones Path (see
    /// CWSFMX.WinUI.SvgImport); scmMonochrome is LoadFromSvg above.</summary>
    function LoadFromSvg(const ASvg: string; const AMode: TCWSFMXSvgColorMode): Boolean; overload;
    function LoadFromSvg(const ASvg: string; const AMode: TCWSFMXSvgColorMode;
      out AInfo: TCWSFMXSvgInfo): Boolean; overload;
    function LoadFromSvgFile(const AFileName: string): Boolean; overload;
    function LoadFromSvgFile(const AFileName: string; out AInfo: TCWSFMXSvgInfo): Boolean; overload;
    function LoadFromSvgFile(const AFileName: string; const AMode: TCWSFMXSvgColorMode): Boolean; overload;
    function LoadFromSvgFile(const AFileName: string; const AMode: TCWSFMXSvgColorMode;
      out AInfo: TCWSFMXSvgInfo): Boolean; overload;
    /// <summary>ARect moved by OffsetX and OffsetY times AScale (the pixels per
    /// dp of a canvas that is not scaled). Paint and PaintTwoTone do this
    /// themselves; for owners that draw the icon or a picture on their own.</summary>
    function OffsetRect(const ARect: TRectF; const AScale: Single = 1): TRectF;
    /// <summary>Draws the icon centered in ARect (moved by OffsetX and OffsetY), both layers in AColor (one
    /// color). AGlyphSize is the font size of a glyph; 0 takes the smaller
    /// side of ARect. A path fills the smaller side of ARect.</summary>
    procedure Paint(const ACanvas: TCanvas; const ARect: TRectF; const AColor: TAlphaColor;
      const AOpacity: Single; const AGlyphSize: Single = 0);
    /// <summary>Paint with the accent layer in AAccentColor, drawn over the
    /// foreground layer (AColor). Pass AColor as AAccentColor for one color
    /// (disabled control, icon on an accent fill).</summary>
    procedure PaintTwoTone(const ACanvas: TCanvas; const ARect: TRectF; const AColor,
      AAccentColor: TAlphaColor; const AOpacity: Single; const AGlyphSize: Single = 0);
    /// <summary>ViewBox as a rectangle (empty when ViewBox is empty).</summary>
    property ViewBoxRect: TRectF read FViewBoxRect;
    /// <summary>The control or item the icon belongs to.</summary>
    property Owner: TPersistent read FOwner;
    /// <summary>Path as SVG path data with absolute commands.</summary>
    property PathData: string read GetPathData;
    /// <summary>AccentPath as SVG path data with absolute commands.</summary>
    property AccentPathData: string read GetAccentPathData;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    /// <summary>Character of the icon font, e.g. #$E74D (Delete); normally one
    /// character (the picker sets one), a short text works where the control
    /// has room for it (title bar buttons). Wins over Path.</summary>
    property Glyph: string read FGlyph write SetGlyph;
    /// <summary>Accent layer of Glyph: a character of the same font drawn on
    /// the same cell, over Glyph, in the accent color.</summary>
    property AccentGlyph: string read FAccentGlyph write SetAccentGlyph;
    /// <summary>Font of Glyph and AccentGlyph; empty = Segoe Fluent Icons.</summary>
    property FontFamily: string read FFontFamily write SetFontFamily;
    /// <summary>Vector outline drawn when Glyph is empty.</summary>
    property Path: TPathData read FPath write SetPath stored IsPathStored;
    /// <summary>Accent layer of Path, in the same ViewBox, drawn over Path in
    /// the accent color.</summary>
    property AccentPath: TPathData read FAccentPath write SetAccentPath stored IsAccentPathStored;
    /// <summary>Coordinate space of Path and AccentPath, "left top width
    /// height" as in SVG; empty fits the outline into the icon box.</summary>
    property ViewBox: string read FViewBox write SetViewBox;
    /// <summary>Moves the icon (dp, negative = left / up) from its automatic
    /// position. Only the icon moves: the text, the size and the layout of the
    /// control stay. Moves the picture of an image list as well.</summary>
    property OffsetX: Single read FOffsetX write SetOffsetX;
    property OffsetY: Single read FOffsetY write SetOffsetY;
  end;

/// <summary>The first character (code point) of AText.</summary>
function FirstCodePoint(const AText: string): string;

/// <summary>Color of the accent layer of an icon drawn in AForeground:
/// APalette.IconAccentFill, or AForeground when AMonochrome (a disabled
/// control, an icon on an accent-colored fill).</summary>
function IconAccentColor(const APalette: TCWSFMXPalette; const AForeground: TAlphaColor;
  const AMonochrome: Boolean = False): TAlphaColor;

/// <summary>Draws one glyph centered in ARect.</summary>
procedure DrawIconGlyph(const ACanvas: TCanvas; const ARect: TRectF; const AGlyph, AFamily: string;
  const ASize: Single; const AColor: TAlphaColor; const AOpacity: Single);

/// <summary>Draws AGlyph in AColor and AAccentGlyph (may be empty) in
/// AAccentColor over it, on the same cell centered in ARect.</summary>
procedure DrawIconGlyphTwoTone(const ACanvas: TCanvas; const ARect: TRectF;
  const AGlyph, AAccentGlyph, AFamily: string; const ASize: Single;
  const AColor, AAccentColor: TAlphaColor; const AOpacity: Single);

/// <summary>Draws APath in AColor, scaled into the square centered in ARect.
/// AViewBox is the space of the path; an empty one fits the path bounds.</summary>
procedure DrawIconPath(const ACanvas: TCanvas; const APath: TPathData; const AViewBox: TRectF;
  const ARect: TRectF; const AColor: TAlphaColor; const AOpacity: Single);

/// <summary>Draws APath in AColor and AAccentPath (may be nil or empty) in
/// AAccentColor over it, both in the space AViewBox; an empty AViewBox fits
/// the bounds of both paths together, so the layers stay in register.</summary>
procedure DrawIconPathTwoTone(const ACanvas: TCanvas; const APath, AAccentPath: TPathData;
  const AViewBox: TRectF; const ARect: TRectF; const AColor, AAccentColor: TAlphaColor;
  const AOpacity: Single);

implementation

uses
  System.Math, CWSFMX.WinUI.Graphics;

function FirstCodePoint(const AText: string): string;
begin
  if AText = '' then
    Exit('');
  if (Length(AText) >= 2) and (AText[1] >= #$D800) and (AText[1] <= #$DBFF) then
    Result := Copy(AText, 1, 2)
  else
    Result := Copy(AText, 1, 1);
end;

function IconAccentColor(const APalette: TCWSFMXPalette; const AForeground: TAlphaColor;
  const AMonochrome: Boolean): TAlphaColor;
begin
  if AMonochrome then
    Result := AForeground
  else
    Result := APalette.IconAccentFill;
end;

procedure DrawIconGlyph(const ACanvas: TCanvas; const ARect: TRectF; const AGlyph, AFamily: string;
  const ASize: Single; const AColor: TAlphaColor; const AOpacity: Single);
var
  Family: string;
begin
  if (AGlyph = '') or ARect.IsEmpty then
    Exit;
  Family := AFamily;
  if Family = '' then
    Family := WinUISymbolFontFamily;
  DrawWinUIText(ACanvas, ARect, AGlyph, Family, ASize, TFontWeight.Regular, AColor, AOpacity,
    TTextAlign.Center, TTextAlign.Center);
end;

procedure DrawIconGlyphTwoTone(const ACanvas: TCanvas; const ARect: TRectF;
  const AGlyph, AAccentGlyph, AFamily: string; const ASize: Single;
  const AColor, AAccentColor: TAlphaColor; const AOpacity: Single);
begin
  if AGlyph = '' then
    Exit;
  DrawIconGlyph(ACanvas, ARect, AGlyph, AFamily, ASize, AColor, AOpacity);
  // The layer glyphs of an icon font share the advance and the line box, so
  // the same centered box puts them in register.
  if AAccentGlyph <> '' then
    DrawIconGlyph(ACanvas, ARect, AAccentGlyph, AFamily, ASize, AAccentColor, AOpacity);
end;

procedure DrawIconPath(const ACanvas: TCanvas; const APath: TPathData; const AViewBox: TRectF;
  const ARect: TRectF; const AColor: TAlphaColor; const AOpacity: Single);
var
  P: TPathData;
  Space: TRectF;
  S: Single;
begin
  if (APath = nil) or APath.IsEmpty or ARect.IsEmpty then
    Exit;
  if (AViewBox.Width > 0) and (AViewBox.Height > 0) then
    Space := AViewBox
  else
    Space := APath.GetBounds;
  if (Space.Width <= 0) or (Space.Height <= 0) then
    Exit;
  P := TPathData.Create;
  try
    P.Assign(APath);
    // The space keeps its aspect ratio and is centered in the icon box.
    S := Min(ARect.Width / Space.Width, ARect.Height / Space.Height);
    P.Translate(-Space.Left, -Space.Top);
    P.Scale(S, S);
    P.Translate(ARect.Left + (ARect.Width - Space.Width * S) / 2,
      ARect.Top + (ARect.Height - Space.Height * S) / 2);
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    ACanvas.FillPath(P, AOpacity);
  finally
    P.Free;
  end;
end;

procedure DrawIconPathTwoTone(const ACanvas: TCanvas; const APath, AAccentPath: TPathData;
  const AViewBox: TRectF; const ARect: TRectF; const AColor, AAccentColor: TAlphaColor;
  const AOpacity: Single);
var
  Space: TRectF;
begin
  if (APath = nil) or APath.IsEmpty or ARect.IsEmpty then
    Exit;
  if (AAccentPath = nil) or AAccentPath.IsEmpty then
  begin
    DrawIconPath(ACanvas, APath, AViewBox, ARect, AColor, AOpacity);
    Exit;
  end;
  Space := AViewBox;
  if (Space.Width <= 0) or (Space.Height <= 0) then
    // No viewBox: the two layers are fitted together, not each on its own.
    Space := TRectF.Union(APath.GetBounds, AAccentPath.GetBounds);
  DrawIconPath(ACanvas, APath, Space, ARect, AColor, AOpacity);
  DrawIconPath(ACanvas, AAccentPath, Space, ARect, AAccentColor, AOpacity);
end;

{ TCWSFMXIcon }

constructor TCWSFMXIcon.Create(const AOwner: TPersistent);
begin
  inherited Create;
  FOwner := AOwner;
  FPath := TPathData.Create;
  FPath.OnChanged := PathChanged;
  FAccentPath := TPathData.Create;
  FAccentPath.OnChanged := PathChanged;
end;

destructor TCWSFMXIcon.Destroy;
begin
  FAccentPath.Free;
  FPath.Free;
  inherited;
end;

function TCWSFMXIcon.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

procedure TCWSFMXIcon.Assign(Source: TPersistent);
var
  Src: TCWSFMXIcon;
begin
  if Source is TCWSFMXIcon then
  begin
    Src := TCWSFMXIcon(Source);
    BeginUpdate;
    try
      FGlyph := Src.FGlyph;
      FAccentGlyph := Src.FAccentGlyph;
      FFontFamily := Src.FFontFamily;
      FPath.Assign(Src.FPath);
      FAccentPath.Assign(Src.FAccentPath);
      FViewBox := Src.FViewBox;
      FViewBoxRect := Src.FViewBoxRect;
      FOffsetX := Src.FOffsetX;
      FOffsetY := Src.FOffsetY;
      Changed;
    finally
      EndUpdate;
    end;
  end
  else if Source = nil then
    Clear
  else
    inherited;
end;

procedure TCWSFMXIcon.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TCWSFMXIcon.EndUpdate;
begin
  if FUpdateCount > 0 then
  begin
    Dec(FUpdateCount);
    if (FUpdateCount = 0) and FChangedWhileUpdating then
    begin
      FChangedWhileUpdating := False;
      Changed;
    end;
  end;
end;

procedure TCWSFMXIcon.Changed;
begin
  if FUpdateCount > 0 then
  begin
    FChangedWhileUpdating := True;
    Exit;
  end;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSFMXIcon.Clear;
begin
  BeginUpdate;
  try
    FGlyph := '';
    FAccentGlyph := '';
    FFontFamily := '';
    FPath.Clear;
    FAccentPath.Clear;
    FViewBox := '';
    FViewBoxRect := TRectF.Empty;
    Changed;
  finally
    EndUpdate;
  end;
end;

procedure TCWSFMXIcon.ClearAccent;
begin
  if (FAccentGlyph = '') and FAccentPath.IsEmpty then
    Exit;
  BeginUpdate;
  try
    FAccentGlyph := '';
    FAccentPath.Clear;
    Changed;
  finally
    EndUpdate;
  end;
end;

function TCWSFMXIcon.IsEmpty: Boolean;
begin
  Result := not HasGlyph and not HasPath;
end;

function TCWSFMXIcon.HasGlyph: Boolean;
begin
  Result := FGlyph <> '';
end;

function TCWSFMXIcon.HasPath: Boolean;
begin
  Result := not FPath.IsEmpty;
end;

function TCWSFMXIcon.HasAccentGlyph: Boolean;
begin
  Result := FAccentGlyph <> '';
end;

function TCWSFMXIcon.HasAccentPath: Boolean;
begin
  Result := not FAccentPath.IsEmpty;
end;

function TCWSFMXIcon.HasAccent: Boolean;
begin
  if HasGlyph then
    Result := HasAccentGlyph
  else
    Result := HasPath and HasAccentPath;
end;

function TCWSFMXIcon.GlyphFamily: string;
begin
  if FFontFamily <> '' then
    Result := FFontFamily
  else
    Result := WinUISymbolFontFamily;
end;

procedure TCWSFMXIcon.SetGlyph(const Value: string);
begin
  if FGlyph <> Value then
  begin
    FGlyph := Value;
    Changed;
  end;
end;

procedure TCWSFMXIcon.SetAccentGlyph(const Value: string);
begin
  if FAccentGlyph <> Value then
  begin
    FAccentGlyph := Value;
    Changed;
  end;
end;

procedure TCWSFMXIcon.SetFontFamily(const Value: string);
begin
  if FFontFamily <> Value then
  begin
    FFontFamily := Value;
    Changed;
  end;
end;

procedure TCWSFMXIcon.SetPath(const Value: TPathData);
begin
  FPath.Assign(Value);
end;

procedure TCWSFMXIcon.SetAccentPath(const Value: TPathData);
begin
  FAccentPath.Assign(Value);
end;

procedure TCWSFMXIcon.PathChanged(Sender: TObject);
begin
  Changed;
end;

function TCWSFMXIcon.IsPathStored: Boolean;
begin
  Result := not FPath.IsEmpty;
end;

function TCWSFMXIcon.IsAccentPathStored: Boolean;
begin
  Result := not FAccentPath.IsEmpty;
end;

function TCWSFMXIcon.GetPathData: string;
begin
  Result := PathToSvgData(FPath);
end;

function TCWSFMXIcon.GetAccentPathData: string;
begin
  Result := PathToSvgData(FAccentPath);
end;

procedure TCWSFMXIcon.SetViewBox(const Value: string);
var
  R: TRectF;
begin
  if TryStringToViewBox(Value, R) then
  begin
    // Kept in one canonical form, so the stored text is always valid.
    if (FViewBox = ViewBoxToString(R)) then
      Exit;
    FViewBox := ViewBoxToString(R);
    FViewBoxRect := R;
  end
  else
  begin
    if FViewBox = '' then
      Exit;
    FViewBox := '';
    FViewBoxRect := TRectF.Empty;
  end;
  Changed;
end;

procedure TCWSFMXIcon.SetOffsetX(const Value: Single);
begin
  if not SameValue(FOffsetX, Value) then
  begin
    FOffsetX := Value;
    Changed;
  end;
end;

procedure TCWSFMXIcon.SetOffsetY(const Value: Single);
begin
  if not SameValue(FOffsetY, Value) then
  begin
    FOffsetY := Value;
    Changed;
  end;
end;

function TCWSFMXIcon.OffsetRect(const ARect: TRectF; const AScale: Single): TRectF;
begin
  Result := ARect;
  Result.Offset(FOffsetX * AScale, FOffsetY * AScale);
end;

function TCWSFMXIcon.SetPathData(const AData, AViewBox: string): Boolean;
var
  P: TPathData;
begin
  P := TPathData.Create;
  try
    Result := SvgPathDataToPath(AData, P);
    if not Result then
      Exit;
    BeginUpdate;
    try
      FGlyph := '';
      FAccentGlyph := '';
      FPath.Assign(P);
      FAccentPath.Clear;
      SetViewBox(AViewBox);
      Changed;
    finally
      EndUpdate;
    end;
  finally
    P.Free;
  end;
end;

function TCWSFMXIcon.SetAccentPathData(const AData: string): Boolean;
var
  P: TPathData;
begin
  if Trim(AData) = '' then
  begin
    FAccentPath.Clear;
    Exit(True);
  end;
  P := TPathData.Create;
  try
    Result := SvgPathDataToPath(AData, P);
    if Result then
      FAccentPath.Assign(P);
  finally
    P.Free;
  end;
end;

function TCWSFMXIcon.DoLoadFromSvg(const ASvg: string; const AMode: TCWSFMXSvgColorMode;
  out AInfo: TCWSFMXSvgInfo): Boolean;
var
  P, A: TPathData;
begin
  P := TPathData.Create;
  A := TPathData.Create;
  try
    Result := SvgToPath(ASvg, P, A, AMode, AInfo);
    if not Result then
      Exit;
    BeginUpdate;
    try
      FGlyph := '';
      FAccentGlyph := '';
      FPath.Assign(P);
      FAccentPath.Assign(A);
      SetViewBox(ViewBoxToString(AInfo.ViewBox));
      Changed;
    finally
      EndUpdate;
    end;
  finally
    A.Free;
    P.Free;
  end;
end;

function TCWSFMXIcon.LoadFromSvg(const ASvg: string): Boolean;
var
  Info: TCWSFMXSvgInfo;
begin
  Result := DoLoadFromSvg(ASvg, scmMonochrome, Info);
end;

function TCWSFMXIcon.LoadFromSvg(const ASvg: string; out AInfo: TCWSFMXSvgInfo): Boolean;
begin
  Result := DoLoadFromSvg(ASvg, scmMonochrome, AInfo);
end;

function TCWSFMXIcon.LoadFromSvg(const ASvg: string; const AMode: TCWSFMXSvgColorMode): Boolean;
var
  Info: TCWSFMXSvgInfo;
begin
  Result := DoLoadFromSvg(ASvg, AMode, Info);
end;

function TCWSFMXIcon.LoadFromSvg(const ASvg: string; const AMode: TCWSFMXSvgColorMode;
  out AInfo: TCWSFMXSvgInfo): Boolean;
begin
  Result := DoLoadFromSvg(ASvg, AMode, AInfo);
end;

function TCWSFMXIcon.LoadFromSvgFile(const AFileName: string): Boolean;
var
  Info: TCWSFMXSvgInfo;
begin
  Result := LoadFromSvgFile(AFileName, scmMonochrome, Info);
end;

function TCWSFMXIcon.LoadFromSvgFile(const AFileName: string; out AInfo: TCWSFMXSvgInfo): Boolean;
begin
  Result := LoadFromSvgFile(AFileName, scmMonochrome, AInfo);
end;

function TCWSFMXIcon.LoadFromSvgFile(const AFileName: string; const AMode: TCWSFMXSvgColorMode): Boolean;
var
  Info: TCWSFMXSvgInfo;
begin
  Result := LoadFromSvgFile(AFileName, AMode, Info);
end;

function TCWSFMXIcon.LoadFromSvgFile(const AFileName: string; const AMode: TCWSFMXSvgColorMode;
  out AInfo: TCWSFMXSvgInfo): Boolean;
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(AFileName, TEncoding.UTF8);
    Result := DoLoadFromSvg(Lines.Text, AMode, AInfo);
  finally
    Lines.Free;
  end;
end;

procedure TCWSFMXIcon.Paint(const ACanvas: TCanvas; const ARect: TRectF; const AColor: TAlphaColor;
  const AOpacity: Single; const AGlyphSize: Single);
begin
  PaintTwoTone(ACanvas, ARect, AColor, AColor, AOpacity, AGlyphSize);
end;

procedure TCWSFMXIcon.PaintTwoTone(const ACanvas: TCanvas; const ARect: TRectF; const AColor,
  AAccentColor: TAlphaColor; const AOpacity: Single; const AGlyphSize: Single);
var
  Size: Single;
begin
  if ARect.IsEmpty then
    Exit;
  if HasGlyph then
  begin
    Size := AGlyphSize;
    if Size <= 0 then
      Size := Min(ARect.Width, ARect.Height);
    DrawIconGlyphTwoTone(ACanvas, OffsetRect(ARect), FGlyph, FAccentGlyph, FFontFamily, Size, AColor,
      AAccentColor, AOpacity);
  end
  else if HasPath then
    DrawIconPathTwoTone(ACanvas, FPath, FAccentPath, FViewBoxRect, OffsetRect(ARect), AColor,
      AAccentColor, AOpacity);
end;

end.
