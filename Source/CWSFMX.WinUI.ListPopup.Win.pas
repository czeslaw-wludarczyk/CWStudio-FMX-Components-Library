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

unit CWSFMX.WinUI.ListPopup.Win;

{ Drop down list of the WinUI 3 ComboBox on Windows: the popup window of
  CWSFMX.WinUI.PopupWindow.Win with a list of strings in it, one of them
  selected and marked with the accent indicator of WinUI.

  PIXELS (measured at 100 % scaling on the WinUI Gallery ComboBox page, dark
  theme, a 200 px wide ComboBox with four items)

  - The popup is exactly as wide as the ComboBox and aligned with its left
    edge; it has a 1 px border and the 8 px OverlayCornerRadius.
  - Items: 33 px high, 4 px apart (the first one 6 px below the border, the
    last one 6 px above it), the highlight 6 px from the left and the right
    edge of the popup, with the 4 px ControlCornerRadius.
  - Text starts 12 px inside the highlight (so 19 px from the left edge of the
    popup), its capitals centered in the item.
  - Selection indicator: 3 x 16 px, 1 px inside the highlight, vertically
    centered, in the accent color.
  - Placement: the highlight of the selected item lands on the box - the popup
    top edge is 6 px above the top edge of the ComboBox, minus 37 px for every
    item before the selected one. A popup that would leave the monitor is
    moved back onto it and the list is scrolled instead.

  - Item states: the fills are the Subtle brushes, not the Control ones the
    resources name. Measured over the fallback background of the popup, dark
    theme: background 0x2D, an item under the pointer 0x3A, the selected item
    0x3B, the selected item under the pointer 0x37; light theme: background
    0xF9, under the pointer 0xF1. ControlFillSecondary, which the ComboBox
    resources list, is in the light theme the colour of the popup itself and
    would leave the item under the pointer invisible.

  SCROLL BAR (measured at 100 % scaling on the navigation pane of the WinUI
  Gallery, which is the same WinUI ScrollBar; no list of the Gallery ComboBox
  samples is long enough to scroll)

  - At rest only a 2 px thumb, its right edge 4 px from the inner edge of the
    surface, in ControlStrongFillDefault. The 16 px of the two arrow buttons
    are reserved at every phase, so the thumb stands in the same place before
    and after the bar expands - only its width grows. Measured on the
    resolution list of the Windows Settings, which is the same WinUI
    ComboBox: the thumb reads y 372..616 both at rest and expanded, and with
    the list scrolled to the top it starts 16 px below the inner edge.
  - Under the pointer the bar grows into a 12 px track whose right edge sits
    1 px from that inner edge, with the thumb centered in it at 6 px and a
    16 px arrow button closing each end. The arrow is the solid 8 x 6 px
    caret of DrawWinUICaret in ControlStrongFillDefault, TextFillSecondary
    while the pointer is on its button; the button itself takes no fill. The
    Lottie animation WinUI plays on a pressed arrow is not reproduced.
    The track reads the fallback colour of the flyout - inside this popup it
    is the colour of the popup itself, as it is in WinUI.
  - Timing, read frame by frame off the Gallery: the bar waits 0.4 s under
    the pointer and then grows over 0.07 s; once the pointer leaves it waits
    0.5 s and shrinks back over 0.13 s.
  - The bar works like a list scroll bar: the arrows scroll one item and
    repeat while held, the track pages, and the thumb drags. The items run
    under the bar, so a point on the bar belongs to the bar and never to the
    item behind it.

  The background of the WinUI popup is acrylic; this one is the solid fallback
  color of that brush (no Skia, no DWM backdrop for a layered window). A list
  taller than the monitor scrolls with the wheel, the keyboard and that scroll
  bar. }

interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, System.SysUtils,
  System.Classes, FMX.Types, FMX.Graphics, CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics,
  CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.PopupWindow.Win, CWSFMX.WinUI.Animator;

const
  { ComboBox_themeresources.xaml plus the measurements above. }
  WinUIComboPopupItemHeight = 33;      // measured on Gallery (ComboBoxItemThemeMinHeight 32)
  WinUIComboPopupItemGap = 4;          // space between two item highlights
  WinUIComboPopupPadding = 6;          // fill over and under the highlights
  { Measured on Gallery: the highlight of an item starts 5 px from the inner
    edge of the border on both sides, 1 px less than over and under it. }
  WinUIComboPopupPaddingX = 5;         // fill left and right of the highlights
  WinUIComboPopupItemPaddingX = 12;    // highlight left edge to the text origin
  WinUIComboPopupIndicatorWidth = 3;   // selection indicator (3 x 16)
  WinUIComboPopupIndicatorHeight = 16;
  WinUIComboPopupIndicatorInset = 1;   // from the left edge of the highlight
  WinUIComboPopupIndicatorRadius = 1.5;
  { Scroll bar of the list. Measured at 100 % scale on the scroll bar of the
    WinUI Gallery navigation pane (no list of the ComboBox samples scrolls):
    the 12 px track of the bar sits 1 px from the inner edge of the pane, the
    thumb is centered in it - 2 px wide at rest, 6 px under the pointer, both
    with their right edge 4 px from that inner edge - and an arrow button
    16 px long closes each end of the track. The margins below are counted
    from the outer edge of the popup, which has a 1 px border.
    The room for the two buttons is reserved whether they are drawn or not:
    measured on the resolution list of the Windows Settings (the same WinUI
    ComboBox), the thumb stands in exactly the same place before and after
    the bar expands - only its width grows. }
  WinUIComboPopupScrollWidth = 2;      // thumb of the scroll bar at rest
  WinUIComboPopupScrollMargin = 5;     // thumb right edge to the surface edge
  WinUIComboPopupScrollThumbWidth = 6; // thumb under the pointer
  WinUIComboPopupScrollTrackWidth = 12;
  WinUIComboPopupScrollTrackMargin = 2;// track right edge to the surface edge
  WinUIComboPopupScrollTrackRadius = 4;
  WinUIComboPopupScrollButton = 16;    // arrow button at each end of the track
  WinUIComboPopupScrollMinThumb = 16;
  { Timing of the expansion, measured frame by frame on the same scroll bar:
    the bar waits 0.4 s under the pointer, grows over 0.07 s, and once the
    pointer leaves it waits 0.5 s and shrinks back over 0.13 s. }
  WinUIComboPopupScrollExpandDelay = 400;
  WinUIComboPopupScrollExpandTime = 67;
  WinUIComboPopupScrollCollapseDelay = 500;
  WinUIComboPopupScrollCollapseTime = 133;
  { Auto repeat of a held arrow button, as in the common controls. }
  WinUIComboPopupScrollRepeatDelay = 250;
  WinUIComboPopupScrollRepeatTime = 50;
  { Wheel notch of a list: three items, as in WinUI. }
  WinUIComboPopupWheelItems = 3;

