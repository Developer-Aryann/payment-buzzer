class Payment {
  final int id;
  final double amount;
  final String source;
  final String payer;
  final String dateTime;
  final String? invoiceId;

  Payment({
    this.id = 0,
    required this.amount,
    required this.source,
    required this.payer,
    required this.dateTime,
    this.invoiceId,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id > 0) 'id': id,
      'amount': amount,
      'source': source,
      'payer': payer,
      'dateTime': dateTime,
      'invoiceId': invoiceId,
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] as int,
      amount: (map['amount'] as num).toDouble(),
      source: map['source'] as String,
      payer: map['payer'] as String,
      dateTime: map['dateTime'] as String,
      invoiceId: map['invoiceId'] as String?,
    );
  }
}