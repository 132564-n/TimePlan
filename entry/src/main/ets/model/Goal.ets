@Observed
export class Goal {
  id: string;
  title: string;
  timeFrame: '周目标' | '月目标' | '季度目标' | '年目标' | '自定义';
  deadline: string;
  isCompleted: boolean;

  constructor(
    id: string,
    title: string,
    timeFrame: '周目标' | '月目标' | '季度目标' | '年目标' | '自定义',
    deadline: string,
    isCompleted: boolean = false
  ) {
    this.id = id;
    this.title = title;
    this.timeFrame = timeFrame;
    this.deadline = deadline;
    this.isCompleted = isCompleted;
  }
}