type
  /// <summary>Look of the drop down list: the WinUI 3 ComboBox popup.</summary>
  TCWSFMXListPopupStyle = record
    Dark: Boolean;
    Background: TAlphaColor;
    Border: TAlphaColor;
    Text: TAlphaColor;
    DisabledText: TAlphaColor;
    /// <summary>Item under the pointer / pressed, not selected.</summary>
    HoverBackground: TAlphaColor;
    PressedBackground: TAlphaColor;
    /// <summary>The selected item at rest / under the pointer / pressed.</summary>
    SelectedBackground: TAlphaColor;
    SelectedHoverBackground: TAlphaColor;
    SelectedPressedBackground: TAlphaColor;
    /// <summary>Selection indicator (the accent bar on the left).</summary>
    Indicator: TAlphaColor;
    /// <summary>Thumb of the scroll bar of a list that does not fit.</summary>
    ScrollThumb: TAlphaColor;
    /// <summary>Track behind the thumb while the bar is expanded.</summary>
    ScrollTrack: TAlphaColor;
    /// <summary>Arrow of a scroll bar button / the arrow under the pointer.</summary>
    ScrollArrow: TAlphaColor;
    ScrollArrowHover: TAlphaColor;
    FontFamily: string;
    FontSize: Single;
    ItemHeight: Single;
    /// <summary>Corner radius of an item highlight (ControlCornerRadius).</summary>
    ItemCornerRadius: Single;
    /// <summary>Corner radius of the popup (OverlayCornerRadius).</summary>
    CornerRadius: Single;
    /// <summary>Acrylic backdrop behind the list (Windows 11 with transparency
    /// effects on; Background otherwise). Gallery shows acrylic noise there.</summary>
    Acrylic: Boolean;
    /// <summary>Draw the flyout shadow of the library (WinUIFlyoutShadow).</summary>
    Shadow: Boolean;
    /// <summary>Defaults of the ComboBox popup in APalette colors.</summary>
    class function FromPalette(const APalette: TCWSFMXPalette): TCWSFMXListPopupStyle; static;
  end;

  /// <summary>Drop down list of a ComboBox.</summary>
  TCWSFMXListPopupWin = class(TCWSFMXCustomPopupWin)
  private
    FItems: TArray<string>;
    FSelected: Integer;
    FStyle: TCWSFMXListPopupStyle;
    /// <summary>Width of the popup surface in pixels (the width of the box).</summary>
    FSurfaceWidth: Integer;
    /// <summary>Top edge of the ComboBox in screen pixels, for the placement.</summary>
    FBoxTop: Integer;
    /// <summary>Height of the ComboBox in screen pixels (the adjacent mode
    /// opens the list right under its bottom edge).</summary>
    FBoxHeight: Integer;
    /// <summary>True for an editable ComboBox: measured on Gallery, its list
    /// does not cover the box - it opens under it, or over it when the screen
    /// leaves no room.</summary>
    FAdjacent: Boolean;
    /// <summary>The owner keeps typing while the list is open (AutoSuggestBox):
    /// only Up, Down, Escape and Enter on a highlighted item stay here.</summary>
    FTypingMode: Boolean;
    /// <summary>Highest list in design units (0 = no limit), the
    /// MaxSuggestionListHeight of an AutoSuggestBox.</summary>
    FMaxListHeight: Single;
    /// <summary>Most items shown at once (0 = no limit); more scroll.</summary>
    FMaxVisibleItems: Integer;
    // Double: a list of hundreds of thousands of items is taller than what a
    // Single holds to the pixel (16,777,216).
    FScroll: Double;
    FMaxScroll: Double;
    FContentHeight: Double;
    // Middle of the capitals of an item relative to the middle of the item.
    FTextCenter: Single;
    /// <summary>How far the scroll bar is expanded: 0 is the thin thumb of
    /// the rest state, 1 the track with its two arrow buttons.</summary>
    FBarPhase: Single;
    /// <summary>The pointer is over the strip of the scroll bar.</summary>
    FBarOver: Boolean;
    /// <summary>Tick the expansion may start at (WinUI waits before it) and
    /// tick of the last animated frame.</summary>
    FBarStartTick: Double;
    FBarTick: Double;
    /// <summary>Arrow button under the pointer / held down: 0 up, 1 down,
    /// -1 none.</summary>
    FArrowHot: Integer;
    FArrowDown: Integer;
    /// <summary>Tick the held button or the held track repeats at.</summary>
    FRepeatTick: Double;
    /// <summary>The track under the pointer pages the list while held.</summary>
    FTrackDown: Boolean;
    FTrackDownBelow: Boolean;
    /// <summary>The thumb is being dragged, with the grab point inside it.</summary>
    FDragging: Boolean;
    FDragGrab: Single;
    FTimerOn: Boolean; // subscribed to TCWSFMXAnimator
    /// <summary>Last point of the pointer in the surface, for the repeats of
    /// a held button and a held track, which only run while the pointer is
    /// still on what it pressed.</summary>
    FBarPoint: TPointF;
    function ItemPitch: Single;
    function ViewHeight: Single;
    /// <summary>Top edge of an item highlight, not scrolled. The items stand at
    /// a constant pitch, so it is computed instead of stored per item.</summary>
    function ItemTop(const AIndex: Integer): Double;
    /// <summary>Rect of an item highlight, not scrolled.</summary>
    function ItemRect(const AIndex: Integer): TRectF;
    /// <summary>Rect of an item highlight, scrolled.</summary>
    function VisibleRect(const AIndex: Integer): TRectF;
    /// <summary>Range of the items that may touch the surface (a little
    /// wider than the visible ones; the caller tests every item of it).</summary>
    procedure VisibleRange(out AFirst, ALast: Integer);
    procedure SetScroll(const AValue: Double);
    procedure EnsureVisible(const AIndex: Integer);
    /// <summary>True when the list does not fit and the bar is painted.</summary>
    function BarVisible: Boolean;
    /// <summary>Track of the expanded bar, the strip the pointer expands the
    /// bar in.</summary>
    function TrackRect: TRectF;
    /// <summary>Arrow buttons at the ends of the track.</summary>
    function UpButtonRect: TRectF;
    function DownButtonRect: TRectF;
    /// <summary>Thumb at the current phase of the expansion.</summary>
    function ThumbRect: TRectF;
    /// <summary>Arrow button at a point in the surface, -1 for none.</summary>
    function ArrowAt(const AX, AY: Single): Integer;
    procedure SetBarOver(const AValue: Boolean);
    procedure SetArrowHot(const AValue: Integer);
    procedure StepBar;
    procedure StartTimer;
    procedure StopTimerWhenIdle;
    procedure AnimTick(const AFrameMs: Double);
    /// <summary>One item up or down, as an arrow button of WinUI does.</summary>
    procedure ScrollLine(const ADown: Boolean);
    /// <summary>One view up or down, as a click on the track does.</summary>
    procedure ScrollPage(const ADown: Boolean);
    procedure DragThumbTo(const AY: Single);
    /// <summary>Ends a press on the bar and lets the mouse go.</summary>
    procedure EndBarPress;
    /// <summary>True while a held button or a held track still has work: the
    /// pointer is on what it pressed and the thumb has not reached it.</summary>
    function RepeatPending: Boolean;
  protected
    procedure Measure; override;
    procedure RenderContent; override;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>; override;
    function SurfaceCornerRadius: Single; override;
    function HasShadow: Boolean; override;
    function ItemCount: Integer; override;
    function ItemAt(const AX, AY: Integer): Integer; override;
    function HandleKey(const AKey: Word): Boolean; override;
    function PassKey(const AKey: Word): Boolean; override;
    function HandleWheel(const ADelta: Integer): Boolean; override;
    procedure AdjustPosition(var APoint: TPoint; const AWork: TRect); override;
    function WndProc(const AMsg: UINT; const AWParam: WPARAM;
      const ALParam: LPARAM): LRESULT; override;
  public
    procedure Close; override;
    /// <summary>Opens the list under / over the box.</summary>
    /// <param name="ASelected">Index of the selected item, -1 for none.</param>
    /// <param name="AWidth">Width of the popup in screen pixels (the box).</param>
    /// <param name="ABoxRect">The ComboBox in screen pixels: the selected item
    /// is placed on it.</param>
    /// <param name="AAdjacent">True opens the list under the box instead of
    /// over it (the editable ComboBox of WinUI).</param>
    procedure Popup(const AOwnerWnd: HWND; const AItems: TArray<string>;
      const ASelected: Integer; const AStyle: TCWSFMXListPopupStyle; const ABoxRect: TRect;
      const AAdjacent: Boolean = False);
    /// <summary>Index the keyboard is on while the list is open, -1 for none.</summary>
    function HotIndex: Integer;
    property TypingMode: Boolean read FTypingMode write FTypingMode;
    property MaxListHeight: Single read FMaxListHeight write FMaxListHeight;
    property MaxVisibleItems: Integer read FMaxVisibleItems write FMaxVisibleItems;
    /// <summary>A key the owner received while the list is open (typing
    /// mode): Up, Down, Escape and Enter act as in the list. True when used.</summary>
    function OwnerKey(const AKey: Word): Boolean;
  end;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.Math, Winapi.MultiMon;

