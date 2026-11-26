# 第5回 独立レビュー（reference app 比較評価）

**総合評価: 5 / 10（50 / 100）** — 現状のままでは reference app（評価 4.6・8,481件・月額 ¥480／Plus 月額 ¥980・年額 ¥9,800）と同水準の課金対価として日本国内のフリマ出品者が継続課金する水準には届いていない。

第4回（コミット `4dd64d58`、参照記録 `docs/benchmark.md`）でホームの利益最優先表示、費用内訳（円・比率）、利益率チップ、月／年トグル、前期間比、梱包費、空状態が整った一方、**初回・日常の売却入力速度（手数料・配送の自動入力不足と主要欄の折りたたみ）**、**2〜7日目の継続機能（リマインダー不在、在庫一覧の価格欠落、確定申告向け年別CSV未対応）**、**課金・ストア準備（仮価格・スクショ見出し欠落・アイコン未確定）** で reference app に明確に負けている。

> [!NOTE]
> 本評価は `Sources/`・`docs/`・`Subscriptions.storekit`・`UITests/`・`project.yml` のソース読解に基づく。実機・iOS シミュレータ描画・レイアウト・コントラスト・VoiceOver 挙動に関する視覚／操作判定はすべて **推測** と明記する。

---

## 7軸評価（各 1〜10 点）

| 評価軸 | 点数 | 1行理由（ソース根拠） |
| --- | --- | --- |
| 1. 初回1分（インストール〜最初の売却・利益記録） | **5 / 10** | 空状態から最短4タップ・2欄（商品名＋売価）で登録できるが、`仕入れ値（円）` と `配送方法` が折りたたみ内（`Editors.swift:328-357`）に隠れ、実額手数料発生時に `商品名` が入力途中でも折りたたみ内へ消える（`Editors.swift:247, 304, 330`）。 |
| 2. ホームの明瞭さ（利益最優先・不要情報の排除） | **6 / 10** | 利益・売上・利益率・月／年切替・4費用内訳が最上部に並んだが（`HomeView.swift:40-116`）、上部の `今月の利益` と小カード `純利益` が同額を重複表示し、`取引履歴` が件数上限なしでホームに全件展開される（`HomeView.swift:171-186`）。 |
| 3. 売却入力の速さ（販売先・配送ごとの自動入力・連続入力） | **4 / 10** | 連続入力と前回送料ボタンはあるが（`Editors.swift:317-322, 375`）、Yahoo!フリマ・ラクマ・10円単位以外のメルカリで手数料が毎回手計算必須となり（`Ledger.swift:88-98, 114-119`）、配送も汎用3種のみで前回送料使用時は `送料なし` として保存される（`Editors.swift:201, 459`）。 |
| 4. 購入画面（課金内容・価格表示・試用・復元・一言価値） | **5 / 10** | 文脈別の見出し・14日無料体験判定・自動更新条件・復元は揃うが（`PaywallView.swift:28-65, 135-145`）、価格が `480`/`4800` の `（仮の値）` のままで（`Subscriptions.storekit:20, 41`）、年額の月額換算・割引訴求・一言価値がなく購入ボタンも素の行ボタン（**推測**）。 |
| 5. 2〜7日目の継続性（在庫・売れ残り・通知・確定申告CSV） | **4 / 10** | 在庫名検索・30日超フィルター・直接売却導線はあるが（`HomeView.swift:296-362`）、在庫行に `出品価格` が見えず、リマインダー／発送・評価待ち管理が一切なく、CSV も年・売却済みで絞れず全期間の在庫・取消分まで混在出力される（`YearView.swift:114, 124-150`）。 |
| 6. ストア提出準備（掲載文・スクショ見出し・審査メモ） | **4 / 10** | 審査メモとプライバシー回答は具体的だが（`review-notes.ja.md:1-9`）、App Store 用スクショ見出し文が未作成、`ScreenshotTests` が `仮の値` 表示を撮影し（`ScreenshotTests.swift:111`）、キーワードは 32/100 文字しか使わず（`metadata.ja.json:4`）、アイコンも3案のまま未採用（`candidates.md:1-11`）。 |
| 7. アクセシビリティ（Dynamic Type・VoiceOver・コントラスト） | **7 / 10** | 項目行・2列カードの AX サイズ縦積みや符号付き読み上げ・グラフ値読み上げは優秀だが（`HomeView.swift:25-27, 91-94`、`FurimaLedgerApp.swift:188-209`）、`売上＋利益率` 行と `BreakdownRow` が AX サイズで横並びのままで縮小率 `0.25` による極小化リスクがある（**推測**、`HomeView.swift:45-57, 452-473`）。 |

