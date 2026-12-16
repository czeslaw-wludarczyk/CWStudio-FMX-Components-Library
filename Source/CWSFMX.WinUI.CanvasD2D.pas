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
unit CWSFMX.WinUI.CanvasD2D;

{ Partial repaints of the FMX Direct2D canvas that cost about the dirty area.

  FMX (TCanvasD2D.SetClipRects) begins every partial repaint by pushing a
  Direct2D layer as large as the whole window, with the update rectangles as
  its geometric mask. Direct2D renders everything into that layer surface and
  blends the whole surface back at the end, so painting a 1x1 px rectangle of
  a 4K window costs about as much as painting the whole window (and painting
  a part may cost more than all of it).

  Here the update rectangles are cleared exactly like FMX clears them
  (transparent, so Mica and other backdrops stay intact) and the scene is
  clipped with PushAxisAlignedClip to their bounding rectangle. That clip
  costs nothing, and every drawing stays inside it. When several update
  rectangles do not tile their bounding rectangle a layer is still needed
  (the controls between them are not repainted), but only as large as the
  bounding rectangle, not the whole window.

  Why partial painting is valid at all: a window canvas renders into the
  back buffer of a DXGI_SWAP_EFFECT_SEQUENTIAL swap chain with one buffer
  (bit-block transfer model), whose content persists between Present calls;
  a transparent (layered) window renders into an own D3D texture, a bitmap
  canvas into the bitmap texture - both persist too. FMX relies on that for
  its own partial repaints.

  TCanvasD2D is declared in the implementation section of FMX.Canvas.D2D, so
  it cannot be inherited from. When FMX registers its canvas classes (at the
  first canvas or bitmap) and TCanvasD2D became the default canvas, its
  virtual methods DoBeginScene, DoEndScene and SetSize are replaced in its
  virtual method table; the originals are still called. The render target is found
  through RTTI (CanvasRenderTarget of CWSFMX.WinUI.RoundedClip); without it
  nothing is replaced. Not done inside the IDE.

  The same hooks make the canvas survive a lost device and failed buffers.
  FMX makes a new swap chain at every size step of a window; at 4K a fast
  resize can exhaust the driver (above all a virtual GPU), which then fails
  CreateSwapChain or removes the device:
  - SetSize releases everything that holds the old back buffer and flushes
    the device: Direct3D 10 destroys released resources only at a flush.
  - DoBeginScene retries once with fresh resources. If that fails too, the
    frame is skipped and painted again a moment later; only a failure that
    lasts (CMaxFailedFrames) is raised as the FMX exception.
  - TCanvasD2D.HandleDeviceRemoved sends a TContextLostMessage that nobody
    frees (ADispose = False): it is freed here.
  - FMX keeps bitmaps only on the device, so a lost device empties them all.
    Once the losses have stopped (CRestoreDelay) RestoreBitmaps loads the FMX
    style and the style books again, sends TCWSFMXDeviceRestoredMessage for
    the pictures of the application and repaints every form. }

interface

{$IFDEF MSWINDOWS}

var
  /// <summary>True (default): partial repaints of the Direct2D canvas use an
  /// axis-aligned clip instead of a window-sized layer. Read at every scene,
  /// so it can be switched at run time (for comparisons). False before the
  /// first canvas is made (in the initialization of a unit listed before the
  /// forms) leaves FMX completely untouched.</summary>
  GlobalCWSFMXUseFastD2DClip: Boolean = True;

/// <summary>True when the Direct2D canvas has been hooked (the fast clip is
/// in force while GlobalCWSFMXUseFastD2DClip is True).</summary>
function CWSFMXFastD2DClipInstalled: Boolean;

{$ENDIF}

implementation

{$IFDEF MSWINDOWS}

