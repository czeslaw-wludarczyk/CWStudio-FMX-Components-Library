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

unit CWSFMX.WinUI.SystemMenu;

{ TCWSFMXSystemMenu - the window system menu (Alt+Space, click on the title bar
  icon, right click on the caption) in the WinUI 3 MenuFlyout style, following
  the theme of the form. The FMX counterpart of the VCL TCWSSystemMenu.

  The native Windows system menu ignores the app theme (it stays light in a
  dark WinUI 3 window), so the form replaces it with this one. Captions, order
  and entries an application appended with AppendMenu(GetSystemMenu(...)) come
  from the real system menu, so the menu stays localized and complete. Choosing
  an entry sends the same system command as the native menu, including Move and
  Size with their keyboard modes.

  Limitations: submenus of the system menu are skipped; the taskbar thumbnail
  menu is drawn by the shell and is not affected.

  USAGE

  A TCWSFMXFormWinUI owns one and publishes it as TitleBar.SystemMenu (also
  as Form.SystemMenu), so it is set up in the Object Inspector; it is not a
  palette component.

    SystemMenu.Active := True;           // False = native Windows menu
    SystemMenu.Triggers := [smtIcon, smtCaptionRightClick, smtAltSpace];
    SystemMenu.ShowGlyphs := True;
    SystemMenu.Images := ImageList1;     // pictures instead of the glyphs

  Entries of your own go into Items (Caption, ShortcutText, Icon - a glyph
  of any font or a path from SVG - or ImageIndex, Enabled, Visible,
  Checked, OnClick); CaptionRestore,
  CaptionMove and the other caption properties rename the standard entries
  when UseSystemCaptions is False. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.SysUtils, System.Math, FMX.Graphics, FMX.ImgList,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.Icon;

type
  { smtIcon               - click on the title bar icon
    smtCaptionRightClick  - right click on the caption
    smtAltSpace           - Alt+Space
    smtIconDblClickCloses - double click on the icon closes the form }
  TCWSFMXSysMenuTrigger = (smtIcon, smtCaptionRightClick, smtAltSpace, smtIconDblClickCloses);
  TCWSFMXSysMenuTriggers = set of TCWSFMXSysMenuTrigger;

  /// <summary>What the system menu needs from its form.</summary>
  ICWSFMXSystemMenuHost = interface
    ['{4B7B0B0E-6B1D-4B43-9C56-0D1B5C6E7F41}']
    function GetSystemMenuChrome: ICWSFMXWindowChrome;
    function GetSystemMenuPalette: TCWSFMXPalette;
    /// <summary>Where the menu opens for the icon and Alt+Space: a point in
    /// logical (dp) client coordinates, normally just below the title bar.</summary>
    function GetSystemMenuAnchor: TPointF;
  end;

  TCWSFMXSystemMenu = class;

  /// <summary>Application defined entry shown below the system commands.</summary>
  TCWSFMXSystemMenuItem = class(TCollectionItem)
  private
    FName: string;
    FCaption: string;
    FShortcutText: string;
    FIcon: TCWSFMXIcon;
    FEnabled: Boolean;
    FVisible: Boolean;
    FChecked: Boolean;
    FTag: NativeInt;
    FImageIndex: TImageIndex;
    FOnClick: TNotifyEvent;
    procedure SetIcon(const Value: TCWSFMXIcon);
    function GetGlyph: string;
    procedure SetGlyph(const Value: string);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
  published
    property Name: string read FName write FName;
    /// <summary>'&amp;' marks the accelerator character; '-' makes a separator.</summary>
    property Caption: string read FCaption write FCaption;
    /// <summary>Text shown on the right (e.g. 'Ctrl+N'). Display only.</summary>
    property ShortcutText: string read FShortcutText write FShortcutText;
    /// <summary>Icon of the entry, drawn in the text color: a glyph (Segoe
    /// Fluent Icons unless Icon.FontFamily names another font) or a vector path.</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Icon.Glyph; kept for forms and code written before Icon.</summary>
    property Glyph: string read GetGlyph write SetGlyph stored False;
    /// <summary>Picture from SystemMenu.Images; shown when Icon is empty.</summary>
    property ImageIndex: TImageIndex read FImageIndex write FImageIndex default -1;
    property Enabled: Boolean read FEnabled write FEnabled default True;
    property Visible: Boolean read FVisible write FVisible default True;
    property Checked: Boolean read FChecked write FChecked default False;
    property Tag: NativeInt read FTag write FTag default 0;
    property OnClick: TNotifyEvent read FOnClick write FOnClick;
  end;

  TCWSFMXSystemMenuItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TCWSFMXSystemMenuItem;
    procedure SetItem(Index: Integer; const Value: TCWSFMXSystemMenuItem);
  public
    function Add: TCWSFMXSystemMenuItem;
    function FindByName(const AName: string): TCWSFMXSystemMenuItem;
    property Items[Index: Integer]: TCWSFMXSystemMenuItem read GetItem write SetItem; default;
  end;

  /// <summary>Fires before a system command is executed. AHandled = True cancels it.</summary>
  TCWSFMXSysCommandEvent = procedure(Sender: TObject; const ACommand: Cardinal;
    const AKind: TCWSFMXSysCommandKind; var AHandled: Boolean) of object;
  TCWSFMXSystemMenuItemEvent = procedure(Sender: TObject; AItem: TCWSFMXSystemMenuItem) of object;
  /// <summary>Last chance to change the look of the menu before it is shown.</summary>
  TCWSFMXSystemMenuStyleEvent = procedure(Sender: TObject; var AStyle: TCWSFMXMenuStyle) of object;

  /// <summary>Themed window system menu: TitleBar.SystemMenu of TCWSFMXFormWinUI.
  /// A persistent (not a component), so it cannot be deleted in the Form Designer.</summary>
  TCWSFMXSystemMenu = class(TPersistent)
  private
    FOwner: TPersistent;
    [Unsafe] FHost: ICWSFMXSystemMenuHost;
    FImagesLink: TComponent;
    FActive: Boolean;
    FTriggers: TCWSFMXSysMenuTriggers;
    FUseSystemCaptions: Boolean;
    FShowGlyphs: Boolean;
    FCaptions: array[TCWSFMXSysCommandKind] of string;
    FImageIndexes: array[TCWSFMXSysCommandKind] of TImageIndex;
    FImages: TCustomImageList;
    FFontSize: Single;
    FGlyphSize: Single;
    FItemHeight: Single;
    FItems: TCWSFMXSystemMenuItems;
    FShown: TArray<TCWSFMXMenuEntry>;
    FShowing: Boolean;
    FOnPopup: TNotifyEvent;
    FOnClose: TNotifyEvent;
    FOnCommand: TCWSFMXSysCommandEvent;
    FOnItemClick: TCWSFMXSystemMenuItemEvent;
    FOnGetStyle: TCWSFMXSystemMenuStyleEvent;
    function Chrome: ICWSFMXWindowChrome;
    function GetCaption(Index: Integer): string;
    procedure SetCaption(Index: Integer; const Value: string);
    function IsCaptionStored(Index: Integer): Boolean;
    procedure SetItems(const Value: TCWSFMXSystemMenuItems);
    function IsTriggersStored: Boolean;
    function GetImageIndex(Index: Integer): TImageIndex;
    procedure SetImageIndex(Index: Integer; const Value: TImageIndex);
    procedure SetImages(const Value: TCustomImageList);
    function IsFontSizeStored: Boolean;
    function IsGlyphSizeStored: Boolean;
    function IsItemHeightStored: Boolean;
    function ImageFor(const AIndex: TImageIndex): TBitmap;
    function BuildEntries: TArray<TCWSFMXMenuEntry>;
    procedure ShowAt(const AScreenPoint: TPoint; const AKeyboardCues: Boolean);
    procedure PopupSelect(const AIndex: Integer);
    procedure PopupClosed(Sender: TObject);
    procedure ImagesFreed;
  protected
    function GetOwner: TPersistent; override;
  public
    /// <param name="AOwner">The title bar (used for the designer name path).</param>
    constructor Create(const AOwner: TPersistent);
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// <summary>'TitleBar.SystemMenu', so the IDE names Items and event handlers.</summary>
    function GetNamePath: string; override;
    /// <summary>The form that shows the menu; set by the title bar.</summary>
    property Host: ICWSFMXSystemMenuHost read FHost write FHost;
    /// <summary>Stops using the host (call when the form is being destroyed).</summary>
    procedure DisconnectHost;
    /// <summary>Called by the form when the user asks for the system menu.
    /// False = not handled, the OS shows the native menu.</summary>
    function HandleRequest(const ASource: TCWSFMXSysMenuSource; const AScreenPoint: TPoint): Boolean;
    /// <summary>Shows the menu below the title bar, like Alt+Space.</summary>
    procedure Popup;
    /// <summary>Shows the menu at a point given in screen pixels.</summary>
    procedure PopupAt(const AScreenPoint: TPoint);
    procedure CloseMenu;
    property Showing: Boolean read FShowing;
  published
    /// <summary>False = the native Windows system menu is used.</summary>
    property Active: Boolean read FActive write FActive default True;
    property Triggers: TCWSFMXSysMenuTriggers read FTriggers write FTriggers stored IsTriggersStored;
    /// <summary>True = captions, order and application defined entries come from
    /// the OS (localized). False = the Caption* properties are used.</summary>
    property UseSystemCaptions: Boolean read FUseSystemCaptions write FUseSystemCaptions default True;
    /// <summary>Icons next to Restore / Move / Size / Minimize / Maximize / Close.</summary>
    property ShowGlyphs: Boolean read FShowGlyphs write FShowGlyphs default True;
    property CaptionRestore: string index Ord(sckRestore) read GetCaption write SetCaption stored IsCaptionStored;
    property CaptionMove: string index Ord(sckMove) read GetCaption write SetCaption stored IsCaptionStored;
    property CaptionSize: string index Ord(sckSize) read GetCaption write SetCaption stored IsCaptionStored;
    property CaptionMinimize: string index Ord(sckMinimize) read GetCaption write SetCaption stored IsCaptionStored;
    property CaptionMaximize: string index Ord(sckMaximize) read GetCaption write SetCaption stored IsCaptionStored;
    property CaptionClose: string index Ord(sckClose) read GetCaption write SetCaption stored IsCaptionStored;
    /// <summary>Text size of the entries (dp). Default 12 like the Windows menu.</summary>
    property FontSize: Single read FFontSize write FFontSize stored IsFontSizeStored nodefault;
    /// <summary>Size of the glyphs and images (dp).</summary>
    property GlyphSize: Single read FGlyphSize write FGlyphSize stored IsGlyphSizeStored nodefault;
    /// <summary>Height of one entry (dp).</summary>
    property ItemHeight: Single read FItemHeight write FItemHeight stored IsItemHeightStored nodefault;
    /// <summary>Pictures for the entries; an image replaces the glyph.</summary>
    property Images: TCustomImageList read FImages write SetImages;
    property ImageIndexRestore: TImageIndex index Ord(sckRestore) read GetImageIndex write SetImageIndex default -1;
    property ImageIndexMove: TImageIndex index Ord(sckMove) read GetImageIndex write SetImageIndex default -1;
    property ImageIndexSize: TImageIndex index Ord(sckSize) read GetImageIndex write SetImageIndex default -1;
    property ImageIndexMinimize: TImageIndex index Ord(sckMinimize) read GetImageIndex write SetImageIndex default -1;
    property ImageIndexMaximize: TImageIndex index Ord(sckMaximize) read GetImageIndex write SetImageIndex default -1;
    property ImageIndexClose: TImageIndex index Ord(sckClose) read GetImageIndex write SetImageIndex default -1;
    /// <summary>Own entries, appended under a separator.</summary>
    property Items: TCWSFMXSystemMenuItems read FItems write SetItems;
    property OnPopup: TNotifyEvent read FOnPopup write FOnPopup;
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
    property OnCommand: TCWSFMXSysCommandEvent read FOnCommand write FOnCommand;
    property OnItemClick: TCWSFMXSystemMenuItemEvent read FOnItemClick write FOnItemClick;
    property OnGetStyle: TCWSFMXSystemMenuStyleEvent read FOnGetStyle write FOnGetStyle;
  end;

implementation

const
  DefaultTriggers = [smtIcon, smtCaptionRightClick, smtAltSpace, smtIconDblClickCloses];
  DefaultCaptions: array[TCWSFMXSysCommandKind] of string = ('', '&Restore', '&Move', '&Size',
    'Mi&nimize', 'Ma&ximize', '&Close');
  SysCommandClose = $F060; // SC_CLOSE
  SeparatorCaption = '-';

{ TCWSFMXSystemMenuItem }

constructor TCWSFMXSystemMenuItem.Create(Collection: TCollection);
begin
  inherited;
  FIcon := TCWSFMXIcon.Create(Self);
  FEnabled := True;
  FVisible := True;
  FImageIndex := -1;
end;

destructor TCWSFMXSystemMenuItem.Destroy;
begin
  FIcon.Free;
  inherited;
end;

procedure TCWSFMXSystemMenuItem.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

function TCWSFMXSystemMenuItem.GetGlyph: string;
begin
  Result := FIcon.Glyph;
end;

procedure TCWSFMXSystemMenuItem.SetGlyph(const Value: string);
begin
  FIcon.Glyph := Value;
end;

procedure TCWSFMXSystemMenuItem.Assign(Source: TPersistent);
var
  Src: TCWSFMXSystemMenuItem;
begin
  if Source is TCWSFMXSystemMenuItem then
  begin
    Src := TCWSFMXSystemMenuItem(Source);
    FName := Src.Name;
    FCaption := Src.Caption;
    FShortcutText := Src.ShortcutText;
    FIcon.Assign(Src.Icon);
    FEnabled := Src.Enabled;
    FVisible := Src.Visible;
    FChecked := Src.Checked;
    FTag := Src.Tag;
    FImageIndex := Src.ImageIndex;
    FOnClick := Src.OnClick;
  end
  else
    inherited;
end;

function TCWSFMXSystemMenuItem.GetDisplayName: string;
begin
  if FName <> '' then
    Result := FName
  else if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

{ TCWSFMXSystemMenuItems }

function TCWSFMXSystemMenuItems.Add: TCWSFMXSystemMenuItem;
begin
  Result := TCWSFMXSystemMenuItem(inherited Add);
end;

function TCWSFMXSystemMenuItems.FindByName(const AName: string): TCWSFMXSystemMenuItem;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if SameText(Items[I].Name, AName) then
      Exit(Items[I]);
  Result := nil;
end;

function TCWSFMXSystemMenuItems.GetItem(Index: Integer): TCWSFMXSystemMenuItem;
begin
  Result := TCWSFMXSystemMenuItem(inherited GetItem(Index));
end;

procedure TCWSFMXSystemMenuItems.SetItem(Index: Integer; const Value: TCWSFMXSystemMenuItem);
begin
  inherited SetItem(Index, Value);
end;

{ TCWSFMXSystemMenu }

type
  /// <summary>Receives the free notification of the image list for the
  /// (non component) system menu.</summary>
  TCWSFMXImagesLink = class(TComponent)
  private
    FMenu: TCWSFMXSystemMenu;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  end;

procedure TCWSFMXImagesLink.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FMenu <> nil) and (AComponent = FMenu.Images) then
    FMenu.ImagesFreed;
