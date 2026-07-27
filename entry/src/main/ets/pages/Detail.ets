import { Task, TimeBlock } from '../model/Task';
import { Category } from '../model/Category';
import { SQLiteDatabase } from '../model/SQLiteDatabase';
import { SelectOptionItem } from '../model/SelectOptionItem';
import common from '@ohos.app.ability.common';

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

@Entry
@Component
struct Detail {
  @State task: Task = new Task('', '', '', '', 'default', 'medium');
  @State draftDate: Date = new Date();
  @State draftEndDate: Date | null = null;
  @State blocks: DraftBlock[] = [];
  @State categories: Category[] = [];
  private db: SQLiteDatabase = SQLiteDatabase.getInstance();

  async aboutToAppear() {
    const params = this.getUIContext().getRouter().getParams() as Record<string, Object>;
    if (params && params.task) {
      let t = JSON.parse(params.task as string) as Task;
      this.task = t;
      this.draftDate = new Date(t.date);
      if (t.endDate) {
        this.draftEndDate = new Date(t.endDate);
      }
      
          let initialBlocks: DraftBlock[] = [];
      if (t.timeBlocks && t.timeBlocks.length > 0) {
        t.timeBlocks.forEach((tb, index) => {
          let sParts = tb.startTime.split(':');
          let eParts = tb.endTime.split(':');
          let sDate = new Date();
          sDate.setHours(parseInt(sParts[0] || '0'), parseInt(sParts[1] || '0'), 0);
          let eDate = new Date();
          eDate.setHours(parseInt(eParts[0] || '0'), parseInt(eParts[1] || '0'), 0);
          initialBlocks.push(new DraftBlock(tb.reminderId || Date.now() + index, sDate, eDate));
        });
      } else if (t.time) {
        let parts = t.time.split(':');
        let dTime = new Date();
        dTime.setHours(parseInt(parts[0] || '0'), parseInt(parts[1] || '0'), 0);
        initialBlocks.push(new DraftBlock(Date.now(), dTime, dTime));
      } else {
        initialBlocks.push(new DraftBlock(Date.now(), new Date(), new Date()));
      }
      this.blocks = initialBlocks;
    }
    await this.db.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
    this.categories = await this.db.getCategories();
  }

  getRepeatText(repeat: 'none' | 'daily' | 'weekly' | 'monthly'): string {
    switch (repeat) {
      case 'daily': return '每天';
      case 'weekly': return '每周';
      case 'monthly': return '每月';
      default: return '不重复';
    }
  }

