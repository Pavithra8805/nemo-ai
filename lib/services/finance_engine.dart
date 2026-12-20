import '../format.dart';
import '../models.dart';

/// A single computed snapshot of the user's money position.
///
/// The whole app reads from this one object so the dashboard, insights and the
/// AI chat can never disagree about the numbers.
class FinanceMetrics {
  final double monthlyIncome;
  final double monthlyExpenses;
  final double net;
  final double savingsRate;
  final Map<String, double> categorySpend;
  final Map<String, double> categoryBudgets;
  final double budget;
  final double spentSoFar;
  final double remaining;
  final int daysLeft;
  final double safeToSpend;
  final double dailySafe;
  final String topCategory;
  final double topCategoryAmount;
  final bool usingStatement;
  final List<String> insights;

  FinanceMetrics({
    required this.monthlyIncome,
    required this.monthlyExpenses,
    required this.net,
    required this.savingsRate,
    required this.categorySpend,
    required this.categoryBudgets,
    required this.budget,
    required this.spentSoFar,
    required this.remaining,
    required this.daysLeft,
    required this.safeToSpend,
    required this.dailySafe,
    required this.topCategory,
    required this.topCategoryAmount,
    required this.usingStatement,
    required this.insights,
  });

  bool get hasData => monthlyIncome > 0 || monthlyExpenses > 0;

  /// Fraction of the monthly budget already spent (0–1+).
  double get budgetUsedFrac => budget > 0 ? spentSoFar / budget : 0.0;

  /// Categories that are over their set budget, with the overshoot amount.
  Map<String, double> get overBudgetCategories {
    final out = <String, double>{};
    categoryBudgets.forEach((c, b) {
      final spent = categorySpend[c] ?? 0;
      if (b > 0 && spent > b) out[c] = spent - b;
    });
    return out;
  }

  double get goalProgress {
    // Progress toward a 6-month emergency buffer is a friendly, universal goal.
    final target = (monthlyExpenses * 6).clamp(1, double.infinity);
    final saved = _savingsHeld;
    return (saved / target).clamp(0.0, 1.0);
  }

  double _savingsHeld = 0;
}

class FinanceEngine {
  /// Builds the metrics snapshot from the profile and any parsed statement
  /// transactions. When a statement exists we trust the *actual* transactions
  /// for spending, otherwise we fall back to the user's manual estimates.
  static FinanceMetrics compute(FinancialProfile p, List<Txn> txns) {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = (daysInMonth - now.day + 1).clamp(1, daysInMonth);

    final usingStatement = txns.isNotEmpty;
    final categorySpend = <String, double>{};

    double expenses;
    double income = p.monthlyIncome;

    if (usingStatement) {
      // Use the most recent month present in the statement.
      final latest = txns.map((t) => t.date).reduce((a, b) => a.isAfter(b) ? a : b);
      final monthTxns = txns.where(
        (t) => t.date.year == latest.year && t.date.month == latest.month,
      );
      double inc = 0, exp = 0;
      for (final t in monthTxns) {
        if (t.isIncome) {
          inc += t.amount;
        } else {
          exp += t.amount.abs();
          categorySpend[t.category] = (categorySpend[t.category] ?? 0) + t.amount.abs();
        }
      }
      if (inc > 0) income = inc;
      expenses = exp;
    } else {
      for (final c in ExpenseCategory.spending) {
        final v = p.expenses[c] ?? 0;
        if (v > 0) categorySpend[c] = v;
      }
      expenses = p.totalExpenses;
    }

    final net = income - expenses;
    final savingsRate = income > 0 ? (net / income) * 100 : 0.0;
    final budget = p.effectiveBudget;
    final remaining = budget - expenses;
    final safeToSpend = remaining > 0 ? remaining : 0.0;

    final categoryBudgets = <String, double>{};
    for (final c in ExpenseCategory.spending) {
      final b = p.categoryBudgets[c] ?? 0;
      if (b > 0) categoryBudgets[c] = b;
    }

    var topCategory = '—';
    var topCategoryAmount = 0.0;
    categorySpend.forEach((k, v) {
      if (v > topCategoryAmount) {
        topCategoryAmount = v;
        topCategory = k;
      }
    });

    final metrics = FinanceMetrics(
      monthlyIncome: income,
      monthlyExpenses: expenses,
      net: net,
      savingsRate: savingsRate,
      categorySpend: Map.fromEntries(
        categorySpend.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
      ),
      categoryBudgets: categoryBudgets,
      budget: budget,
      spentSoFar: expenses,
      remaining: remaining,
      daysLeft: daysLeft,
      safeToSpend: safeToSpend,
      dailySafe: safeToSpend / daysLeft,
      topCategory: topCategory,
      topCategoryAmount: topCategoryAmount,
      usingStatement: usingStatement,
      insights: const [],
    );
    metrics._savingsHeld = p.savings;
    return metrics;
  }