end;

constructor TCWSFMXSystemMenu.Create(const AOwner: TPersistent);
var
  Kind: TCWSFMXSysCommandKind;
begin
  inherited Create;
  FOwner := AOwner;
  FImagesLink := TCWSFMXImagesLink.Create(nil);
  TCWSFMXImagesLink(FImagesLink).FMenu := Self;
  FActive := True;
  FTriggers := DefaultTriggers;
  FUseSystemCaptions := True;
  FShowGlyphs := True;
  for Kind := Low(TCWSFMXSysCommandKind) to High(TCWSFMXSysCommandKind) do
  begin
    FCaptions[Kind] := DefaultCaptions[Kind];
    FImageIndexes[Kind] := -1;
  end;
  FFontSize := WinUIMenuDefaultFontSize;
  FGlyphSize := WinUIMenuDefaultGlyphSize;
  FItemHeight := WinUIMenuDefaultItemHeight;
  FItems := TCWSFMXSystemMenuItems.Create(Self, TCWSFMXSystemMenuItem);
end;

destructor TCWSFMXSystemMenu.Destroy;
begin
  FOnClose := nil;
  CloseMenu;
  SetImages(nil);
  FImagesLink.Free;
  FItems.Free;
  inherited;
end;

function TCWSFMXSystemMenu.GetOwner: TPersistent;
begin
  Result := FOwner;
