/// Whether [error] is a free-plan quota rejection raised by a Postgres
/// trigger (see supabase/migrations `free_tier_quotas_photos_documents`).
/// Those triggers raise a plain exception whose message is prefixed with
/// `FREE_PLAN_LIMIT:` so the client can show a friendly upgrade prompt
/// instead of a raw database error.
bool isQuotaExceededError(Object error) {
  return error.toString().contains('FREE_PLAN_LIMIT');
}

/// Extracts the human-readable part of a quota-exceeded error message,
/// falling back to a generic message if the expected prefix isn't found.
String quotaExceededMessage(Object error) {
  final text = error.toString();
  final marker = 'FREE_PLAN_LIMIT:';
  final index = text.indexOf(marker);
  if (index == -1) {
    return "You've reached your family's free plan limit.";
  }
  final rest = text.substring(index + marker.length);
  final end = rest.indexOf(')');
  return (end == -1 ? rest : rest.substring(0, end)).trim();
}
