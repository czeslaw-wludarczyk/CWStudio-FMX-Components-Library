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

unit CWSFMX.WinUI.RadioButton;

{ TCWSFMXRadioButton and TCWSFMXRadioButtons - the WinUI 3 RadioButton and
  RadioButtons controls for FMX (no styles, no Skia).

  Values from microsoft-ui-xaml (controls/dev/CommonStyles/
  RadioButton_themeresources.xaml, controls/dev/RadioButtons/RadioButtons.xaml,
  RadioButtons_themeresources.xaml, RadioButtons.cpp):

  - a 20 px circle (OuterEllipse, 1 px stroke) in a 32 px high row, the text
    8 px right of it at the top (Padding 8,6,0,0), MinWidth 120;
  - unchecked: ControlAltFillSecondary / Tertiary / Quarternary / Disabled in
    ControlStrongStrokeDefault (Disabled while pressed and disabled);
  - checked: the circle in AccentFillDefault / Secondary / Tertiary / Disabled
    with a TextOnAccentFillPrimary dot of 12 px that grows to 14 px under the
    pointer and while disabled and shrinks to 10 px while pressed
    (ControlNormalAnimationDuration, ControlFastOutSlowInKeySpline; back to
    12 px at once in the Normal state, which has no animation); the dot has
    the 1 px AccentControlElevationBorderBrush ring;
  - pressing an unchecked button shows a dot growing from 4 to 10 px over
    ControlFastAnimationDuration;
  - focus rectangle 7 x 3 px outside the control (FocusVisualMargin).

  RadioButtons: the header (TextFillPrimary, 8 px under it) above the items in
  a column-major grid (MaxColumns), each column as wide as the widest item,
  7 px between the columns and 8 px between the rows. One tab stop: Up / Down
  move to the previous / next item, Left / Right to the item in the column
  beside, no wrapping; the selection follows the focus (Ctrl held moves the
  focus alone, Space then selects).

  USAGE

    RadioButton1.Text := 'Option 1';
    RadioButton1.GroupName := 'Options';   // empty: the group of the parent
    RadioButton1.Checked := True;

    RadioButtons1.Header := 'Background color';
    RadioButtons1.Items.Text := 'Red'#13#10'Green'#13#10'Blue';
    RadioButtons1.ItemIndex := 0;
    RadioButtons1.OnChange := ColorsChange; }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator;

const
  // RadioButton_themeresources.xaml
  WinUIRadioButtonSize = 20;                // OuterEllipse Width / Height
  WinUIRadioButtonBorderWidth = 1;          // RadioButtonBorderThemeThickness
  WinUIRadioButtonGlyphSize = 12;           // RadioButtonCheckGlyphSize
  WinUIRadioButtonGlyphPointerOverSize = 14; // RadioButtonCheckGlyphPointerOverSize
  WinUIRadioButtonGlyphPressedSize = 10;    // RadioButtonCheckGlyphPressedOverSize
  WinUIRadioButtonPressedGlyphStart = 4;    // PressedCheckGlyph Width / Height
  WinUIRadioButtonPressedGlyphSize = 10;    // ... animated to 10 while pressed
  WinUIRadioButtonHeight = 32;              // inner Grid Height
  WinUIRadioButtonMinWidth = 120;           // MinWidth
  WinUIRadioButtonPaddingLeft = 8;          // Padding 8,6,0,0
  WinUIRadioButtonPaddingTop = 6;
  WinUIRadioButtonFontSize = WinUIControlFontSize;
  WinUIRadioButtonTextHeight = WinUITypeBodyLineHeight;
  WinUIRadioButtonFocusMarginX = 7;         // FocusVisualMargin -7,-3,-7,-3
  WinUIRadioButtonFocusMarginY = 3;
  WinUIRadioButtonElevationHeight = 3;      // AccentControlElevationBorderBrush EndPoint 0,3
  // RadioButtons_themeresources.xaml
  WinUIRadioButtonsColumnSpacing = 7;       // RadioButtonsColumnSpacing
  WinUIRadioButtonsRowSpacing = 8;          // RadioButtonsRowSpacing
  WinUIRadioButtonsHeaderGap = 8;           // RadioButtonsTopHeaderMargin 0,0,0,8

