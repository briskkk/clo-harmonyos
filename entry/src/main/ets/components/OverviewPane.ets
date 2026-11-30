import { AppModel } from '../model/AppModel';
import { WealthPoint } from '../model/Market';
import { formatCny, formatPercentPoints, formatPlainAmount, formatSignedAmount } from '../common/Format';
import { ToneText } from './ToneText';
import { DualSparkline } from './Charts';

@Component
export struct OverviewPane {
  @ObjectLink model: AppModel;
  @State refreshing: boolean = false;

  private money(value: number): string {
    if (this.model.currency === 'CNY') {
      return formatCny(value);
    }
    return formatPlainAmount(value) + ' ' + this.model.currency;
  }

  private async reload(): Promise<void> {
    this.refreshing = true;
    try {
      await this.model.refreshHome();
    } finally {
      this.refreshing = false;
    }
  }

  @Builder
  metric(label: string, value: string) {
    Column() {
      Text(label)
        .fontSize(12)
        .fontColor($r('app.color.muted'))
      Text(value)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
        .margin({ top: 4 })
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  private netValues(): number[] {
    const values: number[] = [];
    for (let index = 0; index < this.model.trend.length; index++) {
      values.push(this.model.trend[index].netWorth);
    }
    return values;
  }

  private investableValues(): number[] {
    const values: number[] = [];
    for (let index = 0; index < this.model.trend.length; index++) {
      values.push(this.model.trend[index].investable);
    }
    return values;
  }

  private endpointText(point: WealthPoint): string {
    return point.date + '  净资产 ' + this.money(point.netWorth) + '  ·  可自由投资 ' + this.money(point.investable);
  }

  @Builder
  summaryCard() {
    Column() {
      Text('净资产')
        .fontSize(13)
        .fontColor($r('app.color.muted'))
        .width('100%')
      Text(this.model.netWorth === null ? '—' : this.money(this.model.netWorth))
        .fontSize(36)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.ink'))
        .margin({ top: 4 })
        .width('100%')

      Row() {
        Text('当日盈亏')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
        ToneText({
          amount: this.model.dayPnl === null ? 0 : this.model.dayPnl,
          missing: this.model.dayPnl === null,
          text: this.model.dayPnl === null ? '—' : formatSignedAmount(this.model.dayPnl),
          textSize: 16
        })
          .margin({ left: 8 })
        if (this.model.dayPct !== null) {
          ToneText({
            amount: this.model.dayPct,
            missing: false,
            text: formatPercentPoints(this.model.dayPct),
            textSize: 16
          })
            .margin({ left: 8 })
        }
      }
      .width('100%')
      .margin({ top: 12 })
      .alignItems(VerticalAlign.Center)

      Row() {
        this.metric('可自由投资', this.model.investable === null ? '—' : this.money(this.model.investable))
        this.metric('总资产', this.model.totalAssets === null ? '—' : this.money(this.model.totalAssets))
      }
      .width('100%')
      .margin({ top: 18 })

      Row() {
        this.metric('负债', this.model.liabilities === null ? '—' : this.money(this.model.liabilities))
        this.metric('现金流动性', this.model.cashLiquidity === null ? '—' : this.money(this.model.cashLiquidity))
      }
      .width('100%')
      .margin({ top: 12 })

      if (this.model.delta30 !== null) {
        Row() {
          Text('近 30 日净资产')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
          ToneText({
            amount: this.model.delta30,
            missing: false,
            text: formatSignedAmount(this.model.delta30),
            textSize: 15
          })
            .margin({ left: 8 })
          if (this.model.delta30Pct !== null) {
            ToneText({
              amount: this.model.delta30Pct,
              missing: false,
              text: formatPercentPoints(this.model.delta30Pct),
              textSize: 15
            })
              .margin({ left: 8 })
          }
        }
        .width('100%')
        .margin({ top: 14 })
        .alignItems(VerticalAlign.Center)
      }

      if (this.model.inTransitTotal !== null && Math.abs(this.model.inTransitTotal) >= 0.005) {
        Text('在途 ' + this.money(this.model.inTransitTotal) +
          '（申购 ' + (this.model.inTransitPurchase === null ? '—' : this.money(this.model.inTransitPurchase)) +
          ' · 赎回 ' + (this.model.inTransitRedemption === null ? '—' : this.money(this.model.inTransitRedemption)) + '）')
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 14 })
          .width('100%')
      }

      if (this.model.updatedAt.length > 0 || this.model.ledgerNote.length > 0) {
        Text((this.model.updatedAt.length > 0 ? '更新于 ' + this.model.updatedAt : '') +
          (this.model.updatedAt.length > 0 && this.model.ledgerNote.length > 0 ? ' · ' : '') +
          this.model.ledgerNote)
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
      }
    }
    .width('100%')
    .padding(18)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  trajectory() {
    Column() {
      Row() {
        Text('财富轨迹')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.ink'))
          .layoutWeight(1)
        Text(this.model.trendLabel)
          .fontSize(12)
          .fontColor($r('app.color.muted'))
      }
      .width('100%')

      Text('净资产用涨跌色，可自由投资用灰色。数字来自服务器快照，本机不重算。')
        .fontSize(12)
        .fontColor($r('app.color.muted'))
        .margin({ top: 6 })
        .width('100%')

      if (this.model.trendError.length > 0 && this.model.trend.length === 0) {
        Text(this.model.trendError)
          .fontSize(13)
          .fontColor($r('app.color.rise'))
          .margin({ top: 12 })
          .width('100%')
      } else if (!this.model.trendLoaded) {
        Text('正在读取财富轨迹')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .margin({ top: 12 })
      } else if (this.model.trend.length === 0) {
        Text('还没有净资产快照。这里不会画一条示例曲线。')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .margin({ top: 12 })
          .width('100%')
      } else {
        DualSparkline({
          primary: this.netValues(),
          secondary: this.investableValues(),
          revision: this.model.stamp,
          plotHeight: 140
        })
          .width('100%')
          .margin({ top: 8 })
        Text(this.endpointText(this.model.trend[0]))
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')
        if (this.model.trend.length > 1) {
          Text(this.endpointText(this.model.trend[this.model.trend.length - 1]))
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .margin({ top: 4 })
            .width('100%')
        }
      }
    }
    .width('100%')
    .padding(18)
    .backgroundColor($r('app.color.card'))
    .borderRadius(18)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Refresh({ refreshing: this.refreshing }) {
      List({ space: 0 }) {
        if (!this.model.summaryLoaded && this.model.summaryError.length === 0) {
          ListItem() {
            Column() {
              LoadingProgress()
                .width(36)
                .height(36)
                .color($r('app.color.ink'))
              Text('正在读取总览')
                .fontSize(14)
                .fontColor($r('app.color.muted'))
                .margin({ top: 12 })
            }
            .width('100%')
            .padding({ top: 48, bottom: 24 })
            .alignItems(HorizontalAlign.Center)
          }
        } else if (!this.model.summaryLoaded && this.model.summaryError.length > 0) {
          ListItem() {
            Column() {
              Text('总览没有加载成功')
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.ink'))
              Text(this.model.summaryError)
                .fontSize(14)
                .fontColor($r('app.color.muted'))
                .textAlign(TextAlign.Center)
                .margin({ top: 8 })
              Button('重试')
                .margin({ top: 16 })
                .backgroundColor($r('app.color.ink'))
                .fontColor($r('app.color.page_background'))
                .onClick(() => {
                  this.reload();
                })
            }
            .width('100%')
            .padding({ left: 24, right: 24, top: 48, bottom: 24 })
            .alignItems(HorizontalAlign.Center)
          }
        } else {
          ListItem() {
            this.summaryCard()
          }
          .padding({ left: 16, right: 16, top: 8, bottom: 8 })

          ListItem() {
            this.trajectory()
          }
          .padding({ left: 16, right: 16, top: 4, bottom: 24 })
        }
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
}
