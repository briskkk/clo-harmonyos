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