end;

function TCWSFMXSystemMenu.GetNamePath: string;
var
  OwnerPath: string;
begin
  OwnerPath := '';
  if FOwner <> nil then
    OwnerPath := FOwner.GetNamePath;
  // The title bar is an unnamed sub-component of the form.
  if (OwnerPath = '') or (FOwner is TComponent) and (TComponent(FOwner).Name = '') then
    OwnerPath := 'TitleBar';
  Result := OwnerPath + '.SystemMenu';
end;

procedure TCWSFMXSystemMenu.Assign(Source: TPersistent);
var
  Src: TCWSFMXSystemMenu;
  Kind: TCWSFMXSysCommandKind;
begin
  if Source is TCWSFMXSystemMenu then
  begin
    Src := TCWSFMXSystemMenu(Source);
    FActive := Src.FActive;
    FTriggers := Src.FTriggers;
    FUseSystemCaptions := Src.FUseSystemCaptions;
    FShowGlyphs := Src.FShowGlyphs;
    for Kind := Low(TCWSFMXSysCommandKind) to High(TCWSFMXSysCommandKind) do
    begin
      FCaptions[Kind] := Src.FCaptions[Kind];
      FImageIndexes[Kind] := Src.FImageIndexes[Kind];
    end;
    SetImages(Src.FImages);
    FFontSize := Src.FFontSize;
    FGlyphSize := Src.FGlyphSize;
    FItemHeight := Src.FItemHeight;
    FItems.Assign(Src.FItems);
    FOnPopup := Src.FOnPopup;
    FOnClose := Src.FOnClose;
    FOnCommand := Src.FOnCommand;
    FOnItemClick := Src.FOnItemClick;
    FOnGetStyle := Src.FOnGetStyle;
  end
  else
    inherited;
