unit Demo.MainForm;

{ Demo of all CWStudio FMX WinUI components, laid out like WinUI 3 Gallery:
  a TCWSFMXNavigationView on the left (Menu button on the title bar collapses it,
  aack returns to the previous page) and one page per component.

  WinUI3Demo.exe -light | -dark   -mica | -micaalt | -acrylic   -tall
                 -square | -roundsmall   -noborder | -redborder
                 -transparent   -bigmenu
                 -home (Home page, also the start page without switches)
                 -scrollbox (open the ScrollBox page) [-sbscrolled] [-sbexpanded]
                 -navview (NavigationView page) [-navmode left|compact|minimal|top] [-navexpand]
                   [-navopen] [-navclosed] [-navflyout]
                 -navtabs (NavigationView + TabControl page) [-navtabitem <item text>]
                 -contentdialog (ContentDialog page) [-cdopen] [-cdform] [-cdfull] [-cdnoanim] [-cdmodal]
                 -button (Button page) [-btndisabled] [-btnfocus] [-btnhover N] [-btnpress N]
                   (N: 0 standard, 1 accent, 2 subtle; visual states for screenshots)
                 -ddb (DropDownButton page) [-ddbdisabled] [-ddbfocus] [-ddbhover]
                   [-ddbpress] [-ddbopen]
                 -checkbox (CheckBox page) [-chkdisabled] [-chkfocus] [-chkhover N]
                   [-chkpress N] (N: 0 unchecked, 1 checked, 2 three-state)
                   [-chkanim] (checks the first box after 2.5 s and clears it
                   1.5 s later, for animation tests)
                 -rail (Rail button page) [-railsel N] (selects item N of the Store rail;
                   menu 0..3, footer 4..6) [-railanim N] (selects item N 1.5 s after start)
                   [-railbtn name] (selects a rail button) [-railbtnanim name] (after 1.5 s) [-railpress N] [-railhover N]
                   (pressed / pointer-over look of rail item N) [-railfocus] (keyboard
                   focus on the rail)
                 -infobadge (InfoBadge page) [-badgedisabled]
                 -menubar (MenuBar page) [-mbhover N] [-mbpress N] [-mbfocus N] [-mbopen N]
                 -commandbar (CommandBar page) [-cmdhover N] [-cmdpress N] [-cmdfocus N] (N = -2: More)
                   [-cmdopen] [-cmdwidth W] (width of the second bar)
                 -colorpicker (ColorPicker page) [-cpcolor RRGGBB] [-cpring] [-cpalpha] [-cpmore]
                   [-cpfocus 1|2|3]
                 -toggleswitch (ToggleSwitch page) [-tgldisabled] [-tglon] [-tglfocus]
                   [-tglhover] [-tglpress] [-tgldrag] [-tgldraglate]
                 -textbox (TextBox page) [-tbdisabled] [-tbfocus] [-tbhover] [-tbtext <text>]
                   [-tbclearhover] [-tbclearpress]
                 -passwordbox (PasswordBox page) [-pbdisabled] [-pbfocus] [-pbhover]
                   [-pbtext <text>] [-pbhidden] [-pbvisible] [-pbrevealhover] [-pbreveal]
                 -combobox (ComboBox page) [-cbdisabled] [-cbfocus] [-cbhover] [-cbpress]
                   [-cbindex N] [-cbopen] [-cbopenlong] (drops the list of the simple or
                   of the long combo box 400 ms after the form is up)
                   [-cbkey f4|down|up|home|end|<letter>] (sends that key to the simple
                   combo box, for the keyboard tests)
                   [-cbetext <text>] [-cbefocus] [-cbehover] [-cbebtnhover] [-cbebtnpress]
                   [-cbeopen] (the editable box: IsEditable)
                 -calendarview (CalendarView page) [-calmode year|decade] [-caldate yyyy-mm-dd]
                   [-calsunday]
                 -popupmenu (PopupMenu page) [-pmopen file|options|bar] [-pmsub] [-pmexpand]
                 -tray (starts in the notification area) -traymin (minimizes to the notification area)
                 -datepicker (CalendarDatePicker page) [-dpdate yyyy-mm-dd] [-dpopen] [-dpdisabled] [-dpfocus]
                   [-calselect yyyy-mm-dd] [-calwheel N] [-calhover day] [-calpress day]
                 -timepicker (TimePicker page) [-tpwhich 0|1|2] [-tptime HH:MM] [-tp12] [-tp24]
                   [-tpdisabled] [-tpfocus] [-tpopen] [-tpopenkbd] [-tpkeys "d,d,r,u,e"] [-tpkeystart ms]
                 -dpicker (DatePicker page) [-dpkwhich 0|1|2] [-dpkdate yyyy-mm-dd] [-dpkdisabled] [-dpkenus]
                   [-dpkfocus] [-dpkopen] [-dpkopenkbd] [-dpkkeys "d,d,r,u,e"] [-dpkkeystart ms]
                 -memo (Memo page) [-memodisabled] [-memofocus] [-memohover]
                   [-memotext <text>] ('|' starts a new line; goes to the first memo)
                   [-memoend] (puts the caret at the end of the long memo, which
                   scrolls it) [-memobar] (expands the bar of the long memo)
                   [-memowheel N] (N wheel notches down on the long memo, 400 ms
                   after the form is up)
                 -tableview (TableView page) [-tvselect N] [-tvsort N] [-tvfocus]
                   [-tvvirtual] (1,000,000 virtual rows) [-tvscroll N]
                   [-tvalt] [-tvfrozen] [-tvcompact] [-tvnogrid] [-tvempty]
                   [-tvhovercolor] [-tvhover X,Y] (pointer over the table)
                   [-tvautofit] (AutoFitColumns)
                   [-tvextended] (tsmExtended, rows 2-4 and 6 selected)
                   [-tvselcells] (tsuCell, a block of 3 x 3 cells)
                 -dbtableview (DB TableView page) [-dbrecno N] [-dbfocus] [-dbclosed]
                   [-dbautofit] (AutoFitColumns)
                   [-dbextended] (tsmExtended, every record selected)
                   [-dbselcells] (tsuCell, a block of 2 x 4 cells)
                 -expander (Expander page) [-expopen] (expands the first three expanders)
                   [-expanim] (expands the first expander 1.5 s after start and collapses
                   it 1.5 s later, for animation recordings) [-expanimup] (the same with
                   the ExpandDirection = Up expander) [-expnoanim] (Animations off)
                   [-expfocus] (keyboard focus on the first header) [-expscroll] (the
                   lower expanders in view)
                 -xyfocus (XYFocusKeyboardNavigation Enabled on the Window page: arrows
                   move the focus) -xyform (the same for the whole form)
                 -focuslog <file> (appends the focused control, its rectangle and the scroll
                   positions of the scroll boxes above it to <file> when they change)
                 -latetextbox, -latepasswordbox, -latecombobox, -latememo (start on the Home page and switch to the page
                   200 ms later, the way a user clicks it: the inner edits must show
                   their text on that first switch) }

interface

uses
  System.SysUtils,
  System.Types,
  System.UITypes,
  System.Classes,
  FMX.Types,
  FMX.Controls,
  FMX.Forms,
  FMX.Graphics,
  FMX.StdCtrls,
  FMX.Layouts,
  FMX.Objects,
  FMX.Controls.Presentation,
  FMX.Edit,
  FMX.EditBox,
  FMX.SpinBox,
  FMX.TabControl,
  FMX.ImgList,
  FMX.MultiResBitmap,
  FMX.Ani,
  FMX.Utils,
  System.Math,
  CWSFMX.WinUI.Theme,
  CWSFMX.WinUI.TitleBar,
  CWSFMX.WinUI.WindowChrome,
  CWSFMX.WinUI.SystemMenu,
  CWSFMX.WinUI.Form,
  CWSFMX.WinUI.ScrollBox,
  CWSFMX.WinUI.Graphics,
  CWSFMX.WinUI.NavigationView,
  CWSFMX.WinUI.ContentDialog,
  CWSFMX.WinUI.Button,
  CWSFMX.WinUI.DropDownButton,
  CWSFMX.WinUI.CheckBox,
  CWSFMX.WinUI.ToggleSwitch,
  CWSFMX.WinUI.TextBox,
  CWSFMX.WinUI.PasswordBox,
  CWSFMX.WinUI.ComboBox,
  CWSFMX.WinUI.CalendarCore,
  CWSFMX.WinUI.CalendarView,
  CWSFMX.WinUI.CalendarDatePicker,
  CWSFMX.WinUI.PopupMenu,
  CWSFMX.WinUI.TrayIcon,
  CWSFMX.WinUI.AppVersion,
  CWSFMX.WinUI.Memo,
  FMX.Menus,
  System.ImageList,
  CWSFMX.WinUI.TableView,
  CWSFMX.WinUI.Virtualization,
  CWSFMX.WinUI.DBTableView,
  CWSFMX.WinUI.Slider,
  CWSFMX.WinUI.SettingsCard,
  CWSFMX.WinUI.RadioButton,
  CWSFMX.WinUI.Progress,
  CWSFMX.WinUI.ToggleButton,
  CWSFMX.WinUI.HyperlinkButton,
  CWSFMX.WinUI.SplitButton,
  CWSFMX.WinUI.InfoBar,
  CWSFMX.WinUI.RatingControl,
  CWSFMX.WinUI.NumberBox,
  CWSFMX.WinUI.RepeatButton,
  CWSFMX.WinUI.AutoSuggestBox,
  CWSFMX.WinUI.ToolTip, CWSFMX.WinUI.ProgressGauge, CWSFMX.WinUI.SectionProgress, CWSFMX.WinUI.TrendLabel, CWSFMX.WinUI.Panel, CWSFMX.WinUI.AcrylicPanel, CWSFMX.WinUI.TextBlock,
  CWSFMX.WinUI.Frame,
  CWSFMX.WinUI.TimePicker,
  CWSFMX.WinUI.DatePicker,
  CWSFMX.WinUI.ListView,
  CWSFMX.WinUI.RailButton,
  CWSFMX.WinUI.InfoBadge,
  CWSFMX.WinUI.MenuBar,
  CWSFMX.WinUI.CommandBar,
  CWSFMX.WinUI.ColorPicker,
  CWSFMX.WinUI.PersonPicture,
  CWSFMX.WinUI.Expander,
  CWSFMX.WinUI.StackPanel,
  Demo.HomePage,
  Data.DB,
  FireDAC.Stan.Intf,
  FireDAC.Stan.Option,
  FireDAC.Stan.Param,
  FireDAC.Stan.Error,
  FireDAC.DatS,
  FireDAC.Phys.Intf,
  FireDAC.DApt.Intf,
  FireDAC.Comp.DataSet,
  FireDAC.Comp.Client;

