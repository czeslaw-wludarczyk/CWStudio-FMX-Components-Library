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

unit CWSFMX.WinUI.RailButton;

{ TCWSFMXRailButton - a navigation rail button: the icon above a short label,
  as on the left rail of the Microsoft Store app (Windows 11).

  The same painting is used by TCWSFMXNavigationView with PaneStyle = npsStore.

  Measured on Microsoft Store (dark theme, 100 %):
  - Item 72 x 62; the backplate is inset 4,0,4,4 (64 x 58), corner radius 4.
  - Icon 20 px; its box starts 12 px below the top of the backplate, centered.
    Rest: TextFillColorTertiary. Pressed: TextFillColorPrimary.
  - Label: Segoe UI Variable Small 10 px, TextFillColorSecondary, ascender
    top 41 px below the backplate top, centered. A label wider than
    the backplate is drawn smaller until it fits (Store does the same).
  - Selected: backplate ControlSolidFillColorDefault, the label is hidden and
    the icon (SelectedIcon when set) is centered in AccentFillColorDefault.
  - Pressed (not selected): backplate SubtleFillColorTertiary.
  - Selection indicator ("pill"): 4 x 24, radius 2, at the left edge of the
    backplate, 1 px above its vertical center, AccentFillColorDefault.
  - Badge: an 8 px accent dot centered 20 px right of the icon center, on
    the top edge of the icon box.

  Sizes (ButtonSize): rbsCompact 48 x 44 (icon only, the label is the hint),
  rbsStandard 72 x 62 (Microsoft Store), rbsLarge 88 x 76. A control bigger
  than its size keeps the layout centered in the backplate. rbsCustom lays
  the button out for its own Width x Height with IconSize and FontSize
  (FontSize 0 = icon only), in the proportions of the Store item.

  Buttons with the same GroupName under one parent behave like radio buttons:
  a click selects the button and clears the others; the arrow keys move the
  selection inside the group. Without a GroupName a click toggles IsSelected.
  Inside a group the pill moves as in NavigationView: the old pill stretches
  toward the new button up to the edge of its own backplate (200 ms), then
  the new pill starts stretched from the facing edge of its backplate and
  shrinks into place (400 ms). }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Icon, CWSFMX.WinUI.Animator;

const
  { Microsoft Store rail item (ButtonSize = rbsStandard). }
  WinUIRailItemWidth = 72;
  WinUIRailItemHeight = 62;
  WinUIRailIconSize = 20;
  WinUIRailFontSize = 10;
  WinUIRailPillLength = 24;
  WinUIRailPillThickness = 4;
  WinUIRailBadgeSize = 8;

type
  TCWSFMXRailButtonSize = (rbsCompact, rbsStandard, rbsLarge, rbsCustom);

  /// <summary>Pill animation of a rail button: grow in (selected on its own),
  /// leave (stretch toward the newly selected button), enter (shrink into
  /// place from the edge facing the old button).</summary>
  TCWSFMXRailPillAnim = (rpaNone, rpaGrow, rpaLeave, rpaEnter);

  /// <summary>Edge of the backplate the selection indicator sits on.</summary>
  TCWSFMXRailPillPosition = (rppLeft, rppTop, rppRight, rppBottom, rppNone);

  /// <summary>Geometry of a rail item, in logical units.</summary>
  TCWSFMXRailMetrics = record
    ItemWidth: Single;
    ItemHeight: Single;
    /// <summary>Backplate inset inside the item.</summary>
    Inset: TRectF;
    Radius: Single;
    IconSize: Single;
    /// <summary>Top of the icon box below the top of the backplate (label shown).</summary>
    IconTop: Single;
    ShowLabel: Boolean;
    /// <summary>Text box of the label below the top of the backplate.</summary>
    LabelTop: Single;
    LabelHeight: Single;
    FontSize: Single;
    PillThickness: Single;
    PillLength: Single;
    /// <summary>Move of the pill along its edge (Store: 1 px up).</summary>
    PillShift: Single;
    BadgeSize: Single;
    class function ForSize(const ASize: TCWSFMXRailButtonSize): TCWSFMXRailMetrics; static;
    /// <summary>Layout for any item size: the icon and the label (FontSize 0 =
    /// none) as a block in the proportions of the Store item.</summary>
    class function ForCustom(const AWidth, AHeight, AIconSize, AFontSize: Single): TCWSFMXRailMetrics; static;
    /// <summary>Backplate of an item rectangle.</summary>
    function PlateRect(const AItem: TRectF): TRectF;
    function PillRect(const APlate: TRectF; const APosition: TCWSFMXRailPillPosition): TRectF;
  end;

  TCWSFMXRailState = record
    Selected: Boolean;
    Hover: Boolean;
    Pressed: Boolean;
    Enabled: Boolean;
    Badge: Boolean;
    /// <summary>Selected items show only the icon (Microsoft Store).</summary>
    HideLabelWhenSelected: Boolean;
  end;

  /// <summary>Draws the icon of an item centered at ACenter; ASelected asks
  /// for the selected icon when the item has one.</summary>
  TCWSFMXRailIconProc = reference to procedure(const ACanvas: TCanvas; const ACenter: TPointF;
    const ASize: Single; const AColor: TAlphaColor; const AOpacity: Single; const ASelected: Boolean);

