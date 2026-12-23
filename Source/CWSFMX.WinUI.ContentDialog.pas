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

unit CWSFMX.WinUI.ContentDialog;

{ TCWSFMXContentDialog - WinUI 3 ContentDialog for FMX forms.

  A non-visual component (like TOpenDialog). ShowAsync / ShowModal put a
  smoke layer over the whole form and a dialog card in its center; the card
  follows the WinUI template from microsoft-ui-xaml
  (controls/dev/CommonStyles/ContentDialog_themeresources.xaml):

  - 320..548 dp wide (MaxWidth raises or lowers the limit), 184..756 dp high, 8 dp corners, 1 dp
    SurfaceStrokeColorDefault border, SolidBackgroundFillColorBase background;
  - top part (LayerFillColorAlt, CardStrokeColorDefault separator below it):
    24 dp padding, Title (20 px SemiBold, max 2 lines, 12 dp below it), the
    Content text (14 px, wrapped) and an optional ContentControl;
  - command space: 24 dp padding, Primary / Secondary / Close buttons in equal
    columns 8 dp apart (a single button takes the right half); the
    DefaultButton uses the accent style;
  - show: scale 1.05 -> 1.0 in 250 ms (cubic-bezier 0,0,0,1), opacity 0 -> 1
    in 83 ms; hide: scale 1.0 -> 1.05 in 167 ms, opacity 1 -> 0 in 83 ms.

  Keyboard: Tab cycles inside the dialog, Esc invokes the Close button (or
  closes the dialog with cdrNone), Enter invokes the DefaultButton.

  ContentControl: any control of the form (typically a hidden TLayout with
  check boxes, edits, ...). While the dialog is open it is moved into the
  dialog below the Content text (its Margins are respected, its width is
  stretched to the dialog), afterwards it goes back to its parent, position
  and visibility.

  On a TCWSFMXFormWinUI the smoke covers the title bar too, except the caption
  buttons: minimize, maximize and close stay usable, as in WinUI 3 apps.

  USAGE

  Drop the component on the form (palette page CWStudio_Forms), fill Title,
  Content and the button texts, then show it. An empty button text hides that
  button.

    Dlg.Title := 'Delete file?';
    Dlg.Content := 'This cannot be undone.';
    Dlg.PrimaryButtonText := 'Delete';
    Dlg.CloseButtonText := 'Cancel';
    Dlg.DefaultButton := cdbPrimary;
    Dlg.ShowAsync(
      procedure(const AResult: TCWSFMXContentDialogResult)
      begin
        if AResult = cdrPrimary then
          DeleteTheFile;
      end);

  ShowAsync returns at once and calls the handler after the dialog closed;
  ShowModal waits and returns the result (desktop only). Hide closes the open
  dialog, InvokeButton presses one from code, IsOpen tells whether it is up.
  OnClosing can keep the dialog open (ACancel := True).

  A dialog wider than WinUI allows (two lists side by side, a table):

    Dlg.MaxWidth := 880;

  The card still takes the width its content needs and never gets wider than
  the form.

  Colors. The dialog follows the palette of the form. For colors of its own:

    Dlg.AccentColor := TAlphaColors.Crimson;  // the primary button
    Dlg.TitleColor := $FFFF9A8C;
    Dlg.ContentColor := TAlphaColors.White;

  Each one is Null by default, which means the WinUI token of the palette. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.SysUtils,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Forms, FMX.Layouts,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator;

const
  // ContentDialog_themeresources.xaml
  WinUIContentDialogMinWidth = 320;
  WinUIContentDialogMaxWidth = 548; // default of MaxWidth
  WinUIContentDialogMinHeight = 184;
  WinUIContentDialogMaxHeight = 756;
  WinUIContentDialogPadding = WinUISpacingSections;
  WinUIContentDialogButtonSpacing = WinUISpacingControls;
  WinUIContentDialogTitleMargin = WinUISpacingHeader;
  WinUIContentDialogBorderWidth = 1;
  WinUIContentDialogCornerRadius = WinUIOverlayCornerRadius;    // OverlayCornerRadius
  WinUIContentDialogTitleFontSize = WinUITypeSubtitleSize;
  WinUIContentDialogContentFontSize = WinUIControlFontSize; // ControlContentThemeFontSize
  WinUIContentDialogTitleMaxLines = 2;
  // Button_themeresources.xaml (DefaultButtonStyle / AccentButtonStyle)
  WinUIDialogButtonHeight = WinUIControlHeight;
  WinUIDialogButtonCornerRadius = WinUIControlCornerRadius;     // ControlCornerRadius
  WinUIDialogButtonPaddingX = 11;
  WinUIDialogButtonFontSize = WinUIControlFontSize;

type
  /// <summary>Result of ShowAsync / ShowModal (WinUI ContentDialogResult).</summary>
  TCWSFMXContentDialogResult = (cdrNone, cdrPrimary, cdrSecondary);

  /// <summary>Button of the dialog (WinUI ContentDialogButton).</summary>
  TCWSFMXContentDialogButton = (cdbNone, cdbPrimary, cdbSecondary, cdbClose);

  TCWSFMXContentDialogState = (cdsHidden, cdsShowing, cdsOpen, cdsHiding);

  /// <summary>Primary / Secondary / Close button clicked. ACancel = True keeps
  /// the dialog open (WinUI ContentDialogButtonClickEventArgs.Cancel).</summary>
  TCWSFMXContentDialogButtonClickEvent = procedure(Sender: TObject; var ACancel: Boolean) of object;
  TCWSFMXContentDialogClosingEvent = procedure(Sender: TObject;
    const AResult: TCWSFMXContentDialogResult; var ACancel: Boolean) of object;
  TCWSFMXContentDialogClosedEvent = procedure(Sender: TObject;
    const AResult: TCWSFMXContentDialogResult) of object;
  TCWSFMXContentDialogResultProc = reference to procedure(const AResult: TCWSFMXContentDialogResult);

  TCWSFMXContentDialog = class;
  TCWSFMXContentDialogHost = class;

  /// <summary>Button of the command space (WinUI DefaultButtonStyle, or
  /// AccentButtonStyle for the default button).</summary>
  TCWSFMXContentDialogButtonControl = class(TControl)
  private
    [Weak] FHost: TCWSFMXContentDialogHost;
    FKind: TCWSFMXContentDialogButton;
    FText: string;
    FAccent: Boolean;
    FDown: Boolean;
    FKeyDown: Boolean;
    procedure SetText(const Value: string);
    procedure SetAccent(const Value: Boolean);
  protected
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure EnabledChanged; override;
  public
    constructor CreateButton(const AHost: TCWSFMXContentDialogHost; const AKind: TCWSFMXContentDialogButton);
    /// <summary>Width the button needs for its text.</summary>
    function DesiredWidth: Single;
    property Kind: TCWSFMXContentDialogButton read FKind;
    property Text: string read FText write SetText;
    property Accent: Boolean read FAccent write SetAccent;
  end;

  /// <summary>The dialog card (BackgroundElement of the WinUI template).</summary>
  TCWSFMXContentDialogCard = class(TControl)
  private
    [Weak] FHost: TCWSFMXContentDialogHost;
    FShadow: TCWSFMXBoxShadow;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>;
  protected
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
  public
    constructor CreateCard(const AHost: TCWSFMXContentDialogHost);
    destructor Destroy; override;
  end;

  /// <summary>Smoke layer over the whole form (LayoutRoot of the WinUI
  /// template). Created by ShowAsync, freed after the hide animation.</summary>
  TCWSFMXContentDialogHost = class(TControl, ICWSFMXPaletteClient)
  private
    [Weak] FDialog: TCWSFMXContentDialog;
    FCard: TCWSFMXContentDialogCard;
    FContentClip: TLayout;
    FButtons: array[TCWSFMXContentDialogButton] of TCWSFMXContentDialogButtonControl;
    FCardSize: TSizeF;
    FTopHeight: Single;      // top part (title + content), separator included
    FTitleHeight: Single;
    FTextHeight: Single;
    FHasCommands: Boolean;
    FCardScale: Single;
    FFocusVisual: Boolean;
    FPointerFocus: Boolean;
    FOverlayBar: TControl;          // TCWSFMXTitleBar (implementation uses)
    function CaptionButtonsRect: TRectF;
    function FormTitleBar: TControl;
    procedure SetCaptionOverlay(const AColor: TAlphaColor);
    procedure UpdateCaptionOverlay;
    procedure PlaceCard;
    procedure PlaceContentControl;
    function HandleKey(var Key: Word; const Shift: TShiftState; const AAfter: Boolean): Boolean;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure FreeNotification(AObject: TObject); override;
    procedure Paint; override;
    procedure Resize; override;
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    procedure AfterDialogKey(var Key: Word; Shift: TShiftState); override;
  public
    constructor CreateHost(const ADialog: TCWSFMXContentDialog; const AForm: TCommonCustomForm);
    destructor Destroy; override;
    function PointInObjectLocal(X, Y: Single): Boolean; override;
    /// <summary>Measures the texts and buttons and lays out the card.</summary>
    procedure UpdateLayout;
    procedure SetCardScale(const AScale: Single);
    function Palette: TCWSFMXPalette;
    property Dialog: TCWSFMXContentDialog read FDialog;
    property Card: TCWSFMXContentDialogCard read FCard;
    property ContentClip: TLayout read FContentClip;
    property CardSize: TSizeF read FCardSize;
    property TopHeight: Single read FTopHeight;
    property TitleHeight: Single read FTitleHeight;
    property TextHeight: Single read FTextHeight;
    property HasCommands: Boolean read FHasCommands;
    /// <summary>Keyboard focus rectangle visible (set after keyboard navigation).</summary>
    property FocusVisual: Boolean read FFocusVisual;
  end;

  /// <summary>WinUI 3 ContentDialog.</summary>
  TCWSFMXContentDialog = class(TComponent)
  private
    FTitle: string;
    FContent: string;
    FContentControl: TControl;
    FPrimaryButtonText: string;
    FSecondaryButtonText: string;
    FCloseButtonText: string;
    FDefaultButton: TCWSFMXContentDialogButton;
    FIsPrimaryButtonEnabled: Boolean;
    FIsSecondaryButtonEnabled: Boolean;
    FFullSizeDesired: Boolean;
    FMaxWidth: Integer;
    FAnimations: Boolean;
    { Color overrides (Null = the WinUI token of the palette). }
    FAccentColor: TAlphaColor;
    FTitleColor: TAlphaColor;
    FContentColor: TAlphaColor;
    FOnPrimaryButtonClick: TCWSFMXContentDialogButtonClickEvent;
    FOnSecondaryButtonClick: TCWSFMXContentDialogButtonClickEvent;
    FOnCloseButtonClick: TCWSFMXContentDialogButtonClickEvent;
    FOnOpened: TNotifyEvent;
    FOnClosing: TCWSFMXContentDialogClosingEvent;
    FOnClosed: TCWSFMXContentDialogClosedEvent;
    { Runtime state }
    FHost: TCWSFMXContentDialogHost;
    FForm: TCommonCustomForm;
    FState: TCWSFMXContentDialogState;
    FResult: TCWSFMXContentDialogResult;
    FResultProc: TCWSFMXContentDialogResultProc;
    FTimer: TCWSFMXAnimationTimer;
    FAnimStart: Double;
    FPrevFocus: TControl;
    { ContentControl state before ShowAsync }
    FSavedParent: TFmxObject;
    FSavedAlign: TAlignLayout;
    FSavedBounds: TRectF;
    FSavedVisible: Boolean;
    FContentAttached: Boolean;
    procedure SetTitle(const Value: string);
    procedure SetContent(const Value: string);
    procedure SetContentControl(const Value: TControl);
    procedure SetButtonText(const AIndex: Integer; const Value: string);
    procedure SetDefaultButton(const Value: TCWSFMXContentDialogButton);
    procedure SetButtonEnabled(const AIndex: Integer; const Value: Boolean);
    procedure SetFullSizeDesired(const Value: Boolean);
    procedure SetMaxWidth(const Value: Integer);
    procedure SetAccentColor(const Value: TAlphaColor);
    procedure SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
    procedure SetTitleColor(const Value: TAlphaColor);
    procedure SetContentColor(const Value: TAlphaColor);
    function FindForm: TCommonCustomForm;
    procedure AttachContentControl;
    procedure DetachContentControl;
    procedure MoveFocus(const AForward: Boolean);
    procedure FocusFirst;
    procedure FocusableControls(const AList: TList);
    procedure StartTimer;
    procedure TimerTick(Sender: TObject);
    procedure ApplyAnimation(const AElapsed: Double);
    procedure FinishShow;
    procedure FinishHide;
    procedure HostDestroyed;
    procedure Changed;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure DoClosed; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Shows the dialog over the form that owns the component (or the
    /// form of ContentControl, the active form) and returns at once.
    /// AOnResult is called after the dialog has closed.</summary>
    procedure ShowAsync(const AOnResult: TCWSFMXContentDialogResultProc = nil); overload;
    procedure ShowAsync(const AForm: TCommonCustomForm;
      const AOnResult: TCWSFMXContentDialogResultProc = nil); overload;
    /// <summary>Shows the dialog and waits until it is closed (a nested
    /// message loop; desktop platforms only).</summary>
    function ShowModal: TCWSFMXContentDialogResult; overload;
    function ShowModal(const AForm: TCommonCustomForm): TCWSFMXContentDialogResult; overload;
    /// <summary>Closes the dialog with cdrNone (OnClosing can cancel it).</summary>
    procedure Hide;
    /// <summary>Invokes a button as if it was clicked (the OnXxxButtonClick
    /// event can cancel it). Ignored for hidden or disabled buttons.</summary>
    procedure InvokeButton(const AButton: TCWSFMXContentDialogButton);
    /// <summary>True between ShowAsync and the end of the hide animation.</summary>
    function IsOpen: Boolean;
    property State: TCWSFMXContentDialogState read FState;
    property Result: TCWSFMXContentDialogResult read FResult;
    /// <summary>The smoke layer while the dialog is shown, otherwise nil.</summary>
    property Host: TCWSFMXContentDialogHost read FHost;
  published
    property Title: string read FTitle write SetTitle;
    /// <summary>Body text (word-wrapped).</summary>
    property Content: string read FContent write SetContent;
    /// <summary>Control shown below Content while the dialog is open.</summary>
    property ContentControl: TControl read FContentControl write SetContentControl;
    property PrimaryButtonText: string index 0 read FPrimaryButtonText write SetButtonText;
    property SecondaryButtonText: string index 1 read FSecondaryButtonText write SetButtonText;
    property CloseButtonText: string index 2 read FCloseButtonText write SetButtonText;
    property DefaultButton: TCWSFMXContentDialogButton read FDefaultButton write SetDefaultButton default cdbNone;
    property IsPrimaryButtonEnabled: Boolean index 0 read FIsPrimaryButtonEnabled write SetButtonEnabled default True;
    property IsSecondaryButtonEnabled: Boolean index 1 read FIsSecondaryButtonEnabled write SetButtonEnabled default True;
    /// <summary>Card stretched to the maximum height (WinUI FullSizeDesired).</summary>
    property FullSizeDesired: Boolean read FFullSizeDesired write SetFullSizeDesired default False;
    /// <summary>Largest width of the card in dp (WinUI ContentDialogMaxWidth,
    /// 548). The card takes the width its content needs up to this limit and is
    /// never wider than the form. Not less than WinUIContentDialogMinWidth.</summary>
    property MaxWidth: Integer read FMaxWidth write SetMaxWidth default WinUIContentDialogMaxWidth;
    /// <summary>Show / hide transitions.</summary>
    property Animations: Boolean read FAnimations write FAnimations default True;
    /// <summary>Accent color of this dialog only; Null (the default) takes the
    /// accent of the form. The primary button follows it, with the WinUI
    /// shades generated from the color.</summary>
    property AccentColor: TAlphaColor read FAccentColor write SetAccentColor
      default TAlphaColors.Null;
    /// <summary>Color of Title; Null = TextFillPrimary of the palette.</summary>
    property TitleColor: TAlphaColor read FTitleColor write SetTitleColor
      default TAlphaColors.Null;
    /// <summary>Color of Content; Null = TextFillPrimary of the palette.</summary>
    property ContentColor: TAlphaColor read FContentColor write SetContentColor
      default TAlphaColors.Null;
    property OnPrimaryButtonClick: TCWSFMXContentDialogButtonClickEvent read FOnPrimaryButtonClick write FOnPrimaryButtonClick;
    property OnSecondaryButtonClick: TCWSFMXContentDialogButtonClickEvent read FOnSecondaryButtonClick write FOnSecondaryButtonClick;
    property OnCloseButtonClick: TCWSFMXContentDialogButtonClickEvent read FOnCloseButtonClick write FOnCloseButtonClick;
    /// <summary>After the show animation.</summary>
    property OnOpened: TNotifyEvent read FOnOpened write FOnOpened;
    /// <summary>Before the dialog closes; ACancel = True keeps it open.</summary>
    property OnClosing: TCWSFMXContentDialogClosingEvent read FOnClosing write FOnClosing;
    /// <summary>After the hide animation.</summary>
    property OnClosed: TCWSFMXContentDialogClosedEvent read FOnClosed write FOnClosed;
  end;

/// <summary>Distances from the edges of a dialog card ACardWidth wide to its
/// ContentControl area: border and padding at the sides, title and text at the
/// top, padding and command space at the bottom. Used by the design-time
/// preview of TCWSFMXDialogForm.</summary>
function ContentDialogContentInsets(const ADialog: TCWSFMXContentDialog;
  const ACardWidth: Single): TRectF;

/// <summary>Paints a still dialog card (background, title, text, buttons) in
/// ACard, as the dialog looks when it is open. Design-time preview.</summary>
procedure PaintContentDialogPreview(const ACanvas: TCanvas; const ACard: TRectF;
  const ADialog: TCWSFMXContentDialog; const APalette: TCWSFMXPalette; const AOpacity: Single);

implementation

uses
  {$IFDEF MSWINDOWS}
  Winapi.Windows,
  {$ENDIF}
  System.Math, FMX.TextLayout,
  CWSFMX.WinUI.Form, CWSFMX.WinUI.TitleBar;

const
  ShowScaleMs = 250;     // ControlNormalAnimationDuration
  HideScaleMs = 167;     // ControlFastAnimationDuration
  FadeMs = 83;           // ControlFasterAnimationDuration
  StartScale = 1.05;

function NowMs: Double; inline;
begin
  // The shared animation clock: one frame time for all animations.
  Result := TCWSFMXAnimator.NowMs;
end;

function FastOutSlowIn(const T: Single): Single;
begin
  // ControlFastOutSlowInKeySpline = 0,0,0,1
  Result := CubicBezier(0, 0, 0, 1, T);
end;

function TitleFontFamily: string;
begin
  // 20 px text (Subtitle) uses the Display optical size of Segoe UI Variable.
  Result := WinUIFontFamilyForSize(WinUIContentDialogTitleFontSize);
end;

function NewLayout(const AText, AFamily: string; const ASize: Single; const AWeight: TFontWeight;
  const AWidth: Single; const AWrap: Boolean): TTextLayout;
begin
  Result := TTextLayoutManager.DefaultTextLayout.Create;
  Result.BeginUpdate;
  Result.MaxSize := TPointF.Create(IfThen(AWrap, Max(1, AWidth), 100000), 100000);
  Result.Text := AText;
  Result.WordWrap := AWrap;
  Result.Font.Family := AFamily;
  Result.Font.Size := ASize;
  Result.Font.StyleExt := TFontStyleExt.Create(AWeight);
  Result.EndUpdate;
end;

/// Height of AText wrapped to AWidth (at most AMaxLines lines when > 0).
function MeasureWrapped(const AText, AFamily: string; const ASize: Single; const AWeight: TFontWeight;
  const AWidth: Single; const AMaxLines: Integer): Single;
var
  Layout: TTextLayout;
  LineHeight: Single;
begin
  if AText = '' then
    Exit(0);
  Layout := NewLayout(AText, AFamily, ASize, AWeight, AWidth, True);
  try
    Result := Ceil(Layout.TextHeight);
  finally
    Layout.Free;
  end;
  if AMaxLines > 0 then
  begin
    Layout := NewLayout('Wg', AFamily, ASize, AWeight, 0, False);
    try
      LineHeight := Layout.TextHeight;
    finally
      Layout.Free;
    end;
    Result := Min(Result, Ceil(LineHeight * AMaxLines));
  end;
end;

/// Width of the longest line of AText (no wrapping).
function MeasureNatural(const AText, AFamily: string; const ASize: Single; const AWeight: TFontWeight): Single;
var
  Layout: TTextLayout;
begin
  if AText = '' then
    Exit(0);
  Layout := NewLayout(AText, AFamily, ASize, AWeight, 0, False);
  try
    Result := Ceil(Layout.TextWidth);
  finally
    Layout.Free;
  end;
end;

procedure DrawWrapped(const ACanvas: TCanvas; const ARect: TRectF; const AText, AFamily: string;
  const ASize: Single; const AWeight: TFontWeight; const AColor: TAlphaColor; const AOpacity: Single);
var
  Layout: TTextLayout;
begin
  if (AText = '') or (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  Layout := TTextLayoutManager.TextLayoutByCanvas(ACanvas.ClassType).Create(ACanvas);
  try
    Layout.BeginUpdate;
    Layout.TopLeft := ARect.TopLeft;
    Layout.MaxSize := TPointF.Create(ARect.Width, ARect.Height);
    Layout.Text := AText;
    Layout.WordWrap := True;
    Layout.Trimming := TTextTrimming.Word;
    Layout.HorizontalAlign := TTextAlign.Leading;
    Layout.VerticalAlign := TTextAlign.Leading;
    Layout.Font.Family := AFamily;
    Layout.Font.Size := ASize;
    Layout.Font.StyleExt := TFontStyleExt.Create(AWeight);
    Layout.Color := AColor;
    Layout.Opacity := AOpacity;
    Layout.EndUpdate;
    Layout.RenderLayout(ACanvas);
  finally
    Layout.Free;
  end;
end;

function IsChildOf(AObject: TFmxObject; const AParent: TFmxObject): Boolean;
begin
  while AObject <> nil do
  begin
    if AObject = AParent then
      Exit(True);
    AObject := AObject.Parent;
  end;
  Result := False;
end;

{ TCWSFMXContentDialogButtonControl }

constructor TCWSFMXContentDialogButtonControl.CreateButton(const AHost: TCWSFMXContentDialogHost;
  const AKind: TCWSFMXContentDialogButton);
begin
  inherited Create(nil);
  FHost := AHost;
  FKind := AKind;
  Stored := False;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  // Disabled colors come from the palette, not from FMX's DisabledOpacity.
  DisabledOpacity := 1;
  Height := WinUIDialogButtonHeight;
end;

function TCWSFMXContentDialogButtonControl.DesiredWidth: Single;
begin
  Result := MeasureNatural(FText, WinUITextFontFamily, WinUIDialogButtonFontSize, TFontWeight.Regular) +
    2 * WinUIDialogButtonPaddingX + 2;
end;

procedure TCWSFMXContentDialogButtonControl.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    Repaint;
  end;
end;

procedure TCWSFMXContentDialogButtonControl.SetAccent(const Value: Boolean);
begin
  if FAccent <> Value then
  begin
    FAccent := Value;
    Repaint;
  end;
end;

function TCWSFMXContentDialogButtonControl.DoGetUpdateRect: TRectF;
begin
  // Room for the focus rectangle (3 dp outside the bounds).
  Result := inherited DoGetUpdateRect;
  Result.Inflate(4, 4);
end;

procedure TCWSFMXContentDialogButtonControl.Paint;
var
  Pal: TCWSFMXPalette;
  Fill, Stroke, BottomStroke, Fore: TAlphaColor;
  R, FocusR: TRectF;
  Pressed, Hover: Boolean;
  State: TCanvasSaveState;
begin
  if FHost = nil then
    Exit;
  Pal := FHost.Palette;
  Pressed := (FDown and IsMouseOver) or FKeyDown;
  Hover := IsMouseOver or FDown;
  if FAccent then
  begin
    if not AbsoluteEnabled then
    begin
      Fill := Pal.AccentFillDisabled;
      Fore := Pal.TextOnAccentFillDisabled;
      Stroke := TAlphaColors.Null;
      BottomStroke := TAlphaColors.Null;
    end
    else if Pressed then
    begin
      Fill := Pal.AccentFillTertiary;
      Fore := Pal.TextOnAccentFillSecondary;
      Stroke := TAlphaColors.Null;
      BottomStroke := TAlphaColors.Null;
    end
    else
    begin
      if Hover then
        Fill := Pal.AccentFillSecondary
      else
        Fill := Pal.AccentFillDefault;
      Fore := Pal.TextOnAccentFillPrimary;
      // AccentControlElevationBorderBrush
      Stroke := Pal.ControlStrokeOnAccentDefault;
      BottomStroke := Pal.ControlStrokeOnAccentSecondary;
    end;
  end
  else
  begin
    if not AbsoluteEnabled then
    begin
      Fill := Pal.ControlFillDisabled;
      Fore := Pal.TextFillDisabled;
      Stroke := Pal.ControlStrokeDefault;
      BottomStroke := Stroke;
    end
    else if Pressed then
    begin
      Fill := Pal.ControlFillTertiary;
      Fore := Pal.TextFillSecondary;
      Stroke := Pal.ControlStrokeDefault;
      BottomStroke := Stroke;
    end
    else
    begin
      if Hover then
        Fill := Pal.ControlFillSecondary
      else
        Fill := Pal.ControlFillDefault;
      Fore := Pal.TextFillPrimary;
      // ControlElevationBorderBrush
      Stroke := Pal.ControlStrokeDefault;
      BottomStroke := Pal.ControlStrokeSecondary;
    end;
  end;

  R := LocalRect;
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIDialogButtonCornerRadius),
    TRectF.Create(1, 1, 1, 1), Fill, Stroke, AbsoluteOpacity);
  // Elevation border: darker bottom edge.
  if (BottomStroke <> Stroke) and (TAlphaColorRec(BottomStroke).A > 0) then
  begin
    State := Canvas.SaveState;
    try
      Canvas.IntersectClipRect(TRectF.Create(R.Left, R.Bottom - 1, R.Right, R.Bottom));
      DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIDialogButtonCornerRadius),
        TRectF.Create(1, 1, 1, 1), TAlphaColors.Null, BottomStroke, AbsoluteOpacity);
    finally
      Canvas.RestoreState(State);
    end;
  end;

  DrawWinUIText(Canvas, TRectF.Create(R.Left + WinUIDialogButtonPaddingX, R.Top,
    R.Right - WinUIDialogButtonPaddingX, R.Bottom - 1), FText, WinUITextFontFamily,
    WinUIDialogButtonFontSize, TFontWeight.Regular, Fore, AbsoluteOpacity, TTextAlign.Center);

  // Keyboard focus visual: 2 dp outer + 1 dp inner ring, 3 dp outside.
  if IsFocused and FHost.FocusVisual then
  begin
    FocusR := R;
    FocusR.Inflate(3, 3);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIDialogButtonCornerRadius + 3),
      TRectF.Create(2, 2, 2, 2), TAlphaColors.Null, Pal.FocusStrokeOuter, AbsoluteOpacity);
    FocusR.Inflate(-2, -2);
    DrawRoundRectBorder(Canvas, FocusR, TCWSFMXCornerRadii.Uniform(WinUIDialogButtonCornerRadius + 1),
      TRectF.Create(1, 1, 1, 1), TAlphaColors.Null, Pal.FocusStrokeInner, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXContentDialogButtonControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if FHost <> nil then
  begin
    // Focus taken with the pointer: no focus rectangle (WinUI FocusState.Pointer).
    FHost.FPointerFocus := True;
    FHost.FFocusVisual := False;
  end;
  try
    inherited;
  finally
    if FHost <> nil then
      FHost.FPointerFocus := False;
  end;
  if Button = TMouseButton.mbLeft then
  begin
    FDown := True;
    Repaint;
  end;
end;

procedure TCWSFMXContentDialogButtonControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasDown: Boolean;
begin
  WasDown := FDown;
  FDown := False;
  inherited;
  Repaint;
  if WasDown and (Button = TMouseButton.mbLeft) and LocalRect.Contains(TPointF.Create(X, Y)) and
    AbsoluteEnabled and (FHost <> nil) and (FHost.Dialog <> nil) then
    FHost.Dialog.InvokeButton(FKind);
end;

procedure TCWSFMXContentDialogButtonControl.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Candidates: TArray<TFmxObject>;
  Kind: TCWSFMXContentDialogButton;
  Target: TFmxObject;
begin
  if (FHost <> nil) and ((Key = vkLeft) or (Key = vkRight) or (Key = vkUp) or (Key = vkDown)) then
  begin
    FHost.FFocusVisual := True;
    // WinUI: the CommandSpace grid of the dialog has XYFocusKeyboardNavigation
    // Enabled, so the arrows move the focus between the buttons.
    if Shift * [ssShift, ssAlt, ssCtrl] = [] then
    begin
      Candidates := nil;
      for Kind := Low(TCWSFMXContentDialogButton) to High(TCWSFMXContentDialogButton) do
        if (FHost.FButtons[Kind] <> nil) and FHost.FButtons[Kind].Visible and
          FHost.FButtons[Kind].AbsoluteEnabled and FHost.FButtons[Kind].CanFocus then
          Candidates := Candidates + [FHost.FButtons[Kind]];
      Target := XYFocusFindTarget(Self, Candidates, Key);
      if Target <> nil then
        TControl(Target).SetFocus;
      Key := 0;
      Exit;
    end;
  end;
  if ((Key = vkSpace) or (KeyChar = ' ')) and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    FKeyDown := True;
    Repaint;
    Key := 0;
    KeyChar := #0;
    Exit;
  end;
  if (Key = vkReturn) and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    Key := 0;
    if AbsoluteEnabled and (FHost <> nil) and (FHost.Dialog <> nil) then
      FHost.Dialog.InvokeButton(FKind);
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXContentDialogButtonControl.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if FKeyDown and ((Key = vkSpace) or (KeyChar = ' ')) then
  begin
    FKeyDown := False;
    Repaint;
    Key := 0;
    KeyChar := #0;
    if AbsoluteEnabled and (FHost <> nil) and (FHost.Dialog <> nil) then
      FHost.Dialog.InvokeButton(FKind);
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXContentDialogButtonControl.DoMouseEnter;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXContentDialogButtonControl.DoMouseLeave;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXContentDialogButtonControl.DoEnter;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXContentDialogButtonControl.DoExit;
begin
  FKeyDown := False;
  inherited;
  Repaint;
end;

procedure TCWSFMXContentDialogButtonControl.EnabledChanged;
begin
  inherited;
  Repaint;
end;

{ TCWSFMXContentDialogCard }

constructor TCWSFMXContentDialogCard.CreateCard(const AHost: TCWSFMXContentDialogHost);
begin
  inherited Create(nil);
  FHost := AHost;
  Stored := False;
  HitTest := True;
  ClipChildren := False;
  FShadow := TCWSFMXBoxShadow.Create;
end;

destructor TCWSFMXContentDialogCard.Destroy;
begin
  FShadow.Free;
  inherited;
end;

function TCWSFMXContentDialogCard.ShadowLayers: TArray<TCWSFMXShadowLayer>;
begin
  Result := WinUIDialogShadow((FHost <> nil) and FHost.Palette.IsDark);
end;

function TCWSFMXContentDialogCard.DoGetUpdateRect: TRectF;
var
  E: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  // The shadow paints outside the card; the update rect is absolute, so
  // the extent is scaled like the card.
  E := TCWSFMXBoxShadow.Extent(ShadowLayers);
  Result.Inflate(E.Left * AbsoluteScale.X, E.Top * AbsoluteScale.Y,
    E.Right * AbsoluteScale.X, E.Bottom * AbsoluteScale.Y);
end;

procedure TCWSFMXContentDialogCard.Paint;
var
  Pal: TCWSFMXPalette;
  R, Top, TextR: TRectF;
  Inner: Single;
  BottomRadius: Single;
  Dialog: TCWSFMXContentDialog;
  State: TCanvasSaveState;

  /// <summary>AOverride when it is set, otherwise the WinUI token.</summary>
  function Override(const AOverride, AToken: TAlphaColor): TAlphaColor;
  begin
    if TAlphaColorRec(AOverride).A > 0 then
      Result := AOverride
    else
      Result := AToken;
  end;

begin
  if (FHost = nil) or (FHost.Dialog = nil) then
    Exit;
  Pal := FHost.Palette;
  Dialog := FHost.Dialog;
  R := LocalRect;

  // Dialog elevation shadow: real Gaussian blur, cached per size.
  FShadow.Draw(Canvas, R, WinUIContentDialogCornerRadius, ShadowLayers, AbsoluteOpacity);

  // Background + border (ContentDialogBackground / ContentDialogBorderBrush).
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIContentDialogCornerRadius),
    TRectF.Create(1, 1, 1, 1), Pal.SolidBackgroundFillBase,
    Pal.SurfaceStrokeDefault, AbsoluteOpacity);

  // Top overlay with the separator (ContentDialogTopOverlay / SeparatorBorderBrush).
  Inner := WinUIContentDialogCornerRadius - WinUIContentDialogBorderWidth;
  if FHost.HasCommands then
    BottomRadius := 0
  else
    BottomRadius := Inner;
  Top := TRectF.Create(R.Left + 1, R.Top + 1, R.Right - 1, R.Top + 1 + FHost.TopHeight);
  if FHost.HasCommands then
    DrawRoundRectBorder(Canvas, Top, TCWSFMXCornerRadii.Create(Inner, Inner, 0, 0),
      TRectF.Create(0, 0, 0, 1), Pal.LayerFillAlt, Pal.CardStrokeDefault, AbsoluteOpacity)
  else
    DrawRoundRectBorder(Canvas, Top, TCWSFMXCornerRadii.Create(Inner, Inner, BottomRadius, BottomRadius),
      TRectF.Create(0, 0, 0, 0), Pal.LayerFillAlt, TAlphaColors.Null, AbsoluteOpacity);

  // Title and content text, clipped to the top part (ScrollViewer without scrolling).
  State := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(Top);
    TextR := TRectF.Create(Top.Left + WinUIContentDialogPadding, Top.Top + WinUIContentDialogPadding,
      Top.Right - WinUIContentDialogPadding, Top.Top + WinUIContentDialogPadding + FHost.TitleHeight);
    DrawWrapped(Canvas, TextR, Dialog.Title, TitleFontFamily, WinUIContentDialogTitleFontSize,
      TFontWeight.Semibold, Override(Dialog.TitleColor, Pal.TextFillPrimary), AbsoluteOpacity);
    if FHost.TitleHeight > 0 then
      TextR.Top := TextR.Bottom + WinUIContentDialogTitleMargin;
    TextR.Bottom := TextR.Top + FHost.TextHeight;
    DrawWrapped(Canvas, TextR, Dialog.Content, WinUITextFontFamily, WinUIContentDialogContentFontSize,
      TFontWeight.Regular, Override(Dialog.ContentColor, Pal.TextFillPrimary), AbsoluteOpacity);
  finally
    Canvas.RestoreState(State);
  end;
