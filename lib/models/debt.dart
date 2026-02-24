class Debt {
  final String id;
  final String userId;
  final String name;
  final DebtType debtType;
  final double? originalAmount;
  final double currentBalance;
  final double interestRate;
  final String interestType; // 'conventional' or 'islamic'
  final double? minimumPayment;
  final double? monthlyInstalment;
  final int? dueDay;
  final DateTime? startDate;
  final DateTime? expectedEndDate;
  final bool isActive;
  final String? notes;
  final DateTime createdAt;

  Debt({
    required this.id,
    required this.userId,
    required this.name,
    required this.debtType,
    this.originalAmount,
    required this.currentBalance,
    required this.interestRate,
    this.interestType = 'conventional',
    this.minimumPayment,
    this.monthlyInstalment,
    this.dueDay,
    this.startDate,
    this.expectedEndDate,
    this.isActive = true,
    this.notes,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Debt.fromJson(Map<String, dynamic> json) {
    return Debt(
      id: json['id'],
      userId: json['user_id'],
      name: json['name'],
      debtType: DebtType.fromString(json['debt_type']),
      originalAmount: json['original_amount']?.toDouble(),
      currentBalance: json['current_balance'].toDouble(),
      interestRate: json['interest_rate'].toDouble(),
      interestType: json['interest_type'] ?? 'conventional',
      minimumPayment: json['minimum_payment']?.toDouble(),
      monthlyInstalment: json['monthly_instalment']?.toDouble(),
      dueDay: json['due_day'],
      startDate: json['start_date'] != null ? DateTime.parse(json['start_date']) : null,
      expectedEndDate: json['expected_end_date'] != null ? DateTime.parse(json['expected_end_date']) : null,
      isActive: json['is_active'] ?? true,
      notes: json['notes'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'debt_type': debtType.value,
      'original_amount': originalAmount,
      'current_balance': currentBalance,
      'interest_rate': interestRate,
      'interest_type': interestType,
      'minimum_payment': minimumPayment,
      'monthly_instalment': monthlyInstalment,
      'due_day': dueDay,
      'start_date': startDate?.toIso8601String(),
      'expected_end_date': expectedEndDate?.toIso8601String(),
      'is_active': isActive,
      'notes': notes,
    };
  }

  /// Calculate months to payoff using avalanche/snowball
  int monthsToPayoff(double monthlyPayment) {
    if (monthlyPayment <= 0 || currentBalance <= 0) return 0;
    double balance = currentBalance;
    double monthlyRate = interestRate / 100 / 12;
    int months = 0;
    while (balance > 0 && months < 600) { // max 50 years
      double interest = balance * monthlyRate;
      double principal = monthlyPayment - interest;
      if (principal <= 0) return -1; // will never pay off
      balance -= principal;
      months++;
    }
    return months;
  }

  /// Calculate total interest paid over payoff period
  double totalInterestPaid(double monthlyPayment) {
    if (monthlyPayment <= 0 || currentBalance <= 0) return 0;
    double balance = currentBalance;
    double monthlyRate = interestRate / 100 / 12;
    double totalInterest = 0;
    int months = 0;
    while (balance > 0 && months < 600) {
      double interest = balance * monthlyRate;
      totalInterest += interest;
      double principal = monthlyPayment - interest;
      if (principal <= 0) return -1;
      balance -= principal;
      months++;
    }
    return totalInterest;
  }
}

enum DebtType {
  creditCard('credit_card', 'Credit Card', '💳'),
  personalLoan('personal_loan', 'Personal Loan', '🏦'),
  ptptn('ptptn', 'PTPTN', '🎓'),
  hirePurchase('hire_purchase', 'Hire Purchase', '🚗'),
  bnpl('bnpl', 'BNPL', '📱'),
  asbLoan('asb_loan', 'ASB Loan', '📈'),
  housingLoan('housing_loan', 'Housing Loan', '🏠'),
  other('other', 'Other', '📌');

  final String value;
  final String label;
  final String icon;

  const DebtType(this.value, this.label, this.icon);

  static DebtType fromString(String value) {
    return DebtType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => DebtType.other,
    );
  }
}
