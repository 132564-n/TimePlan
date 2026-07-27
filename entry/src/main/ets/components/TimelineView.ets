import { Task, TimeBlock } from '../model/Task';
import { Category } from '../model/Category';
import { TimelineUtils, TimeRange, TaskPosition } from '../utils/TimelineUtils';

interface TimelineItem {
  task: Task;
  block: TimeBlock;
  position: TaskPosition;
  durationText: string;
  hasConflict: boolean;
  columnIndex: number;
  columnCount: number;
}

@Component
export struct TimelineView {
  @Prop tasks: Task[] = [];
  @Prop categories: Category[] = [];
  @Prop selectedDate: string = '';

  private pixelsPerHour: number = 60;

  onTaskClick: (task: Task) => void = () => {};
  onToggleComplete: (task: Task) => void = () => {};
  onTimeChange: (task: Task, newStartTime: string, newEndTime: string) => void = () => {};

  @State editingTask: Task | null = null;
  @State editStartHour: number = 9;
  @State editStartMinute: number = 0;
  @State editEndHour: number = 10;
  @State editEndMinute: number = 0;
  @State showEditDialog: boolean = false;
  @State nowLineTop: number = -1;
  private scroller: Scroller = new Scroller();

  getCategoryById(categoryId: string): Category | null {
    for (let i = 0; i < this.categories.length; i++) {
      if (this.categories[i].id === categoryId) {
        return this.categories[i];
      }
    }
    return null;
  }

  getCategoryColor(categoryId: string): string {
    const cat = this.getCategoryById(categoryId);
    return cat ? cat.color : '#8EC8D0';
  }

  getTimeRange(): TimeRange {
    // 固定显示24小时跨度，用户可滚动查看全天安排
    return { startHour: 0, endHour: 24 };
  }

  getTimelineItems(): TimelineItem[] {
    const range = this.getTimeRange();

    // 第一步：收集所有 block 及其所属 task
    interface RawItem { task: Task; block: TimeBlock; }
    const rawItems: RawItem[] = [];
    for (let i = 0; i < this.tasks.length; i++) {
      const task = this.tasks[i];
      if (task.timeBlocks && task.timeBlocks.length > 0) {
        for (let j = 0; j < task.timeBlocks.length; j++) {
          rawItems.push({ task: task, block: task.timeBlocks[j] });
        }
      } else if (task.time) {
        rawItems.push({ task: task, block: new TimeBlock(task.time, task.time) });
      }
    }

    // 第二步：为每个 block 计算列分配
    // 贪心算法：按开始时间排序，分配不冲突的列
    const sortedIndices: number[] = [];
    for (let i = 0; i < rawItems.length; i++) {
      sortedIndices.push(i);
    }
    sortedIndices.sort((a: number, b: number) => {
      return TimelineUtils.timeToHours(rawItems[a].block.startTime) - TimelineUtils.timeToHours(rawItems[b].block.startTime);
    });

    // columns[i] 存储第 i 列的最后一个 block 的结束时间
    const columnEndTimes: number[] = [];
    const itemColumnIndex: number[] = new Array(rawItems.length);

    for (let si = 0; si < sortedIndices.length; si++) {
      const idx = sortedIndices[si];
      const block = rawItems[idx].block;
      const startH = TimelineUtils.timeToHours(block.startTime);
      const endH = TimelineUtils.timeToHours(block.endTime);

      // 找到第一个可用的列（该列最后一个任务结束时间 <= 当前开始时间）
      let assigned = false;
      for (let c = 0; c < columnEndTimes.length; c++) {
        if (columnEndTimes[c] <= startH) {
          itemColumnIndex[idx] = c;
          columnEndTimes[c] = endH;
          assigned = true;
          break;
        }
      }
      if (!assigned) {
        itemColumnIndex[idx] = columnEndTimes.length;
        columnEndTimes.push(endH);
      }
    }

    // 第三步：为每个 block 计算同组重叠的列数
    // 对于每个 block，找到与之重叠的所有其他 block，取它们中最大的列索引+1作为 columnCount
    const itemColumnCount: number[] = new Array(rawItems.length);
    for (let i = 0; i < rawItems.length; i++) {
      const block1 = rawItems[i].block;
      let maxCol = itemColumnIndex[i];
      for (let j = 0; j < rawItems.length; j++) {
        if (i !== j && TimelineUtils.hasTimeConflict(block1, rawItems[j].block)) {
          if (itemColumnIndex[j] > maxCol) {
            maxCol = itemColumnIndex[j];
          }
        }
      }
      itemColumnCount[i] = maxCol + 1;
    }

    // 第四步：构建最终 items
    const items: TimelineItem[] = [];
    for (let i = 0; i < rawItems.length; i++) {
      const task = rawItems[i].task;
      const block = rawItems[i].block;
      const pos = TimelineUtils.calculateTaskPosition(block, range, this.pixelsPerHour);
      const durationMins = TimelineUtils.getDurationMinutes(block);
      const durationText = TimelineUtils.formatDuration(durationMins);
      const hasConflict = itemColumnCount[i] > 1;

      items.push({
        task: task,
        block: block,
        position: pos,
        durationText: durationText,
        hasConflict: hasConflict,
        columnIndex: itemColumnIndex[i],
        columnCount: itemColumnCount[i]
      });
    }

    return items;
  }

