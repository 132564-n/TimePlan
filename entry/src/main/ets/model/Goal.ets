@Observed
export class Goal {
  id: string;
  title: string;
  timeFrame: '周目标' | '月目标' | '季度目标' | '年目标' | '自定义';
  deadline: string;
  isCompleted: boolean;
  totalTasks: number;
  completedTasks: number;
  progress: number;
  createdAt: string;
  updatedAt: string;

  constructor(
    id: string,
    title: string,
    timeFrame: '周目标' | '月目标' | '季度目标' | '年目标' | '自定义',
    deadline: string,
    isCompleted: boolean = false,
    totalTasks: number = 0,
    completedTasks: number = 0,
    progress: number = 0,
    createdAt: string = new Date().toISOString(),
    updatedAt: string = new Date().toISOString()
  ) {
    this.id = id;
    this.title = title;
    this.timeFrame = timeFrame;
    this.deadline = deadline;
    this.isCompleted = isCompleted;
    this.totalTasks = totalTasks;
    this.completedTasks = completedTasks;
    this.progress = progress;
    this.createdAt = createdAt;
    this.updatedAt = updatedAt;
  }
}
