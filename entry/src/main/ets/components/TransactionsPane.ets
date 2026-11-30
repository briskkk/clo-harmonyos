import { AppModel } from '../model/AppModel';
import { TxRow } from '../model/Rows';
import { formatBeijing, formatPlainAmount, formatQuantity } from '../common/Format';
import { assetClassLabel, navSourceLabel, txTypeLabel } from '../common/Labels';

@Component
export struct TransactionsPane {
  @ObjectLink model: AppModel;
  @State refreshing: boolean = false;

  aboutToAppear(): void {
    if (!this.model.txLoaded && !this.model.txBusy && this.model.txError.length === 0) {
      this.model.loadTransactions(true);
    }
  }

  private async reload(): Promise<void> {
    this.refreshing = true;
    try {
      await this.model.loadTransactions(true);
    } finally {
      this.refreshing = false;
    }
  }

  @Builder
  txCell(item: TxRow) {
    Column() {
      Row() {
        Column() {
          Text(item.assetName)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.txMeta(item))
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .margin({ top: 4 })
            .maxLines(3)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        .margin({ right: 12 })

        Column() {
          Text(txTypeLabel(item.type))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
          Text(formatPlainAmount(item.amount))
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.ink'))
            .margin({ top: 4 })
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')

      if (item.note.length > 0) {
        Text(item.note)
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 6 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .alignItems(HorizontalAlign.Start)
  }

  private txMeta(item: TxRow): string {
    let text = formatBeijing(item.occurredAt);
    if (item.assetSymbol.length > 0) {
      text += ' · ' + item.assetSymbol;
    }
    if (item.assetCls.length > 0) {
      text += ' · ' + assetClassLabel(item.assetCls);
    }
    if (item.quantity !== null) {
      text += ' · 数量 ' + formatQuantity(item.quantity);
    }
    if (item.price !== null) {
      text += ' · 价格 ' + formatPlainAmount(item.price);
    }
    if (item.fee > 0) {
      text += ' · 费用 ' + formatPlainAmount(item.fee);
    }
    if (item.navSource.length > 0) {
      text += ' · ' + navSourceLabel(item.navSource);
    }
    if (item.internal) {
      text += ' · 内部结算';
    }
    return text;
  }

  @Builder
  emptyState() {
    Column() {
      Text('还没有流水')
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.ink'))
      Text('账本里目前没有可展示的交易。这里不会填入示例数据。')
        .fontSize(14)
        .fontColor($r('app.color.muted'))
        .textAlign(TextAlign.Center)
        .lineHeight(20)
        .margin({ top: 8 })
    }
    .width('100%')
    .padding({ left: 24, right: 24, top: 48, bottom: 24 })
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Refresh({ refreshing: this.refreshing }) {
      List({ space: 0 }) {
        ListItem() {
          Text('金额沿用接口原值，不在这里换算币种。')
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .padding({ left: 20, right: 20, top: 12, bottom: 8 })
        }

        if (!this.model.txLoaded && this.model.txError.length === 0) {
          ListItem() {
            Column() {
              LoadingProgress()
                .width(36)
                .height(36)
                .color($r('app.color.ink'))
              Text('正在读取流水')
                .fontSize(14)
                .fontColor($r('app.color.muted'))
                .margin({ top: 12 })
            }
            .width('100%')
            .padding({ top: 36, bottom: 24 })
            .alignItems(HorizontalAlign.Center)
          }
        } else if (!this.model.txLoaded && this.model.txError.length > 0) {
          ListItem() {
            Column() {
              Text('流水没有加载成功')
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.ink'))
              Text(this.model.txError)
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
            .padding({ left: 24, right: 24, top: 36, bottom: 24 })
            .alignItems(HorizontalAlign.Center)
          }
        } else if (this.model.transactions.length === 0 && this.model.txDropped === 0) {
          ListItem() {
            this.emptyState()
          }
        } else {
          if (this.model.txDropped > 0) {
            ListItem() {
              Text('有 ' + this.model.txDropped.toString() + ' 条流水缺少必要字段，已隐藏。')
                .fontSize(12)
                .fontColor($r('app.color.muted'))
                .padding({ left: 20, right: 20, bottom: 8 })
            }
          }

          ForEach(this.model.transactions, (item: TxRow, index: number) => {
            ListItem() {
              this.txCell(item)
            }
            .border({ width: { bottom: 0.5 }, color: $r('app.color.line') })
          }, (item: TxRow, index: number) => item.id + '#' + index.toString())

          if (this.model.txError.length > 0) {
            ListItem() {
              Text(this.model.txError)
                .fontSize(13)
                .fontColor($r('app.color.rise'))
                .padding({ left: 20, right: 20, top: 12, bottom: 8 })
            }
          }

          if (this.model.txHasMore) {
            ListItem() {
              Button(this.model.txBusy ? '加载中…' : '加载更多')
                .width('100%')
                .backgroundColor($r('app.color.card'))
                .fontColor($r('app.color.ink'))
                .enabled(!this.model.txBusy)
                .onClick(() => {
                  this.model.loadTransactions(false);
                })
            }
            .padding({ left: 16, right: 16, top: 8, bottom: 20 })
          }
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
