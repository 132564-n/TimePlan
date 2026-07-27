# ADR-006: 成就系统设计（6 徽章 + 打卡检测 + StatsView 展示）

- 状态：已接受
- 日期：2026-07-25
- 决策者：用户 + AI 质询共识

## 背景

"成就系统"范围可大可小，需要明确边界，避免过度工程。最小可用成就系统需要：徽章定义、检测机制、展示 UI 三部分。

## 决策

**6 个徽章起步，在 `recordCompletion` 时检测，解锁状态存 Preferences，在 StatsView 顶部展示成就墙。**

### 6 个徽章

| ID | 图标 | 名称 | 触发条件 |
|----|------|------|---------|
| `first_task` | 🌱 | 初心者 | 完成第一个任务 |
| `streak_3` | 🔥 | 连续3天 | 连续打卡3天 |
| `streak_7` | ⚡ | 连续7天 | 连续打卡7天 |
| `first_goal` | 🎯 | 目标达人 | 完成第一个目标 |
| `record_7` | 📊 | 数据控 | 连续7天有任务记录 |
| `tasks_100` | 🏆 | 百task斩 | 累计完成100个任务 |

### 检测时机

在 StatsView 的 `loadData` 中调用 `checkAndUnlockBadges()`，该方法查询当前任务/目标/历史数据，判断是否满足解锁条件，新解锁时弹 Toast 提示。

### 展示位置

StatsView 顶部"成就墙"区块，解锁的徽章高亮，未解锁的灰色半透明。

## 理由

1. 6 个徽章覆盖核心行为（入门、习惯、目标、坚持、里程碑），不做社交分享/排行榜/动态难度
2. `checkAndUnlockBadges` 在 `loadData` 时调用，自然且不需要定时任务
3. 徽章解锁状态是简单 KV，用 Preferences 存（和设置开关一致）
4. StatsView 已是数据展示页，徽章是数据成就的可视化，归属一致，不新增 Tab/页面

## 后果

- `SQLiteDatabase` 新增：`getUnlockedBadges`、`unlockBadge`、`checkAndUnlockBadges`、`calculateConsecutiveRecordDays`
- StatsView 新增"成就墙"区块，显示 `已解锁数/总数` 和每个徽章状态
- 新解锁时弹 Toast：`🎉 解锁成就: 徽章名`
- 不做解锁动画、不做社交分享、不做动态难度（避免过度工程）
