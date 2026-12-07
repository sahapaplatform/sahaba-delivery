import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/app_cubit.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/section_head.dart';

/// تاب حسابي: مين مسجل دخول، وخروج.
class AccountTab extends StatelessWidget {
  final Map<String, dynamic> me;
  const AccountTab({super.key, required this.me});

  Future<void> _logout(BuildContext context) async {
    final cubit = context.read<AppCubit>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text(kLogoutQuestion),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text(kCancel)),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text(kLogoutYes)),
        ],
      ),
    );
    if (ok == true) await cubit.logout();
  }

  @override
  Widget build(BuildContext context) {
    final courier = me['courier'] is Map ? Map<String, dynamic>.from(me['courier'] as Map) : <String, dynamic>{};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionHead(kHeadAccount),
      Card(
        child: ListTile(
          leading: const Icon(Icons.person_outline),
          title: Text('${courier['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: courier['number'] == null ? null : Text(courierNumberLine(courier['number'])),
        ),
      ),
      const SizedBox(height: 8),
      Card(
        child: ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text(kLogout, style: TextStyle(color: Colors.red)),
          onTap: () => _logout(context),
        ),
      ),
    ]);
  }
}
