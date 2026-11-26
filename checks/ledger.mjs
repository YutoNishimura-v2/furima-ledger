// Mirror the Swift domain for the dependency-free check.
export const officialFees = {
  mercari: [{ effectiveFrom: 20261126, rate: 1000, rounding: 'unconfirmed' }],
  rakuma: [{ effectiveFrom: 20261126, rate: null, rounding: 'unconfirmed' }],
  yahoo: [{ effectiveFrom: 20261126, rate: 500, rounding: 'actualOnly' }],
};
export const minimumSaleYen = 300;
export const sampleShipping = Object.freeze({
  small: 200, parcel: 800, none: 0, other: 0,
  nekopos: 210, yuPacketPost: 215, yuPacketPostMini: 180, compactParcel: 450, parcel60: 750,
});
export const freeActiveItemLimit = 30;
export const longUnsoldDays = 30;
const maximumYen = 999_999_999;
const fullRate = 10_000;
const japanOffset = 9 * 60 * 60 * 1000;
const millisecondsPerDay = 24 * 60 * 60 * 1000;

const unsigned = (value, min, max) => Number.isInteger(value) && min <= value && value <= max;

function normalize(value) {
  return value.trim().replace(/[０-９．]/gu, (character) =>
    String.fromCharCode(character.charCodeAt(0) - 0xfee0));
}

export function itemName(input) {
  return input.trim() || null;
}

export function yen(input, minimum = 0) {
  const text = normalize(input);
  const value = Number(text);
  return /^[0-9]+$/u.test(text) && unsigned(value, minimum, maximumYen) ? value : null;
}

export function rate(input) {
  const match = /^([0-9]+)(?:\.([0-9]{1,2}))?$/u.exec(normalize(input));
  if (!match) return null;
  const value = Number(match[1]) * 100 + Number((match[2] ?? '').padEnd(2, '0'));
  return unsigned(value, 0, fullRate) ? value : null;
}

export function feeRuleFor(rules, date) {
  const jst = new Date(+date + japanOffset);
  const day = jst.getUTCFullYear() * 10_000 + (jst.getUTCMonth() + 1) * 100 + jst.getUTCDate();
  return rules.filter(({ effectiveFrom }) => effectiveFrom <= day)
    .sort((a, b) => b.effectiveFrom - a.effectiveFrom)[0];
}

export function estimatedFee(price, rule) {
  return rule?.rate == null ? null : Math.floor(price * rule.rate / fullRate);
}

export function sale({
  price, feeRate, method, presetCost, manualCost, cost, packing = 0, date, actualFee,
  rounding = 'down', status = 'sold', restoring = false,
}) {
  const shipping = manualCost ?? presetCost ?? sampleShipping[method];
  const minimum = restoring ? 1 : minimumSaleYen;
  if (!unsigned(price, minimum, maximumYen) || (feeRate != null && !unsigned(feeRate, 0, fullRate))
      || !unsigned(shipping, 0, maximumYen) || !unsigned(cost, 0, maximumYen)
      || !unsigned(packing, 0, maximumYen)) return null;
  const product = feeRate == null ? null : price * feeRate;
  let fee = actualFee;
  if (fee == null && product != null) {
    if (rounding === 'down' || rounding === 'estimatedDown') fee = estimatedFee(price, { rate: feeRate });
    if (rounding === 'nearest') fee = Math.floor((product + fullRate / 2) / fullRate);
    if (rounding === 'unconfirmed' && product % fullRate === 0) fee = product / fullRate;
  }
  if (!unsigned(fee, 0, price)) return null;
  return {
    date, price, fee, shipping, cost, packing, status,
    profit: price - fee - shipping - cost - packing,
  };
}

function monthKey(value) {
  const japanDate = new Date(+value + japanOffset);
  return japanDate.getUTCFullYear() * 12 + japanDate.getUTCMonth();
}

export function daysInStock(createdAt, asOf) {
  const japanDay = (date) => Math.floor((+date + japanOffset) / millisecondsPerDay);
  return Math.max(0, japanDay(asOf) - japanDay(createdAt));
}

export function monthlySellThrough(items, asOf) {
  const month = monthKey(asOf);
  let sold = 0;
  let remaining = 0;
  for (const { createdAt, soldAt } of items) {
    if (soldAt != null && soldAt <= asOf) {
      if (monthKey(soldAt) === month) sold += 1;
    } else if (createdAt <= asOf) {
      remaining += 1;
    }
  }
  const available = sold + remaining;
  return available === 0 ? null : sold / available;
}

export function monthlyTotals(sales, date) {
  const month = monthKey(date);
  const totals = emptyTotals();
  for (const sale of sales) {
    if (sale.status !== 'sold' || monthKey(sale.date) !== month) continue;
    addSale(totals, sale);
  }
  return totals;
}

function emptyTotals() {
  return { sales: 0, fees: 0, shipping: 0, cost: 0, packing: 0, profit: 0, count: 0 };
}

function addSale(totals, sale) {
  totals.sales += sale.price;
  totals.fees += sale.fee;
  totals.shipping += sale.shipping;
  totals.cost += sale.cost ?? 0;
  totals.packing += sale.packing ?? 0;
  totals.profit += sale.profit;
  totals.count += 1;
}

