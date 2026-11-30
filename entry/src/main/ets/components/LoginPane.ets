import { AppModel } from '../model/AppModel';
import { DEFAULT_API_BASE_URL } from '../common/AppConfig';

@Component
export struct LoginPane {
  @ObjectLink model: AppModel;
  @State email: string = '';
  @State password: string = '';
  @State baseUrl: string = DEFAULT_API_BASE_URL;
  private seeded: boolean = false;

  aboutToAppear(): void {
    if (this.seeded) {
      return;
    }
    this.seeded = true;
    this.email = this.model.email;
    this.baseUrl = this.model.baseUrl;
  }

  build() {
    Scroll() {
      Column() {
        Text('COMPOUND LIFE')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.muted'))
          .letterSpacing(2)
          .width('100%')

        Text('复利生活')
          .fontSize(34)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.ink'))
          .margin({ top: 8 })
          .width('100%')

        Text('使用家庭账号登录。总览、持仓和流水只读取账本，不在本机编造。')
          .fontSize(15)
          .fontColor($r('app.color.muted'))
          .lineHeight(22)
          .margin({ top: 12, bottom: 28 })
          .width('100%')

        Text('邮箱')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.email, placeholder: 'name@example.com' })
          .type(InputType.Email)
          .placeholderColor($r('app.color.muted'))
          .fontColor($r('app.color.ink'))
          .fontSize(16)
          .backgroundColor(Color.Transparent)
          .height(48)
          .margin({ bottom: 16 })
          .onChange((value: string) => {
            this.email = value;
          })

        Text('密码')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.password, placeholder: '请输入密码' })
          .type(InputType.Password)
          .showPasswordIcon(true)
          .placeholderColor($r('app.color.muted'))
          .fontColor($r('app.color.ink'))
          .fontSize(16)
          .backgroundColor(Color.Transparent)
          .height(48)
          .margin({ bottom: 16 })
          .onChange((value: string) => {
            this.password = value;
          })

        Text('服务器')
          .fontSize(13)
          .fontColor($r('app.color.muted'))
          .width('100%')
        TextInput({ text: this.baseUrl, placeholder: DEFAULT_API_BASE_URL })
          .type(InputType.URL)
          .placeholderColor($r('app.color.muted'))
          .fontColor($r('app.color.ink'))
          .fontSize(15)
          .backgroundColor(Color.Transparent)
          .height(48)
          .onChange((value: string) => {
            this.baseUrl = value;
          })
          .onBlur(() => {
            this.model.baseUrl = this.baseUrl;
            this.model.commitBaseUrl(this.baseUrl);
          })

        Text('默认 ' + DEFAULT_API_BASE_URL + '。地址保存在本机，不会写入仓库。')
          .fontSize(12)
          .fontColor($r('app.color.muted'))
          .margin({ top: 8 })
          .width('100%')

        if (this.model.formError.length > 0) {
          Text(this.model.formError)
            .fontSize(14)
            .fontColor($r('app.color.rise'))
            .margin({ top: 16 })
            .width('100%')
        }

        Button(this.model.busy ? '登录中…' : '登录')
          .width('100%')
          .height(48)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.page_background'))
          .backgroundColor($r('app.color.ink'))
          .margin({ top: 28 })
          .enabled(!this.model.busy)
          .onClick(() => {
            this.model.baseUrl = this.baseUrl;
            this.model.login(this.email, this.password);
          })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 36, bottom: 32 })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Off)
    .backgroundColor($r('app.color.page_background'))
  }
}
