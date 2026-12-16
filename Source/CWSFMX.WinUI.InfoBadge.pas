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

unit CWSFMX.WinUI.InfoBadge;

{ WinUI 3 InfoBadge (controls/dev/InfoBadge: InfoBadge.cpp,
  InfoBadge_themeresources.xaml).

  A small status mark, shown in one of three ways:
  - Value >= 0: the number in 11 px text, 16 px high, at least 16 px wide
    (4 px left and right of the text), a pill;
  - Value = -1 and an icon (Icon, or the icon of the Style when
    ShowStyleIcon is set): the glyph 8 px in a 16 px circle;
  - otherwise a 4 px dot.
  The corners are half the height (a circle or a pill) unless CornerRadius
  is set. AutoSize (default) sizes the control to the content; without it
  the badge fills the control.

  Style picks the colors of the WinUI styles: sbsAccent (default,
  AccentFillColorDefault), sbsAttention, sbsInformational, sbsSuccess,
  sbsCaution and sbsCritical (SystemFillColor*). FillColor and
  ForegroundColor replace them.

    Badge := TCWSFMXInfoBadge.Create(Self);
    Badge.Parent := MailButton;
    Badge.Value := 5;
    Badge.Position.Point := PointF(MailButton.Width - 12, -4);

  Measured on WinUI Gallery (dark, 100 %): the dot is 4x4, the value and
  icon badges are 16 px high, "10" is 19 px wide, the digits stand in rows
  4..11 and the glyph of an icon badge in the 8x8 box at 4,4. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Icon;

const
  // InfoBadge_themeresources.xaml
  WinUIInfoBadgeDotSize = 4;            // InfoBadgeMinHeight / InfoBadgeMinWidth
  WinUIInfoBadgeHeight = 16;            // InfoBadgeMaxHeight
  WinUIInfoBadgeFontSize = 11;          // InfoBadgeValueFontSize
  WinUIInfoBadgeTextMargin = 4;         // ValueInfoBadgeTextMargin 4,0,4,2
  WinUIInfoBadgeTextBottom = 2;
  WinUIInfoBadgeIconSize = 8;           // 16 px minus IconInfoBadgeIconMargin 4,4,4,4

type
  /// <summary>Colors of the WinUI InfoBadge styles.</summary>
  TCWSFMXInfoBadgeStyle = (sbsAccent, sbsAttention, sbsInformational, sbsSuccess, sbsCaution, sbsCritical);

  /// <summary>What the badge shows (DisplayKindStates).</summary>
  TCWSFMXInfoBadgeKind = (ibkDot, ibkIcon, ibkValue);

  /// <summary>WinUI 3 InfoBadge.</summary>
  TCWSFMXInfoBadge = class(TControl, ICWSFMXPaletteClient)
  private
    FValue: Integer;
    FMaxValue: Integer;
    FStyle: TCWSFMXInfoBadgeStyle;
    FIcon: TCWSFMXIcon;
    FShowStyleIcon: Boolean;
    FAutoSize: Boolean;
    FCornerRadius: Single;
    FFillColor: TAlphaColor;
    FForegroundColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FUpdating: Boolean;
    procedure SetValue(const AValue: Integer);
    procedure SetMaxValue(const AValue: Integer);
    procedure SetStyle(const AValue: TCWSFMXInfoBadgeStyle);
    procedure SetIcon(const AValue: TCWSFMXIcon);
    procedure SetShowStyleIcon(const AValue: Boolean);
    procedure SetAutoSize(const AValue: Boolean);
    procedure SetCornerRadius(const AValue: Single);
    procedure SetFillColor(const AValue: TAlphaColor);
    procedure SetForegroundColor(const AValue: TAlphaColor);
    procedure IconChanged(Sender: TObject);
    function GetPalette: TCWSFMXPalette;
    function IsCornerRadiusStored: Boolean;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure Paint; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    function GetDefaultSize: TSizeF; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Dot, icon or value, from Value, Icon and ShowStyleIcon.</summary>
    function Kind: TCWSFMXInfoBadgeKind;
    /// <summary>The text of a value badge ("99+" above MaxValue).</summary>
    function ValueText: string;
    /// <summary>Size WinUI gives the badge for its content.</summary>
    function DesiredSize: TSizeF;
    /// <summary>Sets the size from the content when AutoSize is on.</summary>
    procedure UpdateSize;
    property Palette: TCWSFMXPalette read GetPalette;
  published
    /// <summary>The number shown; -1 (default) shows the icon or the dot.</summary>
    property Value: Integer read FValue write SetValue default -1;
    /// <summary>Above it the badge shows MaxValue followed by "+";
    /// 0 (default) shows every number.</summary>
    property MaxValue: Integer read FMaxValue write SetMaxValue default 0;
    property Style: TCWSFMXInfoBadgeStyle read FStyle write SetStyle default sbsAccent;
    /// <summary>Icon of an icon badge (IconSource).</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>With an empty Icon, shows the icon of the Style (the
    /// *IconInfoBadgeStyle of WinUI).</summary>
    property ShowStyleIcon: Boolean read FShowStyleIcon write SetShowStyleIcon default False;
    /// <summary>Size follows the content (default True).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>-1 (default): half the height.</summary>
    property CornerRadius: Single read FCornerRadius write SetCornerRadius stored IsCornerRadiusStored nodefault;
    /// <summary>Background instead of the Style color (Null = Style).</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor default TAlphaColors.Null;
    /// <summary>Text and icon color (Null = TextOnAccentFillColorPrimary).</summary>
    property ForegroundColor: TAlphaColor read FForegroundColor write SetForegroundColor default TAlphaColors.Null;
    property Align;
    property Anchors;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default False;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property Position;
    property ShowHint;
    property Size;
    property Visible;
    property Width;
    property OnClick;
    property OnResize;
    property OnResized;
  end;

/// <summary>Icon of a WinUI InfoBadge style: the glyph and its font
/// (Segoe Fluent Icons).</summary>
function InfoBadgeStyleGlyph(const AStyle: TCWSFMXInfoBadgeStyle): string;

/// <summary>Background of a style in a palette.</summary>
function InfoBadgeStyleColor(const AStyle: TCWSFMXInfoBadgeStyle; const APalette: TCWSFMXPalette): TAlphaColor;

/// <summary>Size of a badge: a dot, a 16 px icon or a value text.</summary>
function InfoBadgeSize(const AKind: TCWSFMXInfoBadgeKind; const AText: string): TSizeF;

/// <summary>Draws a badge into ARect: the background with ARadius corners
/// (-1 = half the height) and the text or the glyph.</summary>
procedure DrawInfoBadge(const ACanvas: TCanvas; const ARect: TRectF; const AKind: TCWSFMXInfoBadgeKind;
  const AText: string; const AIcon: TCWSFMXIcon; const AGlyph: string;
  const AFill, AForeground: TAlphaColor; const ARadius, AOpacity: Single);

implementation

uses
  System.SysUtils, System.Math, CWSFMX.WinUI.Graphics;

const
  StyleGlyphs: array[TCWSFMXInfoBadgeStyle] of string = (
    #$EA38,   // accent: the attention glyph
    #$EA38,   // AttentionIconInfoBadgeStyle: FontIconSource EA38
    #$F13F,   // InformationalIconInfoBadgeStyle: FontIconSource F13F
    #$E8FB,   // SuccessIconInfoBadgeStyle: Symbol.Accept
    #$E171,   // CautionIconInfoBadgeStyle: Symbol.Important
    #$E711);  // CriticalIconInfoBadgeStyle: Symbol.Cancel

function InfoBadgeStyleGlyph(const AStyle: TCWSFMXInfoBadgeStyle): string;
begin
  Result := StyleGlyphs[AStyle];
end;

function InfoBadgeStyleColor(const AStyle: TCWSFMXInfoBadgeStyle; const APalette: TCWSFMXPalette): TAlphaColor;
begin
  case AStyle of
    sbsAttention: Result := APalette.SystemFillAttention;
    sbsInformational: Result := APalette.SystemFillSolidNeutral;
    sbsSuccess: Result := APalette.SystemFillSuccess;
    sbsCaution: Result := APalette.SystemFillCaution;
    sbsCritical: Result := APalette.SystemFillCritical;
  else
    Result := APalette.AccentFillDefault;
  end;
end;

function InfoBadgeSize(const AKind: TCWSFMXInfoBadgeKind; const AText: string): TSizeF;
var
  W: Single;
begin
  case AKind of
    ibkValue:
      begin
        // TextBlock + ValueInfoBadgeTextMargin; MeasureOverride makes a badge
        // narrower than high square. WinUI lays text out on whole pixels.
        W := Ceil(MeasureWinUIText(AText, WinUIFontFamilyForSize(WinUIInfoBadgeFontSize),
          WinUIInfoBadgeFontSize, TFontWeight.Regular)) + 2 * WinUIInfoBadgeTextMargin;
        Result := TSizeF.Create(Max(W, WinUIInfoBadgeHeight), WinUIInfoBadgeHeight);
      end;
    ibkIcon:
      Result := TSizeF.Create(WinUIInfoBadgeHeight, WinUIInfoBadgeHeight);
  else
    Result := TSizeF.Create(WinUIInfoBadgeDotSize, WinUIInfoBadgeDotSize);
  end;
end;

procedure DrawInfoBadge(const ACanvas: TCanvas; const ARect: TRectF; const AKind: TCWSFMXInfoBadgeKind;
  const AText: string; const AIcon: TCWSFMXIcon; const AGlyph: string;
  const AFill, AForeground: TAlphaColor; const ARadius, AOpacity: Single);
var
  R, TextR, IconR: TRectF;
  Radius, S: Single;
begin
  R := ARect;
  if R.IsEmpty then
    Exit;
  if ARadius < 0 then
    Radius := R.Height / 2
  else
    Radius := ARadius;
  Radius := Min(Radius, Min(R.Width, R.Height) / 2);
  FillRoundRect(ACanvas, R, Radius, AFill, AOpacity);
  case AKind of
    ibkValue:
      begin
        // ValueInfoBadgeTextMargin 4,0,4,2: the text centered above a 2 px margin.
        TextR := TRectF.Create(R.Left, R.Top, R.Right, R.Bottom - WinUIInfoBadgeTextBottom);
        DrawWinUIText(ACanvas, TextR, AText, WinUIFontFamilyForSize(WinUIInfoBadgeFontSize),
          WinUIInfoBadgeFontSize, TFontWeight.Regular, AForeground, AOpacity, TTextAlign.Center, TTextAlign.Center);
      end;
    ibkIcon:
      begin
        // The icon in the 4 px inset box (8x8 in a 16 px badge).
        S := Max(1, Min(R.Width, R.Height) - 2 * (WinUIInfoBadgeHeight - WinUIInfoBadgeIconSize) / 2);
        IconR := TRectF.Create(0, 0, S, S);
        IconR.Offset(R.Left + (R.Width - S) / 2, R.Top + (R.Height - S) / 2);
        if (AIcon <> nil) and not AIcon.IsEmpty then
          AIcon.Paint(ACanvas, IconR, AForeground, AOpacity, S)
        else
        begin
          // The offset moves the glyph of the style as well.
          if AIcon <> nil then
            IconR := AIcon.OffsetRect(IconR);
          DrawIconGlyph(ACanvas, IconR, AGlyph, '', S, AForeground, AOpacity);
        end;
      end;
  end;
end;

{ TCWSFMXInfoBadge }

constructor TCWSFMXInfoBadge.Create(AOwner: TComponent);
begin
  inherited;
  FValue := -1;
  FCornerRadius := -1;
  FAutoSize := True;
  FFillColor := TAlphaColors.Null;
  FForegroundColor := TAlphaColors.Null;
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  HitTest := False;
end;

destructor TCWSFMXInfoBadge.Destroy;
begin
  FIcon.Free;
  inherited;
end;

function TCWSFMXInfoBadge.GetDefaultSize: TSizeF;
begin
  Result := TSizeF.Create(WinUIInfoBadgeDotSize, WinUIInfoBadgeDotSize);
end;

function TCWSFMXInfoBadge.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXInfoBadge.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXInfoBadge.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXInfoBadge.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXInfoBadge.Loaded;
begin
  inherited;
  UpdateSize;
end;

function TCWSFMXInfoBadge.Kind: TCWSFMXInfoBadgeKind;
begin
  if FValue >= 0 then
    Result := ibkValue
  else if not FIcon.IsEmpty or FShowStyleIcon then
    Result := ibkIcon
  else
    Result := ibkDot;
end;

function TCWSFMXInfoBadge.ValueText: string;
begin
  if FValue < 0 then
    Result := ''
  else if (FMaxValue > 0) and (FValue > FMaxValue) then
    Result := IntToStr(FMaxValue) + '+'
  else
    Result := IntToStr(FValue);
end;

function TCWSFMXInfoBadge.DesiredSize: TSizeF;
begin
  Result := InfoBadgeSize(Kind, ValueText);
end;

procedure TCWSFMXInfoBadge.UpdateSize;
var
  S: TSizeF;
begin
  if FUpdating or not FAutoSize or (csLoading in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  if Align <> TAlignLayout.None then
    Exit;
  FUpdating := True;
  try
    S := DesiredSize;
    SetBounds(Position.X, Position.Y, S.Width, S.Height);
  finally
    FUpdating := False;
  end;
end;

procedure TCWSFMXInfoBadge.SetValue(const AValue: Integer);
var
  V: Integer;
begin
  V := Max(-1, AValue);
  if FValue <> V then
  begin
    FValue := V;
    UpdateSize;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBadge.SetMaxValue(const AValue: Integer);
begin
  if FMaxValue <> Max(0, AValue) then
  begin
    FMaxValue := Max(0, AValue);
    UpdateSize;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBadge.SetStyle(const AValue: TCWSFMXInfoBadgeStyle);
begin
  if FStyle <> AValue then
  begin
    FStyle := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBadge.SetIcon(const AValue: TCWSFMXIcon);
begin
  FIcon.Assign(AValue);
end;

procedure TCWSFMXInfoBadge.IconChanged(Sender: TObject);
begin
  UpdateSize;
  Repaint;
end;

procedure TCWSFMXInfoBadge.SetShowStyleIcon(const AValue: Boolean);
begin
  if FShowStyleIcon <> AValue then
  begin
    FShowStyleIcon := AValue;
    UpdateSize;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBadge.SetAutoSize(const AValue: Boolean);
begin
  if FAutoSize <> AValue then
  begin
    FAutoSize := AValue;
    UpdateSize;
  end;
end;

function TCWSFMXInfoBadge.IsCornerRadiusStored: Boolean;
begin
  Result := FCornerRadius <> -1;
end;

procedure TCWSFMXInfoBadge.SetCornerRadius(const AValue: Single);
begin
  if FCornerRadius <> AValue then
  begin
    FCornerRadius := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBadge.SetFillColor(const AValue: TAlphaColor);
begin
  if FFillColor <> AValue then
  begin
    FFillColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBadge.SetForegroundColor(const AValue: TAlphaColor);
begin
  if FForegroundColor <> AValue then
  begin
    FForegroundColor := AValue;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBadge.Paint;
var
  Pal: TCWSFMXPalette;
  Fill, Fore: TAlphaColor;
  Glyph: string;
begin
  Pal := Palette;
  if FFillColor <> TAlphaColors.Null then
    Fill := FFillColor
  else
    Fill := InfoBadgeStyleColor(FStyle, Pal);
  if FForegroundColor <> TAlphaColors.Null then
    Fore := FForegroundColor
  else
    Fore := Pal.TextOnAccentFillPrimary;
  if not AbsoluteEnabled then
  begin
    Fill := Pal.AccentFillDisabled;
    Fore := Pal.TextOnAccentFillDisabled;
  end;
  if FIcon.IsEmpty then
    Glyph := StyleGlyphs[FStyle]
  else
    Glyph := '';
  DrawInfoBadge(Canvas, LocalRect, Kind, ValueText, FIcon, Glyph, Fill, Fore, FCornerRadius, AbsoluteOpacity);
end;

end.
