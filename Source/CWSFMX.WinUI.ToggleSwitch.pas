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

unit CWSFMX.WinUI.ToggleSwitch;

{ TCWSFMXToggleSwitch - WinUI 3 ToggleSwitch for FMX (no styles, no Skia).

  Follows DefaultToggleSwitchStyle of microsoft-ui-xaml (controls/dev/
  CommonStyles/ToggleSwitch_themeresources.xaml): a 40 x 20 track with a
  10 px radius and a 1 px stroke, a 12 px knob that grows to 14 px under the
  pointer and stretches to 17 x 14 while pressed, 10 px above and below the
  track, 12 px between the track and the On / Off text, the header above it
  with a 4 px gap, and MinWidth 154.

  At 100 % scale the track is rasterized from the coverage of its capsule,
  measured on WinUI Gallery, where both states in both themes match the straight
  middle to 3 levels out of 255 and the rounded ends to 12. The
  CircleElevationBorderBrush ring of the switched-on knob is not drawn: it shows
  up in no pixel on Gallery, in either theme.

  Colors come from the palette of the TCWSFMXFormWinUI form (or the system
  theme on other forms):

  - Off: ControlAltFillSecondary / Tertiary (pointer over) / Quarternary
    (pressed) / Disabled inside ControlStrongStrokeDefault (disabled:
    ControlStrongStrokeDisabled), the knob in TextFillSecondary.
  - On: AccentFillDefault / Secondary / Tertiary / Disabled with no stroke,
    the knob in TextOnAccentFillPrimary.
  - Header and content text: TextFillPrimary, disabled TextFillDisabled.

  USAGE

  Drop the switch from the CWStudio_Buttons palette page on a form (best a
  TCWSFMXFormWinUI, so it follows the theme of the form), set Text and write
  the OnChange handler. In code:

    Sw := TCWSFMXToggleSwitch.Create(Self);
    Sw.Parent := Self;
    Sw.Text := 'Wi-Fi';          // the header above the switch
    Sw.OnText := 'On';           // the text beside it, '' hides it
    Sw.OffText := 'Off';
    Sw.IsOn := True;
    Sw.OnChange := SwitchChange;

  The knob can be dragged like in WinUI: press it, move left or right, and the
  switch takes the side the knob was let go on. Space toggles it.

  Colors. AccentColor gives this switch an accent of its own, TextColor the
  color of the header and the content text; both are Null by default, which
  means the WinUI token of the palette. The disabled state always keeps the
  WinUI tokens. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator;

const
  // ToggleSwitch_themeresources.xaml
  WinUIToggleSwitchTrackWidth = 40;
  WinUIToggleSwitchTrackHeight = 20;
  WinUIToggleSwitchTrackRadius = 10;
  WinUIToggleSwitchBorderWidth = 1;        // ToggleSwitchOuterBorderStrokeThickness
  WinUIToggleSwitchKnobSize = 12;          // SwitchKnobOff / SwitchKnobOn
  WinUIToggleSwitchKnobHoverSize = 14;     // PointerOver
  WinUIToggleSwitchKnobPressedWidth = 17;  // Pressed
  WinUIToggleSwitchKnobPressedHeight = 14;
  { The knob lives in a 20 x 20 box at the left of the track and the box moves
    by 20 px when the switch goes on; the pressed knob is aligned to the near
    edge of that box with a 3 px margin, so it stretches towards the middle. }
  WinUIToggleSwitchKnobBoxSize = 20;
  WinUIToggleSwitchKnobTravel = 20;
  WinUIToggleSwitchKnobPressedMargin = 3;
  WinUIToggleSwitchPreContentMargin = 10;  // ToggleSwitchPreContentMargin
  WinUIToggleSwitchPostContentMargin = 10; // ToggleSwitchPostContentMargin
  WinUIToggleSwitchContentGap = 12;        // the 12 px column between them
  WinUIToggleSwitchHeaderGap = 4;          // ToggleSwitchTopHeaderMargin 0,0,0,4
  WinUIToggleSwitchMinWidth = 154;         // ToggleSwitchThemeMinWidth
  WinUIToggleSwitchFontSize = WinUIControlFontSize;
  WinUIToggleSwitchTextHeight = WinUITypeBodyLineHeight;
  WinUIToggleSwitchFocusMarginX = 7;       // FocusVisualMargin -7,-3,-7,-3
  WinUIToggleSwitchFocusMarginY = 3;
  WinUIToggleSwitchAreaMarginY = 5;        // SwitchAreaGrid Margin 0,5
  WinUIToggleSwitchCompactHeight = 36;     // RightAlignedCompactToggleSwitchStyle Height
  { The knob slides with a RepositionThemeAnimation, the colors and the knob
    size change over ControlFasterAnimationDuration. }
  WinUIToggleSwitchSlideMs = WinUIControlNormalAnimationMs;
  WinUIToggleSwitchStateMs = WinUIControlFasterAnimationMs;

type
  /// <summary>Coverage of the left half of the track, [row, column].</summary>
  TCWSFMXToggleSwitchCap = array[0..WinUIToggleSwitchTrackHeight - 1,
    0..WinUIToggleSwitchTrackWidth div 4 - 1] of Single;

const
  { Coverage of the left half of the 40 x 20 track (the right half mirrors
    it), measured on WinUI Gallery at 100 %: the switched-on track (accent,
    no stroke) gives the outer coverage, the switched-off one the area inside
    the 1 px stroke. [row, column from the left edge]. }
  WinUIToggleSwitchCapOuter: TCWSFMXToggleSwitchCap = (
    (0, 0, 0, 0, 0, 0.013, 0.314, 0.641, 0.874, 0.955),
    (0, 0, 0, 0, 0.265, 0.664, 1, 1, 1, 1),
    (0, 0, 0.013, 0.453, 0.969, 1, 1, 1, 1, 1),
    (0, 0, 0.462, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.265, 0.861, 1, 1, 1, 1, 1, 1, 1),
    (0.063, 0.664, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.314, 1, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.61, 1, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.83, 1, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.919, 1, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.919, 1, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.83, 1, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.614, 1, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.327, 1, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.085, 0.682, 1, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.274, 0.87, 1, 1, 1, 1, 1, 1, 1),
    (0, 0, 0.466, 1, 1, 1, 1, 1, 1, 1),
    (0, 0, 0.063, 0.471, 0.879, 1, 1, 1, 1, 1),
    (0, 0, 0, 0, 0.283, 0.691, 1, 1, 1, 1),
    (0, 0, 0, 0, 0, 0.013, 0.359, 0.655, 0.874, 0.955));
  WinUIToggleSwitchCapInner: TCWSFMXToggleSwitchCap = (
    (0, 0, 0, 0, 0, 0.013, 0.056, 0.102, 0.063, 0.045),
    (0, 0, 0, 0, 0.178, 0.043, 0.153, 0.5, 0.774, 0.895),
    (0, 0, 0.013, 0.071, 0.042, 0.46, 1, 1, 1, 1),
    (0, 0, 0.088, 0.177, 0.766, 1, 1, 1, 1, 1),
    (0, 0.129, 0, 0.766, 1, 1, 1, 1, 1, 1),
    (0.061, 0, 0.532, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.266, 1, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.581, 1, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.839, 1, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.944, 1, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.944, 1, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.839, 1, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.573, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.013, 0.266, 1, 1, 1, 1, 1, 1, 1, 1),
    (0.083, 0, 0.532, 1, 1, 1, 1, 1, 1, 1),
    (0, 0.138, 0, 0.766, 1, 1, 1, 1, 1, 1),
    (0, 0, 0.092, 0.185, 0.766, 1, 1, 1, 1, 1),
    (0, 0, 0.061, 0.088, 0, 0.46, 1, 1, 1, 1),
    (0, 0, 0, 0, 0.195, 0.069, 0.153, 0.5, 0.774, 0.895),
    (0, 0, 0, 0, 0, 0.013, 0.1, 0.115, 0.063, 0.045));

type
  TCWSFMXToggleSwitchVisualState = (tsvNormal, tsvPointerOver, tsvPressed, tsvDisabled);

  /// <summary>WinUI 3 ToggleSwitch.</summary>
  TCWSFMXToggleSwitch = class(TControl, ICWSFMXPaletteClient)
  private
    FOnChange: TNotifyEvent;
    FText: string;
    FOnText: string;
    FOffText: string;
    FIsOn: Boolean;
    FAutoSize: Boolean;
    FAnimations: Boolean;
    { Color overrides (Null = the WinUI token of the palette). }
    FAccentColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FDown: Boolean;
    FKeyDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    // Focus visual kept while the form is inactive (DoDeactivate/DoActivate).
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FDragging: Boolean;
    FSuppressClick: Boolean;
    FTrack: TBitmap;      // pixel-exact track, 100 % scale
    FDragStartX: Single;
    FDragProgress: Single;
    FTextWidth: Single;     // < 0: not measured
    FContentWidth: Single;  // < 0: not measured
    FRightAlignedCompact: Boolean;
    { Animation: the knob position, its size and the colors of the state. }
    FProgressFrom: Single;
    FProgressTo: Single;
    FSlideStart: Double;
    FPressFrom: Single;
    FPressTo: Single;
    FHoverFrom: Single;
    FHoverTo: Single;
    FTrackFillFrom, FTrackFillTo: TAlphaColor;
    FTrackStrokeFrom, FTrackStrokeTo: TAlphaColor;
    FKnobFillFrom, FKnobFillTo: TAlphaColor;
    FStateStart: Double;
    FStateValid: Boolean;
    FTimer: TCWSFMXAnimationTimer;
    procedure SetText(const Value: string);
    procedure SetOnText(const Value: string);
    procedure SetOffText(const Value: string);
    procedure SetIsOn(const Value: Boolean);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetRightAlignedCompact(const Value: Boolean);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    function GetPalette: TCWSFMXPalette;
    procedure StateChanged(const AAnimate: Boolean = True);
    procedure StartTimer;
    procedure TimerTick(Sender: TObject);
    /// <summary>Eased progress of an animation started at AStart.</summary>
    function Eased(const AStart: Double; const ADurationMs: Integer): Single;
    /// <summary>Colors the current state paints with, without a transition.</summary>
    procedure StateColors(out ATrackFill, ATrackStroke, AKnobFill: TAlphaColor);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>Width of Text (the header) in the control font (cached).</summary>
    function TextWidth: Single;
    /// <summary>Width of the wider of OnText and OffText (cached).</summary>
    function ContentWidth: Single;
    /// <summary>Height of the header with its gap, 0 without a header.</summary>
    function HeaderHeight: Single;
    /// <summary>Track of the switch, 40 x 20.</summary>
    function TrackRect: TRectF;
    /// <summary>Knob of the switch for the current animation values.</summary>
    function KnobRect: TRectF;
    /// <summary>Knob position: 0 = off, 1 = on (follows the drag).</summary>
    function Progress: Single;
    /// <summary>Color of the header and the content text in AState.</summary>
    function TextColorOf(const AState: TCWSFMXToggleSwitchVisualState): TAlphaColor;
    /// <summary>Ring of the knob while the switch is on
    /// (CircleElevationBorderBrush); kept for reference, Gallery does not show
    /// it in a single pixel, so Paint leaves it out.</summary>
    procedure PaintKnobRing(const AKnob: TRectF; const AOpacity: Single);
    /// <summary>Draws the track with the pixels measured on WinUI Gallery
    /// (100 % scale, whole pixels).</summary>
    procedure PaintTrackPixels(const ATrack: TRectF; const AFill, AStroke: TAlphaColor);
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
    procedure Click; override;
    procedure DblClick; override;
    /// <summary>Turns the switch on or off.</summary>
    procedure Toggle;
    /// <summary>Size WinUI gives the switch for its header and content.</summary>
    function DesiredSize: TSizeF; virtual;
    /// <summary>Sets Width and Height to DesiredSize.</summary>
    procedure AdjustSize;
    /// <summary>Visual state used for painting.</summary>
    function VisualState: TCWSFMXToggleSwitchVisualState;
    /// <summary>Theme palette used for painting.</summary>
    property Palette: TCWSFMXPalette read GetPalette;
    /// <summary>True while the keyboard focus rectangle is shown.</summary>
    property FocusVisual: Boolean read FFocusVisual;
  published
    /// <summary>Header above the switch (Header of WinUI); empty hides it.</summary>
    property Text: string read FText write SetText;
    /// <summary>Text beside the switch while it is on (OnContent of WinUI);
    /// empty hides it.</summary>
    property OnText: string read FOnText write SetOnText;
    /// <summary>Text beside the switch while it is off (OffContent).</summary>
    property OffText: string read FOffText write SetOffText;
    /// <summary>State of the switch (IsOn of WinUI).</summary>
    property IsOn: Boolean read FIsOn write SetIsOn default False;
    /// <summary>Width and Height follow the header and the content (never
    /// under MinWidth 154).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>RightAlignedCompactToggleSwitchStyle of the Community Toolkit,
    /// the switch of a settings card: the On / Off text left of the switch
    /// (12 px gap), everything right aligned, 36 px high, no MinWidth and no
    /// header. A TCWSFMXSettingsCard turns it on for a switch dropped on it.</summary>
    property RightAlignedCompact: Boolean read FRightAlignedCompact write SetRightAlignedCompact
      default False;
    /// <summary>The knob slides and the colors change over time.</summary>
    property Animations: Boolean read FAnimations write FAnimations default True;
    /// <summary>Accent color of this switch only; Null (the default) takes the
    /// accent of the form. The switched-on track is painted with the WinUI
    /// shades generated from it.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor
      default TAlphaColors.Null;
    /// <summary>Color of the header and the content text; Null (the default)
    /// takes TextFillPrimary. The disabled state keeps the WinUI token.</summary>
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
    property RotationAngle;
    property RotationCenter;
    property Scale;
    property ShowHint;
    property Size;
    property TabOrder;
    property TabStop default True;
    property TouchTargetExpansion;
    property Visible;
    property Width;
    property OnClick;
    property OnDblClick;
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

implementation

uses
  System.SysUtils, System.Math, System.Math.Vectors, FMX.Utils, FMX.Forms;

function LerpColor(const A, B: TAlphaColor; const T: Single): TAlphaColor;
var
  CA, CB, R: TAlphaColorRec;
begin
  CA.Color := A;
  CB.Color := B;
  R.A := Round(CA.A + (CB.A - CA.A) * T);
  R.R := Round(CA.R + (CB.R - CA.R) * T);
  R.G := Round(CA.G + (CB.G - CA.G) * T);
  R.B := Round(CA.B + (CB.B - CA.B) * T);
  Result := R.Color;
end;

{ TCWSFMXToggleSwitch }

constructor TCWSFMXToggleSwitch.Create(AOwner: TComponent);
begin
  inherited;
  // A knob drag goes on outside the control and ends where the button is released.
  AutoCapture := True;
  FAutoSize := True;
  FAnimations := True;
  FOnText := 'On';
  FOffText := 'Off';
  FTextWidth := -1;
  FContentWidth := -1;
  FAccentColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  // Disabled colors come from the palette, not from FMX's DisabledOpacity.
  DisabledOpacity := 1;
  SetSize(WinUIToggleSwitchMinWidth, WinUIToggleSwitchPreContentMargin +
    WinUIToggleSwitchTrackHeight + WinUIToggleSwitchPostContentMargin);
end;

destructor TCWSFMXToggleSwitch.Destroy;
begin
  FTimer.Free;
  FTrack.Free;
  inherited;
end;

procedure TCWSFMXToggleSwitch.Loaded;
begin
  inherited;
  StateChanged(False);
  if FAutoSize then
    AdjustSize;
end;

procedure TCWSFMXToggleSwitch.SetName(const NewName: TComponentName);
var
  Old: string;
begin
  Old := Name;
  inherited;
  if (csDesigning in ComponentState) and (FText = Old) and (FText <> Name) then
    Text := Name;
end;

procedure TCWSFMXToggleSwitch.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    FTextWidth := -1;
    if FAutoSize then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXToggleSwitch.SetOnText(const Value: string);
begin
  if FOnText <> Value then
  begin
    FOnText := Value;
    FContentWidth := -1;
    if FAutoSize then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXToggleSwitch.SetOffText(const Value: string);
begin
  if FOffText <> Value then
  begin
    FOffText := Value;
    FContentWidth := -1;
    if FAutoSize then
      AdjustSize;
    Repaint;
  end;
end;

procedure TCWSFMXToggleSwitch.SetIsOn(const Value: Boolean);
begin
  if FIsOn <> Value then
  begin
    FIsOn := Value;
    StateChanged(FAnimations and not (csLoading in ComponentState));
    if not (csLoading in ComponentState) then
      DoChange;
  end;
end;

procedure TCWSFMXToggleSwitch.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    if FAutoSize then
      AdjustSize;
  end;
end;

procedure TCWSFMXToggleSwitch.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    FPaletteValid := False;
    StateChanged(False);
  end;
end;

procedure TCWSFMXToggleSwitch.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    Repaint;
  end;
end;

function TCWSFMXToggleSwitch.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    if TAlphaColorRec(FAccentColor).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark,
        TCWSFMXAccentColors.FromColor(FAccentColor));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXToggleSwitch.PaletteChanged;
