class Expense {
  const Expense({
    required this.id,
    required this.concept,
    required this.amount,
    required this.createdAt,
  });

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as String,
      concept: json['concept'] as String,
      amount: (json['amount'] as num).toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String id;
  final String concept;
  final double amount;
  final DateTime createdAt;

  // Centavos enteros, como en el resto del dinero del proyecto.
  int get amountCents => (amount * 100).round();
}