uses
  System.Classes, System.Types, System.UITypes, System.TypInfo, System.SysUtils, System.SyncObjs, System.Math, System.Math.Vectors, System.Rtti, System.Generics.Collections,
  System.Messaging, Winapi.Windows, Winapi.D2D1, Winapi.D3D10, FMX.Types, FMX.Types3D, FMX.Graphics, FMX.Platform,
  FMX.Platform.Win, FMX.Canvas.D2D, FMX.Controls, FMX.Forms, FMX.Styles,
  CWSFMX.WinUI.RoundedClip, CWSFMX.WinUI.Graphics;

type
  /// <summary>Reaches the protected virtual methods of TCanvas.</summary>
  TCanvasAccess = class(TCanvas);

  TBeginSceneMethod = function(Self: TObject; AClipRects: PClipRects; AContextHandle: THandle): Boolean;
  TEndSceneMethod = procedure(Self: TObject);
  TSetSizeMethod = procedure(Self: TObject; const AWidth, AHeight: Single);

  /// <summary>The clip pushed for one canvas scene.</summary>
  TClipState = record
    Canvas: TObject;
    Target: ID2D1RenderTarget;
    LayerPushed: Boolean;
  end;

const
  /// <summary>Delay before a skipped frame is painted again.</summary>
  CRepaintDelay = 50;
  /// <summary>Frames that may fail in a row before the exception is raised.</summary>
  CMaxFailedFrames = 40;
  /// <summary>Quiet time after the last lost device before the bitmaps are
  /// restored: a fast resize can lose it several times in a row.</summary>
  CRestoreDelay = 300;
  CRepaintTimerId = $43575344;

var
  GHookedClass: TClass;
  GBeginSceneOffset, GEndSceneOffset, GSetSizeOffset: NativeInt;
  GOrigSetSize: TSetSizeMethod;
  GContextLostId: TMessageSubscriptionId;
  GFailedFrames: Integer;
  GOrigBeginScene: TBeginSceneMethod;
  GOrigEndScene: TEndSceneMethod;
  GTargetAvailable: Boolean;
  GStates: TList<TClipState>;
  GStatesLock: TObject;

threadvar
  // Inside an original method of TCanvasD2D; the message it sent, not freed.
  GInOriginal: Integer;
  GLostMessage: TObject;

function BeginSceneOffset: NativeInt;
asm
  {$IFDEF CPUX64}
  MOV RAX, VMTOFFSET TCanvasAccess.DoBeginScene
  {$ELSE}
  MOV EAX, VMTOFFSET TCanvasAccess.DoBeginScene
  {$ENDIF}
end;

function EndSceneOffset: NativeInt;
asm
  {$IFDEF CPUX64}
  MOV RAX, VMTOFFSET TCanvasAccess.DoEndScene
  {$ELSE}
  MOV EAX, VMTOFFSET TCanvasAccess.DoEndScene
  {$ENDIF}
end;

function SetSizeOffset: NativeInt;
asm
  {$IFDEF CPUX64}
  MOV RAX, VMTOFFSET TCanvasAccess.SetSize
  {$ELSE}
  MOV EAX, VMTOFFSET TCanvasAccess.SetSize
  {$ENDIF}
end;

function CWSFMXFastD2DClipInstalled: Boolean;
begin
  Result := GHookedClass <> nil;
end;

{ The clip }

/// <summary>Clears ARects and pushes the clip of a scene that began without
/// them. Mirrors TCanvasD2D.SetClipRects.</summary>
procedure PushUpdateClip(const ACanvas: TCanvas; const ATarget: ID2D1RenderTarget; const ARects: TClipRects);
var
  Rects: TClipRects;
  Bounds, R: TRectF;
  Area, BoundsArea: Single;
  Tiles, HasBounds: Boolean;
  I, J: Integer;
  Geoms: array of ID2D1Geometry;
  Group: ID2D1GeometryGroup;
  Layer: ID2D1Layer;
  Params: TD2D1LayerParameters;
  Transparent: TD2D1ColorF;
  State: TClipState;
