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

unit CWSFMX.WinUI.ToggleButton;

{ TCWSFMXToggleButton - WinUI 3 ToggleButton for FMX (no styles, no Skia).

  Follows DefaultToggleButtonStyle of microsoft-ui-xaml
  (controls/dev/CommonStyles/ToggleButton_themeresources.xaml). The size,
  padding, border, corner radius, icon content and transitions are those of
  TCWSFMXButton. The tokens of the states:

  - unchecked and indeterminate: the standard button (ControlFill*,
    ControlElevationBorderBrush, TextFill*);
  - checked: the accent button (AccentFill*, AccentControlElevationBorderBrush,
    TextOnAccentFill*), no border while pressed or disabled.

  USAGE

    Bold := TCWSFMXToggleButton.Create(Self);
    Bold.Parent := Self;
    Bold.Icon.Glyph := #$E8DD;      // Bold
    Bold.OnChange := BoldChange;    // Checked tells the state

  A click, Space or Enter toggles Checked; with AllowGrayed the state runs
  unchecked, checked, indeterminate (IsThreeState of WinUI). OnChange fires
  after every change of State, OnClick after the toggle. }

interface

uses
  System.Classes, System.UITypes,
  CWSFMX.WinUI.Button, CWSFMX.WinUI.CheckBox;

type
  /// <summary>WinUI 3 ToggleButton.</summary>
  TCWSFMXToggleButton = class(TCWSFMXButton)
  private
    FState: TCWSFMXCheckState;
    FAllowGrayed: Boolean;
    FOnChange: TNotifyEvent;
    function GetChecked: Boolean;
    procedure SetChecked(const Value: Boolean);
    procedure SetState(const Value: TCWSFMXCheckState);
    procedure SetAllowGrayed(const Value: Boolean);
  protected
    function EffectiveStyle: TCWSFMXButtonStyle; override;
    procedure DoChange; virtual;
  public
    /// <summary>Moves to the next state (OnToggle of WinUI).</summary>
    procedure Toggle;
    procedure Click; override;
  published
    /// <summary>True when checked (IsChecked of WinUI).</summary>
    property Checked: Boolean read GetChecked write SetChecked default False;
    /// <summary>Unchecked, checked or indeterminate (IsChecked null).</summary>
    property State: TCWSFMXCheckState read FState write SetState default ccsUnchecked;
    /// <summary>The user can also pick the indeterminate state (IsThreeState).</summary>
    property AllowGrayed: Boolean read FAllowGrayed write SetAllowGrayed default False;
    /// <summary>Fires when State changes (Checked / Unchecked / Indeterminate of WinUI).</summary>
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

{ TCWSFMXToggleButton }

function TCWSFMXToggleButton.EffectiveStyle: TCWSFMXButtonStyle;
begin
  if FState = ccsChecked then
    Result := cbsAccent
  else
    Result := inherited EffectiveStyle;
end;

function TCWSFMXToggleButton.GetChecked: Boolean;
begin
  Result := FState = ccsChecked;
end;

procedure TCWSFMXToggleButton.SetChecked(const Value: Boolean);
begin
  if Value then
    State := ccsChecked
  else
    State := ccsUnchecked;
end;

procedure TCWSFMXToggleButton.SetState(const Value: TCWSFMXCheckState);
begin
  if FState = Value then
    Exit;
  FState := Value;
  // The checked colors replace the unchecked ones at once, as the XAML
  // VisualState setters do (no BrushTransition between the styles).
  StateChanged(False);
  if not (csLoading in ComponentState) then
    DoChange;
end;

procedure TCWSFMXToggleButton.SetAllowGrayed(const Value: Boolean);
begin
  FAllowGrayed := Value;
  if not FAllowGrayed and (FState = ccsGrayed) and not (csLoading in ComponentState) then
    State := ccsUnchecked;
end;

procedure TCWSFMXToggleButton.Toggle;
begin
  case FState of
    ccsUnchecked:
      State := ccsChecked;
    ccsChecked:
      if FAllowGrayed then
        State := ccsGrayed
      else
        State := ccsUnchecked;
  else
    State := ccsUnchecked;
  end;
end;

procedure TCWSFMXToggleButton.Click;
begin
  // ToggleButton.OnClick: the state changes first, then Click is raised.
  if not (csDesigning in ComponentState) then
    Toggle;
  inherited;
end;

procedure TCWSFMXToggleButton.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

end.
