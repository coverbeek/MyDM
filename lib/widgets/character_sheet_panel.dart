import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/character.dart';
import '../providers/game_provider.dart';
import '../theme.dart';

class CharacterSheetPanel extends StatefulWidget {
  const CharacterSheetPanel({super.key});

  @override
  State<CharacterSheetPanel> createState() => _CharacterSheetPanelState();
}

class _CharacterSheetPanelState extends State<CharacterSheetPanel> {
  late Character _char;
  late GameProvider _provider; // cached so dispose() doesn't need context
  Timer? _saveTimer;
  int _lastRevision = 0;

  // Text controllers for string fields
  final _scrollController = ScrollController();

  late TextEditingController _name, _race, _class, _subclass,
      _background, _alignment, _equippedArmor, _personalityTraits,
      _ideals, _bonds, _flaws, _features;

  @override
  void initState() {
    super.initState();
    _provider = context.read<GameProvider>();
    _lastRevision = _provider.characterRevision;
    _char = _provider.character;
    _name = TextEditingController(text: _char.name);
    _race = TextEditingController(text: _char.race);
    _class = TextEditingController(text: _char.characterClass);
    _subclass = TextEditingController(text: _char.subclass);
    _background = TextEditingController(text: _char.background);
    _alignment = TextEditingController(text: _char.alignment);
    _equippedArmor = TextEditingController(text: _char.equippedArmor);
    _personalityTraits = TextEditingController(text: _char.personalityTraits);
    _ideals = TextEditingController(text: _char.ideals);
    _bonds = TextEditingController(text: _char.bonds);
    _flaws = TextEditingController(text: _char.flaws);
    _features = TextEditingController(text: _char.featuresAndTraits);
    _provider.addListener(_onProviderChanged);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _scrollController.dispose();
    _provider.removeListener(_onProviderChanged); // safe: cached ref, no context needed
    for (final c in [
      _name, _race, _class, _subclass, _background, _alignment,
      _equippedArmor, _personalityTraits, _ideals, _bonds, _flaws, _features
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _onProviderChanged() {
    if (!mounted) return;
    final provider = context.read<GameProvider>();
    if (provider.characterRevision != _lastRevision) {
      _lastRevision = provider.characterRevision;
      setState(() {
        _char = provider.character;
        _name.text = _char.name;
        _race.text = _char.race;
        _class.text = _char.characterClass;
        _subclass.text = _char.subclass;
        _background.text = _char.background;
        _alignment.text = _char.alignment;
        _equippedArmor.text = _char.equippedArmor;
        _personalityTraits.text = _char.personalityTraits;
        _ideals.text = _char.ideals;
        _bonds.text = _char.bonds;
        _flaws.text = _char.flaws;
        _features.text = _char.featuresAndTraits;
      });
    }
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 600), () {
      context.read<GameProvider>().updateCharacter(_char);
    });
  }

  void _setString(void Function(String) setter, String val) {
    setState(() => setter(val));
    _scheduleSave();
  }

  void _setInt(void Function(int) setter, int val) {
    setState(() => setter(val));
    _scheduleSave();
  }

  void _setBool(void Function(bool) setter, bool val) {
    setState(() => setter(val));
    _scheduleSave();
  }

  void _toggleSkill(String skill) {
    setState(() {
      if (_char.skillProficiencies.contains(skill)) {
        _char.skillProficiencies.remove(skill);
      } else {
        _char.skillProficiencies.add(skill);
      }
    });
    _scheduleSave();
  }

  void _toggleSave(String abbr) {
    setState(() {
      if (_char.savingThrowProficiencies.contains(abbr)) {
        _char.savingThrowProficiencies.remove(abbr);
      } else {
        _char.savingThrowProficiencies.add(abbr);
      }
    });
    _scheduleSave();
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Container(
      color: DmTheme.panelBg,
      child: Scrollbar(
        controller: _scrollController,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionLabel('CHARACTER'),
              _textField('Name', _name, (v) => _char.name = v),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: _textField('Race', _race, (v) => _char.race = v)),
                const SizedBox(width: 6),
                Expanded(child: _textField('Class', _class, (v) => _char.characterClass = v)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: _textField('Subclass', _subclass, (v) => _char.subclass = v)),
                const SizedBox(width: 6),
                SizedBox(
                  width: 72,
                  child: _intSpinnerField('Level', _char.level, 1, 20,
                      (v) => _setInt((x) => _char.level = x, v)),
                ),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: _textField('Background', _background, (v) => _char.background = v)),
                const SizedBox(width: 6),
                Expanded(child: _textField('Alignment', _alignment, (v) => _char.alignment = v)),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: _intSpinnerField('XP', _char.experiencePoints, 0, 355000,
                      (v) => _setInt((x) => _char.experiencePoints = x, v)),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _readOnlyField('Prof. Bonus', '+${_char.proficiencyBonus}'),
                ),
                const SizedBox(width: 6),
                Row(
                  children: [
                    Checkbox(
                      value: _char.hasInspiration,
                      onChanged: (v) => _setBool((x) => _char.hasInspiration = x, v ?? false),
                    ),
                    const Text('Insp.', style: DmTheme.label),
                  ],
                ),
              ]),

              const SizedBox(height: 10),
              _sectionLabel('ABILITY SCORES'),
              _abilityScoreGrid(),

              const SizedBox(height: 10),
              _sectionLabel('COMBAT'),
              _combatStats(),

              const SizedBox(height: 10),
              _sectionLabel('DEATH SAVES'),
              _deathSaves(),

              const SizedBox(height: 10),
              _sectionLabel('SAVING THROWS'),
              _savingThrows(),

              const SizedBox(height: 10),
              _sectionLabel('SKILLS'),
              _skillsList(),

              const SizedBox(height: 10),
              _sectionLabel('CURRENCY'),
              _currency(),

              const SizedBox(height: 10),
              _sectionLabel('INVENTORY'),
              _inventory(),

              const SizedBox(height: 10),
              _sectionLabel('FLAVOUR'),
              _textField('Personality Traits', _personalityTraits,
                  (v) => _char.personalityTraits = v, maxLines: 2),
              const SizedBox(height: 4),
              _textField('Ideals', _ideals, (v) => _char.ideals = v),
              const SizedBox(height: 4),
              _textField('Bonds', _bonds, (v) => _char.bonds = v),
              const SizedBox(height: 4),
              _textField('Flaws', _flaws, (v) => _char.flaws = v),
              const SizedBox(height: 4),
              _textField('Features & Traits', _features,
                  (v) => _char.featuresAndTraits = v, maxLines: 3),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // ── Sub-sections ──────────────────────────────────────────────────────────

  Widget _abilityScoreGrid() {
    final scores = [
      ('STR', _char.strength, (v) => _setInt((x) => _char.strength = x, v)),
      ('DEX', _char.dexterity, (v) => _setInt((x) => _char.dexterity = x, v)),
      ('CON', _char.constitution, (v) => _setInt((x) => _char.constitution = x, v)),
      ('INT', _char.intelligence, (v) => _setInt((x) => _char.intelligence = x, v)),
      ('WIS', _char.wisdom, (v) => _setInt((x) => _char.wisdom = x, v)),
      ('CHA', _char.charisma, (v) => _setInt((x) => _char.charisma = x, v)),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: scores.map((s) {
        final mod = Character.abilityModifier(s.$2);
        final modStr = mod >= 0 ? '+$mod' : '$mod';
        return _AbilityCard(
          abbr: s.$1,
          score: s.$2,
          modifier: modStr,
          onChanged: s.$3,
        );
      }).toList(),
    );
  }

  Widget _combatStats() {
    return Column(
      children: [
        // HP row
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: DmTheme.cardBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: DmTheme.border, width: 0.5),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('HIT POINTS', style: DmTheme.sectionHeader),
                  Row(
                    children: [
                      const Text('Max:', style: DmTheme.label),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 50,
                        child: _intInput(_char.maxHp, (v) {
                          _setInt((x) {
                            _char.maxHp = x;
                            if (_char.currentHp > x) _char.currentHp = x;
                          }, v);
                        }),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    iconSize: 20,
                    color: DmTheme.bloodRedLight,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      if (_char.currentHp > 0) {
                        _setInt((x) => _char.currentHp = x, _char.currentHp - 1);
                      }
                    },
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          '${_char.currentHp}',
                          style: const TextStyle(
                              color: DmTheme.parchment,
                              fontSize: 26,
                              fontWeight: FontWeight.bold),
                        ),
                        LinearProgressIndicator(
                          value: _char.maxHp > 0
                              ? (_char.currentHp / _char.maxHp).clamp(0.0, 1.0)
                              : 0,
                          backgroundColor: DmTheme.divider,
                          color: _char.currentHp < _char.maxHp * 0.3
                              ? DmTheme.bloodRedLight
                              : DmTheme.hpGreenLight,
                          minHeight: 4,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline),
                    iconSize: 20,
                    color: DmTheme.hpGreenLight,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      if (_char.currentHp < _char.maxHp) {
                        _setInt((x) => _char.currentHp = x, _char.currentHp + 1);
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: _intSpinnerField('AC', _char.armorClass, 0, 30,
                (v) => _setInt((x) => _char.armorClass = x, v)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _readOnlyField(
              'Initiative',
              Character.abilityModifier(_char.dexterity) >= 0
                  ? '+${Character.abilityModifier(_char.dexterity)}'
                  : '${Character.abilityModifier(_char.dexterity)}',
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _intSpinnerField('Speed (ft)', _char.speed, 0, 120,
                (v) => _setInt((x) => _char.speed = x, v)),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: _intSpinnerField('Temp HP', _char.temporaryHp, 0, 999,
                (v) => _setInt((x) => _char.temporaryHp = x, v)),
          ),
        ]),
      ],
    );
  }

  Widget _deathSaves() {
    return Row(
      children: [
        const Text('Successes:', style: DmTheme.label),
        const SizedBox(width: 6),
        ...List.generate(3, (i) => _deathCircle(
          filled: i < _char.deathSaveSuccesses,
          color: DmTheme.hpGreenLight,
          onTap: () {
            final newVal = i < _char.deathSaveSuccesses
                ? _char.deathSaveSuccesses - 1
                : _char.deathSaveSuccesses + 1;
            _setInt((x) => _char.deathSaveSuccesses = x, newVal.clamp(0, 3));
          },
        )),
        const SizedBox(width: 12),
        const Text('Failures:', style: DmTheme.label),
        const SizedBox(width: 6),
        ...List.generate(3, (i) => _deathCircle(
          filled: i < _char.deathSaveFailures,
          color: DmTheme.bloodRedLight,
          onTap: () {
            final newVal = i < _char.deathSaveFailures
                ? _char.deathSaveFailures - 1
                : _char.deathSaveFailures + 1;
            _setInt((x) => _char.deathSaveFailures = x, newVal.clamp(0, 3));
          },
        )),
      ],
    );
  }

  Widget _deathCircle(
      {required bool filled, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 16,
        height: 16,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? color : Colors.transparent,
          border: Border.all(color: color, width: 1.5),
        ),
      ),
    );
  }

  Widget _savingThrows() {
    return Column(
      children: Character.savingThrowAbbrs.map((abbr) {
        final proficient = _char.savingThrowProficiencies.contains(abbr);
        final bonus = _char.savingThrowBonus(abbr);
        final bonusStr = bonus >= 0 ? '+$bonus' : '$bonus';
        return SizedBox(
          height: 24,
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: Checkbox(
                  value: proficient,
                  onChanged: (_) => _toggleSave(abbr),
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 32,
                child: Text(bonusStr,
                    style: const TextStyle(
                        color: DmTheme.parchment, fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ),
              Text(abbr, style: DmTheme.label),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _skillsList() {
    return Column(
      children: Character.allSkills.map((skill) {
        final proficient = _char.skillProficiencies.contains(skill);
        final bonus = _char.skillBonus(skill);
        final bonusStr = bonus >= 0 ? '+$bonus' : '$bonus';
        return SizedBox(
          height: 22,
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: Checkbox(
                  value: proficient,
                  onChanged: (_) => _toggleSkill(skill),
                ),
              ),
              const SizedBox(width: 4),
              SizedBox(
                width: 28,
                child: Text(bonusStr,
                    style: const TextStyle(
                        color: DmTheme.parchment,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ),
              Expanded(
                child: Text(
                  skill,
                  style: TextStyle(
                    color: proficient ? DmTheme.parchment : DmTheme.parchmentDim,
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _currency() {
    return Row(
      children: [
        Expanded(child: _intSpinnerField('CP', _char.cp, 0, 999999,
            (v) => _setInt((x) => _char.cp = x, v))),
        const SizedBox(width: 4),
        Expanded(child: _intSpinnerField('SP', _char.sp, 0, 999999,
            (v) => _setInt((x) => _char.sp = x, v))),
        const SizedBox(width: 4),
        Expanded(child: _intSpinnerField('GP', _char.gp, 0, 999999,
            (v) => _setInt((x) => _char.gp = x, v))),
        const SizedBox(width: 4),
        Expanded(child: _intSpinnerField('PP', _char.pp, 0, 999999,
            (v) => _setInt((x) => _char.pp = x, v))),
      ],
    );
  }

  Widget _inventory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._char.inventory.asMap().entries.map((entry) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                const Icon(Icons.circle, size: 5, color: DmTheme.goldDim),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(entry.value,
                      style: const TextStyle(
                          color: DmTheme.parchment, fontSize: 12)),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() => _char.inventory.removeAt(entry.key));
                    _scheduleSave();
                  },
                  child: const Icon(Icons.close, size: 14, color: DmTheme.parchmentFaint),
                ),
              ],
            ),
          );
        }),
        TextButton.icon(
          onPressed: _addInventoryItem,
          icon: const Icon(Icons.add, size: 14),
          label: const Text('Add item', style: TextStyle(fontSize: 11)),
          style: TextButton.styleFrom(
            foregroundColor: DmTheme.goldDim,
            padding: EdgeInsets.zero,
            alignment: Alignment.centerLeft,
            minimumSize: const Size(0, 28),
          ),
        ),
      ],
    );
  }

  void _addInventoryItem() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        title: const Text('Add Item',
            style: TextStyle(color: DmTheme.gold, fontSize: 14)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: DmTheme.parchment),
          decoration: const InputDecoration(hintText: 'Item name…'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Add')),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      setState(() => _char.inventory.add(result.trim()));
      _scheduleSave();
    }
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(text, style: DmTheme.sectionHeader),
      );

  Widget _textField(
    String label,
    TextEditingController ctrl,
    void Function(String) onChanged, {
    int maxLines = 1,
  }) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: DmTheme.parchment, fontSize: 12),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      ),
      onChanged: (v) => _setString(onChanged, v),
    );
  }

  Widget _intInput(int value, void Function(int) onChanged) {
    return TextField(
      controller: TextEditingController(text: '$value'),
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      textAlign: TextAlign.center,
      style: const TextStyle(color: DmTheme.parchment, fontSize: 12),
      decoration: const InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      ),
      onChanged: (v) {
        final parsed = int.tryParse(v);
        if (parsed != null) onChanged(parsed);
      },
    );
  }

  Widget _intSpinnerField(
    String label,
    int value,
    int min,
    int max,
    void Function(int) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: DmTheme.label),
        const SizedBox(height: 2),
        Container(
          height: 32,
          decoration: BoxDecoration(
            color: DmTheme.inputBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: DmTheme.border),
          ),
          child: Row(
            children: [
              _spinBtn(Icons.remove, () {
                if (value > min) onChanged(value - 1);
              }),
              Expanded(
                child: Text(
                  '$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: DmTheme.parchment,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ),
              _spinBtn(Icons.add, () {
                if (value < max) onChanged(value + 1);
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _spinBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 22,
          height: double.infinity,
          alignment: Alignment.center,
          child: Icon(icon, size: 14, color: DmTheme.parchmentDim),
        ),
      );

  Widget _readOnlyField(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: DmTheme.label),
        const SizedBox(height: 2),
        Container(
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: DmTheme.inputBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: DmTheme.border),
          ),
          child: Text(value,
              style: const TextStyle(
                  color: DmTheme.gold,
                  fontSize: 13,
                  fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

// ── Ability score card ────────────────────────────────────────────────────────

class _AbilityCard extends StatelessWidget {
  final String abbr;
  final int score;
  final String modifier;
  final void Function(int) onChanged;

  const _AbilityCard({
    required this.abbr,
    required this.score,
    required this.modifier,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: BoxDecoration(
        color: DmTheme.cardBg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: DmTheme.border, width: 0.5),
      ),
      child: Column(
        children: [
          Text(abbr,
              style: const TextStyle(
                  color: DmTheme.gold,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1)),
          const SizedBox(height: 2),
          GestureDetector(
            onTap: () => _editScore(context),
            child: Text(
              '$score',
              style: const TextStyle(
                  color: DmTheme.parchment,
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(vertical: 2),
            height: 0.5,
            color: DmTheme.border,
          ),
          Text(
            modifier,
            style: const TextStyle(
                color: DmTheme.goldLight,
                fontSize: 12,
                fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  void _editScore(BuildContext context) {
    final ctrl = TextEditingController(text: '$score');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        title: Text('$abbr Score',
            style: const TextStyle(color: DmTheme.gold, fontSize: 14)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textAlign: TextAlign.center,
          style: const TextStyle(color: DmTheme.parchment, fontSize: 24),
          decoration: const InputDecoration(hintText: '1–30'),
          onSubmitted: (v) {
            final n = int.tryParse(v);
            if (n != null) onChanged(n.clamp(1, 30));
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              final n = int.tryParse(ctrl.text);
              if (n != null) onChanged(n.clamp(1, 30));
              Navigator.pop(context);
            },
            child: const Text('Set'),
          ),
        ],
      ),
    );
  }
}
