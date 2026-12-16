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

unit CWSFMX.WinUI.SettingsCard;

{ TCWSFMXSettingsCard and TCWSFMXSettingsExpander - the SettingsCard and
  SettingsExpander of the Windows Community Toolkit (the rows of the Windows
  11 Settings app) for FMX (no styles, no Skia).

  Values from CommunityToolkit/Windows components/SettingsControls
  (SettingsCard.xaml, SettingsExpander.xaml), checked against the Settings
  app of Windows 11 at 100 %:

  - a card: CardBackgroundFillDefault inside a 1 px CardStrokeDefault border,
    corner radius 4, padding 16, MinHeight 68; a 16 px icon glyph in a 20 px
    box (margin 2,0,20,0), the header (14 px, TextFillPrimary) with the
    description under it (12 px, TextFillSecondary), both wrapping, 24 px
    before the content on the right;
  - a clickable card (IsClickEnabled) turns ControlFillSecondary under the
    pointer and ControlFillTertiary while pressed and shows the chevron
    (action icon, 14 px after the content);
  - narrower than 476 px the content goes under the header, narrower than
    286 px the icon is hidden too (ContentAlignmentStates); content wider
    than the room left for it is narrowed (and gets its width back when the
    card grows);
  - a toggle switch dropped on a card takes the compact right aligned style
    (RightAlignedCompactToggleSwitchStyle);
  - an expander is a card (its header is an internal TCWSFMXSettingsCard, as
    in the toolkit) with a chevron button (32 x 32, 8 px from the right edge;
    Settings app) that rolls out its items: cards with padding 58,8,44,8 and a
    1 px line on top, 51 px high (Settings app; the toolkit says 52). As on
    Settings the height grows / shrinks over 333 ms with the area under the
    header empty; the rows fade in after 83 ms and vanish at once on collapse
    (the toolkit slides them instead).

  USAGE

  Drop a TCWSFMXSettingsExpander (palette page CWStudio_Panels) on a form,
  set Header, Description and Icon, then drop TCWSFMXSettingsCard
  components into it: they become its rows, top to bottom. Any other control
  dropped on a card (a button, a toggle switch, a check box) is its content
  and is placed on the right; with ContentAlignment = scaLeft the content
  replaces the header text (the check box rows of Settings). Other controls
  dropped on the expander itself go to its header, left of the chevron.
  The card places its content itself: Align and Anchors of the content
  controls are not used (keep Align = None).

  Cards and expanders stand one under the other with Align = Top; the
  Settings app keeps 4 px between them (Margins.Bottom = 4).

  In code:

    Exp := TCWSFMXSettingsExpander.Create(Self);
    Exp.Parent := Layout1;
    Exp.Align := TAlignLayout.Top;
    Exp.Header := 'Multiple displays';
    Exp.Description := 'Choose the presentation mode for your displays';
    Exp.Icon.Glyph := #$E7F4;
    Row := Exp.AddItem('Detect other display');
    Btn := TCWSFMXButton.Create(Self);
    Btn.Text := 'Detect';
    Btn.Parent := Row; }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Icon, CWSFMX.WinUI.Animator;

const
  // SettingsCard.xaml
  WinUISettingsCardMinHeight = 68;          // SettingsCardMinHeight
  WinUISettingsCardMinWidth = 148;          // SettingsCardMinWidth
  WinUISettingsCardPadding = 16;            // SettingsCardPadding
  WinUISettingsCardIconSize = 20;           // SettingsCardHeaderIconMaxSize
  WinUISettingsCardIconGlyphSize = 16;      // measured on Settings: a 16 px glyph in the 20 px box
  WinUISettingsCardIconMarginLeft = 2;      // SettingsCardHeaderIconMargin 2,0,20,0
  WinUISettingsCardIconMarginRight = 20;
  WinUISettingsCardHeaderMarginRight = 24;  // HeaderPanel Margin 0,0,24,0
  WinUISettingsCardActionIconSize = 13;     // SettingsCardActionIconMaxSize
  WinUISettingsCardActionIconMargin = 14;   // SettingsCardActionIconMargin 14,0,0,0
  WinUISettingsCardContentSpacing = 8;      // SettingsCardVerticalHeaderContentSpacing
  WinUISettingsCardWrapThreshold = 476;     // SettingsCardWrapThreshold
  WinUISettingsCardWrapNoIconThreshold = 286; // SettingsCardWrapNoIconThreshold
  WinUISettingsCardHeaderFontSize = 14;
  WinUISettingsCardDescriptionFontSize = 12; // SettingsCardDescriptionFontSize
  WinUISettingsCardHeaderLineHeight = 19;   // the box of one 14 px line
  WinUISettingsCardDescriptionLineHeight = 16; // the box of one 12 px line
  WinUISettingsCardHeaderLinePitch = 18.62; // Segoe UI Variable 14 px, measured on Gallery
  WinUISettingsCardDescriptionLinePitch = 15.96; // 12 px (CaptionTextBlockStyle)
  WinUISettingsCardFocusMargin = 3;         // FocusVisualMargin -3
  // SettingsExpander.xaml
  WinUISettingsExpanderHeaderPaddingRight = 4; // SettingsExpanderHeaderPadding 16,16,4,16
  WinUISettingsExpanderChevronBoxSize = 32; // SettingsExpanderChevronButtonWidth / Height
  WinUISettingsExpanderChevronMargin = 8;   // measured on Settings (8 px from the inner right edge)
  WinUISettingsExpanderChevronGlyphSize = 16; // FontIconSource FontSize 16 (12 px of ink on Settings)
  WinUISettingsExpanderItemPaddingLeft = 58;   // SettingsExpanderItemPadding 58,8,44,8
  WinUISettingsExpanderItemPaddingRight = 44;
  WinUISettingsExpanderClickableItemPaddingRight = 16; // ClickableSettingsExpanderItemPadding
  WinUISettingsExpanderItemPaddingVertical = 8;
  WinUISettingsExpanderItemMinHeight = 51;  // Settings app; the toolkit says 52
  { Recorded on the Settings app: the height grows / shrinks over 333 ms
    (KeySpline 0,0,0,1) in both directions with an empty area under the
    header; expanding, the rows fade in 83 ms after the start over 83 ms;
    collapsing, they vanish at once. }
  WinUISettingsExpanderResizeMs = 333;
  WinUISettingsExpanderFadeDelayMs = 83;
  WinUISettingsExpanderFadeMs = 83;
  WinUISettingsSpacing = 4;                 // between cards on the Settings pages

