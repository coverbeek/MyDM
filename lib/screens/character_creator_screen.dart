import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/dnd_data.dart';
import '../models/character.dart';
import '../services/character_defaults.dart';
import '../theme.dart';

// ── Draft data holder ─────────────────────────────────────────────────────────

class CharacterDraft {
  // Step 0: Race
  DndRace? race;
  /// Stats chosen for the free +1 bonuses (Half-Elf, Variant Human).
  List<String> extraBonusStats = [];

  // Step 1: Class
  DndClass? charClass;

  // Step 2: Ability scores
  String abilityMethod = 'standard'; // 'standard' | 'pointbuy' | 'roll'
  /// Base scores before racial bonuses.
  Map<String, int?> assignments = {for (final s in DndData.statAbbrs) s: null};
  Map<String, int> pointBuyScores = {for (final s in DndData.statAbbrs) s: 8};
  List<int> rolledValues = [];

  // Step 3: Background
  DndBackground? background;

  // Step 4: Skills
  Set<String> skillProficiencies = {};

  // Step 5: Equipment (editable list)
  List<String> inventory = [];
  String equippedArmor = '';

  // Step 6: Details
  String name = '';
  String alignment = 'True Neutral';
  String personalityTraits = '';
  String ideals = '';
  String bonds = '';
  String flaws = '';

  /// Non-null when this draft was created from an existing character for editing.
  Character? _sourceCharacter;

  /// True when editing an existing character rather than creating a new one.
  bool get isEditing => _sourceCharacter != null;

  /// Creates a draft pre-populated from [char] for wizard-based editing.
  static CharacterDraft fromCharacter(Character char) {
    final d = CharacterDraft();
    d._sourceCharacter = char;
    d.race = DndData.races
        .cast<DndRace?>()
        .firstWhere((r) => r?.name == char.race, orElse: () => null);
    d.charClass = DndData.classes
        .cast<DndClass?>()
        .firstWhere((c) => c?.name == char.characterClass, orElse: () => null);
    d.background = DndData.backgrounds
        .cast<DndBackground?>()
        .firstWhere((b) => b?.name == char.background, orElse: () => null);
    // 'manual' mode: scores are final values, no racial bonus added in build().
    d.abilityMethod = 'manual';
    d.pointBuyScores = {
      'STR': char.strength,
      'DEX': char.dexterity,
      'CON': char.constitution,
      'INT': char.intelligence,
      'WIS': char.wisdom,
      'CHA': char.charisma,
    };
    d.skillProficiencies = Set<String>.from(char.skillProficiencies);
    d.inventory = List<String>.from(char.inventory);
    d.name = char.name;
    d.alignment = char.alignment.isNotEmpty ? char.alignment : 'True Neutral';
    d.personalityTraits = char.personalityTraits;
    d.ideals = char.ideals;
    d.bonds = char.bonds;
    d.flaws = char.flaws;
    return d;
  }

  // ── Computed ──────────────────────────────────────────────────────────────

  Map<String, int> get baseScores {
    switch (abilityMethod) {
      case 'pointbuy':
        return Map<String, int>.from(pointBuyScores);
      default:
        return {
          for (final s in DndData.statAbbrs) s: assignments[s] ?? 8,
        };
    }
  }

  Map<String, int> get finalScores {
    // 'manual' mode stores final scores directly — no racial bonus applied.
    if (abilityMethod == 'manual') return Map<String, int>.from(pointBuyScores);
    final base = baseScores;
    final bonuses = Map<String, int>.from(race?.abilityBonuses ?? {});
    for (final s in extraBonusStats) {
      bonuses[s] = (bonuses[s] ?? 0) + 1;
    }
    return {
      for (final s in DndData.statAbbrs) s: (base[s] ?? 8) + (bonuses[s] ?? 0),
    };
  }

  int get pointBuySpent => pointBuyScores.values
      .map((v) => DndData.pointBuyCost[v] ?? 0)
      .fold(0, (a, b) => a + b);

  bool get abilityScoresComplete {
    if (abilityMethod == 'pointbuy' || abilityMethod == 'manual') return true;
    return assignments.values.every((v) => v != null);
  }

  bool get skillsComplete {
    final bgSkills = background?.skillProficiencies.toSet() ?? {};
    final classCount = charClass?.skillChoices ?? 0;
    final classSkills = skillProficiencies.difference(bgSkills);
    return classSkills.length == classCount;
  }

  // ── Build character ───────────────────────────────────────────────────────

  Character build() {
    final scores = finalScores;
    final cls = charClass!;
    final bg = background!;

    int abilityMod(int score) => ((score - 10) / 2).floor();
    String signed(int n) => n >= 0 ? '+$n' : '$n';

    final conMod = abilityMod(scores['CON'] ?? 10);
    final dexMod = abilityMod(scores['DEX'] ?? 10);
    final strMod = abilityMod(scores['STR'] ?? 10);
    final wisMod = abilityMod(scores['WIS'] ?? 10);
    final chaMod = abilityMod(scores['CHA'] ?? 10);

    // HP: max hit die + CON mod
    final hp = (cls.hitDie + conMod).clamp(1, 999);

    // AC based on starting armor
    int ac;
    String armorName = '';
    switch (cls.startingArmor) {
      case 'chain mail':
        ac = 16;
        armorName = 'Chain Mail';
        break;
      case 'leather':
        ac = 11 + dexMod;
        armorName = 'Leather Armor';
        break;
      default: // 'none'
        if (cls.name == 'Barbarian') {
          ac = 10 + dexMod + conMod;
        } else if (cls.name == 'Monk') {
          ac = 10 + dexMod + wisMod;
        } else {
          ac = 10 + dexMod;
        }
    }

    // Saving throws from class
    final saveProficiencies = Set<String>.from(cls.savingThrows);

    // Combine background + class skills
    final allSkills = Set<String>.from(bg.skillProficiencies)
      ..addAll(skillProficiencies);

    // Starting inventory
    final inv = List<String>.from(inventory.isNotEmpty
        ? inventory
        : [...cls.startingEquipment, ...bg.startingEquipment]);

    final char = Character(
      name: name,
      race: race?.name ?? '',
      characterClass: cls.name,
      level: 1,
      background: bg.name,
      alignment: alignment,
      strength: scores['STR'] ?? 10,
      dexterity: scores['DEX'] ?? 10,
      constitution: scores['CON'] ?? 10,
      intelligence: scores['INT'] ?? 10,
      wisdom: scores['WIS'] ?? 10,
      charisma: scores['CHA'] ?? 10,
      maxHp: hp,
      currentHp: hp,
      armorClass: ac,
      speed: race?.speed ?? 30,
      equippedArmor: armorName,
      skillProficiencies: allSkills,
      savingThrowProficiencies: saveProficiencies,
      inventory: inv,
      personalityTraits: personalityTraits,
      ideals: ideals,
      bonds: bonds,
      flaws: flaws,
      spellcastingAbility: cls.spellcastingAbility ?? '',
    );

    CharacterDefaults.apply(char);

    // When editing, preserve transient state and any custom content.
    final src = _sourceCharacter;
    if (src != null) {
      char.level = src.level;
      char.currentHp = src.currentHp.clamp(1, char.maxHp);
      char.spellSlotsCurrent = [
        for (int i = 0; i < 9; i++)
          src.spellSlotsCurrent[i].clamp(0, char.spellSlotsMax[i]),
      ];
      if (src.attacks.isNotEmpty) char.attacks = List.from(src.attacks);
      if (src.spells.isNotEmpty) char.spells = List.from(src.spells);
      if (src.specialAbilities.isNotEmpty)
        char.specialAbilities = List.from(src.specialAbilities);
    }

    return char;
  }
}

