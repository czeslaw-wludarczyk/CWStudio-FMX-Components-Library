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

unit CWSFMX.WinUI.DialogForm;

{ TCWSFMXDialogForm - a ContentDialog designed as a form of its own.

  File > New > Other > CWStudio > WinUI 3 FMX Dialog creates a descendant.
  Design it like any form. In the designer the form looks like the open
  dialog: the client area is the dialog card (the form width is the card
  width), with the title, the text and the buttons painted in it, and the
  controls dropped on it go into the content area between them (Padding,
  set by the form, not stored). PreviewTheme picks the light or dark look of
  the preview. Title, Content, the button texts, DefaultButton and the
  colors are published properties of the form, so they are set in the
  Object Inspector.

  The form itself is never shown. Execute / ExecuteAsync move its controls
  into a TCWSFMXContentDialog on the calling form: smoke layer, card,
  animations, Tab / Esc / Enter, exactly as a TCWSFMXContentDialog. After the
  dialog closes the controls go back to the form, so their values can be read
  and the same instance can be shown again.

    procedure TMainForm.SignInClick(Sender: TObject);
    var
      Dlg: TSignInDialog;
    begin
      Dlg := TSignInDialog.Create(Self);
      try
        if Dlg.Execute(Self) = cdrPrimary then
          SignIn(Dlg.UserBox.Text, Dlg.PasswordBox.Text);
      finally
        Dlg.Free;
      end;
    end;

  The card is at most 548 dp wide, like in WinUI. For a wider dialog set
  MaxWidth (e.g. 880) and make the form that wide.

  ExecuteAsync returns at once and calls the handler after the dialog
  closed; with FreeOnClose the form frees itself after the handler.

  OnPrimaryButtonClick / OnSecondaryButtonClick / OnCloseButtonClick can keep
  the dialog open (ACancel := True), e.g. to validate the input. }

interface

uses
  System.Classes, System.SysUtils, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Layouts, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.ContentDialog;

