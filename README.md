# CWStudio FMX Components Library

[![Version](https://img.shields.io/badge/version-1.0.29-0078D4)](Source/CWSFMX.WinUI.Version.pas)
[![RAD Studio 13](https://img.shields.io/badge/RAD%20Studio-13-E62431?logo=delphi&logoColor=white)](#installation-rad-studio-13)
![Platform: Windows](https://img.shields.io/badge/platform-Win32%20%7C%20Win64-lightgrey)
[![License: MIT with attribution](https://img.shields.io/badge/license-MIT%20with%20attribution-green)](LICENSE)
[![Video: YouTube](https://img.shields.io/badge/video-YouTube-FF0000?logo=youtube&logoColor=white)](https://youtu.be/SeDfsjH6dpA)
[![Website](https://img.shields.io/badge/website-CWStudio-6B4426.svg)](https://czeslaw-wludarczyk.github.io/)
[![Donate: PayPal](https://img.shields.io/badge/donate-PayPal-00457C.svg?logo=paypal)](https://paypal.me/czeslaw80)

FireMonkey components with the WinUI 3 / Windows 11 look. Every component class name starts with `TCWSFMX`.

**Website: [czeslaw-wludarczyk.github.io](https://czeslaw-wludarczyk.github.io/)** (component catalog, comparison with the VCL library, installation)

![The demo application with the Mica backdrop: home page, sorting a table, SectionProgress and the switch from the dark to the light theme](Docs/Images/demo.gif)

## Video

[![CWStudio FMX Components - WinUI 3 / Windows 11 controls for Delphi FireMonkey (video on YouTube)](https://img.youtube.com/vi/SeDfsjH6dpA/maxresdefault.jpg)](https://youtu.be/SeDfsjH6dpA)

A 2-minute tour of the components and the demo application: [watch on YouTube](https://youtu.be/SeDfsjH6dpA).

## Screenshots

The demo application (`Demo\WinUI3Demo.dproj`) on Windows 11 with the Mica backdrop, which takes its tint from the desktop wallpaper.

| Dark | Light |
| --- | --- |
| ![Home page, dark theme](Docs/Images/home-dark.png) | ![Home page, light theme](Docs/Images/home-light.png) |
| ![TCWSFMXSectionProgress: bar, pie, ring, bars and lines](Docs/Images/sections-dark.png) | ![TCWSFMXTableView with avatars, ratings, progress and buttons in cells](Docs/Images/tablecells-light.png) |
| ![TCWSFMXSettingsCard and TCWSFMXSettingsExpander](Docs/Images/settings-dark.png) | ![TCWSFMXContentDialog with a sign-in form](Docs/Images/dialog-light.png) |

## Installation (RAD Studio 13)

### One command: Install.bat

Requirements: RAD Studio installed (found through the registry, any folder or drive), the IDE closed, and the repository in any folder you like (a Git clone or a copy).

Run `Install.bat` (or `powershell -NoProfile -ExecutionPolicy Bypass -File Install.ps1`). The script:

1. stops if `bds.exe` is running (the BPL files would be locked and the IDE would overwrite the registry on exit),
2. builds `CWSFMXComponents` (runtime) and `dclCWSFMXComponents` (design time) for Win32 and Win64 with msbuild; the BPL and DCP files go to the default RAD Studio folders (read from the IDE settings),
3. saves a `.reg` backup of the affected keys (`%LOCALAPPDATA%\CWStudio\FMX-Installer\Backup`, the path is printed),
4. registers the design-time package for the 32-bit IDE (Known Packages) and the 64-bit IDE (Known Packages x64), with the description from the `.dpk`,
5. adds `<repo>\Lib\$(Platform)\Release` to the Library Path and `<repo>\Source` to the Browsing Path for Win32 and Win64. Inside the GetIt folder the paths are written as `$(BDSCatalogRepository)\...`, elsewhere as absolute paths. If you moved the repository, the entries of the old location are replaced.

Options: `-Uninstall` (removes exactly these registry entries, keeps all files), `-SkipBuild`, `-Config Debug` (Debug DCUs go to Debug DCU Path), `-BdsVersion 37.0` (default: 37.0, otherwise the newest installed). Running it again changes nothing (no duplicate paths).

### Manual installation

1. Open `CWSFMXComponents.groupproj`.
2. Build `CWSFMXComponents` (runtime) for Win32 and, if needed, Win64.
3. Right click `dclCWSFMXComponents` (design time, Win32) and choose **Install**.
4. Add the library sources to your project search path or to the global Library Path: `<repo>\Source`. Another option is the compiled units in `<repo>\Lib\$(Platform)\Release`.

After the install, the IDE shows **CWStudio FMX Components** with its version on the splash screen at startup and in **Help > About**. The logo is the CWStudio logo with a blue "FMX" band (`Gfx\CWStudioFMXSplash.bmp`). The version is set in `Source\CWSFMX.WinUI.Version.pas`; keep the VerInfo of both packages and the version badge at the top of this README in sync with it.

The BPL and DCP files go to the default RAD Studio folders (`Public\Documents\Embarcadero\Studio\37.0\Bpl` and `Dcp`). The packages use `{$LIBSUFFIX AUTO}`, so the file names are `CWSFMXComponents370.bpl` and `dclCWSFMXComponents370.bpl`.

Command line build:

```
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
msbuild CWSFMXComponents.groupproj /t:Build /p:Config=Release /p:Platform=Win32
```

## Icons (TCWSFMXIcon)

Every control or item that shows an icon has the same `Icon` property (`TCWSFMXIcon`, unit `CWSFMX.WinUI.Icon`): `TCWSFMXButton` and `TCWSFMXDropDownButton`, the items of `TCWSFMXPopupMenu` (list and command bar) and of a `DropDownMenu`, the items of `TCWSFMXNavigationView`, the `Items` of the system menu and the custom title bar buttons. An icon is one of:

- **Glyph**: `Icon.Glyph` is a character of an icon font, Segoe Fluent Icons unless `Icon.FontFamily` names another installed font (WinUI FontIcon): `Button1.Icon.Glyph := #$E74D;`.
- **Vector path**: `Icon.Path` is a `TPathData` outline in the space of `Icon.ViewBox` (`'0 0 24 24'` for the Fluent System Icons, so the icons of one set line up; empty = the outline fills the icon box). It comes from an SVG file or text, `Icon.LoadFromSvgFile('star_24_regular.svg')` / `Icon.LoadFromSvg(Text)`, or from path data, `Icon.SetPathData('M12 2 22 22H2Z', '0 0 24 24')`. The importer (`CWSFMX.WinUI.SvgImport`, no Skia, no XML library) takes every filled `path`, `rect`, `circle`, `ellipse`, `polygon` and `polyline` with the `transform` of the element and its groups, reads the compact number syntax of icon sets and converts arcs and quadratic curves to cubic curves. The path is stored in the form (`.fmx`), not as a file name.
- **Picture**: when the icon is empty, `Images` + `ImageIndex` of the owner give a picture of an image list (for menu items the `Images` of the menu, for navigation items those of the view).

**Offset**: `Icon.OffsetX` / `Icon.OffsetY` (dp, default 0, negative = left / up) move only the icon from its automatic position; the text, the size and the layout of the control stay. They work for a glyph, a path and the picture of an image list, e.g. `TitleBar.Buttons[0].Icon.OffsetY := -1`. In a `TCWSFMXListView` the offset of a template element moves the icons of all items and the offset of an item is added to it. Icons that are not a `TCWSFMXIcon` have offsets of their own: `TitleBar.IconOffsetX` / `IconOffsetY` (window icon), `TitleBar.GlyphOffsetX` / `GlyphOffsetY` (all caption and custom buttons together) and `BadgeGlyphOffsetX` / `BadgeGlyphOffsetY` of `TCWSFMXPersonPicture`.

Glyph wins over Path and both win over the picture. Glyphs and paths are drawn in the color of the control state (normal, hover, pressed, disabled), so they follow the theme; colors, gradients and opacity of an SVG are ignored (use an image list for colored pictures). Strokes are imported as their filled outline (Direct2D, Windows), so outline icon sets such as Lucide, Feather, Tabler or Heroicons outline work: `stroke-width`, `stroke-linecap`, `stroke-linejoin` and `stroke-miterlimit` are honored (also inherited from `svg` / `g`), dashes are drawn solid, and overlapping fills and strokes are merged into one shape. Path data typed or pasted on its own (without an `svg` element) is always filled. The FMX canvas fills paths with the even-odd rule. In the designer the `...` button of `Icon` opens the icon picker: a glyph of any font, the SVG page (load a file, paste SVG or path data, set the view box; preview at 96, 16, 20 and 24 px) or the image list of the owner; the chosen source replaces the others. The older properties `Glyph`, `GlyphFontFamily` and `IconPath` still load old forms and compile old code, but are hidden in the Object Inspector and no longer stored.

## TCWSFMXFormWinUI

A form with a custom WinUI 3 title bar. The title bar is a separate component, `TCWSFMXTitleBar` (palette page **CWStudio_Forms**): drop it on the form (it aligns to the top and becomes `Form.TitleBar`). If you delete it, drop a new one; a form without a title bar keeps the native caption. On Windows it keeps the native window frame, so the shadow, rounded corners, Aero Snap, Snap Layouts (hover over maximize), Win+Arrow and the window animations all keep working. The system menu is replaced by a themed one (see below).

```pascal
uses CWSFMX.WinUI.Form, CWSFMX.WinUI.TitleBar, CWSFMX.WinUI.Theme;

type
  TMainForm = class(TCWSFMXFormWinUI)   // instead of TForm
```

| Feature | API |
|---|---|
| Theme | `Theme := wtSystem / wtLight / wtDark`, `OnThemeChanged`, `IsDarkTheme`. Follows changes of the Windows app mode and accent color at runtime. |
| Lost graphics device | `OnDeviceRestored` - after a driver reset (or a virtual GPU that gives up under load) FMX loses the pixels of every `TBitmap`. The library restores its own pictures, the title bar icon, the platform style and style books by itself; load the pictures of your application again here (`TImage`, `TImageList`, `ProfilePicture`). Frames and data modules can subscribe to `TCWSFMXDeviceRestoredMessage` (unit `CWSFMX.WinUI.Graphics`). A style set with `TStyleManager.SetStyleFromFile` has to be set again as well. Direct2D canvas only. |
| Palette | `Palette` holds every WinUI 3 color token of the current theme (`TextFillPrimary`, `ControlFillDefault`, `CardBackgroundFillDefault`, `AccentFillDefault`, `SystemFillCritical`, ...), taken from `Common_themeresources_any.xaml` of microsoft-ui-xaml. Use it to paint your own controls. |
| Accent color | `AccentColor` colors every control of the form (empty = the system accent with the shades Windows generated; `TCWSFMXAccentColors.FromSystem`). A single button or dialog can override it with its own `AccentColor`. `CWSFMXSetAppAccentColor($FFC42B1C)` (in the .dpr, before `Application.CreateForm`) sets one accent for the whole application: forms with an empty `AccentColor` follow it, also when it changes later (`TCWSFMXAccentChangedMessage`); `TAlphaColorRec.Null` goes back to the system accent. Priority: control, form, application, system (`TCWSFMXAccentColors.Current`). |
| Demo settings | The Window page of `WinUI3Demo` has an *Application accent color* box (System or a preset, calls `CWSFMXSetAppAccentColor`) next to the theme buttons. Theme and accent are kept in `%APPDATA%\CWStudio\WinUI3Demo\Settings.ini` (section `[Appearance]`: `Theme` = System, Light or Dark; `AccentColor` = System or `$AARRGGBB`); `-light` / `-dark` win over the file. |
| Backdrop | `Backdrop := wbdNone / wbdMica / wbdMicaAlt / wbdAcrylic` - the material drawn by the OS compositor (Windows 11 22H2+), as in WinUI Gallery. The form and the title bar are then cleared to transparent; your controls are drawn on top. Older systems show the solid theme color. `IsBackdropActive` |
| Frame | `BorderKind` (`wbkSystem` / `wbkNone` / `wbkCustom`), `BorderColor`, `Corners` (`wcDefault` / `wcSquare` / `wcRound` / `wcRoundSmall`) - Windows 11 |
| Height | `TitleBar.HeightMode := thmStandard` (32, buttons 46 wide) / `thmTall` (48, buttons 48 wide, as WinUI Gallery) / `thmCustom` (any `TitleBar.Height`) |
| Title / icon | `TitleBar.Title` (empty = `Caption`), `TitleAlignment`, `Icon`, `IconOffsetX`, `IconOffsetY`, `ShowIcon`, `ShowTitle` |
| Caption buttons | `ShowMinimizeButton`, `ShowMaximizeButton`, `ShowCloseButton`, `ButtonWidth`, `IconFontFamily` |
| Colors | `TitleBar.Colors`, `TitleBar.ButtonColors`, `TitleBar.CloseButtonColors` with Normal / Hover / Pressed / Disabled / Inactive. Assigning a color turns off `UseThemeColors`. |
| Custom buttons | `TitleBar.Buttons.Add` (`Icon` - a glyph, short text or SVG path, moved with `Icon.OffsetX` / `Icon.OffsetY`, `FontSize`, `Hint`, `Width`, `Position` = left/right, `Enabled`, `Visible`, `Colors` / `ParentColors`, `OnClick`), `TitleBar.OnButtonClick` |
| Controls in the title bar | Any FMX control parented to `TitleBar` stays interactive. The empty area around it still drags the window. |

### System menu

The native Windows system menu stays light in a dark window, so `TitleBar.SystemMenu` (`TCWSFMXSystemMenu`, a persistent object of the title bar; in code also `Form.SystemMenu`; the FMX counterpart of the VCL `TCWSSystemMenu`) replaces it with a menu in the WinUI 3 MenuFlyout style that follows the form theme. It opens on Alt+Space, a click on the title bar icon and a right click on the caption; a double click on the icon closes the window.

- Captions, accelerators, order and entries added with `AppendMenu(GetSystemMenu(...))` come from the real system menu, so the menu stays localized (`UseSystemCaptions`, or the `Caption*` properties).
- Choosing an entry sends the same `WM_SYSCOMMAND` as the native menu, including Move and Size with their keyboard modes.
- Keyboard: arrows, Home/End, Enter, Escape, accelerator letters. The menu does not take the focus from the window.
- `Items` adds your own entries under a separator (`Caption`, `Icon`, `ShortcutText`, `Enabled`, `Checked`, `OnClick`); `OnItemClick`, `OnCommand` (set `AHandled` to cancel a command), `OnPopup`, `OnClose`, `OnGetStyle` (change colors/fonts), `Triggers`, `ShowGlyphs`, `Popup`, `PopupAt`.
- Size: `FontSize` (default 12, like the Windows system menu), `GlyphSize` (12), `ItemHeight` (24), all in dp.
- Pictures: assign an FMX `TImageList` to `Images` and set `ImageIndexRestore` ... `ImageIndexClose` or `Items[n].ImageIndex`; a picture replaces the font glyph of a system command and is drawn at `GlyphSize`; an item of your own shows its picture when its `Icon` is empty.
- The popup draws its own rounded corners (8 px), 1 px border and the small Fluent menu shadow (`shadow16`: 0 0 2px + 0 8px 16px), instead of the large DWM window shadow. `OnGetStyle` can change `CornerRadius`, `Shadow` and the shadow opacities/blur.
- `Active := False` brings back the native menu.
- Submenus of the system menu are skipped. The taskbar thumbnail menu is drawn by the shell and does not change.

With `Transparency = True` (or `BorderStyle = None`) the window has no caption, so the title bar is hidden, as in a plain FMX form.

## TCWSFMXScrollBox

Scroll box with the WinUI 3 `ScrollViewer` scroll bars (palette page **CWStudio_ScrollBoxes**, the same page names as in the CWStudio VCL library; the IDE shows the FMX controls only on FMX forms). Drop controls on it like on `TScrollBox`.

- The bars overlay the content (the content is not shrunk). A bar that is needed is always visible as a thin 2 px indicator; it never hides on its own (there is no auto hide option).
- When the pointer rests on a bar for 400 ms, the bar expands: the thumb grows to 6 px and the track and arrow buttons appear. When the pointer leaves, the bar contracts after 500 ms.
- Arrows scroll 16 px and repeat after 250 ms, then every 50 ms. Clicking the track pages by one viewport. The thumb can be dragged. The mouse wheel scrolls max(48, 15 % of the viewport) per notch, smoothly when `SmoothScrolling = True`, and Shift + wheel scrolls horizontally.
- Colors come from the palette of the `TCWSFMXFormWinUI` form and follow theme changes. On other forms the system theme is used.
- `ScrollDirections`, `ShowScrollBars`, `DisableMouseWheel` and the events of `TScrollBox` are available. `SetScrollPosition`, `GetScrollInfo`, `ScrollBy` and `ShowIndicators` control it from code.
- Rounded corners and a border, drawn with the FMX canvas (no Skia needed): `CornerRadius` (`TopLeft`, `TopRight`, `BottomRight`, `BottomLeft`), `BorderThickness` (`Left`, `Top`, `Right`, `Bottom`), `Surface` (`wsfNone` = transparent, `wsfCard` = `CardBackgroundFillDefault`, `wsfLayer` = `LayerFillDefault`, stroke `CardStrokeDefault`), `FillColor` / `BorderColor` (non-null values override the palette). The WinUI card look is `CornerRadius` 8, `BorderThickness` 1, `Surface = wsfCard`.
- The content is clipped to the inner edge of the border, rounded corners included, as in WinUI: it fills the box up to the border and the corners cut it, anti-aliased. This is a Direct2D layer with a rounded mask (unit `CWSFMX.WinUI.RoundedClip`). On a canvas without it (GPU canvas, Skia) the content area is inset by the border plus the part cut off by the corner arc instead (`ContentInset`, e.g. 4 px for radius 8 and border 1). The scroll bars stay inside the border and clear of the rounded corners. `ClipChildren` (default True) turns the clip off.
- **Faster clipping:** the FMX `ClipChildren` clips with a Direct2D layer as large as the control, and a scroll box had two of them (the box and its scroll content). Each costs about 5 ms a frame at 4K. `TCWSFMXScrollBox` (and the content of `TCWSFMXNavigationView`) clips a rectangle with `PushAxisAlignedClip` instead, which needs no layer. Only a rounded shape uses a layer, and one replaces the two.
- **Keyboard** (as the WinUI `ScrollViewer`): Up / Down / Left / Right scroll one line (16 px), Page Up / Page Down one viewport, Home / End to the start / end (horizontally when the box cannot scroll vertically); smooth when `SmoothScrolling = True`, and the indicators show. The keys reach the box when a control inside it has the focus and leaves them unhandled (a button, a check box; text boxes keep their caret keys), or when the box has the focus itself. An inner box scrolls first; when it is at its end the outer box takes the key. With `XYFocusKeyboardNavigation` enabled the arrows move the focus first and scroll only when there is no control in that direction.
- **Focus:** like `ScrollViewer.IsTabStop` in WinUI, `TabStop` is False by default, so Tab goes to the controls inside the box and not to the box. Set `TabStop = True` for content without focusable controls (an image, text, cards; the WinUI Gallery ScrollViewer sample does the same): the box then takes the focus with Tab or a click, draws the WinUI focus visual (2 px + 1 px ring inside its edge, following `CornerRadius`) for keyboard focus, and scrolls with the keys above.
- **Content column** (`ContentMaxWidth`, `ContentAlignment`), the layout of the Windows 11 Settings app: the box fills the page (`Align = Client`), so its scroll bar stays at the right edge of the window, and the content is a column of at most `ContentMaxWidth` (Settings and the WinUI Gallery settings page: `MaxWidth = 1000`) placed by `ContentAlignment` (`whaStretch` default, `whaLeft`, `whaCenter`, `whaRight`; stretch limited by the maximum is centered, as in WinUI). Every content child the content area aligns over its width (`Align = Top`, `Bottom`, `Client`, a `TCWSFMXStackPanel` with `Align = Top`) gets the column `Min(viewport width - Padding, ContentMaxWidth)`; the rest of the width becomes left / right padding of the content area. Controls with `Align = None` keep their positions; the column never scrolls sideways. The content area takes the column for its current width in the same layout pass, so it is right on the first frame, in the snapshot of a `TCWSFMXFrame` transition, for `BringIntoView` and for the XY focus. `0` (default) = no limit.
- The control uses its own built-in style, so a StyleBook does not change it.

Demo: `WinUI3Demo.exe -scrollbox [-light|-dark] [-sbscrolled] [-sbexpanded] [-sbsquare]` (the sample box has `TabStop = True`: Tab to it and use the scroll keys).

## Keyboard focus: scroll into view and arrow keys (XYFocusKeyboardNavigation)

- **Focus visual** (WinUI FocusState and the last input device): the focus rectangle of the controls (2 px outer + 1 px inner ring) shows only for keyboard focus. Focus taken with the pointer never shows it; focus set from code - also the focus a `TCWSFMXContentDialog` / `TCWSFMXDialogForm` gives back to the control that had it before the dialog opened, and the return of a window from another form of the application - shows it only when the last input was a key (`LastInputWasKeyboard` in `CWSFMX.WinUI.Graphics`, kept up to date by a message hook of the main thread; a modifier key alone does not count). A dialog closed with a click leaves no focus rectangle, one closed with Esc or Enter shows it on the restored control, as in WinUI. Switching to another application and back keeps the focus visual as it was.
- **Bring into view:** when a control inside a `TCWSFMXScrollBox` gets the focus (Tab, click or code), the box scrolls the minimum amount that shows it whole, with 4 px for the focus visual, as WinUI does. Nested boxes scroll innermost first. `BringIntoView(Control)` does the same from code.
- **Arrow keys between controls** are off by default, as in WinUI 3 (`UIElement.XYFocusKeyboardNavigation = Auto` everywhere means disabled). `TCWSFMXFormWinUI`, `TCWSFMXScrollBox` and `TCWSFMXPanel` have the published property `XYFocusKeyboardNavigation` (`xyfAuto`, `xyfEnabled`, `xyfDisabled`). With `xyfEnabled` the arrow keys move the focus to the nearest focusable control in that direction inside the container (the directional area), using the WinUI XY focus scoring: the "shadow" of the focused control, distance along the arrow, a 45° cone for Left / Right and the remembered column / row of consecutive moves. `xyfAuto` takes the setting of the containers further out; `xyfDisabled` blocks the container and its children (an enabled container inside it is an area of its own). Tab order is not affected.
- Controls that use the arrows themselves keep them: text boxes (the caret), NumberBox, ComboBox, Slider, RatingControl, ListView, TableView, Memo, CalendarView, ColorPicker, RadioButtons, CommandBar, MenuBar and the NavigationView pane. The focus moves only when the focused control leaves the key unhandled.
- Built-in areas as in WinUI: the button row of `TCWSFMXContentDialog` (Left / Right move between Primary, Secondary and Close), the RadioButtons group, CommandBar commands, MenuBar items, the NavigationView pane (back button, pane toggle, items), list and calendar items.
- For a part of the form use a `TCWSFMXPanel` (or a scroll box) as the area; plain `TLayout` has no such property, so it follows the form setting.

Demo: `WinUI3Demo.exe -xyfocus` (the Window page scroll box enabled) or `-xyform` (the whole form).

## TCWSFMXNavigationView

The WinUI 3 `NavigationView` as in WinUI 3 Gallery (palette page **CWStudio_Menus**). Drop controls on it: they go to its content area (`Content`).

- **Items**: `MenuItems` and `FooterMenuItems`, each item with `Kind` (`nikItem` / `nikSeparator` / `nikHeader`), `Text`, `Icon` (a glyph, e.g. `#$E80F` Home, or an SVG path; see Icons) or `ImageIndex` from `Images`, `Enabled`, `Visible`, `Selectable` (WinUI SelectsOnInvoked: `False` = the item only expands), `Expanded`, `IsSelected`, `Hint`, `Tag`, `PageClass` (the page a linked `TCWSFMXFrame` shows), `OnClick` and sub items in `Items` (any depth, indented 31 dp per level). Settings is a built-in footer item (`ShowSettings`, `SettingsText`, `IsSettingsSelected`).
- **Items editor** in the IDE: double click the component (or "Edit Items...", or "..." of `MenuItems` / `FooterMenuItems` / `Items`). A tree with Add item / sub item / separator / header, Delete, Move up / down, Indent / Outdent (also Ins, Ctrl+Ins, Del, Ctrl+arrows), a property panel and a glyph picker with all icons of Segoe Fluent Icons.
- **Display modes** (`PaneDisplayMode`): `npdLeft` (the open pane pushes the content, closed it is a 48 dp strip), `npdLeftCompact` (48 dp strip; the open pane overlays the content and closes on a click outside, Escape, Alt+Left or after choosing an item), `npdLeftMinimal` (no pane while closed, the pane slides in over the content), `npdTop` (a bar above the content; items that do not fit go to the "More" menu, the selected item always stays in the bar) and `npdAuto` (Expanded from `ExpandedModeThresholdWidth` 1008, Minimal below `CompactModeThresholdWidth` 641, Compact in between; the width of the control). `DisplayMode` gives the resolved mode.
- **Pane**: `PaneOpen`, `OpenPane`, `ClosePane`, `OpenPaneLength` (320), `CompactPaneLength` (48), `ShowPane`, `ShowPaneToggleButton`, `ShowBackButton` + `BackEnabled` (`OnBackRequested`), `PaneTitle`, `ShowSearchBox` + `SearchPlaceholder` (`OnSearchTextChanged`, `OnSearchSubmitted`; in the compact strip it becomes a search button that opens the pane), `Header` + `AlwaysShowHeader`, `ShowContentBackground` (content on a LayerFillColorDefault card with a hairline border and a rounded top-left corner, as in Gallery; the pane itself is transparent, so Mica shows through).
- **Rounded content corner:** in Left and LeftCompact the 8 px top-left corner (NavigationViewContentGridCornerRadius 8,0,0,0) clips the content too, as in WinUI: a page with a background of its own, or a scroll box scrolled under the corner, is cut to the inner edge of the border (radius 7), anti-aliased, and what lies outside stays transparent (Mica keeps showing). Minimal and Top have a square corner with a top hairline only, and with a visible `Header` the corner belongs to the header, so the content below it is not rounded. The clip is a Direct2D layer with a rounded geometric mask (unit `CWSFMX.WinUI.RoundedClip`), the same mechanism FMX uses for `ClipChildren`. It cost about 0.2-0.3 ms per frame (about 3 %) for a full repaint of a 1116 x 659 demo window. With another canvas (GPU canvas, Skia) the content is clipped to a plain rectangle.
- **Sub items**: expanded in place with a rotating chevron; in the compact strip and in the Top bar they open in a flyout.
- **Animations** (`Animations`, as in the WinUI templates): pane reveal 350 ms / close 120 ms (overlay), push 200 ms (Left), the selection indicator (3x16 accent pill) stretches inside the old item toward the new one (200 ms), then shrinks into place from the facing edge of the new item (400 ms; 600 ms in all, as in WinUI); as in WinUI each pill stays inside its own item, but with fixed times there are no still moments, whatever the distance, the chevron rotates 180 degrees, section headers fade in. When the selected sub item gets hidden, the indicator moves to its parent.
- **Keyboard**: Up / Down, Home / End, Enter / Space, Left / Right (collapse / expand), Escape. The pane list (and the flyout) scrolls so the focused item stays fully visible. As in WinUI Gallery, Tab goes through the back button (only when `BackEnabled`), the pane toggle button and the selected item, then into the controls of the content area and on to the rest of the form; Shift+Tab into the view lands on the selected item. The back and pane toggle buttons draw the same focus rectangle as the items, Space / Enter press them, Up / Down move between the buttons and the items (Left / Right in Top mode). In the Store style, in Top mode (toggle) and while the flyout is open the buttons are not stops. `FocusedItem` and `FocusedPart` (public) tell where the focus is. Pointer focus shows no focus rectangle.
- **Events**: `OnItemInvoked`, `OnSelectionChanged`, `OnItemExpanding`, `OnItemCollapsed`, `OnPaneOpening`, `OnPaneOpened`, `OnPaneClosing` (can cancel a light dismiss), `OnPaneClosed`, `OnDisplayModeChanged`.
- **Microsoft Store style** (`PaneStyle = npsStore`): the left rail of the Microsoft Store app. It is 72 dp wide and never opens, so `PaneDisplayMode` is ignored and the pane toggle, back button and search box are hidden. Items are 72 x 62 with the icon above the label (the same painting as `TCWSFMXRailButton`). The selected item shows only its icon, centered, in the accent color: `SelectedIcon` when set (e.g. `#$EA8A` HomeSolid), otherwise `Icon`. `ShowBadge` puts an accent dot on an item. Sub items open in a flyout and section headers are hidden. The indicator moves as in the WinUI style: the old pill stretches toward the new item inside its own item (200 ms), then the new pill shrinks into place from the facing edge (400 ms).

Pane animation timing: the clock starts at the first painted frame (as in `TCWSFMXFrame`), so a slow first paint does not eat the start of the motion. The frames run on the FMX display link (vsync), the same clock FMX scroll boxes, `TTabControl` and animations use, so the realigns that moving the content causes land in the same tick and the whole form is repainted once per frame, never in an extra partial repaint at the old position (on a 4K window that was a held frame and then a double step). The pane edge moves by whole device pixels. Tall shadows (the overlay pane at 4K) are built from their top and bottom part and one stretched middle row, so they cost the same at any height (the same pixels as before). Direct2D clip layers (every `ClipChildren` and the rounded content corner) are made as large as the window at the first paint (`WarmLayers` in `CWSFMX.WinUI.RoundedClip`): otherwise the first inline close, where the content gets wider than ever before in every frame, made new 4K layer surfaces in each frame (about 50 ms a frame).

Demo: `WinUI3Demo.exe -navview [-light|-dark] [-navmode left|compact|minimal|top] [-navexpand] [-navopen] [-navclosed]`; pane animation timing on the main shell: `-shellmode left|compact|minimal` (display mode of the main menu) `-panesteps 0,1,..` (close / open the pane, one step every `-panegap MS`, default 1000, from 1.5 s after start) `-paneperf FILE` (logs each paint while the pane moves: time, gap, paint time, progress, pane width, repainted area); the Store style: `-rail [-railsel N] [-railanim N] [-railpress N] [-railhover N] [-railfocus] [-railpl]`.

## TCWSFMXFrame, TCWSFMXPage

The WinUI 3 `Frame` (palette page **CWStudio_Menus**, unit `CWSFMX.WinUI.Frame`). It shows pages, and each page is a form of its own in the project, so the code of every page lives in its own unit instead of one big main form. `Navigate` creates the page form, which is never shown as a window, and moves its controls into the frame. The event handlers stay methods of the page form. Inside a `TCWSFMXNavigationView` the frame lies in the content area, so the pages are clipped to its rounded top-left corner like any other content.

1. **Pages:** File > New > Other > CWStudio > **WinUI 3 FMX Page** creates a `TCWSFMXPage` descendant (any plain `TForm` works too). The wizard takes the page out of the auto-create list (it removes its `Application.CreateForm` line from the .dpr) and registers the class in `initialization` with `RegisterClass(TPageHome)`. For a page made some other way do both yourself (Project > Options > Forms).
2. **Frame:** drop a `TCWSFMXFrame` on the NavigationView, set `Align = Client` and `NavigationView`.
3. **Items:** set `PageClass` of each item (`'TPageHome'`; the Object Inspector lists the forms of the project). Selecting the item navigates. The back button of the view goes back, and `BackEnabled` follows `CanGoBack` (`HandleBackButton`). `SettingsPageClass` is the page of the Settings item. At start-up the frame shows the page of the selected item.

From code: `Frame1.Navigate(TPageOrder, TValue.From<Integer>(OrderId))`, `Navigate('TPageOrder')`, `GoBack`, `GoForward`, `CanGoBack`, `CanGoForward`, `BackStack` / `ForwardStack` (`BackStackDepth`, `ClearBackStack`), `CurrentPage`, `CurrentPageClass`. When a navigation from code shows a page that an item names in `PageClass`, that item gets selected. Events: `OnNavigating` (can cancel), `OnNavigated`.

- **TCWSFMXPage:** `OnNavigatedTo(Sender, AParameter, AMode)` runs every time the page is shown (`nmNew`, `nmBack`, `nmForward`, `nmRefresh` for the same page again), `OnNavigatingFrom` can cancel leaving it, `OnNavigatedFrom`. `Frame` is the frame that shows the page. `PreviewTheme` sets the light or dark look in the designer, where the page looks like the content area of a NavigationView.
- **Caching** (`NavigationCacheMode` of the page, WinUI NavigationCacheMode): `ncmEnabled` (the default here; WinUI defaults to Disabled) keeps the instance, so a page keeps its state when the user comes back, up to `CacheSize` (10) pages besides the current one, least recently used first out. `ncmRequired` keeps it always. `ncmDisabled` creates a new instance for every navigation and frees it after leaving (after the click that started the navigation has returned). Plain forms are cached as `ncmEnabled`. `ClearCache` frees the cached pages.
- **Keyboard:** the controls of the current page are in the tab order of the form: Tab goes from the items of the NavigationView into the page, and Shift+Tab goes back.
- **Transition** (`Transition = ftEntrance`, `Animations`), measured in WinUI 3 Gallery (EntranceNavigationTransitionInfo): the old page fades out in 150 ms, then the new page rises 140 px in 300 ms (cubic-bezier 0.1,0.9,0.2,1) at full opacity. As in WinUI the fade runs from the navigation request (the first frame after it already shows the old page fading, and the frame after the fade shows the first frame of the rise); the clock of the rise starts when its first frame is on the screen, so a slow first paint of the new page does not shorten it; after that the animation follows the clock and drops frames rather than slowing down, so it ends on time on a slow (e.g. 4K) window. Every paint during the transition shows the current state, whatever asked for it. `ftNone` switches at once. The pages animate as bitmaps taken at their final bounds: the new page is styled and laid out (also the content of scroll boxes) before its bitmap is made, and the rounded clips (cards with `ClipContent`, rounded scroll boxes) are rounded in the bitmaps too, so every frame of the transition looks like the page at rest.
- **Performance:** FMX on Direct2D paints a part of a window through a layer as large as the whole window, which costs more than a full repaint, so a frame that fills at least half of the window repaints the whole window during the transition. The page controls are a small part of a frame (about 2-5 of 31 ms in a 3840 x 2400 demo window on a VMware SVGA 3D GPU, where the rise shows 9-10 frames; about 25 at 1920 x 1080). The rounded clips of `CWSFMX.WinUI.RoundedClip` reuse their Direct2D layer (about 3 ms a frame less at 4K).
- **Memory:** FMX loses a `TDeviceInfo` (with its attribute dictionary) at every form load when no registered device matches the display, i.e. when the screen resolution differs from the one at the start of the app (a VMware guest that follows the size of its console window changes it while the app runs). A portrait primary monitor does the same from the start (FMX compares the landscape-swapped size with the registered portrait one). The library therefore re-registers FMX's own `Windows` / `Surface` devices with the size FMX uses (`CWSFMXSyncDevices`, unit `CWSFMX.WinUI.Theme`) at startup, before each outermost `CWSFMXBeginFormLoad` and on `WM_DISPLAYCHANGE` (a hidden window of the app), so plain forms no longer leak. It does nothing inside the Delphi IDE. `CWSFMXBeginFormLoad` / `CWSFMXEndFormLoad` remain as an extra safety net (pages, `TCWSFMXFormWinUI` and `TCWSFMXDialogForm` still use them: `EndFormLoad` frees any device the RTL still lost) but wrapping other forms is no longer required.
- **Limits:** the page form is never shown, so its `OnShow`, `OnActivate`, `OnClose`, `KeyPreview` / `OnKeyDown` and its own `Fill` do not apply; use `OnNavigatedTo`. `OnCreate` and `OnDestroy` run as usual. Non-visual components (`TTimer`, `TImageList`, `TActionList`) stay on the page form and keep working.

Demo: page "Frame" (`Demo.FramePageHome`, `Demo.FramePageDetails`, `Demo.FramePageSettings`), `WinUI3Demo.exe -frame [-framenoanim] [-framesteps 1,b,s,0,d,f] [-framegap 700]` (a digit = item index, s = Settings, b = back, f = forward, d = Navigate from code; `-framegap` = ms between the steps). `-frameperf FILE` logs every paint of the frame (time, ms, page position and opacity), `-frameinvperf FILE` the ms of a whole-window and a frame-only paint, `-devmismatch` removes the registered devices and `-devstale WxH` registers them as for a start at a WxH screen (both reproduce the TDeviceInfo leak; the library repairs them at the next `CWSFMXBeginFormLoad` or `WM_DISPLAYCHANGE`; `-devmismatch` removes them, so nothing is re-registered), `-devlog FILE` logs the registered devices and `ThisDevice`.

## TCWSFMXButton

The WinUI 3 Button (palette page **CWStudio_Buttons**). ButtonStyle selects DefaultButtonStyle (cbsStandard), AccentButtonStyle (cbsAccent) or SubtleButtonStyle (cbsSubtle).

- **Look** (from Button_themeresources.xaml): 32 px high, Padding 11,5,11,6, 1 px border, ControlCornerRadius (4 px), 14 px text. With AutoSize (default) the width follows the text, as in WinUI. Background changes fade over 83 ms (BrushTransition).
- **States:** normal, pointer over, pressed and disabled use the WinUI color tokens (ControlFill*, AccentFill*, SubtleFill*, TextFill*, TextOnAccentFill*). The standard button has the ControlElevationBorderBrush border: the darker ControlStrokeSecondary edge is at the bottom in the light theme and at the top in the dark theme. The accent button has its border over the fill, and has no border while pressed or disabled.
- **Pixel exact at 100 %:** every state was compared pixel by pixel with WinUI Gallery in both themes. At 100 % scaling the background and border are rasterized like WinUI itself; its corner anti-aliasing tables were measured on WinUI Gallery. Text starts on a whole pixel, as with XAML layout rounding. At other scales the button is drawn as anti-aliased paths.
- **Keyboard:** Space (on release) and Enter click the focused button. Default reacts to Enter and Cancel to Esc anywhere on the form. ModalResult closes a modal form. The focus rectangle (2 px outer + 1 px inner, 3 px outside) appears only for keyboard focus.
- **Translucent or solid fill:** the WinUI fills are translucent by design (`ControlFillColorDefault` is `#B3FFFFFF` light, `#0FFFFFFF` dark), so a button takes the color of the surface under it, exactly like WinUI Gallery. `OpaqueFill` lays those fills (and the translucent borders) on a solid color and the button becomes opaque; `OpaqueFillColor` is that color, and Null (the default) takes `SolidBackgroundFillBase` of the palette, the page color of WinUI (`#F3F3F3` light, `#202020` dark). A standard button is then `#FBFBFB` / `#2D2D2D` at rest and `#F6F6F6` / `#323232` under the pointer. The text keeps the colors of the palette, so a light surface in a dark themed app still needs a light palette.
- **Colors of your own:** WinUI sets the colors of a button per state, so a single "background color" does not exist there; the supported way in XAML is to override the named brushes (`ButtonBackground`, `ButtonBackgroundPointerOver`, ...) and the same idea is published here as properties, all `Null` (= the WinUI token) by default. `AccentColor` gives this button its own accent and generates the hover, pressed and disabled shades from it, so `ButtonStyle := cbsAccent` is enough for a red or green accent button; as in Windows, the dark theme uses a lighter shade of that color and the light theme a darker one, so for exactly the color you name use `FillColor` instead. `FillColor` replaces the background of the normal state and derives hover and pressed from it (90 % and 80 % opacity, as WinUI shades its accent) unless `HoverFillColor` / `PressedFillColor` are set. `BorderColor` replaces the two-color WinUI border with one flat color. `TextColor` colors the text and the `Icon` (and the chevron of the DropDownButton); when it is empty and `FillColor` is set, the button picks black or white by the brightness of the fill, so white text on a white fill cannot happen. The disabled state always keeps the WinUI tokens, like the `VisualState` of XAML.
- **Icon content:** an icon can be shown next to the text, or alone, as in WinUI 3. `Icon` holds a glyph of an icon font or a vector path from SVG (see Icons), for example `Icon.Glyph := #$E715;` or `Icon.LoadFromSvgFile('mail_24_regular.svg')`; it is filled with the foreground color of the state and stays sharp at every scale. A picture comes from an image list: `Images` plus `ImageIndex`, used when `Icon` is empty; the alpha channel is kept, so a transparent background stays transparent. `IconSize` is the icon box (20 px, the WinUI FontIcon size), `IconSpacing` the gap to the text (8 px) and `IconPosition` its side: `bipLeft`, `bipRight`, `bipTop` or `bipBottom`. With an empty `Text` only the icon is drawn, and AutoSize makes the square icon button of WinUI. The picture of the image list is taken between two paints and cached, because taking it needs a scene of its own.

## TCWSFMXDropDownButton

The WinUI 3 `DropDownButton` (palette page **CWStudio_Buttons**), a `TCWSFMXButton` with a chevron that drops down a menu.

- **Look** (from DropDownButton.xaml): the text column of the button plus a second column with the 12 x 12 chevron 8 px to its right, so the button is 20 px wider than the same Button. The chevron takes the foreground of the state (TextFillSecondary normal, TextFillTertiary pointer over and pressed, TextFillDisabled disabled; on the accent style the button foreground). Pressed, it moves 2 px down and flattens, like the Lottie animation of WinUI.
- **Menu:** `DropDownMenu` is a `TPopupMenu`; Text `'-'` is a separator, `Enabled`, `IsChecked`, `ShortCut`, the `Icon` of a `TCWSFMXMenuItem` and the `Bitmap` of an item are used. `DropDown`, `CloseUp` and `IsDroppedDown` open, close and query the flyout; a click on the button opens it, and the click that closed it does not reopen it.
- **Flyout:** a WinUI MenuFlyout (`CWSFMX.WinUI.MenuPopup.Win`) left aligned with the button, 4 px below it, 28 px items, 14 px text.
- **Icon content:** inherited from `TCWSFMXButton`: `Icon`, `Images`, `ImageIndex`, `IconSize`, `IconSpacing` and `IconPosition`. The icon sits in the text column, the chevron keeps its own column, so the icon only DropDownButton of WinUI Gallery is 64 x 33 px.
- **Pixel exact at 100 %:** the button (normal, pointer over, pressed, flyout open) and the flyout box were compared pixel by pixel with WinUI Gallery in both themes. The chevron is drawn from coverage tables measured on Gallery. WinUI gives the flyout an acrylic background; here it is the solid fallback color.

## TCWSFMXToggleButton

The WinUI 3 `ToggleButton` (palette page **CWStudio_Buttons**, unit `CWSFMX.WinUI.ToggleButton`), a `TCWSFMXButton` that stays pressed.

- **Look** (from ToggleButton_themeresources.xaml): unchecked and indeterminate it is the standard button; checked it is the accent button (AccentFill*, AccentControlElevationBorderBrush, TextOnAccentFill*), with no border while pressed or disabled. The checked colors come in at once, as the VisualState setters do; the pointer over / pressed fills keep the 83 ms transition of the button.
- **State:** `Checked`, `State` (`ccsUnchecked`, `ccsChecked`, `ccsGrayed`) and `AllowGrayed` (IsThreeState: unchecked, checked, indeterminate). A click, Space or Enter toggles; `OnChange` fires on every change of State, `OnClick` after the toggle. `Toggle` moves to the next state in code.
- **Inherited:** text, `Icon` / `Images`, `AutoSize`, the color overrides (`AccentColor` changes the checked color) and the focus visual of `TCWSFMXButton`.
- **Pixels:** compared with WinUI Gallery at 100 % (dark): unchecked mean difference 0.01, max 4 levels out of 255; checked identical inside the border.

## TCWSFMXHyperlinkButton

The WinUI 3 `HyperlinkButton` (palette page **CWStudio_Buttons**, unit `CWSFMX.WinUI.HyperlinkButton`).

- **Look** (from HyperlinkButton_themeresources.xaml): the size and padding of a button with the subtle backgrounds (SubtleFillTransparent / Secondary / Tertiary / Disabled), no visible border and the text in AccentTextFillPrimary / Secondary (pointer over) / Tertiary (pressed) / Disabled. The text is not underlined (WinUI 3 does not underline it either). `ButtonStyle` is hidden: a hyperlink always paints as a subtle button.
- **NavigateUri:** a click opens it with the default application of Windows (the browser for http / https) after `OnClick`; empty = an ordinary button. `TCWSFMXHyperlinkButton.OpenUri` does the same from code.
- **Pixels:** compared with WinUI Gallery at 100 % (dark): max difference 1 level out of 255.

## TCWSFMXSplitButton, TCWSFMXToggleSplitButton

The WinUI 3 `SplitButton` and `ToggleSplitButton` (palette page **CWStudio_Buttons**, unit `CWSFMX.WinUI.SplitButton`).

- **Parts:** the primary part (Text / Icon, padding 11,6,11,7, at least 35 px) runs `OnClick`; the secondary part on the right (35 px, the 12 px chevron 12 px from the right edge) opens `DropDownMenu` as a WinUI MenuFlyout below the button. A 1 px divider separates them. Pressed on one part and released on the other does nothing, as with the two inner buttons of WinUI.
- **States** (from SplitButton.xaml): each part has its own pointer over and pressed background; a pressed part gets the flat border, the chevron is TextFillSecondary, TextFillPrimary under the pointer and TextFillTertiary pressed. While the flyout is open both parts look pressed. Space / Enter press the whole button and run the primary part, Alt+Down and F4 open the flyout.
- **ToggleSplitButton:** a click on the primary part toggles `Checked` (`OnChange`), then `OnClick` fires. Checked, both parts take the accent fills and the AccentControlElevationBorderBrush, the divider ControlStrokeOnAccentTertiary. Disabled, a checked button looks like the disabled standard one, as in WinUI.
- **Inherited** from `TCWSFMXButton`: Text, Icon / Images, AutoSize, AccentColor, FillColor, HoverFillColor, PressedFillColor, BorderColor, TextColor. `ButtonStyle` is hidden.
- **Grid flyout** (the color SplitButton of WinUI Gallery: a Flyout with a GridView): when `GridItems` has any cells, the secondary part opens them as a grid instead of `DropDownMenu`. A cell (`TCWSFMXGridItem`) is a color swatch (`Color`), an icon (`Icon`: a glyph of any font or an SVG path, with `IconColor`), or an icon on a swatch; it also has `Text` (its name), `Enabled` and `Tag`. `GridColumns` sets the number of columns (MaximumRowsOrColumns, default 3), `GridItemSize` the size of a cell (32) and `GridIconSize` the size of its icon (20). `GridItemIndex` is the chosen cell (-1 = none), drawn with the selection ring, and `OnGridItemClick` fires when a cell is chosen. With `ShowSelectedItem` (default True), the icon of the chosen cell becomes the `Icon` of the button, and its color fills the primary part of a button without text and icon, or is drawn as a bar under the content.
  - **Layout** measured on WinUI Gallery at 100 %: FlyoutContentPadding 16,15,16,17, GridView bottom padding 10, a container 12 px larger than the cell with a 4 px gap, and the flyout 4 px below the button. The selected cell has a 2 px AccentFillDefault ring, a 1 px ControlSolidFillDefault ring inside it and the SubtleFillTertiary background. Pointer over uses SubtleFillSecondary. The window, acrylic, border and shadow are the same as the MenuFlyout. Compared pixel by pixel with Gallery, the cell positions and the rings match exactly.
  - **Keyboard:** the arrows move the focus ring (the grid does not wrap), Home / End go to the first / last cell, Enter or Space choose, Esc closes. Opened with Alt+Down or F4, the ring starts on the chosen cell; opened with the mouse, the first arrow only shows the ring.
  - **Design time:** "Edit Grid Items..." in the context menu of the button, or the "..." button of `GridItems`, opens the items editor. **Add** adds a gray swatch and **Add icon** picks a glyph and adds a cell with it. Each cell is edited in the property grid, and `Icon` opens the icon picker (glyph, SVG or picture). A double click on the button still creates the `OnClick` handler.
  - **ToggleSplitButton with a grid:** the same grid of icons (e.g. list styles, as in the ToggleSplitButton sample of WinUI Gallery). Choosing a cell sets its icon on the button and, with `CheckOnGridSelect` (default True), also turns the button on (`Checked`, `OnChange`) before `OnGridItemClick` fires. A click on the primary part still toggles the button with the chosen icon.
- **Pixels:** the background and the border are two layers in WinUI (background Grids clipped by the rounded root, border Grids over them), so the corners differ from a Button; the corner coverage was read from Gallery. Compared with WinUI Gallery at 100 % (dark): standard max difference 3 levels out of 255 on the border and divider, checked max 4.

## TCWSFMXCheckBox

The WinUI 3 `CheckBox` (palette page **CWStudio_Buttons**).

- **Look** (from CheckBox_themeresources.xaml): a 20 x 20 box with ControlCornerRadius (4 px) and a 1 px stroke, 8 px between the box and the 14 px text, Padding 8,5,0,0, MinHeight 32 and MinWidth 120. `AutoSize` (default) gives it that width. The marks are not font glyphs, because WinUI draws them with an AnimatedIcon: the indeterminate mark is an 8 x 1.224 px bar and the check mark is drawn, at 100 % scale and once the draw-on has finished, from the 30 anti-aliased pixels measured on WinUI Gallery (while it animates, and at other scales, it is stroked as a 1.25 px polyline).
- **Animation:** the check mark draws itself on from the short arm to the tip over 250 ms (ControlNormalAnimationDuration), with the easing fitted to frames sampled from WinUI Gallery. Clearing the box is immediate: on Gallery the mark vanishes with the fill inside one frame, so it is not retracted. `Animations := False` puts the mark there at once. The fill and the stroke change colour without a transition, as the discrete XAML key frames do.
- **States:** unchecked uses ControlAltFillSecondary / Tertiary (pointer over) / Quarternary (pressed) / Disabled inside ControlStrongStrokeDefault (ControlStrongStrokeDisabled pressed and disabled); checked and indeterminate use AccentFillDefault / Secondary / Tertiary / Disabled with the glyph in TextOnAccentFillPrimary (Secondary pressed, Disabled disabled). The text is TextFillPrimary, disabled TextFillDisabled.
- **Three states:** `AllowGrayed` (IsThreeState of WinUI) makes a click walk unchecked -> checked -> indeterminate -> unchecked. `State` reads and writes all three values (`ccsUnchecked`, `ccsChecked`, `ccsGrayed`), `Checked` only the first two.
- **Keyboard:** Space toggles the focused check box; the focus rectangle (2 px outer + 1 px inner) is drawn 7 x 3 px outside the control, as in the XAML FocusVisualMargin, and only for keyboard focus.
- **Corners:** at 100 % scaling the box is rasterized with its own per-corner anti-aliasing tables, measured on the check boxes of WinUI Gallery (the Button tables do not fit: a check box rasterizes with a fuller corner, and its four corners differ from each other); at other scales it is drawn as anti-aliased paths. All three states were diffed pixel by pixel against Gallery: the largest difference is 1 level out of 255 in the dark theme, and 3 levels on the unchecked box in the light theme.
- **Colors of your own:** `AccentColor` gives this check box its own accent (the checked box and its shades are generated from it) and `TextColor` the color of the text; both are `Null` (= the WinUI token) by default. The disabled state always keeps the WinUI tokens.

## TCWSFMXToggleSwitch

The WinUI 3 `ToggleSwitch` (palette page **CWStudio_Buttons**).

- **Look** (from ToggleSwitch_themeresources.xaml): a 40 x 20 track with a 10 px radius and a 1 px stroke, a 12 px knob that grows to 14 px under the pointer and stretches to 17 x 14 while pressed, 10 px above and below the track, 12 px between the track and the On / Off text, the header above with a 4 px gap, MinWidth 154. `Text` is the header (Header of WinUI), `OnText` and `OffText` the content beside the switch ('On' and 'Off' by default; empty hides it).
- **States:** off uses ControlAltFillSecondary / Tertiary / Quarternary / Disabled inside ControlStrongStrokeDefault (Disabled when disabled) with the knob in TextFillSecondary; on uses AccentFillDefault / Secondary / Tertiary / Disabled with no stroke (ToggleSwitchOnStrokeThickness is 0) and the knob in TextOnAccentFillPrimary.
- **Animation:** the colors and the knob size change over 83 ms (ControlFasterAnimationDuration) with the ControlFastOutSlowInKeySpline easing, the knob slides over 250 ms (ControlNormalAnimationDuration; the XAML uses a RepositionThemeAnimation, whose exact duration is not in the resource dictionary). `Animations := False` turns all of it off.
- **Pixels:** at 100 % scaling the track is rasterized from the coverage of its 40 x 20 capsule, measured on WinUI Gallery (the switched-on track, which has no stroke, gives the outer coverage and the switched-off one the area inside the 1 px stroke); at other scales it is drawn as an anti-aliased path. The knob is a 12 px circle centred on whole pixels, 10 px from the left edge of the track when off and 30 px when on. Both states were diffed against Gallery in both themes: the straight middle of the track matches to 3 levels out of 255, while the rounded ends differ by up to 12 levels on about eight pixels per state (Gallery does not rasterize its right end as an exact mirror of its left). The switched-on knob shows no trace of the XAML elevation ring on Gallery in either theme, so it is drawn plain.
- **Dragging:** the knob can be dragged like the Thumb of the WinUI template: press it, move left or right, and the switch takes the side the knob was let go on, without firing a click.
- **Keyboard:** Space toggles the focused switch (Enter is left to the default button of the form); the focus rectangle surrounds the switch area (track plus content), 7 x 3 px outside it.
- **Colors of your own:** `AccentColor` gives this switch its own accent (the switched-on track) and `TextColor` the color of the header and the content text; both are `Null` (= the WinUI token) by default. The disabled state always keeps the WinUI tokens.
- **Compact style:** `RightAlignedCompact` gives the RightAlignedCompactToggleSwitchStyle of the Community Toolkit: the On / Off text left of the switch (12 px gap), everything right aligned and vertically centred, 36 px high, no header and no MinWidth. A switch dropped on a `TCWSFMXSettingsCard` gets it automatically.

## TCWSFMXSlider

The WinUI 3 `Slider` (palette page **CWStudio_Buttons**).

- **Look** (from Slider_themeresources.xaml): a 32 px slider area with a 4 px track (2 px corners) in the middle, a 22 px thumb in ControlSolidFillDefault with the 1 px elevation ring and a 12 px accent dot, the header (`Header`) above with a 4 px gap. The part of the track from the start to the thumb is in the accent color.
- **States:** the dot is scaled to 0.86 at rest, 1.167 under the pointer and while disabled, 0.71 while pressed (ControlFast 167 ms / ControlNormal 250 ms with the ControlFastOutSlowInKeySpline easing); the track and the dot use AccentFillDefault / Secondary / Tertiary / Disabled, the rest of the track ControlStrongFillDefault / Disabled. `Animations := False` turns the scaling animation off.
- **Values:** `Minimum` (0), `Maximum` (100), `Value`, `StepFrequency` (1; 0 = any value), `SmallChange` (1, the arrow keys), `LargeChange` (10, Page Up / Page Down). `OnChange` fires when the value changes.
- **Ticks:** `TickFrequency` (0 = none) and `TickPlacement` (`stpInline` inside the track, `stpTopLeft`, `stpBottomRight`, `stpOutside`, 4 px long 4 px from the track, or `stpNone`); `SnapsTo = sstTicks` snaps the values the user picks to the ticks instead of the steps. Ticks sit at Minimum + n * TickFrequency; as in WinUI there is no extra tick at Maximum when the range is not a multiple of the frequency. Inline ticks use ControlFillInputActive, which in the dark theme shows as dark notches in the track.
- **Orientation:** `Orientation = soVertical` puts the minimum at the bottom; `IsDirectionReversed` swaps the ends.
- **Pointer and keyboard:** pressing anywhere on the slider moves the thumb there and drags it. Arrows change the value by SmallChange, Page Up / Page Down by LargeChange, Home / End go to Minimum / Maximum. The keyboard focus rectangle surrounds the slider area, 7 px beyond the ends.
- **Pixels:** measured on WinUI Gallery at 100 %: the thumb centre lands on a whole pixel and travels over the width minus 18 px, the 22 px thumb is a full circle (Gallery does not show the radius 10 corners of SliderThumbCornerRadius), the header line is 19 px. The thumb outline and the dot match Gallery to a few levels out of 255.
- **Colors of your own:** `AccentColor` (the value part of the track and the dot) and `TextColor` (the header); both `Null` by default. The disabled state keeps the WinUI tokens.

## TCWSFMXRadioButton, TCWSFMXRadioButtons

The WinUI 3 `RadioButton` and `RadioButtons` (palette page **CWStudio_Buttons**).

- **Look** (from RadioButton_themeresources.xaml): a 20 px circle with a 1 px stroke in a 32 px row, the text 8 px to its right (Padding 8,6,0,0), MinWidth 120. Unchecked: ControlAltFillSecondary / Tertiary / Quarternary / Disabled inside ControlStrongStrokeDefault (Disabled while pressed and disabled). Checked: the circle in AccentFillDefault / Secondary / Tertiary / Disabled with a 12 px TextOnAccentFillPrimary dot and its 1 px AccentControlElevationBorderBrush ring.
- **Animation:** the dot grows to 14 px under the pointer and while disabled and shrinks to 10 px while pressed (250 ms, 167 ms when disabled, ControlFastOutSlowInKeySpline), and snaps back to 12 px in the Normal state, as the XAML does. Pressing an unchecked button shows a dot growing from 4 to 10 px. `Animations := False` turns it off.
- **RadioButton:** `Text`, `Checked`, `GroupName`. Checking a button unchecks the others of its group: the buttons with the same `GroupName` on the form, or, with an empty `GroupName`, the buttons with no group name of the same parent. A click or Space checks the button and never unchecks it.
- **RadioButtons:** `Header` (8 px above the items), `Items`, `ItemIndex` (-1 = none), `MaxColumns` (1). The items fill the columns top to bottom; each column is as wide as the widest item, with 7 px between the columns and 8 px between the rows. `OnChange` fires when `ItemIndex` changes. The group is one tab stop. Up and Down move to the previous or next item, Left and Right to the item in the next column, with no wrapping, and the selection follows the focus. With Ctrl held the focus moves alone and Space selects. Focus coming in lands on the selected item (RadioButtons.cpp).
- **Pixels:** measured against WinUI Gallery at 100 % (dark): 40 px between the rows, 127 px between the columns, the header 28 px above the items. The inside of the circle and the dot match exactly; the anti-aliased edges differ by up to 22 levels out of 255.
- **Colors of your own:** `AccentColor` and `TextColor`, both `Null` by default; the disabled state keeps the WinUI tokens.

## TCWSFMXProgressBar, TCWSFMXProgressRing

The WinUI 3 `ProgressBar` and `ProgressRing` (palette page **CWStudio_ProgressBars**, unit `CWSFMX.WinUI.Progress`). Neither takes the focus or the mouse (IsHitTestVisible False in WinUI).

- **ProgressBar look** (from ProgressBar_themeresources.xaml): a 3 px bar with 1.5 px corners, centred vertically in the control on whole pixels, over a 1 px track (0.5 px corners) in ControlStrongStrokeDefault. The indicator is AccentFillDefault, `Value` / range of the width. Default size 130 x 16 (the bar itself is 3 px tall).
- **ProgressBar states:** `ShowPaused` turns the indicator SystemFillCaution and `ShowError` turns it SystemFillCritical, in 167 ms; `ShowError` wins. A new `Value` slides the end of the indicator there (RepositionThemeAnimation, 367 ms).
- **IsIndeterminate (bar):** no track; two indicators of 40 % and 60 % of the width run across in a 2 s loop (KeySpline 0.4,0,0.6,1), as in ProgressBar.xaml and ProgressBar.cpp. Paused or error: one full width indicator in the caution / critical color slides in and stays.
- **ProgressRing look** (from the Lottie sources ProgressRingIndeterminate / ProgressRingDeterminate): default 32 x 32; the ring is drawn in the largest centred square with round caps in AccentFillDefault. `IsIndeterminate` (default True): an arc grows from the top to half a turn while the ring turns 450 degrees, then its tail catches up during the next 450 degrees, 2 s in all. Determinate: an arc from the top, clockwise; a higher value plays the arc there at the Lottie speed (2 s for a full turn), a lower value jumps. `IsActive := False` hides the ring. `BackgroundColor` (Null by default) draws a full ring under the arc.
- **Values:** `Minimum` (0), `Maximum` (100), `Value`. `Animations := False` shows a still frame of the indeterminate states and no transitions. The IDE designer always shows a still frame.
- **Pixels:** measured against WinUI Gallery at 100 % (dark). Determinate bar at 37: mean difference 0.22 levels out of 255, 2 edge pixels up to 42. Determinate ring 60 x 60 at 37: mean difference 0.04, 2 pixels at the end cap. In the indeterminate bar the first indicator is visible for 1.08 s per loop (Gallery 1.07 s), and the second comes in right after it.
- **Colors of your own:** `AccentColor` (Null by default) rebuilds the palette with that accent for one control.

## TCWSFMXProgressGauge

A circular determinate progress in the WinUI 3 style (palette page **CWStudio_ProgressBars**, unit CWSFMX.WinUI.ProgressGauge). WinUI has no such control; it builds on the determinate ProgressRing and the WinUI color tokens. Like the other progress controls it takes neither the focus nor the mouse.

- **Shape:** gsRing (default) - a full ring from the top, clockwise; gsHalfRing - a half ring from the left end over the top to the right end, standing on the bottom edge of the control.
- **Segments:** Segments (default 1 = continuous) splits the ring into equal parts separated by SegmentGap pixels (default 4; the gaps have parallel sides). The indicator fills the segments continuously, so a segment can be partly filled.
- **Ends:** Cap = gcRound (default, like the WinUI ProgressRing) or gcFlat. Thickness 0 (default) is 10 % of the ring diameter.
- **Colors:** IndicatorColor (Null = AccentFillDefault; AccentColor works too), TrackColor (Null = ControlAltFillQuarternary), TextColor (Null = TextFillPrimary). Disabled, the indicator and the text take AccentFillDisabled / TextFillDisabled.
- **Text:** TextKind = gtPercent (default, "37%"), gtValue ("37"), gtValueOfMax ("37/100"), gtText (Text, where {value}, {percent}, {min} and {max} are replaced) or gtNone. DecimalPlaces for the numbers, FontSize 0 (default) sizes the text to the ring (Segoe UI Variable, FontWeight SemiBold), OnGetText changes the final text.
- **Animation:** a new Value slides there in 367 ms (the ProgressBar reposition curve) and the number counts along; Animations := False jumps.
- **Demo:** page *ProgressGauge*; switches -gauge, -gaugevalue N, -gaugetext N (TextKind index), -gaugeround, -gaugenoanim.
## TCWSFMXSectionProgress

A progress bar split into sections, each with a name, a value and a color, with a legend (palette page **CWStudio_ProgressBars**, unit `CWSFMX.WinUI.SectionProgress`). WinUI has no such control; it uses the WinUI color tokens and type ramp.

```pascal
Progress := TCWSFMXSectionProgress.Create(Self);
Progress.Parent := Self;
Progress.SetBounds(16, 16, 760, 64);
Progress.Sections.Add('New', 52);
Progress.Sections.Add('Accepted', 27);
Progress.Sections.Add('Reserve list', 13, TAlphaColors.Gold);
Progress.Sections.Add('Rejected', 8);
```

- **Sections:** double click the control, or use "Edit Sections..." or the "..." button of `Sections`, to add, delete and reorder them. Each has `Text`, `Value`, `Color`, `BorderColor`, `BorderWidth` (-1 = that of the control), `ValueText` (replaces the number), `ShowValue`, `ValueColor`, `Visible` and `Tag`.
- **Shape:** `spBar` (default) - one bar divided in proportion to the values; `spBars` - a bar per section next to each other; `spLines` - a thin line with a track per section; `spPie` - a pie; `spCircle` - a ring, with `CenterText` inside (`{total}`, `{max}` and `{count}` are replaced).
- **Orientation:** the direction of the bars and lines; vertical ones grow from the bottom up. `spPie` and `spCircle` ignore it.
- **Maximum:** 0 (default) - the sections fill the whole progress (`spBars` and `spLines`: the largest section fills its bar). With a larger `Maximum` the rest is a track.
- **Ends and sizes:** `Cap` = `scRound` (default, the ends of the whole bar), `scRoundAll` (the ends of every section) or `scFlat`. In a ring `scRound` rounds every section; a pie has no caps. `SectionGap` (default 3), `StrokeSize` (thickness; 0 = 8 px for `spBar`, the whole slot for `spBars`, 4 px for `spLines`, 12 % of the diameter for `spCircle`; not used by `spPie`), `CornerRadius` (0 = half circles, 4 px for `spBars`).
- **Colors:** the `Color` of the section, else `FillColor`, else automatic colors that follow the theme (accent, success, caution, critical and four more). `BorderColor` (Null = no border) and `BorderWidth` (default 1) set the border of all sections, the same properties of a section that of one; a width shows only with a color, and takes at most a third of the thickness. `TrackColor`, `AccentColor`. Disabled, the sections fade.
- **Values on the sections:** `ShowValues` (default False) writes the value on every section, `ShowValue` of a section hides one. `ValueKind` (`lvValue`, `lvPercent`, `lvValueAndPercent`), `ValueTextSize` (0 = 12, less in a thin bar), `ValueColor` sets the color of the values and percents, for all sections or for one (Null = black or white, whichever reads better). With `StrokeSize` 0 the bar of `spBar` and the ring of `spCircle` get thicker to make room. In `spPie`, `spCircle` and `spBars` the values stand all on the sections or, when one of them does not fit there, all outside next to them. `spLines` has the values after the lines, and `spBar` leaves out a value that does not fit.
- **Legend:** `ShowLegend`, `LegendPosition` (`lgBottom`, `lgTop`, `lgLeft`, `lgRight`), `LegendColumns` (0 = as many as fit), `LegendValues` (`lvValue`, `lvPercent`, `lvValueAndPercent`, `lvNone`), `DecimalPlaces`, `LegendMarker` (`smCircle`, `smSquare`), `LegendMarkerSize`, `LegendSpacing`, `LegendTextSize`, `LegendValueSize`, `LegendTextColor`, `LegendValueColor`. `OnGetValueText` changes the text of a value, also on the section.
- **Animation:** changed values slide in 367 ms; `Animations := False` jumps.
- **Demo:** page *SectionProgress*; switches -sections, -sectionsgap N, -sectionsstroke N, -sectionscap N (Cap index), -sectionsnolegend, -sectionsvalues, -sectionsvaluecolor N, -sectionsborder N (color index), -sectionsborderwidth N, -sectionsrandom.

## TCWSFMXTrendLabel

A badge / pill label in the WinUI 3 style (palette page **CWStudio_Labels**, unit CWSFMX.WinUI.TrendLabel), the FMX counterpart of TCWSLabelTrend of the VCL library.

- **Icons:** LeftIcon and RightIcon - before and / or after the text. Each has Icon (Segoe Fluent Icons glyph, a glyph of another font or an SVG path, with the icon picker) and ImageIndex (a picture of the label's Images, used when Icon is empty). Color (Null = text color) colors a glyph or path. IconSize 0 (default) follows FontSize; IconSpacing (default 4) is the gap to the text. A label with no text shows only its icons.
- **Background:** a rounded rectangle; CornerRadius sets each corner (default 4, ControlCornerRadius), Capsule := True gives half circle ends whatever the height. BorderColor / BorderWidth (default 1) add a border.
- **Colors:** Severity = lsAccent (default; AccentFillDefault with TextOnAccentFillPrimary), lsNeutral (SystemFillNeutralBackground, text color, CardStrokeDefault border), lsInformational, lsSuccess, lsCaution, lsCritical (SystemFillXxxBackground with SystemFillXxx text). FillColor, TextColor and BorderColor override them (Null = the Severity color). Disabled, the WinUI disabled tokens are used.
- **Size:** AutoSize (default True) fits the control to the content plus PaddingHorz (8) / PaddingVert (2); otherwise the content is centred. Font: FontFamily (empty = Segoe UI Variable), FontSize (12, Caption ramp), FontWeight.
- Takes no focus; OnClick and the mouse events work as on a label.
- **Demo:** page *TrendLabel*; switches -trend, -trendcapsule, -trenddisabled, -trendcorner N.
## TCWSFMXTextBlock

Read-only text of WinUI 3, the counterpart of the WinUI `TextBlock` (palette page **CWStudio_Labels**, unit CWSFMX.WinUI.TextBlock).

- **Style:** the type ramp styles of `TextBlock_themeresources.xaml` - tbsCaption (12), tbsBody (14, default), tbsBodyStrong (14 SemiBold), tbsBodyLarge (18), tbsBodyLargeStrong, tbsSubtitle (20), tbsTitle (28), tbsTitleLarge (40), tbsDisplay (68); the strong and larger styles are SemiBold. Setting Style sets FontSize and FontWeight, as a XAML style does; FontSize and FontWeight set afterwards override it. FontFamily empty (default) is Segoe UI Variable with the optical size of the ramp (Small / Text / Display); in the Object Inspector FontFamily has a drop-down list of the installed fonts. FontStyle adds italic, underline and strike-out.
- **Color:** Foreground = tfPrimary (TextFillColorPrimary, default), tfSecondary, tfTertiary, tfAccentPrimary, tfAccentSecondary; TextColor overrides it (Null = the token). Disabled, the text is TextFillColorDisabled.
- **Layout:** TextWrapping twWrap (default, breaks between words, a word longer than the line between characters) or twNoWrap; line breaks in Text start new lines. TextTrimming ttCharacterEllipsis (default), ttWordEllipsis or ttNone: the last line that fits (MaxLines, or the height when AutoSize is off) ends with an ellipsis; without trimming the control clips the text. MaxLines (0 = all), TextAlignment, VertAlignment, Padding. The line pitch is the natural line height of the font (18.62 px for 14 px Segoe UI Variable, as WinUI with LineStackingStrategy MaxHeight); a larger LineHeight raises it.
- **Size:** AutoSize (default True) - without wrapping the control fits the text, with wrapping the width stays and the height follows the lines. MeasureText(Width) returns the size the text needs; IsTextTrimmed tells whether trimming or MaxLines cut the text.
- Not implemented: text selection, inlines (Run, Bold, Hyperlink), CharacterSpacing, Justify, OpticalMarginAlignment.
- **Demo:** page *TextBlock*; switches -textblock, -tbwidth N, -tbmaxlines N, -tbnowrap, -tbnotrim, -tbdisabled.

## TCWSFMXExpander

The WinUI 3 `Expander` (palette page **CWStudio_Panels**, unit `CWSFMX.WinUI.Expander`): a header that shows or hides the content under it (or above it).

- **Look:** the header is 48 px high (ExpanderMinHeight) with the `Header` text 16 px from the left (ExpanderHeaderPadding, 14 px TextFillPrimary), ExpanderHeaderBackground = CardBackgroundFillDefault inside a 1 px CardStrokeDefault border, ControlCornerRadius 4. The chevron (12 px AnimatedChevronUpDownSmall) sits in a 32 x 32 box 8 px from the right edge (ExpanderChevronMargin 20,0,8,0). The content area has ExpanderContentBackground = CardBackgroundFillSecondary, the same border without the line next to the header, Padding 16 (ExpanderContentPadding), at least 48 px. While expanded the header keeps only its outer corners rounded and the content takes the other two.
- **States:** under the pointer / pressed only the chevron box changes (SubtleFillSecondary / SubtleFillTertiary, as in the template); disabled: header text and chevron TextFillDisabled, backgrounds and border unchanged. Colors: `HeaderFillColor`, `ContentFillColor`, `BorderColor`, `TextColor` (Null = the tokens above).
- **Content:** every control dropped on the expander goes into the content area (stored as a child of the expander; dropping one in the designer expands it). Place the controls with `Position` or `Align` inside it; `Padding` is the content padding (default 16). `ContentHeight` = 0 (default) fits the content area to its controls (lowest bottom edge + `Padding.Bottom` + 1 px border, at least 48 px); resizing an expanded expander in the designer sets `ContentHeight`. Collapsed, the expander is 48 px high and its content controls are hidden.
- **ExpandDirection:** `edDown` (default) or `edUp`: the content opens above the header, the header keeps its place (with `Align = None` the top edge moves up; WinUI shows it with VerticalAlignment Bottom) and the chevron points the other way.
- **Animation** (`Animations`, Expander.xaml storyboards): expanding takes the full height at once and slides the content out from behind the header over 333 ms (KeySpline 0,0,0,1), clipped to its row; collapsing slides it back over 167 ms (KeySpline 1,1,0,1) and gives the height back at 167 ms (Down) / 200 ms (Up). The chevron (Lottie, recorded on Gallery): after 190 ms (turning up) / 240 ms (turning down) it moves 2 px the way it points, then turns 180 degrees through "<" while it moves back, ~140 ms in all.
- **Keyboard:** the header is the tab stop; Space (on release) and Enter toggle it; the 2 + 1 px focus visual is drawn 3 px around the header, only for keyboard focus. The content controls follow the header in the tab order while expanded and are skipped while collapsed. In a `TCWSFMXScrollBox` the focused expander is brought into view; with `XYFocusKeyboardNavigation` the arrow keys move between expanders. WinUI does not scroll the content into view when an expander opens, and neither does this one.
- **Properties / events:** `Header`, `IsExpanded`, `ExpandDirection`, `Animations`, `ContentHeight`, `Padding`, the colors above; `OnExpanding` (before the content opens), `OnCollapsed` (after it has closed) as in WinUI; `Toggle`, `CollapsedHeight`, `ExpandedHeight`, `ContentHost`.
- **Pixels:** compared with WinUI Gallery (the Expander page, 100 %): header text, chevron, borders, separator line and content box match within 4 levels (dark) / 7 levels (light, the 4 px corners); the expand / collapse slide gives the same positions frame by frame. Not supported: arbitrary header content (the WinUI Header is any object; here it is text).
- **Demo:** page *Expander*; switches -expander, -expopen, -expanim, -expanimup, -expnoanim, -expfocus, -expscroll.

## TCWSFMXSettingsCard, TCWSFMXSettingsExpander

The `SettingsCard` and `SettingsExpander` of the Windows Community Toolkit: the rows of the Windows 11 Settings app (palette page **CWStudio_Panels**).

- **Card:** `Header`, `Description` (second line in TextFillSecondary) and `Icon` (a 16 px glyph in a 20 px box) on the left, the content on the right. The content is any control dropped on the card (a button, a toggle switch, a combo box); several controls stand side by side 8 px apart. `ContentAlignment = scaLeft` puts the content in place of the header text (the check box rows of Settings), `scaVertical` under it. Narrower than 476 px the content moves under the header, narrower than 286 px the icon is hidden too. CardBackgroundFillDefault inside a 1 px CardStrokeDefault border, radius 4, padding 16, at least 68 px high; `AutoSize` follows the text and the content.
- **Clickable card:** `IsClickEnabled` makes the card a button: ControlFillSecondary under the pointer, ControlFillTertiary while pressed, the chevron on the right (`IsActionIconVisible`), `OnClick`, Space, keyboard focus rectangle 3 px outside.
- **Expander:** a card with a chevron that rolls out its rows. Drop `TCWSFMXSettingsCard` components into it: they become its rows, top to bottom (drag them in the designer to change the order; dropping one expands the expander). Other controls dropped on the expander go to its header, left of the chevron (a slider or a switch, as in Settings). Rows have padding 58,8,44,8 and a 1 px line on top, at least 51 px high. `IsExpanded`, `OnExpandedChanged`; as in Settings (recorded frame by frame) the height grows or shrinks over 333 ms with the area under the header empty, the rows fade in 83 ms after the start over 83 ms and vanish at once on collapse, the chevron flips at once (the toolkit slides the rows instead) (`Animations`). Click on the header, Space or Enter toggles it, Right / Left arrows expand / collapse. `AddItem(Header, Description)` adds a row in code.
- **Pixels:** measured against the Settings app at 100 %: header 68 px, rows 51 px, the lines between the rows over the window background, icon, text and chevron positions match to the pixel (the toolkit says 52 px rows; Settings draws 51).
- **Stacking:** cards and expanders stand one under the other with `Align = Top`; Settings keeps 4 px between them (`Margins.Bottom = 4`, or a `TCWSFMXStackPanel` with `Spacing = 4`).
- **Text:** header and description wrap at spaces and line breaks (lines 18.62 and 15.96 px apart, as Segoe UI Variable on Gallery); the card grows with them.
- **Narrow cards:** content wider than the room left for it is narrowed (a check box then trims its text) and gets its width back when the card grows again. The card places its content itself, so `Align` and `Anchors` of content controls are not used (keep `Align = None`); a control anchored to the right no longer leaves the card. The expander header is a card of its own, so its controls wrap under the header text like a card's.
- **Toggle switch:** a `TCWSFMXToggleSwitch` dropped on a card is switched to `RightAlignedCompact` (On / Off text left of the switch).

## TCWSFMXPanel

A container with the look of a WinUI 3 card (palette page **CWStudio_Panels**, unit `CWSFMX.WinUI.Panel`), with optional smooth corners.

- **Look:** `Surface` wsfCard (default, CardBackgroundFillColorDefault) or wsfLayer (LayerFillColorDefault) or wsfNone, a 1 px CardStrokeColorDefault border, `CornerRadius` 8 (OverlayCornerRadius) per corner. `FillColor` / `BorderColor` override the theme colors; `BorderThickness` per side. The edges snap to whole device pixels.
- **Smooth corners:** `CornerSmoothing` 0..1 (default 0.6) gives the continuous-curvature corner (Figma corner smoothing, the iOS squircle) instead of a circular arc; 0 = the WinUI arc. A smoothed corner uses up to (1 + smoothing) x radius of each edge; the smoothing is reduced on sides too short for it. Path helper: `AddSmoothRoundRect` in `CWSFMX.WinUI.Graphics`.
- **Clipping:** `ClipChildren` (default True) clips the children to the inner edge of the border, the smooth corners included: one Direct2D layer from `CWSFMX.WinUI.RoundedClip` (no Skia); other canvases clip to the rectangle.
- **Shadow:** `Shadow` wpsNone / wpsFlyout / wpsDialog, the Gaussian WinUI elevation shadows. As with the WinUI ThemeShadow the shadow is masked out under the panel, so a translucent fill (wsfLayer) does not turn grey.
- **Demo:** page *Panel*; switches -panel, -panelcorner N, -panelsmooth N (percent), -panelnoclip, -panelnoshadow.

## TCWSFMXAcrylicPanel

A `TCWSFMXPanel` with an in-app acrylic background (palette page **CWStudio_Panels**, unit `CWSFMX.WinUI.AcrylicPanel`): the control behind it shows through blurred and tinted, the controls on the panel stay sharp. (A `TBlurEffect` on a panel blurs its children too.)

```pascal
AcrylicPanel1.BackdropSource := Image1;   // the control behind the panel
```

- **`BackdropSource`:** the control to blur, usually a `TImage` or `TRectangle` behind the panel. It may also be an ancestor of the panel: acrylic panels are left out of the picture, all its other children are blurred. Without a source the panel has the solid fallback color of WinUI.
- **`BlurRadius`:** in dp, 0..250, default 30 (Gaussian, sigma = radius / 2). The tint follows the theme (AcrylicBackgroundFillColorDefault, fitted to the home page of WinUI Gallery). `Surface` (wsfNone by default) and `FillColor` are painted over the acrylic; corners, border, shadow and clipping are those of `TCWSFMXPanel`.
- **`InvalidateBackdrop`:** call it when the content of the source has changed (another picture, for example); FMX does not report that. A new size, scale or theme is noticed without it, in the same frame, so the blur stays in place while the window is being resized. Video or an animation behind the panel needs a call per frame.
- **Cost:** only the part of the source behind the panels is blurred, and only when something has changed; panels with the same source and `BlurRadius` share the picture. A panel that moves or scrolls over the source gets a picture of the whole source once, and then no new blur.
- **Limits:** Mica and the desktop cannot be blurred (only the tint shows there). Canvases other than Direct2D, and sources inside a scaled or rotated control, get the fallback color.
- **Demo:** page *Panel*; switch -panelblur N.

## TCWSFMXStackPanel

The WinUI 3 `StackPanel` (palette page **CWStudio_Panels**, unit `CWSFMX.WinUI.StackPanel`): a transparent container that puts its visible children one after another and takes their size. It paints nothing (a dashed outline at design time, like `TLayout`).

- **Stacking:** `Orientation` `worVertical` (default, top to bottom) or `worHorizontal` (left to right), `Spacing` between two children (default 0; the cards of the Settings pages: 4), `Padding` around them. The order is the order of the children (Structure view). Children with `Visible = False` take no room; the `Margins` of the children are kept.
- **Across the stack** a child is stretched (WinUI `HorizontalAlignment = Stretch`). Its `Align` does not dock it, it only picks the alignment across the stack: in a vertical stack `Left` / `TopLeft` / `BottomLeft` ... = left, `Right` / `TopRight` / `BottomRight` ... = right, `Center` / `HorzCenter` / `TopCenter` / `BottomCenter` = centered, anything else (`None`, `Top`, `Client`) = stretched; in a horizontal stack the `Top`, `Bottom` and `VertCenter` families likewise. A child that is not stretched keeps its own width (height).
- **Auto size** (`AutoSize`, default True): a vertical stack sets its `Height` to the children (heights + margins + spacing + padding), a horizontal one its `Width`, unless its own `Align` decides that size (`Client`, `Left` / `Right` for the height, `Top` / `Bottom` for the width). An empty panel is 0 high at run time, as in WinUI, and keeps its size at design time, so controls can be dropped into it.
- **Live layout:** the panel listens to its children (FMX `IContentObserver`): an expander that opens (frame by frame), an info bar that shows, a text that wraps, a child that is added, removed, hidden or reordered moves the children after it and resizes the panel, which then tells its parent (the content bounds of a `TCWSFMXScrollBox`, a `TCWSFMXPanel` card, an outer stack panel). A child that changes its height while the panel places it (a wrapping text) is measured after it got its width, so one pass is enough and there is no layout loop.
- **Placement in the parent** (`MaxWidth`, `MinWidth`, `MaxHeight`, `MinHeight`, `HorizontalAlignment`): when the `Align` of the panel gives it the whole width of its parent (`Top`, `Bottom`, `MostTop`, `MostBottom`, `Client`, `Contents`, `Horizontal`, `VertCenter`), that width is the WinUI layout slot: the panel limits its width to `MinWidth..MaxWidth` and places itself in the slot by `HorizontalAlignment` (`whaStretch` default - centered when `MaxWidth` is smaller, as in WinUI - `whaLeft`, `whaCenter`, `whaRight`). The slot is kept, so the panel follows a resized parent and re-places itself when its own size changes. With any other `Align` the limits only clamp the size. A horizontal `AutoSize` stack that is not stretched is as wide as its children.
- **Settings page column:** a vertical panel with `Align = Top`, `MaxWidth = 1000` and `Spacing = 4` in a full width `TCWSFMXScrollBox`; or the cards in a stack panel inside a box with `ContentMaxWidth = 1000` (the whole content in the column, the page title included).
- **Demo:** page *Settings* (`-settings`): the cards stand in a `TCWSFMXStackPanel` (`Spacing` 4) inside a box with `ContentMaxWidth` 1000.

## TCWSFMXInfoBar

The WinUI 3 `InfoBar` (palette page **CWStudio_Panels**, unit `CWSFMX.WinUI.InfoBar`), an inline notification.

- **Look** (from InfoBar.xaml / InfoBar_themeresources.xaml): the severity background (SystemFillColorAttention / Success / Caution / CriticalBackground), a 1 px CardStrokeColorDefault border, 4 px corners; the 16 px severity icon (a filled circle glyph in the severity color with the symbol in TextFillColorInverse), the SemiBold `Title`, the `Message`, an optional action control and the 38 x 38 close button (AppBarButton look, Cancel glyph).
- **Layout** as InfoBarPanel: when Title, Message and the action fit on one line they stand side by side (message 12 px after the title, action 16 px after the message) and the bar is 50 px high; otherwise they stack (message 4 px below the title, action 12 px below, 18 px bottom padding) and the text wraps on whole words, 19 px per line. `AutoSize` (default) sets Height from the width.
- **Properties:** `Title`, `Message`, `Severity` (ibsInformational, ibsSuccess, ibsWarning, ibsError), `IsOpen` (hides the bar), `IsClosable`, `IsIconVisible`, `Icon` (own icon instead of the severity icon), `ActionControl` (any control, e.g. a TCWSFMXButton or TCWSFMXHyperlinkButton; the bar parents and places it). Events `OnClosing` (can refuse) and `OnClosed`.
- **Pixels:** compared with WinUI Gallery at 100 % (dark, a 655 px wide bar with title and the wrapped message): max difference 2 levels out of 255 over the whole bar.

## TCWSFMXRatingControl

The WinUI 3 `RatingControl` (palette page **CWStudio_Buttons**, unit `CWSFMX.WinUI.RatingControl`).

- **Look** (from RatingControl.xaml / RatingControl.cpp): `MaxRating` stars (Segoe Fluent Icons E734 outline, E735 filled) laid out at 32 px and drawn at half size, 16 px each and 8 px apart; as in WinUI the stars fill the top 16 px of the 32 px high control. The optional `Caption` (12 px, TextFillColorSecondary) follows 12 px after the last star. AutoSize (default) sets the width from the stars and the caption.
- **Colors:** unset stars TextFillColorSecondary or `UnsetColor`; a rating AccentFillColorDefault; `PlaceholderValue` (shown while Value is -1) TextFillColorPrimary; disabled TextFillColorDisabled (set and unset stars). Fractional values fill part of a star.
- **Input** (the same as the `tckRating` cells of TCWSFMXTableView): the pointer previews the rating it would set in AccentFillColorDefault, also when nothing is rated yet; the empty stars keep their color (WinUI dims them to ControlAltFillColorTertiary, which nearly hides them). Each star owns half of the gaps beside it, so the pointer never falls between stars. With `HalfRating` the left half of a star gives x.5. The value is taken where the button is released. With `IsClearEnabled` (default False, unlike WinUI, because the hover preview equals the current value and a click there would clear it unexpectedly) a click on the current rating clears it (Value -1); dragging off the left side clears too (without it: the lowest value). Keys: Left/Down and Right/Up step by one (0.5 with HalfRating), Home clears (or sets the lowest value), End sets MaxRating. `IsReadOnly` blocks both. Event `OnValueChanged`. `IsReadOnly` blocks both. Event `OnValueChanged`.
- **Pixels:** compared with WinUI Gallery at 100 % (dark): star positions and shapes equal, max difference 37 levels in the glyph anti-aliasing; the caption sits on the same pixels (its font renders a little heavier).

## TCWSFMXRailButton

A navigation rail button as on the left rail of the Microsoft Store app: the icon above a short label (palette page **CWStudio_Buttons**, unit `CWSFMX.WinUI.RailButton`). `TCWSFMXNavigationView` with `PaneStyle = npsStore` uses the same painting.

- **Look** (measured on Microsoft Store, dark, 100 %): item 72 x 62, backplate inset 4,0,4,4 (64 x 58) with radius 4. The icon is 20 px, 12 px below the top, in TextFillColorTertiary. The label is Segoe UI Variable Small 10 px in TextFillColorSecondary. A label wider than the backplate is drawn smaller until it fits, as Store does. Selected: the backplate is ControlSolidFillColorDefault, the label is hidden and the icon is centered in AccentFillColorDefault. The pill is 4 x 24 at the left edge, 1 px above the center. Pressed: SubtleFillColorTertiary and the icon in TextFillColorPrimary. Pointer over: SubtleFillColorSecondary (Store shows no hover backplate; this follows WinUI). The demo labels sit on the same pixels as the Store labels.
- **Properties**: `Text`, `Icon`, `SelectedIcon` (empty = `Icon`), `IsSelected`, `GroupName` (buttons of one parent with the same group select one at a time; without a group a click toggles), `ButtonSize` (`rbsCompact` 48 x 44, icon only, the text is the hint / `rbsStandard` 72 x 62, Microsoft Store / `rbsLarge` 88 x 76, 24 px icon and 12 px label / `rbsCustom`: your own `Width` x `Height` with `IconSize` (default 20) and `FontSize` (default 10; 0 = icon only, the text is the hint), the icon and label centered as a block, the pill scaled to the backplate), `PillPosition` (`rppLeft`, `rppTop`, `rppRight`, `rppBottom` for a bottom bar, `rppNone`), `HideTextWhenSelected` (default True, as in Store), `ShowBadge` (accent dot), `AccentColor`, `Animations` (the pill grows in from its center, 600 ms; inside a group it moves as in NavigationView: the old pill stretches toward the new button inside its own backplate, 200 ms, then the new one shrinks into place from the facing edge, 400 ms). A control bigger than its size keeps the layout centered.
- **Input**: click, Enter / Space; inside a group the arrow keys select the previous / next button (top to bottom, then left to right). Event `OnSelectedChanged`, plus `OnClick`.

Demo: `WinUI3Demo.exe -rail [-light|-dark] [-railbtn RailStd2] [-railbtnanim RailStd3]`.

## TCWSFMXInfoBadge

The WinUI 3 `InfoBadge` (palette page **CWStudio_Labels**, unit `CWSFMX.WinUI.InfoBadge`): a dot, an icon or a number that draws attention to an item, e.g. on a button or a navigation item.

- **Kinds:** `Value` -1 with no icon is a 4 x 4 dot; an `Icon` (or `ShowStyleIcon`) gives a 16 x 16 circle with an 8 px glyph; `Value` >= 0 gives a 16 px high pill with the number at 11 px (minimum 16 wide, the text plus 4 px on each side). `MaxValue` > 0 caps the number ("99+").
- **Styles** (`Style`): `sbsAccent` (AccentFillColorDefault), `sbsAttention`, `sbsInformational` (SystemFillColorSolidNeutral), `sbsSuccess`, `sbsCaution`, `sbsCritical` (SystemFillColor*), with the glyphs of the Gallery style icons. `FillColor` / `ForegroundColor` override the theme. Disabled uses AccentFillColorDisabled.
- `AutoSize` (default) sizes the control from the kind; `CornerRadius` -1 (default) is half the height. `HitTest` is False by default, so a badge on a button does not take its clicks.
- **Geometry** measured on WinUI Gallery at 100 % (dot 4 x 4, "10" 19 x 16, icon glyph in the 8 x 8 box at 4,4); not compared pixel by pixel.

Demo: `WinUI3Demo.exe -infobadge [-badgedisabled]`.

## TCWSFMXMenuBar

The WinUI 3 `MenuBar` (palette page **CWStudio_Menus**, unit `CWSFMX.WinUI.MenuBar`). Its menus come from a `TCWSFMXPopupMenu` (`Menu`): every visible top level item is a title ("&" marks the access key) and its children are the menu, opened as the WinUI flyout of the popup menu. A title without children is a command.

- **Look** (MenuBar_themeresources.xaml, measured on Gallery): 40 px high; titles are the text width + 20 px, 32 px high, 4 px from the top and 8 px apart (File 41, Edit 44, Help 49 px wide). Pointer over SubtleFillColorSecondary, pressed and open SubtleFillColorTertiary. The flyout opens with its left edge on the title's left edge, its border 1 px under the title.
- **Input:** with a menu open, moving the pointer to another title opens that menu; Left / Right inside a menu move to the neighbour menu (the root level only; submenus keep Left / Right). Keyboard focus: Left / Right / Home / End move between titles, Enter / Space / Down open the menu, Alt + access letter opens it from anywhere on the form. A press on the title of the open menu closes it.
- `FillColor`, `TextColor` override the theme.
- `TCWSFMXPopupMenu.PopupItem(Item, X, Y)` (new) opens the children of one item, and `OnNavigateOut` reports Left / Right at the root of the flyout.

Demo: `WinUI3Demo.exe -menubar [-mbopen N] [-mbhover N] [-mbpress N] [-mbfocus N]`.

## TCWSFMXCommandBar

The WinUI 3 `CommandBar` (palette page **CWStudio_Menus**, unit `CWSFMX.WinUI.CommandBar`): app bar buttons with an overflow menu behind the More ("...") button.

- **Commands:** `PrimaryCommands` and `SecondaryCommands` are collections of `TCWSFMXAppBarCommand` with `Kind` (`cbkButton`, `cbkToggle` (AppBarToggleButton, `IsChecked`), `cbkSeparator`), `Text`, `Icon`, `Enabled`, `Visible`, `Hint`, `ShortCut` (runs the command from anywhere on the form, shown in the overflow menu), `DropDownMenu` (a submenu in the overflow menu), `Tag` and `OnClick` (the command is the Sender).
- **Layout:** `DefaultLabelPosition` `clpBottom` (68 px wide buttons, 16 px icon above a 12 px label; the bar is 64 px high), `clpRight` (icon then label, 48 px high) or `clpCollapsed` (icons only, 48 px high). `CommandAlignment` `cmaRight` (default) or `cmaLeft`. `OverflowButtonVisibility` `obvAuto` / `obvVisible` / `obvCollapsed`. With `IsDynamicOverflowEnabled` (default) primary commands that do not fit move into the overflow menu, from the end. `AutoSize` (default) sizes the bar to its commands when it is not aligned (so it never overflows; turn it off or align the bar for dynamic overflow) and sets the height otherwise.
- **Overflow menu:** the overflowed primary commands, a separator, then the secondary commands, as the WinUI menu flyout (at least 160 px wide), right-aligned under the bar. While it is open the bar shows the open look (AcrylicBackgroundFillColorDefault, 1 px CardStrokeColorDefaultSolid border). `IsOpen`, events `OnOpened` and `OnClosed`.
- **Input:** Left / Right / Home / End move the keyboard focus between the commands and More, Enter / Space run them. Toggle commands checked: AccentFillColor Default / Secondary / Tertiary.
- **Deviation:** WinUI hides the bottom labels of a closed bar (compact mode); here they always show, as in the Gallery samples.
- **Geometry** measured on Gallery (Add 71, Edit 69, Share 79, More 48 px wide, the first button 4 px from the left edge); not compared pixel by pixel.

Demo: `WinUI3Demo.exe -commandbar [-cmdopen] [-cmdwidth W] [-cmdhover N] [-cmdpress N] [-cmdfocus N]` (N -2 is the More button).

## TCWSFMXColorPicker

The WinUI 3 `ColorPicker` (palette page **CWStudio_Edits**, unit `CWSFMX.WinUI.ColorPicker`), vertical layout, 312 px wide.

- **Parts:** the 256 x 256 spectrum (`ColorSpectrumShape` `cssBox`: hue across, saturation down; `cssRing`: hue clockwise from red on the right, saturation outwards) with the 44 px preview 12 px to its right (`PreviousColor` fills its lower half); the value slider (black to the full color); the alpha slider over a checkerboard; the color model box (RGB / HSV, `ColorModel`) with the hex box; one text box per channel with its name 8 px to its right.
- **Visibility** as in WinUI: `IsColorSliderVisible`, `IsAlphaEnabled`, `IsAlphaSliderVisible`, `IsAlphaTextInputVisible`, `IsColorChannelTextInputVisible`, `IsHexInputVisible`, `IsColorPreviewVisible`, `IsMoreButtonVisible` (the text boxes fold behind a More / Less button). `AutoSize` (default) sets the height.
- **Color:** `Color` (TAlphaColor), or `SetHSV(Hue, Saturation, Value, Alpha)`; the picker keeps hue, saturation, value and alpha, so the hue survives a gray. The text boxes apply on Enter or when they lose the focus (hex `#RRGGBB` or `#AARRGGBB`). Event `OnColorChanged`.
- **Look:** the selection is a 16 px ring, 2 px wide, black on light colors and white on dark ones, clipped by the spectrum. The slider tracks are 12 px high with 6 px corners; the thumb is an 18 px circle (ControlSolidFillColorDefault with the elevation ring) with a 10 px inner dot (TextFillColorPrimary) that shrinks while it is dragged.
- **Input:** drag on the spectrum or a slider; the arrow keys move the last used part (Shift: 10 steps).
- **Geometry** measured on Gallery (dark, 100 %): the spectrum, preview, slider, model / hex row and channel rows stand on the same coordinates; not compared pixel by pixel.

Demo: `WinUI3Demo.exe -colorpicker [-cpcolor RRGGBB] [-cpring] [-cpalpha] [-cpmore] [-cpfocus 1|2|3]`.

## TCWSFMXPersonPicture

The WinUI 3 `PersonPicture` (palette page **CWStudio_Shapes**, unit `CWSFMX.WinUI.PersonPicture`), the FMX counterpart of the VCL `TCWSAvatar`.

- **Content**, in the order of WinUI: `IsGroup` shows the People glyph; a `ProfilePicture` (TBitmap) fills the shape, scaled and center cropped (UniformToFill); otherwise `Initials`, or the initials of `DisplayName` (as the WinUI InitialsGenerator: the first letter of the first and the last word, a trailing group in brackets dropped, so "Anna Maria Nowak (IT)" gives "AN"); with neither, the Contact glyph.
- **Look** (PersonPicture.xaml / PersonPicture_themeresources.xaml): 96 x 96 by default; ControlAltFillColorQuarternary with a 1 px CardStrokeColorDefault edge; the initials SemiBold in TextFillColorPrimary at 42 % of the size, centered on their ink (TextLineBounds Tight). WinUI keeps the control square; here the picture is the square of the shorter side, centered.
- **Badge**: `BadgeImage` wins over `BadgeNumber` (1 to 99, above that "99+"), which wins over `BadgeGlyph` (Segoe Fluent Icons). A circle half the size of the picture in AccentFillColorDefault at the top right, sticking out 4 px (PersonPictureBadgeGridMargin 0,-4,-4,0); the text in TextOnAccentFillColorPrimary at 60 % of the circle. As in WinUI, "99+" is wider than the circle on the default size.
- **Extensions** (as the VCL `TCWSAvatar`): `Shape` `ppsCircle` (default) / `ppsRoundedRect` (`CornerRadius`, default 8) / `ppsSquare`; `FillColor`, `BorderColor`, `ForegroundColor` (Null = theme; on a `FillColor` of your own the initials are black or white, whichever reads better).
- Not a tab stop and `HitTest` False by default (IsTabStop False in WinUI); `OnClick` works once `HitTest` is on.
- **Geometry** checked on WinUI Gallery (dark, 100 %): "JD" in the 96 px circle is 44 x 28 px at the same height, at most 1 px off horizontally (WinUI rounds the text to whole pixels). Gallery has no badge sample, so the badge follows the template numbers only.

Demo: `WinUI3Demo.exe -personpicture [-ppname "Name"] [-ppbadge N] [-ppgroup] [-ppscroll]`.

## TCWSFMXAutoSuggestBox

The WinUI 3 `AutoSuggestBox` (palette page **CWStudio_Edits**, unit `CWSFMX.WinUI.AutoSuggestBox`): a TCWSFMXTextBox with a list of suggestions that opens under it while the user types (the themed list popup of the ComboBox; typing goes on with the list open).

- **Suggestions:** with `AutoFilter` (default) they are the `Items` that contain the typed text (case-insensitive); with AutoFilter off the application fills `Suggestions` in `OnTextChanged`, which fires only for typing.
- **Choosing:** Up/Down move through the list, Enter or a click chooses a suggestion: the text becomes the suggestion, then `OnSuggestionChosen(Index)` and `OnQuerySubmitted(Text, Index)` fire. Enter with nothing highlighted submits the typed text (index -1). Escape closes the list.
- The list opens under the box and never covers it: it grows up to `MaxSuggestionListHeight` (374, AutoSuggestListMaxHeight of WinUI) and to the screen edge, then scrolls; it opens over the box only when there is more room there. `MaxSuggestionCount` (default 0) sets the limit as a number of suggestions instead: N shows exactly N items before the list scrolls, the same count at every DPI scale (heights are in effective pixels, like WinUI).

- `ShowQueryButton` shows the query button (Find glyph) in place of the clear button; a click on it submits the text.
- The list uses the ComboBox item look; it has not been compared with the Gallery suggestion list pixel by pixel.

## TCWSFMXToolTip

The WinUI 3 `ToolTip` for the `Hint` of every control (palette page **CWStudio_Forms**, unit `CWSFMX.WinUI.ToolTip`, non-visual). Drop one `TCWSFMXToolTip` anywhere in the application, for example on the main form. From then on, every control with a `Hint` (`ShowHint`, `ParentShowHint`, the `short|long` hint format, action hints) shows a WinUI tooltip on every form of the application instead of the native Windows tooltip that FMX uses. If a control has no hint of its own, the tooltip of the nearest parent with a hint is shown.

- **Look** (ToolTip_themeresources.xaml): 12 px text in TextFillColorPrimary, Padding 9,6,9,8, a 1 px SurfaceStrokeColorFlyout border, ControlCornerRadius 4, and the in-app acrylic background (`Acrylic`, Windows 11 with transparency effects on; otherwise the fallback color F9F9F9 / 2C2C2C). A one-line tooltip is 32 px high. The text wraps at `MaxWidth` (320, border and padding included). The window gets a DWM shadow. It never takes the mouse or the keyboard, and it does not close an open menu.
- **Timing** (ToolTipService of microsoft-ui-xaml):
  - It opens 2 × the system mouse hover time after the pointer comes to the control (800 ms by default, `InitialDelay`).
  - It opens after 1.5 × that time when another tooltip was open less than 200 ms before, for example along a tool bar (`ReshowDelay`).
  - It closes when the pointer leaves the control, on any mouse button, and after the system message duration (5 s by default, `ShowDuration`; -1 keeps it open). It then opens again only on another control.
- **Placement:** 20 px from the pointer (DEFAULT_MOUSE_OFFSET), centered above it (`Placement = ttpTop`, the WinUI default). It flips to the other side when there is no room, and stays on the monitor. `ttpBottom`, `ttpLeft` and `ttpRight` are the other sides.
- **Per control:** `OnShowToolTip(Sender, Control, var Text, var Placement, var Show)` changes the text or the side, or cancels the tooltip. `ShowFor(Control, Point)` opens a tooltip from code, `Hide` closes it, `IsOpen` and `Target` tell the state.
- `Enabled = False` gives the hints back to FMX.
- Windows only; on other platforms FMX shows its own hints.
- Not implemented: tooltips opened by keyboard focus or touch, and the fade animation.

## TCWSFMXTrayIcon

An icon in the notification area (system tray), the FMX counterpart of `TTrayIcon` of the VCL (palette page **CWStudio_Forms**, unit `CWSFMX.WinUI.TrayIcon`, non-visual): `Visible`, `Hint`, `VectorIcon`, `Icons` / `IconIndex`, `Icon`, `Animate`, `PopupMenu` (a `TCWSFMXPopupMenu` opens as the WinUI flyout), balloons and the mouse events.

- **Hide to tray:** `HideToTray` hides all forms and the task bar button of the application, so only the icon stays; `RestoreFromTray`, or `Show` of the main form, brings them back. `InTray` tells the state, `OnHideToTray` and `OnRestoreFromTray` report the changes.
- **`MinimizeToTray`** (default False): minimizing the application, in any way, hides it in the tray.
- **`StartInTray`** (default False): the application starts with the icon only, without showing a window or leaving a task bar button. It can also be set in `OnCreate` of the form, for example `TrayIcon1.StartInTray := FindCmdLineSwitch('tray');`. Leave `Visible` of the main form False. `OnShow` fires when the form is shown for the first time. FMX creates the task bar button with the first form, so it can flash while the form loads; `TCWSFMXTrayIcon.PrepareStartInTray` in the .dpr before `Application.CreateForm` prevents that (call it only when the application starts in the tray).
- **`RestoreOnClick`** (default True): a click on the icon restores the application from the tray.
- `HideToTray` and `StartInTray` set `Visible` of the icon to True; `Visible := False` restores an application that is in the tray.
- To hide with the close button, set `CanClose := False` in `OnCloseQuery` and call `HideToTray`; let "Exit" of the tray menu close for real.
- Windows only.
- Demo: page *PopupMenu*; switches -tray (start in the tray) and -traymin (minimize to the tray).

## TCWSFMXRepeatButton

The WinUI 3 `RepeatButton` (palette page **CWStudio_Buttons**, unit `CWSFMX.WinUI.RepeatButton`): the look of TCWSFMXButton, but `OnClick` fires when the button is pressed and then every `Interval` ms (default 250) after `Delay` ms (default 250) while it stays pressed and the pointer stays over it. Holding Space repeats the same way; releasing the button or the key fires nothing.

## TCWSFMXNumberBox

The WinUI 3 `NumberBox` (palette page **CWStudio_Edits**, unit `CWSFMX.WinUI.NumberBox`), a TCWSFMXTextBox that holds a number (header, placeholder and clear button come from the text box).

- **Value** (Double, NaN = empty) is committed from the text on Enter and when the box loses the focus. `AcceptsExpression` evaluates expressions (`+ - * / ^`, parentheses, unary minus; `1 + 2^2` gives 5). Text that is not a number puts the last value back (`ValidationMode` nbvInvalidInputOverwritten) or stays (nbvDisabled).
- **Range and steps:** `Minimum`, `Maximum`, `SmallChange` (Up/Down keys, the mouse wheel while focused), `LargeChange` (Page Up/Page Down), `IsWrapEnabled`. `FractionDigits` (-1 = shortest text) rounds the value and fixes the decimals.
- **SpinButtonPlacementMode** nbsInline shows the up/down RepeatButtons inside the box (32 px wide, 4 px from the frame, transparent until hovered, 12 px chevrons; holding repeats the step); the text column ends 72 px before the right edge as in the template. nbsHidden (default) has none. The Compact popup mode of WinUI is not implemented.
- **Pixels:** compared with WinUI Gallery at 100 % (dark): the expression box with header and placeholder max difference 16 levels; the inline box differs only in the anti-aliasing of the chevrons and in the "0" glyph of the FMX edit text.

## TCWSFMXTextBox

The WinUI 3 `TextBox` (palette page **CWStudio_Edits**). It and `TCWSFMXPasswordBox` share the base class `TCWSFMXCustomTextBox`, which paints the frame, the header and the placeholder, hosts the inner edit and leaves one button inside the box on its right to the descendant.

- **Look** (from TextBox_themeresources.xaml): a 32 px high box (TextControlThemeMinHeight) with ControlCornerRadius 4, a 1 px border whose bottom edge is the TextControlElevationBorderBrush, Padding 10,5,6,6, the 14 px ControlContentThemeFontSize, an optional `Header` 8 px above the box (TextBoxTopHeaderMargin) and the DeleteButton of the template (a 30 px column, the 12 px E894 glyph, inner margin 0,4,4,4, and a fill measured at 28 x 24 px). Set only `Width`: the height follows the layout, and `Header` makes the control taller by the header line and its gap.
- **Text input** is an FMX `TEdit` inside the control, transparent and with its own style objects, so the caret, the selection, the clipboard, undo and IME are the platform ones; the fill, the border, the header, the placeholder and the clear button are painted here from the WinUI tokens.
- **States:** fill ControlFillDefault / Secondary (pointer over) / InputActive (focused) / Disabled; the sides and the top of the border are ControlStrokeDefault, the bottom edge ControlStrongStrokeDefault at 1 px at rest and the accent at 2 px while focused (TextControlBorderThemeThicknessFocused 1,1,1,2); the disabled border is ControlStrokeDefault all round. Text TextFillPrimary, placeholder TextFillSecondary, everything TextFillDisabled when disabled.
- **Clear button:** `ShowClearButton` (default `True`) shows the DeleteButton while the box has the focus and holds text; a click clears the text and keeps the focus, and `ReadOnly` hides it. Its fill is SubtleFillSecondary under the pointer and SubtleFillTertiary while pressed, with the glyph in TextFillSecondary / Tertiary.
- **Pixels:** at 100 % scaling the frame is rasterized with corner coverage tables measured on WinUI Gallery; at other scales it is drawn as an anti-aliased path. Diffed against Gallery at 100 % in a 32 px box: dark and light, at rest and focused, plus a hovered dark capture — the maximum delta is 3 of 255 on at most nine pixels per state, and everything else is within 2 levels. The ink of `Hmg` starts at x = 12 and covers rows 11..23, as on Gallery, and does not move when the focused bottom edge grows to 2 px. The hovered and pressed fill of the clear button covers 28 x 24 px, from 32 px to 4 px before the right edge of the frame and 4 px from its top and bottom, and the 10 ink columns of its glyph end 11 px before the right edge — all as measured; the 30 px DeleteButton of the XAML with its 0,4,4,4 margin does not reconcile with that capture, so the painted rect follows the measurement, while the point where the text is clipped once the button appears is not measured. The disabled state has no Gallery reference yet, so its colors come from the XAML tokens only.
- **Deviations:** FMX draws one text color per line, so selected text keeps TextFillPrimary instead of the white TextOnAccentFillSelectedText of WinUI (the selection background is the WinUI token). The FMX text layout rounds the glyph advances on its own, so a word drifts by about 1 px every few characters (in `Hmg` the `g` lands one pixel left of Gallery), and the caret keeps the FMX line box: 20 px against the 19 px of WinUI, one pixel higher at the top.
- **Colors of your own:** `AccentColor` gives this box its own accent (the focused bottom edge and the selection), `TextColor` the color of the text and `FillColor` the fill at rest; all are `Null` (= the WinUI token) by default. The disabled state always keeps the WinUI tokens.
- Single line only: multi-line text and a password box of its own are separate controls.

## TCWSFMXPasswordBox

The WinUI 3 `PasswordBox` (palette page **CWStudio_Edits**).

- **Look** (from PasswordBox_themeresources.xaml): the frame of the TextBox — on WinUI Gallery the frame of a PasswordBox and the frame of a TextBox are identical, pixel for pixel in both themes — with the RevealButton of the PasswordBox template instead of the clear button: the 12 px F78D glyph in a 30 px column with the inner margin 0,4,4,4. The class is a descendant of the shared `TCWSFMXCustomTextBox`, so `Header`, `PlaceholderText`, `ReadOnly`, `MaxLength`, `TextAlign`, the color overrides and the events work exactly as in `TCWSFMXTextBox`.
- **The password:** `Password` holds the text and `PasswordChar` the character it is shown with — U+25CF, the dot of WinUI, by default.
- **Reveal:** `RevealMode` is the PasswordRevealMode of WinUI. `cprmPeek` (the default) shows the reveal button while the box has the focus and holds text, and reveals the password as long as that button is held down (the peek of WinUI, confirmed on Gallery: it reveals on press and hides on release); `cprmHidden` never reveals and shows no button; `cprmVisible` always shows the text. `OnReveal` fires at both ends of a peek and `Revealed` tells which way. Toggling the mask keeps the caret and the selection where they were and fires neither `OnChange` nor `OnChangeTracking`.
- **States:** the reveal button is SubtleFillSecondary under the pointer and SubtleFillTertiary while pressed, with the glyph in TextFillSecondary / Tertiary — the tokens of the TextBox clear button. The XAML gives the checked (revealing) button no visual state of its own, so it looks the same while it reveals.
- **Pixels** (measured at 100 % against WinUI Gallery, a 32 px box): the frame diffs are those of `TCWSFMXTextBox` (maximum delta 3 of 255). The fill of the reveal button covers 26 x 22 px, 5 px from the right, the top and the bottom edge of the frame — 1 px smaller on every side than the clear button of the TextBox, because this template's ButtonLayoutGrid has no BackgroundSizing and paints its background inside its 1 px border — and the 12 ink columns of its glyph end 12 px before the right edge. The dots are 6 px wide over rows 14..19. Gallery puts them on non-integer advances (the first six of `Hmgabc` at x = 12, 20, 29, 38, 46, 55); FMX rounds every advance and puts them at 12, 20, 29, 37, 46, 54, so the first three match and a long password drifts by about 1 px every few characters, the same deviation as the text of a TextBox.
- **Clipboard:** the box swallows Ctrl+C, Ctrl+X, Ctrl+Insert and Shift+Delete, so a revealed password never reaches the clipboard - FMX only blocks a copy while the edit itself is masked. `TCustomEdit.CopyToClipboard` is not virtual, so a direct call to it, the Copy item of the default FMX context menu of the edit included, still copies a revealed password.
- **Not measured yet:** the disabled state has no Gallery reference.

## TCWSFMXMemo

The multi-line WinUI 3 `TextBox` (`AcceptsReturn="True"`, palette page **CWStudio_Edits**). WinUI has no separate multi-line control; the single-line `TCWSFMXTextBox` hosts an FMX `TEdit`, which holds one line only, so the multi-line box is a control of its own around an FMX `TMemo`, named after the Delphi pair `TEdit` / `TMemo`.

```pascal
Notes := TCWSFMXMemo.Create(Self);
Notes.Parent := Self;
Notes.SetBounds(16, 16, 320, 120);
Notes.Header := 'Notes';
Notes.PlaceholderText := 'Type a few lines';
Notes.Lines.Add('First line');
```

- **Look:** the frame of `TCWSFMXTextBox` from the same tokens and corner tables (ControlCornerRadius 4, the strong bottom edge at rest and the 2 px accent edge while focused, Padding 10,5,6,6, the 14 px body font, the optional `Header`), over the whole height of the control below the header. The text starts at the top. WinUI hides the clear button of the template while `AcceptsReturn` is set, so the memo has no inner button.
- **Text:** `Lines` (published) and `Text` hold the text; `ReadOnly`, `MaxLength`, `CharCase`, `TextAlign`, `SelStart` / `SelLength` / `SelText` and the inner `Memo` work as in FMX. `WordWrap` (TextWrapping, default True) wraps long lines; False keeps them whole and scrolls sideways. Enter starts a new line, even on a form with a default button, and Tab moves the focus, as in WinUI.
- **Scrolling:** the WinUI scroll bars of `TCWSFMXScrollBox` (the same `TCWSFMXScrollBar`, through the `ICWSFMXScrollBarHost` interface) lie over the text inside the border: a needed bar is always visible as a 2 px indicator, expanded with the track and the arrows when the pointer rests on it. The mouse wheel scrolls smoothly (`SmoothScrolling`) by max(48, 15 % of the viewport) per notch. The inner memo keeps the caret in view while typing.
- **Colors:** `AccentColor`, `TextColor` and `FillColor`, as on `TCWSFMXTextBox`.
- **Pixels** (measured at 100 % against the multi-line sample of WinUI Gallery, dark theme, three lines in a 69 px box): the frame, the fill and the accent edge match; the line pitch is 18.62 px on both sides (13 px of border and padding plus 3 x 18.62 makes the 69 px Gallery box); the ink of the first line covers the same rows (10..23, 'l' and 'H' tops on rows 10 and 11), the third line starts on the same row as Gallery (47), and the second line lands 1 px lower than Gallery (29 against 28) because FMX rounds the fractional line positions its own way.
- **Deviations:** WinUI grows a box without a fixed height with its text; the memo keeps the `Height` it is given and scrolls instead. As in the TextBox, FMX draws the selected text in the normal text color and rounds glyph advances on its own. The disabled state and the light theme have no Gallery reference yet.

## TCWSFMXTableView

The WinUI 3 `TableView` (`Microsoft.UI.Xaml.Controls.Tabular`, shown by WinUI Gallery 3.0 as an experimental control; palette page **CWStudio_Grids**, the page of the VCL grids). It is a table of rows and developer-defined columns. The control keeps its own rows of text.

- **Columns editor** in the IDE (both table views): double click the table, or "Edit Columns...", or "..." of `Columns` / `Buttons`. The same themed editor as the PopupMenu items: columns in a tree with their buttons as sub items, Add column / button, Delete, Move up / down, Indent / Outdent (a button only moves between columns), and the property panel. On `TCWSFMXDBTableView`, **Add fields** adds a column for each field without one; `FieldName` lists the fields of the dataset.

```pascal
Table := TCWSFMXTableView.Create(Self);
Table.Parent := Self;
Table.SetBounds(16, 16, 480, 280);
Table.Columns.Add('ID', 80).CanSort := False;
Table.Columns.Add('Name', 220);
Table.AddRow(['1', 'Item 1']);
Table.AddRow(['2', 'Item 2']);
```

- **Data:**
  - `Rows` (published) holds one line per row, with the cells separated by `Delimiter` (default `;`). It can be edited in the Object Inspector.
  - In code, use `AddRow`, `DeleteRow`, `Clear` and `Cells[Column, Row]`. The row index of `Cells` is the source row, that is, the order in which the rows were added.
  - `BeginUpdate` / `EndUpdate` hold the repaint while you fill the table. `AddRow` is fast without them too (it splits only the new row); `Rows.Add` in a loop needs `Rows.BeginUpdate`.
  - Only the rows in view are painted.
- **Virtual rows** (`VirtualMode`, default False): the application keeps the data and the table asks for the cells in view, as `IItemsRangeInfo` and `ISupportIncrementalLoading` do in WinUI. A table of 1,000,000 rows opens and scrolls like one of ten.

  ```pascal
  Table.VirtualMode := True;
  Table.RowCount := 1000000;
  Table.OnGetCellText := TableGetCellText;
  Table.OnRangeNeeded := TableRangeNeeded;

  procedure TForm1.TableGetCellText(Sender: TObject; const AColumn: TCWSFMXTableColumn;
    const ARow: Integer; var AText: string; var ALoaded: Boolean);
  begin
    ALoaded := FStore.HasRow(ARow);           // False: the cell shows a placeholder
    if ALoaded then
      AText := FStore.Text(ARow, AColumn.Index);
  end;

  procedure TForm1.TableRangeNeeded(Sender: TObject; const AFirst, ALast: Integer);
  begin
    FStore.LoadAsync(AFirst, ALast,           // your own loader, in a thread
      procedure(AFrom, ATo: Integer)          // called back through TThread.Queue
      begin
        Table.InvalidateRows(AFrom, ATo);
      end);
  end;
  ```

  - `RowCount` is writable. It is stored in the form only in `VirtualMode`; a value written before waits for it. More rows at the end leave the cached rows, the selection and an open edit alone.
  - `OnGetCellText` must return at once. Loaded texts are cached (64 pages of 100 rows, the page used longest ago is dropped), so hovering and repainting do not ask again. With `ALoaded` False the cell shows a grey bar (`ControlAltFillColorQuarternary`) and is asked for again at the next paint; it cannot be edited and fires no `OnGetCellStyle`, `OnDrawCell` or `OnCellClick`, and its buttons and stars take no pointer. The row can still be selected. The answer is per cell, also for `tckButtons` columns. `IsCellLoaded(Column, Row)` tells the state.
  - `OnRangeNeeded(AFirst, ALast)` names the visible rows plus one viewport before and after them whenever that range changes: scrolling, resizing, another density or row count, `VirtualMode`, `RefreshData`. It comes from the message loop, never from a paint or a setter, at most every 100 ms while the table scrolls, and always for the final position.
  - `OnLoadMore` fires when that range reaches the last row, or while there are no rows, if `HasMoreItems` is True (default False). It fires once until `RowCount` changes, `HasMoreItems` is written again (e.g. after a failed load) or `RefreshData` runs. Set `HasMoreItems` False when there is nothing more.
  - `InvalidateRows(AFirst, ALast)`: these rows changed or have arrived. Selection and scroll position stay and `OnRangeNeeded` does not fire. `RefreshData`: everything changed (a filter, another query); the range is asked for again, so do not call it from `OnRangeNeeded`. Both are for the UI thread only.
  - Sorting is up to the application: a header click sets `SortColumn` / `SortDirection` and fires `OnSorted`. Sort the data there; the table then asks for the rows in view again and never reads the others. `SelectedIndex` stays where it is, so move it in `OnSorted` to follow a record. Without sorting set `CanUserSortColumns` to False.
  - Editing writes through `OnSetCellText(AColumn, ARow, AText)`, between `OnCellValueChanging` and `OnCellValueChanged`; without a handler no cell can be edited. There are no delimited lines, so the text may hold the `Delimiter`.
  - The other members: `Rows` are kept but not shown, `AddRow` and `DeleteRow` raise `EInvalidOpException`, `Clear` sets `RowCount` to 0, `Cells` reads `OnGetCellText` and writes `OnSetCellText`, and `SelectedRow` equals `SelectedIndex`.
  - The helpers (index ranges, range tracker, range events, page cache) are in `CWSFMX.WinUI.Virtualization` and have no visual part. Demo: `WinUI3Demo.exe -tableview -tvvirtual [-tvscroll N]`.
- **Columns:** each column has these properties:
  - `Header`.
  - `Width` in pixels. Its last pixel is the vertical grid line.
  - `MinWidth` / `MaxWidth`.
  - `CanResize` and `CanSort`.
  - `SortCycle`: ascending first or descending first.
  - `Alignment` and `Visible`.
  - `Stretch` (`Width="*"`): the column takes the room the other columns leave.
  - `Kind`: what the cells show, drawn from the cell value (an empty value or a NULL field draws nothing).
    - `tckText` (default): the display text.
    - `tckProgress`: a WinUI ProgressBar from `MinValue` (0) to `MaxValue` (100): the 3 px `AccentFillColorDefault` indicator with corner radius 1.5 over the 1 px `ControlStrongStrokeColorDefault` track (ProgressBar_themeresources.xaml). `ShowText` adds the percentage at the trailing edge.
    - `tckRating` (see Editing): the stars of a RatingControl, the cell value of `MaxRating` (5, 1..20): glyphs E735 / E734 at 16 px, 8 px apart, `AccentFillColorDefault` set and `TextFillColorSecondary` unset; a fraction fills a star partly. The stars follow the column `Alignment`.
    - `tckAvatar`: a PersonPicture with the initials of the cell text: `ControlAltFillColorQuarternary` circle with a 1 px `CardStrokeColorDefault` edge, SemiBold initials of 42 % of the circle in `TextFillColorPrimary`, made like the WinUI InitialsGenerator (`WinUIInitials`: first letter of the first and the last word, a trailing bracket group dropped, the person glyph E77B for names not in Latin, Greek or Cyrillic letters). `ShowText` adds the name; a photo from `OnGetCellImage` fills the circle.
    - `tckImage`: a picture of `Images`, the cell value being its index, or the bitmap of `OnGetCellImage`, with the aspect ratio kept. Pictures of the image list are taken between paints (the list ends the paint scene otherwise) and cached.
    - `tckButtons`: the `Buttons` of the column in every row. A button has an `Icon` (a glyph of any font or an SVG path, see Icons), a `Text`, or both; without an icon `ImageIndex` takes a picture of the table `Images`. `Style` is `tbsSubtle` (default, SubtleButtonStyle: no fill until the pointer is over it), `tbsStandard` (`ControlFillColorDefault` with a flat `ControlStrokeColorDefault` edge; WinUI uses the elevation gradient there) or `tbsAccent`. WinUI Button metrics: 11 px padding, corner radius 4, a 16 px icon 8 px before the text, an icon-only button square; 32 px high (22 px in a Compact row), 4 px apart, placed by the column `Alignment`. A button that does not fit is hidden, and so are the ones after it. Hover and pressed use the Subtle / Control / Accent fill tokens; the pressed look shows only while the pointer stays on the pressed button.
      - `OnGetCellButton` changes one button in one row: `AVisible`, `AEnabled`, `AText` and `AGlyph` (replaces the icon, e.g. E735 / E734 for a favourite on / off). It runs for painting and on every pointer move, so keep it cheap and free of side effects. A hidden button keeps its index; a disabled one takes no pointer, so a press there selects the row (element -1), as in WinUI.
      - A click fires the `OnClick` of the button, then the table `OnCellButtonClick`, then `OnCellClick` with `AElement` = the button index; the row is not selected. A handler may delete the row (`DeleteRow(DisplayToSource(ARow))`); when it adds or deletes rows, `OnCellClick` is not fired (its `ARow` would name another row). In `TCWSFMXDBTableView` the cursor first moves to the row (it is the selection there), so `DataSet.Edit`, `Delete` and `Post` in the handler act on the record of the clicked row.
    - `tckLookup`: the text of the cell, with a 12 px ComboBox chevron at the trailing edge while the row is under the pointer or selected (editable cells only). A click selects the row and opens the WinUI ComboBox list (the popup of `TCWSFMXComboBox`) with the selected item over the cell; the chosen item is written to the cell. The items are `Column.Items`, extended per row by `OnGetLookupItems`; in `TCWSFMXDBTableView` a lookup field (`fkLookup`) without `Items` lists its `LookupDataSet` (its cursor stays where it was) and writes the key fields (`KeyFields` from `LookupKeyFields`); an item the lookup dataset lacks is not written. While the list is open the row is remembered (the source row and its line, or a bookmark); when it changed or was deleted, the choice is dropped. Windows only.
    - `Color` (column) colors the bar, the set stars or the circle; `ImageSize` sets the circle or picture (0 = from the row: 32 px Standard, 22 px Compact). Numbers come from the display text ('45', '45 %', '4.5' or '4,5'); `TCWSFMXDBTableView` reads numeric fields directly.
- **Editing** (`ReadOnly`, default True: a table starts read-only, so a click on a rating keeps selecting the row):
  - With `ReadOnly` False on the table and the column, `tckText` cells are edited in place and `tckRating` and `tckLookup` cells take the pointer (`CanEditCell`; the DB view also asks `DataSet.CanModify`, the data link and `Field.ReadOnly`; calculated and aggregate fields stay read-only). A read-only or disabled cell has no parts, so a click selects the row.
  - Text: a WinUI TextBox (`TCWSFMXTextBox`, 32 px, centred in the row, as wide as the column; lower in a Compact row) over the cell. It opens with a double click, a click on the current cell (the cell last clicked, `CurrentColumn`), F2 (the current cell, or the first editable column of the current row) or by typing (the typed character replaces the text; Space still selects the row). Enter commits, Esc cancels, Tab / Shift+Tab commit and edit the next / previous editable text cell (wrapping to the next / previous row), Up / Down commit and move the current row. A press anywhere in the table, a sort, the focus leaving the editor or scrolling the cell out of view commits; a failed commit from these is shown through `Application.HandleException` and dropped. Rows changed under the editor (code, the dataset, another control moving the cursor) drop the edit. An unchanged text writes nothing. The DB view starts with `Field.Text` and writes `Field.Text`, so EditMask, OnGetText / OnSetText and the locale apply; a value the field rejects raises from Enter and leaves the editor open. In code: `EditCell(Column, Row)`, `BeginEdit`, `EndEdit(ACommit)`, `Editing`, `EditColumn` / `EditRow`. Not measured against Gallery (its TableView sample does not edit). `TCWSFMXTableView` keeps its rows as delimited lines, so a text holding the `Delimiter` is refused (an exception; the editor stays open).
  - Rating as RatingControl (controls/dev/RatingControl in microsoft-ui-xaml): one part per star (two with `HalfRating`, the left half giving x.5); each star owns half of the gaps beside it, and the first and last star reach the edges of the cell. While the pointer is over the stars they show that value in `AccentFillColorDefault`; the empty stars keep `TextFillColorSecondary` (WinUI dims them to `ControlAltFillColorTertiary`, which nearly hides them) or `UnsetColor`. The scale animation of the stars under the pointer is not drawn. The value is taken where the button is released (press on star 2, release on star 4 gives 4, on the same cell). With `CanClearRating` (default False) a click on the current value clears it (IsClearEnabled): an empty cell, NULL in a dataset. An empty editable cell shows its unset stars.
  - `OnCellValueChanging(AColumn, ARow, var AValue, var AAccept)` may change or veto the value, `OnCellValueChanged` follows the write. `TCWSFMXTableView` writes `Cells` without sorting again (the row stays in place until the next sort); `TCWSFMXDBTableView` moves the cursor to the row, calls `Edit`, sets the field (`Clear` for an empty value) and `Post`; a failed `Post` cancels the edit and raises (from the list: through `Application.HandleException`).
  - Not yet: keyboard editing (arrow keys on the stars, F4 / Alt+Down for a list).
- **Cell look and clicks:**
  - `OnGetCellStyle` sets the `Fill`, `TextColor`, `FontStyle` (bold, italic, underline, strike out), `Alignment` and `Color` (the bar, stars or circle of the cell kind, e.g. a red, amber or green bar by value) of one cell. Its `AState` tells whether the cell is selected, current, under the pointer (`tcsRowHot` for the row, `tcsHot` for the cell), pressed, focused, disabled or banded. A cell fill lies over the row background, and the hover / selected / pressed fill of the row is drawn again over it, so these states stay visible on colored cells. A disabled table keeps the disabled text color.
  - `OnDrawCell` draws a cell itself, like `TDBGrid.OnDrawColumnCell`. `ARect` is the whole cell (its last pixel is the vertical grid line, drawn after the event), the canvas is clipped to the cell and restored afterwards. `ADefaultDrawing` True (default) draws the normal content after the event; `DefaultDrawCell` draws it from the handler, e.g. before an overlay.
  - `OnCellClick` reports a press and release on the same cell. `AElement` is -1 for the cell itself (the row is selected first) or the index of a part of the cell kind such as a button (the row is not selected). The event comes from the mouse up, so a fast second click is not lost to `OnDblClick`.
  - `ARow` of these events is the display row: `DisplayText[Column, ARow]` reads it, `DisplayToSource(ARow)` gives the index of `Cells` / `Rows`. In `TCWSFMXDBTableView` the record of the row is the active record of the buffer while the event runs, so `DataSet.FieldByName(...)` reads that row.
  - `GetHitInfo(X, Y)` tells what is under a point (header, gripper, cell, body; column, row, element and the cell rect), `CellRect(Column, Row)` gives a cell, and `HoverRow` / `HoverColumn` / `HoverElement` the cell under the pointer; the hover follows the content when it scrolls under a resting pointer.
- **Sorting:** a click on a header sorts by that column, the second click reverses the order, and the third click restores the source order. The sort indicator is drawn at the trailing edge of the header.
  - Numbers compare as numbers and other text compares with `CompareText`. Equal rows keep their source order.
  - `OnCompare` replaces the comparison. `SortBy` sorts from code, and `OnSorted` reports every sort.
- **Selection:**
  - `SelectionMode` is `tsmSingle` (default), `tsmExtended` (several rows) or `tsmNone`.
  - `tsmExtended`: a click selects one row, Ctrl + click toggles a row, Shift + click selects a range, and a drag selects the rows it passes (it scrolls when held above or below the rows). Shift with Up / Down / Page Up / Page Down / Home / End extends the range, Ctrl with them moves the current row only, Ctrl+Space toggles it and Ctrl+A selects all.
    - `IsRowSelected(Row)`, `SelectedCount`, `SelectedIndexes` (display rows), `SelectedRows` (source rows), `SelectRange(From, To, Keep)`, `SelectAll` and `ClearSelection`.
    - `SelectedIndex` is the row picked last; writing it selects this row only. `OnSelectionChanged` fires once per change of the set.
    - The selection follows its rows through a sort, `AddRow` and `DeleteRow`. In `VirtualMode` it stays at its indices. It is kept as ranges, so all of 1,000,000 rows cost nothing.
  - `SelectedIndex` is the selected row in display order and `SelectedRow` is the same row as a source index. `OnSelectionChanged` reports changes.
  - The selected row gets the accent pill.
  - `SelectionUnit` is `tsuRow` (default) or `tsuCell`, which selects cells: one cell with `tsmSingle`, a block of cells or whole columns with `tsmExtended`.
    - A click selects one cell. A drag or Shift + click selects a block; the drag scrolls when held past an edge.
    - Up / Down / Left / Right / Page Up / Page Down move by cells, Home / End go to the first / last column, Ctrl+Home / Ctrl+End to the corners of the table. Shift with them extends the block, Ctrl+A selects all cells and Ctrl+C (or Ctrl+Insert) copies.
    - A click on a header that does not sort (`CanUserSortColumns` or `CanSort` of the column off) selects the column; Ctrl adds or removes one, Shift selects a range. Headers that sort keep sorting.
    - `SelectCells(FromColumn, FromRow, ToColumn, ToRow)`, `SelectColumns(From, To, Keep)`, `IsCellSelected(Column, Row)`, `SelectedColumns`, `SelectedCellCount`. `SelectedCount` and the rows functions tell the rows that hold selected cells.
    - The block is marked by a 30 % accent fill and a 1 px accent edge, drawn over the cell colors. In `OnGetCellStyle` / `OnDrawCell`, `tcsSelected` and `tcsCurrent` are about the cell.
  - `SelectionText` is the selection as text (tab between columns, line break after every row, as Excel pastes it; one cell gives its text only) and `CopyToClipboard` puts it on the clipboard. Both work with `tsuRow` too, where Ctrl+C is left to the application.
  - Keys:
    - Up / Down / Page Up / Page Down / Home / End move and select the current row.
    - Left / Right scroll sideways.
    - Space selects.
    - Tab leaves the table.
    - The keyboard focus rectangle is drawn around the current row.
- **Options:**
  - `Density`: `tdCompact`, `tdStandard` or `tdComfortable`.
  - `GridLines`: `tglAll`, `tglHorizontal`, `tglNone` or `tglVertical`. The header separators always show.
  - `ShowHeader`.
  - `CanUserSortColumns` / `CanUserResizeColumns`. To resize, drag the right edge of a header; a double click on that edge fits a text or lookup column to its header and the rows in view (`OnColumnResized` reports it). A double click in the header (on a gripper or a column) does not raise `OnDblClick`, which is for the rows. A press whose release goes to another window (an `OnDblClick` handler that shows a modal dialog) ends at the next pointer move, when the focus leaves or when the table is disabled, so a resize never keeps following the pointer with no button down.
  - `FrozenColumns`: leading columns that do not scroll sideways.
  - `AutoFitColumns`: fits all columns to the table width. `Width` of a column acts as a proportional weight, `MinWidth` / `MaxWidth` are respected and `Stretch` is ignored. The last column has no gripper (its right edge is the edge of the table); dragging the gripper of another column takes (or gives) the space from the columns to its right, and the new widths become the weights. The table scrolls sideways only when the `MinWidth` of the columns do not fit.
  - `AlternatingRows` with `AlternatingRowColor`, and `RowColor`.
  - `HoverColor`: the fill of the row under the pointer, selected or not. Null (default) keeps the WinUI fill (`SubtleFillSecondary`, or `SubtleFillTertiary` on the selected row). A pressed row takes `HoverColor` 20 % darker when the color is light, 20 % lighter when it is dark (luminance 0.2126 R + 0.7152 G + 0.0722 B against 140), with the same alpha.
  - `EmptyText`: shown while there are no rows.
  - `AccentColor`.
  - `SmoothScrolling`: the WinUI scroll bars (always visible while needed) of `TCWSFMXScrollBox`, through `ICWSFMXScrollBarHost`.
- **Pixels**, measured at 100 % against the BasicTable and the advanced samples of WinUI Gallery 3.0.4:
  - Rows and the header are 30 / 40 / 48 px tall (Compact / Standard / Comfortable), plus a 1 px `DividerStrokeDefault` line under every row while horizontal grid lines show.
  - The header fill is `SubtleFillSecondary`. Header text is SemiBold 14 px and cell text is Regular 14 px, both in `TextFillPrimary`.
  - The vertical lines and the header separators are white (dark theme) or black (light theme) at 16 %.
  - A selected row is `SubtleFillSecondary` with a 3 x 16 px pill in `SystemAccentColor`, 2 px from the left edge.
  - The 1 px outer border is `DividerStrokeDefault`, with the 4 px WinUI corners.
  - Compared with the Gallery BasicTable (row 2 selected), the whole 480 x 250 px table is within 11 levels in the dark theme (6 corner pixels above 8) and within 8 levels in the light theme. The text rows of all three densities land on the same pixel rows as in Gallery.
- **Not measured:** these could not be measured without driving Gallery with the mouse, so they follow other WinUI tokens:
  - Pointer-over and pressed fills use the ListView tokens: `SubtleFillSecondary` / `SubtleFillTertiary`, and `SubtleFillTertiary` for a selected row under the pointer.
  - The sort indicator is the Up / Down glyph of the icon font at 12 px.
- **Deviations:** WinUI moves a current cell with the keyboard; this control moves a current row, or a cell with `SelectionUnit = tsuCell`. Cell editing, grouping and filtering are not part of this release.

## TCWSFMXDBTableView

The `TableView` bound to a `TDataSource` the way VCL `TDBGrid` is: a `DataSource` property and a `TDataLink` (palette page **CWStudio_Grids**). FMX has no data-aware controls of its own (its own route is LiveBindings), and `Data.DB` works in FMX the same way as in VCL. The look, the columns and the options are those of `TCWSFMXTableView`.

```pascal
DBTable := TCWSFMXDBTableView.Create(Self);
DBTable.Parent := Self;
DBTable.SetBounds(16, 16, 480, 280);
DBTable.DataSource := DataSource1;   // DataSource1.DataSet := FDMemTable1
```

- **Current record:** the selected row is the current record, as in `TDBGrid`.
  - A click and the arrow / Page / Home / End keys move the dataset cursor (`MoveBy`, `First`, `Last`). Moving the cursor in code moves the selection.
  - The mouse wheel moves the cursor by one row per notch. The scroll bar moves through the records.
- **Several records:** with `SelectionMode = tsmExtended` the table selects records as `dgMultiSelect` of `TDBGrid` does, with the mouse and keys of `TCWSFMXTableView`.
  - `SelectedBookmarks` gives the selected records (`for B in DBTable.SelectedBookmarks do begin DataSet.Bookmark := B; ... end`), `SelectedCount` their number. `IsRowSelected` knows the rows in view only.
  - The current record is marked apart from the selection. Moving the cursor in code, with the wheel or with the scroll bar leaves the selection alone.
  - The selection survives a sort; deleted records leave it. Closing the dataset clears it.
  - A range or `SelectAll` reads the bookmark of every record in it; `AfterScroll` fires once for a range and not for `SelectAll`. A range needs a dataset that knows `RecNo`.
- **Cells:** `SelectionUnit = tsuCell` works as in `TCWSFMXTableView`. The block is kept as records (bookmarks), so it follows them through a sort. `SelectionText` and Ctrl+C walk over the selected records and return to the current one.
- **Reading records:** only the records in view are read. The data link buffers as many records as the body shows (`BufferCount`).
- **Row count:** the scroll range comes from `RecordCount`. A dataset that does not know its size (-1) scrolls through the buffer only.
- **Columns:** without persistent columns the table shows every visible field.
  - Each column takes its header from `DisplayLabel`, its width from `DisplayWidth` and its alignment from the field.
  - These columns are rebuilt when the dataset opens or its fields change, and they are not stored in the form.
  - Persistent columns (`TCWSFMXDBTableColumn`, with `FieldName`) choose the fields, their order and their widths. An empty `Header` takes the `DisplayLabel`.
- **Sorting:** a header click sets `IndexFieldNames` on datasets that publish it (FireDAC datasets, `TClientDataSet`).
  - FireDAC gets `Field` for ascending and `Field:D` for descending. Other datasets sort ascending only.
  - The third click clears `IndexFieldNames`.
  - `OnSort` with `AHandled := True` replaces this with your own sort.
  - Calculated, lookup and BLOB fields do not sort.
- The runtime package now requires `dbrtl` because it uses `Data.DB`.

## TCWSFMXListView

The WinUI 3 `ListView` (palette page **CWStudio_ListBoxes**). It is a virtualized, owner-drawn list of items: only the items in view are painted, and a list of 1 000 000 items scrolls as fast as one of ten. Each item is laid out by an **item template** that you build in the IDE.

```pascal
List := TCWSFMXListView.Create(Self);
List.Parent := Self;
List.SetBounds(16, 16, 360, 320);
List.ItemTemplate.Preset := lpContact;     // picture, name and company (WinUI Gallery "Contacts")
List.Items.Add('Kendall Collins', 'Adatum Corporation');
List.Items.Add('Henry Ross', 'Adventure Works Cycles');
List.SelectionMode := lsmMultiple;         // check boxes
List.OnItemClick := ContactClick;
```

- **Data:** there are two sources.
  - `Items` is a collection of `TCWSFMXListItem` with `Text`, `Detail`, `Icon`, `ImageIndex`, `Values` (named strings for your own elements), `Enabled`, `Selected`, `Tag` and `Data`.
  - `VirtualMode := True` with `ItemCount` and `OnGetItem` fills a scratch item on demand for each painted row, so the data stays in your own structures.
- **Virtual items** (`VirtualMode`, default False): a list of 1,000,000 items opens, scrolls and selects like one of ten, and its data may come late.

  ```pascal
  List.VirtualMode := True;
  List.ItemCount := 1000000;
  List.OnGetItem := ListGetItem;
  List.OnRangeNeeded := ListRangeNeeded;

  procedure TForm1.ListGetItem(Sender: TObject; const AIndex: Integer; const AItem: TCWSFMXListItem);
  begin
    AItem.Loaded := FStore.HasItem(AIndex);   // False: the item shows placeholders
    if AItem.Loaded then
      AItem.Text := FStore.Name(AIndex);
  end;

  procedure TForm1.ListRangeNeeded(Sender: TObject; const AFirst, ALast: Integer);
  begin
    FStore.LoadAsync(AFirst, ALast,           // your own loader, in a thread
      procedure(AFrom, ATo: Integer)          // called back through TThread.Queue
      begin
        List.InvalidateItems(AFrom, ATo);
      end);
  end;
  ```

  - `OnGetItem` is asked again for each item in view at every paint, and nothing is cached: answer from memory. A `Repaint` is therefore enough to show changed data. The item you read from `ItemData[]` is valid until the next call.
  - Set `AItem.Loaded` False while the data is being loaded. The item then shows placeholders laid out by the template: a bar for a text, a grey area in the form of an icon, a picture, an avatar or a shape, and no buttons. It can be selected and `OnItemClick` fires, but `OnGetElement`, `OnDrawItem` and `OnElementClick` wait for the data. Without `Loaded` everything works as before.
  - `OnRangeNeeded` gives the visible items and one viewport before and after them. It fires when that range changes, from the message loop, at most every 100 ms while the list scrolls; the last range always arrives.
  - `HasMoreItems` with `OnLoadMore` loads a list piece by piece. `OnLoadMore` fires once when the needed range reaches the last item; raise `ItemCount`, or set `HasMoreItems` False when there are no more items. Writing `HasMoreItems := True` again repeats the request, for example after a failed load.
  - `InvalidateItems(AFirst, ALast)` repaints items that arrived or changed. `RefreshItems` is for a new filter or order: it also asks for the range in view again. Both keep the selected indexes. Call them, like everything else, from the UI thread.
  - The selection is stored as ranges of indexes. `SelectedRanges` returns them; after `SelectAll` it is one range, while `SelectedIndices` has an entry per item.
  - `SelectAll`, Ctrl+A and a Shift range do not call `OnGetItem` to ask for `Enabled`, so in `VirtualMode` they also select the items that are not enabled. A click on such an item is still refused. With `Items` they are skipped.
  - The table and the list share `CWSFMX.WinUI.Virtualization`. Demo: `WinUI3Demo.exe -listview -lvvirtual [-lvscroll N]`.
- **Selection:** `SelectionMode` is one of four values.
  - `lsmNone`: no selection.
  - `lsmSingle`: the 3 x 16 px accent pill. Ctrl+click on the selected item clears it.
  - `lsmMultiple`: a 20 px check box in each item.
  - `lsmExtended`: Shift selects a range, Ctrl toggles an item.
  - The selection API is `SelectedIndex`, `Selected[]`, `SelectedCount`, `SelectedIndices`, `SelectedRanges`, `SelectAll`, `ClearSelection`, and `OnSelectionChanged`, which fires once per change. `BeginSelectionChange` / `EndSelectionChange` batch several changes into one event.
- **Keyboard:**
  - Up and Down move between items, and so do Page Up, Page Down, Home and End.
  - Space selects or toggles the current item, and Enter fires `OnItemClick`. Ctrl+A selects all items in the Multiple and Extended modes.
  - The focus rectangle is drawn around the current item after keyboard navigation.
- **Item template** (`ItemTemplate`):
  - **Size and padding:** `ItemHeight` (40 px by default), and `PaddingLeft` / `PaddingRight` (16 / 12 px, from WinUI).
  - **Presets:** `Preset` is one of `lpText`, `lpTextDetail`, `lpIconText`, `lpContact`, `lpImageText`, or `lpCustom`, which it becomes as soon as you change an element.
  - **Elements:** each element of `Elements` is a text, an icon, an image (from `Images`), an avatar (a picture or initials), a shape, or a subtle button.
  - **Element bounds:** an element has `Left`, `Top`, `Width` and `Height` within the content area at `DesignWidth`. `Anchor` decides how it follows a wider or narrower list: `laLeft`, `laRight`, `laStretch` or `laCenter`.
  - **Binding:** `Binding` takes the element's value from the item: `Text`, `Detail`, `Icon`, `ImageIndex`, or `Values[ValueName]`. With no binding, the element shows its own `Text`, `Icon` or `ImageIndex`.
  - **Fallbacks:** an element shows what it has. A text element shows the bound text, then its own `Text`, then its own `Icon`; bound to `Icon`, it prefers the icon of the item, then its own `Icon`. An icon element shows its own `Icon` when the item has none.
  - **Look:** text uses the WinUI type ramp (`TextStyle`) and theme colors (`Foreground`), or your own `Color`.
- **Template designer:** to open it, choose **Edit Item Template...** on the component, or click "..." next to `ItemTemplate` or `Elements` in the Object Inspector.
  - **Elements:** the left side lists the elements. The tool bar has one add button per kind (Text, Icon, Image, Avatar, Shape, Button), deletes and reorders elements, and **Apply preset** restores the elements of the chosen preset.
  - **Preview:** above the elements, a real item of the list is drawn at a zoom of 1 to 3, with dotted lines at the padding.
    - Click an element to select it. Drag it to move it, or drag one of its eight handles to size it.
    - The arrow keys move the selected element by one pixel, and Shift+arrow sizes it.
    - The preview shows the first item of `Items`. Without items, each element shows its own name.
  - **Properties:** select the template node to edit its properties (`Preset`, `ItemHeight`, the padding and `DesignWidth`). Select an element to edit its properties and events.
- **Events:**
  - `OnItemClick` fires for a click on an item.
  - `OnElementClick` fires for a click on a button element; the item does not take that click.
  - `OnGetElement` changes the text, color or visibility of an element for each item.
  - `OnDrawItem` paints an item yourself. Leave `ADefaultDrawing` True to keep the template drawing as well.
- **Colors:** `HoverColor` (the pressed fill is derived from it) and `AccentColor`. `EmptyText` is shown when there are no items.
- **Scrolling:** the WinUI scroll bar of the library (`ICWSFMXScrollBarHost`). It never auto-hides, it expands under the pointer, and the mouse wheel scrolls smoothly.
- **Pixels** (measured at 100 % against WinUI Gallery, dark theme):
  - **Backplate and pill:** the backplate is inset 4 px horizontally and 2 px vertically (36 px tall in a 40 px item), with 4 px corners. The pill sits at the left edge of the backplate and is vertically centered.
  - **Text:** the first character's stem is at x + 17 and its cap top at y + 16. The glyph pixels are identical to Gallery's.
  - **Contacts template:** the 32 px ellipse, the name and the company match Gallery pixel for pixel.
  - **Multiple check box:** placed at x + 14 and vertically centered. Its corners and check mark are drawn from tables measured on Gallery and are identical to it.
- **Not measured yet:**
  - the light theme and the focus rectangle, which have no Gallery reference;
  - grouped lists with headers, which are not implemented.

Demo: `WinUI3Demo.exe -listview [-light|-dark] [-lvmode 0..3] [-lvvirtual] [-lvbutton] [-lvsel a,b] [-lvbasicsel N] [-lvscroll N] [-lvdisabled N] [-lvgallery] [-lvempty] [-lvfocus]`.

## TCWSFMXComboBox

The WinUI 3 `ComboBox` (palette page **CWStudio_Edits**). A single column of strings in a box that drops a themed list window down, closed or editable (`IsEditable`).

```pascal
Combo := TCWSFMXComboBox.Create(Self);
Combo.Parent := Self;
Combo.Width := 200;
Combo.Header := 'Colors';
Combo.PlaceholderText := 'Pick a color';
Combo.Items.Add('Blue');
Combo.Items.Add('Green');
Combo.ItemIndex := 0;          // Text then reads 'Blue'
Combo.OnChange := ColorChanged;
```

- **Class:** a descendant of the shared `TCWSFMXCustomTextBox`, so `Header`, `PlaceholderText`, the color overrides (`AccentColor`, `TextColor`, `FillColor`) and the events come from the same base as `TCWSFMXTextBox`. The inner edit of the base is hidden: the box itself is the tab stop.
- **Look** (from DefaultComboBoxStyle of microsoft-ui-xaml): the closed box is painted like a **Button**, not like a TextBox — `ControlElevationBorderBrush` with the `ControlStrokeSecondary` edge at the top in the dark theme and at the bottom in the light one, `ControlFillDefault` / `Secondary` / `Tertiary` / `Disabled` fills and the 12 px DropDownGlyph chevron 14 px from the right edge.
- **Selection:** `Items` (a `TStrings`), `ItemIndex` (-1 shows the placeholder) and `Text` (the selected string; setting it selects the item with that text). `OnChange` fires whenever the selection changes, from the list, from the keyboard or from code. `ItemIndex` may be streamed from the form before `Items`, so it is clamped against the list in `Loaded`.
- **The list:** a layered, non-activating popup window (`CWSFMX.WinUI.ListPopup.Win`) built on the shared popup base of the menus, with the acrylic fallback fill, the flyout border, 33 px items 4 px apart and the 3 x 16 px accent indicator beside the selected item. It opens with the selected item over the box, as in WinUI. `DropDown`, `CloseUp`, `IsDroppedDown`.
- **The scroll bar** of a list that does not fit behaves like the scroll bar of a WinUI list: a 2 px thumb at rest that waits 0.4 s under the pointer and then grows over 0.07 s into the 12 px track with a 6 px thumb and a solid caret button at each end (0.5 s and 0.13 s back). The 16 px of the two buttons are reserved at every phase, so the thumb only changes width, never position — as in the resolution list of the Windows Settings. The arrows scroll one item and repeat while held, the track pages, the thumb drags, and the items under the bar stop reacting to the pointer.
- **Editable** (`IsEditable := True`): the box takes text from the keyboard and the chevron becomes a 30 x 24 px drop down button with the WinUI hover and pressed fills. The list then opens under the box (above it when the screen leaves no room), the focused box takes the TextBox frame with the accent underline over the combo frame, and Enter or leaving the box fires `OnTextSubmitted` — a text that matches an item selects it. `MaxLength`, `ReadOnly`, `SelectedText` and `OnChangeTracking` come from the base.
- **Keyboard:** F4, Alt+Down, Space and Enter open the list; Esc closes it without changing the selection, Enter takes the item the arrows are on. With the list closed Up and Down move the selection, Home and End go to the first and the last item, and a letter selects the next item starting with it. With the list open a letter or a digit moves the highlight to the next item starting with it and scrolls it into view; Enter takes it. The focus ring is the SystemFocusVisual of a Button, 3 px outside the box, and is shown only after keyboard navigation.
- **Pixels** (measured at 100 % against WinUI Gallery, dark theme, a 200 x 32 box): rest 76 of 6400 pixels differ, hover 65, pressed 96, none by more than 5 levels. 31 to 35 of those pixels are the anti-aliasing of the four corners, where the Gallery ComboBox carries slightly more coverage than the Gallery Button (its row 0 reads `20 20 29 31 34`, a Button `20 20 24 2D 34`) — the shared button painter follows the Button. The rest are single levels of glyph anti-aliasing. The text sits 1 px over the middle of the box (ComboBoxPadding is 5 px on top and 7 px at the bottom) and its ink covers the rows 10..20 at x = 13. A pressed box draws its text in `TextFillTertiary` while the chevron keeps `TextFillSecondary` and only changes its glyph. In the list, the item highlight starts 5 px from the border on the left and the right and 6 px over and under it, with the text 18 px from the border; the item under the pointer is `SubtleFillSecondary` (dark 0x3A over 0x2D, light 0xF1 over 0xF9), the fill the Gallery shows — the `ControlFillSecondary` of the resources is in the light theme the colour of the popup itself. An editable box matches Gallery in its rest, hover, button hover, button pressed and focused states, again apart from the corner anti-aliasing (32 to 37 pixels, max 5).
- **Not measured yet:** the disabled state and the light theme of the box have no Gallery reference, and no Gallery ComboBox list is long enough to scroll — the scroll bar is measured on the Gallery navigation pane, which uses the same WinUI `ScrollBar`.

Demo: `WinUI3Demo.exe -combobox [-light|-dark] [-cbhover] [-cbpress] [-cbfocus] [-cbdisabled] [-cbindex N] [-cbopen] [-cbopenlong] [-cbkey f4|down|up|home|end|<letter>] [-cbetext <text>] [-cbefocus] [-cbehover] [-cbebtnhover] [-cbebtnpress] [-cbeopen] [-cbetoggle]`.

## TCWSFMXCalendarView

The WinUI 3 `CalendarView` (palette page **CWStudio_DateTime**), 300 x 352 px. Month, year and decade views: the header button zooms out to the months of a year and the years of a decade, the arrows and the mouse wheel page the view. Days, months and years animate like WinUI (the month grid scrolls for 220 ms, a change of view zooms and fades, paged years slide), and `Animate = False` turns that off. The drawing and the behaviour live in a control independent core (`CWSFMX.WinUI.CalendarCore`) that the flyout of the date picker reuses.

```pascal
Calendar := TCWSFMXCalendarView.Create(Self);
Calendar.Parent := Self;
Calendar.SelectedDate := EncodeDate(2026, 11, 16);
Calendar.OnSelectedDateChanged := CalendarSelectedDateChanged;
```

- **Properties:** `SelectedDate` (0 = none), `DisplayDate`, `DisplayMode` (`cmMonth`, `cmYear`, `cmDecade`), `SelectionMode`, `FirstDayOfWeek` (`fdwSystem` takes the Windows locale), `Locale` (for example `en-US`), `MinDate`, `MaxDate`, `Animate`.
- **Keyboard:** arrows, Home/End, Page Up/Down, Enter and Space as in WinUI.
- **Pixels** (measured at 100 % against WinUI Gallery, dark theme, a 300 x 352 view): rest 654 of 105600 pixels differ, year view 1444, decade view 670; the differences are anti-aliasing of the glyphs, not geometry.
- **Not measured yet:** the light theme, the disabled state and the focus ring have no Gallery reference. At scales other than 100 % the shapes are drawn as vectors, so the circles are slightly softer than the exact pixels of 100 %.

Demo: `WinUI3Demo.exe -calendarview [-calmode year|decade] [-caldate yyyy-mm-dd] [-calselect yyyy-mm-dd] [-calwheel N] [-calhover day] [-calpress day] [-callocale en-US] [-calsunday] [-calfocus]`.

## TCWSFMXCalendarDatePicker

The WinUI 3 `CalendarDatePicker` (palette page **CWStudio_DateTime**): a 32 px box painted like the closed ComboBox, with the date (or `PlaceholderText`, "Pick a date") and the calendar glyph, that opens the calendar in a flyout window. Picking a day sets `Date` and closes the flyout; the header button zooms out to months and years inside it. The flyout is a native layered window (Windows only) with the same calendar as `TCWSFMXCalendarView`, without the month labels over the first days.

```pascal
Picker := TCWSFMXCalendarDatePicker.Create(Self);
Picker.Parent := Self;
Picker.Header := 'Calendar';
Picker.OnDateChanged := PickerDateChanged;
```

- **Properties:** `Date` (0 = none), `DateFormat` (empty = short date of Windows), `Header`, `PlaceholderText`, `FirstDayOfWeek`, `Locale`, `MinDate`, `MaxDate`, `OnDateChanged`.
- **Keyboard:** Space, Enter, F4 and Alt+Down open the flyout; Delete clears the date; in the flyout the keys of the calendar work and Esc closes it.
- **Pixels** (100 %, dark): the 111 x 59 box with header matches Gallery with no pixel off by more than 5 levels; the 300 x 352 flyout, 4 px under the box and centered on it, differs only in the day under the pointer. The flyout background is a solid color (WinUI uses acrylic, which a layered window cannot get without DWM backdrops), and it flips over the box when there is no room below.
- **Not measured yet:** hover, pressed, disabled and light theme of the box, and the shadow of the flyout against Gallery.

Demo: `WinUI3Demo.exe -datepicker [-dpdate yyyy-mm-dd] [-dpen] [-dpopen] [-dpdisabled] [-dpfocus]`.

## TCWSFMXTimePicker

The WinUI 3 `TimePicker` (palette page **CWStudio_DateTime**): a 242 x 30 px box with hour, minute and (12-hour clock) AM/PM columns that opens the WinUI time flyout over itself. The flyout has looping hour and minute columns, a non-looping AM/PM column, the accent highlight band and the accept / dismiss buttons. The check button or Enter sets the time; the cross, Esc or a click outside leaves it unchanged. Without a time the box shows the "hour", "minute" and AM placeholders, and the flyout starts at the current time.

```pascal
Picker := TCWSFMXTimePicker.Create(Self);
Picker.Parent := Self;
Picker.Header := 'Arrival time';
Picker.MinuteIncrement := 15;
Picker.OnTimeChanged := PickerTimeChanged;
```

- **Properties:**
  - `Time` (whole minutes; setting it sets `HasTime`), `HasTime` (False shows the placeholders; `ClearTime` sets it).
  - `ClockIdentifier`: `ci12HourClock` by default (as in WinUI, whatever the locale), `ci24HourClock`, or `ciAuto`, which follows the Windows short time format.
  - `MinuteIncrement` (1..59), `Header` (4 px above the box, as in WinUI), `OnTimeChanged`.
- **Flyout input:**
  - The wheel scrolls the column under the pointer.
  - A click on an item scrolls it into the band. The arrow buttons appear over the hovered column and repeat while held.
  - Up / Down move the focused column; Page Up / Page Down move it by 5, and Home / End go to its first / last item.
  - Left / Right and Tab move the focus, including onto the accept and dismiss buttons.
  - Scrolling animates for 250 ms.
- **Keyboard on the box:** Space, Enter, F4 and Alt+Down open the flyout with the focus rect on the hour column.
- **Pixels** (100 %, dark, against the WinUI Gallery):
  - Box: the columns (79 / 80 / 79 px), the dividers and the text and placeholder positions and colors match exactly.
  - Flyout: it is 242 x 397 with its 40 px band over the box. The item text, the band color, the 6 % layer of the selected items, the dividers and the accept / cross glyphs match their Gallery positions.
- **Differences:**
  - The opening animation of the WinUI flyout is not reproduced.
- **Not measured yet:** hover / pressed colors of the box, the light theme against Gallery, and the hover of the flyout items against Gallery. These were drawn from the XAML tokens.

Demo: `WinUI3Demo.exe -timepicker [-tpwhich 0|1|2] [-tptime HH:MM] [-tp12] [-tp24] [-tpdisabled] [-tpfocus] [-tpopen] [-tpopenkbd] [-tpkeys "d,d,r,u,e"] [-tpkeystart ms]`. `-tpkeys` feeds keys to the first picker 1.5 s after the start (u/d, l/r, t = Tab, p = Page Down, e = Enter, x = Esc).
## TCWSFMXDatePicker

The WinUI 3 `DatePicker` (palette page **CWStudio_DateTime**), not to be confused with the `CalendarDatePicker`. It is a 296 x 30 px box with month, day and year columns that opens the WinUI date flyout over itself; the flyout shares its code with the TimePicker (`CWSFMX.WinUI.PickerPopup.Win`). The columns follow the order of the Windows short date format: month | day | year for en-US, day | month | year for pl-PL. The month column is left aligned and twice as wide (132 : 78 : 78). The month and day columns loop and the year column does not. When the month or year changes, the day column takes the days of that month, so 31 January becomes 29 February in 2024. The check button or Enter sets the date. Without a date the box shows the "month", "day" and "year" placeholders, and the flyout starts at today.

```pascal
Picker := TCWSFMXDatePicker.Create(Self);
Picker.Parent := Self;
Picker.Header := 'Pick a date';
Picker.MinYear := 2020;
Picker.MaxYear := 2030;
Picker.OnDateChanged := PickerDateChanged;
```

- **Properties:**
  - `Date` (setting it sets `HasDate`), `HasDate` (False shows the placeholders; `ClearDate` sets it).
  - `MinYear` and `MaxYear`: 0 means 100 years before / after this year, as in WinUI.
  - `DayVisible`, `MonthVisible` and `YearVisible`.
  - `MonthFormat`: `mfFull` (the default, `LongMonthNames`), `mfAbbreviated` or `mfNumber`.
  - `Header` (4 px above the box) and `OnDateChanged`.
  - `ColumnOrder` returns the visible columns, left to right.
- **Flyout input:** the same as in the TimePicker (wheel, click, arrow buttons, Up / Down, Page Up / Page Down, Home / End, Left / Right / Tab, Enter, Esc).
- **Pixels** (100 %, dark, en-US, against the WinUI Gallery):
  - Box: the column edges (134 / 79 / 79 px), the dividers, and the text and placeholder positions match exactly.
  - Flyout: it is 296 x 397 with the band 5 px in from the sides. The band, the selected-item layers with their whole-pixel corners, the focus rect, the dividers and the text positions match exactly.
- **Differences:** the opening animation is not reproduced, and the placeholders are always English.
- **Not measured yet:** the same states as for the TimePicker.

Demo: `WinUI3Demo.exe -dpicker [-dpkwhich 0|1|2] [-dpkdate yyyy-mm-dd] [-dpkdisabled] [-dpkenus] [-dpkfocus] [-dpkopen] [-dpkopenkbd] [-dpkkeys "d,r,u,e"] [-dpkkeystart ms]`. `-dpkenus` switches the demo to en-US month names and column order, as on the Gallery.
## TCWSFMXContentDialog

The WinUI 3 `ContentDialog` (palette page **CWStudio_Forms**). It is a non-visual component, like `TOpenDialog`. When it opens, a smoke layer (`SmokeFillColorDefault`) covers the whole form and the dialog card appears in the center. On a `TCWSFMXFormWinUI` the smoke also covers the title bar, but the minimize, maximize and close buttons stay usable, as in WinUI 3 apps.

```pascal
ContentDialog1.Title := 'Save your work?';
ContentDialog1.Content := 'Lorem ipsum dolor sit amet, adipisicing elit.';
ContentDialog1.PrimaryButtonText := 'Save';
ContentDialog1.SecondaryButtonText := 'Don''t Save';
ContentDialog1.CloseButtonText := 'Cancel';
ContentDialog1.DefaultButton := cdbPrimary;
ContentDialog1.ShowAsync(
  procedure(const AResult: TCWSFMXContentDialogResult)
  begin
    // cdrPrimary, cdrSecondary or cdrNone (Close button, Esc, Hide)
  end);
// or, on desktop platforms: if ContentDialog1.ShowModal = cdrPrimary then ...
```

- **Look** (from `ContentDialog_themeresources.xaml`): 320 to 548 dp wide (`MaxWidth` changes the upper limit) and 184 to 756 dp high, never larger than the window. 8 dp corners, 1 dp `SurfaceStrokeColorDefault` border and a soft shadow. The top part has a `LayerFillColorAlt` background and a separator below it. It holds `Title` (20 px SemiBold, at most 2 lines), the word-wrapped `Content` text and an optional `ContentControl`. The command space holds up to three buttons in equal columns 8 dp apart. A single button takes the right half. The `DefaultButton` is drawn with the accent style. `FullSizeDesired` stretches the card to the maximum height.
- **Buttons**: `PrimaryButtonText`, `SecondaryButtonText` and `CloseButtonText` (an empty text hides the button), `IsPrimaryButtonEnabled`, `IsSecondaryButtonEnabled`, `DefaultButton` (`cdbNone` / `cdbPrimary` / `cdbSecondary` / `cdbClose`).
- **Width** (`MaxWidth`, default 548 as in WinUI): the card takes the width its content needs, up to `MaxWidth`, and is never wider than the form. Raise it for a dialog with two lists side by side or a table, e.g. `ContentDialog1.MaxWidth := 880`. Values below 320 are set to 320.
- **ContentControl**: any control of the form, typically a hidden `TLayout` with check boxes or edits. While the dialog is open, the control is moved into the card below `Content` and stretched to the card width. Its `Margins` are kept. When the dialog closes, the control goes back to its parent, bounds, `Align` and `Visible`.
- **Keyboard**: Tab and Shift+Tab move the focus only inside the dialog. Esc invokes the Close button, or closes the dialog with `cdrNone` when there is no Close button. Enter invokes the default button. Space and Enter press a focused button. Left / Right move the focus between the dialog buttons (the button row is an XY focus area, as in WinUI). When the dialog opens, the focus goes to the first focusable control of the content, then to the default button. When it closes, the focus goes back to the control that had it before. The focus rectangle is shown only after keyboard navigation.
- **Animations** (`Animations`): when the dialog opens, the card scales from 1.05 to 1.0 in 250 ms and the layer fades in over 83 ms. When it closes, the card scales to 1.05 in 167 ms and the layer fades out.
- **Events**: `OnPrimaryButtonClick`, `OnSecondaryButtonClick` and `OnCloseButtonClick` (set `ACancel` to keep the dialog open), `OnOpened`, `OnClosing` (can cancel), `OnClosed`. Methods: `ShowAsync`, `ShowModal`, `Hide`, `InvokeButton`, `IsOpen`. Only one dialog can be open on a form at a time, as in WinUI.
- Colors follow the palette of the form and change with the theme while the dialog is open. `AccentColor` gives the dialog an accent of its own (the primary button follows it), `TitleColor` and `ContentColor` the two texts; each one is `Null` by default, which means the WinUI token.

Demo: `WinUI3Demo.exe -contentdialog [-light|-dark] [-cdopen] [-cdform] [-cdfull] [-cdnoanim]`.

### A dialog designed as a form (TCWSFMXDialogForm)

**File > New > Other > CWStudio > WinUI 3 FMX Dialog** adds a form that descends from `TCWSFMXDialogForm` (unit `CWSFMX.WinUI.DialogForm`). You design it like any other form:

- In the designer the form looks like the open dialog. The client area is the dialog card, and the form width is the card width. The card shows the title, the text and the buttons, in the colors of the theme. The controls you drop on the form go into the content area between the text and the buttons. The form sets its `Padding` to this area and does not store it. `PreviewTheme` (`wtSystem`, `wtLight` or `wtDark`) sets the look of the preview. At run time the dialog follows the form it is shown on.
- Controls with an `Align` other than `None` are aligned inside the content area. Controls with `Align = None` keep their place relative to it.
- `Title`, `Content`, `PrimaryButtonText`, `SecondaryButtonText`, `CloseButtonText`, `DefaultButton`, `IsPrimaryButtonEnabled`, `IsSecondaryButtonEnabled`, `FullSizeDesired`, `Animations`, `AccentColor`, `TitleColor` and `ContentColor` are published properties of the form, so you set them in the Object Inspector.
- Events: `OnPrimaryButtonClick`, `OnSecondaryButtonClick` and `OnCloseButtonClick` (set `ACancel` to keep the dialog open, for example to validate the input), `OnDialogOpened`, `OnDialogClosing` and `OnDialogClosed`. `Sender` is the form.

The form itself is never shown. `Execute` and `ExecuteAsync` move its controls into a `TCWSFMXContentDialog` on the calling form, with the same smoke layer, animations and keyboard handling. When the dialog closes, the controls go back to the form, so you can read their values and show the same instance again.

```pascal
var
  Dlg: TSignInDialog;
begin
  Dlg := TSignInDialog.Create(Self);
  try
    if Dlg.Execute(Self) = cdrPrimary then      // waits (desktop only)
      SignIn(Dlg.UserBox.Text, Dlg.PassBox.Text);
  finally
    Dlg.Free;
  end;
end;

// Without waiting: the form frees itself after the handler.
Dlg := TSignInDialog.Create(Self);
Dlg.FreeOnClose := True;
Dlg.ExecuteAsync(Self,
  procedure(const AResult: TCWSFMXContentDialogResult)
  begin
    if AResult = cdrPrimary then
      SignIn(Dlg.UserBox.Text, Dlg.PassBox.Text);
  end);
```

`Execute(nil)` shows the dialog on the owner form, or on the active form if there is no owner form. A dialog form wider than 548 dp also needs `MaxWidth` (e.g. `ClientWidth = 880`, `MaxWidth = 880`), otherwise the open dialog is narrowed to 548. Other members: `HideDialog`, `InvokeButton`, `IsDialogOpen`, `DialogResult`, and `Dialog`, the inner `TCWSFMXContentDialog`. The IDE adds a new form to the auto-create list. A dialog form does not need to be there, so you can remove it in Project > Options > Forms.

Demo: `Demo.SignInDialog` (button "Dialog from a form" on the ContentDialog page). The Sign in button keeps the dialog open while the user name is empty. Command-line switches: `-contentdialog -cdform [-cdmodal] [-cdformsubmit NAME]`, where `NAME` = `-` stands for an empty name. `-cdformpreview` shows the dialog form as a window with its design-time look (`PaintPreview`).

## TCWSFMXAppVersion

The version of the application as a non-visual component (palette page **CWStudio_Forms**, unit `CWSFMX.WinUI.AppVersion`). It reads the version information of the executable, so the number is kept in one place: Project > Options > Version Info (turn on "Include version information in project").

- **Values** (read only): `Major`, `Minor`, `Release`, `Build`, `Version` ("1.0.16"), `FileVersion` ("1.0.16.0"), `ProductVersion`, `ProductName`, `CompanyName`, `LegalCopyright`, `FileDescription`; `VersionString('Comments')` reads any other key. `IsAvailable` is False when the file has no version information; the numbers are then 0 and the texts empty.
- **Text:** `Text` is `Format` (default `Version {version}`) with the placeholders `{version}`, `{fullversion}`, `{major}`, `{minor}`, `{release}`, `{build}`, `{productversion}`, `{product}`, `{company}`, `{copyright}` and `{description}` filled in, e.g. `{product} {version} - {copyright}`.
- **Showing it without code:** set `Control` to a control and it shows `Text` at run time: in its `Text` (`TCWSFMXTextBlock`, `TLabel`, a button), else its `Title` (`TCWSFMXTitleBar`, `TCWSFMXInfoBar`) or `Header` (`TCWSFMXSettingsCard`). The Form Designer keeps the text typed there, because the running program is the IDE.
- **Comparing:** `CompareTo('1.2.0')` is below 0 when the application is older, 0 when equal and above 0 when newer, e.g. for an update check.
- `FileName` reads another EXE or DLL (empty = the application); `Refresh` reads the file again.
- Platforms other than Windows: the numbers and `ProductName` from the FMX application service.
- Demo: the About section of the Settings page.

## Layout

- `CWSFMXComponents.groupproj` – packages and demo
- `Source/` – runtime units
- `Source/Design/` – design-time registration; `Res/CWSFMX.WinUI.Palette.rc` lists the palette icons and is compiled with brcc32 into `CWSFMX.WinUI.Palette.dcr`
- `Gfx/Icons/` – component palette icons: 24×24 BMP in the style of the CWStudio VCL icons, where the bottom-left pixel is the transparent color
- `Packages/` – `CWSFMXComponents` (runtime), `dclCWSFMXComponents` (design time)
- `Demo/` – `WinUI3Demo`: all components in a WinUI 3 Gallery style shell, designed in `Demo.MainForm.fmx`. The shell is a `TCWSFMXNavigationView` (`ShellNav`, one menu item per page) with a `TTabControl` (`Pages`, `TabPosition = None`, one `TTabItem` per page) in its content area; the Menu button on the title bar collapses the pane and Back goes back through the pages that were opened and is disabled when there are none. To design a page in the IDE, select its tab item (`Page1Window` ... `Page21Settings, Page22Radio`; each tab has the `Tag` of its menu item, so the tab order does not matter) in the Structure view. The demo starts on "Home" (`Page47Home`, `Tag = -1`, switch `-home`), the start page of WinUI 3 Gallery: a picture with the library name and version, a row of tiles with links, and a card for every page, grouped in sections. The sections are designed in the form; the tiles and cards are made in code from the menu items and the tables `HomeTileList`, `HomeRecentPages` and `HomeEntries` in `Demo.MainForm.pas`. A new page needs a value in `TDemoPage`, a menu item, a tab item and a line in `HomeEntries` (section and description), without which the demo does not compile. `Demo.HomePage.pas` paints the cards and the picture; the two pictures (`Demo/Images/HomeHeroDark.jpg` and `HomeHeroLight.jpg`) are linked into the exe as resources. The other pages are "Window & title bar", which is placed in a `TCWSFMXScrollBox`, "ScrollBox", a card grid with the scroll box options, "NavigationView" with its display modes and options, "NavigationView + Tabs" with the app page pattern, "ContentDialog" with the WinUI Gallery sample dialog, "Button" with the WinUI Gallery button samples (standard, accent, subtle, disable option), "DropDownButton" with the Gallery Email sample, "CheckBox" and "ToggleSwitch" with their Gallery samples, "TextBox" with the simple, filled, disabled, read only, header and password boxes, "PasswordBox" with the simple, filled, disabled, read only and header boxes plus the reveal modes and a custom password character, and "ComboBox" with a simple, a preselected, a disabled and a 30 item (scrolling) box plus a header and an accent of its own, "CalendarView", "CalendarDatePicker", "PopupMenu", and "Memo" with an empty memo with a placeholder, a long (scrolling) memo, a memo with a header and no wrapping, a read only and a disabled one, "TableView" with the Gallery basic table and its options (banding, frozen first column, compact density, no grid lines, empty table, cell styles), "TableView cells" with avatar, rating, progress, picture, lookup (Team) and button (favourite, delete) columns and an Editing switch, "Slider" with a simple slider, a range with steps and a header, tick marks, a vertical and a reversed slider with an accent of its own, "Settings" with Settings app style expanders and cards (a `TCWSFMXStackPanel` in a scroll box column with `ContentMaxWidth` 1000), and "DB TableView" with 1,000 records of a `TFDMemTable` (the demo uses FireDAC; the library does not).

## Platform notes

The custom chrome is implemented only for Windows (`CWSFMX.WinUI.WindowChrome.Win`). On other platforms the form hides the custom title bar and uses the native caption.

## Support the author

If you find CWStudio FMX Components useful and would like to support the ongoing development of the library, you can buy me a coffee or make a donation. Every contribution helps keep the project alive and growing:

<div align="center">

<a href="https://paypal.me/czeslaw80">
  <img src="https://www.paypalobjects.com/en_US/i/btn/btn_donate_LG.gif" alt="Donate via PayPal" />
</a>

**[💛 paypal.me/czeslaw80](https://paypal.me/czeslaw80)**

</div>

## License

MIT with an attribution requirement (see `LICENSE`, and the same notice at the head of every unit): the MIT terms plus one condition - an application built with CWStudio components has to name the author of the components somewhere visible, for example in its About box:

> Uses CWStudio components by Czesław Włudarczyk
