import { Post, PostFilter } from '../model/Models';
import { postRepo } from '../data/PostRepository';
import { Theme } from '../common/Theme';
import { PostCard } from '../components/PostCard';
import { EmptyState } from '../components/EmptyState';

const CATEGORIES: string[] = ['全部', '证件', '钥匙', '雨伞', '水杯', '数码', '教材', '衣物', '其他'];

@Component
export struct HomePage {
  @State posts: Post[] = [];
  @State keyword: string = '';
  @State postType: string = 'ALL';
  @State category: string = '全部';
  @State loading: boolean = true;
  @StorageLink('refreshTick') @Watch('onRefresh') refreshTick: number = 0;

  aboutToAppear(): void {
    this.loadPosts();
  }

  onRefresh(): void {
    this.loadPosts();
  }

  async loadPosts(): Promise<void> {
    this.loading = true;
    const filter: PostFilter = {};
    if (this.postType !== 'ALL') {
      filter.type = this.postType;
    }
    if (this.category !== '全部') {
      filter.category = this.category;
    }
    if (this.keyword.trim().length > 0) {
      filter.keyword = this.keyword;
    }
    try {
      this.posts = await postRepo.list(filter);
    } catch (e) {
      console.error(`load posts failed: ${JSON.stringify(e)}`);
      this.posts = [];
    } finally {
      this.loading = false;
    }
  }

  build() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('校园寻物')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.primary)
          Text('让每一件失物都有回家的路')
            .fontSize(12)
            .fontColor(Theme.gray)
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Column({ space: 2 }) {
          Text(this.posts.length.toString())
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.blue)
          Text('条信息')
            .fontSize(10)
            .fontColor(Theme.gray)
        }
        .alignItems(HorizontalAlign.End)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 18, bottom: 10 })

      TextInput({ placeholder: '搜索物品、地点或描述', text: this.keyword })
        .height(42)
        .fontSize(13)
        .backgroundColor(Theme.cardBg)
        .borderRadius(12)
        .padding({ left: 14, right: 14 })
        .margin({ left: 18, right: 18 })
        .onChange((value: string) => {
          this.keyword = value;
          this.loadPosts();
        })

      Scroll() {
        Row({ space: 8 }) {
          ForEach(['ALL', 'LOST', 'FOUND'], (item: string) => {
            Text(item === 'ALL' ? '全部' : (item === 'LOST' ? '失物' : '招领'))
              .fontSize(12)
              .fontColor(this.postType === item ? '#FFFFFF' : Theme.gray)
              .backgroundColor(this.postType === item ? Theme.primary : Theme.cardBg)
              .padding({ left: 16, right: 16, top: 7, bottom: 7 })
              .borderRadius(18)
              .onClick(() => {
                this.postType = item;
                this.loadPosts();
              })
          }, (item: string) => item)
        }
        .padding({ left: 18, right: 18 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .margin({ top: 10 })

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
        ForEach(CATEGORIES, (item: string) => {
          Text(item)
            .fontSize(11)
            .fontColor(this.category === item ? Theme.blue : Theme.gray)
            .backgroundColor(this.category === item ? Theme.blueSoft : 'transparent')
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
            .borderRadius(10)
            .margin({ right: 6, top: 6 })
            .onClick(() => {
              this.category = item;
              this.loadPosts();
            })
        }, (item: string) => item)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 6, bottom: 6 })

      if (this.loading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(Theme.blue)
          Text('正在加载…')
            .fontSize(12)
            .fontColor(Theme.gray)
            .margin({ top: 8 })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.posts.length === 0) {
        EmptyState({ title: '没有找到相关帖子', subtitle: '换个关键词或分类试试' })
      } else {
        List({ space: 10 }) {
          ForEach(this.posts, (post: Post) => {
            ListItem() {
              PostCard({ post: post })
            }
          }, (post: Post) => post.id)
          ListItem() {
            Text('— 已经到底了 —')
              .fontSize(11)
              .fontColor(Theme.gray)
              .width('100%')
              .textAlign(TextAlign.Center)
              .padding({ top: 8, bottom: 24 })
          }
        }
        .layoutWeight(1)
        .width('100%')
        .padding({ left: 14, right: 14, top: 2 })
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.pageBg)
  }
}
