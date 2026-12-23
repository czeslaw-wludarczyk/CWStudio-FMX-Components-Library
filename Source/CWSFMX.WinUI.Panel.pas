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

unit CWSFMX.WinUI.Panel;

{ WinUI 3 panel: a container with the look of a WinUI card (a Border with
  CardBackgroundFillColorDefault, a 1 px CardStrokeColorDefault border and
  OverlayCornerRadius 8), or of a layer (LayerFillColorDefault).

  The corners can be smooth (CornerSmoothing, the continuous-curvature
  "squircle" corner of Figma and iOS): 0 gives the circular WinUI corner,
  0.6 the iOS one. The children are clipped to the same shape (ClipChildren,
  a Direct2D layer from CWSFMX.WinUI.RoundedClip, no Skia). An optional
  Gaussian shadow (Shadow) uses the WinUI elevation presets.

  Theme colors come from the palette of the form (ICWSFMXPaletteSource);
  FillColor and BorderColor override them. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics, CWSFMX.WinUI.RoundedClip;

type
  /// <summary>Shadow under the panel: none, the WinUI flyout shadow or the
  /// (deeper) dialog shadow.</summary>
  TCWSFMXPanelShadow = (wpsNone, wpsFlyout, wpsDialog);

  /// <summary>WinUI 3 card / layer container with (smooth) rounded corners.</summary>
  [ComponentPlatformsAttribute(pidAllPlatforms)]
  TCWSFMXPanel = class(TControl, ICWSFMXPaletteClient, ICWSFMXXYFocusArea)
  public const
    /// <summary>WinUI OverlayCornerRadius (cards, panels, dialogs).</summary>
    DefaultCornerRadius = 8;
    DefaultCornerSmoothing = 0.6;
  private
    FPalette: TCWSFMXPalette;
    FPaletteValid: Boolean;
    FSurface: TCWSFMXSurface;
    FFillColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FCornerRadius: TCWSFMXCornerRadius;
    FBorderThickness: TCWSFMXThickness;
    FCornerSmoothing: Single;
    FClipContent: Boolean;
    FShadow: TCWSFMXPanelShadow;
    FShadowLayers: TArray<TCWSFMXShadowLayer>;
    FShadowDark: Boolean;
    FShadowValid: Boolean;
    FBoxShadow: TCWSFMXBoxShadow;
    FChildClip: TCWSFMXRoundedClip;
    FShadowClip: TCWSFMXRoundedClip;
    FXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
    function GetXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
    procedure ShapeChanged(Sender: TObject);
    procedure SetSurface(const Value: TCWSFMXSurface);
    procedure SetFillColor(const Value: TAlphaColor);
    procedure SetBorderColor(const Value: TAlphaColor);
    procedure SetCornerRadius(const Value: TCWSFMXCornerRadius);
    procedure SetBorderThickness(const Value: TCWSFMXThickness);
    procedure SetCornerSmoothing(const Value: Single);
    function IsCornerSmoothingStored: Boolean;
    procedure SetClipContent(const Value: Boolean);
    procedure SetShadow(const Value: TCWSFMXPanelShadow);
    function GetPalette: TCWSFMXPalette;
    function ShadowLayers: TArray<TCWSFMXShadowLayer>;
    function ShapeRect: TRectF;
  protected
    function Radii: TCWSFMXCornerRadii;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged; virtual;
    procedure Paint; override;
    /// <summary>Paints what lies between the shadow and the fill of the panel
    /// (nothing here; the acrylic of TCWSFMXAcrylicPanel). ARect is the shape
    /// of the panel, on whole device pixels.</summary>
    procedure PaintBackground(const ARect: TRectF); virtual;
    procedure PaintChildren; override;
    function DoGetUpdateRect: TRectF; override;
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure AfterDialogKey(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Theme palette used for painting.</summary>
    property Palette: TCWSFMXPalette read GetPalette;
  published
    /// <summary>Theme background: card (default), layer or none.</summary>
    property Surface: TCWSFMXSurface read FSurface write SetSurface default wsfCard;
    /// <summary>Background; Null = the theme color of Surface.</summary>
    property FillColor: TAlphaColor read FFillColor write SetFillColor default TAlphaColors.Null;
    /// <summary>Border color; Null = CardStrokeColorDefault.</summary>
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor default TAlphaColors.Null;
    /// <summary>Corner radii (default 8, the WinUI OverlayCornerRadius).</summary>
    property CornerRadius: TCWSFMXCornerRadius read FCornerRadius write SetCornerRadius;
    /// <summary>Border width per side (default 1).</summary>
    property BorderThickness: TCWSFMXThickness read FBorderThickness write SetBorderThickness;
    /// <summary>Smooth corners 0..1: 0 = circular arcs (WinUI), 0.6 = iOS
    /// squircle (default). Applies to the border, the fill and the clip.</summary>
    property CornerSmoothing: Single read FCornerSmoothing write SetCornerSmoothing
      stored IsCornerSmoothingStored nodefault;
    /// <summary>Clips the children to the inner edge of the border, rounded
    /// corners included (Direct2D; other canvases clip to the rectangle).</summary>
    property ClipChildren: Boolean read FClipContent write SetClipContent default True;
    /// <summary>Gaussian elevation shadow drawn around the panel.</summary>
    property Shadow: TCWSFMXPanelShadow read FShadow write SetShadow default wpsNone;
    /// <summary>WinUI XYFocusKeyboardNavigation: xyfEnabled lets the arrow keys
    /// move the focus between the controls inside (nearest in that direction);
    /// xyfDisabled blocks it; xyfAuto (default) follows the containers further
    /// out (all Auto = off, as in WinUI).</summary>
    property XYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation read FXYFocusKeyboardNavigation
      write FXYFocusKeyboardNavigation default xyfAuto;

    property Align;
    property Anchors;
    property ClipParent;
    property Cursor;
    property DragMode;
    property EnableDragHighlight;
    property Enabled;
    property Locked;
    property Height;
    property Hint;
    property HitTest;
    property Padding;
    property Opacity;
    property Margins;
    property PopupMenu;
    property Position;
    property RotationAngle;
    property RotationCenter;
    property Scale;
    property Size;
    property TabOrder;
    property TabStop;
    property TouchTargetExpansion;
    property Visible;
    property Width;
    property ParentShowHint;
    property ShowHint;

    property OnDragEnter;
    property OnDragLeave;
    property OnDragOver;
    property OnDragDrop;
    property OnDragEnd;
    property OnClick;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnPainting;
    property OnPaint;
    property OnResize;
    property OnResized;
  end;

implementation

uses
  System.Math;

{ TCWSFMXPanel }

constructor TCWSFMXPanel.Create(AOwner: TComponent);
begin
  inherited;
  // The FMX clip (a layer as large as the panel) stays off; PaintChildren clips.
  inherited ClipChildren := False;
  FClipContent := True;
  FSurface := wsfCard;
  FFillColor := TAlphaColors.Null;
  FBorderColor := TAlphaColors.Null;
  FCornerSmoothing := DefaultCornerSmoothing;
  FCornerRadius := TCWSFMXCornerRadius.Create;
  FCornerRadius.SetDefault(DefaultCornerRadius);
  FCornerRadius.OnChange := ShapeChanged;
  FBorderThickness := TCWSFMXThickness.Create;
  FBorderThickness.SetDefault(1);
  FBorderThickness.OnChange := ShapeChanged;
  SetAcceptsControls(True);
  Width := 200;
  Height := 120;
end;

destructor TCWSFMXPanel.Destroy;
begin
  FChildClip.Free;
  FShadowClip.Free;
  FBoxShadow.Free;
  FBorderThickness.Free;
  FCornerRadius.Free;
  inherited;
end;

procedure TCWSFMXPanel.ShapeChanged(Sender: TObject);
begin
  Repaint;
end;

procedure TCWSFMXPanel.SetSurface(const Value: TCWSFMXSurface);
begin
  if FSurface <> Value then
  begin
    FSurface := Value;
    Repaint;
  end;
end;

procedure TCWSFMXPanel.SetFillColor(const Value: TAlphaColor);
begin
  if FFillColor <> Value then
  begin
    FFillColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXPanel.SetBorderColor(const Value: TAlphaColor);
begin
  if FBorderColor <> Value then
  begin
    FBorderColor := Value;
    Repaint;
  end;
end;

procedure TCWSFMXPanel.SetCornerRadius(const Value: TCWSFMXCornerRadius);
begin
  FCornerRadius.Assign(Value);
end;

procedure TCWSFMXPanel.SetBorderThickness(const Value: TCWSFMXThickness);
begin
  FBorderThickness.Assign(Value);
end;

procedure TCWSFMXPanel.SetCornerSmoothing(const Value: Single);
var
  V: Single;
begin
  V := EnsureRange(Value, 0, 1);
  if not SameValue(FCornerSmoothing, V) then
  begin
    FCornerSmoothing := V;
    Repaint;
  end;
end;

function TCWSFMXPanel.IsCornerSmoothingStored: Boolean;
begin
  Result := not SameValue(FCornerSmoothing, DefaultCornerSmoothing);
end;

procedure TCWSFMXPanel.SetClipContent(const Value: Boolean);
begin
  if FClipContent <> Value then
  begin
    FClipContent := Value;
    Repaint;
  end;
end;

procedure TCWSFMXPanel.SetShadow(const Value: TCWSFMXPanelShadow);
begin
  if FShadow <> Value then
  begin
    // Repaint the old shadow area before the update rect shrinks.
    Repaint;
    FShadow := Value;
    FShadowValid := False;
    RecalcUpdateRect;
    Repaint;
  end;
end;

function TCWSFMXPanel.ShadowLayers: TArray<TCWSFMXShadowLayer>;
var
  Dark: Boolean;
begin
  Dark := Palette.IsDark;
  if not FShadowValid or (FShadowDark <> Dark) then
  begin
    case FShadow of
      wpsFlyout: FShadowLayers := WinUIFlyoutShadow(Dark);
      wpsDialog: FShadowLayers := WinUIDialogShadow(Dark);
    else
      FShadowLayers := nil;
    end;
    FShadowDark := Dark;
    FShadowValid := True;
  end;
  Result := FShadowLayers;
end;

function TCWSFMXPanel.DoGetUpdateRect: TRectF;
var
  Extent: TRectF;
begin
  Result := inherited DoGetUpdateRect;
  if (FShadow <> wpsNone) and not Result.IsEmpty then
  begin
    // Uses the dark layers (the larger ones) so a theme switch never leaves
    // a trail outside the rect.
    case FShadow of
      wpsFlyout: Extent := TCWSFMXBoxShadow.Extent(WinUIFlyoutShadow(True));
    else
      Extent := TCWSFMXBoxShadow.Extent(WinUIDialogShadow(True));
    end;
    // The update rect is absolute; the extent is in local units.
    Extent := TRectF.Create(Extent.Left * AbsoluteScale.X, Extent.Top * AbsoluteScale.Y,
      Extent.Right * AbsoluteScale.X, Extent.Bottom * AbsoluteScale.Y);
    Result := TRectF.Create(Result.Left - Extent.Left - 1, Result.Top - Extent.Top - 1,
      Result.Right + Extent.Right + 1, Result.Bottom + Extent.Bottom + 1);
  end;
end;

function TCWSFMXPanel.ShapeRect: TRectF;
var
  SceneScale: Single;
  TopLeft, BottomRight: TPointF;

  function Snap(const P: TPointF): TPointF;
  begin
    Result := TPointF.Create(Round(P.X * SceneScale) / SceneScale, Round(P.Y * SceneScale) / SceneScale);
  end;

begin
  // WinUI layout rounding: the edges sit on whole device pixels, so the 1 px
  // border stays sharp on a fractional position.
  Result := LocalRect;
  if Scene = nil then
    Exit;
  SceneScale := Scene.GetSceneScale;
  if SceneScale <= 0 then
    Exit;
  TopLeft := AbsoluteToLocal(Snap(LocalToAbsolute(Result.TopLeft)));
  BottomRight := AbsoluteToLocal(Snap(LocalToAbsolute(Result.BottomRight)));
  Result := TRectF.Create(TopLeft, BottomRight);
end;

function TCWSFMXPanel.Radii: TCWSFMXCornerRadii;
begin
  Result := TCWSFMXCornerRadii.Create(FCornerRadius);
end;

procedure TCWSFMXPanel.Paint;
var
  R: TRectF;
  FillColor, StrokeColor: TAlphaColor;
  Border, Extent, Bounds: TRectF;
  Shadows: TArray<TCWSFMXShadowLayer>;
  Clipped: Boolean;
begin
  R := ShapeRect;
  SurfaceColors(FSurface, Palette, FFillColor, FBorderColor, FillColor, StrokeColor);
  Border := FBorderThickness.AsRect;
  if FBorderThickness.IsEmpty then
    StrokeColor := TAlphaColors.Null;
  if FShadow <> wpsNone then
  begin
    Shadows := ShadowLayers;
    if Length(Shadows) > 0 then
    begin
      if FBoxShadow = nil then
        FBoxShadow := TCWSFMXBoxShadow.Create;
      // Like the WinUI ThemeShadow the shadow is masked out under the panel,
      // so a translucent fill (a layer) does not turn grey.
      Clipped := False;
      if TAlphaColorRec(FillColor).A < 255 then
      begin
        if FShadowClip = nil then
        begin
          FShadowClip := TCWSFMXRoundedClip.Create;
          FShadowClip.Outside := True;
        end;
        FShadowClip.Smoothing := FCornerSmoothing;
        Extent := TCWSFMXBoxShadow.Extent(Shadows);
        Bounds := TRectF.Create(R.Left - Extent.Left - 1, R.Top - Extent.Top - 1,
          R.Right + Extent.Right + 1, R.Bottom + Extent.Bottom + 1);
        Clipped := FShadowClip.Push(Canvas, AbsoluteMatrix, R, Radii.Fit(R.Size), Bounds);
      end;
      try
        FBoxShadow.Draw(Canvas, R, Max(Max(FCornerRadius.TopLeft, FCornerRadius.TopRight),
          Max(FCornerRadius.BottomRight, FCornerRadius.BottomLeft)), Shadows, AbsoluteOpacity);
      finally
        if Clipped then
          FShadowClip.Pop;
      end;
    end;
  end;
  PaintBackground(R);
  if (TAlphaColorRec(FillColor).A > 0) or (TAlphaColorRec(StrokeColor).A > 0) then
    DrawRoundRectBorder(Canvas, R, Radii, Border, FillColor, StrokeColor, AbsoluteOpacity,
      FCornerSmoothing)
  else if csDesigning in ComponentState then
  begin
    // No surface and no border: a dashed frame so the panel can be found.
    Canvas.Stroke.Kind := TBrushKind.Solid;
    Canvas.Stroke.Color := $A0909090;
    Canvas.Stroke.Thickness := 1;
    Canvas.Stroke.Dash := TStrokeDash.Dash;
    Canvas.DrawRect(TRectF.Create(0.5, 0.5, Width - 0.5, Height - 0.5), 0, 0, AllCorners, 1);
    Canvas.Stroke.Dash := TStrokeDash.Solid;
  end;
end;

procedure TCWSFMXPanel.PaintBackground(const ARect: TRectF);
begin
end;

procedure TCWSFMXPanel.PaintChildren;
var
  R, Border, Shape: TRectF;
  Inner: TCWSFMXCornerRadii;
begin
  if not FClipContent then
  begin
    inherited;
    Exit;
  end;
  if FChildClip = nil then
    FChildClip := TCWSFMXRoundedClip.Create;
  // The inner edge of the border: the rounded corners cut the children too.
  R := ShapeRect;
  Border := FBorderThickness.AsRect;
  Inner := Radii.Fit(R.Size).Deflate(Border);
  Shape := TRectF.Create(R.Left + Border.Left, R.Top + Border.Top, R.Right - Border.Right,
    R.Bottom - Border.Bottom);
  FChildClip.Smoothing := FCornerSmoothing;
  FChildClip.BeginClip(Canvas, AbsoluteMatrix, LocalRect, Shape, Inner);
  try
    inherited;
  finally
    FChildClip.EndClip;
  end;
end;

function TCWSFMXPanel.GetPalette: TCWSFMXPalette;
begin
  if not FPaletteValid then
  begin
    FPalette := FindPalette(Self);
    FPaletteValid := True;
  end;
  Result := FPalette;
end;

procedure TCWSFMXPanel.PaletteChanged;
begin
  FPaletteValid := False;
  Repaint;
end;

procedure TCWSFMXPanel.ParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

function TCWSFMXPanel.GetXYFocusKeyboardNavigation: TCWSFMXXYFocusNavigation;
begin
  Result := FXYFocusKeyboardNavigation;
end;

procedure TCWSFMXPanel.AfterDialogKey(var Key: Word; Shift: TShiftState);
begin
  // Children first: an inner directional area moves the focus before this one.
  inherited;
  XYFocusKeyDown(Self, Key, Shift);
end;

procedure TCWSFMXPanel.AncestorParentChanged;
begin
  inherited;
  FPaletteValid := False;
end;

end.
