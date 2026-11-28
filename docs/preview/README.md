# 390px プレビュー画像（推測）

> [!NOTE]
> このフォルダの PNG は **推測** 用の HTML 近似レンダリングです。Windows 環境に Xcode / iOS シミュレータがないため、SwiftUI ソース（`Sources/`）の文言・階層・デモデータ（`ScreenshotDemo.swift`）とシステム風フォント・配色を静的 HTML に写し、ローカルのヘッドレス Chromium で 390×844px 描画したものであり、実際の iOS 描画ではありません。

## 含まれる画像

- `home-390.png` — ホーム画面（`tools/preview/home.html`）
- `sale-entry-390.png` — 売却記録画面（`tools/preview/sale-entry.html`）
- `year-report-390.png` は旧版の年間集計です。現在の年間集計は `tools/preview/year-report.html` で確認できます。
- `paywall-390.png` — 購入画面（`tools/preview/paywall.html`）

## 再生成コマンド

追加インストールやネットワーク通信なしで、Windows 上の既存 Chrome / Edge を使って再生成できます。

```powershell
node tools/preview/render.mjs
```
