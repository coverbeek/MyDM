/// D&D 5e Player's Handbook data used by the character creator wizard.

// ── Model classes ─────────────────────────────────────────────────────────────

class DndRace {
  final String name;
  final String description;
  final Map<String, int> abilityBonuses;
  /// How many additional +1 ability bonuses the player may choose freely.
  final int extraBonuses;
  /// Stats excluded from the free-choice pool (e.g. CHA for Half-Elf).
  final List<String> extraBonusExclude;
  final int speed;
  final int darkvision; // feet, 0 if none
  final List<String> traits;

  const DndRace({
    required this.name,
    required this.description,
    required this.abilityBonuses,
    this.extraBonuses = 0,
    this.extraBonusExclude = const [],
    required this.speed,
    this.darkvision = 0,
    required this.traits,
  });
}

class DndClass {
  final String name;
  final String description;
  final int hitDie;
  final String primaryAbility;
  final List<String> savingThrows; // ability abbrs, e.g. ['STR', 'CON']
  final String armorProficiencies;
  final String weaponProficiencies;
  final List<String> skillPool;
  final int skillChoices;
  final String? spellcastingAbility;
  /// Starting armor type: 'none', 'leather', 'chain mail'
  final String startingArmor;
  final List<String> startingEquipment;

  const DndClass({
    required this.name,
    required this.description,
    required this.hitDie,
    required this.primaryAbility,
    required this.savingThrows,
    required this.armorProficiencies,
    required this.weaponProficiencies,
    required this.skillPool,
    required this.skillChoices,
    this.spellcastingAbility,
    this.startingArmor = 'none',
    required this.startingEquipment,
  });
}

class DndBackground {
  final String name;
  final String description;
  final List<String> skillProficiencies; // exactly 2
  final String featureName;
  final String featureDescription;
  final List<String> personalityTraits;
  final List<String> ideals;
  final List<String> bonds;
  final List<String> flaws;
  final List<String> startingEquipment;

  const DndBackground({
    required this.name,
    required this.description,
    required this.skillProficiencies,
    required this.featureName,
    required this.featureDescription,
    required this.personalityTraits,
    required this.ideals,
    required this.bonds,
    required this.flaws,
    required this.startingEquipment,
  });
}

// ── Static data ───────────────────────────────────────────────────────────────

class DndData {
  DndData._();

  // ── Races ──────────────────────────────────────────────────────────────────