type
  /// <summary>Where the content of a card goes (ContentAlignment of the toolkit).</summary>
  TCWSFMXSettingsContentAlignment = (
    /// <summary>On the right of the header (under it when the card is narrow).</summary>
    scaRight,
    /// <summary>In place of the header: icon, header and description are hidden.</summary>
    scaLeft,
    /// <summary>Under the header, stretched over the width.</summary>
    scaVertical);

  TCWSFMXSettingsVisualState = (ssvNormal, ssvPointerOver, ssvPressed, ssvDisabled);

  /// <summary>Lines of a wrapped text, kept until the text or the width changes.</summary>
  TCWSFMXWrappedText = record
    Text: string;
    Width: Single;
    Lines: TArray<string>;
  end;

  TCWSFMXSettingsExpander = class;

  /// <summary>One row of settings: icon, header, description and content.</summary>
  TCWSFMXSettingsCard = class(TControl, ICWSFMXPaletteClient)
  private type
    TLayoutMode = (lmRight, lmRightWrapped, lmRightWrappedNoIcon, lmLeft, lmVertical);
  private
    FHeader: string;
    FDescription: string;
    FIcon: TCWSFMXIcon;
    FContentAlignment: TCWSFMXSettingsContentAlignment;
    FIsClickEnabled: Boolean;
    FActionIconVisible: Boolean;
    FAutoSize: Boolean;
    FTextColor: TAlphaColor;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FLayingOut: Boolean;
    FHeaderLines: TCWSFMXWrappedText;
    FDescriptionLines: TCWSFMXWrappedText;
    { Width of each content control as its owner set it (X) and as the card
      last narrowed it (Y). }
    FContentWidths: TDictionary<TControl, TPointF>;
    procedure SetHeader(const AValue: string);
    procedure SetDescription(const AValue: string);
    procedure SetIcon(const AValue: TCWSFMXIcon);
    procedure SetContentAlignment(const AValue: TCWSFMXSettingsContentAlignment);
    procedure SetIsClickEnabled(const AValue: Boolean);
    procedure SetActionIconVisible(const AValue: Boolean);
    procedure SetAutoSize(const AValue: Boolean);
    procedure SetTextColor(const AValue: TAlphaColor);
    procedure IconChanged(Sender: TObject);
    function GetPalette: TCWSFMXPalette;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    /// <summary>The expander this card is the header of (nil for other cards).</summary>
    FHeaderOf: TCWSFMXSettingsExpander;
    /// <summary>The card is a row of a TCWSFMXSettingsExpander.</summary>
    function IsItem: Boolean;
    function BorderThickness: TRectF;
    function CardPadding: TRectF;
    function CornerRadius: Single;
    function MinCardHeight: Single;
    /// <summary>Inside the border and the padding.</summary>
    function ContentBox: TRectF;
    function LayoutMode: TLayoutMode;
    function IconVisible: Boolean;
    function ActionIconShown: Boolean;
    /// <summary>Left edge of the header text (after the icon).</summary>
    function TextLeft: Single;
    /// <summary>Right edge of the content (before the action icon).</summary>
    function ContentRight: Single;
    /// <summary>Right edge of the header text.</summary>
    function TextRight: Single;
    function HeaderLines(const AWidth: Single): TArray<string>;
    function DescriptionLines(const AWidth: Single): TArray<string>;
    /// <summary>Height of the header and description wrapped at the text width.</summary>
    function TextHeight: Single;
    /// <summary>The controls laid out as content (Align = None, visible), left to right.</summary>
    function ContentControls: TArray<TControl>;
    procedure ContentExtent(const AControls: TArray<TControl>; out AWidth, AHeight: Single);
    /// <summary>Narrows content wider than the room for it, gives the width back
    /// when there is room again.</summary>
    procedure FitContentWidths(const AControls: TArray<TControl>);
    /// <summary>Sets Height (AutoSize) and places the content controls.</summary>
    procedure LayoutContent;
    function VisualState: TCWSFMXSettingsVisualState;
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
    procedure DoRealign; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure DoAddObject(const AObject: TFmxObject); override;
    procedure DoRemoveObject(const AObject: TFmxObject); override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    procedure Click; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Height the card needs for its text and content at its width.</summary>
    function DesiredHeight: Single;
    property Palette: TCWSFMXPalette read GetPalette;
  published
    /// <summary>The setting name (Header of the toolkit); wraps.</summary>
    property Header: string read FHeader write SetHeader;
    /// <summary>Second line under the header in TextFillSecondary; wraps; empty hides it.</summary>
    property Description: string read FDescription write SetDescription;
    /// <summary>Icon on the left (HeaderIcon); empty leaves no room for it.</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    property ContentAlignment: TCWSFMXSettingsContentAlignment read FContentAlignment
      write SetContentAlignment default scaRight;
    /// <summary>The card reacts to the pointer like a button, fires OnClick and
    /// shows the chevron on the right (a link to another page in Settings).</summary>
    property IsClickEnabled: Boolean read FIsClickEnabled write SetIsClickEnabled default False;
    /// <summary>Shows the chevron of a clickable card (IsActionIconVisible).</summary>
    property IsActionIconVisible: Boolean read FActionIconVisible write SetActionIconVisible default True;
    /// <summary>Height follows the text and the content (never below MinHeight).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>Color of the header; Null (default) takes TextFillPrimary.</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor default TAlphaColors.Null;
    property Align;
    property Anchors;
    property Cursor;
    property Enabled;
    property Height;
    property Hint;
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

  /// <summary>The header of a TCWSFMXSettingsExpander. Its content controls are
  /// stored as children of the expander (IContent).</summary>
  TCWSFMXSettingsExpanderHeader = class(TCWSFMXSettingsCard, IContent)
  protected
    procedure IContent.Changed = ContentChanged;
    procedure ContentChanged; virtual;
  end;

  /// <summary>Holds the rows of a TCWSFMXSettingsExpander and clips them to the
  /// height the expander has while it animates.</summary>
  TCWSFMXSettingsItems = class(TContent)
  private
    FExpander: TCWSFMXSettingsExpander;
  protected
    procedure DoRealign; override;
    procedure ContentChanged; override;
  end;

  TCWSFMXSettingsExpanderAnimation = (seaNone, seaExpand, seaCollapse);

  /// <summary>A settings card that rolls out more settings cards.</summary>
  TCWSFMXSettingsExpander = class(TControl, ICWSFMXPaletteClient)
  private
    FHeaderCard: TCWSFMXSettingsExpanderHeader;
    FItems: TCWSFMXSettingsItems;
    FIsExpanded: Boolean;
    FAnimations: Boolean;
    FOnExpandedChanged: TNotifyEvent;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FCreating: Boolean;
    FLayingOut: Boolean;
    FHeaderHot: Boolean;
    FDown: Boolean;
    FPointerFocus: Boolean;
    FFocusVisual: Boolean;
    FActivationFocusVisual: TCWSFMXActivationFocus;
    FDeactivated: Boolean;
    FAnimation: TCWSFMXSettingsExpanderAnimation;
    FAnimStart: Double;
    FTimer: TCWSFMXAnimationTimer;
    function GetHeader: string;
    procedure SetHeader(const AValue: string);
    function GetDescription: string;
    procedure SetDescription(const AValue: string);
    function GetIcon: TCWSFMXIcon;
    procedure SetIcon(const AValue: TCWSFMXIcon);
    function GetTextColor: TAlphaColor;
    procedure SetTextColor(const AValue: TAlphaColor);
    procedure SetIsExpanded(const AValue: Boolean);
    function GetPalette: TCWSFMXPalette;
    function GetItemCount: Integer;
    function GetItem(const AIndex: Integer): TCWSFMXSettingsCard;
    procedure TimerTick(Sender: TObject);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
/// <summary>Takes the internal parts (Stored = False) into the tab order.</summary>
    function GetTabListClass: TTabListClass; override;
    /// <summary>Header area: from the top edge to the line under the header.</summary>
    function HeaderHeight: Single;
    function ChevronRect: TRectF;
    /// <summary>The rows, top to bottom.</summary>
    function ItemControls: TArray<TCWSFMXSettingsCard>;
    function ItemsHeight: Single;
    /// <summary>0 = collapsed, 1 = expanded, between while animating.</summary>
    function ExpandProgress: Single;
    function ItemsShown: Boolean;
    /// <summary>Opacity of the rows: they fade in after the height starts growing.</summary>
    function RowsOpacity: Single;
    procedure LayoutAll;
    procedure LayoutItems;
    function VisualState: TCWSFMXSettingsVisualState;
    procedure Paint; override;
    function DoGetUpdateRect: TRectF; override;
    procedure DoRealign; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure DoAddObject(const AObject: TFmxObject); override;
    procedure DoRemoveObject(const AObject: TFmxObject); override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoActivate; override;
    procedure DoDeactivate; override;
    procedure EnabledChanged; override;
    procedure DoExpandedChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Adds a row at the bottom and returns it.</summary>
    function AddItem(const AHeader: string; const ADescription: string = ''): TCWSFMXSettingsCard;
    /// <summary>Height when collapsed / expanded at the current width.</summary>
    function CollapsedHeight: Single;
    function ExpandedHeight: Single;
    property ItemCount: Integer read GetItemCount;
    property Items[const AIndex: Integer]: TCWSFMXSettingsCard read GetItem;
    property ItemsHost: TCWSFMXSettingsItems read FItems;
    /// <summary>The card drawn as the header (holds the header controls).</summary>
    property HeaderCard: TCWSFMXSettingsExpanderHeader read FHeaderCard;
    property Palette: TCWSFMXPalette read GetPalette;
  published
    property Header: string read GetHeader write SetHeader;
    property Description: string read GetDescription write SetDescription;
    property Icon: TCWSFMXIcon read GetIcon write SetIcon;
    /// <summary>The rows are shown.</summary>
    property IsExpanded: Boolean read FIsExpanded write SetIsExpanded default False;
    /// <summary>The rows fade in and out.</summary>
    property Animations: Boolean read FAnimations write FAnimations default True;
    property TextColor: TAlphaColor read GetTextColor write SetTextColor default TAlphaColors.Null;
    property OnExpandedChanged: TNotifyEvent read FOnExpandedChanged write FOnExpandedChanged;
    property Align;
    property Anchors;
    property CanFocus default True;
    property Cursor;
    property Enabled;
    property Height;
    property Hint;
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