{ TCWSFMXListPopupStyle }

class function TCWSFMXListPopupStyle.FromPalette(
  const APalette: TCWSFMXPalette): TCWSFMXListPopupStyle;
begin
  Result := Default(TCWSFMXListPopupStyle);
  Result.Dark := APalette.IsDark;
  Result.Background := APalette.AcrylicBackgroundFillDefaultFallback;
  Result.Border := APalette.SurfaceStrokeFlyout;
  Result.Text := APalette.TextFillPrimary;
  Result.DisabledText := APalette.TextFillDisabled;
  { ComboBoxItem states. Measured on Gallery over the fallback background of
    the popup: dark hover 0x3A, selected 0x3B, selected under the pointer 0x37
    over a background of 0x2D; light hover 0xF1 over 0xF9. Those are the
    Subtle fills - the Control fills, which the resources name, are in the
    light theme the colour of the popup itself and leave the item under the
    pointer invisible. }
  Result.HoverBackground := APalette.SubtleFillSecondary;
  Result.PressedBackground := APalette.SubtleFillTertiary;
  Result.SelectedBackground := APalette.SubtleFillSecondary;
  Result.SelectedHoverBackground := APalette.SubtleFillTertiary;
  Result.SelectedPressedBackground := APalette.SubtleFillSecondary;
  Result.Indicator := APalette.AccentFillDefault;
  { Scroll bar. Measured on the Gallery navigation pane: the thumb and the
    arrows read ControlStrongFillDefault, an arrow under the pointer reads
    TextFillSecondary, and the track of the expanded bar is the same fallback
    colour as the flyout itself. }
  Result.ScrollThumb := APalette.ControlStrongFillDefault;
  Result.ScrollTrack := APalette.AcrylicBackgroundFillDefaultFallback;
  Result.ScrollArrow := APalette.ControlStrongFillDefault;
  Result.ScrollArrowHover := APalette.TextFillSecondary;
  Result.FontFamily := WinUITextFontFamily;
  Result.FontSize := WinUIControlFontSize;
  Result.ItemHeight := WinUIComboPopupItemHeight;
  Result.ItemCornerRadius := WinUIControlCornerRadius;
  Result.CornerRadius := WinUIOverlayCornerRadius;
  // Flyout shadow of the library (measured on WinUI Gallery).
  Result.Shadow := True;
  Result.Acrylic := True;
