import { router, promptAction } from '@kit.ArkUI';
import { MatchRecord, Post } from '../model/Models';
import { postRepo } from '../data/PostRepository';
import { matchRepo } from '../data/MatchRepository';
import { notificationRepo } from '../data/NotificationRepository';
import { AppState } from '../services/AppState';
import { Theme } from '../common/Theme';
import { FormatUtil } from '../utils/FormatUtil';
import { DateUtil } from '../utils/DateUtil';

@Component
export struct MyPage {
  @State userName: string = AppState.currentUserName;
  @State isLost: boolean = AppState.isLostUser();
  @State posts: Post[] = [];
  @State matches: MatchRecord[] = [];
  @State unread: number = 0;
  @StorageLink('refreshTick') @Watch('onRefresh') refreshTick: number = 0;

  aboutToAppear(): void {
    this.load();
  }

  onRefresh(): void {
    this.load();
  }

  async load(): Promise<void> {
    // BUG-002 修复：角色说明与按钮高亮改用可观察的 @State（isLost），随账号切换刷新
    this.userName = AppState.currentUserName;
    this.isLost = AppState.isLostUser();
    try {
      this.posts = await postRepo.listByUser(AppState.currentUserId);
      this.matches = await matchRepo.listForUser(AppState.currentUserId);
      this.unread = await notificationRepo.unreadCount(AppState.currentUserId);
    } catch (e) {
      console.error(`my page load failed: ${JSON.stringify(e)}`);
    }
  }

  switchUser(lost: boolean): void {
    if (lost) {
      AppState.switchToLost();
    } else {
      AppState.switchToFound();
    }
    this.userName = AppState.currentUserName;
    this.load();
    promptAction.showToast({ message: `已切换为 ${this.userName}` });
  }