type
  TCWSFMXRadioVisualState = (rbvNormal, rbvPointerOver, rbvPressed, rbvDisabled);

  /// <summary>Animation of the dot of one radio button.</summary>
  TCWSFMXRadioAnimation = record
    State: TCWSFMXRadioVisualState;
    Valid: Boolean;
    GlyphFrom, GlyphTo: Single;
    GlyphStart: Double;
    GlyphMs: Integer;
    PressStart: Double;
    /// <summary>Takes the new visual state; True while something animates.</summary>
    function Update(const AState: TCWSFMXRadioVisualState; const AAnimate: Boolean): Boolean;
    function GlyphSize: Single;
    function PressedGlyphSize: Single;
    function Running: Boolean;
  end;

  /// <summary>The WinUI 3 RadioButton.</summary>
  TCWSFMXRadioButton = class(TControl, ICWSFMXPaletteClient)
  private
    FText: string;
    FChecked: Boolean;
    FGroupName: string;
    FAutoSize: Boolean;
    FAnimations: Boolean;
    FAccentColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FOnChange: TNotifyEvent;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FDown: Boolean;
    FKeyDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FTextWidth: Single;
    FAnim: TCWSFMXRadioAnimation;
    FTimer: TCWSFMXAnimationTimer;
    procedure SetText(const Value: string);
    procedure SetChecked(const Value: Boolean);
    procedure SetGroupName(const Value: string);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    function GetPalette: TCWSFMXPalette;
    procedure TimerTick(Sender: TObject);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    function TextWidth: Single;
    /// <summary>Unchecks the other buttons of the group.</summary>
    procedure UncheckGroup;
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
    procedure SetName(const NewName: TComponentName); override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    procedure DoChange; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Checks the button (a click never unchecks it).</summary>
    procedure Click; override;
    procedure DblClick; override;
    function DesiredSize: TSizeF; virtual;
    procedure AdjustSize;
    function VisualState: TCWSFMXRadioVisualState;
    property Palette: TCWSFMXPalette read GetPalette;
    property FocusVisual: Boolean read FFocusVisual;
  published
    property Text: string read FText write SetText;
    /// <summary>IsChecked of WinUI. Checking a button unchecks the others of its group.</summary>
    property Checked: Boolean read FChecked write SetChecked default False;
    /// <summary>Buttons with the same GroupName on the form form a group; with
    /// an empty GroupName the group is the buttons with no GroupName of the
    /// same parent (WinUI).</summary>
    property GroupName: string read FGroupName write SetGroupName;
    /// <summary>Width follows the text (at least MinWidth 120), height 32.</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    property Animations: Boolean read FAnimations write FAnimations default True;
    /// <summary>Accent of this button; Null (default) takes the accent of the form.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor
      default TAlphaColors.Null;
    /// <summary>Color of the text; Null (default) takes TextFillPrimary.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor
      default TAlphaColors.Null;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property Align;
    property Anchors;
    property CanFocus default True;
    property Cursor;
    property DragMode;
    property Enabled;
    property Height;
    property Hint;
    property HitTest default True;
    property Margins;
    property Opacity;
    property ParentShowHint;
    property PopupMenu;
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
    property OnKeyDown;
    property OnKeyUp;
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

  /// <summary>The WinUI 3 RadioButtons: a header and a group of radio buttons
  /// with one selected item.</summary>
  TCWSFMXRadioButtons = class(TControl, ICWSFMXPaletteClient)
  private
    FHeader: string;
    FItems: TStrings;
    FItemIndex: Integer;
    FFocusIndex: Integer;
    FHotIndex: Integer;
    FDownIndex: Integer;
    FMaxColumns: Integer;
    FAutoSize: Boolean;
    FAnimations: Boolean;
    FAccentColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FOnChange: TNotifyEvent;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FKeyDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FAnims: TArray<TCWSFMXRadioAnimation>;
    FTimer: TCWSFMXAnimationTimer;
    procedure SetHeader(const Value: string);
    procedure SetItems(const Value: TStrings);
    procedure SetItemIndex(const Value: Integer);
    procedure SetMaxColumns(const Value: Integer);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    function GetPalette: TCWSFMXPalette;
    procedure ItemsChanged(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    function HeaderHeight: Single;
    function ColumnCount: Integer;
    function RowCount: Integer;
    function ColumnWidth: Single;
    /// <summary>Rect of an item (32 px high, the width of a column).</summary>
    function ItemRect(const AIndex: Integer): TRectF;
    function ItemAt(const X, Y: Single): Integer;
    function ItemState(const AIndex: Integer): TCWSFMXRadioVisualState;
    /// <summary>Moves the focus to an item (selecting it unless ASelect is False).</summary>
    procedure FocusItem(const AIndex: Integer; const ASelect: Boolean);
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    procedure DoChange; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function DesiredSize: TSizeF; virtual;
    procedure AdjustSize;
    property Palette: TCWSFMXPalette read GetPalette;
    property FocusVisual: Boolean read FFocusVisual;
    /// <summary>The item that has the keyboard focus inside the group.</summary>
    property FocusIndex: Integer read FFocusIndex;
  published
    /// <summary>Text above the items; empty hides it.</summary>
    property Header: string read FHeader write SetHeader;
    property Items: TStrings read FItems write SetItems;
    /// <summary>SelectedIndex of WinUI; -1 = none.</summary>
    property ItemIndex: Integer read FItemIndex write SetItemIndex default -1;
    /// <summary>The items fill the columns top to bottom, up to this many columns.</summary>
    property MaxColumns: Integer read FMaxColumns write SetMaxColumns default 1;
    /// <summary>Size follows the header and the items.</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    property Animations: Boolean read FAnimations write FAnimations default True;
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor
      default TAlphaColors.Null;
    /// <summary>Color of the header and the item texts; Null (default) takes TextFillPrimary.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor
      default TAlphaColors.Null;
    /// <summary>Fires when ItemIndex changes (SelectionChanged).</summary>
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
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
    property PopupMenu;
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
    property OnKeyDown;
    property OnKeyUp;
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

/// <summary>Paints one radio button whose 32 px row starts at ATopLeft.</summary>
procedure PaintWinUIRadio(const ACanvas: TCanvas; const ATopLeft: TPointF; const ARight: Single;
  const AText: string; const AChecked: Boolean; const AState: TCWSFMXRadioVisualState;
  const AGlyphSize, APressedGlyphSize: Single; const APalette: TCWSFMXPalette;
  const ATextColor: TAlphaColor; const AOpacity: Single);

/// <summary>The focus rectangle of WinUI around ARect (7 x 3 px outside).</summary>
procedure PaintWinUIRadioFocus(const ACanvas: TCanvas; const ARect: TRectF;
  const APalette: TCWSFMXPalette; const AOpacity: Single);

implementation

uses
  System.SysUtils, System.Math;

{ Helpers }

function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

function RadioTextColor(const APalette: TCWSFMXPalette; const AState: TCWSFMXRadioVisualState;
  const ACustom: TAlphaColor): TAlphaColor;
begin
  if AState = rbvDisabled then
    Result := APalette.TextFillDisabled
  else if TAlphaColorRec(ACustom).A > 0 then
    Result := ACustom
  else
    Result := APalette.TextFillPrimary;
end;

procedure FillCircle(const ACanvas: TCanvas; const ACenter: TPointF; const ADiameter: Single;
  const AColor: TAlphaColor; const AOpacity: Single);
var
  R: Single;
begin
  if (ADiameter <= 0) or (TAlphaColorRec(AColor).A = 0) then
    Exit;
  R := ADiameter / 2;
  ACanvas.Fill.Kind := TBrushKind.Solid;
  ACanvas.Fill.Color := AColor;
  ACanvas.FillEllipse(TRectF.Create(ACenter.X - R, ACenter.Y - R, ACenter.X + R, ACenter.Y + R), AOpacity);
end;

/// <summary>A circle of 4 cubic arcs, clockwise or counter-clockwise (a hole
/// needs the opposite direction under the non-zero fill rule).</summary>
procedure AddCircle(const APath: TPathData; const ACenter: TPointF; const ARadius: Single;
  const AClockwise: Boolean);
const
  K = 0.5522847498;
var
  R, D: Single;
  CX, CY: Single;
begin
  R := ARadius;
  D := R * K;
  CX := ACenter.X;
  CY := ACenter.Y;
  APath.MoveTo(TPointF.Create(CX + R, CY));
  if AClockwise then
  begin
    // Screen coordinates: y down, so this runs clockwise on screen.
    APath.CurveTo(TPointF.Create(CX + R, CY + D), TPointF.Create(CX + D, CY + R), TPointF.Create(CX, CY + R));
    APath.CurveTo(TPointF.Create(CX - D, CY + R), TPointF.Create(CX - R, CY + D), TPointF.Create(CX - R, CY));
    APath.CurveTo(TPointF.Create(CX - R, CY - D), TPointF.Create(CX - D, CY - R), TPointF.Create(CX, CY - R));
    APath.CurveTo(TPointF.Create(CX + D, CY - R), TPointF.Create(CX + R, CY - D), TPointF.Create(CX + R, CY));
  end
  else
  begin
    APath.CurveTo(TPointF.Create(CX + R, CY - D), TPointF.Create(CX + D, CY - R), TPointF.Create(CX, CY - R));
    APath.CurveTo(TPointF.Create(CX - D, CY - R), TPointF.Create(CX - R, CY - D), TPointF.Create(CX - R, CY));
    APath.CurveTo(TPointF.Create(CX - R, CY + D), TPointF.Create(CX - D, CY + R), TPointF.Create(CX, CY + R));
    APath.CurveTo(TPointF.Create(CX + D, CY + R), TPointF.Create(CX + R, CY + D), TPointF.Create(CX + R, CY));
  end;
  APath.ClosePath;
end;

/// <summary>A ring between ADiameter and ADiameter - 2 * AThickness (the stroke of a XAML Ellipse lies inside it).</summary>
procedure FillRing(const ACanvas: TCanvas; const ACenter: TPointF; const ADiameter, AThickness: Single;
  const AColor: TAlphaColor; const AOpacity: Single);
var
  Path: TPathData;
  R, RI: Single;
begin
  if (ADiameter <= 0) or (TAlphaColorRec(AColor).A = 0) then
    Exit;
  R := ADiameter / 2;
  RI := Max(0, R - AThickness);
  Path := TPathData.Create;
  try
    AddCircle(Path, ACenter, R, True);
    if RI > 0 then
      // Opposite direction for the hole.
      AddCircle(Path, ACenter, RI, False);
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    ACanvas.FillPath(Path, AOpacity);
  finally
    Path.Free;
  end;
end;

{ TCWSFMXRadioAnimation }

function TCWSFMXRadioAnimation.Update(const AState: TCWSFMXRadioVisualState; const AAnimate: Boolean): Boolean;
var
  Current: Single;
begin
  if Valid and (AState = State) then
    Exit(Running);
  Current := GlyphSize;
  if not Valid then
    Current := WinUIRadioButtonGlyphSize;
  State := AState;
  Valid := True;
  GlyphStart := NowMs;
  case AState of
    rbvPointerOver:
      begin
        GlyphTo := WinUIRadioButtonGlyphPointerOverSize;
        GlyphMs := WinUIControlNormalAnimationMs;
      end;
    rbvPressed:
      begin
        GlyphTo := WinUIRadioButtonGlyphPressedSize;
        GlyphMs := WinUIControlNormalAnimationMs;
        PressStart := NowMs;
      end;
    rbvDisabled:
      begin
        GlyphTo := WinUIRadioButtonGlyphPointerOverSize;
        GlyphMs := WinUIControlFastAnimationMs;
      end;
  else
    // The Normal state has no animation: the dot is back to 12 px at once.
    GlyphTo := WinUIRadioButtonGlyphSize;
    GlyphMs := 0;
  end;
  if AAnimate and (GlyphMs > 0) then
    GlyphFrom := Current
  else
  begin
    GlyphFrom := GlyphTo;
    GlyphMs := 0;
    PressStart := NowMs - WinUIControlFastAnimationMs;
  end;
  Result := Running;
end;

function TCWSFMXRadioAnimation.GlyphSize: Single;
var
  T: Single;
begin
  if GlyphMs <= 0 then
    Exit(GlyphTo);
  T := EnsureRange((NowMs - GlyphStart) / GlyphMs, 0, 1);
  Result := GlyphFrom + (GlyphTo - GlyphFrom) * CubicBezier(0, 0, 0, 1, T);
end;

function TCWSFMXRadioAnimation.PressedGlyphSize: Single;
var
  T: Single;
begin
  if State <> rbvPressed then
    Exit(0);
  T := EnsureRange((NowMs - PressStart) / WinUIControlFastAnimationMs, 0, 1);
  Result := WinUIRadioButtonPressedGlyphStart + (WinUIRadioButtonPressedGlyphSize -
    WinUIRadioButtonPressedGlyphStart) * CubicBezier(0, 0, 0, 1, T);
end;

function TCWSFMXRadioAnimation.Running: Boolean;
begin
  Result := ((GlyphMs > 0) and (NowMs - GlyphStart < GlyphMs)) or
    ((State = rbvPressed) and (NowMs - PressStart < WinUIControlFastAnimationMs));
end;

{ Painting }

procedure PaintWinUIRadio(const ACanvas: TCanvas; const ATopLeft: TPointF; const ARight: Single;
  const AText: string; const AChecked: Boolean; const AState: TCWSFMXRadioVisualState;
  const AGlyphSize, APressedGlyphSize: Single; const APalette: TCWSFMXPalette;
  const ATextColor: TAlphaColor; const AOpacity: Single);
var
  C: TPointF;
  Fill, Stroke, GlyphFill: TAlphaColor;
  Path: TPathData;
  R, RI: Single;
  P0, P1: TGradientPoint;
  TextR: TRectF;
begin
  // The circle is centered in the 20 px column of the 32 px row.
  C := TPointF.Create(ATopLeft.X + WinUIRadioButtonSize / 2, ATopLeft.Y + WinUIRadioButtonHeight / 2);
  if not AChecked then
  begin
    case AState of
      rbvPointerOver:
        begin
          Fill := APalette.ControlAltFillTertiary;
          Stroke := APalette.ControlStrongStrokeDefault;
        end;
      rbvPressed:
        begin
          Fill := APalette.ControlAltFillQuarternary;
          Stroke := APalette.ControlStrongStrokeDisabled;
        end;
      rbvDisabled:
        begin
          Fill := APalette.ControlAltFillDisabled;
          Stroke := APalette.ControlStrongStrokeDisabled;
        end;
    else
      Fill := APalette.ControlAltFillSecondary;
      Stroke := APalette.ControlStrongStrokeDefault;
    end;
  end
  else
  begin
    // CheckOuterEllipse: fill and stroke in the same accent color.
    case AState of
      rbvPointerOver: Fill := APalette.AccentFillSecondary;
      rbvPressed: Fill := APalette.AccentFillTertiary;
      rbvDisabled: Fill := APalette.AccentFillDisabled;
    else
      Fill := APalette.AccentFillDefault;
    end;
    Stroke := Fill;
  end;
  if Fill = Stroke then
    // One shape: no seam between the fill and the stroke.
    FillCircle(ACanvas, C, WinUIRadioButtonSize, Fill, AOpacity)
  else
  begin
    // A XAML shape fills up to the middle of its stroke, then draws the stroke.
    FillCircle(ACanvas, C, WinUIRadioButtonSize - WinUIRadioButtonBorderWidth, Fill, AOpacity);
    FillRing(ACanvas, C, WinUIRadioButtonSize, WinUIRadioButtonBorderWidth, Stroke, AOpacity);
  end;

  GlyphFill := APalette.TextOnAccentFillPrimary;
  if AChecked then
  begin
    // CheckGlyph with its AccentControlElevationBorderBrush ring: OnAccent
    // Default, OnAccentSecondary over the bottom 3 px (ControlElevationBorder
    // when disabled: ControlStrokeSecondary at the top in the dark theme).
    // The fill reaches the middle of the ring, the ring is drawn over it.
    FillCircle(ACanvas, C, AGlyphSize - 1, GlyphFill, AOpacity);
    R := AGlyphSize / 2;
    RI := R - 1;
    Path := TPathData.Create;
    try
      AddCircle(Path, C, R, True);
      AddCircle(Path, C, RI, False);
      ACanvas.Fill.Kind := TBrushKind.Gradient;
      ACanvas.Fill.Gradient.Style := TGradientStyle.Linear;
      ACanvas.Fill.Gradient.StartPosition.Point := TPointF.Create(0, 0);
      ACanvas.Fill.Gradient.StopPosition.Point := TPointF.Create(0, 1);
      ACanvas.Fill.Gradient.Points.Clear;
      P0 := TGradientPoint(ACanvas.Fill.Gradient.Points.Add);
      P1 := TGradientPoint(ACanvas.Fill.Gradient.Points.Add);
      if AState = rbvDisabled then
      begin
        P0.IntColor := APalette.ControlStrokeSecondary;
        P1.IntColor := APalette.ControlStrokeDefault;
        if APalette.IsDark then
        begin
          P0.Offset := 0;
          P1.Offset := Min(1, WinUIRadioButtonElevationHeight / Max(1, AGlyphSize));
        end
        else
        begin
          P0.IntColor := APalette.ControlStrokeDefault;
          P1.IntColor := APalette.ControlStrokeSecondary;
          P0.Offset := Max(0, 1 - WinUIRadioButtonElevationHeight / Max(1, AGlyphSize));
          P1.Offset := 1;
        end;
      end
      else
      begin
        P0.IntColor := APalette.ControlStrokeOnAccentDefault;
        P0.Offset := Max(0, 1 - WinUIRadioButtonElevationHeight / Max(1, AGlyphSize));
        P1.IntColor := APalette.ControlStrokeOnAccentSecondary;
        P1.Offset := 1;
      end;
      ACanvas.FillPath(Path, AOpacity);
      ACanvas.Fill.Kind := TBrushKind.Solid;
    finally
      Path.Free;
    end;
  end
  else if APressedGlyphSize > 0 then
    // PressedCheckGlyph: a dot growing from 4 to 10 px.
    FillCircle(ACanvas, C, APressedGlyphSize, GlyphFill, AOpacity);

  if AText <> '' then
  begin
    TextR := TRectF.Create(ATopLeft.X + WinUIRadioButtonSize + WinUIRadioButtonPaddingLeft,
      ATopLeft.Y + WinUIRadioButtonPaddingTop, ARight,
      ATopLeft.Y + WinUIRadioButtonPaddingTop + WinUIRadioButtonTextHeight);
    DrawWinUIText(ACanvas, TextR, AText, WinUITextFontFamily, WinUIRadioButtonFontSize,
      TFontWeight.Regular, ATextColor, AOpacity, TTextAlign.Leading, TTextAlign.Center);
  end;
end;

procedure PaintWinUIRadioFocus(const ACanvas: TCanvas; const ARect: TRectF;
  const APalette: TCWSFMXPalette; const AOpacity: Single);
var
  R: TRectF;
begin
  R := ARect;
  R.Inflate(WinUIRadioButtonFocusMarginX, WinUIRadioButtonFocusMarginY);
  DrawRoundRectBorder(ACanvas, R, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius +
    WinUIRadioButtonFocusMarginY), TRectF.Create(WinUIFocusStrokeOuterThickness,
    WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness),
    TAlphaColors.Null, APalette.FocusStrokeOuter, AOpacity);
  R.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
  DrawRoundRectBorder(ACanvas, R, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius +
    WinUIRadioButtonFocusMarginY - WinUIFocusStrokeOuterThickness),
    TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
    WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness), TAlphaColors.Null,
    APalette.FocusStrokeInner, AOpacity);
