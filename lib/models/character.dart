// ── Attack entry ────────────────────────────────────────────────────────────

class AttackEntry {
  String name;
  String attackBonus;
  String damage;
  String damageType;
  String range;
  String notes;

  AttackEntry({
    this.name = '',
    this.attackBonus = '+0',
    this.damage = '1d4',
    this.damageType = '',
    this.range = '5 ft',
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'attackBonus': attackBonus,
        'damage': damage,
        'damageType': damageType,
        'range': range,
        'notes': notes,
      };

  factory AttackEntry.fromJson(Map<String, dynamic> j) => AttackEntry(
        name: j['name'] ?? '',
        attackBonus: j['attackBonus'] ?? '+0',
        damage: j['damage'] ?? '1d4',
        damageType: j['damageType'] ?? '',
        range: j['range'] ?? '5 ft',
        notes: j['notes'] ?? '',
      );
}

// ── Spell entry ───────────────────────────────────────────────────────────────

class SpellEntry {
  String name;
  int level; // 0 = cantrip
  String school;
  String castingTime;
  String range;
  String duration;
  String components;
  String description;
  bool prepared;
  bool concentration;
  bool ritual;

  SpellEntry({
    this.name = '',
    this.level = 0,
    this.school = '',
    this.castingTime = '1 action',
    this.range = '',
    this.duration = 'Instantaneous',
    this.components = '',
    this.description = '',
    this.prepared = false,
    this.concentration = false,
    this.ritual = false,
  });

  String get levelLabel {
    if (level == 0) return 'Cantrip';
    const o = ['', '1st', '2nd', '3rd', '4th', '5th', '6th', '7th', '8th', '9th'];
    return level <= 9 ? '\${o[level]}-level' : 'Unknown';
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'level': level,
        'school': school,
        'castingTime': castingTime,
        'range': range,
        'duration': duration,
        'components': components,
        'description': description,
        'prepared': prepared,
        'concentration': concentration,
        'ritual': ritual,
      };

  factory SpellEntry.fromJson(Map<String, dynamic> j) => SpellEntry(
        name: j['name'] ?? '',
        level: j['level'] ?? 0,
        school: j['school'] ?? '',
        castingTime: j['castingTime'] ?? '1 action',
        range: j['range'] ?? '',
        duration: j['duration'] ?? 'Instantaneous',
        components: j['components'] ?? '',
        description: j['description'] ?? '',
        prepared: j['prepared'] ?? false,
        concentration: j['concentration'] ?? false,
        ritual: j['ritual'] ?? false,
      );
}

// ── Special ability ───────────────────────────────────────────────────────────

class SpecialAbility {
  String name;
  String description;
  int uses;        // current remaining (-1 = unlimited/passive)
  int maxUses;     // total available  (-1 = unlimited/passive)
  String rechargeOn; // 'Short Rest', 'Long Rest', 'Dawn', ''

  SpecialAbility({
    this.name = '',
    this.description = '',
    this.uses = -1,
    this.maxUses = -1,
    this.rechargeOn = '',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'uses': uses,
        'maxUses': maxUses,
        'rechargeOn': rechargeOn,
      };

  factory SpecialAbility.fromJson(Map<String, dynamic> j) => SpecialAbility(
        name: j['name'] ?? '',
        description: j['description'] ?? '',
        uses: j['uses'] ?? -1,
        maxUses: j['maxUses'] ?? -1,
        rechargeOn: j['rechargeOn'] ?? '',
      );
}

// ── Character ─────────────────────────────────────────────────────────────────

class Character {
  String name;
  String race;
  String characterClass;
  String subclass;
  int level;
  String background;
  String alignment;

  // Ability scores
  int strength;
  int dexterity;
  int constitution;
  int intelligence;
  int wisdom;
  int charisma;

  // HP
  int maxHp;
  int currentHp;
  int temporaryHp;

  // Combat
  int armorClass;
  int speed;

  // Death saves
  int deathSaveSuccesses;
  int deathSaveFailures;

  // Currency
  int cp, sp, ep, gp, pp;

