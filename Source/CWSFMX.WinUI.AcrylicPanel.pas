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

unit CWSFMX.WinUI.AcrylicPanel;

{ TCWSFMXAcrylicPanel - a TCWSFMXPanel with an in-app acrylic background: the
  control behind it (BackdropSource) shows through blurred and tinted, the
  children of the panel stay sharp. (A TBlurEffect blurs a control together
  with its children, so it cannot do this.)

  How it works: when a panel is painted and its picture is out of date, the
  part of the source behind the panels is painted into a bitmap, scaled down
  on the GPU, blurred and tinted (the luminosity blend of acrylic, fitted to
  the tiles of the WinUI Gallery home page). This happens inside that same
  paint, so the blur always belongs to the frame it is shown in, also in every
  step of a window resize; only the part behind the panels is computed, so the
  size of the source hardly matters. Panels with the same source and
  BlurRadius share one picture. A panel that moves out of the known part
  (scrolling) gets a picture of the whole source, once.

  A new size of the source, scale of the scene or theme, and a lost graphics
  device are noticed. FMX does not tell when the content of a control changes:
  call InvalidateBackdrop then.

  - Acrylic panels are left out of the snapshot, so the source may be an
    ancestor of the panel (its other children are blurred too).
  - Where the source is transparent (Mica, the form) and outside of it there
    is only the tint; the desktop cannot be blurred.
  - Without the Direct2D canvas, or when no snapshot is possible (an ancestor
    of the source that scales or rotates), the panel is painted with the solid
    fallback color of WinUI. }

interface

uses
  System.Classes, System.Types, FMX.Types, FMX.Controls,
  CWSFMX.WinUI.Graphics, CWSFMX.WinUI.RoundedClip, CWSFMX.WinUI.Panel;