begin
  // The whole canvas: TCanvasD2D neither clears nor clips.
  if (Length(ARects) = 1) and (ARects[0] = TRectF.Create(0, 0, ACanvas.Width, ACanvas.Height)) then
    Exit;

  // The same space as TCanvasD2D.SetClipRects: device pixels through Scale,
  // the rectangles aligned to pixels when Scale is fractional.
  ATarget.SetTransform(TD2DMatrix3X2F.Scale(ACanvas.Scale, ACanvas.Scale, D2D1PointF(0, 0)));
  Transparent := D2D1ColorF(0, 0, 0, 0);
  SetLength(Rects, Length(ARects));
  HasBounds := False;
  Area := 0;
  Bounds := TRectF.Empty;
  for I := 0 to High(ARects) do
  begin
    R := ARects[I];
    if not ACanvas.IsScaleInteger then
      R := ACanvas.AlignToPixel(R);
    Rects[I] := R;
    // First clear, transparent like TCanvasD2D: the form paints its
    // background (or nothing, over a Mica backdrop) on top. Aliased: a pixel
    // is cleared exactly when it is also inside the clip below.
    ATarget.PushAxisAlignedClip(D2D1RectF(R.Left, R.Top, R.Right, R.Bottom), D2D1_ANTIALIAS_MODE_ALIASED);
    ATarget.Clear(Transparent);
    ATarget.PopAxisAlignedClip;
    if R.IsEmpty then
      Continue;
    Area := Area + R.Width * R.Height;
    if HasBounds then
    begin
      Bounds.Left := Min(Bounds.Left, R.Left);
      Bounds.Top := Min(Bounds.Top, R.Top);
      Bounds.Right := Max(Bounds.Right, R.Right);
      Bounds.Bottom := Max(Bounds.Bottom, R.Bottom);
    end
    else
    begin
      Bounds := R;
      HasBounds := True;
    end;
  end;

  // The outermost clip: everything FMX and the controls push later (layers of
  // ClipChildren, rounded clips, axis-aligned clips) is popped before
  // DoEndScene pops this one.
  ATarget.PushAxisAlignedClip(D2D1RectF(Bounds.Left, Bounds.Top, Bounds.Right, Bounds.Bottom),
    D2D1_ANTIALIAS_MODE_ALIASED);
  State.Canvas := ACanvas;
  State.Target := ATarget;
  State.LayerPushed := False;

  // Several rectangles: the bounding rectangle is enough only when they tile
  // it (no overlaps, the same area). Otherwise the parts between them must
  // stay untouched - the controls there are not repainted - so the
  // rectangles become the mask of a layer, as in FMX, but of a layer only as
  // large as the bounding rectangle.
  if Length(Rects) > 1 then
  begin
    BoundsArea := Bounds.Width * Bounds.Height;
    Tiles := Area >= BoundsArea * (1 - 1E-4);
    I := 0;
    while Tiles and (I < High(Rects)) do
    begin
      for J := I + 1 to High(Rects) do
        if Rects[I].IntersectsWith(Rects[J]) then
        begin
          Tiles := False;
          Break;
        end;
      Inc(I);
    end;
    if not Tiles then
    begin
      SetLength(Geoms, Length(Rects));
      J := 0;
      for I := 0 to High(Rects) do
        if Succeeded(TCustomCanvasD2D.SharedFactory.CreateRectangleGeometry(D2D1RectF(Rects[I].Left,
          Rects[I].Top, Rects[I].Right, Rects[I].Bottom), ID2D1RectangleGeometry(Geoms[J]))) and
          (Geoms[J] <> nil) then
          Inc(J);
      if (J = Length(Geoms)) and
        Succeeded(TCustomCanvasD2D.SharedFactory.CreateGeometryGroup(D2D1_FILL_MODE_WINDING, @Geoms[0],
          Length(Geoms), Group)) and (Group <> nil) and
        Succeeded(ATarget.CreateLayer(nil, Layer)) and (Layer <> nil) then
      begin
        Params.contentBounds := D2D1RectF(Bounds.Left, Bounds.Top, Bounds.Right, Bounds.Bottom);
        Params.geometricMask := Group;
        Params.maskAntialiasMode := D2D1_ANTIALIAS_MODE_ALIASED;
        Params.maskTransform := TD2DMatrix3X2F.Identity;
        Params.opacity := 1;
        Params.opacityBrush := nil;
        Params.layerOptions := D2D1_LAYER_OPTIONS_NONE;
        ATarget.PushLayer(Params, Layer);
        State.LayerPushed := True;
      end;
    end;
  end;

  TMonitor.Enter(GStatesLock);
  try
    GStates.Add(State);
  finally
    TMonitor.Exit(GStatesLock);
  end;
