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

unit CWSFMX.WinUI.InfoBar;

{ WinUI 3 InfoBar (controls/dev/InfoBar: InfoBar.xaml,
  InfoBar_themeresources.xaml, InfoBarPanel.cpp).

  An inline notification: a severity icon, a bold Title, a Message, an
  optional action control and a close button, on the severity background
  (SystemFillColor*Background) with a 1 px CardStrokeColorDefault border and
  4 px corners.

  Layout as in WinUI: when Title, Message and the action control fit on one
  line they stand side by side (message 12 px after the title, the action
  16 px after the message) and the bar is 48 px high inside its border;
  otherwise they stack (message 4 px below the title, the action 12 px below
  the message, 18 px bottom padding) and the text wraps on whole words, 19 px
  per line. AutoSize (default) sets Height from the width.

    Bar := TCWSFMXInfoBar.Create(Self);
    Bar.Parent := Self;
    Bar.Width := 500;
    Bar.Title := 'Update available';
    Bar.Message := 'Restart the application to apply it.';
    Bar.Severity := ibsSuccess;
    Bar.ActionControl := RestartButton;   // any control, parented to the bar

  The close button (IsClosable) sets IsOpen := False, which hides the bar;
  OnClosing can refuse it, OnClosed follows. IsIconVisible hides the icon;
  Icon replaces the severity icon with one of your own. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Icon;

const
  // InfoBar_themeresources.xaml
  WinUIInfoBarMinHeight = 48;              // InfoBarMinHeight (inside the border)
  WinUIInfoBarBorderWidth = 1;             // InfoBarBorderThickness
  WinUIInfoBarPaddingLeft = 16;            // InfoBarContentRootPadding 16,0,0,0
  WinUIInfoBarIconSize = 16;               // InfoBarIconFontSize
  WinUIInfoBarIconTop = 16;                // InfoBarIconMargin 0,16,14,16
  WinUIInfoBarIconRight = 14;
  WinUIInfoBarPanelRight = 16;             // InfoBarPanelMargin 0,0,16,0
  WinUIInfoBarTitleTop = 14;               // InfoBarTitle*OrientationMargin 0,14,0,0
  WinUIInfoBarMessageLeft = 12;            // InfoBarMessageHorizontalOrientationMargin 12,14,0,0
  WinUIInfoBarMessageTop = 4;              // InfoBarMessageVerticalOrientationMargin 0,4,0,0
  WinUIInfoBarActionLeft = 16;             // InfoBarActionHorizontalOrientationMargin 16,8,0,0
  WinUIInfoBarActionTopH = 8;
  WinUIInfoBarActionTopV = 12;             // InfoBarActionVerticalOrientationMargin 0,12,0,0
  WinUIInfoBarPaddingBottomV = 18;         // InfoBarPanelVerticalOrientationPadding 0,14,0,18
  WinUIInfoBarCloseSize = 38;              // InfoBarCloseButtonSize
  WinUIInfoBarCloseMargin = 5;             // InfoBarCloseButtonStyle Margin 5
  WinUIInfoBarCloseGlyphSize = 16;         // InfoBarCloseButtonGlyphSize
  WinUIInfoBarLineHeight = 19;             // TextBlock line box of 14 px text
  WinUIInfoBarFontSize = 14;               // InfoBarTitleFontSize / InfoBarMessageFontSize
  { MeasureWinUIText rounds up and FMX measures a little wider than
    DirectWrite: a line of WinUI that just fits measures up to 1.5 px more here. }
  WinUIInfoBarFitTolerance = 1.5;

type
  /// <summary>InfoBarSeverity.</summary>
  TCWSFMXInfoBarSeverity = (ibsInformational, ibsSuccess, ibsWarning, ibsError);

  TCWSFMXInfoBarClosingEvent = procedure(Sender: TObject; var CanClose: Boolean) of object;

  /// <summary>WinUI 3 InfoBar.</summary>
  TCWSFMXInfoBar = class(TControl, ICWSFMXPaletteClient)
  private
    FTitle: string;
    FMessage: string;
    FSeverity: TCWSFMXInfoBarSeverity;
    FIsOpen: Boolean;
    FIsClosable: Boolean;
    FIsIconVisible: Boolean;
    FAutoSize: Boolean;
    FIcon: TCWSFMXIcon;
    FActionControl: TControl;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FCloseHot: Boolean;
    FCloseDown: Boolean;
    FUpdatingLayout: Boolean;
    { Layout (local coordinates), computed by UpdateLayout. }
    FHorizontal: Boolean;
    FTitleLines: TArray<string>;
    FMessageLines: TArray<string>;
    FTitleRect: TRectF;
    FMessageRect: TRectF;
    FOnClosing: TCWSFMXInfoBarClosingEvent;
    FOnClosed: TNotifyEvent;
    procedure SetTitle(const Value: string);
    procedure SetMessage(const Value: string);
    procedure SetSeverity(const Value: TCWSFMXInfoBarSeverity);
    procedure SetIsOpen(const Value: Boolean);
    procedure SetIsClosable(const Value: Boolean);
    procedure SetIsIconVisible(const Value: Boolean);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetIcon(const Value: TCWSFMXIcon);
    procedure SetActionControl(const Value: TControl);
    procedure IconChanged(Sender: TObject);
    function GetPalette: TCWSFMXPalette;
    function HasIcon: Boolean;
    function TextLeft: Single;
    function TextRight: Single;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure DoAddObject(const AObject: TFmxObject); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseLeave; override;
    function GetDefaultSize: TSizeF; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Places Title, Message and the action control; with AutoSize sets Height.</summary>
    procedure UpdateLayout;
    /// <summary>Height WinUI gives the bar at its current width.</summary>
    function DesiredHeight: Single;
    /// <summary>Close button rectangle (empty when not IsClosable).</summary>
    function CloseButtonRect: TRectF;
    /// <summary>Runs the close button: OnClosing, IsOpen := False, OnClosed.</summary>
    procedure Close;
    /// <summary>True when Title, Message and the action stand on one line.</summary>
    property IsHorizontal: Boolean read FHorizontal;
    property Palette: TCWSFMXPalette read GetPalette;
    /// <summary>For tests: pointer over / pressed look of the close button.</summary>
    procedure SetCloseState(const AHot, ADown: Boolean);
  published
    property Title: string read FTitle write SetTitle;
    property Message: string read FMessage write SetMessage;
    property Severity: TCWSFMXInfoBarSeverity read FSeverity write SetSeverity default ibsInformational;
    /// <summary>False hides the bar (Visible follows it).</summary>
    property IsOpen: Boolean read FIsOpen write SetIsOpen default True;
    property IsClosable: Boolean read FIsClosable write SetIsClosable default True;
    property IsIconVisible: Boolean read FIsIconVisible write SetIsIconVisible default True;
    /// <summary>Height follows the content (default True).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>Own icon instead of the severity icon (IconSource).</summary>
    property Icon: TCWSFMXIcon read FIcon write SetIcon;
    /// <summary>Control shown after the message (ActionButton), e.g. a
    /// TCWSFMXButton or TCWSFMXHyperlinkButton; the bar parents and places it.</summary>
    property ActionControl: TControl read FActionControl write SetActionControl;
    property OnClosing: TCWSFMXInfoBarClosingEvent read FOnClosing write FOnClosing;
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
    property Align;
    property Anchors;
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
    property Visible;
    property Width;
    property OnClick;
    property OnResize;
    property OnResized;
  end;

implementation

uses
  System.SysUtils, System.Math, FMX.TextLayout, CWSFMX.WinUI.Graphics;

const
  IconBackgroundGlyph = #$F136;     // InfoBarIconBackgroundGlyph
  SeverityGlyphs: array[TCWSFMXInfoBarSeverity] of string = (
    #$F13F,   // InfoBarInformationalIconGlyph
    #$F13E,   // InfoBarSuccessIconGlyph
    #$F13C,   // InfoBarWarningIconGlyph
    #$F13D);  // InfoBarErrorIconGlyph
  CloseGlyph = #$E711;              // Symbol.Cancel

{ Splits AText into lines of at most AWidth px, breaking between words
  (TextWrapping WrapWholeWords; a word longer than the line stands alone). }
function WrapWords(const AText: string; const AWeight: TFontWeight; const AWidth: Single): TArray<string>;
var
  Words: TArray<string>;
  Line, Candidate, Family: string;
  I: Integer;
begin
  Result := nil;
  if AText = '' then
    Exit;
  Family := WinUITextFontFamily;
  Words := AText.Split([' ']);
  Line := '';
  for I := 0 to High(Words) do
  begin
    if Line = '' then
      Candidate := Words[I]
    else
      Candidate := Line + ' ' + Words[I];
    if (Line <> '') and (MeasureWinUIText(Candidate, Family, WinUIInfoBarFontSize, AWeight) > AWidth + WinUIInfoBarFitTolerance) then
    begin
      Result := Result + [Line];
      Line := Words[I];
    end
    else
      Line := Candidate;
  end;
  if Line <> '' then
    Result := Result + [Line];
end;

{ TCWSFMXInfoBar }

constructor TCWSFMXInfoBar.Create(AOwner: TComponent);
begin
  inherited;
  FIsOpen := True;
  FIsClosable := True;
  FIsIconVisible := True;
  FAutoSize := True;
  FIcon := TCWSFMXIcon.Create(Self);
  FIcon.OnChange := IconChanged;
  HitTest := True;
  SetAcceptsControls(True);
end;

destructor TCWSFMXInfoBar.Destroy;
begin
  FIcon.Free;
  inherited;
end;

function TCWSFMXInfoBar.GetDefaultSize: TSizeF;
begin
  Result := TSizeF.Create(400, WinUIInfoBarMinHeight + 2 * WinUIInfoBarBorderWidth);
end;

function TCWSFMXInfoBar.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXInfoBar.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXInfoBar.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXInfoBar.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXInfoBar.Loaded;
begin
  inherited;
  Visible := FIsOpen;
  UpdateLayout;
end;

procedure TCWSFMXInfoBar.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FActionControl) then
  begin
    FActionControl := nil;
    if not (csDestroying in ComponentState) then
      UpdateLayout;
  end;
end;

procedure TCWSFMXInfoBar.DoAddObject(const AObject: TFmxObject);
begin
  inherited;
  if AObject = FActionControl then
    UpdateLayout;
end;

procedure TCWSFMXInfoBar.SetTitle(const Value: string);
begin
  if FTitle <> Value then
  begin
    FTitle := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXInfoBar.SetMessage(const Value: string);
begin
  if FMessage <> Value then
  begin
    FMessage := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXInfoBar.SetSeverity(const Value: TCWSFMXInfoBarSeverity);
begin
  if FSeverity <> Value then
  begin
    FSeverity := Value;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBar.SetIsOpen(const Value: Boolean);
begin
  if FIsOpen <> Value then
  begin
    FIsOpen := Value;
    if not (csLoading in ComponentState) then
      Visible := FIsOpen;
  end;
end;

procedure TCWSFMXInfoBar.SetIsClosable(const Value: Boolean);
begin
  if FIsClosable <> Value then
  begin
    FIsClosable := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXInfoBar.SetIsIconVisible(const Value: Boolean);
begin
  if FIsIconVisible <> Value then
  begin
    FIsIconVisible := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXInfoBar.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    UpdateLayout;
  end;
end;

procedure TCWSFMXInfoBar.SetIcon(const Value: TCWSFMXIcon);
begin
  FIcon.Assign(Value);
end;

procedure TCWSFMXInfoBar.IconChanged(Sender: TObject);
begin
  Repaint;
end;

procedure TCWSFMXInfoBar.SetActionControl(const Value: TControl);
begin
  if (FActionControl = Value) or (Value = Self) then
    Exit;
  if FActionControl <> nil then
    FActionControl.RemoveFreeNotification(Self);
  FActionControl := Value;
  if FActionControl <> nil then
  begin
    FActionControl.FreeNotification(Self);
    if not (csLoading in ComponentState) and (FActionControl.Parent <> Self) then
      FActionControl.Parent := Self;
  end;
  UpdateLayout;
end;

function TCWSFMXInfoBar.HasIcon: Boolean;
begin
  Result := FIsIconVisible;
end;

function TCWSFMXInfoBar.TextLeft: Single;
begin
  Result := WinUIInfoBarBorderWidth + WinUIInfoBarPaddingLeft;
  if HasIcon then
    Result := Result + WinUIInfoBarIconSize + WinUIInfoBarIconRight;
end;

function TCWSFMXInfoBar.TextRight: Single;
begin
  Result := Width - WinUIInfoBarBorderWidth - WinUIInfoBarPanelRight;
  if FIsClosable then
    Result := Result - WinUIInfoBarCloseSize - 2 * WinUIInfoBarCloseMargin;
end;

function TCWSFMXInfoBar.CloseButtonRect: TRectF;
var
  L, T: Single;
begin
  if not FIsClosable then
    Exit(TRectF.Empty);
  L := Width - WinUIInfoBarBorderWidth - WinUIInfoBarCloseMargin - WinUIInfoBarCloseSize;
  T := WinUIInfoBarBorderWidth + WinUIInfoBarCloseMargin;
  Result := TRectF.Create(L, T, L + WinUIInfoBarCloseSize, T + WinUIInfoBarCloseSize);
end;

function TCWSFMXInfoBar.DesiredHeight: Single;
var
  Inner, ActionH: Single;
begin
  if FActionControl <> nil then
    ActionH := FActionControl.Height
  else
    ActionH := 0;
  if FHorizontal then
  begin
    Inner := WinUIInfoBarTitleTop + WinUIInfoBarLineHeight;
    if FActionControl <> nil then
      Inner := Max(Inner, WinUIInfoBarActionTopH + ActionH);
  end
  else
  begin
    // InfoBarPanel vertical: the 14 px top margin of the title, then the
    // stacked children, 18 px bottom padding.
    Inner := 0;
    if Length(FTitleLines) > 0 then
      Inner := Inner + WinUIInfoBarTitleTop + Length(FTitleLines) * WinUIInfoBarLineHeight;
    if Length(FMessageLines) > 0 then
    begin
      if Inner = 0 then
        Inner := WinUIInfoBarTitleTop
      else
        Inner := Inner + WinUIInfoBarMessageTop;
      Inner := Inner + Length(FMessageLines) * WinUIInfoBarLineHeight;
    end;
    if FActionControl <> nil then
      Inner := Inner + WinUIInfoBarActionTopV + ActionH;
    Inner := Inner + WinUIInfoBarPaddingBottomV;
  end;
  Result := Max(WinUIInfoBarMinHeight, Inner) + 2 * WinUIInfoBarBorderWidth;
  // The close button needs its 48 px too.
  if FIsClosable then
    Result := Max(Result, WinUIInfoBarCloseSize + 2 * WinUIInfoBarCloseMargin + 2 * WinUIInfoBarBorderWidth);
end;

procedure TCWSFMXInfoBar.UpdateLayout;
var
  Family: string;
  L, R, Avail, TitleW, MessageW, ActionW, Total, X, Y: Single;
begin
  if FUpdatingLayout or (csLoading in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  FUpdatingLayout := True;
  try
    Family := WinUITextFontFamily;
    L := TextLeft;
    R := TextRight;
    Avail := Max(0, R - L);
    TitleW := MeasureWinUIText(FTitle, Family, WinUIInfoBarFontSize, TFontWeight.Semibold);
    MessageW := MeasureWinUIText(FMessage, Family, WinUIInfoBarFontSize, TFontWeight.Regular);
    if FActionControl <> nil then
      ActionW := FActionControl.Width
    else
      ActionW := 0;

    // InfoBarPanel: side by side when everything fits on one line.
    Total := TitleW;
    if FMessage <> '' then
      Total := Total + WinUIInfoBarMessageLeft + MessageW;
    if FActionControl <> nil then
      Total := Total + WinUIInfoBarActionLeft + ActionW;
    FHorizontal := Total <= Avail + WinUIInfoBarFitTolerance;

    Y := WinUIInfoBarBorderWidth;
    if FHorizontal then
    begin
      SetLength(FTitleLines, 0);
      SetLength(FMessageLines, 0);
      if FTitle <> '' then
        FTitleLines := [FTitle];
      if FMessage <> '' then
        FMessageLines := [FMessage];
      FTitleRect := TRectF.Create(L, Y + WinUIInfoBarTitleTop, L + TitleW, Y + WinUIInfoBarTitleTop +
        WinUIInfoBarLineHeight);
      X := L + TitleW;
      if FMessage <> '' then
      begin
        X := X + WinUIInfoBarMessageLeft;
        FMessageRect := TRectF.Create(X, FTitleRect.Top, X + MessageW, FTitleRect.Bottom);
        X := X + MessageW;
      end;
      if FActionControl <> nil then
        FActionControl.SetBounds(X + WinUIInfoBarActionLeft, Y + WinUIInfoBarActionTopH, ActionW,
          FActionControl.Height);
    end
    else
    begin
      FTitleLines := WrapWords(FTitle, TFontWeight.Semibold, Avail);
      FMessageLines := WrapWords(FMessage, TFontWeight.Regular, Avail);
      Y := Y + WinUIInfoBarTitleTop;
      FTitleRect := TRectF.Create(L, Y, R, Y + Length(FTitleLines) * WinUIInfoBarLineHeight);
      if Length(FTitleLines) > 0 then
        Y := FTitleRect.Bottom + WinUIInfoBarMessageTop;
      FMessageRect := TRectF.Create(L, Y, R, Y + Length(FMessageLines) * WinUIInfoBarLineHeight);
      if Length(FMessageLines) > 0 then
        Y := FMessageRect.Bottom;
      if FActionControl <> nil then
        FActionControl.SetBounds(L, Y + WinUIInfoBarActionTopV, ActionW, FActionControl.Height);
    end;

    if FAutoSize and (Align in [TAlignLayout.None, TAlignLayout.Top, TAlignLayout.Bottom,
      TAlignLayout.MostTop, TAlignLayout.MostBottom, TAlignLayout.Horizontal, TAlignLayout.HorzCenter]) then
      Height := DesiredHeight;
  finally
    FUpdatingLayout := False;
  end;
  Repaint;
end;

procedure TCWSFMXInfoBar.Resize;
begin
  inherited;
  UpdateLayout;
end;

procedure TCWSFMXInfoBar.Paint;
var
  Pal: TCWSFMXPalette;
  Back, IconBack, Fore, CloseFill: TAlphaColor;
  R, IconR, LineR, CloseR, GlyphR: TRectF;
  Family: string;
  I: Integer;
begin
  Pal := Palette;
  case FSeverity of
    ibsSuccess:
      begin
        Back := Pal.SystemFillSuccessBackground;
        IconBack := Pal.SystemFillSuccess;
      end;
    ibsWarning:
      begin
        Back := Pal.SystemFillCautionBackground;
        IconBack := Pal.SystemFillCaution;
      end;
    ibsError:
      begin
        Back := Pal.SystemFillCriticalBackground;
        IconBack := Pal.SystemFillCritical;
      end;
  else
    Back := Pal.SystemFillAttentionBackground;
    IconBack := Pal.SystemFillAttention;
  end;

  // Background and the 1 px CardStrokeColorDefault border, 4 px corners.
  R := LocalRect;
  DrawRoundRectBorder(Canvas, R, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius),
    TRectF.Create(WinUIInfoBarBorderWidth, WinUIInfoBarBorderWidth, WinUIInfoBarBorderWidth,
    WinUIInfoBarBorderWidth), Back, Pal.CardStrokeDefault, AbsoluteOpacity);

  // Icon: the severity glyph in TextFillColorInverse on a filled circle glyph.
  if HasIcon then
  begin
    IconR := TRectF.Create(WinUIInfoBarBorderWidth + WinUIInfoBarPaddingLeft,
      WinUIInfoBarBorderWidth + WinUIInfoBarIconTop, 0, 0);
    IconR.Width := WinUIInfoBarIconSize;
    IconR.Height := WinUIInfoBarIconSize;
    // The offset moves the severity icon as well.
    IconR := FIcon.OffsetRect(IconR);
    if not FIcon.IsEmpty then
    begin
      // A two-tone icon keeps its accent layer in the accent color.
      if FIcon.HasGlyph then
        DrawIconGlyphTwoTone(Canvas, IconR, FIcon.Glyph, FIcon.AccentGlyph, FIcon.GlyphFamily,
          WinUIInfoBarIconSize, Pal.TextFillPrimary, IconAccentColor(Pal, Pal.TextFillPrimary), AbsoluteOpacity)
      else
        DrawIconPathTwoTone(Canvas, FIcon.Path, FIcon.AccentPath, FIcon.ViewBoxRect, IconR,
          Pal.TextFillPrimary, IconAccentColor(Pal, Pal.TextFillPrimary), AbsoluteOpacity);
    end
    else
    begin
      DrawIconGlyph(Canvas, IconR, IconBackgroundGlyph, '', WinUIInfoBarIconSize, IconBack, AbsoluteOpacity);
      DrawIconGlyph(Canvas, IconR, SeverityGlyphs[FSeverity], '', WinUIInfoBarIconSize,
        Pal.TextFillInverse, AbsoluteOpacity);
    end;
  end;

  // Title (SemiBold) and Message, 19 px lines.
  Family := WinUITextFontFamily;
  for I := 0 to High(FTitleLines) do
  begin
    LineR := TRectF.Create(FTitleRect.Left, FTitleRect.Top + I * WinUIInfoBarLineHeight,
      Width - WinUIInfoBarBorderWidth, FTitleRect.Top + (I + 1) * WinUIInfoBarLineHeight);
    DrawWinUIText(Canvas, LineR, FTitleLines[I], Family, WinUIInfoBarFontSize, TFontWeight.Semibold,
      Pal.TextFillPrimary, AbsoluteOpacity);
  end;
  for I := 0 to High(FMessageLines) do
  begin
    LineR := TRectF.Create(FMessageRect.Left, FMessageRect.Top + I * WinUIInfoBarLineHeight,
      Width - WinUIInfoBarBorderWidth, FMessageRect.Top + (I + 1) * WinUIInfoBarLineHeight);
    DrawWinUIText(Canvas, LineR, FMessageLines[I], Family, WinUIInfoBarFontSize, TFontWeight.Regular,
      Pal.TextFillPrimary, AbsoluteOpacity);
  end;

  // Close button: an AppBarButton look (subtle fills), Cancel glyph 16 px.
  if FIsClosable then
  begin
    CloseR := CloseButtonRect;
    if FCloseDown and FCloseHot then
    begin
      CloseFill := Pal.SubtleFillTertiary;
      Fore := Pal.TextFillSecondary;
    end
    else if FCloseHot or FCloseDown then
    begin
      CloseFill := Pal.SubtleFillSecondary;
      Fore := Pal.TextFillPrimary;
    end
    else
    begin
      CloseFill := TAlphaColors.Null;
      Fore := Pal.TextFillPrimary;
    end;
    if not AbsoluteEnabled then
      Fore := Pal.TextFillDisabled;
    if TAlphaColorRec(CloseFill).A > 0 then
      DrawRoundRectBorder(Canvas, CloseR, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius), TRectF.Empty,
        CloseFill, TAlphaColors.Null, AbsoluteOpacity);
    GlyphR := CloseR;
    DrawIconGlyph(Canvas, GlyphR, CloseGlyph, '', WinUIInfoBarCloseGlyphSize, Fore, AbsoluteOpacity);
  end;