type
  /// <summary>Panel with a blurred, tinted view of BackdropSource as its
  /// background. Surface is wsfNone by default; Surface and FillColor are
  /// painted over the acrylic.</summary>
  [ComponentPlatformsAttribute(pidAllPlatforms)]
  TCWSFMXAcrylicPanel = class(TCWSFMXPanel)
  public const
    DefaultBlurRadius = 30;
    MaxBlurRadius = 250;
  private
    FBackdropSource: TControl;
    FBlurRadius: Single;
    FBackdrop: TObject;             // TAcrylicBackdrop, shared
    FAcrylicClip: TCWSFMXRoundedClip;
    procedure SetBackdropSource(const Value: TControl);
    procedure SetBlurRadius(const Value: Single);
    function IsBlurRadiusStored: Boolean;
    procedure DetachBackdrop;
    procedure AttachBackdrop;
  protected
    procedure Paint; override;
    procedure PaintChildren; override;
    procedure PaintBackground(const ARect: TRectF); override;
    procedure PaletteChanged; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Makes the blurred picture again (for every panel that shares
    /// it). Call it when the content of BackdropSource has changed.</summary>
    procedure InvalidateBackdrop;
  published
    /// <summary>The control that shows through blurred: usually a TImage or
    /// TRectangle behind the panel. nil = the solid acrylic fallback color.</summary>
    property BackdropSource: TControl read FBackdropSource write SetBackdropSource;
    /// <summary>Blur in dp, as in CSS (Gaussian, sigma = radius / 2); 0..250,
    /// default 30.</summary>
    property BlurRadius: Single read FBlurRadius write SetBlurRadius stored IsBlurRadiusStored nodefault;
    property Surface default wsfNone;
  end;

implementation

uses
  System.SysUtils, System.UITypes, System.Math, System.Messaging, System.Generics.Collections,
  FMX.Graphics, CWSFMX.WinUI.Theme;

type
  /// <summary>The blurred picture of one source, shared by its panels.</summary>
  TAcrylicBackdrop = class
  private const
    MaxPixels = 600000;   // of the blurred picture, when the blur allows it
  private type
    TCell = array[0..3] of Single;
    TCells = TArray<TCell>;
  private
    FSource: TControl;
    FBlurRadius: Single;
    FClients: TList<TCWSFMXAcrylicPanel>;
    FBitmap: TBitmap;               // nil = no picture
    FArea: TRectF;                  // of FBitmap, in the source (may reach beyond it)
    FKnown: TRectF;                 // part of the source the picture is right for
    FDirty: Boolean;
    FFailed: Boolean;
    FBuiltSize: TPointF;
    FBuiltScale: Single;
    FDeviceRestoredId: TMessageSubscriptionId;
    procedure DeviceRestored(const Sender: TObject; const M: TMessage);
    function SceneScale: Single;
    function ClientArea(const AClient: TCWSFMXAcrylicPanel): TRectF;
    procedure Build(const AArea: TRectF);
    class procedure RepeatEdge(var ACells: TCells; const AWidth, AHeight, AFullWidth, AFullHeight: Integer); static;
    class procedure Blur(var ACells: TCells; const AWidth, AHeight: Integer; const ASigma: Single); static;
    class function Halve(const ABitmap: TBitmap): TBitmap; static;
    class procedure BlurAndTint(const ABitmap: TBitmap; const AFullWidth, AFullHeight: Integer;
      const ASigma: Single; const APalette: TCWSFMXPalette); static;
  public
    constructor Create(const ASource: TControl; const ABlurRadius: Single);
    destructor Destroy; override;
    procedure Invalidate;
    /// <summary>The picture for the paint of AClient, made now when it is out
    /// of date. nil = none.</summary>
    function Picture(const AClient: TCWSFMXAcrylicPanel): TBitmap;
  end;

var
  GBackdrops: TObjectList<TAcrylicBackdrop>;
  // Above 0: a source is being painted into its snapshot.
  GCapturing: Integer;

{ TAcrylicBackdrop }

constructor TAcrylicBackdrop.Create(const ASource: TControl; const ABlurRadius: Single);
begin
  inherited Create;
  FSource := ASource;
  FBlurRadius := ABlurRadius;
  FDirty := True;
  FClients := TList<TCWSFMXAcrylicPanel>.Create;
  FDeviceRestoredId := TMessageManager.DefaultManager.SubscribeToMessage(TCWSFMXDeviceRestoredMessage,
    DeviceRestored);
end;

destructor TAcrylicBackdrop.Destroy;
begin
  TMessageManager.DefaultManager.Unsubscribe(TCWSFMXDeviceRestoredMessage, FDeviceRestoredId);
  FBitmap.Free;
  FClients.Free;
  inherited;
end;

procedure TAcrylicBackdrop.DeviceRestored(const Sender: TObject; const M: TMessage);
begin
  Invalidate;
end;

procedure TAcrylicBackdrop.Invalidate;
var
  Client: TCWSFMXAcrylicPanel;
begin
  // Only marked: the next paint of a panel does the work, so panels on hidden
  // pages cost nothing.
  FDirty := True;
  for Client in FClients do
    Client.Repaint;
end;

function TAcrylicBackdrop.SceneScale: Single;
begin
  Result := 1;
  if FSource.Scene <> nil then
    Result := FSource.Scene.GetSceneScale;
  if Result <= 0 then
    Result := 1;
end;

function TAcrylicBackdrop.ClientArea(const AClient: TCWSFMXAcrylicPanel): TRectF;
begin
  Result := TRectF.Create(FSource.AbsoluteToLocal(AClient.LocalToAbsolute(TPointF.Zero)),
    FSource.AbsoluteToLocal(AClient.LocalToAbsolute(TPointF.Create(AClient.Width, AClient.Height))), True);
  // ShapeRect of the panel may be rounded outwards to a device pixel.
  Result.Inflate(1, 1);
  Result := TRectF.Intersect(Result, FSource.LocalRect);
end;

function TAcrylicBackdrop.Picture(const AClient: TCWSFMXAcrylicPanel): TBitmap;
const
  Tolerance = 0.01;
var
  Size: TPointF;
  Area, Other, Known: TRectF;
  Client: TCWSFMXAcrylicPanel;
begin
  Area := ClientArea(AClient);
  if Area.IsEmpty then
    Exit(nil);
  Size := TPointF.Create(FSource.Width, FSource.Height);
  if FDirty or (Size <> FBuiltSize) or not SameValue(SceneScale, FBuiltScale, 1E-4) then
  begin
    // Only what the panels show: cheap enough for every step of a resize.
    for Client in FClients do
      if (Client <> AClient) and (Client.Scene = AClient.Scene) and Client.ParentedVisible then
      begin
        Other := ClientArea(Client);
        if not Other.IsEmpty then
          Area := TRectF.Union(Area, Other);
      end;
    Build(Area);
  end
  else if not FFailed then
  begin
    Known := FKnown;
    Known.Inflate(Tolerance, Tolerance);
    // A panel moves over the source: from now on all of it is known.
    if not Known.Contains(Area) then
      Build(FSource.LocalRect);
  end;
  Result := FBitmap;
end;

procedure TAcrylicBackdrop.Build(const AArea: TRectF);
var
  Shot, Half: TBitmap;
  Sigma, Width, Height: Single;
  Cell, Levels, Margin, I: Integer;
  Region: TRect;
begin
  // Cleared first: a source that cannot be painted is not tried in a loop.
  FDirty := False;
  FFailed := True;
  FBuiltSize := TPointF.Create(FSource.Width, FSource.Height);
  FBuiltScale := SceneScale;
  FKnown := AArea;
  FreeAndNil(FBitmap);
  if not RoundedClipAvailable then
    Exit;

  // What the blur removes anyway need not be read back and computed: one cell
  // of the picture is 2 ^ Levels device pixels.
  Width := FSource.Width * FBuiltScale;
  Height := FSource.Height * FBuiltScale;
  Sigma := FBlurRadius / 2 * FBuiltScale;
  Margin := Ceil(3 * Sigma);
  Cell := 1;
  Levels := 0;
  while (Sigma >= 3) or ((Sigma >= 1) and ((Width / Cell) * (Height / Cell) > MaxPixels)) do
  begin
    Cell := Cell * 2;
    Inc(Levels);
    Sigma := Sigma / 2;
  end;
  // Whole cells, counted from the corner of the source: every part of the
  // source gives the same picture.
  Region.Left := Max(0, Floor(AArea.Left * FBuiltScale) - Margin) div Cell * Cell;
  Region.Top := Max(0, Floor(AArea.Top * FBuiltScale) - Margin) div Cell * Cell;
  Region.Right := (Min(Ceil(Width), Ceil(AArea.Right * FBuiltScale) + Margin) + Cell - 1) div Cell * Cell;
  Region.Bottom := (Min(Ceil(Height), Ceil(AArea.Bottom * FBuiltScale) + Margin) + Cell - 1) div Cell * Cell;
  FArea := TRectF.Create(Region.Left / FBuiltScale, Region.Top / FBuiltScale, Region.Right / FBuiltScale,
    Region.Bottom / FBuiltScale);

  Shot := nil;
  try
    try
      Inc(GCapturing);
      try
        Shot := CWSFMXSnapshotControl(FSource, Region);
      finally
        Dec(GCapturing);
      end;
      if Shot = nil then
        Exit;
      for I := 1 to Levels do
      begin
        Half := Halve(Shot);
        Shot.Free;
        Shot := Half;
      end;
      BlurAndTint(Shot, Floor(Width / Cell + 0.001) - Region.Left div Cell,
        Floor(Height / Cell + 0.001) - Region.Top div Cell, Sigma, FindPalette(FSource));
      FBitmap := Shot;
      Shot := nil;
      FFailed := False;
    except
      // The window is being painted: an exception (the graphics device was
      // lost) would leave its canvas unbalanced. The panel gets the fallback
      // color; the restored device asks for a new picture.
      on Exception do
        FFailed := True;
    end;
  finally
    Shot.Free;
  end;
end;

class function TAcrylicBackdrop.Halve(const ABitmap: TBitmap): TBitmap;
begin
  // Linear sampling at half the size averages 2 x 2 pixels (both sizes are even).
  Result := TBitmap.Create(ABitmap.Width div 2, ABitmap.Height div 2);
  try
    if Result.Canvas.BeginScene then
    try
      Result.Canvas.Clear(TAlphaColors.Null);
      Result.Canvas.DrawBitmap(ABitmap, TRectF.Create(0, 0, ABitmap.Width, ABitmap.Height),
        TRectF.Create(0, 0, Result.Width, Result.Height), 1);
    finally
      Result.Canvas.EndScene;
    end;
  except
    Result.Free;
    raise;
  end;
end;

class procedure TAcrylicBackdrop.RepeatEdge(var ACells: TCells; const AWidth, AHeight, AFullWidth,
  AFullHeight: Integer);
var
  X, Y: Integer;
begin
  // Cells that lie only partly in the source are mixed with nothing: they get
  // the color of the last whole cell.
  if (AFullWidth > 0) and (AFullWidth < AWidth) then
    for Y := 0 to AHeight - 1 do
      for X := AFullWidth to AWidth - 1 do
        ACells[Y * AWidth + X] := ACells[Y * AWidth + AFullWidth - 1];
  if (AFullHeight > 0) and (AFullHeight < AHeight) then
    for Y := AFullHeight to AHeight - 1 do
      for X := 0 to AWidth - 1 do
        ACells[Y * AWidth + X] := ACells[(AFullHeight - 1) * AWidth + X];
end;

class procedure TAcrylicBackdrop.Blur(var ACells: TCells; const AWidth, AHeight: Integer; const ASigma: Single);
type
  PCell = ^TCell;
var
  Kernel: TArray<Single>;
  Target: TCells;
  Reach, I: Integer;
  Total: Single;

  // One pass along the lines of ASource; the result is transposed, so the
  // second pass (along the columns) reads memory in order too.
  procedure Pass(const ASource, ATarget: TCells; const ALength, ACount: Integer);
  var
    Line: TCells;
    X, Y, N: Integer;
    K, S0, S1, S2, S3: Single;
    P, Q: PCell;
  begin
    // The line with its edge pixels repeated on both sides.
    SetLength(Line, ALength + 2 * Reach);
    for Y := 0 to ACount - 1 do
    begin
      Move(ASource[Y * ALength], Line[Reach], ALength * SizeOf(TCell));
      for N := 0 to Reach - 1 do
      begin
        Line[N] := Line[Reach];
        Line[Reach + ALength + N] := Line[Reach + ALength - 1];
      end;
      Q := @ATarget[Y];
      for X := 0 to ALength - 1 do
      begin
        P := @Line[X];
        S0 := 0;
        S1 := 0;
        S2 := 0;
        S3 := 0;
        for N := 0 to 2 * Reach do
        begin
          K := Kernel[N];
          S0 := S0 + P^[0] * K;
          S1 := S1 + P^[1] * K;
          S2 := S2 + P^[2] * K;
          S3 := S3 + P^[3] * K;
          Inc(P);
        end;
        Q^[0] := S0;
        Q^[1] := S1;
        Q^[2] := S2;
        Q^[3] := S3;
        Inc(Q, ACount);
      end;
    end;
  end;

begin
  Reach := Ceil(3 * ASigma);
  if Reach < 1 then
    Exit;
  SetLength(Kernel, 2 * Reach + 1);
  Total := 0;
  for I := -Reach to Reach do
  begin
    Kernel[I + Reach] := Exp(-Sqr(I) / (2 * Sqr(ASigma)));
    Total := Total + Kernel[I + Reach];
  end;
  for I := 0 to High(Kernel) do
    Kernel[I] := Kernel[I] / Total;
  SetLength(Target, Length(ACells));
  Pass(ACells, Target, AWidth, AHeight);
  Pass(Target, ACells, AHeight, AWidth);
end;

class procedure TAcrylicBackdrop.BlurAndTint(const ABitmap: TBitmap; const AFullWidth, AFullHeight: Integer;
  const ASigma: Single; const APalette: TCWSFMXPalette);
const
  // Fitted to the tiles of Gallery (AcrylicBackgroundFillColorDefault).
  TintLuminosity: array[Boolean] of Single = (248, 48);
  LuminosityOpacity: array[Boolean] of Single = (0.85, 0.96);
  Saturation: array[Boolean] of Single = (0.4, 0.6);
var
  Data: TBitmapData;
  Cells: TCells;
  Cell, Base: TCell;
  W, H, X, Y, C, Red, Blue: Integer;
  Cover, Gray, Light: Single;
  P: PByte;
  Dark: Boolean;
begin
  W := ABitmap.Width;
  H := ABitmap.Height;
  if not ABitmap.Map(TMapAccess.ReadWrite, Data) then
    Exit;
  try
    SetLength(Cells, W * H);
    for Y := 0 to H - 1 do
    begin
      P := Data.GetScanline(Y);
      for X := 0 to W - 1 do
        for C := 0 to 3 do
        begin
          Cells[Y * W + X][C] := P^;
          Inc(P);
        end;
    end;
    RepeatEdge(Cells, W, H, AFullWidth, AFullHeight);
    Blur(Cells, W, H, ASigma);

    if Data.PixelFormat = TPixelFormat.RGBA then
      Red := 0
    else
      Red := 2;
    Blue := 2 - Red;
    Base[Red] := TAlphaColorRec(APalette.SolidBackgroundFillBase).R;
    Base[1] := TAlphaColorRec(APalette.SolidBackgroundFillBase).G;
    Base[Blue] := TAlphaColorRec(APalette.SolidBackgroundFillBase).B;
    Base[3] := 255;
    Dark := APalette.IsDark;
    for Y := 0 to H - 1 do
    begin
      P := Data.GetScanline(Y);
      for X := 0 to W - 1 do
      begin
        // Premultiplied: the page color fills what is transparent.
        Cell := Cells[Y * W + X];
        Cover := Cell[3] / 255;
        for C := 0 to 3 do
          Cell[C] := Cell[C] + Base[C] * (1 - Cover);
        // The luminosity blend of acrylic: the hue of what lies behind, in the
        // brightness of the tint.
        Gray := Cell[Red] * 0.3 + Cell[1] * 0.59 + Cell[Blue] * 0.11;
        Light := Gray + (TintLuminosity[Dark] - Gray) * LuminosityOpacity[Dark];
        for C := 0 to 2 do
          Cell[C] := Light + (Cell[C] - Gray) * Saturation[Dark];
        for C := 0 to 3 do
        begin
          P^ := EnsureRange(Round(Cell[C]), 0, 255);
          Inc(P);
        end;
      end;
    end;
  finally
    ABitmap.Unmap(Data);
  end;
end;

{ TCWSFMXAcrylicPanel }

constructor TCWSFMXAcrylicPanel.Create(AOwner: TComponent);
begin
  inherited;
  FBlurRadius := DefaultBlurRadius;
  Surface := wsfNone;
end;

destructor TCWSFMXAcrylicPanel.Destroy;
begin
  DetachBackdrop;
  FAcrylicClip.Free;
  inherited;
end;

procedure TCWSFMXAcrylicPanel.DetachBackdrop;
var
  Backdrop: TAcrylicBackdrop;
begin
  if FBackdrop = nil then
    Exit;
  Backdrop := TAcrylicBackdrop(FBackdrop);
  FBackdrop := nil;
  Backdrop.FClients.Remove(Self);
  if Backdrop.FClients.Count = 0 then
    GBackdrops.Remove(Backdrop);
end;

procedure TCWSFMXAcrylicPanel.AttachBackdrop;
var
  Item, Backdrop: TAcrylicBackdrop;
begin
  if FBackdropSource = nil then
    Exit;
  Backdrop := nil;
  for Item in GBackdrops do
    if (Item.FSource = FBackdropSource) and SameValue(Item.FBlurRadius, FBlurRadius) then
      Backdrop := Item;
  if Backdrop = nil then
  begin
    Backdrop := TAcrylicBackdrop.Create(FBackdropSource, FBlurRadius);
    GBackdrops.Add(Backdrop);
  end;
  Backdrop.FClients.Add(Self);
  FBackdrop := Backdrop;
end;

procedure TCWSFMXAcrylicPanel.SetBackdropSource(const Value: TControl);
begin
  if (FBackdropSource = Value) or (Value = Self) then
    Exit;
  DetachBackdrop;
  if FBackdropSource <> nil then
    FBackdropSource.RemoveFreeNotification(Self);
  FBackdropSource := Value;
  if FBackdropSource <> nil then
    FBackdropSource.FreeNotification(Self);
  AttachBackdrop;
  Repaint;
end;

procedure TCWSFMXAcrylicPanel.SetBlurRadius(const Value: Single);
var
  V: Single;
  Backdrop: TAcrylicBackdrop;
begin
  V := EnsureRange(Value, 0, MaxBlurRadius);
  if SameValue(FBlurRadius, V) then
    Exit;
  FBlurRadius := V;
  Backdrop := TAcrylicBackdrop(FBackdrop);
  if (Backdrop <> nil) and (Backdrop.FClients.Count = 1) then
  begin
    // Not shared.
    Backdrop.FBlurRadius := V;
    Backdrop.Invalidate;
  end
  else
  begin
    DetachBackdrop;
    AttachBackdrop;
    Repaint;
  end;
end;

function TCWSFMXAcrylicPanel.IsBlurRadiusStored: Boolean;
begin
  Result := not SameValue(FBlurRadius, DefaultBlurRadius);
end;

procedure TCWSFMXAcrylicPanel.InvalidateBackdrop;
begin
  if FBackdrop <> nil then
    TAcrylicBackdrop(FBackdrop).Invalidate;
end;

procedure TCWSFMXAcrylicPanel.PaletteChanged;
begin
  inherited;
  InvalidateBackdrop;
end;

procedure TCWSFMXAcrylicPanel.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FBackdropSource) then
  begin
    DetachBackdrop;
    FBackdropSource := nil;
    if not (csDestroying in ComponentState) then
      Repaint;
  end;