end;

{ TCWSFMXContentDialogHost }

constructor TCWSFMXContentDialogHost.CreateHost(const ADialog: TCWSFMXContentDialog;
  const AForm: TCommonCustomForm);
var
  Kind: TCWSFMXContentDialogButton;
begin
  inherited Create(nil);
  FDialog := ADialog;
  Stored := False;
  HitTest := True;
  FCardScale := 1;
  FCard := TCWSFMXContentDialogCard.CreateCard(Self);
  FCard.Parent := Self;
  FContentClip := TLayout.Create(nil);
  FContentClip.Stored := False;
  FContentClip.ClipChildren := True;
  FContentClip.HitTest := False;
  FContentClip.Parent := FCard;
  // Tab order: content first, then Primary, Secondary, Close.
  for Kind := cdbPrimary to cdbClose do
  begin
    FButtons[Kind] := TCWSFMXContentDialogButtonControl.CreateButton(Self, Kind);
    FButtons[Kind].Parent := FCard;
  end;
  Parent := AForm;
  Align := TAlignLayout.Contents;
  BringToFront;
end;

destructor TCWSFMXContentDialogHost.Destroy;
begin
  SetCaptionOverlay(TAlphaColors.Null);
  if FDialog <> nil then
    FDialog.HostDestroyed;
  FDialog := nil;
  inherited;
