import { Goal } from '../model/Goal';
import { Task } from '../model/Task';
import { SQLiteDatabase } from '../model/SQLiteDatabase';
import { router, TextDecorationType, ProgressType } from '@kit.ArkUI';
import common from '@ohos.app.ability.common';

class TaskParams {
  task: string;
  constructor(task: string) {
    this.task = task;
  }
}

class RouteOptions implements router.RouterOptions {
  url: string;
  params?: { [key: string]: Object };
  constructor(url: string, params?: { [key: string]: Object }) {
    this.url = url;
    this.params = params;
  }
}

@Entry
@Component
struct GoalDetail {
  @State goal: Goal = new Goal('', '', '周目标', '');
  @State tasks: Task[] = [];
  private db: SQLiteDatabase = SQLiteDatabase.getInstance();

  aboutToAppear() {
    const params = this.getUIContext().getRouter().getParams() as { [key: string]: Object };
    if (params && params.goal) {
      this.goal = JSON.parse(params.goal as string) as Goal;
    }
    this.initData();
  }

  async initData() {
    await this.db.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
    await this.loadTasks();
  }

  async loadTasks() {
    if (this.goal.id) {
      await this.db.updateGoalProgress(this.goal.id);
      const goal = await this.db.getGoalById(this.goal.id);
      if (goal) {
        this.goal = goal;
      }
      this.tasks = await this.db.getTasksByGoalId(this.goal.id);
    }
  }

  getDaysLeft(): number {
    const deadline = new Date(this.goal.deadline);
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    deadline.setHours(0, 0, 0, 0);
    const diff = deadline.getTime() - today.getTime();
    return Math.ceil(diff / (1000 * 60 * 60 * 24));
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

  formatDate(dateStr: string): string {
    const parts = dateStr.split('-');
    if (parts.length === 3) {
      return `${parts[0]}年${parseInt(parts[1])}月${parseInt(parts[2])}日`;
    }
    return dateStr;
  }

  async toggleTask(task: Task) {
    task.isCompleted = !task.isCompleted;
    task.updatedAt = new Date().toISOString();
    await this.db.updateTask(task);
    await this.loadTasks();
  }

  viewTaskDetail(task: Task) {
    let params = new TaskParams(JSON.stringify(task));
    let options = new RouteOptions('pages/Detail', params);
    this.getUIContext().getRouter().pushUrl(options);
  }

  build() {
    Column() {
      // Header
      Row() {
        Text('‹')
          .fontSize(24).fontColor('#555555').padding(8)
          .onClick(() => this.getUIContext().getRouter().back())

        Text('目标详情')
          .fontSize(18).fontWeight(FontWeight.Medium).fontColor('#333333')
          .layoutWeight(1).textAlign(TextAlign.Center)

        Text('    ').fontSize(24).padding(8) // 占位保持标题居中
      }
      .width('100%').height(56).padding({left: 16, right: 16})

      Scroll() {
        Column() {
          // Goal Info Card
          Column() {
            Text(this.goal.title)
              .fontSize(22).fontWeight(FontWeight.Bold).fontColor('#333333')
              .width('100%')
              .decoration({ type: this.goal.isCompleted ? TextDecorationType.LineThrough : TextDecorationType.None })

            Row() {
              Text(this.goal.timeFrame)
                .fontSize(12).fontColor('#333333')
                .backgroundColor(this.getCategoryColor(this.goal.timeFrame))
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .borderRadius(8).margin({ right: 8 })

              Text(`截止: ${this.formatDate(this.goal.deadline)}`)
                .fontSize(12).fontColor('#555555')

              Text(this.goal.isCompleted ? '已完成' : (this.getDaysLeft() >= 0 ? `剩 ${this.getDaysLeft()} 天` : '已过期'))
                .fontSize(12)
                .fontColor(this.goal.isCompleted ? '#81C784' : (this.getDaysLeft() >= 0 ? '#FFA726' : '#FF6B6B'))
                .margin({ left: 8 })
            }.margin({ top: 8 })

            // Progress
            Column() {
              Row() {
                Text(`进度: ${this.goal.completedTasks}/${this.goal.totalTasks}`)
                  .fontSize(13).fontColor('#555555')
                Text(`${this.goal.progress}%`)
                  .fontSize(16).fontColor('#8EC8D0').fontWeight(FontWeight.Bold)
              }.width('100%').justifyContent(FlexAlign.SpaceBetween).margin({ bottom: 6 })

              Progress({ value: this.goal.progress, total: 100, type: ProgressType.Linear })
                .width('100%')
                .height(8)
                .color('#8EC8D0')
                .backgroundColor('#F0F0F0')
                .borderRadius(4)
            }
            .width('100%')
            .margin({ top: 16 })
          }
          .width('100%')
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(20)
          .margin({ bottom: 16 })

          // Tasks List
          Column() {
            Text(`关联任务 (${this.tasks.length})`)
              .fontSize(16).fontColor('#333333').fontWeight(FontWeight.Medium)
              .width('100%').margin({ bottom: 12 })

            if (this.tasks.length === 0) {
              Column() {
                Text('暂无关联任务')
                  .fontSize(14).fontColor('#999999')
                Text('在添加任务时选择此目标即可关联')
                  .fontSize(12).fontColor('#999999').margin({ top: 4 })
              }.width('100%').alignItems(HorizontalAlign.Center).padding({ top: 24, bottom: 24 })
            } else {
              ForEach(this.tasks, (task: Task) => {
                Row() {
                  Checkbox()
                    .select(task.isCompleted)
                    .selectedColor('#8EC8D0')
                    .onChange((val: boolean) => this.toggleTask(task))
                    .margin({ right: 12 })

                  Column() {
                    Text(task.title)
                      .fontSize(15).fontWeight(FontWeight.Medium)
                      .fontColor(task.isCompleted ? '#BDBDBD' : '#333333')
                      .decoration({ type: task.isCompleted ? TextDecorationType.LineThrough : TextDecorationType.None })

                    Row() {
                      Text(task.date)
                        .fontSize(12).fontColor('#555555')
                      if (task.time) {
                        Text(' · ' + task.time).fontSize(12).fontColor('#555555')
                      }
                    }.margin({ top: 4 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .onClick(() => this.viewTaskDetail(task))
                }
                .width('100%')
                .padding({ top: 12, bottom: 12 })
                .border({ width: { bottom: 1 }, color: { bottom: '#F0F0F0' } })
              }, (task: Task) => task.id + '_' + task.isCompleted)
            }
          }
          .width('100%')
          .padding(20)
          .backgroundColor('#FFFFFF')
          .borderRadius(20)
        }
        .padding({ left: 16, right: 16, bottom: 24 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%').height('100%').backgroundColor('#F5E6D3')
  }
}
