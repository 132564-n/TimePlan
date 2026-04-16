export class QuoteUtil {
  private static quotes: string[] = [
    '今天也辛苦了，去喝杯热茶吧~',
    '每一个微小的完成，都在靠近更好的自己。',
    '别着急，慢慢来也是一种前进。',
    '给自己一个小小的拥抱，今天做得很棒！',
    '就算是一点点进步，也值得被看见。',
    '生活不是赶路，而是感受路。',
    '疲惫的时候，允许自己停下来休息一下。',
    '你比自己想象的要优秀得多哦。',
    '今天又是充满希望的一天！',
    '你的努力，时间看得见。'
  ];

  static getRandomQuote(): string {
    const index = Math.floor(Math.random() * QuoteUtil.quotes.length);
    return QuoteUtil.quotes[index];
  }
}
