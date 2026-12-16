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

unit CWSFMX.WinUI.PopupMenu;

{ TCWSFMXPopupMenu - the WinUI 3 flyout menu for FMX (no styles, no Skia).

  A TPopupMenu of FMX whose menu opens as a WinUI flyout: the colors follow the
  theme of the form, and everything else of a TPopupMenu works as usual - the
  items (text, shortcut, check mark, radio group, image, submenus, Enabled,
  Visible, OnClick), the PopupMenu property of a control, Popup(X, Y), OnPopup,
  Images and ImageIndex.

  MenuMode chooses the shape:

  - pmmList: the MenuFlyout, a list of commands with cascading submenus.
  - pmmCommandBar: the CommandBarFlyout of WinUI. The items before the first
    separator are the primary commands, shown as a bar of icons with a caption
    underneath; the rest are the secondary commands, a list that the "..." button
    of the bar expands. PrimaryCount replaces the separator by a count.

  The icon of an item is the Icon of a TCWSFMXMenuItem (a TMenuItem with a
  vector icon: a character of an icon font, Segoe Fluent Icons by default, or
  a path imported from SVG; the "..." button of Icon in the designer picks
  it), else its Bitmap, else Images and ImageIndex. The icon of a primary
  command is that icon. The Items Editor of the IDE adds TCWSFMXMenuItem items.
  A two-tone icon (Icon.AccentGlyph / Icon.AccentPath) shows its accent layer
  in the accent color of the theme (TCWSFMXMenuStyle.IconAccent), on the bar
  and in the list alike; a disabled item draws it in the disabled text color.

  The flyout is a native window (Windows only); on other platforms Popup falls
  back to the TPopupMenu of FMX. }

interface

uses
  System.Types, System.Classes, System.UITypes, System.SysUtils, System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Menus, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.Icon
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.FlyoutMenu.Win{$ENDIF};