begin
  FPaletteValid := False;
  StateChanged(False);
end;

procedure TCWSFMXToggleSwitch.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXToggleSwitch.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXToggleSwitch.TextWidth: Single;
begin
  if FTextWidth < 0 then
    FTextWidth := MeasureWinUIText(FText, WinUITextFontFamily, WinUIToggleSwitchFontSize,
      TFontWeight.Regular);
  Result := FTextWidth;
end;

function TCWSFMXToggleSwitch.ContentWidth: Single;
begin
  if FContentWidth < 0 then
    FContentWidth := Max(
      MeasureWinUIText(FOnText, WinUITextFontFamily, WinUIToggleSwitchFontSize, TFontWeight.Regular),
      MeasureWinUIText(FOffText, WinUITextFontFamily, WinUIToggleSwitchFontSize, TFontWeight.Regular));
  Result := FContentWidth;
end;

procedure TCWSFMXToggleSwitch.SetRightAlignedCompact(const Value: Boolean);
begin
  if FRightAlignedCompact <> Value then
  begin
    FRightAlignedCompact := Value;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
    Repaint;
  end;
end;

function TCWSFMXToggleSwitch.HeaderHeight: Single;
begin
  // The compact style has no header.
  if (FText = '') or FRightAlignedCompact then
    Result := 0
  else
    Result := WinUIToggleSwitchTextHeight + WinUIToggleSwitchHeaderGap;