/// <summary>Backplate color of a rail item.</summary>
function RailBackColor(const APalette: TCWSFMXPalette; const AState: TCWSFMXRailState): TAlphaColor;

/// <summary>Icon, label and badge of a rail item inside its backplate.
/// AAccent colors the selected icon and the badge.</summary>
procedure DrawRailContent(const ACanvas: TCanvas; const APlate: TRectF; const AMetrics: TCWSFMXRailMetrics;
  const APalette: TCWSFMXPalette; const AText: string; const AState: TCWSFMXRailState;
  const AAccent: TAlphaColor; const AOpacity: Single; const AIcon: TCWSFMXRailIconProc);

/// <summary>Keyboard focus visual around a backplate (2 px outer, 1 px inner).</summary>
procedure DrawRailFocus(const ACanvas: TCanvas; const APlate: TRectF; const ARadius: Single;
  const APalette: TCWSFMXPalette; const AOpacity: Single);

/// <summary>Draws a TCWSFMXIcon (glyph or path) of ASize centered at ACenter;
/// its accent layer in AAccentColor (TAlphaColors.Null = AColor).</summary>
procedure PaintRailIcon(const ACanvas: TCanvas; const AIcon: TCWSFMXIcon; const ACenter: TPointF;
  const ASize: Single; const AColor: TAlphaColor; const AOpacity: Single;
  const AAccentColor: TAlphaColor = TAlphaColors.Null);

type
  /// <summary>Navigation rail button (Microsoft Store look).</summary>
  TCWSFMXRailButton = class(TControl, ICWSFMXPaletteClient)
  private
    FText: string;
    FIcon: TCWSFMXIcon;
    FSelectedIcon: TCWSFMXIcon;
    FIsSelected: Boolean;
    FGroupName: string;
    FButtonSize: TCWSFMXRailButtonSize;
    FPillPosition: TCWSFMXRailPillPosition;
    FHideTextWhenSelected: Boolean;
    FShowBadge: Boolean;
    FAccentColor: TAlphaColor;
    FAnimations: Boolean;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FHover: Boolean;
    FKeyDown: Boolean;
    FFocusVisual: Boolean;
    FPointerFocus: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FIconSize: Single;
    FFontSize: Single;
    { Pill animation. FPillDir: +1 = the other button lies after this one
      (below / right), -1 = before. }
    FPillStart: Double;
    FPillAnim: TCWSFMXRailPillAnim;
    FPillDir: Integer;
    FTimer: TCWSFMXAnimationTimer;
    FOnSelectedChanged: TNotifyEvent;
    procedure SetText(const Value: string);
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetSelectedIcon(const Value: TCWSFMXIcon);
    procedure IconChanged(Sender: TObject);
    procedure SetIsSelected(const Value: Boolean);
    procedure SetGroupName(const Value: string);
    procedure SetButtonSize(const Value: TCWSFMXRailButtonSize);
    procedure SetPillPosition(const Value: TCWSFMXRailPillPosition);
    procedure SetHideTextWhenSelected(const Value: Boolean);
    procedure SetShowBadge(const Value: Boolean);
    procedure SetAccentColor(const Value: TAlphaColor);
    function GetPalette: TCWSFMXPalette;
    procedure SetIconSize(const Value: Single);
    procedure SetFontSize(const Value: Single);
    function IsIconSizeStored: Boolean;
    function IsFontSizeStored: Boolean;
    procedure TimerTick(Sender: TObject);
    procedure StartPill(const AAnim: TCWSFMXRailPillAnim; const ADir: Integer);
    /// <summary>+1 when AOther lies after this button along the pill edge
    /// (below for left / right pills, right for top / bottom), else -1.</summary>
    function DirectionTo(const AOther: TCWSFMXRailButton): Integer;
    function CurrentPill(const APlate: TRectF; const AMetrics: TCWSFMXRailMetrics): TRectF;
    procedure ClearGroup;
    procedure UpdateHint;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure Paint; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    function GetDefaultSize: TSizeF; override;
    procedure DoSelectedChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    procedure DblClick; override;
    /// <summary>The buttons of the group (same parent and GroupName), this one
    /// included, top to bottom then left to right; just this one without a
    /// GroupName.</summary>
    function GroupButtons: TArray<TCWSFMXRailButton>;
    function Metrics: TCWSFMXRailMetrics;
    /// <summary>For tests: show the pointer over the button / the pressed state.</summary>
    procedure SimulateState(const AHover, APressed: Boolean);
    property Palette: TCWSFMXPalette read GetPalette;
  published
    property Text: string read FText write SetText;
    /// <summary>Icon above the label: a glyph of an icon font (Segoe Fluent
    /// Icons unless Icon.FontFamily names another one) or an SVG path.</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Icon while selected (e.g. the filled variant); empty = Icon.</summary>
    property SelectedIcon: TCWSFMXIcon read FSelectedIcon write SetSelectedIcon;
    property IsSelected: Boolean read FIsSelected write SetIsSelected default False;
    /// <summary>Buttons of one parent with the same GroupName select one at a time.</summary>
    property GroupName: string read FGroupName write SetGroupName;
    /// <summary>rbsCompact / rbsStandard / rbsLarge set the size of the button;
    /// rbsCustom keeps your Width and Height and uses IconSize and FontSize.</summary>
    property ButtonSize: TCWSFMXRailButtonSize read FButtonSize write SetButtonSize default rbsStandard;
    /// <summary>Icon size with ButtonSize = rbsCustom (default 20).</summary>
    property IconSize: Single read FIconSize write SetIconSize stored IsIconSizeStored;
    /// <summary>Label font size with ButtonSize = rbsCustom (default 10;
    /// 0 = icon only, the text becomes the hint).</summary>
    property FontSize: Single read FFontSize write SetFontSize stored IsFontSizeStored nodefault;
    property PillPosition: TCWSFMXRailPillPosition read FPillPosition write SetPillPosition default rppLeft;
    /// <summary>Selected: only the icon, centered (Microsoft Store).</summary>
    property HideTextWhenSelected: Boolean read FHideTextWhenSelected write SetHideTextWhenSelected default True;
    /// <summary>An accent dot at the top right of the icon (e.g. updates available).</summary>
    property ShowBadge: Boolean read FShowBadge write SetShowBadge default False;
    /// <summary>Accent of this button only; Null = the accent of the form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor default TAlphaColors.Null;
    property Animations: Boolean read FAnimations write FAnimations default True;
    property OnSelectedChanged: TNotifyEvent read FOnSelectedChanged write FOnSelectedChanged;
    property Align;
    property Anchors;
    property CanFocus default True;
    property Cursor;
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
    property TabStop default True;
    property Visible;
    property Width;
    property OnClick;
    property OnEnter;
    property OnExit;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnResize;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Generics.Collections, System.Generics.Defaults;