type
  /// <summary>A menu item with a vector icon: Icon is a character of an icon
  /// font (Segoe Fluent Icons unless Icon.FontFamily names another one) or a
  /// path imported from SVG; it wins over Bitmap and ImageIndex.</summary>
  TCWSFMXMenuItem = class(TMenuItem)
  private
    FIcon: TCWSFMXIcon;
    procedure SetIcon(const Value: TCWSFMXIcon);
    function GetGlyph: string;
    procedure SetGlyph(const Value: string);
    function GetGlyphFontFamily: string;
    procedure SetGlyphFontFamily(const Value: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    /// <summary>Icon of the item in the flyout, drawn in the text color (its
    /// accent layer in the accent color).</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Icon.Glyph; kept for forms and code written before Icon.</summary>
    property Glyph: string read GetGlyph write SetGlyph stored False;
    /// <summary>Icon.FontFamily; kept for forms and code written before Icon.</summary>
    property GlyphFontFamily: string read GetGlyphFontFamily write SetGlyphFontFamily stored False;
  end;

type
  TCWSFMXPopupMenuMode = (pmmList, pmmCommandBar);

  /// <summary>Left (-1) or Right (+1) at the edge of the menu.</summary>
  TCWSFMXMenuNavigateEvent = procedure(Sender: TObject; const ADirection: Integer) of object;

  TCWSFMXPopupMenu = class(TPopupMenu)
  private
    FMenuMode: TCWSFMXPopupMenuMode;
    FPrimaryCount: Integer;
    FCollapsedLabels: Boolean;
    FMaxVisibleItems: Integer;
    FShadowEnabled: Boolean;
    FAcrylicEnabled: Boolean;
    FBackgroundColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FDisabledTextColor: TAlphaColor;
    FShortcutColor: TAlphaColor;
    FHoverColor: TAlphaColor;
    FPressedColor: TAlphaColor;
    FSeparatorColor: TAlphaColor;
    FCornerRadius: Single;
    FItemHeight: Single;
    FFontFamily: string;
    FFontSize: Single;
    FOnClosed: TNotifyEvent;
    FOnNavigateOut: TCWSFMXMenuNavigateEvent;
    { PopupItem: the item whose children Popup shows instead of Items. }
    FSubmenu: TMenuItem;
    FKeyboard: Boolean;
    FTopmost: Boolean;
    {$IFDEF MSWINDOWS}
    FWin: TCWSFMXFlyoutMenuWin;
    FNodes: TList<TMenuItem>;
    procedure WinNavigateOut(const ADirection: Integer);
    procedure WinClosed(Sender: TObject);
    procedure WinClick(const ATag: NativeInt);
    procedure WinChildren(const ATag: NativeInt; out AItems: TCWSFMXFlyoutItems);
    function NodeOf(const AItem: TMenuItem): NativeInt;
    function MakeItem(const AItem: TMenuItem; const AScale: Single): TCWSFMXFlyoutItem;
    function MakeItems(const AParent: TMenuItem; const AFrom, ATo: Integer;
      const AScale: Single): TCWSFMXFlyoutItems;
    function BuildStyle: TCWSFMXMenuStyle;
    function OwnerForm: TCommonCustomForm;
    function PrimaryEnd(const AItems: TArray<TMenuItem>): Integer;
    {$ENDIF}
    procedure SetMenuMode(const Value: TCWSFMXPopupMenuMode);
    function IsCornerRadiusStored: Boolean;
    function IsItemHeightStored: Boolean;
    function IsFontSizeStored: Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Opens the menu with its top left corner at (X, Y) in screen
    /// coordinates, like the Popup of a TPopupMenu.</summary>
    procedure Popup(X, Y: Single); override;
    /// <summary>Opens the menu under AControl, left aligned with it (the
    /// placement of the flyout of a button).</summary>
    procedure PopupUnder(const AControl: TControl);
    /// <summary>Opens the children of AItem (an item of this menu) as a list
    /// flyout with its top left corner at (X, Y) in screen coordinates: the
    /// menu of a menu bar title. AKeyboard shows the access keys.</summary>
    procedure PopupItem(const AItem: TMenuItem; X, Y: Single; const AKeyboard: Boolean = False);
    /// <summary>Closes the menu without choosing a command.</summary>
    procedure Close;
    function IsOpen: Boolean;
    /// <summary>The flyout (with its submenus) opens topmost, over the topmost
    /// windows of the system. Off by default: a flyout of a form must not
    /// float over other applications. TCWSFMXTrayIcon turns it on while it
    /// opens its menu, so the menu shows over the task bar and the overflow
    /// flyout of the hidden icons. Read when the menu opens.</summary>
    property Topmost: Boolean read FTopmost write FTopmost;
    /// <summary>Left on the menu, or Right on an item without a submenu (a
    /// menu bar moves to the next title). Unassigned, the keys stay in the menu.</summary>
    property OnNavigateOut: TCWSFMXMenuNavigateEvent read FOnNavigateOut write FOnNavigateOut;
  published
    /// <summary>List (MenuFlyout) or bar of commands over a list (CommandBarFlyout).</summary>
    property MenuMode: TCWSFMXPopupMenuMode read FMenuMode write SetMenuMode default pmmList;
    /// <summary>In the command bar mode: how many of the first items are the
    /// primary commands; -1 splits the items at the first separator. Separators
    /// among the primary commands are lines between the icons, so to have them
    /// set PrimaryCount.</summary>
    property PrimaryCount: Integer read FPrimaryCount write FPrimaryCount default -1;
    /// <summary>In the command bar mode: the primary commands show no caption.</summary>
    property CollapsedLabels: Boolean read FCollapsedLabels write FCollapsedLabels default False;
    /// <summary>The list scrolls above that many items; 0 = as many as the screen takes.</summary>
    property MaxVisibleItems: Integer read FMaxVisibleItems write FMaxVisibleItems default 0;
    property ShadowEnabled: Boolean read FShadowEnabled write FShadowEnabled default True;
    /// <summary>Acrylic backdrop, like the WinUI 3 MenuFlyout. Needs Windows 11
    /// with transparency effects on; the menu is solid BackgroundColor otherwise.</summary>
    property AcrylicEnabled: Boolean read FAcrylicEnabled write FAcrylicEnabled default True;
    { Colors: Null takes the color of the theme of the form. }
    property BackgroundColor: TAlphaColor read FBackgroundColor write FBackgroundColor
      default TAlphaColors.Null;
    property BorderColor: TAlphaColor read FBorderColor write FBorderColor default TAlphaColors.Null;
    property TextColor: TAlphaColor read FTextColor write FTextColor default TAlphaColors.Null;
    property DisabledTextColor: TAlphaColor read FDisabledTextColor write FDisabledTextColor
      default TAlphaColors.Null;
    property ShortcutColor: TAlphaColor read FShortcutColor write FShortcutColor
      default TAlphaColors.Null;
    /// <summary>Background of the item under the pointer.</summary>
    property HoverColor: TAlphaColor read FHoverColor write FHoverColor default TAlphaColors.Null;
    /// <summary>Background of the item while the button is down.</summary>
    property PressedColor: TAlphaColor read FPressedColor write FPressedColor default TAlphaColors.Null;
    property SeparatorColor: TAlphaColor read FSeparatorColor write FSeparatorColor
      default TAlphaColors.Null;
    /// <summary>Corner radius of the flyout; negative takes the one of WinUI (8).</summary>
    property CornerRadius: Single read FCornerRadius write FCornerRadius stored IsCornerRadiusStored nodefault;
    /// <summary>Height of an item; 0 takes the one of WinUI (28).</summary>
    property ItemHeight: Single read FItemHeight write FItemHeight stored IsItemHeightStored;
    /// <summary>Font of the items; empty takes the font of WinUI.</summary>
    property FontFamily: string read FFontFamily write FFontFamily;
    /// <summary>Size of the font of the items; 0 takes the one of WinUI (14).</summary>
    property FontSize: Single read FFontSize write FFontSize stored IsFontSizeStored;
    /// <summary>The flyout was closed, with or without a chosen command.</summary>
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
  end;

implementation

uses
  System.Math, System.Character, FMX.Platform, FMX.ImgList, CWSFMX.WinUI.Graphics
  {$IFDEF MSWINDOWS}, Winapi.Windows, FMX.Platform.Win{$ENDIF};

type
  TMenuItemAccess = class(TMenuItem);

{ TCWSFMXMenuItem }

constructor TCWSFMXMenuItem.Create(AOwner: TComponent);
begin
  inherited;
  FIcon := TCWSFMXIcon.Create(Self);
end;

destructor TCWSFMXMenuItem.Destroy;
begin
  FIcon.Free;
  inherited;
end;

procedure TCWSFMXMenuItem.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

function TCWSFMXMenuItem.GetGlyph: string;
begin
  Result := FIcon.Glyph;
end;

procedure TCWSFMXMenuItem.SetGlyph(const Value: string);
begin
  // One character (code point): the icon column of the flyout fits one glyph.
  FIcon.Glyph := FirstCodePoint(Value);
end;

function TCWSFMXMenuItem.GetGlyphFontFamily: string;
begin
  Result := FIcon.FontFamily;
end;

procedure TCWSFMXMenuItem.SetGlyphFontFamily(const Value: string);
begin
  FIcon.FontFamily := Value;
end;

{ TCWSFMXPopupMenu }

constructor TCWSFMXPopupMenu.Create(AOwner: TComponent);
begin
  inherited;
  FPrimaryCount := -1;
  FShadowEnabled := True;
  FAcrylicEnabled := True;
  FCornerRadius := -1;
  {$IFDEF MSWINDOWS}
  FNodes := TList<TMenuItem>.Create;
  {$ENDIF}
end;

destructor TCWSFMXPopupMenu.Destroy;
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
  inherited;
end;

procedure TCWSFMXPopupMenu.SetMenuMode(const Value: TCWSFMXPopupMenuMode);
begin
  FMenuMode := Value;
end;

function TCWSFMXPopupMenu.IsCornerRadiusStored: Boolean;
begin
  Result := FCornerRadius >= 0;
end;

function TCWSFMXPopupMenu.IsItemHeightStored: Boolean;
begin
  Result := FItemHeight <> 0;
end;

function TCWSFMXPopupMenu.IsFontSizeStored: Boolean;
begin
  Result := FFontSize <> 0;
end;

function TCWSFMXPopupMenu.IsOpen: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FWin <> nil) and FWin.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXPopupMenu.Close;
begin
  {$IFDEF MSWINDOWS}
  if FWin <> nil then
    FWin.Close;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}

