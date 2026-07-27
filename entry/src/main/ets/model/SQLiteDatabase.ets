import relationalStore from '@ohos.data.relationalStore';
import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { Task, TimeBlock } from './Task';
import { Goal } from './Goal';
import { Category } from './Category';
import { SubTask } from './SubTask';
import { HistoryRecord } from './HistoryRecord';
import { ReminderManager } from '../utils/ReminderManager';

const DB_NAME = 'timeplan.db';
const DB_VERSION = 2;

const CREATE_TASKS_TABLE = `
  CREATE TABLE IF NOT EXISTS tasks (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    date TEXT NOT NULL,
    time TEXT DEFAULT '',
    time_blocks TEXT DEFAULT '[]',
    category_id TEXT DEFAULT 'default',
    priority TEXT DEFAULT 'medium',
    is_completed INTEGER DEFAULT 0,
    repeat TEXT DEFAULT 'none',
    reminder_type TEXT DEFAULT 'notification',
    reminder_advance_time INTEGER DEFAULT 0,
    remark TEXT,
    completed_dates TEXT DEFAULT '[]',
    end_date TEXT,
    goal_id TEXT,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )
`;

const CREATE_GOALS_TABLE = `
  CREATE TABLE IF NOT EXISTS goals (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    time_frame TEXT NOT NULL,
    deadline TEXT NOT NULL,
    is_completed INTEGER DEFAULT 0,
    total_tasks INTEGER DEFAULT 0,
    completed_tasks INTEGER DEFAULT 0,
    progress INTEGER DEFAULT 0,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )
`;

const CREATE_CATEGORIES_TABLE = `
  CREATE TABLE IF NOT EXISTS categories (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    color TEXT DEFAULT '#8EC8D0',
    icon TEXT DEFAULT '📋',
    created_at TEXT NOT NULL
  )
`;

const CREATE_SUBTASKS_TABLE = `
  CREATE TABLE IF NOT EXISTS subtasks (
    id TEXT PRIMARY KEY,
    task_id TEXT NOT NULL,
    title TEXT NOT NULL,
    is_completed INTEGER DEFAULT 0,
    order_index INTEGER DEFAULT 0,
    FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE
  )
`;

const CREATE_HISTORY_TABLE = `
  CREATE TABLE IF NOT EXISTS history_records (
    id TEXT PRIMARY KEY,
    date TEXT NOT NULL UNIQUE,
    completed_count INTEGER DEFAULT 0,
    total_count INTEGER DEFAULT 0,
    streak INTEGER DEFAULT 0,
    created_at TEXT NOT NULL
  )
`;

const CREATE_INDEXES = [
  'CREATE INDEX IF NOT EXISTS idx_tasks_date ON tasks(date)',
  'CREATE INDEX IF NOT EXISTS idx_tasks_category ON tasks(category_id)',
  'CREATE INDEX IF NOT EXISTS idx_tasks_goal ON tasks(goal_id)',
  'CREATE INDEX IF NOT EXISTS idx_subtasks_task ON subtasks(task_id)',
  'CREATE INDEX IF NOT EXISTS idx_history_date ON history_records(date)'
];

export interface CategoryStat {
  categoryId: string;
  completed: number;
  total: number;
}

export interface StatsResult {
  totalCompleted: number;
  totalTasks: number;
  avgCompletion: number;
  maxStreak: number;
  currentStreak: number;
  categoryStats: CategoryStat[];
}

export class SQLiteDatabase {
  private static instance: SQLiteDatabase;
  private rdbStore: relationalStore.RdbStore | null = null;
  private context: common.UIAbilityContext | null = null;

  private constructor() {}

  static getInstance(): SQLiteDatabase {
    if (!SQLiteDatabase.instance) {
      SQLiteDatabase.instance = new SQLiteDatabase();
    }
    return SQLiteDatabase.instance;
  }

  async init(context: common.UIAbilityContext): Promise<void> {
    this.context = context;
    if (this.rdbStore) return;

    try {
      const config: relationalStore.StoreConfig = {
        name: DB_NAME,
        securityLevel: relationalStore.SecurityLevel.S1
      };

      this.rdbStore = await relationalStore.getRdbStore(context, config);

      await this.createTables();
      await this.initDefaultCategories();
      await this.migrateFromPreferences();
    } catch (err) {
      console.error('SQLiteDatabase', 'Failed to init database', JSON.stringify(err));
    }
  }