end;

function TCWSFMXContentDialogHost.Palette: TCWSFMXPalette;
begin
  Result := FindPalette(Self);
  // AccentColor of the dialog replaces the accent of the form inside it.
  if (FDialog <> nil) and (TAlphaColorRec(FDialog.AccentColor).A > 0) then
    Result := TCWSFMXPalette.ForMode(Result.IsDark,
      TCWSFMXAccentColors.FromColor(FDialog.AccentColor));
end;

procedure TCWSFMXContentDialogHost.PaletteChanged;
begin
  Repaint;
  FCard.Repaint;
  UpdateCaptionOverlay;
end;

function TCWSFMXContentDialogHost.FormTitleBar: TControl;
begin
  Result := nil;
  if (Root <> nil) and (Root.GetObject is TCWSFMXFormWinUI) then
    Result := TCWSFMXFormWinUI(Root.GetObject).TitleBar;
  if (Result <> nil) and (not Result.Visible or TCWSFMXTitleBar(Result).HostHidden) then
    Result := nil;
end;

procedure TCWSFMXContentDialogHost.SetCaptionOverlay(const AColor: TAlphaColor);
var
  Bar: TControl;
begin
  // The smoke under the caption buttons is painted by the title bar, below
  // the buttons: they stay bright and usable, as the system caption buttons
  // over a WinUI ContentDialog.
  if TAlphaColorRec(AColor).A = 0 then
    Bar := nil
  else
    Bar := FormTitleBar;
  if (FOverlayBar <> nil) and (FOverlayBar <> Bar) then
  begin
    TCWSFMXTitleBar(FOverlayBar).CaptionOverlay := TAlphaColors.Null;
    FOverlayBar.RemoveFreeNotify(Self);
    FOverlayBar := nil;
  end;
  if Bar = nil then
    Exit;
  if FOverlayBar = nil then
  begin
    FOverlayBar := Bar;
    FOverlayBar.AddFreeNotify(Self);
  end;
  TCWSFMXTitleBar(FOverlayBar).CaptionOverlay := AColor;
