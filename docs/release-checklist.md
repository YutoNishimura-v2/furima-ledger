# フリマ台帳の提出前チェック

1. **契約** Apple Developer Programに加入し、App Store Connectの「ビジネス」で有料アプリ契約を有効にし、銀行・税務情報を登録する。[加入](https://developer.apple.com/programs/enroll/) · [契約と支払い](https://appstoreconnect.apple.com/business)
2. **法務ページ** 公開リポジトリのSettings → Pagesで、既定ブランチの `/docs` を配信する。公開された `legal/privacy.html` と `legal/terms.html` をログインなしで開く。問い合わせを受け取れる公開HTTPS URLも確定する。[Pagesの設定](https://docs.github.com/ja/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)
3. **アプリと署名** App Store Connectでアプリを作成し、Xcodeでアプリ・ウィジェットを同じチームで署名する。[App ID・App Groups](https://developer.apple.com/account/resources/identifiers/list) · [App Store Connect](https://appstoreconnect.apple.com/apps) · [署名の詳細](release-checklist-detail.md#署名とアーカイブ)
4. **プロの商品と日本の価格** 同じ購読グループに2商品を登録する。プロ月額 **480円（仮）**、プロ年額 **4,800円（仮）** はローカル試験用。実際の価格を決めて登録する。年額には対象者向け14日間の無料体験を設定する。[商品設定の詳細](release-checklist-detail.md#購読商品の設定) · [Appleの購読設定](https://developer.apple.com/help/app-store-connect/manage-subscriptions/offer-auto-renewable-subscriptions/)
5. **提出** 署名済みビルド、スクリーンショット、日本語の文面、法務・サポートURL、審査連絡先を登録する。最初の購読2商品をバージョンに添付し、審査へ提出する。[提出資料と受入確認](release-checklist-detail.md#提出資料と受入確認) · [審査への提出](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app-for-review/)
