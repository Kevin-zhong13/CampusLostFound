import { Theme } from '../common/Theme';
import { HomePage } from './HomePage';
import { PublishPage } from './PublishPage';
import { MyPage } from './MyPage';

@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  private tabsController: TabsController = new TabsController();

  @Builder
  tabBar(title: string, index: number, icon: string) {
    Column({ space: 2 }) {
      Text(icon)
        .fontSize(18)
        .fontColor(this.currentIndex === index ? Theme.blue : Theme.gray)
      Text(title)
        .fontSize(10)
        .fontColor(this.currentIndex === index ? Theme.blue : Theme.gray)
        .fontWeight(this.currentIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .width('100%')
    .height(54)
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Tabs({ barPosition: BarPosition.End, controller: this.tabsController }) {
      TabContent() {
        HomePage()
      }
      .tabBar(this.tabBar('首页', 0, '⌂'))

      TabContent() {
        PublishPage()
      }
      .tabBar(this.tabBar('发布', 1, '＋'))

      TabContent() {
        MyPage()
      }
      .tabBar(this.tabBar('我的', 2, '☺'))
    }
    .width('100%')
    .height('100%')
    .barHeight(56)
    .barBackgroundColor(Theme.cardBg)
    .onChange((index: number) => {
      this.currentIndex = index;
    })
    .backgroundColor(Theme.pageBg)
  }
}
