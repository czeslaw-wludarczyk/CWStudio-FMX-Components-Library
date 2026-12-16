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

unit CWSFMX.WinUI.CalendarView;

{ TCWSFMXCalendarView - WinUI 3 CalendarView for FMX (no styles, no Skia).

  A month grid with a header that zooms out to the months of a year and the
  years of a decade. The control is 300 x 352 px, the size of the WinUI one,
  and paints the measured pixels of WinUI Gallery at 100 % scale. The drawing
  and the behaviour live in CWSFMX.WinUI.CalendarCore, shared with the
  flyout of TCWSFMXCalendarDatePicker.

  USAGE

  Drop the calendar from the palette on a form and read SelectedDate in
  OnSelectedDateChanged. In code:

    Cal := TCWSFMXCalendarView.Create(Self);
    Cal.Parent := Self;
    Cal.SelectedDate := Date;
    Cal.OnSelectedDateChanged := DayPicked;

  MOUSE AND KEYBOARD

  A click on a day selects it; the header button zooms out (month, year,
  decade) and a click on a month or a year zooms back in. The arrow buttons
  and the mouse wheel page the view. Arrow keys move the focused day, Page Up
  and Page Down change the month, Home and End go to the first and the last
  day of the month, Enter and Space select the focused day. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.CalendarCore, CWSFMX.WinUI.Animator;

type
  /// <summary>WinUI 3 CalendarView.</summary>
  TCWSFMXCalendarView = class(TControl, ICWSFMXPaletteClient)
  private
    FCore: TCWSFMXCalendarCore;
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FFirstDayOfWeek: TCWSFMXFirstDayOfWeek;
    FMinDate: TDate;
    FMaxDate: TDate;
    FLocale: string;
    FTimer: TCWSFMXAnimationTimer;
    FAnimate: Boolean;
    FOnSelectedDateChanged: TNotifyEvent;
    FOnDisplayDateChanged: TNotifyEvent;
    function GetPalette: TCWSFMXPalette;
    function GetSelectedDate: TDate;
    procedure SetSelectedDate(const AValue: TDate);
    function GetSelectionMode: TCWSFMXCalendarSelectionMode;
    procedure SetSelectionMode(const AValue: TCWSFMXCalendarSelectionMode);
    function GetDisplayDate: TDate;
    procedure SetDisplayDate(const AValue: TDate);
    function GetDisplayMode: TCWSFMXCalendarMode;
    procedure SetDisplayMode(const AValue: TCWSFMXCalendarMode);
    procedure SetFirstDayOfWeek(const AValue: TCWSFMXFirstDayOfWeek);
    procedure SetLocale(const AValue: string);
    procedure SetMinDate(const AValue: TDate);
    procedure SetMaxDate(const AValue: TDate);
    function IsMinDateStored: Boolean;
    function IsMaxDateStored: Boolean;
    function IsSelectedDateStored: Boolean;
    function IsDisplayDateStored: Boolean;
    procedure AnimationTimer(Sender: TObject);
    procedure SetAnimate(const AValue: Boolean);
    procedure CoreInvalidate;
    procedure CoreSelectionChanged;
    procedure CoreDisplayChanged;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure Paint; override;
    procedure Loaded; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure DoMouseLeave; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure EnabledChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Theme palette used for painting.</summary>
    property Palette: TCWSFMXPalette read GetPalette;
    /// <summary>The drawing and behaviour core (for tests and subclasses).</summary>
    property Core: TCWSFMXCalendarCore read FCore;
  published
    /// <summary>The selected day; 0 = none.</summary>
    property SelectedDate: TDate read GetSelectedDate write SetSelectedDate stored IsSelectedDateStored;
    /// <summary>Any day of the month shown (the year in year mode, a year of the
    /// decade in decade mode).</summary>
    property DisplayDate: TDate read GetDisplayDate write SetDisplayDate stored IsDisplayDateStored;
    /// <summary>Month, year or decade view.</summary>
    property DisplayMode: TCWSFMXCalendarMode read GetDisplayMode write SetDisplayMode default cmMonth;
    /// <summary>Scrolls the days, zooms between month, year and decade and slides paged years the way WinUI does.</summary>
    property Animate: Boolean read FAnimate write SetAnimate default True;
    property SelectionMode: TCWSFMXCalendarSelectionMode read GetSelectionMode write SetSelectionMode
      default csmSingle;
    /// <summary>First day of the week; fdwSystem takes the one of the Windows locale.</summary>
    property FirstDayOfWeek: TCWSFMXFirstDayOfWeek read FFirstDayOfWeek write SetFirstDayOfWeek default fdwSystem;
    /// <summary>Earliest selectable date; 0 = 100 years back from today.</summary>
    /// <summary>Locale name of the day and month names, for example en-US; empty takes the locale of the user.</summary>
    property Locale: string read FLocale write SetLocale;
    property MinDate: TDate read FMinDate write SetMinDate stored IsMinDateStored;
    /// <summary>Latest selectable date; 0 = 100 years ahead of today.</summary>
    property MaxDate: TDate read FMaxDate write SetMaxDate stored IsMaxDateStored;
    property OnSelectedDateChanged: TNotifyEvent read FOnSelectedDateChanged write FOnSelectedDateChanged;
    property OnDisplayDateChanged: TNotifyEvent read FOnDisplayDateChanged write FOnDisplayDateChanged;
    property Align;
    property Anchors;
    property CanFocus default True;
    property Enabled;
    property Height;
    property HitTest default True;
    property Margins;
    property Opacity;
    property Padding;
    property PopupMenu;
    property Position;
    property Size;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property Width;
    property OnClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
  end;

implementation

uses
  System.SysUtils, System.Math, System.DateUtils;

{ TCWSFMXCalendarView }

constructor TCWSFMXCalendarView.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TCWSFMXCalendarCore.Create;
  FCore.OnInvalidate := CoreInvalidate;
  FCore.OnSelectionChanged := CoreSelectionChanged;
  FCore.OnDisplayChanged := CoreDisplayChanged;
  FMinDate := 0;
  FMaxDate := 0;
  FAnimate := True;
  CanFocus := True;
  TabStop := True;
  HitTest := True;
  // Disabled colors come from the palette, not from FMX's DisabledOpacity.
  DisabledOpacity := 1;
  SetSize(TCWSFMXCalendarCore.ViewWidth, TCWSFMXCalendarCore.ViewHeight);
end;

destructor TCWSFMXCalendarView.Destroy;
begin
  FTimer.Free;
  FCore.Free;
  inherited;
end;

procedure TCWSFMXCalendarView.Loaded;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXCalendarView.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXCalendarView.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXCalendarView.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCalendarView.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

procedure TCWSFMXCalendarView.CoreInvalidate;
begin
  Repaint;
  // A scroll or a zoom started: the timer repaints until it ends.
  if FCore.Animating and ((FTimer = nil) or not FTimer.Enabled) then
  begin
    if FTimer = nil then
    begin
      FTimer := TCWSFMXAnimationTimer.Create(Self);
      FTimer.OnTimer := AnimationTimer;
    end;
    FTimer.Enabled := True;
  end;
end;

procedure TCWSFMXCalendarView.AnimationTimer(Sender: TObject);
begin
  if not FCore.Tick then
    FTimer.Enabled := False;
end;

procedure TCWSFMXCalendarView.SetAnimate(const AValue: Boolean);
begin
  FAnimate := AValue;
  FCore.Animate := AValue;
end;

procedure TCWSFMXCalendarView.CoreSelectionChanged;
begin
  if not (csLoading in ComponentState) and Assigned(FOnSelectedDateChanged) then
    FOnSelectedDateChanged(Self);
end;

procedure TCWSFMXCalendarView.CoreDisplayChanged;
begin
  if not (csLoading in ComponentState) and Assigned(FOnDisplayDateChanged) then
    FOnDisplayDateChanged(Self);
end;

function TCWSFMXCalendarView.GetSelectedDate: TDate;
begin
  Result := FCore.SelectedDate;
end;

procedure TCWSFMXCalendarView.SetSelectedDate(const AValue: TDate);
begin
  FCore.SelectedDate := AValue;
  if (AValue <> 0) and (csLoading in ComponentState) = False then
    FCore.DisplayDate := FCore.SelectedDate;
end;

function TCWSFMXCalendarView.IsSelectedDateStored: Boolean;
begin
  Result := FCore.SelectedDate <> 0;
end;

function TCWSFMXCalendarView.GetDisplayDate: TDate;
begin
  Result := FCore.DisplayDate;
end;

procedure TCWSFMXCalendarView.SetDisplayDate(const AValue: TDate);
begin
  FCore.DisplayDate := AValue;
end;

function TCWSFMXCalendarView.IsDisplayDateStored: Boolean;
var
  D: TDate;
begin
  // The month shown follows the selection (or today) unless it was set apart.
  D := FCore.DisplayDate;
  Result := (FCore.SelectedDate = 0) and (FCore.Mode = cmMonth) and
    ((YearOf(D) <> YearOf(Date)) or (MonthOf(D) <> MonthOf(Date)));
end;

function TCWSFMXCalendarView.GetDisplayMode: TCWSFMXCalendarMode;
begin
  Result := FCore.Mode;
end;

procedure TCWSFMXCalendarView.SetDisplayMode(const AValue: TCWSFMXCalendarMode);
begin
  FCore.Mode := AValue;
end;

function TCWSFMXCalendarView.GetSelectionMode: TCWSFMXCalendarSelectionMode;
begin
  Result := FCore.SelectionMode;
end;

procedure TCWSFMXCalendarView.SetSelectionMode(const AValue: TCWSFMXCalendarSelectionMode);
begin
  FCore.SelectionMode := AValue;
  if AValue = csmNone then
    FCore.SelectedDate := 0;
end;

procedure TCWSFMXCalendarView.SetFirstDayOfWeek(const AValue: TCWSFMXFirstDayOfWeek);
begin
  if AValue = FFirstDayOfWeek then
    Exit;
  FFirstDayOfWeek := AValue;
  if AValue = fdwSystem then
    FCore.FirstDayOfWeek := TCWSFMXCalendarCore.SystemFirstDay(FLocale)
  else
    FCore.FirstDayOfWeek := Ord(AValue);
end;

procedure TCWSFMXCalendarView.SetLocale(const AValue: string);
begin
  if AValue = FLocale then
    Exit;
  FLocale := AValue;
  FCore.Locale := AValue;
  if FFirstDayOfWeek <> fdwSystem then
    FCore.FirstDayOfWeek := Ord(FFirstDayOfWeek);
end;

procedure TCWSFMXCalendarView.SetMinDate(const AValue: TDate);
begin
  FMinDate := AValue;
  if AValue = 0 then
    FCore.MinDate := EncodeDate(YearOf(Date) - 100, 1, 1)
  else
    FCore.MinDate := AValue;
end;

procedure TCWSFMXCalendarView.SetMaxDate(const AValue: TDate);
begin
  FMaxDate := AValue;
  if AValue = 0 then
    FCore.MaxDate := EncodeDate(YearOf(Date) + 100, 12, 31)
  else
    FCore.MaxDate := AValue;
end;

function TCWSFMXCalendarView.IsMinDateStored: Boolean;
begin
  Result := FMinDate <> 0;
end;

function TCWSFMXCalendarView.IsMaxDateStored: Boolean;
begin
  Result := FMaxDate <> 0;
end;

procedure TCWSFMXCalendarView.Paint;
begin
  if Trunc(Date) <> Trunc(FCore.Today) then
    FCore.Today := Date;
  FCore.Paint(Canvas, PointF(0, 0), Palette,
    IsPixelAligned(Canvas, TSizeF.Create(TCWSFMXCalendarCore.ViewWidth, TCWSFMXCalendarCore.ViewHeight)),
    AbsoluteOpacity);
end;

procedure TCWSFMXCalendarView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if Button = TMouseButton.mbLeft then
    FCore.MouseDown(X, Y);
end;

procedure TCWSFMXCalendarView.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  FCore.MouseMove(X, Y);
end;

procedure TCWSFMXCalendarView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if Button = TMouseButton.mbLeft then
    FCore.MouseUp(X, Y);
end;

procedure TCWSFMXCalendarView.MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean);
begin
  inherited;
  if Handled then
    Exit;
  FCore.MouseWheel(WheelDelta);
  Handled := True;
end;

procedure TCWSFMXCalendarView.DoMouseLeave;
begin
  inherited;
  FCore.MouseLeave;
end;

procedure TCWSFMXCalendarView.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
begin
  inherited;
  if FCore.KeyDown(Key, Shift) then
    Key := 0;
end;

procedure TCWSFMXCalendarView.DoEnter;
begin
  inherited;
  FCore.Focused := True;
end;

procedure TCWSFMXCalendarView.DoExit;
begin
  inherited;
  FCore.Focused := False;
end;

procedure TCWSFMXCalendarView.EnabledChanged;
begin
  inherited;
  FCore.MouseLeave;
  Repaint;
end;

end.
