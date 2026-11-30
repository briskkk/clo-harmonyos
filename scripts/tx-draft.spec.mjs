import test from 'node:test';
import assert from 'node:assert/strict';
import { buildTxBody, isIdempotencyKey, keepIdempotencyKey, roundCents } from './tx-draft.mjs';

const buy = {
  accountId: 'acc-1',
  assetId: 'asset-1',
  assetCls: 'STOCK',
  type: 'BUY',
  quantityText: '10',
  priceText: '12.5',
  amountText: '',
  feeText: '1',
  dateText: '2026-11-30',
  timeText: '10:00',
  note: '',
  settleCash: true,
  pendingFund: false,
  navDateText: '',
};

test('derives buy amount from quantity times price and rounds to cents', () => {
  const built = buildTxBody({ ...buy, quantityText: '3', priceText: '10.005' });
  assert.equal(built.error, '');
  const body = JSON.parse(built.body);
  assert.equal(body.amount, 30.02);
  assert.equal(body.quantity, 3);
  assert.equal(body.price, 10.005);
  assert.equal(body.fee, 1);
  assert.equal(body.occurredAt, '2026-11-30T10:00:00.000+08:00');
  assert.equal(body.note, null);
  assert.equal(body.settleCash, true);
  assert.equal(body.navSource, undefined);
  assert.equal(roundCents(10.005 * 3), 30.02);
});

test('identical drafts produce the identical body so the idempotency key can be reused', () => {
  const first = buildTxBody(buy);
  const second = buildTxBody(buy);
  assert.equal(first.body, second.body);
  assert.equal(keepIdempotencyKey('123e4567-e89b-12d3-a456-426614174000', first.body, second.body), true);
  const edited = buildTxBody({ ...buy, note: '改过' });
  assert.equal(keepIdempotencyKey('123e4567-e89b-12d3-a456-426614174000', first.body, edited.body), false);
  assert.equal(keepIdempotencyKey('short', first.body, second.body), false);
  assert.equal(isIdempotencyKey('123e4567-e89b-12d3-a456-426614174000'), true);
});

test('pending fund buy sends amount only and requires a nav date', () => {
  const missing = buildTxBody({
    ...buy,
    assetCls: 'FUND',
    pendingFund: true,
    amountText: '1000',
    quantityText: '1',
    priceText: '2',
    navDateText: '',
  });
  assert.match(missing.error, /净值日/);
  const built = buildTxBody({
    ...buy,
    assetCls: 'FUND',
    pendingFund: true,
    amountText: '1000',
    quantityText: '1',
    priceText: '2',
    navDateText: '2026-11-28',
  });
  const body = JSON.parse(built.body);
  assert.equal(body.quantity, null);
  assert.equal(body.price, null);
  assert.equal(body.amount, 1000);
  assert.equal(body.navSource, 'PENDING');
  assert.equal(body.navDate, '2026-11-28T12:00:00.000+08:00');
});

test('rejects an incomplete draft without building a body', () => {
  assert.equal(buildTxBody({ ...buy, accountId: '  ' }).error.length > 0, true);
  assert.equal(buildTxBody({ ...buy, dateText: '2026-02-31' }).body, '');
  assert.equal(buildTxBody({ ...buy, quantityText: '0' }).body, '');
  const note = '记'.repeat(201);
  assert.match(buildTxBody({ ...buy, note }).error, /200/);
});
