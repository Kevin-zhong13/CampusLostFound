import { common } from '@kit.AbilityKit';
import { router, promptAction } from '@kit.ArkUI';
import { Post, PostStatus, PostType } from '../model/Models';
import { postRepo } from '../data/PostRepository';
import { MatchService } from '../services/MatchService';
import { AppState } from '../services/AppState';
import { Theme } from '../common/Theme';
import { DateUtil } from '../utils/DateUtil';
import { IdUtil } from '../utils/IdUtil';
import { ImageUtil } from '../utils/ImageUtil';

const CATEGORIES: string[] = ['证件', '钥匙', '雨伞', '水杯', '数码', '教材', '衣物', '其他'];

@Component
export struct PublishPage {
  @State postType: PostType = PostType.LOST;
  @State title: string = '';
  @State description: string = '';
  @State category: string = '其他';
  @State eventTimeText: string = DateUtil.nowInput();
  @State locationName: string = '';
  @State latitude: number = 0;
  @State longitude: number = 0;
  @State imagePath: string = '';
  @State phash: string = '';
  @State submitting: boolean = false;
  @StorageLink('pickedLat') @Watch('onPicked') pickedLat: number = 0;
  @StorageLink('pickedLng') pickedLng: number = 0;
  @StorageLink('pickedLocation') @Watch('onPicked') pickedLocation: string = '';

  onPicked(): void {
    if (this.pickedLocation.length > 0) {
      this.locationName = this.pickedLocation;
      this.latitude = this.pickedLat;
      this.longitude = this.pickedLng;
    }
  }

  async pickImage(): Promise<void> {
    const context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
    const path: string = await ImageUtil.pickAndCopy(context);
    if (path.length > 0) {
      this.imagePath = path;
      this.phash = await ImageUtil.computePHash(path);
      promptAction.showToast({ message: this.phash.length > 0 ? '图片已保存并计算哈希' : '图片已保存' });
    }
  }

  async submit(): Promise<void> {
    if (this.submitting) {
      return;
    }
    if (this.title.trim().length < 2 || this.title.trim().length > 30) {
      promptAction.showToast({ message: '标题需要 2–30 个字' });
      return;
    }
    if (this.description.trim().length < 5 || this.description.trim().length > 200) {
      promptAction.showToast({ message: '描述需要 5–200 个字' });
      return;
    }
    if (this.locationName.length === 0) {
      promptAction.showToast({ message: '请先选择校园地点' });
      return;
    }
    const eventTime: number = DateUtil.parseInput(this.eventTimeText);
    if (eventTime <= 0 || eventTime > Date.now()) {
      promptAction.showToast({ message: '时间格式示例：2026-12-25 15:30，且不能晚于当前时间' });
      return;
    }
    this.submitting = true;
    const now: number = Date.now();
    const post: Post = {
      id: IdUtil.uuid(),
      userId: AppState.currentUserId,
      type: this.postType,
      title: this.title.trim(),
      description: this.description.trim(),
      category: this.category,
      eventTime: eventTime,
      locationName: this.locationName,
      latitude: this.latitude,
      longitude: this.longitude,
      imagePath: this.imagePath,
      phash: this.phash,
      status: PostStatus.PENDING_MATCH,
      createdAt: now,
      updatedAt: now
    };
    try {
      await postRepo.insert(post);
      await MatchService.generateForPost(post.id);
      AppState.refresh();
      promptAction.showToast({ message: '发布成功，已自动寻找匹配' });
      router.replaceUrl({ url: 'pages/Index' });
    } catch (e) {
      console.error(`publish failed: ${JSON.stringify(e)}`);
      promptAction.showToast({ message: '发布失败，请重试' });
      this.submitting = false;
    }
  }

