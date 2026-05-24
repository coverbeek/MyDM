import 'package:flutter/material.dart';

import '../models/character.dart';
import '../models/game_save.dart';
import '../screens/character_creator_screen.dart';
import '../screens/game_screen.dart';
import '../services/save_manager.dart';
import '../theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<GameSave> _saves = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSaves();
  }

  Future<void> _loadSaves() async {
    await SaveManager.migrateIfNeeded();
    final saves = await SaveManager.loadAll();
    if (mounted) {
      setState(() {
        _saves = saves;
        _loading = false;
      });
    }
  }

  Future<void> _openSave(GameSave save) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GameScreen(save: save)),
    );
    _loadSaves(); // refresh last-played timestamp on return
  }

  Future<void> _newAdventure() async {
    // Step 1: adventure name
    final name = await _showNameDialog();
    if (name == null || !mounted) return;

    // Step 2: character choice
    final choice = await _showCharacterChoiceDialog();
    if (choice == null || !mounted) return;

    Character? character;
    if (choice == 'create') {
      character = await Navigator.push<Character>(
        context,
        MaterialPageRoute(
            builder: (_) => const CharacterCreatorScreen()),
      );
      if (character == null || !mounted) return; // user cancelled
    } else if (choice.startsWith('clone:')) {
      final id = choice.substring(6);
      final src = _saves.firstWhere((s) => s.id == id);
      // Deep-copy by round-tripping through JSON
      character = Character.fromJson(src.character.toJson());
    }
    // 'blank' => character stays null → GameSave uses default Character()

    final save = GameSave.create(name: name, character: character);
    await SaveManager.persist(save);
    await _openSave(save);
  }

  Future<String?> _showCharacterChoiceDialog() {
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: DmTheme.divider),
        ),
        title: const Text('Choose a Character',
            style: TextStyle(color: DmTheme.gold, fontSize: 16)),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _choiceButton(
                context,
                icon: Icons.person_add,
                label: 'Create New Character',
                sublabel: 'Step-by-step D&D 5e character creator',
                value: 'create',
                accent: DmTheme.gold,
              ),
              const SizedBox(height: 8),
              if (_saves.any((s) => s.character.name.isNotEmpty)) ...
                _saves
                    .where((s) => s.character.name.isNotEmpty)
                    .map((s) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: _choiceButton(
                            context,
                            icon: Icons.person,
                            label: s.character.name,
                            sublabel:
                                '${s.character.race} ${s.character.characterClass} Lv.${s.character.level} — from "${s.name}"',
                            value: 'clone:${s.id}',
                            accent: DmTheme.parchmentDim,
                          ),
                        ))
                    .toList(),
              const SizedBox(height: 8),
              _choiceButton(
                context,
                icon: Icons.edit_note,
                label: 'Start Blank',
                sublabel: 'Fill in the character sheet manually',
                value: 'blank',
                accent: DmTheme.parchmentFaint,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: DmTheme.parchmentDim)),
          ),
        ],
      ),
    );
  }

  Widget _choiceButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String sublabel,
    required String value,
    required Color accent,
  }) {
    return InkWell(
      onTap: () => Navigator.pop(context, value),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: DmTheme.inputBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: DmTheme.border),
        ),
        child: Row(children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        color: accent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold)),
                Text(sublabel,
                    style: const TextStyle(
                        color: DmTheme.parchmentFaint, fontSize: 10)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios,
              size: 12, color: DmTheme.parchmentFaint),
        ]),
      ),
    );
  }

  Future<String?> _showNameDialog() {
    final ctrl = TextEditingController(text: 'New Adventure');
    return showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: DmTheme.divider),
        ),
        title: const Text('Name Your Adventure',
            style: TextStyle(color: DmTheme.gold, fontSize: 16)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: DmTheme.parchment, fontSize: 13),
          decoration: const InputDecoration(hintText: 'Adventure name'),
          onSubmitted: (v) => Navigator.pop(
              context, v.trim().isEmpty ? 'New Adventure' : v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: DmTheme.parchmentDim)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
                context,
                ctrl.text.trim().isEmpty
                    ? 'New Adventure'
                    : ctrl.text.trim()),
            child: const Text('Begin',
                style: TextStyle(color: DmTheme.gold)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSave(GameSave save) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: DmTheme.divider),
        ),
        title: const Text('Delete Adventure?',
            style: TextStyle(color: DmTheme.bloodRedLight, fontSize: 14)),
        content: Text(
          'Delete "${save.name}"? This cannot be undone.',
          style: const TextStyle(color: DmTheme.parchmentDim, fontSize: 12),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: DmTheme.parchmentDim)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: DmTheme.bloodRedLight)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await SaveManager.delete(save.id);
      _loadSaves();
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DmTheme.background,
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: DmTheme.gold))
          : Column(
              children: [
                _buildHeader(),
                Expanded(child: _buildGrid()),
              ],
            ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(32, 28, 32, 24),
      decoration: const BoxDecoration(
        color: DmTheme.panelBg,
        border:
            Border(bottom: BorderSide(color: DmTheme.divider, width: 1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.auto_stories, color: DmTheme.gold, size: 36),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'MyDM',
                style: TextStyle(
                  color: DmTheme.gold,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 5,
                ),
              ),
              Text(
                'Your Personal Dungeon Master',
                style: TextStyle(
                    color: DmTheme.parchmentDim, fontSize: 12),
              ),
            ],
          ),
          const Spacer(),
          ElevatedButton.icon(
            icon: const Icon(Icons.add, size: 18),
            label: const Text('New Adventure',
                style: TextStyle(fontSize: 13)),
            onPressed: _newAdventure,
            style: ElevatedButton.styleFrom(
              backgroundColor: DmTheme.cardBg,
              foregroundColor: DmTheme.gold,
              side: const BorderSide(color: DmTheme.gold),
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    if (_saves.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.book_outlined,
                color: DmTheme.goldDim, size: 72),
            const SizedBox(height: 20),
            const Text(
              'No adventures yet.',
              style: TextStyle(
                  color: DmTheme.gold,
                  fontSize: 20,
                  letterSpacing: 1),
            ),
            const SizedBox(height: 8),
            const Text(
              'Click "New Adventure" to begin your story.',
              style: TextStyle(
                  color: DmTheme.parchmentDim, fontSize: 13),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New Adventure',
                  style: TextStyle(fontSize: 13)),
              onPressed: _newAdventure,
              style: ElevatedButton.styleFrom(
                backgroundColor: DmTheme.cardBg,
                foregroundColor: DmTheme.gold,
                side: const BorderSide(color: DmTheme.gold),
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 14),
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(28),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 340,
        childAspectRatio: 1.75,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _saves.length,
      itemBuilder: (_, i) => _SaveCard(
        save: _saves[i],
        onTap: () => _openSave(_saves[i]),
        onDelete: () => _deleteSave(_saves[i]),
      ),
    );
  }
}