end;

procedure TCWSFMXInfoBar.SetCloseState(const AHot, ADown: Boolean);
begin
  FCloseHot := AHot;
  FCloseDown := ADown;
  Repaint;
end;

procedure TCWSFMXInfoBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if (Button = TMouseButton.mbLeft) and FIsClosable and CloseButtonRect.Contains(TPointF.Create(X, Y)) then
  begin
    FCloseDown := True;
    FCloseHot := True;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBar.MouseMove(Shift: TShiftState; X, Y: Single);
var
  Hot: Boolean;
begin
  inherited;
  Hot := FIsClosable and CloseButtonRect.Contains(TPointF.Create(X, Y));
  if Hot <> FCloseHot then
  begin
    FCloseHot := Hot;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBar.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  WasDown: Boolean;
begin
  inherited;
  WasDown := FCloseDown;
  FCloseDown := False;
  Repaint;
  if WasDown and (Button = TMouseButton.mbLeft) and FIsClosable and
    CloseButtonRect.Contains(TPointF.Create(X, Y)) and not (csDesigning in ComponentState) then
    Close;
end;

procedure TCWSFMXInfoBar.DoMouseLeave;
begin
  inherited;
  if FCloseHot then
  begin
    FCloseHot := False;
    Repaint;
  end;
end;

procedure TCWSFMXInfoBar.Close;
var
  CanClose: Boolean;
begin
  CanClose := True;
  if Assigned(FOnClosing) then
    FOnClosing(Self, CanClose);
  if not CanClose then
    Exit;
  IsOpen := False;
  if Assigned(FOnClosed) then
    FOnClosed(Self);
end;

end.
