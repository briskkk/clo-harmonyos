import { CandlePlot, PlotPoint, mapCandles, mapLine, sampleValues } from '../common/Chart';

const RISE = '#C4313D';
const FALL = '#1F7A45';
const MUTED = '#7A726C';
const GRID = '#E4DCD2';

@Component
export struct Sparkline {
  @Prop values: number[] = [];
  @Prop rising: boolean = true;
  @Prop revision: number = 0;
  @Prop plotHeight: number = 128;
  @Prop showBaseline: boolean = false;
  @Prop baseline: number = 0;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;
  private areaWidth: number = 0;

  aboutToUpdate(): void {
    this.paint();
  }

  private paint(): void {
    if (!this.ready || this.areaWidth <= 0) {
      return;
    }
    const width = this.areaWidth;
    const height = this.plotHeight;
    const unused = this.revision;
    if (unused < 0) {
      return;
    }
    this.context.clearRect(0, 0, width, height);
    const sampled = sampleValues(this.values, 80);
    const base: number | null = this.showBaseline ? this.baseline : null;
    const layout = mapLine(sampled, width, height, 8, base);
    if (layout.baselineY >= 0) {
      this.context.strokeStyle = GRID;
      this.context.lineWidth = 1;
      this.context.beginPath();
      this.context.moveTo(8, layout.baselineY);
      this.context.lineTo(width - 8, layout.baselineY);
      this.context.stroke();
    }
    this.strokePoints(layout.points, this.rising ? RISE : FALL, 2);
  }

  private strokePoints(points: PlotPoint[], color: string, width: number): void {
    if (points.length === 0) {
      return;
    }
    this.context.strokeStyle = color;
    this.context.lineWidth = width;
    this.context.beginPath();
    this.context.moveTo(points[0].x, points[0].y);
    for (let index = 1; index < points.length; index++) {
      this.context.lineTo(points[index].x, points[index].y);
    }
    if (points.length === 1) {
      this.context.lineTo(points[0].x + 1, points[0].y);
    }
    this.context.stroke();
  }

  build() {
    Canvas(this.context)
      .width('100%')
      .height(this.plotHeight)
      .onReady(() => {
        this.ready = true;
        this.paint();
      })
      .onAreaChange((oldValue: Area, newValue: Area) => {
        if (typeof newValue.width === 'number' && newValue.width > 0 && newValue.width !== oldValue.width) {
          this.areaWidth = newValue.width;
          this.paint();
        } else if (typeof newValue.width === 'number' && newValue.width > 0 && this.areaWidth === 0) {
          this.areaWidth = newValue.width;
          this.paint();
        }
      })
      .backgroundColor(Color.Transparent)
  }
}

@Component
export struct DualSparkline {
  @Prop primary: number[] = [];
  @Prop secondary: number[] = [];
  @Prop revision: number = 0;
  @Prop plotHeight: number = 140;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;
  private areaWidth: number = 0;

  aboutToUpdate(): void {
    this.paint();
  }

  private paint(): void {
    if (!this.ready || this.areaWidth <= 0 || this.revision < 0) {
      return;
    }
    const width = this.areaWidth;
    const height = this.plotHeight;
    this.context.clearRect(0, 0, width, height);
    const primary = sampleValues(this.primary, 80);
    const secondary = sampleValues(this.secondary, 80);
    if (primary.length === 0) {
      return;
    }
    let min = primary[0];
    let max = primary[0];
    min = foldMin(primary, min);
    max = foldMax(primary, max);
    if (secondary.length > 0) {
      min = foldMin(secondary, min);
      max = foldMax(secondary, max);
    }
    this.strokePoints(place(secondary, min, max, width, height), MUTED, 1.5);
    const rising = primary[primary.length - 1] >= primary[0];
    this.strokePoints(place(primary, min, max, width, height), rising ? RISE : FALL, 2);
  }

  private strokePoints(points: PlotPoint[], color: string, width: number): void {
    if (points.length === 0) {
      return;
    }
    this.context.strokeStyle = color;
    this.context.lineWidth = width;
    this.context.beginPath();
    this.context.moveTo(points[0].x, points[0].y);
    for (let index = 1; index < points.length; index++) {
      this.context.lineTo(points[index].x, points[index].y);
    }
    if (points.length === 1) {
      this.context.lineTo(points[0].x + 1, points[0].y);
    }
    this.context.stroke();
  }