/// <summary>Breaks AText into lines no wider than AWidth (at spaces and line
/// breaks; a word longer than a line stays on its own line). ACache keeps the
/// result for the same text and width.</summary>
function WrapWinUIText(const AText: string; const AFontSize, AWidth: Single;
  var ACache: TCWSFMXWrappedText): TArray<string>;

implementation

uses
  System.SysUtils, System.Math, System.Math.Vectors, System.Generics.Defaults,
  CWSFMX.WinUI.ToggleSwitch;

const
  GlyphChevronRight = #$E974;   // ChevronRightMed
  GlyphChevronDown = #$E70D;    // ChevronDown
  GlyphChevronUp = #$E70E;      // ChevronUp

{ Helpers }

function WrapWinUIText(const AText: string; const AFontSize, AWidth: Single;
  var ACache: TCWSFMXWrappedText): TArray<string>;
var
  Family, Para, Line, Candidate: string;
  Paras, Words: TArray<string>;
  L: TList<string>;
  W: string;
begin
  if (ACache.Text = AText) and SameValue(ACache.Width, AWidth, 0.01) and (ACache.Lines <> nil) then
    Exit(ACache.Lines);
  L := TList<string>.Create;
  try
    if AText <> '' then
    begin
      Family := WinUIFontFamilyForSize(AFontSize);
      Paras := AText.Replace(#13#10, #10).Replace(#13, #10).Split([#10]);
      for Para in Paras do
      begin
        Words := Para.Split([' ']);
        Line := '';
        for W in Words do
        begin
          if Line = '' then
            Candidate := W
          else
            Candidate := Line + ' ' + W;
          if (Line <> '') and (MeasureWinUIText(Candidate, Family, AFontSize, TFontWeight.Regular) > AWidth) then
          begin
            L.Add(Line);
            Line := W;
          end
          else
            Line := Candidate;
        end;
        L.Add(Line);
      end;
    end;
    Result := L.ToArray;
  finally
    L.Free;
  end;
  ACache.Text := AText;
  ACache.Width := AWidth;
  ACache.Lines := Result;
end;

function BlockHeight(const ALineCount: Integer; const APitch: Single): Single;
begin
  if ALineCount = 0 then
    Result := 0
  else
    Result := Ceil(ALineCount * APitch - 0.01);
end;

procedure DrawLines(const ACanvas: TCanvas; const ALeft, ATop, ARight: Single;
  const ALines: TArray<string>; const AFontSize, APitch, ALineBox: Single; const AColor: TAlphaColor;
  const AOpacity: Single);
var
  I: Integer;
  Y: Single;
begin
  for I := 0 to High(ALines) do
  begin
    Y := ATop + Round(I * APitch);
    DrawWinUIText(ACanvas, TRectF.Create(ALeft, Y, ARight, Y + ALineBox), ALines[I],
      WinUIFontFamilyForSize(AFontSize), AFontSize, TFontWeight.Regular, AColor, AOpacity,
      TTextAlign.Leading, TTextAlign.Center);
  end;
end;

procedure DrawFocusRing(const ACanvas: TCanvas; const ARect: TRectF; const ARadius: Single;
  const APalette: TCWSFMXPalette; const AOpacity: Single);
var
  R: TRectF;
begin
  R := ARect;
  DrawRoundRectBorder(ACanvas, R, TCWSFMXCornerRadii.Uniform(ARadius),
    TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
    WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness), TAlphaColors.Null,
    APalette.FocusStrokeOuter, AOpacity);
  R.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
  DrawRoundRectBorder(ACanvas, R, TCWSFMXCornerRadii.Uniform(Max(0, ARadius - WinUIFocusStrokeOuterThickness)),
    TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
    WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness), TAlphaColors.Null,
    APalette.FocusStrokeInner, AOpacity);
end;

/// <summary>1 px ControlElevationBorderBrush ring: ControlStrokeSecondary over
/// the 3 px at the top (dark) or the bottom (light), ControlStrokeDefault
/// elsewhere.</summary>
procedure DrawElevationRing(const ACanvas: TCanvas; const ARect: TRectF; const ARadius: Single;
  const APalette: TCWSFMXPalette; const AOpacity: Single);
var
  Path: TPathData;
  Inner: TRectF;
  H: Single;
  P0, P1: TGradientPoint;
begin
  Inner := ARect;
  Inner.Inflate(-WinUIElevationBorderWidth, -WinUIElevationBorderWidth);
  H := Max(1, ARect.Height);
  Path := TPathData.Create;
  try
    AddRoundRect(Path, ARect, TCWSFMXCornerRadii.Uniform(ARadius), True);
    AddRoundRect(Path, Inner, TCWSFMXCornerRadii.Uniform(Max(0, ARadius - WinUIElevationBorderWidth)), False);
    ACanvas.Fill.Kind := TBrushKind.Gradient;
    ACanvas.Fill.Gradient.Style := TGradientStyle.Linear;
    ACanvas.Fill.Gradient.StartPosition.Point := TPointF.Create(0, 0);
    ACanvas.Fill.Gradient.StopPosition.Point := TPointF.Create(0, 1);
    ACanvas.Fill.Gradient.Points.Clear;
    P0 := TGradientPoint(ACanvas.Fill.Gradient.Points.Add);
    P1 := TGradientPoint(ACanvas.Fill.Gradient.Points.Add);
    if APalette.IsDark then
    begin
      P0.IntColor := APalette.ControlStrokeSecondary;
      P0.Offset := WinUIElevationBorderWidth / H;
      P1.IntColor := APalette.ControlStrokeDefault;
      P1.Offset := WinUIElevationHeight / H;
    end
    else
    begin
      P0.IntColor := APalette.ControlStrokeDefault;
      P0.Offset := 1 - WinUIElevationHeight / H;
      P1.IntColor := APalette.ControlStrokeSecondary;
      P1.Offset := 1 - WinUIElevationBorderWidth / H;
    end;
    ACanvas.FillPath(Path, AOpacity);
    ACanvas.Fill.Kind := TBrushKind.Solid;
  finally
    Path.Free;
  end;
end;

procedure FillRoundRectRadii(const ACanvas: TCanvas; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii; const AColor: TAlphaColor; const AOpacity: Single);
var
  Path: TPathData;
