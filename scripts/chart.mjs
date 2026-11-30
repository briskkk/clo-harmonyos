// Keep in sync with entry/src/main/ets/common/Chart.ets.
// Geometry only. It does not derive returns.

export function sampleValues(values, maxPoints) {
  const out = [];
  if (!Array.isArray(values) || values.length === 0) {
    return out;
  }
  if (!Number.isFinite(maxPoints) || maxPoints < 2 || values.length <= maxPoints) {
    for (let index = 0; index < values.length; index++) {
      out.push(values[index]);
    }
    return out;
  }
  const last = values.length - 1;
  const slots = maxPoints - 1;
  for (let index = 0; index < slots; index++) {
    const source = Math.floor(index * last / slots);
    out.push(values[source]);
  }
  out.push(values[last]);
  return out;
}

export function mapLine(values, width, height, pad, baseline) {
  const points = [];
  let baselineY = -1;
  if (!Array.isArray(values) || values.length === 0 || !(width > pad * 2) || !(height > pad * 2)) {
    return { points, baselineY };
  }
  let min = values[0];
  let max = values[0];
  for (let index = 1; index < values.length; index++) {
    if (values[index] < min) {
      min = values[index];
    }
    if (values[index] > max) {
      max = values[index];
    }
  }
  if (baseline !== null && baseline !== undefined && Number.isFinite(baseline)) {
    if (baseline < min) {
      min = baseline;
    }
    if (baseline > max) {
      max = baseline;
    }
  }
  const span = max - min;
  const innerW = width - pad * 2;
  const innerH = height - pad * 2;
  const last = values.length - 1;
  for (let index = 0; index < values.length; index++) {
    const x = values.length === 1 ? width / 2 : pad + innerW * index / last;
    const y = span === 0 ? height / 2 : pad + innerH * (1 - (values[index] - min) / span);
    points.push({ x, y });
  }
  if (baseline !== null && baseline !== undefined && Number.isFinite(baseline)) {
    baselineY = span === 0 ? height / 2 : pad + innerH * (1 - (baseline - min) / span);
  }
  return { points, baselineY };
}
