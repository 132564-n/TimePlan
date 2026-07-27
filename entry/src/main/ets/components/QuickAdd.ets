import { Task, TimeBlock } from '../model/Task';
import { Category } from '../model/Category';
import { Goal } from '../model/Goal';
import { SelectOptionItem } from '../model/SelectOptionItem';
import { QuickAddPrefs } from '../utils/QuickAddPrefs';
import { DateUtil } from '../utils/DateUtil';
import { DateStrip } from './DateStrip';
import { TimeWheelPicker } from './TimeWheelPicker';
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

@CustomDialog
export struct QuickAdd {
  controller: CustomDialogController;
  @State title: string = '';
  @Link @Watch('onDateStrChange') initialDateStr: string;
  @State date: Date = new Date();
  @State dateStr: string = '';
  @State blocks: DraftBlock[] = [];
  @State categoryId: string = 'default';
  @State priority: 'high' | 'medium' | 'low' = 'medium';
  @State repeat: string = 'none';
  @State reminderType: 'notification' | 'alarm' = 'notification';
  @State reminderAdvanceTime: 0 | 5 | 15 | 30 | 60 = 0;
  @State endDate: Date | null = null;
  @State goalId: string = '';
  @Link categories: Category[];
  @State goals: Goal[] = [];

  @State showMoreOptions: boolean = false;
  @State editingBlockIndex: number = -1;
  @State editingIsStart: boolean = true;
  @State pickerHour: number = 9;
  @State pickerMinute: number = 0;

  onAdd: (task: Task) => Promise<void> = async () => {};

  async aboutToAppear() {
    this.onDateStrChange();
    let start = new Date();
    let end = new Date();
    end.setHours(end.getHours() + 1);
    let initialBlock: DraftBlock = new DraftBlock(Date.now(), start, end);
    this.blocks = [initialBlock];

    try {
      const prefs = QuickAddPrefs.getInstance();
      await prefs.init(this.getUIContext().getHostContext() as common.UIAbilityContext);
      this.categoryId = await prefs.getDefaultCategoryId();
      this.priority = await prefs.getDefaultPriority();
      this.reminderType = await prefs.getDefaultReminderType();
      this.reminderAdvanceTime = await prefs.getDefaultReminderAdvance();
    } catch (e) {
      console.error('QuickAdd', 'load prefs failed', JSON.stringify(e));
    }
  }

  onDateStrChange() {
    if (this.initialDateStr) {
      this.date = new Date(this.initialDateStr);
      this.dateStr = this.initialDateStr;
    }
  }

  onDateStripChange(dateStr: string) {
    this.dateStr = dateStr;
    this.date = new Date(dateStr);
  }

  openTimePicker(blockIndex: number, isStart: boolean) {
    this.editingBlockIndex = blockIndex;
    this.editingIsStart = isStart;
    const block = this.blocks[blockIndex];
    const d = isStart ? block.start : block.end;
    this.pickerHour = d.getHours();
    this.pickerMinute = d.getMinutes();
  }

  closeTimePicker() {
    this.editingBlockIndex = -1;
  }

  onPickerTimeChange(hour: number, minute: number) {
    if (this.editingBlockIndex < 0 || this.editingBlockIndex >= this.blocks.length) return;
    const newBlocks = this.blocks.slice();
    const block = newBlocks[this.editingBlockIndex];
    const newStart = new Date(block.start);
    const newEnd = new Date(block.end);
    if (this.editingIsStart) {
      newStart.setHours(hour, minute, 0, 0);
    } else {
      newEnd.setHours(hour, minute, 0, 0);
    }
    newBlocks[this.editingBlockIndex] = new DraftBlock(block.id, newStart, newEnd);
    this.blocks = newBlocks;
  }

