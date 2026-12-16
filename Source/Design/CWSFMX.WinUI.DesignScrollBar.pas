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

unit CWSFMX.WinUI.DesignScrollBar;

{ The vertical scroll bar of the design-time windows (items tree, property
  grid): the WinUI scroll bar of the CWSFMX controls (CWSFMX.WinUI.ScrollBox)
  drawn over the right edge of a VCL control.

  A needed bar is always shown as a 2 px line 3 px from the edge; after
  400 ms over the bar it grows (167 ms) into a 6 px pill on a rounded 12 px
  track with an arrow at each end, and contracts 500 ms after the pointer
  left the bar. Same sizes, glyphs and repeat times as the FMX
  bar. The pointer is polled (50 ms, 15 ms while animating), so no enter or
  leave message can be missed.

  The host owns the scrolling: OnGetRange tells the position (first row),
  the largest position and the page (rows in view); OnScroll sets a new
  position. The host calls Paint at the end of its own painting, forwards its
  mouse messages (MouseDown / MouseMove / MouseUp return True when the bar
  took them) and calls Changed when its range or size changes. }

interface

uses
  Winapi.Windows, System.Classes, System.Types, Vcl.Controls, Vcl.Graphics, Vcl.ExtCtrls;

type
  TDesignScrollRangeEvent = procedure(out APos, AMax, APage: Integer) of object;
  TDesignScrollEvent = procedure(APos: Integer) of object;

  TDesignScrollBar = class
  private
    FControl: TWinControl;
    FOnGetRange: TDesignScrollRangeEvent;
    FOnScroll: TDesignScrollEvent;
    FShow: Single;
    FExpand: Single;
    FExpandTarget: Single;
    FLastStep: UInt64;
    FBarSince: UInt64;
    FBarLeft: UInt64;
    FHotPart: Integer;
    FPressedPart: Integer;
    FDragOffset: Integer;
    FRepeat: TTimer;
    FPoll: TTimer;
    function S(const AValue: Integer): Integer;
    procedure GetRange(out APos, AMax, APage: Integer);
    procedure ScrollTo(const APos: Integer);
    function GetThumb(out AStart, ALength: Integer): Boolean;
    function PartAt(const Y: Integer): Integer;
    procedure StepPart(const APart: Integer);
    procedure RepeatTimer(Sender: TObject);
    procedure PollTimer(Sender: TObject);
  public
    constructor Create(const AControl: TWinControl);
    destructor Destroy; override;
    /// <summary>True when the content does not fit (there is something to scroll).</summary>
    function NeedBar: Boolean;
    /// <summary>The strip of the bar (12 px at the right edge), client coordinates.</summary>
    function BarRect: TRect;
    /// <summary>True when X lies on the shown bar: mouse there belongs to the bar.</summary>
    function IsOver(const X: Integer): Boolean;
    function Pressed: Boolean;
    /// <summary>Repaints the strip (after a change of the range or the size).</summary>
    procedure Changed;
    /// <summary>Draws the bar over what the host painted.</summary>
    procedure Paint(const C: TCanvas);
    function MouseDown(Button: TMouseButton; X, Y: Integer): Boolean;
    function MouseMove(X, Y: Integer): Boolean;
    function MouseUp: Boolean;
    property OnGetRange: TDesignScrollRangeEvent read FOnGetRange write FOnGetRange;
    property OnScroll: TDesignScrollEvent read FOnScroll write FOnScroll;
  end;

implementation

uses
  System.SysUtils, System.Math, Vcl.Forms, CWSFMX.WinUI.DesignTheme;

const
  BarSize = 12;               // ScrollBarSize
  BarArrowSize = 12;          // arrow RepeatButton cell
  BarArrowPadding = 4;        // ScrollBar*DecreaseMargin / IncreaseMargin
  BarArrowFont = 8;           // ScrollBarButtonArrowIconFontSize
  BarThumbMin = 30;
  BarThumbInset = 3;
  BarTrackRadius = 6;
  BarGlyphUp = #$EDDB;
  BarGlyphDown = #$EDDC;
  BarRepeatDelay = 250;       // RepeatButton.Delay
  BarRepeatInterval = 50;     // RepeatButton.Interval
  BarExpandDelay = 400;       // ScrollBarExpandBeginTime
  BarContractDelay = 500;     // ScrollBarContractBeginTime
  BarExpandDuration = 167;    // ScrollBarExpandDuration
  BarOpacityDuration = 83;    // ScrollBarOpacityChangeDuration
  BarAnimInterval = 15;
  BarIdleInterval = 50;

  PartNone = 0;
  PartUp = 1;
  PartPageUp = 2;
  PartThumb = 3;
  PartPageDown = 4;
  PartDown = 5;

