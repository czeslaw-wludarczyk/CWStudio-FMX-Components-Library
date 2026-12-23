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

unit CWSFMX.WinUI.Version;

{ Version of the library. The IDE splash screen and the Help > About box show
  it (CWSFMX.WinUI.Reg); an application can show it in its own About box.
  Keep it in sync with VerInfo in Packages\*.dproj, VerInfo in
  Demo\WinUI3Demo.dproj (Win32 and Win64) and the README version badge. }

interface

const
  CWSFMXVersionMajor = 1;
  CWSFMXVersionMinor = 0;
  CWSFMXVersionRelease = 28;
  CWSFMXVersionBuild = 0;

  { Major.Minor.Release }
  CWSFMXVersion = '1.0.28';
  { Major.Minor.Release.Build, as in VerInfo }
  CWSFMXVersionFull = '1.0.28.0';
  { Shown next to the icon on the splash screen and in the About box. }
  CWSFMXVersionLabel = 'V' + CWSFMXVersionFull;

  CWSFMXProductName = 'CWStudio FMX Components';
  { Name and version, e.g. 'CWStudio FMX Components 1.0.0'. }
  CWSFMXCaption = CWSFMXProductName + ' ' + CWSFMXVersion;

  CWSFMXCopyright = '© Czesław Włudarczyk';
  CWSFMXLicense = 'MIT';

implementation

end.
