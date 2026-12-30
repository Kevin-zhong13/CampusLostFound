import { Theme } from '../common/Theme';

@Component
export struct ScoreBar {
  @Prop label: string;
  @Prop score: number;
  @Prop used: boolean = true;

  build() {
    Column({ space: 4 }) {
      Row() {
        Text(this.label)
          .fontSize(11)
          .fontColor(Theme.gray)
        Blank()
        Text(this.used ? Math.round(this.score * 100).toString() + '%' : '未参与')
          .fontSize(11)
          .fontColor(this.used ? Theme.primary : Theme.gray)
      }
      .width('100%')
      Progress({ value: this.used ? this.score * 100 : 0, total: 100, type: ProgressType.Linear })
        .height(5)
        .color(this.used ? Theme.blue : Theme.lightGray)
        .backgroundColor(Theme.lightGray)
        .borderRadius(3)
    }
    .width('100%')
  }
}
