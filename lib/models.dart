import 'dart:convert';

/// The categories Nemo understands for spending. Order defines dashboard order.
class ExpenseCategory {
  static const rent = 'Rent & Housing';
  static const groceries = 'Groceries';
  static const transport = 'Transport';
  static const utilities = 'Utilities & Bills';
  static const shopping = 'Shopping';
  static const entertainment = 'Entertainment';
  static const subscriptions = 'Subscriptions';
  static const healthcare = 'Healthcare';
  static const dining = 'Food & Dining';
  static const income = 'Income';
  static const transfer = 'Transfers';
  static const other = 'Other';

  static const spending = [
    rent,
    groceries,
    transport,
    utilities,
    shopping,
    entertainment,
    subscriptions,
    healthcare,
    dining,
    other,
  ];

  static const icons = {
    rent: 'home',
    groceries: 'cart',
    transport: 'car',
    utilities: 'bolt',
    shopping: 'bag',
    entertainment: 'play',
    subscriptions: 'repeat',
    healthcare: 'heart',
    dining: 'cup',
    other: 'dots',
  };
}

/// Everything collected during onboarding. All money values are monthly and in
/// the user's local currency unless stated otherwise.
class FinancialProfile {
  String name = '';
  String ageRange = '25-34';
  String employmentStatus = 'Employed';
  String occupation = '';
  double monthlyIncome = 0;
  String incomeSource = 'Salary';
  String additionalIncome = '';
  String payFrequency = 'Monthly';
  Map<String, double> expenses = {for (final c in ExpenseCategory.spending) c: 0};
  double savings = 0;
  double debt = 0;
  double monthlyDebtRepayment = 0;
  double otherCommitments = 0;
  List<String> goals = [];
  List<String> challenges = [];
  String preferredMode = 'manual';
  bool onboardingComplete = false;
  bool statementUploaded = false;

  // ---- budgets & goals (managed from the Money screen) -------------------
  /// User-set monthly budget. 0 means "use my income" as the budget.
  double monthlyBudget = 0;
  /// Optional per-category monthly budgets. Missing category = no budget set.
  Map<String, double> categoryBudgets = {};
  /// Concrete savings goals with a target and saved amount.
  List<Goal> savingsGoals = [];

  // ---- notification preferences -----------------------------------------
  bool notifyBudget = true;
  bool notifyGoals = true;
  bool notifySpending = true;
  bool notifyMonthly = true;

  FinancialProfile();

  /// The budget Nemo actually uses — the user's own if set, else income.
  double get effectiveBudget => monthlyBudget > 0 ? monthlyBudget : monthlyIncome;

  double get totalExpenses =>
      expenses.values.fold(0.0, (a, b) => a + b) + monthlyDebtRepayment + otherCommitments;

  Map<String, dynamic> toJson() => {
        'name': name,
        'ageRange': ageRange,
        'employmentStatus': employmentStatus,
        'occupation': occupation,
        'monthlyIncome': monthlyIncome,
        'incomeSource': incomeSource,
        'additionalIncome': additionalIncome,
        'payFrequency': payFrequency,
        'expenses': expenses,
        'savings': savings,
        'debt': debt,
        'monthlyDebtRepayment': monthlyDebtRepayment,
        'otherCommitments': otherCommitments,
        'goals': goals,
        'challenges': challenges,
        'preferredMode': preferredMode,
        'onboardingComplete': onboardingComplete,
        'statementUploaded': statementUploaded,
        'monthlyBudget': monthlyBudget,
        'categoryBudgets': categoryBudgets,
        'savingsGoals': savingsGoals.map((g) => g.toJson()).toList(),
        'notifyBudget': notifyBudget,
        'notifyGoals': notifyGoals,
        'notifySpending': notifySpending,
        'notifyMonthly': notifyMonthly,
      };

  factory FinancialProfile.fromJson(Map<String, dynamic> j) {
    final p = FinancialProfile();
    p.name = (j['name'] ?? '') as String;
    p.ageRange = (j['ageRange'] ?? p.ageRange) as String;
    p.employmentStatus = (j['employmentStatus'] ?? p.employmentStatus) as String;
    p.occupation = (j['occupation'] ?? '') as String;
    p.monthlyIncome = _d(j['monthlyIncome']);
    p.incomeSource = (j['incomeSource'] ?? p.incomeSource) as String;
    p.additionalIncome = (j['additionalIncome'] ?? '') as String;
    p.payFrequency = (j['payFrequency'] ?? p.payFrequency) as String;
    if (j['expenses'] is Map) {
      (j['expenses'] as Map).forEach((k, v) => p.expenses[k.toString()] = _d(v));
      for (final c in ExpenseCategory.spending) {
        p.expenses.putIfAbsent(c, () => 0);
      }
    }
    p.savings = _d(j['savings']);
    p.debt = _d(j['debt']);
    p.monthlyDebtRepayment = _d(j['monthlyDebtRepayment']);
    p.otherCommitments = _d(j['otherCommitments']);
    p.goals = _stringList(j['goals']);
    p.challenges = _stringList(j['challenges']);
    p.preferredMode = (j['preferredMode'] ?? 'manual') as String;
    p.onboardingComplete = (j['onboardingComplete'] ?? false) as bool;
    p.statementUploaded = (j['statementUploaded'] ?? false) as bool;
    p.monthlyBudget = _d(j['monthlyBudget']);
    if (j['categoryBudgets'] is Map) {
      (j['categoryBudgets'] as Map).forEach((k, v) => p.categoryBudgets[k.toString()] = _d(v));
    }
    if (j['savingsGoals'] is List) {
      p.savingsGoals = (j['savingsGoals'] as List)
          .map((e) => Goal.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    p.notifyBudget = (j['notifyBudget'] ?? true) as bool;
    p.notifyGoals = (j['notifyGoals'] ?? true) as bool;
    p.notifySpending = (j['notifySpending'] ?? true) as bool;
    p.notifyMonthly = (j['notifyMonthly'] ?? true) as bool;
    return p;
  }

  static double _d(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v) ?? 0;
    return 0;
  }

  static List<String> _stringList(dynamic v) =>
      v is List ? v.map((e) => e.toString()).toList() : <String>[];
}

/// A single transaction extracted from a bank statement or logged by the user.
class Txn {
  String id;
  DateTime date;
  String description;
  double amount; // signed: negative = money out, positive = money in
  String category;
  bool reviewed;

