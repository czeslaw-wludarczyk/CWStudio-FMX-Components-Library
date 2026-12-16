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
unit CWSFMX.WinUI.GridFlyout;

{ Items of a grid flyout (color swatches and / or icons) and the flyout that
  shows them under a control: the Flyout + GridView of the color SplitButton
  of WinUI Gallery. Used by TCWSFMXSplitButton (GridItems). }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Icon
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.GridPopup.Win{$ENDIF};

const
  WinUIGridDefaultColumns = 3;      // ItemsWrapGrid MaximumRowsOrColumns of the Gallery sample
  WinUIGridDefaultItemSize = 32;    // SwatchSize of the Gallery sample
  WinUIGridDefaultIconSize = 20;

type
  /// <summary>One cell of a grid flyout: a color swatch, an icon, or an icon on a swatch.</summary>
  TCWSFMXGridItem = class(TCollectionItem)
  private
    FText: string;
    FColor: TAlphaColor;
    FIconColor: TAlphaColor;
    FIcon: TCWSFMXIcon;
    FEnabled: Boolean;
    FTag: NativeInt;
    procedure SetText(const Value: string);
    procedure SetColor(const Value: TAlphaColor);
    procedure SetIconColor(const Value: TAlphaColor);
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetEnabled(const Value: Boolean);
    procedure IconChanged(Sender: TObject);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
  published
    /// <summary>Name of the item (hint, accessibility, editor).</summary>
    property Text: string read FText write SetText;
    /// <summary>Swatch color; Null = no swatch (an icon only).</summary>
    property Color: TAlphaColor read FColor write SetColor default TAlphaColors.Null;
    /// <summary>Icon drawn on the cell (over the swatch when both are set).</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Color of the icon; Null = the text color of the theme.</summary>
    property IconColor: TAlphaColor read FIconColor write SetIconColor default TAlphaColors.Null;
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  TCWSFMXGridItems = class(TOwnedCollection)
  private
    FOnChange: TNotifyEvent;
    function GetItem(Index: Integer): TCWSFMXGridItem;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(const AOwner: TPersistent);
    function Add: TCWSFMXGridItem;
    /// <summary>Adds a color swatch.</summary>
    function AddColor(const AColor: TAlphaColor; const AText: string = ''): TCWSFMXGridItem;
    /// <summary>Adds an icon (a glyph of AFontFamily, empty = Segoe Fluent Icons).</summary>
    function AddGlyph(const AGlyph: string; const AText: string = ''; const AFontFamily: string = ''): TCWSFMXGridItem;
    property Items[Index: Integer]: TCWSFMXGridItem read GetItem; default;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TCWSFMXGridItemEvent = procedure(Sender: TObject; const AIndex: Integer) of object;

  /// <summary>The grid items shown under a control (Placement BottomEdgeAlignedLeft).</summary>
  TCWSFMXGridFlyout = class
  private
    FOwner: TControl;
    FOnClosed: TNotifyEvent;
    FOnSelect: TCWSFMXGridItemEvent;
    {$IFDEF MSWINDOWS}
    FPopup: TCWSFMXGridPopupWin;
    procedure PopupSelect(const AIndex: Integer);
    procedure PopupClosed(Sender: TObject);
    {$ENDIF}
  public
    constructor Create(const AOwner: TControl);
    destructor Destroy; override;
    /// <summary>Opens AItems under the owner control in the look of APalette.</summary>
    procedure Show(const AItems: TCWSFMXGridItems; const AColumns: Integer; const AItemSize, AIconSize: Single;
      const ASelected: Integer; const APalette: TCWSFMXPalette; const AKeyboard: Boolean);
    procedure Close;
    function IsOpen: Boolean;
    /// <summary>True once right after the flyout was closed by a click on its owner.</summary>
    function JustClosed: Boolean;
    /// <summary>Cell with the keyboard focus (-1 when closed). For tests.</summary>
    function FocusIndex: Integer;
    /// <summary>Hands a key of the owner control to the open flyout; True = handled.</summary>
    function HandleKey(const AKey: Word): Boolean;
    property OnSelect: TCWSFMXGridItemEvent read FOnSelect write FOnSelect;
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
  end;