function TCWSFMXPopupMenu.OwnerForm: TCommonCustomForm;
begin
  Result := nil;
  if (PopupComponent is TFmxObject) and (TFmxObject(PopupComponent).Root is TCommonCustomForm) then
    Result := TCommonCustomForm(TFmxObject(PopupComponent).Root)
  else if Root is TCommonCustomForm then
    Result := TCommonCustomForm(Root);
  if (Result = nil) or (Result.Handle = nil) then
    Result := Screen.ActiveForm;
  if (Result = nil) or (Result.Handle = nil) then
    Result := Application.MainForm;
end;

function TCWSFMXPopupMenu.BuildStyle: TCWSFMXMenuStyle;
var
  Pal: TCWSFMXPalette;
begin
  Pal := FindPalette(Self);
  Result := TCWSFMXMenuStyle.FromPalette(Pal);
  // MenuFlyout look of WinUI controls: 14 px Segoe UI Variable Text.
  Result.FontFamily := WinUITextFontFamily;
  Result.FontSize := WinUIControlFontSize;
  Result.ShortcutFontSize := WinUITypeCaptionSize;
  Result.ItemHeight := 28;
  if FFontFamily <> '' then
    Result.FontFamily := FFontFamily;
  if FFontSize > 0 then
  begin
    Result.FontSize := FFontSize;
    Result.ShortcutFontSize := Min(FFontSize, WinUITypeCaptionSize);
  end;
  if FItemHeight > 0 then
    Result.ItemHeight := FItemHeight;
  if FCornerRadius >= 0 then
    Result.CornerRadius := FCornerRadius;
  Result.Shadow := FShadowEnabled;
  Result.Acrylic := FAcrylicEnabled;
  if TAlphaColorRec(FBackgroundColor).A > 0 then
    Result.Background := FBackgroundColor;
  if TAlphaColorRec(FBorderColor).A > 0 then
    Result.Border := FBorderColor;
  if TAlphaColorRec(FTextColor).A > 0 then
    Result.Text := FTextColor;
  if TAlphaColorRec(FDisabledTextColor).A > 0 then
    Result.DisabledText := FDisabledTextColor;
  if TAlphaColorRec(FShortcutColor).A > 0 then
    Result.ShortcutText := FShortcutColor;
  if TAlphaColorRec(FHoverColor).A > 0 then
    Result.HoverBackground := FHoverColor;
  if TAlphaColorRec(FPressedColor).A > 0 then
    Result.PressedBackground := FPressedColor;
  if TAlphaColorRec(FSeparatorColor).A > 0 then
    Result.Separator := FSeparatorColor;
