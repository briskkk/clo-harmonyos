import { common } from '@kit.AbilityKit';
import { AppModel } from '../model/AppModel';
import { LoginPane } from '../components/LoginPane';
import { OverviewPane } from '../components/OverviewPane';
import { HoldingsPane } from '../components/HoldingsPane';
import { WatchPane } from '../components/WatchPane';
import { TransactionsPane } from '../components/TransactionsPane';
import { PositionDetail } from '../components/PositionDetail';
import { RecordSheet } from '../components/RecordSheet';

@Component
struct RootBody {
  @ObjectLink model: AppModel;
  @State currentTab: number = 0;

  @Builder
  tabLabel(label: string, index: number) {
    Column() {
      Text(label)
        .fontSize(15)
        .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.currentTab === index ? $r('app.color.ink') : $r('app.color.muted'))
      Divider()
        .strokeWidth(2)
        .color(this.currentTab === index ? $r('app.color.ink') : $r('app.color.page_background'))
        .width(28)
        .margin({ top: 6 })
    }
    .width('100%')
    .height(52)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      if (this.model.phase === 'main') {
        Row() {
          Column() {
            Text('复利生活')
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.ink'))
            Text('涨红跌绿 · 账本为准')
              .fontSize(12)
              .fontColor($r('app.color.muted'))
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Text('记一笔')
            .fontSize(14)
            .fontColor($r('app.color.page_background'))
            .backgroundColor($r('app.color.ink'))
            .borderRadius(16)
            .padding({ left: 12, right: 12, top: 8, bottom: 8 })
            .margin({ right: 8 })
            .onClick(() => {
              this.model.openRecord();
            })

          Text('退出登录')
            .fontSize(14)
            .fontColor($r('app.color.ink'))
            .padding({ left: 8, top: 8, bottom: 8 })
            .onClick(() => {
              this.model.logout();
            })
        }
        .width('100%')
        .padding({ left: 20, right: 16, top: 12, bottom: 8 })
        .alignItems(VerticalAlign.Center)

        Tabs() {
          TabContent() {
            OverviewPane({ model: this.model })
          }
          .tabBar(this.tabLabel('总览', 0))
          .width('100%')
          .height('100%')

          TabContent() {
            HoldingsPane({ model: this.model })
          }
          .tabBar(this.tabLabel('持仓', 1))
          .width('100%')
          .height('100%')

          TabContent() {
            WatchPane({ model: this.model })
          }
          .tabBar(this.tabLabel('看盘', 2))
          .width('100%')
          .height('100%')

          TabContent() {
            TransactionsPane({ model: this.model })
          }
          .tabBar(this.tabLabel('流水', 3))
          .width('100%')
          .height('100%')
        }
        .barPosition(BarPosition.End)
        .barMode(BarMode.Fixed)
        .barHeight(56)
        .barBackgroundColor($r('app.color.page_background'))
        .vertical(false)
        .scrollable(false)
        .onChange((index: number) => {
          this.currentTab = index;
        })
        .width('100%')
        .layoutWeight(1)
        .backgroundColor($r('app.color.page_background'))
      } else if (this.model.phase === 'login') {
        LoginPane({ model: this.model })
          .width('100%')
          .layoutWeight(1)
      } else {
        Column() {
          LoadingProgress()
            .width(36)
            .height(36)
            .color($r('app.color.ink'))
          Text('正在恢复会话')
            .fontSize(14)
            .fontColor($r('app.color.muted'))
            .margin({ top: 12 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }
}

@Entry
@Component
struct Index {
  @State model: AppModel = new AppModel();
  private started: boolean = false;

  aboutToAppear(): void {
    if (this.started) {
      return;
    }
    this.started = true;
    const context = getContext(this) as common.Context;
    this.model.bootstrap(context);
  }

  build() {
    Stack() {
      RootBody({ model: this.model })
      if (this.model.detailOpen) {
        PositionDetail({ model: this.model })
      }
      if (this.model.recordOpen) {
        RecordSheet({ model: this.model })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }
}
