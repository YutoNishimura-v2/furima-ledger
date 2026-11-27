# 第6回 独立レビュー（売上上位の日本向け出品者台帳パターン比較評価）

**総合評価: 6 / 10（59 / 100・7軸合計 41 / 70）** ← 第5回: **5 / 10（50 / 100・7軸合計 35 / 70）**

第5回修正コミット `a81711b6`（`land/main` 取り込み先 `a9f2c9d8`、両コミット間のツリー差分なし）により、売却入力の主要項目展開・配送プリセット追加・ホーム期間見出しと前期間比・重複カード解消・年別売却済みCSV・購入ボタン強調は前進した。しかし、**日本の売上上位の出品者台帳アプリ（評価 4.6 / 8,481 件、旧 ¥480/月・Plus ¥980/月・¥9,800/年）** の強みである「1画面で迷わず売却可否と利益を判断できる操作感」「2〜7日目の出品・発送・リマインド継続」「課金・ストア提出素材の完成度」にはなお明確な差がある。

> [!NOTE]
> - ベース確認: 第5回修正コミット `a81711b6`（`refs/heads/task/mwy1ic0rd9a5`）は `land/main` の `a9f2c9d8` として同一ツリー内容で取り込み済み（`git diff --stat a81711b6 HEAD` は空）。
> - CI の iOS スクリーンショット撮影は GitHub Actions ワークフロー承認待ちのため未生成であり、iOS ビルド・実機/シミュレータ実行は未実施である。本レビューは SwiftUI ソース・デモデータ（`ScreenshotDemo.swift`）・App Store メタデータ・`Subscriptions.storekit` の読解に基づき、視覚・レイアウト・操作感・VoiceOver 実動作に関する判定はすべて **推測** と明記する。

---

## 7軸評価（第5回 → 第6回）

