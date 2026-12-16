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

unit CWSFMX.WinUI.HyperlinkButton;

{ TCWSFMXHyperlinkButton - WinUI 3 HyperlinkButton for FMX (no styles, no Skia).

  Follows DefaultHyperlinkButtonStyle of microsoft-ui-xaml
  (controls/dev/CommonStyles/HyperlinkButton_themeresources.xaml): the size
  and padding of a button (ButtonPadding, ControlCornerRadius), the subtle
  backgrounds (SubtleFillTransparent / Secondary / Tertiary / Disabled), no
  visible border, and the text in AccentTextFillPrimary / Secondary (pointer
  over) / Tertiary (pressed) / Disabled. The text is not underlined.

  USAGE

    Link := TCWSFMXHyperlinkButton.Create(Self);
    Link.Parent := Self;
    Link.Text := 'Microsoft home page';
    Link.NavigateUri := 'https://www.microsoft.com';

  A click opens NavigateUri with the default application of Windows (the
  browser for http / https) after OnClick; with an empty NavigateUri it is an
  ordinary button. Other platforms only fire OnClick. }

interface

uses
  System.Classes, System.UITypes,
  CWSFMX.WinUI.Button;

type
  /// <summary>WinUI 3 HyperlinkButton.</summary>
  TCWSFMXHyperlinkButton = class(TCWSFMXButton)
  private
    FNavigateUri: string;
  protected
    function EffectiveStyle: TCWSFMXButtonStyle; override;
    function StyleForeground(const AState: TCWSFMXButtonState; const ADefault: TAlphaColor): TAlphaColor; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
    /// <summary>Opens AUri with the default application of the system.</summary>
    class procedure OpenUri(const AUri: string); static;
  published
    /// <summary>Address opened on a click (NavigateUri of WinUI); empty = none.</summary>
    property NavigateUri: string read FNavigateUri write FNavigateUri;
  end;

implementation

uses
  {$IFDEF MSWINDOWS}Winapi.Windows, Winapi.ShellAPI,{$ENDIF}
  System.SysUtils;

{ TCWSFMXHyperlinkButton }

constructor TCWSFMXHyperlinkButton.Create(AOwner: TComponent);
begin
  inherited;
  ButtonStyle := cbsSubtle;
end;

function TCWSFMXHyperlinkButton.EffectiveStyle: TCWSFMXButtonStyle;
begin
  // The backgrounds of the subtle button, whatever ButtonStyle says.
  Result := cbsSubtle;
end;

function TCWSFMXHyperlinkButton.StyleForeground(const AState: TCWSFMXButtonState;
  const ADefault: TAlphaColor): TAlphaColor;
begin
  case AState of
    cbstPointerOver: Result := Palette.AccentTextFillSecondary;
    cbstPressed: Result := Palette.AccentTextFillTertiary;
    cbstDisabled: Result := Palette.AccentTextFillDisabled;
  else
    Result := Palette.AccentTextFillPrimary;
  end;
end;

class procedure TCWSFMXHyperlinkButton.OpenUri(const AUri: string);
begin
  if AUri = '' then
    Exit;
  {$IFDEF MSWINDOWS}
  ShellExecute(0, 'open', PChar(AUri), nil, nil, SW_SHOWNORMAL);
  {$ENDIF}
end;

procedure TCWSFMXHyperlinkButton.Click;
begin
  inherited;
  if not (csDesigning in ComponentState) then
    OpenUri(FNavigateUri);
end;

end.
