import { router, promptAction } from '@kit.ArkUI';
import { NotificationRecord } from '../model/Models';
import { notificationRepo } from '../data/NotificationRepository';
import { AppState } from '../services/AppState';
import { Theme } from '../common/Theme';
import { DateUtil } from '../utils/DateUtil';

@Entry
@Component
struct NotificationsPage {
  @State items: NotificationRecord[] = [];
  @State loading: boolean = true;

  aboutToAppear(): void {
    this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    try {
      this.items = await notificationRepo.listForUser(AppState.currentUserId);
    } catch (e) {
      console.error(`notifications load failed: ${JSON.stringify(e)}`);
    } finally {
      this.loading = false;
    }
  }

  async markAllRead(): Promise<void> {
    await notificationRepo.markAllRead(AppState.currentUserId);
    await this.load();
    AppState.refresh();
    promptAction.showToast({ message: '已全部标记为已读' });
  }

  build() {
    Column() {
      Row() {
        Text('← 返回')
          .fontSize(14)
          .fontColor(Theme.blue)
          .onClick(() => {
            router.back();
          })
        Blank()
        Text('通知')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.text)
        Blank()
        Text('全部已读')
          .fontSize(11)
          .fontColor(Theme.blue)
          .onClick(() => {
            this.markAllRead();
          })
      }
      .width('100%')
      .height(52)
      .padding({ left: 18, right: 18 })
      .backgroundColor(Theme.cardBg)

      if (this.loading) {
        Column() {
          LoadingProgress().width(40).height(40).color(Theme.blue)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.items.length === 0) {
        Column({ space: 8 }) {
          Text('🔔').fontSize(40)
          Text('暂无通知')
            .fontSize(14)
            .fontColor(Theme.gray)
          Text('匹配成功、对方确认、认领完成时会在这里提醒')
            .fontSize(11)
            .fontColor(Theme.gray)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        List({ space: 10 }) {
          ForEach(this.items, (item: NotificationRecord) => {
            ListItem() {
              Column({ space: 6 }) {
                Row() {
                  Text(item.isRead === 0 ? '●' : '○')
                    .fontSize(9)
                    .fontColor(item.isRead === 0 ? Theme.red : Theme.gray)
                  Text(item.title)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.text)
                    .margin({ left: 6 })
                  Blank()
                  Text(DateUtil.formatShort(item.createdAt))
                    .fontSize(9)
                    .fontColor(Theme.gray)
                }
                .width('100%')
                Text(item.body)
                  .fontSize(11)
                  .fontColor(Theme.gray)
                  .lineHeight(17)
                  .width('100%')
              }
              .width('100%')
              .padding(14)
              .backgroundColor(Theme.cardBg)
              .borderRadius(12)
            }
          }, (item: NotificationRecord) => item.id)
        }
        .layoutWeight(1)
        .padding({ left: 14, right: 14, top: 12 })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.pageBg)
  }
}
