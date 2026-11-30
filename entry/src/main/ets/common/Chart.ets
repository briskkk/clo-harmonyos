/**
 * 把服务端序列画进画布。只做坐标映射，不计算收益。
 * 算法与 scripts/chart.mjs 一致。
 */

export class PlotPoint {
  x: number = 0;
  y: number = 0;
}

export class LineLayout {
  points: PlotPoint[] = [];
  /** -1 表示没有昨收基线。 */
  baselineY: number = -1;
}

export class CandlePlot {
  center: number = 0;
  half: number = 1;
  highY: number = 0;
  lowY: number = 0;
  bodyTop: number = 0;
  bodyBottom: number = 0;
  rising: boolean = true;
}

export function sampleValues(values: number[], maxPoints: number): number[] {
  const out: number[] = [];
  if (values.length === 0) {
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

export function mapLine(values: number[], width: number, height: number, pad: number, baseline: number | null): LineLayout {
  const layout = new LineLayout();
  if (values.length === 0 || !(width > pad * 2) || !(height > pad * 2)) {
    return layout;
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
  if (baseline !== null && Number.isFinite(baseline)) {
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
    const point = new PlotPoint();
    point.x = values.length === 1 ? width / 2 : pad + innerW * index / last;
    point.y = span === 0 ? height / 2 : pad + innerH * (1 - (values[index] - min) / span);
    layout.points.push(point);
  }
  if (baseline !== null && Number.isFinite(baseline)) {
    layout.baselineY = span === 0 ? height / 2 : pad + innerH * (1 - (baseline - min) / span);
  }
  return layout;
}

export function mapCandles(opens: number[], highs: number[], lows: number[], closes: number[], width: number,
  height: number, pad: number): CandlePlot[] {
  const plots: CandlePlot[] = [];
  const count = opens.length;
  if (count === 0 || highs.length !== count || lows.length !== count || closes.length !== count) {
    return plots;
  }
  if (!(width > pad * 2) || !(height > pad * 2)) {
    return plots;
  }
  let min = lows[0];
  let max = highs[0];
  for (let index = 0; index < count; index++) {
    if (lows[index] < min) {
      min = lows[index];
    }
    if (highs[index] > max) {
      max = highs[index];
    }
  }
  const span = max - min;
  const innerW = width - pad * 2;
  const innerH = height - pad * 2;
  const slot = innerW / count;
  const half = slot * 0.28;
  for (let index = 0; index < count; index++) {
    const plot = new CandlePlot();
    plot.center = pad + slot * index + slot / 2;
    plot.half = half < 1 ? 1 : half;
    plot.highY = span === 0 ? height / 2 : pad + innerH * (1 - (highs[index] - min) / span);
    plot.lowY = span === 0 ? height / 2 : pad + innerH * (1 - (lows[index] - min) / span);
    const openY = span === 0 ? height / 2 : pad + innerH * (1 - (opens[index] - min) / span);
    const closeY = span === 0 ? height / 2 : pad + innerH * (1 - (closes[index] - min) / span);
    plot.rising = closes[index] >= opens[index];
    plot.bodyTop = openY < closeY ? openY : closeY;
    plot.bodyBottom = openY > closeY ? openY : closeY;
    if (plot.bodyBottom - plot.bodyTop < 1) {
      plot.bodyBottom = plot.bodyTop + 1;
    }
    plots.push(plot);
  }
  return plots;
}