| 評価軸 | 第5回 | 第6回 | 比較パターンとの対比と根拠（ソース箇所） |
| --- | --- | --- | --- |
| 1. 初回1分（最初の有用な答えまでのタップ数） | 5 / 10 | **6 / 10** | `商品名`・`仕入れ値（円）`・`配送方法` が `DisclosureGroup` 外へ出て空状態からの導線も明確だが（`Editors.swift:318-354`、`HomeView.swift:79-88`）、クイック売却時の `販売先` が依然 `DisclosureGroup` 内に隠れ（`Editors.swift:376-384`）、メルカリの端数あり売価では `実際の手数料` か `参考値` トグル操作を要する（`Ledger.swift:128`、`Editors.swift:241-246, 345-354`）。 |
| 2. ホームの明瞭さ（利益最優先・不要情報の排除） | 6 / 10 | **7 / 10** | 対象月・年見出し（`11月の利益` 等）、前期間比、売上、利益率、総費用カード整理、履歴10件上限が実装された（`HomeView.swift:44-65, 114-121, 178-190`）。一方、1セクション内に見出し＋複数指標＋4費用行＋3小カードが同居し UI-RULES C1 に抵触（**推測**）、履歴行は `spokenProfit` の `"プラス..."` 文言をそのまま画面表示している（`HomeView.swift:238`）。 |
| 3. メイン画面・売却入力（1画面での売却判断・自動入力） | 4 / 10 | **6 / 10** | 比較パターンは「1画面で売却判断が完結」する。本アプリは国内定額5配送・前回送料と `ShippingMethod` 同期・概算トグルが整ったが（`Ledger.swift:34-63, 134-136`、`Editors.swift:364-370, 507-521`）、`利益` プレビューが `Form` 最下部の折りたたみ内にあり入力中に見えず（`Editors.swift:395-407`、**推測**）、`販売先` と `梱包費` も折りたたみ内、旧 `.small`/`.parcel` が実配送より先頭に並ぶ（`Ledger.swift:34-35`）。 |
| 4. 購入画面（課金内容・価格表示・試用・復元・一言価値） | 5 / 10 | **6 / 10** | 1行の価値訴求・年額の月額換算・`.borderedProminent` 全幅CTA・自動更新条件・復元は揃った（`PaywallView.swift:32-65, 98-102, 126-141`）。ただし本番価格は依然 `未確定`（`release-checklist-detail.md:14-15`）、`yearlySavingsText` が計算した月額換算額に `priceNote`（`（仮の値）`）を付け忘れており（`PaywallView.swift:126-141`）、比較表や割引率 `%` 表示もなく素の `Form` のまま（**推測**）。 |
| 5. 2〜7日目の継続性（在庫・売れ残り・通知・確定申告CSV） | 4 / 10 | **5 / 10** | 年選択連動の「売却済みのみCSV」と12か月明細テーブルが追加された（`YearView.swift:96-134`）。しかし第5回で見送られた在庫一覧の `出品価格`／販売先表示欠落、発送・評価待ちステータス不在、ローカル通知リマインダー不在がすべて未解決のまま（`HomeView.swift:353-358`、`Ledger.swift:17-31`）。 |
| 6. ストア提出準備（掲載文・スクショ見出し・実績・アイコン） | 4 / 10 | **4 / 10** | 掲載文に `梱包費`・`利益率`・`前月・前年` は追記されたが（`description.ja.md:5`）、比較パターンの「ストア画像での実績訴求」に対しスクショ見出し文そのものが未作成、検索キーワードは `31 / 100` 文字しか使わず（`metadata.ja.json:4`）、`ScreenshotTests.swift:111` は `"仮の値"` に依存し、アイコン3案も未採用・`AppIcon` 未配線（`candidates.md:1-11`、`project.yml:25-46`）。 |
| 7. アクセシビリティ（Dynamic Type・VoiceOver・コントラスト） | 7 / 10 | **7 / 10** | 符号付き読み上げ・グラフ値読み上げ・商品行 `AnyLayout` 縦積み・44pt 以上の主ボタンは維持されている（`HomeView.swift:28-30, 127`、`FurimaLedgerApp.swift:196-199`、`YearView.swift:78-79`）。一方、`ProfitAmount` の `.minimumScaleFactor(0.25)`（`FurimaLedgerApp.swift:211`）、AX サイズで横並びのままの `売上＋利益率` 行と `BreakdownRow`（`HomeView.swift:53, 477`）、`SummaryMetricCard` の `.lineLimit(1)`（`HomeView.swift:507, 513`）、`NumberField` のラベル重複懸念（`Editors.swift:632-639`）が未修正（すべて **推測**）。 |
| **総合評価** | **5 / 10（50 / 100）** | **6 / 10（59 / 100）** | **7軸合計 35 / 70 → 41 / 70**。基礎計算と第5回上位修正は入ったが、1画面入力・D2-7継続・課金/ストア仕上げで依然見劣りする。 |

---

## 第5回「既知の問題」3件への判定

1. **本番サブスク価格が未確定で StoreKit に `ローカル試験用` ラベルが付いている件（全表示価格の `仮` / 試験表記チェック）**
   - **判定: ギャップあり（下記ギャップ1に含む）**
   - **理由**: `PaywallView.swift:95, 173, 177` の単価表示と更新条件、`README.md:39`、`docs/release-checklist.md:6`、`Subscriptions.storekit:34, 60`（`referenceName`）には `（仮の値）`／`（仮）`／`（ローカル試験用）` がある。しかし **`PaywallView.swift:126-141` の `yearlySavingsText` が計算・表示する月額換算価格（例: `月あたり約¥400`）には `priceNote`（`（仮の値）`）が付いていない**。また `Subscriptions.storekit:27-28, 53-54`（`displayName` / `description`）には試験表記がなく、`project.yml:90-93` の `test` スキームには `FURIMA_LOCAL_STOREKIT: "1"` が未設定のため（`UITests/ScreenshotTests.swift:104-106` は `--screenshot-paywall` 経由の `isDemo` のみに依存）、通常のローカル StoreKit 試験起動時にテストスキームでは `priceNote` が落ちる恐れがある。
2. **第5回 `docs/critic-r5.md` の対応欄で「次回」「見送り」とされたストア素材・在庫/リマインダー動線・アクセシビリティ項目**
   - **判定: いずれもギャップあり（それぞれギャップ1・ギャップ3・ギャップ6として記載）**
   - **理由**: ストア素材（`metadata.ja.json` キーワード余白・スクショ見出し・アイコン未選択・`LEGAL_PAGES_BASE_URL` 未設定）はストア転換と提出可否に直結し、在庫行価格・発送/評価待ち・通知リマインダーは2〜7日目定着と30件上限到達による課金発生に直結するため、見送り状態のままでは比較パターンに勝てない。アクセシビリティ項目も未着手のままソース上の縮小・切れリスクが残存している（**推測**）。