function Approach(const AValue, ATarget, AStep: Single): Single;
begin
  if AValue < ATarget then
    Result := Min(ATarget, AValue + AStep)
  else
    Result := Max(ATarget, AValue - AStep);
end;

{ TDesignScrollBar }

constructor TDesignScrollBar.Create(const AControl: TWinControl);
begin
  inherited Create;
  FControl := AControl;
  FRepeat := TTimer.Create(nil);
  FRepeat.Enabled := False;
  FRepeat.OnTimer := RepeatTimer;
  FPoll := TTimer.Create(nil);
  FPoll.Interval := BarIdleInterval;
  FPoll.OnTimer := PollTimer;
  FPoll.Enabled := not (csDesigning in AControl.ComponentState);
end;

destructor TDesignScrollBar.Destroy;
begin
  FPoll.Free;
  FRepeat.Free;
  inherited;
end;

function TDesignScrollBar.S(const AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, FControl.CurrentPPI, 96);
end;

procedure TDesignScrollBar.GetRange(out APos, AMax, APage: Integer);
begin
  APos := 0;
  AMax := 0;
  APage := 1;
  if Assigned(FOnGetRange) then
    FOnGetRange(APos, AMax, APage);
  AMax := Max(0, AMax);
  APage := Max(1, APage);
  APos := EnsureRange(APos, 0, AMax);
end;

procedure TDesignScrollBar.ScrollTo(const APos: Integer);
var
  Pos, MaxPos, Page: Integer;
begin
  GetRange(Pos, MaxPos, Page);
  if Assigned(FOnScroll) and (EnsureRange(APos, 0, MaxPos) <> Pos) then
    FOnScroll(EnsureRange(APos, 0, MaxPos));
end;

function TDesignScrollBar.NeedBar: Boolean;
var
  Pos, MaxPos, Page: Integer;
begin
  GetRange(Pos, MaxPos, Page);
  Result := MaxPos > 0;
end;

function TDesignScrollBar.BarRect: TRect;
begin
  Result := TRect.Create(FControl.ClientWidth - S(BarSize), 0, FControl.ClientWidth,
    FControl.ClientHeight);
end;

function TDesignScrollBar.IsOver(const X: Integer): Boolean;
begin
  Result := (FShow > 0) and NeedBar and (X >= BarRect.Left);
end;

function TDesignScrollBar.Pressed: Boolean;
begin
  Result := FPressedPart <> PartNone;
end;

function TDesignScrollBar.GetThumb(out AStart, ALength: Integer): Boolean;
var
  Pos, MaxPos, Page, Track: Integer;
begin
  AStart := 0;
  ALength := 0;
  GetRange(Pos, MaxPos, Page);
  Track := FControl.ClientHeight - 2 * S(BarArrowSize);
  Result := (MaxPos > 0) and (Track > 0);
  if not Result then
    Exit;
  { Read fresh on every paint: the thumb follows the size of the window. }
  ALength := Min(Track, Max(S(BarThumbMin), MulDiv(Track, Page, MaxPos + Page)));
  AStart := S(BarArrowSize) + MulDiv(Track - ALength, Pos, MaxPos);
end;

function TDesignScrollBar.PartAt(const Y: Integer): Integer;
var
  Start, Len: Integer;
begin
  if Y < S(BarArrowSize) then
    Exit(PartUp);
  if Y >= FControl.ClientHeight - S(BarArrowSize) then
    Exit(PartDown);
  if not GetThumb(Start, Len) then
    Exit(PartNone);
  if Y < Start then
    Result := PartPageUp
  else if Y < Start + Len then
    Result := PartThumb
  else
    Result := PartPageDown;
end;

procedure TDesignScrollBar.Changed;
var
  R: TRect;
begin
  if not FControl.HandleAllocated then
    Exit;
  R := BarRect;
  InvalidateRect(FControl.Handle, R, False);
