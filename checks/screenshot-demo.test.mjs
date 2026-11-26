import assert from 'node:assert/strict';
import test from 'node:test';
import { minimumSaleYen, officialFees } from './ledger.mjs';
import { readBenchmarkDoc, readLedgerSwiftSources, readScreenshotSources } from '../test/helpers/screenshot-sources.mjs';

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
const editors = swift['FurimaLedger/Editors.swift'];
const saleEditor = editors.split('struct SaleEditor: View {')[1].split('struct DefaultsEditor: View {')[0];

test('quick and inventory sale entry share one shipping control and keep required fee entry inline', () => {
  assert.match(home, /case \.quickSale:\s*SaleEditor \{/u);
  assert.match(home, /case \.sale\(let item\):\s*SaleEditor\(item: item\)/u);
  assert.match(saleEditor, /nameInDetails: Bool \{ item == nil && requiresActualFee \}/u);
  const [primary, details] = saleEditor.split('DisclosureGroup(');
  assert.match(primary, /if item == nil && !nameInDetails \{ TextField\("商品名"[\s\S]+?YenField\(title: "売価（円）"[^\n]+\n\s+shippingField\s+if requiresActualFee \{\s*YenField\(title: "実際の手数料（円）"/u);
  assert.match(details, /if nameInDetails \{ TextField\("商品名（任意）"[\s\S]+?Picker\("配送方法"/u);
  assert.match(saleEditor, /if item == nil, !nameInDetails, enteredName == nil/u);
  assert.match(saleEditor, /item\?\.name \?\? enteredName \?\? "商品名なし"/u);
  assert.match(saleEditor, /if original != nil, let enteredName \{ target\.name = enteredName \}/u);
  assert.match(saleEditor, /manualCost: Ledger.yen\(shipping\)/u);
});

test('an unconfirmed rate stays visible in settings and in a saved actual-fee breakdown', () => {
  const { domain } = readScreenshotSources();
  assert.match(domain, /var rateLabel: String \{ rate\.map[^\n]+\?\? "要確認"/u);
  assert.match(editors, /rule\?\.rateLabel \?\? "要確認"/u);
  assert.match(saleEditor, /sale\.feeRate == nil \? "手数料率は要確認・取引画面の手数料を使用"/u);
});

test('Yahoo requires an actual fee in both Swift fee calculation and sale entry', () => {
  const { domain } = readScreenshotSources();
  assert.match(domain, /case \.actualOnly: return nil/u);
  assert.match(saleEditor, /if rounding == \.actualOnly \{ return true \}/u);
  assert.match(saleEditor, /actualFee: Ledger\.yen\(actualFee\)/u);
});

test('fee errors explain how to supply a zero fee and reject amounts above the sale price', () => {
  assert.match(saleEditor, /if requiresActualFee && actualFee\.isEmpty \{\s*notice = "[^"]+0円[^"]*"\s*return/u);
  assert.match(saleEditor, /Ledger\.yen\(actualFee\)\.map \{ \$0 <= salePrice \} != true[\s\S]+?notice = "[^"]+売価[^"]*"\s*return/u);
});

test('the home list leads with profit as the largest text, followed by sales, margin, toggle, breakdown, and cards', () => {
  const app = swift['FurimaLedger/FurimaLedgerApp.swift'];
  const domain = swift['LedgerDomain/Ledger.swift'];
  assert.match(app, /struct ProfitAmount: View[\s\S]+?\.font\(\.largeTitle\.weight\(\.semibold\)\)/u);
  const beforeList = home.split('var body: some View')[1].split('List {')[0];
  assert.match(beforeList, /TimelineView\(\.everyMinute\)/u);
  const section = home.split('List {')[1].split('if let notice')[0];
  assert.match(section, /Ledger\.periodSummary\(sales, period: summaryPeriod, asOf: timeline\.date\)/u);
  const profitIndex = section.indexOf('ProfitAmount(');
  const salesIndex = section.indexOf('Text("売上 \\(yenText(summary.current.sales))")');
  const marginIndex = section.indexOf('Text(summary.marginChipText)');
  const toggleIndex = section.indexOf('Picker("集計期間", selection: $summaryPeriod)');
  const breakdownIndex = section.indexOf('BreakdownRow(title: "仕入れ"');
  const cardsIndex = section.indexOf('SummaryMetricCard(');
  assert.ok(profitIndex > 0, 'ProfitAmount must lead the home section');
  assert.ok(salesIndex > profitIndex, 'Sales must sit under profit');
  assert.ok(marginIndex > salesIndex, 'Margin chip must appear with sales');
  assert.ok(toggleIndex > marginIndex, 'Month/year toggle must be present');
  assert.ok(breakdownIndex > toggleIndex, 'Breakdown rows must follow toggle');
  assert.ok(cardsIndex > breakdownIndex, 'Small metric cards must follow breakdown');
  for (const label of ['仕入れ', '送料', '手数料', '梱包']) {
    assert.ok(section.includes(`BreakdownRow(title: "${label}"`), `Missing breakdown row ${label}`);
  }
  for (const card of ['件数', '平均利益', '経費', '純利益']) {
    assert.ok(section.includes(`title: "${card}"`), `Missing metric card ${card}`);
  }
  assert.match(section, /Ledger\.changeText\(/u);
  assert.match(domain, /static func periodSummary\(_ sales: \[Sale\], period: SummaryPeriod, asOf date: Date\) -> PeriodSummary/u);
  assert.match(domain, /static func roundTenthsPercent\(/u);
  assert.match(domain, /static func changeText\(/u);
  assert.match(domain, /"利益率 \\\(marginText\)"/u);
});

test('home empty state shows one sentence and one add button when there are no sales', () => {
  const emptyBranch = home.split('if summary.current.count == 0 {')[1].split('} else {')[0];
  assert.equal([...emptyBranch.matchAll(/\bText\(/gu)].length, 1);
  assert.equal([...emptyBranch.matchAll(/\bButton\(/gu)].length, 1);
  assert.match(emptyBranch, /まだありません。"\)/u);
  assert.match(emptyBranch, /Button\("売上を記録する"\)/u);
  assert.match(emptyBranch, /\.accessibilityIdentifier\("売れた"\)/u);
});

test('the sale profit preview folds its individual deductions', () => {
  assert.match(saleEditor, /if let sale \{\s*DisclosureGroup \{\s*Text\(feeDescription\(sale\)\)[\s\S]+?LabeledContent\("手数料"[\s\S]+?LabeledContent\("送料"[\s\S]+?LabeledContent\("仕入れ値"[\s\S]+?\} label: \{\s*ProfitAmount\(title: "利益", amount: sale\.profit\)/u);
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
  assert.match(saleEditor, /if requiresActualFee \{\s*YenField\(title: "実際の手数料（円）"[^\n]+\s*Text\("\\\(feeConfirmation\)。無料の場合は0円、その他は取引画面の金額を入力してください。"\)/u);
});

test('empty past months do not open a sale prefilled with today', () => {
  assert.match(home, /Text\("この月の売上はありません"\)\s*if calendar\.isDate\(month, equalTo: \.now, toGranularity: \.month\) \{\s*Button\("売れた商品を記録", action: sell\)/u);
});

const year = swift['FurimaLedger/YearView.swift'];
const paywall = swift['FurimaLedger/PaywallView.swift'];

test('annual report names CSV on the upgrade action and on the all-item export', () => {
  assert.match(year, /else \{\s*Button\("年間集計・CSVのプランを見る"\) \{ showingPaywall = true \}/u);
  assert.match(year, /csvDocument = LedgerCSV\(items: items, defaults: Defaults\(data: defaultsData\)\)\s*exportingCSV = true\s*\} label: \{\s*Label\("全商品のCSVを書き出す"/u);
  assert.match(year, /Text\("集計年にかかわらず、全商品を出力します。"\)/u);
});

test('CSV export includes packing cost column before profit', () => {
  const yearSource = readLedgerSwiftSources()['FurimaLedger/YearView.swift'];
  const csv = yearSource.split('struct LedgerCSV:')[1];
  assert.match(csv, /"送料（円）",\s*"梱包費（円）",\s*"利益（円）"/u);
  assert.match(csv, /sale\.map \{ String\(\$0\.packing\) \} \?\? ""[\s\S]+?item\.sale\.map \{ String\(\$0\.profit\) \}/u);
});

test('report paywall leads with annual totals and CSV', () => {
  assert.match(year, /\.sheet\(isPresented: \$showingPaywall\) \{ PaywallView\(fromAnnualReport: true\) \}/u);
  assert.match(paywall, /Section \{\s*Text\(fromAnnualReport \? "年間集計・CSV書き出し" : "商品を上限なく登録"\)/u);
  assert.match(paywall, /fromAnnualReport\s*\? "プロでは商品を上限なく登録/u);
});

test('paywall states the charge at confirmation outside the trial branch', () => {
  assert.match(paywall, /if selected == \.yearly && hasYearlyTrial \{\s*return "[^"]*無料期間が終わると[^"]*" \+ cancellation\s*\}\s*return "購入確定時に\\\(price\)\\\(priceNote\)がApple Accountに請求され、\\\(pricePerInterval\)で自動更新されます。" \+ cancellation/u);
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
  assert.match(year, /Text\("書き出せる商品がありません"\)\s+Button\("商品を追加", action: add\)/u);
  assert.match(app, /"マイナス" : amount > 0 \? "プラス"/u);
  assert.match(app, /accessibilityLabel\(Text\("\\\(title\)、\\\(spokenProfit\(amount\)\)"\)\)/u);
  assert.match(home, /accessibilityLabel\(Text\(item\.ledgerRowLabel\)\)/u);
});

test('repeat sale clears transaction fields only after the save succeeds', () => {
  assert.match(saleEditor, /if item == nil \{\s*Button\("保存して次の売却へ"\) \{ submit\(continueEntry: true\) \}/u);
  assert.match(saleEditor, /guard saveLedger\(context\) else \{\s*notice = saveError\s*return\s*\}\s*if continueEntry \{\s*name = ""\s*price = ""\s*method = \.none\s*actualFee = ""\s*shipping = ""\s*purchase = ""\s*date = \.now/u);
});

test('active inventory can be searched by name and sold directly from the matching row', () => {
  assert.match(home, /InventoryView\(edit: \{ screen = \.item\(\$0\) \}, sell: \{ screen = \.sale\(\$0\) \}/u);
  assert.match(home, /let rows = activeItems\.filter[\s\S]+?item\.name\.localizedStandardContains\(term\)/u);
  assert.match(home, /ForEach\(rows\)[\s\S]+?Button \{ sell\(item\) \} label:/u);
  assert.match(home, /\.searchable\(text: \$searchText, prompt: "商品名で検索"\)/u);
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
  assert.match(saleEditor, /item\.marketplaceKey == market && item\.statusKey == sold &&\s*\(item\.isSample == nil \|\| item\.isSample == false\) && item\.shippingWasEntered == true/u);
  assert.match(saleEditor, /sortBy: \[SortDescriptor\(\\\.soldAt, order: \.reverse\)[^\n]*\]\s*\)\s*request\.fetchLimit = 1/u);
  assert.match(saleEditor, /if original == nil, shipping\.isEmpty, let recentShipping \{\s*Button\("前回の送料[\s\S]+?shipping = String\(recentShipping\)/u);
  assert.match(saleEditor, /if original == nil \|\| sale\.shipping != original\?\.shipping \{\s*target\.shippingWasEntered = !shipping\.isEmpty/u);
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
  assert.ok(!/apps\.apple\.com|\u30bb\u30e9\u30fc\u30d6\u30c3\u30af|\u3046\u308a\u30ed\u30b0|\u30d5\u30ea\u30de\u5229\u76ca\u5e33|SellerBook|Urilog/iu.test(doc),
    'benchmark.md must not include competitor names or links');
});