  /// Friendly, human insights derived from the numbers — never invented facts.
  static List<Insight> insights(FinancialProfile p, FinanceMetrics m, List<Txn> txns) {
    final out = <Insight>[];
    if (!m.hasData) return out;

    if (m.remaining < 0) {
      out.add(Insight(
        title: 'You are spending more than you earn',
        body:
            'Your expenses exceed your income by ${money(m.remaining.abs())} this month. Let\'s find the easiest place to trim.',
        tone: InsightTone.warn,
      ));
    } else if (m.savingsRate >= 20) {
      out.add(Insight(
        title: 'Strong savings rate',
        body:
            'You are keeping ${pct(m.savingsRate)} of your income. Push a little of this into your savings goal automatically.',
        tone: InsightTone.good,
      ));
    } else if (m.savingsRate > 0) {
      out.add(Insight(
        title: 'Room to save more',
        body:
            'You save ${pct(m.savingsRate)} of your income. Reaching 20% would add ${money(m.monthlyIncome * 0.2 - m.net)} a month to your buffer.',
        tone: InsightTone.neutral,
      ));
    }

    if (m.topCategoryAmount > 0 && m.monthlyExpenses > 0) {
      final share = m.topCategoryAmount / m.monthlyExpenses * 100;
      out.add(Insight(
        title: '${m.topCategory} is your biggest category',
        body:
            'It is ${pct(share)} of your spending at ${money(m.topCategoryAmount)}. A 10% cut here saves ${money(m.topCategoryAmount * 0.1)} a month.',
        tone: InsightTone.neutral,
      ));
    }

    if (p.debt > 0) {
      out.add(Insight(
        title: 'Keep chipping at your debt',
        body:
            'You owe ${money(p.debt)}. Paying ${money(p.monthlyDebtRepayment)} a month keeps it on track — any extra goes straight to interest saved.',
        tone: InsightTone.neutral,
      ));
    }

    if (m.usingStatement && txns.isNotEmpty) {
      final subs = txns
          .where((t) => t.category == ExpenseCategory.subscriptions && !t.isIncome)
          .fold(0.0, (a, t) => a + t.amount.abs());
      if (subs > 0) {
        out.add(Insight(
          title: 'Subscriptions add up quietly',
          body:
              'Nemo spotted ${money(subs)} of recurring subscriptions in your statement. Cancel one you no longer use to free up cash.',
          tone: InsightTone.neutral,
        ));
      }
    }

    if (p.savings > 0 && m.goalProgress >= 1) {
      out.add(Insight(
        title: 'Emergency buffer complete',
        body: 'You have ${money(p.savings)} saved — a solid six-month cushion. Time to set a bigger goal.',
        tone: InsightTone.good,
      ));
    }

    // Budget tracking — flag where the user is past a budget they set.
    final over = m.overBudgetCategories;
    if (over.isNotEmpty) {
      final top = over.entries.reduce((a, b) => a.value >= b.value ? a : b);
      out.add(Insight(
        title: 'Over budget on ${top.key}',
        body:
            'You are ${money(top.value)} past your ${top.key} budget this month (${money(m.categorySpend[top.key] ?? 0)} of ${money(m.categoryBudgets[top.key] ?? 0)}). Easiest place to course-correct.',
        tone: InsightTone.warn,
      ));
    }

    // Savings-goal progress.
    if (p.savingsGoals.isNotEmpty) {
      final g = p.savingsGoals.firstWhere((e) => !e.done, orElse: () => p.savingsGoals.first);
      if (g.done) {
        out.add(Insight(
          title: 'Goal reached: ${g.title}',
          body: 'You hit ${money(g.target)}. Nice work — time to set your next goal.',
          tone: InsightTone.good,
        ));
      } else if (g.target > 0) {
        final pv = (g.progress * 100).toStringAsFixed(0);
        out.add(Insight(
          title: '$pv% toward "${g.title}"',
          body:
              'You have saved ${money(g.saved)} of ${money(g.target)} — ${money(g.remaining)} to go. Keeping this pace gets you there.',
          tone: g.progress >= 0.5 ? InsightTone.good : InsightTone.neutral,
        ));
      }
    }

    return out;
  }