**総合評価: 5 / 10（50 / 100）** — 指標集計の土台は第4回で整ったが、reference app の強みである「毎日の記帳の手間のなさ」と「継続・確定申告・購入導線の完成度」にまだ大きな差がある。

---

## reference app に負けている点の修正案（売上インパクト順）

### 1. 【最優先・売上影響 最大】売却入力の手数料目安・実配送プリセットの自動入力と、商品名／仕入れ値の常時表示

- **対象箇所**:
  - `Sources/LedgerDomain/Ledger.swift:33-52`（`ShippingMethod` が `.small` 200／`.parcel` 800／`.none` 0 の仮値3種のみ）
  - `Sources/LedgerDomain/Ledger.swift:88-98`・`:114-119`（`FeeRounding.actualOnly` と `.unconfirmed` の端数あり売価で `fee` が `nil` になり手入力を強制）
  - `Sources/FurimaLedger/Editors.swift:236-248`（`requiresActualFee` と `nameInDetails`）
  - `Sources/FurimaLedger/Editors.swift:303-358`（`nameInDetails` で `商品名` が折りたたみへ移動し、`仕入れ値（円）` と `Picker("配送方法")` も折りたたみ内）
  - `Sources/FurimaLedger/Editors.swift:317-322`・`:459`・`:468-480`（`recentShipping` 適用時も `method` が `.none` のまま保存され、連続入力時も `.none` に戻る）
- **変更内容**:
  1. `nameInDetails` による `商品名` の退避を廃止し、`商品名`・`売価（円）`・`仕入れ値（円）`・配送プリセット選択を `SaleEditor` の主セクション（`DisclosureGroup` の外）に常時配置する。
  2. `ShippingMethod`（または販売先別配送プリセット表）に日本国内の主要配送区分と定額送料（例: ネコポス 210円、ゆうパケットポスト 215円、ゆうパケットポストmini 180円、宅急便コンパクト 450円、宅急便 750円、送料なし 0円 など）を追加し、選択時に送料欄へ自動反映する。
  3. 「前回の送料を使う」適用時および「保存して次の売却へ」では、金額だけでなく対応する `ShippingMethod` も同期／保持し、`送料なし` と非ゼロ送料の矛盾保存をなくす。
  4. `FeeRounding.actualOnly` や `.unconfirmed`（端数あり）では、標準料率からの概算額（切り捨て等）をワンタップ反映ボタンまたは編集可能な初期値＋「参考値・取引画面で確認」注記として提示し、暗算なしで保存・利益プレビューできるようにする。
- **機械検証できる合格条件**:
  - 純粋関数テスト（`checks/ledger.test.mjs`）: 配送プリセットが主要定額区分（5種以上）と既定金額を返し、`FeeRule` の概算ヘルパーが Yahoo!・端数ありメルカリ売価で `nil` でなく整数目安を返すこと。
  - Node ソース検査（`checks/screenshot-demo.test.mjs`）: `SaleEditor` が `nameInDetails` で `TextField("商品名"` を隠さず、`DisclosureGroup(` より前に `仕入れ値（円）` と配送方法選択を持ち、`recentShipping` と `continueEntry` で `method` が `.none` に取り残されない記述になっていること。

### 2. 【売上影響 高】課金トリガーである年次画面の「年別・売却済みCSV書き出し」と「月別数値テーブル」の追加

- **対象箇所**:
  - `Sources/FurimaLedger/YearView.swift:67-94`（月別棒グラフのみで月ごとの売上・経費・利益の数値一覧がない）
  - `Sources/FurimaLedger/YearView.swift:95-116`（`書き出し` セクションが年選択を無視し全商品を1ファイルに出す）
  - `Sources/FurimaLedger/YearView.swift:121-150`（`LedgerCSV.init` に集計年・状態フィルタがない）
  - `Sources/LedgerDomain/Ledger.swift:211-222`（`yearlyTotals` が `monthlyProfit: [Int]` しか返さず月別の売上・費用合計を保持していない）
- **変更内容**:
  1. `Ledger.yearlyMonthlyTotals(_ sales: [Sale], year: Int) -> [Totals]` を追加し、`YearView` の棒グラフ下に1月〜12月の売上・費用・利益の数値行（0円月も確認可）を表示する。
  2. `LedgerCSV` に「選択中の年の売却済みのみ（確定申告用）」と「全商品（棚卸・履歴含む）」のフィルタ引数（純粋フィルタ関数）を追加し、`YearView` で年指定CSVを書き出せるようにする。
