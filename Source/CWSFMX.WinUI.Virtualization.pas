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

unit CWSFMX.WinUI.Virtualization;

{ Data virtualization helpers without any visual part, shared by the controls
  that show more items than they keep (VirtualMode of TCWSFMXTableView and of
  TCWSFMXListView).

  TCWSFMXIndexRanges    a set of indices stored as ranges, for a selection of
                        "all of 1,000,000 rows but three" in four records
  TCWSFMXRangeTracker   the rows a viewport needs: the visible ones and a
                        buffer on each side; tells when they change
                        (the job of IItemsRangeInfo in WinUI)
  TCWSFMXRangeNotifier  the OnRangeNeeded and OnLoadMore events of a control:
                        when they are due, and how they reach the application
  TCWSFMXPageCache<T>   rows already fetched, kept in pages; the page used
                        longest ago goes first

  USAGE

    Selected := TCWSFMXIndexRanges.Create;
    Selected.AddRange(0, 999999);
    Selected.Remove(41);
    for Range in Selected do          // 0..40, 42..999999
      ExportRows(Range.First, Range.Last);

    if Tracker.Update(TopRow, BottomRow, RowCount) and not Tracker.IsEmpty then
      LoadRows(Tracker.First, Tracker.Last);

    if not Cache.TryGet(Row, Text) then
    begin
      Text := ReadRow(Row);
      Cache.Put(Row, Text);
    end;

  Nothing here is thread safe: use an instance from one thread (the UI thread
  for the controls). }

interface

uses
  System.Classes, System.Generics.Collections, FMX.Types;

const
  /// <summary>Buffer of a TCWSFMXRangeTracker on each side, in viewports.</summary>
  WinUIVirtualBufferViewports = 1;
  /// <summary>Rows in a page and pages in a TCWSFMXPageCache.</summary>
  WinUIVirtualPageSize = 100;
  WinUIVirtualMaxPages = 64;
  /// <summary>The least ms between two OnRangeNeeded while scrolling.</summary>
  WinUIVirtualRangeInterval = 100;

