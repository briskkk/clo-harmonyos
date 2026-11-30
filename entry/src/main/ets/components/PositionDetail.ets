import { AppModel } from '../model/AppModel';
import { AssetDetail, QuoteRow, TradeMark } from '../model/Market';
import { PositionRow } from '../model/Rows';
import { formatBeijing, formatCny, formatPlainAmount, formatQuantity, formatRatio, formatSignedAmount } from '../common/Format';
import { assetClassLabel, txTypeLabel } from '../common/Labels';
import { ToneText } from './ToneText';
import { CandleChart, Sparkline } from './Charts';

@Component
export struct PositionDetail {
  @ObjectLink model: AppModel;

  private detail(): AssetDetail | null {
    return this.model.detail;
  }

  private shownQuote(detail: AssetDetail): QuoteRow | null {
    if (detail.liveQuote !== null) {
      return detail.liveQuote;
    }
    return detail.quote;
  }

  private quotePrice(detail: AssetDetail): number {
    const quote = this.shownQuote(detail);
    if (quote === null) {
      return 0;
    }
    return quote.price;
  }

  private quoteChange(detail: AssetDetail): number | null {
    const quote = this.shownQuote(detail);
    if (quote === null) {
      return null;
    }
    return quote.changePct;
  }

  private money(value: number): string {
    return formatCny(value);
  }

  @Builder
  numberRow(label: string, value: string) {
    Row() {
      Text(label)
        .fontSize(13)
        .fontColor($r('app.color.muted'))
        .layoutWeight(1)
      Text(value)
        .fontSize(15)
        .fontColor($r('app.color.ink'))
    }
    .width('100%')
    .margin({ top: 8 })
  }

  private intradayPrices(detail: AssetDetail): number[] {
    const values: number[] = [];
    if (detail.intraday === null) {
      return values;
    }
    for (let index = 0; index < detail.intraday.points.length; index++) {
      values.push(detail.intraday.points[index].price);
    }
    return values;
  }

  private columnOf(detail: AssetDetail, field: string): number[] {
    const values: number[] = [];
    for (let index = 0; index < detail.bars.length; index++) {
      const bar = detail.bars[index];
      if (field === 'open') {
        values.push(bar.open);
      } else if (field === 'high') {
        values.push(bar.high);
      } else if (field === 'low') {
        values.push(bar.low);
      } else {
        values.push(bar.close);
      }
    }
    return values;
  }

  private marksOf(detail: AssetDetail, type: string): number[] {
    const indexes: number[] = [];
    for (let markIndex = 0; markIndex < detail.marks.length; markIndex++) {
      const mark = detail.marks[markIndex];
      if (mark.type !== type) {
        continue;
      }
      for (let barIndex = 0; barIndex < detail.bars.length; barIndex++) {
        if (detail.bars[barIndex].date === mark.date) {
          indexes.push(barIndex);
          break;
        }
      }
    }
    return indexes;
  }

