import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../state/auth_provider.dart';
import '../../state/journal_lock_provider.dart';
import '../../widgets/common.dart';

/// Günlük kilitliyken içeriğin yerine PIN ekranını gösterir. İçerik
/// ağaçta kalır; yazılmakta olan sayfa kilit açılınca kaldığı yerdedir.
class JournalGate extends StatefulWidget {
  const JournalGate({super.key, required this.child});

  final Widget child;

  @override
  State<JournalGate> createState() => _JournalGateState();
}

class _JournalGateState extends State<JournalGate> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final lock = context.read<JournalLockProvider>();
    _lifecycle = AppLifecycleListener(onHide: lock.lock);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<JournalLockProvider>();
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: lock.locked,
          child: ExcludeFocus(excluding: lock.locked, child: widget.child),
        ),
        if (lock.locked) lock.loaded ? const _LockScreen() : const Scaffold(),
      ],
    );
  }
}

class _LockScreen extends StatefulWidget {
  const _LockScreen();

  @override
  State<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<_LockScreen> {
  String? _error;
  bool _busy = false;

  Future<void> _submit(String pin, VoidCallback clear) async {
    if (_busy) return;
    _busy = true;
    final lock = context.read<JournalLockProvider>();
    final ok = await lock.unlock(pin);
    _busy = false;
    if (ok || !mounted) return;
    clear();
    final wait = lock.waitTime;
    setState(
      () => _error = wait > Duration.zero
          ? 'Çok fazla yanlış deneme. ${wait.inSeconds + 1} saniye bekle.'
          : 'PIN yanlış, tekrar dene.',
    );
  }

  Future<void> _forgot() async {
    final reset = await showDialog<bool>(
      context: context,
      builder: (_) => const _ForgotPinDialog(),
    );
    if (reset == true && mounted) {
      final lock = context.read<JournalLockProvider>();
      showSnack(context, 'Günlük kilidi kaldırıldı. Menüden yeni PIN koy.');
      await lock.disable();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Günlük'),
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 44, color: AppColors.coffee),
              const SizedBox(height: 12),
              Text(
                'Günlüğün kilitli',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 18),
              PinField(onComplete: _submit, error: _error),
              const SizedBox(height: 14),
              TextButton(
                onPressed: _forgot,
                child: const Text('PIN\'imi unuttum'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 4 haneli, gizli PIN alanı. Son hane yazılınca [onComplete] çağrılır.
class PinField extends StatefulWidget {
  const PinField({super.key, required this.onComplete, this.error});

  final void Function(String pin, VoidCallback clear) onComplete;
  final String? error;

  @override
  State<PinField> createState() => _PinFieldState();
}

class _PinFieldState extends State<PinField> {
  final _pin = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: TextField(
        key: const Key('journal-pin'),
        controller: _pin,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        maxLength: JournalLockProvider.pinLength,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: const TextStyle(fontSize: 26, letterSpacing: 14),
        decoration: InputDecoration(
          counterText: '',
          labelText: '4 haneli PIN',
          errorText: widget.error,
          errorMaxLines: 3,
        ),
        onChanged: (v) {
          if (v.length == JournalLockProvider.pinLength) {
            widget.onComplete(v, () {
              if (mounted) _pin.clear();
            });
          }
        },
      ),
    );
  }
}

/// PIN belirleme: iki kez aynı PIN istenir. Belirlenirse PIN'i döndürür.
Future<String?> showNewPinDialog(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _NewPinDialog());

class _NewPinDialog extends StatefulWidget {
  const _NewPinDialog();

  @override
  State<_NewPinDialog> createState() => _NewPinDialogState();
}

class _NewPinDialogState extends State<_NewPinDialog> {
  String? _first;
  String? _error;

  void _onPin(String pin, VoidCallback clear) {
    if (_first == null) {
      clear();
      setState(() {
        _first = pin;
        _error = null;
      });
    } else if (_first == pin) {
      Navigator.pop(context, pin);
    } else {
      clear();
      setState(() {
        _first = null;
        _error = 'PIN\'ler aynı değil, baştan gir.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_first == null ? 'Günlüğü kilitle' : 'PIN\'i tekrar gir'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Uygulamadan her çıkışında günlük kilitlenir. PIN\'i unutursan '
              'hesap şifrenle kaldırabilirsin.',
            ),
            const SizedBox(height: 16),
            PinField(onComplete: _onPin, error: _error),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
      ],
    );
  }
}

class _ForgotPinDialog extends StatefulWidget {
  const _ForgotPinDialog();

  @override
  State<_ForgotPinDialog> createState() => _ForgotPinDialogState();
}

class _ForgotPinDialogState extends State<_ForgotPinDialog> {
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await context.read<AuthProvider>().verifyPassword(
      _password.text,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kilidi kaldır'),
      content: TextField(
        key: const Key('journal-account-password'),
        controller: _password,
        obscureText: true,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Hesap şifren',
          errorText: _error,
          errorMaxLines: 3,
        ),
        onSubmitted: (_) => _check(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: _busy ? null : _check,
          child: const Text('Kaldır'),
        ),
      ],
    );
  }
}
