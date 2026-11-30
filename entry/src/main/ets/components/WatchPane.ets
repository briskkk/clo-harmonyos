import { AppModel } from '../model/AppModel';
import { CalendarDay, IntradaySeries, PerformanceData, QuoteRow } from '../model/Market';
import { PositionRow } from '../model/Rows';
import {
  beijingMonthKey,
  formatBeijing,
  formatCny,
  formatPlainAmount,
  formatRatio,
  formatSignedAmount,
  shiftMonthKey
} from '../common/Format';
import { benchmarkLabel, txTypeLabel } from '../common/Labels';
import { ToneText } from './ToneText';
import { Sparkline } from './Charts';

const BENCHMARKS: string[] = ['sh000300', 'sh000001', 'sz399006', 'sh000688'];

@Component
export struct WatchPane {
  @ObjectLink model: AppModel;
  @State refreshing: boolean = false;
  @State selected: string = '';
  private started: boolean = false;

  aboutToAppear(): void {
    if (this.started) {
      return;
    }
    this.started = true;
    if (!this.model.watchLoaded && !this.model.watchBusy) {
      this.model.loadWatch();
    }
  }

  aboutToUpdate(): void {
    if (this.selected.length === 0 && this.model.quotes.length > 0) {
      this.selected = this.model.quotes[0].symbol;
    }
  }

  private async reload(): Promise<void> {
    this.refreshing = true;
    try {
      await this.model.loadWatch();
    } finally {
      this.refreshing = false;
    }
  }

  private holding(symbol: string): PositionRow | null {
    for (let index = 0; index < this.model.positions.length; index++) {
      if (this.model.positions[index].symbol === symbol) {
        return this.model.positions[index];
      }
    }
    return null;
  }

  private seriesFor(symbol: string): IntradaySeries | null {
    for (let index = 0; index < this.model.intraday.length; index++) {
      if (this.model.intraday[index].symbol === symbol) {
        return this.model.intraday[index];
      }
    }
    return null;
  }

  private pricesOf(series: IntradaySeries | null): number[] {
    const values: number[] = [];
    if (series === null) {
      return values;
    }
    for (let index = 0; index < series.points.length; index++) {
      values.push(series.points[index].price);
    }
    return values;
  }

  private curveValues(): number[] {
    const values: number[] = [];
    if (this.model.performance === null) {
      return values;
    }
    const curve = this.model.performance.curve;
    for (let index = 0; index < curve.length; index++) {
      const pct = curve[index].pct;
      if (pct !== null) {
        values.push(pct);
      }
    }
    return values;
  }

  private hasBaseline(symbol: string): boolean {
    const series = this.seriesFor(symbol);
    return series !== null && series.prevClose !== null;
  }

  private curveCaption(): string {
    if (this.model.performance === null || this.model.performance.curve.length === 0) {
      return '';
    }
    const point = this.model.performance.curve[this.model.performance.curve.length - 1];
    if (point.pct === null) {
      return '';
    }
    let text = '期末时间加权 ' + formatRatio(point.pct);
    if (this.model.performance.benchmarkSymbol.length > 0) {
      text += ' · 基准 ' + benchmarkLabel(this.model.performance.benchmarkSymbol);
    }
    if (point.benchmarkPct !== null) {
      text += ' ' + formatRatio(point.benchmarkPct);
    }
    return text;
  }