end;

function AccentPalette(const AControl: TFmxObject; const AAccent: TAlphaColor): TCWSFMXPalette;
begin
  Result := FindPalette(AControl);
  if TAlphaColorRec(AAccent).A > 0 then
    Result := TCWSFMXPalette.ForMode(Result.IsDark, TCWSFMXAccentColors.FromColor(AAccent));
end;

function CreateAnimationTimer(const AHost: TComponent; const AOnTimer: TNotifyEvent): TCWSFMXAnimationTimer;
begin
  Result := TCWSFMXAnimationTimer.Create(AHost);
  Result.Enabled := False;
  Result.OnTimer := AOnTimer;
end;

{ TCWSFMXRadioButton }

constructor TCWSFMXRadioButton.Create(AOwner: TComponent);
begin
  inherited;
  FAutoSize := True;
  FAnimations := True;
  FTextWidth := -1;
  FAccentColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  DisabledOpacity := 1;
  SetSize(WinUIRadioButtonMinWidth, WinUIRadioButtonHeight);
end;

destructor TCWSFMXRadioButton.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TCWSFMXRadioButton.Loaded;
begin
  inherited;
  if FAutoSize then
    AdjustSize;
end;

procedure TCWSFMXRadioButton.SetName(const NewName: TComponentName);
var
  Old: string;
