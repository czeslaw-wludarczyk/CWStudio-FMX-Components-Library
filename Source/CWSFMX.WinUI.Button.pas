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

unit CWSFMX.WinUI.Button;

{ TCWSFMXButton - WinUI 3 Button for FMX (no styles, no Skia).

  Follows DefaultButtonStyle / AccentButtonStyle / SubtleButtonStyle of
  microsoft-ui-xaml (controls/dev/CommonStyles/Button_themeresources.xaml):
  32 px high for one line of 14 px text, Padding 11,5,11,6, 1 px border,
  ControlCornerRadius 4, background transitions of 83 ms (BrushTransition).

  Every color was checked pixel by pixel against the running WinUI Gallery
  (light and dark theme, normal / pointer over / pressed / disabled):

  - Standard: ControlFill* inside the border (BackgroundSizing InnerBorderEdge),
    ControlElevationBorderBrush: ControlStrokeSecondary on the bottom edge in
    the light theme and on the top edge in the dark theme, ControlStrokeDefault
    elsewhere (a 3 px gradient, Secondary up to 1/3).
  - Accent: AccentFill* under the whole button, the border lies over it
    (ControlStrokeOnAccentDefault, ControlStrokeOnAccentSecondary at the bottom
    in both themes); no border while pressed or disabled.
  - Subtle: SubtleFill*, no border.

  Colors come from the palette of the TCWSFMXFormWinUI form (or the system
  theme on other forms).

  USAGE

  Drop the button from the CWStudio_Buttons palette page on a form (best a
  TCWSFMXFormWinUI, so it follows the theme of the form), set Text and write
  the OnClick handler. In code:

    Btn := TCWSFMXButton.Create(Self);
    Btn.Parent := Self;
    Btn.Text := 'Save';
    Btn.ButtonStyle := cbsAccent;   // cbsStandard, cbsAccent, cbsSubtle
    Btn.OnClick := SaveClick;

  AutoSize (default True) gives the button the width WinUI would give it;
  set it to False to size the button yourself. Default = True makes Enter
  anywhere on the form click it, Cancel = True does the same with Esc, and
  ModalResult closes a modal form with that result.

  Icon content: Icon (CWSFMX.WinUI.Icon) is a character of Segoe Fluent Icons
  (Icon.FontFamily changes the font) or a vector path (Icon.Path, imported
  from an SVG file or from SVG path data, placed in Icon.ViewBox); Images +
  ImageIndex take a picture from an image list with its transparency and are
  used when Icon is empty. IconPosition (bipLeft, bipRight, bipTop,
  bipBottom), IconSize and IconSpacing place it; with an empty Text the
  button shows the icon alone. Glyph, GlyphFontFamily and IconPath are the
  older names of Icon.Glyph, Icon.FontFamily and Icon.Path. The accent layer
  of a two-tone icon (Icon.AccentGlyph / Icon.AccentPath) is drawn in the
  accent color of the palette; disabled, on the accent fill (cbsAccent, a
  checked toggle) and on a custom FillColor it takes the text color.

    Btn.Icon.Glyph := #$E74D;                    // Delete
    Btn.Icon.LoadFromSvgFile('heart_24_filled.svg');
    Btn.Icon.SetPathData('M12 21C12 21 3 14.5 3 8.9 ...', '0 0 24 24');
    Btn.Images := ImageList1;  Btn.ImageIndex := 0;

  Colors. The WinUI fills are translucent, so a button takes the color of the
  surface under it. OpaqueFill lays them on OpaqueFillColor (Null = the page
  color of the palette) and the button becomes solid. For colors of your own:

    Btn.AccentColor := TAlphaColors.Crimson;   // accent of this button only
    Btn.FillColor := $FF102B5E;                // background, hover and
                                               // pressed derived from it
    Btn.HoverFillColor := $FF1B4CA8;           // or set them yourself
    Btn.PressedFillColor := $FF0C1F45;
    Btn.BorderColor := $FFC42B1C;
    Btn.TextColor := TAlphaColors.White;       // empty = black or white,
                                               // whichever reads on the fill

  Every color property is Null by default, which means "use the WinUI token".
  The disabled state always keeps the WinUI tokens. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.ImageList,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.ImgList,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Icon, CWSFMX.WinUI.Animator;

const
  // Button_themeresources.xaml / Common_themeresources.xaml
  WinUIButtonHeight = WinUIControlHeight;
  WinUIButtonPaddingLeft = 11;
  WinUIButtonPaddingTop = 5;
  WinUIButtonPaddingRight = 11;
  WinUIButtonPaddingBottom = 6;
  WinUIButtonBorderWidth = 1;
  WinUIButtonCornerRadius = WinUIControlCornerRadius;      // ControlCornerRadius
  { Outer arc radius of the rendered border. WinUI Gallery draws the 4 px
    ControlCornerRadius with anti-aliased corners that fit an arc of 5.25 px
    (inner edge of the border 4 px) - fitted to its pixels, light and dark theme. }
  WinUIButtonRenderRadius = 5.25;
  WinUIButtonRenderInnerRadius = 4;
  WinUIButtonFontSize = WinUIControlFontSize;         // ControlContentThemeFontSize
  WinUIButtonTransitionMs = 83;     // BrushTransition Duration
  WinUIButtonElevationHeight = 3;   // ControlElevationBorderBrush gradient (absolute)
  WinUIFocusVisualMargin = 3;       // FocusVisualMargin -3
  WinUIFocusPrimaryThickness = 2;
  WinUIFocusSecondaryThickness = 1;
  { Icon content, like a FontIcon or an Image in the Content of a WinUI Button. }
  WinUIButtonIconSize = 20;         // FontIcon default FontSize (Gallery: 20 x 20)
  WinUIButtonIconSpacing = 8;       // gap between the icon and the text
  WinUIButtonTextHeight = 20;       // line box of 14 px text

type
  /// <summary>Side of the text the icon is on.</summary>
  TCWSFMXButtonIconPosition = (bipLeft, bipTop, bipRight, bipBottom);

  /// <summary>Tells a queued anonymous method whether its button still exists.</summary>
  TCWSFMXAliveFlag = class(TInterfacedObject)
  public
    Alive: Boolean;
    constructor Create;
  end;

  /// <summary>Look of the button: DefaultButtonStyle, AccentButtonStyle or
  /// SubtleButtonStyle of WinUI.</summary>
  TCWSFMXButtonStyle = (cbsStandard, cbsAccent, cbsSubtle);

  TCWSFMXButtonState = (cbstNormal, cbstPointerOver, cbstPressed, cbstDisabled);

  /// <summary>Border of a state: none, one color, or ControlElevationBorderBrush
  /// with the Secondary color on the bottom / top edge.</summary>
  TCWSFMXButtonRingMode = CWSFMX.WinUI.Graphics.TCWSFMXRingMode;

  /// <summary>WinUI 3 Button.</summary>
  TCWSFMXButton = class(TControl, ICWSFMXPaletteClient)
  private
    FText: string;
    FButtonStyle: TCWSFMXButtonStyle;
    FOpaqueFill: Boolean;
    FOpaqueFillColor: TAlphaColor;
    { Color overrides (Null = the WinUI token of the palette). }
    FAccentColor: TAlphaColor;
    FFillColor: TAlphaColor;
    FHoverFillColor: TAlphaColor;
    FPressedFillColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FAutoSize: Boolean;
    FDefault: Boolean;
    FCancel: Boolean;
    FModalResult: TModalResult;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FDown: Boolean;
    FKeyDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    // Focus visual kept while the form is inactive (DoDeactivate/DoActivate).
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    { Background transition. }
    FFillFrom: TAlphaColor;
    FFillTo: TAlphaColor;
    FFillValid: Boolean;
    FTransitionStart: Double;
    FTimer: TCWSFMXAnimationTimer;
    FTextWidth: Single; // < 0: not measured
    FChrome: TBitmap;   // background + border, 100 % scale
    { Icon content. }
    FIcon: TCWSFMXIcon;         // glyph or vector path
    FImages: TCustomImageList;
    FImageIndex: TImageIndex;
    FIconSize: Single;
    FIconPosition: TCWSFMXButtonIconPosition;
    FIconSpacing: Single;
    FIconBitmap: TBitmap;       // copy of the Images picture, nil until taken
    FIconBitmapSize: TSizeF;
    FIconBitmapValid: Boolean;
    FIconBitmapGeneration: Integer;
    FIconBitmapQueued: Boolean;
    FImageLink: TImageLink;     // notifies when Images change their content
    FAliveFlag: TCWSFMXAliveFlag;
    FAlive: IInterface;
    procedure ImagesChanged(Sender: TObject);
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure IconContentChanged(Sender: TObject);
    function GetGlyph: string;
    procedure SetGlyph(const Value: string);
    function GetGlyphFontFamily: string;
    procedure SetGlyphFontFamily(const Value: string);
    function GetIconPath: TPathData;
    procedure SetIconPath(const Value: TPathData);
    procedure SetImages(const Value: TCustomImageList);
    procedure SetImageIndex(const Value: TImageIndex);
    procedure SetIconSize(const Value: Single);
    procedure SetIconPosition(const Value: TCWSFMXButtonIconPosition);
    procedure SetIconSpacing(const Value: Single);
    procedure IconChanged;
    /// <summary>Copy of the picture of Images, taken outside of Paint.</summary>
    function IconBitmap(const ASize: TSizeF): TBitmap;
    function PixelAligned: Boolean;
    procedure SetText(const Value: string);
    procedure SetButtonStyle(const Value: TCWSFMXButtonStyle);
    procedure SetOpaqueFill(const Value: Boolean);
    procedure SetOpaqueFillColor(const Value: TAlphaColor);
    procedure SetAccentColor(const Value: TAlphaColor);
    /// <summary>Setter of the five color overrides; AField is one of them.</summary>
    procedure SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
    procedure SetFillColor(const Value: TAlphaColor);
    procedure SetHoverFillColor(const Value: TAlphaColor);
    procedure SetPressedFillColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    /// <summary>Color the translucent WinUI fills are blended over when
    /// OpaqueFill is on.</summary>
    function OpaqueBase: TAlphaColor;
    /// <summary>AColor over ABase, fully opaque.</summary>
    function BlendOver(const AColor, ABase: TAlphaColor): TAlphaColor;
    /// <summary>AColor over OpaqueBase, fully opaque.</summary>
    function Opaque(const AColor: TAlphaColor): TAlphaColor;
    procedure SetAutoSize(const Value: Boolean);
    function GetPalette: TCWSFMXPalette;
    function CurrentFill: TAlphaColor;
    procedure TimerTick(Sender: TObject);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>Moves the background to the fill of the current state (83 ms
    /// BrushTransition when AAnimate).</summary>
    procedure StateChanged(const AAnimate: Boolean = True);
    /// <summary>Style the button is painted in now: ButtonStyle, or what a
    /// descendant shows in a state of its own (a checked ToggleButton is Accent).</summary>
    function EffectiveStyle: TCWSFMXButtonStyle; virtual;
    /// <summary>Text and icon color of AState; ADefault is the color of the
    /// style. Descendants with other foreground tokens override it.</summary>
    function StyleForeground(const AState: TCWSFMXButtonState; const ADefault: TAlphaColor): TAlphaColor; virtual;
    /// <summary>Width of Text in the button font (cached).</summary>
    function TextWidth: Single;
    /// <summary>Text color of a state when TextColor is set, otherwise Null.
    /// With FillColor set and TextColor empty it is black or white, whichever
    /// reads on the fill (what WinUI does with the accent color).</summary>
    function OverrideForeground(const AState: TCWSFMXButtonState): TAlphaColor;
    /// <summary>True when Glyph or Images / ImageIndex give the button an icon.</summary>
    function HasIcon: Boolean;
    /// <summary>Size of the icon box (IconSize square), (0, 0) without an icon.</summary>
    function IconBoxSize: TSizeF;
    /// <summary>Size of Text and the icon together (without Padding and border).</summary>
    function ContentSize: TSizeF;
    /// <summary>Splits AContent into the icon and the text rectangle.</summary>
    procedure IconLayout(const AContent: TRectF; out AIconRect, ATextRect: TRectF);
    /// <summary>Color of the accent layer of Icon: the accent of the palette,
    /// or AForeground (one color) when the button is disabled, lies on the
    /// accent fill (accent style, checked toggle) or on a custom FillColor.</summary>
    function IconAccent(const AState: TCWSFMXButtonState; const AForeground: TAlphaColor): TAlphaColor; virtual;
    /// <summary>Draws Icon or the picture of Images into AIconRect.</summary>
    procedure PaintIcon(const AIconRect: TRectF; const AState: TCWSFMXButtonState;
      const AForeground: TAlphaColor); virtual;
    /// <summary>Draws the content (icon and text) into the area inside Padding and border.</summary>
    procedure PaintContent(const AContent: TRectF; const AState: TCWSFMXButtonState;
      const AForeground: TAlphaColor); virtual;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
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
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    procedure DblClick; override;
    /// <summary>Size WinUI gives the button for its text (Padding + border).</summary>
    function DesiredSize: TSizeF; virtual;
    /// <summary>Sets Width and Height to DesiredSize.</summary>
    procedure AdjustSize;
    /// <summary>Visual state used for painting.</summary>
    function VisualState: TCWSFMXButtonState;
    /// <summary>Background color of a state (no transition).</summary>
    function StateFill(const AState: TCWSFMXButtonState): TAlphaColor;
    /// <summary>Theme palette used for painting.</summary>
    property Palette: TCWSFMXPalette read GetPalette;
    /// <summary>True while the keyboard focus rectangle is shown.</summary>
    property FocusVisual: Boolean read FFocusVisual;
  published
    property Text: string read FText write SetText;
    property ButtonStyle: TCWSFMXButtonStyle read FButtonStyle write SetButtonStyle default cbsStandard;
    /// <summary>The WinUI fills are translucent, so a button shows the surface
    /// under it. True lays them on OpaqueFillColor and the button is solid.</summary>
    property OpaqueFill: Boolean read FOpaqueFill write SetOpaqueFill default False;
    /// <summary>Surface the fills are laid on when OpaqueFill is True;
    /// Null (the default) takes SolidBackgroundFillBase of the palette
    /// (#F3F3F3 light, #202020 dark), the page color of WinUI.</summary>
    property OpaqueFillColor: TAlphaColor read FOpaqueFillColor write SetOpaqueFillColor
      default TAlphaColors.Null;
    /// <summary>Accent color of this button only; Null (the default) takes the
    /// accent of the form. The WinUI shades of the hover, pressed and disabled
    /// states are generated from it, so ButtonStyle = cbsAccent is enough to
    /// get a red or green accent button. Like Windows, the dark theme uses a
    /// lighter shade of the color and the light theme a darker one, so the
    /// button is not painted in exactly this color - FillColor is.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor
      default TAlphaColors.Null;
    /// <summary>Background of the normal state; Null (the default) takes the
    /// WinUI token of ButtonStyle. Set, it also gives the hover and pressed
    /// states (90 % and 80 % opacity, as WinUI shades its accent), unless
    /// HoverFillColor / PressedFillColor say otherwise. The disabled state
    /// keeps the WinUI token, like the VisualState of XAML.</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor
      default TAlphaColors.Null;
    /// <summary>Background under the pointer; Null = derived from FillColor.</summary>
    property HoverFillColor: TAlphaColor read FHoverFillColor write SetHoverFillColor
      default TAlphaColors.Null;
    /// <summary>Background while pressed; Null = derived from FillColor.</summary>
    property PressedFillColor: TAlphaColor read FPressedFillColor write SetPressedFillColor
      default TAlphaColors.Null;
    /// <summary>Border of every state; Null (the default) takes the WinUI
    /// tokens, where the border has two colors and an elevation edge.</summary>
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor
      default TAlphaColors.Null;
    /// <summary>Color of the text, the Glyph and the IconPath; Null (the
    /// default) takes the WinUI token. With FillColor set and TextColor empty
    /// the button picks black or white by the brightness of the fill. The
    /// disabled state always uses the WinUI disabled token.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor
      default TAlphaColors.Null;
    /// <summary>Icon of the button, drawn in the foreground color of the state:
    /// a character of an icon font (Icon.Glyph, Segoe Fluent Icons unless
    /// Icon.FontFamily names another font) or a vector path (Icon.Path, e.g.
    /// from an SVG file, in the space of Icon.ViewBox). Wins over ImageIndex.
    /// With an empty Text the button shows the icon alone.</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Icon.Glyph; kept for forms and code written before Icon.</summary>
    property Glyph: string read GetGlyph write SetGlyph stored False;
    /// <summary>Icon.FontFamily; kept for forms and code written before Icon.</summary>
    property GlyphFontFamily: string read GetGlyphFontFamily write SetGlyphFontFamily stored False;
    /// <summary>Icon.Path; kept for forms and code written before Icon.</summary>
    property IconPath: TPathData read GetIconPath write SetIconPath stored False;
    /// <summary>Picture list for ImageIndex; the alpha channel is kept, so a
    /// transparent background stays transparent.</summary>
    property Images: TCustomImageList read FImages write SetImages;
    /// <summary>Picture from Images, shown when Icon is empty.</summary>
    property ImageIndex: TImageIndex read FImageIndex write SetImageIndex default -1;
    /// <summary>Edge of the icon box in dp (font size of the Glyph).</summary>
    property IconSize: Single read FIconSize write SetIconSize nodefault;
    /// <summary>Side of the text the icon is on.</summary>
    property IconPosition: TCWSFMXButtonIconPosition read FIconPosition write SetIconPosition
      default bipLeft;
    /// <summary>Gap between the icon and the text in dp.</summary>
    property IconSpacing: Single read FIconSpacing write SetIconSpacing nodefault;
    /// <summary>Width and Height follow the text (WinUI sizes buttons to their content).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>Enter anywhere on the form clicks the button.</summary>
    property Default: Boolean read FDefault write FDefault default False;
    /// <summary>Esc anywhere on the form clicks the button.</summary>
    property Cancel: Boolean read FCancel write FCancel default False;
    /// <summary>Set on the form when the button is clicked (closes ShowModal).</summary>
    property ModalResult: TModalResult read FModalResult write FModalResult default mrNone;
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

{ TCWSFMXButton }

constructor TCWSFMXAliveFlag.Create;
begin
  inherited Create;
  Alive := True;
end;

constructor TCWSFMXButton.Create(AOwner: TComponent);
begin
  inherited;
  FAliveFlag := TCWSFMXAliveFlag.Create;
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconContentChanged;
  FImageLink := TImageLink.Create;
  FImageLink.OnChange := ImagesChanged;
  FAlive := FAliveFlag;
  FAutoSize := True;
  FTextWidth := -1;
  FImageIndex := -1;
  FIconSize := WinUIButtonIconSize;
  FIconSpacing := WinUIButtonIconSpacing;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  // Disabled colors come from the palette, not from FMX's DisabledOpacity.
  DisabledOpacity := 1;
  SetSize(120, WinUIButtonHeight);
end;

destructor TCWSFMXButton.Destroy;
begin
  // A queued icon fetch may still be waiting; the flag tells it to do nothing.
  FAliveFlag.Alive := False;
  FAlive := nil;
  FImageLink.Free;
  FIcon.Free;
  FIconBitmap.Free;
  FChrome.Free;
  FTimer.Free;
  inherited;
end;

procedure TCWSFMXButton.Loaded;
begin
  inherited;
  if FAutoSize then
    AdjustSize;
end;

procedure TCWSFMXButton.SetName(const NewName: TComponentName);
begin
  // Like TButton: a new button dropped in the designer shows its name.
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    ((FText = '') or (FText = Name)) then
  begin
    inherited;
    Text := NewName;
  end
  else
    inherited;
end;

procedure TCWSFMXButton.SetText(const Value: string);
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

procedure TCWSFMXButton.SetButtonStyle(const Value: TCWSFMXButtonStyle);
begin
  if FButtonStyle <> Value then
  begin
    FButtonStyle := Value;
    StateChanged(False);
  end;
end;

procedure TCWSFMXButton.SetOpaqueFill(const Value: Boolean);
begin
  if FOpaqueFill <> Value then
  begin
    FOpaqueFill := Value;
    StateChanged(False);
  end;
end;

procedure TCWSFMXButton.SetOpaqueFillColor(const Value: TAlphaColor);
begin
  if FOpaqueFillColor <> Value then
  begin
    FOpaqueFillColor := Value;
    StateChanged(False);
  end;
end;

procedure TCWSFMXButton.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    // The palette is cached; the new accent has to be built again.
    FPaletteValid := False;
    StateChanged(False);
  end;
end;

procedure TCWSFMXButton.SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
begin
  if AField <> Value then
  begin
    AField := Value;
    StateChanged(False);
  end;
end;

procedure TCWSFMXButton.SetFillColor(const Value: TAlphaColor);
begin
  SetColorOverride(FFillColor, Value);
end;

procedure TCWSFMXButton.SetHoverFillColor(const Value: TAlphaColor);
begin
  SetColorOverride(FHoverFillColor, Value);
end;

procedure TCWSFMXButton.SetPressedFillColor(const Value: TAlphaColor);
begin
  SetColorOverride(FPressedFillColor, Value);
end;

procedure TCWSFMXButton.SetBorderColor(const Value: TAlphaColor);
begin
  SetColorOverride(FBorderColor, Value);
end;

procedure TCWSFMXButton.SetTextColor(const Value: TAlphaColor);
begin
  SetColorOverride(FTextColor, Value);
end;

function TCWSFMXButton.EffectiveStyle: TCWSFMXButtonStyle;
begin
  Result := FButtonStyle;
end;

function TCWSFMXButton.StyleForeground(const AState: TCWSFMXButtonState;
  const ADefault: TAlphaColor): TAlphaColor;
begin
  Result := ADefault;
end;

function TCWSFMXButton.OverrideForeground(const AState: TCWSFMXButtonState): TAlphaColor;
var
  Fill: TAlphaColor;
  Rec: TAlphaColorRec;
begin
  // The disabled state keeps the WinUI token, as the VisualState of XAML does.
  if AState = cbstDisabled then
    Exit(TAlphaColors.Null);
  if TAlphaColorRec(FTextColor).A > 0 then
    Exit(FTextColor);
  if TAlphaColorRec(FFillColor).A = 0 then
    Exit(TAlphaColors.Null);
  // Text on a custom fill: black or white, whichever reads on it. The fill can
  // be translucent, so it is laid on the surface first.
  Fill := BlendOver(FFillColor, OpaqueBase);
  Rec := TAlphaColorRec(Fill);
  if 0.2126 * Rec.R + 0.7152 * Rec.G + 0.0722 * Rec.B >= 140 then
    // TextFillColorPrimary of the light theme.
    Result := $E4000000
  else
    Result := TAlphaColors.White;
end;

function TCWSFMXButton.OpaqueBase: TAlphaColor;
begin
  if TAlphaColorRec(FOpaqueFillColor).A > 0 then
    Result := FOpaqueFillColor
  else
    // The page background of WinUI, what a button normally stands on.
    Result := Palette.SolidBackgroundFillBase;
end;

function TCWSFMXButton.Opaque(const AColor: TAlphaColor): TAlphaColor;
begin
  Result := BlendOver(AColor, OpaqueBase);
end;

function TCWSFMXButton.BlendOver(const AColor, ABase: TAlphaColor): TAlphaColor;
var
  C, B, R: TAlphaColorRec;
  A: Single;
begin
  C.Color := AColor;
  if C.A = 255 then
    Exit(AColor);
  B.Color := ABase;
  A := C.A / 255;
  R.A := 255;
  R.R := Round(C.R * A + B.R * (1 - A));
  R.G := Round(C.G * A + B.G * (1 - A));
  R.B := Round(C.B * A + B.B * (1 - A));
  Result := R.Color;
end;

procedure TCWSFMXButton.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    if FAutoSize and not (csLoading in ComponentState) then
      AdjustSize;
  end;
end;

function TCWSFMXButton.DesiredSize: TSizeF;
var
  Content: TSizeF;
begin
  Content := ContentSize;
  Result.Width := Content.Width +
    WinUIButtonPaddingLeft + WinUIButtonPaddingRight + 2 * WinUIButtonBorderWidth;
  // A taller content (an icon) makes the button grow, as in WinUI.
  Result.Height := Max(WinUIButtonHeight, Content.Height +
    WinUIButtonPaddingTop + WinUIButtonPaddingBottom + 2 * WinUIButtonBorderWidth);
end;

function TCWSFMXButton.HasIcon: Boolean;
begin
  Result := not FIcon.IsEmpty or
    ((FImages <> nil) and (FImageIndex >= 0) and (FImageIndex < FImages.Count));
end;

function TCWSFMXButton.IconBoxSize: TSizeF;
begin
  if HasIcon and (FIconSize > 0) then
    Result := TSizeF.Create(FIconSize, FIconSize)
  else
    Result := TSizeF.Create(0, 0);
end;

function TCWSFMXButton.ContentSize: TSizeF;
var
  Icon: TSizeF;
  TextW, TextH: Single;
begin
  Icon := IconBoxSize;
  TextW := TextWidth;
  if FText = '' then
    TextH := 0
  else
    TextH := WinUIButtonTextHeight;
  if Icon.Width = 0 then
  begin
    Result := TSizeF.Create(TextW, TextH);
    Exit;
  end;
  if FText = '' then
  begin
    Result := Icon;
    Exit;
  end;
  if FIconPosition in [bipLeft, bipRight] then
    Result := TSizeF.Create(Icon.Width + FIconSpacing + TextW, Max(Icon.Height, TextH))
  else
    Result := TSizeF.Create(Max(Icon.Width, TextW), Icon.Height + FIconSpacing + TextH);
end;

procedure TCWSFMXButton.IconLayout(const AContent: TRectF; out AIconRect, ATextRect: TRectF);
var
  Icon, Content: TSizeF;
  Group: TRectF;
begin
  AIconRect := TRectF.Empty;
  ATextRect := AContent;
  Icon := IconBoxSize;
  if Icon.Width = 0 then
    Exit;
  // The icon and the text are centered in the content area as one group.
  Content := ContentSize;
  Group := TRectF.Create(
    AContent.Left + Round(Max(AContent.Width - Content.Width, 0) / 2),
    AContent.Top + Round(Max(AContent.Height - Content.Height, 0) / 2), 0, 0);
  Group.Right := Group.Left + Min(Content.Width, AContent.Width);
  Group.Bottom := Group.Top + Min(Content.Height, AContent.Height);
  if FText = '' then
  begin
    AIconRect := Group;
    ATextRect := TRectF.Empty;
    Exit;
  end;
  case FIconPosition of
    bipLeft:
      begin
        AIconRect := TRectF.Create(Group.Left, Group.Top, Group.Left + Icon.Width, Group.Bottom);
        ATextRect := TRectF.Create(AIconRect.Right + FIconSpacing, Group.Top, Group.Right, Group.Bottom);
      end;
    bipRight:
      begin
        AIconRect := TRectF.Create(Group.Right - Icon.Width, Group.Top, Group.Right, Group.Bottom);
        ATextRect := TRectF.Create(Group.Left, Group.Top, AIconRect.Left - FIconSpacing, Group.Bottom);
      end;
    bipTop:
      begin
        AIconRect := TRectF.Create(Group.Left, Group.Top, Group.Right, Group.Top + Icon.Height);
        ATextRect := TRectF.Create(Group.Left, AIconRect.Bottom + FIconSpacing, Group.Right, Group.Bottom);
      end;
  else // bipBottom
    begin
      AIconRect := TRectF.Create(Group.Left, Group.Bottom - Icon.Height, Group.Right, Group.Bottom);
      ATextRect := TRectF.Create(Group.Left, Group.Top, Group.Right, AIconRect.Top - FIconSpacing);
    end;
  end;
  // The icon box is square and centered on its side of the group.
  if FIconPosition in [bipTop, bipBottom] then
  begin
    AIconRect.Left := AIconRect.Left + Round(Max(AIconRect.Width - Icon.Width, 0) / 2);
    AIconRect.Right := AIconRect.Left + Icon.Width;
  end
  else
  begin
    AIconRect.Top := AIconRect.Top + Round(Max(AIconRect.Height - Icon.Height, 0) / 2);
    AIconRect.Bottom := AIconRect.Top + Icon.Height;
  end;
end;

function TCWSFMXButton.IconAccent(const AState: TCWSFMXButtonState;
  const AForeground: TAlphaColor): TAlphaColor;
begin
  Result := IconAccentColor(Palette, AForeground, (AState = cbstDisabled) or
    (EffectiveStyle = cbsAccent) or (TAlphaColorRec(FFillColor).A > 0));
end;

procedure TCWSFMXButton.PaintIcon(const AIconRect: TRectF; const AState: TCWSFMXButtonState;
  const AForeground: TAlphaColor);
var
  Bmp: TBitmap;
  Src, Dst: TRectF;
  Scale: Single;
begin
  if AIconRect.IsEmpty then
    Exit;
  if not FIcon.IsEmpty then
  begin
    FIcon.PaintTwoTone(Canvas, AIconRect, AForeground, IconAccent(AState, AForeground), AbsoluteOpacity,
      FIconSize);
    Exit;
  end;
  if (FImages = nil) or (FImageIndex < 0) or (FImageIndex >= FImages.Count) then
    Exit;
  // TCustomImageList.Bitmap draws into a bitmap of its own, which ends the
  // scene of this canvas; the picture is therefore taken between two paints.
  Bmp := IconBitmap(AIconRect.Size);
  if (Bmp = nil) or Bmp.IsEmpty then
    Exit;
  Src := TRectF.Create(0, 0, Bmp.Width, Bmp.Height);
  // Keep the aspect ratio of the picture inside the square icon box.
  Scale := Min(AIconRect.Width / Bmp.Width, AIconRect.Height / Bmp.Height);
  Dst := TRectF.Create(0, 0, Bmp.Width * Scale, Bmp.Height * Scale);
  Dst.Offset(AIconRect.Left + Round((AIconRect.Width - Dst.Width) / 2),
    AIconRect.Top + Round((AIconRect.Height - Dst.Height) / 2));
  Dst := FIcon.OffsetRect(Dst);
  // DrawBitmap keeps the alpha channel: a transparent background stays transparent.
  Canvas.DrawBitmap(Bmp, Src, Dst, AbsoluteOpacity, False);
end;

function TCWSFMXButton.IconBitmap(const ASize: TSizeF): TBitmap;
var
  Alive: TCWSFMXAliveFlag;
  AliveRef: IInterface;
begin
  if FIconBitmapValid and (FIconBitmap <> nil) and (FIconBitmapGeneration = CWSFMXBitmapGeneration) and
    SameValue(FIconBitmapSize.Width, ASize.Width, 0.01) and
    SameValue(FIconBitmapSize.Height, ASize.Height, 0.01) then
    Exit(FIconBitmap);
  Result := nil;
  // Taking the picture needs a scene of its own, so it cannot happen while
  // this control paints: it is fetched after the paint and the control is
  // drawn again.
  if FIconBitmapQueued then
    Exit;
  FIconBitmapQueued := True;
  Alive := FAliveFlag;
  AliveRef := FAlive;
  TThread.ForceQueue(nil,
    procedure
    var
      Src: TBitmap;
    begin
      // AliveRef keeps the flag alive even when the button is gone by now.
      if (AliveRef = nil) or not Alive.Alive then
        Exit;
      FIconBitmapQueued := False;
      if (FImages = nil) or (FImageIndex < 0) or (FImageIndex >= FImages.Count) then
        Exit;
      Src := FImages.Bitmap(ASize, FImageIndex);
      if (Src = nil) or Src.IsEmpty then
        Exit;
      if FIconBitmap = nil then
        FIconBitmap := TBitmap.Create;
      FIconBitmap.Assign(Src);
      FIconBitmapSize := ASize;
      FIconBitmapValid := True;
      FIconBitmapGeneration := CWSFMXBitmapGeneration;
      Repaint;
    end);
end;

procedure TCWSFMXButton.IconChanged;
begin
  FIconBitmapValid := False;
  if FAutoSize and not (csLoading in ComponentState) then
    AdjustSize;
  Repaint;
end;

procedure TCWSFMXButton.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXButton.IconContentChanged(Sender: TObject);
begin
  IconChanged;
end;

function TCWSFMXButton.GetGlyph: string;
begin
  Result := FIcon.Glyph;
end;

procedure TCWSFMXButton.SetGlyph(const Value: string);
begin
  FIcon.Glyph := Value;
end;

function TCWSFMXButton.GetGlyphFontFamily: string;
begin
  Result := FIcon.FontFamily;
end;

procedure TCWSFMXButton.SetGlyphFontFamily(const Value: string);
begin
  FIcon.FontFamily := Value;
end;

function TCWSFMXButton.GetIconPath: TPathData;
begin
  Result := FIcon.Path;
end;

procedure TCWSFMXButton.SetIconPath(const Value: TPathData);
begin
  FIcon.Path := Value;
end;

procedure TCWSFMXButton.SetImages(const Value: TCustomImageList);
begin
  if FImages <> Value then
  begin
    if FImages <> nil then
      FImages.RemoveFreeNotification(Self);
    FImages := Value;
    if FImages <> nil then
      FImages.FreeNotification(Self);
    // The link makes the list tell the button when its pictures change (they
    // are often filled in after the form was streamed).
    FImageLink.Images := FImages;
    FImageLink.ImageIndex := FImageIndex;
    IconChanged;
  end;
end;

procedure TCWSFMXButton.ImagesChanged(Sender: TObject);
begin
  IconChanged;
end;

procedure TCWSFMXButton.SetImageIndex(const Value: TImageIndex);
begin
  if FImageIndex <> Value then
  begin
    FImageIndex := Value;
    // The list only notifies links whose index actually changed.
    FImageLink.ImageIndex := Value;
    IconChanged;
  end;
end;

procedure TCWSFMXButton.SetIconSize(const Value: Single);
begin
  if FIconSize <> Value then
  begin
    FIconSize := Value;
    IconChanged;
  end;
end;

procedure TCWSFMXButton.SetIconPosition(const Value: TCWSFMXButtonIconPosition);
begin
  if FIconPosition <> Value then
  begin
    FIconPosition := Value;
    IconChanged;
  end;
end;

procedure TCWSFMXButton.SetIconSpacing(const Value: Single);
begin
  if FIconSpacing <> Value then
  begin
    FIconSpacing := Value;
    IconChanged;
  end;
end;

procedure TCWSFMXButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FImages) then
  begin
    FImages := nil;
    IconChanged;
  end;
end;

function TCWSFMXButton.TextWidth: Single;
begin
  if FTextWidth < 0 then
    FTextWidth := MeasureWinUIText(FText, WinUITextFontFamily, WinUIButtonFontSize, TFontWeight.Regular);
  Result := FTextWidth;
end;

procedure TCWSFMXButton.AdjustSize;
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

function TCWSFMXButton.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    // AccentColor replaces the accent of the form for this button alone; the
    // shades of the states are generated like Windows generates them.
    if TAlphaColorRec(FAccentColor).A > 0 then
      FPalette := TCWSFMXPalette.ForMode(FPalette.IsDark,
        TCWSFMXAccentColors.FromColor(FAccentColor));
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXButton.PaletteChanged;
begin
  FPaletteValid := False;
  StateChanged(False);
end;

procedure TCWSFMXButton.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXButton.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXButton.VisualState: TCWSFMXButtonState;
begin
  if not AbsoluteEnabled then
    Result := cbstDisabled
  else if (FDown and IsMouseOver) or FKeyDown then
    Result := cbstPressed
  else if IsMouseOver or FDown then
    Result := cbstPointerOver
  else
    Result := cbstNormal;
end;

function TCWSFMXButton.StateFill(const AState: TCWSFMXButtonState): TAlphaColor;
var
  Pal: TCWSFMXPalette;

  function Fin(const AColor: TAlphaColor): TAlphaColor;
  begin
    // The WinUI fills are translucent; OpaqueFill lays them on a solid color.
    if FOpaqueFill then
      Result := Opaque(AColor)
    else
      Result := AColor;
  end;

begin
  Pal := Palette;
  // FillColor replaces the token of the style in every state but disabled,
  // which keeps the WinUI token the same way a XAML VisualState does.
  if (TAlphaColorRec(FFillColor).A > 0) and (AState <> cbstDisabled) then
  begin
    case AState of
      cbstPointerOver:
        if TAlphaColorRec(FHoverFillColor).A > 0 then
          Result := FHoverFillColor
        else
          // The shades WinUI uses for its accent fills: 90 % and 80 %.
          Result := WithOpacity(FFillColor, 0.9);
      cbstPressed:
        if TAlphaColorRec(FPressedFillColor).A > 0 then
          Result := FPressedFillColor
        else
          Result := WithOpacity(FFillColor, 0.8);
    else
      Result := FFillColor;
    end;
    Exit(Fin(Result));
  end;
  case EffectiveStyle of
    cbsAccent:
      case AState of
        cbstPointerOver: Result := Fin(Pal.AccentFillSecondary);
        cbstPressed: Result := Fin(Pal.AccentFillTertiary);
        cbstDisabled: Result := Fin(Pal.AccentFillDisabled);
      else
        Result := Fin(Pal.AccentFillDefault);
      end;
    cbsSubtle:
      case AState of
        cbstPointerOver: Result := Fin(Pal.SubtleFillSecondary);
        cbstPressed: Result := Fin(Pal.SubtleFillTertiary);
        cbstDisabled: Result := Fin(Pal.SubtleFillDisabled);
      else
        Result := Fin(Pal.SubtleFillTransparent);
      end;
  else
    case AState of
      cbstPointerOver: Result := Fin(Pal.ControlFillSecondary);
      cbstPressed: Result := Fin(Pal.ControlFillTertiary);
      cbstDisabled: Result := Fin(Pal.ControlFillDisabled);
    else
      Result := Fin(Pal.ControlFillDefault);
    end;
  end;
end;

function TCWSFMXButton.CurrentFill: TAlphaColor;
var
  T: Single;
begin
  if not FFillValid then
    Exit(StateFill(VisualState));
  if FFillFrom = FFillTo then
    Exit(FFillTo);
  // Int64, not UInt64: the difference of two tick counts in an unsigned
  // expression is computed in Single, where numbers of this size are 32 ms
  // apart, so the transition would stand still for half a second.
  T := (TCWSFMXAnimator.NowMs - FTransitionStart) / WinUIButtonTransitionMs;
  if T >= 1 then
  begin
    FFillFrom := FFillTo;
    Result := FFillTo;
  end
  else
    Result := LerpColor(FFillFrom, FFillTo, EnsureRange(T, 0, 1));
end;

procedure TCWSFMXButton.StateChanged(const AAnimate: Boolean);
var
  Target: TAlphaColor;
begin
  Target := StateFill(VisualState);
  if not AAnimate or not FFillValid or (csDesigning in ComponentState) then
  begin
    FFillFrom := Target;
    FFillTo := Target;
    FFillValid := True;
  end
  else if Target <> FFillTo then
  begin
    FFillFrom := CurrentFill;
    FFillTo := Target;
    FTransitionStart := TCWSFMXAnimator.NowMs;
    if FTimer = nil then
    begin
      FTimer := TCWSFMXAnimationTimer.Create(Self);
      FTimer.OnTimer := TimerTick;
    end;
    FTimer.Enabled := True;
  end;
  Repaint;
end;

procedure TCWSFMXButton.TimerTick(Sender: TObject);
begin
  if CurrentFill = FFillTo then
    FTimer.Enabled := False;
  Repaint;
end;

function TCWSFMXButton.DoGetUpdateRect: TRectF;
begin
  // Room for the focus rectangle outside the bounds.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIFocusVisualMargin + 1, WinUIFocusVisualMargin + 1);
end;

procedure TCWSFMXButton.Paint;

  procedure FillRing(const ARect: TRectF; const AColor: TAlphaColor);
  begin
    DrawRoundRectBorder(Canvas, ARect, TCWSFMXCornerRadii.Uniform(WinUIButtonRenderRadius),
      TRectF.Create(WinUIButtonBorderWidth, WinUIButtonBorderWidth, WinUIButtonBorderWidth,
      WinUIButtonBorderWidth), TAlphaColors.Null, AColor, AbsoluteOpacity);
  end;

  { ControlElevationBorderBrush: Secondary on the first third of a 3 px band
    at the bottom (or top) edge, blending into Default at 3 px. }
  procedure ElevationRing(const ARect: TRectF; const ADefault, ASecondary: TAlphaColor;
    const AAtBottom: Boolean);
  var
    Path: TPathData;
    Radii: TCWSFMXCornerRadii;
    Inner: TRectF;
    H, Band: Single;
  begin
    H := ARect.Height;
    if H <= 0 then
      Exit;
    Band := WinUIButtonElevationHeight / H;
    Radii := TCWSFMXCornerRadii.Uniform(WinUIButtonRenderRadius).Fit(ARect.Size);
    Inner := ARect;
    Inner.Inflate(-WinUIButtonBorderWidth, -WinUIButtonBorderWidth);
    Path := TPathData.Create;
    try
      AddRoundRect(Path, ARect, Radii, True);
      if (Inner.Width > 0) and (Inner.Height > 0) then
        AddRoundRect(Path, Inner, TCWSFMXCornerRadii.Uniform(WinUIButtonRenderInnerRadius).Fit(Inner.Size),
          False);
      Canvas.Fill.Kind := TBrushKind.Gradient;
      Canvas.Fill.Gradient.Style := TGradientStyle.Linear;
      Canvas.Fill.Gradient.StartPosition.Point := TPointF.Create(0, 0);
      Canvas.Fill.Gradient.StopPosition.Point := TPointF.Create(0, 1);
      Canvas.Fill.Gradient.Points.Clear;
      if AAtBottom then
      begin
        TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := ADefault;
        TGradientPoint(Canvas.Fill.Gradient.Points[0]).Offset := 0;
        TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := ADefault;
        TGradientPoint(Canvas.Fill.Gradient.Points[1]).Offset := 1 - Band;
        TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := ASecondary;
        TGradientPoint(Canvas.Fill.Gradient.Points[2]).Offset := 1 - Band / 3;
        TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := ASecondary;
        TGradientPoint(Canvas.Fill.Gradient.Points[3]).Offset := 1;
      end
      else
      begin
        TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := ASecondary;
        TGradientPoint(Canvas.Fill.Gradient.Points[0]).Offset := 0;
        TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := ASecondary;
        TGradientPoint(Canvas.Fill.Gradient.Points[1]).Offset := Band / 3;
        TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := ADefault;
        TGradientPoint(Canvas.Fill.Gradient.Points[2]).Offset := Band;
        TGradientPoint(Canvas.Fill.Gradient.Points.Add).IntColor := ADefault;
        TGradientPoint(Canvas.Fill.Gradient.Points[3]).Offset := 1;
      end;
      Canvas.FillPath(Path, AbsoluteOpacity);
      Canvas.Fill.Kind := TBrushKind.Solid;
    finally
      Path.Free;
    end;
  end;

var
  Pal: TCWSFMXPalette;
  St: TCWSFMXButtonState;
  Style: TCWSFMXButtonStyle;
  Fill, Fore, RingDefault, RingSecondary: TAlphaColor;
  RingMode: TCWSFMXButtonRingMode;
  R, Inner, FocusR: TRectF;
begin
  Pal := Palette;
  St := VisualState;
  Style := EffectiveStyle;
  // A state change FMX did not report (EnabledChanged comes before
  // AbsoluteEnabled is updated): take the new background at once.
  if FFillValid and (StateFill(St) <> FFillTo) then
  begin
    FFillTo := StateFill(St);
    FFillFrom := FFillTo;
  end;
  Fill := CurrentFill;
  R := LocalRect;
  Inner := R;
  Inner.Inflate(-WinUIButtonBorderWidth, -WinUIButtonBorderWidth);

  // Border of the state.
  RingDefault := TAlphaColors.Null;
  RingSecondary := TAlphaColors.Null;
  RingMode := crmNone;
  case Style of
    cbsAccent:
      begin
        if St in [cbstNormal, cbstPointerOver] then
        begin
          RingDefault := Pal.ControlStrokeOnAccentDefault;
          RingSecondary := Pal.ControlStrokeOnAccentSecondary;
          RingMode := crmBottom;
        end;
        case St of
          cbstPressed: Fore := Pal.TextOnAccentFillSecondary;
          cbstDisabled: Fore := Pal.TextOnAccentFillDisabled;
        else
          Fore := Pal.TextOnAccentFillPrimary;
        end;
      end;
    cbsSubtle:
      case St of
        cbstPressed: Fore := Pal.TextFillSecondary;
        cbstDisabled: Fore := Pal.TextFillDisabled;
      else
        Fore := Pal.TextFillPrimary;
      end;
  else
    begin
      RingDefault := Pal.ControlStrokeDefault;
      if St in [cbstNormal, cbstPointerOver] then
      begin
        RingSecondary := Pal.ControlStrokeSecondary;
        if Pal.IsDark then
          RingMode := crmTop
        else
          RingMode := crmBottom;
      end
      else
        RingMode := crmFlat;
      case St of
        cbstPressed: Fore := Pal.TextFillSecondary;
        cbstDisabled: Fore := Pal.TextFillDisabled;
      else
        Fore := Pal.TextFillPrimary;
      end;
    end;
  end;

  Fore := StyleForeground(St, Fore);
  // Color overrides: one border color instead of the two WinUI tokens, and the
  // text color of TextColor (or the one that reads on FillColor).
  if TAlphaColorRec(FBorderColor).A > 0 then
  begin
    RingDefault := FBorderColor;
    RingSecondary := TAlphaColors.Null;
    RingMode := crmFlat;
  end;
  if OverrideForeground(St) <> TAlphaColors.Null then
    Fore := OverrideForeground(St);

  if FOpaqueFill then
  begin
    // The borders are translucent too: lay them on the fill of the button.
    if RingDefault <> TAlphaColors.Null then
      RingDefault := BlendOver(RingDefault, Fill);
    if RingSecondary <> TAlphaColors.Null then
      RingSecondary := BlendOver(RingSecondary, Fill);
  end;
  if PixelAligned then
    // 100 % scale on whole pixels: the exact WinUI pixels.
    DrawPixelElevationChrome(Canvas, FChrome, TPointF.Zero, Round(Width), Round(Height),
      Fill, RingDefault, RingSecondary, RingMode, Style <> cbsStandard, AbsoluteOpacity)
  else
    case Style of
      cbsAccent:
        begin
          // Background under the whole button, the border lies over it.
          DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIButtonRenderRadius),
            TRectF.Empty, Fill, TAlphaColors.Null, AbsoluteOpacity);
          if RingMode <> crmNone then
            ElevationRing(R, RingDefault, RingSecondary, True);
        end;
      cbsSubtle:
        DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIButtonRenderRadius),
          TRectF.Empty, Fill, TAlphaColors.Null, AbsoluteOpacity);
    else
      begin
        // Background inside the border (InnerBorderEdge).
        DrawRoundRectBorder(Canvas, Inner, TCWSFMXCornerRadii.Uniform(WinUIButtonRenderRadius -
          WinUIButtonBorderWidth), TRectF.Empty, Fill, TAlphaColors.Null, AbsoluteOpacity);
        if RingMode = crmFlat then
          FillRing(R, RingDefault)
        else
          ElevationRing(R, RingDefault, RingSecondary, RingMode = crmBottom);
      end;
    end;

  PaintContent(TRectF.Create(R.Left + WinUIButtonBorderWidth + WinUIButtonPaddingLeft,
    R.Top + WinUIButtonBorderWidth + WinUIButtonPaddingTop,
    R.Right - WinUIButtonBorderWidth - WinUIButtonPaddingRight,
    R.Bottom - WinUIButtonBorderWidth - WinUIButtonPaddingBottom), St, Fore);

  // Keyboard focus visual: 2 px outer + 1 px inner ring, 3 px outside.
  if IsFocused and FFocusVisual then
  begin
    FocusR := R;
    FocusR.Inflate(WinUIFocusVisualMargin, WinUIFocusVisualMargin);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIButtonCornerRadius +
      WinUIFocusVisualMargin), TRectF.Create(WinUIFocusPrimaryThickness, WinUIFocusPrimaryThickness,
      WinUIFocusPrimaryThickness, WinUIFocusPrimaryThickness), TAlphaColors.Null, Pal.FocusStrokeOuter,
      AbsoluteOpacity);
    FocusR.Inflate(-WinUIFocusPrimaryThickness, -WinUIFocusPrimaryThickness);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIButtonCornerRadius +
      WinUIFocusVisualMargin - WinUIFocusPrimaryThickness), TRectF.Create(WinUIFocusSecondaryThickness,
      WinUIFocusSecondaryThickness, WinUIFocusSecondaryThickness, WinUIFocusSecondaryThickness),
      TAlphaColors.Null, Pal.FocusStrokeInner, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXButton.PaintContent(const AContent: TRectF; const AState: TCWSFMXButtonState;
  const AForeground: TAlphaColor);