  private async createTables(): Promise<void> {
    if (!this.rdbStore) return;

    try {
      await this.rdbStore.executeSql(CREATE_TASKS_TABLE);
      await this.rdbStore.executeSql(CREATE_GOALS_TABLE);
      await this.rdbStore.executeSql(CREATE_CATEGORIES_TABLE);
      await this.rdbStore.executeSql(CREATE_SUBTASKS_TABLE);
      await this.rdbStore.executeSql(CREATE_HISTORY_TABLE);

      for (const indexSql of CREATE_INDEXES) {
        await this.rdbStore.executeSql(indexSql);
      }
    } catch (err) {
      console.error('SQLiteDatabase', 'Failed to create tables', JSON.stringify(err));
    }
  }

  private async initDefaultCategories(): Promise<void> {
    const defaultCategories = [
      new Category('default', '生活', '#FFD6A5', '🏠'),
      new Category('study', '学习', '#A0C4FF', '📚'),
      new Category('work', '工作', '#FFADAD', '💼'),
      new Category('inspiration', '灵感', '#FDFFB6', '✨')
    ];

    for (const cat of defaultCategories) {
      const existing = await this.getCategoryById(cat.id);
      if (!existing) {
        await this.addCategory(cat);
      }
    }
  }

  private async migrateFromPreferences(): Promise<void> {
    if (!this.context) return;

    try {
      const pref = await preferences.getPreferences(this.context, 'timeplan_db');
      const tasksJson = await pref.get('tasks', '[]') as string;
      const goalsJson = await pref.get('goals', '[]') as string;

      if (tasksJson && tasksJson !== '[]') {
        const parsedTasks = JSON.parse(tasksJson) as Array<Object>;
        for (const tObj of parsedTasks) {
          const t = tObj as Record<string, Object>;
          const categoryName = t.category as string;
          let categoryId = 'default';

          const category = await this.getCategoryByName(categoryName);
          if (category) {
            categoryId = category.id;
          }

          const timeBlocksArr = t.timeBlocks as Array<Object> | undefined;
          const timeBlocks: TimeBlock[] | undefined = timeBlocksArr ?
            timeBlocksArr.map((bObj: Object) => {
              const b = bObj as Record<string, Object>;
              return new TimeBlock(b.startTime as string, b.endTime as string, b.reminderId as number);
            }) : undefined;

          const completedDatesArr = t.completedDates as string[] | undefined;
          const task = new Task(
            t.id as string,
            t.title as string,
            t.date as string,
            t.time as string,
            categoryId,
            'medium',
            t.isCompleted as boolean,
            t.repeat as 'none' | 'daily' | 'weekly' | 'monthly',
            t.remark as string,
            timeBlocks,
            completedDatesArr ? [...completedDatesArr] : [],
            t.endDate as string,
            undefined,
            (t.reminderType as 'notification' | 'alarm') || 'notification'
          );
          await this.addTask(task);
        }
      }

      if (goalsJson && goalsJson !== '[]') {
        const parsedGoals = JSON.parse(goalsJson) as Array<Object>;
        for (const gObj of parsedGoals) {
          const g = gObj as Record<string, Object>;
          const goal = new Goal(
            g.id as string,
            g.title as string,
            g.timeFrame as '周目标' | '月目标' | '季度目标' | '年目标' | '自定义',
            g.deadline as string,
            g.isCompleted as boolean
          );
          await this.addGoal(goal);
        }
      }
    } catch (err) {
      console.error('SQLiteDatabase', 'Migration failed', JSON.stringify(err));
    }
  }

  async addTask(task: Task): Promise<void> {
    if (!this.rdbStore) return;

    const values = this.taskToValues(task);
    await this.rdbStore.insert('tasks', values);

    if (task.goalId) {
      await this.updateGoalProgress(task.goalId);
    }

    if (task.time) {
      await this.setupReminder(task);
    }
  }

  async updateTask(task: Task): Promise<void> {
    if (!this.rdbStore) return;

    const oldTask = await this.getTaskById(task.id);
    if (oldTask && oldTask.timeBlocks && oldTask.timeBlocks.length > 0) {
      for (const block of oldTask.timeBlocks) {
        if (block.reminderId) {
          await ReminderManager.cancelReminder(block.reminderId);
        }
      }
    }

    const values = this.taskToValues(task);
    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.equalTo('id', task.id);
    await this.rdbStore.update(values, predicates);

    if (task.goalId) {
      await this.updateGoalProgress(task.goalId);
    }

    if (task.time) {
      await this.setupReminder(task);
    }
  }

