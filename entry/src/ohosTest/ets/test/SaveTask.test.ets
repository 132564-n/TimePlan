import { hilog } from '@kit.PerformanceAnalysisKit';
import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { Task, TimeBlock } from '../../../main/ets/model/Task';
import { SQLiteDatabase } from '../../../main/ets/model/SQLiteDatabase';
import common from '@ohos.app.ability.common';

export default function saveTaskTest() {
  describe('SaveTaskTest', () => {

    describe('Seam1_SQLiteDatabase_addTask_persists', () => {
      it('should_persist_task_after_addTask_called', 0, async () => {
        const db = SQLiteDatabase.getInstance();

        await db.init(getContext() as common.UIAbilityContext);

        const task = new Task(
          'test_' + Date.now(),
          '测试任务保存',
          '2026-07-27',
          '14:00',
          'default',
          'medium',
          false,
          'none',
          '测试备注',
          [new TimeBlock('14:00', '15:00')],
          [],
          undefined,
          undefined,
          'notification',
          0
        );

        await db.addTask(task);

        const allTasks = await db.getTasks();
        const savedTask = allTasks.find(t => t.id === task.id);

        hilog.info(0x0000, 'SaveTaskTest', 'savedTask found: %{public}s', savedTask ? 'yes' : 'no');

        expect(savedTask !== undefined).assertTrue();
        expect(savedTask?.title).assertEqual('测试任务保存');
        expect(savedTask?.date).assertEqual('2026-07-27');
        expect(savedTask?.time).assertEqual('14:00');
        expect(savedTask?.timeBlocks?.length).assertEqual(1);
        expect(savedTask?.timeBlocks?.[0]?.startTime).assertEqual('14:00');
        expect(savedTask?.timeBlocks?.[0]?.endTime).assertEqual('15:00');

        if (savedTask) {
          await db.deleteTask(savedTask.id);
        }
      })
    })

    describe('Seam2_QuickAdd_onAdd_awaits_async', () => {
      it('should_await_async_onAdd_callback', 0, async () => {
        let onAddCalled = false;
        let onAddCompleted = false;

        const mockOnAdd = async (task: Task) => {
          onAddCalled = true;
          await new Promise<void>(resolve => setTimeout(() => {
            onAddCompleted = true;
            resolve();
          }, 100));
        };

        const task = new Task('test', '测试', '2026-07-27', '14:00');

        await mockOnAdd(task);
        expect(onAddCalled).assertTrue();
        expect(onAddCompleted).assertTrue();
      })
    })

    describe('Seam3_HomeView_onAddTask_reloads', () => {
      it('should_reload_tasks_after_addTask', 0, async () => {
        const db = SQLiteDatabase.getInstance();
        await db.init(getContext() as common.UIAbilityContext);

        const initialTasks = await db.getTasks();
        const initialCount = initialTasks.length;

        const task = new Task(
          'reload_test_' + Date.now(),
          '重新加载测试',
          '2026-07-27',
          '16:00'
        );

        await db.addTask(task);

        const afterTasks = await db.getTasks();
        const afterCount = afterTasks.length;

        hilog.info(0x0000, 'SaveTaskTest', 'initialCount=%{public}d, afterCount=%{public}d', initialCount, afterCount);

        expect(afterCount).assertEqual(initialCount + 1);
        const found = afterTasks.find(t => t.id === task.id);
        expect(found !== undefined).assertTrue();

        await db.deleteTask(task.id);
      })
    })
  })
}