end;

procedure TCWSFMXContentDialogHost.UpdateCaptionOverlay;
var
  Overlay: TAlphaColor;
begin
  // The same smoke, faded like this layer, under the caption buttons. Not
  // from Paint: a repaint requested while painting can get lost.
  Overlay := Palette.SmokeFillDefault;
  TAlphaColorRec(Overlay).A := Round(TAlphaColorRec(Overlay).A * EnsureRange(Opacity, 0, 1));
  if not Visible or CaptionButtonsRect.IsEmpty then
    Overlay := TAlphaColors.Null;
  SetCaptionOverlay(Overlay);
end;

procedure TCWSFMXContentDialogHost.FreeNotification(AObject: TObject);
begin
  inherited;
  if AObject = FOverlayBar then
    FOverlayBar := nil;
end;

function TCWSFMXContentDialogHost.CaptionButtonsRect: TRectF;
var
  Form: TCWSFMXFormWinUI;
  Bar: TCWSFMXTitleBar;

  procedure Add(const AButton: TControl);
  var
    B: TRectF;
  begin
    if (AButton = nil) or not AButton.Visible then
      Exit;
    B := AbsoluteToLocal(AButton.AbsoluteRect);
    if Result.IsEmpty then
      Result := B
    else
      Result := TRectF.Union(Result, B);
  end;

begin
  Result := TRectF.Empty;
  if (Root = nil) or not (Root.GetObject is TCWSFMXFormWinUI) then
    Exit;
  Form := TCWSFMXFormWinUI(Root.GetObject);
  Bar := Form.TitleBar;
  if (Bar = nil) or not Bar.Visible or Bar.HostHidden then
    Exit;
  Add(Bar.MinimizeButton);
  Add(Bar.MaximizeButton);
  Add(Bar.CloseButton);
end;

function TCWSFMXContentDialogHost.PointInObjectLocal(X, Y: Single): Boolean;
begin
  Result := inherited PointInObjectLocal(X, Y);
  // The caption buttons stay usable under the smoke.
  if Result and CaptionButtonsRect.Contains(TPointF.Create(X, Y)) then
    Result := False;
