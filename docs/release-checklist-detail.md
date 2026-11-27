# フリマ台帳の提出手順

## 署名とアーカイブ

- Certificates, Identifiers & Profilesでアプリ `app.furimaledger.ios` とウィジェット `app.furimaledger.ios.widget` のApp IDを登録し、両方に `group.app.furimaledger.ios` を割り当てます。App Store Connectではアプリ本体のBundle IDを選択します。[Apple Developer](https://developer.apple.com/account/resources/identifiers/list)
- App Storeへの提出で現在必須のXcode・SDKを使用します。macOSで `xcodegen generate` を実行します。[Appleの提出要件](https://developer.apple.com/news/upcoming-requirements/)
- 生成されたプロジェクトをXcodeで開き、アプリターゲットのRelease用ユーザ定義ビルド設定 `LEGAL_PAGES_BASE_URL` に公開Pages URLの `legal/` ディレクトリまでを入れます。ページのファイル名はアプリが付けます。アプリとウィジェットを同じチームで署名し、FurimaLedgerスキームをRelease設定でアーカイブします。初回はバージョン `1.0.0`、ビルド `1`。再アップロード時は `project.yml` のビルド番号を上げてから再生成します。再生成後は署名チームとURL設定も入れ直します。
- アーカイブでアプリ直下と `PlugIns/FurimaLedgerWidget.appex` 直下に各 `PrivacyInfo.xcprivacy` があり、両ターゲットのバージョンが一致することを確認します。Organizerでプライバシーレポートを生成し、収集とトラッキングの宣言を確認してから検証・アップロードします。[Appleのプライバシーレポート](https://developer.apple.com/documentation/bundleresources/privacy-manifest-files) · [ビルド提出](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)

## 購読商品の設定

| 日本語表示名 | 商品ID | 期間 | 日本の価格 |
| --- | --- | --- | --- |
| プロ月額 | `app.furimaledger.pro.monthly` | 1か月 | 480円 |
| プロ年額 | `app.furimaledger.pro.yearly` | 1年 | 4,800円 |

2026年11月27日に確定した日本の価格を `Subscriptions.storekit` に設定しています。年額は月額プラン12か月分（5,760円）より約17%お得です。

App Store Connectで「フリマ台帳 プロ」購読グループを作り、同じ機能を提供する2商品を同じサービスレベルに設定します。日本語の表示名・説明、販売地域、確定価格、審査用スクリーンショットを登録し、年額に2週間の無料体験を設定します。説明文の無料体験と実際の対象地域・期間を一致させます。[購読ガイド](https://developer.apple.com/help/app-store-connect/manage-subscriptions/offer-auto-renewable-subscriptions/) · [審査への提出](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-in-app-purchase/)

## 提出資料と受入確認

- 公開前に [アイコン制作仕様](app-store/icon-brief.ja.md) に沿った実画像を選び、AppIconに登録したアーカイブを用意します。アプリが対応するiPhone・iPad用のスクリーンショットと、購入画面の審査用画像を用意します。購入画面の画像は、この価格設定で撮影します。[スクリーンショットの仕様](https://developer.apple.com/help/app-store-connect/reference/screenshot-specifications/)
- プライマリ言語を日本語に設定します。[名前・サブタイトル・キーワード](app-store/metadata.ja.json)、[説明文](app-store/description.ja.md)、[プライバシー回答案](app-store/app-privacy.ja.md)、[審査メモ](app-store/review-notes.ja.md)を転記します。名前の利用可否はApp Store Connectで確認します。プライバシーポリシーとサポートの公開URL、年齢制限の回答、配信地域、審査連絡先、輸出コンプライアンスの回答を登録します。使用許諾契約はApple標準を使います。[審査ガイドライン 3.1.2・5.2](https://developer.apple.com/app-store/review/guidelines/)
- TestFlightまたは実機のStoreKitサンドボックスで審査メモの手順を通します。Xcodeから起動する場合はスキームのStoreKit Configurationを「None」にします。購入・復元、対象者の無料体験、対象外の価格表示、ウィジェットの更新を確認します。購入画面と「初期値の設定」から規約とポリシーを開き、さらに公開ページのリンクがログインなしで開くことを確認します。[StoreKitサンドボックス](https://developer.apple.com/help/app-store-connect/test-in-app-purchases/overview-of-testing-in-sandbox/)
- App Store Connectで対象ビルドと最初の購読2商品を初回バージョンに添付します。「審査に追加」から提出し、審査の連絡を受け取れるようにします。[App Reviewへの提出](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app-for-review/)