  @Builder
  ratioLine(label: string, value: number | null) {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor($r('app.color.muted'))
        .layoutWeight(1)
      ToneText({
        amount: value === null ? 0 : value,
        missing: value === null,
        text: value === null ? '—' : formatRatio(value),
        textSize: 15
      })
    }
    .width('100%')
    .margin({ top: 8 })
  }

  @Builder
  quoteCell(quote: QuoteRow) {
    Column() {
      Row() {
        Column() {
          Text(this.quoteTitle(quote))
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.quoteMeta(quote))
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .margin({ top: 4 })
            .maxLines(2)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ right: 8 })

        Column() {
          Text(formatPlainAmount(quote.price))
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
          ToneText({
            amount: quote.changePct === null ? 0 : quote.changePct,
            missing: quote.changePct === null,
            text: quote.changePct === null ? '—' : formatRatio(quote.changePct),
            textSize: 13
          })
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')

      if (this.pricesOf(this.seriesFor(quote.symbol)).length > 1) {
        Sparkline({
          values: this.pricesOf(this.seriesFor(quote.symbol)),
          rising: this.quoteRising(quote),
          revision: this.model.stamp,
          plotHeight: 56,
          showBaseline: this.hasBaseline(quote.symbol),
          baseline: this.baselineOf(quote.symbol)
        })
          .width('100%')
          .margin({ top: 8 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      this.selected = quote.symbol;
      const held = this.holding(quote.symbol);
      if (held !== null) {
        this.model.openDetail(held.assetId);
      }
    })
  }

  private quoteTitle(quote: QuoteRow): string {
    const held = this.holding(quote.symbol);
    if (held === null) {
      return quote.symbol;
    }
    return held.name;
  }

  private quoteMeta(quote: QuoteRow): string {
    let text = quote.symbol;
    if (quote.tradingDate.length > 0) {
      text += ' · 交易日 ' + quote.tradingDate;
    }
    if (quote.source.length > 0) {
      text += ' · ' + quote.source;
    }
    if (quote.confidencePct !== null && quote.confidencePct < 50) {
      text += ' · 低置信估算';
    }
    if (quote.kind === 'SIMULATED' || quote.source.indexOf('SIMULATED') >= 0) {
      text += ' · 模拟行情';
    }
    if (quote.rawPrice !== null && Math.abs(quote.rawPrice - quote.price) >= 0.005) {
      text += ' · 原币 ' + formatPlainAmount(quote.rawPrice);
    }
    return text;
  }

  private quoteRising(quote: QuoteRow): boolean {
    if (quote.changePct !== null) {
      return quote.changePct >= 0;
    }
    return true;
  }

  private baselineOf(symbol: string): number {
    const series = this.seriesFor(symbol);
    if (series === null || series.prevClose === null) {
      return 0;
    }
    return series.prevClose;
  }

  build() {
    Refresh({ refreshing: this.refreshing }) {
      List({ space: 0 }) {
        if (!this.model.watchLoaded && this.model.watchError.length === 0) {
          ListItem() {
            Column() {
              LoadingProgress()
                .width(36)
                .height(36)
                .color($r('app.color.ink'))
              Text('正在读取看盘')
                .fontSize(14)
                .fontColor($r('app.color.muted'))
                .margin({ top: 12 })
            }
            .width('100%')
            .padding({ top: 48 })
            .alignItems(HorizontalAlign.Center)
          }
        }

        if (this.model.watchError.length > 0) {
          ListItem() {
            Text(this.model.watchError)
              .fontSize(13)
              .fontColor($r('app.color.rise'))
              .padding({ left: 20, right: 20, top: 12 })
          }
        }

        ListItem() {
          Column() {
            Text('实时报价')
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.ink'))
              .width('100%')
            Text('人民币价格来自报价接口。分时曲线用行情源价格，不在这里换汇。')
              .fontSize(12)
              .fontColor($r('app.color.muted'))
              .margin({ top: 4 })
              .width('100%')
            if (this.model.quoteProvider.length > 0) {
              Text('行情源 ' + this.model.quoteProvider)
                .fontSize(12)
                .fontColor($r('app.color.muted'))
                .margin({ top: 4 })
            }
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 12, bottom: 8 })
          .alignItems(HorizontalAlign.Start)
        }

        if (this.model.watchLoaded && this.model.quotes.length === 0 && this.model.positions.length === 0) {
          ListItem() {
            Text('还没有可报价的持仓。这里不会填入示例行情。')
              .fontSize(14)
              .fontColor($r('app.color.muted'))
              .padding({ left: 20, right: 20, top: 8, bottom: 12 })
          }
        }

        ForEach(this.model.quotes, (quote: QuoteRow, index: number) => {
          ListItem() {
            this.quoteCell(quote)
          }
          .border({ width: { bottom: 0.5 }, color: $r('app.color.line') })
        }, (quote: QuoteRow, index: number) => quote.symbol + '#' + index.toString())

        if (this.selected.length > 0) {
          ListItem() {
            this.intradayCard()
          }
          .padding({ left: 16, right: 16, top: 12, bottom: 8 })
        }

        ListItem() {
          this.performanceCard()
        }
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })

        ListItem() {
          this.calendarCard()
        }
        .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .onRefreshing(() => {
      this.reload();
    })
    .backgroundColor($r('app.color.page_background'))
  }

  @Builder
  intradayCard() {
    Column() {
      Text(this.selected + ' 分时')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
        .width('100%')
      if (this.model.intradayAsOf.length > 0) {
        Text('截至 ' + formatBeijing(this.model.intradayAsOf))
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 4 })
          .width('100%')
      }
      if (this.model.intradayError.length > 0) {
        Text(this.model.intradayError)
          .fontSize(13)
          .fontColor($r('app.color.rise'))
          .margin({ top: 8 })
          .width('100%')
      } else if (this.pricesOf(this.seriesFor(this.selected)).length === 0) {
        Text('这个标的暂无分时。基金只在交易时段给出估值曲线。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
      } else {
        Sparkline({
          values: this.pricesOf(this.seriesFor(this.selected)),
          rising: this.selectedRising(),
          revision: this.model.stamp,
          plotHeight: 140,
          showBaseline: this.hasBaseline(this.selected),
          baseline: this.baselineOf(this.selected)
        })
          .width('100%')
          .margin({ top: 8 })
        Text('灰线是昨收。价格是行情源原币，不是客户端折算。')
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 6 })
          .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  private selectedRising(): boolean {
    const series = this.seriesFor(this.selected);
    const values = this.pricesOf(series);
    if (values.length === 0) {
      return true;
    }
    if (series !== null && series.prevClose !== null) {
      return values[values.length - 1] >= series.prevClose;
    }
    return values[values.length - 1] >= values[0];
  }

  @Builder
  performanceFigures(data: PerformanceData) {
    Column() {
      this.ratioLine('累计时间加权', data.twrCumulative)
      this.ratioLine('年化时间加权', data.twrAnnualized)
      this.ratioLine('资金加权年化', data.xirr)
      this.ratioLine('最大回撤', data.maxDrawdown)
      this.ratioLine('年化波动', data.annualizedVolatility)
      Row() {
        Text('净投入')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .layoutWeight(1)
        Text(data.contributions === null ? '—' : formatCny(data.contributions))
          .fontSize(15)
          .fontColor($r('app.color.ink'))
      }
      .width('100%')
      .margin({ top: 8 })
      Row() {
        Text('投资收益')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .layoutWeight(1)
        ToneText({
          amount: data.investmentReturn === null ? 0 : data.investmentReturn,
          missing: data.investmentReturn === null,
          text: data.investmentReturn === null ? '—' : formatSignedAmount(data.investmentReturn),
          textSize: 15
        })
      }
      .width('100%')
      .margin({ top: 8 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  performanceCard() {
    Column() {
      Text('区间收益与风险')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
        .width('100%')
      Text('全区间口径，来自收益接口。比值在这里只换成百分数显示。')
        .fontSize(12)
        .fontColor($r('app.color.muted'))
        .margin({ top: 4 })
        .width('100%')

      Row() {
        ForEach(BENCHMARKS, (symbol: string) => {
          Text(benchmarkLabel(symbol))
            .fontSize(12)
            .fontWeight(this.model.benchmark === symbol ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.model.benchmark === symbol ? $r('app.color.page_background') : $r('app.color.ink'))
            .padding({ left: 8, right: 8, top: 6, bottom: 6 })
            .backgroundColor(this.model.benchmark === symbol ? $r('app.color.ink') : Color.Transparent)
            .borderRadius(12)
            .margin({ right: 6, top: 10 })
            .onClick(() => {
              this.model.setBenchmark(symbol);
            })
        }, (symbol: string) => symbol)
      }
      .width('100%')

      if (this.model.performanceError.length > 0) {
        Text(this.model.performanceError)
          .fontSize(13)
          .fontColor($r('app.color.rise'))
          .margin({ top: 12 })
          .width('100%')
      } else if (this.model.performance !== null) {
        this.performanceFigures(this.model.performance as PerformanceData)

        if (this.curveValues().length > 1) {
          Text('时间加权曲线')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 14 })
            .width('100%')
          Sparkline({
            values: this.curveValues(),
            rising: this.curveValues()[this.curveValues().length - 1] >= 0,
            revision: this.model.stamp,
            plotHeight: 120
          })
            .width('100%')
            .margin({ top: 6 })
        }
        if (this.curveCaption().length > 0) {
          Text(this.curveCaption())
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .margin({ top: 6 })
            .width('100%')
        }
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  calendarCard() {
    Column() {
      Row() {
        Text('收益日历')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.ink'))
          .layoutWeight(1)
        Text('上月')
          .fontSize(13)
          .fontColor($r('app.color.ink'))
          .padding({ left: 8, right: 8 })
          .onClick(() => {
            const prev = shiftMonthKey(this.model.calendarMonth, -1);
            if (prev.length > 0) {
              this.model.loadCalendar(prev);
            }
          })
        Text(this.model.calendarMonth.length > 0 ? this.model.calendarMonth : '—')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
        Text('下月')
          .fontSize(13)
          .fontColor(this.canNext() ? $r('app.color.ink') : $r('app.color.muted'))
          .padding({ left: 8 })
          .onClick(() => {
            if (!this.canNext()) {
              return;
            }
            const next = shiftMonthKey(this.model.calendarMonth, 1);
            if (next.length > 0) {
              this.model.loadCalendar(next);
            }
          })
      }
      .width('100%')

      if (this.model.calendarMonthPnl !== null) {
        Row() {
          Text('本月已观察 ' + this.model.calendarDaysCount.toString() + ' 天')
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .layoutWeight(1)
          ToneText({
            amount: this.model.calendarMonthPnl,
            missing: false,
            text: formatSignedAmount(this.model.calendarMonthPnl),
            textSize: 15
          })
        }
        .width('100%')
        .margin({ top: 10 })
      }

      if (this.model.calendarError.length > 0) {
        Text(this.model.calendarError)
          .fontSize(13)
          .fontColor($r('app.color.rise'))
          .margin({ top: 8 })
          .width('100%')
      }

      ForEach(this.model.calendarDays, (day: CalendarDay, index: number) => {
        Column() {
          Row() {
            Text(day.date.substring(8))
              .fontSize(14)
              .fontColor($r('app.color.ink'))
              .width(28)
            ToneText({
              amount: day.pnl,
              missing: false,
              text: formatSignedAmount(day.pnl) + (day.pnlPct === null ? '' : '  ' + formatRatio(day.pnlPct)),
              textSize: 14
            })
              .margin({ left: 8 })
              .layoutWeight(1)
          }
          .width('100%')
          if (day.hasGap || day.unsettled) {
            Text((day.unsettled ? '估值未完成' : '') + (day.unsettled && day.hasGap ? ' · ' : '') + (day.hasGap ? '估值缺口' : ''))
              .fontSize(12)
              .fontColor($r('app.color.muted'))
              .margin({ top: 2 })
          }
          if (day.transactions.length > 0) {
            Text(this.dayTrades(day))
              .fontSize(12)
              .fontColor($r('app.color.muted'))
              .margin({ top: 2 })
              .maxLines(2)
          }
        }
        .width('100%')
        .padding({ top: 8, bottom: 8 })
        .alignItems(HorizontalAlign.Start)
      }, (day: CalendarDay, index: number) => day.date + '#' + index.toString())
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  private canNext(): boolean {
    const next = shiftMonthKey(this.model.calendarMonth, 1);
    const current = beijingMonthKey(Date.now());
    return next.length > 0 && current.length > 0 && next <= current;
  }

  private dayTrades(day: CalendarDay): string {
    let text = '';
    const limit = day.transactions.length > 3 ? 3 : day.transactions.length;
    for (let index = 0; index < limit; index++) {
      const tx = day.transactions[index];
      if (text.length > 0) {
        text += ' · ';
      }
      text += txTypeLabel(tx.type) + ' ' + tx.assetName;
    }
    if (day.transactions.length > 3) {
      text += ' · 还有 ' + (day.transactions.length - 3).toString() + ' 笔';
    }
    return text;
  }
}
