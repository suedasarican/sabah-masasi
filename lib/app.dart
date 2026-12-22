import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/date_utils.dart';
import 'core/theme.dart';
import 'data/auth_repository.dart';
import 'data/book_search_service.dart';
import 'data/journal_photos.dart';
import 'data/local_store.dart';
import 'data/social_repository.dart';
import 'data/user_data_repository.dart';
import 'models/app_user.dart';
import 'models/session.dart';
import 'models/social.dart';
import 'screens/auth/login_screen.dart';
import 'services/journal_files.dart';
import 'services/reminder_scheduler.dart';
import 'screens/home/home_shell.dart';
import 'state/auth_provider.dart';
import 'state/cup_provider.dart';
import 'state/journal_lock_provider.dart';
import 'state/journal_provider.dart';
import 'state/library_provider.dart';
import 'state/quote_provider.dart';
import 'state/reminder_provider.dart';
import 'state/routine_provider.dart';

class SabahMasasiApp extends StatelessWidget {
  const SabahMasasiApp({
    super.key,
    required this.store,
    this.bookSearchService,
    this.reminderScheduler,
    this.authRepository,
    this.socialRepositoryFor,
    this.photoStoreFor,
    this.journalFiles = const DeviceJournalFiles(),
  });

  final LocalStore store;
  final BookSearchService? bookSearchService;

  /// Verilmezse web'de bildirimsiz, mobilde gerçek zamanlayıcı kullanılır.
  final ReminderScheduler? reminderScheduler;

  /// Verilmezse cihazda çalışan [LocalAuthRepository] kullanılır.
  final AuthRepository? authRepository;

  /// Firebase ayarlıysa giriş yapan kullanıcı için sosyal depo. Null ise
  /// Gruplar sekmesi çevrimdışı uyarısı gösterir.
  final SocialRepository Function(AppUser user)? socialRepositoryFor;

  /// Verilmezse platforma uygun fotoğraf deposu kullanılır.
  final PhotoStore Function(String userId)? photoStoreFor;
  final JournalFiles journalFiles;

  PhotoStore _photosOf(String userId) =>
      photoStoreFor?.call(userId) ?? PhotoStore.forPlatform(store, userId);

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LocalStore>.value(value: store),
        Provider<JournalFiles>.value(value: journalFiles),
        Provider<PhotoStore Function(String)>.value(value: _photosOf),
        Provider<SocialRepository Function(AppUser)?>.value(
          value: socialRepositoryFor,
        ),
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
          create: (_) => AuthProvider(
            authRepository ?? LocalAuthRepository(store),
            onAccountDeleted: (id) => _photosOf(id).clear(),
          )..restore(),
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
    final appUser = context.read<AuthProvider>().user!;
    final social = context.read<SocialRepository Function(AppUser)?>()?.call(
      appUser,
    );
    return MultiProvider(
      key: ValueKey(user),
      providers: [
        Provider<SocialRepository?>.value(value: social),
        ChangeNotifierProvider(
          create: (_) => RoutineProvider(
            repo,
            onRecorded: social == null
                ? null
                : (record, all) => _share(social, appUser, record, all),
          )..load(),
        ),
        ChangeNotifierProvider(create: (_) => LibraryProvider(repo)..load()),
        ChangeNotifierProvider(
          create: (context) => JournalProvider(
            repo,
            context.read<PhotoStore Function(String)>()(user),
          )..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => JournalLockProvider(repo)..load(),
        ),
        ChangeNotifierProvider(create: (_) => QuoteProvider(repo)..load()),
        ChangeNotifierProvider(create: (_) => CupProvider(repo)..load()),
      ],
      child: child,
    );
  }
}

/// Biten seansı kullanıcının gruplarına skor olarak gönderir. Bağlantı yoksa
/// sessizce vazgeçilir; seans zaten cihazda kayıtlıdır.
Future<void> _share(
  SocialRepository social,
  AppUser user,
  SessionRecord record,
  List<SessionRecord> sessions,
) async {
  try {
    await social.shareScore(
      DailyScore.fromSessions(
        uid: user.id,
        name: user.firstName,
        day: dayKey(record.startedAt),
        sessions: sessions,
      ),
    );
  } catch (e) {
    debugPrint('Skor paylaşılamadı: $e');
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
