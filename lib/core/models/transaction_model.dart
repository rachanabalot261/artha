class TransactionModel {
  final int? id; // null before it is saved, set by the database
  final String merchant; // who was paid: "Swiggy", "Asha K"
  final double amount; // in rupees, always positive
  final String category; // "Food", "Transport", see CategoryModel
  final String type; // "debit" (paid) or "credit" (received)
  final DateTime date; // when it happened
  final String source; // "sms" or "manual"
  final String? rawSms; // the message it was read from
  final String? account; // last digits of the account, at most four
  final String?
      upiRef; // UPI reference number, the same in every message about this payment

  TransactionModel({
    this.id,
    required this.merchant,
    required this.amount,
    required this.category,
    required this.type,
    required this.date,
    required this.source,
    this.rawSms,
    this.account,
    this.upiRef,
  });

  // Convert object → Map for saving to database
  Map<String, dynamic> toMap() => {
        'id': id,
        'merchant': merchant,
        'amount': amount,
        'category': category,
        'type': type,
        'date': date.toIso8601String(),
        'source': source,
        'raw_sms': rawSms,
        'account': account,
        'upi_ref': upiRef,
      };

  // Convert Map from database → object
  factory TransactionModel.fromMap(Map<String, dynamic> map) =>
      TransactionModel(
        id: map['id'],
        merchant: map['merchant'] ?? 'Unknown',
        amount: (map['amount'] as num).toDouble(),
        category: map['category'] ?? 'Other',
        type: map['type'] ?? 'debit',
        date: DateTime.parse(map['date']),
        source: map['source'] ?? 'manual',
        rawSms: map['raw_sms'],
        account: map['account'],
        upiRef: map['upi_ref'],
      );

  TransactionModel copyWith({
    int? id,
    String? merchant,
    double? amount,
    String? category,
    String? type,
    DateTime? date,
    String? source,
    String? rawSms,
    String? account,
    String? upiRef,
  }) =>
      TransactionModel(
        id: id ?? this.id,
        merchant: merchant ?? this.merchant,
        amount: amount ?? this.amount,
        category: category ?? this.category,
        type: type ?? this.type,
        date: date ?? this.date,
        source: source ?? this.source,
        rawSms: rawSms ?? this.rawSms,
        account: account ?? this.account,
        upiRef: upiRef ?? this.upiRef,
      );
}
