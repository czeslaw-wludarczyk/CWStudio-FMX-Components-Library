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

unit CWSFMX.WinUI.SplitButton;

{ WinUI 3 SplitButton and ToggleSplitButton (SplitButton.xaml).

  A split button has two parts: the primary part with Text / Icon runs
  OnClick, the secondary part on the right (35 px, a 12 px chevron) opens
  DropDownMenu as a WinUI MenuFlyout. A 1 px divider separates them. Each
  part has its own pointer over and pressed state; while the flyout is open
  both parts look pressed.

    Split := TCWSFMXSplitButton.Create(Self);
    Split.Parent := Self;
    Split.Text := 'Choose color';
    Split.DropDownMenu := PopupMenu1;
    Split.OnClick := ApplyColorClick;

  Keyboard: Space / Enter run the primary part, Alt+Down and F4 open the
  flyout.

  TCWSFMXToggleSplitButton: a click on the primary part toggles Checked
  (OnChange); checked, the button takes the accent colors.

  Everything of TCWSFMXButton that concerns the content works here as well
  (Text, Icon, Images / ImageIndex, IconPosition, AccentColor, FillColor,
  HoverFillColor, PressedFillColor, BorderColor, TextColor). ButtonStyle is
  not used: a split button is always the standard (or, checked, the accent)
  button of WinUI. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics, FMX.Menus,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Button, CWSFMX.WinUI.DropDownButton, CWSFMX.WinUI.GridFlyout;

const
  // SplitButton_themeresources.xaml
  WinUISplitButtonPaddingLeft = 11;       // SplitButtonPadding 11,6,11,7
  WinUISplitButtonPaddingTop = 6;
  WinUISplitButtonPaddingRight = 11;
  WinUISplitButtonPaddingBottom = 7;
  WinUISplitButtonPrimaryMinWidth = 35;   // SplitButtonPrimaryButtonSize
  WinUISplitButtonSecondaryWidth = 35;    // SplitButtonSecondaryButtonSize
  WinUISplitButtonDividerWidth = 1;
  WinUISplitButtonChevronRight = 12;      // SecondaryButton Padding 0,0,12,0
  WinUISplitButtonFocusMargin = 1;       // FocusVisualMargin -1

type
  /// <summary>Part of a split button.</summary>
  TCWSFMXSplitButtonPart = (sbpNone, sbpPrimary, sbpSecondary);

  /// <summary>WinUI 3 SplitButton.</summary>
  TCWSFMXSplitButton = class(TCWSFMXButton)
  private
    FDropDownMenu: TPopupMenu;
    FFlyout: TCWSFMXMenuFlyout;
    FChromePrimary: TBitmap;
    FChromeSecondary: TBitmap;
    FHotPart: TCWSFMXSplitButtonPart;
    FPressPart: TCWSFMXSplitButtonPart;
    FMouseIsDown: Boolean;
    FGridItems: TCWSFMXGridItems;
    FGridFlyout: TCWSFMXGridFlyout;
    FGridColumns: Integer;
    FGridItemSize: Single;
    FGridIconSize: Single;
    FGridItemIndex: Integer;
    FShowSelectedItem: Boolean;
    FOnGridItemClick: TCWSFMXGridItemEvent;
    procedure FlyoutClosed(Sender: TObject);
    procedure GridItemsChanged(Sender: TObject);
    procedure SetGridItems(const Value: TCWSFMXGridItems);
    procedure SetGridColumns(const Value: Integer);
    procedure SetGridItemIndex(const Value: Integer);
    procedure SetShowSelectedItem(const Value: Boolean);
    function IsGridItemSizeStored: Boolean;
    function IsGridIconSizeStored: Boolean;
    function SelectedGridItem: TCWSFMXGridItem;
    procedure SetDropDownMenu(const Value: TPopupMenu);
    function PartAt(const X: Single): TCWSFMXSplitButtonPart;
    function PixelAligned: Boolean;
  protected
    /// <summary>A cell of the grid flyout was chosen: sets GridItemIndex and
    /// fires OnGridItemClick.</summary>
    procedure GridSelect(Sender: TObject; const AIndex: Integer); virtual;
    /// <summary>True while the button shows its checked (accent) look.</summary>
    function IsCheckedLook: Boolean; virtual;
    /// <summary>Runs the primary part (OnClick; the toggle of a ToggleSplitButton).</summary>
    procedure PrimaryClick; virtual;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Paint; override;
    procedure Loaded; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseClick(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    function EffectiveStyle: TCWSFMXButtonStyle; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    procedure DoMouseLeave; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    function DesiredSize: TSizeF; override;
    /// <summary>Width of the primary part (the rest is divider + secondary part).</summary>
    function PrimaryWidth: Single;
    /// <summary>Visual state of one part.</summary>
    function PartState(const APart: TCWSFMXSplitButtonPart): TCWSFMXButtonState;
    /// <summary>Opens DropDownMenu below the button.</summary>
    procedure DropDown(const AKeyboard: Boolean = False);
    procedure CloseUp;
    function IsDroppedDown: Boolean;
    /// <summary>Part under the pointer (sbpNone outside). For tests.</summary>
    property HotPart: TCWSFMXSplitButtonPart read FHotPart;
  published
    /// <summary>Items of the flyout of the secondary part (Text '-' = separator).</summary>
    property DropDownMenu: TPopupMenu read FDropDownMenu write SetDropDownMenu;
    /// <summary>Cells of a grid flyout (color swatches and / or icons, the color
    /// SplitButton of WinUI Gallery). When there are any, the secondary part
    /// opens this grid instead of DropDownMenu.</summary>
    property GridItems: TCWSFMXGridItems read FGridItems write SetGridItems;
    /// <summary>Columns of the grid (ItemsWrapGrid MaximumRowsOrColumns).</summary>
    property GridColumns: Integer read FGridColumns write SetGridColumns default WinUIGridDefaultColumns;
    /// <summary>Size of a swatch / cell (the container is 12 px larger).</summary>
    property GridItemSize: Single read FGridItemSize write FGridItemSize stored IsGridItemSizeStored nodefault;
    /// <summary>Size of the icons in the cells.</summary>
    property GridIconSize: Single read FGridIconSize write FGridIconSize stored IsGridIconSizeStored nodefault;
    /// <summary>The chosen cell (-1 = none); it has the selection ring in the grid.</summary>
    property GridItemIndex: Integer read FGridItemIndex write SetGridItemIndex default -1;
    /// <summary>The primary part shows the chosen cell: its icon becomes Icon;
    /// its color fills the primary part of a button without text and icon,
    /// or is a bar under the content.</summary>
    property ShowSelectedItem: Boolean read FShowSelectedItem write SetShowSelectedItem default True;
    /// <summary>A cell of the grid was chosen (GridItemIndex is set already).</summary>
    property OnGridItemClick: TCWSFMXGridItemEvent read FOnGridItemClick write FOnGridItemClick;
  end;

  /// <summary>WinUI 3 ToggleSplitButton: the primary part toggles Checked.</summary>
  TCWSFMXToggleSplitButton = class(TCWSFMXSplitButton)
  private
    FChecked: Boolean;
    FCheckOnGridSelect: Boolean;
    FOnChange: TNotifyEvent;
    procedure SetChecked(const Value: Boolean);
  protected
    function IsCheckedLook: Boolean; override;
    function EffectiveStyle: TCWSFMXButtonStyle; override;
    /// <summary>Choosing a cell of the grid also turns the button on, as in the
    /// ToggleSplitButton sample of WinUI Gallery (a list style chosen from the
    /// flyout applies the list).</summary>
    procedure GridSelect(Sender: TObject; const AIndex: Integer); override;
    procedure PrimaryClick; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Checked: Boolean read FChecked write SetChecked default False;
    /// <summary>Choosing a cell of GridItems sets Checked to True.</summary>
    property CheckOnGridSelect: Boolean read FCheckOnGridSelect write FCheckOnGridSelect default True;
    /// <summary>Fires when Checked changes.</summary>
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Math.Vectors;

{ TCWSFMXSplitButton }

constructor TCWSFMXSplitButton.Create(AOwner: TComponent);
begin
  inherited;
  FFlyout := TCWSFMXMenuFlyout.Create(Self);
  FFlyout.OnClosed := FlyoutClosed;
  FGridItems := TCWSFMXGridItems.Create(Self);
  FGridItems.OnChange := GridItemsChanged;
  FGridFlyout := TCWSFMXGridFlyout.Create(Self);
  FGridFlyout.OnSelect := GridSelect;
  FGridFlyout.OnClosed := FlyoutClosed;
  FGridColumns := WinUIGridDefaultColumns;
  FGridItemSize := WinUIGridDefaultItemSize;
  FGridIconSize := WinUIGridDefaultIconSize;
  FGridItemIndex := -1;
  FShowSelectedItem := True;
end;

destructor TCWSFMXSplitButton.Destroy;
begin
  FGridFlyout.Free;
  FGridItems.Free;
  FFlyout.Free;
  FChromePrimary.Free;
  FChromeSecondary.Free;
  inherited;
end;

procedure TCWSFMXSplitButton.SetDropDownMenu(const Value: TPopupMenu);
begin
  if FDropDownMenu <> Value then
  begin
    if FDropDownMenu <> nil then
      FDropDownMenu.RemoveFreeNotification(Self);
    FDropDownMenu := Value;
    if FDropDownMenu <> nil then
      FDropDownMenu.FreeNotification(Self);
  end;
end;

procedure TCWSFMXSplitButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FDropDownMenu) then
    FDropDownMenu := nil;
end;

function TCWSFMXSplitButton.DesiredSize: TSizeF;
var
  Content: TSizeF;
begin
  Content := ContentSize;
  Result.Width := Max(WinUISplitButtonPrimaryMinWidth, Content.Width + WinUISplitButtonPaddingLeft +
    WinUISplitButtonPaddingRight) + WinUISplitButtonDividerWidth + WinUISplitButtonSecondaryWidth;
  // 6 + 19 + 7 = 32: the text line box of a WinUI button is 19 px, one less
  // than the 20 px ContentSize counts for it (and for a 20 px icon).
  Result.Height := Max(WinUIButtonHeight, Content.Height - 1 + WinUISplitButtonPaddingTop +
    WinUISplitButtonPaddingBottom);
end;

function TCWSFMXSplitButton.PrimaryWidth: Single;
begin
  Result := Max(0, Width - WinUISplitButtonDividerWidth - WinUISplitButtonSecondaryWidth);
end;

function TCWSFMXSplitButton.PartAt(const X: Single): TCWSFMXSplitButtonPart;
begin
  if X >= PrimaryWidth + WinUISplitButtonDividerWidth then
    Result := sbpSecondary
  else
    Result := sbpPrimary;
end;

function TCWSFMXSplitButton.IsCheckedLook: Boolean;
begin
  Result := False;
end;

function TCWSFMXSplitButton.PartState(const APart: TCWSFMXSplitButtonPart): TCWSFMXButtonState;
var
  S: TCWSFMXButtonState;
begin
  S := VisualState;
  if S = cbstDisabled then
    Exit(cbstDisabled);
  if IsDroppedDown then
    Exit(cbstPressed);
  case S of
    cbstPressed:
      // Space / Enter press the whole button (TouchPressed of WinUI).
      if not FMouseIsDown or (APart = FPressPart) then
        Result := cbstPressed
      else
        Result := cbstNormal;
    cbstPointerOver:
      if (FMouseIsDown and (APart = FPressPart)) or (not FMouseIsDown and (APart = FHotPart)) then
        Result := cbstPointerOver
      else
        Result := cbstNormal;
  else
    Result := cbstNormal;
  end;
end;

function TCWSFMXSplitButton.PixelAligned: Boolean;
const
  Eps = 0.001;
var
  M: TMatrix;
begin
  M := Canvas.Matrix;
  Result := SameValue(Canvas.Scale, 1, Eps) and SameValue(M.m11, 1, Eps) and SameValue(M.m22, 1, Eps) and
    (Abs(M.m12) < Eps) and (Abs(M.m21) < Eps) and (Abs(M.m31 - Round(M.m31)) < Eps) and
    (Abs(M.m32 - Round(M.m32)) < Eps) and (Abs(Width - Round(Width)) < Eps) and
    (Abs(Height - Round(Height)) < Eps) and (Width >= 2) and (Height >= 2);
end;

procedure TCWSFMXSplitButton.Paint;
var
  Pal: TCWSFMXPalette;
  Checked, Open, Aligned: Boolean;

  { Background and border of one part: the chrome of the whole button,
    clipped to the columns of the part (the border of WinUI is two Grids with
    BorderThickness 1,1,0,1 and 0,1,1,1 over one rounded root). }
  procedure PaintPart(const APart: TCWSFMXSplitButtonPart; var ABitmap: TBitmap; const AClip: TRectF;
    out AFill: TAlphaColor);
  var
    St: TCWSFMXButtonState;
    RingDefault, RingSecondary: TAlphaColor;
    RingMode: TCWSFMXRingMode;
    State: TCanvasSaveState;
  begin
    St := PartState(APart);
    AFill := StateFill(St);
    RingDefault := Pal.ControlStrokeDefault;
    RingSecondary := TAlphaColors.Null;
    RingMode := crmFlat;
    if Checked then
    begin
      // Checked keeps the accent elevation border when pressed; the open
      // flyout takes it away (SplitButtonBorderBrushCheckedPressed).
      if Open then
        RingMode := crmNone
      else
      begin
        RingDefault := Pal.ControlStrokeOnAccentDefault;
        RingSecondary := Pal.ControlStrokeOnAccentSecondary;
        RingMode := crmBottom;
      end;
    end
    else if St in [cbstNormal, cbstPointerOver] then
    begin
      RingSecondary := Pal.ControlStrokeSecondary;
      if Pal.IsDark then
        RingMode := crmTop
      else
        RingMode := crmBottom;
    end;
    if TAlphaColorRec(BorderColor).A > 0 then
    begin
      RingDefault := BorderColor;
      RingSecondary := TAlphaColors.Null;
      RingMode := crmFlat;
    end;

    State := Canvas.SaveState;
    try
      Canvas.IntersectClipRect(AClip);
      if Aligned then
        DrawPixelLayeredChrome(Canvas, ABitmap, TPointF.Zero, Round(Width), Round(Height), AFill,
          RingDefault, RingSecondary, RingMode, AbsoluteOpacity)
      else
      begin
        DrawRoundRectBorder(Canvas, LocalRect, TCWSFMXCornerRadii.Uniform(WinUIButtonRenderRadius),
          TRectF.Empty, AFill, TAlphaColors.Null, AbsoluteOpacity);
        if RingMode <> crmNone then
          DrawRoundRectBorder(Canvas, LocalRect, TCWSFMXCornerRadii.Uniform(WinUIButtonRenderRadius),
            TRectF.Create(WinUIButtonBorderWidth, WinUIButtonBorderWidth, WinUIButtonBorderWidth,
            WinUIButtonBorderWidth), TAlphaColors.Null, RingDefault, AbsoluteOpacity);
      end;
    finally
      Canvas.RestoreState(State);
    end;
  end;

  function PartForeground(const APart: TCWSFMXSplitButtonPart): TAlphaColor;
  var
    St: TCWSFMXButtonState;
  begin
    St := PartState(APart);
    if Checked then
      case St of
        cbstPressed: Result := Pal.TextOnAccentFillSecondary;
        cbstDisabled: Result := Pal.TextFillDisabled;
      else
        Result := Pal.TextOnAccentFillPrimary;
      end
    else if APart = sbpPrimary then
      case St of
        cbstPressed: Result := Pal.TextFillSecondary;
        cbstDisabled: Result := Pal.TextFillDisabled;
      else
        Result := Pal.TextFillPrimary;
      end
    else
      // SplitButtonForegroundSecondary / PointerOver / SecondaryPressed.
      case St of
        cbstPointerOver: Result := Pal.TextFillPrimary;
        cbstPressed: Result := Pal.TextFillTertiary;
        cbstDisabled: Result := Pal.TextFillDisabled;
      else
        Result := Pal.TextFillSecondary;
      end;
    if OverrideForeground(St) <> TAlphaColors.Null then
      Result := OverrideForeground(St);
  end;

var
  P, H: Single;
  PrimaryFill, SecondaryFill, Divider: TAlphaColor;
  Box, FocusR: TRectF;
  Cx: Single;
  Item: TCWSFMXGridItem;
begin
  Pal := Palette;
  Checked := IsCheckedLook;
  Open := IsDroppedDown;
  Aligned := PixelAligned;
  P := Round(PrimaryWidth);
  H := Height;

  // The borders lie over the backgrounds (separate Grids), so the fill goes
  // under the ring. The divider column has no border: it is painted below.
  PaintPart(sbpPrimary, FChromePrimary, TRectF.Create(0, 0, P, H),
    PrimaryFill);
  PaintPart(sbpSecondary, FChromeSecondary, TRectF.Create(P + WinUISplitButtonDividerWidth, 0, Width, H),
    SecondaryFill);

  // Divider: full height over the primary background (Grid.ColumnSpan 2 of
  // PrimaryBackgroundGrid; disabled, only the inner button has a background).
  if Checked then
    Divider := Pal.ControlStrokeOnAccentTertiary
  else
    Divider := Pal.ControlStrokeDefault;
  if PartState(sbpPrimary) <> cbstDisabled then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := PrimaryFill;
    Canvas.FillRect(TRectF.Create(P, 0, P + WinUISplitButtonDividerWidth, H), 0, 0, [], AbsoluteOpacity);
  end;
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := Divider;
  Canvas.FillRect(TRectF.Create(P, 0, P + WinUISplitButtonDividerWidth, H), 0, 0, [], AbsoluteOpacity);

  // Primary content; the color of the chosen grid cell.
  Item := nil;
  if FShowSelectedItem then
    Item := SelectedGridItem;
  if (Item <> nil) and (Item.Color <> TAlphaColors.Null) and (Text = '') and Icon.IsEmpty then
  begin
    // The swatch is the primary part (Gallery: Padding 0, CornerRadius 4,0,0,4).
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Item.Color;
    Canvas.FillRect(TRectF.Create(WinUIButtonBorderWidth, WinUIButtonBorderWidth, P, H - WinUIButtonBorderWidth),
      WinUIButtonRenderRadius - WinUIButtonBorderWidth, WinUIButtonRenderRadius - WinUIButtonBorderWidth,
      [TCorner.TopLeft, TCorner.BottomLeft], AbsoluteOpacity * IfThen(PartState(sbpPrimary) = cbstDisabled, 0.4, 1));
  end
  else
  begin
    PaintContent(TRectF.Create(WinUISplitButtonPaddingLeft, WinUISplitButtonPaddingTop,
      P - WinUISplitButtonPaddingRight, H - WinUISplitButtonPaddingBottom), PartState(sbpPrimary),
      PartForeground(sbpPrimary));
    if (Item <> nil) and (Item.Color <> TAlphaColors.Null) then
    begin
      // A color bar under the content, like the font color button of an editor.
      Canvas.Fill.Kind := TBrushKind.Solid;
      Canvas.Fill.Color := Item.Color;
      Canvas.FillRect(TRectF.Create(WinUISplitButtonPaddingLeft, H - WinUISplitButtonPaddingBottom + 1,
        P - WinUISplitButtonPaddingRight, H - WinUISplitButtonPaddingBottom + 4), 1, 1, AllCorners,
        AbsoluteOpacity * IfThen(PartState(sbpPrimary) = cbstDisabled, 0.4, 1));
    end;
  end;

  // Chevron: right aligned in the secondary part, vertically centered.
  Cx := Width - WinUISplitButtonChevronRight - WinUIDropDownChevronSize;
  Box := TRectF.Create(Cx, Round((H - WinUIDropDownChevronSize) / 2), Cx + WinUIDropDownChevronSize, 0);
  Box.Bottom := Box.Top + WinUIDropDownChevronSize;
  DrawWinUIChevronDown(Canvas, Box, PartForeground(sbpSecondary),
    (PartState(sbpSecondary) = cbstPressed) and not Open, AbsoluteOpacity);

  // Keyboard focus visual around the whole button, 1 px outside (FocusVisualMargin -1).
  if IsFocused and FocusVisual then
  begin
    FocusR := LocalRect;
    FocusR.Inflate(WinUISplitButtonFocusMargin, WinUISplitButtonFocusMargin);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIButtonCornerRadius +
      WinUISplitButtonFocusMargin), TRectF.Create(WinUIFocusPrimaryThickness, WinUIFocusPrimaryThickness,
      WinUIFocusPrimaryThickness, WinUIFocusPrimaryThickness), TAlphaColors.Null, Pal.FocusStrokeOuter,
      AbsoluteOpacity);
    FocusR.Inflate(-WinUIFocusPrimaryThickness, -WinUIFocusPrimaryThickness);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIButtonCornerRadius +
      WinUISplitButtonFocusMargin - WinUIFocusPrimaryThickness), TRectF.Create(WinUIFocusSecondaryThickness,
      WinUIFocusSecondaryThickness, WinUIFocusSecondaryThickness, WinUIFocusSecondaryThickness),
      TAlphaColors.Null, Pal.FocusStrokeInner, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXSplitButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if Button = TMouseButton.mbLeft then
  begin
    FPressPart := PartAt(X);
    FHotPart := FPressPart;
    FMouseIsDown := True;
  end;
  inherited;