3. **Swift 検査がソース検査のみで、iOS ビルドを一度も通していない件**
   - **判定: 環境・検証上の未確認事項（個別コードバグではなくリリース前ブロッカー）**
   - **理由**: Windows 作業環境および GitHub Actions ワークフロー承認待ちにより `xcodegen generate` / `xcodebuild` / `ScreenshotTests` が未実行のため、コンパイル整合・実画面の切れ・明暗コントラスト・VoiceOver 読み上げ順・StoreKit 実挙動が機械保証されていない。したがって本評価の視覚判定はすべて **推測** 扱いとし、ギャップとは別にリリース前必須検証として扱う。

---

## 比較パターンに対するギャップ一覧（全6件・売上インパクト上位3件を順位付け）

### 【売上影響 第1位・最大】ギャップ1: 本番価格未確定・年額月額換算の`仮`表示漏れと App Store 提出素材の未完成

- **対象シーン**: 購入画面（`PaywallView`）・App Store 掲載・アイコン・審査提出
- **比較パターンとの差**: 比較パターンは確定価格（¥480/月・Plus ¥980/月・¥9,800/年）とストア画像内の実績数値で価値を訴求している。本アプリは本番価格が `未確定` のまま、年額の月額換算価格に `（仮の値）` が抜け、検索キーワードも 31/100 文字と 69 文字分を捨てており、スクショ見出し文・実績/機能訴求コピー・採用アイコン・法務公開 URL の既定値も揃っていない。
- **該当箇所（`file:line`）**:
  - `Sources/FurimaLedger/PaywallView.swift:98-102, 126-141, 148-153`（`yearlySavingsText` に `priceNote` なし、`priceNote` の適用条件が `#if DEBUG` かつ `isDemo || FURIMA_LOCAL_STOREKIT == "1"` 限定）
  - `Subscriptions.storekit:20, 27-28, 34, 41, 53-54, 60`（`480`/`4800` の試験価格、`displayName`/`description` に試験表記なし）
  - `docs/release-checklist.md:6`・`docs/release-checklist-detail.md:14-15`（価格 `未確定`）
  - `docs/app-store/metadata.ja.json:4`（`searchTerms` が `"売上,手数料,送料,仕入れ,出品,原価,収支,物販,集計,帳簿"` の 31/100 文字）
  - `UITests/ScreenshotTests.swift:111`（`renewal.label.contains("仮の値")` に依存）
  - `docs/icon/candidates.md:1-11`（`a.svg`/`b.svg`/`c.svg` 未選定）
  - `project.yml:25-46, 90-93`・`Config/App-Info.plist:7-8`（`AppIcon` リソース未登録、`LEGAL_PAGES_BASE_URL` の既定値未設定、`test` スキームに `FURIMA_LOCAL_STOREKIT` なし）
- **機械検証できる合格条件**:
  - **仮価格フェーズの Node ソース検査（`checks/screenshot-demo.test.mjs`）**: `PaywallView.swift` の `yearlySavingsText` 返却文字列が `priceNote` を含むこと（例: `月あたり約\(formatted)\(priceNote)`）。
  - **リリース準備フェーズの Node ソース検査（`checks/app-store.test.mjs`）**:
    1. `docs/app-store/metadata.ja.json` の `searchTerms` 文字数が `80...100` 文字であること。
    2. `docs/app-store/screenshots.ja.md` が存在し、5枚以上のスクショ見出しと訴求コピーを持つこと。
    3. `Subscriptions.storekit` に `試験用` / `仮` が含まれず、`docs/release-checklist-detail.md` の日本の価格欄が `未確定` でないこと。
    4. `UITests/ScreenshotTests.swift` が `"仮の値"` をアサートしないこと。
    5. `project.yml` が `AppIcon`（または `Assets.xcassets`）と `LEGAL_PAGES_BASE_URL` の設定を含むこと。

### 【売上影響 第2位・高】ギャップ2: メイン売却画面が「1画面で即判断」になっておらず、利益プレビューと販売先選択が分断されている