type
  /// <summary>The indices First..Last, both included.</summary>
  TCWSFMXIndexRange = record
    First: Integer;
    Last: Integer;
    constructor Create(const AFirst, ALast: Integer);
    /// <summary>Number of indices.</summary>
    function Count: Integer;
    function Contains(const AIndex: Integer): Boolean;
  end;

  /// <summary>A set of indices (0 .. MaxInt - 1) kept as sorted ranges that
  /// neither overlap nor touch. The memory and the cost of a change follow the
  /// number of ranges, not of indices; Contains is a binary search. Negative
  /// indices are ignored.</summary>
  TCWSFMXIndexRanges = class
  private
    FRanges: TList<TCWSFMXIndexRange>;
    FCount: Integer;
    { The first range that ends at AIndex or later; RangeCount when none. }
    function Find(const AIndex: Integer): Integer;
    function GetRange(const AIndex: Integer): TCWSFMXIndexRange;
    function GetRangeCount: Integer;
    class function ClampRange(var AFirst, ALast: Integer): Boolean; static;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>The methods that change the set return True when they did.</summary>
    function Add(const AIndex: Integer): Boolean;
    function AddRange(const AFirst, ALast: Integer): Boolean;
    function Remove(const AIndex: Integer): Boolean;
    function RemoveRange(const AFirst, ALast: Integer): Boolean;
    function Clear: Boolean;
    /// <summary>Removes the indices from ACount up (the list got shorter).</summary>
    function Truncate(const ACount: Integer): Boolean;
    function Contains(const AIndex: Integer): Boolean;
    /// <summary>for Range in Ranges do ... (ascending). Do not change the set
    /// inside the loop.</summary>
    function GetEnumerator: TList<TCWSFMXIndexRange>.TEnumerator;
    /// <summary>Number of indices in the set.</summary>
    property Count: Integer read FCount;
    /// <summary>Smallest index, -1 when the set is empty.</summary>
    function FirstIndex: Integer;
    property RangeCount: Integer read GetRangeCount;
    property Ranges[const AIndex: Integer]: TCWSFMXIndexRange read GetRange; default;
  end;

  /// <summary>Follows the rows a viewport needs: the visible rows and Buffer
  /// viewports before and after them, inside 0 .. count - 1.</summary>
  TCWSFMXRangeTracker = class
  private
    FBuffer: Single;
    FFirst: Integer;
    FLast: Integer;
    FKnown: Boolean;
    procedure SetBuffer(const Value: Single);
  public
    constructor Create;
    /// <summary>The needed rows for a viewport; False (and 0, -1) when there
    /// are none. Changes nothing.</summary>
    function Compute(const AFirstVisible, ALastVisible, ACount: Integer; out AFirst, ALast: Integer): Boolean;
    /// <summary>Takes a new viewport. True when the needed rows are not the
    /// ones of the last call, or on the first call after Reset; First and Last
    /// then hold them.</summary>
    function Update(const AFirstVisible, ALastVisible, ACount: Integer): Boolean;
    /// <summary>Forgets the range: the next Update reports it again.</summary>
    procedure Reset;
    /// <summary>No rows are needed (no rows, or nothing visible).</summary>
    function IsEmpty: Boolean;
    property First: Integer read FFirst;
    property Last: Integer read FLast;
    /// <summary>Rows kept ready on each side, in viewports (default 1).
    /// Setting it forgets the range.</summary>
    property Buffer: Single read FBuffer write SetBuffer;
  end;

  /// <summary>The rows or items AFirst..ALast will be needed.</summary>
  TCWSFMXRangeNeededEvent = procedure(Sender: TObject; const AFirst, ALast: Integer) of object;

  /// <summary>The rows in view (ALast may lie behind the last row) and the
  /// number of rows; False while there is nothing to report (no virtual mode,
  /// an update, no height).</summary>
  TCWSFMXVirtualViewFunc = function(out AFirst, ALast, ACount: Integer): Boolean of object;

  /// <summary>Fires OnRangeNeeded and OnLoadMore of a virtual control. They run
  /// from the message loop, at most one of them waiting, never from a paint, a
  /// scroll or a setter, and not after the notifier is freed. A handler may
  /// free the control.</summary>
  TCWSFMXRangeNotifier = class
  private
    FSender: TObject;
    FGetView: TCWSFMXVirtualViewFunc;
    FTracker: TCWSFMXRangeTracker;
    FAlive: IInterface;
    FQueued: Boolean;
    FTime: Double;      // last OnRangeNeeded
    FTimer: TTimer;
    FHasMoreItems: Boolean;
    FLoadMoreAsked: Boolean;
    FOnRangeNeeded: TCWSFMXRangeNeededEvent;
    FOnLoadMore: TNotifyEvent;
    procedure SetHasMoreItems(const Value: Boolean);
    procedure SetOnRangeNeeded(const Value: TCWSFMXRangeNeededEvent);
    procedure Post;
    procedure TimerTick(Sender: TObject);
    procedure Notify;
  public
    /// <summary>ASender is the Sender of the events.</summary>
    constructor Create(const ASender: TObject; const AGetView: TCWSFMXVirtualViewFunc);
    destructor Destroy; override;
    /// <summary>The view, the count or a property here changed: looks from the
    /// message loop what is due, at most every WinUIVirtualRangeInterval after
    /// an OnRangeNeeded.</summary>
    procedure Queue;
    /// <summary>All the data changed: the range is reported again and more
    /// may be asked for again.</summary>
    procedure Reset;
    /// <summary>The number of rows changed: more may be asked for again.</summary>
    procedure CountChanged;
    /// <summary>Writing it, also True again, lets OnLoadMore fire once more.</summary>
    property HasMoreItems: Boolean read FHasMoreItems write SetHasMoreItems;
    /// <summary>Fires when the needed range (TCWSFMXRangeTracker) changed.</summary>
    property OnRangeNeeded: TCWSFMXRangeNeededEvent read FOnRangeNeeded write SetOnRangeNeeded;
    /// <summary>Fires with HasMoreItems when the needed range reaches the last
    /// row or there are no rows; once until CountChanged, Reset or HasMoreItems.</summary>
    property OnLoadMore: TNotifyEvent read FOnLoadMore write FOnLoadMore;
  end;

  /// <summary>Values by row index, kept in pages of PageSize rows. At most
  /// MaxPages pages stay; the one used longest ago is dropped first.</summary>
  TCWSFMXPageCache<T> = class
  private type
    TPage = class
      Values: TArray<T>;
      Present: TArray<Boolean>;
      Used: Integer;
      Stamp: Int64;
    end;
  private
    FPages: TObjectDictionary<Integer, TPage>;
    FPageSize: Integer;
    FMaxPages: Integer;
    FClock: Int64;
    procedure SetMaxPages(const Value: Integer);
    function GetPageCount: Integer;
    procedure Touch(const APage: TPage);
    { Drops the oldest pages until at most ACount are left. }
    procedure Evict(const ACount: Integer);
  public
    constructor Create(const APageSize: Integer = WinUIVirtualPageSize;
      const AMaxPages: Integer = WinUIVirtualMaxPages);
    destructor Destroy; override;
    /// <summary>The value of a row; False when it is not in the cache. Counts
    /// as a use of its page.</summary>
    function TryGet(const ARow: Integer; out AValue: T): Boolean;
    /// <summary>Stores (or replaces) the value of a row; a negative row is
    /// ignored.</summary>
    procedure Put(const ARow: Integer; const AValue: T);
    /// <summary>Forgets the rows AFirst..ALast.</summary>
    procedure Invalidate(const AFirst, ALast: Integer);
    procedure Clear;
    property PageSize: Integer read FPageSize;
    property MaxPages: Integer read FMaxPages write SetMaxPages;
    /// <summary>Pages held now.</summary>
    property PageCount: Integer read GetPageCount;
  end;

