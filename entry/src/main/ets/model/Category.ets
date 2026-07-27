@Observed
export class Category {
  id: string;
  name: string;
  color: string;
  icon: string;
  createdAt: string;

  constructor(
    id: string,
    name: string,
    color: string = '#8EC8D0',
    icon: string = '📋',
    createdAt: string = new Date().toISOString()
  ) {
    this.id = id;
    this.name = name;
    this.color = color;
    this.icon = icon;
    this.createdAt = createdAt;
  }
}