  getItemWidth(columnCount: number): Length {
    if (columnCount <= 1) {
      return '92%';
    }
    // 多列时按百分比平分，留 2% 间距
    const totalPercent = 92;
    const gap = 2;
    const available = totalPercent - gap * (columnCount - 1);
    const widthPercent = available / columnCount;
    return widthPercent + '%';
  }

  getItemX(columnIndex: number, columnCount: number): Length {
    if (columnCount <= 1) {
      return '4%';
    }
    const totalPercent = 92;
    const gap = 2;
    const available = totalPercent - gap * (columnCount - 1);
    const widthPercent = available / columnCount;
    const xPercent = 4 + columnIndex * (widthPercent + gap);
    return xPercent + '%';
  }

  getHourLabels(): number[] {
    const range = this.getTimeRange();
    const labels: number[] = [];
    for (let h = range.startHour; h <= range.endHour; h++) {
      labels.push(h);
    }
    return labels;
  }

  getTotalHeight(): number {
    const range = this.getTimeRange();
    return (range.endHour - range.startHour) * this.pixelsPerHour;
  }

  padZero(n: number): string {
    return n < 10 ? '0' + n.toString() : n.toString();
  }

  formatTime(h: number, m: number): string {
    return this.padZero(h) + ':' + this.padZero(m);
  }

  startEditTask(task: Task) {
    this.editingTask = task;
    let startTime = task.time;
    let endTime = task.time;

    if (task.timeBlocks && task.timeBlocks.length > 0) {
      startTime = task.timeBlocks[0].startTime;
      endTime = task.timeBlocks[0].endTime;
    }

    let sParts = startTime.split(':');
    let eParts = endTime.split(':');
    this.editStartHour = parseInt(sParts[0] || '9');
    this.editStartMinute = parseInt(sParts[1] || '0');
    this.editEndHour = parseInt(eParts[0] || '10');
    this.editEndMinute = parseInt(eParts[1] || '0');
    this.showEditDialog = true;
  }

  confirmEdit() {
    if (!this.editingTask) return;

    let newStart = this.formatTime(this.editStartHour, this.editStartMinute);
    let newEnd = this.formatTime(this.editEndHour, this.editEndMinute);

    // 确保结束时间不早于开始时间
    if (this.editEndHour < this.editStartHour ||
      (this.editEndHour === this.editStartHour && this.editEndMinute < this.editStartMinute)) {
      newEnd = newStart;
    }

    this.onTimeChange(this.editingTask, newStart, newEnd);
    this.showEditDialog = false;
    this.editingTask = null;
  }

  cancelEdit() {
    this.showEditDialog = false;
    this.editingTask = null;
  }

  updateNowLine() {
    let today = new Date();
    let todayStr = today.getFullYear() + '-' +
      (today.getMonth() + 1 < 10 ? '0' + (today.getMonth() + 1) : '' + (today.getMonth() + 1)) + '-' +
      (today.getDate() < 10 ? '0' + today.getDate() : '' + today.getDate());

    if (todayStr !== this.selectedDate) {
      this.nowLineTop = -1;
      return;
    }

    let range = this.getTimeRange();
    let nowHours = today.getHours() + today.getMinutes() / 60;
    if (nowHours < range.startHour || nowHours > range.endHour) {
      this.nowLineTop = -1;
      return;
    }

    this.nowLineTop = (nowHours - range.startHour) * this.pixelsPerHour;
  }

  aboutToAppear() {
    this.updateNowLine();
    // 延迟滚动到当前时间位置
    setTimeout(() => {
      this.scrollToNow();
    }, 100);
  }

  scrollToNow() {
    if (this.nowLineTop < 0) {
      // 非今天或当前时间不在范围内，滚动到第一个任务
      let items = this.getTimelineItems();
      if (items.length > 0) {
        this.scroller.scrollTo({ xOffset: 0, yOffset: Math.max(0, items[0].position.top - 50) });
      }
      return;
    }
    // 滚动到当前时间线，留50px上方空间
    this.scroller.scrollTo({ xOffset: 0, yOffset: Math.max(0, this.nowLineTop - 50) });
  }

