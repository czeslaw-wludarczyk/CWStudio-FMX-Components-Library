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

unit CWSFMX.WinUI.Frame;

{ TCWSFMXFrame - the WinUI 3 Frame: a container that shows pages, and each
  page is a form of its own in the project.

  A page is designed as an ordinary form. The best ancestor is TCWSFMXPage
  (File > New > Other > CWStudio > WinUI 3 FMX Page), which adds the
  navigation events and the WinUI look in the designer, but any TForm works.
  Navigate creates the form (hidden, never shown as a window) and moves its
  controls into the frame. The event handlers stay methods of the page form,
  so the code of each page lives in its own unit.

  The frame takes its look from where it lies. Inside a TCWSFMXNavigationView
  the content area clips it to the rounded top-left corner, so pages are cut
  to that corner as in WinUI.

  USAGE

  1. Create the pages: File > New > Other > CWStudio > WinUI 3 FMX Page (or
     a plain form). The Page wizard takes them out of Auto-create (do it by hand for
     other forms): the frame creates them. A page unit registers its class in the
     initialization section (the wizard writes it):

       initialization
         RegisterClass(TPageHome);

  2. Drop a TCWSFMXFrame on the NavigationView (it goes to the content area),
     align it to Client and set its NavigationView property.

  3. In the items editor set PageClass of each item ('TPageHome'). Selecting
     the item navigates; the back button of the view goes back
     (BackEnabled follows CanGoBack). SettingsPageClass is the page of the
     Settings item.

  From code (without PageClass, or with any other selector):

    Frame1.Navigate(TPageHome);
    Frame1.Navigate(TPageOrder, TValue.From<Integer>(OrderId));
    if Frame1.CanGoBack then Frame1.GoBack;

  Caching (WinUI NavigationCacheMode, a property of TCWSFMXPage):
  ncmEnabled (default here; WinUI defaults to Disabled) keeps up to
  CacheSize page instances, so a page keeps its state when the user comes
  back. ncmRequired keeps the page always. ncmDisabled creates a new
  instance for every navigation and frees it after leaving. Plain forms are
  cached as ncmEnabled.

  Transition (WinUI EntranceNavigationTransitionInfo, measured in WinUI 3
  Gallery): the old page fades out in 150 ms, then the new page rises 140 px
  in 300 ms (cubic-bezier 0.1,0.9,0.2,1) at full opacity.

  Limits of the embedding: the page form is never shown, so OnShow,
  OnActivate, OnClose, KeyPreview, OnKeyDown of the form and its own Fill do
  not apply. Use OnNavigatedTo / OnNavigatedFrom. OnCreate and OnDestroy run
  as usual. Non-visual components (TTimer, TImageList, TActionList) stay on
  the page form and work as usual. }

interface

uses
  System.Classes, System.SysUtils, System.Types, System.UITypes, System.Rtti,
  System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.RoundedClip,
  CWSFMX.WinUI.NavigationView, CWSFMX.WinUI.Animator;

const
  // Measured in WinUI 3 Gallery (page entrance, EntranceNavigationTransitionInfo).
  WinUIPageExitFadeMs = 150;
  WinUIPageEntranceMs = 300;
  WinUIPageEntranceOffset = 140;