end;

/// <summary>Pops what PushUpdateClip pushed for ACanvas, if anything. False
/// APop only forgets it.</summary>
procedure PopUpdateClip(const ACanvas: TObject; const APop: Boolean = True);
var
  State: TClipState;
  I: Integer;
  Found: Boolean;
begin
  Found := False;
  TMonitor.Enter(GStatesLock);
  try
    for I := GStates.Count - 1 downto 0 do
      if GStates[I].Canvas = ACanvas then
      begin
        State := GStates[I];
        GStates.Delete(I);
        Found := True;
        Break;
      end;
  finally
    TMonitor.Exit(GStatesLock);
  end;
  if not Found or not APop then
    Exit;
  if State.LayerPushed then
    State.Target.PopLayer;
  State.Target.PopAxisAlignedClip;
  // No reference to the render target is kept between frames: FMX recreates
  // it (and the swap chain) on resize and device loss.
  State.Target := nil;
end;

{ Lost devices and failed buffers }

procedure EnterOriginal;
begin
  Inc(GInOriginal);
end;

/// <summary>Frees the TContextLostMessage the original method left behind.
/// True = the device was lost in it.</summary>
function LeaveOriginal: Boolean;
var
  Msg: TObject;
begin
  Dec(GInOriginal);
  Msg := GLostMessage;
  GLostMessage := nil;
  Result := Msg <> nil;
  Msg.Free;
end;

procedure RepaintTimer(AWnd: HWND; AMsg: UINT; AId: UINT_PTR; ATime: DWORD); stdcall;
begin
  KillTimer(AWnd, AId);
  InvalidateRect(AWnd, nil, False);
end;

/// <summary>The window of ACanvas, 0 for a bitmap canvas or a window without
/// a client area (minimized): those have no frame to repeat.</summary>
function PaintableWindow(const ACanvas: TCanvas): HWND;
var
  R: TRect;
begin
  Result := 0;
  if (TCanvasAccess(ACanvas).Parent = nil) or (TCanvasAccess(ACanvas).Bitmap <> nil) then
    Exit;
  Result := WindowHandleToPlatform(TCanvasAccess(ACanvas).Parent).Wnd;
  if not GetClientRect(Result, R) or R.IsEmpty then
    Result := 0;
end;

/// <summary>Paints the whole window again a moment later. A timer of the
/// window: repeated calls are one repaint, and it dies with the window.</summary>
procedure RepaintLater(const AWnd: HWND);
begin
  if AWnd <> 0 then
    SetTimer(AWnd, CRepaintTimerId, CRepaintDelay, @RepaintTimer);
end;

procedure FlushDevice;
begin
  if TCustomCanvasD2D.SharedDevice <> nil then
    TCustomCanvasD2D.SharedDevice.Flush;
end;

procedure HookedSetSize(Self: TObject; const AWidth, AHeight: Single);
var
  Canvas: TCanvas;
  Resized: Boolean;
begin
  Canvas := TCanvas(Self);
  // The comparison of TCanvasD2D.SetSize, which drops the swap chain then.
  Resized := (TCanvasAccess(Canvas).Parent <> nil) and (not SameValue(Canvas.Width, AWidth, TEpsilon.Matrix) or
    not SameValue(Canvas.Height, AHeight, TEpsilon.Matrix));
  if Resized then
    ReleaseClipLayers(CanvasRenderTarget(Canvas));
  EnterOriginal;
  try
    GOrigSetSize(Self, AWidth, AHeight);
  finally
    if LeaveOriginal then
      RepaintLater(PaintableWindow(Canvas));
  end;
  if Resized then
    FlushDevice;