  setRepeatFromText(text: string) {
    switch (text) {
      case '每天': this.task.repeat = 'daily'; break;
      case '每周': this.task.repeat = 'weekly'; break;
      case '每月': this.task.repeat = 'monthly'; break;
      default: this.task.repeat = 'none'; break;
    }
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

  getReminderText(type: 'notification' | 'alarm'): string {
    return type === 'alarm' ? '全屏闹钟' : '横幅通知';
  }

  setReminderFromText(text: string) {
    this.task.reminderType = text === '全屏闹钟' ? 'alarm' : 'notification';
  }

  getReminderAdvanceText(time: 0 | 5 | 15 | 30 | 60): string {
    switch (time) {
      case 0: return '准时';
      case 5: return '提前5分钟';
      case 15: return '提前15分钟';
      case 30: return '提前30分钟';
      case 60: return '提前1小时';
      default: return '准时';
    }
  }

  setReminderAdvanceFromText(text: string) {
    switch (text) {
      case '准时': this.task.reminderAdvanceTime = 0; break;
      case '提前5分钟': this.task.reminderAdvanceTime = 5; break;
      case '提前15分钟': this.task.reminderAdvanceTime = 15; break;
      case '提前30分钟': this.task.reminderAdvanceTime = 30; break;
      case '提前1小时': this.task.reminderAdvanceTime = 60; break;
      default: this.task.reminderAdvanceTime = 0; break;
    }
  }

  getCategoryNameById(categoryId: string): string {
    for (const cat of this.categories) {
      if (cat.id === categoryId) {
        return cat.icon + ' ' + cat.name;
      }
    }
    return '其他';
  }

  setCategoryByIndex(index: number) {
    if (index >= 0 && index < this.categories.length) {
      this.task.categoryId = this.categories[index].id;
    }
  }

  getPriorityText(priority: string): string {
    switch (priority) {
      case 'high': return '高优先级';
      case 'medium': return '中优先级';
      case 'low': return '低优先级';
      default: return '中优先级';
    }
  }

  setPriorityFromText(text: string) {
    switch (text) {
      case '高优先级': this.task.priority = 'high'; break;
      case '中优先级': this.task.priority = 'medium'; break;
      case '低优先级': this.task.priority = 'low'; break;
      default: this.task.priority = 'medium'; break;
    }
  }

  async saveChanges() {
    if (this.task.title.trim() === '') {
      try {
        this.getUIContext().getPromptAction().showToast({ message: '请输入日程内容' });
      } catch (e) { console.error(e) }
      return;
    }
    for (let b of this.blocks) {
      let sMins = b.start.getHours() * 60 + b.start.getMinutes();
      let eMins = b.end.getHours() * 60 + b.end.getMinutes();
      if (sMins >= eMins) {
        try {
          this.getUIContext().getPromptAction().showToast({ message: '时间错误：结束时间必须晚于开始时间' });
        } catch (e) { console.error(e) }
        return;
      }
    }
    let sortedBlocks = this.blocks.slice().sort((a, b) => (a.start.getHours() * 60 + a.start.getMinutes()) - (b.start.getHours() * 60 + b.start.getMinutes()));
    for (let i = 0; i < sortedBlocks.length - 1; i++) {
      let eMins = sortedBlocks[i].end.getHours() * 60 + sortedBlocks[i].end.getMinutes();
      let nextSMins = sortedBlocks[i+1].start.getHours() * 60 + sortedBlocks[i+1].start.getMinutes();
      if (eMins > nextSMins) {
        try {
          this.getUIContext().getPromptAction().showToast({ message: '时间错误：安排的多个时段不能重叠' });
        } catch (e) { console.error(e) }
        return;
      }
    }

    let y = this.draftDate.getFullYear();
    let m = (this.draftDate.getMonth() + 1).toString().padStart(2, '0');
    let d = this.draftDate.getDate().toString().padStart(2, '0');

    this.task.date = `${y}-${m}-${d}`;
    let timeBlocks = sortedBlocks.map(b => new TimeBlock(this.formatTime(b.start), this.formatTime(b.end), b.id)); // 保留可能存在的 id 或做标识
    this.task.timeBlocks = timeBlocks;
    if (timeBlocks.length > 0) {
      this.task.time = timeBlocks[0].startTime;
    }

    if (this.task.repeat !== 'none' && this.draftEndDate) {
      let ey = this.draftEndDate.getFullYear();
      let em = (this.draftEndDate.getMonth() + 1).toString().padStart(2, '0');
      let ed = this.draftEndDate.getDate().toString().padStart(2, '0');
      this.task.endDate = `${ey}-${em}-${ed}`;
    } else {
      this.task.endDate = undefined;
    }

    await this.db.updateTask(this.task);
    this.getUIContext().getRouter().back();
  }

  build() {
    Column() {
      // Header
      Row() {
        Text('取消')
          .fontSize(16).fontColor('#555555').padding(8)
          .onClick(() => this.getUIContext().getRouter().back())
        
        Text('日程详情')
          .fontSize(18).fontWeight(FontWeight.Medium).fontColor('#333333')
        
        Text('保存')
          .fontSize(14).fontColor('#FFFFFF').fontWeight(FontWeight.Medium)
          .backgroundColor('#8EC8D0').padding({left: 16, right: 16, top: 6, bottom: 6})
          .borderRadius(16)
          .onClick(() => this.saveChanges())
      }
      .width('100%').height(56).justifyContent(FlexAlign.SpaceBetween).padding({left: 16, right: 16})

      List({ space: 16 }) {
        // Basic Info Card
        ListItem() {
          Column() {
            TextInput({ text: this.task.title, placeholder: '准备做什么?' })
              .fontSize(18).fontWeight(FontWeight.Medium).fontColor('#333333').placeholderColor('#999999')
              .backgroundColor('transparent').padding({left: 0, right: 0}).height(48)
              .onChange((val: string) => this.task.title = val)
            
            Divider().color('#F0F0F0').margin({top: 4, bottom: 4})

            TextArea({ text: this.task.remark || '', placeholder: '添加详细备注...' })
              .fontSize(15).fontColor('#333333').placeholderColor('#999999')
              .backgroundColor('transparent').padding({left: 0, right: 0}).height(80)
              .onChange((val: string) => this.task.remark = val)
          }
          .alignItems(HorizontalAlign.Start).width('100%')
          .padding({left: 20, right: 20, top: 12, bottom: 12})
          .backgroundColor('#FFFFFF').borderRadius(20)
        }

        // Category and Repeat Card
        ListItem() {
          Column() {
            Row() {
              Text('分类').fontSize(16).fontColor('#333333')
              if (this.categories.length > 0) {
                Select(this.categories.map((c: Category) => new SelectOptionItem(c.icon + ' ' + c.name)))
                  .value(this.getCategoryNameById(this.task.categoryId))
                  .font({size: 15}).fontColor('#333333').backgroundColor('transparent')
                  .onSelect((idx: number, val: string) => this.setCategoryByIndex(idx))
              }
            }.width('100%').height(50).justifyContent(FlexAlign.SpaceBetween)

            Divider().color('#F0F0F0')

            Row() {
              Text('优先级').fontSize(16).fontColor('#333333')
              Select([new SelectOptionItem('高优先级'), new SelectOptionItem('中优先级'), new SelectOptionItem('低优先级')])
                .value(this.getPriorityText(this.task.priority))
                .font({size: 15}).fontColor('#333333').backgroundColor('transparent')
                .onSelect((idx: number, val: string) => this.setPriorityFromText(val))
            }.width('100%').height(50).justifyContent(FlexAlign.SpaceBetween)

            Divider().color('#F0F0F0')

            Row() {
              Text('提醒方式').fontSize(16).fontColor('#333333')
              Select([new SelectOptionItem('横幅通知'), new SelectOptionItem('全屏闹钟')])
                .value(this.getReminderText(this.task.reminderType || 'notification'))
                .font({size: 15}).fontColor('#333333').backgroundColor('transparent')
                .onSelect((idx: number, val: string) => this.setReminderFromText(val))
            }.width('100%').height(50).justifyContent(FlexAlign.SpaceBetween)

            Divider().color('#F0F0F0')

            Row() {
              Text('提前提醒').fontSize(16).fontColor('#333333')
              Select([
                new SelectOptionItem('准时'),
                new SelectOptionItem('提前5分钟'),
                new SelectOptionItem('提前15分钟'),
                new SelectOptionItem('提前30分钟'),
                new SelectOptionItem('提前1小时')
              ])
                .value(this.getReminderAdvanceText(this.task.reminderAdvanceTime || 0))
                .font({size: 15}).fontColor('#333333').backgroundColor('transparent')
                .onSelect((idx: number, val: string) => this.setReminderAdvanceFromText(val))
            }.width('100%').height(50).justifyContent(FlexAlign.SpaceBetween)

            Divider().color('#F0F0F0')

            Row() {
              Text('重复').fontSize(16).fontColor('#333333')
              Select([new SelectOptionItem('不重复'), new SelectOptionItem('每天'), new SelectOptionItem('每周'), new SelectOptionItem('每月')])
                .value(this.getRepeatText(this.task.repeat))
                .font({size: 15}).fontColor('#333333').backgroundColor('transparent')
                .onSelect((idx: number, val: string) => this.setRepeatFromText(val))
            }.width('100%').height(50).justifyContent(FlexAlign.SpaceBetween)

            if (this.task.repeat !== 'none') {
              Divider().color('#F0F0F0')
              Row() {
                Text('终止日期').fontSize(16).fontColor('#333333')
                Text(this.draftEndDate ? this.formatDate(this.draftEndDate) : '无期限')
                  .fontSize(15).fontColor('#555555')
              }.width('100%').height(50).justifyContent(FlexAlign.SpaceBetween)
              .onClick(() => {
                this.getUIContext().showDatePickerDialog({
                  start: new Date('2024-01-01'),
                  end: new Date('2030-12-31'),
                  selected: this.draftEndDate || new Date(),
                  onAccept: (val: DatePickerResult) => {
                    if (val.year !== undefined && val.month !== undefined && val.day !== undefined) {
                      let d = new Date();
                      d.setFullYear(val.year, val.month, val.day);
                      this.draftEndDate = d;
                    }
                  }
                })
              })
            }
          }
          .padding({left: 20, right: 20})
          .backgroundColor('#FFFFFF').borderRadius(20)
        }

        // Time Picker Card
        ListItem() {
          Column() {
            Row() {
              Text('时间安排').fontSize(16).fontColor('#333333').fontWeight(FontWeight.Medium)
            }.width('100%').padding({top: 16, bottom: 8, left: 4})
            
            Row() {
              Text('日期').fontSize(16).fontColor('#333333')
              Text(this.formatDate(this.draftDate)).fontSize(15).fontColor('#555555')
            }.width('100%').height(50).justifyContent(FlexAlign.SpaceBetween)
            .onClick(() => {
              this.getUIContext().showDatePickerDialog({
                start: new Date('2024-01-01'),
                end: new Date('2030-12-31'),
                selected: this.draftDate,
                onAccept: (val: DatePickerResult) => {
                  if (val.year !== undefined && val.month !== undefined && val.day !== undefined) {
                    let d = new Date(this.draftDate);
                    d.setFullYear(val.year, val.month, val.day);
                    this.draftDate = d;
                  }
                }
              })
            })
              
            Divider().color('#F0F0F0')
            
            Column() {
              ForEach(this.blocks, (block: DraftBlock, index: number) => {
                Row() {
                  Text(`时间段 ${index + 1}`).fontSize(15).fontColor('#333333')
                  
                  Row() {
                    Text(this.formatTime(block.start)).fontSize(15).fontColor('#555555')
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

                    Text(' - ').fontSize(15).fontColor('#555555').margin({ left: 4, right: 4 })

                    Text(this.formatTime(block.end)).fontSize(15).fontColor('#555555')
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
                      Text('×').fontSize(20).fontColor('#FF8A8A')
                        .margin({ left: 16 })
                        .onClick(() => {
                          this.blocks = this.blocks.filter(b => b.id !== block.id);
                        })
                    }
                  }
                }.width('100%').height(40).justifyContent(FlexAlign.SpaceBetween)
              }, (block: DraftBlock) => block.id.toString() + '_' + block.start.getTime() + '_' + block.end.getTime())
              
              Row() {
                Text('+ 添加安排时段').fontSize(14).fontColor('#8EC8D0')
              }.width('100%').justifyContent(FlexAlign.Center).padding({ top: 8, bottom: 8 })
              .onClick(() => {
                let lastEnd = this.blocks[this.blocks.length - 1].end;
                let newStart = new Date(lastEnd);
                let newEnd = new Date(lastEnd);
                newEnd.setHours(newEnd.getHours() + 1);
                let newBlock = new DraftBlock(Date.now(), newStart, newEnd);
                this.blocks = this.blocks.concat([newBlock]);
              })
            }.width('100%').padding({ top: 8, bottom: 8 })
          }
          .padding({left: 20, right: 20, bottom: 8})
          .backgroundColor('#FFFFFF').borderRadius(20).width('100%')
        }
      }.padding({left: 16, right: 16, top: 12, bottom: 24}).layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width('100%').height('100%').backgroundColor('#F5E6D3')
  }
}