end;

{ TCWSFMXListPopupWin }

function TCWSFMXListPopupWin.ItemPitch: Single;
begin
  Result := S(FStyle.ItemHeight + WinUIComboPopupItemGap);
end;

function TCWSFMXListPopupWin.ViewHeight: Single;
begin
  Result := FHeight - 2 * S(1) - 2 * S(WinUIComboPopupPadding);
end;

function TCWSFMXListPopupWin.ItemCount: Integer;
begin
  Result := Length(FItems);
end;

function TCWSFMXListPopupWin.HotIndex: Integer;
begin
  Result := FHot;
end;

function TCWSFMXListPopupWin.SurfaceCornerRadius: Single;
begin
  Result := FStyle.CornerRadius;
end;

function TCWSFMXListPopupWin.HasShadow: Boolean;
begin
  Result := FStyle.Shadow;
end;

function TCWSFMXListPopupWin.ShadowLayers: TArray<TCWSFMXShadowLayer>;
var
  Base: TArray<TCWSFMXShadowLayer>;
  I: Integer;
begin
  // Window pixels: the flyout shadow of the library in the theme of the style.
  Base := WinUIFlyoutShadow(FStyle.Dark);
  SetLength(Result, Length(Base));
  for I := 0 to High(Base) do
    Result[I] := TCWSFMXShadowLayer.Create(S(Base[I].OffsetY), S(Base[I].Blur), Base[I].Opacity);
end;

function TCWSFMXListPopupWin.ItemTop(const AIndex: Integer): Double;
begin
  Result := Double(S(1)) + Double(S(WinUIComboPopupPadding)) + AIndex * Double(ItemPitch);
end;

function TCWSFMXListPopupWin.ItemRect(const AIndex: Integer): TRectF;
var
  Border, Top: Double;
begin
  Border := S(1);
  Top := ItemTop(AIndex);
  Result := TRectF.Create(Border + S(WinUIComboPopupPaddingX), Top,
    FWidth - Border - S(WinUIComboPopupPaddingX), Top + S(FStyle.ItemHeight));
end;

function TCWSFMXListPopupWin.VisibleRect(const AIndex: Integer): TRectF;
var
  Top: Double;
begin
  if (AIndex < 0) or (AIndex > High(FItems)) then
    Exit(TRectF.Empty);
  Result := ItemRect(AIndex);
  // The scroll is taken off in Double, so a far item keeps its pixel.
  Top := ItemTop(AIndex) - FScroll;
  Result.Top := Top;
  Result.Bottom := Top + S(FStyle.ItemHeight);
end;

procedure TCWSFMXListPopupWin.VisibleRange(out AFirst, ALast: Integer);
var
  Pitch, Origin: Double;
begin
  AFirst := 0;
  ALast := High(FItems);
  Pitch := ItemPitch;
  if (ALast < 0) or (Pitch <= 0) then
    Exit;
  // Item I is on the surface when Origin + I * Pitch - FScroll lies in
  // (-ItemHeight, FHeight); one item more on each side covers the rounding.
  Origin := ItemTop(0);
  AFirst := Max(0, Floor((FScroll - Origin - S(FStyle.ItemHeight)) / Pitch));
  ALast := Min(ALast, Ceil((FScroll + FHeight - Origin) / Pitch));
end;

procedure TCWSFMXListPopupWin.SetScroll(const AValue: Double);
var
  Value: Double;
begin
  Value := EnsureRange(AValue, 0, FMaxScroll);
  if SameValue(Value, FScroll, 1E-6) then
    Exit;
  FScroll := Value;
  Redraw;
end;

procedure TCWSFMXListPopupWin.EnsureVisible(const AIndex: Integer);
var
  Top, Bottom, ItemTopY, ItemBottomY: Double;
begin
  if (AIndex < 0) or (AIndex > High(FItems)) or (FMaxScroll <= 0) then
    Exit;
  ItemTopY := ItemTop(AIndex);
  ItemBottomY := ItemTopY + S(FStyle.ItemHeight);
  Top := Double(S(1)) + S(WinUIComboPopupPadding);
  Bottom := Top + ViewHeight;
  if ItemTopY - FScroll < Top then
    SetScroll(ItemTopY - Top)
  else if ItemBottomY - FScroll > Bottom then
    SetScroll(ItemBottomY - Bottom);
end;

function TCWSFMXListPopupWin.BarVisible: Boolean;
begin
  Result := FMaxScroll > 0;
end;

function TCWSFMXListPopupWin.TrackRect: TRectF;
begin
  Result := TRectF.Create(FWidth - S(WinUIComboPopupScrollTrackMargin + WinUIComboPopupScrollTrackWidth),
    S(1), FWidth - S(WinUIComboPopupScrollTrackMargin), FHeight - S(1));
end;

function TCWSFMXListPopupWin.UpButtonRect: TRectF;
begin
  Result := TrackRect;
  Result.Bottom := Result.Top + S(WinUIComboPopupScrollButton);
end;

function TCWSFMXListPopupWin.DownButtonRect: TRectF;
begin
  Result := TrackRect;
  Result.Top := Result.Bottom - S(WinUIComboPopupScrollButton);
end;

function TCWSFMXListPopupWin.ThumbRect: TRectF;
var
  Width, Top, Height, Travel, Inset: Single;