end;

function TCWSFMXToggleSwitch.DesiredSize: TSizeF;
var
  W: Single;
begin
  W := WinUIToggleSwitchTrackWidth;
  if ContentWidth > 0 then
    W := W + WinUIToggleSwitchContentGap + Ceil(ContentWidth);
  if FRightAlignedCompact then
  begin
    // MinWidth 0, Height 36.
    Result.Width := W;
    Result.Height := WinUIToggleSwitchCompactHeight;
    Exit;
  end;
  W := Max(W, Ceil(TextWidth));
  Result.Width := Max(W, WinUIToggleSwitchMinWidth);
  Result.Height := HeaderHeight + WinUIToggleSwitchPreContentMargin +
    WinUIToggleSwitchTrackHeight + WinUIToggleSwitchPostContentMargin;
end;

procedure TCWSFMXToggleSwitch.AdjustSize;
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

function TCWSFMXToggleSwitch.VisualState: TCWSFMXToggleSwitchVisualState;
begin
  if not AbsoluteEnabled then
    Result := tsvDisabled
  else if (FDown and (IsMouseOver or FDragging)) or FKeyDown then
    Result := tsvPressed
  else if IsMouseOver or FDown then
    Result := tsvPointerOver
  else
    Result := tsvNormal;
end;

function TCWSFMXToggleSwitch.TrackRect: TRectF;
var
  Top: Single;
