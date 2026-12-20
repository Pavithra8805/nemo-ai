import 'dart:convert';

import 'package:http/http.dart' as http;

import '../format.dart';
import '../models.dart';
import 'finance_engine.dart';
import 'statement_parser.dart';

/// A structured change the chat can apply to the user's data.
class NemoAction {
  final String type; // log_expense | set_goal | set_income | check_affordability | none
  final Map<String, dynamic> payload;
  NemoAction(this.type, [this.payload = const {}]);
}

class NemoResponse {
  final String text;
  final List<NemoAction> actions;
  NemoResponse(this.text, [this.actions = const []]);
}

/// Nemo's brain.
///
/// By default everything runs on-device: a deterministic reasoner grounded in
/// the user's real numbers, with a set of small "tools" (log an expense, set a
/// goal, change income, check affordability). If the user supplies an API key
/// in Settings, Nemo upgrades to a real LLM but still falls back to the local
/// reasoner whenever the network or key is unavailable — so the demo never
/// breaks.
class AiEngine {
  static const _systemPrompt = '''
You are Nemo, a warm, encouraging personal-finance companion inside a mobile app.
Rules:
- Speak in a friendly, human, concise tone (2-4 sentences max).
- ONLY use the numbers given in the snapshot. Never invent figures.
- Prefer concrete, specific advice over generic tips.
- Use the rupee symbol ₹ and the user's numbers.
- If the user asks to log an expense, set a goal or change income, acknowledge it clearly.
''';

  /// Main entry point used by the chat screen.
  static Future<NemoResponse> respond({
    required String message,
    required FinancialProfile profile,
    required List<Txn> txns,
    required FinanceMetrics metrics,
    String? apiKey,
    String provider = 'gemini',
  }) async {
    final local = _respondLocal(message, profile, metrics, txns);

    if (apiKey != null && apiKey.trim().isNotEmpty && provider == 'gemini') {
      try {
        final llm = await _respondGemini(
          message: message,
          profile: profile,
          metrics: metrics,
          txns: txns,
          apiKey: apiKey.trim(),
        );
        if (llm != null && llm.trim().isNotEmpty) {
          return NemoResponse(llm.trim(), local.actions);
        }
      } catch (_) {
        // Fall through to the local answer.
      }
    }
    return local;
  }

  /// A friendly proactive greeting shown when the chat opens.
  static String greeting(FinancialProfile p, FinanceMetrics m) {
    final name = p.name.trim().isEmpty ? 'there' : p.name.split(' ').first;
    if (!m.hasData) {
      return 'Hi $name, I\'m Nemo 👋 Tell me about your income and spending — '
          'or upload a bank statement — and I\'ll help you make sense of it.';
    }
    if (m.remaining < 0) {
      return 'Hey $name, I checked your money this morning. You\'re spending a bit '
          'over your income right now — want me to find where we can trim?';
    }
    return 'Hey $name! I looked at your money today. You have ${money(m.safeToSpend)} '
        'safe to spend over the next ${m.daysLeft} days. Want to know where you can save most?';
  }

  // ---- local reasoner ----------------------------------------------------

