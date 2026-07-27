import preferences from '@ohos.data.preferences';
import { Task, TimeBlock } from './Task';
import { Goal } from './Goal';
import common from '@ohos.app.ability.common';
import { ReminderManager } from '../utils/ReminderManager';

export class Database {
  private static instance: Database;
  private pref: preferences.Preferences | null = null;
  private context: common.UIAbilityContext | null = null;

  private constructor() {}

  static getInstance(): Database {
    if (!Database.instance) {
      Database.instance = new Database();
    }
    return Database.instance;
  }

  async init(context: common.UIAbilityContext) {
    this.context = context;
    try {
      this.pref = await preferences.getPreferences(context, 'timeplan_db');
    } catch (err) {
      console.error('Failed to get preferences', err);
    }
  }

  // ==== Settings ====
  async isNotificationEnabled(): Promise<boolean> {
    if (!this.pref) return true;
    try {
      return await this.pref.get('enableNotification', true) as boolean;
    } catch (e) {
      return true;
    }
  }

  async setNotificationEnabled(enabled: boolean): Promise<void> {
    if (!this.pref) return;
    try {
      await this.pref.put('enableNotification', enabled);
      await this.pref.flush();
    } catch (e) {
      console.error('Failed to save notification preference', e);
    }
    
    let tasks = await this.getTasks();
    if (enabled) {
      for (let t of tasks) {
        await this.refreshTaskReminders(t, true);
      }
    } else {
      for (let t of tasks) {
        await this.cancelTaskReminders(t);
      }
    }
    await this.saveTasks(tasks);
  }

  async isQuotesEnabled(): Promise<boolean> {
    if (!this.pref) return true;
    try {
      return await this.pref.get('enableQuotes', true) as boolean;
    } catch (e) {
      return true;
    }
  }

  async setQuotesEnabled(enabled: boolean): Promise<void> {
    if (!this.pref) return;
    try {
      await this.pref.put('enableQuotes', enabled);
      await this.pref.flush();
    } catch (e) {
      console.error('Failed to save quotes preference', e);
    }
  }

  // ==== Reminders ====
  async cancelTaskReminders(task: Task) {
    if (!task.timeBlocks) return;
    for (let block of task.timeBlocks) {
      if (block.reminderId && block.reminderId > 0) {
        await ReminderManager.cancelReminder(block.reminderId);
        block.reminderId = -1;
      }
    }
  }

  async refreshTaskReminders(task: Task, isEnabled: boolean) {
    if (!isEnabled || !task.timeBlocks || task.isCompleted) return;

    // 先取消该任务之前的提醒
    await this.cancelTaskReminders(task);

    // 只给今天的或者未来的日程加提醒 (基于 task.date)
    let parts = task.date.split('-');
    if (parts.length !== 3) return;
    let year = parseInt(parts[0]);
    let month = parseInt(parts[1]) - 1;
    let day = parseInt(parts[2]);

    for (let block of task.timeBlocks) {
      if (!block.startTime) continue;
      let tParts = block.startTime.split(':');
      if (tParts.length !== 2) continue;
      
      let dateObj = new Date(year, month, day, parseInt(tParts[0]), parseInt(tParts[1]), 0);
      let reminderId = await ReminderManager.addReminder(
        '日程提醒',
        `您的日程「${task.title}」时间到了`,
        dateObj,
        0, // 准时提醒
        task.repeat,
        task.reminderType // 传递提醒方式
      );
      if (reminderId > 0) {
        block.reminderId = reminderId;
      }
    }
  }


  async getTasks(): Promise<Task[]> {
    if (!this.pref) return new Array<Task>();
    let jsonStr = '[]';
    try {
      jsonStr = await this.pref.get('tasks', '[]') as string;
    } catch (err) {
      console.error('Failed to get tasks', err);
    }
    try {
      let parsed = JSON.parse(jsonStr) as Object[];
      let tasks = parsed.map((tObj: Object) => {
        let t = tObj as Record<string, Object>;
        let completedDates = t.completedDates;
        let cDates: string[] = [];
        if (Array.isArray(completedDates)) {
           cDates = [...completedDates];
        }

        return new Task(
          t.id as string,
          t.title as string,
          t.date as string,
          t.time as string,
          t.categoryId as string,
          t.priority as 'high' | 'medium' | 'low',
          t.isCompleted as boolean,
          t.repeat as 'none' | 'daily' | 'weekly' | 'monthly',
          t.remark as string,
          t.timeBlocks ? (t.timeBlocks as Object[]).map((bObj: Object) => {
            let b = bObj as Record<string, Object>;
            return new TimeBlock(b.startTime as string, b.endTime as string, b.reminderId as number);
          }) : undefined,
          cDates,
          t.endDate as string,
          t.goalId as string,
          (t.reminderType as 'notification' | 'alarm') || 'notification',
          ((t.reminderAdvanceTime as number) || 0) as 0 | 5 | 15 | 30 | 60,
          t.createdAt as string,
          t.updatedAt as string
        );
      });
      return tasks;
    } catch (e) {
      return new Array<Task>();
    }
  }

