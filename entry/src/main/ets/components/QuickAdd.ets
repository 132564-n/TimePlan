import { Task, TimeBlock } from '../model/Task';

@Observed
class DraftBlock {
  id: number;
  start: Date;
  end: Date;

  constructor(id: number, start: Date, end: Date) {
    this.id = id;
    this.start = start;
    this.end = end;
  }
}

@CustomDialog
export struct QuickAdd {
  controller: CustomDialogController;
  @State title: string = '';
  @Link @Watch('onDateStrChange') initialDateStr: string;
  @State date: Date = new Date();
  @State blocks: DraftBlock[] = [];
  @State category: string = '生活';
  @State repeat: string = 'none';
  @State reminderType: 'notification' | 'alarm' = 'notification';
  @State endDate: Date | null = null;

  onAdd: (task: Task) => void = () => {};

  aboutToAppear() {
    this.onDateStrChange();
    let end = new Date();
    end.setHours(end.getHours() + 1);
    let initialBlock: DraftBlock = new DraftBlock(Date.now(), new Date(), end);
    this.blocks = [initialBlock];
  }

  onDateStrChange() {
    if (this.initialDateStr) {
      this.date = new Date(this.initialDateStr);
    }
  }

  getRepeatText(repeat: string): string {
    switch (repeat) {
      case 'daily': return '每天';
      case 'weekly': return '每周';
      case 'monthly': return '每月';
      default: return '不重复';
    }
  }

  setRepeatFromText(text: string) {
    switch (text) {
      case '每天': this.repeat = 'daily'; break;
      case '每周': this.repeat = 'weekly'; break;
      case '每月': this.repeat = 'monthly'; break;
      default: this.repeat = 'none'; break;
    }
  }

  getReminderText(type: 'notification' | 'alarm'): string {
    return type === 'alarm' ? '全屏闹钟' : '横幅通知';
  }

  setReminderFromText(text: string) {
    this.reminderType = text === '全屏闹钟' ? 'alarm' : 'notification';
  }

  formatDate(d: Date): string {
    let y = d.getFullYear();
    let m = (d.getMonth() + 1).toString().padStart(2, '0');
    let day = d.getDate().toString().padStart(2, '0');
    return `${y}年${m}月${day}日`;
  }

  formatTime(d: Date): string {
    let hr = d.getHours().toString().padStart(2, '0');
    let min = d.getMinutes().toString().padStart(2, '0');
    return `${hr}:${min}`;
  }

