import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/app_strings.dart';
import '../core/permissions/permission_gate.dart';
import '../features/activate/presentation/activate_page.dart';
import '../features/shell/presentation/shell_page.dart';
import 'app_cubit.dart';
import 'routes.dart';
import 'theme.dart';

/// جذر التطبيق: الثيم، الاتجاه، بوابة الصلاحيات، والتبديل بين التفعيل والشل.
class CourierApp extends StatelessWidget {
  /// سبب محفوظ من جلسة سابقة، بيتعرض على شاشة التفعيل أول ما التطبيق يفتح.
  final String? initialNotice;

  const CourierApp({super.key, this.initialNotice});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => AppCubit(initialNotice: initialNotice),
    child: MaterialApp(
      navigatorKey: navKey,
      debugShowCheckedModeBanner: false,
      title: kAppName,
      locale: const Locale('ar'),
      builder: (ctx, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: PermissionGate(child: child!),
      ),
      theme: buildAppTheme(),
      home: const _Root(),
    ),
  );
}

/// الشاشة اللي بتتعرض حسب الجلسة.
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) => BlocBuilder<AppCubit, AppState>(
    builder: (context, st) {
      final cubit = context.read<AppCubit>();
      return st.signedIn
          ? const ShellPage()
          : ActivatePage(onActivated: cubit.loginDone, notice: st.notice);
    },
  );
}