  async deleteTask(taskId: string): Promise<void> {
    if (!this.rdbStore) return;

    const task = await this.getTaskById(taskId);
    if (task && task.timeBlocks && task.timeBlocks.length > 0) {
      for (const block of task.timeBlocks) {
        if (block.reminderId) {
          await ReminderManager.cancelReminder(block.reminderId);
        }
      }
    }

    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.equalTo('id', taskId);
    await this.rdbStore.delete(predicates);

    await this.deleteSubtasksByTaskId(taskId);
  }

  private async setupReminder(task: Task): Promise<void> {
    if (!this.context) return;

    try {
      let dateParts = task.date.split('-');
      let timeParts = task.time.split(':');
      let taskDate = new Date(
        parseInt(dateParts[0]),
        parseInt(dateParts[1]) - 1,
        parseInt(dateParts[2]),
        parseInt(timeParts[0]),
        parseInt(timeParts[1])
      );

      let reminderId = await ReminderManager.addReminder(
        task.title,
        task.date + ' ' + task.time,
        taskDate,
        task.reminderAdvanceTime,
        task.repeat,
        task.reminderType
      );

      if (reminderId > 0 && task.timeBlocks && task.timeBlocks.length > 0) {
        task.timeBlocks[0].reminderId = reminderId;
        await this.updateTaskNoReminder(task);
      }
    } catch (e) {
      console.error('SQLiteDatabase', 'setupReminder failed', JSON.stringify(e));
    }
  }

  private async updateTaskNoReminder(task: Task): Promise<void> {
    if (!this.rdbStore) return;
    const values = this.taskToValues(task);
    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.equalTo('id', task.id);
    await this.rdbStore.update(values, predicates);
  }

  async getTasks(): Promise<Task[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.orderByAsc('date');
    predicates.orderByAsc('time');

    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToTasks(result);
  }

  async getTasksByDate(dateStr: string): Promise<Task[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.equalTo('date', dateStr);
    predicates.orderByAsc('time');

    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToTasks(result);
  }

  async getTasksByGoalId(goalId: string): Promise<Task[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.equalTo('goal_id', goalId);
    predicates.orderByAsc('date');

    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToTasks(result);
  }

  async getTasksByCategoryId(categoryId: string): Promise<Task[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.equalTo('category_id', categoryId);
    predicates.orderByAsc('date');

    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToTasks(result);
  }

  async getTasksByPriority(priority: 'high' | 'medium' | 'low'): Promise<Task[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.equalTo('priority', priority);
    predicates.orderByAsc('date');

    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToTasks(result);
  }

  async getTaskById(taskId: string): Promise<Task | null> {
    if (!this.rdbStore) return null;

    const predicates = new relationalStore.RdbPredicates('tasks');
    predicates.equalTo('id', taskId);

    const result = await this.rdbStore.query(predicates, ['*']);
    const tasks = this.cursorToTasks(result);
    const task = tasks.length > 0 ? tasks[0] : null;
    
    if (task?.goalId) {
      const goal = await this.getGoalById(task.goalId);
      task.goalId = goal?.id;
    }
    
    return task;
  }

  async addGoal(goal: Goal): Promise<void> {
    if (!this.rdbStore) return;

    const values = this.goalToValues(goal);
    await this.rdbStore.insert('goals', values);
  }

  async updateGoal(goal: Goal): Promise<void> {
    if (!this.rdbStore) return;

    const values = this.goalToValues(goal);
    const predicates = new relationalStore.RdbPredicates('goals');
    predicates.equalTo('id', goal.id);
    await this.rdbStore.update(values, predicates);
  }

  async deleteGoal(goalId: string): Promise<void> {
    if (!this.rdbStore) return;

    const predicates = new relationalStore.RdbPredicates('goals');
    predicates.equalTo('id', goalId);
    await this.rdbStore.delete(predicates);

    const taskPredicates = new relationalStore.RdbPredicates('tasks');
    taskPredicates.equalTo('goal_id', goalId);
    const tasks = await this.rdbStore.query(taskPredicates, ['id']);
    while (tasks.goToNextRow()) {
      const taskId = tasks.getString(tasks.getColumnIndex('id'));
      await this.deleteTask(taskId);
    }
  }

