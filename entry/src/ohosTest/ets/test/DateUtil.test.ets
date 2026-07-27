import { describe, it, expect } from '@ohos/hypium';
import { DateUtil } from '../../../main/ets/utils/DateUtil';
import { Task } from '../../../main/ets/model/Task';

export default function dateUtilTest() {
  describe('DateUtilTest', () => {

    // ============ Seam 1: formatDate ============
    describe('Seam1_formatDate', () => {

      it('should_format_date_with_padding', 0, () => {
        let date = new Date(2026, 6, 5); // 2026-07-05
        expect(DateUtil.formatDate(date)).assertEqual('2026-07-05');
      })

      it('should_format_double_digit_month_day', 0, () => {
        let date = new Date(2026, 11, 25); // 2026-12-25
        expect(DateUtil.formatDate(date)).assertEqual('2026-12-25');
      })
    })

    // ============ Seam 2: getNext7Days ============
    describe('Seam2_getNext7Days', () => {

      it('should_return_7_days', 0, () => {
        let days = DateUtil.getNext7Days();
        expect(days.length).assertEqual(7);
      })

      it('should_mark_first_day_as_today', 0, () => {
        let days = DateUtil.getNext7Days();
        expect(days[0].isToday).assertTrue();
        // 其他天不是今天
        for (let i = 1; i < days.length; i++) {
          expect(days[i].isToday).assertFalse();
        }
      })

      it('should_have_consecutive_dates', 0, () => {
        let days = DateUtil.getNext7Days();
        for (let i = 0; i < days.length; i++) {
          let d = DateUtil.parseDate(days[i].dateStr);
          // 验证天数递增
          let expected = new Date();
          expected.setHours(0, 0, 0, 0);
          expected.setDate(expected.getDate() + i);
          expect(d.getDate()).assertEqual(expected.getDate());
        }
      })

      it('should_have_valid_weekday_strings', 0, () => {
        let days = DateUtil.getNext7Days();
        let validWeekdays = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
        for (let i = 0; i < days.length; i++) {
          expect(validWeekdays.includes(days[i].weekday)).assertTrue();
        }
      })
    })

    // ============ Seam 3: isTaskOnDate - 重复任务判定 ============
    describe('Seam3_isTaskOnDate', () => {

      it('should_match_exact_date_for_none_repeat', 0, () => {
        let task = new Task('1', '单次任务', '2026-07-27', '10:00', 'default', 'medium', false, 'none');
        expect(DateUtil.isTaskOnDate(task, '2026-07-27')).assertTrue();
      })

      it('should_not_match_different_date_for_none_repeat', 0, () => {
        let task = new Task('1', '单次任务', '2026-07-27', '10:00', 'default', 'medium', false, 'none');
        expect(DateUtil.isTaskOnDate(task, '2026-07-28')).assertFalse();
      })

      it('should_not_match_before_task_start_date', 0, () => {
        let task = new Task('1', '任务', '2026-07-27', '10:00', 'default', 'medium', false, 'none');
        expect(DateUtil.isTaskOnDate(task, '2026-07-26')).assertFalse();
      })

      it('should_match_every_day_for_daily_repeat', 0, () => {
        let task = new Task('1', '每天任务', '2026-07-01', '09:00', 'default', 'medium', false, 'daily');
        // 开始日期后每天都匹配
        expect(DateUtil.isTaskOnDate(task, '2026-07-02')).assertTrue();
        expect(DateUtil.isTaskOnDate(task, '2026-07-15')).assertTrue();
        expect(DateUtil.isTaskOnDate(task, '2026-08-01')).assertTrue();
      })

      it('should_match_same_weekday_for_weekly_repeat', 0, () => {
        // 2026-07-27 是周一
        let task = new Task('1', '每周任务', '2026-07-27', '10:00', 'default', 'medium', false, 'weekly');
        // 2026-08-03 也是周一
        expect(DateUtil.isTaskOnDate(task, '2026-08-03')).assertTrue();
        // 2026-07-28 是周二
        expect(DateUtil.isTaskOnDate(task, '2026-07-28')).assertFalse();
      })

      it('should_match_same_day_for_monthly_repeat', 0, () => {
        let task = new Task('1', '每月任务', '2026-07-15', '10:00', 'default', 'medium', false, 'monthly');
        // 8月15日匹配
        expect(DateUtil.isTaskOnDate(task, '2026-08-15')).assertTrue();
        // 8月16日不匹配
        expect(DateUtil.isTaskOnDate(task, '2026-08-16')).assertFalse();
      })

      it('should_respect_endDate_for_repeat_tasks', 0, () => {
        let task = new Task('1', '有限重复', '2026-07-01', '09:00', 'default', 'medium', false, 'daily',
          undefined, undefined, [], '2026-07-31');
        // endDate 内匹配
        expect(DateUtil.isTaskOnDate(task, '2026-07-15')).assertTrue();
        // 超过 endDate 不匹配
        expect(DateUtil.isTaskOnDate(task, '2026-08-01')).assertFalse();
      })

      it('should_return_false_for_empty_date', 0, () => {
        let task = new Task('1', '任务', '2026-07-27', '10:00', 'default', 'medium', false, 'none');
        expect(DateUtil.isTaskOnDate(task, '')).assertFalse();
      })
    })
  })
}