begin
  { Only the width of the thumb grows under the pointer: the room for the two
    arrow buttons is reserved at every phase, so the thumb never moves when
    the bar expands. }
  Width := S(WinUIComboPopupScrollWidth) +
    (S(WinUIComboPopupScrollThumbWidth) - S(WinUIComboPopupScrollWidth)) * FBarPhase;
  Inset := S(1) + S(WinUIComboPopupScrollButton);
  Top := Inset;
  Travel := Max(S(WinUIComboPopupScrollMinThumb), FHeight - 2 * Inset);
  Height := Max(S(WinUIComboPopupScrollMinThumb), Travel * (FHeight / FContentHeight));
  Height := Min(Height, Travel);
  if FMaxScroll > 0 then
    Top := Top + (Travel - Height) * (FScroll / FMaxScroll);
  Result := TRectF.Create(FWidth - S(WinUIComboPopupScrollMargin) - Width, Top,
    FWidth - S(WinUIComboPopupScrollMargin), Top + Height);
end;

function TCWSFMXListPopupWin.ArrowAt(const AX, AY: Single): Integer;
var
  P: TPointF;
begin
  Result := -1;
  if not BarVisible then
    Exit;
  P := TPointF.Create(AX, AY);
  if UpButtonRect.Contains(P) then
    Result := 0
  else if DownButtonRect.Contains(P) then
    Result := 1;
end;

procedure TCWSFMXListPopupWin.SetBarOver(const AValue: Boolean);
begin
  if FBarOver = AValue then
    Exit;
  FBarOver := AValue;
  if not FBarOver then
    SetArrowHot(-1);
  { WinUI waits before it grows the bar, and waits longer before it shrinks
    it back, so a pointer crossing the bar does not make it flicker. }
  if FBarOver then
    FBarStartTick := TCWSFMXAnimator.NowMs + WinUIComboPopupScrollExpandDelay
  else
    FBarStartTick := TCWSFMXAnimator.NowMs + WinUIComboPopupScrollCollapseDelay;
  FBarTick := FBarStartTick;
  StartTimer;
end;

procedure TCWSFMXListPopupWin.SetArrowHot(const AValue: Integer);
begin
  if FArrowHot = AValue then
    Exit;
  FArrowHot := AValue;
  Redraw;
end;

procedure TCWSFMXListPopupWin.StepBar;
var
  Now: Double;
  Target, Step: Single;
begin
  Target := 0;
  if FBarOver or FDragging then
    Target := 1;
  if SameValue(FBarPhase, Target, 0.001) then
  begin
    FBarPhase := Target;
    Exit;
  end;
  Now := TCWSFMXAnimator.NowMs;
  // The delay before the expansion has not run out yet.
  if Now - FBarStartTick < 0 then
    Exit;
  if Target > FBarPhase then
    Step := (Now - FBarTick) / WinUIComboPopupScrollExpandTime
  else
    Step := -((Now - FBarTick) / WinUIComboPopupScrollCollapseTime);
  FBarTick := Now;
  FBarPhase := EnsureRange(FBarPhase + Step, 0, 1);
  Redraw;
end;

procedure TCWSFMXListPopupWin.StartTimer;
begin
  if FTimerOn or (FWnd = 0) then
    Exit;
  // Frames from the shared animator (display refresh), not a 15 ms WM_TIMER.
  FTimerOn := True;
  TCWSFMXAnimator.Subscribe(AnimTick);
end;

procedure TCWSFMXListPopupWin.StopTimerWhenIdle;
var
  Target: Single;
begin
  if not FTimerOn then
    Exit;
  Target := 0;
  if FBarOver or FDragging then
    Target := 1;
  if (FArrowDown >= 0) or FTrackDown or FDragging or not SameValue(FBarPhase, Target, 0.001) then
    Exit;
  TCWSFMXAnimator.Unsubscribe(AnimTick);
  FTimerOn := False;
end;

procedure TCWSFMXListPopupWin.AnimTick(const AFrameMs: Double);
var
  Now: Double;
begin
  if FWnd = 0 then
  begin
    TCWSFMXAnimator.Unsubscribe(AnimTick);
    FTimerOn := False;
    Exit;
  end;
  StepBar;
  Now := AFrameMs;
  if (Now - FRepeatTick >= 0) and RepeatPending then
  begin
    FRepeatTick := Now + WinUIComboPopupScrollRepeatTime;
    if FArrowDown >= 0 then
      ScrollLine(FArrowDown = 1)
    else
      ScrollPage(FTrackDownBelow);
  end;
  StopTimerWhenIdle;
end;

procedure TCWSFMXListPopupWin.ScrollLine(const ADown: Boolean);
begin
  if ADown then
    SetScroll(FScroll + ItemPitch)
  else
    SetScroll(FScroll - ItemPitch);
end;

procedure TCWSFMXListPopupWin.ScrollPage(const ADown: Boolean);
begin
  if ADown then
    SetScroll(FScroll + ViewHeight)
  else
    SetScroll(FScroll - ViewHeight);
end;

procedure TCWSFMXListPopupWin.DragThumbTo(const AY: Single);
var
  Thumb: TRectF;
  Inset, Origin, Travel: Single;
begin
  if FMaxScroll <= 0 then
    Exit;
  // The same travel the thumb is painted in.
  Thumb := ThumbRect;
  Inset := S(1) + S(WinUIComboPopupScrollButton);
  Origin := Inset;
  Travel := Max(S(WinUIComboPopupScrollMinThumb), FHeight - 2 * Inset) - Thumb.Height;
  if Travel <= 0 then
    Exit;
  SetScroll(((AY - FDragGrab) - Origin) / Travel * FMaxScroll);
end;

procedure TCWSFMXListPopupWin.EndBarPress;
begin
  if FDragging or (FArrowDown >= 0) or FTrackDown then
    ReleaseCapture;
  FDragging := False;
  FArrowDown := -1;
  FTrackDown := False;
  { The capture ate the leave of the pointer: the base has to arm its leave
    tracking again, or the item under the pointer never gives its hover up. }
  FTrackingLeave := False;
