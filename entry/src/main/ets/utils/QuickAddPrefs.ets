import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';

const PREFS_NAME = 'timeplan_quickadd';
const KEY_CATEGORY_ID = 'default_category_id';
const KEY_PRIORITY = 'default_priority';
const KEY_REMINDER_TYPE = 'default_reminder_type';
const KEY_REMINDER_ADVANCE = 'default_reminder_advance';

export class QuickAddPrefs {
  private static instance: QuickAddPrefs | null = null;
  private pref: preferences.Preferences | null = null;
  private context: common.UIAbilityContext | null = null;

  static getInstance(): QuickAddPrefs {
    if (!QuickAddPrefs.instance) {
      QuickAddPrefs.instance = new QuickAddPrefs();
    }
    return QuickAddPrefs.instance;
  }

  async init(context: common.UIAbilityContext): Promise<void> {
    if (this.pref) return;
    this.context = context;
    try {
      this.pref = await preferences.getPreferences(context, PREFS_NAME);
    } catch (err) {
      console.error('QuickAddPrefs', 'init failed', JSON.stringify(err));
    }
  }

  async getDefaultCategoryId(): Promise<string> {
    if (!this.pref) return 'default';
    try {
      const val = await this.pref.get(KEY_CATEGORY_ID, 'default') as string;
      return val;
    } catch (err) {
      console.error('QuickAddPrefs', 'getDefaultCategoryId failed', JSON.stringify(err));
      return 'default';
    }
  }

  async saveDefaultCategoryId(categoryId: string): Promise<void> {
    if (!this.pref) return;
    try {
      await this.pref.put(KEY_CATEGORY_ID, categoryId);
      await this.pref.flush();
    } catch (err) {
      console.error('QuickAddPrefs', 'saveDefaultCategoryId failed', JSON.stringify(err));
    }
  }

  async getDefaultPriority(): Promise<'high' | 'medium' | 'low'> {
    if (!this.pref) return 'medium';
    try {
      const val = await this.pref.get(KEY_PRIORITY, 'medium') as string;
      if (val === 'high' || val === 'medium' || val === 'low') {
        return val;
      }
      return 'medium';
    } catch (err) {
      console.error('QuickAddPrefs', 'getDefaultPriority failed', JSON.stringify(err));
      return 'medium';
    }
  }

  async saveDefaultPriority(priority: 'high' | 'medium' | 'low'): Promise<void> {
    if (!this.pref) return;
    try {
      await this.pref.put(KEY_PRIORITY, priority);
      await this.pref.flush();
    } catch (err) {
      console.error('QuickAddPrefs', 'saveDefaultPriority failed', JSON.stringify(err));
    }
  }

  async getDefaultReminderType(): Promise<'notification' | 'alarm'> {
    if (!this.pref) return 'notification';
    try {
      const val = await this.pref.get(KEY_REMINDER_TYPE, 'notification') as string;
      if (val === 'notification' || val === 'alarm') {
        return val;
      }
      return 'notification';
    } catch (err) {
      console.error('QuickAddPrefs', 'getDefaultReminderType failed', JSON.stringify(err));
      return 'notification';
    }
  }

  async saveDefaultReminderType(type: 'notification' | 'alarm'): Promise<void> {
    if (!this.pref) return;
    try {
      await this.pref.put(KEY_REMINDER_TYPE, type);
      await this.pref.flush();
    } catch (err) {
      console.error('QuickAddPrefs', 'saveDefaultReminderType failed', JSON.stringify(err));
    }
  }

  async getDefaultReminderAdvance(): Promise<0 | 5 | 15 | 30 | 60> {
    if (!this.pref) return 0;
    try {
      const val = await this.pref.get(KEY_REMINDER_ADVANCE, 0) as number;
      const validValues: (0 | 5 | 15 | 30 | 60)[] = [0, 5, 15, 30, 60];
      if (validValues.includes(val as 0 | 5 | 15 | 30 | 60)) {
        return val as 0 | 5 | 15 | 30 | 60;
      }
      return 0;
    } catch (err) {
      console.error('QuickAddPrefs', 'getDefaultReminderAdvance failed', JSON.stringify(err));
      return 0;
    }
  }

  async saveDefaultReminderAdvance(advance: 0 | 5 | 15 | 30 | 60): Promise<void> {
    if (!this.pref) return;
    try {
      await this.pref.put(KEY_REMINDER_ADVANCE, advance);
      await this.pref.flush();
    } catch (err) {
      console.error('QuickAddPrefs', 'saveDefaultReminderAdvance failed', JSON.stringify(err));
    }
  }
}
