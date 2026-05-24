import '../models/character.dart';

/// Provides D&D 5e defaults derived purely from class / race / level.
/// Only fills fields that are currently empty / zero — never overwrites
/// content the user has already entered.
class CharacterDefaults {
  // ── Public entry point ────────────────────────────────────────────────────

  static void apply(Character char) {
    // 1. Spellcasting ability (sets it first so bonus calcs below are correct)
    if (char.spellcastingAbility.isEmpty) {
      final sa = _spellcastingAbility(char.characterClass);
      if (sa.isNotEmpty) char.spellcastingAbility = sa;
    }

    // 2. Spell slots
    if (char.spellSlotsMax.every((s) => s == 0)) {
      final slots = _spellSlots(char.characterClass, char.level);
      for (int i = 0; i < 9; i++) {
        char.spellSlotsMax[i] = slots[i];
        if (char.spellSlotsCurrent[i] == 0) char.spellSlotsCurrent[i] = slots[i];
      }
    }

    // 3. Attacks
    if (char.attacks.isEmpty) char.attacks.addAll(_suggestAttacks(char));

    // 4. Special abilities
    if (char.specialAbilities.isEmpty) {
      char.specialAbilities.addAll(_suggestAbilities(char));
    }

    // 5. Background feature
    if (char.backgroundFeature.isEmpty) {
      char.backgroundFeature = _backgroundFeature(char.background);
    }
  }

  // ── Spellcasting ability ──────────────────────────────────────────────────

  static String _spellcastingAbility(String characterClass) {
    final cls = characterClass.toLowerCase();
    if (['wizard', 'artificer'].any(cls.contains)) return 'INT';
    if (['cleric', 'druid', 'ranger'].any(cls.contains)) return 'WIS';
    if (['bard', 'paladin', 'sorcerer', 'warlock'].any(cls.contains)) return 'CHA';
    return '';
  }

  // ── Spell slots ───────────────────────────────────────────────────────────

  static List<int> _spellSlots(String characterClass, int level) {
    final cls = characterClass.toLowerCase();
    if (cls.contains('warlock')) return _warlockSlots(level);
    if (['paladin', 'ranger', 'artificer'].any(cls.contains)) {
      return _halfCasterSlots(level);
    }
    if (['wizard', 'cleric', 'druid', 'bard', 'sorcerer'].any(cls.contains)) {
      return _fullCasterSlots(level);
    }
    return List.filled(9, 0);
  }

  // [lv1, lv2, … lv9] spell slots
  static const _fullCaster = [
    [2, 0, 0, 0, 0, 0, 0, 0, 0],
    [3, 0, 0, 0, 0, 0, 0, 0, 0],
    [4, 2, 0, 0, 0, 0, 0, 0, 0],
    [4, 3, 0, 0, 0, 0, 0, 0, 0],
    [4, 3, 2, 0, 0, 0, 0, 0, 0],
    [4, 3, 3, 0, 0, 0, 0, 0, 0],
    [4, 3, 3, 1, 0, 0, 0, 0, 0],
    [4, 3, 3, 2, 0, 0, 0, 0, 0],
    [4, 3, 3, 3, 1, 0, 0, 0, 0],
    [4, 3, 3, 3, 2, 0, 0, 0, 0],
    [4, 3, 3, 3, 2, 1, 0, 0, 0],
    [4, 3, 3, 3, 2, 1, 0, 0, 0],
    [4, 3, 3, 3, 2, 1, 1, 0, 0],
    [4, 3, 3, 3, 2, 1, 1, 0, 0],
    [4, 3, 3, 3, 2, 1, 1, 1, 0],
    [4, 3, 3, 3, 2, 1, 1, 1, 0],
    [4, 3, 3, 3, 2, 1, 1, 1, 1],
    [4, 3, 3, 3, 3, 1, 1, 1, 1],
    [4, 3, 3, 3, 3, 2, 1, 1, 1],
    [4, 3, 3, 3, 3, 2, 2, 1, 1],
  ];