end;

procedure TCWSFMXContentDialogHost.Paint;
var
  Path: TPathData;
  Hole: TRectF;
begin
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := Palette.SmokeFillDefault;
  Hole := CaptionButtonsRect;
  if Hole.IsEmpty then
    Canvas.FillRect(LocalRect, 0, 0, [], AbsoluteOpacity)
  else
  begin
    Path := TPathData.Create;
    try
      AddRoundRect(Path, LocalRect, TCWSFMXCornerRadii.Uniform(0), True);
      AddRoundRect(Path, Hole, TCWSFMXCornerRadii.Uniform(0), False);
      Canvas.FillPath(Path, AbsoluteOpacity);
    finally
      Path.Free;
    end;
  end;
end;

procedure TCWSFMXContentDialogHost.Resize;
begin
  inherited;
  UpdateLayout;
  UpdateCaptionOverlay;
end;

procedure TCWSFMXContentDialogHost.UpdateLayout;
var
  D: TCWSFMXContentDialog;
  Shown: array[TCWSFMXContentDialogButton] of Boolean;
  Kind: TCWSFMXContentDialogButton;
  VisibleCount: Integer;
  AvailW, AvailH, MaxW, MaxH, W, H, InnerW, Need, ButtonW, ControlW, ControlH, ColW, Y: Single;
  Columns: Integer;
  Col: array[TCWSFMXContentDialogButton] of Integer;
  Ctrl: TControl;

  function ColumnX(const AColumn: Integer): Single;
  begin
    // Grid columns: 0 = Primary, 2 = Secondary, 4 = Close (stars), 1 / 3 spacers.
    if Columns = 3 then
      Result := 1 + WinUIContentDialogPadding + (AColumn div 2) * (ColW + WinUIContentDialogButtonSpacing)
    else if AColumn = 0 then
      Result := 1 + WinUIContentDialogPadding
    else
      Result := 1 + WinUIContentDialogPadding + ColW + WinUIContentDialogButtonSpacing;
  end;

begin
  D := FDialog;
  if (D = nil) or (Width <= 0) or (Height <= 0) then
    Exit;

  Shown[cdbNone] := False;
  Shown[cdbPrimary] := D.PrimaryButtonText <> '';
  Shown[cdbSecondary] := D.SecondaryButtonText <> '';
  Shown[cdbClose] := D.CloseButtonText <> '';
  VisibleCount := Ord(Shown[cdbPrimary]) + Ord(Shown[cdbSecondary]) + Ord(Shown[cdbClose]);
  FHasCommands := VisibleCount > 0;

  for Kind := cdbPrimary to cdbClose do
  begin
    FButtons[Kind].Visible := Shown[Kind];
    FButtons[Kind].Accent := D.DefaultButton = Kind;
  end;
  FButtons[cdbPrimary].Text := D.PrimaryButtonText;
  FButtons[cdbSecondary].Text := D.SecondaryButtonText;
  FButtons[cdbClose].Text := D.CloseButtonText;
  FButtons[cdbPrimary].Enabled := D.IsPrimaryButtonEnabled;
  FButtons[cdbSecondary].Enabled := D.IsSecondaryButtonEnabled;

  // ButtonsVisibilityStates of the template.
  Col[cdbPrimary] := 0;
  Col[cdbSecondary] := 0;
  Col[cdbClose] := 4;
  if VisibleCount = 3 then
  begin
    Columns := 3;
    Col[cdbSecondary] := 2;
  end
  else
  begin
    Columns := 2;
    if VisibleCount = 1 then
    begin
      Col[cdbPrimary] := 4;
      Col[cdbSecondary] := 4;
    end
    else if Shown[cdbPrimary] and Shown[cdbSecondary] then
      Col[cdbSecondary] := 4;
  end;

  // Width: desired size of the content, clamped to MinWidth..MaxWidth and the window.
  AvailW := Width;
  AvailH := Height;
  MaxW := Min(D.MaxWidth, AvailW);
  MaxH := Min(WinUIContentDialogMaxHeight, AvailH);
  Need := Max(MeasureNatural(D.Title, TitleFontFamily, WinUIContentDialogTitleFontSize, TFontWeight.Semibold),
    MeasureNatural(D.Content, WinUITextFontFamily, WinUIContentDialogContentFontSize, TFontWeight.Regular));
  Ctrl := D.ContentControl;
  ControlW := 0;
  ControlH := 0;
  if D.FContentAttached and (Ctrl <> nil) then
  begin
    ControlW := D.FSavedBounds.Width + Ctrl.Margins.Left + Ctrl.Margins.Right;
    ControlH := D.FSavedBounds.Height + Ctrl.Margins.Top + Ctrl.Margins.Bottom;
  end;
  Need := Max(Need, ControlW) + 2 * WinUIContentDialogPadding + 2 * WinUIContentDialogBorderWidth;
  if FHasCommands then
  begin
    ButtonW := 0;
    for Kind := cdbPrimary to cdbClose do
      if Shown[Kind] then
        ButtonW := Max(ButtonW, FButtons[Kind].DesiredWidth);
    Need := Max(Need, Columns * ButtonW + (Columns - 1) * WinUIContentDialogButtonSpacing +
      2 * WinUIContentDialogPadding + 2 * WinUIContentDialogBorderWidth);
  end;
  W := Min(Max(Ceil(Need), WinUIContentDialogMinWidth), MaxW);
  InnerW := Max(0, W - 2 * WinUIContentDialogBorderWidth - 2 * WinUIContentDialogPadding);

  FTitleHeight := MeasureWrapped(D.Title, TitleFontFamily, WinUIContentDialogTitleFontSize,
    TFontWeight.Semibold, InnerW, WinUIContentDialogTitleMaxLines);
  FTextHeight := MeasureWrapped(D.Content, WinUITextFontFamily, WinUIContentDialogContentFontSize,
    TFontWeight.Regular, InnerW, 0);

  FTopHeight := 2 * WinUIContentDialogPadding + FTitleHeight + FTextHeight + ControlH;
  if FTitleHeight > 0 then
    FTopHeight := FTopHeight + WinUIContentDialogTitleMargin;
  if FHasCommands then
    FTopHeight := FTopHeight + 1; // separator
  H := 2 * WinUIContentDialogBorderWidth + FTopHeight;
  if FHasCommands then
    H := H + 2 * WinUIContentDialogPadding + WinUIDialogButtonHeight;
  if D.FullSizeDesired then
    H := MaxH
  else
    H := Min(Max(Ceil(H), WinUIContentDialogMinHeight), MaxH);
  // The top row is "*": it takes the space left by the command row.
  if FHasCommands then
    FTopHeight := H - 2 * WinUIContentDialogBorderWidth - 2 * WinUIContentDialogPadding - WinUIDialogButtonHeight
  else
    FTopHeight := H - 2 * WinUIContentDialogBorderWidth;
  FTopHeight := Max(0, FTopHeight);

  FCardSize := TSizeF.Create(W, H);
  FCard.SetSize(W, H);

  // Command space.
  if FHasCommands then
  begin
    ColW := (InnerW - (Columns - 1) * WinUIContentDialogButtonSpacing) / Columns;
    Y := H - WinUIContentDialogBorderWidth - WinUIContentDialogPadding - WinUIDialogButtonHeight;
    for Kind := cdbPrimary to cdbClose do
      if Shown[Kind] then
        FButtons[Kind].SetBounds(ColumnX(Col[Kind]), Y, ColW, WinUIDialogButtonHeight);
  end;

  // Clip area of the content control: the top part.
  FContentClip.SetBounds(WinUIContentDialogBorderWidth, WinUIContentDialogBorderWidth,
    Max(0, W - 2 * WinUIContentDialogBorderWidth), Max(0, FTopHeight - Ord(FHasCommands)));
  PlaceContentControl;
  PlaceCard;
  Repaint;
end;

procedure TCWSFMXContentDialogHost.PlaceContentControl;
var
  Ctrl: TControl;
  Y: Single;
begin
  if (FDialog = nil) or not FDialog.FContentAttached then
    Exit;
  Ctrl := FDialog.ContentControl;
  if (Ctrl = nil) or (Ctrl.Parent <> FContentClip) then
    Exit;
  Y := WinUIContentDialogPadding + FTitleHeight + FTextHeight;
  if FTitleHeight > 0 then
    Y := Y + WinUIContentDialogTitleMargin;
  Ctrl.SetBounds(WinUIContentDialogPadding + Ctrl.Margins.Left, Y + Ctrl.Margins.Top,
    Max(0, FContentClip.Width - 2 * WinUIContentDialogPadding - Ctrl.Margins.Left - Ctrl.Margins.Right),
    FDialog.FSavedBounds.Height);
end;

procedure TCWSFMXContentDialogHost.PlaceCard;
var
  W, H: Single;
begin
  // Scale around the center (FMX scales around the top left corner).
  W := FCardSize.Width;
  H := FCardSize.Height;
  FCard.Scale.Point := TPointF.Create(FCardScale, FCardScale);
  FCard.Position.Point := TPointF.Create(Round((Width - W) / 2) + W * (1 - FCardScale) / 2,
    Round((Height - H) / 2) + H * (1 - FCardScale) / 2);
end;

procedure TCWSFMXContentDialogHost.SetCardScale(const AScale: Single);
begin
  if not SameValue(FCardScale, AScale, 0.0001) then
  begin
    FCardScale := AScale;
    PlaceCard;
  end;
end;

function TCWSFMXContentDialogHost.HandleKey(var Key: Word; const Shift: TShiftState;
  const AAfter: Boolean): Boolean;
var
  Focused: TFmxObject;