- **機械検証できる合格条件**:
  - 純粋関数テスト（`checks/ledger.test.mjs`）: `yearlyMonthlyTotals` の12か月合算が `yearlyTotals.total` と全項目一致すること、および年別・売却済みフィルタが JST 年境界外の売上と `inStock`/`listed`/`cancelled`/`returned` を除外すること。
  - Node ソース検査（`checks/screenshot-demo.test.mjs`）: `YearView.swift` に選択年フィルタ付き CSV 書き出し導線と12か月数値行が存在すること。

### 3. 【売上影響 高】Paywall の本番価格確定・月額換算表示・主ボタン強調と App Store 説明文の同期

- **対象箇所**:
  - `Subscriptions.storekit:20, 27, 34, 41, 53, 60`（`480`/`4800` と `（仮の値）` が残存）
  - `Sources/FurimaLedger/PaywallView.swift:28-40`（1行の明確な価値訴求がなく2段落の説明文のみ）
  - `Sources/FurimaLedger/PaywallView.swift:52-61`（購入ボタンが素の `Form` 行ボタンで主 CTA として目立たない **推測**）
  - `Sources/FurimaLedger/PaywallView.swift:89-101`（年額行に月額換算や割引率の表示がない）
  - `Sources/FurimaLedger/PaywallView.swift:115-120`（`priceNote` が `（仮の値）` を付与）
  - `docs/app-store/description.ja.md:11-14`（第4回の `梱包費`・`利益率`・`前月比` 未記載、料金目安記載なし）
  - `docs/release-checklist.md:6`・`docs/release-checklist-detail.md:14-15`（本番価格が `（仮）` のまま）
- **変更内容**:
  1. reference app（旧 ¥480／Plus ¥980・年額 ¥9,800）に対する競争価格を決定して `Subscriptions.storekit` と `docs/release-checklist*.md` から `（仮の値）` を除去する。
  2. `PaywallView` の冒頭に1行の価値見出し（例: 「在庫制限なし・年次CSV・利益ウィジェットをまとめて解放」）を置き、年額プラン行に月額換算（例: `月あたり¥...`）と割安表示を足し、購入ボタンに `.buttonStyle(.borderedProminent)` と全幅・最低高さ `48pt` を指定する（**推測**）。
  3. `docs/app-store/description.ja.md` に第4回追加機能（梱包費・利益率・費用構成比・月/年切替・前期間比）を追記する。
- **機械検証できる合格条件**:
  - Node ソース検査（`checks/app-store.test.mjs` / `checks/screenshot-demo.test.mjs`）: `Subscriptions.storekit` に `仮の値` が含まれないこと、`PaywallView.swift` の `Button(purchaseTitle)` に `.buttonStyle(.borderedProminent)` があり年額表示に月額換算計算を含むこと、`docs/app-store/description.ja.md` が `梱包費` と `利益率` を含むこと。

### 4. 【売上影響 中〜高】App Store 提出素材の完成（スクショ見出し文作成・検索キーワード拡充・アイコン選定・法務URL設定）

- **対象箇所**:
  - `docs/app-store/metadata.ja.json:4`（`searchTerms` が 32/100 文字で 68 文字未活用）
  - `UITests/ScreenshotTests.swift:65-113`（Paywall 撮影が `"仮の値"` をアサートしており、第4回追加のホーム切替・梱包費の訴求撮影とマーケティング用見出し文が未整備）
  - `docs/icon/candidates.md:1-11`（`a.svg`/`b.svg`/`c.svg` の3案のまま未確定）
  - `project.yml:22-46`・`Config/App-Info.plist:7-8`（`AppIcon` アセット定義と `LEGAL_PAGES_BASE_URL` の既定値未配線）
- **変更内容**:
  1. `docs/app-store/screenshots.ja.md` を新設し、提出用5〜6枚の日本語スクショ見出し・サブコピー（利益最優先ホーム、10秒売却入力、30日売れ残り在庫、年次グラフ＆確定申告CSV、ウィジェット）を定義し、`ScreenshotTests.swift` から `仮の値` 依存を外す。
  2. `docs/app-store/metadata.ja.json` の `searchTerms` を 80〜100 文字以内に拡充する（例: `メルカリ,ラクマ,確定申告,副業,せどり,在庫管理,利益計算,梱包費,収支,帳簿` 等）。
  3. `docs/icon/candidates.md` から1案を採用し、`project.yml` に `AppIcon` リソースと公開済み `LEGAL_PAGES_BASE_URL` を設定する。
