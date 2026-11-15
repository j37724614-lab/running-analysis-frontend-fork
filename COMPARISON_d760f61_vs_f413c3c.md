# `d760f61` 與 `f413c3c` 版本差異報告

產生日期：2026-10-03（Asia/Taipei）

## 比較範圍

- 本機／個人版本：`d760f61214475f37ce60f2d3432c3d517a2aa254`
- 上游版本：`f413c3c5dac973ed9859eeebdc5781a1fb1f2fee`
- 上游 repository：[hsuanya/running-analysis-frontend](https://github.com/hsuanya/running-analysis-frontend.git)
- 共同祖先：`6cfc5c2fc4adb0b03553898162222bccf465f6c2`

本報告比較的是兩個固定 commit，不包含工作目錄中的未追蹤檔案 `tatus`，也不包含本報告檔案本身。

## 結論摘要

這兩個版本不是「同一條分支的新舊版本」，而是從 `6cfc5c2` 分岔後，各自發展不同功能：

```text
6cfc5c2
├─ 9be6921 ─ 42c1477 ─ d760f61   個人版本
└─ 119d25a ─ 063c018 ─ 0843776 ─ f413c3c   上游版本
```

- `d760f61` 主軸：跳遠賽事回顧、跑道寬度校正、跳遠上傳模式、API retry、錯誤處理。
- `f413c3c` 主軸：互動式導覽、跨裝置導覽同步、錄影房間分享、deep link、協作上傳及同步錄影改善。
- 直接比較兩個 commit：101 個檔案不同，`7,365` 行新增、`11,293` 行刪除。
- 唯讀合併模擬顯示 16 個檔案會發生內容衝突，不能安全地用其中一版直接覆蓋另一版。

## 數量比較

| 項目 | `d760f61` 分支 | `f413c3c` 分支 |
|---|---:|---:|
| 相對共同祖先的獨有 commits | 3 | 4 |
| 相對共同祖先變更檔案 | 48 | 77 |
| 新增行 | 4,239 | 11,259 |
| 刪除行 | 243 | 3,335 |
| 僅此分支有變更的檔案 | 24 | 53 |
| 兩邊都改到的檔案 | 24 | 24 |

兩個 commit 的直接 tree diff 包含：

- `23` 個檔案只存在／新增於 `d760f61`。
- `9` 個檔案存在於 `f413c3c`、但不存在於 `d760f61`。
- `69` 個共同存在的檔案內容不同。

> 上述「刪除」表示由 `f413c3c` 朝 `d760f61` 比較時檔案不存在；多數原因是分支尚未合併，而不是 `d760f61` 曾經主動刪除上游功能。

## Commit 差異

### `d760f61` 獨有 commits

1. `9be6921` — 新增跳遠「賽事回顧」頁面。
2. `42c1477` — anchor calibration 新增跑道寬度。
3. `d760f61` — 改善跳遠賽事回顧與 upload flow。

### `f413c3c` 獨有 commits

1. `119d25a` — 改善同步錄影上傳、全螢幕 UX 與 anchor labels。
2. `063c018` — 新增 Playback、Upload、Record 互動式導覽。
3. `0843776` — 新增 QR／連結分享房間與 deep-link 自動加入。
4. `f413c3c` — 跨裝置導覽狀態同步、協作上傳 UI 與登入切換資料重置。

## `d760f61` 有、`f413c3c` 沒有的功能

### 1. 跳遠賽事回顧

- 新增 `/trial_review` route 與首頁入口。
- 支援 1–3 台攝影機同步播放。
- 顯示步長、步頻、足跡俯視路徑與播放游標。
- 支援多場 trial 步長比較及圖表顯示切換。
- 新增 trial history，讓使用者切換歷史賽事。
- 新增 top-down review 影片與攝影機索引 API。
- 新增載入錯誤 UI 與手動 retry。

主要檔案：

- `lib/feature/trial_review/trial_review_page.dart`
- `lib/feature/trial_review/trial_review_provider.dart`
- `lib/feature/trial_review/widget/` 下的 17 個元件
- `lib/entities/step_data.dart`
- `lib/entities/toe_path_data.dart`

### 2. 跑道寬度及六點 anchor calibration

- Anchor 結果加入跑道寬度。
- 俯視圖依各攝影機實際校正寬度繪製跑道。
- 足跡依目前攝影機與播放時間逐步顯示。
- 新增 anchor serialization 測試。

### 3. 跳遠 upload／record 模式

- Upload 與 Record state 新增 `isLongJump`。
- `uploadAllInfo`、`uploadSeperatelyNew` 等 API payload 傳送 `isLongJump`。
- UI 新增「跳遠模式」開關及中英文說明。

### 4. API retry

- 新增 `lib/utils/api_retry.dart`。
- runner、history、video info、trial review 等 Riverpod providers 套用 retry。
- 延遲依序為 1、2、4、8、15 秒，之後每 30 秒持續重試。
- 401、403 與資料型別錯誤不重試。

### 5. 開發與部署設定

- `API.baseUrl` 可使用 `--dart-define=API_BASE_URL=...` 覆寫。
- `web/index.html` 使用 `$FLUTTER_BASE_HREF`，而非固定 `/running_analysis/`。

## `f413c3c` 有、`d760f61` 沒有的功能

### 1. 互動式 onboarding tour

- Playback、Upload、Record 分步導覽。
- Master／Slave 不同錄影導覽分支。
- 全螢幕 camera 與 anchor calibration placeholder 教學。
- 使用者已看過的 tour 可與後端及不同裝置同步。
- 登出或驗證失敗時重置本機 tour 狀態。

`d760f61` 不包含以下上游檔案：

- `lib/feature/guide/guide_steps_factory.dart`
- `lib/feature/guide/guide_tour_model.dart`
- `lib/feature/guide/guide_tour_overlay.dart`
- `lib/feature/guide/guide_tour_service.dart`
- `lib/feature/guide/record_tour_inquiry_dialog.dart`
- `lib/feature/record/widget/record_tour_placeholder_view.dart`
- `lib/feature/upload/widget/anchor_point_tour_placeholder_dialog.dart`

### 2. 錄影房間分享及 deep link

- 產生房間 QR code 與邀請連結。
- 支援 `roomId`、`cameraIndex` query parameters 自動加入房間。
- Android App Links、自訂 `runninganalysis://` scheme。
- iOS URL scheme 與 Flutter deep-link 設定。
- Web 使用 `PathUrlStrategy` 產生無 `/#/` 的網址。
- 新增 `record_room_share_dialog.dart` 與 `qr_flutter` dependency。

### 3. 外部協作 upload session

- 可由 `runSessionId` deep link 開啟外部協作 upload session。
- 避免自己的連結重複產生 external session card。
- 提供依 ID 取得尚未分析 session 的 API。

### 4. 登入／登出資料隔離

- auth 使用者變更時，清除 Upload 與 Playback 已選 runner/session。
- runner provider 依賴 auth state，登入切換時重新取得資料。
- 避免新帳號短暫看到上一帳號的 cache。

### 5. 同步錄影改善

- 停止錄影後，多裝置影片平行上傳。
- 避免 room status 覆蓋 recording／uploading 狀態。
- 全部攝影機完成後才顯示 upload success。
- Master 上傳期間加入 loading 與按鈕保護。
- 房間斷線後自動離開全螢幕 camera dialog。

## 重要實作差異

| 區域 | `d760f61` | `f413c3c` | 整合注意事項 |
|---|---|---|---|
| Router | 新增 `/trial_review` | 處理 room/upload deep links 與 login redirect | 必須保留兩套路由行為 |
| Home navigation | 新增第 4 個 Trial Review tab | 加入 tour keys、Help/tour 行為 | 同一檔案有 merge conflict |
| Authentication | 沒有 tour sync | 同步 seen tours、登出重置 tour | 不可用 d760 auth 直接覆蓋 |
| Provider cache | 全域 API retry | auth 變更時重置 runner/session | 兩項都應保留 |
| Upload model | 新增 `isLongJump` | 新增 collaborative/external session | Backend interface 與 UI 都需手動整合 |
| Record flow | 新增跳遠模式 | room share、tour、同步 upload 改善 | record controller/page 衝突高 |
| Anchor calibration | 六點校正及跑道寬度 | tour placeholder 與方向 label 改善 | 幾何邏輯與教學 UI 都需保留 |
| Video URL | Trial review camera/top-down APIs | 原有 playback 與 room flow | 所有 media URL 都需一致處理 auth |
| Web routing | `$FLUTTER_BASE_HREF` | 固定 `/running_analysis/` 並啟用 Path URL | 需依實際部署路徑決定 |
| Localization | 跳遠與 trial review 字串 | tour、分享與協作字串 | 應合併 ARB 後重新產生，不應手改 generated files |

## `d760f61` 分支獨有變更檔案

以下 24 個檔案只在共同祖先到 `d760f61` 的變更集中出現：

```text
lib/entities/step_data.dart
lib/entities/toe_path_data.dart
lib/feature/trial_review/trial_review_page.dart
lib/feature/trial_review/trial_review_provider.dart
lib/feature/trial_review/widget/chart_card.dart
lib/feature/trial_review/widget/chart_visibility_menu_button.dart
lib/feature/trial_review/widget/current_trial_summary_header.dart
lib/feature/trial_review/widget/metrics_panel.dart
lib/feature/trial_review/widget/multi_trial_step_length_chart.dart
lib/feature/trial_review/widget/playback_cursor.dart
lib/feature/trial_review/widget/single_camera_panel.dart
lib/feature/trial_review/widget/step_lateral_path_chart.dart
lib/feature/trial_review/widget/step_length_frequency_chart.dart
lib/feature/trial_review/widget/topdown_review_panel.dart
lib/feature/trial_review/widget/trial_history_view.dart
lib/feature/trial_review/widget/trial_review_error_view.dart
lib/feature/trial_review/widget/trial_selector_view.dart
lib/feature/trial_review/widget/trial_video_controller.dart
lib/feature/trial_review/widget/triple_video_panel.dart
lib/utils/api_retry.dart
test/anchor_result_test.dart
test/trial_review_charts_test.dart
test/trial_review_retry_test.dart
web/index.html
```

## 合併衝突預估

使用 `git merge-tree` 進行唯讀模擬，以下 16 個檔案會產生內容衝突：

```text
lib/backend/backend_provider.dart
lib/feature/home_page.dart
lib/feature/playback/widget/video_player_controller.dart
lib/feature/record/record_controller.dart
lib/feature/record/record_page.dart
lib/feature/record/widget/record_camera_view.dart
lib/feature/upload/widget/anchor_point_dialog.dart
lib/feature/upload/widget/upload_all_view.dart
lib/feature/upload/widget/upload_seperately_view.dart
lib/l10n/app_en.arb
lib/l10n/app_zh.arb
lib/l10n/generated/app_localizations.dart
lib/l10n/generated/app_localizations_en.dart
lib/l10n/generated/app_localizations_zh.dart
lib/utils/api.dart
lib/utils/router.dart
```

另外有 8 個兩邊都修改、但 Git 可自動合併的檔案：

```text
lib/backend/backend_interface.dart
lib/backend/fake_backend_repo.dart
lib/backend/rest_backend_repo.dart
lib/feature/record/record_state.dart
lib/feature/upload/upload_controller.dart
lib/feature/upload/widget/date_time_selection_widget.dart
lib/feature/upload/widget/upload_form_provider.dart
pubspec.lock
```

自動合併不代表語意正確；尤其 Backend method signatures、upload payload 和 dependency lockfile 仍需人工驗證。

## Standards

Repository 的 `README.md` 只有通用 Flutter 說明，沒有 coding standards，因此沒有可判定的硬性規範違反。以下為判斷性 code-smell 或 correctness findings：

1. **Top-down video 缺少 auth token**：`topdown_review_panel.dart` 將 URL 直接交給 `VideoPlayerController.networkUrl`；`trial_video_controller.dart` 則有附加 token。受保護的 top-down 影片可能回傳 401。
2. **Duplicated Code**：`TrialHistoryView` 約 300 行內容直接仿照 Playback 的 history view，主要差異只有 selected provider 與 callback，適合抽出共用 history list/card。
3. **Primitive Obsession／retry correctness**：`apiRetry` 透過錯誤字串判斷 401/403，並永久重試其他錯誤，包括永久性 404。應使用 typed `DioException`、有限重試及 endpoint-specific policy。
4. **Data Clumps／Primitive Obsession**：upload methods 使用長 positional parameter group，再加入 `bool isLongJump`。建議改為 upload request object 與 activity enum。
5. **Primitive Obsession**：`StepSample.foot`、`eventType` 是 nullable strings，消費端使用 `'left'`、`'final_landing'` 等 magic values，建議改為 enum/value type。
6. **Direct-tree regression**：若直接以 `d760f61` 覆蓋 `f413c3c`，Android/iOS deep-link registration、room sharing、guide/tour 都會消失。這是分支未整合造成的功能回退。

最需要先修正的單一 correctness 問題是 top-down video 的 authenticated media URL；最大整合風險則是直接覆蓋導致上游 tour／room-share／deep-link 功能消失。

## Spec

Repository 中沒有 issue、PRD、`docs/` 或 `specs/` 規格可供逐條驗證，因此無法正式判定需求完成度、缺漏或 scope creep。

本報告的功能判讀依據為：

- 兩邊各自的 commit messages。
- 從共同祖先到各 commit 的實際 diff。
- 兩個 commit 的直接 tree diff。

## 測試與靜態分析

- `d760f61` 的 anchor、trial-review chart、retry 相關測試：9/9 通過。
- 完整 `flutter test` 另有 1 個既有 `widget_test.dart` 失敗：預設 counter smoke test 直接建立 `MyApp`，缺少 `ProviderScope`，且測試內容已不符合目前 App。
- `flutter analyze` 沒有 error，但有 41 個 info-level lints；其中包含 async gap 後使用 `BuildContext`。
- 本次只產生報告，沒有執行 merge，也沒有修改應用程式原始碼。

## 建議整合順序

1. 從新 integration branch 開始，不要直接 force push 或整版覆蓋。
2. 先合併 backend interface、API endpoints 和 upload request data model。
3. 合併 router：同時保留 `/trial_review` 與 room/upload deep-link redirect。
4. 合併 auth/provider：同時保留 tour sync、帳號切換 cache reset 與 API retry。
5. 合併 Record、Upload 與 anchor UI，保留 `isLongJump`、room share、tour 與同步 upload。
6. 只合併 `app_en.arb`、`app_zh.arb` 的來源字串，再重新執行 Flutter localization generation。
7. 修正 authenticated top-down video URL 及 retry policy。
8. 執行 `flutter analyze`、完整 `flutter test`，並人工測試 deep link、room share、一般跑步與跳遠流程。

## 可重現的比較指令

```bash
git merge-base d760f61 f413c3c5dac973ed9859eeebdc5781a1fb1f2fee

git log --oneline f413c3c5dac973ed9859eeebdc5781a1fb1f2fee..d760f61
git log --oneline d760f61..f413c3c5dac973ed9859eeebdc5781a1fb1f2fee

git diff --stat 6cfc5c2..d760f61
git diff --stat 6cfc5c2..f413c3c5dac973ed9859eeebdc5781a1fb1f2fee
git diff --stat f413c3c5dac973ed9859eeebdc5781a1fb1f2fee d760f61

git merge-tree --write-tree --messages \
  d760f61 \
  f413c3c5dac973ed9859eeebdc5781a1fb1f2fee
```

## Review summary

- Standards：6 項判斷性／correctness findings；最嚴重的是 top-down video 缺少 auth token。
- Spec：0 項可正式核對的 finding，因 repository 沒有可用規格文件。
