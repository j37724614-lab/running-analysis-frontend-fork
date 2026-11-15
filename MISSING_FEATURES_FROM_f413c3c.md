# 目前 Repo 相對 `f413c3c` 缺少的功能

產生日期：2026-10-03（Asia/Taipei）

## 比較目標

- 目前 repo／`main`：`d760f61214475f37ce60f2d3432c3d517a2aa254`
- 功能模板：`f413c3c5dac973ed9859eeebdc5781a1fb1f2fee`
- 模板來源：[hsuanya/running-analysis-frontend](https://github.com/hsuanya/running-analysis-frontend.git)
- 共同祖先：`6cfc5c2fc4adb0b03553898162222bccf465f6c2`

本報告只回答一個方向：**目前 repo 還缺少哪些 `f413c3c` 的新功能**。目前 repo 自己已有的 Trial Review、長跳模式、跑道寬度及 API retry 不算缺口，但整合模板功能時必須保留。

## 結論

目前 repo 尚未包含 `f413c3c` 分支上的 4 個 commits：

```text
119d25a  同步錄影上傳、全螢幕 UX、anchor label 修正
063c018  Playback／Upload／Record 互動式導覽
0843776  房間 QR／連結分享與 deep-link 自動加入
f413c3c  跨裝置 tour 同步、協作補傳、帳號切換狀態重置
```

這 4 個 commits 相對共同祖先共修改 77 個檔案，約 `+11,259 / -3,335` 行。功能缺口可整理成：

- 6 組完全缺少的功能。
- 5 組已有基礎、但尚未完成的功能。
- 7 組整合時容易破壞目前功能的衝突點。

## 完全缺少的功能

### 1. Playback／Upload／Record 互動式導覽

狀態：**完全缺少**

目前 repo 沒有 `lib/feature/guide/` 模組，也沒有導覽所需的 target keys、overlay、placeholder 與角色選擇流程。

缺少的行為：

- Playback 頁逐步介紹 runner、history、video、資訊、圖表與操作按鈕。
- Upload 頁分成一次上傳／分批上傳的導覽分支。
- Record 頁分成 Master、Slave 或兩者皆看的導覽分支。
- 全螢幕 camera、anchor calibration、房間控制與錄影按鈕提示。
- Desktop／Mobile 不同的導覽步驟及提示文字。
- Help 按鈕重新啟動目前頁面的導覽。
- 最後一步正確顯示 Finish Tour。
- 教學 placeholder 中不可操作的 UI 禁用。

需要補入的主要檔案：

```text
assets/mock_runner_frame.jpg
lib/feature/guide/guide_steps_factory.dart
lib/feature/guide/guide_tour_model.dart
lib/feature/guide/guide_tour_overlay.dart
lib/feature/guide/guide_tour_service.dart
lib/feature/guide/record_tour_inquiry_dialog.dart
lib/feature/record/widget/record_tour_placeholder_view.dart
lib/feature/upload/widget/anchor_point_tour_placeholder_dialog.dart
```

還需要修改 `HomePage`、Playback、Upload、Record、placeholder、shimmer 及 localization 檔案，將 tour keys 接到真實 UI。

### 2. 跨裝置導覽完成狀態同步

狀態：**完全缺少**

目前 `AuthNotifier` 沒有處理後端回傳的 `seen_tours`，也沒有 `GuideTourService`。

缺少的行為：

- App 啟動驗證 token 後同步已看過的 tours。
- 登入後重新同步 tours。
- 完成或跳過 tour 時回報後端。
- 跳過 Record role inquiry 時也標記 Record tour 已看過。
- 登出、token 失效或驗證失敗時清除本機 tour 狀態。

主要影響檔案：

```text
lib/feature/auth/auth_provider.dart
lib/feature/guide/guide_tour_service.dart
lib/feature/guide/guide_tour_overlay.dart
lib/feature/guide/record_tour_inquiry_dialog.dart
lib/utils/api.dart
```

### 3. 錄影房間 QR Code／連結分享

狀態：**完全缺少**

目前沒有 `RecordRoomShareDialog`，也沒有 `qr_flutter` dependency。

缺少的行為：

- Master 產生房間加入網址。
- 顯示 QR code。
- 複製邀請連結。
- 連結帶入 `roomId` 與 `cameraIndex`。
- tour 中介紹房間分享功能。

需要補入：

```text
lib/feature/record/widget/record_room_share_dialog.dart
pubspec.yaml: qr_flutter: ^4.1.0
```

### 4. Android／iOS Deep Link 設定

狀態：**完全缺少原生設定**

Android 尚未設定：

- `https://catslab.ee.ncku.edu.tw/running_analysis/...` App Links。
- `runninganalysis://` custom scheme。
- `flutter_deeplinking_enabled`。

iOS 尚未設定：

- `FlutterDeepLinkingEnabled`。
- `CFBundleURLTypes`。
- `runninganalysis` URL scheme。

主要影響檔案：

```text
android/app/src/main/AndroidManifest.xml
ios/Runner/Info.plist
```

### 5. 外部協作補傳 session

狀態：**完全缺少**

目前 repo 不能透過分享網址或 session code，讓另一名使用者進入指定的未完成 upload session 補傳攝影機影片。

缺少的行為：

- `/upload?runSessionId=...` 直接載入指定 session。
- 依 ID 取得尚未分析的 session。
- 產生及複製補傳分享網址。
- 輸入分享 code／網址搜尋 session。
- 顯示 external session card。
- 外部使用者完成補傳後清除 external state。
- 避免自己的 session 同時顯示成一般卡片及 external card。

缺少的 interface／state：

```text
BackendInterface.getUnanalyzedRunSessionById(...)
API.getUnanalyzedRunSessionById(...)
uploadExternalSessionInfoProvider
UploadPage.runSessionId
```

主要影響檔案：

```text
lib/backend/backend_interface.dart
lib/backend/fake_backend_repo.dart
lib/backend/rest_backend_repo.dart
lib/entities/unanalyzed_run_session_info.dart
lib/feature/upload/upload_page.dart
lib/feature/upload/upload_provider.dart
lib/feature/upload/widget/unanalyzed_history_view.dart
lib/feature/upload/widget/upload_seperately_view.dart
lib/utils/api.dart
lib/utils/router.dart
```

### 6. 登入帳號切換時的頁面狀態重置

狀態：**完全缺少模板修正**

目前 `RouterNotifier` 只通知 router 更新，沒有清除上一帳號的選擇狀態；runner provider 也沒有依賴 auth identity。

缺少的行為：

- 登入、登出或 username 改變時，清除 Upload selected runner/session。
- 清除 Playback selected runner/session。
- 清除 external upload session。
- 重新取得 runner list，避免沿用上一帳號的 cache。

這是資料隔離問題，不只是 UI 改善。整合到目前 repo 時，還應額外清除：

```text
trialReviewSelectedRunnerIdProvider
trialReviewSelectedRunSessionIdProvider
trialReviewComparisonIdsProvider
```

否則下一個帳號仍可能繼承上一帳號選過的 Trial Review 資料。

## 部分具備但尚未完成的功能

### 1. Web clean URL 已存在，但 deep-link route 尚未接線

狀態：**部分具備**

目前 `main.dart` 已經呼叫：

```dart
usePathUrlStrategy();
```

因此這部分不用重複加入。但目前 `router.dart` 尚未：

- 解析頂層 `roomId`／`cameraIndex`。
- 解析 `runSessionId`。
- 未登入時保存 redirect，登入後返回原邀請網址。
- 將參數傳給 `RecordPage`／`UploadPage`。

### 2. RecordController 可以 join room，但不能由連結自動加入

狀態：**部分具備**

目前已有 `joinRoom(roomId, cameraIndex)` 的基礎能力，但：

- `RecordPage` 沒有 `initialRoomId`／`initialCameraIndex`。
- Router 不會從網址建立帶初始參數的 `RecordPage`。
- Android／iOS 不會把外部連結交給 Flutter App。

### 3. 同步錄影已有自動 upload，但不是模板的平行上傳流程

狀態：**部分具備**

目前非 Leader 裝置可能在取得 `sharedRunSessionId` 前停止 upload；`f413c3c` 的流程則允許停止同步錄影後，各裝置平行上傳。

仍缺少：

- 非 Leader 不等待第一台建立 session 才開始上傳的流程。
- WebSocket `_send` 等待連線 ready。
- `uploadComplete` message 帶 `runnerId` 與 `isAllUploaded`。
- 所有裝置完成後才回到 ready。

### 4. Upload status 有 `isAllUploaded`，但 Record state 沒有

狀態：**部分具備**

目前 `UploadSeperatelyStatus` 已有 `isAllUploaded`，但 `RecordState` 沒有保存此欄位。Record 頁可能在只有第一個 `sharedRunSessionId` 時就顯示完成。

仍缺少：

- `RecordState.isAllUploaded`。
- RecordController 根據全部 upload 完成狀態切換 `ready`。
- 只有全部 camera 完成後才顯示 success toast。
- Master upload loading state 與操作按鈕鎖定。

### 5. Anchor calibration 已是六點，但 label 尚未採用模板名稱

狀態：**部分具備，而且目前版本另有跑道寬度功能**

目前英文名稱為：

```text
Pt 1 (L-Start)
Pt 2 (R-Start)
Pt 3 (R-End)
Pt 4 (L-End)
Pt 5 (C-Start)
Pt 6 (C-End)
```

模板名稱為：

```text
Point 1 (Top-Left)
Point 2 (Top-Right)
Point 3 (Bottom-Right)
Point 4 (Bottom-Left)
Point 5 (Top-Middle)
Point 6 (Bottom-Middle)
```

整合 label 與 tour 說明時，必須保留目前 repo 的 `runwayWidthM`、六點座標計算及長跳 calibration 行為。

## 其他缺少的 UX 修正

- `roomStatus` 不應覆蓋 active `recording`／`uploading` state。
- 房間斷線或離開後，自動關閉全螢幕 camera dialog。
- Fullscreen uploading overlay 使用零圓角。
- Master uploading 時顯示 loading 並禁止重複操作。
- Upload 頁 Add Runner 輸入框寬度由固定 `100` 改為約 `260–360`，避免 placeholder 被截斷。
- Tour placeholder card 外觀及不可操作狀態改善。
- 中英文 tour、分享、協作補傳相關字串。

## 不能直接用模板檔案覆蓋的位置

以下位置同時承載目前 repo 的新功能與模板功能，必須合併行為，不能直接選擇 `f413c3c` 版本：

| 檔案／模組 | 必須保留目前 repo | 必須加入模板功能 |
|---|---|---|
| `backend_interface.dart`、repos | Trial Review endpoints、`isLongJump` | `getUnanalyzedRunSessionById`、協作 session |
| `record_controller.dart`、`record_state.dart` | `isLongJump` 傳遞 | 平行 upload、`isAllUploaded`、WebSocket readiness |
| `record_page.dart` | 長跳模式 UI | initial room params、share、tour、upload guards |
| `record_camera_view.dart` | 長跳 upload payload、跑道寬度 | tour keys、完成狀態、斷線退出 fullscreen |
| `home_page.dart` | 第四個 Trial Review tab | Help/tour 啟動與 guide keys |
| `router.dart` | `/trial_review` route | room/upload deep links、redirect、auth reset |
| `api.dart` | `API_BASE_URL` dart-define、Trial Review endpoints | tour 與 external-session endpoints |
| Upload views/providers | `isLongJump`、API retry | collaborative session 與 tour |
| `anchor_point_dialog.dart` | `runwayWidthM` 與六點幾何 | tour placeholder、方向 labels |
| localization | Trial Review／長跳字串 | tour／share／collaboration 字串 |
| `pubspec.*` | 目前 dependency versions | `qr_flutter` 與 mock asset |

## 建議補功能優先順序

### P0：先補 correctness／資料隔離

1. 同步錄影 `isAllUploaded` 狀態與平行 upload 修正。
2. `roomStatus` state guard、WebSocket ready guard。
3. 登入／登出時清除 Playback、Upload、Trial Review cache。

### P1：補完整分享流程

4. `getUnanalyzedRunSessionById` 與 external session state。
5. Upload collaboration UI、分享 URL／code。
6. Router query parsing、登入 redirect。
7. Record room share dialog、QR code。
8. Android／iOS deep-link 設定。

### P2：補導覽

9. Guide tour model、overlay、service。
10. Playback／Upload／Record tour steps 與 placeholder。
11. `seen_tours` 後端同步。
12. 將 Help/tour 行為擴充成四個 tabs，包含 Trial Review 的合理處理方式。

### P3：補 UX 與文字

13. Anchor directional labels。
14. Upload Add Runner 欄位寬度。
15. Fullscreen disconnect／loading overlay UX。
16. 合併 ARB 字串後重新產生 localization files。

## Standards

`README.md` 沒有定義 coding standards，因此沒有硬性規範違反。整合時的主要風險如下：

1. Backend/upload interface 必須取兩邊功能的聯集；只選一邊會遺失 `isLongJump`、Trial Review 或 external session。
2. Record state machine 必須同時保留模板的 `isAllUploaded`／WebSocket readiness，以及目前 repo 的長跳狀態傳遞。
3. 模板 `HomePage`／router 只考慮三個 tabs；直接覆蓋會移除 Trial Review 或造成 Help/tour tab index 錯位。
4. 帳號切換 reset 必須擴充到 Trial Review providers，否則可能顯示上一帳號的選擇與資料。
5. 不可用模板 `api.dart` 覆蓋目前檔案，否則會失去可設定的 `API_BASE_URL` 與 Trial Review endpoints。
6. 應合併 `app_en.arb`、`app_zh.arb` 後重新生成 localization；不要人工選擇 generated localization conflicts。
7. Record／Upload pages 同時混合 tour、collaboration、upload state 與 long-jump UI，應依 commit／功能逐段移植並建立流程測試。

## Spec

依 `119d25a`、`063c018`、`0843776`、`f413c3c` 的 commit message 與實際 diff 核對：

- 完全缺少：互動式導覽、跨裝置 tour sync、房間分享、原生 deep link、協作補傳、帳號切換狀態重置。
- 部分具備：Path URL、join-room 基礎、同步錄影 upload、`UploadSeperatelyStatus.isAllUploaded`、六點 anchor calibration。
- 整合衝突：Trial Review、長跳模式、跑道寬度、API base URL 設定與 API retry 都是目前 repo 獨有能力，模板沒有，移植時不得刪除。

## Review summary

- Standards：7 項整合風險；最嚴重的是直接選擇單邊 Backend／Record 實作造成資料或 upload 流程遺失。
- Spec：11 組功能缺口；最主要的是完整 tour、room-share/deep-link、協作補傳及同步錄影完成狀態。
