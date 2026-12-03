import 'package:flutter/material.dart';

import '../api.dart';
import '../push.dart';
import '../theme.dart';
import 'home.dart';

class ActivateScreen extends StatefulWidget {
  const ActivateScreen({super.key});
  @override
  State<ActivateScreen> createState() => _ActivateScreenState();
}

class _ActivateScreenState extends State<ActivateScreen> {
  final phone = TextEditingController();
  final code = TextEditingController();
  bool busy = false;
  String? error;

  Future<void> forgot() async {
    final ph = phone.text.trim();
    if (ph.replaceAll(RegExp(r'[^0-9]'), '').length < 8) {
      setState(() => error = 'اكتب رقم تليفونك الأول');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    String msg;
    try {
      await Api.call('POST', 'courier/forgot-code', auth: false, body: {'phone': ph});
      msg = 'لو الرقم مسجّل وعليه إيميل، هيوصلك كود جديد على الإيميل';
    } catch (e) {
      msg = e is ApiError && e.code == 'RATE_LIMITED' ? 'محاولات كتير، جرّب بعد شوية' : errText(e);
    }
    if (mounted) setState(() {
      busy = false;
      error = msg;
    });
  }

  Future<void> go() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final j = await Api.call('POST', 'courier/activate',
          auth: false, body: {'phone': phone.text.trim(), 'code': code.text.trim()});
      await Api.saveToken(j['token'] as String);
      await askNotificationPermissions();
      registerPushToken();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen()), (_) => false);
    } catch (e) {
      setState(() => error = e is ApiError && e.code == 'INVALID_CODE' ? 'رقم التليفون أو الكود غلط' : errText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Image.asset('assets/logo.png', height: 110),
              const SizedBox(height: 16),
              const Text('تفعيل حساب المندوب', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
              const SizedBox(height: 6),
              const Text('اكتب رقم تليفونك والكود اللي الأدمن إدّاهولك',
                  textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
              const SizedBox(height: 22),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'رقم التليفون', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: code,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'كود التفعيل', border: OutlineInputBorder()),
                onSubmitted: (_) => go(),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(onPressed: busy ? null : go, child: Text(busy ? '...' : 'تفعيل')),
              ),
              const SizedBox(height: 6),
              TextButton(onPressed: busy ? null : forgot, child: const Text('نسيت الكود؟ ابعتلي كود جديد على الإيميل')),
            ]),
          ),
        ),
      ),
    );
  }
}
