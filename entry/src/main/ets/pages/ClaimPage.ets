import { router, promptAction } from '@kit.ArkUI';
import { ClaimRecord, ClaimView, MatchRecord, MatchStatus, Post, PostStatus, PostType, RouteParams } from '../model/Models';
import { MatchService } from '../services/MatchService';
import { AppState } from '../services/AppState';
import { Theme } from '../common/Theme';
import { FormatUtil } from '../utils/FormatUtil';

function emptyClaimView(): ClaimView {
  const emptyPost: Post = {
    id: '', userId: '', type: PostType.LOST, title: '', description: '', category: '',
    eventTime: 0, locationName: '', latitude: 0, longitude: 0, imagePath: '', phash: '',
    status: PostStatus.CLOSED, createdAt: 0, updatedAt: 0
  };
  const emptyMatch: MatchRecord = {
    id: '', lostPostId: '', foundPostId: '', totalScore: 0, factorJson: '',
    status: MatchStatus.CLOSED, createdAt: 0
  };
  const emptyClaim: ClaimRecord = {
    id: '', matchId: '', initiatorId: '', lostConfirmed: 0, foundConfirmed: 0,
    pickupCode: '', closeReason: '', createdAt: 0, updatedAt: 0
  };
  return {
    claim: emptyClaim, match: emptyMatch, lostPost: emptyPost, foundPost: emptyPost,
    status: PostStatus.CLOSED, isLostOwner: false, canConfirm: false, canReturn: false, canClose: false
  };
}

@Entry
@Component
struct ClaimPage {
  @State view: ClaimView = emptyClaimView();
  @State hasClaim: boolean = false;
  @State loading: boolean = true;
  @State busy: boolean = false;

  aboutToAppear(): void {
    this.load();
  }

  onPageShow(): void {
    this.load();
  }

  async load(): Promise<void> {
    const params: RouteParams = router.getParams() as RouteParams;
    const matchId: string = params.matchId ?? '';
    if (matchId.length === 0) {
      this.loading = false;
      return;
    }
    try {
      let view: ClaimView | null = await MatchService.getClaimView(matchId, AppState.currentUserId);
      if (view === null) {
        await MatchService.startClaim(matchId, AppState.currentUserId);
        view = await MatchService.getClaimView(matchId, AppState.currentUserId);
      }
      if (view !== null) {
        this.view = view;
        this.hasClaim = true;
      } else {
        this.hasClaim = false;
      }
    } catch (e) {
      console.error(`claim load failed: ${JSON.stringify(e)}`);
    } finally {
      this.loading = false;
    }
  }

  async confirm(): Promise<void> {
    if (!this.hasClaim || this.busy) {
      return;
    }
    this.busy = true;
    try {
      await MatchService.confirmClaim(this.view.claim.id, AppState.currentUserId);
      await this.load();
      AppState.refresh();
      promptAction.showToast({ message: '已确认' });
    } finally {
      this.busy = false;
    }
  }

  async markReturned(): Promise<void> {
    if (!this.hasClaim || this.busy) {
      return;
    }
    this.busy = true;
    try {
      await MatchService.markReturned(this.view.claim.id, AppState.currentUserId);
      await this.load();
      AppState.refresh();
      promptAction.showToast({ message: '已标记归还' });
    } finally {
      this.busy = false;
    }
  }

