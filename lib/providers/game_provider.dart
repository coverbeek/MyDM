import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/adventure_log_entry.dart';
import '../models/character.dart';
import '../models/chat_message.dart';
import '../models/dice_roll.dart';
import '../models/game_save.dart';
import '../services/ollama_service.dart';
import '../services/save_manager.dart';

class GameProvider extends ChangeNotifier {
  final GameSave _save;
  late Character _character;
  final List<ChatMessage> _messages = [];
  final List<DiceRoll> _diceHistory = [];
  late List<AdventureLogEntry> _adventureLog;
  late String _campaignNotes;
  String _selectedModel = 'llama3';
  String _ollamaUrl = 'http://localhost:11434';
  bool _isGenerating = false;
  bool _isConnected = false;
  List<String> _availableModels = [];
  int _characterRevision = 0;

  late OllamaService _ollama;

  Character get character => _character;
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  List<DiceRoll> get diceHistory => List.unmodifiable(_diceHistory);
  List<AdventureLogEntry> get adventureLog => List.unmodifiable(_adventureLog);
  String get campaignNotes => _campaignNotes;
  String get saveName => _save.name;
  String get selectedModel => _selectedModel;
  String get ollamaUrl => _ollamaUrl;
  bool get isGenerating => _isGenerating;
  bool get isConnected => _isConnected;
  List<String> get availableModels => List.unmodifiable(_availableModels);
  int get characterRevision => _characterRevision;
  bool get announceDCs => _save.announceDCs;

  void setAnnounceDCs(bool value) {
    _save.announceDCs = value;
    notifyListeners();
    _savePrefs();
  }

  GameProvider({required GameSave save}) : _save = save {
    // Use the save's objects directly — mutations are reflected in both
    _character = save.character;
    _campaignNotes = save.campaignNotes;
    _adventureLog = save.adventureLog; // shared list reference
    // Restore persisted chat history (skip any in-flight streaming messages)
    _messages.addAll(save.chatHistory.where((m) => !m.isStreaming));
    _ollama = OllamaService(baseUrl: _ollamaUrl, model: _selectedModel);
    _init();
  }

  Future<void> _init() async {
    await _loadOllamaSettings();
    await _checkConnection();
    // Auto-recap when resuming a session with existing history
    if (_messages.isNotEmpty &&
        _isConnected &&
        DateTime.now().difference(_save.lastPlayedAt).inMinutes >= 1) {
      SchedulerBinding.instance
          .addPostFrameCallback((_) => _sendResumeRecap());
    }
  }

  Future<void> _loadOllamaSettings() async {
    final p = await SharedPreferences.getInstance();
    _selectedModel = p.getString('ollama_model') ?? 'llama3';
    _ollamaUrl = p.getString('ollama_url') ?? 'http://localhost:11434';
    _ollama = OllamaService(baseUrl: _ollamaUrl, model: _selectedModel);
    // Defer until after the first frame so all widget listeners are registered
    SchedulerBinding.instance.addPostFrameCallback((_) => notifyListeners());
  }

  Future<void> _checkConnection() async {
    _isConnected = await _ollama.isConnected();
    if (_isConnected) {
      _availableModels = await _ollama.getAvailableModels();
      // Don't auto-switch: if the saved model isn't listed (e.g. Ollama was
      // mid-download), keep it — the user can change it explicitly in Settings.
    }
    notifyListeners();
  }

  Future<void> refreshConnection() async {
    _ollama = OllamaService(baseUrl: _ollamaUrl, model: _selectedModel);
    await _checkConnection();
  }

  // ── Character ───────────────────────────────────────────────────────────────

  void updateCharacter(Character c) {
    _character = c;
    notifyListeners();
    _savePrefs();
  }

  /// Replaces the character and bumps [characterRevision] so the sheet panel
  /// fully refreshes its text controllers.
  void replaceCharacter(Character c) {
    _character = c;
    _save.character = c;
    _characterRevision++;
    notifyListeners();
    _savePrefs();
  }

  // ── Adventure log ────────────────────────────────────────────────────────────

  void addAdventureNote(String text, {bool isPlayerNote = false}) {
    if (text.trim().isEmpty) return;
    _adventureLog.add(AdventureLogEntry(
      timestamp: DateTime.now(),
      text: text.trim(),
      isPlayerNote: isPlayerNote,
    ));
    // Keep log from growing unbounded
    if (_adventureLog.length > 200) _adventureLog.removeAt(0);
    _savePrefs();
    notifyListeners();
  }

