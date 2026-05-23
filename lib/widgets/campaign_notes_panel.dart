import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/adventure_log_entry.dart';
import '../providers/game_provider.dart';
import '../theme.dart';

class CampaignNotesPanel extends StatefulWidget {
  const CampaignNotesPanel({super.key});

  @override
  State<CampaignNotesPanel> createState() => _CampaignNotesPanelState();
}

class _CampaignNotesPanelState extends State<CampaignNotesPanel> {
  late TextEditingController _notesCtrl;
  final TextEditingController _directionCtrl = TextEditingController();
  final ScrollController _logScroll = ScrollController();
  Timer? _saveTimer;
  bool _worldNotesExpanded = false;

  @override
  void initState() {
    super.initState();
    _notesCtrl =
        TextEditingController(text: context.read<GameProvider>().campaignNotes);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _notesCtrl.dispose();
    _directionCtrl.dispose();
    _logScroll.dispose();
    super.dispose();
  }

  void _onNotesChanged(String val) {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), () {
      context.read<GameProvider>().updateCampaignNotes(val);
    });
  }

  void _scrollLogToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_logScroll.hasClients) {
        _logScroll.animateTo(
          _logScroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendDirection() {
    final text = _directionCtrl.text.trim();
    if (text.isEmpty) return;
    context.read<GameProvider>().addAdventureNote(text, isPlayerNote: true);
    _directionCtrl.clear();
    _scrollLogToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: DmTheme.panelBg,
      child: Consumer<GameProvider>(builder: (_, provider, _) {
        _scrollLogToBottom();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
            // ── World Notes (collapsible) ─────────────────────────────────
            _buildWorldNotesHeader(),
            if (_worldNotesExpanded) _buildWorldNotesBody(),
            const Divider(height: 1, thickness: 1, color: DmTheme.divider),

            // ── Adventure Log ─────────────────────────────────────────────
            _buildLogHeader(provider),
            Expanded(child: _buildLogList(provider)),
            const Divider(height: 1, thickness: 1, color: DmTheme.divider),

            // ── Tell the DM ───────────────────────────────────────────────
            _buildDirectionInput(),
          ],
        );
      }),
    );
  }

  Widget _buildWorldNotesHeader() {
    return InkWell(
      onTap: () => setState(() => _worldNotesExpanded = !_worldNotesExpanded),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          children: [
            const Expanded(
                child: Text('WORLD NOTES', style: DmTheme.sectionHeader)),
            Icon(
              _worldNotesExpanded
                  ? Icons.keyboard_arrow_up
                  : Icons.keyboard_arrow_down,
              size: 16,
              color: DmTheme.parchmentDim,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorldNotesBody() {
    return SizedBox(
      height: 140,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: TextField(
          controller: _notesCtrl,
          maxLines: null,
          expands: true,
          textAlignVertical: TextAlignVertical.top,
          style: const TextStyle(
              color: DmTheme.parchment, fontSize: 11, height: 1.5),
          decoration: const InputDecoration(
            hintText:
                'World-building notes, NPCs, locations, plot hooks…\nThe DM uses these as background context.',
            alignLabelWithHint: true,
            contentPadding: EdgeInsets.all(8),
          ),
          onChanged: _onNotesChanged,
        ),
      ),
    );
  }

  Widget _buildLogHeader(GameProvider provider) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 6, 4),
      child: Row(
        children: [
          const Expanded(
              child: Text('ADVENTURE LOG', style: DmTheme.sectionHeader)),
          SizedBox(
            height: 26,
            child: TextButton.icon(
              icon: const Icon(Icons.add, size: 12),
              label: const Text('Note', style: TextStyle(fontSize: 10)),
              onPressed: () => _showAddNoteDialog(context),
              style: TextButton.styleFrom(
                foregroundColor: DmTheme.parchmentDim,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                minimumSize: const Size(0, 0),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogList(GameProvider provider) {
    final log = provider.adventureLog;
    if (log.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No entries yet.\nYour adventure story will be recorded here.',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: DmTheme.parchmentFaint, fontSize: 11, height: 1.5),
          ),
        ),
      );
    }
    return Scrollbar(
      controller: _logScroll,
      child: ListView.separated(
        controller: _logScroll,
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        itemCount: log.length,
        separatorBuilder: (context, index) => const SizedBox(height: 4),
        itemBuilder: (_, i) => _LogEntryTile(entry: log[i]),
      ),
    );
  }

  Widget _buildDirectionInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('TELL THE DM', style: DmTheme.sectionHeader),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Focus(
                  onKeyEvent: (_, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.enter &&
                        !HardwareKeyboard.instance.isShiftPressed) {
                      _sendDirection();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: TextField(
                    controller: _directionCtrl,
                    maxLines: 2,
                    minLines: 1,
                    style: const TextStyle(
                        color: DmTheme.parchment, fontSize: 11, height: 1.4),
                    decoration: const InputDecoration(
                      hintText: 'Something to incorporate next…',
                      hintStyle: TextStyle(
                          color: DmTheme.parchmentFaint, fontSize: 10),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 32,
                height: 32,
                child: IconButton(
                  icon: const Icon(Icons.arrow_forward, size: 16),
                  color: DmTheme.gold,
                  padding: EdgeInsets.zero,
                  tooltip: 'Add to log & DM context',
                  onPressed: _sendDirection,
                  style: IconButton.styleFrom(
                    backgroundColor: DmTheme.cardBg,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showAddNoteDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        title: const Text('Add Adventure Note',
            style: TextStyle(color: DmTheme.gold, fontSize: 14)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          style: const TextStyle(color: DmTheme.parchment, fontSize: 12),
          decoration: const InputDecoration(
            hintText: 'e.g. "Defeated the goblin chief, found a cursed ring"',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Add')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty && context.mounted) {
      context.read<GameProvider>().addAdventureNote(ctrl.text);
      _scrollLogToBottom();
    }
    ctrl.dispose();
  }
}

// ── Log entry tile ─────────────────────────────────────────────────────────────

class _LogEntryTile extends StatelessWidget {
  final AdventureLogEntry entry;
  const _LogEntryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final h = entry.timestamp.hour.toString().padLeft(2, '0');
    final m = entry.timestamp.minute.toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: entry.isPlayerNote
            ? const Color(0xFF1A1500)
            : DmTheme.cardBg,
        borderRadius: BorderRadius.circular(4),
        border: entry.isPlayerNote
            ? Border.all(color: DmTheme.goldDim, width: 0.5)
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$h:$m',
            style: const TextStyle(
                color: DmTheme.goldDim, fontSize: 9, letterSpacing: 0.5),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              entry.isPlayerNote ? '▶ ${entry.text}' : entry.text,
              style: TextStyle(
                color: entry.isPlayerNote ? DmTheme.gold : DmTheme.parchmentDim,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