  static NemoResponse _respondLocal(
    String message,
    FinancialProfile p,
    FinanceMetrics m,
    List<Txn> txns,
  ) {
    final s = message.toLowerCase().trim();

    // 1) Log an expense: "spent 450 on coffee", "paid 1200 for groceries"
    final logMatch = RegExp(
      r'(?:spent|spend|paid|pay|bought|buy|add (?:an? )?expense|logged?)\s*'
      r'₹?\s*([\d,]+(?:\.\d+)?)\s*k?\s*(?:on|for|at|to)?\s*(.*)',
    ).firstMatch(s);
    if (logMatch != null) {
      double amount = _num(logMatch.group(1)!);
      if (RegExp(r'\bk\b').hasMatch(s) && amount < 1000) amount *= 1000;
      if (amount > 0) {
        final what = (logMatch.group(2) ?? '').trim();
        final category = what.isEmpty
            ? ExpenseCategory.other
            : StatementParser.categorize(what);
        final desc = what.isEmpty ? 'Logged expense' : _titleCase(what);
        return NemoResponse(
          'Got it — I\'ve logged ${money(amount)} for $desc. That brings your spending '
          'this month to about ${money(m.monthlyExpenses + amount)}.',
          [NemoAction('log_expense', {'amount': amount, 'description': desc, 'category': category})],
        );
      }
    }

    // 2) Set income: "my income is 60000", "change income to 75,000"
    final incMatch = RegExp(r'(?:income|salary|i earn|i make|earn)\D*?([\d,]+(?:\.\d+)?)\s*k?')
        .firstMatch(s);
    if (incMatch != null && (s.contains('income') || s.contains('salary') || s.contains('earn') || s.contains('make'))) {
      double amount = _num(incMatch.group(1)!);
      if (amount > 0 && amount < 1000 && s.contains('k')) amount *= 1000;
      if (amount >= 1000) {
        return NemoResponse(
          'Updated — I\'ve set your monthly income to ${money(amount)}. Your safe-to-spend '
          'is now about ${money((amount - m.monthlyExpenses).clamp(0, double.infinity))}.',
          [NemoAction('set_income', {'amount': amount})],
        );
      }
    }

    // 3) Set a goal: "set a goal to save for a bike"
    final goalMatch = RegExp(
      r'(?:goal|save (?:up )?for|saving for|saving towards|planning to buy)\s*[:\-]?\s*(.+)',
    ).firstMatch(s);
    if (goalMatch != null && (s.contains('goal') || s.contains('save') || s.contains('saving'))) {
      var g = goalMatch.group(1)!.trim();
      g = g.replaceAll(RegExp(r'[.!?]$'), '');
      if (g.isNotEmpty && g.length < 60) {
        return NemoResponse(
          'Love it — I\'ve added "$g" as a goal. I\'ll keep it in mind when I look at '
          'your spending and suggest where to redirect money.',
          [NemoAction('set_goal', {'goal': _titleCase(g)})],
        );
      }
    }

    // 4) Affordability: "can i afford 20000", "is a 50000 phone affordable"
    final afford = RegExp(r'(?:afford|buy|purchase)\D*₹?\s*([\d,]+(?:\.\d+)?)\s*k?').firstMatch(s);
    if (afford != null && (s.contains('afford') || s.contains('can i') || s.contains('should i buy'))) {
      double cost = _num(afford.group(1)!);
      if (cost > 0 && cost < 1000 && s.contains('k')) cost *= 1000;
      if (cost > 0) {
        final safe = m.safeToSpend;
        final verdict = cost <= safe
            ? 'Yes — ${money(cost)} fits within your ${money(safe)} safe-to-spend, and you\'d have ${money(safe - cost)} left.'
            : 'It\'s tight. ${money(cost)} is more than your ${money(safe)} safe-to-spend this cycle. '
              'You could spread it over two months or put it against your goal instead.';
        return NemoResponse(verdict, [NemoAction('check_affordability', {'cost': cost})]);
      }
    }

    // 5) Spending breakdown
    if (_has(s, ['where does my money go', 'breakdown', 'by category', 'categories', 'what am i spending'])) {
      if (m.categorySpend.isEmpty) {
        return NemoResponse('I don\'t have your spending yet. Add a few expenses or upload '
            'a bank statement and I\'ll break it all down for you.');
      }
      final buf = StringBuffer('Here\'s where your money went this month:\n');
      final entries = m.categorySpend.entries.take(4).toList();
      for (final e in entries) {
        final share = m.monthlyExpenses > 0 ? e.value / m.monthlyExpenses * 100 : 0;
        buf.writeln('• ${e.key}: ${money(e.value)} (${pct(share)})');
      }
      buf.write('${m.topCategory} is your biggest category. Cutting it by 10% saves '
          '${money(m.topCategoryAmount * 0.1)} a month.');
      return NemoResponse(buf.toString());
    }

    // 6) Monthly summary
    if (_has(s, ['summary', 'summarise', 'summarize', 'how am i doing', 'this month', 'overview', 'how much did i save'])) {
      if (!m.hasData) {
        return NemoResponse('Add your income and a few expenses and I\'ll give you a full '
            'picture of your month straight away.');
      }
      return NemoResponse(
        'Here\'s your month: ${money(m.monthlyIncome)} in, ${money(m.monthlyExpenses)} out. '
        'That leaves ${money(m.remaining)} ${m.remaining >= 0 ? "in your pocket" : "short"}, '
        'a savings rate of ${pct(m.savingsRate)}. Biggest category is ${m.topCategory} at '
        '${money(m.topCategoryAmount)}.',
      );
    }

    // 7) Goals list
    if (_has(s, ['my goals', 'goals', 'what am i saving for'])) {
      if (p.goals.isEmpty) {
        return NemoResponse('You haven\'t set any goals yet. Tell me something like '
            '"save for a laptop" and I\'ll add it.');
      }
      return NemoResponse('Your goals: ${p.goals.join(', ')}. I\'ll factor these into my '
          'suggestions — nice to see you being intentional about your money.');
    }

    // 8) Safe to spend
    if (_has(s, ['safe to spend', 'can i spend', 'how much can i spend', 'left to spend'])) {
      return NemoResponse(
        'You have ${money(m.safeToSpend)} safe to spend over the next ${m.daysLeft} days — '
        'about ${money(m.dailySafe)} a day. ${m.safeToSpend > 0 ? "Stay under that and you'll finish the month comfortably." : "Let's slow down the spending a touch."}',
      );
    }

    // 9) Saving tips
    if (_has(s, ['save', 'saving', 'cut', 'reduce'])) {
      if (m.topCategoryAmount <= 0) {
        return NemoResponse('Once I can see your spending I\'ll point at the exact places to save. '
            'For now, a good habit is moving 20% of your income to savings the day you get paid.');
      }
      return NemoResponse(
        'The quickest win is ${m.topCategory}: ${money(m.topCategoryAmount)} this month. '
        'A 10% cut frees ${money(m.topCategoryAmount * 0.1)} — put it straight into your goal '
        'and you won\'t even feel it.',
      );
    }

    // 10) Budget check: "what's my budget", "how much is left in my budget"
    if (_has(s, ['budget', 'over budget', 'within budget', 'spending limit'])) {
      if (m.budget <= 0) {
        return NemoResponse('You haven\'t set a monthly budget yet. Tell me a number — or tap '
            '"Set budget" on your dashboard — and I\'ll track it for you.');
      }
      if (m.remaining < 0) {
        return NemoResponse(
          'You\'re ${money(m.remaining.abs())} over your ${money(m.budget)} budget this month '
          '(spent ${money(m.spentSoFar)}). ${m.overBudgetCategories.isEmpty ? "Let's ease off the discretionary spend for the last ${m.daysLeft} days." : "The quickest fix is your ${_topOver(m).key} budget — ${money(_topOver(m).value)} over."}',
        );
      }
      return NemoResponse(
        'Your budget is ${money(m.budget)}. You\'ve spent ${money(m.spentSoFar)}, so '
        '${money(m.remaining)} is left for the next ${m.daysLeft} days — about ${money(m.dailySafe)} a day.',
      );
    }

    // 11) Subscriptions: "how much am i spending on subscriptions"
    if (_has(s, ['subscription', 'subscriptions', 'recurring', 'memberships'])) {
      final subs = txns
          .where((t) => t.category == ExpenseCategory.subscriptions && !t.isIncome)
          .fold(0.0, (a, t) => a + t.amount.abs());
      final est = m.categorySpend[ExpenseCategory.subscriptions] ?? 0;
      final total = subs > 0 ? subs : est;
      if (total <= 0) {
        return NemoResponse('I can\'t see any subscriptions in your data yet. Upload a bank '
            'statement and I\'ll flag every recurring charge I spot.');
      }
      return NemoResponse('Subscriptions total ${money(total)} this month. These are the quietest '
          'drain on a budget — cancel one you\'ve stopped using and you\'d save about '
          '${money(total * 12)} over a year.');
    }

    // 12) Biggest commitments: "what are my biggest financial commitments"
    if (_has(s, ['commitment', 'commitments', 'biggest expense', 'largest expense', 'fixed cost', 'fixed costs'])) {
      if (m.categorySpend.isEmpty) {
        return NemoResponse('Add your regular expenses — rent, bills, loans — and I\'ll tell you '
            'exactly what your biggest commitments are.');
      }
      final top = m.categorySpend.entries.take(3).toList();
      final buf = StringBuffer('Your biggest commitments this month:\n');
      for (final e in top) {
        final share = m.monthlyExpenses > 0 ? e.value / m.monthlyExpenses * 100 : 0;
        buf.writeln('• ${e.key}: ${money(e.value)} (${pct(share)})');
      }
      if (p.monthlyDebtRepayment > 0) {
        buf.write('Plus ${money(p.monthlyDebtRepayment)} a month on debt repayment.');
      } else {
        buf.write('These are the ones worth keeping a close eye on.');
      }
      return NemoResponse(buf.toString());
    }

    // 13) Overspending: "am i spending more than i earn"
    if (_has(s, ['spending more than', 'spend more than', 'more than i earn', 'more than i make', 'over my income', 'overspend'])) {
      if (!m.hasData) {
        return NemoResponse('Tell me your income and expenses first and I\'ll check whether you\'re '
            'living within your means.');
      }
      if (m.net < 0) {
        return NemoResponse('Yes — you\'re spending ${money(m.net.abs())} more than you earn this month. '
            'Nemo\'s suggestion: trim ${m.topCategory} (${money(m.topCategoryAmount)}) first, since it\'s '
            'your biggest lever.');
      }
      return NemoResponse('Good news — no. You earn ${money(m.monthlyIncome)} and spend ${money(m.monthlyExpenses)}, '
          'so you\'re ${money(m.net)} ahead this month.');
    }

    // 14) How much should I save: "how much should i save from my paycheck"
    if (_has(s, ['how much should i save', 'how much to save', 'save from my', 'saving target', 'should i save'])) {
      if (m.monthlyIncome <= 0) {
        return NemoResponse('Tell me your monthly income and I\'ll suggest a realistic amount to '
            'put aside each month.');
      }
      final suggested = m.monthlyIncome * 0.2;
      final room = m.net;
      if (room <= 0) {
        return NemoResponse('Right now your expenses match your income, so there\'s little room to save. '
            'Aiming for ${money(suggested)} (20%) is the classic target — let\'s find ${money(suggested)} of '
            'spending to cut first.');
      }
      final realistic = room < suggested ? room : suggested;
      return NemoResponse('A healthy target is 20% of your income — ${money(suggested)}. Based on your '
          'actual numbers you could comfortably put aside ${money(realistic)} this month. Move it on payday '
          'and you won\'t feel it.');
    }

    // Default
    if (!m.hasData) {
      return NemoResponse('Tell me your monthly income and a few expenses — or upload a bank '
          'statement — and I\'ll start giving you personalised guidance.');
    }
    return NemoResponse(
      'Right now you have ${money(m.safeToSpend)} safe to spend over ${m.daysLeft} days. '
      'Your top category is ${m.topCategory} at ${money(m.topCategoryAmount)}. '
      'Ask me to "show my breakdown", "can I afford 20000", or "log 300 for coffee".',
    );
  }