  // Proficiencies
  Set<String> skillProficiencies;
  Set<String> savingThrowProficiencies;
  bool hasInspiration;
  int experiencePoints;

  // Equipment & inventory
  List<String> inventory;
  String equippedArmor;

  // Flavour text
  String personalityTraits;
  String ideals;
  String bonds;
  String flaws;
  String featuresAndTraits;
  String backgroundFeature;

  // Spellcasting
  String spellcastingAbility; // 'INT', 'WIS', 'CHA', or ''
  List<int> spellSlotsMax;     // indices 0–8 → levels 1–9
  List<int> spellSlotsCurrent;

  // Extended lists
  List<AttackEntry> attacks;
  List<SpellEntry> spells;
  List<SpecialAbility> specialAbilities;

  Character({
    this.name = '',
    this.race = '',
    this.characterClass = '',
    this.subclass = '',
    this.level = 1,
    this.background = '',
    this.alignment = 'True Neutral',
    this.strength = 10,
    this.dexterity = 10,
    this.constitution = 10,
    this.intelligence = 10,
    this.wisdom = 10,
    this.charisma = 10,
    this.maxHp = 10,
    this.currentHp = 10,
    this.temporaryHp = 0,
    this.armorClass = 10,
    this.speed = 30,
    this.deathSaveSuccesses = 0,
    this.deathSaveFailures = 0,
    this.cp = 0,
    this.sp = 0,
    this.ep = 0,
    this.gp = 0,
    this.pp = 0,
    Set<String>? skillProficiencies,
    Set<String>? savingThrowProficiencies,
    this.hasInspiration = false,
    this.experiencePoints = 0,
    List<String>? inventory,
    this.equippedArmor = '',
    this.personalityTraits = '',
    this.ideals = '',
    this.bonds = '',
    this.flaws = '',
    this.featuresAndTraits = '',
    this.backgroundFeature = '',
    this.spellcastingAbility = '',
    List<int>? spellSlotsMax,
    List<int>? spellSlotsCurrent,
    List<AttackEntry>? attacks,
    List<SpellEntry>? spells,
    List<SpecialAbility>? specialAbilities,
  })  : skillProficiencies = skillProficiencies ?? {},
        savingThrowProficiencies = savingThrowProficiencies ?? {},
        inventory = inventory ?? [],
        spellSlotsMax = spellSlotsMax ?? List.filled(9, 0),
        spellSlotsCurrent = spellSlotsCurrent ?? List.filled(9, 0),
        attacks = attacks ?? [],
        spells = spells ?? [],
        specialAbilities = specialAbilities ?? [];

  // ── Computed ────────────────────────────────────────────────────────────────

  int get proficiencyBonus {
    if (level < 5) return 2;
    if (level < 9) return 3;
    if (level < 13) return 4;
    if (level < 17) return 5;
    return 6;
  }

  static int abilityModifier(int score) => ((score - 10) / 2).floor();

  int get strMod => abilityModifier(strength);
  int get dexMod => abilityModifier(dexterity);
  int get conMod => abilityModifier(constitution);
  int get intMod => abilityModifier(intelligence);
  int get wisMod => abilityModifier(wisdom);
  int get chaMod => abilityModifier(charisma);

  int get spellSaveDC =>
      8 + proficiencyBonus + _abilityModForAbbr(spellcastingAbility);
  int get spellAttackBonus =>
      proficiencyBonus + _abilityModForAbbr(spellcastingAbility);
  int _abilityModForAbbr(String abbr) => switch (abbr) {
        'STR' => strMod,
        'DEX' => dexMod,
        'CON' => conMod,
        'INT' => intMod,
        'WIS' => wisMod,
        'CHA' => chaMod,
        _ => 0,
      };

  int get passivePerception => 10 + skillBonus('Perception');
  int get initiative => dexMod;

  int skillBonus(String skill) {
    final base = _skillBase(skill);
    return skillProficiencies.contains(skill) ? base + proficiencyBonus : base;
  }

