# 同步錄影上傳失敗導致房間卡住：問題分析與修改計畫

- 日期：2026-10-04
- 分支：`integrate/f413c3c`
- 狀態：**修改計畫，尚未實作**
- 影響功能：同步錄影（多台手機一起錄影、錄完自動上傳）

## 摘要

多台手機同步錄影結束後，所有手機會進入「上傳中」，要等收到「全部上傳完成」的通知才會解除。只要有任何一台上傳失敗，或主相機比其他相機慢 30 秒以上，這個通知就永遠不會送出，整個房間會一直卡在「上傳中」，錄影按鈕無法使用，只能所有人離開房間再重新加入。

修改方向：**上傳失敗時通知房間裡的所有手機，並讓房間回到可以錄影的狀態。** 前端和後端都需要修改。

---

## 一、正常流程

以 3 台手機（相機 1、2、3）為例：

1. 主控端按「停止錄影」，3 台手機都進入「上傳中」，錄影按鈕變成灰色。
2. 3 台手機各自把影片上傳到伺服器暫存。
3. 相機編號最小的那台（相機 1）擔任「隊長」，負責在伺服器建立這次的場次，再把場次編號廣播給其他手機。
4. 相機 2、3 收到場次編號後，把自己的影片登記到這個場次。
5. 最後一台登記完成時，伺服器回報「全部上傳完成」，這台手機廣播給所有人。
6. 3 台手機收到後一起回到「就緒」，可以錄下一次。

## 二、問題出在哪裡

問題由三個原因共同造成：

### 原因 1：上傳失敗時，只有自己知道

`lib/feature/record/widget/record_camera_view.dart:322-339`（`_processUpload` 的錯誤處理）

```dart
} catch (e) {
  if (mounted) {
    setState(() {
      _isUploading = false;
      _recordedFile = null;
    });
    toastification.show(
      ...
      description: Text('上傳失敗: $e'),
      ...
    );
  }
}
```

上傳失敗時，只在**失敗的那台手機**上顯示錯誤訊息，沒有通知房間裡的其他手機，也沒有改變房間的狀態。

### 原因 2：只有「全部上傳完成」能解除「上傳中」

`lib/feature/record/record_controller.dart:91-101`

```dart
case RecordMessageType.stopRecording:
  state = state.copyWith(status: RecordStatus.uploading, isAllUploaded: false);
  break;
case RecordMessageType.uploadComplete:
  final isAllUploaded = msg.data['isAllUploaded'] == true;
  state = state.copyWith(
    ...
    status: isAllUploaded ? RecordStatus.ready : state.status,
  );
  break;
```

- 停止錄影後，狀態一律變成 `uploading`（上傳中）。
- 唯一能把狀態改回 `ready`（就緒）的，是收到 `isAllUploaded: true` 的通知。
- 沒有「上傳失敗」的通知，也沒有逾時機制。

在「上傳中」狀態，`lib/feature/record/record_page.dart:753` 會顯示「自動上傳中」，錄影按鈕 `onPressed: null`，無法操作。

### 原因 3：從機只等隊長 30 秒

`lib/feature/record/widget/record_camera_view.dart:265-280`

```dart
String? runSessionId = ref.read(recordControllerProvider).sharedRunSessionId;
if (runSessionId == null) {
  for (var i = 0; i < 60; i++) {          // 60 次 × 0.5 秒 = 30 秒
    ...
    await Future.delayed(const Duration(milliseconds: 500));
    runSessionId = ref.read(recordControllerProvider).sharedRunSessionId;
    if (runSessionId != null) break;
  }
}
if (runSessionId == null) {
  throw Exception('等待主相機建立 Session 超時');
}
```

非隊長的手機最多只等 30 秒。如果隊長上傳的影片比較大、網路比較慢，超過 30 秒才建立場次，其他手機就會放棄。放棄之後進入原因 1 的錯誤處理，同樣沒有通知任何人。

### 後端：只轉發既有的訊息類型

`running-analysis-backend/routes/record.py:145-159`

後端只認得 `stopRecording`、`uploadComplete` 等固定的訊息類型，收到後原樣廣播給房間裡的所有人，目前沒有「上傳失敗」這類訊息。

## 三、會觸發的情境

| 情境 | 過程 | 結果 |
|---|---|---|
| A. 隊長上傳失敗 | 相機 1 網路中斷或發生錯誤（例如 `未指定選手`），沒有建立場次 → 相機 2、3 等 30 秒後放棄 | 3 台都卡在「上傳中」 |
| B. 隊長上傳太慢 | 相機 1 的影片較大，超過 30 秒才建好場次 → 相機 2、3 已經放棄 | 場次湊不齊，3 台都卡住 |
| C. 任一台中途失敗 | 例如相機 3 上傳時網路中斷 → 伺服器湊不齊所有相機的影片 | 沒有人送出「全部完成」，3 台都卡住 |

情境 B 在多台 1080p、高幀率影片同時上傳時特別容易發生。

目前唯一的解法是所有人離開房間，再重新加入。

## 四、問題來源

- 「只有全部完成才解除上傳中」與「從機等 30 秒」的設計，在我們的版本（`f65f518`）和模板（`f413c3c` 中的 `119d25a`）**都一樣**，不是這次合併造成的。
- 原本共同祖先 `6cfc5c2` 的版本收到任何一次 `uploadComplete` 就會回到就緒，不會卡住；但那個版本可能在其他相機還沒傳完時就提早顯示完成。後來改成等全部完成時，沒有一併補上失敗處理。

