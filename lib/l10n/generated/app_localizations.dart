import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('zh')];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'跳遠分析'**
  String get appTitle;

  /// No description provided for @confirm.
  ///
  /// In zh, this message translates to:
  /// **'確認'**
  String get confirm;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'儲存'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In zh, this message translates to:
  /// **'刪除'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In zh, this message translates to:
  /// **'編輯'**
  String get edit;

  /// No description provided for @close.
  ///
  /// In zh, this message translates to:
  /// **'關閉'**
  String get close;

  /// No description provided for @actions.
  ///
  /// In zh, this message translates to:
  /// **'操作'**
  String get actions;

  /// No description provided for @notes.
  ///
  /// In zh, this message translates to:
  /// **'備註'**
  String get notes;

  /// No description provided for @noNotes.
  ///
  /// In zh, this message translates to:
  /// **'無備註'**
  String get noNotes;

  /// No description provided for @language.
  ///
  /// In zh, this message translates to:
  /// **'語言'**
  String get language;

  /// No description provided for @chinese.
  ///
  /// In zh, this message translates to:
  /// **'繁體中文'**
  String get chinese;

  /// No description provided for @english.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @switchLanguage.
  ///
  /// In zh, this message translates to:
  /// **'切換語言'**
  String get switchLanguage;

  /// No description provided for @navRecord.
  ///
  /// In zh, this message translates to:
  /// **'錄影'**
  String get navRecord;

  /// No description provided for @navUpload.
  ///
  /// In zh, this message translates to:
  /// **'上傳'**
  String get navUpload;

  /// No description provided for @navPlayback.
  ///
  /// In zh, this message translates to:
  /// **'回放'**
  String get navPlayback;

  /// No description provided for @navSupport.
  ///
  /// In zh, this message translates to:
  /// **'支援'**
  String get navSupport;

  /// No description provided for @navPolicy.
  ///
  /// In zh, this message translates to:
  /// **'隱私權政策'**
  String get navPolicy;

  /// No description provided for @navLogout.
  ///
  /// In zh, this message translates to:
  /// **'登出'**
  String get navLogout;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'確認登出'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'您確定要登出系統嗎？'**
  String get logoutConfirmMessage;

  /// No description provided for @login.
  ///
  /// In zh, this message translates to:
  /// **'登入'**
  String get login;

  /// No description provided for @register.
  ///
  /// In zh, this message translates to:
  /// **'註冊'**
  String get register;

  /// No description provided for @username.
  ///
  /// In zh, this message translates to:
  /// **'使用者名稱'**
  String get username;

  /// No description provided for @usernameHint.
  ///
  /// In zh, this message translates to:
  /// **'請輸入使用者名稱'**
  String get usernameHint;

  /// No description provided for @password.
  ///
  /// In zh, this message translates to:
  /// **'密碼'**
  String get password;

  /// No description provided for @passwordHint.
  ///
  /// In zh, this message translates to:
  /// **'請輸入密碼'**
  String get passwordHint;

  /// No description provided for @confirmPassword.
  ///
  /// In zh, this message translates to:
  /// **'確認密碼'**
  String get confirmPassword;

  /// No description provided for @confirmPasswordHint.
  ///
  /// In zh, this message translates to:
  /// **'請再次輸入密碼'**
  String get confirmPasswordHint;

  /// No description provided for @rememberMe.
  ///
  /// In zh, this message translates to:
  /// **'記住我'**
  String get rememberMe;

  /// No description provided for @dontHaveAccount.
  ///
  /// In zh, this message translates to:
  /// **'還沒有帳號？'**
  String get dontHaveAccount;

  /// No description provided for @registerNow.
  ///
  /// In zh, this message translates to:
  /// **'立即註冊'**
  String get registerNow;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In zh, this message translates to:
  /// **'已有帳號？'**
  String get alreadyHaveAccount;

  /// No description provided for @loginNow.
  ///
  /// In zh, this message translates to:
  /// **'立即登入'**
  String get loginNow;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In zh, this message translates to:
  /// **'兩次輸入的密碼不一致'**
  String get passwordsDoNotMatch;

  /// No description provided for @loginFailed.
  ///
  /// In zh, this message translates to:
  /// **'登入失敗'**
  String get loginFailed;

  /// No description provided for @registerFailed.
  ///
  /// In zh, this message translates to:
  /// **'註冊失敗'**
  String get registerFailed;

  /// No description provided for @loginSuccess.
  ///
  /// In zh, this message translates to:
  /// **'登入成功'**
  String get loginSuccess;

  /// No description provided for @registerSuccess.
  ///
  /// In zh, this message translates to:
  /// **'註冊成功'**
  String get registerSuccess;

  /// No description provided for @selectRunner.
  ///
  /// In zh, this message translates to:
  /// **'選擇選手'**
  String get selectRunner;

  /// No description provided for @searchRunner.
  ///
  /// In zh, this message translates to:
  /// **'搜尋選手...'**
  String get searchRunner;

  /// No description provided for @addRunner.
  ///
  /// In zh, this message translates to:
  /// **'新增選手'**
  String get addRunner;

  /// No description provided for @runnerName.
  ///
  /// In zh, this message translates to:
  /// **'選手姓名'**
  String get runnerName;

  /// No description provided for @enterRunnerName.
  ///
  /// In zh, this message translates to:
  /// **'請輸入選手姓名'**
  String get enterRunnerName;

  /// No description provided for @analysisHistory.
  ///
  /// In zh, this message translates to:
  /// **'歷史分析紀錄'**
  String get analysisHistory;

  /// No description provided for @noHistoryFound.
  ///
  /// In zh, this message translates to:
  /// **'暫無分析紀錄'**
  String get noHistoryFound;

  /// No description provided for @cameras.
  ///
  /// In zh, this message translates to:
  /// **'相機'**
  String get cameras;

  /// No description provided for @statusDone.
  ///
  /// In zh, this message translates to:
  /// **'已完成'**
  String get statusDone;

  /// No description provided for @statusProcessing.
  ///
  /// In zh, this message translates to:
  /// **'處理中'**
  String get statusProcessing;

  /// No description provided for @statusFailed.
  ///
  /// In zh, this message translates to:
  /// **'失敗'**
  String get statusFailed;

  /// No description provided for @statusPending.
  ///
  /// In zh, this message translates to:
  /// **'待處理'**
  String get statusPending;

  /// No description provided for @sessionInfo.
  ///
  /// In zh, this message translates to:
  /// **'跑步資訊'**
  String get sessionInfo;

  /// No description provided for @analysisStatus.
  ///
  /// In zh, this message translates to:
  /// **'分析狀態'**
  String get analysisStatus;

  /// No description provided for @dateTime.
  ///
  /// In zh, this message translates to:
  /// **'日期時間'**
  String get dateTime;

  /// No description provided for @cameraCount.
  ///
  /// In zh, this message translates to:
  /// **'相機數量'**
  String get cameraCount;

  /// No description provided for @totalTime.
  ///
  /// In zh, this message translates to:
  /// **'總時間'**
  String get totalTime;

  /// No description provided for @avgVelocity.
  ///
  /// In zh, this message translates to:
  /// **'平均速度'**
  String get avgVelocity;

  /// No description provided for @avgAcceleration.
  ///
  /// In zh, this message translates to:
  /// **'平均加速度'**
  String get avgAcceleration;

  /// No description provided for @avgStepLength.
  ///
  /// In zh, this message translates to:
  /// **'平均步幅'**
  String get avgStepLength;

  /// No description provided for @unitSeconds.
  ///
  /// In zh, this message translates to:
  /// **'秒'**
  String get unitSeconds;

  /// No description provided for @unitMps.
  ///
  /// In zh, this message translates to:
  /// **'公尺/秒'**
  String get unitMps;

  /// No description provided for @unitMps2.
  ///
  /// In zh, this message translates to:
  /// **'公尺/秒²'**
  String get unitMps2;

  /// No description provided for @unitMeters.
  ///
  /// In zh, this message translates to:
  /// **'公尺'**
  String get unitMeters;

  /// No description provided for @downloadPdfReport.
  ///
  /// In zh, this message translates to:
  /// **'下載 PDF 報告'**
  String get downloadPdfReport;

  /// No description provided for @downloadCsvData.
  ///
  /// In zh, this message translates to:
  /// **'下載 CSV 數據'**
  String get downloadCsvData;

  /// No description provided for @deleteSessionConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'刪除分析紀錄'**
  String get deleteSessionConfirmTitle;

  /// No description provided for @deleteSessionConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'確認要刪除此筆分析紀錄嗎？此動作無法復原。'**
  String get deleteSessionConfirmMessage;

  /// No description provided for @tabOverallPerformance.
  ///
  /// In zh, this message translates to:
  /// **'運動學指標'**
  String get tabOverallPerformance;

  /// No description provided for @chartsPastMeasuredAreaLongJump.
  ///
  /// In zh, this message translates to:
  /// **'選手已跑出助跑機的測速範圍，沙坑機不量速度，所以曲線停在最後一點'**
  String get chartsPastMeasuredAreaLongJump;

  /// No description provided for @chartsPastMeasuredArea.
  ///
  /// In zh, this message translates to:
  /// **'選手已跑出測速範圍，所以曲線停在最後一點'**
  String get chartsPastMeasuredArea;

  /// No description provided for @tabJointAngles.
  ///
  /// In zh, this message translates to:
  /// **'關節角度'**
  String get tabJointAngles;

  /// No description provided for @tabSymmetry.
  ///
  /// In zh, this message translates to:
  /// **'左右腳步對稱'**
  String get tabSymmetry;

  /// No description provided for @noChartData.
  ///
  /// In zh, this message translates to:
  /// **'暫無圖表資料'**
  String get noChartData;

  /// No description provided for @deleteRunnerConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'刪除選手'**
  String get deleteRunnerConfirmTitle;

  /// No description provided for @deleteRunnerConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'確認要刪除選手「{name}」及其所有紀錄嗎？'**
  String deleteRunnerConfirmMessage(String name);

  /// No description provided for @recordControl.
  ///
  /// In zh, this message translates to:
  /// **'錄影控制'**
  String get recordControl;

  /// No description provided for @cameraSettings.
  ///
  /// In zh, this message translates to:
  /// **'相機設定'**
  String get cameraSettings;

  /// No description provided for @fps.
  ///
  /// In zh, this message translates to:
  /// **'FPS'**
  String get fps;

  /// No description provided for @countdownTimer.
  ///
  /// In zh, this message translates to:
  /// **'倒數計時'**
  String get countdownTimer;

  /// No description provided for @startRecording.
  ///
  /// In zh, this message translates to:
  /// **'開始錄影'**
  String get startRecording;

  /// No description provided for @stopRecording.
  ///
  /// In zh, this message translates to:
  /// **'停止錄影'**
  String get stopRecording;

  /// No description provided for @cameraStatusReady.
  ///
  /// In zh, this message translates to:
  /// **'就緒'**
  String get cameraStatusReady;

  /// No description provided for @cameraStatusNotReady.
  ///
  /// In zh, this message translates to:
  /// **'尚未就緒'**
  String get cameraStatusNotReady;

  /// No description provided for @recaptureSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'📷 重新擷取'**
  String get recaptureSnapshot;

  /// No description provided for @setAnchor.
  ///
  /// In zh, this message translates to:
  /// **'設定錨點'**
  String get setAnchor;

  /// No description provided for @confirmAnchor.
  ///
  /// In zh, this message translates to:
  /// **'確認錨點'**
  String get confirmAnchor;

  /// No description provided for @clearAnchor.
  ///
  /// In zh, this message translates to:
  /// **'清除錨點'**
  String get clearAnchor;

  /// No description provided for @markAllPointsPrompt.
  ///
  /// In zh, this message translates to:
  /// **'請先標註完所有 6 個錨點'**
  String get markAllPointsPrompt;

  /// No description provided for @distanceDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'實際距離設定 (公尺)'**
  String get distanceDialogTitle;

  /// No description provided for @distanceDialogSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'照你在現場量的，填下面幾段的實際距離：'**
  String get distanceDialogSubtitle;

  /// No description provided for @distanceLeftToCenter.
  ///
  /// In zh, this message translates to:
  /// **'點 1 到點 5 的實際距離 (m)'**
  String get distanceLeftToCenter;

  /// No description provided for @distanceCenterToRight.
  ///
  /// In zh, this message translates to:
  /// **'點 5 到點 2 的實際距離 (m)'**
  String get distanceCenterToRight;

  /// No description provided for @runwayWidth.
  ///
  /// In zh, this message translates to:
  /// **'點 1 到點 4 的實際距離 (m)'**
  String get runwayWidth;

  /// No description provided for @boardOffsetDistance.
  ///
  /// In zh, this message translates to:
  /// **'起跳線到沙坑距離 (m)'**
  String get boardOffsetDistance;

  /// No description provided for @boardOffsetHint.
  ///
  /// In zh, this message translates to:
  /// **'選填：白色踏板靠沙坑的邊到沙坑前緣，留空用 2.0 m'**
  String get boardOffsetHint;

  /// No description provided for @boardOffsetInvalidPrompt.
  ///
  /// In zh, this message translates to:
  /// **'請輸入 0.5～10 之間的數值，或留空'**
  String get boardOffsetInvalidPrompt;

  /// No description provided for @distanceInvalidPrompt.
  ///
  /// In zh, this message translates to:
  /// **'請輸入大於 0 的有效數值'**
  String get distanceInvalidPrompt;

  /// No description provided for @pitLengthImplausible.
  ///
  /// In zh, this message translates to:
  /// **'沙坑全長 {total} m 不合理（一般約 8～10 m），請確認兩段長度'**
  String pitLengthImplausible(String total);

  /// No description provided for @applyAndSave.
  ///
  /// In zh, this message translates to:
  /// **'確認並套用'**
  String get applyAndSave;

  /// No description provided for @dragToAdjust.
  ///
  /// In zh, this message translates to:
  /// **'拖曳以調整位置'**
  String get dragToAdjust;

  /// No description provided for @tapToMarkPoint.
  ///
  /// In zh, this message translates to:
  /// **'點擊或滑動以標註'**
  String get tapToMarkPoint;

  /// No description provided for @point1.
  ///
  /// In zh, this message translates to:
  /// **'點 1 (左上)'**
  String get point1;

  /// No description provided for @point2.
  ///
  /// In zh, this message translates to:
  /// **'點 2 (右上)'**
  String get point2;

  /// No description provided for @point3.
  ///
  /// In zh, this message translates to:
  /// **'點 3 (右下)'**
  String get point3;

  /// No description provided for @point4.
  ///
  /// In zh, this message translates to:
  /// **'點 4 (左下)'**
  String get point4;

  /// No description provided for @point5.
  ///
  /// In zh, this message translates to:
  /// **'點 5 (中上)'**
  String get point5;

  /// No description provided for @point6.
  ///
  /// In zh, this message translates to:
  /// **'點 6 (中下)'**
  String get point6;

  /// No description provided for @anchorCorner1.
  ///
  /// In zh, this message translates to:
  /// **'點 1：{area}左上角'**
  String anchorCorner1(String area);

  /// No description provided for @anchorCorner2.
  ///
  /// In zh, this message translates to:
  /// **'點 2：{area}右上角'**
  String anchorCorner2(String area);

  /// No description provided for @anchorCorner3.
  ///
  /// In zh, this message translates to:
  /// **'點 3：{area}右下角'**
  String anchorCorner3(String area);

  /// No description provided for @anchorCorner4.
  ///
  /// In zh, this message translates to:
  /// **'點 4：{area}左下角'**
  String anchorCorner4(String area);

  /// No description provided for @anchorAreaRunway.
  ///
  /// In zh, this message translates to:
  /// **'跑道'**
  String get anchorAreaRunway;

  /// No description provided for @anchorAreaPit.
  ///
  /// In zh, this message translates to:
  /// **'沙坑'**
  String get anchorAreaPit;

  /// No description provided for @anchorMoveMiddlePoints.
  ///
  /// In zh, this message translates to:
  /// **'把 5、6 拖到你量好的標記上'**
  String get anchorMoveMiddlePoints;

  /// No description provided for @cameraNotAssigned.
  ///
  /// In zh, this message translates to:
  /// **'尚未分配相機編號'**
  String get cameraNotAssigned;

  /// No description provided for @duplicateCameraPosition.
  ///
  /// In zh, this message translates to:
  /// **'相機位置重複'**
  String get duplicateCameraPosition;

  /// No description provided for @duplicateCameraPositionWarning.
  ///
  /// In zh, this message translates to:
  /// **'此相機位置與其他裝置重複，請更換相機位置'**
  String get duplicateCameraPositionWarning;

  /// No description provided for @duplicateCameraPositionError.
  ///
  /// In zh, this message translates to:
  /// **'相機位置重複（{cameras}），請先調整各裝置的相機位置'**
  String duplicateCameraPositionError(String cameras);

  /// No description provided for @invalidCameraPosition.
  ///
  /// In zh, this message translates to:
  /// **'所選相機位置不存在（此房間僅有 {count} 台相機），請重新選擇相機位置'**
  String invalidCameraPosition(int count);

  /// No description provided for @orientationLandscapeRequired.
  ///
  /// In zh, this message translates to:
  /// **'請將手機橫放以開始錄影'**
  String get orientationLandscapeRequired;

  /// No description provided for @connectedStatus.
  ///
  /// In zh, this message translates to:
  /// **'連線狀態'**
  String get connectedStatus;

  /// No description provided for @controlGranted.
  ///
  /// In zh, this message translates to:
  /// **'已取得主控權'**
  String get controlGranted;

  /// No description provided for @controlDenied.
  ///
  /// In zh, this message translates to:
  /// **'要求主控權被拒絕'**
  String get controlDenied;

  /// No description provided for @connectionError.
  ///
  /// In zh, this message translates to:
  /// **'連線錯誤: {error}'**
  String connectionError(String error);

  /// No description provided for @connectionDisconnected.
  ///
  /// In zh, this message translates to:
  /// **'連線已斷開'**
  String get connectionDisconnected;

  /// No description provided for @tabUploadAll.
  ///
  /// In zh, this message translates to:
  /// **'一次性上傳'**
  String get tabUploadAll;

  /// No description provided for @tabUploadSeparately.
  ///
  /// In zh, this message translates to:
  /// **'分批上傳'**
  String get tabUploadSeparately;

  /// No description provided for @tabUnanalyzedHistory.
  ///
  /// In zh, this message translates to:
  /// **'未分析歷史'**
  String get tabUnanalyzedHistory;

  /// No description provided for @basicInfo.
  ///
  /// In zh, this message translates to:
  /// **'基本資訊'**
  String get basicInfo;

  /// No description provided for @selectRunnerRequired.
  ///
  /// In zh, this message translates to:
  /// **'請選擇選手'**
  String get selectRunnerRequired;

  /// No description provided for @selectDate.
  ///
  /// In zh, this message translates to:
  /// **'選擇日期'**
  String get selectDate;

  /// No description provided for @uploadAndAnalyze.
  ///
  /// In zh, this message translates to:
  /// **'上傳並分析'**
  String get uploadAndAnalyze;

  /// No description provided for @selectVideo.
  ///
  /// In zh, this message translates to:
  /// **'選擇影片'**
  String get selectVideo;

  /// No description provided for @videoSelected.
  ///
  /// In zh, this message translates to:
  /// **'已選擇影片'**
  String get videoSelected;

  /// No description provided for @anchorSet.
  ///
  /// In zh, this message translates to:
  /// **'錨點已設定'**
  String get anchorSet;

  /// No description provided for @anchorNotSet.
  ///
  /// In zh, this message translates to:
  /// **'尚未設定錨點'**
  String get anchorNotSet;

  /// No description provided for @mustSetAnchorsForAllCameras.
  ///
  /// In zh, this message translates to:
  /// **'請先設置所有相機的錨點'**
  String get mustSetAnchorsForAllCameras;

  /// No description provided for @selectVideoFirst.
  ///
  /// In zh, this message translates to:
  /// **'請先上傳影片'**
  String get selectVideoFirst;

  /// No description provided for @uploading.
  ///
  /// In zh, this message translates to:
  /// **'上傳中...'**
  String get uploading;

  /// No description provided for @uploadSuccess.
  ///
  /// In zh, this message translates to:
  /// **'上傳成功'**
  String get uploadSuccess;

  /// No description provided for @uploadFailed.
  ///
  /// In zh, this message translates to:
  /// **'上傳失敗'**
  String get uploadFailed;

  /// No description provided for @anchorDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'設定錨點 (相機 {index})'**
  String anchorDialogTitle(int index);

  /// No description provided for @selectAnchorToMark.
  ///
  /// In zh, this message translates to:
  /// **'選擇要標註的錨點：'**
  String get selectAnchorToMark;

  /// No description provided for @leftStart.
  ///
  /// In zh, this message translates to:
  /// **'左上'**
  String get leftStart;

  /// No description provided for @rightStart.
  ///
  /// In zh, this message translates to:
  /// **'右上'**
  String get rightStart;

  /// No description provided for @rightEnd.
  ///
  /// In zh, this message translates to:
  /// **'右下'**
  String get rightEnd;

  /// No description provided for @leftEnd.
  ///
  /// In zh, this message translates to:
  /// **'左下'**
  String get leftEnd;

  /// No description provided for @centerStart.
  ///
  /// In zh, this message translates to:
  /// **'中上'**
  String get centerStart;

  /// No description provided for @centerEnd.
  ///
  /// In zh, this message translates to:
  /// **'中下'**
  String get centerEnd;

  /// No description provided for @undo.
  ///
  /// In zh, this message translates to:
  /// **'上一步'**
  String get undo;

  /// No description provided for @clear.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get clear;

  /// No description provided for @magnifier.
  ///
  /// In zh, this message translates to:
  /// **'放大鏡'**
  String get magnifier;

  /// No description provided for @guide.
  ///
  /// In zh, this message translates to:
  /// **'標註指引'**
  String get guide;

  /// No description provided for @guideDescription.
  ///
  /// In zh, this message translates to:
  /// **'依序點擊畫面標記四個角（左上、右上、右下、左下），再把中間的 5、6 拖到你量好的標記上；任何一點都可以直接拖曳微調。'**
  String get guideDescription;

  /// No description provided for @guideDescriptionMobile.
  ///
  /// In zh, this message translates to:
  /// **'點選下方「點 1 (左上)」至「點 4 (左下)」按鈕選定角落，再點擊或拖曳畫面標註位置；4 個角點完後，把中間的 5、6 拖到你量好的標記上。'**
  String get guideDescriptionMobile;

  /// No description provided for @noUnanalyzedSessions.
  ///
  /// In zh, this message translates to:
  /// **'暫無未分析紀錄'**
  String get noUnanalyzedSessions;

  /// No description provided for @startAnalysis.
  ///
  /// In zh, this message translates to:
  /// **'開始分析'**
  String get startAnalysis;

  /// No description provided for @deleteUnanalyzedConfirm.
  ///
  /// In zh, this message translates to:
  /// **'確認要刪除此筆未分析紀錄嗎？'**
  String get deleteUnanalyzedConfirm;

  /// No description provided for @progressTranscode.
  ///
  /// In zh, this message translates to:
  /// **'影片轉檔完成'**
  String get progressTranscode;

  /// No description provided for @progressTracking.
  ///
  /// In zh, this message translates to:
  /// **'影片追蹤 (Tracking) 完成'**
  String get progressTracking;

  /// No description provided for @progressPose.
  ///
  /// In zh, this message translates to:
  /// **'姿勢估計 (Pose Estimation) 完成'**
  String get progressPose;

  /// No description provided for @progressPostProcessing.
  ///
  /// In zh, this message translates to:
  /// **'資料後處理完成'**
  String get progressPostProcessing;

  /// No description provided for @progressSaved.
  ///
  /// In zh, this message translates to:
  /// **'全部結束並存檔'**
  String get progressSaved;

  /// No description provided for @supportTitle.
  ///
  /// In zh, this message translates to:
  /// **'聯絡與技術支援'**
  String get supportTitle;

  /// No description provided for @supportSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'如有任何系統使用問題或反饋，歡迎隨時與我們聯繫。'**
  String get supportSubtitle;

  /// No description provided for @contactEmail.
  ///
  /// In zh, this message translates to:
  /// **'支援信箱'**
  String get contactEmail;

  /// No description provided for @systemVersion.
  ///
  /// In zh, this message translates to:
  /// **'系統版本'**
  String get systemVersion;

  /// No description provided for @policyTitle.
  ///
  /// In zh, this message translates to:
  /// **'隱私權政策'**
  String get policyTitle;

  /// No description provided for @policyLastUpdated.
  ///
  /// In zh, this message translates to:
  /// **'最後更新日期'**
  String get policyLastUpdated;

  /// No description provided for @masterDevice.
  ///
  /// In zh, this message translates to:
  /// **'主控手機'**
  String get masterDevice;

  /// No description provided for @masterDeviceDescription.
  ///
  /// In zh, this message translates to:
  /// **'負責控制所有裝置的開始與結束錄影'**
  String get masterDeviceDescription;

  /// No description provided for @expectedDeviceCount.
  ///
  /// In zh, this message translates to:
  /// **'預計連線裝置數: '**
  String get expectedDeviceCount;

  /// No description provided for @createRecordingRoom.
  ///
  /// In zh, this message translates to:
  /// **'建立錄影房間'**
  String get createRecordingRoom;

  /// No description provided for @orDivider.
  ///
  /// In zh, this message translates to:
  /// **'或'**
  String get orDivider;

  /// No description provided for @slaveDevice.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機'**
  String get slaveDevice;

  /// No description provided for @enterRoomNumber.
  ///
  /// In zh, this message translates to:
  /// **'輸入房間號碼'**
  String get enterRoomNumber;

  /// No description provided for @selectCameraPosition.
  ///
  /// In zh, this message translates to:
  /// **'選擇相機位置'**
  String get selectCameraPosition;

  /// No description provided for @joinRecordingRoom.
  ///
  /// In zh, this message translates to:
  /// **'加入錄影房間'**
  String get joinRecordingRoom;

  /// No description provided for @roomNumber.
  ///
  /// In zh, this message translates to:
  /// **'房間號碼'**
  String get roomNumber;

  /// No description provided for @currentRole.
  ///
  /// In zh, this message translates to:
  /// **'目前身份'**
  String get currentRole;

  /// No description provided for @roleMaster.
  ///
  /// In zh, this message translates to:
  /// **'主控手機'**
  String get roleMaster;

  /// No description provided for @roleSlave.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機'**
  String get roleSlave;

  /// No description provided for @recordOnlyMode.
  ///
  /// In zh, this message translates to:
  /// **'純錄影'**
  String get recordOnlyMode;

  /// No description provided for @recordOnlyModeDescription.
  ///
  /// In zh, this message translates to:
  /// **'各台同步錄影，影片只存到各台手機的相簿，不上傳、不分析；不需要標錨點，也不用選選手'**
  String get recordOnlyModeDescription;

  /// No description provided for @roleMonitor.
  ///
  /// In zh, this message translates to:
  /// **'監控端'**
  String get roleMonitor;

  /// No description provided for @monitor.
  ///
  /// In zh, this message translates to:
  /// **'監控'**
  String get monitor;

  /// No description provided for @joinAsMonitor.
  ///
  /// In zh, this message translates to:
  /// **'以監控模式加入'**
  String get joinAsMonitor;

  /// No description provided for @joinAsMonitorDescription.
  ///
  /// In zh, this message translates to:
  /// **'監控：不錄影、不佔相機位置，只看各台相機的畫面（例如場邊的平板）'**
  String get joinAsMonitorDescription;

  /// No description provided for @joinRoomAsMonitorShort.
  ///
  /// In zh, this message translates to:
  /// **'監控'**
  String get joinRoomAsMonitorShort;

  /// No description provided for @monitorWatchesOnly.
  ///
  /// In zh, this message translates to:
  /// **'只看各台相機畫面，不錄影'**
  String get monitorWatchesOnly;

  /// No description provided for @localRecording.
  ///
  /// In zh, this message translates to:
  /// **'本機參與錄影'**
  String get localRecording;

  /// No description provided for @localRecordingAnalysisDescription.
  ///
  /// In zh, this message translates to:
  /// **'停止錄影後，這台 iPhone 會執行完整 Local 分析，再同步原始影片與結果。'**
  String get localRecordingAnalysisDescription;

  /// No description provided for @localRecordingSingleCameraOnly.
  ///
  /// In zh, this message translates to:
  /// **'Local 現場錄影目前只支援一台 iPhone、一個相機；多相機房間仍使用 Server 分析。'**
  String get localRecordingSingleCameraOnly;

  /// No description provided for @localAnalysisInProgress.
  ///
  /// In zh, this message translates to:
  /// **'正在執行 Local 分析...'**
  String get localAnalysisInProgress;

  /// No description provided for @localAnalysisFailed.
  ///
  /// In zh, this message translates to:
  /// **'Local 分析失敗，錄影檔已保留，可重新嘗試。'**
  String get localAnalysisFailed;

  /// No description provided for @retryLocalAnalysis.
  ///
  /// In zh, this message translates to:
  /// **'重試 Local'**
  String get retryLocalAnalysis;

  /// No description provided for @changeCameraPosition.
  ///
  /// In zh, this message translates to:
  /// **'更改相機位置:'**
  String get changeCameraPosition;

  /// No description provided for @connectedDevices.
  ///
  /// In zh, this message translates to:
  /// **'已連線設備清單:'**
  String get connectedDevices;

  /// No description provided for @waitingForConnection.
  ///
  /// In zh, this message translates to:
  /// **'等待連線中...'**
  String get waitingForConnection;

  /// No description provided for @roomHost.
  ///
  /// In zh, this message translates to:
  /// **'主控手機'**
  String get roomHost;

  /// No description provided for @recordingInProgress.
  ///
  /// In zh, this message translates to:
  /// **'正在錄影中...'**
  String get recordingInProgress;

  /// No description provided for @stopRecordingAndUpload.
  ///
  /// In zh, this message translates to:
  /// **'停止錄影並上傳'**
  String get stopRecordingAndUpload;

  /// No description provided for @startSyncRecording.
  ///
  /// In zh, this message translates to:
  /// **'開始同步錄影'**
  String get startSyncRecording;

  /// No description provided for @requestControl.
  ///
  /// In zh, this message translates to:
  /// **'要求主控權'**
  String get requestControl;

  /// No description provided for @takeControl.
  ///
  /// In zh, this message translates to:
  /// **'取得主控權'**
  String get takeControl;

  /// No description provided for @waitingForControlApproval.
  ///
  /// In zh, this message translates to:
  /// **'等待主控手機審核中...'**
  String get waitingForControlApproval;

  /// No description provided for @leaveRoom.
  ///
  /// In zh, this message translates to:
  /// **'離開房間'**
  String get leaveRoom;

  /// No description provided for @controlTransferRequest.
  ///
  /// In zh, this message translates to:
  /// **'主控權轉移要求'**
  String get controlTransferRequest;

  /// No description provided for @controlTransferMessage.
  ///
  /// In zh, this message translates to:
  /// **'設備 {id} 正在要求此房間的主控權，您同意轉移嗎？'**
  String controlTransferMessage(String id);

  /// No description provided for @approve.
  ///
  /// In zh, this message translates to:
  /// **'同意'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In zh, this message translates to:
  /// **'拒絕'**
  String get reject;

  /// No description provided for @uploadSeparately.
  ///
  /// In zh, this message translates to:
  /// **'分別上傳'**
  String get uploadSeparately;

  /// No description provided for @uploadAll.
  ///
  /// In zh, this message translates to:
  /// **'一起上傳'**
  String get uploadAll;

  /// No description provided for @date.
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get date;

  /// No description provided for @time.
  ///
  /// In zh, this message translates to:
  /// **'時間'**
  String get time;

  /// No description provided for @camera.
  ///
  /// In zh, this message translates to:
  /// **'相機'**
  String get camera;

  /// No description provided for @cameraRoleRunway.
  ///
  /// In zh, this message translates to:
  /// **'助跑道'**
  String get cameraRoleRunway;

  /// No description provided for @cameraRolePit.
  ///
  /// In zh, this message translates to:
  /// **'沙坑・踏板'**
  String get cameraRolePit;

  /// No description provided for @cameraWithRole.
  ///
  /// In zh, this message translates to:
  /// **'{camera}（{role}）'**
  String cameraWithRole(String camera, String role);

  /// No description provided for @cameraRoleBadge.
  ///
  /// In zh, this message translates to:
  /// **'{camera}：拍{role}'**
  String cameraRoleBadge(String camera, String role);

  /// No description provided for @cameraRoleRunwayHint.
  ///
  /// In zh, this message translates to:
  /// **'助跑機：框住起跳線前約 10 m 的助跑道，畫面要拍到起跳線'**
  String get cameraRoleRunwayHint;

  /// No description provided for @cameraRolePitHint.
  ///
  /// In zh, this message translates to:
  /// **'沙坑機：框住整個沙坑，畫面要拍到白色踏板'**
  String get cameraRolePitHint;

  /// No description provided for @clickToUpload.
  ///
  /// In zh, this message translates to:
  /// **'點擊上傳'**
  String get clickToUpload;

  /// No description provided for @upload.
  ///
  /// In zh, this message translates to:
  /// **'上傳'**
  String get upload;

  /// No description provided for @newRecord.
  ///
  /// In zh, this message translates to:
  /// **'新增紀錄'**
  String get newRecord;

  /// No description provided for @selectRecord.
  ///
  /// In zh, this message translates to:
  /// **'選擇紀錄'**
  String get selectRecord;

  /// No description provided for @pleaseSelectRecordToUpload.
  ///
  /// In zh, this message translates to:
  /// **'請選擇欲上傳的紀錄'**
  String get pleaseSelectRecordToUpload;

  /// No description provided for @cameraIndexNumber.
  ///
  /// In zh, this message translates to:
  /// **'第幾個相機'**
  String get cameraIndexNumber;

  /// No description provided for @pleaseSelectRunnerFirst.
  ///
  /// In zh, this message translates to:
  /// **'請先選擇選手'**
  String get pleaseSelectRunnerFirst;

  /// No description provided for @pleaseUploadAllVideos.
  ///
  /// In zh, this message translates to:
  /// **'請上傳所有視頻'**
  String get pleaseUploadAllVideos;

  /// No description provided for @noUnanalyzedRecords.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有未分析的紀錄'**
  String get noUnanalyzedRecords;

  /// No description provided for @switchLens.
  ///
  /// In zh, this message translates to:
  /// **'更換鏡頭'**
  String get switchLens;

  /// No description provided for @pleaseSelectRunnerToRecord.
  ///
  /// In zh, this message translates to:
  /// **'請先選擇選手才能開始錄影'**
  String get pleaseSelectRunnerToRecord;

  /// No description provided for @camerasNotAllConnected.
  ///
  /// In zh, this message translates to:
  /// **'尚有相機未連線 (目前: {current}/{total})'**
  String camerasNotAllConnected(int current, int total);

  /// No description provided for @camerasNotAllReady.
  ///
  /// In zh, this message translates to:
  /// **'部分相機尚未橫放裝置 (未就緒)'**
  String get camerasNotAllReady;

  /// No description provided for @autoUploading.
  ///
  /// In zh, this message translates to:
  /// **'自動上傳中...'**
  String get autoUploading;

  /// No description provided for @pleaseHoldDeviceHorizontally.
  ///
  /// In zh, this message translates to:
  /// **'請橫放裝置錄製'**
  String get pleaseHoldDeviceHorizontally;

  /// No description provided for @pleaseSetAnchorFullscreen.
  ///
  /// In zh, this message translates to:
  /// **'請進入全螢幕設定錨點'**
  String get pleaseSetAnchorFullscreen;

  /// No description provided for @noVideoData.
  ///
  /// In zh, this message translates to:
  /// **'無影片資料'**
  String get noVideoData;

  /// No description provided for @analysisFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'分析失敗！'**
  String get analysisFailedTitle;

  /// No description provided for @analysisFailedDescription.
  ///
  /// In zh, this message translates to:
  /// **'此次影片分析失敗，可以在操作卡片按「重新分析」，或刪除這一趟'**
  String get analysisFailedDescription;

  /// No description provided for @metricDistance.
  ///
  /// In zh, this message translates to:
  /// **'距離'**
  String get metricDistance;

  /// No description provided for @metricVelocity.
  ///
  /// In zh, this message translates to:
  /// **'速度'**
  String get metricVelocity;

  /// No description provided for @metricAcceleration.
  ///
  /// In zh, this message translates to:
  /// **'加速度'**
  String get metricAcceleration;

  /// No description provided for @metricDistanceUnit.
  ///
  /// In zh, this message translates to:
  /// **'距離 (m)'**
  String get metricDistanceUnit;

  /// No description provided for @metricVelocityUnit.
  ///
  /// In zh, this message translates to:
  /// **'速度 (m/s)'**
  String get metricVelocityUnit;

  /// No description provided for @metricAccelerationUnit.
  ///
  /// In zh, this message translates to:
  /// **'加速度 (m/s²)'**
  String get metricAccelerationUnit;

  /// No description provided for @timeWithUnit.
  ///
  /// In zh, this message translates to:
  /// **'時間 (s)'**
  String get timeWithUnit;

  /// No description provided for @chartKneeAngle.
  ///
  /// In zh, this message translates to:
  /// **'膝關節角度'**
  String get chartKneeAngle;

  /// No description provided for @chartHipAngle.
  ///
  /// In zh, this message translates to:
  /// **'髖關節角度'**
  String get chartHipAngle;

  /// No description provided for @chartElbowFlexion.
  ///
  /// In zh, this message translates to:
  /// **'手肘彎曲角度'**
  String get chartElbowFlexion;

  /// No description provided for @chartPelvisTorsoAngle.
  ///
  /// In zh, this message translates to:
  /// **'骨盆軀幹角度'**
  String get chartPelvisTorsoAngle;

  /// No description provided for @angleUnit.
  ///
  /// In zh, this message translates to:
  /// **'角度 (度)'**
  String get angleUnit;

  /// No description provided for @legendLeft.
  ///
  /// In zh, this message translates to:
  /// **'左側'**
  String get legendLeft;

  /// No description provided for @legendRight.
  ///
  /// In zh, this message translates to:
  /// **'右側'**
  String get legendRight;

  /// No description provided for @longJumpMode.
  ///
  /// In zh, this message translates to:
  /// **'跳遠模式'**
  String get longJumpMode;

  /// No description provided for @longJumpModeDescription.
  ///
  /// In zh, this message translates to:
  /// **'使用錨點幾何與起跳前腳步校正偵測起跳、最長騰空及落地；錨點範圍須涵蓋跑道與沙坑'**
  String get longJumpModeDescription;

  /// No description provided for @longJumpServerOnly.
  ///
  /// In zh, this message translates to:
  /// **'跳遠目前只支援 Server 分析。'**
  String get longJumpServerOnly;

  /// No description provided for @viewUploadedVideo.
  ///
  /// In zh, this message translates to:
  /// **'查看影片'**
  String get viewUploadedVideo;

  /// No description provided for @runningDirection.
  ///
  /// In zh, this message translates to:
  /// **'跑步方向'**
  String get runningDirection;

  /// No description provided for @runningDirectionAuto.
  ///
  /// In zh, this message translates to:
  /// **'自動判斷'**
  String get runningDirectionAuto;

  /// No description provided for @leftToRight.
  ///
  /// In zh, this message translates to:
  /// **'從左到右'**
  String get leftToRight;

  /// No description provided for @rightToLeft.
  ///
  /// In zh, this message translates to:
  /// **'從右到左'**
  String get rightToLeft;

  /// No description provided for @runningDirectionDescription.
  ///
  /// In zh, this message translates to:
  /// **'選手在畫面中往哪邊跑。選了方向，分析時會排除往反方向移動的人；不確定就選「自動判斷」。'**
  String get runningDirectionDescription;

  /// No description provided for @tourStep.
  ///
  /// In zh, this message translates to:
  /// **'步驟 {current} / {total}'**
  String tourStep(int current, int total);

  /// No description provided for @tourPrevious.
  ///
  /// In zh, this message translates to:
  /// **'上一步'**
  String get tourPrevious;

  /// No description provided for @tourNext.
  ///
  /// In zh, this message translates to:
  /// **'下一步'**
  String get tourNext;

  /// No description provided for @tourSkip.
  ///
  /// In zh, this message translates to:
  /// **'跳過導覽'**
  String get tourSkip;

  /// No description provided for @tourFinish.
  ///
  /// In zh, this message translates to:
  /// **'完成導覽'**
  String get tourFinish;

  /// No description provided for @tourHelp.
  ///
  /// In zh, this message translates to:
  /// **'操作指引'**
  String get tourHelp;

  /// No description provided for @tourReplay.
  ///
  /// In zh, this message translates to:
  /// **'重新觀看教學'**
  String get tourReplay;

  /// No description provided for @tourNavSidebarTitle.
  ///
  /// In zh, this message translates to:
  /// **'主選單導覽列'**
  String get tourNavSidebarTitle;

  /// No description provided for @tourNavSidebarDesc.
  ///
  /// In zh, this message translates to:
  /// **'可在此快速切換「跑步分析」、「影片上傳」與「同步錄影」三大功能模組。'**
  String get tourNavSidebarDesc;

  /// No description provided for @tourNavLangTitle.
  ///
  /// In zh, this message translates to:
  /// **'多國語系切換'**
  String get tourNavLangTitle;

  /// No description provided for @tourNavLangDesc.
  ///
  /// In zh, this message translates to:
  /// **'支援繁體中文與 English 即時切換，系統也會自動辨識瀏覽器預設語系。'**
  String get tourNavLangDesc;

  /// No description provided for @tourNavHelpTitle.
  ///
  /// In zh, this message translates to:
  /// **'隨時開啟操作指引'**
  String get tourNavHelpTitle;

  /// No description provided for @tourNavHelpDesc.
  ///
  /// In zh, this message translates to:
  /// **'在任何畫面點擊「❓」即可重新啟動該頁面的步驟式操作說明。'**
  String get tourNavHelpDesc;

  /// No description provided for @tourPlaybackRunnerTitle.
  ///
  /// In zh, this message translates to:
  /// **'選手選擇與切換'**
  String get tourPlaybackRunnerTitle;

  /// No description provided for @tourPlaybackRunnerDesc.
  ///
  /// In zh, this message translates to:
  /// **'點擊此處可下拉選擇欲查看的選手，並載入該選手的所有歷史分析紀錄。'**
  String get tourPlaybackRunnerDesc;

  /// No description provided for @tourPlaybackSidebarToggleTitle.
  ///
  /// In zh, this message translates to:
  /// **'側邊欄收摺與展開'**
  String get tourPlaybackSidebarToggleTitle;

  /// No description provided for @tourPlaybackSidebarToggleDesc.
  ///
  /// In zh, this message translates to:
  /// **'點擊此圖示按鈕可快速收摺或展開左側的歷史分析紀錄面板，釋放更多空間以檢視影像與圖表。'**
  String get tourPlaybackSidebarToggleDesc;

  /// No description provided for @tourPlaybackHistoryTitle.
  ///
  /// In zh, this message translates to:
  /// **'歷史紀錄列表'**
  String get tourPlaybackHistoryTitle;

  /// No description provided for @tourPlaybackHistoryDesc.
  ///
  /// In zh, this message translates to:
  /// **'列出該選手的所有跑步分析場次，點擊可切換至不同紀錄。'**
  String get tourPlaybackHistoryDesc;

  /// No description provided for @tourPlaybackMobileRecordTitle.
  ///
  /// In zh, this message translates to:
  /// **'開啟歷史紀錄選單'**
  String get tourPlaybackMobileRecordTitle;

  /// No description provided for @tourPlaybackMobileRecordDesc.
  ///
  /// In zh, this message translates to:
  /// **'點擊此卡片可開啟該選手的歷史分析紀錄列表，切換至不同紀錄場次。'**
  String get tourPlaybackMobileRecordDesc;

  /// No description provided for @tourPlaybackPlayerTitle.
  ///
  /// In zh, this message translates to:
  /// **'連續跑步影像播放器'**
  String get tourPlaybackPlayerTitle;

  /// No description provided for @tourPlaybackPlayerDesc.
  ///
  /// In zh, this message translates to:
  /// **'依序串接各相機機位的連續跑步動態影像，拖曳時間軸可與運動學圖表即時連動同步分析。'**
  String get tourPlaybackPlayerDesc;

  /// No description provided for @tourPlaybackInfoTitle.
  ///
  /// In zh, this message translates to:
  /// **'動作與統計資訊'**
  String get tourPlaybackInfoTitle;

  /// No description provided for @tourPlaybackInfoDesc.
  ///
  /// In zh, this message translates to:
  /// **'呈現步頻、步幅、平均速度、總時間等關鍵數據與分析狀態。'**
  String get tourPlaybackInfoDesc;

  /// No description provided for @tourPlaybackChartsTitle.
  ///
  /// In zh, this message translates to:
  /// **'運動學指標與關節角度圖表'**
  String get tourPlaybackChartsTitle;

  /// No description provided for @tourPlaybackChartsDesc.
  ///
  /// In zh, this message translates to:
  /// **'包含距離、速度、加速度與各關節（膝/髖/手肘/軀幹）隨時間變化的波形曲線，支援點擊展開收摺與懸浮數值查看。'**
  String get tourPlaybackChartsDesc;

  /// No description provided for @tourPlaybackActionsTitle.
  ///
  /// In zh, this message translates to:
  /// **'操作功能與報表匯出'**
  String get tourPlaybackActionsTitle;

  /// No description provided for @tourPlaybackActionsDesc.
  ///
  /// In zh, this message translates to:
  /// **'提供下載 PDF 跑步分析綜合報告、匯出 CSV 關節運動學原始數據，以及刪除此筆分析場次的功能。'**
  String get tourPlaybackActionsDesc;

  /// No description provided for @tourRecordMasterTitle.
  ///
  /// In zh, this message translates to:
  /// **'主控手機：建立房間'**
  String get tourRecordMasterTitle;

  /// No description provided for @tourRecordMasterDesc.
  ///
  /// In zh, this message translates to:
  /// **'要當主控手機的裝置，在此設定預期參與的相機總數 (1~7 台)，點擊「建立錄影房間」生成專屬房號。'**
  String get tourRecordMasterDesc;

  /// No description provided for @tourRecordSlaveTitle.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機：加入房間與機位'**
  String get tourRecordSlaveTitle;

  /// No description provided for @tourRecordSlaveDesc.
  ///
  /// In zh, this message translates to:
  /// **'作為各視角相機的錄影手機，在此輸入主控手機生成的房號並選擇負責的相機機位（如相機 2）後加入房間。'**
  String get tourRecordSlaveDesc;

  /// No description provided for @tourRecordConfigTitle.
  ///
  /// In zh, this message translates to:
  /// **'主控手機：參數配置與選手設定'**
  String get tourRecordConfigTitle;

  /// No description provided for @tourRecordConfigDesc.
  ///
  /// In zh, this message translates to:
  /// **'主控手機可指定選手、預期相機總數 (1~7 台)、幀率 (FPS) 與備註資訊。'**
  String get tourRecordConfigDesc;

  /// No description provided for @tourRecordLocalTitle.
  ///
  /// In zh, this message translates to:
  /// **'主控手機：本機鏡頭錄影'**
  String get tourRecordLocalTitle;

  /// No description provided for @tourRecordLocalDesc.
  ///
  /// In zh, this message translates to:
  /// **'主控手機亦可作為其中一台相機機位參與錄影，開啟開關後可指派主控手機鏡頭所負責的相機機位編號。'**
  String get tourRecordLocalDesc;

  /// No description provided for @tourRecordDevicesTitle.
  ///
  /// In zh, this message translates to:
  /// **'連線設備清單與機位就緒'**
  String get tourRecordDevicesTitle;

  /// No description provided for @tourRecordDevicesDesc.
  ///
  /// In zh, this message translates to:
  /// **'即時監控主控手機與所有錄影手機連線狀態。各相機裝置將手機水平橫放並完成跑道校正後，即會亮起綠燈代表已就緒。'**
  String get tourRecordDevicesDesc;

  /// No description provided for @tourRecordCameraTitle.
  ///
  /// In zh, this message translates to:
  /// **'相機即時預覽與進入全螢幕'**
  String get tourRecordCameraTitle;

  /// No description provided for @tourRecordCameraDesc.
  ///
  /// In zh, this message translates to:
  /// **'呈現即時相機畫面，支援鏡頭切換與變焦拉桿。點擊右上角全螢幕按鈕即可放大進入全螢幕畫面。'**
  String get tourRecordCameraDesc;

  /// No description provided for @tourRecordAnchorToggleTitle.
  ///
  /// In zh, this message translates to:
  /// **'全螢幕相機與啟動錨點設定'**
  String get tourRecordAnchorToggleTitle;

  /// No description provided for @tourRecordAnchorToggleDesc.
  ///
  /// In zh, this message translates to:
  /// **'進入全螢幕相機後，點擊左上角「設定錨點」按鈕，系統將自動擷取即時畫面並進入跑道空間校正模式。'**
  String get tourRecordAnchorToggleDesc;

  /// No description provided for @tourRecordAnchorPointsTitle.
  ///
  /// In zh, this message translates to:
  /// **'跑道六點空間校正'**
  String get tourRecordAnchorPointsTitle;

  /// No description provided for @tourRecordAnchorPointsDesc.
  ///
  /// In zh, this message translates to:
  /// **'在凍結畫面上依序點擊四個角，再把中間的 5、6 拖到你量好的標記上（任何一點都可以直接拖曳微調），6 點都放好後點擊「確認錨點」。'**
  String get tourRecordAnchorPointsDesc;

  /// No description provided for @tourRecordAnchorPointsDescMobile.
  ///
  /// In zh, this message translates to:
  /// **'點選下方「點 1 (左上)」至「點 4 (左下)」按鈕切換目標，在全螢幕畫面上點擊或拖曳標註四個角；接著把 5、6 拖到你量好的標記上，完成後點擊「確認錨點」。'**
  String get tourRecordAnchorPointsDescMobile;

  /// No description provided for @tourRecordDistanceDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'填入現場量的實際距離'**
  String get tourRecordDistanceDialogTitle;

  /// No description provided for @tourRecordDistanceDialogDesc.
  ///
  /// In zh, this message translates to:
  /// **'照現場量的，填點 1 到點 5、點 5 到點 2、點 1 到點 4 的實際距離（公尺），按「確認並套用」。'**
  String get tourRecordDistanceDialogDesc;

  /// No description provided for @tourRecordFullscreenRecordTitle.
  ///
  /// In zh, this message translates to:
  /// **'主控手機：全螢幕同步錄影'**
  String get tourRecordFullscreenRecordTitle;

  /// No description provided for @tourRecordFullscreenRecordDesc.
  ///
  /// In zh, this message translates to:
  /// **'主控手機在全螢幕相機畫面下，亦可直接點擊右下角的紅色錄影按鈕啟動所有相機同步錄影，無需返回房間主畫面。'**
  String get tourRecordFullscreenRecordDesc;

  /// No description provided for @tourRecordAnchorDoneTitle.
  ///
  /// In zh, this message translates to:
  /// **'校正完成與返回房間'**
  String get tourRecordAnchorDoneTitle;

  /// No description provided for @tourRecordAnchorDoneDesc.
  ///
  /// In zh, this message translates to:
  /// **'儲存後畫面回復即時相機預覽，左上角顯示綠色「錨點已設定」標籤。點擊右上角按鈕即可離開全螢幕返回房間。'**
  String get tourRecordAnchorDoneDesc;

  /// No description provided for @tourRecordButtonTitle.
  ///
  /// In zh, this message translates to:
  /// **'要求主控權與一鍵同步錄影'**
  String get tourRecordButtonTitle;

  /// No description provided for @tourRecordButtonDesc.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機可隨時點擊「要求主控權」升級為主控手機。全員就緒後由主控手機一鍵發送同步錄影指令，錄影結束後所有相機並行自動上傳！'**
  String get tourRecordButtonDesc;

  /// No description provided for @tourRecordMasterButtonTitle.
  ///
  /// In zh, this message translates to:
  /// **'主控手機：一鍵同步錄影與並行上傳'**
  String get tourRecordMasterButtonTitle;

  /// No description provided for @tourRecordMasterButtonDesc.
  ///
  /// In zh, this message translates to:
  /// **'待所有機位設備皆完成校正並就緒（綠燈），由主控手機點擊紅色「開始錄影」按鈕即可同步啟動所有相機，錄影結束後全機位自動並行上傳！'**
  String get tourRecordMasterButtonDesc;

  /// No description provided for @tourRecordSlaveButtonTitle.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機：等待指令與要求主控權'**
  String get tourRecordSlaveButtonTitle;

  /// No description provided for @tourRecordSlaveButtonDesc.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機將等待主控手機發送同步錄影指令；若現場有需求，錄影手機亦可點擊「要求主控權」升級為主控手機接管全場控制！'**
  String get tourRecordSlaveButtonDesc;

  /// No description provided for @tourRecordSlaveCameraPosTitle.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機：更改相機機位'**
  String get tourRecordSlaveCameraPosTitle;

  /// No description provided for @tourRecordSlaveCameraPosDesc.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機加入房間後，若需切換負責的相機視角（例如改為相機 3），可在此下拉選單隨時切換，系統將即時同步更新機位配置。'**
  String get tourRecordSlaveCameraPosDesc;

  /// No description provided for @tourRecordRequestControlTitle.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機：要求主控權'**
  String get tourRecordRequestControlTitle;

  /// No description provided for @tourRecordRequestControlDesc.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機完成空間校正並確認就緒後，將等待主控手機發送錄影指令；若現場需要變更操作者，可點擊此按鈕向主控手機「要求主控權」，經主控手機確認同意後即可接管房間轉為主控手機身份。'**
  String get tourRecordRequestControlDesc;

  /// No description provided for @tourRecordLeaveRoomTitle.
  ///
  /// In zh, this message translates to:
  /// **'離開房間'**
  String get tourRecordLeaveRoomTitle;

  /// No description provided for @tourRecordLeaveRoomDesc.
  ///
  /// In zh, this message translates to:
  /// **'點擊此按鈕可中斷目前房間連線並返回錄影首頁。若為主控手機離開將會結束該房間連線，錄影手機離開則僅退出本機連線。'**
  String get tourRecordLeaveRoomDesc;

  /// No description provided for @tourRecordChoicePrompt.
  ///
  /// In zh, this message translates to:
  /// **'請選擇欲說明的流程：'**
  String get tourRecordChoicePrompt;

  /// No description provided for @tourRecordChoiceBoth.
  ///
  /// In zh, this message translates to:
  /// **'兩者皆看'**
  String get tourRecordChoiceBoth;

  /// No description provided for @tourRecordChoiceMaster.
  ///
  /// In zh, this message translates to:
  /// **'僅看「主控手機」'**
  String get tourRecordChoiceMaster;

  /// No description provided for @tourRecordChoiceSlave.
  ///
  /// In zh, this message translates to:
  /// **'僅看「錄影手機」'**
  String get tourRecordChoiceSlave;

  /// No description provided for @tourRecordRoomInfoTitle.
  ///
  /// In zh, this message translates to:
  /// **'房間號碼與目前身分'**
  String get tourRecordRoomInfoTitle;

  /// No description provided for @tourRecordRoomInfoDesc.
  ///
  /// In zh, this message translates to:
  /// **'進入房間後，頂部清楚標示當前專屬「房間號碼」（提供其他相機裝置輸入加入）以及本機在此房間中的「目前身分」（主控手機或錄影手機）。'**
  String get tourRecordRoomInfoDesc;

  /// No description provided for @tourRecordMasterRoomInfoDesc.
  ///
  /// In zh, this message translates to:
  /// **'建立房間後生成專屬「房間號碼」，並標記為「主控手機」身分。其他相機裝置輸入此房號即可加入此連線房間。'**
  String get tourRecordMasterRoomInfoDesc;

  /// No description provided for @tourRecordSlaveRoomInfoDesc.
  ///
  /// In zh, this message translates to:
  /// **'成功加入房間後，頂部顯示當前連線之「房間號碼」與「錄影手機」身分標籤，確認已正確連入主控手機所建立之錄影房間。'**
  String get tourRecordSlaveRoomInfoDesc;

  /// No description provided for @tourRecordShareTitle.
  ///
  /// In zh, this message translates to:
  /// **'邀請相機加入（QR Code 與連結）'**
  String get tourRecordShareTitle;

  /// No description provided for @tourRecordShareDesc.
  ///
  /// In zh, this message translates to:
  /// **'主控手機可點擊「分享房間」產生專屬 QR Code 供其他手機掃描，或點擊「複製連結」發送加入房間網址，其他裝置開啟後將自動進入此房間進行同步錄影。'**
  String get tourRecordShareDesc;

  /// No description provided for @tourRecordInquiryTitle.
  ///
  /// In zh, this message translates to:
  /// **'請選擇欲導覽的錄影流程'**
  String get tourRecordInquiryTitle;

  /// No description provided for @tourRecordInquirySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'主控手機與錄影手機的初始操作流程不同，請選擇您欲了解的角色模式：'**
  String get tourRecordInquirySubtitle;

  /// No description provided for @tourRecordInquiryBothTitle.
  ///
  /// In zh, this message translates to:
  /// **'兩者皆看 (完整流程)'**
  String get tourRecordInquiryBothTitle;

  /// No description provided for @tourRecordInquiryBothDesc.
  ///
  /// In zh, this message translates to:
  /// **'完整檢視主控手機與錄影手機雙方的所有操作步驟與協作流程。'**
  String get tourRecordInquiryBothDesc;

  /// No description provided for @tourRecordInquiryBothSteps.
  ///
  /// In zh, this message translates to:
  /// **'共 17 步驟'**
  String get tourRecordInquiryBothSteps;

  /// No description provided for @tourRecordInquiryMasterTitle.
  ///
  /// In zh, this message translates to:
  /// **'主控手機流程'**
  String get tourRecordInquiryMasterTitle;

  /// No description provided for @tourRecordInquiryMasterDesc.
  ///
  /// In zh, this message translates to:
  /// **'建立房間、全域參數配置、監控各機位狀態、跑道空間校正與一鍵同步錄影。'**
  String get tourRecordInquiryMasterDesc;

  /// No description provided for @tourRecordInquiryMasterSteps.
  ///
  /// In zh, this message translates to:
  /// **'共 14 步驟'**
  String get tourRecordInquiryMasterSteps;

  /// No description provided for @tourRecordInquirySlaveTitle.
  ///
  /// In zh, this message translates to:
  /// **'錄影手機流程'**
  String get tourRecordInquirySlaveTitle;

  /// No description provided for @tourRecordInquirySlaveDesc.
  ///
  /// In zh, this message translates to:
  /// **'輸入房號加入指定機位、確認設備就緒、跑道空間校正與隨時要求主控權。'**
  String get tourRecordInquirySlaveDesc;

  /// No description provided for @tourRecordInquirySlaveSteps.
  ///
  /// In zh, this message translates to:
  /// **'共 11 步驟'**
  String get tourRecordInquirySlaveSteps;

  /// No description provided for @tourRecordInquiryStartButton.
  ///
  /// In zh, this message translates to:
  /// **'開始導覽'**
  String get tourRecordInquiryStartButton;

  /// No description provided for @tourUploadTabsTitle.
  ///
  /// In zh, this message translates to:
  /// **'上傳模式選擇'**
  String get tourUploadTabsTitle;

  /// No description provided for @tourUploadTabsDesc.
  ///
  /// In zh, this message translates to:
  /// **'提供「一次上傳所有視角」（單人多機同步上傳）與「分批上傳」（各相機分別上傳或接續未完成紀錄）兩種工作模式。'**
  String get tourUploadTabsDesc;

  /// No description provided for @tourUploadRunnerTitle.
  ///
  /// In zh, this message translates to:
  /// **'選手身分選取'**
  String get tourUploadRunnerTitle;

  /// No description provided for @tourUploadRunnerDesc.
  ///
  /// In zh, this message translates to:
  /// **'可切換「選擇選手」從下拉清單快速選取，或切換「新增選手」直接輸入選手姓名建立新檔案。'**
  String get tourUploadRunnerDesc;

  /// No description provided for @tourUploadConfigTitle.
  ///
  /// In zh, this message translates to:
  /// **'拍攝參數與錄影配置'**
  String get tourUploadConfigTitle;

  /// No description provided for @tourUploadConfigDesc.
  ///
  /// In zh, this message translates to:
  /// **'設定影片拍攝日期與時間、預期機位總數 (1~7 台)、相機幀率 (FPS) 及相關備註資訊。'**
  String get tourUploadConfigDesc;

  /// No description provided for @tourUploadVideoTitle.
  ///
  /// In zh, this message translates to:
  /// **'影片檔案選取與預覽'**
  String get tourUploadVideoTitle;

  /// No description provided for @tourUploadVideoDesc.
  ///
  /// In zh, this message translates to:
  /// **'選取各機位所拍攝的影片檔案，支援 MP4、MOV、AVI、MKV、WebM、M4V 等多種主流格式並即時產生預覽縮圖。'**
  String get tourUploadVideoDesc;

  /// No description provided for @tourUploadAnchorTitle.
  ///
  /// In zh, this message translates to:
  /// **'跑道空間錨點校正'**
  String get tourUploadAnchorTitle;

  /// No description provided for @tourUploadAnchorDesc.
  ///
  /// In zh, this message translates to:
  /// **'於影片首幀依序點擊標註跑道四角點（左上、右上、右下、左下）並輸入實際公尺距離，建立精準空間坐標系（中線點自動計算產生，亦可拖曳微調）。'**
  String get tourUploadAnchorDesc;

  /// No description provided for @tourUploadAnchorDescMobile.
  ///
  /// In zh, this message translates to:
  /// **'點選下方「點 1 (左上)」至「點 6 (中下)」按鈕選定目標錨點，於影片畫面上點擊或拖曳標註跑道各點，並輸入實際公尺距離以建立空間坐標系。'**
  String get tourUploadAnchorDescMobile;

  /// No description provided for @tourUploadSubmitTitle.
  ///
  /// In zh, this message translates to:
  /// **'上傳並啟動 AI 分析'**
  String get tourUploadSubmitTitle;

  /// No description provided for @tourUploadSubmitDesc.
  ///
  /// In zh, this message translates to:
  /// **'點擊後將影片與錨點資料提交至後端，自動執行骨架追蹤、姿勢估計與運動學運算流水線。'**
  String get tourUploadSubmitDesc;

  /// No description provided for @tourUploadSepTabsTitle.
  ///
  /// In zh, this message translates to:
  /// **'分批工作模式切換'**
  String get tourUploadSepTabsTitle;

  /// No description provided for @tourUploadSepTabsDesc.
  ///
  /// In zh, this message translates to:
  /// **'分批上傳提供「新增紀錄」（建立全新場次）與「選擇紀錄」（接續未完成場次）兩種途徑。可點選下方選項切換流程，點擊「下一步」開始導覽。'**
  String get tourUploadSepTabsDesc;

  /// No description provided for @tourUploadSepNewTitle.
  ///
  /// In zh, this message translates to:
  /// **'新增紀錄（拍攝參數設定）'**
  String get tourUploadSepNewTitle;

  /// No description provided for @tourUploadSepNewDesc.
  ///
  /// In zh, this message translates to:
  /// **'設定全新場次的錄製日期與時間、預期相機總數 (1~7 台)、FPS 與備註，從第 1 台相機開始依序上傳。'**
  String get tourUploadSepNewDesc;

  /// No description provided for @tourUploadSepSelectTitle.
  ///
  /// In zh, this message translates to:
  /// **'選擇紀錄（接續未完成場次）'**
  String get tourUploadSepSelectTitle;

  /// No description provided for @tourUploadSepSelectDesc.
  ///
  /// In zh, this message translates to:
  /// **'列出該選手先前尚未上傳齊全的歷史場次（如已傳機位 1、尚缺機位 2 與 3），選取後即可接續補傳剩餘機位。'**
  String get tourUploadSepSelectDesc;

  /// No description provided for @tourUploadSepCameraTitle.
  ///
  /// In zh, this message translates to:
  /// **'當前相機機位選取'**
  String get tourUploadSepCameraTitle;

  /// No description provided for @tourUploadSepCameraDesc.
  ///
  /// In zh, this message translates to:
  /// **'從下拉選單切換目前欲上傳的相機編號（如相機 1 至相機 5）。'**
  String get tourUploadSepCameraDesc;

  /// No description provided for @tourUploadSepVideoTitle.
  ///
  /// In zh, this message translates to:
  /// **'單機位影片檔案選取'**
  String get tourUploadSepVideoTitle;

  /// No description provided for @tourUploadSepVideoDesc.
  ///
  /// In zh, this message translates to:
  /// **'點擊選取或拖曳該機位所對應的影片檔案，支援 MP4、MOV、AVI 等主流格式並預覽首幀縮圖。'**
  String get tourUploadSepVideoDesc;

  /// No description provided for @tourUploadSepSubmitTitle.
  ///
  /// In zh, this message translates to:
  /// **'分批提交與分析啟動'**
  String get tourUploadSepSubmitTitle;

  /// No description provided for @tourUploadSepSubmitDesc.
  ///
  /// In zh, this message translates to:
  /// **'點擊上傳目前機位影片；待所有機位影片皆上傳完畢後，系統將自動合併並啟動 AI 運動學分析。'**
  String get tourUploadSepSubmitDesc;

  /// No description provided for @tourUploadSepChoicePrompt.
  ///
  /// In zh, this message translates to:
  /// **'請選擇欲說明的流程：'**
  String get tourUploadSepChoicePrompt;

  /// No description provided for @tourUploadSepChoiceBoth.
  ///
  /// In zh, this message translates to:
  /// **'兩者皆看'**
  String get tourUploadSepChoiceBoth;

  /// No description provided for @tourUploadSepChoiceNew.
  ///
  /// In zh, this message translates to:
  /// **'僅看「新增紀錄」'**
  String get tourUploadSepChoiceNew;

  /// No description provided for @tourUploadSepChoiceSelect.
  ///
  /// In zh, this message translates to:
  /// **'僅看「選擇紀錄」'**
  String get tourUploadSepChoiceSelect;

  /// No description provided for @uncompletedRecordsPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'未分析歷史紀錄'**
  String get uncompletedRecordsPlaceholder;

  /// No description provided for @shareRoom.
  ///
  /// In zh, this message translates to:
  /// **'分享房間'**
  String get shareRoom;

  /// No description provided for @copyLink.
  ///
  /// In zh, this message translates to:
  /// **'複製連結'**
  String get copyLink;

  /// No description provided for @copyJoinLink.
  ///
  /// In zh, this message translates to:
  /// **'複製加入連結'**
  String get copyJoinLink;

  /// No description provided for @joinLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'已複製房間加入連結！'**
  String get joinLinkCopied;

  /// No description provided for @showJoinQrCode.
  ///
  /// In zh, this message translates to:
  /// **'顯示 QR Code'**
  String get showJoinQrCode;

  /// No description provided for @inviteDeviceTitle.
  ///
  /// In zh, this message translates to:
  /// **'邀請相機裝置加入'**
  String get inviteDeviceTitle;

  /// No description provided for @inviteDeviceSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'使用手機相機掃描下方 QR Code，或透過分享連結直接加入此房間'**
  String get inviteDeviceSubtitle;

  /// No description provided for @roomJoinUrl.
  ///
  /// In zh, this message translates to:
  /// **'加入連結'**
  String get roomJoinUrl;

  /// No description provided for @autoFilledRoomNumber.
  ///
  /// In zh, this message translates to:
  /// **'已自動帶入房間號碼'**
  String get autoFilledRoomNumber;

  /// No description provided for @deepLinkAppFallbackHint.
  ///
  /// In zh, this message translates to:
  /// **'若裝置已安裝 App 將優先自動開啟 App，若未安裝則由瀏覽器開啟網頁版。'**
  String get deepLinkAppFallbackHint;

  /// No description provided for @enterSessionCodeOrLink.
  ///
  /// In zh, this message translates to:
  /// **'輸入補傳代碼或貼上連結'**
  String get enterSessionCodeOrLink;

  /// No description provided for @sessionCodeInputHint.
  ///
  /// In zh, this message translates to:
  /// **'輸入 Session ID 或貼上完整連結'**
  String get sessionCodeInputHint;

  /// No description provided for @loadSession.
  ///
  /// In zh, this message translates to:
  /// **'載入'**
  String get loadSession;

  /// No description provided for @loadSessionFailed.
  ///
  /// In zh, this message translates to:
  /// **'找不到此待補傳紀錄或該紀錄已分析完成'**
  String get loadSessionFailed;

  /// No description provided for @loadSessionSuccess.
  ///
  /// In zh, this message translates to:
  /// **'已成功載入待補傳紀錄！'**
  String get loadSessionSuccess;

  /// No description provided for @copySessionCode.
  ///
  /// In zh, this message translates to:
  /// **'複製補傳代碼'**
  String get copySessionCode;

  /// No description provided for @copySessionLink.
  ///
  /// In zh, this message translates to:
  /// **'複製補傳連結'**
  String get copySessionLink;

  /// No description provided for @sessionCodeCopied.
  ///
  /// In zh, this message translates to:
  /// **'已複製補傳代碼！'**
  String get sessionCodeCopied;

  /// No description provided for @sessionLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'已複製補傳連結！'**
  String get sessionLinkCopied;

  /// No description provided for @sharedSessionBadge.
  ///
  /// In zh, this message translates to:
  /// **'外部協同補傳'**
  String get sharedSessionBadge;

  /// No description provided for @allCamerasUploadedExternalNotice.
  ///
  /// In zh, this message translates to:
  /// **'所有相機影片已全數上傳完畢！系統已自動開始 AI 運動學分析。'**
  String get allCamerasUploadedExternalNotice;

  /// No description provided for @uploadSuccessNotice.
  ///
  /// In zh, this message translates to:
  /// **'上傳完成通知'**
  String get uploadSuccessNotice;

  /// No description provided for @sessionLoadedBannerTitle.
  ///
  /// In zh, this message translates to:
  /// **'已載入外部補傳紀錄'**
  String get sessionLoadedBannerTitle;

  /// No description provided for @sessionLoadedBannerSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'選手：{runnerName} ｜ 缺機位：{missingCameras}'**
  String sessionLoadedBannerSubtitle(String runnerName, String missingCameras);

  /// No description provided for @missingCameras.
  ///
  /// In zh, this message translates to:
  /// **'缺相機 {cameras}'**
  String missingCameras(String cameras);

  /// No description provided for @selectRunnerOrEnterCodePrompt.
  ///
  /// In zh, this message translates to:
  /// **'請先選擇選手，或於上方輸入補傳代碼/連結'**
  String get selectRunnerOrEnterCodePrompt;

  /// No description provided for @slowNetworkMode.
  ///
  /// In zh, this message translates to:
  /// **'網路慢模式（背景／稍後上傳）'**
  String get slowNetworkMode;

  /// No description provided for @slowNetworkModeDesc.
  ///
  /// In zh, this message translates to:
  /// **'結束錄影後立即解鎖可拍下一位選手，影片先存入待傳佇列於背景排隊或稍後手動上傳'**
  String get slowNetworkModeDesc;

  /// No description provided for @slowNetworkModeActiveBadge.
  ///
  /// In zh, this message translates to:
  /// **'網路慢模式已啟用（結束錄影後將直接存入佇列，不阻塞下一趟錄影）'**
  String get slowNetworkModeActiveBadge;

  /// No description provided for @pauseAutoUploadToggle.
  ///
  /// In zh, this message translates to:
  /// **'暫停自動上傳（先僅暫存本機，等拍完再手動一鍵上傳）'**
  String get pauseAutoUploadToggle;

  /// No description provided for @notifyAllDevicesUpload.
  ///
  /// In zh, this message translates to:
  /// **'通知所有裝置開始上傳'**
  String get notifyAllDevicesUpload;

  /// No description provided for @stopRecordingAndQueue.
  ///
  /// In zh, this message translates to:
  /// **'結束錄影（存入待傳佇列）'**
  String get stopRecordingAndQueue;

  /// No description provided for @uploadQueueTitle.
  ///
  /// In zh, this message translates to:
  /// **'本機待上傳影片佇列'**
  String get uploadQueueTitle;

  /// No description provided for @uploadAllQueued.
  ///
  /// In zh, this message translates to:
  /// **'全部開始上傳'**
  String get uploadAllQueued;

  /// No description provided for @clearCompletedUploads.
  ///
  /// In zh, this message translates to:
  /// **'清除已完成'**
  String get clearCompletedUploads;

  /// No description provided for @queueStatusPaused.
  ///
  /// In zh, this message translates to:
  /// **'已暫存（待手動上傳）'**
  String get queueStatusPaused;

  /// No description provided for @queueStatusQueued.
  ///
  /// In zh, this message translates to:
  /// **'排隊等待中'**
  String get queueStatusQueued;

  /// No description provided for @queueStatusUploading.
  ///
  /// In zh, this message translates to:
  /// **'上傳中...'**
  String get queueStatusUploading;

  /// No description provided for @queueStatusCompleted.
  ///
  /// In zh, this message translates to:
  /// **'已上傳完成'**
  String get queueStatusCompleted;

  /// No description provided for @queueStatusFailed.
  ///
  /// In zh, this message translates to:
  /// **'上傳失敗'**
  String get queueStatusFailed;

  /// No description provided for @retryUpload.
  ///
  /// In zh, this message translates to:
  /// **'重試上傳'**
  String get retryUpload;

  /// No description provided for @uploadNow.
  ///
  /// In zh, this message translates to:
  /// **'立即上傳'**
  String get uploadNow;

  /// No description provided for @saveVideoToLocal.
  ///
  /// In zh, this message translates to:
  /// **'下載備份'**
  String get saveVideoToLocal;

  /// No description provided for @devicePendingUploads.
  ///
  /// In zh, this message translates to:
  /// **'待上傳: {count} 部'**
  String devicePendingUploads(int count);

  /// No description provided for @deviceUploadingBadge.
  ///
  /// In zh, this message translates to:
  /// **'背景上傳中 ({count})'**
  String deviceUploadingBadge(int count);

  /// No description provided for @keyboardDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get keyboardDone;

  /// No description provided for @levelIndicator.
  ///
  /// In zh, this message translates to:
  /// **'電子水平儀'**
  String get levelIndicator;

  /// No description provided for @levelCalibrated.
  ///
  /// In zh, this message translates to:
  /// **'水平'**
  String get levelCalibrated;

  /// No description provided for @levelPitch.
  ///
  /// In zh, this message translates to:
  /// **'仰俯'**
  String get levelPitch;

  /// No description provided for @levelSensorUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'未偵測到陀螺儀感測器'**
  String get levelSensorUnavailable;

  /// No description provided for @slavesNotReadyWarning.
  ///
  /// In zh, this message translates to:
  /// **'{cameras} 尚未準備就緒 (請確認橫放與錨點設定)'**
  String slavesNotReadyWarning(String cameras);

  /// No description provided for @kickDeviceTooltip.
  ///
  /// In zh, this message translates to:
  /// **'將此裝置移出房間'**
  String get kickDeviceTooltip;

  /// No description provided for @kickDeviceConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'移出裝置'**
  String get kickDeviceConfirmTitle;

  /// No description provided for @kickDeviceConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'確定要將裝置「{deviceId}」移出房間嗎？'**
  String kickDeviceConfirmMessage(String deviceId);

  /// No description provided for @kickedByHost.
  ///
  /// In zh, this message translates to:
  /// **'您已被主控手機移出房間'**
  String get kickedByHost;

  /// No description provided for @thisDevice.
  ///
  /// In zh, this message translates to:
  /// **'此裝置'**
  String get thisDevice;

  /// No description provided for @hostPromptRotateAndAnchor.
  ///
  /// In zh, this message translates to:
  /// **'主控手機已嘗試啟動錄影，請將手機橫放並設定錨點以準備就緒！'**
  String get hostPromptRotateAndAnchor;

  /// No description provided for @hostPromptRotateOnly.
  ///
  /// In zh, this message translates to:
  /// **'主控手機已嘗試啟動錄影，請將手機橫放以準備就緒！'**
  String get hostPromptRotateOnly;

  /// No description provided for @hostPromptAnchorOnly.
  ///
  /// In zh, this message translates to:
  /// **'主控手機已嘗試啟動錄影，請設定錨點以準備就緒！'**
  String get hostPromptAnchorOnly;

  /// No description provided for @cameraFpsNotReported.
  ///
  /// In zh, this message translates to:
  /// **'FPS 未回報'**
  String get cameraFpsNotReported;

  /// No description provided for @cameraFpsMismatch.
  ///
  /// In zh, this message translates to:
  /// **'和設定的 {expected} FPS 不符'**
  String cameraFpsMismatch(int expected);

  /// No description provided for @hostChangedFps.
  ///
  /// In zh, this message translates to:
  /// **'主控手機已將錄影 FPS 改為 {fps}，相機已自動切換'**
  String hostChangedFps(int fps);

  /// No description provided for @myActiveRooms.
  ///
  /// In zh, this message translates to:
  /// **'我的活動中房間'**
  String get myActiveRooms;

  /// No description provided for @searchMyRooms.
  ///
  /// In zh, this message translates to:
  /// **'搜尋我的房間'**
  String get searchMyRooms;

  /// No description provided for @noActiveRoomsFound.
  ///
  /// In zh, this message translates to:
  /// **'目前沒有您建立的活動中房間'**
  String get noActiveRoomsFound;

  /// No description provided for @roomCamerasProgress.
  ///
  /// In zh, this message translates to:
  /// **'已分配相機: {assigned}/{total}'**
  String roomCamerasProgress(int assigned, int total);

  /// No description provided for @cameraOccupied.
  ///
  /// In zh, this message translates to:
  /// **'已使用'**
  String get cameraOccupied;

  /// No description provided for @analyzeUploadedCameras.
  ///
  /// In zh, this message translates to:
  /// **'用已上傳的相機分析'**
  String get analyzeUploadedCameras;

  /// No description provided for @analyzeUploadedCamerasTitle.
  ///
  /// In zh, this message translates to:
  /// **'用已上傳的相機分析？'**
  String get analyzeUploadedCamerasTitle;

  /// No description provided for @analyzeUploadedCamerasMessage.
  ///
  /// In zh, this message translates to:
  /// **'相機 {cameras} 沒有影片。缺的那一段跑道不會有步幅和速度，平均值只算有影片的路段；跳遠一定要有沙坑相機。備註會記下缺哪幾台。'**
  String analyzeUploadedCamerasMessage(String cameras);

  /// No description provided for @analyzeUploadedCamerasFailed.
  ///
  /// In zh, this message translates to:
  /// **'無法開始分析：{reason}'**
  String analyzeUploadedCamerasFailed(String reason);

  /// No description provided for @reanalyzeSession.
  ///
  /// In zh, this message translates to:
  /// **'重新分析'**
  String get reanalyzeSession;

  /// No description provided for @reanalyzeSessionTitle.
  ///
  /// In zh, this message translates to:
  /// **'重新分析這一趟？'**
  String get reanalyzeSessionTitle;

  /// No description provided for @reanalyzeSessionMessage.
  ///
  /// In zh, this message translates to:
  /// **'用這一趟已上傳的影片再分析一次。伺服器重開、一時出錯而失敗的，通常可以成功；影片本身有問題的，會再失敗一次。'**
  String get reanalyzeSessionMessage;

  /// No description provided for @reanalyzeSessionStarted.
  ///
  /// In zh, this message translates to:
  /// **'已重新排入分析'**
  String get reanalyzeSessionStarted;

  /// No description provided for @reanalyzeSessionFailed.
  ///
  /// In zh, this message translates to:
  /// **'無法重新分析：{reason}'**
  String reanalyzeSessionFailed(String reason);

  /// No description provided for @analysisFailedNoReason.
  ///
  /// In zh, this message translates to:
  /// **'這一趟失敗時，伺服器還沒有記錄失敗原因。可以按「重新分析」再試一次；如果又失敗，就會顯示原因。'**
  String get analysisFailedNoReason;

  /// No description provided for @reviewWarningNoPitCalibration.
  ///
  /// In zh, this message translates to:
  /// **'這次沒有沙坑標定，無法換算距離。'**
  String get reviewWarningNoPitCalibration;

  /// No description provided for @reviewWarningLandingBeforePitEdge.
  ///
  /// In zh, this message translates to:
  /// **'落點換算後在沙坑邊之前（應在沙坑內），沙坑標定可能有誤，進沙坑距離以 0 計。'**
  String get reviewWarningLandingBeforePitEdge;

  /// No description provided for @reviewWarningInvalidTimestamps.
  ///
  /// In zh, this message translates to:
  /// **'影片時間資訊異常，無法分析。'**
  String get reviewWarningInvalidTimestamps;

  /// No description provided for @reviewWarningLandingOutsideCalibration.
  ///
  /// In zh, this message translates to:
  /// **'落點在沙坑標定範圍外，距離可能不準。'**
  String get reviewWarningLandingOutsideCalibration;

  /// No description provided for @reviewWarningCalibrationInconsistent.
  ///
  /// In zh, this message translates to:
  /// **'沙坑標定點彼此不一致，請確認中間兩點有拉到量好的位置。'**
  String get reviewWarningCalibrationInconsistent;

  /// No description provided for @reviewWarningTakeoffToeOffBoard.
  ///
  /// In zh, this message translates to:
  /// **'標定自我檢查沒通過：起跳點換算後不在踏板上（應在沙坑外約 2 m），沙坑點或尺寸可能標錯。'**
  String get reviewWarningTakeoffToeOffBoard;

  /// No description provided for @reviewWarningNoTakeoffToe.
  ///
  /// In zh, this message translates to:
  /// **'離板時腳尖看不清楚，算不出起跳點。'**
  String get reviewWarningNoTakeoffToe;

  /// No description provided for @reviewWarningNoLandingHeel.
  ///
  /// In zh, this message translates to:
  /// **'落沙時腳跟看不清楚，無法換算距離。'**
  String get reviewWarningNoLandingHeel;

  /// No description provided for @reviewWarningNoSandLanding.
  ///
  /// In zh, this message translates to:
  /// **'沒有找到落沙的那一幀。'**
  String get reviewWarningNoSandLanding;

  /// No description provided for @reviewWarningTakeoffNearLine.
  ///
  /// In zh, this message translates to:
  /// **'起跳腳尖距離起跳線不到 3 cm，在骨架點的誤差範圍內，建議看影片確認。'**
  String get reviewWarningTakeoffNearLine;

  /// No description provided for @reviewWarningBoardOffsetMismatch.
  ///
  /// In zh, this message translates to:
  /// **'影片中偵測到的踏板位置，和沙坑標定換算的「踏板在沙坑前 2 m」對不起來，請確認沙坑尺寸或標定點。'**
  String get reviewWarningBoardOffsetMismatch;

  /// No description provided for @reviewWarningSandMarkFarBehindHeel.
  ///
  /// In zh, this message translates to:
  /// **'人物分割找到的沙坑痕跡離腳跟太遠，判定為分割錯誤，改用腳跟計算。'**
  String get reviewWarningSandMarkFarBehindHeel;

  /// No description provided for @reviewWarningSegmentationUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'伺服器沒有人物分割模型，落點只用腳跟計算。'**
  String get reviewWarningSegmentationUnavailable;

  /// No description provided for @reviewWarningSandTraceUnconfirmed.
  ///
  /// In zh, this message translates to:
  /// **'沙痕證據不足，距離暫用首次落沙的腳跟估計。'**
  String get reviewWarningSandTraceUnconfirmed;

  /// No description provided for @reviewWarningSandTraceOccluded.
  ///
  /// In zh, this message translates to:
  /// **'沙痕被遮擋，落點依連續影格的身體接觸位置推估。'**
  String get reviewWarningSandTraceOccluded;

  /// No description provided for @reviewWarningBoardPartlyCovered.
  ///
  /// In zh, this message translates to:
  /// **'白色踏板被輔助板蓋住，起跳線由露出的一小段白板推算；起跳腳若踩在輔助板上（比地面高），離線距離可能偏差約 10–20 cm。'**
  String get reviewWarningBoardPartlyCovered;

  /// No description provided for @reviewWarningTooFewPoseFrames.
  ///
  /// In zh, this message translates to:
  /// **'骨架幀數太少，無法分析。'**
  String get reviewWarningTooFewPoseFrames;

  /// No description provided for @reviewWarningRunDirectionMismatch.
  ///
  /// In zh, this message translates to:
  /// **'有相機偵測到的跑步方向與設定相反，已依實際方向分析；請確認「跑步方向」設定，或那台相機是否架在跑道另一側。'**
  String get reviewWarningRunDirectionMismatch;

  /// No description provided for @reviewWarningApproachBoardStepNotSeenByRunwayCamera.
  ///
  /// In zh, this message translates to:
  /// **'助跑機沒有拍到踩板那一步，最後三步的步幅與助跑速度無法量測（沙坑機沒有助跑道的標定，不用它推算）。請讓助跑機拍到起跳板和板後約 2 公尺。'**
  String get reviewWarningApproachBoardStepNotSeenByRunwayCamera;

  /// No description provided for @reviewWarningApproachRunwayPartial.
  ///
  /// In zh, this message translates to:
  /// **'助跑機的標定範圍沒有涵蓋最後三步的全部觸地點，只顯示量得到的步幅。請把助跑機的長方形從起跳線往回框至少 8 公尺。'**
  String get reviewWarningApproachRunwayPartial;

  /// No description provided for @reviewWarningFrontCameraEventsDisagree.
  ///
  /// In zh, this message translates to:
  /// **'助跑機與沙坑機看到的起跳或落地時間對不上，請看影片確認。正式距離以沙坑機為準。'**
  String get reviewWarningFrontCameraEventsDisagree;

  /// No description provided for @reviewWarningFrontCameraSyncDisagrees.
  ///
  /// In zh, this message translates to:
  /// **'助跑機和沙坑機的影片，對齊後的時間和同步錄影差超過 3 格，畫面上的事件時間可能不準，請看影片確認。正式距離以沙坑機為準。'**
  String get reviewWarningFrontCameraSyncDisagrees;

  /// No description provided for @reviewWarningApproachRunwayNoHomography.
  ///
  /// In zh, this message translates to:
  /// **'助跑機沒有標定（錨點），最後三步無法量測。'**
  String get reviewWarningApproachRunwayNoHomography;

  /// No description provided for @reviewWarningApproachRunwayNoPose.
  ///
  /// In zh, this message translates to:
  /// **'助跑機沒有追蹤到選手，最後三步無法量測。'**
  String get reviewWarningApproachRunwayNoPose;

  /// No description provided for @reviewWarningApproachFromBoardStepNotLine.
  ///
  /// In zh, this message translates to:
  /// **'沒有偵測到起跳線，最後幾步的位置以踩板的腳尖為 0 點。'**
  String get reviewWarningApproachFromBoardStepNotLine;

  /// No description provided for @reviewTrackingUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'這次試跳無法分析（追蹤中斷或資料不足）'**
  String get reviewTrackingUnavailable;

  /// No description provided for @reviewFoulOverLine.
  ///
  /// In zh, this message translates to:
  /// **'犯規 · 越線'**
  String get reviewFoulOverLine;

  /// No description provided for @reviewPossibleFoul.
  ///
  /// In zh, this message translates to:
  /// **'疑似超線'**
  String get reviewPossibleFoul;

  /// No description provided for @reviewLineNotJudged.
  ///
  /// In zh, this message translates to:
  /// **'完成試跳 · 未判踩線'**
  String get reviewLineNotJudged;

  /// No description provided for @reviewValidJump.
  ///
  /// In zh, this message translates to:
  /// **'有效試跳'**
  String get reviewValidJump;

  /// No description provided for @reviewNoTakeoff.
  ///
  /// In zh, this message translates to:
  /// **'未起跳'**
  String get reviewNoTakeoff;

  /// No description provided for @reviewCannotAnalyze.
  ///
  /// In zh, this message translates to:
  /// **'無法分析'**
  String get reviewCannotAnalyze;

  /// No description provided for @reviewLongJumpAnalysis.
  ///
  /// In zh, this message translates to:
  /// **'跳遠分析'**
  String get reviewLongJumpAnalysis;

  /// No description provided for @reviewGoodData.
  ///
  /// In zh, this message translates to:
  /// **'資料品質良好'**
  String get reviewGoodData;

  /// No description provided for @reviewBoardNotFound.
  ///
  /// In zh, this message translates to:
  /// **'影片中找不到白色踏板，未判定是否踩線'**
  String get reviewBoardNotFound;

  /// No description provided for @reviewPersonSegmentation.
  ///
  /// In zh, this message translates to:
  /// **'人物分割估計'**
  String get reviewPersonSegmentation;

  /// No description provided for @reviewKeypointEstimate.
  ///
  /// In zh, this message translates to:
  /// **'關鍵點估計'**
  String get reviewKeypointEstimate;

  /// No description provided for @reviewTakeoffEvidence.
  ///
  /// In zh, this message translates to:
  /// **'起跳檢查（判定依據）'**
  String get reviewTakeoffEvidence;

  /// No description provided for @reviewFoulPartialCaption.
  ///
  /// In zh, this message translates to:
  /// **'黃框＝輔助板旁露出的白色踏板；紅線＝由它推出的起跳線；圓圈＝起跳腳尖；以沙坑標定換算'**
  String get reviewFoulPartialCaption;

  /// No description provided for @reviewFoulCaption.
  ///
  /// In zh, this message translates to:
  /// **'紅線＝起跳線（踏板靠沙坑那一側的邊）；圓圈＝起跳腳尖；以國際標準踏板寬 20 cm 換算'**
  String get reviewFoulCaption;

  /// No description provided for @reviewOfficialResult.
  ///
  /// In zh, this message translates to:
  /// **'正式成績'**
  String get reviewOfficialResult;

  /// No description provided for @reviewOverLine.
  ///
  /// In zh, this message translates to:
  /// **'越線'**
  String get reviewOverLine;

  /// No description provided for @reviewToeCrossedLine.
  ///
  /// In zh, this message translates to:
  /// **'腳尖超過起跳線'**
  String get reviewToeCrossedLine;

  /// No description provided for @reviewFlightTime.
  ///
  /// In zh, this message translates to:
  /// **'騰空時間'**
  String get reviewFlightTime;

  /// No description provided for @reviewToeOffToSand.
  ///
  /// In zh, this message translates to:
  /// **'離板 → 落沙'**
  String get reviewToeOffToSand;

  /// No description provided for @reviewBoardContactTime.
  ///
  /// In zh, this message translates to:
  /// **'觸板時間'**
  String get reviewBoardContactTime;

  /// No description provided for @reviewTouchdownToToeOff.
  ///
  /// In zh, this message translates to:
  /// **'踩板 → 離板'**
  String get reviewTouchdownToToeOff;

  /// No description provided for @reviewApproachSpeed.
  ///
  /// In zh, this message translates to:
  /// **'助跑速度'**
  String get reviewApproachSpeed;

  /// No description provided for @reviewRunUpNotMeasured.
  ///
  /// In zh, this message translates to:
  /// **'單機拍攝無法量測助跑速度與步幅，請加一台助跑機。'**
  String get reviewRunUpNotMeasured;

  /// No description provided for @reviewOverLineShort.
  ///
  /// In zh, this message translates to:
  /// **'超線'**
  String get reviewOverLineShort;

  /// No description provided for @reviewSuspectedFoul.
  ///
  /// In zh, this message translates to:
  /// **'疑似犯規'**
  String get reviewSuspectedFoul;

  /// No description provided for @reviewBoardLoss.
  ///
  /// In zh, this message translates to:
  /// **'踏板損失'**
  String get reviewBoardLoss;

  /// No description provided for @reviewPointToLine.
  ///
  /// In zh, this message translates to:
  /// **'起跳點到起跳線'**
  String get reviewPointToLine;

  /// No description provided for @reviewTakeoffImage.
  ///
  /// In zh, this message translates to:
  /// **'起跳檢查圖'**
  String get reviewTakeoffImage;

  /// No description provided for @reviewPartialCaption.
  ///
  /// In zh, this message translates to:
  /// **'黃框＝露出的白色踏板；線＝推出的起跳線；圓圈＝起跳腳尖（以沙坑標定換算）'**
  String get reviewPartialCaption;

  /// No description provided for @reviewBoardCaption.
  ///
  /// In zh, this message translates to:
  /// **'線＝起跳線；圓圈＝起跳腳尖（以標準踏板寬 20 cm 換算）'**
  String get reviewBoardCaption;

  /// No description provided for @reviewLandingImage.
  ///
  /// In zh, this message translates to:
  /// **'落點檢查圖'**
  String get reviewLandingImage;

  /// No description provided for @reviewLandingCaption.
  ///
  /// In zh, this message translates to:
  /// **'黃線每 1 m；紅圈＝量距落點'**
  String get reviewLandingCaption;

  /// No description provided for @reviewActualFromToe.
  ///
  /// In zh, this message translates to:
  /// **'實際跳距（從起跳腳尖量）'**
  String get reviewActualFromToe;

  /// No description provided for @reviewOfficialFromLine.
  ///
  /// In zh, this message translates to:
  /// **'正式量法（從起跳線量）'**
  String get reviewOfficialFromLine;

  /// No description provided for @reviewToeReference.
  ///
  /// In zh, this message translates to:
  /// **'腳尖位置依據'**
  String get reviewToeReference;

  /// No description provided for @reviewPitScaleNoBoard.
  ///
  /// In zh, this message translates to:
  /// **'沙坑標定換算（影片中沒有踏板可對照）'**
  String get reviewPitScaleNoBoard;

  /// No description provided for @reviewBoardScale.
  ///
  /// In zh, this message translates to:
  /// **'對照踏板（板寬 20 cm）、踏板在沙坑前 2 m'**
  String get reviewBoardScale;

  /// No description provided for @reviewDistanceIntoPit.
  ///
  /// In zh, this message translates to:
  /// **'進沙坑距離'**
  String get reviewDistanceIntoPit;

  /// No description provided for @reviewBoardToPit.
  ///
  /// In zh, this message translates to:
  /// **'踏板到沙坑'**
  String get reviewBoardToPit;

  /// No description provided for @reviewToeDistanceBoard.
  ///
  /// In zh, this message translates to:
  /// **'腳尖到起跳線（踏板寬換算）'**
  String get reviewToeDistanceBoard;

  /// No description provided for @reviewToeDistancePit.
  ///
  /// In zh, this message translates to:
  /// **'腳尖到起跳線（沙坑標定換算）'**
  String get reviewToeDistancePit;

  /// No description provided for @reviewLineReference.
  ///
  /// In zh, this message translates to:
  /// **'起跳線依據'**
  String get reviewLineReference;

  /// No description provided for @reviewVisibleBoardStrip.
  ///
  /// In zh, this message translates to:
  /// **'輔助板旁露出的白色踏板'**
  String get reviewVisibleBoardStrip;

  /// No description provided for @reviewDetectedBoardToPit.
  ///
  /// In zh, this message translates to:
  /// **'偵測到的踏板離沙坑'**
  String get reviewDetectedBoardToPit;

  /// No description provided for @reviewLandingReference.
  ///
  /// In zh, this message translates to:
  /// **'落點依據'**
  String get reviewLandingReference;

  /// No description provided for @reviewContactFoot.
  ///
  /// In zh, this message translates to:
  /// **'腳部'**
  String get reviewContactFoot;

  /// No description provided for @reviewContactButtocks.
  ///
  /// In zh, this message translates to:
  /// **'臀部'**
  String get reviewContactButtocks;

  /// No description provided for @reviewContactHand.
  ///
  /// In zh, this message translates to:
  /// **'手部'**
  String get reviewContactHand;

  /// No description provided for @reviewContactKnee.
  ///
  /// In zh, this message translates to:
  /// **'膝部'**
  String get reviewContactKnee;

  /// No description provided for @reviewContactElbow.
  ///
  /// In zh, this message translates to:
  /// **'手肘'**
  String get reviewContactElbow;

  /// No description provided for @reviewContactShoulder.
  ///
  /// In zh, this message translates to:
  /// **'肩部'**
  String get reviewContactShoulder;

  /// No description provided for @reviewContactUnknown.
  ///
  /// In zh, this message translates to:
  /// **'部位未確認'**
  String get reviewContactUnknown;

  /// No description provided for @reviewLandingBodyPart.
  ///
  /// In zh, this message translates to:
  /// **'落點接觸部位'**
  String get reviewLandingBodyPart;

  /// No description provided for @reviewDistanceFromLine.
  ///
  /// In zh, this message translates to:
  /// **'跳遠距離（從起跳線量）'**
  String get reviewDistanceFromLine;

  /// No description provided for @reviewFoulBoard.
  ///
  /// In zh, this message translates to:
  /// **'犯規 · 踩線'**
  String get reviewFoulBoard;

  /// No description provided for @reviewFootCrossedLine.
  ///
  /// In zh, this message translates to:
  /// **'起跳腳越過起跳線'**
  String get reviewFootCrossedLine;

  /// No description provided for @reviewFoulNoResult.
  ///
  /// In zh, this message translates to:
  /// **'正式比賽中踩線犯規不計成績'**
  String get reviewFoulNoResult;

  /// No description provided for @reviewNearLineCaution.
  ///
  /// In zh, this message translates to:
  /// **'差距在骨架點誤差範圍內（< 3 cm），建議看影片確認'**
  String get reviewNearLineCaution;

  /// No description provided for @reviewImageFailed.
  ///
  /// In zh, this message translates to:
  /// **'檢查圖載入失敗'**
  String get reviewImageFailed;

  /// No description provided for @reviewAttemptResult.
  ///
  /// In zh, this message translates to:
  /// **'試跳結果'**
  String get reviewAttemptResult;

  /// No description provided for @reviewLongestAirborne.
  ///
  /// In zh, this message translates to:
  /// **'最長離地'**
  String get reviewLongestAirborne;

  /// No description provided for @reviewFinalStepClearance.
  ///
  /// In zh, this message translates to:
  /// **'最後一步離線'**
  String get reviewFinalStepClearance;

  /// No description provided for @reviewFinalContactBeforeLine.
  ///
  /// In zh, this message translates to:
  /// **'越線前最後著地'**
  String get reviewFinalContactBeforeLine;

  /// No description provided for @reviewPastLine.
  ///
  /// In zh, this message translates to:
  /// **'越線後'**
  String get reviewPastLine;

  /// No description provided for @reviewStepUnit.
  ///
  /// In zh, this message translates to:
  /// **'步'**
  String get reviewStepUnit;

  /// No description provided for @reviewContinuedIntoPit.
  ///
  /// In zh, this message translates to:
  /// **'在沙坑裡繼續跑'**
  String get reviewContinuedIntoPit;

  /// No description provided for @reviewApproachBeforeLine.
  ///
  /// In zh, this message translates to:
  /// **'越線前最後幾步'**
  String get reviewApproachBeforeLine;

  /// No description provided for @reviewNoPitOrBoard.
  ///
  /// In zh, this message translates to:
  /// **'沒有沙坑標定也沒找到踏板，無法判斷起跳線位置。'**
  String get reviewNoPitOrBoard;

  /// No description provided for @reviewLineCrossingImage.
  ///
  /// In zh, this message translates to:
  /// **'過線檢查圖'**
  String get reviewLineCrossingImage;

  /// No description provided for @reviewLineCrossingCaption.
  ///
  /// In zh, this message translates to:
  /// **'紅線＝起跳線；綠圈＝線前著地，紅圈＝越線後著地'**
  String get reviewLineCrossingCaption;

  /// No description provided for @reviewCrossedLine.
  ///
  /// In zh, this message translates to:
  /// **'經過起跳線'**
  String get reviewCrossedLine;

  /// No description provided for @reviewLastStepBeforeLine.
  ///
  /// In zh, this message translates to:
  /// **'最後一步（線前）'**
  String get reviewLastStepBeforeLine;

  /// No description provided for @reviewLastStride.
  ///
  /// In zh, this message translates to:
  /// **'最後一步'**
  String get reviewLastStride;

  /// No description provided for @reviewLastStrides.
  ///
  /// In zh, this message translates to:
  /// **'最後幾步步幅'**
  String get reviewLastStrides;

  /// No description provided for @reviewTypicalRhythm.
  ///
  /// In zh, this message translates to:
  /// **'倒數第二步長、最後一步短：典型起跳節奏'**
  String get reviewTypicalRhythm;

  /// No description provided for @reviewFinalStepNotShorter.
  ///
  /// In zh, this message translates to:
  /// **'最後一步沒有縮短'**
  String get reviewFinalStepNotShorter;

  /// No description provided for @reviewTakeoffPhases.
  ///
  /// In zh, this message translates to:
  /// **'起跳階段'**
  String get reviewTakeoffPhases;

  /// No description provided for @reviewDetailsAndImages.
  ///
  /// In zh, this message translates to:
  /// **'詳細數據與檢查圖'**
  String get reviewDetailsAndImages;

  /// No description provided for @reviewRunway.
  ///
  /// In zh, this message translates to:
  /// **'助跑道'**
  String get reviewRunway;

  /// No description provided for @reviewSandpit.
  ///
  /// In zh, this message translates to:
  /// **'沙坑'**
  String get reviewSandpit;

  /// No description provided for @reviewTakeoffLine.
  ///
  /// In zh, this message translates to:
  /// **'起跳線'**
  String get reviewTakeoffLine;

  /// No description provided for @reviewTakeoff.
  ///
  /// In zh, this message translates to:
  /// **'起跳'**
  String get reviewTakeoff;

  /// No description provided for @reviewLanding.
  ///
  /// In zh, this message translates to:
  /// **'落點'**
  String get reviewLanding;

  /// No description provided for @reviewPassedWithoutJump.
  ///
  /// In zh, this message translates to:
  /// **'越線後繼續跑進沙坑，沒有起跳'**
  String get reviewPassedWithoutJump;

  /// No description provided for @reviewJumpDiagram.
  ///
  /// In zh, this message translates to:
  /// **'跳躍示意圖'**
  String get reviewJumpDiagram;

  /// No description provided for @reviewDiagramSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'與影片同方向 · 以起跳線為 0 m'**
  String get reviewDiagramSubtitle;

  /// No description provided for @reviewFoulTouchdown.
  ///
  /// In zh, this message translates to:
  /// **'踩板 TD · 犯規'**
  String get reviewFoulTouchdown;

  /// No description provided for @reviewTouchdownEvent.
  ///
  /// In zh, this message translates to:
  /// **'踩板 TD'**
  String get reviewTouchdownEvent;

  /// No description provided for @reviewToeOffEvent.
  ///
  /// In zh, this message translates to:
  /// **'離板 TO'**
  String get reviewToeOffEvent;

  /// No description provided for @reviewSandContact.
  ///
  /// In zh, this message translates to:
  /// **'落沙'**
  String get reviewSandContact;

  /// No description provided for @reviewTimesEstimated.
  ///
  /// In zh, this message translates to:
  /// **'時間為同步估計'**
  String get reviewTimesEstimated;

  /// No description provided for @reviewLossDiagramScale.
  ///
  /// In zh, this message translates to:
  /// **'示意圖：損失那一段放大畫，其他照比例'**
  String get reviewLossDiagramScale;

  /// No description provided for @reviewOfficialFromLineFull.
  ///
  /// In zh, this message translates to:
  /// **'正式成績（從起跳線量）'**
  String get reviewOfficialFromLineFull;

  /// No description provided for @reviewLossDifference.
  ///
  /// In zh, this message translates to:
  /// **'踏板損失（實際 − 正式）'**
  String get reviewLossDifference;

  /// No description provided for @reviewToe.
  ///
  /// In zh, this message translates to:
  /// **'腳尖'**
  String get reviewToe;

  /// No description provided for @reviewCannotMeasure.
  ///
  /// In zh, this message translates to:
  /// **'無法量測'**
  String get reviewCannotMeasure;

  /// No description provided for @reviewLastThreeAverage.
  ///
  /// In zh, this message translates to:
  /// **'最後三步平均'**
  String get reviewLastThreeAverage;

  /// No description provided for @reviewLastStepsAverage.
  ///
  /// In zh, this message translates to:
  /// **'最後 {steps} 步平均'**
  String reviewLastStepsAverage(int steps);

  /// No description provided for @reviewIssues.
  ///
  /// In zh, this message translates to:
  /// **'需確認 {count} 項'**
  String reviewIssues(int count);

  /// No description provided for @reviewToePastDistance.
  ///
  /// In zh, this message translates to:
  /// **'腳尖超過起跳線 {distance}'**
  String reviewToePastDistance(String distance);

  /// No description provided for @reviewAccurateTakeoff.
  ///
  /// In zh, this message translates to:
  /// **'踩板精準，線後僅 {distance}'**
  String reviewAccurateTakeoff(String distance);

  /// No description provided for @reviewTakeoffBehind.
  ///
  /// In zh, this message translates to:
  /// **'起跳點在線後 {distance}'**
  String reviewTakeoffBehind(String distance);

  /// No description provided for @reviewFlightSeconds.
  ///
  /// In zh, this message translates to:
  /// **'騰空 {time} 秒'**
  String reviewFlightSeconds(String time);

  /// No description provided for @reviewEstimatedPart.
  ///
  /// In zh, this message translates to:
  /// **'{part}（推定）'**
  String reviewEstimatedPart(String part);

  /// No description provided for @reviewPastBy.
  ///
  /// In zh, this message translates to:
  /// **'越線 {distance}'**
  String reviewPastBy(String distance);

  /// No description provided for @reviewBehindBy.
  ///
  /// In zh, this message translates to:
  /// **'線後 {distance}'**
  String reviewBehindBy(String distance);

  /// No description provided for @reviewToeCrossedBy.
  ///
  /// In zh, this message translates to:
  /// **'起跳腳尖越過起跳線 {distance} cm'**
  String reviewToeCrossedBy(String distance);

  /// No description provided for @reviewActualDistanceLabel.
  ///
  /// In zh, this message translates to:
  /// **'實際跳距（從腳尖量）{distance} m'**
  String reviewActualDistanceLabel(String distance);

  /// No description provided for @reviewNoTakeoffLastStep.
  ///
  /// In zh, this message translates to:
  /// **'最後一步在起跳線前 {distance}，下一步直接越線，沒有騰空'**
  String reviewNoTakeoffLastStep(String distance);

  /// No description provided for @reviewNoTakeoffAirborne.
  ///
  /// In zh, this message translates to:
  /// **'經過踏板時沒有騰空（最長離地 {time} 秒）'**
  String reviewNoTakeoffAirborne(String time);

  /// No description provided for @reviewAirborneRequired.
  ///
  /// In zh, this message translates to:
  /// **'起跳需 ≥ {time} s'**
  String reviewAirborneRequired(String time);

  /// No description provided for @reviewTimeAndFrame.
  ///
  /// In zh, this message translates to:
  /// **'{time} s（第 {frame} 幀）'**
  String reviewTimeAndFrame(String time, int frame);

  /// No description provided for @reviewPhaseContact.
  ///
  /// In zh, this message translates to:
  /// **'觸板 {time} s'**
  String reviewPhaseContact(String time);

  /// No description provided for @reviewPhaseFlight.
  ///
  /// In zh, this message translates to:
  /// **'騰空 {time} s'**
  String reviewPhaseFlight(String time);

  /// No description provided for @reviewPhaseTd.
  ///
  /// In zh, this message translates to:
  /// **'踩板 {time}'**
  String reviewPhaseTd(String time);

  /// No description provided for @reviewPhaseTo.
  ///
  /// In zh, this message translates to:
  /// **'▲ 離板 {time}'**
  String reviewPhaseTo(String time);

  /// No description provided for @reviewPhaseLanding.
  ///
  /// In zh, this message translates to:
  /// **'落沙 {time}'**
  String reviewPhaseLanding(String time);

  /// No description provided for @reviewLineToLandingFoul.
  ///
  /// In zh, this message translates to:
  /// **'起跳線 → 落點  {distance} m（犯規）'**
  String reviewLineToLandingFoul(String distance);

  /// No description provided for @reviewLineToLanding.
  ///
  /// In zh, this message translates to:
  /// **'起跳線 → 落點  {distance} m'**
  String reviewLineToLanding(String distance);

  /// No description provided for @reviewDiagramOverLine.
  ///
  /// In zh, this message translates to:
  /// **'越線 {distance} cm'**
  String reviewDiagramOverLine(String distance);

  /// No description provided for @reviewBoardLossStatement.
  ///
  /// In zh, this message translates to:
  /// **'正式成績從起跳線量；你的腳尖在線後 {distance} cm 起跳，這段不算進成績。'**
  String reviewBoardLossStatement(String distance);

  /// No description provided for @reviewBoardLossExample.
  ///
  /// In zh, this message translates to:
  /// **'同樣這一跳，如果腳尖剛好踩在起跳線上，成績約 {distance} m（多 {loss} cm）。'**
  String reviewBoardLossExample(String distance, String loss);

  /// No description provided for @reviewLossDistance.
  ///
  /// In zh, this message translates to:
  /// **'損失 {distance} cm'**
  String reviewLossDistance(String distance);

  /// No description provided for @reviewLossActual.
  ///
  /// In zh, this message translates to:
  /// **'實際跳距 {distance} m'**
  String reviewLossActual(String distance);

  /// No description provided for @reviewLossOfficial.
  ///
  /// In zh, this message translates to:
  /// **'正式成績 {distance} m'**
  String reviewLossOfficial(String distance);

  /// No description provided for @reviewNthLastStep.
  ///
  /// In zh, this message translates to:
  /// **'{number, select, 2{倒數第二步} 3{倒數第三步} 4{倒數第四步} 5{倒數第五步} 6{倒數第六步} other{倒數第 {number} 步}}'**
  String reviewNthLastStep(String number);

  /// No description provided for @reviewBoardEvidenceCaption.
  ///
  /// In zh, this message translates to:
  /// **'線＝起跳線（踏板靠沙坑那一側的邊）；圓圈＝起跳腳尖（以標準踏板寬 20 cm 換算）'**
  String get reviewBoardEvidenceCaption;

  /// No description provided for @navTrialReview.
  ///
  /// In zh, this message translates to:
  /// **'賽事回顧'**
  String get navTrialReview;

  /// No description provided for @reviewReload.
  ///
  /// In zh, this message translates to:
  /// **'重新載入賽事資料'**
  String get reviewReload;

  /// No description provided for @reviewSelectTrialPrompt.
  ///
  /// In zh, this message translates to:
  /// **'請先選擇選手與試跳紀錄'**
  String get reviewSelectTrialPrompt;

  /// No description provided for @reviewTrial.
  ///
  /// In zh, this message translates to:
  /// **'試跳'**
  String get reviewTrial;

  /// No description provided for @reviewJumpDistance.
  ///
  /// In zh, this message translates to:
  /// **'跳遠成績'**
  String get reviewJumpDistance;

  /// No description provided for @reviewAvgStepLength.
  ///
  /// In zh, this message translates to:
  /// **'平均步幅'**
  String get reviewAvgStepLength;

  /// No description provided for @reviewAvgCadence.
  ///
  /// In zh, this message translates to:
  /// **'平均步頻'**
  String get reviewAvgCadence;

  /// No description provided for @reviewCamerasLabel.
  ///
  /// In zh, this message translates to:
  /// **'相機'**
  String get reviewCamerasLabel;

  /// No description provided for @reviewFoul.
  ///
  /// In zh, this message translates to:
  /// **'犯規'**
  String get reviewFoul;

  /// No description provided for @reviewFoulSummary.
  ///
  /// In zh, this message translates to:
  /// **'犯規（越線 {distance} cm）'**
  String reviewFoulSummary(String distance);

  /// No description provided for @reviewCameraUnits.
  ///
  /// In zh, this message translates to:
  /// **'{count} 台'**
  String reviewCameraUnits(int count);

  /// No description provided for @reviewHistoryCameraCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 相機'**
  String reviewHistoryCameraCount(int count);

  /// No description provided for @reviewPitCameraOnly.
  ///
  /// In zh, this message translates to:
  /// **'只看沙坑機畫面'**
  String get reviewPitCameraOnly;

  /// No description provided for @reviewShowApproachCamera.
  ///
  /// In zh, this message translates to:
  /// **'顯示助跑機原始畫面'**
  String get reviewShowApproachCamera;

  /// No description provided for @reviewShowPitCamera.
  ///
  /// In zh, this message translates to:
  /// **'顯示沙坑機畫面'**
  String get reviewShowPitCamera;

  /// No description provided for @reviewApproachCameraOnly.
  ///
  /// In zh, this message translates to:
  /// **'只看助跑機畫面'**
  String get reviewApproachCameraOnly;

  /// Badge on the pit camera playing under the runway camera at the same moment.
  ///
  /// In zh, this message translates to:
  /// **'Cam {camera}・沙坑機・同步'**
  String reviewPitFollowLabel(String camera);

  /// No description provided for @reviewSequentialHandoff.
  ///
  /// In zh, this message translates to:
  /// **'連續播放（離板切換鏡頭）'**
  String get reviewSequentialHandoff;

  /// No description provided for @reviewLoopInOrder.
  ///
  /// In zh, this message translates to:
  /// **'依序循環'**
  String get reviewLoopInOrder;

  /// No description provided for @reviewPauseAll.
  ///
  /// In zh, this message translates to:
  /// **'全部暫停'**
  String get reviewPauseAll;

  /// No description provided for @reviewOpenTopdown.
  ///
  /// In zh, this message translates to:
  /// **'查看動態俯視回放'**
  String get reviewOpenTopdown;

  /// No description provided for @reviewTopdownReplay.
  ///
  /// In zh, this message translates to:
  /// **'動態俯視回放'**
  String get reviewTopdownReplay;

  /// No description provided for @reviewTopdownFailed.
  ///
  /// In zh, this message translates to:
  /// **'俯視影片載入失敗'**
  String get reviewTopdownFailed;

  /// No description provided for @reviewRetry.
  ///
  /// In zh, this message translates to:
  /// **'重試'**
  String get reviewRetry;

  /// No description provided for @reviewReplay.
  ///
  /// In zh, this message translates to:
  /// **'重新播放'**
  String get reviewReplay;

  /// No description provided for @reviewAutoReplay.
  ///
  /// In zh, this message translates to:
  /// **'1.5 秒後自動重播'**
  String get reviewAutoReplay;

  /// No description provided for @reviewPause.
  ///
  /// In zh, this message translates to:
  /// **'暫停'**
  String get reviewPause;

  /// No description provided for @reviewPlay.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get reviewPlay;

  /// No description provided for @reviewReplayFromStart.
  ///
  /// In zh, this message translates to:
  /// **'從頭播放'**
  String get reviewReplayFromStart;

  /// No description provided for @reviewCompareOtherTrials.
  ///
  /// In zh, this message translates to:
  /// **'比較其他試跳'**
  String get reviewCompareOtherTrials;

  /// No description provided for @reviewNoOtherTrials.
  ///
  /// In zh, this message translates to:
  /// **'沒有其他可比較的試跳'**
  String get reviewNoOtherTrials;

  /// No description provided for @reviewRetryingData.
  ///
  /// In zh, this message translates to:
  /// **'暫時無法載入賽事資料，系統會自動重試'**
  String get reviewRetryingData;

  /// No description provided for @reviewRetryNow.
  ///
  /// In zh, this message translates to:
  /// **'立即重試'**
  String get reviewRetryNow;

  /// No description provided for @reviewCurrentTrial.
  ///
  /// In zh, this message translates to:
  /// **'目前試跳'**
  String get reviewCurrentTrial;

  /// No description provided for @reviewStepLengthCadence.
  ///
  /// In zh, this message translates to:
  /// **'步幅 + 步頻'**
  String get reviewStepLengthCadence;

  /// No description provided for @reviewNoStepData.
  ///
  /// In zh, this message translates to:
  /// **'沒有步幅/步頻資料'**
  String get reviewNoStepData;

  /// No description provided for @reviewStepLengthCadenceTitle.
  ///
  /// In zh, this message translates to:
  /// **'步幅 + 步頻（第幾步，越右越接近起跳板）'**
  String get reviewStepLengthCadenceTitle;

  /// No description provided for @reviewStepLengthAxis.
  ///
  /// In zh, this message translates to:
  /// **'步幅 (m)'**
  String get reviewStepLengthAxis;

  /// No description provided for @reviewCadenceAxis.
  ///
  /// In zh, this message translates to:
  /// **'步頻 (spm)'**
  String get reviewCadenceAxis;

  /// No description provided for @reviewStepLength.
  ///
  /// In zh, this message translates to:
  /// **'步幅'**
  String get reviewStepLength;

  /// No description provided for @reviewCadence.
  ///
  /// In zh, this message translates to:
  /// **'步頻'**
  String get reviewCadence;

  /// No description provided for @reviewCompareStepLength.
  ///
  /// In zh, this message translates to:
  /// **'多次試跳步幅比較'**
  String get reviewCompareStepLength;

  /// No description provided for @reviewNoComparableSteps.
  ///
  /// In zh, this message translates to:
  /// **'沒有有效步幅可供比較'**
  String get reviewNoComparableSteps;

  /// No description provided for @reviewCompareStepLengthTitle.
  ///
  /// In zh, this message translates to:
  /// **'多次試跳步幅比較（第幾步，越右越接近起跳板）'**
  String get reviewCompareStepLengthTitle;

  /// No description provided for @reviewSelectCharts.
  ///
  /// In zh, this message translates to:
  /// **'選擇要顯示的圖表'**
  String get reviewSelectCharts;

  /// No description provided for @reviewStepLengthCadenceMenu.
  ///
  /// In zh, this message translates to:
  /// **'①步幅＋步頻'**
  String get reviewStepLengthCadenceMenu;

  /// No description provided for @reviewStepPathMenu.
  ///
  /// In zh, this message translates to:
  /// **'②同步腳步俯視路徑'**
  String get reviewStepPathMenu;

  /// No description provided for @reviewKneeMenu.
  ///
  /// In zh, this message translates to:
  /// **'③最後三步膝角'**
  String get reviewKneeMenu;

  /// No description provided for @reviewCompareStepsMenu.
  ///
  /// In zh, this message translates to:
  /// **'④多次試跳步幅比較'**
  String get reviewCompareStepsMenu;

  /// No description provided for @reviewFootpath.
  ///
  /// In zh, this message translates to:
  /// **'同步腳步俯視路徑（固定比例，公尺）'**
  String get reviewFootpath;

  /// No description provided for @reviewNoFootpath.
  ///
  /// In zh, this message translates to:
  /// **'沒有可顯示的資料（需使用 6 點校正）'**
  String get reviewNoFootpath;

  /// No description provided for @reviewWaitingForVideo.
  ///
  /// In zh, this message translates to:
  /// **'等待影片同步'**
  String get reviewWaitingForVideo;

  /// No description provided for @reviewLeftFoot.
  ///
  /// In zh, this message translates to:
  /// **'左腳'**
  String get reviewLeftFoot;

  /// No description provided for @reviewRightFoot.
  ///
  /// In zh, this message translates to:
  /// **'右腳'**
  String get reviewRightFoot;

  /// No description provided for @reviewRunwayWidth.
  ///
  /// In zh, this message translates to:
  /// **'寬 {width}m'**
  String reviewRunwayWidth(String width);

  /// No description provided for @reviewNormalSpeedShort.
  ///
  /// In zh, this message translates to:
  /// **'正常'**
  String get reviewNormalSpeedShort;

  /// No description provided for @reviewReplayShort.
  ///
  /// In zh, this message translates to:
  /// **'重播'**
  String get reviewReplayShort;

  /// No description provided for @reviewPreviousFrameShortcut.
  ///
  /// In zh, this message translates to:
  /// **'上一幀（,）'**
  String get reviewPreviousFrameShortcut;

  /// No description provided for @reviewNextFrameShortcut.
  ///
  /// In zh, this message translates to:
  /// **'下一幀（.）'**
  String get reviewNextFrameShortcut;

  /// No description provided for @reviewShortcutsTooltip.
  ///
  /// In zh, this message translates to:
  /// **'快捷鍵（?）'**
  String get reviewShortcutsTooltip;

  /// No description provided for @reviewPlaybackSpeed.
  ///
  /// In zh, this message translates to:
  /// **'播放速度'**
  String get reviewPlaybackSpeed;

  /// No description provided for @reviewResetCameraZoom.
  ///
  /// In zh, this message translates to:
  /// **'還原縮放 Cam {number}'**
  String reviewResetCameraZoom(String number);

  /// No description provided for @reviewShortcutPlaySection.
  ///
  /// In zh, this message translates to:
  /// **'播放'**
  String get reviewShortcutPlaySection;

  /// No description provided for @reviewSpaceKey.
  ///
  /// In zh, this message translates to:
  /// **'空白鍵'**
  String get reviewSpaceKey;

  /// No description provided for @reviewPlayPauseReplay.
  ///
  /// In zh, this message translates to:
  /// **'播放 / 暫停（播完時重播）'**
  String get reviewPlayPauseReplay;

  /// No description provided for @reviewFrameSeekSection.
  ///
  /// In zh, this message translates to:
  /// **'逐幀與跳轉'**
  String get reviewFrameSeekSection;

  /// No description provided for @reviewPreviousNextFrame.
  ///
  /// In zh, this message translates to:
  /// **'上一幀 / 下一幀'**
  String get reviewPreviousNextFrame;

  /// No description provided for @reviewSeekHalfSecond.
  ///
  /// In zh, this message translates to:
  /// **'倒退 / 快轉 0.5 秒'**
  String get reviewSeekHalfSecond;

  /// No description provided for @reviewSeekPercent.
  ///
  /// In zh, this message translates to:
  /// **'跳到 0% – 90% 的位置'**
  String get reviewSeekPercent;

  /// No description provided for @reviewSeekBounds.
  ///
  /// In zh, this message translates to:
  /// **'跳到開頭 / 結尾'**
  String get reviewSeekBounds;

  /// No description provided for @reviewSpeedSection.
  ///
  /// In zh, this message translates to:
  /// **'速度'**
  String get reviewSpeedSection;

  /// No description provided for @reviewAdjustSpeed.
  ///
  /// In zh, this message translates to:
  /// **'加速 / 減速'**
  String get reviewAdjustSpeed;

  /// No description provided for @reviewOtherShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get reviewOtherShortcuts;

  /// No description provided for @reviewShowShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'顯示這張快捷鍵表'**
  String get reviewShowShortcuts;

  /// No description provided for @reviewVideoShortcuts.
  ///
  /// In zh, this message translates to:
  /// **'影片快捷鍵'**
  String get reviewVideoShortcuts;

  /// No description provided for @reviewFocusShortcutTip.
  ///
  /// In zh, this message translates to:
  /// **'先點一下頁面內容（影片、按鈕、圖表都可以）再按鍵。中文輸入法開著時字母鍵會被輸入法攔走，請先切到英文輸入。'**
  String get reviewFocusShortcutTip;

  /// No description provided for @reviewNormalSpeed.
  ///
  /// In zh, this message translates to:
  /// **'正常速度'**
  String get reviewNormalSpeed;

  /// No description provided for @reviewNextFrameHint.
  ///
  /// In zh, this message translates to:
  /// **'下一幀 ▶'**
  String get reviewNextFrameHint;

  /// No description provided for @reviewPreviousFrameHint.
  ///
  /// In zh, this message translates to:
  /// **'◀ 上一幀'**
  String get reviewPreviousFrameHint;

  /// No description provided for @reviewSeekForwardHint.
  ///
  /// In zh, this message translates to:
  /// **'快轉 0.5 秒 ▶▶'**
  String get reviewSeekForwardHint;

  /// No description provided for @reviewSeekBackwardHint.
  ///
  /// In zh, this message translates to:
  /// **'◀◀ 倒退 0.5 秒'**
  String get reviewSeekBackwardHint;

  /// No description provided for @reviewPlayHint.
  ///
  /// In zh, this message translates to:
  /// **'▶ 播放'**
  String get reviewPlayHint;

  /// No description provided for @reviewPauseHint.
  ///
  /// In zh, this message translates to:
  /// **'❚❚ 暫停'**
  String get reviewPauseHint;

  /// No description provided for @reviewStartHint.
  ///
  /// In zh, this message translates to:
  /// **'開頭'**
  String get reviewStartHint;

  /// No description provided for @reviewEndHint.
  ///
  /// In zh, this message translates to:
  /// **'結尾'**
  String get reviewEndHint;

  /// No description provided for @reviewTakeoffStep.
  ///
  /// In zh, this message translates to:
  /// **'起跳步'**
  String get reviewTakeoffStep;

  /// No description provided for @reviewLeftAbbr.
  ///
  /// In zh, this message translates to:
  /// **'左'**
  String get reviewLeftAbbr;

  /// No description provided for @reviewRightAbbr.
  ///
  /// In zh, this message translates to:
  /// **'右'**
  String get reviewRightAbbr;

  /// No description provided for @reviewLeftKnee.
  ///
  /// In zh, this message translates to:
  /// **'左膝'**
  String get reviewLeftKnee;

  /// No description provided for @reviewRightKnee.
  ///
  /// In zh, this message translates to:
  /// **'右膝'**
  String get reviewRightKnee;

  /// No description provided for @reviewFeetSwapped.
  ///
  /// In zh, this message translates to:
  /// **'左右腳在支撐期內被互換過'**
  String get reviewFeetSwapped;

  /// No description provided for @reviewContactUnverified.
  ///
  /// In zh, this message translates to:
  /// **'著地點驗證未通過'**
  String get reviewContactUnverified;

  /// No description provided for @reviewPossibleSwap.
  ///
  /// In zh, this message translates to:
  /// **'著地時{foot}比另一腳彎 {angle}°，可能左右腳錯置'**
  String reviewPossibleSwap(String foot, String angle);

  /// No description provided for @reviewTouchdownFlexion.
  ///
  /// In zh, this message translates to:
  /// **'著地屈曲'**
  String get reviewTouchdownFlexion;

  /// No description provided for @reviewTouchdownKnee.
  ///
  /// In zh, this message translates to:
  /// **'著地膝角'**
  String get reviewTouchdownKnee;

  /// No description provided for @reviewMaxFlexion.
  ///
  /// In zh, this message translates to:
  /// **'最大屈曲'**
  String get reviewMaxFlexion;

  /// No description provided for @reviewMinKnee.
  ///
  /// In zh, this message translates to:
  /// **'最小膝角'**
  String get reviewMinKnee;

  /// No description provided for @reviewKneeFlexion.
  ///
  /// In zh, this message translates to:
  /// **'屈曲量'**
  String get reviewKneeFlexion;

  /// No description provided for @reviewFlexionScale.
  ///
  /// In zh, this message translates to:
  /// **'屈曲角（0°=伸直）'**
  String get reviewFlexionScale;

  /// No description provided for @reviewKneeScale.
  ///
  /// In zh, this message translates to:
  /// **'膝角（180°=伸直）'**
  String get reviewKneeScale;

  /// No description provided for @reviewKneeStanceTitle.
  ///
  /// In zh, this message translates to:
  /// **'③ 最後三步膝角（3D，支撐腳）'**
  String get reviewKneeStanceTitle;

  /// No description provided for @reviewKneeCurve.
  ///
  /// In zh, this message translates to:
  /// **'最後三步膝角曲線（點曲線跳到該幀）'**
  String get reviewKneeCurve;

  /// No description provided for @reviewNoKneeAngles.
  ///
  /// In zh, this message translates to:
  /// **'沒有膝角資料'**
  String get reviewNoKneeAngles;

  /// No description provided for @reviewToeOff.
  ///
  /// In zh, this message translates to:
  /// **'離板'**
  String get reviewToeOff;

  /// No description provided for @reviewKneeLegend.
  ///
  /// In zh, this message translates to:
  /// **'色塊＝支撐期（顏色＝支撐腳） ○＝支撐期最小膝角 黑線＝影片目前位置'**
  String get reviewKneeLegend;

  /// No description provided for @reviewShowAllKneeSteps.
  ///
  /// In zh, this message translates to:
  /// **'顯示全部三步'**
  String get reviewShowAllKneeSteps;

  /// No description provided for @reviewOtherKnee.
  ///
  /// In zh, this message translates to:
  /// **'另一腳著地膝角 {angle}'**
  String reviewOtherKnee(String angle);

  /// No description provided for @reviewKneeFlexionValue.
  ///
  /// In zh, this message translates to:
  /// **'屈曲量 {angle}'**
  String reviewKneeFlexionValue(String angle);

  /// No description provided for @reviewKneeReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'讀取失敗：{error}'**
  String reviewKneeReadFailed(String error);

  /// No description provided for @reviewKneeFormatFlexion.
  ///
  /// In zh, this message translates to:
  /// **'格式：著地 / 最大屈曲（支撐期內）。'**
  String get reviewKneeFormatFlexion;

  /// No description provided for @reviewKneeFormatAngle.
  ///
  /// In zh, this message translates to:
  /// **'格式：著地 / 最小（支撐期內）。'**
  String get reviewKneeFormatAngle;

  /// No description provided for @reviewKneeSeekAndZoom.
  ///
  /// In zh, this message translates to:
  /// **'點目前試跳的格子＝放大下方曲線並跳到該步著地。'**
  String get reviewKneeSeekAndZoom;

  /// No description provided for @reviewKneeStanceNote.
  ///
  /// In zh, this message translates to:
  /// **'⚠ = 可能左右腳錯置或互換。支撐期：起跳步到離板；其他步取步週期前 50%。'**
  String get reviewKneeStanceNote;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
