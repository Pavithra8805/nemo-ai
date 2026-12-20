import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';

/// Parses a bank statement PDF entirely on-device.
///
/// The parser is intentionally forgiving: it extracts dates, descriptions and
/// amounts from free text, guesses the sign of each amount (using a running
/// balance when one is present) and categorises each transaction with keyword
/// rules. Everything it produces can be reviewed and corrected by the user,
/// which is why a low-confidence line is still returned rather than dropped.
class StatementParser {
  static const _uuid = Uuid();

  /// Extracts all text from the PDF and turns it into transactions.
  static StatementResult parse(Uint8List bytes, String fileName) {
    try {
      final doc = PdfDocument(inputBytes: bytes);
      final text = PdfTextExtractor(doc).extractText();
      final pageCount = doc.pages.count;
      doc.dispose();
      final result = parseText(text, fileName);
      result.pageCount = pageCount;
      result.snippet = _snippet(text);
      if (result.transactions.isEmpty) {
        result.error =
            'We could not read any transactions from this PDF. It may be scanned '
            'or image-based. You can still enter your numbers manually.';
      }
      return result;
    } catch (e) {
      return StatementResult(
        fileName: fileName,
        error:
            'This file could not be processed. Please make sure it is a valid, '
            'text-based PDF bank statement.',
      );
    }
  }

  /// Pure-text entry point (also used by tests and by pasted statements).
  static StatementResult parseText(String rawText, String fileName) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final txns = <Txn>[];
    double? prevBalance;

    for (final line in lines) {
      final dateMatch = _dateRe.firstMatch(line);
      if (dateMatch == null) continue;
      final date = _parseDate(dateMatch.group(0)!);
      if (date == null) continue;

      final amounts = _amountsIn(line);
      if (amounts.isEmpty) continue;

      double amount;
      double? balance;
      if (amounts.length >= 2) {
        // Last number is usually the running balance.
        amount = amounts[amounts.length - 2];
        balance = amounts.last;
      } else {
        amount = amounts.first;
      }
      if (amount == 0) continue;

      // Sign: trust a running balance change, else fall back to keywords.
      bool isIncome;
      if (prevBalance != null && balance != null && (balance - prevBalance).abs() > 0.001) {
        isIncome = balance > prevBalance;
      } else {
        isIncome = _looksLikeIncome(line);
      }
      if (balance != null) prevBalance = balance;

      final description = _describe(line, dateMatch.group(0)!);
      final signed = isIncome ? amount.abs() : -amount.abs();

      txns.add(Txn(
        id: _uuid.v4(),
        date: date,
        description: description.isEmpty ? 'Transaction' : description,
        amount: signed,
        category: categorize(description, isIncome: isIncome),
      ));
    }

    // Newest first, and drop obvious duplicates.
    final seen = <String>{};
    final deduped = <Txn>[];
    for (final t in txns) {
      final key = '${t.date.toIso8601String()}|${t.amount}|${t.description}';
      if (seen.add(key)) deduped.add(t);
    }
    deduped.sort((a, b) => b.date.compareTo(a.date));

