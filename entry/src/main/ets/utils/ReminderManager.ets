import reminderAgentManager from '@ohos.reminderAgentManager';
import notificationManager from '@ohos.notificationManager';
import common from '@ohos.app.ability.common';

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

  // 发送一条即时通知，用于测试系统通知通道是否被拦截
  static async sendTestNotification() {
    try {
      let notificationRequest: notificationManager.NotificationRequest = {
        id: Math.floor(Math.random() * 10000),
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: '✅ 通知通道正常',
            text: '您已成功保存日程。如果能看到这条，说明模拟器通知未被拦截！',
            additionalText: '即时系统测试'
          }
        }
      };
      await notificationManager.publish(notificationRequest);
    } catch (e) {
      console.error('ReminderManager', 'Test notification failed: ' + JSON.stringify(e));
    }
  }

  static async addReminder(title: string, content: string, date: Date, timeOffsetMins: number = 5, repeat: string = 'none'): Promise<number> {
    // 每次保存日程时，主动发送一条即时系统通知，用来验证通知系统是否正常工作
    ReminderManager.sendTestNotification();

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
    
    // 对于时间已经过去的，统一往后推 15 秒以便测试
    if (targetTime < Date.now()) {
      targetTime = Date.now() + 15000;
    }
    
    let reminderConfig: reminderAgentManager.ReminderRequestCalendar | reminderAgentManager.ReminderRequestAlarm | reminderAgentManager.ReminderRequestTimer;
    let targetDate = new Date(targetTime);

    if (repeat === 'none') {
      // 【核心修改】：单次提醒采用 Timer 倒计时机制，彻底绕开 Calendar 偶尔对不准秒数漏报的 Bug
      let triggerSeconds = Math.max(1, Math.floor((targetTime - Date.now()) / 1000));
      let timerReminder: reminderAgentManager.ReminderRequestTimer = {
        reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_TIMER,
        triggerTimeInSeconds: triggerSeconds,
        actionButton: [
          { title: '我知道了', type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE }
        ],
        wantAgent: { pkgName: 'Time.Isle.book', abilityName: 'EntryAbility' },
        maxScreenWantAgent: { pkgName: 'Time.Isle.book', abilityName: 'EntryAbility' },
        ringDuration: 5,
        title: title,
        content: content,
        expiredContent: content,
        notificationId: Math.floor(Math.random() * 100000),
        slotType: notificationManager.SlotType.SOCIAL_COMMUNICATION
      };
      reminderConfig = timerReminder;

      // 【双保险兜底】：由于模拟器系统的后台提醒代理经常罢工，这里同时埋一个应用内的定时器。
      // 只要应用没被彻底杀死（通常测试时都在后台），就能直接调用 notificationManager 发出真实通知。
      setTimeout(() => {
        try {
          let fallbackRequest: notificationManager.NotificationRequest = {
            id: timerReminder.notificationId,
            content: {
              notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
              normal: {
                title: title,
                text: content,
                additionalText: '日程提醒(应用内兜底)'
              }
            }
          };
          notificationManager.publish(fallbackRequest);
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

      let alarmReminder: reminderAgentManager.ReminderRequestAlarm = {
        reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_ALARM,
        hour: targetDate.getHours(),
        minute: targetDate.getMinutes(),
        daysOfWeek: daysOfWeek,
        actionButton: [
          { title: '我知道了', type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE }
        ],
        wantAgent: { pkgName: 'Time.Isle.book', abilityName: 'EntryAbility' },
        ringDuration: 5,
        title: title,
        content: content,
        expiredContent: content,
        notificationId: Math.floor(Math.random() * 100000)
      };
      reminderConfig = alarmReminder;
    } else {
      let calReminder: reminderAgentManager.ReminderRequestCalendar = {
        reminderType: reminderAgentManager.ReminderType.REMINDER_TYPE_CALENDAR,
        dateTime: {
          year: targetDate.getFullYear(),
          month: targetDate.getMonth() + 1,
          day: targetDate.getDate(),
          hour: targetDate.getHours(),
          minute: targetDate.getMinutes(),
          second: 0 // 置0以保证兼容
        },
        actionButton: [
          { title: '我知道了', type: reminderAgentManager.ActionButtonType.ACTION_BUTTON_TYPE_CLOSE }
        ],
        wantAgent: { pkgName: 'Time.Isle.book', abilityName: 'EntryAbility' },
        ringDuration: 5,
        title: title,
        content: content,
        expiredContent: content,
        notificationId: Math.floor(Math.random() * 100000)
      };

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
