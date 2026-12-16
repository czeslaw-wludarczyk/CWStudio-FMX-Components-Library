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

unit CWSFMX.WinUI.StackPanel;

{ TCWSFMXStackPanel - the WinUI 3 StackPanel: a transparent container that
  puts its visible children one after another, top to bottom (Orientation =
  worVertical, default) or left to right (worHorizontal), Spacing apart and
  inside Padding, and takes the size of what it holds.

  LAYOUT OF THE CHILDREN

  - Children with Visible = False take no room (WinUI Collapsed).
  - Each child keeps its Margins.
  - Along the stack a child keeps its own size (Height in a vertical stack,
    Width in a horizontal one); a child that changes it (an expander that
    opens, an info bar that shows, a text that wraps) moves the children
    after it - the panel listens to its children.
  - Across the stack the child is stretched (WinUI HorizontalAlignment /
    VerticalAlignment = Stretch, the default). The Align of a child does not
    dock it; it only picks the alignment across the stack:
      vertical stack:   Left*, TopLeft, BottomLeft = left; Right*, TopRight,
                        BottomRight = right; Center, HorzCenter, TopCenter,
                        BottomCenter = centered; anything else (None, Top,
                        Client, ...) = stretched;
      horizontal stack: Top*, LeftTop, RightTop = top; Bottom*, LeftBottom,
                        RightBottom = bottom; Center, VertCenter, LeftCenter,
                        RightCenter = centered; anything else = stretched.
    A child that is not stretched keeps its own width (height).

  SIZE OF THE PANEL (AutoSize, default True)

  A vertical stack sets its Height to the children (their heights, margins,
  the spacing between them and Padding), a horizontal stack its Width -
  unless its own Align already decides that size (Client, Left / Right for
  the height, Top / Bottom for the width, ...). At design time an empty panel
  keeps its size, so controls can be dropped into it.

  PLACEMENT IN THE PARENT (MaxWidth, MinWidth, HorizontalAlignment)

  When the Align of the panel gives it the whole width of its parent (Top,
  Bottom, MostTop, MostBottom, Client, Contents, Horizontal, VertCenter) that
  width is taken as the WinUI layout slot: the panel limits its width to
  MinWidth..MaxWidth and places itself in the slot by HorizontalAlignment -
  the slot itself is kept, so the panel follows the parent when it is
  resized and re-places itself when its own size changes. Stretch with a
  MaxWidth smaller than the slot is centered, as in WinUI. With any other
  Align (None, Left, ...) MinWidth / MaxWidth only limit the width and the
  position stays where Align or the designer puts it. MinHeight / MaxHeight
  limit the height the same way.

  This gives the column of the Windows 11 Settings app: a vertical panel with
  Align = Top, MaxWidth = 1000 and Spacing = 4 inside a full-width
  TCWSFMXScrollBox (whose scroll bar then stays at the right edge of the
  window). TCWSFMXScrollBox.ContentMaxWidth does the same for all the
  content of a box.

  USAGE

    Stack := TCWSFMXStackPanel.Create(Self);
    Stack.Parent := ScrollBox;
    Stack.Align := TAlignLayout.Top;
    Stack.MaxWidth := 1000;
    Stack.Spacing := 4;
    Stack.Padding.Rect := TRectF.Create(56, 0, 56, 36);
    Card1.Parent := Stack;             // stacked in the order of the children
    Card2.Parent := Stack;

  The panel paints nothing; at design time it shows a dashed outline like
  the FMX TLayout. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls,
  CWSFMX.WinUI.Graphics;

type
  /// <summary>Direction in which a stack panel puts its children.</summary>
  TCWSFMXOrientation = (worVertical, worHorizontal);

  /// <summary>WinUI 3 StackPanel: stacks the visible children vertically or
  /// horizontally with Spacing between them and sizes itself to them.</summary>
  [ComponentPlatformsAttribute(pidAllPlatforms)]
  TCWSFMXStackPanel = class(TControl, IContentObserver)
  private
    FOrientation: TCWSFMXOrientation;
    FSpacing: Single;
    FAutoSize: Boolean;
    FHorizontalAlignment: TCWSFMXHorizontalAlignment;
    FMaxWidth: Single;
    FMinWidth: Single;
    FMaxHeight: Single;
    FMinHeight: Single;
    { Layout slot the parent gave the last time (left and width), while the
      Align of the panel gives it the whole width of the parent. }
    FSlotLeft: Single;
    FSlotWidth: Single;
    FHasSlot: Boolean;
    FArranging: Boolean;
    procedure SetOrientation(const Value: TCWSFMXOrientation);
    procedure SetSpacing(const Value: Single);
    procedure SetAutoSize(const Value: Boolean);
    procedure SetHorizontalAlignment(const Value: TCWSFMXHorizontalAlignment);
    procedure SetMaxWidth(const Value: Single);
    procedure SetMinWidth(const Value: Single);
    procedure SetMaxHeight(const Value: Single);
    procedure SetMinHeight(const Value: Single);
    function InSlot: Boolean;
    function ConstrainWidth(const AWidth: Single): Single;
    function ConstrainHeight(const AHeight: Single): Single;
    function IsStackChild(const AControl: TControl): Boolean;
    /// <summary>Width the panel takes in a slot ASlotWidth wide.</summary>
    function ArrangedWidth(const ASlotWidth: Single): Single;
    /// <summary>Size of the children along the stack, Padding included
    /// (-1 = no child to stack).</summary>
    function StackExtent: Single;
    /// <summary>Places the children; returns the extent along the stack
    /// (-1 = no child to stack).</summary>
    function ArrangeChildren: Single;
    /// <summary>Takes the size of the children (AutoSize) and re-places the
    /// panel in its slot.</summary>
    procedure UpdateOwnSize(const AExtent: Single);
    procedure PlacementChanged;
    { IContentObserver }
    procedure ContentChanged(const AChild: TFmxObject);
    procedure IContentObserver.Changed = ContentChanged;
  protected
    procedure DoRealign; override;
    procedure DoAddObject(const AObject: TFmxObject); override;
    procedure DoRemoveObject(const AObject: TFmxObject); override;
    procedure Loaded; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    /// <summary>Applies MinWidth..MaxWidth, MinHeight..MaxHeight and, when
    /// the Align of the panel gives it the whole width of the parent, places
    /// it in that width by HorizontalAlignment (the WinUI layout slot).</summary>
    procedure SetBounds(X, Y, AWidth, AHeight: Single); override;
  published
    /// <summary>worVertical (default): children top to bottom; worHorizontal:
    /// left to right.</summary>
    property Orientation: TCWSFMXOrientation read FOrientation write SetOrientation default worVertical;
    /// <summary>Gap between two stacked children (WinUI StackPanel.Spacing,
    /// default 0; the cards of the Windows 11 Settings pages use 4).</summary>
    property Spacing: Single read FSpacing write SetSpacing;
    /// <summary>True (default): a vertical stack takes the height of its
    /// children, a horizontal one their width (unless Align decides that
    /// size).</summary>
    property AutoSize: Boolean read FAutoSize write SetAutoSize default True;
    /// <summary>Placement in the width the parent offers when Align gives the
    /// panel the whole width (Top, Bottom, Client, ...): stretched (default,
    /// centered when MaxWidth is smaller), left, centered or right. A
    /// horizontal AutoSize stack that is not stretched is as wide as its
    /// children.</summary>
    property HorizontalAlignment: TCWSFMXHorizontalAlignment read FHorizontalAlignment
      write SetHorizontalAlignment default whaStretch;
    /// <summary>Largest width (0 = no limit). WinUI Settings: 1000.</summary>
    property MaxWidth: Single read FMaxWidth write SetMaxWidth;
    /// <summary>Smallest width (0 = no limit).</summary>
    property MinWidth: Single read FMinWidth write SetMinWidth;
    /// <summary>Largest height (0 = no limit).</summary>
    property MaxHeight: Single read FMaxHeight write SetMaxHeight;
    /// <summary>Smallest height (0 = no limit).</summary>
    property MinHeight: Single read FMinHeight write SetMinHeight;

    property Align;
    property Anchors;
    property ClipChildren default False;
    property ClipParent;
    property Cursor;
    property DragMode;
    property EnableDragHighlight;
    property Enabled;
    property Locked;
    property Height;
    property Hint;
    property HitTest default False;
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
  System.Math, System.Math.Vectors, System.SysUtils;

const
  { Align values that give the panel the whole width of its parent: that
    width is the WinUI layout slot. }
  SlotAligns = [TAlignLayout.Top, TAlignLayout.Bottom, TAlignLayout.MostTop, TAlignLayout.MostBottom,
    TAlignLayout.Client, TAlignLayout.Contents, TAlignLayout.Horizontal, TAlignLayout.VertCenter];
  { Align values that decide the height / the width of the panel. }
  HeightAligns = [TAlignLayout.Client, TAlignLayout.Contents, TAlignLayout.Left, TAlignLayout.Right,
    TAlignLayout.MostLeft, TAlignLayout.MostRight, TAlignLayout.Vertical, TAlignLayout.HorzCenter,
    TAlignLayout.Fit, TAlignLayout.FitLeft, TAlignLayout.FitRight, TAlignLayout.Scale];
  WidthAligns = [TAlignLayout.Client, TAlignLayout.Contents, TAlignLayout.Top, TAlignLayout.Bottom,
    TAlignLayout.MostTop, TAlignLayout.MostBottom, TAlignLayout.Horizontal, TAlignLayout.VertCenter,
    TAlignLayout.Fit, TAlignLayout.FitLeft, TAlignLayout.FitRight, TAlignLayout.Scale];

  { Align of a child -> its alignment across the stack. }
  StartAligns: array[TCWSFMXOrientation] of set of TAlignLayout = (
    [TAlignLayout.Left, TAlignLayout.MostLeft, TAlignLayout.LeftTop, TAlignLayout.LeftCenter,
     TAlignLayout.LeftBottom, TAlignLayout.TopLeft, TAlignLayout.BottomLeft],
    [TAlignLayout.Top, TAlignLayout.MostTop, TAlignLayout.TopLeft, TAlignLayout.TopCenter,
     TAlignLayout.TopRight, TAlignLayout.LeftTop, TAlignLayout.RightTop]);
  EndAligns: array[TCWSFMXOrientation] of set of TAlignLayout = (
    [TAlignLayout.Right, TAlignLayout.MostRight, TAlignLayout.RightTop, TAlignLayout.RightCenter,
     TAlignLayout.RightBottom, TAlignLayout.TopRight, TAlignLayout.BottomRight],
    [TAlignLayout.Bottom, TAlignLayout.MostBottom, TAlignLayout.BottomLeft, TAlignLayout.BottomCenter,
     TAlignLayout.BottomRight, TAlignLayout.LeftBottom, TAlignLayout.RightBottom]);
  CenterAligns: array[TCWSFMXOrientation] of set of TAlignLayout = (
    [TAlignLayout.Center, TAlignLayout.HorzCenter, TAlignLayout.TopCenter, TAlignLayout.BottomCenter],
    [TAlignLayout.Center, TAlignLayout.VertCenter, TAlignLayout.LeftCenter, TAlignLayout.RightCenter]);

{ TCWSFMXStackPanel }

constructor TCWSFMXStackPanel.Create(AOwner: TComponent);
begin
  inherited;
  FAutoSize := True;
  CanParentFocus := True;
  HitTest := False;
  SetAcceptsControls(True);
  Width := 200;
  Height := 100;
end;

function TCWSFMXStackPanel.InSlot: Boolean;
begin
  Result := Align in SlotAligns;
end;

function TCWSFMXStackPanel.ConstrainWidth(const AWidth: Single): Single;
begin
  Result := AWidth;
  if FMaxWidth > 0 then
    Result := Min(Result, FMaxWidth);
  if FMinWidth > 0 then
    Result := Max(Result, FMinWidth);
end;

function TCWSFMXStackPanel.ConstrainHeight(const AHeight: Single): Single;
begin
  Result := AHeight;
  if FMaxHeight > 0 then
    Result := Min(Result, FMaxHeight);
  if FMinHeight > 0 then
    Result := Max(Result, FMinHeight);
end;

function TCWSFMXStackPanel.IsStackChild(const AControl: TControl): Boolean;
begin
  Result := AControl.Visible and
    not ((csDesigning in ComponentState) and Supports(AControl, IDesignerControl));
end;

function TCWSFMXStackPanel.StackExtent: Single;
var
  I: Integer;
  Child: TControl;
  Count: Integer;
begin
  Result := 0;
  Count := 0;
  for I := 0 to ControlsCount - 1 do
  begin
    Child := Controls[I];
    if not IsStackChild(Child) then
      Continue;
    if FOrientation = worVertical then
      Result := Result + Child.Margins.Top + Child.Height + Child.Margins.Bottom
    else
      Result := Result + Child.Margins.Left + Child.Width + Child.Margins.Right;
    Inc(Count);
  end;
  if Count = 0 then
    Exit(-1);
  Result := Result + FSpacing * (Count - 1);
  if FOrientation = worVertical then
    Result := Result + Padding.Top + Padding.Bottom
  else
    Result := Result + Padding.Left + Padding.Right;
end;

function TCWSFMXStackPanel.ArrangedWidth(const ASlotWidth: Single): Single;
var
  Extent: Single;
begin
  Result := ASlotWidth;
  // WinUI: a horizontal stack that is not stretched is as wide as its children.
  if (FOrientation = worHorizontal) and FAutoSize and (FHorizontalAlignment <> whaStretch) then
  begin
    Extent := StackExtent;
    if Extent >= 0 then
      Result := Min(Extent, ASlotWidth);
  end;
  Result := ConstrainWidth(Result);
end;

procedure TCWSFMXStackPanel.SetBounds(X, Y, AWidth, AHeight: Single);
var
  NewWidth: Single;
begin
  if InSlot then
  begin
    { The parent aligned the panel over its whole width (or the panel
      re-places itself in the slot it got last time): keep the slot and
      place the panel in it. }
    FSlotLeft := X;
    FSlotWidth := AWidth;
    FHasSlot := True;
    NewWidth := ArrangedWidth(AWidth);
    X := AlignInSlot(FHorizontalAlignment, X, AWidth, NewWidth);
    AWidth := NewWidth;
  end
  else
  begin
    FHasSlot := False;
    AWidth := ConstrainWidth(AWidth);
  end;
  AHeight := ConstrainHeight(AHeight);
  inherited SetBounds(X, Y, AWidth, AHeight);
end;

function TCWSFMXStackPanel.ArrangeChildren: Single;
var
  I: Integer;
  Child: TControl;
  Pos, CrossStart, CrossLength, Along, Cross, Size: Single;
  First: Boolean;
  M: TRectF;
begin
  First := True;
  if FOrientation = worVertical then
    Pos := Padding.Top
  else
    Pos := Padding.Left;
  for I := 0 to ControlsCount - 1 do
  begin
    Child := Controls[I];
    if not IsStackChild(Child) then
      Continue;
    if not First then
      Pos := Pos + FSpacing;
    First := False;
    M := Child.Margins.Rect;
    if FOrientation = worVertical then
    begin
      CrossStart := Padding.Left + M.Left;
      CrossLength := Max(0, Width - Padding.Left - Padding.Right - M.Left - M.Right);
      Size := Child.Width;
    end
    else
    begin
      CrossStart := Padding.Top + M.Top;
      CrossLength := Max(0, Height - Padding.Top - Padding.Bottom - M.Top - M.Bottom);
      Size := Child.Height;
    end;
    // Alignment across the stack: the Align of the child, stretched by default.
    if Child.Align in StartAligns[FOrientation] then
      Cross := CrossStart
    else if Child.Align in EndAligns[FOrientation] then
      Cross := CrossStart + CrossLength - Size
    else if Child.Align in CenterAligns[FOrientation] then
      Cross := CrossStart + Round((CrossLength - Size) / 2)
    else
    begin
      Cross := CrossStart;
      Size := CrossLength;
    end;
    if FOrientation = worVertical then
    begin
      Along := Pos + M.Top;
      Child.SetBounds(Cross, Along, Size, Child.Height);
      // The height the child has now: it may have changed with the width
      // (a text that wraps).
      Pos := Along + Child.Height + M.Bottom;
    end
    else
    begin
      Along := Pos + M.Left;
      Child.SetBounds(Along, Cross, Child.Width, Size);
      Pos := Along + Child.Width + M.Right;
    end;
  end;
  if First then
    Exit(-1);
  if FOrientation = worVertical then
    Result := Pos + Padding.Bottom
  else
    Result := Pos + Padding.Right;
end;

procedure TCWSFMXStackPanel.UpdateOwnSize(const AExtent: Single);
var
  NewWidth, NewHeight: Single;
begin
  NewWidth := Width;
  NewHeight := Height;
  // An empty panel keeps its size at design time, so it can take controls.
  if FAutoSize and ((AExtent >= 0) or not (csDesigning in ComponentState)) then
  begin
    if (FOrientation = worVertical) and not (Align in HeightAligns) then
      NewHeight := Max(0, AExtent)
    else if (FOrientation = worHorizontal) and not (Align in WidthAligns) then
      NewWidth := Max(0, AExtent);
  end;
  if InSlot and FHasSlot then
    // Re-placed in the slot: a horizontal stack may have a new width.
    SetBounds(FSlotLeft, Position.Y, FSlotWidth, NewHeight)
  else if not SameValue(NewWidth, Width, TEpsilon.Position) or
    not SameValue(NewHeight, Height, TEpsilon.Position) then
    SetBounds(Position.X, Position.Y, NewWidth, NewHeight);
end;

procedure TCWSFMXStackPanel.DoRealign;
var
  Extent: Single;
begin
  // Not inherited: the children are placed by the stack, not by their Align.
  if FArranging or ([csLoading, csDestroying] * ComponentState <> []) then
    Exit;
  FArranging := True;
  FDisableAlign := True;
  try
    Extent := ArrangeChildren;
    { The own size last: the children of a vertical stack do not depend on
      its height (nor those of a horizontal one on its width), so changing it
      needs no second pass. FDisableAlign keeps the Realign that SetBounds
      calls from coming back here. }
    UpdateOwnSize(Extent);
  finally
    FDisableAlign := False;
    FArranging := False;
  end;
end;

procedure TCWSFMXStackPanel.ContentChanged(const AChild: TFmxObject);
begin
  // A child changed its size or visibility (expander opening, info bar
  // showing): the children after it move and the panel resizes.
  if not FDisableAlign then
    Realign;
end;

procedure TCWSFMXStackPanel.DoAddObject(const AObject: TFmxObject);
begin
  inherited;
  Realign;
end;

procedure TCWSFMXStackPanel.DoRemoveObject(const AObject: TFmxObject);
begin
  inherited;
  Realign;
end;

procedure TCWSFMXStackPanel.Loaded;
begin
  inherited;
  Realign;
end;

procedure TCWSFMXStackPanel.PlacementChanged;
begin
  if [csLoading, csDestroying] * ComponentState <> [] then
    Exit;
  if InSlot and FHasSlot then
    SetBounds(FSlotLeft, Position.Y, FSlotWidth, Height)
  else
    SetBounds(Position.X, Position.Y, Width, Height);
  Realign;
end;

procedure TCWSFMXStackPanel.SetOrientation(const Value: TCWSFMXOrientation);
begin
  if FOrientation <> Value then
  begin
    FOrientation := Value;
    PlacementChanged;
  end;
end;

procedure TCWSFMXStackPanel.SetSpacing(const Value: Single);
begin
  if not SameValue(FSpacing, Value) then
  begin
    FSpacing := Value;
    PlacementChanged;
  end;
end;

procedure TCWSFMXStackPanel.SetAutoSize(const Value: Boolean);
begin
  if FAutoSize <> Value then
  begin
    FAutoSize := Value;
    PlacementChanged;
  end;
end;

procedure TCWSFMXStackPanel.SetHorizontalAlignment(const Value: TCWSFMXHorizontalAlignment);
begin
  if FHorizontalAlignment <> Value then
  begin
    FHorizontalAlignment := Value;
    PlacementChanged;
  end;
end;

procedure TCWSFMXStackPanel.SetMaxWidth(const Value: Single);
begin
  if not SameValue(FMaxWidth, Max(0, Value)) then
  begin
    FMaxWidth := Max(0, Value);
    PlacementChanged;
  end;
end;

procedure TCWSFMXStackPanel.SetMinWidth(const Value: Single);
begin
  if not SameValue(FMinWidth, Max(0, Value)) then
  begin
    FMinWidth := Max(0, Value);
    PlacementChanged;
  end;
end;

procedure TCWSFMXStackPanel.SetMaxHeight(const Value: Single);
begin
  if not SameValue(FMaxHeight, Max(0, Value)) then
  begin
    FMaxHeight := Max(0, Value);
    PlacementChanged;
  end;
end;

procedure TCWSFMXStackPanel.SetMinHeight(const Value: Single);
begin
  if not SameValue(FMinHeight, Max(0, Value)) then
  begin
    FMinHeight := Max(0, Value);
    PlacementChanged;
  end;
end;

procedure TCWSFMXStackPanel.Paint;
begin
  inherited;
  if (csDesigning in ComponentState) and not Locked then
    DrawDesignBorder;
end;

end.
