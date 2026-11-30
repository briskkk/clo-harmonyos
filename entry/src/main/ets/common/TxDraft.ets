/**
 * POST /api/transactions 的请求体。
 * 金额留空时按数量 × 单价并四舍五入到分，和网页录入同一条规则。
 * 不在这里估算份额、净值日或持仓。
 * 算法与 scripts/tx-draft.mjs 一致。
 */
import { JSON } from '@kit.ArkTS';

const QTY_TYPES: string[] = ['BUY', 'SELL', 'TRANSFER_IN', 'TRANSFER_OUT'];
const PRICE_TYPES: string[] = ['BUY', 'SELL'];
const KEY_PATTERN: RegExp = /^[A-Za-z0-9._:-]{8,128}$/;

export class TxDraftInput {
  accountId: string = '';
  assetId: string = '';
  assetCls: string = '';
  type: string = 'BUY';
  quantityText: string = '';
  priceText: string = '';
  amountText: string = '';
  feeText: string = '';
  dateText: string = '';
  timeText: string = '';
  note: string = '';
  settleCash: boolean = false;
  pendingFund: boolean = false;
  navDateText: string = '';
}

export class TxDraftResult {
  body: string = '';
  error: string = '';
}

export function parseDecimal(text: string): number | null {
  const trimmed = text.trim();
  if (trimmed.length === 0 || trimmed.indexOf(',') >= 0 || trimmed.indexOf(' ') >= 0) {
    return null;
  }
  const value = Number(trimmed);
  if (!Number.isFinite(value)) {
    return null;
  }
  return value;
}

export function roundCents(value: number): number | null {
  if (!Number.isFinite(value)) {
    return null;
  }
  return Math.round(value * 100) / 100;
}

function validDateKey(text: string): boolean {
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

function validTime(text: string): boolean {
  return /^([01]\d|2[0-3]):[0-5]\d$/.test(text);
}

function jsonNum(value: number): string {
  return JSON.stringify(value);
}

function jsonStr(value: string): string {
  return JSON.stringify(value);
}

function contains(list: string[], value: string): boolean {
  for (let index = 0; index < list.length; index++) {
    if (list[index] === value) {
      return true;
    }
  }
  return false;
}

export function buildTxBody(input: TxDraftInput): TxDraftResult {
  const result = new TxDraftResult();
  const accountId = input.accountId.trim();
  const assetId = input.assetId.trim();
  const type = input.type.trim();
  const assetCls = input.assetCls.trim();
  const dateText = input.dateText.trim();
  const timeText = input.timeText.trim();
  const noteText = input.note.trim();
  const pendingFund = input.pendingFund === true;
  const settleCash = input.settleCash === true;
  if (accountId.length === 0) {
    result.error = '请选择账户';
    return result;
  }
  if (assetId.length === 0) {
    result.error = '请选择资产';
    return result;
  }
  if (type.length === 0) {
    result.error = '请选择类型';
    return result;
  }
  if (!validDateKey(dateText) || !validTime(timeText)) {
    result.error = '请填写有效的成交日期和时间';
    return result;
  }
  if (noteText.length > 200) {
    result.error = '备注最多 200 字';
    return result;
  }
  if (pendingFund && (type !== 'BUY' || assetCls !== 'FUND')) {
    result.error = '待确认申购只适用于基金买入';
    return result;
  }
  if (pendingFund && !settleCash) {
    result.error = '待确认基金申购必须勾选现金联动结算';
    return result;
  }

  let quantity: number | null = pendingFund ? null : parseDecimal(input.quantityText);
  let price: number | null = pendingFund ? null : parseDecimal(input.priceText);
  let amount: number | null = parseDecimal(input.amountText);
  const feeParsed = parseDecimal(input.feeText);
  let fee = feeParsed === null ? 0 : feeParsed;
  if (fee < 0) {
    result.error = '手续费不能为负';
    return result;
  }
  const needsQty = contains(QTY_TYPES, type) && !pendingFund;
  const needsPrice = contains(PRICE_TYPES, type) && !pendingFund;
  if (needsQty && (quantity === null || quantity <= 0)) {
    result.error = '该类型需要正数数量';
    return result;
  }
  if (needsPrice && (price === null || price <= 0)) {
    result.error = '该类型需要正数单价';
    return result;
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
    result.error = pendingFund ? '请填写大于 0 的申购金额' : '请填写大于 0 的金额';
    return result;
  }
  const roundedAmount = roundCents(amount);
  const roundedFee = roundCents(fee);
  if (roundedAmount === null || roundedAmount <= 0 || roundedFee === null) {
    result.error = '请填写大于 0 的金额';
    return result;
  }
  amount = roundedAmount;
  fee = roundedFee;

  let navDateIso = '';
  if (pendingFund) {
    const navDateText = input.navDateText.trim();
    if (!validDateKey(navDateText)) {
      result.error = '请填写成交净值日';
      return result;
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
    + ',"fee":' + jsonNum(fee)
    + ',"occurredAt":' + jsonStr(occurredAt)
    + ',"note":' + (noteText.length === 0 ? 'null' : jsonStr(noteText));
  if (pendingFund) {
    body += ',"navDate":' + jsonStr(navDateIso) + ',"navSource":"PENDING"';
  }
  body += ',"settleCash":' + (settleCash ? 'true' : 'false') + '}';
  result.body = body;
  return result;
}

export function keepIdempotencyKey(storedKey: string, storedBody: string, nextBody: string): boolean {
  if (!KEY_PATTERN.test(storedKey)) {
    return false;
  }
  return storedBody.length > 0 && storedBody === nextBody;
}

export function isIdempotencyKey(value: string): boolean {
  return KEY_PATTERN.test(value);
}
