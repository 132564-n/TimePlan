import { Task, TimeBlock } from '../model/Task';

export interface TimeRange {
  startHour: number;
  endHour: number;
}

export interface TaskPosition {
  top: number;
  height: number;
}

export class TimelineUtils {
  static calculateTimeRange(tasks: Task[]): TimeRange {
    if (!tasks || tasks.length === 0) {
      return { startHour: 8, endHour: 22 };
    }

    let earliestStart = 24;
    let latestEnd = 0;

    for (let i = 0; i < tasks.length; i++) {
      const task = tasks[i];
      if (task.timeBlocks && task.timeBlocks.length > 0) {
        for (let j = 0; j < task.timeBlocks.length; j++) {
          const block = task.timeBlocks[j];
          const startH = TimelineUtils.timeToHours(block.startTime);
          const endH = TimelineUtils.timeToHours(block.endTime);

          if (startH < earliestStart) {
            earliestStart = startH;
          }
          if (endH > latestEnd) {
            latestEnd = endH;
          }
        }
      } else if (task.time) {
        const startH = TimelineUtils.timeToHours(task.time);
        const endH = startH + 1;

        if (startH < earliestStart) {
          earliestStart = startH;
        }
        if (endH > latestEnd) {
          latestEnd = endH;
        }
      }
    }

    if (earliestStart >= latestEnd) {
      // 单点任务：以该时间点为中心扩展范围
      let center = earliestStart;
      let startHour = Math.floor(center) - 1;
      let endHour = Math.ceil(center) + 1;
      if (startHour < 0) startHour = 0;
      if (endHour > 24) endHour = 24;
      if (endHour - startHour < 2) {
        endHour = startHour + 2;
        if (endHour > 24) {
          endHour = 24;
          startHour = 22;
        }
      }
      return { startHour: startHour, endHour: endHour };
    }

    let startHour = Math.floor(earliestStart) - 1;
    let endHour = Math.ceil(latestEnd) + 1;

    if (startHour < 0) startHour = 0;
    if (endHour > 24) endHour = 24;

    if (endHour - startHour < 2) {
      endHour = startHour + 2;
      if (endHour > 24) {
        endHour = 24;
        startHour = 22;
      }
    }

    return { startHour: startHour, endHour: endHour };
  }

  static calculateTaskPosition(block: TimeBlock, range: TimeRange, pixelsPerHour: number): TaskPosition {
    const startH = TimelineUtils.timeToHours(block.startTime);
    const endH = TimelineUtils.timeToHours(block.endTime);

    const rangeHours = range.endHour - range.startHour;
    if (rangeHours <= 0) {
      return { top: 0, height: pixelsPerHour };
    }

    let top = (startH - range.startHour) * pixelsPerHour;
    let height = (endH - startH) * pixelsPerHour;

    if (top < 0) {
      height = height + top;
      top = 0;
    }

    const totalHeight = rangeHours * pixelsPerHour;
    if (top + height > totalHeight) {
      height = totalHeight - top;
    }

    if (height < 20) {
      height = 20;
    }

    return { top: top, height: height };
  }

  static timeToHours(timeStr: string): number {
    if (!timeStr || timeStr.indexOf(':') < 0) {
      return 0;
    }
    const parts = timeStr.split(':');
    const hour = parseInt(parts[0], 10);
    const min = parseInt(parts[1], 10);
    return hour + min / 60;
  }

  static formatHour(hour: number): string {
    const h = Math.floor(hour);
    return (h < 10 ? '0' + h : '' + h) + ':00';
  }

  static getDurationMinutes(block: TimeBlock): number {
    const startH = TimelineUtils.timeToHours(block.startTime);
    const endH = TimelineUtils.timeToHours(block.endTime);
    const diff = endH - startH;
    if (diff <= 0) return 0;
    return Math.round(diff * 60);
  }

  static formatDuration(minutes: number): string {
    if (minutes <= 0) return '0分钟';
    const hours = Math.floor(minutes / 60);
    const mins = minutes % 60;
    if (hours === 0) {
      return mins + '分钟';
    }
    if (mins === 0) {
      return hours + '小时';
    }
    return hours + '小时' + mins + '分钟';
  }

  static hasTimeConflict(block1: TimeBlock, block2: TimeBlock): boolean {
    const s1 = TimelineUtils.timeToHours(block1.startTime);
    const e1 = TimelineUtils.timeToHours(block1.endTime);
    const s2 = TimelineUtils.timeToHours(block2.startTime);
    const e2 = TimelineUtils.timeToHours(block2.endTime);
    // 重叠条件：s1 < e2 && s2 < e1
    return s1 < e2 && s2 < e1;
  }

  static formatTimeRange(block: TimeBlock): string {
    if (block.startTime === block.endTime) {
      return block.startTime;
    }
    return block.startTime + '-' + block.endTime;
  }
}
