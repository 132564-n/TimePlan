@Component
export struct TimeWheelPicker {
  @Link selectedHour: number;
  @Link selectedMinute: number;
  onTimeChange: (hour: number, minute: number) => void = () => {};

  private hours: string[] = [];
  private minutes: string[] = [];

  aboutToAppear() {
    for (let i = 0; i < 24; i++) {
      this.hours.push(i < 10 ? '0' + i : '' + i);
    }
    for (let i = 0; i < 60; i++) {
      this.minutes.push(i < 10 ? '0' + i : '' + i);
    }
  }

  build() {
    Row() {
      TextPicker({ range: this.hours, selected: this.selectedHour })
        .layoutWeight(1)
        .canLoop(false)
        .onChange((value: string | string[], index: number | number[]) => {
          let idx = typeof index === 'number' ? index : 0;
          this.selectedHour = idx;
          if (this.onTimeChange) {
            this.onTimeChange(idx, this.selectedMinute);
          }
        })

      Text(':')
        .fontSize(20)
        .fontColor('#333333')
        .fontWeight(FontWeight.Medium)

      TextPicker({ range: this.minutes, selected: this.selectedMinute })
        .layoutWeight(1)
        .canLoop(false)
        .onChange((value: string | string[], index: number | number[]) => {
          let idx = typeof index === 'number' ? index : 0;
          this.selectedMinute = idx;
          if (this.onTimeChange) {
            this.onTimeChange(this.selectedHour, idx);
          }
        })
    }
    .width('100%')
    .height(120)
    .backgroundColor('#F9F9F9')
    .borderRadius(12)
  }
}