implementation

uses
  System.SysUtils, System.Math, FMX.Forms
  {$IFDEF MSWINDOWS}, Winapi.Windows, FMX.Platform.Win, CWSFMX.WinUI.WindowChrome{$ENDIF};

const
  // Gap between the control and its flyout (FlyoutPresenter margin).
  GridFlyoutGap = 4;

{ TCWSFMXGridItem }

constructor TCWSFMXGridItem.Create(Collection: TCollection);
begin
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  FColor := TAlphaColors.Null;
  FIconColor := TAlphaColors.Null;
  FEnabled := True;
  inherited;
end;

destructor TCWSFMXGridItem.Destroy;
begin
  inherited;
  FIcon.Free;
end;

procedure TCWSFMXGridItem.Assign(Source: TPersistent);
begin
  if Source is TCWSFMXGridItem then
  begin
    FText := TCWSFMXGridItem(Source).Text;
    FColor := TCWSFMXGridItem(Source).Color;
    FIconColor := TCWSFMXGridItem(Source).IconColor;
    FEnabled := TCWSFMXGridItem(Source).Enabled;
    FTag := TCWSFMXGridItem(Source).Tag;
    FIcon.Assign(TCWSFMXGridItem(Source).Icon);
    Changed(False);
  end
  else
    inherited;
end;

function TCWSFMXGridItem.GetDisplayName: string;
begin
  if FText <> '' then
    Result := FText
  else if FColor <> TAlphaColors.Null then
    Result := '#' + IntToHex(FColor, 8)
  else if FIcon.HasGlyph then
    Result := 'Glyph ' + IntToHex(Ord(FIcon.Glyph[1]), 4)
  else
    Result := inherited GetDisplayName;
end;

procedure TCWSFMXGridItem.IconChanged(Sender: TObject);
begin
  Changed(False);
end;

procedure TCWSFMXGridItem.SetText(const Value: string);
begin
  if FText <> Value then
  begin
    FText := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXGridItem.SetColor(const Value: TAlphaColor);
begin
  if FColor <> Value then
  begin
    FColor := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXGridItem.SetIconColor(const Value: TAlphaColor);
begin
  if FIconColor <> Value then
  begin
    FIconColor := Value;
    Changed(False);
  end;
end;

procedure TCWSFMXGridItem.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXGridItem.SetEnabled(const Value: Boolean);
begin
  if FEnabled <> Value then
  begin
    FEnabled := Value;
    Changed(False);
  end;
end;

{ TCWSFMXGridItems }

constructor TCWSFMXGridItems.Create(const AOwner: TPersistent);
begin
  inherited Create(AOwner, TCWSFMXGridItem);
end;

function TCWSFMXGridItems.GetItem(Index: Integer): TCWSFMXGridItem;
begin
  Result := TCWSFMXGridItem(inherited GetItem(Index));
end;

function TCWSFMXGridItems.Add: TCWSFMXGridItem;
begin
  Result := TCWSFMXGridItem(inherited Add);
end;

function TCWSFMXGridItems.AddColor(const AColor: TAlphaColor; const AText: string): TCWSFMXGridItem;
begin
  Result := Add;
  Result.Color := AColor;
  Result.Text := AText;
end;

function TCWSFMXGridItems.AddGlyph(const AGlyph, AText, AFontFamily: string): TCWSFMXGridItem;
begin
  Result := Add;
  Result.Icon.Glyph := AGlyph;
  Result.Icon.FontFamily := AFontFamily;
  Result.Text := AText;
end;

procedure TCWSFMXGridItems.Update(Item: TCollectionItem);
begin
  inherited;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

{ TCWSFMXGridFlyout }

constructor TCWSFMXGridFlyout.Create(const AOwner: TControl);
begin
  inherited Create;
  FOwner := AOwner;
end;

destructor TCWSFMXGridFlyout.Destroy;
begin
  {$IFDEF MSWINDOWS}
  FPopup.Free;
  {$ENDIF}
  inherited;
end;

procedure TCWSFMXGridFlyout.Close;
begin
  {$IFDEF MSWINDOWS}
  if FPopup <> nil then
    FPopup.Close;
  {$ENDIF}
