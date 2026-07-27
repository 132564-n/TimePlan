@Observed
export class TimeBlock {
  startTime: string;
  endTime: string;
  reminderId?: number;

  constructor(startTime: string, endTime: string, reminderId?: number) {
    this.startTime = startTime;
    this.endTime = endTime;
    this.reminderId = reminderId;
  }
}

export type ReminderAdvanceTime = 0 | 5 | 15 | 30 | 60;

@Observed
export class Task {
  id: string;
  title: string;
  date: string;
  time: string;
  timeBlocks: TimeBlock[];
  categoryId: string;
  priority: 'high' | 'medium' | 'low';
  isCompleted: boolean;
  repeat: 'none' | 'daily' | 'weekly' | 'monthly';
  reminderType: 'notification' | 'alarm';
  reminderAdvanceTime: ReminderAdvanceTime;
  remark?: string;
  completedDates?: string[];
  endDate?: string;
  goalId?: string;
  createdAt: string;
  updatedAt: string;

  constructor(
    id: string,
    title: string,
    date: string,
    time: string,
    categoryId: string = 'default',
    priority: 'high' | 'medium' | 'low' = 'medium',
    isCompleted: boolean = false,
    repeat: 'none' | 'daily' | 'weekly' | 'monthly' = 'none',
    remark?: string,
    timeBlocks?: TimeBlock[],
    completedDates: string[] = [],
    endDate?: string,
    goalId?: string,
    reminderType: 'notification' | 'alarm' = 'notification',
    reminderAdvanceTime: ReminderAdvanceTime = 0,
    createdAt: string = new Date().toISOString(),
    updatedAt: string = new Date().toISOString()
  ) {
    this.id = id;
    this.title = title;
    this.date = date;
    this.time = time;
    this.categoryId = categoryId;
    this.priority = priority;
    this.isCompleted = isCompleted;
    this.repeat = repeat;
    this.remark = remark;
    this.completedDates = completedDates;
    this.endDate = endDate;
    this.goalId = goalId;
    this.reminderType = reminderType;
    this.reminderAdvanceTime = reminderAdvanceTime;
    this.createdAt = createdAt;
    this.updatedAt = updatedAt;
    if (timeBlocks) {
      this.timeBlocks = timeBlocks;
    } else if (time) {
      this.timeBlocks = [new TimeBlock(time, time)];
    } else {
      this.timeBlocks = [];
    }
  }
}