begin
  if (TAlphaColorRec(AColor).A = 0) or (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  Path := TPathData.Create;
  try
    AddRoundRect(Path, ARect, ARadii, True);
    ACanvas.Fill.Kind := TBrushKind.Solid;
    ACanvas.Fill.Color := AColor;
    ACanvas.FillPath(Path, AOpacity);
  finally
    Path.Free;
  end;
end;

function IsLayoutChild(const AObject: TFmxObject): Boolean;
begin
  Result := (AObject is TControl) and (TControl(AObject).Align = TAlignLayout.None) and
    TControl(AObject).Visible and TControl(AObject).Stored;
end;

{ TCWSFMXSettingsCard }

constructor TCWSFMXSettingsCard.Create(AOwner: TComponent);
begin
  inherited;
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  FContentWidths := TDictionary<TControl, TPointF>.Create;
  FActionIconVisible := True;
  FAutoSize := True;
  FTextColor := TAlphaColors.Null;
  CanFocus := False;
  TabStop := True;
  HitTest := True;
  DisabledOpacity := 1;
  SetSize(400, WinUISettingsCardMinHeight);
end;

destructor TCWSFMXSettingsCard.Destroy;
begin
  FIcon.Free;
  FContentWidths.Free;
  inherited;
end;

procedure TCWSFMXSettingsCard.Loaded;
begin
  inherited;
  LayoutContent;
end;

function TCWSFMXSettingsCard.IsItem: Boolean;
begin
  Result := Parent is TCWSFMXSettingsItems;
end;

function TCWSFMXSettingsCard.BorderThickness: TRectF;
begin
  if FHeaderOf <> nil then
    // The expander draws the border around its header.
    Result := TRectF.Empty
  else if IsItem then
    // SettingsExpanderItemBorderThickness 0,1,0,0: the line between the rows.
    Result := TRectF.Create(0, 1, 0, 0)
  else
    Result := TRectF.Create(1, 1, 1, 1);
end;

function TCWSFMXSettingsCard.CardPadding: TRectF;
begin
  if FHeaderOf <> nil then
    Result := TRectF.Create(WinUISettingsCardPadding, WinUISettingsCardPadding,
      WinUISettingsExpanderHeaderPaddingRight, WinUISettingsCardPadding)
  else if IsItem then
  begin
    Result := TRectF.Create(WinUISettingsExpanderItemPaddingLeft, WinUISettingsExpanderItemPaddingVertical,
      WinUISettingsExpanderItemPaddingRight, WinUISettingsExpanderItemPaddingVertical);
    if FIsClickEnabled then
      Result.Right := WinUISettingsExpanderClickableItemPaddingRight;
  end
  else
    Result := TRectF.Create(WinUISettingsCardPadding, WinUISettingsCardPadding,
      WinUISettingsCardPadding, WinUISettingsCardPadding);
end;

function TCWSFMXSettingsCard.CornerRadius: Single;
begin
  if IsItem or (FHeaderOf <> nil) then
    Result := 0
  else
    Result := WinUIControlCornerRadius;
end;

function TCWSFMXSettingsCard.MinCardHeight: Single;
begin
  if FHeaderOf <> nil then
    // 68 with the top border of the expander.
    Result := WinUISettingsCardMinHeight - 1
  else if IsItem then
    Result := WinUISettingsExpanderItemMinHeight
  else
    Result := WinUISettingsCardMinHeight;
end;

function TCWSFMXSettingsCard.ContentBox: TRectF;
var
  B, P: TRectF;
begin
  B := BorderThickness;
  P := CardPadding;
  Result := TRectF.Create(B.Left + P.Left, B.Top + P.Top, Width - B.Right - P.Right,
    Height - B.Bottom - P.Bottom);
end;

function TCWSFMXSettingsCard.LayoutMode: TLayoutMode;
begin
  case FContentAlignment of
    scaLeft:
      Result := lmLeft;
    scaVertical:
      Result := lmVertical;
  else
    if Width < WinUISettingsCardWrapNoIconThreshold then
      Result := lmRightWrappedNoIcon
    else if Width < WinUISettingsCardWrapThreshold then
      Result := lmRightWrapped
    else
      Result := lmRight;
  end;
end;

function TCWSFMXSettingsCard.IconVisible: Boolean;
begin
  Result := not FIcon.IsEmpty and not (LayoutMode in [lmLeft, lmRightWrappedNoIcon]);
end;

function TCWSFMXSettingsCard.ActionIconShown: Boolean;
begin
  Result := FIsClickEnabled and FActionIconVisible;
end;

function TCWSFMXSettingsCard.TextLeft: Single;
begin
  Result := ContentBox.Left;
  if IconVisible then
    Result := Result + WinUISettingsCardIconMarginLeft + WinUISettingsCardIconSize +
      WinUISettingsCardIconMarginRight;
end;

function TCWSFMXSettingsCard.ContentRight: Single;
begin
  Result := ContentBox.Right;
  if ActionIconShown then
    Result := Result - WinUISettingsCardActionIconMargin - WinUISettingsCardActionIconSize;
end;

function TCWSFMXSettingsCard.TextRight: Single;
var
  CW, CH: Single;
begin
  Result := ContentRight;
  case LayoutMode of
    lmRight:
      begin
        ContentExtent(ContentControls, CW, CH);
        Result := Result - CW - WinUISettingsCardHeaderMarginRight;
      end;
    lmVertical:
      Result := Result - WinUISettingsCardHeaderMarginRight;
  end;
  // RightWrapped states: HeaderPanel Margin 0.
  Result := Max(TextLeft, Result);
end;

function TCWSFMXSettingsCard.HeaderLines(const AWidth: Single): TArray<string>;
begin
  Result := WrapWinUIText(FHeader, WinUISettingsCardHeaderFontSize, AWidth, FHeaderLines);
end;

function TCWSFMXSettingsCard.DescriptionLines(const AWidth: Single): TArray<string>;
begin
  Result := WrapWinUIText(FDescription, WinUISettingsCardDescriptionFontSize, AWidth, FDescriptionLines);
end;

function TCWSFMXSettingsCard.TextHeight: Single;
var
  W: Single;
begin
  if LayoutMode = lmLeft then
    Exit(0);
  W := TextRight - TextLeft;
  Result := BlockHeight(Length(HeaderLines(W)), WinUISettingsCardHeaderLinePitch) +
    BlockHeight(Length(DescriptionLines(W)), WinUISettingsCardDescriptionLinePitch);
end;

function TCWSFMXSettingsCard.ContentControls: TArray<TControl>;
var
  L: TList<TControl>;
  I: Integer;
begin
  L := TList<TControl>.Create;
  try
    for I := 0 to ChildrenCount - 1 do
      if IsLayoutChild(Children[I]) then
        L.Add(TControl(Children[I]));
    if csDesigning in ComponentState then
    begin
      // Dragged in the designer: the order follows the position (and is kept
      // in the child order for the form file).
      L.Sort(TComparer<TControl>.Construct(
        function(const A, B: TControl): Integer
        begin
          Result := CompareValue(A.Position.X, B.Position.X);
          if Result = 0 then
            Result := CompareValue(A.Index, B.Index);
        end));
      for I := 1 to L.Count - 1 do
        if L[I].Index < L[I - 1].Index then
          L[I].Index := L[I - 1].Index;
    end;
    Result := L.ToArray;
  finally
    L.Free;
  end;
end;

procedure TCWSFMXSettingsCard.ContentExtent(const AControls: TArray<TControl>; out AWidth, AHeight: Single);
var
  C: TControl;
begin
  AWidth := 0;
  AHeight := 0;
  for C in AControls do
  begin
    if AWidth > 0 then
      AWidth := AWidth + WinUISettingsCardContentSpacing;
    AWidth := AWidth + C.Width + C.Margins.Left + C.Margins.Right;
    AHeight := Max(AHeight, C.Height + C.Margins.Top + C.Margins.Bottom);
  end;
end;

procedure TCWSFMXSettingsCard.FitContentWidths(const AControls: TArray<TControl>);
var
  C: TControl;
  Room, Natural, NewW: Single;
  Rec: TPointF;
  Stretch: Boolean;
begin
  case LayoutMode of
    lmLeft:
      Room := ContentRight - ContentBox.Left;
  else
    Room := ContentRight - TextLeft;
  end;
  Room := Max(0, Room);
  Stretch := (LayoutMode = lmVertical) and (Length(AControls) = 1);
  for C in AControls do
  begin
    // The width the control had before the card narrowed it, unless something
    // else changed it since.
    if FContentWidths.TryGetValue(C, Rec) and SameValue(C.Width, Rec.Y, 0.01) then
      Natural := Rec.X
    else
      Natural := C.Width;
    if Stretch then
      NewW := Room - C.Margins.Left - C.Margins.Right
    else
      NewW := Min(Natural, Room - C.Margins.Left - C.Margins.Right);
    NewW := Max(0, NewW);
    if not SameValue(NewW, C.Width, 0.01) then
      C.Width := NewW;
    FContentWidths.AddOrSetValue(C, TPointF.Create(Natural, C.Width));
  end;
end;

function TCWSFMXSettingsCard.DesiredHeight: Single;
var
  Controls: TArray<TControl>;
  CW, CH, TH: Single;
  B, P: TRectF;
begin
  Controls := ContentControls;
  ContentExtent(Controls, CW, CH);
  TH := TextHeight;
  B := BorderThickness;
  P := CardPadding;
  case LayoutMode of
    lmRight:
      Result := Max(TH, CH);
    lmLeft:
      Result := CH;
  else
    if (Length(Controls) > 0) and (TH > 0) then
      Result := TH + WinUISettingsCardContentSpacing + CH
    else
      Result := Max(TH, CH);
  end;
  Result := Max(MinCardHeight, Ceil(Result + B.Top + B.Bottom + P.Top + P.Bottom));
end;

procedure TCWSFMXSettingsCard.LayoutContent;
var
  Controls: TArray<TControl>;
  C: TControl;
  Box: TRectF;
  CW, CH, X, TH: Single;
  Mode: TLayoutMode;
  NewH: Single;
begin
  if FLayingOut or (csLoading in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  FLayingOut := True;
  try
    Controls := ContentControls;
    FitContentWidths(Controls);
    // Height first: a height change realigns the children (FMX moves anchored
    // controls then), the positions below come last.
    if FAutoSize and not (Align in [TAlignLayout.Client, TAlignLayout.Contents, TAlignLayout.Left,
      TAlignLayout.Right, TAlignLayout.MostLeft, TAlignLayout.MostRight, TAlignLayout.VertCenter]) then
    begin
      NewH := DesiredHeight;
      if not SameValue(NewH, Height, 0.01) then
        Height := NewH;
    end;
    if Length(Controls) = 0 then
      Exit;
    ContentExtent(Controls, CW, CH);
    Box := ContentBox;
    Mode := LayoutMode;
    TH := TextHeight;
    case Mode of
      lmRight:
        X := ContentRight - CW;
      lmLeft:
        X := Box.Left;
    else
      X := TextLeft;
    end;
    for C in Controls do
    begin
      if (Mode in [lmRight, lmLeft]) or (TH = 0) then
        C.Position.Point := TPointF.Create(Round(X + C.Margins.Left),
          Round(Box.Top + (Box.Height - C.Height) / 2))
      else
        // Under the header: wrapped (left aligned) or vertical (stretched).
        C.Position.Point := TPointF.Create(Round(X + C.Margins.Left),
          Round(Box.Top + TH + WinUISettingsCardContentSpacing + C.Margins.Top));
      X := X + C.Width + C.Margins.Left + C.Margins.Right + WinUISettingsCardContentSpacing;
    end;
  finally
    FLayingOut := False;
  end;
end;

procedure TCWSFMXSettingsCard.DoRealign;
begin
  inherited;
  LayoutContent;
end;

procedure TCWSFMXSettingsCard.Resize;
begin
  inherited;
  if not FLayingOut then
  begin
    LayoutContent;
    // A row of an expander: the rows under it move; the header: the rows move.
    if Parent is TCWSFMXSettingsItems then
      TCWSFMXSettingsItems(Parent).Realign
    else if FHeaderOf <> nil then
      FHeaderOf.LayoutAll;
  end;
end;

procedure TCWSFMXSettingsCard.DoAddObject(const AObject: TFmxObject);
begin
  inherited;
  // The switch of a settings card: text on the left, right aligned.
  if (AObject is TCWSFMXToggleSwitch) and not (csLoading in ComponentState) and
    not (csLoading in AObject.ComponentState) then
    TCWSFMXToggleSwitch(AObject).RightAlignedCompact := True;
  if not (csLoading in ComponentState) then
    Realign;
end;

procedure TCWSFMXSettingsCard.DoRemoveObject(const AObject: TFmxObject);
begin
  if AObject is TControl then
    FContentWidths.Remove(TControl(AObject));
  inherited;
  if not (csDestroying in ComponentState) then
    Realign;
end;

procedure TCWSFMXSettingsCard.SetHeader(const AValue: string);
begin
  if FHeader <> AValue then
  begin
    FHeader := AValue;
    LayoutContent;
    Repaint;
  end;
end;

procedure TCWSFMXSettingsCard.SetDescription(const AValue: string);
begin
  if FDescription <> AValue then
  begin
    FDescription := AValue;
    LayoutContent;
    Repaint;
  end;
end;

procedure TCWSFMXSettingsCard.SetIcon(const AValue: TCWSFMXIcon);
begin
  FIcon.Assign(AValue);
end;

procedure TCWSFMXSettingsCard.IconChanged(Sender: TObject);
begin
  LayoutContent;
  Repaint;
end;

procedure TCWSFMXSettingsCard.SetContentAlignment(const AValue: TCWSFMXSettingsContentAlignment);
begin
  if FContentAlignment <> AValue then
  begin
    FContentAlignment := AValue;
    LayoutContent;
    Repaint;
  end;
end;

procedure TCWSFMXSettingsCard.SetIsClickEnabled(const AValue: Boolean);
begin
  if FIsClickEnabled <> AValue then
  begin
    FIsClickEnabled := AValue;
    // A clickable card is a button: it takes the focus.
    CanFocus := AValue;
    LayoutContent;
    Repaint;
  end;
end;

procedure TCWSFMXSettingsCard.SetActionIconVisible(const AValue: Boolean);
begin
  if FActionIconVisible <> AValue then
  begin
    FActionIconVisible := AValue;
    LayoutContent;
    Repaint;
  end;
end;

procedure TCWSFMXSettingsCard.SetAutoSize(const AValue: Boolean);
begin
  if FAutoSize <> AValue then
  begin
    FAutoSize := AValue;
    LayoutContent;
  end;
end;

procedure TCWSFMXSettingsCard.SetTextColor(const AValue: TAlphaColor);
begin
  if FTextColor <> AValue then
  begin
    FTextColor := AValue;
    Repaint;
  end;
end;

function TCWSFMXSettingsCard.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXSettingsCard.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXSettingsCard.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
  // Inside an expander the card changes its padding, border and height.
  if not (csLoading in ComponentState) and not (csDestroying in ComponentState) then
    LayoutContent;
end;

procedure TCWSFMXSettingsCard.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXSettingsCard.VisualState: TCWSFMXSettingsVisualState;
begin
  if FHeaderOf <> nil then
    Result := FHeaderOf.VisualState
  else if not AbsoluteEnabled then
    Result := ssvDisabled
  else if not FIsClickEnabled then
    Result := ssvNormal
  else if FDown and IsMouseOver then
    Result := ssvPressed
  else if IsMouseOver then
    Result := ssvPointerOver
  else
    Result := ssvNormal;
end;

function TCWSFMXSettingsCard.DoGetUpdateRect: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUISettingsCardFocusMargin + 1, WinUISettingsCardFocusMargin + 1);
end;

procedure TCWSFMXSettingsCard.Paint;
var
  Pal: TCWSFMXPalette;
  St: TCWSFMXSettingsVisualState;
  R, Box, IconR, ActionR: TRectF;
  B: TRectF;
  Back, HeaderColor, DescColor, IconColor: TAlphaColor;
  Radius, TL, TR, TH, Y: Single;
  Mode: TLayoutMode;
  Items: TArray<TCWSFMXSettingsCard>;
  Radii: TCWSFMXCornerRadii;
  HLines, DLines: TArray<string>;
begin
  Pal := Palette;
  St := VisualState;
  R := LocalRect;
  B := BorderThickness;
  Radius := CornerRadius;

  // The expander paints the background and the border of its header.
  if FHeaderOf = nil then
  begin
    case St of
      ssvPointerOver: Back := Pal.ControlFillSecondary;
      ssvPressed: Back := Pal.ControlFillTertiary;
    else
      Back := Pal.CardBackgroundFillDefault;
    end;
    // Background inside the border (BackgroundSizing InnerBorderEdge). A row of
    // an expander has its own background under its top line: Settings shows the
    // line over the window, not over the card.
    if IsItem then
    begin
      // The last row follows the rounded bottom corners of the expander.
      Items := TCWSFMXSettingsItems(Parent).FExpander.ItemControls;
      if (Length(Items) > 0) and (Items[High(Items)] = Self) then
        Radii := TCWSFMXCornerRadii.Create(0, 0, WinUIControlCornerRadius - 1, WinUIControlCornerRadius - 1)
      else
        Radii := TCWSFMXCornerRadii.Uniform(0);
    end
    else
      Radii := TCWSFMXCornerRadii.Uniform(Max(0, Radius - 1));
    FillRoundRectRadii(Canvas, TRectF.Create(B.Left, B.Top, R.Right - B.Right, R.Bottom - B.Bottom),
      Radii, Back, AbsoluteOpacity);
    if IsItem then
    begin
      Canvas.Fill.Kind := TBrushKind.Solid;
      Canvas.Fill.Color := Pal.CardStrokeDefault;
      Canvas.FillRect(TRectF.Create(0, 0, R.Right, B.Top), 0, 0, AllCorners, AbsoluteOpacity);
    end
    else if St = ssvPointerOver then
      DrawElevationRing(Canvas, R, Radius, Pal, AbsoluteOpacity)
    else
    begin
      if St = ssvPressed then
        Back := Pal.ControlStrokeDefault
      else
        Back := Pal.CardStrokeDefault;
      DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(Radius), B, TAlphaColors.Null, Back,
        AbsoluteOpacity);
    end;
  end;

  case St of
    ssvPressed:
      begin
        HeaderColor := Pal.TextFillSecondary;
        DescColor := Pal.TextFillSecondary;
        IconColor := Pal.TextFillSecondary;
      end;
    ssvDisabled:
      begin
        HeaderColor := Pal.TextFillDisabled;
        DescColor := Pal.TextFillDisabled;
        IconColor := Pal.TextFillDisabled;
      end;
  else
    if TAlphaColorRec(FTextColor).A > 0 then
      HeaderColor := FTextColor
    else
      HeaderColor := Pal.TextFillPrimary;
    DescColor := Pal.TextFillSecondary;
    IconColor := Pal.TextFillPrimary;
  end;

  Box := ContentBox;
  Mode := LayoutMode;
  TH := TextHeight;
  if IconVisible then
  begin
    IconR := TRectF.Create(Box.Left + WinUISettingsCardIconMarginLeft, 0,
      Box.Left + WinUISettingsCardIconMarginLeft + WinUISettingsCardIconSize, WinUISettingsCardIconSize);
    if Mode = lmRight then
      IconR.Offset(0, Floor(Box.Top + (Box.Height - WinUISettingsCardIconSize) / 2 + 0.5))
    else
      IconR.Offset(0, Floor(Box.Top + (TH - WinUISettingsCardIconSize) / 2 + 0.5));
    IconR.Inflate(-(WinUISettingsCardIconSize - WinUISettingsCardIconGlyphSize) / 2,
      -(WinUISettingsCardIconSize - WinUISettingsCardIconGlyphSize) / 2);
    FIcon.PaintTwoTone(Canvas, IconR, IconColor, IconAccentColor(Pal, IconColor, St = ssvDisabled),
      AbsoluteOpacity);
  end;

  if ActionIconShown then
  begin
    ActionR := TRectF.Create(Box.Right - WinUISettingsCardActionIconSize,
      Round(Box.Top + (Box.Height - WinUISettingsCardActionIconSize) / 2), Box.Right, 0);
    ActionR.Bottom := ActionR.Top + WinUISettingsCardActionIconSize;
    DrawIconGlyph(Canvas, ActionR, GlyphChevronRight, WinUISymbolFontFamily, 12, IconColor,
      AbsoluteOpacity);
  end;

  if (Mode <> lmLeft) and (TH > 0) then
  begin
    TL := TextLeft;
    TR := TextRight;
    HLines := HeaderLines(TR - TL);
    DLines := DescriptionLines(TR - TL);
    if Mode = lmRight then
      Y := Round(Box.Top + (Box.Height - TH) / 2)
    else
      Y := Box.Top;
    DrawLines(Canvas, TL, Y, TR, HLines, WinUISettingsCardHeaderFontSize, WinUISettingsCardHeaderLinePitch,
      WinUISettingsCardHeaderLineHeight, HeaderColor, AbsoluteOpacity);
    Y := Y + BlockHeight(Length(HLines), WinUISettingsCardHeaderLinePitch);
    DrawLines(Canvas, TL, Y, TR, DLines, WinUISettingsCardDescriptionFontSize,
      WinUISettingsCardDescriptionLinePitch, WinUISettingsCardDescriptionLineHeight, DescColor,
      AbsoluteOpacity);
  end;

  if FFocusVisual and IsFocused then
  begin
    R.Inflate(WinUISettingsCardFocusMargin, WinUISettingsCardFocusMargin);
    DrawFocusRing(Canvas, R, Radius + WinUISettingsCardFocusMargin, Pal, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXSettingsCard.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FPointerFocus := True;
  FFocusVisual := False;
  if FIsClickEnabled and (Button = TMouseButton.mbLeft) then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  Repaint;
end;

procedure TCWSFMXSettingsCard.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if Button = TMouseButton.mbLeft then
  begin
    FDown := False;
    Repaint;
  end;
end;

procedure TCWSFMXSettingsCard.Click;
begin
  // Only a clickable card fires OnClick (a plain card is a layout).
  if FIsClickEnabled then
    inherited;
end;

procedure TCWSFMXSettingsCard.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if FIsClickEnabled and ((KeyChar = ' ') or (Key = vkSpace)) and (Shift = []) then
  begin
    FFocusVisual := True;
    Click;
    Key := 0;
    KeyChar := #0;
  end;
end;

procedure TCWSFMXSettingsCard.DoMouseEnter;
begin
  inherited;
  if FIsClickEnabled then
    Repaint;
end;

procedure TCWSFMXSettingsCard.DoMouseLeave;
begin
  inherited;
  if FIsClickEnabled then
    Repaint;
end;

procedure TCWSFMXSettingsCard.DoEnter;
begin
  inherited;
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXSettingsCard.DoExit;
begin
  inherited;
  FFocusVisual := False;
  Repaint;
end;

procedure TCWSFMXSettingsCard.DoDeactivate;
begin
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXSettingsCard.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXSettingsCard.EnabledChanged;
begin
  inherited;
  FDown := False;
  Repaint;
end;

{ TCWSFMXSettingsExpanderHeader }

procedure TCWSFMXSettingsExpanderHeader.ContentChanged;
begin
  LayoutContent;
end;

{ TCWSFMXSettingsItems }

procedure TCWSFMXSettingsItems.DoRealign;
begin
  // The rows are stacked by the expander (TContent.DoRealign would only
  // realign the expander again).
  if FExpander <> nil then
    FExpander.LayoutAll;
end;

procedure TCWSFMXSettingsItems.ContentChanged;
begin
  inherited;
  if FExpander <> nil then
    FExpander.LayoutAll;
end;

{ TCWSFMXSettingsExpander }

constructor TCWSFMXSettingsExpander.Create(AOwner: TComponent);
begin
  inherited;
  FAnimations := True;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  DisabledOpacity := 1;
  FCreating := True;
  try
    FHeaderCard := TCWSFMXSettingsExpanderHeader.Create(Self);
    FHeaderCard.FHeaderOf := Self;
    FHeaderCard.Stored := False;
    FHeaderCard.Locked := True;
    // Clicks go through to the expander (its controls still get theirs).
    FHeaderCard.HitTest := False;
    FHeaderCard.TabStop := False;
    FHeaderCard.SetAcceptsControls(False);
    FHeaderCard.Parent := Self;
    FItems := TCWSFMXSettingsItems.Create(Self);
    FItems.FExpander := Self;
    FItems.Stored := False;
    FItems.Locked := True;
    FItems.ClipChildren := True;
    FItems.HitTest := False;
    FItems.Visible := False;
    FItems.Parent := Self;
  finally
    FCreating := False;
  end;
  SetSize(400, WinUISettingsCardMinHeight + 1);
end;

destructor TCWSFMXSettingsExpander.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TCWSFMXSettingsExpander.Loaded;
begin
  inherited;
  LayoutAll;
end;

procedure TCWSFMXSettingsExpander.DoAddObject(const AObject: TFmxObject);
begin
  if FCreating or (FItems = nil) or (FHeaderCard = nil) or not (AObject is TControl) then
    inherited
  else if AObject is TCWSFMXSettingsCard then
  begin
    // Cards become the rows.
    FItems.AddObject(AObject);
    // Dropped in the designer: show where it went.
    if (csDesigning in ComponentState) and not (csLoading in ComponentState) and not FIsExpanded then
      IsExpanded := True;
    LayoutAll;
  end
  else
    // Any other control goes to the header, left of the chevron.
    FHeaderCard.AddObject(AObject);
end;

procedure TCWSFMXSettingsExpander.DoRemoveObject(const AObject: TFmxObject);
begin
  inherited;
  if not (csDestroying in ComponentState) then
    LayoutAll;
end;

function TCWSFMXSettingsExpander.AddItem(const AHeader, ADescription: string): TCWSFMXSettingsCard;
begin
  Result := TCWSFMXSettingsCard.Create(Owner);
  Result.Header := AHeader;
  Result.Description := ADescription;
  // After the last row.
  Result.Position.Y := ItemsHeight + 1;
  Result.Parent := Self;
end;

function TCWSFMXSettingsExpander.GetItemCount: Integer;
begin
  Result := Length(ItemControls);
end;

function TCWSFMXSettingsExpander.GetItem(const AIndex: Integer): TCWSFMXSettingsCard;
begin
  Result := ItemControls[AIndex];
end;

function TCWSFMXSettingsExpander.GetHeader: string;
begin
  Result := FHeaderCard.Header;
end;

procedure TCWSFMXSettingsExpander.SetHeader(const AValue: string);
begin
  FHeaderCard.Header := AValue;
end;

function TCWSFMXSettingsExpander.GetDescription: string;
begin
  Result := FHeaderCard.Description;
end;

procedure TCWSFMXSettingsExpander.SetDescription(const AValue: string);
begin
  FHeaderCard.Description := AValue;
end;

function TCWSFMXSettingsExpander.GetIcon: TCWSFMXIcon;
begin
  Result := FHeaderCard.Icon;
end;

procedure TCWSFMXSettingsExpander.SetIcon(const AValue: TCWSFMXIcon);
begin
  FHeaderCard.Icon := AValue;
end;

function TCWSFMXSettingsExpander.GetTextColor: TAlphaColor;
begin
  Result := FHeaderCard.TextColor;
end;

procedure TCWSFMXSettingsExpander.SetTextColor(const AValue: TAlphaColor);
begin
  FHeaderCard.TextColor := AValue;
end;

procedure TCWSFMXSettingsExpander.SetIsExpanded(const AValue: Boolean);
begin
  if FIsExpanded = AValue then
    Exit;
  FIsExpanded := AValue;
  if csLoading in ComponentState then
    Exit;
  if FAnimations and not (csDesigning in ComponentState) and (ItemsHeight > 0) then
  begin
    if AValue then
      FAnimation := seaExpand
    else
      FAnimation := seaCollapse;
    FAnimStart := TCWSFMXAnimator.NowMs;
    if FTimer = nil then
    begin
      FTimer := TCWSFMXAnimationTimer.Create(Self);
      FTimer.OnTimer := TimerTick;
    end;
    FTimer.Enabled := True;
  end
  else
    FAnimation := seaNone;
  LayoutAll;
  Repaint;
  DoExpandedChanged;
end;

procedure TCWSFMXSettingsExpander.DoExpandedChanged;
begin
  if Assigned(FOnExpandedChanged) then
    FOnExpandedChanged(Self);
end;

procedure TCWSFMXSettingsExpander.TimerTick(Sender: TObject);
begin
  if TCWSFMXAnimator.NowMs - FAnimStart >= WinUISettingsExpanderResizeMs then
  begin
    FAnimation := seaNone;
    FTimer.Enabled := False;
  end;
  LayoutAll;
  Repaint;
end;

function TCWSFMXSettingsExpander.ExpandProgress: Single;
var
  T: Single;
begin
  T := EnsureRange((TCWSFMXAnimator.NowMs - FAnimStart) / WinUISettingsExpanderResizeMs, 0, 1);
  case FAnimation of
    seaExpand:
      Result := CubicBezier(0, 0, 0, 1, T);
    seaCollapse:
      Result := 1 - CubicBezier(0, 0, 0, 1, T);
  else
    if FIsExpanded then
      Result := 1
    else
      Result := 0;
  end;
end;

function TCWSFMXSettingsExpander.ItemsShown: Boolean;
begin
  // The rows area is there (the height is above the collapsed one).
  Result := (FIsExpanded or (FAnimation = seaCollapse)) and (Length(ItemControls) > 0);
end;

function TCWSFMXSettingsExpander.RowsOpacity: Single;
begin
  if FAnimation = seaExpand then
    Result := EnsureRange((TCWSFMXAnimator.NowMs - FAnimStart - WinUISettingsExpanderFadeDelayMs) /
      WinUISettingsExpanderFadeMs, 0, 1)
  else
    Result := 1;
end;

function TCWSFMXSettingsExpander.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXSettingsExpander.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXSettingsExpander.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXSettingsExpander.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXSettingsExpander.HeaderHeight: Single;
begin
  // The top border and the header card; the line under the header is the top
  // border of the first row, or the bottom border.
  Result := 1 + FHeaderCard.Height;
end;

function TCWSFMXSettingsExpander.ChevronRect: TRectF;
var
  H, Right: Single;
begin
  H := HeaderHeight;
  Right := Width - 1 - WinUISettingsExpanderChevronMargin;
  // Centered between the top border and the line under the header, on a
  // whole pixel, plus 1 px: the glyph drawn by FMX in the centered box lands
  // 1 px above the FontIcon of Settings (apex 32 px under the top border).
  Result := TRectF.Create(Right - WinUISettingsExpanderChevronBoxSize,
    Floor((1 + H - WinUISettingsExpanderChevronBoxSize) / 2 + 0.5) + 1, Right, 0);
  Result.Bottom := Result.Top + WinUISettingsExpanderChevronBoxSize;
end;

function TCWSFMXSettingsExpander.ItemControls: TArray<TCWSFMXSettingsCard>;
var
  L: TList<TCWSFMXSettingsCard>;
  I: Integer;
begin
  L := TList<TCWSFMXSettingsCard>.Create;
  try
    if FItems <> nil then
      for I := 0 to FItems.ChildrenCount - 1 do
        if (FItems.Children[I] is TCWSFMXSettingsCard) and TCWSFMXSettingsCard(FItems.Children[I]).Visible then
          L.Add(TCWSFMXSettingsCard(FItems.Children[I]));
    if (csDesigning in ComponentState) and (FAnimation = seaNone) then
    begin
      // Rows dragged in the designer take their place by position (and keep
      // it in the child order for the form file).
      L.Sort(TComparer<TCWSFMXSettingsCard>.Construct(
        function(const A, B: TCWSFMXSettingsCard): Integer
        begin
          Result := CompareValue(A.Position.Y, B.Position.Y);
          if Result = 0 then
            Result := CompareValue(A.Index, B.Index);
        end));
      for I := 1 to L.Count - 1 do
        if L[I].Index < L[I - 1].Index then
          L[I].Index := L[I - 1].Index;
    end;
    Result := L.ToArray;
  finally
    L.Free;
  end;
end;

function TCWSFMXSettingsExpander.ItemsHeight: Single;
var
  C: TCWSFMXSettingsCard;
begin
  Result := 0;
  for C in ItemControls do
    Result := Result + C.Height;
end;

function TCWSFMXSettingsExpander.CollapsedHeight: Single;
begin
  Result := HeaderHeight + 1;
end;

function TCWSFMXSettingsExpander.ExpandedHeight: Single;
begin
  Result := HeaderHeight + ItemsHeight + 1;
end;

procedure TCWSFMXSettingsExpander.LayoutItems;
var
  C: TCWSFMXSettingsCard;
  Y: Single;
begin
  // The rows stay in place (no slide); the items host clips them to the
  // height the expander has reached and fades them in.
  Y := 0;
  for C in ItemControls do
  begin
    C.SetBounds(0, Y, FItems.Width, C.Height);
    Y := Y + C.Height;
  end;
end;

procedure TCWSFMXSettingsExpander.LayoutAll;
var
  H, HeaderW: Single;
  Shown, Rows: Boolean;
begin
  if FLayingOut or (FItems = nil) or (FHeaderCard = nil) or (csLoading in ComponentState) or
    (csDestroying in ComponentState) then
    Exit;
  FLayingOut := True;
  try
    // The header card ends where the chevron button starts; it sets its own
    // height (wrapped text, content under the header when narrow).
    HeaderW := Max(0, Width - 1 - WinUISettingsExpanderChevronMargin -
      WinUISettingsExpanderChevronBoxSize - 1);
    if not SameValue(FHeaderCard.Width, HeaderW, 0.01) or (FHeaderCard.Position.X <> 1) or
      (FHeaderCard.Position.Y <> 1) then
      FHeaderCard.SetBounds(1, 1, HeaderW, FHeaderCard.Height);
    FHeaderCard.LayoutContent;
    H := HeaderHeight;

    Shown := ItemsShown;
    // Height first (a height change realigns the children), then the rows.
    // The height follows the animation; the rows are shown only while
    // expanded (collapsing hides them at once, as Settings does).
    if not (Align in [TAlignLayout.Client, TAlignLayout.Contents, TAlignLayout.Left, TAlignLayout.Right,
      TAlignLayout.MostLeft, TAlignLayout.MostRight, TAlignLayout.VertCenter]) then
    begin
      if Shown then
        Height := CollapsedHeight + Round(ItemsHeight * ExpandProgress)
      else
        Height := CollapsedHeight;
    end;
    Rows := FIsExpanded and Shown;
    if Rows then
      FItems.SetBounds(1, H, Max(0, Width - 2), Max(0, Min(ItemsHeight, Height - H - 1)))
    else
      FItems.SetBounds(1, H, Max(0, Width - 2), 0);
    FItems.Visible := Rows;
    FItems.Opacity := RowsOpacity;
    if Rows then
      LayoutItems;
  finally
    FLayingOut := False;
  end;
end;

procedure TCWSFMXSettingsExpander.DoRealign;
begin
  inherited;
  LayoutAll;
end;

procedure TCWSFMXSettingsExpander.Resize;
begin
  inherited;
  LayoutAll;
end;

function TCWSFMXSettingsExpander.VisualState: TCWSFMXSettingsVisualState;
begin
  if not AbsoluteEnabled then
    Result := ssvDisabled
  else if FDown and FHeaderHot then
    Result := ssvPressed
  else if FHeaderHot then
    Result := ssvPointerOver
  else
    Result := ssvNormal;
end;

function TCWSFMXSettingsExpander.DoGetUpdateRect: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUISettingsCardFocusMargin + 1, WinUISettingsCardFocusMargin + 1);
end;

