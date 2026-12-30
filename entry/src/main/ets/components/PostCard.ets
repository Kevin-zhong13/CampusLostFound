import { router } from '@kit.ArkUI';
import { Post } from '../model/Models';
import { Theme } from '../common/Theme';
import { DateUtil } from '../utils/DateUtil';
import { FormatUtil } from '../utils/FormatUtil';

@Component
export struct PostCard {
  @Prop post: Post;

  build() {
    Row({ space: 12 }) {
      if (this.post.imagePath.length > 0) {
        Image(this.post.imagePath.startsWith('rawfile:')
          ? $rawfile(this.post.imagePath.substring(8)) : 'file://' + this.post.imagePath)
          .width(96)
          .height(96)
          .borderRadius(10)
          .objectFit(ImageFit.Cover)
      } else {
        Stack() {
          Text(FormatUtil.categoryLetter(this.post.category))
            .fontSize(34)
            .fontWeight(FontWeight.Bold)
            .fontColor(Theme.primary)
        }
        .width(96)
        .height(96)
        .borderRadius(10)
        .backgroundColor(FormatUtil.categoryColor(this.post.category))
      }

      Column({ space: 6 }) {
        Row({ space: 6 }) {
          Text(FormatUtil.typeText(this.post.type))
            .fontSize(11)
            .fontColor(Theme.blue)
            .backgroundColor(Theme.blueSoft)
            .padding({ left: 8, right: 8, top: 2, bottom: 2 })
            .borderRadius(8)
          Text(this.post.category)
            .fontSize(11)
            .fontColor(Theme.gray)
        }
        .width('100%')

        Text(this.post.title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.text)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        Text(this.post.description)
          .fontSize(12)
          .fontColor(Theme.gray)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')

        Row({ space: 10 }) {
          Text('📍 ' + this.post.locationName)
            .fontSize(11)
            .fontColor(Theme.gray)
            .maxLines(1)
          Text(DateUtil.formatShort(this.post.eventTime))
            .fontSize(11)
            .fontColor(Theme.gray)
            .maxLines(1)
        }
        .width('100%')

        Row() {
          Text(FormatUtil.statusText(this.post.status))
            .fontSize(11)
            .fontColor(FormatUtil.statusColor(this.post.status))
          Blank()
          Text('查看匹配 →')
            .fontSize(11)
            .fontColor(Theme.blue)
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(12)
    .backgroundColor(Theme.cardBg)
    .borderRadius(14)
    .border({ width: 1, color: Theme.border })
    .onClick(() => {
      router.pushUrl({ url: 'pages/DetailPage', params: { postId: this.post.id } });
    })
  }
}
