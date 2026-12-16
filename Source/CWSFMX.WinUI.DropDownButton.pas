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

unit CWSFMX.WinUI.DropDownButton;

{ WinUI 3 DropDownButton: a TCWSFMXButton with a chevron (DropDownButton.xaml:
  AnimatedChevronDownSmall, 12 x 12 in a second column, margin 8,0,0,0) that
  opens DropDownMenu as a WinUI MenuFlyout below the button.

  USAGE

  Drop the button from the CWStudio_Buttons palette page, drop a TPopupMenu
  next to it and assign it to DropDownMenu; a click opens the menu under the
  button in the WinUI MenuFlyout look:

    Btn := TCWSFMXDropDownButton.Create(Self);
    Btn.Parent := Self;
    Btn.Text := 'Options';
    Btn.DropDownMenu := PopupMenu1;

  Everything of TCWSFMXButton works here as well: Text, ButtonStyle, the icon
  content (Icon, Images / ImageIndex, IconPosition) and the color
  properties (AccentColor, FillColor, HoverFillColor, PressedFillColor,
  BorderColor, TextColor, OpaqueFill). TextColor colors the chevron too.

  TCWSFMXMenuFlyout is the flyout itself, shared with TCWSFMXSplitButton. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Menus,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Button
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.MenuPopup.Win{$ENDIF};

const
  WinUIDropDownChevronSize = 12;      // ChevronIcon Width / Height
  WinUIDropDownChevronMargin = WinUISpacingControls; // ChevronIcon Margin 8,0,0,0
  WinUIDropDownFlyoutGap = 4;         // MenuFlyout Placement Bottom offset (measured)
  WinUIDropDownMenuItemHeight = 28;   // MenuFlyoutItem 14 px text + padding (measured)

type
  /// <summary>The items of a TPopupMenu shown as a WinUI MenuFlyout under a
  /// control (Placement BottomEdgeAlignedLeft). Used by the drop-down buttons.</summary>
  TCWSFMXMenuFlyout = class
  private
    FOwner: TControl;
    FOnClosed: TNotifyEvent;
    {$IFDEF MSWINDOWS}
    FPopup: TCWSFMXMenuPopupWin;
    FShownItems: TArray<TMenuItem>;
    procedure PopupSelect(const AIndex: Integer);
    procedure PopupClosed(Sender: TObject);
    {$ENDIF}
  public
    constructor Create(const AOwner: TControl);
    destructor Destroy; override;
    /// <summary>Opens AMenu under the owner control in the look of APalette.</summary>
    procedure Show(const AMenu: TPopupMenu; const APalette: TCWSFMXPalette; const AKeyboard: Boolean);
    procedure Close;
    function IsOpen: Boolean;
    /// <summary>True once right after the flyout was closed by a click on its
    /// owner: that click must not open it again.</summary>
    function JustClosed: Boolean;
    /// <summary>Fires when the flyout closes (repaint the owner).</summary>
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
  end;

  /// <summary>WinUI 3 DropDownButton.</summary>
  TCWSFMXDropDownButton = class(TCWSFMXButton)
  private
    FDropDownMenu: TPopupMenu;
    FFlyout: TCWSFMXMenuFlyout;
    procedure FlyoutClosed(Sender: TObject);
    procedure SetDropDownMenu(const Value: TPopupMenu);
  protected
    procedure PaintContent(const AContent: TRectF; const AState: TCWSFMXButtonState;
      const AForeground: TAlphaColor); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    function DesiredSize: TSizeF; override;
    /// <summary>Opens DropDownMenu below the button.</summary>
    procedure DropDown(const AKeyboard: Boolean = False);
    procedure CloseUp;
    function IsDroppedDown: Boolean;
  published
    /// <summary>Items shown in the flyout (Text '-' = separator).</summary>
    property DropDownMenu: TPopupMenu read FDropDownMenu write SetDropDownMenu;
  end;

implementation

uses
  System.SysUtils, System.Math, System.Math.Vectors, FMX.Forms, FMX.Graphics, FMX.Platform,
  {$IFDEF MSWINDOWS}Winapi.Windows, FMX.Platform.Win,{$ENDIF}
  CWSFMX.WinUI.Graphics, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.PopupMenu;

{ The chevron itself is painted by DrawWinUIChevronDown of
  CWSFMX.WinUI.Graphics, which holds the pixels measured on WinUI Gallery. }

type
  TMenuItemAccess = class(TMenuItem);

{ TCWSFMXMenuFlyout }

constructor TCWSFMXMenuFlyout.Create(const AOwner: TControl);
begin
  inherited Create;
  FOwner := AOwner;
end;

destructor TCWSFMXMenuFlyout.Destroy;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
  begin
    FPopup.OnSelect := nil;
    FPopup.OnClosed := nil;
    FPopup.Close;
    FPopup.Free;
  end;
  {$ENDIF}
  inherited;
end;

function TCWSFMXMenuFlyout.IsOpen: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function TCWSFMXMenuFlyout.JustClosed: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.JustClosed;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure TCWSFMXMenuFlyout.Close;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
    FPopup.Close;
  {$ENDIF}
end;

procedure TCWSFMXMenuFlyout.Show(const AMenu: TPopupMenu; const APalette: TCWSFMXPalette;
  const AKeyboard: Boolean);
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Wnd: HWND;
  Entries: TArray<TCWSFMXMenuEntry>;
  Items: TArray<TMenuItem>;
  Item: TMenuItem;
  Entry: TCWSFMXMenuEntry;
  Style: TCWSFMXMenuStyle;
  MenuService: IFMXMenuService;
  P: TPointF;
  Pt: TPoint;
  Scale: Single;
  I: Integer;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if (AMenu = nil) or not (FOwner.Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(FOwner.Root);
  if Form.Handle = nil then
    Exit;
  Wnd := FormToHWND(Form);
  if Assigned(AMenu.OnPopup) then
    AMenu.OnPopup(AMenu);
  if not TPlatformServices.Current.SupportsPlatformService(IFMXMenuService, MenuService) then
    MenuService := nil;

  for I := 0 to AMenu.ItemsCount - 1 do
  begin
    Item := AMenu.Items[I];
    if not Item.Visible then
      Continue;
    if Item.Text = '-' then
      Entry := TCWSFMXMenuEntry.Separator
    else
    begin
      Entry := TCWSFMXMenuEntry.Separator;
      Entry.IsSeparator := False;
      Entry.Caption := Item.Text;
      Entry.Enabled := Item.Enabled;
      Entry.Checked := Item.IsChecked;
      if (Item.ShortCut <> 0) and (MenuService <> nil) then
        Entry.ShortcutText := MenuService.ShortCutToText(Item.ShortCut);
      if Item is TCWSFMXMenuItem then
        Entry.IconOffset := TCWSFMXMenuItem(Item).Icon.OffsetRect(TRectF.Empty).TopLeft;
      // Same icon order as TCWSFMXPopupMenu: the vector icon, then the picture.
      if (Item is TCWSFMXMenuItem) and TCWSFMXMenuItem(Item).Icon.HasGlyph then
      begin
        Entry.Glyph := TCWSFMXMenuItem(Item).Icon.Glyph;
        Entry.AccentGlyph := TCWSFMXMenuItem(Item).Icon.AccentGlyph;
        Entry.GlyphFamily := TCWSFMXMenuItem(Item).Icon.FontFamily;
      end
      else if (Item is TCWSFMXMenuItem) and TCWSFMXMenuItem(Item).Icon.HasPath then
      begin
        Entry.IconPath := TCWSFMXMenuItem(Item).Icon.Path;
        Entry.AccentIconPath := TCWSFMXMenuItem(Item).Icon.AccentPath;
        Entry.IconViewBox := TCWSFMXMenuItem(Item).Icon.ViewBoxRect;
      end
      else if (Item.Bitmap <> nil) and not Item.Bitmap.IsEmpty then
        Entry.Image := Item.Bitmap;
    end;
    SetLength(Entries, Length(Entries) + 1);
    Entries[High(Entries)] := Entry;
    SetLength(Items, Length(Items) + 1);
    Items[High(Items)] := Item;
  end;
  if Length(Entries) = 0 then
    Exit;

  // MenuFlyout look of WinUI controls: 14 px Segoe UI Variable Text.
  Style := TCWSFMXMenuStyle.FromPalette(APalette);
  Style.FontFamily := WinUITextFontFamily;
  Style.FontSize := WinUIControlFontSize;
  Style.ShortcutFontSize := WinUITypeCaptionSize;
  Style.ItemHeight := WinUIDropDownMenuItemHeight;

  // Placement BottomEdgeAlignedLeft.
  P := FOwner.LocalToAbsolute(TPointF.Create(0, FOwner.Height + WinUIDropDownFlyoutGap));
  Scale := Form.Handle.Scale;
  Pt := TPoint.Create(Round(P.X * Scale), Round(P.Y * Scale));
  Winapi.Windows.ClientToScreen(Wnd, Pt);

  if FPopup = nil then
    FPopup := TCWSFMXMenuPopupWin.Create;
  FPopup.Close;
  FShownItems := Items;
  FPopup.OnSelect := PopupSelect;
  FPopup.OnClosed := PopupClosed;
  FPopup.Popup(Wnd, Entries, Style, Pt, AKeyboard);
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
procedure TCWSFMXMenuFlyout.PopupSelect(const AIndex: Integer);
var
  Item: TMenuItem;
begin
  if (AIndex < 0) or (AIndex > High(FShownItems)) then
    Exit;
  Item := FShownItems[AIndex];
  FShownItems := nil;
  if (Item <> nil) and Item.Enabled then
    TMenuItemAccess(Item).Click;
end;

procedure TCWSFMXMenuFlyout.PopupClosed(Sender: TObject);
begin
  if Assigned(FOnClosed) then
    FOnClosed(Self);
end;
{$ENDIF}

{ TCWSFMXDropDownButton }

constructor TCWSFMXDropDownButton.Create(AOwner: TComponent);
begin
  inherited;
  FFlyout := TCWSFMXMenuFlyout.Create(Self);
  FFlyout.OnClosed := FlyoutClosed;
end;

destructor TCWSFMXDropDownButton.Destroy;
begin
  FFlyout.Free;
  inherited;
end;

procedure TCWSFMXDropDownButton.SetDropDownMenu(const Value: TPopupMenu);
begin
  if FDropDownMenu <> Value then
  begin
    if FDropDownMenu <> nil then
      FDropDownMenu.RemoveFreeNotification(Self);
    FDropDownMenu := Value;
    if FDropDownMenu <> nil then
      FDropDownMenu.FreeNotification(Self);
  end;
end;

procedure TCWSFMXDropDownButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FDropDownMenu) then
    FDropDownMenu := nil;
end;

function TCWSFMXDropDownButton.DesiredSize: TSizeF;
begin
  Result := inherited DesiredSize;
  Result.Width := Result.Width + WinUIDropDownChevronMargin + WinUIDropDownChevronSize;
end;

procedure TCWSFMXDropDownButton.PaintContent(const AContent: TRectF;
  const AState: TCWSFMXButtonState; const AForeground: TAlphaColor);
var
  Pal: TCWSFMXPalette;
  Chevron: TAlphaColor;
  Box, TextR: TRectF;
begin
  TextR := AContent;
  TextR.Right := TextR.Right - WinUIDropDownChevronMargin - WinUIDropDownChevronSize;
  inherited PaintContent(TextR, AState, AForeground);

  Pal := Palette;
  case AState of
    cbstPointerOver, cbstPressed: Chevron := Pal.TextFillTertiary;
    cbstDisabled: Chevron := Pal.TextFillDisabled;
  else
    Chevron := Pal.TextFillSecondary;
  end;
  if ButtonStyle = cbsAccent then
    Chevron := AForeground;
  // A custom text color owns the chevron too.
  if OverrideForeground(AState) <> TAlphaColors.Null then
    Chevron := AForeground;

  // Icon box: right column, vertically centered (whole pixels, layout rounding).
  Box := TRectF.Create(AContent.Right - WinUIDropDownChevronSize,
    AContent.Top + Round((AContent.Height - WinUIDropDownChevronSize) / 2), AContent.Right, 0);
  Box.Bottom := Box.Top + WinUIDropDownChevronSize;
  DrawWinUIChevronDown(Canvas, Box, Chevron, AState = cbstPressed, AbsoluteOpacity);
end;

procedure TCWSFMXDropDownButton.Click;
begin
  inherited;
  // The click that closed the flyout must not open it again.
  if FFlyout.JustClosed then
    Exit;
  DropDown(False);
end;

function TCWSFMXDropDownButton.IsDroppedDown: Boolean;
begin
  Result := FFlyout.IsOpen;
end;

procedure TCWSFMXDropDownButton.CloseUp;
begin
  FFlyout.Close;
end;

procedure TCWSFMXDropDownButton.DropDown(const AKeyboard: Boolean);
begin
  FFlyout.Show(FDropDownMenu, Palette, AKeyboard);
end;

procedure TCWSFMXDropDownButton.FlyoutClosed(Sender: TObject);
begin
  Repaint;
end;

end.