  async saveDefaultPrefs() {
    try {
      const prefs = QuickAddPrefs.getInstance();
      await prefs.saveDefaultCategoryId(this.categoryId);
      await prefs.saveDefaultPriority(this.priority);
      await prefs.saveDefaultReminderType(this.reminderType);
      await prefs.saveDefaultReminderAdvance(this.reminderAdvanceTime);
    } catch (e) {
      console.error('QuickAdd', 'save prefs failed', JSON.stringify(e));
    }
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
      case '准时': this.reminderAdvanceTime = 0; break;
      case '提前5分钟': this.reminderAdvanceTime = 5; break;
      case '提前15分钟': this.reminderAdvanceTime = 15; break;
      case '提前30分钟': this.reminderAdvanceTime = 30; break;
      case '提前1小时': this.reminderAdvanceTime = 60; break;
      default: this.reminderAdvanceTime = 0; break;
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
      case '高优先级': this.priority = 'high'; break;
      case '中优先级': this.priority = 'medium'; break;
      case '低优先级': this.priority = 'low'; break;
      default: this.priority = 'medium'; break;
    }
  }

  getCategoryNameById(categoryId: string): string {
    for (const cat of this.categories) {
      if (cat.id === categoryId) {
        return cat.name;
      }
    }
    return '其他';
  }

  getCategoryIndexById(categoryId: string): number {
    for (let i = 0; i < this.categories.length; i++) {
      if (this.categories[i].id === categoryId) {
        return i;
      }
    }
    return 0;
  }

  setCategoryByIndex(index: number) {
    if (index >= 0 && index < this.categories.length) {
      this.categoryId = this.categories[index].id;
    }
  }

  getGoalNameById(goalId: string): string {
    for (const goal of this.goals) {
      if (goal.id === goalId) {
        return goal.title;
      }
    }
    return '无目标';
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
        .fontSize(20).fontWeight(FontWeight.Medium).fontColor('#333333').margin({ bottom: 16 })

      TextInput({ placeholder: '要做点什么呢？' })
        .height(48).backgroundColor('#F5F5F5').borderRadius(12).padding({ left: 16 })
        .fontColor('#333333').placeholderColor('#999999')
        .onChange((value: string) => this.title = value).margin({ bottom: 16 })
        .focusable(true)
        .defaultFocus(true)

      Text('日期')
        .fontSize(14).fontColor('#666666').margin({ bottom: 8 })
        .width('100%').textAlign(TextAlign.Start)

      DateStrip({
        selectedDate: $dateStr,
        onDateChange: (dateStr: string) => {
          this.onDateStripChange(dateStr);
        }
      })
      .margin({ bottom: 16 })

      Text('时间')
        .fontSize(14).fontColor('#666666').margin({ bottom: 8 })
        .width('100%').textAlign(TextAlign.Start)

      Column() {
        ForEach(this.blocks, (block: DraftBlock, index: number) => {
          Column() {
            Row() {
              Text('时段 ' + (index + 1))
                .fontSize(13).fontColor('#999999')

              Blank()

              if (this.blocks.length > 1) {
                Text('删除')
                  .fontSize(12).fontColor('#FF8A8A')
                  .onClick(() => {
                    this.blocks = this.blocks.filter(b => b.id !== block.id);
                    if (this.editingBlockIndex === index) {
                      this.closeTimePicker();
                    }
                  })
              }
            }
            .width('100%')
            .margin({ bottom: 8 })

            Row() {
              Text(this.formatTime(block.start))
                .fontSize(18).fontWeight(FontWeight.Medium).fontColor('#8EC8D0')
                .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                .backgroundColor(this.editingBlockIndex === index && this.editingIsStart ? '#E8F4F5' : '#F5F5F5')
                .borderRadius(8)
                .onClick(() => {
                  if (this.editingBlockIndex === index && this.editingIsStart) {
                    this.closeTimePicker();
                  } else {
                    this.openTimePicker(index, true);
                  }
                })

              Text('—')
                .fontSize(14).fontColor('#999999')
                .margin({ left: 12, right: 12 })

              Text(this.formatTime(block.end))
                .fontSize(18).fontWeight(FontWeight.Medium).fontColor('#8EC8D0')
                .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                .backgroundColor(this.editingBlockIndex === index && !this.editingIsStart ? '#E8F4F5' : '#F5F5F5')
                .borderRadius(8)
                .onClick(() => {
                  if (this.editingBlockIndex === index && !this.editingIsStart) {
                    this.closeTimePicker();
                  } else {
                    this.openTimePicker(index, false);
                  }
                })
            }
            .width('100%')
            .justifyContent(FlexAlign.Start)

            if (this.editingBlockIndex === index) {
              TimeWheelPicker({
                selectedHour: $pickerHour,
                selectedMinute: $pickerMinute,
                onTimeChange: (h: number, m: number) => {
                  this.onPickerTimeChange(h, m);
                }
              })
              .margin({ top: 12 })
            }
          }
          .width('100%')
          .padding(12)
          .backgroundColor('#FAFAFA')
          .borderRadius(12)
          .margin({ bottom: 8 })
        }, (block: DraftBlock) => block.id.toString() + '_' + block.start.getTime() + '_' + block.end.getTime())

        Row() {
          Text('+ 添加时段')
            .fontSize(14).fontColor('#8EC8D0')
        }
        .padding({ top: 8, bottom: 8 })
        .onClick(() => {
          let lastEnd = this.blocks[this.blocks.length - 1].end;
          let newStart = new Date(lastEnd);
          let newEnd = new Date(lastEnd);
          newEnd.setHours(newEnd.getHours() + 1);
          let newBlock = new DraftBlock(Date.now(), newStart, newEnd);
          this.blocks = this.blocks.concat([newBlock]);
        })
      }
      .width('100%')
      .margin({ bottom: 12 })

      Row() {
        Text(this.showMoreOptions ? '🔼 收起选项' : '🔽 更多选项')
          .fontSize(13).fontColor('#8EC8D0')
      }
      .width('100%')
      .padding({ top: 8, bottom: 8 })
      .onClick(() => {
        this.showMoreOptions = !this.showMoreOptions;
      })

      if (this.showMoreOptions) {
        Column() {
          Row() {
            Text('日期: ').fontSize(14).fontColor('#333333')
            Text(this.formatDate(this.date)).fontSize(14).fontColor('#8EC8D0')
          }
          .padding(8).backgroundColor('#F5F5F5').borderRadius(8).margin({ bottom: 12 })
          .width('100%').justifyContent(FlexAlign.Start)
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
                  this.dateStr = DateUtil.formatDate(d);
                }
              }
            })
          })

          Row() {
            Text('分类: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
            if (this.categories.length > 0) {
              Select(this.categories.map((c: Category) => new SelectOptionItem(c.icon + ' ' + c.name)))
                .selected(this.getCategoryIndexById(this.categoryId))
                .value(this.getCategoryNameById(this.categoryId)).font({ size: 14 }).fontColor('#333333')
                .onSelect((index: number, value: string) => this.setCategoryByIndex(index))
            }
          }.width('100%').margin({ bottom: 12 }).justifyContent(FlexAlign.Start)

          Row() {
            Text('优先级: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
            Select([new SelectOptionItem('高优先级'), new SelectOptionItem('中优先级'), new SelectOptionItem('低优先级')])
              .value(this.getPriorityText(this.priority)).font({ size: 14 }).fontColor('#333333')
              .onSelect((index: number, value: string) => this.setPriorityFromText(value))
          }.width('100%').margin({ bottom: 12 }).justifyContent(FlexAlign.Start)

          Row() {
            Text('提醒方式: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
            Select([new SelectOptionItem('横幅通知'), new SelectOptionItem('全屏闹钟')])
              .value(this.getReminderText(this.reminderType)).font({ size: 14 }).fontColor('#333333')
              .onSelect((index: number, value: string) => this.setReminderFromText(value))
          }.width('100%').margin({ bottom: 12 }).justifyContent(FlexAlign.Start)

          Row() {
            Text('提前提醒: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
            Select([
              new SelectOptionItem('准时'),
              new SelectOptionItem('提前5分钟'),
              new SelectOptionItem('提前15分钟'),
              new SelectOptionItem('提前30分钟'),
              new SelectOptionItem('提前1小时')
            ])
              .value(this.getReminderAdvanceText(this.reminderAdvanceTime)).font({ size: 14 }).fontColor('#333333')
              .onSelect((index: number, value: string) => this.setReminderAdvanceFromText(value))
          }.width('100%').margin({ bottom: 12 }).justifyContent(FlexAlign.Start)

          Row() {
            Text('重复: ').fontSize(14).fontColor('#333333').margin({ right: 8 })
            Select([new SelectOptionItem('不重复'), new SelectOptionItem('每天'), new SelectOptionItem('每周'), new SelectOptionItem('每月')])
              .value(this.getRepeatText(this.repeat)).font({ size: 14 }).fontColor('#333333')
              .onSelect((index: number, value: string) => this.setRepeatFromText(value))
          }.width('100%').margin({ bottom: 12 }).justifyContent(FlexAlign.Start)

          if (this.repeat !== 'none') {
            Row() {
              Text('终止日期: ').fontSize(14).fontColor('#333333')
              Text(this.endDate ? this.formatDate(this.endDate) : '无期限').fontSize(14).fontColor('#8EC8D0')
            }
            .padding(8).backgroundColor('#F5F5F5').borderRadius(8).margin({ bottom: 12 })
            .width('100%').justifyContent(FlexAlign.Start)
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
        }
        .width('100%')
        .margin({ top: 8, bottom: 8 })
      }

      Row() {
        Button('取消').backgroundColor('#F5F5F5').fontColor('#333333').onClick(() => this.controller.close())
          .layoutWeight(1).margin({ right: 8 }).height(44)

        Button('保存').backgroundColor('#8EC8D0').fontColor('#FFFFFF').onClick(async () => {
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

          await this.saveDefaultPrefs();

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

          let goalIdValue: string | undefined = this.goalId && this.goalId !== '' ? this.goalId : undefined;

          let t = new Task(
            new Date().getTime().toString(),
            this.title,
            `${y}-${m}-${d}`,
            firstBlockStr,
            this.categoryId,
            this.priority,
            false,
            this.repeat as 'none' | 'daily' | 'weekly' | 'monthly',
            '',
            timeBlocks,
            [],
            endDateStr,
            goalIdValue,
            this.reminderType,
            this.reminderAdvanceTime
          );
          await this.onAdd(t);
          this.controller.close();
        }).layoutWeight(1).margin({ left: 8 }).height(44)
      }
      .margin({ top: 8 })
    }.padding(20).backgroundColor('#FFFFFF').borderRadius(24)
  }
}