  async getGoals(): Promise<Goal[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('goals');
    predicates.orderByAsc('deadline');

    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToGoals(result);
  }

  async getGoalById(goalId: string): Promise<Goal | null> {
    if (!this.rdbStore) return null;

    const predicates = new relationalStore.RdbPredicates('goals');
    predicates.equalTo('id', goalId);

    const result = await this.rdbStore.query(predicates, ['*']);
    const goals = this.cursorToGoals(result);
    return goals.length > 0 ? goals[0] : null;
  }

  async updateGoalProgress(goalId: string): Promise<void> {
    const goal = await this.getGoalById(goalId);
    if (!goal) return;

    const tasks = await this.getTasksByGoalId(goalId);
    const totalTasks = tasks.length;
    const completedTasks = tasks.filter(t => t.isCompleted).length;
    const progress = totalTasks > 0 ? Math.round((completedTasks / totalTasks) * 100) : 0;

    goal.totalTasks = totalTasks;
    goal.completedTasks = completedTasks;
    goal.progress = progress;
    goal.isCompleted = progress === 100 && totalTasks > 0;
    goal.updatedAt = new Date().toISOString();

    await this.updateGoal(goal);
  }

  async addCategory(category: Category): Promise<void> {
    if (!this.rdbStore) return;

    const values: relationalStore.ValuesBucket = {
      id: category.id,
      name: category.name,
      color: category.color,
      icon: category.icon,
      created_at: category.createdAt
    };
    await this.rdbStore.insert('categories', values);
  }

  async updateCategory(category: Category): Promise<void> {
    if (!this.rdbStore) return;

    const values: relationalStore.ValuesBucket = {
      name: category.name,
      color: category.color,
      icon: category.icon
    };
    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('id', category.id);
    await this.rdbStore.update(values, predicates);
  }

  async deleteCategory(categoryId: string): Promise<void> {
    if (!this.rdbStore || categoryId === 'default') return;

    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('id', categoryId);
    await this.rdbStore.delete(predicates);

    const taskPredicates = new relationalStore.RdbPredicates('tasks');
    taskPredicates.equalTo('category_id', categoryId);
    const updateValues: relationalStore.ValuesBucket = { category_id: 'default' };
    await this.rdbStore.update(updateValues, taskPredicates);
  }

  async getCategories(): Promise<Category[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('categories');
    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToCategories(result);
  }

  async getCategoryById(categoryId: string): Promise<Category | null> {
    if (!this.rdbStore) return null;

    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('id', categoryId);

    const result = await this.rdbStore.query(predicates, ['*']);
    const categories = this.cursorToCategories(result);
    return categories.length > 0 ? categories[0] : null;
  }

  async getCategoryByName(name: string): Promise<Category | null> {
    if (!this.rdbStore) return null;

    const predicates = new relationalStore.RdbPredicates('categories');
    predicates.equalTo('name', name);

    const result = await this.rdbStore.query(predicates, ['*']);
    const categories = this.cursorToCategories(result);
    return categories.length > 0 ? categories[0] : null;
  }

  async addSubTask(subTask: SubTask): Promise<void> {
    if (!this.rdbStore) return;

    const values: relationalStore.ValuesBucket = {
      id: subTask.id,
      task_id: subTask.taskId,
      title: subTask.title,
      is_completed: subTask.isCompleted ? 1 : 0,
      order_index: subTask.orderIndex
    };
    await this.rdbStore.insert('subtasks', values);
  }

  async updateSubTask(subTask: SubTask): Promise<void> {
    if (!this.rdbStore) return;

    const values: relationalStore.ValuesBucket = {
      title: subTask.title,
      is_completed: subTask.isCompleted ? 1 : 0,
      order_index: subTask.orderIndex
    };
    const predicates = new relationalStore.RdbPredicates('subtasks');
    predicates.equalTo('id', subTask.id);
    await this.rdbStore.update(values, predicates);
  }

  async deleteSubtasksByTaskId(taskId: string): Promise<void> {
    if (!this.rdbStore) return;

    const predicates = new relationalStore.RdbPredicates('subtasks');
    predicates.equalTo('task_id', taskId);
    await this.rdbStore.delete(predicates);
  }