begin
  if FRightAlignedCompact then
  begin
    // Right aligned, vertically centered, on whole pixels.
    Top := Round((Height - WinUIToggleSwitchTrackHeight) / 2);
    Result := TRectF.Create(Round(Width) - WinUIToggleSwitchTrackWidth, Top, Round(Width),
      Top + WinUIToggleSwitchTrackHeight);
    Exit;
  end;
  Top := HeaderHeight + WinUIToggleSwitchPreContentMargin;
  Result := TRectF.Create(0, Top, WinUIToggleSwitchTrackWidth, Top + WinUIToggleSwitchTrackHeight);
end;

function TCWSFMXToggleSwitch.Eased(const AStart: Double; const ADurationMs: Integer): Single;
var
  T: Single;
begin
  // Int64, not UInt64: the difference of two tick counts in an unsigned
  // expression is computed in Single, where numbers of this size are 32 ms
  // apart, so an animation would stand still for half a second.
  T := (TCWSFMXAnimator.NowMs - AStart) / ADurationMs;
  if T >= 1 then
    Result := 1
  else
    // ControlFastOutSlowInKeySpline 0,0,0,1.
    Result := CubicBezier(0, 0, 0, 1, EnsureRange(T, 0, 1));
end;

function TCWSFMXToggleSwitch.Progress: Single;
begin
  if FDragging then
    Result := FDragProgress
  else if not FStateValid or not FAnimations then
    Result := FProgressTo
  else
    Result := FProgressFrom + (FProgressTo - FProgressFrom) * Eased(FSlideStart, WinUIToggleSwitchSlideMs);
end;

function TCWSFMXToggleSwitch.KnobRect: TRectF;
var
  P, Press, Hover, T, W, H, CX, CYMid, RestCX, PressCX: Single;
