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

unit CWSFMX.WinUI.FlyoutMenu.Win;

{ Flyout menu of the WinUI 3 on Windows: the MenuFlyout (a list of commands
  with check marks, radio items, shortcuts, images and cascading submenus) and
  the CommandBarFlyout (a bar of icon commands with a caption underneath and,
  after the "..." button, the list of secondary commands).

  Every level of a cascade is one TCWSFMXFlyoutMenuWin, a popup window of
  CWSFMX.WinUI.PopupWindow.Win. The first one is the root: it owns the mouse
  and keyboard hooks and forwards the keys to the deepest open level; the
  submenus are chained windows (FChained), created once and reused.

  PIXELS (measured at 100 % scaling on the WinUI Gallery MenuFlyout and
  CommandBarFlyout pages, dark theme)

  - A submenu opens 5 px over the right edge of its parent (the 1 px border and
    the 4 px item margin) and starts 2 px over the item that opened it, so its
    first item sits 3 px under that item. It flips to the left of the parent
    when the screen leaves no room on the right.
  - The submenu of an item opens after the pointer rested on it, or at once on
    a click or the Right arrow key.
  - The chevron of an item with a submenu is the 12 px glyph of the font of the
    icons, at the right padding of the item.
  - The surface of the command bar is 60 px high and its buttons are 60 px
    wide, the "..." button 40 px, 3 px inside the border. The icon is 16 px,
    the caption 12 px. }

interface

{$IFDEF MSWINDOWS}

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, System.SysUtils,
  System.Classes, System.Generics.Collections, FMX.Graphics, CWSFMX.WinUI.WindowChrome,
  CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Icon,
  CWSFMX.WinUI.PopupWindow.Win;

const
  WinUIFlyoutSubmenuOverlap = 5;     // px over the right edge of the parent
  WinUIFlyoutSubmenuRaise = 2;       // submenu starts this far over its item
  WinUIFlyoutSubmenuDelay = 400;     // ms the pointer rests on an item
  WinUIFlyoutBarButtonWidth = 56;    // the Explorer, 100 %
  WinUIFlyoutBarLabelPadding = 1;    // a wider label: on both sides of it
  WinUIFlyoutBarMoreWidth = 40;
  WinUIFlyoutBarSeparatorWidth = 9;  // 1 px line with 4 px on both sides
  { Vertical metrics of the bar, measured on the context menu of the Explorer
    (Windows 11, 100 %), from the outer top edge of the menu. }
  WinUIFlyoutBarSeparatorTop = 12;
  WinUIFlyoutBarSeparatorHeight = 36;
  WinUIFlyoutBarIconTop = 13;        // the 16 px icon box
  WinUIFlyoutBarLabelTop = 33;       // the label box (cap height starts at 39)
  WinUIFlyoutBarLabelHeight = 20;
  WinUIFlyoutBarHeight = 58;         // the line over the list follows at 59
  WinUIFlyoutBarPadding = 3;         // bar buttons from the border
  WinUIFlyoutBarIconSize = 16;
  WinUIFlyoutBarLabelSize = 12;
  WinUIFlyoutGlyphMore = #$E712;
  WinUIFlyoutGlyphChevron = #$E974;
  WinUIFlyoutGlyphRadio = #$E915;