  async deleteSubTask(subTaskId: string): Promise<void> {
    if (!this.rdbStore) return;

    const predicates = new relationalStore.RdbPredicates('subtasks');
    predicates.equalTo('id', subTaskId);
    await this.rdbStore.delete(predicates);
  }

  async getSubTasksByTaskId(taskId: string): Promise<SubTask[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('subtasks');
    predicates.equalTo('task_id', taskId);
    predicates.orderByAsc('order_index');

    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToSubTasks(result);
  }

  async recordCompletion(dateStr: string): Promise<void> {
    if (!this.rdbStore) return;

    const todayTasks = await this.getTasksByDate(dateStr);
    const completedCount = todayTasks.filter(t => t.isCompleted).length;
    const totalCount = todayTasks.length;

    let existing = await this.getHistoryRecord(dateStr);
    if (existing) {
      existing.completedCount = completedCount;
      existing.totalCount = totalCount;
      await this.updateHistoryRecord(existing);
    } else {
      const streak = await this.calculateStreak(dateStr);
      const record = new HistoryRecord(
        Date.now().toString(),
        dateStr,
        completedCount,
        totalCount,
        streak
      );
      await this.addHistoryRecord(record);
    }
  }

  private async calculateStreak(dateStr: string): Promise<number> {
    const today = new Date(dateStr);
    let streak = 1;

    for (let i = 1; i <= 365; i++) {
      const prevDate = new Date(today);
      prevDate.setDate(prevDate.getDate() - i);
      const prevDateStr = this.formatDate(prevDate);

      const record = await this.getHistoryRecord(prevDateStr);
      if (record && record.completedCount > 0) {
        streak++;
      } else {
        break;
      }
    }

    return streak;
  }

  private formatDate(date: Date): string {
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    return `${y}-${m}-${d}`;
  }

  async getTaskCountByCategory(): Promise<Map<string, number>> {
    const result = new Map<string, number>();
    const categories = await this.getCategories();
    const tasks = await this.getTasks();
    
    for (const cat of categories) {
      let count = 0;
      for (const task of tasks) {
        if (task.categoryId === cat.id) {
          count++;
        }
      }
      result.set(cat.id, count);
    }
    
    return result;
  }

  getTaskStatsAsObject(): Record<string, number> {
    const stats: Record<string, number> = {};
    stats['total'] = 0;
    stats['completed'] = 0;
    stats['pending'] = 0;
    return stats;
  }

  printStats(stats: Record<string, number>): void {
    const entries = Object.entries(stats);
    for (const entry of entries) {
      console.info('SQLiteDatabase', entry[0] + ': ' + entry[1]);
    }
  }

  async addHistoryRecord(record: HistoryRecord): Promise<void> {
    if (!this.rdbStore) return;

    const values: relationalStore.ValuesBucket = {
      id: record.id,
      date: record.date,
      completed_count: record.completedCount,
      total_count: record.totalCount,
      streak: record.streak,
      created_at: record.createdAt
    };
    await this.rdbStore.insert('history_records', values);
  }

  async updateHistoryRecord(record: HistoryRecord): Promise<void> {
    if (!this.rdbStore) return;

    const values: relationalStore.ValuesBucket = {
      completed_count: record.completedCount,
      total_count: record.totalCount,
      streak: record.streak
    };
    const predicates = new relationalStore.RdbPredicates('history_records');
    predicates.equalTo('date', record.date);
    await this.rdbStore.update(values, predicates);
  }

  async getHistoryRecord(dateStr: string): Promise<HistoryRecord | null> {
    if (!this.rdbStore) return null;

    const predicates = new relationalStore.RdbPredicates('history_records');
    predicates.equalTo('date', dateStr);

    const result = await this.rdbStore.query(predicates, ['*']);
    const records = this.cursorToHistoryRecords(result);
    return records.length > 0 ? records[0] : null;
  }

  async getHistoryRecords(startDate: string, endDate: string): Promise<HistoryRecord[]> {
    if (!this.rdbStore) return [];

    const predicates = new relationalStore.RdbPredicates('history_records');
    predicates.greaterThanOrEqualTo('date', startDate);
    predicates.lessThanOrEqualTo('date', endDate);
    predicates.orderByAsc('date');

    const result = await this.rdbStore.query(predicates, ['*']);
    return this.cursorToHistoryRecords(result);
  }

