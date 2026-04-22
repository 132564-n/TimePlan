@Observed
export class TimeBlock {
  startTime: string; // 'HH:mm'
  endTime: string;   // 'HH:mm'
  reminderId?: number; // 系统提醒的ID

  constructor(startTime: string, endTime: string, reminderId?: number) {
    this.startTime = startTime;
    this.endTime = endTime;
    this.reminderId = reminderId;
  }
}

@Observed
export class Task {
  id: string;
  title: string;
  date: string; // 'YYYY-MM-DD'
  time: string; // Legacy field 'HH:mm'
  timeBlocks: TimeBlock[];
  category: '学习' | '工作' | '生活' | '灵感';
  isCompleted: boolean;
  repeat: 'none' | 'daily' | 'weekly' | 'monthly';
  reminderType: 'notification' | 'alarm'; // 新增：提醒方式
  remark?: string;
  completedDates?: string[];
  endDate?: string;

  constructor(
    id: string,
    title: string,
    date: string,
    time: string,
    category: '学习' | '工作' | '生活' | '灵感' = '生活',
    isCompleted: boolean = false,
    repeat: 'none' | 'daily' | 'weekly' | 'monthly' = 'none',
    remark?: string,
    timeBlocks?: TimeBlock[],
    completedDates: string[] = [],
    endDate?: string,
    reminderType: 'notification' | 'alarm' = 'notification'
  ) {
    this.id = id;
    this.title = title;
    this.date = date;
    this.time = time;
    this.category = category;
    this.isCompleted = isCompleted;
    this.repeat = repeat;
    this.remark = remark;
    this.completedDates = completedDates;
    this.endDate = endDate;
    this.reminderType = reminderType;
    if (timeBlocks) {
      this.timeBlocks = timeBlocks;
    } else if (time) {
      this.timeBlocks = [new TimeBlock(time, time)];
    } else {
      this.timeBlocks = [];
    }
  }
}