---

## 五、修改計畫

### 修改後的規則

「上傳中」只會在以下三種情況解除，回到「就緒」：

1. 收到「全部上傳完成」（維持現狀）。
2. **新增**：收到任何一台的「上傳失敗」通知。
3. **新增**：主控端手動按「結束上傳」。

### 前端修改

| # | 檔案 | 修改內容 |
|---|---|---|
| 1 | `lib/feature/record/record_enums.dart` | 新增訊息類型 `uploadFailed`。訊息解析改成遇到不認識的類型就忽略，不要拋出例外（目前第 49 行的 `values.byName` 遇到未知類型會出錯，見第六節） |
| 2 | `lib/feature/record/record_controller.dart` | 新增 `notifyUploadFailed(cameraIndex, reason)`，送出 `uploadFailed`。收到 `uploadFailed` 時，狀態回到 `ready`，並記錄是哪一台、什麼原因，供畫面顯示 |
| 3 | `lib/feature/record/widget/record_camera_view.dart` | `_processUpload` 的 `catch` 除了顯示錯誤，再呼叫 `notifyUploadFailed`，通知房間裡的所有手機 |
| 4 | `lib/feature/record/widget/record_camera_view.dart` | 從機等待場次編號時，不再固定 30 秒：持續等待，直到收到場次編號、收到 `uploadFailed`，或超過較長的安全上限（例如 10 分鐘，可再調整） |
| 5 | `lib/feature/record/record_page.dart` | 主控端在「上傳中」畫面新增「結束上傳」按鈕，按下時送出 `uploadFailed`（原因：主控端手動結束），作為最後的保險 |
| 6 | 畫面提示 | 收到 `uploadFailed` 的手機都顯示「相機 N 上傳失敗，請重新錄影」，讓所有人知道發生什麼事 |

### 後端修改

| 檔案 | 修改內容 |
|---|---|
| `running-analysis-backend/routes/record.py` | 新增處理 `uploadFailed`：收到後廣播給房間裡的所有成員，並把房間狀態設回 `idle`，寫法和現有的 `uploadComplete` 相同，約 6 行 |

### 修改前後比較

| 情境 | 修改前 | 修改後 |
|---|---|---|
| 全部上傳成功 | 回到就緒 | 回到就緒（不變） |
| 隊長上傳失敗 | 所有手機卡在上傳中 | 隊長送出失敗通知，所有手機回到就緒並顯示原因 |
| 隊長上傳較慢（超過 30 秒） | 從機放棄，所有手機卡住 | 從機繼續等待，正常完成 |
| 某台中途失敗 | 所有手機卡住 | 失敗的那台送出通知，所有手機回到就緒 |
| 其他未預期的情況 | 所有手機卡住 | 主控端可按「結束上傳」解除 |

---

## 六、相容性與部署注意事項

1. **舊版 App 收到新訊息可能出錯**：目前前端用 `RecordMessageType.values.byName(...)` 解析訊息類型，遇到不認識的類型會拋出例外。所以這次會一併改成忽略未知類型。但已安裝在手機上的**舊版 App 沒有這個保護**，同一個房間裡如果有舊版 App，收到 `uploadFailed` 時可能出錯。
   - 建議：新版前端和後端一起上線，並請使用者更新 App。
   - 如果需要支援舊版 App 混用，可以改用替代做法：不新增訊息類型，在既有的 `uploadComplete` 訊息裡加一個 `failed: true` 欄位。舊版 App 會忽略這個欄位，不會出錯，但舊版 App 本身仍會卡住。
2. **部署順序**：先部署後端，再部署前端。若前端先上線，後端還不認得 `uploadFailed`，失敗通知不會被轉發，行為和現在一樣（卡住），但不會更糟。

## 七、測試計畫

| 類型 | 測試內容 |
|---|---|
| 單元測試 | `RecordController` 在「上傳中」收到 `uploadFailed` 時，狀態變回 `ready`，並記錄失敗的相機與原因 |
| 單元測試 | 收到不認識的訊息類型時，不拋出例外、狀態不變 |
| 單元測試 | 收到 `isAllUploaded: true` 時，維持原本行為（回到 `ready`） |
| 後端測試 | `routes/record.py` 收到 `uploadFailed` 時，會廣播給房間所有成員，並把房間狀態設為 `idle` |
| 實機測試 | 3 台手機同步錄影，上傳時把隊長的網路關掉：3 台都應回到就緒並顯示失敗訊息 |
| 實機測試 | 隊長錄較長的高畫質影片，讓上傳超過 30 秒：應正常完成，不再卡住 |
| 實機測試 | 主控端在上傳中按「結束上傳」：所有手機回到就緒 |

## 八、不在這次修改範圍內

- **失敗的影片不會自動重傳**：失敗後需要重新錄影。自動重傳需要保留影片檔並追蹤各相機的上傳進度，改動較大，建議之後另外評估。
- **隊長的選擇時機**：目前各手機在自己的影片上傳完後，才決定誰是隊長。如果相機 1 在停止錄影後斷線，可能產生重複的場次。這是另一個獨立問題，會另外處理。
- **伺服器上的暫存影片**：隊長失敗時，其他手機已上傳的暫存影片不會被登記到任何場次。是否需要清理，要看後端暫存檔的清理機制。
