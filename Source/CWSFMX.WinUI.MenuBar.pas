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

unit CWSFMX.WinUI.MenuBar;

{ WinUI 3 MenuBar (controls/dev/MenuBar: MenuBar.xaml, MenuBarItem.xaml,
  MenuBar_themeresources.xaml).

  A row of menu titles; each opens its menu as a WinUI MenuFlyout under it.
  The menus come from one TCWSFMXPopupMenu, like a TMainMenu: its top level
  items are the titles (Text, '&' marks the access key; Visible and Enabled
  count) and their children the menus, with everything a TCWSFMXPopupMenu
  item has (icons, shortcuts, check and radio items, submenus). The Items
  Editor of the popup menu builds the whole tree. A top level item without
  children is a command of its own.

    Bar := TCWSFMXMenuBar.Create(Self);
    Bar.Parent := Self;
    Bar.Align := TAlignLayout.Top;
    Bar.Menu := MainMenu;     // TCWSFMXPopupMenu: File, Edit, Help, ...

  Behavior of WinUI: a press on a title opens its menu, a press on the open
  title closes it; while a menu is open the pointer moving to another title
  opens that one; Left and Right in a menu move to the neighbor menu; on the
  focused bar Left and Right move between titles and Enter, Space or Down
  open the menu; Alt plus the access key opens a menu from anywhere in the
  form.

  Measured on WinUI Gallery (dark, 100 %): bar 40 px (MenuBarHeight); a
  title is the text plus 10 px on both sides, 32 px high, 4 px margin on all
  sides (MenuBarItemMargin), so neighbors are 8 px apart; corners 4 px; the
  pointer-over background is SubtleFillColorSecondary, pressed and open
  SubtleFillColorTertiary; the menu opens 1 px under the title, left aligned
  with it. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Menus,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.PopupMenu;

const
  // MenuBar_themeresources.xaml
  WinUIMenuBarHeight = 40;             // MenuBarHeight
  WinUIMenuBarItemMargin = 4;          // MenuBarItemMargin 4,4,4,4
  WinUIMenuBarItemPadding = 10;        // MenuBarItemButtonPadding 10,4,10,4
  WinUIMenuBarFlyoutGap = 1;           // flyout under the title (measured)

type
  /// <summary>WinUI 3 MenuBar.</summary>
  TCWSFMXMenuBar = class(TControl, ICWSFMXPaletteClient)
  private
    FMenu: TCWSFMXPopupMenu;
    FFillColor: TAlphaColor;
    FTextColor: TAlphaColor;
    FHot: Integer;
    FPressed: Integer;
    FOpen: Integer;
    FFocusIndex: Integer;
    FFocusVisual: Boolean;
    FPointerFocus: Boolean;
    FClosedIndex: Integer;
    FClosedTick: Cardinal;
    FOpenedByKeyboard: Boolean;
    FTimer: TTimer;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    procedure SetMenu(const Value: TCWSFMXPopupMenu);
    procedure SetFillColor(const Value: TAlphaColor);
    procedure SetTextColor(const Value: TAlphaColor);
    function GetPalette: TCWSFMXPalette;
    procedure TimerTick(Sender: TObject);
    procedure MenuNavigateOut(Sender: TObject; const ADirection: Integer);
    function NextEnabled(const AFrom, ADirection: Integer): Integer;
    procedure MenuClosed;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure Paint; override;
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
    /// <summary>Number of titles (visible top level items of Menu).</summary>
    function TitleCount: Integer;
    /// <summary>The menu item of title AIndex.</summary>
    function TitleItem(const AIndex: Integer): TMenuItem;
    /// <summary>Text of title AIndex without the '&amp;' marker.</summary>
    function TitleText(const AIndex: Integer): string;
    /// <summary>Rectangle of title AIndex (local coordinates).</summary>
    function TitleRect(const AIndex: Integer): TRectF;
    function TitleAt(const APoint: TPointF): Integer;
    /// <summary>Opens the menu of title AIndex (a command title runs its OnClick).</summary>
    procedure OpenMenu(const AIndex: Integer; const AKeyboard: Boolean = False);
    procedure CloseMenu;
    /// <summary>Index of the title whose menu is open, -1 when none is.</summary>
    property OpenIndex: Integer read FOpen;
    /// <summary>For tests: the title under the pointer and the pressed one.</summary>
    procedure SetTitleState(const AHot, APressed: Integer; const AFocusVisual: Boolean = False);
    property Palette: TCWSFMXPalette read GetPalette;
  published
    /// <summary>The menus: top level items are the titles.</summary>
    property Menu: TCWSFMXPopupMenu read FMenu write SetMenu;
    /// <summary>Background of the bar (Null = transparent, as in WinUI).</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor default TAlphaColors.Null;
    /// <summary>Text of the titles (Null = TextFillColorPrimary).</summary>
    property TextColor: TAlphaColor read FTextColor write SetTextColor default TAlphaColors.Null;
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
  System.SysUtils, System.Math, FMX.Graphics, FMX.Forms, CWSFMX.WinUI.Graphics;

const
  ReopenGuardMs = 300;      // a press that closed the menu must not reopen it
  TrackIntervalMs = 30;     // pointer tracking while a menu is open

type
  TMenuItemAccess = class(TMenuItem);

function StripAmpersand(const AText: string; out AAccel: Char): string;
var
  I: Integer;
begin
  AAccel := #0;
  Result := '';
  I := 1;
  while I <= Length(AText) do
  begin
    if (AText[I] = '&') and (I < Length(AText)) then
    begin
      Inc(I);
      if (AText[I] <> '&') and (AAccel = #0) then
        AAccel := AText[I];
    end;
    Result := Result + AText[I];
    Inc(I);
  end;
end;

{ TCWSFMXMenuBar }

constructor TCWSFMXMenuBar.Create(AOwner: TComponent);
begin
  inherited;
  FFillColor := TAlphaColors.Null;
  FTextColor := TAlphaColors.Null;
  FHot := -1;
  FPressed := -1;
  FOpen := -1;
  FFocusIndex := 0;
  FClosedIndex := -1;
  CanFocus := True;
  HitTest := True;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := TrackIntervalMs;
  FTimer.OnTimer := TimerTick;
end;

destructor TCWSFMXMenuBar.Destroy;
begin
  FTimer.Free;
  if FMenu <> nil then
  begin
    if FOpen >= 0 then
      FMenu.Close;
    FMenu.OnNavigateOut := nil;
    FMenu.RemoveFreeNotification(Self);
  end;
  inherited;
end;

function TCWSFMXMenuBar.GetDefaultSize: TSizeF;
begin
  Result := TSizeF.Create(300, WinUIMenuBarHeight);
end;

function TCWSFMXMenuBar.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXMenuBar.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXMenuBar.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXMenuBar.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXMenuBar.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FMenu) then
  begin
    FMenu := nil;
    FOpen := -1;
    FTimer.Enabled := False;
    if not (csDestroying in ComponentState) then
      Repaint;
  end;
end;

procedure TCWSFMXMenuBar.SetMenu(const Value: TCWSFMXPopupMenu);
begin
  if FMenu = Value then
    Exit;
  if FMenu <> nil then
  begin
    CloseMenu;
    FMenu.OnNavigateOut := nil;
    FMenu.RemoveFreeNotification(Self);
  end;
  FMenu := Value;
  if FMenu <> nil then
    FMenu.FreeNotification(Self);
  Repaint;
end;

procedure TCWSFMXMenuBar.SetFillColor(const Value: TAlphaColor);
begin
  if FFillColor <> Value then
  begin
    FFillColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXMenuBar.SetTextColor(const Value: TAlphaColor);
begin
  if FTextColor <> Value then
  begin
    FTextColor := Value;
    Repaint;
  end;
end;

function TCWSFMXMenuBar.TitleCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  if FMenu = nil then
    Exit;
  for I := 0 to FMenu.ItemsCount - 1 do
    if FMenu.Items[I].Visible and not FMenu.Items[I].IsSeparator then
      Inc(Result);
end;

function TCWSFMXMenuBar.TitleItem(const AIndex: Integer): TMenuItem;
var
  I, N: Integer;
begin
  Result := nil;
  if (FMenu = nil) or (AIndex < 0) then
    Exit;
  N := 0;
  for I := 0 to FMenu.ItemsCount - 1 do
    if FMenu.Items[I].Visible and not FMenu.Items[I].IsSeparator then
    begin
      if N = AIndex then
        Exit(FMenu.Items[I]);
      Inc(N);
    end;
end;

function TCWSFMXMenuBar.TitleText(const AIndex: Integer): string;
var
  Item: TMenuItem;
  Accel: Char;
begin
  Item := TitleItem(AIndex);
  if Item = nil then
    Exit('');
  Result := StripAmpersand(Item.Text, Accel);
end;

function TCWSFMXMenuBar.TitleRect(const AIndex: Integer): TRectF;
var
  I: Integer;
  X, W: Single;
  Family: string;
begin
  Family := WinUITextFontFamily;
  X := WinUIMenuBarItemMargin;
  Result := TRectF.Empty;
  for I := 0 to AIndex do
  begin
    // WinUI lays the text out on whole pixels.
    W := Ceil(MeasureWinUIText(TitleText(I), Family, WinUIControlFontSize, TFontWeight.Regular)) +
      2 * WinUIMenuBarItemPadding;
    if I = AIndex then
      Exit(TRectF.Create(X, WinUIMenuBarItemMargin, X + W, Height - WinUIMenuBarItemMargin));
    X := X + W + 2 * WinUIMenuBarItemMargin;
  end;
end;

function TCWSFMXMenuBar.TitleAt(const APoint: TPointF): Integer;
var
  I: Integer;
  R: TRectF;
begin
  for I := 0 to TitleCount - 1 do
  begin
    R := TitleRect(I);
    // The margins between titles belong to no title.
    if R.Contains(APoint) then
      Exit(I);
  end;
  Result := -1;
end;

function TCWSFMXMenuBar.NextEnabled(const AFrom, ADirection: Integer): Integer;
var
  N, I, K: Integer;
  Item: TMenuItem;
begin
  N := TitleCount;
  Result := -1;
  if N = 0 then
    Exit;
  I := AFrom;
  for K := 1 to N do
  begin
    I := (I + ADirection + N) mod N;
    Item := TitleItem(I);
    if (Item <> nil) and Item.Enabled then
      Exit(I);
  end;
end;

procedure TCWSFMXMenuBar.OpenMenu(const AIndex: Integer; const AKeyboard: Boolean);
var
  Item: TMenuItem;
  R: TRectF;
  P: TPointF;
  I: Integer;
  HasChildren: Boolean;
begin
  Item := TitleItem(AIndex);
  if (Item = nil) or not Item.Enabled or not AbsoluteEnabled or (csDesigning in ComponentState) then
    Exit;
  HasChildren := False;
  for I := 0 to Item.ItemsCount - 1 do
    if Item.Items[I].Visible then
    begin
      HasChildren := True;
      Break;
    end;
  if FOpen >= 0 then
  begin
    FOpen := -1;
    FMenu.Close;
  end;
  FFocusIndex := AIndex;
  if not HasChildren then
  begin
    // A title without a menu is a command.
    Repaint;
    TMenuItemAccess(Item).Click;
    Exit;
  end;
  R := TitleRect(AIndex);
  P := LocalToScreen(TPointF.Create(R.Left, R.Bottom + WinUIMenuBarFlyoutGap));
  FOpen := AIndex;
  FOpenedByKeyboard := AKeyboard;
  FMenu.OnNavigateOut := MenuNavigateOut;
  FMenu.PopupComponent := Self;
  Repaint;
  FMenu.PopupItem(Item, P.X, P.Y, AKeyboard);
  if FMenu.IsOpen then
    FTimer.Enabled := True
  else
  begin
    FOpen := -1;
    Repaint;
  end;
end;

procedure TCWSFMXMenuBar.CloseMenu;
begin
  if (FOpen >= 0) and (FMenu <> nil) then
  begin
    FMenu.Close;
    MenuClosed;
  end;
end;

procedure TCWSFMXMenuBar.MenuClosed;
begin
  FClosedIndex := FOpen;
  FClosedTick := TThread.GetTickCount;
  FOpen := -1;
  FPressed := -1;
  FTimer.Enabled := False;
  Repaint;
end;

procedure TCWSFMXMenuBar.MenuNavigateOut(Sender: TObject; const ADirection: Integer);
var
  Next: Integer;
begin
  if FOpen < 0 then
    Exit;
  Next := NextEnabled(FOpen, ADirection);
  if (Next >= 0) and (Next <> FOpen) then
  begin
    FFocusVisual := True;
    OpenMenu(Next, True);
  end;
end;

procedure TCWSFMXMenuBar.TimerTick(Sender: TObject);
var
  Mouse: TPointF;
  Index: Integer;
  Item: TMenuItem;
begin
  if (FMenu = nil) or not FMenu.IsOpen then
  begin
    MenuClosed;
    Exit;
  end;
  // While a menu is open the pointer over another title opens its menu.
  if (Scene = nil) or (Root = nil) then
    Exit;
  Mouse := ScreenToLocal(Screen.MousePos);
  Index := TitleAt(Mouse);
  if Index <> FHot then
  begin
    FHot := Index;
    Repaint;
  end;
  if (Index >= 0) and (Index <> FOpen) then
  begin
    Item := TitleItem(Index);
    if (Item <> nil) and Item.Enabled then
      OpenMenu(Index, False);
  end;
end;

procedure TCWSFMXMenuBar.SetTitleState(const AHot, APressed: Integer; const AFocusVisual: Boolean);
begin
  FHot := AHot;
  FPressed := APressed;
  FFocusVisual := AFocusVisual;
  if AFocusVisual and (APressed >= 0) then
    FFocusIndex := APressed;
  Repaint;
end;

procedure TCWSFMXMenuBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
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
  Index := TitleAt(TPointF.Create(X, Y));
  if Index < 0 then
    Exit;
  // The press that closed the open menu (the flyout closes on a press
  // outside it) must not open it again.
  if (Index = FClosedIndex) and (TThread.GetTickCount - FClosedTick < ReopenGuardMs) then
  begin
    FClosedIndex := -1;
    Exit;
  end;
  if Index = FOpen then
  begin
    CloseMenu;
    Exit;
  end;
  FPressed := Index;
  Repaint;
  OpenMenu(Index, False);
end;

procedure TCWSFMXMenuBar.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Index: Integer;
begin
  inherited;
  Index := TitleAt(TPointF.Create(X, Y));
  if Index <> FHot then
  begin
    FHot := Index;
    Repaint;
  end;
end;

procedure TCWSFMXMenuBar.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FPressed >= 0 then
  begin
    FPressed := -1;
    Repaint;
  end;
end;

procedure TCWSFMXMenuBar.DoMouseLeave;
begin
  inherited;
  if FHot >= 0 then
  begin
    FHot := -1;
    Repaint;
  end;
end;

procedure TCWSFMXMenuBar.DoEnter;
begin
  inherited;
  FFocusVisual := not FPointerFocus and LastInputWasKeyboard;
  if (FFocusIndex < 0) or (FFocusIndex >= TitleCount) then
    FFocusIndex := Max(0, NextEnabled(-1, 1));
  Repaint;
end;

procedure TCWSFMXMenuBar.DoExit;
begin
  inherited;
  Repaint;
end;

procedure TCWSFMXMenuBar.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  Next: Integer;
begin
  if Shift * [ssAlt, ssCtrl] = [] then
    case Key of
      vkLeft, vkRight:
        begin
          if Key = vkLeft then
            Next := NextEnabled(FFocusIndex, -1)
          else
            Next := NextEnabled(FFocusIndex, 1);
          if Next >= 0 then
            FFocusIndex := Next;
          FFocusVisual := True;
          Key := 0;
          Repaint;
          Exit;
        end;
      vkHome, vkEnd:
        begin
          if Key = vkHome then
            Next := NextEnabled(-1, 1)
          else
            Next := NextEnabled(TitleCount, -1);
          if Next >= 0 then
            FFocusIndex := Next;
          FFocusVisual := True;
          Key := 0;
          Repaint;
          Exit;
        end;
      vkReturn, vkDown, vkSpace:
        begin
          FFocusVisual := True;
          Key := 0;
          KeyChar := #0;
          OpenMenu(FFocusIndex, True);
          Exit;
        end;
    end;
  if (KeyChar = ' ') and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    KeyChar := #0;
    OpenMenu(FFocusIndex, True);
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXMenuBar.DialogKey(var Key: Word; Shift: TShiftState);
var
  I: Integer;
  Accel: Char;
  Item: TMenuItem;
begin
  // Alt + access key opens the menu from anywhere in the form.
  if (Shift * [ssAlt, ssCtrl] = [ssAlt]) and AbsoluteEnabled and ParentedVisible and
    (((Key >= Ord('A')) and (Key <= Ord('Z'))) or ((Key >= Ord('0')) and (Key <= Ord('9')))) then
    for I := 0 to TitleCount - 1 do
    begin
      Item := TitleItem(I);
      StripAmpersand(Item.Text, Accel);
      if (Accel <> #0) and (UpCase(Accel) = Char(Key)) and Item.Enabled then
      begin
        Key := 0;
        FFocusVisual := True;
        OpenMenu(I, True);
        Exit;
      end;
    end;
  inherited;
end;

procedure TCWSFMXMenuBar.Paint;
var
  Pal: TCWSFMXPalette;
  I, N: Integer;
  R: TRectF;
  Back, Fore: TAlphaColor;
  Item: TMenuItem;
  Family: string;
begin
  Pal := Palette;
  if TAlphaColorRec(FFillColor).A > 0 then
    FillRoundRect(Canvas, LocalRect, 0, FFillColor, AbsoluteOpacity);
  Family := WinUITextFontFamily;
  N := TitleCount;
  if (N = 0) and (csDesigning in ComponentState) then
  begin
    DrawWinUIText(Canvas, LocalRect, '(Menu)', Family, WinUIControlFontSize, TFontWeight.Regular,
      Pal.TextFillTertiary, AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
    Exit;
  end;
  for I := 0 to N - 1 do
  begin
    Item := TitleItem(I);
    R := TitleRect(I);
    if (I = FOpen) or (I = FPressed) then
      Back := Pal.SubtleFillTertiary
    else if I = FHot then
      Back := Pal.SubtleFillSecondary
    else
      Back := TAlphaColors.Null;
    if not Item.Enabled or not AbsoluteEnabled then
    begin
      Back := TAlphaColors.Null;
      Fore := Pal.TextFillDisabled;
    end
    else if TAlphaColorRec(FTextColor).A > 0 then
      Fore := FTextColor
    else
      Fore := Pal.TextFillPrimary;
    if TAlphaColorRec(Back).A > 0 then
      FillRoundRect(Canvas, R, WinUIControlCornerRadius, Back, AbsoluteOpacity);
    DrawWinUIText(Canvas, R, TitleText(I), Family, WinUIControlFontSize, TFontWeight.Regular, Fore,
      AbsoluteOpacity, TTextAlign.Center, TTextAlign.Center);
    // Keyboard focus: the system focus visual 3 px outside the title (FocusVisualMargin -3).
    if IsFocused and FFocusVisual and (I = FFocusIndex) then
    begin
      R.Inflate(3, 3);
      DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius + 3),
        TRectF.Create(WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness,
        WinUIFocusStrokeOuterThickness, WinUIFocusStrokeOuterThickness), TAlphaColors.Null,
        Pal.FocusStrokeOuter, AbsoluteOpacity);
      R.Inflate(-WinUIFocusStrokeOuterThickness, -WinUIFocusStrokeOuterThickness);
      DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius + 1),
        TRectF.Create(WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness,
        WinUIFocusStrokeInnerThickness, WinUIFocusStrokeInnerThickness), TAlphaColors.Null,
        Pal.FocusStrokeInner, AbsoluteOpacity);
    end;
  end;
end;

end.
