import { AppModel } from '../model/AppModel';
import { AccountRow, LedgerAsset } from '../model/Rows';
import { beijingDateKey, formatQuantity } from '../common/Format';
import { accountTypeLabel, assetClassLabel, txTypeLabel } from '../common/Labels';
import { TxDraftInput } from '../common/TxDraft';

@Component
export struct RecordSheet {
  @ObjectLink model: AppModel;
  @State typeIndex: number = 0;
  @State accountIndex: number = 0;
  @State assetIndex: number = 0;
  @State quantityText: string = '';
  @State priceText: string = '';
  @State amountText: string = '';
  @State feeText: string = '0';
  @State dateText: string = '';
  @State timeText: string = '10:00';
  @State noteText: string = '';
  @State settleCash: boolean = true;
  @State pendingFund: boolean = false;
  @State navDateText: string = '';
  private typeCodes: string[] = ['BUY', 'SELL', 'DIVIDEND', 'INTEREST', 'FEE', 'DEPOSIT', 'WITHDRAW', 'TRANSFER_IN', 'TRANSFER_OUT', 'VALUATION'];
  private seeded: boolean = false;

  aboutToAppear(): void {
    if (this.seeded) {
      return;
    }
    this.seeded = true;
    const today = beijingDateKey(Date.now());
    this.dateText = today;
    this.navDateText = today;
  }

  private typeCode(): string {
    if (this.typeIndex < 0 || this.typeIndex >= this.typeCodes.length) {
      return 'BUY';
    }
    return this.typeCodes[this.typeIndex];
  }

  private account(): AccountRow | null {
    if (this.accountIndex < 0 || this.accountIndex >= this.model.accounts.length) {
      return null;
    }
    return this.model.accounts[this.accountIndex];
  }

  private asset(): LedgerAsset | null {
    if (this.assetIndex < 0 || this.assetIndex >= this.model.ledgerAssets.length) {
      return null;
    }
    return this.model.ledgerAssets[this.assetIndex];
  }

  private selectedIsFund(): boolean {
    const asset = this.asset();
    return asset !== null && asset.cls === 'FUND';
  }

