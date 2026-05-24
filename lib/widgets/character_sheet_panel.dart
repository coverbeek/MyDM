import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/character.dart';
import '../providers/game_provider.dart';
import '../screens/character_creator_screen.dart';
import '../services/character_defaults.dart';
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
      _ideals, _bonds, _flaws, _features, _backgroundFeature;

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
    _backgroundFeature = TextEditingController(text: _char.backgroundFeature);
    _provider.addListener(_onProviderChanged);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _scrollController.dispose();
    _provider.removeListener(_onProviderChanged); // safe: cached ref, no context needed
    for (final c in [
      _name, _race, _class, _subclass, _background, _alignment,
      _equippedArmor, _personalityTraits, _ideals, _bonds, _flaws,
      _features, _backgroundFeature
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
        _backgroundFeature.text = _char.backgroundFeature;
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _sectionLabel('CHARACTER'),
                  TextButton.icon(
                    onPressed: _openWizardEditor,
                    icon: const Icon(Icons.edit, size: 12),
                    label: const Text('Edit in Wizard', style: TextStyle(fontSize: 10)),
                    style: TextButton.styleFrom(
                      foregroundColor: DmTheme.goldDim,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      minimumSize: const Size(0, 24),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _applyDefaults,
                    icon: const Icon(Icons.auto_fix_high, size: 12),
                    label: const Text('Auto-fill', style: TextStyle(fontSize: 10)),
                    style: TextButton.styleFrom(
                      foregroundColor: DmTheme.goldDim,
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      minimumSize: const Size(0, 24),
                    ),
                  ),
                ],
              ),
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
              _sectionLabel('ATTACKS'),
              _attacksList(),

              const SizedBox(height: 10),
              _sectionLabel('SPECIAL ABILITIES'),
              _specialAbilitiesList(),

              const SizedBox(height: 10),
              _sectionLabel('SPELLS'),
              _spellsSection(),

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

              const SizedBox(height: 10),
              _sectionLabel('BACKGROUND'),
              _textField('Background Feature', _backgroundFeature,
                  (v) => _char.backgroundFeature = v, maxLines: 4),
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

  // ── Edit in Wizard ─────────────────────────────────────────────────────────

  Future<void> _openWizardEditor() async {
    final result = await Navigator.push<Character>(
      context,
      MaterialPageRoute(
        builder: (_) => CharacterCreatorScreen(character: _char),
      ),
    );
    if (result != null && mounted) {
      _provider.replaceCharacter(result);
    }
  }

  // ── Auto-fill defaults ─────────────────────────────────────────────────────

  void _applyDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        title: const Text('Auto-fill from Class & Race',
            style: TextStyle(color: DmTheme.gold, fontSize: 14)),
        content: const Text(
          'This will fill in empty sections (attacks, abilities, spell slots, '
          'background feature) based on your current class, race, and level. '
          'Existing content will not be overwritten.',
          style: TextStyle(color: DmTheme.parchmentDim, fontSize: 12),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Apply')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      CharacterDefaults.apply(_char);
      _backgroundFeature.text = _char.backgroundFeature;
    });
    _scheduleSave();
  }

  // ── Attacks ────────────────────────────────────────────────────────────────

  Widget _attacksList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._char.attacks.asMap().entries.map((entry) {
          final i = entry.key;
          final attack = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: InkWell(
              onTap: () => _showAttackDialog(i),
              borderRadius: BorderRadius.circular(4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: DmTheme.cardBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: DmTheme.border, width: 0.5),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Text(attack.name,
                          style: const TextStyle(
                              color: DmTheme.parchment,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                    _attackBadge(attack.attackBonus, DmTheme.bloodRedLight),
                    const SizedBox(width: 6),
                    _attackBadge(
                        '${attack.damage}${attack.damageType.isNotEmpty ? ' ${attack.damageType}' : ''}',
                        DmTheme.goldDim),
                    const SizedBox(width: 6),
                    Text(attack.range,
                        style: const TextStyle(
                            color: DmTheme.parchmentDim, fontSize: 10)),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() => _char.attacks.removeAt(i));
                        _scheduleSave();
                      },
                      child: const Icon(Icons.close,
                          size: 14, color: DmTheme.parchmentFaint),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        TextButton.icon(
          onPressed: () => _showAttackDialog(null),
          icon: const Icon(Icons.add, size: 14),
          label: const Text('Add attack', style: TextStyle(fontSize: 11)),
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

  Widget _attackBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: color.withOpacity(0.4), width: 0.5),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  void _showAttackDialog(int? index) {
    final attack = index != null ? _char.attacks[index] : AttackEntry();
    final nameCtrl = TextEditingController(text: attack.name);
    final bonusCtrl = TextEditingController(text: attack.attackBonus);
    final damageCtrl = TextEditingController(text: attack.damage);
    final typeCtrl = TextEditingController(text: attack.damageType);
    final rangeCtrl = TextEditingController(text: attack.range);
    final notesCtrl = TextEditingController(text: attack.notes);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        title: Text(index == null ? 'Add Attack' : 'Edit Attack',
            style: const TextStyle(color: DmTheme.gold, fontSize: 14)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            _dialogField('Name', nameCtrl),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _dialogField('Attack Bonus', bonusCtrl, hint: '+5')),
              const SizedBox(width: 8),
              Expanded(child: _dialogField('Damage', damageCtrl, hint: '1d8+3')),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: _dialogField('Damage Type', typeCtrl, hint: 'slashing')),
              const SizedBox(width: 8),
              Expanded(child: _dialogField('Range', rangeCtrl, hint: '5 ft')),
            ]),
            const SizedBox(height: 8),
            _dialogField('Notes', notesCtrl, maxLines: 2),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final updated = AttackEntry(
                name: nameCtrl.text.trim(),
                attackBonus: bonusCtrl.text.trim(),
                damage: damageCtrl.text.trim(),
                damageType: typeCtrl.text.trim(),
                range: rangeCtrl.text.trim(),
                notes: notesCtrl.text.trim(),
              );
              setState(() {
                if (index == null) {
                  _char.attacks.add(updated);
                } else {
                  _char.attacks[index] = updated;
                }
              });
              _scheduleSave();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ── Special Abilities ──────────────────────────────────────────────────────

  Widget _specialAbilitiesList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._char.specialAbilities.asMap().entries.map((entry) {
          final i = entry.key;
          final ability = entry.value;
          final hasUses = ability.maxUses > 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Container(
              decoration: BoxDecoration(
                color: DmTheme.cardBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: DmTheme.border, width: 0.5),
              ),
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                  title: Row(children: [
                    Expanded(
                      child: Text(ability.name,
                          style: const TextStyle(
                              color: DmTheme.parchment,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                    if (hasUses) ...[
                      ...List.generate(
                        ability.maxUses,
                        (j) => GestureDetector(
                          onTap: () {
                            setState(() {
                              _char.specialAbilities[i].uses =
                                  j < ability.uses ? ability.uses - 1 : j + 1;
                            });
                            _scheduleSave();
                          },
                          child: Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: j < ability.uses
                                  ? DmTheme.gold
                                  : Colors.transparent,
                              border:
                                  Border.all(color: DmTheme.goldDim, width: 1),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      if (ability.rechargeOn.isNotEmpty)
                        Text(ability.rechargeOn,
                            style: const TextStyle(
                                color: DmTheme.parchmentDim, fontSize: 9)),
                    ],
                    const SizedBox(width: 4),
                  ]),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    GestureDetector(
                      onTap: () => _showAbilityDialog(i),
                      child: const Icon(Icons.edit,
                          size: 14, color: DmTheme.parchmentFaint),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() => _char.specialAbilities.removeAt(i));
                        _scheduleSave();
                      },
                      child: const Icon(Icons.close,
                          size: 14, color: DmTheme.parchmentFaint),
                    ),
                  ]),
                  children: [
                    if (ability.description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                        child: Text(ability.description,
                            style: const TextStyle(
                                color: DmTheme.parchmentDim,
                                fontSize: 11,
                                height: 1.4)),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
        TextButton.icon(
          onPressed: () => _showAbilityDialog(null),
          icon: const Icon(Icons.add, size: 14),
          label:
              const Text('Add ability', style: TextStyle(fontSize: 11)),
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

  void _showAbilityDialog(int? index) {
    final ability =
        index != null ? _char.specialAbilities[index] : SpecialAbility();
    final nameCtrl = TextEditingController(text: ability.name);
    final descCtrl = TextEditingController(text: ability.description);
    final rechargeCtrl = TextEditingController(text: ability.rechargeOn);
    int maxUses = ability.maxUses < 0 ? 0 : ability.maxUses;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: DmTheme.cardBg,
          title: Text(index == null ? 'Add Ability' : 'Edit Ability',
              style: const TextStyle(color: DmTheme.gold, fontSize: 14)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _dialogField('Name', nameCtrl),
              const SizedBox(height: 8),
              _dialogField('Description', descCtrl, maxLines: 3),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Max Uses (0 = unlimited)',
                          style: DmTheme.label),
                      const SizedBox(height: 4),
                      Row(children: [
                        GestureDetector(
                          onTap: () => setDialogState(
                              () => maxUses = (maxUses - 1).clamp(0, 20)),
                          child: const Icon(Icons.remove_circle_outline,
                              size: 18, color: DmTheme.parchmentDim),
                        ),
                        const SizedBox(width: 8),
                        Text('$maxUses',
                            style: const TextStyle(
                                color: DmTheme.parchment, fontSize: 14)),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => setDialogState(
                              () => maxUses = (maxUses + 1).clamp(0, 20)),
                          child: const Icon(Icons.add_circle_outline,
                              size: 18, color: DmTheme.parchmentDim),
                        ),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                    child: _dialogField('Recharge', rechargeCtrl,
                        hint: 'Short Rest')),
              ]),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final updated = SpecialAbility(
                  name: nameCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  maxUses: maxUses == 0 ? -1 : maxUses,
                  uses: maxUses == 0 ? -1 : 0,
                  rechargeOn: rechargeCtrl.text.trim(),
                );
                setState(() {
                  if (index == null) {
                    _char.specialAbilities.add(updated);
                  } else {
                    _char.specialAbilities[index] = updated;
                  }
                });
                _scheduleSave();
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Spells ─────────────────────────────────────────────────────────────────

  Widget _spellsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Spellcasting header card
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: DmTheme.cardBg,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: DmTheme.border, width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('CASTING ABILITY', style: DmTheme.label),
                      const SizedBox(height: 4),
                      DropdownButton<String>(
                        value: _char.spellcastingAbility.isEmpty
                            ? null
                            : _char.spellcastingAbility,
                        hint: const Text('—',
                            style: TextStyle(color: DmTheme.parchmentDim)),
                        dropdownColor: DmTheme.cardBg,
                        style: const TextStyle(
                            color: DmTheme.parchment, fontSize: 12),
                        underline: const SizedBox(),
                        items: const ['INT', 'WIS', 'CHA']
                            .map((a) =>
                                DropdownMenuItem(value: a, child: Text(a)))
                            .toList(),
                        onChanged: (v) => _setString(
                            (x) => _char.spellcastingAbility = x, v ?? ''),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _readOnlyField(
                      'Spell Save DC',
                      _char.spellcastingAbility.isEmpty
                          ? '—'
                          : '${_char.spellSaveDC}'),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _readOnlyField(
                    'Spell Attack',
                    _char.spellcastingAbility.isEmpty
                        ? '—'
                        : _char.spellAttackBonus >= 0
                            ? '+${_char.spellAttackBonus}'
                            : '${_char.spellAttackBonus}',
                  ),
                ),
              ]),
              const SizedBox(height: 8),
              const Text('SPELL SLOTS', style: DmTheme.label),
              const SizedBox(height: 4),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(9, (i) {
                    final lvl = i + 1;
                    final max = _char.spellSlotsMax[i];
                    final cur = _char.spellSlotsCurrent[i];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Column(children: [
                        Text('${_ordinal(lvl)}',
                            style: const TextStyle(
                                color: DmTheme.parchmentDim,
                                fontSize: 9,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        GestureDetector(
                          onTap: () {
                            if (max == 0) return;
                            final next = cur < max ? cur + 1 : 0;
                            _setInt(
                                (x) => _char.spellSlotsCurrent[i] = x, next);
                          },
                          onLongPress: () => _editSpellSlots(i),
                          child: Container(
                            width: 36,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: cur > 0
                                  ? DmTheme.goldDim.withOpacity(0.2)
                                  : DmTheme.inputBg,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color:
                                    cur > 0 ? DmTheme.gold : DmTheme.border,
                                width: 0.5,
                              ),
                            ),
                            child: Text(
                              max == 0 ? '—' : '$cur/$max',
                              style: TextStyle(
                                  color: cur > 0
                                      ? DmTheme.gold
                                      : DmTheme.parchmentFaint,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ]),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Spells grouped by level
        ...List.generate(10, (level) {
          final levelEntries = _char.spells
              .asMap()
              .entries
              .where((e) => e.value.level == level)
              .toList();
          if (level > 0 &&
              levelEntries.isEmpty &&
              _char.spellSlotsMax[level - 1] == 0) {
            return const SizedBox.shrink();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  level == 0 ? 'CANTRIPS' : '${_ordinal(level).toUpperCase()} LEVEL',
                  style: const TextStyle(
                      color: DmTheme.parchmentDim,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1),
                ),
              ),
              ...levelEntries.map((entry) {
                final globalIdx = entry.key;
                final spell = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: InkWell(
                    onTap: () => _showSpellDetail(globalIdx),
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: DmTheme.cardBg,
                        borderRadius: BorderRadius.circular(4),
                        border:
                            Border.all(color: DmTheme.border, width: 0.5),
                      ),
                      child: Row(children: [
                        if (level > 0)
                          GestureDetector(
                            onTap: () {
                              setState(() => _char
                                  .spells[globalIdx].prepared =
                                  !_char.spells[globalIdx].prepared);
                              _scheduleSave();
                            },
                            child: Icon(
                              spell.prepared
                                  ? Icons.book
                                  : Icons.book_outlined,
                              size: 14,
                              color: spell.prepared
                                  ? DmTheme.gold
                                  : DmTheme.parchmentFaint,
                            ),
                          ),
                        if (level > 0) const SizedBox(width: 6),
                        Expanded(
                          child: Text(spell.name,
                              style: TextStyle(
                                  color: (level == 0 || spell.prepared)
                                      ? DmTheme.parchment
                                      : DmTheme.parchmentDim,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500)),
                        ),
                        if (spell.school.isNotEmpty)
                          Text(spell.school,
                              style: const TextStyle(
                                  color: DmTheme.parchmentDim,
                                  fontSize: 9)),
                        const SizedBox(width: 4),
                        if (spell.concentration)
                          _spellBadge('C', DmTheme.bloodRedLight),
                        if (spell.ritual) ...[
                          const SizedBox(width: 2),
                          _spellBadge('R', DmTheme.gold),
                        ],
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            setState(
                                () => _char.spells.removeAt(globalIdx));
                            _scheduleSave();
                          },
                          child: const Icon(Icons.close,
                              size: 14, color: DmTheme.parchmentFaint),
                        ),
                      ]),
                    ),
                  ),
                );
              }),
              TextButton.icon(
                onPressed: () => _showAddSpellDialog(level),
                icon: const Icon(Icons.add, size: 12),
                label: Text(
                    level == 0 ? 'Add cantrip' : 'Add spell',
                    style: const TextStyle(fontSize: 10)),
                style: TextButton.styleFrom(
                  foregroundColor: DmTheme.parchmentFaint,
                  padding: const EdgeInsets.only(left: 4),
                  alignment: Alignment.centerLeft,
                  minimumSize: const Size(0, 24),
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _spellBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  String _ordinal(int n) {
    const o = [
      '',
      '1st',
      '2nd',
      '3rd',
      '4th',
      '5th',
      '6th',
      '7th',
      '8th',
      '9th'
    ];
    return n >= 0 && n <= 9 ? o[n] : '$n';
  }

  void _editSpellSlots(int levelIndex) {
    final maxCtrl =
        TextEditingController(text: '${_char.spellSlotsMax[levelIndex]}');
    final curCtrl = TextEditingController(
        text: '${_char.spellSlotsCurrent[levelIndex]}');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: DmTheme.cardBg,
        title: Text('${_ordinal(levelIndex + 1)}-Level Spell Slots',
            style: const TextStyle(color: DmTheme.gold, fontSize: 14)),
        content: Row(children: [
          Expanded(
              child: _dialogField('Max', maxCtrl,
                  keyboardType: TextInputType.number)),
          const SizedBox(width: 8),
          Expanded(
              child: _dialogField('Current', curCtrl,
                  keyboardType: TextInputType.number)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final max = (int.tryParse(maxCtrl.text) ?? 0).clamp(0, 9);
              final cur = (int.tryParse(curCtrl.text) ?? 0).clamp(0, max);
              setState(() {
                _char.spellSlotsMax[levelIndex] = max;
                _char.spellSlotsCurrent[levelIndex] = cur;
              });
              _scheduleSave();
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showSpellDetail(int index) {
    final spell = _char.spells[index];
    showModalBottomSheet(
      context: context,
      backgroundColor: DmTheme.cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollCtrl) => SingleChildScrollView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: DmTheme.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _spellLevelColor(spell.level),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  spell.level == 0
                      ? 'Cantrip'
                      : '${_ordinal(spell.level)}-Level',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(spell.name,
                        style: const TextStyle(
                            color: DmTheme.gold,
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    if (spell.school.isNotEmpty)
                      Text(spell.school,
                          style: const TextStyle(
                              color: DmTheme.parchmentDim,
                              fontSize: 12,
                              fontStyle: FontStyle.italic)),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit,
                    color: DmTheme.parchmentDim, size: 18),
                onPressed: () {
                  Navigator.pop(context);
                  _showAddSpellDialog(spell.level, editIndex: index);
                },
              ),
            ]),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (spell.concentration)
                _spellTag('Concentration', DmTheme.bloodRedLight),
              if (spell.ritual) _spellTag('Ritual', DmTheme.gold),
              if (spell.level > 0 && spell.prepared)
                _spellTag('Prepared', DmTheme.hpGreenLight),
            ]),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: DmTheme.panelBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: DmTheme.border, width: 0.5),
              ),
              child: Row(children: [
                _spellStat('Casting Time', spell.castingTime),
                _spellStat('Range', spell.range),
                _spellStat('Duration', spell.duration),
              ]),
            ),
            if (spell.components.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Components: ',
                    style: TextStyle(
                        color: DmTheme.parchmentDim,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
                Expanded(
                    child: Text(spell.components,
                        style: const TextStyle(
                            color: DmTheme.parchment, fontSize: 11))),
              ]),
            ],
            if (spell.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Text(spell.description,
                  style: const TextStyle(
                      color: DmTheme.parchment, fontSize: 12, height: 1.5)),
            ],
            const SizedBox(height: 24),
          ]),
        ),
      ),
    );
  }

  Widget _spellTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: color.withOpacity(0.5), width: 0.5),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    );
  }

  Widget _spellStat(String label, String value) {
    return Expanded(
      child: Column(children: [
        Text(label,
            style: const TextStyle(
                color: DmTheme.parchmentDim,
                fontSize: 9,
                letterSpacing: 0.5)),
        const SizedBox(height: 2),
        Text(
          value.isEmpty ? '—' : value,
          textAlign: TextAlign.center,
          style: const TextStyle(
              color: DmTheme.parchment,
              fontSize: 11,
              fontWeight: FontWeight.w600),
        ),
      ]),
    );
  }

  Color _spellLevelColor(int level) {
    const colors = [
      Color(0xFF607D8B), // Cantrip
      Color(0xFF1565C0), // 1st
      Color(0xFF0097A7), // 2nd
      Color(0xFF2E7D32), // 3rd
      Color(0xFF9E9D24), // 4th
      Color(0xFFE65100), // 5th
      Color(0xFF6A1B9A), // 6th
      Color(0xFF880E4F), // 7th
      Color(0xFF37474F), // 8th
      Color(0xFF1A237E), // 9th
    ];
    return level < colors.length ? colors[level] : colors[0];
  }

  void _showAddSpellDialog(int defaultLevel, {int? editIndex}) {
    final spell = editIndex != null
        ? _char.spells[editIndex]
        : SpellEntry(level: defaultLevel);
    final nameCtrl = TextEditingController(text: spell.name);
    final schoolCtrl = TextEditingController(text: spell.school);
    final castingTimeCtrl = TextEditingController(text: spell.castingTime);
    final rangeCtrl = TextEditingController(text: spell.range);
    final durationCtrl = TextEditingController(text: spell.duration);
    final componentsCtrl = TextEditingController(text: spell.components);
    final descCtrl = TextEditingController(text: spell.description);
    int spellLevel = spell.level;
    bool concentration = spell.concentration;
    bool ritual = spell.ritual;
    bool prepared = spell.prepared;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: DmTheme.cardBg,
          title: Text(editIndex == null ? 'Add Spell' : 'Edit Spell',
              style: const TextStyle(color: DmTheme.gold, fontSize: 14)),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _dialogField('Spell Name', nameCtrl),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Level', style: DmTheme.label),
                        const SizedBox(height: 4),
                        DropdownButton<int>(
                          value: spellLevel,
                          dropdownColor: DmTheme.cardBg,
                          style: const TextStyle(
                              color: DmTheme.parchment, fontSize: 12),
                          underline: const SizedBox(),
                          items: [
                            const DropdownMenuItem(
                                value: 0, child: Text('Cantrip')),
                            ...List.generate(
                              9,
                              (i) => DropdownMenuItem(
                                value: i + 1,
                                child: Text('${_ordinal(i + 1)} Level'),
                              ),
                            ),
                          ],
                          onChanged: (v) =>
                              setDialogState(() => spellLevel = v ?? 0),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _dialogField('School', schoolCtrl,
                          hint: 'Evocation')),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                      child: _dialogField('Casting Time', castingTimeCtrl,
                          hint: '1 action')),
                  const SizedBox(width: 8),
                  Expanded(
                      child:
                          _dialogField('Range', rangeCtrl, hint: '30 ft')),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                      child: _dialogField('Duration', durationCtrl,
                          hint: 'Instantaneous')),
                  const SizedBox(width: 8),
                  Expanded(
                      child: _dialogField('Components', componentsCtrl,
                          hint: 'V, S, M')),
                ]),
                const SizedBox(height: 8),
                _dialogField('Description', descCtrl, maxLines: 4),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  _dialogCheckbox('Concentration', concentration,
                      (v) => setDialogState(() => concentration = v)),
                  _dialogCheckbox('Ritual', ritual,
                      (v) => setDialogState(() => ritual = v)),
                  if (spellLevel > 0)
                    _dialogCheckbox('Prepared', prepared,
                        (v) => setDialogState(() => prepared = v)),
                ]),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            TextButton(
              onPressed: () {
                final updated = SpellEntry(
                  name: nameCtrl.text.trim(),
                  level: spellLevel,
                  school: schoolCtrl.text.trim(),
                  castingTime: castingTimeCtrl.text.trim(),
                  range: rangeCtrl.text.trim(),
                  duration: durationCtrl.text.trim(),
                  components: componentsCtrl.text.trim(),
                  description: descCtrl.text.trim(),
                  concentration: concentration,
                  ritual: ritual,
                  prepared: prepared,
                );
                setState(() {
                  if (editIndex == null) {
                    _char.spells.add(updated);
                  } else {
                    _char.spells[editIndex] = updated;
                  }
                });
                _scheduleSave();
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Dialog helpers ─────────────────────────────────────────────────────────

  Widget _dialogField(
    String label,
    TextEditingController ctrl, {
    String hint = '',
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: DmTheme.label),
        const SizedBox(height: 4),
        TextField(
          controller: ctrl,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(color: DmTheme.parchment, fontSize: 12),
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          ),
        ),
      ],
    );
  }

  Widget _dialogCheckbox(
      String label, bool value, void Function(bool) onChanged) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 18,
        height: 18,
        child: Checkbox(
          value: value,
          onChanged: (v) => onChanged(v ?? false),
        ),
      ),
      const SizedBox(width: 4),
      Text(label, style: DmTheme.label),
    ]);
  }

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
