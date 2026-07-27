@Observed
export class HistoryRecord {
  id: string;
  date: string;
  completedCount: number;
  totalCount: number;
  streak: number;
  createdAt: string;

  constructor(
    id: string,
    date: string,
    completedCount: number = 0,
    totalCount: number = 0,
    streak: number = 0,
    createdAt: string = new Date().toISOString()
  ) {
    this.id = id;
    this.date = date;
    this.completedCount = completedCount;
    this.totalCount = totalCount;
    this.streak = streak;
    this.createdAt = createdAt;
  }
}