/// <summary>The exact offset for a position from a scroll bar, which knows the
/// offset and the range (AOffset, ARange) only rounded to Single: its end is
/// the exact end, and a step from the rounded offset is made from the exact
/// one.</summary>
function WinUIExactScrollPosition(const APosition: Single; const AOffset, ARange: Double): Double;

implementation

uses
  System.SysUtils, System.Math, CWSFMX.WinUI.Animator;

const
  SingleExactPixels = 16777216; // 2^24: a Single holds every whole number up to here

type
  /// <summary>Tells a queued call whether its notifier still exists.</summary>
  TNotifierAliveFlag = class(TInterfacedObject)
  public
    Alive: Boolean;
  end;

function WinUIExactScrollPosition(const APosition: Single; const AOffset, ARange: Double): Double;
var
  SingleOffset, SingleRange: Single;
begin
  Result := APosition;
  if ARange <= SingleExactPixels then
    Exit;
  SingleOffset := AOffset;
  SingleRange := ARange;
  if APosition >= SingleRange then
    Result := ARange
  else if AOffset > SingleExactPixels then
    Result := AOffset + (Result - SingleOffset);
end;

{ TCWSFMXIndexRange }

constructor TCWSFMXIndexRange.Create(const AFirst, ALast: Integer);
begin
  First := AFirst;
  Last := ALast;
end;

function TCWSFMXIndexRange.Count: Integer;
begin
  Result := Last - First + 1;
end;

function TCWSFMXIndexRange.Contains(const AIndex: Integer): Boolean;
begin
  Result := (AIndex >= First) and (AIndex <= Last);
end;

{ TCWSFMXIndexRanges }

constructor TCWSFMXIndexRanges.Create;
begin
  inherited;
  FRanges := TList<TCWSFMXIndexRange>.Create;
end;

destructor TCWSFMXIndexRanges.Destroy;
begin
  FRanges.Free;
  inherited;
end;

class function TCWSFMXIndexRanges.ClampRange(var AFirst, ALast: Integer): Boolean;
begin
  // MaxInt itself stays out, so that Last + 1 and Count never overflow.
  AFirst := Max(AFirst, 0);
  ALast := Min(ALast, MaxInt - 1);
  Result := AFirst <= ALast;
end;

function TCWSFMXIndexRanges.Find(const AIndex: Integer): Integer;
var
  Low, High, Middle: Integer;
begin
  Low := 0;
  High := FRanges.Count;
  while Low < High do
  begin
    Middle := (Low + High) div 2;
    if FRanges.List[Middle].Last < AIndex then
      Low := Middle + 1
    else
      High := Middle;
  end;
  Result := Low;
end;

function TCWSFMXIndexRanges.GetRange(const AIndex: Integer): TCWSFMXIndexRange;
begin
  Result := FRanges[AIndex];
end;

function TCWSFMXIndexRanges.GetRangeCount: Integer;
begin
  Result := FRanges.Count;
end;

function TCWSFMXIndexRanges.GetEnumerator: TList<TCWSFMXIndexRange>.TEnumerator;
begin
  Result := FRanges.GetEnumerator;
