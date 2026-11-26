# 比較レビュー 第2回

ホームの先頭を「今月の利益」にし、通常の新規売却を商品名・売価・送料の3欄にまとめた。手数料が要確認の新規売却では、売価・送料・実際の手数料を表に出す。商品名は同じ画面の詳細から任意で入力でき、空欄なら「商品名なし」で記録する。

## 比較した掲載ページ

- **セラーブック**は月別の純利益と費用内訳を案内している。経費入力などを含む月額480円のプランと、商品マスタの買い切り3,600円を掲載している。 [日本の App Store](https://apps.apple.com/jp/app/%E3%83%95%E3%83%AA%E3%83%9E%E3%82%A2%E3%83%97%E3%83%AA%E3%81%AE%E5%A3%B2%E4%B8%8A%E7%AE%A1%E7%90%86-%E3%82%BB%E3%83%A9%E3%83%BC%E3%83%96%E3%83%83%E3%82%AF/id1155107559?uo=4)
- **フリマ利益帳**はホーム上部の月次収支、売却中の利益表示、送料の再利用、手数料実額の上書き、記録時の料率保存を案内している。年間集計やCSVを含む買い切り980円のプランを掲載している。 [日本の App Store](https://apps.apple.com/jp/app/%E3%83%95%E3%83%AA%E3%83%9E%E5%88%A9%E7%9B%8A%E5%B8%B3/id6811484795?uo=4)

## 優先順と影響

修正前の行番号は今回の作業前の SwiftUI・Swift ソースに対応する。離脱・購入への影響は掲載内容から立てた仮説で、操作時間や転換率の計測はしていない。

| 優先 | 修正前の差 | 離脱・購入への影響 | 今回の修正 |
| --- | --- | --- | --- |
| 1 | フリマ利益帳は取引ごとの実額入力を案内する。こちらは5%が整数になる取引を自動計算していた。 `Sources/LedgerDomain/Ledger.swift:87`、同 `:113` | 取引画面と利益が違うと、毎月の集計を信頼できず、有料の年次集計にも進みにくい。 | Yahoo!フリマの標準ルールでは、5%が整数になる売価も含め実額を使用する。 `Sources/LedgerDomain/Ledger.swift:88`、同 `:118` |
| 2 | フリマ利益帳は送料の素早い入力を訴求する。こちらは在庫から開くと配送方法を3行表示し、その下に実際の送料欄があった。簡易入力は実額手数料が必要な場合に4欄が表に並んだ。 `Sources/FurimaLedger/Editors.swift:254`、同 `:292` | 初回に費用欄を探す時間と、複数件を連続登録する手間が増え、継続利用に響く。 | 在庫と簡易入力で同じ送料欄を使い、配送の初期値は詳細にまとめた。実額手数料が必要な簡易入力では、商品名を任意にして主欄を3つに保つ。 `Sources/FurimaLedger/Editors.swift:241`、同 `:267` |
| 3 | フリマ利益帳は手数料無料の取引や手数料の上書きに対応すると案内する。こちらの保存エラーは手数料・送料・仕入れ値を一括で挙げていた。 `Sources/FurimaLedger/Editors.swift:374` | 無料の取引で空欄と0円の違いが分からず、登録を諦める可能性がある。 | 実額が必要な場合の空欄と、売価を超える手数料に個別の案内を出す。 `Sources/FurimaLedger/Editors.swift:380` |
| 4 | フリマ利益帳は月次収支をホーム上部に置くと案内する。こちらの先頭は記録ボタンで、月間利益はその下だった。 `Sources/FurimaLedger/HomeView.swift:29` | ストア画像や初回起動で、毎月の利用価値が先に伝わりにくい。 | ホーム先頭のカードに今月の利益1つを表示し、タップで内訳を開く。 `Sources/FurimaLedger/HomeView.swift:29` |
| 5 | セラーブックは月ごとの純利益と費用内訳の両方を案内する。こちらの売却プレビューでは利益・計算根拠・費用3行が常に展開されていた。 `Sources/FurimaLedger/Editors.swift:307` | 登録直前の確認で、手元に残る金額を見つけにくい。画面の情報量が増え、短時間で記録できる印象も弱くなる。 | プレビューは利益を表に出し、タップで手数料・送料・仕入れ値を開く。 `Sources/FurimaLedger/Editors.swift:313` |
| 6 | フリマ利益帳は取引画面の金額を確認するよう案内する。こちらは実額を入れると、料率が要確認だったことが内訳から消えた。 `Sources/FurimaLedger/Editors.swift:341` | 自動計算と実額を照合しにくく、複数の販売先を使う人が集計の根拠を確認する手間が増える。 | 設定と実額を用いた内訳の両方に、料率が未確定なら「要確認」を表示する。 `Sources/LedgerDomain/Ledger.swift:105`、`Sources/FurimaLedger/Editors.swift:344`、同 `:428` |

## 手数料と集計の確認

- **適用開始日と過去の集計**。日本時間の売却日以前で最も新しいルールを選ぶ。保存時の料率・端数処理・実額・送料を読み戻して集計する。設定変更で過去の金額は変わらない。月中の切替は日本時間の境界直前と直後、前月集計を検査した。 `Sources/LedgerDomain/Ledger.swift:99`、同 `:121`、`Sources/FurimaLedger/FurimaLedgerApp.swift:98`、同 `:136`、`checks/ledger.test.mjs:172`
- **最低価格と1円未満の処理**。新規は300円以上で、保存済みの300円未満も集計できる。端数処理はルールに従い、端数が出て処理が不明な取引は実額を使う。299円・300円と0.5円の境界を検査した。 `Sources/LedgerDomain/Ledger.swift:88`、同 `:276`、`checks/ledger.test.mjs:155`
- **取消・返品**。確認を経て取引状態を変更すると、元の取引を履歴に残したまま元の売却月と年の集計から外す。返品時に残った送料や一部返金を別費用として記帳する機能は今回の対象外。 `Sources/FurimaLedger/Editors.swift:325`、`Sources/FurimaLedger/FurimaLedgerApp.swift:94`、`checks/ledger.test.mjs:198`
- **メルカリ**。公式ヘルプで販売手数料10%を確認。端数処理は確認できなかったため、端数が出る場合は取引画面の実額を使う。 [公式ヘルプ](https://help.jp.mercari.com/guide/articles/65/)
- **Yahoo!フリマ**。公式ヘルプでは表示上5%、税抜4.54%。税抜手数料は四捨五入、消費税は切り捨てで、配送条件と無料特典でも変動する。台帳の標準ルールでは実額を使う。 [公式ヘルプ](https://support.yahoo-net.jp/SccPaypayfleamarket/s/article/H000008384)
- **ラクマ**。公式ガイドの検索結果は販売実績による変動制を案内している。公式ページ本文はセキュリティ検証画面で確認できなかった。取引に適用される単一の初期料率は要確認として、率を空値で保持し実額を使う。 [公式ガイド](https://faq.fril.jp/hc/ja/articles/39032852808973)

標準料率データの開始日は確認日の2026年11月26日。開始日以前の取引には設定済みの履歴または実額を使う。比較は公開掲載情報と SwiftUI ソースによる。iOS 上の表示、キーボードを出したときの配置、読み上げ順は未確認。

### 第2回の対応状況

チェック名は `checks/screenshot-demo.test.mjs` のテスト名。

| 優先 | 状況 | チェック名 |
| --- | --- | --- |
| 1 | 修正済み | `Yahoo requires an actual fee in both Swift fee calculation and sale entry` |
| 2 | 修正済み | `quick and inventory sale entry share one shipping control and keep required fee entry inline` |
| 3 | 修正済み | `fee errors explain how to supply a zero fee and reject amounts above the sale price` |
| 4 | 修正済み | `the home list starts with one monthly profit number, above the sale action` |
| 5 | 修正済み | `the sale profit preview folds its individual deductions` |
| 6 | 修正済み | `an unconfirmed rate stays visible in settings and in a saved actual-fee breakdown` |

取消・返品の集計除外は修正済み。`both reversal actions save the new state and aggregation consumes sold records` で確認する。返品後の残送料・一部返金の個別記帳は延期。元取引と返金・残費用をどの月に計上するかの仕様が必要。

## round 2b

セラーブックとフリマ利益帳の日本の掲載ページを再確認し、インストール直後から最初の売却、月次利益、CSV、購入までをソース上で追った。行番号は修正後の該当箇所。競合の実機操作時間と自アプリの実際の見え方は未計測。 [セラーブック](https://apps.apple.com/jp/app/id1155107559) ・ [フリマ利益帳](https://apps.apple.com/jp/app/id6811484795)

| 場面 | 指摘と対応 | 状況・チェック名 |
| --- | --- | --- |
| インストール直後 | フリマ利益帳はアカウント登録なしで今月の集計を見られると案内する。こちらでは初回にサンプルを開くと利益が付いた行が表示される一方、今月の利益は0円のままで、両者の関係が分かりづらかった。表示前のボタンと表示後の見出しに「集計対象外」を明記した。 `Sources/FurimaLedger/HomeView.swift:49`、`Sources/FurimaLedger/HomeView.swift:57` | 修正済み · `first launch labels the sample as excluded before and after showing it` |
| 最初の売却 | フリマ利益帳は手数料なしの取引にも対応すると案内する。こちらは必須の実額欄で無料時に0円が必要だと、保存エラーが出るまで分からなかった。入力欄の直下に0円の案内を出した。 `Sources/FurimaLedger/Editors.swift:273` | 修正済み · `required fee help explains zero before the first save attempt` |
| 月次利益 | 両アプリとも月単位で利益を確認する使い方を案内する。たとえば1月と3月に売上があるとき、空の2月から記録を開くと、初期日は今日だった。そのまま保存して別の月に計上する導線を避けるため、空の月からのショートカットは今月だけにした。過去の売却日は売却入力の詳細で選べる。 `Sources/FurimaLedger/HomeView.swift:322`、`Sources/FurimaLedger/Editors.swift:201`、`Sources/FurimaLedger/Editors.swift:296` | 修正済み · `empty past months do not open a sale prefilled with today` |
| CSV | フリマ利益帳は年単位のCSVの内容まで案内する。こちらはホームにCSVと書いていても、無料画面でその語が消えていた。有料画面では集計年の選択が全商品CSVに反映されるかが分かりづらかった。無料・有料の各ボタンにCSVを明記し、書き出し欄で対象範囲を示した。 `Sources/FurimaLedger/YearView.swift:24`、`Sources/FurimaLedger/YearView.swift:104`、`Sources/FurimaLedger/YearView.swift:113` | 修正済み · `annual report names CSV on the upgrade action and on the all-item export` |
| 購入の入口 | セラーブックは有料機能を用途別に説明する。こちらは年間集計やCSVから購入画面を開いても、冒頭が在庫上限の説明だった。年間集計から開いた場合は対象の機能を見出しにした。 `Sources/FurimaLedger/YearView.swift:30`、`Sources/FurimaLedger/PaywallView.swift:28` | 修正済み · `report paywall leads with annual totals and CSV` |
| 購入確定 | フリマ利益帳は自動更新のない買い切り、セラーブックは月額の更新と試用を案内している。こちらの無料体験なしの案内では、更新周期が見えても初回の請求時点が明示されていなかった。購入確定時の請求と、自動更新時の金額・周期を表示した。 `Sources/FurimaLedger/PaywallView.swift:135` | 修正済み · `paywall states the charge at confirmation outside the trial branch` |
| 続けて売却を記録 | フリマ利益帳は最近使った送料をタップで選べる。こちらは新しい取引で前回と同額でも入力し直す必要がある。 `Sources/FurimaLedger/Editors.swift:200`、`Sources/FurimaLedger/Editors.swift:244` | 延期 · 送料履歴の保存範囲と選択時の操作を決め、実機で入力数と誤適用を比較する必要がある。 |

## round 3

利用開始から2〜7日目に、5件目を続けて入力し、20件目は登録済みの在庫から記録する場面を想定した。フリマ利益帳は無料で売却20件まで、入力中の利益、最近使った送料、在庫と売却済みの管理を案内している。セラーブックは商品マスタと月ごとの純利益を案内している。 [セラーブック](https://apps.apple.com/jp/app/id1155107559) ・ [フリマ利益帳](https://apps.apple.com/jp/app/id6811484795) ・ [Appleの掲載情報](https://itunes.apple.com/lookup?id=1155107559,6811484795&country=jp)

| 場面 | 指摘と修正 | 回帰テスト |
| --- | --- | --- |
| 5件目を連続入力 | フリマ利益帳は売れたその場での記録を訴求している。こちらでは1件の保存で画面が閉じ、次の取引のためにホームから開き直す必要があった。「保存して次の売却へ」で販売先を引き継ぎ、保存成功時に商品名・売価・費用を消して売却日を今日に戻す。 `Sources/FurimaLedger/Editors.swift:369`、同 `:458` | `checks/screenshot-demo.test.mjs:156` |
| 20件目の在庫を特定 | セラーブックの商品マスタとフリマ利益帳の在庫管理を基準にすると、在庫が増えたときに名前で探せず、在庫画面からは編集を経由する点が負担だった。商品名で絞り、該当行から直接売却を開く。 `Sources/FurimaLedger/HomeView.swift:213`、同 `:263`、同 `:278` | `checks/screenshot-demo.test.mjs:161` |
| 売れ残りの確認 | フリマ利益帳は在庫・出品中・売却済みの見分けやすさを訴求している。こちらでは長期在庫フィルターを入れるまで対象件数が見えなかった。名称検索にかかわらず、従来の経過日数条件に該当する在庫の件数を操作名に表示する。 `Sources/FurimaLedger/HomeView.swift:212`、同 `:230` | `checks/screenshot-demo.test.mjs:168` |
| 月末に手取りを確認 | セラーブックは月ごとの純利益がひと目で分かることを訴求している。こちらでは月次の利益と4つの内訳が同時に展開された。利益を見出しにし、タップで選択中の月の売上・手数料・送料・仕入れ値を開けるようにした。 `Sources/FurimaLedger/HomeView.swift:339` | `checks/screenshot-demo.test.mjs:174` |
| 前回と同じ送料 | フリマ利益帳は最近使った送料のワンタップ入力を案内している。こちらでは同じ額も手入力だった。販売先ごとに、入力して保存した直近の売却送料を1件提示し、タップでコピーする。0円も対象に含む。初期値のまま保存した送料と、明示入力か判別できない既存取引は候補から外す。 `Sources/FurimaLedger/Editors.swift:257`、同 `:314`、同 `:453` | `checks/screenshot-demo.test.mjs:179` |

対象のNodeチェックは修正前に新規5件が失敗し、修正後は22件すべて通過した。比較は公開掲載情報とSwiftUIソースによる。5件目・20件目の入力時間、iOSでのレイアウトと読み上げ、既存台帳での移行と送料の取得は実機未確認。