type
  TCWSFMXFrame = class;

  /// <summary>Class of a page: any FMX form (TCWSFMXPage or a plain TForm).</summary>
  TCWSFMXPageClass = class of TCommonCustomForm;

  /// <summary>WinUI NavigationCacheMode.</summary>
  TCWSFMXNavigationCacheMode = (ncmDisabled, ncmEnabled, ncmRequired);

  /// <summary>Transition of a navigation.</summary>
  TCWSFMXFrameTransition = (ftEntrance, ftNone);

  TCWSFMXNavigationMode = (nmNew, nmBack, nmForward, nmRefresh);

  TCWSFMXNavigatedToEvent = procedure(Sender: TObject; const AParameter: TValue;
    AMode: TCWSFMXNavigationMode) of object;
  TCWSFMXNavigatingFromEvent = procedure(Sender: TObject; AMode: TCWSFMXNavigationMode;
    var ACancel: Boolean) of object;
  TCWSFMXNavigatedFromEvent = procedure(Sender: TObject; AMode: TCWSFMXNavigationMode) of object;

  TCWSFMXFrameNavigatingEvent = procedure(Sender: TObject; APageClass: TCWSFMXPageClass;
    AMode: TCWSFMXNavigationMode; var ACancel: Boolean) of object;
  TCWSFMXFrameNavigatedEvent = procedure(Sender: TObject; APage: TCommonCustomForm;
    AMode: TCWSFMXNavigationMode) of object;

  /// <summary>A page designed as a form (WinUI Page). Shown by a
  /// TCWSFMXFrame, never as a window of its own.</summary>
  TCWSFMXPage = class(TForm, ICWSFMXPaletteSource)
  private
    FNavigationCacheMode: TCWSFMXNavigationCacheMode;
    FPreviewTheme: TCWSFMXTheme;
    [Weak] FFrame: TCWSFMXFrame;
    FOnNavigatedTo: TCWSFMXNavigatedToEvent;
    FOnNavigatingFrom: TCWSFMXNavigatingFromEvent;
    FOnNavigatedFrom: TCWSFMXNavigatedFromEvent;
    procedure SetPreviewTheme(const Value: TCWSFMXTheme);
    procedure InitPage;
    { ICWSFMXPaletteSource }
    function GetPalette: TCWSFMXPalette;
  protected
    procedure DoPaint(const Canvas: TCanvas; const ARect: TRectF); override;
    procedure GetDeltaStreams(Proc: TGetStreamProc); override;
    /// <summary>Called after the page became the current page of the frame.</summary>
    procedure NavigatedTo(const AParameter: TValue; AMode: TCWSFMXNavigationMode); virtual;
    /// <summary>Called before the frame leaves the page; ACancel stops the navigation.</summary>
    procedure NavigatingFrom(AMode: TCWSFMXNavigationMode; var ACancel: Boolean); virtual;
    /// <summary>Called after the frame left the page.</summary>
    procedure NavigatedFrom(AMode: TCWSFMXNavigationMode); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    constructor CreateNew(AOwner: TComponent; Dummy: NativeInt = 0); override;
    /// <summary>The frame that shows the page (nil while it is not in one).</summary>
    property Frame: TCWSFMXFrame read FFrame;
  published
    property NavigationCacheMode: TCWSFMXNavigationCacheMode read FNavigationCacheMode
      write FNavigationCacheMode default ncmEnabled;
    /// <summary>Light or dark look of the page in the designer. At run time
    /// the page follows the form it is shown on.</summary>
    property PreviewTheme: TCWSFMXTheme read FPreviewTheme write SetPreviewTheme default wtSystem;
    property OnNavigatedTo: TCWSFMXNavigatedToEvent read FOnNavigatedTo write FOnNavigatedTo;
    property OnNavigatingFrom: TCWSFMXNavigatingFromEvent read FOnNavigatingFrom write FOnNavigatingFrom;
    property OnNavigatedFrom: TCWSFMXNavigatedFromEvent read FOnNavigatedFrom write FOnNavigatedFrom;
  end;

  /// <summary>Holds the controls of one page inside the frame.</summary>
  TCWSFMXFramePageHost = class(TControl)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  /// <summary>One entry of the back or forward stack.</summary>
  TCWSFMXPageStackEntry = record
    PageClass: TCWSFMXPageClass;
    Parameter: TValue;
    /// <summary>The navigation view item the page belongs to (nil = none).</summary>
    Item: TCWSFMXNavItem;
  end;

  /// <summary>WinUI 3 Frame: shows pages designed as separate forms.</summary>
  TCWSFMXFrame = class(TControl, ICWSFMXNavigationListener)
  private type
    TPageInfo = class
      Form: TCommonCustomForm;
      Host: TCWSFMXFramePageHost;
      Item: TCWSFMXNavItem;
      Parameter: TValue;
      LastUse: Int64;
    end;
    TTransitionPhase = (tpNone, tpFade, tpRise);
  private
    FNavigationView: TCWSFMXNavigationView;
    FPages: TObjectList<TPageInfo>;
    FCurrent: TPageInfo;
    FBackStack: TList<TCWSFMXPageStackEntry>;
    FForwardStack: TList<TCWSFMXPageStackEntry>;
    FCacheSize: Integer;
    FTransition: TCWSFMXFrameTransition;
    FAnimations: Boolean;
    FHandleBackButton: Boolean;
    FSettingsPageClass: string;
    FUseCounter: Int64;
    FSyncingSelection: Boolean;
    FNavigating: Boolean;
    FInitialPending: Boolean;
    { Transition }
    FTimer: TCWSFMXAnimationTimer;
    FOld: TPageInfo;
    FNew: TPageInfo;
    FPhase: TTransitionPhase;
    FPhaseStart: Double;      // 0 = no frame of the phase painted yet
    FPhaseRequested: Double;
    FFreeAfter: TList<TPageInfo>;
    FClip: TCWSFMXRoundedClip;
    { Bitmaps of the pages while they animate (CWSFMXSnapshotControl): the
      fade draws FOldShot, the rise FNewShot; the live pages are not painted
      meanwhile. nil = that phase animates the live page. }
    FOldShot: TBitmap;
    FNewShot: TBitmap;
    FShotOpacity: Single;
    FShotOffset: Single;
    FOnNavigating: TCWSFMXFrameNavigatingEvent;
    FOnNavigated: TCWSFMXFrameNavigatedEvent;
    procedure SetNavigationView(const Value: TCWSFMXNavigationView);
    procedure SetCacheSize(const Value: Integer);
    procedure SetHandleBackButton(const Value: Boolean);
    function GetCurrentPage: TCommonCustomForm;
    function GetCurrentPageClass: TCWSFMXPageClass;
    function GetCanGoBack: Boolean;
    function GetCanGoForward: Boolean;
    function GetBackStack: TArray<TCWSFMXPageStackEntry>;
    function GetForwardStack: TArray<TCWSFMXPageStackEntry>;
    function GetBackStackDepth: Integer;
    { Navigation }
    function DoNavigate(const AClass: TCWSFMXPageClass; const AParameter: TValue;
      const AItem: TCWSFMXNavItem; const AMode: TCWSFMXNavigationMode;
      const AAnimate: Boolean): Boolean;
    function CacheModeOf(const AForm: TCommonCustomForm): TCWSFMXNavigationCacheMode;
    function FindCached(const AClass: TCWSFMXPageClass): TPageInfo;
    function CreatePage(const AClass: TCWSFMXPageClass): TPageInfo;
    procedure FreePage(const AInfo: TPageInfo);
    procedure TrimCache;
    procedure ReleaseFocus(const AInfo: TPageInfo);
    procedure SyncBackButton;
    procedure SelectItemQuietly(const AItem: TCWSFMXNavItem);
    function ItemPageClass(const AItem: TCWSFMXNavItem): string;
    function ItemAlive(const AItem: TCWSFMXNavItem): Boolean;
    function FindItemOf(const AClass: TCWSFMXPageClass): TCWSFMXNavItem;
    procedure InitialNavigate;
    { Transition }
    procedure StartTransition(const AOld, ANew: TPageInfo);
    procedure FinishTransition;
    procedure TimerTick(Sender: TObject);
    procedure SetPhase(const APhase: TTransitionPhase);
    procedure StartRise;
    procedure PreparePage(const AInfo: TPageInfo);
    function PhaseProgress(const ANow: Double; const ADuration: Integer): Single;
    function RiseOffset(const ANow: Double): Single;
    function ApplyTransitionState(const ANow: Double): Boolean;
    procedure InvalidateTransition;
    procedure FreeShots;
    procedure LayoutHosts;
    procedure FlushFreed;
    { ICWSFMXNavigationListener }
    procedure NavSelectionChanged(const AView: TCWSFMXNavigationView; const AItem: TCWSFMXNavItem);
    function NavBackRequested(const AView: TCWSFMXNavigationView): Boolean;
    procedure NavItemRemoving(const AView: TCWSFMXNavigationView; const AItem: TCWSFMXNavItem);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Loaded; override;
    procedure Paint; override;
    procedure PaintChildren; override;
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Shows a page of APageClass (WinUI Frame.Navigate). False =
    /// cancelled by OnNavigating or by the current page.</summary>
    function Navigate(const APageClass: TCWSFMXPageClass): Boolean; overload;
    function Navigate(const APageClass: TCWSFMXPageClass; const AParameter: TValue): Boolean; overload;
    /// <summary>Navigates by class name ('TPageHome'). The class must be
    /// registered (RegisterClass) or linked into the application.</summary>
    function Navigate(const APageClassName: string): Boolean; overload;
    function Navigate(const APageClassName: string; const AParameter: TValue): Boolean; overload;
    function GoBack: Boolean;
    function GoForward: Boolean;
    /// <summary>Clears the back stack (WinUI BackStack.Clear).</summary>
    procedure ClearBackStack;
    /// <summary>Frees all cached pages except the current one.</summary>
    procedure ClearCache;
    /// <summary>Finds a form class by name: registered classes first, then
    /// the RTTI of the application. nil = not found.</summary>
    class function FindPageClass(const AClassName: string): TCWSFMXPageClass;
    /// <summary>The form of the current page (nil = none).</summary>
    property CurrentPage: TCommonCustomForm read GetCurrentPage;
    property CurrentPageClass: TCWSFMXPageClass read GetCurrentPageClass;
    property CanGoBack: Boolean read GetCanGoBack;
    property CanGoForward: Boolean read GetCanGoForward;
    property BackStack: TArray<TCWSFMXPageStackEntry> read GetBackStack;
    property ForwardStack: TArray<TCWSFMXPageStackEntry> read GetForwardStack;
    property BackStackDepth: Integer read GetBackStackDepth;
  published
    /// <summary>The navigation view whose items (PageClass) and back button
    /// drive the frame.</summary>
    property NavigationView: TCWSFMXNavigationView read FNavigationView write SetNavigationView;
    /// <summary>Page class shown for the Settings item of the navigation view.</summary>
    property SettingsPageClass: string read FSettingsPageClass write FSettingsPageClass;
    /// <summary>Most cached pages (ncmEnabled) kept besides the current one
    /// (WinUI Frame.CacheSize).</summary>
    property CacheSize: Integer read FCacheSize write SetCacheSize default 10;
    property Transition: TCWSFMXFrameTransition read FTransition write FTransition default ftEntrance;
    property Animations: Boolean read FAnimations write FAnimations default True;
    /// <summary>The back button of NavigationView goes back, and BackEnabled
    /// follows CanGoBack.</summary>
    property HandleBackButton: Boolean read FHandleBackButton write SetHandleBackButton default True;
    property Align;
    property Anchors;
    property Enabled;
    property Height;
    property Margins;
    property Opacity;
    property Padding;
    property Position;
    property Size;
    property Visible;
    property Width;
    property OnNavigating: TCWSFMXFrameNavigatingEvent read FOnNavigating write FOnNavigating;
    property OnNavigated: TCWSFMXFrameNavigatedEvent read FOnNavigated write FOnNavigated;
    property OnResize;
    property OnResized;
  end;

  ECWSFMXFrameError = class(Exception);