end;

procedure TCWSFMXAcrylicPanel.Paint;
begin
  // A panel must not show up in the picture of what lies behind it.
  if GCapturing = 0 then
    inherited;
end;

procedure TCWSFMXAcrylicPanel.PaintChildren;
begin
  if GCapturing = 0 then
    inherited;
end;

procedure TCWSFMXAcrylicPanel.PaintBackground(const ARect: TRectF);
var
  Backdrop: TAcrylicBackdrop;
  Bitmap: TBitmap;
  Part, Source: TRectF;
  Fallback: TAlphaColor;

  // A part of the source in the coordinates of the panel.
  function ToPanel(const ASourceRect: TRectF): TRectF;
  begin
    Result := TRectF.Create(AbsoluteToLocal(FBackdropSource.LocalToAbsolute(ASourceRect.TopLeft)),
      AbsoluteToLocal(FBackdropSource.LocalToAbsolute(ASourceRect.BottomRight)));
  end;

begin
  Backdrop := TAcrylicBackdrop(FBackdrop);
  Bitmap := nil;
  if Backdrop <> nil then
  begin
    Bitmap := Backdrop.Picture(Self);
    // The source may have been painted into another canvas meanwhile.
    Canvas.SetMatrix(AbsoluteMatrix);
  end;
  Fallback := Palette.AcrylicBackgroundFillDefaultFallback;
  if Bitmap <> nil then
  begin
    if FAcrylicClip = nil then
      FAcrylicClip := TCWSFMXRoundedClip.Create;
    FAcrylicClip.Smoothing := CornerSmoothing;
    if FAcrylicClip.Push(Canvas, AbsoluteMatrix, ARect, Radii.Fit(ARect.Size)) then
    try
      if not ToPanel(FBackdropSource.LocalRect).Contains(ARect) then
      begin
        // Partly outside of the source.
        Canvas.Fill.Kind := TBrushKind.Solid;
        Canvas.Fill.Color := Fallback;
        Canvas.FillRect(ARect, 0, 0, AllCorners, AbsoluteOpacity);
      end;
      // The whole picture at its place in the source; the clip cuts it.
      Part := TRectF.Intersect(Backdrop.FArea, FBackdropSource.LocalRect);
      Source := TRectF.Create(0, 0, Part.Width / Backdrop.FArea.Width * Bitmap.Width,
        Part.Height / Backdrop.FArea.Height * Bitmap.Height);
      Canvas.DrawBitmap(Bitmap, Source, ToPanel(Part), AbsoluteOpacity);
      Exit;
    finally
      FAcrylicClip.Pop;
    end;
  end;
  DrawRoundRectBorder(Canvas, ARect, Radii, TRectF.Empty, Fallback, TAlphaColors.Null, AbsoluteOpacity,
    CornerSmoothing);
end;

initialization
  GBackdrops := TObjectList<TAcrylicBackdrop>.Create;

finalization
  FreeAndNil(GBackdrops);

end.