begin
  Old := Name;
  inherited;
  if (csDesigning in ComponentState) and (FText = Old) and (FText <> Name) then
    Text := Name;
end;

procedure TCWSFMXRadioButton.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    FTextWidth := -1;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButton.SetChecked(const Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked := Value;
    if FChecked and not (csLoading in ComponentState) then
      UncheckGroup;
    Repaint;
    if not (csLoading in ComponentState) then
      DoChange;
  end;
end;

procedure TCWSFMXRadioButton.SetGroupName(const Value: string);
begin
  if FGroupName <> Value then
  begin
    FGroupName := Value;
    if FChecked and not (csLoading in ComponentState) then
      UncheckGroup;
  end;
end;

procedure TCWSFMXRadioButton.UncheckGroup;

  procedure Visit(const AObject: TFmxObject);
  var
    I: Integer;
    O: TFmxObject;
  begin
    for I := 0 to AObject.ChildrenCount - 1 do
    begin
      O := AObject.Children[I];
      if (O <> Self) and (O is TCWSFMXRadioButton) and
        SameText(TCWSFMXRadioButton(O).FGroupName, FGroupName) then
        TCWSFMXRadioButton(O).Checked := False;
      Visit(O);
    end;
  end;

var
  I: Integer;
  O: TFmxObject;
begin
  if FGroupName = '' then
  begin
    // The buttons with no group name of the same parent.
    if Parent = nil then
      Exit;
    for I := 0 to Parent.ChildrenCount - 1 do
    begin
      O := Parent.Children[I];
      if (O <> Self) and (O is TCWSFMXRadioButton) and (TCWSFMXRadioButton(O).FGroupName = '') then
        TCWSFMXRadioButton(O).Checked := False;
    end;
  end
  else if Root <> nil then
    Visit(Root.GetObject)
  else if Parent <> nil then
    Visit(Parent);
end;

procedure TCWSFMXRadioButton.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    if FAutoSize then
      AdjustSize;
  end;
end;

procedure TCWSFMXRadioButton.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    FPaletteValid := False;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButton.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    Repaint;
  end;
end;

function TCWSFMXRadioButton.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := AccentPalette(Self, FAccentColor);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXRadioButton.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXRadioButton.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXRadioButton.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXRadioButton.TextWidth: Single;
begin
  if FTextWidth < 0 then
    FTextWidth := MeasureWinUIText(FText, WinUITextFontFamily, WinUIRadioButtonFontSize,
      TFontWeight.Regular);
  Result := FTextWidth;
end;

function TCWSFMXRadioButton.DesiredSize: TSizeF;
begin
  Result.Width := WinUIRadioButtonSize + WinUIRadioButtonPaddingLeft + Ceil(TextWidth);
  Result.Width := Max(Result.Width, WinUIRadioButtonMinWidth);
  Result.Height := WinUIRadioButtonHeight;
end;

procedure TCWSFMXRadioButton.AdjustSize;
var
  S: TSizeF;
begin
  S := DesiredSize;
  case Align of
    TAlignLayout.None, TAlignLayout.Center, TAlignLayout.Scale, TAlignLayout.Fit:
      SetSize(S.Width, S.Height);
    TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop, TAlignLayout.MostBottom,
    TAlignLayout.HorzCenter:
      Height := S.Height;
    TAlignLayout.Left, TAlignLayout.Right, TAlignLayout.MostLeft, TAlignLayout.MostRight,
    TAlignLayout.VertCenter:
      Width := S.Width;
  end;
end;

function TCWSFMXRadioButton.VisualState: TCWSFMXRadioVisualState;
begin
  if not AbsoluteEnabled then
    Result := rbvDisabled
  else if (FDown and IsMouseOver) or FKeyDown then
    Result := rbvPressed
  else if IsMouseOver or FDown then
    Result := rbvPointerOver
  else
    Result := rbvNormal;
end;

function TCWSFMXRadioButton.DoGetUpdateRect: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIRadioButtonFocusMarginX + 1, WinUIRadioButtonFocusMarginY + 1);
end;