end;

procedure TCWSFMXSystemMenu.ImagesFreed;
begin
  FImages := nil;
end;

procedure TCWSFMXSystemMenu.DisconnectHost;
begin
  FOnClose := nil;
  CloseMenu;
  FHost := nil;
end;

function TCWSFMXSystemMenu.Chrome: ICWSFMXWindowChrome;
begin
  if FHost <> nil then
    Result := FHost.GetSystemMenuChrome
  else
    Result := nil;
end;

function TCWSFMXSystemMenu.GetCaption(Index: Integer): string;
begin
  Result := FCaptions[TCWSFMXSysCommandKind(Index)];
end;

procedure TCWSFMXSystemMenu.SetCaption(Index: Integer; const Value: string);
begin
  FCaptions[TCWSFMXSysCommandKind(Index)] := Value;
end;

function TCWSFMXSystemMenu.IsCaptionStored(Index: Integer): Boolean;
begin
  Result := FCaptions[TCWSFMXSysCommandKind(Index)] <> DefaultCaptions[TCWSFMXSysCommandKind(Index)];
end;

function TCWSFMXSystemMenu.IsTriggersStored: Boolean;
begin
  Result := FTriggers <> DefaultTriggers;
end;

procedure TCWSFMXSystemMenu.SetItems(const Value: TCWSFMXSystemMenuItems);
begin
  FItems.Assign(Value);
