import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../config.dart';
import '../theme.dart';
import 'qr_scan_screen.dart';

/// Step 1: company code (once). Step 2: user name + password. Or scan the QR code from your supplier.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _code = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _showPass = false;
  String? _error;
  bool _changeCompany = false;

  @override
  void initState() {
    super.initState();
    _code.text = context.read<AppState>().companyCode;
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await f();
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _findCompany() => _run(() async {
        if (_code.text.trim().isEmpty) throw 'Enter your company code.';
        await context.read<AppState>().findCompany(_code.text);
        setState(() => _changeCompany = false);
      });

  Future<void> _login() => _run(() async {
        if (_user.text.trim().isEmpty || _pass.text.isEmpty) throw 'Enter your user name and password.';
        final st = context.read<AppState>();
        // Built-in company: find its server first (once), so the customer never types a code.
        if (_fixed && (st.api.baseUrl.isEmpty || st.companyCode != AppConfig.fixedCompanyCode.toUpperCase())) {
          await st.findCompany(AppConfig.fixedCompanyCode);
        }
        await st.login(_user.text, _pass.text);
      });

  static bool get _fixed => AppConfig.fixedCompanyCode.trim().isNotEmpty;

  Future<void> _scan() async {
    final st = context.read<AppState>();
    final payload = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const QrScanScreen()));
    if (payload == null) return;
    await _run(() => st.loginQr(payload));
  }

  @override
  Widget build(BuildContext context) {
    final st = context.watch<AppState>();
    final hasCompany = _fixed || (st.api.baseUrl.isNotEmpty && st.companyCode.isNotEmpty && !_changeCompany);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: FwColors.brand),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 110,
                    height: 110,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 20)]),
                    child: Image.asset('assets/logo.png'),
                  ),
                  const SizedBox(height: 16),
                  const Text('La Sovrana Orders', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(_fixed ? 'Order in seconds, with your own prices' : (hasCompany ? st.companyName : 'Order fresh produce in seconds'),
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 15)),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!hasCompany) ...[
                          const Text('Your company code', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                          const SizedBox(height: 4),
                          const Text('Your supplier gives you this code (you only type it once).', style: TextStyle(color: FwColors.muted)),
                          const SizedBox(height: 14),
                          TextField(
                            controller: _code,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(prefixIcon: Icon(Icons.business), hintText: 'e.g. WILLIAMS', fillColor: FwColors.soft),
                            onSubmitted: (_) => _findCompany(),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(onPressed: _busy ? null : _findCompany, child: const Text('Continue')),
                        ] else ...[
                          Row(children: [
                            const Expanded(child: Text('Sign in', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20))),
                            if (!_fixed) TextButton(onPressed: () => setState(() => _changeCompany = true), child: Text('Not ${st.companyCode}?')),
                          ]),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _user,
                            autocorrect: false,
                            decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline), hintText: 'User name', fillColor: FwColors.soft),
                            textInputAction: TextInputAction.next,
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _pass,
                            obscureText: !_showPass,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.lock_outline),
                              hintText: 'Password',
                              fillColor: FwColors.soft,
                              suffixIcon: IconButton(icon: Icon(_showPass ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _showPass = !_showPass)),
                            ),
                            onSubmitted: (_) => _login(),
                          ),
                          const SizedBox(height: 14),
                          FilledButton(onPressed: _busy ? null : _login, child: const Text('Sign in')),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: FwColors.red.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
                            child: Text(_error!, style: const TextStyle(color: FwColors.red, fontWeight: FontWeight.w600)),
                          ),
                        ],
                        if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: Center(child: CircularProgressIndicator())),
                        const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Row(children: [
                          Expanded(child: Divider()),
                          Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('or', style: TextStyle(color: FwColors.muted))),
                          Expanded(child: Divider()),
                        ])),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          onPressed: _busy ? null : _scan,
                          icon: const Icon(Icons.qr_code_scanner),
                          label: const Text('Scan QR code', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
