import reminderAgentManager from '@ohos.reminderAgentManager';
import notificationManager from '@ohos.notificationManager';
import common from '@ohos.app.ability.common';

class ActionBtn implements reminderAgentManager.ActionButton {
  title: string;
  type: reminderAgentManager.ActionButtonType;
  constructor(title: string, type: reminderAgentManager.ActionButtonType) {
    this.title = title;
    this.type = type;
  }
}

class DateTimeInfo implements reminderAgentManager.LocalDateTime {
  year: number;
  month: number;
  day: number;
  hour: number;
  minute: number;
  second?: number;
  constructor(year: number, month: number, day: number, hour: number, minute: number, second: number) {
    this.year = year;
    this.month = month;
    this.day = day;
    this.hour = hour;
    this.minute = minute;
    this.second = second;
  }
}

class NotificationBasic {
  title: string;
  text: string;
  additionalText: string;
  constructor(title: string, text: string, additionalText: string) {
    this.title = title;
    this.text = text;
    this.additionalText = additionalText;
  }
}

class NotificationContentObj {
  notificationContentType: notificationManager.ContentType;
  normal?: NotificationBasic;
  constructor(type: notificationManager.ContentType, normal: NotificationBasic) {
    this.notificationContentType = type;
    this.normal = normal;
  }
}

class NotificationReq {
  id?: number;
  content: NotificationContentObj;
  slotType?: number;
  constructor(id: number, content: NotificationContentObj, slotType?: number) {
    this.id = id;
    this.content = content;
    this.slotType = slotType;
  }
}

class WantAgentInfo implements reminderAgentManager.WantAgent {
  pkgName: string;
  abilityName: string;
  parameters?: Record<string, Object>;
  constructor(pkgName: string, abilityName: string, parameters: Record<string, Object>) {
    this.pkgName = pkgName;
    this.abilityName = abilityName;
    this.parameters = parameters;
  }
}

class TimerReminderReq implements reminderAgentManager.ReminderRequestTimer {
  reminderType: reminderAgentManager.ReminderType;
  triggerTimeInSeconds: number;
  actionButton?: [reminderAgentManager.ActionButton, reminderAgentManager.ActionButton?] | [reminderAgentManager.ActionButton];
  wantAgent?: reminderAgentManager.WantAgent;
  maxScreenWantAgent?: reminderAgentManager.MaxScreenWantAgent;
  ringDuration?: number;
  title?: string;
  content?: string;
  expiredContent?: string;
  notificationId?: number;
  slotType?: notificationManager.SlotType;

  constructor(
    triggerTimeInSeconds: number,
    actionButton: [reminderAgentManager.ActionButton],
    wantAgent: reminderAgentManager.WantAgent,
    maxScreenWantAgent: reminderAgentManager.MaxScreenWantAgent | undefined,
    ringDuration: number,
    title: string,
    content: string,
    expiredContent: string,
    notificationId: number,
    slotType: notificationManager.SlotType
  ) {
    this.reminderType = reminderAgentManager.ReminderType.REMINDER_TYPE_TIMER;
    this.triggerTimeInSeconds = triggerTimeInSeconds;
    this.actionButton = actionButton;
    this.wantAgent = wantAgent;
    this.maxScreenWantAgent = maxScreenWantAgent;
    this.ringDuration = ringDuration;
    this.title = title;
    this.content = content;
    this.expiredContent = expiredContent;
    this.notificationId = notificationId;
    this.slotType = slotType;
  }
}

class AlarmReminderReq implements reminderAgentManager.ReminderRequestAlarm {
  reminderType: reminderAgentManager.ReminderType;
  hour: number;
  minute: number;
  daysOfWeek: Array<number>;
  actionButton?: [reminderAgentManager.ActionButton, reminderAgentManager.ActionButton?] | [reminderAgentManager.ActionButton];
  wantAgent?: reminderAgentManager.WantAgent;
  maxScreenWantAgent?: reminderAgentManager.MaxScreenWantAgent;
  ringDuration?: number;
  title?: string;
  content?: string;
  expiredContent?: string;
  notificationId?: number;
  slotType?: notificationManager.SlotType;

  constructor(
    hour: number,
    minute: number,
    daysOfWeek: Array<number>,
    actionButton: [reminderAgentManager.ActionButton],
    wantAgent: reminderAgentManager.WantAgent,
    maxScreenWantAgent: reminderAgentManager.MaxScreenWantAgent | undefined,
    ringDuration: number,
    title: string,
    content: string,
    expiredContent: string,
    notificationId: number,
    slotType: notificationManager.SlotType
  ) {
    this.reminderType = reminderAgentManager.ReminderType.REMINDER_TYPE_ALARM;
    this.hour = hour;
    this.minute = minute;
    this.daysOfWeek = daysOfWeek;
    this.actionButton = actionButton;
    this.wantAgent = wantAgent;
    this.maxScreenWantAgent = maxScreenWantAgent;
    this.ringDuration = ringDuration;
    this.title = title;
    this.content = content;
    this.expiredContent = expiredContent;
    this.notificationId = notificationId;
    this.slotType = slotType;
  }
}

