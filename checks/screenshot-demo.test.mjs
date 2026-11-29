import assert from 'node:assert/strict';
import test from 'node:test';
import {
  allowsActiveItem, freeActiveItemLimit, includesInYearExport, minimumSaleYen,
  monthlyTotals, officialFees, sampleShipping, yearlyTotals,
} from './ledger.mjs';
import {
  readAppStoreDescription, readAppStoreReviewNotes, readAppStoreScreenshotInputs, readBenchmarkDoc, readLedgerSwiftSources,
  readLocalStoreKitCatalog, readPreviewHtmlPages, readScreenshotSources,
} from '../test/helpers/screenshot-sources.mjs';

test('demo seeding unwraps every failable Sale and reports an invalid fixture before recording', () => {
  const { domain, demo } = readScreenshotSources();
  assert.match(domain, /public struct Sale \{[^}]*?public init\?\(/s);

  const constructions = [...demo.matchAll(/\bSale\s*\(/g)];
  assert.ok(constructions.length > 0, 'Expected a demo Sale fixture');
  const guarded = [...demo.matchAll(
    /\bguard let (\w+)\s*=\s*Sale\([^{}]+?\)\s*else\s*\{\s*throw\b[^{}]+\}/g,
  )];
  for (const construction of constructions) {
    const binding = guarded.find((match) => match.index + match[0].indexOf('Sale(') === construction.index);
    assert.ok(binding, 'A failable Sale fixture must be unwrapped with a throwing guard');
    assert.match(demo.slice(binding.index + binding[0].length), new RegExp(`\\.record\\(${binding[1]}\\s*,`));
  }
});

test('Swift sale persistence and dated fee data match the Node checks', () => {
  const { domain } = readScreenshotSources();
  const app = readLedgerSwiftSources()['FurimaLedger/FurimaLedgerApp.swift'];
  assert.match(app, /status == \.sold \? recordedSale : nil/u);
  assert.match(app, /FeeRule\.applicable\(datedRates\?\[key\] \?\? \[\], on: date\)/u);
  assert.match(app, /rounding: feeRoundingKey[\s\S]+?effectiveFrom: feeEffectiveFrom, actualFee: actualFee/u);
  assert.match(domain, /price - fee - shipping - cost/u);
  assert.match(domain, new RegExp('minimumSaleYen = ' + minimumSaleYen + '\\b'));
  const table = domain.split('public static let official:')[1].split('public static func applicable')[0];
  const data = Object.fromEntries(Array.from(table.matchAll(/\.(\w+): \[(.+)\],/gu),
    ([, market, entries]) => [market, Array.from(
      entries.matchAll(/FeeRule\(effectiveFrom: (\d+), rate: (\d+|nil), rounding: \.(\w+)\)/gu),
      ([, effectiveFrom, rate, rounding]) => ({
        effectiveFrom: Number(effectiveFrom), rate: rate === 'nil' ? null : Number(rate), rounding,
      }),
    )]));
  assert.deepEqual(data, officialFees);
});

const swift = readLedgerSwiftSources();
const home = swift['FurimaLedger/HomeView.swift'];
const app = swift['FurimaLedger/FurimaLedgerApp.swift'];
const editors = swift['FurimaLedger/Editors.swift'];
const saleEditor = editors.split('struct SaleEditor: View {')[1].split('struct DefaultsEditor: View {')[0];

test('legacy custom marketplaces may save without shipping overrides for newly added methods', () => {
  const editor = swift['FurimaLedger/CustomMarketplaceEditor.swift'];
  assert.match(editor, /_costs = State\(initialValue: marketplace\?\.costs\.mapValues/u);
  assert.match(editor, /for method in ShippingMethod\.allCases \{\s*let input = costs\[method\.rawValue\] \?\? ""\s*if input\.trimmingCharacters\(in: \.whitespacesAndNewlines\)\.isEmpty \{ continue \}\s*guard let cost = Ledger\.yen\(input\) else \{\s*notice = "[^"]+"\s*return\s*\}\s*presets\[method\.rawValue\] = cost/u);
  assert.match(editor, /CustomMarketplace\(name: name, rate: marketplace\?\.rate, costs: presets\)/u);
  assert.match(editor, /Text\("空欄の場合は初期値を使います。"\)/u);
  assert.match(saleEditor, /customMarketplace\?\.costs\[option\.rawValue\] \?\? defaults\.cost\(for: option\)/u);
});

test('sale and settings use the same label for an unset shipping estimate', () => {
  assert.match(app, /costs\[method\.rawValue\] == nil \? "目安" : "設定値"/u);
  assert.match(saleEditor, /defaults\.costLabel\(for: option\)/u);
  assert.match(editors, /defaults\.costLabel\(for: method\)/u);
});

test('free shipping and other shipping do not insert zero or show it as an estimate', () => {
  assert.match(saleEditor, /presetCost == 0 \? "" : String\(presetCost\)/u);
  assert.match(saleEditor, /shippingOverride \?\? presetShippingText/u);
  assert.match(saleEditor, /if \(option == \.none \|\| option == \.other\) && presetCost\(for: option\) == 0 \{ return nil \}/u);
  assert.match(saleEditor, /if usesPresetShipping \{\s*if method == \.other && presetCost == 0 \{\s*Text\("送料が空欄の場合は0円で計算します。"\)\s*\} else if let label = presetLabel\(for: method\)/u);
});

test('automatic shipping follows marketplace settings without marking estimates as entered', () => {
  assert.match(saleEditor, /private var customMarketplace: CustomMarketplace\? \{ defaults\.customMarketplace\(for: marketplaceKey\) \}/u);
  assert.match(saleEditor, /method = option\s*shippingOverride = nil\s*shippingWasEntered = false/u);
  assert.match(saleEditor, /usesPresetShipping \? presetCost : Ledger\.yen\(shipping\)/u);
  assert.match(saleEditor, /let shippingCost,[\s\S]+?method: displayedShippingMethod,\s*manualCost: shippingCost,/u);
});

test('legacy positive shipping is classified consistently when editing and exporting', () => {
  assert.match(app, /var shippingMethod: ShippingMethod\? \{\s*shippingKey\.flatMap\(ShippingMethod\.init\(rawValue:\)\)\.map \{\s*Self\.shippingMethod\(\$0, for: shippingCost \?\? 0\)/u);
  assert.match(app, /method == \.none && amount > 0 \? \.other : method/u);
  assert.match(saleEditor, /shippingCost\.map \{ Item\.shippingMethod\(method, for: \$0\) \} \?\? method/u);
  assert.match(swift['FurimaLedger/YearView.swift'], /item\.shippingMethod\?\.title/u);
});

test('quick and inventory sale entry keep core inputs in the primary section', () => {
  assert.match(home, /case \.quickSale:\s*SaleEditor \{/u);
  assert.match(home, /case \.sale\(let item\):\s*SaleEditor\(item: item\)/u);
  assert.doesNotMatch(saleEditor, /nameInDetails/u);
  const [primary] = saleEditor.split('DisclosureGroup(');
  assert.match(primary, /TextField\("商品名", text: \$name\)/u);
  assert.match(primary, /YenField\(title: "売価（円）"/u);
  assert.match(primary, /YenField\(title: "売価（円）", value: \$price\)\s*YenField\(title: "仕入れ値（円）", value: \$purchase\)/u);
  assert.match(primary, /if original != nil \{\s*LabeledContent\("販売先"[\s\S]*?\} else \{\s*Picker\("販売先"/u);
  assert.match(primary, /YenField\(title: "梱包費（任意・円）", value: \$packing\)/u);
  assert.match(saleEditor, /_purchase = State\(initialValue: item\.map \{ String\(\$0\.purchaseCost\) \}/u);
  assert.match(saleEditor, /let cost = purchase\.isEmpty && item == nil \? 0 : Ledger\.yen\(purchase\)[\s\S]+?cost: cost,/u);
  assert.match(saleEditor, /target\.purchaseCost = sale\.cost\s*target\.marketplaceKey = marketplaceKey\s*let recordedMethod/u);
  assert.match(primary, /\.accessibilityLabel\("配送方法"\)[\s\S]+?shippingField/u);
  assert.match(saleEditor, /Binding\(get: \{ shipping \}, set: \{ value in\s*shippingOverride = value\s*shippingWasEntered = !value\.isEmpty/u);
  assert.match(primary, /shippingField[\s\S]+?if requiresActualFee \{\s*YenField\(title: "実際の手数料（円）"/u);
  assert.match(saleEditor, /if original != nil, let enteredName \{ target\.name = enteredName \}/u);
});

test('Swift delivery presets match the checked domestic prices', () => {
  const { domain } = readScreenshotSources();
  const methods = domain.split('public enum ShippingMethod:')[1].split('public enum Plan')[0];
  const order = methods.split('public var id:')[0].match(/^\s*case .+$/gmu)
    .flatMap(line => line.trim().slice(5).split(/,\s*/u));
  assert.deepEqual(order, [
    'nekopos', 'yuPacketPost', 'yuPacketPostMini', 'compactParcel', 'parcel60',
    'none', 'other', 'small', 'parcel',
  ]);
  assert.match(saleEditor, /Menu \{\s*ForEach\(ShippingMethod\.allCases\)/u);
  for (const [method, cost] of Object.entries(sampleShipping)) {
    if (method === 'none' || method === 'other') continue;
    assert.match(methods, new RegExp(`case \\.${method}: ${cost}\\b`, 'u'));
  }
  assert.match(methods, /case \.none, \.other: 0/u);
});

test('an unconfirmed rate stays visible in settings and in a saved actual-fee breakdown', () => {
  const { domain } = readScreenshotSources();
  assert.match(domain, /var rateLabel: String \{ rate\.map[^\n]+\?\? "要確認"/u);
  assert.match(editors, /rule\?\.rateLabel \?\? "要確認"/u);
  assert.match(saleEditor, /sale\.feeRate == nil \? "手数料率は要確認・取引画面の手数料を使用"/u);
});

test('an opted-in fee estimate previews and persists with estimate provenance', () => {
  const { domain } = readScreenshotSources();
  assert.match(domain, /case \.actualOnly: return nil/u);
  assert.match(domain, /func estimatedFee\(for price: Int\) -> Int\? \{\s*rate\.flatMap \{ FeeRounding\.estimatedDown\.fee\(for: price, rate: \$0\) \}/u);
  assert.match(domain, /case \.down, \.estimatedDown: return product \/ Ledger\.fullRate/u);
  assert.match(saleEditor, /rule\?\.estimatedFee\(for: amount\)/u);
  assert.match(saleEditor, /Toggle\("参考値[\s\S]+?取引画面で実際の金額を確認/u);
  assert.match(saleEditor, /requiresActualFee && actualFee\.isEmpty && usesEstimatedFee && estimatedFee != nil/u);
  assert.match(saleEditor, /rounding: usesFeeEstimate \? \.estimatedDown : rounding[\s\S]+?actualFee: Ledger\.yen\(actualFee\)/u);
  assert.match(swift['FurimaLedger/FurimaLedgerApp.swift'], /feeRoundingKey = sale\.rounding\.rawValue/u);
});

test('fee errors explain how to supply a zero fee and reject amounts above the sale price', () => {
  assert.match(saleEditor, /if requiresActualFee && actualFee\.isEmpty && !usesFeeEstimate \{\s*notice = "[^"]+0円[^"]*"\s*return/u);
  assert.match(saleEditor, /Ledger\.yen\(actualFee\)\.map \{ \$0 <= salePrice \} != true[\s\S]+?notice = "[^"]+売価[^"]*"\s*return/u);
});

test('the home list shows only period profit in its first card and keeps the other metrics in disclosure', () => {
  const app = swift['FurimaLedger/FurimaLedgerApp.swift'];
  const domain = swift['LedgerDomain/Ledger.swift'];
  assert.match(app, /struct ProfitAmount: View[\s\S]+?\.font\(\.largeTitle\.weight\(\.semibold\)\)/u);
  const beforeList = home.split('var body: some View')[1].split('List {')[0];
  assert.match(beforeList, /TimelineView\(\.everyMinute\)/u);
  assert.match(beforeList, /Ledger\.periodSummary\(sales, period: summaryPeriod, asOf: timeline\.date\)/u);
  const section = home.split('List {')[1].split('if let notice')[0];
  const [headline, actions] = section.trim().split(/\n\s+Section \{/u);
  assert.match(headline, /^Section \{\s*ProfitAmount\(\s*title: Ledger\.periodTitle\(period: summaryPeriod, asOf: timeline\.date\),\s*amount: summary\.current\.profit\s*\)/u);
  assert.doesNotMatch(headline, /\b(?:Text|Button|Picker|NavigationLink|DisclosureGroup)\(/u);
  const [controls, details] = actions.split('DisclosureGroup("集計の内訳")');
  assert.match(controls, /screen = \.quickSale[\s\S]+Text\("売れた"\)[\s\S]+periodControl/u);
  assert.doesNotMatch(controls, /summary\.current/u);
  assert.ok(details.includes('Text("売上 \\(yenText(summary.current.sales))")'));
  assert.match(details, /Text\(summary\.marginChipText\)/u);
  assert.match(details, /Ledger\.changeText\(summary\.change\.profit, period: summaryPeriod\)/u);
  for (const label of ['仕入れ', '送料', '手数料', '梱包']) {
    assert.ok(details.includes(`BreakdownRow(title: "${label}"`), `Missing breakdown row ${label}`);
  }
  for (const card of ['件数', '平均利益', '総費用']) {
    assert.ok(details.includes(`title: "${card}"`), `Missing metric card ${card}`);
  }
  assert.doesNotMatch(section, /title: "純利益"/u);
  assert.match(home, /Section\("取引履歴"\) \{\s*ForEach\(history\.prefix\(10\)\)/u);
  assert.match(home, /NavigationLink\("すべての取引履歴を見る"\) \{\s*List\(history\)/u);
  assert.match(domain, /case \.month: "\\\(calendar\.component\(\.month, from: date\)\)月の利益"\s*case \.year: "\\\(calendar\.component\(\.year, from: date\)\)年の利益"/u);
  assert.match(domain, /static func periodSummary\(_ sales: \[Sale\], period: SummaryPeriod, asOf date: Date\) -> PeriodSummary/u);
  assert.match(domain, /static func roundTenthsPercent\(/u);
  assert.match(domain, /static func changeText\(/u);
  assert.match(domain, /"利益率 \\\(marginText\)"/u);
});

test('the empty summary explains the absence of sales and shares the same quick sale action', () => {
  const emptyBranch = home.split('if summary.current.count == 0 {')[1].split('}')[0];
  assert.equal([...emptyBranch.matchAll(/\bText\(/gu)].length, 1);
  assert.match(emptyBranch, /まだありません。"\)/u);
  assert.equal([...home.matchAll(/\.accessibilityIdentifier\("売れた"\)/gu)].length, 1);
});

test('the sale profit preview is pinned at the top and deductions stay folded', () => {
  assert.match(saleEditor, /if let sale \{\s*DisclosureGroup\("利益の内訳"\) \{\s*Text\(feeDescription\(sale\)\)[\s\S]+?LabeledContent\("手数料"[\s\S]+?LabeledContent\("送料"[\s\S]+?LabeledContent\("仕入れ値"/u);
  assert.match(saleEditor, /\.safeAreaInset\(edge: \.top, spacing: 0\) \{\s*if let sale \{\s*ProfitAmount\(title: "利益", amount: sale\.profit\)/u);
});

test('both reversal actions save the new state and aggregation consumes sold records', () => {
  const year = swift['FurimaLedger/YearView.swift'];
  assert.match(saleEditor, /\.confirmationDialog\([^\n]+\n[^\n]+reverse\(\.cancelled\)[^\n]+\n[^\n]+reverse\(\.returned\)/u);
  assert.match(saleEditor, /item\.statusKey = status\.rawValue\s+if saveLedger\(context\)/u);
  assert.match(home, /let sales = realItems\.compactMap\(\\\.sale\)/u);
  assert.match(year, /\.compactMap\(\\\.sale\)/u);
});

test('first launch labels the sample as excluded before and after showing it', () => {
  assert.match(home, /Section\("サンプル（集計対象外）"\)[\s\S]+?itemLabel\(sample, defaults: defaults\)/u);
  assert.match(home, /else if realItems\.isEmpty \{\s*Button\("サンプルを表示（集計対象外）"\) \{ addSample\(\) \}/u);
  assert.match(home, /let realItems = items\.filter \{ \$0\.isSample != true \}[\s\S]+?let sales = realItems\.compactMap\(\\\.sale\)/u);
});

test('required fee help explains zero before the first save attempt', () => {
  assert.match(saleEditor, /if requiresActualFee \{\s*YenField\(title: "実際の手数料（円）"[\s\S]+?Text\("\\\(feeConfirmation\)。実際の金額は取引画面で確認できます。手数料が無料なら0円を入力してください。"\)/u);
});

test('empty past months do not open a sale prefilled with today', () => {
  assert.match(home, /Text\("この月の売上はありません"\)\s*if calendar\.isDate\(month, equalTo: \.now, toGranularity: \.month\) \{\s*Button\("売れた商品を記録", action: sell\)/u);
});

const year = swift['FurimaLedger/YearView.swift'];
const paywall = swift['FurimaLedger/PaywallView.swift'];

test('paywall closes the grid row and its helper before declaring the offer row', () => {
  assert.match(paywall, /private func comparisonRow\([^\n]+\{\s*if stacksFeatures \{[^{}]+\}\s*GridRow \{\s*if !stacksFeatures \{ Text\(feature\) \}[^{}]*\r?\n {8}\}\r?\n {4}\}\s+private func offerRow/u);
});

test('the paywall keeps demo prices separate from StoreKit purchase availability', () => {
  assert.match(paywall, /private func displayPrice[\s\S]+?if isDemo \{[\s\S]+?environment\[offer\.id\][\s\S]+?return value\.map\(yenText\)\s*\}\s*return products\[offer\.id\]\?\.displayPrice/u);
  assert.match(paywall, /\.disabled\(isDemo \|\| loading \|\| busy \|\| products\[selected\.id\] == nil\)/u);
  assert.match(paywall, /if isDemo \{\s*Text\(demoNotice\)/u);
  assert.match(paywall, /Text\("無料"\)\.accessibilityIdentifier\("paywall-free-heading"\)/u);
});

test('both offers and the renewal terms use compatibility mapping for their labels', () => {
  const { uiTests } = readAppStoreScreenshotInputs();
  assert.ok(/label\.precomposedStringWithCompatibilityMapping\s*\.contains\(expected\.precomposedStringWithCompatibilityMapping\)/u.test(uiTests),
    'The actual label and expected text must both normalize Japanese yen glyphs');
  assert.ok(uiTests.includes('paywallLabelContains(yearly.label, "¥4,800 / 年")'));
  assert.ok(uiTests.includes('paywallLabelContains(monthly.label, "¥480 / 月")'));
  assert.ok(/for text in \["無料期間が終わると¥4,800 \/ 年で自動更新"[^\n]*\{\s*XCTAssertTrue\(paywallLabelContains\(renewal\.label, text\)/u.test(uiTests));
});

test('the renewal capture keeps the disabled restore explanation in view', () => {
  const { uiTests } = readAppStoreScreenshotInputs();
  // Only the accessibility size may drop the reason: the group is taller than the viewport there.
  assert.ok(/scrollPaywall\(toShow: accessibilitySize \? \[renewal, restore\] : \[reason, renewal, restore\],\s+in: viewport, app: app\)[\s\S]+?capture\("paywall-renewal", theme: theme, when: restore\)/u.test(uiTests));
});

test('the accessibility paywall shows the prices and the purchase reason as separate groups', () => {
  const { uiTests } = readAppStoreScreenshotInputs();
  assert.ok(/if accessibilitySize \{\s+scrollPaywall\(toShow: \[yearly, monthly\][^\n]+\n\s+capture\("paywall-offers", theme: theme, when: monthly\)\s+scrollPaywall\(toShow: \[purchase, reason\]/u.test(uiTests));
  assert.ok(/scrollPaywall\(toShow: \[yearly, monthly, purchase, reason\][^\n]+\n\s+capture\("paywall-offers", theme: theme, when: reason\)/u.test(uiTests));
});

test('the sold-CSV label is not localized into a grouped year', () => {
  assert.ok(year.includes('Text(verbatim: "\\(selectedYear)年の売却済みCSVを書き出す（\\(soldExportCount)件）")'));
  // Run #16 showed "2,026年": a year interpolated into a localized literal gets a thousands separator.
  const localized = /\b(?:Text|Label|Button|Section|Toggle)\(\s*"[^"\n]*\\\((?:selectedYear|\$0|year)\)/u;
  assert.doesNotMatch(year, localized);
  assert.match('Text("\\(selectedYear)年")', localized);
});

test('the home footer links are reached with batched flings, enough of them for the largest text size', () => {
  const { uiTests } = readAppStoreScreenshotInputs();
  const footer = /private func tapHomeFooter[\s\S]*?\n    \}\n/u.exec(uiTests)?.[0] ?? '';
  const match = /for _ in 0\.\.<(\d+) \{\s+if link\.exists && link\.isHittable \{ break \}\s+for _ in 0\.\.<(\d+) \{ app\.swipeUp\(velocity: \.fast\) \}/u.exec(footer);
  assert.ok(match, 'rounds of fast swipes with one check per round');
  // Run #16: twelve single default-speed swipes reached the link at the first accessibility size only.
  assert.ok(Number(match[1]) * Number(match[2]) >= 24, 'at least two times the swipes that failed');
  assert.ok(Number(match[2]) >= 2, 'each round swipes more than once, because every check snapshots the tree');
});

test('the largest accessibility size repeats only the opening view of the year and inventory screens', () => {
  const { uiTests } = readAppStoreScreenshotInputs();
  for (const dark of ['false', 'true']) {
    for (const call of ['verifyYear', 'captureInventory']) {
      assert.ok(uiTests.includes(`${call}(theme: nil, dark: ${dark}, size: "UICTContentSizeCategoryAccessibilityXXXL", openingOnly: true)`),
        `${call} dark ${dark} must be opening-only at XXXL`);
    }
  }
  const yearBody = /private func verifyYear[\s\S]*?\n    \}\n/u.exec(uiTests)?.[0] ?? '';
  assert.match(yearBody, /XCTAssertFalse\(app\.staticTexts\["利益率"\]\.exists\)\s+if openingOnly \{ return \}\s+let picker/u);
  const inventoryBody = /private func captureInventory[\s\S]*?\n    \}\n/u.exec(uiTests)?.[0] ?? '';
  assert.match(inventoryBody, /XCTAssertTrue\(rate\.waitForExistence[^\n]+\n\s+if openingOnly \{ return \}\s+let oldest/u);
});

test('the accessibility shipping flow does not look for the manual item in the long menu', () => {
  const { uiTests } = readAppStoreScreenshotInputs();
  assert.ok(uiTests.includes('verifyShipping(in: app, theme: theme, repeatsManualChoice: false)'));
  assert.match(uiTests, /tap\(method\)\s+if repeatsManualChoice \{\s+tap\(app\.buttons\["手入力"\]\)[\s\S]+?tap\(method\)\s+\}\s+let preset/u);
  assert.ok(uiTests.includes('verifyShipping(in: app, theme: theme)'), 'the default size keeps the manual re-selection');
});

test('long forms are scrolled by the measured distance, not by thirty small drags', () => {
  const { uiTests } = readAppStoreScreenshotInputs();
  const paywallScroll = /private func scrollPaywall[\s\S]*?\n    \}\n/u.exec(uiTests)?.[0] ?? '';
  assert.match(paywallScroll, /scrollContent\(by: \(top \+ bottom\) \/ 2 - viewport\.midY, in: viewport, app: app\)/u);
  assert.match(paywallScroll, /if bottom - top > viewport\.height \{ break \}/u);
  assert.doesNotMatch(paywallScroll, /0\.\.<30/u);
  const reveal = /private func reveal\([\s\S]*?\n    \}\n/u.exec(uiTests)?.[0] ?? '';
  assert.match(reveal, /scrollContent\(by: element\.frame\.midY - viewport\.midY, in: viewport, app: app\)/u);
  assert.doesNotMatch(reveal, /dy: 0\.40/u);
});

test('the App Store listing describes the free annual report and both Pro restrictions', () => {
  const description = readAppStoreDescription();
  assert.match(description, /無料で[^。\n]*当年の年間集計とグラフを閲覧できます。/u);
  assert.match(description, /プロプランでは[^。\n]*過去の年の集計、CSV共有/u);
});

test('App Review notes lead through the free report before opening the CSV paywall', () => {
  const notes = readAppStoreReviewNotes();
  assert.match(notes, /初回起動後[^。\n]*「売上を記録する」[^。\n]*当月のテスト取引/u);
  assert.match(notes, /「年間集計・CSV」[^。\n]*購入前[^。\n]*当年の集計とグラフ[^。\n]*。[^。\n]*「書き出し」[^。\n]*「年間集計・CSVのプランを見る」/u);
  assert.match(notes, /購入後[^。\n]*過去の年[^。\n]*CSVを書き出せます/u);
});

test('annual report renders twelve monthly totals and offers both export scopes', () => {
  const domain = swift['LedgerDomain/Ledger.swift'];
  assert.match(year, /else \{\s*Button\("年間集計・CSVのプランを見る"\) \{ showingPaywall = true \}/u);
  assert.match(year, /Ledger\.yearlyMonthlyTotals\(sales, year: selectedYear\)/u);
  assert.match(year, /MonthlyProfitChart\(months: months\)/u);
  assert.match(year, /DisclosureGroup\("月別の売上・総費用・利益"[\s\S]+?ForEach\(months\.indices[\s\S]+?Text\("\\\(index \+ 1\)月"\)[\s\S]+?totals\.sales[\s\S]+?totals\.expenses[\s\S]+?totals\.profit/u);
  // Bars sit on whole-month values and their labels are anchored there, not between ticks.
  assert.match(year, /BarMark\(x: \.value\("月", Double\(number\)\)[\s\S]+?AxisValueLabel\(centered: false, anchor: \.top\)/u);
  assert.match(year, /Text\("\\\(month\)月の利益 \\\(yenText\(profit\)\)"\)/u);
  assert.match(year, /Button\(action: jumpToExport\)[\s\S]+?ProfitAmount\(title: "年間の利益"[\s\S]+?\.id\(exportDestination\)/u);
  assert.match(domain, /Array\(repeating: Totals\(\), count: 12\)/u);
  assert.match(year, /exportCSV\(\.sold\(year: selectedYear\)\)[\s\S]+?exportCSV\(\.allItems\)/u);
  assert.match(year, /Ledger\.includesInYearExport\(status: \$0\.status, soldAt: \$0\.sale\?\.date, year: year\)/u);
  assert.match(domain, /guard status == \.sold, let soldAt else \{ return false \}\s+return calendar\.component\(\.year, from: soldAt\) == year/u);
  assert.match(domain, /calendar\.timeZone = TimeZone\(secondsFromGMT: 9 \* 3_600\)/u);
});

test('CSV export includes packing cost column before profit', () => {
  const yearSource = readLedgerSwiftSources()['FurimaLedger/YearView.swift'];
  const csv = yearSource.split('struct LedgerCSV:')[1];
  assert.match(csv, /"送料（円）",\s*"梱包費（円）",\s*"利益（円）"/u);
  assert.match(csv, /sale\.map \{ String\(\$0\.packing\) \} \?\? ""[\s\S]+?item\.sale\.map \{ String\(\$0\.profit\) \}/u);
});

test('report paywall leads with annual totals and CSV', () => {
  assert.match(year, /\.sheet\(isPresented: \$showingPaywall\) \{ PaywallView\(fromAnnualReport: true\) \}/u);
  assert.match(paywall, /Text\(fromAnnualReport \? "過去の年の集計・CSV書き出し" : "商品を上限なく登録"\)/u);
  assert.match(paywall, /Text\("在庫登録の上限なし、年次CSV、利益ウィジェット"\)/u);
  assert.match(paywall, /Text\(purchaseTitle\)\s*\.frame\(maxWidth: \.infinity, minHeight: 48\)\s*\}\s*\.buttonStyle\(\.borderedProminent\)/u);
  assert.match(paywall, /if let yearlySavingsText \{\s*DisclosureGroup\("年額プランの内訳"\) \{\s*Text\(yearlySavingsText\)/u);
  assert.match(paywall, /let equivalent = yearlyPrice \/ 12/u);
  assert.match(paywall, /equivalent\.formatted\(yearlyProduct\.priceFormatStyle\)/u);
  assert.match(paywall, /private func demoPrice[\s\S]+?guard isDemo, let value = ProcessInfo\.processInfo\.environment/u);
  assert.match(paywall, /let twelveMonthlyPayments = monthlyPrice \* 12/u);
  assert.match(paywall, /guard yearlyPrice < twelveMonthlyPayments else \{ return equivalentText \}/u);
  assert.match(paywall, /\(twelveMonthlyPayments - yearlyPrice\) \/ twelveMonthlyPayments/u);
  const description = readAppStoreDescription();
  for (const label of ['梱包費', '利益率', '売上に占める割合', '月別・年別', '前月・前年']) {
    assert.ok(description.includes(label), label);
  }
});

test('annual access and the plan comparison distinguish this year from past years', () => {
  assert.match(year, /let selectedYear = isPro && years\.contains\(year\) \? year : currentYear/u);
  assert.match(year, /private func exportCSV[^{}]+\{\s*guard subscriptions\.plan\.allowsProFeatures else \{/u);
  const preview = readPreviewHtmlPages()['paywall.html'];
  assert.match(paywall, /comparisonRow\("年間集計", free: "当年", pro: "すべての年"\)/u);
  assert.match(preview, /<th scope="row">年間集計<\/th><td>当年<\/td><td>すべての年<\/td>/u);
});

test('the sale preview uses the current Nekopos estimate and matching profit', () => {
  const preview = readPreviewHtmlPages()['sale-entry.html'];
  const shipping = sampleShipping.nekopos;
  const profit = 2400 - 240 - 500 - shipping;
  assert.ok(preview.includes('ネコポス・¥' + shipping + '（目安）'));
  assert.ok(preview.includes('送料の初期値は¥' + shipping + '（目安）です。'));
  assert.ok(preview.includes('class="field-value mono">' + shipping + '</span>'));
  assert.ok(preview.includes('+¥' + profit.toLocaleString('ja-JP')));
});

test('the Japanese StoreKit catalog has the confirmed auto-renewing prices', () => {
  const catalog = JSON.parse(readLocalStoreKitCatalog());
  assert.equal(catalog.settings._storefront, 'JPN');
  assert.deepEqual(catalog.products, []);
  assert.deepEqual(catalog.nonRenewingSubscriptions, []);
  assert.equal(catalog.subscriptionGroups.length, 1);
  const offers = catalog.subscriptionGroups[0].subscriptions;
  assert.equal(offers.length, 2);
  for (const [interval, period, price, name] of [
    ['monthly', 'P1M', '480', 'プロ月額'],
    ['yearly', 'P1Y', '4800', 'プロ年額'],
  ]) {
    const offer = offers.find(({ productID }) => productID === 'app.furimaledger.pro.' + interval);
    assert.ok(offer, interval);
    assert.equal(offer.type, 'RecurringSubscription');
    assert.equal(offer.recurringSubscriptionPeriod, period);
    assert.equal(offer.displayPrice, price);
    assert.equal(offer.localizations.find(({ locale }) => locale === 'ja')?.displayName, name);
  }

  const monthlyPrice = Number(offers.find(({ recurringSubscriptionPeriod }) => recurringSubscriptionPeriod === 'P1M').displayPrice);
  const yearlyPrice = Number(offers.find(({ recurringSubscriptionPeriod }) => recurringSubscriptionPeriod === 'P1Y').displayPrice);
  const yen = new Intl.NumberFormat('ja-JP');
  const monthlyTotal = monthlyPrice * 12;
  const saving = Math.round((monthlyTotal - yearlyPrice) / monthlyTotal * 100);
  const listedPrices = `月額${yen.format(monthlyPrice)}円、年額${yen.format(yearlyPrice)}円`;
  const discount = `約${saving}%お得`;
  const description = readAppStoreDescription();
  const { copy } = readAppStoreScreenshotInputs();
  for (const text of [description, copy]) {
    assert.ok(text.includes(listedPrices));
    assert.ok(text.includes(discount));
  }
  assert.ok(description.includes(`12か月分（${yen.format(monthlyTotal)}円）`));

  const preview = readPreviewHtmlPages()['paywall.html'];
  assert.ok(preview.includes(`¥${yen.format(monthlyPrice)} / 月`));
  assert.ok(preview.includes(`¥${yen.format(yearlyPrice)} / 年`));
  assert.ok(preview.includes(discount));
});

test('the store keyword budget and screenshot copy are ready for review', () => {
  const { metadata, copy } = readAppStoreScreenshotInputs();
  const keywordCount = [...metadata.searchTerms].length;
  assert.ok(keywordCount >= 80 && keywordCount <= 100, keywordCount);
  const captions = [...copy.matchAll(/^## \d+\. [^\n]+\r?\n- \*\*見出し\*\*: \S[^\n]*\r?\n- \*\*サブコピー\*\*: \S/gmu)];
  assert.ok(captions.length >= 5);
});

test('paywall states the charge at confirmation outside the trial branch', () => {
  assert.match(paywall, /if selected == \.yearly && hasYearlyTrial \{\s*return "[^"]*無料期間が終わると[^"]*" \+ cancellation\s*\}\s*return "購入確定時に\\\(price\)がApple Accountに請求され、\\\(pricePerInterval\)で自動更新されます。" \+ cancellation/u);
});

test('Swift message strings contain Japanese recovery actions and no raw error text', () => {
  const sources = Object.values(readLedgerSwiftSources()).join('\n');
  const literals = sources.match(/"(?:\\.|[^"\\\n])*"/gu);
  const rawError = /localizedDescription|localizedFailureReason|debugDescription|reflecting:\s*\w*error|\\\((?:error|err)\b|NSError|NSCocoaErrorDomain|SQLITE_FULL|No space left on device|\bE_[A-Z_]+\b/iu;
  for (const literal of literals) assert.doesNotMatch(literal, rawError);
  for (const message of [
    '写真の使用が許可されていません。写真を選ぶか、写真なしで保存してください。',
    '写真へのアクセスは限定されています。写真を選ぶか、設定で許可する写真を変更してください。',
    '書き出せませんでした。別の保存先を選び、もう一度お試しください。',
    '保存できませんでした。空き容量を確認して、もう一度お試しください。',
  ]) assert.ok(literals.includes(JSON.stringify(message)), message);
});

test('Swift empty views expose actions and profit and item rows have spoken labels', () => {
  const sources = readLedgerSwiftSources();
  const home = sources['FurimaLedger/HomeView.swift'];
  const year = sources['FurimaLedger/YearView.swift'];
  const app = sources['FurimaLedger/FurimaLedgerApp.swift'];
  assert.match(home, /if rows\.isEmpty[\s\S]+?Button\("絞り込みを解除"[\s\S]+?Button\("在庫の商品を追加", action: add\)/u);
  assert.match(year, /Text\("この年の売上はありません"\)\s+Button\("売れた商品を記録", action: sell\)/u);
  assert.match(year, /Text\("書き出せる商品がありません"\)\s+\.id\(exportDestination\)\s+Button\("商品を追加", action: add\)/u);
  assert.match(app, /"マイナス" : amount > 0 \? "プラス"/u);
  assert.match(app, /accessibilityLabel\(Text\("\\\(title\)、\\\(spokenProfit\(amount\)\)"\)\)/u);
  assert.match(home, /accessibilityLabel\(Text\(item\.ledgerRowLabel\)\)/u);
});

test('repeat sale clears transaction fields only after the save succeeds', () => {
  assert.match(saleEditor, /if item == nil \{\s*Button\("保存して次の売却へ"\) \{ submit\(continueEntry: true\) \}/u);
  assert.match(saleEditor, /guard saveLedger\(context\) else \{\s*notice = saveError\s*return\s*\}\s*if continueEntry \{/u);
  const reset = saleEditor.split('if continueEntry {')[1].split('loadRecentShipping()')[0];
  assert.match(reset, /name = ""\s*price = ""/u);
  assert.match(reset, /if method != recordedMethod && \(shippingOverride \?\? ""\)\.isEmpty \{\s*shippingOverride = String\(sale\.shipping\)\s*\}\s*method = recordedMethod/u);
  assert.equal([...reset.matchAll(/\bshippingOverride = /gu)].length, 1);
  assert.match(reset, /actualFee = ""\s*usesEstimatedFee = false\s*purchase = ""\s*date = \.now/u);
});

test('active inventory can be searched by name and sold directly from the matching row', () => {
  assert.match(home, /InventoryView\(edit: \{ screen = \.item\(\$0\) \}, sell: \{ screen = \.sale\(\$0\) \}/u);
  assert.match(home, /let rows = activeItems\.filter[\s\S]+?item\.name\.localizedStandardContains\(term\)/u);
  assert.match(home, /ForEach\(rows\)[\s\S]+?Button \{ sell\(item\) \} label:/u);
  const inventory = home.split('struct InventoryView: View')[1];
  assert.match(inventory, /List \{\s*Section \{\s*TextField\("商品名で検索", text: \$searchText\)/u);
  assert.doesNotMatch(inventory, /\.searchable\(/u);
});

test('inventory rows show listing price and marketplace and offer a cancellable local reminder', () => {
  const inventory = home.split('struct InventoryView: View')[1];
  assert.match(inventory, /let market = defaults\.marketplaceTitle\(for: item\.marketplaceKey\)/u);
  assert.match(inventory, /Text\("出品 \\\(yenText\(item\.listingPrice\)\)[^"]+\\\(market\)"\)/u);
  assert.match(inventory, /Button\(reminderScheduled \? "見直し通知を取り消す" : "24時間後に知らせる"\) \{\s*updatingReminder = true\s*Task \{ await updateReminder\(\) \}/u);
  assert.match(inventory, /let center = UNUserNotificationCenter\.current\(\)[\s\S]+?center\.removePendingNotificationRequests\(withIdentifiers: \[reminderID\]\)[\s\S]+?guard try await center\.requestAuthorization[\s\S]+?UNTimeIntervalNotificationTrigger\(timeInterval: 24 \* 60 \* 60, repeats: false\)[\s\S]+?try await center\.add\(UNNotificationRequest\(identifier: reminderID, content: content, trigger: trigger\)\)/u);
});

test('shipment and rating states consume quota but stay outside completed sale totals and export', () => {
  const domain = swift['LedgerDomain/Ledger.swift'];
  const statusSource = domain.split('public enum ItemStatus:')[1].split('public enum ShippingMethod:')[0];
  const activeCases = statusSource.match(/case ([.\w, ]+): true/u)[1].split(', ').map(value => value.slice(1));
  assert.deepEqual(activeCases, ['inStock', 'listed', 'awaitingShipment', 'awaitingRating']);
  assert.match(editors, /Picker\("状態", selection: \$status\) \{\s*ForEach\(\[ItemStatus\.inStock, \.listed, \.awaitingShipment, \.awaitingRating, \.sold\]/u);
  assert.match(editors, /status\.isActive, item\?\.status\.isActive != true/u);
  for (const [index, binding] of ['stock', 'listed', 'shipping', 'rating'].entries()) {
    assert.ok(editors.includes('let ' + binding + ' = ItemStatus.' + activeCases[index] + '.rawValue'));
    assert.ok(editors.includes('$0.statusKey == ' + binding));
  }
  assert.match(editors, /context\.fetchCount\(active\)[\s\S]+?allowsActiveItem\(activeCount: activeCount\)/u);
  assert.match(domain, new RegExp('freeActiveItemLimit = ' + freeActiveItemLimit + '\\b'));
  assert.match(domain, /case \.free: activeCount < Self\.freeActiveItemLimit/u);
  const statuses = [...Array(28).fill('listed'), 'awaitingShipment', 'awaitingRating', 'sold', 'returned'];
  const active = statuses.filter(status => activeCases.includes(status)).length;
  assert.equal(active, 30);
  assert.equal(allowsActiveItem('free', active - 1), true);
  assert.equal(allowsActiveItem('free', active), false);

  const date = new Date('2026-11-15T00:00:00+09:00');
  const transactions = statuses.slice(-4).map(status => ({ status, date, price: 1000, fee: 100, shipping: 200, profit: 700 }));
  assert.equal(monthlyTotals(transactions, date).profit, 700);
  assert.equal(yearlyTotals(transactions, 2026).total.profit, 700);
  assert.deepEqual(transactions.filter(({ status }) => includesInYearExport(status, date, 2026)).map(({ status }) => status), ['sold']);
});

test('the aging toggle counts all eligible active stock with the same threshold as the filter', () => {
  assert.match(home, /let agedIDs = Set\(activeItems\.filter \{ daysInStock\(\$0, asOf: date\) > Ledger\.longUnsoldDays \}\.map\(\\\.persistentModelID\)\)/u);
  assert.match(home, /!onlyLongUnsold \|\| agedIDs\.contains\(item\.persistentModelID\)/u);
  assert.ok(home.includes('Toggle("長く売れていない \\(agedIDs.count)件", isOn: $onlyLongUnsold)'));
});

test('month end shows one profit amount with the selected month deductions inside', () => {
  assert.match(home, /let totals = Ledger\.monthlyTotals\(sales, containing: month\)/u);
  assert.match(home, /if hasSales \{\s*DisclosureGroup \{\s*LabeledContent\("売上", value: yenText\(totals\.sales\)\)\s*LabeledContent\("手数料", value: yenText\(totals\.fees\)\)\s*LabeledContent\("送料", value: yenText\(totals\.shipping\)\)\s*LabeledContent\("仕入れ値", value: yenText\(totals\.cost\)\)\s*LabeledContent\("梱包費", value: yenText\(totals\.packing\)\)\s*\} label: \{\s*ProfitAmount\(title: "利益", amount: totals\.profit\)/u);
});

test('recent shipping is an explicit choice sourced from one confirmed, same-market sale', () => {
  assert.match(saleEditor, /let predicate = Predicate<Item> \{ item in/u);
  assert.match(saleEditor, /let sameMarket = Expression\.Equal\(\s*lhs: Expression\.KeyPath\(root: item, keyPath: \\Item\.marketplaceKey\),\s*rhs: Expression\.Value\(market\)/u);
  assert.match(saleEditor, /let isSold = Expression\.Equal\(\s*lhs: Expression\.KeyPath\(root: item, keyPath: \\Item\.statusKey\),\s*rhs: Expression\.Value\(sold\)/u);
  assert.match(saleEditor, /let sample = Expression\.KeyPath\(root: item, keyPath: \\Item\.isSample\)/u);
  assert.match(saleEditor, /let sampleFlagMissing = Expression\.Equal\(lhs: sample, rhs: Expression\.Value<Bool\?>\(nil\)\)/u);
  assert.match(saleEditor, /let sampleFlagFalse = Expression\.Equal\(lhs: sample, rhs: Expression\.Value<Bool\?>\(false\)\)/u);
  assert.match(saleEditor, /let isRealItem = Expression\.Disjunction\(lhs: sampleFlagMissing, rhs: sampleFlagFalse\)/u);
  assert.match(saleEditor, /let hasEnteredShipping = Expression\.Equal\(\s*lhs: Expression\.KeyPath\(root: item, keyPath: \\Item\.shippingWasEntered\),\s*rhs: Expression\.Value<Bool\?>\(true\)/u);
  assert.match(saleEditor, /let soldInMarket = Expression\.Conjunction\(lhs: sameMarket, rhs: isSold\)/u);
  assert.match(saleEditor, /let realItemWithShipping = Expression\.Conjunction\(lhs: isRealItem, rhs: hasEnteredShipping\)/u);
  assert.match(saleEditor, /return Expression\.Conjunction\(lhs: soldInMarket, rhs: realItemWithShipping\)/u);
  assert.match(saleEditor, /let sortBy = \[\s*SortDescriptor\(\\Item\.soldAt, order: \.reverse\),\s*SortDescriptor\(\\Item\.createdAt, order: \.reverse\),\s*\]/u);
  assert.match(saleEditor, /var request = FetchDescriptor<Item>\(predicate: predicate, sortBy: sortBy\)\s*request\.fetchLimit = 1[\s\S]+?let matches: \[Item\] = try context\.fetch\(request\)\s*if let previous = matches\.first/u);
  assert.match(saleEditor, /if original == nil, shipping\.isEmpty, let recentShipping \{\s*Button\("前回の送料[\s\S]+?method = recentShipping\.method\s*shippingOverride = String\(recentShipping\.amount\)/u);
  assert.match(saleEditor, /_shippingWasEntered = State\(initialValue: sale == nil \? false : item\?\.shippingWasEntered\)/u);
  assert.match(saleEditor, /shippingOverride = String\(recentShipping\.amount\)\s*shippingWasEntered = true/u);
  assert.match(saleEditor, /let recordedMethod = displayedShippingMethod\s*target\.record\(sale, method: recordedMethod\)\s*target\.shippingWasEntered = shippingWasEntered/u);
  assert.match(saleEditor, /\.task\(id: marketplaceKey\) \{ loadRecentShipping\(\) \}/u);
});

test('docs/benchmark.md lists all 5 points with file:line and no competitor names', () => {
  const doc = readBenchmarkDoc();
  for (const point of ['1.', '2.', '3.', '4.', '5.']) {
    assert.ok(doc.includes(point), `benchmark.md must include point ${point}`);
  }
  assert.match(doc, /Sources\/FurimaLedger\/HomeView\.swift:\d+/u);
  assert.match(doc, /Sources\/LedgerDomain\/Ledger\.swift:\d+/u);
  assert.ok(/実装済み|既存/.test(doc), 'benchmark.md must mark points as done or already present');
  assert.ok(!/apps\.apple\.com|\u30bb\u30e9\u30fc\u30d6\u30c3\u30af|\u3046\u308a\u30ed\u30b0|\u30d5\u30ea\u30de\u5229\u76ca\u5e33|\u0053ellerBook|\u0055rilog/iu.test(doc),
    'benchmark.md must not include competitor names or links');
});
