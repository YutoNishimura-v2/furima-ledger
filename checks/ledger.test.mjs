import assert from 'node:assert/strict';
import test from 'node:test';
import {
  allowsActiveItem, changeText, csvData, daysInStock, estimatedFee, feeRuleFor, freeActiveItemLimit,
  includesInYearExport, itemName, longUnsoldDays,
  minimumSaleYen, officialFees,
  monthlySellThrough, monthlyTotals, periodSummary, periodTitle, planForEntitlement, rate, roundHalfAwayFromZero,
  roundTenthsPercent, sale, sampleShipping, shareText, spreadsheetText, yearlyMonthlyTotals, yearlyTotals, yen,
} from './ledger.mjs';

const record = (overrides = {}) => sale({
  date: new Date('2026-11-15T00:00:00+09:00'),
  price: 2000, feeRate: 1000, method: 'small', cost: 800,
  ...overrides,
});

test('calculates profit when the default Mercari fee has no fraction', () => {
  const rule = feeRuleFor(officialFees.mercari, new Date('2026-11-26T00:00:00+09:00'));
  const result = record({ feeRate: rule.rate, rounding: rule.rounding });
  assert.equal(result.fee, 200);
  assert.equal(result.profit, 800);
});

test('Yahoo requires the charged fee even when the advertised 5% is a whole yen', () => {
  const rule = feeRuleFor(officialFees.yahoo, new Date('2026-11-26T00:00:00+09:00'));
  const data = { price: 300, feeRate: rule.rate, rounding: rule.rounding, cost: 0, method: 'none' };
  assert.equal(record(data), null);
  assert.equal(record({ ...data, actualFee: 15 }).profit, 285);
  assert.equal(record({ ...data, actualFee: 0 }).profit, 300);
  assert.equal(record({ ...data, actualFee: 301 }), null);
  assert.equal(record({ ...data, rounding: 'unconfirmed', restoring: true }).fee, 15);
});

test('a per-item rate changes only that sale and floors fractional yen', () => {
  const result = record({ price: 1011, feeRate: rate('4.5') });
  assert.equal(result.fee, 45);
  assert.equal(result.profit, -34);
  assert.equal(record({ price: 1019 }).fee, 101);
  assert.equal(record({ feeRate: rate('0') }).fee, 0);
  assert.equal(officialFees.rakuma[0].rate, null);
});

test('shipping uses the selected sample, then the edited preset, then a manual cost', () => {
  assert.equal(record({ method: 'small' }).shipping, 200);
  assert.equal(record({ method: 'parcel' }).shipping, 800);
  assert.equal(record({ method: 'parcel', presetCost: 750 }).shipping, 750);
  const adjusted = record({ method: 'parcel', presetCost: 750, manualCost: 0 });
  assert.equal(adjusted.shipping, 0);
  assert.equal(adjusted.profit, 1000);
});

test('shipping presets provide five named domestic delivery estimates', () => {
  const expected = { nekopos: 210, yuPacketPost: 215, yuPacketPostMini: 180, compactParcel: 450, parcel60: 750 };
  for (const [method, cost] of Object.entries(expected)) {
    assert.equal(sampleShipping[method], cost);
    assert.equal(record({ method }).shipping, cost);
  }
  assert.equal(record({ method: 'none' }).shipping, 0);
});

test('fee estimates floor fractional yen without pretending an unknown rate is zero', () => {
  for (const [market, price, expected] of [['yahoo', 319, 15], ['mercari', 319, 31]]) {
    const [rule] = officialFees[market];
    assert.equal(estimatedFee(price, rule), expected);
    assert.equal(record({ price, feeRate: rule.rate, rounding: 'estimatedDown' }).fee, expected);
    assert.equal(record({ price, feeRate: rule.rate, rounding: 'estimatedDown', actualFee: 0 }).fee, 0);
  }
  assert.equal(estimatedFee(319, officialFees.rakuma[0]), null);
});

