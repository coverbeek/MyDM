import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/game_save.dart';
import '../providers/game_provider.dart';
import '../theme.dart';
import '../widgets/settings_dialog.dart';
import '../widgets/campaign_notes_panel.dart';
import '../widgets/character_sheet_panel.dart';
import '../widgets/chat_panel.dart';
import '../widgets/dice_roller_panel.dart';

class GameScreen extends StatefulWidget {
  final GameSave save;
  const GameScreen({super.key, required this.save});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GameProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = GameProvider(save: widget.save);
  }

  @override
  void dispose() {
    _provider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _provider,
      child: Builder(
        builder: (ctx) => Scaffold(
          backgroundColor: DmTheme.background,
          appBar: _buildAppBar(ctx),
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Left: Character Sheet + Dice Roller ─────────────────────
              SizedBox(
                width: 310,
                child: Column(
                  children: const [
                    Expanded(child: CharacterSheetPanel()),
                    DiceRollerPanel(),
                  ],
                ),
              ),
              const VerticalDivider(
                  width: 1, thickness: 1, color: DmTheme.divider),
              // ── Centre: DM Chat ──────────────────────────────────────────
              const Expanded(child: ChatPanel()),
              const VerticalDivider(
                  width: 1, thickness: 1, color: DmTheme.divider),
              // ── Right: Campaign Notes ────────────────────────────────────
              const SizedBox(width: 280, child: CampaignNotesPanel()),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: DmTheme.panelBg,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, size: 18),
        color: DmTheme.parchmentDim,
        tooltip: 'Back to adventures',
        onPressed: () => Navigator.of(context).pop(),
      ),
      titleSpacing: 4,
      title: Row(
        children: [
          const Icon(Icons.auto_stories, color: DmTheme.gold, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.save.name,
              style: const TextStyle(
                color: DmTheme.gold,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      actions: [
        Consumer<GameProvider>(
          builder: (_, provider, _) {
            final ok = provider.isConnected;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  Icon(
                    ok ? Icons.circle : Icons.circle_outlined,
                    size: 10,
                    color: ok ? DmTheme.hpGreenLight : DmTheme.bloodRedLight,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    ok
                        ? 'Ollama · ${provider.selectedModel}'
                        : 'Ollama offline',
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          ok ? DmTheme.hpGreenLight : DmTheme.bloodRedLight,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined, size: 18),
          color: DmTheme.parchmentDim,
          tooltip: 'Settings',
          onPressed: () {
            final provider = context.read<GameProvider>();
            showDialog(
              context: context,
              builder: (_) => ChangeNotifierProvider.value(
                value: provider,
                child: const SettingsDialog(),
              ),
            );
          },
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}