implementation

uses
  System.Math, FMX.Layouts
  {$IFDEF MSWINDOWS}, CWSFMX.WinUI.CanvasD2D{$ENDIF};

type
  TFrameControlAccess = class(TControl);

function NowMs: Double; inline;
begin
  // The shared animation clock: the frame time during a tick.
  Result := TCWSFMXAnimator.NowMs;
end;

{ TCWSFMXPage }

constructor TCWSFMXPage.Create(AOwner: TComponent);
begin
  // FMX TForm.Create does not call CreateNew: set the defaults in both.
  InitPage;
  inherited Create(AOwner);
end;

constructor TCWSFMXPage.CreateNew(AOwner: TComponent; Dummy: NativeInt);
begin
  InitPage;
  inherited CreateNew(AOwner, Dummy);
end;

procedure TCWSFMXPage.InitPage;
begin
  FNavigationCacheMode := ncmEnabled;
  FPreviewTheme := wtSystem;
end;

function TCWSFMXPage.GetPalette: TCWSFMXPalette;
begin
  { Menus and dialogs of the page stay children of the page form: they get the
    palette of the form that shows the page. }
  if FFrame <> nil then
    Result := FindPalette(FFrame)
  else
    Result := TCWSFMXPalette.ForMode(ResolveDarkMode(FPreviewTheme));
end;

procedure TCWSFMXPage.SetPreviewTheme(const Value: TCWSFMXTheme);
begin
  if FPreviewTheme <> Value then
  begin
    FPreviewTheme := Value;
    NotifyPaletteClients(Self);
    Invalidate;
  end;
end;

procedure TCWSFMXPage.DoPaint(const Canvas: TCanvas; const ARect: TRectF);
var
  Pal: TCWSFMXPalette;
begin
  // In the designer the page looks like the content area of a NavigationView:
  // the window background with the layer fill of the content card.
  if (csDesigning in ComponentState) and (Canvas <> nil) then
  begin
    Pal := GetPalette;
    Canvas.ClearRect(ClientRect, Pal.WindowBackground);
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := Pal.LayerFillDefault;
    Canvas.FillRect(ClientRect, 0, 0, [], 1);
  end;
  inherited;
end;

procedure TCWSFMXPage.GetDeltaStreams(Proc: TGetStreamProc);
begin
  // Frees the TDeviceInfo FMX loses here (see CWSFMXBeginFormLoad).
  CWSFMXBeginFormLoad;
  try
    inherited;
  finally
    CWSFMXEndFormLoad;
  end;
end;

procedure TCWSFMXPage.NavigatedTo(const AParameter: TValue; AMode: TCWSFMXNavigationMode);
begin
  if Assigned(FOnNavigatedTo) then
    FOnNavigatedTo(Self, AParameter, AMode);
end;

procedure TCWSFMXPage.NavigatingFrom(AMode: TCWSFMXNavigationMode; var ACancel: Boolean);
begin
  if Assigned(FOnNavigatingFrom) then
    FOnNavigatingFrom(Self, AMode, ACancel);
end;

procedure TCWSFMXPage.NavigatedFrom(AMode: TCWSFMXNavigationMode);
begin
  if Assigned(FOnNavigatedFrom) then
    FOnNavigatedFrom(Self, AMode);
end;

{ TCWSFMXFramePageHost }

constructor TCWSFMXFramePageHost.Create(AOwner: TComponent);
begin
  inherited;
  HitTest := False;
  Stored := False;
  Locked := True;
end;

{ TCWSFMXFrame }

constructor TCWSFMXFrame.Create(AOwner: TComponent);
begin
  inherited;
  FPages := TObjectList<TPageInfo>.Create(True);
  FBackStack := TList<TCWSFMXPageStackEntry>.Create;
  FForwardStack := TList<TCWSFMXPageStackEntry>.Create;
  FFreeAfter := TList<TPageInfo>.Create;
  FCacheSize := 10;
  FTransition := ftEntrance;
  FAnimations := True;
  FHandleBackButton := True;
  HitTest := False;
  SetBounds(0, 0, 400, 300);
end;

destructor TCWSFMXFrame.Destroy;
var
  I: Integer;
begin
  TThread.RemoveQueuedEvents(InitialNavigate);
  TThread.RemoveQueuedEvents(FlushFreed);
  FreeAndNil(FTimer);
  if FNavigationView <> nil then
  begin
    FNavigationView.RemoveNavigationListener(Self);
    FNavigationView.RemoveFreeNotification(Self);
    FNavigationView := nil;
  end;
  FOld := nil;
  FNew := nil;
  FCurrent := nil;
  // The page forms free their controls (they own them); the hosts free what
  // is left (controls without an owner).
  for I := FPages.Count - 1 downto 0 do
  begin
    FPages[I].Form.Free;
    FPages[I].Form := nil;
  end;
  for I := FPages.Count - 1 downto 0 do
    FreeAndNil(FPages[I].Host);
  FPages.Free;
  FFreeAfter.Free;
  FBackStack.Free;
  FForwardStack.Free;
  FClip.Free;
  FreeShots;
  inherited;
end;

procedure TCWSFMXFrame.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FNavigationView) then
  begin
    FNavigationView := nil;
    FBackStack.Clear;
    FForwardStack.Clear;
  end;
end;

procedure TCWSFMXFrame.Loaded;
begin
  inherited;
  // The navigation view may be loaded after the frame: navigate to its
  // selected item once the form has finished loading.
  if not (csDesigning in ComponentState) and (FNavigationView <> nil) then
  begin
    FInitialPending := True;
    TThread.ForceQueue(nil, InitialNavigate);
  end;
end;

