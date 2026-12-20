import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'screens/auth_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/money_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';
import 'widgets/nemo_character.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NemoApp());
}

class NemoApp extends StatelessWidget {
  const NemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>(
      create: (_) => AppState()..load(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Nemo',
        theme: nemoTheme(),
        themeMode: ThemeMode.light,
        home: const RootGate(),
      ),
    );
  }
}

/// Decides what to show based on the persisted state:
/// loading → splash → auth → onboarding → main workspace.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (!state.loaded) return const _LoadingScreen();
    if (!state.hasSeenIntro) {
      return SplashScreen(onContinue: () => context.read<AppState>().markIntroSeen());
    }
    if (!state.signedIn) return const AuthScreen();
    if (!state.hasWorkspace) return const OnboardingScreen();
    return const MainShell();
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: NemoColors.ink,
      body: Center(child: NemoCharacter(size: 150, speaking: true)),
    );
  }
}

/// The workspace shell: Home (financial workspace), Nemo (AI chat) and Profile.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          DashboardScreen(),
          MoneyScreen(),
          ChatScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: NemoColors.line)),
          boxShadow: [BoxShadow(color: Color(0x100F2A22), blurRadius: 24, offset: Offset(0, -8))],
        ),
        child: NavigationBar(
          height: 74,
          selectedIndex: _index,
          onDestinationSelected: (v) {
            if (v == _index) return;
            HapticFeedback.selectionClick();
            setState(() => _index = v);
          },
          backgroundColor: Colors.white,
          indicatorColor: NemoColors.mint,
          surfaceTintColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view_rounded, color: NemoColors.ink), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet_rounded, color: NemoColors.ink), label: 'Money'),
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline_rounded), selectedIcon: Icon(Icons.chat_bubble_rounded, color: NemoColors.ink), label: 'Nemo'),
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded, color: NemoColors.ink), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