  build() {
    Column() {
      Text('添加新日程')
        .fontSize(20).fontWeight(FontWeight.Medium).fontColor('#333333').margin({ bottom: 20 })

      TextInput({ placeholder: '要做点什么呢？' })
        .height(48).backgroundColor('#F5F5F5').borderRadius(12).padding({ left: 16 })
        .fontColor('#333333').placeholderColor('#999999')
        .onChange((value: string) => this.title = value).margin({ bottom: 16 })

      // Time & Date Selectors
      Row() {
        Text('日期: ').fontSize(14).fontColor('#333333')
        Text(this.formatDate(this.date)).fontSize(14).fontColor('#8EC8D0')
      }
      .padding(8).backgroundColor('#F5F5F5').borderRadius(8).margin({ bottom: 12 })
      .onClick(() => {
        this.getUIContext().showDatePickerDialog({
          start: new Date('2024-01-01'),
          end: new Date('2030-12-31'),
          selected: this.date,
          onAccept: (val: DatePickerResult) => {
            if (val.year !== undefined && val.month !== undefined && val.day !== undefined) {
              let d = new Date(this.date);
              d.setFullYear(val.year, val.month, val.day);
              this.date = d;
            }
          }
        })
      })

      // Multiple Time Blocks
      Scroll() {
        Column() {
          ForEach(this.blocks, (block: DraftBlock, index: number) => {
            Row() {
              Text('时间段 ' + (index + 1) + ': ').fontSize(14).fontColor('#333333')
              
              Text(this.formatTime(block.start)).fontSize(14).fontColor('#8EC8D0')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 }).backgroundColor('#F5F5F5').borderRadius(8)
                .onClick(() => {
                  this.getUIContext().showTimePickerDialog({
                    selected: block.start,
                    useMilitaryTime: true,
                    onAccept: (val: TimePickerResult) => {
                      let newBlocks = this.blocks.slice();
                      let t = new Date(newBlocks[index].start);
                      t.setHours(val.hour, val.minute, 0);
                      newBlocks[index] = new DraftBlock(newBlocks[index].id, t, newBlocks[index].end);
                      this.blocks = newBlocks;
                    }
                  })
                })

              Text(' - ').fontSize(14).fontColor('#333333').margin({ left: 4, right: 4 })

              Text(this.formatTime(block.end)).fontSize(14).fontColor('#8EC8D0')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 }).backgroundColor('#F5F5F5').borderRadius(8)
                .onClick(() => {
                  this.getUIContext().showTimePickerDialog({
                    selected: block.end,
                    useMilitaryTime: true,
                    onAccept: (val: TimePickerResult) => {
                      let newBlocks = this.blocks.slice();
                      let t = new Date(newBlocks[index].end);
                      t.setHours(val.hour, val.minute, 0);
                      newBlocks[index] = new DraftBlock(newBlocks[index].id, newBlocks[index].start, t);
                      this.blocks = newBlocks;
                    }
                  })
                })

              if (this.blocks.length > 1) {
                Text('×').fontSize(20).fontColor('#FF8A8A').fontWeight(FontWeight.Bold)
                  .margin({ left: 16 }).padding(4)
                  .onClick(() => {
                    this.blocks = this.blocks.filter(b => b.id !== block.id);
                  })
              }
            }.width('100%').margin({ bottom: 8 }).alignItems(VerticalAlign.Center)
          }, (block: DraftBlock) => block.id.toString() + '_' + block.start.getTime() + '_' + block.end.getTime())

