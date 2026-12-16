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

unit CWSFMX.WinUI.SvgImport;

{ SVG to a single-color vector icon (no Skia, no XML library).

  The icons of the library are drawn in the color of the theme / state, like a
  glyph of an icon font, so only the outline of an SVG matters: every filled
  shape becomes part of one TPathData, in the coordinates of the viewBox.

  - Shapes: path, rect (also rounded), circle, ellipse, polygon, polyline,
    line (stroked only, it has no area).
  - Path data: all commands (M L H V C S Q T A Z, absolute and relative) and
    the compact number syntax of icon sets (".5.5", "1-2", arc flags packed
    as "011"). Everything is converted to absolute MoveTo / LineTo / CurveTo /
    Close; arcs and quadratic curves become cubic curves.
  - transform on the elements and on every enclosing g: matrix, translate,
    scale, rotate (also around a point), skewX, skewY.
  - Skipped: elements with fill="none" (also in style), display="none",
    everything inside defs, clipPath, mask, symbol, pattern, marker and the
    gradients; use, text and images.
  - Strokes (outline icon sets such as Lucide, Feather, Tabler, Heroicons
    outline): a shape with a stroke is turned into the filled outline of that
    stroke (Direct2D Widen, so Windows only), with stroke-width,
    stroke-linecap, stroke-linejoin and stroke-miterlimit, inherited from the
    svg and g elements; dashes are drawn solid. When the SVG has strokes the
    whole result is outlined once (Direct2D Outline): overlapping strokes and
    fills merge into one shape without self-overlaps, which the even-odd fill
    of FMX draws correctly.
  - Colors, gradients and opacity are ignored: the icon has the color it is
    drawn with.

  TWO-TONE MODE (scmTwoTone)

  The overloads with a TCWSFMXSvgColorMode split the shapes into the two layers
  of a TCWSFMXIcon by their color (the fill color for the fill, the stroke
  color for the stroke, inherited from the svg and g elements, also from
  style="..."): black, white, gray, currentColor, a gradient (url(...)) and no
  color at all go to the foreground path; a chromatic color (#0078D4, rgb(),
  hsl(), a named color such as blue or orange) to the accent path. Strokes are
  outlined and merged per layer. When no shape is left for the foreground, the
  accent shapes become the foreground (a one-color icon in a color).
  scmMonochrome is the import described above: everything in one path.

  The FMX canvas fills a path with the even-odd rule, so a hole is a hole when
  the outlines nest; HasNonZeroFill tells that the SVG asked for nonzero, which
  only renders differently where two shapes of the same direction overlap. }

interface

uses
  System.SysUtils, System.Types, System.Classes, FMX.Graphics;

type
  /// <summary>How the colors of an SVG are used by the import.</summary>
  TCWSFMXSvgColorMode = (
    /// <summary>Every shape in one path (colors ignored).</summary>
    scmMonochrome,
    /// <summary>Chromatic shapes in the accent path, the others in the path.</summary>
    scmTwoTone);

  /// <summary>Result of an SVG import.</summary>
  TCWSFMXSvgInfo = record
    /// <summary>viewBox of the root svg element (or 0 0 width height); empty
    /// when the SVG has neither.</summary>
    ViewBox: TRectF;
    /// <summary>Number of shapes taken into the path (filled, stroked or both).</summary>
    ShapeCount: Integer;
    /// <summary>Of ShapeCount, the shapes taken (wholly or with their fill or
    /// stroke) into the accent path; always 0 in scmMonochrome.</summary>
    AccentShapeCount: Integer;
    /// <summary>Number of shapes whose stroke was taken as an outline.</summary>
    StrokeCount: Integer;
    /// <summary>Number of shapes left out (neither fill nor stroke,
    /// unsupported element).</summary>
    SkippedCount: Integer;
    /// <summary>A shape asked for fill-rule nonzero (the default of SVG).</summary>
    HasNonZeroFill: Boolean;
  end;

/// <summary>Converts the text of an SVG document into APath (cleared first).
/// False when no filled or stroked shape was found.</summary>
function SvgToPath(const ASvg: string; const APath: TPathData; out AInfo: TCWSFMXSvgInfo): Boolean; overload;

/// <summary>Converts an SVG document into APath (the foreground layer) and
/// AAccentPath (the accent layer; both cleared first). AMode scmMonochrome
/// puts everything into APath (AAccentPath may be nil then). False when no
/// filled or stroked shape was found.</summary>
function SvgToPath(const ASvg: string; const APath, AAccentPath: TPathData;
  const AMode: TCWSFMXSvgColorMode; out AInfo: TCWSFMXSvgInfo): Boolean; overload;

/// <summary>Loads an SVG file (UTF-8 unless it has another BOM) into APath.</summary>
function SvgFileToPath(const AFileName: string; const APath: TPathData; out AInfo: TCWSFMXSvgInfo): Boolean; overload;
function SvgFileToPath(const AFileName: string; const APath, AAccentPath: TPathData;
  const AMode: TCWSFMXSvgColorMode; out AInfo: TCWSFMXSvgInfo): Boolean; overload;

/// <summary>True for an SVG paint (fill or stroke value) in a chromatic color,
/// the accent layer of the two-tone import: not black, white or gray, not
/// none, currentColor or a gradient.</summary>
function IsSvgAccentPaint(const AValue: string): Boolean;

/// <summary>Converts the d attribute of an SVG path into APath (cleared first),
/// accepting the full SVG syntax. False when the data has a syntax error
/// before the first shape.</summary>
function SvgPathDataToPath(const AData: string; const APath: TPathData): Boolean;

/// <summary>APath as compact SVG path data (absolute M, L, C, Z; at most four
/// decimals), the form the editors show.</summary>
function PathToSvgData(const APath: TPathData): string;

/// <summary>Formats a viewBox as "left top width height" (empty for an empty rect).</summary>
function ViewBoxToString(const AViewBox: TRectF): string;

/// <summary>Parses "left top width height" (commas or spaces); False for an
/// empty or invalid text.</summary>
function TryStringToViewBox(const AText: string; out AViewBox: TRectF): Boolean;

implementation

uses
  {$IFDEF MSWINDOWS}Winapi.Windows, Winapi.D2D1,{$ENDIF}
  System.Math, System.Generics.Collections;

type
  /// <summary>Affine transform in the SVG convention: x' = A x + C y + E,
  /// y' = B x + D y + F.</summary>
  TAffine = record
    A, B, C, D, E, F: Double;
    class function Identity: TAffine; static;
    class function Make(const AA, AB, AC, AD, AE, AF: Double): TAffine; static;
    /// <summary>Self applied after AInner.</summary>
    function Compose(const AInner: TAffine): TAffine;
    function Apply(const P: TPointF): TPointF;
  end;

class function TAffine.Identity: TAffine;
begin
  Result := Make(1, 0, 0, 1, 0, 0);
end;

class function TAffine.Make(const AA, AB, AC, AD, AE, AF: Double): TAffine;
begin
  Result.A := AA;
  Result.B := AB;
  Result.C := AC;
  Result.D := AD;
  Result.E := AE;
  Result.F := AF;
end;

function TAffine.Compose(const AInner: TAffine): TAffine;
begin
  Result.A := A * AInner.A + C * AInner.B;
  Result.B := B * AInner.A + D * AInner.B;
  Result.C := A * AInner.C + C * AInner.D;
  Result.D := B * AInner.C + D * AInner.D;
  Result.E := A * AInner.E + C * AInner.F + E;
  Result.F := B * AInner.E + D * AInner.F + F;
end;

function TAffine.Apply(const P: TPointF): TPointF;
begin
  Result.X := A * P.X + C * P.Y + E;
  Result.Y := B * P.X + D * P.Y + F;
end;

{ --- Number scanner -------------------------------------------------------- }

type
  /// <summary>Reads the numbers of path data, points lists, viewBox and transforms.</summary>
  TNumberScanner = record
    S: string;
    I: Integer;
    procedure Init(const AText: string);
    procedure SkipSeparators;
    function AtEnd: Boolean;
    function PeekChar: Char;
    function AtNumber: Boolean;
    function ReadNumber(out AValue: Double): Boolean;
    /// <summary>An arc flag: a single 0 or 1, which may touch the next number.</summary>
    function ReadFlag(out AValue: Boolean): Boolean;
  end;

procedure TNumberScanner.Init(const AText: string);
begin
  S := AText;
  I := 1;
end;