begin
  { The form passes a dialog key first to DialogKey of its children (before
    it moves the focus with Tab and before the focused control gets KeyDown),
    then to AfterDialogKey when the focused control did not use it. }
  Result := False;
  if (FDialog = nil) or not (FDialog.State in [cdsShowing, cdsOpen]) or
    (Shift * [ssAlt, ssCtrl, ssCommand] <> []) then
    Exit;
  if Key = vkTab then
  begin
    Key := 0;
    FDialog.MoveFocus(not (ssShift in Shift));
    Exit(True);
  end;
  if Key = vkEscape then
  begin
    Key := 0;
    if FDialog.CloseButtonText <> '' then
      FDialog.InvokeButton(cdbClose)
    else
      FDialog.Hide;
    Exit(True);
  end;
  if Key = vkReturn then
  begin
    Focused := nil;
    if (Root <> nil) and (Root.GetObject is TCommonCustomForm) and
      (TCommonCustomForm(Root.GetObject).Focused <> nil) then
      Focused := TCommonCustomForm(Root.GetObject).Focused.GetObject;
    // Enter on a dialog button presses that button.
    if (Focused is TCWSFMXContentDialogButtonControl) and
      (TCWSFMXContentDialogButtonControl(Focused).FHost = Self) then
    begin
      Key := 0;
      FDialog.InvokeButton(TCWSFMXContentDialogButtonControl(Focused).Kind);
      Exit(True);
    end;
    // Otherwise the default button, after the focused control had its chance.
    if AAfter and (FDialog.DefaultButton <> cdbNone) then
    begin
      Key := 0;
      FDialog.InvokeButton(FDialog.DefaultButton);
      Exit(True);
    end;
  end;
end;

procedure TCWSFMXContentDialogHost.DialogKey(var Key: Word; Shift: TShiftState);
begin
  if not HandleKey(Key, Shift, False) then
    inherited;
end;

procedure TCWSFMXContentDialogHost.AfterDialogKey(var Key: Word; Shift: TShiftState);
begin
  if not HandleKey(Key, Shift, True) then
    inherited;
end;

{ TCWSFMXContentDialog }

constructor TCWSFMXContentDialog.Create(AOwner: TComponent);
begin
  inherited;
  FIsPrimaryButtonEnabled := True;
  FIsSecondaryButtonEnabled := True;
  FAnimations := True;
  FMaxWidth := WinUIContentDialogMaxWidth;
end;

destructor TCWSFMXContentDialog.Destroy;
begin
  FreeAndNil(FTimer);
  if FHost <> nil then
  begin
    DetachContentControl;
    FHost.FDialog := nil;
    FreeAndNil(FHost);
  end;
  SetContentControl(nil);
  if FPrevFocus <> nil then
    FPrevFocus.RemoveFreeNotification(Self);
  inherited;
end;

procedure TCWSFMXContentDialog.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if Operation = opRemove then
  begin
    if AComponent = FContentControl then
    begin
      FContentControl := nil;
      FContentAttached := False;
    end;
    if AComponent = FPrevFocus then
      FPrevFocus := nil;
    if AComponent = FSavedParent then
      FSavedParent := nil;
    if AComponent = FForm then
    begin
      FForm := nil;
    end;
  end;
end;

procedure TCWSFMXContentDialog.SetAccentColor(const Value: TAlphaColor);
begin
  if FAccentColor <> Value then
  begin
    FAccentColor := Value;
    // The buttons of the dialog cache the palette they painted with.
    if FHost <> nil then
    begin
      NotifyPaletteClients(FHost);
      FHost.Repaint;
    end;
  end;
end;

procedure TCWSFMXContentDialog.SetColorOverride(var AField: TAlphaColor; const Value: TAlphaColor);
begin
  if AField <> Value then
  begin
    AField := Value;
    if FHost <> nil then
      FHost.Repaint;
  end;
end;

procedure TCWSFMXContentDialog.SetTitleColor(const Value: TAlphaColor);
begin
  SetColorOverride(FTitleColor, Value);
end;

procedure TCWSFMXContentDialog.SetContentColor(const Value: TAlphaColor);
begin
  SetColorOverride(FContentColor, Value);
end;

procedure TCWSFMXContentDialog.Changed;
begin
  if FHost <> nil then
    FHost.UpdateLayout;
end;

procedure TCWSFMXContentDialog.SetTitle(const Value: string);
begin
  if FTitle <> Value then
  begin
    FTitle := Value;
    Changed;
  end;
end;

procedure TCWSFMXContentDialog.SetContent(const Value: string);
begin
  if FContent <> Value then
  begin
    FContent := Value;
    Changed;
  end;
end;

procedure TCWSFMXContentDialog.SetContentControl(const Value: TControl);
begin
  if FContentControl = Value then
    Exit;
  if FContentAttached then
    DetachContentControl;
  if FContentControl <> nil then
    FContentControl.RemoveFreeNotification(Self);
  FContentControl := Value;
  if FContentControl <> nil then
    FContentControl.FreeNotification(Self);
  if FHost <> nil then
  begin
    AttachContentControl;
    Changed;
  end;
end;

procedure TCWSFMXContentDialog.SetButtonText(const AIndex: Integer; const Value: string);
begin
  case AIndex of
    0: FPrimaryButtonText := Value;
    1: FSecondaryButtonText := Value;
  else
    FCloseButtonText := Value;
  end;
  Changed;
end;

procedure TCWSFMXContentDialog.SetDefaultButton(const Value: TCWSFMXContentDialogButton);
begin
  if FDefaultButton <> Value then
  begin
    FDefaultButton := Value;
    Changed;
  end;
end;

procedure TCWSFMXContentDialog.SetButtonEnabled(const AIndex: Integer; const Value: Boolean);
begin
  if AIndex = 0 then
    FIsPrimaryButtonEnabled := Value
  else
    FIsSecondaryButtonEnabled := Value;
  Changed;
end;

procedure TCWSFMXContentDialog.SetMaxWidth(const Value: Integer);
var
  NewWidth: Integer;
begin
  NewWidth := Max(Value, WinUIContentDialogMinWidth);
  if FMaxWidth <> NewWidth then
  begin
    FMaxWidth := NewWidth;
    Changed;
  end;
end;

procedure TCWSFMXContentDialog.SetFullSizeDesired(const Value: Boolean);
begin
  if FFullSizeDesired <> Value then
  begin
    FFullSizeDesired := Value;
    Changed;
  end;
end;

function TCWSFMXContentDialog.IsOpen: Boolean;
begin
  Result := FState <> cdsHidden;
end;

function TCWSFMXContentDialog.FindForm: TCommonCustomForm;
var
  C: TComponent;
begin
  C := Owner;
  while C <> nil do
  begin
    if C is TCommonCustomForm then
      Exit(TCommonCustomForm(C));
    C := C.Owner;
  end;
  if (FContentControl <> nil) and (FContentControl.Root <> nil) and
    (FContentControl.Root.GetObject is TCommonCustomForm) then
    Exit(TCommonCustomForm(FContentControl.Root.GetObject));
  if Screen.ActiveForm <> nil then
    Exit(Screen.ActiveForm);
  Result := Application.MainForm;
end;

procedure TCWSFMXContentDialog.AttachContentControl;
begin
  if (FContentControl = nil) or FContentAttached or (FHost = nil) then
    Exit;
  FSavedParent := FContentControl.Parent;
  if FSavedParent <> nil then
    FSavedParent.FreeNotification(Self);
  FSavedAlign := FContentControl.Align;
  FSavedBounds := FContentControl.BoundsRect;
  FSavedVisible := FContentControl.Visible;
  FContentControl.Align := TAlignLayout.None;
  FContentControl.Parent := FHost.ContentClip;
  FContentControl.Visible := True;
  FContentAttached := True;
end;

procedure TCWSFMXContentDialog.DetachContentControl;
begin
  if not FContentAttached then
    Exit;
  FContentAttached := False;
  if FContentControl = nil then
    Exit;
  if (FSavedParent <> nil) and not (csDestroying in FSavedParent.ComponentState) then
  begin
    FContentControl.Parent := FSavedParent;
    FContentControl.BoundsRect := FSavedBounds;
    FContentControl.Align := FSavedAlign;
    FContentControl.Visible := FSavedVisible;
  end
  else
    FContentControl.Parent := nil;
  if FSavedParent <> nil then
    FSavedParent.RemoveFreeNotification(Self);
  FSavedParent := nil;
end;

procedure TCWSFMXContentDialog.ShowAsync(const AOnResult: TCWSFMXContentDialogResultProc);
begin
  ShowAsync(nil, AOnResult);
end;

procedure TCWSFMXContentDialog.ShowAsync(const AForm: TCommonCustomForm;
  const AOnResult: TCWSFMXContentDialogResultProc);
var
  Form: TCommonCustomForm;
  I: Integer;
begin
  if FState <> cdsHidden then
    raise EInvalidOperation.Create('The content dialog is already open.');
  Form := AForm;
  if Form = nil then
    Form := FindForm;
  if Form = nil then
    raise EInvalidOperation.Create('TCWSFMXContentDialog: no form to show the dialog on.');
  // WinUI: only one ContentDialog can be open per window.
  for I := 0 to Form.ChildrenCount - 1 do
    if (Form.Children[I] is TCWSFMXContentDialogHost) and
      (TCWSFMXContentDialogHost(Form.Children[I]).Dialog <> nil) and
      (TCWSFMXContentDialogHost(Form.Children[I]).Dialog.State in [cdsShowing, cdsOpen]) then
      raise EInvalidOperation.Create('Only a single ContentDialog can be open at any time.');

  FForm := Form;
  FForm.FreeNotification(Self);
  FResult := cdrNone;
  FResultProc := AOnResult;
  FPrevFocus := nil;
  if (Form.Focused <> nil) and (Form.Focused.GetObject is TControl) then
  begin
    FPrevFocus := TControl(Form.Focused.GetObject);
    FPrevFocus.FreeNotification(Self);
  end;

  FHost := TCWSFMXContentDialogHost.CreateHost(Self, Form);
  AttachContentControl;
  FState := cdsShowing;
  FHost.UpdateLayout;
  FocusFirst;

  if FAnimations then
  begin
    FHost.Opacity := 0;
    FHost.UpdateCaptionOverlay;
    FHost.SetCardScale(StartScale);
    FAnimStart := NowMs;
    StartTimer;
  end
  else
    FinishShow;
end;

function TCWSFMXContentDialog.ShowModal: TCWSFMXContentDialogResult;
begin
  Result := ShowModal(nil);
end;

function TCWSFMXContentDialog.ShowModal(const AForm: TCommonCustomForm): TCWSFMXContentDialogResult;
begin
  {$IF defined(ANDROID) or defined(IOS)}
  raise ENotSupportedException.Create('TCWSFMXContentDialog.ShowModal is not supported on mobile platforms; use ShowAsync.');
  {$ELSE}
  ShowAsync(AForm, nil);
  while FState <> cdsHidden do
  begin
    if Application.Terminated then
    begin
      // The application is closing: drop the dialog (result cdrNone).
      FResult := cdrNone;
      FinishHide;
      Break;
    end;
    if not Application.HandleMessage then
    begin
      {$IFDEF MSWINDOWS}
      if FState <> cdsHidden then
        WaitMessage;
      {$ENDIF}
    end;
  end;
  Result := FResult;
  {$ENDIF}
