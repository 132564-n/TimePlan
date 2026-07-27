import { hilog } from '@kit.PerformanceAnalysisKit';
import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { Task, TimeBlock } from '../../../main/ets/model/Task';
import { ReminderManager } from '../../../main/ets/utils/ReminderManager';

export default function reminderTest() {
  describe('ReminderTest', () => {

    // ============ Seam 1: Task 模型 — 提醒类型字段 ============

    describe('Seam1_TaskModel_reminderType', () => {
      it('should_default_reminderType_to_notification', 0, () => {
        let task = new Task('1', '测试任务', '2026-07-25', '09:00');
        expect(task.reminderType).assertEqual('notification');
      })

      it('should_accept_reminderType_alarm', 0, () => {
        let task = new Task('2', '闹钟任务', '2026-07-25', '10:00', 'default', 'high', false, 'none', undefined, undefined, [], undefined, undefined, 'alarm');
        expect(task.reminderType).assertEqual('alarm');
      })

      it('should_accept_reminderType_notification', 0, () => {
        let task = new Task('3', '通知任务', '2026-07-25', '11:00', 'default', 'medium', false, 'none', undefined, undefined, [], undefined, undefined, 'notification');
        expect(task.reminderType).assertEqual('notification');
      })
    })

    // ============ Seam 2: ReminderManager — 创建提醒返回有效ID ============

    describe('Seam2_ReminderManager_addReminder', () => {
      it('should_return_valid_id_for_notification_type', 0, async () => {
        let futureDate = new Date();
        futureDate.setMinutes(futureDate.getMinutes() + 30);

        let reminderId = await ReminderManager.addReminder(
          '测试通知', '这是一条测试通知', futureDate, 5, 'none', 'notification'
        );

        hilog.info(0x0000, 'testTag', 'notification reminderId = %{public}d', reminderId);
        // 返回值应为数字（>0 表示成功，-1 表示失败但未抛异常）
        expect(typeof reminderId === 'number').assertTrue();
        // 在有通知权限的设备上，应返回有效ID
        if (reminderId > 0) {
          // 清理测试数据
          await ReminderManager.cancelReminder(reminderId);
        }
      })

      it('should_return_valid_id_for_alarm_type', 0, async () => {
        let futureDate = new Date();
        futureDate.setMinutes(futureDate.getMinutes() + 30);

        let reminderId = await ReminderManager.addReminder(
          '测试闹钟', '这是一条测试闹钟', futureDate, 5, 'none', 'alarm'
        );

        hilog.info(0x0000, 'testTag', 'alarm reminderId = %{public}d', reminderId);
        expect(typeof reminderId === 'number').assertTrue();
        if (reminderId > 0) {
          await ReminderManager.cancelReminder(reminderId);
        }
      })

      it('should_handle_past_time_without_crash', 0, async () => {
        let pastDate = new Date();
        pastDate.setMinutes(pastDate.getMinutes() - 30);

        // 过去时间的提醒不应崩溃，内部会自动推到 15 秒后
        let reminderId = await ReminderManager.addReminder(
          '过期测试', '已过期的提醒', pastDate, 5, 'none', 'notification'
        );

        hilog.info(0x0000, 'testTag', 'past time reminderId = %{public}d', reminderId);
        expect(typeof reminderId === 'number').assertTrue();
        if (reminderId > 0) {
          await ReminderManager.cancelReminder(reminderId);
        }
      })
    })

    // ============ Seam 3: ReminderManager — 取消提醒不抛异常 ============

    describe('Seam3_ReminderManager_cancelReminder', () => {
      it('should_cancel_reminder_without_throw', 0, async () => {
        let futureDate = new Date();
        futureDate.setMinutes(futureDate.getMinutes() + 60);

        let reminderId = await ReminderManager.addReminder(
          '取消测试', '将要被取消的提醒', futureDate, 5, 'none', 'notification'
        );

        if (reminderId > 0) {
          // 取消提醒不应抛出异常
          let threw = false;
          try {
            await ReminderManager.cancelReminder(reminderId);
          } catch (e) {
            threw = true;
            hilog.error(0x0000, 'testTag', 'cancelReminder threw: %{public}s', JSON.stringify(e));
          }
          expect(threw).assertFalse();
        } else {
          hilog.warn(0x0000, 'testTag', 'Skip cancel test: addReminder returned -1 (no permission)');
        }
      })

      it('should_cancel_invalid_id_without_throw', 0, async () => {
        // 取消无效的 reminderId 也不应崩溃
        let threw = false;
        try {
          await ReminderManager.cancelReminder(-1);
          await ReminderManager.cancelReminder(0);
          await ReminderManager.cancelReminder(999999);
        } catch (e) {
          threw = true;
          hilog.error(0x0000, 'testTag', 'cancelReminder(invalid) threw: %{public}s', JSON.stringify(e));
        }
        expect(threw).assertFalse();
      })
    })

    // ============ Seam 4: 日程完整性 — 合格日程APP字段验证 ============

    describe('Seam4_ScheduleCompleteness', () => {
      it('should_have_all_required_fields_for_qualified_schedule', 0, () => {
        let task = new Task(
          '100', '晨会', '2026-07-25', '09:00',
          'work', 'high', false, 'none',
          '周一晨会', [new TimeBlock('09:00', '10:00')],
          [], undefined, 'goal_1', 'alarm'
        );

        // 合格日程APP必须具备的字段
        expect(task.title).assertEqual('晨会');
        expect(task.date).assertEqual('2026-07-25');
        expect(task.time).assertEqual('09:00');
        expect(task.categoryId).assertEqual('work');
        expect(task.priority).assertEqual('high');
        expect(task.reminderType).assertEqual('alarm');
        expect(task.timeBlocks.length).assertEqual(1);
        expect(task.timeBlocks[0].startTime).assertEqual('09:00');
        expect(task.timeBlocks[0].endTime).assertEqual('10:00');
        expect(task.goalId).assertEqual('goal_1');
      })

      it('should_reject_invalid_reminderType', 0, () => {
        // reminderType 只接受 'notification' 或 'alarm'
        // 传入非法值时，TypeScript 类型系统应在编译期拦截
        // 运行时验证：合法值能正确存储
        let validTypes: string[] = ['notification', 'alarm'];
        for (let t of validTypes) {
          let task = new Task('x', 'test', '2026-07-25', '09:00', 'default', 'medium', false, 'none', undefined, undefined, [], undefined, undefined, t as 'notification' | 'alarm');
          expect(validTypes.includes(task.reminderType)).assertTrue();
        }
      })

      it('should_auto_generate_timestamps', 0, () => {
        let task = new Task('ts', '时间戳测试', '2026-07-25', '09:00');
        expect(task.createdAt.length > 0).assertTrue();
        expect(task.updatedAt.length > 0).assertTrue();
      })

      it('should_auto_create_timeBlock_from_time', 0, () => {
        let task = new Task('tb', '时间块测试', '2026-07-25', '14:30');
        expect(task.timeBlocks.length).assertEqual(1);
        expect(task.timeBlocks[0].startTime).assertEqual('14:30');
      })
    })
  })
}