const
  PillGrowMs = 600;          // grow-in of the WinUI indicator, cubic-bezier(0.1, 0.9, 0.2, 1)
  PillLeaveMs = 200;         // NavigationView: the old pill stretches (0.4, 0, 1, 1)
  PillEnterMs = 400;         // then the new one shrinks into place (0.2, 0, 0, 1)
  DisabledOpacity = 0.55;
  MinLabelSize = 7;

function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

{ TCWSFMXRailMetrics }

class function TCWSFMXRailMetrics.ForSize(const ASize: TCWSFMXRailButtonSize): TCWSFMXRailMetrics;
begin
  Result := Default(TCWSFMXRailMetrics);
  Result.Radius := WinUIControlCornerRadius;
  Result.BadgeSize := WinUIRailBadgeSize;
  case ASize of
    rbsCompact:
      begin
        // Icon only (the label is the hint), WinUI-sized indicator.
        Result.ItemWidth := 48;
        Result.ItemHeight := 44;
        Result.Inset := TRectF.Create(4, 0, 4, 4);
        Result.IconSize := 16;
        Result.ShowLabel := False;
        Result.FontSize := WinUIRailFontSize;
        Result.PillThickness := 3;
        Result.PillLength := 16;
        Result.BadgeSize := 6;
      end;
    rbsLarge:
      begin
        Result.ItemWidth := 88;
        Result.ItemHeight := 76;
        Result.Inset := TRectF.Create(4, 0, 4, 4);
        Result.IconSize := 24;
        Result.IconTop := 15;
        Result.ShowLabel := True;
        Result.LabelTop := 45;
        Result.LabelHeight := 17;
        Result.FontSize := 12;
        Result.PillThickness := WinUIRailPillThickness;
        Result.PillLength := 30;
        Result.PillShift := -1;
      end;
  else
    // Microsoft Store.
    Result.ItemWidth := WinUIRailItemWidth;
    Result.ItemHeight := WinUIRailItemHeight;
    Result.Inset := TRectF.Create(4, 0, 4, 4);
    Result.IconSize := WinUIRailIconSize;
    Result.IconTop := 12;
    Result.ShowLabel := True;
    Result.LabelTop := 37;
    Result.LabelHeight := 15;
    Result.FontSize := WinUIRailFontSize;
    Result.PillThickness := WinUIRailPillThickness;
    Result.PillLength := WinUIRailPillLength;
    Result.PillShift := -1;
  end;
end;

class function TCWSFMXRailMetrics.ForCustom(const AWidth, AHeight, AIconSize,
  AFontSize: Single): TCWSFMXRailMetrics;
var
  PlateW, PlateH, Gap, Block: Single;
begin
  Result := Default(TCWSFMXRailMetrics);
  Result.ItemWidth := AWidth;
  Result.ItemHeight := AHeight;
  Result.Inset := TRectF.Create(4, 0, 4, 4);
  Result.Radius := WinUIControlCornerRadius;
  Result.IconSize := Max(1, AIconSize);
  PlateW := Max(0, AWidth - 8);
  PlateH := Max(0, AHeight - 4);
  Result.ShowLabel := AFontSize > 0;
  Result.FontSize := Max(1, AFontSize);
  // The Store item (icon 20, font 10, backplate 58 high): icon box 12 below
  // the top, label box (1.5 x font) 5 below the icon, the block 3 px below
  // the center.
  Result.LabelHeight := Round(Result.FontSize * 1.5);
  Gap := Round(Result.FontSize / 2);
  if Result.ShowLabel then
    Block := Result.IconSize + Gap + Result.LabelHeight
  else
    Block := Result.IconSize;
  Result.IconTop := Max(0, Round((PlateH - Block) / 2 + Result.FontSize * 0.3));
  Result.LabelTop := Result.IconTop + Result.IconSize + Gap;
  // Pill: 24 of 58 (Store), 3 thick on small backplates.
  Result.PillLength := Max(8, Round(Min(PlateW, PlateH) * 24 / 58));
  if Min(PlateW, PlateH) < 48 then
    Result.PillThickness := 3
  else
    Result.PillThickness := WinUIRailPillThickness;
  if Result.ShowLabel then
    Result.PillShift := -1;
  Result.BadgeSize := Max(6, Round(Result.IconSize * 0.4));