end;

procedure TCWSFMXContentDialog.Hide;
var
  Cancel: Boolean;
  Kind: TCWSFMXContentDialogButton;
begin
  if not (FState in [cdsShowing, cdsOpen]) then
    Exit;
  Cancel := False;
  if Assigned(FOnClosing) then
    FOnClosing(Self, FResult, Cancel);
  if Cancel or not (FState in [cdsShowing, cdsOpen]) then
    Exit;
  FState := cdsHiding;
  if FHost <> nil then
  begin
    // IsHitTestVisible = False during the hide transition.
    FHost.HitTest := False;
    FHost.Card.HitTest := False;
    for Kind := cdbPrimary to cdbClose do
      FHost.FButtons[Kind].HitTest := False;
  end;
  // Focus goes back to where it was before the dialog opened.
  if (FPrevFocus <> nil) and FPrevFocus.CanFocus and FPrevFocus.ParentedVisible then
    FPrevFocus.SetFocus
  else if FForm <> nil then
    FForm.Focused := nil;
  if FAnimations and (FHost <> nil) then
  begin
    FAnimStart := NowMs;
    StartTimer;
  end
  else
    FinishHide;
end;

procedure TCWSFMXContentDialog.InvokeButton(const AButton: TCWSFMXContentDialogButton);
var
  Cancel: Boolean;
  Event: TCWSFMXContentDialogButtonClickEvent;
  R: TCWSFMXContentDialogResult;
begin
  if not (FState in [cdsShowing, cdsOpen]) then
    Exit;
  case AButton of
    cdbPrimary:
      begin
        if (FPrimaryButtonText = '') or not FIsPrimaryButtonEnabled then
          Exit;
        Event := FOnPrimaryButtonClick;
        R := cdrPrimary;
      end;
    cdbSecondary:
      begin
        if (FSecondaryButtonText = '') or not FIsSecondaryButtonEnabled then
          Exit;
        Event := FOnSecondaryButtonClick;
        R := cdrSecondary;
      end;
    cdbClose:
      begin
        if FCloseButtonText = '' then
          Exit;
        Event := FOnCloseButtonClick;
        R := cdrNone;
      end;
  else
    Exit;
  end;
  Cancel := False;
  if Assigned(Event) then
    Event(Self, Cancel);
  if Cancel or not (FState in [cdsShowing, cdsOpen]) then
    Exit;
  FResult := R;
  Hide;
  if FState in [cdsShowing, cdsOpen] then
    FResult := cdrNone; // OnClosing cancelled
end;

{ Focus: Tab cycles inside the dialog (WinUI TabFocusNavigation = Cycle). The
  host gets Tab in DialogKey (the form passes dialog keys to its children
  before it moves the focus itself) and moves the focus here. }

procedure TCWSFMXContentDialog.FocusableControls(const AList: TList);

  procedure Walk(const AObject: TFmxObject);
  var
    I, J: Integer;
    C: TControl;
    Kids: TList;
  begin
    if AObject is TControl then
    begin
      C := TControl(AObject);
      if not C.Visible or not C.Enabled then
        Exit;
      if C.CanFocus and C.TabStop then
        AList.Add(C);
    end;
    // Children in TabOrder (stable insertion sort; non-controls keep their place).
    Kids := TList.Create;
    try
      for I := 0 to AObject.ChildrenCount - 1 do
      begin
        J := Kids.Count;
        if AObject.Children[I] is TControl then
          while (J > 0) and (TObject(Kids[J - 1]) is TControl) and
            (TControl(Kids[J - 1]).TabOrder > TControl(AObject.Children[I]).TabOrder) do
            Dec(J);
        Kids.Insert(J, AObject.Children[I]);
      end;
      for I := 0 to Kids.Count - 1 do
        Walk(TFmxObject(Kids[I]));
    finally
      Kids.Free;
    end;
  end;

begin
  if FHost <> nil then
    Walk(FHost.Card);
end;

procedure TCWSFMXContentDialog.MoveFocus(const AForward: Boolean);
var
  List: TList;
  Index: Integer;
  Focused: TObject;
begin
  if (FHost = nil) or (FForm = nil) then
    Exit;
  List := TList.Create;
  try
    FocusableControls(List);
    if List.Count = 0 then
      Exit;
    if FForm.Focused <> nil then
      Focused := FForm.Focused.GetObject
    else
      Focused := nil;
    Index := List.IndexOf(Focused);
    if Index < 0 then
    begin
      if AForward then
        Index := 0
      else
        Index := List.Count - 1;
    end
    else if AForward then
      Index := (Index + 1) mod List.Count
    else
      Index := (Index + List.Count - 1) mod List.Count;
    FHost.FFocusVisual := True;
    TControl(List[Index]).SetFocus;
    FHost.Card.Repaint;
  finally
    List.Free;
  end;
end;

procedure TCWSFMXContentDialog.FocusFirst;
var
  List: TList;
  I: Integer;
  Target: TControl;
begin
  if FHost = nil then
    Exit;
  // WinUI: the first focusable element of the content, else the default
  // button, else the first enabled button.
  Target := nil;
  List := TList.Create;
  try
    FocusableControls(List);
    for I := 0 to List.Count - 1 do
      if not (TObject(List[I]) is TCWSFMXContentDialogButtonControl) then
      begin
        Target := TControl(List[I]);
        Break;
      end;
    if (Target = nil) and (FDefaultButton <> cdbNone) and
      (List.IndexOf(FHost.FButtons[FDefaultButton]) >= 0) then
      Target := FHost.FButtons[FDefaultButton];
    if (Target = nil) and (List.Count > 0) then
      Target := TControl(List[0]);
  finally
    List.Free;
  end;
  // Focus from code: the focus visual only when the dialog was opened with a
  // key (WinUI shows it then on the element the dialog focuses).
  FHost.FFocusVisual := LastInputWasKeyboard;
  if Target <> nil then
    Target.SetFocus
  else
    FForm.Focused := nil;
end;

{ Animation }

procedure TCWSFMXContentDialog.StartTimer;
begin
  if FTimer = nil then
  begin
    FTimer := TCWSFMXAnimationTimer.Create(Self);
    FTimer.OnTimer := TimerTick;
  end;
  FTimer.Enabled := True;
end;

procedure TCWSFMXContentDialog.TimerTick(Sender: TObject);
begin
  ApplyAnimation(NowMs - FAnimStart);
end;

procedure TCWSFMXContentDialog.ApplyAnimation(const AElapsed: Double);
var
  T: Single;
begin
  if FHost = nil then
  begin
    if FTimer <> nil then
      FTimer.Enabled := False;
    Exit;
  end;
  case FState of
    cdsShowing:
      begin
        FHost.Opacity := EnsureRange(AElapsed / FadeMs, 0, 1);
        FHost.UpdateCaptionOverlay;
        T := EnsureRange(AElapsed / ShowScaleMs, 0, 1);
        FHost.SetCardScale(StartScale + (1 - StartScale) * FastOutSlowIn(T));
        if AElapsed >= ShowScaleMs then
          FinishShow;
      end;
    cdsHiding:
      begin
        FHost.Opacity := 1 - EnsureRange(AElapsed / FadeMs, 0, 1);
        FHost.UpdateCaptionOverlay;
        T := EnsureRange(AElapsed / HideScaleMs, 0, 1);
        FHost.SetCardScale(1 + (StartScale - 1) * FastOutSlowIn(T));
        if AElapsed >= HideScaleMs then
          FinishHide;
      end;
  else
    if FTimer <> nil then
      FTimer.Enabled := False;
  end;
end;

procedure TCWSFMXContentDialog.FinishShow;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  if FState <> cdsShowing then
    Exit;
  FState := cdsOpen;
  if FHost <> nil then
  begin
    FHost.Opacity := 1;
    FHost.UpdateCaptionOverlay;
    FHost.SetCardScale(1);
  end;
  if Assigned(FOnOpened) then
    FOnOpened(Self);
end;

procedure TCWSFMXContentDialog.FinishHide;
var
  Host: TCWSFMXContentDialogHost;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  DetachContentControl;
  Host := FHost;
  FHost := nil;
  if Host <> nil then
  begin
    Host.FDialog := nil;
    Host.Parent := nil;
    Host.Free;
  end;
  if FPrevFocus <> nil then
    FPrevFocus.RemoveFreeNotification(Self);
  FPrevFocus := nil;
  if FForm <> nil then
    FForm.RemoveFreeNotification(Self);
  FForm := nil;
  if FState = cdsHidden then
    Exit;
  FState := cdsHidden;
  DoClosed;
end;

procedure TCWSFMXContentDialog.DoClosed;
var
  Proc: TCWSFMXContentDialogResultProc;
begin
  if Assigned(FOnClosed) then
    FOnClosed(Self, FResult);
  Proc := FResultProc;
  FResultProc := nil;
  if Assigned(Proc) then
    Proc(FResult);
end;

procedure TCWSFMXContentDialog.HostDestroyed;
begin
  // The host is freed with its form while the dialog is open.
  if FContentAttached and (FContentControl <> nil) and (FHost <> nil) and
    (FContentControl.Parent = FHost.ContentClip) then
    DetachContentControl;
  FHost := nil;
  if FTimer <> nil then
    FTimer.Enabled := False;
  if FState <> cdsHidden then
  begin
    FState := cdsHidden;
    FResult := cdrNone;
    FResultProc := nil;
  end;
end;

{ Design-time preview }

type
  TPreviewTexts = record
    InnerWidth, TitleHeight, TextHeight: Single;
    HasCommands: Boolean;
  end;

