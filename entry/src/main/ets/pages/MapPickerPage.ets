import { router, promptAction } from '@kit.ArkUI';
import { Theme } from '../common/Theme';
import { GeoUtil } from '../match/GeoUtil';

const LOCATIONS: string[] = ['图书馆', '一食堂', '二食堂', '体育馆', '教学楼A', '宿舍区', '实验楼', '保卫处', '快递站'];

@Entry
@Component
struct MapPickerPage {
  @State tapX: number = 0;
  @State tapY: number = 0;
  @State hasPoint: boolean = false;
  @State mapWidth: number = 0;
  @State mapHeight: number = 0;
  @State locationName: string = '图书馆';
  @State lat: number = 0;
  @State lng: number = 0;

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
        Text('校园地图选点')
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

      Column({ space: 10 }) {
        Text('先选地点，再点击地图上的大致位置')
          .fontSize(12)
          .fontColor(Theme.gray)
          .width('100%')

        Scroll() {
          Row({ space: 8 }) {
            ForEach(LOCATIONS, (item: string) => {
              Text(item)
                .fontSize(11)
                .fontColor(this.locationName === item ? '#FFFFFF' : Theme.gray)
                .backgroundColor(this.locationName === item ? Theme.blue : Theme.cardBg)
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .borderRadius(10)
                .onClick(() => {
                  this.locationName = item;
                })
            }, (item: string) => item)
          }
          .padding({ top: 2, bottom: 2 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')

        Stack({ alignContent: Alignment.TopStart }) {
          Image($rawfile('campus_map.png'))
            .width('100%')
            .height(300)
            .objectFit(ImageFit.Fill)
            .borderRadius(12)
            .onAreaChange((oldValue: Area, newValue: Area) => {
              this.mapWidth = Number(newValue.width);
              this.mapHeight = Number(newValue.height);
            })
            .onClick((event: ClickEvent) => {
              this.tapX = event.x;
              this.tapY = event.y;
              this.hasPoint = true;
              if (this.mapWidth > 0 && this.mapHeight > 0) {
                const nx: number = event.x / this.mapWidth;
                const ny: number = event.y / this.mapHeight;
                const geo: number[] = GeoUtil.pixelToGeo(nx, ny);
                this.lat = geo[0];
                this.lng = geo[1];
              }
            })
          if (this.hasPoint) {
            Stack() {
              Circle()
                .width(20)
                .height(20)
                .fill(Theme.red)
                .stroke('#FFFFFF')
                .strokeWidth(2)
              Circle()
                .width(6)
                .height(6)
                .fill('#FFFFFF')
            }
            .position({ x: this.tapX - 10, y: this.tapY - 10 })
          }
        }
        .width('100%')
        .height(300)

        if (this.hasPoint) {
          Row() {
            Text('已选：' + this.locationName)
              .fontSize(12)
              .fontColor(Theme.text)
            Blank()
            Text(this.lat.toFixed(4) + ', ' + this.lng.toFixed(4))
              .fontSize(10)
              .fontColor(Theme.gray)
          }
          .width('100%')
          .padding(12)
          .backgroundColor(Theme.cardBg)
          .borderRadius(10)
        }

        Button('确认地点')
          .width('100%')
          .height(44)
          .fontSize(14)
          .fontColor('#FFFFFF')
          .backgroundColor(Theme.primary)
          .borderRadius(12)
          .onClick(() => {
            if (!this.hasPoint) {
              promptAction.showToast({ message: '请先在地图上点击一个位置' });
              return;
            }
            AppStorage.setOrCreate<number>('pickedLat', this.lat);
            AppStorage.setOrCreate<number>('pickedLng', this.lng);
            AppStorage.setOrCreate<string>('pickedLocation', this.locationName);
            promptAction.showToast({ message: '已选择 ' + this.locationName });
            router.back();
          })

        Text('说明：课程版使用静态校园示意图，坐标由点击位置线性映射；联网版可替换为真实地图 SDK。')
          .fontSize(10)
          .fontColor(Theme.gray)
          .lineHeight(16)
          .width('100%')
          .margin({ top: 6 })
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ left: 18, right: 18, top: 14 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.pageBg)
  }
}
