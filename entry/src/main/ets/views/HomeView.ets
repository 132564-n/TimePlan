import { Task, TimeBlock } from '../model/Task';
import { Category } from '../model/Category';
import { SQLiteDatabase } from '../model/SQLiteDatabase';
import { DateUtil } from '../utils/DateUtil';
import { QuoteUtil } from '../utils/QuoteUtil';
import { CalendarView } from '../components/CalendarView';
import { TaskItem } from '../components/TaskItem';
import { QuickAdd } from '../components/QuickAdd';
import { TimelineView } from '../components/TimelineView';
import common from '@ohos.app.ability.common';
import { router } from '@kit.ArkUI';

class TaskParams {
  task: string;
  constructor(task: string) {
    this.task = task;
  }
}

class RouteOptions implements router.RouterOptions {
  url: string;
  params?: Object;
  constructor(url: string, params?: Object) {
    this.url = url;
    this.params = params;
  }
}

@Component
export struct HomeView {
  @Prop @Watch('onRefreshToggle') refreshFlag: boolean;
  @State selectedDate: string = DateUtil.getTodayDateString();
  @State currentMonthDate: Date = new Date();
  @State tasks: Task[] = [];
  @State categories: Category[] = [];
  @State viewMode: 'list' | 'quadrant' | 'timeline' = 'list';
  @State morningExpanded: boolean = true;
  @State afternoonExpanded: boolean = true;
  @State eveningExpanded: boolean = true;
  private db: SQLiteDatabase = SQLiteDatabase.getInstance();

  dialogController: CustomDialogController = new CustomDialogController({
    builder: QuickAdd({
      initialDateStr: $selectedDate,
      categories: $categories,
      onAdd: async (task: Task) => { await this.onAddTask(task); }
    }),
    alignment: DialogAlignment.Bottom,
    customStyle: true,
    offset: { dx: 0, dy: -20 }
  });

  async aboutToAppear() {
    await this.db.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
    await this.loadCategories();
    await this.loadTasks();
    this.initDefaultExpanded();
  }

  onRefreshToggle() {
    this.loadTasks();
    this.loadCategories();
  }

  onPageShow() {
    this.loadTasks();
    this.loadCategories();
  }

  async loadTasks() {
    let allTasks = await this.db.getTasks();
    this.tasks = allTasks;
  }

  async loadCategories() {
    let allCategories = await this.db.getCategories();
    this.categories = allCategories;
  }

  getTasksForDate(dateStr: string): Task[] {
    return this.tasks.filter(t => DateUtil.isTaskOnDate(t, dateStr)).sort((a, b) => {
      let aTime = (a.timeBlocks && a.timeBlocks.length > 0) ? a.timeBlocks[0].startTime : a.time;
      let bTime = (b.timeBlocks && b.timeBlocks.length > 0) ? b.timeBlocks[0].startTime : b.time;
      return aTime.localeCompare(bTime);
    });
  }

  getTasksByPriority(tasks: Task[], priority: 'high' | 'medium' | 'low'): Task[] {
    return tasks.filter(t => t.priority === priority);
  }

  getCompletedCount(dateStr: string): number {
    let dayTasks = this.getTasksForDate(dateStr);
    let count = 0;
    for (const t of dayTasks) {
      if (t.repeat === 'none') {
        if (t.isCompleted) count++;
      } else {
        if (t.completedDates && t.completedDates.includes(dateStr)) count++;
      }
    }
    return count;
  }

  getTotalCount(dateStr: string): number {
    return this.getTasksForDate(dateStr).length;
  }

  getTasksByPeriod(tasks: Task[], period: 'morning' | 'afternoon' | 'evening'): Task[] {
    return tasks.filter(t => {
      let timeStr = (t.timeBlocks && t.timeBlocks.length > 0) ? t.timeBlocks[0].startTime : t.time;
      let hour = parseInt(timeStr.split(':')[0] || '0');
      if (period === 'morning') return hour < 12;
      if (period === 'afternoon') return hour >= 12 && hour < 18;
      return hour >= 18;
    });
  }