end;

function TCWSFMXIndexRanges.FirstIndex: Integer;
begin
  if FRanges.Count = 0 then
    Result := -1
  else
    Result := FRanges.List[0].First;
end;

function TCWSFMXIndexRanges.Contains(const AIndex: Integer): Boolean;
var
  I: Integer;
begin
  I := Find(AIndex);
  Result := (I < FRanges.Count) and (FRanges.List[I].First <= AIndex);
end;

function TCWSFMXIndexRanges.Add(const AIndex: Integer): Boolean;
begin
  Result := AddRange(AIndex, AIndex);
end;

function TCWSFMXIndexRanges.AddRange(const AFirst, ALast: Integer): Boolean;
var
  Range: TCWSFMXIndexRange;
  I, J, Old: Integer;
begin
  Range := TCWSFMXIndexRange.Create(AFirst, ALast);
  if not ClampRange(Range.First, Range.Last) then
    Exit(False);
  // I..J - 1: the ranges that overlap or touch the new one; they become one.
  I := Find(Range.First - 1);
  J := I;
  Old := 0;
  while (J < FRanges.Count) and (FRanges.List[J].First <= Range.Last + 1) do
  begin
    Inc(Old, FRanges.List[J].Count);
    Inc(J);
  end;
  if J > I then
  begin
    Range.First := Min(Range.First, FRanges.List[I].First);
    Range.Last := Max(Range.Last, FRanges.List[J - 1].Last);
    Result := Range.Count <> Old;
    if not Result then
      Exit;
    FRanges[I] := Range;
    if J - I > 1 then
      FRanges.DeleteRange(I + 1, J - I - 1);
  end
  else
  begin
    FRanges.Insert(I, Range);
    Result := True;
  end;
  Inc(FCount, Range.Count - Old);
end;

function TCWSFMXIndexRanges.Remove(const AIndex: Integer): Boolean;
begin
  Result := RemoveRange(AIndex, AIndex);
end;

function TCWSFMXIndexRanges.RemoveRange(const AFirst, ALast: Integer): Boolean;
var
  First, Last, I, J: Integer;
  Head, Tail: TCWSFMXIndexRange;
begin
  First := AFirst;
  Last := ALast;
  if not ClampRange(First, Last) then
    Exit(False);
  // I..J - 1: the ranges that overlap the removed one.
  I := Find(First);
  J := I;
  while (J < FRanges.Count) and (FRanges.List[J].First <= Last) do
  begin
    Dec(FCount, FRanges.List[J].Count);
    Inc(J);
  end;
  Result := J > I;
  if not Result then
    Exit;
  // What is left before and after the removed indices.
  Head := TCWSFMXIndexRange.Create(FRanges.List[I].First, First - 1);
  Tail := TCWSFMXIndexRange.Create(Last + 1, FRanges.List[J - 1].Last);
  FRanges.DeleteRange(I, J - I);
  if Tail.First <= Tail.Last then
  begin
    FRanges.Insert(I, Tail);
    Inc(FCount, Tail.Count);
  end;
  if Head.First <= Head.Last then
  begin
    FRanges.Insert(I, Head);
    Inc(FCount, Head.Count);
  end;
end;

function TCWSFMXIndexRanges.Clear: Boolean;
begin
  Result := FRanges.Count > 0;
  FRanges.Clear;
  FCount := 0;
end;

function TCWSFMXIndexRanges.Truncate(const ACount: Integer): Boolean;
begin
  Result := RemoveRange(ACount, MaxInt);
end;

{ TCWSFMXRangeTracker }

constructor TCWSFMXRangeTracker.Create;
begin
  inherited;
  FBuffer := WinUIVirtualBufferViewports;
  Reset;
end;

procedure TCWSFMXRangeTracker.Reset;
begin
  FKnown := False;
  FFirst := 0;
  FLast := -1;
end;

procedure TCWSFMXRangeTracker.SetBuffer(const Value: Single);
begin
  if FBuffer <> Max(0, Value) then
  begin
    FBuffer := Max(0, Value);
    Reset;
  end;
end;

function TCWSFMXRangeTracker.IsEmpty: Boolean;
begin
  Result := FLast < FFirst;
end;

function TCWSFMXRangeTracker.Compute(const AFirstVisible, ALastVisible, ACount: Integer;
  out AFirst, ALast: Integer): Boolean;
var
  Extra: Int64;
