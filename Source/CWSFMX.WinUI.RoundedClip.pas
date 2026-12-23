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
unit CWSFMX.WinUI.RoundedClip;

{ Rounded clip for the children of a control (the content of a WinUI card,
  e.g. the ContentGrid of NavigationView with CornerRadius 8,0,0,0): what the
  children paint outside the rounded shape is cut away, anti-aliased, and the
  pixels under it stay as they were (also the transparent Mica backdrop).

  FMX clips children by pushing a Direct2D layer with a rectangle as its
  geometric mask (TCanvasD2D.DoIntersectClipRect). This does the same with a
  rounded geometry, so it costs about what ClipChildren costs. The render
  target of the canvas is private in FMX: it is found once through RTTI.
  Other canvases (GPU, Skia, macOS...) are left unclipped: Push returns False. }

interface

uses
  System.Types, System.Math.Vectors, FMX.Graphics, CWSFMX.WinUI.Graphics
  {$IFDEF MSWINDOWS}, Winapi.D2D1{$ENDIF};

type
  /// <summary>One rounded clip: Push before painting the children, Pop after.
  /// Keeps the geometry of the last shape.</summary>
  TCWSFMXRoundedClip = class
  private
    {$IFDEF MSWINDOWS}
  type
    TOuterPush = record
      Target: ID2D1RenderTarget;
      PaintLayer: ID2D1Layer;
      AxisAligned: Boolean;
    end;
  var
    { Pushes that are still open while the same control is painted once more,
      into a bitmap (the backdrop of an acrylic panel inside of it). }
    FOuter: TArray<TOuterPush>;
    FGeometry: ID2D1Geometry;
    FTarget: ID2D1RenderTarget;
    FLayer: ID2D1Layer;
    FLayerTarget: ID2D1RenderTarget;   // the render target FLayer belongs to
    FPaintLayer: ID2D1Layer;           // the layer of a push into a bitmap
    {$ENDIF}
    FRect: TRectF;
    FRadii: TCWSFMXCornerRadii;
    FGeometrySmoothing: Single;
    FSmoothing: Single;
    FGeometryOutside: Boolean;
    FOutside: Boolean;
    FBounds: TRectF;
    FPushed: Boolean;
    FAxisAligned: Boolean;
    FCanvas: TCanvas;
    FState: TCanvasSaveState;
    {$IFDEF MSWINDOWS}
    procedure Pushed(const ATarget: ID2D1RenderTarget; const APaintLayer: ID2D1Layer;
      const AAxisAligned: Boolean);
    function Geometry(const ARect: TRectF; const ARadii: TCWSFMXCornerRadii;
      const ABounds: TRectF): ID2D1Geometry;
    {$ENDIF}
  public
    destructor Destroy; override;
    /// <summary>Corner smoothing of the rounded shape (0 = circular arcs, see
    /// AddSmoothRoundRect).</summary>
    property Smoothing: Single read FSmoothing write FSmoothing;
    /// <summary>True inverts Push: it clips to the bounds minus the shape (a
    /// shadow that must not show through a translucent fill).</summary>
    property Outside: Boolean read FOutside write FOutside;
    /// <summary>Clips what ACanvas paints from now on to ARect with ARadii.
    /// AMatrix is the matrix of ARect (the AbsoluteMatrix of the control);
    /// it becomes the canvas matrix. False = not clipped (no Direct2D canvas).</summary>
    function Push(const ACanvas: TCanvas; const AMatrix: TMatrix; const ARect: TRectF;
      const ARadii: TCWSFMXCornerRadii; const ABounds: TRectF): Boolean; overload;
    function Push(const ACanvas: TCanvas; const AMatrix: TMatrix; const ARect: TRectF;
      const ARadii: TCWSFMXCornerRadii): Boolean; overload;
    /// <summary>Plain rectangular clip without a layer (PushAxisAlignedClip):
    /// cheaper than the layer FMX pushes for ClipChildren. False = no Direct2D canvas.</summary>
    function PushRect(const ACanvas: TCanvas; const AMatrix: TMatrix; const ARect: TRectF): Boolean;
    /// <summary>Ends the clip of the last Push that returned True.</summary>
    procedure Pop;
    /// <summary>Clips the children of a control: to AClip, and to AShape with
    /// ARadii when a radius is above 0. On a Direct2D canvas a rounded shape is
    /// one layer and a plain rectangle a PushAxisAlignedClip (no layer, unlike
    /// the FMX ClipChildren); other canvases get the FMX rectangle clip. Every
    /// BeginClip needs its EndClip.</summary>
    procedure BeginClip(const ACanvas: TCanvas; const AMatrix: TMatrix; const AClip, AShape: TRectF;
      const ARadii: TCWSFMXCornerRadii);
    procedure EndClip;
  end;

