# 第9回 フリマ台帳のiOS画面レビュー

**40 / 70。最優先は撮影ランの15分超過を解消して、修正後の年間集計を公開すること。** 公開中の画像は第8回と同じビルド。年間集計の月ラベルは棒の右にずれ、選択月の円額と書き出しリンクは写っていない。取り込み済みの修正は、次の公開画像で判定する。

## 公開ランと評価対象

| 対象 | SHA と結果 |
| --- | --- |
| 開発側の取り込み先端 | `afbf18b765ffbabc62a013212679e0d92164f581`。依頼の修正はタスク `mx09oya3836a`、コミット `1be442f`。 |
| GitHub公開 `main` の対応ラン | `b4a34baae685f182735ca762c3d2631be120afb0`。公開コミットのメッセージ本文に上記取り込み先端の SHA が記録されている。ラン #15 は `Status Cancelled`、15分59秒。注記は `The job has exceeded the maximum execution time of 15m0s`。 [対応ラン #15](https://github.com/YutoNishimura-v2/furima-ledger/actions/runs/46136177892) · [公開コミットのパッチ](https://github.com/YutoNishimura-v2/furima-ledger/commit/b4a34baae685f182735ca762c3d2631be120afb0.patch) |
| 採点に使用した最新公開画像 | インデックスの原文は `成功 0ea4e59149ae5d919e800bf20fb44ab88e456c01`。ラン #10 は同じコミットで `Status Success`、13分30秒。公開画像は取り込み先端より古く、#11〜#15 はいずれもキャンセル。 [公開ラン #10](https://github.com/YutoNishimura-v2/furima-ledger/actions/runs/46095166002) · [ラン一覧](https://github.com/YutoNishimura-v2/furima-ledger/actions/workflows/screenshots.yml) · [公開インデックス](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/index.md) |

## 年間集計の3点

| 確認項目 | 公開のライト・ダーク2枚 | 修正後の確認条件 |
| --- | --- | --- |
| 棒の下の月ラベル | 1・3・5・7・9・11月がそれぞれ対応する棒の中央より右。1月は第1・第2の棒の間に寄っている。 | 4設定で表示される各月ラベルの中央が対応する棒の中央に揃う。大きな文字では1・5・9月が重ならずに読める。 |
| 選択した月の円額 | 年間利益の +¥72,311 と円の目盛りは読める。選択月の円額行は写っていない。 | 次の公開ビルドの撮影データで、2月を選ぶと「2月の利益 ¥7,064」、1月の棒を選ぶと「1月の利益 ¥6,853」に更新される。月別明細の利益も同額。 |
| 書き出しリンク | 集計年の次は年間利益。下端は月別明細の見出しで、書き出しの入口は写っていない。 | 初期表示に「書き出し欄へ移動」が収まり、タップ後に「2026年の売却済みCSVを書き出す（22件）」が表示される。 |

`Sources/FurimaLedger/YearView.swift` には棒とラベルで共有する月座標、選択月と金額の行、年の選択直下の書き出しリンクがある。`UITests/ScreenshotTests.swift` は4設定の撮影と月選択・書き出し欄への移動を予定している。表の金額と件数は修正後のテストデータでの期待値。実際の見え方、タップ、VoiceOver、CSV保存は公開画像からは未検証。年間集計のアクセシビリティ文字サイズ画像は明暗とも今回の公開分にない。

## 採点

第8回と同じ7軸で各10点。各軸は、見えた範囲で利用を最も妨げる状態を反映する。第5〜7回はブラウザー近似、第8〜9回はCIのiOSシミュレーター画像。第8〜9回は同じビルドなので全軸据え置き。合計が3回連続で同点にはなっていない。初回1分は第6回から6点が続く。売却の入口は目立つが、商品追加の必須欄が薄い文字で示され、修正を評価できる新しい撮影もない。初回の所要時間は未計測。 [第5回](../critic-r5.md) · [第6回](../critic-r6.md) · [第7回](../critic-r7.md) · [第8回](real-r8.md)