class CalendarReminderReq implements reminderAgentManager.ReminderRequestCalendar {
  reminderType: reminderAgentManager.ReminderType;
  dateTime: reminderAgentManager.LocalDateTime;
  repeatMonths?: Array<number>;
  repeatDays?: Array<number>;
  actionButton?: [reminderAgentManager.ActionButton, reminderAgentManager.ActionButton?] | [reminderAgentManager.ActionButton];
  wantAgent?: reminderAgentManager.WantAgent;
  maxScreenWantAgent?: reminderAgentManager.MaxScreenWantAgent;
  ringDuration?: number;
  title?: string;
  content?: string;
  expiredContent?: string;
  notificationId?: number;
  slotType?: notificationManager.SlotType;

  constructor(
    dateTime: reminderAgentManager.LocalDateTime,
    actionButton: [reminderAgentManager.ActionButton],
    wantAgent: reminderAgentManager.WantAgent,
    maxScreenWantAgent: reminderAgentManager.MaxScreenWantAgent | undefined,
    ringDuration: number,
    title: string,
    content: string,
    expiredContent: string,
    notificationId: number,
    slotType: notificationManager.SlotType
  ) {
    this.reminderType = reminderAgentManager.ReminderType.REMINDER_TYPE_CALENDAR;
    this.dateTime = dateTime;
    this.actionButton = actionButton;
    this.wantAgent = wantAgent;
    this.maxScreenWantAgent = maxScreenWantAgent;
    this.ringDuration = ringDuration;
    this.title = title;
    this.content = content;
    this.expiredContent = expiredContent;
    this.notificationId = notificationId;
    this.slotType = slotType;
  }
}

export class ReminderManager {
  static async requestNotificationPermission(context: common.UIAbilityContext): Promise<boolean> {
    try {
      await notificationManager.requestEnableNotification(context);
      return true;
    } catch (err) {
      console.error('ReminderManager', 'requestEnableNotification error ' + JSON.stringify(err));
      return false;
    }
  }