  static const List<DndRace> races = [
    DndRace(
      name: 'Human',
      description: 'Versatile and ambitious, humans are the most widespread race, achieving greatness through sheer determination.',
      abilityBonuses: {'STR': 1, 'DEX': 1, 'CON': 1, 'INT': 1, 'WIS': 1, 'CHA': 1},
      speed: 30,
      traits: ['Extra Language: learn one additional language.'],
    ),
    DndRace(
      name: 'Variant Human',
      description: 'A flexible human build — gain a feat and bonuses to two chosen ability scores.',
      abilityBonuses: {},
      extraBonuses: 2,
      speed: 30,
      traits: [
        'Feat: gain one feat of your choice.',
        'Extra Language: learn one additional language.',
      ],
    ),
    DndRace(
      name: 'High Elf',
      description: 'Graceful and long-lived, high elves are attuned to magic and possess a razor-sharp intellect.',
      abilityBonuses: {'DEX': 2, 'INT': 1},
      speed: 30,
      darkvision: 60,
      traits: [
        'Fey Ancestry: advantage on saves vs. charm; immune to magical sleep.',
        'Trance: rest by meditating 4 hours instead of sleeping.',
        'Cantrip: know one wizard cantrip (INT based).',
        'Elf Weapon Training: proficiency with longsword, shortsword, shortbow, longbow.',
        'Extra Language: one extra language of your choice.',
      ],
    ),
    DndRace(
      name: 'Wood Elf',
      description: 'Reclusive and fleet-footed, wood elves dwell in ancient forests and are masters of stealth and archery.',
      abilityBonuses: {'DEX': 2, 'WIS': 1},
      speed: 35,
      darkvision: 60,
      traits: [
        'Fey Ancestry: advantage on saves vs. charm; immune to magical sleep.',
        'Trance: rest by meditating 4 hours.',
        'Elf Weapon Training: proficiency with longsword, shortsword, shortbow, longbow.',
        'Fleet of Foot: base speed 35 ft.',
        'Mask of the Wild: hide in lightly obscured natural terrain.',
      ],
    ),
    DndRace(
      name: 'Drow (Dark Elf)',
      description: 'Exiled to the Underdark, drow are graceful yet cunning elves who wield powerful innate magic.',
      abilityBonuses: {'DEX': 2, 'CHA': 1},
      speed: 30,
      darkvision: 120,
      traits: [
        'Fey Ancestry: advantage on saves vs. charm; immune to magical sleep.',
        'Sunlight Sensitivity: disadvantage on attack rolls and Perception in sunlight.',
        'Drow Magic: Dancing Lights cantrip; Faerie Fire and Darkness at higher levels (CHA based).',
        'Drow Weapon Training: proficiency with rapiers, shortswords, hand crossbows.',
      ],
    ),
    DndRace(
      name: 'Hill Dwarf',
      description: 'Stout and resilient, hill dwarves are renowned smiths and miners with unmatched toughness.',
      abilityBonuses: {'CON': 2, 'WIS': 1},
      speed: 25,
      darkvision: 60,
      traits: [
        'Dwarven Resilience: advantage on saves vs. poison; resistance to poison damage.',
        'Stonecunning: double proficiency on History checks about stonework.',
        'Combat Training: proficiency with battleaxe, handaxe, throwing hammer, warhammer.',
        'Tool Proficiency: Smith\'s, brewer\'s, or mason\'s tools.',
        'Dwarven Toughness: HP maximum increases by 1, then +1 each level.',
      ],
    ),
    DndRace(
      name: 'Mountain Dwarf',
      description: 'Powerfully built and battle-hardened, mountain dwarves are natural warriors accustomed to harsh terrain.',
      abilityBonuses: {'STR': 2, 'CON': 2},
      speed: 25,
      darkvision: 60,
      traits: [
        'Dwarven Resilience: advantage on saves vs. poison; resistance to poison damage.',
        'Stonecunning: double proficiency on History checks about stonework.',
        'Combat Training: proficiency with battleaxe, handaxe, throwing hammer, warhammer.',
        'Dwarven Armor Training: proficiency with light and medium armor.',
      ],
    ),
    DndRace(
      name: 'Lightfoot Halfling',
      description: 'Cheerful wanderers with extraordinary luck, lightfoot halflings are natural-born rogues and adventurers.',
      abilityBonuses: {'DEX': 2, 'CHA': 1},
      speed: 25,
      traits: [
        'Lucky: reroll 1s on attacks, ability checks, and saving throws.',
        'Brave: advantage on saves vs. being frightened.',
        'Halfling Nimbleness: move through spaces of larger creatures.',
        'Naturally Stealthy: hide behind creatures one size larger.',
      ],
    ),
    DndRace(
      name: 'Stout Halfling',
      description: 'Heartier than their lightfoot kin, stout halflings have dwarven blood and a natural resistance to poison.',
      abilityBonuses: {'DEX': 2, 'CON': 1},
      speed: 25,
      traits: [
        'Lucky: reroll 1s on attacks, ability checks, and saving throws.',
        'Brave: advantage on saves vs. being frightened.',
        'Halfling Nimbleness: move through spaces of larger creatures.',
        'Stout Resilience: advantage on saves vs. poison; resistance to poison damage.',
      ],
    ),
    DndRace(
      name: 'Dragonborn',
      description: 'Proud and honorable, dragonborn carry the might of dragons in their blood, granting them a devastating breath weapon.',
      abilityBonuses: {'STR': 2, 'CHA': 1},
      speed: 30,
      traits: [
        'Breath Weapon: exhale destructive energy (cone or line) as an action. 2d6 damage, CON save for half.',
        'Damage Resistance: resistance to the damage type of your draconic ancestry.',
        'Draconic Ancestry: choose a dragon type (acid, cold, fire, lightning, poison, etc.).',
      ],
    ),
    DndRace(
      name: 'Forest Gnome',
      description: 'Curious and inventive, forest gnomes form bonds with small animals and are naturally gifted illusionists.',
      abilityBonuses: {'INT': 2, 'DEX': 1},
      speed: 25,
      darkvision: 60,
      traits: [
        'Gnome Cunning: advantage on INT, WIS, and CHA saves against magic.',
        'Natural Illusionist: know the Minor Illusion cantrip (INT based).',
        'Speak with Small Beasts: communicate simple ideas to Small or smaller beasts.',
      ],
    ),
    DndRace(
      name: 'Rock Gnome',
      description: 'Inventive tinkerers, rock gnomes have a natural gift for clockwork and complex devices.',
      abilityBonuses: {'INT': 2, 'CON': 1},
      speed: 25,
      darkvision: 60,
      traits: [
        'Gnome Cunning: advantage on INT, WIS, and CHA saves against magic.',
        'Artificer\'s Lore: double proficiency on History checks about magic items, alchemical, and technological objects.',
        'Tinker: use tinker\'s tools to build tiny clockwork devices.',
      ],
    ),
    DndRace(
      name: 'Half-Elf',
      description: 'Blessed with elven grace and human adaptability, half-elves fit in nearly anywhere while fully belonging nowhere.',
      abilityBonuses: {'CHA': 2},
      extraBonuses: 2,
      extraBonusExclude: ['CHA'],
      speed: 30,
      darkvision: 60,
      traits: [
        'Fey Ancestry: advantage on saves vs. charm; immune to magical sleep.',
        'Skill Versatility: gain proficiency in two skills of your choice.',
      ],
    ),
    DndRace(
      name: 'Half-Orc',
      description: 'Powerful and tenacious, half-orcs combine orcish ferocity with human resilience, refusing to stay down in battle.',
      abilityBonuses: {'STR': 2, 'CON': 1},
      speed: 30,
      darkvision: 60,
      traits: [
        'Menacing: proficiency in Intimidation.',
        'Relentless Endurance: once per long rest, drop to 1 HP instead of 0.',
        'Savage Attacks: on a critical hit with a melee weapon, roll one damage die extra.',
      ],
    ),
    DndRace(
      name: 'Tiefling',
      description: 'Marked by an infernal legacy, tieflings bear the stigma of their demonic heritage along with potent magical gifts.',
      abilityBonuses: {'INT': 1, 'CHA': 2},
      speed: 30,
      darkvision: 60,
      traits: [
        'Hellish Resistance: resistance to fire damage.',
        'Infernal Legacy: Thaumaturgy cantrip; Hellish Rebuke (1/long rest) at 3rd; Darkness (1/long rest) at 5th.',
      ],
    ),
  ];