  build() {
    Canvas(this.context)
      .width('100%')
      .height(this.plotHeight)
      .onReady(() => {
        this.ready = true;
        this.paint();
      })
      .onAreaChange((oldValue: Area, newValue: Area) => {
        if (typeof newValue.width === 'number' && newValue.width > 0 &&
          (this.areaWidth === 0 || newValue.width !== oldValue.width)) {
          this.areaWidth = newValue.width;
          this.paint();
        }
      })
      .backgroundColor(Color.Transparent)
  }
}

@Component
export struct CandleChart {
  @Prop opens: number[] = [];
  @Prop highs: number[] = [];
  @Prop lows: number[] = [];
  @Prop closes: number[] = [];
  @Prop buyAt: number[] = [];
  @Prop sellAt: number[] = [];
  @Prop revision: number = 0;
  @Prop plotHeight: number = 180;
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private ready: boolean = false;
  private areaWidth: number = 0;

  aboutToUpdate(): void {
    this.paint();
  }

  private paint(): void {
    if (!this.ready || this.areaWidth <= 0 || this.revision < 0) {
      return;
    }
    const width = this.areaWidth;
    const height = this.plotHeight;
    this.context.clearRect(0, 0, width, height);
    const plots = mapCandles(this.opens, this.highs, this.lows, this.closes, width, height, 8);
    for (let index = 0; index < plots.length; index++) {
      this.drawCandle(plots[index], hasIndex(this.buyAt, index), hasIndex(this.sellAt, index));
    }
  }

  private drawCandle(plot: CandlePlot, buy: boolean, sell: boolean): void {
    const color = plot.rising ? RISE : FALL;
    this.context.strokeStyle = color;
    this.context.fillStyle = color;
    this.context.lineWidth = 1;
    this.context.beginPath();
    this.context.moveTo(plot.center, plot.highY);
    this.context.lineTo(plot.center, plot.lowY);
    this.context.stroke();
    this.context.fillRect(plot.center - plot.half, plot.bodyTop, plot.half * 2, plot.bodyBottom - plot.bodyTop);
    if (buy) {
      this.context.fillStyle = RISE;
      this.context.beginPath();
      this.context.arc(plot.center, plot.highY - 6, 3, 0, Math.PI * 2);
      this.context.fill();
    }
    if (sell) {
      this.context.fillStyle = FALL;
      this.context.beginPath();
      this.context.arc(plot.center, plot.lowY + 6, 3, 0, Math.PI * 2);
      this.context.fill();
    }
  }

  build() {
    Canvas(this.context)
      .width('100%')
      .height(this.plotHeight)
      .onReady(() => {
        this.ready = true;
        this.paint();
      })
      .onAreaChange((oldValue: Area, newValue: Area) => {
        if (typeof newValue.width === 'number' && newValue.width > 0 &&
          (this.areaWidth === 0 || newValue.width !== oldValue.width)) {
          this.areaWidth = newValue.width;
          this.paint();
        }
      })
      .backgroundColor(Color.Transparent)
  }
}

function foldMin(values: number[], start: number): number {
  let min = start;
  for (let index = 0; index < values.length; index++) {
    if (values[index] < min) {
      min = values[index];
    }
  }
  return min;
}

function foldMax(values: number[], start: number): number {
  let max = start;
  for (let index = 0; index < values.length; index++) {
    if (values[index] > max) {
      max = values[index];
    }
  }
  return max;
}

function place(values: number[], min: number, max: number, width: number, height: number): PlotPoint[] {
  const points: PlotPoint[] = [];
  if (values.length === 0 || width <= 16 || height <= 16) {
    return points;
  }
  const span = max - min;
  const pad = 8;
  const innerW = width - pad * 2;
  const innerH = height - pad * 2;
  const last = values.length - 1;
  for (let index = 0; index < values.length; index++) {
    const point = new PlotPoint();
    point.x = values.length === 1 ? width / 2 : pad + innerW * index / last;
    point.y = span === 0 ? height / 2 : pad + innerH * (1 - (values[index] - min) / span);
    points.push(point);
  }
  return points;
}

function hasIndex(list: number[], value: number): boolean {
  for (let index = 0; index < list.length; index++) {
    if (list[index] === value) {
      return true;
    }
  }
  return false;
}