end;

function TCWSFMXListPopupWin.RepeatPending: Boolean;
var
  Thumb: TRectF;
begin
  if FArrowDown >= 0 then
    // A button repeats only while the pointer stays on it, as a RepeatButton.
    Exit(ArrowAt(FBarPoint.X, FBarPoint.Y) = FArrowDown);
  if not FTrackDown then
    Exit(False);
  // Paging stops once the thumb has come up to the pointer.
  Thumb := ThumbRect;
  if FTrackDownBelow then
    Result := FBarPoint.Y >= Thumb.Bottom
  else
    Result := FBarPoint.Y <= Thumb.Top;
end;

procedure TCWSFMXListPopupWin.Measure;
var
  Border, Padding, MaxHeight, CapTop, Baseline: Single;
  RoomBelow, RoomAbove: Integer;
  E: TRectF;
  MonitorInfo: TMonitorInfo;
begin
  Border := S(1);
  Padding := S(WinUIComboPopupPadding);
  FWidth := Max(1, FSurfaceWidth);

  { The items stand at a constant pitch: their rects are computed from the
    index (ItemRect), nothing is stored per item. The end of the last item
    is the top of the one after it less the gap, which is not part of the
    popup. }
  FContentHeight := ItemTop(Length(FItems));
  if Length(FItems) > 0 then
    FContentHeight := FContentHeight - S(WinUIComboPopupItemGap);
  FContentHeight := FContentHeight + Padding + Border;

  // A list taller than the monitor scrolls instead.
  MaxHeight := FContentHeight;
  MonitorInfo.cbSize := SizeOf(MonitorInfo);
  if GetMonitorInfo(MonitorFromPoint(TPoint.Create(0, FBoxTop), MONITOR_DEFAULTTONEAREST),
    @MonitorInfo) then
  begin
    MaxHeight := Min(MaxHeight, (MonitorInfo.rcWork.Bottom - MonitorInfo.rcWork.Top) - 2 * Padding);
    if FAdjacent then
    begin
      { A list opened next to its box (editable ComboBox, AutoSuggestBox)
        never covers the box: it scrolls in the room under the box, or over
        the box when there is more room there (ShowAt flips it). }
      RoomBelow := MonitorInfo.rcWork.Bottom - (FBoxTop + FBoxHeight);
      RoomAbove := FBoxTop - MonitorInfo.rcWork.Top;
      if (MaxHeight > RoomBelow) and (RoomAbove > RoomBelow) then
        MaxHeight := Min(MaxHeight, RoomAbove)
      else
        MaxHeight := Min(MaxHeight, RoomBelow);
    end;
  end;
  if FMaxListHeight > 0 then
    MaxHeight := Min(MaxHeight, S(FMaxListHeight));
  if (FMaxVisibleItems > 0) and (Length(FItems) > FMaxVisibleItems) then
    // Exactly that many items: border, padding, items and the gaps between them.
    MaxHeight := Min(MaxHeight, 2 * Border + 2 * Padding + FMaxVisibleItems * S(FStyle.ItemHeight) +
      (FMaxVisibleItems - 1) * S(WinUIComboPopupItemGap));
  FHeight := Ceil(MaxHeight);
  FMaxScroll := Max(0, FContentHeight - FHeight);
  FScroll := 0;

  // Capitals of an item centered in it, like the menu captions.
  if InkRange('H', FStyle.FontFamily, S(FStyle.FontSize), CapTop, Baseline) then
    FTextCenter := (CapTop + Baseline) / 2
  else
    FTextCenter := 0;

  if OwnShadow then
  begin
    E := TCWSFMXBoxShadow.Extent(ShadowLayers);
    FMargin := Ceil(Max(Max(E.Left, E.Right), Max(E.Top, E.Bottom)));
  end
  else
    FMargin := 0;
end;

procedure TCWSFMXListPopupWin.RenderContent;
var
  Bitmap: TBitmap;
  Canvas: TCanvas;
  Data: TBitmapData;
  I, Y, First, Last: Integer;
  R, Pill, Thumb: TRectF;
  Radius, Thickness, TextShift: Single;
  Fill: TAlphaColor;
