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
unit CWSFMX.WinUI.Animator;

{ One animation clock shared by all CWSFMX controls.

  Every control used to run its own 15 ms TTimer and measure elapsed time
  with GetTickCount64. Windows timers fire on the 15.6 ms system tick and
  GetTickCount64 moves in the same steps, so frames came 15.6 or 31.2 ms
  apart and beat against a 60/120/144 Hz display: the motion visibly
  stuttered next to WinUI, whose animations run on the compositor clock.

  TCWSFMXAnimator drives all animations from the FMX display link
  (IFMXDisplayLinkService; on Windows TDWMDisplayTimer, a thread that waits
  for the compositor clock / DwmFlush and delivers each frame on the main
  thread with TThread.Synchronize - WM_NULL to the FMX sync window, so it
  is also pumped by modal loops). It holds back a frame while a paint is
  still pending, so the controls never get ahead of what is shown. All
  clients of one frame get the same frame time (high resolution, ms), and
  they only update their state and call Repaint: FMX joins the
  invalidations into one paint.

  The clock runs only while there are subscribers. Without a display link,
  and for controls in the form designer, a 15 ms TTimer drives the ticks
  (the time stays high resolution).

  Main thread only. Unsubscribing (also by freeing the subscriber) during a
  tick is safe: the entry is cleared and the list is compacted after the
  tick. }

interface

uses
  System.SysUtils, System.Classes, FMX.Types, FMX.DisplayLink;

type
  /// <summary>Animation frame callback. AFrameMs is the frame time in ms
  ///   (TCWSFMXAnimator.NowMs during the tick).</summary>
  TCWSFMXAnimationTick = procedure(const AFrameMs: Double) of object;

  TCWSFMXAnimator = class sealed
  private type
    TClient = record
      Tick: TCWSFMXAnimationTick;
      Design: Boolean;
    end;
  private class var
    FInstance: TCWSFMXAnimator;
    FFinalized: Boolean;
    FLastNowMs: Double;
  private
    FClients: TArray<TClient>;
    FCount: Integer;
    FDispatching: Integer;
    FFrameMs: Double;
    FDisplayLink: IFMXDisplayLinkService;
    FLinkQueried: Boolean;
    FLinked: Boolean;
    FTimer: TTimer;
    constructor CreateInstance;
    function IndexOf(const ATick: TCWSFMXAnimationTick): Integer;
    procedure Compact;
    procedure UpdateDrivers;
    procedure DispatchFrame(const ADesign: Boolean; const AFrameMs: Double);
    procedure LinkTick(const ATime, ADeltaTime: Double);
    procedure TimerTick(Sender: TObject);
    class procedure ReleaseInstance; static;
  public
    destructor Destroy; override;
    /// <summary>Calls ATick on every display frame until Unsubscribe.
    ///   AHost: the control; in the form designer (csDesigning) the ticks
    ///   come from a plain timer instead of the display link.</summary>
    class procedure Subscribe(const ATick: TCWSFMXAnimationTick;
      const AHost: TComponent = nil); static;
    class procedure Unsubscribe(const ATick: TCWSFMXAnimationTick); static;
    class function IsSubscribed(const ATick: TCWSFMXAnimationTick): Boolean; static;
    /// <summary>Animation time in ms (high resolution). During a tick the
    ///   frame time shared by all clients, otherwise the current time.</summary>
    class function NowMs: Double; static;
    /// <summary>The current time in ms (high resolution), ignoring frames.</summary>
    class function ClockMs: Double; static;
  end;

  /// <summary>Drop-in replacement of an animation TTimer: while Enabled,
  ///   OnTimer is called on every frame of the shared animator. Interval is
  ///   kept only for source compatibility and ignored.</summary>
  TCWSFMXAnimationTimer = class
  private
    FHost: TComponent;
    FEnabled: Boolean;
    FInterval: Cardinal;
    FOnTimer: TNotifyEvent;
    procedure SetEnabled(const AValue: Boolean);
    procedure Tick(const AFrameMs: Double);
  public
    constructor Create(const AHost: TComponent);
    destructor Destroy; override;
    property Enabled: Boolean read FEnabled write SetEnabled;
    property Interval: Cardinal read FInterval write FInterval;
    property OnTimer: TNotifyEvent read FOnTimer write FOnTimer;
  end;

implementation

