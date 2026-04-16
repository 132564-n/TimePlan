import { HomeView } from '../views/HomeView';
import { StatsView } from '../views/StatsView';
import { SettingsView } from '../views/SettingsView';
import { GoalView } from '../views/GoalView';

@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  @State refreshToggle: boolean = false;
  @State refreshFlag: boolean = false;
  @State showSplash: boolean = true;
  @State splashOpacity: number = 1;
  @State splashScale: number = 0.8;
  private isFirstShow: boolean = true;

  onPageShow() {
    this.refreshFlag = !this.refreshFlag;
    this.refreshToggle = !this.refreshToggle;
    if (this.isFirstShow) {
      this.isFirstShow = false;
      // 触发入场动画
      setTimeout(() => {
        this.getUIContext().animateTo({
          duration: 1000,
          curve: Curve.EaseOut,
          onFinish: () => {
            setTimeout(() => {
              this.getUIContext().animateTo({ duration: 500, curve: Curve.EaseIn }, () => {
                this.splashOpacity = 0;
              });
              setTimeout(() => {
                this.showSplash = false;
              }, 500);
            }, 800); // 停留800ms后淡出
          }
        }, () => {
          this.splashScale = 1;
        });
      }, 100);
    }
  }

  @Builder TabBuilder(title: string, index: number, icon: string) {
    Column() {
      Text(icon)
        .fontSize(20)
        .margin({ bottom: 4 })
        .opacity(this.currentIndex === index ? 1 : 0.5)
      Text(title)
        .fontColor(this.currentIndex === index ? '#8EC8D0' : '#555555')
        .fontSize(10)
        .fontWeight(this.currentIndex === index ? FontWeight.Bold : FontWeight.Normal)
    }.width('100%').height(50).justifyContent(FlexAlign.Center)
  }

  build() {
    Stack() {
      if (!this.showSplash) {
        Tabs({ barPosition: BarPosition.End }) {
          TabContent() {
            HomeView({ refreshFlag: this.refreshFlag })
          }.tabBar(this.TabBuilder('日程', 0, '📅'))

          TabContent() {
            GoalView({ refreshFlag: this.refreshFlag })
          }.tabBar(this.TabBuilder('目标', 1, '🎯'))

          TabContent() {
            StatsView({ refreshToggle: this.refreshToggle })
          }.tabBar(this.TabBuilder('统计', 2, '📊'))

          TabContent() {
            SettingsView()
          }.tabBar(this.TabBuilder('设置', 3, '⚙️'))
        }
        .onChange((index: number) => {
          this.currentIndex = index;
          if (index === 2) {
            this.refreshToggle = !this.refreshToggle;
          }
          this.refreshFlag = !this.refreshFlag;
        })
        .scrollable(false)
        .backgroundColor('#FFFFFF')
        .transition(TransitionEffect.OPACITY.animation({ duration: 500 }))
      }

      if (this.showSplash) {
        Column() {
          Text('时屿')
            .fontSize(48)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .letterSpacing(4)
          Text('时光有你，岛屿长存')
            .fontSize(16)
            .fontColor('#FFFFFF')
            .opacity(0.8)
            .margin({ top: 12 })
            .letterSpacing(2)
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#8EC8D0')
        .justifyContent(FlexAlign.Center)
        .scale({ x: this.splashScale, y: this.splashScale })
        .opacity(this.splashOpacity)
      }
    }
    .width('100%')
    .height('100%')
  }
}
