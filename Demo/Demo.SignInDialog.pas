unit Demo.SignInDialog;

{ A ContentDialog designed as a form (File > New > Other > CWStudio >
  WinUI 3 FMX Dialog). The controls are the dialog content; Title and the
  button texts are properties of the form. The Sign in button keeps the
  dialog open until a user name is entered. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics,
  CWSFMX.WinUI.ContentDialog, CWSFMX.WinUI.DialogForm, CWSFMX.WinUI.TextBox,
  CWSFMX.WinUI.PasswordBox, CWSFMX.WinUI.CheckBox;

type
  TSignInDialog = class(TCWSFMXDialogForm)
    UserBox: TCWSFMXTextBox;
    PassBox: TCWSFMXPasswordBox;
    RememberCheck: TCWSFMXCheckBox;
    procedure SignInClick(Sender: TObject; var ACancel: Boolean);
  end;

implementation

{$R *.fmx}

procedure TSignInDialog.SignInClick(Sender: TObject; var ACancel: Boolean);
begin
  if Trim(UserBox.Text) = '' then
  begin
    ACancel := True;
    UserBox.Header := 'User name (required)';
    UserBox.SetFocus;
  end;
end;

end.
