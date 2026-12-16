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

unit CWSFMX.WinUI.RepeatButton;

{ WinUI 3 RepeatButton: the look of TCWSFMXButton (DefaultRepeatButtonStyle
  is the button style), but Click fires when the button is pressed (ClickMode
  Press) and again every Interval ms after Delay ms while it stays pressed
  and the pointer stays over it. Space held repeats the same way; the
  release fires nothing. }

interface

uses
  System.Classes, System.UITypes, FMX.Types, FMX.Controls, CWSFMX.WinUI.Button;

const
  WinUIRepeatButtonDelay = 250;      // RepeatButton.Delay default
  WinUIRepeatButtonInterval = 250;   // RepeatButton.Interval default

type
  /// <summary>WinUI 3 RepeatButton.</summary>
  TCWSFMXRepeatButton = class(TCWSFMXButton)
  private
    FDelay: Integer;
    FInterval: Integer;
    FTimer: TTimer;
    FMouseHeld: Boolean;
    FSpaceHeld: Boolean;
    FSuppressClick: Boolean;
    procedure TimerFired(Sender: TObject);
    procedure StartRepeat;
    procedure StopRepeat;
  protected
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseClick(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoExit; override;
    procedure EnabledChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
    procedure DblClick; override;
  published
    /// <summary>Milliseconds from the press to the first repeat.</summary>
    property Delay: Integer read FDelay write FDelay default WinUIRepeatButtonDelay;
    /// <summary>Milliseconds between repeats.</summary>
    property Interval: Integer read FInterval write FInterval default WinUIRepeatButtonInterval;
  end;

implementation

uses
  System.Math;

{ TCWSFMXRepeatButton }

constructor TCWSFMXRepeatButton.Create(AOwner: TComponent);
begin
  inherited;
  FDelay := WinUIRepeatButtonDelay;
  FInterval := WinUIRepeatButtonInterval;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.OnTimer := TimerFired;
end;

procedure TCWSFMXRepeatButton.StartRepeat;
begin
  FTimer.Enabled := False;
  FTimer.Interval := Max(1, FDelay);
  FTimer.Enabled := True;
end;

procedure TCWSFMXRepeatButton.StopRepeat;
begin
  FTimer.Enabled := False;
end;

procedure TCWSFMXRepeatButton.TimerFired(Sender: TObject);
begin
  FTimer.Interval := Max(1, FInterval);
  if not AbsoluteEnabled or (csDesigning in ComponentState) then
  begin
    StopRepeat;
    Exit;
  end;
  // A held pointer repeats only while it is over the button.
  if FSpaceHeld or (FMouseHeld and IsMouseOver) then
    Click;
end;

procedure TCWSFMXRepeatButton.Click;
begin
  if FSuppressClick then
    Exit;
  inherited;
end;

procedure TCWSFMXRepeatButton.DblClick;
begin
  { The second fast press arrives as MouseDown (which already clicked) and
    then DblClick: TCWSFMXButton.DblClick would click once more. }
end;

procedure TCWSFMXRepeatButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if (Button = TMouseButton.mbLeft) and AbsoluteEnabled and not (csDesigning in ComponentState) then
  begin
    FMouseHeld := True;
    Click;
    StartRepeat;
  end;
end;

procedure TCWSFMXRepeatButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  if Button = TMouseButton.mbLeft then
  begin
    FMouseHeld := False;
    if not FSpaceHeld then
      StopRepeat;
  end;
  inherited;
end;

procedure TCWSFMXRepeatButton.MouseClick(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  // ClickMode Press: the release is not a click.
  if csDesigning in ComponentState then
    inherited;
end;

procedure TCWSFMXRepeatButton.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if ((Key = vkSpace) or (KeyChar = ' ')) and (Shift * [ssAlt, ssCtrl] = []) then
  begin
    if FSpaceHeld then
    begin
      // Keyboard auto-repeat: the timer does the repeating.
      Key := 0;
      KeyChar := #0;
      Exit;
    end;
    inherited;   // pressed look
    if AbsoluteEnabled then
    begin
      FSpaceHeld := True;
      Click;
      StartRepeat;
    end;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXRepeatButton.KeyUp(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  if FSpaceHeld and ((Key = vkSpace) or (KeyChar = ' ')) then
  begin
    FSpaceHeld := False;
    if not FMouseHeld then
      StopRepeat;
    // The base class clicks on the release of Space: not a RepeatButton.
    FSuppressClick := True;
    try
      inherited;
    finally
      FSuppressClick := False;
    end;
    Exit;
  end;
  inherited;
end;

procedure TCWSFMXRepeatButton.DoExit;
begin
  FSpaceHeld := False;
  if not FMouseHeld then
    StopRepeat;
  inherited;
end;

procedure TCWSFMXRepeatButton.EnabledChanged;
begin
  if not Enabled then
  begin
    FSpaceHeld := False;
    FMouseHeld := False;
    StopRepeat;
  end;
  inherited;
end;

end.