type
  /// <summary>One command of a flyout menu.</summary>
  TCWSFMXFlyoutItem = record
    /// <summary>'&amp;' marks the accelerator character.</summary>
    Caption: string;
    ShortcutText: string;
    /// <summary>Character of the icon font, empty = none.</summary>
    Glyph: string;
    /// <summary>Font of Glyph; empty = the icon font of the menu.</summary>
    GlyphFamily: string;
    Enabled: Boolean;
    Checked: Boolean;
    /// <summary>The check mark is a dot (RadioMenuFlyoutItem).</summary>
    Radio: Boolean;
    IsSeparator: Boolean;
    /// <summary>The item opens a submenu.</summary>
    HasChildren: Boolean;
    /// <summary>Free for the owner of the menu: what the item stands for.</summary>
    Tag: NativeInt;
    /// <summary>Picture shown when Glyph and IconPath are empty (not owned;
    /// the popup copies it).</summary>
    Image: TBitmap;
    /// <summary>Vector icon drawn in the text color when Glyph is empty (not
    /// owned; the popup copies it).</summary>
    IconPath: TPathData;
    /// <summary>Space of IconPath; empty = the bounds of the path.</summary>
    IconViewBox: TRectF;
    /// <summary>Accent layer of Glyph (a glyph of the same font on the same
    /// cell), drawn over it in the IconAccent color of the style.</summary>
    AccentGlyph: string;
    /// <summary>Accent layer of IconPath in the same IconViewBox (not owned;
    /// the popup copies it).</summary>
    AccentIconPath: TPathData;
    /// <summary>Moves the icon or the picture (dp), not the check mark.</summary>
    IconOffset: TPointF;
    class function Separator: TCWSFMXFlyoutItem; static;
    class function Command(const ACaption: string; const ATag: NativeInt): TCWSFMXFlyoutItem; static;
    /// <summary>Takes the glyph or the path of AIcon with its accent layer and
    /// its offset (the offset also of an empty icon, for the picture)
    /// (not copied: the popup copies the paths when it opens).</summary>
    procedure SetIcon(const AIcon: TCWSFMXIcon);
  end;

  TCWSFMXFlyoutItems = TArray<TCWSFMXFlyoutItem>;

  /// <summary>How a flyout is laid out apart from its colors.</summary>
  TCWSFMXFlyoutOptions = record
    /// <summary>The commands of the bar show no caption.</summary>
    CollapsedLabels: Boolean;
    /// <summary>The list scrolls above that many items; 0 = as many as the screen takes.</summary>
    MaxVisibleItems: Integer;
    /// <summary>Smallest width of the list in design units; 0 = 96.</summary>
    MinWidth: Single;
    /// <summary>The point given to Popup is the top RIGHT corner of the menu
    /// (the overflow menu of a command bar).</summary>
    AlignRight: Boolean;
    class function Default: TCWSFMXFlyoutOptions; static;
  end;

  TCWSFMXFlyoutClickEvent = procedure(const ATag: NativeInt) of object;
  TCWSFMXFlyoutChildrenEvent = procedure(const ATag: NativeInt; out AItems: TCWSFMXFlyoutItems) of object;
  /// <summary>Left (-1) or Right (+1) left the menu: a menu bar opens the
  /// menu next to it.</summary>
  TCWSFMXFlyoutNavigateEvent = procedure(const ADirection: Integer) of object;

  TCWSFMXFlyoutCellKind = (fckBar, fckMore, fckList);

  TCWSFMXFlyoutCell = record
    Item: TCWSFMXFlyoutItem;
    Kind: TCWSFMXFlyoutCellKind;
    /// <summary>Rect in surface pixels; a list cell before scrolling.</summary>
    Rect: TRectF;
    Image: TBitmap;
    /// <summary>Own copy of Item.IconPath.</summary>
    Path: TPathData;
    /// <summary>Own copy of Item.AccentIconPath (nil without a Path).</summary>
    AccentPath: TPathData;
  end;

  /// <summary>One level of a flyout menu: the window of the root menu or of a submenu.</summary>
  TCWSFMXFlyoutMenuWin = class(TCWSFMXCustomPopupWin)
  private
    FRoot: TCWSFMXFlyoutMenuWin;
    FParent: TCWSFMXFlyoutMenuWin;
    FChild: TCWSFMXFlyoutMenuWin;
    FBar: TCWSFMXFlyoutItems;
    FItems: TCWSFMXFlyoutItems;
    FCells: TArray<TCWSFMXFlyoutCell>;
    FStyle: TCWSFMXMenuStyle;
    FOptions: TCWSFMXFlyoutOptions;
    FKeyboardCues: Boolean;
    FExpanded: Boolean;
    FHasGlyphColumn: Boolean;
    FShortcutWidth: Single;
    FTextCenter: Single;
    FGlyphOffsets: TDictionary<string, Single>;
    FListTop: Single;
    FListHeight: Single;
    FViewHeight: Single;
    FScroll: Single;
    FMaxHeight: Single;
    FScreenOrigin: TPoint;
    FOwnerWnd: HWND;
    { The item whose submenu opens (or closes) when the timer runs out; the
      item that has been given to the child as its parent. }
    FPendingCell: Integer;
    FChildCell: Integer;
    FTimerOn: Boolean;
    FOnItemClick: TCWSFMXFlyoutClickEvent;
    FOnGetChildren: TCWSFMXFlyoutChildrenEvent;
    FOnNavigateOut: TCWSFMXFlyoutNavigateEvent;
    function NavigateOut(const ADirection: Integer): Boolean;
    function GlyphFamily: string;
    function GlyphOffset(const AGlyph: string; const ASize: Single = 0;
      const AFamily: string = ''): Single;
    function ItemGlyphFamily(const AItem: TCWSFMXFlyoutItem): string;
    procedure FreeImages;
    procedure BuildCells;
    function BarWidth: Single;
    function BarButtonWidth(const AItem: TCWSFMXFlyoutItem): Single;
    function HasBar: Boolean;
    function HasMore: Boolean;
    function ListPresent: Boolean;
    procedure Layout;
    procedure Relayout;
    procedure UpdateScreenOrigin;
    function CellRect(const AIndex: Integer): TRectF;
    function IsListCell(const AIndex: Integer): Boolean;
    function CellSelectable(const AIndex: Integer): Boolean;
    procedure StartTimer(const ACell: Integer);
    procedure StopTimer;
    procedure TimerFired;
    procedure ScrollBy(const ADelta: Single);
    procedure EnsureVisible(const AIndex: Integer);
    procedure ChooseCell(const AIndex: Integer);
    procedure Choose(const ATag: NativeInt);
    procedure OpenChildOf(const ACell: Integer; const AFocusFirst: Boolean);
    procedure CloseChild;
    function Deepest: TCWSFMXFlyoutMenuWin;
    function LevelKey(const AKey: Word): Boolean;
    function Accelerator(const AChar: Char): Boolean;
    function WindowAtCursor: TCWSFMXFlyoutMenuWin;
    procedure MoveHotCell(const ADelta: Integer);
    procedure PaintBarCell(const ACanvas: TCanvas; const ACell: TCWSFMXFlyoutCell;
      const AIndex: Integer);
    procedure PaintListCell(const ACanvas: TCanvas; const ACell: TCWSFMXFlyoutCell;
      const AIndex: Integer; const ARect: TRectF);
    procedure SetExpanded(const AValue: Boolean);
    procedure OpenAsChild(const AParent: TCWSFMXFlyoutMenuWin; const AItems: TCWSFMXFlyoutItems;
      const AScreenPoint: TPoint; const AFocusFirst: Boolean);
  protected
    procedure Measure; override;
    procedure RenderContent; override;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>; override;
    function SurfaceCornerRadius: Single; override;
    function HasShadow: Boolean; override;
    function ItemCount: Integer; override;
    function IsSelectable(const AIndex: Integer): Boolean; override;
    function ItemAt(const AX, AY: Integer): Integer; override;
    function HandleKey(const AKey: Word): Boolean; override;
    function HandleWheel(const ADelta: Integer): Boolean; override;
    function OwnsWindow(const AWnd: HWND): Boolean; override;
    procedure AdjustPosition(var APoint: TPoint; const AWork: TRect); override;
    function WndProc(const AMsg: UINT; const AWParam: WPARAM;
      const ALParam: LPARAM): LRESULT; override;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Opens the menu; the command bar (ABar) is optional, the list (AItems) too.</summary>
    /// <param name="AScreenPoint">Top-left corner of the menu in screen pixels; moved to stay on the monitor.</param>
    procedure Popup(const AOwnerWnd: HWND; const ABar, AItems: TCWSFMXFlyoutItems;
      const AStyle: TCWSFMXMenuStyle; const AOptions: TCWSFMXFlyoutOptions;
      const AScreenPoint: TPoint; const AKeyboardCues: Boolean);
    procedure Close; override;
    /// <summary>The user chose a command (not an item that opens a submenu); the menu is already closed.</summary>
    property OnItemClick: TCWSFMXFlyoutClickEvent read FOnItemClick write FOnItemClick;
    /// <summary>Asks for the items of the submenu of the item with that tag.</summary>
    property OnGetChildren: TCWSFMXFlyoutChildrenEvent read FOnGetChildren write FOnGetChildren;
    /// <summary>Left on the root menu, or Right on an item without a submenu
    /// at any level; unassigned, the keys do what they do in a context menu.</summary>
    property OnNavigateOut: TCWSFMXFlyoutNavigateEvent read FOnNavigateOut write FOnNavigateOut;
  end;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.Math, System.Character, Winapi.MultiMon, FMX.Types;

const
  { MenuFlyout metrics (dp), MenuFlyout_themeresources.xaml }
  PresenterPaddingY = 2;
  ItemMarginX = 4;
  ItemMarginY = 2;
  ItemPaddingX = 11;
  GlyphColumnGap = 12;
  ShortcutGap = 24;
  ChevronGap = 24;
  ChevronSize = 12;
  { Icon of an item (Glyph), as large as the icons of the context menu of
    the Explorer: 16 px. The check mark keeps the size of the style. }
  ItemIconSize = 16;
  SeparatorHeight = 1;
  SeparatorPaddingY = 1;
  MinMenuWidth = 96;
  PresenterBorder = 1;
  DisabledImageOpacity = 0.4;
  MapVkToChar = 2;
  TimerId = 1;
  WheelItems = 3;
  ScrollThumbWidth = 2;
  ScrollThumbMargin = 5;
  ScrollMinThumb = 16;
  ScreenMargin = 8;

{ TCWSFMXFlyoutItem }

class function TCWSFMXFlyoutItem.Separator: TCWSFMXFlyoutItem;
begin
  Result := Default(TCWSFMXFlyoutItem);
  Result.IsSeparator := True;
end;

class function TCWSFMXFlyoutItem.Command(const ACaption: string;
  const ATag: NativeInt): TCWSFMXFlyoutItem;
begin
  Result := Default(TCWSFMXFlyoutItem);
  Result.Caption := ACaption;
  Result.Enabled := True;
  Result.Tag := ATag;
end;

procedure TCWSFMXFlyoutItem.SetIcon(const AIcon: TCWSFMXIcon);
begin
  if AIcon = nil then
    Exit;
  IconOffset := AIcon.OffsetRect(TRectF.Empty).TopLeft;
  if AIcon.IsEmpty then
    Exit;
  if AIcon.HasGlyph then
  begin
    // The item's own font, or the icon font of the menu when empty.
    Glyph := AIcon.Glyph;
    AccentGlyph := AIcon.AccentGlyph;
    GlyphFamily := AIcon.FontFamily;
  end
  else
  begin
    IconPath := AIcon.Path;
    if AIcon.HasAccentPath then
      AccentIconPath := AIcon.AccentPath;
    IconViewBox := AIcon.ViewBoxRect;
  end;
end;

{ TCWSFMXFlyoutOptions }

class function TCWSFMXFlyoutOptions.Default: TCWSFMXFlyoutOptions;
begin
  Result := System.Default(TCWSFMXFlyoutOptions);
end;

{ helpers }

/// <summary>Caption without the '&amp;' markers; AAccelIndex = zero based index of
/// the accelerator character in the result, -1 when there is none.</summary>
function StripAccelerator(const ACaption: string; out AAccelIndex: Integer): string;
var
  I: Integer;
  Builder: TStringBuilder;
