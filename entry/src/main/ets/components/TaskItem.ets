import { Task } from '../model/Task';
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
export struct TaskItem {
  @ObjectLink task: Task;
  @Prop selectedDate: string;
  onCheckChange: (task: Task, isCompleted: boolean, date: string) => void = () => {};
  onDelete: (task: Task) => void = () => {};

  getCategoryColor(category: string): string {
    switch (category) {
      case '学习': return '#A0C4FF'; // Blueish
      case '工作': return '#FFADAD'; // Orange/Reddish
      case '生活': return '#FFD6A5'; // Pink/Yellowish
      case '灵感': return '#FDFFB6'; // Yellow
      default: return '#E0E0E0';
    }
  }

  checkIsCompleted(task: Task, date: string): boolean {
    if (task.repeat === 'none') return task.isCompleted;
    if (!task.completedDates) return false;
    return task.completedDates.includes(date);
  }

  build() {
    Row() {
      // Checkbox
      Checkbox({ name: 'checkbox1', group: 'checkboxGroup' })
        .select(this.checkIsCompleted(this.task, this.selectedDate))
        .selectedColor('#8EC8D0')
        .onChange((value: boolean) => {
          if (value === this.checkIsCompleted(this.task, this.selectedDate)) {
            return;
          }
          this.onCheckChange(this.task, value, this.selectedDate);
        })
        .margin({ right: 12 })

      // Content
      Column() {
        Text(this.task.title)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.checkIsCompleted(this.task, this.selectedDate) ? '#BDBDBD' : '#333333')
          .decoration({ type: this.checkIsCompleted(this.task, this.selectedDate) ? TextDecorationType.LineThrough : TextDecorationType.None })
        
        Row() {
          if (this.task.timeBlocks && this.task.timeBlocks.length > 0) {
            Text(this.task.timeBlocks.map(b => `${b.startTime}-${b.endTime}`).join(' | '))
              .fontSize(12)
              .fontColor('#555555')
              .margin({ right: 8 })
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .maxLines(1)
              .layoutWeight(1)
          } else {
            Text(this.task.time)
              .fontSize(12)
              .fontColor('#555555')
              .margin({ right: 8 })
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .maxLines(1)
              .layoutWeight(1)
          }

          Row() {
            if (this.task.reminderType === 'alarm') {
              Text('⏰')
                .fontSize(12)
                .margin({ right: 6 })
            }
            Text(this.task.category)
              .fontSize(10)
              .fontColor('#333333')
              .backgroundColor(this.getCategoryColor(this.task.category))
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(8)
              
            if (this.task.repeat !== 'none') {
              Text('循环')
                .fontSize(10)
                .fontColor('#555555')
                .backgroundColor('#F5F5F5')
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .borderRadius(8)
                .margin({ left: 4 })
            }
          }.flexShrink(0)
        }
        .width('100%')
        .margin({ top: 6 })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .onClick(() => {
        let params = new TaskParams(JSON.stringify(this.task));
        let options = new RouteOptions('pages/Detail', params);
        this.getUIContext().getRouter().pushUrl(options);
      })

      // Delete icon or other action
      Text('删除')
        .fontSize(12)
        .fontColor('#FF8A8A')
        .padding(8)
        .onClick(() => {
          this.onDelete(this.task);
        })
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#FFFFFF')
    .borderRadius(12)
    .margin({ bottom: 12 })
    .shadow({ radius: 8, color: 'rgba(0,0,0,0.05)', offsetY: 4 })
  }
}