  private typeOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let index = 0; index < this.typeCodes.length; index++) {
      const option: SelectOption = { value: txTypeLabel(this.typeCodes[index]) };
      options.push(option);
    }
    return options;
  }

  private accountOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let index = 0; index < this.model.accounts.length; index++) {
      const account = this.model.accounts[index];
      let label = account.name + ' · ' + account.currency;
      if (account.type.length > 0) {
        label = accountTypeLabel(account.type) + ' · ' + label;
      }
      const option: SelectOption = { value: label };
      options.push(option);
    }
    return options;
  }

  private assetOptions(): SelectOption[] {
    const options: SelectOption[] = [];
    for (let index = 0; index < this.model.ledgerAssets.length; index++) {
      const asset = this.model.ledgerAssets[index];
      let label = asset.name;
      if (asset.symbol.length > 0) {
        label += ' · ' + asset.symbol;
      }
      if (asset.cls.length > 0) {
        label += ' · ' + assetClassLabel(asset.cls);
      }
      const option: SelectOption = { value: label };
      options.push(option);
    }
    return options;
  }

  private needsQty(): boolean {
    const type = this.typeCode();
    return (type === 'BUY' || type === 'SELL' || type === 'TRANSFER_IN' || type === 'TRANSFER_OUT') && !this.pendingFund;
  }

  private needsPrice(): boolean {
    const type = this.typeCode();
    return (type === 'BUY' || type === 'SELL') && !this.pendingFund;
  }

  private holdingHint(): string {
    const asset = this.asset();
    if (asset === null) {
      return '';
    }
    for (let index = 0; index < this.model.positions.length; index++) {
      const row = this.model.positions[index];
      if (row.assetId !== asset.assetId) {
        continue;
      }
      let text = '账本合并持仓 ' + formatQuantity(row.quantity);
      if (row.availableQty !== null) {
        text += ' · 可用 ' + formatQuantity(row.availableQty);
      }
      return text;
    }
    return '';
  }

  private changed(): void {
    this.model.touchRecord();
  }

  private submit(): void {
    const account = this.account();
    const asset = this.asset();
    const input = new TxDraftInput();
    input.accountId = account === null ? '' : account.id;
    input.assetId = asset === null ? '' : asset.assetId;
    input.assetCls = asset === null ? '' : asset.cls;
    input.type = this.typeCode();
    input.quantityText = this.quantityText;
    input.priceText = this.priceText;
    input.amountText = this.amountText;
    input.feeText = this.feeText;
    input.dateText = this.dateText;
    input.timeText = this.timeText;
    input.note = this.noteText;
    input.settleCash = this.settleCash;
    input.pendingFund = this.pendingFund && this.typeCode() === 'BUY' && asset !== null && asset.cls === 'FUND';
    input.navDateText = this.navDateText;
    this.model.submitRecord(input);
  }

  private resetForm(): void {
    this.quantityText = '';
    this.priceText = '';
    this.amountText = '';
    this.feeText = '0';
    this.noteText = '';
    this.pendingFund = false;
    this.model.touchRecord();
  }

  build() {
    Column() {
      Row() {
        Text('关闭')
          .fontSize(16)
          .fontColor($r('app.color.ink'))
          .padding({ right: 12, top: 8, bottom: 8 })
          .onClick(() => {
            this.model.closeRecord();
          })
        Text('记一笔')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
          .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8 })

      Scroll() {
        Column() {
          Text('写入和网页同一套账本。失败时沿用这次的幂等键再提交；内容改了会换新键。不会编造持仓。')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .width('100%')

          Text('类型')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 16 })
            .width('100%')
          Select(this.typeOptions())
            .selected(this.typeIndex)
            .value(txTypeLabel(this.typeCode()))
            .font({ size: 16 })
            .fontColor($r('app.color.ink'))
            .onSelect((index: number) => {
              this.typeIndex = index;
              if (this.typeCode() !== 'BUY') {
                this.pendingFund = false;
              }
              this.changed();
            })

          Text('账户')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 16 })
            .width('100%')
          if (this.model.accounts.length === 0) {
            Text('总览里还没有账户，不能记账。')
              .fontSize(14)
              .fontColor($r('app.color.muted'))
              .margin({ top: 8 })
              .width('100%')
          } else {
            Select(this.accountOptions())
              .selected(this.accountIndex)
              .value(this.accountLabel())
              .font({ size: 16 })
              .fontColor($r('app.color.ink'))
              .onSelect((index: number) => {
                this.accountIndex = index;
                this.changed();
              })
          }

          Text('资产')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 16 })
            .width('100%')
          if (this.model.ledgerAssets.length === 0) {
            Text('持仓和流水里还没有可选资产。这里不会临时造一个资产。')
              .fontSize(14)
              .fontColor($r('app.color.muted'))
              .margin({ top: 8 })
              .width('100%')
          } else {
            Select(this.assetOptions())
              .selected(this.assetIndex)
              .value(this.assetLabel())
              .font({ size: 16 })
              .fontColor($r('app.color.ink'))
              .onSelect((index: number) => {
                this.assetIndex = index;
                const asset = this.asset();
                if (asset === null || asset.cls !== 'FUND') {
                  this.pendingFund = false;
                }
                this.changed();
              })
            Text('可选资产来自持仓和已加载流水，不包含从未入账的标的。')
              .fontSize(12)
              .fontColor($r('app.color.muted'))
              .margin({ top: 6 })
              .width('100%')
          }
          if (this.holdingHint().length > 0) {
            Text(this.holdingHint())
              .fontSize(12)
              .fontColor($r('app.color.muted'))
              .margin({ top: 6 })
              .width('100%')
          }

          if (this.selectedIsFund() && this.typeCode() === 'BUY') {
            Text(this.pendingFund ? '按金额申购，份额待确认' : '按份额买入')
              .fontSize(14)
              .fontColor($r('app.color.ink'))
              .margin({ top: 16 })
              .padding({ top: 8, bottom: 8 })
              .onClick(() => {
                this.pendingFund = !this.pendingFund;
                if (this.pendingFund) {
                  this.settleCash = true;
                }
                this.changed();
              })
          }

          if (this.needsQty()) {
            Text(this.typeCode() === 'SELL' ? '数量 / 份额' : '数量')
              .fontSize(13)
              .fontColor($r('app.color.muted'))
              .margin({ top: 16 })
              .width('100%')
            TextInput({ text: this.quantityText, placeholder: '0' })
              .type(InputType.NUMBER_DECIMAL)
              .fontSize(16)
              .fontColor($r('app.color.ink'))
              .backgroundColor(Color.Transparent)
              .height(44)
              .onChange((value: string) => {
                this.quantityText = value;
                this.changed();
              })
          }

          if (this.needsPrice()) {
            Text(this.selectedIsFund() ? '净值' : '单价')
              .fontSize(13)
              .fontColor($r('app.color.muted'))
              .margin({ top: 12 })
              .width('100%')
            TextInput({ text: this.priceText, placeholder: '0' })
              .type(InputType.NUMBER_DECIMAL)
              .fontSize(16)
              .fontColor($r('app.color.ink'))
              .backgroundColor(Color.Transparent)
              .height(44)
              .onChange((value: string) => {
                this.priceText = value;
                this.changed();
              })
          }

          Text(this.amountLabel())
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 12 })
            .width('100%')
          TextInput({ text: this.amountText, placeholder: '0' })
            .type(InputType.NUMBER_DECIMAL)
            .fontSize(16)
            .fontColor($r('app.color.ink'))
            .backgroundColor(Color.Transparent)
            .height(44)
            .onChange((value: string) => {
              this.amountText = value;
              this.changed();
            })
          if (this.typeCode() === 'BUY' || this.typeCode() === 'SELL') {
            Text('金额不含手续费。留空时按数量 × 单价，四舍五入到分。')
              .fontSize(12)
              .fontColor($r('app.color.muted'))
              .margin({ top: 4 })
              .width('100%')
          }

          Text('手续费')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 12 })
            .width('100%')
          TextInput({ text: this.feeText, placeholder: '0' })
            .type(InputType.NUMBER_DECIMAL)
            .fontSize(16)
            .fontColor($r('app.color.ink'))
            .backgroundColor(Color.Transparent)
            .height(44)
            .onChange((value: string) => {
              this.feeText = value;
              this.changed();
            })

          Text('成交日期')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 12 })
            .width('100%')
          TextInput({ text: this.dateText, placeholder: 'YYYY-MM-DD' })
            .fontSize(16)
            .fontColor($r('app.color.ink'))
            .backgroundColor(Color.Transparent)
            .height(44)
            .onChange((value: string) => {
              this.dateText = value;
              this.changed();
            })
          Text('成交时间（北京时间）')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 12 })
            .width('100%')
          TextInput({ text: this.timeText, placeholder: 'HH:mm' })
            .fontSize(16)
            .fontColor($r('app.color.ink'))
            .backgroundColor(Color.Transparent)
            .height(44)
            .onChange((value: string) => {
              this.timeText = value;
              this.changed();
            })
          Text('默认 10:00。基金临界点由服务器按这个时间判断，本机不推算净值日。')
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .margin({ top: 4 })
            .width('100%')

          if (this.pendingFund) {
            Text('成交净值日')
              .fontSize(13)
              .fontColor($r('app.color.muted'))
              .margin({ top: 12 })
              .width('100%')
            TextInput({ text: this.navDateText, placeholder: 'YYYY-MM-DD' })
              .fontSize(16)
              .fontColor($r('app.color.ink'))
              .backgroundColor(Color.Transparent)
              .height(44)
              .onChange((value: string) => {
                this.navDateText = value;
                this.changed();
              })
          }

          Text('备注')
            .fontSize(13)
            .fontColor($r('app.color.muted'))
            .margin({ top: 12 })
            .width('100%')
          TextInput({ text: this.noteText, placeholder: '可选' })
            .fontSize(16)
            .fontColor($r('app.color.ink'))
            .backgroundColor(Color.Transparent)
            .height(44)
            .onChange((value: string) => {
              this.noteText = value;
              this.changed();
            })

          Text(this.settleCash ? '现金联动结算：开' : '现金联动结算：关')
            .fontSize(14)
            .fontColor($r('app.color.ink'))
            .margin({ top: 16 })
            .padding({ top: 8, bottom: 8 })
            .onClick(() => {
              if (this.pendingFund) {
                return;
              }
              this.settleCash = !this.settleCash;
              this.changed();
            })
          Text('是否联动由服务器上该账户的资金账户决定。总览接口没有返回资金账户名称。')
            .fontSize(12)
            .fontColor($r('app.color.muted'))
            .width('100%')

          if (this.model.recordMessage.length > 0) {
            Text(this.model.recordMessage)
              .fontSize(14)
              .fontColor(this.model.recordOk ? $r('app.color.fall') : $r('app.color.rise'))
              .margin({ top: 16 })
              .width('100%')
          }

          if (this.model.recordOk) {
            Button('再记一笔')
              .width('100%')
              .height(48)
              .margin({ top: 16 })
              .backgroundColor($r('app.color.card'))
              .fontColor($r('app.color.ink'))
              .onClick(() => {
                this.resetForm();
              })
          }

          Button(this.model.recordBusy ? '写入中…' : '写入账本')
            .width('100%')
            .height(48)
            .margin({ top: 12, bottom: 28 })
            .backgroundColor($r('app.color.ink'))
            .fontColor($r('app.color.page_background'))
            .enabled(!this.model.recordBusy && !this.model.recordOk)
            .onClick(() => {
              this.submit();
            })
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 8 })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_background'))
  }

  private accountLabel(): string {
    const account = this.account();
    if (account === null) {
      return '选择账户';
    }
    return account.name;
  }

  private assetLabel(): string {
    const asset = this.asset();
    if (asset === null) {
      return '选择资产';
    }
    return asset.name;
  }

  private amountLabel(): string {
    if (this.pendingFund) {
      return '申购金额（不含手续费）';
    }
    if (this.typeCode() === 'VALUATION') {
      return '估值总额';
    }
    if (this.typeCode() === 'BUY' || this.typeCode() === 'SELL') {
      return '成交金额（可留空）';
    }
    return '金额';
  }
}