begin
  AAccelIndex := -1;
  if Pos('&', ACaption) = 0 then
    Exit(ACaption);
  Builder := TStringBuilder.Create(Length(ACaption));
  try
    I := 1;
    while I <= Length(ACaption) do
    begin
      if (ACaption[I] = '&') and (I < Length(ACaption)) then
      begin
        if (ACaption[I + 1] <> '&') and (AAccelIndex < 0) then
          AAccelIndex := Builder.Length;
        Inc(I);
      end;
      Builder.Append(ACaption[I]);
      Inc(I);
    end;
    Result := Builder.ToString;
  finally
    Builder.Free;
  end;
end;

{ TCWSFMXFlyoutMenuWin }

constructor TCWSFMXFlyoutMenuWin.Create;
begin
  inherited Create;
  FRoot := Self;
  FPendingCell := -1;
  FChildCell := -1;
end;

destructor TCWSFMXFlyoutMenuWin.Destroy;
begin
  FOnItemClick := nil;
  FOnGetChildren := nil;
  FOnNavigateOut := nil;
  FOnSelect := nil;
  FOnClosed := nil;
  Close;
  FChild.Free;
  FreeImages;
  FGlyphOffsets.Free;
  inherited;
end;

function TCWSFMXFlyoutMenuWin.GlyphFamily: string;
begin
  if FStyle.GlyphFontFamily <> '' then
    Result := FStyle.GlyphFontFamily
  else
    Result := DefaultGlyphFamily;
end;

function TCWSFMXFlyoutMenuWin.ItemGlyphFamily(const AItem: TCWSFMXFlyoutItem): string;
begin
  if AItem.GlyphFamily <> '' then
    Result := AItem.GlyphFamily
  else
    Result := GlyphFamily;
end;

function TCWSFMXFlyoutMenuWin.GlyphOffset(const AGlyph: string; const ASize: Single;
  const AFamily: string): Single;
var
  Top, Bottom, Size: Single;
  Key, Family: string;
begin
  if AGlyph = '' then
    Exit(0);
  if FGlyphOffsets = nil then
    FGlyphOffsets := TDictionary<string, Single>.Create;
  if ASize > 0 then
    Size := S(ASize)
  else
    Size := S(FStyle.GlyphSize);
  Family := AFamily;
  if Family = '' then
    Family := GlyphFamily;
  Key := AGlyph + '/' + FloatToStr(Size) + '/' + Family;
  if FGlyphOffsets.TryGetValue(Key, Result) then
    Exit;
  if InkRange(AGlyph, Family, Size, Top, Bottom) then
    Result := Round(-(Top + Bottom) / 2)
  else
    Result := 0;
  FGlyphOffsets.Add(Key, Result);
end;

procedure TCWSFMXFlyoutMenuWin.FreeImages;
var
  I: Integer;
begin
  for I := 0 to High(FCells) do
  begin
    FreeAndNil(FCells[I].Image);
    FreeAndNil(FCells[I].Path);
    FreeAndNil(FCells[I].AccentPath);
  end;
  FCells := nil;
end;

function TCWSFMXFlyoutMenuWin.HasBar: Boolean;
begin
  Result := Length(FBar) > 0;
end;

function TCWSFMXFlyoutMenuWin.HasMore: Boolean;
begin
  Result := HasBar and (Length(FItems) > 0);
end;

function TCWSFMXFlyoutMenuWin.ListPresent: Boolean;
begin
  Result := (Length(FItems) > 0) and (not HasBar or FExpanded);
end;

function TCWSFMXFlyoutMenuWin.BarWidth: Single;
var
  I: Integer;
begin
  Result := S(PresenterBorder * 2 + WinUIFlyoutBarPadding * 2);
  for I := 0 to High(FBar) do
    if FBar[I].IsSeparator then
      Result := Result + S(WinUIFlyoutBarSeparatorWidth)
    else
      Result := Result + BarButtonWidth(FBar[I]);
  if HasMore then
    Result := Result + S(WinUIFlyoutBarMoreWidth);
end;

function TCWSFMXFlyoutMenuWin.BarButtonWidth(const AItem: TCWSFMXFlyoutItem): Single;
var
  AccelIndex: Integer;
begin
  { WinUIFlyoutBarButtonWidth, wider when the label needs it (the Explorer:
    "Zmień nazwę" makes a 68 px button). }
  Result := S(WinUIFlyoutBarButtonWidth);
  if not FOptions.CollapsedLabels and (AItem.Caption <> '') then
    Result := Max(Result, Ceil(MeasureTextWidth(StripAccelerator(AItem.Caption, AccelIndex),
      FStyle.FontFamily, S(WinUIFlyoutBarLabelSize)) + S(WinUIFlyoutBarLabelPadding * 2)));
end;

procedure TCWSFMXFlyoutMenuWin.BuildCells;
var
  I, N: Integer;
  Cell: TCWSFMXFlyoutCell;
  Source: TBitmap;

  procedure Add(const AItem: TCWSFMXFlyoutItem; const AKind: TCWSFMXFlyoutCellKind);
  begin
    Cell := Default(TCWSFMXFlyoutCell);
    Cell.Item := AItem;
    Cell.Kind := AKind;
    Source := AItem.Image;
    if (Source <> nil) and not Source.IsEmpty then
    begin
      Cell.Image := TBitmap.Create;
      Cell.Image.Assign(Source);
    end;
    Cell.Item.Image := nil;
    if (AItem.Glyph = '') and (AItem.IconPath <> nil) and not AItem.IconPath.IsEmpty then
    begin
      Cell.Path := TPathData.Create;
      Cell.Path.Assign(AItem.IconPath);
      if (AItem.AccentIconPath <> nil) and not AItem.AccentIconPath.IsEmpty then
      begin
        Cell.AccentPath := TPathData.Create;
        Cell.AccentPath.Assign(AItem.AccentIconPath);
      end;
    end;
    Cell.Item.IconPath := nil;
    Cell.Item.AccentIconPath := nil;
    SetLength(FCells, N + 1);
    FCells[N] := Cell;
    Inc(N);
  end;

begin
  FreeImages;
  N := 0;
  for I := 0 to High(FBar) do
    Add(FBar[I], fckBar);
  if HasMore then
  begin
    Cell := Default(TCWSFMXFlyoutCell);
    Add(TCWSFMXFlyoutItem.Command('', -1), fckMore);
  end;
  for I := 0 to High(FItems) do
    Add(FItems[I], fckList);
end;

function TCWSFMXFlyoutMenuWin.IsListCell(const AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex <= High(FCells)) and (FCells[AIndex].Kind = fckList);
end;

function TCWSFMXFlyoutMenuWin.CellRect(const AIndex: Integer): TRectF;
begin
  Result := FCells[AIndex].Rect;
  if FCells[AIndex].Kind = fckList then
    Result.Offset(0, -FScroll);
end;

function TCWSFMXFlyoutMenuWin.CellSelectable(const AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex <= High(FCells)) and not FCells[AIndex].Item.IsSeparator and
    ((FCells[AIndex].Kind = fckMore) or FCells[AIndex].Item.Enabled);
end;

procedure TCWSFMXFlyoutMenuWin.Measure;
begin
  Layout;
end;

procedure TCWSFMXFlyoutMenuWin.Layout;
var
  I, AccelIndex: Integer;
  TextWidth, MaxText, ContentWidth, Y, ListWidth, X, W, CapTop, Baseline: Single;
  E: TRectF;
  Pitch: Single;