  build() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('我的')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.primary)
          Text('管理发布、匹配和通知')
            .fontSize(12)
            .fontColor(Theme.gray)
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Stack({ alignContent: Alignment.TopEnd }) {
          Text('🔔')
            .fontSize(24)
          if (this.unread > 0) {
            Text(this.unread > 9 ? '9+' : this.unread.toString())
              .fontSize(9)
              .fontColor('#FFFFFF')
              .backgroundColor(Theme.red)
              .padding({ left: 4, right: 4, top: 1, bottom: 1 })
              .borderRadius(8)
          }
        }
        .onClick(() => {
          router.pushUrl({ url: 'pages/NotificationsPage' });
        })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 18, bottom: 10 })

      Column({ space: 12 }) {
        Row({ space: 12 }) {
          Stack() {
            Text(this.userName.substring(0, 1))
              .fontSize(24)
              .fontColor('#FFFFFF')
          }
          .width(54)
          .height(54)
          .borderRadius(27)
          .backgroundColor(Theme.blue)

          Column({ space: 3 }) {
            Text(this.userName)
              .fontSize(17)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.text)
            Text(this.isLost ? '失主账号 · 可发布失物' : '拾取者账号 · 可发布招领')
              .fontSize(11)
              .fontColor(Theme.gray)
          }
          .alignItems(HorizontalAlign.Start)
          Blank()
        }
        .width('100%')

        Row({ space: 8 }) {
          Text('切换为失主')
            .fontSize(11)
            .fontColor(this.isLost ? '#FFFFFF' : Theme.blue)
            .backgroundColor(this.isLost ? Theme.primary : Theme.blueSoft)
            .padding({ left: 12, right: 12, top: 7, bottom: 7 })
            .borderRadius(10)
            .onClick(() => {
              this.switchUser(true);
            })
          Text('切换为拾取者')
            .fontSize(11)
            .fontColor(!this.isLost ? '#FFFFFF' : Theme.green)
            .backgroundColor(!this.isLost ? Theme.green : Theme.greenSoft)
            .padding({ left: 12, right: 12, top: 7, bottom: 7 })
            .borderRadius(10)
            .onClick(() => {
              this.switchUser(false);
            })
          Blank()
          Text('切换账号用于演示双方确认')
            .fontSize(9)
            .fontColor(Theme.gray)
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .backgroundColor(Theme.cardBg)
      .borderRadius(16)
      .margin({ left: 18, right: 18 })

      Row({ space: 10 }) {
        Column({ space: 2 }) {
          Text(this.posts.length.toString())
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.blue)
          Text('我的发布')
            .fontSize(10)
            .fontColor(Theme.gray)
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor(Theme.cardBg)
        .borderRadius(12)
        .onClick(() => {
          promptAction.showToast({ message: '下方列表即我的发布' });
        })
        Column({ space: 2 }) {
          Text(this.matches.length.toString())
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.orange)
          Text('我的匹配')
            .fontSize(10)
            .fontColor(Theme.gray)
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor(Theme.cardBg)
        .borderRadius(12)
        Column({ space: 2 }) {
          Text(this.unread.toString())
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.red)
          Text('未读通知')
            .fontSize(10)
            .fontColor(Theme.gray)
        }
        .layoutWeight(1)
        .padding(12)
        .backgroundColor(Theme.cardBg)
        .borderRadius(12)
        .onClick(() => {
          router.pushUrl({ url: 'pages/NotificationsPage' });
        })
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 12 })

      Scroll() {
        Column({ space: 10 }) {
          Row() {
            Text('我的发布')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.text)
            Blank()
            Text('最多显示 5 条')
              .fontSize(10)
              .fontColor(Theme.gray)
          }
          .width('100%')
          .margin({ top: 6 })

          if (this.posts.length === 0) {
            Text('还没有发布，去“发布”页试试')
              .fontSize(12)
              .fontColor(Theme.gray)
              .width('100%')
              .padding(16)
              .backgroundColor(Theme.cardBg)
              .borderRadius(10)
          } else {
            ForEach(this.posts.slice(0, 5), (post: Post) => {
              Row() {
                Column({ space: 3 }) {
                  Text(post.title)
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.text)
                    .maxLines(1)
                  Text(FormatUtil.typeText(post.type) + ' · ' + post.category + ' · ' + DateUtil.formatShort(post.eventTime))
                    .fontSize(10)
                    .fontColor(Theme.gray)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text(FormatUtil.statusText(post.status))
                  .fontSize(10)
                  .fontColor(FormatUtil.statusColor(post.status))
              }
              .width('100%')
              .padding(12)
              .backgroundColor(Theme.cardBg)
              .borderRadius(10)
              .onClick(() => {
                router.pushUrl({ url: 'pages/DetailPage', params: { postId: post.id } });
              })
            }, (post: Post) => post.id)
          }

          Row() {
            Text('我的匹配')
              .fontSize(14)
              .fontWeight(FontWeight.Medium)
              .fontColor(Theme.text)
            Blank()
            Text('点击查看认领')
              .fontSize(10)
              .fontColor(Theme.gray)
          }
          .width('100%')
          .margin({ top: 10 })

          if (this.matches.length === 0) {
            Text('还没有匹配，发布后系统会自动寻找')
              .fontSize(12)
              .fontColor(Theme.gray)
              .width('100%')
              .padding(16)
              .backgroundColor(Theme.cardBg)
              .borderRadius(10)
          } else {
            ForEach(this.matches.slice(0, 5), (match: MatchRecord) => {
              Row({ space: 10 }) {
                Text(Math.round(match.totalScore * 100).toString() + '%')
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.orange)
                Column({ space: 3 }) {
                  Text('匹配记录 ' + FormatUtil.shortId(match.id))
                    .fontSize(12)
                    .fontColor(Theme.text)
                  Text('点击查看双方确认与认领状态')
                    .fontSize(10)
                    .fontColor(Theme.gray)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                Text('查看 →')
                  .fontSize(11)
                  .fontColor(Theme.blue)
              }
              .width('100%')
              .padding(12)
              .backgroundColor(Theme.cardBg)
              .borderRadius(10)
              .onClick(() => {
                router.pushUrl({ url: 'pages/ClaimPage', params: { matchId: match.id } });
              })
            }, (match: MatchRecord) => match.id)
          }
        }
        .width('100%')
        .padding({ left: 18, right: 18, bottom: 20 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.pageBg)
  }
}