  static String summaryLine(FinanceMetrics m) {
    if (!m.hasData) return 'Tell Nemo about your money to see your position.';
    return '${moneyShort(m.monthlyIncome)} in, ${moneyShort(m.monthlyExpenses)} out — '
        '${moneyShort(m.remaining)} left for ${m.daysLeft} days.';
  }

  /// The friendly reminders Nemo would nudge the user with, filtered by their
  /// notification preferences (spec §8). Never invents numbers — each one is
  /// derived from the same metrics the dashboard shows.
  static List<Reminder> reminders(FinancialProfile p, FinanceMetrics m) {
    final out = <Reminder>[];
    if (!m.hasData) return out;

    if (p.notifyBudget && m.budget > 0) {
      final frac = m.budgetUsedFrac;
      if (m.remaining < 0) {
        out.add(Reminder(
          ReminderKind.budget,
          'Over budget this month',
          'You\'re ${money(m.remaining.abs())} past your ${money(m.budget)} budget. Let\'s slow the spending down.',
        ));
      } else if (frac >= 0.75) {
        out.add(Reminder(
          ReminderKind.budget,
          '${pct(frac * 100)} of your budget used',
          'You\'ve spent ${money(m.spentSoFar)} of ${money(m.budget)} with ${m.daysLeft} days to go.',
        ));
      }
    }

    if (p.notifySpending) {
      final over = m.overBudgetCategories;
      if (over.isNotEmpty) {
        final top = over.entries.reduce((a, b) => a.value >= b.value ? a : b);
        out.add(Reminder(
          ReminderKind.spending,
          'Spending limit reached: ${top.key}',
          'You\'re ${money(top.value)} past your ${top.key} budget. Easiest place to course-correct.',
        ));
      }
    }

    if (p.notifyGoals) {
      for (final g in p.savingsGoals) {
        if (g.done) {
          out.add(Reminder(ReminderKind.goal, 'Goal reached: ${g.title}', 'You hit ${money(g.target)} — time for the next one.'));
        } else if (g.target > 0) {
          out.add(Reminder(
            ReminderKind.goal,
            '${pct(g.progress * 100)} toward "${g.title}"',
            '${money(g.remaining)} to go — keep it going!',
          ));
        }
      }
    }

    if (p.notifyMonthly) {
      out.add(Reminder(
        ReminderKind.monthly,
        'Your ${monthLabel(DateTime.now())} summary',
        '${moneyShort(m.monthlyIncome)} in, ${moneyShort(m.monthlyExpenses)} out — '
            '${m.remaining >= 0 ? '${moneyShort(m.remaining)} left' : '${moneyShort(m.remaining.abs())} over'}.',
      ));
    }

    return out;
  }
}

enum InsightTone { good, warn, neutral }

class Insight {
  final String title;
  final String body;
  final InsightTone tone;
  Insight({required this.title, required this.body, required this.tone});
}

enum ReminderKind { budget, spending, goal, monthly }

class Reminder {
  final ReminderKind kind;
  final String title;
  final String body;
  Reminder(this.kind, this.title, this.body);
}