  async getStatsForPeriod(period: 'week' | 'month' | 'year'): Promise<StatsResult> {
    const result: StatsResult = {
      totalCompleted: 0,
      totalTasks: 0,
      avgCompletion: 0,
      maxStreak: 0,
      currentStreak: 0,
      categoryStats: []
    };

    if (!this.rdbStore) {
      return result;
    }

    const today = new Date();
    let startDate = new Date();
    
    if (period === 'week') {
      startDate.setDate(today.getDate() - 7);
    } else if (period === 'month') {
      startDate.setMonth(today.getMonth() - 1);
    } else {
      startDate.setFullYear(today.getFullYear() - 1);
    }

    const startDateStr = this.formatDate(startDate);
    const endDateStr = this.formatDate(today);

    const tasks = await this.getTasks();
    const records = await this.getHistoryRecords(startDateStr, endDateStr);
    const categories = await this.getCategories();

    let totalCompleted = 0;
    let totalTasksCount = 0;

    for (const task of tasks) {
      if (task.date >= startDateStr && task.date <= endDateStr) {
        totalTasksCount++;
        if (task.isCompleted) {
          totalCompleted++;
        }
      }
    }

    let totalCompletionRate = 0;
    let daysWithData = 0;
    let maxStreak = 0;
    let currentStreak = 0;
    let tempStreak = 0;

    for (const record of records) {
      if (record.totalCount > 0) {
        daysWithData++;
        totalCompletionRate += Math.round((record.completedCount / record.totalCount) * 100);
      }
      
      if (record.completedCount > 0) {
        tempStreak++;
        if (tempStreak > maxStreak) {
          maxStreak = tempStreak;
        }
      } else {
        tempStreak = 0;
      }
    }

    const todayStr = this.formatDate(today);
    let todayRecord: HistoryRecord | null = null;
    for (const record of records) {
      if (record.date === todayStr) {
        todayRecord = record;
        break;
      }
    }
    
    if (todayRecord !== null && todayRecord.completedCount > 0) {
      currentStreak = tempStreak;
    } else {
      currentStreak = 0;
    }

    const categoryStats: CategoryStat[] = [];
    for (const cat of categories) {
      let catCompleted = 0;
      let catTotal = 0;
      
      for (const task of tasks) {
        if (task.categoryId === cat.id && task.date >= startDateStr && task.date <= endDateStr) {
          catTotal++;
          if (task.isCompleted) {
            catCompleted++;
          }
        }
      }
      
      categoryStats.push({
        categoryId: cat.id,
        completed: catCompleted,
        total: catTotal
      });
    }

    result.totalCompleted = totalCompleted;
    result.totalTasks = totalTasksCount;
    result.avgCompletion = daysWithData > 0 ? Math.round(totalCompletionRate / daysWithData) : 0;
    result.maxStreak = maxStreak;
    result.currentStreak = currentStreak;
    result.categoryStats = categoryStats;

    return result;
  }

  // ============ 设置管理（Preferences） ============

  private async getSettingsPref() {
    if (!this.context) return null;
    try {
      const pref = await preferences.getPreferences(this.context, 'timeplan_settings');
      return pref;
    } catch (err) {
      console.error('SQLiteDatabase', 'getSettingsPref failed', JSON.stringify(err));
      return null;
    }
  }

  async isNotificationEnabled(): Promise<boolean> {
    return true;
  }

  async setNotificationEnabled(enabled: boolean): Promise<void> {
  }

  async isQuotesEnabled(): Promise<boolean> {
    return true;
  }

  async setQuotesEnabled(enabled: boolean): Promise<void> {
  }

  // ============ 徽章解锁状态（Preferences） ============

  async getUnlockedBadges(): Promise<string[]> {
    return [];
  }

  async unlockBadge(badgeId: string): Promise<boolean> {
    return false;
  }

  // ============ 清除所有数据 ============

  async clearAllData(): Promise<void> {
    if (!this.rdbStore) return;

    // 清空所有表
    await this.rdbStore.executeSql('DELETE FROM subtasks');
    await this.rdbStore.executeSql('DELETE FROM tasks');
    await this.rdbStore.executeSql('DELETE FROM goals');
    await this.rdbStore.executeSql('DELETE FROM history_records');

    // 清空设置和徽章
    const pref = await this.getSettingsPref();
    if (pref) {
      await pref.delete('unlocked_badges');
      await pref.flush();
    }
  }

