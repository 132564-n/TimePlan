import { describe, it, expect } from '@ohos/hypium';
import { TimelineUtils, TimeRange } from '../../../main/ets/utils/TimelineUtils';
import { Task, TimeBlock } from '../../../main/ets/model/Task';

export default function timelineUtilsTest() {
  describe('TimelineUtilsTest', () => {

    // ============ Seam 1: timeToHours ============
    describe('Seam1_timeToHours', () => {

      it('should_parse_hour_only', 0, () => {
        expect(TimelineUtils.timeToHours('09:00')).assertEqual(9);
        expect(TimelineUtils.timeToHours('14:00')).assertEqual(14);
        expect(TimelineUtils.timeToHours('23:00')).assertEqual(23);
      })

      it('should_parse_hour_and_minutes', 0, () => {
        expect(TimelineUtils.timeToHours('09:30')).assertEqual(9.5);
        expect(TimelineUtils.timeToHours('14:15')).assertEqual(14.25);
        expect(TimelineUtils.timeToHours('10:45')).assertEqual(10.75);
      })

      it('should_return_zero_for_invalid_input', 0, () => {
        expect(TimelineUtils.timeToHours('')).assertEqual(0);
        expect(TimelineUtils.timeToHours('invalid')).assertEqual(0);
        expect(TimelineUtils.timeToHours('900')).assertEqual(0);
      })

      it('should_handle_midnight', 0, () => {
        expect(TimelineUtils.timeToHours('00:00')).assertEqual(0);
        expect(TimelineUtils.timeToHours('00:30')).assertEqual(0.5);
      })

      it('should_handle_end_of_day', 0, () => {
        expect(TimelineUtils.timeToHours('23:59')).assertEqual(23.983333333333333);
      })
    })

    // ============ Seam 2: formatHour ============
    describe('Seam2_formatHour', () => {

      it('should_pad_single_digit_hour', 0, () => {
        expect(TimelineUtils.formatHour(8)).assertEqual('08:00');
        expect(TimelineUtils.formatHour(9)).assertEqual('09:00');
      })

      it('should_not_pad_double_digit_hour', 0, () => {
        expect(TimelineUtils.formatHour(14)).assertEqual('14:00');
        expect(TimelineUtils.formatHour(23)).assertEqual('23:00');
      })

      it('should_format_zero_hour', 0, () => {
        expect(TimelineUtils.formatHour(0)).assertEqual('00:00');
      })
    })

    // ============ Seam 3: calculateTimeRange ============
    describe('Seam3_calculateTimeRange', () => {

      it('should_return_default_range_for_empty_tasks', 0, () => {
        let range = TimelineUtils.calculateTimeRange([]);
        expect(range.startHour).assertEqual(8);
        expect(range.endHour).assertEqual(22);
      })

      it('should_calculate_range_from_single_task_timeblocks', 0, () => {
        let task = new Task('1', '会议', '2026-07-27', '10:00', 'default', 'medium', false, 'none',
          undefined, [new TimeBlock('10:00', '11:00')]);
        let range = TimelineUtils.calculateTimeRange([task]);

        expect(range.startHour).assertEqual(9);
        expect(range.endHour).assertEqual(12);
      })

      it('should_calculate_range_from_multiple_tasks', 0, () => {
        let task1 = new Task('1', '晨会', '2026-07-27', '09:00', 'default', 'medium', false, 'none',
          undefined, [new TimeBlock('09:00', '10:00')]);
        let task2 = new Task('2', '晚会', '2026-07-27', '18:00', 'default', 'medium', false, 'none',
          undefined, [new TimeBlock('18:00', '19:30')]);
        let range = TimelineUtils.calculateTimeRange([task1, task2]);

        expect(range.startHour).assertEqual(8);
        expect(range.endHour).assertEqual(21);
      })

      it('should_use_task_time_when_no_timeblocks', 0, () => {
        let task = new Task('1', '简单任务', '2026-07-27', '14:00');
        let range = TimelineUtils.calculateTimeRange([task]);

        expect(range.startHour).assertEqual(13);
        expect(range.endHour).assertEqual(15);
      })

      it('should_clamp_to_0_and_24', 0, () => {
        let task1 = new Task('1', '深夜', '2026-07-27', '00:30', 'default', 'medium', false, 'none',
          undefined, [new TimeBlock('00:30', '01:00')]);
        let task2 = new Task('2', '通宵', '2026-07-27', '23:00', 'default', 'medium', false, 'none',
          undefined, [new TimeBlock('23:00', '23:59')]);
        let range = TimelineUtils.calculateTimeRange([task1, task2]);

        expect(range.startHour).assertEqual(0);
        expect(range.endHour <= 24).assertTrue();
      })

      it('should_ensure_minimum_2_hour_range', 0, () => {
        let task = new Task('1', '短任务', '2026-07-27', '10:00', 'default', 'medium', false, 'none',
          undefined, [new TimeBlock('10:00', '10:30')]);
        let range = TimelineUtils.calculateTimeRange([task]);

        expect(range.endHour - range.startHour >= 2).assertTrue();
      })

      it('should_handle_task_with_multiple_timeblocks', 0, () => {
        let task = new Task('1', '分段任务', '2026-07-27', '09:00', 'default', 'medium', false, 'none',
          undefined, [new TimeBlock('09:00', '10:00'), new TimeBlock('14:00', '15:30')]);
        let range = TimelineUtils.calculateTimeRange([task]);

        // 最早9:00，最晚15:30，前后延1 → 8~17
        expect(range.startHour).assertEqual(8);
        expect(range.endHour).assertEqual(17);
      })
    })

    // ============ Seam 4: calculateTaskPosition ============
    describe('Seam4_calculateTaskPosition', () => {

      it('should_calculate_top_and_height_correctly', 0, () => {
        let block = new TimeBlock('10:00', '11:00');
        let range: TimeRange = { startHour: 9, endHour: 12 };
        let pixelsPerHour = 60;

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.top).assertEqual(60);
        expect(pos.height).assertEqual(60);
      })

      it('should_calculate_position_with_half_hour', 0, () => {
        let block = new TimeBlock('09:30', '10:30');
        let range: TimeRange = { startHour: 9, endHour: 12 };
        let pixelsPerHour = 60;

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.top).assertEqual(30);
        expect(pos.height).assertEqual(60);
      })

      it('should_clip_top_when_block_starts_before_range', 0, () => {
        let block = new TimeBlock('08:00', '10:00');
        let range: TimeRange = { startHour: 9, endHour: 12 };
        let pixelsPerHour = 60;

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.top).assertEqual(0);
      })

      it('should_clip_height_when_block_ends_after_range', 0, () => {
        let block = new TimeBlock('11:00', '13:00');
        let range: TimeRange = { startHour: 9, endHour: 12 };
        let pixelsPerHour = 60;

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.top).assertEqual(120);
        expect(pos.height).assertEqual(60);
      })

      it('should_enforce_minimum_height', 0, () => {
        let block = new TimeBlock('10:00', '10:05');
        let range: TimeRange = { startHour: 9, endHour: 12 };
        let pixelsPerHour = 60;

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        expect(pos.height >= 20).assertTrue();
      })

      it('should_handle_block_entirely_outside_range', 0, () => {
        let block = new TimeBlock('06:00', '07:00');
        let range: TimeRange = { startHour: 9, endHour: 12 };
        let pixelsPerHour = 60;

        let pos = TimelineUtils.calculateTaskPosition(block, range, pixelsPerHour);

        // 完全在范围之前：top裁剪为0，height应最小20
        expect(pos.top).assertEqual(0);
        expect(pos.height >= 20).assertTrue();
      })
    })

    // ============ Seam 5: getDurationMinutes (NEW) ============
    describe('Seam5_getDurationMinutes', () => {

      it('should_calculate_duration_for_full_hour', 0, () => {
        let block = new TimeBlock('10:00', '11:00');
        expect(TimelineUtils.getDurationMinutes(block)).assertEqual(60);
      })

      it('should_calculate_duration_for_half_hour', 0, () => {
        let block = new TimeBlock('09:00', '09:30');
        expect(TimelineUtils.getDurationMinutes(block)).assertEqual(30);
      })

      it('should_calculate_duration_for_minutes', 0, () => {
        let block = new TimeBlock('14:00', '14:15');
        expect(TimelineUtils.getDurationMinutes(block)).assertEqual(15);
      })

      it('should_calculate_duration_across_hours', 0, () => {
        let block = new TimeBlock('09:30', '11:45');
        expect(TimelineUtils.getDurationMinutes(block)).assertEqual(135);
      })

      it('should_return_zero_for_same_start_end', 0, () => {
        let block = new TimeBlock('10:00', '10:00');
        expect(TimelineUtils.getDurationMinutes(block)).assertEqual(0);
      })

      it('should_return_zero_for_invalid_times', 0, () => {
        let block = new TimeBlock('', '');
        expect(TimelineUtils.getDurationMinutes(block)).assertEqual(0);
      })
    })

    // ============ Seam 6: formatDuration (NEW) ============
    describe('Seam6_formatDuration', () => {

      it('should_format_hours_only', 0, () => {
        expect(TimelineUtils.formatDuration(60)).assertEqual('1小时');
        expect(TimelineUtils.formatDuration(120)).assertEqual('2小时');
      })

      it('should_format_minutes_only', 0, () => {
        expect(TimelineUtils.formatDuration(30)).assertEqual('30分钟');
        expect(TimelineUtils.formatDuration(15)).assertEqual('15分钟');
      })

      it('should_format_hours_and_minutes', 0, () => {
        expect(TimelineUtils.formatDuration(90)).assertEqual('1小时30分钟');
        expect(TimelineUtils.formatDuration(135)).assertEqual('2小时15分钟');
      })

      it('should_format_zero_minutes', 0, () => {
        expect(TimelineUtils.formatDuration(0)).assertEqual('0分钟');
      })
    })

    // ============ Seam 7: hasTimeConflict (NEW) ============
    describe('Seam7_hasTimeConflict', () => {

      it('should_detect_overlapping_blocks', 0, () => {
        let block1 = new TimeBlock('10:00', '11:00');
        let block2 = new TimeBlock('10:30', '11:30');
        expect(TimelineUtils.hasTimeConflict(block1, block2)).assertTrue();
      })

      it('should_detect_non_overlapping_blocks', 0, () => {
        let block1 = new TimeBlock('09:00', '10:00');
        let block2 = new TimeBlock('10:00', '11:00');
        expect(TimelineUtils.hasTimeConflict(block1, block2)).assertFalse();
      })

      it('should_detect_contained_block', 0, () => {
        let block1 = new TimeBlock('09:00', '12:00');
        let block2 = new TimeBlock('10:00', '11:00');
        expect(TimelineUtils.hasTimeConflict(block1, block2)).assertTrue();
      })

      it('should_detect_completely_separate_blocks', 0, () => {
        let block1 = new TimeBlock('09:00', '10:00');
        let block2 = new TimeBlock('14:00', '15:00');
        expect(TimelineUtils.hasTimeConflict(block1, block2)).assertFalse();
      })

      it('should_treat_touching_endpoints_as_no_conflict', 0, () => {
        // 10:00-11:00 和 11:00-12:00 不冲突
        let block1 = new TimeBlock('10:00', '11:00');
        let block2 = new TimeBlock('11:00', '12:00');
        expect(TimelineUtils.hasTimeConflict(block1, block2)).assertFalse();
      })
    })

    // ============ Seam 8: formatTimeRange (NEW) ============
    describe('Seam8_formatTimeRange', () => {

      it('should_format_normal_time_range', 0, () => {
        let block = new TimeBlock('10:00', '11:30');
        expect(TimelineUtils.formatTimeRange(block)).assertEqual('10:00-11:30');
      })

      it('should_format_same_start_end', 0, () => {
        let block = new TimeBlock('14:00', '14:00');
        expect(TimelineUtils.formatTimeRange(block)).assertEqual('14:00');
      })

      it('should_format_morning_times', 0, () => {
        let block = new TimeBlock('08:30', '09:45');
        expect(TimelineUtils.formatTimeRange(block)).assertEqual('08:30-09:45');
      })
    })
  })
}