  async saveTasks(tasks: Task[]): Promise<void> {
    if (!this.pref) return;
    let jsonStr = JSON.stringify(tasks);
    try {
      await this.pref.put('tasks', jsonStr);
      await this.pref.flush();
    } catch (err) {
      console.error('Failed to save tasks', err);
    }
  }

  async addTask(task: Task): Promise<void> {
    let tasks = await this.getTasks();
    let enabled = await this.isNotificationEnabled();
    await this.refreshTaskReminders(task, enabled);
    let cDates = task.completedDates ? [...task.completedDates] : [];
    tasks.push(new Task(
      task.id,
      task.title,
      task.date,
      task.time,
      task.categoryId,
      task.priority,
      task.isCompleted,
      task.repeat,
      task.remark,
      task.timeBlocks ? task.timeBlocks.map(b => new TimeBlock(b.startTime, b.endTime, b.reminderId)) : undefined,
      cDates,
      task.endDate,
      task.goalId,
      task.reminderType,
      task.reminderAdvanceTime,
      task.createdAt,
      task.updatedAt
    ));
    await this.saveTasks(tasks);
  }

  async updateTask(task: Task): Promise<void> {
    let tasks = await this.getTasks();
    let index = tasks.findIndex(t => t.id === task.id);
    if (index >= 0) {
      let enabled = await this.isNotificationEnabled();
      
      // 取消旧的提醒并注册新提醒
      let oldTask = tasks[index];
      await this.cancelTaskReminders(oldTask);
      await this.refreshTaskReminders(task, enabled);
      
      let cDates = task.completedDates ? [...task.completedDates] : [];
      tasks[index] = new Task(
        task.id,
        task.title,
        task.date,
        task.time,
        task.categoryId,
        task.priority,
        task.isCompleted,
        task.repeat,
        task.remark,
        task.timeBlocks ? task.timeBlocks.map(b => new TimeBlock(b.startTime, b.endTime, b.reminderId)) : undefined,
        cDates,
        task.endDate,
        task.goalId,
        task.reminderType,
        task.reminderAdvanceTime,
        task.createdAt,
        task.updatedAt
      );
      await this.saveTasks(tasks);
    }
  }

  async deleteTask(taskId: string): Promise<void> {
    let tasks = await this.getTasks();
    let index = tasks.findIndex(t => t.id === taskId);
    if (index >= 0) {
      await this.cancelTaskReminders(tasks[index]);
      tasks.splice(index, 1);
      await this.saveTasks(tasks);
    }
  }

  async getGoals(): Promise<Goal[]> {
    if (!this.pref) return new Array<Goal>();
    let jsonStr = '[]';
    try {
      jsonStr = await this.pref.get('goals', '[]') as string;
    } catch (err) {
      console.error('Failed to get goals', err);
    }
    try {
      let goals = JSON.parse(jsonStr) as Goal[];
      return goals;
    } catch (e) {
      return new Array<Goal>();
    }
  }

  async saveGoals(goals: Goal[]): Promise<void> {
    if (!this.pref) return;
    let jsonStr = JSON.stringify(goals);
    try {
      await this.pref.put('goals', jsonStr);
      await this.pref.flush();
    } catch (err) {
      console.error('Failed to save goals', err);
    }
  }

  async addGoal(goal: Goal): Promise<void> {
    let goals = await this.getGoals();
    goals.push(goal);
    await this.saveGoals(goals);
  }

  async updateGoal(goal: Goal): Promise<void> {
    let goals = await this.getGoals();
    let index = goals.findIndex(g => g.id === goal.id);
    if (index >= 0) {
      goals[index] = goal;
      await this.saveGoals(goals);
    }
  }

  async deleteGoal(goalId: string): Promise<void> {
    let goals = await this.getGoals();
    goals = goals.filter(g => g.id !== goalId);
    await this.saveGoals(goals);
  }
}