  int _skillBase(String skill) {
    switch (skill) {
      case 'Athletics':
        return strMod;
      case 'Acrobatics':
      case 'Sleight of Hand':
      case 'Stealth':
        return dexMod;
      case 'Arcana':
      case 'History':
      case 'Investigation':
      case 'Nature':
      case 'Religion':
        return intMod;
      case 'Animal Handling':
      case 'Insight':
      case 'Medicine':
      case 'Perception':
      case 'Survival':
        return wisMod;
      case 'Deception':
      case 'Intimidation':
      case 'Performance':
      case 'Persuasion':
        return chaMod;
      default:
        return 0;
    }
  }

  int savingThrowBonus(String abbr) {
    final base = switch (abbr) {
      'STR' => strMod,
      'DEX' => dexMod,
      'CON' => conMod,
      'INT' => intMod,
      'WIS' => wisMod,
      'CHA' => chaMod,
      _ => 0,
    };
    return savingThrowProficiencies.contains(abbr) ? base + proficiencyBonus : base;
  }

  // ── Summary for system prompt ───────────────────────────────────────────────

  String toSummary() {
    final b = StringBuffer();
    if (name.isNotEmpty) b.writeln('Name: $name');
    if (race.isNotEmpty) b.write('Race: $race  ');
    if (characterClass.isNotEmpty) {
      b.write('Class: $characterClass');
      if (subclass.isNotEmpty) b.write(' ($subclass)');
      b.write('  Level: $level');
    }
    b.writeln();
    if (background.isNotEmpty) b.write('Background: $background  ');
    if (alignment.isNotEmpty) b.writeln('Alignment: $alignment');
    b.writeln(
        'HP: $currentHp/$maxHp (Temp: $temporaryHp)  AC: $armorClass  '
        'Initiative: ${_signed(initiative)}  Speed: ${speed}ft');
    b.writeln(
        'STR $strength(${_signed(strMod)}) '
        'DEX $dexterity(${_signed(dexMod)}) '
        'CON $constitution(${_signed(conMod)}) '
        'INT $intelligence(${_signed(intMod)}) '
        'WIS $wisdom(${_signed(wisMod)}) '
        'CHA $charisma(${_signed(chaMod)})');
    b.writeln(
        'Proficiency Bonus: +$proficiencyBonus  Passive Perception: $passivePerception  XP: $experiencePoints');
    if (inventory.isNotEmpty) b.writeln('Inventory: ${inventory.join(', ')}');
    if (featuresAndTraits.isNotEmpty) b.writeln('Features: $featuresAndTraits');
    if (attacks.isNotEmpty) {
      final s = attacks.map((a) => '${a.name} ${a.attackBonus}/${a.damage} ${a.damageType}').join(', ');
      b.writeln('Attacks: $s');
    }
    if (specialAbilities.isNotEmpty) {
      b.writeln('Special Abilities: ${specialAbilities.map((a) => a.name).join(', ')}');
    }
    if (spells.isNotEmpty) {
      final prepared = spells.where((s) => s.prepared || s.level == 0).map((s) => s.name);
      if (prepared.isNotEmpty) b.writeln('Prepared Spells: ${prepared.join(', ')}');
    }
    return b.toString();
  }

  static String _signed(int n) => n >= 0 ? '+$n' : '$n';

  // ── JSON ────────────────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'name': name,
        'race': race,
        'characterClass': characterClass,
        'subclass': subclass,
        'level': level,
        'background': background,
        'alignment': alignment,
        'strength': strength,
        'dexterity': dexterity,
        'constitution': constitution,
        'intelligence': intelligence,
        'wisdom': wisdom,
        'charisma': charisma,
        'maxHp': maxHp,
        'currentHp': currentHp,
        'temporaryHp': temporaryHp,
        'armorClass': armorClass,
        'speed': speed,
        'deathSaveSuccesses': deathSaveSuccesses,
        'deathSaveFailures': deathSaveFailures,
        'cp': cp,
        'sp': sp,
        'ep': ep,
        'gp': gp,
        'pp': pp,
        'skillProficiencies': skillProficiencies.toList(),
        'savingThrowProficiencies': savingThrowProficiencies.toList(),
        'hasInspiration': hasInspiration,
        'experiencePoints': experiencePoints,
        'inventory': inventory,
        'equippedArmor': equippedArmor,
        'personalityTraits': personalityTraits,
        'ideals': ideals,
        'bonds': bonds,
        'flaws': flaws,
        'featuresAndTraits': featuresAndTraits,
        'backgroundFeature': backgroundFeature,
        'spellcastingAbility': spellcastingAbility,
        'spellSlotsMax': spellSlotsMax,
        'spellSlotsCurrent': spellSlotsCurrent,
        'attacks': attacks.map((a) => a.toJson()).toList(),
        'spells': spells.map((s) => s.toJson()).toList(),
        'specialAbilities': specialAbilities.map((a) => a.toJson()).toList(),
      };