var
  /// <summary>False turns every rounded clip off (for tests and comparisons).</summary>
  CWSFMXRoundedClipEnabled: Boolean = True;
  /// <summary>False makes BeginClip use the FMX clip (a layer) for rectangles too
  /// (for comparisons).</summary>
  CWSFMXFastClipEnabled: Boolean = True;
  /// <summary>Above 0: the window is being resized step by step (see
  /// InLiveResize). Code that resizes a window in steps itself (an animation,
  /// a test) may raise it for the duration; the modal size loop of Windows is
  /// detected without it.</summary>
  CWSFMXLiveResizeCount: Integer = 0;

/// <summary>True while a window of this thread is in the Windows move / size
/// loop (or CWSFMXLiveResizeCount is above 0). FMX makes a new swap chain and
/// render target at every size step, so every device resource (layer) is new
/// in each step: clips keep layers small then instead of window-sized.</summary>
function InLiveResize: Boolean;

/// <summary>Brackets a paint into a bitmap (CWSFMXSnapshotControl): the
/// rounded clips stay rounded, but each push gets a layer of its own, sized to
/// what it clips and released at Pop. The layers the clips keep for the window
/// are neither used nor dropped, and WarmLayers does nothing. Nests.</summary>
procedure BeginOffscreenPaint;
procedure EndOffscreenPaint;

/// <summary>True between BeginOffscreenPaint and EndOffscreenPaint.</summary>
function InOffscreenPaint: Boolean;

/// <summary>Rounded clips work: the default canvas is Direct2D and the clip is on.</summary>
function RoundedClipAvailable: Boolean;

/// <summary>Any of the four radii above 0.</summary>
function HasRadius(const ARadii: TCWSFMXCornerRadii): Boolean;

/// <summary>The Direct2D render target of a FMX canvas, nil for other canvases.</summary>
{$IFDEF MSWINDOWS}
function CanvasRenderTarget(const ACanvas: TCanvas): ID2D1RenderTarget;

/// <summary>Releases the layers that rounded clips keep for ATarget. A kept
/// layer holds its render target, and that the back buffer of the window
/// (33 MB at 4K): clips that are not painted again (hidden pages) would keep
/// the buffers of old window sizes alive.</summary>
procedure ReleaseClipLayers(const ATarget: ID2D1RenderTarget);
{$ENDIF}

/// <summary>Makes Direct2D keep layer surfaces as large as the canvas, once per
/// size: every clip (ClipChildren, rounded clips) is a layer, and a layer
/// larger than any before gets a new surface. Content that widens in every
/// frame (a NavigationView pane closing for the first time) otherwise pays
/// for new full-size surfaces in each frame.</summary>
procedure WarmLayers(const ACanvas: TCanvas; const ACount: Integer);

implementation

uses
  System.SysUtils, System.Rtti, System.TypInfo, System.Generics.Collections
  {$IFDEF MSWINDOWS}, System.Messaging, Winapi.Windows, FMX.Types3D, FMX.Canvas.D2D{$ENDIF};

var
  GOffscreenPaint: Integer;

procedure BeginOffscreenPaint;
begin
  Inc(GOffscreenPaint);
end;

procedure EndOffscreenPaint;
begin
  if GOffscreenPaint > 0 then
    Dec(GOffscreenPaint);
end;

function InOffscreenPaint: Boolean;
begin
  Result := GOffscreenPaint > 0;
end;

{$IFDEF MSWINDOWS}