begin
  AFirst := Max(0, AFirstVisible);
  ALast := Min(ALastVisible, ACount - 1);
  Result := AFirst <= ALast;
  if not Result then
  begin
    AFirst := 0;
    ALast := -1;
    Exit;
  end;
  // The viewport as given, also where the rows end inside it.
  Extra := Ceil(FBuffer * (Int64(ALastVisible) - AFirstVisible + 1));
  AFirst := Max(Int64(0), AFirst - Extra);
  ALast := Min(Int64(ACount) - 1, ALast + Extra);
end;

function TCWSFMXRangeTracker.Update(const AFirstVisible, ALastVisible, ACount: Integer): Boolean;
var
  NewFirst, NewLast: Integer;
begin
  Compute(AFirstVisible, ALastVisible, ACount, NewFirst, NewLast);
  Result := not FKnown or (NewFirst <> FFirst) or (NewLast <> FLast);
  FKnown := True;
  FFirst := NewFirst;
  FLast := NewLast;
end;

{ TCWSFMXRangeNotifier }

constructor TCWSFMXRangeNotifier.Create(const ASender: TObject; const AGetView: TCWSFMXVirtualViewFunc);
begin
  inherited Create;
  FSender := ASender;
  FGetView := AGetView;
  FTracker := TCWSFMXRangeTracker.Create;
  FTime := -WinUIVirtualRangeInterval;
  FAlive := TNotifierAliveFlag.Create;
  TNotifierAliveFlag(FAlive as TObject).Alive := True;
end;

destructor TCWSFMXRangeNotifier.Destroy;
begin
  TNotifierAliveFlag(FAlive as TObject).Alive := False;
  FTimer.Free;
  FTracker.Free;
  inherited;
end;

procedure TCWSFMXRangeNotifier.SetHasMoreItems(const Value: Boolean);
begin
  FHasMoreItems := Value;
  FLoadMoreAsked := False;
end;

procedure TCWSFMXRangeNotifier.SetOnRangeNeeded(const Value: TCWSFMXRangeNeededEvent);
begin
  FOnRangeNeeded := Value;
  FTracker.Reset;
end;

procedure TCWSFMXRangeNotifier.Reset;
begin
  FTracker.Reset;
  FLoadMoreAsked := False;
end;

procedure TCWSFMXRangeNotifier.CountChanged;
begin
  FLoadMoreAsked := False;
end;

procedure TCWSFMXRangeNotifier.Queue;
var
  Wait: Integer;
begin
  if FQueued then
    Exit;
  FQueued := True;
  { The first change is reported at once; while the control keeps scrolling the
    ones that follow within the interval become one, with the range of then. }
  Wait := Ceil(EnsureRange(FTime + WinUIVirtualRangeInterval - TCWSFMXAnimator.NowMs, 0, WinUIVirtualRangeInterval));
  if Wait = 0 then
  begin
    Post;
    Exit;
  end;
  if FTimer = nil then
  begin
    FTimer := TTimer.Create(nil);
    FTimer.Enabled := False;
    FTimer.OnTimer := TimerTick;
  end;
  FTimer.Interval := Wait;
  FTimer.Enabled := True;
end;

procedure TCWSFMXRangeNotifier.TimerTick(Sender: TObject);
begin
  FTimer.Enabled := False;
  // Not from the timer itself: a handler may free the control with its timer.
  Post;
end;

procedure TCWSFMXRangeNotifier.Post;
var
  AliveRef: IInterface;
begin
  AliveRef := FAlive;
  TThread.ForceQueue(nil,
    procedure
    begin
      // AliveRef keeps the flag alive even when the notifier is gone by now.
      if TNotifierAliveFlag(AliveRef as TObject).Alive then
        Notify;
    end);
end;

procedure TCWSFMXRangeNotifier.Notify;
var
  AliveRef: IInterface;
  Top, Bottom, Count, First, Last: Integer;