  build() {
    Column() {
      Row() {
        Text('关闭')
          .fontSize(16)
          .fontColor($r('app.color.ink'))
          .padding({ right: 12, top: 8, bottom: 8 })
          .onClick(() => {
            this.model.closeDetail();
          })
        Text('持仓详情')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
          .layoutWeight(1)
        Text('刷新')
          .fontSize(16)
          .fontColor($r('app.color.ink'))
          .padding({ left: 12, top: 8, bottom: 8 })
          .onClick(() => {
            this.model.loadDetail();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8 })
      .alignItems(VerticalAlign.Center)

      if (this.model.detailBusy && this.detail() === null) {
        Column() {
          LoadingProgress()
            .width(36)
            .height(36)
            .color($r('app.color.ink'))
          Text('正在读取资产')
            .fontSize(14)
            .fontColor($r('app.color.muted'))
            .margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.detail() === null) {
        Column() {
          Text('资产详情没有加载成功')
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
          Text(this.model.detailError.length > 0 ? this.model.detailError : '服务器没有返回这笔资产')
            .fontSize(14)
            .fontColor($r('app.color.muted'))
            .margin({ top: 8 })
            .textAlign(TextAlign.Center)
          Button('重试')
            .margin({ top: 16 })
            .backgroundColor($r('app.color.ink'))
            .fontColor($r('app.color.page_background'))
            .onClick(() => {
              this.model.loadDetail();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .padding({ left: 24, right: 24 })
      } else {
        Scroll() {
          Column() {
            this.body(this.detail() as AssetDetail)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding({ left: 16, right: 16, bottom: 28 })
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }

  @Builder
  body(detail: AssetDetail) {
    Column() {
      Text(detail.name)
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.ink'))
        .width('100%')
      Text(assetClassLabel(detail.cls) + (detail.symbol.length > 0 ? ' · ' + detail.symbol : ''))
        .fontSize(13)
        .fontColor($r('app.color.muted'))
        .margin({ top: 4, bottom: 12 })
        .width('100%')

      this.quoteBlock(detail)
      this.intradayBlock(detail)
      this.klineBlock(detail)
      this.positionBlock(detail)
      this.markBlock(detail)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  quoteBlock(detail: AssetDetail) {
    Column() {
      Text(detail.liveQuote !== null ? '实时报价' : '详情报价')
        .fontSize(13)
        .fontColor($r('app.color.muted'))
        .width('100%')
      if (this.shownQuote(detail) === null) {
        Text('服务器没有返回报价')
          .fontSize(16)
          .fontColor($r('app.color.ink'))
          .margin({ top: 8 })
          .width('100%')
      } else {
        Text(this.money(this.quotePrice(detail)))
          .fontSize(32)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
          .margin({ top: 4 })
          .width('100%')
        if (this.quoteChange(detail) !== null) {
          ToneText({
            amount: this.quoteChange(detail) as number,
            missing: false,
            text: formatRatio(this.quoteChange(detail) as number),
            textSize: 16
          })
            .margin({ top: 4 })
        }
        Text(this.quoteMeta(this.shownQuote(detail) as QuoteRow))
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
      }
      if (detail.liveError.length > 0) {
        Text(detail.liveError)
          .fontSize(12)
          .fontColor($r('app.color.rise'))
          .margin({ top: 8 })
          .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .margin({ bottom: 12 })
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  private quoteMeta(quote: QuoteRow): string {
    let text = '人民币口径';
    if (quote.tradingDate.length > 0) {
      text += ' · 交易日 ' + quote.tradingDate;
    }
    if (quote.asOf.length > 0) {
      text += ' · ' + formatBeijing(quote.asOf);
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

  @Builder
  intradayBlock(detail: AssetDetail) {
    Column() {
      Text('分时')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
        .width('100%')
      if (detail.intradayError.length > 0) {
        Text(detail.intradayError)
          .fontSize(13)
          .fontColor($r('app.color.rise'))
          .margin({ top: 8 })
          .width('100%')
      } else if (detail.intraday === null || detail.intraday.points.length === 0) {
        Text('接口没有返回分时曲线。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
      } else {
        Sparkline({
          values: this.intradayPrices(detail),
          rising: this.intradayRising(detail),
          revision: this.model.stamp,
          plotHeight: 140,
          showBaseline: this.seriesHasBaseline(detail),
          baseline: this.seriesBaseline(detail)
        })
          .width('100%')
          .margin({ top: 8 })
        Text(this.seriesCaption(detail))
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 6 })
          .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .margin({ bottom: 12 })
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  private seriesHasBaseline(detail: AssetDetail): boolean {
    const series = detail.intraday;
    return series !== null && series.prevClose !== null;
  }

  private seriesBaseline(detail: AssetDetail): number {
    const series = detail.intraday;
    if (series === null || series.prevClose === null) {
      return 0;
    }
    return series.prevClose;
  }

  private seriesCaption(detail: AssetDetail): string {
    const series = detail.intraday;
    if (series === null || series.source.length === 0) {
      return '行情源价格，灰线为昨收';
    }
    return series.source + ' · 行情源价格，灰线为昨收';
  }

  private intradayRising(detail: AssetDetail): boolean {
    if (detail.intraday === null || detail.intraday.points.length === 0) {
      return true;
    }
    const last = detail.intraday.points[detail.intraday.points.length - 1].price;
    if (detail.intraday.prevClose !== null) {
      return last >= detail.intraday.prevClose;
    }
    return last >= detail.intraday.points[0].price;
  }

  @Builder
  klineBlock(detail: AssetDetail) {
    Column() {
      Text('K 线')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
        .width('100%')
      Text('近 120 日，收盘不低于开盘为红。圆点是买卖日。')
        .fontSize(12)
        .fontColor($r('app.color.muted'))
        .margin({ top: 4 })
        .width('100%')
      if (detail.bars.length === 0) {
        Text('接口没有返回 K 线。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
      } else {
        CandleChart({
          opens: this.columnOf(detail, 'open'),
          highs: this.columnOf(detail, 'high'),
          lows: this.columnOf(detail, 'low'),
          closes: this.columnOf(detail, 'close'),
          buyAt: this.marksOf(detail, 'BUY'),
          sellAt: this.marksOf(detail, 'SELL'),
          revision: this.model.stamp,
          plotHeight: 180
        })
          .width('100%')
          .margin({ top: 8 })
        Text(detail.bars[0].date + ' → ' + detail.bars[detail.bars.length - 1].date +
          ' · 收盘 ' + formatPlainAmount(detail.bars[detail.bars.length - 1].close))
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 6 })
          .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .margin({ bottom: 12 })
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  heldRows(position: PositionRow) {
    Column() {
      this.numberRow('数量', formatQuantity(position.quantity))
      this.numberRow('可用', position.availableQty === null ? '—' : formatQuantity(position.availableQty))
      this.numberRow('成本', position.avgCost === null ? '—' : this.money(position.avgCost))
      this.numberRow('市值', this.money(position.marketValue))
      Row() {
        Text('当日盈亏')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .layoutWeight(1)
        ToneText({
          amount: position.dayPnl === null ? 0 : position.dayPnl,
          missing: position.dayPnl === null,
          text: position.dayPnl === null ? '—' : formatSignedAmount(position.dayPnl) +
            (position.dayPnlPct === null ? '' : '  ' + formatRatio(position.dayPnlPct)),
          textSize: 15
        })
      }
      .width('100%')
      .margin({ top: 8 })
      if (position.source.length > 0) {
        Text(position.source + (position.manual ? ' · 手动估值' : '') +
          (position.confidencePct !== null && position.confidencePct < 50 ? ' · 低置信估算' : ''))
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  positionBlock(detail: AssetDetail) {
    Column() {
      Text('持仓')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
        .width('100%')
      if (detail.position === null) {
        Text('服务器没有返回这笔持仓。这里不会补一笔。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
      } else {
        this.heldRows(detail.position as PositionRow)
      }
    }
    .width('100%')
    .padding(16)
    .margin({ bottom: 12 })
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  markBlock(detail: AssetDetail) {
    Column() {
      Text('买卖点')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
        .width('100%')
      if (detail.marks.length === 0) {
        Text('没有可展示的买入或卖出记录。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
      } else {
        ForEach(detail.marks, (mark: TradeMark, index: number) => {
          Row() {
            Text(mark.date)
              .fontSize(13)
              .fontColor($r('app.color.muted'))
              .width(96)
            Text(txTypeLabel(mark.type))
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(mark.type === 'SELL' ? $r('app.color.fall') : $r('app.color.rise'))
              .width(48)
            Text(this.markText(mark))
              .fontSize(13)
              .fontColor($r('app.color.ink'))
              .layoutWeight(1)
          }
          .width('100%')
          .margin({ top: 8 })
        }, (mark: TradeMark, index: number) => mark.date + mark.type + '#' + index.toString())
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  private markText(mark: TradeMark): string {
    let text = '';
    if (mark.price !== null) {
      text += formatPlainAmount(mark.price);
    }
    if (mark.quantity !== null) {
      text += (text.length > 0 ? ' · ' : '') + formatQuantity(mark.quantity);
    }
    if (text.length === 0) {
      return '—';
    }
    return text;
  }
}
