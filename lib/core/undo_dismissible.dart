import 'package:flutter/material.dart';

/// A [Dismissible] wrapper that delays the actual (usually destructive)
/// action until a short "Undo" snackbar window has elapsed. The tile still
/// disappears immediately on swipe (optimistic UI); if the user taps Undo,
/// [onUndo] is called and the tile is expected to reappear (e.g. because it
/// comes from a live stream and nothing was actually deleted yet).
class UndoDismissible extends StatelessWidget {
  const UndoDismissible({
    super.key,
    required this.dismissibleKey,
    required this.child,
    required this.onConfirmedDismiss,
    this.onDismissedImmediately,
    this.onUndo,
    this.message = 'Item deleted.',
    this.undoWindow = const Duration(seconds: 4),
  });

  final Key dismissibleKey;
  final Widget child;

  /// Called synchronously as soon as the swipe finishes, before the undo
  /// window starts — use this to optimistically hide the tile (e.g. by
  /// adding its id to a local "pending delete" set).
  final VoidCallback? onDismissedImmediately;

  /// Called after the undo window elapses without the user tapping Undo.
  final VoidCallback onConfirmedDismiss;

  /// Called if the user taps Undo before the window elapses. Should reverse
  /// whatever [onDismissedImmediately] did (e.g. remove the id from the
  /// "pending delete" set) so the tile reappears.
  final VoidCallback? onUndo;

  final String message;
  final Duration undoWindow;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: dismissibleKey,
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        onDismissedImmediately?.call();
        var undone = false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: undoWindow,
            action: SnackBarAction(
              label: 'Undo',
              onPressed: () {
                undone = true;
                onUndo?.call();
              },
            ),
          ),
        );
        Future.delayed(undoWindow, () {
          if (!undone) onConfirmedDismiss();
        });
      },
      child: child,
    );
  }
}
