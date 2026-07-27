# ADR-003: 设置项使用 Preferences 存储

- 状态：已接受
- 日期：2026-07-25
- 决策者：用户 + AI 质询共识

## 背景

`SettingsView.ets` 调用了 `isNotificationEnabled`、`isQuotesEnabled`、`setNotificationEnabled`、`setQuotesEnabled` 四个方法，以及"清除数据"按钮调用了 `cancelTaskReminders`、`saveTasks`、`saveGoals`，这些方法在 `SQLiteDatabase` 中都不存在，导致设置页一打开就崩溃。

需要决定这些设置状态（布尔开关）存放在哪里。

## 决策

**设置开关使用 Preferences（轻量 KV 存储）；清除数据改用真实的 `clearAllData` 方法。**

## 理由

1. 设置项是简单布尔值，不需要关系查询，Preferences 是鸿蒙官方推荐的轻量配置存储
2. `SQLiteDatabase` 中新建 settings 表为一个布尔开关建表过重
3. 清除数据应调用真实的删除方法（`DELETE FROM` 各表），而非调用不存在的 save 空数组方法
4. 徽章解锁状态也属于简单 KV，一并存入 Preferences（key: `unlocked_badges`，value: JSON 字符串）

## 后果

- `SQLiteDatabase` 新增方法：`getSettingsPref`、`isNotificationEnabled`、`setNotificationEnabled`、`isQuotesEnabled`、`setQuotesEnabled`、`getUnlockedBadges`、`unlockBadge`、`clearAllData`、`cancelTaskReminders`
- 设置页不再崩溃，清除数据有确认弹窗防止误操作
- 清除数据会清空所有表 + 清空徽章 + 取消所有系统提醒