begin
  if FGlyphOffsets = nil then
    FGlyphOffsets := TDictionary<string, Single>.Create;
  FGlyphOffsets.Clear;
  BuildCells;

  FHasGlyphColumn := False;
  FShortcutWidth := 0;
  MaxText := 0;
  for I := 0 to High(FCells) do
    if FCells[I].Kind = fckList then
    begin
      if FCells[I].Item.IsSeparator then
        Continue;
      if (FCells[I].Item.Glyph <> '') or FCells[I].Item.Checked or (FCells[I].Image <> nil) or
        (FCells[I].Path <> nil) then
        FHasGlyphColumn := True;
      TextWidth := MeasureTextWidth(StripAccelerator(FCells[I].Item.Caption, AccelIndex),
        FStyle.FontFamily, S(FStyle.FontSize));
      MaxText := Max(MaxText, TextWidth);
      FShortcutWidth := Max(FShortcutWidth, MeasureTextWidth(FCells[I].Item.ShortcutText,
        FStyle.FontFamily, S(FStyle.ShortcutFontSize)));
    end;

  { The list: widest of its content, the minimum and, under a bar, the bar. }
  ContentWidth := S(ItemPaddingX) * 2 + MaxText;
  if FHasGlyphColumn then
    ContentWidth := ContentWidth + S(Max(FStyle.GlyphSize, 16) + GlyphColumnGap);
  if FShortcutWidth > 0 then
    ContentWidth := ContentWidth + S(ShortcutGap) + FShortcutWidth;
  for I := 0 to High(FCells) do
    if (FCells[I].Kind = fckList) and FCells[I].Item.HasChildren then
    begin
      ContentWidth := ContentWidth + S(ChevronGap + ChevronSize);
      Break;
    end;
  if (FParent = nil) and (FOptions.MinWidth > 0) then
    ListWidth := Ceil(Max(ContentWidth + S(ItemMarginX + PresenterBorder) * 2, S(FOptions.MinWidth)))
  else
    ListWidth := Ceil(Max(ContentWidth + S(ItemMarginX + PresenterBorder) * 2, S(MinMenuWidth)));
  if HasBar then
    FWidth := Ceil(Max(BarWidth, ListWidth))
  else
    FWidth := Ceil(ListWidth);

  Y := 0;
  FListTop := 0;
  Pitch := S(FStyle.ItemHeight) + S(ItemMarginY) * 2;
  if HasBar then
  begin
    { Bar buttons, centered in the bar when the list is wider. }
    X := S(PresenterBorder + WinUIFlyoutBarPadding) + (FWidth - BarWidth) / 2;
    for I := 0 to High(FCells) do
      if FCells[I].Kind in [fckBar, fckMore] then
      begin
        if (FCells[I].Kind = fckBar) and FCells[I].Item.IsSeparator then
          W := S(WinUIFlyoutBarSeparatorWidth)
        else if FCells[I].Kind = fckBar then
          W := BarButtonWidth(FCells[I].Item)
        else
          W := S(WinUIFlyoutBarMoreWidth);
        FCells[I].Rect := TRectF.Create(X, S(PresenterBorder + WinUIFlyoutBarPadding), X + W,
          S(WinUIFlyoutBarHeight) - S(PresenterBorder + WinUIFlyoutBarPadding));
        X := X + W;
      end;
    Y := S(WinUIFlyoutBarHeight);
  end;

  if ListPresent then
  begin
    if HasBar then
    begin
      { The line between the bar and the list. }
      FListTop := Y + S(SeparatorPaddingY * 2 + SeparatorHeight) - S(PresenterPaddingY);
      Y := Y + S(SeparatorPaddingY * 2 + SeparatorHeight);
    end
    else
    begin
      FListTop := 0;
      Y := S(PresenterBorder);
    end;
    FListTop := Y;
    Y := Y + S(PresenterPaddingY);
    for I := 0 to High(FCells) do
      if FCells[I].Kind = fckList then
      begin
        if FCells[I].Item.IsSeparator then
        begin
          FCells[I].Rect := TRectF.Create(S(PresenterBorder), Y, FWidth - S(PresenterBorder),
            Y + S(SeparatorHeight + SeparatorPaddingY * 2));
          Y := FCells[I].Rect.Bottom;
        end
        else
        begin
          Y := Y + S(ItemMarginY);
          FCells[I].Rect := TRectF.Create(S(PresenterBorder + ItemMarginX), Y,
            FWidth - S(PresenterBorder + ItemMarginX), Y + S(FStyle.ItemHeight));
          Y := FCells[I].Rect.Bottom + S(ItemMarginY);
        end;
      end;
    Y := Y + S(PresenterPaddingY);
    FListHeight := Y - FListTop;
    FViewHeight := FListHeight;
    if FMaxHeight > 0 then
      FViewHeight := Min(FListHeight, FMaxHeight - FListTop - S(PresenterBorder));
    if FOptions.MaxVisibleItems > 0 then
      FViewHeight := Min(FViewHeight, S(PresenterPaddingY * 2) + FOptions.MaxVisibleItems * Pitch);
    FViewHeight := Max(FViewHeight, Min(FListHeight, Pitch));
    FScroll := EnsureRange(FScroll, 0, Max(0, FListHeight - FViewHeight));
    FHeight := Ceil(FListTop + FViewHeight + S(PresenterBorder));
  end
  else
  begin
    FListHeight := 0;
    FViewHeight := 0;
    FScroll := 0;
    FHeight := Ceil(Y);
  end;
  SetLength(FItemRects, Length(FCells));
  for I := 0 to High(FCells) do
    FItemRects[I] := FCells[I].Rect;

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

function TCWSFMXFlyoutMenuWin.ShadowLayers: TArray<TCWSFMXShadowLayer>;
begin
  Result := [TCWSFMXShadowLayer.Create(0, S(FStyle.ShadowAmbientBlur), FStyle.ShadowAmbientOpacity),
    TCWSFMXShadowLayer.Create(S(FStyle.ShadowKeyOffsetY), S(FStyle.ShadowKeyBlur), FStyle.ShadowKeyOpacity)];
end;

function TCWSFMXFlyoutMenuWin.SurfaceCornerRadius: Single;
begin
  Result := FStyle.CornerRadius;
end;

function TCWSFMXFlyoutMenuWin.HasShadow: Boolean;
begin
  Result := FStyle.Shadow;
end;

function TCWSFMXFlyoutMenuWin.ItemCount: Integer;
begin
  Result := Length(FCells);
end;

function TCWSFMXFlyoutMenuWin.IsSelectable(const AIndex: Integer): Boolean;
begin
  Result := CellSelectable(AIndex);
end;

function TCWSFMXFlyoutMenuWin.ItemAt(const AX, AY: Integer): Integer;
var
  I: Integer;
  R: TRectF;
  P: TPointF;
begin
  Result := -1;
  if not InsideSurface(AX, AY) then
    Exit;
  P := TPointF.Create(AX, AY);
  for I := 0 to High(FCells) do
  begin
    if FCells[I].Kind = fckList then
    begin
      // The part of the list scrolled out of its viewport is not there.
      if (AY < FListTop) or (AY >= FListTop + FViewHeight) then
        Continue;
    end;
    R := CellRect(I);
    if R.Contains(P) then
      Exit(I);
  end;
  { The gap between two list items still belongs to the item above it. }
  for I := 0 to High(FCells) do
    if (FCells[I].Kind = fckList) and (AY >= FListTop) and (AY < FListTop + FViewHeight) then
    begin
      R := CellRect(I);
      if (AY >= R.Top - S(ItemMarginY)) and (AY < R.Bottom + S(ItemMarginY)) and
        not FCells[I].Item.IsSeparator then
        Exit(I);
    end;
end;

procedure TCWSFMXFlyoutMenuWin.PaintBarCell(const ACanvas: TCanvas; const ACell: TCWSFMXFlyoutCell;
  const AIndex: Integer);
var
  R, IconBox, LabelBox, GlyphBoxR: TRectF;
  TextColor, AccentColor: TAlphaColor;
  Radius, IconSize, LabelSize: Single;
  Caption, Glyph, Family: string;
  AccelIndex: Integer;
  Enabled: Boolean;
