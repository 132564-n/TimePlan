import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { QuickAddPrefs } from '../../../main/ets/utils/QuickAddPrefs';
import { DateUtil } from '../../../main/ets/utils/DateUtil';

export default function quickAddTest() {
  describe('QuickAddTest', () => {

    describe('Seam1_QuickAddPrefs_singleton', () => {
      it('should_return_same_instance', 0, () => {
        let inst1 = QuickAddPrefs.getInstance();
        let inst2 = QuickAddPrefs.getInstance();
        expect(inst1 === inst2).assertTrue();
      })
    })

    describe('Seam2_DateUtil_next7Days', () => {
      it('should_return_7_days', 0, () => {
        let days = DateUtil.getNext7Days();
        expect(days.length).assertEqual(7);
      })

      it('should_start_with_today', 0, () => {
        let days = DateUtil.getNext7Days();
        let today = DateUtil.getTodayDateString();
        expect(days[0].dateStr).assertEqual(today);
      })

      it('should_be_in_order', 0, () => {
        let days = DateUtil.getNext7Days();
        for (let i = 0; i < days.length - 1; i++) {
          let d1 = new Date(days[i].dateStr);
          let d2 = new Date(days[i + 1].dateStr);
          let diff = d2.getTime() - d1.getTime();
          expect(diff).assertEqual(24 * 60 * 60 * 1000);
        }
      })

      it('should_have_weekday_text', 0, () => {
        let days = DateUtil.getNext7Days();
        let weekdays = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
        for (let i = 0; i < days.length; i++) {
          expect(days[i].weekday.length > 0).assertTrue();
          expect(weekdays.indexOf(days[i].weekday) >= 0).assertTrue();
        }
      })

      it('should_have_day_number', 0, () => {
        let days = DateUtil.getNext7Days();
        for (let i = 0; i < days.length; i++) {
          expect(days[i].day >= 1).assertTrue();
          expect(days[i].day <= 31).assertTrue();
        }
      })

      it('should_have_isToday_flag', 0, () => {
        let days = DateUtil.getNext7Days();
        expect(days[0].isToday).assertTrue();
        if (days.length > 1) {
          expect(days[1].isToday).assertFalse();
        }
      })
    })
  })
}