  build() {
    Stack() {
      if (this.tasks.length === 0) {
        // 空状态
        Column() {
          Text('🕐')
            .fontSize(48)
            .margin({ bottom: 12 })
          Text('今天还没有时间安排')
            .fontSize(16)
            .fontColor('#999999')
            .margin({ bottom: 4 })
          Text('添加任务后可在此查看时间分布')
            .fontSize(13)
            .fontColor('#BBBBBB')
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else {
        Column() {
          // 时间轴主体 - 支持滚动
          Scroll(this.scroller) {
            Stack() {
              Row() {
                Column() {
                  ForEach(this.getHourLabels(), (hour: number) => {
                    Text(TimelineUtils.formatHour(hour))
                      .fontSize(11)
                      .fontColor('#999999')
                      .height(this.pixelsPerHour)
                      .textAlign(TextAlign.Center)
                  }, (h: number) => h.toString())
                }
                .width(48)
                .alignItems(HorizontalAlign.Center)

                Column()
                  .width('100%')
                  .layoutWeight(1)
                  .position({ x: 48, y: 0 })
              }
              .width('100%')

              Stack({ alignContent: Alignment.TopStart }) {
                // 当前时间线
                if (this.nowLineTop >= 0) {
                  Row() {
                    Circle({ width: 8, height: 8 })
                      .fill('#FF6B6B')
                    Column()
                      .width('100%')
                      .height(2)
                      .backgroundColor('#FF6B6B')
                      .margin({ left: 2 })
                  }
                  .width('100%')
                  .position({ x: 0, y: this.nowLineTop })
                }

                ForEach(this.getTimelineItems(), (item: TimelineItem) => {
                  Row() {
                    Column()
                      .width(4)
                      .height('100%')
                      .backgroundColor(this.getCategoryColor(item.task.categoryId))
                      .borderRadius({ topLeft: 6, bottomLeft: 6 })

                    Column() {
                      Row() {
                        Text(item.task.title)
                          .fontSize(item.columnCount > 2 ? 11 : 13)
                          .fontColor('#333333')
                          .fontWeight(FontWeight.Medium)
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                          .layoutWeight(1)
                      }
                      .width('100%')
                      .margin({ bottom: 2 })

                      if (item.position.height > 40 && item.columnCount <= 2) {
                        Row() {
                          if (item.durationText) {
                            Text(item.durationText)
                              .fontSize(10)
                              .fontColor('#888888')
                              .margin({ right: 6 })
                          }

                          Text(this.getCategoryById(item.task.categoryId)?.icon || '📋')
                            .fontSize(11)
                            .margin({ right: 2 })

                          Text(this.getCategoryById(item.task.categoryId)?.name || '其他')
                            .fontSize(10)
                            .fontColor('#666666')
                        }
                        .width('100%')
                      } else if (item.position.height > 30) {
                        // 窄列只显示时间
                        Text(TimelineUtils.formatTimeRange(item.block))
                          .fontSize(9)
                          .fontColor('#999999')
                          .maxLines(1)
                      }
                    }
                    .layoutWeight(1)
                    .padding({ left: 6, right: 6, top: 4, bottom: 4 })
                  }
                  .width(this.getItemWidth(item.columnCount))
                  .height(item.position.height)
                  .backgroundColor(item.task.isCompleted ? '#F0F0F0' : '#FFFFFF')
                  .borderRadius(6)
                  .border(item.hasConflict && !item.task.isCompleted ? { width: 1, color: '#FF6B6B' } : { width: 0 })
                  .shadow({ radius: 2, color: 'rgba(0,0,0,0.08)', offsetY: 1 })
                  .position({ x: this.getItemX(item.columnIndex, item.columnCount), y: item.position.top })
                  .opacity(item.task.isCompleted ? 0.6 : 1)
                  .onClick(() => {
                    if (this.onTaskClick) {
                      this.onTaskClick(item.task);
                    }
                  })
                  .gesture(
                    LongPressGesture()
                      .onAction(() => {
                        this.startEditTask(item.task);
                      })
                  )
                }, (item: TimelineItem) => item.task.id + '_' + item.block.startTime + '_' + item.block.endTime + '_' + item.columnIndex + '_' + item.columnCount)
              }
              .width('100%')
              .height(this.getTotalHeight())
              .margin({ left: 48 })
            }
            .width('100%')
            .height(this.getTotalHeight())
          }
          .width('100%')
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .align(Alignment.TopStart)
        }
        .width('100%')
        .height('100%')
      }

      // 时间编辑弹窗
      if (this.showEditDialog) {
        Column() {
          Text('调整时间')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#333333')
            .margin({ bottom: 16 })

          if (this.editingTask) {
            Text(this.editingTask.title)
              .fontSize(14)
              .fontColor('#555555')
              .margin({ bottom: 20 })
          }

          // 开始时间
          Row() {
            Text('开始')
              .fontSize(14)
              .fontColor('#333333')
              .width(50)

            Select([
              new SelectOptionItem('00'), new SelectOptionItem('01'), new SelectOptionItem('02'),
              new SelectOptionItem('03'), new SelectOptionItem('04'), new SelectOptionItem('05'),
              new SelectOptionItem('06'), new SelectOptionItem('07'), new SelectOptionItem('08'),
              new SelectOptionItem('09'), new SelectOptionItem('10'), new SelectOptionItem('11'),
              new SelectOptionItem('12'), new SelectOptionItem('13'), new SelectOptionItem('14'),
              new SelectOptionItem('15'), new SelectOptionItem('16'), new SelectOptionItem('17'),
              new SelectOptionItem('18'), new SelectOptionItem('19'), new SelectOptionItem('20'),
              new SelectOptionItem('21'), new SelectOptionItem('22'), new SelectOptionItem('23')
            ])
              .value(this.padZero(this.editStartHour))
              .onSelect((index: number) => {
                this.editStartHour = index;
              })
              .width(70)

            Text(':')
              .fontSize(14)
              .margin({ left: 4, right: 4 })

            Select([
              new SelectOptionItem('00'), new SelectOptionItem('05'), new SelectOptionItem('10'),
              new SelectOptionItem('15'), new SelectOptionItem('20'), new SelectOptionItem('25'),
              new SelectOptionItem('30'), new SelectOptionItem('35'), new SelectOptionItem('40'),
              new SelectOptionItem('45'), new SelectOptionItem('50'), new SelectOptionItem('55')
            ])
              .value(this.padZero(this.editStartMinute))
              .onSelect((index: number) => {
                this.editStartMinute = index * 5;
              })
              .width(70)
          }
          .width('100%')
          .margin({ bottom: 16 })

          // 结束时间
          Row() {
            Text('结束')
              .fontSize(14)
              .fontColor('#333333')
              .width(50)

            Select([
              new SelectOptionItem('00'), new SelectOptionItem('01'), new SelectOptionItem('02'),
              new SelectOptionItem('03'), new SelectOptionItem('04'), new SelectOptionItem('05'),
              new SelectOptionItem('06'), new SelectOptionItem('07'), new SelectOptionItem('08'),
              new SelectOptionItem('09'), new SelectOptionItem('10'), new SelectOptionItem('11'),
              new SelectOptionItem('12'), new SelectOptionItem('13'), new SelectOptionItem('14'),
              new SelectOptionItem('15'), new SelectOptionItem('16'), new SelectOptionItem('17'),
              new SelectOptionItem('18'), new SelectOptionItem('19'), new SelectOptionItem('20'),
              new SelectOptionItem('21'), new SelectOptionItem('22'), new SelectOptionItem('23')
            ])
              .value(this.padZero(this.editEndHour))
              .onSelect((index: number) => {
                this.editEndHour = index;
              })
              .width(70)

            Text(':')
              .fontSize(14)
              .margin({ left: 4, right: 4 })

            Select([
              new SelectOptionItem('00'), new SelectOptionItem('05'), new SelectOptionItem('10'),
              new SelectOptionItem('15'), new SelectOptionItem('20'), new SelectOptionItem('25'),
              new SelectOptionItem('30'), new SelectOptionItem('35'), new SelectOptionItem('40'),
              new SelectOptionItem('45'), new SelectOptionItem('50'), new SelectOptionItem('55')
            ])
              .value(this.padZero(this.editEndMinute))
              .onSelect((index: number) => {
                this.editEndMinute = index * 5;
              })
              .width(70)
          }
          .width('100%')
          .margin({ bottom: 24 })

          // 按钮
          Row() {
            Button('取消')
              .fontSize(14)
              .fontColor('#555555')
              .backgroundColor('#F0F0F0')
              .borderRadius(8)
              .layoutWeight(1)
              .height(40)
              .margin({ right: 8 })
              .onClick(() => {
                this.cancelEdit();
              })

            Button('确认')
              .fontSize(14)
              .fontColor('#FFFFFF')
              .backgroundColor('#8EC8D0')
              .borderRadius(8)
              .layoutWeight(1)
              .height(40)
              .onClick(() => {
                this.confirmEdit();
              })
          }
          .width('100%')
        }
        .width('80%')
        .padding(24)
        .backgroundColor('#FFFFFF')
        .borderRadius(16)
        .shadow({ radius: 16, color: 'rgba(0,0,0,0.15)', offsetY: 4 })
      }
    }
    .width('100%')
    .height('100%')
    .alignContent(this.showEditDialog ? Alignment.Center : Alignment.TopStart)
  }
}

class SelectOptionItem {
  value: string;
  constructor(value: string) {
    this.value = value;
  }
}