uses
  System.Math, System.Diagnostics, FMX.Platform;

const
  FallbackInterval = 15;

{ TCWSFMXAnimator }

constructor TCWSFMXAnimator.CreateInstance;
begin
  inherited Create;
end;

destructor TCWSFMXAnimator.Destroy;
begin
  if FLinked and (FDisplayLink <> nil) then
    FDisplayLink.Unsubscribe(LinkTick);
  FLinked := False;
  FDisplayLink := nil;
  FreeAndNil(FTimer);
  inherited;
end;

class procedure TCWSFMXAnimator.ReleaseInstance;
begin
  FFinalized := True;
  FreeAndNil(FInstance);
end;

class function TCWSFMXAnimator.ClockMs: Double;
begin
  Result := TStopwatch.GetTimeStamp * 1000.0 / TStopwatch.Frequency;
end;

class function TCWSFMXAnimator.NowMs: Double;
begin
  if (FInstance <> nil) and (FInstance.FDispatching > 0) then
    Result := FInstance.FFrameMs
  else
  begin
    // Remembered: the next frame time is never earlier, so an animation
    // started now never sees a negative elapsed time.
    Result := ClockMs;
    FLastNowMs := Result;
  end;
end;

function TCWSFMXAnimator.IndexOf(const ATick: TCWSFMXAnimationTick): Integer;
var
  I: Integer;
begin
  for I := 0 to FCount - 1 do
    if (TMethod(FClients[I].Tick).Code = TMethod(ATick).Code) and
      (TMethod(FClients[I].Tick).Data = TMethod(ATick).Data) then
      Exit(I);
  Result := -1;
end;

class function TCWSFMXAnimator.IsSubscribed(const ATick: TCWSFMXAnimationTick): Boolean;
begin
  Result := (FInstance <> nil) and Assigned(ATick) and (FInstance.IndexOf(ATick) >= 0);
end;

class procedure TCWSFMXAnimator.Subscribe(const ATick: TCWSFMXAnimationTick;
  const AHost: TComponent);
var
  Inst: TCWSFMXAnimator;
begin
  if not Assigned(ATick) or FFinalized then
    Exit;
  if FInstance = nil then
    FInstance := TCWSFMXAnimator.CreateInstance;
  Inst := FInstance;
  if Inst.IndexOf(ATick) >= 0 then
    Exit;
  if Inst.FCount = Length(Inst.FClients) then
    SetLength(Inst.FClients, Max(8, Inst.FCount * 2));
  Inst.FClients[Inst.FCount].Tick := ATick;
  Inst.FClients[Inst.FCount].Design := (AHost <> nil) and (csDesigning in AHost.ComponentState);
  Inc(Inst.FCount);
  // During a tick the drivers are updated once, after it (DispatchFrame).
  if Inst.FDispatching = 0 then
    Inst.UpdateDrivers;
end;

class procedure TCWSFMXAnimator.Unsubscribe(const ATick: TCWSFMXAnimationTick);
var
  Inst: TCWSFMXAnimator;
  I: Integer;
begin
  Inst := FInstance;
  if (Inst = nil) or not Assigned(ATick) then
    Exit;
  I := Inst.IndexOf(ATick);
  if I < 0 then
    Exit;
  // Cleared, not removed: a tick running now walks the list by index.
  Inst.FClients[I].Tick := nil;
  // During a tick DispatchFrame compacts and updates the drivers after it.
  if Inst.FDispatching = 0 then
  begin
    Inst.Compact;
    Inst.UpdateDrivers;
  end;
end;

procedure TCWSFMXAnimator.Compact;
var
  I, J: Integer;
begin
  J := 0;
  for I := 0 to FCount - 1 do
    if Assigned(FClients[I].Tick) then
    begin
      if I <> J then
        FClients[J] := FClients[I];
      Inc(J);
    end;
  for I := J to FCount - 1 do
    FClients[I].Tick := nil;
  FCount := J;
end;

procedure TCWSFMXAnimator.UpdateDrivers;
var
  I: Integer;
  NeedRun, NeedDesign: Boolean;
  NeedTimer: Boolean;
