import { Theme } from '../common/Theme';

@Component
export struct EmptyState {
  @Prop title: string = '暂无数据';
  @Prop subtitle: string = '换个筛选条件试试';

  build() {
    Column({ space: 8 }) {
      Text('🔎')
        .fontSize(40)
      Text(this.title)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.text)
      Text(this.subtitle)
        .fontSize(12)
        .fontColor(Theme.gray)
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ top: 60, bottom: 60 })
    .justifyContent(FlexAlign.Center)
  }
}
