import { Task } from '../model/Task';
import { Database } from '../model/Database';
import { DateUtil } from '../utils/DateUtil';
import common from '@ohos.app.ability.common';

@Component
export struct StatsView {
  @Prop @Watch('onRefreshToggle') refreshToggle: boolean;
  @State allTasks: Task[] = [];
  @State filterType: '今日' | '本月' | '全部' = '本月';
  private db: Database = Database.getInstance();

  async aboutToAppear() {
    await this.db.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
    await this.loadTasks();
  }

  onRefreshToggle() {
    this.loadTasks();
  }

  async loadTasks() {
    this.allTasks = await this.db.getTasks();
  }

  getFilteredTasks(): Task[] {
    let todayStr = DateUtil.getTodayDateString(); // e.g., '2024-03-25'
    let thisMonthStr = todayStr.substring(0, 7); // e.g., '2024-03'

    if (this.filterType === '今日') {
      return this.allTasks.filter(t => t.date === todayStr);
    } else if (this.filterType === '本月') {
      return this.allTasks.filter(t => t.date.startsWith(thisMonthStr));
    }
    return this.allTasks;
  }

  getCompletedCount(): number {
    return this.getFilteredTasks().filter(t => t.isCompleted).length;
  }

  getTotalCount(): number {
    return this.getFilteredTasks().length;
  }

  getCategoryCount(category: string): number {
    return this.getFilteredTasks().filter(t => t.category === category).length;
  }

  build() {
    Column() {
      Row() {
        Text('数据概览')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        
        Select([{ value: '今日' }, { value: '本月' }, { value: '全部' }])
          .value(this.filterType)
          .font({ size: 14 })
          .fontColor('#333333')
          .backgroundColor('transparent')
          .onSelect((idx: number, val: string) => {
            this.filterType = val as '今日' | '本月' | '全部';
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 24, right: 24, top: 16, bottom: 24 })

      // Overall progress
      Column() {
        Text('总完成度')
          .fontSize(16)
          .fontColor('#555555')
          .margin({ bottom: 12 })
        
        Stack() {
          Progress({ value: this.getCompletedCount(), total: this.getTotalCount() === 0 ? 1 : this.getTotalCount(), type: ProgressType.Ring })
            .width(120)
            .height(120)
            .color('#8EC8D0')
            .style({ strokeWidth: 12 })
          
          Column() {
            Text(`${this.getCompletedCount()}/${this.getTotalCount()}`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333333')
            Text('项')
              .fontSize(12)
              .fontColor('#555555')
          }
        }
      }
      .width('100%')
      .padding(24)
      .backgroundColor('#FFFFFF')
      .borderRadius(16)
      .margin({ bottom: 16 })
      .shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetY: 4 })

      // Categories
      Column() {
        Text('分类统计')
          .fontSize(16)
          .fontColor('#333333')
          .fontWeight(FontWeight.Bold)
          .width('100%')
          .margin({ bottom: 16 })

        Row() {
          Column() {
            Text('📚 学习').fontSize(14).fontColor('#555555').margin({ bottom: 8 })
            Text(this.getCategoryCount('学习').toString()).fontSize(24).fontWeight(FontWeight.Bold).fontColor('#A0C4FF')
          }.layoutWeight(1).alignItems(HorizontalAlign.Center)

          Column() {
            Text('💼 工作').fontSize(14).fontColor('#555555').margin({ bottom: 8 })
            Text(this.getCategoryCount('工作').toString()).fontSize(24).fontWeight(FontWeight.Bold).fontColor('#FFADAD')
          }.layoutWeight(1).alignItems(HorizontalAlign.Center)
        }.width('100%').margin({ bottom: 12 })

        Row() {
          Column() {
            Text('❤️ 生活').fontSize(14).fontColor('#555555').margin({ bottom: 8 })
            Text(this.getCategoryCount('生活').toString()).fontSize(24).fontWeight(FontWeight.Bold).fontColor('#FFD6A5')
          }.layoutWeight(1).alignItems(HorizontalAlign.Center)

          Column() {
            Text('✨ 灵感').fontSize(14).fontColor('#555555').margin({ bottom: 8 })
            Text(this.getCategoryCount('灵感').toString()).fontSize(24).fontWeight(FontWeight.Bold).fontColor('#FDFFB6')
          }.layoutWeight(1).alignItems(HorizontalAlign.Center)
        }.width('100%')
      }
      .width('100%')
      .padding(24)
      .backgroundColor('#FFFFFF')
      .borderRadius(16)
      .shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetY: 4 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5E6D3')
    .padding(16)
  }
}
