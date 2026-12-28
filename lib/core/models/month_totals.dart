/// Income and spending of one month, for the trend chart and the chat.
class MonthTotals {
  final DateTime month;
  final double income, spent;
  const MonthTotals(this.month, {this.income = 0, this.spent = 0});
}