var
  TextR, IconR: TRectF;
  TextW: Single;
begin
  if HasIcon then
  begin
    IconLayout(AContent, IconR, TextR);
    PaintIcon(IconR, AState, AForeground);
    if (FText = '') or TextR.IsEmpty then
      Exit;
  end
  else
    TextR := AContent;
  // XAML layout rounding: the text block (its width rounded up) is centered
  // on whole pixels, the glyphs start on a pixel boundary.
  TextW := TextWidth;
  if TextW < TextR.Width then
  begin
    TextR.Left := TextR.Left + Round((TextR.Width - TextW) / 2);
    TextR.Right := TextR.Left + TextW;
  end;
  DrawWinUIText(Canvas, TextR, FText, WinUITextFontFamily, WinUIButtonFontSize, TFontWeight.Regular,
    AForeground, AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
end;

{ The pixel tables and the premultiplied color helpers live in
  CWSFMX.WinUI.Graphics, shared with the other 4 px WinUI controls. }
type
  TPremul = TCWSFMXPremul;


function TCWSFMXButton.PixelAligned: Boolean;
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

procedure TCWSFMXButton.DblClick;
begin
  inherited;
  { The second of two fast clicks reaches FMX as a double click, for which it
    sends no Click at all. A WinUI control answers every click, so the double
    click is passed on as the click it also is. }
  Click;
end;

procedure TCWSFMXButton.Click;
var
  Form: TFmxObject;
begin
  inherited;
  if FModalResult <> mrNone then
  begin
    Form := Root.GetObject;
    if Form is TCommonCustomForm then
      TCommonCustomForm(Form).ModalResult := FModalResult;
  end;
end;

procedure TCWSFMXButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  { The release of a double click never came: OnClick disabled the button or
    showed a modal window. FMX would still take this press for a part of that
    double click and send no Click. }
  if DoubleClick then
    inherited MouseUp(Button, Shift, X, Y);
  // Focus taken with the pointer: no focus rectangle (WinUI FocusState.Pointer).
  FPointerFocus := True;
  FFocusVisual := False;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  if Button = TMouseButton.mbLeft then
  begin
    FDown := True;
    StateChanged;
  end;
end;

procedure TCWSFMXButton.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FDown then
    StateChanged;
end;

procedure TCWSFMXButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FDown := False;
  inherited;
  StateChanged;
end;

procedure TCWSFMXButton.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if (Key = vkLeft) or (Key = vkRight) or (Key = vkUp) or (Key = vkDown) or (Key = vkTab) then
  begin
    if not FFocusVisual then
    begin
      FFocusVisual := True;
      Repaint;
    end;
  end;
  if ((Key = vkSpace) or (KeyChar = ' ')) and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    FKeyDown := True;
    StateChanged;
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if (Key = vkReturn) and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    Key := 0;
    if AbsoluteEnabled then
      Click;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXButton.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if FKeyDown and ((Key = vkSpace) or (KeyChar = ' ')) then
  begin
    FKeyDown := False;
    StateChanged;
    Key := 0;
    KeyChar := #0;
    if AbsoluteEnabled then
      Click;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXButton.DialogKey(var Key: Word; Shift: TShiftState);
begin
  if AbsoluteEnabled and ParentedVisible and (Shift * [ssAlt, ssCtrl] = []) and
    ((FDefault and (Key = vkReturn)) or (FCancel and (Key = vkEscape))) then
  begin
    Key := 0;
    Click;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXButton.DoMouseEnter;
begin
  inherited;
  StateChanged;
end;

procedure TCWSFMXButton.DoMouseLeave;
begin
  inherited;
  StateChanged;
end;

procedure TCWSFMXButton.DoEnter;
begin
  inherited;
  // Focus from the keyboard (Tab) shows the focus rectangle, focus from code
  // only after a key (LastInputWasKeyboard); focus taken with the pointer
  // (also when FMX moves it after MouseDown) never does.
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXButton.DoDeactivate;
begin
  { The form lost the activation (another application or a dialog came to the
    front). FMX calls DoExit here and DoEnter again from DoActivate when the
    form comes back; that is not a new focus, so the focus visual stays as it
    was - unless the user worked in the application meanwhile (a dialog
    closed with a click or a key): then it follows the last input
    (TCWSFMXActivationFocus). }
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXButton.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXButton.DoExit;
begin
  FKeyDown := False;
  inherited;
  StateChanged;
end;

procedure TCWSFMXButton.EnabledChanged;
begin
  inherited;
  if not AbsoluteEnabled then
  begin
    FDown := False;
    FKeyDown := False;
  end;
  StateChanged(False);
end;

end.