  // ── Classes ────────────────────────────────────────────────────────────────

  static const List<DndClass> classes = [
    DndClass(
      name: 'Barbarian',
      description: 'A fierce warrior of primitive background who can enter a battle rage.',
      hitDie: 12,
      primaryAbility: 'STR',
      savingThrows: ['STR', 'CON'],
      armorProficiencies: 'Light armor, medium armor, shields',
      weaponProficiencies: 'Simple weapons, martial weapons',
      skillPool: ['Animal Handling', 'Athletics', 'Intimidation', 'Nature', 'Perception', 'Survival'],
      skillChoices: 2,
      startingArmor: 'none',
      startingEquipment: [
        'Greataxe',
        '2× Handaxe',
        '4× Javelin',
        "Explorer's pack",
      ],
    ),
    DndClass(
      name: 'Bard',
      description: 'An inspiring magician whose power echoes the music of creation.',
      hitDie: 8,
      primaryAbility: 'CHA',
      savingThrows: ['DEX', 'CHA'],
      armorProficiencies: 'Light armor',
      weaponProficiencies: 'Simple weapons, hand crossbows, longswords, rapiers, shortswords',
      skillPool: ['Acrobatics', 'Animal Handling', 'Arcana', 'Athletics', 'Deception', 'History',
        'Insight', 'Intimidation', 'Investigation', 'Medicine', 'Nature', 'Perception',
        'Performance', 'Persuasion', 'Religion', 'Sleight of Hand', 'Stealth', 'Survival'],
      skillChoices: 3,
      spellcastingAbility: 'CHA',
      startingArmor: 'leather',
      startingEquipment: [
        'Rapier',
        "Diplomat's pack",
        'Lute',
        'Leather armor',
        'Dagger',
      ],
    ),
    DndClass(
      name: 'Cleric',
      description: 'A priestly champion who wields divine magic in service of a higher power.',
      hitDie: 8,
      primaryAbility: 'WIS',
      savingThrows: ['WIS', 'CHA'],
      armorProficiencies: 'Light armor, medium armor, shields',
      weaponProficiencies: 'Simple weapons',
      skillPool: ['History', 'Insight', 'Medicine', 'Persuasion', 'Religion'],
      skillChoices: 2,
      spellcastingAbility: 'WIS',
      startingArmor: 'chain mail',
      startingEquipment: [
        'Mace',
        'Chain mail',
        'Light crossbow',
        '20× Crossbow bolt',
        "Priest's pack",
        'Shield',
        'Holy symbol',
      ],
    ),
    DndClass(
      name: 'Druid',
      description: 'A priest of the Old Faith, wielding the powers of nature and adopting animal forms.',
      hitDie: 8,
      primaryAbility: 'WIS',
      savingThrows: ['INT', 'WIS'],
      armorProficiencies: 'Light armor, medium armor (non-metal), shields (non-metal)',
      weaponProficiencies: 'Clubs, daggers, darts, javelins, maces, quarterstaffs, scimitars, sickles, slings, spears',
      skillPool: ['Arcana', 'Animal Handling', 'Insight', 'Medicine', 'Nature', 'Perception', 'Religion', 'Survival'],
      skillChoices: 2,
      spellcastingAbility: 'WIS',
      startingArmor: 'leather',
      startingEquipment: [
        'Wooden shield',
        'Scimitar',
        'Leather armor',
        "Explorer's pack",
        'Druidic focus',
      ],
    ),
    DndClass(
      name: 'Fighter',
      description: 'A master of martial combat, skilled with a variety of weapons and armor.',
      hitDie: 10,
      primaryAbility: 'STR or DEX',
      savingThrows: ['STR', 'CON'],
      armorProficiencies: 'All armor, shields',
      weaponProficiencies: 'Simple weapons, martial weapons',
      skillPool: ['Acrobatics', 'Animal Handling', 'Athletics', 'History', 'Insight', 'Intimidation', 'Perception', 'Survival'],
      skillChoices: 2,
      startingArmor: 'chain mail',
      startingEquipment: [
        'Chain mail',
        'Longsword',
        'Shield',
        'Light crossbow',
        '20× Crossbow bolt',
        "Dungeoneer's pack",
      ],
    ),
    DndClass(
      name: 'Monk',
      description: 'A master of martial arts, harnessing the power of the body in pursuit of physical and spiritual perfection.',
      hitDie: 8,
      primaryAbility: 'DEX & WIS',
      savingThrows: ['STR', 'DEX'],
      armorProficiencies: 'None',
      weaponProficiencies: 'Simple weapons, shortswords',
      skillPool: ['Acrobatics', 'Athletics', 'History', 'Insight', 'Religion', 'Stealth'],
      skillChoices: 2,
      startingArmor: 'none',
      startingEquipment: [
        'Shortsword',
        "Dungeoneer's pack",
        '10× Dart',
      ],
    ),
    DndClass(
      name: 'Paladin',
      description: 'A holy warrior bound by a sacred oath to fight evil and protect the innocent.',
      hitDie: 10,
      primaryAbility: 'STR & CHA',
      savingThrows: ['WIS', 'CHA'],
      armorProficiencies: 'All armor, shields',
      weaponProficiencies: 'Simple weapons, martial weapons',
      skillPool: ['Athletics', 'Insight', 'Intimidation', 'Medicine', 'Persuasion', 'Religion'],
      skillChoices: 2,
      spellcastingAbility: 'CHA',
      startingArmor: 'chain mail',
      startingEquipment: [
        'Longsword',
        'Shield',
        '5× Javelin',
        "Priest's pack",
        'Chain mail',
        'Holy symbol',
      ],
    ),
    DndClass(
      name: 'Ranger',
      description: 'A warrior who uses martial prowess and nature magic to combat threats on the edges of civilization.',
      hitDie: 10,
      primaryAbility: 'DEX & WIS',
      savingThrows: ['STR', 'DEX'],
      armorProficiencies: 'Light armor, medium armor, shields',
      weaponProficiencies: 'Simple weapons, martial weapons',
      skillPool: ['Animal Handling', 'Athletics', 'Insight', 'Investigation', 'Nature', 'Perception', 'Stealth', 'Survival'],
      skillChoices: 3,
      spellcastingAbility: 'WIS',
      startingArmor: 'chain mail',
      startingEquipment: [
        'Chain mail',
        'Longbow',
        '20× Arrow',
        '2× Shortsword',
        "Dungeoneer's pack",
      ],
    ),
    DndClass(
      name: 'Rogue',
      description: 'A scoundrel who uses stealth and trickery to overcome obstacles and enemies.',
      hitDie: 8,
      primaryAbility: 'DEX',
      savingThrows: ['DEX', 'INT'],
      armorProficiencies: 'Light armor',
      weaponProficiencies: 'Simple weapons, hand crossbows, longswords, rapiers, shortswords',
      skillPool: ['Acrobatics', 'Athletics', 'Deception', 'Insight', 'Intimidation',
        'Investigation', 'Perception', 'Performance', 'Persuasion', 'Sleight of Hand', 'Stealth'],
      skillChoices: 4,
      startingArmor: 'leather',
      startingEquipment: [
        'Rapier',
        'Shortbow',
        '20× Arrow',
        "Burglar's pack",
        'Leather armor',
        '2× Dagger',
        "Thieves' tools",
      ],
    ),
    DndClass(
      name: 'Sorcerer',
      description: 'A spellcaster who draws on inherent magic from a gift or bloodline.',
      hitDie: 6,
      primaryAbility: 'CHA',
      savingThrows: ['CON', 'CHA'],
      armorProficiencies: 'None',
      weaponProficiencies: 'Daggers, darts, slings, quarterstaffs, light crossbows',
      skillPool: ['Arcana', 'Deception', 'Insight', 'Intimidation', 'Persuasion', 'Religion'],
      skillChoices: 2,
      spellcastingAbility: 'CHA',
      startingArmor: 'none',
      startingEquipment: [
        'Light crossbow',
        '20× Crossbow bolt',
        'Arcane focus',
        "Dungeoneer's pack",
        '2× Dagger',
      ],
    ),
    DndClass(
      name: 'Warlock',
      description: 'A wielder of magic derived from a bargain with an extraplanar entity.',
      hitDie: 8,
      primaryAbility: 'CHA',
      savingThrows: ['WIS', 'CHA'],
      armorProficiencies: 'Light armor',
      weaponProficiencies: 'Simple weapons',
      skillPool: ['Arcana', 'Deception', 'History', 'Intimidation', 'Investigation', 'Nature', 'Religion'],
      skillChoices: 2,
      spellcastingAbility: 'CHA',
      startingArmor: 'leather',
      startingEquipment: [
        'Light crossbow',
        '20× Crossbow bolt',
        'Arcane focus',
        "Scholar's pack",
        'Leather armor',
        'Simple weapon',
        '2× Dagger',
      ],
    ),
    DndClass(
      name: 'Wizard',
      description: 'A scholarly magic-user capable of manipulating the structures of reality through arcane spellcasting.',
      hitDie: 6,
      primaryAbility: 'INT',
      savingThrows: ['INT', 'WIS'],
      armorProficiencies: 'None',
      weaponProficiencies: 'Daggers, darts, slings, quarterstaffs, light crossbows',
      skillPool: ['Arcana', 'History', 'Insight', 'Investigation', 'Medicine', 'Religion'],
      skillChoices: 2,
      spellcastingAbility: 'INT',
      startingArmor: 'none',
      startingEquipment: [
        'Quarterstaff',
        'Arcane focus',
        "Scholar's pack",
        'Spellbook',
      ],
    ),
  ];

