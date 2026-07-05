/// Pure function: formats [dateTime] relative to [now] (defaults to
/// [DateTime.now]) as a short human string, e.g. "just now", "5m ago",
/// "3h ago", "2d ago", or a plain date once it's more than a week old.
/// Unit-testable without any Flutter or Supabase dependency.
String formatRelativeTime(DateTime dateTime, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(dateTime);

  if (diff.isNegative || diff.inSeconds < 60) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';

  final local = dateTime;
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}