    return StatementResult(
      fileName: fileName,
      rawLineCount: lines.length,
      transactions: deduped,
    );
  }

  /// Renders a short snippet of the raw text, used to preview the document.
  static List<String> _snippet(String rawText) {
    return rawText
        .split(RegExp(r'[\r\n]+'))
        .map((l) => l.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((l) => l.isNotEmpty)
        .take(7)
        .toList();
  }

  // ---- helpers -----------------------------------------------------------

  static final _dateRe = RegExp(
    r'(\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4})|(\d{4}[/\-.]\d{1,2}[/\-.]\d{1,2})|'
    r'(\d{1,2}\s(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s\d{2,4})',
    caseSensitive: false,
  );

  static final _amountRe = RegExp(
    r'(?<![\d/.-])(?:₹|Rs\.?|INR)?\s?(\d{1,3}(?:,\d{2,3})*(?:\.\d{1,2})?|\d+\.\d{1,2})(?![\d])',
    caseSensitive: false,
  );

  static List<double> _amountsIn(String line) {
    // Strip the date so its digits are never mistaken for an amount.
    final cleaned = line.replaceAllMapped(_dateRe, (m) => ' ');
    final out = <double>[];
    for (final m in _amountRe.allMatches(cleaned)) {
      final v = double.tryParse(m.group(1)!.replaceAll(',', ''));
      if (v != null) out.add(v);
    }
    return out;
  }

  static String _describe(String line, String dateStr) {
    var s = line.replaceFirst(dateStr, ' ');
    // Remove every numeric token (amount + running balance) from the remainder.
    s = s.replaceAll(_amountRe, ' ');
    s = s.replaceAll(RegExp(r'\b(Dr|Cr)\b', caseSensitive: false), '');
    s = s.replaceAll(RegExp(r'[₹|]'), ' ');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static bool _looksLikeIncome(String line) {
    final s = line.toLowerCase();
    const incomeWords = [
      'salary', 'payroll', 'deposit', 'credit', 'refund', 'interest',
      'dividend', 'cashback', 'received', 'payout', 'reimbursement', 'neft cr',
      'imps cr', 'by transfer',
    ];
    const expenseWords = [
      'debit', 'withdraw', 'purchase', 'pos ', 'atm', 'upi', 'paid', 'payment',
      'bill', 'emi', 'nach', 'ach ', 'charge', 'fee',
    ];
    if (s.contains(' cr ') || s.endsWith(' cr') || s.contains('credit')) {
      if (!s.contains('debit')) return true;
    }
    for (final w in incomeWords) {
      if (s.contains(w)) return true;
    }
    for (final w in expenseWords) {
      if (s.contains(w)) return false;
    }
    return false;
  }

  static DateTime? _parseDate(String raw) {
    final t = raw.trim();
    final dmy = RegExp(r'^(\d{1,2})[/\-.](\d{1,2})[/\-.](\d{2,4})$').firstMatch(t);
    if (dmy != null) {
      var d = int.parse(dmy.group(1)!);
      var m = int.parse(dmy.group(2)!);
      var y = int.parse(dmy.group(3)!);
      if (y < 100) y += 2000;
      // Banks in the target market use day-first; swap if clearly month-first.
      if (m > 12 && d <= 12) {
        final tmp = d;
        d = m;
        m = tmp;
      }
      return _safe(y, m, d);
    }
    final iso = RegExp(r'^(\d{4})[/\-.](\d{1,2})[/\-.](\d{1,2})$').firstMatch(t);
    if (iso != null) {
      return _safe(int.parse(iso.group(1)!), int.parse(iso.group(2)!), int.parse(iso.group(3)!));
    }
    final named = RegExp(
      r'^(\d{1,2})\s([A-Za-z]{3,})\s(\d{2,4})$',
    ).firstMatch(t);
    if (named != null) {
      final mon = _monthIndex(named.group(2)!);
      if (mon != null) {
        var y = int.parse(named.group(3)!);
        if (y < 100) y += 2000;
        return _safe(y, mon, int.parse(named.group(1)!));
      }
    }
    return null;
  }

  static DateTime? _safe(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    try {
      return DateTime(y, m, d);
    } catch (_) {
      return null;
    }
  }

  static int? _monthIndex(String m) {
    const months = [
      'jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
    ];
    final idx = months.indexWhere((x) => m.toLowerCase().startsWith(x));
    return idx == -1 ? null : idx + 1;
  }

  /// Keyword categoriser — exported so the review screen can reuse it.
  static String categorize(String description, {bool isIncome = false}) {
    final s = description.toLowerCase();
    if (isIncome ||
        _any(s, ['salary', 'payroll', 'credit', 'deposit', 'refund', 'interest',
          'dividend', 'cashback', 'received', 'payout', 'reimbursement'])) {
      return ExpenseCategory.income;
    }
    if (_any(s, ['netflix', 'spotify', 'prime video', 'hotstar', 'disney', 'youtube premium',
      'icloud', 'google one', 'adobe', 'subscription', 'membership', 'gym', 'audible'])) {
      return ExpenseCategory.subscriptions;
    }
    if (_any(s, ['rent', 'landlord', 'lease', 'mortgage', 'housing', 'maintenance charge'])) {
      return ExpenseCategory.rent;
    }
    if (_any(s, ['grocery', 'groceries', 'supermarket', 'bigbasket', 'big basket', 'zepto',
      'blinkit', 'dmart', 'd-mart', 'instamart', 'more retail', 'kirana', 'mart'])) {
      return ExpenseCategory.groceries;
    }
    if (_any(s, ['uber', 'ola', 'rapido', 'fuel', 'petrol', 'diesel', 'cng', 'metro',
      'cab', 'taxi', 'irctc', 'railway', 'parking', 'toll', 'fastag', 'redbus'])) {
      return ExpenseCategory.transport;
    }
    if (_any(s, ['electricity', 'water bill', 'gas bill', 'broadband', 'internet', 'airtel',
      'jio', 'vodafone', 'vi ', 'dth', 'recharge', 'postpaid', 'bill payment', 'bescom',
      'tneb', 'mahanagar'])) {
      return ExpenseCategory.utilities;
    }
    if (_any(s, ['amazon', 'flipkart', 'myntra', 'ajio', 'nykaa', 'meesho', 'snapdeal',
      'lifestyle', 'shopping', 'store', 'mall', 'decathlon'])) {
      return ExpenseCategory.shopping;
    }
    if (_any(s, ['pharmacy', 'hospital', 'clinic', 'medical', 'doctor', 'apollo',
      'pharmeasy', '1mg', 'medicine', 'lab ', 'diagnostic', 'health'])) {
      return ExpenseCategory.healthcare;
    }
    if (_any(s, ['swiggy', 'zomato', 'restaurant', 'cafe', 'coffee', 'dominos', 'pizza',
      'bakery', 'bar ', 'dining', 'food', 'eat', 'kfc', 'mcdonald', 'starbucks', 'chai'])) {
      return ExpenseCategory.dining;
    }
    if (_any(s, ['transfer', 'neft', 'imps', 'rtgs', 'self', 'upi to', 'p2p'])) {
      return ExpenseCategory.transfer;
    }
    return ExpenseCategory.other;
  }

  static bool _any(String s, List<String> keys) => keys.any(s.contains);
}