export function includesInYearExport(status, soldAt, year) {
  return status === 'sold' && soldAt != null && Math.floor(monthKey(soldAt) / 12) === year;
}

export function yearlyMonthlyTotals(sales, year) {
  const months = Array.from({ length: 12 }, emptyTotals);
  for (const sale of sales) {
    if (!includesInYearExport(sale.status, sale.date, year)) continue;
    addSale(months[monthKey(sale.date) - year * 12], sale);
  }
  return months;
}

export function yearlyTotals(sales, year) {
  const months = yearlyMonthlyTotals(sales, year);
  const total = emptyTotals();
  for (const month of months) {
    for (const key of Object.keys(total)) total[key] += month[key];
  }
  return { total, monthlyProfit: months.map(({ profit }) => profit) };
}

export function periodTitle(period, date) {
  const month = monthKey(date);
  return period === 'month' ? `${month % 12 + 1}月の利益` : `${Math.floor(month / 12)}年の利益`;
}

export function roundHalfAwayFromZero(numerator, denominator) {
  if (denominator <= 0) return 0;
  const magnitude = Math.floor((2 * Math.abs(numerator) + denominator) / (2 * denominator));
  return magnitude === 0 ? 0 : (numerator < 0 ? -magnitude : magnitude);
}

export function roundTenthsPercent(amount, sales) {
  if (sales <= 0) return null;
  const magnitude = Math.floor((2 * Math.abs(amount) * 1000 + sales) / (2 * sales));
  return magnitude === 0 ? 0 : (amount < 0 ? -magnitude : magnitude);
}

export function shareText(tenths) {
  if (tenths == null) return '—';
  const magnitude = Math.abs(tenths);
  const sign = tenths < 0 ? '-' : '';
  return `${sign}${Math.floor(magnitude / 10)}.${magnitude % 10}%`;
}

const jaNumber = new Intl.NumberFormat('ja-JP');

export function changeText(delta, period = 'month', unit = '円') {
  if (delta === 0) return '変化なし';
  const prefix = period === 'month' ? '先月より' : '昨年より';
  const sign = delta > 0 ? '+' : '-';
  return `${prefix} ${sign}${jaNumber.format(Math.abs(delta))}${unit}`;
}

function collectPeriodTotals(sales, predicate) {
  let totalSales = 0;
  let cost = 0;
  let shipping = 0;
  let fees = 0;
  let packing = 0;
  let profit = 0;
  let count = 0;
  for (const item of sales) {
    if (item.status !== 'sold' || !predicate(item)) continue;
    totalSales += item.price;
    cost += item.cost ?? 0;
    shipping += item.shipping;
    fees += item.fee;
    packing += item.packing ?? 0;
    profit += item.profit;
    count += 1;
  }
  const expenses = fees + shipping + packing;
  const averageProfit = count === 0 ? 0 : roundHalfAwayFromZero(profit, count);
  return { sales: totalSales, cost, shipping, fees, packing, expenses, profit, count, averageProfit };
}

export function periodSummary(sales, { period = 'month', date = new Date() } = {}) {
  const currentMonth = monthKey(date);
  const currentYear = Math.floor(currentMonth / 12);
  const current = period === 'month'
    ? collectPeriodTotals(sales, (item) => monthKey(item.date) === currentMonth)
    : collectPeriodTotals(sales, (item) => Math.floor(monthKey(item.date) / 12) === currentYear);
  const previous = period === 'month'
    ? collectPeriodTotals(sales, (item) => monthKey(item.date) === currentMonth - 1)
    : collectPeriodTotals(sales, (item) => Math.floor(monthKey(item.date) / 12) === currentYear - 1);
  const shares = {
    cost: roundTenthsPercent(current.cost, current.sales),
    shipping: roundTenthsPercent(current.shipping, current.sales),
    fees: roundTenthsPercent(current.fees, current.sales),
    packing: roundTenthsPercent(current.packing, current.sales),
  };
  const marginTenths = roundTenthsPercent(current.profit, current.sales);
  const change = {
    profit: current.profit - previous.profit,
    sales: current.sales - previous.sales,
    count: current.count - previous.count,
    averageProfit: current.averageProfit - previous.averageProfit,
    expenses: current.expenses - previous.expenses,
  };
  return {
    period,
    current,
    previous,
    shares,
    shareTexts: {
      cost: shareText(shares.cost),
      shipping: shareText(shares.shipping),
      fees: shareText(shares.fees),
      packing: shareText(shares.packing),
    },
    marginTenths,
    marginText: shareText(marginTenths),
    marginChipText: `利益率 ${shareText(marginTenths)}`,
    change,
  };
}

export function csvData(rows) {
  const records = rows.map((row) =>
    row.map((field) => '"' + field.replaceAll('"', '""') + '"').join(','));
  return Buffer.from('\uFEFF' + records.join('\r\n') + '\r\n', 'utf8');
}

export function spreadsheetText(text) {
  return /^[\p{White_Space}\p{Cc}\p{Cf}]*[=+@＝＋＠－-]/u.test(text) ? "'" + text : text;
}

export function allowsActiveItem(plan, activeCount) {
  return plan === 'pro' || activeCount < freeActiveItemLimit;
}

export function planForEntitlement(hasEntitlement) {
  return hasEntitlement ? 'pro' : 'free';
}