test('monthly totals include local midnight and exclude the next month across years', () => {
  const sales = [
    record({ date: new Date('2026-11-30T14:59:59.999Z') }),
    record({ date: new Date('2026-11-30T15:00:00.000Z') }),
    record({ date: new Date('2026-12-31T14:59:59.999Z'), actualFee: 100, manualCost: 0 }),
    record({ date: new Date('2026-12-31T15:00:00.000Z') }),
  ];
  assert.deepEqual(monthlyTotals(sales, new Date('2026-12-15T00:00:00Z')), {
    sales: 4000, fees: 300, shipping: 200, cost: 1600, packing: 0, profit: 1900, count: 2,
  });
  assert.deepEqual(monthlyTotals(sales, new Date('2027-01-01T00:00:00+09:00')), {
    sales: 2000, fees: 200, shipping: 200, cost: 800, packing: 0, profit: 800, count: 1,
  });
  assert.deepEqual(monthlyTotals(sales, new Date('2027-02-01T00:00:00+09:00')), {
    sales: 0, fees: 0, shipping: 0, cost: 0, packing: 0, profit: 0, count: 0,
  });
});

test('yearly totals use Japan New Year, with 12 buckets and signed monthly profit', () => {
  const sales = [
    record({ date: new Date('2025-12-31T14:59:59.999Z') }),
    record({ date: new Date('2025-12-31T15:00:00.000Z') }),
    record({ date: new Date('2026-01-31T15:00:00.000Z'), price: 1000, manualCost: 500 }),
    record({ date: new Date('2026-12-31T14:59:59.999Z') }),
    record({ date: new Date('2026-12-31T15:00:00.000Z') }),
  ];
  assert.deepEqual(yearlyTotals(sales, 2026), {
    total: { sales: 5000, fees: 500, shipping: 900, cost: 2400, packing: 0, profit: 1200, count: 3 },
    monthlyProfit: [800, -400, 0, 0, 0, 0, 0, 0, 0, 0, 0, 800],
  });
  assert.deepEqual(yearlyTotals(sales, 2024), {
    total: { sales: 0, fees: 0, shipping: 0, cost: 0, packing: 0, profit: 0, count: 0 },
    monthlyProfit: Array(12).fill(0),
  });
});

test('twelve monthly rows reconcile every annual field and include zero-sales months', () => {
  const sales = [
    record({ date: new Date('2025-12-31T15:00:00Z'), packing: 30 }),
    record({ date: new Date('2026-12-31T14:59:59Z'), packing: 50, cost: 700 }),
    record({ date: new Date('2026-02-02T00:00:00Z'), status: 'returned' }),
  ];
  const months = yearlyMonthlyTotals(sales, 2026);
  assert.equal(months.length, 12);
  assert.deepEqual(months[0], { sales: 2000, fees: 200, shipping: 200, cost: 800, packing: 30, profit: 770, count: 1 });
  assert.ok(Object.values(months[1]).every((value) => value === 0));
  assert.equal(months[11].packing, 50);
  const sum = Object.fromEntries(Object.keys(months[0]).map((key) => [
    key, months.reduce((total, month) => total + month[key], 0),
  ]));
  assert.deepEqual(sum, yearlyTotals(sales, 2026).total);
  assert.deepEqual(sum, { sales: 4000, fees: 400, shipping: 400, cost: 1500, packing: 80, profit: 1620, count: 2 });
});

test('year export includes only sold transactions within both JST boundaries', () => {
  const start = new Date('2025-12-31T15:00:00.000Z');
  const end = new Date('2026-12-31T15:00:00.000Z');
  for (const [date, included] of [[new Date(+start - 1), false], [start, true], [new Date(+end - 1), true], [end, false], [null, false]]) {
    assert.equal(includesInYearExport('sold', date, 2026), included);
  }
  for (const status of ['inStock', 'listed', 'cancelled', 'returned']) {
    assert.equal(includesInYearExport(status, start, 2026), false);
  }
});

test('home period title follows the JST month and year across New Year', () => {
  const newYear = new Date('2026-12-31T15:00:00Z');
  const previousYear = new Date(+newYear - 1);
  assert.equal(periodTitle('month', previousYear), '12月の利益');
  assert.equal(periodTitle('year', previousYear), '2026年の利益');
  assert.equal(periodTitle('month', newYear), '1月の利益');
  assert.equal(periodTitle('year', newYear), '2027年の利益');
});

