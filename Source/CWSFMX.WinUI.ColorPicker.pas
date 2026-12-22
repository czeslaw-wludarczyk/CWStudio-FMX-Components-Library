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

unit CWSFMX.WinUI.ColorPicker;

{ WinUI 3 ColorPicker (controls/dev/ColorPicker: ColorPicker.xaml,
  ColorSpectrum.xaml, ColorPicker_themeresources.xaml), vertical layout.

  From the top: the color spectrum (hue across, saturation down in a box;
  hue around and saturation outwards in a ring) with the preview next to it,
  the value slider (black to the full color), the alpha slider, then the
  color model box (RGB / HSV) with the hex box, and one text box per
  channel. Every part can be hidden as in WinUI (IsColorSliderVisible,
  IsAlphaEnabled, IsAlphaSliderVisible, IsAlphaTextInputVisible,
  IsColorChannelTextInputVisible, IsHexInputVisible, IsColorPreviewVisible);
  IsMoreButtonVisible folds the text boxes behind a "More" button.

    Picker := TCWSFMXColorPicker.Create(Self);
    Picker.Parent := Self;
    Picker.Color := TAlphaColors.Teal;
    Picker.OnColorChanged := PickerChanged;   // Picker.Color

  The color is kept as hue, saturation, value and alpha, so the hue
  survives a gray. The spectrum, the sliders and the text boxes follow each
  other; the text boxes apply on Enter or when they lose the focus. With
  the keyboard: click a part, then the arrows move it (Shift: 10 steps).

  Measured on WinUI Gallery (dark, 100 %): spectrum 256 x 256 with 4 px
  corners, preview 44 px wide 12 px right of it (width 312); the selection
  is a 16 px ring, 2 px wide, black on light colors and white on dark ones,
  clipped by the spectrum; the slider track is 12 px high with 6 px corners,
  its center 32 px under the spectrum; the thumb is an 18 px circle
  (ControlSolidFillColorDefault, elevation ring) with a 10 px inner dot in
  TextFillColorPrimary; the model box (120 px) and the hex box (132 px) stand
  22 px under the track center, the channel boxes (120 px) every 44 px, the
  channel name 8 px right of its box. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.TextBox, CWSFMX.WinUI.ComboBox;

const
  WinUIColorPickerWidth = 312;           // ColorPickerVerticalOrientationMinWidth
  WinUIColorSpectrumSize = 256;          // ColorSpectrum MinWidth / MinHeight
  WinUIColorPreviewWidth = 44;
  WinUIColorPreviewGap = 12;             // Margin 12,0,0,0
  WinUIColorSliderTrackHeight = 12;
  WinUIColorSliderTrackRadius = 6;       // ColorPickerSliderCornerRadius
  WinUIColorSliderThumbSize = 18;        // SliderHorizontalThumbWidth
  WinUIColorSliderInnerThumbSize = 10;   // ColorPickerSliderInnerThumbWidth
  WinUIColorSliderRow = 32;              // slider height
  WinUIColorSliderFirstCenter = 32;      // track center under the spectrum (measured)
  WinUIColorSliderGap = 6;               // Margin 0,0,0,6
  WinUIColorInputRowHeight = 32;
  WinUIColorInputRowGap = 12;            // Margin 0,12,0,0
  WinUIColorChannelBoxWidth = 120;
  WinUIColorHexBoxWidth = 132;
  WinUIColorChannelLabelGap = 8;
  WinUIColorIndicatorSize = 16;
  WinUIColorIndicatorStroke = 2;

type
  TCWSFMXColorSpectrumShape = (cssBox, cssRing);
  TCWSFMXColorModel = (ccmRGB, ccmHSV);

  /// <summary>WinUI 3 ColorPicker.</summary>
  TCWSFMXColorPicker = class(TControl, ICWSFMXPaletteClient)
  private type
    TPart = (cpNone, cpSpectrum, cpValue, cpAlpha, cpMore);
  private
    FHue: Single;           // 0..360
    FSat: Single;           // 0..1
    FVal: Single;           // 0..1
    FAlpha: Single;         // 0..1
    FPreviousColor: TAlphaColor;
    FShape: TCWSFMXColorSpectrumShape;
    FModel: TCWSFMXColorModel;
    FColorSliderVisible: Boolean;
    FAlphaEnabled: Boolean;
    FAlphaSliderVisible: Boolean;
    FAlphaTextVisible: Boolean;
    FChannelTextVisible: Boolean;
    FHexVisible: Boolean;
    FPreviewVisible: Boolean;
    FMoreVisible: Boolean;
    FMoreExpanded: Boolean;
    FAutoSize: Boolean;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FUpdating: Integer;
    FLayingOut: Boolean;
    { Children: model box, hex box, four channel boxes. }
    FModelBox: TCWSFMXComboBox;
    FHexBox: TCWSFMXTextBox;
    FChannelBoxes: array[0..3] of TCWSFMXTextBox;
    { Layout (local coordinates). }
    FSpectrumRect: TRectF;
    FPreviewRect: TRectF;
    FValueTrack: TRectF;
    FAlphaTrack: TRectF;
    FMoreRect: TRectF;
    FChannelLabelTop: array[0..3] of Single;
    FChannelShown: array[0..3] of Boolean;
    { Spectrum picture, rebuilt when the value, the shape or the scale changes. }
    FSpectrum: TBitmap;
    FSpectrumVal: Single;
    FSpectrumShape: TCWSFMXColorSpectrumShape;
    FSpectrumScale: Single;
    FSpectrumGeneration: Integer;
    FDrag: TPart;
    FFocusPart: TPart;
    FFocusVisual: Boolean;
    FMoreHot: Boolean;
    FOnColorChanged: TNotifyEvent;
    function GetColor: TAlphaColor;
    procedure SetColor(const Value: TAlphaColor);
    procedure SetPreviousColor(const Value: TAlphaColor);
    procedure SetShape(const Value: TCWSFMXColorSpectrumShape);
    procedure SetModel(const Value: TCWSFMXColorModel);
    procedure SetBool(const AIndex: Integer; const Value: Boolean);
    function GetBool(const AIndex: Integer): Boolean;
    procedure SetAutoSize(const Value: Boolean);
    function GetPalette: TCWSFMXPalette;
    procedure SetHSVA(const AHue, ASat, AVal, AAlpha: Single; const AUpdateInputs: Boolean = True);
    procedure UpdateInputs;
    procedure ModelBoxChange(Sender: TObject);
    procedure HexBoxChange(Sender: TObject);
    procedure ChannelBoxChange(Sender: TObject);
    function PartAt(const APoint: TPointF): TPart;
    procedure DragTo(const APart: TPart; const APoint: TPointF);
    function AlphaShown: Boolean;
    function InputsShown: Boolean;
    procedure EnsureSpectrum(const AScale: Single);
    procedure PaintChecker(const ARect: TRectF; const ARadius: Single);
    procedure PaintSlider(const ATrack: TRectF; const AFrom, ATo: TAlphaColor; const AChecker: Boolean;
      const APosition: Single; const APart: TPart);
    procedure PaintFocusRing(const ARect: TRectF; const ARadius: Single);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
/// <summary>Takes the internal parts (Stored = False) into the tab order.</summary>
    function GetTabListClass: TTabListClass; override;
    function DoGetUpdateRect: TRectF; override;
    procedure Paint; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseLeave; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoExit; override;
    function GetDefaultSize: TSizeF; override;
    procedure DoColorChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Places the parts and the text boxes; with AutoSize sets Height.</summary>
    procedure UpdateLayout;
    /// <summary>Height of the content at the current settings.</summary>
    function DesiredHeight: Single;
    property Hue: Single read FHue;
    property Saturation: Single read FSat;
    property Value: Single read FVal;
    property Alpha: Single read FAlpha;
    /// <summary>Sets hue (0..360), saturation, value and alpha (0..1).</summary>
    procedure SetHSV(const AHue, ASaturation, AValue: Single; const AAlpha: Single = 1);
    property SpectrumRect: TRectF read FSpectrumRect;
    property ValueTrackRect: TRectF read FValueTrack;
    property AlphaTrackRect: TRectF read FAlphaTrack;
    property Palette: TCWSFMXPalette read GetPalette;
    /// <summary>For tests: the keyboard focus look on a part (1 spectrum, 2 value, 3 alpha).</summary>
    procedure SetFocusPart(const APart: Integer; const AFocusVisual: Boolean);
  published
    property Color: TAlphaColor read GetColor write SetColor default TAlphaColors.White;
    /// <summary>Shown in the lower half of the preview (Null = none).</summary>
    property PreviousColor: TAlphaColor read FPreviousColor write SetPreviousColor default TAlphaColors.Null;
    property ColorSpectrumShape: TCWSFMXColorSpectrumShape read FShape write SetShape default cssBox;
    /// <summary>Channels of the text boxes (the model box).</summary>
    property ColorModel: TCWSFMXColorModel read FModel write SetModel default ccmRGB;
    property IsColorSliderVisible: Boolean index 0 read GetBool write SetBool default True;
    property IsAlphaEnabled: Boolean index 1 read GetBool write SetBool default False;
    property IsAlphaSliderVisible: Boolean index 2 read GetBool write SetBool default True;
    property IsAlphaTextInputVisible: Boolean index 3 read GetBool write SetBool default True;
    property IsColorChannelTextInputVisible: Boolean index 4 read GetBool write SetBool default True;
    property IsHexInputVisible: Boolean index 5 read GetBool write SetBool default True;
    property IsColorPreviewVisible: Boolean index 6 read GetBool write SetBool default True;
    /// <summary>The text boxes fold behind a More / Less button.</summary>
    property IsMoreButtonVisible: Boolean index 7 read GetBool write SetBool default False;
    /// <summary>Height follows the content (default True).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    property OnColorChanged: TNotifyEvent read FOnColorChanged write FOnColorChanged;
    property Align;
    property Anchors;
    property CanFocus default True;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default True;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property Position;
    property ShowHint;
    property Size;
    property TabOrder;
    property TabStop;
    property Visible;
    property Width;
    property OnResize;
    property OnResized;
  end;

/// <summary>HSV (hue 0..360, saturation and value 0..1) to an opaque color.</summary>
function HSVToColor(const AHue, ASat, AVal: Single): TAlphaColor;
/// <summary>A color to HSV; AHue keeps its value for grays.</summary>
procedure ColorToHSV(const AColor: TAlphaColor; var AHue: Single; out ASat, AVal: Single);

implementation

uses
  System.SysUtils, System.Math, FMX.Forms, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Icon;

const
  ChannelNamesRGB: array[0..3] of string = ('Red', 'Green', 'Blue', 'Opacity');
  ChannelNamesHSV: array[0..3] of string = ('Hue', 'Saturation', 'Value', 'Opacity');
  CheckerSize = 4;
  MoreGlyphDown = #$E70D;
  MoreGlyphUp = #$E70E;
  MoreRowHeight = 32;

function HSVToColor(const AHue, ASat, AVal: Single): TAlphaColor;
var
  H, F, P, Q, T, R, G, B: Single;
  I: Integer;
begin
  H := AHue;
  while H >= 360 do
    H := H - 360;
  while H < 0 do
    H := H + 360;
  H := H / 60;
  I := Trunc(H);
  F := H - I;
  P := AVal * (1 - ASat);
  Q := AVal * (1 - ASat * F);
  T := AVal * (1 - ASat * (1 - F));
  case I of
    0: begin R := AVal; G := T; B := P; end;
    1: begin R := Q; G := AVal; B := P; end;
    2: begin R := P; G := AVal; B := T; end;
    3: begin R := P; G := Q; B := AVal; end;
    4: begin R := T; G := P; B := AVal; end;
  else
    R := AVal; G := P; B := Q;
  end;
  TAlphaColorRec(Result).A := 255;
  TAlphaColorRec(Result).R := Round(EnsureRange(R, 0, 1) * 255);
  TAlphaColorRec(Result).G := Round(EnsureRange(G, 0, 1) * 255);
  TAlphaColorRec(Result).B := Round(EnsureRange(B, 0, 1) * 255);
end;

procedure ColorToHSV(const AColor: TAlphaColor; var AHue: Single; out ASat, AVal: Single);
var
  R, G, B, Mx, Mn, D: Single;
begin
  R := TAlphaColorRec(AColor).R / 255;
  G := TAlphaColorRec(AColor).G / 255;
  B := TAlphaColorRec(AColor).B / 255;
  Mx := Max(R, Max(G, B));
  Mn := Min(R, Min(G, B));
  D := Mx - Mn;
  AVal := Mx;
  if Mx > 0 then
    ASat := D / Mx
  else
    ASat := 0;
  if D > 0 then
  begin
    if Mx = R then
      AHue := 60 * (G - B) / D
    else if Mx = G then
      AHue := 60 * ((B - R) / D + 2)
    else
      AHue := 60 * ((R - G) / D + 4);
    if AHue < 0 then
      AHue := AHue + 360;
  end;
end;

function WithAlpha(const AColor: TAlphaColor; const AAlpha: Single): TAlphaColor;
begin
  Result := AColor;
  TAlphaColorRec(Result).A := Round(EnsureRange(AAlpha, 0, 1) * 255);
end;

function Luminance(const AColor: TAlphaColor): Single;
begin
  Result := (0.2126 * TAlphaColorRec(AColor).R + 0.7152 * TAlphaColorRec(AColor).G +
    0.0722 * TAlphaColorRec(AColor).B) / 255;
end;

{ TCWSFMXColorPicker }

constructor TCWSFMXColorPicker.Create(AOwner: TComponent);

  function MakeBox: TCWSFMXTextBox;
  begin
    Result := TCWSFMXTextBox.Create(Self);
    Result.Stored := False;
    Result.Locked := True;
    Result.Parent := Self;
    Result.Width := WinUIColorChannelBoxWidth;
    Result.Height := WinUIColorInputRowHeight;
  end;

var
  I: Integer;
begin
  inherited;
  FHue := 0;
  FSat := 0;
  FVal := 1;
  FAlpha := 1;
  FPreviousColor := TAlphaColors.Null;
  FColorSliderVisible := True;
  FAlphaSliderVisible := True;
  FAlphaTextVisible := True;
  FChannelTextVisible := True;
  FHexVisible := True;
  FPreviewVisible := True;
  FAutoSize := True;
  FSpectrumVal := -1;
  CanFocus := True;
  HitTest := True;
  AutoCapture := True;

  FModelBox := TCWSFMXComboBox.Create(Self);
  FModelBox.Stored := False;
  FModelBox.Locked := True;
  FModelBox.Parent := Self;
  FModelBox.Width := WinUIColorChannelBoxWidth;
  FModelBox.Height := WinUIColorInputRowHeight;
  FModelBox.Items.Add('RGB');
  FModelBox.Items.Add('HSV');
  FModelBox.ItemIndex := 0;
  FModelBox.OnChange := ModelBoxChange;

  FHexBox := MakeBox;
  FHexBox.Width := WinUIColorHexBoxWidth;
  FHexBox.OnChange := HexBoxChange;
  for I := 0 to 3 do
  begin
    FChannelBoxes[I] := MakeBox;
    FChannelBoxes[I].Tag := I;
    FChannelBoxes[I].OnChange := ChannelBoxChange;
  end;
  UpdateInputs;
end;

destructor TCWSFMXColorPicker.Destroy;
begin
  FSpectrum.Free;
  inherited;
end;

function TCWSFMXColorPicker.GetDefaultSize: TSizeF;
begin
  Result := TSizeF.Create(WinUIColorPickerWidth, 486);
end;

function TCWSFMXColorPicker.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXColorPicker.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXColorPicker.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXColorPicker.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXColorPicker.Loaded;
begin
  inherited;
  UpdateInputs;
  UpdateLayout;
end;

procedure TCWSFMXColorPicker.Resize;
begin
  inherited;
  UpdateLayout;
end;

function TCWSFMXColorPicker.GetColor: TAlphaColor;
begin
  Result := WithAlpha(HSVToColor(FHue, FSat, FVal), FAlpha);
end;

procedure TCWSFMXColorPicker.SetColor(const Value: TAlphaColor);
var
  H, S, V: Single;
begin
  if Value = GetColor then
    Exit;
  H := FHue;
  ColorToHSV(Value, H, S, V);
  SetHSVA(H, S, V, TAlphaColorRec(Value).A / 255);
end;

procedure TCWSFMXColorPicker.SetHSV(const AHue, ASaturation, AValue: Single; const AAlpha: Single);
begin
  SetHSVA(AHue, ASaturation, AValue, AAlpha);
end;

procedure TCWSFMXColorPicker.SetHSVA(const AHue, ASat, AVal, AAlpha: Single; const AUpdateInputs: Boolean);
var
  Old: TAlphaColor;
  H: Single;
begin
  Old := GetColor;
  H := AHue;
  while H >= 360 do
    H := H - 360;
  while H < 0 do
    H := H + 360;
  FHue := H;
  FSat := EnsureRange(ASat, 0, 1);
  FVal := EnsureRange(AVal, 0, 1);
  if FAlphaEnabled then
    FAlpha := EnsureRange(AAlpha, 0, 1)
  else
    FAlpha := 1;
  if AUpdateInputs then
    UpdateInputs;
  Repaint;
  if GetColor <> Old then
    DoColorChanged;
end;

procedure TCWSFMXColorPicker.DoColorChanged;
begin
  if Assigned(FOnColorChanged) and not (csLoading in ComponentState) then
    FOnColorChanged(Self);
end;

procedure TCWSFMXColorPicker.SetPreviousColor(const Value: TAlphaColor);
begin
  if FPreviousColor <> Value then
  begin
    FPreviousColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXColorPicker.SetShape(const Value: TCWSFMXColorSpectrumShape);
begin
  if FShape <> Value then
  begin
    FShape := Value;
    Repaint;
  end;
end;

procedure TCWSFMXColorPicker.SetModel(const Value: TCWSFMXColorModel);
begin
  if FModel <> Value then
  begin
    FModel := Value;
    Inc(FUpdating);
    try
      FModelBox.ItemIndex := Ord(Value);
    finally
      Dec(FUpdating);
    end;
    UpdateInputs;
    Repaint;
  end;
end;

function TCWSFMXColorPicker.GetBool(const AIndex: Integer): Boolean;
begin
  case AIndex of
    0: Result := FColorSliderVisible;
    1: Result := FAlphaEnabled;
    2: Result := FAlphaSliderVisible;
    3: Result := FAlphaTextVisible;
    4: Result := FChannelTextVisible;
    5: Result := FHexVisible;
    6: Result := FPreviewVisible;
  else
    Result := FMoreVisible;
  end;
end;

procedure TCWSFMXColorPicker.SetBool(const AIndex: Integer; const Value: Boolean);
begin
  if GetBool(AIndex) = Value then
    Exit;
  case AIndex of
    0: FColorSliderVisible := Value;
    1:
      begin
        FAlphaEnabled := Value;
        if not Value then
          FAlpha := 1;
      end;
    2: FAlphaSliderVisible := Value;
    3: FAlphaTextVisible := Value;
    4: FChannelTextVisible := Value;
    5: FHexVisible := Value;
    6: FPreviewVisible := Value;
  else
    FMoreVisible := Value;
    FMoreExpanded := False;
  end;
  UpdateInputs;
  UpdateLayout;
end;

procedure TCWSFMXColorPicker.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    UpdateLayout;
  end;
end;

function TCWSFMXColorPicker.AlphaShown: Boolean;
begin
  Result := FAlphaEnabled and FAlphaSliderVisible;
end;

function TCWSFMXColorPicker.InputsShown: Boolean;
begin
  Result := not FMoreVisible or FMoreExpanded;
end;

procedure TCWSFMXColorPicker.UpdateInputs;
var
  C: TAlphaColor;
  Values: array[0..3] of Integer;
  I: Integer;
begin
  if (FHexBox = nil) or (FUpdating > 0) then
    Exit;
  Inc(FUpdating);
  try
    C := GetColor;
    if FAlphaEnabled then
      FHexBox.Text := '#' + IntToHex(C, 8)
    else
      FHexBox.Text := '#' + IntToHex(C and $FFFFFF, 6);
    if FModel = ccmRGB then
    begin
      Values[0] := TAlphaColorRec(C).R;
      Values[1] := TAlphaColorRec(C).G;
      Values[2] := TAlphaColorRec(C).B;
    end
    else
    begin
      Values[0] := Round(FHue) mod 360;
      Values[1] := Round(FSat * 100);
      Values[2] := Round(FVal * 100);
    end;
    Values[3] := Round(FAlpha * 100);
    for I := 0 to 3 do
      FChannelBoxes[I].Text := IntToStr(Values[I]);
  finally
    Dec(FUpdating);
  end;
end;

procedure TCWSFMXColorPicker.ModelBoxChange(Sender: TObject);
begin
  if FUpdating > 0 then
    Exit;
  if FModelBox.ItemIndex = 1 then
    FModel := ccmHSV
  else
    FModel := ccmRGB;
  UpdateInputs;
  Repaint;
end;

procedure TCWSFMXColorPicker.HexBoxChange(Sender: TObject);
var
  S: string;
  N: Int64;
  C: TAlphaColor;
  H, Sa, V: Single;
begin
  if FUpdating > 0 then
    Exit;
  S := Trim(FHexBox.Text);
  if S.StartsWith('#') then
    Delete(S, 1, 1);
  if ((Length(S) = 6) or (Length(S) = 8)) and TryStrToInt64('$' + S, N) then
  begin
    if Length(S) = 6 then
      C := TAlphaColor($FF000000 or Cardinal(N))
    else
      C := TAlphaColor(Cardinal(N));
    H := FHue;
    ColorToHSV(C, H, Sa, V);
    SetHSVA(H, Sa, V, TAlphaColorRec(C).A / 255);
  end
  else
    UpdateInputs;
end;

procedure TCWSFMXColorPicker.ChannelBoxChange(Sender: TObject);
var
  Index, N: Integer;
  C: TAlphaColor;
  H, S, V: Single;
begin
  if FUpdating > 0 then
    Exit;
  Index := TCWSFMXTextBox(Sender).Tag;
  if not TryStrToInt(Trim(TCWSFMXTextBox(Sender).Text.Replace('%', '')), N) then
  begin
    UpdateInputs;
    Exit;
  end;
  if Index = 3 then
  begin
    SetHSVA(FHue, FSat, FVal, EnsureRange(N, 0, 100) / 100);
    Exit;
  end;
  if FModel = ccmRGB then
  begin
    C := GetColor;
    case Index of
      0: TAlphaColorRec(C).R := EnsureRange(N, 0, 255);
      1: TAlphaColorRec(C).G := EnsureRange(N, 0, 255);
    else
      TAlphaColorRec(C).B := EnsureRange(N, 0, 255);
    end;
    H := FHue;
    ColorToHSV(C, H, S, V);
    SetHSVA(H, S, V, FAlpha);
  end
  else
    case Index of
      0: SetHSVA(EnsureRange(N, 0, 359), FSat, FVal, FAlpha);
      1: SetHSVA(FHue, EnsureRange(N, 0, 100) / 100, FVal, FAlpha);
    else
      SetHSVA(FHue, FSat, EnsureRange(N, 0, 100) / 100, FAlpha);
    end;
end;

function TCWSFMXColorPicker.DesiredHeight: Single;
var
  Y: Single;
  I, Rows: Integer;
begin
  Y := WinUIColorSpectrumSize;
  // Sliders: the first track center 32 px under the spectrum, then rows of 38.
  if FColorSliderVisible then
    Y := Y + WinUIColorSliderFirstCenter - WinUIColorSliderRow / 2 + WinUIColorSliderRow;
  if AlphaShown then
  begin
    if FColorSliderVisible then
      Y := Y + WinUIColorSliderGap + WinUIColorSliderRow
    else
      Y := Y + WinUIColorSliderFirstCenter - WinUIColorSliderRow / 2 + WinUIColorSliderRow;
  end;
  if FMoreVisible then
    Y := Y + WinUIColorSliderGap + MoreRowHeight;
  if InputsShown then
  begin
    Rows := 0;
    if FChannelTextVisible or FHexVisible then
      Inc(Rows);
    if FChannelTextVisible then
    begin
      Inc(Rows, 3);
      if FAlphaEnabled and FAlphaTextVisible then
        Inc(Rows);
    end;
    for I := 1 to Rows do
    begin
      if (I = 1) and not FMoreVisible and (FColorSliderVisible or AlphaShown) then
        Y := Y + WinUIColorSliderGap
      else
        Y := Y + WinUIColorInputRowGap;
      Y := Y + WinUIColorInputRowHeight;
    end;
  end;
  Result := Y;
end;

procedure TCWSFMXColorPicker.UpdateLayout;
var
  Y: Single;
  I: Integer;
  ShowChannel, ShowRow: Boolean;
begin
  if FLayingOut or (FModelBox = nil) or (csLoading in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  FLayingOut := True;
  try
    if FAutoSize and (Align in [TAlignLayout.None, TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop,
      TAlignLayout.MostBottom, TAlignLayout.Horizontal, TAlignLayout.HorzCenter]) then
      Height := DesiredHeight;
    FSpectrumRect := TRectF.Create(0, 0, WinUIColorSpectrumSize, WinUIColorSpectrumSize);
    if FPreviewVisible then
      FPreviewRect := TRectF.Create(WinUIColorSpectrumSize + WinUIColorPreviewGap, 0,
        WinUIColorSpectrumSize + WinUIColorPreviewGap + WinUIColorPreviewWidth, WinUIColorSpectrumSize)
    else
      FPreviewRect := TRectF.Empty;
    Y := WinUIColorSpectrumSize;
    FValueTrack := TRectF.Empty;
    FAlphaTrack := TRectF.Empty;
    if FColorSliderVisible then
    begin
      Y := Y + WinUIColorSliderFirstCenter - WinUIColorSliderRow / 2;
      FValueTrack := TRectF.Create(0, Y + (WinUIColorSliderRow - WinUIColorSliderTrackHeight) / 2,
        WinUIColorPickerWidth, Y + (WinUIColorSliderRow + WinUIColorSliderTrackHeight) / 2);
      Y := Y + WinUIColorSliderRow;
    end;
    if AlphaShown then
    begin
      if FColorSliderVisible then
        Y := Y + WinUIColorSliderGap
      else
        Y := Y + WinUIColorSliderFirstCenter - WinUIColorSliderRow / 2;
      FAlphaTrack := TRectF.Create(0, Y + (WinUIColorSliderRow - WinUIColorSliderTrackHeight) / 2,
        WinUIColorPickerWidth, Y + (WinUIColorSliderRow + WinUIColorSliderTrackHeight) / 2);
      Y := Y + WinUIColorSliderRow;
    end;
    if FMoreVisible then
    begin
      Y := Y + WinUIColorSliderGap;
      FMoreRect := TRectF.Create(WinUIColorPickerWidth - 96, Y, WinUIColorPickerWidth, Y + MoreRowHeight);
      Y := Y + MoreRowHeight;
    end
    else
      FMoreRect := TRectF.Empty;

    // Text inputs: the model and hex row, then one row per channel.
    ShowRow := InputsShown and (FChannelTextVisible or FHexVisible);
    if ShowRow then
    begin
      if not FMoreVisible and (FColorSliderVisible or AlphaShown) then
        Y := Y + WinUIColorSliderGap
      else
        Y := Y + WinUIColorInputRowGap;
    end;
    FModelBox.Visible := ShowRow and FChannelTextVisible;
    FHexBox.Visible := ShowRow and FHexVisible;
    if ShowRow then
    begin
      FModelBox.SetBounds(0, Y, WinUIColorChannelBoxWidth, WinUIColorInputRowHeight);
      FHexBox.SetBounds(WinUIColorPickerWidth - WinUIColorHexBoxWidth, Y, WinUIColorHexBoxWidth,
        WinUIColorInputRowHeight);
      Y := Y + WinUIColorInputRowHeight;
    end;
    for I := 0 to 3 do
    begin
      ShowChannel := InputsShown and FChannelTextVisible and ((I < 3) or (FAlphaEnabled and FAlphaTextVisible));
      FChannelShown[I] := ShowChannel;
      FChannelBoxes[I].Visible := ShowChannel;
      if ShowChannel then
      begin
        Y := Y + WinUIColorInputRowGap;
        FChannelBoxes[I].SetBounds(0, Y, WinUIColorChannelBoxWidth, WinUIColorInputRowHeight);
        FChannelLabelTop[I] := Y;
        Y := Y + WinUIColorInputRowHeight;
      end;
    end;
  finally
    FLayingOut := False;
  end;
  Repaint;
end;

procedure TCWSFMXColorPicker.EnsureSpectrum(const AScale: Single);
var
  W, X, Y: Integer;
  Data: TBitmapData;
  Row: PCardinal;
  C: TAlphaColor;
  Half, DX, DY, Dist, Cover, Radius, Corner, A, S, H: Single;
  CX, CY, Size: Single;
begin
  W := Max(1, Round(WinUIColorSpectrumSize * AScale));
  if (FSpectrum <> nil) and (FSpectrum.Width = W) and SameValue(FSpectrumVal, FVal) and
    (FSpectrumShape = FShape) and (FSpectrumGeneration = CWSFMXBitmapGeneration) then
    Exit;
  if FSpectrum = nil then
    FSpectrum := TBitmap.Create;
  FSpectrum.SetSize(W, W);
  FSpectrumVal := FVal;
  FSpectrumShape := FShape;
  FSpectrumScale := AScale;
  FSpectrumGeneration := CWSFMXBitmapGeneration;
  Size := W;
  Half := Size / 2;
  Corner := WinUIControlCornerRadius * AScale;
  if not FSpectrum.Map(TMapAccess.Write, Data) then
    Exit;
  try
    for Y := 0 to W - 1 do
    begin
      Row := Data.GetScanline(Y);
      for X := 0 to W - 1 do
      begin
        CX := X + 0.5;
        CY := Y + 0.5;
        if FShape = cssRing then
        begin
          DX := CX - Half;
          DY := CY - Half;
          Dist := Sqrt(DX * DX + DY * DY);
          Cover := EnsureRange(Half - Dist + 0.5, 0, 1);
          // Hue clockwise from the right (screen y down), saturation outwards.
          H := RadToDeg(ArcTan2(DY, DX));
          if H < 0 then
            H := H + 360;
          S := Min(1, Dist / Half);
        end
        else
        begin
          H := CX / Size * 360;
          S := 1 - CY / Size;
          // Rounded corners: coverage from the distance to the corner circle.
          Cover := 1;
          DX := 0;
          DY := 0;
          if CX < Corner then
            DX := Corner - CX
          else if CX > Size - Corner then
            DX := CX - (Size - Corner);
          if CY < Corner then
            DY := Corner - CY
          else if CY > Size - Corner then
            DY := CY - (Size - Corner);
          if (DX > 0) and (DY > 0) then
          begin
            Radius := Sqrt(DX * DX + DY * DY);
            Cover := EnsureRange(Corner - Radius + 0.5, 0, 1);
          end;
        end;
        C := HSVToColor(H, S, FVal);
        A := Cover;
        // Premultiplied BGRA.
        Row^ := (Cardinal(Round(A * 255)) shl 24) or
          (Cardinal(Round(TAlphaColorRec(C).R * A)) shl 16) or
          (Cardinal(Round(TAlphaColorRec(C).G * A)) shl 8) or
          Cardinal(Round(TAlphaColorRec(C).B * A));
        Inc(Row);
      end;
    end;
  finally
    FSpectrum.Unmap(Data);
  end;
end;

procedure TCWSFMXColorPicker.PaintChecker(const ARect: TRectF; const ARadius: Single);
var
  Pal: TCWSFMXPalette;
  X, Y: Single;
  I, J: Integer;
  Light, Dark: TAlphaColor;
  Save: TCanvasSaveState;
begin
  Pal := Palette;
  if Pal.IsDark then
  begin
    Light := $FF5A5A5A;
    Dark := $FF3A3A3A;
  end
  else
  begin
    Light := $FFFFFFFF;
    Dark := $FFD0D0D0;
  end;
  FillRoundRect(Canvas, ARect, ARadius, Light, AbsoluteOpacity);
  Save := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(ARect);
    J := 0;
    Y := ARect.Top;
    while Y < ARect.Bottom do
    begin
      I := J;
      X := ARect.Left;
      while X < ARect.Right do
      begin
        if Odd(I) then
          FillRoundRect(Canvas, TRectF.Create(X, Y, Min(X + CheckerSize, ARect.Right),
            Min(Y + CheckerSize, ARect.Bottom)), 0, Dark, AbsoluteOpacity);
        X := X + CheckerSize;
        Inc(I);
      end;
      Y := Y + CheckerSize;
      Inc(J);
    end;
  finally
    Canvas.RestoreState(Save);
  end;
end;

function TCWSFMXColorPicker.DoGetUpdateRect: TRectF;
begin
  // The focus ring of a part at the edge lies outside the bounds. FMX widens
  // the rect only while the control is focused, so on exit the ring would
  // stay on the screen.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(4, 4);
end;

procedure TCWSFMXColorPicker.PaintFocusRing(const ARect: TRectF; const ARadius: Single);
var
  Pal: TCWSFMXPalette;
  R: TRectF;
begin
  Pal := Palette;
  R := ARect;
  R.Inflate(3, 3);
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(ARadius + 3),
    TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
    WinUIFocusStrokeOuterThickness), TAlphaColors.Null, Pal.FocusStrokeOuter, AbsoluteOpacity);
  R.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(ARadius + 1),
    TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
    WinUIFocusStrokeInnerThickness), TAlphaColors.Null, Pal.FocusStrokeInner, AbsoluteOpacity);
