# 公開前の文字列監査

追跡対象50ファイルのうち50ファイルを確認した。認証情報の候補は0件。

`git ls-files` の追跡ファイル一覧を起点に、名前に token、key、secret、password、auth、credential が含まれる文字列リテラルの代入を大文字・小文字の区別なしで確認した。設定ファイルの引用符なしの文字列と近接する引数ラベルも確認した。6文字を超える値は先頭4文字だけを表示した。

| ファイルと行 | 該当行 | 判定 |
| --- | --- | --- |
| `.github/workflows/screenshots.yml:30` | <code>persist-credentials: false</code> | CI の設定値 |
| `.github/workflows/screenshots.yml:123` | <code>GITHUB_TOKEN: ${{ … }}</code> | 実行時に GitHub が供給するシークレットへの参照 |
| `.github/workflows/screenshots.yml:130` | <code>auth=$(printf 'x-ac…' "$GITHUB_TOKEN" &#124; base64 &#124; tr -d '\n')</code> | 実行時に受け取ったトークンからシェル変数を組み立てる処理 |
| `.github/workflows/screenshots.yml:132` | <code>export CI_SHOTS_HTTP_HEADER="Auth…"</code> | ヘッダーにシェル変数 <code>$auth</code> を展開 |
| `Sources/FurimaLedger/FurimaLedgerApp.swift:129` | <code>static let storageKey = &quot;ledg…&quot;</code> | identifier（端末内設定の保存キー） |
| `Sources/FurimaLedger/LegalLinks.swift:21` | <code>guard let value = Bundle.main.object(forInfoDictionaryKey: &quot;Lega…&quot;) as? String,</code> | identifier（設定値を取得するキー名） |
| `project.yml:45` | <code>INFOPLIST_KEY_CFBundleDisplayName: フリマ台帳</code> | identifier（アプリ表示名） |
| `project.yml:46` | <code>INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES</code> | identifier（ビルド設定） |
| `project.yml:62` | <code>INFOPLIST_KEY_CFBundleDisplayName: フリマ台帳</code> | identifier（ウィジェット表示名） |

`.github/workflows/screenshots.yml`、`.github/workflows/ios.yml`、`.gitignore` の確認は、専門担当がコミット `edd4e7c2` の原文を照合した記録に基づく。`.github/workflows/ios.yml` に該当行はなく、`.gitignore` は除外パターン2件で該当行はなかった。

## Publication allowlist

対象コミットまでの13件を公開スキャンの組み込みルールで確認し、検出は下表の1件だった。引用符内の原文から SHA-256 を再計算し、検出された指紋と照合した。

| SHA-256 | ファイルと行 | コミット | 値（先頭4文字） | 判定 |
| --- | --- | --- | --- | --- |
| `9ee2e455332126250ba0f6f7614fde34300b5ae285b85007c29d60a9a2853e69` | `.github/workflows/screenshots.yml:132` | `ae90bc0f08b2972ef86b5013c7206d85ccee9589` | `Auth…` | 許可。実行時に GitHub が供給するトークンから作ったシェル変数を参照するヘッダーで、固定の認証情報を含まない。 |
