import { Task } from '../model/Task';

export interface DateItem {
  dateStr: string;
  day: number;
  weekday: string;
  isToday: boolean;
}

export class DateUtil {
  static getTodayDateString(): string {
    const date = new Date();
    return DateUtil.formatDate(date);
  }

  static formatDate(date: Date): string {
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    return `${y}-${m}-${d}`;
  }

  static parseDate(dateStr: string): Date {
    return new Date(dateStr);
  }

  static getWeekday(date: Date): string {
    const weekdays = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
    return weekdays[date.getDay()];
  }

  static getNext7Days(): DateItem[] {
    const result: DateItem[] = [];
    const today = new Date();
    today.setHours(0, 0, 0, 0);
    const todayStr = DateUtil.formatDate(today);

    for (let i = 0; i < 7; i++) {
      const d = new Date(today);
      d.setDate(today.getDate() + i);
      const dateStr = DateUtil.formatDate(d);
      result.push({
        dateStr: dateStr,
        day: d.getDate(),
        weekday: DateUtil.getWeekday(d),
        isToday: dateStr === todayStr
      });
    }
    return result;
  }

  static getDaysInMonth(year: number, month: number): number {
    return new Date(year, month + 1, 0).getDate();
  }

  static isTaskOnDate(task: Task, targetDateStr: string): boolean {
    if (!task.date || !targetDateStr) return false;
    let parts = targetDateStr.split('-');
    if (parts.length !== 3) return false;
    let targetDate = new Date(parseInt(parts[0]), parseInt(parts[1]) - 1, parseInt(parts[2]), 0, 0, 0, 0);

    let tParts = task.date.split('-');
    if (tParts.length !== 3) return false;
    let tDate = new Date(parseInt(tParts[0]), parseInt(tParts[1]) - 1, parseInt(tParts[2]), 0, 0, 0, 0);

    if (targetDate.getTime() < tDate.getTime()) {
      return false; // 任务还没开始
    }

    if (task.endDate) {
      let endParts = task.endDate.split('-');
      if (endParts.length === 3) {
        let eDate = new Date(parseInt(endParts[0]), parseInt(endParts[1]) - 1, parseInt(endParts[2]), 23, 59, 59, 999);
        if (targetDate.getTime() > eDate.getTime()) {
          return false; // Beyond end date
        }
      }
    }

    if (task.date === targetDateStr) return true;

    if (task.repeat === 'daily') return true;
    if (task.repeat === 'weekly') {
      return tDate.getDay() === targetDate.getDay();
    }
    if (task.repeat === 'monthly') {
      return tDate.getDate() === targetDate.getDate();
    }
    return false;
  }
}
