import { AppModel } from '../model/AppModel';
import { PositionRow } from '../model/Rows';
import { formatCny, formatQuantity, formatSignedAmount } from '../common/Format';
import { assetClassLabel, marketGroupLabel, styleLabel } from '../common/Labels';
import { ToneText } from './ToneText';

@Component
export struct HoldingsPane {
  @ObjectLink model: AppModel;
  @State refreshing: boolean = false;

  private async reload(): Promise<void> {
    this.refreshing = true;
    try {
      await this.model.refreshHome();
    } finally {
      this.refreshing = false;
    }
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
    .onClick(() => {
      this.model.openDetail(item.assetId);
    })
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .alignItems(HorizontalAlign.Start)
  }

  private positionMeta(item: PositionRow): string {
    let text = assetClassLabel(item.cls);
    if (item.symbol.length > 0) {
      text += ' · ' + item.symbol;
    }
    if (item.marketGroup.length > 0) {
      text += ' · ' + marketGroupLabel(item.marketGroup);
    }
    if (item.style.length > 0) {
      text += ' · ' + styleLabel(item.style);
    }
    if (item.tags.length > 0) {
      let tags = '';
      for (let tagIndex = 0; tagIndex < item.tags.length; tagIndex++) {
        tags += (tagIndex > 0 ? ' ' : '') + item.tags[tagIndex];
      }
      text += ' · ' + tags;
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
        if (this.model.positions.length === 0 && !this.model.summaryLoaded && this.model.summaryError.length === 0 &&
          this.model.positionsError.length === 0) {
          ListItem() {
            Column() {
              LoadingProgress()
                .width(36)
                .height(36)
                .color($r('app.color.ink'))
              Text('正在读取持仓')
                .fontSize(14)
                .fontColor($r('app.color.muted'))
                .margin({ top: 12 })
            }
            .width('100%')
            .padding({ top: 48, bottom: 24 })
            .alignItems(HorizontalAlign.Center)
          }
        } else if (this.model.positions.length === 0 && !this.model.summaryLoaded &&
          (this.model.summaryError.length > 0 || this.model.positionsError.length > 0)) {
          ListItem() {
            Column() {
              Text('持仓没有加载成功')
                .fontSize(18)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.ink'))
              Text(this.model.positionsError.length > 0 ? this.model.positionsError : this.model.summaryError)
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
          if (this.model.positionsError.length > 0) {
            ListItem() {
              Text(this.model.positionsError)
                .fontSize(12)
                .fontColor($r('app.color.muted'))
                .padding({ left: 20, right: 20, top: 12, bottom: 4 })
            }
          }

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