type
  TCWSFMXDialogFormButtonClickEvent = TCWSFMXContentDialogButtonClickEvent;

  TCWSFMXDialogForm = class(TForm, ICWSFMXPaletteSource)
  private
    FDialog: TCWSFMXContentDialog;
    FContentHost: TLayout;
    FFreeOnClose: Boolean;
    FPreviewTheme: TCWSFMXTheme;
    FUpdatingPadding: Boolean;
    FPaintPreview: Boolean;
    FOnPrimaryButtonClick: TCWSFMXDialogFormButtonClickEvent;
    FOnSecondaryButtonClick: TCWSFMXDialogFormButtonClickEvent;
    FOnCloseButtonClick: TCWSFMXDialogFormButtonClickEvent;
    FOnDialogOpened: TNotifyEvent;
    FOnDialogClosing: TCWSFMXContentDialogClosingEvent;
    FOnDialogClosed: TCWSFMXContentDialogClosedEvent;
    procedure SetPreviewTheme(const Value: TCWSFMXTheme);
    procedure Changed;
    procedure UpdateContentPadding;
    { ICWSFMXPaletteSource }
    function GetPalette: TCWSFMXPalette;
    function GetTitle: string;
    procedure SetTitle(const Value: string);
    function GetContent: string;
    procedure SetContent(const Value: string);
    function GetButtonText(const AIndex: Integer): string;
    procedure SetButtonText(const AIndex: Integer; const Value: string);
    function GetDefaultButton: TCWSFMXContentDialogButton;
    procedure SetDefaultButton(const Value: TCWSFMXContentDialogButton);
    function GetButtonEnabled(const AIndex: Integer): Boolean;
    procedure SetButtonEnabled(const AIndex: Integer; const Value: Boolean);
    function GetFullSizeDesired: Boolean;
    procedure SetFullSizeDesired(const Value: Boolean);
    function GetMaxWidth: Integer;
    procedure SetMaxWidth(const Value: Integer);
    function GetAnimations: Boolean;
    procedure SetAnimations(const Value: Boolean);
    function GetColor(const AIndex: Integer): TAlphaColor;
    procedure SetColor(const AIndex: Integer; const Value: TAlphaColor);
    function GetResult: TCWSFMXContentDialogResult;
    procedure DialogPrimaryClick(Sender: TObject; var ACancel: Boolean);
    procedure DialogSecondaryClick(Sender: TObject; var ACancel: Boolean);
    procedure DialogCloseClick(Sender: TObject; var ACancel: Boolean);
    procedure DialogOpened(Sender: TObject);
    procedure DialogClosing(Sender: TObject; const AResult: TCWSFMXContentDialogResult;
      var ACancel: Boolean);
    procedure DialogClosed(Sender: TObject; const AResult: TCWSFMXContentDialogResult);
    procedure InitDialog;
    procedure PrepareContent;
    function HostForm(const AForm: TCommonCustomForm): TCommonCustomForm;
  protected
    procedure GetDeltaStreams(Proc: TGetStreamProc); override;
    procedure Loaded; override;
    procedure Resize; override;
    procedure DoPaint(const Canvas: TCanvas; const ARect: TRectF); override;
  public
    constructor Create(AOwner: TComponent); override;
    constructor CreateNew(AOwner: TComponent; Dummy: NativeInt = 0); override;
    destructor Destroy; override;
    /// <summary>Shows the dialog on AForm and waits until it closes (desktop
    /// only). AForm = nil: the owner form, else the active form.</summary>
    function Execute(const AForm: TCommonCustomForm = nil): TCWSFMXContentDialogResult;
    /// <summary>Shows the dialog on AForm and returns at once; AOnResult runs
    /// after the dialog closed.</summary>
    procedure ExecuteAsync(const AForm: TCommonCustomForm = nil;
      const AOnResult: TCWSFMXContentDialogResultProc = nil);
    /// <summary>Closes the open dialog with cdrNone (OnDialogClosing can stop it).</summary>
    procedure HideDialog;
    /// <summary>Presses one of the buttons from code.</summary>
    procedure InvokeButton(const AButton: TCWSFMXContentDialogButton);
    function IsDialogOpen: Boolean;
    /// <summary>The ContentDialog that shows this form's content.</summary>
    property Dialog: TCWSFMXContentDialog read FDialog;
    /// <summary>Result of the last Execute / ExecuteAsync.</summary>
    property DialogResult: TCWSFMXContentDialogResult read GetResult;
    /// <summary>ExecuteAsync: the form frees itself (Release) after the handler.</summary>
    property FreeOnClose: Boolean read FFreeOnClose write FFreeOnClose;
    /// <summary>Paints the design-time look (the dialog card) at run time too,
    /// when the form itself is shown. For tests and screenshots.</summary>
    property PaintPreview: Boolean read FPaintPreview write FPaintPreview;
  published
    /// <summary>Set by the form: the content area of the dialog card.</summary>
    property Padding stored False;
    /// <summary>Light or dark look of the design-time preview (the dialog
    /// itself follows the form it is shown on).</summary>
    property PreviewTheme: TCWSFMXTheme read FPreviewTheme write SetPreviewTheme default wtSystem;
    property Title: string read GetTitle write SetTitle;
    property Content: string read GetContent write SetContent;
    property PrimaryButtonText: string index 0 read GetButtonText write SetButtonText;
    property SecondaryButtonText: string index 1 read GetButtonText write SetButtonText;
    property CloseButtonText: string index 2 read GetButtonText write SetButtonText;
    property DefaultButton: TCWSFMXContentDialogButton read GetDefaultButton write SetDefaultButton
      default cdbNone;
    property IsPrimaryButtonEnabled: Boolean index 0 read GetButtonEnabled write SetButtonEnabled
      default True;
    property IsSecondaryButtonEnabled: Boolean index 1 read GetButtonEnabled write SetButtonEnabled
      default True;
    property FullSizeDesired: Boolean read GetFullSizeDesired write SetFullSizeDesired default False;
    /// <summary>Largest width of the open dialog in dp. A form wider than this is
    /// shown at this width; the dialog is never wider than the calling form.</summary>
    property MaxWidth: Integer read GetMaxWidth write SetMaxWidth default WinUIContentDialogMaxWidth;
    property Animations: Boolean read GetAnimations write SetAnimations default True;
    property AccentColor: TAlphaColor index 0 read GetColor write SetColor default TAlphaColors.Null;
    property TitleColor: TAlphaColor index 1 read GetColor write SetColor default TAlphaColors.Null;
    property ContentColor: TAlphaColor index 2 read GetColor write SetColor default TAlphaColors.Null;
    property OnPrimaryButtonClick: TCWSFMXDialogFormButtonClickEvent read FOnPrimaryButtonClick
      write FOnPrimaryButtonClick;
    property OnSecondaryButtonClick: TCWSFMXDialogFormButtonClickEvent read FOnSecondaryButtonClick
      write FOnSecondaryButtonClick;
    property OnCloseButtonClick: TCWSFMXDialogFormButtonClickEvent read FOnCloseButtonClick
      write FOnCloseButtonClick;
    property OnDialogOpened: TNotifyEvent read FOnDialogOpened write FOnDialogOpened;
    property OnDialogClosing: TCWSFMXContentDialogClosingEvent read FOnDialogClosing
      write FOnDialogClosing;
    property OnDialogClosed: TCWSFMXContentDialogClosedEvent read FOnDialogClosed
      write FOnDialogClosed;
  end;

