import { Task } from '../model/Task';
import { Category } from '../model/Category';
import { SQLiteDatabase, CategoryStat, StatsResult } from '../model/SQLiteDatabase';
import { SelectOptionItem } from '../model/SelectOptionItem';
import { DateUtil } from '../utils/DateUtil';
import common from '@ohos.app.ability.common';

@Component
export struct StatsView {
  @Prop @Watch('onRefreshToggle') refreshToggle: boolean;
  @State allTasks: Task[] = [];
  @State categories: Category[] = [];
  @State filterType: 'week' | 'month' | 'year' = 'month';
  @State totalCompleted: number = 0;
  @State totalTasks: number = 0;
  @State avgCompletion: number = 0;
  @State maxStreak: number = 0;
  @State currentStreak: number = 0;
  @State categoryStats: CategoryStat[] = [];
  private db: SQLiteDatabase = SQLiteDatabase.getInstance();

  async aboutToAppear() {
    await this.db.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
    await this.loadCategories();
    await this.loadStats();
  }

  onRefreshToggle() {
    this.loadStats();
    this.loadCategories();
  }

  async loadCategories() {
    this.categories = await this.db.getCategories();
  }

  async loadStats() {
    this.allTasks = await this.db.getTasks();
    const stats = await this.db.getStatsForPeriod(this.filterType);
    this.totalCompleted = stats.totalCompleted;
    this.totalTasks = stats.totalTasks;
    this.avgCompletion = stats.avgCompletion;
    this.maxStreak = stats.maxStreak;
    this.currentStreak = stats.currentStreak;
    this.categoryStats = stats.categoryStats;
  }

  getFilterTypeText(): string {
    switch (this.filterType) {
      case 'week': return '本周';
      case 'month': return '本月';
      case 'year': return '本年';
      default: return '本月';
    }
  }

  getCategoryNameById(categoryId: string): string {
    for (const cat of this.categories) {
      if (cat.id === categoryId) {
        return cat.name;
      }
    }
    return '其他';
  }

  getCategoryColorById(categoryId: string): string {
    for (const cat of this.categories) {
      if (cat.id === categoryId) {
        return cat.color;
      }
    }
    return '#E0E0E0';
  }

  getCategoryIconById(categoryId: string): string {
    for (const cat of this.categories) {
      if (cat.id === categoryId) {
        return cat.icon;
      }
    }
    return '📋';
  }

  getCompletionRate(stat: CategoryStat): number {
    if (stat.total === 0) return 0;
    return Math.round((stat.completed / stat.total) * 100);
  }

  build() {
    Column() {
      Row() {
        Text('数据概览')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
        
        Select([new SelectOptionItem('本周'), new SelectOptionItem('本月'), new SelectOptionItem('本年')])
          .value(this.getFilterTypeText())
          .font({ size: 14 })
          .fontColor('#333333')
          .backgroundColor('transparent')
          .onSelect((idx: number, val: string) => {
            if (val === '本周') {
              this.filterType = 'week';
            } else if (val === '本月') {
              this.filterType = 'month';
            } else {
              this.filterType = 'year';
            }
            this.loadStats();
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: 24, right: 24, top: 16, bottom: 24 })

      Scroll() {
        Column() {
          Column() {
            Text('总完成度')
              .fontSize(16)
              .fontColor('#555555')
              .margin({ bottom: 12 })
            
            Stack() {
              Progress({ value: this.totalCompleted, total: this.totalTasks === 0 ? 1 : this.totalTasks, type: ProgressType.Ring })
                .width(120)
                .height(120)
                .color('#8EC8D0')
                .style({ strokeWidth: 12 })
              
              Column() {
                Text(`${this.totalCompleted}/${this.totalTasks}`)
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

          Column() {
            Text('连续打卡')
              .fontSize(16)
              .fontColor('#333333')
              .fontWeight(FontWeight.Bold)
              .width('100%')
              .margin({ bottom: 16 })

            Row() {
              Column() {
                Text('🔥')
                  .fontSize(32)
                  .margin({ bottom: 8 })
                Text(`${this.currentStreak}天`)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FF6B6B')
                Text('当前连续')
                  .fontSize(12)
                  .fontColor('#999999')
                  .margin({ top: 4 })
              }.layoutWeight(1).alignItems(HorizontalAlign.Center)

              Column() {
                Text('🏆')
                  .fontSize(32)
                  .margin({ bottom: 8 })
                Text(`${this.maxStreak}天`)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFD93D')
                Text('最长连续')
                  .fontSize(12)
                  .fontColor('#999999')
                  .margin({ top: 4 })
              }.layoutWeight(1).alignItems(HorizontalAlign.Center)

              Column() {
                Text('📊')
                  .fontSize(32)
                  .margin({ bottom: 8 })
                Text(`${this.avgCompletion}%`)
                  .fontSize(20)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#6BCB77')
                Text('平均完成率')
                  .fontSize(12)
                  .fontColor('#999999')
                  .margin({ top: 4 })
              }.layoutWeight(1).alignItems(HorizontalAlign.Center)
            }.width('100%')
          }
          .width('100%')
          .padding(24)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .margin({ bottom: 16 })
          .shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetY: 4 })

          Column() {
            Text('分类统计')
              .fontSize(16)
              .fontColor('#333333')
              .fontWeight(FontWeight.Bold)
              .width('100%')
              .margin({ bottom: 16 })

            if (this.categoryStats.length === 0) {
              Text('暂无数据')
                .fontSize(14)
                .fontColor('#999999')
                .margin({ top: 20, bottom: 20 })
            } else {
              ForEach(this.categoryStats, (stat: CategoryStat) => {
                Column() {
                  Row() {
                    Text(`${this.getCategoryIconById(stat.categoryId)} ${this.getCategoryNameById(stat.categoryId)}`)
                      .fontSize(14)
                      .fontColor('#555555')
                    
                    Blank()
                    
                    Text(`${stat.completed}/${stat.total}`)
                      .fontSize(14)
                      .fontColor('#333333')
                      .fontWeight(FontWeight.Medium)
                  }
                  .width('100%')
                  .margin({ bottom: 8 })

                  Progress({ value: stat.completed, total: stat.total === 0 ? 1 : stat.total, type: ProgressType.Linear })
                    .width('100%')
                    .height(8)
                    .color(this.getCategoryColorById(stat.categoryId))
                    .backgroundColor('#F0F0F0')
                    .borderRadius(4)
                }
                .width('100%')
                .margin({ bottom: 16 })
              }, (stat: CategoryStat) => stat.categoryId)
            }
          }
          .width('100%')
          .padding(24)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .margin({ bottom: 16 })
          .shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetY: 4 })

          Column() {
            Text('活动热力图')
              .fontSize(16)
              .fontColor('#333333')
              .fontWeight(FontWeight.Bold)
              .width('100%')
              .margin({ bottom: 16 })

            Text('近期活动记录')
              .fontSize(14)
              .fontColor('#999999')
              .margin({ bottom: 20 })
          }
          .width('100%')
          .padding(24)
          .backgroundColor('#FFFFFF')
          .borderRadius(16)
          .margin({ bottom: 80 })
          .shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetY: 4 })
        }
        .width('100%')
      }
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5E6D3')
    .padding(16)
  }
}