end;

function TCWSFMXPopupMenu.NodeOf(const AItem: TMenuItem): NativeInt;
begin
  Result := FNodes.IndexOf(AItem);
  if Result < 0 then
    Result := FNodes.Add(AItem);
end;

function TCWSFMXPopupMenu.MakeItem(const AItem: TMenuItem; const AScale: Single): TCWSFMXFlyoutItem;
var
  MenuService: IFMXMenuService;
  I: Integer;
  HasVisibleChild: Boolean;
begin
  if AItem.IsSeparator then
    Exit(TCWSFMXFlyoutItem.Separator);
  Result := TCWSFMXFlyoutItem.Command(AItem.Text, NodeOf(AItem));
  Result.Enabled := AItem.Enabled;
  Result.Checked := AItem.IsChecked;
  Result.Radio := AItem.RadioItem;
  if (AItem.ShortCut <> 0) and TPlatformServices.Current.SupportsPlatformService(IFMXMenuService,
    MenuService) then
    Result.ShortcutText := MenuService.ShortCutToText(AItem.ShortCut);
  HasVisibleChild := False;
  for I := 0 to AItem.ItemsCount - 1 do
    if AItem.Items[I].Visible then
    begin
      HasVisibleChild := True;
      Break;
    end;
  Result.HasChildren := HasVisibleChild;

  // Glyph (the item's own font, or the icon font of the menu when empty) or
  // path, with the accent layer; of an empty icon the offset for the picture.
  if AItem is TCWSFMXMenuItem then
    Result.SetIcon(TCWSFMXMenuItem(AItem).Icon);
  // The vector icon wins, then the picture (Bitmap, then Images / ImageIndex).
  if (AItem is TCWSFMXMenuItem) and not TCWSFMXMenuItem(AItem).Icon.IsEmpty then
    Exit;
  if (AItem.Bitmap <> nil) and not AItem.Bitmap.IsEmpty then
    Result.Image := AItem.Bitmap
  else if (Images <> nil) and (AItem.ImageIndex >= 0) and (AItem.ImageIndex < Images.Count) then
    // The glyph column is 16 dp; the bitmap is fetched before the menu paints.
    Result.Image := Images.Bitmap(TSizeF.Create(16 * AScale, 16 * AScale), AItem.ImageIndex);