procedure TCWSFMXFrame.InitialNavigate;
var
  Item: TCWSFMXNavItem;
  ClassName: string;
  Cls: TCWSFMXPageClass;
begin
  if not FInitialPending then
    Exit;
  FInitialPending := False;
  if (FCurrent <> nil) or (FNavigationView = nil) then
    Exit;
  Item := FNavigationView.SelectedItem;
  ClassName := ItemPageClass(Item);
  if ClassName = '' then
    Exit;
  Cls := FindPageClass(ClassName);
  if Cls <> nil then
    DoNavigate(Cls, TValue.Empty, Item, nmNew, False);
end;

procedure TCWSFMXFrame.SetNavigationView(const Value: TCWSFMXNavigationView);
begin
  if FNavigationView = Value then
    Exit;
  if FNavigationView <> nil then
  begin
    FNavigationView.RemoveNavigationListener(Self);
    FNavigationView.RemoveFreeNotification(Self);
  end;
  FNavigationView := Value;
  FBackStack.Clear;
  FForwardStack.Clear;
  if FNavigationView <> nil then
  begin
    FNavigationView.FreeNotification(Self);
    FNavigationView.AddNavigationListener(Self);
    SyncBackButton;
  end;
end;

procedure TCWSFMXFrame.SetCacheSize(const Value: Integer);
begin
  FCacheSize := Max(0, Value);
  if not (csLoading in ComponentState) then
    TrimCache;
end;

procedure TCWSFMXFrame.SetHandleBackButton(const Value: Boolean);
begin
  FHandleBackButton := Value;
  SyncBackButton;
end;

function TCWSFMXFrame.GetCurrentPage: TCommonCustomForm;
begin
  if FCurrent <> nil then
    Result := FCurrent.Form
  else
    Result := nil;
end;

function TCWSFMXFrame.GetCurrentPageClass: TCWSFMXPageClass;
begin
  if FCurrent <> nil then
    Result := TCWSFMXPageClass(FCurrent.Form.ClassType)
  else
    Result := nil;
end;

function TCWSFMXFrame.GetCanGoBack: Boolean;
begin
  Result := FBackStack.Count > 0;
end;

function TCWSFMXFrame.GetCanGoForward: Boolean;
begin
  Result := FForwardStack.Count > 0;
end;

function TCWSFMXFrame.GetBackStack: TArray<TCWSFMXPageStackEntry>;
begin
  Result := FBackStack.ToArray;
end;

function TCWSFMXFrame.GetForwardStack: TArray<TCWSFMXPageStackEntry>;
begin
  Result := FForwardStack.ToArray;
end;

function TCWSFMXFrame.GetBackStackDepth: Integer;
begin
  Result := FBackStack.Count;
end;

class function TCWSFMXFrame.FindPageClass(const AClassName: string): TCWSFMXPageClass;
var
  Cls: TPersistentClass;
  Ctx: TRttiContext;
  T: TRttiType;
begin
  Result := nil;
  if AClassName = '' then
    Exit;
  Cls := GetClass(AClassName);
  if (Cls <> nil) and Cls.InheritsFrom(TCommonCustomForm) then
    Exit(TCWSFMXPageClass(Cls));
  // Not registered: look through the RTTI of the application ('TPageHome'
  // or 'Unit.TPageHome'). Finds only classes the linker kept.
  Ctx := TRttiContext.Create;
  try
    if Pos('.', AClassName) > 0 then
    begin
      T := Ctx.FindType(AClassName);
      if (T is TRttiInstanceType) and TRttiInstanceType(T).MetaclassType.InheritsFrom(TCommonCustomForm) then
        Exit(TCWSFMXPageClass(TRttiInstanceType(T).MetaclassType));
      Exit;
    end;
    for T in Ctx.GetTypes do
      if (T is TRttiInstanceType) and SameText(T.Name, AClassName) and
        TRttiInstanceType(T).MetaclassType.InheritsFrom(TCommonCustomForm) then
        Exit(TCWSFMXPageClass(TRttiInstanceType(T).MetaclassType));
  finally
    Ctx.Free;
  end;
end;

function TCWSFMXFrame.Navigate(const APageClass: TCWSFMXPageClass): Boolean;
begin
  Result := Navigate(APageClass, TValue.Empty);
end;

function TCWSFMXFrame.Navigate(const APageClass: TCWSFMXPageClass; const AParameter: TValue): Boolean;
begin
  Result := DoNavigate(APageClass, AParameter, nil, nmNew, FAnimations);
end;

function TCWSFMXFrame.Navigate(const APageClassName: string): Boolean;
begin
  Result := Navigate(APageClassName, TValue.Empty);
end;

function TCWSFMXFrame.Navigate(const APageClassName: string; const AParameter: TValue): Boolean;
var
  Cls: TCWSFMXPageClass;
begin
  Cls := FindPageClass(APageClassName);
  if Cls = nil then
    raise ECWSFMXFrameError.CreateFmt('Page class %s not found. Add RegisterClass(%s) ' +
      'to the initialization section of its unit.', [APageClassName, APageClassName]);
  Result := Navigate(Cls, AParameter);
end;

function TCWSFMXFrame.GoBack: Boolean;
var
  Entry, Here: TCWSFMXPageStackEntry;
begin
  Result := False;
  Here := Default(TCWSFMXPageStackEntry);
  if FBackStack.Count = 0 then
    Exit;
  Entry := FBackStack.Last;
  if (Entry.Item <> nil) and not ItemAlive(Entry.Item) then
    Entry.Item := nil;
  if FCurrent <> nil then
  begin
    Here.PageClass := TCWSFMXPageClass(FCurrent.Form.ClassType);
    Here.Parameter := FCurrent.Parameter;
    Here.Item := FCurrent.Item;
  end;
  Result := DoNavigate(Entry.PageClass, Entry.Parameter, Entry.Item, nmBack, FAnimations);
  if Result then
  begin
    FBackStack.Delete(FBackStack.Count - 1);
    if Here.PageClass <> nil then
      FForwardStack.Add(Here);
    SyncBackButton;
  end;
end;

function TCWSFMXFrame.GoForward: Boolean;
var
  Entry, Here: TCWSFMXPageStackEntry;
begin
  Result := False;
  Here := Default(TCWSFMXPageStackEntry);
  if FForwardStack.Count = 0 then
    Exit;
  Entry := FForwardStack.Last;
  if (Entry.Item <> nil) and not ItemAlive(Entry.Item) then
    Entry.Item := nil;
  if FCurrent <> nil then
  begin
    Here.PageClass := TCWSFMXPageClass(FCurrent.Form.ClassType);
    Here.Parameter := FCurrent.Parameter;
    Here.Item := FCurrent.Item;
  end;
  Result := DoNavigate(Entry.PageClass, Entry.Parameter, Entry.Item, nmForward, FAnimations);
  if Result then
  begin
    FForwardStack.Delete(FForwardStack.Count - 1);
    if Here.PageClass <> nil then
      FBackStack.Add(Here);
    SyncBackButton;
  end;
end;

procedure TCWSFMXFrame.ClearBackStack;
begin
  FBackStack.Clear;
  SyncBackButton;