test('CSV uses a UTF-8 BOM, CRLF records and quoted Japanese text, including empty cells', () => {
  const data = csvData([['商品名', '販売先'], ['本, "初版"\n上下巻', ''], ['食器🍵', '手作り市']]);
  assert.equal(data.subarray(0, 3).toString('hex'), 'efbbbf');
  assert.equal(data.subarray(3).toString('utf8'),
    '"商品名","販売先"\r\n"本, ""初版""\n上下巻",""\r\n"食器🍵","手作り市"\r\n');
});

test('CSV text fields neutralize spreadsheet formulas without changing numeric columns', () => {
  assert.equal(spreadsheetText('　＝1+1'), "'　＝1+1");
  assert.equal(spreadsheetText('\t=1+1'), "'\t=1+1");
  assert.equal(spreadsheetText('本, "初版"'), '本, "初版"');
  assert.equal(csvData([[spreadsheetText('@商品'), '-400']]).toString('utf8'),
    '\uFEFF"\'@商品","-400"\r\n');
});

test('stock age advances at Japan midnight and long-unsold starts after 30 days', () => {
  const received = new Date('2026-11-30T14:59:59.999Z');
  assert.equal(daysInStock(received, new Date('2026-11-30T15:00:00Z')), 1);
  assert.equal(daysInStock(received, received), 0);
  assert.equal(daysInStock(received, new Date('2026-11-01T00:00:00+09:00')), 0);
  assert.equal(daysInStock(received, new Date('2026-12-30T00:00:00+09:00')), longUnsoldDays);
  assert.equal(daysInStock(received, new Date('2026-12-31T00:00:00+09:00')), longUnsoldDays + 1);
});

test('monthly sell-through uses sales this month and remaining inventory as of now', () => {
  const now = new Date('2026-12-15T00:00:00+09:00');
  const item = (created, sold) => ({
    createdAt: new Date(created),
    soldAt: sold ? new Date(sold) : null,
  });
  const alreadySold = item('2026-10-01', '2026-11-30T14:59:59.999Z');
  const atMonthStart = item('2026-10-01', '2026-11-30T15:00:00.000Z');
  const backdatedSale = item('2026-12-10', '2026-12-01T00:00:00+09:00');
  const inStock = item('2026-12-12');
  const future = item('2026-12-18');
  const futureSale = item('2026-12-10', '2026-12-16');
  assert.equal(monthlySellThrough([alreadySold, atMonthStart, backdatedSale, inStock, future, futureSale], now), 0.5);
  assert.equal(monthlySellThrough([inStock], now), 0);
  assert.equal(monthlySellThrough([atMonthStart], now), 1);
  assert.equal(monthlySellThrough([alreadySold, future], now), null);
});

test('free accepts the 30th active item, entitlement unlocks the limit, and a sale frees a slot', () => {
  const statuses = Array.from({ length: 30 }, (_, index) => index % 2 === 0 ? 'inStock' : 'listed');
  const active = () => statuses.filter((status) => status !== 'sold').length;
  assert.equal(freeActiveItemLimit, 30);
  assert.equal(allowsActiveItem(planForEntitlement(false), active() - 1), true);
  assert.equal(allowsActiveItem(planForEntitlement(false), active()), false);
  assert.equal(allowsActiveItem(planForEntitlement(true), active()), true);
  assert.equal(allowsActiveItem(planForEntitlement(true), active() + 1), true);
  statuses[0] = 'sold';
  assert.equal(allowsActiveItem(planForEntitlement(false), active()), true);
});

test('rejects invalid text and amounts while accepting full-width digits', () => {
  assert.equal(itemName('　 '), null);
  assert.equal(itemName(' 商品 '), '商品');
  assert.equal(yen(' １２３ '), 123);
  assert.equal(yen('0'), 0);
  assert.equal(yen('0', 1), null);
  for (const input of ['', '-1', '2.5', '1e3', '1,000', '1000000000']) assert.equal(yen(input), null);
  assert.equal(rate('４．５１'), 451);
  assert.equal(rate('100'), 10000);
  for (const input of ['', '  ', '4.555', '100.01', '-4.5']) assert.equal(rate(input), null);
  for (const invalid of [{ price: 0 }, { price: 1.1 }, { feeRate: 10001 }, { manualCost: -1 }, { cost: -1 }]) {
    assert.equal(record(invalid), null);
  }
});

