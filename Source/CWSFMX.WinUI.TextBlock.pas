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

unit CWSFMX.WinUI.TextBlock;

{ TCWSFMXTextBlock - read-only text in the WinUI 3 style for FMX (no styles,
  no Skia), the counterpart of the WinUI TextBlock.

  - Style picks one of the WinUI type ramp styles (TextBlock_themeresources:
    CaptionTextBlockStyle ... DisplayTextBlockStyle). Setting Style sets
    FontSize and FontWeight, as applying a XAML style does; FontSize and
    FontWeight set afterwards override it (they are streamed only when they
    differ from the style). FontFamily empty (default) is Segoe UI Variable
    with the optical size of the WinUI ramp (Small / Text / Display).
  - Foreground picks a WinUI text token: TextFillColorPrimary (default),
    Secondary, Tertiary, AccentTextFillColorPrimary / Secondary. TextColor
    overrides it (Null = the token). Disabled: TextFillColorDisabled.
  - TextWrapping (default twWrap, as the WinUI styles), TextTrimming
    (default ttCharacterEllipsis), MaxLines (0 = no limit) and TextAlignment.
    With trimming, the last line that fits (MaxLines or the height when
    AutoSize is off) ends with an ellipsis; without trimming the text is
    clipped by the control.
  - Line pitch: the natural line height of the font (WinUI
    LineStackingStrategy MaxHeight); LineHeight larger than that raises it.
  - AutoSize (default True): without wrapping the control fits the text;
    with wrapping the width stays and the height fits the lines. Padding
    adds room around the text.
  - FontStyle adds italic, underline and strike-out (FMX TFontStyles).
  - IsTextTrimmed tells whether the text was cut by trimming or MaxLines.

  Not implemented: text selection (IsTextSelectionEnabled), inlines (Run,
  Bold, Hyperlink), CharacterSpacing, Justify, OpticalMarginAlignment.

  USAGE

    Header := TCWSFMXTextBlock.Create(Self);
    Header.Parent := Self;
    Header.Style := tbsTitle;
    Header.Text := 'Settings';

    Note := TCWSFMXTextBlock.Create(Self);
    Note.Parent := Self;
    Note.Align := TAlignLayout.Top;
    Note.Foreground := tfSecondary;
    Note.MaxLines := 2;
    Note.Text := 'A long description that wraps and ends with an ellipsis.'; }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.TextLayout,
  CWSFMX.WinUI.Theme;

