/// Валюта: сом (Кыргызстан).
const String currencyUnit = 'сом';

String formatMoney(double value, {int decimals = 2}) =>
    '${value.toStringAsFixed(decimals)} $currencyUnit';

String formatMoneyInt(double value) => formatMoney(value, decimals: 0);

String formatTariff(double value) => '${value.toStringAsFixed(2)} $currencyUnit/л';
