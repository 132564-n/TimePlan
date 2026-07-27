import { DateUtil, DateItem } from '../utils/DateUtil';

@Component
export struct DateStrip {
  @Link selectedDate: string;
  onDateChange: (dateStr: string) => void = () => {};

  @State days: DateItem[] = [];

  aboutToAppear() {
    this.days = DateUtil.getNext7Days();
  }

  build() {
    List({ space: 8 }) {
      ForEach(this.days, (item: DateItem) => {
        ListItem() {
          Column() {
            Text(item.isToday ? '今天' : item.weekday)
              .fontSize(12)
              .fontColor(item.dateStr === this.selectedDate ? '#FFFFFF' : '#666666')

            Text(item.day.toString())
              .fontSize(18)
              .fontWeight(FontWeight.Medium)
              .fontColor(item.dateStr === this.selectedDate ? '#FFFFFF' : '#333333')
              .margin({ top: 4 })
          }
          .width(48)
          .height(64)
          .justifyContent(FlexAlign.Center)
          .borderRadius(12)
          .backgroundColor(item.dateStr === this.selectedDate ? '#8EC8D0' : '#F5F5F5')
          .onClick(() => {
            this.selectedDate = item.dateStr;
            if (this.onDateChange) {
              this.onDateChange(item.dateStr);
            }
          })
        }
      }, (item: DateItem) => item.dateStr)
    }
    .listDirection(Axis.Horizontal)
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .width('100%')
    .height(64)
  }
}
