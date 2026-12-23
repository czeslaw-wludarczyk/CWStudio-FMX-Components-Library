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

  How it works: a snapshot of the source is made outside of the window paint,
  scaled down on the GPU, blurred and tinted (the luminosity blend of acrylic,
  fitted to the tiles of the WinUI Gallery home page) and kept. The panel only
  draws the part of that picture that lies behind it, clipped to its corners,
  so moving or scrolling the panel costs no new blur. Panels with the same
  source and BlurRadius share one picture.

  The picture is made again when the size of the source, the scale of the
  scene or the theme changes, and after a lost graphics device. FMX does not
  tell when the content of a control changes: call InvalidateBackdrop then.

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
    BuildDelay = 1;       // ms: right after the current paint
    ResizeDelay = 150;    // ms: the old picture is stretched during a resize
    MaxPixels = 600000;   // of the blurred picture, when the blur allows it
  private type
    TCell = array[0..3] of Single;
    TCells = TArray<TCell>;
  private
    FSource: TControl;
    FBlurRadius: Single;
    FClients: TList<TCWSFMXAcrylicPanel>;
    FBitmap: TBitmap;               // nil = no picture
    FTimer: TTimer;
    FDirty: Boolean;
    FBuiltSize, FSeenSize: TPointF;
    FBuiltScale: Single;
    FDeviceRestoredId: TMessageSubscriptionId;
    procedure DeviceRestored(const Sender: TObject; const M: TMessage);
    procedure TimerTick(Sender: TObject);
    procedure Start(const ADelay: Cardinal);
    function SceneScale: Single;
    procedure Build;
    class procedure Blur(var ACells: TCells; const AWidth, AHeight: Integer; const ASigma: Single); static;
    class function Halve(const ABitmap: TBitmap): TBitmap; static;
    class procedure BlurAndTint(const ABitmap: TBitmap; const ASigma: Single;
      const APalette: TCWSFMXPalette); static;
  public
    constructor Create(const ASource: TControl; const ABlurRadius: Single);
    destructor Destroy; override;
    procedure Invalidate;
    /// <summary>The current picture; plans a new one when it is out of date.</summary>
    function Picture: TBitmap;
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
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.OnTimer := TimerTick;
  FDeviceRestoredId := TMessageManager.DefaultManager.SubscribeToMessage(TCWSFMXDeviceRestoredMessage,
    DeviceRestored);
end;

destructor TAcrylicBackdrop.Destroy;
begin
  TMessageManager.DefaultManager.Unsubscribe(TCWSFMXDeviceRestoredMessage, FDeviceRestoredId);
  FTimer.Free;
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
  // Only marked: the next paint of a panel plans the work, so panels on
  // hidden pages cost nothing.
  FDirty := True;
  for Client in FClients do
    Client.Repaint;
end;

procedure TAcrylicBackdrop.Start(const ADelay: Cardinal);
begin
  FTimer.Enabled := False;
  FTimer.Interval := ADelay;
  FTimer.Enabled := True;
end;

function TAcrylicBackdrop.SceneScale: Single;
begin
  Result := 1;
  if FSource.Scene <> nil then
    Result := FSource.Scene.GetSceneScale;
  if Result <= 0 then
    Result := 1;
end;

function TAcrylicBackdrop.Picture: TBitmap;
var
  Size: TPointF;
begin
  Size := TPointF.Create(FSource.Width, FSource.Height);
  if FDirty then
  begin
    if not FTimer.Enabled or (FTimer.Interval <> BuildDelay) then
      Start(BuildDelay);
  end
  else if (Size <> FBuiltSize) or not SameValue(SceneScale, FBuiltScale, 1E-4) then
  begin
    // Wait until the size stays the same for a moment.
    if not FTimer.Enabled or (Size <> FSeenSize) then
      Start(ResizeDelay);
  end;
  FSeenSize := Size;
  Result := FBitmap;
end;

procedure TAcrylicBackdrop.TimerTick(Sender: TObject);
var
  Client: TCWSFMXAcrylicPanel;
begin
  FTimer.Enabled := False;
  if (FBitmap <> nil) and InLiveResize then
  begin
    // The window is being dragged: a new picture in every step would make each
    // step slower. The old one is stretched until the mouse button is released.
    Start(ResizeDelay);
    Exit;
  end;
  // Cleared first: a source that cannot be painted is not tried in a loop.
  FDirty := False;
  FBuiltSize := TPointF.Create(FSource.Width, FSource.Height);
  FBuiltScale := SceneScale;
  Build;
  for Client in FClients do
    Client.Repaint;
end;

procedure TAcrylicBackdrop.Build;
var
  Shot, Half: TBitmap;
  Sigma: Single;
begin
  Inc(GCapturing);
  try
    Shot := CWSFMXSnapshotControl(FSource);
  finally
    Dec(GCapturing);
  end;
  try
    if Shot <> nil then
    begin
      Sigma := FBlurRadius / 2 * FBuiltScale;
      // What the blur removes anyway need not be read back and computed.
      while (Shot.Width > 1) and (Shot.Height > 1) and
        ((Sigma >= 3) or ((Sigma >= 1) and (Int64(Shot.Width) * Shot.Height > MaxPixels))) do
      begin
        Half := Halve(Shot);
        Shot.Free;
        Shot := Half;
        Sigma := Sigma / 2;
      end;
      BlurAndTint(Shot, Sigma, FindPalette(FSource));
    end;
    FreeAndNil(FBitmap);
    FBitmap := Shot;
    Shot := nil;
  finally
    Shot.Free;
  end;
end;

class function TAcrylicBackdrop.Halve(const ABitmap: TBitmap): TBitmap;
begin
  // Linear sampling at half the size averages 2 x 2 pixels.
  Result := TBitmap.Create((ABitmap.Width + 1) div 2, (ABitmap.Height + 1) div 2);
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

class procedure TAcrylicBackdrop.BlurAndTint(const ABitmap: TBitmap; const ASigma: Single;
  const APalette: TCWSFMXPalette);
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
    // Not shared: the old picture stays until the new one is there.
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
  Bitmap: TBitmap;
  Area: TRectF;
  Fallback: TAlphaColor;
begin
  Bitmap := nil;
  if FBackdrop <> nil then
    Bitmap := TAcrylicBackdrop(FBackdrop).Picture;
  Fallback := Palette.AcrylicBackgroundFillDefaultFallback;
  if Bitmap <> nil then
  begin
    if FAcrylicClip = nil then
      FAcrylicClip := TCWSFMXRoundedClip.Create;
    FAcrylicClip.Smoothing := CornerSmoothing;
    if FAcrylicClip.Push(Canvas, AbsoluteMatrix, ARect, Radii.Fit(ARect.Size)) then
    try
      // The whole picture at the place of the source; the clip cuts it.
      Area := TRectF.Create(AbsoluteToLocal(FBackdropSource.LocalToAbsolute(TPointF.Zero)),
        AbsoluteToLocal(FBackdropSource.LocalToAbsolute(TPointF.Create(FBackdropSource.Width,
        FBackdropSource.Height))));
      if not Area.Contains(ARect) then
      begin
        // Partly outside of the source.
        Canvas.Fill.Kind := TBrushKind.Solid;
        Canvas.Fill.Color := Fallback;
        Canvas.FillRect(ARect, 0, 0, AllCorners, AbsoluteOpacity);
      end;
      Canvas.DrawBitmap(Bitmap, TRectF.Create(0, 0, Bitmap.Width, Bitmap.Height), Area, AbsoluteOpacity);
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