end;

function TCWSFMXPopupMenu.MakeItems(const AParent: TMenuItem; const AFrom, ATo: Integer;
  const AScale: Single): TCWSFMXFlyoutItems;
var
  I: Integer;
  Visible: TArray<TMenuItem>;
  Item: TCWSFMXFlyoutItem;
  Count: Integer;
begin
  Result := nil;
  Count := 0;
  for I := AFrom to ATo do
  begin
    if AParent <> nil then
    begin
      if not AParent.Items[I].Visible then
        Continue;
      Item := MakeItem(AParent.Items[I], AScale);
    end
    else
    begin
      if not Items[I].Visible then
        Continue;
      Item := MakeItem(Items[I], AScale);
    end;
    // A separator at the edges or twice in a row is no line at all.
    if Item.IsSeparator and ((Count = 0) or Result[Count - 1].IsSeparator) then
      Continue;
    SetLength(Result, Count + 1);
    Result[Count] := Item;
    Inc(Count);
  end;
  if (Count > 0) and Result[Count - 1].IsSeparator then
    SetLength(Result, Count - 1);
  Visible := nil;
end;

function TCWSFMXPopupMenu.PrimaryEnd(const AItems: TArray<TMenuItem>): Integer;
var
  I: Integer;
begin
  // Index after the last primary command.
  if FPrimaryCount >= 0 then
    Exit(Min(FPrimaryCount, Length(AItems)));
  for I := 0 to High(AItems) do
    if AItems[I].IsSeparator then
      Exit(I);
  Result := Length(AItems);
end;

procedure TCWSFMXPopupMenu.WinChildren(const ATag: NativeInt; out AItems: TCWSFMXFlyoutItems);
var
  Parent: TMenuItem;
  Form: TCommonCustomForm;
  Scale: Single;
begin
  AItems := nil;
  if (ATag < 0) or (ATag >= FNodes.Count) then
    Exit;
  Parent := FNodes[ATag];
  Form := OwnerForm;
  Scale := 1;
  if (Form <> nil) and (Form.Handle <> nil) then
    Scale := Form.Handle.Scale;
  AItems := MakeItems(Parent, 0, Parent.ItemsCount - 1, Scale);
end;

procedure TCWSFMXPopupMenu.WinClick(const ATag: NativeInt);
var
  Item: TMenuItem;
begin
  if (ATag < 0) or (ATag >= FNodes.Count) then
    Exit;
  Item := FNodes[ATag];
  if (Item <> nil) and Item.Enabled then
    TMenuItemAccess(Item).Click;
end;

procedure TCWSFMXPopupMenu.WinClosed(Sender: TObject);
begin
  if Assigned(FOnClosed) then
    FOnClosed(Self);
end;

procedure TCWSFMXPopupMenu.WinNavigateOut(const ADirection: Integer);
begin
  if Assigned(FOnNavigateOut) then
    FOnNavigateOut(Self, ADirection);
end;

{$ENDIF}

