import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'data/auth_repository.dart';
import 'data/book_search_service.dart';
import 'data/local_store.dart';
import 'data/user_data_repository.dart';
import 'screens/auth/login_screen.dart';
import 'services/reminder_scheduler.dart';
import 'screens/home/home_shell.dart';
import 'state/auth_provider.dart';
import 'state/journal_provider.dart';
import 'state/library_provider.dart';
import 'state/reminder_provider.dart';
import 'state/routine_provider.dart';

class SabahMasasiApp extends StatelessWidget {
  const SabahMasasiApp({
    super.key,
    required this.store,
    this.bookSearchService,
    this.reminderScheduler,
  });

  final LocalStore store;
  final BookSearchService? bookSearchService;

  /// Verilmezse web'de bildirimsiz, mobilde gerçek zamanlayıcı kullanılır.
  final ReminderScheduler? reminderScheduler;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LocalStore>.value(value: store),
        Provider<BookSearchService>(
          create: (_) => bookSearchService ?? BookSearchService(),
        ),
        ChangeNotifierProvider<ReminderProvider>(
          create: (_) => ReminderProvider(
            store,
            reminderScheduler ?? LocalReminderScheduler.forPlatform(),
          ),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(LocalAuthRepository(store))..restore(),
        ),
      ],
      child: MaterialApp(
        title: 'Sabah Masası',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        // Kullanıcı provider'ları Navigator'ın ÜSTÜNE yerleştirilir; böylece
        // sonradan açılan sayfalar (seans, kitap arama…) da onlara erişir.
        builder: (context, navigator) => _UserScope(child: navigator!),
        home: const AuthGate(),
      ),
    );
  }
}

/// Oturum durumuna göre giriş ekranını ya da ana ekranı gösterir.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return switch (context.watch<AuthProvider>().status) {
      AuthStatus.unknown => const _Splash(),
      AuthStatus.signedOut => const LoginScreen(),
      AuthStatus.signedIn => const HomeShell(),
    };
  }
}

/// Giriş yapan kullanıcıya ait provider'ları oluşturur. Kullanıcı değişince
/// (ValueKey) tüm kullanıcı verisi baştan yüklenir; çıkış yapılınca
/// kullanıcı verisi bellekten atılır.
class _UserScope extends StatelessWidget {
  const _UserScope({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, String?>(
      (a) => a.status == AuthStatus.signedIn ? a.user?.id : null,
    );
    if (user == null) return child;
    final repo = LocalUserDataRepository(context.read<LocalStore>(), user);
    return MultiProvider(
      key: ValueKey(user),
      providers: [
        ChangeNotifierProvider(create: (_) => RoutineProvider(repo)..load()),
        ChangeNotifierProvider(create: (_) => LibraryProvider(repo)..load()),
        ChangeNotifierProvider(create: (_) => JournalProvider(repo)..load()),
      ],
      child: child,
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('☕', style: TextStyle(fontSize: 48))),
    );
  }
}