end;

procedure TDesignScrollBar.StepPart(const APart: Integer);
var
  Pos, MaxPos, Page, Start, Len: Integer;
  Pt: TPoint;
begin
  GetRange(Pos, MaxPos, Page);
  case APart of
    PartUp:
      ScrollTo(Pos - 1);
    PartDown:
      ScrollTo(Pos + 1);
    PartPageUp, PartPageDown:
      begin
        { Paging stops when the thumb reaches the pointer. }
        Pt := FControl.ScreenToClient(Mouse.CursorPos);
        if GetThumb(Start, Len) then
          if (APart = PartPageUp) and (Pt.Y < Start) then
            ScrollTo(Pos - Page)
          else if (APart = PartPageDown) and (Pt.Y >= Start + Len) then
            ScrollTo(Pos + Page);
      end;
  end;
end;

procedure TDesignScrollBar.RepeatTimer(Sender: TObject);
begin
  FRepeat.Interval := BarRepeatInterval;
  if (FPressedPart <> PartNone) and (FPressedPart = FHotPart) then
    StepPart(FPressedPart);
end;

procedure TDesignScrollBar.Paint(const C: TCanvas);
var
  Colors: TDesignColors;
  Bar, Cell, R: TRect;
  Start, Len, Thickness, Far: Integer;
  ThumbColor: TColor;

  procedure DrawArrow(const APart: Integer; const AGlyph: string; const ACell: TRect);
  var
    Box: TRect;
  begin
    if FHotPart = APart then
      C.Font.Color := BlendColor(Colors.Window, BlendColor(Colors.Window, Colors.Text, 0.80), FShow * FExpand)
    else
      C.Font.Color := BlendColor(Colors.Window, ThumbColor, FExpand);
    if (FPressedPart = APart) and (FHotPart = APart) then
      C.Font.Height := -MulDiv(S(BarArrowFont), 875, 1000)
    else
      C.Font.Height := -S(BarArrowFont);
    Box := ACell;
    InflateRect(Box, S(6), S(6)); // centered on the cell, not clipped by it
    DrawText(C.Handle, PChar(AGlyph), 1, Box, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  end;

begin
  if (FShow <= 0) or not NeedBar then
    Exit;
  Colors := DesignColors;
  { Faded in over the background, as the opacity of the WinUI bar. }
  ThumbColor := BlendColor(Colors.Window, BlendColor(Colors.Window, Colors.Text, 0.55), FShow);
  Bar := BarRect;
  if FExpand > 0 then
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := BlendColor(Colors.Window, BlendColor(Colors.Window, Colors.Text, 0.06), FShow * FExpand);
    C.Pen.Color := C.Brush.Color;
    C.Pen.Style := psSolid;
    C.RoundRect(Bar.Left, Bar.Top, Bar.Right, Bar.Bottom, S(BarTrackRadius) * 2, S(BarTrackRadius) * 2);
    C.Font.Name := DesignIconFont;
    C.Font.Style := [];
    C.Brush.Style := bsClear;
    Cell := TRect.Create(Bar.Left, S(BarArrowPadding), Bar.Right, S(BarArrowSize));
    DrawArrow(PartUp, BarGlyphUp, Cell);
    Cell := TRect.Create(Bar.Left, Bar.Bottom - S(BarArrowSize), Bar.Right, Bar.Bottom - S(BarArrowPadding));
    DrawArrow(PartDown, BarGlyphDown, Cell);
    C.Brush.Style := bsSolid;
  end;
  if not GetThumb(Start, Len) then
    Exit;
  Thickness := Max(1, Round(S(2) + S(4) * FExpand));
  Far := Bar.Right - S(BarThumbInset);
  R := TRect.Create(Far - Thickness, Start + S(BarThumbInset), Far, Start + Len - S(BarThumbInset));
  C.Brush.Style := bsSolid;
  C.Brush.Color := ThumbColor;
  C.Pen.Color := ThumbColor;
  C.Pen.Style := psSolid;
  C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, Thickness, Thickness);
end;

function TDesignScrollBar.MouseDown(Button: TMouseButton; X, Y: Integer): Boolean;
var
  Start, Len: Integer;