begin
  R := ACell.Rect;
  if ACell.Item.IsSeparator then
  begin
    ACanvas.Fill.Color := FStyle.Separator;
    ACanvas.FillRect(TRectF.Create(Round((R.Left + R.Right) / 2 - S(0.5)), Round(S(WinUIFlyoutBarSeparatorTop)),
      Round((R.Left + R.Right) / 2 - S(0.5)) + Max(1, Round(S(1))),
      Round(S(WinUIFlyoutBarSeparatorTop)) + Round(S(WinUIFlyoutBarSeparatorHeight))), 0, 0, AllCorners, 1);
    Exit;
  end;
  Radius := S(FStyle.ItemCornerRadius);
  Enabled := (ACell.Kind = fckMore) or ACell.Item.Enabled;
  if Enabled and ((AIndex = FHot) or ((ACell.Kind = fckMore) and FExpanded) or (AIndex = FChildCell)) then
  begin
    if AIndex = FPressed then
      ACanvas.Fill.Color := FStyle.PressedBackground
    else
      ACanvas.Fill.Color := FStyle.HoverBackground;
    ACanvas.FillRect(R, Radius, Radius, AllCorners, 1);
  end;
  if Enabled then
  begin
    TextColor := FStyle.Text;
    AccentColor := FStyle.IconAccent;
  end
  else
  begin
    TextColor := FStyle.DisabledText;
    AccentColor := FStyle.DisabledText;
  end;
  IconSize := S(WinUIFlyoutBarIconSize);

  if ACell.Kind = fckMore then
  begin
    IconBox := R;
    DrawTextIn(ACanvas, TRectF.Create(IconBox.Left, IconBox.Top + GlyphOffset(WinUIFlyoutGlyphMore),
      IconBox.Right, IconBox.Bottom + GlyphOffset(WinUIFlyoutGlyphMore)), WinUIFlyoutGlyphMore,
      GlyphFamily, IconSize, TextColor, TTextAlign.Center);
    Exit;
  end;

  Caption := StripAccelerator(ACell.Item.Caption, AccelIndex);
  if FOptions.CollapsedLabels or (Caption = '') then
    IconBox := R
  else
    IconBox := TRectF.Create(R.Left, S(WinUIFlyoutBarIconTop), R.Right,
      S(WinUIFlyoutBarIconTop + WinUIFlyoutBarIconSize));
  IconBox.Offset(S(ACell.Item.IconOffset.X), S(ACell.Item.IconOffset.Y));
  if (ACell.Image <> nil) and not ACell.Image.IsEmpty then
  begin
    LabelBox := TRectF.Create(0, 0, IconSize, IconSize);
    LabelBox := LabelBox.CenterAt(IconBox);
    LabelBox := TRectF.Create(Round(LabelBox.Left), Round(LabelBox.Top), Round(LabelBox.Left) +
      Round(LabelBox.Width), Round(LabelBox.Top) + Round(LabelBox.Height));
    ACanvas.DrawBitmap(ACell.Image, ACell.Image.BoundsF, LabelBox, IfThen(Enabled, 1, DisabledImageOpacity), False);
  end
  else if ACell.Path <> nil then
  begin
    LabelBox := TRectF.Create(0, 0, IconSize, IconSize);
    LabelBox := LabelBox.CenterAt(IconBox);
    LabelBox := TRectF.Create(Round(LabelBox.Left), Round(LabelBox.Top), Round(LabelBox.Left) +
      Round(LabelBox.Width), Round(LabelBox.Top) + Round(LabelBox.Height));
    DrawIconPathTwoTone(ACanvas, ACell.Path, ACell.AccentPath, ACell.Item.IconViewBox, LabelBox,
      TextColor, AccentColor, 1);
  end
  else if ACell.Item.Glyph <> '' then
  begin
    Glyph := ACell.Item.Glyph;
    Family := ItemGlyphFamily(ACell.Item);
    GlyphBoxR := TRectF.Create(IconBox.Left, IconBox.Top + GlyphOffset(Glyph, 0, Family),
      IconBox.Right, IconBox.Bottom + GlyphOffset(Glyph, 0, Family));
    DrawTextIn(ACanvas, GlyphBoxR, Glyph, Family, IconSize, TextColor, TTextAlign.Center);
    // The accent layer on the same cell: the offset of the main glyph.
    if ACell.Item.AccentGlyph <> '' then
      DrawTextIn(ACanvas, GlyphBoxR, ACell.Item.AccentGlyph, Family, IconSize, AccentColor,
        TTextAlign.Center);
  end;
  if not FOptions.CollapsedLabels and (Caption <> '') then
  begin
    LabelSize := S(WinUIFlyoutBarLabelSize);
    if not FKeyboardCues then
      AccelIndex := -1;
    LabelBox := TRectF.Create(R.Left, S(WinUIFlyoutBarLabelTop), R.Right,
      S(WinUIFlyoutBarLabelTop + WinUIFlyoutBarLabelHeight));
    DrawTextIn(ACanvas, LabelBox, Caption, FStyle.FontFamily, LabelSize, TextColor, TTextAlign.Center,
      AccelIndex);
  end;
end;

procedure TCWSFMXFlyoutMenuWin.PaintListCell(const ACanvas: TCanvas; const ACell: TCWSFMXFlyoutCell;
  const AIndex: Integer; const ARect: TRectF);
var
  R, Box, ImageRect: TRectF;
  X, Radius, GlyphBox, Opacity, TextShift, IconSize: Single;
  TextColor, ShortcutColor, AccentColor: TAlphaColor;
  Caption, Glyph, Family: string;
  AccelIndex: Integer;
  Enabled: Boolean;
