import { router } from '@kit.ArkUI';
import { Post, RouteParams } from '../model/Models';
import { postRepo } from '../data/PostRepository';
import { MatchService } from '../services/MatchService';
import { Theme } from '../common/Theme';
import { DateUtil } from '../utils/DateUtil';
import { FormatUtil } from '../utils/FormatUtil';

@Entry
@Component
struct DetailPage {
  @State post: Post | null = null;
  @State matchCount: number = 0;
  @State loading: boolean = true;
  private loadingInFlight: boolean = false;

  onPageShow(): void {
    this.load();
  }

  async load(): Promise<void> {
    // BUG-001 修复：只由 onPageShow 触发一次加载，并加并发保护，
    // 避免 aboutToAppear / onPageShow 同时触发两次 load() 与两次匹配生成
    if (this.loadingInFlight) {
      return;
    }
    this.loadingInFlight = true;
    const params: RouteParams = router.getParams() as RouteParams;
    const postId: string = params.postId ?? '';
    if (postId.length === 0) {
      this.loadingInFlight = false;
      this.loading = false;
      return;
    }
    try {
      this.post = await postRepo.getById(postId);
      if (this.post !== null && this.post.status === 'PENDING_MATCH') {
        await MatchService.generateForPost(postId);
      }
      const matches = await MatchService.ensureMatches(postId);
      this.matchCount = matches.length;
      if (this.post !== null) {
        this.post = await postRepo.getById(postId);
      }
    } catch (e) {
      console.error(`detail load failed: ${JSON.stringify(e)}`);
    } finally {
      this.loadingInFlight = false;
      this.loading = false;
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
        Text('详情')
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.text)
        Blank()
        Text('⋯')
          .fontSize(18)
          .fontColor(Theme.gray)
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
      } else if (this.post === null) {
        Column() {
          Text('帖子不存在或已删除')
            .fontSize(14)
            .fontColor(Theme.gray)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.post.imagePath.length > 0) {
              Image(this.post.imagePath.startsWith('rawfile:')
                ? $rawfile(this.post.imagePath.substring(8)) : 'file://' + this.post.imagePath)
                .width('100%')
                .height(220)
                .objectFit(ImageFit.Cover)
                .borderRadius({ topLeft: 0, topRight: 0, bottomLeft: 14, bottomRight: 14 })
            } else {
              Stack() {
                Text(FormatUtil.categoryLetter(this.post.category))
                  .fontSize(64)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Theme.primary)
              }
              .width('100%')
              .height(200)
              .backgroundColor(FormatUtil.categoryColor(this.post.category))
            }

            Column({ space: 10 }) {
              Row({ space: 8 }) {
                Text(FormatUtil.typeText(this.post.type))
                  .fontSize(11)
                  .fontColor('#FFFFFF')
                  .backgroundColor(this.post.type === 'LOST' ? Theme.blue : Theme.green)
                  .padding({ left: 8, right: 8, top: 3, bottom: 3 })
                  .borderRadius(8)
                Text(this.post.category)
                  .fontSize(11)
                  .fontColor(Theme.gray)
                Blank()
                Text(FormatUtil.statusText(this.post.status))
                  .fontSize(11)
                  .fontColor(FormatUtil.statusColor(this.post.status))
              }
              .width('100%')

              Text(this.post.title)
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.text)
                .width('100%')

              Text(this.post.description)
                .fontSize(13)
                .fontColor('#444444')
                .lineHeight(21)
                .width('100%')

              Divider().color(Theme.border)

              Row({ space: 8 }) {
                Text('🕒')
                  .fontSize(14)
                Text(DateUtil.format(this.post.eventTime))
                  .fontSize(12)
                  .fontColor(Theme.gray)
              }
              .width('100%')

              Row({ space: 8 }) {
                Text('📍')
                  .fontSize(14)
                Text(this.post.locationName)
                  .fontSize(12)
                  .fontColor(Theme.gray)
              }
              .width('100%')

              Row({ space: 8 }) {
                Text('👤')
                  .fontSize(14)
                Text(this.post.userId === 'u-lost' ? '林同学' : '周同学')
                  .fontSize(12)
                  .fontColor(Theme.gray)
                Blank()
                Text('发布于 ' + DateUtil.formatShort(this.post.createdAt))
                  .fontSize(10)
                  .fontColor(Theme.gray)
              }
              .width('100%')
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.cardBg)
            .borderRadius(14)

            Column({ space: 8 }) {
              Row() {
                Text('智能匹配')
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.text)
                Blank()
                Text(this.matchCount.toString() + ' 条候选')
                  .fontSize(11)
                  .fontColor(Theme.gray)
              }
              .width('100%')
              Text('系统按时间、地点、品类、描述、图片五个因子计算匹配度')
                .fontSize(11)
                .fontColor(Theme.gray)
                .width('100%')
              Button('查看匹配结果')
                .width('100%')
                .height(42)
                .fontSize(13)
                .backgroundColor(Theme.blue)
                .fontColor('#FFFFFF')
                .borderRadius(10)
                .onClick(() => {
                  const id: string = this.post === null ? '' : this.post.id;
                  router.pushUrl({ url: 'pages/MatchPage', params: { postId: id } });
                })
            }
            .width('100%')
            .padding(16)
            .backgroundColor(Theme.cardBg)
            .borderRadius(14)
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
}