begin
  FQueued := False;
  // After an update the control comes back with Queue.
  if not FGetView(Top, Bottom, Count) then
    Exit;
  AliveRef := FAlive;
  if Assigned(FOnRangeNeeded) and FTracker.Update(Top, Bottom, Count) and not FTracker.IsEmpty then
  begin
    FTime := TCWSFMXAnimator.NowMs;
    FOnRangeNeeded(FSender, FTracker.First, FTracker.Last);
    if not TNotifierAliveFlag(AliveRef as TObject).Alive then
      Exit;
  end;
  if not FHasMoreItems or FLoadMoreAsked or not Assigned(FOnLoadMore) or not FGetView(Top, Bottom, Count) then
    Exit;
  FTracker.Compute(Top, Bottom, Count, First, Last);
  // Without rows Last is -1, the end of nothing: the first rows are loaded too.
  if Last = Count - 1 then
  begin
    FLoadMoreAsked := True;
    FOnLoadMore(FSender);
  end;
end;

{ TCWSFMXPageCache<T> }

constructor TCWSFMXPageCache<T>.Create(const APageSize, AMaxPages: Integer);
begin
  inherited Create;
  FPageSize := Max(1, APageSize);
  FMaxPages := Max(1, AMaxPages);
  FPages := TObjectDictionary<Integer, TPage>.Create([doOwnsValues]);
end;

destructor TCWSFMXPageCache<T>.Destroy;
begin
  FPages.Free;
  inherited;
end;

function TCWSFMXPageCache<T>.GetPageCount: Integer;
begin
  Result := FPages.Count;
end;

procedure TCWSFMXPageCache<T>.Touch(const APage: TPage);
begin
  Inc(FClock);
  APage.Stamp := FClock;
end;

procedure TCWSFMXPageCache<T>.Evict(const ACount: Integer);
var
  Pair: TPair<Integer, TPage>;
  Oldest: Integer;
  Stamp: Int64;
begin
  { A scan of a few dozen pages once per new page: cheaper than keeping a
    list in order on every read. }
  while FPages.Count > ACount do
  begin
    Oldest := -1;
    Stamp := High(Int64);
    for Pair in FPages do
      if Pair.Value.Stamp < Stamp then
      begin
        Stamp := Pair.Value.Stamp;
        Oldest := Pair.Key;
      end;
    FPages.Remove(Oldest);
  end;
end;

procedure TCWSFMXPageCache<T>.SetMaxPages(const Value: Integer);
begin
  FMaxPages := Max(1, Value);
  Evict(FMaxPages);
end;

function TCWSFMXPageCache<T>.TryGet(const ARow: Integer; out AValue: T): Boolean;
var
  Page: TPage;
begin
  Result := (ARow >= 0) and FPages.TryGetValue(ARow div FPageSize, Page) and
    Page.Present[ARow mod FPageSize];
  if Result then
  begin
    Touch(Page);
    AValue := Page.Values[ARow mod FPageSize];
  end
  else
    AValue := Default(T);
end;

procedure TCWSFMXPageCache<T>.Put(const ARow: Integer; const AValue: T);
var
  Page: TPage;
  Index: Integer;
begin
  if ARow < 0 then
    Exit;
  if not FPages.TryGetValue(ARow div FPageSize, Page) then
  begin
    Evict(FMaxPages - 1);
    Page := TPage.Create;
    SetLength(Page.Values, FPageSize);
    SetLength(Page.Present, FPageSize);
    FPages.Add(ARow div FPageSize, Page);
  end;
  Touch(Page);
  Index := ARow mod FPageSize;
  Page.Values[Index] := AValue;
  if not Page.Present[Index] then
  begin
    Page.Present[Index] := True;
    Inc(Page.Used);
  end;
end;

procedure TCWSFMXPageCache<T>.Invalidate(const AFirst, ALast: Integer);
var
  Key, First, Last, I, Index: Integer;
  Page: TPage;
begin
  First := Max(0, AFirst);
  if ALast < First then
    Exit;
  // Over the pages held, so that a range of a billion rows costs the same.
  for Key in FPages.Keys.ToArray do
  begin
    if (Key < First div FPageSize) or (Key > ALast div FPageSize) then
      Continue;
    Page := FPages[Key];
    I := 0;
    if Key = First div FPageSize then
      I := First mod FPageSize;
    Last := FPageSize - 1;
    if Key = ALast div FPageSize then
      Last := ALast mod FPageSize;
    for Index := I to Last do
      if Page.Present[Index] then
      begin
        Page.Present[Index] := False;
        Page.Values[Index] := Default(T);
        Dec(Page.Used);
      end;
    if Page.Used = 0 then
      FPages.Remove(Key);
  end;
end;

procedure TCWSFMXPageCache<T>.Clear;
begin
  FPages.Clear;
end;

end.
