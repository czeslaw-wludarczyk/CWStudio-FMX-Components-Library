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

unit CWSFMX.WinUI.CommandBar;

{ WinUI 3 CommandBar with AppBarButton, AppBarToggleButton and
  AppBarSeparator (controls/dev/CommonStyles: CommandBar_themeresources.xaml,
  AppBarButton_themeresources.xaml, AppBarToggleButton_themeresources.xaml,
  AppBarSeparator_themeresources.xaml).

  PrimaryCommands stand in the bar as icon buttons with a label;
  SecondaryCommands are the list of the "..." (More) button, the overflow
  menu. A command is a button (cbkButton), a toggle button (cbkToggle,
  IsChecked) or a separator (cbkSeparator); it has a Text (Label), an Icon, a
  ShortCut (shown in the overflow menu and run from anywhere in the form) and
  an optional DropDownMenu that opens under the button (or as a submenu in
  the overflow menu).

    Bar := TCWSFMXCommandBar.Create(Self);
    Bar.Parent := Self;
    Bar.DefaultLabelPosition := clpRight;
    with Bar.PrimaryCommands.Add do
    begin
      Text := 'Add';
      Icon.Glyph := #$E710;
      OnClick := AddClick;
    end;
    with Bar.SecondaryCommands.Add do
    begin
      Text := 'Settings';
      Icon.Glyph := #$E713;
      ShortCut := TextToShortCut('Ctrl+I');
    end;

  DefaultLabelPosition: clpBottom (WinUI default, 68 px wide buttons, label
  under the icon, 64 px bar), clpRight (label right of the icon, 48 px bar)
  or clpCollapsed (icons only, 48 px). WinUI hides bottom labels while a
  compact bar is closed; here the labels always show.

  AutoSize (default) makes the bar as wide as its commands. Otherwise
  IsDynamicOverflowEnabled moves the primary commands that do not fit into
  the overflow menu, from the last one, and CommandAlignment puts them on the
  right (WinUI) or on the left of a wider bar.

  IsOpen shows the open look (AcrylicInAppFillColorDefault with a 1 px
  CardStrokeColorDefaultSolid border) and the overflow menu, which opens
  under the bar, right aligned with it; it closes with the menu.

  Measured on WinUI Gallery (dark, 100 %, labels on the right): buttons 48
  px high, 12 px + 16 px icon + 8 px + 12 px label + 12 px wide ("Add" 71,
  "Edit" 69, "Share" 79), the More button 48 px; the backgrounds are inset
  2,6,2,6 (More 2,6,6,6) with 4 px corners; the bar starts its first command
  4 px from its left edge; open, it is 4 px rounded with a 1 px border and
  the overflow menu starts right under its bottom border. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Menus, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Icon
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.FlyoutMenu.Win{$ENDIF};

const
  // CommandBar_themeresources.xaml / AppBarButton_themeresources.xaml
  WinUIAppBarCompactHeight = 48;          // AppBarThemeCompactHeight
  WinUIAppBarMinHeight = 64;              // AppBarThemeMinHeight
  WinUIAppBarButtonWidth = 68;            // AppBarButton Width
  WinUIAppBarMoreWidth = 48;              // the "..." button
  WinUIAppBarIconSize = 16;               // AppBarButtonContentHeight
  WinUIAppBarLabelSize = 12;              // AppBarButtonLabelFontSize
  WinUIAppBarIconLeft = 12;               // AppBarButtonContentViewboxMargin 12,16,0,10
  WinUIAppBarIconTop = 16;
  WinUIAppBarLabelGap = 8;                // AppBarButtonTextLabelOnRightMargin 8,..,12,..
  WinUIAppBarLabelRight = 12;
  WinUIAppBarLabelBottomTop = 2;          // AppBarButtonContentViewboxCollapsedMargin 0,16,0,2
  WinUIAppBarInnerX = 2;                  // AppBarButtonInnerBorderMargin 2,6,2,6
  WinUIAppBarInnerY = 6;
  WinUIAppBarMoreInnerRight = 6;          // AppBarEllipsisButtonInnerBorderMargin 2,6,6,6
  WinUIAppBarSeparatorWidth = 5;          // 1 px + AppBarSeparatorMargin 2,8,2,8
  WinUIAppBarSeparatorMarginY = 8;
  WinUIAppBarPaddingLeft = 4;             // first command from the left edge (measured)
  WinUIAppBarOverflowMinWidth = 160;      // CommandBarOverflowMinWidth
  WinUIAppBarFocusMargin = 3;             // FocusVisualMargin -3

type
  TCWSFMXCommandBar = class;

  TCWSFMXAppBarCommandKind = (cbkButton, cbkToggle, cbkSeparator);

  /// <summary>One AppBarButton, AppBarToggleButton or AppBarSeparator.</summary>
  TCWSFMXAppBarCommand = class(TCollectionItem)
  private
    FKind: TCWSFMXAppBarCommandKind;
    FText: string;
    FIcon: TCWSFMXIcon;
    FIsChecked: Boolean;
    FEnabled: Boolean;
    FVisible: Boolean;
    FHint: string;
    FShortCut: TShortCut;
    FDropDownMenu: TPopupMenu;
    FTag: NativeInt;
    FOnClick: TNotifyEvent;
    procedure SetKind(const Value: TCWSFMXAppBarCommandKind);
    procedure SetText(const Value: string);
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetIsChecked(const Value: Boolean);
    procedure SetEnabled(const Value: Boolean);
    procedure SetVisible(const Value: Boolean);
    procedure SetDropDownMenu(const Value: TPopupMenu);
    procedure IconChanged(Sender: TObject);
    function Bar: TCWSFMXCommandBar;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// <summary>Runs the command: a toggle flips IsChecked, then OnClick.</summary>
    procedure Click;
  published
    property Kind: TCWSFMXAppBarCommandKind read FKind write SetKind default cbkButton;
    /// <summary>Label.</summary>
    property Text: string read FText write SetText;
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>State of a toggle command.</summary>
    property IsChecked: Boolean read FIsChecked write SetIsChecked default False;
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    property Visible: Boolean read FVisible write SetVisible default True;
    property Hint: string read FHint write FHint;
    /// <summary>Keyboard accelerator: shown in the overflow menu, runs the
    /// command from anywhere in the form.</summary>
    property ShortCut: TShortCut read FShortCut write FShortCut default 0;
    /// <summary>Menu of the command (AppBarButton.Flyout): opens under the
    /// button; in the overflow menu it is a submenu.</summary>
    property DropDownMenu: TPopupMenu read FDropDownMenu write SetDropDownMenu;
    property Tag: NativeInt read FTag write FTag default 0;
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
  end;

  TCWSFMXAppBarCommands = class(TOwnedCollection)
  private
    function GetItem(const AIndex: Integer): TCWSFMXAppBarCommand;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TCWSFMXAppBarCommand;
    property Items[const AIndex: Integer]: TCWSFMXAppBarCommand read GetItem; default;
  end;

  TCWSFMXCommandLabelPosition = (clpBottom, clpRight, clpCollapsed);
  TCWSFMXCommandAlignment = (cmaRight, cmaLeft);
  TCWSFMXOverflowButtonVisibility = (obvAuto, obvVisible, obvCollapsed);

  /// <summary>WinUI 3 CommandBar.</summary>
  TCWSFMXCommandBar = class(TControl, ICWSFMXPaletteClient)
  private
    FPrimary: TCWSFMXAppBarCommands;
    FSecondary: TCWSFMXAppBarCommands;
    FLabelPosition: TCWSFMXCommandLabelPosition;
    FAlignment: TCWSFMXCommandAlignment;
    FOverflowVisibility: TCWSFMXOverflowButtonVisibility;
    FDynamicOverflow: Boolean;
    FAutoSize: Boolean;
    FIsOpen: Boolean;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FUpdating: Boolean;
    { Layout: one rect per primary command (empty when hidden or overflowed). }
    FRects: TArray<TRectF>;
    FOverflowed: TArray<Boolean>;
    FMoreRect: TRectF;
    FHot: Integer;          // primary index, -2 = More, -1 = none
    FPressed: Integer;
    FFocusIndex: Integer;
    FFocusVisual: Boolean;
    FPointerFocus: Boolean;
    FClosedTick: Cardinal;
    FOnOpened: TNotifyEvent;
    FOnClosed: TNotifyEvent;
    {$IFDEF MSWINDOWS}
    FWin: TCWSFMXFlyoutMenuWin;
    FNodes: TList<TObject>;
    procedure WinClick(const ATag: NativeInt);
    procedure WinChildren(const ATag: NativeInt; out AItems: TCWSFMXFlyoutItems);
    procedure WinClosed(Sender: TObject);
    function NodeOf(const AObject: TObject): NativeInt;
    function CommandItem(const ACommand: TCWSFMXAppBarCommand): TCWSFMXFlyoutItem;
    function MenuItems(const AParent: TMenuItem): TCWSFMXFlyoutItems;
    function MenuFlyoutItem(const AItem: TMenuItem): TCWSFMXFlyoutItem;
    {$ENDIF}
    procedure SetPrimary(const Value: TCWSFMXAppBarCommands);
    procedure SetSecondary(const Value: TCWSFMXAppBarCommands);
    procedure SetLabelPosition(const Value: TCWSFMXCommandLabelPosition);
    procedure SetAlignment(const Value: TCWSFMXCommandAlignment);
    procedure SetOverflowVisibility(const Value: TCWSFMXOverflowButtonVisibility);
    procedure SetDynamicOverflow(const Value: Boolean);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetIsOpen(const Value: Boolean);
    function GetPalette: TCWSFMXPalette;
    function BarHeight: Single;
    function CommandWidth(const ACommand: TCWSFMXAppBarCommand): Single;
    function HasSecondary: Boolean;
    function MoreVisible(const AAnyOverflow: Boolean): Boolean;
    function HitIndex(const APoint: TPointF): Integer;
    function FocusableIndex(const AFrom, ADirection: Integer): Integer;
    procedure ClickIndex(const AIndex: Integer; const AKeyboard: Boolean);
    procedure PaintCommand(const ACanvas: TCanvas; const AIndex: Integer; const ACommand: TCWSFMXAppBarCommand;
      const ARect: TRectF; const APal: TCWSFMXPalette);
    procedure PaintMore(const ACanvas: TCanvas; const APal: TCWSFMXPalette);
    procedure PaintFocus(const ACanvas: TCanvas; const AInner: TRectF; const APal: TCWSFMXPalette);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    function DoGetUpdateRect: TRectF; override;
    procedure Paint; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseLeave; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    function GetDefaultSize: TSizeF; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Places the commands; with AutoSize sets the size.</summary>
    procedure UpdateLayout;
    /// <summary>Width that shows every primary command.</summary>
    function DesiredWidth: Single;
    /// <summary>Rect of primary command AIndex (empty when not in the bar).</summary>
    function CommandRect(const AIndex: Integer): TRectF;
    /// <summary>Rect of the More button (empty when it is hidden).</summary>
    function MoreButtonRect: TRectF;
    /// <summary>True when primary command AIndex moved into the overflow menu.</summary>
    function IsOverflowed(const AIndex: Integer): Boolean;
    /// <summary>Opens the overflow menu (and the open look).</summary>
    procedure OpenOverflow(const AKeyboard: Boolean = False);
    procedure CloseOverflow;
    function IsOverflowOpen: Boolean;
    /// <summary>For tests: pointer over / pressed command (-2 = More).</summary>
    procedure SetCommandState(const AHot, APressed: Integer; const AFocusVisual: Boolean = False);
    property Palette: TCWSFMXPalette read GetPalette;
  published
    property PrimaryCommands: TCWSFMXAppBarCommands read FPrimary write SetPrimary;
    property SecondaryCommands: TCWSFMXAppBarCommands read FSecondary write SetSecondary;
    property DefaultLabelPosition: TCWSFMXCommandLabelPosition read FLabelPosition write SetLabelPosition
      default clpBottom;
    /// <summary>Side of a wider bar the commands stand on (WinUI: right).</summary>
    property CommandAlignment: TCWSFMXCommandAlignment read FAlignment write SetAlignment default cmaRight;
    property OverflowButtonVisibility: TCWSFMXOverflowButtonVisibility read FOverflowVisibility
      write SetOverflowVisibility default obvAuto;
    /// <summary>Primary commands that do not fit go to the overflow menu.</summary>
    property IsDynamicOverflowEnabled: Boolean read FDynamicOverflow write SetDynamicOverflow default True;
    /// <summary>The bar is as wide and high as its commands (default True).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>Open look and the overflow menu.</summary>
    property IsOpen: Boolean read FIsOpen write SetIsOpen default False;
    property OnOpened: TNotifyEvent read FOnOpened write FOnOpened;
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
    property Align;
    property Anchors;
    property CanFocus default True;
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
    property TabStop;
    property Visible;
    property Width;
    property OnResize;
    property OnResized;
  end;

implementation

uses
  System.SysUtils, System.Math, FMX.Forms, FMX.Platform, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.WindowChrome,
  CWSFMX.WinUI.PopupMenu
  {$IFDEF MSWINDOWS}, Winapi.Windows, FMX.Platform.Win{$ENDIF};

const
  MoreGlyph = #$E712;          // AppBarEllipsisButton: More
  DropDownGlyph = #$E70D;      // SubItemChevron (ChevronDown), 8 px
  ChevronSize = 8;             // AppBarButtonSubItemChevronFontSize
  MoreIndex = -2;
  ReopenGuardMs = 300;

type
  TMenuItemAccess = class(TMenuItem);

/// <summary>The TShortCut of a key with modifiers (scShift, scCtrl, scAlt).</summary>
function KeyShortCut(const AKey: Word; const AShift: TShiftState): TShortCut;
begin
  Result := 0;
  if (AKey = 0) or (AKey > $FF) then
    Exit;
  Result := AKey;
  if ssShift in AShift then
    Inc(Result, scShift);
  if ssCtrl in AShift then
    Inc(Result, scCtrl);
  if ssAlt in AShift then
    Inc(Result, scAlt);
end;

function ShortCutText(const AShortCut: TShortCut): string;
var
  Service: IFMXMenuService;
begin
  Result := '';
  if (AShortCut <> 0) and TPlatformServices.Current.SupportsPlatformService(IFMXMenuService, Service) then
    Result := Service.ShortCutToText(AShortCut);
end;

{ TCWSFMXAppBarCommand }

constructor TCWSFMXAppBarCommand.Create(Collection: TCollection);
begin
  inherited;
  FEnabled := True;
  FVisible := True;
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
end;

destructor TCWSFMXAppBarCommand.Destroy;
begin
  SetDropDownMenu(nil);
  FIcon.Free;
  inherited;
end;

procedure TCWSFMXAppBarCommand.Assign(Source: TPersistent);
var
  Src: TCWSFMXAppBarCommand;
begin
  if Source is TCWSFMXAppBarCommand then
  begin
    Src := TCWSFMXAppBarCommand(Source);
    FKind := Src.FKind;
    FText := Src.FText;
    FIcon.Assign(Src.FIcon);
    FIsChecked := Src.FIsChecked;
    FEnabled := Src.FEnabled;
    FVisible := Src.FVisible;
    FHint := Src.FHint;
    FShortCut := Src.FShortCut;
    SetDropDownMenu(Src.FDropDownMenu);
    FTag := Src.FTag;
    FOnClick := Src.FOnClick;
    Changed(True);
  end
  else
    inherited;
end;

function TCWSFMXAppBarCommand.Bar: TCWSFMXCommandBar;
begin
  if (Collection <> nil) and (Collection.Owner is TCWSFMXCommandBar) then
    Result := TCWSFMXCommandBar(Collection.Owner)
  else
    Result := nil;
end;

function TCWSFMXAppBarCommand.GetDisplayName: string;
begin
  case FKind of
    cbkSeparator: Result := '(separator)';
  else
    if FText <> '' then
      Result := FText
    else
      Result := inherited GetDisplayName;
  end;
end;

procedure TCWSFMXAppBarCommand.SetKind(const Value: TCWSFMXAppBarCommandKind);
begin
  if FKind <> Value then
  begin
    FKind := Value;
    Changed(True);
  end;
end;

procedure TCWSFMXAppBarCommand.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    Changed(True);
  end;
end;

procedure TCWSFMXAppBarCommand.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXAppBarCommand.IconChanged(Sender: TObject);
begin
  Changed(False);
end;

procedure TCWSFMXAppBarCommand.SetIsChecked(const Value: Boolean);
begin
  if FIsChecked <> Value then
  begin
    FIsChecked := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXAppBarCommand.SetEnabled(const Value: Boolean);
begin
  if FEnabled <> Value then
  begin
    FEnabled := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXAppBarCommand.SetVisible(const Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Changed(True);
  end;
end;

procedure TCWSFMXAppBarCommand.SetDropDownMenu(const Value: TPopupMenu);
var
  B: TCWSFMXCommandBar;
begin
  if FDropDownMenu = Value then
    Exit;
  B := Bar;
  if (FDropDownMenu <> nil) and (B <> nil) then
    FDropDownMenu.RemoveFreeNotification(B);
  FDropDownMenu := Value;
  if (FDropDownMenu <> nil) and (B <> nil) then
    FDropDownMenu.FreeNotification(B);
  Changed(True);
end;

procedure TCWSFMXAppBarCommand.Click;
begin
  if not FEnabled or (FKind = cbkSeparator) then
    Exit;
  if FKind = cbkToggle then
    IsChecked := not FIsChecked;
  if Assigned(FOnClick) then
    FOnClick(Self);
end;

{ TCWSFMXAppBarCommands }

function TCWSFMXAppBarCommands.Add: TCWSFMXAppBarCommand;
begin
  Result := TCWSFMXAppBarCommand(inherited Add);
end;

function TCWSFMXAppBarCommands.GetItem(const AIndex: Integer): TCWSFMXAppBarCommand;
begin
  Result := TCWSFMXAppBarCommand(inherited GetItem(AIndex));
end;

procedure TCWSFMXAppBarCommands.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TCWSFMXCommandBar then
    TCWSFMXCommandBar(Owner).UpdateLayout;
end;

{ TCWSFMXCommandBar }

constructor TCWSFMXCommandBar.Create(AOwner: TComponent);
begin
  inherited;
  FPrimary := TCWSFMXAppBarCommands.Create(Self, TCWSFMXAppBarCommand);
  FSecondary := TCWSFMXAppBarCommands.Create(Self, TCWSFMXAppBarCommand);
  FDynamicOverflow := True;
  FAutoSize := True;
  FHot := -1;
  FPressed := -1;
  FFocusIndex := -1;
  CanFocus := True;
  HitTest := True;
  {$IFDEF MSWINDOWS}
  FNodes := TList<TObject>.Create;
  {$ENDIF}
end;

destructor TCWSFMXCommandBar.Destroy;
begin
  {$IFDEF MSWINDOWS}
  if FWin <> nil then
  begin
    FWin.OnClosed := nil;
    FWin.OnItemClick := nil;
    FWin.OnGetChildren := nil;
    FWin.Close;
    FWin.Free;
  end;
  FNodes.Free;
  {$ENDIF}
  FPrimary.Free;
  FSecondary.Free;
  inherited;
end;

function TCWSFMXCommandBar.GetDefaultSize: TSizeF;
begin
  Result := TSizeF.Create(WinUIAppBarMoreWidth + WinUIAppBarPaddingLeft, WinUIAppBarMinHeight);
end;

function TCWSFMXCommandBar.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXCommandBar.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXCommandBar.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCommandBar.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCommandBar.Loaded;
begin
  inherited;
  UpdateLayout;
end;

procedure TCWSFMXCommandBar.Notification(AComponent: TComponent; Operation: TOperation);
var
  I: Integer;
begin
  inherited;
  if (Operation = opRemove) and (AComponent is TPopupMenu) then
  begin
    for I := 0 to FPrimary.Count - 1 do
      if FPrimary[I].FDropDownMenu = AComponent then
        FPrimary[I].FDropDownMenu := nil;
    for I := 0 to FSecondary.Count - 1 do
      if FSecondary[I].FDropDownMenu = AComponent then
        FSecondary[I].FDropDownMenu := nil;
  end;
end;

procedure TCWSFMXCommandBar.SetPrimary(const Value: TCWSFMXAppBarCommands);
begin
  FPrimary.Assign(Value);
end;

procedure TCWSFMXCommandBar.SetSecondary(const Value: TCWSFMXAppBarCommands);
begin
  FSecondary.Assign(Value);
end;

procedure TCWSFMXCommandBar.SetLabelPosition(const Value: TCWSFMXCommandLabelPosition);
begin
  if FLabelPosition <> Value then
  begin
    FLabelPosition := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXCommandBar.SetAlignment(const Value: TCWSFMXCommandAlignment);
begin
  if FAlignment <> Value then
  begin
    FAlignment := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXCommandBar.SetOverflowVisibility(const Value: TCWSFMXOverflowButtonVisibility);
begin
  if FOverflowVisibility <> Value then
  begin
    FOverflowVisibility := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXCommandBar.SetDynamicOverflow(const Value: Boolean);
begin
  if FDynamicOverflow <> Value then
  begin
    FDynamicOverflow := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXCommandBar.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXCommandBar.SetIsOpen(const Value: Boolean);
begin
  if FIsOpen = Value then
    Exit;
  if csLoading in ComponentState then
  begin
    FIsOpen := Value;
    Exit;
  end;
  if Value then
    OpenOverflow(False)
  else
    CloseOverflow;
end;

function TCWSFMXCommandBar.BarHeight: Single;
begin
  if FLabelPosition = clpBottom then
    Result := WinUIAppBarMinHeight
  else
    Result := WinUIAppBarCompactHeight;
end;

function TCWSFMXCommandBar.CommandWidth(const ACommand: TCWSFMXAppBarCommand): Single;
begin
  if ACommand.Kind = cbkSeparator then
    Exit(WinUIAppBarSeparatorWidth);
  if (FLabelPosition = clpRight) and (ACommand.Text <> '') then
    // WinUI lays the label out on whole pixels.
    Result := WinUIAppBarIconLeft + WinUIAppBarIconSize + WinUIAppBarLabelGap +
      Ceil(MeasureWinUIText(ACommand.Text, WinUIFontFamilyForSize(WinUIAppBarLabelSize), WinUIAppBarLabelSize,
      TFontWeight.Regular)) + WinUIAppBarLabelRight
  else if FLabelPosition = clpRight then
    Result := WinUIAppBarIconLeft + WinUIAppBarIconSize + WinUIAppBarLabelRight
  else
    Result := WinUIAppBarButtonWidth;
end;

function TCWSFMXCommandBar.HasSecondary: Boolean;
var
  I: Integer;
begin
  for I := 0 to FSecondary.Count - 1 do
    if FSecondary[I].Visible and (FSecondary[I].Kind <> cbkSeparator) then
      Exit(True);
  Result := False;
end;

function TCWSFMXCommandBar.MoreVisible(const AAnyOverflow: Boolean): Boolean;
begin
  case FOverflowVisibility of
    obvVisible: Result := True;
    obvCollapsed: Result := False;
  else
    Result := HasSecondary or AAnyOverflow;
  end;
end;

function TCWSFMXCommandBar.DesiredWidth: Single;
var
  I: Integer;
begin
  Result := WinUIAppBarPaddingLeft;
  for I := 0 to FPrimary.Count - 1 do
    if FPrimary[I].Visible then
      Result := Result + CommandWidth(FPrimary[I]);
  if MoreVisible(False) then
    Result := Result + WinUIAppBarMoreWidth;
end;

procedure TCWSFMXCommandBar.UpdateLayout;
var
  I, N: Integer;
  H, Avail, Used, X, MoreW: Single;
  Widths: TArray<Single>;
  AnyOverflow: Boolean;
begin
  if FUpdating or (csLoading in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  FUpdating := True;
  try
    H := BarHeight;
    N := FPrimary.Count;
    SetLength(FRects, N);
    SetLength(FOverflowed, N);
    SetLength(Widths, N);
    for I := 0 to N - 1 do
    begin
      FOverflowed[I] := False;
      if FPrimary[I].Visible then
        Widths[I] := CommandWidth(FPrimary[I])
      else
        Widths[I] := 0;
    end;

    if FAutoSize and (Align = TAlignLayout.None) then
      SetBounds(Position.X, Position.Y, DesiredWidth, H)
    else if FAutoSize and (Align in [TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop,
      TAlignLayout.MostBottom, TAlignLayout.Horizontal]) then
      Height := H;

    // Dynamic overflow: drop commands from the end until the rest fits.
    AnyOverflow := False;
    if FDynamicOverflow then
    begin
      Used := WinUIAppBarPaddingLeft;
      for I := 0 to N - 1 do
        Used := Used + Widths[I];
      if MoreVisible(False) then
        MoreW := WinUIAppBarMoreWidth
      else
        MoreW := 0;
      if Used + MoreW > Width + 0.5 then
      begin
        MoreW := WinUIAppBarMoreWidth;
        Avail := Width - MoreW;
        I := N - 1;
        while (I >= 0) and (Used > Avail + 0.5) do
        begin
          if Widths[I] > 0 then
          begin
            Used := Used - Widths[I];
            FOverflowed[I] := True;
            AnyOverflow := True;
          end;
          Dec(I);
        end;
        // A separator left at the end of the bar goes with the commands after it.
        while (I >= 0) and ((Widths[I] = 0) or (FPrimary[I].Kind = cbkSeparator)) do
        begin
          if Widths[I] > 0 then
          begin
            Used := Used - Widths[I];
            FOverflowed[I] := True;
          end;
          Dec(I);
        end;
      end;
    end;

    // Place: commands then More; right aligned in a wider bar (WinUI).
    Used := WinUIAppBarPaddingLeft;
    for I := 0 to N - 1 do
      if not FOverflowed[I] then
        Used := Used + Widths[I];
    if MoreVisible(AnyOverflow) then
      Used := Used + WinUIAppBarMoreWidth;
    if FAlignment = cmaRight then
      X := Max(WinUIAppBarPaddingLeft, Width - Used + WinUIAppBarPaddingLeft)
    else
      X := WinUIAppBarPaddingLeft;
    for I := 0 to N - 1 do
      if (Widths[I] > 0) and not FOverflowed[I] then
      begin
        FRects[I] := TRectF.Create(X, 0, X + Widths[I], Height);
        X := X + Widths[I];
      end
      else
        FRects[I] := TRectF.Empty;
    if MoreVisible(AnyOverflow) then
      FMoreRect := TRectF.Create(X, 0, X + WinUIAppBarMoreWidth, Height)
    else
      FMoreRect := TRectF.Empty;
  finally
    FUpdating := False;
  end;
  Repaint;
end;

procedure TCWSFMXCommandBar.Resize;
begin
  inherited;
  UpdateLayout;
end;

function TCWSFMXCommandBar.CommandRect(const AIndex: Integer): TRectF;
begin
  if (AIndex >= 0) and (AIndex < Length(FRects)) then
    Result := FRects[AIndex]
  else
    Result := TRectF.Empty;
end;

function TCWSFMXCommandBar.MoreButtonRect: TRectF;
begin
  Result := FMoreRect;
end;

function TCWSFMXCommandBar.IsOverflowed(const AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex < Length(FOverflowed)) and FOverflowed[AIndex];
end;

function TCWSFMXCommandBar.HitIndex(const APoint: TPointF): Integer;
var
  I: Integer;
begin
  if not FMoreRect.IsEmpty and FMoreRect.Contains(APoint) then
    Exit(MoreIndex);
  for I := 0 to High(FRects) do
    if not FRects[I].IsEmpty and FRects[I].Contains(APoint) and (FPrimary[I].Kind <> cbkSeparator) then
      Exit(I);
  Result := -1;
end;

function TCWSFMXCommandBar.FocusableIndex(const AFrom, ADirection: Integer): Integer;
var
  Order: TList<Integer>;
  I, P: Integer;
begin
  // Tab order of the bar: the visible commands, then More.
  Order := TList<Integer>.Create;
  try
    for I := 0 to High(FRects) do
      if not FRects[I].IsEmpty and (FPrimary[I].Kind <> cbkSeparator) and FPrimary[I].Enabled then
        Order.Add(I);
    if not FMoreRect.IsEmpty then
      Order.Add(MoreIndex);
    if Order.Count = 0 then
      Exit(-1);
    P := Order.IndexOf(AFrom);
    if P < 0 then
    begin
      if ADirection < 0 then
        Exit(Order.Last);
      Exit(Order.First);
    end;
    P := EnsureRange(P + ADirection, 0, Order.Count - 1);
    Result := Order[P];
  finally
    Order.Free;
  end;
end;

{$IFDEF MSWINDOWS}

function TCWSFMXCommandBar.NodeOf(const AObject: TObject): NativeInt;
begin
  Result := FNodes.IndexOf(AObject);
  if Result < 0 then
    Result := FNodes.Add(AObject);
end;

function TCWSFMXCommandBar.MenuFlyoutItem(const AItem: TMenuItem): TCWSFMXFlyoutItem;
var
  I: Integer;
begin
  if AItem.IsSeparator then
    Exit(TCWSFMXFlyoutItem.Separator);
  Result := TCWSFMXFlyoutItem.Command(AItem.Text, NodeOf(AItem));
  Result.Enabled := AItem.Enabled;
  Result.Checked := AItem.IsChecked;
  Result.Radio := AItem.RadioItem;
  Result.ShortcutText := ShortCutText(AItem.ShortCut);
  for I := 0 to AItem.ItemsCount - 1 do
    if AItem.Items[I].Visible then
    begin
      Result.HasChildren := True;
      Break;
    end;
  if AItem is TCWSFMXMenuItem then
    Result.SetIcon(TCWSFMXMenuItem(AItem).Icon);
end;

function TCWSFMXCommandBar.MenuItems(const AParent: TMenuItem): TCWSFMXFlyoutItems;
var
  I: Integer;
  Item: TCWSFMXFlyoutItem;
begin
  Result := nil;
  for I := 0 to AParent.ItemsCount - 1 do
    if AParent.Items[I].Visible then
    begin
      Item := MenuFlyoutItem(AParent.Items[I]);
      if Item.IsSeparator and ((Length(Result) = 0) or Result[High(Result)].IsSeparator) then
        Continue;
      Result := Result + [Item];
    end;
  if (Length(Result) > 0) and Result[High(Result)].IsSeparator then
    SetLength(Result, Length(Result) - 1);
end;

function TCWSFMXCommandBar.CommandItem(const ACommand: TCWSFMXAppBarCommand): TCWSFMXFlyoutItem;
var
  I: Integer;
begin
  if ACommand.Kind = cbkSeparator then
    Exit(TCWSFMXFlyoutItem.Separator);
  Result := TCWSFMXFlyoutItem.Command(ACommand.Text, NodeOf(ACommand));
  Result.Enabled := ACommand.Enabled;
  Result.Checked := (ACommand.Kind = cbkToggle) and ACommand.IsChecked;
  Result.ShortcutText := ShortCutText(ACommand.ShortCut);
  if ACommand.DropDownMenu <> nil then
    for I := 0 to ACommand.DropDownMenu.ItemsCount - 1 do
      if ACommand.DropDownMenu.Items[I].Visible then
      begin
        Result.HasChildren := True;
        Break;
      end;
  Result.SetIcon(ACommand.Icon);
end;

procedure TCWSFMXCommandBar.WinChildren(const ATag: NativeInt; out AItems: TCWSFMXFlyoutItems);
var
  Obj: TObject;
  Menu: TPopupMenu;
  I: Integer;
  Item: TCWSFMXFlyoutItem;
begin
  AItems := nil;
  if (ATag < 0) or (ATag >= FNodes.Count) then
    Exit;
  Obj := FNodes[ATag];
  if Obj is TMenuItem then
    AItems := MenuItems(TMenuItem(Obj))
  else if (Obj is TCWSFMXAppBarCommand) and (TCWSFMXAppBarCommand(Obj).DropDownMenu <> nil) then
  begin
    Menu := TCWSFMXAppBarCommand(Obj).DropDownMenu;
    for I := 0 to Menu.ItemsCount - 1 do
      if Menu.Items[I].Visible then
      begin
        Item := MenuFlyoutItem(Menu.Items[I]);
        if Item.IsSeparator and ((Length(AItems) = 0) or AItems[High(AItems)].IsSeparator) then
          Continue;
        AItems := AItems + [Item];
      end;
    if (Length(AItems) > 0) and AItems[High(AItems)].IsSeparator then
      SetLength(AItems, Length(AItems) - 1);
  end;
end;

procedure TCWSFMXCommandBar.WinClick(const ATag: NativeInt);
var
  Obj: TObject;
begin
  if (ATag < 0) or (ATag >= FNodes.Count) then
    Exit;
  Obj := FNodes[ATag];
  if Obj is TCWSFMXAppBarCommand then
    TCWSFMXAppBarCommand(Obj).Click
  else if (Obj is TMenuItem) and TMenuItem(Obj).Enabled then
    TMenuItemAccess(Obj).Click;
end;

procedure TCWSFMXCommandBar.WinClosed(Sender: TObject);
begin
  FClosedTick := TThread.GetTickCount;
  if FIsOpen then
  begin
    FIsOpen := False;
    Repaint;
    if Assigned(FOnClosed) then
      FOnClosed(Self);
  end;
end;

{$ENDIF}

procedure TCWSFMXCommandBar.OpenOverflow(const AKeyboard: Boolean);
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Items: TCWSFMXFlyoutItems;
  I: Integer;
  P, Client: TPointF;
  Pt: TPoint;
  Scale: Single;
  Options: TCWSFMXFlyoutOptions;
  Style: TCWSFMXMenuStyle;
  AnyPrimary: Boolean;

  procedure AddItem(const AItem: TCWSFMXFlyoutItem);
  begin
    if AItem.IsSeparator and ((Length(Items) = 0) or Items[High(Items)].IsSeparator) then
      Exit;
    Items := Items + [AItem];
  end;
{$ENDIF}
begin
  if csDesigning in ComponentState then
  begin
    FIsOpen := True;
    Repaint;
    Exit;
  end;
  {$IFDEF MSWINDOWS}
  FNodes.Clear;
  Items := nil;
  // The primary commands that did not fit come first (WinUI), then a line.
  AnyPrimary := False;
  for I := 0 to FPrimary.Count - 1 do
    if IsOverflowed(I) and FPrimary[I].Visible then
    begin
      AddItem(CommandItem(FPrimary[I]));
      AnyPrimary := True;
    end;
  if AnyPrimary and HasSecondary then
    AddItem(TCWSFMXFlyoutItem.Separator);
  for I := 0 to FSecondary.Count - 1 do
    if FSecondary[I].Visible then
      AddItem(CommandItem(FSecondary[I]));
  if (Length(Items) > 0) and Items[High(Items)].IsSeparator then
    SetLength(Items, Length(Items) - 1);

  FIsOpen := True;
  Repaint;
  if Assigned(FOnOpened) then
    FOnOpened(Self);
  if Length(Items) = 0 then
    Exit;

  if not (Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(Root);
  if Form.Handle = nil then
    Exit;
  Scale := Form.Handle.Scale;
  // Under the bar, right aligned with it (the open border is part of the bar).
  P := LocalToAbsolute(TPointF.Create(Width, Height));
  Client := P;
  Pt := TPoint.Create(Round(Client.X * Scale), Round(Client.Y * Scale));
  Winapi.Windows.ClientToScreen(FormToHWND(Form), Pt);

  Style := TCWSFMXMenuStyle.FromPalette(Palette);
  Style.FontFamily := WinUITextFontFamily;
  Style.FontSize := WinUIControlFontSize;
  Style.ShortcutFontSize := WinUITypeCaptionSize;
  Style.ItemHeight := 28;
  Options := TCWSFMXFlyoutOptions.Default;
  Options.MinWidth := WinUIAppBarOverflowMinWidth;
  Options.AlignRight := True;
  if FWin = nil then
    FWin := TCWSFMXFlyoutMenuWin.Create;
  FWin.OnClosed := WinClosed;
  FWin.OnItemClick := WinClick;
  FWin.OnGetChildren := WinChildren;
  FWin.Popup(FormToHWND(Form), nil, Items, Style, Options, Pt, AKeyboard);
  if not FWin.Visible then
    WinClosed(nil);
  {$ELSE}
  FIsOpen := True;
  Repaint;
  {$ENDIF}
end;

procedure TCWSFMXCommandBar.CloseOverflow;
begin
  {$IFDEF MSWINDOWS}
  if (FWin <> nil) and FWin.Visible then
  begin
    FWin.Close;
    Exit; // WinClosed resets IsOpen
  end;
  {$ENDIF}
  if FIsOpen then
  begin
    FIsOpen := False;
    Repaint;
    if Assigned(FOnClosed) then
      FOnClosed(Self);
  end;
end;

function TCWSFMXCommandBar.IsOverflowOpen: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FWin <> nil) and FWin.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXCommandBar.ClickIndex(const AIndex: Integer; const AKeyboard: Boolean);
var
  Cmd: TCWSFMXAppBarCommand;
  P: TPointF;
  R: TRectF;
begin
  if not AbsoluteEnabled or (csDesigning in ComponentState) then
    Exit;
  if AIndex = MoreIndex then
  begin
    if FIsOpen then
      CloseOverflow
    else
      OpenOverflow(AKeyboard);
    Exit;
  end;
  if (AIndex < 0) or (AIndex >= FPrimary.Count) then
    Exit;
  Cmd := FPrimary[AIndex];
  if not Cmd.Enabled then
    Exit;
  if Cmd.DropDownMenu <> nil then
  begin
    R := FRects[AIndex];
    if Cmd.DropDownMenu is TCWSFMXPopupMenu then
    begin
      P := LocalToScreen(TPointF.Create(R.Left, R.Bottom));
      TCWSFMXPopupMenu(Cmd.DropDownMenu).PopupComponent := Self;
      TCWSFMXPopupMenu(Cmd.DropDownMenu).Popup(P.X, P.Y);
    end
    else
    begin
      P := LocalToScreen(TPointF.Create(R.Left, R.Bottom));
      Cmd.DropDownMenu.Popup(P.X, P.Y);
    end;
    Exit;
  end;
  Cmd.Click;
end;

procedure TCWSFMXCommandBar.SetCommandState(const AHot, APressed: Integer; const AFocusVisual: Boolean);
begin
  FHot := AHot;
  FPressed := APressed;
  FFocusVisual := AFocusVisual;
  if AFocusVisual then
    FFocusIndex := AHot;
  Repaint;
end;

procedure TCWSFMXCommandBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Index: Integer;
begin
  FPointerFocus := True;
  FFocusVisual := False;
  try
    inherited;
  finally
    FPointerFocus := False;
  end;
  if Button <> TMouseButton.mbLeft then
    Exit;
  Index := HitIndex(TPointF.Create(X, Y));
  FPressed := Index;
  if Index <> -1 then
    FFocusIndex := Index;
  Repaint;
end;

procedure TCWSFMXCommandBar.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Index: Integer;
begin
  inherited;
  Index := HitIndex(TPointF.Create(X, Y));
  if Index <> FHot then
  begin
    FHot := Index;
    if (Index >= 0) and (FPrimary[Index].Hint <> '') then
      Hint := FPrimary[Index].Hint;
    Repaint;
  end;
end;

procedure TCWSFMXCommandBar.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  Index, Was: Integer;
begin
  inherited;
  Was := FPressed;
  FPressed := -1;
  Repaint;
  if Button <> TMouseButton.mbLeft then
    Exit;
  Index := HitIndex(TPointF.Create(X, Y));
  if (Index = -1) or (Index <> Was) then
    Exit;
  // The press that closed the overflow menu (a press outside it) must not open it again.
  if (Index = MoreIndex) and not FIsOpen and (TThread.GetTickCount - FClosedTick < ReopenGuardMs) then
    Exit;
  ClickIndex(Index, False);
end;

procedure TCWSFMXCommandBar.DoMouseLeave;
begin
  inherited;
  if FHot <> -1 then
  begin
    FHot := -1;
    Repaint;
  end;
end;

procedure TCWSFMXCommandBar.DoEnter;
begin
  inherited;
  FFocusVisual := not FPointerFocus and LastInputWasKeyboard;
  if FFocusIndex = -1 then
    FFocusIndex := FocusableIndex(-1, 1);
  Repaint;
end;

procedure TCWSFMXCommandBar.DoExit;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXCommandBar.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Next: Integer;
begin
  if Shift * [ssAlt, ssCtrl] = [] then
    case Key of
      vkLeft, vkRight, vkHome, vkEnd:
        begin
          case Key of
            vkLeft: Next := FocusableIndex(FFocusIndex, -1);
            vkRight: Next := FocusableIndex(FFocusIndex, 1);
            vkHome: Next := FocusableIndex(-1, 1);
          else
            Next := FocusableIndex(-1, -1);
          end;
          if Next <> -1 then
            FFocusIndex := Next;
          FFocusVisual := True;
          Key := 0;
          Repaint;
          Exit;
        end;
      vkReturn, vkSpace:
        begin
          FFocusVisual := True;
          Key := 0;
          KeyChar := #0;
          ClickIndex(FFocusIndex, True);
          Exit;
        end;
    end;
  if (KeyChar = ' ') and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    KeyChar := #0;
    ClickIndex(FFocusIndex, True);
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXCommandBar.DialogKey(var Key: Word; Shift: TShiftState);
var
  SC: TShortCut;

  function Run(const ACommands: TCWSFMXAppBarCommands): Boolean;
  var
    I: Integer;
  begin
    for I := 0 to ACommands.Count - 1 do
      if (ACommands[I].ShortCut = SC) and ACommands[I].Visible and ACommands[I].Enabled then
      begin
        ACommands[I].Click;
        Exit(True);
      end;
    Result := False;
  end;

begin
  if AbsoluteEnabled and ParentedVisible and (Key <> 0) then
  begin
    SC := KeyShortCut(Key, Shift);
    if (SC <> 0) and (Run(FPrimary) or Run(FSecondary)) then
    begin
      Key := 0;
      Exit;
    end;
  end;
  inherited;
end;

procedure TCWSFMXCommandBar.PaintFocus(const ACanvas: TCanvas; const AInner: TRectF; const APal: TCWSFMXPalette);
var
  R: TRectF;
begin
  // System focus visual around the inner border (IsTemplateFocusTarget), 3 px out.
  R := AInner;
  R.Inflate(WinUIAppBarFocusMargin, WinUIAppBarFocusMargin);
  DrawRoundRectBorder(ACanvas, R, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius + WinUIAppBarFocusMargin),
    TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
    WinUIFocusStrokeOuterThickness), TAlphaColors.Null, APal.FocusStrokeOuter, AbsoluteOpacity);
  R.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
  DrawRoundRectBorder(ACanvas, R, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius + 1),
    TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
    WinUIFocusStrokeInnerThickness), TAlphaColors.Null, APal.FocusStrokeInner, AbsoluteOpacity);
