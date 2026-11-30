@Component
export struct ToneText {
  @Prop amount: number = 0;
  @Prop missing: boolean = false;
  @Prop text: string = '—';
  @Prop textSize: number = 16;

  build() {
    Text(this.missing ? '—' : this.text)
      .fontSize(this.textSize)
      .fontWeight(FontWeight.Medium)
      .fontColor(this.missing ? $r('app.color.muted') : (this.amount < 0 ? $r('app.color.fall') : $r('app.color.rise')))
  }
}