  // ── Backgrounds ────────────────────────────────────────────────────────────

  static const List<DndBackground> backgrounds = [
    DndBackground(
      name: 'Acolyte',
      description: 'You have spent your life in the service of a temple, learning sacred rites and interacting with the divine.',
      skillProficiencies: ['Insight', 'Religion'],
      featureName: 'Shelter of the Faithful',
      featureDescription: 'You command the respect of those who share your faith. You and your companions can receive free healing and care at temples of your deity.',
      personalityTraits: [
        'I idolize a particular hero of my faith and constantly refer to their deeds.',
        'I see omens in every event and action — the gods try to speak to us.',
        'Nothing can shake my optimistic attitude.',
        'I am tolerant of other faiths and respect the worship of other gods.',
      ],
      ideals: [
        'Tradition: ancient traditions must be preserved. (Lawful)',
        'Charity: I always try to help those in need. (Good)',
        'Power: I hope to one day rise to the top of my faith\'s hierarchy. (Lawful)',
        'Faith: I trust that my deity will guide my actions. (Lawful)',
      ],
      bonds: [
        'I would die to recover an ancient relic of my faith.',
        'I will someday get revenge on those who destroyed my temple.',
        'Everything I do is in service to the common people.',
      ],
      flaws: [
        'I judge others harshly, and myself even more so.',
        'I put too much trust in the powerful to protect the meek.',
        'My piety sometimes leads me to blindly trust those who invoke my deity.',
      ],
      startingEquipment: ['Holy symbol', 'Prayer book', '5× stick of incense', 'Vestments', 'Common clothes', '15 gp'],
    ),
    DndBackground(
      name: 'Charlatan',
      description: 'You have always had a talent for disguise and deception, using them to get what you want.',
      skillProficiencies: ['Deception', 'Sleight of Hand'],
      featureName: 'False Identity',
      featureDescription: 'You have a second identity, complete with documentation and disguises. You can also forge documents given a suitable example.',
      personalityTraits: [
        'I fall in and out of love easily, and am always pursuing someone.',
        'I have a joke for every occasion, especially when humor is inappropriate.',
        'Flattery is my preferred trick for getting what I want.',
        'I\'m a born gambler who can\'t resist taking a risk for potential gain.',
      ],
      ideals: [
        'Independence: I am a free spirit — no one tells me what to do. (Chaotic)',
        'Fairness: I never target people who can\'t afford to lose. (Lawful)',
        'Creativity: I never run the same con twice. (Chaotic)',
        'Aspiration: I\'m going to prove I\'m the greatest charlatan who ever lived. (Any)',
      ],
      bonds: [
        'I fleeced the wrong person and must work to resolve the harm I caused.',
        'Everything I do is to protect my family.',
        'I owe everything to my mentor — a terrible person who taught me valuable things.',
      ],
      flaws: [
        'I can\'t resist a pretty face.',
        'I\'m convinced no one could ever fool me the way I fool others.',
        'I\'m too greedy for my own good.',
      ],
      startingEquipment: ['Fine clothes', 'Disguise kit', "Con tools (forgery kit)", '15 gp'],
    ),
    DndBackground(
      name: 'Criminal',
      description: 'You are an experienced criminal with a history of breaking the law.',
      skillProficiencies: ['Deception', 'Stealth'],
      featureName: 'Criminal Contact',
      featureDescription: 'You have a reliable and trustworthy contact who acts as your liaison to a network of criminals. Messages can reach your contact over great distances.',
      personalityTraits: [
        'I always have a plan for when things go wrong.',
        'I am always calm, no matter the situation — I never raise my voice.',
        'The first thing I do in a new place is note the exits.',
        'I would rather make a new friend than an enemy.',
      ],
      ideals: [
        'Honor: I don\'t steal from others in the trade. (Lawful)',
        'Freedom: Chains are meant to be broken. (Chaotic)',
        'Greed: I will do what it takes to become wealthy. (Evil)',
        'Redemption: There\'s a spark of good in everyone. (Good)',
      ],
      bonds: [
        'I\'m trying to pay off an old debt I owe to a dangerous patron.',
        'My ill-gotten gains go to support my family.',
        'Something important was taken from me, and I aim to steal it back.',
      ],
      flaws: [
        'When I see something valuable, I can\'t think of anything but how to steal it.',
        'I turn tail and run when things look bad.',
        'An innocent person is in prison for a crime I committed.',
      ],
      startingEquipment: ['Crowbar', 'Dark common clothes with hood', "Thieves' tools", '15 gp'],
    ),
    DndBackground(
      name: 'Entertainer',
      description: 'You thrive in front of an audience, bringing smiles to faces and coins to your purse.',
      skillProficiencies: ['Acrobatics', 'Performance'],
      featureName: 'By Popular Demand',
      featureDescription: 'You can always find a place to perform in establishments that host entertainment, earning enough for a modest lifestyle plus free lodging.',
      personalityTraits: [
        'I know a story relevant to almost every situation.',
        'Whenever I come to a new place, I collect local songs and tales.',
        'I\'m a hopeless romantic, always searching for that special someone.',
        'I love a good insult, even when it\'s directed at me.',
      ],
      ideals: [
        'Beauty: the world is enriched by beauty. (Good)',
        'Creativity: I never perform the same show twice. (Chaotic)',
        'People: I like seeing the smiles on people\'s faces. (Neutral)',
        'Honesty: Art should reflect the soul — raw and unfiltered. (Any)',
      ],
      bonds: [
        'My instrument is my most treasured possession — it carries memories.',
        'Someone stole my mentor\'s lute, and I will find it.',
        'I want to be famous, whatever it takes.',
      ],
      flaws: [
        'I\'ll do anything to win fame and renown.',
        'I\'m a sucker for a pretty face.',
        'A scandal prevents me from returning home. That will one day be my downfall.',
      ],
      startingEquipment: ['Musical instrument', "Entertainer's costume", "Entertainer's pack", '15 gp'],
    ),
    DndBackground(
      name: 'Folk Hero',
      description: 'You come from a humble social rank, but the people consider you a hero.',
      skillProficiencies: ['Animal Handling', 'Survival'],
      featureName: 'Rustic Hospitality',
      featureDescription: 'Since you come from common folk, you fit in among them with ease. They will shelter you from authorities, though they will not risk their lives.',
      personalityTraits: [
        'I judge people by their actions, not their words.',
        'If someone is in trouble, I\'m always ready to lend help.',
        'When I set my mind to something, I follow through no matter what.',
        'I misuse long words in an attempt to sound smarter.',
      ],
      ideals: [
        'Respect: people deserve to be treated with dignity. (Good)',
        'Fairness: no one should get preferential treatment before the law. (Lawful)',
        'Freedom: tyrants must not be allowed to oppress the people. (Chaotic)',
        'Sincerity: there\'s no good in pretending to be something I\'m not. (Neutral)',
      ],
      bonds: [
        'I have a family, but I have no idea where they are.',
        'I worked the land, I love the land, and I will protect the land.',
        'A proud noble once gave me a horrible beating, and I will take my revenge.',
      ],
      flaws: [
        'The tyrant who rules my land will stop at nothing to see me killed.',
        'I\'m convinced of the significance of my destiny and blind to my shortcomings.',
        'The people who knew me when I was young know my shameful secret.',
      ],
      startingEquipment: ["Artisan's tools (one type)", 'Shovel', 'Iron pot', 'Common clothes', '10 gp'],
    ),
    DndBackground(
      name: 'Guild Artisan',
      description: 'You are a member of an artisan\'s guild, skilled in a particular field and possessing contacts in that trade.',
      skillProficiencies: ['Insight', 'Persuasion'],
      featureName: 'Guild Membership',
      featureDescription: 'Fellow guild members will provide you lodging and food, and guild connections help you navigate political and legal problems in cities.',
      personalityTraits: [
        'I believe that anything worth doing is worth doing right.',
        'I\'m rude to people who slack off or do a poor job.',
        'I like to talk at length about my profession.',
        'I don\'t part with my money easily and will haggle tirelessly.',
      ],
      ideals: [
        'Community: it is the duty of all to strengthen the bonds of community. (Lawful)',
        'Generosity: my talents were given to me to help others. (Good)',
        'Freedom: everyone should be free to pursue their own livelihood. (Chaotic)',
        'Aspiration: I work hard to be the best there is at my craft. (Any)',
      ],
      bonds: [
        'The workshop where I learned my trade is the most important place in the world.',
        'I owe my guild a great debt for forging me into the person I am today.',
        'I will get revenge on the criminal organization that stole my masterpiece.',
      ],
      flaws: [
        'I\'ll do anything to get my hands on something rare or priceless.',
        'I\'m quick to assume someone is trying to cheat me.',
        'No one must ever learn that I stole money from guild coffers.',
      ],
      startingEquipment: ["Artisan's tools (one type)", "Traveler's clothes", 'Letter of introduction', '15 gp'],
    ),
    DndBackground(
      name: 'Hermit',
      description: 'You lived in seclusion — either in a monastery or out in the wilds — for a formative part of your life.',
      skillProficiencies: ['Medicine', 'Religion'],
      featureName: 'Discovery',
      featureDescription: 'Your extended hermitage gave you access to a unique and powerful revelation — work with your DM to determine this discovery.',
      personalityTraits: [
        'I\'ve been isolated so long I rarely speak, preferring gestures and expression.',
        'I am utterly serene even in the face of disaster.',
        'The leader of my community had something wise to say on every topic.',
        'I feel tremendous empathy for all who suffer.',
      ],
      ideals: [
        'Greater Good: my gifts are meant to be shared with all. (Good)',
        'Logic: emotions must not cloud our logical thinking. (Lawful)',
        'Free Thinking: inquiry and curiosity are pillars of progress. (Chaotic)',
        'Self-Knowledge: if you know yourself, there\'s nothing left to know. (Any)',
      ],
      bonds: [
        'Nothing is more important than the other members of my order.',
        'I entered seclusion to hide from those who might still be hunting me.',
        'I am still seeking the enlightenment I pursued in seclusion.',
      ],
      flaws: [
        'Now that I\'ve returned, I find the bustle of society frantic and distracting.',
        'I like keeping secrets and won\'t share them without cause.',
        'I harbor dark and bloodthirsty thoughts — my isolation bred them.',
      ],
      startingEquipment: ['Scroll case with notes', 'Winter blanket', 'Common clothes', 'Herbalism kit', '5 gp'],
    ),
    DndBackground(
      name: 'Noble',
      description: 'You understand wealth, power, and privilege through birth into a life of luxury.',
      skillProficiencies: ['History', 'Persuasion'],
      featureName: 'Position of Privilege',
      featureDescription: 'People are inclined to think the best of you due to your noble birth. You are welcome in high society and can secure audiences with local nobles.',
      personalityTraits: [
        'My eloquent flattery makes everyone I talk to feel like the most important person in the world.',
        'I take great pains to always look my best.',
        'I don\'t like getting my hands dirty, and I won\'t be caught dead in a low-class tavern.',
        'Despite my noble birth, I do not place myself above others — we all have the same blood.',
      ],
      ideals: [
        'Responsibility: it is my duty to respect the authority of those above me. (Lawful)',
        'Independence: I must prove that I can handle myself without others\' coddling. (Chaotic)',
        'Noble Obligation: it is my duty to protect those beneath my station. (Good)',
        'Power: if I can attain more power, no one will tell me what to do. (Evil)',
      ],
      bonds: [
        'I will face any challenge to win the approval of my family.',
        'My house\'s alliance with another noble family must be sustained.',
        'Nothing is more important than my family — I will protect them.',
      ],
      flaws: [
        'I secretly believe everyone is beneath me.',
        'I hide a truly scandalous secret that could ruin my family forever.',
        'I too often hear veiled insults and have a quick temper as a result.',
      ],
      startingEquipment: ['Fine clothes', 'Signet ring', 'Scroll of pedigree', '25 gp'],
    ),
    DndBackground(
      name: 'Outlander',
      description: 'You grew up in the wilds, far from civilization and its rules and regulations.',
      skillProficiencies: ['Athletics', 'Survival'],
      featureName: 'Wanderer',
      featureDescription: 'You have an excellent memory for maps and geography, and you can always find food and fresh water for yourself and up to five others each day in the wild.',
      personalityTraits: [
        'I\'m driven by a wanderlust that led me away from home.',
        'I watch over my friends as if they were cubs to be protected.',
        'I once ran 25 miles without stopping to warn a village of an approaching horde.',
        'I have a lesson for every situation, drawn from observing nature.',
      ],
      ideals: [
        'Change: Life is like the seasons — in constant change. (Chaotic)',
        'Greater Good: it is each person\'s responsibility to make the most happiness. (Good)',
        'Honor: if I dishonor myself, I dishonor my whole clan. (Lawful)',
        'Glory: I must earn glory in battle for my clan to respect me. (Any)',
      ],
      bonds: [
        'My family, clan, or tribe is the most important thing in my life.',
        'An elder of my clan gave me my first weapon, and I carry it everywhere.',
        'I will bring terrible wrath upon the evildoers who destroyed my homeland.',
      ],
      flaws: [
        'I am too enamored of ale, wine, and other intoxicants.',
        'There\'s no room for caution in a life lived to the fullest.',
        'I remember every insult and will ultimately seek revenge.',
      ],
      startingEquipment: ["Staff", "Hunting trap", 'Trophy from an animal kill', "Traveler's clothes", '10 gp'],
    ),
    DndBackground(
      name: 'Sage',
      description: 'You spent years learning the lore of the multiverse, gaining a wealth of arcane knowledge.',
      skillProficiencies: ['Arcana', 'History'],
      featureName: 'Researcher',
      featureDescription: 'When you don\'t know a piece of lore, you know where and from whom to find it — a library, university, or learned sage.',
      personalityTraits: [
        'I use polysyllabic words that convey the impression of great erudition.',
        'I\'ve read every book in the world\'s greatest libraries — or so I like to say.',
        'I\'m used to helping those who aren\'t as clever as myself.',
        'There\'s nothing I like more than a good mystery.',
      ],
      ideals: [
        'Knowledge: the path to power and self-improvement is through knowledge. (Neutral)',
        'Beauty: what is beautiful points us beyond itself toward what is true. (Good)',
        'Logic: emotions must not cloud our logical thinking. (Lawful)',
        'Power: knowledge is the path to power and domination. (Evil)',
      ],
      bonds: [
        'It is my duty to protect my students.',
        'I have an ancient text that holds terrible secrets.',
        'I\'ve been searching my whole life for the answer to a certain question.',
      ],
      flaws: [
        'I am easily distracted by the promise of information.',
        'Most people scream and run when they see a demon — I stop and take notes.',
        'Unlocking ancient mysteries is worth the cost — even other people\'s lives.',
      ],
      startingEquipment: ['Bottle of black ink', 'Quill', 'Small knife', 'Letter from a dead colleague', "Scholar's pack", '10 gp'],
    ),
    DndBackground(
      name: 'Sailor',
      description: 'You sailed on a seagoing vessel for years, weathering storms and battling pirates.',
      skillProficiencies: ['Athletics', 'Perception'],
      featureName: "Ship's Passage",
      featureDescription: 'When you need to, you can secure free passage on a sailing ship for yourself and your companions.',
      personalityTraits: [
        'My friends know they can rely on me, no matter what.',
        'I work hard so that I can play hard when work is done.',
        'I enjoy sailing into new ports and making new friends over a flagon of ale.',
        'I stretch the truth for the sake of a good story.',
      ],
      ideals: [
        'Respect: the thing that keeps a ship together is mutual respect. (Good)',
        'Fairness: we all do the work, so we all share in the rewards. (Lawful)',
        'Freedom: the sea is freedom — the freedom to go anywhere. (Chaotic)',
        'Mastery: I\'m a predator, and other ships are my prey. (Evil)',
      ],
      bonds: [
        'I\'m loyal to my captain first, everything else second.',
        'The ship is most important — crewmates and captains come and go.',
        'I\'ll always remember my first ship and crew — and avenge those who died.',
      ],
      flaws: [
        'I follow orders even when I think they\'re wrong.',
        'I\'ll say anything to avoid having to do extra work.',
        'Once someone questions my courage, I never back down no matter the odds.',
      ],
      startingEquipment: ['Belaying pin (club)', '50 ft silk rope', 'Lucky charm', 'Common clothes', '10 gp'],
    ),
    DndBackground(
      name: 'Soldier',
      description: 'War has been your life for as long as you care to remember, having trained as a youth and seen actual combat.',
      skillProficiencies: ['Athletics', 'Intimidation'],
      featureName: 'Military Rank',
      featureDescription: 'Soldiers loyal to your former military organization recognize your rank and defer to you. You can invoke your rank to exert influence over them.',
      personalityTraits: [
        'I\'m always polite and respectful.',
        'I\'m haunted by memories of war. I wake screaming in the night.',
        'I\'ve lost too many friends to get close to more — I don\'t form attachments.',
        'I\'m full of inspiring and cautionary tales from my military experience.',
      ],
      ideals: [
        'Greater Good: our lot is to lay down our lives in defense of others. (Good)',
        'Responsibility: I do what I must and obey just authority. (Lawful)',
        'Independence: when people follow orders blindly, they embrace evil. (Chaotic)',
        'Might: in life as in war, the stronger force wins. (Evil)',
      ],
      bonds: [
        'I would still lay down my life for the people I served with.',
        'Someone saved my life on the battlefield; I owe them a debt.',
        'My honor is my life.',
      ],
      flaws: [
        'The monstrous villain destroyed my unit — I\'ll stop at nothing to find them.',
        'I obey the law even if the law causes misery.',
        'I\'d rather eat my armor than admit when I\'m wrong.',
      ],
      startingEquipment: ['Insignia of rank', 'Trophy from a fallen enemy', 'Set of bone dice', 'Common clothes', '10 gp'],
    ),
    DndBackground(
      name: 'Urchin',
      description: 'You grew up on the streets alone, orphaned, and poor — surviving by your own wits.',
      skillProficiencies: ['Sleight of Hand', 'Stealth'],
      featureName: 'City Secrets',
      featureDescription: 'You know the secret patterns and hidden passages of cities. You and companions you guide can travel between city locations twice as fast as normal.',
      personalityTraits: [
        'I hide scraps of food and trinkets away in my pockets.',
        'I ask a lot of questions.',
        'I like to squeeze into small places where no one else can get to me.',
        'I sleep with my back to a wall or tree, with everything I own close by.',
      ],
      ideals: [
        'Respect: people deserve to be treated with dignity. (Good)',
        'Community: we have to take care of each other. (Lawful)',
        'Change: the low are lifted up and the mighty fall. (Chaotic)',
        'Retribution: the rich need to be brought down a peg. (Evil)',
      ],
      bonds: [
        'My town or city is my home and I\'ll fight to defend it.',
        'I sponsor an orphanage to keep others from suffering what I did.',
        'I owe my survival to another urchin who taught me to live on the streets.',
      ],
      flaws: [
        'Gold seems like a lot of money to me — I\'ll do almost anything for more.',
        'By my code, I never reveal my sources.',
        'It\'s not stealing if I need it more than someone else.',
      ],
      startingEquipment: ['Small knife', 'Map of home city', 'Pet mouse', 'Token from parents', 'Common clothes', '10 gp'],
    ),
  ];

  // ── Helpers ────────────────────────────────────────────────────────────────

  static const List<String> alignments = [
    'Lawful Good', 'Neutral Good', 'Chaotic Good',
    'Lawful Neutral', 'True Neutral', 'Chaotic Neutral',
    'Lawful Evil', 'Neutral Evil', 'Chaotic Evil',
  ];

  static const List<int> standardArray = [15, 14, 13, 12, 10, 8];

  static const Map<int, int> pointBuyCost = {
    8: 0, 9: 1, 10: 2, 11: 3, 12: 4, 13: 5, 14: 7, 15: 9,
  };

  static const int pointBuyBudget = 27;

  static const List<String> statAbbrs = ['STR', 'DEX', 'CON', 'INT', 'WIS', 'CHA'];

  static const Map<String, String> statNames = {
    'STR': 'Strength',
    'DEX': 'Dexterity',
    'CON': 'Constitution',
    'INT': 'Intelligence',
    'WIS': 'Wisdom',
    'CHA': 'Charisma',
  };
}