| 評価軸 | 第5回 | 第6回 | 第7回 | 第8回 | 第9回 | 第9回の根拠 |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| 初回1分 | 5 | 6 | 6 | 6 | 6 | 青い「売れた」は明確。商品追加では必須の商品名が薄く、空欄でも「保存」が強く見える。セラーブック2は一覧上で「＋ 売上登録」と行き先まで伝える。 |
| ホームの明瞭さ | 6 | 7 | 6 | 5 | 5 | +¥5,953 はすぐ読めるが、補助数値と操作でカードが長く、初期表示で商品は1件。セラーブック2は期間操作を上に、費目と総利益を別の行に置く。 |
| 売却入力の速さ | 4 | 6 | 7 | 6 | 6 | キーボード上に +¥1,460 が残る一方、「送料なし」と入力済みの200円が並ぶ。セラーブック2の確認画面は売価・手数料・送料を隣接させている。 |
| 購入画面 | 5 | 6 | 6 | 5 | 5 | 月¥480・年¥4,800は読める。比較表の列見出しが上部バーに隠れ、試用ボタンが灰色の理由も切り出しから分からない。競合の購入画面は今回の比較画像の範囲外。 |
| 2〜7日目の継続性 | 4 | 5 | 6 | 6 | 6 | 85日から並ぶ長期在庫は便利だが、検索欄が商品行に重なり、年間集計では月別の実額とCSVをすぐ確認できない。旧版は選択月の売上・コスト・純利益を円額でまとめ、セラーブック2は推移の期間と系列名を明示する。 |
| ストア提出準備 | 4 | 4 | 5 | 7 | 7 | 6場面の明暗は揃う。セラーブック2の掲載素材は利益・売上登録・写真一覧など、画像ごとに用途を一つに絞る。フリマ台帳の購入画像は比較と請求条件が混在し、取り込み先端の撮影結果も未公開。 |
| アクセシビリティ | 7 | 7 | 6 | 5 | 5 | 大きな文字でも +¥11,520 は読める。ホームの操作が下部リンクに隠れ、売却画面の入力領域が狭い。ダークでは商品名のプレースホルダーやグラフの軸が弱い。競合の大きな文字や読み上げは掲載画像から未検証。 |
| **合計** | **35** | **41** | **42** | **40** | **40** | **70点満点** |

## 優先して直す項目

| 順位 | 対象ファイル | 変更 | 完了の判定 |
| --- | --- | --- | --- |
| 1 | `.github/workflows/screenshots.yml` | シミュレーター準備、ビルド、撮影の所要時間を記録し、ログで最も時間を使う工程を絞る。同じコミットのビルド生成物を共用できる範囲で使い、全場面の撮影と公開に必要な時間を上限に反映する。 | 取り込み先端を含むコミットで撮影ランが成功し、インデックスのビルド SHA が対象ランと一致。年間集計を含め、インデックスの全PNGが開ける。 |
| 2 | `UITests/ScreenshotTests.swift`、`.github/workflows/screenshots.yml` | 年間集計はグラフにスクロールした後の1枚に加え、リンクが見える初期表示と移動先も撮る。ラベル自体の位置はPNGで確認する。 | ライト・ダーク・大きな文字のライト・ダークの4設定で上の3点を確認できる。リンク、月ラベル、円額行が必要なカットに収まり、移動先の年と件数が読める。 |
| 3 | `Sources/FurimaLedger/Editors.swift`、`UITests/ScreenshotTests.swift` | 取り込み済みの配送方法と送料の同期を、同じ在庫・売価・送料で明暗比較する。数字入力中も配送方法、送料、利益が追えるようにする。 | 帆布トートの送料200円入力直後、両テーマで配送表示が「手入力」、利益が +¥1,460。大きな文字でも送料の値と次の操作へ到達でき、保存後も配送方法と金額が一致する。 |
| 4 | `Sources/FurimaLedger/HomeView.swift`、`UITests/ScreenshotTests.swift` | 利益カードと「売れた」を独立させた版を再撮影し、状態フィルターの見切れも解消する。表示しきれない状態はラベル付きの絞り込みから選べるようにする。 | 標準の明暗で最初の商品2件と表示中の状態名が最後まで読める。大きな文字の明暗で「売れた」全体が見え、タップで売却記録が開く。 |
| 5 | `Sources/FurimaLedger/PaywallView.swift`、`UITests/ScreenshotTests.swift` | 初期表示・料金選択・更新と復元の既存撮影を新しいランで公開し、比較見出しと試用状態を確かめる。 | 明暗と大きな文字で「無料」「プロ」が対応する列とともに読める。月¥480・年¥4,800、購入できない状態の理由、更新額、「購入を復元」がそれぞれの画像に収まる。 |
| 6 | `Sources/FurimaLedger/HomeView.swift`、`Sources/FurimaLedger/ScreenshotDemo.swift` | 在庫日数を揃えた位置に出し、同一の撮影直前データでテーマを比較する。少なくとも2件は自主素材の写真を使って、商品名と写真で探せる状態を示す。 | 明暗とも検索欄と商品行が重ならず、先頭2件の写真・名前・日数が読める。同じ入力データなら販売率も一致する。公開旧画像の10%と15%の差だけでは原因は特定できない。 |
| 7 | `Sources/FurimaLedger/Editors.swift` | 商品追加の「商品名」を常設ラベルにし、保存に必要なことを空欄時に示す。任意の写真は商品名の近くに置く。 | 明暗で入力前後に商品名ラベルが読め、空欄のままでは保存できると誤認しない。写真の選択前後も必須・任意が分かる。 |

## 目視した公開PNG 14枚

