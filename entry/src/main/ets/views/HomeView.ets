import { Task } from '../model/Task';
import { Database } from '../model/Database';
import { DateUtil } from '../utils/DateUtil';
import { QuoteUtil } from '../utils/QuoteUtil';
import { CalendarView } from '../components/CalendarView';
import { TaskItem } from '../components/TaskItem';
import { QuickAdd } from '../components/QuickAdd';
import common from '@ohos.app.ability.common';

@Component
export struct HomeView {
  @Prop @Watch('onRefreshToggle') refreshFlag: boolean;
  @State selectedDate: string = DateUtil.getTodayDateString();
  @State currentMonthDate: Date = new Date();
  @State tasks: Task[] = [];
  private db: Database = Database.getInstance();

  dialogController: CustomDialogController = new CustomDialogController({
    builder: QuickAdd({
      initialDateStr: $selectedDate,
      onAdd: (task: Task) => { this.onAddTask(task) }
    }),
    alignment: DialogAlignment.Bottom,
    customStyle: true,
    offset: { dx: 0, dy: -20 }
  });

  async aboutToAppear() {
    await this.db.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
    await this.loadTasks();
  }

  onRefreshToggle() {
    this.loadTasks();
  }

  onPageShow() {
    this.loadTasks();
  }

  async loadTasks() {
    let allTasks = await this.db.getTasks();
    this.tasks = allTasks;
  }

  getTasksForDate(dateStr: string): Task[] {
    return this.tasks.filter(t => DateUtil.isTaskOnDate(t, dateStr)).sort((a, b) => {
      let aTime = (a.timeBlocks && a.timeBlocks.length > 0) ? a.timeBlocks[0].startTime : a.time;
      let bTime = (b.timeBlocks && b.timeBlocks.length > 0) ? b.timeBlocks[0].startTime : b.time;
      return aTime.localeCompare(bTime);
    });
  }

  async onAddTask(task: Task) {
    await this.db.addTask(task);
    await this.loadTasks();
  }

  async onUpdateTask(task: Task) {
    await this.db.updateTask(task);
    await this.loadTasks();
  }

  async onDeleteTask(task: Task) {
    await this.db.deleteTask(task.id);
    await this.loadTasks();
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        // App Header
        Row() {
          Text('时屿')
            .fontSize(24)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
          Text('Time Isle')
            .fontSize(14)
            .fontColor('#555555')
            .margin({ left: 8 })
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 16, bottom: 16 })
        .alignItems(VerticalAlign.Bottom)

        // Calendar
        CalendarView({
          selectedDate: this.selectedDate,
          tasks: $tasks,
          currentMonthDate: $currentMonthDate,
          onDateChange: (dateStr: string) => {
            this.selectedDate = dateStr;
          },
          onDateDoubleClick: (dateStr: string) => {
            this.selectedDate = dateStr;
            this.dialogController.open();
          }
        })
        .margin({ left: 16, right: 16, bottom: 16 })

        // Task List
        List({ space: 12 }) {
          if (this.getTasksForDate(this.selectedDate).length === 0) {
            ListItem() {
              Column() {
                Text('今天还没有计划，要不要给自己一个小奖励？')
                  .fontSize(14)
                  .fontColor('#555555')
                  .margin({ top: 40 })
              }.width('100%').alignItems(HorizontalAlign.Center)
            }
          } else {
            ForEach(this.getTasksForDate(this.selectedDate), (item: Task) => {
              ListItem() {
                TaskItem({
                  task: item,
                  selectedDate: this.selectedDate,
                  onCheckChange: (t: Task, isCompleted: boolean, date: string) => {
                    let updatedTask = new Task(
                      t.id, t.title, t.date, t.time, t.category,
                      t.isCompleted, t.repeat, t.remark,
                      t.timeBlocks ? [...t.timeBlocks] : [],
                      t.completedDates ? [...t.completedDates] : [],
                      t.endDate
                    );

                    if (updatedTask.repeat === 'none') {
                      updatedTask.isCompleted = isCompleted;
                    } else {
                      let newDates = updatedTask.completedDates ? [...updatedTask.completedDates] : [];
                      if (isCompleted) {
                        if (!newDates.includes(date)) {
                          newDates.push(date);
                        }
                      } else {
                        newDates = newDates.filter(d => d !== date);
                      }
                      updatedTask.completedDates = newDates;
                    }
                    this.onUpdateTask(updatedTask);
                    if (isCompleted) {
                      this.getUIContext().getPromptAction().showToast({
                        message: QuoteUtil.getRandomQuote(),
                        duration: 3000,
                        bottom: 80
                      });
                    }
                  },
                  onDelete: (t: Task) => {
                    this.onDeleteTask(t);
                  }
                })
              }
            }, (item: Task) => item.id + '_' + this.selectedDate + '_' + item.isCompleted + '_' + item.title + '_' + item.time + '_' + item.category + '_' + (item.completedDates ? item.completedDates.join(',') : ''))
            
            ListItem() {
              Row().height(80).width('100%')
            }
          }
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ left: 16, right: 16 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5E6D3') // 温暖的杏仁白

      // Quick Add FAB
      Button() {
        Text('+')
          .fontSize(32)
          .fontWeight(FontWeight.Lighter)
          .fontColor('#FFFFFF')
          .textAlign(TextAlign.Center)
      }
      .type(ButtonType.Circle)
      .width(56)
      .height(56)
      .backgroundColor('#8EC8D0') // 海盐蓝
      .margin({ right: 24, bottom: 64 })
      .shadow({ radius: 8, color: 'rgba(142,200,208,0.4)', offsetY: 4 })
      .onClick(() => {
        this.dialogController.open();
      })
    }
    .width('100%')
    .height('100%')
  }
}
