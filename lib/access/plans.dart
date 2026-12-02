import '../server/dto/billing.dart';

export '../core/dates.dart' show formatBillingDate;

// How mobile words a plan and a billing date.

String planName(Plan plan) => plan.displayName;

/// A rung's price as the account screen prints it — "$9.99", "€19.99". Null
/// for a rung with no amount, which means *unknown*, not free.
String? formatPrice(int? amount, String? currency) {
  if (amount == null || amount <= 0 || currency == null) return null;
  final symbol = switch (currency.toLowerCase()) {
    'usd' => r'$',
    'eur' => '€',
    'gbp' => '£',
    'cad' => r'CA$',
    'aud' => r'A$',
    'chf' => 'CHF ',
    _ => '${currency.toUpperCase()} ',
  };
  final major = amount ~/ 100;
  final minor = (amount % 100).toString().padLeft(2, '0');
  return '$symbol$major.$minor';
}
