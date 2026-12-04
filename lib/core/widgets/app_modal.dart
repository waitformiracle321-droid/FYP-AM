import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Callback invoked when a modal's primary button is pressed.
///
/// [dialogContext] is the modal's own [BuildContext]. Dismiss the modal with
/// [closeAppModal] using that context - never the page's context.
///
/// Why this matters: modals are pushed on the *root* navigator (GoRouter's
/// `_rootKey`) while portal pages live inside the *shell* navigator
/// (`_shellKey`). Calling `Navigator.of(pageContext).pop()` therefore pops the
/// page route instead of the modal, which tears the shell navigator apart and
/// produces "Duplicate GlobalKey detected", "debugNeedsLayout is not true" and
/// "_dependents.isEmpty is not true" cascades.
typedef AppModalAction = FutureOr<void> Function(BuildContext dialogContext);

/// Dismisses a modal opened with [showAppModal].
///
/// Safe to call more than once and safe to call after the modal has already
/// been dismissed (barrier tap, close button, back button) - in that case it
/// does nothing at all.
void closeAppModal(BuildContext dialogContext) {
  if (!dialogContext.mounted) return;
  final route = ModalRoute.of(dialogContext);
  if (route == null || !route.isActive || !route.isCurrent) return;
  Navigator.of(dialogContext).pop();
}

Future<T?> showAppModal<T>({
  required BuildContext context,
  required String title,
  required Widget body,
  required String primaryLabel,
  required AppModalAction onPrimary,
  String cancelLabel = 'Cancel',
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (_) => AppModalDialog(
      title: title,
      body: body,
      primaryLabel: primaryLabel,
      cancelLabel: cancelLabel,
      onPrimary: onPrimary,
    ),
  );
}

class AppModalDialog extends StatefulWidget {
  const AppModalDialog({
    super.key,
    required this.title,
    required this.body,
    required this.primaryLabel,
    required this.cancelLabel,
    required this.onPrimary,
  });

  final String title;
  final Widget body;
  final String primaryLabel;
  final String cancelLabel;
  final AppModalAction onPrimary;

  @override
  State<AppModalDialog> createState() => _AppModalDialogState();
}

class _AppModalDialogState extends State<AppModalDialog> {
  bool _submitting = false;

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      await widget.onPrimary(context);
    } catch (error) {
      if (mounted) {
        AppToast.show(
          context,
          title: 'Something went wrong',
          message: '$error',
          error: true,
        );
      }
    } finally {
      // The modal may already be gone (the action closed it, or the user
      // dismissed it while the request was in flight).
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _dismiss() {
    if (_submitting) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: context.tokens.heading,
                          ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _submitting ? null : _dismiss,
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: widget.body,
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Spacer(),
                  OutlinedButton(
                    onPressed: _submitting ? null : _dismiss,
                    child: Text(widget.cancelLabel),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : Text(widget.primaryLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppToast {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(
    BuildContext context, {
    required String title,
    required String message,
    bool error = false,
  }) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    _clear();

    final entry = OverlayEntry(
      builder: (ctx) {
        final tokens = ctx.tokens;
        final scheme = Theme.of(ctx).colorScheme;
        return Positioned(
          top: 16,
          right: 16,
          child: IgnorePointer(
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: error ? tokens.danger : tokens.success,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: tokens.cardShadow,
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        error ? Icons.error_outline : Icons.check_circle_outline,
                        color: error ? tokens.danger : tokens.success,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              title,
                              style: Theme.of(ctx)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              message,
                              style: Theme.of(ctx).textTheme.bodySmall,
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
      },
    );

    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(const Duration(seconds: 3), _clear);
  }

  static void _clear() {
    _timer?.cancel();
    _timer = null;
    final entry = _entry;
    _entry = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }
}
/// Modal body that owns and disposes the [TextEditingController]s (and any
/// other [ChangeNotifier]s) a form creates, and gives the form a
/// [StateSetter] to rebuild on. Replaces `StatefulBuilder` in modal bodies so
/// controllers are never leaked and never disposed while still in use.
class AppModalForm extends StatefulWidget {
  const AppModalForm({
    super.key,
    required this.builder,
    this.controllers = const [],
  });

  final List<ChangeNotifier> controllers;
  final Widget Function(BuildContext context, StateSetter setState) builder;

  @override
  State<AppModalForm> createState() => _AppModalFormState();
}

class _AppModalFormState extends State<AppModalForm> {
  @override
  void dispose() {
    for (final controller in widget.controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, (fn) {
      if (mounted) setState(fn);
    });
  }
}