begin
  R := ARect;
  if ACell.Item.IsSeparator then
  begin
    ACanvas.Fill.Color := FStyle.Separator;
    ACanvas.FillRect(TRectF.Create(R.Left, R.Top + S(SeparatorPaddingY), R.Right,
      R.Top + S(SeparatorPaddingY + SeparatorHeight)), 0, 0, AllCorners, 1);
    Exit;
  end;
  Enabled := ACell.Item.Enabled;
  Radius := S(FStyle.ItemCornerRadius);
  GlyphBox := S(Max(FStyle.GlyphSize, 16));

  if Enabled and ((AIndex = FHot) or (AIndex = FChildCell)) then
  begin
    if AIndex = FPressed then
      ACanvas.Fill.Color := FStyle.PressedBackground
    else
      ACanvas.Fill.Color := FStyle.HoverBackground;
    ACanvas.FillRect(R, Radius, Radius, AllCorners, 1);
  end;

  if Enabled then
  begin
    TextColor := FStyle.Text;
    ShortcutColor := FStyle.ShortcutText;
    AccentColor := FStyle.IconAccent;
  end
  else
  begin
    TextColor := FStyle.DisabledText;
    ShortcutColor := FStyle.DisabledText;
    AccentColor := FStyle.DisabledText;
  end;

  X := R.Left + S(ItemPaddingX);
  if FHasGlyphColumn then
  begin
    Family := GlyphFamily;
    if ACell.Item.Checked then
    begin
      if ACell.Item.Radio then
        Glyph := WinUIFlyoutGlyphRadio
      else
        Glyph := WinUIGlyphCheckMark;
    end
    else
    begin
      Glyph := ACell.Item.Glyph;
      Family := ItemGlyphFamily(ACell.Item);
    end;
    if ACell.Item.Checked then
      IconSize := FStyle.GlyphSize
    else
      IconSize := ItemIconSize;
    Box := TRectF.Create(X, R.Top, X + GlyphBox, R.Bottom);
    if not ACell.Item.Checked then
      Box.Offset(S(ACell.Item.IconOffset.X), S(ACell.Item.IconOffset.Y));
    if not ACell.Item.Checked and (ACell.Image <> nil) and not ACell.Image.IsEmpty then
    begin
      ImageRect := TRectF.Create(0, 0, S(FStyle.GlyphSize), S(FStyle.GlyphSize));
      ImageRect := ImageRect.CenterAt(Box);
      ImageRect := TRectF.Create(Round(ImageRect.Left), Round(ImageRect.Top),
        Round(ImageRect.Left) + Round(ImageRect.Width), Round(ImageRect.Top) + Round(ImageRect.Height));
      if Enabled then
        Opacity := 1
      else
        Opacity := DisabledImageOpacity;
      ACanvas.DrawBitmap(ACell.Image, ACell.Image.BoundsF, ImageRect, Opacity, False);
    end
    else if not ACell.Item.Checked and (ACell.Path <> nil) then
    begin
      ImageRect := TRectF.Create(0, 0, S(ItemIconSize), S(ItemIconSize));
      ImageRect := ImageRect.CenterAt(Box);
      ImageRect := TRectF.Create(Round(ImageRect.Left), Round(ImageRect.Top),
        Round(ImageRect.Left) + Round(ImageRect.Width), Round(ImageRect.Top) + Round(ImageRect.Height));
      DrawIconPathTwoTone(ACanvas, ACell.Path, ACell.AccentPath, ACell.Item.IconViewBox, ImageRect,
        TextColor, AccentColor, 1);
    end
    else
    begin
      Box.Offset(0, GlyphOffset(Glyph, IconSize, Family));
      DrawTextIn(ACanvas, Box, Glyph, Family, S(IconSize), TextColor, TTextAlign.Center);
      // The accent layer on the same cell: the offset of the main glyph.
      if not ACell.Item.Checked and (Glyph <> '') and (ACell.Item.AccentGlyph <> '') then
        DrawTextIn(ACanvas, Box, ACell.Item.AccentGlyph, Family, S(IconSize), AccentColor,
          TTextAlign.Center);
    end;
    X := X + GlyphBox + S(GlyphColumnGap);
  end;

  Caption := StripAccelerator(ACell.Item.Caption, AccelIndex);
  if not FKeyboardCues then
    AccelIndex := -1;
  TextShift := -Round(FTextCenter);
  DrawTextIn(ACanvas, TRectF.Create(X, R.Top + TextShift, R.Right - S(ItemPaddingX), R.Bottom + TextShift),
    Caption, FStyle.FontFamily, S(FStyle.FontSize), TextColor, TTextAlign.Leading, AccelIndex);

  if ACell.Item.HasChildren then
  begin
    Box := TRectF.Create(R.Right - S(ItemPaddingX) - S(ChevronSize), R.Top, R.Right - S(ItemPaddingX), R.Bottom);
    Box.Offset(0, GlyphOffset(WinUIFlyoutGlyphChevron));
    DrawTextIn(ACanvas, Box, WinUIFlyoutGlyphChevron, GlyphFamily, S(ChevronSize), ShortcutColor,
      TTextAlign.Center);
  end
  else if ACell.Item.ShortcutText <> '' then
    DrawTextIn(ACanvas, TRectF.Create(R.Right - S(ItemPaddingX) - FShortcutWidth - 1, R.Top + TextShift,
      R.Right - S(ItemPaddingX), R.Bottom + TextShift), ACell.Item.ShortcutText, FStyle.FontFamily,
      S(FStyle.ShortcutFontSize), ShortcutColor, TTextAlign.Trailing);
end;

procedure TCWSFMXFlyoutMenuWin.RenderContent;
var
  Bitmap: TBitmap;
  Canvas: TCanvas;
  Data: TBitmapData;
  I, Y: Integer;
  Thickness, ThumbH, ThumbY, Range: Single;
  R: TRectF;
  State: TCanvasSaveState;
begin
  Bitmap := TBitmap.Create(FWidth, FHeight);
  try
    Canvas := Bitmap.Canvas;
    if not Canvas.BeginScene then
      Exit;
    try
      Canvas.Clear(SurfaceFill(FStyle.Background));
      Canvas.Fill.Kind := TBrushKind.Solid;

      for I := 0 to High(FCells) do
        if FCells[I].Kind in [fckBar, fckMore] then
          PaintBarCell(Canvas, FCells[I], I);

      if HasBar and ListPresent then
      begin
        // The line under the bar.
        Canvas.Fill.Color := FStyle.Separator;
        Canvas.FillRect(TRectF.Create(S(PresenterBorder), S(WinUIFlyoutBarHeight) + S(SeparatorPaddingY),
          FWidth - S(PresenterBorder), S(WinUIFlyoutBarHeight) + S(SeparatorPaddingY + SeparatorHeight)),
          0, 0, AllCorners, 1);
      end;

      if ListPresent then
      begin
        State := Canvas.SaveState;
        Canvas.IntersectClipRect(TRectF.Create(0, FListTop, FWidth, FListTop + FViewHeight));
        for I := 0 to High(FCells) do
          if FCells[I].Kind = fckList then
          begin
            R := CellRect(I);
            if (R.Bottom < FListTop) or (R.Top > FListTop + FViewHeight) then
              Continue;
            PaintListCell(Canvas, FCells[I], I, R);
          end;
        Canvas.RestoreState(State);

        Range := FListHeight - FViewHeight;
        if Range > 0 then
        begin
          // A thin thumb, like the scroll bar of the list of a ComboBox at rest.
          ThumbH := Max(S(ScrollMinThumb), FViewHeight * FViewHeight / FListHeight);
          ThumbY := FListTop + (FViewHeight - ThumbH) * (FScroll / Range);
          Canvas.Fill.Color := FStyle.ShortcutText;
          Canvas.FillRect(TRectF.Create(FWidth - S(ScrollThumbMargin) - S(ScrollThumbWidth), ThumbY,
            FWidth - S(ScrollThumbMargin), ThumbY + ThumbH), S(ScrollThumbWidth) / 2, S(ScrollThumbWidth) / 2,
            AllCorners, 1);
        end;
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

procedure TCWSFMXFlyoutMenuWin.UpdateScreenOrigin;
var
  R: TRect;
begin
  if (FWnd <> 0) and GetWindowRect(FWnd, R) then
    FScreenOrigin := TPoint.Create(R.Left + FMargin, R.Top + FMargin);
end;

procedure TCWSFMXFlyoutMenuWin.Relayout;
var
  Work: TRect;
  Info: TMonitorInfo;
  Pos: TPoint;
begin
  if FWnd = 0 then
    Exit;
  Pos := FScreenOrigin;
  Measure;
  BuildMaskAndShadow;
  Info.cbSize := SizeOf(Info);
  if GetMonitorInfo(MonitorFromPoint(Pos, MONITOR_DEFAULTTONEAREST), @Info) then
  begin
    Work := Info.rcWork;
    if Pos.Y + FHeight > Work.Bottom then
      Pos.Y := Max(Work.Top, Work.Bottom - FHeight);
  end;
  SetWindowPos(FWnd, 0, Pos.X - FMargin, Pos.Y - FMargin, WindowWidth, WindowHeight,
    SWP_NOACTIVATE or SWP_NOZORDER);
  FScreenOrigin := Pos;
  Redraw;
end;

procedure TCWSFMXFlyoutMenuWin.SetExpanded(const AValue: Boolean);
begin
  if FExpanded = AValue then
    Exit;
  CloseChild;
  FExpanded := AValue;
  FHot := -1;
  FScroll := 0;
  Relayout;
end;

procedure TCWSFMXFlyoutMenuWin.ScrollBy(const ADelta: Single);
var
  Old: Single;
begin
  Old := FScroll;
  FScroll := EnsureRange(FScroll + ADelta, 0, Max(0, FListHeight - FViewHeight));
  if FScroll <> Old then
  begin
    CloseChild;
    Redraw;
  end;
end;

procedure TCWSFMXFlyoutMenuWin.EnsureVisible(const AIndex: Integer);
var
  R: TRectF;
begin
  if not IsListCell(AIndex) then
    Exit;
  R := CellRect(AIndex);
  if R.Top - S(ItemMarginY) < FListTop then
    ScrollBy(R.Top - S(ItemMarginY) - FListTop)
  else if R.Bottom + S(ItemMarginY) > FListTop + FViewHeight then
    ScrollBy(R.Bottom + S(ItemMarginY) - (FListTop + FViewHeight));
end;