end;

procedure TCWSFMXColorPicker.PaintSlider(const ATrack: TRectF; const AFrom, ATo: TAlphaColor;
  const AChecker: Boolean; const APosition: Single; const APart: TPart);
var
  Pal: TCWSFMXPalette;
  Path: TPathData;
  Half, CX, CY, R: Single;
  Outer, Inner, Dot: TRectF;
  P0, P1: TGradientPoint;
  Edge, Body: TAlphaColor;
begin
  if ATrack.IsEmpty then
    Exit;
  Pal := Palette;
  if AChecker then
    PaintChecker(ATrack, WinUIColorSliderTrackRadius);
  // The track: a horizontal gradient with 6 px corners.
  Path := TPathData.Create;
  try
    AddRoundRect(Path, ATrack, TCWSFMXCornerRadii.Uniform(WinUIColorSliderTrackRadius), True);
    Canvas.Fill.Kind := TBrushKind.Gradient;
    Canvas.Fill.Gradient.Style := TGradientStyle.Linear;
    Canvas.Fill.Gradient.StartPosition.Point := TPointF.Create(0, 0.5);
    Canvas.Fill.Gradient.StopPosition.Point := TPointF.Create(1, 0.5);
    Canvas.Fill.Gradient.Points.Clear;
    P0 := TGradientPoint(Canvas.Fill.Gradient.Points.Add);
    P0.Color := AFrom;
    P0.Offset := 0;
    P1 := TGradientPoint(Canvas.Fill.Gradient.Points.Add);
    P1.Color := ATo;
    P1.Offset := 1;
    if AbsoluteEnabled then
      Canvas.FillPath(Path, AbsoluteOpacity)
    else
      Canvas.FillPath(Path, AbsoluteOpacity * 0.4);
  finally
    Path.Free;
  end;

  // The thumb: 18 px circle with the elevation ring and a 10 px dot.
  Half := WinUIColorSliderThumbSize / 2;
  CX := ATrack.Left + Half + APosition * (ATrack.Width - WinUIColorSliderThumbSize);
  CY := (ATrack.Top + ATrack.Bottom) / 2;
  Outer := TRectF.Create(CX - Half, CY - Half, CX + Half, CY + Half);
  Inner := Outer;
  Inner.Inflate(-WinUIElevationBorderWidth, -WinUIElevationBorderWidth);
  FillRoundRect(Canvas, Inner, Half - 1, Pal.ControlSolidFillDefault, AbsoluteOpacity);
  if Pal.IsDark then
  begin
    Edge := Pal.ControlStrokeSecondary;
    Body := Pal.ControlStrokeDefault;
  end
  else
  begin
    Edge := Pal.ControlStrokeDefault;
    Body := Pal.ControlStrokeSecondary;
  end;
  Path := TPathData.Create;
  try
    AddRoundRect(Path, Outer, TCWSFMXCornerRadii.Uniform(Half), True);
    AddRoundRect(Path, Inner, TCWSFMXCornerRadii.Uniform(Half - 1), False);
    Canvas.Fill.Kind := TBrushKind.Gradient;
    Canvas.Fill.Gradient.Style := TGradientStyle.Linear;
    Canvas.Fill.Gradient.StartPosition.Point := TPointF.Create(0, 0);
    Canvas.Fill.Gradient.StopPosition.Point := TPointF.Create(0, 1);
    Canvas.Fill.Gradient.Points.Clear;
    P0 := TGradientPoint(Canvas.Fill.Gradient.Points.Add);
    P1 := TGradientPoint(Canvas.Fill.Gradient.Points.Add);
    if Pal.IsDark then
    begin
      P0.Color := Edge;
      P0.Offset := 0;
      P1.Color := Body;
      P1.Offset := 3 / Outer.Height;
    end
    else
    begin
      P0.Color := Body;
      P0.Offset := 1 - 3 / Outer.Height;
      P1.Color := Edge;
      P1.Offset := 1;
    end;
    Canvas.FillPath(Path, AbsoluteOpacity);
  finally
    Path.Free;
  end;
  R := WinUIColorSliderInnerThumbSize / 2;
  if FDrag = APart then
    R := R * 0.8;
  Dot := TRectF.Create(CX - R, CY - R, CX + R, CY + R);
  if AbsoluteEnabled then
    FillRoundRect(Canvas, Dot, R, Pal.TextFillPrimary, AbsoluteOpacity)
  else
    FillRoundRect(Canvas, Dot, R, Pal.ControlStrongFillDisabled, AbsoluteOpacity);
  if IsFocused and FFocusVisual and (FFocusPart = APart) then
    PaintFocusRing(TRectF.Create(ATrack.Left, CY - Half, ATrack.Right, CY + Half), Half);