var
  // Offset of TCanvasD2D.FTarget per canvas class (-1 = the class has none).
  GTargetOffsets: TDictionary<TClass, Integer>;
  // The clips that hold a geometry or a layer (nil after the finalization).
  GClips: TDictionary<TCWSFMXRoundedClip, Boolean>;
  GContextLostId: TMessageSubscriptionId;
  GWarmTarget: Pointer;
  GWarmWidth, GWarmHeight: Single;

procedure ReleaseClipLayers(const ATarget: ID2D1RenderTarget);
var
  Clip: TCWSFMXRoundedClip;
begin
  if ATarget = nil then
    Exit;
  // A new render target can get the address of this one.
  if GWarmTarget = Pointer(ATarget) then
    GWarmTarget := nil;
  if GClips = nil then
    Exit;
  for Clip in GClips.Keys do
    if Clip.FLayerTarget = ATarget then
    begin
      Clip.FLayer := nil;
      Clip.FLayerTarget := nil;
    end;
end;

/// <summary>The Direct3D device is lost: FMX makes a new device and a new
/// Direct2D factory. Layers and geometries of the old ones cannot be used with
/// them (D2DERR_WRONG_FACTORY) and would keep the lost device alive.</summary>
procedure ReleaseAllClipResources;
var
  Clip: TCWSFMXRoundedClip;
begin
  GWarmTarget := nil;
  if GClips = nil then
    Exit;
  for Clip in GClips.Keys do
  begin
    Clip.FLayer := nil;
    Clip.FLayerTarget := nil;
    Clip.FGeometry := nil;
  end;
  GClips.Clear;
end;

function TargetOffset(const AClass: TClass): Integer;
var
  Context: TRttiContext;
  RttiType: TRttiType;
  Field: TRttiField;
begin
  if GTargetOffsets = nil then
    GTargetOffsets := TDictionary<TClass, Integer>.Create;
  if GTargetOffsets.TryGetValue(AClass, Result) then
    Exit;
  Result := -1;
  if AClass.InheritsFrom(TCustomCanvasD2D) then
  begin
    Context := TRttiContext.Create;
    try
      RttiType := Context.GetType(AClass);
      if RttiType <> nil then
      begin
        Field := RttiType.GetField('FTarget');
        if (Field <> nil) and (Field.FieldType <> nil) and (Field.FieldType.TypeKind = tkInterface) then
          Result := Field.Offset;
      end;
    finally
      Context.Free;
    end;
  end;
  GTargetOffsets.Add(AClass, Result);
end;

function CanvasRenderTarget(const ACanvas: TCanvas): ID2D1RenderTarget;
var
  Offset: Integer;
  P: Pointer;
begin
  Result := nil;
  if ACanvas = nil then
    Exit;
  Offset := TargetOffset(ACanvas.ClassType);
  if Offset < 0 then
    Exit;
  P := PPointer(PByte(ACanvas) + Offset)^;
  if P <> nil then
    Result := ID2D1RenderTarget(P);
end;

procedure RegisterClip(const AClip: TCWSFMXRoundedClip);
begin
  if GClips <> nil then
    GClips.AddOrSetValue(AClip, True);
end;

function TCWSFMXRoundedClip.Geometry(const ARect: TRectF; const ARadii: TCWSFMXCornerRadii;
  const ABounds: TRectF): ID2D1Geometry;
var
  Path: ID2D1PathGeometry;
  Sink: ID2D1GeometrySink;
  L, T, R, B: Single;
  Data: TPathData;
  Open: Boolean;
  I: Integer;

  function Pt(const AIndex: Integer): TD2D1Point2F;
  begin
    Result := D2D1PointF(Data.Points[AIndex].Point.X, Data.Points[AIndex].Point.Y);
  end;

  procedure Arc(const AX, AY: Single; const ARadius: TPointF);
  begin
    if (ARadius.X > 0) and (ARadius.Y > 0) then
      Sink.AddArc(D2D1ArcSegment(D2D1PointF(AX, AY), D2D1SizeF(ARadius.X, ARadius.Y), 0,
        D2D1_SWEEP_DIRECTION_CLOCKWISE, D2D1_ARC_SIZE_SMALL))
    else
      Sink.AddLine(D2D1PointF(AX, AY));
  end;