begin
  NeedRun := False;
  NeedDesign := False;
  for I := 0 to FCount - 1 do
    if Assigned(FClients[I].Tick) then
    begin
      if FClients[I].Design then
        NeedDesign := True
      else
        NeedRun := True;
    end;

  if NeedRun and not FLinkQueried then
  begin
    FLinkQueried := True;
    if not TPlatformServices.Current.SupportsPlatformService(IFMXDisplayLinkService, FDisplayLink) then
      FDisplayLink := nil;
  end;

  if NeedRun and (FDisplayLink <> nil) then
  begin
    if not FLinked then
    begin
      FLinked := True;
      FDisplayLink.Subscribe(LinkTick);
    end;
  end
  else if FLinked then
  begin
    FLinked := False;
    FDisplayLink.Unsubscribe(LinkTick);
  end;

  NeedTimer := NeedDesign or (NeedRun and not FLinked);
  if NeedTimer and (FTimer = nil) then
  begin
    FTimer := TTimer.Create(nil);
    FTimer.Enabled := False;
    FTimer.Interval := FallbackInterval;
    FTimer.OnTimer := TimerTick;
  end;
  if FTimer <> nil then
    FTimer.Enabled := NeedTimer;
end;

procedure TCWSFMXAnimator.DispatchFrame(const ADesign: Boolean; const AFrameMs: Double);
var
  I, Count: Integer;
  Tick: TCWSFMXAnimationTick;
begin
  { Never backwards: not before the previous frame, and not before a time
    an animation was started with (the display link takes the frame time on
    its thread, a moment before the tick reaches the main thread). }
  if FDispatching = 0 then
    FFrameMs := Max(FFrameMs, Max(AFrameMs, FLastNowMs));
  Inc(FDispatching);
  try
    // Clients subscribed during this tick are appended and run from the
    // next frame on; entries cleared during the tick are skipped. Only the
    // entries present now are walked: a client that unsubscribes and
    // subscribes again in its own tick (re-appended each time) would
    // otherwise keep this loop running forever and hang the main thread.
    Count := FCount;
    I := 0;
    while I < Count do
    begin
      if FClients[I].Design = ADesign then
      begin
        Tick := FClients[I].Tick;
        if Assigned(Tick) then
        try
          Tick(FFrameMs);
        except
          if Assigned(ApplicationHandleException) then
            ApplicationHandleException(Self)
          else
            raise;
        end;
      end;
      Inc(I);
    end;
  finally
    Dec(FDispatching);
    if FDispatching = 0 then
    begin
      Compact;
      UpdateDrivers;
    end;
  end;
end;

procedure TCWSFMXAnimator.LinkTick(const ATime, ADeltaTime: Double);
var
  Frame, Clock: Double;
begin
  { TDWMDisplayTimer gives the frame time on the TStopwatch scale (the
    compositor frame the paint will join). Another display link may use a
    different time base: then the time of the call is used. }
  Frame := ATime * 1000.0;
  Clock := ClockMs;
  if Abs(Frame - Clock) > 250 then
    Frame := Clock;
  DispatchFrame(False, Frame);
end;

procedure TCWSFMXAnimator.TimerTick(Sender: TObject);
var
  Clock: Double;
begin
  Clock := ClockMs;
  // Without a display link the runtime clients run on this timer too.
  if not FLinked then
    DispatchFrame(False, Clock);
  DispatchFrame(True, Clock);
end;

{ TCWSFMXAnimationTimer }

constructor TCWSFMXAnimationTimer.Create(const AHost: TComponent);
begin
  inherited Create;
  FHost := AHost;
  FInterval := FallbackInterval;
end;

destructor TCWSFMXAnimationTimer.Destroy;
begin
  // Freed during a tick (the host freed from an animation callback):
  // the animator skips the cleared entry.
  if FEnabled then
    TCWSFMXAnimator.Unsubscribe(Tick);
  inherited;
end;

procedure TCWSFMXAnimationTimer.SetEnabled(const AValue: Boolean);
begin
  if FEnabled = AValue then
    Exit;
  FEnabled := AValue;
  if AValue then
    TCWSFMXAnimator.Subscribe(Tick, FHost)
  else
    TCWSFMXAnimator.Unsubscribe(Tick);
end;

procedure TCWSFMXAnimationTimer.Tick(const AFrameMs: Double);
begin
  if FEnabled and Assigned(FOnTimer) then
    FOnTimer(Self);
end;

initialization

finalization
  TCWSFMXAnimator.ReleaseInstance;

end.