end;

procedure TCWSFMXSplitButton.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Part: TCWSFMXSplitButtonPart;
begin
  inherited;
  if LocalRect.Contains(TPointF.Create(X, Y)) then
    Part := PartAt(X)
  else
    Part := sbpNone;
  if Part <> FHotPart then
  begin
    FHotPart := Part;
    Repaint;
  end;
end;

procedure TCWSFMXSplitButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if Button = TMouseButton.mbLeft then
    FMouseIsDown := False;
  inherited;
end;

procedure TCWSFMXSplitButton.MouseClick(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  // Pressed on one part and released on the other: no click (two buttons in WinUI).
  if (Button = TMouseButton.mbLeft) and (PartAt(X) <> FPressPart) then
    Exit;
  inherited;
end;

function TCWSFMXSplitButton.EffectiveStyle: TCWSFMXButtonStyle;
begin
  // Always the standard button; the checked ToggleSplitButton is the accent one.
  Result := cbsStandard;
end;

procedure TCWSFMXSplitButton.DoMouseLeave;
begin
  FHotPart := sbpNone;
  inherited;
end;

procedure TCWSFMXSplitButton.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  // Alt+Down and F4 open the flyout (SplitButton::OnSplitButtonKeyUp).
  if ((Key = vkDown) and (ssAlt in Shift)) or ((Key = vkF4) and (Shift = [])) then
  begin
    Key := 0;
    if AbsoluteEnabled then
      DropDown(True);
    Exit;
  end;
  if (Key = vkSpace) or (Key = vkReturn) or (KeyChar = ' ') then
    FPressPart := sbpPrimary;
  inherited;
end;

procedure TCWSFMXSplitButton.DialogKey(var Key: Word; Shift: TShiftState);
begin
  // Keys of an open grid that did not pass its keyboard hook (posted keys).
  if FGridFlyout.IsOpen and FGridFlyout.HandleKey(Key) then
  begin
    Key := 0;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXSplitButton.Click;
begin
  if FPressPart = sbpSecondary then
  begin
    FPressPart := sbpPrimary;
    // The click that closed the flyout must not open it again.
    if not FFlyout.JustClosed and not FGridFlyout.JustClosed then
      DropDown(False);
  end
  else
    PrimaryClick;
end;

procedure TCWSFMXSplitButton.PrimaryClick;
begin
  inherited Click;
end;

function TCWSFMXSplitButton.IsDroppedDown: Boolean;
begin
  Result := ((FFlyout <> nil) and FFlyout.IsOpen) or ((FGridFlyout <> nil) and FGridFlyout.IsOpen);
end;

procedure TCWSFMXSplitButton.CloseUp;
begin
  FFlyout.Close;
  FGridFlyout.Close;
end;

procedure TCWSFMXSplitButton.DropDown(const AKeyboard: Boolean);
begin
  if FGridItems.Count > 0 then
    FGridFlyout.Show(FGridItems, FGridColumns, FGridItemSize, FGridIconSize, FGridItemIndex, Palette, AKeyboard)
  else
    FFlyout.Show(FDropDownMenu, Palette, AKeyboard);
  Repaint;
end;

procedure TCWSFMXSplitButton.FlyoutClosed(Sender: TObject);
begin
  Repaint;
end;

procedure TCWSFMXSplitButton.Loaded;
begin
  inherited;
  // GridItemIndex streams before GridItems: clamp it now.
  if FGridItemIndex >= FGridItems.Count then
    FGridItemIndex := -1;
end;

procedure TCWSFMXSplitButton.SetGridItems(const Value: TCWSFMXGridItems);
begin
  FGridItems.Assign(Value);
end;

procedure TCWSFMXSplitButton.GridItemsChanged(Sender: TObject);
begin
  if csLoading in ComponentState then
    Exit;
  if FGridItemIndex >= FGridItems.Count then
    FGridItemIndex := -1;
  Repaint;
end;

procedure TCWSFMXSplitButton.SetGridColumns(const Value: Integer);
begin
  FGridColumns := Max(1, Value);
end;

function TCWSFMXSplitButton.IsGridItemSizeStored: Boolean;
begin
  Result := not SameValue(FGridItemSize, WinUIGridDefaultItemSize);
end;

function TCWSFMXSplitButton.IsGridIconSizeStored: Boolean;
begin
  Result := not SameValue(FGridIconSize, WinUIGridDefaultIconSize);
end;

function TCWSFMXSplitButton.SelectedGridItem: TCWSFMXGridItem;
begin
  if (FGridItemIndex >= 0) and (FGridItemIndex < FGridItems.Count) then
    Result := FGridItems[FGridItemIndex]
  else
    Result := nil;
end;

procedure TCWSFMXSplitButton.SetGridItemIndex(const Value: Integer);
var
  Item: TCWSFMXGridItem;
  Offset: TPointF;
begin
  if csLoading in ComponentState then
  begin
    // Kept raw while loading; Loaded clamps it.
    FGridItemIndex := Value;
    Exit;
  end;
  if (Value < -1) or (Value >= FGridItems.Count) then
    Exit;
  if FGridItemIndex <> Value then
  begin
    FGridItemIndex := Value;
    Item := SelectedGridItem;
    // The icon of the chosen cell becomes the icon of the button, which keeps
    // its own offset.
    if FShowSelectedItem and (Item <> nil) and not Item.Icon.IsEmpty then
    begin
      Offset := TPointF.Create(Icon.OffsetX, Icon.OffsetY);
      Icon.BeginUpdate;
      try
        Icon := Item.Icon;
        Icon.OffsetX := Offset.X;
        Icon.OffsetY := Offset.Y;
      finally
        Icon.EndUpdate;
      end;
    end;
    Repaint;
  end;
end;

procedure TCWSFMXSplitButton.SetShowSelectedItem(const Value: Boolean);
begin
  if FShowSelectedItem <> Value then
  begin
    FShowSelectedItem := Value;
    Repaint;
  end;
end;

procedure TCWSFMXSplitButton.GridSelect(Sender: TObject; const AIndex: Integer);
begin
  GridItemIndex := AIndex;
  if Assigned(FOnGridItemClick) then
    FOnGridItemClick(Self, AIndex);
end;

{ TCWSFMXToggleSplitButton }

constructor TCWSFMXToggleSplitButton.Create(AOwner: TComponent);
begin
  inherited;
  FCheckOnGridSelect := True;
end;

procedure TCWSFMXToggleSplitButton.GridSelect(Sender: TObject; const AIndex: Integer);
begin
  // Checked first: OnGridItemClick sees the button on.
  if FCheckOnGridSelect then
    Checked := True;
  inherited;
end;

function TCWSFMXToggleSplitButton.IsCheckedLook: Boolean;
begin
  // Disabled, a checked button looks like the disabled standard one (the
  // Disabled VisualState of SplitButton.xaml has no checked variant).
  Result := FChecked and AbsoluteEnabled;
end;

function TCWSFMXToggleSplitButton.EffectiveStyle: TCWSFMXButtonStyle;
begin
  if IsCheckedLook then
    Result := cbsAccent
  else
    Result := cbsStandard;
end;

procedure TCWSFMXToggleSplitButton.SetChecked(const Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked := Value;
    StateChanged(False);
    if not (csLoading in ComponentState) and Assigned(FOnChange) then
      FOnChange(Self);
  end;
end;

procedure TCWSFMXToggleSplitButton.PrimaryClick;
begin
  // ToggleSplitButton::OnClickPrimary: toggle, then the Click event.
  if not (csDesigning in ComponentState) then
    Checked := not Checked;
  inherited;
end;

end.