begin
  if (FGeometry <> nil) and (FRect = ARect) and (FRadii.TopLeft = ARadii.TopLeft) and
    (FRadii.TopRight = ARadii.TopRight) and (FRadii.BottomRight = ARadii.BottomRight) and
    (FRadii.BottomLeft = ARadii.BottomLeft) and (FGeometrySmoothing = FSmoothing) and
    (FGeometryOutside = FOutside) and (not FOutside or (FBounds = ABounds)) then
    Exit(FGeometry);
  FGeometry := nil;
  RegisterClip(Self);
  if Failed(TCustomCanvasD2D.SharedFactory.CreatePathGeometry(Path)) or (Path = nil) then
    Exit(nil);
  if Failed(Path.Open(Sink)) or (Sink = nil) then
    Exit(nil);
  if (FSmoothing > 0) or FOutside then
  begin
    // Smooth corners or the inverted mask: the FMX path of the shape, copied
    // into the sink. Outside = the bounds with the shape as a hole.
    Data := TPathData.Create;
    try
      if FOutside then
      begin
        Data.AddRectangle(ABounds, 0, 0, []);
        Sink.SetFillMode(D2D1_FILL_MODE_ALTERNATE);
      end
      else
        Sink.SetFillMode(D2D1_FILL_MODE_WINDING);
      if FSmoothing > 0 then
        AddSmoothRoundRect(Data, ARect, ARadii, FSmoothing)
      else
        AddRoundRect(Data, ARect, ARadii);
      Open := False;
      I := 0;
      while I < Data.Count do
      begin
        case Data.Points[I].Kind of
          TPathPointKind.MoveTo:
            begin
              if Open then
                Sink.EndFigure(D2D1_FIGURE_END_OPEN);
              Sink.BeginFigure(Pt(I), D2D1_FIGURE_BEGIN_FILLED);
              Open := True;
            end;
          TPathPointKind.LineTo:
            Sink.AddLine(Pt(I));
          TPathPointKind.CurveTo:
            if I + 2 < Data.Count then
            begin
              Sink.AddBezier(D2D1BezierSegment(Pt(I), Pt(I + 1), Pt(I + 2)));
              Inc(I, 2);
            end;
          TPathPointKind.Close:
            if Open then
            begin
              Sink.EndFigure(D2D1_FIGURE_END_CLOSED);
              Open := False;
            end;
        end;
        Inc(I);
      end;
      if Open then
        Sink.EndFigure(D2D1_FIGURE_END_CLOSED);
    finally
      Data.Free;
    end;
    if Failed(Sink.Close) then
      Exit(nil);
    FGeometry := Path;
    FRect := ARect;
    FRadii := ARadii;
    FGeometrySmoothing := FSmoothing;
    FGeometryOutside := FOutside;
    FBounds := ABounds;
    Exit(FGeometry);
  end;
  L := ARect.Left;
  T := ARect.Top;
  R := ARect.Right;
  B := ARect.Bottom;
  Sink.SetFillMode(D2D1_FILL_MODE_WINDING);
  Sink.BeginFigure(D2D1PointF(L + ARadii.TopLeft.X, T), D2D1_FIGURE_BEGIN_FILLED);
  Sink.AddLine(D2D1PointF(R - ARadii.TopRight.X, T));
  Arc(R, T + ARadii.TopRight.Y, ARadii.TopRight);
  Sink.AddLine(D2D1PointF(R, B - ARadii.BottomRight.Y));
  Arc(R - ARadii.BottomRight.X, B, ARadii.BottomRight);
  Sink.AddLine(D2D1PointF(L + ARadii.BottomLeft.X, B));
  Arc(L, B - ARadii.BottomLeft.Y, ARadii.BottomLeft);
  Sink.AddLine(D2D1PointF(L, T + ARadii.TopLeft.Y));
  Arc(L + ARadii.TopLeft.X, T, ARadii.TopLeft);
  Sink.EndFigure(D2D1_FIGURE_END_CLOSED);
  if Failed(Sink.Close) then
    Exit(nil);
  FGeometry := Path;
  FRect := ARect;
  FRadii := ARadii;
  FGeometrySmoothing := 0;
  FGeometryOutside := False;
  Result := FGeometry;