  getPeriodLabel(period: 'morning' | 'afternoon' | 'evening'): string {
    switch (period) {
      case 'morning': return '上午';
      case 'afternoon': return '下午';
      case 'evening': return '晚上';
      default: return '';
    }
  }

  getPeriodIcon(period: 'morning' | 'afternoon' | 'evening'): string {
    switch (period) {
      case 'morning': return '☀️';
      case 'afternoon': return '🌤';
      case 'evening': return '🌙';
      default: return '';
    }
  }

  initDefaultExpanded() {
    let now = new Date();
    let hour = now.getHours();
    this.morningExpanded = hour < 12;
    this.afternoonExpanded = hour >= 12 && hour < 18;
    this.eveningExpanded = hour >= 18;
  }

  navigateToDetail(task: Task) {
    let taskStr = JSON.stringify(task);
    let params = new TaskParams(taskStr);
    let options = new RouteOptions('pages/Detail', params);
    this.getUIContext().getRouter().pushUrl(options);
  }

  async onAddTask(task: Task) {
    await this.db.addTask(task);
    await this.loadTasks();
    this.dialogController.close();
    this.getUIContext().getPromptAction().showToast({
      message: QuoteUtil.getRandomQuote(),
      duration: 3000,
      bottom: 80
    });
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
        Row() {
          Column() {
            Text('时屿')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333333')
            Text('Time Isle')
              .fontSize(14)
              .fontColor('#555555')
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)

          Blank()

          Row() {
            Text(this.viewMode === 'list' ? '📋' : (this.viewMode === 'quadrant' ? '🎯' : '📊'))
              .fontSize(20)
              .padding(8)
              .backgroundColor('#FFFFFF')
              .borderRadius(12)
              .onClick(() => {
                if (this.viewMode === 'list') {
                  this.viewMode = 'quadrant';
                } else if (this.viewMode === 'quadrant') {
                  this.viewMode = 'timeline';
                } else {
                  this.viewMode = 'list';
                }
              })
          }
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 16, bottom: 16 })
        .alignItems(VerticalAlign.Bottom)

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
        .margin({ left: 16, right: 16, bottom: 8 })