  static MapEntry<String, double> _topOver(FinanceMetrics m) {
    final over = m.overBudgetCategories;
    return over.entries.reduce((a, b) => a.value >= b.value ? a : b);
  }

  // ---- optional LLM (Gemini) --------------------------------------------

  static Future<String?> _respondGemini({
    required String message,
    required FinancialProfile profile,
    required FinanceMetrics metrics,
    required List<Txn> txns,
    required String apiKey,
  }) async {
    final snapshot = _snapshot(profile, metrics, txns);
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/'
      'gemini-1.5-flash:generateContent?key=$apiKey',
    );
    final res = await http
        .post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'system_instruction': {
              'parts': [
                {'text': _systemPrompt}
              ]
            },
            'contents': [
              {
                'parts': [
                  {'text': 'Financial snapshot:\n$snapshot\n\nUser: $message'}
                ]
              }
            ],
            'generationConfig': {'temperature': 0.6, 'maxOutputTokens': 300},
          }),
        )
        .timeout(const Duration(seconds: 12));

    if (res.statusCode != 200) return null;
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;
    final parts = (candidates.first['content']?['parts'] as List?);
    if (parts == null || parts.isEmpty) return null;
    return parts.first['text'] as String?;
  }

  static String _snapshot(FinancialProfile p, FinanceMetrics m, List<Txn> txns) {
    final buf = StringBuffer()
      ..writeln('Name: ${p.name}')
      ..writeln('Monthly income: ₹${m.monthlyIncome.toStringAsFixed(0)}')
      ..writeln('Monthly expenses: ₹${m.monthlyExpenses.toStringAsFixed(0)}')
      ..writeln('Net: ₹${m.net.toStringAsFixed(0)}')
      ..writeln('Savings rate: ${m.savingsRate.toStringAsFixed(0)}%')
      ..writeln('Savings held: ₹${p.savings.toStringAsFixed(0)}')
      ..writeln('Debt: ₹${p.debt.toStringAsFixed(0)}')
      ..writeln('Safe to spend this cycle: ₹${m.safeToSpend.toStringAsFixed(0)} over ${m.daysLeft} days')
      ..writeln('Top category: ${m.topCategory} (₹${m.topCategoryAmount.toStringAsFixed(0)})')
      ..writeln('Goals: ${p.goals.join(", ")}')
      ..writeln('Challenges: ${p.challenges.join(", ")}');
    if (m.categorySpend.isNotEmpty) {
      buf.writeln('Category breakdown:');
      m.categorySpend.forEach((k, v) => buf.writeln('  - $k: ₹${v.toStringAsFixed(0)}'));
    }
    if (txns.isNotEmpty) {
      buf.writeln('Recent transactions:');
      for (final t in txns.take(12)) {
        buf.writeln('  - ${dayLabel(t.date)} ${t.description} ₹${t.amount.toStringAsFixed(0)}');
      }
    }
    return buf.toString();
  }

  // ---- small utils -------------------------------------------------------

  static bool _has(String s, List<String> keys) => keys.any(s.contains);
  static double _num(String s) => double.tryParse(s.replaceAll(',', '')) ?? 0;

  static String _titleCase(String s) {
    if (s.isEmpty) return s;
    return s
        .split(' ')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