  static const _halfCaster = [
    [0, 0, 0, 0, 0, 0, 0, 0, 0],
    [2, 0, 0, 0, 0, 0, 0, 0, 0],
    [3, 0, 0, 0, 0, 0, 0, 0, 0],
    [3, 0, 0, 0, 0, 0, 0, 0, 0],
    [4, 2, 0, 0, 0, 0, 0, 0, 0],
    [4, 2, 0, 0, 0, 0, 0, 0, 0],
    [4, 3, 0, 0, 0, 0, 0, 0, 0],
    [4, 3, 0, 0, 0, 0, 0, 0, 0],
    [4, 3, 2, 0, 0, 0, 0, 0, 0],
    [4, 3, 2, 0, 0, 0, 0, 0, 0],
    [4, 3, 3, 0, 0, 0, 0, 0, 0],
    [4, 3, 3, 0, 0, 0, 0, 0, 0],
    [4, 3, 3, 1, 0, 0, 0, 0, 0],
    [4, 3, 3, 1, 0, 0, 0, 0, 0],
    [4, 3, 3, 2, 0, 0, 0, 0, 0],
    [4, 3, 3, 2, 0, 0, 0, 0, 0],
    [4, 3, 3, 3, 1, 0, 0, 0, 0],
    [4, 3, 3, 3, 1, 0, 0, 0, 0],
    [4, 3, 3, 3, 2, 0, 0, 0, 0],
    [4, 3, 3, 3, 2, 0, 0, 0, 0],
  ];

  static List<int> _fullCasterSlots(int level) =>
      List<int>.from(_fullCaster[level.clamp(1, 20) - 1]);

  static List<int> _halfCasterSlots(int level) =>
      List<int>.from(_halfCaster[level.clamp(1, 20) - 1]);

  // Warlock pact magic: all slots at one level, short-rest recharge
  static List<int> _warlockSlots(int level) {
    final slotLvl = level >= 9
        ? 5
        : level >= 7
            ? 4
            : level >= 5
                ? 3
                : level >= 3
                    ? 2
                    : 1;
    final numSlots = level >= 11
        ? 3
        : level >= 2
            ? 2
            : 1;
    final slots = List.filled(9, 0);
    slots[slotLvl - 1] = numSlots;
    return slots;
  }

  // ── Default attacks ───────────────────────────────────────────────────────

