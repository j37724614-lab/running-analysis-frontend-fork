# `integrate/f413c3c` 待修問題清單

產生日期：2026-10-03（Asia/Taipei）

- 分支：`integrate/f413c3c`（HEAD `1699d3a`）
- 範圍：合併 `f413c3c` 之後的 router、登入、同步錄影、上傳、導覽流程
- 檢查方式：逐檔閱讀程式碼，必要時對照後端 `running-analysis-backend`；🔴 項目都已對照原始碼確認

## 來源標記

| 標記 | 意思 |
|---|---|
| 模板 | `f413c3c` 帶進來的程式碼本身就有問題 |
| 你這邊 | `f65f518` 或更早你的修改 |
| 共同祖先 | `6cfc5c2` 就已經存在 |
| 合併 | 兩邊功能合在一起之後才出現 |

## 總覽

| # | 嚴重度 | 問題 | 來源 |
|---|---|---|---|
| 1 | 🔴 | deep link 從瀏覽器網址重複讀取，導致無法離開錄影／上傳頁 | 模板 |
| 2 | 🔴 | 同步錄影上傳失敗時，整個房間卡在「上傳中」 | 你這邊＋模板 |
| 3 | 🔴 | 分批上傳「新增紀錄」每上傳一台都建立新場次 | 共同祖先 |
| 4 | 🔴 | 導覽示範框與錨點標籤共用 GlobalKey，導致崩潰 | 模板 |
| 5 | 🔴 | 重新連線沒有取消舊 WebSocket 監聽，導致被踢回首頁 | 共同祖先 |
| 6 | 🟡 | 外部協作者完成上傳也會跳出「查看影片」SnackBar | 合併 |
| 7 | 🟡 | App 啟動時，帳號重置清掉剛載入的補傳場次 | 模板 |
| 8 | 🟡 | 分享房間連結沒有相機編號，掃碼者都成為相機 1 | 模板 |
| 9 | 🟡 | 導覽被返回鍵或登出關閉時，示範狀態殘留 | 模板 |
| 10 | 🟡 | `setRunner(null)` 清不掉選手，造成畫面不停重繪 | 模板 |
| 11 | 🟡 | 分批上傳換相機編號時，沒有清掉已選的影片與錨點 | 模板 |
| 12 | 🟡 | 透過自己的補傳連結進入時，相機選單沒有更新 | 模板 |
| 13 | 🟡 | 補傳連結失效、選手清單載入失敗時沒有任何提示 | 模板＋共同祖先 |
| 14 | 🟢 | 其他小問題（分享網址寫死、導覽同步、空白選手名稱等） | 多處 |

建議順序：先修 1–7（會卡住、崩潰或產生錯誤資料），每修一項補一個測試；8–14 之後再一起修。

---

## 🔴 優先修

### 1. deep link 從瀏覽器網址重複讀取，導致無法離開錄影／上傳頁

- **位置**：`lib/utils/router.dart:89-114`，以及 `/upload`、`/record` 路由裡讀 `Uri.base` 的 fallback（`:178-180`、`:194-203`）
- **來源**：模板
- **原因**：每次 redirect 都會讀 `Uri.base.queryParameters`。在 Web 上，`Uri.base` 就是 `self.location.href`，也就是瀏覽器目前的網址（已查 Dart SDK `js_helper.dart:579-583` 確認）。go_router 在瀏覽器網址更新之前就先執行 redirect，所以這時讀到的還是上一頁的網址。
- **情境**：使用者用 `/record?roomId=X` 進入 → 點 Playback → redirect 讀到網址裡的 `roomId=X` → 被導回 `/record?roomId=X`，`RecordPage` 重建後又自動加入房間 X。補傳連結 `/upload?runSessionId=Y` 也一樣會被困住。
- **修法**：
  - App 啟動時只讀一次網址參數（例如在 `main()` 存下 `Uri.base`），第一次 redirect 用完就清掉。
  - 移除路由 builder 裡的 `Uri.base` fallback。使用 path URL strategy 時，`state.uri` 本身就帶有 query。
- **測試**：把啟動參數抽成可注入的物件，驗證 redirect 只會導向一次，之後切到 `/playback` 回傳 `null`。

### 2. 同步錄影上傳失敗時，整個房間卡在「上傳中」

- **位置**：
  - `lib/feature/record/widget/record_camera_view.dart`：`_processUpload` 的 `catch`（約 `:322-339`）
  - 從機等待 `sharedRunSessionId`，最多 60 × 500 ms（約 `:280-293`）
  - `lib/feature/record/record_controller.dart:95-101`：只有 `isAllUploaded` 為 true 時才回到 `ready`