end;

/// <summary>Drops the buffers of a window canvas, also half-made ones, and the
/// device when it is lost. TCanvasD2D does both when its size changes.</summary>
procedure ResetWindowBuffers(const ACanvas: TCanvas);
var
  W, H: Single;
begin
  W := ACanvas.Width;
  H := ACanvas.Height;
  try
    HookedSetSize(ACanvas, 0, 0);
  finally
    HookedSetSize(ACanvas, W, H);
  end;
end;

/// <summary>TCanvasD2D.DoBeginScene that survives a lost device and buffers
/// that could not be made.</summary>
function SafeBeginScene(const ACanvas: TCanvas; AClipRects: PClipRects; AContextHandle: THandle): Boolean;

  function TryBegin: Boolean;
  begin
    EnterOriginal;
    try
      Result := GOrigBeginScene(ACanvas, AClipRects, AContextHandle);
    finally
      LeaveOriginal;
    end;
  end;

var
  Wnd: HWND;
begin
  Wnd := PaintableWindow(ACanvas);
  if Wnd = 0 then
    Exit(TryBegin);

  try
    Result := TryBegin;
  except
    on EGraphicsException do
      Result := False;
  end;
  if not Result then
    try
      ResetWindowBuffers(ACanvas);
      // The new buffers are empty: not only the update rectangles are painted.
      RepaintLater(Wnd);
      Result := TryBegin;
    except
      on EGraphicsException do
      begin
        Inc(GFailedFrames);
        if GFailedFrames >= CMaxFailedFrames then
        begin
          GFailedFrames := 0;
          raise;
        end;
        RepaintLater(Wnd);
        Result := False;
      end;
    end;
  if Result then
    GFailedFrames := 0;
end;

{ The replaced virtual methods of TCanvasD2D }

function HookedBeginScene(Self: TObject; AClipRects: PClipRects; AContextHandle: THandle): Boolean;
var
  Target: ID2D1RenderTarget;
begin
  // Defensive: an entry left by a scene that never reached DoEndScene is
  // forgotten (popping it outside BeginDraw would be an error).
  PopUpdateClip(Self, False);
  if not GlobalCWSFMXUseFastD2DClip or not GTargetAvailable or (AClipRects = nil) or
    (Length(AClipRects^) = 0) then
    Exit(SafeBeginScene(TCanvas(Self), AClipRects, AContextHandle));

  // Without the clip rectangles TCanvasD2D pushes no layer; the clip is done
  // here instead.
  Result := SafeBeginScene(TCanvas(Self), nil, AContextHandle);
  if not Result then
    Exit;
  Target := CanvasRenderTarget(TCanvas(Self));
  if Target = nil then
  begin
    // Cannot happen (the scene began, so the render target exists and its
    // field was found through RTTI): leave the fast path for good.
    GTargetAvailable := False;
    Exit;
  end;
  PushUpdateClip(TCanvas(Self), Target, AClipRects^);
end;

procedure HookedEndScene(Self: TObject);
begin
  PopUpdateClip(Self);
  EnterOriginal;
  try
    GOrigEndScene(Self);
  finally
    // The device was lost while painting: the frame was not presented.
    if LeaveOriginal then
      RepaintLater(PaintableWindow(TCanvas(Self)));
  end;
end;

{ Restoring the bitmaps }

var
  GRestoreTimer: UINT_PTR;

/// <summary>Loads the active FMX style again when it is one of the platform
/// styles in the resources. A style the application set itself is not
/// replaced: where it came from is not known.</summary>
procedure ReloadPlatformStyle;
var
  Active, Fresh: TFmxObject;
  Names: TArray<string>;
  Name: string;