  build() {
    Column() {
      Row() {
        Column({ space: 2 }) {
          Text('发布信息')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.primary)
          Text('信息越完整，匹配越准确')
            .fontSize(12)
            .fontColor(Theme.gray)
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Text(AppState.currentUserName)
          .fontSize(11)
          .fontColor(Theme.blue)
          .backgroundColor(Theme.blueSoft)
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .borderRadius(12)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 18, bottom: 10 })

      Scroll() {
        Column({ space: 14 }) {
          Row({ space: 10 }) {
            Text('失物')
              .fontSize(13)
              .fontColor(this.postType === PostType.LOST ? '#FFFFFF' : Theme.gray)
              .backgroundColor(this.postType === PostType.LOST ? Theme.primary : Theme.cardBg)
              .padding({ left: 22, right: 22, top: 9, bottom: 9 })
              .borderRadius(12)
              .onClick(() => {
                this.postType = PostType.LOST;
              })
            Text('招领')
              .fontSize(13)
              .fontColor(this.postType === PostType.FOUND ? '#FFFFFF' : Theme.gray)
              .backgroundColor(this.postType === PostType.FOUND ? Theme.green : Theme.cardBg)
              .padding({ left: 22, right: 22, top: 9, bottom: 9 })
              .borderRadius(12)
              .onClick(() => {
                this.postType = PostType.FOUND;
              })
          }
          .width('100%')

          Column({ space: 6 }) {
            Text('标题').fontSize(12).fontColor(Theme.gray)
            TextInput({ placeholder: '例如：丢了一个白色充电器', text: this.title })
              .height(44)
              .fontSize(14)
              .backgroundColor(Theme.cardBg)
              .borderRadius(10)
              .padding({ left: 12, right: 12 })
              .onChange((value: string) => {
                this.title = value;
              })
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 6 }) {
            Text('品类').fontSize(12).fontColor(Theme.gray)
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(CATEGORIES, (item: string) => {
                Text(item)
                  .fontSize(12)
                  .fontColor(this.category === item ? '#FFFFFF' : Theme.gray)
                  .backgroundColor(this.category === item ? Theme.blue : Theme.cardBg)
                  .padding({ left: 13, right: 13, top: 7, bottom: 7 })
                  .borderRadius(10)
                  .margin({ right: 8, top: 6 })
                  .onClick(() => {
                    this.category = item;
                  })
              }, (item: string) => item)
            }
            .width('100%')
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 6 }) {
            Text(this.postType === PostType.LOST ? '丢失时间' : '拾取时间')
              .fontSize(12)
              .fontColor(Theme.gray)
            TextInput({ placeholder: '2026-12-25 15:30', text: this.eventTimeText })
              .height(44)
              .fontSize(14)
              .backgroundColor(Theme.cardBg)
              .borderRadius(10)
              .padding({ left: 12, right: 12 })
              .onChange((value: string) => {
                this.eventTimeText = value;
              })
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 6 }) {
            Text('地点').fontSize(12).fontColor(Theme.gray)
            Row() {
              Text(this.locationName.length > 0 ? this.locationName : '点击选择校园地点')
                .fontSize(13)
                .fontColor(this.locationName.length > 0 ? Theme.text : Theme.gray)
                .layoutWeight(1)
              Text('地图选点 →')
                .fontSize(12)
                .fontColor(Theme.blue)
            }
            .width('100%')
            .height(44)
            .padding({ left: 12, right: 12 })
            .backgroundColor(Theme.cardBg)
            .borderRadius(10)
            .onClick(() => {
              router.pushUrl({ url: 'pages/MapPickerPage' });
            })
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 6 }) {
            Text('描述').fontSize(12).fontColor(Theme.gray)
            TextArea({ placeholder: '颜色、品牌、特征、丢失/拾取经过……', text: this.description })
              .height(100)
              .fontSize(13)
              .backgroundColor(Theme.cardBg)
              .borderRadius(10)
              .padding(12)
              .onChange((value: string) => {
                this.description = value;
              })
          }
          .alignItems(HorizontalAlign.Start)

          Column({ space: 8 }) {
            Text('图片（可选）').fontSize(12).fontColor(Theme.gray)
            if (this.imagePath.length > 0) {
              Stack({ alignContent: Alignment.TopEnd }) {
                Image('file://' + this.imagePath)
                  .width('100%')
                  .height(160)
                  .borderRadius(12)
                  .objectFit(ImageFit.Cover)
                Text('删除')
                  .fontSize(11)
                  .fontColor('#FFFFFF')
                  .backgroundColor('#99000000')
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .borderRadius(8)
                  .margin(8)
                  .onClick(() => {
                    this.imagePath = '';
                    this.phash = '';
                  })
              }
              .width('100%')
            } else {
              Row() {
                Text('＋ 选择图片')
                  .fontSize(13)
                  .fontColor(Theme.blue)
              }
              .width('100%')
              .height(72)
              .justifyContent(FlexAlign.Center)
              .backgroundColor(Theme.cardBg)
              .borderRadius(12)
              .border({ width: 1, color: Theme.border, style: BorderStyle.Dashed })
              .onClick(() => {
                this.pickImage();
              })
            }
            Text('图片会复制到应用沙箱，并计算 pHash 参与匹配')
              .fontSize(10)
              .fontColor(Theme.gray)
          }
          .alignItems(HorizontalAlign.Start)

          Button(this.submitting ? '发布中…' : '发布并寻找匹配')
            .width('100%')
            .height(46)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(Theme.primary)
            .borderRadius(12)
            .enabled(!this.submitting)
            .onClick(() => {
              this.submit();
            })
            .margin({ top: 4, bottom: 20 })
        }
        .width('100%')
        .padding({ left: 18, right: 18 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.pageBg)
  }
}