  // ============ 任务提醒管理 ============

  async cancelTaskReminders(task: Task): Promise<void> {
    if (!task.timeBlocks) return;
    for (const block of task.timeBlocks) {
      if (block.reminderId && block.reminderId > 0) {
        await ReminderManager.cancelReminder(block.reminderId);
      }
    }
  }

  // ============ 徽章检测 ============

  async checkAndUnlockBadges(): Promise<string[]> {
    const newlyUnlocked: string[] = [];
    const tasks = await this.getTasks();
    const goals = await this.getGoals();
    const todayStr = this.formatDate(new Date());
    const todayRecord = await this.getHistoryRecord(todayStr);
    const todayStreak = todayRecord ? todayRecord.streak : 0;
    const records = await this.getHistoryRecords(
      this.formatDate(new Date(Date.now() - 30 * 24 * 60 * 60 * 1000)),
      todayStr
    );

    const totalCompleted = tasks.filter(t => t.isCompleted).length;

    // 🌱 初心者：完成第一个任务
    if (totalCompleted >= 1) {
      if (await this.unlockBadge('first_task')) newlyUnlocked.push('first_task');
    }

    // 🔥 连续3天
    if (todayStreak >= 3) {
      if (await this.unlockBadge('streak_3')) newlyUnlocked.push('streak_3');
    }

    // ⚡ 连续7天
    if (todayStreak >= 7) {
      if (await this.unlockBadge('streak_7')) newlyUnlocked.push('streak_7');
    }

    // 🎯 目标达人：完成第一个目标
    const completedGoals = goals.filter(g => g.isCompleted).length;
    if (completedGoals >= 1) {
      if (await this.unlockBadge('first_goal')) newlyUnlocked.push('first_goal');
    }

    // 📊 数据控：连续7天有任务记录
    const consecutiveDays = this.calculateConsecutiveRecordDays(records, todayStr);
    if (consecutiveDays >= 7) {
      if (await this.unlockBadge('record_7')) newlyUnlocked.push('record_7');
    }

    // 🏆 百 task 斩：累计完成100个任务
    if (totalCompleted >= 100) {
      if (await this.unlockBadge('tasks_100')) newlyUnlocked.push('tasks_100');
    }

    return newlyUnlocked;
  }

  private calculateConsecutiveRecordDays(records: HistoryRecord[], todayStr: string): number {
    let count = 0;
    const date = new Date(todayStr);

    for (let i = 0; i < 365; i++) {
      const d = new Date(date);
      d.setDate(d.getDate() - i);
      const dStr = this.formatDate(d);
      let found = false;
      for (const r of records) {
        if (r.date === dStr) {
          found = true;
          if (r.totalCount > 0) {
            count++;
          }
          break;
        }
      }
      if (!found) {
        break;
      }
    }
    return count;
  }

  private taskToValues(task: Task): relationalStore.ValuesBucket {
    return {
      id: task.id,
      title: task.title,
      date: task.date,
      time: task.time,
      time_blocks: JSON.stringify(task.timeBlocks),
      category_id: task.categoryId,
      priority: task.priority,
      is_completed: task.isCompleted ? 1 : 0,
      repeat: task.repeat,
      reminder_type: task.reminderType,
      reminder_advance_time: task.reminderAdvanceTime,
      remark: task.remark || '',
      completed_dates: JSON.stringify(task.completedDates || []),
      end_date: task.endDate || '',
      goal_id: task.goalId || '',
      created_at: task.createdAt,
      updated_at: task.updatedAt
    };
  }