procedure TCWSFMXRadioButton.TimerTick(Sender: TObject);
begin
  if not FAnim.Running then
    FTimer.Enabled := False;
  Repaint;
end;

procedure TCWSFMXRadioButton.Paint;
var
  St: TCWSFMXRadioVisualState;
  Top: Single;
begin
  St := VisualState;
  if FAnim.Update(St, FAnimations and not (csDesigning in ComponentState)) then
  begin
    if FTimer = nil then
      FTimer := CreateAnimationTimer(Self, TimerTick);
    FTimer.Enabled := True;
  end;
  // The 32 px row is vertically centered in the control (VerticalAlignment Center).
  Top := Round((Height - WinUIRadioButtonHeight) / 2);
  PaintWinUIRadio(Canvas, TPointF.Create(0, Top), Width, FText, FChecked, St, FAnim.GlyphSize,
    FAnim.PressedGlyphSize, Palette, RadioTextColor(Palette, St, FTextColor), AbsoluteOpacity);
  if IsFocused and FFocusVisual then
    PaintWinUIRadioFocus(Canvas, LocalRect, Palette, AbsoluteOpacity);
end;

procedure TCWSFMXRadioButton.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSFMXRadioButton.Click;
begin
  Checked := True;
  inherited;
end;

procedure TCWSFMXRadioButton.DblClick;
begin
  inherited;
  // FMX sends DblClick instead of Click for a second fast click.
  Click;
