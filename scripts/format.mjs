// Keep in sync with entry/src/main/ets/common/Format.ets and normalizeBaseUrl in AppConfig.ets.

function groupDigits(value) {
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

function absCents(amount) {
  if (!Number.isFinite(amount)) {
    return null;
  }
  return Math.round(Math.abs(amount) * 100);
}

function formatAbsGrouped(amount) {
  const cents = absCents(amount);
  if (cents === null) {
    return null;
  }
  const whole = Math.floor(cents / 100);
  const frac = cents % 100;
  const fracText = frac < 10 ? '0' + frac.toString() : frac.toString();
  return groupDigits(whole) + '.' + fracText;
}

export function formatCny(amount) {
  const grouped = formatAbsGrouped(amount);
  if (grouped === null) {
    return '—';
  }
  if (amount < 0) {
    return '-¥' + grouped;
  }
  return '¥' + grouped;
}

export function formatSignedAmount(amount) {
  const grouped = formatAbsGrouped(amount);
  if (grouped === null) {
    return '—';
  }
  if (amount < 0) {
    return '-' + grouped;
  }
  return '+' + grouped;
}

export function formatRatio(ratio) {
  return formatPercentPoints(ratio * 100);
}

export function formatPercentPoints(percentPoints) {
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

export function formatPlainAmount(amount) {
  const grouped = formatAbsGrouped(amount);
  if (grouped === null) {
    return '—';
  }
  if (amount < 0) {
    return '-' + grouped;
  }
  return grouped;
}

export function formatQuantity(value) {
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

function pad2(value) {
  if (value < 10) {
    return '0' + value.toString();
  }
  return value.toString();
}

export function formatBeijing(iso) {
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

export function beijingDateKey(ms) {
  if (!Number.isFinite(ms)) {
    return '';
  }
  const shifted = new Date(ms + 8 * 3600 * 1000);
  const year = shifted.getUTCFullYear().toString();
  const month = pad2(shifted.getUTCMonth() + 1);
  const day = pad2(shifted.getUTCDate());
  return year + '-' + month + '-' + day;
}

export function beijingMonthKey(ms) {
  const date = beijingDateKey(ms);
  if (date.length < 7) {
    return '';
  }
  return date.substring(0, 7);
}

export function shiftMonthKey(monthKey, delta) {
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

export function normalizeBaseUrl(input) {
  let url = input.trim();
  while (url.endsWith('/')) {
    url = url.substring(0, url.length - 1);
  }
  if (url.length === 0 || url.indexOf(' ') >= 0) {
    return null;
  }
  const lower = url.toLowerCase();
  const https = lower.indexOf('https://') === 0;
  const http = lower.indexOf('http://') === 0;
  if (!https && !http) {
    return null;
  }
  const schemeEnd = url.indexOf('://');
  const rest = url.substring(schemeEnd + 3);
  if (rest.length === 0 || rest.indexOf('@') >= 0 || rest.indexOf('/') === 0) {
    return null;
  }
  return url;
}

export function isDown(amount) {
  return amount < 0;
}