begin
  Bitmap := TBitmap.Create(FWidth, FHeight);
  try
    Canvas := Bitmap.Canvas;
    if not Canvas.BeginScene then
      Exit;
    try
      Canvas.Clear(SurfaceFill(FStyle.Background));
      Canvas.Fill.Kind := TBrushKind.Solid;
      Radius := S(FStyle.ItemCornerRadius);

      // Only the items that can touch the surface: O(visible), not O(all).
      VisibleRange(First, Last);
      for I := First to Last do
      begin
        R := VisibleRect(I);
        if (R.Bottom <= 0) or (R.Top >= FHeight) then
          Continue;

        Fill := TAlphaColors.Null;
        if I = FSelected then
        begin
          if I = FPressed then
            Fill := FStyle.SelectedPressedBackground
          else if I = FHot then
            Fill := FStyle.SelectedHoverBackground
          else
            Fill := FStyle.SelectedBackground;
        end
        else if I = FPressed then
          Fill := FStyle.PressedBackground
        else if I = FHot then
          Fill := FStyle.HoverBackground;
        if Fill <> TAlphaColors.Null then
        begin
          Canvas.Fill.Color := Fill;
          Canvas.FillRect(R, Radius, Radius, AllCorners, 1);
        end;

        if I = FSelected then
        begin
          Pill := TRectF.Create(R.Left + S(WinUIComboPopupIndicatorInset), 0,
            R.Left + S(WinUIComboPopupIndicatorInset + WinUIComboPopupIndicatorWidth), 0);
          Pill.Top := R.Top + (R.Height - S(WinUIComboPopupIndicatorHeight)) / 2;
          Pill.Bottom := Pill.Top + S(WinUIComboPopupIndicatorHeight);
          Canvas.Fill.Color := FStyle.Indicator;
          Canvas.FillRect(Pill, S(WinUIComboPopupIndicatorRadius), S(WinUIComboPopupIndicatorRadius),
            AllCorners, 1);
        end;

        TextShift := -Round(FTextCenter);
        DrawTextIn(Canvas, TRectF.Create(R.Left + S(WinUIComboPopupItemPaddingX), R.Top + TextShift,
          R.Right - S(WinUIComboPopupItemPaddingX), R.Bottom + TextShift), FItems[I],
          FStyle.FontFamily, S(FStyle.FontSize), FStyle.Text, TTextAlign.Leading);
      end;

      { Scroll bar of a list that does not fit. At rest only the thin thumb;
        under the pointer it grows into the track with its two arrow buttons,
        the way the scroll bar of a WinUI list does. }
      if BarVisible then
      begin
        Thumb := ThumbRect;
        if FBarPhase > 0 then
        begin
          Canvas.Fill.Color := FStyle.ScrollTrack;
          Canvas.FillRect(TrackRect, S(WinUIComboPopupScrollTrackRadius),
            S(WinUIComboPopupScrollTrackRadius), AllCorners, FBarPhase);
          if FArrowHot = 0 then
            Canvas.Fill.Color := FStyle.ScrollArrowHover
          else
            Canvas.Fill.Color := FStyle.ScrollArrow;
          DrawWinUICaret(Canvas, UpButtonRect, Canvas.Fill.Color, True, FBarPhase, S(1));
          if FArrowHot = 1 then
            Canvas.Fill.Color := FStyle.ScrollArrowHover
          else
            Canvas.Fill.Color := FStyle.ScrollArrow;
          DrawWinUICaret(Canvas, DownButtonRect, Canvas.Fill.Color, False, FBarPhase, S(1));
        end;
        Canvas.Fill.Kind := TBrushKind.Solid;
        Canvas.Fill.Color := FStyle.ScrollThumb;
        Canvas.FillRect(Thumb, Thumb.Width / 2, Thumb.Width / 2, AllCorners, 1);
      end;

      Thickness := Max(1, Round(S(1)));
      Canvas.Stroke.Kind := TBrushKind.Solid;
      Canvas.Stroke.Thickness := Thickness;
      Canvas.Stroke.Color := FStyle.Border;
      Canvas.DrawRect(TRectF.Create(Thickness / 2, Thickness / 2, FWidth - Thickness / 2,
        FHeight - Thickness / 2), S(FStyle.CornerRadius), S(FStyle.CornerRadius), AllCorners, 1);
    finally
      Canvas.EndScene;
    end;

    SetLength(FContent, FWidth * FHeight * 4);
    if Bitmap.Map(TMapAccess.Read, Data) then
    try
      for Y := 0 to FHeight - 1 do
        Move(Data.GetScanline(Y)^, FContent[Y * FWidth * 4], FWidth * 4);
    finally
      Bitmap.Unmap(Data);
    end;
  finally
    Bitmap.Free;
  end;
end;

function TCWSFMXListPopupWin.ItemAt(const AX, AY: Integer): Integer;
var
  I, First, Last: Integer;
  R: TRectF;
begin
  { The items run under the scroll bar: a point on the bar belongs to the bar,
    not to the item behind it. }
  if BarVisible and (AX >= TrackRect.Left) then
    Exit(-1);
  if InsideSurface(AX, AY) then
  begin
    { The items are evenly spaced: only the one or two that can hold the
      point are tested, a gap between two of them gives -1. }
    First := Max(0, Floor((AY + FScroll - ItemTop(0)) / ItemPitch) - 1);
    Last := Min(High(FItems), First + 2);
    for I := First to Last do
    begin
      R := VisibleRect(I);
      if (AY >= R.Top) and (AY < R.Bottom) then
        Exit(I);
    end;
  end;
  Result := -1;
end;

function TCWSFMXListPopupWin.HandleKey(const AKey: Word): Boolean;
var
  I, Index, Count: Integer;
begin
  case AKey of
    Ord('0')..Ord('9'), Ord('A')..Ord('Z'):
      // A letter or a digit moves to the next item starting with it, as in
      // the closed ComboBox. Shortcuts with Ctrl or Win do not search.
      if (GetKeyState(VK_CONTROL) >= 0) and (GetKeyState(VK_LWIN) >= 0) and
        (GetKeyState(VK_RWIN) >= 0) then
      begin
        Count := ItemCount;
        for I := 1 to Count do
        begin
          Index := (FHot + I + Count) mod Count;
          if IsSelectable(Index) and (FItems[Index] <> '') and
            (UpCase(FItems[Index][1]) = Char(AKey)) then
          begin
            SetHot(Index);
            EnsureVisible(Index);
            Break;
          end;
        end;
        Exit(True);
      end;
    VK_PRIOR:
      begin
        SetScroll(FScroll - ViewHeight);
        Exit(True);
      end;
    VK_NEXT:
      begin
        SetScroll(FScroll + ViewHeight);
        Exit(True);
      end;
  end;
  Result := inherited HandleKey(AKey);
  if Result then
    EnsureVisible(FHot);
end;

function TCWSFMXListPopupWin.OwnerKey(const AKey: Word): Boolean;
begin
  if not Visible then
    Exit(False);
  if (AKey = VK_RETURN) and (FHot < 0) then
    Exit(False);
  case AKey of
    VK_UP, VK_DOWN, VK_ESCAPE, VK_RETURN:
      Result := HandleKey(AKey);
  else
    Result := False;
  end;
end;

function TCWSFMXListPopupWin.PassKey(const AKey: Word): Boolean;
begin
  if not FTypingMode then
    Exit(False);
  case AKey of
    VK_UP, VK_DOWN, VK_ESCAPE:
      Result := False;
    VK_RETURN:
      // Enter without a highlighted suggestion submits the text of the box.
      Result := FHot < 0;
  else
    Result := True;
  end;
end;