end;

function TCWSFMXRailMetrics.PlateRect(const AItem: TRectF): TRectF;
begin
  Result := TRectF.Create(AItem.Left + Inset.Left, AItem.Top + Inset.Top,
    AItem.Right - Inset.Right, AItem.Bottom - Inset.Bottom);
end;

function TCWSFMXRailMetrics.PillRect(const APlate: TRectF; const APosition: TCWSFMXRailPillPosition): TRectF;
var
  C: TPointF;
  L: Single;
begin
  C := APlate.CenterPoint;
  case APosition of
    rppLeft, rppRight:
      begin
        L := Min(PillLength, APlate.Height);
        C.Y := C.Y + PillShift;
        if APosition = rppLeft then
          Result := TRectF.Create(APlate.Left, C.Y - L / 2, APlate.Left + PillThickness, C.Y + L / 2)
        else
          Result := TRectF.Create(APlate.Right - PillThickness, C.Y - L / 2, APlate.Right, C.Y + L / 2);
      end;
    rppTop, rppBottom:
      begin
        L := Min(PillLength, APlate.Width);
        if APosition = rppTop then
          Result := TRectF.Create(C.X - L / 2, APlate.Top, C.X + L / 2, APlate.Top + PillThickness)
        else
          Result := TRectF.Create(C.X - L / 2, APlate.Bottom - PillThickness, C.X + L / 2, APlate.Bottom);
      end;
  else
    Result := TRectF.Empty;
  end;
end;

{ Painting }

function RailBackColor(const APalette: TCWSFMXPalette; const AState: TCWSFMXRailState): TAlphaColor;
begin
  // Microsoft Store: the selected backplate is solid and does not react to
  // the pointer; the others show the WinUI subtle fills.
  if AState.Selected then
    Result := APalette.ControlSolidFillDefault
  else if not AState.Enabled then
    Result := TAlphaColors.Null
  else if AState.Pressed then
    Result := APalette.SubtleFillTertiary
  else if AState.Hover then
    Result := APalette.SubtleFillSecondary
  else
    Result := TAlphaColors.Null;
end;

procedure PaintRailIcon(const ACanvas: TCanvas; const AIcon: TCWSFMXIcon; const ACenter: TPointF;
  const ASize: Single; const AColor: TAlphaColor; const AOpacity: Single;
  const AAccentColor: TAlphaColor);
var
  Accent: TAlphaColor;
begin
  if AIcon = nil then
    Exit;
  if AAccentColor = TAlphaColors.Null then
    Accent := AColor
  else
    Accent := AAccentColor;
  if AIcon.HasGlyph then
    // A box twice the glyph size: the font's line height never clips it.
    DrawIconGlyphTwoTone(ACanvas, AIcon.OffsetRect(TRectF.Create(ACenter.X - ASize, ACenter.Y - ASize,
      ACenter.X + ASize, ACenter.Y + ASize)), AIcon.Glyph, AIcon.AccentGlyph, AIcon.FontFamily, ASize, AColor, Accent, AOpacity)
  else if AIcon.HasPath then
    DrawIconPathTwoTone(ACanvas, AIcon.Path, AIcon.AccentPath, AIcon.ViewBoxRect,
      AIcon.OffsetRect(TRectF.Create(ACenter.X - ASize / 2, ACenter.Y - ASize / 2, ACenter.X + ASize / 2,
      ACenter.Y + ASize / 2)), AColor, Accent, AOpacity);
end;

procedure DrawRailContent(const ACanvas: TCanvas; const APlate: TRectF; const AMetrics: TCWSFMXRailMetrics;
  const APalette: TCWSFMXPalette; const AText: string; const AState: TCWSFMXRailState;
  const AAccent: TAlphaColor; const AOpacity: Single; const AIcon: TCWSFMXRailIconProc);
var
  M: TCWSFMXRailMetrics;
  ShowLabel: Boolean;
  Extra, IconTop, Size, W, CX: Single;
  Family: string;
  IconColor, TextColor: TAlphaColor;
  Center: TPointF;
  Dot: TRectF;