- **機械検証できる合格条件**:
  - Node ソース検査（`checks/app-store.test.mjs`）: `docs/app-store/screenshots.ja.md` に5件以上の見出しがあること、`metadata.ja.json` の `searchTerms` 文字数が `80..100` であること、`ScreenshotTests.swift` が `"仮の値"` を検査しないこと、`project.yml` に `AppIcon`（または `Assets.xcassets`）と `LEGAL_PAGES_BASE_URL` が含まれること。

### 5. 【売上影響 中】ホームの重複「純利益」カード解消、対象月名の明示、および取引履歴の上限表示

- **対象箇所**:
  - `Sources/FurimaLedger/HomeView.swift:41-44`（`"今月の利益"` に何月か／前月比が出ていない）
  - `Sources/FurimaLedger/HomeView.swift:95-116`（小カード `"純利益"` が最上部の `ProfitAmount` と同額を重複表示）
  - `Sources/FurimaLedger/HomeView.swift:171-186`（`Section("取引履歴")` が全過去取引を無制限にホームへ展開）
  - `Sources/LedgerDomain/Ledger.swift:251-296`（`PeriodSummary` に対象月名・年名の見出し文字列ヘルパーがない）
- **変更内容**:
  1. `Ledger.periodTitle(period:asOf:)` を追加して「11月の利益」「2026年の利益」のように期間を明示し、上部の利益カードに `changeText` を表示したうえで、小カードの重複「純利益」を「総費用（仕入れ＋経費）」または別指標へ差し替える（もしくは3カードに整理する）。
  2. ホームの `取引履歴` は直近5〜10件（`.prefix(10)`）のみを表示し、全件は「すべての取引履歴を見る」の遷移先画面に分離する。
- **機械検証できる合格条件**:
  - 純粋関数テスト（`checks/ledger.test.mjs`）: `Ledger.periodTitle(period: .month, asOf: ...)` が JST で `"<M>月の利益"`、`.year` で `"<YYYY>年の利益"` を返すこと。
  - Node ソース検査（`checks/screenshot-demo.test.mjs`）: `HomeView.swift` が上部カードに `changeText` を含み、`SummaryMetricCard(title: "純利益"` の重複がなく、`取引履歴` の `ForEach` に `.prefix(` 制限があること。

### 6. 【売上影響 中】2〜7日目定着：在庫一覧への出品価格表示、発送・評価待ち状態、ローカル通知リマインダー

- **対象箇所**:
  - `Sources/FurimaLedger/HomeView.swift:329-343`（`InventoryView` 行が `商品名` と `在庫N日` のみで `listingPrice` と販売先を表示していない）
  - `Sources/LedgerDomain/Ledger.swift:17-31`（`ItemStatus` に `発送待ち`・`評価待ち` がなく、売れてから完了までの未処理タスクを追えない）
  - `Sources/FurimaLedger/` 全体（`UserNotifications` によるリマインダー実装が 0 件）
- **変更内容**:
  1. `InventoryView` の各行に `出品 \(yenText(item.listingPrice))` と販売先名を表示し、30日超の値下げ判断を一覧画面だけで完結させる。
  2. `DefaultsEditor` から任意で有効化できるローカル通知（例: 30日売れ残り見直し通知／月末締め通知）を追加し、`ItemStatus` に未発送・評価待ち管理（または発送済みフラグ）を検討する。
- **機械検証できる合格条件**:
  - 純粋関数テスト（`checks/ledger.test.mjs`）: `ItemStatus` に新状態を追加した場合でも、無料枠30件カウントと月次・年次売上集計対象が意図どおりに判定されること。
  - Node ソース検査（`checks/screenshot-demo.test.mjs`）: `InventoryView` の行ビューが `item.listingPrice` を描画し、`Sources/FurimaLedger/` に `UNUserNotificationCenter` の設定導線が存在すること。

### 7. 【売上影響 低〜中】AX サイズ時の縦積み対応・縮小率緩和・VoiceOver 金額読み上げ統一