end;

function TCWSFMXSystemMenu.GetImageIndex(Index: Integer): TImageIndex;
begin
  Result := FImageIndexes[TCWSFMXSysCommandKind(Index)];
end;

procedure TCWSFMXSystemMenu.SetImageIndex(Index: Integer; const Value: TImageIndex);
begin
  FImageIndexes[TCWSFMXSysCommandKind(Index)] := Value;
end;

procedure TCWSFMXSystemMenu.SetImages(const Value: TCustomImageList);
begin
  if FImages = Value then
    Exit;
  if FImages <> nil then
    FImages.RemoveFreeNotification(FImagesLink);
  FImages := Value;
  if FImages <> nil then
    FImages.FreeNotification(FImagesLink);
end;

function TCWSFMXSystemMenu.IsFontSizeStored: Boolean;
begin
  Result := not SameValue(FFontSize, WinUIMenuDefaultFontSize);
end;

function TCWSFMXSystemMenu.IsGlyphSizeStored: Boolean;
begin
  Result := not SameValue(FGlyphSize, WinUIMenuDefaultGlyphSize);
end;

function TCWSFMXSystemMenu.IsItemHeightStored: Boolean;
begin
  Result := not SameValue(FItemHeight, WinUIMenuDefaultItemHeight);
end;