- **來源**：你這邊（`f65f518`）與模板（`119d25a`）都是這個設計
- **情境**：主相機上傳失敗（例如網路錯誤、`未指定選手`），或比從機慢 30 秒以上 → 從機逾時拋錯 → 沒有任何裝置送出 `isAllUploaded: true` → 所有裝置維持 `uploading`，錄影按鈕 `onPressed: null`，只能離開房間。
- **修法**（擇一或並用）：
  - `catch` 時透過 WebSocket 廣播 `uploadFailed`，各裝置收到後回到 `ready` 並顯示錯誤。
  - 從機改成監聽 `sharedRunSessionId`，不要用固定 30 秒輪詢，或至少把逾時拉長。
  - 主控端加一個「強制結束上傳」或客戶端逾時，回到 `ready`。
  - 後端 `routes/record.py` 要一起支援新的 message type。
- **測試**：`RecordController` 收到 `uploadFailed`（或逾時）後，`status` 回到 `ready`。

### 3. 分批上傳「新增紀錄」每上傳一台都建立新場次

- **位置**：`lib/feature/upload/widget/upload_seperately_view.dart:477-492`（`newOne` 一律呼叫 `uploadSeperatelyNew`）、`:548-560`（部分完成的處理）
- **來源**：共同祖先 `6cfc5c2`
- **情境**：在「新增紀錄」上傳相機 1 → 提示「請上傳相機 2–5」→ 選相機 2 再上傳 → 又呼叫一次 `uploadSeperatelyNew`，建立第二個場次 → 兩個場次都永遠湊不齊。
- **修法**：部分完成時：
  - 把 `uploadSelectedRunSessionIdProvider` 設成 `status.runSessionId`；
  - 把 `uploadSeparatelyTypeProvider` 切到 `SperatedType.selectOne`；
  - 之後的相機改走 `uploadSeperatelySelect`。
- **測試**：用 fake backend 模擬第一次回傳 `isAllUploaded: false`，驗證第二次上傳呼叫的是 `uploadSeperatelySelect`，而且帶同一個 `runSessionId`。

### 4. 導覽示範框與錨點標籤共用 GlobalKey，導致崩潰

- **位置**：
  - `lib/feature/upload/widget/upload_all_view.dart:195`：`_AnchorBadge(key: index == 0 ? GuideKeys.uploadAnchorKey : null)`
  - `lib/feature/upload/upload_page.dart:407`：`AnchorPointTourPlaceholderDialog(key: GuideKeys.uploadAnchorKey)`
  - `lib/feature/guide/guide_steps_factory.dart:304` 附近：錨點步驟會打開示範框
- **來源**：模板
- **情境**：在「一次上傳」選好相機 1 的影片 → 按 ❓ 開導覽 → 到錨點步驟時兩個 widget 同時掛載 → `Multiple widgets used the same GlobalKey`。debug 版會報錯，release 版 widget tree 會壞掉。
- **修法**：
  - 示範框改用自己的 key（例如 `GuideKeys.uploadAnchorPlaceholderKey`），導覽步驟改指向它。
  - 或者在示範框打開時，不要把 key 掛在真正的錨點標籤上。
- **測試**：widget test：相機 1 已有縮圖時打開 `uploadTourAnchorPlaceholderOpenProvider`，不應拋出例外。

### 5. 重新連線沒有取消舊 WebSocket 監聽，導致被踢回首頁

- **位置**：`lib/feature/record/record_controller.dart:38-45`（`_connect`）、`:130-134`（`_onDone`）
- **來源**：共同祖先。模板的 deep link 和換相機流程讓它更常被觸發。
- **原因**：`_connect` 只關掉舊的 sink，沒有取消舊的 `stream.listen(... onDone: _onDone)`。
- **情境**：從機在房間裡更換相機位置（`record_page.dart` 下拉選單 → `joinRoom`）→ 建立新連線 → 舊連線關閉觸發 `_onDone` → 狀態變成 `idle` 並顯示「連線已斷開」→ 新連線留在後端，變成殭屍成員。
- **修法**：
  - 保存 `StreamSubscription`，重新連線前先 `cancel()`。
  - 或在 callback 裡檢查 `identical(channel, _channel)`，忽略舊連線的事件。
  - 已在房間時，換相機改成在現有連線上送訊息，不要重新連線。
  - 順便修：`leaveRoom` 要把 `_channel` 設成 `null`；provider dispose 後，callback 不應再寫入 `state`。
- **測試**：注入可控的 channel factory，連線兩次後讓舊 channel 結束，`status` 不應變成 `idle`。

---

## 🟡 應該修

### 6. 外部協作者完成上傳也會跳出「查看影片」SnackBar