  static List<AttackEntry> _suggestAttacks(Character char) {
    final cls = char.characterClass.toLowerCase();
    if (cls.isEmpty) return [];

    final prof = char.proficiencyBonus;
    final str = char.strMod;
    final dex = char.dexMod;
    final spa = char.spellAttackBonus;
    final spdc = char.spellSaveDC;
    final lvl = char.level;

    String s(int n) => n >= 0 ? '+$n' : '$n';
    String dmgMod(int mod) => mod >= 0 ? '+$mod' : '$mod';
    String cantripDmg(String die) {
      final mult = lvl < 5
          ? 1
          : lvl < 11
              ? 2
              : lvl < 17
                  ? 3
                  : 4;
      return '$mult$die';
    }

    if (['fighter', 'barbarian', 'paladin'].any(cls.contains)) {
      return [
        AttackEntry(
          name: 'Longsword',
          attackBonus: s(prof + str),
          damage: '1d8${dmgMod(str)}',
          damageType: 'slashing',
          range: '5 ft',
        ),
        if (cls.contains('barbarian') || cls.contains('fighter'))
          AttackEntry(
            name: 'Handaxe',
            attackBonus: s(prof + str),
            damage: '1d6${dmgMod(str)}',
            damageType: 'slashing',
            range: '5 ft / 20/60 ft (thrown)',
          ),
      ];
    }

    if (cls.contains('rogue')) {
      final sneakDice = (lvl + 1) ~/ 2;
      return [
        AttackEntry(
          name: 'Shortsword',
          attackBonus: s(prof + dex),
          damage: '1d6${dmgMod(dex)}',
          damageType: 'piercing',
          range: '5 ft',
          notes: 'Sneak Attack: +${sneakDice}d6 when applicable',
        ),
        AttackEntry(
          name: 'Hand Crossbow',
          attackBonus: s(prof + dex),
          damage: '1d6${dmgMod(dex)}',
          damageType: 'piercing',
          range: '30/120 ft',
          notes: 'Sneak Attack: +${sneakDice}d6 when applicable',
        ),
      ];
    }

    if (cls.contains('ranger')) {
      return [
        AttackEntry(
          name: 'Longbow',
          attackBonus: s(prof + dex),
          damage: '1d8${dmgMod(dex)}',
          damageType: 'piercing',
          range: '150/600 ft',
        ),
        AttackEntry(
          name: 'Shortsword',
          attackBonus: s(prof + dex),
          damage: '1d6${dmgMod(dex)}',
          damageType: 'piercing',
          range: '5 ft',
        ),
      ];
    }

    if (cls.contains('monk')) {
      final best = str >= dex ? str : dex;
      final die = lvl < 5
          ? '1d4'
          : lvl < 11
              ? '1d6'
              : lvl < 17
                  ? '1d8'
                  : '1d10';
      return [
        AttackEntry(
          name: 'Unarmed Strike',
          attackBonus: s(prof + best),
          damage: '$die${dmgMod(best)}',
          damageType: 'bludgeoning',
          range: '5 ft',
        ),
        AttackEntry(
          name: 'Shortsword',
          attackBonus: s(prof + best),
          damage: '1d6${dmgMod(best)}',
          damageType: 'piercing',
          range: '5 ft',
        ),
      ];
    }

    if (cls.contains('bard')) {
      final best = dex >= str ? dex : str;
      return [
        AttackEntry(
          name: 'Rapier',
          attackBonus: s(prof + best),
          damage: '1d8${dmgMod(best)}',
          damageType: 'piercing',
          range: '5 ft',
        ),
      ];
    }

    if (cls.contains('cleric')) {
      return [
        AttackEntry(
          name: 'Mace',
          attackBonus: s(prof + str),
          damage: '1d6${dmgMod(str)}',
          damageType: 'bludgeoning',
          range: '5 ft',
        ),
        AttackEntry(
          name: 'Sacred Flame',
          attackBonus: '— (DEX save DC $spdc)',
          damage: '${cantripDmg("d8")}',
          damageType: 'radiant',
          range: '60 ft',
          notes: 'Cantrip — target makes DEX save',
        ),
      ];
    }

    if (cls.contains('druid')) {
      return [
        AttackEntry(
          name: 'Quarterstaff',
          attackBonus: s(prof + str),
          damage: '1d6${dmgMod(str)}',
          damageType: 'bludgeoning',
          range: '5 ft',
        ),
        AttackEntry(
          name: 'Shillelagh',
          attackBonus: s(spa),
          damage: '1d8${dmgMod(char.wisMod)}',
          damageType: 'bludgeoning',
          range: '5 ft',
          notes: 'Cantrip — cast as bonus action to imbue weapon',
        ),
      ];
    }

    if (cls.contains('wizard')) {
      return [
        AttackEntry(
          name: 'Dagger',
          attackBonus: s(prof + dex),
          damage: '1d4${dmgMod(dex)}',
          damageType: 'piercing',
          range: '5 ft / 20/60 ft',
        ),
        AttackEntry(
          name: 'Fire Bolt',
          attackBonus: s(spa),
          damage: cantripDmg('d10'),
          damageType: 'fire',
          range: '120 ft',
          notes: 'Cantrip — spell attack roll',
        ),
      ];
    }

    if (cls.contains('sorcerer')) {
      return [
        AttackEntry(
          name: 'Dagger',
          attackBonus: s(prof + dex),
          damage: '1d4${dmgMod(dex)}',
          damageType: 'piercing',
          range: '5 ft / 20/60 ft',
        ),
        AttackEntry(
          name: 'Fire Bolt',
          attackBonus: s(spa),
          damage: cantripDmg('d10'),
          damageType: 'fire',
          range: '120 ft',
          notes: 'Cantrip — spell attack roll',
        ),
      ];
    }

    if (cls.contains('warlock')) {
      return [
        AttackEntry(
          name: 'Eldritch Blast',
          attackBonus: s(spa),
          damage: cantripDmg('d10'),
          damageType: 'force',
          range: '120 ft',
          notes: 'Cantrip — spell attack roll',
        ),
        AttackEntry(
          name: 'Dagger',
          attackBonus: s(prof + dex),
          damage: '1d4${dmgMod(dex)}',
          damageType: 'piercing',
          range: '5 ft / 20/60 ft',
        ),
      ];
    }

    // Generic fallback
    return [
      AttackEntry(
        name: 'Weapon Attack',
        attackBonus: s(prof + str),
        damage: '1d8${dmgMod(str)}',
        damageType: 'slashing',
        range: '5 ft',
      ),
    ];
  }

