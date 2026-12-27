/// A short "how long ago" for [time], measured from [now]: "Just now",
/// "5 minutes ago", "2 hours ago", "Yesterday", "3 days ago".
String timeAgo(DateTime? time, DateTime now) {
  if (time == null) return 'Earlier';
  final diff = now.difference(time);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) {
    final m = diff.inMinutes;
    return '$m ${m == 1 ? 'minute' : 'minutes'} ago';
  }
  if (diff.inHours < 24) {
    final h = diff.inHours;
    return '$h ${h == 1 ? 'hour' : 'hours'} ago';
  }
  if (diff.inDays == 1) return 'Yesterday';
  return '${diff.inDays} days ago';
}