end;

procedure TCWSFMXCommandBar.PaintCommand(const ACanvas: TCanvas; const AIndex: Integer;
  const ACommand: TCWSFMXAppBarCommand; const ARect: TRectF; const APal: TCWSFMXPalette);
var
  Inner, IconR, TextR, ChevR: TRectF;
  Back, Fore: TAlphaColor;
  Enabled, Hot, Down, Checked: Boolean;
  X: Single;
  Family: string;
begin
  if ACommand.Kind = cbkSeparator then
  begin
    // AppBarSeparator: 1 px DividerStrokeColorDefault, margin 2,8,2,8.
    X := ARect.Left + 2;
    FillRoundRect(ACanvas, TRectF.Create(X, ARect.Top + WinUIAppBarSeparatorMarginY, X + 1,
      ARect.Bottom - WinUIAppBarSeparatorMarginY), 0, APal.DividerStrokeDefault, AbsoluteOpacity);
    Exit;
  end;
  Enabled := ACommand.Enabled and AbsoluteEnabled;
  Hot := Enabled and (FHot = AIndex);
  Down := Enabled and (FPressed = AIndex) and (FHot = AIndex);
  Checked := (ACommand.Kind = cbkToggle) and ACommand.IsChecked;

  if Checked then
  begin
    if not Enabled then
      Back := APal.AccentFillDisabled
    else if Down then
      Back := APal.AccentFillTertiary
    else if Hot then
      Back := APal.AccentFillSecondary
    else
      Back := APal.AccentFillDefault;
    if not Enabled then
      Fore := APal.TextOnAccentFillDisabled
    else if Down then
      Fore := APal.TextOnAccentFillSecondary
    else
      Fore := APal.TextOnAccentFillPrimary;
  end
  else
  begin
    if not Enabled then
      Back := TAlphaColors.Null
    else if Down then
      Back := APal.SubtleFillTertiary
    else if Hot then
      Back := APal.SubtleFillSecondary
    else
      Back := TAlphaColors.Null;
    if not Enabled then
      Fore := APal.TextFillDisabled
    else if Down then
      Fore := APal.TextFillSecondary
    else
      Fore := APal.TextFillPrimary;
  end;

  Inner := ARect;
  Inner.Inflate(-WinUIAppBarInnerX, -WinUIAppBarInnerY);
  if TAlphaColorRec(Back).A > 0 then
    FillRoundRect(ACanvas, Inner, WinUIControlCornerRadius, Back, AbsoluteOpacity);

  Family := WinUIFontFamilyForSize(WinUIAppBarLabelSize);
  case FLabelPosition of
    clpRight:
      begin
        IconR := TRectF.Create(ARect.Left + WinUIAppBarIconLeft, ARect.Top + WinUIAppBarIconTop, 0, 0);
        IconR.Width := WinUIAppBarIconSize;
        IconR.Height := WinUIAppBarIconSize;
        if ACommand.Text <> '' then
        begin
          TextR := TRectF.Create(IconR.Right + WinUIAppBarLabelGap, IconR.Top, ARect.Right - WinUIAppBarLabelRight,
            IconR.Bottom);
          DrawWinUIText(ACanvas, TextR, ACommand.Text, Family, WinUIAppBarLabelSize, TFontWeight.Regular, Fore,
            AbsoluteOpacity, TTextAlign.Leading, TTextAlign.Center);
        end;
        ChevR := TRectF.Create(ARect.Right - WinUIAppBarLabelRight, ARect.Top + 20, ARect.Right - 4, ARect.Top + 28);
      end;
    clpBottom:
      begin
        IconR := TRectF.Create(0, 0, WinUIAppBarIconSize, WinUIAppBarIconSize);
        IconR.Offset(ARect.Left + (ARect.Width - WinUIAppBarIconSize) / 2, ARect.Top + WinUIAppBarIconTop);
        // TextLabel: row 2, margin 2,0,2,8, centered, 12 px (16 px line).
        TextR := TRectF.Create(ARect.Left + 2, IconR.Bottom + WinUIAppBarLabelBottomTop, ARect.Right - 2,
          IconR.Bottom + WinUIAppBarLabelBottomTop + 16);
        DrawWinUIText(ACanvas, TextR, ACommand.Text, Family, WinUIAppBarLabelSize, TFontWeight.Regular, Fore,
          AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
        ChevR := TRectF.Create(IconR.Right + 3, ARect.Top + 20, IconR.Right + 11, ARect.Top + 28);
      end;
  else
    IconR := TRectF.Create(0, 0, WinUIAppBarIconSize, WinUIAppBarIconSize);
    IconR.Offset(ARect.Left + (ARect.Width - WinUIAppBarIconSize) / 2, ARect.Top + WinUIAppBarIconTop);
    ChevR := TRectF.Create(IconR.Right + 3, ARect.Top + 20, IconR.Right + 11, ARect.Top + 28);
  end;
  if not ACommand.Icon.IsEmpty then
    // The accent layer takes the text color on the accent fill of a checked
    // toggle and when disabled.
    ACommand.Icon.PaintTwoTone(ACanvas, IconR, Fore, IconAccentColor(APal, Fore, Checked or not Enabled),
      AbsoluteOpacity, WinUIAppBarIconSize);
  if ACommand.DropDownMenu <> nil then
    DrawIconGlyph(ACanvas, ChevR, DropDownGlyph, '', ChevronSize, Fore, AbsoluteOpacity);
  if IsFocused and FFocusVisual and (FFocusIndex = AIndex) then
    PaintFocus(ACanvas, Inner, APal);
end;

procedure TCWSFMXCommandBar.PaintMore(const ACanvas: TCanvas; const APal: TCWSFMXPalette);
var
  Inner: TRectF;
  Back, Fore: TAlphaColor;
  Hot, Down: Boolean;
begin
  if FMoreRect.IsEmpty then
    Exit;
  Hot := AbsoluteEnabled and (FHot = MoreIndex);
  Down := Hot and (FPressed = MoreIndex);
  if not AbsoluteEnabled then
  begin
    Back := TAlphaColors.Null;
    Fore := APal.TextFillDisabled;
  end
  else if Down then
  begin
    Back := APal.SubtleFillTertiary;
    Fore := APal.TextFillSecondary;
  end
  else if Hot then
  begin
    Back := APal.SubtleFillSecondary;
    Fore := APal.TextFillPrimary;
  end
  else
  begin
    Back := TAlphaColors.Null;
    Fore := APal.TextFillPrimary;
  end;
  Inner := TRectF.Create(FMoreRect.Left + WinUIAppBarInnerX, FMoreRect.Top + WinUIAppBarInnerY,
    FMoreRect.Right - WinUIAppBarMoreInnerRight, FMoreRect.Bottom - WinUIAppBarInnerY);
  if TAlphaColorRec(Back).A > 0 then
    FillRoundRect(ACanvas, Inner, WinUIControlCornerRadius, Back, AbsoluteOpacity);
  // The ellipsis sits in the compact row (48 px) also on a 64 px bar.
  DrawIconGlyph(ACanvas, TRectF.Create(FMoreRect.Left, FMoreRect.Top, FMoreRect.Right,
    FMoreRect.Top + WinUIAppBarCompactHeight), MoreGlyph, '', WinUIAppBarIconSize, Fore, AbsoluteOpacity);
  if IsFocused and FFocusVisual and (FFocusIndex = MoreIndex) then
    PaintFocus(ACanvas, Inner, APal);
end;

function TCWSFMXCommandBar.DoGetUpdateRect: TRectF;
begin
  // The focus visual of the last command reaches past the edge of an auto
  // sized bar. FMX widens the rect only while the control is focused, so on
  // exit that part of the ring would stay on the screen.
  Result := inherited DoGetUpdateRect;
  Result.Inflate(WinUIAppBarFocusMargin, WinUIAppBarFocusMargin);
end;

procedure TCWSFMXCommandBar.Paint;
var
  Pal: TCWSFMXPalette;
  I: Integer;
begin
  Pal := Palette;
  if FIsOpen then
    // Open: CommandBarBackgroundOpen with the 1 px CommandBarBorderBrushOpen.
    DrawRoundRectBorder(Canvas, LocalRect, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius),
      TRectF.Create(1, 1, 1, 1), Pal.AcrylicBackgroundFillDefaultFallback, Pal.CardStrokeDefaultSolid,
      AbsoluteOpacity)
  else if (csDesigning in ComponentState) and (FPrimary.Count = 0) and (FSecondary.Count = 0) then
    DrawWinUIText(Canvas, LocalRect, '(Commands)', WinUITextFontFamily, WinUIControlFontSize, TFontWeight.Regular,
      Pal.TextFillTertiary, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
  for I := 0 to FPrimary.Count - 1 do
    if (I < Length(FRects)) and not FRects[I].IsEmpty then
      PaintCommand(Canvas, I, FPrimary[I], FRects[I], Pal);
  PaintMore(Canvas, Pal);
end;


end.