end;

procedure TCWSFMXRadioButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  // The release of a double click never came: see TCWSFMXButton.MouseDown.
  if DoubleClick then
    inherited MouseUp(Button, Shift, X, Y);
  FPointerFocus := True;
  FFocusVisual := False;
  if Button = TMouseButton.mbLeft then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  Repaint;
end;

procedure TCWSFMXRadioButton.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FDown then
    Repaint;
end;

procedure TCWSFMXRadioButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FDown := False;
  Repaint;
  inherited;
end;

procedure TCWSFMXRadioButton.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if ((Key = vkSpace) or (KeyChar = ' ')) and not FKeyDown then
  begin
    FKeyDown := True;
    FFocusVisual := True;
    Repaint;
    Key := 0;
    KeyChar := #0;
  end;
end;

procedure TCWSFMXRadioButton.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if ((Key = vkSpace) or (KeyChar = ' ')) and FKeyDown then
  begin
    FKeyDown := False;
    KeyChar := #0;
    Repaint;
    Key := 0;
    Click;
  end;
end;

procedure TCWSFMXRadioButton.DoMouseEnter;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXRadioButton.DoMouseLeave;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXRadioButton.DoEnter;
begin
  inherited;
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXRadioButton.DoExit;
begin
  inherited;
  FFocusVisual := False;
  FKeyDown := False;
  Repaint;
end;

procedure TCWSFMXRadioButton.DoDeactivate;
begin
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXRadioButton.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButton.EnabledChanged;
begin
  inherited;
  FDown := False;
  FKeyDown := False;
  Repaint;
end;

{ TCWSFMXRadioButtons }

constructor TCWSFMXRadioButtons.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TStringList.Create;
  TStringList(FItems).OnChange := ItemsChanged;
  FItemIndex := -1;
  FFocusIndex := -1;
  FHotIndex := -1;
  FDownIndex := -1;
  FMaxColumns := 1;
  FAutoSize := True;
  FAnimations := True;
  FAccentColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  DisabledOpacity := 1;
  SetSize(WinUIRadioButtonMinWidth, WinUIRadioButtonHeight);
end;

destructor TCWSFMXRadioButtons.Destroy;
begin
  FTimer.Free;
  FItems.Free;
  inherited;
end;

procedure TCWSFMXRadioButtons.Loaded;
begin
  inherited;
  if FItemIndex >= FItems.Count then
    FItemIndex := -1;
  SetLength(FAnims, FItems.Count);
  if FAutoSize then
    AdjustSize;
end;

procedure TCWSFMXRadioButtons.ItemsChanged(Sender: TObject);
begin
  SetLength(FAnims, FItems.Count);
  if not (csLoading in ComponentState) then
  begin
    if FItemIndex >= FItems.Count then
    begin
      FItemIndex := -1;
      DoChange;
    end;
    if FFocusIndex >= FItems.Count then
      FFocusIndex := -1;
    if FAutoSize then
      AdjustSize;
  end;
  Repaint;
end;