begin
  Active := TStyleManager.ActiveStyle(nil);
  if Active = nil then
    Exit;
  TStyleManager.EnumStyleResources(
    procedure(const AResourceName: string; const APlatform: TOSPlatform)
    begin
      if (APlatform = TOSPlatform.Windows) and
        (FindResource(FindClassHInstance(TStyledControl), PChar(AResourceName), RT_RCDATA) <> 0) then
        Names := Names + [AResourceName];
    end);
  for Name in Names do
  begin
    Fresh := TStyleStreaming.LoadFromResource(FindClassHInstance(TStyledControl), Name, RT_RCDATA);
    if Fresh = nil then
      Continue;
    TStyleManager.RemoveStyleFromGlobalPool(Fresh);
    if TStyleStreaming.SameStyle(Active, Fresh) then
    begin
      // Frees the old style and applies the new one to every control.
      TStyleManager.SetStyle(Fresh);
      Exit;
    end;
    Fresh.Free;
  end;
end;

/// <summary>Loads the styles of ABook again from the binary copy it keeps.
/// True = its style is the active style of the application.</summary>
function ReloadStyleBook(const ABook: TStyleBook): Boolean;
var
  Copy: TStyleBook;
  I: Integer;
begin
  Result := False;
  if (ABook.Styles.Count = 0) or (ABook.Style = nil) or (ABook.Style.ChildrenCount = 0) then
    Exit;
  // Not UseStyleManager: FMX looks at it only while the book is loaded.
  Result := TStyleManager.ActiveStyle(nil) = ABook.Style;
  Copy := TStyleBook.Create(nil);
  try
    // Assign copies the binary data, not the (empty) bitmaps, and marks the
    // item to be loaded from it.
    for I := 0 to ABook.Styles.Count - 1 do
    begin
      while Copy.Styles.Count <= I do
        Copy.Styles.Add;
      Copy.Styles[I].Assign(ABook.Styles[I]);
    end;
    TMessageManager.DefaultManager.SendMessage(nil, TBeforeStyleChangingMessage.Create, True);
    for I := 0 to ABook.Styles.Count - 1 do
      ABook.Styles[I].Assign(Copy.Styles[I]);
  finally
    Copy.Free;
  end;
  if Result then
    TStyleManager.SetStyle(ABook.Style)
  else
    TMessageManager.DefaultManager.SendMessage(nil, TStyleChangedMessage.Create(ABook, nil), True);
end;

/// <summary>True = one of the books holds the active style.</summary>
function ReloadStyleBooks(const AOwner: TComponent): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 0 to AOwner.ComponentCount - 1 do
    if AOwner.Components[I] is TStyleBook then
      Result := ReloadStyleBook(TStyleBook(AOwner.Components[I])) or Result
    else if AOwner.Components[I] is TFrame then
      Result := ReloadStyleBooks(AOwner.Components[I]) or Result;
end;

procedure RestoreBitmaps;
var
  I: Integer;
  BookActive: Boolean;
begin
  if (Application = nil) or Application.Terminated or (Screen = nil) then
    Exit;
  try
    BookActive := False;
    for I := 0 to Screen.DataModuleCount - 1 do
      BookActive := ReloadStyleBooks(Screen.DataModules[I]) or BookActive;
    for I := 0 to Screen.FormCount - 1 do
      if Screen.Forms[I] <> nil then
        BookActive := ReloadStyleBooks(Screen.Forms[I]) or BookActive;
    // SetStyle frees the active style, which must not be that of a book.
    if not BookActive then
      ReloadPlatformStyle;
    TMessageManager.DefaultManager.SendMessage(nil, TCWSFMXDeviceRestoredMessage.Create, True);
  finally
    // Copies taken from pictures before the application loaded them again.
    Inc(CWSFMXBitmapGeneration);
    for I := 0 to Screen.FormCount - 1 do
      if Screen.Forms[I] <> nil then
        Screen.Forms[I].Invalidate;
  end;
end;

procedure RestoreTimer(AWnd: HWND; AMsg: UINT; AId: UINT_PTR; ATime: DWORD); stdcall;
begin
  KillTimer(0, AId);
  if AId <> GRestoreTimer then
    Exit;
  GRestoreTimer := 0;
  try
    RestoreBitmaps;
  except
    Application.HandleException(nil);
  end;
