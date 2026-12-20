import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';
import '../services/ai_engine.dart';
import '../services/finance_engine.dart';

/// The single source of truth for the whole app — profile, transactions,
/// statement, chat history and settings — with transparent persistence so the
/// user's workspace survives app restarts (a key "personal workspace" ask).
class AppState extends ChangeNotifier {
  static const _uuid = Uuid();
  static const _kProfile = 'nemo.profile';
  static const _kTxns = 'nemo.txns';
  static const _kStatement = 'nemo.statement';
  static const _kChat = 'nemo.chat'; // legacy single-chat store (migrated)
  static const _kConvos = 'nemo.convos';
  static const _kActiveConvo = 'nemo.activeConvo';
  static const _kSignedIn = 'nemo.signedIn';
  static const _kEmail = 'nemo.email';
  static const _kApiKey = 'nemo.apikey';
  static const _kIntro = 'nemo.intro';

  FinancialProfile profile = FinancialProfile();
  List<Txn> transactions = [];
  StatementResult? statement;
  List<Conversation> conversations = [];
  String? activeConversationId;
  bool signedIn = false;
  bool hasSeenIntro = false;
  String email = '';
  String? apiKey;
  bool loaded = false;
  bool busy = false;
  String? busyLabel;

  SharedPreferences? _prefs;

  FinanceMetrics get metrics => FinanceEngine.compute(profile, transactions);
  List<Insight> get insights => FinanceEngine.insights(profile, metrics, transactions);
  List<Reminder> get reminders => FinanceEngine.reminders(profile, metrics);
  bool get hasWorkspace => profile.onboardingComplete;

  /// The conversation currently shown in the chat screen. Guarantees at least
  /// one thread exists so the UI never has to special-case "no conversation".
  Conversation get activeConversation {
    if (conversations.isEmpty) {
      final c = Conversation(id: _uuid.v4());
      conversations = [c];
      activeConversationId = c.id;
    }
    return conversations.firstWhere(
      (e) => e.id == activeConversationId,
      orElse: () {
        activeConversationId = conversations.first.id;
        return conversations.first;
      },
    );
  }

  /// Back-compat view over the active conversation's messages.
  List<ChatMessage> get chat => activeConversation.messages;

