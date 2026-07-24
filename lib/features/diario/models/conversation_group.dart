import '../../../data/models/diario_entry.dart';

String _titleFromContent(String content) {
  final trimmed = content.trim();
  if (trimmed.isEmpty) return 'Conversación';
  const maxLength = 42;
  if (trimmed.length <= maxLength) return trimmed;
  return '${trimmed.substring(0, maxLength).trimRight()}…';
}

/// A run of [DiarioEntry] exchanges close enough in time to belong to the
/// same Hablar session — see [groupDiarioEntries].
class ConversationGroup {
  final String id;
  final List<DiarioEntry> entries;
  final String title;
  final DateTime date;
  final int messageCount;

  ConversationGroup(this.entries)
      : id = entries.first.id,
        title = _titleFromContent(entries.first.content),
        date = entries.last.date,
        messageCount = entries.fold(
          0,
          (sum, e) => sum + 1 + (e.responseText != null && e.responseText!.isNotEmpty ? 1 : 0),
        );
}

/// Groups flat [DiarioEntry] history into conversations. Entries carrying a
/// [DiarioEntry.conversationId] (every [HablarPage] session gets a fresh one
/// — see `_HablarPageState._conversationId`) group strictly by that id, so
/// two sessions started minutes apart never merge even though the old
/// time-proximity heuristic would have lumped them together. Entries saved
/// before that field existed (`conversationId == null`) still fall back to
/// grouping by [gap] between consecutive entries. Returns groups newest-first.
List<ConversationGroup> groupDiarioEntries(
  List<DiarioEntry> entries, {
  Duration gap = const Duration(minutes: 30),
}) {
  if (entries.isEmpty) return [];
  final ascending = [...entries]..sort((a, b) => a.date.compareTo(b.date));
  final buckets = <List<DiarioEntry>>[];
  for (final entry in ascending) {
    final current = buckets.isEmpty ? null : buckets.last;
    final sameConversation =
        current != null && entry.conversationId != null && entry.conversationId == current.first.conversationId;
    final withinLegacyGap = current != null &&
        entry.conversationId == null &&
        current.first.conversationId == null &&
        entry.date.difference(current.last.date) <= gap;
    if (sameConversation || withinLegacyGap) {
      current.add(entry);
    } else {
      buckets.add([entry]);
    }
  }
  final groups = buckets.map(ConversationGroup.new).toList();
  groups.sort((a, b) => b.date.compareTo(a.date));
  return groups;
}