  Txn({
    required this.id,
    required this.date,
    required this.description,
    required this.amount,
    required this.category,
    this.reviewed = false,
  });

  bool get isIncome => amount > 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'description': description,
        'amount': amount,
        'category': category,
        'reviewed': reviewed,
      };

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: (j['id'] ?? '') as String,
        date: DateTime.tryParse((j['date'] ?? '') as String) ?? DateTime.now(),
        description: (j['description'] ?? '') as String,
        amount: FinancialProfile._d(j['amount']),
        category: (j['category'] ?? ExpenseCategory.other) as String,
        reviewed: (j['reviewed'] ?? false) as bool,
      );
}

/// Result of parsing a bank statement PDF.
class StatementResult {
  String fileName;
  int pageCount;
  int rawLineCount;
  List<Txn> transactions;
  String? error;
  List<String> snippet;

  StatementResult({
    required this.fileName,
    this.pageCount = 0,
    this.rawLineCount = 0,
    this.transactions = const [],
    this.error,
    this.snippet = const [],
  });

  bool get ok => error == null && transactions.isNotEmpty;

  double get incomeTotal =>
      transactions.where((t) => t.isIncome).fold(0.0, (a, t) => a + t.amount);
  double get expenseTotal =>
      transactions.where((t) => !t.isIncome).fold(0.0, (a, t) => a + t.amount.abs());

  Map<String, dynamic> toJson() => {
        'fileName': fileName,
        'pageCount': pageCount,
        'rawLineCount': rawLineCount,
        'transactions': transactions.map((t) => t.toJson()).toList(),
        'error': error,
        'snippet': snippet,
      };

  factory StatementResult.fromJson(Map<String, dynamic> j) => StatementResult(
        fileName: (j['fileName'] ?? '') as String,
        pageCount: (j['pageCount'] ?? 0) as int,
        rawLineCount: (j['rawLineCount'] ?? 0) as int,
        transactions: (j['transactions'] as List? ?? [])
            .map((e) => Txn.fromJson(e as Map<String, dynamic>))
            .toList(),
        error: j['error'] as String?,
        snippet: FinancialProfile._stringList(j['snippet']),
      );
}

/// A chat bubble between the user and Nemo.
class ChatMessage {
  final bool fromUser;
  final String text;
  final DateTime at;
  final List<String> actions;

  ChatMessage({
    required this.fromUser,
    required this.text,
    List<String>? actions,
    DateTime? at,
  })  : actions = actions ?? const [],
        at = at ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'fromUser': fromUser,
        'text': text,
        'at': at.toIso8601String(),
        'actions': actions,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        fromUser: (j['fromUser'] ?? false) as bool,
        text: (j['text'] ?? '') as String,
        at: DateTime.tryParse((j['at'] ?? '') as String) ?? DateTime.now(),
        actions: FinancialProfile._stringList(j['actions']),
      );
}

/// A savings goal with a target amount and tracked progress.
class Goal {
  String id;
  String title;
  double target;
  double saved;
  DateTime createdAt;

  Goal({
    required this.id,
    required this.title,
    required this.target,
    this.saved = 0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  double get progress => target > 0 ? (saved / target).clamp(0.0, 1.0) : 0.0;
  double get remaining => (target - saved).clamp(0, double.infinity);
  bool get done => target > 0 && saved >= target;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'target': target,
        'saved': saved,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Goal.fromJson(Map<String, dynamic> j) => Goal(
        id: (j['id'] ?? '') as String,
        title: (j['title'] ?? '') as String,
        target: FinancialProfile._d(j['target']),
        saved: FinancialProfile._d(j['saved']),
        createdAt: DateTime.tryParse((j['createdAt'] ?? '') as String) ?? DateTime.now(),
      );
}

/// A single conversation thread with Nemo, so history is preserved and users
/// can start, continue and delete separate chats.
class Conversation {
  String id;
  String title;
  List<ChatMessage> messages;
  DateTime createdAt;
  DateTime updatedAt;

  Conversation({
    required this.id,
    this.title = 'New conversation',
    List<ChatMessage>? messages,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : messages = messages ?? [],
        createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  bool get isEmpty => messages.isEmpty;

  String get preview {
    for (final m in messages) {
      if (!m.fromUser && m.text.trim().isNotEmpty) return m.text.trim();
    }
    if (messages.isNotEmpty) return messages.first.text.trim();
    return 'No messages yet';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'messages': messages.map((m) => m.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: (j['id'] ?? '') as String,
        title: (j['title'] ?? 'New conversation') as String,
        messages: (j['messages'] as List? ?? [])
            .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.tryParse((j['createdAt'] ?? '') as String) ?? DateTime.now(),
        updatedAt: DateTime.tryParse((j['updatedAt'] ?? '') as String) ?? DateTime.now(),
      );
}

String encodeList(List<Map<String, dynamic>> items) => jsonEncode(items);