end;

/// <summary>Main thread: (re)starts the wait for RestoreBitmaps.</summary>
procedure StartRestoreTimer;
begin
  if GRestoreTimer <> 0 then
    KillTimer(0, GRestoreTimer);
  GRestoreTimer := SetTimer(0, 0, CRestoreDelay, @RestoreTimer);
end;

procedure BitmapsLost;
begin
  // Only with the hooks: not in the IDE, not with another canvas.
  if GHookedClass = nil then
    Exit;
  TInterlocked.Increment(CWSFMXBitmapGeneration);
  if TThread.CurrentThread.ThreadID = MainThreadID then
    StartRestoreTimer
  else
    TThread.ForceQueue(nil,
      procedure
      begin
        StartRestoreTimer;
      end);
end;

{ Hooking }

function WriteSlot(const AClass: TClass; const AOffset: NativeInt; const AValue: Pointer): Boolean;
var
  Slot: PPointer;
  OldProtect: DWORD;
begin
  Slot := PPointer(PByte(AClass) + AOffset);
  Result := VirtualProtect(Slot, SizeOf(Pointer), PAGE_EXECUTE_READWRITE, OldProtect);
  if Result then
  begin
    Slot^ := AValue;
    VirtualProtect(Slot, SizeOf(Pointer), OldProtect, OldProtect);
    FlushInstructionCache(GetCurrentProcess, Slot, SizeOf(Pointer));
  end;
end;

function HasTargetField(const AClass: TClass): Boolean;
var
  Context: TRttiContext;
  RttiType: TRttiType;
  Field: TRttiField;
begin
  Context := TRttiContext.Create;
  try
    RttiType := Context.GetType(AClass);
    Field := nil;
    if RttiType <> nil then
      Field := RttiType.GetField('FTarget');
    Result := (Field <> nil) and (Field.FieldType <> nil) and (Field.FieldType.TypeKind = tkInterface);
  finally
    Context.Free;
  end;
end;

procedure HookCanvasClass(const AClass: TClass);
begin
  if (GHookedClass <> nil) or (AClass = nil) or (AClass.ClassName <> 'TCanvasD2D') or
    not AClass.InheritsFrom(TCustomCanvasD2D) or not HasTargetField(AClass) then
    Exit;
  GBeginSceneOffset := BeginSceneOffset;
  GEndSceneOffset := EndSceneOffset;
  GSetSizeOffset := SetSizeOffset;
  @GOrigBeginScene := PPointer(PByte(AClass) + GBeginSceneOffset)^;
  @GOrigEndScene := PPointer(PByte(AClass) + GEndSceneOffset)^;
  @GOrigSetSize := PPointer(PByte(AClass) + GSetSizeOffset)^;
  if (@GOrigBeginScene = nil) or (@GOrigEndScene = nil) or (@GOrigSetSize = nil) then
    Exit;
  if not WriteSlot(AClass, GSetSizeOffset, @HookedSetSize) then
    Exit;
  if not WriteSlot(AClass, GEndSceneOffset, @HookedEndScene) then
  begin
    WriteSlot(AClass, GSetSizeOffset, @GOrigSetSize);
    Exit;
  end;
  if not WriteSlot(AClass, GBeginSceneOffset, @HookedBeginScene) then
  begin
    WriteSlot(AClass, GEndSceneOffset, @GOrigEndScene);
    WriteSlot(AClass, GSetSizeOffset, @GOrigSetSize);
    Exit;
  end;
  GTargetAvailable := True;
  GHookedClass := AClass;
end;

procedure UnhookCanvasClass;
begin
  if GHookedClass = nil then
    Exit;
  if PPointer(PByte(GHookedClass) + GBeginSceneOffset)^ = @HookedBeginScene then
    WriteSlot(GHookedClass, GBeginSceneOffset, @GOrigBeginScene);
  if PPointer(PByte(GHookedClass) + GEndSceneOffset)^ = @HookedEndScene then
    WriteSlot(GHookedClass, GEndSceneOffset, @GOrigEndScene);
  if PPointer(PByte(GHookedClass) + GSetSizeOffset)^ = @HookedSetSize then
    WriteSlot(GHookedClass, GSetSizeOffset, @GOrigSetSize);
  GHookedClass := nil;