- **対象シーン**: メイン画面・売却入力（`SaleEditor`）
- **比較パターンとの差**: 比較パターンは 1 画面上で入力と同時に売却可否・利益を即座に判断できる。本アプリは第5回修正で `商品名`・`仕入れ値`・`配送方法` を表に出したものの、**結果である `利益` プレビューが `Form` 最下部の折りたたみ内に残置**され（**推測**）、クイック売却時の `販売先` 変更と `梱包費` 入力も別 `DisclosureGroup` に隠れている。さらに配送選択肢の先頭に旧仕様の `小型配送`（200円）・`宅配便`（800円）が並び（`Ledger.swift:34-35`）、ラクマは `rate: nil` のため概算トグルすら出ず、登録済み在庫の売却時は `仕入れ値` と `販売先` を売却画面で直せない。
- **該当箇所（`file:line`）**:
  - `Sources/FurimaLedger/Editors.swift:318-363`（主要入力欄だけで 6〜8 行あり、ソフトキーボード表示時に最下部が隠れる懸念 **推測**）
  - `Sources/FurimaLedger/Editors.swift:376-394`（`item == nil` 時の `Picker("販売先")` と `YenField("梱包費（任意・円）")` が `DisclosureGroup` 内）
  - `Sources/FurimaLedger/Editors.swift:325-327, 377`（`item != nil` 時に `仕入れ値` が編集不可、`販売先` も変更不可）
  - `Sources/FurimaLedger/Editors.swift:395-407`（`ProfitAmount(title: "利益", amount: sale.profit)` がフォーム末尾）
  - `Sources/LedgerDomain/Ledger.swift:34-35, 129`（`ShippingMethod.allCases` の先頭が `.small`/`.parcel`、`.rakuma` の `rate` が `nil`）
- **機械検証できる合格条件**:
  - **純粋関数テスト（`checks/ledger.test.mjs`）**: `ShippingMethod`（または販売先別配送リスト helper）が実在国内配送プリセット（`nekopos` 等5種）をレガシー `.small`/`.parcel` より優先順で返すこと。
  - **Node ソース検査（`checks/screenshot-demo.test.mjs`）**: `SaleEditor` 内で `ProfitAmount(title: "利益"` が最初の `DisclosureGroup(` より前（または画面上部セクション/`safeAreaInset`）に配置され、`Picker("販売先"` が `DisclosureGroup` 外にあり、在庫からの売却時にも `仕入れ値` 編集が許可されていること。

### 【売上影響 第3位・高】ギャップ3: 2〜7日目定着と課金トリガーを支える在庫価格・発送/評価待ち・リマインダーの不在

- **対象シーン**: 在庫管理・取引進行・通知リマインダー（`InventoryView`、`ItemStatus`、通知設定）
- **比較パターンとの差**: 比較パターンは出品中〜発送準備〜評価待ちまで日々の進行を追い、値下げや見直しを促すことで毎日開く理由を作り、結果として無料上限から課金へ繋がる。本アプリは在庫行に `出品価格` と `販売先` が出ず、発送・評価待ちステータスもローカル通知リマインダーも存在しないため、初回記録後にアプリを再起動する動機が弱い。
- **該当箇所（`file:line`）**:
  - `Sources/FurimaLedger/HomeView.swift:353-358`（`InventoryView` 行が `item.name` と `在庫N日` のみ表示し `item.listingPrice`・販売先を表示しない）
  - `Sources/LedgerDomain/Ledger.swift:17-31`（`ItemStatus` が `inStock, listed, sold, cancelled, returned` のみ）
  - `Sources/FurimaLedger/` 全体（`UserNotifications` / `UNUserNotificationCenter` の実装が 0 件）
- **機械検証できる合格条件**:
  - **純粋関数テスト（`checks/ledger.test.mjs`）**: `ItemStatus` に発送待ち・評価待ち等の進行状態を追加した場合でも、無料枠30件の `isActive` カウントと月次/年次・CSV 売却済み集計境界が仕様どおりに判定されること。
  - **Node ソース検査（`checks/screenshot-demo.test.mjs`）**: `InventoryView` 行が `item.listingPrice` と `defaults.marketplaceTitle(for: item.marketplaceKey)` を描画し、`Sources/FurimaLedger/` に `UNUserNotificationCenter` の許可・スケジュール導線が存在すること。

