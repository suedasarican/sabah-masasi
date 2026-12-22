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
import 'screens/intro/intro_screen.dart';
import 'state/auth_provider.dart';
import 'state/cup_provider.dart';
import 'state/journal_lock_provider.dart';
import 'state/journal_provider.dart';
import 'state/library_provider.dart';
import 'state/quote_provider.dart';
import 'state/reminder_provider.dart';
import 'state/routine_provider.dart';
import 'widgets/coffee_cup.dart';

class SabahMasasiApp extends StatelessWidget {
  const SabahMasasiApp({
    super.key,
    required this.store,
    this.bookSearchService,
    this.reminderScheduler,
    this.authRepository,
    this.socialRepositoryFor,
    this.showIntro = false,
    this.photoStoreFor,
    this.journalFiles = const DeviceJournalFiles(),
    this.clock,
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

  /// İlk açılışta karşılama sayfaları gösterilsin mi? (bkz. [IntroScreen])
  final bool showIntro;

  /// Verilmezse platforma uygun fotoğraf deposu kullanılır.
  final PhotoStore Function(String userId)? photoStoreFor;
  final JournalFiles journalFiles;

  /// Verilmezse cihazın saati; ekran görüntüleri sabah saatiyle çekilir.
  final DateTime Function()? clock;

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
        builder: (context, navigator) =>
            _UserScope(clock: clock, child: navigator!),
        home: AuthGate(showIntro: showIntro),
      ),
    );
  }
}

/// Oturum durumuna göre giriş ekranını ya da ana ekranı gösterir.
///
/// Karşılama sayfaları yalnızca oturum yokken ve cihazda bir kez gösterilir.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.showIntro = false});

  static const introSeenKey = 'app.introSeen';

  final bool showIntro;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late bool _intro =
      widget.showIntro &&
      context.read<LocalStore>().readString(AuthGate.introSeenKey) == null;

  void _finishIntro() {
    context.read<LocalStore>().writeString(AuthGate.introSeenKey, '1');
    setState(() => _intro = false);
  }

  @override
  Widget build(BuildContext context) {
    return switch (context.watch<AuthProvider>().status) {
      AuthStatus.unknown => const _Splash(),
      AuthStatus.signedOut =>
        _intro ? IntroScreen(onDone: _finishIntro) : const LoginScreen(),
      AuthStatus.signedIn => const HomeShell(),
    };
  }
}

/// Giriş yapan kullanıcıya ait provider'ları oluşturur. Kullanıcı değişince
/// (ValueKey) tüm kullanıcı verisi baştan yüklenir; çıkış yapılınca
/// kullanıcı verisi bellekten atılır.
class _UserScope extends StatelessWidget {
  const _UserScope({required this.child, this.clock});

  final Widget child;
  final DateTime Function()? clock;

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
            clock: clock,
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
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoffeeCup(fill: 0.8, size: 110),
            const SizedBox(height: 14),
            Text(
              'Sabah Masası',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
    );
  }
}