  factory Character.fromJson(Map<String, dynamic> j) => Character(
        name: j['name'] ?? '',
        race: j['race'] ?? '',
        characterClass: j['characterClass'] ?? '',
        subclass: j['subclass'] ?? '',
        level: j['level'] ?? 1,
        background: j['background'] ?? '',
        alignment: j['alignment'] ?? 'True Neutral',
        strength: j['strength'] ?? 10,
        dexterity: j['dexterity'] ?? 10,
        constitution: j['constitution'] ?? 10,
        intelligence: j['intelligence'] ?? 10,
        wisdom: j['wisdom'] ?? 10,
        charisma: j['charisma'] ?? 10,
        maxHp: j['maxHp'] ?? 10,
        currentHp: j['currentHp'] ?? 10,
        temporaryHp: j['temporaryHp'] ?? 0,
        armorClass: j['armorClass'] ?? 10,
        speed: j['speed'] ?? 30,
        deathSaveSuccesses: j['deathSaveSuccesses'] ?? 0,
        deathSaveFailures: j['deathSaveFailures'] ?? 0,
        cp: j['cp'] ?? 0,
        sp: j['sp'] ?? 0,
        ep: j['ep'] ?? 0,
        gp: j['gp'] ?? 0,
        pp: j['pp'] ?? 0,
        skillProficiencies: Set<String>.from(j['skillProficiencies'] ?? []),
        savingThrowProficiencies:
            Set<String>.from(j['savingThrowProficiencies'] ?? []),
        hasInspiration: j['hasInspiration'] ?? false,
        experiencePoints: j['experiencePoints'] ?? 0,
        inventory: List<String>.from(j['inventory'] ?? []),
        equippedArmor: j['equippedArmor'] ?? '',
        personalityTraits: j['personalityTraits'] ?? '',
        ideals: j['ideals'] ?? '',
        bonds: j['bonds'] ?? '',
        flaws: j['flaws'] ?? '',
        featuresAndTraits: j['featuresAndTraits'] ?? '',
        backgroundFeature: j['backgroundFeature'] ?? '',
        spellcastingAbility: j['spellcastingAbility'] ?? '',
        spellSlotsMax: j['spellSlotsMax'] != null
            ? List<int>.from((j['spellSlotsMax'] as List).map((e) => e as int))
            : List.filled(9, 0),
        spellSlotsCurrent: j['spellSlotsCurrent'] != null
            ? List<int>.from((j['spellSlotsCurrent'] as List).map((e) => e as int))
            : List.filled(9, 0),
        attacks: (j['attacks'] as List? ?? [])
            .map((e) => AttackEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        spells: (j['spells'] as List? ?? [])
            .map((e) => SpellEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        specialAbilities: (j['specialAbilities'] as List? ?? [])
            .map((e) => SpecialAbility.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  // ── Skills list ─────────────────────────────────────────────────────────────

  static const List<String> allSkills = [
    'Acrobatics',
    'Animal Handling',
    'Arcana',
    'Athletics',
    'Deception',
    'History',
    'Insight',
    'Intimidation',
    'Investigation',
    'Medicine',
    'Nature',
    'Perception',
    'Performance',
    'Persuasion',
    'Religion',
    'Sleight of Hand',
    'Stealth',
    'Survival',
  ];

  static const List<String> savingThrowAbbrs = [
    'STR',
    'DEX',
    'CON',
    'INT',
    'WIS',
    'CHA',
  ];
}