begin
  M := AMetrics;
  ShowLabel := M.ShowLabel and (AText <> '') and not (AState.Selected and AState.HideLabelWhenSelected);
  CX := APlate.CenterPoint.X;
  // A backplate taller than the nominal one keeps the layout centered.
  Extra := Max(0, (APlate.Height - (M.ItemHeight - M.Inset.Top - M.Inset.Bottom)) / 2);

  if not AState.Enabled then
    IconColor := APalette.TextFillDisabled
  else if AState.Selected then
    IconColor := AAccent
  else if AState.Pressed then
    IconColor := APalette.TextFillPrimary
  else if AState.Hover then
    IconColor := APalette.TextFillSecondary
  else
    IconColor := APalette.TextFillTertiary;

  if ShowLabel then
  begin
    IconTop := APlate.Top + Extra + M.IconTop;
    Center := TPointF.Create(CX, IconTop + M.IconSize / 2);
  end
  else
  begin
    Center := APlate.CenterPoint;
    IconTop := Center.Y - M.IconSize / 2;
  end;
  if Assigned(AIcon) then
    AIcon(ACanvas, Center, M.IconSize, IconColor, AOpacity, AState.Selected);

  if ShowLabel then
  begin
    if AState.Enabled then
      TextColor := APalette.TextFillSecondary
    else
      TextColor := APalette.TextFillDisabled;
    Family := WinUIFontFamilyForSize(M.FontSize);
    Size := M.FontSize;
    // Store shrinks a label that is wider than the backplate.
    W := MeasureWinUIText(AText, Family, Size, TFontWeight.Regular);
    if W > APlate.Width then
      Size := Max(MinLabelSize, Size * APlate.Width / W);
    DrawWinUIText(ACanvas, TRectF.Create(APlate.Left - 8, APlate.Top + Extra + M.LabelTop,
      APlate.Right + 8, APlate.Top + Extra + M.LabelTop + M.LabelHeight), AText, Family, Size,
      TFontWeight.Regular, TextColor, AOpacity, TTextAlign.Center, TTextAlign.Center);
  end;

  if AState.Badge then
  begin
    Dot := TRectF.Create(-M.BadgeSize / 2, -M.BadgeSize / 2, M.BadgeSize / 2, M.BadgeSize / 2);
    Dot.Offset(Center.X + M.IconSize, IconTop);
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AAccent;
    ACanvas.FillEllipse(Dot, AOpacity);
  end;
end;

procedure DrawRailFocus(const ACanvas: TCanvas; const APlate: TRectF; const ARadius: Single;
  const APalette: TCWSFMXPalette; const AOpacity: Single);
var
  R: TRectF;
begin
  R := APlate;
  ACanvas.Stroke.Kind := TBrushKind.Solid;
  ACanvas.Stroke.Thickness := 2;
  ACanvas.Stroke.Color := APalette.FocusStrokeOuter;
  ACanvas.DrawRect(TRectF.Create(R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom - 1), ARadius, ARadius,
    AllCorners, AOpacity);
  ACanvas.Stroke.Thickness := 1;
  ACanvas.Stroke.Color := APalette.FocusStrokeInner;
  ACanvas.DrawRect(TRectF.Create(R.Left + 2.5, R.Top + 2.5, R.Right - 2.5, R.Bottom - 2.5),
    Max(0, ARadius - 2), Max(0, ARadius - 2), AllCorners, AOpacity);
end;

{ TCWSFMXRailButton }

constructor TCWSFMXRailButton.Create(AOwner: TComponent);
begin
  inherited;
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  FSelectedIcon := TCWSFMXIcon.Create(Self);
  FSelectedIcon.OnChange := IconChanged;
  FButtonSize := rbsStandard;
  FPillPosition := rppLeft;
  FHideTextWhenSelected := True;
  FAccentColor := TAlphaColors.Null;
  FAnimations := True;
  FIconSize := WinUIRailIconSize;
  FFontSize := WinUIRailFontSize;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  AutoCapture := True;
end;

destructor TCWSFMXRailButton.Destroy;
begin
  FTimer.Free;
  FSelectedIcon.Free;
  FIcon.Free;
  inherited;
end;

function TCWSFMXRailButton.GetDefaultSize: TSizeF;
var
  M: TCWSFMXRailMetrics;
begin
  M := TCWSFMXRailMetrics.ForSize(rbsStandard);
  Result := TSizeF.Create(M.ItemWidth, M.ItemHeight);
end;

function TCWSFMXRailButton.Metrics: TCWSFMXRailMetrics;
begin
  if FButtonSize = rbsCustom then
    Result := TCWSFMXRailMetrics.ForCustom(Width, Height, FIconSize, FFontSize)
  else
    Result := TCWSFMXRailMetrics.ForSize(FButtonSize);
end;

function TCWSFMXRailButton.IsIconSizeStored: Boolean;
begin
  Result := not SameValue(FIconSize, WinUIRailIconSize);
end;

function TCWSFMXRailButton.IsFontSizeStored: Boolean;
begin
  Result := not SameValue(FFontSize, WinUIRailFontSize);
end;

procedure TCWSFMXRailButton.SetIconSize(const Value: Single);
begin
  if not SameValue(FIconSize, Value) then
  begin
    FIconSize := Max(1, Value);
    Repaint;
  end;
end;

procedure TCWSFMXRailButton.SetFontSize(const Value: Single);
begin
  if not SameValue(FFontSize, Value) then
  begin
    FFontSize := Max(0, Value);
    UpdateHint;
    Repaint;
  end;
end;

