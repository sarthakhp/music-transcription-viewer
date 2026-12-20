import 'package:flutter/material.dart';
import '../../../services/cloud_upload/cloud_upload.dart';
import '../../../design/app_colors.dart';
import '../../../design/app_pill.dart';
import 'submission_list.dart';

/// The frame both upload panels share: a title, a Google sign-in (or, once
/// signed in, the account line and the panel's own [form]), then any error or
/// warning, then the songs already submitted.
class UploadCard extends StatelessWidget {
  final String title;
  final String? email;
  final bool busy;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;

  /// Offered under an error so the user can try again.
  final VoidCallback? onRetry;
  final List<Widget> form;
  final String? error;
  final String? warning;
  final List<QueueStatus> submissions;
  final void Function(String jobId) onOpenJob;
  final void Function(String requestId) onDismissSubmission;
  final String? Function(String jobId) titleForJob;

  const UploadCard({
    super.key,
    required this.title,
    required this.email,
    required this.busy,
    required this.onSignIn,
    required this.onSignOut,
    this.onRetry,
    required this.form,
    required this.error,
    required this.warning,
    required this.submissions,
    required this.onOpenJob,
    required this.onDismissSubmission,
    required this.titleForJob,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
          color: c.card, borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (email == null) ...[
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
            ],
            if (email == null)
              FilledButton.icon(
                onPressed: busy ? null : onSignIn,
                icon: const Icon(Icons.login_rounded),
                label: const Text('Sign in with Google'),
              )
            else ...[
              ...form,
            ],
            if (error != null) ...[
              _message(error!, theme.colorScheme.error),
              if (onRetry != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: AppPill(
                    label: 'Try again',
                    icon: Icons.refresh_rounded,
                    semanticLabel: 'Try again',
                    active: true,
                    onTap: busy ? null : onRetry,
                  ),
                ),
            ],
            if (warning != null) _message(warning!, theme.colorScheme.tertiary),
            if (submissions.isNotEmpty) ...[
              const SizedBox(height: 20),
              SubmissionList(
                items: submissions,
                onOpen: onOpenJob,
                onDismiss: onDismissSubmission,
                titleForJob: titleForJob,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _message(String text, Color color) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(text, style: TextStyle(color: color)),
      );
}
