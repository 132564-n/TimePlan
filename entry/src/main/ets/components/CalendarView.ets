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
  @Link tasks: Task[];
  @Link currentMonthDate: Date;
  @State isWeekMode: boolean = true;
  onDateChange: (dateStr: string) => void = () => {};
  onDateDoubleClick: (dateStr: string) => void = () => {};

  getMonthGridDays(): DayItem[] {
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
      let dateStr = `${y}-${(m + 1).toString().padStart(2, '0')}-${d.toString().padStart(2, '0')}`;
      let isSelected = this.selectedDate === dateStr;
      let hasTask = this.tasks.some(t => DateUtil.isTaskOnDate(t, dateStr));
      let isToday = DateUtil.getTodayDateString() === dateStr;

      gridDays.push({ dayStr, dateStr, hasTask, isSelected, isToday });
    }
    return gridDays;
  }

  getWeekDays(): DayItem[] {
    let selected = DateUtil.parseDate(this.selectedDate);
    let dayOfWeek = selected.getDay();
    let weekStart = new Date(selected);
    weekStart.setDate(selected.getDate() - dayOfWeek);

    let weekDays: DayItem[] = [];
    for (let i = 0; i < 7; i++) {
      let d = new Date(weekStart);
      d.setDate(weekStart.getDate() + i);
      let y = d.getFullYear();
      let m = d.getMonth();
      let day = d.getDate();
      let dateStr = `${y}-${(m + 1).toString().padStart(2, '0')}-${day.toString().padStart(2, '0')}`;
      let dayStr = day.toString();
      let isSelected = this.selectedDate === dateStr;
      let hasTask = this.tasks.some(t => DateUtil.isTaskOnDate(t, dateStr));
      let isToday = DateUtil.getTodayDateString() === dateStr;

      weekDays.push({ dayStr, dateStr, hasTask, isSelected, isToday });
    }
    return weekDays;
  }

  build() {
    Column() {
      // Header: Month + arrows + expand/collapse toggle
      Row() {
        Text('<')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#555555')
          .onClick(() => {
            if (this.isWeekMode) {
              // 周视图：前一周
              let d = DateUtil.parseDate(this.selectedDate);
              d.setDate(d.getDate() - 7);
              this.selectedDate = DateUtil.formatDate(d);
              this.currentMonthDate = new Date(d);
            } else {
              // 月视图：前一月
              let d = new Date(this.currentMonthDate.getFullYear(), this.currentMonthDate.getMonth() - 1, 1);
              this.currentMonthDate = d;
            }
          })

        Text(`${this.currentMonthDate.getFullYear()}年${this.currentMonthDate.getMonth() + 1}月`)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .onClick(() => {
            this.isWeekMode = !this.isWeekMode;
          })

        Text('>')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#555555')
          .onClick(() => {
            if (this.isWeekMode) {
              // 周视图：后一周
              let d = DateUtil.parseDate(this.selectedDate);
              d.setDate(d.getDate() + 7);
              this.selectedDate = DateUtil.formatDate(d);
              this.currentMonthDate = new Date(d);
            } else {
              // 月视图：后一月
              let d = new Date(this.currentMonthDate.getFullYear(), this.currentMonthDate.getMonth() + 1, 1);
              this.currentMonthDate = d;
            }
          })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ top: 12, bottom: 8, left: 24, right: 24 })

      // Weekdays header
      Row() {
        ForEach(['日', '一', '二', '三', '四', '五', '六'], (day: string) => {
          Text(day)
            .fontSize(12)
            .fontColor('#888888')
            .textAlign(TextAlign.Center)
            .width('14.28%')
        })
      }.width('100%').padding({ bottom: 4 })

      // Days Grid
      if (this.isWeekMode) {
        this.buildWeekGrid()
      } else {
        this.buildMonthGrid()
      }
    }
    .width('100%')
    .backgroundColor('#FFFFFF')
    .borderRadius(16)
    .padding({ bottom: 8 })
    .gesture(
      PanGesture({ direction: PanDirection.Horizontal })
        .onActionEnd((event: GestureEvent) => {
          if (event && event.offsetX !== undefined) {
            if (this.isWeekMode) {
              let d = DateUtil.parseDate(this.selectedDate);
              if (event.offsetX > 50) {
                d.setDate(d.getDate() - 7);
              } else if (event.offsetX < -50) {
                d.setDate(d.getDate() + 7);
              }
              this.selectedDate = DateUtil.formatDate(d);
              this.currentMonthDate = new Date(d);
            } else {
              if (event.offsetX > 50) {
                let d = new Date(this.currentMonthDate.getFullYear(), this.currentMonthDate.getMonth() - 1, 1);
                this.currentMonthDate = d;
              } else if (event.offsetX < -50) {
                let d = new Date(this.currentMonthDate.getFullYear(), this.currentMonthDate.getMonth() + 1, 1);
                this.currentMonthDate = d;
              }
            }
          }
        })
    )
  }

  @Builder
  buildWeekGrid() {
    Row() {
      ForEach(this.getWeekDays(), (item: DayItem) => {
        Column() {
          Text(item.dayStr)
            .fontSize(16)
            .fontWeight(item.isSelected ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(item.isSelected ? '#FFFFFF' : (item.isToday ? '#8EC8D0' : '#333333'))

          if (item.hasTask) {
            Circle({ width: 4, height: 4 })
              .fill(item.isSelected ? '#FFFFFF' : '#8EC8D0')
              .margin({ top: 3 })
          }
        }
        .width(40)
        .height(40)
        .justifyContent(FlexAlign.Center)
        .backgroundColor(item.isSelected ? '#8EC8D0' : 'transparent')
        .borderRadius(20)
        .onClick(() => {
          if (item.isSelected) {
            this.onDateDoubleClick(item.dateStr);
          } else {
            this.onDateChange(item.dateStr);
          }
        })
        .layoutWeight(1)
      })
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  buildMonthGrid() {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
      ForEach(this.getMonthGridDays(), (item: DayItem) => {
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