// ── Wizard screen ─────────────────────────────────────────────────────────────

class CharacterCreatorScreen extends StatefulWidget {
  /// Pass an existing character to open the wizard in edit mode.
  final Character? character;
  const CharacterCreatorScreen({super.key, this.character});

  @override
  State<CharacterCreatorScreen> createState() => _CharacterCreatorState();
}

class _CharacterCreatorState extends State<CharacterCreatorScreen> {
  int _step = 0;
  late CharacterDraft _draft;

  bool get _isEditing => widget.character != null;

  @override
  void initState() {
    super.initState();
    _draft = widget.character != null
        ? CharacterDraft.fromCharacter(widget.character!)
        : CharacterDraft();
  }

  static const _steps = [
    'Race', 'Class', 'Ability Scores', 'Background',
    'Skills', 'Equipment', 'Details', 'Review',
  ];

  bool get _canAdvance {
    switch (_step) {
      case 0: return _draft.race != null &&
          (_draft.race!.extraBonuses == 0 ||
              _draft.extraBonusStats.length == _draft.race!.extraBonuses);
      case 1: return _draft.charClass != null;
      case 2: return _draft.abilityScoresComplete;
      case 3: return _draft.background != null;
      case 4: return _draft.skillsComplete;
      case 5: return true;
      case 6: return _draft.name.trim().isNotEmpty;
      case 7: return true;
    }
    return false;
  }

