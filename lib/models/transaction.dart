class Transaction {
  final String id;
  final String userId;
  final double amount;
  final String transactionType; // expense, income, transfer
  final String? categoryId;
  final String? merchant;
  final String? description;
  final DateTime transactionDate;
  final String source; // manual, sms, receipt, pdf_import, email, screenshot
  final String? sourceRaw;
  final String? paymentMethod;
  final String? debtId;
  final double? aiCategoryConfidence;
  final bool aiVerified;
  final bool isRecurring;
  final List<String> tags;
  final DateTime createdAt;

  // Joined fields
  final String? categoryName;
  final String? categoryIcon;

  Transaction({
    required this.id,
    required this.userId,
    required this.amount,
    this.transactionType = 'expense',
    this.categoryId,
    this.merchant,
    this.description,
    required this.transactionDate,
    this.source = 'manual',
    this.sourceRaw,
    this.paymentMethod,
    this.debtId,
    this.aiCategoryConfidence,
    this.aiVerified = false,
    this.isRecurring = false,
    this.tags = const [],
    DateTime? createdAt,
    this.categoryName,
    this.categoryIcon,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'],
      userId: json['user_id'],
      amount: json['amount'].toDouble(),
      transactionType: json['transaction_type'] ?? 'expense',
      categoryId: json['category_id'],
      merchant: json['merchant'],
      description: json['description'],
      transactionDate: DateTime.parse(json['transaction_date']),
      source: json['source'] ?? 'manual',
      sourceRaw: json['source_raw'],
      paymentMethod: json['payment_method'],
      debtId: json['debt_id'],
      aiCategoryConfidence: json['ai_category_confidence']?.toDouble(),
      aiVerified: json['ai_verified'] ?? false,
      isRecurring: json['is_recurring'] ?? false,
      tags: json['tags'] != null ? List<String>.from(json['tags']) : [],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'transaction_type': transactionType,
      'category_id': categoryId,
      'merchant': merchant,
      'description': description,
      'transaction_date': transactionDate.toIso8601String().split('T')[0],
      'source': source,
      'source_raw': sourceRaw,
      'payment_method': paymentMethod,
      'debt_id': debtId,
      'ai_category_confidence': aiCategoryConfidence,
      'ai_verified': aiVerified,
      'is_recurring': isRecurring,
      'tags': tags,
    };
  }
}