function TCWSFMXListPopupWin.HandleWheel(const ADelta: Integer): Boolean;
begin
  if FMaxScroll <= 0 then
    Exit(True);
  SetScroll(FScroll - (ADelta / WHEEL_DELTA) * WinUIComboPopupWheelItems * ItemPitch);
  Result := True;
end;

procedure TCWSFMXListPopupWin.AdjustPosition(var APoint: TPoint; const AWork: TRect);
begin
  if FAdjacent then
  begin
    { Editable ComboBox: the list starts at the bottom edge of the box. When
      it does not fit there, ShowAt flips it over the top edge, which is what
      Gallery does. }
    APoint.Y := APoint.Y + FBoxHeight;
    Exit;
  end;
  // The caller gave the top edge of the box; the highlight of the selected
  // item has to land on it.
  APoint.Y := APoint.Y - Round(S(WinUIComboPopupPadding));
  if FSelected > 0 then
    APoint.Y := APoint.Y - Round(FSelected * Double(ItemPitch) - FScroll);
end;

function TCWSFMXListPopupWin.WndProc(const AMsg: UINT; const AWParam: WPARAM;
  const ALParam: LPARAM): LRESULT;
var
  X, Y: Integer;
  P: TPointF;
  OnBar: Boolean;
begin
  // Surface coordinates, as in the base class.
  X := SmallInt(LoWord(DWORD(ALParam))) - FMargin;
  Y := SmallInt(HiWord(DWORD(ALParam))) - FMargin;
  P := TPointF.Create(X, Y);

  case AMsg of
    WM_MOUSEMOVE:
      begin
        FBarPoint := P;
        { A press that lost its button - the capture was taken away, or the
          release went to another window - must not hold the bar for ever. }
        if (FDragging or (FArrowDown >= 0) or FTrackDown) and
          (GetAsyncKeyState(VK_LBUTTON) and $8000 = 0) then
        begin
          EndBarPress;
          SetBarOver(BarVisible and TrackRect.Contains(P));
        end;
        if FDragging then
        begin
          DragThumbTo(Y);
          Exit(0);
        end;
        if (FArrowDown >= 0) or FTrackDown then
        begin
          // The press holds the mouse; the arrow under it may light up again.
          SetArrowHot(ArrowAt(X, Y));
          Exit(0);
        end;
        OnBar := BarVisible and (X >= TrackRect.Left) and TrackRect.Contains(P);
        SetBarOver(OnBar);
        if OnBar and (FBarPhase > 0) then
          SetArrowHot(ArrowAt(X, Y))
        else
          SetArrowHot(-1);
      end;

    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
      if BarVisible and TrackRect.Contains(P) then
      begin
        FBarPoint := P;
        SetBarOver(True);
        FRepeatTick := TCWSFMXAnimator.NowMs + WinUIComboPopupScrollRepeatDelay;
        { The press holds the mouse until it is let go, so a release outside
          the popup ends it here and never reaches another window. }
        SetCapture(FWnd);
        if (FBarPhase > 0) and (ArrowAt(X, Y) >= 0) then
        begin
          FArrowDown := ArrowAt(X, Y);
          ScrollLine(FArrowDown = 1);
        end
        else if ThumbRect.Contains(P) then
        begin
          FDragging := True;
          FDragGrab := Y - ThumbRect.Top;
        end
        else
        begin
          FTrackDown := True;
          FTrackDownBelow := Y >= ThumbRect.Top;
          ScrollPage(FTrackDownBelow);
        end;
        StartTimer;
        Exit(0);
      end;

    WM_LBUTTONUP:
      if FDragging or (FArrowDown >= 0) or FTrackDown then
      begin
        EndBarPress;
        SetBarOver(BarVisible and TrackRect.Contains(P));
        Redraw;
        Exit(0);
      end;

    WM_MOUSELEAVE:
      begin
        // A press goes on outside the window; the bar stays expanded for it.
        if FDragging or (FArrowDown >= 0) or FTrackDown then
          Exit(0);
        SetBarOver(False);
      end;

    WM_CAPTURECHANGED:
      if FDragging or (FArrowDown >= 0) or FTrackDown then
      begin
        FDragging := False;
        FArrowDown := -1;
        FTrackDown := False;
        FTrackingLeave := False;
        SetBarOver(False);
        Exit(0);
      end;
  end;

  Result := inherited WndProc(AMsg, AWParam, ALParam);
end;

procedure TCWSFMXListPopupWin.Close;
begin
  if FTimerOn then
  begin
    TCWSFMXAnimator.Unsubscribe(AnimTick);
    FTimerOn := False;
  end;
  EndBarPress;
  FArrowHot := -1;
  FBarOver := False;
  FBarPhase := 0;
  inherited;
end;

procedure TCWSFMXListPopupWin.Popup(const AOwnerWnd: HWND; const AItems: TArray<string>;
  const ASelected: Integer; const AStyle: TCWSFMXListPopupStyle; const ABoxRect: TRect;
  const AAdjacent: Boolean = False);
begin
  Close;
  if Length(AItems) = 0 then
    Exit;
  // One O(n) copy of the string references: the list must not change under
  // the open popup, and the lookup of a TableView passes an array it keeps.
  FItems := Copy(AItems);
  FSelected := ASelected;
  FStyle := AStyle;
  FHot := ASelected;
  FPressed := -1;
  FTrackingLeave := False;
  FSurfaceWidth := ABoxRect.Width;
  FBoxTop := ABoxRect.Top;
  FBoxHeight := ABoxRect.Height;
  FAdjacent := AAdjacent;

  PrepareBackdrop(FStyle.Acrylic, FStyle.Background);
  PrepareScale(AOwnerWnd);
  Measure;
  // A list that scrolls shows the selected item instead of being moved.
  EnsureVisible(FSelected);
  BuildMaskAndShadow;
  ShowAt(AOwnerWnd, TPoint.Create(ABoxRect.Left, ABoxRect.Top));
end;

{$ENDIF}

end.