function TCWSFMXRailButton.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    if TAlphaColorRec(FAccentColor).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark, TCWSFMXAccentColors.FromColor(FAccentColor));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXRailButton.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXRailButton.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXRailButton.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXRailButton.Loaded;
begin
  inherited;
  UpdateHint;
end;

procedure TCWSFMXRailButton.IconChanged(Sender: TObject);
begin
  Repaint;
end;

procedure TCWSFMXRailButton.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    UpdateHint;
    Repaint;
  end;
end;

procedure TCWSFMXRailButton.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXRailButton.SetSelectedIcon(const Value: TCWSFMXIcon);
begin
  FSelectedIcon.Assign(Value);
end;

procedure TCWSFMXRailButton.SetGroupName(const Value: string);
begin
  if FGroupName <> Value then
  begin
    FGroupName := Value;
    if FIsSelected and not (csLoading in ComponentState) then
      ClearGroup;
  end;
end;

procedure TCWSFMXRailButton.SetButtonSize(const Value: TCWSFMXRailButtonSize);
var
  M: TCWSFMXRailMetrics;
begin
  if FButtonSize <> Value then
  begin
    FButtonSize := Value;
    // rbsCustom keeps the size the button has.
    if not (csLoading in ComponentState) and (Value <> rbsCustom) then
    begin
      M := Metrics;
      SetBounds(Position.X, Position.Y, M.ItemWidth, M.ItemHeight);
    end;
    UpdateHint;
    Repaint;
  end;
end;

procedure TCWSFMXRailButton.SetPillPosition(const Value: TCWSFMXRailPillPosition);
begin
  if FPillPosition <> Value then
  begin
    FPillPosition := Value;
    Repaint;
  end;
end;

procedure TCWSFMXRailButton.SetHideTextWhenSelected(const Value: Boolean);
begin
  if FHideTextWhenSelected <> Value then
  begin
    FHideTextWhenSelected := Value;
    Repaint;
  end;
end;

procedure TCWSFMXRailButton.SetShowBadge(const Value: Boolean);
begin
  if FShowBadge <> Value then
  begin
    FShowBadge := Value;
    Repaint;
  end;
end;

procedure TCWSFMXRailButton.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    PaletteChanged;
  end;
end;

procedure TCWSFMXRailButton.UpdateHint;
begin
  // No label (compact, or custom with FontSize 0): the text is the tool tip.
  if ((FButtonSize = rbsCompact) or ((FButtonSize = rbsCustom) and (FFontSize <= 0))) and (Hint = '') and (FText <> '') and not (csDesigning in ComponentState) then
  begin
    Hint := FText;
    ShowHint := True;
  end;
end;

function TCWSFMXRailButton.GroupButtons: TArray<TCWSFMXRailButton>;
var
  List: TList<TCWSFMXRailButton>;
  I: Integer;
  B: TCWSFMXRailButton;
begin
  if (FGroupName = '') or (Parent = nil) then
    Exit(TArray<TCWSFMXRailButton>.Create(Self));
  List := TList<TCWSFMXRailButton>.Create;
  try
    for I := 0 to Parent.ChildrenCount - 1 do
      if Parent.Children[I] is TCWSFMXRailButton then
      begin
        B := TCWSFMXRailButton(Parent.Children[I]);
        if SameText(B.FGroupName, FGroupName) then
          List.Add(B);
      end;
    List.Sort(TComparer<TCWSFMXRailButton>.Construct(
      function(const A, B: TCWSFMXRailButton): Integer
      begin
        Result := CompareValue(A.Position.Y, B.Position.Y);
        if Result = 0 then
          Result := CompareValue(A.Position.X, B.Position.X);
      end));
    Result := List.ToArray;
  finally
    List.Free;
  end;
end;

procedure TCWSFMXRailButton.ClearGroup;
var
  B: TCWSFMXRailButton;
begin
  if FGroupName = '' then
    Exit;
  for B in GroupButtons do
    if (B <> Self) and B.FIsSelected then
    begin
      B.FIsSelected := False;
      B.FPillAnim := rpaNone;
      B.Repaint;
      B.DoSelectedChanged;
    end;
end;

function TCWSFMXRailButton.DirectionTo(const AOther: TCWSFMXRailButton): Integer;
var
  A, B: TPointF;
begin
  A := LocalToAbsolute(TPointF.Create(Width / 2, Height / 2));
  B := AOther.LocalToAbsolute(TPointF.Create(AOther.Width / 2, AOther.Height / 2));
  if FPillPosition in [rppTop, rppBottom] then
    Result := IfThen(B.X >= A.X, 1, -1)
  else
    Result := IfThen(B.Y >= A.Y, 1, -1);
end;

procedure TCWSFMXRailButton.SetIsSelected(const Value: Boolean);
var
  Old, B: TCWSFMXRailButton;