procedure TCWSFMXSettingsExpander.Paint;
var
  Pal: TCWSFMXPalette;
  St: TCWSFMXSettingsVisualState;
  R, HeadR, ChevR, FocusR: TRectF;
  H, Inner: Single;
  HeaderBack, ChevColor: TAlphaColor;
  Radii: TCWSFMXCornerRadii;
  Shown: Boolean;
begin
  Pal := Palette;
  St := VisualState;
  R := LocalRect;
  H := HeaderHeight;
  Shown := ItemsShown;
  Inner := WinUIControlCornerRadius - 1;

  // The rows paint their own background. While the height animates, the rows
  // area left free (or not yet faded in) stays empty, as on Settings.
  case St of
    ssvPointerOver: HeaderBack := Pal.ControlFillSecondary;
    ssvPressed: HeaderBack := Pal.ControlFillTertiary;
  else
    HeaderBack := Pal.CardBackgroundFillDefault;
  end;
  if Shown then
  begin
    HeadR := TRectF.Create(1, 1, R.Right - 1, H);
    Radii := TCWSFMXCornerRadii.Create(Inner, Inner, 0, 0);
  end
  else
  begin
    HeadR := TRectF.Create(1, 1, R.Right - 1, R.Bottom - 1);
    Radii := TCWSFMXCornerRadii.Uniform(Inner);
  end;
  FillRoundRectRadii(Canvas, HeadR, Radii, HeaderBack, AbsoluteOpacity);
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius),
    TRectF.Create(1, 1, 1, 1), TAlphaColors.Null, Pal.CardStrokeDefault, AbsoluteOpacity);

  case St of
    ssvPressed: ChevColor := Pal.TextFillSecondary;
    ssvDisabled: ChevColor := Pal.TextFillDisabled;
  else
    ChevColor := Pal.TextFillPrimary;
  end;

  // Chevron: down when collapsed, up when expanded; Settings swaps it at once
  // (no rotation).
  ChevR := ChevronRect;
  if FIsExpanded then
    DrawIconGlyph(Canvas, ChevR, GlyphChevronUp, WinUISymbolFontFamily,
      WinUISettingsExpanderChevronGlyphSize, ChevColor, AbsoluteOpacity)
  else
    DrawIconGlyph(Canvas, ChevR, GlyphChevronDown, WinUISymbolFontFamily,
      WinUISettingsExpanderChevronGlyphSize, ChevColor, AbsoluteOpacity);

  if FFocusVisual and IsFocused then
  begin
    FocusR := TRectF.Create(0, 0, R.Right, H + 1);
    FocusR.Inflate(WinUISettingsCardFocusMargin, WinUISettingsCardFocusMargin);
    DrawFocusRing(Canvas, FocusR, WinUIControlCornerRadius + WinUISettingsCardFocusMargin, Pal,
      AbsoluteOpacity);
  end;