begin
  P := Progress;
  if FStateValid and FAnimations then
  begin
    T := Eased(FStateStart, WinUIToggleSwitchStateMs);
    Press := FPressFrom + (FPressTo - FPressFrom) * T;
    Hover := FHoverFrom + (FHoverTo - FHoverFrom) * T;
  end
  else
  begin
    Press := FPressTo;
    Hover := FHoverTo;
  end;
  // 12 px at rest, 14 px under the pointer, 17 x 14 while pressed.
  W := WinUIToggleSwitchKnobSize +
    (WinUIToggleSwitchKnobHoverSize - WinUIToggleSwitchKnobSize) * Hover +
    (WinUIToggleSwitchKnobPressedWidth - WinUIToggleSwitchKnobHoverSize) * Press;
  H := WinUIToggleSwitchKnobSize +
    (WinUIToggleSwitchKnobHoverSize - WinUIToggleSwitchKnobSize) * Max(Hover, Press);
  // Centre of the knob: in its 20 px box at rest, aligned to the near edge of
  // that box (3 px margin) while pressed, so it stretches towards the middle.
  RestCX := WinUIToggleSwitchKnobBoxSize / 2 + WinUIToggleSwitchKnobTravel * P;
  PressCX := WinUIToggleSwitchKnobPressedMargin + WinUIToggleSwitchKnobPressedWidth / 2 +
    (WinUIToggleSwitchTrackWidth - 2 * WinUIToggleSwitchKnobPressedMargin -
    WinUIToggleSwitchKnobPressedWidth) * P;
  CX := TrackRect.Left + RestCX + (PressCX - RestCX) * Press;
  CYMid := TrackRect.CenterPoint.Y;
  Result := TRectF.Create(CX - W / 2, CYMid - H / 2, CX + W / 2, CYMid + H / 2);
end;

procedure TCWSFMXToggleSwitch.StateColors(out ATrackFill, ATrackStroke, AKnobFill: TAlphaColor);
var
  Pal: TCWSFMXPalette;
  St: TCWSFMXToggleSwitchVisualState;
begin
  Pal := Palette;
  St := VisualState;
  if FIsOn then
  begin
    case St of
      tsvPointerOver: ATrackFill := Pal.AccentFillSecondary;
      tsvPressed: ATrackFill := Pal.AccentFillTertiary;
      tsvDisabled: ATrackFill := Pal.AccentFillDisabled;
    else
      ATrackFill := Pal.AccentFillDefault;
    end;
    // ToggleSwitchOnStrokeThickness is 0: the track has no border when on.
    ATrackStroke := ATrackFill;
    if St = tsvDisabled then
      AKnobFill := Pal.TextOnAccentFillDisabled
    else
      AKnobFill := Pal.TextOnAccentFillPrimary;
  end
  else
  begin
    case St of
      tsvPointerOver: ATrackFill := Pal.ControlAltFillTertiary;
      tsvPressed: ATrackFill := Pal.ControlAltFillQuarternary;
      tsvDisabled: ATrackFill := Pal.ControlAltFillDisabled;
    else
      ATrackFill := Pal.ControlAltFillSecondary;
    end;
    if St = tsvDisabled then
    begin
      ATrackStroke := Pal.ControlStrongStrokeDisabled;
      AKnobFill := Pal.TextFillDisabled;
    end
    else
    begin
      ATrackStroke := Pal.ControlStrongStrokeDefault;
      AKnobFill := Pal.TextFillSecondary;
    end;
  end;
end;

procedure TCWSFMXToggleSwitch.StateChanged(const AAnimate: Boolean);
var
  Fill, Stroke, Knob: TAlphaColor;
  St: TCWSFMXToggleSwitchVisualState;
  CurFill, CurStroke, CurKnob, T: Single;
  Press, Hover, P: Single;
begin
  StateColors(Fill, Stroke, Knob);
  St := VisualState;
  if St = tsvPressed then
    Press := 1
  else
    Press := 0;
  if St in [tsvPointerOver, tsvPressed] then
    Hover := 1
  else
    Hover := 0;
  if FIsOn then
    P := 1
  else
    P := 0;
  if not AAnimate or not FStateValid or (csDesigning in ComponentState) then
  begin
    FTrackFillFrom := Fill;
    FTrackStrokeFrom := Stroke;
    FKnobFillFrom := Knob;
    FPressFrom := Press;
    FHoverFrom := Hover;
    FProgressFrom := P;
  end
  else
  begin
    // Carry the values the control shows right now into the new transition.
    T := Eased(FStateStart, WinUIToggleSwitchStateMs);
    CurFill := T;
    CurStroke := T;
    CurKnob := T;
    FTrackFillFrom := LerpColor(FTrackFillFrom, FTrackFillTo, CurFill);
    FTrackStrokeFrom := LerpColor(FTrackStrokeFrom, FTrackStrokeTo, CurStroke);
    FKnobFillFrom := LerpColor(FKnobFillFrom, FKnobFillTo, CurKnob);
    FPressFrom := FPressFrom + (FPressTo - FPressFrom) * T;
    FHoverFrom := FHoverFrom + (FHoverTo - FHoverFrom) * T;
    FProgressFrom := Progress;
  end;
  FTrackFillTo := Fill;
  FTrackStrokeTo := Stroke;
  FKnobFillTo := Knob;
  FPressTo := Press;
  FHoverTo := Hover;
  if FProgressTo <> P then
    FSlideStart := TCWSFMXAnimator.NowMs;
  FProgressTo := P;
  FStateStart := TCWSFMXAnimator.NowMs;
  FStateValid := True;
  if AAnimate then
    StartTimer;
  Repaint;