implementation

uses
  System.Math;

{ TCWSFMXDialogForm }

constructor TCWSFMXDialogForm.Create(AOwner: TComponent);
begin
  // The dialog must exist before the inherited constructor streams the
  // published properties in. FMX TForm.Create does not call CreateNew.
  InitDialog;
  inherited Create(AOwner);
end;

constructor TCWSFMXDialogForm.CreateNew(AOwner: TComponent; Dummy: NativeInt);
begin
  InitDialog;
  inherited CreateNew(AOwner, Dummy);
end;

procedure TCWSFMXDialogForm.GetDeltaStreams(Proc: TGetStreamProc);
begin
  // Frees the TDeviceInfo FMX loses here (see CWSFMXBeginFormLoad).
  CWSFMXBeginFormLoad;
  try
    inherited;
  finally
    CWSFMXEndFormLoad;
  end;
end;

procedure TCWSFMXDialogForm.InitDialog;
begin
  if FDialog <> nil then
    Exit;
  // Not owned by the form: an owned component would be streamed into the
  // .fmx and shown in the designer.
  FDialog := TCWSFMXContentDialog.Create(nil);
  FDialog.OnPrimaryButtonClick := DialogPrimaryClick;
  FDialog.OnSecondaryButtonClick := DialogSecondaryClick;
  FDialog.OnCloseButtonClick := DialogCloseClick;
  FDialog.OnOpened := DialogOpened;
  FDialog.OnClosing := DialogClosing;
  FDialog.OnClosed := DialogClosed;
end;

destructor TCWSFMXDialogForm.Destroy;
var
  Host: TControl;
begin
  // Closes an open dialog and gives the content host back to the form, which
  // then frees it with its other children. While the form is being destroyed
  // (the app closes with the dialog open) the dialog leaves the host without
  // a parent: free it here. ContentControl is nil when the host was already
  // freed with the dialog overlay.
  Host := nil;
  if FDialog <> nil then
    Host := FDialog.ContentControl;
  FreeAndNil(FDialog);
  if (Host <> nil) and (Host.Parent = nil) then
    Host.Free;
  FContentHost := nil;
  inherited;
end;

function TCWSFMXDialogForm.GetTitle: string;
begin
  Result := FDialog.Title;
end;

procedure TCWSFMXDialogForm.SetTitle(const Value: string);
begin
  FDialog.Title := Value;
  Changed;
end;

function TCWSFMXDialogForm.GetContent: string;
begin
  Result := FDialog.Content;
end;

procedure TCWSFMXDialogForm.SetContent(const Value: string);
begin
  FDialog.Content := Value;
  Changed;
end;

function TCWSFMXDialogForm.GetButtonText(const AIndex: Integer): string;
begin
  case AIndex of
    0: Result := FDialog.PrimaryButtonText;
    1: Result := FDialog.SecondaryButtonText;
  else
    Result := FDialog.CloseButtonText;
  end;
end;

procedure TCWSFMXDialogForm.SetButtonText(const AIndex: Integer; const Value: string);
begin
  case AIndex of
    0: FDialog.PrimaryButtonText := Value;
    1: FDialog.SecondaryButtonText := Value;
  else
    FDialog.CloseButtonText := Value;
  end;
  Changed;
end;

function TCWSFMXDialogForm.GetDefaultButton: TCWSFMXContentDialogButton;
begin
  Result := FDialog.DefaultButton;
end;

procedure TCWSFMXDialogForm.SetDefaultButton(const Value: TCWSFMXContentDialogButton);
begin
  FDialog.DefaultButton := Value;
  Changed;
end;

function TCWSFMXDialogForm.GetButtonEnabled(const AIndex: Integer): Boolean;
begin
  if AIndex = 0 then
    Result := FDialog.IsPrimaryButtonEnabled
  else
    Result := FDialog.IsSecondaryButtonEnabled;