  static String _titleFrom(List<ChatMessage> msgs) {
    for (final m in msgs) {
      if (m.fromUser && m.text.trim().isNotEmpty) {
        final t = m.text.trim();
        return t.length > 34 ? '${t.substring(0, 34)}…' : t;
      }
    }
    return 'New conversation';
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    try {
      final profileJson = p.getString(_kProfile);
      if (profileJson != null) {
        profile = FinancialProfile.fromJson(jsonDecode(profileJson) as Map<String, dynamic>);
      }
      final txnsJson = p.getString(_kTxns);
      if (txnsJson != null) {
        transactions = (jsonDecode(txnsJson) as List)
            .map((e) => Txn.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      final stJson = p.getString(_kStatement);
      if (stJson != null) {
        statement = StatementResult.fromJson(jsonDecode(stJson) as Map<String, dynamic>);
      }
      final convosJson = p.getString(_kConvos);
      if (convosJson != null) {
        conversations = (jsonDecode(convosJson) as List)
            .map((e) => Conversation.fromJson(e as Map<String, dynamic>))
            .toList();
        activeConversationId = p.getString(_kActiveConvo);
      } else {
        // Migrate the legacy single-chat store into a conversation thread.
        final chatJson = p.getString(_kChat);
        if (chatJson != null) {
          final msgs = (jsonDecode(chatJson) as List)
              .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
              .toList();
          if (msgs.isNotEmpty) {
            final c = Conversation(id: _uuid.v4(), title: _titleFrom(msgs), messages: msgs);
            conversations = [c];
            activeConversationId = c.id;
          }
        }
      }
      signedIn = p.getBool(_kSignedIn) ?? false;
      email = p.getString(_kEmail) ?? '';
      apiKey = p.getString(_kApiKey);
      hasSeenIntro = p.getBool(_kIntro) ?? false;
    } catch (_) {
      // Corrupt state shouldn't brick the app — start clean.
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final p = _prefs;
    if (p == null) return;
    await p.setString(_kProfile, jsonEncode(profile.toJson()));
    await p.setString(_kTxns, jsonEncode(transactions.map((t) => t.toJson()).toList()));
    if (statement != null) {
      await p.setString(_kStatement, jsonEncode(statement!.toJson()));
    }
    await p.setString(_kConvos, jsonEncode(conversations.map((c) => c.toJson()).toList()));
    if (activeConversationId != null) await p.setString(_kActiveConvo, activeConversationId!);
    await p.setBool(_kSignedIn, signedIn);
    await p.setString(_kEmail, email);
    if (apiKey != null) await p.setString(_kApiKey, apiKey!);
    await p.setBool(_kIntro, hasSeenIntro);
  }

  // ---- auth --------------------------------------------------------------
  Future<void> signUp(String name, String emailAddr) async {
    email = emailAddr;
    if (name.trim().isNotEmpty) profile.name = name.trim();
    signedIn = true;
    await _persist();
    notifyListeners();
  }

  Future<void> signIn(String emailAddr) async {
    email = emailAddr;
    signedIn = true;
    await _persist();
    notifyListeners();
  }

  Future<void> signOut() async {
    signedIn = false;
    await _persist();
    notifyListeners();
  }

  Future<void> markIntroSeen() async {
    hasSeenIntro = true;
    await _persist();
    notifyListeners();
  }

  // ---- profile -----------------------------------------------------------
  Future<void> updateProfile(void Function(FinancialProfile) edit) async {
    edit(profile);
    await _persist();
    notifyListeners();
  }

  /// In-memory edit used while typing (no disk write on every keystroke).
  void editProfile(void Function(FinancialProfile) edit) {
    edit(profile);
    notifyListeners();
  }

  /// Flush the current profile to disk (called on step changes / finish).
  Future<void> saveProfile() async {
    await _persist();
  }

  Future<void> completeOnboarding() async {
    profile.onboardingComplete = true;
    await _persist();
    notifyListeners();
  }

  // ---- statement ---------------------------------------------------------
  Future<void> applyStatement(StatementResult result) async {
    statement = result;
    profile.statementUploaded = result.ok;
    if (result.ok) {
      // Merge extracted transactions, preferring the statement's own set.
      transactions = [...result.transactions];
    }
    await _persist();
    notifyListeners();
  }

  Future<void> mergeStatementIntoProfile() async {
    final m = FinanceEngine.compute(profile, transactions);
    if (m.usingStatement) {
      profile.monthlyIncome = m.monthlyIncome;
      for (final c in ExpenseCategory.spending) {
        profile.expenses[c] = m.categorySpend[c] ?? 0;
      }
    }
    await _persist();
    notifyListeners();
  }

  // ---- transactions ------------------------------------------------------
  Future<void> addTxn({required double amount, required String description, required String category, DateTime? date, bool isIncome = false}) async {
    transactions = [
      Txn(
        id: _uuid.v4(),
        date: date ?? DateTime.now(),
        description: description,
        amount: isIncome ? amount.abs() : -amount.abs(),
        category: category,
        reviewed: true,
      ),
      ...transactions,
    ];
    await _persist();
    notifyListeners();
  }

  Future<void> updateTxn(Txn t) async {
    final i = transactions.indexWhere((e) => e.id == t.id);
    if (i != -1) {
      transactions[i] = t;
      await _persist();
      notifyListeners();
    }
  }

  Future<void> deleteTxn(String id) async {
    transactions = transactions.where((t) => t.id != id).toList();
    await _persist();
    notifyListeners();
  }

  // ---- chat & conversation history --------------------------------------
  Future<void> addChat(ChatMessage m) async {
    final c = activeConversation;
    c.messages = [...c.messages, m];
    c.updatedAt = DateTime.now();
    if (m.fromUser && (c.title == 'New conversation' || c.title.trim().isEmpty)) {
      c.title = _titleFrom(c.messages);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> clearChat() async {
    final c = activeConversation;
    c.messages = [];
    c.title = 'New conversation';
    c.updatedAt = DateTime.now();
    await _persist();
    notifyListeners();
  }

  Future<void> newConversation({bool select = true}) async {
    final existingEmpty = conversations.where((c) => c.isEmpty).toList();
    if (existingEmpty.isNotEmpty) {
      if (select) activeConversationId = existingEmpty.first.id;
      await _persist();
      notifyListeners();
      return;
    }
    final c = Conversation(id: _uuid.v4());
    conversations = [c, ...conversations];
    if (select) activeConversationId = c.id;
    await _persist();
    notifyListeners();
  }

  Future<void> openConversation(String id) async {
    activeConversationId = id;
    await _persist();
    notifyListeners();
  }

  Future<void> deleteConversation(String id) async {
    conversations = conversations.where((c) => c.id != id).toList();
    if (activeConversationId == id) {
      activeConversationId = conversations.isEmpty ? null : conversations.first.id;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> clearAllConversations() async {
    conversations = [];
    activeConversationId = null;
    await _persist();
    notifyListeners();
  }

  Future<void> renameConversation(String id, String title) async {
    final i = conversations.indexWhere((c) => c.id == id);
    if (i == -1) return;
    conversations[i].title = title.trim().isEmpty ? conversations[i].title : title.trim();
    await _persist();
    notifyListeners();
  }

  // ---- budgets -----------------------------------------------------------
  Future<void> setMonthlyBudget(double v) async {
    profile.monthlyBudget = v < 0 ? 0 : v;
    await _persist();
    notifyListeners();
  }

  Future<void> setCategoryBudget(String category, double v) async {
    if (v <= 0) {
      profile.categoryBudgets.remove(category);
    } else {
      profile.categoryBudgets[category] = v;
    }
    await _persist();
    notifyListeners();
  }

  // ---- savings goals -----------------------------------------------------
  Future<void> addGoal(String title, double target, {double saved = 0}) async {
    if (title.trim().isEmpty) return;
    profile.savingsGoals = [
      ...profile.savingsGoals,
      Goal(id: _uuid.v4(), title: title.trim(), target: target < 0 ? 0 : target, saved: saved < 0 ? 0 : saved),
    ];
    await _persist();
    notifyListeners();
  }

  Future<void> updateGoal(Goal g) async {
    final i = profile.savingsGoals.indexWhere((e) => e.id == g.id);
    if (i != -1) {
      profile.savingsGoals[i] = g;
      await _persist();
      notifyListeners();
    }
  }

  Future<void> deleteGoal(String id) async {
    profile.savingsGoals = profile.savingsGoals.where((g) => g.id != id).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> contributeToGoal(String id, double amount) async {
    final i = profile.savingsGoals.indexWhere((e) => e.id == id);
    if (i == -1) return;
    final g = profile.savingsGoals[i];
    final cap = g.target > 0 ? g.target : double.infinity;
    g.saved = (g.saved + amount).clamp(0, cap);
    await _persist();
    notifyListeners();
  }

  // ---- notification preferences -----------------------------------------
  Future<void> setNotifyPref({bool? budget, bool? goals, bool? spending, bool? monthly}) async {
    if (budget != null) profile.notifyBudget = budget;
    if (goals != null) profile.notifyGoals = goals;
    if (spending != null) profile.notifySpending = spending;
    if (monthly != null) profile.notifyMonthly = monthly;
    await _persist();
    notifyListeners();
  }

  Future<void> setApiKey(String? key) async {
    apiKey = (key == null || key.trim().isEmpty) ? null : key.trim();
    await _persist();
    notifyListeners();
  }

  // ---- Nemo actions ------------------------------------------------------
  Future<void> applyNemoAction(NemoAction action) async {
    switch (action.type) {
      case 'log_expense':
        await addTxn(
          amount: (action.payload['amount'] as num).toDouble(),
          description: action.payload['description'] as String,
          category: action.payload['category'] as String,
        );
        break;
      case 'set_income':
        profile.monthlyIncome = (action.payload['amount'] as num).toDouble();
        await _persist();
        notifyListeners();
        break;
      case 'add_income':
        await addTxn(
          amount: (action.payload['amount'] as num).toDouble(),
          description: (action.payload['description'] as String?) ?? 'Income',
          category: ExpenseCategory.income,
          isIncome: true,
        );
        break;
      case 'set_budget':
        await setMonthlyBudget((action.payload['amount'] as num).toDouble());
        break;
      case 'set_goal':
        final g = action.payload['goal'] as String;
        final target = (action.payload['target'] as num?)?.toDouble() ?? 0;
        if (target > 0) {
          await addGoal(g, target);
        } else if (!profile.goals.contains(g)) {
          profile.goals = [...profile.goals, g];
          await _persist();
          notifyListeners();
        }
        break;
    }
  }

  // ---- demo --------------------------------------------------------------
  Future<void> loadDemoData() async {
    profile
      ..name = profile.name.isEmpty ? 'Nikunj' : profile.name
      ..ageRange = '25-34'
      ..employmentStatus = 'Employed'
      ..occupation = 'Product Designer'
      ..monthlyIncome = 85000
      ..incomeSource = 'Salary'
      ..additionalIncome = ''
      ..payFrequency = 'Monthly'
      ..expenses = {
        ExpenseCategory.rent: 22000,
        ExpenseCategory.groceries: 7000,
        ExpenseCategory.transport: 3500,
        ExpenseCategory.utilities: 2600,
        ExpenseCategory.shopping: 4200,
        ExpenseCategory.entertainment: 1800,
        ExpenseCategory.subscriptions: 1200,
        ExpenseCategory.healthcare: 900,
        ExpenseCategory.dining: 5200,
        ExpenseCategory.other: 1500,
      }
      ..savings = 145000
      ..debt = 60000
      ..monthlyDebtRepayment = 5000
      ..otherCommitments = 2000
      ..goals = ['Build a 6-month emergency fund', 'Save for a MacBook Pro', 'Clear credit card debt']
      ..challenges = ['Spending more than planned', 'Not knowing how to allocate my paycheck']
      ..monthlyBudget = 70000
      ..categoryBudgets = {
        ExpenseCategory.rent: 22000,
        ExpenseCategory.groceries: 8000,
        ExpenseCategory.transport: 4000,
        ExpenseCategory.dining: 4000,
        ExpenseCategory.shopping: 3000,
        ExpenseCategory.entertainment: 2000,
        ExpenseCategory.subscriptions: 1000,
      }
      ..savingsGoals = [
        Goal(id: _uuid.v4(), title: 'Emergency fund', target: 300000, saved: 145000),
        Goal(id: _uuid.v4(), title: 'New MacBook Pro', target: 180000, saved: 42000),
      ]
      ..onboardingComplete = true
      ..statementUploaded = true;
    transactions = _demoTxns();
    statement = StatementResult(
      fileName: 'HDFC_statement_Nov_2026.pdf',
      pageCount: 4,
      rawLineCount: 210,
      transactions: transactions,
    );
    if (conversations.isEmpty) {
      final c = Conversation(
        id: _uuid.v4(),
        title: 'Welcome',
        messages: [ChatMessage(fromUser: false, text: AiEngine.greeting(profile, metrics))],
      );
      conversations = [c];
      activeConversationId = c.id;
    }
    await _persist();
    notifyListeners();
  }

  List<Txn> _demoTxns() {
    final now = DateTime.now();
    Txn t(int dayAgo, String desc, double amt, String cat) => Txn(
          id: _uuid.v4(),
          date: now.subtract(Duration(days: dayAgo)),
          description: desc,
          amount: amt,
          category: cat,
          reviewed: true,
        );
    return [
      t(2, 'Salary — Acme Pvt Ltd', 85000, ExpenseCategory.income),
      t(3, 'UPI-Swiggy', -640, ExpenseCategory.dining),
      t(4, 'Amazon Pay', -2350, ExpenseCategory.shopping),
      t(5, 'BESCOM Electricity', -1580, ExpenseCategory.utilities),
      t(6, 'Uber ride', -310, ExpenseCategory.transport),
      t(7, 'Netflix subscription', -649, ExpenseCategory.subscriptions),
      t(8, 'BigBasket', -3120, ExpenseCategory.groceries),
      t(9, 'Zomato', -890, ExpenseCategory.dining),
      t(10, 'Landlord — rent', -22000, ExpenseCategory.rent),
      t(12, 'Apollo Pharmacy', -540, ExpenseCategory.healthcare),
      t(14, 'Spotify', -119, ExpenseCategory.subscriptions),
      t(16, 'PVR Cinemas', -700, ExpenseCategory.entertainment),
      t(18, 'Jio Postpaid', -399, ExpenseCategory.utilities),
      t(20, 'Flipkart', -1899, ExpenseCategory.shopping),
      t(22, 'Ola', -260, ExpenseCategory.transport),
      t(25, 'Credit card EMI', -5000, ExpenseCategory.other),
    ];
  }

  Future<void> resetAll() async {
    profile = FinancialProfile();
    transactions = [];
    statement = null;
    conversations = [];
    activeConversationId = null;
    email = '';
    apiKey = null;
    signedIn = false;
    hasSeenIntro = false;
    final p = _prefs;
    if (p != null) {
      await p.clear();
    }
    notifyListeners();
  }
}