end;

procedure TCWSFMXColorPicker.Paint;
var
  Pal: TCWSFMXPalette;
  Scale, Angle, Dist: Single;
  Sel: TPointF;
  R, Top, Bottom: TRectF;
  Ring: TPathData;
  RingColor, Full: TAlphaColor;
  Save: TCanvasSaveState;
  I: Integer;
  Names: array[0..3] of string;
  Glyph: string;
begin
  Pal := Palette;
  Scale := Canvas.Scale;
  if Scale <= 0 then
    Scale := 1;

  // Spectrum picture.
  EnsureSpectrum(Scale);
  if FSpectrum <> nil then
  begin
    if AbsoluteEnabled then
      Dist := AbsoluteOpacity
    else
      Dist := AbsoluteOpacity * 0.4;
    Canvas.DrawBitmap(FSpectrum, TRectF.Create(0, 0, FSpectrum.Width, FSpectrum.Height), FSpectrumRect, Dist, False);
  end;

  // Selection ring, clipped by the spectrum.
  if FShape = cssRing then
  begin
    Angle := DegToRad(FHue);
    Dist := FSat * FSpectrumRect.Width / 2;
    Sel := TPointF.Create(FSpectrumRect.CenterPoint.X + Cos(Angle) * Dist,
      FSpectrumRect.CenterPoint.Y + Sin(Angle) * Dist);
  end
  else
    Sel := TPointF.Create(FSpectrumRect.Left + FHue / 360 * FSpectrumRect.Width,
      FSpectrumRect.Top + (1 - FSat) * FSpectrumRect.Height);
  if Luminance(HSVToColor(FHue, FSat, FVal)) > 0.5 then
    RingColor := TAlphaColors.Black
  else
    RingColor := TAlphaColors.White;
  Save := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(FSpectrumRect);
    R := TRectF.Create(Sel.X - WinUIColorIndicatorSize / 2, Sel.Y - WinUIColorIndicatorSize / 2,
      Sel.X + WinUIColorIndicatorSize / 2, Sel.Y + WinUIColorIndicatorSize / 2);
    Ring := TPathData.Create;
    try
      AddRoundRect(Ring, R, TCWSFMXCornerRadii.Uniform(WinUIColorIndicatorSize / 2), True);
      R.Inflate(-WinUIColorIndicatorStroke, -WinUIColorIndicatorStroke);
      AddRoundRect(Ring, R, TCWSFMXCornerRadii.Uniform(WinUIColorIndicatorSize / 2 - WinUIColorIndicatorStroke), False);
      Canvas.Fill.Kind := TBrushKind.Solid;
      Canvas.Fill.Color := RingColor;
      Canvas.FillPath(Ring, AbsoluteOpacity);
    finally
      Ring.Free;
    end;
  finally
    Canvas.RestoreState(Save);
  end;
  if IsFocused and FFocusVisual and (FFocusPart = cpSpectrum) then
    if FShape = cssRing then
      PaintFocusRing(FSpectrumRect, FSpectrumRect.Width / 2)
    else
      PaintFocusRing(FSpectrumRect, WinUIControlCornerRadius);

  // Preview: the color (over a checkerboard when it is translucent) and the
  // previous color in the lower half.
  if not FPreviewRect.IsEmpty then
  begin
    if FAlpha < 1 then
      PaintChecker(FPreviewRect, WinUIControlCornerRadius);
    if FPreviousColor <> TAlphaColors.Null then
    begin
      Top := FPreviewRect;
      Top.Bottom := FPreviewRect.Top + FPreviewRect.Height / 2;
      Bottom := FPreviewRect;
      Bottom.Top := Top.Bottom;
      DrawRoundRectBorder(Canvas, Top, TCWSFMXCornerRadii.Create(WinUIControlCornerRadius, WinUIControlCornerRadius,
        0, 0), TRectF.Empty, GetColor, TAlphaColors.Null, AbsoluteOpacity);
      DrawRoundRectBorder(Canvas, Bottom, TCWSFMXCornerRadii.Create(0, 0, WinUIControlCornerRadius,
        WinUIControlCornerRadius), TRectF.Empty, FPreviousColor, TAlphaColors.Null, AbsoluteOpacity);
    end
    else
      FillRoundRect(Canvas, FPreviewRect, WinUIControlCornerRadius, GetColor, AbsoluteOpacity);
  end;

  // Sliders.
  Full := HSVToColor(FHue, FSat, 1);
  PaintSlider(FValueTrack, TAlphaColors.Black, Full, False, FVal, cpValue);
  Full := HSVToColor(FHue, FSat, FVal);
  PaintSlider(FAlphaTrack, WithAlpha(Full, 0), Full, True, FAlpha, cpAlpha);

  // More / Less button.
  if not FMoreRect.IsEmpty then
  begin
    if FMoreHot then
      FillRoundRect(Canvas, FMoreRect, WinUIControlCornerRadius, Pal.SubtleFillSecondary, AbsoluteOpacity);
    if FMoreExpanded then
      Glyph := MoreGlyphUp
    else
      Glyph := MoreGlyphDown;
    R := FMoreRect;
    R.Right := R.Right - 32;
    if FMoreExpanded then
      DrawWinUIText(Canvas, R, 'Less', WinUITextFontFamily, WinUIControlFontSize, TFontWeight.Regular,
        Pal.TextFillPrimary, AbsoluteOpacity, TTextAlign.Trailing, TTextAlign.Center)
    else
      DrawWinUIText(Canvas, R, 'More', WinUITextFontFamily, WinUIControlFontSize, TFontWeight.Regular,
        Pal.TextFillPrimary, AbsoluteOpacity, TTextAlign.Trailing, TTextAlign.Center);
    R := TRectF.Create(FMoreRect.Right - 32, FMoreRect.Top, FMoreRect.Right, FMoreRect.Bottom);
    DrawIconGlyph(Canvas, R, Glyph, '', 12, Pal.TextFillPrimary, AbsoluteOpacity);
  end;

  // Channel names right of their boxes.
  for I := 0 to 3 do
    if FModel = ccmRGB then
      Names[I] := ChannelNamesRGB[I]
    else
      Names[I] := ChannelNamesHSV[I];
  if AbsoluteEnabled then
    RingColor := Pal.TextFillPrimary
  else
    RingColor := Pal.TextFillDisabled;
  for I := 0 to 3 do
    if FChannelShown[I] then
      DrawWinUIText(Canvas, TRectF.Create(WinUIColorChannelBoxWidth + WinUIColorChannelLabelGap, FChannelLabelTop[I],
        Width, FChannelLabelTop[I] + WinUIColorInputRowHeight), Names[I], WinUITextFontFamily, WinUIControlFontSize,
        TFontWeight.Regular, RingColor, AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
end;

function TCWSFMXColorPicker.PartAt(const APoint: TPointF): TPart;
var
  R: TRectF;
  D: Single;
begin
  if FSpectrumRect.Contains(APoint) then
  begin
    if FShape = cssRing then
    begin
      D := APoint.Distance(FSpectrumRect.CenterPoint);
      if D <= FSpectrumRect.Width / 2 + 2 then
        Exit(cpSpectrum);
    end
    else
      Exit(cpSpectrum);
  end;
  R := FValueTrack;
  R.Inflate(0, (WinUIColorSliderRow - WinUIColorSliderTrackHeight) / 2);
  if not FValueTrack.IsEmpty and R.Contains(APoint) then
    Exit(cpValue);
  R := FAlphaTrack;
  R.Inflate(0, (WinUIColorSliderRow - WinUIColorSliderTrackHeight) / 2);
  if not FAlphaTrack.IsEmpty and R.Contains(APoint) then
    Exit(cpAlpha);
  if not FMoreRect.IsEmpty and FMoreRect.Contains(APoint) then
    Exit(cpMore);
  Result := cpNone;
end;

procedure TCWSFMXColorPicker.DragTo(const APart: TPart; const APoint: TPointF);
var
  DX, DY, H, S, T: Single;
  Track: TRectF;
begin
  case APart of
    cpSpectrum:
      if FShape = cssRing then
      begin
        DX := APoint.X - FSpectrumRect.CenterPoint.X;
        DY := APoint.Y - FSpectrumRect.CenterPoint.Y;
        H := RadToDeg(ArcTan2(DY, DX));
        if H < 0 then
          H := H + 360;
        S := Min(1, Sqrt(DX * DX + DY * DY) / (FSpectrumRect.Width / 2));
        SetHSVA(H, S, FVal, FAlpha);
      end
      else
        SetHSVA(EnsureRange((APoint.X - FSpectrumRect.Left) / FSpectrumRect.Width, 0, 0.99999) * 360,
          1 - EnsureRange((APoint.Y - FSpectrumRect.Top) / FSpectrumRect.Height, 0, 1), FVal, FAlpha);
    cpValue, cpAlpha:
      begin
        if APart = cpValue then
          Track := FValueTrack
        else
          Track := FAlphaTrack;
        T := EnsureRange((APoint.X - Track.Left - WinUIColorSliderThumbSize / 2) /
          Max(1, Track.Width - WinUIColorSliderThumbSize), 0, 1);
        if APart = cpValue then
          SetHSVA(FHue, FSat, T, FAlpha)
        else
          SetHSVA(FHue, FSat, FVal, T);
      end;
  end;
end;

procedure TCWSFMXColorPicker.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Part: TPart;
begin
  inherited;
  if (Button <> TMouseButton.mbLeft) or not AbsoluteEnabled then
    Exit;
  Part := PartAt(TPointF.Create(X, Y));
  FFocusVisual := False;
  if Part = cpMore then
  begin
    FMoreExpanded := not FMoreExpanded;
    UpdateLayout;
    Exit;
  end;
  if Part = cpNone then
    Exit;
  FFocusPart := Part;
  FDrag := Part;
  DragTo(Part, TPointF.Create(X, Y));
end;

procedure TCWSFMXColorPicker.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Hot: Boolean;
begin
  inherited;
  if (FDrag <> cpNone) and not (ssLeft in Shift) then
  begin
    // The pointer left the window with the button held (FMX moves to
    // -9999, -9999): keep the drag, ignore the position.
    if MouseLeftButtonDown then
      Exit;
    // A release the picker did not see (a modal window or another window took it).
    FDrag := cpNone;
    ReleaseCapture;
    Repaint;
  end;
  if FDrag <> cpNone then
    DragTo(FDrag, TPointF.Create(X, Y));
  Hot := not FMoreRect.IsEmpty and FMoreRect.Contains(TPointF.Create(X, Y));
  if Hot <> FMoreHot then
  begin
    FMoreHot := Hot;
    Repaint;
  end;
end;

procedure TCWSFMXColorPicker.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FDrag <> cpNone then
  begin
    FDrag := cpNone;
    Repaint;
  end;
end;

procedure TCWSFMXColorPicker.DoMouseLeave;
begin
  inherited;
  if FMoreHot then
  begin
    FMoreHot := False;
    Repaint;
  end;
end;

procedure TCWSFMXColorPicker.DoExit;
begin
  inherited;
  FFocusVisual := False;
  Repaint;
end;

procedure TCWSFMXColorPicker.SetFocusPart(const APart: Integer; const AFocusVisual: Boolean);
begin
  FFocusPart := TPart(EnsureRange(APart, 0, Ord(High(TPart))));
  FFocusVisual := AFocusVisual;
  Repaint;
end;

procedure TCWSFMXColorPicker.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Step, DX, DY: Single;
begin
  if ((Key = vkLeft) or (Key = vkRight) or (Key = vkUp) or (Key = vkDown)) and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    if FFocusPart = cpNone then
      FFocusPart := cpSpectrum;
    FFocusVisual := True;
    if ssShift in Shift then
      Step := 10
    else
      Step := 1;
    DX := 0;
    DY := 0;
    case Key of
      vkLeft: DX := -Step;
      vkRight: DX := Step;
      vkUp: DY := Step;
      vkDown: DY := -Step;
    end;
    case FFocusPart of
      cpSpectrum: SetHSVA(FHue + DX, FSat + DY / 100, FVal, FAlpha);
      cpValue: SetHSVA(FHue, FSat, FVal + (DX + DY) / 100, FAlpha);
      cpAlpha: SetHSVA(FHue, FSat, FVal, FAlpha + (DX + DY) / 100);
    end;
    Repaint;
    Key := 0;
    Exit;
  end;
  inherited;
end;


{ TCWSFMXColorPicker tab order }

function TCWSFMXColorPicker.GetTabListClass: TTabListClass;
begin
  Result := TCWSFMXPartsTabList;
end;

end.