### 【売上影響 中】ギャップ4: ホーム画面の表示情報過多・読み上げ用文言の直書き・`expenses` 定義のねじれ

- **対象シーン**: ホーム画面（`HomeView`）・年間集計（`YearView`）
- **比較パターンとの差**: 比較パターンは「期間の利益」を最優先にすっきり見せる。本アプリも「今月の利益」を先頭に置いたが、1つのリストセクション内に `ProfitAmount`＋前期間比＋売上＋利益率＋月/年トグル＋4費用行＋3小カード（各3行）＋売却ボタンを詰め込みすぎている（**推測**）。また、履歴行に VoiceOver 用の `"プラス1,460円"` をそのまま画面表示しており、`YearView` の `"費用"` と `HomeView` の `"総費用"` で同じ言葉の指す範囲（仕入れ値を含むか否か）がコード上でねじれている。
- **該当箇所（`file:line`）**:
  - `Sources/FurimaLedger/HomeView.swift:43-66, 91-122, 494-522`（ホーム先頭セクションに 4 費用行と 3 行構成の小カード 3 枚を展開）
  - `Sources/FurimaLedger/HomeView.swift:238`（`Text(spokenProfit(sale.profit))` を視覚テキストとして使用）
  - `Sources/LedgerDomain/Ledger.swift:416, 473`・`Sources/FurimaLedger/YearView.swift:97, 103`・`Sources/FurimaLedger/HomeView.swift:115-116`（`Totals.expenses` は `cost` 込み、`PeriodTotals.expenses` は `cost` 抜きで、`YearView:103` は `cost` 込みを `"費用"` と表記し、かつ月別明細 `DisclosureGroup` が初期閉鎖）
- **機械検証できる合格条件**:
  - **純粋関数テスト（`checks/ledger.test.mjs`）**: `Totals` と `PeriodTotals` で「仕入れ＋経費の総費用」と「仕入れを除く経費」のプロパティ名を統一すること。
  - **Node ソース検査（`checks/screenshot-demo.test.mjs`）**: `HomeView.swift` の `itemLabel` が視覚用の `Text(` に `spokenProfit(` を使わず（`.accessibilityLabel` のみで使用）、`YearView.swift` の月別明細が `"総費用"`（または `仕入れ値` と `経費` を分離）で表記されていること。

### 【売上影響 中】ギャップ5: Paywall の比較訴求不足と、デモデータ（`ScreenshotDemo`）のラクマ料率乖離

- **対象シーン**: 購入画面（`PaywallView`）・デモ/ストアスクショデータ（`ScreenshotDemo`）
- **比較パターンとの差**: 比較パターンは無料と有料の差をひと目で比較できる。本アプリの Paywall は短い箇条書きのみで、無料プランとプロプランの対比表や年額の割引率（例: `○%お得`）がない。さらにストア画像生成用の `ScreenshotDemo.seed` が、公式料率未確定のラクマ（`FeeRule.official[.rakuma].rate == nil`）に対しても一律 `1_000`（10%）を流し込んでおり、実際のアプリ挙動と異なるデモ状態を生成している。
- **該当箇所（`file:line`）**:
  - `Sources/FurimaLedger/PaywallView.swift:27-44, 137-140`（無料・プロ比較表なし、割引率 `%` 表示なし）
  - `Sources/FurimaLedger/ScreenshotDemo.swift:51`（`let fixtureRate = marketplace == .yahoo ? 500 : 1_000`）
  - `Sources/LedgerDomain/Ledger.swift:129`（`.rakuma` は `rate: nil, rounding: .unconfirmed`）
- **機械検証できる合格条件**:
  - **Node ソース検査（`checks/screenshot-demo.test.mjs`）**: `PaywallView.swift` に無料枠とプロ特典の比較項目および年額割引率（`%`）の算出表示があり、`ScreenshotDemo.swift` がラクマに固定 10% を直書きせず `FeeRule.official`（または `actualFee` 明示）と整合していること。

### 【売上影響 低〜中】ギャップ6: アクセシビリティ（AX 文字サイズ時の極小縮小・横並び崩れ・ラベル重複懸念）

