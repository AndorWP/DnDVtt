import 'package:flutter/material.dart';
import '../models/dice_roll.dart';

class DiceRollSelection {
  final int sides;
  final int count;
  final int modifier;
  final String? label;
  final bool secret;

  const DiceRollSelection({
    required this.sides,
    required this.count,
    required this.modifier,
    this.label,
    required this.secret,
  });
}

class DiceRollerDialog extends StatefulWidget {
  final bool isDm;

  const DiceRollerDialog({super.key, required this.isDm});

  @override
  State<DiceRollerDialog> createState() => _DiceRollerDialogState();
}

class _DiceRollerDialogState extends State<DiceRollerDialog> {
  int _selectedSides = 20;
  int _count = 1;
  int _modifier = 0;
  bool _isSecret = false;
  final TextEditingController _labelController = TextEditingController();

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modText = _modifier == 0
        ? ''
        : (_modifier > 0 ? '+$_modifier' : '$_modifier');

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.casino, color: Colors.deepPurple),
          SizedBox(width: 8),
          Text('Kockadobás'),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Kocka típusa (d2 – d20):', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DiceRoll.allowedDice.map((sides) {
                  return ChoiceChip(
                    label: Text('d$sides'),
                    selected: _selectedSides == sides,
                    onSelected: (_) => setState(() => _selectedSides = sides),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Darabszám: '),
                  IconButton(
                    onPressed: _count > 1 ? () => setState(() => _count--) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$_count', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  IconButton(
                    onPressed: _count < 20 ? () => setState(() => _count++) : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              Row(
                children: [
                  const Text('Módosító:  '),
                  IconButton(
                    onPressed: _modifier > -20 ? () => setState(() => _modifier--) : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    _modifier >= 0 ? '+$_modifier' : '$_modifier',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: _modifier < 20 ? () => setState(() => _modifier++) : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _labelController,
                decoration: const InputDecoration(
                  labelText: 'Megjegyzés (opcionális)',
                  hintText: 'Pl. Kezdeményezés, Támadás, Észlelés',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              if (widget.isDm) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Titkos DM dobás'),
                  subtitle: const Text('Az eredményt csak te látod'),
                  secondary: Icon(
                    _isSecret ? Icons.visibility_off : Icons.visibility,
                    color: _isSecret ? Colors.amber[800] : null,
                  ),
                  value: _isSecret,
                  onChanged: (val) => setState(() => _isSecret = val),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Mégse'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            Navigator.of(context).pop(
              DiceRollSelection(
                sides: _selectedSides,
                count: _count,
                modifier: _modifier,
                label: _labelController.text.trim().isEmpty
                    ? null
                    : _labelController.text.trim(),
                secret: widget.isDm && _isSecret,
              ),
            );
          },
          icon: Icon(_isSecret ? Icons.visibility_off : Icons.casino),
          label: Text('Dobás (${_count}d$_selectedSides$modText)'),
        ),
      ],
    );
  }
}