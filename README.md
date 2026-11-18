# 跳遠分析前端（Flutter Web）

讓使用者上傳試跳影片、在第一幀標記沙坑校正點，並查看分析結果（事件時間、犯規、距離、回顧影片）的 Flutter App。對外網址是 `https://catslab.ee.ncku.edu.tw/long_jump_analysis/`。

> 第一次接手請先讀 pipeline repo（`/home/jeter/runner-analysis-pipeline`）的 `docs/HANDOVER.md`，裡面說明三個 repo 的關係、啟動方式與資料位置。

## 啟動（port 18001）

```bash
cd /home/jeter/running-analysis-frontend/running-analysis-frontend
/home/jeter/flutter/bin/flutter run -d web-server --web-hostname=127.0.0.1 --web-port=18001 --release
```

- **Flutter 路徑**：`/home/jeter/flutter/bin/flutter`。
- **後端網址**：在 `lib/utils/api.dart` 設定，預設是 `https://catslab.ee.ncku.edu.tw/long_jump_analysis/api`。要改的話加上 `--dart-define=API_BASE_URL=...`。
- **App 掛載路徑**：`/long_jump_analysis/`，由 `web/index.html` 的 `<base href>` 決定。
- **連線細節**：port、nginx 與 API 端點，請看後端 repo 的 `FRONTEND_BACKEND_CONNECTION.md`。

## 程式結構

| 目錄 | 內容 |
|---|---|
| `lib/feature/upload/` | 上傳流程、沙坑校正點標記（`widget/anchor_point_dialog.dart`） |
| `lib/feature/trial_review/` | 單次試跳結果頁（`widget/long_jump_result_card.dart`） |
| `lib/feature/record/` | 手機錄影 |
| `lib/feature/analysis/`、`playback/` | 分析進度、影片播放 |
| `lib/feature/auth/`、`guide/`、`splash/`、`policy/`、`support/` | 登入、新手導覽、啟動畫面、條款、說明 |
| `lib/backend/` | 後端 API 介面（`rest_backend_repo.dart`，測試時改用 `fake_backend_repo.dart`） |
| `lib/entities/`、`lib/utils/`、`lib/widget/` | 資料模型、API 位址與工具、共用元件 |
| `lib/l10n/` | 多語系字串（`generated/` 由工具產生，不要手動改） |

## 分支與 remote

- **目前使用的分支**：`integrate/f413c3c`，推送到 remote `fork`（`j37724614-lab/running-analysis-frontend-fork`）。
- **原始 repo**：`origin` 和 `upstream`（hsuanya）。
- **根目錄的計畫文件**：`COMPARISON_*.md`、`FIX_LIST_*.md`、`MISSING_FEATURES_*.md`、`FIX_PLAN_*.md` 是 2026-10 整合 `f413c3c` 版本時的紀錄。

## 測試

```bash
/home/jeter/flutter/bin/flutter test
```