        // 完成统计条
        Row() {
          Text(`今日完成 ${this.getCompletedCount(this.selectedDate)}/${this.getTotalCount(this.selectedDate)}`)
            .fontSize(13)
            .fontColor('#555555')
            .margin({ right: 8 })

          // 进度条
          Stack({ alignContent: Alignment.Start }) {
            // 背景
            Column()
              .width('100%')
              .height(6)
              .backgroundColor('#E0E0E0')
              .borderRadius(3)
            // 进度
            Column()
              .width(this.getTotalCount(this.selectedDate) > 0
                ? `${(this.getCompletedCount(this.selectedDate) / this.getTotalCount(this.selectedDate)) * 100}%`
                : '0%')
              .height(6)
              .backgroundColor('#8EC8D0')
              .borderRadius(3)
          }
          .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 4, bottom: 12 })

        if (this.viewMode === 'list') {
          this.TaskListView()
        } else if (this.viewMode === 'quadrant') {
          this.QuadrantView()
        } else {
          TimelineView({
            tasks: this.getTasksForDate(this.selectedDate),
            categories: this.categories,
            selectedDate: this.selectedDate,
            onTaskClick: (task: Task) => {
              this.navigateToDetail(task);
            },
            onToggleComplete: (task: Task) => {
              let updatedTask = new Task(
                task.id, task.title, task.date, task.time, task.categoryId,
                task.priority, !task.isCompleted, task.repeat, task.remark,
                task.timeBlocks ? [...task.timeBlocks] : [],
                task.completedDates ? [...task.completedDates] : [],
                task.endDate, task.goalId, task.reminderType,
                task.reminderAdvanceTime,
                task.createdAt, task.updatedAt
              );
              this.onUpdateTask(updatedTask);
            },
            onTimeChange: (task: Task, newStartTime: string, newEndTime: string) => {
              this.handleTimeChange(task, newStartTime, newEndTime);
            }
          })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5E6D3')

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
      .backgroundColor('#8EC8D0')
      .margin({ right: 24, bottom: 64 })
      .shadow({ radius: 8, color: 'rgba(142,200,208,0.4)', offsetY: 4 })
      .onClick(() => {
        this.dialogController.open();
      })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  SwipeActionBuilder(task: Task) {
    Row() {
      Button('编辑')
        .type(ButtonType.Normal)
        .height('100%')
        .backgroundColor('#8EC8D0')
        .fontColor('#FFFFFF')
        .fontSize(14)
        .borderRadius(0)
        .onClick(() => {
          this.navigateToDetail(task);
        })

      Button('删除')
        .type(ButtonType.Normal)
        .height('100%')
        .backgroundColor('#FF6B6B')
        .fontColor('#FFFFFF')
        .fontSize(14)
        .borderRadius(0)
        .onClick(() => {
          this.onDeleteTask(task);
        })
    }
    .height('100%')
  }

  @Builder
  TaskItemRow(item: Task) {
    TaskItem({
      task: item,
      selectedDate: this.selectedDate,
      categories: this.categories,
      onCheckChange: (t: Task, isCompleted: boolean, date: string) => {
        let updatedTask = new Task(
          t.id, t.title, t.date, t.time, t.categoryId,
          t.priority, t.isCompleted, t.repeat, t.remark,
          t.timeBlocks ? [...t.timeBlocks] : [],
          t.completedDates ? [...t.completedDates] : [],
          t.endDate, t.goalId, t.reminderType,
          t.reminderAdvanceTime,
          t.createdAt, t.updatedAt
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
      },
      onEdit: (t: Task) => {
        this.navigateToDetail(t);
      }
    })
  }

  @Builder
  PeriodHeader(period: 'morning' | 'afternoon' | 'evening', count: number, isExpanded: boolean) {
    Row() {
      Text(this.getPeriodIcon(period))
        .fontSize(16)
        .margin({ right: 6 })
      Text(this.getPeriodLabel(period))
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor('#555555')
      Text(`${count}`)
        .fontSize(12)
        .fontColor('#888888')
        .margin({ left: 6 })
      Blank()
      Text(isExpanded ? '▾' : '▸')
        .fontSize(14)
        .fontColor('#888888')
    }
    .width('100%')
    .padding({ left: 4, top: 8, bottom: 8 })
    .onClick(() => {
      if (period === 'morning') {
        this.morningExpanded = !this.morningExpanded;
      } else if (period === 'afternoon') {
        this.afternoonExpanded = !this.afternoonExpanded;
      } else {
        this.eveningExpanded = !this.eveningExpanded;
      }
    })
  }

  @Builder
  PeriodGroupContent(period: 'morning' | 'afternoon' | 'evening') {
    ForEach(this.getTasksByPeriod(this.getTasksForDate(this.selectedDate), period), (item: Task) => {
      ListItem() {
        this.TaskItemRow(item)
      }
      .swipeAction({
        end: {
          builder: () => {
            this.SwipeActionBuilder(item);
          }
        }
      })
    }, (item: Task) => item.id + '_' + this.selectedDate + '_' + item.isCompleted + '_' + item.title + '_' + item.time + '_' + item.categoryId + '_' + (item.completedDates ? item.completedDates.join(',') : ''))
  }

  @Builder
  TaskListView() {
    List({ space: 8 }) {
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
        // 上午
        if (this.getTasksByPeriod(this.getTasksForDate(this.selectedDate), 'morning').length > 0) {
          ListItem() {
            this.PeriodHeader('morning', this.getTasksByPeriod(this.getTasksForDate(this.selectedDate), 'morning').length, this.morningExpanded)
          }
          if (this.morningExpanded) {
            this.PeriodGroupContent('morning')
          }
        }

        // 下午
        if (this.getTasksByPeriod(this.getTasksForDate(this.selectedDate), 'afternoon').length > 0) {
          ListItem() {
            this.PeriodHeader('afternoon', this.getTasksByPeriod(this.getTasksForDate(this.selectedDate), 'afternoon').length, this.afternoonExpanded)
          }
          if (this.afternoonExpanded) {
            this.PeriodGroupContent('afternoon')
          }
        }

        // 晚上
        if (this.getTasksByPeriod(this.getTasksForDate(this.selectedDate), 'evening').length > 0) {
          ListItem() {
            this.PeriodHeader('evening', this.getTasksByPeriod(this.getTasksForDate(this.selectedDate), 'evening').length, this.eveningExpanded)
          }
          if (this.eveningExpanded) {
            this.PeriodGroupContent('evening')
          }
        }

        ListItem() {
          Row().height(80).width('100%')
        }
      }
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 16, right: 16 })
  }

  @Builder
  QuadrantView() {
    Column() {
      Row() {
        Column() {
          Text('重要紧急')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FF6B6B')
            .margin({ bottom: 8 })

          List() {
            ForEach(this.getTasksByPriority(this.getTasksForDate(this.selectedDate), 'high'), (item: Task) => {
              ListItem() {
                TaskItem({
                  task: item,
                  selectedDate: this.selectedDate,
                  categories: this.categories,
                  onCheckChange: (t: Task, isCompleted: boolean, date: string) => {
                    this.handleTaskCheck(t, isCompleted, date);
                  },
                  onDelete: (t: Task) => {
                    this.onDeleteTask(t);
                  },
                  onEdit: (t: Task) => {
                    this.navigateToDetail(t);
                  }
                })
              }
              .gesture(
                LongPressGesture()
                  .onAction(() => {
                    this.showPriorityMenu(item);
                  })
              )
            }, (item: Task) => 'q1_' + item.id)
          }
          .layoutWeight(1)
        }
        .layoutWeight(1)
        .backgroundColor('#FFF5F5')
        .borderRadius(12)
        .padding(12)
        .margin({ right: 6 })

        Column() {
          Text('重要不紧急')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFD93D')
            .margin({ bottom: 8 })

          List() {
            ForEach(this.getTasksByPriority(this.getTasksForDate(this.selectedDate), 'medium'), (item: Task) => {
              ListItem() {
                TaskItem({
                  task: item,
                  selectedDate: this.selectedDate,
                  categories: this.categories,
                  onCheckChange: (t: Task, isCompleted: boolean, date: string) => {
                    this.handleTaskCheck(t, isCompleted, date);
                  },
                  onDelete: (t: Task) => {
                    this.onDeleteTask(t);
                  },
                  onEdit: (t: Task) => {
                    this.navigateToDetail(t);
                  }
                })
              }
              .gesture(
                LongPressGesture()
                  .onAction(() => {
                    this.showPriorityMenu(item);
                  })
              )
            }, (item: Task) => 'q2_' + item.id)
          }
          .layoutWeight(1)
        }
        .layoutWeight(1)
        .backgroundColor('#FFFEF5')
        .borderRadius(12)
        .padding(12)
        .margin({ left: 6 })
      }
      .layoutWeight(1)
      .margin({ bottom: 12 })

      Row() {
        Column() {
          Text('紧急不重要')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#4ECDC4')
            .margin({ bottom: 8 })

          List() {
            ForEach(this.getTasksByPriority(this.getTasksForDate(this.selectedDate), 'low'), (item: Task) => {
              ListItem() {
                TaskItem({
                  task: item,
                  selectedDate: this.selectedDate,
                  categories: this.categories,
                  onCheckChange: (t: Task, isCompleted: boolean, date: string) => {
                    this.handleTaskCheck(t, isCompleted, date);
                  },
                  onDelete: (t: Task) => {
                    this.onDeleteTask(t);
                  },
                  onEdit: (t: Task) => {
                    this.navigateToDetail(t);
                  }
                })
              }
              .gesture(
                LongPressGesture()
                  .onAction(() => {
                    this.showPriorityMenu(item);
                  })
              )
            }, (item: Task) => 'q3_' + item.id)
          }
          .layoutWeight(1)
        }
        .layoutWeight(1)
        .backgroundColor('#F5FFFE')
        .borderRadius(12)
        .padding(12)
        .margin({ right: 6 })

        Column() {
          Text('不重要不紧急')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor('#95E1D3')
            .margin({ bottom: 8 })

          List() {
            ListItem() {
              Text('暂无任务')
                .fontSize(12)
                .fontColor('#AAAAAA')
            }
          }
          .layoutWeight(1)
        }
        .layoutWeight(1)
        .backgroundColor('#F5FFFA')
        .borderRadius(12)
        .padding(12)
        .margin({ left: 6 })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .layoutWeight(1)
    .padding({ left: 16, right: 16, bottom: 16 })
  }

  showPriorityMenu(task: Task) {
    this.getUIContext().getPromptAction().showDialog({
      title: '调整优先级',
      message: `「${task.title}」移动到：`,
      buttons: [
        { text: '高（重要紧急）', color: '#FF6B6B' },
        { text: '中（重要不紧急）', color: '#FFD93D' },
        { text: '低（紧急不重要）', color: '#4ECDC4' },
        { text: '取消', color: '#888888' }
      ]
    }).then((result) => {
      if (result.index === 0) {
        this.changePriority(task, 'high');
      } else if (result.index === 1) {
        this.changePriority(task, 'medium');
      } else if (result.index === 2) {
        this.changePriority(task, 'low');
      }
    });
  }

  async changePriority(task: Task, priority: 'high' | 'medium' | 'low') {
    if (task.priority === priority) return;
    let updatedTask = new Task(
      task.id, task.title, task.date, task.time, task.categoryId,
      priority, task.isCompleted, task.repeat, task.remark,
      task.timeBlocks ? [...task.timeBlocks] : [],
      task.completedDates ? [...task.completedDates] : [],
      task.endDate, task.goalId, task.reminderType,
      task.reminderAdvanceTime,
      task.createdAt, Date.now().toString()
    );
    await this.onUpdateTask(updatedTask);
    this.getUIContext().getPromptAction().showToast({
      message: '已调整优先级',
      duration: 2000,
      bottom: 80
    });
  }

  async handleTimeChange(task: Task, newStartTime: string, newEndTime: string) {
    let updatedTask = new Task(
      task.id, task.title, task.date, newStartTime, task.categoryId,
      task.priority, task.isCompleted, task.repeat, task.remark,
      task.timeBlocks ? [...task.timeBlocks] : [],
      task.completedDates ? [...task.completedDates] : [],
      task.endDate, task.goalId, task.reminderType,
      task.reminderAdvanceTime,
      task.createdAt, Date.now().toString()
    );

    // 更新第一个 TimeBlock 的时间
    if (updatedTask.timeBlocks && updatedTask.timeBlocks.length > 0) {
      updatedTask.timeBlocks[0] = new TimeBlock(newStartTime, newEndTime);
    }

    await this.onUpdateTask(updatedTask);
    this.getUIContext().getPromptAction().showToast({
      message: '时间已调整为 ' + newStartTime + ' - ' + newEndTime,
      duration: 2000,
      bottom: 80
    });
  }

  handleTaskCheck(t: Task, isCompleted: boolean, date: string): void {
    let updatedTask = new Task(
      t.id, t.title, t.date, t.time, t.categoryId,
      t.priority, t.isCompleted, t.repeat, t.remark,
      t.timeBlocks ? [...t.timeBlocks] : [],
      t.completedDates ? [...t.completedDates] : [],
      t.endDate, t.goalId, t.reminderType,
      t.reminderAdvanceTime,
      t.createdAt, t.updatedAt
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
  }
}
