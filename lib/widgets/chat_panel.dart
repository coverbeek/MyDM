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
  // Key placed on the last user message so we can measure its position.
  final _lastUserMsgKey = GlobalKey();

  @override
  void dispose() {
    _scrollController.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Auto-scrolls during streaming. Scrolls to the bottom until the last
  /// user message reaches the top of the viewport, then stops.
  void _autoScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final pos = _scrollController.position;
      final maxScroll = pos.maxScrollExtent;

      double target = maxScroll; // default: scroll to bottom

      // Locate the last user message via its GlobalKey.
      final ctx = _lastUserMsgKey.currentContext;
      if (ctx != null) {
        final msgBox = ctx.findRenderObject() as RenderBox?;
        if (msgBox != null && msgBox.hasSize) {
          try {
            // Find the enclosing Scrollable's render box (the visible viewport).
            final scrollable = Scrollable.of(ctx);
            final viewportBox =
                scrollable.context.findRenderObject() as RenderBox?;
            if (viewportBox != null) {
              // dy = distance from viewport top to message top (in viewport coords).
              final dy = msgBox
                  .localToGlobal(Offset.zero, ancestor: viewportBox)
                  .dy;
              // Scroll content offset of the message top.
              final msgTopInContent = pos.pixels + dy;
              // We want the message top at viewport top (dy == 0).
              // Add a small breathing-room offset so the message isn't flush.
              target = (msgTopInContent - 8).clamp(0.0, maxScroll);
            }
          } catch (_) {}
        }
      }

      // Never scroll backward; stop once we've reached the target.
      if (pos.pixels >= target) return;

      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    _textController.clear();
    _focusNode.requestFocus();
    await context.read<GameProvider>().sendMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(builder: (_, provider, _) {
      // Auto-scroll only while the AI is generating a response.
      if (provider.isGenerating) _autoScroll();
      // Compute index of the last user message once per build.
      final messages = provider.messages;
      int lastUserIdx = -1;
      for (int i = messages.length - 1; i >= 0; i--) {
        if (messages[i].role == MessageRole.user) {
          lastUserIdx = i;
          break;
        }
      }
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
                    itemBuilder: (_, i) => _MessageBubble(
                      key: i == lastUserIdx ? _lastUserMsgKey : null,
                      message: messages[i],
                    ),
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
  const _MessageBubble({super.key, required this.message});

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
