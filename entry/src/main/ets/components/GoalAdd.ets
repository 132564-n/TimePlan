import { Goal } from '../model/Goal';
import { SelectOptionItem } from '../model/SelectOptionItem';

@CustomDialog
export struct GoalAdd {
  controller: CustomDialogController;
  @State title: string = '';
  @State timeFrame: string = '周目标';
  @State deadline: Date = new Date();

  onAdd: (goal: Goal) => void = () => {};

  aboutToAppear() {
    this.updateDeadline('周目标');
  }

  updateDeadline(type: string) {
    let d = new Date();
    let y = d.getFullYear();
    let m = d.getMonth();
    if (type === '周目标') {
      let day = d.getDay() || 7;
      d.setDate(d.getDate() + (7 - day));
    } else if (type === '月目标') {
      d = new Date(y, m + 1, 0);
    } else if (type === '季度目标') {
      let qEnd = Math.floor(m / 3) * 3 + 2;
      d = new Date(y, qEnd + 1, 0);
    } else if (type === '年目标') {
      d = new Date(y, 11, 31);
    }
    this.deadline = d;
  }

  build() {
    Column() {
      Text('制定新目标').fontSize(20).fontWeight(FontWeight.Bold).fontColor('#333333').margin({ bottom: 20 })

      TextInput({ placeholder: '写下你的目标...' })
        .height(48).backgroundColor('#F5F5F5').borderRadius(12).padding({ left: 16 })
        .fontColor('#333333').placeholderColor('#999999')
        .onChange((val: string) => this.title = val).margin({ bottom: 16 })

      Row() {
        Text('目标类型: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
        Select([new SelectOptionItem('周目标'), new SelectOptionItem('月目标'), new SelectOptionItem('季度目标'), new SelectOptionItem('年目标'), new SelectOptionItem('自定义')])
          .selected(0).value(this.timeFrame).font({ size: 14 }).fontColor('#333333')
          .onSelect((idx: number, val: string) => {
            this.timeFrame = val;
            if (val !== '自定义') {
              this.updateDeadline(val);
            }
          })
      }.width('100%').margin({ bottom: 16 }).justifyContent(FlexAlign.Start)

      Column() {
        Text('弹性截止日期 (可自由微调):').fontSize(14).fontColor('#555555').width('100%').margin({ bottom: 8 })
        
        Row() {
          Text('日期: ').fontSize(14).fontColor('#333333')
          Text(`${this.deadline.getFullYear()}年${this.deadline.getMonth() + 1}月${this.deadline.getDate()}日`)
            .fontSize(14).fontColor('#8EC8D0')
        }
        .padding(8).backgroundColor('#F5F5F5').borderRadius(8).margin({ bottom: 16 })
        .onClick(() => {
          this.getUIContext().showDatePickerDialog({
            start: new Date('2024-01-01'),
            end: new Date('2030-12-31'),
            selected: this.deadline,
            onAccept: (val: DatePickerResult) => {
              if (val.year !== undefined && val.month !== undefined && val.day !== undefined) {
                let d = new Date(this.deadline);
                d.setFullYear(val.year, val.month, val.day);
                this.deadline = d;
                this.timeFrame = '自定义';
              }
            }
          })
        })
      }.width('100%').margin({ bottom: 8 }).alignItems(HorizontalAlign.Start)

      Row() {
        Button('取消').backgroundColor('#F5F5F5').fontColor('#333333').layoutWeight(1).margin({ right: 8 }).height(44)
          .onClick(() => this.controller.close())
        Button('保存').backgroundColor('#8EC8D0').fontColor('#FFFFFF').layoutWeight(1).margin({ left: 8 }).height(44)
          .onClick(() => {
            if (this.title.trim() === '') return;
            let y = this.deadline.getFullYear();
            let m = (this.deadline.getMonth() + 1).toString().padStart(2, '0');
            let d = this.deadline.getDate().toString().padStart(2, '0');
            let dateStr = `${y}-${m}-${d}`;

            let g = new Goal(
              new Date().getTime().toString(),
              this.title,
              this.timeFrame as '周目标' | '月目标' | '季度目标' | '年目标' | '自定义',
              dateStr,
              false
            );
            this.onAdd(g);
            this.controller.close();
          })
      }
    }.padding(24).backgroundColor('#FFFFFF').borderRadius(24)
  }
}