end;

{$ENDIF}

destructor TCWSFMXRoundedClip.Destroy;
begin
  {$IFDEF MSWINDOWS}
  if GClips <> nil then
    GClips.Remove(Self);
  {$ENDIF}
  inherited;
end;

function TCWSFMXRoundedClip.Push(const ACanvas: TCanvas; const AMatrix: TMatrix; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii): Boolean;
begin
  Result := Push(ACanvas, AMatrix, ARect, ARadii, ARect);
end;

{$IFDEF MSWINDOWS}
procedure TCWSFMXRoundedClip.Pushed(const ATarget: ID2D1RenderTarget; const APaintLayer: ID2D1Layer;
  const AAxisAligned: Boolean);
var
  Outer: TOuterPush;
begin
  if FPushed then
  begin
    Outer.Target := FTarget;
    Outer.PaintLayer := FPaintLayer;
    Outer.AxisAligned := FAxisAligned;
    FOuter := FOuter + [Outer];
  end;
  FTarget := ATarget;
  FPaintLayer := APaintLayer;
  FAxisAligned := AAxisAligned;
  FPushed := True;
end;
{$ENDIF}

function TCWSFMXRoundedClip.PushRect(const ACanvas: TCanvas; const AMatrix: TMatrix; const ARect: TRectF): Boolean;
{$IFDEF MSWINDOWS}
var
  Target: ID2D1RenderTarget;
{$ENDIF}
begin
  Result := False;
  {$IFDEF MSWINDOWS}
  Target := CanvasRenderTarget(ACanvas);
  if Target = nil then
    Exit;
  ACanvas.SetMatrix(AMatrix);
  Target.PushAxisAlignedClip(D2D1RectF(ARect.Left, ARect.Top, ARect.Right, ARect.Bottom),
    D2D1_ANTIALIAS_MODE_ALIASED);
  Pushed(Target, nil, True);
  Result := True;
  {$ENDIF}
end;

function TCWSFMXRoundedClip.Push(const ACanvas: TCanvas; const AMatrix: TMatrix; const ARect: TRectF;
  const ARadii: TCWSFMXCornerRadii; const ABounds: TRectF): Boolean;
{$IFDEF MSWINDOWS}
var
  Target: ID2D1RenderTarget;
  Mask: ID2D1Geometry;
  Layer, PaintLayer: ID2D1Layer;
  Params: TD2D1LayerParameters;
  TargetSize, LayerSize: TD2D1SizeF;
{$ENDIF}
begin
  Result := False;
  {$IFDEF MSWINDOWS}
  if not CWSFMXRoundedClipEnabled then
    Exit;
  Target := CanvasRenderTarget(ACanvas);
  if Target = nil then
    Exit;
  Mask := Geometry(ARect, ARadii, ABounds);
  if Mask = nil then
    Exit;
  if GOffscreenPaint > 0 then
  begin
    { Into a bitmap: a layer without a size, so Direct2D allocates only what
      the content bounds need (a card, not a window-sized surface), for this
      push only. FLayer stays the layer of the window: taking it over would
      drop it and make the next window paint create it again. }
    if Failed(Target.CreateLayer(nil, Layer)) or (Layer = nil) then
      Exit;
    PaintLayer := Layer;
  end
  else
  begin
    // A layer is a device resource that keeps its surface: reused while the
    // render target stays the same (a new one every frame costs a new surface
    // as large as the content at every paint). It is made as large as the
    // render target: a layer made without a size grows its surface whenever
    // the content gets larger, and content that widens in every frame (the
    // first close of a NavigationView pane) paid for a new 4K surface in each
    // frame (+50 ms a frame).
    // While the window is resized FMX makes a new render target in every size
    // step, so the layer is new in every step too: a window-sized one cost a
    // 33 MB surface per clip and step at 4K. Then the layer gets no size and
    // Direct2D allocates only what the content bounds need; the first paint
    // after the resize makes the window-sized one again (LayerSize too small).
    Target.GetSize(TargetSize);
    if FLayer <> nil then
      FLayer.GetSize(LayerSize);
    if (FLayer <> nil) and (FLayerTarget = Target) and (InLiveResize or
      ((LayerSize.width >= TargetSize.width) and (LayerSize.height >= TargetSize.height))) then
      Layer := FLayer
    else
    begin
      FLayer := nil;
      FLayerTarget := nil;
      if InLiveResize then
      begin
        if Failed(Target.CreateLayer(nil, Layer)) or (Layer = nil) then
          Exit;
      end
      else if Failed(Target.CreateLayer(@TargetSize, Layer)) or (Layer = nil) then
        Exit;
      FLayer := Layer;
      FLayerTarget := Target;
      RegisterClip(Self);
    end;
  end;
  // The mask lies in the space of the world transform at the push.
  ACanvas.SetMatrix(AMatrix);
  Params.contentBounds := D2D1RectF(ABounds.Left, ABounds.Top, ABounds.Right, ABounds.Bottom);
  Params.geometricMask := Mask;
  Params.maskAntialiasMode := D2D1_ANTIALIAS_MODE_PER_PRIMITIVE;
  Params.maskTransform := TD2DMatrix3x2F.Identity;
  Params.opacity := 1;
  Params.opacityBrush := nil;
  Params.layerOptions := D2D1_LAYER_OPTIONS_NONE;
  Target.PushLayer(Params, Layer);
  Pushed(Target, PaintLayer, False);
  Result := True;
  {$ENDIF}
