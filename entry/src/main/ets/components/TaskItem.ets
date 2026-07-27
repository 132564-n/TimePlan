import { Task } from '../model/Task';
import { Category } from '../model/Category';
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
  @Prop categories: Category[];
  onCheckChange: (task: Task, isCompleted: boolean, date: string) => void = () => {};
  onDelete: (task: Task) => void = () => {};
  onEdit: (task: Task) => void = () => {};

  @State checkboxScale: number = 1.0;

  getCategoryById(categoryId: string): Category | undefined {
    for (const cat of this.categories) {
      if (cat.id === categoryId) {
        return cat;
      }
    }
    return undefined;
  }

  getCategoryName(categoryId: string): string {
    const cat = this.getCategoryById(categoryId);
    return cat ? cat.name : '其他';
  }

  getCategoryColor(categoryId: string): string {
    const cat = this.getCategoryById(categoryId);
    return cat ? cat.color : '#E0E0E0';
  }

  getCategoryIcon(categoryId: string): string {
    const cat = this.getCategoryById(categoryId);
    return cat ? cat.icon : '📋';
  }

  getPriorityText(priority: string): string {
    switch (priority) {
      case 'high': return '高';
      case 'medium': return '中';
      case 'low': return '低';
      default: return '';
    }
  }

  getPriorityColor(priority: string): string {
    switch (priority) {
      case 'high': return '#FF6B6B';
      case 'medium': return '#FFD93D';
      case 'low': return '#6BCB77';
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
      // 打勾动画：缩放效果
      Column() {
        Checkbox({ name: 'checkbox1', group: 'checkboxGroup' })
          .select(this.checkIsCompleted(this.task, this.selectedDate))
          .selectedColor('#8EC8D0')
          .scale({ x: this.checkboxScale, y: this.checkboxScale })
          .onChange((value: boolean) => {
            if (value === this.checkIsCompleted(this.task, this.selectedDate)) {
              return;
            }
            // 打勾动画：先放大再缩回
            animateTo({ duration: 150, curve: Curve.EaseOut }, () => {
              this.checkboxScale = 1.3;
            });
            setTimeout(() => {
              animateTo({ duration: 150, curve: Curve.EaseIn }, () => {
                this.checkboxScale = 1.0;
              });
            }, 150);
            this.onCheckChange(this.task, value, this.selectedDate);
          })
      }
      .width(32)
      .height(32)
      .justifyContent(FlexAlign.Center)
      .margin({ right: 12 })

      Column() {
        Row() {
          Text(this.task.title)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.checkIsCompleted(this.task, this.selectedDate) ? '#BDBDBD' : '#333333')
            .decoration({ type: this.checkIsCompleted(this.task, this.selectedDate) ? TextDecorationType.LineThrough : TextDecorationType.None })
            .layoutWeight(1)

          if (this.task.priority) {
            Text(this.getPriorityText(this.task.priority))
              .fontSize(10)
              .fontColor('#FFFFFF')
              .backgroundColor(this.getPriorityColor(this.task.priority))
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(8)
          }
        }
        .width('100%')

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

            if (this.categories.length > 0) {
              Text(`${this.getCategoryIcon(this.task.categoryId)} ${this.getCategoryName(this.task.categoryId)}`)
                .fontSize(10)
                .fontColor('#333333')
                .backgroundColor(this.getCategoryColor(this.task.categoryId))
                .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                .borderRadius(8)
            }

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
        this.onEdit(this.task);
      })
    }
    .width('100%')
    .padding(12)
    .backgroundColor('#FFFFFF')
    .borderRadius(10)
    .margin({ bottom: 8 })
    .shadow({ radius: 4, color: 'rgba(0,0,0,0.04)', offsetY: 2 })
  }
}
