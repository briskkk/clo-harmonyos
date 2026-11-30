import { AppModel } from '../model/AppModel';
import { PositionRow } from '../model/Rows';
import { formatCny, formatPercentPoints, formatPlainAmount, formatQuantity, formatSignedAmount } from '../common/Format';
import { assetClassLabel } from '../common/Labels';
import { ToneText } from './ToneText';

@Component
export struct HoldingsPane {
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
      await this.model.loadSummary();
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
        this.metric('可投资', this.model.investable === null ? '—' : this.money(this.model.investable))
        this.metric('总资产', this.model.totalAssets === null ? '—' : this.money(this.model.totalAssets))
      }
      .width('100%')
      .margin({ top: 18 })

      Row() {
        this.metric('负债', this.model.liabilities === null ? '—' : this.money(this.model.liabilities))
        this.metric('现金', this.model.cashLiquidity === null ? '—' : this.money(this.model.cashLiquidity))
      }
      .width('100%')
      .margin({ top: 12 })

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
  positionCell(item: PositionRow) {
    Column() {
      Row() {
        Column() {
          Text(item.name)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.positionMeta(item))
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .margin({ top: 4 })
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ right: 12 })

        Column() {
          Text(formatCny(item.marketValue))
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
          ToneText({
            amount: item.dayPnl === null ? 0 : item.dayPnl,
            missing: item.dayPnl === null,
            text: this.pnlText(item),
            textSize: 13
          })
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      if (item.confidencePct !== null && item.confidencePct < 50) {
        Text('低置信估算')
          .fontSize(12)
          .fontColor($r('app.color.rise'))
          .margin({ top: 6 })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .alignItems(HorizontalAlign.Start)
  }

  private positionMeta(item: PositionRow): string {
    let text = assetClassLabel(item.cls);
    if (item.symbol.length > 0) {
      text += ' · ' + item.symbol;
    }
    text += ' · 数量 ' + formatQuantity(item.quantity);
    if (item.availableQty !== null && item.availableQty !== item.quantity) {
      text += ' · 可用 ' + formatQuantity(item.availableQty);
    }
    if (item.avgCost !== null) {
      text += ' · 成本 ' + formatCny(item.avgCost);
    }
    if (item.manual) {
      text += ' · 手动估值';
    }
    if (item.source.length > 0) {
      text += ' · ' + item.source;
    }
    return text;
  }

  private pnlText(item: PositionRow): string {
    if (item.dayPnl === null) {
      return '—';
    }
    let text = formatSignedAmount(item.dayPnl);
    if (item.dayPnlPct !== null) {
      text += '  ' + formatPercentPoints(item.dayPnlPct * 100);
    }
    return text;
  }

  @Builder
  emptyState() {
    Column() {
      Text('还没有持仓')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
      Text('账本里目前没有可展示的持仓。这里不会填入示例数据。')
        .fontSize(14)
        .fontColor($r('app.color.muted'))
        .textAlign(TextAlign.Center)
        .lineHeight(20)
        .margin({ top: 8 })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 36, bottom: 24 })
    .alignItems(HorizontalAlign.Center)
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

          if (this.model.droppedPositions > 0) {
            ListItem() {
              Text('有 ' + this.model.droppedPositions.toString() + ' 条持仓缺少名称或市值，已隐藏。')
                .fontSize(12)
                .fontColor($r('app.color.muted'))
                .padding({ left: 20, right: 20, bottom: 8 })
            }
          }

          if (this.model.positions.length === 0 && this.model.droppedPositions === 0) {
            ListItem() {
              this.emptyState()
            }
          }

          ForEach(this.model.positions, (item: PositionRow, index: number) => {
            ListItem() {
              this.positionCell(item)
            }
            .border({ width: { bottom: 0.5 }, color: $r('app.color.line') })
          }, (item: PositionRow, index: number) => item.assetId + '#' + index.toString())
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