  static async addReminder(title: string, content: string, date: Date, timeOffsetMins: number = 0, repeat: string = 'none', reminderType: 'notification' | 'alarm' = 'notification'): Promise<number> {
    try {
      let validReminders = await reminderAgentManager.getValidReminders();
      console.info('ReminderManager', `Current reminders count: ${validReminders.length}`);
      if (validReminders.length >= 10) {
        console.info('ReminderManager', `Approaching limit, cleaning up all reminders...`);
        await reminderAgentManager.cancelAllReminders();
      }
    } catch (e) {
      console.error('ReminderManager', 'getValidReminders error: ' + JSON.stringify(e));
    }

    let targetTime = date.getTime() - timeOffsetMins * 60000;

    if (targetTime < Date.now()) {
      targetTime = Date.now() + 15000;
    }

    let reminderConfig: reminderAgentManager.ReminderRequestCalendar | reminderAgentManager.ReminderRequestAlarm | reminderAgentManager.ReminderRequestTimer;
    let targetDate = new Date(targetTime);

    let wantParams: Record<string, Object> = {
      'action': reminderType === 'alarm' ? 'ALARM_RING' : 'NOTIFICATION',
      'title': title,
      'content': content,
      'snooze': false
    };

    let wantAgentInfo = new WantAgentInfo(
      'Time.Isle.book',
      'EntryAbility',
      wantParams
    );

    let maxScreenWantAgentInfo = new WantAgentInfo(
      'Time.Isle.book',
      'EntryAbility',
      {
        'action': 'ALARM_RING',
        'title': title,
        'content': content,
        'snooze': false
      }
    );

    if (repeat === 'none') {
      let triggerSeconds = Math.max(1, Math.floor((targetTime - Date.now()) / 1000));
      let actionBtn = new ActionBtn('稍后提醒', reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_SNOOZE);
      let notifId = Math.floor(Math.random() * 100000);

      let timerReminder = new TimerReminderReq(
        triggerSeconds,
        [actionBtn],
        wantAgentInfo,
        reminderType === 'alarm' ? maxScreenWantAgentInfo : undefined,
        reminderType === 'alarm' ? 60 : 5,
        title,
        content,
        content,
        notifId,
        notificationManager.SlotType.SOCIAL_COMMUNICATION
      );
      reminderConfig = timerReminder;

      setTimeout(() => {
        try {
          let basicContent = new NotificationBasic(title, content, reminderType === 'alarm' ? '⏰ 闹钟提醒' : '📅 日程提醒');
          let notifContent = new NotificationContentObj(notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT, basicContent);
          let fallbackRequest = new NotificationReq(
            timerReminder.notificationId || 0,
            notifContent,
            notificationManager.SlotType.SOCIAL_COMMUNICATION
          );
          notificationManager.publish(fallbackRequest as notificationManager.NotificationRequest);
        } catch (e) {
          console.error('ReminderManager', 'Fallback notification failed: ' + JSON.stringify(e));
        }
      }, triggerSeconds * 1000);

    } else if (repeat === 'daily' || repeat === 'weekly') {
      let daysOfWeek: number[] = [];
      if (repeat === 'daily') {
        daysOfWeek = [1, 2, 3, 4, 5, 6, 7];
      } else if (repeat === 'weekly') {
        let day = targetDate.getDay();
        daysOfWeek = [day === 0 ? 7 : day];
      }

      let alarmReminder = new AlarmReminderReq(
        targetDate.getHours(),
        targetDate.getMinutes(),
        daysOfWeek,
        [new ActionBtn('稍后提醒', reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_SNOOZE)],
        wantAgentInfo,
        reminderType === 'alarm' ? maxScreenWantAgentInfo : undefined,
        reminderType === 'alarm' ? 60 : 5,
        title,
        content,
        content,
        Math.floor(Math.random() * 100000),
        notificationManager.SlotType.SOCIAL_COMMUNICATION
      );
      reminderConfig = alarmReminder;
    } else {
      let dt = new DateTimeInfo(
        targetDate.getFullYear(),
        targetDate.getMonth() + 1,
        targetDate.getDate(),
        targetDate.getHours(),
        targetDate.getMinutes(),
        0
      );
      let calReminder = new CalendarReminderReq(
        dt,
        [new ActionBtn('稍后提醒', reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_SNOOZE)],
        wantAgentInfo,
        reminderType === 'alarm' ? maxScreenWantAgentInfo : undefined,
        reminderType === 'alarm' ? 60 : 5,
        title,
        content,
        content,
        Math.floor(Math.random() * 100000),
        notificationManager.SlotType.SOCIAL_COMMUNICATION
      );

      if (repeat === 'monthly') {
        calReminder.repeatMonths = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
        calReminder.repeatDays = [targetDate.getDate()];
      }

      reminderConfig = calReminder;
    }

    try {
      let reminderId = await reminderAgentManager.publishReminder(reminderConfig);
      console.info('ReminderManager', `提醒设置成功: ID=${reminderId}, 时间=${targetDate.getHours()}:${targetDate.getMinutes()}:${targetDate.getSeconds()}`);
      return reminderId;
    } catch (err) {
      console.error('ReminderManager', 'publishReminder error: ' + JSON.stringify(err));

      let errMsg = (err as Error).message || '';
      if (errMsg.includes('exceeds the limit')) {
        try {
          await reminderAgentManager.cancelAllReminders();
          let reminderId = await reminderAgentManager.publishReminder(reminderConfig);
          return reminderId;
        } catch (retryErr) {
          console.error('ReminderManager', 'publishReminder retry error: ' + JSON.stringify(retryErr));
          return -1;
        }
      }

      return -1;
    }
  }

  static async snoozeReminder(title: string, content: string, snoozeMinutes: number = 5): Promise<number> {
    let targetTime = Date.now() + snoozeMinutes * 60000;
    let targetDate = new Date(targetTime);

    let wantParams: Record<string, Object> = {
      'action': 'ALARM_RING',
      'title': title,
      'content': content,
      'snooze': true
    };

    let wantAgentInfo = new WantAgentInfo(
      'Time.Isle.book',
      'EntryAbility',
      wantParams
    );

    let maxScreenWantAgentInfo = new WantAgentInfo(
      'Time.Isle.book',
      'EntryAbility',
      {
        'action': 'ALARM_RING',
        'title': title,
        'content': content,
        'snooze': true
      }
    );

    let triggerSeconds = Math.max(1, Math.floor((targetTime - Date.now()) / 1000));
    let actionBtn = new ActionBtn('稍后提醒', reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_SNOOZE);
    let notifId = Math.floor(Math.random() * 100000);

    let timerReminder = new TimerReminderReq(
      triggerSeconds,
      [actionBtn],
      wantAgentInfo,
      maxScreenWantAgentInfo,
      60,
      title,
      content,
      content,
      notifId,
      notificationManager.SlotType.SOCIAL_COMMUNICATION
    );

    try {
      let reminderId = await reminderAgentManager.publishReminder(timerReminder);
      console.info('ReminderManager', `稍后提醒设置成功: ID=${reminderId}, ${snoozeMinutes}分钟后`);
      return reminderId;
    } catch (err) {
      console.error('ReminderManager', 'snoozeReminder error: ' + JSON.stringify(err));
      return -1;
    }
  }

  static async cancelReminder(reminderId: number) {
    if (reminderId !== undefined && reminderId > 0) {
      try {
        await reminderAgentManager.cancelReminder(reminderId);
      } catch (err) {
        console.error('ReminderManager', 'cancelReminder error: ' + JSON.stringify(err));
      }
    }
  }
}