end;

{ Registration }

type
  /// <summary>Wraps the FMX canvas service to hook TCanvasD2D as soon as FMX
  /// has registered it (TCanvasD2D is private to FMX.Canvas.D2D).</summary>
  TCWSFMXCanvasService = class(TInterfacedObject, IFMXCanvasService)
  private
    FInner: IFMXCanvasService;
    procedure RegisterCanvasClasses;
    procedure UnregisterCanvasClasses;
  public
    constructor Create(const AInner: IFMXCanvasService);
  end;

var
  GCanvasService: TCWSFMXCanvasService;

constructor TCWSFMXCanvasService.Create(const AInner: IFMXCanvasService);
begin
  inherited Create;
  FInner := AInner;
end;

procedure TCWSFMXCanvasService.RegisterCanvasClasses;
begin
  if FInner = nil then
    Exit;
  FInner.RegisterCanvasClasses;
  // Only the canvas FMX really chose (not when the GPU or Skia canvas is the
  // default). DefaultCanvas is asked while FMX is inside DefaultCanvas
  // itself: the list is complete now, both calls choose the same class.
  if GlobalCWSFMXUseFastD2DClip then
    HookCanvasClass(TCanvasManager.DefaultCanvas);
end;

procedure TCWSFMXCanvasService.UnregisterCanvasClasses;
begin
  if FInner <> nil then
    FInner.UnregisterCanvasClasses;
end;

procedure InstallCanvasService;
var
  Inner: IFMXCanvasService;
begin
  // Not in the IDE: the package that holds this unit can be unloaded there
  // while the hooks and the service would stay.
  if SameText(ExtractFileName(ParamStr(0)), 'bds.exe') then
    Exit;
  if (TPlatformServices.Current = nil) or
    not TPlatformServices.Current.SupportsPlatformService(IFMXCanvasService, Inner) then
    Exit;
  GCanvasService := TCWSFMXCanvasService.Create(Inner);
  GCanvasService._AddRef;
  TPlatformServices.Current.RemovePlatformService(IFMXCanvasService);
  TPlatformServices.Current.AddPlatformService(IFMXCanvasService, GCanvasService);
end;

procedure UninstallCanvasService;
var
  Current: IFMXCanvasService;
begin
  if GCanvasService = nil then
    Exit;
  // Give the FMX service back when nobody wrapped this one in the meantime.
  if (TPlatformServices.Current <> nil) and
    TPlatformServices.Current.SupportsPlatformService(IFMXCanvasService, Current) and
    ((Current as TObject) = GCanvasService) then
  begin
    Current := nil;
    TPlatformServices.Current.RemovePlatformService(IFMXCanvasService);
    TPlatformServices.Current.AddPlatformService(IFMXCanvasService, GCanvasService.FInner);
  end;
  Current := nil;
  GCanvasService._Release;
  GCanvasService := nil;
end;

initialization
  GStatesLock := TObject.Create;
  GStates := TList<TClipState>.Create;
  GContextLostId := TMessageManager.DefaultManager.SubscribeToMessage(TContextLostMessage,
    procedure(const Sender: TObject; const M: TMessage)
    begin
      if GInOriginal > 0 then
        GLostMessage := M;
      BitmapsLost;
    end);
  InstallCanvasService;

finalization
  TMessageManager.DefaultManager.Unsubscribe(TContextLostMessage, GContextLostId);
  if GRestoreTimer <> 0 then
    KillTimer(0, GRestoreTimer);
  // Canvases still alive (FMX frees its forms later) paint with the FMX
  // methods again; no scene is open at this point.
  UnhookCanvasClass;
  UninstallCanvasService;
  FreeAndNil(GStates);
  FreeAndNil(GStatesLock);

{$ENDIF}

end.