  // ── Special abilities ─────────────────────────────────────────────────────

  static List<SpecialAbility> _suggestAbilities(Character char) {
    final cls = char.characterClass.toLowerCase();
    final race = char.race.toLowerCase();
    final lvl = char.level;
    final abilities = <SpecialAbility>[];

    // ── Race ────────────────────────────────────────────────────────────────
    if (race.contains('dwarf')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Darkvision',
          description: 'See in dim light within 60 ft as bright light, in darkness as dim light.',
        ),
        SpecialAbility(
          name: 'Dwarven Resilience',
          description: 'Advantage on saving throws against poison; resistance to poison damage.',
        ),
        SpecialAbility(
          name: 'Stonecunning',
          description: 'Whenever you make a History check related to stonework, add double your proficiency bonus.',
        ),
      ]);
    } else if (race.contains('elf')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Darkvision',
          description: 'See in dim light within 60 ft as bright light, in darkness as dim light.',
        ),
        SpecialAbility(
          name: 'Fey Ancestry',
          description: "Advantage on saves against being charmed. Magic can't put you to sleep.",
        ),
        SpecialAbility(
          name: 'Trance',
          description: "You don't need sleep; instead meditate for 4 hours (equivalent to 8 hours of rest).",
        ),
      ]);
    } else if (race.contains('halfling')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Lucky',
          description: 'When you roll a 1 on an attack, ability check, or saving throw, reroll and use the new result.',
        ),
        SpecialAbility(
          name: 'Brave',
          description: 'Advantage on saving throws against being frightened.',
        ),
        SpecialAbility(
          name: 'Halfling Nimbleness',
          description: 'You can move through the space of any creature larger than you.',
        ),
      ]);
    } else if (race.contains('gnome')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Darkvision',
          description: 'See in dim light within 60 ft as bright light.',
        ),
        SpecialAbility(
          name: 'Gnome Cunning',
          description: 'Advantage on all Intelligence, Wisdom, and Charisma saving throws against magic.',
        ),
      ]);
    } else if (race.contains('half-orc') || race.contains('halforc')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Darkvision',
          description: 'See in dim light within 60 ft as bright light.',
        ),
        SpecialAbility(
          name: 'Relentless Endurance',
          maxUses: 1,
          uses: 1,
          rechargeOn: 'Long Rest',
          description: 'When reduced to 0 HP but not killed, drop to 1 HP instead.',
        ),
        SpecialAbility(
          name: 'Savage Attacks',
          description: 'On a critical hit with a melee weapon, roll one damage die an extra time.',
        ),
      ]);
    } else if (race.contains('tiefling')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Darkvision',
          description: 'See in dim light within 60 ft as bright light.',
        ),
        SpecialAbility(
          name: 'Hellish Resistance',
          description: 'Resistance to fire damage.',
        ),
        SpecialAbility(
          name: 'Infernal Legacy',
          description: 'You know the Thaumaturgy cantrip. At 3rd level, cast Hellish Rebuke once per long rest. At 5th level, cast Darkness once per long rest.',
        ),
      ]);
    } else if (race.contains('dragonborn')) {
      final spdc = char.spellSaveDC > 8 ? char.spellSaveDC : 8 + char.proficiencyBonus + char.conMod;
      abilities.addAll([
        SpecialAbility(
          name: 'Breath Weapon',
          maxUses: 1,
          uses: 1,
          rechargeOn: 'Short Rest',
          description: 'As an action, exhale destructive energy in a 15-ft cone (or 30-ft line). DC $spdc saving throw; on fail take ${lvl < 6 ? "2d6" : lvl < 11 ? "3d6" : lvl < 16 ? "4d6" : "5d6"} damage (half on success).',
        ),
        SpecialAbility(
          name: 'Damage Resistance',
          description: 'Resistance to the damage type associated with your draconic ancestry.',
        ),
      ]);
    } else if (race.contains('human')) {
      abilities.add(SpecialAbility(
        name: 'Extra Language',
        description: 'You can speak, read, and write one extra language of your choice.',
      ));
    }

    // ── Class ────────────────────────────────────────────────────────────────
    if (cls.contains('barbarian')) {
      final rages = lvl < 3
          ? 2
          : lvl < 6
              ? 3
              : lvl < 12
                  ? 4
                  : lvl < 17
                      ? 5
                      : lvl < 20
                          ? 6
                          : -1;
      final rageDmg = lvl < 9
          ? 2
          : lvl < 16
              ? 3
              : 4;
      abilities.addAll([
        SpecialAbility(
          name: 'Rage',
          maxUses: rages,
          uses: rages,
          rechargeOn: 'Long Rest',
          description:
              'Bonus action: rage for 1 minute. While raging — advantage on STR checks & saves, +$rageDmg damage on STR melee attacks, resistance to bludgeoning/piercing/slashing. Ends if you take no damage or attack each turn.',
        ),
        SpecialAbility(
          name: 'Unarmored Defense',
          description: 'While not wearing armor: AC = 10 + DEX mod + CON mod.',
        ),
      ]);
      if (lvl >= 2) {
        abilities.add(SpecialAbility(
          name: 'Reckless Attack',
          description: 'On your first attack, gain advantage on melee STR attacks this turn; attackers also have advantage against you until your next turn.',
        ));
        abilities.add(SpecialAbility(
          name: 'Danger Sense',
          description: 'Advantage on DEX saves against effects you can see.',
        ));
      }
    } else if (cls.contains('bard')) {
      final biUses = char.chaMod.clamp(1, 99);
      final biRecharge = lvl >= 5 ? 'Short Rest' : 'Long Rest';
      final biDie = lvl < 5
          ? 'd6'
          : lvl < 10
              ? 'd8'
              : lvl < 15
                  ? 'd10'
                  : 'd12';
      abilities.addAll([
        SpecialAbility(
          name: 'Bardic Inspiration',
          maxUses: biUses,
          uses: biUses,
          rechargeOn: biRecharge,
          description:
              'Bonus action: grant an ally a Bardic Inspiration die ($biDie). They add it to one ability check, attack roll, or save within 10 minutes.',
        ),
        SpecialAbility(
          name: 'Jack of All Trades',
          description: 'Add half your proficiency bonus to ability checks where you lack proficiency.',
        ),
      ]);
      if (lvl >= 6) {
        abilities.add(SpecialAbility(
          name: 'Countercharm',
          description: 'Action: start a performance granting nearby allies advantage on saves against being frightened or charmed.',
        ));
      }
    } else if (cls.contains('cleric')) {
      final cdUses = lvl >= 18 ? 3 : lvl >= 6 ? 2 : 1;
      abilities.addAll([
        SpecialAbility(
          name: 'Channel Divinity',
          maxUses: cdUses,
          uses: cdUses,
          rechargeOn: 'Short Rest',
          description: 'Channel divine energy. Use: Turn Undead (and domain option).',
        ),
        SpecialAbility(
          name: 'Turn Undead',
          description:
              'Action: present holy symbol — each undead within 30 ft makes a WIS save (DC ${char.spellSaveDC}) or is turned for 1 minute.',
        ),
      ]);
      if (lvl >= 5) {
        final destroyCr = lvl < 8
            ? '1/2'
            : lvl < 11
                ? '1'
                : lvl < 14
                    ? '2'
                    : lvl < 17
                        ? '3'
                        : '4';
        abilities.add(SpecialAbility(
          name: 'Destroy Undead',
          description: 'Undead of CR $destroyCr or lower that fail their save are instantly destroyed.',
        ));
      }
    } else if (cls.contains('druid')) {
      final wsUses = lvl >= 20 ? -1 : 2;
      final wsCr = lvl < 4
          ? '1/4'
          : lvl < 8
              ? '1/2'
              : '1';
      final wsHours = lvl ~/ 2;
      abilities.addAll([
        SpecialAbility(
          name: 'Wild Shape',
          maxUses: wsUses,
          uses: wsUses,
          rechargeOn: 'Short Rest',
          description: 'Transform into a beast of CR $wsCr or lower for up to $wsHours hours. You retain HP pool. Cannot speak or cast spells (unless Circle of the Moon).',
        ),
        SpecialAbility(
          name: 'Druidic',
          description: 'You know Druidic, a secret language. You can leave hidden messages and recognize them.',
        ),
      ]);
    } else if (cls.contains('fighter')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Second Wind',
          maxUses: 1,
          uses: 1,
          rechargeOn: 'Short Rest',
          description: 'Bonus action: regain 1d10 + $lvl HP.',
        ),
      ]);
      if (lvl >= 2) {
        final asUses = lvl >= 17 ? 2 : 1;
        abilities.add(SpecialAbility(
          name: 'Action Surge',
          maxUses: asUses,
          uses: asUses,
          rechargeOn: 'Short Rest',
          description: 'Take one additional action on your turn.',
        ));
      }
      if (lvl >= 9) {
        final indUses = lvl < 13
            ? 1
            : lvl < 17
                ? 2
                : 3;
        abilities.add(SpecialAbility(
          name: 'Indomitable',
          maxUses: indUses,
          uses: indUses,
          rechargeOn: 'Long Rest',
          description: 'Reroll a failed saving throw.',
        ));
      }
    } else if (cls.contains('monk')) {
      final die = lvl < 5
          ? '1d4'
          : lvl < 11
              ? '1d6'
              : lvl < 17
                  ? '1d8'
                  : '1d10';
      abilities.addAll([
        SpecialAbility(
          name: 'Martial Arts',
          description: 'Use DEX instead of STR for monk weapons & unarmed strikes. Unarmed die: $die. After attacking, make one unarmed strike as a bonus action.',
        ),
        SpecialAbility(
          name: 'Unarmored Defense',
          description: 'While unarmored: AC = 10 + DEX mod + WIS mod.',
        ),
      ]);
      if (lvl >= 2) {
        abilities.add(SpecialAbility(
          name: 'Ki Points',
          maxUses: lvl,
          uses: lvl,
          rechargeOn: 'Short Rest',
          description: 'Spend 1 ki: Flurry of Blows (2 bonus unarmed strikes), Patient Defense (Dodge as bonus), Step of the Wind (Disengage or Dash as bonus).',
        ));
      }
      if (lvl >= 4) {
        abilities.add(SpecialAbility(
          name: 'Slow Fall',
          description: 'Reaction: reduce falling damage by 5 × monk level.',
        ));
      }
    } else if (cls.contains('paladin')) {
      final lohPool = lvl * 5;
      abilities.addAll([
        SpecialAbility(
          name: 'Divine Sense',
          maxUses: 1 + char.chaMod.clamp(0, 99),
          uses: 1 + char.chaMod.clamp(0, 99),
          rechargeOn: 'Long Rest',
          description: 'Action: know the location of any celestial, fiend, or undead within 60 ft until end of next turn.',
        ),
        SpecialAbility(
          name: 'Lay on Hands',
          maxUses: lohPool,
          uses: lohPool,
          rechargeOn: 'Long Rest',
          description: 'Restore up to $lohPool HP total (pool resets on long rest). Spend 5 HP to cure one disease or poison instead.',
        ),
      ]);
      if (lvl >= 2) {
        abilities.add(SpecialAbility(
          name: 'Divine Smite',
          description: 'When you hit with a melee weapon, expend a spell slot to deal +2d8 radiant damage (+1d8 per slot level above 1st, +1d8 vs. undead/fiends).',
        ));
      }
      if (lvl >= 6) {
        final auraDist = lvl >= 18 ? 30 : 10;
        abilities.add(SpecialAbility(
          name: 'Aura of Protection',
          description: 'Friendly creatures within $auraDist ft add your CHA modifier (min +1) to saving throws.',
        ));
      }
    } else if (cls.contains('ranger')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Favored Enemy',
          description: 'Advantage on Survival checks to track and History checks to recall info about chosen creature type. Learn one language they speak.',
        ),
        SpecialAbility(
          name: "Natural Explorer",
          description: 'Choose a favored terrain. Double proficiency for INT/WIS checks there. Difficult terrain never slows the party; cannot get lost except by magic.',
        ),
      ]);
      if (lvl >= 3) {
        abilities.add(SpecialAbility(
          name: 'Primeval Awareness',
          description: 'Spend a spell slot: sense presence of aberrations, celestials, dragons, elementals, fey, fiends, or undead within 1 mile (6 miles in favored terrain) for 1 minute.',
        ));
      }
    } else if (cls.contains('rogue')) {
      final sneakDice = (lvl + 1) ~/ 2;
      abilities.addAll([
        SpecialAbility(
          name: 'Sneak Attack',
          description: 'Once per turn, deal +${sneakDice}d6 damage when you have advantage or an ally is adjacent to the target. Requires a finesse or ranged weapon.',
        ),
        SpecialAbility(
          name: "Thieves' Cant",
          description: "You know thieves' cant — a secret mix of slang, jargon, and code used among criminals.",
        ),
      ]);
      if (lvl >= 2) {
        abilities.add(SpecialAbility(
          name: 'Cunning Action',
          description: 'Bonus action: Dash, Disengage, or Hide.',
        ));
      }
      if (lvl >= 5) {
        abilities.add(SpecialAbility(
          name: 'Uncanny Dodge',
          description: 'Reaction: when an attacker you can see hits you, halve the attack damage.',
        ));
      }
      if (lvl >= 7) {
        abilities.add(SpecialAbility(
          name: 'Evasion',
          description: 'On a DEX save for half damage: take no damage on success, half on failure.',
        ));
      }
    } else if (cls.contains('sorcerer')) {
      abilities.addAll([
        SpecialAbility(
          name: 'Sorcery Points',
          maxUses: lvl,
          uses: lvl,
          rechargeOn: 'Long Rest',
          description: 'Spend to convert into spell slots (Flexible Casting) or fuel Metamagic options.',
        ),
      ]);
      if (lvl >= 2) {
        abilities.add(SpecialAbility(
          name: 'Metamagic',
          description: 'Choose 2 Metamagic options (expand at lv 10 & 17). Apply by spending sorcery points: Careful, Distant, Empowered, Extended, Heightened, Quickened, Subtle, or Twinned.',
        ));
      }
    } else if (cls.contains('warlock')) {
      final invocations = lvl < 5
          ? 3
          : lvl < 7
              ? 4
              : lvl < 9
                  ? 5
                  : lvl < 12
                      ? 6
                      : lvl < 15
                          ? 7
                          : lvl < 18
                              ? 8
                              : 9;
      abilities.addAll([
        SpecialAbility(
          name: 'Eldritch Invocations',
          description: 'You know $invocations eldritch invocations that grant special abilities or enhance your spells.',
        ),
        SpecialAbility(
          name: 'Pact Magic',
          description: 'Your spell slots recharge on a short or long rest (see Spell Slots section). All slots are at the same level.',
        ),
      ]);
      if (lvl >= 3) {
        abilities.add(SpecialAbility(
          name: 'Pact Boon',
          description: 'Your patron grants you a boon: Pact of the Chain (familiar), Blade (weapon), or Tome (Book of Shadows).',
        ));
      }
    } else if (cls.contains('wizard')) {
      final arSlots = lvl < 3
          ? 1
          : lvl < 7
              ? 2
              : lvl < 11
                  ? 3
                  : lvl < 15
                      ? 4
                      : 5;
      abilities.addAll([
        SpecialAbility(
          name: 'Arcane Recovery',
          maxUses: 1,
          uses: 1,
          rechargeOn: 'Short Rest',
          description:
              'During a short rest, recover spell slots totaling up to ${(lvl / 2).ceil()} levels ($arSlots slot${arSlots > 1 ? "s" : ""} max, 5th level or lower each).',
        ),
        SpecialAbility(
          name: 'Spellbook',
          description: 'You own a spellbook containing your known spells. You can prepare ${char.intMod + lvl} wizard spells each long rest.',
        ),
      ]);
    }

    return abilities;
  }

  // ── Background feature text ───────────────────────────────────────────────

  static String _backgroundFeature(String background) {
    final bg = background.toLowerCase().trim();

    const features = <String, String>{
      'acolyte':
          'Shelter of the Faithful: You command the respect of those who share your faith. You and companions can receive free healing and care at temples of your deity, though you must supply material components. Worshippers of your religion will support you at a modest lifestyle.',
      'charlatan':
          "False Identity: You have a second identity with documentation, established contacts, and disguises. You can also forge documents (official papers, personal letters) given a suitable example.",
      'criminal':
          "Criminal Contact: You have a reliable contact who links you to a network of other criminals. Messages can reach your contact over great distances.",
      'entertainer':
          "By Popular Demand: You can always find a place to perform in establishments that host entertainment, earning enough for a modest lifestyle. You receive free lodging and food there, and audiences may remember you fondly.",
      'folk hero':
          "Rustic Hospitality: You fit in among common folk and can find shelter among them. They will shield you from the law or others searching for you, though they won't risk their lives.",
      'guild artisan':
          "Guild Membership: Guild members provide lodging, food, and a funeral if needed. In many cities guilds wield considerable power and can help navigate political or legal problems.",
      'hermit':
          "Discovery: Your extended hermitage gave you access to a unique revelation — a great truth about the cosmos, the gods, or powerful forces of nature. Work with your DM to determine the exact nature of this discovery.",
      'noble':
          "Position of Privilege: People assume the best of you due to your noble birth. You are welcome in high society, common folk accommodate your needs, and you can secure audiences with local nobles.",
      'outlander':
          "Wanderer: You have an excellent memory for maps and geography, recalling general layouts of terrain and settlements. You can find food and fresh water for yourself and up to five others each day in the wild.",
      'sage':
          "Researcher: When you don't know a piece of lore, you usually know where and from whom to find it — a library, scriptorium, university, or learned sage. The deepest secrets may still require adventuring.",
      'sailor':
          "Ship's Passage: You can secure free passage on a sailing ship for yourself and companions. Favors may have strings attached.",
      'soldier':
          "Military Rank: Soldiers of your former organization recognize your rank and defer to you if outranked. You can invoke your rank to exert influence over military personnel and requisition basic equipment or mounts temporarily.",
      'urchin':
          "City Secrets: You know hidden passages through the urban sprawl. Outside combat, you and companions you guide travel between city locations twice as fast as normal.",
      'haunted one':
          "Heart of Darkness: Those who look into your eyes can see you have faced unimaginable horror. Creatures of Intelligence 3 or lower, or that speak no language, are frightened of you.",
      'faction agent':
          "Safe Haven: You have access to a secret network of supporters who can provide assistance. You know signs and passwords to identify fellow operatives wherever you travel.",
      'inheritor':
          "Inheritance: You carry an inheritance from a past life — its nature is determined with your DM and shapes your destiny.",
    };

    for (final entry in features.entries) {
      if (bg.contains(entry.key)) return entry.value;
    }

    if (bg.isEmpty) {
      return 'Enter your background name above, then tap Auto-fill to load the background feature.';
    }
    return 'Your $background background grants you a special feature. Work with your DM to define the details.';
  }
}