end;

function TCWSFMXGridFlyout.IsOpen: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function TCWSFMXGridFlyout.JustClosed: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.JustClosed;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function TCWSFMXGridFlyout.HandleKey(const AKey: Word): Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.OwnerKey(AKey);
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function TCWSFMXGridFlyout.FocusIndex: Integer;
begin
  Result := -1;
  {$IFDEF MSWINDOWS}
  if IsOpen then
    Result := FPopup.Focus;
  {$ENDIF}
end;

procedure TCWSFMXGridFlyout.Show(const AItems: TCWSFMXGridItems; const AColumns: Integer;
  const AItemSize, AIconSize: Single; const ASelected: Integer; const APalette: TCWSFMXPalette;
  const AKeyboard: Boolean);
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Wnd: HWND;
  Cells: TArray<TCWSFMXGridCell>;
  Item: TCWSFMXGridItem;
  Style: TCWSFMXGridStyle;
  P: TPointF;
  Pt: TPoint;
  Scale: Single;
  I: Integer;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if (AItems = nil) or (AItems.Count = 0) or not (FOwner.Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(FOwner.Root);
  if Form.Handle = nil then
    Exit;
  Wnd := FormToHWND(Form);

  SetLength(Cells, AItems.Count);
  for I := 0 to AItems.Count - 1 do
  begin
    Item := AItems[I];
    Cells[I] := Default(TCWSFMXGridCell);
    Cells[I].Color := Item.Color;
    Cells[I].IconColor := Item.IconColor;
    Cells[I].Enabled := Item.Enabled;
    Cells[I].IconOffset := Item.Icon.OffsetRect(TRectF.Empty).TopLeft;
    if Item.Icon.HasGlyph then
    begin
      Cells[I].Glyph := Item.Icon.Glyph;
      Cells[I].AccentGlyph := Item.Icon.AccentGlyph;
      Cells[I].GlyphFamily := Item.Icon.FontFamily;
    end
    else if Item.Icon.HasPath then
    begin
      Cells[I].IconPath := Item.Icon.Path;
      Cells[I].AccentIconPath := Item.Icon.AccentPath;
      Cells[I].IconViewBox := Item.Icon.ViewBoxRect;
    end;
  end;

  Style := Default(TCWSFMXGridStyle);
  Style.Menu := TCWSFMXMenuStyle.FromPalette(APalette);
  Style.Columns := Max(1, AColumns);
  Style.ItemSize := Max(8, AItemSize);
  Style.IconSize := Max(4, AIconSize);
  Style.Selected := ASelected;
  Style.SelectedBackground := APalette.SubtleFillTertiary;
  Style.SelectedHoverBackground := APalette.SubtleFillSecondary;
  Style.SelectedRing := APalette.AccentFillDefault;
  Style.SelectedInnerRing := APalette.ControlSolidFillDefault;
  Style.Icon := APalette.TextFillPrimary;
  Style.DisabledIcon := APalette.TextFillDisabled;
  Style.FocusOuter := APalette.FocusStrokeOuter;
  Style.FocusInner := APalette.FocusStrokeInner;

  // Placement BottomEdgeAlignedLeft.
  P := FOwner.LocalToAbsolute(TPointF.Create(0, FOwner.Height + GridFlyoutGap));
  Scale := Form.Handle.Scale;
  Pt := TPoint.Create(Round(P.X * Scale), Round(P.Y * Scale));
  Winapi.Windows.ClientToScreen(Wnd, Pt);

  if FPopup = nil then
    FPopup := TCWSFMXGridPopupWin.Create;
  FPopup.Close;
  FPopup.OnSelect := PopupSelect;
  FPopup.OnClosed := PopupClosed;
  FPopup.Popup(Wnd, Cells, Style, Pt, AKeyboard);
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
procedure TCWSFMXGridFlyout.PopupSelect(const AIndex: Integer);
begin
  if Assigned(FOnSelect) then
    FOnSelect(FOwner, AIndex);
end;

procedure TCWSFMXGridFlyout.PopupClosed(Sender: TObject);
begin
  if Assigned(FOnClosed) then
    FOnClosed(Self);
end;
{$ENDIF}

end.