end;

procedure TCWSFMXFrame.ClearCache;
var
  I: Integer;
begin
  for I := FPages.Count - 1 downto 0 do
    if (FPages[I] <> FCurrent) and (FPages[I] <> FOld) and (FPages[I] <> FNew) then
      FreePage(FPages[I]);
end;

function TCWSFMXFrame.CacheModeOf(const AForm: TCommonCustomForm): TCWSFMXNavigationCacheMode;
begin
  if AForm is TCWSFMXPage then
    Result := TCWSFMXPage(AForm).NavigationCacheMode
  else
    Result := ncmEnabled;
end;

function TCWSFMXFrame.FindCached(const AClass: TCWSFMXPageClass): TPageInfo;
var
  Info: TPageInfo;
begin
  for Info in FPages do
    if (Info.Form <> nil) and (Info.Form.ClassType = AClass) and
      (CacheModeOf(Info.Form) <> ncmDisabled) and (FFreeAfter.IndexOf(Info) < 0) then
      Exit(Info);
  Result := nil;
end;

function TCWSFMXFrame.CreatePage(const AClass: TCWSFMXPageClass): TPageInfo;
var
  Form: TCommonCustomForm;
  Host: TCWSFMXFramePageHost;
  Controls: TList<TControl>;
  I: Integer;
begin
  // Plain TForm pages too: a page with ncmDisabled is loaded at every
  // navigation, and each load can lose a TDeviceInfo (CWSFMXBeginFormLoad).
  CWSFMXBeginFormLoad;
  try
    Form := AClass.Create(Self);
  finally
    CWSFMXEndFormLoad;
  end;
  Host :=TCWSFMXFramePageHost.Create(nil);
  Host.Visible := False;
  // FMX leaves a control that is not stored out of the tab list of its parent,
  // so Tab would never enter the page. Nothing is streamed at run time.
  if not (csDesigning in ComponentState) then
    Host.Stored := True;
  Host.Parent := Self;
  // The host gets the client size of the form first, so the anchors of the
  // controls keep their meaning; LayoutHosts then sizes it to the frame.
  Host.SetBounds(0, 0, Form.ClientWidth, Form.ClientHeight);
  Host.Padding.Assign(Form.Padding);
  Controls := TList<TControl>.Create;
  try
    for I := 0 to Form.ChildrenCount - 1 do
      if Form.Children[I] is TControl then
        Controls.Add(TControl(Form.Children[I]));
    for I := 0 to Controls.Count - 1 do
      Controls[I].Parent := Host;
  finally
    Controls.Free;
  end;
  if Form is TCWSFMXPage then
    TCWSFMXPage(Form).FFrame := Self;
  Result := TPageInfo.Create;
  Result.Form := Form;
  Result.Host := Host;
  FPages.Add(Result);
  LayoutHosts;
  // The controls were loaded on the page form: give them the palette of
  // the form they are shown on now.
  NotifyPaletteClients(Host);
end;

procedure TCWSFMXFrame.FreePage(const AInfo: TPageInfo);
begin
  if AInfo = nil then
    Exit;
  ReleaseFocus(AInfo);
  if AInfo = FCurrent then
    FCurrent := nil;
  FFreeAfter.Remove(AInfo);
  if AInfo.Form is TCWSFMXPage then
    TCWSFMXPage(AInfo.Form).FFrame := nil;
  FreeAndNil(AInfo.Form);
  FreeAndNil(AInfo.Host);
  FPages.Remove(AInfo);
end;

procedure TCWSFMXFrame.TrimCache;
var
  Candidates: TList<TPageInfo>;
  Info: TPageInfo;
  I: Integer;
begin
  // Least recently used ncmEnabled pages beyond CacheSize are freed;
  // ncmRequired pages always stay.
  Candidates := TList<TPageInfo>.Create;
  try
    for Info in FPages do
      if (Info <> FCurrent) and (Info <> FOld) and (Info <> FNew) and
        (FFreeAfter.IndexOf(Info) < 0) and (CacheModeOf(Info.Form) = ncmEnabled) then
        Candidates.Add(Info);
    while Candidates.Count > FCacheSize do
    begin
      I := 0;
      for var J := 1 to Candidates.Count - 1 do
        if Candidates[J].LastUse < Candidates[I].LastUse then
          I := J;
      Info := Candidates[I];
      Candidates.Delete(I);
      FreePage(Info);
    end;
  finally
    Candidates.Free;
  end;
end;

procedure TCWSFMXFrame.ReleaseFocus(const AInfo: TPageInfo);
var
  Root: IRoot;
  Focused: IControl;
  Obj: TFmxObject;
begin
  if (AInfo = nil) or (AInfo.Host = nil) then
    Exit;
  Root := AInfo.Host.Root;
  if Root = nil then
    Exit;
  Focused := Root.Focused;
  if Focused = nil then
    Exit;
  Obj := Focused.GetObject;
  while Obj <> nil do
  begin
    if Obj = AInfo.Host then
    begin
      Root.Focused := nil;
      Exit;
    end;
    Obj := Obj.Parent;
  end;
end;

function TCWSFMXFrame.DoNavigate(const AClass: TCWSFMXPageClass; const AParameter: TValue;
  const AItem: TCWSFMXNavItem; const AMode: TCWSFMXNavigationMode; const AAnimate: Boolean): Boolean;
var
  Cancel: Boolean;
  Old, New: TPageInfo;
  Entry: TCWSFMXPageStackEntry;
  OldMode: TCWSFMXNavigationCacheMode;
  Item: TCWSFMXNavItem;