function TCWSFMXSystemMenu.ImageFor(const AIndex: TImageIndex): TBitmap;
var
  Scale: Single;
  Origin: TPoint;
  Pixels: Single;
begin
  Result := nil;
  if (FImages = nil) or (AIndex < 0) or (AIndex >= FImages.Count) or (Chrome = nil) then
    Exit;
  // Pixel size of the picture: GlyphSize in dp times the DPI scale of the form.
  Origin := Chrome.ClientToScreenPixels(TPointF.Zero);
  Scale := (Chrome.ClientToScreenPixels(TPointF.Create(100, 0)).X - Origin.X) / 100;
  if Scale <= 0 then
    Scale := 1;
  Pixels := Round(Max(FGlyphSize, 1) * Scale);
  // Owned by the image list; the popup takes a copy.
  Result := FImages.Bitmap(TSizeF.Create(Pixels, Pixels), AIndex);
end;

function TCWSFMXSystemMenu.BuildEntries: TArray<TCWSFMXMenuEntry>;
var
  I: Integer;
  Item: TCWSFMXSystemMenuItem;
  Entry: TCWSFMXMenuEntry;
  HasOwnItems: Boolean;
begin
  Result := Chrome.GetSystemMenuEntries(FUseSystemCaptions);
  for I := 0 to High(Result) do
  begin
    if not FUseSystemCaptions and (Result[I].Kind <> sckCustom) and (FCaptions[Result[I].Kind] <> '') then
      Result[I].Caption := FCaptions[Result[I].Kind];
    if not FShowGlyphs then
      Result[I].Glyph := '';
    if Result[I].Kind <> sckCustom then
    begin
      Result[I].Image := ImageFor(FImageIndexes[Result[I].Kind]);
      // A picture of the list replaces the standard glyph of the command.
      if Result[I].Image <> nil then
        Result[I].Glyph := '';
    end;
  end;

  HasOwnItems := False;
  for I := 0 to FItems.Count - 1 do
  begin
    Item := FItems[I];
    if not Item.Visible then
      Continue;
    if not HasOwnItems and (Length(Result) > 0) then
      Result := Result + [TCWSFMXMenuEntry.Separator];
    HasOwnItems := True;
    if Item.Caption = SeparatorCaption then
      Entry := TCWSFMXMenuEntry.Separator
    else
    begin
      Entry := Default(TCWSFMXMenuEntry);
      Entry.Caption := Item.Caption;
      Entry.ShortcutText := Item.ShortcutText;
      Entry.IconOffset := Item.Icon.OffsetRect(TRectF.Empty).TopLeft;
      // The icon wins over the picture of the list.
      if Item.Icon.HasGlyph then
      begin
        Entry.Glyph := Item.Icon.Glyph;
        Entry.AccentGlyph := Item.Icon.AccentGlyph;
        Entry.GlyphFamily := Item.Icon.FontFamily;
      end
      else if Item.Icon.HasPath then
      begin
        Entry.IconPath := Item.Icon.Path;
        Entry.AccentIconPath := Item.Icon.AccentPath;
        Entry.IconViewBox := Item.Icon.ViewBoxRect;
      end
      else
        Entry.Image := ImageFor(Item.ImageIndex);
      Entry.Enabled := Item.Enabled;
      Entry.Checked := Item.Checked;
      Entry.Kind := sckCustom;
    end;
    // Own entries are found again by the collection item ID (Command = 0).
    Entry.Tag := Item.ID;
    Result := Result + [Entry];
  end;
end;

procedure TCWSFMXSystemMenu.ShowAt(const AScreenPoint: TPoint; const AKeyboardCues: Boolean);
var
  Style: TCWSFMXMenuStyle;
  Entries: TArray<TCWSFMXMenuEntry>;