  async close(): Promise<void> {
    if (!this.hasClaim || this.busy) {
      return;
    }
    this.busy = true;
    try {
      const reason: string = this.view.status === PostStatus.RETURNED ? 'RETURNED' : 'CANCELLED';
      await MatchService.closeClaim(this.view.claim.id, reason);
      await this.load();
      AppState.refresh();
      promptAction.showToast({ message: '认领已关闭' });
    } finally {
      this.busy = false;
    }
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
        Text('认领详情')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.text)
        Blank()
        Text(' ')
          .fontSize(14)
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
      } else if (!this.hasClaim) {
        Column() {
          Text('认领记录不存在')
            .fontSize(14)
            .fontColor(Theme.gray)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 12 }) {
            Column({ space: 8 }) {
              Row() {
                Text(FormatUtil.statusText(this.view.status))
                  .fontSize(12)
                  .fontColor('#FFFFFF')
                  .backgroundColor(FormatUtil.statusColor(this.view.status))
                  .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                  .borderRadius(10)
                Blank()
                Text(this.view.isLostOwner ? '你是失主' : '你是拾取者')
                  .fontSize(10)
                  .fontColor(Theme.gray)
              }
              .width('100%')
              Text(this.view.lostPost.title)
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.text)
                .width('100%')
              Text('失物：' + this.view.lostPost.locationName + ' · 招领：' + this.view.foundPost.locationName)
                .fontSize(11)
                .fontColor(Theme.gray)
                .width('100%')
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.cardBg)
            .borderRadius(14)

            Column({ space: 10 }) {
              Text('认领进度')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.text)
                .width('100%')
              this.timelineRow('待匹配', '发布后等待系统匹配', PostStatus.PENDING_MATCH)
              this.timelineRow('已匹配', '系统推荐候选', PostStatus.MATCHED)
              this.timelineRow('认领中', '双方确认，生成取件码', PostStatus.CLAIMING)
              this.timelineRow('已归还', '线下交付完成', PostStatus.RETURNED)
              this.timelineRow('已关闭', '归档', PostStatus.CLOSED)
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.cardBg)
            .borderRadius(14)

            Column({ space: 8 }) {
              Text('双方确认')
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
                .fontColor(Theme.text)
                .width('100%')
              Row() {
                Text('失主确认')
                  .fontSize(12)
                  .fontColor(Theme.gray)
                Blank()
                Text(this.view.claim.lostConfirmed === 1 ? '已确认' : '待确认')
                  .fontSize(12)
                  .fontColor(this.view.claim.lostConfirmed === 1 ? Theme.green : Theme.orange)
              }
              .width('100%')
              Row() {
                Text('拾取者确认')
                  .fontSize(12)
                  .fontColor(Theme.gray)
                Blank()
                Text(this.view.claim.foundConfirmed === 1 ? '已确认' : '待确认')
                  .fontSize(12)
                  .fontColor(this.view.claim.foundConfirmed === 1 ? Theme.green : Theme.orange)
              }
              .width('100%')
              if (this.view.status === PostStatus.CLAIMING && this.view.claim.pickupCode.length > 0) {
                Row() {
                  Text('取件码')
                    .fontSize(12)
                    .fontColor(Theme.gray)
                  Blank()
                  Text(this.view.claim.pickupCode)
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.blue)
                    .letterSpacing(4)
                }
                .width('100%')
                .padding(10)
                .backgroundColor(Theme.blueSoft)
                .borderRadius(8)
              }
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.cardBg)
            .borderRadius(14)

            Column({ space: 8 }) {
              if (this.view.canConfirm) {
                Button('确认匹配')
                  .width('100%')
                  .height(44)
                  .fontSize(14)
                  .fontColor('#FFFFFF')
                  .backgroundColor(Theme.primary)
                  .borderRadius(12)
                  .enabled(!this.busy)
                  .onClick(() => {
                    this.confirm();
                  })
              }
              if (this.view.canReturn) {
                Button('确认已归还')
                  .width('100%')
                  .height(44)
                  .fontSize(14)
                  .fontColor('#FFFFFF')
                  .backgroundColor(Theme.green)
                  .borderRadius(12)
                  .enabled(!this.busy)
                  .onClick(() => {
                    this.markReturned();
                  })
              }
              if (this.view.canClose) {
                Button(this.view.status === PostStatus.RETURNED ? '关闭认领' : '取消认领')
                  .width('100%')
                  .height(44)
                  .fontSize(14)
                  .fontColor(Theme.gray)
                  .backgroundColor(Theme.lightGray)
                  .borderRadius(12)
                  .enabled(!this.busy)
                  .onClick(() => {
                    this.close();
                  })
              }
              if (!this.view.canConfirm && !this.view.canReturn && !this.view.canClose) {
                Text('当前状态无需操作')
                  .fontSize(12)
                  .fontColor(Theme.gray)
                  .width('100%')
                  .textAlign(TextAlign.Center)
              }
            }
            .width('100%')
          }
          .width('100%')
          .padding({ left: 14, right: 14, top: 12, bottom: 24 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.pageBg)
  }

  @Builder
  timelineRow(title: string, subtitle: string, status: string) {
    Row({ space: 10 }) {
      Circle()
        .width(12)
        .height(12)
        .fill(this.statusReached(status) ? FormatUtil.statusColor(status) : Theme.border)
      Column({ space: 2 }) {
        Text(title)
          .fontSize(12)
          .fontColor(this.statusReached(status) ? Theme.text : Theme.gray)
        Text(subtitle)
          .fontSize(9)
          .fontColor(Theme.gray)
      }
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
  }

  statusReached(status: string): boolean {
    if (!this.hasClaim) {
      return false;
    }
    const order: string[] = [PostStatus.PENDING_MATCH, PostStatus.MATCHED, PostStatus.CLAIMING,
      PostStatus.RETURNED, PostStatus.CLOSED];
    const current: number = order.indexOf(this.view.status);
    const target: number = order.indexOf(status);
    return current >= target;
  }
}
