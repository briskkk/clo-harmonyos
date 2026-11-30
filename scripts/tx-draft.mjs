// Keep in sync with entry/src/main/ets/common/TxDraft.ets.
// Builds the POST /api/transactions body. Does not price holdings.

const QTY_TYPES = ['BUY', 'SELL', 'TRANSFER_IN', 'TRANSFER_OUT'];
const PRICE_TYPES = ['BUY', 'SELL'];
const KEY_PATTERN = /^[A-Za-z0-9._:-]{8,128}$/;

export function parseDecimal(text) {
  const trimmed = String(text ?? '').trim();
  if (trimmed.length === 0 || trimmed.indexOf(',') >= 0 || trimmed.indexOf(' ') >= 0) {
    return null;
  }
  const value = Number(trimmed);
  if (!Number.isFinite(value)) {
    return null;
  }
  return value;
}

export function roundCents(value) {
  if (!Number.isFinite(value)) {
    return null;
  }
  return Math.round(value * 100) / 100;
}

function validDateKey(text) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(text)) {
    return false;
  }
  const year = Number(text.substring(0, 4));
  const month = Number(text.substring(5, 7));
  const day = Number(text.substring(8, 10));
  if (!Number.isFinite(year) || !Number.isFinite(month) || !Number.isFinite(day)) {
    return false;
  }
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }
  const probe = new Date(Date.UTC(year, month - 1, day));
  return probe.getUTCFullYear() === year && probe.getUTCMonth() === month - 1 && probe.getUTCDate() === day;
}

function validTime(text) {
  return /^([01]\d|2[0-3]):[0-5]\d$/.test(text);
}

function jsonNum(value) {
  return JSON.stringify(value);
}

function jsonStr(value) {
  return JSON.stringify(value);
}

export function buildTxBody(input) {
  const accountId = String(input.accountId ?? '').trim();
  const assetId = String(input.assetId ?? '').trim();
  const type = String(input.type ?? '').trim();
  const assetCls = String(input.assetCls ?? '').trim();
  const dateText = String(input.dateText ?? '').trim();
  const timeText = String(input.timeText ?? '').trim();
  const noteText = String(input.note ?? '').trim();
  const pendingFund = input.pendingFund === true;
  const settleCash = input.settleCash === true;
  if (accountId.length === 0) {
    return { body: '', error: '请选择账户' };
  }
  if (assetId.length === 0) {
    return { body: '', error: '请选择资产' };
  }
  if (type.length === 0) {
    return { body: '', error: '请选择类型' };
  }
  if (!validDateKey(dateText) || !validTime(timeText)) {
    return { body: '', error: '请填写有效的成交日期和时间' };
  }
  if (noteText.length > 200) {
    return { body: '', error: '备注最多 200 字' };
  }
  if (pendingFund && (type !== 'BUY' || assetCls !== 'FUND')) {
    return { body: '', error: '待确认申购只适用于基金买入' };
  }
  if (pendingFund && !settleCash) {
    return { body: '', error: '待确认基金申购必须勾选现金联动结算' };
  }

  let quantity = pendingFund ? null : parseDecimal(input.quantityText);
  let price = pendingFund ? null : parseDecimal(input.priceText);
  let amount = parseDecimal(input.amountText);
  const feeParsed = parseDecimal(input.feeText);
  const fee = feeParsed === null ? 0 : feeParsed;
  if (fee < 0) {
    return { body: '', error: '手续费不能为负' };
  }
  const needsQty = QTY_TYPES.indexOf(type) >= 0 && !pendingFund;
  const needsPrice = PRICE_TYPES.indexOf(type) >= 0 && !pendingFund;
  if (needsQty && (quantity === null || quantity <= 0)) {
    return { body: '', error: '该类型需要正数数量' };
  }
  if (needsPrice && (price === null || price <= 0)) {
    return { body: '', error: '该类型需要正数单价' };
  }
  if (!needsQty) {
    quantity = null;
  }
  if (!needsPrice) {
    price = null;
  }
  if ((type === 'BUY' || type === 'SELL') && !pendingFund && amount === null && quantity !== null && price !== null) {
    amount = roundCents(quantity * price);
  }
  if (amount === null || amount <= 0) {
    return { body: '', error: pendingFund ? '请填写大于 0 的申购金额' : '请填写大于 0 的金额' };
  }
  amount = roundCents(amount);
  if (amount === null || amount <= 0) {
    return { body: '', error: '请填写大于 0 的金额' };
  }

  let navDateIso = '';
  if (pendingFund) {
    const navDateText = String(input.navDateText ?? '').trim();
    if (!validDateKey(navDateText)) {
      return { body: '', error: '请填写成交净值日' };
    }
    navDateIso = navDateText + 'T12:00:00.000+08:00';
  }

  const occurredAt = dateText + 'T' + timeText + ':00.000+08:00';
  let body = '{"accountId":' + jsonStr(accountId)
    + ',"assetId":' + jsonStr(assetId)
    + ',"type":' + jsonStr(type)
    + ',"quantity":' + (quantity === null ? 'null' : jsonNum(quantity))
    + ',"price":' + (price === null ? 'null' : jsonNum(price))
    + ',"amount":' + jsonNum(amount)
    + ',"fee":' + jsonNum(roundCents(fee))
    + ',"occurredAt":' + jsonStr(occurredAt)
    + ',"note":' + (noteText.length === 0 ? 'null' : jsonStr(noteText));
  if (pendingFund) {
    body += ',"navDate":' + jsonStr(navDateIso) + ',"navSource":"PENDING"';
  }
  body += ',"settleCash":' + (settleCash ? 'true' : 'false') + '}';
  return { body, error: '' };
}

/** 同一次提交（请求体相同）在成功前复用幂等键。内容变了就是另一笔，换新键。 */
export function keepIdempotencyKey(storedKey, storedBody, nextBody) {
  if (typeof storedKey !== 'string' || typeof storedBody !== 'string' || typeof nextBody !== 'string') {
    return false;
  }
  if (!KEY_PATTERN.test(storedKey)) {
    return false;
  }
  return storedBody.length > 0 && storedBody === nextBody;
}

export function isIdempotencyKey(value) {
  return typeof value === 'string' && KEY_PATTERN.test(value);
}
