import { hilog } from '@kit.PerformanceAnalysisKit';
import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { Task, TimeBlock } from '../../../main/ets/model/Task';
import { SQLiteDatabase } from '../../../main/ets/model/SQLiteDatabase';
import common from '@ohos.app.ability.common';

export default function createTaskTest() {
  describe('CreateTaskTest', () => {

    // ============ Seam 1: Task 模型构造 ============
    describe('Seam1_TaskModel_construction', () => {

      it('should_use_default_values_when_only_required_fields_provided', 0, () => {
        let task = new Task('1', '晨会', '2026-07-27', '09:00');

        expect(task.categoryId).assertEqual('default');
        expect(task.priority).assertEqual('medium');
        expect(task.isCompleted).assertFalse();
        expect(task.repeat).assertEqual('none');
        expect(task.reminderType).assertEqual('notification');
        expect(task.reminderAdvanceTime).assertEqual(0);
      })

      it('should_auto_create_single_timeBlock_from_time', 0, () => {
        let task = new Task('2', '午休', '2026-07-27', '12:00');

        expect(task.timeBlocks.length).assertEqual(1);
        expect(task.timeBlocks[0].startTime).assertEqual('12:00');
        expect(task.timeBlocks[0].endTime).assertEqual('12:00');
      })

      it('should_use_provided_timeBlocks_when_passed', 0, () => {
        let blocks = [
          new TimeBlock('09:00', '10:00'),
          new TimeBlock('14:00', '15:30')
        ];
        let task = new Task('3', '多时段任务', '2026-07-27', '09:00', 'default', 'medium', false, 'none', undefined, blocks);

        expect(task.timeBlocks.length).assertEqual(2);
        expect(task.timeBlocks[0].startTime).assertEqual('09:00');
        expect(task.timeBlocks[0].endTime).assertEqual('10:00');
        expect(task.timeBlocks[1].startTime).assertEqual('14:00');
        expect(task.timeBlocks[1].endTime).assertEqual('15:30');
      })

      it('should_auto_generate_timestamps', 0, () => {
        let task = new Task('4', '时间戳测试', '2026-07-27', '09:00');

        expect(task.createdAt.length > 0).assertTrue();
        expect(task.updatedAt.length > 0).assertTrue();
      })
    })

    // ============ Seam 2: 多时段持久化 ============
    describe('Seam2_MultiBlock_persistence', () => {
      it('should_persist_and_retrieve_multiple_timeblocks', 0, async () => {
        const db = SQLiteDatabase.getInstance();
        await db.init(getContext() as common.UIAbilityContext);

        const blocks = [
          new TimeBlock('09:00', '10:00'),
          new TimeBlock('14:00', '15:30')
        ];
        const task = new Task(
          'multiblock_' + Date.now(),
          '多时段持久化测试',
          '2026-07-27',
          '09:00',
          'default', 'medium', false, 'none',
          '备注', blocks
        );

        await db.addTask(task);

        const allTasks = await db.getTasks();
        const saved = allTasks.find(t => t.id === task.id);

        hilog.info(0x0000, 'CreateTaskTest', 'multiblock saved: %{public}s', saved ? 'yes' : 'no');

        expect(saved !== undefined).assertTrue();
        expect(saved?.timeBlocks?.length).assertEqual(2);
        expect(saved?.timeBlocks?.[0]?.startTime).assertEqual('09:00');
        expect(saved?.timeBlocks?.[0]?.endTime).assertEqual('10:00');
        expect(saved?.timeBlocks?.[1]?.startTime).assertEqual('14:00');
        expect(saved?.timeBlocks?.[1]?.endTime).assertEqual('15:30');

        if (saved) {
          await db.deleteTask(saved.id);
        }
      })
    })

    // ============ Seam 3: 重复规则任务 ============
    describe('Seam3_RepeatRule_persistence', () => {

      it('should_persist_daily_repeat_with_endDate', 0, async () => {
        const db = SQLiteDatabase.getInstance();
        await db.init(getContext() as common.UIAbilityContext);

        const task = new Task(
          'repeat_daily_' + Date.now(),
          '每天站会',
          '2026-07-27',
          '09:30',
          'default', 'medium', false,
          'daily',
          undefined, undefined, [],
          '2026-12-31'
        );

        await db.addTask(task);

        const allTasks = await db.getTasks();
        const saved = allTasks.find(t => t.id === task.id);

        hilog.info(0x0000, 'CreateTaskTest', 'daily repeat saved: %{public}s', saved ? 'yes' : 'no');

        expect(saved !== undefined).assertTrue();
        expect(saved?.repeat).assertEqual('daily');
        expect(saved?.endDate).assertEqual('2026-12-31');

        if (saved) {
          await db.deleteTask(saved.id);
        }
      })

      it('should_persist_weekly_repeat', 0, async () => {
        const db = SQLiteDatabase.getInstance();
        await db.init(getContext() as common.UIAbilityContext);

        const task = new Task(
          'repeat_weekly_' + Date.now(),
          '每周周报',
          '2026-07-27',
          '17:00',
          'default', 'medium', false,
          'weekly'
        );

        await db.addTask(task);

        const allTasks = await db.getTasks();
        const saved = allTasks.find(t => t.id === task.id);

        expect(saved !== undefined).assertTrue();
        expect(saved?.repeat).assertEqual('weekly');

        if (saved) {
          await db.deleteTask(saved.id);
        }
      })

      it('should_persist_monthly_repeat', 0, async () => {
        const db = SQLiteDatabase.getInstance();
        await db.init(getContext() as common.UIAbilityContext);

        const task = new Task(
          'repeat_monthly_' + Date.now(),
          '月度总结',
          '2026-07-27',
          '18:00',
          'default', 'high', false,
          'monthly'
        );

        await db.addTask(task);

        const allTasks = await db.getTasks();
        const saved = allTasks.find(t => t.id === task.id);

        expect(saved !== undefined).assertTrue();
        expect(saved?.repeat).assertEqual('monthly');

        if (saved) {
          await db.deleteTask(saved.id);
        }
      })
    })

    // ============ Seam 4: 提醒字段完整性 ============
    describe('Seam4_ReminderFields_persistence', () => {

      it('should_persist_alarm_type_and_advance_time', 0, async () => {
        const db = SQLiteDatabase.getInstance();
        await db.init(getContext() as common.UIAbilityContext);

        const task = new Task(
          'alarm_' + Date.now(),
          '重要会议闹钟',
          '2026-07-27',
          '10:00',
          'default', 'high', false, 'none',
          undefined, undefined, [], undefined, undefined,
          'alarm',
          15
        );

        await db.addTask(task);

        const allTasks = await db.getTasks();
        const saved = allTasks.find(t => t.id === task.id);

        hilog.info(0x0000, 'CreateTaskTest', 'alarm saved: reminderType=%{public}s, advanceTime=%{public}d',
          saved?.reminderType, saved?.reminderAdvanceTime);

        expect(saved !== undefined).assertTrue();
        expect(saved?.reminderType).assertEqual('alarm');
        expect(saved?.reminderAdvanceTime).assertEqual(15);

        if (saved) {
          await db.deleteTask(saved.id);
        }
      })

      it('should_persist_notification_type_and_zero_advance', 0, async () => {
        const db = SQLiteDatabase.getInstance();
        await db.init(getContext() as common.UIAbilityContext);

        const task = new Task(
          'notif_' + Date.now(),
          '普通通知任务',
          '2026-07-27',
          '11:00',
          'default', 'low', false, 'none',
          undefined, undefined, [], undefined, undefined,
          'notification',
          0
        );

        await db.addTask(task);

        const allTasks = await db.getTasks();
        const saved = allTasks.find(t => t.id === task.id);

        expect(saved !== undefined).assertTrue();
        expect(saved?.reminderType).assertEqual('notification');
        expect(saved?.reminderAdvanceTime).assertEqual(0);

        if (saved) {
          await db.deleteTask(saved.id);
        }
      })

      it('should_persist_all_advance_time_options', 0, async () => {
        const db = SQLiteDatabase.getInstance();
        await db.init(getContext() as common.UIAbilityContext);

        const advances: (0 | 5 | 15 | 30 | 60)[] = [0, 5, 15, 30, 60];
        const createdIds: string[] = [];

        for (const adv of advances) {
          const task = new Task(
            'adv_' + adv + '_' + Date.now(),
            '提前' + adv + '分钟',
            '2026-07-27',
            '14:00',
            'default', 'medium', false, 'none',
            undefined, undefined, [], undefined, undefined,
            'notification',
            adv
          );
          await db.addTask(task);
          createdIds.push(task.id);
        }

        const allTasks = await db.getTasks();

        for (let i = 0; i < advances.length; i++) {
          const saved = allTasks.find(t => t.id === createdIds[i]);
          expect(saved !== undefined).assertTrue();
          expect(saved?.reminderAdvanceTime).assertEqual(advances[i]);
        }

        // Cleanup
        for (const id of createdIds) {
          await db.deleteTask(id);
        }
      })
    })
  })
}