begin
  if (Chrome = nil) or not Chrome.IsAttached then
    Exit;
  Entries := BuildEntries;
  if Length(Entries) = 0 then
    Exit;
  Style := TCWSFMXMenuStyle.FromPalette(FHost.GetSystemMenuPalette);
  Style.FontSize := FFontSize;
  Style.ShortcutFontSize := FFontSize;
  Style.GlyphSize := FGlyphSize;
  Style.ItemHeight := FItemHeight;
  if Assigned(FOnGetStyle) then
    FOnGetStyle(Self, Style);
  if Assigned(FOnPopup) then
    FOnPopup(Self);
  // Showing closes a previous menu first (PopupClosed), so the state is set after.
  Chrome.ShowPopupMenu(Entries, Style, AScreenPoint, AKeyboardCues, PopupSelect, PopupClosed);
  FShown := Entries;
  FShowing := Chrome.IsPopupMenuVisible;
end;

procedure TCWSFMXSystemMenu.PopupClosed(Sender: TObject);
begin
  if not FShowing then
    Exit;
  FShowing := False;
  if Assigned(FOnClose) then
    FOnClose(Self);
end;

procedure TCWSFMXSystemMenu.PopupSelect(const AIndex: Integer);
var
  Entry: TCWSFMXMenuEntry;
  Item: TCWSFMXSystemMenuItem;
  Handled: Boolean;
begin
  if (AIndex < 0) or (AIndex > High(FShown)) then
    Exit;
  Entry := FShown[AIndex];
  if Entry.Command <> 0 then
  begin
    Handled := False;
    if Assigned(FOnCommand) then
      FOnCommand(Self, Entry.Command, Entry.Kind, Handled);
    if not Handled and (Chrome <> nil) then
      Chrome.SysCommand(Entry.Command);
  end
  else
  begin
    Item := TCWSFMXSystemMenuItem(FItems.FindItemID(Entry.Tag));
    if Item = nil then
      Exit;
    if Assigned(Item.OnClick) then
      Item.OnClick(Item);
    if Assigned(FOnItemClick) then
      FOnItemClick(Self, Item);
  end;
end;

function TCWSFMXSystemMenu.HandleRequest(const ASource: TCWSFMXSysMenuSource;
  const AScreenPoint: TPoint): Boolean;
var
  Anchor: TPoint;
begin
  Result := False;
  if not FActive or (Chrome = nil) or not Chrome.IsAttached then
    Exit;
  Anchor := Chrome.ClientToScreenPixels(FHost.GetSystemMenuAnchor);
  case ASource of
    smsIcon:
      begin
        if not (smtIcon in FTriggers) then
          Exit;
        // The click that just dismissed the menu must not open it again.
        if not Chrome.PopupMenuJustClosed then
          ShowAt(Anchor, False);
      end;
    smsIconDblClick:
      begin
        if not (smtIcon in FTriggers) then
          Exit;
        // The first click was taken by the menu, so the classic "double click
        // the icon to close" is reproduced here.
        CloseMenu;
        if smtIconDblClickCloses in FTriggers then
          Chrome.SysCommand(SysCommandClose);
      end;
    smsCaptionRightClick:
      begin
        if not (smtCaptionRightClick in FTriggers) then
          Exit;
        ShowAt(AScreenPoint, False);
      end;
    smsKeyboard:
      begin
        if not (smtAltSpace in FTriggers) then
          Exit;
        // Alt+Space toggles.
        if not Chrome.PopupMenuJustClosed then
          ShowAt(Anchor, True);
      end;
  end;
  Result := True;
end;

procedure TCWSFMXSystemMenu.Popup;
begin
  if (Chrome <> nil) and Chrome.IsAttached then
    ShowAt(Chrome.ClientToScreenPixels(FHost.GetSystemMenuAnchor), False);
end;

procedure TCWSFMXSystemMenu.PopupAt(const AScreenPoint: TPoint);
begin
  ShowAt(AScreenPoint, False);
end;

procedure TCWSFMXSystemMenu.CloseMenu;
begin
  if FShowing and (Chrome <> nil) then
    Chrome.ClosePopupMenu;
end;

end.