- **対象シーン**: 全画面共通（`ProfitAmount`・`HomeView`・`Editors`）
- **比較パターンとの差**: 第5回で「見送り」とされたまま、`ProfitAmount` の 0.25 倍縮小、ホーム内の横並び固定 `HStack`、小カードの 1 行強制、入力欄の二重ラベル読み上げ懸念が残っている（すべて **推測**）。
- **該当箇所（`file:line`）**:
  - `Sources/FurimaLedger/FurimaLedgerApp.swift:211-212`（`.minimumScaleFactor(0.25)` と `.lineLimit(1)` **推測**）
  - `Sources/FurimaLedger/HomeView.swift:53-65`（`売上`＋`marginChipText` が `HStack` 固定 **推測**）
  - `Sources/FurimaLedger/HomeView.swift:477-487`（`BreakdownRow` が `HStack` 固定かつ `share` に `minWidth: 52` **推測**）
  - `Sources/FurimaLedger/HomeView.swift:507-514`（`SummaryMetricCard` の `.lineLimit(1)` と `.minimumScaleFactor(0.7)` **推測**）
  - `Sources/FurimaLedger/Editors.swift:632-639`（`NumberField` が `LabeledContent` と `TextField.accessibilityLabel(title)` を併用 **推測**）
- **機械検証できる合格条件**:
  - **Node ソース検査（`checks/screenshot-demo.test.mjs`）**: `FurimaLedgerApp.swift` に `.minimumScaleFactor(0.25)` が存在せず、`HomeView.swift` の `marginChipText` 行と `BreakdownRow` が `dynamicTypeSize.isAccessibilitySize` による縦積み分岐を持ち、`SummaryMetricCard` が AX サイズで複数行表示を許可し、`NumberField` に冗長な `.accessibilityLabel(title)` がないこと。

---

## UI-RULES チェック（`C:\Users\yuton\workspace\ai-secretary\docs\UI-RULES.md`）

### 適合確認（違反なし）

- **AI 定番装飾の排除（V1）**: 紺のグラデーション（`LinearGradient`/`RadialGradient`/`AngularGradient`）、光る線・影（`.shadow`）、チャート用色点の凡例、絵文字の乱用は Swift ソース内に **0 件**。
- **利益の符号・色非依存（G5 相当）**: `ProfitAmount`（`FurimaLedgerApp.swift:208, 214, 217`）は `+`/`-` と赤字色・`spokenProfit` を併用し、色だけに頼っていない。
- **主要操作のタップ領域（P1）**: `HomeView.swift:127`（44pt）、`PaywallView.swift:58, 118`（48pt / 44pt）、`YearView.swift:118, 125`（44pt）を確保している。

### 違反・懸念箇所一覧（`file:line`）

| ルール | 該当箇所（`file:line`） | 内容（視覚・描画判定は **推測**） |
| --- | --- | --- |
| **C1（カードは「見出し＋大事な数字1つ」、内訳はタップ内、40字以内）** | `Sources/FurimaLedger/HomeView.swift:43-66` | 先頭カード内に「利益額」「前期間比」「売上」「利益率チップ」の4要素が常時展開され、「見出し＋数字1つ」を超えている（**推測**）。 |
| **C1（内訳はタップ内へ）** | `Sources/FurimaLedger/HomeView.swift:91-96` | 4件の `BreakdownRow`（仕入れ・送料・手数料・梱包の金額＋割合）が `DisclosureGroup` に畳まれずホーム表面に常時展開されている（注: 第4回ベンチマーク `docs/benchmark.md:8` の要件とトレードオフ関係。**推測**）。 |
| **C1（カードは「見出し＋大事な数字1つ」）** | `Sources/FurimaLedger/HomeView.swift:99-122, 494-522` | `SummaryMetricCard` 3枚（件数・平均利益・総費用）がそれぞれ「見出し＋値＋前期間比」の3要素を常時表示している（**推測**）。 |
| **C1 / V1（読みやすさ・文体）** | `Sources/FurimaLedger/HomeView.swift:238` | `itemLabel` 内の視覚表示 `Text(spokenProfit(sale.profit))` が通貨表記 `+¥1,460` ではなく読み上げ文言 `プラス1,460円` を画面に描画している（**推測**）。 |
| **V2（文字切れ・縮小ゼロ）** | `Sources/FurimaLedger/FurimaLedgerApp.swift:211-212` | `ProfitAmount` の `.minimumScaleFactor(0.25)`＋`.lineLimit(1)` により、大きな桁数・AX サイズ時に極端に縮小される懸念（**推測**）。 |
| **V2（AX 時の切れ・重なりゼロ）** | `Sources/FurimaLedger/HomeView.swift:53-65, 477-487, 504-515` | `売上＋利益率` の `HStack`、`BreakdownRow` の `HStack`、`SummaryMetricCard` の `.lineLimit(1)` が AX 文字サイズで切れる・潰れる懸念（**推測**）。 |
| **P5 / 仮価格明記** | `Sources/FurimaLedger/PaywallView.swift:126-141`、`Subscriptions.storekit:27-28, 53-54` | `yearlySavingsText` が計算した月額換算額に `priceNote`（`（仮の値）`）を付けず、`Subscriptions.storekit` の `displayName`/`description` にも試験表記がない。 |
| **W1 / W2（実物比較・アイコン選定）** | `docs/icon/candidates.md:1-11`、`project.yml:25-46`、`UITests/ScreenshotTests.swift:65-113` | アプリアイコン3案が未選定のまま `AppIcon` 未配線、CI スクリーンショット未取得のため比較対象との実画像比較が未完了（**推測**）。 |

