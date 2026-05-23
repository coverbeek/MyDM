import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/dice_roll.dart';
import '../providers/game_provider.dart';
import '../theme.dart';

class DiceRollerPanel extends StatefulWidget {
  const DiceRollerPanel({super.key});

  @override
  State<DiceRollerPanel> createState() => _DiceRollerPanelState();
}

class _DiceRollerPanelState extends State<DiceRollerPanel> {
  int _selectedSides = 20;
  int _count = 1;
  int _modifier = 0;
  DiceRoll? _lastRoll;
  bool _rolling = false;
  String _animValue = '';
  Timer? _animTimer;

  static const _dieSides = [4, 6, 8, 10, 12, 20, 100];

  @override
  void dispose() {
    _animTimer?.cancel();
    super.dispose();
  }

  void _roll() {
    if (_rolling) return;
    setState(() {
      _rolling = true;
      _animValue = '?';
    });

    final rng = Random();
    int frames = 0;
    _animTimer = Timer.periodic(const Duration(milliseconds: 60), (t) {
      frames++;
      setState(() => _animValue = '${rng.nextInt(_selectedSides) + 1}');
      if (frames >= 12) {
        t.cancel();
        final roll = DiceRoll.roll(_selectedSides, _count, _modifier);
        setState(() {
          _lastRoll = roll;
          _rolling = false;
          _animValue = '';
        });
        context.read<GameProvider>().addDiceRoll(roll);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: DmTheme.panelBg,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(height: 1, color: DmTheme.divider),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
            child: Row(
              children: [
                const Text('DICE', style: DmTheme.sectionHeader),
                const Spacer(),
                if (_lastRoll != null)
                  TextButton(
                    onPressed: () =>
                        context.read<GameProvider>().sendDiceResult(_lastRoll!),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      minimumSize: const Size(0, 24),
                      foregroundColor: DmTheme.gold,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.send, size: 12),
                        SizedBox(width: 4),
                        Text('Send to DM', style: TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // Die selector
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: _dieSides.map((sides) {
                final selected = sides == _selectedSides;
                return GestureDetector(
                  onTap: () => setState(() => _selectedSides = sides),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: selected ? DmTheme.goldDim : DmTheme.cardBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: selected ? DmTheme.gold : DmTheme.border,
                        width: selected ? 1.5 : 0.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'd$sides',
                      style: TextStyle(
                        color: selected ? DmTheme.parchment : DmTheme.parchmentDim,
                        fontSize: sides == 100 ? 9 : 11,
                        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          // Count + modifier + roll button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                _spinnerWidget('Count', _count, 1, 20,
                    (v) => setState(() => _count = v)),
                const SizedBox(width: 8),
                _spinnerWidget('Modifier', _modifier, -20, 20,
                    (v) => setState(() => _modifier = v), signed: true),
                const SizedBox(width: 8),
                Expanded(
                  child: SizedBox(
                    height: 42,
                    child: ElevatedButton(
                      onPressed: _rolling ? null : _roll,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _rolling ? DmTheme.divider : DmTheme.bloodRed,
                        foregroundColor: DmTheme.parchment,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      child: _rolling
                          ? Text(
                              _animValue,
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold),
                            )
                          : Text(
                              'Roll ${_count}d$_selectedSides${_modifier > 0 ? '+$_modifier' : _modifier < 0 ? '$_modifier' : ''}',
                              style: const TextStyle(fontSize: 11),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Result
          if (_lastRoll != null && !_rolling)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: DmTheme.cardBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: DmTheme.goldDim, width: 0.5),
                ),
                child: Column(
                  children: [
                    Text(
                      '${_lastRoll!.total}',
                      style: const TextStyle(
                        color: DmTheme.goldLight,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _lastRoll!.resultString,
                      style: const TextStyle(
                          color: DmTheme.parchmentDim, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          // History
          Consumer<GameProvider>(
            builder: (_, provider, _) {
              final history = provider.diceHistory;
              if (history.isEmpty) return const SizedBox(height: 8);
              return Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                child: SizedBox(
                  height: 18,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: history.length.clamp(0, 8),
                    separatorBuilder: (_, _) => const SizedBox(width: 4),
                    itemBuilder: (_, i) {
                      final r = history[i];
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: DmTheme.inputBg,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: DmTheme.border, width: 0.5),
                        ),
                        child: Text(
                          '${r.notation}:${r.total}',
                          style: const TextStyle(
                              color: DmTheme.parchmentDim, fontSize: 10),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _spinnerWidget(
    String label,
    int value,
    int min,
    int max,
    void Function(int) onChanged, {
    bool signed = false,
  }) {
    return Column(
      children: [
        Text(label, style: DmTheme.label),
        const SizedBox(height: 2),
        Container(
          height: 32,
          width: 80,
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
                  signed && value > 0 ? '+$value' : '$value',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: DmTheme.parchment,
                      fontSize: 13,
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
}
