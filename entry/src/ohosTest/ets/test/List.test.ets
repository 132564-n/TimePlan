import abilityTest from './Ability.test';
import reminderTest from './Reminder.test';
import saveTaskTest from './SaveTask.test';
import createTaskTest from './CreateTask.test';
import timelineUtilsTest from './TimelineUtils.test';
import dateUtilTest from './DateUtil.test';
import quickAddPrefsTest from './QuickAddPrefs.test';

export default function testsuite() {
  abilityTest();
  reminderTest();
  saveTaskTest();
  createTaskTest();
  timelineUtilsTest();
  dateUtilTest();
  quickAddPrefsTest();
}