begin
  Result := False;
  if (AClass = nil) or FNavigating or (csDesigning in ComponentState) then
    Exit;
  // Navigate from code: the item whose PageClass names the page gets
  // selected. No such item: the selection stays as it is.
  Item := AItem;
  if Item = nil then
    Item := FindItemOf(AClass);
  FNavigating := True;
  try
    Cancel := False;
    if Assigned(FOnNavigating) then
      FOnNavigating(Self, AClass, AMode, Cancel);
    if not Cancel and (FCurrent <> nil) and (FCurrent.Form is TCWSFMXPage) then
      TCWSFMXPage(FCurrent.Form).NavigatingFrom(AMode, Cancel);
    if Cancel then
    begin
      // The view already shows the new item: put the selection back.
      if (FNavigationView <> nil) and (FCurrent <> nil) then
        SelectItemQuietly(FCurrent.Item);
      Exit;
    end;

    // A running transition ends at once.
    FinishTransition;

    Old := FCurrent;
    if (Old <> nil) and (Old.Form.ClassType = AClass) and (CacheModeOf(Old.Form) <> ncmDisabled) then
    begin
      // The same page again: no transition, no stack entry (WinUI would
      // create a new instance only for ncmDisabled).
      Old.Parameter := AParameter;
      Old.Item := Item;
      if Old.Form is TCWSFMXPage then
        TCWSFMXPage(Old.Form).NavigatedTo(AParameter, nmRefresh);
      if Assigned(FOnNavigated) then
        FOnNavigated(Self, Old.Form, nmRefresh);
      Exit(True);
    end;

    New := FindCached(AClass);
    if New = nil then
      New := CreatePage(AClass);
    Inc(FUseCounter);
    New.LastUse := FUseCounter;
    New.Parameter := AParameter;
    New.Item := Item;

    if (Old <> nil) and (AMode = nmNew) then
    begin
      Entry.PageClass := TCWSFMXPageClass(Old.Form.ClassType);
      Entry.Parameter := Old.Parameter;
      Entry.Item := Old.Item;
      FBackStack.Add(Entry);
      FForwardStack.Clear;
    end;

    FCurrent := New;
    if Old <> nil then
    begin
      ReleaseFocus(Old);
      if Old.Form is TCWSFMXPage then
        TCWSFMXPage(Old.Form).NavigatedFrom(AMode);
      OldMode := CacheModeOf(Old.Form);
      if OldMode = ncmDisabled then
        FFreeAfter.Add(Old);
    end;

    if (FNavigationView <> nil) and (Item <> nil) then
      SelectItemQuietly(Item);
    SyncBackButton;

    if AAnimate and (FTransition = ftEntrance) and (Old <> nil) then
      StartTransition(Old, New)
    else
    begin
      if Old <> nil then
        Old.Host.Visible := False;
      New.Host.Visible := True;
      New.Host.Opacity := 1;
      LayoutHosts;
      if FFreeAfter.Count > 0 then
        TThread.ForceQueue(nil, FlushFreed);
    end;
    New.Host.BringToFront;

    if New.Form is TCWSFMXPage then
      TCWSFMXPage(New.Form).NavigatedTo(AParameter, AMode);
    if Assigned(FOnNavigated) then
      FOnNavigated(Self, New.Form, AMode);
    TrimCache;
    Result := True;
  finally
    FNavigating := False;
  end;
end;

procedure TCWSFMXFrame.FlushFreed;
var
  Info: TPageInfo;
begin
  // Pages left with ncmDisabled are freed here, never inside a navigation:
  // the navigation may have been started by a control of that page.
  while FFreeAfter.Count > 0 do
  begin
    Info := FFreeAfter.Last;
    if (Info = FCurrent) or (Info = FOld) or (Info = FNew) then
    begin
      FFreeAfter.Delete(FFreeAfter.Count - 1);
      Continue;
    end;
    FreePage(Info);
  end;
end;

procedure TCWSFMXFrame.SyncBackButton;
begin
  if FHandleBackButton and (FNavigationView <> nil) and not (csDesigning in ComponentState) and
    not (csLoading in ComponentState) then
    FNavigationView.BackEnabled := CanGoBack;
end;

procedure TCWSFMXFrame.SelectItemQuietly(const AItem: TCWSFMXNavItem);
begin
  if (FNavigationView = nil) or (FNavigationView.SelectedItem = AItem) then
    Exit;
  if (AItem <> nil) and not ItemAlive(AItem) then
    Exit;
  FSyncingSelection := True;
  try
    FNavigationView.SelectedItem := AItem;
  finally
    FSyncingSelection := False;
  end;
end;

function TCWSFMXFrame.ItemPageClass(const AItem: TCWSFMXNavItem): string;
begin
  Result := '';
  if AItem = nil then
    Exit;
  if (FNavigationView <> nil) and (AItem = FNavigationView.SettingsItem) then
    Result := FSettingsPageClass
  else
    Result := AItem.PageClass;
end;

function TCWSFMXFrame.FindItemOf(const AClass: TCWSFMXPageClass): TCWSFMXNavItem;

  function InItems(const AItems: TCWSFMXNavItems): TCWSFMXNavItem;
  var
    I: Integer;
  begin
    for I := 0 to AItems.Count - 1 do
    begin
      if (AItems[I].Kind = nikItem) and SameText(AItems[I].PageClass, AClass.ClassName) then
        Exit(AItems[I]);
      Result := InItems(AItems[I].Items);
      if Result <> nil then
        Exit;
    end;
    Result := nil;
  end;

begin
  Result := nil;
  if (FNavigationView = nil) or (AClass = nil) then
    Exit;
  Result := InItems(FNavigationView.MenuItems);
  if Result = nil then
    Result := InItems(FNavigationView.FooterMenuItems);
  if (Result = nil) and SameText(FSettingsPageClass, AClass.ClassName) then
    Result := FNavigationView.SettingsItem;
end;

function TCWSFMXFrame.ItemAlive(const AItem: TCWSFMXNavItem): Boolean;

  function InItems(const AItems: TCWSFMXNavItems): Boolean;
  var
    I: Integer;
  begin
    for I := 0 to AItems.Count - 1 do
      if (AItems[I] = AItem) or InItems(AItems[I].Items) then
        Exit(True);
    Result := False;
  end;

begin
  Result := (FNavigationView <> nil) and ((AItem = FNavigationView.SettingsItem) or
    InItems(FNavigationView.MenuItems) or InItems(FNavigationView.FooterMenuItems));
end;

procedure TCWSFMXFrame.NavSelectionChanged(const AView: TCWSFMXNavigationView;
  const AItem: TCWSFMXNavItem);
var
  ClassName: string;
  Cls: TCWSFMXPageClass;
begin
  if FSyncingSelection or FNavigating or (csDesigning in ComponentState) then
    Exit;
  ClassName := ItemPageClass(AItem);
  if ClassName = '' then
    Exit;
  FInitialPending := False;
  Cls := FindPageClass(ClassName);
  if Cls = nil then
    raise ECWSFMXFrameError.CreateFmt('Page class %s of the item "%s" not found. Add ' +
      'RegisterClass(%s) to the initialization section of its unit.',
      [ClassName, AItem.Text, ClassName]);
  DoNavigate(Cls, TValue.Empty, AItem, nmNew, FAnimations);
end;

function TCWSFMXFrame.NavBackRequested(const AView: TCWSFMXNavigationView): Boolean;
begin
  Result := FHandleBackButton and CanGoBack;
  if Result then
    GoBack;
end;

procedure TCWSFMXFrame.NavItemRemoving(const AView: TCWSFMXNavigationView;
  const AItem: TCWSFMXNavItem);

  function Affects(const AOther: TCWSFMXNavItem): Boolean;
  begin
    Result := (AOther <> nil) and ((AOther = AItem) or AItem.IsAncestorOf(AOther));
  end;

var
  I: Integer;
  E: TCWSFMXPageStackEntry;
  Info: TPageInfo;
begin
  // The stacks and the pages keep their page, only the item link goes.
  for I := 0 to FBackStack.Count - 1 do
    if Affects(FBackStack[I].Item) then
    begin
      E := FBackStack[I];
      E.Item := nil;
      FBackStack[I] := E;
    end;
  for I := 0 to FForwardStack.Count - 1 do
    if Affects(FForwardStack[I].Item) then
    begin
      E := FForwardStack[I];
      E.Item := nil;
      FForwardStack[I] := E;
    end;
  for Info in FPages do
    if Affects(Info.Item) then
      Info.Item := nil;
