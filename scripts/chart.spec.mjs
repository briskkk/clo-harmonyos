import test from 'node:test';
import assert from 'node:assert/strict';
import { mapLine, sampleValues } from './chart.mjs';

test('sampling keeps the latest server point', () => {
  const values = [];
  for (let index = 0; index < 10; index++) {
    values.push(index);
  }
  const sampled = sampleValues(values, 4);
  assert.deepEqual(sampled, [0, 3, 6, 9]);
  assert.deepEqual(sampleValues([1, 2], 8), [1, 2]);
  assert.deepEqual(sampleValues([], 8), []);
});

test('line mapping puts the higher value above and can mark a baseline', () => {
  const layout = mapLine([1, 3], 100, 40, 0, 2);
  assert.equal(layout.points.length, 2);
  assert.ok(layout.points[1].y < layout.points[0].y);
  assert.ok(layout.baselineY > layout.points[1].y);
  assert.ok(layout.baselineY < layout.points[0].y);
  const flat = mapLine([5, 5], 100, 40, 0, null);
  assert.equal(flat.points[0].y, 20);
  assert.equal(flat.baselineY, -1);
});