end;

procedure WarmLayers(const ACanvas: TCanvas; const ACount: Integer);
{$IFDEF MSWINDOWS}
var
  Target: ID2D1RenderTarget;
  Size: TD2D1SizeF;
  Layers: array of ID2D1Layer;
  Mask: ID2D1RectangleGeometry;
  Brush: ID2D1SolidColorBrush;
  Params: TD2D1LayerParameters;
  Saved: TD2D1Matrix3x2F;
  Color: TD2D1ColorF;
  I, Pushed: Integer;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  // Not during a live resize: every size step has a new render target, and
  // warming it cost ACount window-sized surfaces filled in every step. The
  // first paint after the resize warms the final render target. Nor into a
  // bitmap (BeginOffscreenPaint): its clips get small layers of their own.
  if not CWSFMXRoundedClipEnabled or (ACount <= 0) or InLiveResize or (GOffscreenPaint > 0) then
    Exit;
  Target := CanvasRenderTarget(ACanvas);
  if Target = nil then
    Exit;
  Target.GetSize(Size);
  if (Pointer(Target) = GWarmTarget) and (Size.width <= GWarmWidth) and (Size.height <= GWarmHeight) then
    Exit;
  if Pointer(Target) <> GWarmTarget then
  begin
    GWarmWidth := 0;
    GWarmHeight := 0;
  end;
  GWarmTarget := Pointer(Target);
  if Size.width > GWarmWidth then
    GWarmWidth := Size.width;
  if Size.height > GWarmHeight then
    GWarmHeight := Size.height;
  if Failed(TCustomCanvasD2D.SharedFactory.CreateRectangleGeometry(D2D1RectF(0, 0, Size.width, Size.height), Mask)) then
    Exit;
  Color.r := 0; Color.g := 0; Color.b := 0; Color.a := 0;
  if Failed(Target.CreateSolidColorBrush(Color, nil, Brush)) then
    Exit;
  Target.GetTransform(Saved);
  Target.SetTransform(TD2DMatrix3x2F.Identity);
  SetLength(Layers, ACount);
  Pushed := 0;
  try
    for I := 0 to ACount - 1 do
    begin
      if Failed(Target.CreateLayer(nil, Layers[I])) or (Layers[I] = nil) then
        Break;
      Params.contentBounds := D2D1RectF(0, 0, Size.width, Size.height);
      Params.geometricMask := Mask;
      Params.maskAntialiasMode := D2D1_ANTIALIAS_MODE_ALIASED;
      Params.maskTransform := TD2DMatrix3x2F.Identity;
      Params.opacity := 1;
      Params.opacityBrush := nil;
      Params.layerOptions := D2D1_LAYER_OPTIONS_NONE;
      Target.PushLayer(Params, Layers[I]);
      Inc(Pushed);
      // Something is drawn in every layer, so its surface is really made.
      Target.FillRectangle(D2D1RectF(0, 0, Size.width, Size.height), Brush);
    end;
  finally
    for I := 1 to Pushed do
      Target.PopLayer;
    Target.SetTransform(Saved);
  end;
  {$ENDIF}