  void _next() {
    if (_step == _steps.length - 1) {
      // Finish
      Navigator.of(context).pop(_draft.build());
      return;
    }
    // Pre-populate next step when entering it
    if (_step == 3 && _draft.background != null) {
      _populateSkillsFromBackground();
    }
    if (_step == 4) {
      _populateEquipment();
    }
    setState(() => _step++);
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step--);
  }

  void _populateSkillsFromBackground() {
    _draft.skillProficiencies = Set<String>.from(
        _draft.background?.skillProficiencies ?? []);
  }

  void _populateEquipment() {
    if (_draft.inventory.isEmpty) {
      _draft.inventory = [
        ...?_draft.charClass?.startingEquipment,
        ...?_draft.background?.startingEquipment,
      ];
      _draft.equippedArmor = _draft.charClass?.startingArmor == 'chain mail'
          ? 'Chain Mail'
          : _draft.charClass?.startingArmor == 'leather'
              ? 'Leather Armor'
              : '';
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DmTheme.background,
      body: Column(children: [
        _buildHeader(),
        _buildProgressBar(),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: KeyedSubtree(
              key: ValueKey(_step),
              child: _buildStep(),
            ),
          ),
        ),
        _buildNavBar(),
      ]),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      decoration: const BoxDecoration(
        color: DmTheme.panelBg,
        border: Border(bottom: BorderSide(color: DmTheme.divider)),
      ),
      child: Row(children: [
        Icon(_isEditing ? Icons.edit : Icons.person_add,
            color: DmTheme.gold, size: 22),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_isEditing ? 'Edit Character' : 'Character Creator',
              style: const TextStyle(
                  color: DmTheme.gold,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5)),
          Text('Step ${_step + 1} of ${_steps.length} — ${_steps[_step]}',
              style: const TextStyle(
                  color: DmTheme.parchmentDim, fontSize: 11)),
        ]),
        const Spacer(),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel',
              style: TextStyle(color: DmTheme.parchmentFaint, fontSize: 12)),
        ),
      ]),
    );
  }

  Widget _buildProgressBar() {
    return Container(
      height: 4,
      color: DmTheme.divider,
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: (_step + 1) / _steps.length,
        child: Container(color: DmTheme.gold),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0: return _RaceStep(draft: _draft, onChange: () => setState(() {}));
      case 1: return _ClassStep(draft: _draft, onChange: () => setState(() {}));
      case 2: return _AbilityStep(draft: _draft, onChange: () => setState(() {}));
      case 3: return _BackgroundStep(draft: _draft, onChange: () => setState(() {}));
      case 4: return _SkillsStep(draft: _draft, onChange: () => setState(() {}));
      case 5: return _EquipmentStep(draft: _draft, onChange: () => setState(() {}));
      case 6: return _DetailsStep(draft: _draft, onChange: () => setState(() {}));
      case 7: return _ReviewStep(draft: _draft);
      default: return const SizedBox.shrink();
    }
  }

  Widget _buildNavBar() {
    final isLast = _step == _steps.length - 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: DmTheme.panelBg,
        border: Border(top: BorderSide(color: DmTheme.divider)),
      ),
      child: Row(children: [
        OutlinedButton(
          onPressed: _back,
          style: OutlinedButton.styleFrom(
            foregroundColor: DmTheme.parchmentDim,
            side: const BorderSide(color: DmTheme.border),
          ),
          child: Text(_step == 0 ? 'Cancel' : 'Back'),
        ),
        const Spacer(),
        if (!_canAdvance)
          Text(_advanceHint,
              style: const TextStyle(
                  color: DmTheme.parchmentFaint, fontSize: 11)),
        const SizedBox(width: 12),
        ElevatedButton(
          onPressed: _canAdvance ? _next : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: DmTheme.gold,
            foregroundColor: DmTheme.background,
            disabledBackgroundColor: DmTheme.divider,
            padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: Text(
              isLast
                  ? (_isEditing ? 'Save Changes' : 'Create Character')
                  : 'Next',
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }

  String get _advanceHint {
    switch (_step) {
      case 0:
        if (_draft.race == null) return 'Choose a race';
        return 'Choose ${_draft.race!.extraBonuses - _draft.extraBonusStats.length} more bonus stat(s)';
      case 1: return 'Choose a class';
      case 2: return 'Assign all ability scores';
      case 3: return 'Choose a background';
      case 4:
        final bg = _draft.background?.skillProficiencies.toSet() ?? {};
        final chosen = _draft.skillProficiencies.difference(bg).length;
        final need = _draft.charClass?.skillChoices ?? 0;
        return 'Choose ${need - chosen} more skill(s)';
      case 6: return 'Enter a character name';
      default: return '';
    }
  }
}

// ── Step widgets ──────────────────────────────────────────────────────────────

// ── Step 0: Race ──────────────────────────────────────────────────────────────

class _RaceStep extends StatelessWidget {
  final CharacterDraft draft;
  final VoidCallback onChange;
  const _RaceStep({required this.draft, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: DndData.races.length,
          itemBuilder: (_, i) {
            final race = DndData.races[i];
            final selected = draft.race == race;
            return _WizardCard(
              selected: selected,
              onTap: () {
                draft.race = race;
                draft.extraBonusStats = [];
                onChange();
              },
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Text(race.name,
                            style: TextStyle(
                                color: selected
                                    ? DmTheme.gold
                                    : DmTheme.parchment,
                                fontSize: 14,
                                fontWeight: FontWeight.bold)),
                      ),
                      _statBonusChips(race.abilityBonuses, race.extraBonuses),
                      const SizedBox(width: 8),
                      _statPill(Icons.directions_run, '${race.speed} ft'),
                      if (race.darkvision > 0) ...[
                        const SizedBox(width: 4),
                        _statPill(Icons.visibility, '${race.darkvision} ft'),
                      ],
                    ]),
                    const SizedBox(height: 4),
                    Text(race.description,
                        style: const TextStyle(
                            color: DmTheme.parchmentDim, fontSize: 11)),
                    if (selected) ...[
                      const SizedBox(height: 8),
                      ...race.traits.map((t) => Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('• ',
                                    style: TextStyle(
                                        color: DmTheme.gold, fontSize: 11)),
                                Expanded(
                                    child: Text(t,
                                        style: const TextStyle(
                                            color: DmTheme.parchmentDim,
                                            fontSize: 11))),
                              ],
                            ),
                          )),
                      if (race.extraBonuses > 0) ...[
                        const SizedBox(height: 8),
                        Text(
                            'Choose ${race.extraBonuses} ability score(s) for +1:',
                            style: const TextStyle(
                                color: DmTheme.parchmentDim, fontSize: 11)),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          children: DndData.statAbbrs
                              .where((s) =>
                                  !race.extraBonusExclude.contains(s))
                              .map((s) {
                            final chosen =
                                draft.extraBonusStats.contains(s);
                            return FilterChip(
                              label: Text(s,
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: chosen
                                          ? DmTheme.background
                                          : DmTheme.parchment)),
                              selected: chosen,
                              backgroundColor: DmTheme.inputBg,
                              selectedColor: DmTheme.gold,
                              checkmarkColor: DmTheme.background,
                              side: BorderSide(
                                  color: chosen
                                      ? DmTheme.gold
                                      : DmTheme.border),
                              onSelected: (_) {
                                if (chosen) {
                                  draft.extraBonusStats.remove(s);
                                } else if (draft.extraBonusStats.length <
                                    race.extraBonuses) {
                                  draft.extraBonusStats.add(s);
                                }
                                onChange();
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ]),
            );
          },
        ),
      ),
    ]);
  }

  Widget _statBonusChips(Map<String, int> bonuses, int extraCount) {
    if (bonuses.isEmpty && extraCount == 0) return const SizedBox.shrink();
    return Wrap(
      spacing: 4,
      children: [
        ...bonuses.entries.map((e) => _chip('+${e.value} ${e.key}')),
        if (extraCount > 0) _chip('+1 ×$extraCount (choice)'),
      ],
    );
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: DmTheme.goldDim.withOpacity(0.2),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: DmTheme.goldDim, width: 0.5),
        ),
        child: Text(text,
            style: const TextStyle(
                color: DmTheme.gold,
                fontSize: 9,
                fontWeight: FontWeight.bold)),
      );

  Widget _statPill(IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: DmTheme.parchmentFaint),
          const SizedBox(width: 2),
          Text(text,
              style: const TextStyle(
                  color: DmTheme.parchmentFaint, fontSize: 9)),
        ],
      );
}

// ── Step 1: Class ─────────────────────────────────────────────────────────────

class _ClassStep extends StatelessWidget {
  final CharacterDraft draft;
  final VoidCallback onChange;
  const _ClassStep({required this.draft, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: DndData.classes.length,
      itemBuilder: (_, i) {
        final cls = DndData.classes[i];
        final selected = draft.charClass == cls;
        return _WizardCard(
          selected: selected,
          onTap: () {
            draft.charClass = cls;
            onChange();
          },
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(cls.name,
                    style: TextStyle(
                        color: selected ? DmTheme.gold : DmTheme.parchment,
                        fontSize: 14,
                        fontWeight: FontWeight.bold)),
              ),
              _pill('d${cls.hitDie}', DmTheme.bloodRedLight),
              const SizedBox(width: 6),
              _pill(cls.primaryAbility, DmTheme.gold),
              if (cls.spellcastingAbility != null) ...[
                const SizedBox(width: 6),
                _pill('Spells (${cls.spellcastingAbility})', DmTheme.hpGreenLight),
              ],
            ]),
            const SizedBox(height: 4),
            Text(cls.description,
                style: const TextStyle(
                    color: DmTheme.parchmentDim, fontSize: 11)),
            if (selected) ...[
              const SizedBox(height: 8),
              _row('Saves', cls.savingThrows.join(', ')),
              _row('Armor', cls.armorProficiencies),
              _row('Weapons', cls.weaponProficiencies),
              _row('Skills',
                  'Choose ${cls.skillChoices} from: ${cls.skillPool.join(', ')}'),
              _row('Starting Equipment', cls.startingEquipment.join(', ')),
            ],
          ]),
        );
      },
    );
  }

  Widget _pill(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: color.withOpacity(0.5), width: 0.5),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.bold)),
      );

  Widget _row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 110,
            child: Text('$label: ',
                style: const TextStyle(
                    color: DmTheme.parchmentDim,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ),
          Expanded(
              child: Text(value,
                  style: const TextStyle(
                      color: DmTheme.parchmentDim, fontSize: 11))),
        ]),
      );
}