procedure TCWSFMXRadioButtons.SetHeader(const Value: string);
begin
  if FHeader <> Value then
  begin
    FHeader := Value;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButtons.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

procedure TCWSFMXRadioButtons.SetItemIndex(const Value: Integer);
var
  V: Integer;
begin
  // Streamed before the items: kept as it is until Loaded.
  if csLoading in ComponentState then
  begin
    FItemIndex := Value;
    Exit;
  end;
  V := Value;
  if (V < -1) or (V >= FItems.Count) then
    V := -1;
  if FItemIndex <> V then
  begin
    FItemIndex := V;
    Repaint;
    DoChange;
  end;
end;

procedure TCWSFMXRadioButtons.SetMaxColumns(const Value: Integer);
begin
  if (FMaxColumns <> Value) and (Value >= 1) then
  begin
    FMaxColumns := Value;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButtons.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    if FAutoSize then
      AdjustSize;
  end;
end;

procedure TCWSFMXRadioButtons.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    FPaletteValid := False;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButtons.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    Repaint;
  end;
end;

function TCWSFMXRadioButtons.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := AccentPalette(Self, FAccentColor);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXRadioButtons.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXRadioButtons.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXRadioButtons.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXRadioButtons.HeaderHeight: Single;
begin
  if FHeader = '' then
    Result := 0
  else
    Result := WinUITypeBodyLineHeight + WinUIRadioButtonsHeaderGap;
end;

function TCWSFMXRadioButtons.ColumnCount: Integer;
begin
  Result := Max(1, Min(FMaxColumns, FItems.Count));
end;

function TCWSFMXRadioButtons.RowCount: Integer;
begin
  if FItems.Count = 0 then
    Result := 0
  else
    Result := (FItems.Count + ColumnCount - 1) div ColumnCount;
end;

function TCWSFMXRadioButtons.ColumnWidth: Single;
var
  I: Integer;
begin
  // ColumnMajorUniformToLargestGridLayout: every column as wide as the widest
  // item (each a RadioButton with MinWidth 120).
  Result := WinUIRadioButtonMinWidth;
  for I := 0 to FItems.Count - 1 do
    Result := Max(Result, WinUIRadioButtonSize + WinUIRadioButtonPaddingLeft +
      MeasureWinUIText(FItems[I], WinUITextFontFamily, WinUIRadioButtonFontSize, TFontWeight.Regular));
end;

function TCWSFMXRadioButtons.ItemRect(const AIndex: Integer): TRectF;
var
  Rows, Col, Row: Integer;
  CW: Single;
begin
  Rows := Max(1, RowCount);
  Col := AIndex div Rows;
  Row := AIndex mod Rows;
  CW := ColumnWidth;
  Result.Left := Col * (CW + WinUIRadioButtonsColumnSpacing);
  Result.Top := HeaderHeight + Row * (WinUIRadioButtonHeight + WinUIRadioButtonsRowSpacing);
  Result.Right := Result.Left + CW;
  Result.Bottom := Result.Top + WinUIRadioButtonHeight;
end;

function TCWSFMXRadioButtons.ItemAt(const X, Y: Single): Integer;
var
  I: Integer;
begin
  for I := 0 to FItems.Count - 1 do
    if ItemRect(I).Contains(TPointF.Create(X, Y)) then
      Exit(I);
  Result := -1;
end;

function TCWSFMXRadioButtons.DesiredSize: TSizeF;
var
  Rows, Cols: Integer;
begin
  Rows := RowCount;
  Cols := ColumnCount;
  Result.Width := Ceil(Cols * ColumnWidth + (Cols - 1) * WinUIRadioButtonsColumnSpacing);
  if FHeader <> '' then
    Result.Width := Max(Result.Width, Ceil(MeasureWinUIText(FHeader, WinUITextFontFamily,
      WinUIControlFontSize, TFontWeight.Regular)));
  if Rows = 0 then
    Result.Height := Max(HeaderHeight - WinUIRadioButtonsHeaderGap, 0)
  else
    Result.Height := HeaderHeight + Rows * WinUIRadioButtonHeight + (Rows - 1) * WinUIRadioButtonsRowSpacing;
end;

procedure TCWSFMXRadioButtons.AdjustSize;
var
  S: TSizeF;
begin
  S := DesiredSize;
  case Align of
    TAlignLayout.None, TAlignLayout.Center, TAlignLayout.Scale, TAlignLayout.Fit:
      SetSize(S.Width, S.Height);
    TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop, TAlignLayout.MostBottom,
    TAlignLayout.HorzCenter:
      Height := S.Height;
    TAlignLayout.Left, TAlignLayout.Right, TAlignLayout.MostLeft, TAlignLayout.MostRight,
    TAlignLayout.VertCenter:
      Width := S.Width;
  end;
end;

function TCWSFMXRadioButtons.ItemState(const AIndex: Integer): TCWSFMXRadioVisualState;
begin
  if not AbsoluteEnabled then
    Result := rbvDisabled
  else if ((FDownIndex = AIndex) and (FHotIndex = AIndex)) or (FKeyDown and (FFocusIndex = AIndex)) then
    Result := rbvPressed
  else if (FHotIndex = AIndex) or (FDownIndex = AIndex) then
    Result := rbvPointerOver
  else
    Result := rbvNormal;
end;

function TCWSFMXRadioButtons.DoGetUpdateRect: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIRadioButtonFocusMarginX + 1, WinUIRadioButtonFocusMarginY + 1);
end;

procedure TCWSFMXRadioButtons.TimerTick(Sender: TObject);
var
  I: Integer;
  Any: Boolean;
begin
  Any := False;
  for I := 0 to High(FAnims) do
    Any := Any or FAnims[I].Running;
  if not Any then
    FTimer.Enabled := False;
  Repaint;