          Row() {
            Text('+ 添加安排时段').fontSize(14).fontColor('#8EC8D0')
          }
          .padding(8).margin({ top: 4, bottom: 4 })
          .onClick(() => {
            let lastEnd = this.blocks[this.blocks.length - 1].end;
            let newStart = new Date(lastEnd);
            let newEnd = new Date(lastEnd);
            newEnd.setHours(newEnd.getHours() + 1);
            let newBlock = new DraftBlock(Date.now(), newStart, newEnd);
            this.blocks = this.blocks.concat([newBlock]);
          })
        }.width('100%').alignItems(HorizontalAlign.Start)
      }
      .constraintSize({ maxHeight: 160 })
      .scrollBar(BarState.Auto)
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Text('分类: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
        Select([{ value: '学习' }, { value: '工作' }, { value: '生活' }, { value: '灵感' }])
          .value(this.category).font({ size: 14 }).fontColor('#333333')
          .onSelect((index: number, value: string) => this.category = value)
      }.width('100%').margin({ bottom: 12 }).justifyContent(FlexAlign.Start)

      Row() {
        Text('提醒: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
        Select([{ value: '横幅通知' }, { value: '全屏闹钟' }])
          .value(this.getReminderText(this.reminderType)).font({ size: 14 }).fontColor('#333333')
          .onSelect((index: number, value: string) => this.setReminderFromText(value))
      }.width('100%').margin({ bottom: 12 }).justifyContent(FlexAlign.Start)

      Row() {
        Text('重复: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
        Select([{ value: '不重复' }, { value: '每天' }, { value: '每周' }, { value: '每月' }])
          .value(this.getRepeatText(this.repeat)).font({ size: 14 }).fontColor('#333333')
          .onSelect((index: number, value: string) => this.setRepeatFromText(value))
      }.width('100%').margin({ bottom: this.repeat !== 'none' ? 12 : 24 }).justifyContent(FlexAlign.Start)

      if (this.repeat !== 'none') {
        Row() {
          Text('终止日期: ').fontSize(14).fontColor('#333333')
          Text(this.endDate ? this.formatDate(this.endDate) : '无期限').fontSize(14).fontColor('#8EC8D0')
        }
        .padding(8).backgroundColor('#F5F5F5').borderRadius(8).margin({ bottom: 24 })
        .onClick(() => {
          this.getUIContext().showDatePickerDialog({
            start: new Date('2024-01-01'),
            end: new Date('2030-12-31'),
            selected: this.endDate || new Date(),
            onAccept: (val: DatePickerResult) => {
              if (val.year !== undefined && val.month !== undefined && val.day !== undefined) {
                let d = new Date();
                d.setFullYear(val.year, val.month, val.day);
                this.endDate = d;
              }
            }
          })
        })
      }

      Row() {
        Button('取消').backgroundColor('#F5F5F5').fontColor('#333333').onClick(() => this.controller.close())
          .layoutWeight(1).margin({ right: 8 }).height(44)

        Button('保存').backgroundColor('#8EC8D0').fontColor('#FFFFFF').onClick(() => {
          if (this.title.trim() === '') {
            this.getUIContext().getPromptAction().showToast({ message: '请输入日程内容' });
            return;
          }
          
          for (let b of this.blocks) {
            let sMins = b.start.getHours() * 60 + b.start.getMinutes();
            let eMins = b.end.getHours() * 60 + b.end.getMinutes();
            if (sMins >= eMins) {
              this.getUIContext().getPromptAction().showToast({ message: '时间错误：结束时间必须晚于开始时间' });
              return;
            }
          }
          let sortedBlocks = this.blocks.slice().sort((a, b) => (a.start.getHours() * 60 + a.start.getMinutes()) - (b.start.getHours() * 60 + b.start.getMinutes()));
          for (let i = 0; i < sortedBlocks.length - 1; i++) {
            let eMins = sortedBlocks[i].end.getHours() * 60 + sortedBlocks[i].end.getMinutes();
            let nextSMins = sortedBlocks[i+1].start.getHours() * 60 + sortedBlocks[i+1].start.getMinutes();
            if (eMins > nextSMins) {
              this.getUIContext().getPromptAction().showToast({ message: '时间错误：安排的多个时段不能重叠' });
              return;
            }
          }

          let y = this.date.getFullYear();
          let m = (this.date.getMonth() + 1).toString().padStart(2, '0');
          let d = this.date.getDate().toString().padStart(2, '0');

          let timeBlocks = sortedBlocks.map(b => new TimeBlock(this.formatTime(b.start), this.formatTime(b.end)));
          let firstBlockStr = timeBlocks.length > 0 ? timeBlocks[0].startTime : '';

          let endDateStr: string | undefined = undefined;
          if (this.repeat !== 'none' && this.endDate) {
            let ey = this.endDate.getFullYear();
            let em = (this.endDate.getMonth() + 1).toString().padStart(2, '0');
            let ed = this.endDate.getDate().toString().padStart(2, '0');
            endDateStr = `${ey}-${em}-${ed}`;
          }

          let t = new Task(
            new Date().getTime().toString(),
            this.title,
            `${y}-${m}-${d}`,
            firstBlockStr,
            this.category as '学习' | '工作' | '生活' | '灵感',
            false,
            this.repeat as 'none' | 'daily' | 'weekly' | 'monthly',
            '',
            timeBlocks,
            [],
            endDateStr,
            this.reminderType
          );
          this.onAdd(t);
          this.controller.close();
        }).layoutWeight(1).margin({ left: 8 }).height(44)
      }
    }.padding(24).backgroundColor('#FFFFFF').borderRadius(24)
  }
}