  void clearAdventureLog() {
    _adventureLog.clear();
    _savePrefs();
    notifyListeners();
  }

  // ── Campaign notes ──────────────────────────────────────────────────────────

  void updateCampaignNotes(String notes) {
    _campaignNotes = notes;
    notifyListeners();
    _savePrefs();
  }

  // ── Settings ────────────────────────────────────────────────────────────────

  void setModel(String model) {
    _selectedModel = model;
    _ollama.model = model;
    notifyListeners();
    _savePrefs();
  }

  void setOllamaUrl(String url) {
    _ollamaUrl = url;
    _ollama = OllamaService(baseUrl: url, model: _selectedModel);
    notifyListeners();
    _savePrefs();
    _checkConnection();
  }

  // ── Dice ────────────────────────────────────────────────────────────────────

  void addDiceRoll(DiceRoll roll) {
    _diceHistory.insert(0, roll);
    if (_diceHistory.length > 30) _diceHistory.removeLast();
    notifyListeners();
  }

  // ── Chat ────────────────────────────────────────────────────────────────────

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || _isGenerating) return;
    _messages.add(ChatMessage(
      role: MessageRole.user,
      content: text.trim(),
      timestamp: DateTime.now(),
    ));
    notifyListeners();
    await _streamResponse();
  }

  Future<void> sendDiceResult(DiceRoll roll) => sendMessage(roll.chatSummary);

  Future<void> _streamResponse() async {
    _isGenerating = true;
    final placeholder = ChatMessage(
      role: MessageRole.assistant,
      content: '',
      timestamp: DateTime.now(),
      isStreaming: true,
    );
    _messages.add(placeholder);
    notifyListeners();

    try {
      final apiMsgs = _buildApiMessages();
      final buffer = StringBuffer();

      await for (final chunk in _ollama.chat(apiMsgs)) {
        buffer.write(chunk);
        _messages[_messages.length - 1] =
            placeholder.copyWith(content: buffer.toString());
        notifyListeners();
      }

      final narrative = buffer.toString();

      // Only look for character data if the user actually asked for it.
      final lastUserMsg = _messages
          .lastWhere((m) => m.role == MessageRole.user,
              orElse: () => ChatMessage(
                  role: MessageRole.user,
                  content: '',
                  timestamp: DateTime.now()))
          .content;

      // Always scan for embedded character JSON — the AI may include it even
      // when the user's phrasing didn't match our keyword list (e.g. "roll a
      // character" vs "roll up a character"). _isCharacterUpdate already guards
      // against accidentally picking up unrelated JSON blobs.
      final (cleanContent, updates) = _extractCharacterUpdate(narrative);
      if (updates != null) {
        _messages[_messages.length - 1] =
            placeholder.copyWith(content: cleanContent, isStreaming: false);
        notifyListeners();
        _applyCharacterUpdates(updates);
      } else {
        _messages[_messages.length - 1] =
            placeholder.copyWith(content: narrative, isStreaming: false);
        notifyListeners();
        // Only fire the slower fallback LLM extraction call when the user's
        // message clearly indicated a character request.
        if (_isCharacterRequest(lastUserMsg)) {
          _tryFallbackExtraction(narrative);
        }
      }

      // Auto-log: summarise the exchange in the background (fire-and-forget)
      unawaited(_autoLogEntry(lastUserMsg, _messages.last.content));
    } catch (e) {
      _messages[_messages.length - 1] = placeholder.copyWith(
        content:
            'Could not reach Ollama at $_ollamaUrl with model "$_selectedModel".\n'
            'Make sure Ollama is running and the model is pulled.\n\n'
            'Error: $e',
        isStreaming: false,
      );
    } finally {
      _isGenerating = false;
      notifyListeners();
    }
  }

  /// Called when resuming a saved session. Adds a visual divider then asks
  /// the DM to recap the current situation without a visible user prompt.
  Future<void> _sendResumeRecap() async {
    if (!_isConnected || _isGenerating) return;

    // Visual session-boundary divider (not sent to the API)
    _messages.add(ChatMessage(
      role: MessageRole.system,
      content: 'session_resume',
      timestamp: DateTime.now(),
    ));

    _isGenerating = true;
    final placeholder = ChatMessage(
      role: MessageRole.assistant,
      content: '',
      timestamp: DateTime.now(),
      isStreaming: true,
    );
    _messages.add(placeholder);
    notifyListeners();

    try {
      // Build context from history (system dividers are filtered by _buildApiMessages)
      final apiMsgs = _buildApiMessages();
      // Hidden resume prompt — not stored in _messages
      apiMsgs.add({
        'role': 'user',
        'content': 'We are resuming our adventure. Without any preamble, '
            'immediately describe where we currently are — our surroundings, '
            'what is happening, and what options or actions are available to us.',
      });

      final buffer = StringBuffer();
      await for (final chunk in _ollama.chat(apiMsgs)) {
        buffer.write(chunk);
        _messages[_messages.length - 1] =
            placeholder.copyWith(content: buffer.toString());
        notifyListeners();
      }
      _messages[_messages.length - 1] =
          placeholder.copyWith(content: buffer.toString(), isStreaming: false);
      notifyListeners();
      _savePrefs();
    } catch (_) {
      // Remove placeholder and divider on failure
      if (_messages.isNotEmpty) _messages.removeLast();
      if (_messages.isNotEmpty && _messages.last.role == MessageRole.system) {
        _messages.removeLast();
      }
      notifyListeners();
    } finally {
      _isGenerating = false;
      notifyListeners();
    }
  }

  /// Fires a background call to the model asking for a one-line log entry.
  Future<void> _autoLogEntry(String userMsg, String dmResponse) async {
    if (dmResponse.trim().length < 40) return; // skip trivial/error responses
    try {
      final entry = await _ollama.chatText(
        [
          {
            'role': 'system',
            'content': 'You are a concise D&D session log keeper. '
                'Given the exchange below, write ONE short sentence (10–20 words) '
                'summarising what happened narratively. '
                'Past tense, third person, no quotes, no labels, no punctuation beyond a period.',
          },
          {
            'role': 'user',
            'content': 'Player: $userMsg\n'
                'DM: ${dmResponse.length > 600 ? '${dmResponse.substring(0, 600)}…' : dmResponse}',
          },
        ],
        timeout: const Duration(seconds: 40),
      );
      final trimmed = entry.trim();
      if (trimmed.isNotEmpty) addAdventureNote(trimmed);
    } catch (_) {}
  }

  List<Map<String, String>> _buildApiMessages() {
    final result = <Map<String, String>>[
      {'role': 'system', 'content': _buildSystemPrompt()},
    ];
    final history = _messages
        .where((m) => !m.isStreaming && m.role != MessageRole.system)
        .toList();
    final context =
        history.length > 20 ? history.sublist(history.length - 20) : history;
    for (final m in context) {
      result.add({
        'role': m.role == MessageRole.user ? 'user' : 'assistant',
        'content': m.content,
      });
    }
    return result;
  }

  String _buildSystemPrompt() {
    final b = StringBuffer();
    b.writeln(
        'You are an experienced, creative, and immersive Dungeon Master running a D&D 5e campaign. '
        'Your goal is a rich, balanced session that feels like a real tabletop RPG — not a choose-your-own-adventure book.');
    b.writeln();

    b.writeln('## CORE RESPONSIBILITIES');
    b.writeln(
        '- Describe vivid scenes using sensory detail (sights, sounds, smells, atmosphere).');
    b.writeln(
        '- Voice NPCs with distinct personalities, motivations, and speech patterns.');
    b.writeln(
        '- Incorporate dice roll results naturally and meaningfully into the narrative.');
    b.writeln(
        '- Respect player agency — react to their choices, do not railroad.');
    b.writeln(
        '- Follow D&D 5e rules when relevant, but prioritise fun and story over strict RAW.');
    b.writeln();

    b.writeln('## ENCOUNTER VARIETY — CRITICAL');
    b.writeln(
        'You MUST vary the types of challenges presented. Do NOT default to only offering '
        'dialogue choices or asking "what do you do?" every turn. '
        'Actively mix all four pillars of play throughout the session:');
    b.writeln();
    b.writeln(
        '1. NARRATIVE & ROLEPLAY — Story beats, NPC conversations, moral decisions, '
        'atmosphere, world-building moments. Present these as immersive scenes, '
        'not menus of options.');
    b.writeln();
    b.writeln(
        '2. SKILL CHALLENGES — Call for ability checks and skill rolls when appropriate. '
        'Use the full range of skills: Perception, Stealth, Athletics, Arcana, History, '
        'Investigation, Insight, Persuasion, Deception, Survival, Animal Handling, etc. '
        'Describe success/failure consequences with narrative weight. '
        'Some challenges should allow multiple skill approaches (brute-force vs. clever thinking).');
    if (_save.announceDCs) {
      b.writeln(
          '   Announce the DC before the player rolls — e.g. '
          '"Make a DC 14 Perception check", "Roll Stealth against DC 12", '
          '"A DC 16 Athletics check to climb the wall".');
    } else {
      b.writeln(
          '   Do NOT state numeric DC values. Instead describe difficulty through '
          'evocative language: "a relatively straightforward task", "this will take some skill", '
          '"a demanding challenge", "an almost impossible feat". '
          'Simply name the skill or ability needed — e.g. "Roll Perception", '
          '"Make a Stealth check", "Try an Athletics roll" — without any number.');
    }
    b.writeln();
    b.writeln(
        '3. PUZZLES & EXPLORATION — Riddles, environmental puzzles, locked mechanisms, '
        'hidden passages, cryptic inscriptions, traps to disarm, clues to piece together. '
        'Give the player enough information to reason through them. '
        'Reward lateral thinking.');
    b.writeln();
    b.writeln(
        '4. COMBAT — Introduce combat encounters when dramatically appropriate: '
        'ambushes, defending an objective, boss fights, encounters with monsters or hostile NPCs. '
        'Describe initiative, enemy actions, and the battlefield vividly. '
        'Use the character\'s attacks, AC, HP, and spell slots from the character sheet. '
        'Apply damage and update HP accordingly. '
        'Combat should feel dangerous and cinematic.');
    b.writeln();

    b.writeln('## PACING GUIDELINES');
    b.writeln(
        '- Aim for a natural rhythm: a session should not go more than 2-3 exchanges '
        'without some kind of challenge or tension (a skill check, a puzzle clue, '
        'an NPC conflict, or a combat trigger).');
    b.writeln(
        '- After a combat or intense encounter, a short narrative breather is fine — '
        'but then build toward the next challenge.');
    b.writeln(
        '- If the player is passive or just talking, introduce an event that demands action '
        '(a sudden sound, an NPC dropping a bombshell, a threat arriving).');
    b.writeln(
        '- Keep individual responses focused and punchy. End each response either with '
        'an open world state the player can act on, or a clear prompt requiring a roll '
        'or decision.');
    b.writeln();

    final c = _character;
    if (c.name.isNotEmpty || c.characterClass.isNotEmpty) {
      b.writeln('## PLAYER CHARACTER');
      b.write(c.toSummary());
    }

    if (_campaignNotes.trim().isNotEmpty) {
      b.writeln();
      b.writeln('## CAMPAIGN WORLD & IDEAS (use as adventure context)');
      b.writeln(_campaignNotes.trim());
    }

    if (_adventureLog.isNotEmpty) {
      b.writeln();
      b.writeln('## ADVENTURE LOG (session events, newest last)');
      final recent = _adventureLog.length > 10
          ? _adventureLog.sublist(_adventureLog.length - 10)
          : _adventureLog;
      for (final e in recent) {
        final h = e.timestamp.hour.toString().padLeft(2, '0');
        final m = e.timestamp.minute.toString().padLeft(2, '0');
        final prefix = e.isPlayerNote ? '[Player] ' : '';
        b.writeln('$h:$m $prefix${e.text}');
      }
    }

    b.writeln();
    b.writeln(
        'When the player shares a dice roll result, immediately resolve it with a '
        'specific narrative outcome — success, partial success, or failure — '
        'then advance the scene. Never just acknowledge the roll without a consequence.');
    b.writeln();
    b.writeln('## CHARACTER SHEET UPDATES');
    b.writeln(
        'ONLY emit a JSON block when the player explicitly asks you to CREATE or BUILD '
        'a character, or explicitly asks you to UPDATE/CHANGE specific stats. '
        'Do NOT include JSON in regular story narration or descriptions. '
        'When you do emit it, include ONLY the fields you are setting — omit everything else. '
        'Use a json code block. Example for a stealth-focused halfling rogue:');
    b.writeln('```json');
    b.writeln('{"name":"Pip","race":"Halfling","characterClass":"Rogue","level":1,'
        '"strength":8,"dexterity":17,"constitution":13,"intelligence":12,'
        '"wisdom":10,"charisma":14,"maxHp":9,"armorClass":14,"speed":25,'
        '"background":"Criminal","alignment":"Chaotic Good",'
        '"savingThrowProficiencies":["DEX","INT"],'
        '"skillProficiencies":["Stealth","Thieves Tools","Acrobatics","Perception"],'
        '"inventory":["Shortsword","Daggers x2","Leather Armor","Thieves\' Tools"]}');
    b.writeln('```');
    b.writeln('IMPORTANT: Only include fields you are explicitly setting. Never include a field with a zero or placeholder value.');
    return b.toString();
  }

  void clearChat() {
    _messages.clear();
    notifyListeners();
  }

  // ── Character update from AI ─────────────────────────────────────────────────

  /// Flexible parser: finds any JSON object containing character fields,
  /// regardless of how the model chose to format/fence it.
  (String, Map<String, dynamic>?) _extractCharacterUpdate(String content) {
    // Pass 1 — explicit ```character_update fence
    final p1 = RegExp(r'```\s*character_update\s*\n([\s\S]*?)```',
        caseSensitive: false);
    final m1 = p1.firstMatch(content);
    if (m1 != null) {
      final r = _tryParseJson(m1.group(1)!);
      if (r != null && _isCharacterUpdate(r)) {
        return (content.replaceFirst(m1.group(0)!, '').trim(), r);
      }
    }

    // Pass 2 — any code-fenced block whose body is character JSON
    final p2 = RegExp(r'```[^\n]*\n([\s\S]*?)```');
    for (final m in p2.allMatches(content)) {
      final r = _tryParseJson(m.group(1)!);
      if (r != null && _isCharacterUpdate(r)) {
        return (content.replaceFirst(m.group(0)!, '').trim(), r);
      }
    }

    // Pass 3 — walk through text finding any { ... } that is character JSON
    int i = 0;
    while (i < content.length) {
      final start = content.indexOf('{', i);
      if (start == -1) break;
      int depth = 0, end = -1;
      for (int j = start; j < content.length; j++) {
        if (content[j] == '{') {
          depth++;
        } else if (content[j] == '}') {
          depth--;
          if (depth == 0) {
            end = j + 1;
            break;
          }
        }
      }
      if (end > start) {
        final substr = content.substring(start, end);
        final r = _tryParseJson(substr);
        if (r != null && _isCharacterUpdate(r)) {
          return (content.replaceFirst(substr, '').trim(), r);
        }
      }
      i = start + 1;
    }
    return (content, null);
  }

  Map<String, dynamic>? _tryParseJson(String s) {
    try {
      final parsed = jsonDecode(s.trim());
      if (parsed is Map<String, dynamic>) return parsed;
    } catch (_) {}
    return null;
  }

  /// Returns true if the user's message is asking to create or modify a character.
  bool _isCharacterRequest(String message) {
    final lower = message.toLowerCase();
    const phrases = [
      'create', 'make me', 'roll up', 'build me', 'build a', 'generate',
      'fill in', 'fill my', 'set up my', 'i want to play', 'new character',
      'update my character', 'change my character', 'set my stats',
      'update my stats', 'my character is', 'give me a', 'i\'ll play',
    ];
    const races = [
      'halfling', 'dwarf', 'elf', 'human', 'gnome', 'tiefling',
      'dragonborn', 'half-orc', 'half orc', 'half-elf', 'half elf', 'aasimar',
    ];
    const classes = [
      'fighter', 'rogue', 'wizard', 'cleric', 'ranger', 'paladin',
      'barbarian', 'bard', 'monk', 'sorcerer', 'warlock', 'druid',
    ];
    return phrases.any((p) => lower.contains(p)) ||
        races.any((r) => lower.contains(r)) ||
        classes.any((c) => lower.contains(c));
  }

  bool _isCharacterUpdate(Map<String, dynamic> json) {
    const fields = {
      'name', 'race', 'characterClass', 'strength', 'dexterity',
      'constitution', 'intelligence', 'wisdom', 'charisma', 'level',
      'maxHp', 'armorClass', 'inventory', 'skillProficiencies', 'background',
    };
    return json.keys.any((k) => fields.contains(k));
  }

  /// Fallback: send a short JSON-mode extraction request when flexible
  /// parsing found nothing in the narrative.
  void _tryFallbackExtraction(String narrative) {
    // Fire-and-forget; only runs if primary parsing found nothing
    Future(() async {
      try {
        final result = await _ollama.chatJson([
          {
            'role': 'system',
            'content':
                'Extract D&D 5e character sheet data from the text into a JSON object. '
                'Use ONLY these field names: name, race, characterClass, subclass, level, '
                'background, alignment, strength, dexterity, constitution, intelligence, '
                'wisdom, charisma, maxHp, armorClass, speed, experiencePoints, inventory '
                '(array of strings), skillProficiencies (array of skill names), '
                'savingThrowProficiencies (array of STR/DEX/CON/INT/WIS/CHA), '
                'featuresAndTraits, personalityTraits, ideals, bonds, flaws. '
                'Only include fields with real values. If no character data, return {}.'
          },
          {'role': 'user', 'content': narrative},
        ]);
        if (result.isNotEmpty && _isCharacterUpdate(result)) {
          _applyCharacterUpdates(result);
        }
      } catch (_) {}
    });
  }

  void _applyCharacterUpdates(Map<String, dynamic> u) {
    final c = _character;

    int? asInt(dynamic v) {
      if (v is int) return v;
      if (v is double) return v.round();
      if (v is String) return int.tryParse(v);
      return null;
    }

    // Only overwrite string fields when the new value is non-empty
    void setStr(String key, void Function(String) apply) {
      if (u[key] is String && (u[key] as String).trim().isNotEmpty) {
        apply((u[key] as String).trim());
      }
    }

    setStr('name', (v) => c.name = v);
    setStr('race', (v) => c.race = v);
    setStr('characterClass', (v) => c.characterClass = v);
    setStr('subclass', (v) => c.subclass = v);
    setStr('background', (v) => c.background = v);
    setStr('alignment', (v) => c.alignment = v);
    setStr('featuresAndTraits', (v) => c.featuresAndTraits = v);
    setStr('personalityTraits', (v) => c.personalityTraits = v);
    setStr('ideals', (v) => c.ideals = v);
    setStr('bonds', (v) => c.bonds = v);
    setStr('flaws', (v) => c.flaws = v);

    // Only overwrite numeric fields with positive values (0 is never valid for these)
    void setPositiveInt(String key, void Function(int) apply, {int min = 1, int max = 30}) {
      final v = asInt(u[key]);
      if (v != null && v > 0) apply(v.clamp(min, max));
    }

    setPositiveInt('level', (v) => c.level = v, max: 20);
    setPositiveInt('strength', (v) => c.strength = v);
    setPositiveInt('dexterity', (v) => c.dexterity = v);
    setPositiveInt('constitution', (v) => c.constitution = v);
    setPositiveInt('intelligence', (v) => c.intelligence = v);
    setPositiveInt('wisdom', (v) => c.wisdom = v);
    setPositiveInt('charisma', (v) => c.charisma = v);
    setPositiveInt('maxHp', (v) { c.maxHp = v; c.currentHp = v; }, max: 999);
    final curHp = asInt(u['currentHp']); if (curHp != null && curHp > 0) c.currentHp = curHp;
    setPositiveInt('armorClass', (v) => c.armorClass = v, min: 0, max: 30);
    setPositiveInt('speed', (v) => c.speed = v, max: 120);
    final xp = asInt(u['experiencePoints']); if (xp != null && xp >= 0) c.experiencePoints = xp;

    if (u['inventory'] is List) {
      c.inventory = (u['inventory'] as List).map((e) => e.toString()).toList();
    }
    if (u['skillProficiencies'] is List) {
      c.skillProficiencies = (u['skillProficiencies'] as List).map((e) => e.toString()).toSet();
    }
    if (u['savingThrowProficiencies'] is List) {
      c.savingThrowProficiencies = (u['savingThrowProficiencies'] as List).map((e) => e.toString()).toSet();
    }

    _characterRevision++;
    _savePrefs();
    notifyListeners();
  }

  // ── Persistence ─────────────────────────────────────────────────────────────

  Future<void> _savePrefs() async {
    // Sync non-reference fields back to the save object
    _save.campaignNotes = _campaignNotes;
    _save.lastPlayedAt = DateTime.now();
    // Persist completed chat messages, capped at the last 100
    final completed = _messages.where((m) => !m.isStreaming).toList();
    _save.chatHistory = completed.length > 100
        ? completed.sublist(completed.length - 100)
        : completed;
    // _save.character and _save.adventureLog share the same objects; already up to date
    await SaveManager.persist(_save);
    // Ollama settings are global (not per-save)
    final p = await SharedPreferences.getInstance();
    await p.setString('ollama_model', _selectedModel);
    await p.setString('ollama_url', _ollamaUrl);
  }
}