procedure TCWSFMXFlyoutMenuWin.StartTimer(const ACell: Integer);
begin
  FPendingCell := ACell;
  if (FWnd <> 0) and not FTimerOn then
    FTimerOn := SetTimer(FWnd, TimerId, WinUIFlyoutSubmenuDelay, nil) <> 0;
end;

procedure TCWSFMXFlyoutMenuWin.StopTimer;
begin
  if FTimerOn and (FWnd <> 0) then
    KillTimer(FWnd, TimerId);
  FTimerOn := False;
  FPendingCell := -1;
end;

procedure TCWSFMXFlyoutMenuWin.TimerFired;
var
  Cell: Integer;
begin
  Cell := FPendingCell;
  StopTimer;
  if Cell = -2 then
    CloseChild
  else if (Cell >= 0) and (Cell = FHot) and FCells[Cell].Item.HasChildren then
    OpenChildOf(Cell, False);
end;

function TCWSFMXFlyoutMenuWin.Deepest: TCWSFMXFlyoutMenuWin;
begin
  Result := Self;
  while (Result.FChild <> nil) and Result.FChild.Visible do
    Result := Result.FChild;
end;

function TCWSFMXFlyoutMenuWin.OwnsWindow(const AWnd: HWND): Boolean;
var
  Level: TCWSFMXFlyoutMenuWin;
begin
  Level := Self;
  while Level <> nil do
  begin
    if (Level.FWnd <> 0) and (Level.FWnd = AWnd) then
      Exit(True);
    Level := Level.FChild;
  end;
  Result := False;
end;

procedure TCWSFMXFlyoutMenuWin.CloseChild;
begin
  StopTimer;
  FChildCell := -1;
  if (FChild <> nil) and FChild.Visible then
  begin
    FChild.Close;
    Redraw;
  end;
end;

procedure TCWSFMXFlyoutMenuWin.OpenChildOf(const ACell: Integer; const AFocusFirst: Boolean);
var
  Items: TCWSFMXFlyoutItems;
  Tag: NativeInt;
  R: TRectF;
  Pt: TPoint;
begin
  if not CellSelectable(ACell) or not FCells[ACell].Item.HasChildren then
    Exit;
  if (FChild <> nil) and FChild.Visible and (FChildCell = ACell) then
  begin
    if AFocusFirst then
      FChild.MoveHotCell(1);
    Exit;
  end;
  Tag := FCells[ACell].Item.Tag;
  Items := nil;
  if Assigned(FRoot.FOnGetChildren) then
    FRoot.FOnGetChildren(Tag, Items);
  if Length(Items) = 0 then
    Exit;
  CloseChild;
  R := CellRect(ACell);
  if FCells[ACell].Kind = fckList then
    Pt := TPoint.Create(FScreenOrigin.X + FWidth - Round(S(WinUIFlyoutSubmenuOverlap)),
      FScreenOrigin.Y + Round(R.Top - S(WinUIFlyoutSubmenuRaise)))
  else
    // A command of the bar: its list opens under the button.
    Pt := TPoint.Create(FScreenOrigin.X + Round(R.Left), FScreenOrigin.Y + FHeight);
  if FChild = nil then
  begin
    FChild := TCWSFMXFlyoutMenuWin.Create;
    FChild.FChained := True;
  end;
  FChildCell := ACell;
  FChild.OpenAsChild(Self, Items, Pt, AFocusFirst);
  Redraw;
end;

procedure TCWSFMXFlyoutMenuWin.OpenAsChild(const AParent: TCWSFMXFlyoutMenuWin;
  const AItems: TCWSFMXFlyoutItems; const AScreenPoint: TPoint; const AFocusFirst: Boolean);
var
  Info: TMonitorInfo;
begin
  FParent := AParent;
  FRoot := AParent.FRoot;
  FStyle := AParent.FStyle;
  FOptions := AParent.FOptions;
  FKeyboardCues := AParent.FKeyboardCues;
  FOwnerWnd := AParent.FOwnerWnd;
  // A submenu of a topmost menu (notification area) must not open under it.
  Topmost := AParent.Topmost;
  FBar := nil;
  FItems := Copy(AItems);
  FExpanded := False;
  FScroll := 0;
  FHot := -1;
  FPressed := -1;
  FTrackingLeave := False;
  FChildCell := -1;
  FPendingCell := -1;
  FMaxHeight := 0;
  Info.cbSize := SizeOf(Info);
  if GetMonitorInfo(MonitorFromPoint(AScreenPoint, MONITOR_DEFAULTTONEAREST), @Info) then
    FMaxHeight := Info.rcWork.Height - 2 * S(ScreenMargin) / 2;
  PrepareBackdrop(FStyle.Acrylic, FStyle.Background);
  PrepareScale(FOwnerWnd);
  Measure;
  BuildMaskAndShadow;
  ShowAt(FOwnerWnd, AScreenPoint);
  UpdateScreenOrigin;
  if AFocusFirst then
    MoveHotCell(1);
end;

procedure TCWSFMXFlyoutMenuWin.AdjustPosition(var APoint: TPoint; const AWork: TRect);
begin
  if FParent <> nil then
  begin
    // No room right of the parent: the submenu opens on its left side.
    if APoint.X + FWidth > AWork.Right then
      APoint.X := FParent.FScreenOrigin.X + Round(S(WinUIFlyoutSubmenuOverlap)) - FWidth;
    if APoint.Y + FHeight > AWork.Bottom then
      APoint.Y := AWork.Bottom - FHeight;
  end
  else if FOptions.AlignRight then
    APoint.X := APoint.X - FWidth;
end;

procedure TCWSFMXFlyoutMenuWin.Popup(const AOwnerWnd: HWND; const ABar, AItems: TCWSFMXFlyoutItems;
  const AStyle: TCWSFMXMenuStyle; const AOptions: TCWSFMXFlyoutOptions; const AScreenPoint: TPoint;
  const AKeyboardCues: Boolean);
var
  Info: TMonitorInfo;
begin
  Close;
  if (Length(ABar) = 0) and (Length(AItems) = 0) then
    Exit;
  FRoot := Self;
  FParent := nil;
  FChained := False;
  FBar := Copy(ABar);
  FItems := Copy(AItems);
  FStyle := AStyle;
  FOptions := AOptions;
  FKeyboardCues := AKeyboardCues;
  FOwnerWnd := AOwnerWnd;
  FExpanded := False;
  FScroll := 0;
  FHot := -1;
  FPressed := -1;
  FChildCell := -1;
  FPendingCell := -1;
  FTrackingLeave := False;
  FMaxHeight := 0;
  Info.cbSize := SizeOf(Info);
  if GetMonitorInfo(MonitorFromPoint(AScreenPoint, MONITOR_DEFAULTTONEAREST), @Info) then
    FMaxHeight := Info.rcWork.Height;
  PrepareBackdrop(FStyle.Acrylic, FStyle.Background);
  PrepareScale(AOwnerWnd);
  Measure;
  BuildMaskAndShadow;
  ShowAt(AOwnerWnd, AScreenPoint);
  UpdateScreenOrigin;
  { The menu opens from the mouse up of the right button, while the form still
    holds the mouse: without this the menu would get no mouse moves (no hover). }
  ReleaseCapture;
end;

procedure TCWSFMXFlyoutMenuWin.Close;
begin
  StopTimer;
  if FChild <> nil then
    FChild.Close;
  FChildCell := -1;
  inherited;
  FreeImages;
end;

procedure TCWSFMXFlyoutMenuWin.Choose(const ATag: NativeInt);
var
  Handler: TCWSFMXFlyoutClickEvent;
  RootMenu: TCWSFMXFlyoutMenuWin;
begin
  RootMenu := FRoot;
  Handler := RootMenu.FOnItemClick;
  RootMenu.Close;
  if Assigned(Handler) then
    Handler(ATag);
end;

