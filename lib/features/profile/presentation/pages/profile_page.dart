import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../../../core/constants/moods.dart';
import '../../../../core/constants/traditions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../data/models/diario_entry.dart';
import '../../../../data/repositories/mural_repository.dart';
import '../../../../data/services/app_storage_service.dart';
import '../../../../shared/widgets/mood_chip.dart';
import '../../../../shared/widgets/mood_sheet.dart';
import '../../../../shared/widgets/tradition_sheet.dart';
import '../../../diario/models/conversation_group.dart';
import '../../../diario/presentation/pages/diario_page.dart';
import '../../../home/presentation/pages/daily_mission_page.dart';
import '../../../mural/presentation/pages/mural_page.dart';
import '../../../saved_verses/presentation/pages/saved_verses_page.dart';

/// Profile screen opened from the home header's avatar: editable photo,
/// name, mood (tap to change), tradition, and a few lifetime stats. Reads
/// `vdd:user_name`, `vdd:current_mood`, `vdd:tradition`, `vdd:streak_count`
/// via [AppStorageService].
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _storage = AppStorageService();
  final _muralRepo = MuralRepository();
  final _imagePicker = ImagePicker();

  bool _loading = true;
  String _userName = 'Hijo de Dios';
  String? _moodLabel;
  String? _traditionId;
  String? _profileImagePath;
  int _streak = 0;
  int _conversationCount = 0;
  int _savedVersesCount = 0;
  int _muralPrayCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      _storage.getUserName(),
      _storage.getCurrentMood(),
      _storage.getTradition(),
      _storage.getProfileImagePath(),
      _storage.getStreakCount(),
      _storage.getDiarioEntries(),
      _storage.getSavedVerses(),
      _muralRepo.getPrayedPostIds(),
    ]);
    if (!mounted) return;
    setState(() {
      _userName = results[0] as String;
      _moodLabel = results[1] as String?;
      _traditionId = results[2] as String?;
      _profileImagePath = results[3] as String?;
      _streak = results[4] as int;
      _conversationCount = groupDiarioEntries(results[5] as List<DiarioEntry>).length;
      _savedVersesCount = (results[6] as List).length;
      _muralPrayCount = (results[7] as Set).length;
      _loading = false;
    });
  }

  Mood? get _currentMood {
    if (_moodLabel == null) return null;
    for (final m in kMoods) {
      if (m.label == _moodLabel) return m;
    }
    return null;
  }

  Tradition? get _currentTradition {
    if (_traditionId == null) return null;
    for (final t in kTraditions) {
      if (t.id == _traditionId) return t;
    }
    return null;
  }

  String get _initials {
    final parts = _userName.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return 'H';
    final a = parts.first.substring(0, 1);
    final b = parts.length > 1 ? parts.last.substring(0, 1) : '';
    final result = (a + b).toUpperCase();
    return result.isEmpty ? 'H' : result;
  }

  /// Mirrors `SettingsPage._pickProfileImage` — copies the picked photo into
  /// the app's own documents directory so the saved path stays valid across
  /// launches (the picker's own path lives in a cache dir the OS can clear).
  Future<void> _pickProfileImage() async {
    final picked = await _imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked == null || !mounted) return;
    final docsDir = await getApplicationDocumentsDirectory();
    final extension = picked.path.split('.').last;
    final savedFile = await File(picked.path).copy('${docsDir.path}/profile_image.$extension');
    await _storage.setProfileImagePath(savedFile.path);
    if (!mounted) return;
    setState(() => _profileImagePath = savedFile.path);
  }

  Future<void> _pickMood() async {
    final selected = await showMoodSheet(context, current: _moodLabel);
    if (selected == null) return;
    await _storage.setCurrentMood(selected);
    if (!mounted) return;
    setState(() => _moodLabel = selected);
  }

  Future<void> _pickTradition() async {
    final selected = await showTraditionSheet(context, current: _traditionId);
    if (selected == null) return;
    await _storage.setTradition(selected);
    if (!mounted) return;
    setState(() => _traditionId = selected);
  }

  Future<void> _editName() async {
    final controller = TextEditingController(text: _userName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Editar nombre', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: AppTextStyles.sans(fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Tu nombre',
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancelar', style: AppTextStyles.sans(fontSize: 14, color: AppColors.mutedForeground)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Guardar', style: AppTextStyles.sans(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newName == null || newName.isEmpty || !mounted) return;
    await _storage.setUserName(newName);
    if (!mounted) return;
    setState(() => _userName = newName);
  }

  Future<void> _openDailyMission() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DailyMissionPage()));
    if (!mounted) return;
    _load();
  }

  Future<void> _openConversations() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DiarioPage()));
    if (!mounted) return;
    _load();
  }

  Future<void> _openSavedVerses() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SavedVersesPage()));
    if (!mounted) return;
    _load();
  }

  Future<void> _openMural() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MuralPage()));
    if (!mounted) return;
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back, color: AppColors.foreground),
                  ),
                  Text('Mi Perfil', style: AppTextStyles.serif(fontSize: 18, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                      children: [
                        Center(
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 44,
                                backgroundColor: AppColors.primary,
                                backgroundImage: _profileImagePath != null ? FileImage(File(_profileImagePath!)) : null,
                                child: _profileImagePath == null
                                    ? Text(
                                        _initials,
                                        style: AppTextStyles.sans(fontSize: 28, fontWeight: FontWeight.w600, color: Colors.white),
                                      )
                                    : null,
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: InkWell(
                                  key: const Key('profile_edit_photo'),
                                  onTap: _pickProfileImage,
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppColors.accent,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: AppColors.background, width: 2),
                                    ),
                                    child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: InkWell(
                            key: const Key('profile_edit_name'),
                            onTap: _editName,
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_userName, style: AppTextStyles.serif(fontSize: 22, fontWeight: FontWeight.w700)),
                                  const SizedBox(width: 6),
                                  Icon(Icons.edit, size: 15, color: AppColors.mutedForeground),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(child: MoodChip(currentMood: _currentMood, onTap: _pickMood)),
                        const SizedBox(height: 10),
                        Center(
                          child: InkWell(
                            key: const Key('profile_edit_tradition'),
                            onTap: _pickTradition,
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _currentTradition != null
                                        ? '${_currentTradition!.emoji} ${_currentTradition!.label}'
                                        : 'Elige tu tradición',
                                    style: AppTextStyles.sans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: _currentTradition != null ? AppColors.foreground : AppColors.mutedForeground,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  Text('›', style: AppTextStyles.sans(fontSize: 12, color: AppColors.mutedForeground)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        GridView.count(
                          key: const Key('profile_stats_grid'),
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.25,
                          children: [
                            _StatTile(
                              icon: Icons.local_fire_department,
                              value: '$_streak',
                              label: 'Racha total',
                              onTap: _openDailyMission,
                            ),
                            _StatTile(
                              icon: Icons.chat_bubble_outline,
                              value: '$_conversationCount',
                              label: 'Conversaciones iniciadas',
                              onTap: _openConversations,
                            ),
                            _StatTile(
                              icon: Icons.star_outline,
                              value: '$_savedVersesCount',
                              label: 'Versículos guardados',
                              onTap: _openSavedVerses,
                            ),
                            _StatTile(
                              icon: Icons.volunteer_activism_outlined,
                              value: '$_muralPrayCount',
                              label: 'Oraciones en el Mural',
                              onTap: _openMural,
                            ),
                          ],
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

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final VoidCallback onTap;

  const _StatTile({required this.icon, required this.value, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.accent),
            const SizedBox(height: 6),
            Text(value, style: AppTextStyles.serif(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.sans(fontSize: 11, color: AppColors.mutedForeground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