## 対応

| 順位 | 状況 | 根拠 |
| --- | --- | --- |
| 1. 仮価格の表示 | 直した | 購入画面の各プラン、年額の月額換算、請求・更新条件に「仮」を表示。金額は従来どおり。ローカル購入シートの商品名と説明も試験向けに表示。 `Sources/FurimaLedger/PaywallView.swift:95`、`Sources/FurimaLedger/PaywallView.swift:126`、`Sources/FurimaLedger/PaywallView.swift:149`、`Subscriptions.storekit:27`、`checks/screenshot-demo.test.mjs:276` |
| 1. ストアの文案と撮影条件 | 直した | 検索キーワード95文字、画像6枚分の見出しとコピー。撮影テストは自動更新の文言を確認。 `docs/app-store/metadata.ja.json:4`、`docs/app-store/screenshots.ja.md:5`、`UITests/ScreenshotTests.swift:113`、`checks/screenshot-demo.test.mjs:286` |
| 1. 本番提出設定 | 見送り | 本人による本番価格とアイコンの決定、および法務ページの公開URLの確定が必要。StoreKitの試験用・仮表示は現段階で必要。画像の撮影と提出ビルドの検証はXcode環境で行う。 |
| 2. 売却入力 | 直した | 利益を画面上部に固定し、販売先・仕入れ値・梱包費を主要入力欄に配置。在庫からの売却でも販売先と仕入れ値を修正可能。国内配送5種を旧プリセットより先に表示。 `Sources/FurimaLedger/Editors.swift:332`、`Sources/FurimaLedger/Editors.swift:436`、`Sources/LedgerDomain/Ledger.swift:40`、`checks/screenshot-demo.test.mjs:88`、`checks/screenshot-demo.test.mjs:197` |
| 2. 料率未確定の販売先の概算 | 見送り | 根拠となる料率が未確定のため、取引画面の手数料を入力する。 |
| 3. 在庫と取引進行 | 直した | 一覧に出品価格と販売先を表示。発送待ち・評価待ちは無料枠30件に含め、月次・年次集計と売却済みCSVは売却完了から対象にする。在庫画面で24時間後の通知を1件だけ予約・取消できる。 `Sources/LedgerDomain/Ledger.swift:17`、`Sources/FurimaLedger/Editors.swift:132`、`Sources/FurimaLedger/HomeView.swift:364`、`Sources/FurimaLedger/HomeView.swift:420`、`checks/screenshot-demo.test.mjs:342` |
| 4. ホームの情報量・費用の定義 | 次回 | |
| 5. 無料・プロ比較とデモの手数料 | 次回 | |
| 6. 大きな文字サイズと読み上げ | 次回 | |

WindowsではNodeでソースと集計境界を検査。iOSの画面、通知の許可と配信、StoreKitの購入シートはXcode環境での確認が必要。
