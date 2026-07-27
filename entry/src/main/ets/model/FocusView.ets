import notificationManager from '@ohos.notificationManager';

@Component
export struct FocusView {
  @State timeTotal: number = 25 * 60; // 25 minutes in seconds
  @State timeLeft: number = 25 * 60;
  @State isRunning: boolean = false;
  @State isBreak: boolean = false;
  
  private timerId: number = -1;
  private notificationId: number = 8888; // Fixed ID for updates

  aboutToDisappear() {
    this.stopTimer();
  }

  startTimer() {
    if (this.isRunning) return;
    this.isRunning = true;
    this.timerId = setInterval(() => {
      if (this.timeLeft > 0) {
        this.timeLeft -= 1;
        
        // Update notification every minute or on start/stop
        if (this.timeLeft % 60 === 0) {
          this.updateNotification();
        }
      } else {
        // Timer finished
        this.stopTimer();
        this.notifyFinished();
        
        // Auto switch to break or focus
        if (this.isBreak) {
          this.isBreak = false;
          this.timeTotal = 25 * 60;
          this.timeLeft = this.timeTotal;
        } else {
          this.isBreak = true;
          this.timeTotal = 5 * 60;
          this.timeLeft = this.timeTotal;
        }
      }
    }, 1000);
    this.updateNotification();
  }

  pauseTimer() {
    if (!this.isRunning) return;
    this.isRunning = false;
    clearInterval(this.timerId);
    this.updateNotification(true);
  }

  stopTimer() {
    this.isRunning = false;
    clearInterval(this.timerId);
    this.timeLeft = this.timeTotal;
    notificationManager.cancel(this.notificationId).catch((e: Error) => {});
  }

  formatTime(seconds: number): string {
    const m = Math.floor(seconds / 60);
    const s = seconds % 60;
    return `${m.toString().padStart(2, '0')}:${s.toString().padStart(2, '0')}`;
  }

  updateNotification(isPaused: boolean = false) {
    try {
      const mode = this.isBreak ? "休息中" : "专注中";
      const status = isPaused ? "已暂停" : `${this.formatTime(this.timeLeft)}剩余`;
      const title = `🍅 ${mode}`;
      const text = status;

      notificationManager.publish({
        id: this.notificationId,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: title,
            text: text,
            additionalText: '番茄钟'
          }
        },
        slotType: notificationManager.SlotType.SOCIAL_COMMUNICATION
      }).catch((e: Error) => {
         console.error('FocusView', 'Notif update failed: ' + JSON.stringify(e));
      });
    } catch (e) {
      console.error('FocusView', 'Notif build failed');
    }
  }

  notifyFinished() {
    try {
      notificationManager.publish({
        id: this.notificationId + 1, // Different ID so it pops up
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: this.isBreak ? "🏖️ 休息结束" : "🎯 专注完成！",
            text: this.isBreak ? "准备好开始下一个番茄钟了吗？" : "太棒了，你完成了一个番茄钟！",
            additionalText: '番茄钟'
          }
        },
        slotType: notificationManager.SlotType.SOCIAL_COMMUNICATION
      });
    } catch (e) {}
  }

  build() {
    Column() {
      Text(this.isBreak ? '休息时间' : '专注时刻')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor('#333333')
        .margin({ top: 40, bottom: 20 })

      Stack() {
        Progress({ value: this.timeLeft, total: this.timeTotal, type: ProgressType.Ring })
          .width(280)
          .height(280)
          .color(this.isBreak ? '#A5D6A7' : '#FFAB91')
          .style({ strokeWidth: 15 })

        Column() {
          Text(this.formatTime(this.timeLeft))
            .fontSize(64)
            .fontWeight(FontWeight.Medium)
            .fontColor('#333333')
            .fontFamily('HarmonyOS Sans')
          
          Text(this.isRunning ? '进行中...' : '已暂停')
            .fontSize(16)
            .fontColor('#888888')
            .margin({ top: 10 })
            .opacity(this.isRunning ? 1 : 0)
        }
      }
      .margin({ bottom: 50 })

      Row({ space: 30 }) {
        if (!this.isRunning) {
          Button(this.timeLeft === this.timeTotal ? '开始' : '继续')
            .width(120)
            .height(50)
            .backgroundColor(this.isBreak ? '#81C784' : '#FF8A65')
            .fontSize(20)
            .onClick(() => this.startTimer())
        } else {
          Button('暂停')
            .width(120)
            .height(50)
            .backgroundColor('#FFA726')
            .fontSize(20)
            .onClick(() => this.pauseTimer())
        }

        if (this.timeLeft < this.timeTotal || this.isRunning) {
          Button('重置')
            .width(120)
            .height(50)
            .backgroundColor('#E0E0E0')
            .fontColor('#333333')
            .fontSize(20)
            .onClick(() => this.stopTimer())
        }
      }
      .margin({ top: 20 })

      Row({ space: 20 }) {
        Text('25分钟专注')
          .fontSize(14)
          .fontColor(this.isBreak ? '#999999' : '#FF8A65')
          .padding(10)
          .borderRadius(20)
          .backgroundColor(this.isBreak ? Color.Transparent : '#FBE9E7')
          .onClick(() => {
            this.stopTimer();
            this.isBreak = false;
            this.timeTotal = 25 * 60;
            this.timeLeft = this.timeTotal;
          })

        Text('5分钟休息')
          .fontSize(14)
          .fontColor(this.isBreak ? '#81C784' : '#999999')
          .padding(10)
          .borderRadius(20)
          .backgroundColor(this.isBreak ? '#E8F5E9' : Color.Transparent)
          .onClick(() => {
            this.stopTimer();
            this.isBreak = true;
            this.timeTotal = 5 * 60;
            this.timeLeft = this.timeTotal;
          })
      }
      .margin({ top: 40 })

    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F9F9F9')
    .justifyContent(FlexAlign.Start)
    .alignItems(HorizontalAlign.Center)
  }
}