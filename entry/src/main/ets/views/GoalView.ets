import { Goal } from '../model/Goal';
import { SQLiteDatabase } from '../model/SQLiteDatabase';
import { GoalAdd } from '../components/GoalAdd';
import common from '@ohos.app.ability.common';

@Component
export struct GoalView {
  @Prop @Watch('onRefreshToggle') refreshFlag: boolean;
  @State goals: Goal[] = [];
  private db: SQLiteDatabase = SQLiteDatabase.getInstance();

  dialogController: CustomDialogController = new CustomDialogController({
    builder: GoalAdd({
      onAdd: (goal: Goal) => { this.onAddGoal(goal) }
    }),
    alignment: DialogAlignment.Bottom,
    customStyle: true,
    offset: { dx: 0, dy: -20 }
  });

  async aboutToAppear() {
    await this.db.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
    await this.loadGoals();
  }

  onRefreshToggle() {
    this.loadGoals();
  }

  async loadGoals() {
    let allGoals = await this.db.getGoals();
    this.goals = allGoals.sort((a, b) => a.deadline.localeCompare(b.deadline));
  }

  async onAddGoal(goal: Goal) {
    await this.db.addGoal(goal);
    await this.loadGoals();
  }

  async toggleGoal(goal: Goal, isCompleted: boolean) {
    goal.isCompleted = isCompleted;
    await this.db.updateGoal(goal);
    await this.loadGoals();
  }

  async deleteGoal(goal: Goal) {
    await this.db.deleteGoal(goal.id);
    await this.loadGoals();
  }

  getCategoryColor(type: string): string {
    switch(type) {
      case '周目标': return '#A0C4FF';
      case '月目标': return '#FFD6A5';
      case '季度目标': return '#FFADAD';
      case '年目标': return '#FDFFB6';
      default: return '#E0E0E0';
    }
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Text('目标管理')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 24, top: 16, bottom: 16 })

        List({ space: 12 }) {
          if (this.goals.length === 0) {
            ListItem() {
              Column() {
                Text('还没有制定目标哦，千里之行始于足下~')
                  .fontSize(14).fontColor('#555555').margin({ top: 40 })
              }.width('100%').alignItems(HorizontalAlign.Center)
            }
          } else {
            ForEach(this.goals, (item: Goal) => {
              ListItem() {
                Row() {
                  Checkbox()
                    .select(item.isCompleted)
                    .selectedColor('#8EC8D0')
                    .onChange((val: boolean) => this.toggleGoal(item, val))
                    .margin({ right: 12 })
                  
                  Column() {
                    Text(item.title)
                      .fontSize(16).fontWeight(FontWeight.Medium)
                      .fontColor(item.isCompleted ? '#BDBDBD' : '#333333')
                      .decoration({ type: item.isCompleted ? TextDecorationType.LineThrough : TextDecorationType.None })
                    
                    Row() {
                      Text(item.timeFrame)
                        .fontSize(10).fontColor('#333333')
                        .backgroundColor(this.getCategoryColor(item.timeFrame))
                        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                        .borderRadius(8).margin({ right: 8 })
                      
                      Text(`截止: ${item.deadline}`)
                        .fontSize(12).fontColor('#555555')
                    }.margin({ top: 6 })

                    if (item.totalTasks > 0) {
                      Row() {
                        Progress({ value: item.completedTasks, total: item.totalTasks, type: ProgressType.Linear })
                          .layoutWeight(1)
                          .height(6)
                          .color('#8EC8D0')
                          .backgroundColor('#F0F0F0')
                          .borderRadius(3)
                        
                        Text(`${item.completedTasks}/${item.totalTasks}`)
                          .fontSize(12)
                          .fontColor('#666666')
                          .margin({ left: 8 })
                      }
                      .width('100%')
                      .margin({ top: 8 })
                    }
                  }.alignItems(HorizontalAlign.Start).layoutWeight(1)

                  Text('删除')
                    .fontSize(12).fontColor('#FF8A8A').padding(8)
                    .onClick(() => this.deleteGoal(item))
                }
                .width('100%').padding(16).backgroundColor('#FFFFFF')
                .borderRadius(12).shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetY: 4 })
              }
            }, (item: Goal) => item.id + '_' + item.isCompleted + '_' + item.progress)
            
            ListItem() {
              Row().height(80).width('100%')
            }
          }
        }
        .width('100%').layoutWeight(1).padding({ left: 16, right: 16 })
      }
      .width('100%').height('100%').backgroundColor('#F5E6D3')

      Button() {
        Text('+').fontSize(32).fontWeight(FontWeight.Lighter).fontColor('#FFFFFF').textAlign(TextAlign.Center)
      }
      .type(ButtonType.Circle).width(56).height(56).backgroundColor('#8EC8D0')
      .margin({ right: 24, bottom: 64 }).shadow({ radius: 8, color: 'rgba(142,200,208,0.4)', offsetY: 4 })
      .onClick(() => { this.dialogController.open(); })
    }
    .width('100%').height('100%')
  }
}