| 画面 | ライト | ダーク | 大きな文字・ライト | 大きな文字・ダーク |
| --- | --- | --- | --- | --- |
| ホーム | [light-home.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/light-home.png) | [dark-home.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/dark-home.png) | [a11y-home.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/a11y-home.png) | 掲載なし |
| 商品を追加 | [light-item-entry.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/light-item-entry.png) | [dark-item-entry.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/dark-item-entry.png) | 掲載なし | 掲載なし |
| 売却を記録 | [light-mark-as-sold.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/light-mark-as-sold.png) | [dark-mark-as-sold.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/dark-mark-as-sold.png) | [a11y-mark-as-sold.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/a11y-mark-as-sold.png) | 掲載なし |
| 長期在庫 | [light-inventory-aging.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/light-inventory-aging.png) | [dark-inventory-aging.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/dark-inventory-aging.png) | 掲載なし | 掲載なし |
| 年間集計 | [light-yearly-chart.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/light-yearly-chart.png) | [dark-yearly-chart.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/dark-yearly-chart.png) | 掲載なし | 掲載なし |
| プロプラン | [light-paywall.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/light-paywall.png) | [dark-paywall.png](https://raw.githubusercontent.com/YutoNishimura-v2/furima-ledger/d7d220d260f234ea0f0a41b2849716cad36c4f18/dark-paywall.png) | 掲載なし | 掲載なし |

大きな文字の売却画像では「本」、売価12,800円、利益 +¥11,520 まで読める。仕入れ値欄はキーボードの縁に接し、送料と手数料は画面外。ホームの利益額が標準版と異なるのは撮影データが異なるため。購入画面は途中までスクロールした公表カット。コントラストは目視評価。

## 日本のApp Storeで開いた比較画像

掲載用の画像には説明文字、端末枠、画面の拡大が含まれる。実際にインストールしたアプリの操作、課金、CSV出力は比較の範囲外。

- **セラーブック**。集計画面は月・売上・コスト・純利益・率を明示。7月の内訳では選択した月と円額が図の中央で読める。売上一覧と商品マスタは写真を商品名の近くに置く。 [日本の掲載ページ](https://apps.apple.com/jp/app/id1155107559) · [月別集計](https://is1-ssl.mzstatic.com/image/thumb/Purple113/v4/dc/76/35/dc76352a-1f8f-2c7d-206e-c2c888e91007/mzl.tyxyblmk.png/392x696bb.png) · [売上管理表](https://is1-ssl.mzstatic.com/image/thumb/Purple123/v4/b0/73/89/b0738953-70ca-5a6a-612c-e238bb593347/mzl.khvnpkxh.png/392x696bb.png) · [月別内訳](https://is1-ssl.mzstatic.com/image/thumb/Purple113/v4/89/24/97/892497c0-fa2a-47e7-4e9e-b434c7683f63/mzl.gazgyfls.png/392x696bb.png) · [商品マスタ](https://is1-ssl.mzstatic.com/image/thumb/Purple123/v4/ba/73/f5/ba73f59c-52d2-7a26-3ffb-a3a3d3afa8e0/mzl.bwllcqpy.png/392x696bb.png) · [利用者の声](https://is1-ssl.mzstatic.com/image/thumb/Purple113/v4/b8/67/22/b86722f0-1d8c-f102-b595-11e2fd412623/mzl.uagsdvmc.png/392x696bb.png)
- **セラーブック2**。ホームは期間と費用明細を見分けやすい。売上一覧は検索を行の上に置き、写真・状態・利益を1件ずつ読める。推移画面は売上・コスト・純利益を表示し、下に合計を添える。フリマ台帳では利益を単独で強く出せるので、棒と月ラベルを揃え、選択月の円額と書き出し先がすぐ読めるかを優先する。 [日本の掲載ページ](https://apps.apple.com/jp/app/id6745430211) · [利益と費用の内訳](https://is1-ssl.mzstatic.com/image/thumb/PurpleSource211/v4/6a/21/a0/6a21a0d1-5fd4-b48c-971b-aeb0f9577e31/01-profit-sb10.png/320x480bb.jpg) · [登録時の確認](https://is1-ssl.mzstatic.com/image/thumb/PurpleSource211/v4/a3/4d/2e/a34d2e48-6d65-c87c-11dd-f5ac1ec6a8a2/02-capture.png/320x480bb.jpg) · [写真付き売上一覧](https://is1-ssl.mzstatic.com/image/thumb/PurpleSource211/v4/e4/e4/0a/e4e40ae0-2254-8a8a-1bbb-bac272f2637c/03-sales.png/320x480bb.jpg) · [商品在庫](https://is1-ssl.mzstatic.com/image/thumb/PurpleSource221/v4/05/f8/da/05f8daa2-a7a6-6faf-3526-b41b3c32d92d/04-inventory.png/320x480bb.jpg) · [月別推移](https://is1-ssl.mzstatic.com/image/thumb/PurpleSource221/v4/4a/23/fd/4a23fd98-4dbc-41f8-cca8-8943f4d6d8ae/06-trends.png/320x480bb.jpg)