// ── Step 2: Ability Scores ────────────────────────────────────────────────────

class _AbilityStep extends StatefulWidget {
  final CharacterDraft draft;
  final VoidCallback onChange;
  const _AbilityStep({required this.draft, required this.onChange});

  @override
  State<_AbilityStep> createState() => _AbilityStepState();
}

class _AbilityStepState extends State<_AbilityStep> {
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return Column(children: [
      // Method selector
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        color: DmTheme.panelBg,
        child: draft.isEditing
            ? Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _methodBtnFixed('Manual', 'manual'),
                  _methodBtnFixed('Standard Array', 'standard'),
                  _methodBtnFixed('Point Buy', 'pointbuy'),
                  _methodBtnFixed('Roll 4d6', 'roll'),
                ],
              )
            : Row(children: [
                _methodBtn('Standard Array', 'standard'),
                const SizedBox(width: 8),
                _methodBtn('Point Buy', 'pointbuy'),
                const SizedBox(width: 8),
                _methodBtn('Roll 4d6', 'roll'),
              ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            if (draft.abilityMethod == 'manual') _buildManual(draft),
            if (draft.abilityMethod == 'standard') _buildStandardArray(draft),
            if (draft.abilityMethod == 'pointbuy') _buildPointBuy(draft),
            if (draft.abilityMethod == 'roll') _buildRoll(draft),
            const SizedBox(height: 16),
            _buildScoreSummary(draft),
          ]),
        ),
      ),
    ]);
  }

  Widget _methodBtnFixed(String label, String value) {
    final selected = widget.draft.abilityMethod == value;
    return GestureDetector(
      onTap: () => setState(() {
        widget.draft.abilityMethod = value;
        if (value != 'manual') {
          widget.draft.assignments = {for (final s in DndData.statAbbrs) s: null};
          widget.draft.rolledValues = [];
        }
        widget.onChange();
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? DmTheme.gold : DmTheme.inputBg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: selected ? DmTheme.gold : DmTheme.border),
        ),
        child: Text(label,
            style: TextStyle(
                color: selected ? DmTheme.background : DmTheme.parchmentDim,
                fontSize: 11,
                fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildManual(CharacterDraft draft) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Edit your ability scores directly. Values shown are final (including any racial bonuses).',
          style: TextStyle(color: DmTheme.parchmentDim, fontSize: 12),
        ),
        const SizedBox(height: 12),
        ...DndData.statAbbrs.map((stat) {
          final v = draft.pointBuyScores[stat]!;
          final mod = ((v - 10) / 2).floor();
          final modStr = mod >= 0 ? '+$mod' : '$mod';
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              SizedBox(
                width: 40,
                child: Text(stat,
                    style: const TextStyle(
                        color: DmTheme.parchmentDim,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5)),
              ),
              _spinBtn(Icons.remove, () {
                if (v > 1) {
                  setState(() {
                    draft.pointBuyScores[stat] = v - 1;
                    widget.onChange();
                  });
                }
              }),
              SizedBox(
                width: 36,
                child: Text('$v',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: DmTheme.parchment,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ),
              _spinBtn(Icons.add, () {
                if (v < 30) {
                  setState(() {
                    draft.pointBuyScores[stat] = v + 1;
                    widget.onChange();
                  });
                }
              }),
              const Spacer(),
              Container(
                width: 40,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: DmTheme.inputBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: DmTheme.border),
                ),
                child: Text(modStr,
                    style: const TextStyle(
                        color: DmTheme.goldLight,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ),
            ]),
          );
        }),
      ],
    );
  }

  Widget _methodBtn(String label, String value) {
    final selected = widget.draft.abilityMethod == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          widget.draft.abilityMethod = value;
          widget.draft.assignments = {for (final s in DndData.statAbbrs) s: null};
          widget.draft.pointBuyScores = {for (final s in DndData.statAbbrs) s: 8};
          widget.draft.rolledValues = [];
          widget.onChange();
        }),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? DmTheme.gold : DmTheme.inputBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
                color: selected ? DmTheme.gold : DmTheme.border),
          ),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                  color: selected ? DmTheme.background : DmTheme.parchmentDim,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildStandardArray(CharacterDraft draft) {
    final used = draft.assignments.values.whereType<int>().toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Assign the standard array to your stats:',
            style: TextStyle(color: DmTheme.parchmentDim, fontSize: 12)),
        const SizedBox(height: 4),
        Text('Available: ${DndData.standardArray.join(', ')}',
            style: const TextStyle(color: DmTheme.gold, fontSize: 11)),
        const SizedBox(height: 12),
        ...DndData.statAbbrs.map((stat) {
          final available = DndData.standardArray
              .where((v) =>
                  !used.contains(v) || draft.assignments[stat] == v)
              .toList()
            ..sort((a, b) => b.compareTo(a));
          return _statRow(
            stat: stat,
            racialBonus: _racialBonus(draft, stat),
            child: DropdownButton<int>(
              value: draft.assignments[stat],
              hint: const Text('—',
                  style: TextStyle(color: DmTheme.parchmentFaint)),
              dropdownColor: DmTheme.cardBg,
              style: const TextStyle(
                  color: DmTheme.parchment,
                  fontSize: 13,
                  fontWeight: FontWeight.bold),
              underline: const SizedBox(),
              items: available
                  .map((v) => DropdownMenuItem(
                      value: v,
                      child: Text('$v',
                          style: const TextStyle(color: DmTheme.parchment))))
                  .toList(),
              onChanged: (v) => setState(() {
                draft.assignments[stat] = v;
                widget.onChange();
              }),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPointBuy(CharacterDraft draft) {
    final spent = draft.pointBuySpent;
    final remaining = DndData.pointBuyBudget - spent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Text('Points spent: ',
              style: TextStyle(color: DmTheme.parchmentDim, fontSize: 12)),
          Text('$spent',
              style: const TextStyle(
                  color: DmTheme.parchment,
                  fontSize: 14,
                  fontWeight: FontWeight.bold)),
          Text(' / ${DndData.pointBuyBudget}',
              style: const TextStyle(
                  color: DmTheme.parchmentDim, fontSize: 12)),
          const SizedBox(width: 12),
          Text('Remaining: $remaining',
              style: TextStyle(
                  color: remaining < 0 ? DmTheme.bloodRedLight : DmTheme.gold,
                  fontSize: 12,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 4),
        const Text('Score costs: 8(0), 9(1), 10(2), 11(3), 12(4), 13(5), 14(7), 15(9)',
            style: TextStyle(
                color: DmTheme.parchmentFaint,
                fontSize: 10)),
        const SizedBox(height: 12),
        ...DndData.statAbbrs.map((stat) {
          final v = draft.pointBuyScores[stat]!;
          return _statRow(
            stat: stat,
            racialBonus: _racialBonus(draft, stat),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              _spinBtn(Icons.remove, () {
                if (v > 8) {
                  setState(() {
                    draft.pointBuyScores[stat] = v - 1;
                    widget.onChange();
                  });
                }
              }),
              SizedBox(
                width: 32,
                child: Text('$v',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: DmTheme.parchment,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
              ),
              _spinBtn(Icons.add, () {
                if (v < 15 &&
                    remaining >= (DndData.pointBuyCost[v + 1]! -
                        DndData.pointBuyCost[v]!)) {
                  setState(() {
                    draft.pointBuyScores[stat] = v + 1;
                    widget.onChange();
                  });
                }
              }),
            ]),
          );
        }),
      ],
    );
  }

  Widget _buildRoll(CharacterDraft draft) {
    final rng = Random();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Roll 4d6, drop the lowest, 6 times. Assign results to your stats.',
            style: TextStyle(color: DmTheme.parchmentDim, fontSize: 12)),
        const SizedBox(height: 12),
        if (draft.rolledValues.isEmpty) ...[
          ElevatedButton.icon(
            onPressed: () => setState(() {
              draft.rolledValues = List.generate(6, (_) {
                final rolls = List.generate(4, (_) => rng.nextInt(6) + 1)
                  ..sort();
                return rolls.sublist(1).fold(0, (a, b) => a + b);
              })..sort((a, b) => b.compareTo(a));
              draft.assignments = {for (final s in DndData.statAbbrs) s: null};
              widget.onChange();
            }),
            icon: const Icon(Icons.casino),
            label: const Text('Roll My Stats'),
            style: ElevatedButton.styleFrom(
              backgroundColor: DmTheme.gold,
              foregroundColor: DmTheme.background,
            ),
          ),
        ] else ...[
          Row(children: [
            Wrap(
              spacing: 6,
              children: () {
                // Count how many of each value are consumed by assignments.
                // Consume left-to-right so duplicate rolls are marked
                // individually rather than all at once.
                final remaining = <int, int>{};
                for (final v in draft.assignments.values.whereType<int>()) {
                  remaining[v] = (remaining[v] ?? 0) + 1;
                }
                return draft.rolledValues.map((v) {
                  bool used = false;
                  if ((remaining[v] ?? 0) > 0) {
                    used = true;
                    remaining[v] = remaining[v]! - 1;
                  }
                  return Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: used
                        ? DmTheme.divider
                        : DmTheme.goldDim.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                        color: used ? DmTheme.border : DmTheme.gold),
                  ),
                  child: Text('$v',
                      style: TextStyle(
                          color:
                              used ? DmTheme.parchmentFaint : DmTheme.gold,
                          fontWeight: FontWeight.bold,
                          fontSize: 14)),
                );
                }).toList();
              }(),
            ),
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: () => setState(() {
                draft.rolledValues = List.generate(6, (_) {
                  final rolls = List.generate(4, (_) => rng.nextInt(6) + 1)
                    ..sort();
                  return rolls.sublist(1).fold(0, (a, b) => a + b);
                })..sort((a, b) => b.compareTo(a));
                draft.assignments = {
                  for (final s in DndData.statAbbrs) s: null
                };
                widget.onChange();
              }),
              icon: const Icon(Icons.refresh, size: 14),
              label: const Text('Re-roll', style: TextStyle(fontSize: 11)),
              style: TextButton.styleFrom(
                  foregroundColor: DmTheme.parchmentDim),
            ),
          ]),
          const SizedBox(height: 12),
          ...DndData.statAbbrs.map((stat) {
            // Count how many of each value are in the rolled pool.
            final poolCounts = <int, int>{};
            for (final v in draft.rolledValues) {
              poolCounts[v] = (poolCounts[v] ?? 0) + 1;
            }
            // Count how many are consumed by OTHER stats.
            final usedByOthersCounts = <int, int>{};
            for (final e in draft.assignments.entries) {
              if (e.key != stat && e.value != null) {
                usedByOthersCounts[e.value!] =
                    (usedByOthersCounts[e.value!] ?? 0) + 1;
              }
            }
            // A value is available if the pool has more copies than others used.
            final available = poolCounts.entries
                .where((e) => e.value - (usedByOthersCounts[e.key] ?? 0) > 0)
                .map((e) => e.key)
                .toList()
              ..sort((a, b) => b.compareTo(a));
            // Always keep current assignment selectable.
            if (draft.assignments[stat] != null &&
                !available.contains(draft.assignments[stat])) {
              available.add(draft.assignments[stat]!);
              available.sort((a, b) => b.compareTo(a));
            }
            return _statRow(
              stat: stat,
              racialBonus: _racialBonus(draft, stat),
              child: DropdownButton<int>(
                value: draft.assignments[stat],
                hint: const Text('—',
                    style:
                        TextStyle(color: DmTheme.parchmentFaint)),
                dropdownColor: DmTheme.cardBg,
                style: const TextStyle(
                    color: DmTheme.parchment,
                    fontSize: 13,
                    fontWeight: FontWeight.bold),
                underline: const SizedBox(),
                items: available
                    .map((v) => DropdownMenuItem(
                        value: v,
                        child: Text('$v',
                            style: const TextStyle(
                                color: DmTheme.parchment))))
                    .toList(),
                onChanged: (v) => setState(() {
                  draft.assignments[stat] = v;
                  widget.onChange();
                }),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _statRow({
    required String stat,
    required int racialBonus,
    required Widget child,
  }) {
    return Builder(builder: (context) {
      final draft = widget.draft;
      final base = draft.abilityMethod == 'pointbuy'
          ? (draft.pointBuyScores[stat] ?? 8)
          : (draft.assignments[stat] ?? 0);
      final final_ = base + racialBonus;
      final mod = ((final_ - 10) / 2).floor();
      final modStr = mod >= 0 ? '+$mod' : '$mod';
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          SizedBox(
            width: 40,
            child: Text(stat,
                style: const TextStyle(
                    color: DmTheme.parchmentDim,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5)),
          ),
          child,
          if (racialBonus != 0) ...[
            const SizedBox(width: 6),
            Text(
              '+ $racialBonus racial',
              style: const TextStyle(
                  color: DmTheme.parchmentFaint, fontSize: 10),
            ),
          ],
          const Spacer(),
          if (base > 0) ...[
            Text('= $final_',
                style: const TextStyle(
                    color: DmTheme.parchment,
                    fontSize: 14,
                    fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Container(
              width: 40,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 2),
              decoration: BoxDecoration(
                color: DmTheme.inputBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: DmTheme.border),
              ),
              child: Text(modStr,
                  style: const TextStyle(
                      color: DmTheme.goldLight,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ]),
      );
    });
  }

  Widget _buildScoreSummary(CharacterDraft draft) {
    final scores = draft.finalScores;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DmTheme.cardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: DmTheme.divider),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('FINAL SCORES',
            style: TextStyle(
                color: DmTheme.gold,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: DndData.statAbbrs.map((s) {
            final v = scores[s] ?? 0;
            final mod = ((v - 10) / 2).floor();
            final modStr = mod >= 0 ? '+$mod' : '$mod';
            return Column(children: [
              Text(s,
                  style: const TextStyle(
                      color: DmTheme.parchmentDim,
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text('$v',
                  style: const TextStyle(
                      color: DmTheme.parchment,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              Text(modStr,
                  style: const TextStyle(
                      color: DmTheme.goldLight, fontSize: 12)),
            ]);
          }).toList(),
        ),
      ]),
    );
  }

  int _racialBonus(CharacterDraft draft, String stat) {
    final base = draft.race?.abilityBonuses[stat] ?? 0;
    final extra = draft.extraBonusStats.contains(stat) ? 1 : 0;
    return base + extra;
  }

  Widget _spinBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: DmTheme.inputBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: DmTheme.border),
          ),
          child: Icon(icon, size: 14, color: DmTheme.parchmentDim),
        ),
      );
}

// ── Step 3: Background ────────────────────────────────────────────────────────

class _BackgroundStep extends StatelessWidget {
  final CharacterDraft draft;
  final VoidCallback onChange;
  const _BackgroundStep({required this.draft, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: DndData.backgrounds.length,
      itemBuilder: (_, i) {
        final bg = DndData.backgrounds[i];
        final selected = draft.background == bg;
        return _WizardCard(
          selected: selected,
          onTap: () {
            draft.background = bg;
            onChange();
          },
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(bg.name,
                        style: TextStyle(
                            color: selected
                                ? DmTheme.gold
                                : DmTheme.parchment,
                            fontSize: 14,
                            fontWeight: FontWeight.bold)),
                  ),
                  ...bg.skillProficiencies.map((s) => Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: _skillChip(s),
                      )),
                ]),
                const SizedBox(height: 4),
                Text(bg.description,
                    style: const TextStyle(
                        color: DmTheme.parchmentDim, fontSize: 11)),
                if (selected) ...[
                  const SizedBox(height: 6),
                  Text('Feature: ${bg.featureName}',
                      style: const TextStyle(
                          color: DmTheme.gold,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text(bg.featureDescription,
                      style: const TextStyle(
                          color: DmTheme.parchmentDim, fontSize: 11)),
                ],
              ]),
        );
      },
    );
  }

  Widget _skillChip(String skill) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: DmTheme.hpGreen.withOpacity(0.2),
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: DmTheme.hpGreenLight.withOpacity(0.5)),
        ),
        child: Text(skill,
            style: const TextStyle(
                color: DmTheme.hpGreenLight,
                fontSize: 9,
                fontWeight: FontWeight.bold)),
      );
}

