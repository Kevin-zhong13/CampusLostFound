import { router, promptAction } from '@kit.ArkUI';
import { MatchFactorScore, MatchRecord, Post, RouteParams } from '../model/Models';
import { postRepo } from '../data/PostRepository';
import { MatchService } from '../services/MatchService';
import { AppState } from '../services/AppState';
import { MatchEngine } from '../match/MatchEngine';
import { Theme } from '../common/Theme';
import { FormatUtil } from '../utils/FormatUtil';
import { DateUtil } from '../utils/DateUtil';
import { ScoreBar } from '../components/ScoreBar';
import { EmptyState } from '../components/EmptyState';

interface MatchItem {
  match: MatchRecord;
  other: Post;
  factors: MatchFactorScore[];
}

@Entry
@Component
struct MatchPage {
  @State post: Post | null = null;
  @State items: MatchItem[] = [];
  @State loading: boolean = true;

  aboutToAppear(): void {
    this.load();
  }

  async load(): Promise<void> {
    const params: RouteParams = router.getParams() as RouteParams;
    const postId: string = params.postId ?? '';
    if (postId.length === 0) {
      this.loading = false;
      return;
    }
    try {
      this.post = await postRepo.getById(postId);
      const matches: MatchRecord[] = await MatchService.ensureMatches(postId);
      const list: MatchItem[] = [];
      for (const match of matches) {
        const otherId: string = match.lostPostId === postId ? match.foundPostId : match.lostPostId;
        const other: Post | null = await postRepo.getById(otherId);
        if (other !== null) {
          list.push({
            match: match,
            other: other,
            factors: MatchEngine.parseFactors(match.factorJson)
          });
        }
      }
      this.items = list;
    } catch (e) {
      console.error(`match page load failed: ${JSON.stringify(e)}`);
    } finally {
      this.loading = false;
    }
  }

  async openClaim(item: MatchItem): Promise<void> {
    const claim = await MatchService.startClaim(item.match.id, AppState.currentUserId);
    if (claim === null) {
      promptAction.showToast({ message: '认领记录创建失败' });
      return;
    }
    router.pushUrl({ url: 'pages/ClaimPage', params: { matchId: item.match.id } });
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
        Text('智能匹配')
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
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.post !== null) {
              Column({ space: 4 }) {
                Text('当前帖子')
                  .fontSize(11)
                  .fontColor(Theme.gray)
                Text(FormatUtil.typeText(this.post.type) + ' · ' + this.post.title)
                  .fontSize(15)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(Theme.text)
                  .maxLines(2)
                Text('系统在时间、地点、品类、描述、图片五个维度上计算候选匹配')
                  .fontSize(11)
                  .fontColor(Theme.gray)
              }
              .width('100%')
              .padding(14)
              .backgroundColor(Theme.cardBg)
              .borderRadius(12)
            }

            if (this.items.length === 0) {
              EmptyState({ title: '暂未找到匹配', subtitle: '补充描述或图片后再试；也可以手动重新匹配' })
            } else {
              ForEach(this.items, (item: MatchItem) => {
                Column({ space: 10 }) {
                  Row() {
                    Column({ space: 3 }) {
                      Text(FormatUtil.typeText(item.other.type) + ' · ' + item.other.title)
                        .fontSize(14)
                        .fontWeight(FontWeight.Medium)
                        .fontColor(Theme.text)
                        .maxLines(2)
                      Text(item.other.locationName + ' · ' + DateUtil.formatShort(item.other.eventTime))
                        .fontSize(10)
                        .fontColor(Theme.gray)
                    }
                    .alignItems(HorizontalAlign.Start)
                    .layoutWeight(1)
                    Column({ space: 0 }) {
                      Text(Math.round(item.match.totalScore * 100).toString() + '%')
                        .fontSize(24)
                        .fontWeight(FontWeight.Bold)
                        .fontColor(Theme.orange)
                      Text('匹配度')
                        .fontSize(9)
                        .fontColor(Theme.gray)
                    }
                  }
                  .width('100%')

                  ForEach(item.factors, (factor: MatchFactorScore) => {
                    ScoreBar({ label: factor.label, score: factor.score, used: factor.used })
                  }, (factor: MatchFactorScore) => factor.key)

                  Row({ space: 8 }) {
                    Text('查看详情')
                      .fontSize(11)
                      .fontColor(Theme.blue)
                      .onClick(() => {
                        router.pushUrl({ url: 'pages/DetailPage', params: { postId: item.other.id } });
                      })
                    Blank()
                    Button('发起认领')
                      .height(34)
                      .fontSize(12)
                      .fontColor('#FFFFFF')
                      .backgroundColor(Theme.primary)
                      .borderRadius(10)
                      .onClick(() => {
                        this.openClaim(item);
                      })
                  }
                  .width('100%')
                }
                .width('100%')
                .padding(14)
                .backgroundColor(Theme.cardBg)
                .borderRadius(14)
              }, (item: MatchItem) => item.match.id)
            }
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