type
  TTableViewAccess = class(TCWSFMXTableView);

  { The Tag of a menu item and of the tab of its page is the ordinal. Home is the
    first menu item, but has -1: the other pages keep their numbers (-navpill N). }
  TDemoPage = (
      dpHome = -1,
      dpWindow = 0,
      dpScrollBox,
      dpNavigationView,
      dpNavTabs,
      dpContentDialog,
      dpButton,
      dpDropDownButton,
      dpCheckBox,
      dpToggleSwitch,
      dpTextBox,
      dpPasswordBox,
      dpComboBox,
      dpCalendarView,
      dpCalendarDatePicker,
      dpPopupMenu,
      dpMemo,
      dpTableView,
      dpDBTableView,
      dpTableCells,
      dpSlider,
      dpSettings,
      dpRadio,
      dpProgress,
      dpToggleLink,
      dpSplit,
      dpInfoBar,
      dpRating,
      dpNumberBox,
      dpRepeat,
      dpSuggest,
      dpToolTip,
      dpGauge,
      dpTrend,
      dpPanel,
      dpTextBlock,
      dpFrame,
      dpTimePicker,
      dpDatePicker,
      dpListView,
      dpRail,
      dpInfoBadge,
      dpMenuBar,
      dpCommandBar,
      dpColorPicker,
      dpPersonPicture,
      dpExpander,
      dpSectionProgress
  );

  { The demo is designed in Demo.MainForm.fmx; the code only handles events, the
    theme colors and the command line, and makes the tiles and cards of the Home
    page from the menu items. To design a page select its TTabItem (Page1Window
    ... Page48Section) in the Structure view. }
  TMainForm = class(TCWSFMXFormWinUI)
    TitleBar1: TCWSFMXTitleBar;
    StatusLabel: TLabel;
    ShellNav: TCWSFMXNavigationView;
    Pages: TTabControl;
    Page1Window: TTabItem;
    WindowPage: TCWSFMXScrollBox;
    ContentLayout: TLayout;
    WindowHeader, ThemeGroupTitle, TitleBarGroupTitle, ColorsGroupTitle, ButtonsGroupTitle, MenuGroupTitle: TCWSFMXTextBlock;
    InfoLabel: TCWSFMXTextBlock;
    ThemeGroup: TCWSFMXPanel;
    AppAccentComboBox: TCWSFMXComboBox;
    LightButton: TCWSFMXButton;
    DarkButton: TCWSFMXButton;
    SystemButton: TCWSFMXButton;
    TitleBarGroup: TCWSFMXPanel;
    HeightSpin: TCWSFMXNumberBox;
    CenterCheck: TCWSFMXCheckBox;
    ShowIconCheck: TCWSFMXCheckBox;
    ShowMinCheck: TCWSFMXCheckBox;
    ShowMaxCheck: TCWSFMXCheckBox;
    ColorsGroup: TCWSFMXPanel;
    CustomColorsCheck: TCWSFMXCheckBox;
    AccentSettingsCheck: TCWSFMXCheckBox;
    MicaCheck: TCWSFMXCheckBox;
    ButtonsGroup: TCWSFMXPanel;
    AddButton: TCWSFMXButton;
    RemoveButton: TCWSFMXButton;
    ToggleEnabledButton: TCWSFMXButton;
    MenuGroup: TCWSFMXPanel;
    BigMenuCheck: TCWSFMXCheckBox;
    Page2ScrollBox: TTabItem;
    ScrollBoxPage: TLayout;
    ScrollBoxHeader: TLabel;
    ScrollBoxDescription: TLabel;
    ScrollBoxOptions: TLayout;
    SmoothCheck: TCheckBox;
    EnabledCheck: TCheckBox;
    RoundCheck: TCheckBox;
    DirectionBoth: TRadioButton;
    DirectionVertical: TRadioButton;
    DirectionHorizontal: TRadioButton;
    SampleScrollBox: TCWSFMXScrollBox;
    Card0101: TRectangle;
    CardText0101: TLabel;
    Card0102: TRectangle;
    CardText0102: TLabel;
    Card0103: TRectangle;
    CardText0103: TLabel;
    Card0104: TRectangle;
    CardText0104: TLabel;
    Card0105: TRectangle;
    CardText0105: TLabel;
    Card0106: TRectangle;
    CardText0106: TLabel;
    Card0107: TRectangle;
    CardText0107: TLabel;
    Card0108: TRectangle;
    CardText0108: TLabel;
    Card0201: TRectangle;
    CardText0201: TLabel;
    Card0202: TRectangle;
    CardText0202: TLabel;
    Card0203: TRectangle;
    CardText0203: TLabel;
    Card0204: TRectangle;
    CardText0204: TLabel;
    Card0205: TRectangle;
    CardText0205: TLabel;
    Card0206: TRectangle;
    CardText0206: TLabel;
    Card0207: TRectangle;
    CardText0207: TLabel;
    Card0208: TRectangle;
    CardText0208: TLabel;
    Card0301: TRectangle;
    CardText0301: TLabel;
    Card0302: TRectangle;
    CardText0302: TLabel;
    Card0303: TRectangle;
    CardText0303: TLabel;
    Card0304: TRectangle;
    CardText0304: TLabel;
    Card0305: TRectangle;
    CardText0305: TLabel;
    Card0306: TRectangle;
    CardText0306: TLabel;
    Card0307: TRectangle;
    CardText0307: TLabel;
    Card0308: TRectangle;
    CardText0308: TLabel;
    Card0401: TRectangle;
    CardText0401: TLabel;
    Card0402: TRectangle;
    CardText0402: TLabel;
    Card0403: TRectangle;
    CardText0403: TLabel;
    Card0404: TRectangle;
    CardText0404: TLabel;
    Card0405: TRectangle;
    CardText0405: TLabel;
    Card0406: TRectangle;
    CardText0406: TLabel;
    Card0407: TRectangle;
    CardText0407: TLabel;
    Card0408: TRectangle;
    CardText0408: TLabel;
    Card0501: TRectangle;
    CardText0501: TLabel;
    Card0502: TRectangle;
    CardText0502: TLabel;
    Card0503: TRectangle;
    CardText0503: TLabel;
    Card0504: TRectangle;
    CardText0504: TLabel;
    Card0505: TRectangle;
    CardText0505: TLabel;
    Card0506: TRectangle;
    CardText0506: TLabel;
    Card0507: TRectangle;
    CardText0507: TLabel;
    Card0508: TRectangle;
    CardText0508: TLabel;
    Card0601: TRectangle;
    CardText0601: TLabel;
    Card0602: TRectangle;
    CardText0602: TLabel;
    Card0603: TRectangle;
    CardText0603: TLabel;
    Card0604: TRectangle;
    CardText0604: TLabel;
    Card0605: TRectangle;
    CardText0605: TLabel;
    Card0606: TRectangle;
    CardText0606: TLabel;
    Card0607: TRectangle;
    CardText0607: TLabel;
    Card0608: TRectangle;
    CardText0608: TLabel;
    Card0701: TRectangle;
    CardText0701: TLabel;
    Card0702: TRectangle;
    CardText0702: TLabel;
    Card0703: TRectangle;
    CardText0703: TLabel;
    Card0704: TRectangle;
    CardText0704: TLabel;
    Card0705: TRectangle;
    CardText0705: TLabel;
    Card0706: TRectangle;
    CardText0706: TLabel;
    Card0707: TRectangle;
    CardText0707: TLabel;
    Card0708: TRectangle;
    CardText0708: TLabel;
    Card0801: TRectangle;
    CardText0801: TLabel;
    Card0802: TRectangle;
    CardText0802: TLabel;
    Card0803: TRectangle;
    CardText0803: TLabel;
    Card0804: TRectangle;
    CardText0804: TLabel;
    Card0805: TRectangle;
    CardText0805: TLabel;
    Card0806: TRectangle;
    CardText0806: TLabel;
    Card0807: TRectangle;
    CardText0807: TLabel;
    Card0808: TRectangle;
    CardText0808: TLabel;
    Card0901: TRectangle;
    CardText0901: TLabel;
    Card0902: TRectangle;
    CardText0902: TLabel;
    Card0903: TRectangle;
    CardText0903: TLabel;
    Card0904: TRectangle;
    CardText0904: TLabel;
    Card0905: TRectangle;
    CardText0905: TLabel;
    Card0906: TRectangle;
    CardText0906: TLabel;
    Card0907: TRectangle;
    CardText0907: TLabel;
    Card0908: TRectangle;
    CardText0908: TLabel;
    Card1001: TRectangle;
    CardText1001: TLabel;
    Card1002: TRectangle;
    CardText1002: TLabel;
    Card1003: TRectangle;
    CardText1003: TLabel;
    Card1004: TRectangle;
    CardText1004: TLabel;
    Card1005: TRectangle;
    CardText1005: TLabel;
    Card1006: TRectangle;
    CardText1006: TLabel;
    Card1007: TRectangle;
    CardText1007: TLabel;
    Card1008: TRectangle;
    CardText1008: TLabel;
    Card1101: TRectangle;
    CardText1101: TLabel;
    Card1102: TRectangle;
    CardText1102: TLabel;
    Card1103: TRectangle;
    CardText1103: TLabel;
    Card1104: TRectangle;
    CardText1104: TLabel;
    Card1105: TRectangle;
    CardText1105: TLabel;
    Card1106: TRectangle;
    CardText1106: TLabel;
    Card1107: TRectangle;
    CardText1107: TLabel;
    Card1108: TRectangle;
    CardText1108: TLabel;
    Card1201: TRectangle;
    CardText1201: TLabel;
    Card1202: TRectangle;
    CardText1202: TLabel;
    Card1203: TRectangle;
    CardText1203: TLabel;
    Card1204: TRectangle;
    CardText1204: TLabel;
    Card1205: TRectangle;
    CardText1205: TLabel;
    Card1206: TRectangle;
    CardText1206: TLabel;
    Card1207: TRectangle;
    CardText1207: TLabel;
    Card1208: TRectangle;
    CardText1208: TLabel;
    Card1301: TRectangle;
    CardText1301: TLabel;
    Card1302: TRectangle;
    CardText1302: TLabel;
    Card1303: TRectangle;
    CardText1303: TLabel;
    Card1304: TRectangle;
    CardText1304: TLabel;
    Card1305: TRectangle;
    CardText1305: TLabel;
    Card1306: TRectangle;
    CardText1306: TLabel;
    Card1307: TRectangle;
    CardText1307: TLabel;
    Card1308: TRectangle;
    CardText1308: TLabel;
    Card1401: TRectangle;
    CardText1401: TLabel;
    Card1402: TRectangle;
    CardText1402: TLabel;
    Card1403: TRectangle;
    CardText1403: TLabel;
    Card1404: TRectangle;
    CardText1404: TLabel;
    Card1405: TRectangle;
    CardText1405: TLabel;
    Card1406: TRectangle;
    CardText1406: TLabel;
    Card1407: TRectangle;
    CardText1407: TLabel;
    Card1408: TRectangle;
    CardText1408: TLabel;
    Page3NavigationView: TTabItem;
    NavViewPage: TLayout;
    NavViewHeader: TLabel;
    NavViewDescription: TLabel;
    NavViewOptions: TLayout;
    NavModeAuto: TRadioButton;
    NavModeLeft: TRadioButton;
    NavModeLeftCompact: TRadioButton;
    NavModeLeftMinimal: TRadioButton;
    NavModeTop: TRadioButton;
    NavBackCheck: TCheckBox;
    NavToggleCheck: TCheckBox;
    NavSearchCheck: TCheckBox;
    NavSettingsCheck: TCheckBox;
    NavHeaderCheck: TCheckBox;
    NavCardCheck: TCheckBox;
    NavView: TCWSFMXNavigationView;
    NavInfo: TLabel;
    NavLog: TLabel;
    Page4NavTabs: TTabItem;
    NavTabsPage: TLayout;
    NavTabsHeader: TLabel;
    NavTabsDescription: TLabel;
    TabsNav: TCWSFMXNavigationView;
    Tabs: TTabControl;
    TabHome: TTabItem;
    TabHomeBody: TLayout;
    TabHomeDescription: TLabel;
    TabHomeCard1: TRectangle;
    TabHomeCard1Text: TLabel;
    TabHomeCard2: TRectangle;
    TabHomeCard2Text: TLabel;
    TabDocuments: TTabItem;
    TabDocumentsBody: TLayout;
    TabDocumentsDescription: TLabel;
    TabDocumentsCard1: TRectangle;
    TabDocumentsCard1Text: TLabel;
    TabDocumentsCard2: TRectangle;
    TabDocumentsCard2Text: TLabel;
    TabCameraRoll: TTabItem;
    TabCameraRollBody: TLayout;
    TabCameraRollDescription: TLabel;
    TabCameraRollCard1: TRectangle;
    TabCameraRollCard1Text: TLabel;
    TabCameraRollCard2: TRectangle;
    TabCameraRollCard2Text: TLabel;
    TabScreenshots: TTabItem;
    TabScreenshotsBody: TLayout;
    TabScreenshotsDescription: TLabel;
    TabScreenshotsCard1: TRectangle;
    TabScreenshotsCard1Text: TLabel;
    TabMusic: TTabItem;
    TabMusicBody: TLayout;
    TabMusicDescription: TLabel;
    TabMusicCard1: TRectangle;
    TabMusicCard1Text: TLabel;
    TabMusicCard2: TRectangle;
    TabMusicCard2Text: TLabel;
    TabSettings: TTabItem;
    TabSettingsBody: TLayout;
    TabSettingsDescription: TLabel;
    TabSettingsCard1: TRectangle;
    TabSettingsCard1Text: TLabel;
    Page5ContentDialog: TTabItem;
    ContentDialogPage: TLayout;
    ContentDialogHeader: TLabel;
    ContentDialogDescription: TLabel;
    DialogOptions: TLayout;
    DialogPrimaryCheck: TCheckBox;
    DialogSecondaryCheck: TCheckBox;
    DialogCloseCheck: TCheckBox;
    DialogPrimaryEnabledCheck: TCheckBox;
    DialogFullSizeCheck: TCheckBox;
    DialogAnimationsCheck: TCheckBox;
    DialogModalCheck: TCheckBox;
    DialogDefaults: TLayout;
    DialogDefaultNone: TRadioButton;
    DialogDefaultPrimary: TRadioButton;
    DialogDefaultSecondary: TRadioButton;
    DialogDefaultClose: TRadioButton;
    ShowDialogButton: TButton;
    ShowDialogFormButton: TButton;
    DialogResultLabel: TLabel;
    DialogLogLabel: TLabel;
    DialogContent: TLayout;
    DialogCheck: TCheckBox;
    Page6Button: TTabItem;
    ButtonPage: TLayout;
    ButtonHeader: TLabel;
    ButtonDescription: TLabel;
    ButtonSimpleTitle: TLabel;
    ButtonSimpleSample: TRectangle;
    ButtonStylesSample: TRectangle;
    StandardButton: TCWSFMXButton;
    DisableButtonCheck: TCheckBox;
    ButtonStylesTitle: TLabel;
    AccentButton: TCWSFMXButton;
    SubtleButton: TCWSFMXButton;
    ButtonIconTitle: TLabel;
    ButtonIconSample: TRectangle;
    IconLeftButton: TCWSFMXButton;
    IconRightButton: TCWSFMXButton;
    IconTopButton: TCWSFMXButton;
    IconBottomButton: TCWSFMXButton;
    IconOnlyButton: TCWSFMXButton;
    ImageButton: TCWSFMXButton;
    PathButton: TCWSFMXButton;
    ButtonOutputLabel: TLabel;
    DemoImages: TImageList;
    Page7DropDown: TTabItem;
    DropDownPage: TLayout;
    DropDownHeader: TLabel;
    DropDownDescription: TLabel;
    DropDownSimpleTitle: TLabel;
    DropDownSimpleSample: TRectangle;
    EmailDropDown: TCWSFMXDropDownButton;
    DisableDropDownCheck: TCheckBox;
    DropDownIconTitle: TLabel;
    DropDownIconSample: TRectangle;
    EmailIconDropDown: TCWSFMXDropDownButton;
    EmailImageDropDown: TCWSFMXDropDownButton;
    EmailIconTextDropDown: TCWSFMXDropDownButton;
    DropDownOutputLabel: TLabel;
    Page8CheckBox: TTabItem;
    CheckBoxPage: TLayout;
    CheckBoxHeader: TLabel;
    CheckBoxDescription: TLabel;
    CheckBoxSimpleTitle: TLabel;
    CheckBoxSimpleSample: TRectangle;
    SimpleCheck: TCWSFMXCheckBox;
    CheckedCheck: TCWSFMXCheckBox;
    DisabledCheck: TCWSFMXCheckBox;
    DisableCheckBoxCheck: TCheckBox;
    CheckBoxThreeTitle: TLabel;
    CheckBoxThreeSample: TRectangle;
    ThreeStateCheck: TCWSFMXCheckBox;
    AccentCheck: TCWSFMXCheckBox;
    CheckBoxOutputLabel: TLabel;
    Page9ToggleSwitch: TTabItem;
    ToggleSwitchPage: TLayout;
    ToggleSwitchHeader: TLabel;
    ToggleSwitchDescription: TLabel;
    ToggleSimpleTitle: TLabel;
    ToggleSimpleSample: TRectangle;
    SimpleSwitch: TCWSFMXToggleSwitch;
    DisabledSwitch: TCWSFMXToggleSwitch;
    DisableSwitchCheck: TCheckBox;
    ToggleContentTitle: TLabel;
    ToggleContentSample: TRectangle;
    ContentSwitch: TCWSFMXToggleSwitch;
    BareSwitch: TCWSFMXToggleSwitch;
    ToggleOutputLabel: TLabel;
    Page10TextBox: TTabItem;
    TextBoxPage: TLayout;
    TextBoxHeader: TLabel;
    TextBoxDescription: TLabel;
    TextBoxSimpleTitle: TLabel;
    TextBoxSimpleSample: TRectangle;
    SimpleTextBox: TCWSFMXTextBox;
    FilledTextBox: TCWSFMXTextBox;
    DisabledTextBox: TCWSFMXTextBox;
    ReadOnlyTextBox: TCWSFMXTextBox;
    TextBoxHeaderTitle: TLabel;
    TextBoxHeaderSample: TRectangle;
    HeaderTextBox: TCWSFMXTextBox;
    PasswordTextBox: TCWSFMXTextBox;
    DisableTextBoxCheck: TCheckBox;
    TextBoxOutputLabel: TLabel;
    Page11PasswordBox: TTabItem;
    PasswordBoxPage: TLayout;
    PasswordBoxHeader: TLabel;
    PasswordBoxDescription: TLabel;
    PasswordBoxSimpleTitle: TLabel;
    PasswordBoxSimpleSample: TRectangle;
    SimplePasswordBox: TCWSFMXPasswordBox;
    FilledPasswordBox: TCWSFMXPasswordBox;
    DisabledPasswordBox: TCWSFMXPasswordBox;
    ReadOnlyPasswordBox: TCWSFMXPasswordBox;
    PasswordBoxModeTitle: TLabel;
    PasswordBoxModeSample: TRectangle;
    HeaderPasswordBox: TCWSFMXPasswordBox;
    HiddenPasswordBox: TCWSFMXPasswordBox;
    StarPasswordBox: TCWSFMXPasswordBox;
    DisablePasswordBoxCheck: TCheckBox;
    PasswordBoxOutputLabel: TLabel;
    Page12ComboBox: TTabItem;
    ComboBoxPage: TLayout;
    ComboBoxHeaderLabel: TLabel;
    ComboBoxDescription: TLabel;
    ComboBoxSimpleTitle: TLabel;
    ComboBoxSimpleSample: TRectangle;
    SimpleComboBox: TCWSFMXComboBox;
    SelectedComboBox: TCWSFMXComboBox;
    DisabledComboBox: TCWSFMXComboBox;
    LongComboBox: TCWSFMXComboBox;
    ComboBoxHeaderTitle: TLabel;
    ComboBoxHeaderSample: TRectangle;
    HeaderComboBox: TCWSFMXComboBox;
    AccentComboBox: TCWSFMXComboBox;
    DisableComboBoxCheck: TCheckBox;
    EditableComboBox: TCWSFMXComboBox;
    ComboBoxOutputLabel: TLabel;
    Page13CalendarView: TTabItem;
    CalendarViewPage: TLayout;
    CalendarViewHeaderLabel: TLabel;
    CalendarViewDescription: TLabel;
    CalendarViewSample: TRectangle;
    SampleCalendarView: TCWSFMXCalendarView;
    CalendarViewOutputLabel: TLabel;
    Page14CalendarDatePicker: TTabItem;
    CalendarDatePickerPage: TLayout;
    CalendarDatePickerHeaderLabel: TLabel;
    CalendarDatePickerDescription: TLabel;
    CalendarDatePickerSample: TRectangle;
    SampleDatePicker: TCWSFMXCalendarDatePicker;
    CalendarDatePickerOutputLabel: TLabel;
    Page15PopupMenu: TTabItem;
    PopupMenuPage: TLayout;
    PopupMenuHeaderLabel: TLabel;
    PopupMenuDescription: TLabel;
    PopupMenuSample: TRectangle;
    FileOptionsButton: TCWSFMXButton;
    OptionsButton: TCWSFMXButton;
    RightClickLabel: TLabel;
    PopupMenuOutputLabel: TLabel;
    TrayIconTitle: TLabel;
    TrayIconSample: TRectangle;
    TrayVisibleCheck: TCWSFMXCheckBox;
    TrayBalloonButton: TCWSFMXButton;
    TrayMinimizeCheck: TCWSFMXCheckBox;
    TrayHideToTrayButton: TCWSFMXButton;
    DemoTrayIcon: TCWSFMXTrayIcon;
    AppVersion: TCWSFMXAppVersion;
    TrayMenu: TCWSFMXPopupMenu;
    TrayMenuShow, TrayMenuNotify, TrayMenuHide: TCWSFMXMenuItem;
    TrayMenuSeparator: TMenuItem;
    Page16Memo: TTabItem;
    MemoPage: TLayout;
    MemoHeaderLabel: TLabel;
    MemoDescription: TLabel;
    MemoSimpleTitle: TLabel;
    MemoSimpleSample: TRectangle;
    SimpleMemo: TCWSFMXMemo;
    LongMemo: TCWSFMXMemo;
    MemoOutputLabel: TLabel;
    MemoOptionsTitle: TLabel;
    MemoOptionsSample: TRectangle;
    HeaderMemo: TCWSFMXMemo;
    ReadOnlyMemo: TCWSFMXMemo;
    DisabledMemo: TCWSFMXMemo;
    DisableMemoCheck: TCheckBox;
    Page17TableView: TTabItem;
    TablePage: TLayout;
    TableHeaderLabel: TLabel;
    TableDescription: TLabel;
    TableBasicTitle: TLabel;
    TableBasicSample: TRectangle;
    BasicTable: TCWSFMXTableView;
    TableModeCombo: TCWSFMXComboBox;
    TableSelectAllButton: TCWSFMXButton;
    TableSelectRangeButton: TCWSFMXButton;
    TableClearSelButton: TCWSFMXButton;
    TableDeleteSelButton: TCWSFMXButton;
    TableAltCheck: TCWSFMXCheckBox;
    TableFrozenCheck: TCWSFMXCheckBox;
    TableCompactCheck: TCWSFMXCheckBox;
    TableNoGridCheck: TCWSFMXCheckBox;
    TableEmptyCheck: TCWSFMXCheckBox;
    TableHoverCheck: TCWSFMXCheckBox;
    TableStyleCheck: TCWSFMXCheckBox;
    TableEditCheck: TCWSFMXCheckBox;
    TableAutoFitCheck: TCWSFMXCheckBox;
    TableOutputLabel: TLabel;
    Page18DBTableView: TTabItem;
    DBTablePage: TLayout;
    DBTableHeaderLabel: TLabel;
    DBTableDescription: TLabel;
    DBTableTitle: TLabel;
    DBTableSample: TRectangle;
    DBTable: TCWSFMXDBTableView;
    DBTableModeCombo: TCWSFMXComboBox;
    DBTableSelectAllButton: TCWSFMXButton;
    DBTableClearSelButton: TCWSFMXButton;
    DBTableSumButton: TCWSFMXButton;
    DBTablePriorButton: TCWSFMXButton;
    DBTableNextButton: TCWSFMXButton;
    DBTableActiveCheck: TCWSFMXCheckBox;
    DBTableEditCheck: TCWSFMXCheckBox;
    DBTableAutoFitCheck: TCWSFMXCheckBox;
    DBTableOutputLabel: TLabel;
    Page19TableCells: TTabItem;
    CellsPage: TLayout;
    CellsHeaderLabel: TLabel;
    CellsDescription: TLabel;
    CellsTitle: TLabel;
    CellsSample: TRectangle;
    KindsTable: TCWSFMXTableView;
    CellsColorCheck: TCWSFMXCheckBox;
    CellsCompactCheck: TCWSFMXCheckBox;
    CellsEditCheck: TCWSFMXCheckBox;
    CellsOutputLabel: TLabel;
    Page20Slider: TTabItem;
    SliderPage: TLayout;
    SliderHeaderLabel, SliderDescription: TLabel;
    SliderSimpleTitle, SliderRangeTitle, SliderTicksTitle, SliderVerticalTitle: TLabel;
    SliderSimpleSample, SliderRangeSample, SliderTicksSample, SliderVerticalSample: TRectangle;
    SimpleSlider, RangeSlider, TickSlider, VerticalSlider, AccentSlider: TCWSFMXSlider;
    DisableSliderCheck: TCheckBox;
    SliderOutputLabel: TLabel;
    Page21Settings: TTabItem;
    SettingsPage: TCWSFMXScrollBox;
    SettingsHeaderLabel, SettingsDescription, SettingsOutputLabel: TLabel;
    SettingsStack: TCWSFMXStackPanel;
    AppearanceHeader: TLabel;
    ThemeCard, AccentCard: TCWSFMXSettingsCard;
    ThemeComboBox, SettingsAccentComboBox: TCWSFMXComboBox;
    DisplaysExpander, BrightnessExpander: TCWSFMXSettingsExpander;
    RememberCard,
    MinimizeCard,
    DetectCard,
    NightLightCard,
    AutoBrightnessCard,
    ContentBrightnessCard,
    AdvancedCard,
    DisabledCard: TCWSFMXSettingsCard;
    AboutHeader: TLabel;
    AboutCard: TCWSFMXSettingsCard;
    AboutVersionText: TCWSFMXTextBlock;
    RememberCheck, MinimizeCheck, AutoBrightnessCheck: TCWSFMXCheckBox;
    DetectButton: TCWSFMXButton;
    NightLightSwitch: TCWSFMXToggleSwitch;
    BrightnessSlider: TCWSFMXSlider;
    ContentBrightnessCombo: TCWSFMXComboBox;
    Page22Radio: TTabItem;
    RadioPage: TLayout;
    RadioHeaderLabel,
    RadioDescription,
    RadioGroupTitle,
    RadioColumnsTitle,
    RadioSingleTitle,
    RadioDisabledTitle,
    RadioOutputLabel: TLabel;
    RadioGroupSample, RadioColumnsSample, RadioSingleSample, RadioDisabledSample: TRectangle;
    OptionsRadio, ColorsRadio: TCWSFMXRadioButtons;
    RadioA, RadioB, RadioC, RadioDisabledOn, RadioDisabledOff: TCWSFMXRadioButton;
    DisableRadioCheck: TCWSFMXCheckBox;
    Page23Progress: TTabItem;
    ProgressPage: TLayout;
    ProgressHeaderLabel,
    ProgressDescription,
    ProgressBarIndTitle,
    ProgressBarDetTitle,
    ProgressRingIndTitle,
    ProgressRingDetTitle,
    ProgressOutputLabel: TLabel;
    ProgressBarIndSample, ProgressBarDetSample, ProgressRingIndSample, ProgressRingDetSample: TRectangle;
    BusyBar, ValueBar: TCWSFMXProgressBar;
    BusyBarState, ValueBarState: TCWSFMXRadioButtons;
    ProgressValueSlider: TCWSFMXSlider;
    BusyRing, SmallRing, ValueRing, TrackRing: TCWSFMXProgressRing;
    BusyRingSwitch: TCWSFMXToggleSwitch;
    Page24ToggleLink: TTabItem;
    ToggleLinkPage: TLayout;
    ToggleLinkHeaderLabel,
    ToggleLinkDescription,
    TglSimpleTitle,
    ToggleThreeTitle,
    LinkUriTitle,
    LinkClickTitle,
    ToggleLinkOutputLabel: TLabel;
    TglSimpleSample, ToggleThreeSample, LinkUriSample, LinkClickSample: TRectangle;
    SimpleToggle, ThreeStateToggle, BoldToggle, ItalicToggle, UnderlineToggle: TCWSFMXToggleButton;
    DisableToggleCheck, DisableLinkCheck: TCWSFMXCheckBox;
    UriLink, ClickLink: TCWSFMXHyperlinkButton;
    Page25Split: TTabItem;
    SplitPage: TLayout;
    SplitHeaderLabel, SplitDescription, SplitTextTitle, SplitToggleTitle, SplitOutputLabel: TLabel;
    SplitTextSample, SplitToggleSample, ColorSwatch: TRectangle;
    ColorSplit: TCWSFMXSplitButton;
    SplitGridTitle: TLabel;
    SplitGridSample: TRectangle;
    SwatchSplit: TCWSFMXSplitButton;
    IconSplit: TCWSFMXSplitButton;
    TextGridSplit: TCWSFMXSplitButton;
    ListToggleSplit, TextToggleSplit: TCWSFMXToggleSplitButton;
    Page26InfoBar: TTabItem;
    InfoBarPage: TLayout;
    InfoBarHeaderLabel, InfoBarDescription, InfoBarSeverityTitle, InfoBarActionTitle, InfoBarOutputLabel: TLabel;
    SeverityInfoBar, ActionInfoBar, LinkInfoBar: TCWSFMXInfoBar;
    SeverityCard: TRectangle;
    SeverityGroup: TCWSFMXRadioButtons;
    InfoBarOpenCheck: TCWSFMXCheckBox;
    Page27Rating: TTabItem;
    RatingPage: TLayout;
    RatingHeaderLabel, RatingDescription, RatingSimpleTitle, RatingPlaceholderTitle, RatingOutputLabel: TLabel;
    RatingSimpleCard, RatingPlaceholderCard: TRectangle;
    SimpleRating, PlaceholderRating: TCWSFMXRatingControl;
    ClearEnabledCheck, ReadOnlyCheck, DisableRatingCheck, HalfRatingCheck: TCWSFMXCheckBox;
    PlaceholderSlider: TCWSFMXSlider;
    Page28NumberBox: TTabItem;
    NumberBoxPage: TLayout;
    NumberBoxHeaderLabel, NumberBoxDescription, NumberBoxExprTitle, NumberBoxSpinTitle, NumberBoxFormatTitle,
      NumberBoxOutputLabel: TLabel;
    NumberBoxExprCard, NumberBoxSpinCard, NumberBoxFormatCard: TRectangle;
    ExprNumberBox, SpinNumberBox, FormatNumberBox: TCWSFMXNumberBox;
    SpinModeGroup: TCWSFMXRadioButtons;
    Page29Repeat: TTabItem;
    RepeatPage: TLayout;
    RepeatHeaderLabel, RepeatDescription, RepeatTitle, RepeatCountLabel: TLabel;
    RepeatCard: TRectangle;
    SimpleRepeatButton: TCWSFMXRepeatButton;
    Page30Suggest: TTabItem;
    SuggestPage: TLayout;
    SuggestHeaderLabel, SuggestDescription, SuggestBasicTitle, SuggestQueryTitle, SuggestOutputLabel: TLabel;
    SuggestBasicCard, SuggestQueryCard: TRectangle;
    CatSuggestBox, ControlSuggestBox: TCWSFMXAutoSuggestBox;
    Page31ToolTip: TTabItem;
    ToolTipPage: TLayout;
    ToolTipHeaderLabel, ToolTipDescription, ToolTipSimpleTitle, ToolTipLongTitle, ToolTipPlacementTitle,
      LongToolTipLabel: TLabel;
    ToolTipSimpleCard, ToolTipLongCard, ToolTipOptionsCard: TRectangle;
    SimpleToolTipButton, BottomToolTipButton, RightToolTipButton: TCWSFMXButton;
    WinUIToolTipCheck: TCWSFMXCheckBox;
    AppToolTip: TCWSFMXToolTip;
    Page32Gauge: TTabItem;
    GaugePage: TLayout;
    GaugeHeaderLabel, GaugeDescription, GaugeOutputLabel: TLabel;
    GaugeRingCard, GaugeHalfCard, GaugeOptionsCard: TRectangle;
    GaugeRing1, GaugeRing2, GaugeRing3, GaugeRing4, GaugeRing5, GaugeRing6,
      GaugeHalf1, GaugeHalf2, GaugeHalf3, GaugeHalf4, GaugeHalf5, GaugeHalf6: TCWSFMXProgressGauge;
    GaugeValueSlider: TCWSFMXSlider;
    GaugeRoundCheck: TCWSFMXCheckBox;
    GaugeTextKind: TCWSFMXRadioButtons;
    Page33Trend: TTabItem;
    TrendPage: TLayout;
    TrendHeaderLabel, TrendDescription, TrendSeverityTitle, TrendShapeTitle, TrendOutputLabel: TLabel;
    TrendSeverityCard, TrendShapeCard, TrendOptionsCard: TRectangle;
    Trend1, Trend2, Trend3, Trend4, Trend5, Trend6, Trend7, Trend8, Trend9, Trend10, Trend11, Trend12,
      Trend13, Trend14: TCWSFMXTrendLabel;
    TrendCapsuleCheck, TrendEnabledCheck: TCWSFMXCheckBox;
    TrendCornerSlider: TCWSFMXSlider;
    Page34Panel: TTabItem;
    PanelPage: TLayout;
    PanelHeaderLabel, PanelDescription, PanelOutputLabel, Panel1Title, Panel1Text, Panel2Title, Panel2Text,
      Panel3Title, Panel3Text, Panel4Title, Panel4Text: TLabel;
    Panel1, Panel2, Panel3, Panel4: TCWSFMXPanel;
    Panel4Header, PanelOptionsCard: TRectangle;
    PanelCornerSlider, PanelSmoothSlider: TCWSFMXSlider;
    PanelClipCheck, PanelShadowCheck: TCWSFMXCheckBox;
    AcrylicSource: TRectangle;
    AcrylicCircle1, AcrylicCircle2, AcrylicCircle3: TCircle;
    AcrylicPanel1: TCWSFMXAcrylicPanel;
    AcrylicTitle: TLabel;
    AcrylicBlurSlider: TCWSFMXSlider;
    Page35TextBlock: TTabItem;
    TextBlockPage: TLayout;
    TbHeader, TbDescription, TbCaption, TbBody, TbBodyStrong, TbBodyLarge, TbBodyLargeStrong, TbSubtitle,
      TbTitle, TbTitleLarge, TbDisplay, TbParagraph: TCWSFMXTextBlock;
    TbRampCard, TbParaCard: TRectangle;
    Page36Frame: TTabItem;
    FramePage: TLayout;
    FrHeader, FrDescription, FrStatus: TCWSFMXTextBlock;
    FrameNav: TCWSFMXNavigationView;
    DemoFrame: TCWSFMXFrame;
    Page37TimePicker: TTabItem;
    TimePickerPage: TLayout;
    TpHeader, TpDescription, TpSimpleLabel, TpIncrementLabel, Tp24Label, TpOutput: TCWSFMXTextBlock;
    TpSimple, TpIncrement, Tp24: TCWSFMXTimePicker;
    Page38DatePicker: TTabItem;
    DatePickerPage: TLayout;
    DpkHeader, DpkDescription, DpkSimpleLabel, DpkNoYearLabel, DpkRangeLabel, DpkOutput: TCWSFMXTextBlock;
    DpkSimple, DpkNoYear, DpkRange: TCWSFMXDatePicker;
    Page39ListView: TTabItem;
    ListViewPage: TLayout;
    LvHeader, LvDescription, LvBasicLabel, LvContactsLabel, LvOutput: TCWSFMXTextBlock;
    LvBasic, LvContacts: TCWSFMXListView;
    LvModeCombo, LvSourceCombo: TCWSFMXComboBox;
    LvFavoriteCheck: TCWSFMXCheckBox;
    Page40Rail: TTabItem;
    RailPage: TLayout;
    RailHeader, RailDescription, RailNavText, RailStdLabel, RailCmpLabel, RailLrgLabel, RailCusLabel, RailBarLabel,
      RailOutput: TCWSFMXTextBlock;
    RailNav: TCWSFMXNavigationView;
    RailStd1, RailStd2, RailStd3, RailStd4, RailCmp1, RailCmp2, RailCmp3, RailLrg1, RailLrg2, RailLrg3, RailCus1, RailCus2, RailCus3,
      RailBar1, RailBar2, RailBar3, RailBar4: TCWSFMXRailButton;
    Page41InfoBadge, Page42MenuBar, Page43CommandBar, Page44ColorPicker: TTabItem;
    BadgePage, MenuBarPage, CommandBarPage, ColorPickerPage, BadgeStyles: TLayout;
    BadgeHeader, BadgeDescription, BadgeKindLabel, BadgeStyleLabel, BadgeOutput, MenuBarHeader, MenuBarDescription,
      MenuBarOutput, CommandBarHeader, CommandBarDescription, CommandBarRightLabel, CommandBarOutput, ColorPickerHeader,
      ColorPickerOutput: TCWSFMXTextBlock;
    BadgeDot, BadgeIcon, BadgeValue, BadgeCapped, BadgeOnButtonBadge: TCWSFMXInfoBadge;
    BadgeOnButton: TCWSFMXButton;
    MainBarMenu: TCWSFMXPopupMenu;
    BarFile, BarEdit, BarHelp, BarFileSep: TMenuItem;
    BarFileNew, BarFileOpen, BarFileSave, BarFileExit, BarEditUndo, BarEditCut, BarEditCopy, BarEditPaste,
      BarHelpAbout: TCWSFMXMenuItem;
    DemoMenuBar: TCWSFMXMenuBar;
    DemoCommandBar, DemoCommandBar2: TCWSFMXCommandBar;
    DemoColorPicker: TCWSFMXColorPicker;
    ColorPickerRing, ColorPickerAlpha, ColorPickerMore: TCWSFMXCheckBox;
    Page45PersonPicture: TTabItem;
    PersonPicturePage: TCWSFMXScrollBox;
    PersonPictureContent: TLayout;
    PersonPictureHeader, PersonPictureInfo, PersonPictureKindsTitle, PersonPictureBadgesTitle, PersonPictureShapesTitle,
      PersonPictureOptionsTitle: TCWSFMXTextBlock;
    PersonPictureKinds, PersonPictureBadges, PersonPictureShapes, PersonPictureOptions: TCWSFMXPanel;
    PersonPhoto, PersonName, PersonInitials, PersonContact, PersonGroup, PersonBadgeNumber, PersonBadgeMax,
      PersonBadgeGlyph, PersonBadgeImage, PersonSize24, PersonSize32, PersonSize48, PersonSize64, PersonRounded,
      PersonSquare, PersonColored, PersonColoredDark: TCWSFMXPersonPicture;
    PersonNameBox: TCWSFMXTextBox;
    PersonBadgeBox: TCWSFMXNumberBox;
    PersonGroupCheck: TCWSFMXCheckBox;
    Page48Section: TTabItem;
    SectionPage: TLayout;
    SectionHeaderLabel, SectionDescription: TLabel;
    SectionBarCard, SectionShapesCard, SectionOptionsCard: TRectangle;
    SectionBar, SectionPie, SectionCircle, SectionBars, SectionLines: TCWSFMXSectionProgress;
    SectionGapSlider, SectionStrokeSlider, SectionBorderSlider: TCWSFMXSlider;
    SectionBorderCombo, SectionValueColorCombo: TCWSFMXComboBox;
    SectionCapButtons: TCWSFMXRadioButtons;
    SectionLegendCheck, SectionValuesCheck: TCWSFMXCheckBox;
    SectionRandomButton: TCWSFMXButton;
    Page46Expander: TTabItem;
    ExpanderPage: TCWSFMXScrollBox;
    ExpanderContent: TLayout;
    ExpanderHeaderText, ExpanderInfo, ExpanderTextTitle, ExpanderUpTitle, ExpanderControlsTitle,
      ExpanderPaddingTitle, ExpanderDisabledTitle, ExpTextContent, ExpUpContent, ExpPaddingContent,
      ExpDisabledContent: TCWSFMXTextBlock;
    ExpText, ExpUp, ExpSettings, ExpPadding, ExpDisabled: TCWSFMXExpander;
    ExpNotifySwitch: TCWSFMXToggleSwitch;
    ExpSoundCheck, ExpBannerCheck, ExpAnimCheck: TCWSFMXCheckBox;
    ExpSettingsButton: TCWSFMXButton;
    TbWidthSlider, TbMaxLinesSlider: TCWSFMXSlider;
    TbWrapCheck, TbTrimCheck, TbEnabledCheck: TCWSFMXCheckBox;
    TbOutputLabel: TLabel;
    InfoBarActionButton: TCWSFMXButton;
    InfoBarLink: TCWSFMXHyperlinkButton;
    DisableSplitCheck: TCWSFMXCheckBox;
    ColorMenu, ListMenu: TPopupMenu;
    ColorRed, ColorOrange, ColorGreen, ColorBlue, ListBullets, ListNumbers, ListLetters: TMenuItem;
    DemoMemTable: TFDMemTable;
    DemoDataSource: TDataSource;
    FileMenu: TCWSFMXPopupMenu;
    FileOpen, FileSendTo, FileRename, FileDelete, FileFavorite: TCWSFMXMenuItem;
    SendBluetooth, SendDesktop, SendCompressed, SendZip, SendSevenZip, FileSeparator: TMenuItem;
    OptionsMenu: TCWSFMXPopupMenu;
    OptionReset: TCWSFMXMenuItem;
    OptionSeparator, OptionRepeat, OptionShuffle, OptionSeparator2, OptionNone, OptionDate: TMenuItem;
    BarMenu: TCWSFMXPopupMenu;
    BarShare, BarSave, BarDelete, BarResize: TCWSFMXMenuItem;
    BarSep1, BarSep2, BarSplit, BarMove: TMenuItem;
    EmailMenu: TPopupMenu;
    MenuSend: TMenuItem;
    MenuReply: TMenuItem;
    MenuReplyAll: TMenuItem;
    SaveWorkDialog: TCWSFMXContentDialog;
    SearchEdit: TCWSFMXTextBox;
    { Home page }
    Page47Home: TTabItem;
    HomePage: TCWSFMXScrollBox;
    HomeContent: TLayout;
    HomeHero: TLayout;
    HomeHeroPicture: TLayout;
    HomeVersionText: TCWSFMXTextBlock;
    HomeTitleText: TCWSFMXTextBlock;
    HomeTiles: TLayout;
    HomeTilesContent: TLayout;
    HomeTilesLeft: TCWSFMXButton;
    HomeTilesRight: TCWSFMXButton;
    HomeSectionRecent: TLayout;
    HomeSectionRecentTitle: TCWSFMXTextBlock;
    HomeSectionBasicInput: TLayout;
    HomeSectionBasicInputTitle: TCWSFMXTextBlock;
    HomeSectionCollections: TLayout;
    HomeSectionCollectionsTitle: TCWSFMXTextBlock;
    HomeSectionDateTime: TLayout;
    HomeSectionDateTimeTitle: TCWSFMXTextBlock;
    HomeSectionDialogs: TLayout;
    HomeSectionDialogsTitle: TCWSFMXTextBlock;
    HomeSectionMenus: TLayout;
    HomeSectionMenusTitle: TCWSFMXTextBlock;
    HomeSectionNavigation: TLayout;
    HomeSectionNavigationTitle: TCWSFMXTextBlock;
    HomeSectionStatus: TLayout;
    HomeSectionStatusTitle: TCWSFMXTextBlock;
    HomeSectionText: TLayout;
    HomeSectionTextTitle: TCWSFMXTextBlock;
    HomeSectionLayout: TLayout;
    HomeSectionLayoutTitle: TCWSFMXTextBlock;
    HomeSectionWindow: TLayout;
    HomeSectionWindowTitle: TCWSFMXTextBlock;
    procedure FormCreate(Sender: TObject);
    procedure FixDemoTabOrder(const AParent: TFmxObject);
    procedure CenterPages;
    procedure PageColumnResize(Sender: TObject);
    procedure FormThemeChanged(Sender: TObject);
    { Button page }
    procedure SampleButtonClick(Sender: TObject);
    procedure DisableButtonCheckChange(Sender: TObject);
    procedure ApplyButtonStateSwitches;
    { DropDownButton page }
    procedure BuildDemoImages;
    procedure FormDeviceRestored(Sender: TObject);
    procedure DropDownMenuItemClick(Sender: TObject);
    procedure DisableDropDownCheckChange(Sender: TObject);
    procedure ApplyDropDownSwitches;
    { CheckBox page }
    procedure CheckBoxChange(Sender: TObject);
    procedure DisableCheckBoxCheckChange(Sender: TObject);
    procedure AnimTimerTick(Sender: TObject);
    procedure ApplyCheckBoxSwitches;
    { ToggleSwitch page }
    procedure ToggleSwitchChange(Sender: TObject);
    procedure DisableSwitchCheckChange(Sender: TObject);
    procedure ApplyToggleSwitchSwitches;
    procedure TextBoxChangeTracking(Sender: TObject);
    procedure TextBoxClear(Sender: TObject);
    procedure DisableTextBoxCheckChange(Sender: TObject);
    procedure ApplyTextBoxSwitches;
    procedure PasswordBoxChangeTracking(Sender: TObject);
    procedure PasswordBoxReveal(Sender: TObject);
    procedure DisablePasswordBoxCheckChange(Sender: TObject);
    procedure ApplyPasswordBoxSwitches;
    { ComboBox page }
    procedure ComboBoxChange(Sender: TObject);
    procedure ComboBoxTextSubmitted(Sender: TObject; const AText: string; var AHandled: Boolean);
    procedure DisableComboBoxCheckChange(Sender: TObject);
    procedure ApplyComboBoxSwitches;
    { CalendarView page }
    procedure CalendarViewSelectedDateChanged(Sender: TObject);
    procedure ApplyCalendarViewSwitches;
    { CalendarDatePicker page }
    procedure DatePickerDateChanged(Sender: TObject);
    procedure ApplyDatePickerSwitches;
    { PopupMenu page }
    procedure FileOptionsButtonClick(Sender: TObject);
    procedure OptionsButtonClick(Sender: TObject);
    procedure PopupMenuItemClick(Sender: TObject);
    procedure ApplyPopupMenuSwitches;
    procedure TrayVisibleCheckChange(Sender: TObject);
    procedure TrayBalloonButtonClick(Sender: TObject);
    procedure TrayMinimizeCheckChange(Sender: TObject);
    procedure TrayHideToTrayButtonClick(Sender: TObject);
    procedure TrayMenuShowClick(Sender: TObject);
    procedure TrayMenuHideClick(Sender: TObject);
    procedure DemoTrayIconDblClick(Sender: TObject);
    procedure DemoTrayIconBalloonClick(Sender: TObject);
    { Memo page }
    procedure MemoChangeTracking(Sender: TObject);
    procedure DisableMemoCheckChange(Sender: TObject);
    procedure ApplyMemoSwitches;
    { TableView pages }
    procedure BasicTableSelectionChanged(Sender: TObject);
    procedure TableModeComboChange(Sender: TObject);
    procedure TableSelectAllClick(Sender: TObject);
    procedure TableSelectRangeClick(Sender: TObject);
    procedure TableClearSelClick(Sender: TObject);
    procedure TableDeleteSelClick(Sender: TObject);
    procedure DBTableSelectionChanged(Sender: TObject);
    procedure DBTableModeComboChange(Sender: TObject);
    procedure DBTableSelectAllClick(Sender: TObject);
    procedure DBTableClearSelClick(Sender: TObject);
    procedure DBTableSumClick(Sender: TObject);
    procedure BasicTableGetCellStyle(
        Sender: TObject;
        const AColumn: TCWSFMXTableColumn;
        const ARow: Integer;
        const AState: TCWSFMXTableCellStates;
        var AStyle: TCWSFMXTableCellStyle
    );
    procedure BasicTableCellClick(Sender: TObject; const AColumn: TCWSFMXTableColumn; const ARow, AElement: Integer);
    procedure BasicTableCellValueChanged(Sender: TObject; const AColumn: TCWSFMXTableColumn; const ARow: Integer);
    procedure DBTableCellValueChanged(Sender: TObject; const AColumn: TCWSFMXTableColumn; const ARow: Integer);
    procedure DBTableEditCheckChange(Sender: TObject);
    procedure DBTableAutoFitCheckChange(Sender: TObject);
    procedure BasicTableSorted(
        Sender: TObject;
        const AColumn: TCWSFMXTableColumn;
        const ADirection: TCWSFMXTableSortDirection
    );
    procedure TableOptionChange(Sender: TObject);
    procedure DemoDataSourceDataChange(Sender: TObject; Field: TField);
    procedure DBTableMoveClick(Sender: TObject);
    procedure DBTableActiveCheckChange(Sender: TObject);
    procedure FillDemoTable;
    procedure ApplyTableSwitches;
    procedure SliderChange(Sender: TObject);
    procedure DisableSliderCheckChange(Sender: TObject);
    procedure ApplySliderSwitches;
    procedure SettingsExpandedChanged(Sender: TObject);
    procedure SettingsButtonClick(Sender: TObject);
    procedure SettingsSwitchChange(Sender: TObject);
    procedure SettingsSliderChange(Sender: TObject);
    procedure SettingsCardClick(Sender: TObject);
    procedure ApplySettingsSwitches;
    procedure RadioButtonChange(Sender: TObject);
    procedure RadioButtonsChange(Sender: TObject);
    procedure DisableRadioCheckChange(Sender: TObject);
    procedure ApplyRadioSwitches;
    procedure BarStateChange(Sender: TObject);
    procedure ProgressValueChange(Sender: TObject);
    procedure BusyRingSwitchChange(Sender: TObject);
    procedure ApplyProgressSwitches;
    procedure ProgressDropTimer(Sender: TObject);
    procedure ToggleButtonChange(Sender: TObject);
    procedure DisableToggleCheckChange(Sender: TObject);
    procedure DisableLinkCheckChange(Sender: TObject);
    procedure HyperlinkClick(Sender: TObject);
    procedure ApplyToggleLinkSwitches;
    procedure ColorSplitClick(Sender: TObject);
    procedure GridSplitItemClick(Sender: TObject; const AIndex: Integer);
    procedure ColorMenuItemClick(Sender: TObject);
    procedure ListMenuItemClick(Sender: TObject);
    procedure ToggleSplitChange(Sender: TObject);
    procedure DisableSplitCheckChange(Sender: TObject);
    procedure ApplySplitSwitches;
    procedure SeverityGroupChange(Sender: TObject);
    procedure InfoBarOpenCheckChange(Sender: TObject);
    procedure InfoBarClosed(Sender: TObject);
    procedure InfoBarActionClick(Sender: TObject);
    procedure ApplyInfoBarSwitches;
    procedure RatingValueChanged(Sender: TObject);
    procedure RatingOptionChange(Sender: TObject);
    procedure PlaceholderSliderChange(Sender: TObject);
    procedure ApplyRatingSwitches;
    procedure NumberBoxValueChanged(Sender: TObject);
    procedure SpinModeGroupChange(Sender: TObject);
    procedure ApplyNumberBoxSwitches;
    procedure RepeatButtonClick(Sender: TObject);
    procedure ApplyRepeatSwitches;
    procedure SuggestionChosen(Sender: TObject; const AIndex: Integer);
    procedure QuerySubmitted(Sender: TObject; const AQueryText: string; const AChosenIndex: Integer);
    procedure ApplySuggestSwitches;
    procedure AppToolTipShow(Sender: TObject; const AControl: TControl; var AText: string;
      var APlacement: TCWSFMXToolTipPlacement; var AShow: Boolean);
    procedure WinUIToolTipCheckChange(Sender: TObject);
    procedure ApplyToolTipSwitches;
    procedure SectionOptionChange(Sender: TObject);
    procedure SectionRandomButtonClick(Sender: TObject);
    procedure ApplySectionSwitches;
    function SectionControls: TArray<TCWSFMXSectionProgress>;
    procedure GaugeValueChange(Sender: TObject);
    procedure GaugeOptionChange(Sender: TObject);
    procedure ApplyGaugeSwitches;
    function Gauges: TArray<TCWSFMXProgressGauge>;
    procedure TrendOptionChange(Sender: TObject);
    procedure ApplyTrendSwitches;
    procedure PanelOptionChange(Sender: TObject);
    procedure AcrylicBlurSliderChange(Sender: TObject);
    procedure ApplyPanelSwitches;
    function TrendLabels: TArray<TCWSFMXTrendLabel>;
    procedure ApplyClipSwitches;
    procedure TextBlockOptionChange(Sender: TObject);
    procedure ApplyTextBlockSwitches;
  private
    { -frameperf FILE: one line per paint of the frame during the transitions }
    FPerfLog: TStringList;
    FPerfFile: string;
    FPerfNav, FPerfLast, FPerfPaintStart: Int64;
    procedure FramePerfPainting(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
    procedure FramePerfPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
  private
    { -paneperf FILE: one line per paint of the window during the pane
      animations of the demo shell (-panesteps) }
    FPaneLog: TStringList;
    FPaneFile: string;
    FPaneReq, FPaneLast: Int64;
    FPaneLogging: Boolean;
    function PaneStep(const AOpen: Boolean): TThreadProcedure;
  protected
    procedure PaintRects(const UpdateRects: array of TRectF); override;
  published
    procedure DemoFrameNavigated(Sender: TObject; APage: TCommonCustomForm;
      AMode: TCWSFMXNavigationMode);
    procedure ApplyFrameSwitches;
    function FrameStep(const AStep: Char): TThreadProcedure;
    procedure TimePickerTimeChanged(Sender: TObject);
    procedure ApplyTimePickerSwitches;
    function TimePickerKey(const AKey: Char): TThreadProcedure;
    procedure DpkDateChanged(Sender: TObject);
    procedure ApplyDpkSwitches;
    function DpkKey(const AKey: Char): TThreadProcedure;
    procedure LvItemClick(Sender: TObject; const AIndex: Integer);
    procedure LvElementClick(Sender: TObject; const AIndex: Integer; const AElement: TCWSFMXListElement);
    procedure LvSelectionChanged(Sender: TObject);
    procedure LvOptionChange(Sender: TObject);
    procedure LvContactsGetItem(Sender: TObject; const AIndex: Integer; const AItem: TCWSFMXListItem);
    procedure ApplyListViewSwitches;
    procedure ApplyNavPillSwitches;
    procedure RailNavSelectionChanged(Sender: TObject; AItem: TCWSFMXNavItem);
    procedure RailButtonSelectedChanged(Sender: TObject);
    procedure ApplyRailSwitches;
    procedure ApplyBarSwitches;
    procedure BadgeButtonClick(Sender: TObject);
    procedure MenuBarItemClick(Sender: TObject);
    procedure CommandBarClick(Sender: TObject);
    procedure DemoColorPickerChanged(Sender: TObject);
    procedure ColorPickerOptionChange(Sender: TObject);
    procedure PersonPictureOptionChange(Sender: TObject);
    procedure BuildTwoToneMenuItems;
    procedure BuildPersonPictures;
    procedure ApplyPersonPictureSwitches;
    procedure ExpanderExpanding(Sender: TObject);
    procedure ExpanderCollapsed(Sender: TObject);
    procedure ExpAnimCheckChange(Sender: TObject);
    procedure ApplyExpanderSwitches;
    procedure ExpToggleLater(AExpander: TCWSFMXExpander);
    function RailItem(const AIndex: Integer): TCWSFMXNavItem;
    procedure RailPointAt(const AIndex: Integer; const APress: Boolean);
    procedure KindsTableGetCellStyle(
        Sender: TObject;
        const AColumn: TCWSFMXTableColumn;
        const ARow: Integer;
        const AState: TCWSFMXTableCellStates;
        var AStyle: TCWSFMXTableCellStyle
    );
    procedure KindsTableCellClick(Sender: TObject; const AColumn: TCWSFMXTableColumn; const ARow, AElement: Integer);
    procedure CellsOptionChange(Sender: TObject);
    procedure HoverKindsButton(const ARow: Integer; const ACol: Integer = 5; const AX: Single = 24);
    procedure OpenKindsLookup(const ARow: Integer);
    procedure KindsTableCellValueChanged(Sender: TObject; const AColumn: TCWSFMXTableColumn; const ARow: Integer);
    procedure KindsTableGetCellButton(
        Sender: TObject;
        const AButton: TCWSFMXTableCellButton;
        const ARow: Integer;
        var AVisible, AEnabled: Boolean;
        var AText, AGlyph: string
    );
    procedure KindsFavoriteClick(Sender: TObject; const AButton: TCWSFMXTableCellButton; const ARow: Integer);
    procedure KindsDeleteClick(Sender: TObject; const AButton: TCWSFMXTableCellButton; const ARow: Integer);
    { Home page }
    procedure HomeContentResize(Sender: TObject);
    procedure HomeHeroPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
    procedure HomeTilesResize(Sender: TObject);
    procedure HomeTilesScrollClick(Sender: TObject);
    procedure HomeTilesArrowPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
    { Demo shell }
    procedure ShellNavSelectionChanged(Sender: TObject; AItem: TCWSFMXNavItem);
    procedure TitleBarButtonClick(Sender: TObject; AItem: TCWSFMXTitleBarButtonItem);
    procedure SystemMenuItemClick(Sender: TObject; AItem: TCWSFMXSystemMenuItem);
    { Window & title bar page }
    procedure LightButtonClick(Sender: TObject);
    procedure DarkButtonClick(Sender: TObject);
    procedure SystemButtonClick(Sender: TObject);
    procedure AppAccentComboBoxChange(Sender: TObject);
    procedure ThemeComboBoxChange(Sender: TObject);
    procedure SettingsAccentComboBoxChange(Sender: TObject);
    procedure HeightSpinChange(Sender: TObject);
    procedure CenterCheckChange(Sender: TObject);
    procedure ShowIconCheckChange(Sender: TObject);
    procedure ShowMinCheckChange(Sender: TObject);
    procedure ShowMaxCheckChange(Sender: TObject);
    procedure CustomColorsCheckChange(Sender: TObject);
    procedure AccentSettingsCheckChange(Sender: TObject);
    procedure MicaCheckChange(Sender: TObject);
    procedure AddButtonClick(Sender: TObject);
    procedure RemoveButtonClick(Sender: TObject);
    procedure ToggleEnabledButtonClick(Sender: TObject);
    procedure BigMenuCheckChange(Sender: TObject);
    { ScrollBox page }
    procedure SmoothCheckChange(Sender: TObject);
    procedure EnabledCheckChange(Sender: TObject);
    procedure RoundCheckChange(Sender: TObject);
    procedure DirectionRadioChange(Sender: TObject);
    { NavigationView pages; TabsApplyStyleLookup also serves Pages }
    procedure NavModeRadioChange(Sender: TObject);
    procedure NavOptionChange(Sender: TObject);
    procedure NavViewSelectionChanged(Sender: TObject; AItem: TCWSFMXNavItem);
    procedure NavViewEvent(Sender: TObject);
    procedure TabsNavSelectionChanged(Sender: TObject; AItem: TCWSFMXNavItem);
    procedure TabsApplyStyleLookup(Sender: TObject);
    { ContentDialog page }
    procedure ShowDialogClick(Sender: TObject);
    procedure ShowDialogFormClick(Sender: TObject);
    procedure DialogOptionChange(Sender: TObject);
    procedure DialogDefaultChange(Sender: TObject);
    procedure DialogEvent(Sender: TObject);
    procedure DialogClosing(Sender: TObject; const AResult: TCWSFMXContentDialogResult; var ACancel: Boolean);
  private
    FDatePickerKeyTarget: TCWSFMXDatePicker;
    FSettingsLoaded: Boolean;
    FUpdatingAppearance: Boolean;
    FRepeatClicks: Integer;
    FAddedCount: Integer;
    { TableView cells: the names marked as favourites. }
    FFavorites: string;
    { -tvvirtual: the rows of the basic table that are "loaded", the ones being
      loaded and the timer that stands for the time a load takes. }
    FVirtualLoaded: TCWSFMXIndexRanges;
    FVirtualNeeded: TCWSFMXIndexRange;
    FVirtualTimer: TTimer;
    { -lvvirtual: the same for the items of the contacts list. }
    FLvLoaded: TCWSFMXIndexRanges;
    FLvNeeded: TCWSFMXIndexRange;
    FLvTimer: TTimer;
    { -tvcellshot: where the hover switches save a picture of the table. }
    FShotPath: string;
    FPage: TDemoPage;
    { The pages Back returns to, the latest one at the end. }
    FHistory: TArray<TDemoPage>;
    FHomePicture: TDemoHomePicture;
    FHomeLayout: Boolean; // HomeContentResize is running
    FHomeTilesPos: Single; // scroll position of the tile row
    { -focuslog FILE: the focused control and the scroll positions above it. }
    FFocusLog: string;
    FFocusLogLine: string;
    procedure VirtualTableGetCellText(
        Sender: TObject;
        const AColumn: TCWSFMXTableColumn;
        const ARow: Integer;
        var AText: string;
        var ALoaded: Boolean
    );
    procedure VirtualTableRangeNeeded(Sender: TObject; const AFirst, ALast: Integer);
    procedure VirtualTimerTick(Sender: TObject);
    procedure LvRangeNeeded(Sender: TObject; const AFirst, ALast: Integer);
    procedure LvTimerTick(Sender: TObject);
    procedure PrepareVirtualList;
    procedure MakeTableVirtual;
    procedure FocusLogTick(Sender: TObject);
    procedure SelectPage(const APage: TDemoPage);
    procedure GoBack;
    procedure UpdateBackButton;
    function FindPageTab(const APage: TDemoPage): TTabItem;
    procedure UpdateHome(const AReload: Boolean = False);
    procedure BuildHomeCards;
    procedure HomeCardClick(Sender: TObject);
    procedure HomeTileEnter(Sender: TObject);
    procedure ScrollHomeTiles(const APosition: Single; const AAnimate: Boolean);
    procedure PlaceSearchBox;
    procedure ShowDialogResult(const AResult: TCWSFMXContentDialogResult);
    procedure ApplyCommandLine;
    procedure LoadSettings;
    procedure UpdateAppearanceControls;
    procedure ApplyAccentIndex(const AIndex: Integer);
    procedure SaveSettings;
    procedure ApplyScrollBoxSwitches;
    procedure ApplyNavViewSwitches;
  public
    destructor Destroy; override;
    function DispatchDialogKey(const AKey: Word; const AKeyChar: WideChar; const AShift: TShiftState): Boolean; override;
  end;

var
  MainFormInstance: TMainForm;

implementation

{$R *.fmx}

uses
  System.Diagnostics, System.IOUtils, System.Devices, System.Generics.Collections, FMX.Platform.Win, FMX.Canvas.D2D, CWSFMX.WinUI.RoundedClip,
  CWSFMX.WinUI.Version, CWSFMX.WinUI.Icon, CWSFMX.WinUI.SvgImport, Demo.SignInDialog, Demo.Settings;

function WinInvalidateRect(AWnd: NativeUInt; ARect: Pointer; AErase: LongBool): LongBool; stdcall;
  external 'user32.dll' name 'InvalidateRect';
function WinUpdateWindow(AWnd: NativeUInt): LongBool; stdcall; external 'user32.dll' name 'UpdateWindow';

function WinGetSystemMetrics(AIndex: Integer): Integer; stdcall; external 'user32.dll' name 'GetSystemMetrics';
function WinGetDesktopWindow: NativeUInt; stdcall; external 'user32.dll' name 'GetDesktopWindow';
function WinGetWindowRect(AWnd: NativeUInt; out ARect: TRect): LongBool; stdcall;
  external 'user32.dll' name 'GetWindowRect';

procedure LogDevices(const AWhere: string); forward;

const
  { Tag of the labels and rectangles that take their color from the theme
    (FormThemeChanged); set in Demo.MainForm.fmx. }
  TagPrimaryText = 101;
  TagSecondaryText = 102;
  TagCard = 104;
  TagSample = 105; // example area of WinUI Gallery (ControlExample)

  GlyphStar = #$E734;

{ TMainForm }

destructor TMainForm.Destroy;
begin
  // The form's OnThemeChanged may still fire while the controls are freed.
  OnThemeChanged := nil;
  if FPerfLog <> nil then
  begin
    FPerfLog.SaveToFile(FPerfFile);
    FreeAndNil(FPerfLog);
  end;
  if FPaneLog <> nil then
  begin
    FPaneLog.SaveToFile(FPaneFile);
    FreeAndNil(FPaneLog);
  end;
  inherited;
  // After the table and the list that ask them.
  FVirtualLoaded.Free;
  FLvLoaded.Free;
  FHomePicture.Free;
end;


procedure TMainForm.FixDemoTabOrder(const AParent: TFmxObject);
var
  I: Integer;
  C: TControl;
begin
  // Many pages were written by hand in the .fmx without TabOrder. FMX puts a
  // loaded control into the tab order only through its stored TabOrder (the IDE
  // always stores one), so Tab skipped those pages: every stored control that
  // is not in the tab order gets its child index. The page tabs are switched
  // by the navigation view (TabPosition None), so they must not take the focus
  // themselves.
  for I := 0 to AParent.ChildrenCount - 1 do
    if AParent.Children[I] is TControl then
    begin
      C := TControl(AParent.Children[I]);
      if C is TTabItem then
        C.TabStop := False
      else if C.Stored and (C.TabOrder < 0) then
        C.TabOrder := I;
      FixDemoTabOrder(C);
    end;
end;

const
  { Width of the content column of a page, as in the Windows 11 Settings app
    (the padding of the page included). }
  PageColumnMaxWidth = 1000;

procedure TMainForm.CenterPages;

  // The page of a tab: a TLayout (Align Client) under the tab or under the
  // content object the tab item keeps its children in.
  function FindPage(const AParent: TFmxObject; const ADepth: Integer): TLayout;
  var
    I: Integer;
    Child: TFmxObject;
  begin
    Result := nil;
    for I := 0 to AParent.ChildrenCount - 1 do
    begin
      Child := AParent.Children[I];
      if (Child.ClassType = TLayout) and (TLayout(Child).Align = TAlignLayout.Client) then
        Exit(TLayout(Child));
      if (ADepth > 0) and (Child is TControl) and not (Child is TLayout) then
      begin
        Result := FindPage(Child, ADepth - 1);
        if Result <> nil then
          Exit;
      end;
    end;
  end;

var
  I, K: Integer;
  Page, Column: TLayout;
  Children: TArray<TFmxObject>;
begin
  // The pages are a TLayout (Align Client) with children placed by Align and
  // Anchors over the whole width. Their children move into a column that
  // stretches up to PageColumnMaxWidth and is centered in the page; the
  // column has the page size at the move, so the anchors stay as designed.
  // Pages that are a TCWSFMXScrollBox use ContentMaxWidth (set in the .fmx).
  for I := 0 to Pages.TabCount - 1 do
  begin
    Page := FindPage(Pages.Tabs[I], 1);
    if (Page = nil) or Assigned(Page.OnResize) then
      Continue;
    Column := TLayout.Create(Self);
    Column.Stored := False;
    Column.SetBounds(0, 0, Page.Width, Page.Height);
    Column.Padding.Rect := Page.Padding.Rect;
    Page.Padding.Rect := TRectF.Empty;
    SetLength(Children, Page.ChildrenCount);
    for K := 0 to Page.ChildrenCount - 1 do
      Children[K] := Page.Children[K];
    Column.Parent := Page;
    // One realign after the move: Align Top children keep their order.
    Column.BeginUpdate;
    try
      for K := 0 to High(Children) do
        Children[K].Parent := Column;
    finally
      Column.EndUpdate;
    end;
    Page.TagObject := Column;
    Page.OnResize := PageColumnResize;
    PageColumnResize(Page);
  end;
end;

procedure TMainForm.PageColumnResize(Sender: TObject);
var
  Page: TControl;
  Width: Single;
begin
  Page := TControl(Sender);
  if not (Page.TagObject is TControl) then
    Exit;
  Width := Min(Page.Width, PageColumnMaxWidth);
  TControl(Page.TagObject).SetBounds(Round((Page.Width - Width) / 2), 0, Width, Page.Height);
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  // Everything is designed in Demo.MainForm.fmx; here only the initial
  // selection and the command line switches.
  BuildDemoImages;
  OnDeviceRestored := FormDeviceRestored;
  BuildTwoToneMenuItems;
  BuildPersonPictures;
  FillDemoTable;
  NavView.SelectedItem := NavView.MenuItems[0];
  TabsNav.SelectedItem := TabsNav.MenuItems[0];
  FPage := dpHome;
  UpdateBackButton;
  CenterPages;
  FixDemoTabOrder(Self);
  SelectPage(dpHome);
  LoadSettings;
  ApplyCommandLine;
  // -light and -dark may have changed the theme loaded from the file.
  UpdateAppearanceControls;
  HeightSpin.Value := TitleBar.Height;
  PlaceSearchBox;
  // Before it the start page and the theme are not final.
  FHomePicture := TDemoHomePicture.Create;
  FormThemeChanged(Self);
end;

procedure TMainForm.FormThemeChanged(Sender: TObject);
const
  ThemeNames: array[TCWSFMXTheme] of string = ('System', 'Light', 'Dark');
var
  I: Integer;
  C: TComponent;
begin
  // Called by ApplyTheme also while the form is being created.
  if StatusLabel = nil then
    Exit;
  // The form palette holds every WinUI 3 color token of the current theme.
  for I := 0 to ComponentCount - 1 do begin
    C := Components[I];
    if C is TLabel then
      case C.Tag of
        TagPrimaryText: TLabel(C).TextSettings.FontColor := Palette.TextFillPrimary;
        TagSecondaryText: TLabel(C).TextSettings.FontColor := Palette.TextFillSecondary;
      end
    else if (C is TRectangle) and (C.Tag = TagCard) then begin
      TRectangle(C).Fill.Color := Palette.CardBackgroundFillDefault;
      TRectangle(C).Stroke.Color := Palette.CardStrokeDefault;
    end
    else if (C is TRectangle) and (C.Tag = TagSample) then begin
      TRectangle(C).Fill.Color := Palette.SolidBackgroundFillBase;
      TRectangle(C).Stroke.Color := Palette.CardStrokeDefault;
    end;
  end;
  DisableButtonCheck.TextSettings.FontColor := Palette.TextFillPrimary;
  DisableDropDownCheck.TextSettings.FontColor := Palette.TextFillPrimary;
  DialogCheck.TextSettings.FontColor := Palette.TextFillPrimary;
  StatusLabel.TextSettings.FontColor := Palette.TextFillPrimary;
  StatusLabel.Text :=
      Format(
          'Theme: %s (dark = %s), custom chrome: %s',
          [ThemeNames[Theme], BoolToStr(IsDarkTheme, True), BoolToStr(IsCustomChromeActive, True)]
      );
  UpdateHome;
end;

{ Demo shell: ShellNav (TCWSFMXNavigationView) with one menu item per page,
  Tag = TDemoPage, and the Pages tab control in its content area. }

procedure TMainForm.SelectPage(const APage: TDemoPage);
var
  I: Integer;
begin
  for I := 0 to ShellNav.MenuItems.Count - 1 do
    if ShellNav.MenuItems[I].Tag = Ord(APage) then begin
      ShellNav.SelectedItem := ShellNav.MenuItems[I];
      Exit;
    end;
end;

function TMainForm.FindPageTab(const APage: TDemoPage): TTabItem;
var
  I: Integer;
begin
  for I := 0 to Pages.TabCount - 1 do
    if Pages.Tabs[I].Tag = Ord(APage) then
      Exit(Pages.Tabs[I]);
  Result := nil;
end;

procedure TMainForm.ShellNavSelectionChanged(Sender: TObject; AItem: TCWSFMXNavItem);
var
  Page: TDemoPage;
begin
  if AItem = nil then
    Exit;

  // The Settings item of the pane shows the SettingsCard page.
  if AItem.IsSettings then
    Page := dpSettings
  else
    Page := TDemoPage(AItem.Tag);
  if Page <> FPage then begin
    FHistory := FHistory + [FPage];
    UpdateBackButton;
  end;
  FPage := Page;
  // The tab of a page has the same Tag as its menu item, so the order of the
  // tabs in the form does not matter.
  Pages.ActiveTab := FindPageTab(Page);
  UpdateHome;
end;

procedure TMainForm.GoBack;
var
  Count: Integer;
begin
  Count := Length(FHistory);
  if Count = 0 then
    Exit;
  SelectPage(FHistory[Count - 1]);
  // Also drops the page just left, which the selection has added.
  SetLength(FHistory, Count - 1);
  UpdateBackButton;
end;

procedure TMainForm.UpdateBackButton;
var
  I: Integer;
begin
  for I := 0 to TitleBar.Buttons.Count - 1 do
    if TitleBar.Buttons[I].Name = 'Back' then
      TitleBar.Buttons[I].Enabled := Length(FHistory) > 0;
end;

procedure TMainForm.PlaceSearchBox;
begin
  // Any FMX control can live on the title bar - it stays interactive,
  // the empty area around it still drags the window. The title bar is a
  // sub-object of the form, so the edit is moved there at runtime.
  SearchEdit.Parent := TitleBar;
  SearchEdit.Align := TAlignLayout.None;
  SearchEdit.Anchors := [];
  SearchEdit.Width := 360;
  SearchEdit.Height := Min(35, TitleBar.Height - 10);
  SearchEdit.Position.Point :=
      TPointF.Create((TitleBar.Width - SearchEdit.Width) / 2, (TitleBar.Height - SearchEdit.Height) / 2);
  SearchEdit.Anchors := [TAnchorKind.akTop];
end;

procedure TMainForm.TitleBarButtonClick(Sender: TObject; AItem: TCWSFMXTitleBarButtonItem);
begin
  if AItem.Name = 'Back' then
    GoBack
  else if AItem.Name = 'Menu' then
    ShellNav.PaneOpen := not ShellNav.PaneOpen;
  StatusLabel.Text := Format('Title bar button clicked: %s', [AItem.Name]);
end;

procedure TMainForm.SystemMenuItemClick(Sender: TObject; AItem: TCWSFMXSystemMenuItem);
begin
  StatusLabel.Text := Format('System menu item clicked: %s', [AItem.Name]);
end;

{ Home page: Demo.HomePage has the picture and the look of the tiles and cards }

type
  { Sections of the Home page; the layouts HomeSection... have the ordinal as Tag. }
  THomeSection = (hsRecent, hsBasicInput, hsCollections, hsDateTime, hsDialogs, hsMenus, hsNavigation, hsStatus, hsText,
      hsLayout, hsWindow);

  THomeEntry = record
    Section: THomeSection;
    Description: string;
  end;

  THomeTile = record
    Title: string;
    Description: string;
    Glyph: string;
    { A web page, or a demo page when it is empty. }
    Url: string;
    Page: TDemoPage;
  end;

const
  { One entry per page: a page added to TDemoPage does not compile without one.
    The title and the icon of the card are those of its menu item. }
  HomeEntries: array[dpWindow..High(TDemoPage)] of THomeEntry = (
    (Section: hsWindow; Description: 'Theme, backdrop, corners, title bar height, caption buttons and system menu.'),
    (Section: hsLayout; Description: 'A container that scrolls its content, with the WinUI scroll bars.'),
    (Section: hsNavigation; Description: 'The menu pane of an app in the left, compact, minimal and top mode.'),
    (Section: hsNavigation; Description: 'A navigation view that switches the pages of a TTabControl.'),
    (Section: hsDialogs; Description: 'A dialog over the window, from properties or from a form of your own.'),
    (Section: hsBasicInput; Description: 'A control that responds to a click: standard, accent and subtle.'),
    (Section: hsBasicInput; Description: 'A button that shows a menu of choices when it is clicked.'),
    (Section: hsBasicInput; Description: 'A control to select or clear an option, with a third state.'),
    (Section: hsBasicInput; Description: 'A switch that can be turned on and off, by click or by drag.'),
    (Section: hsText; Description: 'A single-line text field with a header, a placeholder and a clear button.'),
    (Section: hsText; Description: 'A text field that hides what is typed and can reveal it.'),
    (Section: hsBasicInput; Description: 'A drop-down list of items to choose from, optionally editable.'),
    (Section: hsDateTime; Description: 'A month calendar with a year and a decade view to pick a date.'),
    (Section: hsDateTime; Description: 'A box that drops down a calendar to pick a date.'),
    (Section: hsMenus; Description: 'A context menu with icons, shortcuts, sub menus and check marks.'),
    (Section: hsText; Description: 'A multi-line text field with wrapping and the WinUI scroll bars.'),
    (Section: hsCollections; Description: 'A table with sorting, frozen columns, cell styles and a virtual mode for millions of rows.'),
    (Section: hsCollections; Description: 'The table bound to a data set, here 1,000 records of a memory table.'),
    (Section: hsCollections; Description: 'Avatars, ratings, progress, pictures, look-ups and buttons in cells, with editing.'),
    (Section: hsBasicInput; Description: 'A thumb on a track to pick a value from a range, with steps and tick marks.'),
    (Section: hsLayout; Description: 'Cards and expanders for a settings page, as in the Windows Settings app.'),
    (Section: hsBasicInput; Description: 'One choice out of a few that are all visible.'),
    (Section: hsStatus; Description: 'Shows how far a task has come, or that it is still running.'),
    (Section: hsBasicInput; Description: 'A button with an on and off state, and a button that looks like a link.'),
    (Section: hsBasicInput; Description: 'A button in two parts: one acts, the other one opens a flyout.'),
    (Section: hsStatus; Description: 'An inline message with a severity, an action and a close button.'),
    (Section: hsBasicInput; Description: 'Rates something with a number of stars.'),
    (Section: hsText; Description: 'A field for numbers with a range, spin buttons and expressions.'),
    (Section: hsBasicInput; Description: 'A button that clicks again and again while it is held down.'),
    (Section: hsText; Description: 'A text field that suggests matches while you type.'),
    (Section: hsDialogs; Description: 'A hint in a small popup when the pointer rests on a control.'),
    (Section: hsStatus; Description: 'Progress on a ring or a half ring, in segments, with the value in the middle.'),
    (Section: hsStatus; Description: 'A small colored label with icons, for a trend, a state or a tag.'),
    (Section: hsLayout; Description: 'A card for other controls, with smooth corners and a shadow.'),
    (Section: hsText; Description: 'Read-only text in the styles of the WinUI type ramp, with wrapping and trimming.'),
    (Section: hsNavigation; Description: 'Navigates between page forms, with a history and page transitions.'),
    (Section: hsDateTime; Description: 'Picks a time from columns, with a 12 or a 24 hour clock.'),
    (Section: hsDateTime; Description: 'Picks a date from a day, a month and a year column.'),
    (Section: hsCollections; Description: 'A list with item templates, selection modes and a virtual mode for large data.'),
    (Section: hsNavigation; Description: 'The icon rail of Microsoft Store, as a pane style and as a button.'),
    (Section: hsStatus; Description: 'A dot, a number or an icon that points to something new.'),
    (Section: hsMenus; Description: 'The classic menu row of a window: File, Edit, Help.'),
    (Section: hsMenus; Description: 'A toolbar that moves the commands that do not fit into a menu.'),
    (Section: hsBasicInput; Description: 'Picks a color from a spectrum, with sliders and text fields.'),
    (Section: hsStatus; Description: 'The avatar of a person: a photo, the initials or a group, with a badge.'),
    (Section: hsLayout; Description: 'A header that opens and closes the content under it.'),
    (Section: hsStatus; Description: 'Progress split into colored sections: a bar, bars, lines, a pie or a ring, with a legend.')
  );

  HomeRecentPages: array[0..5] of TDemoPage = (
      dpTableView,
      dpListView,
      dpExpander,
      dpPersonPicture,
      dpColorPicker,
      dpCommandBar
  );

  HomeTileList: array[0..5] of THomeTile = (
    (Title: 'CWStudio on GitHub'; Description: 'The source code and the documentation of this library.'; Glyph: #$E943;
      Url: 'https://github.com/czeslaw-wludarczyk/CWStudio-FMX-Components-Library'),
    (Title: 'WinUI 3'; Description: 'Microsoft Learn: the framework whose controls this library follows.'; Glyph: #$E82D;
      Url: 'https://learn.microsoft.com/windows/apps/winui/winui3/'),
    (Title: 'Design'; Description: 'Guidelines of Microsoft for apps in the Windows 11 design.'; Glyph: #$E790;
      Url: 'https://learn.microsoft.com/windows/apps/design/'),
    (Title: 'WinUI 3 Gallery'; Description: 'Get the original samples from Microsoft Store and compare.'; Glyph: #$E719;
      Url: 'https://apps.microsoft.com/detail/9p3jfpwwdzrc'),
    (Title: 'Window and theme'; Description: 'Switch between light and dark, try Mica and the title bar.'; Glyph: #$E793;
      Page: dpWindow),
    (Title: 'Tables'; Description: 'Sort, resize and style a table, or give it virtual rows.'; Glyph: #$F0E2; Page: dpTableView)
  );

{ Called when Home is shown, its theme changes or the graphics device was lost.
  The cards and the picture are made when they are needed first, so a start on
  another page does not wait for them. }

procedure TMainForm.UpdateHome(const AReload: Boolean);
begin
  if (FPage <> dpHome) or (FHomePicture = nil) then
    Exit;
  if HomeTilesContent.ControlsCount = 0 then begin
    HomeVersionText.Text := 'WinUI 3 controls for Delphi FireMonkey, version ' + CWSFMXVersion;
    HomeTitleText.Text := CWSFMXProductName;
    BuildHomeCards;
  end;
  FHomePicture.Load(IsDarkTheme, AReload);
  // One call is enough: the tiles share the blurred picture.
  (HomeTilesContent.Controls[0] as TDemoHomeTilePanel).InvalidateBackdrop;
  for var B in [HomeTilesLeft, HomeTilesRight] do begin
    // FlipViewNextPreviousButtonBackground: acrylic in every state.
    B.FillColor := Palette.AcrylicBackgroundFillDefaultFallback;
    B.HoverFillColor := B.FillColor;
    B.PressedFillColor := B.FillColor;
  end;
  HomeHero.Repaint;
end;

procedure TMainForm.BuildHomeCards;

  function FindMenuItem(const APage: TDemoPage): TCWSFMXNavItem;
  var
    I: Integer;
  begin
    for I := 0 to ShellNav.MenuItems.Count - 1 do
      if ShellNav.MenuItems[I].Tag = Ord(APage) then
        Exit(ShellNav.MenuItems[I]);
    Result := nil;
  end;

  procedure AddCard(const ASection: TFmxObject; const APage: TDemoPage);
  var
    Item: TCWSFMXNavItem;
    Card: TDemoHomeCard;
  begin
    Item := FindMenuItem(APage);
    if Item = nil then
      Exit;
    Card := TDemoHomeCard.CreateCard(Self, HomeEntries[APage].Description);
    Card.Text := Item.Text;
    Card.Icon.Assign(Item.Icon);
    Card.Tag := Ord(APage);
    Card.OnClick := HomeCardClick;
    Card.Parent := ASection;
  end;

var
  I: Integer;
  Section: TControl;
  Page: TDemoPage;
  Titles: TStringList;
  Tile: TDemoHomeCard;
  Panel: TDemoHomeTilePanel;
begin
  for I := 0 to High(HomeTileList) do begin
    Tile :=
        TDemoHomeCard.CreateTile(
            Self,
            HomeTileList[I].Description,
            HomeTileList[I].Url <> ''
        );
    Tile.Text := HomeTileList[I].Title;
    Tile.Icon.Glyph := HomeTileList[I].Glyph;
    Tile.Tag := Ord(HomeTileList[I].Page);
    Tile.TagString := HomeTileList[I].Url;
    Tile.OnClick := HomeCardClick;
    Tile.OnEnter := HomeTileEnter;
    Panel := TDemoHomeTilePanel.CreatePanel(Self, HomeHeroPicture, Tile);
    Panel.Position.Point := TPointF.Create(HomeMargin + I * (HomeTileWidth + HomeSpacing), HomeTileTop);
    Panel.Parent := HomeTilesContent;
  end;
  HomeTilesContent.Width := 2 * HomeMargin + Length(HomeTileList) * (HomeTileWidth + HomeSpacing) - HomeSpacing;
  ScrollHomeTiles(0, False);

  Titles := TStringList.Create;
  try
    for I := 0 to HomeContent.ControlsCount - 1 do begin
      Section := HomeContent.Controls[I];
      if Section = HomeHero then
        Continue;
      if THomeSection(Section.Tag) = hsRecent then begin
        for Page in HomeRecentPages do
          AddCard(Section, Page);
        Continue;
      end;
      // The pages of a section by name, as in Gallery.
      Titles.Clear;
      for Page := Low(HomeEntries) to High(HomeEntries) do
        if (Ord(HomeEntries[Page].Section) = Section.Tag) and (FindMenuItem(Page) <> nil) then
          Titles.AddObject(FindMenuItem(Page).Text, TObject(NativeInt(Page)));
      Titles.Sort;
      for var T := 0 to Titles.Count - 1 do
        AddCard(Section, TDemoPage(NativeInt(Titles.Objects[T])));
    end;
  finally
    Titles.Free;
  end;
  HomeContentResize(HomeContent);
end;

{ The cards have a fixed size, the columns follow the width (the wrap grid of
  the Gallery GridView). }

procedure TMainForm.HomeContentResize(Sender: TObject);
var
  I, J, Columns, Count: Integer;
  Section: TControl;
  Y, CardWidth: Single;
begin
  if FHomeLayout or (HomeTilesContent = nil) or (HomeTilesContent.ControlsCount = 0) then
    Exit;
  FHomeLayout := True; // the height set below comes back here
  try
    Columns :=
        Max(1, Trunc((HomeContent.Width - 2 * HomeMargin + HomeSpacing) / (HomeCardWidth + HomeSpacing)));
    // Cards have a fixed width. Only a page narrower than one card shrinks them.
    CardWidth := EnsureRange(HomeContent.Width - 2 * HomeMargin, HomeCardWidth / 2, HomeCardWidth);
    Y := HomeSectionTop;
    for I := 0 to HomeContent.ControlsCount - 1 do begin
      Section := HomeContent.Controls[I];
      if Section = HomeHero then
        Continue;
      Count := 0;
      for J := 0 to Section.ControlsCount - 1 do
        if Section.Controls[J] is TDemoHomeCard then begin
          Section.Controls[J].SetBounds(
              (Count mod Columns) * (CardWidth + HomeSpacing),
              HomeSectionCardsTop + (Count div Columns) * (HomeCardHeight + HomeSpacing),
              CardWidth,
              HomeCardHeight
          );
          Inc(Count);
        end;
      Section.SetBounds(
          HomeMargin,
          Y,
          Columns * (CardWidth + HomeSpacing) - HomeSpacing,
          HomeSectionCardsTop + Ceil(Count / Columns) * (HomeCardHeight + HomeSpacing) - HomeSpacing
      );
      Y := Y + Section.Height + HomeSectionSpacing;
    end;
    HomeContent.Height := Y;
  finally
    FHomeLayout := False;
  end;
end;

procedure TMainForm.HomeHeroPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
begin
  if FHomePicture <> nil then
    FHomePicture.Paint(Canvas, HomeHero.Width, HomeHero.AbsoluteOpacity);
end;

procedure TMainForm.HomeCardClick(Sender: TObject);
var
  Card: TDemoHomeCard;
begin
  Card := Sender as TDemoHomeCard;
  if Card.TagString <> '' then
    OpenWebPage(Card.TagString)
  else
    SelectPage(TDemoPage(Card.Tag));
end;

{ Tile row. Not a TCWSFMXScrollBox: the wheel has to scroll the page over the
  tiles too, and the content of a TCWSFMXScrollBox stays behind when a scroll box
  around it scrolls. }

procedure TMainForm.ScrollHomeTiles(const APosition: Single; const AAnimate: Boolean);
var
  Range: Single;
begin
  Range := Max(0, HomeTilesContent.Width - HomeTiles.Width);
  FHomeTilesPos := EnsureRange(APosition, 0, Range);
  // An arrow is there only when there is something to scroll to.
  HomeTilesLeft.Visible := FHomeTilesPos > 1;
  HomeTilesRight.Visible := FHomeTilesPos < Range - 1;
  TAnimator.StopPropertyAnimation(HomeTilesContent, 'Position.X');
  if AAnimate then
    TAnimator.AnimateFloat(
        HomeTilesContent,
        'Position.X',
        -FHomeTilesPos,
        0.25,
        TAnimationType.Out,
        TInterpolationType.Cubic
    )
  else
    HomeTilesContent.Position.X := -FHomeTilesPos;
end;

procedure TMainForm.HomeTilesResize(Sender: TObject);
begin
  if (HomeTilesContent <> nil) and (HomeTilesLeft <> nil) and (HomeTilesRight <> nil) then
    ScrollHomeTiles(FHomeTilesPos, False);
end;

procedure TMainForm.HomeTileEnter(Sender: TObject);
var
  Tile: TControl;
begin
  // Keyboard focus brings a tile into view. A pressed tile stays where it is,
  // or the button would be released over another one.
  if MouseLeftButtonDown then
    Exit;
  Tile := (Sender as TControl).ParentControl; // the acrylic panel under it
  if Tile.Position.X - HomeMargin < FHomeTilesPos then
    ScrollHomeTiles(Tile.Position.X - HomeMargin, True)
  else if Tile.Position.X + Tile.Width + HomeMargin > FHomeTilesPos + HomeTiles.Width then
    ScrollHomeTiles(Tile.Position.X + Tile.Width + HomeMargin - HomeTiles.Width, True);
end;

{ The button leaves no room for its icon at a width of 16 (the padding of the
  WinUI button alone is 22), so it is painted here. }

procedure TMainForm.HomeTilesArrowPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
var
  Arrow: TCWSFMXButton;
  Color: TAlphaColor;
begin
  Arrow := Sender as TCWSFMXButton;
  if Arrow.VisualState = cbstNormal then
    Color := Palette.TextFillPrimary
  else
    Color := Palette.TextFillSecondary;
  Arrow.Icon.Paint(Canvas, Arrow.LocalRect, Color, Arrow.AbsoluteOpacity, Arrow.IconSize);
end;

procedure TMainForm.HomeTilesScrollClick(Sender: TObject);
var
  Arrow, Other: TCWSFMXButton;
  Keyboard: Boolean;
begin
  Arrow := Sender as TCWSFMXButton;
  Keyboard := Arrow.FocusVisual;
  // One view at a time, as Gallery.
  if Sender = HomeTilesRight then begin
    Other := HomeTilesLeft;
    ScrollHomeTiles(FHomeTilesPos + HomeTiles.Width, True);
  end
  else begin
    Other := HomeTilesRight;
    ScrollHomeTiles(FHomeTilesPos - HomeTiles.Width, True);
  end;
  // An arrow disappears at its end: the keyboard focus goes to the other one.
  if Keyboard and not Arrow.Visible then
    Other.SetFocus;
end;

{ FMX offers Enter to every control of the form before the focused one, and the
  inner edits of TCWSFMXNumberBox and TCWSFMXAutoSuggestBox take it without
  having the focus, also on hidden pages. On Home it belongs to the focused card. }

function TMainForm.DispatchDialogKey(const AKey: Word; const AKeyChar: WideChar; const AShift: TShiftState): Boolean;
begin
  if (AKey = vkReturn) and (FPage = dpHome) and (Focused <> nil) and (Focused.GetObject is TCWSFMXButton) then
    Exit(False);
  Result := inherited;
end;

{ Window & title bar page }

procedure TMainForm.LightButtonClick(Sender: TObject);
begin
  Theme := wtLight;
  UpdateAppearanceControls;
  SaveSettings;
end;

procedure TMainForm.DarkButtonClick(Sender: TObject);
begin
  Theme := wtDark;
  UpdateAppearanceControls;
  SaveSettings;
end;

procedure TMainForm.SystemButtonClick(Sender: TObject);
begin
  Theme := wtSystem;
  UpdateAppearanceControls;
  SaveSettings;
end;

procedure TMainForm.ApplyAccentIndex(const AIndex: Integer);
begin
  // Item 0 is System (the Windows accent), the others are the presets.
  if AIndex <= 0 then
    CWSFMXSetAppAccentColor(TAlphaColorRec.Null)
  else
    CWSFMXSetAppAccentColor(AccentPresetColors[AIndex - 1]);
  UpdateAppearanceControls;
  SaveSettings;
end;

procedure TMainForm.AppAccentComboBoxChange(Sender: TObject);
begin
  if not FUpdatingAppearance then
    ApplyAccentIndex(AppAccentComboBox.ItemIndex);
end;

procedure TMainForm.SettingsAccentComboBoxChange(Sender: TObject);
begin
  if not FUpdatingAppearance then
    ApplyAccentIndex(SettingsAccentComboBox.ItemIndex);
end;

procedure TMainForm.ThemeComboBoxChange(Sender: TObject);
begin
  if FUpdatingAppearance then
    Exit;
  // Items: Light, Dark, Use system setting.
  case ThemeComboBox.ItemIndex of
    0: Theme := wtLight;
    1: Theme := wtDark;
  else
    Theme := wtSystem;
  end;
  UpdateAppearanceControls;
  SaveSettings;
end;

procedure TMainForm.UpdateAppearanceControls;
var
  AccentIndex, I: Integer;
begin
  // One place that shows the current theme and accent in every control that
  // offers them (Window page and Settings page).
  FUpdatingAppearance := True;
  try
    case Theme of
      wtLight: ThemeComboBox.ItemIndex := 0;
      wtDark: ThemeComboBox.ItemIndex := 1;
    else
      ThemeComboBox.ItemIndex := 2;
    end;
    AccentIndex := -1;
    if CWSFMXAppAccentColor = TAlphaColorRec.Null then
      AccentIndex := 0
    else
      for I := 0 to High(AccentPresetColors) do
        if AccentPresetColors[I] = CWSFMXAppAccentColor then
          AccentIndex := I + 1;
    AppAccentComboBox.ItemIndex := AccentIndex;
    SettingsAccentComboBox.ItemIndex := AccentIndex;
  finally
    FUpdatingAppearance := False;
  end;
end;

procedure TMainForm.LoadSettings;
var
  SavedTheme: TCWSFMXTheme;
  SavedAccent: TAlphaColor;
begin
  // Before ApplyCommandLine: -light and -dark win over the file.
  LoadDemoSettings(SavedTheme, SavedAccent);
  Theme := SavedTheme;
  // The .dpr has already set the accent; this keeps the combo box in sync.
  CWSFMXSetAppAccentColor(SavedAccent);
  UpdateAppearanceControls;
  FSettingsLoaded := True;
end;

procedure TMainForm.SaveSettings;
begin
  // Not while the file is being applied (the combo box fires OnChange).
  if FSettingsLoaded then
    SaveDemoSettings(Theme, CWSFMXAppAccentColor);
end;

procedure TMainForm.HeightSpinChange(Sender: TObject);
begin
  // An emptied NumberBox gives NaN, which would break the layout of the whole
  // form: the box gets the current height back instead.
  if IsNan(HeightSpin.Value) then
  begin
    HeightSpin.Value := TitleBar.Height;
    Exit;
  end;
  // Any height - caption buttons, icon and title follow it.
  TitleBar.Height := HeightSpin.Value;
  PlaceSearchBox;
end;

procedure TMainForm.CenterCheckChange(Sender: TObject);
begin
  if CenterCheck.Checked then
    TitleBar.TitleAlignment := ttaCenter
  else
    TitleBar.TitleAlignment := ttaLeft;
  SearchEdit.Visible := not CenterCheck.Checked;
end;

procedure TMainForm.ShowIconCheckChange(Sender: TObject);
begin
  TitleBar.ShowIcon := ShowIconCheck.Checked;
end;

procedure TMainForm.ShowMinCheckChange(Sender: TObject);
begin
  TitleBar.ShowMinimizeButton := ShowMinCheck.Checked;
end;

procedure TMainForm.ShowMaxCheckChange(Sender: TObject);
begin
  TitleBar.ShowMaximizeButton := ShowMaxCheck.Checked;
end;

procedure TMainForm.CustomColorsCheckChange(Sender: TObject);
begin
  if CustomColorsCheck.Checked then begin
    TitleBar.Colors.Background := TAlphaColor($FF1F3A5F);
    TitleBar.Colors.InactiveBackground := TAlphaColor($FF2B4A73);
    TitleBar.Colors.Title := TAlphaColors.White;
    TitleBar.Colors.InactiveTitle := TAlphaColor($99FFFFFF);
    TitleBar.ButtonColors.NormalBackground := TAlphaColors.Null;
    TitleBar.ButtonColors.NormalForeground := TAlphaColors.White;
    TitleBar.ButtonColors.HoverBackground := TAlphaColor($33FFFFFF);
    TitleBar.ButtonColors.HoverForeground := TAlphaColors.White;
    TitleBar.ButtonColors.PressedBackground := TAlphaColor($55FFFFFF);
    TitleBar.ButtonColors.PressedForeground := TAlphaColor($CCFFFFFF);
    TitleBar.ButtonColors.DisabledForeground := TAlphaColor($55FFFFFF);
    TitleBar.ButtonColors.InactiveForeground := TAlphaColor($99FFFFFF);
  end
  else begin
    TitleBar.Colors.UseThemeColors := True;
    TitleBar.ButtonColors.UseThemeColors := True;
  end;
end;

procedure TMainForm.AccentSettingsCheckChange(Sender: TObject);
var
  Item: TCWSFMXTitleBarButtonItem;
begin
  // Per-button colors: the "Settings" button gets its own accent palette.
  Item := TitleBar.Buttons.FindByName('Settings');
  if Item = nil then
    Exit;
  if AccentSettingsCheck.Checked then begin
    Item.Colors.NormalForeground := TAlphaColor($FF0067C0);
    Item.Colors.HoverBackground := TAlphaColor($FF0067C0);
    Item.Colors.HoverForeground := TAlphaColors.White;
    Item.Colors.PressedBackground := TAlphaColor($FF005A9E);
    Item.Colors.PressedForeground := TAlphaColor($CCFFFFFF);
  end
  else
    Item.ParentColors := True;
end;

procedure TMainForm.MicaCheckChange(Sender: TObject);
begin
  if not MicaCheck.Checked then
    Backdrop := wbdNone
  else if Backdrop = wbdNone then
    Backdrop := wbdMica;
end;

procedure TMainForm.AddButtonClick(Sender: TObject);
var
  Item: TCWSFMXTitleBarButtonItem;
begin
  Inc(FAddedCount);
  Item := TitleBar.Buttons.Add;
  Item.Name := 'Star' + FAddedCount.ToString;
  Item.Glyph := GlyphStar;
  Item.Hint := Item.Name;
end;

procedure TMainForm.RemoveButtonClick(Sender: TObject);
var
  I: Integer;
begin
  for I := TitleBar.Buttons.Count - 1 downto 0 do
    if TitleBar.Buttons[I].Name.StartsWith('Star') then begin
      TitleBar.Buttons.Delete(I);
      Exit;
    end;
end;

procedure TMainForm.ToggleEnabledButtonClick(Sender: TObject);
var
  Item: TCWSFMXTitleBarButtonItem;
begin
  Item := TitleBar.Buttons.FindByName('Help');
  if Item <> nil then
    Item.Enabled := not Item.Enabled;
end;

procedure TMainForm.BigMenuCheckChange(Sender: TObject);
begin
  if BigMenuCheck.Checked then begin
    SystemMenu.FontSize := 14;
    SystemMenu.GlyphSize := 10;
    SystemMenu.ItemHeight := 30;
  end
  else begin
    SystemMenu.FontSize := WinUIMenuDefaultFontSize;
    SystemMenu.GlyphSize := WinUIMenuDefaultGlyphSize;
    SystemMenu.ItemHeight := WinUIMenuDefaultItemHeight;
  end;
  StatusLabel.Text := 'Open the system menu: Alt+Space or right click on the title bar.';
end;

{ ScrollBox page }

procedure TMainForm.SmoothCheckChange(Sender: TObject);
begin
  SampleScrollBox.SmoothScrolling := SmoothCheck.IsChecked;
end;

procedure TMainForm.EnabledCheckChange(Sender: TObject);
begin
  SampleScrollBox.Enabled := EnabledCheck.IsChecked;
end;

procedure TMainForm.RoundCheckChange(Sender: TObject);
begin
  // WinUI card: CornerRadius 8 (OverlayCornerRadius), 1 px CardStrokeDefault.
  if RoundCheck.IsChecked then begin
    SampleScrollBox.Surface := wsfCard;
    SampleScrollBox.CornerRadius.SetAll(8);
    SampleScrollBox.BorderThickness.SetAll(1);
  end
  else begin
    SampleScrollBox.Surface := wsfNone;
    SampleScrollBox.CornerRadius.SetAll(0);
    SampleScrollBox.BorderThickness.SetAll(0);
  end;
end;

procedure TMainForm.DirectionRadioChange(Sender: TObject);
var
  Radio: TRadioButton;
begin
  Radio := Sender as TRadioButton;
  if Radio.IsChecked then begin
    SampleScrollBox.ScrollDirections := TCustomScrollBox.TScrollDirections(Radio.Tag);
    SampleScrollBox.ShowIndicators;
  end;
end;

{ NavigationView page }

procedure TMainForm.NavModeRadioChange(Sender: TObject);
begin
  if TRadioButton(Sender).IsChecked then
    NavView.PaneDisplayMode := TCWSFMXNavPaneDisplayMode(TRadioButton(Sender).Tag);
end;

procedure TMainForm.NavOptionChange(Sender: TObject);
var
  On: Boolean;
begin
  On := TCheckBox(Sender).IsChecked;
  case TCheckBox(Sender).Tag of
    0: NavView.ShowBackButton := On;
    1: NavView.ShowPaneToggleButton := On;
    2: NavView.ShowSearchBox := On;
    3: NavView.ShowSettings := On;
    4:
      if On then
        NavView.Header := 'Home'
      else
        NavView.Header := '';
    5: NavView.ShowContentBackground := On;
  end;
end;

procedure TMainForm.NavViewSelectionChanged(Sender: TObject; AItem: TCWSFMXNavItem);
begin
  if AItem = nil then
    NavInfo.Text := 'Selected: (none)'
  else begin
    NavInfo.Text := 'Selected: ' + AItem.Text;
    if NavView.Header <> '' then
      NavView.Header := AItem.Text;
  end;
end;

procedure TMainForm.NavViewEvent(Sender: TObject);
const
  ModeNames: array[TCWSFMXNavDisplayMode] of string = ('Minimal', 'Compact', 'Expanded', 'Top');
begin
  if NavLog <> nil then
    NavLog.Text :=
        Format('DisplayMode: %s, pane open: %s', [ModeNames[NavView.DisplayMode], BoolToStr(NavView.PaneOpen, True)]);
end;

{ NavigationView + TabControl page: the usual way to build an app with the
  NavigationView. One TTabItem per page, tab headers hidden; each menu item
  keeps the index of its tab in Tag and OnSelectionChanged switches the tab. }

procedure TMainForm.TabsNavSelectionChanged(Sender: TObject; AItem: TCWSFMXNavItem);
begin
  if AItem = nil then
    Exit;
  if AItem.IsSettings then
    Tabs.ActiveTab := TabSettings
  else
    Tabs.TabIndex := AItem.Tag;
  TabsNav.Header := AItem.Text;
end;

procedure TMainForm.TabsApplyStyleLookup(Sender: TObject);
var
  I, J: Integer;
  Root: TFmxObject;
  TabControl: TTabControl;
begin
  // The FMX style paints an opaque tab page; the NavigationView draws the
  // WinUI content background. tabcontrolstyle = TLayout { TBrushObject,
  // TStyleObject (the page bitmap) }: hide the bitmap, keep the tab pages.
  TabControl := Sender as TTabControl;
  for I := 0 to TabControl.ChildrenCount - 1 do begin
    Root := TabControl.Children[I];
    if Root is TContent then // TTabControlContent: the tab pages
      Continue;
    for J := 0 to Root.ChildrenCount - 1 do
      if Root.Children[J].ClassNameIs('TStyleObject') then
        TControl(Root.Children[J]).Visible := False;
  end;
end;

{ ContentDialog page (WinUI Gallery: "A basic content dialog with content").
  SaveWorkDialog.ContentControl = DialogContent, a hidden layout with a check
  box: the dialog moves it into its card while it is open. }

procedure TMainForm.ShowDialogClick(Sender: TObject);
begin
  DialogLogLabel.Text := 'Events:';
  if DialogModalCheck.IsChecked then
    ShowDialogResult(SaveWorkDialog.ShowModal)
  else
    SaveWorkDialog.ShowAsync(ShowDialogResult);
end;

{ A dialog designed as a form of its own (Demo.SignInDialog, a
  TCWSFMXDialogForm). ShowModal checked: Execute waits for the result;
  otherwise ExecuteAsync with FreeOnClose. }
procedure TMainForm.ShowDialogFormClick(Sender: TObject);
var
  Dlg: TSignInDialog;
  ShowResult: TCWSFMXContentDialogResultProc;
  Value: string;
begin
  Dlg := TSignInDialog.Create(Self);
  ShowResult :=
    procedure(const AResult: TCWSFMXContentDialogResult)
    begin
      if AResult = cdrPrimary then
        DialogResultLabel.Text := Format('Signed in as %s (remember: %s)',
          [Dlg.UserBox.Text, BoolToStr(Dlg.RememberCheck.Checked, True)])
      else
        DialogResultLabel.Text := 'Sign in cancelled';
    end;
  if DialogModalCheck.IsChecked then
  begin
    try
      ShowResult(Dlg.Execute(Self));
    finally
      Dlg.Free;
    end;
  end
  else
  begin
    Dlg.FreeOnClose := True;
    Dlg.ExecuteAsync(Self, ShowResult);
    // -cdformsubmit NAME: types NAME ('-' = empty) and presses Sign in.
    if FindCmdLineSwitch('cdformsubmit', Value) then
      TThread.ForceQueue(nil,
        procedure
        begin
          if Value = '-' then
            Dlg.UserBox.Text := ''
          else
            Dlg.UserBox.Text := Value;
          Dlg.InvokeButton(cdbPrimary);
        end, 800);
  end;
end;

procedure TMainForm.ShowDialogResult(const AResult: TCWSFMXContentDialogResult);
begin
  case AResult of
    cdrPrimary: DialogResultLabel.Text := 'User saved their work';
    cdrSecondary: DialogResultLabel.Text := 'User did not save their work';
  else
    DialogResultLabel.Text := 'User cancelled the dialog';
  end;
  DialogLogLabel.Text := DialogLogLabel.Text + ' Closed';
end;

procedure TMainForm.DialogEvent(Sender: TObject);
begin
  DialogLogLabel.Text := DialogLogLabel.Text + ' Opened';
end;

procedure TMainForm.DialogClosing(Sender: TObject; const AResult: TCWSFMXContentDialogResult; var ACancel: Boolean);
const
  Names: array[TCWSFMXContentDialogResult] of string = ('None', 'Primary', 'Secondary');
begin
  DialogLogLabel.Text := DialogLogLabel.Text + Format(' Closing(%s)', [Names[AResult]]);
end;

procedure TMainForm.DialogOptionChange(Sender: TObject);
var
  On: Boolean;
begin
  On := TCheckBox(Sender).IsChecked;
  case TCheckBox(Sender).Tag of
    0:
      if On then
        SaveWorkDialog.PrimaryButtonText := 'Save'
      else
        SaveWorkDialog.PrimaryButtonText := '';
    1:
      if On then
        SaveWorkDialog.SecondaryButtonText := 'Don''t Save'
      else
        SaveWorkDialog.SecondaryButtonText := '';
    2:
      if On then
        SaveWorkDialog.CloseButtonText := 'Cancel'
      else
        SaveWorkDialog.CloseButtonText := '';
    3: SaveWorkDialog.IsPrimaryButtonEnabled := On;
    4: SaveWorkDialog.FullSizeDesired := On;
    5: SaveWorkDialog.Animations := On;
  end;
end;

procedure TMainForm.DialogDefaultChange(Sender: TObject);
begin
  if TRadioButton(Sender).IsChecked then
    SaveWorkDialog.DefaultButton := TCWSFMXContentDialogButton(TRadioButton(Sender).Tag);
end;

{ Command line }

procedure TMainForm.FocusLogTick(Sender: TObject);
var
  Line: string;
  C: TFmxObject;
  R: TRectF;
begin
  if Focused = nil then
    Line := 'focused=nil'
  else
  begin
    C := Focused.GetObject;
    R := TControl(C).AbsoluteRect;
    Line := Format('focused=%s:%s abs=(%.0f,%.0f,%.0f,%.0f)',
      [C.Name, C.ClassName, R.Left, R.Top, R.Right, R.Bottom]);
    if C is TCWSFMXNavigationView then
      with TCWSFMXNavigationView(C) do
        if FocusedPart = ToggleButton then
          Line := Line + ' part=toggle'
        else if FocusedPart = BackButton then
          Line := Line + ' part=back'
        else if FocusedItem <> nil then
          Line := Line + ' item=' + FocusedItem.Text;
    if C is TCWSFMXNavigationView then
      Line := Line + Format(' paneopen=%s', [BoolToStr(TCWSFMXNavigationView(C).PaneOpen, True)]);
    // The focused control itself too (a scroll box with TabStop).
    while C <> nil do
    begin
      if C is TCustomScrollBox then
      begin
        R := TCustomScrollBox(C).AbsoluteRect;
        Line := Line + Format(' | %s vp=%.0f view=(%.0f..%.0f)', [C.Name,
          TCustomScrollBox(C).ViewportPosition.Y, R.Top, R.Bottom]);
      end;
      C := C.Parent;
    end;
  end;
  Line := Line + Format(' active=%s', [BoolToStr(Active, True)]);
  if Line <> FFocusLogLine then
  begin
    FFocusLogLine := Line;
    TFile.AppendAllText(FFocusLog, FormatDateTime('hh:nn:ss.zzz ', Now) + Line + sLineBreak);
  end;
end;

procedure TMainForm.ApplyCommandLine;
var
  Value: string;
begin
  if FindCmdLineSwitch('focuslog', FFocusLog, True, [clstValueNextParam, clstValueAppended]) then
    with TTimer.Create(Self) do
    begin
      Interval := 50;
      OnTimer := FocusLogTick;
    end;
  if FindCmdLineSwitch('xyfocus') then begin
    SelectPage(dpWindow);
    WindowPage.XYFocusKeyboardNavigation := xyfEnabled;
  end;
  if FindCmdLineSwitch('xyform') then
    XYFocusKeyboardNavigation := xyfEnabled;
  if FindCmdLineSwitch('light') then
    Theme := wtLight
  else if FindCmdLineSwitch('dark') then
    Theme := wtDark;
  if FindCmdLineSwitch('mica') then
    Backdrop := wbdMica
  else if FindCmdLineSwitch('micaalt') then
    Backdrop := wbdMicaAlt
  else if FindCmdLineSwitch('acrylic') then
    Backdrop := wbdAcrylic;
  if FindCmdLineSwitch('tall') then
    TitleBar.HeightMode := thmTall;
  if FindCmdLineSwitch('square') then
    Corners := wcSquare
  else if FindCmdLineSwitch('roundsmall') then
    Corners := wcRoundSmall;
  if FindCmdLineSwitch('noborder') then
    BorderKind := wbkNone
  else if FindCmdLineSwitch('redborder') then
    BorderColor := TAlphaColors.Red;
  if FindCmdLineSwitch('transparent') then
    Transparency := True;
  if FindCmdLineSwitch('bigmenu') then
    BigMenuCheck.Checked := True;
  if FindCmdLineSwitch('home') then
    SelectPage(dpHome);
  if FindCmdLineSwitch('scrollbox') then
    SelectPage(dpScrollBox);
  if FindCmdLineSwitch('navview') then
    SelectPage(dpNavigationView);
  if FindCmdLineSwitch('navtabs') then
    SelectPage(dpNavTabs);
  if FindCmdLineSwitch('navtabitem', Value, True, [clstValueNextParam, clstValueAppended])
      and (TabsNav.FindItem(Value) <> nil) then
    TabsNav.SelectedItem := TabsNav.FindItem(Value);
  ApplyNavViewSwitches;
  ApplyScrollBoxSwitches;
  if FindCmdLineSwitch('contentdialog') then
    SelectPage(dpContentDialog);
  if FindCmdLineSwitch('button') then
    SelectPage(dpButton);
  if FindCmdLineSwitch('btndisabled') then
    DisableButtonCheck.IsChecked := True;
  if FindCmdLineSwitch('btnfocus') then
    StandardButton.SetFocus;
  ApplyButtonStateSwitches;
  if FindCmdLineSwitch('dropdownbutton') or FindCmdLineSwitch('ddb') then
    SelectPage(dpDropDownButton);
  ApplyDropDownSwitches;
  if FindCmdLineSwitch('checkbox') then
    SelectPage(dpCheckBox);
  ApplyCheckBoxSwitches;
  if FindCmdLineSwitch('toggleswitch') then
    SelectPage(dpToggleSwitch);
  ApplyToggleSwitchSwitches;
  if FindCmdLineSwitch('textbox') then
    SelectPage(dpTextBox);
  ApplyTextBoxSwitches;
  if FindCmdLineSwitch('passwordbox') then
    SelectPage(dpPasswordBox);
  ApplyPasswordBoxSwitches;
  if FindCmdLineSwitch('combobox') then
    SelectPage(dpComboBox);
  ApplyComboBoxSwitches;
  if FindCmdLineSwitch('calendarview') then
    SelectPage(dpCalendarView);
  ApplyCalendarViewSwitches;
  if FindCmdLineSwitch('datepicker') then
    SelectPage(dpCalendarDatePicker);
  ApplyDatePickerSwitches;
  if FindCmdLineSwitch('popupmenu') then
    SelectPage(dpPopupMenu);
  ApplyPopupMenuSwitches;
  if FindCmdLineSwitch('memo') then
    SelectPage(dpMemo);
  ApplyMemoSwitches;
  ApplyTableSwitches;
  ApplySliderSwitches;
  ApplySettingsSwitches;
  ApplyRadioSwitches;
  ApplyProgressSwitches;
  ApplyToggleLinkSwitches;
  ApplySplitSwitches;
  ApplyInfoBarSwitches;
  ApplyRatingSwitches;
  ApplyNumberBoxSwitches;
  ApplyRepeatSwitches;
  ApplySuggestSwitches;
  ApplyToolTipSwitches;
  ApplyGaugeSwitches;
  ApplySectionSwitches;
  ApplyTrendSwitches;
  ApplyPanelSwitches;
  ApplyClipSwitches;
  ApplyTextBlockSwitches;
  ApplyFrameSwitches;
  ApplyTimePickerSwitches;
  ApplyDpkSwitches;
  ApplyListViewSwitches;
  ApplyRailSwitches;
  ApplyBarSwitches;
  ApplyPersonPictureSwitches;
  ApplyExpanderSwitches;
  ApplyNavPillSwitches;
  if FindCmdLineSwitch('latememo') then
    TThread.ForceQueue(nil, procedure begin SelectPage(dpMemo); end, 200);
  if FindCmdLineSwitch('latecombobox') then
    TThread.ForceQueue(nil, procedure begin SelectPage(dpComboBox); end, 200);
  if FindCmdLineSwitch('latetextbox') then
    TThread.ForceQueue(nil, procedure begin SelectPage(dpTextBox); end, 200);
  if FindCmdLineSwitch('latepasswordbox') then
    TThread.ForceQueue(nil, procedure begin SelectPage(dpPasswordBox); end, 200);
  if FindCmdLineSwitch('cdfull') then
    DialogFullSizeCheck.IsChecked := True;
  if FindCmdLineSwitch('cdnoanim') then
    DialogAnimationsCheck.IsChecked := False;
  if FindCmdLineSwitch('cdmodal') then
    DialogModalCheck.IsChecked := True;
  if FindCmdLineSwitch('cdopen') then
    TThread.ForceQueue(nil, procedure begin ShowDialogClick(nil); end);
  if FindCmdLineSwitch('cdform') then
    TThread.ForceQueue(nil, procedure begin ShowDialogFormClick(nil); end);
  // The dialog form shown as a window with its design-time look.
  if FindCmdLineSwitch('cdformpreview') then
    TThread.ForceQueue(nil,
      procedure
      var
        Dlg: TSignInDialog;
      begin
        Dlg := TSignInDialog.Create(Self);
        Dlg.PaintPreview := True;
        if FindCmdLineSwitch('light') then
          Dlg.PreviewTheme := wtLight;
        Dlg.Show;
      end);
  MicaCheck.Checked := Backdrop <> wbdNone;
end;

{ Button page }

procedure TMainForm.SampleButtonClick(Sender: TObject);
begin
  ButtonOutputLabel.Text := 'Output: You clicked: ' + TCWSFMXButton(Sender).Text;
end;

type
  // Screenshot tests: pointer over / pressed without moving the real mouse.
  TButtonAccess = class(TCWSFMXButton);

procedure TMainForm.ApplyButtonStateSwitches;
var
  Value: string;
  Buttons: array[0..2] of TCWSFMXButton;
  N: Integer;
begin
  Buttons[0] := StandardButton;
  Buttons[1] := AccentButton;
  Buttons[2] := SubtleButton;
  if FindCmdLineSwitch('btnhover', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToInt(Value, N)
      and (N in [0..2]) then
    TButtonAccess(Buttons[N]).DoMouseEnter;
  if FindCmdLineSwitch('btnpress', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToInt(Value, N)
      and (N in [0..2]) then
  begin
    TButtonAccess(Buttons[N]).DoMouseEnter;
    TButtonAccess(Buttons[N]).MouseDown(TMouseButton.mbLeft, [ssLeft], 5, 5);
  end;
end;

procedure TMainForm.DisableButtonCheckChange(Sender: TObject);
begin
  StandardButton.Enabled := not DisableButtonCheck.IsChecked;
end;

{ The one picture of DemoImages, drawn with a transparent background so the
  button shows what Images / ImageIndex do with the alpha channel. }

procedure TMainForm.BuildDemoImages;
const
  Size = 20;
var
  Bmp: TBitmap;
  Src: TCustomSourceItem;
  Dst: TCustomDestinationItem;
  Layer: TLayer;
  Data: TBitmapData;
  Line: PAlphaColorArray;
  X, Y, Rc, Gc, Bc: Integer;
  D, A, W: Single;
begin
  // BeginUpdate / EndUpdate: the list tells the controls when it is filled.
  DemoImages.BeginUpdate;
  try
    Bmp := TBitmap.Create(Size, Size);
    try
      // Written pixel by pixel (premultiplied BGRA): a blue disc with a white
      // ring, everything outside the disc stays fully transparent.
      if Bmp.Map(TMapAccess.Write, Data) then
        try
          for Y := 0 to Size - 1 do begin
            Line := Data.GetScanline(Y);
            for X := 0 to Size - 1 do begin
              D := Sqrt(Sqr(X + 0.5 - Size / 2) + Sqr(Y + 0.5 - Size / 2));
              // Disc of radius 9.5 px, white ring between 4 and 6 px.
              A := EnsureRange(9.5 - D + 0.5, 0, 1);
              W := EnsureRange(D - 4 + 0.5, 0, 1) * EnsureRange(6 - D + 0.5, 0, 1);
              Rc := Round((0 * (1 - W) + 255 * W) * A);
              Gc := Round(($78 * (1 - W) + 255 * W) * A);
              Bc := Round(($D4 * (1 - W) + 255 * W) * A);
              Line[X] :=
                  (Cardinal(Round(A * 255)) shl 24) or (Cardinal(Rc) shl 16) or (Cardinal(Gc) shl 8) or Cardinal(Bc);
            end;
          end;
        finally
          Bmp.Unmap(Data);
        end;
      if DemoImages.Source.Count > 0 then begin
        // Called again by OnDeviceRestored: only the pixels are missing.
        DemoImages.Source[0].MultiResBitmap[0].Bitmap.Assign(Bmp);
        Exit;
      end;
      Src := DemoImages.Source.Add;
      Src.Name := 'MailBlue';
      Src.MultiResBitmap.SizeKind := TSizeKind.Custom;
      Src.MultiResBitmap.Width := Size;
      Src.MultiResBitmap.Height := Size;
      Src.MultiResBitmap.Add.Bitmap.Assign(Bmp);
    finally
      Bmp.Free;
    end;
    Dst := DemoImages.Destination.Add;
    Layer := Dst.Layers.Add;
    Layer.Name := Src.Name;
    Layer.SourceRect.Rect := TRectF.Create(0, 0, Size, Size);
  finally
    DemoImages.EndUpdate;
  end;
end;

{ The graphics device was lost: FMX forgot the pixels of every bitmap. The
  library restores its own, the application loads its pictures again. }

procedure TMainForm.FormDeviceRestored(Sender: TObject);
begin
  BuildDemoImages;
  BuildPersonPictures;
  UpdateHome(True);
end;

{ DropDownButton page }

procedure TMainForm.DropDownMenuItemClick(Sender: TObject);
begin
  DropDownOutputLabel.Text := 'Output: You clicked: ' + TMenuItem(Sender).Text;
end;

procedure TMainForm.DisableDropDownCheckChange(Sender: TObject);
begin
  EmailDropDown.Enabled := not DisableDropDownCheck.IsChecked;
end;

procedure TMainForm.ApplyDropDownSwitches;
begin
  if FindCmdLineSwitch('ddbdisabled') then
    DisableDropDownCheck.IsChecked := True;
  if FindCmdLineSwitch('ddbfocus') then
    EmailDropDown.SetFocus;
  if FindCmdLineSwitch('ddbhover') then
    TButtonAccess(EmailDropDown).DoMouseEnter;
  if FindCmdLineSwitch('ddbpress') then begin
    TButtonAccess(EmailDropDown).DoMouseEnter;
    TButtonAccess(EmailDropDown).MouseDown(TMouseButton.mbLeft, [ssLeft], 5, 5);
  end;
  if FindCmdLineSwitch('ddbopen') then
    // The flyout needs the window handle: open it after the form is shown.
    TThread.ForceQueue(nil, procedure begin EmailDropDown.DropDown; end);
end;

{ CheckBox page }

procedure TMainForm.CheckBoxChange(Sender: TObject);
const
  StateNames: array[TCWSFMXCheckState] of string = ('unchecked', 'checked', 'indeterminate');
var
  Box: TCWSFMXCheckBox;
begin
  Box := TCWSFMXCheckBox(Sender);
  CheckBoxOutputLabel.Text := 'Output: ' + Box.Text + ' is ' + StateNames[Box.State];
end;

procedure TMainForm.DisableCheckBoxCheckChange(Sender: TObject);
var
  Off: Boolean;
begin
  Off := DisableCheckBoxCheck.IsChecked;
  SimpleCheck.Enabled := not Off;
  CheckedCheck.Enabled := not Off;
  ThreeStateCheck.Enabled := not Off;
  AccentCheck.Enabled := not Off;
end;

type
  // Screenshot tests: pointer over / pressed without moving the real mouse.
  TCheckBoxAccess = class(TCWSFMXCheckBox);
  TSwitchAccess = class(TCWSFMXToggleSwitch);

var
  FAnimTimer: TTimer;

procedure TMainForm.AnimTimerTick(Sender: TObject);
begin
  SimpleCheck.Checked := not SimpleCheck.Checked;
  // Two ticks: the first checks the box, the second clears it again.
  if SimpleCheck.Checked then
    FAnimTimer.Interval := 1500
  else
    FAnimTimer.Enabled := False;
end;

procedure TMainForm.ApplyCheckBoxSwitches;
var
  Value: string;
  N: Integer;
  Boxes: array[0..2] of TCWSFMXCheckBox;
begin
  Boxes[0] := SimpleCheck;
  Boxes[1] := CheckedCheck;
  Boxes[2] := ThreeStateCheck;
  if FindCmdLineSwitch('chkanim') then begin
    FAnimTimer := TTimer.Create(Self);
    FAnimTimer.Interval := 2500;
    FAnimTimer.OnTimer := AnimTimerTick;
    FAnimTimer.Enabled := True;
  end;
  if FindCmdLineSwitch('chkdisabled') then
    DisableCheckBoxCheck.IsChecked := True;
  if FindCmdLineSwitch('chkfocus') then
    SimpleCheck.SetFocus;
  if FindCmdLineSwitch('chkhover', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToInt(Value, N)
      and (N in [0..2]) then
    TCheckBoxAccess(Boxes[N]).DoMouseEnter;
  if FindCmdLineSwitch('chkpress', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToInt(Value, N)
      and (N in [0..2]) then
  begin
    TCheckBoxAccess(Boxes[N]).DoMouseEnter;
    TCheckBoxAccess(Boxes[N]).MouseDown(TMouseButton.mbLeft, [ssLeft], 5, 5);
  end;
end;

{ ToggleSwitch page }

procedure TMainForm.ToggleSwitchChange(Sender: TObject);
var
  Sw: TCWSFMXToggleSwitch;
  Name: string;
begin
  Sw := TCWSFMXToggleSwitch(Sender);
  if Sw.Text <> '' then
    Name := Sw.Text
  else
    Name := Sw.Name;
  if Sw.IsOn then
    ToggleOutputLabel.Text := 'Output: ' + Name + ' is on'
  else
    ToggleOutputLabel.Text := 'Output: ' + Name + ' is off';
end;

procedure TMainForm.DisableSwitchCheckChange(Sender: TObject);
var
  Off: Boolean;
begin
  Off := DisableSwitchCheck.IsChecked;
  SimpleSwitch.Enabled := not Off;
  ContentSwitch.Enabled := not Off;
  BareSwitch.Enabled := not Off;
end;

procedure TMainForm.ApplyToggleSwitchSwitches;
begin
  if FindCmdLineSwitch('tgldisabled') then
    DisableSwitchCheck.IsChecked := True;
  if FindCmdLineSwitch('tglon') then
    SimpleSwitch.IsOn := True;
  if FindCmdLineSwitch('tglfocus') then
    SimpleSwitch.SetFocus;
  if FindCmdLineSwitch('tglhover') then
    TSwitchAccess(SimpleSwitch).DoMouseEnter;
  if FindCmdLineSwitch('tgldraglate') then
    // The same drag once the form is active: the focus is then pointer focus
    // (the first activation of the form would otherwise run DoEnter again).
    TThread.ForceQueue(
        nil,
        procedure
        begin
          TSwitchAccess(SimpleSwitch).MouseDown(TMouseButton.mbLeft, [ssLeft], 10, 40);
          TSwitchAccess(SimpleSwitch).MouseMove([ssLeft], 35, 40);
          TSwitchAccess(SimpleSwitch).MouseClick(TMouseButton.mbLeft, [ssLeft], 35, 40);
          TSwitchAccess(SimpleSwitch).MouseUp(TMouseButton.mbLeft, [], 35, 40);
        end,
        500
    )
  else if FindCmdLineSwitch('tgldrag') then begin
    // The sequence FMX makes for a drag: MouseClick runs before MouseUp.
    TSwitchAccess(SimpleSwitch).MouseDown(TMouseButton.mbLeft, [ssLeft], 10, 40);
    TSwitchAccess(SimpleSwitch).MouseMove([ssLeft], 35, 40);
    TSwitchAccess(SimpleSwitch).MouseClick(TMouseButton.mbLeft, [ssLeft], 35, 40);
    TSwitchAccess(SimpleSwitch).MouseUp(TMouseButton.mbLeft, [], 35, 40);
  end;
  if FindCmdLineSwitch('tglpress') then begin
    TSwitchAccess(SimpleSwitch).DoMouseEnter;
    TSwitchAccess(SimpleSwitch).MouseDown(TMouseButton.mbLeft, [ssLeft], 10, 40);
  end;
end;

{ TextBox page }

procedure TMainForm.TextBoxChangeTracking(Sender: TObject);
var
  Box: TCWSFMXTextBox;
  Title: string;
begin
  Box := TCWSFMXTextBox(Sender);
  if Box.Header <> '' then
    Title := Box.Header
  else
    Title := Box.Name;
  if Box.Password then
    TextBoxOutputLabel.Text := 'Output: ' + Title + ' holds ' + Length(Box.Text).ToString + ' characters'
  else
    TextBoxOutputLabel.Text := 'Output: ' + Title + ' = ' + Box.Text;
end;

procedure TMainForm.TextBoxClear(Sender: TObject);
begin
  TextBoxOutputLabel.Text := 'Output: cleared with the clear button';
end;

procedure TMainForm.DisableTextBoxCheckChange(Sender: TObject);
var
  Off: Boolean;
begin
  Off := DisableTextBoxCheck.IsChecked;
  SimpleTextBox.Enabled := not Off;
  FilledTextBox.Enabled := not Off;
  HeaderTextBox.Enabled := not Off;
  PasswordTextBox.Enabled := not Off;
end;

type
  // Screenshot tests: pointer over without moving the real mouse.
  TTextBoxAccess = class(TCWSFMXTextBox);

procedure TMainForm.ApplyTextBoxSwitches;
var
  Value: string;
begin
  if FindCmdLineSwitch('tbdisabled') then
    DisableTextBoxCheck.IsChecked := True;
  if FindCmdLineSwitch('tbtext', Value, True, [clstValueNextParam, clstValueAppended]) then
    SimpleTextBox.Text := Value;
  if FindCmdLineSwitch('tbfocus') then
    SimpleTextBox.SetFocus;
  // -tbsel: focus and select characters 2..5 (selected text color test).
  if FindCmdLineSwitch('tbsel') then
  begin
    if SimpleTextBox.Text = '' then
      SimpleTextBox.Text := 'Hello world';
    SimpleTextBox.SetFocus;
    SimpleTextBox.SelStart := 2;
    SimpleTextBox.SelLength := 5;
  end;
  if FindCmdLineSwitch('selaccent', Value) then
    SimpleTextBox.AccentColor := TAlphaColor(StrToUInt('$FF' + Value));
  if FindCmdLineSwitch('tbhover') then
    TTextBoxAccess(SimpleTextBox).DoMouseEnter;
  { Screenshot tests of the clear button: text and focus make it visible, then
    the pointer is moved over it without the real mouse. }
  if FindCmdLineSwitch('tbclearhover') or FindCmdLineSwitch('tbclearpress') then begin
    if SimpleTextBox.Text = '' then
      SimpleTextBox.Text := 'Hmg';
    SimpleTextBox.SetFocus;
    TTextBoxAccess(SimpleTextBox).DoMouseEnter;
    TTextBoxAccess(SimpleTextBox).MouseMove([], SimpleTextBox.Width - 18, SimpleTextBox.Height / 2);
    if FindCmdLineSwitch('tbclearpress') then
      TTextBoxAccess(SimpleTextBox)
          .MouseDown(TMouseButton.mbLeft, [], SimpleTextBox.Width - 18, SimpleTextBox.Height / 2);
  end;
end;

{ PasswordBox page }

procedure TMainForm.PasswordBoxChangeTracking(Sender: TObject);
var
  Box: TCWSFMXPasswordBox;
begin
  Box := TCWSFMXPasswordBox(Sender);
  PasswordBoxOutputLabel.Text := 'Output: ' + Box.Name + ' holds ' + Length(Box.Password).ToString + ' characters';
end;

procedure TMainForm.PasswordBoxReveal(Sender: TObject);
var
  Box: TCWSFMXPasswordBox;
begin
  Box := TCWSFMXPasswordBox(Sender);
  if Box.Revealed then
    PasswordBoxOutputLabel.Text := 'Output: ' + Box.Name + ' is revealing the password'
  else
    PasswordBoxOutputLabel.Text := 'Output: ' + Box.Name + ' hid the password again';
end;

procedure TMainForm.DisablePasswordBoxCheckChange(Sender: TObject);
var
  Off: Boolean;
begin
  Off := DisablePasswordBoxCheck.IsChecked;
  SimplePasswordBox.Enabled := not Off;
  FilledPasswordBox.Enabled := not Off;
  HeaderPasswordBox.Enabled := not Off;
  HiddenPasswordBox.Enabled := not Off;
  StarPasswordBox.Enabled := not Off;
end;

{ ComboBox page }

procedure TMainForm.ComboBoxChange(Sender: TObject);
var
  Combo: TCWSFMXComboBox;
begin
  Combo := TCWSFMXComboBox(Sender);
  if Combo.ItemIndex < 0 then
    ComboBoxOutputLabel.Text := 'Output: ' + Combo.Name + ' has no selection'
  else
    ComboBoxOutputLabel.Text :=
        'Output: ' + Combo.Name + ' selected ' + Combo.Text + ' (index ' + Combo.ItemIndex.ToString + ')';
end;

procedure TMainForm.ComboBoxTextSubmitted(Sender: TObject; const AText: string; var AHandled: Boolean);
begin
  ComboBoxOutputLabel.Text := 'Output: ' + TCWSFMXComboBox(Sender).Name + ' submitted ' + QuotedStr(AText);
end;

procedure TMainForm.DisableComboBoxCheckChange(Sender: TObject);
var
  Off: Boolean;
begin
  Off := DisableComboBoxCheck.IsChecked;
  EditableComboBox.Enabled := not Off;
  SimpleComboBox.Enabled := not Off;
  SelectedComboBox.Enabled := not Off;
  LongComboBox.Enabled := not Off;
  HeaderComboBox.Enabled := not Off;
  AccentComboBox.Enabled := not Off;
end;

type
  // Screenshot tests: pointer over and press without moving the real mouse.
  TComboBoxAccess = class(TCWSFMXComboBox);

procedure TMainForm.ApplyComboBoxSwitches;
var
  Value: string;
  Combo: TComboBoxAccess;
begin
  Combo := TComboBoxAccess(SimpleComboBox);
  if FindCmdLineSwitch('cbdisabled') then
    DisableComboBoxCheck.IsChecked := True;
  if FindCmdLineSwitch('cbindex', Value, True, [clstValueNextParam, clstValueAppended]) then
    Combo.ItemIndex := StrToIntDef(Value, -1);
  if FindCmdLineSwitch('cbfocus') then
    Combo.SetFocus;
  if FindCmdLineSwitch('cbhover') then
    Combo.DoMouseEnter;
  if FindCmdLineSwitch('cbpress') then begin
    Combo.DoMouseEnter;
    Combo.MouseDown(TMouseButton.mbLeft, [], Combo.Width / 2, Combo.Height / 2);
  end;
  // The list needs the window: open it once the form is on screen.
  if FindCmdLineSwitch('cbopen') or FindCmdLineSwitch('cbopenlong') then
    TThread.ForceQueue(
        nil,
        procedure
        begin
          if FindCmdLineSwitch('cbopenlong') then
            LongComboBox.DropDown
          else
            SimpleComboBox.DropDown;
        end,
        400
    );
  { The editable box (IsEditable): its states for the screenshots. }
  if FindCmdLineSwitch('cbetext', Value, True, [clstValueNextParam, clstValueAppended]) then
    EditableComboBox.Text := Value;
  if FindCmdLineSwitch('cbefocus') then
    EditableComboBox.SetFocus;
  if FindCmdLineSwitch('cbehover') then
    TComboBoxAccess(EditableComboBox).DoMouseEnter;
  if FindCmdLineSwitch('cbebtnhover') or FindCmdLineSwitch('cbebtnpress') then begin
    Combo := TComboBoxAccess(EditableComboBox);
    Combo.DoMouseEnter;
    Combo.MouseMove([], Combo.Width - 18, Combo.Height / 2);
    if FindCmdLineSwitch('cbebtnpress') then
      Combo.MouseDown(TMouseButton.mbLeft, [], Combo.Width - 18, Combo.Height / 2);
  end;
  { IsEditable turned off at runtime: the box has to go back to a list box. }
  if FindCmdLineSwitch('cbetoggle') then
    TThread.ForceQueue(nil, procedure begin EditableComboBox.IsEditable := False; end, 600);
  if FindCmdLineSwitch('cbeopen') then
    TThread.ForceQueue(nil, procedure begin EditableComboBox.DropDown; end, 400);
  { Keyboard tests without a real keyboard: the key goes to the control the
    way FMX would deliver it. -cbkey f4 | down | up | home | end | b }
  if FindCmdLineSwitch('cbkey', Value, True, [clstValueNextParam, clstValueAppended]) then
    TThread.ForceQueue(
        nil,
        procedure
        var
          Key: Word;
          KeyChar: WideChar;
        begin
          Key := 0;
          KeyChar := #0;
          Value := LowerCase(Value);
          if Value = 'f4' then
            Key := vkF4
          else if Value = 'down' then
            Key := vkDown
          else if Value = 'up' then
            Key := vkUp
          else if Value = 'home' then
            Key := vkHome
          else if Value = 'end' then
            Key := vkEnd
          else if Value <> '' then
            KeyChar := Value[1];
          SimpleComboBox.SetFocus;
          TComboBoxAccess(SimpleComboBox).KeyDown(Key, KeyChar, []);
        end,
        400
    );
end;

type
  // Screenshot tests: pointer over and press without moving the real mouse.
  TPasswordBoxAccess = class(TCWSFMXPasswordBox);

procedure TMainForm.ApplyPasswordBoxSwitches;
var
  Value: string;
  Box: TPasswordBoxAccess;
begin
  if FindCmdLineSwitch('pbdisabled') then
    DisablePasswordBoxCheck.IsChecked := True;
  if FindCmdLineSwitch('pbtext', Value, True, [clstValueNextParam, clstValueAppended]) then
    SimplePasswordBox.Password := Value;
  if FindCmdLineSwitch('pbhidden') then
    SimplePasswordBox.RevealMode := cprmHidden;
  if FindCmdLineSwitch('pbvisible') then
    SimplePasswordBox.RevealMode := cprmVisible;
  if FindCmdLineSwitch('pbfocus') then
    SimplePasswordBox.SetFocus;
  if FindCmdLineSwitch('pbhover') then
    TPasswordBoxAccess(SimplePasswordBox).DoMouseEnter;
  { The reveal button: text and focus make it visible, then the pointer is
    moved over it, and -pbreveal holds it down (the peek of WinUI). }
  if FindCmdLineSwitch('pbrevealhover') or FindCmdLineSwitch('pbreveal') then begin
    Box := TPasswordBoxAccess(SimplePasswordBox);
    if Box.Password = '' then
      Box.Password := 'Hmgabc';
    Box.SetFocus;
    Box.DoMouseEnter;
    Box.MouseMove([], Box.Width - 18, Box.Height / 2);
    if FindCmdLineSwitch('pbreveal') then
      Box.MouseDown(TMouseButton.mbLeft, [], Box.Width - 18, Box.Height / 2);
  end;
end;

{ Memo page }

type
  TMemoAccess = class(TCWSFMXMemo);

procedure TMainForm.MemoChangeTracking(Sender: TObject);
var
  Memo: TCWSFMXMemo;
begin
  Memo := TCWSFMXMemo(Sender);
  MemoOutputLabel.Text :=
      'Output: '
          + Memo.Name
          + ' holds '
          + Memo.Lines.Count.ToString
          + ' lines, '
          + Length(Memo.Text).ToString
          + ' characters';
end;

procedure TMainForm.DisableMemoCheckChange(Sender: TObject);
var
  Off: Boolean;
begin
  Off := DisableMemoCheck.IsChecked;
  SimpleMemo.Enabled := not Off;
  LongMemo.Enabled := not Off;
  HeaderMemo.Enabled := not Off;
  ReadOnlyMemo.Enabled := not Off;
end;

procedure TMainForm.ApplyMemoSwitches;
var
  Value: string;
  Notches: Integer;
begin
  if FindCmdLineSwitch('memodisabled') then
    DisableMemoCheck.IsChecked := True;
  if FindCmdLineSwitch('memotext', Value, True, [clstValueNextParam, clstValueAppended]) then
    SimpleMemo.Text := StringReplace(Value, '|', sLineBreak, [rfReplaceAll]);
  if FindCmdLineSwitch('memofocus') then
    SimpleMemo.SetFocus;
  // -memosel: two lines of text with a selection across the line break.
  if FindCmdLineSwitch('memosel') then
  begin
    SimpleMemo.Text := 'First line of text' + sLineBreak + 'Second line of text';
    SimpleMemo.SetFocus;
    SimpleMemo.SelStart := 6;
    SimpleMemo.SelLength := 20;
  end;
  // -selaccent RRGGBB: own accent (selection color) of the memo.
  if FindCmdLineSwitch('selaccent', Value) then
    SimpleMemo.AccentColor := TAlphaColor(StrToUInt('$FF' + Value));
  if FindCmdLineSwitch('memohover') then
    TMemoAccess(SimpleMemo).DoMouseEnter;
  if FindCmdLineSwitch('memoend') then
    TThread.ForceQueue(
        nil,
        procedure
        begin
          LongMemo.SetFocus;
          LongMemo.Memo.GoToTextEnd;
        end,
        300
    );
  if FindCmdLineSwitch('memobar') then
    TThread.ForceQueue(
        nil,
        procedure
        begin
          LongMemo.ShowIndicators;
          LongMemo.VerticalBar.SetExpanded(True);
        end,
        400
    );
  if FindCmdLineSwitch('memowheel', Value, True, [clstValueNextParam, clstValueAppended]) then begin
    Notches := StrToIntDef(Value, 1);
    TThread.ForceQueue(
        nil,
        procedure
        var
          Handled: Boolean;
        begin
          Handled := False;
          TMemoAccess(LongMemo).MouseWheel([], -120 * Notches, Handled);
        end,
        400
    );
  end;
end;

procedure TMainForm.ApplyScrollBoxSwitches;
begin
  if FindCmdLineSwitch('sbsquare') then
    RoundCheck.IsChecked := False;
  // After the form is shown: the scroll range is known only then.
  TThread.ForceQueue(
      nil,
      procedure
      begin
        SampleScrollBox.ApplyStyleLookup;
        SampleScrollBox.RealignContent;
        if FindCmdLineSwitch('sbscrolled') then begin
          SampleScrollBox.SetScrollPosition(True, 400);
          SampleScrollBox.SetScrollPosition(False, 200);
        end;
        SampleScrollBox.ShowIndicators;
        if FindCmdLineSwitch('sbexpanded') then begin
          SampleScrollBox.VerticalBar.SetExpanded(True);
          SampleScrollBox.HorizontalBar.SetExpanded(True);
        end;
      end
  );
end;

procedure TMainForm.ApplyNavViewSwitches;
var
  Value: string;
  I: Integer;
begin
  if FindCmdLineSwitch('navmode', Value, True, [clstValueNextParam, clstValueAppended]) then begin
    if SameText(Value, 'left') then
      NavView.PaneDisplayMode := npdLeft
    else if SameText(Value, 'compact') then
      NavView.PaneDisplayMode := npdLeftCompact
    else if SameText(Value, 'minimal') then
      NavView.PaneDisplayMode := npdLeftMinimal
    else if SameText(Value, 'top') then
      NavView.PaneDisplayMode := npdTop;
    { Keep the mode radio buttons in sync with the switch. }
    for I := 0 to NavViewOptions.ChildrenCount - 1 do
      if NavViewOptions.Children[I] is TRadioButton then
        TRadioButton(NavViewOptions.Children[I]).IsChecked :=
            TRadioButton(NavViewOptions.Children[I]).Tag = Ord(NavView.PaneDisplayMode);
  end;
  if FindCmdLineSwitch('navexpand') then begin
    NavView.FindItem('Design').Expanded := True;
    NavView.FindItem('Geometry').Expanded := True;
    NavView.SelectedItem := NavView.FindItem('Corner radius');
  end;
  if FindCmdLineSwitch('navopen') then
    TThread.ForceQueue(nil, procedure begin NavView.OpenPane; end);
  if FindCmdLineSwitch('navclosed') then
    NavView.ClosePane;
  if FindCmdLineSwitch('navflyout') then // sub items flyout (compact / top mode)
    TThread.ForceQueue(
        nil,
        procedure
        begin
          NavView.SelectedItem := NavView.FindItem('Color');
          NavView.InvokeItem(NavView.FindItem('Fundamentals'));
        end
    );
  NavViewEvent(nil);
end;

{ CalendarDatePicker page }

procedure TMainForm.DatePickerDateChanged(Sender: TObject);
begin
  if SampleDatePicker.Date = 0 then
    CalendarDatePickerOutputLabel.Text := 'Output: no date picked'
  else
    CalendarDatePickerOutputLabel.Text := 'Output: picked ' + FormatDateTime('yyyy-mm-dd', SampleDatePicker.Date);
end;

procedure TMainForm.ApplyDatePickerSwitches;
var
  Value: string;
  D: TDateTime;
  Fmt: TFormatSettings;
begin
  Fmt := TFormatSettings.Create;
  Fmt.DateSeparator := '-';
  Fmt.ShortDateFormat := 'yyyy-mm-dd';
  if FindCmdLineSwitch('dpdate', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToDate(Value, D, Fmt) then
    SampleDatePicker.Date := D;
  if FindCmdLineSwitch('dpen') then begin
    SampleDatePicker.Locale := 'en-US';
    SampleDatePicker.FirstDayOfWeek := fdwSunday;
    SampleDatePicker.DateFormat := 'm"/"d"/"yyyy';
  end;
  if FindCmdLineSwitch('dpdisabled') then
    SampleDatePicker.Enabled := False;
  if FindCmdLineSwitch('dpfocus') then
    SampleDatePicker.SetFocus;
  if FindCmdLineSwitch('dpopen') then
    TThread.ForceQueue(nil, procedure begin SampleDatePicker.DropDown; end, 400);
end;

{ PopupMenu page }

{ Two-tone icons, like the Windows 11 context menu: the colored shapes of an
  SVG become the accent layer (Icon.AccentPath), drawn in the accent color of
  the theme; the rest is drawn in the text color. Disabled items draw both
  layers in one color. The same SVG works in the list (FileMenu) and in the
  command bar row (BarMenu). }

const
  // A clipboard with an arrow pointing into it (Paste), centered in the icon.
  TwoTonePasteSvg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="2 2 20 20">' +
      '<rect x="4.75" y="4.75" width="14.5" height="16.5" rx="2" fill="none" stroke="#000" stroke-width="1.5"/>' +
      '<rect x="9.25" y="2.75" width="5.5" height="3.5" rx="1" fill="none" stroke="#000" stroke-width="1.5"/>' +
      '<path d="M12 9.75v7.5M8.75 14l3.25 3.25 3.25-3.25" fill="none" stroke="#0078D4" stroke-width="1.5"' +
      ' stroke-linecap="round" stroke-linejoin="round"/>' +
      '</svg>';
  // A monitor and a gear (Display settings).
  TwoToneDisplaySvg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="2 2 20 20">' +
      '<rect x="2.75" y="3.75" width="18.5" height="12.5" rx="1.5" fill="none" stroke="#000" stroke-width="1.5"/>' +
      '<path d="M8.5 20.25h7M12 16.5v3.75" fill="none" stroke="#000" stroke-width="1.5" stroke-linecap="round"/>' +
      '<circle cx="12" cy="10" r="2.25" fill="none" stroke="#0078D4" stroke-width="1.5"/>' +
      '<path d="M12 5.75v1M12 13.25v1M7.75 10h1M15.25 10h1M9 7l.7.7M14.3 12.3l.7.7M9 13l.7-.7M14.3 7.7l.7-.7"' +
      ' fill="none" stroke="#0078D4" stroke-width="1.5" stroke-linecap="round"/>' +
      '</svg>';

procedure TMainForm.BuildTwoToneMenuItems;

  function TwoToneItem(const AName, AText, ASvg: string): TCWSFMXMenuItem;
  begin
    Result := TCWSFMXMenuItem.Create(Self);
    Result.Name := AName;
    Result.Text := AText;
    Result.Icon.LoadFromSvg(ASvg, scmTwoTone);
    Result.OnClick := PopupMenuItemClick;
  end;

var
  Sep: TMenuItem;
begin
  // List mode: after "Add to favorites".
  FileMenu.InsertObject(FileFavorite.Index + 1, TwoToneItem('FilePaste', 'Paste', TwoTonePasteSvg));
  FileMenu.InsertObject(FileFavorite.Index + 2, TwoToneItem('FileDisplay', 'Display settings', TwoToneDisplaySvg));
  // Command bar mode: Paste first in the row, a separator after it, like
  // between all the buttons of the Explorer; Display settings in the list.
  BarMenu.InsertObject(0, TwoToneItem('BarPaste', 'Paste', TwoTonePasteSvg));
  Sep := TMenuItem.Create(Self);
  Sep.Name := 'BarPasteSep';
  Sep.Text := '-';
  BarMenu.InsertObject(1, Sep);
  BarMenu.PrimaryCount := BarMenu.PrimaryCount + 2;
  BarMenu.AddObject(TwoToneItem('BarDisplay', 'Display settings', TwoToneDisplaySvg));
end;

procedure TMainForm.FileOptionsButtonClick(Sender: TObject);
begin
  FileMenu.PopupUnder(TControl(Sender));
end;

procedure TMainForm.OptionsButtonClick(Sender: TObject);
begin
  OptionsMenu.PopupUnder(TControl(Sender));
end;

procedure TMainForm.PopupMenuItemClick(Sender: TObject);
begin
  PopupMenuOutputLabel.Text := 'Output: ' + TMenuItem(Sender).Text;
end;

{ Tray icon (on the PopupMenu page): its PopupMenu is TrayMenu, a WinUI flyout. }

procedure TMainForm.TrayVisibleCheckChange(Sender: TObject);
begin
  DemoTrayIcon.Visible := TrayVisibleCheck.Checked;
end;

procedure TMainForm.TrayBalloonButtonClick(Sender: TObject);
begin
  // The balloon needs the icon: Checked shows it (OnChange).
  TrayVisibleCheck.Checked := True;
  DemoTrayIcon.ShowBalloonHint;
end;

procedure TMainForm.TrayMinimizeCheckChange(Sender: TObject);
begin
  DemoTrayIcon.MinimizeToTray := TrayMinimizeCheck.Checked;
end;

procedure TMainForm.TrayHideToTrayButtonClick(Sender: TObject);
begin
  TrayVisibleCheck.Checked := True;
  DemoTrayIcon.HideToTray;
end;

procedure TMainForm.TrayMenuShowClick(Sender: TObject);
begin
  PopupMenuOutputLabel.Text := 'Output: tray menu - ' + TMenuItem(Sender).Text;
  if WindowState = TWindowState.wsMinimized then
    WindowState := TWindowState.wsNormal;
  Show;
  Activate;
end;

procedure TMainForm.TrayMenuHideClick(Sender: TObject);
begin
  TrayVisibleCheck.Checked := False;
end;

procedure TMainForm.DemoTrayIconDblClick(Sender: TObject);
begin
  TrayMenuShowClick(TrayMenuShow);
end;

procedure TMainForm.DemoTrayIconBalloonClick(Sender: TObject);
begin
  PopupMenuOutputLabel.Text := 'Output: the notification was clicked';
end;

procedure TMainForm.ApplyPopupMenuSwitches;
var
  Value: string;
begin
  if FindCmdLineSwitch('traymin') then
    TrayMinimizeCheck.Checked := True;
  if FindCmdLineSwitch('tray') then
  begin
    TrayVisibleCheck.Checked := True;
    DemoTrayIcon.StartInTray := True;
  end;
  if FindCmdLineSwitch('pmopen', Value, True, [clstValueNextParam, clstValueAppended]) then
    TThread.ForceQueue(
        nil,
        procedure
        var
          P: TPointF;
        begin
          if SameText(Value, 'bar') then begin
            P := RightClickLabel.LocalToScreen(TPointF.Create(20, 10));
            BarMenu.Popup(P.X, P.Y);
          end
          else if SameText(Value, 'options') then
            OptionsMenu.PopupUnder(OptionsButton)
          else
            FileMenu.PopupUnder(FileOptionsButton);
        end,
        500
    );
end;

{ CalendarView page }

procedure TMainForm.CalendarViewSelectedDateChanged(Sender: TObject);
begin
  if SampleCalendarView.SelectedDate = 0 then
    CalendarViewOutputLabel.Text := 'Output: no date selected'
  else
    CalendarViewOutputLabel.Text := 'Output: selected ' + FormatDateTime('yyyy-mm-dd', SampleCalendarView.SelectedDate);
end;

procedure TMainForm.ApplyCalendarViewSwitches;
var
  Value: string;
  D: TDateTime;

  Parts: TArray<string>;
  Fmt: TFormatSettings;

  function ReadPoint(const AValue: string; out APoint: TPointF): Boolean;
  begin
    Parts := AValue.Split([',']);
    Result := Length(Parts) = 2;
    if Result then
      APoint := PointF(StrToIntDef(Parts[0], 0), StrToIntDef(Parts[1], 0));
  end;

var
  P: TPointF;
begin
  Fmt := TFormatSettings.Create;
  Fmt.DateSeparator := '-';
  Fmt.ShortDateFormat := 'yyyy-mm-dd';
  if FindCmdLineSwitch('caldate', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToDate(Value, D, Fmt) then
    SampleCalendarView.DisplayDate := D;
  if FindCmdLineSwitch('calselect', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToDate(Value, D, Fmt) then
    SampleCalendarView.SelectedDate := D;
  if FindCmdLineSwitch('calmode', Value, True, [clstValueNextParam, clstValueAppended]) then
    if SameText(Value, 'year') then
      SampleCalendarView.DisplayMode := cmYear
    else if SameText(Value, 'decade') then
      SampleCalendarView.DisplayMode := cmDecade;
  if FindCmdLineSwitch('calwheel', Value, True, [clstValueNextParam, clstValueAppended]) then
    SampleCalendarView.Core.MouseWheel(StrToIntDef(Value, 0) * 120);
  // Pointer states without moving the real mouse; X,Y in the view.
  if FindCmdLineSwitch('calhover', Value, True, [clstValueNextParam, clstValueAppended]) and ReadPoint(Value, P) then
    SampleCalendarView.Core.MouseMove(P.X, P.Y);
  if FindCmdLineSwitch('calpress', Value, True, [clstValueNextParam, clstValueAppended]) and ReadPoint(Value, P) then
  begin
    SampleCalendarView.Core.MouseMove(P.X, P.Y);
    SampleCalendarView.Core.MouseDown(P.X, P.Y);
  end;
  if FindCmdLineSwitch('callocale', Value, True, [clstValueNextParam, clstValueAppended]) then
    SampleCalendarView.Locale := Value;
  if FindCmdLineSwitch('calsunday') then
    SampleCalendarView.FirstDayOfWeek := fdwSunday;
  if FindCmdLineSwitch('calfocus') then
    SampleCalendarView.SetFocus;
end;

{ TableView pages }

type
  TTableAccess = class(TCWSFMXCustomTableView);

const
  { The last entry of both mode boxes: tsmExtended with SelectionUnit = tsuCell. }
  ModeCells = 3;

procedure SetTableMode(const ATable: TCWSFMXCustomTableView; const AMode: Integer);
begin
  if AMode = ModeCells then begin
    TTableAccess(ATable).SelectionUnit := tsuCell;
    TTableAccess(ATable).SelectionMode := tsmExtended;
  end
  else begin
    TTableAccess(ATable).SelectionUnit := tsuRow;
    TTableAccess(ATable).SelectionMode := TCWSFMXTableSelectionMode(AMode);
  end;
end;

procedure TMainForm.BasicTableSelectionChanged(Sender: TObject);
const
  MaxNames = 4;
var
  Names: string;
  Row: Integer;
begin
  if (BasicTable.SelectionUnit = tsuCell) and (BasicTable.SelectedCellCount > 0) then begin
    if BasicTable.SelectedCellCount = 1 then
      TableOutputLabel.Text := 'Output: cell ' + BasicTable.SelectionText
    else
      TableOutputLabel.Text := Format('Output: %d cells selected', [BasicTable.SelectedCellCount]);
  end
  else if BasicTable.SelectedCount > 1 then begin
    // SelectedRows: source rows, from top to bottom of the table.
    Names := '';
    if BasicTable.SelectedCount <= MaxNames then
      for Row in BasicTable.SelectedRows do
        Names := Names + ', ' + BasicTable.Cells[1, Row];
    if Names <> '' then
      Names := ': ' + Names.Substring(2);
    TableOutputLabel.Text := Format('Output: %d rows selected%s', [BasicTable.SelectedCount, Names]);
  end
  else if BasicTable.SelectedRow >= 0 then
    TableOutputLabel.Text :=
        'Output: selected '
            + BasicTable.Cells[1, BasicTable.SelectedRow]
            + ' (row '
            + BasicTable.SelectedRow.ToString
            + ')'
  else
    TableOutputLabel.Text := 'Output: no selection';
end;

procedure TMainForm.TableModeComboChange(Sender: TObject);
var
  Extended: Boolean;
begin
  if TableModeCombo.ItemIndex < 0 then
    Exit;
  SetTableMode(BasicTable, TableModeCombo.ItemIndex);
  Extended := BasicTable.SelectionMode = tsmExtended;
  // SelectAll and SelectRange do nothing in the other modes.
  TableSelectAllButton.Enabled := Extended;
  TableSelectRangeButton.Enabled := Extended;
  if TableModeCombo.ItemIndex = ModeCells then
    TableOutputLabel.Text := 'Output: drag, Shift, Ctrl+A, Ctrl+C copies'
  else if Extended then
    TableOutputLabel.Text := 'Output: Ctrl, Shift, a drag or Ctrl+A'
  else
    BasicTableSelectionChanged(BasicTable);
end;

procedure TMainForm.TableSelectAllClick(Sender: TObject);
begin
  BasicTable.SelectAll;
end;

procedure TMainForm.TableSelectRangeClick(Sender: TObject);
begin
  // Display rows; AKeep = True would add them to the selection.
  if BasicTable.SelectionUnit = tsuCell then
    BasicTable.SelectCells(0, 1, BasicTable.Columns.Count - 1, 3)
  else
    BasicTable.SelectRange(1, 3);
end;

procedure TMainForm.TableClearSelClick(Sender: TObject);
begin
  BasicTable.ClearSelection;
end;

procedure TMainForm.TableDeleteSelClick(Sender: TObject);
var
  Rows: TArray<Integer>;
  I: Integer;
begin
  // In VirtualMode the rows belong to the application.
  if BasicTable.VirtualMode then
    Exit;
  // From the last source row up, so that the other indices stay valid.
  Rows := BasicTable.SelectedRows;
  TArray.Sort<Integer>(Rows);
  for I := High(Rows) downto 0 do
    BasicTable.DeleteRow(Rows[I]);
  // Without this tsmSingle would select the row that moved up.
  BasicTable.ClearSelection;
  TableOutputLabel.Text := Format('Output: %d row(s) deleted', [Length(Rows)]);
end;

procedure TMainForm.BasicTableGetCellStyle(
    Sender: TObject;
    const AColumn: TCWSFMXTableColumn;
    const ARow: Integer;
    const AState: TCWSFMXTableCellStates;
    var AStyle: TCWSFMXTableCellStyle
);
var
  Value: Integer;
  Dark: Boolean;
begin
  if not TableStyleCheck.Checked then
    Exit;
  // ARow is the display row: DisplayText reads it, Cells needs DisplayToSource.
  Dark := BasicTable.Palette.IsDark;
  case AColumn.Index of
    2:
      if BasicTable.DisplayText[2, ARow] = 'Alpha' then
        AStyle.Fill := $260078D4 // accent blue, 15 %
      else if BasicTable.DisplayText[2, ARow] = 'Gamma' then
        AStyle.FontStyle := [TFontStyle.fsItalic];
    3: begin
      AStyle.Alignment := TTextAlign.Trailing;
      Value := StrToIntDef(BasicTable.DisplayText[3, ARow], 0);
      // SystemFillColorSuccess / Critical of WinUI, light and dark.
      if Value >= 80 then begin
        AStyle.FontStyle := [TFontStyle.fsBold];
        if Dark then
          AStyle.TextColor := $FF6CCB5F
        else
          AStyle.TextColor := $FF0F7B0F;
      end
      else if Value <= 25 then
        if Dark then
          AStyle.TextColor := $FFFF99A4
        else
          AStyle.TextColor := $FFC42B1C;
    end;
  end;
end;

procedure TMainForm.BasicTableCellClick(
    Sender: TObject;
    const AColumn: TCWSFMXTableColumn;
    const ARow, AElement: Integer
);
begin
  // Several rows: the output keeps the selection (OnSelectionChanged).
  if BasicTable.SelectionMode = tsmExtended then
    Exit;
  TableOutputLabel.Text :=
      'Output: clicked '
          + AColumn.Header
          + ' = '
          + BasicTable.DisplayText[AColumn.Index, ARow]
          + ' (row '
          + ARow.ToString
          + ')';
end;

procedure TMainForm.BasicTableSorted(
    Sender: TObject;
    const AColumn: TCWSFMXTableColumn;
    const ADirection: TCWSFMXTableSortDirection
);
const
  Names: array[TCWSFMXTableSortDirection] of string = ('source order', 'ascending', 'descending');
begin
  if AColumn = nil then
    TableOutputLabel.Text := 'Output: source order'
  else
    TableOutputLabel.Text := 'Output: sorted by ' + AColumn.Header + ', ' + Names[ADirection];
end;

procedure TMainForm.BasicTableCellValueChanged(Sender: TObject; const AColumn: TCWSFMXTableColumn; const ARow: Integer);
begin
  TableOutputLabel.Text :=
      'Output: '
          + AColumn.Header
          + ' = '
          + BasicTable.DisplayText[AColumn.Index, ARow]
          + ' (row '
          + ARow.ToString
          + ')';
end;

procedure TMainForm.DBTableCellValueChanged(Sender: TObject; const AColumn: TCWSFMXTableColumn; const ARow: Integer);
var
  Name: string;
begin
  // Posted: the edited record is the cursor record.
  Name := TCWSFMXDBTableColumn(AColumn).FieldName;
  DBTableOutputLabel.Text :=
      Format('Output: posted %s = %s (record %d)', [Name, DemoMemTable.FieldByName(Name).AsString, DemoMemTable.RecNo]);
end;

procedure TMainForm.DBTableEditCheckChange(Sender: TObject);
begin
  DBTable.ReadOnly := not DBTableEditCheck.Checked;
  if DBTableEditCheck.Checked then
    DBTableOutputLabel.Text := 'Output: double click a cell, press F2 or type; Enter posts, Esc cancels';
end;

procedure TMainForm.DBTableAutoFitCheckChange(Sender: TObject);
begin
  DBTable.AutoFitColumns := DBTableAutoFitCheck.Checked;
end;

procedure TMainForm.TableOptionChange(Sender: TObject);
begin
  BasicTable.AutoFitColumns := TableAutoFitCheck.Checked;
  BasicTable.ReadOnly := not TableEditCheck.Checked;
  if (Sender = TableEditCheck) and TableEditCheck.Checked then
    TableOutputLabel.Text := 'Output: double click, F2 or type to edit';
  BasicTable.AlternatingRows := TableAltCheck.Checked;
  BasicTable.Repaint; // Cell styles
  if TableHoverCheck.Checked then
    BasicTable.HoverColor := $40FFB900 // amber, 25 %
  else
    BasicTable.HoverColor := TAlphaColors.Null;
  BasicTable.FrozenColumns := Ord(TableFrozenCheck.Checked);
  if TableCompactCheck.Checked then
    BasicTable.Density := tdCompact
  else
    BasicTable.Density := tdStandard;
  if TableNoGridCheck.Checked then
    BasicTable.GridLines := tglNone
  else
    BasicTable.GridLines := tglAll;
  if (Sender = TableEmptyCheck) and TableEmptyCheck.Checked then
    BasicTable.Clear
  else if (Sender = TableEmptyCheck) and (BasicTable.RowCount = 0) then begin
    BasicTable.BeginUpdate;
    try
      BasicTable.AddRow(['1', 'Item 1', 'Alpha', '25']);
      BasicTable.AddRow(['2', 'Item 2', 'Beta', '80']);
      BasicTable.AddRow(['3', 'Item 3', 'Gamma', '50']);
      BasicTable.AddRow(['4', 'Item 4', 'Alpha', '100']);
      BasicTable.AddRow(['5', 'Item 5', 'Beta', '10']);
      BasicTable.AddRow(['6', 'Item 6', 'Gamma', '25']);
      BasicTable.AddRow(['7', 'Item 7', 'Alpha', '60']);
      BasicTable.AddRow(['8', 'Item 8', 'Beta', '45']);
    finally
      BasicTable.EndUpdate;
    end;
  end;
end;

procedure TMainForm.FillDemoTable;
const
  Categories: array[0..2] of string = ('Alpha', 'Beta', 'Gamma');
var
  I: Integer;
begin
  // 1,000 records, as the advanced sample of WinUI Gallery.
  DemoMemTable.Open;
  DemoMemTable.DisableControls;
  try
    for I := 1 to 1000 do
      DemoMemTable.AppendRecord([I, 'Item ' + I.ToString, Categories[I mod 3], (I * 37) mod 101]);
    DemoMemTable.First;
  finally
    DemoMemTable.EnableControls;
  end;
end;

procedure TMainForm.DemoDataSourceDataChange(Sender: TObject; Field: TField);
begin
  if (DBTableOutputLabel = nil) or not DemoMemTable.Active then
    Exit;
  DBTableOutputLabel.Text :=
      Format(
          'Output: record %d of %d, %s',
          [DemoMemTable.RecNo, DemoMemTable.RecordCount, DemoMemTable.FieldByName('Name').AsString]
      );
  if DBTable.SelectionUnit = tsuCell then
    DBTableOutputLabel.Text := DBTableOutputLabel.Text + sLineBreak + Format('Selected cells: %d', [DBTable.SelectedCellCount])
  else if DBTable.SelectionMode = tsmExtended then
    DBTableOutputLabel.Text := DBTableOutputLabel.Text + sLineBreak + Format('Selected: %d', [DBTable.SelectedCount]);
end;

procedure TMainForm.DBTableSelectionChanged(Sender: TObject);
begin
  if DBTable.SelectionMode = tsmExtended then
    DemoDataSourceDataChange(DemoDataSource, nil);
end;

procedure TMainForm.DBTableModeComboChange(Sender: TObject);
begin
  if DBTableModeCombo.ItemIndex < 0 then
    Exit;
  SetTableMode(DBTable, DBTableModeCombo.ItemIndex);
  DBTableSelectAllButton.Enabled := DBTable.SelectionMode = tsmExtended;
  // In tsmSingle the selected row is the current record: nothing to clear.
  DBTableClearSelButton.Enabled := DBTable.SelectionMode = tsmExtended;
  DemoDataSourceDataChange(DemoDataSource, nil);
end;

procedure TMainForm.DBTableSelectAllClick(Sender: TObject);
begin
  DBTable.SelectAll;
end;

procedure TMainForm.DBTableClearSelClick(Sender: TObject);
begin
  DBTable.ClearSelection;
end;

procedure TMainForm.DBTableSumClick(Sender: TObject);
var
  Marks: TArray<TBookmark>;
  Mark, Current: TBookmark;
  Sum: Integer;
begin
  if not DemoMemTable.Active then
    Exit;
  // The selected records through their bookmarks, as SelectedRows of TDBGrid.
  Marks := DBTable.SelectedBookmarks;
  Sum := 0;
  DemoMemTable.DisableControls;
  try
    Current := DemoMemTable.Bookmark;
    for Mark in Marks do begin
      DemoMemTable.Bookmark := Mark;
      Inc(Sum, DemoMemTable.FieldByName('Value').AsInteger);
    end;
    if DemoMemTable.BookmarkValid(Current) then
      DemoMemTable.Bookmark := Current;
  finally
    DemoMemTable.EnableControls;
  end;
  DBTableOutputLabel.Text := Format('Output: sum of Value in %d record(s) = %d', [Length(Marks), Sum]);
end;

procedure TMainForm.DBTableMoveClick(Sender: TObject);
begin
  if not DemoMemTable.Active then
    Exit;
  if TComponent(Sender).Tag = 1 then
    DemoMemTable.Next
  else
    DemoMemTable.Prior;
end;

procedure TMainForm.DBTableActiveCheckChange(Sender: TObject);
begin
  if DBTableActiveCheck.Checked = DemoMemTable.Active then
    Exit;
  if DBTableActiveCheck.Checked then
    FillDemoTable
  else begin
    DemoMemTable.Close;
    DBTableOutputLabel.Text := 'Output: closed';
  end;
end;

procedure TMainForm.KindsTableGetCellStyle(
    Sender: TObject;
    const AColumn: TCWSFMXTableColumn;
    const ARow: Integer;
    const AState: TCWSFMXTableCellStates;
    var AStyle: TCWSFMXTableCellStyle
);
var
  Value: Double;
begin
  if not CellsColorCheck.Checked or (AColumn.Index <> 3) then
    Exit;
  // The bar of the row in the color of its value: SystemFillColorCritical,
  // Caution and Success of WinUI, light and dark.
  Value := StrToFloatDef(KindsTable.DisplayText[3, ARow], 0);
  if KindsTable.Palette.IsDark then begin
    if Value < 25 then
      AStyle.Color := $FFFF99A4
    else if Value < 60 then
      AStyle.Color := $FFFCE100
    else
      AStyle.Color := $FF6CCB5F;
  end
  else if Value < 25 then
    AStyle.Color := $FFC42B1C
  else if Value < 60 then
    AStyle.Color := $FF9D5D00
  else
    AStyle.Color := $FF0F7B0F;
end;

procedure TMainForm.KindsTableCellClick(
    Sender: TObject;
    const AColumn: TCWSFMXTableColumn;
    const ARow, AElement: Integer
);
begin
  if (AColumn.Kind = tckButtons) or (AElement >= 0) then
    Exit; // buttons report themselves, edits come through OnCellValueChanged
  CellsOutputLabel.Text :=
      'Output: '
          + KindsTable.DisplayText[0, ARow]
          + ', '
          + AColumn.Header
          + ' = '
          + KindsTable.DisplayText[AColumn.Index, ARow];
end;

procedure TMainForm.KindsTableGetCellButton(
    Sender: TObject;
    const AButton: TCWSFMXTableCellButton;
    const ARow: Integer;
    var AVisible, AEnabled: Boolean;
    var AText, AGlyph: string
);
begin
  // The star of a favourite is filled (E735); the last row cannot be deleted.
  if (AButton.Index = 0) and FFavorites.Contains('|' + KindsTable.DisplayText[0, ARow] + '|') then
    AGlyph := #$E735
  else if AButton.Index = 1 then
    AEnabled := KindsTable.RowCount > 1;
end;

procedure TMainForm.KindsFavoriteClick(Sender: TObject; const AButton: TCWSFMXTableCellButton; const ARow: Integer);
var
  Key: string;
begin
  Key := '|' + KindsTable.DisplayText[0, ARow] + '|';
  if FFavorites.Contains(Key) then
    FFavorites := FFavorites.Replace(Key, '')
  else
    FFavorites := FFavorites + Key;
  KindsTable.Repaint;
end;

procedure TMainForm.KindsDeleteClick(Sender: TObject; const AButton: TCWSFMXTableCellButton; const ARow: Integer);
begin
  CellsOutputLabel.Text := 'Output: deleted ' + KindsTable.DisplayText[0, ARow];
  KindsTable.DeleteRow(KindsTable.DisplayToSource(ARow));
end;

procedure TMainForm.KindsTableCellValueChanged(Sender: TObject; const AColumn: TCWSFMXTableColumn; const ARow: Integer);
var
  Value: string;
begin
  Value := KindsTable.DisplayText[AColumn.Index, ARow];
  if Value = '' then
    Value := '(cleared)';
  CellsOutputLabel.Text := 'Output: ' + KindsTable.DisplayText[0, ARow] + ', ' + AColumn.Header + ' = ' + Value;
end;

procedure TMainForm.OpenKindsLookup(const ARow: Integer);
begin
  // The Team list of a row, opened once the window is up (captures only).
  TThread
      .CreateAnonymousThread(
          procedure
          begin
            Sleep(1500);
            TThread.Synchronize(
                nil,
                procedure begin TTableViewAccess(KindsTable).OpenLookup(KindsTable.Columns[1], ARow); end
            );
          end)
      .Start;
end;

procedure TMainForm.HoverKindsButton(const ARow, ACol: Integer; const AX: Single);
begin
  // The pointer over the favourite button of a row (captures only), once the
  // window is up and has had its own pointer messages.
  TThread
      .CreateAnonymousThread(
          procedure
          begin
            Sleep(2000);
            TThread.Synchronize(
                nil,
                procedure
                var
                  R: TRectF;
                begin
                  R := KindsTable.CellRect(ACol, ARow);
                  TTableViewAccess(KindsTable).MouseMove([], R.Left + AX, R.CenterPoint.Y);
                  KindsTable.Repaint;
                  // The hover timer reads the real pointer: a picture of the table right away.
                  if FShotPath <> '' then
                    with KindsTable.MakeScreenshot do
                      try
                        SaveToFile(FShotPath);
                      finally
                        Free;
                      end;
                end
            );
          end)
      .Start;
end;

procedure TMainForm.CellsOptionChange(Sender: TObject);
begin
  // Editing: the stars and the Team list change the cells.
  KindsTable.ReadOnly := not CellsEditCheck.Checked;
  if CellsCompactCheck.Checked then
    KindsTable.Density := tdCompact
  else
    KindsTable.Density := tdStandard;
  KindsTable.Repaint;
end;

procedure TMainForm.VirtualTableGetCellText(
    Sender: TObject;
    const AColumn: TCWSFMXTableColumn;
    const ARow: Integer;
    var AText: string;
    var ALoaded: Boolean
);
const
  Categories: array[0..2] of string = ('Alpha', 'Beta', 'Gamma');
begin
  ALoaded := FVirtualLoaded.Contains(ARow);
  if not ALoaded then
    Exit;
  case AColumn.Index of
    0: AText := (ARow + 1).ToString;
    1: AText := 'Item ' + (ARow + 1).ToString;
    2: AText := Categories[ARow mod 3];
    3: AText := ((Int64(ARow) * 37) mod 101).ToString;
  end;
end;

procedure TMainForm.VirtualTableRangeNeeded(Sender: TObject; const AFirst, ALast: Integer);
begin
  // A data source that takes 400 ms to answer; the cells show placeholders
  // until then. While the table scrolls on, only the last range is loaded.
  FVirtualNeeded := TCWSFMXIndexRange.Create(AFirst, ALast);
  FVirtualTimer.Enabled := True;
end;

procedure TMainForm.VirtualTimerTick(Sender: TObject);
begin
  FVirtualTimer.Enabled := False;
  FVirtualLoaded.AddRange(FVirtualNeeded.First, FVirtualNeeded.Last);
  BasicTable.InvalidateRows(FVirtualNeeded.First, FVirtualNeeded.Last);
end;

procedure TMainForm.MakeTableVirtual;
begin
  FVirtualLoaded := TCWSFMXIndexRanges.Create;
  FVirtualTimer := TTimer.Create(Self);
  FVirtualTimer.Enabled := False;
  FVirtualTimer.Interval := 400;
  FVirtualTimer.OnTimer := VirtualTimerTick;
  BasicTable.VirtualMode := True;
  BasicTable.RowCount := 1000000;
  BasicTable.OnGetCellText := VirtualTableGetCellText;
  BasicTable.OnRangeNeeded := VirtualTableRangeNeeded;
  // The sample data has one order, and no rows to put back after "Empty".
  BasicTable.CanUserSortColumns := False;
  TableEmptyCheck.Enabled := False;
  TableDeleteSelButton.Enabled := False;
end;

procedure TMainForm.ApplyTableSwitches;
var
  Value: string;
begin
  TableModeComboChange(nil);
  DBTableModeComboChange(nil);
  TableOutputLabel.Text := 'Output: -';
  // -tableview opens the page; -tvvirtual gives the basic table 1,000,000
  // virtual rows (VirtualMode), -tvscroll N scrolls it to row N.
  if FindCmdLineSwitch('tableview') then
    SelectPage(dpTableView);
  if FindCmdLineSwitch('tvvirtual') then
    MakeTableVirtual;
  if FindCmdLineSwitch('tvscroll', Value, True, [clstValueNextParam, clstValueAppended]) then
    BasicTable.ScrollToRow(StrToIntDef(Value, 0));
  if FindCmdLineSwitch('tvalt') then
    TableAltCheck.Checked := True;
  if FindCmdLineSwitch('tvfrozen') then
    TableFrozenCheck.Checked := True;
  if FindCmdLineSwitch('tvcompact') then
    TableCompactCheck.Checked := True;
  if FindCmdLineSwitch('tvnogrid') then
    TableNoGridCheck.Checked := True;
  if FindCmdLineSwitch('tvempty') then
    TableEmptyCheck.Checked := True;
  if FindCmdLineSwitch('tvhovercolor') then
    TableHoverCheck.Checked := True;
  if FindCmdLineSwitch('tvstyles') then
    TableStyleCheck.Checked := True;
  if FindCmdLineSwitch('tvautofit') then
    TableAutoFitCheck.Checked := True;
  if FindCmdLineSwitch('tvextended') then begin
    TableModeCombo.ItemIndex := Ord(tsmExtended);
    BasicTable.SelectRange(1, 3);
    BasicTable.SelectRange(5, 5, True);
  end;
  if FindCmdLineSwitch('tvselcells') then begin
    TableModeCombo.ItemIndex := ModeCells;
    BasicTable.SelectCells(1, 1, 3, 3);
  end;
  if FindCmdLineSwitch('tvcells') then
    SelectPage(dpTableCells);
  if FindCmdLineSwitch('tvcellcolors') then
    CellsColorCheck.Checked := True;
  if FindCmdLineSwitch('tvcellcompact') then
    CellsCompactCheck.Checked := True;
  if FindCmdLineSwitch('tvcellbtnstyles') then begin
    KindsTable.Columns[5].Buttons[0].Style := tbsStandard;
    KindsTable.Columns[5].Buttons[1].Style := tbsAccent;
  end;
  if FindCmdLineSwitch('tvcellshot', Value, True, [clstValueNextParam, clstValueAppended]) then
    FShotPath := Value;
  if FindCmdLineSwitch('tvlookupopen', Value, True, [clstValueNextParam, clstValueAppended]) then
    OpenKindsLookup(StrToIntDef(Value, 0));
  if FindCmdLineSwitch('tvcelledit') then
    CellsEditCheck.Checked := True;
  if FindCmdLineSwitch('tvcellfav') then
    FFavorites := '|Jan Kowalski||Maria (HR)|';
  if FindCmdLineSwitch('tvcellhover', Value, True, [clstValueNextParam, clstValueAppended]) then
    HoverKindsButton(StrToIntDef(Value, 0));
  if FindCmdLineSwitch('tvstarhover', Value, True, [clstValueNextParam, clstValueAppended]) then
    HoverKindsButton(StrToIntDef(Value, 0), 2, 88); // over the fourth star
  if FindCmdLineSwitch('tvcellselect', Value, True, [clstValueNextParam, clstValueAppended]) then
    KindsTable.SelectedIndex := StrToIntDef(Value, -1);
  // Pointer over a row without moving the real mouse; X,Y in the table.
  if FindCmdLineSwitch('tvhover', Value, True, [clstValueNextParam, clstValueAppended]) and (Pos(',', Value) > 0) then
    TTableAccess(BasicTable)
        .MouseMove(
            [],
            StrToFloatDef(Copy(Value, 1, Pos(',', Value) - 1), 0),
            StrToFloatDef(Copy(Value, Pos(',', Value) + 1, MaxInt), 0));
  if FindCmdLineSwitch('tvselect', Value, True, [clstValueNextParam, clstValueAppended]) then
    BasicTable.SelectedIndex := StrToIntDef(Value, -1);
  if FindCmdLineSwitch('tvsort', Value, True, [clstValueNextParam, clstValueAppended])
      and (StrToIntDef(Value, -1) >= 0)
      and (StrToIntDef(Value, -1) < BasicTable.Columns.Count) then
    BasicTable.SortBy(BasicTable.Columns[StrToInt(Value)], tsdAscending);
  if FindCmdLineSwitch('tvfocus') then
    TThread.ForceQueue(
        nil,
        procedure
        var
          Key: Word;
          KeyChar: WideChar;
        begin
          // Keyboard focus (focus rectangle) and one row down.
          BasicTable.SetFocus;
          Key := vkDown;
          KeyChar := #0;
          TTableAccess(BasicTable).KeyDown(Key, KeyChar, []);
        end,
        300
    );
  // Editing on, the editor open on Name of the second row.
  if FindCmdLineSwitch('tvedit') then begin
    TableEditCheck.Checked := True;
    TThread.ForceQueue(nil, procedure begin BasicTable.EditCell(1, 1); end, 300);
  end;
  if FindCmdLineSwitch('dbtableview') then
    SelectPage(dpDBTableView);
  if FindCmdLineSwitch('dbedit') then begin
    DBTableEditCheck.Checked := True;
    TThread.ForceQueue(nil, procedure begin DBTable.EditCell(1, DBTable.CurrentIndex); end, 300);
  end;
  if FindCmdLineSwitch('dbrecno', Value, True, [clstValueNextParam, clstValueAppended]) then
    DemoMemTable.RecNo := StrToIntDef(Value, 1);
  if FindCmdLineSwitch('dbclosed') then
    DBTableActiveCheck.Checked := False;
  if FindCmdLineSwitch('dbautofit') then
    DBTableAutoFitCheck.Checked := True;
  if FindCmdLineSwitch('dbextended') then begin
    DBTableModeCombo.ItemIndex := Ord(tsmExtended);
    DBTable.SelectAll;
  end;
  if FindCmdLineSwitch('dbselcells') then begin
    DBTableModeCombo.ItemIndex := ModeCells;
    DBTable.SelectCells(1, 1, 2, 4);
  end;
  if FindCmdLineSwitch('dbfocus') then
    TThread.ForceQueue(
        nil,
        procedure
        var
          Key: Word;
          KeyChar: WideChar;
        begin
          DBTable.SetFocus;
          Key := vkDown;
          KeyChar := #0;
          TTableAccess(DBTable).KeyDown(Key, KeyChar, []);
        end,
        300
    );
end;

{ Slider page }

type
  TSliderAccess = class(TCWSFMXSlider);

procedure TMainForm.SliderChange(Sender: TObject);
var
  S: TCWSFMXSlider;
  Name: string;
begin
  S := TCWSFMXSlider(Sender);
  if S.Header <> '' then
    Name := S.Header
  else
    Name := S.Name;
  SliderOutputLabel.Text := Format('Output: %s = %s', [Name, FloatToStr(S.Value)]);
end;

procedure TMainForm.DisableSliderCheckChange(Sender: TObject);
var
  Off: Boolean;
begin
  Off := DisableSliderCheck.IsChecked;
  SimpleSlider.Enabled := not Off;
  RangeSlider.Enabled := not Off;
  TickSlider.Enabled := not Off;
  VerticalSlider.Enabled := not Off;
  AccentSlider.Enabled := not Off;
end;

procedure TMainForm.ApplySliderSwitches;
var
  Value: string;
  N: Integer;
  Sliders: array[0..4] of TCWSFMXSlider;
begin
  Sliders[0] := SimpleSlider;
  Sliders[1] := RangeSlider;
  Sliders[2] := TickSlider;
  Sliders[3] := VerticalSlider;
  Sliders[4] := AccentSlider;
  if FindCmdLineSwitch('slider') then
    SelectPage(dpSlider);
  if FindCmdLineSwitch('slddisabled') then
    DisableSliderCheck.IsChecked := True;
  if FindCmdLineSwitch('sldnoanim') then
    for N := 0 to High(Sliders) do
      Sliders[N].Animations := False;
  // -slddragout: press on SimpleSlider, drag out to the right, release there,
  // move back over the slider with no button (through the form, as the mouse).
  if FindCmdLineSwitch('slddragout') then
    TThread.ForceQueue(nil,
      procedure
      var
        P: TPointF;
        Y: Single;
      begin
        P := SimpleSlider.LocalToAbsolute(TPointF.Create(0, SimpleSlider.Height / 2));
        Y := P.Y;
        MouseMove([], P.X + 30, Y);
        MouseDown(TMouseButton.mbLeft, [ssLeft], P.X + 30, Y);
        MouseMove([ssLeft], P.X + 120, Y);
        MouseMove([ssLeft], P.X + SimpleSlider.Width + 150, Y);
        MouseUp(TMouseButton.mbLeft, [], P.X + SimpleSlider.Width + 150, Y);
        MouseMove([], P.X + 100, Y);
        MouseMove([], P.X + 50, Y);
      end, 500);
  if FindCmdLineSwitch('sldfocus') then
    TThread.ForceQueue(nil, procedure begin SimpleSlider.SetFocus; end, 300);
  // Screenshot tests: pointer over / pressed without moving the real mouse.
  if FindCmdLineSwitch('sldhover', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToInt(Value, N)
      and (N in [0..4]) then
    TSliderAccess(Sliders[N]).DoMouseEnter;
  if FindCmdLineSwitch('sldpress', Value, True, [clstValueNextParam, clstValueAppended])
      and TryStrToInt(Value, N)
      and (N in [0..4]) then
  begin
    TSliderAccess(Sliders[N]).DoMouseEnter;
    TSliderAccess(Sliders[N])
        .MouseDown(
            TMouseButton.mbLeft,
            [ssLeft],
            TSliderAccess(Sliders[N]).ThumbCenter(Sliders[N].Value).X,
            TSliderAccess(Sliders[N]).ThumbCenter(Sliders[N].Value).Y);
  end;
end;

{ Settings page }

type
  TSettingsCardAccess = class(TCWSFMXSettingsCard);
  TSettingsExpanderAccess = class(TCWSFMXSettingsExpander);

procedure TMainForm.SettingsExpandedChanged(Sender: TObject);
var
  E: TCWSFMXSettingsExpander;
begin
  E := TCWSFMXSettingsExpander(Sender);
  if E.IsExpanded then
    SettingsOutputLabel.Text := 'Output: ' + E.Header + ' expanded'
  else
    SettingsOutputLabel.Text := 'Output: ' + E.Header + ' collapsed';
end;

procedure TMainForm.SettingsButtonClick(Sender: TObject);
begin
  SettingsOutputLabel.Text := 'Output: Detect clicked';
end;

procedure TMainForm.SettingsSwitchChange(Sender: TObject);
begin
  if NightLightSwitch.IsOn then
    SettingsOutputLabel.Text := 'Output: Night light on'
  else
    SettingsOutputLabel.Text := 'Output: Night light off';
end;

procedure TMainForm.SettingsSliderChange(Sender: TObject);
begin
  SettingsOutputLabel.Text := Format('Output: Brightness %s', [FloatToStr(BrightnessSlider.Value)]);
end;

procedure TMainForm.SettingsCardClick(Sender: TObject);
begin
  SettingsOutputLabel.Text := 'Output: ' + TCWSFMXSettingsCard(Sender).Header + ' clicked';
end;

procedure TMainForm.ApplySettingsSwitches;
begin
  if FindCmdLineSwitch('settings') then
    SelectPage(dpSettings);
  if FindCmdLineSwitch('setcollapse') then
    DisplaysExpander.IsExpanded := False;
  if FindCmdLineSwitch('setexpand2') then
    BrightnessExpander.IsExpanded := True;
  if FindCmdLineSwitch('setnoanim') then begin
    DisplaysExpander.Animations := False;
    BrightnessExpander.Animations := False;
  end;
  if FindCmdLineSwitch('setfocus') then
    TThread.ForceQueue(nil, procedure begin DisplaysExpander.SetFocus; end, 300);
  // Screenshot tests: pointer over without moving the real mouse.
  if FindCmdLineSwitch('setcardhover') then
    TSettingsCardAccess(AdvancedCard).DoMouseEnter;
  if FindCmdLineSwitch('setheaderhover') then
    TSettingsExpanderAccess(DisplaysExpander).MouseMove([], 100, 20);
  if FindCmdLineSwitch('setnarrow') then
    Width := 700;
  // Animation test: expands the collapsed Displays expander 2 s after start.
  if FindCmdLineSwitch('setanim') then begin
    DisplaysExpander.IsExpanded := False;
    TThread.ForceQueue(nil, procedure begin DisplaysExpander.IsExpanded := True; end, 2000);
  end;
end;

{ RadioButton page }

type
  TRadioButtonsAccess = class(TCWSFMXRadioButtons);
  TRadioButtonAccess = class(TCWSFMXRadioButton);

procedure TMainForm.RadioButtonChange(Sender: TObject);
var
  B: TCWSFMXRadioButton;
begin
  B := TCWSFMXRadioButton(Sender);
  if B.Checked then
    RadioOutputLabel.Text := Format('Output: %s checked (group %s)', [B.Text, B.GroupName]);
end;

procedure TMainForm.RadioButtonsChange(Sender: TObject);
var
  G: TCWSFMXRadioButtons;
begin
  G := TCWSFMXRadioButtons(Sender);
  if G.ItemIndex >= 0 then
    RadioOutputLabel.Text := Format('Output: %s = %s (ItemIndex %d)', [G.Header, G.Items[G.ItemIndex], G.ItemIndex])
  else
    RadioOutputLabel.Text := Format('Output: %s = none', [G.Header]);
end;

procedure TMainForm.DisableRadioCheckChange(Sender: TObject);
var
  Off: Boolean;
begin
  Off := DisableRadioCheck.Checked;
  OptionsRadio.Enabled := not Off;
  ColorsRadio.Enabled := not Off;
  RadioA.Enabled := not Off;
  RadioB.Enabled := not Off;
  RadioC.Enabled := not Off;
end;

procedure TMainForm.ApplyRadioSwitches;
var
  Value: string;
begin
  // Height test: text boxes taller than the WinUI 32 px at run time.
  if FindCmdLineSwitch('tbtall') then begin
    SelectPage(dpTextBox);
    FilledTextBox.Height := 48;
    HeaderTextBox.Height := HeaderTextBox.Height + 16;
    SimpleTextBox.Height := 24;
  end;
  if FindCmdLineSwitch('radio') then
    SelectPage(dpRadio);
  if FindCmdLineSwitch('raddisabled') then
    DisableRadioCheck.Checked := True;
  if FindCmdLineSwitch('radnoanim') then begin
    OptionsRadio.Animations := False;
    ColorsRadio.Animations := False;
    RadioA.Animations := False;
    RadioB.Animations := False;
    RadioC.Animations := False;
  end;
  // Screenshot tests: keyboard focus on the first group, pointer over / pressed
  // without the real mouse.
  if FindCmdLineSwitch('radfocus') then
    TThread.ForceQueue(nil, procedure begin OptionsRadio.SetFocus; end, 300);
  if FindCmdLineSwitch('radhover', Value) then
    TThread.ForceQueue(
        nil,
        procedure
        var
          R: TRectF;
        begin
          R := TRadioButtonsAccess(OptionsRadio).ItemRect(StrToIntDef(Value, 0));
          TRadioButtonsAccess(OptionsRadio).MouseMove([], R.Left + 10, R.Top + 16);
          TRadioButtonAccess(RadioB).DoMouseEnter;
        end,
        300
    );
  if FindCmdLineSwitch('radpress', Value) then
    TThread.ForceQueue(
        nil,
        procedure
        var
          R: TRectF;
        begin
          R := TRadioButtonsAccess(OptionsRadio).ItemRect(StrToIntDef(Value, 0));
          TRadioButtonsAccess(OptionsRadio).MouseDown(TMouseButton.mbLeft, [], R.Left + 10, R.Top + 16);
          TRadioButtonsAccess(OptionsRadio).MouseMove([], R.Left + 10, R.Top + 16);
          TRadioButtonAccess(RadioA).MouseDown(TMouseButton.mbLeft, [], 10, 16);
        end,
        300
    );
end;

{ ProgressBar / ProgressRing page }

procedure TMainForm.BarStateChange(Sender: TObject);
var
  G: TCWSFMXRadioButtons;
  Bar: TCWSFMXProgressBar;
begin
  G := TCWSFMXRadioButtons(Sender);
  if G = BusyBarState then
    Bar := BusyBar
  else
    Bar := ValueBar;
  Bar.ShowPaused := G.ItemIndex = 1;
  Bar.ShowError := G.ItemIndex = 2;
  ProgressOutputLabel.Text := Format('Output: %s %s', [Bar.Name, G.Items[Max(0, G.ItemIndex)]]);
end;

procedure TMainForm.ProgressValueChange(Sender: TObject);
begin
  ValueBar.Value := ProgressValueSlider.Value;
  ValueRing.Value := ProgressValueSlider.Value;
  TrackRing.Value := ProgressValueSlider.Value;
  ProgressOutputLabel.Text := Format('Output: Value %s', [FloatToStr(ProgressValueSlider.Value)]);
end;

procedure TMainForm.ProgressDropTimer(Sender: TObject);
begin
  TTimer(Sender).Enabled := False;
  ProgressValueSlider.Value := TTimer(Sender).Tag;
end;

procedure TMainForm.BusyRingSwitchChange(Sender: TObject);
begin
  BusyRing.IsActive := BusyRingSwitch.IsOn;
  SmallRing.IsActive := BusyRingSwitch.IsOn;
end;

procedure TMainForm.ApplyProgressSwitches;
var
  Value: string;
begin
  if FindCmdLineSwitch('progress') then
    SelectPage(dpProgress);
  if FindCmdLineSwitch('prgvalue', Value) then
    ProgressValueSlider.Value := StrToFloatDef(Value, 0);
  if FindCmdLineSwitch('prgpaused') then begin
    BusyBarState.ItemIndex := 1;
    ValueBarState.ItemIndex := 1;
  end;
  if FindCmdLineSwitch('prgerror') then begin
    BusyBarState.ItemIndex := 2;
    ValueBarState.ItemIndex := 2;
  end;
  // -prgdrop N: two seconds after start the slider jumps to N (records the
  // indicator sliding down).
  if FindCmdLineSwitch('prgdrop', Value) then
    with TTimer.Create(Self) do begin
      Interval := 2000;
      Tag := StrToIntDef(Value, 0);
      OnTimer := ProgressDropTimer;
    end;
  // Still frames for pixel comparisons.
  if FindCmdLineSwitch('prgnoanim') then begin
    BusyBar.Animations := False;
    ValueBar.Animations := False;
    BusyRing.Animations := False;
    SmallRing.Animations := False;
    ValueRing.Animations := False;
    TrackRing.Animations := False;
  end;
end;

{ ToggleButton / HyperlinkButton page }


procedure TMainForm.ToggleButtonChange(Sender: TObject);
const
  StateNames: array[TCWSFMXCheckState] of string = ('Off', 'On', 'Indeterminate');
var
  B: TCWSFMXToggleButton;
begin
  B := TCWSFMXToggleButton(Sender);
  ToggleLinkOutputLabel.Text := Format('Output: %s %s', [B.Name, StateNames[B.State]]);
end;

procedure TMainForm.DisableToggleCheckChange(Sender: TObject);
begin
  SimpleToggle.Enabled := not DisableToggleCheck.Checked;
end;

procedure TMainForm.DisableLinkCheckChange(Sender: TObject);
begin
  UriLink.Enabled := not DisableLinkCheck.Checked;
end;

procedure TMainForm.HyperlinkClick(Sender: TObject);
begin
  if Sender = ClickLink then
    SelectPage(dpProgress)
  else
    ToggleLinkOutputLabel.Text := 'Output: opening ' + UriLink.NavigateUri;
end;

procedure TMainForm.ApplyToggleLinkSwitches;
var
  Value: string;
begin
  if FindCmdLineSwitch('togglelink') then
    SelectPage(dpToggleLink);
  if FindCmdLineSwitch('tglon') then
    SimpleToggle.Checked := True;
  if FindCmdLineSwitch('tglgray') then
    ThreeStateToggle.State := ccsGrayed;
  if FindCmdLineSwitch('tgldisabled') then begin
    DisableToggleCheck.Checked := True;
    DisableLinkCheck.Checked := True;
  end;
  // Screenshot tests without the real mouse: 1 = the toggle, 2 = the link.
  if FindCmdLineSwitch('tglhover', Value) then
    TThread.ForceQueue(
        nil,
        procedure
        begin
          if Value = '2' then
            TButtonAccess(UriLink).DoMouseEnter
          else
            TButtonAccess(SimpleToggle).DoMouseEnter;
        end,
        300
    );
  if FindCmdLineSwitch('tglpress', Value) then
    TThread.ForceQueue(
        nil,
        procedure
        begin
          if Value = '2' then
          begin
            TButtonAccess(UriLink).DoMouseEnter;
            TButtonAccess(UriLink).MouseDown(TMouseButton.mbLeft, [], 10, 10);
          end
          else
          begin
            TButtonAccess(SimpleToggle).DoMouseEnter;
            TButtonAccess(SimpleToggle).MouseDown(TMouseButton.mbLeft, [], 10, 10);
          end;
        end,
        300
    );
end;

{ SplitButton page }

type
  TSplitAccess = class(TCWSFMXSplitButton);

procedure TMainForm.ColorSplitClick(Sender: TObject);
begin
  SplitOutputLabel.Text := Format('Output: applied color #%.6x', [ColorSwatch.Fill.Color and $FFFFFF]);
end;

procedure TMainForm.ColorMenuItemClick(Sender: TObject);
begin
  if Sender = ColorRed then
    ColorSwatch.Fill.Color := $FFE81123
  else if Sender = ColorOrange then
    ColorSwatch.Fill.Color := $FFF7630C
  else if Sender = ColorBlue then
    ColorSwatch.Fill.Color := $FF0078D4
  else
    ColorSwatch.Fill.Color := $FF008000;
  SplitOutputLabel.Text := 'Output: color ' + TMenuItem(Sender).Text;
end;

procedure TMainForm.ListMenuItemClick(Sender: TObject);
begin
  SplitOutputLabel.Text := 'Output: list style ' + TMenuItem(Sender).Text;
end;

procedure TMainForm.ToggleSplitChange(Sender: TObject);
const
  OnOff: array[Boolean] of string = ('Off', 'On');
begin
  SplitOutputLabel.Text := Format('Output: %s %s', [TComponent(Sender).Name,
    OnOff[TCWSFMXToggleSplitButton(Sender).Checked]]);
end;

procedure TMainForm.DisableSplitCheckChange(Sender: TObject);
begin
  ColorSplit.Enabled := not DisableSplitCheck.Checked;
  SwatchSplit.Enabled := not DisableSplitCheck.Checked;
  IconSplit.Enabled := not DisableSplitCheck.Checked;
  TextGridSplit.Enabled := not DisableSplitCheck.Checked;
  ListToggleSplit.Enabled := not DisableSplitCheck.Checked;
  TextToggleSplit.Enabled := not DisableSplitCheck.Checked;
end;

procedure TMainForm.GridSplitItemClick(Sender: TObject; const AIndex: Integer);
var
  Button: TCWSFMXSplitButton;
begin
  Button := Sender as TCWSFMXSplitButton;
  SplitOutputLabel.Text := Format('Output: %s chose %s (%d)', [Button.Name, Button.GridItems[AIndex].Text, AIndex]);
end;

procedure TMainForm.ApplySplitSwitches;
var
  Value: string;
  Target: TCWSFMXSplitButton;
  GridTarget: TCWSFMXSplitButton;
begin
  if FindCmdLineSwitch('split') then
    SelectPage(dpSplit);
  if FindCmdLineSwitch('splitchecked') then
    ListToggleSplit.Checked := True;
  if FindCmdLineSwitch('splitdisabled') then
    DisableSplitCheck.Checked := True;
  if FindCmdLineSwitch('splitfocus') then
    TThread.ForceQueue(nil, procedure begin ColorSplit.SetFocus; end, 300);
  if FindCmdLineSwitch('splitopen') then
    TThread.ForceQueue(nil, procedure begin ColorSplit.DropDown(False); end, 500);
  // -splitgrid N opens the grid of SwatchSplit (1), IconSplit (2) or TextGridSplit (3);
  // -splitgridkbd opens it as from the keyboard (focus ring).
  if FindCmdLineSwitch('splitgrid', Value) then
  begin
    if Value = '2' then
      GridTarget := IconSplit
    else if Value = '3' then
      GridTarget := TextGridSplit
    else if Value = '4' then
      GridTarget := ListToggleSplit
    else
      GridTarget := SwatchSplit;
    TThread.ForceQueue(nil, procedure begin GridTarget.SetFocus; GridTarget.DropDown(FindCmdLineSwitch('splitgridkbd')); end, 500);
  end;
  { Screenshot tests without the real mouse: -splitpress P (1 primary,
    2 secondary) of -splittarget T (1 ColorSplit, 2 ListToggleSplit,
    3 TextToggleSplit). }
  Target := ColorSplit;
  if FindCmdLineSwitch('splittarget', Value) then
    if Value = '2' then
      Target := ListToggleSplit
    else if Value = '3' then
      Target := TextToggleSplit;
  if FindCmdLineSwitch('splitpress', Value) then
    TThread.ForceQueue(
        nil,
        procedure
        var
          X: Single;
        begin
          if Value = '2' then
            X := Target.Width - 10
          else
            X := 10;
          TSplitAccess(Target).DoMouseEnter;
          TSplitAccess(Target).MouseDown(TMouseButton.mbLeft, [ssLeft], X, 10);
        end,
        300
    );
end;

{ Rounded content corner of ShellNav }

procedure TMainForm.ApplyClipSwitches;
var
  Value: string;
  ScrollY: Single;
  Box: TRectangle;
begin
  // -navsize WxH: client size in pixels (may be larger than the screen, for 4K tests).
  if FindCmdLineSwitch('navsize', Value) and (Pos('x', Value) > 0) then
  begin
    SetBounds(0, 0, Round(StrToIntDef(Copy(Value, 1, Pos('x', Value) - 1), Width) / Handle.Scale),
      Round(StrToIntDef(Copy(Value, Pos('x', Value) + 1, MaxInt), Height) / Handle.Scale));
  end;
  // -navclipoff: the content corner is not clipped (comparison).
  if FindCmdLineSwitch('navclipoff') then
    CWSFMX.WinUI.RoundedClip.CWSFMXRoundedClipEnabled := False;
  // -navscroll N: scrolls the window page by N, so it passes under the corner.
  if FindCmdLineSwitch('navscroll', Value) then
  begin
    ScrollY := StrToFloatDef(Value, 0);
    SelectPage(dpWindow);
    TThread.ForceQueue(nil, procedure begin WindowPage.ViewportPosition := TPointF.Create(0, ScrollY); end, 1500);
  end;
  // -navcliptest: a red square in the top-left corner of the content.
  // -navcliptest scroll: the square is in the scrolled window page, 100 px down.
  if FindCmdLineSwitch('navcliptest', Value) then
  begin
    Box := TRectangle.Create(Self);
    Box.Fill.Color := TAlphaColors.Red;
    Box.Stroke.Kind := TBrushKind.None;
    Box.SetBounds(0, 0, 80, 80);
    Box.HitTest := False;
    if Value = 'scroll' then
    begin
      SelectPage(dpWindow);
      Box.Position.Y := 100;
      WindowPage.AddObject(Box);
    end
    else
      ShellNav.Content.AddObject(Box);
  end;
  // -shellmode left|compact|minimal: display mode of the demo shell.
  if FindCmdLineSwitch('shellmode', Value) then
  begin
    if SameText(Value, 'left') then
      ShellNav.PaneDisplayMode := npdLeft
    else if SameText(Value, 'compact') then
      ShellNav.PaneDisplayMode := npdLeftCompact
    else if SameText(Value, 'minimal') then
      ShellNav.PaneDisplayMode := npdLeftMinimal;
  end;
  { -paneperf FILE: logs every paint of the window from each -panesteps
    request to the end of the pane animation (time, ms, progress, pane width).
    -panesteps 0,1,0,1: closes (0) / opens (1) the shell pane, the first step
    1.5 s after the start, then every -panegap ms (default 1000). }
  if FindCmdLineSwitch('paneperf', Value) then
  begin
    FPaneFile := Value;
    FPaneLog := TStringList.Create;
  end;
  if FindCmdLineSwitch('panesteps', Value) then
  begin
    var PaneGap := 1000;
    var GapText: string;
    if FindCmdLineSwitch('panegap', GapText) then
      PaneGap := StrToIntDef(GapText, 1000);
    var N := 0;
    for var I := 1 to Length(Value) do
      if CharInSet(Value[I], ['0', '1']) then
      begin
        TThread.ForceQueue(nil, PaneStep(Value[I] = '1'), 1500 + PaneGap * N);
        Inc(N);
      end;
  end;
  { -navperf FILE: paints the whole window N times with the clip on and off
    (alternating blocks) and writes the average times to FILE. }
  if FindCmdLineSwitch('navperf', Value) then
    TThread.ForceQueue(nil,
      procedure
      const
        Blocks = 10;
        PerBlock = 30;
      var
        Wnd: NativeUInt;
        Watch: TStopwatch;
        I, B: Integer;
        Times: array[0..2] of Double;
        M: Integer;
        Log: TStringList;
      begin
        Wnd := FormToHWND(Self);
        // 0 = FMX layer clips (as before), 1 = fast + rounded corner, 2 = fast, square.
        for M := 0 to 2 do
          Times[M] := 0;
        for B := 0 to Blocks * 3 - 1 do
        begin
          M := B mod 3;
          CWSFMX.WinUI.RoundedClip.CWSFMXFastClipEnabled := M <> 0;
          CWSFMX.WinUI.RoundedClip.CWSFMXRoundedClipEnabled := M = 1;
          Watch := TStopwatch.StartNew;
          for I := 1 to PerBlock do
          begin
            WinInvalidateRect(Wnd, nil, False);
            WinUpdateWindow(Wnd);
          end;
          Times[M] := Times[M] + Watch.Elapsed.TotalMilliseconds;
        end;
        CWSFMX.WinUI.RoundedClip.CWSFMXRoundedClipEnabled := True;
        CWSFMX.WinUI.RoundedClip.CWSFMXFastClipEnabled := True;
        Log := TStringList.Create;
        try
          Log.Add(Format('frames per mode: %d', [Blocks * PerBlock]));
          Log.Add(Format('client: %d x %d px, content: %d x %d px', [Round(ClientWidth * Handle.Scale),
            Round(ClientHeight * Handle.Scale), Round(ShellNav.Content.Width * Handle.Scale),
            Round(ShellNav.Content.Height * Handle.Scale)]));
          for M := 0 to 2 do
            Log.Add(Format('mode %d: %.3f ms/frame', [M, Times[M] / (Blocks * PerBlock)]));
          Log.SaveToFile(Value);
        finally
          Log.Free;
        end;
      end, 1500);
end;

function TMainForm.PaneStep(const AOpen: Boolean): TThreadProcedure;
const
  StepNames: array[Boolean] of string = ('close', 'open');
begin
  Result :=
    procedure
    begin
      if FPaneLog <> nil then
      begin
        FPaneReq := TStopwatch.GetTimeStamp;
        FPaneLast := FPaneReq;
        FPaneLogging := True;
        FPaneLog.Add(Format('REQ %s mode %d client %dx%d px', [StepNames[AOpen],
          Ord(ShellNav.DisplayMode), Round(ClientWidth * Handle.Scale), Round(ClientHeight * Handle.Scale)]));
      end;
      if AOpen then
        ShellNav.OpenPane
      else
        ShellNav.ClosePane;
    end;
end;

procedure TMainForm.PaintRects(const UpdateRects: array of TRectF);
var
  T0, T1: Int64;
  Area: Single;
  R: TRectF;
begin
  if not FPaneLogging then
  begin
    inherited;
    Exit;
  end;
  Area := 0;
  for R in UpdateRects do
    Area := Area + R.Width * R.Height;
  T0 := TStopwatch.GetTimeStamp;
  inherited;
  T1 := TStopwatch.GetTimeStamp;
  R := TRectF.Empty;
  if Length(UpdateRects) > 0 then
    R := UpdateRects[0];
  FPaneLog.Add(Format('t=%.1f dt=%.1f paint=%.1f p=%.4f w=%.1f rects=%d area=%.2f anim=%d r=%.0f,%.0f,%.0f,%.0f', [
    Int64(T0 - FPaneReq) * 1000 / TStopwatch.Frequency,
    Int64(T0 - FPaneLast) * 1000 / TStopwatch.Frequency,
    Int64(T1 - T0) * 1000 / TStopwatch.Frequency,
    ShellNav.PaneProgress, ShellNav.PaneControl.Width, Length(UpdateRects),
    Area / Max(1, ClientWidth * ClientHeight), Ord(ShellNav.PaneAnimating), R.Left, R.Top, R.Right, R.Bottom]));
  FPaneLast := T0;
  if not ShellNav.PaneAnimating then
    FPaneLogging := False;
end;

{ InfoBar page }

procedure TMainForm.SeverityGroupChange(Sender: TObject);
begin
  if SeverityGroup.ItemIndex >= 0 then
    SeverityInfoBar.Severity := TCWSFMXInfoBarSeverity(SeverityGroup.ItemIndex);
end;

procedure TMainForm.InfoBarOpenCheckChange(Sender: TObject);
begin
  SeverityInfoBar.IsOpen := InfoBarOpenCheck.Checked;
end;

procedure TMainForm.InfoBarClosed(Sender: TObject);
begin
  InfoBarOutputLabel.Text := 'Output: closed ' + TComponent(Sender).Name;
  if Sender = SeverityInfoBar then
    InfoBarOpenCheck.Checked := False;
end;

procedure TMainForm.InfoBarActionClick(Sender: TObject);
begin
  InfoBarOutputLabel.Text := 'Output: action ' + TComponent(Sender).Name;
end;

procedure TMainForm.ApplyInfoBarSwitches;
var
  Value: string;
  N: Integer;
begin
  if FindCmdLineSwitch('infobar') then
    SelectPage(dpInfoBar);
  if FindCmdLineSwitch('ibseverity', Value) and TryStrToInt(Value, N) and (N in [0..3]) then
    SeverityGroup.ItemIndex := N;
  if FindCmdLineSwitch('ibclosehover') then
    SeverityInfoBar.SetCloseState(True, False);
  if FindCmdLineSwitch('ibclosepress') then
    SeverityInfoBar.SetCloseState(True, True);
end;

{ RatingControl page }

procedure TMainForm.RatingValueChanged(Sender: TObject);
begin
  RatingOutputLabel.Text := 'Output: ' + FloatToStr(SimpleRating.Value);
end;

procedure TMainForm.RatingOptionChange(Sender: TObject);
begin
  SimpleRating.IsClearEnabled := ClearEnabledCheck.Checked;
  SimpleRating.HalfRating := HalfRatingCheck.Checked;
  SimpleRating.IsReadOnly := ReadOnlyCheck.Checked;
  SimpleRating.Enabled := not DisableRatingCheck.Checked;
end;

procedure TMainForm.PlaceholderSliderChange(Sender: TObject);
begin
  PlaceholderRating.PlaceholderValue := PlaceholderSlider.Value;
end;

type
  TRatingAccess = class(TCWSFMXRatingControl);

procedure TMainForm.ApplyRatingSwitches;
var
  Value: string;
  N: Double;
begin
  if FindCmdLineSwitch('rating') then
    SelectPage(dpRating);
  if FindCmdLineSwitch('ratinghalf') then
    HalfRatingCheck.Checked := True;
  if FindCmdLineSwitch('ratingvalue', Value) and TryStrToFloat(Value, N, TFormatSettings.Invariant) then
    SimpleRating.Value := N;
  if FindCmdLineSwitch('ratinghover', Value) and TryStrToFloat(Value, N, TFormatSettings.Invariant) then
    SimpleRating.SimulatePointer(N);
  if FindCmdLineSwitch('ratingplaceholder', Value) and TryStrToFloat(Value, N, TFormatSettings.Invariant) then
    PlaceholderSlider.Value := N;
  // -ratingclick X: press and release the left button at X (test of the hit zones).
  if FindCmdLineSwitch('ratingclick', Value) and TryStrToFloat(Value, N, TFormatSettings.Invariant) then
  begin
    TRatingAccess(SimpleRating).MouseDown(TMouseButton.mbLeft, [ssLeft], N, 8);
    TRatingAccess(SimpleRating).MouseUp(TMouseButton.mbLeft, [], N, 8);
  end;
  if FindCmdLineSwitch('ratingdisabled') then
    DisableRatingCheck.Checked := True;
  if FindCmdLineSwitch('ratingfocus') then
  begin
    SimpleRating.SetFocus;
    TRatingAccess(SimpleRating).DoEnter;
  end;
end;

{ NumberBox page }

procedure TMainForm.NumberBoxValueChanged(Sender: TObject);
begin
  NumberBoxOutputLabel.Text := 'Output: ' + TComponent(Sender).Name + ' = ' +
    FloatToStr(TCWSFMXNumberBox(Sender).Value);
end;

procedure TMainForm.SpinModeGroupChange(Sender: TObject);
begin
  if SpinModeGroup.ItemIndex = 0 then
    SpinNumberBox.SpinButtonPlacementMode := nbsInline
  else
    SpinNumberBox.SpinButtonPlacementMode := nbsHidden;
end;

procedure TMainForm.ApplyNumberBoxSwitches;
var
  Value: string;
begin
  if FindCmdLineSwitch('numberbox') then
    SelectPage(dpNumberBox);
  if FindCmdLineSwitch('nbexpr', Value) then
  begin
    ExprNumberBox.Text := Value;
    ExprNumberBox.ValidateInput;
  end;
  if FindCmdLineSwitch('nbformat', Value) then
  begin
    FormatNumberBox.Text := Value;
    FormatNumberBox.ValidateInput;
  end;
  if FindCmdLineSwitch('nbuphover') then
    SpinNumberBox.SetSpinTestState(nbpUp, nbpNone);
  if FindCmdLineSwitch('nbdownpress') then
    SpinNumberBox.SetSpinTestState(nbpDown, nbpDown);
  if FindCmdLineSwitch('nbfocus') then
    SpinNumberBox.SetFocus;
end;

{ RepeatButton page }

procedure TMainForm.RepeatButtonClick(Sender: TObject);
begin
  Inc(FRepeatClicks);
  RepeatCountLabel.Text := 'Number of clicks: ' + IntToStr(FRepeatClicks);
end;

procedure TMainForm.ApplyRepeatSwitches;
begin
  if FindCmdLineSwitch('repeat') then
    SelectPage(dpRepeat);
  if FindCmdLineSwitch('repeatfocus') then
    SimpleRepeatButton.SetFocus;
end;

{ AutoSuggestBox page }

procedure TMainForm.SuggestionChosen(Sender: TObject; const AIndex: Integer);
begin
  SuggestOutputLabel.Text := 'Chosen: ' + TCWSFMXAutoSuggestBox(Sender).Suggestions[AIndex];
end;

procedure TMainForm.QuerySubmitted(Sender: TObject; const AQueryText: string; const AChosenIndex: Integer);
begin
  SuggestOutputLabel.Text := Format('Query: %s (%d)', [AQueryText, AChosenIndex]);
end;

{ ToolTip page }

procedure TMainForm.AppToolTipShow(Sender: TObject; const AControl: TControl; var AText: string;
  var APlacement: TCWSFMXToolTipPlacement; var AShow: Boolean);
begin
  if AControl = BottomToolTipButton then
    APlacement := ttpBottom
  else if AControl = RightToolTipButton then
    APlacement := ttpRight;
end;

procedure TMainForm.WinUIToolTipCheckChange(Sender: TObject);
begin
  AppToolTip.Enabled := WinUIToolTipCheck.Checked;
end;

procedure TMainForm.ApplyToolTipSwitches;
var
  Value: string;
  Target: TControl;
begin
  if FindCmdLineSwitch('tooltip') then
    SelectPage(dpToolTip);
  // -tooltipshow N: opens the tooltip of a sample (1 simple, 2 long, 3 bottom,
  // 4 right) as if the pointer rested on its middle.
  if FindCmdLineSwitch('tooltipshow', Value) then
  begin
    if Value = '2' then
      Target := LongToolTipLabel
    else if Value = '3' then
      Target := BottomToolTipButton
    else if Value = '4' then
      Target := RightToolTipButton
    else
      Target := SimpleToolTipButton;
    TThread.ForceQueue(nil,
      procedure
      begin
        AppToolTip.ShowFor(Target, TPointF.Create(Target.Width / 2, Target.Height / 2));
      end, 800);
  end;
end;

{ ProgressGauge page }

function TMainForm.Gauges: TArray<TCWSFMXProgressGauge>;
begin
  Result := [GaugeRing1, GaugeRing2, GaugeRing3, GaugeRing4, GaugeRing5, GaugeRing6,
    GaugeHalf1, GaugeHalf2, GaugeHalf3, GaugeHalf4, GaugeHalf5, GaugeHalf6];
end;

procedure TMainForm.GaugeValueChange(Sender: TObject);
var
  G: TCWSFMXProgressGauge;
begin
  for G in Gauges do
    G.Value := GaugeValueSlider.Value;
  GaugeOutputLabel.Text := Format('Output: Value %s', [FloatToStr(GaugeValueSlider.Value)]);
end;

procedure TMainForm.GaugeOptionChange(Sender: TObject);
var
  G: TCWSFMXProgressGauge;
  Kind: TCWSFMXGaugeTextKind;
  CapName: string;
begin
  case GaugeTextKind.ItemIndex of
    1: Kind := gtValue;
    2: Kind := gtValueOfMax;
    3: Kind := gtText;
    4: Kind := gtNone;
  else
    Kind := gtPercent;
  end;
  if GaugeRoundCheck.Checked then
    CapName := 'gcRound'
  else
    CapName := 'gcFlat';
  for G in Gauges do
  begin
    // GaugeRing1 / GaugeHalf1 show the WinUI defaults: round caps always.
    if (G <> GaugeRing1) and (G <> GaugeHalf1) then
    begin
      if GaugeRoundCheck.Checked then
        G.Cap := gcRound
      else
        G.Cap := gcFlat;
    end;
    // GaugeHalf3 shows a gauge without text.
    if G <> GaugeHalf3 then
    begin
      G.Text := '{value} MB';
      G.TextKind := Kind;
    end;
  end;
  GaugeOutputLabel.Text := Format('Output: TextKind %s, Cap %s',
    [GaugeTextKind.Items[Max(0, GaugeTextKind.ItemIndex)], CapName]);
end;

procedure TMainForm.ApplyGaugeSwitches;
var
  Value: string;
  G: TCWSFMXProgressGauge;
begin
  // -gauge opens the page; -gaugevalue N, -gaugetext N (TextKind index),
  // -gaugeround, -gaugenoanim.
  if FindCmdLineSwitch('gauge') then
    SelectPage(dpGauge);
  if FindCmdLineSwitch('gaugenoanim') then
    for G in Gauges do
      G.Animations := False;
  if FindCmdLineSwitch('gaugevalue', Value) then
    GaugeValueSlider.Value := StrToFloatDef(Value, 0);
  if FindCmdLineSwitch('gaugetext', Value) then
    GaugeTextKind.ItemIndex := StrToIntDef(Value, 0);
  if FindCmdLineSwitch('gaugeround') then
    GaugeRoundCheck.Checked := True;
end;

{ SectionProgress page }

function TMainForm.SectionControls: TArray<TCWSFMXSectionProgress>;
begin
  Result := [SectionBar, SectionPie, SectionCircle, SectionBars, SectionLines];
end;

procedure TMainForm.SectionOptionChange(Sender: TObject);
var
  P: TCWSFMXSectionProgress;
begin
  for P in SectionControls do begin
    P.SectionGap := SectionGapSlider.Value;
    P.StrokeSize := SectionStrokeSlider.Value;
    P.Cap := TCWSFMXSectionCap(Max(0, SectionCapButtons.ItemIndex));
    P.BorderWidth := SectionBorderSlider.Value;
    case SectionBorderCombo.ItemIndex of
      1: P.BorderColor := Palette.TextFillPrimary;
      2: P.BorderColor := TAlphaColors.Orange;
      3: P.BorderColor := TAlphaColors.Magenta;
    else
      P.BorderColor := TAlphaColors.Null;
    end;
    P.ShowValues := SectionValuesCheck.Checked;
    case SectionValueColorCombo.ItemIndex of
      1: P.ValueColor := TAlphaColors.White;
      2: P.ValueColor := TAlphaColors.Black;
      3: P.ValueColor := TAlphaColors.Red;
    else
      P.ValueColor := TAlphaColors.Null;
    end;
  end;
  // The bars and the lines have no legend of their own here.
  SectionBar.ShowLegend := SectionLegendCheck.Checked;
  SectionPie.ShowLegend := SectionLegendCheck.Checked;
  SectionCircle.ShowLegend := SectionLegendCheck.Checked;
end;

procedure TMainForm.SectionRandomButtonClick(Sender: TObject);
var
  I, V: Integer;
  P: TCWSFMXSectionProgress;
begin
  for I := 0 to SectionBar.Sections.Count - 1 do begin
    V := 5 + Random(60);
    for P in SectionControls do
      P.Sections[I].Value := V;
  end;
end;

procedure TMainForm.ApplySectionSwitches;
var
  Value: string;
begin
  // -sections opens the page; -sectionsgap N, -sectionsstroke N, -sectionscap N
  // (Cap index), -sectionsnolegend, -sectionsvalues, -sectionsvaluecolor N, -sectionsborder N (color index),
  // -sectionsborderwidth N, -sectionsrandom.
  if FindCmdLineSwitch('sections') then
    SelectPage(dpSectionProgress);
  if FindCmdLineSwitch('sectionsgap', Value) then
    SectionGapSlider.Value := StrToFloatDef(Value, 3);
  if FindCmdLineSwitch('sectionsstroke', Value) then
    SectionStrokeSlider.Value := StrToFloatDef(Value, 0);
  if FindCmdLineSwitch('sectionscap', Value) then
    SectionCapButtons.ItemIndex := StrToIntDef(Value, 0);
  if FindCmdLineSwitch('sectionsnolegend') then
    SectionLegendCheck.Checked := False;
  if FindCmdLineSwitch('sectionsborder', Value) then
    SectionBorderCombo.ItemIndex := StrToIntDef(Value, 1);
  if FindCmdLineSwitch('sectionsborderwidth', Value) then
    SectionBorderSlider.Value := StrToFloatDef(Value, 1);
  if FindCmdLineSwitch('sectionsvaluecolor', Value) then
    SectionValueColorCombo.ItemIndex := StrToIntDef(Value, 0);
  if FindCmdLineSwitch('sectionsvalues') then
    SectionValuesCheck.Checked := True;
  if FindCmdLineSwitch('sectionsrandom') then
    SectionRandomButtonClick(nil);
end;

{ TrendLabel page }

function TMainForm.TrendLabels: TArray<TCWSFMXTrendLabel>;
begin
  Result := [Trend1, Trend2, Trend3, Trend4, Trend5, Trend6, Trend7, Trend8, Trend9, Trend10, Trend11,
    Trend12, Trend13, Trend14];
end;

procedure TMainForm.TrendOptionChange(Sender: TObject);
var
  L: TCWSFMXTrendLabel;
begin
  for L in TrendLabels do
  begin
    if Sender = TrendCapsuleCheck then
      L.Capsule := TrendCapsuleCheck.Checked
    else if Sender = TrendEnabledCheck then
      L.Enabled := TrendEnabledCheck.Checked
    else if Sender = TrendCornerSlider then
      L.CornerRadius.SetAll(TrendCornerSlider.Value);
  end;
  TrendOutputLabel.Text := Format('Output: Capsule %s, Enabled %s, CornerRadius %s',
    [BoolToStr(TrendCapsuleCheck.Checked, True), BoolToStr(TrendEnabledCheck.Checked, True),
     FloatToStr(TrendCornerSlider.Value)]);
end;

procedure TMainForm.ApplyTrendSwitches;
var
  Value: string;
begin
  // -trend opens the page; -trendcapsule, -trenddisabled, -trendcorner N.
  if FindCmdLineSwitch('trend') then
    SelectPage(dpTrend);
  if FindCmdLineSwitch('trendcapsule') then
    TrendCapsuleCheck.Checked := True;
  if FindCmdLineSwitch('trenddisabled') then
    TrendEnabledCheck.Checked := False;
  if FindCmdLineSwitch('trendcorner', Value) then
    TrendCornerSlider.Value := StrToFloatDef(Value, 4);
end;

{ Panel page }

procedure TMainForm.PanelOptionChange(Sender: TObject);
var
  P: TCWSFMXPanel;
begin
  // The sliders change every panel except Panel2 (it keeps circular corners
  // for comparison; only its radius follows).
  for P in [Panel1, Panel2, Panel3, Panel4] do
  begin
    P.CornerRadius.SetAll(PanelCornerSlider.Value);
    if P <> Panel2 then
      P.CornerSmoothing := PanelSmoothSlider.Value / 100;
    P.ClipChildren := PanelClipCheck.Checked;
  end;
  if PanelShadowCheck.Checked then
  begin
    Panel3.Shadow := wpsFlyout;
    Panel4.Shadow := wpsDialog;
  end
  else
  begin
    Panel3.Shadow := wpsNone;
    Panel4.Shadow := wpsNone;
  end;
  PanelOutputLabel.Text := Format('Output: CornerRadius %s, CornerSmoothing %s, ClipChildren %s, Shadow %s',
    [FloatToStr(PanelCornerSlider.Value), FloatToStr(PanelSmoothSlider.Value / 100),
     BoolToStr(PanelClipCheck.Checked, True), BoolToStr(PanelShadowCheck.Checked, True)]);
end;

procedure TMainForm.AcrylicBlurSliderChange(Sender: TObject);
begin
  AcrylicPanel1.BlurRadius := AcrylicBlurSlider.Value;
end;

procedure TMainForm.ApplyPanelSwitches;
var
  Value: string;
begin
  // -panel opens the page; -panelcorner N, -panelsmooth N (percent),
  // -panelnoclip, -panelnoshadow, -panelblur N (the acrylic panel).
  if FindCmdLineSwitch('panel') then
    SelectPage(dpPanel);
  if FindCmdLineSwitch('panelcorner', Value) then
    PanelCornerSlider.Value := StrToFloatDef(Value, 24);
  if FindCmdLineSwitch('panelsmooth', Value) then
    PanelSmoothSlider.Value := StrToFloatDef(Value, 60);
  if FindCmdLineSwitch('panelnoclip') then
    PanelClipCheck.Checked := False;
  if FindCmdLineSwitch('panelnoshadow') then
    PanelShadowCheck.Checked := False;
  if FindCmdLineSwitch('panelblur', Value) then
    AcrylicBlurSlider.Value := StrToFloatDef(Value, 30);
end;

procedure TMainForm.ApplySuggestSwitches;
var
  Value: string;
  N: Integer;
begin
  if FindCmdLineSwitch('suggestcount', Value) and TryStrToInt(Value, N) then
    CatSuggestBox.MaxSuggestionCount := N;
  if FindCmdLineSwitch('suggest') then
    SelectPage(dpSuggest);
  if FindCmdLineSwitch('suggestfocus') then
    CatSuggestBox.SetFocus;
  if FindCmdLineSwitch('suggestfocus2') then
    ControlSuggestBox.SetFocus;
end;

{ TextBlock page }

procedure TMainForm.TextBlockOptionChange(Sender: TObject);
begin
  if TbParagraph = nil then
    Exit;
  TbParagraph.Width := Round(TbWidthSlider.Value);
  TbParagraph.MaxLines := Round(TbMaxLinesSlider.Value);
  if TbWrapCheck.Checked then
    TbParagraph.TextWrapping := twWrap
  else
    TbParagraph.TextWrapping := twNoWrap;
  if TbTrimCheck.Checked then
    TbParagraph.TextTrimming := ttCharacterEllipsis
  else
    TbParagraph.TextTrimming := ttNone;
  // Without wrapping AutoSize would make the block as wide as the text.
  TbParagraph.AutoSize := TbWrapCheck.Checked;
  if not TbWrapCheck.Checked then
  begin
    TbParagraph.Width := Round(TbWidthSlider.Value);
    TbParagraph.Height := 20;
  end;
  TbParagraph.Enabled := TbEnabledCheck.Checked;
  TbOutputLabel.Text := Format('Output: Width %d, MaxLines %d, Height %s, IsTextTrimmed %s',
    [Round(TbWidthSlider.Value), TbParagraph.MaxLines, FloatToStr(TbParagraph.Height),
     BoolToStr(TbParagraph.IsTextTrimmed, True)]);
end;

procedure TMainForm.ApplyTextBlockSwitches;
var
  Value: string;
begin
  // -textblock opens the page; -tbwidth N, -tbmaxlines N, -tbnowrap,
  // -tbnotrim, -tbdisabled, -tbfont <family>, -tbcolor <AARRGGBB hex>.
  if FindCmdLineSwitch('textblock') then
    SelectPage(dpTextBlock);
  if FindCmdLineSwitch('tbfont', Value) then
    TbParagraph.FontFamily := Value;
  if FindCmdLineSwitch('tbcolor', Value) then
    TbParagraph.TextColor := TAlphaColor(StrToUIntDef('$' + Value, TAlphaColors.Null));
  if FindCmdLineSwitch('tbwidth', Value) then
    TbWidthSlider.Value := StrToFloatDef(Value, 340);
  if FindCmdLineSwitch('tbmaxlines', Value) then
    TbMaxLinesSlider.Value := StrToFloatDef(Value, 3);
  if FindCmdLineSwitch('tbnowrap') then
    TbWrapCheck.Checked := False;
  if FindCmdLineSwitch('tbnotrim') then
    TbTrimCheck.Checked := False;
  if FindCmdLineSwitch('tbdisabled') then
    TbEnabledCheck.Checked := False;
  TextBlockOptionChange(nil);
end;

procedure TMainForm.DemoFrameNavigated(Sender: TObject; APage: TCommonCustomForm;
  AMode: TCWSFMXNavigationMode);
const
  ModeNames: array[TCWSFMXNavigationMode] of string = ('New', 'Back', 'Forward', 'Refresh');
begin
  FrStatus.Text := Format('Current page: %s (%s), back stack: %d, can go forward: %s',
    [APage.ClassName, ModeNames[AMode], DemoFrame.BackStackDepth,
     BoolToStr(DemoFrame.CanGoForward, True)]);
  LogDevices('navigated ' + APage.ClassName);
  if FPerfLog <> nil then
    FPerfLog.Add(Format('NAV %s client %dx%d px, navigated at t=%.1f', [APage.ClassName,
      Round(ClientWidth * Handle.Scale), Round(ClientHeight * Handle.Scale),
      Int64(TStopwatch.GetTimeStamp - FPerfNav) * 1000 / TStopwatch.Frequency]));
end;

procedure TMainForm.FramePerfPainting(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
begin
  FPerfPaintStart := TStopwatch.GetTimeStamp;
end;

procedure TMainForm.FramePerfPaint(Sender: TObject; Canvas: TCanvas; const ARect: TRectF);
var
  Now: Int64;
  S: string;
  I: Integer;
  C: TControl;
begin
  Now := TStopwatch.GetTimeStamp;
  S := '';
  for I := 0 to DemoFrame.ControlsCount - 1 do
  begin
    C := DemoFrame.Controls[I];
    if C.Visible then
      S := S + Format(' %s y=%.1f op=%.2f', [C.ClassName, C.Position.Y, C.Opacity]);
  end;
  FPerfLog.Add(Format('t=%.1f dt=%.1f paint=%.1f%s', [
    Int64(Now - FPerfNav) * 1000 / TStopwatch.Frequency,
    Int64(Now - FPerfLast) * 1000 / TStopwatch.Frequency,
    Int64(Now - FPerfPaintStart) * 1000 / TStopwatch.Frequency, S]));
  FPerfLast := Now;
end;

procedure TMainForm.ApplyFrameSwitches;
var
  Steps, Value: string;
  Gap: Integer;
begin
  if FindCmdLineSwitch('frameperf', Value) then
  begin
    FPerfFile := Value;
    FPerfLog := TStringList.Create;
    FPerfNav := TStopwatch.GetTimeStamp;
    FPerfLast := FPerfNav;
    DemoFrame.OnPainting := FramePerfPainting;
    DemoFrame.OnPaint := FramePerfPaint;
  end;
  { -frameinvperf FILE: ms per synchronous paint of the whole window and of
    the frame alone (DemoFrame.Repaint), 2.5 s after the start. }
  if FindCmdLineSwitch('frameinvperf', Value) then
  begin
    var InvFile := Value;
    TThread.ForceQueue(nil,
      procedure
      const
        N = 40;
      var
        Wnd: NativeUInt;
        Watch: TStopwatch;
        I: Integer;
        Log: TStringList;
        TWhole, TFrame: Double;
      begin
        Wnd := FormToHWND(Self);
        Watch := TStopwatch.StartNew;
        for I := 1 to N do
        begin
          WinInvalidateRect(Wnd, nil, False);
          WinUpdateWindow(Wnd);
        end;
        TWhole := Watch.Elapsed.TotalMilliseconds / N;
        Watch := TStopwatch.StartNew;
        for I := 1 to N do
        begin
          DemoFrame.Repaint;
          WinUpdateWindow(Wnd);
        end;
        TFrame := Watch.Elapsed.TotalMilliseconds / N;
        DemoFrame.Visible := False;
        Watch := TStopwatch.StartNew;
        for I := 1 to N do
        begin
          WinInvalidateRect(Wnd, nil, False);
          WinUpdateWindow(Wnd);
        end;
        var TNoFrame := Watch.Elapsed.TotalMilliseconds / N;
        DemoFrame.Visible := True;
        var Tiny: TRect := TRect.Create(5, 300, 6, 301);
        Watch := TStopwatch.StartNew;
        for I := 1 to N do
        begin
          WinInvalidateRect(Wnd, @Tiny, False);
          WinUpdateWindow(Wnd);
        end;
        var TTiny := Watch.Elapsed.TotalMilliseconds / N;
        // Breakdown: without the rounded corners, without the shell.
        CWSFMX.WinUI.RoundedClip.CWSFMXRoundedClipEnabled := False;
        Watch := TStopwatch.StartNew;
        for I := 1 to N do
        begin
          WinInvalidateRect(Wnd, nil, False);
          WinUpdateWindow(Wnd);
        end;
        var TNoRound := Watch.Elapsed.TotalMilliseconds / N;
        CWSFMX.WinUI.RoundedClip.CWSFMXRoundedClipEnabled := True;
        ShellNav.Visible := False;
        Watch := TStopwatch.StartNew;
        for I := 1 to N do
        begin
          WinInvalidateRect(Wnd, nil, False);
          WinUpdateWindow(Wnd);
        end;
        var TNoShell := Watch.Elapsed.TotalMilliseconds / N;
        ShellNav.Visible := True;
        Log := TStringList.Create;
        Log.Add(Format('canvas %s, GlobalUseDirect2D %s, GlobalUseGPUCanvas %s, D3D hardware %s, ' +
          'D3D support %d, quality %d', [Canvas.ClassName, BoolToStr(GlobalUseDirect2D, True),
          BoolToStr(GlobalUseGPUCanvas, True), BoolToStr(TCustomCanvasD2D.Direct3DHardware, True),
          Ord(TCustomCanvasD2D.Direct3DSupport), Ord(Quality)]));
        Log.Add(Format('whole window, frame hidden: %.2f ms/paint', [TNoFrame]));
        Log.Add(Format('1x1 px rect: %.2f ms/paint', [TTiny]));
        Log.Add(Format('whole window, no rounded clips: %.2f ms/paint', [TNoRound]));
        Log.Add(Format('whole window, ShellNav hidden (form only): %.2f ms/paint', [TNoShell]));
        try
          Log.Add(Format('client %dx%d px, frame %dx%d px', [Round(ClientWidth * Handle.Scale),
            Round(ClientHeight * Handle.Scale), Round(DemoFrame.Width * Handle.Scale),
            Round(DemoFrame.Height * Handle.Scale)]));
          Log.Add(Format('whole window: %.2f ms/paint', [TWhole]));
          Log.Add(Format('frame only:   %.2f ms/paint', [TFrame]));
          Log.SaveToFile(InvFile);
        finally
          Log.Free;
        end;
      end, 2500);
  end;
  // -framegap MS: time between the -framesteps (default 700 ms).
  Gap := 700;
  if FindCmdLineSwitch('framegap', Value) then
    Gap := StrToIntDef(Value, 700);
  // -frame opens the page; -framesteps "1,2,b,s,f" runs navigations 1.5 s
  // after the start, 700 ms apart: a digit = menu item index (0 based),
  // s = Settings, b = back, f = forward, d = Navigate(TFramePageDetails, 7)
  // from code. -framenoanim switches the transition off.
  if FindCmdLineSwitch('frame') then
    SelectPage(dpFrame);
  if FindCmdLineSwitch('framenoanim') then
    DemoFrame.Animations := False;
  if not FindCmdLineSwitch('framesteps', Steps) then
    Exit;
  // One method call per step: an inline variable captured in the loop would
  // be shared by all the anonymous methods.
  for var I := 1 to Length(Steps) do
    if Steps[I] <> ',' then
      TThread.ForceQueue(nil, FrameStep(Steps[I]), 1500 + Gap * (I div 2));
end;

function TMainForm.FrameStep(const AStep: Char): TThreadProcedure;
begin
  Result :=
    procedure
    begin
      // -frameperf: the times of the paints count from this request.
      if FPerfLog <> nil then
      begin
        FPerfNav := TStopwatch.GetTimeStamp;
        FPerfLast := FPerfNav;
        FPerfLog.Add('REQ ' + AStep);
      end;
      case AStep of
        '0'..'9':
          if Ord(AStep) - Ord('0') < FrameNav.MenuItems.Count then
            FrameNav.SelectedItem := FrameNav.MenuItems[Ord(AStep) - Ord('0')];
        's': FrameNav.SelectedItem := FrameNav.SettingsItem;
        'b': DemoFrame.GoBack;
        'f': DemoFrame.GoForward;
        'd': DemoFrame.Navigate('TFramePageDetails', 7);
      end;
    end;
end;

{ TimePicker page }

procedure TMainForm.TimePickerTimeChanged(Sender: TObject);
var
  P: TCWSFMXTimePicker;
begin
  P := Sender as TCWSFMXTimePicker;
  if P.HasTime then
    TpOutput.Text := Format('Output: %s picked %s', [P.Name, FormatDateTime('hh:nn', P.Time)])
  else
    TpOutput.Text := Format('Output: %s cleared', [P.Name]);
end;

procedure TMainForm.ApplyTimePickerSwitches;
var
  Value: string;
  Start: string;
  KeyStart: Integer;
  Target: TCWSFMXTimePicker;
  T: TDateTime;
begin
  // -timepicker opens the page. -tpwhich 0|1|2 picks the picker the other
  // switches act on (simple, increment, 24 hour). -tptime HH:MM sets its time,
  // -tp12 / -tp24 its clock, -tpdisabled, -tpfocus; -tpopen / -tpopenkbd drop
  // the flyout 600 ms after the start (from the mouse / the keyboard).
  if FindCmdLineSwitch('timepicker') then
    SelectPage(dpTimePicker);
  Target := TpSimple;
  if FindCmdLineSwitch('tpwhich', Value) then
    case StrToIntDef(Value, 0) of
      1: Target := TpIncrement;
      2: Target := Tp24;
    end;
  if FindCmdLineSwitch('tptime', Value) and TryStrToTime(Value, T) then
    Target.Time := T;
  if FindCmdLineSwitch('tp12') then
    Target.ClockIdentifier := ci12HourClock;
  if FindCmdLineSwitch('tp24') then
    Target.ClockIdentifier := ci24HourClock;
  if FindCmdLineSwitch('tpdisabled') then
    Target.Enabled := False;
  if FindCmdLineSwitch('tpfocus') then
    TThread.ForceQueue(nil, procedure begin Target.SetFocus; end, 300);
  if FindCmdLineSwitch('tpopen') then
    TThread.ForceQueue(nil, procedure begin Target.DropDown; end, 600);
  if FindCmdLineSwitch('tpopenkbd') then
    TThread.ForceQueue(nil, procedure begin Target.SetFocus; Target.DropDown(True); end, 600);
  // -tpkeys "d,d,r,u,e": keys posted to the form 1.5 s after the start, 400 ms
  // apart (u/d = Up/Down, l/r = Left/Right, t = Tab, p = Page Down, e = Enter,
  // x = Escape); the keyboard hook of the open flyout takes them.
  // -tpkeystart N moves the first key to N ms (default 1500): the form must
  // be active, or FMX has no focused control to give the keys to.
  KeyStart := 1500;
  if FindCmdLineSwitch('tpkeystart', Start) then
    KeyStart := StrToIntDef(Start, KeyStart);
  if FindCmdLineSwitch('tpkeys', Value) then
    for var I := 1 to Length(Value) do
      if Value[I] <> ',' then
        TThread.ForceQueue(nil, TimePickerKey(Value[I]), KeyStart + 400 * (I div 2));
end;

type
  TTimePickerAccess = class(TCWSFMXTimePicker);

function TMainForm.TimePickerKey(const AKey: Char): TThreadProcedure;
begin
  Result :=
    procedure
    var
      Vk: Word;
      Ch: WideChar;
    begin
      case AKey of
        'u': Vk := vkUp;
        'd': Vk := vkDown;
        'l': Vk := vkLeft;
        'r': Vk := vkRight;
        't': Vk := vkTab;
        'p': Vk := vkNext;
        'e': Vk := vkReturn;
        'x': Vk := vkEscape;
      else
        Exit;
      end;
      // Straight into the picker: posted keys never reach an inactive form.
      Ch := #0;
      TTimePickerAccess(TpSimple).KeyDown(Vk, Ch, []);
    end;
end;

{ DatePicker page }

procedure TMainForm.DpkDateChanged(Sender: TObject);
var
  P: TCWSFMXDatePicker;
begin
  P := Sender as TCWSFMXDatePicker;
  if P.HasDate then
    DpkOutput.Text := Format('Output: %s picked %s', [P.Name, FormatDateTime('yyyy-mm-dd', P.Date)])
  else
    DpkOutput.Text := Format('Output: %s cleared', [P.Name]);
end;

procedure TMainForm.ApplyDpkSwitches;
var
  Value: string;
  Start: string;
  KeyStart: Integer;
  Target: TCWSFMXDatePicker;
  FS: TFormatSettings;
  D: TDateTime;
begin
  // -dpicker opens the page. -dpkwhich 0|1|2 picks the picker the other
  // switches act on (simple, no year, range). -dpkdate yyyy-mm-dd sets its
  // date, -dpkdisabled, -dpkfocus; -dpkopen / -dpkopenkbd drop the flyout
  // 600 ms after the start (from the mouse / the keyboard). -dpkkeys and
  // -dpkkeystart work like -tpkeys on the picker chosen by -dpkwhich.
  // -dpkenus: en-US month names and column order (month, day, year), as
  // on the WinUI Gallery.
  if FindCmdLineSwitch('dpkenus') then
    FormatSettings := TFormatSettings.Create('en-US');
  if FindCmdLineSwitch('dpicker') then
    SelectPage(dpDatePicker);
  Target := DpkSimple;
  if FindCmdLineSwitch('dpkwhich', Value) then
    case StrToIntDef(Value, 0) of
      1: Target := DpkNoYear;
      2: Target := DpkRange;
    end;
  FS := TFormatSettings.Create;
  FS.DateSeparator := '-';
  FS.ShortDateFormat := 'yyyy-mm-dd';
  if FindCmdLineSwitch('dpkdate', Value) and TryStrToDate(Value, D, FS) then
    Target.Date := D;
  if FindCmdLineSwitch('dpkdisabled') then
    Target.Enabled := False;
  if FindCmdLineSwitch('dpkfocus') then
    TThread.ForceQueue(nil, procedure begin Target.SetFocus; end, 300);
  if FindCmdLineSwitch('dpkopen') then
    TThread.ForceQueue(nil, procedure begin Target.DropDown; end, 600);
  if FindCmdLineSwitch('dpkopenkbd') then
    TThread.ForceQueue(nil, procedure begin Target.SetFocus; Target.DropDown(True); end, 600);
  FDatePickerKeyTarget := Target;
  KeyStart := 1500;
  if FindCmdLineSwitch('dpkkeystart', Start) then
    KeyStart := StrToIntDef(Start, KeyStart);
  if FindCmdLineSwitch('dpkkeys', Value) then
    for var I := 1 to Length(Value) do
      if Value[I] <> ',' then
        TThread.ForceQueue(nil, DpkKey(Value[I]), KeyStart + 400 * (I div 2));
end;

type
  TDpkAccess = class(TCWSFMXDatePicker);

function TMainForm.DpkKey(const AKey: Char): TThreadProcedure;
begin
  Result :=
    procedure
    var
      Vk: Word;
      Ch: WideChar;
    begin
      case AKey of
        'u': Vk := vkUp;
        'd': Vk := vkDown;
        'l': Vk := vkLeft;
        'r': Vk := vkRight;
        't': Vk := vkTab;
        'p': Vk := vkNext;
        'e': Vk := vkReturn;
        'x': Vk := vkEscape;
      else
        Exit;
      end;
      Ch := #0;
      if FDatePickerKeyTarget <> nil then
        TDpkAccess(FDatePickerKeyTarget).KeyDown(Vk, Ch, []);
    end;
end;
procedure TMainForm.ApplyNavPillSwitches;
var
  Value: string;
  Target: Integer;
begin
  // -navpill N: 1.5 s after start select the shell page N (TDemoPage index),
  // so the selection indicator animation can be captured.
  if FindCmdLineSwitch('navpill', Value) and TryStrToInt(Value, Target) then
    TThread.ForceQueue(nil,
      procedure
      begin
        SelectPage(TDemoPage(Target));
      end, 1500);
end;

type
  TLvAccess = class(TCWSFMXListView);

{ ListView }

procedure TMainForm.LvItemClick(Sender: TObject; const AIndex: Integer);
var
  List: TCWSFMXListView;
begin
  List := Sender as TCWSFMXListView;
  LvOutput.Text := Format('Output: %s clicked item %d (%s)', [List.Name, AIndex, List.ItemData[AIndex].Text]);
end;

procedure TMainForm.LvElementClick(Sender: TObject; const AIndex: Integer; const AElement: TCWSFMXListElement);
var
  List: TCWSFMXListView;
begin
  List := Sender as TCWSFMXListView;
  LvOutput.Text := Format('Output: %s on %s', [AElement.Name, List.ItemData[AIndex].Text]);
end;

procedure TMainForm.LvSelectionChanged(Sender: TObject);
var
  List: TCWSFMXListView;
begin
  List := Sender as TCWSFMXListView;
  LvOutput.Text := Format('Output: %s selection: %d item(s), first %d',
    [List.Name, List.SelectedCount, List.SelectedIndex]);
end;

procedure TMainForm.LvOptionChange(Sender: TObject);
var
  Favorite: TCWSFMXListElement;
begin
  if LvContacts = nil then
    Exit;
  LvContacts.BeginUpdate;
  try
    if LvModeCombo.ItemIndex >= 0 then
      LvContacts.SelectionMode := TCWSFMXListSelectionMode(LvModeCombo.ItemIndex);
    // Virtual: 1 000 000 items made up from the 27 contacts of Items.
    if LvSourceCombo.ItemIndex = 1 then
      PrepareVirtualList;
    LvContacts.ItemCount := 1000000;
    LvContacts.VirtualMode := LvSourceCombo.ItemIndex = 1;
    Favorite := LvContacts.ItemTemplate.Elements.Find('Favorite');
    if Favorite <> nil then
      Favorite.Visible := LvFavoriteCheck.Checked;
  finally
    LvContacts.EndUpdate;
  end;
end;

procedure TMainForm.LvContactsGetItem(Sender: TObject; const AIndex: Integer; const AItem: TCWSFMXListItem);
var
  Source: TCWSFMXListItem;
begin
  AItem.Loaded := FLvLoaded.Contains(AIndex);
  if not AItem.Loaded then
    Exit;
  Source := LvContacts.Items[AIndex mod LvContacts.Items.Count];
  AItem.Text := Source.Text;
  AItem.Detail := Format('%s  #%d', [Source.Detail, AIndex + 1]);
  AItem.Enabled := Source.Enabled;
end;

procedure TMainForm.PrepareVirtualList;
begin
  if FLvLoaded <> nil then
    Exit;
  FLvLoaded := TCWSFMXIndexRanges.Create;
  FLvTimer := TTimer.Create(Self);
  FLvTimer.Enabled := False;
  FLvTimer.Interval := 400;
  FLvTimer.OnTimer := LvTimerTick;
  LvContacts.OnRangeNeeded := LvRangeNeeded;
end;

procedure TMainForm.LvRangeNeeded(Sender: TObject; const AFirst, ALast: Integer);
begin
  // As VirtualTableRangeNeeded: the items arrive after 400 ms.
  FLvNeeded := TCWSFMXIndexRange.Create(AFirst, ALast);
  FLvTimer.Enabled := True;
end;

procedure TMainForm.LvTimerTick(Sender: TObject);
begin
  FLvTimer.Enabled := False;
  FLvLoaded.AddRange(FLvNeeded.First, FLvNeeded.Last);
  LvContacts.InvalidateItems(FLvNeeded.First, FLvNeeded.Last);
end;

procedure TMainForm.ApplyListViewSwitches;
var
  Value: string;
  Part: string;
  Picture: TCWSFMXListElement;
begin
  // -listview opens the page. -lvmode 0..3 (None, Single, Multiple,
  // Extended) and -lvvirtual (1,000,000 items that load 400 ms after they
  // come into view) / -lvbutton set the options of the contacts list;
  // -lvsel 1,2 selects contacts, -lvbasicsel N an item of the basic list;
  // -lvscroll N scrolls the contacts to item N; -lvdisabled N
  // disables a contact; -lvgallery paints the picture as the plain ellipse
  // of the WinUI Gallery sample; -lvfocus focuses the contacts (keyboard
  // focus rectangle); -lvempty empties the basic list.
  if FindCmdLineSwitch('listview') then
    SelectPage(dpListView);
  if FindCmdLineSwitch('lvmode', Value) then
    LvModeCombo.ItemIndex := StrToIntDef(Value, 1);
  if FindCmdLineSwitch('lvvirtual') then
    LvSourceCombo.ItemIndex := 1;
  if FindCmdLineSwitch('lvbutton') then
    LvFavoriteCheck.Checked := True;
  LvOptionChange(nil);
  if FindCmdLineSwitch('lvgallery') then
  begin
    Picture := LvContacts.ItemTemplate.Elements.Find('Picture');
    if Picture <> nil then
    begin
      Picture.Kind := lekShape;
      Picture.Shape := lshEllipse;
      Picture.Binding := lbNone;
    end;
  end;
  if FindCmdLineSwitch('lvdisabled', Value) and (StrToIntDef(Value, -1) >= 0) then
    LvContacts.Items[StrToInt(Value)].Enabled := False;
  if FindCmdLineSwitch('lvsel', Value) then
    for Part in Value.Split([',']) do
      LvContacts.Selected[StrToIntDef(Part, -1)] := True;
  if FindCmdLineSwitch('lvbasicsel', Value) then
    LvBasic.SelectedIndex := StrToIntDef(Value, -1);
  if FindCmdLineSwitch('lvscroll', Value) then
    LvContacts.ScrollIntoView(StrToIntDef(Value, 0));
  if FindCmdLineSwitch('lvempty') then
  begin
    LvBasic.Items.Clear;
    LvBasic.EmptyText := 'No items';
  end;
  if FindCmdLineSwitch('lvfocus') then
    TThread.ForceQueue(nil,
      procedure
      var
        Key: Word;
        Ch: WideChar;
      begin
        LvContacts.SetFocus;
        // A key press shows the keyboard focus rectangle.
        Key := vkDown;
        Ch := #0;
        TLvAccess(LvContacts).KeyDown(Key, Ch, []);
      end, 300);
end;

{ Rail button }

type
  TRailListAccess = class(TCWSFMXNavList);
  TRailNavAccess = class(TCWSFMXNavigationView);

procedure TMainForm.RailNavSelectionChanged(Sender: TObject; AItem: TCWSFMXNavItem);
begin
  if AItem <> nil then
    RailNavText.Text := AItem.Text
  else
    RailNavText.Text := '-';
end;

procedure TMainForm.RailButtonSelectedChanged(Sender: TObject);
var
  B: TCWSFMXRailButton;
begin
  B := Sender as TCWSFMXRailButton;
  if B.IsSelected then
    RailOutput.Text := Format('Output: %s (%s) selected', [B.Text, B.GroupName]);
end;

function TMainForm.RailItem(const AIndex: Integer): TCWSFMXNavItem;
begin
  if AIndex < RailNav.MenuItems.Count then
    Result := RailNav.MenuItems[AIndex]
  else
    Result := RailNav.FooterMenuItems[AIndex - RailNav.MenuItems.Count];
end;

procedure TMainForm.RailPointAt(const AIndex: Integer; const APress: Boolean);
var
  Item: TCWSFMXNavItem;
  List: TCWSFMXNavList;
  Row: Integer;
  R: TRectF;
begin
  Item := RailItem(AIndex);
  List := RailNav.MenuList;
  Row := List.RowOf(Item);
  if Row < 0 then
  begin
    List := RailNav.FooterList;
    Row := List.RowOf(Item);
  end;
  if Row < 0 then
    Exit;
  R := List.RowRect(Row);
  TRailListAccess(List).MouseMove([], R.CenterPoint.X, R.CenterPoint.Y);
  if APress then
    TRailListAccess(List).MouseDown(TMouseButton.mbLeft, [ssLeft], R.CenterPoint.X, R.CenterPoint.Y);
end;

procedure TMainForm.ApplyRailSwitches;
var
  Value: string;
  N: Integer;
  AnimButton: TCWSFMXRailButton;
begin
  if FindCmdLineSwitch('rail') then
    SelectPage(dpRail);
  // -railpl: the labels of the Polish Microsoft Store, for pixel comparisons.
  if FindCmdLineSwitch('railpl') then
  begin
    RailItem(0).Text := 'Strona główna';
    RailItem(1).Text := 'Aplikacje';
    RailItem(2).Text := 'Gry';
    RailItem(3).Text := 'Motywy';
    RailItem(4).Text := 'Co nowego';
    RailItem(5).Text := 'Pobrane';
    RailItem(6).Text := 'Biblioteka';
  end;
  if FindCmdLineSwitch('railsel', Value) and TryStrToInt(Value, N) then
    RailNav.SelectedItem := RailItem(N);
  if FindCmdLineSwitch('railbtn', Value) and (FindComponent(Value) is TCWSFMXRailButton) then
    TCWSFMXRailButton(FindComponent(Value)).IsSelected := True;
  if FindCmdLineSwitch('railanim', Value) and TryStrToInt(Value, N) then
    TThread.ForceQueue(nil,
      procedure
      begin
        RailNav.SelectedItem := RailItem(N);
      end, 1500);
  // -railbtnanim Name: select the button after 1.5 s (records the pill move).
  if FindCmdLineSwitch('railbtnanim', Value) and (FindComponent(Value) is TCWSFMXRailButton) then
  begin
    AnimButton := TCWSFMXRailButton(FindComponent(Value));
    TThread.ForceQueue(nil,
      procedure
      begin
        AnimButton.IsSelected := True;
      end, 1500);
  end;
  if FindCmdLineSwitch('railhover', Value) and TryStrToInt(Value, N) then
    TThread.ForceQueue(nil, procedure begin RailPointAt(N, False); end, 300);
  if FindCmdLineSwitch('railpress', Value) and TryStrToInt(Value, N) then
    TThread.ForceQueue(nil, procedure begin RailPointAt(N, True); end, 300);
  if FindCmdLineSwitch('railfocus') then
    TThread.ForceQueue(nil,
      procedure
      var
        Key: Word;
        Ch: WideChar;
      begin
        RailNav.SetFocus;
        Key := vkDown;
        Ch := #0;
        TRailNavAccess(RailNav).KeyDown(Key, Ch, []);
      end, 300);
end;

{ InfoBadge, MenuBar, CommandBar, ColorPicker }

procedure TMainForm.BadgeButtonClick(Sender: TObject);
begin
  BadgeOnButtonBadge.Value := BadgeOnButtonBadge.Value + 1;
  BadgeOutput.Text := Format('Output: %d unread', [BadgeOnButtonBadge.Value]);
end;

procedure TMainForm.MenuBarItemClick(Sender: TObject);
begin
  MenuBarOutput.Text := 'Output: ' + (Sender as TMenuItem).Text + ' clicked';
end;

procedure TMainForm.CommandBarClick(Sender: TObject);
var
  C: TCWSFMXAppBarCommand;
begin
  C := Sender as TCWSFMXAppBarCommand;
  if C.Kind = cbkToggle then
    CommandBarOutput.Text := Format('Output: %s is %s', [C.Text, BoolToStr(C.IsChecked, True)])
  else
    CommandBarOutput.Text := 'Output: ' + C.Text + ' clicked';
end;

procedure TMainForm.DemoColorPickerChanged(Sender: TObject);
begin
  ColorPickerOutput.Text := 'Color: #' + IntToHex(DemoColorPicker.Color, 8);
end;

procedure TMainForm.ColorPickerOptionChange(Sender: TObject);
begin
  if ColorPickerRing.Checked then
    DemoColorPicker.ColorSpectrumShape := cssRing
  else
    DemoColorPicker.ColorSpectrumShape := cssBox;
  DemoColorPicker.IsAlphaEnabled := ColorPickerAlpha.Checked;
  DemoColorPicker.IsMoreButtonVisible := ColorPickerMore.Checked;
end;

procedure TMainForm.ApplyBarSwitches;
const
  Styles: array[0..5] of string = ('Accent', 'Attention', 'Informational', 'Success', 'Caution', 'Critical');
var
  Value: string;
  N, M, I, K, MenuIndex: Integer;
  B: TCWSFMXInfoBadge;
  T: TCWSFMXTextBlock;
  C: Cardinal;
begin
  // The style grid of the InfoBadge page: one row per style, dot / icon / value.
  for I := 0 to 5 do
  begin
    T := TCWSFMXTextBlock.Create(Self);
    T.Parent := BadgeStyles;
    T.Text := Styles[I];
    T.Position.Point := TPointF.Create(0, I * 28);
    for K := 0 to 2 do
    begin
      B := TCWSFMXInfoBadge.Create(Self);
      B.Parent := BadgeStyles;
      B.Style := TCWSFMXInfoBadgeStyle(I);
      case K of
        1: B.ShowStyleIcon := True;
        2: B.Value := I + 1;
      end;
      B.Position.Point := TPointF.Create(120 + K * 40, I * 28 + 2);
    end;
  end;

  if FindCmdLineSwitch('infobadge') then
    SelectPage(dpInfoBadge);
  if FindCmdLineSwitch('badgedisabled') then
    BadgePage.Enabled := False;

  // -menubar [-mbhover N] [-mbpress N] [-mbfocus N] [-mbopen N]
  if FindCmdLineSwitch('menubar') then
    SelectPage(dpMenuBar);
  N := -1;
  M := -1;
  if FindCmdLineSwitch('mbhover', Value) then
    N := StrToIntDef(Value, -1);
  if FindCmdLineSwitch('mbpress', Value) then
    M := StrToIntDef(Value, -1);
  if (N >= 0) or (M >= 0) then
    DemoMenuBar.SetTitleState(N, M);
  if FindCmdLineSwitch('mbfocus', Value) then
  begin
    DemoMenuBar.SetFocus;
    DemoMenuBar.SetTitleState(StrToIntDef(Value, 0), -1, True);
  end;
  if FindCmdLineSwitch('mbopen', Value) then
  begin
    MenuIndex := StrToIntDef(Value, 0);
    TThread.ForceQueue(nil,
      procedure
      begin
        DemoMenuBar.OpenMenu(MenuIndex);
      end, 800);
  end;

  // -commandbar [-cmdhover N] [-cmdpress N] [-cmdfocus N] [-cmdopen] [-cmdwidth W]
  // (N: command index, -2 = the More button)
  if FindCmdLineSwitch('commandbar') then
    SelectPage(dpCommandBar);
  if FindCmdLineSwitch('cmdwidth', Value) then
    DemoCommandBar2.Width := StrToIntDef(Value, 440);
  N := -1;
  M := -1;
  if FindCmdLineSwitch('cmdhover', Value) then
    N := StrToIntDef(Value, -1);
  if FindCmdLineSwitch('cmdpress', Value) then
    M := StrToIntDef(Value, -1);
  if (N <> -1) or (M <> -1) then
    DemoCommandBar.SetCommandState(N, M);
  if FindCmdLineSwitch('cmdfocus', Value) then
  begin
    DemoCommandBar.SetFocus;
    DemoCommandBar.SetCommandState(StrToIntDef(Value, 0), -1, True);
  end;
  if FindCmdLineSwitch('cmdopen') then
    TThread.ForceQueue(nil,
      procedure
      begin
        DemoCommandBar.IsOpen := True;
      end, 800);

  // -colorpicker [-cpcolor AARRGGBB|RRGGBB] [-cpring] [-cpalpha] [-cpmore] [-cpfocus 1|2|3]
  if FindCmdLineSwitch('colorpicker') then
    SelectPage(dpColorPicker);
  ColorPickerRing.Checked := FindCmdLineSwitch('cpring');
  ColorPickerAlpha.Checked := FindCmdLineSwitch('cpalpha');
  ColorPickerMore.Checked := FindCmdLineSwitch('cpmore');
  ColorPickerOptionChange(nil);
  if FindCmdLineSwitch('cpcolor', Value) and TryStrToUInt('$' + Value, C) then
  begin
    if Length(Value) <= 6 then
      C := C or $FF000000;
    DemoColorPicker.Color := TAlphaColor(C);
  end;
  if FindCmdLineSwitch('cpfocus', Value) then
  begin
    DemoColorPicker.SetFocus;
    DemoColorPicker.SetFocusPart(StrToIntDef(Value, 1), True);
  end;
  DemoColorPickerChanged(nil);
end;

procedure TMainForm.BuildPersonPictures;

  function Picture(const AWidth, AHeight: Integer; const APortrait: Boolean): TBitmap;
  var
    Data: TBitmapData;
    Line: PAlphaColorArray;
    X, Y: Integer;
    T, D, Head, Body: Single;
    Rc, Gc, Bc: Single;
  begin
    // Written pixel by pixel: a landscape picture (sky, sun, hills) with a
    // person in the middle, so the center crop of PersonPicture shows the
    // person; or a small orange-to-purple disc for the badge.
    Result := TBitmap.Create(AWidth, AHeight);
    if Result.Map(TMapAccess.Write, Data) then
    try
      for Y := 0 to AHeight - 1 do
      begin
        Line := Data.GetScanline(Y);
        for X := 0 to AWidth - 1 do
        begin
          T := Y / AHeight;
          if APortrait then
          begin
            // Sky from blue to light blue, green ground below 70 %.
            Rc := 70 + 120 * T;
            Gc := 140 + 90 * T;
            Bc := 230;
            if T > 0.7 then
            begin
              Rc := 60;
              Gc := 150 - 40 * (T - 0.7) / 0.3;
              Bc := 70;
            end;
            // Sun.
            D := Sqrt(Sqr(X - AWidth * 0.85) + Sqr(Y - AHeight * 0.2));
            if D < AHeight * 0.1 then
            begin
              Rc := 255;
              Gc := 220;
              Bc := 90;
            end;
            // Head and shoulders.
            Head := Sqrt(Sqr(X - AWidth / 2) + Sqr(Y - AHeight * 0.42));
            Body := Sqrt(Sqr((X - AWidth / 2) / 1.6) + Sqr(Y - AHeight * 1.05));
            if Head < AHeight * 0.17 then
            begin
              Rc := 236;
              Gc := 188;
              Bc := 150;
            end
            else if Body < AHeight * 0.42 then
            begin
              Rc := 200;
              Gc := 60;
              Bc := 80;
            end;
          end
          else
          begin
            Rc := 255 - 120 * T;
            Gc := 140 - 100 * T;
            Bc := 40 + 180 * T;
          end;
          Line[X] := $FF000000 or (Cardinal(Round(EnsureRange(Rc, 0, 255))) shl 16) or
            (Cardinal(Round(EnsureRange(Gc, 0, 255))) shl 8) or Cardinal(Round(EnsureRange(Bc, 0, 255)));
        end;
      end;
    finally
      Result.Unmap(Data);
    end;
  end;

var
  Bmp: TBitmap;
begin
  Bmp := Picture(240, 160, True);
  try
    PersonPhoto.ProfilePicture := Bmp;
    PersonSquare.ProfilePicture := Bmp;
  finally
    Bmp.Free;
  end;
  Bmp := Picture(48, 48, False);
  try
    PersonBadgeImage.BadgeImage := Bmp;
  finally
    Bmp.Free;
  end;
end;

procedure TMainForm.PersonPictureOptionChange(Sender: TObject);
begin
  PersonName.DisplayName := PersonNameBox.Text;
  if IsNan(PersonBadgeBox.Value) then
    PersonName.BadgeNumber := 0
  else
    PersonName.BadgeNumber := Round(PersonBadgeBox.Value);
  PersonName.IsGroup := PersonGroupCheck.Checked;
end;

procedure TMainForm.ApplyPersonPictureSwitches;
var
  Value: string;
begin
  // -personpicture [-ppname "Name"] [-ppbadge N] [-ppgroup] [-ppscroll]
  if not FindCmdLineSwitch('personpicture') then
    Exit;
  SelectPage(dpPersonPicture);
  if FindCmdLineSwitch('ppname', Value, True, [clstValueNextParam, clstValueAppended]) then
    PersonNameBox.Text := Value;
  if FindCmdLineSwitch('ppbadge', Value, True, [clstValueNextParam, clstValueAppended]) then
    PersonBadgeBox.Value := StrToIntDef(Value, 0);
  PersonGroupCheck.Checked := FindCmdLineSwitch('ppgroup');
  PersonPictureOptionChange(nil);
  // -ppscroll: the lower cards (sizes, shapes, options) in view.
  if FindCmdLineSwitch('ppscroll') then
    TThread.ForceQueue(nil,
      procedure
      begin
        PersonPicturePage.ViewportPosition := TPointF.Create(0, 400);
      end, 300);
end;

procedure TMainForm.ExpanderExpanding(Sender: TObject);
begin
  StatusLabel.Text := Format('Expanding: %s (%s)', [TCWSFMXExpander(Sender).Name,
    TCWSFMXExpander(Sender).Header]);
end;

procedure TMainForm.ExpanderCollapsed(Sender: TObject);
begin
  StatusLabel.Text := Format('Collapsed: %s (%s)', [TCWSFMXExpander(Sender).Name,
    TCWSFMXExpander(Sender).Header]);
end;

procedure TMainForm.ExpAnimCheckChange(Sender: TObject);
begin
  ExpText.Animations := ExpAnimCheck.Checked;
  ExpUp.Animations := ExpAnimCheck.Checked;
  ExpSettings.Animations := ExpAnimCheck.Checked;
  ExpPadding.Animations := ExpAnimCheck.Checked;
  ExpDisabled.Animations := ExpAnimCheck.Checked;
end;

procedure TMainForm.ExpToggleLater(AExpander: TCWSFMXExpander);
begin
  // Expands after 1.5 s and collapses 1.5 s later (animation recordings).
  TThread.ForceQueue(nil,
    procedure
    begin
      AExpander.IsExpanded := True;
    end, 1500);
  TThread.ForceQueue(nil,
    procedure
    begin
      AExpander.IsExpanded := False;
    end, 3000);
end;

procedure TMainForm.ApplyExpanderSwitches;
begin
  // -expander [-expopen] [-expanim] [-expanimup] [-expnoanim] [-expfocus] [-expscroll]
  if not FindCmdLineSwitch('expander') then
    Exit;
  SelectPage(dpExpander);
  if FindCmdLineSwitch('expnoanim') then
    ExpAnimCheck.Checked := False;
  if FindCmdLineSwitch('expopen') then
  begin
    ExpText.IsExpanded := True;
    ExpUp.IsExpanded := True;
    ExpSettings.IsExpanded := True;
  end;
  if FindCmdLineSwitch('expanim') then
    ExpToggleLater(ExpText);
  if FindCmdLineSwitch('expanimup') then
    ExpToggleLater(ExpUp);
  if FindCmdLineSwitch('expfocus') then
    TThread.ForceQueue(nil,
      procedure
      begin
        ExpText.SetFocus;
      end, 300);
  if FindCmdLineSwitch('expscroll') then
    TThread.ForceQueue(nil,
      procedure
      begin
        ExpanderPage.ViewportPosition := TPointF.Create(0, 500);
      end, 300);
end;

var
  DevLog: TStringList;
  DevLogFile: string;

procedure LogDevices(const AWhere: string);

  function Describe(const D: TDeviceInfo): string;
  begin
    Result := Format('%s class=%d phys=%dx%d log=%dx%d ppi=%d', [D.ID, Ord(D.DeviceClass),
      D.MinPhysicalScreenSize.cx, D.MinPhysicalScreenSize.cy, D.MinLogicalScreenSize.cx,
      D.MinLogicalScreenSize.cy, D.PixelsPerInch]);
  end;

var
  I: Integer;
  Registered: Boolean;
  R: TRect;
begin
  if DevLog = nil then
    Exit;
  WinGetWindowRect(WinGetDesktopWindow, R);
  DevLog.Add(Format('[%s] SM_CXSCREEN=%dx%d desktop=%dx%d', [AWhere, WinGetSystemMetrics(0),
    WinGetSystemMetrics(1), R.Width, R.Height]));
  Registered := False;
  for I := 0 to TDeviceInfo.DeviceCount - 1 do
  begin
    DevLog.Add('  registered ' + Describe(TDeviceInfo.Devices[I]));
    if TDeviceInfo.Devices[I] = TDeviceInfo.ThisDevice then
      Registered := True;
  end;
  if TDeviceInfo.ThisDevice <> nil then
    DevLog.Add(Format('  ThisDevice %s (registered: %s)', [Describe(TDeviceInfo.ThisDevice),
      BoolToStr(Registered, True)]));
  DevLog.SaveToFile(DevLogFile);
end;

initialization
  // -devlog FILE: the registered devices and ThisDevice at the start, after
  // every Frame navigation and at the end.
  if FindCmdLineSwitch('devlog', DevLogFile) then
  begin
    DevLog := TStringList.Create;
    LogDevices('start');
  end;
  { -devmismatch: no registered device matches the display, as after a change
    of the screen resolution while the app runs. FMX then creates a new
    TDeviceInfo for every form it loads and loses the previous one (RTL leak);
    the library repairs them at the next CWSFMXBeginFormLoad or
    WM_DISPLAYCHANGE (CWSFMXSyncDevices); with the devices removed there is
    nothing to re-register, EndFormLoad frees them. }
  if FindCmdLineSwitch('devmismatch') then
  begin
    TDeviceInfo.RemoveDevice('Windows');
    TDeviceInfo.RemoveDevice('Surface');
  end;
  { -devstale WxH: the devices as System.Win.Devices registers them when the
    app starts at a screen of WxH px, i.e. the state after the resolution
    changed to the current one while the app runs (a VMware guest that
    follows the size of its console window does that). The library repairs it
    at the next CWSFMXBeginFormLoad or WM_DISPLAYCHANGE (CWSFMXSyncDevices). }
  var Stale: string;
  if FindCmdLineSwitch('devstale', Stale) and (Pos('x', Stale) > 1) then
  begin
    var Sz := TSize.Create(StrToIntDef(Copy(Stale, 1, Pos('x', Stale) - 1), 1920),
      StrToIntDef(Copy(Stale, Pos('x', Stale) + 1, MaxInt), 1080));
    TDeviceInfo.RemoveDevice('Windows');
    TDeviceInfo.RemoveDevice('Surface');
    TDeviceInfo.AddDevice(TDeviceInfo.TDeviceClass.Desktop, 'Windows', Sz, Sz,
      TOSVersion.TPlatform.pfWindows, 96);
    TDeviceInfo.AddDevice(TDeviceInfo.TDeviceClass.Tablet, 'Surface', Sz, Sz,
      TOSVersion.TPlatform.pfWindows, 96, True);
    LogDevices('after -devstale');
  end;

finalization
  LogDevices('end');
  DevLog.Free;

end.
