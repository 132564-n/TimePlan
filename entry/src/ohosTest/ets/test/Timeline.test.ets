import { describe, it, expect } from '@ohos/hypium';
import { Task, TimeBlock } from '../../../main/ets/model/Task';
import { TimelineUtils, TimeRange } from '../../../main/ets/utils/TimelineUtils';

export default function timelineTest() {
  describe('TimelineTest', () => {

    describe('Seam1_calculateTimeRange', () => {
      it('should_return_default_8_to_22_when_no_tasks', 0, () => {
        let range: TimeRange = TimelineUtils.calculateTimeRange([]);
        expect(range.startHour).assertEqual(8);
        expect(range.endHour).assertEqual(22);
      })

      it('should_extend_1_hour_before_earliest_and_after_latest', 0, () => {
        let tasks: Task[] = [
          new Task('1', '早会', '2026-07-27', '09:00', 'default', 'high', false,
            'none', undefined, [new TimeBlock('09:00', '10:00')], [], undefined, undefined, 'notification'),
          new Task('2', '晚会', '2026-07-27', '16:00', 'default', 'medium', false,
            'none', undefined, [new TimeBlock('16:00', '17:00')], [], undefined, undefined, 'notification')
        ];
        let range: TimeRange = TimelineUtils.calculateTimeRange(tasks);
        expect(range.startHour).assertEqual(8);
        expect(range.endHour).assertEqual(18);
      })

      it('should_handle_single_task', 0, () => {
        let tasks: Task[] = [
          new Task('1', '工作', '2026-07-27', '10:00', 'default', 'high', false,
            'none', undefined, [new TimeBlock('10:00', '12:00')], [], undefined, undefined, 'notification')
        ];
        let range: TimeRange = TimelineUtils.calculateTimeRange(tasks);
        expect(range.startHour).assertEqual(9);
        expect(range.endHour).assertEqual(13);
      })

      it('should_use_multiple_timeblocks_for_range', 0, () => {
        let tasks: Task[] = [
          new Task('1', '零散事', '2026-07-27', '08:00', 'default', 'high', false,
            'none', undefined, [
              new TimeBlock('08:00', '09:00'),
              new TimeBlock('15:00', '16:00')
            ], [], undefined, undefined, 'notification')
        ];
        let range: TimeRange = TimelineUtils.calculateTimeRange(tasks);
        expect(range.startHour).assertEqual(7);
        expect(range.endHour).assertEqual(17);
      })

      it('should_not_go_below_0_or_above_24', 0, () => {
        let tasks: Task[] = [
          new Task('1', '熬夜', '2026-07-27', '00:30', 'default', 'low', false,
            'none', undefined, [new TimeBlock('00:30', '01:30')], [], undefined, undefined, 'notification'),
          new Task('2', '晚班', '2026-07-27', '22:00', 'default', 'high', false,
            'none', undefined, [new TimeBlock('22:00', '23:30')], [], undefined, undefined, 'notification')
        ];
        let range: TimeRange = TimelineUtils.calculateTimeRange(tasks);
        expect(range.startHour).assertEqual(0);
        expect(range.endHour).assertEqual(24);
      })

      it('should_ignore_completed_tasks_when_calculating?', 0, () => {
        let tasks: Task[] = [
          new Task('1', '已完成', '2026-07-27', '07:00', 'default', 'high', true,
            'none', undefined, [new TimeBlock('07:00', '08:00')], [], undefined, undefined, 'notification'),
          new Task('2', '未完成', '2026-07-27', '10:00', 'default', 'medium', false,
            'none', undefined, [new TimeBlock('10:00', '11:00')], [], undefined, undefined, 'notification')
        ];
        let range: TimeRange = TimelineUtils.calculateTimeRange(tasks);
        expect(range.startHour).assertEqual(6);
        expect(range.endHour).assertEqual(12);
      })
    })

    describe('Seam2_calculateTaskPosition', () => {
      it('should_calculate_correct_top_and_height', 0, () => {
        let range: TimeRange = { startHour: 8, endHour: 22 };
        let pixelsPerHour = 60;
        let block = new TimeBlock('09:00', '10:30');

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.top).assertEqual(60);
        expect(pos.height).assertEqual(90);
      })

      it('should_handle_fractional_hours', 0, () => {
        let range: TimeRange = { startHour: 9, endHour: 18 };
        let pixelsPerHour = 80;
        let block = new TimeBlock('10:15', '11:45');

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.top).assertEqual(100);
        expect(pos.height).assertEqual(120);
      })

      it('should_handle_task_starting_before_range', 0, () => {
        let range: TimeRange = { startHour: 10, endHour: 20 };
        let pixelsPerHour = 50;
        let block = new TimeBlock('08:00', '12:00');

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.top).assertEqual(0);
        expect(pos.height).assertEqual(100);
      })

      it('should_handle_task_ending_after_range', 0, () => {
        let range: TimeRange = { startHour: 8, endHour: 18 };
        let pixelsPerHour = 50;
        let block = new TimeBlock('16:00', '20:00');

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.top).assertEqual(400);
        expect(pos.height).assertEqual(100);
      })
    })
  })
}
