import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';
import '../theme.dart';

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key});

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late TextEditingController _urlCtrl;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _urlCtrl = TextEditingController(
          text: context.read<GameProvider>().ollamaUrl);
      _initialized = true;
    }
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: DmTheme.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: DmTheme.divider),
      ),
      child: SizedBox(
        width: 380,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 560),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              // ── Title ───────────────────────────────────────────────────
              const Row(
                children: [
                  Icon(Icons.settings, color: DmTheme.gold, size: 18),
                  SizedBox(width: 8),
                  Text('Settings', style: DmTheme.sectionHeader),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: DmTheme.divider, height: 1),
              const SizedBox(height: 16),

              // ── Ollama URL ───────────────────────────────────────────────
              const Text('OLLAMA', style: DmTheme.sectionHeader),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _urlCtrl,
                      style: const TextStyle(
                          color: DmTheme.parchment, fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'Server URL',
                        hintText: 'http://localhost:11434',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 32,
                    child: TextButton(
                      onPressed: () {
                        final url = _urlCtrl.text.trim();
                        if (url.isNotEmpty) {
                          context.read<GameProvider>().setOllamaUrl(url);
                        }
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: DmTheme.gold,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Text('Set', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // ── Model selector ───────────────────────────────────────────
              _ModelSelector(),
              const SizedBox(height: 10),

              // ── Connection status ────────────────────────────────────────
              _ConnectionStatus(),
              const SizedBox(height: 16),
              const Divider(color: DmTheme.divider, height: 1),
              const SizedBox(height: 12),

              // ── Gameplay options ─────────────────────────────────────────
              const Text('GAMEPLAY', style: DmTheme.sectionHeader),
              const SizedBox(height: 10),
              _AnnounceDCsToggle(),
              const SizedBox(height: 16),
              const Divider(color: DmTheme.divider, height: 1),
              const SizedBox(height: 12),

              // ── Danger zone ──────────────────────────────────────────────
              const Text('DANGER ZONE', style: DmTheme.sectionHeader),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _ClearChatButton(),
                  _ClearLogButton(),
                ],
              ),
              const SizedBox(height: 16),

              // ── Close ────────────────────────────────────────────────────
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                      foregroundColor: DmTheme.parchmentDim),
                  child: const Text('Close'),
                ),
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModelSelector extends StatelessWidget {
  const _ModelSelector();

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(builder: (_, provider, _) {
      final models = provider.availableModels;
      if (models.isEmpty) {
        return TextField(
          controller: TextEditingController(text: provider.selectedModel),
          style: const TextStyle(color: DmTheme.parchment, fontSize: 12),
          decoration: const InputDecoration(labelText: 'Model name'),
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) {
              context.read<GameProvider>().setModel(v.trim());
            }
          },
        );
      }
      final currentModel = models.contains(provider.selectedModel)
          ? provider.selectedModel
          : models.first;
      return InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Model',
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        ),
        child: DropdownButton<String>(
          value: currentModel,
          isExpanded: true,
          underline: const SizedBox.shrink(),
          dropdownColor: DmTheme.cardBg,
          style: const TextStyle(color: DmTheme.parchment, fontSize: 12),
          items:
              models.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
          onChanged: (m) {
            if (m != null) context.read<GameProvider>().setModel(m);
          },
        ),
      );
    });
  }
}

class _ConnectionStatus extends StatelessWidget {
  const _ConnectionStatus();

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(builder: (_, provider, _) {
      final ok = provider.isConnected;
      return Row(
        children: [
          Icon(
            ok ? Icons.check_circle_outline : Icons.error_outline,
            size: 14,
            color: ok ? DmTheme.hpGreenLight : DmTheme.bloodRedLight,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              ok
                  ? '${provider.availableModels.length} model(s) available'
                  : 'Cannot connect. Start Ollama and click Refresh.',
              style: TextStyle(
                fontSize: 11,
                color: ok ? DmTheme.hpGreenLight : DmTheme.bloodRedLight,
              ),
            ),
          ),
          TextButton(
            onPressed: () => provider.refreshConnection(),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: const Size(0, 0),
              foregroundColor: DmTheme.parchmentDim,
            ),
            child: const Text('Refresh', style: TextStyle(fontSize: 11)),
          ),
        ],
      );
    });
  }
}

class _ClearChatButton extends StatelessWidget {
  const _ClearChatButton();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.chat_bubble_outline, size: 14),
      label: const Text('Clear Chat', style: TextStyle(fontSize: 11)),
      onPressed: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: DmTheme.cardBg,
            title: const Text('Clear Chat?',
                style: TextStyle(color: DmTheme.gold, fontSize: 14)),
            content: const Text('This will delete the current conversation.',
                style: TextStyle(color: DmTheme.parchmentDim, fontSize: 12)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Clear',
                      style: TextStyle(color: DmTheme.bloodRedLight))),
            ],
          ),
        );
        if (ok == true && context.mounted) {
          context.read<GameProvider>().clearChat();
        }
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: DmTheme.parchmentDim,
        side: const BorderSide(color: DmTheme.divider),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
    );
  }
}

class _ClearLogButton extends StatelessWidget {
  const _ClearLogButton();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.history, size: 14),
      label: const Text('Clear Log', style: TextStyle(fontSize: 11)),
      onPressed: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: DmTheme.cardBg,
            title: const Text('Clear Adventure Log?',
                style: TextStyle(color: DmTheme.gold, fontSize: 14)),
            content: const Text('This will delete all adventure log entries.',
                style: TextStyle(color: DmTheme.parchmentDim, fontSize: 12)),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Clear',
                      style: TextStyle(color: DmTheme.bloodRedLight))),
            ],
          ),
        );
        if (ok == true && context.mounted) {
          context.read<GameProvider>().clearAdventureLog();
        }
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: DmTheme.parchmentDim,
        side: const BorderSide(color: DmTheme.divider),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
    );
  }
}

class _AnnounceDCsToggle extends StatelessWidget {
  const _AnnounceDCsToggle();

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(builder: (_, provider, _) {
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Announce DC values',
                    style: TextStyle(
                        color: DmTheme.parchment,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(
                  provider.announceDCs
                      ? 'DM states the DC number before each roll (e.g. "DC 14 Perception").'
                      : 'DM describes difficulty in words only — no numbers shown.',
                  style: const TextStyle(
                      color: DmTheme.parchmentFaint, fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: provider.announceDCs,
            onChanged: provider.setAnnounceDCs,
            activeColor: DmTheme.gold,
          ),
        ],
      );
    });
  }
}