end;

procedure TCWSFMXDialogForm.SetButtonEnabled(const AIndex: Integer; const Value: Boolean);
begin
  if AIndex = 0 then
    FDialog.IsPrimaryButtonEnabled := Value
  else
    FDialog.IsSecondaryButtonEnabled := Value;
  Changed;
end;

function TCWSFMXDialogForm.GetFullSizeDesired: Boolean;
begin
  Result := FDialog.FullSizeDesired;
end;

procedure TCWSFMXDialogForm.SetFullSizeDesired(const Value: Boolean);
begin
  FDialog.FullSizeDesired := Value;
  Changed;
end;

function TCWSFMXDialogForm.GetMaxWidth: Integer;
begin
  Result := FDialog.MaxWidth;
end;

procedure TCWSFMXDialogForm.SetMaxWidth(const Value: Integer);
begin
  FDialog.MaxWidth := Value;
  Changed;
end;

function TCWSFMXDialogForm.GetAnimations: Boolean;
begin
  Result := FDialog.Animations;
end;

procedure TCWSFMXDialogForm.SetAnimations(const Value: Boolean);
begin
  FDialog.Animations := Value;
  Changed;
end;

function TCWSFMXDialogForm.GetColor(const AIndex: Integer): TAlphaColor;
begin
  case AIndex of
    0: Result := FDialog.AccentColor;
    1: Result := FDialog.TitleColor;
  else
    Result := FDialog.ContentColor;
  end;
end;

procedure TCWSFMXDialogForm.SetColor(const AIndex: Integer; const Value: TAlphaColor);
begin
  case AIndex of
    0: FDialog.AccentColor := Value;
    1: FDialog.TitleColor := Value;
  else
    FDialog.ContentColor := Value;
  end;
  Changed;
end;

function TCWSFMXDialogForm.GetResult: TCWSFMXContentDialogResult;
begin
  Result := FDialog.Result;
end;

procedure TCWSFMXDialogForm.DialogPrimaryClick(Sender: TObject; var ACancel: Boolean);
begin
  if Assigned(FOnPrimaryButtonClick) then
    FOnPrimaryButtonClick(Self, ACancel);
end;

procedure TCWSFMXDialogForm.DialogSecondaryClick(Sender: TObject; var ACancel: Boolean);
begin
  if Assigned(FOnSecondaryButtonClick) then
    FOnSecondaryButtonClick(Self, ACancel);
end;

procedure TCWSFMXDialogForm.DialogCloseClick(Sender: TObject; var ACancel: Boolean);
begin
  if Assigned(FOnCloseButtonClick) then
    FOnCloseButtonClick(Self, ACancel);
end;

procedure TCWSFMXDialogForm.DialogOpened(Sender: TObject);
begin
  if Assigned(FOnDialogOpened) then
    FOnDialogOpened(Self);
end;

procedure TCWSFMXDialogForm.DialogClosing(Sender: TObject;
  const AResult: TCWSFMXContentDialogResult; var ACancel: Boolean);
begin
  if Assigned(FOnDialogClosing) then
    FOnDialogClosing(Self, AResult, ACancel);
end;

procedure TCWSFMXDialogForm.DialogClosed(Sender: TObject;
  const AResult: TCWSFMXContentDialogResult);
begin
  if Assigned(FOnDialogClosed) then
    FOnDialogClosed(Self, AResult);
end;

procedure TCWSFMXDialogForm.PrepareContent;
var
  Controls: TList;
  I: Integer;
  Area: TRectF;
  Ctrl: TControl;
begin
  if FContentHost <> nil then
    Exit;
  // One layout with the size of the content area (the client rect without
  // the Padding of the card) holds all the controls; it is the ContentControl
  // of the dialog. Not owned by the form (it would be streamed), freed as a
  // child of the form.
  UpdateContentPadding;
  Area := TRectF.Create(Padding.Left, Padding.Top, ClientWidth - Padding.Right,
    ClientHeight - Padding.Bottom);
  FContentHost := TLayout.Create(nil);
  Controls := TList.Create;
  try
    for I := 0 to ChildrenCount - 1 do
      if Children[I] is TControl then
        Controls.Add(Children[I]);
    FContentHost.Parent := Self;
    FContentHost.SetBounds(Area.Left, Area.Top, Max(0, Area.Width), Max(0, Area.Height));
    for I := 0 to Controls.Count - 1 do
    begin
      Ctrl := TControl(Controls[I]);
      Ctrl.Parent := FContentHost;
      // Free controls keep their place relative to the content area; aligned
      // ones are aligned again inside the layout.
      if Ctrl.Align = TAlignLayout.None then
        Ctrl.Position.Point := Ctrl.Position.Point - Area.TopLeft;
    end;
  finally
    Controls.Free;
  end;
  FDialog.ContentControl := FContentHost;