procedure TCWSFMXPopupMenu.Popup(X, Y: Single);
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Wnd: HWND;
  Pt: TPoint;
  Client: TPointF;
  Scale: Single;
  Bar, List: TCWSFMXFlyoutItems;
  All: TArray<TMenuItem>;
  I, Split: Integer;
  Options: TCWSFMXFlyoutOptions;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  Form := OwnerForm;
  if (Form = nil) or (Form.Handle = nil) then
  begin
    inherited;
    Exit;
  end;
  DoPopup;
  Wnd := FormToHWND(Form);
  Scale := Form.Handle.Scale;
  FNodes.Clear;

  if FSubmenu <> nil then
  begin
    Bar := nil;
    List := MakeItems(FSubmenu, 0, FSubmenu.ItemsCount - 1, Scale);
  end
  else if FMenuMode = pmmCommandBar then
  begin
    SetLength(All, 0);
    for I := 0 to ItemsCount - 1 do
      if Items[I].Visible then
      begin
        SetLength(All, Length(All) + 1);
        All[High(All)] := Items[I];
      end;
    Split := PrimaryEnd(All);
    Bar := nil;
    for I := 0 to Split - 1 do
    begin
      SetLength(Bar, Length(Bar) + 1);
      Bar[High(Bar)] := MakeItem(All[I], Scale);
    end;
    // Separators between the commands are lines; none at the edges or twice in a row.
    while (Length(Bar) > 0) and Bar[0].IsSeparator do
      Delete(Bar, 0, 1);
    while (Length(Bar) > 0) and Bar[High(Bar)].IsSeparator do
      SetLength(Bar, Length(Bar) - 1);
    for I := High(Bar) downto 1 do
      if Bar[I].IsSeparator and Bar[I - 1].IsSeparator then
        Delete(Bar, I, 1);
    List := nil;
    // The item that ends the primary commands is the split, not a command.
    I := Split;
    if (I < Length(All)) and All[I].IsSeparator then
      Inc(I);
    for I := I to High(All) do
    begin
      SetLength(List, Length(List) + 1);
      List[High(List)] := MakeItem(All[I], Scale);
    end;
    // Separators at the edges of the list are no lines.
    while (Length(List) > 0) and List[0].IsSeparator do
      Delete(List, 0, 1);
    while (Length(List) > 0) and List[High(List)].IsSeparator do
      SetLength(List, Length(List) - 1);
  end
  else
  begin
    Bar := nil;
    List := MakeItems(nil, 0, ItemsCount - 1, Scale);
  end;
  if (Length(Bar) = 0) and (Length(List) = 0) then
    Exit;

  // FMX hands over screen coordinates of the form: to the pixels of the window.
  Client := Form.ScreenToClient(TPointF.Create(X, Y));
  Pt := TPoint.Create(Round(Client.X * Scale), Round(Client.Y * Scale));
  Winapi.Windows.ClientToScreen(Wnd, Pt);

  Options := TCWSFMXFlyoutOptions.Default;
  Options.CollapsedLabels := FCollapsedLabels;
  Options.MaxVisibleItems := FMaxVisibleItems;

  if FWin = nil then
    FWin := TCWSFMXFlyoutMenuWin.Create;
  FWin.OnClosed := WinClosed;
  FWin.OnItemClick := WinClick;
  FWin.OnGetChildren := WinChildren;
  FWin.Topmost := FTopmost;
  if Assigned(FOnNavigateOut) then
    FWin.OnNavigateOut := WinNavigateOut
  else
    FWin.OnNavigateOut := nil;
  FWin.Popup(Wnd, Bar, List, BuildStyle, Options, Pt, FKeyboard);
  {$ELSE}
  inherited;
  {$ENDIF}
end;

procedure TCWSFMXPopupMenu.PopupUnder(const AControl: TControl);
var
  P: TPointF;
begin
  P := AControl.LocalToScreen(TPointF.Create(0, AControl.Height + 4));
  PopupComponent := AControl;
  Popup(P.X, P.Y);
end;

procedure TCWSFMXPopupMenu.PopupItem(const AItem: TMenuItem; X, Y: Single; const AKeyboard: Boolean);
var
  OldKeyboard: Boolean;
begin
  if AItem = nil then
    Exit;
  OldKeyboard := FKeyboard;
  FSubmenu := AItem;
  FKeyboard := AKeyboard;
  try
    Popup(X, Y);
  finally
    FSubmenu := nil;
    FKeyboard := OldKeyboard;
  end;
end;

initialization
  RegisterFmxClasses([TCWSFMXMenuItem]);

end.