procedure TNumberScanner.SkipSeparators;
begin
  while (I <= Length(S)) and CharInSet(S[I], [' ', #9, #10, #13, ',']) do
    Inc(I);
end;

function TNumberScanner.AtEnd: Boolean;
begin
  SkipSeparators;
  Result := I > Length(S);
end;

function TNumberScanner.PeekChar: Char;
begin
  SkipSeparators;
  if I <= Length(S) then
    Result := S[I]
  else
    Result := #0;
end;

function TNumberScanner.AtNumber: Boolean;
begin
  Result := CharInSet(PeekChar, ['0'..'9', '.', '-', '+']);
end;

function TNumberScanner.ReadNumber(out AValue: Double): Boolean;
var
  Start: Integer;
  SeenDot, SeenDigit: Boolean;
  Fmt: TFormatSettings;
begin
  AValue := 0;
  SkipSeparators;
  Start := I;
  if (I <= Length(S)) and CharInSet(S[I], ['-', '+']) then
    Inc(I);
  SeenDot := False;
  SeenDigit := False;
  while I <= Length(S) do
  begin
    if CharInSet(S[I], ['0'..'9']) then
      SeenDigit := True
    else if (S[I] = '.') and not SeenDot then
      SeenDot := True
    else
      Break;
    Inc(I);
  end;
  if not SeenDigit then
  begin
    I := Start;
    Exit(False);
  end;
  // Exponent: only when e / E is followed by a digit (or a sign and a digit).
  if (I <= Length(S)) and CharInSet(S[I], ['e', 'E']) then
    if ((I + 1 <= Length(S)) and CharInSet(S[I + 1], ['0'..'9'])) or
      ((I + 2 <= Length(S)) and CharInSet(S[I + 1], ['-', '+']) and CharInSet(S[I + 2], ['0'..'9'])) then
    begin
      Inc(I, 2);
      while (I <= Length(S)) and CharInSet(S[I], ['0'..'9']) do
        Inc(I);
    end;
  Fmt := TFormatSettings.Invariant;
  Result := TryStrToFloat(Copy(S, Start, I - Start), AValue, Fmt);
  if not Result then
    I := Start;
end;

function TNumberScanner.ReadFlag(out AValue: Boolean): Boolean;
begin
  AValue := False;
  SkipSeparators;
  Result := (I <= Length(S)) and CharInSet(S[I], ['0', '1']);
  if Result then
  begin
    AValue := S[I] = '1';
    Inc(I);
  end;
end;

{ --- Path builder ---------------------------------------------------------- }

type
  /// <summary>Collects absolute segments in local coordinates and writes them,
  /// transformed, into a TPathData.</summary>
  TPathBuilder = record
    Target: TPathData;
    M: TAffine;
    Count: Integer;
    /// <summary>A stroke: an M does not close the subpath before it (only Z
    /// does), so open subpaths stay open.</summary>
    KeepOpen: Boolean;
    procedure MoveTo(const P: TPointF);
    procedure LineTo(const P: TPointF);
    procedure CurveTo(const C1, C2, P: TPointF);
    procedure Close;
  end;

procedure TPathBuilder.MoveTo(const P: TPointF);
begin
  Target.MoveTo(M.Apply(P));
  Inc(Count);
end;

procedure TPathBuilder.LineTo(const P: TPointF);
begin
  Target.LineTo(M.Apply(P));
  Inc(Count);
end;

procedure TPathBuilder.CurveTo(const C1, C2, P: TPointF);
begin
  Target.CurveTo(M.Apply(C1), M.Apply(C2), M.Apply(P));
  Inc(Count);
end;

procedure TPathBuilder.Close;
begin
  Target.ClosePath;
end;

/// <summary>Appends an elliptical arc (SVG endpoint parameterization, spec
/// appendix F.6) from P0 to P1 as cubic curves of at most 90 degrees.</summary>
procedure AddArc(var B: TPathBuilder; const P0: TPointF; ARx, ARy, AAngle: Double;
  const ALarge, ASweep: Boolean; const P1: TPointF);
var
  Phi, CosPhi, SinPhi, Dx, Dy, X1p, Y1p, Lambda, Num, Den, Coef, Cxp, Cyp, Cx, Cy: Double;
  Theta1, DTheta, Seg, T, Alpha, A0, A1: Double;
  N, K: Integer;

  function VecAngle(const Ux, Uy, Vx, Vy: Double): Double;
  begin
    Result := ArcTan2(Ux * Vy - Uy * Vx, Ux * Vx + Uy * Vy);
  end;

  function PointAt(const AA: Double): TPointF;
  begin
    Result.X := Cx + ARx * Cos(AA) * CosPhi - ARy * Sin(AA) * SinPhi;
    Result.Y := Cy + ARx * Cos(AA) * SinPhi + ARy * Sin(AA) * CosPhi;
  end;

  function DerivAt(const AA: Double): TPointF;
  begin
    Result.X := -ARx * Sin(AA) * CosPhi - ARy * Cos(AA) * SinPhi;
    Result.Y := -ARx * Sin(AA) * SinPhi + ARy * Cos(AA) * CosPhi;
  end;

var
  Q0, Q1, D0, D1: TPointF;
begin
  if SameValue(P0.X, P1.X) and SameValue(P0.Y, P1.Y) then
    Exit;
  ARx := Abs(ARx);
  ARy := Abs(ARy);
  if (ARx = 0) or (ARy = 0) then
  begin
    B.LineTo(P1);
    Exit;
  end;
  Phi := DegToRad(AAngle);
  CosPhi := Cos(Phi);
  SinPhi := Sin(Phi);
  Dx := (P0.X - P1.X) / 2;
  Dy := (P0.Y - P1.Y) / 2;
  X1p := CosPhi * Dx + SinPhi * Dy;
  Y1p := -SinPhi * Dx + CosPhi * Dy;
  // Radii too small for the two points are scaled up (F.6.6).
  Lambda := Sqr(X1p) / Sqr(ARx) + Sqr(Y1p) / Sqr(ARy);
  if Lambda > 1 then
  begin
    ARx := ARx * Sqrt(Lambda);
    ARy := ARy * Sqrt(Lambda);
  end;
  Num := Sqr(ARx) * Sqr(ARy) - Sqr(ARx) * Sqr(Y1p) - Sqr(ARy) * Sqr(X1p);
  Den := Sqr(ARx) * Sqr(Y1p) + Sqr(ARy) * Sqr(X1p);
  if (Num <= 0) or (Den = 0) then
    Coef := 0
  else
    Coef := Sqrt(Num / Den);
  if ALarge = ASweep then
    Coef := -Coef;
  Cxp := Coef * ARx * Y1p / ARy;
  Cyp := -Coef * ARy * X1p / ARx;
  Cx := CosPhi * Cxp - SinPhi * Cyp + (P0.X + P1.X) / 2;
  Cy := SinPhi * Cxp + CosPhi * Cyp + (P0.Y + P1.Y) / 2;
  Theta1 := VecAngle(1, 0, (X1p - Cxp) / ARx, (Y1p - Cyp) / ARy);
  DTheta := VecAngle((X1p - Cxp) / ARx, (Y1p - Cyp) / ARy, (-X1p - Cxp) / ARx, (-Y1p - Cyp) / ARy);
  if not ASweep and (DTheta > 0) then
    DTheta := DTheta - 2 * Pi
  else if ASweep and (DTheta < 0) then
    DTheta := DTheta + 2 * Pi;
  N := Max(1, Ceil(Abs(DTheta) / (Pi / 2) - 1E-6));
  Seg := DTheta / N;
  T := 4 / 3 * Tan(Seg / 4);
  A0 := Theta1;
  for K := 1 to N do
  begin
    A1 := A0 + Seg;
    Q0 := PointAt(A0);
    Q1 := PointAt(A1);
    if K = N then
      Q1 := P1;
    D0 := DerivAt(A0);
    D1 := DerivAt(A1);
    Alpha := T;
    B.CurveTo(TPointF.Create(Q0.X + Alpha * D0.X, Q0.Y + Alpha * D0.Y),
      TPointF.Create(Q1.X - Alpha * D1.X, Q1.Y - Alpha * D1.Y), Q1);
    A0 := A1;
  end;
end;

/// <summary>Parses path data into B. False on a syntax error before any segment.</summary>
function ParsePathData(const AData: string; var B: TPathBuilder): Boolean;
var
  Sc: TNumberScanner;
  Cmd, Prev: Char;
  Cur, Start, Ctrl, P, C1, C2: TPointF;
  N: array[0..6] of Double;
  Large, Sweep, Rel, Open: Boolean;
  Before: Integer;

  function ReadN(const ACount: Integer): Boolean;
  var
    K: Integer;
  begin
    for K := 0 to ACount - 1 do
      if not Sc.ReadNumber(N[K]) then
        Exit(False);
    Result := True;
  end;

  function Pt(const AX, AY: Double): TPointF;
  begin
    if Rel then
      Result := TPointF.Create(Cur.X + AX, Cur.Y + AY)
    else
      Result := TPointF.Create(AX, AY);
  end;

  function Reflect: TPointF;
  begin
    Result := TPointF.Create(2 * Cur.X - Ctrl.X, 2 * Cur.Y - Ctrl.Y);
  end;

  procedure EnsureOpen;
  begin
    // A drawing command after Z starts a new subpath at the start point.
    if not Open then
    begin
      B.MoveTo(Cur);
      Open := True;
    end;
  end;

begin
  Sc.Init(AData);
  Cur := TPointF.Zero;
  Start := TPointF.Zero;
  Ctrl := TPointF.Zero;
  Prev := ' ';
  Cmd := ' ';
  Open := False;
  Before := B.Count;
  Result := True;
  while not Sc.AtEnd do
  begin
    if CharInSet(Sc.PeekChar, ['A'..'Z', 'a'..'z']) then
    begin
      Cmd := Sc.S[Sc.I];
      Inc(Sc.I);
    end
    else if (Cmd = ' ') or not Sc.AtNumber then
      // Garbage: keep what was read so far.
      Exit(B.Count > Before)
    else if CharInSet(Cmd, ['Z', 'z']) then
      Exit(B.Count > Before);
    Rel := CharInSet(Cmd, ['a'..'z']);
    if not CharInSet(UpCase(Cmd), ['M', 'Z']) then
      EnsureOpen;
    case UpCase(Cmd) of
      'M':
        begin
          if not ReadN(2) then
            Break;
          if Open and not B.KeepOpen then
            B.Close;
          Cur := Pt(N[0], N[1]);
          Start := Cur;
          B.MoveTo(Cur);
          Open := True;
          // The pairs after the first one are line-to commands.
          if Rel then
            Cmd := 'l'
          else
            Cmd := 'L';
          Ctrl := Cur;
          Prev := 'M';
          Continue;
        end;
      'L':
        begin
          if not ReadN(2) then
            Break;
          Cur := Pt(N[0], N[1]);
          B.LineTo(Cur);
        end;
      'H':
        begin
          if not ReadN(1) then
            Break;
          if Rel then
            Cur.X := Cur.X + N[0]
          else
            Cur.X := N[0];
          B.LineTo(Cur);
        end;
      'V':
        begin
          if not ReadN(1) then
            Break;
          if Rel then
            Cur.Y := Cur.Y + N[0]
          else
            Cur.Y := N[0];
          B.LineTo(Cur);
        end;
      'C':
        begin
          if not ReadN(6) then
            Break;
          C1 := Pt(N[0], N[1]);
          C2 := Pt(N[2], N[3]);
          P := Pt(N[4], N[5]);
          B.CurveTo(C1, C2, P);
          Ctrl := C2;
          Cur := P;
          Prev := 'C';
          Continue;
        end;
      'S':
        begin
          if not ReadN(4) then
            Break;
          if CharInSet(Prev, ['C', 'S']) then
            C1 := Reflect
          else
            C1 := Cur;
          C2 := Pt(N[0], N[1]);
          P := Pt(N[2], N[3]);
          B.CurveTo(C1, C2, P);
          Ctrl := C2;
          Cur := P;
          Prev := 'S';
          Continue;
        end;
      'Q', 'T':
        begin
          if UpCase(Cmd) = 'Q' then
          begin
            if not ReadN(4) then
              Break;
            Ctrl := Pt(N[0], N[1]);
            P := Pt(N[2], N[3]);
          end
          else
          begin
            if not ReadN(2) then
              Break;
            if CharInSet(Prev, ['Q', 'T']) then
              Ctrl := Reflect
            else
              Ctrl := Cur;
            P := Pt(N[0], N[1]);
          end;
          // Quadratic to cubic: the control points at 2/3 toward the quadratic one.
          B.CurveTo(TPointF.Create(Cur.X + 2 / 3 * (Ctrl.X - Cur.X), Cur.Y + 2 / 3 * (Ctrl.Y - Cur.Y)),
            TPointF.Create(P.X + 2 / 3 * (Ctrl.X - P.X), P.Y + 2 / 3 * (Ctrl.Y - P.Y)), P);
          Cur := P;
          Prev := UpCase(Cmd);
          Continue;
        end;
      'A':
        begin
          if not (Sc.ReadNumber(N[0]) and Sc.ReadNumber(N[1]) and Sc.ReadNumber(N[2]) and
            Sc.ReadFlag(Large) and Sc.ReadFlag(Sweep) and Sc.ReadNumber(N[3]) and Sc.ReadNumber(N[4])) then
            Break;
          P := Pt(N[3], N[4]);
          AddArc(B, Cur, N[0], N[1], N[2], Large, Sweep, P);
          Cur := P;
        end;
      'Z':
        begin
          if Open then
            B.Close;
          Open := False;
          Cur := Start;
          // A new command letter must follow; numbers after Z are an error.
          Prev := 'Z';
          Ctrl := Cur;
          Continue;
        end;
    else
      // Unknown command letter.
      Exit(B.Count > Before);
    end;
    Prev := UpCase(Cmd);
    Ctrl := Cur;
  end;
  Result := Result and ((B.Count > Before) or (Trim(AData) = ''));
end;

{ --- Shapes ---------------------------------------------------------------- }

procedure AddEllipse(var B: TPathBuilder; const Cx, Cy, Rx, Ry: Double);
const
  K = 0.5522847498;
begin
  if (Rx <= 0) or (Ry <= 0) then
    Exit;
  B.MoveTo(TPointF.Create(Cx + Rx, Cy));
  B.CurveTo(TPointF.Create(Cx + Rx, Cy + K * Ry), TPointF.Create(Cx + K * Rx, Cy + Ry), TPointF.Create(Cx, Cy + Ry));
  B.CurveTo(TPointF.Create(Cx - K * Rx, Cy + Ry), TPointF.Create(Cx - Rx, Cy + K * Ry), TPointF.Create(Cx - Rx, Cy));
  B.CurveTo(TPointF.Create(Cx - Rx, Cy - K * Ry), TPointF.Create(Cx - K * Rx, Cy - Ry), TPointF.Create(Cx, Cy - Ry));
  B.CurveTo(TPointF.Create(Cx + K * Rx, Cy - Ry), TPointF.Create(Cx + Rx, Cy - K * Ry), TPointF.Create(Cx + Rx, Cy));
  B.Close;
end;

procedure AddRect(var B: TPathBuilder; const X, Y, W, H: Double; Rx, Ry: Double);
begin
  if (W <= 0) or (H <= 0) then
    Exit;
  // rx / ry: a missing one takes the other, both are limited to half the side.
  if (Rx < 0) and (Ry < 0) then
  begin
    Rx := 0;
    Ry := 0;
  end
  else if Rx < 0 then
    Rx := Ry
  else if Ry < 0 then
    Ry := Rx;
  Rx := Min(Rx, W / 2);
  Ry := Min(Ry, H / 2);
  if (Rx <= 0) or (Ry <= 0) then
  begin
    B.MoveTo(TPointF.Create(X, Y));
    B.LineTo(TPointF.Create(X + W, Y));
    B.LineTo(TPointF.Create(X + W, Y + H));
    B.LineTo(TPointF.Create(X, Y + H));
    B.Close;
    Exit;
  end;
  B.MoveTo(TPointF.Create(X + Rx, Y));
  B.LineTo(TPointF.Create(X + W - Rx, Y));
  AddArc(B, TPointF.Create(X + W - Rx, Y), Rx, Ry, 0, False, True, TPointF.Create(X + W, Y + Ry));
  B.LineTo(TPointF.Create(X + W, Y + H - Ry));
  AddArc(B, TPointF.Create(X + W, Y + H - Ry), Rx, Ry, 0, False, True, TPointF.Create(X + W - Rx, Y + H));
  B.LineTo(TPointF.Create(X + Rx, Y + H));
  AddArc(B, TPointF.Create(X + Rx, Y + H), Rx, Ry, 0, False, True, TPointF.Create(X, Y + H - Ry));
  B.LineTo(TPointF.Create(X, Y + Ry));
  AddArc(B, TPointF.Create(X, Y + Ry), Rx, Ry, 0, False, True, TPointF.Create(X + Rx, Y));
  B.Close;
end;

procedure AddPoints(var B: TPathBuilder; const APoints: string; const AClose: Boolean);
var
  Sc: TNumberScanner;
  X, Y: Double;
  First: Boolean;
begin
  Sc.Init(APoints);
  First := True;
  while Sc.ReadNumber(X) and Sc.ReadNumber(Y) do
  begin
    if First then
      B.MoveTo(TPointF.Create(X, Y))
    else
      B.LineTo(TPointF.Create(X, Y));
    First := False;
  end;
  // A filled polyline is closed by the fill, like a polygon; a stroked one
  // stays open.
  if AClose and not First then
    B.Close;
end;

{ --- Transforms ------------------------------------------------------------ }

function ParseTransform(const AText: string): TAffine;
var
  P, Open, Close: Integer;
  Name: string;
  Sc: TNumberScanner;
  V: array[0..5] of Double;
  N: Integer;
  T: TAffine;
  Rad: Double;
begin
  Result := TAffine.Identity;
  P := 1;
  while P <= Length(AText) do
  begin
    Open := Pos('(', AText, P);
    if Open = 0 then
      Break;
    Close := Pos(')', AText, Open);
    if Close = 0 then
      Break;
    Name := LowerCase(Trim(StringReplace(Copy(AText, P, Open - P), ',', '', [rfReplaceAll])));
    Sc.Init(Copy(AText, Open + 1, Close - Open - 1));
    N := 0;
    while (N < 6) and Sc.ReadNumber(V[N]) do
      Inc(N);
    T := TAffine.Identity;
    if (Name = 'matrix') and (N = 6) then
      T := TAffine.Make(V[0], V[1], V[2], V[3], V[4], V[5])
    else if (Name = 'translate') and (N >= 1) then
    begin
      if N = 1 then
        V[1] := 0;
      T := TAffine.Make(1, 0, 0, 1, V[0], V[1]);
    end
    else if (Name = 'scale') and (N >= 1) then
    begin
      if N = 1 then
        V[1] := V[0];
      T := TAffine.Make(V[0], 0, 0, V[1], 0, 0);
    end
    else if (Name = 'rotate') and (N >= 1) then
    begin
      Rad := DegToRad(V[0]);
      T := TAffine.Make(Cos(Rad), Sin(Rad), -Sin(Rad), Cos(Rad), 0, 0);
      if N >= 3 then
        T := TAffine.Make(1, 0, 0, 1, V[1], V[2]).Compose(T).Compose(TAffine.Make(1, 0, 0, 1, -V[1], -V[2]));
    end
    else if (Name = 'skewx') and (N >= 1) then
      T := TAffine.Make(1, 0, Tan(DegToRad(V[0])), 1, 0, 0)
    else if (Name = 'skewy') and (N >= 1) then
      T := TAffine.Make(1, Tan(DegToRad(V[0])), 0, 1, 0, 0);
    // "A B": B is applied first.
    Result := Result.Compose(T);
    P := Close + 1;
  end;
end;

{ --- Tags ------------------------------------------------------------------ }

type
  TTag = record
    Name: string;       // lower case, without namespace prefix
    Closing: Boolean;   // </name>
    SelfClosing: Boolean;
    Attrs: TArray<TPair<string, string>>;
    function Attr(const AName: string): string;
    function HasAttr(const AName: string): Boolean;
    function Num(const AName: string; const ADefault: Double): Double;
    /// <summary>A presentation attribute, also taken from style="name: value".</summary>
    function Style(const AName: string): string;
  end;

function TTag.Attr(const AName: string): string;
var
  P: TPair<string, string>;
begin
  for P in Attrs do
    if P.Key = AName then
      Exit(P.Value);
  Result := '';
end;

function TTag.HasAttr(const AName: string): Boolean;
var
  P: TPair<string, string>;
begin
  for P in Attrs do
    if P.Key = AName then
      Exit(True);
  Result := False;
end;

function TTag.Num(const AName: string; const ADefault: Double): Double;
var
  Sc: TNumberScanner;
begin
  if not HasAttr(AName) then
    Exit(ADefault);
  Sc.Init(Attr(AName));
  if not Sc.ReadNumber(Result) then
    Result := ADefault;
end;

function TTag.Style(const AName: string): string;
var
  Parts: TArray<string>;
  Part: string;
  Colon: Integer;
begin
  Result := '';
  Parts := Attr('style').Split([';']);
  for Part in Parts do
  begin
    Colon := Pos(':', Part);
    if (Colon > 0) and SameText(Trim(Copy(Part, 1, Colon - 1)), AName) then
      Exit(LowerCase(Trim(Copy(Part, Colon + 1, MaxInt))));
  end;
  if HasAttr(AName) then
    Result := LowerCase(Trim(Attr(AName)));
end;

function XmlUnescape(const S: string): string;
begin
  Result := S;
  if Pos('&', Result) = 0 then
    Exit;
  Result := StringReplace(Result, '&lt;', '<', [rfReplaceAll]);
  Result := StringReplace(Result, '&gt;', '>', [rfReplaceAll]);
  Result := StringReplace(Result, '&quot;', '"', [rfReplaceAll]);
  Result := StringReplace(Result, '&apos;', '''', [rfReplaceAll]);
  Result := StringReplace(Result, '&amp;', '&', [rfReplaceAll]);
end;

/// <summary>Reads the tag that starts at S[I] = '<'; I ends after '>'.
/// False for comments, declarations and processing instructions (skipped).</summary>
function ReadTag(const S: string; var I: Integer; out ATag: TTag): Boolean;
var
  J, NameStart: Integer;
  Key, Value: string;
  Quote: Char;
  Colon: Integer;
begin
  Result := False;
  ATag := Default(TTag);
  if Copy(S, I, 4) = '<!--' then
  begin
    J := Pos('-->', S, I + 4);
    if J = 0 then
      I := Length(S) + 1
    else
      I := J + 3;
    Exit;
  end;
  if (I + 1 <= Length(S)) and CharInSet(S[I + 1], ['!', '?']) then
  begin
    if Copy(S, I, 9) = '<![CDATA[' then
      J := Pos(']]>', S, I)
    else
      J := Pos('>', S, I);
    if J = 0 then
      I := Length(S) + 1
    else
      I := J + IfThen(Copy(S, I, 9) = '<![CDATA[', 3, 1);
    Exit;
  end;
  Inc(I);
  if (I <= Length(S)) and (S[I] = '/') then
  begin
    ATag.Closing := True;
    Inc(I);
  end;
  NameStart := I;
  while (I <= Length(S)) and not CharInSet(S[I], [' ', #9, #10, #13, '/', '>']) do
    Inc(I);
  ATag.Name := LowerCase(Copy(S, NameStart, I - NameStart));
  Colon := Pos(':', ATag.Name);
  if Colon > 0 then
    ATag.Name := Copy(ATag.Name, Colon + 1, MaxInt);
  while I <= Length(S) do
  begin
    while (I <= Length(S)) and CharInSet(S[I], [' ', #9, #10, #13]) do
      Inc(I);
    if I > Length(S) then
      Break;
    if S[I] = '>' then
    begin
      Inc(I);
      Break;
    end;
    if (S[I] = '/') then
    begin
      ATag.SelfClosing := True;
      Inc(I);
      Continue;
    end;
    NameStart := I;
    while (I <= Length(S)) and not CharInSet(S[I], ['=', ' ', #9, #10, #13, '/', '>']) do
      Inc(I);
    Key := LowerCase(Copy(S, NameStart, I - NameStart));
    Value := '';
    while (I <= Length(S)) and CharInSet(S[I], [' ', #9, #10, #13]) do
      Inc(I);
    if (I <= Length(S)) and (S[I] = '=') then
    begin
      Inc(I);
      while (I <= Length(S)) and CharInSet(S[I], [' ', #9, #10, #13]) do
        Inc(I);
      if (I <= Length(S)) and CharInSet(S[I], ['"', '''']) then
      begin
        Quote := S[I];
        Inc(I);
        J := Pos(Quote, S, I);
        if J = 0 then
          J := Length(S) + 1;
        Value := Copy(S, I, J - I);
        I := J + 1;
      end
      else
      begin
        NameStart := I;
        while (I <= Length(S)) and not CharInSet(S[I], [' ', #9, #10, #13, '>']) do
          Inc(I);
        Value := Copy(S, NameStart, I - NameStart);
      end;
    end;
    if Key <> '' then
      ATag.Attrs := ATag.Attrs + [TPair<string, string>.Create(Key, XmlUnescape(Value))];
  end;
  Result := ATag.Name <> '';
end;

{ --- Paint state ----------------------------------------------------------- }

type
  /// <summary>The inherited presentation attributes that matter for an icon.</summary>
  TPaintState = record
    /// <summary>fill="none" (or display="none") on an enclosing element.</summary>
    FillNone: Boolean;
    Fill: string;         // '' = black (the SVG default)
    Stroke: string;       // '' = none (the SVG default)
    StrokeWidth: Double;  // 1 by default
    LineCap: string;      // butt / round / square
    LineJoin: string;     // miter / round / bevel (miter-clip, arcs = miter)
    MiterLimit: Double;   // 4 by default
    class function Initial: TPaintState; static;
    /// <summary>The state inside ATag (its attributes and style override).</summary>
    function Inherit(const ATag: TTag): TPaintState;
    function HasStroke: Boolean;
  end;

class function TPaintState.Initial: TPaintState;
begin
  Result := Default(TPaintState);
  Result.StrokeWidth := 1;
  Result.LineCap := 'butt';
  Result.LineJoin := 'miter';
  Result.MiterLimit := 4;
end;

function StyleNumber(const ATag: TTag; const AName: string; const ADefault: Double): Double;
var
  Sc: TNumberScanner;
  S: string;
begin
  S := ATag.Style(AName);
  if S = '' then
    Exit(ADefault);
  Sc.Init(S);
  if not Sc.ReadNumber(Result) then
    Result := ADefault;
end;

function TPaintState.Inherit(const ATag: TTag): TPaintState;
var
  S: string;
begin
  Result := Self;
  S := ATag.Style('fill');
  if (ATag.Style('display') = 'none') or (S = 'none') then
    Result.FillNone := True
  else if S <> '' then
  begin
    Result.FillNone := False;
    if S <> 'inherit' then
      Result.Fill := S;
  end;
  S := ATag.Style('stroke');
  if S <> '' then
  begin
    if (S = 'none') or (S = 'transparent') then
      Result.Stroke := ''
    else
      Result.Stroke := S;
  end;
  Result.StrokeWidth := StyleNumber(ATag, 'stroke-width', Result.StrokeWidth);
  S := ATag.Style('stroke-linecap');
  if S <> '' then
    Result.LineCap := S;
  S := ATag.Style('stroke-linejoin');
  if S <> '' then
    Result.LineJoin := S;
  Result.MiterLimit := StyleNumber(ATag, 'stroke-miterlimit', Result.MiterLimit);
  if ATag.Style('stroke-opacity') = '0' then
    Result.Stroke := '';
end;

function TPaintState.HasStroke: Boolean;
begin
  Result := (Stroke <> '') and (StrokeWidth > 0);
end;

{ --- Colors (two-tone import) ---------------------------------------------- }

type
  TNamedColor = record
    Name: string;
    RGB: Cardinal;
  end;

const
  /// <summary>The CSS named colors an icon set uses; the achromatic ones
  /// (black, white, gray, silver...) are not listed, they are foreground.</summary>
  NamedColors: array[0..47] of TNamedColor = (
    (Name: 'red'; RGB: $FF0000), (Name: 'green'; RGB: $008000), (Name: 'blue'; RGB: $0000FF),
    (Name: 'yellow'; RGB: $FFFF00), (Name: 'orange'; RGB: $FFA500), (Name: 'purple'; RGB: $800080),
    (Name: 'cyan'; RGB: $00FFFF), (Name: 'aqua'; RGB: $00FFFF), (Name: 'magenta'; RGB: $FF00FF),
    (Name: 'fuchsia'; RGB: $FF00FF), (Name: 'lime'; RGB: $00FF00), (Name: 'navy'; RGB: $000080),
    (Name: 'teal'; RGB: $008080), (Name: 'olive'; RGB: $808000), (Name: 'maroon'; RGB: $800000),
    (Name: 'pink'; RGB: $FFC0CB), (Name: 'brown'; RGB: $A52A2A), (Name: 'gold'; RGB: $FFD700),
    (Name: 'indigo'; RGB: $4B0082), (Name: 'violet'; RGB: $EE82EE), (Name: 'crimson'; RGB: $DC143C),
    (Name: 'coral'; RGB: $FF7F50), (Name: 'tomato'; RGB: $FF6347), (Name: 'orangered'; RGB: $FF4500),
    (Name: 'darkorange'; RGB: $FF8C00), (Name: 'dodgerblue'; RGB: $1E90FF), (Name: 'royalblue'; RGB: $4169E1),
    (Name: 'steelblue'; RGB: $4682B4), (Name: 'deepskyblue'; RGB: $00BFFF), (Name: 'skyblue'; RGB: $87CEEB),
    (Name: 'cornflowerblue'; RGB: $6495ED), (Name: 'mediumblue'; RGB: $0000CD), (Name: 'darkblue'; RGB: $00008B),
    (Name: 'seagreen'; RGB: $2E8B57), (Name: 'forestgreen'; RGB: $228B22), (Name: 'limegreen'; RGB: $32CD32),
    (Name: 'darkgreen'; RGB: $006400), (Name: 'mediumseagreen'; RGB: $3CB371), (Name: 'darkred'; RGB: $8B0000),
    (Name: 'firebrick'; RGB: $B22222), (Name: 'goldenrod'; RGB: $DAA520), (Name: 'chocolate'; RGB: $D2691E),
    (Name: 'turquoise'; RGB: $40E0D0), (Name: 'darkcyan'; RGB: $008B8B), (Name: 'orchid'; RGB: $DA70D6),
    (Name: 'darkviolet'; RGB: $9400D3), (Name: 'hotpink'; RGB: $FF69B4), (Name: 'deeppink'; RGB: $FF1493));

  /// <summary>Smallest difference between the largest and the smallest RGB
  /// channel (0..255) of a chromatic color; grays and near grays stay below.</summary>
  AccentMinChroma = 40;

function ParseSvgColor(const AValue: string; out R, G, B: Integer): Boolean;
var
  S, Inner: string;
  Parts: TArray<string>;
  V: array[0..2] of Double;
  I, Open, Close: Integer;
  Sc: TNumberScanner;
  H, Sat, L, C, X, M, Hp: Double;
  N: Cardinal;

  function Hex(const AText: string; out AValue: Cardinal): Boolean;
  var
    K: Integer;
    D: Integer;
  begin
    AValue := 0;
    Result := AText <> '';
    for K := 1 to Length(AText) do
    begin
      case AText[K] of
        '0'..'9': D := Ord(AText[K]) - Ord('0');
        'a'..'f': D := Ord(AText[K]) - Ord('a') + 10;
      else
        Exit(False);
      end;
      AValue := AValue * 16 + Cardinal(D);
    end;
  end;

begin
  R := 0;
  G := 0;
  B := 0;
  Result := False;
  S := LowerCase(Trim(AValue));
  // "#123 icc-color(...)" and similar: the first token.
  if Pos(' ', S) > 0 then
    S := Copy(S, 1, Pos(' ', S) - 1);
  if S = '' then
    Exit;
  if S[1] = '#' then
  begin
    S := Copy(S, 2, MaxInt);
    if (Length(S) = 3) or (Length(S) = 4) then
    begin
      if not Hex(Copy(S, 1, 3), N) then
        Exit;
      R := ((N shr 8) and $F) * 17;
      G := ((N shr 4) and $F) * 17;
      B := (N and $F) * 17;
      Exit(True);
    end;
    if (Length(S) = 6) or (Length(S) = 8) then
    begin
      if not Hex(Copy(S, 1, 6), N) then
        Exit;
      R := (N shr 16) and $FF;
      G := (N shr 8) and $FF;
      B := N and $FF;
      Exit(True);
    end;
    Exit;
  end;
  Open := Pos('(', S);
  if Open > 0 then
  begin
    Close := Pos(')', S, Open);
    if Close = 0 then
      Close := Length(S) + 1;
    Inner := Copy(S, Open + 1, Close - Open - 1);
    // "rgb(1 2 3 / 50%)": the alpha after the slash does not matter.
    if Pos('/', Inner) > 0 then
      Inner := Copy(Inner, 1, Pos('/', Inner) - 1);
    Parts := Inner.Split([',', ' '], TStringSplitOptions.ExcludeEmpty);
    if Length(Parts) < 3 then
      Exit;
    for I := 0 to 2 do
    begin
      Sc.Init(Parts[I]);
      if not Sc.ReadNumber(V[I]) then
        Exit;
      if (Pos('%', Parts[I]) > 0) and S.StartsWith('rgb') then
        V[I] := V[I] * 255 / 100;
    end;
    if S.StartsWith('rgb') then
    begin
      R := EnsureRange(Round(V[0]), 0, 255);
      G := EnsureRange(Round(V[1]), 0, 255);
      B := EnsureRange(Round(V[2]), 0, 255);
      Exit(True);
    end;
    if S.StartsWith('hsl') then
    begin
      H := V[0] - 360 * Floor(V[0] / 360);
      Sat := EnsureRange(V[1] / 100, 0, 1);
      L := EnsureRange(V[2] / 100, 0, 1);
      C := (1 - Abs(2 * L - 1)) * Sat;
      Hp := H / 60;
      X := C * (1 - Abs(Hp - 2 * Floor(Hp / 2) - 1));
      M := L - C / 2;
      case Trunc(Hp) of
        0: begin V[0] := C; V[1] := X; V[2] := 0; end;
        1: begin V[0] := X; V[1] := C; V[2] := 0; end;
        2: begin V[0] := 0; V[1] := C; V[2] := X; end;
        3: begin V[0] := 0; V[1] := X; V[2] := C; end;
        4: begin V[0] := X; V[1] := 0; V[2] := C; end;
      else
        begin V[0] := C; V[1] := 0; V[2] := X; end;
      end;
      R := EnsureRange(Round((V[0] + M) * 255), 0, 255);
      G := EnsureRange(Round((V[1] + M) * 255), 0, 255);
      B := EnsureRange(Round((V[2] + M) * 255), 0, 255);
      Exit(True);
    end;
    Exit;
  end;
  for I := Low(NamedColors) to High(NamedColors) do
    if NamedColors[I].Name = S then
    begin
      R := (NamedColors[I].RGB shr 16) and $FF;
      G := (NamedColors[I].RGB shr 8) and $FF;
      B := NamedColors[I].RGB and $FF;
      Exit(True);
    end;
end;

function IsSvgAccentPaint(const AValue: string): Boolean;
var
  R, G, B: Integer;
begin
  // none, currentColor, inherit, url(#gradient), the achromatic names and
  // anything unknown parse to no color or to a gray: foreground.
  Result := ParseSvgColor(AValue, R, G, B) and
    (Max(R, Max(G, B)) - Min(R, Min(G, B)) >= AccentMinChroma);
end;

{ --- Stroke outlines (Direct2D) -------------------------------------------- }

{$IFDEF MSWINDOWS}
{$POINTERMATH ON}

type
  /// <summary>Writes the figures Direct2D produces into a TPathData.</summary>
  TPathDataSink = class(TInterfacedObject, ID2D1SimplifiedGeometrySink)
  private
    FPath: TPathData;
  public
    constructor Create(const APath: TPathData);
    procedure SetFillMode(fillMode: D2D1_FILL_MODE); stdcall;
    procedure SetSegmentFlags(vertexFlags: D2D1_PATH_SEGMENT); stdcall;
    procedure BeginFigure(startPoint: D2D1_POINT_2F; figureBegin: D2D1_FIGURE_BEGIN); stdcall;
    procedure AddLines(points: PD2D1Point2F; pointsCount: UINT); stdcall;
    procedure AddBeziers(beziers: PD2D1BezierSegment; beziersCount: UINT); stdcall;
    procedure EndFigure(figureEnd: D2D1_FIGURE_END); stdcall;
    function Close: HResult; stdcall;
  end;

constructor TPathDataSink.Create(const APath: TPathData);
begin
  inherited Create;
  FPath := APath;
end;

procedure TPathDataSink.SetFillMode(fillMode: D2D1_FILL_MODE);
begin
end;

procedure TPathDataSink.SetSegmentFlags(vertexFlags: D2D1_PATH_SEGMENT);
begin
end;

procedure TPathDataSink.BeginFigure(startPoint: D2D1_POINT_2F; figureBegin: D2D1_FIGURE_BEGIN);
begin
  FPath.MoveTo(TPointF.Create(startPoint.x, startPoint.y));
end;

procedure TPathDataSink.AddLines(points: PD2D1Point2F; pointsCount: UINT);
var
  I: Integer;
begin
  for I := 0 to Integer(pointsCount) - 1 do
    FPath.LineTo(TPointF.Create(points[I].x, points[I].y));
end;

procedure TPathDataSink.AddBeziers(beziers: PD2D1BezierSegment; beziersCount: UINT);
var
  I: Integer;
begin
  for I := 0 to Integer(beziersCount) - 1 do
    FPath.CurveTo(TPointF.Create(beziers[I].point1.x, beziers[I].point1.y),
      TPointF.Create(beziers[I].point2.x, beziers[I].point2.y),
      TPointF.Create(beziers[I].point3.x, beziers[I].point3.y));
end;

procedure TPathDataSink.EndFigure(figureEnd: D2D1_FIGURE_END);
begin
  FPath.ClosePath;
end;

function TPathDataSink.Close: HResult;
begin
  Result := S_OK;
end;

{$POINTERMATH OFF}

function D2DPoint(const P: TPointF): D2D1_POINT_2F;
begin
  Result.x := P.X;
  Result.y := P.Y;
end;

function D2DMatrix(const M: TAffine): TD2D1Matrix3x2F;
begin
  // Direct2D multiplies row vectors: x' = x _11 + y _21 + _31.
  Result._11 := M.A;
  Result._12 := M.B;
  Result._21 := M.C;
  Result._22 := M.D;
  Result._31 := M.E;
  Result._32 := M.F;
end;

/// <summary>APath as a Direct2D path geometry; open subpaths stay open.</summary>
function PathToGeometry(const AFactory: ID2D1Factory; const APath: TPathData;
  const AFillMode: D2D1_FILL_MODE): ID2D1PathGeometry;
var
  Sink: ID2D1GeometrySink;
  I: Integer;
  InFigure: Boolean;
  Start: TPointF;
  Bezier: D2D1_BEZIER_SEGMENT;
begin
  Result := nil;
  if Failed(AFactory.CreatePathGeometry(Result)) or Failed(Result.Open(Sink)) then
    Exit(nil);
  Sink.SetFillMode(AFillMode);
  InFigure := False;
  Start := TPointF.Zero;
  I := 0;
  while I < APath.Count do
  begin
    case APath.Points[I].Kind of
      TPathPointKind.MoveTo:
        begin
          if InFigure then
            Sink.EndFigure(D2D1_FIGURE_END_OPEN);
          Start := APath.Points[I].Point;
          Sink.BeginFigure(D2DPoint(Start), D2D1_FIGURE_BEGIN_FILLED);
          InFigure := True;
          Inc(I);
        end;
      TPathPointKind.LineTo:
        begin
          if not InFigure then
          begin
            Sink.BeginFigure(D2DPoint(Start), D2D1_FIGURE_BEGIN_FILLED);
            InFigure := True;
          end;
          Sink.AddLine(D2DPoint(APath.Points[I].Point));
          Inc(I);
        end;
      TPathPointKind.CurveTo:
        begin
          if not InFigure then
          begin
            Sink.BeginFigure(D2DPoint(Start), D2D1_FIGURE_BEGIN_FILLED);
            InFigure := True;
          end;
          if I + 2 < APath.Count then
          begin
            Bezier.point1 := D2DPoint(APath.Points[I].Point);
            Bezier.point2 := D2DPoint(APath.Points[I + 1].Point);
            Bezier.point3 := D2DPoint(APath.Points[I + 2].Point);
            Sink.AddBezier(Bezier);
          end;
          Inc(I, 3);
        end;
    else
      begin
        if InFigure then
          Sink.EndFigure(D2D1_FIGURE_END_CLOSED);
        InFigure := False;
        Inc(I);
      end;
    end;
  end;
  if InFigure then
    Sink.EndFigure(D2D1_FIGURE_END_OPEN);
  if Failed(Sink.Close) then
    Result := nil;
end;

type
  /// <summary>Turns the stroked shapes and the filled path into one filled
  /// outline without self-overlaps.</summary>
  TStrokeOutliner = class
  private
    FFactory: ID2D1Factory;
    FGeometries: TArray<ID2D1Geometry>;
    FTolerance: Single;
  public
    constructor Create(const ATolerance: Single);
    function Available: Boolean;
    /// <summary>Adds the outline of the stroke of ALocal (in the coordinates
    /// of the element, AMatrix maps them into the viewBox).</summary>
    function AddStroke(const ALocal: TPathData; const AMatrix: TAffine; const AState: TPaintState): Boolean;
    function HasStrokes: Boolean;
    /// <summary>Replaces APath (the filled shapes, even-odd) with the union of
    /// it and the strokes. False when Direct2D failed (APath is unchanged).</summary>
    function Merge(const APath: TPathData): Boolean;
  end;

constructor TStrokeOutliner.Create(const ATolerance: Single);
begin
  inherited Create;
  FTolerance := ATolerance;
  if Failed(D2D1CreateFactory(D2D1_FACTORY_TYPE_SINGLE_THREADED, IID_ID2D1Factory, nil, FFactory)) then
    FFactory := nil;
end;

function TStrokeOutliner.Available: Boolean;
begin
  Result := FFactory <> nil;
end;

function TStrokeOutliner.HasStrokes: Boolean;
begin
  Result := Length(FGeometries) > 0;
end;

function TStrokeOutliner.AddStroke(const ALocal: TPathData; const AMatrix: TAffine;
  const AState: TPaintState): Boolean;
var
  Source, Widened: ID2D1PathGeometry;
  Sink: ID2D1GeometrySink;
  Props: TD2D1StrokeStyleProperties;
  Style: ID2D1StrokeStyle;
begin
  Result := False;
  if (FFactory = nil) or ALocal.IsEmpty then
    Exit;
  Source := PathToGeometry(FFactory, ALocal, D2D1_FILL_MODE_WINDING);
  if Source = nil then
    Exit;
  if AState.LineCap = 'round' then
    Props.startCap := D2D1_CAP_STYLE_ROUND
  else if AState.LineCap = 'square' then
    Props.startCap := D2D1_CAP_STYLE_SQUARE
  else
    Props.startCap := D2D1_CAP_STYLE_FLAT;
  Props.endCap := Props.startCap;
  Props.dashCap := Props.startCap;
  if AState.LineJoin = 'round' then
    Props.lineJoin := D2D1_LINE_JOIN_ROUND
  else if AState.LineJoin = 'bevel' then
    Props.lineJoin := D2D1_LINE_JOIN_BEVEL
  else
    // SVG miter: beyond the miter limit the join is beveled.
    Props.lineJoin := D2D1_LINE_JOIN_MITER_OR_BEVEL;
  Props.miterLimit := Max(1, AState.MiterLimit);
  Props.dashStyle := D2D1_DASH_STYLE_SOLID;
  Props.dashOffset := 0;
  if Failed(FFactory.CreateStrokeStyle(Props, nil, 0, Style)) then
    Exit;
  if Failed(FFactory.CreatePathGeometry(Widened)) or Failed(Widened.Open(Sink)) then
    Exit;
  Sink.SetFillMode(D2D1_FILL_MODE_WINDING);
  // The width is in the coordinates of the element, the matrix scales it.
  if Failed(Source.Widen(AState.StrokeWidth, Style, D2DMatrix(AMatrix), FTolerance, Sink)) then
    Exit;
  if Failed(Sink.Close) then
    Exit;
  FGeometries := FGeometries + [ID2D1Geometry(Widened)];
  Result := True;
end;

function TStrokeOutliner.Merge(const APath: TPathData): Boolean;
var
  Fill, FillOutline: ID2D1PathGeometry;
  Sink: ID2D1GeometrySink;
  All: TArray<ID2D1Geometry>;
  Group: ID2D1GeometryGroup;
  Identity: TD2D1Matrix3x2F;
  Output: TPathData;
  OutSink: ID2D1SimplifiedGeometrySink;
begin
  Result := False;
  if (FFactory = nil) or not HasStrokes then
    Exit;
  Identity := D2DMatrix(TAffine.Identity);
  All := FGeometries;
  if not APath.IsEmpty then
  begin
    // The fills as FMX draws them (even-odd), first made free of overlaps so
    // the nonzero union below keeps their holes.
    Fill := PathToGeometry(FFactory, APath, D2D1_FILL_MODE_ALTERNATE);
    if (Fill = nil) or Failed(FFactory.CreatePathGeometry(FillOutline)) or
      Failed(FillOutline.Open(Sink)) then
      Exit;
    if Failed(Fill.Outline(Identity, FTolerance, Sink)) or Failed(Sink.Close) then
      Exit;
    All := [ID2D1Geometry(FillOutline)] + All;
  end;
  if Failed(FFactory.CreateGeometryGroup(D2D1_FILL_MODE_WINDING, @All[0], Length(All), Group)) then
    Exit;
  Output := TPathData.Create;
  try
    OutSink := TPathDataSink.Create(Output);
    if Failed(Group.Outline(Identity, FTolerance, OutSink)) then
      Exit;
    APath.Assign(Output);
  finally
    Output.Free;
  end;
  Result := True;
end;
{$ENDIF}

{ --- Public ---------------------------------------------------------------- }

function PathToSvgData(const APath: TPathData): string;
var
  Fmt: TFormatSettings;
  SB: TStringBuilder;
  I: Integer;
  Last: TPathPointKind;

  function N(const AValue: Single): string;
  begin
    Result := FormatFloat('0.####', AValue, Fmt);
    if Result = '-0' then
      Result := '0';
  end;

  function Pt(const P: TPointF): string;
  begin
    Result := N(P.X) + ' ' + N(P.Y);
  end;

begin
  Result := '';
  if (APath = nil) or (APath.Count = 0) then
    Exit;
  Fmt := TFormatSettings.Invariant;
  SB := TStringBuilder.Create;
  try
    I := 0;
    Last := TPathPointKind.Close;
    while I < APath.Count do
    begin
      if SB.Length > 0 then
        SB.Append(' ');
      case APath.Points[I].Kind of
        TPathPointKind.MoveTo:
          begin
            SB.Append('M').Append(Pt(APath.Points[I].Point));
            Inc(I);
          end;
        TPathPointKind.LineTo:
          begin
            if Last <> TPathPointKind.LineTo then
              SB.Append('L');
            SB.Append(Pt(APath.Points[I].Point));
            Inc(I);
          end;
        TPathPointKind.CurveTo:
          begin
            if Last <> TPathPointKind.CurveTo then
              SB.Append('C');
            SB.Append(Pt(APath.Points[I].Point));
            if I + 2 < APath.Count then
              SB.Append(' ').Append(Pt(APath.Points[I + 1].Point)).Append(' ').Append(Pt(APath.Points[I + 2].Point));
            Inc(I, 3);
          end;
      else
        begin
          SB.Append('Z');
          Inc(I);
        end;
      end;
      Last := APath.Points[Min(I, APath.Count) - 1].Kind;
    end;
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function ViewBoxToString(const AViewBox: TRectF): string;
var
  Fmt: TFormatSettings;
begin
  if (AViewBox.Width <= 0) or (AViewBox.Height <= 0) then
    Exit('');
  Fmt := TFormatSettings.Invariant;
  Result := Format('%s %s %s %s', [FloatToStr(AViewBox.Left, Fmt), FloatToStr(AViewBox.Top, Fmt),
    FloatToStr(AViewBox.Width, Fmt), FloatToStr(AViewBox.Height, Fmt)]);
end;

function TryStringToViewBox(const AText: string; out AViewBox: TRectF): Boolean;
var
  Sc: TNumberScanner;
  X, Y, W, H: Double;
begin
  AViewBox := TRectF.Empty;
  Sc.Init(AText);
  Result := Sc.ReadNumber(X) and Sc.ReadNumber(Y) and Sc.ReadNumber(W) and Sc.ReadNumber(H) and
    (W > 0) and (H > 0);
  if Result then
    AViewBox := TRectF.Create(X, Y, X + W, Y + H);
end;

function SvgPathDataToPath(const AData: string; const APath: TPathData): Boolean;
var
  B: TPathBuilder;
begin
  APath.Clear;
  B.Target := APath;
  B.M := TAffine.Identity;
  B.Count := 0;
  B.KeepOpen := False;
  Result := ParsePathData(AData, B);
end;

function SvgToPath(const ASvg: string; const APath: TPathData; out AInfo: TCWSFMXSvgInfo): Boolean;
begin
  Result := SvgToPath(ASvg, APath, nil, scmMonochrome, AInfo);
end;

function SvgToPath(const ASvg: string; const APath, AAccentPath: TPathData;
  const AMode: TCWSFMXSvgColorMode; out AInfo: TCWSFMXSvgInfo): Boolean;
const
  SkipContainers: array[0..10] of string = ('defs', 'clippath', 'mask', 'symbol', 'pattern',
    'marker', 'lineargradient', 'radialgradient', 'filter', 'style', 'metadata');
var
  I, SkipDepth, Before: Integer;
  Tag: TTag;
  Stack: TStack<TAffine>;
  StateStack: TStack<TPaintState>;
  Current: TAffine;
  State, Own: TPaintState;
  RootSeen, DoFill, DoStroke, Taken, TwoTone, ToAccent: Boolean;
  B, AccB: TPathBuilder;
  Rule: string;
  VB: TRectF;
  {$IFDEF MSWINDOWS}
  Outliner, AccentOutliner: TStrokeOutliner;
  Local: TPathData;
  LB: TPathBuilder;
  {$ENDIF}

  function IsSkipContainer(const AName: string): Boolean;
  var
    N: string;
  begin
    for N in SkipContainers do
      if N = AName then
        Exit(True);
    Result := False;
  end;

  function ElementMatrix: TAffine;
  begin
    if Tag.HasAttr('transform') then
      Result := Current.Compose(ParseTransform(Tag.Attr('transform')))
    else
      Result := Current;
  end;

  /// <summary>Adds the shape of Tag to AB; a filled polyline is closed.</summary>
  procedure AddShape(var AB: TPathBuilder; const AFilled: Boolean);
  begin
    if Tag.Name = 'path' then
      ParsePathData(Tag.Attr('d'), AB)
    else if Tag.Name = 'rect' then
      AddRect(AB, Tag.Num('x', 0), Tag.Num('y', 0), Tag.Num('width', 0), Tag.Num('height', 0),
        Tag.Num('rx', -1), Tag.Num('ry', -1))
    else if Tag.Name = 'circle' then
      AddEllipse(AB, Tag.Num('cx', 0), Tag.Num('cy', 0), Tag.Num('r', 0), Tag.Num('r', 0))
    else if Tag.Name = 'ellipse' then
      AddEllipse(AB, Tag.Num('cx', 0), Tag.Num('cy', 0), Tag.Num('rx', 0), Tag.Num('ry', 0))
    else if Tag.Name = 'line' then
    begin
      AB.MoveTo(TPointF.Create(Tag.Num('x1', 0), Tag.Num('y1', 0)));
      AB.LineTo(TPointF.Create(Tag.Num('x2', 0), Tag.Num('y2', 0)));
    end
    else
      AddPoints(AB, Tag.Attr('points'), AFilled or (Tag.Name = 'polygon'));
  end;

  {$IFDEF MSWINDOWS}
  function NewOutliner: TStrokeOutliner;
  begin
    // Tolerance in viewBox units: 1/2000 of the icon, ~0.01 for 24 x 24.
    if (AInfo.ViewBox.Width > 0) and (AInfo.ViewBox.Height > 0) then
      Result := TStrokeOutliner.Create(Max(AInfo.ViewBox.Width, AInfo.ViewBox.Height) / 2000)
    else
      Result := TStrokeOutliner.Create(0.01);
  end;
  {$ENDIF}

begin
  AInfo := Default(TCWSFMXSvgInfo);
  TwoTone := (AMode = scmTwoTone) and (AAccentPath <> nil);
  APath.Clear;
  if AAccentPath <> nil then
    AAccentPath.Clear;
  B.Target := APath;
  B.Count := 0;
  B.KeepOpen := False;
  AccB.Target := AAccentPath;
  AccB.Count := 0;
  AccB.KeepOpen := False;
  Stack := TStack<TAffine>.Create;
  StateStack := TStack<TPaintState>.Create;
  {$IFDEF MSWINDOWS}
  Outliner := nil;
  AccentOutliner := nil;
  Local := TPathData.Create;
  {$ENDIF}
  try
    Current := TAffine.Identity;
    State := TPaintState.Initial;
    SkipDepth := 0;
    RootSeen := False;
    I := 1;
    while I <= Length(ASvg) do
    begin
      if ASvg[I] <> '<' then
      begin
        Inc(I);
        Continue;
      end;
      if not ReadTag(ASvg, I, Tag) then
        Continue;
      // Containers whose content is never drawn directly.
      if IsSkipContainer(Tag.Name) then
      begin
        if Tag.Closing then
          Dec(SkipDepth)
        else if not Tag.SelfClosing then
          Inc(SkipDepth);
        Continue;
      end;
      if SkipDepth > 0 then
        Continue;
      if (Tag.Name = 'g') or (Tag.Name = 'svg') or (Tag.Name = 'a') then
      begin
        if Tag.Closing then
        begin
          if Stack.Count > 0 then
          begin
            Current := Stack.Pop;
            State := StateStack.Pop;
          end;
          Continue;
        end;
        if (Tag.Name = 'svg') and not RootSeen then
        begin
          RootSeen := True;
          if TryStringToViewBox(Tag.Attr('viewbox'), VB) then
            AInfo.ViewBox := VB
          else if (Tag.Num('width', 0) > 0) and (Tag.Num('height', 0) > 0) then
            AInfo.ViewBox := TRectF.Create(0, 0, Tag.Num('width', 0), Tag.Num('height', 0));
        end;
        if Tag.SelfClosing then
          Continue;
        Stack.Push(Current);
        StateStack.Push(State);
        Current := ElementMatrix;
        State := State.Inherit(Tag);
        Continue;
      end;
      if Tag.Closing then
        Continue;
      if (Tag.Name <> 'path') and (Tag.Name <> 'rect') and (Tag.Name <> 'circle') and
        (Tag.Name <> 'ellipse') and (Tag.Name <> 'polygon') and (Tag.Name <> 'polyline') and
        (Tag.Name <> 'line') then
      begin
        if (Tag.Name = 'use') or (Tag.Name = 'text') or (Tag.Name = 'image') then
          Inc(AInfo.SkippedCount);
        Continue;
      end;
      Own := State.Inherit(Tag);
      if Tag.Style('display') = 'none' then
      begin
        Inc(AInfo.SkippedCount);
        Continue;
      end;
      // A line has no area: only its stroke draws.
      DoFill := not Own.FillNone and (Tag.Name <> 'line');
      DoStroke := Own.HasStroke;
      {$IFNDEF MSWINDOWS}
      DoStroke := False;
      {$ENDIF}
      Taken := False;
      ToAccent := False;
      if DoFill then
      begin
        Rule := Tag.Style('fill-rule');
        if Rule <> 'evenodd' then
          AInfo.HasNonZeroFill := True;
        if TwoTone and IsSvgAccentPaint(Own.Fill) then
        begin
          AccB.M := ElementMatrix;
          Before := AccB.Count;
          AddShape(AccB, True);
          Taken := AccB.Count > Before;
          ToAccent := Taken;
        end
        else
        begin
          B.M := ElementMatrix;
          Before := B.Count;
          AddShape(B, True);
          Taken := B.Count > Before;
        end;
      end;
      {$IFDEF MSWINDOWS}
      if DoStroke then
      begin
        Local.Clear;
        LB.Target := Local;
        LB.M := TAffine.Identity;
        LB.Count := 0;
        LB.KeepOpen := True;
        AddShape(LB, False);
        if LB.Count > 0 then
          if TwoTone and IsSvgAccentPaint(Own.Stroke) then
          begin
            if AccentOutliner = nil then
              AccentOutliner := NewOutliner;
            if AccentOutliner.AddStroke(Local, ElementMatrix, Own) then
            begin
              Inc(AInfo.StrokeCount);
              Taken := True;
              ToAccent := True;
            end;
          end
          else
          begin
            if Outliner = nil then
              Outliner := NewOutliner;
            if Outliner.AddStroke(Local, ElementMatrix, Own) then
            begin
              Inc(AInfo.StrokeCount);
              Taken := True;
            end;
          end;
      end;
      {$ENDIF}
      if Taken then
        Inc(AInfo.ShapeCount)
      else
        Inc(AInfo.SkippedCount);
      if ToAccent then
        Inc(AInfo.AccentShapeCount);
    end;
    {$IFDEF MSWINDOWS}
    // Strokes and fills are merged per layer: the accent layer lies over the
    // foreground layer, it does not cut it.
    if (Outliner <> nil) and Outliner.HasStrokes then
      Outliner.Merge(APath);
    if (AccentOutliner <> nil) and AccentOutliner.HasStrokes then
      AccentOutliner.Merge(AAccentPath);
    {$ENDIF}
    // Only chromatic shapes: a one-color icon, drawn in the foreground color.
    if TwoTone and APath.IsEmpty and not AAccentPath.IsEmpty then
    begin
      APath.Assign(AAccentPath);
      AAccentPath.Clear;
      AInfo.AccentShapeCount := 0;
    end;
  finally
    {$IFDEF MSWINDOWS}
    AccentOutliner.Free;
    Outliner.Free;
    Local.Free;
    {$ENDIF}
    StateStack.Free;
    Stack.Free;
  end;
  Result := AInfo.ShapeCount > 0;
end;

function SvgFileToPath(const AFileName: string; const APath: TPathData; out AInfo: TCWSFMXSvgInfo): Boolean;
begin
  Result := SvgFileToPath(AFileName, APath, nil, scmMonochrome, AInfo);
end;

function SvgFileToPath(const AFileName: string; const APath, AAccentPath: TPathData;
  const AMode: TCWSFMXSvgColorMode; out AInfo: TCWSFMXSvgInfo): Boolean;
var
  Lines: TStringList;
begin
  Lines := TStringList.Create;
  try
    // Without a BOM the file is read as UTF-8, the encoding of SVG.
    Lines.LoadFromFile(AFileName, TEncoding.UTF8);
    Result := SvgToPath(Lines.Text, APath, AAccentPath, AMode, AInfo);
  finally
    Lines.Free;
  end;
end;

end.