// ── Step 4: Skills ────────────────────────────────────────────────────────────

class _SkillsStep extends StatelessWidget {
  final CharacterDraft draft;
  final VoidCallback onChange;
  const _SkillsStep({required this.draft, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final bgSkills = draft.background?.skillProficiencies.toSet() ?? {};
    final pool = draft.charClass?.skillPool ?? [];
    final chosen = draft.skillProficiencies.difference(bgSkills).length;
    final need = draft.charClass?.skillChoices ?? 0;
    final remaining = need - chosen;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: DmTheme.cardBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: DmTheme.divider),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Choose $need ${draft.charClass?.name ?? 'class'} skill(s)',
                style: const TextStyle(
                    color: DmTheme.gold,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(
                remaining > 0
                    ? '$remaining more to choose'
                    : 'All skills selected!',
                style: TextStyle(
                    color: remaining > 0
                        ? DmTheme.parchmentDim
                        : DmTheme.hpGreenLight,
                    fontSize: 11)),
          ]),
        ),
        const SizedBox(height: 12),
        if (bgSkills.isNotEmpty) ...[
          const Text('From Background (auto-selected):',
              style: TextStyle(
                  color: DmTheme.parchmentDim,
                  fontSize: 11,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: bgSkills.map((s) => _skillTile(s, true, locked: true, onChange: onChange, draft: draft)).toList(),
          ),
          const SizedBox(height: 12),
        ],
        const Text('From Class (choose):',
            style: TextStyle(
                color: DmTheme.parchmentDim,
                fontSize: 11,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        ...pool.map((s) {
          final locked = bgSkills.contains(s);
          final checked = draft.skillProficiencies.contains(s);
          return _skillTile(s, checked, locked: locked, onChange: onChange, draft: draft, remaining: remaining);
        }),
      ]),
    );
  }

  Widget _skillTile(String skill, bool checked,
      {required bool locked,
      required VoidCallback onChange,
      required CharacterDraft draft,
      int remaining = 0}) {
    return GestureDetector(
      onTap: locked
          ? null
          : () {
              if (checked) {
                draft.skillProficiencies.remove(skill);
              } else if (remaining > 0) {
                draft.skillProficiencies.add(skill);
              }
              onChange();
            },
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: checked ? DmTheme.hpGreen.withOpacity(0.15) : DmTheme.inputBg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: checked
                ? DmTheme.hpGreenLight.withOpacity(0.5)
                : DmTheme.border,
            width: 0.5,
          ),
        ),
        child: Row(children: [
          Icon(
            checked ? Icons.check_circle : Icons.circle_outlined,
            size: 14,
            color: checked
                ? DmTheme.hpGreenLight
                : locked
                    ? DmTheme.parchmentFaint
                    : DmTheme.parchmentDim,
          ),
          const SizedBox(width: 8),
          Text(skill,
              style: TextStyle(
                  color: checked
                      ? DmTheme.parchment
                      : locked
                          ? DmTheme.parchmentFaint
                          : DmTheme.parchmentDim,
                  fontSize: 12)),
          if (locked) ...[
            const Spacer(),
            const Text('background',
                style: TextStyle(
                    color: DmTheme.parchmentFaint, fontSize: 9)),
          ],
        ]),
      ),
    );
  }
}

