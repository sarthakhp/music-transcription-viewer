import 'package:flutter/material.dart';
import '../../design/app_colors.dart';
import '../../design/app_pill.dart';
import '../../design/app_sheet.dart';
import '../../services/cloud_upload/account_state.dart';
import '../../services/cloud_upload/upload_queue.dart';

/// Who is signed in, with a Sign out button. Wide screens get a small popover
/// near the top right; phones get a rounded bottom sheet.
Future<void> showAccountPanel(BuildContext context, String email) {
  final wide = MediaQuery.sizeOf(context).width >= 600;
  if (!wide) {
    return showAppSheet(context,
        title: 'Account', child: _AccountBody(email: email));
  }
  return showDialog(
    context: context,
    barrierColor: Colors.transparent,
    builder: (context) => Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.only(top: 72, right: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Material(
            color: AppColors.of(context).card,
            elevation: 8,
            shadowColor: Colors.black.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: _AccountBody(email: email),
            ),
          ),
        ),
      ),
    ),
  );
}

class _AccountBody extends StatelessWidget {
  final String email;
  const _AccountBody({required this.email});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        CircleAvatar(
          backgroundColor: c.soft,
          child: Text(email.isEmpty ? '?' : email[0].toUpperCase(),
              style: TextStyle(color: c.onSoft, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Signed in',
                style: TextStyle(fontSize: 12, color: c.muted)),
            Text(email,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.text)),
          ]),
        ),
      ]),
      const SizedBox(height: 16),
      Align(
        alignment: Alignment.centerRight,
        child: AppPill(
          label: 'Sign out',
          icon: Icons.logout_rounded,
          semanticLabel: 'Sign out',
          active: true,
          onTap: () async {
            Navigator.of(context).pop();
            await UploadQueue.instance.cloud.signOut();
            AccountState.instance.set(null);
          },
        ),
      ),
    ]);
  }
}
