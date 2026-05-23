import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/chat_message.dart';
import '../providers/game_provider.dart';
import '../theme.dart';

class ChatPanel extends StatefulWidget {
  const ChatPanel({super.key});

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final _scrollController = ScrollController();
  final _textController = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _scrollController.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    _focusNode.requestFocus();
    await context.read<GameProvider>().sendMessage(text);
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(builder: (_, provider, _) {
      _scrollToBottom();
      return Column(
        children: [
          // ── Message list ──────────────────────────────────────────────────
          Expanded(
            child: provider.messages.isEmpty
                ? _buildWelcome()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: provider.messages.length,
                    itemBuilder: (_, i) =>
                        _MessageBubble(message: provider.messages[i]),
                  ),
          ),
          // ── Input ─────────────────────────────────────────────────────────
          _buildInput(provider),
        ],
      );
    });
  }

  Widget _buildWelcome() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_stories, color: DmTheme.goldDim, size: 56),
          const SizedBox(height: 16),
          const Text(
            'Your adventure awaits.',
            style: TextStyle(
                color: DmTheme.gold, fontSize: 18, letterSpacing: 1),
          ),
          const SizedBox(height: 8),
          Text(
            'Fill in your character sheet, add campaign ideas,\nthen say "Begin the adventure!" to start.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: DmTheme.parchmentDim, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildInput(GameProvider provider) {
    return Container(
      decoration: const BoxDecoration(
        color: DmTheme.panelBg,
        border: Border(top: BorderSide(color: DmTheme.divider)),
      ),
      padding: const EdgeInsets.all(10),
      child: Row(
        children: [
          Expanded(
            child: Focus(
              onKeyEvent: (_, event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.enter &&
                    !HardwareKeyboard.instance.isShiftPressed) {
                  _send();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: TextField(
                controller: _textController,
                focusNode: _focusNode,
                maxLines: null,
                minLines: 1,
                enabled: !provider.isGenerating,
                style: const TextStyle(color: DmTheme.parchment, fontSize: 13),
                decoration: const InputDecoration(
                  hintText: 'Speak to your DM… (Enter to send, Shift+Enter for newline)',
                  hintStyle: TextStyle(color: DmTheme.parchmentFaint, fontSize: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _SendButton(
            loading: provider.isGenerating,
            onPressed: _send,
          ),
        ],
      ),
    );
  }
}

// ── Message bubble ─────────────────────────────────────────────────────────────

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  const _MessageBubble({required this.message});

  bool get isDm => message.role == MessageRole.assistant;

  @override
  Widget build(BuildContext context) {
    // ── Session-resume divider ────────────────────────────────────────────────
    if (message.role == MessageRole.system) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: const [
            Expanded(child: Divider(color: DmTheme.divider)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                '— session resumed —',
                style: TextStyle(
                  color: DmTheme.parchmentFaint,
                  fontSize: 10,
                  letterSpacing: 1,
                ),
              ),
            ),
            Expanded(child: Divider(color: DmTheme.divider)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment:
            isDm ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: [
          if (isDm) ...[
            _avatar(),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isDm ? DmTheme.cardBg : DmTheme.inputBg,
                border: Border.all(
                  color: isDm ? DmTheme.goldDim : DmTheme.border,
                  width: 0.5,
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(isDm ? 2 : 8),
                  topRight: Radius.circular(isDm ? 8 : 2),
                  bottomLeft: const Radius.circular(8),
                  bottomRight: const Radius.circular(8),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isDm)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text('DM',
                          style: TextStyle(
                              color: DmTheme.gold,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1)),
                    ),
                  message.isStreaming && message.content.isEmpty
                      ? const _TypingIndicator()
                      : SelectableText(
                          message.content,
                          style: TextStyle(
                            color: isDm
                                ? DmTheme.parchment
                                : DmTheme.parchmentDim,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                  if (message.isStreaming && message.content.isNotEmpty)
                    const _Cursor(),
                ],
              ),
            ),
          ),
          if (!isDm) ...[
            const SizedBox(width: 8),
            _playerAvatar(),
          ],
        ],
      ),
    );
  }

  Widget _avatar() => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: DmTheme.bloodRed,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: DmTheme.gold, width: 0.5),
        ),
        child: const Icon(Icons.auto_stories, size: 16, color: DmTheme.goldLight),
      );

  Widget _playerAvatar() => Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: DmTheme.cardBg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: DmTheme.border, width: 0.5),
        ),
        child: const Icon(Icons.person, size: 16, color: DmTheme.parchmentDim),
      );
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _ctrl,
      child: const Text('▌',
          style: TextStyle(color: DmTheme.gold, fontSize: 16)),
    );
  }
}

class _Cursor extends StatefulWidget {
  const _Cursor();

  @override
  State<_Cursor> createState() => _CursorState();
}

class _CursorState extends State<_Cursor>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _ctrl,
      child: const Text('▌',
          style: TextStyle(color: DmTheme.gold, fontSize: 13)),
    );
  }
}

class _SendButton extends StatelessWidget {
  final bool loading;
  final VoidCallback onPressed;
  const _SendButton({required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: loading
          ? const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: DmTheme.gold),
            )
          : IconButton(
              icon: const Icon(Icons.send_rounded),
              color: DmTheme.gold,
              iconSize: 20,
              onPressed: onPressed,
              tooltip: 'Send (Enter)',
            ),
    );
  }
}