end;

procedure TCWSFMXRadioButtons.Paint;
var
  Pal: TCWSFMXPalette;
  I: Integer;
  St: TCWSFMXRadioVisualState;
  R: TRectF;
  Animate, Running: Boolean;
  HeaderColor: TAlphaColor;
begin
  Pal := Palette;
  if Length(FAnims) <> FItems.Count then
    SetLength(FAnims, FItems.Count);
  if FHeader <> '' then
  begin
    if not AbsoluteEnabled then
      HeaderColor := Pal.TextFillDisabled
    else if TAlphaColorRec(FTextColor).A > 0 then
      HeaderColor := FTextColor
    else
      HeaderColor := Pal.TextFillPrimary;
    DrawWinUIText(Canvas, TRectF.Create(0, 0, Width, WinUITypeBodyLineHeight), FHeader,
      WinUITextFontFamily, WinUIControlFontSize, TFontWeight.Regular, HeaderColor, AbsoluteOpacity,
      TTextAlign.Leading, TTextAlign.Center);
  end;
  Animate := FAnimations and not (csDesigning in ComponentState);
  Running := False;
  for I := 0 to FItems.Count - 1 do
  begin
    St := ItemState(I);
    Running := FAnims[I].Update(St, Animate) or Running;
    R := ItemRect(I);
    PaintWinUIRadio(Canvas, R.TopLeft, R.Right, FItems[I], I = FItemIndex, St, FAnims[I].GlyphSize,
      FAnims[I].PressedGlyphSize, Pal, RadioTextColor(Pal, St, FTextColor), AbsoluteOpacity);
  end;
  if Running then
  begin
    if FTimer = nil then
      FTimer := CreateAnimationTimer(Self, TimerTick);
    FTimer.Enabled := True;
  end;
  if IsFocused and FFocusVisual and (FFocusIndex >= 0) and (FFocusIndex < FItems.Count) then
    PaintWinUIRadioFocus(Canvas, ItemRect(FFocusIndex), Pal, AbsoluteOpacity);
end;

procedure TCWSFMXRadioButtons.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSFMXRadioButtons.FocusItem(const AIndex: Integer; const ASelect: Boolean);
begin
  if (AIndex < 0) or (AIndex >= FItems.Count) then
    Exit;
  FFocusIndex := AIndex;
  FFocusVisual := True;
  if ASelect then
    ItemIndex := AIndex;
  Repaint;
end;

procedure TCWSFMXRadioButtons.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FPointerFocus := True;
  FFocusVisual := False;
  if Button = TMouseButton.mbLeft then
  begin
    FDownIndex := ItemAt(X, Y);
    FHotIndex := FDownIndex;
  end;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  Repaint;
end;

procedure TCWSFMXRadioButtons.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Hot: Integer;
begin
  inherited;
  Hot := ItemAt(X, Y);
  if Hot <> FHotIndex then
  begin
    FHotIndex := Hot;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButtons.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Down: Integer;
begin
  Down := FDownIndex;
  FDownIndex := -1;
  inherited;
  if (Button = TMouseButton.mbLeft) and (Down >= 0) and (ItemAt(X, Y) = Down) then
  begin
    FFocusIndex := Down;
    ItemIndex := Down;
  end;
  Repaint;
end;

procedure TCWSFMXRadioButtons.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Target, Rows: Integer;
  Select: Boolean;
begin
  inherited;
  if FItems.Count = 0 then
    Exit;
  if FFocusIndex < 0 then
    FFocusIndex := Max(0, FItemIndex);
  // Ctrl held: the focus moves without the selection (RadioButtons.cpp).
  Select := not (ssCtrl in Shift);
  Rows := Max(1, RowCount);
  Target := -2;
  if Key = vkDown then
    Target := FFocusIndex + 1
  else if Key = vkUp then
    Target := FFocusIndex - 1
  else if Key = vkRight then
    Target := FFocusIndex + Rows
  else if Key = vkLeft then
    Target := FFocusIndex - Rows
  else if ((Key = vkSpace) or (KeyChar = ' ')) and not FKeyDown then
  begin
    FKeyDown := True;
    FFocusVisual := True;
    Repaint;
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if Target = -2 then
    Exit;
  // No wrapping: at an edge the key is handled and the focus stays.
  if (Target >= 0) and (Target < FItems.Count) then
    FocusItem(Target, Select)
  else
  begin
    FFocusVisual := True;
    Repaint;
  end;
  Key := 0;
end;

procedure TCWSFMXRadioButtons.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if ((Key = vkSpace) or (KeyChar = ' ')) and FKeyDown then
  begin
    FKeyDown := False;
    KeyChar := #0;
    Key := 0;
    if FFocusIndex >= 0 then
      ItemIndex := FFocusIndex;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButtons.DoMouseLeave;
begin
  inherited;
  FHotIndex := -1;
  Repaint;
end;

procedure TCWSFMXRadioButtons.DoEnter;
begin
  inherited;
  // Focus coming in lands on the selected item, or on the first one.
  if FItemIndex >= 0 then
    FFocusIndex := FItemIndex
  else if FItems.Count > 0 then
    FFocusIndex := 0;
  FFocusVisual := not (FPointerFocus or (FDownIndex >= 0)) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXRadioButtons.DoExit;
begin
  inherited;
  FFocusVisual := False;
  FKeyDown := False;
  Repaint;
end;

procedure TCWSFMXRadioButtons.DoDeactivate;
begin
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXRadioButtons.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXRadioButtons.EnabledChanged;
begin
  inherited;
  FDownIndex := -1;
  FKeyDown := False;
  Repaint;
end;

end.
