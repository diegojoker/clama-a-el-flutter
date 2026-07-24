import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../ajustes/presentation/widgets/settings_row.dart';
import '../../../saved_verses/presentation/pages/saved_verses_page.dart';
import '../../models/conversation_group.dart';
import '../widgets/conversation_group_card.dart';
import 'conversation_detail_page.dart';

DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

String relativeDate(DateTime date) {
  final days = _startOfDay(DateTime.now()).difference(_startOfDay(date)).inDays;
  if (days <= 0) return 'Hoy';
  if (days == 1) return 'Ayer';
  return 'Hace $days días';
}

/// Conversations shown at full size before the rest collapse under
/// "Conversaciones anteriores".
const _kExpandedConversations = 5;

/// Total conversations listed, newest first — older ones beyond this are
/// simply not loaded.
const _kMaxConversations = 20;

/// "Diario" tab: Hablar history grouped into conversations (see
/// [groupDiarioEntries]) instead of a flat, ever-growing list of individual
/// messages. Each card opens the full transcript in [ConversationDetailPage].
class DiarioPage extends StatefulWidget {
  const DiarioPage({super.key});

  @override
  State<DiarioPage> createState() => DiarioPageState();
}

class DiarioPageState extends State<DiarioPage> {
  final _storage = AppStorageService();
  List<ConversationGroup> _conversations = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final entries = await _storage.getDiarioEntries();
    if (!mounted) return;
    setState(() {
      _conversations = groupDiarioEntries(entries).take(_kMaxConversations).toList();
      _loading = false;
    });
  }

  void _openConversation(ConversationGroup conversation) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ConversationDetailPage(conversation: conversation)),
    );
  }

  void _openSavedVerses() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SavedVersesPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expanded = _conversations.take(_kExpandedConversations).toList();
    final older = _conversations.skip(_kExpandedConversations).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : RefreshIndicator(
                onRefresh: reload,
                color: AppColors.primary,
                child: _conversations.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(24, 40, 24, 40),
                        children: [
                          const SizedBox(height: 80),
                          const Center(
                            child: Icon(Icons.edit_note_outlined, size: 40, color: AppColors.accent),
                          ),
                          const SizedBox(height: 16),
                          Center(
                            child: Text(
                              'Diario',
                              style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Center(
                            child: Text(
                              'Tus conversaciones con Él aparecerán aquí',
                              style: AppTextStyles.sans(fontSize: 13, color: AppColors.mutedForeground),
                            ),
                          ),
                          const SizedBox(height: 32),
                          SettingsRow(
                            icon: Icons.star_outline,
                            title: 'Mis Versículos',
                            subtitle: 'Versículos que has guardado desde Explorar',
                            showChevron: true,
                            onTap: _openSavedVerses,
                          ),
                        ],
                      )
                    : ListView(
                        key: const Key('diario_conversations_list'),
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text('Diario', style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w600)),
                          ),
                          SettingsRow(
                            icon: Icons.star_outline,
                            title: 'Mis Versículos',
                            subtitle: 'Versículos que has guardado desde Explorar',
                            showChevron: true,
                            onTap: _openSavedVerses,
                          ),
                          const SizedBox(height: 6),
                          for (final conversation in expanded)
                            ConversationGroupCard(
                              conversation: conversation,
                              onTap: () => _openConversation(conversation),
                            ),
                          if (older.isNotEmpty)
                            Theme(
                              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                key: const Key('diario_older_conversations'),
                                tilePadding: EdgeInsets.zero,
                                childrenPadding: EdgeInsets.zero,
                                title: Text(
                                  'Conversaciones anteriores (${older.length})',
                                  style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.mutedForeground),
                                ),
                                children: [
                                  for (final conversation in older)
                                    ConversationGroupCard(
                                      conversation: conversation,
                                      onTap: () => _openConversation(conversation),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
              ),
      ),
    );
  }
}
