import { ReminderManager } from '../utils/ReminderManager';

@Entry
@Component
struct AlarmRingPage {
  @StorageProp('title') lsTitle: string = '';
  @StorageProp('content') lsContent: string = '';
  @State title: string = '';
  @State content: string = '';
  @State currentTime: string = '';
  @State elapsedMinutes: number = 0;

  private timerId: number = 0;
  private startTime: number = Date.now();

  aboutToAppear() {
    const router = this.getUIContext().getRouter();
    const params = router.getParams() as Record<string, string>;
    if (params && params.title) {
      this.title = params.title;
      this.content = params.content || '';
    } else {
      this.title = this.lsTitle || '日程提醒';
      this.content = this.lsContent || '您有一个日程时间到了！';
    }

    this.startTime = Date.now();
    this.updateTime();
    this.startTimer();
  }

  aboutToDisappear() {
    if (this.timerId !== 0) {
      clearInterval(this.timerId);
      this.timerId = 0;
    }
  }

  updateTime() {
    const now = new Date();
    const h = now.getHours().toString().padStart(2, '0');
    const m = now.getMinutes().toString().padStart(2, '0');
    this.currentTime = `${h}:${m}`;
  }

  startTimer() {
    this.timerId = setInterval(() => {
      this.updateTime();
      this.elapsedMinutes = Math.floor((Date.now() - this.startTime) / 60000);
    }, 1000) as number;
  }

  async onSnooze() {
    try {
      await ReminderManager.snoozeReminder(this.title, this.content, 5);
    } catch (e) {
      console.error('AlarmRingPage', 'snooze failed', JSON.stringify(e));
    }
    this.getUIContext().getRouter().back();
  }

  onComplete() {
    this.getUIContext().getRouter().back();
  }

  build() {
    Column() {
      Column() {
        Text(this.currentTime)
          .fontSize(72)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ bottom: 16 })

        if (this.elapsedMinutes > 0) {
          Text(`已过 ${this.elapsedMinutes} 分钟`)
            .fontSize(16)
            .fontColor('#FF6B6B')
            .margin({ bottom: 24 })
        }

        Text(this.title)
          .fontSize(28)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .margin({ bottom: 12 })
          .maxLines(2)
          .textAlign(TextAlign.Center)

        Text(this.content)
          .fontSize(16)
          .fontColor('#E0E0E0')
          .maxLines(2)
          .textAlign(TextAlign.Center)
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)

      Column() {
        Button('稍后提醒')
          .width('80%')
          .height(56)
          .backgroundColor('rgba(255,255,255,0.15)')
          .fontColor('#FFFFFF')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .borderRadius(28)
          .margin({ bottom: 16 })
          .onClick(() => {
            this.onSnooze();
          })

        Button('完成')
          .width('80%')
          .height(56)
          .backgroundColor('#8EC8D0')
          .fontColor('#FFFFFF')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .borderRadius(28)
          .onClick(() => {
            this.onComplete();
          })
      }
      .padding({ bottom: 80 })
      .width('100%')
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#1A1A2E')
  }
}