end;

procedure TCWSFMXSettingsExpander.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  FPointerFocus := True;
  FFocusVisual := False;
  FHeaderHot := Y < HeaderHeight + 1;
  if (Button = TMouseButton.mbLeft) and FHeaderHot then
    FDown := True;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  Repaint;
  FHeaderCard.Repaint;
end;

procedure TCWSFMXSettingsExpander.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Hot: Boolean;
begin
  inherited;
  Hot := (Y >= 0) and (Y < HeaderHeight + 1) and (X >= 0) and (X < Width);
  if Hot <> FHeaderHot then
  begin
    FHeaderHot := Hot;
    Repaint;
    FHeaderCard.Repaint;
  end;
end;

procedure TCWSFMXSettingsExpander.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasDown: Boolean;
begin
  WasDown := FDown;
  FDown := False;
  inherited;
  if WasDown and (Button = TMouseButton.mbLeft) and (Y >= 0) and (Y < HeaderHeight + 1) and
    (X >= 0) and (X < Width) then
    IsExpanded := not IsExpanded;
  Repaint;
  FHeaderCard.Repaint;
end;

procedure TCWSFMXSettingsExpander.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if Shift <> [] then
    Exit;
  if (KeyChar = ' ') or (Key = vkSpace) or (Key = vkReturn) then
  begin
    FFocusVisual := True;
    IsExpanded := not IsExpanded;
    Key := 0;
    KeyChar := #0;
  end
  else if (Key = vkRight) and not FIsExpanded then
  begin
    FFocusVisual := True;
    IsExpanded := True;
    Key := 0;
  end
  else if (Key = vkLeft) and FIsExpanded then
  begin
    FFocusVisual := True;
    IsExpanded := False;
    Key := 0;
  end;
end;

procedure TCWSFMXSettingsExpander.DoMouseLeave;
begin
  inherited;
  FHeaderHot := False;
  Repaint;
  FHeaderCard.Repaint;
end;

procedure TCWSFMXSettingsExpander.DoEnter;
begin
  inherited;
  FFocusVisual := not (FPointerFocus or FDown) and LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSFMXSettingsExpander.DoExit;
begin
  inherited;
  FFocusVisual := False;
  Repaint;
end;

procedure TCWSFMXSettingsExpander.DoDeactivate;
begin
  FActivationFocusVisual.Save(FFocusVisual);
  FDeactivated := True;
  inherited;
end;

procedure TCWSFMXSettingsExpander.DoActivate;
begin
  inherited;
  if FDeactivated then
  begin
    FDeactivated := False;
    FFocusVisual := FActivationFocusVisual.Restore;
    Repaint;
  end;
end;

procedure TCWSFMXSettingsExpander.EnabledChanged;
begin
  inherited;
  FDown := False;
  Repaint;
  FHeaderCard.Repaint;
end;


{ TCWSFMXSettingsExpander tab order }

function TCWSFMXSettingsExpander.GetTabListClass: TTabListClass;
begin
  Result := TCWSFMXPartsTabList;
end;

end.
