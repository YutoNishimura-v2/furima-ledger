# ホーム集計ベンチマーク（第4回）

ホーム画面を「今月の利益」中心・費用内訳（円と売上比）・利益率チップ・月/年切替・前期間比・空状態まで対応した記録。

| 項目 | 状態 | 根拠箇所 |
| --- | --- | --- |
| 1. ホーム先頭を最大の文字「今月の利益」にし、その下に売上を配置 | 既存＋実装済み | 先頭の最大文字表示（`ProfitAmount`・`.largeTitle`）とホーム先頭配置は既存（`Sources/FurimaLedger/FurimaLedgerApp.swift:193-201`、`Sources/FurimaLedger/HomeView.swift:41-44`）。直下の売上表示を追加（`Sources/FurimaLedger/HomeView.swift:46-49`）。 |
| 2. 費用内訳（仕入れ・送料・手数料・梱包）の円額と売上比、利益率チップ（小数第1位、売上0時は「—」） | 実装済み | 純粋関数 `Ledger.periodSummary`・`roundTenthsPercent`・`shareText` と `Sale.packing` を追加（`Sources/LedgerDomain/Ledger.swift:230-296`、`Sources/LedgerDomain/Ledger.swift:334-372`、`Sources/LedgerDomain/Ledger.swift:446-460`）。梱包費入力を `SaleEditor` に追加（`Sources/FurimaLedger/Editors.swift:357-365`）。CSV 書き出しと月次内訳にも梱包費を追加（`Sources/FurimaLedger/YearView.swift:131-148`、`Sources/FurimaLedger/HomeView.swift:423-429`）。内訳行と利益率チップをホームに追加（`Sources/FurimaLedger/HomeView.swift:51-56`、`Sources/FurimaLedger/HomeView.swift:83-89`、`Sources/FurimaLedger/HomeView.swift:452-473`）。 |
| 3. 月・年トグル | 実装済み | `SummaryPeriod` とセグメント切替 `Picker("集計期間", ...)` を追加（`Sources/LedgerDomain/Ledger.swift:394-404`、`Sources/FurimaLedger/HomeView.swift:15`、`Sources/FurimaLedger/HomeView.swift:63-69`）。 |
| 4. 小カードの前期間比（「先月より +1,200円」／「変化なし」） | 実装済み | `Ledger.changeText` を追加（`Sources/LedgerDomain/Ledger.swift:243-249`）。件数・平均利益・経費・純利益の小カードと前期間比を追加（`Sources/FurimaLedger/HomeView.swift:95-116`、`Sources/FurimaLedger/HomeView.swift:475-503`）。 |
| 5. 売上0件時の空状態（1文＋追加ボタン1つ） | 既存＋実装済み | 在庫・月次・年次の空状態案内は既存（`Sources/FurimaLedger/HomeView.swift:320-328`、`Sources/FurimaLedger/HomeView.swift:432-437`、`Sources/FurimaLedger/YearView.swift:90-91`）。ホーム集計の売上0件時の空状態（1文＋追加ボタン1つ）を追加（`Sources/FurimaLedger/HomeView.swift:71-81`）。 |

## 確認範囲

- Node のドメイン計算検査と Swift ソース検査（`checks/ledger.test.mjs`、`checks/screenshot-demo.test.mjs`）でロジック・境界値・丸め・空状態・表示順を確認。
- iOS 実機・シミュレータでの描画および Xcode ビルドは未実施（Windows 作業環境のため）。