end;

{ --- Transition ------------------------------------------------------------ }

{ The pages animate as bitmaps, as WinUI recomposites cached visuals: the old
  page is drawn into a bitmap when the transition starts, the new one when its
  rise starts (after NavigatedTo, laid out at its final place). Each frame then
  draws one bitmap (FMX DrawBitmap, a GPU texture) instead of painting the page
  tree, and the live hosts keep their final bounds - no layout, no position or
  opacity change of a control in a frame. What changes in a page meanwhile
  shows at the end of the phase. A bitmap that cannot be made (no scene, too
  large, a scaled ancestor) leaves that phase to the live page as before. }

procedure TCWSFMXFrame.StartTransition(const AOld, ANew: TPageInfo);
begin
  FreeShots;
  FOld := AOld;
  FNew := ANew;
  FOld.Host.Visible := True;
  FOld.Host.Opacity := 1;
  FNew.Host.Visible := False;
  FNew.Host.Opacity := 1;
  LayoutHosts;
  // The old page as the screen shows it now (before the clock: the capture of
  // a large page takes a few milliseconds).
  FOldShot := CWSFMXSnapshotControl(FOld.Host);
  FShotOpacity := 1;
  SetPhase(tpFade);
  // As in WinUI the fade runs from the request: the first frame after it
  // already shows the page partly faded (the rise waits for its first frame,
  // see PaintChildren). The timer moves the transition on (TimerTick).
  FPhaseStart := FPhaseRequested;
  if FTimer = nil then
  begin
    FTimer := TCWSFMXAnimationTimer.Create(Self);
    FTimer.OnTimer := TimerTick;
  end;
  FTimer.Enabled := True;
end;

procedure TCWSFMXFrame.FinishTransition;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  FPhase := tpNone;
  FreeShots;
  if FOld <> nil then
  begin
    FOld.Host.Visible := False;
    FOld.Host.Opacity := 1;
  end;
  if FNew <> nil then
  begin
    FNew.Host.Visible := True;
    FNew.Host.Opacity := 1;
  end;
  FOld := nil;
  FNew := nil;
  LayoutHosts;
  if FFreeAfter.Count > 0 then
    TThread.ForceQueue(nil, FlushFreed);
end;

procedure TCWSFMXFrame.FreeShots;
begin
  FreeAndNil(FOldShot);
  FreeAndNil(FNewShot);
end;

procedure TCWSFMXFrame.PreparePage(const AInfo: TPageInfo);

  procedure StyleTree(const AControl: TControl);
  var
    I: Integer;
  begin
    if AControl is TStyledControl then
      TStyledControl(AControl).ApplyStyleLookup;
    for I := 0 to AControl.ControlsCount - 1 do
      StyleTree(AControl.Controls[I]);
  end;

  procedure AlignTree(const AControl: TControl);
  var
    I: Integer;
  begin
    if AControl is TCustomScrollBox then
      TCustomScrollBox(AControl).RealignContent
    else
      TFrameControlAccess(AControl).Realign;
    for I := 0 to AControl.ControlsCount - 1 do
      if AControl.Controls[I].Visible then
        AlignTree(AControl.Controls[I]);
    // The content size of a box follows the sizes its children got just now.
    if AControl is TCustomScrollBox then
      TCustomScrollBox(AControl).RealignContent;
  end;

begin
  { A page that was never painted has no styles yet: FMX applies a style
    when it paints the control (PrepareForPaint). Inside PaintTo (the bitmap
    of the rise) alignment is off, so a scroll box would get its content
    layout there and lay its content out only later, on the screen: the
    bitmap showed a half-done layout and the page jumped at the end of the
    rise. All styles first, then the layout, at the final bounds. }
  if (AInfo = nil) or (AInfo.Host = nil) then
    Exit;
  StyleTree(AInfo.Host);
  AlignTree(AInfo.Host);
end;

procedure TCWSFMXFrame.StartRise;
begin
  // The fade is over: the old page goes, the new one rises from 140 px low.
  FOld.Host.Visible := False;
  FOld.Host.Opacity := 1;
  FreeAndNil(FOldShot);
  FNew.Host.Visible := True;
  // The new page at its final place and size, styled and laid out; the rise
  // draws its bitmap 140 px low and moves it up.
  PreparePage(FNew);
  FreeAndNil(FNewShot);
  FNewShot := CWSFMXSnapshotControl(FNew.Host);
  FShotOffset := WinUIPageEntranceOffset;
  SetPhase(tpRise);
  LayoutHosts;
  InvalidateTransition;
end;

procedure TCWSFMXFrame.SetPhase(const APhase: TTransitionPhase);
begin
  FPhase := APhase;
  FPhaseStart := 0;
  FPhaseRequested := NowMs;
end;

function TCWSFMXFrame.PhaseProgress(const ANow: Double; const ADuration: Integer): Single;
begin
  if FPhaseStart = 0 then
    Result := 0
  else
    Result := EnsureRange((ANow - FPhaseStart) / ADuration, 0, 1);
end;

function TCWSFMXFrame.RiseOffset(const ANow: Double): Single;
begin
  if FPhase = tpRise then
    Result := WinUIPageEntranceOffset *
      (1 - CubicBezier(0.1, 0.9, 0.2, 1.0, PhaseProgress(ANow, WinUIPageEntranceMs)))
  else
    Result := WinUIPageEntranceOffset;
end;

function TCWSFMXFrame.ApplyTransitionState(const ANow: Double): Boolean;
var
  V: Single;
begin
  { Only the values that change from frame to frame: the opacity of the old
    page and the position of the new one (of their bitmaps, or of the live
    hosts without them). No layout, no visibility. True = a value changed.
    Called from the timer only, never from a paint: a value changed (or an
    invalidation) while FMX paints makes the Windows platform paint the
    window a second time at once (FInPaintUpdateRects). }
  Result := False;
  case FPhase of
    tpFade:
      if FOld <> nil then
      begin
        V := 1 - PhaseProgress(ANow, WinUIPageExitFadeMs);
        if FOldShot <> nil then
        begin
          Result := not SameValue(FShotOpacity, V, 0.001);
          if Result then
            FShotOpacity := V;
        end
        else
        begin
          Result := not SameValue(FOld.Host.Opacity, V, 0.001);
          if Result then
            FOld.Host.Opacity := V;
        end;
      end;
    tpRise:
      if FNew <> nil then
      begin
        if FNewShot <> nil then
        begin
          V := RiseOffset(ANow);
          Result := not SameValue(FShotOffset, V, 0.01);
          if Result then
            FShotOffset := V;
        end
        else
        begin
          V := Padding.Top + RiseOffset(ANow);
          Result := not SameValue(FNew.Host.Position.Y, V, 0.01);
          if Result then
            FNew.Host.Position.Y := V;
        end;
      end;
  end;
  if Result then
    InvalidateTransition;
end;

procedure TCWSFMXFrame.InvalidateTransition;
var
  Form: TCommonCustomForm;
  R: TRectF;