- **位置**：`lib/feature/upload/upload_controller.dart:57-59`（只要 `isAllUploaded` 就 `onUploadCompleted`），以及 `home_page.dart` 的 SnackBar listener
- **來源**：合併。你的上傳完成通知加上模板的協作補傳。
- **情境**：外部協作者補傳最後一台相機 → 看到「外部補傳完成」對話框，同時也跳出 SnackBar → 按「查看影片」後，後端因為選手不屬於他回傳 404。
- **修法**：只有在 `uploadRunnerListProvider` 包含該 `runnerId` 時才 publish，或由 view 在 `isOwner` 分支裡發出通知。
- **測試**：`UploadController` 的選手不在清單時，不呼叫 `onUploadCompleted`。

### 7. App 啟動時，帳號重置清掉剛載入的補傳場次

- **位置**：`lib/utils/router.dart:54-63`（`RouterNotifier`）、`lib/feature/upload/upload_page.dart:34-66`
- **來源**：模板
- **原因**：`NetUtils` 直接從 SharedPreferences 讀 token，所以 `UploadPage` 可能在 `/auth/verify` 完成前就抓好補傳場次。驗證完成時，狀態從 `loading` 變成 `authenticated`，`RouterNotifier` 就把剛設好的 `uploadExternalSessionInfoProvider` 清掉了。
- **修法**：只在「真正換人」時重置。記住上一個已登入的 username，只有下面兩種情況才清除：
  - 登入的帳號和上一個不同；
  - 從已登入變成未登入。

  從 `initial` 或 `loading` 變成 `authenticated` 不要清。
- **測試**：在 `account_switch_reset_test.dart` 加一個案例：從 `loading` 變成 `authenticated` 時，選擇狀態應該保留。

### 8. 分享房間連結沒有相機編號，掃碼者都成為相機 1

- **位置**：`lib/feature/record/widget/record_room_share_dialog.dart:23,25`、`record_page.dart:55`、`router.dart:204`
- **來源**：模板
- **情境**：主機錄相機 1，兩支手機掃 QR 碼 → 三台都是 index 0 → 無法開始錄影。換相機時又會觸發第 5 點。另外 `cameraIndex=7` 這類超出範圍的參數也不會被擋下。
- **修法**：加入房間後，從 `roomStatus` 自動選第一個空的相機位置；deep link 的 `cameraIndex` 限制在 `0..expectedCameraCount-1`。

### 9. 導覽被返回鍵或登出關閉時，示範狀態殘留

- **位置**：`lib/feature/guide/guide_tour_overlay.dart:22-32`（沒有 `PopScope`），`dispose()`（約 `:67`）沒有清理
- **來源**：模板
- **情境**：Android 返回鍵、登出、Web 上一頁都會關掉導覽，但不會執行 `onSkip` 或 `onFinish`。結果 `recordTourDemoInRoomProvider`、`recordTourAnchorFullscreenOpenProvider`、`uploadTourAnchorPlaceholderOpenProvider` 一直是 true：假房間「8888」一直顯示，全螢幕示範畫面蓋住所有分頁，換帳號後也還在。
- **修法**：
  - overlay 包一層 `PopScope`，pop 時呼叫 `onSkip`；或在 `dispose` 裡沒正常結束時執行清理。
  - `RouterNotifier` 換帳號時，一併重置這三個 provider。

### 10. `setRunner(null)` 清不掉選手，造成畫面不停重繪

- **位置**：`lib/feature/record/record_page.dart:1016-1021`、`lib/feature/record/record_state.dart:103`（`runnerId: runnerId ?? this.runnerId`）
- **來源**：模板
- **情境**：從機拿到控制權，但選手不在自己帳號的清單裡 → 每一幀都呼叫 `setRunner(null)`，但實際上清不掉 → 不停重繪，開始錄影的檢查也會用到無效的 id。
- **修法**：`copyWith` 加一個 `clearRunner` 旗標。`toggleMasterRecording(false)` 清不掉 `myCameraIndex` 也是同樣的問題，一起修。

### 11. 分批上傳換相機編號時，沒有清掉已選的影片與錨點

- **位置**：`upload_seperately_view.dart:230-237`（下拉選單 `onChanged` 只改 `_index`）
- **來源**：模板
- **情境**：先選相機 1 的影片並標好錨點 → 再把相機改成 2 → 送出時影片和錨點被歸到相機 2，而且沒有任何提示。
- **修法**：換相機時呼叫 `resetState()`，或把相機編號和 `tempVideoId` 綁在一起存。

### 12. 透過自己的補傳連結進入時，相機選單沒有更新