end;

procedure TCWSFMXToggleSwitch.StartTimer;
begin
  if FTimer = nil then
  begin
    FTimer := TCWSFMXAnimationTimer.Create(Self);
    FTimer.OnTimer := TimerTick;
  end;
  FTimer.Enabled := True;
end;

procedure TCWSFMXToggleSwitch.TimerTick(Sender: TObject);
begin
  if (Eased(FStateStart, WinUIToggleSwitchStateMs) >= 1) and
    (Eased(FSlideStart, WinUIToggleSwitchSlideMs) >= 1) then
    FTimer.Enabled := False;
  Repaint;
end;

function TCWSFMXToggleSwitch.TextColorOf(const AState: TCWSFMXToggleSwitchVisualState): TAlphaColor;
begin
  if AState = tsvDisabled then
    Result := Palette.TextFillDisabled
  else if TAlphaColorRec(FTextColor).A > 0 then
    Result := FTextColor
  else
    Result := Palette.TextFillPrimary;
end;

function TCWSFMXToggleSwitch.DoGetUpdateRect: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIToggleSwitchFocusMarginX + 1, WinUIToggleSwitchFocusMarginY + 1);
end;


procedure TCWSFMXToggleSwitch.PaintTrackPixels(const ATrack: TRectF;
  const AFill, AStroke: TAlphaColor);
var
  X, Y, CX: Integer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  Fill, Ring, Edge, Px: TCWSFMXPremul;
  O, I: Single;
  HasRing: Boolean;
begin
  if FTrack = nil then
  begin
    FTrack := TBitmap.Create(WinUIToggleSwitchTrackWidth, WinUIToggleSwitchTrackHeight);
    FTrack.BitmapScale := 1;
  end;
  Fill := Premul(AFill);
  Ring := Premul(AStroke);
  HasRing := TAlphaColorRec(AStroke).A > 0;
  if not HasRing then
    Ring := Fill;
  if FTrack.Map(TMapAccess.Write, Data) then
  try
    for Y := 0 to WinUIToggleSwitchTrackHeight - 1 do
    begin
      Line := PAlphaColorArray(Data.GetScanline(Y));
      for X := 0 to WinUIToggleSwitchTrackWidth - 1 do
      begin
        // The two half-capsules at the ends; the middle is straight, with the
        // stroke on the first and the last row (column 9 of the table).
        if X < WinUIToggleSwitchTrackWidth div 4 then
          CX := X
        else if X >= WinUIToggleSwitchTrackWidth - WinUIToggleSwitchTrackWidth div 4 then
          CX := WinUIToggleSwitchTrackWidth - 1 - X
        else
          CX := -1;
        if CX < 0 then
        begin
          // Straight middle: the stroke is the first and the last row.
          O := 1;
          if (Y = 0) or (Y = WinUIToggleSwitchTrackHeight - 1) then
            I := 0
          else
            I := 1;
        end
        else
        begin
          O := WinUIToggleSwitchCapOuter[Y, CX];
          I := WinUIToggleSwitchCapInner[Y, CX];
        end;
        if not HasRing then
          I := O;
        // The stroke lies over the fill: the fill reaches under the 1 px stroke,
        // as in DrawPixelRoundRect.
        Edge.A := Ring.A + Fill.A * (1 - Ring.A);
        Edge.R := Ring.R + Fill.R * (1 - Ring.A);
        Edge.G := Ring.G + Fill.G * (1 - Ring.A);
        Edge.B := Ring.B + Fill.B * (1 - Ring.A);
        Px.A := Fill.A * I + Edge.A * (O - I);
        Px.R := Fill.R * I + Edge.R * (O - I);
        Px.G := Fill.G * I + Edge.G * (O - I);
        Px.B := Fill.B * I + Edge.B * (O - I);
        Line[X] := PremulToColor(Px);
      end;
    end;
  finally
    FTrack.Unmap(Data);
  end;
  Canvas.DrawBitmap(FTrack, TRectF.Create(0, 0, WinUIToggleSwitchTrackWidth,
    WinUIToggleSwitchTrackHeight), ATrack, AbsoluteOpacity, True);
end;
procedure TCWSFMXToggleSwitch.PaintKnobRing(const AKnob: TRectF; const AOpacity: Single);
var
  Path: TPathData;
  Inner: TRectF;
  Pal: TCWSFMXPalette;
begin
  if AOpacity <= 0 then
    Exit;
  Pal := Palette;
  Inner := AKnob;
  Inner.Inflate(-WinUIToggleSwitchBorderWidth, -WinUIToggleSwitchBorderWidth);
  if (Inner.Width <= 0) or (Inner.Height <= 0) then
    Exit;
  Path := TPathData.Create;
  try
    AddRoundRect(Path, AKnob, TCWSFMXCornerRadii.Uniform(AKnob.Height / 2).Fit(AKnob.Size), True);
    AddRoundRect(Path, Inner, TCWSFMXCornerRadii.Uniform(Inner.Height / 2).Fit(Inner.Size), False);
    // CircleElevationBorderBrush: ControlStrokeDefault to the middle,
    // ControlStrokeSecondary from 70 % down.
    Canvas.Fill.Kind := TBrushKind.Gradient;
    Canvas.Fill.Gradient.Style := TGradientStyle.Linear;
    Canvas.Fill.Gradient.StartPosition.Point := TPointF.Create(0, 0);
    Canvas.Fill.Gradient.StopPosition.Point := TPointF.Create(0, 1);
    Canvas.Fill.Gradient.Points.Clear;
    TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := Pal.ControlStrokeDefault;
    TGradientPoint(Canvas.Fill.Gradient.Points[0]).Offset := 0.5;
    TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := Pal.ControlStrokeSecondary;
    TGradientPoint(Canvas.Fill.Gradient.Points[1]).Offset := 0.7;
    Canvas.FillPath(Path, AOpacity);
    Canvas.Fill.Kind := TBrushKind.Solid;
  finally
    Path.Free;
  end;