// ── Step 5: Equipment ─────────────────────────────────────────────────────────

class _EquipmentStep extends StatelessWidget {
  final CharacterDraft draft;
  final VoidCallback onChange;
  const _EquipmentStep({required this.draft, required this.onChange});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: DmTheme.cardBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: DmTheme.divider),
          ),
          child: const Text(
            'Your starting equipment is pre-filled from your class and background. Add, edit, or remove items as needed.',
            style: TextStyle(color: DmTheme.parchmentDim, fontSize: 11),
          ),
        ),
        const SizedBox(height: 16),
        const Text('INVENTORY',
            style: TextStyle(
                color: DmTheme.gold,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5)),
        const SizedBox(height: 8),
        ...draft.inventory.asMap().entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(children: [
                const Icon(Icons.circle, size: 5, color: DmTheme.goldDim),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(entry.value,
                        style: const TextStyle(
                            color: DmTheme.parchment, fontSize: 12))),
                GestureDetector(
                  onTap: () {
                    draft.inventory.removeAt(entry.key);
                    onChange();
                  },
                  child: const Icon(Icons.close,
                      size: 14, color: DmTheme.parchmentFaint),
                ),
              ]),
            )),
        TextButton.icon(
          onPressed: () async {
            final ctrl = TextEditingController();
            final result = await showDialog<String>(
              context: context,
              builder: (_) => AlertDialog(
                backgroundColor: DmTheme.cardBg,
                title: const Text('Add Item',
                    style: TextStyle(color: DmTheme.gold, fontSize: 14)),
                content: TextField(
                  controller: ctrl,
                  autofocus: true,
                  style: const TextStyle(color: DmTheme.parchment),
                  decoration:
                      const InputDecoration(hintText: 'Item name...'),
                  onSubmitted: (v) => Navigator.pop(context, v),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () =>
                          Navigator.pop(context, ctrl.text),
                      child: const Text('Add')),
                ],
              ),
            );
            if (result != null && result.trim().isNotEmpty) {
              draft.inventory.add(result.trim());
              onChange();
            }
          },
          icon: const Icon(Icons.add, size: 14),
          label: const Text('Add item', style: TextStyle(fontSize: 11)),
          style: TextButton.styleFrom(
            foregroundColor: DmTheme.goldDim,
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
          ),
        ),
      ]),
    );
  }
}

