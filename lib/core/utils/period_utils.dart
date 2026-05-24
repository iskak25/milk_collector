/// Расчёт периодов оплаты: 1–10, 11–20, 21–конец месяца.
enum PaymentPeriod {
  first(1, 'Период 1 (1–10)'),
  second(2, 'Период 2 (11–20)'),
  third(3, 'Период 3 (21–конец)');

  const PaymentPeriod(this.number, this.label);
  final int number;
  final String label;

  static PaymentPeriod forDate(DateTime date) {
    final day = date.day;
    if (day <= 10) return PaymentPeriod.first;
    if (day <= 20) return PaymentPeriod.second;
    return PaymentPeriod.third;
  }

  DateTime rangeStart(DateTime month) {
    switch (this) {
      case PaymentPeriod.first:
        return DateTime(month.year, month.month, 1);
      case PaymentPeriod.second:
        return DateTime(month.year, month.month, 11);
      case PaymentPeriod.third:
        return DateTime(month.year, month.month, 21);
    }
  }

  DateTime rangeEnd(DateTime month) {
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    switch (this) {
      case PaymentPeriod.first:
        return DateTime(month.year, month.month, 10, 23, 59, 59);
      case PaymentPeriod.second:
        return DateTime(month.year, month.month, 20, 23, 59, 59);
      case PaymentPeriod.third:
        return DateTime(month.year, month.month, lastDay, 23, 59, 59);
    }
  }

}

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

double calculatePayment(double liters, double tariff) => liters * tariff;