- **位置**：`upload_seperately_view.dart:33-35`（`unuploadedCameraIndexes`、`_index` 存在 widget 的 local state）、`upload_page.dart:55-58`
- **來源**：模板
- **情境**：擁有者打開 `/upload?runSessionId=X` → 選擇狀態設好了，但相機選單還是預設的 `[0..4]` → 選到已上傳的相機回傳 409，選到超過相機數量的回傳 400。在「一次上傳」和「分批上傳」之間切換也會出現同樣的狀況。
- **修法**：每次 build 都從目前選中的場次（外部場次資訊，或 `runnerUnanalyzedHistoryProvider` 裡對應的那筆）算出可上傳的相機，不要存在 local state。

### 13. 補傳連結失效、選手清單載入失敗時沒有任何提示

- **位置**：
  - `lib/backend/rest_backend_repo.dart:108-120`：任何錯誤都回傳 `null`
  - `upload_page.dart:45, 65`：`null` 直接忽略，外面再包一層 `catch (_) {}`
  - `upload_controller.dart:132-140`：`loadRunners` 沒有 try/catch，`addRunner` 用 `state.value!`
- **來源**：模板與共同祖先
- **情境**：連結過期或場次已分析 → 畫面只剩空白，沒有任何提示。選手清單載入失敗 → 一直顯示 loading，`addRunner` 會因為 `null!` 崩潰。
- **修法**：deep link 查不到時顯示 `loadSessionFailed`；`loadRunners` 捕捉錯誤並設成 `AsyncError`，或改用已經有 `apiRetry` 的 `runnerProvider`。

---

## 🟢 小問題

- **分享網址寫死**：`record_room_share_dialog.dart:25`、`unanalyzed_history_view.dart:32` 在手機版寫死 `https://catslab.ee.ncku.edu.tw/...`，沒有跟著 `API_BASE_URL`。Android／iOS 的 App Link 設定也是寫死的。建議改成從 `API.baseUrl` 推導，或新增 `WEB_BASE_URL` dart-define。
- **導覽完成狀態同步**：`guide_tour_service.dart` 的 `markTourSeen` 沒有被 await，失敗也被吞掉。剛看完就登出的話，下次登入 `syncSeenTours` 會清掉本機紀錄，導覽又會出現。建議 await 並重試，或把本機和伺服器的紀錄合併，不要直接覆蓋。
- **導覽可能疊兩層**：頁面約 600 ms 後自動開導覽，這段期間按 ❓ 會再開一層。建議在 `GuideTourService` 加一個「導覽進行中」的旗標。
- **快速切換步驟**：`guide_tour_overlay.dart:119-164` 的 `_loadStep` 沒有取消舊的呼叫，快速按下一步、上一步時，高亮框可能停在錯的步驟。建議加一個 generation counter。
- **桌面／手機判斷不一致**：`guide_steps_factory.dart:74` 用 `MediaQuery` 寬度，`playback_page.dart:121` 用 `LayoutBuilder` 寬度。視窗寬 900–1020 px 又開著側邊欄時，導覽步驟會和實際版面不符。
- **導覽改寫上傳模式**：分批上傳的導覽步驟直接改寫 `uploadSeparatelyTypeProvider`，結束後沒有還原。從補傳連結進入時，如果自動開導覽，可能把模式改回「新增紀錄」，看不到原本的場次。
- **上傳中途換主相機**：決定哪台建立場次的時機，在各裝置自己的暫存上傳完成之後（`record_camera_view.dart:232-237`）。相機 1 在停止後斷線，可能產生重複或孤立的場次。
- **上傳後沒有重送就緒狀態**：`updateReadyStatus` 在 `uploading` 狀態下會直接 return。上傳期間有人把手機轉成直的，主控端仍以為他已就緒。
- **新增選手欄位**：`upload_page.dart:298-330` 沒有 controller，允許空白名稱；切換分頁後欄位顯示空白，但 provider 還保留舊名稱。

---

## 已確認正確的部分

- **跳遠**：一次上傳、分批上傳、同步錄影都正確送出 `isLongJump`；主機設定會傳給從機。補傳既有場次不需要這個參數，後端在建立場次時就已記錄（`routes/upload.py`）。
- **賽事回顧**：這頁不會自動開導覽，❓ 按鈕已隱藏；換帳號時會清空選擇（有測試）。
- **錄影狀態**：`roomStatus` 不會覆蓋 `recording`／`uploading`；`isAllUploaded` 在開始和停止時都會重設；`_send` 會等連線就緒再送出。
- **登入**：`auth_provider` 合併結果正確，保留啟動時的 token 驗證，並加上 `seen_tours` 同步。
- **導覽步驟數**：「17／14／11 步」和實際步驟數一致。
- **錨點**：`removeRange(3, 6)` 的復原邏輯合理（重新加入第 4 點時會重算中線點），`runwayWidthM` 只影響 `world_y_m`。