function PreviewTexts(const ADialog: TCWSFMXContentDialog; const ACardWidth: Single): TPreviewTexts;
begin
  Result.InnerWidth := Max(0, ACardWidth - 2 * WinUIContentDialogBorderWidth - 2 * WinUIContentDialogPadding);
  Result.TitleHeight := MeasureWrapped(ADialog.Title, TitleFontFamily, WinUIContentDialogTitleFontSize,
    TFontWeight.Semibold, Result.InnerWidth, WinUIContentDialogTitleMaxLines);
  Result.TextHeight := MeasureWrapped(ADialog.Content, WinUITextFontFamily,
    WinUIContentDialogContentFontSize, TFontWeight.Regular, Result.InnerWidth, 0);
  Result.HasCommands := (ADialog.PrimaryButtonText <> '') or (ADialog.SecondaryButtonText <> '') or
    (ADialog.CloseButtonText <> '');
end;

function ContentDialogContentInsets(const ADialog: TCWSFMXContentDialog;
  const ACardWidth: Single): TRectF;
var
  T: TPreviewTexts;
  Side: Single;
begin
  T := PreviewTexts(ADialog, ACardWidth);
  Side := WinUIContentDialogBorderWidth + WinUIContentDialogPadding;
  Result.Left := Side;
  Result.Right := Side;
  Result.Top := Side + T.TitleHeight + T.TextHeight;
  if T.TitleHeight > 0 then
    Result.Top := Result.Top + WinUIContentDialogTitleMargin;
  // Padding below the content, then the separator and the command space.
  Result.Bottom := WinUIContentDialogPadding + WinUIContentDialogBorderWidth;
  if T.HasCommands then
    Result.Bottom := Result.Bottom + 1 + 2 * WinUIContentDialogPadding + WinUIDialogButtonHeight;
end;

procedure PaintContentDialogPreview(const ACanvas: TCanvas; const ACard: TRectF;
  const ADialog: TCWSFMXContentDialog; const APalette: TCWSFMXPalette; const AOpacity: Single);
var
  Pal: TCWSFMXPalette;
  T: TPreviewTexts;
  Top, TextR, R: TRectF;
  Inner, TopHeight, ColW, Y: Single;
  Shown: array[TCWSFMXContentDialogButton] of Boolean;
  Col: array[TCWSFMXContentDialogButton] of Integer;
  Kind: TCWSFMXContentDialogButton;
  VisibleCount, Columns: Integer;
  State: TCanvasSaveState;

  function Override(const AOverride, AToken: TAlphaColor): TAlphaColor;
  begin
    if TAlphaColorRec(AOverride).A > 0 then
      Result := AOverride
    else
      Result := AToken;
  end;

  function ColumnX(const AColumn: Integer): Single;
  begin
    if Columns = 3 then
      Result := ACard.Left + 1 + WinUIContentDialogPadding +
        (AColumn div 2) * (ColW + WinUIContentDialogButtonSpacing)
    else if AColumn = 0 then
      Result := ACard.Left + 1 + WinUIContentDialogPadding
    else
      Result := ACard.Left + 1 + WinUIContentDialogPadding + ColW + WinUIContentDialogButtonSpacing;
  end;

  procedure PaintButton(const ARect: TRectF; const AText: string; const AAccent, AEnabled: Boolean);
  var
    Fill, Stroke, BottomStroke, Fore: TAlphaColor;
    S: TCanvasSaveState;
  begin
    if AAccent and AEnabled then
    begin
      Fill := Pal.AccentFillDefault;
      Fore := Pal.TextOnAccentFillPrimary;
      Stroke := Pal.ControlStrokeOnAccentDefault;
      BottomStroke := Pal.ControlStrokeOnAccentSecondary;
    end
    else if AAccent then
    begin
      Fill := Pal.AccentFillDisabled;
      Fore := Pal.TextOnAccentFillDisabled;
      Stroke := TAlphaColors.Null;
      BottomStroke := TAlphaColors.Null;
    end
    else if AEnabled then
    begin
      Fill := Pal.ControlFillDefault;
      Fore := Pal.TextFillPrimary;
      Stroke := Pal.ControlStrokeDefault;
      BottomStroke := Pal.ControlStrokeSecondary;
    end
    else
    begin
      Fill := Pal.ControlFillDisabled;
      Fore := Pal.TextFillDisabled;
      Stroke := Pal.ControlStrokeDefault;
      BottomStroke := Stroke;
    end;
    DrawRoundRectBorder(ACanvas, ARect, TCWSFMXCornerRadii.Uniform(WinUIDialogButtonCornerRadius),
      TRectF.Create(1, 1, 1, 1), Fill, Stroke, AOpacity);
    if (BottomStroke <> Stroke) and (TAlphaColorRec(BottomStroke).A > 0) then
    begin
      S := ACanvas.SaveState;
      try
        ACanvas.IntersectClipRect(TRectF.Create(ARect.Left, ARect.Bottom - 1, ARect.Right, ARect.Bottom));
        DrawRoundRectBorder(ACanvas, ARect, TCWSFMXCornerRadii.Uniform(WinUIDialogButtonCornerRadius),
          TRectF.Create(1, 1, 1, 1), TAlphaColors.Null, BottomStroke, AOpacity);
      finally
        ACanvas.RestoreState(S);
      end;
    end;
    DrawWinUIText(ACanvas, TRectF.Create(ARect.Left + WinUIDialogButtonPaddingX, ARect.Top,
      ARect.Right - WinUIDialogButtonPaddingX, ARect.Bottom - 1), AText, WinUITextFontFamily,
      WinUIDialogButtonFontSize, TFontWeight.Regular, Fore, AOpacity, TTextAlign.Center);
  end;

begin
  Pal := APalette;
  if TAlphaColorRec(ADialog.AccentColor).A > 0 then
    Pal := TCWSFMXPalette.ForMode(Pal.IsDark, TCWSFMXAccentColors.FromColor(ADialog.AccentColor));
  T := PreviewTexts(ADialog, ACard.Width);

  // Background and border.
  DrawRoundRectBorder(ACanvas, ACard, TCWSFMXCornerRadii.Uniform(WinUIContentDialogCornerRadius),
    TRectF.Create(1, 1, 1, 1), Pal.SolidBackgroundFillBase, Pal.SurfaceStrokeDefault, AOpacity);

  // Top part with the separator.
  Inner := WinUIContentDialogCornerRadius - WinUIContentDialogBorderWidth;
  TopHeight := ACard.Height - 2 * WinUIContentDialogBorderWidth;
  if T.HasCommands then
    TopHeight := TopHeight - 2 * WinUIContentDialogPadding - WinUIDialogButtonHeight;
  TopHeight := Max(0, TopHeight);
  Top := TRectF.Create(ACard.Left + 1, ACard.Top + 1, ACard.Right - 1, ACard.Top + 1 + TopHeight);
  if T.HasCommands then
    DrawRoundRectBorder(ACanvas, Top, TCWSFMXCornerRadii.Create(Inner, Inner, 0, 0),
      TRectF.Create(0, 0, 0, 1), Pal.LayerFillAlt, Pal.CardStrokeDefault, AOpacity)
  else
    DrawRoundRectBorder(ACanvas, Top, TCWSFMXCornerRadii.Create(Inner, Inner, Inner, Inner),
      TRectF.Create(0, 0, 0, 0), Pal.LayerFillAlt, TAlphaColors.Null, AOpacity);

  // Title and text.
  State := ACanvas.SaveState;
  try
    ACanvas.IntersectClipRect(Top);
    TextR := TRectF.Create(Top.Left + WinUIContentDialogPadding, Top.Top + WinUIContentDialogPadding,
      Top.Right - WinUIContentDialogPadding, Top.Top + WinUIContentDialogPadding + T.TitleHeight);
    DrawWrapped(ACanvas, TextR, ADialog.Title, TitleFontFamily, WinUIContentDialogTitleFontSize,
      TFontWeight.Semibold, Override(ADialog.TitleColor, Pal.TextFillPrimary), AOpacity);
    if T.TitleHeight > 0 then
      TextR.Top := TextR.Bottom + WinUIContentDialogTitleMargin;
    TextR.Bottom := TextR.Top + T.TextHeight;
    DrawWrapped(ACanvas, TextR, ADialog.Content, WinUITextFontFamily, WinUIContentDialogContentFontSize,
      TFontWeight.Regular, Override(ADialog.ContentColor, Pal.TextFillPrimary), AOpacity);
  finally
    ACanvas.RestoreState(State);
  end;

  if not T.HasCommands then
    Exit;

  // Buttons, in the columns of the template (see TCWSFMXContentDialogHost.UpdateLayout).
  Shown[cdbNone] := False;
  Shown[cdbPrimary] := ADialog.PrimaryButtonText <> '';
  Shown[cdbSecondary] := ADialog.SecondaryButtonText <> '';
  Shown[cdbClose] := ADialog.CloseButtonText <> '';
  VisibleCount := Ord(Shown[cdbPrimary]) + Ord(Shown[cdbSecondary]) + Ord(Shown[cdbClose]);
  Col[cdbNone] := 0;
  Col[cdbPrimary] := 0;
  Col[cdbSecondary] := 0;
  Col[cdbClose] := 4;
  if VisibleCount = 3 then
  begin
    Columns := 3;
    Col[cdbSecondary] := 2;
  end
  else
  begin
    Columns := 2;
    if VisibleCount = 1 then
    begin
      Col[cdbPrimary] := 4;
      Col[cdbSecondary] := 4;
    end
    else if Shown[cdbPrimary] and Shown[cdbSecondary] then
      Col[cdbSecondary] := 4;
  end;
  ColW := (T.InnerWidth - (Columns - 1) * WinUIContentDialogButtonSpacing) / Columns;
  Y := ACard.Bottom - WinUIContentDialogBorderWidth - WinUIContentDialogPadding - WinUIDialogButtonHeight;
  for Kind := cdbPrimary to cdbClose do
    if Shown[Kind] then
    begin
      R := TRectF.Create(ColumnX(Col[Kind]), Y, ColumnX(Col[Kind]) + ColW, Y + WinUIDialogButtonHeight);
      case Kind of
        cdbPrimary:
          PaintButton(R, ADialog.PrimaryButtonText, ADialog.DefaultButton = cdbPrimary,
            ADialog.IsPrimaryButtonEnabled);
        cdbSecondary:
          PaintButton(R, ADialog.SecondaryButtonText, ADialog.DefaultButton = cdbSecondary,
            ADialog.IsSecondaryButtonEnabled);
      else
        PaintButton(R, ADialog.CloseButtonText, ADialog.DefaultButton = cdbClose, True);
      end;
    end;
end;

end.
