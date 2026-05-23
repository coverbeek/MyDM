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
  })  : skillProficiencies = skillProficiencies ?? {},
        savingThrowProficiencies = savingThrowProficiencies ?? {},
        inventory = inventory ?? [];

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