end;

procedure TCWSFMXToggleSwitch.Paint;
var
  Pal: TCWSFMXPalette;
  St: TCWSFMXToggleSwitchVisualState;
  Fill, Stroke, Knob: TAlphaColor;
  T: Single;
  Track, KnobR, TextR, FocusR: TRectF;
  Content: string;
  ContentRight: Single;
begin
  Pal := Palette;
  St := VisualState;
  // A state change FMX did not report (EnabledChanged comes before
  // AbsoluteEnabled is updated): take the new colors at once.
  StateColors(Fill, Stroke, Knob);
  if FStateValid and ((Fill <> FTrackFillTo) or (Stroke <> FTrackStrokeTo) or (Knob <> FKnobFillTo)) then
  begin
    FTrackFillFrom := Fill;
    FTrackFillTo := Fill;
    FTrackStrokeFrom := Stroke;
    FTrackStrokeTo := Stroke;
    FKnobFillFrom := Knob;
    FKnobFillTo := Knob;
  end;
  if FStateValid and FAnimations then
  begin
    T := Eased(FStateStart, WinUIToggleSwitchStateMs);
    Fill := LerpColor(FTrackFillFrom, FTrackFillTo, T);
    Stroke := LerpColor(FTrackStrokeFrom, FTrackStrokeTo, T);
    Knob := LerpColor(FKnobFillFrom, FKnobFillTo, T);
  end;
  Track := TrackRect;

  if IsPixelAligned(Canvas, Size.Size) and (Abs(Track.Left - Round(Track.Left)) < 0.001) and
    (Abs(Track.Top - Round(Track.Top)) < 0.001) then
    PaintTrackPixels(Track, Fill, Stroke)
  else
    DrawRoundRectBorder(Canvas, Track, TCWSFMXCornerRadii.Uniform(WinUIToggleSwitchTrackRadius),
      TRectF.Create(WinUIToggleSwitchBorderWidth, WinUIToggleSwitchBorderWidth,
      WinUIToggleSwitchBorderWidth, WinUIToggleSwitchBorderWidth), Fill, Stroke, AbsoluteOpacity);

  KnobR := KnobRect;
  FillRoundRect(Canvas, KnobR, Min(KnobR.Width, KnobR.Height) / 2, Knob, AbsoluteOpacity);
  // WinUI gives the switched-on knob a CircleElevationBorderBrush ring, but on
  // WinUI Gallery it does not show up in a single pixel, so the knob is drawn
  // plain (see PaintKnobRing, kept for reference).

  // Header above the switch.
  if (FText <> '') and not FRightAlignedCompact then
    DrawWinUIText(Canvas, TRectF.Create(0, 0, Width, WinUIToggleSwitchTextHeight), FText,
      WinUITextFontFamily, WinUIToggleSwitchFontSize, TFontWeight.Regular, TextColorOf(St),
      AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);

  // On / Off text beside the switch, centred on the switch area.
  if FIsOn then
    Content := FOnText
  else
    Content := FOffText;
  ContentRight := Width;
  if (Content <> '') and FRightAlignedCompact then
  begin
    // Left of the switch, right aligned against the 12 px gap.
    TextR := TRectF.Create(0, Track.Top - WinUIToggleSwitchPreContentMargin,
      Track.Left - WinUIToggleSwitchContentGap, Track.Bottom + WinUIToggleSwitchPostContentMargin);
    DrawWinUIText(Canvas, TextR, Content, WinUITextFontFamily, WinUIToggleSwitchFontSize,
      TFontWeight.Regular, TextColorOf(St), AbsoluteOpacity, TTextAlign.Trailing, TTextAlign.Center);
  end
  else if Content <> '' then
  begin
    TextR := TRectF.Create(Track.Right + WinUIToggleSwitchContentGap,
      Track.Top - WinUIToggleSwitchPreContentMargin, ContentRight,
      Track.Bottom + WinUIToggleSwitchPostContentMargin);
    DrawWinUIText(Canvas, TextR, Content, WinUITextFontFamily, WinUIToggleSwitchFontSize,
      TFontWeight.Regular, TextColorOf(St), AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
  end;

  // Keyboard focus visual around the switch area (SwitchAreaGrid).
  if IsFocused and FFocusVisual then
  begin
    FocusR := TRectF.Create(0, Track.Top - WinUIToggleSwitchPreContentMargin +
      WinUIToggleSwitchAreaMarginY, Track.Right, Track.Bottom +
      WinUIToggleSwitchPostContentMargin - WinUIToggleSwitchAreaMarginY);
    if FRightAlignedCompact then
    begin
      FocusR.Left := Track.Left;
      if ContentWidth > 0 then
        FocusR.Left := Track.Left - WinUIToggleSwitchContentGap - Ceil(ContentWidth);
    end
    else if ContentWidth > 0 then
      FocusR.Right := Track.Right + WinUIToggleSwitchContentGap + Ceil(ContentWidth);
    FocusR.Inflate(WinUIToggleSwitchFocusMarginX, WinUIToggleSwitchFocusMarginY);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius +
      WinUIToggleSwitchFocusMarginY), TRectF.Create(WinUIFocusStrokeOuterThickness,
      WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness),
      TAlphaColors.Null, Pal.FocusStrokeOuter, AbsoluteOpacity);
    FocusR.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius +
      WinUIToggleSwitchFocusMarginY - WinUIFocusStrokeOuterThickness),
      TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
      WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness), TAlphaColors.Null,
      Pal.FocusStrokeInner, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXToggleSwitch.Toggle;
