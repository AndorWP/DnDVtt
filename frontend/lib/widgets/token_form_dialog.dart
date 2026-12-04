import 'package:flutter/material.dart';
import '../models/token.dart';

class TokenFormResult {
  final Token? token;
  final bool deleted;

  TokenFormResult({this.token, this.deleted = false});
}

class TokenFormDialog extends StatefulWidget {
  final Token? existingToken;
  final Offset defaultPosition;
  final int? currentUserId;
  final String? currentUsername;

  const TokenFormDialog({
    super.key,
    this.existingToken,
    required this.defaultPosition,
    this.currentUserId,
    this.currentUsername,
  });

  @override
  State<TokenFormDialog> createState() => _TokenFormDialogState();
}

class _TokenFormDialogState extends State<TokenFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late String _selectedColor;

  late TextEditingController _maxHpCtrl;
  late TextEditingController _currentHpCtrl;
  late TextEditingController _acCtrl;
  late TextEditingController _speedCtrl;

  late TextEditingController _strCtrl;
  late TextEditingController _dexCtrl;
  late TextEditingController _conCtrl;
  late TextEditingController _intCtrl;
  late TextEditingController _wisCtrl;
  late TextEditingController _chaCtrl;

  bool get _isEditing => widget.existingToken != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existingToken;
    _nameCtrl = TextEditingController(text: t?.name ?? '');
    _selectedColor = t?.colorName ?? 'red';

    _maxHpCtrl = TextEditingController(text: '${t?.maxHp ?? 10}');
    _currentHpCtrl = TextEditingController(text: '${t?.currentHp ?? 10}');
    _acCtrl = TextEditingController(text: '${t?.armorClass ?? 10}');
    _speedCtrl = TextEditingController(text: '${t?.speed ?? 30}');

    _strCtrl = TextEditingController(text: '${t?.strength ?? 10}');
    _dexCtrl = TextEditingController(text: '${t?.dexterity ?? 10}');
    _conCtrl = TextEditingController(text: '${t?.constitution ?? 10}');
    _intCtrl = TextEditingController(text: '${t?.intelligence ?? 10}');
    _wisCtrl = TextEditingController(text: '${t?.wisdom ?? 10}');
    _chaCtrl = TextEditingController(text: '${t?.charisma ?? 10}');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _maxHpCtrl.dispose();
    _currentHpCtrl.dispose();
    _acCtrl.dispose();
    _speedCtrl.dispose();
    _strCtrl.dispose();
    _dexCtrl.dispose();
    _conCtrl.dispose();
    _intCtrl.dispose();
    _wisCtrl.dispose();
    _chaCtrl.dispose();
    super.dispose();
  }

  int _parseInt(TextEditingController ctrl, int fallback) {
    return int.tryParse(ctrl.text.trim()) ?? fallback;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final maxHp = _parseInt(_maxHpCtrl, 10);
    final currentHp = _isEditing ? _parseInt(_currentHpCtrl, maxHp) : maxHp;

    final token = Token(
      id: widget.existingToken?.id ?? '',
      name: _nameCtrl.text.trim(),
      position: widget.existingToken?.position ?? widget.defaultPosition,
      colorName: _selectedColor,
      maxHp: maxHp,
      currentHp: currentHp,
      armorClass: _parseInt(_acCtrl, 10),
      speed: _parseInt(_speedCtrl, 30),
      strength: _parseInt(_strCtrl, 10),
      dexterity: _parseInt(_dexCtrl, 10),
      constitution: _parseInt(_conCtrl, 10),
      intelligence: _parseInt(_intCtrl, 10),
      wisdom: _parseInt(_wisCtrl, 10),
      charisma: _parseInt(_chaCtrl, 10),
      ownerId: widget.existingToken?.ownerId ?? widget.currentUserId,
      ownerName: widget.existingToken?.ownerName ?? widget.currentUsername,
    );

    Navigator.of(context).pop(TokenFormResult(token: token));
  }

  Widget _buildNumberField(String label, TextEditingController controller) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4.0),
        child: TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          ),
        ),
      ),
    );
  }

  Widget _buildColorOption(String value, Color color) {
    final isSelected = _selectedColor == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedColor = value),
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: isSelected ? Border.all(color: Colors.white, width: 3) : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Karakter szerkesztése' : 'Új karakter létrehozása'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                  if (widget.existingToken?.ownerName != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Text(
                      'Irányítja: ${widget.existingToken!.ownerName}',
                      style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.w600),
                    ),
                  ),
                TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Karakter neve',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Add meg a nevet!' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text('Token színe: '),
                    const SizedBox(width: 8),
                    _buildColorOption('red', Colors.redAccent),
                    _buildColorOption('blue', Colors.blueAccent),
                    _buildColorOption('green', Colors.greenAccent),
                    _buildColorOption('purple', Colors.purpleAccent),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Harci értékek', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildNumberField('Max HP', _maxHpCtrl),
                    if (_isEditing) _buildNumberField('Jelenlegi HP', _currentHpCtrl),
                    _buildNumberField('AC', _acCtrl),
                    _buildNumberField('Speed (ft)', _speedCtrl),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Alap tulajdonságok', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildNumberField('STR', _strCtrl),
                    _buildNumberField('DEX', _dexCtrl),
                    _buildNumberField('CON', _conCtrl),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildNumberField('INT', _intCtrl),
                    _buildNumberField('WIS', _wisCtrl),
                    _buildNumberField('CHA', _chaCtrl),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        if (_isEditing)
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(TokenFormResult(deleted: true)),
            icon: const Icon(Icons.delete, color: Colors.redAccent),
            label: const Text('Törlés', style: TextStyle(color: Colors.redAccent)),
          )
        else
          const SizedBox.shrink(),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Mégse'),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _submit,
              child: Text(_isEditing ? 'Mentés' : 'Létrehozás'),
            ),
          ],
        ),
      ],
    );
  }
}