begin
  if FIsSelected = Value then
    Exit;
  FIsSelected := Value;
  if csLoading in ComponentState then
    Exit;
  if Value then
  begin
    Old := nil;
    if FGroupName <> '' then
      for B in GroupButtons do
        if (B <> Self) and B.FIsSelected and B.Visible then
          Old := B;
    ClearGroup;
    if (Old <> nil) and (Old.FPillPosition = FPillPosition) then
    begin
      // NavigationView: the old pill stretches toward this button inside its
      // own backplate, then this pill shrinks into place from the facing edge.
      Old.StartPill(rpaLeave, Old.DirectionTo(Self));
      StartPill(rpaEnter, DirectionTo(Old));
    end
    else
      StartPill(rpaGrow, 0);
  end
  else
    FPillAnim := rpaNone;
  Repaint;
  DoSelectedChanged;
end;

procedure TCWSFMXRailButton.DoSelectedChanged;
begin
  if Assigned(FOnSelectedChanged) and not (csLoading in ComponentState) then
    FOnSelectedChanged(Self);
end;

procedure TCWSFMXRailButton.StartPill(const AAnim: TCWSFMXRailPillAnim; const ADir: Integer);
begin
  if not FAnimations or (FPillPosition = rppNone) or (csDesigning in ComponentState) or not Visible then
  begin
    FPillAnim := rpaNone;
    Exit;
  end;
  FPillStart := NowMs;
  FPillAnim := AAnim;
  FPillDir := ADir;
  if FTimer = nil then
  begin
    FTimer := TCWSFMXAnimationTimer.Create(Self);
    FTimer.OnTimer := TimerTick;
  end;
  FTimer.Enabled := True;
end;

procedure TCWSFMXRailButton.TimerTick(Sender: TObject);
var
  Duration: Integer;
begin
  case FPillAnim of
    rpaLeave: Duration := PillLeaveMs;
    rpaEnter: Duration := PillLeaveMs + PillEnterMs;
  else
    Duration := PillGrowMs;
  end;
  if (FPillAnim = rpaNone) or (NowMs - FPillStart >= Duration) then
  begin
    FPillAnim := rpaNone;
    FTimer.Enabled := False;
  end;
  Repaint;
end;

function TCWSFMXRailButton.CurrentPill(const APlate: TRectF; const AMetrics: TCWSFMXRailMetrics): TRectF;
var
  T, P, L: Single;
  C: TPointF;
  Vertical: Boolean;
begin
  // Empty = no pill now.
  Result := TRectF.Empty;
  if FPillPosition = rppNone then
    Exit;
  if not FIsSelected and (FPillAnim <> rpaLeave) then
    Exit;
  Result := AMetrics.PillRect(APlate, FPillPosition);
  Vertical := FPillPosition in [rppLeft, rppRight];
  T := NowMs - FPillStart;
  case FPillAnim of
    rpaGrow:
      begin
        P := CubicBezier(0.1, 0.9, 0.2, 1, Min(1, T / PillGrowMs));
        C := Result.CenterPoint;
        if Vertical then
        begin
          L := Result.Height * P;
          Result.Top := C.Y - L / 2;
          Result.Bottom := C.Y + L / 2;
        end
        else
        begin
          L := Result.Width * P;
          Result.Left := C.X - L / 2;
          Result.Right := C.X + L / 2;
        end;
      end;
    rpaLeave:
      begin
        if T >= PillLeaveMs then
          Exit(TRectF.Empty);
        // Stretch toward the new button up to the edge of this backplate.
        P := CubicBezier(0.4, 0, 1, 1, T / PillLeaveMs);
        if Vertical then
        begin
          if FPillDir > 0 then
            Result.Bottom := Result.Bottom + (APlate.Bottom - Result.Bottom) * P
          else
            Result.Top := Result.Top - (Result.Top - APlate.Top) * P;
        end
        else if FPillDir > 0 then
          Result.Right := Result.Right + (APlate.Right - Result.Right) * P
        else
          Result.Left := Result.Left - (Result.Left - APlate.Left) * P;
      end;
    rpaEnter:
      begin
        if T < PillLeaveMs then
          Exit(TRectF.Empty);
        // From the edge facing the old button (FPillDir points at it).
        P := CubicBezier(0.2, 0, 0, 1, Min(1, (T - PillLeaveMs) / PillEnterMs));
        if Vertical then
        begin
          if FPillDir < 0 then
            Result.Top := APlate.Top + (Result.Top - APlate.Top) * P
          else
            Result.Bottom := APlate.Bottom - (APlate.Bottom - Result.Bottom) * P;
        end
        else if FPillDir < 0 then
          Result.Left := APlate.Left + (Result.Left - APlate.Left) * P
        else
          Result.Right := APlate.Right - (APlate.Right - Result.Right) * P;
      end;
  end;
end;

procedure TCWSFMXRailButton.Click;
begin
  if not AbsoluteEnabled then
    Exit;
  if FGroupName <> '' then
    IsSelected := True
  else
    IsSelected := not FIsSelected;
  inherited;
end;

procedure TCWSFMXRailButton.DblClick;
begin
  // FMX sends the second of two fast clicks as DblClick only.
  inherited;
  Click;
end;

procedure TCWSFMXRailButton.SimulateState(const AHover, APressed: Boolean);
begin
  FHover := AHover;
  FKeyDown := APressed;
  Repaint;
end;

procedure TCWSFMXRailButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FPointerFocus := True;
  FFocusVisual := False;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  Repaint;
end;

procedure TCWSFMXRailButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  FHover := LocalRect.Contains(TPointF.Create(X, Y));
  Repaint;
