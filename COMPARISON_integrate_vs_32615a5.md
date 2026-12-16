# 目前分支 vs 上游 `32615a5`：逐項對齊評估

產生日期：2026-12-07（Asia/Taipei）
最後更新：2026-12-10（12/10 的現場修正、分析時間上限、分析恢復與結果檢查已上線，見「目前分支獨有」最後幾列）；2026-12-08，U2、U3、U5、U7、U10–U15 已對齊並上線，U4 只帶規格同步（另加 FPS 同步）、U6 也已上線；U16 決定不對齊；還沒對齊的是 U1、U8、U9

## 比較目標

- 目前分支：`integrate/f413c3c`，最後一個程式 commit 是 `349bb56`（U6 我的房間、房號數字鍵盤；`feat/upstream-batch1`、`feat/upstream-batch2`、`feat/kick-and-ready-sync`、`feat/camera-specs-sync`、`feat/my-rooms` 都已 fast-forward 合進來），尚未 push
- 上游：`32615a58cbfefc7c8bf25b10c0d9bba38e5c88b3`（[hsuanya/running-analysis-frontend](https://github.com/hsuanya/running-analysis-frontend.git) main，2026-11-17）
- 共同祖先：`f413c3c`
- 分岔後：目前分支 54 個 commit，上游 17 個 commit
- 若整包合併，`git merge-tree` 顯示 **25 個檔案衝突**（原本 22 個，U2 移植後多了 `record_enums.dart`、`backend_provider.dart` 等）。12/8 這批合進來後是 30 個，多出的 5 個都是兩邊都新增的同一個檔案（水平儀的 4 個檔案、`delete_session_dialog.dart`），因為我們的版本有改寫或重新排版，不是真的功能衝突

## 怎麼用這份文件

每一項上游功能都附上：做了什麼、對應的 commit、會碰到的衝突檔案、需不需要後端配合，以及和目前跳遠功能有沒有重疊。看完後在「決定」欄勾選。

「衝突檔案」是指整包合併時會衝突、且這個 commit 有改到的檔案。如果只 cherry-pick 單一 commit，實際衝突可能會比較少。

「後端」是指 `running-analysis-backend/running-analysis-backend` 目前的程式碼：`jeter-dev` 分支 `448eb9a`（12/8 加了 U5、U7、U4、U6 的後端，房號改成 3 位數字，尚未 push）。

幾乎每一項都會改到 `lib/l10n/app_en.arb` 和 `app_zh.arb`。這兩個檔案的衝突只是兩邊都新增翻譯字串，各項不再重複列出。

---

## 總覽

| # | 上游功能 | 規模 | 需要後端 | 和目前功能重疊 | 決定 |
|---|---|---|---|---|---|
| U1 | 一般回放頁逐幀控制、跑者聚焦影片 | 中 | 聚焦影片要 | **逐幀在賽事回顧頁已有**，缺的是一般回放頁和自動聚焦 | ☐ |
| U2 | 慢速網路模式、背景上傳佇列、本機備份 | **大** | 要 | 本機分析同步工作、錄影流程 | ✅ 已對齊（12/7 上線；全螢幕待上傳數量 12/8 補上並上線） |
| U3 | 電子水平儀 | 小 | 不用 | 無 | ✅ 已對齊（12/8 上線） |
| U4 | 相機規格同步、外接相機控制、60fps 顯示 | 大 | 要 | 錄影畫面 | ⚠️ 只帶規格同步（12/8 上線，前後端），另加房主 FPS 即時同步；相機選單不帶 |
| U5 | 房主踢人 | 小 | 要 | 無 | ✅ 已對齊（12/8 上線，前後端） |
| U6 | 搜尋並快速加入自己的房間 | 中 | 待確認 | 無 | ✅ 已對齊（12/8 上線，前後端；後端是我們自己寫的） |
| U7 | 刪除失敗場次、裝置辨識、就緒同步 | 中 | 部分要 | 無 | ✅ 已對齊（12/8 上線，前後端），沒帶上游的斷線重連 |
| U8 | 跑道寬 `trackWidth` | 小 | 要 | **重疊**：標定的 `runwayWidthM` | ☐ |
| U9 | 跑步方向 `runningDirection` | 中 | 要 | 上傳表單 | ☐ |
| U10 | 錄影頁主控簡化、預覽 UI 對齊 | 小 | 不用 | 錄影畫面 | ⚠️ 已對齊（12/8 上線），保留 FPS 選單 |
| U11 | 房間生命週期、登入錯誤提示、上傳 UX | 中 | 不用 | 上傳流程、`web/index.html` | ⚠️ 已對齊（12/8 上線），不帶「離開錄影頁就離開房間」 |
| U12 | 相機位置檢查、就緒檢查、標定 UI 響應式 | 中 | 不用 | **6 點標定對話框** | ✅ 已對齊（12/8 上線），導覽文字沒帶 |
| U13 | 版面溢出、生命週期當機修正 | 中 | 不用 | 上傳流程 | ✅ 已對齊（12/8 上線） |
| U14 | 導覽在沒有紀錄時顯示佔位卡片 | 小 | 不用 | 無 | ✅ 已對齊（12/8 上線） |
| U15 | 手機可收起鍵盤 | 小 | 不用 | 無 | ✅ 已對齊（12/8 上線） |
| U16 | 版本號 1.0.1+2、iOS／macOS 權限 | 小 | 不用 | iOS 設定 | ✖ 不對齊（只影響原生 App） |

### 還沒對齊的項目（2026-12-07 逐項查過程式碼）

前端和後端都搜尋過各項的關鍵程式（例如 `sensors_plus`、`kickMember`、`trackWidth`、`runningDirection`、`delete_session_dialog`、`keyboard_dismiss_wrapper`、`focus_video`、`updateCameraInfo`），都找不到。結果如下：

| 狀態 | 項目 |
|---|---|
| ✅ 已對齊並上線 | U2 |
| ✅ 已對齊並上線（12/8） | U3、U13、U14、U15、U7 的刪除場次 |
| ✅ 已對齊並上線（12/8 第二批） | U10、U11、U12、U2 的全螢幕待上傳數量（各項有刻意不帶的部分，見各節） |
| ✅ 已對齊並上線（12/8 第三批，前後端） | U5、U7 的此裝置標示和就緒同步 |
| ✖ 決定不對齊 | U16（上游作者自己的 iOS／macOS 簽章和發佈設定，網站版用不到） |
| ☐ 不用後端，可以直接帶 | U1 的一般回放頁逐幀 |
| ✅ 已上線（12/8 第四批，前後端） | U4 的規格同步，加上 FPS 同步（我們自己的修正） |
| ✅ 已上線（12/8 第五批，前後端） | U6 我的房間；房號改成 3 位數字 |
| ☐ 前端後端都要改 | U1 的跑者聚焦、U9 |
| ☐ 要先決定做法 | U8（和每台相機的 `runwayWidthM` 重疊） |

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

## U2. 慢速網路模式、背景上傳佇列、本機備份　✅ 已對齊（2026-12-07 上線）

- **上游 commit**：`5bd2e3b`（+1980 / −83）
- **我們的 commit**：前端 `594e6fa`、後端 `45cfc8f`（`feat/slow-network-queue` 分支，已 fast-forward 合進 `integrate/f413c3c` 和 `jeter-dev`）
- **已帶進來的功能**：
  - 房主可以開「網路慢模式」和「暫停自動上傳」，透過 WebSocket 同步給所有成員。
  - 網路慢模式下，停止錄影後房間馬上可以錄下一位，影片進背景上傳佇列。
  - 佇列裡每支影片都帶著自己的快照：選手、相機編號、場次、fps、備註、跳遠模式、6 點標定和跑道寬。
  - 佇列和影片在重新整理或重開 App 後都還在：網頁版存在 IndexedDB，iOS 存在 `Documents/upload_queue`。
  - 待上傳佇列面板：立即上傳、重試、下載備份、刪除、全部開始上傳、清除已完成。
  - 成員列表會即時顯示每台裝置待上傳的數量；房主可以按「通知所有裝置開始上傳」。
  - iOS 開放「檔案」App 存取佇列影片。
- **和上游不同的做法**：
  - **後端是自己寫的**：上游後端 `3e7fcd7` 沒有對應的實作。開始錄影時，後端就發一個 `recordingSessionId` 給所有裝置；`upload_seperately_new` 收到 `runSessionId` 時，第一台上傳的建立場次，之後的加入同一個場次。重複上傳同一台相機不會重跑分析，所有相機到齊才開始分析。
  - **一般模式也走佇列**：拿掉原本「等主相機建立場次，最多 30 秒」的流程，各裝置上傳順序不限。上傳失敗的影片留在佇列裡，可以重試或下載備份。
  - **和本機分析的整合**：Local 分析模式不受影響，網路慢模式的開關也只在 Server 模式出現。
- **原本列出的 4 個小地方，查證後的處理**：
  1. ~~全螢幕相機畫面的待上傳數量~~：**12/8 補上**（`feat/upstream-batch2`）。相機畫面右上角、水平儀按鈕旁邊顯示這台裝置的待上傳數量，上傳中會轉圈；網路慢模式下佇列是空的時顯示「網路慢模式」。寫成獨立的 `upload_queue_badge.dart`，新增 4 個測試。
  2. ~~iOS 錄影檔副檔名~~：**不用做**。查了 iOS 相機外掛 `camera_avfoundation` 0.9.21+2 的原始碼，錄影檔固定是 `REC_xxx.mp4`，副檔名本來就正確。上游處理的 `.temp` 應該是 macOS 或舊版外掛的情況。
  3. ~~備份檔名~~：**已修正**。下載備份時改用「選手_相機_時間」命名，例如 `王小明_cam2_20261207-153000.mp4`（`PendingVideoUpload.backupFilename`），副檔名沿用原檔，沒有副檔名時從影片類型判斷。
  4. ~~iOS 下載備份~~：**已修正，而且原本比預期嚴重**。iOS 上用的 `file_picker` 10.3.8，在 iOS 和 Android 存檔時一定要傳入檔案內容，我們的 `saveBytesToFile` 沒傳，按下去會出錯但被吞掉，畫面完全沒反應。同一個函式也被回放頁的「下載 PDF 報告」「下載 CSV」使用，**這兩個按鈕在 iOS App 上原本也沒作用**，這次一起修好了（`download_helper_nonweb.dart`）。
- **測試**：後端新增 12 個測試；前端新增 9 個佇列測試，以及修正第 3、4 點時新增的備份檔名測試 3 個、下載測試 3 個。

決定：☑ 對齊（已完成）
備註：4 個小地方都處理完了（第 2 點查證後不用做）。

---

## U3. 電子水平儀

- **commit**：`efa0872`
- **內容**：在相機預覽上疊一個水平儀，用來把手機或平板擺正。網頁版和原生 App 都支援。
- **改到的檔案**：新增 `lib/feature/record/level/` 共 7 個檔案。衝突的是 `record_camera_view.dart`、`pubspec.yaml`、`pubspec.lock`（新增套件 `sensors_plus`）。
- **後端**：不用。
- **重疊**：無。
- **評估提示**：架相機時有幫助，幾乎都是新增檔案，是最好帶進來的一項。
- **對齊結果（12/8）**：cherry-pick 進 `feat/upstream-batch1`，並加一個修正：
  - 上游的網頁版感測器程式用 `dart:js_util`，我們的 Flutter 3.44 已經沒有這個函式庫，編譯不過。改用 `package:web` 和 `dart:js_interop` 重寫讀取方向／動作事件的部分，計算方式不變。
  - 新增套件 `sensors_plus` 7.1.1（原生 App 用）。iOS 讀加速度計不用額外權限。

決定：☑ 對齊
備註：iOS Safari 第一次按水平儀按鈕時會跳出「動作與方向」權限詢問，要按允許。

---

## U4. 相機規格同步、外接相機控制、60fps 顯示

- **commit**：`ff589ff`，以及 `1387c24` 裡的 60fps 修正
- **內容**：
  - 每台裝置把相機名稱和規格（解析度、fps 等）即時同步給房間成員。
  - 支援外接相機的控制。
  - 修正相機 60fps 的顯示。
- **改到的檔案**：新增 `record/camera/camera_name_helper.dart`、`camera_specs_helper*`。衝突的是 `record_camera_view.dart`（+513 行）、`record_controller.dart`、`record_page.dart`、`record_state.dart`。
- **後端**：要。WebSocket 會送 `updateCameraInfo`，成員資料多了 `cameraName` 和 `cameraSpecs`。後端的 `RoomMember.to_dict()` 目前回傳 `id`、`cameraIndex`、`isMaster`、`isReady`，以及 U2 加的 `pendingUploadCount`、`isUploading`，還沒有相機名稱和規格。
- **重疊**：錄影畫面。

- **對齊結果（12/8 第四批，前後端）**：
  - 只帶規格同步：每台相機打開後回報實際的寬、高、FPS（`updateCameraInfo`，數字而不是上游的顯示字串），名單在「相機 N」下顯示「1080p • 60 FPS」；房主畫面上 FPS 和選的不一樣時變紅。網站讀 `MediaStreamTrack.getSettings()`，App 讀預覽尺寸和要求的 FPS（iOS 外掛做不到時會默默用最接近的值，讀不到實際值）。
  - **沒帶**：相機選單、外接相機、鏡頭名稱翻譯（錄影手機用 App，不需要）。上游的網頁 helper 用 `dart:js_util`，我們改用 `package:web`。
  - **另外修的（不在上游）**：
    - 房主選的 FPS 原本要到按開始錄影才傳給其他相機，相機一直用預設 60 開啟。現在建房時、房主改 FPS 時就同步給房間（`createRoom`／`setFps`／`roomStatus.fps`），其他手機自動切換並跳通知「房主已將錄影 FPS 改為 N」。
    - 換 FPS 不再清錨點（使用者決定：重點錨點成本太高；App 上解析度固定 1080p，畫面不動）。
    - 網站版：`camera_web` 完全沒把 FPS 傳給瀏覽器，現在相機打開後對錄影的那條影像軌套用 `frameRate`；縮放也改走同一個呼叫，因為外掛的縮放會把 FPS 設定洗掉。
    - 賽事回顧腳的軌跡秒數改用每台影片檔的實際 FPS（原本用這場記的 FPS）。

決定：☑ 只帶規格同步（＋FPS 同步）
備註：

---

## U5. 房主踢人

- **commit**：`37ea9c1`
- **內容**：房主可以把其他成員踢出房間。
- **改到的檔案**：`record_controller.dart`、`record_page.dart`（衝突）、`record_enums.dart`
- **後端**：要。WebSocket 的 `kickMember` 和 `kicked`，後端都沒有處理。

- **對齊結果（12/8）**：
  - 後端 `kickMember`：只有房主能踢，錄影中不能踢，不能踢房主；被踢的裝置收到 `kicked` 後連線關閉，房間名單更新。
  - 前端：房主在其他成員那列有紅色「移出」按鈕，先跳確認框；錄影中、上傳中不顯示。被踢的裝置退出房間、保留待上傳影片，顯示黃色提示「您已被房主移出房間」。
  - 新增後端 4 個、前端 1 個測試。

決定：☑ 對齊
備註：

---

## U6. 搜尋並快速加入自己的房間

- **commit**：`e5f8d33`
- **內容**：以成員身分加入時，可以搜尋自己開著的房間並快速選取，不用手打房號。
- **改到的檔案**：`record_controller.dart`、`record_page.dart`（+323 行）、`record_state.dart`（皆衝突）
- **後端**：**待確認**。我沒有查到這個功能從哪裡取得「自己的房間」清單，合併前要先看清楚。

- **對齊結果（12/8 第五批，前後端）**：
  - 查到上游前端呼叫 `/auth/my-rooms`，但上游後端沒有這個 API，所以上游的清單其實永遠是空的。後端是我們自己寫的：建房時帶登入憑證，伺服器驗證後記下建房帳號（不信任前端傳的使用者名稱）；`GET /rooms/mine` 列出同帳號開著的房間、已占用的相機位置、是否在錄影。
  - 前端：加入卡片上多「我的活動中房間」清單（獨立的 `MyRoomsSection` 元件，沒照搬上游改寫 323 行的頁面）。點房間自動填房號、選第一個空的相機位置；位置選單只列這個房間的位置數並標「已使用」；錄影中的房間不能點。
  - 使用前提：現場所有手機登入同一個帳號（使用者確認是）。
  - 另外：房號從 UUID 前 6 碼（0–9、A–F）改成 **3 位純數字**（使用者要求），輸入框跳數字鍵盤。
  - 上線前順手修了正式紀錄裡的 `ValueError: list.remove(x)`：兩條連線同時斷時，廣播會重複移除同一台，最壞會把無關的手機踢出房間。

決定：☑ 對齊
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

- **對齊結果（12/8）**：只帶回放頁的部分：
  - 刪除確認對話框抽成共用的 `delete_session_dialog.dart`。
  - 「刪除場次」按鈕在分析失敗的場次也能按（下載 PDF／CSV 仍然只在完成的場次能按）。
  - 歷史列表裡分析失敗的場次多一個垃圾桶圖示。
  - 刪除後選取原本位置的下一筆，不再固定跳到最後一筆。新增 4 個測試。
  - **沒帶**：上游把 `playback_page` 的 `history.last` 改成 `history.first`，前提是他們的後端回傳「新的在前」；我們的後端沒有排序，實際上是舊的在前，所以維持 `.last`（最新一筆）。
  - **沒帶**：錄影頁的「此裝置」標示和就緒同步，要後端處理 `leaveRoom`、`notifyNotReady`。

- **對齊結果（12/8 第三批，前後端）**：
  - 後端 `roomStatus` 改成每台裝置各送一份，附上自己的 `myMemberId`；新增 `notifyNotReady`（只有房主能發，轉給整個房間）。
  - 前端：成員名單標出「此裝置」（深藍頭像、粗體 ID、白底標籤）。房主按開始錄影但有相機未就緒時會通知房間，沒橫放或沒設錨點的非房主相機跳對應提示（上游 U12 之後也改成只提示非房主）。
  - **沒帶**：上游同一個 commit 的斷線重連、心跳、自動加入房間、登入檢查；我們的後端沒有 `leaveRoom` 訊息，離開房間就是關掉連線。也沒帶成員列表整體改配色。
  - 新增後端 3 個、前端 6 個測試。

決定：☑ 對齊（刪除場次 12/8 第一批，此裝置和就緒同步 12/8 第三批）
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
- **對齊結果（12/8）**：cherry-pick 進 `feat/upstream-batch2`：
  - 帶進來：錄影按鈕字太長時自動縮小、按鈕尺寸調整，預覽畫面左上角標定點標籤和右上角按鈕對齊，英文按鈕縮短成 "Start Sync Recording"，macOS 權限。
  - 按鈕文字保留我們的變化：網路慢模式顯示「停止錄影並放入佇列」，本機分析時顯示「取消」。
  - **沒帶**：拿掉房主的 FPS 選單。我們的後端沒有自動判斷 FPS，這個值決定相機用 30 或 60 fps 錄影，也是後端圖表、賽事回顧時間軸和本機分析用的 FPS。上游在同一段還有跑道寬、跑步方向的輸入（U8、U9），一起不帶。

決定：☑ 對齊（保留 FPS 選單）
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
- **注意**：上游的 `web/index.html` 改了三件事：`<base href>` 改成 `$FLUTTER_BASE_HREF`、拿掉點擊時的反白、修正 iOS Safari 檔案選取框造成的畫面捲動。
  - `<base href="/long_jump_analysis/">` 一定要保留，不然正式網站會壞掉。
  - 目前分支的 `index.html` 在 `5656c7e` 換成了**跳遠載入動畫**（SVG，不再用 lottie-web），合併時也要保留。
  - 上游那兩段 CSS（點擊反白、iOS Safari 檔案選取框）可以帶進來，和我們的改動不衝突。

- **對齊結果（12/8）**：cherry-pick 進 `feat/upstream-batch2`：
  - 登入、註冊失敗時卡片內顯示錯誤橫幅並左右晃動，錯誤訊息改成看得懂的文字（例如「使用者名稱或密碼錯誤，請重新確認」）。
  - `net_utils.dart`：登入、註冊回 401 時不再當成「登入過期」觸發登出，錯誤訊息才留得住。
  - 選影片改用 `FileType.video`（iPhone Safari 一次選照片圖庫或檔案），沒有副檔名時補 `.mp4`。分開上傳頁直接用上游的 `video_picker_helper.dart`；全部上傳頁保留我們的版本（Local 分析要檔案路徑，上游的 helper 不回傳），只帶這兩個改動。
  - 房號標題置中換行；建立、加入、離開房間時清掉房號輸入框；房間出錯或連線中斷時清掉房號和成員，建立、加入房間時清掉上一個房間的成員。新增 1 個測試。
  - `index.html`：帶進點擊反白和 iOS Safari 檔案選取框的 CSS；`<base href="/long_jump_analysis/">` 和跳遠載入動畫保留。
  - **沒帶**：「離開錄影頁（或沒帶房號進入錄影頁）就自動離開房間」。切到回放等分頁時裝置會掉出房間，錄影中也一樣。
  - **沒帶**：`RecordState.copyWith` 改成錯誤訊息預設保留。我們的程式都依賴「沒傳 error 就清掉」，改了會讓錯誤一直留著。只加了 `clearRoomId`、`clearMembers`、`clearMyCameraIndex`。

決定：☑ 對齊（不帶自動離開房間）
備註：

---

## U12. 相機位置檢查、就緒檢查、標定 UI 響應式

- **commit**：`53cedc5`
- **內容**：加強相機位置的檢查和就緒檢查，標定點對話框在小螢幕上會自動調整版面。
- **改到的檔案**：衝突的是 `record_*`。`anchor_point_dialog.dart`（+292 行）和 `anchor_point_tour_placeholder_dialog.dart` 雖然**可以自動合併**，但仍要確認。
- **注意**：目前分支改過 `anchor_point_dialog.dart`，加了 6 點標定和跑道寬。文字層面能自動合併，不代表行為正確。合併後要實際點一次標定，確認 6 個點和 `runwayWidthM` 都還正常。
- **後端**：不用。
- **對齊結果（12/8）**：cherry-pick 進 `feat/upstream-batch2`：
  - **相機位置重複**：兩台裝置選到同一個相機編號時，成員列表和自己的選單標紅，房主按開始錄影（一般畫面和全螢幕）會被擋下並列出重複的相機。U2 之後後端把同一台相機的重複上傳當成同一支影片，重複的話會少一支影片，所以這個檢查對我們特別重要。
  - **相機編號超出範圍**：加入房間後如果選的編號超過房間的相機總數，會清掉並提示重選。
  - **就緒判斷**：房主自己當相機時，要「橫放 + 設好標定點」才算就緒（原本只看橫放）；開始錄影時的提示會列出哪幾台還沒就緒、房主自己缺什麼。房主關掉自己當相機時，相機編號會真的清掉（原本傳 null 會被當成「不變」）。新增 3 個測試。
  - 「要求控制權被拒絕」改用翻譯字串。
  - **6 點標定對話框**：窄螢幕時標定點按鈕、1–4 步驟提示改成多行，復原、清除、確認按鈕在深色背景上一直看得到。已確認 6 個點、復原時一次退回 3 個點的邏輯、跑道寬欄位都沒被動到。
  - **沒帶**：導覽說明改成「跑道寬度、跑步方向…（FPS 由系統自動抓取）」，講的是我們沒有的 U8、U9 和被拿掉的 FPS 選單，保留原本的文字。
  - **沒帶**：踢人（U5）、相機規格（U4）、通知未就緒裝置（U7，後端不支援）相關的程式。未就緒提示用到的 `slavesNotReadyWarning` 字串從 U7 的 commit 帶過來。

決定：☑ 對齊（導覽文字不帶）
備註：

---

## U13. 版面溢出、生命週期當機修正

- **commit**：`c904e48`
- **內容**：修正多處 UI 溢出，按鈕版面改成響應式，修正生命週期造成的當機。改到登入、註冊、導覽、回放、上傳等頁面。
- **改到的檔案**：衝突的是 `backend_provider.dart`、`record_controller.dart`、`record_page.dart`、`upload_controller.dart`，其他都能自動合併。
- **後端**：不用。
- **評估提示**：大多是錯誤修正，值得帶進來。衝突主要在上傳和錄影的 controller。
- **對齊結果（12/8）**：cherry-pick 進 `feat/upstream-batch1`。實際衝突的是 `backend_provider.dart`、`record_controller.dart`、`record_page.dart` 三個（`upload_controller.dart` 自動合併了）：
  - `backend_provider.dart`：上游的「沒登入就不查資料」加進來，保留我們的 API 重試。
  - `record_page.dart`：帶進「離開頁面時取消導覽計時器」。
  - `leaveRoom()` 保留我們的版本：上游改的是「離開錄影頁時自動離開房間」造成的當機，那個行為是上游更早的 commit 加的，我們沒有，所以不需要這個修正。
  - 登入、註冊頁的「立即註冊」「立即登入」拆成獨立按鈕，回放頁按鈕在窄螢幕改成直排，上傳頁的下拉選單文字不再溢出。

決定：☑ 對齊
備註：

---

## U14. 導覽在沒有紀錄時顯示佔位卡片

- **commit**：`f48db3c`
- **內容**：選手還沒有任何紀錄時，回放頁的導覽改成顯示佔位卡片，不會卡住。
- **改到的檔案**：只有 `playback_provider.dart` 衝突，其他都是回放頁和導覽的小改動。
- **後端**：不用。
- **對齊結果（12/8）**：cherry-pick 進 `feat/upstream-batch1`，衝突只是兩邊都在 `playback_provider.dart` 結尾新增一個 provider，兩個都保留。

決定：☑ 對齊
備註：

---

## U15. 手機可收起鍵盤

- **commit**：`41cfdd4`
- **內容**：在原生手機 App 上點空白處可以收起鍵盤。新增 `widget/keyboard_dismiss_wrapper.dart`，並在 `main.dart` 包一層。
- **改到的檔案**：幾乎都是新增，另外在 `main.dart` 包一層。
- **後端**：不用。
- **對齊結果（12/8）**：cherry-pick 進 `feat/upstream-batch1`，只有翻譯字串衝突。iOS、Android App 鍵盤上方會多一條「完成」工具列；網頁版行為不變。

決定：☑ 對齊
備註：

---

## U16. 版本號 1.0.1+2、iOS／macOS 權限

- **commit**：`1387c24`
- **內容**：版本號改成 1.0.1+2，設定 iOS 和 macOS 的相機等權限，更新 Podfile.lock。
- **改到的檔案**：衝突的是 `ios/Runner/Info.plist`、`pubspec.yaml`
- **後端**：不用。
- **注意**：目前分支為了本機分析，也改過 iOS 設定和 `pubspec.yaml`（依賴本機的 `runner_pose` 套件），要逐行合併。
  - `Info.plist`：U2 已經加了 `UIFileSharingEnabled`、`LSSupportsOpeningDocumentsInPlace`，合併時保留。
  - `pubspec.yaml`：上游還依賴 `lottie` 和 `assets/splash.json`，我們已經移除（見下方套件差異），合併時不要加回來。

- **評估結果（12/8）**：**不對齊。** 這個 commit 是上游作者自己發佈 App 用的設定：Bundle ID 改成 `tw.edu.ncku.catslab.runninganalysis.app`、簽章改用他的開發者團隊 `DZ58MPC7C3` 和描述檔 "Hsuan"、App 名稱 "Running Analysis"、版本號 1.0.1+2、允許所有網站用 http、macOS 版關閉沙盒。
  - 正式使用的是網站版 `https://catslab.ee.ncku.edu.tw/long_jump_analysis/`，這些設定都只影響原生 iOS／macOS App，網站完全用不到。
  - 就算之後要 build iOS App，也不能用他的簽章（沒有他的帳號和描述檔），我們目前只允許 `catslab.ee.ncku.edu.tw` 用 http，比他的設定安全。
  - 唯一相關的是 `ios/Podfile.lock` 會多出 U3 的 `sensors_plus`，在 Mac 上 build 時 `pod install` 會自動補上，到時候再 commit。
  - 相機 60fps 顯示修正改的是 U4 的檔案，跟 U4 一起看。

決定：☑ 不對齊
備註：只影響原生 App。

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
| 跳遠載入動畫（網頁和 App 開啟畫面） | `web/index.html`、`feature/splash/long_jump_splash_animation.dart` |
| 錄影時預先分配的場次 ID（U2 的後端做法） | `record/record_controller.dart`、後端 `routes/upload.py`、`routes/record.py` |
| 所有相機在伺服器排定的同一刻開錄和停錄（對時、倒數、各台回報晚了幾毫秒；12/8 上線） | `record/sync/clock_sync.dart`、`record/record_controller.dart`、`record/widget/record_camera_view.dart`、後端 `routes/record.py` |
| 斷線自動接回（心跳、自動重連回原房間和相機位置、房間保留 5 分鐘）、停錄先等開錄完成、回報沒有影片的原因、房間事件紀錄加時間（12/8 上線） | `record/record_controller.dart`、`record/sync/in_flight_task.dart`、`record/widget/reconnecting_banner.dart`、`record/widget/record_camera_view.dart`、後端 `routes/record.py` |
| 斷線自動接回第二段：連回來補上錯過的停止、房主斷線時按的停止會補送、補送「全部上傳完成」（3 分鐘內）、中途加入的手機這一趟不錄（藍灰橫條）、少相機的那一趟提醒房主不會自動分析且大家直接回到可錄狀態、伺服器重開後房主用原房號重建、App 閃退後房主 1 小時內回原房間（只限 App）（12/8 上線） | `record/record_controller.dart`、`record/last_host_room_store.dart`、`record/widget/sitting_out_banner.dart`、`record/widget/record_camera_view.dart`、後端 `routes/record.py` |
| 房主看各相機畫面（每 10 秒截預覽、附水平儀角度）、相機被撞歪或移動 5° 以上通知房主（12/8 上線，取自 fitness 12/8 版） | `record/widget/camera_preview_grid.dart`、`record/camera_snapshot/`、`record/level/level_shift_monitor.dart`、`record/widget/record_camera_view.dart`、後端 `routes/record.py` |
| 手機剩餘空間提醒（錄影手機每分鐘回報剩餘空間，低於 2 GB 橘字、低於 500 MB 紅字並提醒房主和那台手機；只有 App 會回報，網頁版不回報；12/8 上線，取自 fitness 12/8 版；**12/16 起 App 不再回報，只在自己的手機上顯示和提醒**，因為 Apple 規定這個數字不能傳出手機） | `record/storage/`、`record/record_controller.dart`、`record/record_page.dart`、`ios/Runner/AppDelegate.swift`、`android/.../MainActivity.kt`、後端 `routes/record.py` |
| 房主離開 10 分鐘自動停錄（錄影中房主不在滿 10 分鐘，伺服器每 15 秒檢查並代為送出同步停止，附原因 masterLost；相機和回來的房主會看到提醒；舊版 App 也會停，只是沒有提醒文字；12/8 上線，取自 fitness 12/8 版） | `record/record_controller.dart`、`record/record_page.dart`、後端 `routes/record.py`、`main.py` |
| 房間閒置 1 小時自動關閉（加入、錄影、上傳、標錨點、調 FPS 等有人操作才算有在用；心跳、對時、剩餘空間、預覽畫面不算），每台手機收到通知後離開；12/10 上線 | `record/record_controller.dart`、`record/record_page.dart`、後端 `routes/record.py` |
| 手機名字（房主在成員名單靠名字認手機；只帶相機編號的重新加入保留原名）、按「離開房間」先確認並列出會失去的東西、伺服器紀錄分得出主動離開和斷線；12/10 上線 | `record/record_controller.dart`、`record/leave_room_warning.dart`、`record/record_page.dart`、後端 `routes/record.py` |
| 錄影頁螢幕不自動關、0.5x／1x／2x 鏡頭預設；12/10 上線 | `record/widget/record_camera_view.dart`、`record/lens/` |
| 沒錄到的相機（開始失敗、停止失敗、沒存進佇列、上傳失敗、錯過整趟）回報房間，房主馬上收到通知，房間不再卡在上傳中，房主另有「不等上傳」按鈕；別趟的「全部上傳完成」不再影響這一趟；12/10 上線 | `record/record_controller.dart`、`record/record_page.dart`、`record/widget/record_camera_view.dart`、後端 `routes/record.py` |
| 錄影中切全螢幕不再重開相機（網頁版錄影中不給切）；換 FPS、換鏡頭等錄完再重開；12/10 上線 | `record/camera_in_use.dart`、`record/widget/record_camera_view.dart` |
| 待上傳佇列的影片放在檔案裡，不再整支留在記憶體；錄影檔移進佇列（不複製），上傳時直接從檔案讀，傳完就刪；寫檔先寫暫存再改名，壞一筆不影響其他筆；12/10 上線（App 要重建） | `record/upload_queue/`、`entities/upload_video_file.dart`、`backend/rest_backend_repo.dart` |
| 斷線的相機跨過換人：連回來時立刻結束上一趟、照上一趟存，這一趟改旁觀；伺服器也把它列為這一趟缺相機；12/10 上線 | `record/record_controller.dart`、後端 `routes/record.py` |
| 缺相機的那一趟可以用已上傳的相機分析（「上傳 → 選擇紀錄」；跳遠一定要有沙坑相機；備註記下缺哪幾台），伺服器 `POST /run_session/{id}/analyze_uploaded`；12/10 上線 | `upload/widget/upload_seperately_view.dart`、`upload/upload_controller.dart`、後端 `routes/upload.py` |
| 不完整的那一趟（缺相機、或錄過頭）和錄影中頁面被關掉時，影片另存一份到手機相簿；存不進去先放 App 的 `pending_photos`，之後自動補存；只有 App（套件 `gal`）；12/10 上線（App 要重建） | `record/photos_backup/`、`record/widget/record_camera_view.dart`、`ios/Runner/Info.plist` |
| 每一趟分析在獨立的子程式跑，超過 5 分鐘就停掉、那一趟標成失敗，後面排隊的繼續（以前卡住會擋住後面全部）；伺服器開機不再預先載入模型；只改後端，12/10 下午上線 | 後端 `utils/analysis_worker.py`、`routes/upload.py` |
| 後端重開時中斷的分析自動重新排隊（最多 3 次）、後端當掉時分析子程式跟著停、失敗原因存起來並在 App 和網頁顯示、失敗的那一趟可以「重新分析」（12/10 13:22 上線）；分析完成但平均速度低於 1 m/s 改成失敗並寫明要檢查錨點或拍法、cron 讓 18000／18001 開機和當掉後自動回來（只改後端，12/10 13:56 上線） | `playback/widget/reanalyze_session_dialog.dart`、`session_actions_view.dart`、`video_player_view.dart`、`runner_history_view.dart`；後端 `utils/analysis_queue.py`、`utils/analysis_worker.py`、`routes/upload.py`、`keep_services_up.sh` |

套件差異：
- 目前分支依賴 `runner_pose`（`path: ../../runner-pose-ondevice/flutter/runner_pose`）、`path_provider`，以及 U2 加的 `web`（網頁版用 IndexedDB）、12/10 加的 `gal`（存相簿）。
- 上游多了 `image`、`date_field`、`tuple`、`expansion_tile_group`、`lottie`。`sensors_plus` 已隨 U3 加進來。
- 目前分支在 `c627029` 刪掉了 4 個沒用到的套件，在 `ab4c504` 刪掉了 `lottie`（載入動畫改用自己畫的）。對齊時，只把實際用到的套件加回來。

---

## 合併前要先處理

1. ~~未 commit 的改動~~：已在 12/7 整理成 commit（`d7e4abf`、`dd821c4`、`9ad3902`、`23effe3`），工作目錄現在是乾淨的。
2. **未 push 的 commit**：前端 27 個（`c627029` 到最新的文件 commit），後端 7 個（`jeter-dev` 到 `45cfc8f`）。
3. **正式網站跑的就是這個分支**（前端 18001、後端 18000）。建議另外開分支做對齊，確認沒問題再合回來（U2 就是這樣做的：先在 `feat/slow-network-queue` 和 18010／18011 測試，再合進來）。

## 建議順序（供參考）

1. ~~先帶不用改後端、衝突少的：U3、U14、U15、U7 的刪除場次、U13~~：12/8 已完成並上線。
2. ~~錄影頁的 U10、U11、U12~~：12/8 已完成並上線。~~U5、U7 的就緒同步~~：12/8 第三批已上線。U4 規格同步 12/8 第四批、U6 第五批已上線。剩下 U9（不建議）。
3. U8 先決定跑道寬用哪種做法。
4. ~~U2~~ 已完成，全螢幕待上傳數量也在 12/8 補上。
5. U1 的跑者聚焦要等後端一起改，最後再做。
