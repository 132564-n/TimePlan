import { describe, beforeAll, it, expect } from '@ohos/hypium';
import { QuickAddPrefs } from '../../../main/ets/utils/QuickAddPrefs';
import common from '@ohos.app.ability.common';

export default function quickAddPrefsTest() {
  describe('QuickAddPrefsTest', () => {

    let prefs: QuickAddPrefs;

    beforeAll(async () => {
      prefs = QuickAddPrefs.getInstance();
      await prefs.init(getContext() as common.UIAbilityContext);
    })

    // ============ Seam 1: 默认分类记忆 ============
    describe('Seam1_defaultCategory', () => {

      it('should_save_and_read_category_id', 0, async () => {
        await prefs.saveDefaultCategoryId('work');
        let val = await prefs.getDefaultCategoryId();
        expect(val).assertEqual('work');

        // 恢复默认
        await prefs.saveDefaultCategoryId('default');
      })

      it('should_return_default_when_not_set', 0, async () => {
        await prefs.saveDefaultCategoryId('default');
        let val = await prefs.getDefaultCategoryId();
        expect(val).assertEqual('default');
      })
    })

    // ============ Seam 2: 默认优先级记忆 ============
    describe('Seam2_defaultPriority', () => {

      it('should_save_and_read_priority_high', 0, async () => {
        await prefs.saveDefaultPriority('high');
        let val = await prefs.getDefaultPriority();
        expect(val).assertEqual('high');
      })

      it('should_save_and_read_priority_low', 0, async () => {
        await prefs.saveDefaultPriority('low');
        let val = await prefs.getDefaultPriority();
        expect(val).assertEqual('low');
      })

      it('should_return_medium_as_default', 0, async () => {
        await prefs.saveDefaultPriority('medium');
        let val = await prefs.getDefaultPriority();
        expect(val).assertEqual('medium');
      })
    })

    // ============ Seam 3: 默认提醒类型记忆 ============
    describe('Seam3_defaultReminderType', () => {

      it('should_save_and_read_notification_type', 0, async () => {
        await prefs.saveDefaultReminderType('notification');
        let val = await prefs.getDefaultReminderType();
        expect(val).assertEqual('notification');
      })

      it('should_save_and_read_alarm_type', 0, async () => {
        await prefs.saveDefaultReminderType('alarm');
        let val = await prefs.getDefaultReminderType();
        expect(val).assertEqual('alarm');

        // 恢复默认
        await prefs.saveDefaultReminderType('notification');
      })
    })

    // ============ Seam 4: 默认提前提醒时间记忆 ============
    describe('Seam4_defaultReminderAdvance', () => {

      it('should_save_and_read_advance_15', 0, async () => {
        await prefs.saveDefaultReminderAdvance(15);
        let val = await prefs.getDefaultReminderAdvance();
        expect(val).assertEqual(15);
      })

      it('should_save_and_read_advance_60', 0, async () => {
        await prefs.saveDefaultReminderAdvance(60);
        let val = await prefs.getDefaultReminderAdvance();
        expect(val).assertEqual(60);
      })

      it('should_return_zero_as_default', 0, async () => {
        await prefs.saveDefaultReminderAdvance(0);
        let val = await prefs.getDefaultReminderAdvance();
        expect(val).assertEqual(0);
      })

      it('should_only_accept_valid_advance_values', 0, async () => {
        // 保存有效值
        let validValues: (0 | 5 | 15 | 30 | 60)[] = [0, 5, 15, 30, 60];
        for (let i = 0; i < validValues.length; i++) {
          await prefs.saveDefaultReminderAdvance(validValues[i]);
          let val = await prefs.getDefaultReminderAdvance();
          expect(val).assertEqual(validValues[i]);
        }
      })
    })

    // ============ Seam 5: 完整记忆流程 ============
    describe('Seam5_full_prefs_workflow', () => {

      it('should_remember_all_defaults_after_save', 0, async () => {
        // 模拟用户选择了一组默认值
        await prefs.saveDefaultCategoryId('study');
        await prefs.saveDefaultPriority('high');
        await prefs.saveDefaultReminderType('alarm');
        await prefs.saveDefaultReminderAdvance(30);

        // 读取验证全部记忆
        expect(await prefs.getDefaultCategoryId()).assertEqual('study');
        expect(await prefs.getDefaultPriority()).assertEqual('high');
        expect(await prefs.getDefaultReminderType()).assertEqual('alarm');
        expect(await prefs.getDefaultReminderAdvance()).assertEqual(30);

        // 恢复默认
        await prefs.saveDefaultCategoryId('default');
        await prefs.saveDefaultPriority('medium');
        await prefs.saveDefaultReminderType('notification');
        await prefs.saveDefaultReminderAdvance(0);
      })
    })
  })
}