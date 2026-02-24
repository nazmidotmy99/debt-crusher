/// SMS Parser Service
/// Parses Malaysian bank transaction SMS into structured data
/// 
/// Supported banks: CIMB, Maybank, HLB, Public Bank, RHB, AmBank, Bank Islam, Bank Rakyat

class ParsedTransaction {
  final double amount;
  final String? merchant;
  final DateTime? date;
  final String bankName;
  final String transactionType; // 'debit' or 'credit'
  final String rawSms;

  ParsedTransaction({
    required this.amount,
    this.merchant,
    this.date,
    required this.bankName,
    this.transactionType = 'debit',
    required this.rawSms,
  });
}

class SmsParserService {
  // Bank SMS patterns
  static final List<BankPattern> _patterns = [
    // CIMB
    BankPattern(
      bank: 'CIMB',
      regex: RegExp(r'CIMB:.*debited\s+RM([\d,]+\.?\d*)\s+on\s+(\d{2}/\d{2}/\d{2,4})\s+at\s+(.+)', caseSensitive: false),
      amountGroup: 1,
      dateGroup: 2,
      merchantGroup: 3,
    ),
    BankPattern(
      bank: 'CIMB',
      regex: RegExp(r'RM([\d,]+\.?\d*)\s+was charged to your CIMB.*at\s+(.+)\s+on\s+(\d{2}/\d{2}/\d{4})', caseSensitive: false),
      amountGroup: 1,
      merchantGroup: 2,
      dateGroup: 3,
    ),
    // Maybank
    BankPattern(
      bank: 'Maybank',
      regex: RegExp(r'RM([\d,]+\.?\d*)\s+was charged to your Maybank.*at\s+(.+)\s+on\s+(\d{2}/\d{2}/\d{4})', caseSensitive: false),
      amountGroup: 1,
      merchantGroup: 2,
      dateGroup: 3,
    ),
    BankPattern(
      bank: 'Maybank',
      regex: RegExp(r'Maybank:.*RM([\d,]+\.?\d*)\s+debited from\s+.*on\s+(\d{2}/\d{2}/\d{2,4})', caseSensitive: false),
      amountGroup: 1,
      dateGroup: 2,
    ),
    // Hong Leong Bank
    BankPattern(
      bank: 'HLB',
      regex: RegExp(r'HLB:?\s*RM([\d,]+\.?\d*)\s+deducted from', caseSensitive: false),
      amountGroup: 1,
    ),
    // Public Bank
    BankPattern(
      bank: 'Public Bank',
      regex: RegExp(r'PBB:?\s*Card ending\s+\d+\s+RM([\d,]+\.?\d*)\s+(.+)\s+(\d{2}-\w{3}-\d{2})', caseSensitive: false),
      amountGroup: 1,
      merchantGroup: 2,
      dateGroup: 3,
    ),
    // RHB
    BankPattern(
      bank: 'RHB',
      regex: RegExp(r'RHB Alert:?\s*RM([\d,]+\.?\d*)\s+debit from.*on\s+(\d{2}/\d{2}/\d{4})', caseSensitive: false),
      amountGroup: 1,
      dateGroup: 2,
    ),
    // AmBank
    BankPattern(
      bank: 'AmBank',
      regex: RegExp(r'AmBank:?\s*RM([\d,]+\.?\d*)\s+charged to.*at\s+(.+)', caseSensitive: false),
      amountGroup: 1,
      merchantGroup: 2,
    ),
    // Bank Islam
    BankPattern(
      bank: 'Bank Islam',
      regex: RegExp(r'Bank Islam:?\s*RM([\d,]+\.?\d*)\s+.*deducted', caseSensitive: false),
      amountGroup: 1,
    ),
    // Bank Rakyat
    BankPattern(
      bank: 'Bank Rakyat',
      regex: RegExp(r'Bank Rakyat:?\s*RM([\d,]+\.?\d*)\s+.*debit', caseSensitive: false),
      amountGroup: 1,
    ),
    // Generic fallback — catches "RM XX.XX" from any bank SMS
    BankPattern(
      bank: 'Unknown',
      regex: RegExp(r'(?:debit|charged|spent|deducted|payment).*RM\s?([\d,]+\.?\d*)', caseSensitive: false),
      amountGroup: 1,
    ),
  ];

  /// Parse a single SMS message
  static ParsedTransaction? parse(String sms) {
    for (final pattern in _patterns) {
      final match = pattern.regex.firstMatch(sms);
      if (match != null) {
        final amountStr = match.group(pattern.amountGroup)?.replaceAll(',', '');
        if (amountStr == null) continue;

        final amount = double.tryParse(amountStr);
        if (amount == null || amount <= 0) continue;

        String? merchant;
        if (pattern.merchantGroup != null) {
          merchant = match.group(pattern.merchantGroup!)?.trim();
        }

        DateTime? date;
        if (pattern.dateGroup != null) {
          final dateStr = match.group(pattern.dateGroup!);
          date = _parseDate(dateStr);
        }

        return ParsedTransaction(
          amount: amount,
          merchant: merchant,
          date: date ?? DateTime.now(),
          bankName: pattern.bank,
          rawSms: sms,
        );
      }
    }
    return null;
  }

  /// Parse various date formats from bank SMS
  static DateTime? _parseDate(String? dateStr) {
    if (dateStr == null) return null;
    
    // Try DD/MM/YYYY
    final dmy = RegExp(r'(\d{2})/(\d{2})/(\d{2,4})').firstMatch(dateStr);
    if (dmy != null) {
      int year = int.parse(dmy.group(3)!);
      if (year < 100) year += 2000;
      return DateTime(year, int.parse(dmy.group(2)!), int.parse(dmy.group(1)!));
    }

    // Try DD-MMM-YY (e.g., 24-FEB-26)
    final dmy2 = RegExp(r'(\d{2})-(\w{3})-(\d{2})').firstMatch(dateStr);
    if (dmy2 != null) {
      final months = {'JAN': 1, 'FEB': 2, 'MAR': 3, 'APR': 4, 'MAY': 5, 'JUN': 6,
                       'JUL': 7, 'AUG': 8, 'SEP': 9, 'OCT': 10, 'NOV': 11, 'DEC': 12};
      final month = months[dmy2.group(2)!.toUpperCase()];
      if (month != null) {
        return DateTime(2000 + int.parse(dmy2.group(3)!), month, int.parse(dmy2.group(1)!));
      }
    }

    return null;
  }
}

class BankPattern {
  final String bank;
  final RegExp regex;
  final int amountGroup;
  final int? merchantGroup;
  final int? dateGroup;

  BankPattern({
    required this.bank,
    required this.regex,
    required this.amountGroup,
    this.merchantGroup,
    this.dateGroup,
  });
}