begin
  Result := (Button = mbLeft) and IsOver(X);
  if not Result then
    Exit;
  FPressedPart := PartAt(Y);
  FHotPart := FPressedPart;
  SetCapture(FControl.Handle);
  if FPressedPart = PartThumb then
  begin
    GetThumb(Start, Len);
    FDragOffset := Y - Start;
  end
  else if FPressedPart <> PartNone then
  begin
    StepPart(FPressedPart);
    FRepeat.Interval := BarRepeatDelay;
    FRepeat.Enabled := True;
  end;
  Changed;
end;

function TDesignScrollBar.MouseMove(X, Y: Integer): Boolean;
var
  Pos, MaxPos, Page, Track, Start, Len: Integer;
begin
  Result := FPressedPart <> PartNone;
  if FPressedPart <> PartThumb then
    Exit;
  GetRange(Pos, MaxPos, Page);
  GetThumb(Start, Len);
  Track := FControl.ClientHeight - 2 * S(BarArrowSize);
  if Track > Len then
    ScrollTo(Round((Y - FDragOffset - S(BarArrowSize)) * MaxPos / (Track - Len)));
end;

function TDesignScrollBar.MouseUp: Boolean;
begin
  Result := FPressedPart <> PartNone;
  if not Result then
    Exit;
  FRepeat.Enabled := False;
  FPressedPart := PartNone;
  ReleaseCapture;
  Changed;
end;

procedure TDesignScrollBar.PollTimer(Sender: TObject);
var
  Now: UInt64;
  Dt: Int64;
  Cursor, Pt: TPoint;
  Inside, OverBar, IsPressed: Boolean;
  ShowTarget, ExpandTarget, OldShow, OldExpand: Single;
  Part: Integer;
begin
  if not FControl.HandleAllocated or not FControl.Visible then
    Exit;
  Now := TThread.GetTickCount64;
  Dt := Int64(Now - FLastStep); // UInt64 difference: cast before any arithmetic
  if (FLastStep = 0) or (Dt > 200) then
    Dt := BarIdleInterval;
  FLastStep := Now;
  Cursor := Mouse.CursorPos;
  Pt := FControl.ScreenToClient(Cursor);
  IsPressed := FPressedPart <> PartNone;
  { Over the control or over one of its children (the in-place editor). }
  Inside := PtInRect(FControl.ClientRect, Pt) and
    ((WindowFromPoint(Cursor) = FControl.Handle) or IsChild(FControl.Handle, WindowFromPoint(Cursor)));
  OverBar := Inside and NeedBar and (Pt.X >= BarRect.Left);

  { A needed bar is always shown (thin); it never hides on its own. }
  ShowTarget := 0;
  if NeedBar then
    ShowTarget := 1;

  if OverBar or IsPressed then
  begin
    if FBarSince = 0 then
      FBarSince := Now;
    FBarLeft := 0;
  end
  else
  begin
    if FBarLeft = 0 then
      FBarLeft := Now;
    FBarSince := 0;
  end;
  if IsPressed then
    ExpandTarget := 1
  else if OverBar then
  begin
    if Int64(Now - FBarSince) >= BarExpandDelay then
      ExpandTarget := 1
    else
      ExpandTarget := FExpandTarget; // waiting: keep what it was
  end
  else if Int64(Now - FBarLeft) >= BarContractDelay then
    ExpandTarget := 0
  else
    ExpandTarget := FExpandTarget;
  if ShowTarget = 0 then
    ExpandTarget := 0;
  FExpandTarget := ExpandTarget;

  OldShow := FShow;
  OldExpand := FExpand;
  FShow := Approach(FShow, ShowTarget, Dt / BarOpacityDuration);
  FExpand := Approach(FExpand, ExpandTarget, Dt / BarExpandDuration);

  if OverBar and (FExpand > 0) then
    Part := PartAt(Pt.Y)
  else
    Part := PartNone;
  if IsPressed then
    Part := IfThen(PartAt(Pt.Y) = FPressedPart, FPressedPart, PartNone);
  if (FShow <> OldShow) or (FExpand <> OldExpand) or (Part <> FHotPart) then
  begin
    FHotPart := Part;
    Changed;
  end;
  if (FShow <> ShowTarget) or (FExpand <> ExpandTarget) then
    FPoll.Interval := BarAnimInterval
  else
    FPoll.Interval := BarIdleInterval;
end;

end.
