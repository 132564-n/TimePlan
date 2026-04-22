@Entry
@Component
struct AlarmRingPage {
  @StorageProp('title') lsTitle: string = '';
  @StorageProp('content') lsContent: string = '';
  @State title: string = '';
  @State content: string = '';

  aboutToAppear() {
    // 尝试从 router 或 LocalStorage 获参
    const router = this.getUIContext().getRouter();
    const params = router.getParams() as Record<string, string>;
    if (params && params.title) {
      this.title = params.title;
      this.content = params.content || '';
    } else {
      this.title = this.lsTitle || '日程提醒';
      this.content = this.lsContent || '您有一个日程时间到了！';
    }
  }

  build() {
    Column() {
      Column() {
        Image($r('app.media.layered_image')).width(80).height(80).margin({ bottom: 20 })
        Text(this.title).fontSize(32).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
        Text(this.content).fontSize(20).fontColor('#E0E0E0').margin({ top: 12 })
      }.layoutWeight(1).justifyContent(FlexAlign.Center)

      Column() {
        Button('我知道了')
          .width('80%')
          .height(56)
          .backgroundColor('#FFFFFF')
          .fontColor('#8EC8D0')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .borderRadius(28)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })
      }.padding({ bottom: 60 })
    }
    .width('100%').height('100%')
    .backgroundColor('#8EC8D0')
  }
}