procedure TCWSFMXFlyoutMenuWin.ChooseCell(const AIndex: Integer);
begin
  if not CellSelectable(AIndex) then
    Exit;
  if FCells[AIndex].Kind = fckMore then
  begin
    SetExpanded(not FExpanded);
    Exit;
  end;
  if FCells[AIndex].Item.HasChildren then
  begin
    OpenChildOf(AIndex, False);
    Exit;
  end;
  Choose(FCells[AIndex].Item.Tag);
end;

procedure TCWSFMXFlyoutMenuWin.MoveHotCell(const ADelta: Integer);
var
  I, Index, Count: Integer;
begin
  Count := Length(FCells);
  if Count = 0 then
    Exit;
  Index := FHot;
  if Index < 0 then
    if ADelta > 0 then
      Index := -1
    else
      Index := Count;
  for I := 1 to Count do
  begin
    Index := (Index + ADelta + Count) mod Count;
    if CellSelectable(Index) then
    begin
      EnsureVisible(Index);
      SetHot(Index);
      Exit;
    end;
  end;
end;

function TCWSFMXFlyoutMenuWin.Accelerator(const AChar: Char): Boolean;
var
  I, AccelIndex: Integer;
  Caption: string;
begin
  for I := 0 to High(FCells) do
  begin
    if not CellSelectable(I) or (FCells[I].Kind = fckMore) then
      Continue;
    Caption := StripAccelerator(FCells[I].Item.Caption, AccelIndex);
    if (AccelIndex >= 0) and (Caption.Chars[AccelIndex].ToUpper = AChar.ToUpper) then
    begin
      SetHot(I);
      ChooseCell(I);
      Exit(True);
    end;
  end;
  Result := False;
end;

function TCWSFMXFlyoutMenuWin.LevelKey(const AKey: Word): Boolean;
var
  CharCode: Cardinal;
  Step: Integer;
begin
  Result := True;
  case AKey of
    VK_ESCAPE:
      if FParent <> nil then
      begin
        FParent.FChildCell := -1;
        FParent.StopTimer;
        Close;
        FParent.Redraw;
      end
      else
        Close;
    VK_DOWN:
      if HasBar and (FHot >= 0) and (FCells[FHot].Kind <> fckList) and ListPresent then
      begin
        // From the bar into the list.
        FHot := -1;
        for Step := 0 to High(FCells) do
          if (FCells[Step].Kind = fckList) and CellSelectable(Step) then
          begin
            EnsureVisible(Step);
            SetHot(Step);
            Break;
          end;
      end
      else
        MoveHotCell(1);
    VK_UP: MoveHotCell(-1);
    VK_HOME:
      begin
        FHot := -1;
        MoveHotCell(1);
      end;
    VK_END:
      begin
        FHot := -1;
        MoveHotCell(-1);
      end;
    VK_RIGHT:
      if (FHot >= 0) and CellSelectable(FHot) and FCells[FHot].Item.HasChildren then
        OpenChildOf(FHot, True)
      else if HasBar and (FHot >= 0) and (FCells[FHot].Kind <> fckList) then
        MoveHotCell(1)
      else
        Result := NavigateOut(1);
    VK_LEFT:
      if FParent <> nil then
      begin
        FParent.FChildCell := -1;
        Close;
        FParent.Redraw;
      end
      else if HasBar and (FHot >= 0) and (FCells[FHot].Kind <> fckList) then
        MoveHotCell(-1)
      else
        Result := NavigateOut(-1);
    VK_RETURN, VK_SPACE:
      if FHot >= 0 then
        ChooseCell(FHot)
      else
        Result := False;
  else
    CharCode := MapVirtualKey(AKey, MapVkToChar) and $7FFF;
    Result := (CharCode <> 0) and Accelerator(Char(CharCode));
  end;
end;

function TCWSFMXFlyoutMenuWin.NavigateOut(const ADirection: Integer): Boolean;
var
  Handler: TCWSFMXFlyoutNavigateEvent;
begin
  // The owner switches menus after the key hook has returned: the handler
  // closes this cascade and opens another one.
  Handler := FRoot.FOnNavigateOut;
  Result := Assigned(Handler);
  if Result then
    TThread.ForceQueue(nil,
      procedure
      begin
        Handler(ADirection);
      end);
end;

function TCWSFMXFlyoutMenuWin.HandleKey(const AKey: Word): Boolean;
begin
  // The keyboard belongs to the deepest open level of the cascade.
  Result := Deepest.LevelKey(AKey);
end;

function TCWSFMXFlyoutMenuWin.WindowAtCursor: TCWSFMXFlyoutMenuWin;
var
  Pt: TPoint;
  Level: TCWSFMXFlyoutMenuWin;
  R: TRect;
begin
  Result := nil;
  GetCursorPos(Pt);
  Level := Self;
  while Level <> nil do
  begin
    if (Level.FWnd <> 0) and GetWindowRect(Level.FWnd, R) then
    begin
      R.Inflate(-Level.FMargin, -Level.FMargin);
      if R.Contains(Pt) then
        Result := Level;
    end;
    Level := Level.FChild;
  end;
end;

function TCWSFMXFlyoutMenuWin.HandleWheel(const ADelta: Integer): Boolean;
var
  Level: TCWSFMXFlyoutMenuWin;
begin
  Result := True;
  Level := WindowAtCursor;
  if Level = nil then
    Level := Deepest;
  if Level.FListHeight > Level.FViewHeight then
    Level.ScrollBy(-ADelta / 120 * WheelItems * (S(FStyle.ItemHeight) + S(ItemMarginY) * 2));
end;

function TCWSFMXFlyoutMenuWin.WndProc(const AMsg: UINT; const AWParam: WPARAM;
  const ALParam: LPARAM): LRESULT;
var
  Tme: TTrackMouseEvent;
  X, Y, Index: Integer;
begin
  X := SmallInt(LoWord(DWORD(ALParam))) - FMargin;
  Y := SmallInt(HiWord(DWORD(ALParam))) - FMargin;
  case AMsg of
    WM_TIMER:
      if AWParam = TimerId then
      begin
        TimerFired;
        Exit(0);
      end;

    WM_MOUSEMOVE:
      begin
        if not FTrackingLeave then
        begin
          Tme.cbSize := SizeOf(Tme);
          Tme.dwFlags := TME_LEAVE;
          Tme.hwndTrack := FWnd;
          Tme.dwHoverTime := HOVER_DEFAULT;
          FTrackingLeave := TrackMouseEvent(Tme);
        end;
        Index := ItemAt(X, Y);
        if not CellSelectable(Index) then
          Index := -1;
        if Index <> FHot then
        begin
          SetHot(Index);
          if (Index >= 0) and FCells[Index].Item.HasChildren and (Index <> FChildCell) then
            StartTimer(Index)
          else if (FChild <> nil) and FChild.Visible and (Index <> FChildCell) and (Index >= 0) then
            StartTimer(-2)
          else if (Index = FChildCell) then
            StopTimer;
        end;
        Exit(0);
      end;

    WM_MOUSELEAVE:
      begin
        FTrackingLeave := False;
        FPressed := -1;
        // The pointer going into the submenu keeps the item of its parent lit.
        if not ((FChild <> nil) and FChild.Visible) then
          SetHot(-1)
        else
          Redraw;
        Exit(0);
      end;

    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK, WM_RBUTTONDOWN:
      begin
        if not InsideSurface(X, Y) then
        begin
          FRoot.Close;
          Exit(0);
        end;
        if AMsg <> WM_RBUTTONDOWN then
        begin
          FPressed := ItemAt(X, Y);
          Redraw;
        end;
        Exit(0);
      end;

    WM_LBUTTONUP, WM_RBUTTONUP:
      begin
        Index := ItemAt(X, Y);
        FPressed := -1;
        if CellSelectable(Index) then
          ChooseCell(Index)
        else
          Redraw;
        Exit(0);
      end;
  end;
  Result := inherited WndProc(AMsg, AWParam, ALParam);
end;

{$ENDIF}

end.
