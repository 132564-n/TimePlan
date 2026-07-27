@Observed
export class SubTask {
  id: string;
  taskId: string;
  title: string;
  isCompleted: boolean;
  orderIndex: number;

  constructor(
    id: string,
    taskId: string,
    title: string,
    isCompleted: boolean = false,
    orderIndex: number = 0
  ) {
    this.id = id;
    this.taskId = taskId;
    this.title = title;
    this.isCompleted = isCompleted;
    this.orderIndex = orderIndex;
  }
}
