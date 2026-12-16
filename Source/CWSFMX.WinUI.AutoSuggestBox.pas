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

unit CWSFMX.WinUI.AutoSuggestBox;

{ WinUI 3 AutoSuggestBox: a TCWSFMXTextBox with a list of suggestions under
  it (the themed list popup of the ComboBox, opened adjacent to the box).

  - While the user types, OnTextChanged fires; the suggestions come from
    Items filtered by the text (AutoFilter, contains, case-insensitive) or
    from the application, which fills Suggestions in OnTextChanged
    (AutoFilter False). The list opens while there are suggestions and the
    box has the focus; typing goes on with the list open.
  - Up / Down move through the suggestions, Enter on one or a click chooses
    it: the text becomes the suggestion, OnSuggestionChosen and then
    OnQuerySubmitted fire. Enter with no suggestion highlighted submits the
    text (ChosenIndex -1). Escape closes the list.
  - ShowQueryButton shows the query button (QueryIcon "Find", E721) instead
    of the clear button; a click on it submits the text. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Forms,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.TextBox
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.ListPopup.Win{$ENDIF};

const
  WinUIAutoSuggestListMaxHeight = 374;   // AutoSuggestListMaxHeight (generic.xaml)

type
  TCWSFMXSuggestionChosenEvent = procedure(Sender: TObject; const AIndex: Integer) of object;
  TCWSFMXQuerySubmittedEvent = procedure(Sender: TObject; const AQueryText: string;
    const AChosenIndex: Integer) of object;

  /// <summary>WinUI 3 AutoSuggestBox.</summary>
  TCWSFMXAutoSuggestBox = class(TCWSFMXTextBox)
  private
    FItems: TStrings;
    FSuggestions: TStrings;
    FAutoFilter: Boolean;
    FShowQueryButton: Boolean;
    FMaxSuggestionListHeight: Single;
    FMaxSuggestionCount: Integer;
    FUpdating: Boolean;
    {$IFDEF MSWINDOWS}
    FPopup: TCWSFMXListPopupWin;
    {$ENDIF}
    FOnTextChanged: TNotifyEvent;
    FOnSuggestionChosen: TCWSFMXSuggestionChosenEvent;
    FOnQuerySubmitted: TCWSFMXQuerySubmittedEvent;
    procedure SetItems(const AValue: TStrings);
    procedure SetSuggestions(const AValue: TStrings);
    procedure SetShowQueryButton(const AValue: Boolean);
    function IsMaxListHeightStored: Boolean;
    procedure SuggestionsChanged(Sender: TObject);
    function BoxScreenRect: TRect;
    {$IFDEF MSWINDOWS}
    procedure PopupSelect(const AIndex: Integer);
    procedure PopupClosed(Sender: TObject);
    {$ENDIF}
  protected
    function InnerButtonVisible: Boolean; override;
    function InnerButtonGlyph: string; override;
    procedure InnerButtonUp(const AInside: Boolean); override;
    procedure DoChangeTracking; override;
    /// <summary>Fills Suggestions from Items (AutoFilter).</summary>
    procedure FilterItems; virtual;
    procedure Submit(const AChosenIndex: Integer); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure EditFocusChanged(const AFocused: Boolean); override;
    procedure EditDialogKey(var Key: Word; Shift: TShiftState); override;
    procedure EditKeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    /// <summary>Opens the list (when there are suggestions) or refreshes it.</summary>
    procedure ShowSuggestions;
    procedure HideSuggestions;
    function SuggestionsOpen: Boolean;
  published
    /// <summary>Source of the built-in filter (AutoFilter).</summary>
    property Items: TStrings read FItems write SetItems;
    /// <summary>The suggestions shown; filled from Items with AutoFilter, or
    /// by the application in OnTextChanged.</summary>
    property Suggestions: TStrings read FSuggestions write SetSuggestions stored False;
    property AutoFilter: Boolean read FAutoFilter write FAutoFilter default True;
    property ShowQueryButton: Boolean read FShowQueryButton write SetShowQueryButton default False;
    /// <summary>Highest the list grows before it scrolls; it also never
    /// grows past the screen edge under (or over) the box.</summary>
    property MaxSuggestionListHeight: Single read FMaxSuggestionListHeight
      write FMaxSuggestionListHeight stored IsMaxListHeightStored nodefault;
    /// <summary>Most suggestions shown at once before the list scrolls
    /// (the same count at every DPI scale). 0 = the list is limited by
    /// MaxSuggestionListHeight instead; a count replaces that limit.</summary>
    property MaxSuggestionCount: Integer read FMaxSuggestionCount write FMaxSuggestionCount default 0;
    /// <summary>The user changed the text (not fired for programmatic changes).</summary>
    property OnTextChanged: TNotifyEvent read FOnTextChanged write FOnTextChanged;
    property OnSuggestionChosen: TCWSFMXSuggestionChosenEvent read FOnSuggestionChosen
      write FOnSuggestionChosen;
    property OnQuerySubmitted: TCWSFMXQuerySubmittedEvent read FOnQuerySubmitted
      write FOnQuerySubmitted;
  end;

implementation

uses
  System.SysUtils
  {$IFDEF MSWINDOWS}, Winapi.Windows, FMX.Platform.Win{$ENDIF};

const
  GlyphFind = #$E721;

{ TCWSFMXAutoSuggestBox }

constructor TCWSFMXAutoSuggestBox.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TStringList.Create;
  FSuggestions := TStringList.Create;
  TStringList(FSuggestions).OnChange := SuggestionsChanged;
  FAutoFilter := True;
  FMaxSuggestionListHeight := WinUIAutoSuggestListMaxHeight;
end;

destructor TCWSFMXAutoSuggestBox.Destroy;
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
  FSuggestions.Free;
  FItems.Free;
  inherited;
end;

procedure TCWSFMXAutoSuggestBox.SetItems(const AValue: TStrings);
begin
  FItems.Assign(AValue);
end;

procedure TCWSFMXAutoSuggestBox.SetSuggestions(const AValue: TStrings);
begin
  FSuggestions.Assign(AValue);
end;

procedure TCWSFMXAutoSuggestBox.SetShowQueryButton(const AValue: Boolean);
begin
  if FShowQueryButton <> AValue then
  begin
    FShowQueryButton := AValue;
    LayoutEdit;
    Repaint;
  end;
end;

function TCWSFMXAutoSuggestBox.IsMaxListHeightStored: Boolean;
begin
  Result := FMaxSuggestionListHeight <> WinUIAutoSuggestListMaxHeight;
end;

function TCWSFMXAutoSuggestBox.InnerButtonVisible: Boolean;
begin
  if FShowQueryButton then
    Result := Enabled
  else
    Result := inherited InnerButtonVisible;
end;

function TCWSFMXAutoSuggestBox.InnerButtonGlyph: string;
begin
  if FShowQueryButton then
    Result := GlyphFind
  else
    Result := inherited InnerButtonGlyph;
end;

procedure TCWSFMXAutoSuggestBox.InnerButtonUp(const AInside: Boolean);
begin
  if FShowQueryButton then
  begin
    if AInside then
    begin
      HideSuggestions;
      Submit(-1);
    end;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXAutoSuggestBox.FilterItems;
var
  Needle: string;
  I: Integer;
begin
  Needle := Trim(Text).ToLower;
  FSuggestions.BeginUpdate;
  try
    FSuggestions.Clear;
    if Needle <> '' then
      for I := 0 to FItems.Count - 1 do
        if FItems[I].ToLower.Contains(Needle) then
          FSuggestions.Add(FItems[I]);
  finally
    FSuggestions.EndUpdate;
  end;
end;

procedure TCWSFMXAutoSuggestBox.DoChangeTracking;
begin
  inherited;
  if FUpdating or (csLoading in ComponentState) then
    Exit;
  // Only typing changes the suggestions (TextChangeReason UserInput).
  if (Edit = nil) or not Edit.IsFocused then
    Exit;
  FUpdating := True;
  try
    if FAutoFilter then
      FilterItems;
    if Assigned(FOnTextChanged) then
      FOnTextChanged(Self);
  finally
    FUpdating := False;
  end;
  ShowSuggestions;
end;

procedure TCWSFMXAutoSuggestBox.SuggestionsChanged(Sender: TObject);
begin
  // Suggestions set by the application in OnTextChanged refresh the list there.
  if not FUpdating and (Edit <> nil) and Edit.IsFocused then
    ShowSuggestions;
end;

function TCWSFMXAutoSuggestBox.BoxScreenRect: TRect;
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Wnd: HWND;
  R: TRectF;
  TopLeft, BottomRight: TPointF;
  Scale: Single;
  P1, P2: TPoint;
{$ENDIF}
begin
  Result := TRect.Empty;
  {$IFDEF MSWINDOWS}
  if not (Root is TCommonCustomForm) then
    Exit;
  Form := TCommonCustomForm(Root);
  if Form.Handle = nil then
    Exit;
  Wnd := FormToHWND(Form);
  R := FrameRect;
  TopLeft := LocalToAbsolute(R.TopLeft);
  BottomRight := LocalToAbsolute(R.BottomRight);
  Scale := Form.Handle.Scale;
  P1 := TPoint.Create(Round(TopLeft.X * Scale), Round(TopLeft.Y * Scale));
  P2 := TPoint.Create(Round(BottomRight.X * Scale), Round(BottomRight.Y * Scale));
  Winapi.Windows.ClientToScreen(Wnd, P1);
  Winapi.Windows.ClientToScreen(Wnd, P2);
  Result := TRect.Create(P1, P2);
  {$ENDIF}
end;

procedure TCWSFMXAutoSuggestBox.ShowSuggestions;
{$IFDEF MSWINDOWS}
var
  Form: TCommonCustomForm;
  Box: TRect;
  Strings: TArray<string>;
  I: Integer;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if (FSuggestions.Count = 0) or not Enabled or not (Root is TCommonCustomForm) then
  begin
    HideSuggestions;
    Exit;
  end;
  Form := TCommonCustomForm(Root);
  if Form.Handle = nil then
    Exit;
  Box := BoxScreenRect;
  if Box.IsEmpty then
    Exit;
  SetLength(Strings, FSuggestions.Count);
  for I := 0 to FSuggestions.Count - 1 do
    Strings[I] := FSuggestions[I];
  if FPopup = nil then
    FPopup := TCWSFMXListPopupWin.Create;
  FPopup.OnSelect := PopupSelect;
  FPopup.OnClosed := PopupClosed;
  FPopup.TypingMode := True;
  if FMaxSuggestionCount > 0 then
  begin
    FPopup.MaxListHeight := 0;
    FPopup.MaxVisibleItems := FMaxSuggestionCount;
  end
  else
  begin
    FPopup.MaxListHeight := FMaxSuggestionListHeight;
    FPopup.MaxVisibleItems := 0;
  end;
  // The list opens under the box (over it when the screen has no room).
  FPopup.Popup(FormToHWND(Form), Strings, -1, TCWSFMXListPopupStyle.FromPalette(Palette), Box, True);
  {$ENDIF}
end;

procedure TCWSFMXAutoSuggestBox.HideSuggestions;
begin
  {$IFDEF MSWINDOWS}
  if (FPopup <> nil) and FPopup.Visible then
    FPopup.Close;
  {$ENDIF}
end;

function TCWSFMXAutoSuggestBox.SuggestionsOpen: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := (FPopup <> nil) and FPopup.Visible;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
procedure TCWSFMXAutoSuggestBox.PopupSelect(const AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= FSuggestions.Count) then
    Exit;
  FUpdating := True;
  try
    Text := FSuggestions[AIndex];
    if Edit <> nil then
      Edit.SelStart := Length(Text);
  finally
    FUpdating := False;
  end;
  if Assigned(FOnSuggestionChosen) then
    FOnSuggestionChosen(Self, AIndex);
  Submit(AIndex);
end;

procedure TCWSFMXAutoSuggestBox.PopupClosed(Sender: TObject);
begin
  Repaint;
end;
{$ENDIF}

procedure TCWSFMXAutoSuggestBox.Submit(const AChosenIndex: Integer);
begin
  if Assigned(FOnQuerySubmitted) then
    FOnQuerySubmitted(Self, Text, AChosenIndex);
end;

procedure TCWSFMXAutoSuggestBox.EditKeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  {$IFDEF MSWINDOWS}
  // Normally the keyboard hook of the list takes these; a key that reached
  // the box anyway (a posted message) is passed to the open list.
  if (FPopup <> nil) and (Shift * [ssAlt, ssCtrl] = []) and FPopup.OwnerKey(Key) then
  begin
    Key := 0;
    Exit;
  end;
  {$ENDIF}
  inherited;
end;

procedure TCWSFMXAutoSuggestBox.EditDialogKey(var Key: Word; Shift: TShiftState);
begin
  {$IFDEF MSWINDOWS}
  if (FPopup <> nil) and (Shift = []) and ((Key = vkReturn) or (Key = vkEscape)) and FPopup.OwnerKey(Key) then
  begin
    Key := 0;
    Exit;
  end;
  {$ENDIF}
  if (Key = vkReturn) and (Shift = []) then
  begin
    // Enter that reached the box: no suggestion was highlighted.
    HideSuggestions;
    Submit(-1);
    Key := 0;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXAutoSuggestBox.EditFocusChanged(const AFocused: Boolean);
begin
  inherited;
  if not AFocused then
    HideSuggestions;
end;

end.