end;

procedure TCWSFMXRailButton.DoMouseEnter;
begin
  inherited;
  FHover := True;
  Repaint;
end;

procedure TCWSFMXRailButton.DoMouseLeave;
begin
  inherited;
  FHover := False;
  Repaint;
end;

procedure TCWSFMXRailButton.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Group: TArray<TCWSFMXRailButton>;
  I, J, Step: Integer;
begin
  if Shift * [ssAlt, ssCtrl] = [] then
  begin
    if (Key = vkReturn) or (Key = vkSpace) or ((Key = 0) and (KeyChar = ' ')) then
    begin
      FFocusVisual := True;
      FKeyDown := True;
      Repaint;
      Key := 0;
      KeyChar := #0;
      Exit;
    end;
    Step := 0;
    case Key of
      vkUp, vkLeft: Step := -1;
      vkDown, vkRight: Step := 1;
    end;
    if (Step <> 0) and (FGroupName <> '') then
    begin
      Group := GroupButtons;
      I := -1;
      for J := 0 to High(Group) do
        if Group[J] = Self then
          I := J;
      J := I + Step;
      while (J >= 0) and (J <= High(Group)) and not (Group[J].Visible and Group[J].AbsoluteEnabled) do
        Inc(J, Step);
      if (I >= 0) and (J >= 0) and (J <= High(Group)) then
      begin
        Group[J].FFocusVisual := True;
        Group[J].SetFocus;
        Group[J].Click;
        Group[J].FFocusVisual := True;
        Group[J].Repaint;
      end;
      Key := 0;
      Exit;
    end;
  end;
  if Key = vkTab then
    FFocusVisual := True;
  inherited;
end;

procedure TCWSFMXRailButton.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if FKeyDown and ((Key = vkReturn) or (Key = vkSpace) or (KeyChar = ' ')) then
  begin
    FKeyDown := False;
    Key := 0;
    KeyChar := #0;
    Click;
    Repaint;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXRailButton.DoEnter;
begin
  inherited;
  FFocusVisual := not FPointerFocus and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXRailButton.DoExit;
begin
  inherited;
  FFocusVisual := False;
  FKeyDown := False;
  Repaint;
end;

procedure TCWSFMXRailButton.DoDeactivate;
begin
  // FMX calls DoExit here and DoEnter from DoActivate: not a new focus.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXRailButton.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXRailButton.EnabledChanged;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXRailButton.Paint;
var
  Pal: TCWSFMXPalette;
  M: TCWSFMXRailMetrics;
  Plate, Pill: TRectF;
  State: TCWSFMXRailState;
  Opacity: Single;
begin
  Pal := Palette;
  M := Metrics;
  Plate := M.PlateRect(LocalRect);
  Opacity := AbsoluteOpacity;
  State.Enabled := AbsoluteEnabled;
  if not State.Enabled then
    Opacity := Opacity * DisabledOpacity;
  State.Selected := FIsSelected;
  State.Hover := State.Enabled and FHover;
  State.Pressed := State.Enabled and ((Pressed and FHover) or FKeyDown);
  State.Badge := FShowBadge;
  State.HideLabelWhenSelected := FHideTextWhenSelected;

  FillRoundRect(Canvas, Plate, M.Radius, RailBackColor(Pal, State), Opacity);

  DrawRailContent(Canvas, Plate, M, Pal, FText, State, Pal.AccentFillDefault, Opacity,
    procedure(const ACanvas: TCanvas; const ACenter: TPointF; const ASize: Single;
      const AColor: TAlphaColor; const AOpacity: Single; const ASelected: Boolean)
    var
      Accent: TAlphaColor;
    begin
      // The selected icon is drawn in the accent color already, a disabled
      // one in one color: the accent layer takes AColor then.
      Accent := IconAccentColor(Pal, AColor, ASelected or not AbsoluteEnabled);
      if ASelected and not FSelectedIcon.IsEmpty then
        PaintRailIcon(ACanvas, FSelectedIcon, ACenter, ASize, AColor, AOpacity, Accent)
      else
        PaintRailIcon(ACanvas, FIcon, ACenter, ASize, AColor, AOpacity, Accent);
    end);

  // Selection indicator: grows in from its center, or moves between the
  // buttons of a group as in NavigationView (see CurrentPill).
  Pill := CurrentPill(Plate, M);
  if (Pill.Width > 0) and (Pill.Height > 0) then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Pal.AccentFillDefault;
    Canvas.FillRect(Pill, Min(2, Min(Pill.Width, Pill.Height) / 2), Min(2, Min(Pill.Width, Pill.Height) / 2),
      AllCorners, Opacity);
  end;

  if IsFocused and FFocusVisual then
    DrawRailFocus(Canvas, Plate, M.Radius, Pal, AbsoluteOpacity);

  if (csDesigning in ComponentState) and FIcon.IsEmpty and (FText = '') then
  begin
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Thickness := 1;
    Canvas.Stroke.Dash := TStrokeDash.Dash;
    Canvas.Stroke.Color := $A0909090;
    Canvas.DrawRect(LocalRect, 0, 0, AllCorners, 1);
    Canvas.Stroke.Dash := TStrokeDash.Solid;
  end;
end;

end.