// ── Save card ────────────────────────────────────────────────────────────────

class _SaveCard extends StatelessWidget {
  final GameSave save;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _SaveCard(
      {required this.save, required this.onTap, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: DmTheme.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: DmTheme.divider),
      ),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Save name + delete ──────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Text(
                      save.name,
                      style: const TextStyle(
                        color: DmTheme.gold,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 15),
                      color: DmTheme.parchmentFaint,
                      padding: EdgeInsets.zero,
                      onPressed: onDelete,
                      tooltip: 'Delete',
                    ),
                  ),
                ],
              ),
              const Divider(color: DmTheme.divider, height: 10),
              // ── Character preview ───────────────────────────────────────
              Row(
                children: [
                  const Icon(Icons.person_outline,
                      size: 13, color: DmTheme.goldDim),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      save.characterPreview,
                      style: const TextStyle(
                          color: DmTheme.parchment, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              // ── Last played ─────────────────────────────────────────────
              Row(
                children: [
                  const Icon(Icons.schedule,
                      size: 11, color: DmTheme.parchmentFaint),
                  const SizedBox(width: 4),
                  Text(
                    save.lastPlayedDisplay,
                    style: const TextStyle(
                        color: DmTheme.parchmentFaint, fontSize: 10),
                  ),
                  const Spacer(),
                  const Icon(Icons.arrow_forward_ios,
                      size: 11, color: DmTheme.goldDim),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