test('the 300-yen sale minimum preserves previously saved lower prices', () => {
  assert.equal(minimumSaleYen, 300);
  assert.equal(record({ price: 299 }), null);
  assert.equal(record({ price: 300 }).fee, 30);
  assert.equal(record({ price: 299, restoring: true }).fee, 29);
});

test('the 0.5 yen boundary follows the configured rule or requires the actual fee', () => {
  const data = { price: 305, feeRate: 1000 };
  assert.equal(record({ ...data, rounding: 'down' }).fee, 30);
  assert.equal(record({ ...data, rounding: 'nearest' }).fee, 31);
  assert.equal(record({ ...data, rounding: 'unconfirmed' }), null);
  assert.equal(record({ ...data, rounding: 'unconfirmed', actualFee: 31 }).fee, 31);
  assert.equal(record({ ...data, feeRate: null }), null);
  assert.equal(record({ ...data, feeRate: null, actualFee: 0 }).fee, 0);
});

test('a mid-month fee change uses JST and leaves saved earlier months and sales intact', () => {
  const rules = [{ effectiveFrom: 20261101, rate: 1000, rounding: 'down' }];
  const logSale = (iso) => {
    const date = new Date(iso);
    const { rate: feeRate, rounding } = feeRuleFor(rules, date);
    return record({ date, feeRate, rounding });
  };
  const november = logSale('2026-11-25T00:00:00+09:00');
  const before = logSale('2026-12-14T14:59:59.999Z');
  rules.push({ effectiveFrom: 20261215, rate: 1250, rounding: 'nearest' });
  const after = logSale('2026-12-14T15:00:00.000Z');
  const sales = [november, before, after];
  assert.equal(logSale('2026-12-14T14:59:59.999Z').fee, 200);
  assert.equal(november.fee, 200);
  assert.equal(after.fee, 250);
  assert.equal(monthlyTotals(sales, november.date).profit, 800);
  assert.equal(monthlyTotals(sales, after.date).profit, 1550);
});

test('free shipping, break-even and a one-yen loss remain distinct', () => {
  const data = { price: 300, method: 'none', cost: 270 };
  assert.equal(record(data).shipping, 0);
  assert.equal(record(data).profit, 0);
  assert.equal(record({ ...data, cost: 271 }).profit, -1);
});

test('cancelled and returned sales are excluded from monthly and yearly totals', () => {
  const sales = [record(), record({ status: 'cancelled' }), record({ status: 'returned' })];
  assert.equal(monthlyTotals(sales, sales[0].date).profit, 800);
  assert.equal(yearlyTotals(sales, 2026).total.sales, 2000);
});

test('periodSummary handles zero sales with em-dash margin and shares and zero changes', () => {
  const empty = periodSummary([], { period: 'month', date: new Date('2026-11-15T00:00:00+09:00') });
  assert.equal(empty.current.sales, 0);
  assert.equal(empty.current.profit, 0);
  assert.equal(empty.current.count, 0);
  assert.equal(empty.current.averageProfit, 0);
  assert.equal(empty.current.expenses, 0);
  assert.equal(empty.marginTenths, null);
  assert.equal(empty.marginText, '—');
  assert.equal(empty.marginChipText, '利益率 —');
  assert.deepEqual(empty.shares, { cost: null, shipping: null, fees: null, packing: null });
  assert.deepEqual(empty.shareTexts, { cost: '—', shipping: '—', fees: '—', packing: '—' });
  assert.equal(changeText(empty.change.profit, 'month'), '変化なし');
  assert.equal(changeText(empty.change.count, 'month', '件'), '変化なし');
});

