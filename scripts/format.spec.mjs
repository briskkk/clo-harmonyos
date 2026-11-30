import test from 'node:test';
import assert from 'node:assert/strict';
import {
  beijingDateKey,
  beijingMonthKey,
  formatBeijing,
  formatCny,
  formatPercentPoints,
  formatRatio,
  formatPlainAmount,
  formatQuantity,
  formatSignedAmount,
  isDown,
  normalizeBaseUrl,
  shiftMonthKey,
} from './format.mjs';

test('groups CNY and keeps the sign', () => {
  assert.equal(formatSignedAmount(1234.5), '+1,234.50');
  assert.equal(formatSignedAmount(-860), '-860.00');
  assert.equal(formatSignedAmount(0), '+0.00');
  assert.equal(formatCny(1234567.8), '¥1,234,567.80');
  assert.equal(formatCny(-12.3), '-¥12.30');
  assert.equal(formatPercentPoints(-0.32), '-0.32%');
  assert.equal(formatPercentPoints(1.2), '+1.20%');
  assert.equal(formatPlainAmount(-1000), '-1,000.00');
  assert.equal(formatSignedAmount(Number.NaN), '—');
  assert.equal(isDown(0), false);
  assert.equal(isDown(-0.01), true);
});

test('position ratio is converted before percent formatting', () => {
  const ratio = 0.01234;
  assert.equal(formatPercentPoints(ratio * 100), '+1.23%');
  assert.equal(formatRatio(ratio), '+1.23%');
  assert.equal(formatRatio(-0.5), '-50.00%');
});

test('Beijing calendar keys do not follow the device timezone', () => {
  assert.equal(beijingDateKey(Date.parse('2026-11-30T16:30:00.000Z')), '2026-12-01');
  assert.equal(beijingMonthKey(Date.parse('2026-11-30T16:30:00.000Z')), '2026-12');
  assert.equal(shiftMonthKey('2026-12', 1), '2027-01');
  assert.equal(shiftMonthKey('2026-01', -1), '2025-12');
  assert.equal(shiftMonthKey('2026-13', 1), '');
});

test('formats quantity and Beijing time', () => {
  assert.equal(formatQuantity(100), '100');
  assert.equal(formatQuantity(1.25), '1.25');
  assert.equal(formatQuantity(1.2), '1.2');
  assert.equal(formatBeijing('2026-11-30T13:51:00.000Z'), '2026-11-30 21:51');
  assert.equal(formatBeijing('not-a-date'), 'not-a-date');
});

test('normalizes the API base URL and rejects embedded credentials', () => {
  assert.equal(normalizeBaseUrl(' https://www.huayanpei.com/ '), 'https://www.huayanpei.com');
  assert.equal(normalizeBaseUrl('http://192.168.1.8:3000/'), 'http://192.168.1.8:3000');
  assert.equal(normalizeBaseUrl('https://user:secret@www.huayanpei.com'), null);
  assert.equal(normalizeBaseUrl('ftp://www.huayanpei.com'), null);
  assert.equal(normalizeBaseUrl('https://'), null);
  assert.equal(normalizeBaseUrl(''), null);
});