type
  /// <summary>WinUI type ramp style (TextBlock_themeresources.xaml).</summary>
  TCWSFMXTextBlockStyle = (tbsCaption, tbsBody, tbsBodyStrong, tbsBodyLarge,
    tbsBodyLargeStrong, tbsSubtitle, tbsTitle, tbsTitleLarge, tbsDisplay);

  /// <summary>WinUI text color token.</summary>
  TCWSFMXTextForeground = (tfPrimary, tfSecondary, tfTertiary, tfAccentPrimary, tfAccentSecondary);

  /// <summary>TextWrapping of WinUI (NoWrap / Wrap).</summary>
  TCWSFMXTextWrapping = (twNoWrap, twWrap);

  /// <summary>TextTrimming of WinUI.</summary>
  TCWSFMXTextTrimming = (ttNone, ttCharacterEllipsis, ttWordEllipsis);

  /// <summary>Read-only WinUI text: type ramp styles, wrapping, trimming.</summary>
  TCWSFMXTextBlock = class(TControl, ICWSFMXPaletteClient)
  private
    FText: string;
    FStyle: TCWSFMXTextBlockStyle;
    FFontFamily: string;
    FFontSize: Single;
    FFontWeight: TFontWeight;
    FFontStyle: TFontStyles;
    FForeground: TCWSFMXTextForeground;
    FTextColor: TAlphaColor;
    FTextAlignment: TTextAlign;
    FVertAlignment: TTextAlign;
    FTextWrapping: TCWSFMXTextWrapping;
    FTextTrimming: TCWSFMXTextTrimming;
    FMaxLines: Integer;
    FLineHeight: Single;
    FAutoSize: Boolean;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FAdjusting: Boolean;
    // Line cache: rebuilt when the text, the font or the size changes.
    FLines: TArray<string>;
    FLinesWidth: Single;
    FLinesHeight: Single;
    FLinesValid: Boolean;
    FTrimmed: Boolean;
    FMeasure: TTextLayout;
    // Widths measured in the font below: a resize breaks the same lines again
    // and again (one text layout per candidate line otherwise).
    FWidths: TDictionary<string, Single>;
    FWidthsFamily: string;
    FWidthsSize: Single;
    FWidthsStyle: TFontStyleExt;
    FNaturalHeight: Single;
    function WidthsValid: Boolean;
    procedure SetText(const Value: string);
    procedure SetStyle(const Value: TCWSFMXTextBlockStyle);
    procedure SetFontFamily(const Value: string);
    procedure SetFontSize(const Value: Single);
    procedure SetFontWeight(const Value: TFontWeight);
    procedure SetFontStyle(const Value: TFontStyles);
    procedure SetForeground(const Value: TCWSFMXTextForeground);
    procedure SetTextColor(const Value: TAlphaColor);
    procedure SetTextAlignment(const Value: TTextAlign);
    procedure SetVertAlignment(const Value: TTextAlign);
    procedure SetTextWrapping(const Value: TCWSFMXTextWrapping);
    procedure SetTextTrimming(const Value: TCWSFMXTextTrimming);
    procedure SetMaxLines(const Value: Integer);
    procedure SetLineHeight(const Value: Single);
    procedure SetAutoSize(const Value: Boolean);
    function IsFontSizeStored: Boolean;
    function IsFontWeightStored: Boolean;
    function IsLineHeightStored: Boolean;
    function GetPalette: TCWSFMXPalette;
    function GetIsTextTrimmed: Boolean;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>Drops the line cache, re-measures (AutoSize) and repaints.</summary>
    procedure ContentChanged;
    procedure AdjustSize;
    function TextFamily: string;
    function FontStyleExt: TFontStyleExt;
    /// <summary>Width of one line of text in the current font.</summary>
    function MeasureLine(const AText: string): Single;
    /// <summary>Natural line height of the font (ascent + descent + gap).</summary>
    function NaturalLineHeight: Single;
    /// <summary>Distance between two baselines.</summary>
    function LinePitch: Single;
    /// <summary>Breaks the text into the lines shown in AWidth x AHeight
    /// (AHeight <= 0: no height limit).</summary>
    function BuildLines(const AWidth, AHeight: Single; out ATrimmed: Boolean): TArray<string>;
    /// <summary>Longest start of AText that fits AWidth with an ellipsis.</summary>
    function FitEllipsis(const AText: string; const AWidth: Single): string;
    procedure EnsureLines;
    function TextColorNow: TAlphaColor;
    procedure Paint; override;
    procedure Loaded; override;
    procedure Resize; override;
    procedure PaddingChanged; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure EnabledChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Size the text needs for AWidth (AWidth <= 0: no wrapping
    /// width), Padding included.</summary>
    function MeasureText(const AWidth: Single): TSizeF;
    property Palette: TCWSFMXPalette read GetPalette;
    /// <summary>True when trimming or MaxLines cut the text.</summary>
    property IsTextTrimmed: Boolean read GetIsTextTrimmed;
  published
    property Text: string read FText write SetText;
    /// <summary>WinUI type ramp style (default tbsBody); sets FontSize and FontWeight.</summary>
    property Style: TCWSFMXTextBlockStyle read FStyle write SetStyle default tbsBody;
    /// <summary>Text font; empty (default) is Segoe UI Variable with the ramp optical size.</summary>
    property FontFamily: string read FFontFamily write SetFontFamily;
    property FontSize: Single read FFontSize write SetFontSize stored IsFontSizeStored;
    property FontWeight: TFontWeight read FFontWeight write SetFontWeight stored IsFontWeightStored;
    /// <summary>Italic, underline, strike-out (bold comes from FontWeight).</summary>
    property FontStyle: TFontStyles read FFontStyle write SetFontStyle default [];
    /// <summary>WinUI text token (default tfPrimary).</summary>
    property Foreground: TCWSFMXTextForeground read FForeground write SetForeground default tfPrimary;
    /// <summary>Text color; Null (default) is the Foreground token.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor default TAlphaColors.Null;
    property TextAlignment: TTextAlign read FTextAlignment write SetTextAlignment default TTextAlign.Leading;
    /// <summary>Vertical place of the lines when the control is taller (default Leading).</summary>
    property VertAlignment: TTextAlign read FVertAlignment write SetVertAlignment default TTextAlign.Leading;
    property TextWrapping: TCWSFMXTextWrapping read FTextWrapping write SetTextWrapping default twWrap;
    property TextTrimming: TCWSFMXTextTrimming read FTextTrimming write SetTextTrimming default ttCharacterEllipsis;
    /// <summary>Most lines shown; 0 (default) is no limit.</summary>
    property MaxLines: Integer read FMaxLines write SetMaxLines default 0;
    /// <summary>Line pitch; 0 (default) or less than the font's natural
    /// height uses the natural height.</summary>
    property LineHeight: Single read FLineHeight write SetLineHeight stored IsLineHeightStored;
    /// <summary>Fits the size to the text (default True); with wrapping only the height.</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    property Align;
    property Anchors;
    property ClipChildren;
    property Cursor;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default False;
    property Margins;
    property Opacity;
    property Padding;
    property ParentShowHint;
    property PopupMenu;
    property Position;
    property RotationAngle;
    property RotationCenter;
    property Scale;
    property ShowHint;
    property Size;
    property Visible;
    property Width;
    property OnClick;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnPainting;
    property OnPaint;
    property OnResize;
    property OnResized;
  end;

/// <summary>FontSize and FontWeight of a WinUI type ramp style.</summary>
procedure WinUITextBlockStyleFont(const AStyle: TCWSFMXTextBlockStyle; out ASize: Single;
  out AWeight: TFontWeight);

implementation

uses
  System.SysUtils, System.Math, CWSFMX.WinUI.Graphics;

const
  Ellipsis = #$2026;

procedure WinUITextBlockStyleFont(const AStyle: TCWSFMXTextBlockStyle; out ASize: Single;
  out AWeight: TFontWeight);
begin
  // BaseTextBlockStyle is SemiBold; Caption, Body and BodyLarge set Normal.
  AWeight := TFontWeight.Semibold;
  case AStyle of
    tbsCaption:
      begin
        ASize := WinUITypeCaptionSize;
        AWeight := TFontWeight.Regular;
      end;
    tbsBody:
      begin
        ASize := WinUITypeBodySize;
        AWeight := TFontWeight.Regular;
      end;
    tbsBodyStrong:
      ASize := WinUITypeBodySize;
    tbsBodyLarge:
      begin
        ASize := WinUITypeBodyLargeSize;
        AWeight := TFontWeight.Regular;
      end;
    tbsBodyLargeStrong:
      ASize := WinUITypeBodyLargeSize;
    tbsSubtitle:
      ASize := WinUITypeSubtitleSize;
    tbsTitle:
      ASize := WinUITypeTitleSize;
    tbsTitleLarge:
      ASize := WinUITypeTitleLargeSize;
  else
    ASize := WinUITypeDisplaySize;
  end;
end;

function IsNull(const AColor: TAlphaColor): Boolean; inline;
begin
  Result := AColor = TAlphaColors.Null;
end;

{ TCWSFMXTextBlock }

constructor TCWSFMXTextBlock.Create(AOwner: TComponent);
begin
  inherited;
  FText := 'TextBlock';
  FStyle := tbsBody;
  WinUITextBlockStyleFont(FStyle, FFontSize, FFontWeight);
  FForeground := tfPrimary;
  FTextColor := TAlphaColors.Null;
  FTextAlignment := TTextAlign.Leading;
  FVertAlignment := TTextAlign.Leading;
  FTextWrapping := twWrap;
  FTextTrimming := ttCharacterEllipsis;
  FAutoSize := True;
  CanFocus := False;
  TabStop := False;
  HitTest := False;
  DisabledOpacity := 1;
  SetSize(120, 20);
  AdjustSize;
end;

destructor TCWSFMXTextBlock.Destroy;
begin
  FMeasure.Free;
  FWidths.Free;
  inherited;
end;

procedure TCWSFMXTextBlock.Loaded;
begin
  inherited;
  ContentChanged;
end;

procedure TCWSFMXTextBlock.Resize;
begin
  inherited;
  FLinesValid := False;
  if FAutoSize and (FTextWrapping = twWrap) then
    AdjustSize;
  Repaint;
end;

procedure TCWSFMXTextBlock.PaddingChanged;
begin
  inherited;
  ContentChanged;
end;

{ Palette }

function TCWSFMXTextBlock.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXTextBlock.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXTextBlock.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXTextBlock.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXTextBlock.EnabledChanged;
begin
  inherited;
  Repaint;
end;

{ Measuring }

function TCWSFMXTextBlock.TextFamily: string;
begin
  if FFontFamily <> '' then
    Result := FFontFamily
  else
    Result := WinUIFontFamilyForSize(FFontSize);
end;

function TCWSFMXTextBlock.FontStyleExt: TFontStyleExt;
var
  Slant: TFontSlant;
begin
  if TFontStyle.fsItalic in FFontStyle then
    Slant := TFontSlant.Italic
  else
    Slant := TFontSlant.Regular;
  Result := TFontStyleExt.Create(FFontWeight, Slant, TFontStretch.Regular,
    FFontStyle * [TFontStyle.fsUnderline, TFontStyle.fsStrikeOut]);
end;

function TCWSFMXTextBlock.WidthsValid: Boolean;
begin
  // The cache belongs to one font; another font (style, size, theme font)
  // starts it again.
  Result := (FWidths <> nil) and (FWidthsFamily = TextFamily) and (FWidthsSize = FFontSize) and
    (FWidthsStyle = FontStyleExt);
  if Result then
    Exit;
  if FWidths = nil then
    FWidths := TDictionary<string, Single>.Create
  else
    FWidths.Clear;
  FWidthsFamily := TextFamily;
  FWidthsSize := FFontSize;
  FWidthsStyle := FontStyleExt;
  FNaturalHeight := -1;
end;

function TCWSFMXTextBlock.MeasureLine(const AText: string): Single;
begin
  if AText = '' then
    Exit(0);
  if WidthsValid and FWidths.TryGetValue(AText, Result) then
    Exit;
  if FMeasure = nil then
    FMeasure := TTextLayoutManager.DefaultTextLayout.Create;
  FMeasure.BeginUpdate;
  FMeasure.MaxSize := TPointF.Create(100000, 10000);
  FMeasure.WordWrap := False;
  FMeasure.Trimming := TTextTrimming.None;
  FMeasure.Font.Family := TextFamily;
  FMeasure.Font.Size := FFontSize;
  FMeasure.Font.StyleExt := FontStyleExt;
  FMeasure.Text := AText;
  FMeasure.EndUpdate;
  Result := FMeasure.TextWidth;
  // Bounded: a text that changes all the time (a counter) must not grow it.
  if FWidths.Count >= 2048 then
    FWidths.Clear;
  FWidths.Add(AText, Result);
end;

function TCWSFMXTextBlock.NaturalLineHeight: Single;
begin
  if WidthsValid and (FNaturalHeight >= 0) then
    Exit(FNaturalHeight);
  if FMeasure = nil then
    FMeasure := TTextLayoutManager.DefaultTextLayout.Create;
  FMeasure.BeginUpdate;
  FMeasure.MaxSize := TPointF.Create(100000, 10000);
  FMeasure.WordWrap := False;
  FMeasure.Font.Family := TextFamily;
  FMeasure.Font.Size := FFontSize;
  FMeasure.Font.StyleExt := FontStyleExt;
  FMeasure.Text := 'Ag';
  FMeasure.EndUpdate;
  Result := FMeasure.TextHeight;
  FNaturalHeight := Result;
end;

function TCWSFMXTextBlock.LinePitch: Single;
begin
  Result := Max(FLineHeight, NaturalLineHeight);
end;

function TCWSFMXTextBlock.FitEllipsis(const AText: string; const AWidth: Single): string;
var
  Lo, Hi, Mid, Best: Integer;
  S: string;
begin
  Result := AText;
  if MeasureLine(AText) <= AWidth then
    Exit;
  // Binary search on the number of characters kept.
  Lo := 0;
  Hi := Length(AText);
  Best := 0;
  while Lo <= Hi do
  begin
    Mid := (Lo + Hi) div 2;
    if MeasureLine(TrimRight(Copy(AText, 1, Mid)) + Ellipsis) <= AWidth then
    begin
      Best := Mid;
      Lo := Mid + 1;
    end
    else
      Hi := Mid - 1;
  end;
  S := Copy(AText, 1, Best);
  if (FTextTrimming = ttWordEllipsis) and (Best < Length(AText)) and (AText[Best + 1] <> ' ') then
  begin
    // Word ellipsis: drop the cut word (keep it when it is the only one).
    Mid := LastDelimiter(' ', S);
    if Mid > 0 then
      S := Copy(S, 1, Mid - 1);
  end;
  Result := TrimRight(S) + Ellipsis;
end;

function TCWSFMXTextBlock.BuildLines(const AWidth, AHeight: Single; out ATrimmed: Boolean): TArray<string>;
var
  Paragraphs, Words: TArray<string>;
  All: TArray<string>;
  Line, Candidate, Word: string;
  P, I, Keep, Fit, Lo, Hi, Mid: Integer;
  Pitch: Single;
  Wrap: Boolean;

  procedure AddLine(const S: string);
  begin
    All := All + [S];
  end;

begin
  ATrimmed := False;
  All := nil;
  Wrap := (FTextWrapping = twWrap) and (AWidth > 0);
  Paragraphs := FText.Replace(#13#10, #10).Replace(#13, #10).Split([#10]);
  for P := 0 to High(Paragraphs) do
  begin
    if not Wrap then
    begin
      AddLine(Paragraphs[P]);
      Continue;
    end;
    Words := Paragraphs[P].Split([' ']);
    Line := '';
    I := 0;
    while I <= High(Words) do
    begin
      Word := Words[I];
      if Line = '' then
        Candidate := Word
      else
        Candidate := Line + ' ' + Word;
      if MeasureLine(Candidate) <= AWidth then
      begin
        Line := Candidate;
        Inc(I);
      end
      else if Line <> '' then
      begin
        AddLine(Line);
        Line := '';
      end
      else
      begin
        // A word longer than the line: break it between characters (Wrap).
        Lo := 1;
        Hi := Length(Word);
        Fit := 1;
        while Lo <= Hi do
        begin
          Mid := (Lo + Hi) div 2;
          if MeasureLine(Copy(Word, 1, Mid)) <= AWidth then
          begin
            Fit := Mid;
            Lo := Mid + 1;
          end
          else
            Hi := Mid - 1;
        end;
        AddLine(Copy(Word, 1, Fit));
        Words[I] := Copy(Word, Fit + 1, MaxInt);
        if Words[I] = '' then
          Inc(I);
      end;
    end;
    if (Line <> '') or (Length(Words) = 0) then
      AddLine(Line);
  end;

  // Lines that may be shown: MaxLines, and the height when trimming is on.
  Keep := Length(All);
  if (FMaxLines > 0) and (Keep > FMaxLines) then
    Keep := FMaxLines;
  if (FTextTrimming <> ttNone) and (AHeight > 0) then
  begin
    Pitch := LinePitch;
    if Pitch > 0 then
      Keep := Min(Keep, Max(1, Floor((AHeight + 0.5) / Pitch)));
  end;
  if Keep < Length(All) then
  begin
    ATrimmed := True;
    SetLength(All, Keep);
    if (FTextTrimming <> ttNone) and (Keep > 0) then
      All[Keep - 1] := FitEllipsis(All[Keep - 1] + ' ' + Ellipsis, AWidth);
  end;
  // A line wider than the control (no wrapping, or a single glyph).
  if (FTextTrimming <> ttNone) and (AWidth > 0) then
    for I := 0 to High(All) do
      if MeasureLine(All[I]) > AWidth + 0.5 then
      begin
        All[I] := FitEllipsis(All[I], AWidth);
        ATrimmed := True;
      end;
  Result := All;
end;

function TCWSFMXTextBlock.MeasureText(const AWidth: Single): TSizeF;
var
  Lines: TArray<string>;
  Trimmed: Boolean;
  W: Single;
  I: Integer;
begin
  Lines := BuildLines(AWidth, 0, Trimmed);
  W := 0;
  for I := 0 to High(Lines) do
    W := Max(W, MeasureLine(Lines[I]));
  Result.Width := Ceil(W) + Padding.Left + Padding.Right;
  Result.Height := Ceil(Length(Lines) * LinePitch) + Padding.Top + Padding.Bottom;
end;

procedure TCWSFMXTextBlock.EnsureLines;
var
  W, H: Single;
begin
  W := Width - Padding.Left - Padding.Right;
  H := Height - Padding.Top - Padding.Bottom;
  if FLinesValid and SameValue(W, FLinesWidth, 0.01) and SameValue(H, FLinesHeight, 0.01) then
    Exit;
  FLinesWidth := W;
  FLinesHeight := H;
  // AutoSize grows the height to the lines: no height limit then.
  if FAutoSize then
    H := 0;
  FLines := BuildLines(Max(1, W), H, FTrimmed);
  FLinesValid := True;
end;

procedure TCWSFMXTextBlock.AdjustSize;
var
  S: TSizeF;
  Wrap: Boolean;
begin
  if not FAutoSize or FAdjusting or (csLoading in ComponentState) then
    Exit;
  Wrap := FTextWrapping = twWrap;
  if Wrap then
    S := MeasureText(Max(1, Width - Padding.Left - Padding.Right))
  else
    S := MeasureText(0);
  FAdjusting := True;
  try
    case Align of
      TAlignLayout.None, TAlignLayout.Center:
        if Wrap then
          Height := S.Height
        else
          SetSize(S.Width, S.Height);
      TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop, TAlignLayout.MostBottom,
      TAlignLayout.Horizontal, TAlignLayout.HorzCenter:
        Height := S.Height;
      TAlignLayout.Left, TAlignLayout.Right, TAlignLayout.MostLeft, TAlignLayout.MostRight,
      TAlignLayout.Vertical, TAlignLayout.VertCenter:
        if not Wrap then
          Width := S.Width;
    end;
  finally
    FAdjusting := False;
  end;
end;

procedure TCWSFMXTextBlock.ContentChanged;
begin
  FLinesValid := False;
  if csLoading in ComponentState then
    Exit;
  AdjustSize;
  Repaint;
end;

function TCWSFMXTextBlock.GetIsTextTrimmed: Boolean;
begin
  EnsureLines;
  Result := FTrimmed;
end;

{ Painting }

function TCWSFMXTextBlock.TextColorNow: TAlphaColor;
var
  Pal: TCWSFMXPalette;
begin
  Pal := Palette;
  if not AbsoluteEnabled then
    Exit(Pal.TextFillDisabled);
  if not IsNull(FTextColor) then
    Exit(FTextColor);
  case FForeground of
    tfSecondary: Result := Pal.TextFillSecondary;
    tfTertiary: Result := Pal.TextFillTertiary;
    tfAccentPrimary: Result := Pal.AccentTextFillPrimary;
    tfAccentSecondary: Result := Pal.AccentTextFillSecondary;
  else
    Result := Pal.TextFillPrimary;
  end;
end;

procedure TCWSFMXTextBlock.Paint;
var
  Layout: TTextLayout;
  Color: TAlphaColor;
  Pitch, Natural, X, Y, W, Total: Single;
  Area: TRectF;
  I: Integer;
  State: TCanvasSaveState;
begin
  if (FText = '') or (Width <= 0) or (Height <= 0) then
    Exit;
  EnsureLines;
  if Length(FLines) = 0 then
    Exit;
  Color := TextColorNow;
  Natural := NaturalLineHeight;
  Pitch := Max(FLineHeight, Natural);
  Area := TRectF.Create(Padding.Left, Padding.Top, Width - Padding.Right, Height - Padding.Bottom);
  W := Area.Width;
  if W <= 0 then
    Exit;
  Total := Length(FLines) * Pitch;
  case FVertAlignment of
    TTextAlign.Center: Y := Area.Top + (Area.Height - Total) / 2;
    TTextAlign.Trailing: Y := Area.Bottom - Total;
  else
    Y := Area.Top;
  end;
  X := Area.Left;

  State := Canvas.SaveState;
  Layout := TTextLayoutManager.TextLayoutByCanvas(Canvas.ClassType).Create(Canvas);
  try
    // Text that does not fit is clipped by the control, as in WinUI.
    Canvas.IntersectClipRect(LocalRect);
    for I := 0 to High(FLines) do
    begin
      if FLines[I] <> '' then
      begin
        Layout.BeginUpdate;
        // Extra pitch (LineHeight) goes above the glyphs; whole pixels keep the text crisp.
        Layout.TopLeft := TPointF.Create(X, Round(Y + Pitch - Natural));
        // Leading text gets a little more room: no clipping of the last glyph
        // by rounding; centred / right text is placed in the real width.
        if FTextAlignment = TTextAlign.Leading then
          Layout.MaxSize := TPointF.Create(W + 2, Natural + 2)
        else
          Layout.MaxSize := TPointF.Create(W, Natural + 2);
        Layout.WordWrap := False;
        Layout.Trimming := TTextTrimming.None;
        Layout.HorizontalAlign := FTextAlignment;
        Layout.VerticalAlign := TTextAlign.Leading;
        Layout.Font.Family := TextFamily;
        Layout.Font.Size := FFontSize;
        Layout.Font.StyleExt := FontStyleExt;
        Layout.Color := Color;
        Layout.Opacity := AbsoluteOpacity;
        Layout.Text := FLines[I];
        Layout.EndUpdate;
        Layout.RenderLayout(Canvas);
      end;
      Y := Y + Pitch;
    end;
  finally
    Layout.Free;
    Canvas.RestoreState(State);
  end;
end;

{ Properties }

function TCWSFMXTextBlock.IsFontSizeStored: Boolean;
var
  S: Single;
  W: TFontWeight;
begin
  WinUITextBlockStyleFont(FStyle, S, W);
  Result := FFontSize <> S;
end;

function TCWSFMXTextBlock.IsFontWeightStored: Boolean;
var
  S: Single;
  W: TFontWeight;
begin
  WinUITextBlockStyleFont(FStyle, S, W);
  Result := FFontWeight <> W;
end;

function TCWSFMXTextBlock.IsLineHeightStored: Boolean;
begin
  Result := FLineHeight <> 0;
end;

procedure TCWSFMXTextBlock.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetStyle(const Value: TCWSFMXTextBlockStyle);
begin
  if FStyle <> Value then
  begin
    FStyle := Value;
    WinUITextBlockStyleFont(FStyle, FFontSize, FFontWeight);
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetFontFamily(const Value: string);
begin
  if FFontFamily <> Value then
  begin
    FFontFamily := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetFontSize(const Value: Single);
var
  V: Single;
begin
  V := Max(1, Value);
  if FFontSize <> V then
  begin
    FFontSize := V;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetFontWeight(const Value: TFontWeight);
begin
  if FFontWeight <> Value then
  begin
    FFontWeight := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetFontStyle(const Value: TFontStyles);
begin
  if FFontStyle <> Value then
  begin
    FFontStyle := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetForeground(const Value: TCWSFMXTextForeground);
begin
  if FForeground <> Value then
  begin
    FForeground := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTextBlock.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTextBlock.SetTextAlignment(const Value: TTextAlign);
begin
  if FTextAlignment <> Value then
  begin
    FTextAlignment := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTextBlock.SetVertAlignment(const Value: TTextAlign);
begin
  if FVertAlignment <> Value then
  begin
    FVertAlignment := Value;
    Repaint;
  end;
end;

procedure TCWSFMXTextBlock.SetTextWrapping(const Value: TCWSFMXTextWrapping);
begin
  if FTextWrapping <> Value then
  begin
    FTextWrapping := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetTextTrimming(const Value: TCWSFMXTextTrimming);
begin
  if FTextTrimming <> Value then
  begin
    FTextTrimming := Value;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetMaxLines(const Value: Integer);
var
  V: Integer;
begin
  V := Max(0, Value);
  if FMaxLines <> V then
  begin
    FMaxLines := V;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetLineHeight(const Value: Single);
var
  V: Single;
begin
  V := Max(0, Value);
  if FLineHeight <> V then
  begin
    FLineHeight := V;
    ContentChanged;
  end;
end;

procedure TCWSFMXTextBlock.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    ContentChanged;
  end;
end;

end.