// ── Step 6: Details ───────────────────────────────────────────────────────────

class _DetailsStep extends StatefulWidget {
  final CharacterDraft draft;
  final VoidCallback onChange;
  const _DetailsStep({required this.draft, required this.onChange});

  @override
  State<_DetailsStep> createState() => _DetailsStepState();
}

class _DetailsStepState extends State<_DetailsStep> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _ptCtrl;
  late final TextEditingController _idealsCtrl;
  late final TextEditingController _bondsCtrl;
  late final TextEditingController _flawsCtrl;

  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    _nameCtrl = TextEditingController(text: d.name);
    _ptCtrl = TextEditingController(text: d.personalityTraits);
    _idealsCtrl = TextEditingController(text: d.ideals);
    _bondsCtrl = TextEditingController(text: d.bonds);
    _flawsCtrl = TextEditingController(text: d.flaws);
  }

  @override
  void dispose() {
    for (final c in [_nameCtrl, _ptCtrl, _idealsCtrl, _bondsCtrl, _flawsCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final d = widget.draft;
    d.name = _nameCtrl.text;
    d.personalityTraits = _ptCtrl.text;
    d.ideals = _idealsCtrl.text;
    d.bonds = _bondsCtrl.text;
    d.flaws = _flawsCtrl.text;
    widget.onChange();
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.draft.background;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _field('Character Name *', _nameCtrl, onChanged: (_) => _save()),
        const SizedBox(height: 16),
        const Text('ALIGNMENT',
            style: TextStyle(
                color: DmTheme.gold,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5)),
        const SizedBox(height: 8),
        _alignmentGrid(),
        const SizedBox(height: 16),
        _sectionHeader('PERSONALITY TRAITS', bg?.personalityTraits ?? [], _ptCtrl),
        _flavorField(_ptCtrl, onChanged: (_) => _save()),
        const SizedBox(height: 12),
        _sectionHeader('IDEALS', bg?.ideals ?? [], _idealsCtrl),
        _flavorField(_idealsCtrl, onChanged: (_) => _save()),
        const SizedBox(height: 12),
        _sectionHeader('BONDS', bg?.bonds ?? [], _bondsCtrl),
        _flavorField(_bondsCtrl, onChanged: (_) => _save()),
        const SizedBox(height: 12),
        _sectionHeader('FLAWS', bg?.flaws ?? [], _flawsCtrl),
        _flavorField(_flawsCtrl, onChanged: (_) => _save()),
      ]),
    );
  }

  Widget _alignmentGrid() {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: DndData.alignments.map((a) {
        final selected = widget.draft.alignment == a;
        return GestureDetector(
          onTap: () => setState(() {
            widget.draft.alignment = a;
            widget.onChange();
          }),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: selected
                  ? DmTheme.goldDim.withOpacity(0.3)
                  : DmTheme.inputBg,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                  color: selected ? DmTheme.gold : DmTheme.border),
            ),
            child: Text(a,
                style: TextStyle(
                    color: selected ? DmTheme.gold : DmTheme.parchmentDim,
                    fontSize: 11,
                    fontWeight: selected
                        ? FontWeight.bold
                        : FontWeight.normal)),
          ),
        );
      }).toList(),
    );
  }

Widget _sectionHeader(String label, List<String> suggestions, TextEditingController ctrl) {
    return Row(children: [
      Text(label,
          style: const TextStyle(
              color: DmTheme.gold,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5)),
      if (suggestions.isNotEmpty) ...[        
        const Spacer(),
        PopupMenuButton<String>(
          tooltip: 'Suggestions',
          icon: const Icon(Icons.lightbulb_outline,
              size: 14, color: DmTheme.parchmentFaint),
          color: DmTheme.cardBg,
          onSelected: (v) {
            ctrl.text = v;
            _save();
          },
          itemBuilder: (_) => suggestions
              .map((s) => PopupMenuItem(
                    value: s,
                    child: Text(s,
                        style: const TextStyle(
                            color: DmTheme.parchmentDim, fontSize: 11)),
                  ))
              .toList(),
        ),
      ],
    ]);
  }

  Widget _field(String label, TextEditingController ctrl,
      {void Function(String)? onChanged}) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label,
          style: const TextStyle(
              color: DmTheme.parchmentDim, fontSize: 10, letterSpacing: 0.3)),
      const SizedBox(height: 4),
      TextField(
        controller: ctrl,
        style: const TextStyle(color: DmTheme.parchment, fontSize: 13),
        decoration: const InputDecoration(isDense: true),
        onChanged: onChanged,
      ),
    ]);
  }

  Widget _flavorField(TextEditingController ctrl,
      {void Function(String)? onChanged}) {
    return TextField(
      controller: ctrl,
      maxLines: 2,
      style: const TextStyle(color: DmTheme.parchment, fontSize: 12),
      decoration: const InputDecoration(isDense: true),
      onChanged: onChanged,
    );
  }
}