- **対象箇所**:
  - `Sources/FurimaLedger/HomeView.swift:45-57`（`売上`＋`利益率` の `HStack` が `isAccessibilitySize` で縦積みにならない **推測**）
  - `Sources/FurimaLedger/HomeView.swift:452-473`（`BreakdownRow` の `HStack` が `isAccessibilitySize` で縦積みにならない **推測**）
  - `Sources/FurimaLedger/HomeView.swift:96-116, 485-502`（`SummaryMetricCard` が `yenText` 読み上げかつ `.lineLimit(1)` / `.minimumScaleFactor(0.7)`）
  - `Sources/FurimaLedger/FurimaLedgerApp.swift:200-206`（`ProfitAmount` の `.minimumScaleFactor(0.25)` で極端に縮小しうる **推測**）
  - `Sources/FurimaLedger/Editors.swift:590-597`（`NumberField` で `LabeledContent` と `TextField.accessibilityLabel(title)` が二重読み上げになる懸念 **推測**）
- **変更内容**:
  1. `売上＋利益率` 行と `BreakdownRow` に `dynamicTypeSize.isAccessibilitySize` による `VStackLayout` 切替を適用し、`SummaryMetricCard` も AX サイズで複数行折り返しを許可する（**推測**）。
  2. `ProfitAmount` の `.minimumScaleFactor` を `0.55` 以上に引き上げ（**推測**）、`SummaryMetricCard` の金額読み上げにも `spokenProfit` を使い、`NumberField` のラベル重複を解消する。
- **機械検証できる合格条件**:
  - Node ソース検査（`checks/screenshot-demo.test.mjs`）: `HomeView.swift` の `marginChipText` 行と `BreakdownRow` が `isAccessibilitySize` 分岐を持ち、`FurimaLedgerApp.swift` に `.minimumScaleFactor(0.25)` が残っていないこと。

## 対応

| 順位 | 修正案 | 状況 |
| --- | --- | --- |
| 1 | 売却入力 | **直した**。商品名・仕入れ値・配送方法を主欄に表示。送料と配送方法を一緒に引き継ぎ、標準料率が分かる取引では手数料の概算を選んで保存できる。 `Sources/FurimaLedger/Editors.swift:318`、`Sources/FurimaLedger/Editors.swift:364`、`Sources/FurimaLedger/Editors.swift:507`、`Sources/LedgerDomain/Ledger.swift:35`、`Sources/LedgerDomain/Ledger.swift:134` |
| 2 | 年間集計とCSV | **直した**。0円の月を含む12か月の明細と、選択年の売却済み・全商品のCSVを用意。概算で保存した手数料はCSVで識別できる。 `Sources/FurimaLedger/YearView.swift:97`、`Sources/FurimaLedger/YearView.swift:115`、`Sources/FurimaLedger/YearView.swift:190` |
| 3 | 購入画面と掲載文 | **直した**。プロの機能、年額の月額換算、購入ボタン、掲載文を更新し、既存のローカル価格を試験用と明示。**見送り**。本番価格は確定記録がないため未確定と記載。 `Sources/FurimaLedger/PaywallView.swift:32`、`Sources/FurimaLedger/PaywallView.swift:60`、`Sources/FurimaLedger/PaywallView.swift:126`、`docs/app-store/description.ja.md:5`、`Subscriptions.storekit:34`、`docs/release-checklist-detail.md:14` |
| 4 | ストア提出素材 | **次回**。見出しと検索キーワードを整える。アイコンは実画像の選定後、法務URLは公開先を確認後に設定し、Xcodeで提出画像を撮影する。 |
| 5 | ホームの利益と取引履歴 | **直した**。対象月・年と前期間比を利益のそばに表示し、小カードは総費用に整理。履歴の直近10件から全件へ移動できる。 `Sources/FurimaLedger/HomeView.swift:45`、`Sources/FurimaLedger/HomeView.swift:115`、`Sources/FurimaLedger/HomeView.swift:178` |
| 6 | 在庫価格・発送管理・通知 | **次回**。在庫価格と発送・評価待ちの集計範囲を扱う。通知はiOSで許可と配信を確認できる回に扱う。 |
| 7 | アクセシビリティ | **見送り**。文字の折り返し、表示の切れ、VoiceOverの読み上げ順をWindows上では確認できないため。 |

売却入力の再レビューで、カスタム販売先の空欄の送料は初期値を使うようにした。未設定プリセットの呼び方を「目安」にそろえ、「その他の配送」と「送料なし」の初期値が0円のときは入力欄を空ける。設定に基づく自動入力は販売先に連動し、手入力済みの送料と区別する。旧記録で「送料なし」に正の送料がある場合は編集画面とCSVで「その他の配送」として扱う。 `Sources/FurimaLedger/CustomMarketplaceEditor.swift:73`、`Sources/FurimaLedger/Editors.swift:219`、`Sources/FurimaLedger/FurimaLedgerApp.swift:88`、`Sources/FurimaLedger/FurimaLedgerApp.swift:172`
