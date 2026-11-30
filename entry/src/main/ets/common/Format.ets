/**
 * 金额与百分比只格式化服务端已经算好的数字。
 * 算法与 scripts/format.mjs 一致。
 * 总览 dayPct 已是百分数（1.23 表示 1.23%）。
 * 持仓 dayPnlPct 是比值（0.0123 表示 1.23%），调用前先乘 100。
 * 负数用绿、非负用红由界面决定；这里不着色。
 */

function groupDigits(value: number): string {
  const digits = value.toString();
  let out = '';
  for (let index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 === 0) {
      out += ',';
    }
    out += digits.substring(index, index + 1);
  }
  return out;
}

function absCents(amount: number): number | null {
  if (!Number.isFinite(amount)) {
    return null;
  }
  return Math.round(Math.abs(amount) * 100);
}

function formatAbsGrouped(amount: number): string | null {
  const cents = absCents(amount);
  if (cents === null) {
    return null;
  }
  const whole = Math.floor(cents / 100);
  const frac = cents % 100;
  const fracText = frac < 10 ? '0' + frac.toString() : frac.toString();
  return groupDigits(whole) + '.' + fracText;
}

export function formatCny(amount: number): string {
  const grouped = formatAbsGrouped(amount);
  if (grouped === null) {
    return '—';
  }
  if (amount < 0) {
    return '-¥' + grouped;
  }
  return '¥' + grouped;
}

export function formatSignedAmount(amount: number): string {
  const grouped = formatAbsGrouped(amount);
  if (grouped === null) {
    return '—';
  }
  if (amount < 0) {
    return '-' + grouped;
  }
  return '+' + grouped;
}

/**
 * 服务端比值转成百分数再显示。0.0123 表示 +1.23%。
 * 持仓 dayPnlPct、报价 changePct、收益曲线 pct / dailyPct 都是比值。
 * 总览 dayPct、delta30Pct 已经是百分数，不要用这个函数。
 */
export function formatRatio(ratio: number): string {
  return formatPercentPoints(ratio * 100);
}

/** percentPoints 已经是百分数，例如 -0.32 显示为 -0.32%。 */
export function formatPercentPoints(percentPoints: number): string {
  if (!Number.isFinite(percentPoints)) {
    return '—';
  }
  const grouped = formatAbsGrouped(percentPoints);
  if (grouped === null) {
    return '—';
  }
  if (percentPoints < 0) {
    return '-' + grouped + '%';
  }
  return '+' + grouped + '%';
}

export function formatPlainAmount(amount: number): string {
  const grouped = formatAbsGrouped(amount);
  if (grouped === null) {
    return '—';
  }
  if (amount < 0) {
    return '-' + grouped;
  }
  return grouped;
}

export function formatQuantity(value: number): string {
  if (!Number.isFinite(value)) {
    return '—';
  }
  let text = value.toFixed(4);
  while (text.indexOf('.') >= 0 && (text.endsWith('0') || text.endsWith('.'))) {
    text = text.substring(0, text.length - 1);
  }
  if (text.length === 0 || text === '-') {
    return '0';
  }
  return text;
}

function pad2(value: number): string {
  if (value < 10) {
    return '0' + value.toString();
  }
  return value.toString();
}

/** 服务端时间口径是北京时间。用 UTC+8 换算，不依赖设备时区。 */
export function formatBeijing(iso: string): string {
  const ms = Date.parse(iso);
  if (Number.isNaN(ms)) {
    return iso;
  }
  const shifted = new Date(ms + 8 * 3600 * 1000);
  const year = shifted.getUTCFullYear().toString();
  const month = pad2(shifted.getUTCMonth() + 1);
  const day = pad2(shifted.getUTCDate());
  const hour = pad2(shifted.getUTCHours());
  const minute = pad2(shifted.getUTCMinutes());
  return year + '-' + month + '-' + day + ' ' + hour + ':' + minute;
}

/** 北京时间日历日 YYYY-MM-DD。用 UTC+8 换算，不依赖设备时区。 */
export function beijingDateKey(ms: number): string {
  if (!Number.isFinite(ms)) {
    return '';
  }
  const shifted = new Date(ms + 8 * 3600 * 1000);
  const year = shifted.getUTCFullYear().toString();
  const month = pad2(shifted.getUTCMonth() + 1);
  const day = pad2(shifted.getUTCDate());
  return year + '-' + month + '-' + day;
}

/** 北京时间月份 YYYY-MM。 */
export function beijingMonthKey(ms: number): string {
  const date = beijingDateKey(ms);
  if (date.length < 7) {
    return '';
  }
  return date.substring(0, 7);
}

/**
 * 月份加减，返回 YYYY-MM。
 * 与服务端 shiftMonthKey 一样用 UTC 日历进位，不依赖设备时区。
 */
export function shiftMonthKey(monthKey: string, delta: number): string {
  if (!/^\d{4}-\d{2}$/.test(monthKey) || !Number.isFinite(delta)) {
    return '';
  }
  const year = Number(monthKey.substring(0, 4));
  const month = Number(monthKey.substring(5, 7));
  if (!Number.isFinite(year) || !Number.isFinite(month) || month < 1 || month > 12) {
    return '';
  }
  const shifted = new Date(Date.UTC(year, month - 1 + delta, 1));
  const nextYear = shifted.getUTCFullYear().toString();
  const nextMonth = pad2(shifted.getUTCMonth() + 1);
  return nextYear + '-' + nextMonth;
}