// ── Step 7: Review ────────────────────────────────────────────────────────────

class _ReviewStep extends StatelessWidget {
  final CharacterDraft draft;
  const _ReviewStep({required this.draft});

  @override
  Widget build(BuildContext context) {
    final scores = draft.finalScores;
    final cls = draft.charClass;
    final race = draft.race;
    final bg = draft.background;

    int abilityMod(int score) => ((score - 10) / 2).floor();
    String signed(int n) => n >= 0 ? '+$n' : '$n';

    final conMod = abilityMod(scores['CON'] ?? 10);
    final hp = ((cls?.hitDie ?? 8) + conMod).clamp(1, 999);
    final dexMod = abilityMod(scores['DEX'] ?? 10);

    int ac;
    switch (cls?.startingArmor) {
      case 'chain mail': ac = 16; break;
      case 'leather': ac = 11 + dexMod; break;
      default: ac = 10 + dexMod;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Name + identity
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: DmTheme.cardBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: DmTheme.gold, width: 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              draft.name.isEmpty ? 'Unnamed Hero' : draft.name,
              style: const TextStyle(
                  color: DmTheme.gold,
                  fontSize: 22,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              [
                if (race != null) race.name,
                if (cls != null) '${cls.name} 1',
                if (bg != null) '(${bg.name})',
              ].join(' '),
              style: const TextStyle(
                  color: DmTheme.parchmentDim, fontSize: 13),
            ),
            Text(draft.alignment,
                style: const TextStyle(
                    color: DmTheme.parchmentFaint,
                    fontSize: 11,
                    fontStyle: FontStyle.italic)),
          ]),
        ),
        const SizedBox(height: 12),
        // Combat stats
        Row(children: [
          _statBox('HP', '$hp'),
          const SizedBox(width: 8),
          _statBox('AC', '$ac'),
          const SizedBox(width: 8),
          _statBox('Initiative', signed(dexMod)),
          const SizedBox(width: 8),
          _statBox('Speed', '${race?.speed ?? 30} ft'),
        ]),
        const SizedBox(height: 12),
        // Ability scores
        _section('ABILITY SCORES'),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: DndData.statAbbrs.map((s) {
            final v = scores[s] ?? 10;
            final mod = abilityMod(v);
            return Column(children: [
              Text(s,
                  style: const TextStyle(
                      color: DmTheme.parchmentDim,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5)),
              const SizedBox(height: 2),
              Text('$v',
                  style: const TextStyle(
                      color: DmTheme.parchment,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              Text(signed(mod),
                  style: const TextStyle(
                      color: DmTheme.goldLight, fontSize: 12)),
            ]);
          }).toList(),
        ),
        const SizedBox(height: 12),
        // Skills
        if (draft.skillProficiencies.isNotEmpty) ...[
          _section('SKILL PROFICIENCIES'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: draft.skillProficiencies
                .map((s) => _chip(s))
                .toList(),
          ),
          const SizedBox(height: 12),
        ],
        // Saving throws
        if (cls != null && cls.savingThrows.isNotEmpty) ...[
          _section('SAVING THROWS'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: cls.savingThrows.map((s) => _chip(s)).toList(),
          ),
          const SizedBox(height: 12),
        ],
        // Equipment
        if (draft.inventory.isNotEmpty) ...[
          _section('STARTING EQUIPMENT'),
          const SizedBox(height: 6),
          ...draft.inventory.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(children: [
                  const Icon(Icons.circle, size: 5, color: DmTheme.goldDim),
                  const SizedBox(width: 6),
                  Text(item,
                      style: const TextStyle(
                          color: DmTheme.parchment, fontSize: 12)),
                ]),
              )),
          const SizedBox(height: 12),
        ],
        // Spellcasting
        if (cls?.spellcastingAbility != null) ...[
          _section('SPELLCASTING'),
          const SizedBox(height: 6),
          Text(
            'Ability: ${cls!.spellcastingAbility}  ·  '
            'Spell Save DC: ${8 + 2 + abilityMod(scores[cls.spellcastingAbility!] ?? 10)}  ·  '
            'Spell Attack: ${signed(2 + abilityMod(scores[cls.spellcastingAbility!] ?? 10))}',
            style: const TextStyle(color: DmTheme.parchmentDim, fontSize: 11),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: DmTheme.hpGreen.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: DmTheme.hpGreenLight.withOpacity(0.4)),
          ),
          child: const Text(
            'Attacks, special abilities, spells, and background feature will be auto-filled from class/race data after creation.',
            style: TextStyle(
                color: DmTheme.hpGreenLight, fontSize: 11),
          ),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _section(String label) => Text(label,
      style: const TextStyle(
          color: DmTheme.gold,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5));

  Widget _statBox(String label, String value) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: DmTheme.cardBg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: DmTheme.border),
          ),
          child: Column(children: [
            Text(label,
                style: const TextStyle(
                    color: DmTheme.parchmentDim,
                    fontSize: 9,
                    letterSpacing: 0.5)),
            const SizedBox(height: 2),
            Text(value,
                style: const TextStyle(
                    color: DmTheme.parchment,
                    fontSize: 16,
                    fontWeight: FontWeight.bold)),
          ]),
        ),
      );

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: DmTheme.cardBg,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: DmTheme.border),
        ),
        child: Text(text,
            style: const TextStyle(
                color: DmTheme.parchmentDim, fontSize: 10)),
      );
}

// ── Shared card widget ────────────────────────────────────────────────────────

class _WizardCard extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  const _WizardCard(
      {required this.selected, required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? DmTheme.goldDim.withOpacity(0.12)
              : DmTheme.cardBg,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: selected ? DmTheme.gold : DmTheme.border,
            width: selected ? 1.5 : 0.5,
          ),
        ),
        child: child,
      ),
    );
  }
}
