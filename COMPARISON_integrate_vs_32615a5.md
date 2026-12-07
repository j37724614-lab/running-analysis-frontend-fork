# 目前分支 vs 上游 `32615a5`：逐項對齊評估

產生日期：2026-12-07（Asia/Taipei）

## 比較目標

- 目前分支：`integrate/f413c3c`，HEAD `c627029`（另有未 commit 的改動，見最後一節）
- 上游：`32615a58cbfefc7c8bf25b10c0d9bba38e5c88b3`（[hsuanya/running-analysis-frontend](https://github.com/hsuanya/running-analysis-frontend.git) main，2026-11-17）
- 共同祖先：`f413c3c`
- 分岔後：目前分支 28 個 commit，上游 17 個 commit
- 若整包合併，`git merge-tree` 顯示 **22 個檔案衝突**

## 怎麼用這份文件

每一項上游功能都附上：做了什麼、對應的 commit、會碰到的衝突檔案、需不需要後端配合，以及和目前跳遠功能有沒有重疊。看完後在「決定」欄勾選。

「衝突檔案」是指整包合併時會衝突、且這個 commit 有改到的檔案。如果只 cherry-pick 單一 commit，實際衝突可能會比較少。

「後端」是指 `running-analysis-backend/running-analysis-backend` 目前的程式碼，`b56feb3`。

幾乎每一項都會改到 `lib/l10n/app_en.arb` 和 `app_zh.arb`。這兩個檔案的衝突只是兩邊都新增翻譯字串，各項不再重複列出。

---

## 總覽

| # | 上游功能 | 規模 | 需要後端 | 和目前功能重疊 | 決定 |
|---|---|---|---|---|---|
| U1 | 一般回放頁逐幀控制、跑者聚焦影片 | 中 | 聚焦影片要 | **逐幀在賽事回顧頁已有**，缺的是一般回放頁和自動聚焦 | ☐ |
| U2 | 慢速網路模式、背景上傳佇列、本機備份 | **大** | 要 | 本機分析同步工作、錄影流程 | ☐ |
| U3 | 電子水平儀 | 小 | 不用 | 無 | ☐ |
| U4 | 相機規格同步、外接相機控制、60fps 顯示 | 大 | 要 | 錄影畫面 | ☐ |
| U5 | 房主踢人 | 小 | 要 | 無 | ☐ |
| U6 | 搜尋並快速加入自己的房間 | 中 | 待確認 | 無 | ☐ |
| U7 | 刪除失敗場次、裝置辨識、就緒同步 | 中 | 部分要 | 無 | ☐ |
| U8 | 跑道寬 `trackWidth` | 小 | 要 | **重疊**：標定的 `runwayWidthM` | ☐ |
| U9 | 跑步方向 `runningDirection` | 中 | 要 | 上傳表單 | ☐ |
| U10 | 錄影頁主控簡化、預覽 UI 對齊 | 小 | 不用 | 錄影畫面 | ☐ |
| U11 | 房間生命週期、登入錯誤提示、上傳 UX | 中 | 不用 | 上傳流程、`web/index.html` | ☐ |
| U12 | 相機位置檢查、就緒檢查、標定 UI 響應式 | 中 | 不用 | **6 點標定對話框** | ☐ |
| U13 | 版面溢出、生命週期當機修正 | 中 | 不用 | 上傳流程 | ☐ |
| U14 | 導覽在沒有紀錄時顯示佔位卡片 | 小 | 不用 | 無 | ☐ |
| U15 | 手機可收起鍵盤 | 小 | 不用 | 無 | ☐ |
| U16 | 版本號 1.0.1+2、iOS／macOS 權限 | 小 | 不用 | iOS 設定 | ☐ |

---

## U1. 回放逐幀控制、跑者聚焦影片

- **commit**：`32615a5`
- **內容**：
  - 一般回放頁可以逐幀前後移動：左右方向鍵、Shift+方向鍵、空白鍵、F 鍵，也有畫面按鈕和長按快轉。
  - 時間顯示到 0.01 秒。
  - 同時預載「完整畫面」和「穩定後的跑者聚焦畫面」兩支影片，可以即時切換，並提供置中放大的預設值。
- **改到的檔案**：`video_player_controller.dart`（衝突）、`video_player_view.dart`、`video_slider_item.dart`、`utils/api.dart`（衝突）
- **後端**：聚焦模式會呼叫 `GET /run_session/{id}/focus_video` 和 `/focus_track`，後端目前**沒有**這兩個 API。逐幀控制本身不需要後端。
- **重疊**：**逐幀控制在你的「賽事回顧」頁已經有了，上游是加在一般「回放」頁。**

  | | 你的賽事回顧頁 | 上游的一般回放頁 |
  |---|---|---|
  | 逐幀 | ← / → | ← / →、Shift+← / →、畫面按鈕、長按快轉 |
  | 跳轉 | J / L 跳 0.5 秒、0–9 跳到百分比位置、Home / End | 無 |
  | 速度 | ↑ / ↓ | 無 |
  | 時間顯示 | 到 0.01 秒 | 到 0.01 秒 |
  | 快捷鍵說明 | 按 ? 顯示 | 無 |
  | 放大 | 滾輪或雙指手動放大 1–4 倍 | 「跑者聚焦」模式：後端產生的穩定裁切影片，鏡頭自動跟著跑者，另有置中放大的預設值 |

  所以你真正缺的只有兩個：**一般回放頁的逐幀控制**，以及**自動跟著跑者的聚焦影片**。
- **評估提示**：
  - 跳遠的使用者主要看賽事回顧頁的話，逐幀控制可以不用對齊。
  - 想讓一般回放頁也能逐幀，建議沿用你自己的 `video_shortcuts.dart` 按鍵配置，不要讓兩頁的按鍵不一樣。
  - 跑者聚焦要後端產生裁切影片，工作量主要在後端。

決定：☐ 一般回放頁也加逐幀（沿用自己的按鍵）　☐ 加跑者聚焦（含後端）　☐ 不對齊　☐ 之後再說
備註：

---

## U2. 慢速網路模式、背景上傳佇列、本機備份

- **commit**：`5bd2e3b`（+1980 / −83，這次最大的一項）
- **內容**：
  - 房主可以開「慢速網路模式」和「暫停自動上傳」，透過 WebSocket 同步給所有成員。
  - 按下停止錄影後馬上解鎖相機，可以連續錄下一位選手，不用等上傳。
  - 錄影的中繼資料（場次、選手、相機編號、標定點、跑道設定）會快照進背景上傳佇列。
  - 佇列和影片在重新整理或重開 App 後都還在：網頁版存在 IndexedDB，iOS 存在 Documents。
  - 可以下載本機備份影片，iOS 也開放「檔案」App 存取。
  - 成員列表和全螢幕相機畫面會即時顯示每台裝置待上傳的數量。
- **改到的檔案**：`record_controller.dart`、`record_page.dart`、`record_state.dart`、`record_camera_view.dart`、`backend_*`、`ios/Runner/Info.plist`（以上都衝突），另有新增的 `record/camera/queue_storage_helper*`、`video_saver_helper*`
- **後端**：要。WebSocket 會送 `setSlowNetworkMode`、`updateQueueStatus`、`triggerQueueUpload`，後端的 `routes/record.py` 目前都不處理，也不會轉發給其他成員。
- **重疊**：目前分支的錄影流程已經加了「錄完做本機分析」（`recorded_local_analysis_request.dart`）和持久化同步工作（`local_sync_job_store.dart`）。兩邊都在改錄影結束後的流程，是**最難合的一項**。
- **評估提示**：比賽現場網路不穩的話很有價值，但要一起改後端，而且得把兩套「錄完之後」的流程整合成一套。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U3. 電子水平儀

- **commit**：`efa0872`
- **內容**：在相機預覽上疊一個水平儀，用來把手機或平板擺正。網頁版和原生 App 都支援。
- **改到的檔案**：新增 `lib/feature/record/level/` 共 7 個檔案。衝突的是 `record_camera_view.dart`、`pubspec.yaml`、`pubspec.lock`（新增套件 `sensors_plus`）。
- **後端**：不用。
- **重疊**：無。
- **評估提示**：架相機時有幫助，幾乎都是新增檔案，是最好帶進來的一項。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U4. 相機規格同步、外接相機控制、60fps 顯示

- **commit**：`ff589ff`，以及 `1387c24` 裡的 60fps 修正
- **內容**：
  - 每台裝置把相機名稱和規格（解析度、fps 等）即時同步給房間成員。
  - 支援外接相機的控制。
  - 修正相機 60fps 的顯示。
- **改到的檔案**：新增 `record/camera/camera_name_helper.dart`、`camera_specs_helper*`。衝突的是 `record_camera_view.dart`（+513 行）、`record_controller.dart`、`record_page.dart`、`record_state.dart`。
- **後端**：要。WebSocket 會送 `updateCameraInfo`，成員資料多了 `cameraName` 和 `cameraSpecs`。後端的 `RoomMember.to_dict()` 目前只回傳 `id`、`cameraIndex`、`isMaster`、`isReady`。
- **重疊**：錄影畫面。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U5. 房主踢人

- **commit**：`37ea9c1`
- **內容**：房主可以把其他成員踢出房間。
- **改到的檔案**：`record_controller.dart`、`record_page.dart`（衝突）、`record_enums.dart`
- **後端**：要。WebSocket 的 `kickMember` 和 `kicked`，後端都沒有處理。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U6. 搜尋並快速加入自己的房間

- **commit**：`e5f8d33`
- **內容**：以成員身分加入時，可以搜尋自己開著的房間並快速選取，不用手打房號。
- **改到的檔案**：`record_controller.dart`、`record_page.dart`（+323 行）、`record_state.dart`（皆衝突）
- **後端**：**待確認**。我沒有查到這個功能從哪裡取得「自己的房間」清單，合併前要先看清楚。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U7. 刪除失敗場次、裝置辨識、就緒同步

- **commit**：`78d3b70`
- **內容**：
  - 回放頁可以刪除分析失敗的場次，有確認對話框（`delete_session_dialog.dart`）。
  - 房間裡可以辨識每台裝置。
  - 就緒狀態會同步給所有成員。
- **改到的檔案**：新增 `playback/widget/delete_session_dialog.dart`。衝突的是 `record_controller.dart`（+359 行）、`record_page.dart`、`record_state.dart`、`record_camera_view.dart`。
- **後端**：部分要。
  - 刪除場次：後端已經有 `DELETE /run_session/{id}`，應該可以直接用。
  - 就緒同步：WebSocket 的 `leaveRoom`、`notifyNotReady` 後端沒有處理。
- **評估提示**：可以考慮只帶「刪除失敗場次」，這部分不會衝突，也不用改後端。

決定：☐ 對齊　☐ 只帶刪除場次　☐ 不對齊　☐ 之後再說
備註：

---

## U8. 跑道寬 `trackWidth`

- **commit**：`ec599ea`
- **內容**：上傳時多送一個 `trackWidth`（預設 1.22 m），場次資訊頁也會顯示。
- **改到的檔案**：`backend_interface.dart`、`fake_backend_repo.dart`、`rest_backend_repo.dart`、`upload_controller.dart`、`upload_all_view.dart`、`record_*`（皆衝突），另有 `date_time_selection_widget.dart`、`video_info_view.dart`、`run_session_info.dart`
- **後端**：要。後端目前不讀 `trackWidth`。
- **重疊**：**和目前分支直接重疊。** 目前分支把跑道寬記在標定結果裡，每台相機各一個 `runwayWidthM`，再傳到 `runwayWidthByCam`，正式 pipeline 的 homography 就是用這個值。上游是整個場次只送一個值。
- **評估提示**：建議保留目前「每台相機各自設定」的做法。如果要對齊，可以只帶「場次資訊頁顯示跑道寬」的部分，數值從 `runwayWidthM` 取。

決定：☐ 改用上游做法　☐ 保留目前做法　☐ 保留目前做法但帶顯示　☐ 之後再說
備註：

---

## U9. 跑步方向 `runningDirection`

- **commit**：`ab1516e`，後續修正 `d7d51fd`（手機版溢出、拿掉多餘的 FPS 輸入）
- **內容**：上傳和錄影時可以選跑步方向（`left_to_right` 等），同時重排上傳畫面的版面。
- **改到的檔案**：和 U8 幾乎相同，另外 `record_page.dart` 改了 245 行，`date_time_selection_widget.dart` 也有大幅改寫
- **後端**：要。後端目前不讀 `runningDirection`。
- **評估提示**：要先確認跳遠 pipeline 需不需要人工指定方向，還是已經能自動判斷。如果不需要，帶進來也只是多一個沒作用的欄位。

決定：☐ 對齊　☐ 只帶版面調整　☐ 不對齊　☐ 之後再說
備註：

---

## U10. 錄影頁主控簡化、預覽 UI 對齊

- **commit**：`a73c428`
- **內容**：簡化房主的控制按鈕，對齊相機預覽的版面，另外設定 macOS 權限。
- **改到的檔案**：`record_page.dart`、`record_camera_view.dart`（衝突），以及 `macos/` 設定檔
- **後端**：不用。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U11. 房間生命週期、登入錯誤提示、上傳 UX

- **commit**：`e9dd6ae`
- **內容**：
  - 改善房間狀態的生命週期處理。
  - 登入和註冊頁的錯誤提示更清楚。
  - 上傳影片的選取流程改用新的 `video_picker_helper.dart`。
- **改到的檔案**：衝突的是 `record_*`、`upload_all_view.dart`、`utils/net_utils.dart`、`web/index.html`。`login_page.dart`、`register_page.dart` 可以自動合併。
- **後端**：不用。
- **注意**：目前分支的 `web/index.html` 有部署在 `/long_jump_analysis` 用的設定，合併時一定要保留，不然正式網站會壞掉。

決定：☐ 對齊　☐ 只帶登入錯誤提示　☐ 不對齊　☐ 之後再說
備註：

---

## U12. 相機位置檢查、就緒檢查、標定 UI 響應式

- **commit**：`53cedc5`
- **內容**：加強相機位置的檢查和就緒檢查，標定點對話框在小螢幕上會自動調整版面。
- **改到的檔案**：衝突的是 `record_*`。`anchor_point_dialog.dart`（+292 行）和 `anchor_point_tour_placeholder_dialog.dart` 雖然**可以自動合併**，但仍要確認。
- **注意**：目前分支改過 `anchor_point_dialog.dart`，加了 6 點標定和跑道寬。文字層面能自動合併，不代表行為正確。合併後要實際點一次標定，確認 6 個點和 `runwayWidthM` 都還正常。
- **後端**：不用。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U13. 版面溢出、生命週期當機修正

- **commit**：`c904e48`
- **內容**：修正多處 UI 溢出，按鈕版面改成響應式，修正生命週期造成的當機。改到登入、註冊、導覽、回放、上傳等頁面。
- **改到的檔案**：衝突的是 `backend_provider.dart`、`record_controller.dart`、`record_page.dart`、`upload_controller.dart`，其他都能自動合併。
- **後端**：不用。
- **評估提示**：大多是錯誤修正，值得帶進來。衝突主要在上傳和錄影的 controller。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U14. 導覽在沒有紀錄時顯示佔位卡片

- **commit**：`f48db3c`
- **內容**：選手還沒有任何紀錄時，回放頁的導覽改成顯示佔位卡片，不會卡住。
- **改到的檔案**：只有 `playback_provider.dart` 衝突，其他都是回放頁和導覽的小改動。
- **後端**：不用。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U15. 手機可收起鍵盤

- **commit**：`41cfdd4`
- **內容**：在原生手機 App 上點空白處可以收起鍵盤。新增 `widget/keyboard_dismiss_wrapper.dart`，並在 `main.dart` 包一層。
- **改到的檔案**：幾乎都是新增。`main.dart` 目前有未 commit 的改動，要注意。
- **後端**：不用。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## U16. 版本號 1.0.1+2、iOS／macOS 權限

- **commit**：`1387c24`
- **內容**：版本號改成 1.0.1+2，設定 iOS 和 macOS 的相機等權限，更新 Podfile.lock。
- **改到的檔案**：衝突的是 `ios/Runner/Info.plist`、`pubspec.yaml`
- **後端**：不用。
- **注意**：目前分支為了本機分析，也改過 iOS 設定和 `pubspec.yaml`（依賴本機的 `runner_pose` 套件），要逐行合併。

決定：☐ 對齊　☐ 不對齊　☐ 之後再說
備註：

---

## 目前分支獨有、對齊時必須保留的功能

這些都是上游沒有的功能。合併衝突時，不能直接選上游的版本覆蓋。

| 功能 | 主要位置 |
|---|---|
| 賽事回顧頁：三台相機影片、步幅步頻、多次試跳比較、播放游標、圖表顯示選單、俯視回放 | `lib/feature/trial_review/` |
| 跳遠結果：距離、犯規、起跳依據 | `entities/long_jump_result.dart`、`long_jump_result_card.dart` |
| 本機分析：Server 和 Local 比較、背景同步工作 | `lib/feature/analysis/`、`playback/widget/comparison_report_view.dart` |
| 錄完直接做本機分析 | `record/recorded_local_analysis_request.dart` |
| 6 點標定、每台相機的跑道寬 | `upload/widget/anchor_point_dialog.dart` |
| 部署在 `/long_jump_analysis` | `web/index.html`、`utils/api.dart` |
| 上傳時的「跳遠模式」選項 | 上傳表單 |
| API 重試 | `utils/api_retry.dart` |

套件差異：
- 目前分支依賴 `runner_pose`（`path: ../../runner-pose-ondevice/flutter/runner_pose`）和 `path_provider`。
- 上游多了 `sensors_plus`（U3 會用到）、`image`、`date_field`、`tuple`、`expansion_tile_group`。
- 目前分支在 `c627029` 刪掉了 4 個沒用到的套件。對齊時，只把實際用到的套件加回來。

---

## 合併前要先處理

1. **未 commit 的改動**：12 個檔案（+275 / −37），以及新資料夾 `lib/feature/trial_review/prototype_knee_last3/`。這是 12/1 做的「④最後三步膝角」卡片。
2. **未 push 的 commit**：`c627029`。
3. **正式網站跑的就是這個分支**（18001）。建議另外開分支做對齊，確認沒問題再合回來。

## 建議順序（供參考）

1. 先帶不用改後端、衝突少的：U3、U14、U15、U7 的刪除場次、U13。
2. 再看錄影頁的一系列改動：U10、U11、U12，以及 U4、U5、U6、U9 的前端部分。這些都改同一組 `record_*` 檔案，最好一起處理。
3. U8 先決定跑道寬用哪種做法。
4. U2 和 U1 的聚焦模式要等後端一起改，最後再做。