test('periodSummary computes breakdown shares, margin and packing for month and year', () => {
  const novemberSales = [
    record({
      date: new Date('2026-11-10T12:00:00+09:00'),
      price: 10000, feeRate: 1000, method: 'none', manualCost: 1200, cost: 3400, packing: 200,
    }),
    record({
      date: new Date('2026-11-20T12:00:00+09:00'),
      price: 6000, feeRate: 1000, method: 'none', manualCost: 600, cost: 2000, packing: 100,
    }),
  ];
  const octoberSales = [
    record({
      date: new Date('2026-10-15T12:00:00+09:00'),
      price: 12000, feeRate: 1000, method: 'none', manualCost: 1000, cost: 4000, packing: 100,
    }),
  ];
  const summary = periodSummary([...novemberSales, ...octoberSales], {
    period: 'month',
    date: new Date('2026-11-27T02:00:00+09:00'),
  });
  assert.equal(summary.current.sales, 16000);
  assert.equal(summary.current.cost, 5400);
  assert.equal(summary.current.shipping, 1800);
  assert.equal(summary.current.fees, 1600);
  assert.equal(summary.current.packing, 300);
  assert.equal(summary.current.expenses, 3700);
  assert.equal(summary.current.profit, 6900);
  assert.equal(summary.current.count, 2);
  assert.equal(summary.current.averageProfit, 3450);
  assert.equal(summary.marginTenths, 431);
  assert.equal(summary.marginChipText, '利益率 43.1%');
  assert.deepEqual(summary.shareTexts, {
    cost: '33.8%',
    shipping: '11.3%',
    fees: '10.0%',
    packing: '1.9%',
  });
  assert.equal(summary.previous.profit, 5700);
  assert.equal(changeText(summary.change.profit, 'month'), '先月より +1,200円');
  assert.equal(changeText(summary.change.count, 'month', '件'), '先月より +1件');

  const yearly = periodSummary([...novemberSales, ...octoberSales], {
    period: 'year',
    date: new Date('2026-11-27T02:00:00+09:00'),
  });
  assert.equal(yearly.current.sales, 28000);
  assert.equal(yearly.current.profit, 12600);
  assert.equal(yearly.current.count, 3);
  assert.equal(yearly.previous.profit, 0);
  assert.equal(changeText(yearly.change.profit, 'year'), '昨年より +12,600円');
});

test('periodSummary handles negative profit, rounding boundaries and JST year boundaries', () => {
  const sales = [
    record({
      date: new Date('2025-12-31T14:59:59.999Z'),
      price: 2000, feeRate: 1000, method: 'none', manualCost: 0, cost: 600, packing: 0,
    }),
    record({
      date: new Date('2025-12-31T15:00:00.000Z'),
      price: 1000, feeRate: 1000, method: 'none', manualCost: 800, cost: 500, packing: 100,
    }),
    record({
      date: new Date('2026-12-31T14:59:59.999Z'),
      price: 1000, feeRate: 1000, method: 'none', manualCost: 200, cost: 700, packing: 0,
    }),
    record({
      date: new Date('2026-12-31T15:00:00.000Z'),
      price: 3000, feeRate: 1000, method: 'none', manualCost: 200, cost: 500, packing: 0,
    }),
  ];
  const jan2026 = periodSummary(sales, {
    period: 'month',
    date: new Date('2026-01-01T00:00:00+09:00'),
  });
  assert.equal(jan2026.current.profit, -500);
  assert.equal(jan2026.previous.profit, 1200);
  assert.equal(jan2026.marginTenths, -500);
  assert.equal(jan2026.marginChipText, '利益率 -50.0%');
  assert.equal(changeText(jan2026.change.profit, 'month'), '先月より -1,700円');

  const yr2026 = periodSummary(sales, {
    period: 'year',
    date: new Date('2026-12-31T23:59:59+09:00'),
  });
  assert.equal(yr2026.current.count, 2);
  assert.equal(yr2026.current.sales, 2000);
  assert.equal(yr2026.current.profit, -500);
  assert.equal(yr2026.current.averageProfit, -250);
  assert.equal(yr2026.previous.count, 1);
  assert.equal(yr2026.previous.profit, 1200);
  assert.equal(changeText(yr2026.change.profit, 'year'), '昨年より -1,700円');

  assert.equal(roundTenthsPercent(1, 2000), 1);
  assert.equal(roundTenthsPercent(-1, 2000), -1);
  assert.equal(roundTenthsPercent(-1, 3000), 0);
  assert.equal(shareText(roundTenthsPercent(-1, 3000)), '0.0%');
  assert.equal(roundHalfAwayFromZero(-5, 2), -3);
  assert.equal(roundHalfAwayFromZero(5, 2), 3);
});