begin
  IsOn := not FIsOn;
end;

procedure TCWSFMXToggleSwitch.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSFMXToggleSwitch.DblClick;
begin
  inherited;
  { Without this the switch would keep its state on every other click of
    someone clicking fast: FMX sends DblClick instead of Click for the
    second one. }
  Click;
end;

procedure TCWSFMXToggleSwitch.Click;
begin
  // A drag is not a click: FMX calls MouseClick before MouseUp, so the drag
  // sets the flag while the pointer moves and the click is swallowed here.
  if FSuppressClick then
  begin
    FSuppressClick := False;
    Exit;
  end;
  Toggle;
  inherited;
end;

procedure TCWSFMXToggleSwitch.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  // The release of a double click never came: see TCWSFMXButton.MouseDown.
  if DoubleClick then
    inherited MouseUp(Button, Shift, X, Y);
  // Focus taken with the pointer: no focus rectangle (WinUI FocusState.Pointer).
  FPointerFocus := True;
  FFocusVisual := False;
  // FDown before inherited: FMX may set the focus inside it, and focus taken
  // while the pointer is down must not show the focus rectangle.
  if Button = TMouseButton.mbLeft then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  if Button = TMouseButton.mbLeft then
  begin
    FSuppressClick := False;
    FDragStartX := X;
    if FIsOn then
      FDragProgress := 1
    else
      FDragProgress := 0;
    StateChanged(FAnimations);
  end;
end;

procedure TCWSFMXToggleSwitch.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if not FDown then
    Exit;
  if not (ssLeft in Shift) then
  begin
    // The pointer left the window with the button held (FMX moves to
    // -9999, -9999): keep the drag, ignore the position.
    if MouseLeftButtonDown then
      Exit;
    // A release the control did not see: the knob goes back.
    FDown := False;
    FDragging := False;
    StateChanged(FAnimations);
    Exit;
  end;
  // Dragging the knob, like the Thumb of the WinUI template.
  if not FDragging and (Abs(X - FDragStartX) > WinUISpacingCompact) then
  begin
    FDragging := True;
    FSuppressClick := True;
  end;
  if FDragging then
  begin
    if FIsOn then
      FDragProgress := EnsureRange(1 + (X - FDragStartX) / WinUIToggleSwitchKnobTravel, 0, 1)
    else
      FDragProgress := EnsureRange((X - FDragStartX) / WinUIToggleSwitchKnobTravel, 0, 1);
  end;
  Repaint;
end;

procedure TCWSFMXToggleSwitch.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasDragging: Boolean;
  Target: Boolean;
begin
  WasDragging := FDragging;
  Target := FDragProgress >= 0.5;
  FDown := False;
  FDragging := False;
  if WasDragging then
  begin
    // The side the knob was let go on wins; no Click, as in WinUI.
    FProgressFrom := FDragProgress;
    FSlideStart := TCWSFMXAnimator.NowMs;
    if Target <> FIsOn then
      IsOn := Target
    else
      StateChanged(FAnimations);
    inherited MouseUp(Button, Shift, X, Y);
    Exit;
  end;
  StateChanged(FAnimations);
  inherited;
end;

procedure TCWSFMXToggleSwitch.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  // Space only, like the WinUI check box: Enter belongs to the default button
  // of the form.
  // FMX on Windows delivers Space as Key 0 with KeyChar ' ' (WM_CHAR).
  if ((Key = vkSpace) or (KeyChar = ' ')) and not FKeyDown then
  begin
    FKeyDown := True;
    FFocusVisual := True;
    StateChanged(FAnimations);
    Key := 0;
    KeyChar := #0;
  end;
end;

procedure TCWSFMXToggleSwitch.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if ((Key = vkSpace) or (KeyChar = ' ')) and FKeyDown then
  begin
    FKeyDown := False;
    KeyChar := #0;
    Key := 0;
    Click;
    StateChanged(FAnimations);
  end;
end;

procedure TCWSFMXToggleSwitch.DoMouseEnter;
begin
  inherited;
  StateChanged(FAnimations);
end;

procedure TCWSFMXToggleSwitch.DoMouseLeave;
begin
  inherited;
  StateChanged(FAnimations);
end;

procedure TCWSFMXToggleSwitch.DoEnter;
begin
  inherited;
  // FMX may set the focus around MouseDown in either order: focus gained while
  // the pointer is down is pointer focus, which shows no focus rectangle.
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXToggleSwitch.DoDeactivate;
begin
  // FMX calls DoExit here and DoEnter from DoActivate: not a new focus.
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXToggleSwitch.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXToggleSwitch.DoExit;
begin
  inherited;
  FFocusVisual := False;
  FKeyDown := False;
  StateChanged(False);
end;

procedure TCWSFMXToggleSwitch.EnabledChanged;
begin
  inherited;
  FDown := False;
  FKeyDown := False;
  FDragging := False;
  StateChanged(False);
end;

end.