end;

procedure TCWSFMXDialogForm.Changed;
begin
  UpdateContentPadding;
  if (csDesigning in ComponentState) or FPaintPreview then
    Invalidate;
end;

procedure TCWSFMXDialogForm.UpdateContentPadding;
var
  Insets: TRectF;
begin
  if FUpdatingPadding or (csLoading in ComponentState) or (FContentHost <> nil) then
    Exit;
  Insets := ContentDialogContentInsets(FDialog, ClientWidth);
  if SameValue(Padding.Left, Insets.Left) and SameValue(Padding.Top, Insets.Top) and
    SameValue(Padding.Right, Insets.Right) and SameValue(Padding.Bottom, Insets.Bottom) then
    Exit;
  FUpdatingPadding := True;
  try
    Padding.Rect := Insets;
  finally
    FUpdatingPadding := False;
  end;
end;

procedure TCWSFMXDialogForm.Loaded;
begin
  inherited;
  UpdateContentPadding;
end;

procedure TCWSFMXDialogForm.Resize;
begin
  inherited;
  // The title and the text wrap at the new width.
  Changed;
end;

procedure TCWSFMXDialogForm.SetPreviewTheme(const Value: TCWSFMXTheme);
begin
  if FPreviewTheme = Value then
    Exit;
  FPreviewTheme := Value;
  NotifyPaletteClients(Self);
  if (csDesigning in ComponentState) or FPaintPreview then
    Invalidate;
end;

function TCWSFMXDialogForm.GetPalette: TCWSFMXPalette;
begin
  Result := TCWSFMXPalette.ForMode(ResolveDarkMode(FPreviewTheme));
end;

procedure TCWSFMXDialogForm.DoPaint(const Canvas: TCanvas; const ARect: TRectF);
var
  Pal: TCWSFMXPalette;
begin
  // Called after the form background and before the controls: the open
  // dialog, the client area is the card.
  if ((csDesigning in ComponentState) or FPaintPreview) and (Canvas <> nil) then
  begin
    Pal := GetPalette;
    Canvas.ClearRect(ClientRect, Pal.WindowBackground);
    PaintContentDialogPreview(Canvas, ClientRect, FDialog, Pal, 1);
  end;
  inherited;
end;

function TCWSFMXDialogForm.HostForm(const AForm: TCommonCustomForm): TCommonCustomForm;
var
  C: TComponent;
begin
  Result := AForm;
  if Result <> nil then
    Exit;
  C := Owner;
  while C <> nil do
  begin
    if (C is TCommonCustomForm) and (C <> Self) then
      Exit(TCommonCustomForm(C));
    C := C.Owner;
  end;
  if (Screen.ActiveForm <> nil) and (Screen.ActiveForm <> Self) then
    Exit(Screen.ActiveForm);
  Result := Application.MainForm;
  if Result = Self then
    Result := nil;
end;

function TCWSFMXDialogForm.Execute(const AForm: TCommonCustomForm): TCWSFMXContentDialogResult;
begin
  PrepareContent;
  Result := FDialog.ShowModal(HostForm(AForm));
end;

procedure TCWSFMXDialogForm.ExecuteAsync(const AForm: TCommonCustomForm;
  const AOnResult: TCWSFMXContentDialogResultProc);
begin
  PrepareContent;
  FDialog.ShowAsync(HostForm(AForm),
    procedure(const AResult: TCWSFMXContentDialogResult)
    begin
      try
        if Assigned(AOnResult) then
          AOnResult(AResult);
      finally
        if FFreeOnClose then
          TThread.ForceQueue(nil, procedure begin Free; end);
      end;
    end);
end;

procedure TCWSFMXDialogForm.HideDialog;
begin
  FDialog.Hide;
end;

procedure TCWSFMXDialogForm.InvokeButton(const AButton: TCWSFMXContentDialogButton);
begin
  FDialog.InvokeButton(AButton);
end;

function TCWSFMXDialogForm.IsDialogOpen: Boolean;
begin
  Result := FDialog.IsOpen;
end;

end.