  private cursorToTasks(result: relationalStore.ResultSet): Task[] {
    const tasks: Task[] = [];
    while (result.goToNextRow()) {
      const timeBlocksStr = result.getString(result.getColumnIndex('time_blocks')) || '[]';
      const completedDatesStr = result.getString(result.getColumnIndex('completed_dates')) || '[]';

      const timeBlocksData = JSON.parse(timeBlocksStr) as Array<Object>;
      const timeBlocks: TimeBlock[] = [];
      for (const bObj of timeBlocksData) {
        const b = bObj as Record<string, Object>;
        timeBlocks.push(new TimeBlock(b.startTime as string, b.endTime as string, b.reminderId as number));
      }

      tasks.push(new Task(
        result.getString(result.getColumnIndex('id')),
        result.getString(result.getColumnIndex('title')),
        result.getString(result.getColumnIndex('date')),
        result.getString(result.getColumnIndex('time')),
        result.getString(result.getColumnIndex('category_id')),
        result.getString(result.getColumnIndex('priority')) as 'high' | 'medium' | 'low',
        result.getLong(result.getColumnIndex('is_completed')) === 1,
        result.getString(result.getColumnIndex('repeat')) as 'none' | 'daily' | 'weekly' | 'monthly',
        result.getString(result.getColumnIndex('remark')) || undefined,
        timeBlocks,
        JSON.parse(completedDatesStr),
        result.getString(result.getColumnIndex('end_date')) || undefined,
        result.getString(result.getColumnIndex('goal_id')) || undefined,
        result.getString(result.getColumnIndex('reminder_type')) as 'notification' | 'alarm',
        result.getLong(result.getColumnIndex('reminder_advance_time')) as 0 | 5 | 15 | 30 | 60,
        result.getString(result.getColumnIndex('created_at')),
        result.getString(result.getColumnIndex('updated_at'))
      ));
    }
    result.close();
    return tasks;
  }

  private goalToValues(goal: Goal): relationalStore.ValuesBucket {
    return {
      id: goal.id,
      title: goal.title,
      time_frame: goal.timeFrame,
      deadline: goal.deadline,
      is_completed: goal.isCompleted ? 1 : 0,
      total_tasks: goal.totalTasks,
      completed_tasks: goal.completedTasks,
      progress: goal.progress,
      created_at: goal.createdAt,
      updated_at: goal.updatedAt
    };
  }

  private cursorToGoals(result: relationalStore.ResultSet): Goal[] {
    const goals: Goal[] = [];
    while (result.goToNextRow()) {
      goals.push(new Goal(
        result.getString(result.getColumnIndex('id')),
        result.getString(result.getColumnIndex('title')),
        result.getString(result.getColumnIndex('time_frame')) as '周目标' | '月目标' | '季度目标' | '年目标' | '自定义',
        result.getString(result.getColumnIndex('deadline')),
        result.getLong(result.getColumnIndex('is_completed')) === 1,
        result.getLong(result.getColumnIndex('total_tasks')),
        result.getLong(result.getColumnIndex('completed_tasks')),
        result.getLong(result.getColumnIndex('progress')),
        result.getString(result.getColumnIndex('created_at')),
        result.getString(result.getColumnIndex('updated_at'))
      ));
    }
    result.close();
    return goals;
  }

  private cursorToCategories(result: relationalStore.ResultSet): Category[] {
    const categories: Category[] = [];
    while (result.goToNextRow()) {
      categories.push(new Category(
        result.getString(result.getColumnIndex('id')),
        result.getString(result.getColumnIndex('name')),
        result.getString(result.getColumnIndex('color')),
        result.getString(result.getColumnIndex('icon')),
        result.getString(result.getColumnIndex('created_at'))
      ));
    }
    result.close();
    return categories;
  }

  private cursorToSubTasks(result: relationalStore.ResultSet): SubTask[] {
    const subTasks: SubTask[] = [];
    while (result.goToNextRow()) {
      subTasks.push(new SubTask(
        result.getString(result.getColumnIndex('id')),
        result.getString(result.getColumnIndex('task_id')),
        result.getString(result.getColumnIndex('title')),
        result.getLong(result.getColumnIndex('is_completed')) === 1,
        result.getLong(result.getColumnIndex('order_index'))
      ));
    }
    result.close();
    return subTasks;
  }

  private cursorToHistoryRecords(result: relationalStore.ResultSet): HistoryRecord[] {
    const records: HistoryRecord[] = [];
    while (result.goToNextRow()) {
      records.push(new HistoryRecord(
        result.getString(result.getColumnIndex('id')),
        result.getString(result.getColumnIndex('date')),
        result.getLong(result.getColumnIndex('completed_count')),
        result.getLong(result.getColumnIndex('total_count')),
        result.getLong(result.getColumnIndex('streak')),
        result.getString(result.getColumnIndex('created_at'))
      ));
    }
    result.close();
    return records;
  }
}
