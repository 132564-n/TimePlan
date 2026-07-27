# ADR-002: 子任务 UI 接入 Detail 页

- 状态：已接受
- 日期：2026-07-25
- 决策者：用户 + AI 质询共识

## 背景

`SubTask` 模型和数据库方法（`addSubTask`、`getSubTasksByTaskId`、`updateSubTask`、`deleteSubTask`）已完整实现，但没有任何 UI 接入。子任务功能是个空壳。

Detail 页本来就要从旧 `Database` 类迁移到 `SQLiteDatabase` 并支持优先级/分类/目标编辑，是一次大改。

## 决策

**在 Detail 页修复时一并接入子任务 UI。**

## 理由

1. Detail 页本来就要大改，顺手加子任务列表成本最低
2. 分开做会导致 Detail 页改两次，重复劳动
3. 子任务最自然的容器是任务详情页（参考滴答清单、Todoist）
4. 数据层已就绪，只差 UI 这一步就能完整可用

## 后果

- Detail 页功能更完整：基本信息 + 分类/优先级/目标 + 子任务 + 时间安排
- 子任务支持增删改勾选，`isCompleted` 状态实时同步数据库
- 子任务完成进度显示（`已完成数/总数`）