end;

function InLiveResize: Boolean;
{$IFDEF MSWINDOWS}
var
  Info: TGUIThreadInfo;
{$ENDIF}
begin
  if CWSFMXLiveResizeCount > 0 then
    Exit(True);
  {$IFDEF MSWINDOWS}
  FillChar(Info, SizeOf(Info), 0);
  Info.cbSize := SizeOf(Info);
  Result := GetGUIThreadInfo(GetCurrentThreadId, Info) and (Info.flags and GUI_INMOVESIZE <> 0);
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function RoundedClipAvailable: Boolean;
begin
  {$IFDEF MSWINDOWS}
  Result := CWSFMXRoundedClipEnabled and (TCanvasManager.DefaultCanvas <> nil) and
    TCanvasManager.DefaultCanvas.InheritsFrom(TCustomCanvasD2D);
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function HasRadius(const ARadii: TCWSFMXCornerRadii): Boolean;
begin
  Result := (ARadii.TopLeft.X > 0) or (ARadii.TopRight.X > 0) or (ARadii.BottomRight.X > 0) or
    (ARadii.BottomLeft.X > 0);
end;

procedure TCWSFMXRoundedClip.BeginClip(const ACanvas: TCanvas; const AMatrix: TMatrix; const AClip,
  AShape: TRectF; const ARadii: TCWSFMXCornerRadii);
begin
  FCanvas := nil;
  FState := nil;
  if HasRadius(ARadii) and Push(ACanvas, AMatrix, AShape, ARadii, AClip) then
    Exit;
  if CWSFMXFastClipEnabled and PushRect(ACanvas, AMatrix, AClip) then
    Exit;
  FCanvas := ACanvas;
  FState := ACanvas.SaveState;
  ACanvas.SetMatrix(AMatrix);
  ACanvas.IntersectClipRect(AClip);
end;

procedure TCWSFMXRoundedClip.EndClip;
begin
  if FState <> nil then
  begin
    FCanvas.RestoreState(FState);
    FState := nil;
    FCanvas := nil;
  end
  else
    Pop;
end;

procedure TCWSFMXRoundedClip.Pop;
begin
  {$IFDEF MSWINDOWS}
  if FPushed and (FTarget <> nil) then
    if FAxisAligned then
      FTarget.PopAxisAlignedClip
    else
      FTarget.PopLayer;
  FTarget := nil;
  FPaintLayer := nil;
  if Length(FOuter) > 0 then
  begin
    // Back to the push this one was nested in.
    FTarget := FOuter[High(FOuter)].Target;
    FPaintLayer := FOuter[High(FOuter)].PaintLayer;
    FAxisAligned := FOuter[High(FOuter)].AxisAligned;
    SetLength(FOuter, High(FOuter));
    Exit;
  end;
  {$ENDIF}
  FPushed := False;
end;

{$IFDEF MSWINDOWS}
initialization
  GClips := TDictionary<TCWSFMXRoundedClip, Boolean>.Create;
  GContextLostId := TMessageManager.DefaultManager.SubscribeToMessage(TContextLostMessage,
    procedure(const Sender: TObject; const M: TMessage)
    begin
      ReleaseAllClipResources;
    end);

finalization
  TMessageManager.DefaultManager.Unsubscribe(TContextLostMessage, GContextLostId);
  // Clips of forms that FMX frees later only see nil.
  FreeAndNil(GClips);
  FreeAndNil(GTargetOffsets);
{$ENDIF}

end.