begin
  { With the fast Direct2D clip of CWSFMX.WinUI.CanvasD2D a partial repaint
    costs about its area: the frame alone. Without it FMX on Direct2D paints a
    part of a window through a layer as large as the whole window
    (TCanvasD2D.SetClipRects), which costs more than painting all of it (4K
    demo window: 36.5 ms for the frame area against 31.6 ms for the whole
    window): a frame that fills most of the window repaints the window. }
{$IFDEF MSWINDOWS}
  if CWSFMXFastD2DClipInstalled and GlobalCWSFMXUseFastD2DClip then
  begin
    // The frame rectangle, not Repaint: the update rectangle of a control
    // spans its children, and a page may hold a control far outside the
    // frame (the demo: the whole window), which PaintChildren clips anyway.
    if Scene <> nil then
      Scene.AddUpdateRect(AbsoluteRect)
    else
      Repaint;
    Exit;
  end;
{$ENDIF}
  if (Root <> nil) and (Root.GetObject is TCommonCustomForm) then
  begin
    Form := TCommonCustomForm(Root.GetObject);
    R := AbsoluteRect;
    if 2 * R.Width * R.Height >= Form.ClientWidth * Form.ClientHeight then
    begin
      Form.Invalidate;
      Exit;
    end;
  end;
  Repaint;
end;

procedure TCWSFMXFrame.TimerTick(Sender: TObject);
var
  Now: Double;
begin
  if (FOld = nil) or (FNew = nil) or (FPhase = tpNone) then
  begin
    FinishTransition;
    Exit;
  end;
  Now := NowMs;
  { The clock of a phase starts when its first frame is on the screen
    (PaintChildren): the page may be created, or painted for the first time,
    just before, and that frame can be slow. After that the animation follows
    the clock, so slow frames are dropped and it ends on time (a 4K window can
    take 30-50 ms per frame). A frame that is never painted (hidden or
    minimized) does not hold the transition. }
  if FPhaseStart = 0 then
  begin
    if (Now - FPhaseRequested) > 250 then
      FPhaseStart := Now;
    InvalidateTransition;
    Exit;
  end;
  case FPhase of
    tpFade:
      if (Now - FPhaseStart) >= WinUIPageExitFadeMs then
      begin
        // The old page goes and the new one comes in the same tick: the next
        // paint shows the first frame of the rise, never an empty frame.
        StartRise;
        Exit;
      end;
    tpRise:
      if (Now - FPhaseStart) >= WinUIPageEntranceMs then
      begin
        FinishTransition;
        InvalidateTransition;
        Exit;
      end;
  end;
  // The only place the state of a running phase moves: one invalidation per
  // tick, when a value changed.
  ApplyTransitionState(Now);
end;

procedure TCWSFMXFrame.LayoutHosts;
var
  Info: TPageInfo;
  Offset: Single;
begin
  for Info in FPages do
  begin
    if Info.Host = nil then
      Continue;
    { Every host at its final bounds, also the hidden new page during the
      fade: a page laid out away from its place keeps that place in what it
      computed from absolute positions (the content of a scroll box). Only
      the live page of a rise without a bitmap moves (from 140 px low). }
    Offset := 0;
    if (Info = FNew) and (FPhase = tpRise) and (FNewShot = nil) then
      Offset := RiseOffset(NowMs);
    Info.Host.SetBounds(Padding.Left, Padding.Top + Offset,
      Max(0, Width - Padding.Left - Padding.Right), Max(0, Height - Padding.Top - Padding.Bottom));
  end;
end;

procedure TCWSFMXFrame.Resize;
begin
  inherited;
  // The bitmaps show the pages at the old size: the transition ends at once
  // (a resize is never part of a paint).
  if (FPhase <> tpNone) and ((FOldShot <> nil) or (FNewShot <> nil)) then
  begin
    FinishTransition;
    InvalidateTransition;
  end;
  LayoutHosts;
end;

procedure TCWSFMXFrame.PaintChildren;
var
  Shot: TBitmap;
  Opacity, Offset: Single;
begin
  { A paint never changes a page (opacity, position, visibility) and never
    invalidates: on Windows a change made while FMX paints is stored in
    FInPaintUpdateRects and makes FMX paint the whole window a second time
    at once. The transition state moves only in TimerTick, which invalidates
    once per tick. }
  Shot := nil;
  Opacity := 1;
  Offset := 0;
  case FPhase of
    tpFade:
      if FOldShot <> nil then
      begin
        Shot := FOldShot;
        Opacity := FShotOpacity;
      end;
    tpRise:
      if FNewShot <> nil then
      begin
        Shot := FNewShot;
        Offset := FShotOffset;
      end;
  end;
  // A rectangular clip without the layer FMX pushes for ClipChildren: the
  // rising page stays inside the frame. The rounded corner comes from the
  // NavigationView content area around the frame.
  if FClip = nil then
    FClip := TCWSFMXRoundedClip.Create;
  FClip.BeginClip(Canvas, AbsoluteMatrix, LocalRect, LocalRect, TCWSFMXCornerRadii.Uniform(0));
  try
    if Shot <> nil then
    begin
      // The bitmap instead of the page tree (the live hosts are not painted).
      Canvas.SetMatrix(AbsoluteMatrix);
      CWSFMXDrawSnapshot(Canvas, Shot, TPointF.Create(Padding.Left, Padding.Top + Offset), Opacity);
    end
    else
      inherited;
  finally
    FClip.EndClip;
  end;
  // The first frame of a phase (opacity 1 / the page 140 px low) is painted:
  // the clock of the phase starts now.
  if (FPhase <> tpNone) and (FPhaseStart = 0) then
    FPhaseStart := NowMs;
end;

procedure TCWSFMXFrame.Paint;
var
  R: TRectF;
  Pal: TCWSFMXPalette;
begin
  if not (csDesigning in ComponentState) then
    Exit;
  // Design time: a dashed outline and a note; the pages appear at run time.
  Pal := FindPalette(Self);
  R := LocalRect;
  R.Inflate(-0.5, -0.5);
  Canvas.Stroke.Kind := TBrushKind.Solid;
  Canvas.Stroke.Color := Pal.ControlStrokeSecondary;
  Canvas.Stroke.Thickness := 1;
  Canvas.Stroke.Dash := TStrokeDash.Dash;
  Canvas.DrawRect(R, 0, 0, [], 1);
  Canvas.Stroke.Dash := TStrokeDash.Solid;
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := Pal.TextFillSecondary;
  Canvas.Font.Family := 'Segoe UI Variable Text';
  Canvas.Font.Size := 14;
  Canvas.Font.Style := [];
  if (FNavigationView <> nil) then
    Canvas.FillText(LocalRect, Format('%s: pages of %s appear here at run time',
      [Name, FNavigationView.Name]), True, 1, [], TTextAlign.Center, TTextAlign.Center)
  else
    Canvas.FillText(LocalRect, Name + ': pages appear here at run time', True, 1, [],
      TTextAlign.Center, TTextAlign.Center);
end;

end.
