import { DateUtil } from '../utils/DateUtil';
import { Task } from '../model/Task';

interface DayItem {
  dayStr: string;
  dateStr: string;
  hasTask: boolean;
  isSelected: boolean;
  isToday: boolean;
}

@Component
export struct CalendarView {
  @Prop selectedDate: string;
  @Link tasks: Task[]; // List of tasks
  @Link currentMonthDate: Date; // Controls the month currently being viewed
  onDateChange: (dateStr: string) => void = () => {};
  onDateDoubleClick: (dateStr: string) => void = () => {};

  getGridDays(): DayItem[] {
    let y = this.currentMonthDate.getFullYear();
    let m = this.currentMonthDate.getMonth();
    let firstDay = new Date(y, m, 1).getDay();
    let daysInMonth = DateUtil.getDaysInMonth(y, m);
    
    let gridDays: DayItem[] = [];
    for (let i = 0; i < firstDay; i++) {
      gridDays.push({ dayStr: '', dateStr: '', hasTask: false, isSelected: false, isToday: false });
    }
    for (let i = 1; i <= daysInMonth; i++) {
      let dayStr = i.toString();
      let d = parseInt(dayStr);
      let dateStr = `${y}-${(m+1).toString().padStart(2, '0')}-${d.toString().padStart(2, '0')}`;
      let isSelected = this.selectedDate === dateStr;
      let hasTask = this.tasks.some(t => DateUtil.isTaskOnDate(t, dateStr));
      let isToday = DateUtil.getTodayDateString() === dateStr;
      
      gridDays.push({ dayStr, dateStr, hasTask, isSelected, isToday });
    }
    return gridDays;
  }

  build() {
    Column() {
      // Header: Month and Year + arrows
      Row() {
        Text('<')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#555555')
          .onClick(() => {
            let d = new Date(this.currentMonthDate.getFullYear(), this.currentMonthDate.getMonth() - 1, 1);
            this.currentMonthDate = d;
          })
        
        Text(`${this.currentMonthDate.getFullYear()}年${this.currentMonthDate.getMonth() + 1}月`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')

        Text('>')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#555555')
          .onClick(() => {
            let d = new Date(this.currentMonthDate.getFullYear(), this.currentMonthDate.getMonth() + 1, 1);
            this.currentMonthDate = d;
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ top: 12, bottom: 12, left: 24, right: 24 })

      // Weekdays
      Row() {
        ForEach(['日', '一', '二', '三', '四', '五', '六'], (day: string) => {
          Text(day)
            .fontSize(14)
            .fontColor('#555555')
            .textAlign(TextAlign.Center)
            .width('14.28%')
        })
      }.width('100%').padding({ bottom: 8 })

      // Days Grid
      this.buildDaysGrid()
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .padding({ bottom: 16 })
    .gesture(
      PanGesture({ direction: PanDirection.Horizontal })
        .onActionEnd((event: GestureEvent) => {
          if (event && event.offsetX !== undefined) {
            if (event.offsetX > 50) {
              let d = new Date(this.currentMonthDate.getFullYear(), this.currentMonthDate.getMonth() - 1, 1);
              this.currentMonthDate = d;
            } else if (event.offsetX < -50) {
              let d = new Date(this.currentMonthDate.getFullYear(), this.currentMonthDate.getMonth() + 1, 1);
              this.currentMonthDate = d;
            }
          }
        })
    )
  }

  @Builder
  buildDaysGrid() {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
      ForEach(this.getGridDays(), (item: DayItem, index: number) => {
        Column() {
          if (item.dayStr !== '') {
            Column() {
              Text(item.dayStr)
                .fontSize(16)
                .fontWeight(item.isSelected ? FontWeight.Bold : FontWeight.Normal)
                .fontColor(item.isSelected ? '#FFFFFF' : (item.isToday ? '#8EC8D0' : '#333333'))
              
              if (item.hasTask) {
                Circle({ width: 4, height: 4 })
                  .fill(item.isSelected ? '#FFFFFF' : '#8EC8D0')
                  .margin({ top: 4 })
              }
            }
            .width(36)
            .height(36)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(item.isSelected ? '#8EC8D0' : 'transparent')
            .borderRadius(18)
            .onClick(() => {
              if (item.isSelected) {
                this.onDateDoubleClick(item.dateStr);
              } else {
                this.onDateChange(item.dateStr);
              }
            })
          }
        }
        .width('14.28%')
        .height(44)
        .justifyContent(FlexAlign.Center)
      })
    }
    .width('100%')
  }
}
