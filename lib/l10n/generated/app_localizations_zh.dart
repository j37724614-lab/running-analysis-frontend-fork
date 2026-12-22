// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '跳遠分析';

  @override
  String get confirm => '確認';

  @override
  String get cancel => '取消';

  @override
  String get save => '儲存';

  @override
  String get delete => '刪除';

  @override
  String get edit => '編輯';

  @override
  String get close => '關閉';

  @override
  String get actions => '操作';

  @override
  String get notes => '備註';

  @override
  String get noNotes => '無備註';

  @override
  String get language => '語言';

  @override
  String get chinese => '繁體中文';

  @override
  String get english => 'English';

  @override
  String get switchLanguage => '切換語言';

  @override
  String get navRecord => '錄影';

  @override
  String get navUpload => '上傳';

  @override
  String get navPlayback => '回放';

  @override
  String get navSupport => '支援';

  @override
  String get navPolicy => '隱私權政策';

  @override
  String get navLogout => '登出';

  @override
  String get logoutConfirmTitle => '確認登出';

  @override
  String get logoutConfirmMessage => '您確定要登出系統嗎？';

  @override
  String get login => '登入';

  @override
  String get register => '註冊';

  @override
  String get username => '使用者名稱';

  @override
  String get usernameHint => '請輸入使用者名稱';

  @override
  String get password => '密碼';

  @override
  String get passwordHint => '請輸入密碼';

  @override
  String get confirmPassword => '確認密碼';

  @override
  String get confirmPasswordHint => '請再次輸入密碼';

  @override
  String get rememberMe => '記住我';

  @override
  String get dontHaveAccount => '還沒有帳號？';

  @override
  String get registerNow => '立即註冊';

  @override
  String get alreadyHaveAccount => '已有帳號？';

  @override
  String get loginNow => '立即登入';

  @override
  String get passwordsDoNotMatch => '兩次輸入的密碼不一致';

  @override
  String get loginFailed => '登入失敗';

  @override
  String get registerFailed => '註冊失敗';

  @override
  String get loginSuccess => '登入成功';

  @override
  String get registerSuccess => '註冊成功';

  @override
  String get selectRunner => '選擇選手';

  @override
  String get searchRunner => '搜尋選手...';

  @override
  String get addRunner => '新增選手';

  @override
  String get runnerName => '選手姓名';

  @override
  String get enterRunnerName => '請輸入選手姓名';

  @override
  String get analysisHistory => '歷史分析紀錄';

  @override
  String get noHistoryFound => '暫無分析紀錄';

  @override
  String get cameras => '相機';

  @override
  String get statusDone => '已完成';

  @override
  String get statusProcessing => '處理中';

  @override
  String get statusFailed => '失敗';

  @override
  String get statusPending => '待處理';

  @override
  String get sessionInfo => '跑步資訊';

  @override
  String get analysisStatus => '分析狀態';

  @override
  String get dateTime => '日期時間';

  @override
  String get cameraCount => '相機數量';

  @override
  String get totalTime => '總時間';

  @override
  String get avgVelocity => '平均速度';

  @override
  String get avgAcceleration => '平均加速度';

  @override
  String get avgStepLength => '平均步幅';

  @override
  String get unitSeconds => '秒';

  @override
  String get unitMps => '公尺/秒';

  @override
  String get unitMps2 => '公尺/秒²';

  @override
  String get unitMeters => '公尺';

  @override
  String get downloadPdfReport => '下載 PDF 報告';

  @override
  String get downloadCsvData => '下載 CSV 數據';

  @override
  String get deleteSessionConfirmTitle => '刪除分析紀錄';

  @override
  String get deleteSessionConfirmMessage => '確認要刪除此筆分析紀錄嗎？此動作無法復原。';

  @override
  String get tabOverallPerformance => '運動學指標';

  @override
  String get chartsPastMeasuredAreaLongJump => '選手已跑出助跑機的測速範圍，沙坑機不量速度，所以曲線停在最後一點';

  @override
  String get chartsPastMeasuredArea => '選手已跑出測速範圍，所以曲線停在最後一點';

  @override
  String get tabJointAngles => '關節角度';

  @override
  String get tabSymmetry => '左右腳步對稱';

  @override
  String get noChartData => '暫無圖表資料';

  @override
  String get deleteRunnerConfirmTitle => '刪除選手';

  @override
  String deleteRunnerConfirmMessage(String name) {
    return '確認要刪除選手「$name」及其所有紀錄嗎？';
  }

  @override
  String get recordControl => '錄影控制';

  @override
  String get cameraSettings => '相機設定';

  @override
  String get fps => 'FPS';

  @override
  String get countdownTimer => '倒數計時';

  @override
  String get startRecording => '開始錄影';

  @override
  String get stopRecording => '停止錄影';

  @override
  String get cameraStatusReady => '就緒';

  @override
  String get cameraStatusNotReady => '尚未就緒';

  @override
  String get recaptureSnapshot => '📷 重新擷取';

  @override
  String get setAnchor => '設定錨點';

  @override
  String get confirmAnchor => '確認錨點';

  @override
  String get clearAnchor => '清除錨點';

  @override
  String get markAllPointsPrompt => '請先標註完所有 6 個錨點';

  @override
  String get distanceDialogTitle => '實際距離設定 (公尺)';

  @override
  String get distanceDialogSubtitle => '照你在現場量的，填下面幾段的實際距離：';

  @override
  String get distanceLeftToCenter => '點 1 到點 5 的實際距離 (m)';

  @override
  String get distanceCenterToRight => '點 5 到點 2 的實際距離 (m)';

  @override
  String get runwayWidth => '點 1 到點 4 的實際距離 (m)';

  @override
  String get boardOffsetDistance => '起跳線到沙坑距離 (m)';

  @override
  String get boardOffsetHint => '選填：白色踏板靠沙坑的邊到沙坑前緣，留空用 2.0 m';

  @override
  String get boardOffsetInvalidPrompt => '請輸入 0.5～10 之間的數值，或留空';

  @override
  String get distanceInvalidPrompt => '請輸入大於 0 的有效數值';

  @override
  String pitLengthImplausible(String total) {
    return '沙坑全長 $total m 不合理（一般約 8～10 m），請確認兩段長度';
  }

  @override
  String get applyAndSave => '確認並套用';

  @override
  String get dragToAdjust => '拖曳以調整位置';

  @override
  String get tapToMarkPoint => '點擊或滑動以標註';

  @override
  String get point1 => '點 1 (左上)';

  @override
  String get point2 => '點 2 (右上)';

  @override
  String get point3 => '點 3 (右下)';

  @override
  String get point4 => '點 4 (左下)';

  @override
  String get point5 => '點 5 (中上)';

  @override
  String get point6 => '點 6 (中下)';

  @override
  String anchorCorner1(String area) {
    return '點 1：$area左上角';
  }

  @override
  String anchorCorner2(String area) {
    return '點 2：$area右上角';
  }

  @override
  String anchorCorner3(String area) {
    return '點 3：$area右下角';
  }

  @override
  String anchorCorner4(String area) {
    return '點 4：$area左下角';
  }

  @override
  String get anchorAreaRunway => '跑道';

  @override
  String get anchorAreaPit => '沙坑';

  @override
  String get anchorMoveMiddlePoints => '把 5、6 拖到你量好的標記上';

  @override
  String get cameraNotAssigned => '尚未分配相機編號';

  @override
  String get duplicateCameraPosition => '相機位置重複';

  @override
  String get duplicateCameraPositionWarning => '此相機位置與其他裝置重複，請更換相機位置';

  @override
  String duplicateCameraPositionError(String cameras) {
    return '相機位置重複（$cameras），請先調整各裝置的相機位置';
  }

  @override
  String invalidCameraPosition(int count) {
    return '所選相機位置不存在（此房間僅有 $count 台相機），請重新選擇相機位置';
  }

  @override
  String get orientationLandscapeRequired => '請將手機橫放以開始錄影';

  @override
  String get connectedStatus => '連線狀態';

  @override
  String get controlGranted => '已取得主控權';

  @override
  String get controlDenied => '要求主控權被拒絕';

  @override
  String connectionError(String error) {
    return '連線錯誤: $error';
  }

  @override
  String get connectionDisconnected => '連線已斷開';

  @override
  String get tabUploadAll => '一次性上傳';

  @override
  String get tabUploadSeparately => '分批上傳';

  @override
  String get tabUnanalyzedHistory => '未分析歷史';

  @override
  String get basicInfo => '基本資訊';

  @override
  String get selectRunnerRequired => '請選擇選手';

  @override
  String get selectDate => '選擇日期';

  @override
  String get uploadAndAnalyze => '上傳並分析';

  @override
  String get selectVideo => '選擇影片';

  @override
  String get videoSelected => '已選擇影片';

  @override
  String get anchorSet => '錨點已設定';

  @override
  String get anchorNotSet => '尚未設定錨點';

  @override
  String get mustSetAnchorsForAllCameras => '請先設置所有相機的錨點';

  @override
  String get selectVideoFirst => '請先上傳影片';

  @override
  String get uploading => '上傳中...';

  @override
  String get uploadSuccess => '上傳成功';

  @override
  String get uploadFailed => '上傳失敗';

  @override
  String anchorDialogTitle(int index) {
    return '設定錨點 (相機 $index)';
  }

  @override
  String get selectAnchorToMark => '選擇要標註的錨點：';

  @override
  String get leftStart => '左上';

  @override
  String get rightStart => '右上';

  @override
  String get rightEnd => '右下';

  @override
  String get leftEnd => '左下';

  @override
  String get centerStart => '中上';

  @override
  String get centerEnd => '中下';

  @override
  String get undo => '上一步';

  @override
  String get clear => '清除';

  @override
  String get magnifier => '放大鏡';

  @override
  String get guide => '標註指引';

  @override
  String get guideDescription => '依序點擊畫面標記四個角（左上、右上、右下、左下），再把中間的 5、6 拖到你量好的標記上；任何一點都可以直接拖曳微調。';

  @override
  String get guideDescriptionMobile =>
      '點選下方「點 1 (左上)」至「點 4 (左下)」按鈕選定角落，再點擊或拖曳畫面標註位置；4 個角點完後，把中間的 5、6 拖到你量好的標記上。';

  @override
  String get noUnanalyzedSessions => '暫無未分析紀錄';

  @override
  String get startAnalysis => '開始分析';

  @override
  String get deleteUnanalyzedConfirm => '確認要刪除此筆未分析紀錄嗎？';

  @override
  String get progressTranscode => '影片轉檔完成';

  @override
  String get progressTracking => '影片追蹤 (Tracking) 完成';

  @override
  String get progressPose => '姿勢估計 (Pose Estimation) 完成';

  @override
  String get progressPostProcessing => '資料後處理完成';

  @override
  String get progressSaved => '全部結束並存檔';

  @override
  String get supportTitle => '聯絡與技術支援';

  @override
  String get supportSubtitle => '如有任何系統使用問題或反饋，歡迎隨時與我們聯繫。';

  @override
  String get contactEmail => '支援信箱';

  @override
  String get systemVersion => '系統版本';

  @override
  String get policyTitle => '隱私權政策';

  @override
  String get policyLastUpdated => '最後更新日期';

  @override
  String get masterDevice => '主控手機';

  @override
  String get masterDeviceDescription => '負責控制所有裝置的開始與結束錄影';

  @override
  String get expectedDeviceCount => '預計連線裝置數: ';

  @override
  String get createRecordingRoom => '建立錄影房間';

  @override
  String get orDivider => '或';

  @override
  String get slaveDevice => '錄影手機';

  @override
  String get enterRoomNumber => '輸入房間號碼';

  @override
  String get selectCameraPosition => '選擇相機位置';

  @override
  String get joinRecordingRoom => '加入錄影房間';

  @override
  String get roomNumber => '房間號碼';

  @override
  String get currentRole => '目前身份';

  @override
  String get roleMaster => '主控手機';

  @override
  String get roleSlave => '錄影手機';

  @override
  String get recordOnlyMode => '純錄影';

  @override
  String get recordOnlyModeDescription => '各台同步錄影，影片只存到各台手機的相簿，不上傳、不分析；不需要標錨點，也不用選選手';

  @override
  String get roleMonitor => '監控端';

  @override
  String get monitor => '監控';

  @override
  String get joinAsMonitor => '以監控模式加入';

  @override
  String get joinAsMonitorDescription => '監控：不錄影、不佔相機位置，只看各台相機的畫面（例如場邊的平板）';

  @override
  String get joinRoomAsMonitorShort => '監控';

  @override
  String get monitorWatchesOnly => '只看各台相機畫面，不錄影';

  @override
  String get localRecording => '本機參與錄影';

  @override
  String get localRecordingAnalysisDescription => '停止錄影後，這台 iPhone 會執行完整 Local 分析，再同步原始影片與結果。';

  @override
  String get localRecordingSingleCameraOnly => 'Local 現場錄影目前只支援一台 iPhone、一個相機；多相機房間仍使用 Server 分析。';

  @override
  String get localAnalysisInProgress => '正在執行 Local 分析...';

  @override
  String get localAnalysisFailed => 'Local 分析失敗，錄影檔已保留，可重新嘗試。';

  @override
  String get retryLocalAnalysis => '重試 Local';

  @override
  String get changeCameraPosition => '更改相機位置:';

  @override
  String get connectedDevices => '已連線設備清單:';

  @override
  String get waitingForConnection => '等待連線中...';

  @override
  String get roomHost => '主控手機';

  @override
  String get recordingInProgress => '正在錄影中...';

  @override
  String get stopRecordingAndUpload => '停止錄影並上傳';

  @override
  String get startSyncRecording => '開始同步錄影';

  @override
  String get requestControl => '要求主控權';

  @override
  String get takeControl => '取得主控權';

  @override
  String get waitingForControlApproval => '等待主控手機審核中...';

  @override
  String get leaveRoom => '離開房間';

  @override
  String get controlTransferRequest => '主控權轉移要求';

  @override
  String controlTransferMessage(String id) {
    return '設備 $id 正在要求此房間的主控權，您同意轉移嗎？';
  }

  @override
  String get approve => '同意';

  @override
  String get reject => '拒絕';

  @override
  String get uploadSeparately => '分別上傳';

  @override
  String get uploadAll => '一起上傳';

  @override
  String get date => '日期';

  @override
  String get time => '時間';

  @override
  String get camera => '相機';

  @override
  String get cameraRoleRunway => '助跑道';

  @override
  String get cameraRolePit => '沙坑・踏板';

  @override
  String cameraWithRole(String camera, String role) {
    return '$camera（$role）';
  }

  @override
  String cameraRoleBadge(String camera, String role) {
    return '$camera：拍$role';
  }

  @override
  String get cameraRoleRunwayHint => '助跑機：框住起跳線前約 10 m 的助跑道，畫面要拍到起跳線';

  @override
  String get cameraRolePitHint => '沙坑機：框住整個沙坑，畫面要拍到白色踏板';

  @override
  String get clickToUpload => '點擊上傳';

  @override
  String get upload => '上傳';

  @override
  String get newRecord => '新增紀錄';

  @override
  String get selectRecord => '選擇紀錄';

  @override
  String get pleaseSelectRecordToUpload => '請選擇欲上傳的紀錄';

  @override
  String get cameraIndexNumber => '第幾個相機';

  @override
  String get pleaseSelectRunnerFirst => '請先選擇選手';

  @override
  String get pleaseUploadAllVideos => '請上傳所有視頻';

  @override
  String get noUnanalyzedRecords => '目前沒有未分析的紀錄';

  @override
  String get switchLens => '更換鏡頭';

  @override
  String get pleaseSelectRunnerToRecord => '請先選擇選手才能開始錄影';

  @override
  String camerasNotAllConnected(int current, int total) {
    return '尚有相機未連線 (目前: $current/$total)';
  }

  @override
  String get camerasNotAllReady => '部分相機尚未橫放裝置 (未就緒)';

  @override
  String get autoUploading => '自動上傳中...';

  @override
  String get pleaseHoldDeviceHorizontally => '請橫放裝置錄製';

  @override
  String get pleaseSetAnchorFullscreen => '請進入全螢幕設定錨點';

  @override
  String get noVideoData => '無影片資料';

  @override
  String get analysisFailedTitle => '分析失敗！';

  @override
  String get analysisFailedDescription => '此次影片分析失敗，可以在操作卡片按「重新分析」，或刪除這一趟';

  @override
  String get metricDistance => '距離';

  @override
  String get metricVelocity => '速度';

  @override
  String get metricAcceleration => '加速度';

  @override
  String get metricDistanceUnit => '距離 (m)';

  @override
  String get metricVelocityUnit => '速度 (m/s)';

  @override
  String get metricAccelerationUnit => '加速度 (m/s²)';

  @override
  String get timeWithUnit => '時間 (s)';

  @override
  String get chartKneeAngle => '膝關節角度';

  @override
  String get chartHipAngle => '髖關節角度';

  @override
  String get chartElbowFlexion => '手肘彎曲角度';

  @override
  String get chartPelvisTorsoAngle => '骨盆軀幹角度';

  @override
  String get angleUnit => '角度 (度)';

  @override
  String get legendLeft => '左側';

  @override
  String get legendRight => '右側';

  @override
  String get longJumpMode => '跳遠模式';

  @override
  String get longJumpModeDescription => '使用錨點幾何與起跳前腳步校正偵測起跳、最長騰空及落地；錨點範圍須涵蓋跑道與沙坑';

  @override
  String get longJumpServerOnly => '跳遠目前只支援 Server 分析。';

  @override
  String get viewUploadedVideo => '查看影片';

  @override
  String get runningDirection => '跑步方向';

  @override
  String get runningDirectionAuto => '自動判斷';

  @override
  String get leftToRight => '從左到右';

  @override
  String get rightToLeft => '從右到左';

  @override
  String get runningDirectionDescription => '選手在畫面中往哪邊跑。選了方向，分析時會排除往反方向移動的人；不確定就選「自動判斷」。';

  @override
  String tourStep(int current, int total) {
    return '步驟 $current / $total';
  }

  @override
  String get tourPrevious => '上一步';

  @override
  String get tourNext => '下一步';

  @override
  String get tourSkip => '跳過導覽';

  @override
  String get tourFinish => '完成導覽';

  @override
  String get tourHelp => '操作指引';

  @override
  String get tourReplay => '重新觀看教學';

  @override
  String get tourNavSidebarTitle => '主選單導覽列';

  @override
  String get tourNavSidebarDesc => '可在此快速切換「跑步分析」、「影片上傳」與「同步錄影」三大功能模組。';

  @override
  String get tourNavLangTitle => '多國語系切換';

  @override
  String get tourNavLangDesc => '支援繁體中文與 English 即時切換，系統也會自動辨識瀏覽器預設語系。';

  @override
  String get tourNavHelpTitle => '隨時開啟操作指引';

  @override
  String get tourNavHelpDesc => '在任何畫面點擊「❓」即可重新啟動該頁面的步驟式操作說明。';

  @override
  String get tourPlaybackRunnerTitle => '選手選擇與切換';

  @override
  String get tourPlaybackRunnerDesc => '點擊此處可下拉選擇欲查看的選手，並載入該選手的所有歷史分析紀錄。';

  @override
  String get tourPlaybackSidebarToggleTitle => '側邊欄收摺與展開';

  @override
  String get tourPlaybackSidebarToggleDesc => '點擊此圖示按鈕可快速收摺或展開左側的歷史分析紀錄面板，釋放更多空間以檢視影像與圖表。';

  @override
  String get tourPlaybackHistoryTitle => '歷史紀錄列表';

  @override
  String get tourPlaybackHistoryDesc => '列出該選手的所有跑步分析場次，點擊可切換至不同紀錄。';

  @override
  String get tourPlaybackMobileRecordTitle => '開啟歷史紀錄選單';

  @override
  String get tourPlaybackMobileRecordDesc => '點擊此卡片可開啟該選手的歷史分析紀錄列表，切換至不同紀錄場次。';

  @override
  String get tourPlaybackPlayerTitle => '連續跑步影像播放器';

  @override
  String get tourPlaybackPlayerDesc => '依序串接各相機機位的連續跑步動態影像，拖曳時間軸可與運動學圖表即時連動同步分析。';

  @override
  String get tourPlaybackInfoTitle => '動作與統計資訊';

  @override
  String get tourPlaybackInfoDesc => '呈現步頻、步幅、平均速度、總時間等關鍵數據與分析狀態。';

  @override
  String get tourPlaybackChartsTitle => '運動學指標與關節角度圖表';

  @override
  String get tourPlaybackChartsDesc => '包含距離、速度、加速度與各關節（膝/髖/手肘/軀幹）隨時間變化的波形曲線，支援點擊展開收摺與懸浮數值查看。';

  @override
  String get tourPlaybackActionsTitle => '操作功能與報表匯出';

  @override
  String get tourPlaybackActionsDesc => '提供下載 PDF 跑步分析綜合報告、匯出 CSV 關節運動學原始數據，以及刪除此筆分析場次的功能。';

  @override
  String get tourRecordMasterTitle => '主控手機：建立房間';

  @override
  String get tourRecordMasterDesc => '要當主控手機的裝置，在此設定預期參與的相機總數 (1~7 台)，點擊「建立錄影房間」生成專屬房號。';

  @override
  String get tourRecordSlaveTitle => '錄影手機：加入房間與機位';

  @override
  String get tourRecordSlaveDesc => '作為各視角相機的錄影手機，在此輸入主控手機生成的房號並選擇負責的相機機位（如相機 2）後加入房間。';

  @override
  String get tourRecordConfigTitle => '主控手機：參數配置與選手設定';

  @override
  String get tourRecordConfigDesc => '主控手機可指定選手、預期相機總數 (1~7 台)、幀率 (FPS) 與備註資訊。';

  @override
  String get tourRecordLocalTitle => '主控手機：本機鏡頭錄影';

  @override
  String get tourRecordLocalDesc => '主控手機亦可作為其中一台相機機位參與錄影，開啟開關後可指派主控手機鏡頭所負責的相機機位編號。';

  @override
  String get tourRecordDevicesTitle => '連線設備清單與機位就緒';

  @override
  String get tourRecordDevicesDesc => '即時監控主控手機與所有錄影手機連線狀態。各相機裝置將手機水平橫放並完成跑道校正後，即會亮起綠燈代表已就緒。';

  @override
  String get tourRecordCameraTitle => '相機即時預覽與進入全螢幕';

  @override
  String get tourRecordCameraDesc => '呈現即時相機畫面，支援鏡頭切換與變焦拉桿。點擊右上角全螢幕按鈕即可放大進入全螢幕畫面。';

  @override
  String get tourRecordAnchorToggleTitle => '全螢幕相機與啟動錨點設定';

  @override
  String get tourRecordAnchorToggleDesc => '進入全螢幕相機後，點擊左上角「設定錨點」按鈕，系統將自動擷取即時畫面並進入跑道空間校正模式。';

  @override
  String get tourRecordAnchorPointsTitle => '跑道六點空間校正';

  @override
  String get tourRecordAnchorPointsDesc =>
      '在凍結畫面上依序點擊四個角，再把中間的 5、6 拖到你量好的標記上（任何一點都可以直接拖曳微調），6 點都放好後點擊「確認錨點」。';

  @override
  String get tourRecordAnchorPointsDescMobile =>
      '點選下方「點 1 (左上)」至「點 4 (左下)」按鈕切換目標，在全螢幕畫面上點擊或拖曳標註四個角；接著把 5、6 拖到你量好的標記上，完成後點擊「確認錨點」。';

  @override
  String get tourRecordDistanceDialogTitle => '填入現場量的實際距離';

  @override
  String get tourRecordDistanceDialogDesc =>
      '照現場量的，填點 1 到點 5、點 5 到點 2、點 1 到點 4 的實際距離（公尺），按「確認並套用」。';

  @override
  String get tourRecordFullscreenRecordTitle => '主控手機：全螢幕同步錄影';

  @override
  String get tourRecordFullscreenRecordDesc =>
      '主控手機在全螢幕相機畫面下，亦可直接點擊右下角的紅色錄影按鈕啟動所有相機同步錄影，無需返回房間主畫面。';

  @override
  String get tourRecordAnchorDoneTitle => '校正完成與返回房間';

  @override
  String get tourRecordAnchorDoneDesc => '儲存後畫面回復即時相機預覽，左上角顯示綠色「錨點已設定」標籤。點擊右上角按鈕即可離開全螢幕返回房間。';

  @override
  String get tourRecordButtonTitle => '要求主控權與一鍵同步錄影';

  @override
  String get tourRecordButtonDesc =>
      '錄影手機可隨時點擊「要求主控權」升級為主控手機。全員就緒後由主控手機一鍵發送同步錄影指令，錄影結束後所有相機並行自動上傳！';

  @override
  String get tourRecordMasterButtonTitle => '主控手機：一鍵同步錄影與並行上傳';

  @override
  String get tourRecordMasterButtonDesc =>
      '待所有機位設備皆完成校正並就緒（綠燈），由主控手機點擊紅色「開始錄影」按鈕即可同步啟動所有相機，錄影結束後全機位自動並行上傳！';

  @override
  String get tourRecordSlaveButtonTitle => '錄影手機：等待指令與要求主控權';

  @override
  String get tourRecordSlaveButtonDesc =>
      '錄影手機將等待主控手機發送同步錄影指令；若現場有需求，錄影手機亦可點擊「要求主控權」升級為主控手機接管全場控制！';

  @override
  String get tourRecordSlaveCameraPosTitle => '錄影手機：更改相機機位';

  @override
  String get tourRecordSlaveCameraPosDesc =>
      '錄影手機加入房間後，若需切換負責的相機視角（例如改為相機 3），可在此下拉選單隨時切換，系統將即時同步更新機位配置。';

  @override
  String get tourRecordRequestControlTitle => '錄影手機：要求主控權';

  @override
  String get tourRecordRequestControlDesc =>
      '錄影手機完成空間校正並確認就緒後，將等待主控手機發送錄影指令；若現場需要變更操作者，可點擊此按鈕向主控手機「要求主控權」，經主控手機確認同意後即可接管房間轉為主控手機身份。';

  @override
  String get tourRecordLeaveRoomTitle => '離開房間';

  @override
  String get tourRecordLeaveRoomDesc => '點擊此按鈕可中斷目前房間連線並返回錄影首頁。若為主控手機離開將會結束該房間連線，錄影手機離開則僅退出本機連線。';

  @override
  String get tourRecordChoicePrompt => '請選擇欲說明的流程：';

  @override
  String get tourRecordChoiceBoth => '兩者皆看';

  @override
  String get tourRecordChoiceMaster => '僅看「主控手機」';

  @override
  String get tourRecordChoiceSlave => '僅看「錄影手機」';

  @override
  String get tourRecordRoomInfoTitle => '房間號碼與目前身分';

  @override
  String get tourRecordRoomInfoDesc =>
      '進入房間後，頂部清楚標示當前專屬「房間號碼」（提供其他相機裝置輸入加入）以及本機在此房間中的「目前身分」（主控手機或錄影手機）。';

  @override
  String get tourRecordMasterRoomInfoDesc => '建立房間後生成專屬「房間號碼」，並標記為「主控手機」身分。其他相機裝置輸入此房號即可加入此連線房間。';

  @override
  String get tourRecordSlaveRoomInfoDesc =>
      '成功加入房間後，頂部顯示當前連線之「房間號碼」與「錄影手機」身分標籤，確認已正確連入主控手機所建立之錄影房間。';

  @override
  String get tourRecordShareTitle => '邀請相機加入（QR Code 與連結）';

  @override
  String get tourRecordShareDesc =>
      '主控手機可點擊「分享房間」產生專屬 QR Code 供其他手機掃描，或點擊「複製連結」發送加入房間網址，其他裝置開啟後將自動進入此房間進行同步錄影。';

  @override
  String get tourRecordInquiryTitle => '請選擇欲導覽的錄影流程';

  @override
  String get tourRecordInquirySubtitle => '主控手機與錄影手機的初始操作流程不同，請選擇您欲了解的角色模式：';

  @override
  String get tourRecordInquiryBothTitle => '兩者皆看 (完整流程)';

  @override
  String get tourRecordInquiryBothDesc => '完整檢視主控手機與錄影手機雙方的所有操作步驟與協作流程。';

  @override
  String get tourRecordInquiryBothSteps => '共 17 步驟';

  @override
  String get tourRecordInquiryMasterTitle => '主控手機流程';

  @override
  String get tourRecordInquiryMasterDesc => '建立房間、全域參數配置、監控各機位狀態、跑道空間校正與一鍵同步錄影。';

  @override
  String get tourRecordInquiryMasterSteps => '共 14 步驟';

  @override
  String get tourRecordInquirySlaveTitle => '錄影手機流程';

  @override
  String get tourRecordInquirySlaveDesc => '輸入房號加入指定機位、確認設備就緒、跑道空間校正與隨時要求主控權。';

  @override
  String get tourRecordInquirySlaveSteps => '共 11 步驟';

  @override
  String get tourRecordInquiryStartButton => '開始導覽';

  @override
  String get tourUploadTabsTitle => '上傳模式選擇';

  @override
  String get tourUploadTabsDesc => '提供「一次上傳所有視角」（單人多機同步上傳）與「分批上傳」（各相機分別上傳或接續未完成紀錄）兩種工作模式。';

  @override
  String get tourUploadRunnerTitle => '選手身分選取';

  @override
  String get tourUploadRunnerDesc => '可切換「選擇選手」從下拉清單快速選取，或切換「新增選手」直接輸入選手姓名建立新檔案。';

  @override
  String get tourUploadConfigTitle => '拍攝參數與錄影配置';

  @override
  String get tourUploadConfigDesc => '設定影片拍攝日期與時間、預期機位總數 (1~7 台)、相機幀率 (FPS) 及相關備註資訊。';

  @override
  String get tourUploadVideoTitle => '影片檔案選取與預覽';

  @override
  String get tourUploadVideoDesc => '選取各機位所拍攝的影片檔案，支援 MP4、MOV、AVI、MKV、WebM、M4V 等多種主流格式並即時產生預覽縮圖。';

  @override
  String get tourUploadAnchorTitle => '跑道空間錨點校正';

  @override
  String get tourUploadAnchorDesc =>
      '於影片首幀依序點擊標註跑道四角點（左上、右上、右下、左下）並輸入實際公尺距離，建立精準空間坐標系（中線點自動計算產生，亦可拖曳微調）。';

  @override
  String get tourUploadAnchorDescMobile =>
      '點選下方「點 1 (左上)」至「點 6 (中下)」按鈕選定目標錨點，於影片畫面上點擊或拖曳標註跑道各點，並輸入實際公尺距離以建立空間坐標系。';

  @override
  String get tourUploadSubmitTitle => '上傳並啟動 AI 分析';

  @override
  String get tourUploadSubmitDesc => '點擊後將影片與錨點資料提交至後端，自動執行骨架追蹤、姿勢估計與運動學運算流水線。';

  @override
  String get tourUploadSepTabsTitle => '分批工作模式切換';

  @override
  String get tourUploadSepTabsDesc =>
      '分批上傳提供「新增紀錄」（建立全新場次）與「選擇紀錄」（接續未完成場次）兩種途徑。可點選下方選項切換流程，點擊「下一步」開始導覽。';

  @override
  String get tourUploadSepNewTitle => '新增紀錄（拍攝參數設定）';

  @override
  String get tourUploadSepNewDesc => '設定全新場次的錄製日期與時間、預期相機總數 (1~7 台)、FPS 與備註，從第 1 台相機開始依序上傳。';

  @override
  String get tourUploadSepSelectTitle => '選擇紀錄（接續未完成場次）';

  @override
  String get tourUploadSepSelectDesc => '列出該選手先前尚未上傳齊全的歷史場次（如已傳機位 1、尚缺機位 2 與 3），選取後即可接續補傳剩餘機位。';

  @override
  String get tourUploadSepCameraTitle => '當前相機機位選取';

  @override
  String get tourUploadSepCameraDesc => '從下拉選單切換目前欲上傳的相機編號（如相機 1 至相機 5）。';

  @override
  String get tourUploadSepVideoTitle => '單機位影片檔案選取';

  @override
  String get tourUploadSepVideoDesc => '點擊選取或拖曳該機位所對應的影片檔案，支援 MP4、MOV、AVI 等主流格式並預覽首幀縮圖。';

  @override
  String get tourUploadSepSubmitTitle => '分批提交與分析啟動';

  @override
  String get tourUploadSepSubmitDesc => '點擊上傳目前機位影片；待所有機位影片皆上傳完畢後，系統將自動合併並啟動 AI 運動學分析。';

  @override
  String get tourUploadSepChoicePrompt => '請選擇欲說明的流程：';

  @override
  String get tourUploadSepChoiceBoth => '兩者皆看';

  @override
  String get tourUploadSepChoiceNew => '僅看「新增紀錄」';

  @override
  String get tourUploadSepChoiceSelect => '僅看「選擇紀錄」';

  @override
  String get uncompletedRecordsPlaceholder => '未分析歷史紀錄';

  @override
  String get shareRoom => '分享房間';

  @override
  String get copyLink => '複製連結';

  @override
  String get copyJoinLink => '複製加入連結';

  @override
  String get joinLinkCopied => '已複製房間加入連結！';

  @override
  String get showJoinQrCode => '顯示 QR Code';

  @override
  String get inviteDeviceTitle => '邀請相機裝置加入';

  @override
  String get inviteDeviceSubtitle => '使用手機相機掃描下方 QR Code，或透過分享連結直接加入此房間';

  @override
  String get roomJoinUrl => '加入連結';

  @override
  String get autoFilledRoomNumber => '已自動帶入房間號碼';

  @override
  String get deepLinkAppFallbackHint => '若裝置已安裝 App 將優先自動開啟 App，若未安裝則由瀏覽器開啟網頁版。';

  @override
  String get enterSessionCodeOrLink => '輸入補傳代碼或貼上連結';

  @override
  String get sessionCodeInputHint => '輸入 Session ID 或貼上完整連結';

  @override
  String get loadSession => '載入';

  @override
  String get loadSessionFailed => '找不到此待補傳紀錄或該紀錄已分析完成';

  @override
  String get loadSessionSuccess => '已成功載入待補傳紀錄！';

  @override
  String get copySessionCode => '複製補傳代碼';

  @override
  String get copySessionLink => '複製補傳連結';

  @override
  String get sessionCodeCopied => '已複製補傳代碼！';

  @override
  String get sessionLinkCopied => '已複製補傳連結！';

  @override
  String get sharedSessionBadge => '外部協同補傳';

  @override
  String get allCamerasUploadedExternalNotice => '所有相機影片已全數上傳完畢！系統已自動開始 AI 運動學分析。';

  @override
  String get uploadSuccessNotice => '上傳完成通知';

  @override
  String get sessionLoadedBannerTitle => '已載入外部補傳紀錄';

  @override
  String sessionLoadedBannerSubtitle(String runnerName, String missingCameras) {
    return '選手：$runnerName ｜ 缺機位：$missingCameras';
  }

  @override
  String missingCameras(String cameras) {
    return '缺相機 $cameras';
  }

  @override
  String get selectRunnerOrEnterCodePrompt => '請先選擇選手，或於上方輸入補傳代碼/連結';

  @override
  String get slowNetworkMode => '網路慢模式（背景／稍後上傳）';

  @override
  String get slowNetworkModeDesc => '結束錄影後立即解鎖可拍下一位選手，影片先存入待傳佇列於背景排隊或稍後手動上傳';

  @override
  String get slowNetworkModeActiveBadge => '網路慢模式已啟用（結束錄影後將直接存入佇列，不阻塞下一趟錄影）';

  @override
  String get pauseAutoUploadToggle => '暫停自動上傳（先僅暫存本機，等拍完再手動一鍵上傳）';

  @override
  String get notifyAllDevicesUpload => '通知所有裝置開始上傳';

  @override
  String get stopRecordingAndQueue => '結束錄影（存入待傳佇列）';

  @override
  String get uploadQueueTitle => '本機待上傳影片佇列';

  @override
  String get uploadAllQueued => '全部開始上傳';

  @override
  String get clearCompletedUploads => '清除已完成';

  @override
  String get queueStatusPaused => '已暫存（待手動上傳）';

  @override
  String get queueStatusQueued => '排隊等待中';

  @override
  String get queueStatusUploading => '上傳中...';

  @override
  String get queueStatusCompleted => '已上傳完成';

  @override
  String get queueStatusFailed => '上傳失敗';

  @override
  String get retryUpload => '重試上傳';

  @override
  String get uploadNow => '立即上傳';

  @override
  String get saveVideoToLocal => '下載備份';

  @override
  String devicePendingUploads(int count) {
    return '待上傳: $count 部';
  }

  @override
  String deviceUploadingBadge(int count) {
    return '背景上傳中 ($count)';
  }

  @override
  String get keyboardDone => '完成';

  @override
  String get levelIndicator => '電子水平儀';

  @override
  String get levelCalibrated => '水平';

  @override
  String get levelPitch => '仰俯';

  @override
  String get levelSensorUnavailable => '未偵測到陀螺儀感測器';

  @override
  String slavesNotReadyWarning(String cameras) {
    return '$cameras 尚未準備就緒 (請確認橫放與錨點設定)';
  }

  @override
  String get kickDeviceTooltip => '將此裝置移出房間';

  @override
  String get kickDeviceConfirmTitle => '移出裝置';

  @override
  String kickDeviceConfirmMessage(String deviceId) {
    return '確定要將裝置「$deviceId」移出房間嗎？';
  }

  @override
  String get kickedByHost => '您已被主控手機移出房間';

  @override
  String get thisDevice => '此裝置';

  @override
  String get hostPromptRotateAndAnchor => '主控手機已嘗試啟動錄影，請將手機橫放並設定錨點以準備就緒！';

  @override
  String get hostPromptRotateOnly => '主控手機已嘗試啟動錄影，請將手機橫放以準備就緒！';

  @override
  String get hostPromptAnchorOnly => '主控手機已嘗試啟動錄影，請設定錨點以準備就緒！';

  @override
  String get cameraFpsNotReported => 'FPS 未回報';

  @override
  String cameraFpsMismatch(int expected) {
    return '和設定的 $expected FPS 不符';
  }

  @override
  String hostChangedFps(int fps) {
    return '主控手機已將錄影 FPS 改為 $fps，相機已自動切換';
  }

  @override
  String get myActiveRooms => '我的活動中房間';

  @override
  String get searchMyRooms => '搜尋我的房間';

  @override
  String get noActiveRoomsFound => '目前沒有您建立的活動中房間';

  @override
  String roomCamerasProgress(int assigned, int total) {
    return '已分配相機: $assigned/$total';
  }

  @override
  String get cameraOccupied => '已使用';

  @override
  String get analyzeUploadedCameras => '用已上傳的相機分析';

  @override
  String get analyzeUploadedCamerasTitle => '用已上傳的相機分析？';

  @override
  String analyzeUploadedCamerasMessage(String cameras) {
    return '相機 $cameras 沒有影片。缺的那一段跑道不會有步幅和速度，平均值只算有影片的路段；跳遠一定要有沙坑相機。備註會記下缺哪幾台。';
  }

  @override
  String analyzeUploadedCamerasFailed(String reason) {
    return '無法開始分析：$reason';
  }

  @override
  String get reanalyzeSession => '重新分析';

  @override
  String get reanalyzeSessionTitle => '重新分析這一趟？';

  @override
  String get reanalyzeSessionMessage => '用這一趟已上傳的影片再分析一次。伺服器重開、一時出錯而失敗的，通常可以成功；影片本身有問題的，會再失敗一次。';

  @override
  String get reanalyzeSessionStarted => '已重新排入分析';

  @override
  String reanalyzeSessionFailed(String reason) {
    return '無法重新分析：$reason';
  }

  @override
  String get analysisFailedNoReason => '這一趟失敗時，伺服器還沒有記錄失敗原因。可以按「重新分析」再試一次；如果又失敗，就會顯示原因。';

  @override
  String get reviewWarningNoPitCalibration => '這次沒有沙坑標定，無法換算距離。';

  @override
  String get reviewWarningLandingBeforePitEdge => '落點換算後在沙坑邊之前（應在沙坑內），沙坑標定可能有誤，進沙坑距離以 0 計。';

  @override
  String get reviewWarningInvalidTimestamps => '影片時間資訊異常，無法分析。';

  @override
  String get reviewWarningLandingOutsideCalibration => '落點在沙坑標定範圍外，距離可能不準。';

  @override
  String get reviewWarningCalibrationInconsistent => '沙坑標定點彼此不一致，請確認中間兩點有拉到量好的位置。';

  @override
  String get reviewWarningTakeoffToeOffBoard => '標定自我檢查沒通過：起跳點換算後不在踏板上（應在沙坑外約 2 m），沙坑點或尺寸可能標錯。';

  @override
  String get reviewWarningNoTakeoffToe => '離板時腳尖看不清楚，算不出起跳點。';

  @override
  String get reviewWarningNoLandingHeel => '落沙時腳跟看不清楚，無法換算距離。';

  @override
  String get reviewWarningNoSandLanding => '沒有找到落沙的那一幀。';

  @override
  String get reviewWarningTakeoffNearLine => '起跳腳尖距離起跳線不到 3 cm，在骨架點的誤差範圍內，建議看影片確認。';

  @override
  String get reviewWarningBoardOffsetMismatch =>
      '影片中偵測到的踏板位置，和沙坑標定換算的「踏板在沙坑前 2 m」對不起來，請確認沙坑尺寸或標定點。';

  @override
  String get reviewWarningSandMarkFarBehindHeel => '人物分割找到的沙坑痕跡離腳跟太遠，判定為分割錯誤，改用腳跟計算。';

  @override
  String get reviewWarningSegmentationUnavailable => '伺服器沒有人物分割模型，落點只用腳跟計算。';

  @override
  String get reviewWarningSandTraceUnconfirmed => '沙痕證據不足，距離暫用首次落沙的腳跟估計。';

  @override
  String get reviewWarningSandTraceOccluded => '沙痕被遮擋，落點依連續影格的身體接觸位置推估。';

  @override
  String get reviewWarningBoardPartlyCovered =>
      '白色踏板被輔助板蓋住，起跳線由露出的一小段白板推算；起跳腳若踩在輔助板上（比地面高），離線距離可能偏差約 10–20 cm。';

  @override
  String get reviewWarningTooFewPoseFrames => '骨架幀數太少，無法分析。';

  @override
  String get reviewWarningRunDirectionMismatch =>
      '有相機偵測到的跑步方向與設定相反，已依實際方向分析；請確認「跑步方向」設定，或那台相機是否架在跑道另一側。';

  @override
  String get reviewWarningApproachBoardStepNotSeenByRunwayCamera =>
      '助跑機沒有拍到踩板那一步，最後三步的步幅與助跑速度無法量測（沙坑機沒有助跑道的標定，不用它推算）。請讓助跑機拍到起跳板和板後約 2 公尺。';

  @override
  String get reviewWarningApproachRunwayPartial =>
      '助跑機的標定範圍沒有涵蓋最後三步的全部觸地點，只顯示量得到的步幅。請把助跑機的長方形從起跳線往回框至少 8 公尺。';

  @override
  String get reviewWarningFrontCameraEventsDisagree => '助跑機與沙坑機看到的起跳或落地時間對不上，請看影片確認。正式距離以沙坑機為準。';

  @override
  String get reviewWarningFrontCameraSyncDisagrees =>
      '助跑機和沙坑機的影片，對齊後的時間和同步錄影差超過 3 格，畫面上的事件時間可能不準，請看影片確認。正式距離以沙坑機為準。';

  @override
  String get reviewWarningApproachRunwayNoHomography => '助跑機沒有標定（錨點），最後三步無法量測。';

  @override
  String get reviewWarningApproachRunwayNoPose => '助跑機沒有追蹤到選手，最後三步無法量測。';

  @override
  String get reviewWarningApproachFromBoardStepNotLine => '沒有偵測到起跳線，最後幾步的位置以踩板的腳尖為 0 點。';

  @override
  String get reviewTrackingUnavailable => '這次試跳無法分析（追蹤中斷或資料不足）';

  @override
  String get reviewFoulOverLine => '犯規 · 越線';

  @override
  String get reviewPossibleFoul => '疑似超線';

  @override
  String get reviewLineNotJudged => '完成試跳 · 未判踩線';

  @override
  String get reviewValidJump => '有效試跳';

  @override
  String get reviewNoTakeoff => '未起跳';

  @override
  String get reviewCannotAnalyze => '無法分析';

  @override
  String get reviewLongJumpAnalysis => '跳遠分析';

  @override
  String get reviewGoodData => '資料品質良好';

  @override
  String get reviewBoardNotFound => '影片中找不到白色踏板，未判定是否踩線';

  @override
  String get reviewPersonSegmentation => '人物分割估計';

  @override
  String get reviewKeypointEstimate => '關鍵點估計';

  @override
  String get reviewTakeoffEvidence => '起跳檢查（判定依據）';

  @override
  String get reviewFoulPartialCaption => '黃框＝輔助板旁露出的白色踏板；紅線＝由它推出的起跳線；圓圈＝起跳腳尖；以沙坑標定換算';

  @override
  String get reviewFoulCaption => '紅線＝起跳線（踏板靠沙坑那一側的邊）；圓圈＝起跳腳尖；以國際標準踏板寬 20 cm 換算';

  @override
  String get reviewOfficialResult => '正式成績';

  @override
  String get reviewOverLine => '越線';

  @override
  String get reviewToeCrossedLine => '腳尖超過起跳線';

  @override
  String get reviewFlightTime => '騰空時間';

  @override
  String get reviewToeOffToSand => '離板 → 落沙';

  @override
  String get reviewBoardContactTime => '觸板時間';

  @override
  String get reviewTouchdownToToeOff => '踩板 → 離板';

  @override
  String get reviewApproachSpeed => '助跑速度';

  @override
  String get reviewRunUpNotMeasured => '單機拍攝無法量測助跑速度與步幅，請加一台助跑機。';

  @override
  String get reviewOverLineShort => '超線';

  @override
  String get reviewSuspectedFoul => '疑似犯規';

  @override
  String get reviewBoardLoss => '踏板損失';

  @override
  String get reviewPointToLine => '起跳點到起跳線';

  @override
  String get reviewTakeoffImage => '起跳檢查圖';

  @override
  String get reviewPartialCaption => '黃框＝露出的白色踏板；線＝推出的起跳線；圓圈＝起跳腳尖（以沙坑標定換算）';

  @override
  String get reviewBoardCaption => '線＝起跳線；圓圈＝起跳腳尖（以標準踏板寬 20 cm 換算）';

  @override
  String get reviewLandingImage => '落點檢查圖';

  @override
  String get reviewLandingCaption => '黃線每 1 m；紅圈＝量距落點';

  @override
  String get reviewActualFromToe => '實際跳距（從起跳腳尖量）';

  @override
  String get reviewOfficialFromLine => '正式量法（從起跳線量）';

  @override
  String get reviewToeReference => '腳尖位置依據';

  @override
  String get reviewPitScaleNoBoard => '沙坑標定換算（影片中沒有踏板可對照）';

  @override
  String get reviewBoardScale => '對照踏板（板寬 20 cm）、踏板在沙坑前 2 m';

  @override
  String get reviewDistanceIntoPit => '進沙坑距離';

  @override
  String get reviewBoardToPit => '踏板到沙坑';

  @override
  String get reviewToeDistanceBoard => '腳尖到起跳線（踏板寬換算）';

  @override
  String get reviewToeDistancePit => '腳尖到起跳線（沙坑標定換算）';

  @override
  String get reviewLineReference => '起跳線依據';

  @override
  String get reviewVisibleBoardStrip => '輔助板旁露出的白色踏板';

  @override
  String get reviewDetectedBoardToPit => '偵測到的踏板離沙坑';

  @override
  String get reviewLandingReference => '落點依據';

  @override
  String get reviewContactFoot => '腳部';

  @override
  String get reviewContactButtocks => '臀部';

  @override
  String get reviewContactHand => '手部';

  @override
  String get reviewContactKnee => '膝部';

  @override
  String get reviewContactElbow => '手肘';

  @override
  String get reviewContactShoulder => '肩部';

  @override
  String get reviewContactUnknown => '部位未確認';

  @override
  String get reviewLandingBodyPart => '落點接觸部位';

  @override
  String get reviewDistanceFromLine => '跳遠距離（從起跳線量）';

  @override
  String get reviewFoulBoard => '犯規 · 踩線';

  @override
  String get reviewFootCrossedLine => '起跳腳越過起跳線';

  @override
  String get reviewFoulNoResult => '正式比賽中踩線犯規不計成績';

  @override
  String get reviewNearLineCaution => '差距在骨架點誤差範圍內（< 3 cm），建議看影片確認';

  @override
  String get reviewImageFailed => '檢查圖載入失敗';

  @override
  String get reviewAttemptResult => '試跳結果';

  @override
  String get reviewLongestAirborne => '最長離地';

  @override
  String get reviewFinalStepClearance => '最後一步離線';

  @override
  String get reviewFinalContactBeforeLine => '越線前最後著地';

  @override
  String get reviewPastLine => '越線後';

  @override
  String get reviewStepUnit => '步';

  @override
  String get reviewContinuedIntoPit => '在沙坑裡繼續跑';

  @override
  String get reviewApproachBeforeLine => '越線前最後幾步';

  @override
  String get reviewNoPitOrBoard => '沒有沙坑標定也沒找到踏板，無法判斷起跳線位置。';

  @override
  String get reviewLineCrossingImage => '過線檢查圖';

  @override
  String get reviewLineCrossingCaption => '紅線＝起跳線；綠圈＝線前著地，紅圈＝越線後著地';

  @override
  String get reviewCrossedLine => '經過起跳線';

  @override
  String get reviewLastStepBeforeLine => '最後一步（線前）';

  @override
  String get reviewLastStride => '最後一步';

  @override
  String get reviewLastStrides => '最後幾步步幅';

  @override
  String get reviewTypicalRhythm => '倒數第二步長、最後一步短：典型起跳節奏';

  @override
  String get reviewFinalStepNotShorter => '最後一步沒有縮短';

  @override
  String get reviewTakeoffPhases => '起跳階段';

  @override
  String get reviewDetailsAndImages => '詳細數據與檢查圖';

  @override
  String get reviewRunway => '助跑道';

  @override
  String get reviewSandpit => '沙坑';

  @override
  String get reviewTakeoffLine => '起跳線';

  @override
  String get reviewTakeoff => '起跳';

  @override
  String get reviewLanding => '落點';

  @override
  String get reviewPassedWithoutJump => '越線後繼續跑進沙坑，沒有起跳';

  @override
  String get reviewJumpDiagram => '跳躍示意圖';

  @override
  String get reviewDiagramSubtitle => '與影片同方向 · 以起跳線為 0 m';

  @override
  String get reviewFoulTouchdown => '踩板 TD · 犯規';

  @override
  String get reviewTouchdownEvent => '踩板 TD';

  @override
  String get reviewToeOffEvent => '離板 TO';

  @override
  String get reviewSandContact => '落沙';

  @override
  String get reviewTimesEstimated => '時間為同步估計';

  @override
  String get reviewLossDiagramScale => '示意圖：損失那一段放大畫，其他照比例';

  @override
  String get reviewOfficialFromLineFull => '正式成績（從起跳線量）';

  @override
  String get reviewLossDifference => '踏板損失（實際 − 正式）';

  @override
  String get reviewToe => '腳尖';

  @override
  String get reviewCannotMeasure => '無法量測';

  @override
  String get reviewLastThreeAverage => '最後三步平均';

  @override
  String reviewLastStepsAverage(int steps) {
    return '最後 $steps 步平均';
  }

  @override
  String reviewIssues(int count) {
    return '需確認 $count 項';
  }

  @override
  String reviewToePastDistance(String distance) {
    return '腳尖超過起跳線 $distance';
  }

  @override
  String reviewAccurateTakeoff(String distance) {
    return '踩板精準，線後僅 $distance';
  }

  @override
  String reviewTakeoffBehind(String distance) {
    return '起跳點在線後 $distance';
  }

  @override
  String reviewFlightSeconds(String time) {
    return '騰空 $time 秒';
  }

  @override
  String reviewEstimatedPart(String part) {
    return '$part（推定）';
  }

  @override
  String reviewPastBy(String distance) {
    return '越線 $distance';
  }

  @override
  String reviewBehindBy(String distance) {
    return '線後 $distance';
  }

  @override
  String reviewToeCrossedBy(String distance) {
    return '起跳腳尖越過起跳線 $distance cm';
  }

  @override
  String reviewActualDistanceLabel(String distance) {
    return '實際跳距（從腳尖量）$distance m';
  }

  @override
  String reviewNoTakeoffLastStep(String distance) {
    return '最後一步在起跳線前 $distance，下一步直接越線，沒有騰空';
  }

  @override
  String reviewNoTakeoffAirborne(String time) {
    return '經過踏板時沒有騰空（最長離地 $time 秒）';
  }

  @override
  String reviewAirborneRequired(String time) {
    return '起跳需 ≥ $time s';
  }

  @override
  String reviewTimeAndFrame(String time, int frame) {
    return '$time s（第 $frame 幀）';
  }

  @override
  String reviewPhaseContact(String time) {
    return '觸板 $time s';
  }

  @override
  String reviewPhaseFlight(String time) {
    return '騰空 $time s';
  }

  @override
  String reviewPhaseTd(String time) {
    return '踩板 $time';
  }

  @override
  String reviewPhaseTo(String time) {
    return '▲ 離板 $time';
  }

  @override
  String reviewPhaseLanding(String time) {
    return '落沙 $time';
  }

  @override
  String reviewLineToLandingFoul(String distance) {
    return '起跳線 → 落點  $distance m（犯規）';
  }

  @override
  String reviewLineToLanding(String distance) {
    return '起跳線 → 落點  $distance m';
  }

  @override
  String reviewDiagramOverLine(String distance) {
    return '越線 $distance cm';
  }

  @override
  String reviewBoardLossStatement(String distance) {
    return '正式成績從起跳線量；你的腳尖在線後 $distance cm 起跳，這段不算進成績。';
  }

  @override
  String reviewBoardLossExample(String distance, String loss) {
    return '同樣這一跳，如果腳尖剛好踩在起跳線上，成績約 $distance m（多 $loss cm）。';
  }

  @override
  String reviewLossDistance(String distance) {
    return '損失 $distance cm';
  }

  @override
  String reviewLossActual(String distance) {
    return '實際跳距 $distance m';
  }

  @override
  String reviewLossOfficial(String distance) {
    return '正式成績 $distance m';
  }

  @override
  String reviewNthLastStep(String number) {
    String _temp0 = intl.Intl.selectLogic(number, {
      '2': '倒數第二步',
      '3': '倒數第三步',
      '4': '倒數第四步',
      '5': '倒數第五步',
      '6': '倒數第六步',
      'other': '倒數第 $number 步',
    });
    return '$_temp0';
  }

  @override
  String get reviewBoardEvidenceCaption => '線＝起跳線（踏板靠沙坑那一側的邊）；圓圈＝起跳腳尖（以標準踏板寬 20 cm 換算）';

  @override
  String get navTrialReview => '賽事回顧';

  @override
  String get reviewReload => '重新載入賽事資料';

  @override
  String get reviewSelectTrialPrompt => '請先選擇選手與試跳紀錄';

  @override
  String get reviewTrial => '試跳';

  @override
  String get reviewJumpDistance => '跳遠成績';

  @override
  String get reviewAvgStepLength => '平均步幅';

  @override
  String get reviewAvgCadence => '平均步頻';

  @override
  String get reviewCamerasLabel => '相機';

  @override
  String get reviewFoul => '犯規';

  @override
  String reviewFoulSummary(String distance) {
    return '犯規（越線 $distance cm）';
  }

  @override
  String reviewCameraUnits(int count) {
    return '$count 台';
  }

  @override
  String reviewHistoryCameraCount(int count) {
    return '$count 相機';
  }

  @override
  String get reviewPitCameraOnly => '只看沙坑機畫面';

  @override
  String get reviewShowApproachCamera => '顯示助跑機原始畫面';

  @override
  String get reviewShowPitCamera => '顯示沙坑機畫面';

  @override
  String get reviewApproachCameraOnly => '只看助跑機畫面';

  @override
  String reviewPitFollowLabel(String camera) {
    return 'Cam $camera・沙坑機・同步';
  }

  @override
  String get reviewSequentialHandoff => '連續播放（離板切換鏡頭）';

  @override
  String get reviewLoopInOrder => '依序循環';

  @override
  String get reviewPauseAll => '全部暫停';

  @override
  String get reviewOpenTopdown => '查看動態俯視回放';

  @override
  String get reviewTopdownReplay => '動態俯視回放';

  @override
  String get reviewTopdownFailed => '俯視影片載入失敗';

  @override
  String get reviewRetry => '重試';

  @override
  String get reviewReplay => '重新播放';

  @override
  String get reviewAutoReplay => '1.5 秒後自動重播';

  @override
  String get reviewPause => '暫停';

  @override
  String get reviewPlay => '播放';

  @override
  String get reviewReplayFromStart => '從頭播放';

  @override
  String get reviewCompareOtherTrials => '比較其他試跳';

  @override
  String get reviewNoOtherTrials => '沒有其他可比較的試跳';

  @override
  String get reviewRetryingData => '暫時無法載入賽事資料，系統會自動重試';

  @override
  String get reviewRetryNow => '立即重試';

  @override
  String get reviewCurrentTrial => '目前試跳';

  @override
  String get reviewStepLengthCadence => '步幅 + 步頻';

  @override
  String get reviewNoStepData => '沒有步幅/步頻資料';

  @override
  String get reviewStepLengthCadenceTitle => '步幅 + 步頻（第幾步，越右越接近起跳板）';

  @override
  String get reviewStepLengthAxis => '步幅 (m)';

  @override
  String get reviewCadenceAxis => '步頻 (spm)';

  @override
  String get reviewStepLength => '步幅';

  @override
  String get reviewCadence => '步頻';

  @override
  String get reviewCompareStepLength => '多次試跳步幅比較';

  @override
  String get reviewNoComparableSteps => '沒有有效步幅可供比較';

  @override
  String get reviewCompareStepLengthTitle => '多次試跳步幅比較（第幾步，越右越接近起跳板）';

  @override
  String get reviewSelectCharts => '選擇要顯示的圖表';

  @override
  String get reviewStepLengthCadenceMenu => '①步幅＋步頻';

  @override
  String get reviewStepPathMenu => '②同步腳步俯視路徑';

  @override
  String get reviewKneeMenu => '③最後三步膝角';

  @override
  String get reviewCompareStepsMenu => '④多次試跳步幅比較';

  @override
  String get reviewFootpath => '同步腳步俯視路徑（固定比例，公尺）';

  @override
  String get reviewNoFootpath => '沒有可顯示的資料（需使用 6 點校正）';

  @override
  String get reviewWaitingForVideo => '等待影片同步';

  @override
  String get reviewLeftFoot => '左腳';

  @override
  String get reviewRightFoot => '右腳';

  @override
  String reviewRunwayWidth(String width) {
    return '寬 ${width}m';
  }

  @override
  String get reviewNormalSpeedShort => '正常';

  @override
  String get reviewReplayShort => '重播';

  @override
  String get reviewPreviousFrameShortcut => '上一幀（,）';

  @override
  String get reviewNextFrameShortcut => '下一幀（.）';

  @override
  String get reviewShortcutsTooltip => '快捷鍵（?）';

  @override
  String get reviewPlaybackSpeed => '播放速度';

  @override
  String reviewResetCameraZoom(String number) {
    return '還原縮放 Cam $number';
  }

  @override
  String get reviewShortcutPlaySection => '播放';

  @override
  String get reviewSpaceKey => '空白鍵';

  @override
  String get reviewPlayPauseReplay => '播放 / 暫停（播完時重播）';

  @override
  String get reviewFrameSeekSection => '逐幀與跳轉';

  @override
  String get reviewPreviousNextFrame => '上一幀 / 下一幀';

  @override
  String get reviewSeekHalfSecond => '倒退 / 快轉 0.5 秒';

  @override
  String get reviewSeekPercent => '跳到 0% – 90% 的位置';

  @override
  String get reviewSeekBounds => '跳到開頭 / 結尾';

  @override
  String get reviewSpeedSection => '速度';

  @override
  String get reviewAdjustSpeed => '加速 / 減速';

  @override
  String get reviewOtherShortcuts => '其他';

  @override
  String get reviewShowShortcuts => '顯示這張快捷鍵表';

  @override
  String get reviewVideoShortcuts => '影片快捷鍵';

  @override
  String get reviewFocusShortcutTip => '先點一下頁面內容（影片、按鈕、圖表都可以）再按鍵。中文輸入法開著時字母鍵會被輸入法攔走，請先切到英文輸入。';

  @override
  String get reviewNormalSpeed => '正常速度';

  @override
  String get reviewNextFrameHint => '下一幀 ▶';

  @override
  String get reviewPreviousFrameHint => '◀ 上一幀';

  @override
  String get reviewSeekForwardHint => '快轉 0.5 秒 ▶▶';

  @override
  String get reviewSeekBackwardHint => '◀◀ 倒退 0.5 秒';

  @override
  String get reviewPlayHint => '▶ 播放';

  @override
  String get reviewPauseHint => '❚❚ 暫停';

  @override
  String get reviewStartHint => '開頭';

  @override
  String get reviewEndHint => '結尾';

  @override
  String get reviewTakeoffStep => '起跳步';

  @override
  String get reviewLeftAbbr => '左';

  @override
  String get reviewRightAbbr => '右';

  @override
  String get reviewLeftKnee => '左膝';

  @override
  String get reviewRightKnee => '右膝';

  @override
  String get reviewFeetSwapped => '左右腳在支撐期內被互換過';

  @override
  String get reviewContactUnverified => '著地點驗證未通過';

  @override
  String reviewPossibleSwap(String foot, String angle) {
    return '著地時$foot比另一腳彎 $angle°，可能左右腳錯置';
  }

  @override
  String get reviewTouchdownFlexion => '著地屈曲';

  @override
  String get reviewTouchdownKnee => '著地膝角';

  @override
  String get reviewMaxFlexion => '最大屈曲';

  @override
  String get reviewMinKnee => '最小膝角';

  @override
  String get reviewKneeFlexion => '屈曲量';

  @override
  String get reviewFlexionScale => '屈曲角（0°=伸直）';

  @override
  String get reviewKneeScale => '膝角（180°=伸直）';

  @override
  String get reviewKneeStanceTitle => '③ 最後三步膝角（3D，支撐腳）';

  @override
  String get reviewKneeCurve => '最後三步膝角曲線（點曲線跳到該幀）';

  @override
  String get reviewNoKneeAngles => '沒有膝角資料';

  @override
  String get reviewToeOff => '離板';

  @override
  String get reviewKneeLegend => '色塊＝支撐期（顏色＝支撐腳） ○＝支撐期最小膝角 黑線＝影片目前位置';

  @override
  String get reviewShowAllKneeSteps => '顯示全部三步';

  @override
  String reviewOtherKnee(String angle) {
    return '另一腳著地膝角 $angle';
  }

  @override
  String reviewKneeFlexionValue(String angle) {
    return '屈曲量 $angle';
  }

  @override
  String reviewKneeReadFailed(String error) {
    return '讀取失敗：$error';
  }

  @override
  String get reviewKneeFormatFlexion => '格式：著地 / 最大屈曲（支撐期內）。';

  @override
  String get reviewKneeFormatAngle => '格式：著地 / 最小（支撐期內）。';

  @override
  String get reviewKneeSeekAndZoom => '點目前試跳的格子＝放大下方曲線並跳到該步著地。';

  @override
  String get reviewKneeStanceNote => '⚠ = 可能左右腳錯置或互換。支撐期：起跳步到離板；其他步取步週期前 50%。';
}
