import 'package:flutter/material.dart';

class Token {
  final String id;
  String name;
  Offset position;
  String colorName;
  final int? ownerId;
  final String? ownerName;

  // D&D 5e statisztikák
  int maxHp;
  int currentHp;
  int armorClass;
  int speed;
  int strength;
  int dexterity;
  int constitution;
  int intelligence;
  int wisdom;
  int charisma;

  Token({
    required this.id,
    required this.name,
    required this.position,
    this.colorName = 'red',
    this.maxHp = 10,
    this.currentHp = 10,
    this.armorClass = 10,
    this.speed = 30,
    this.strength = 10,
    this.dexterity = 10,
    this.constitution = 10,
    this.intelligence = 10,
    this.wisdom = 10,
    this.charisma = 10,
    this.ownerId,
    this.ownerName
  });

  Color get color => parseColor(colorName);

  static Color parseColor(String? colorStr) {
    switch (colorStr?.toLowerCase()) {
      case 'blue':
        return Colors.blueAccent;
      case 'green':
        return Colors.greenAccent;
      case 'purple':
        return Colors.purpleAccent;
      case 'red':
      default:
        return Colors.redAccent;
    }
  }

  factory Token.fromJson(Map<String, dynamic> json) {
    return Token(
      id: json['id'].toString(),
      name: json['name'] ?? 'Ismeretlen',
      position: Offset(
        (json['x'] as num).toDouble(),
        (json['y'] as num).toDouble(),
      ),
      colorName: json['color'] ?? 'red',
      maxHp: json['maxHp'] ?? 10,
      currentHp: json['currentHp'] ?? 10,
      armorClass: json['armorClass'] ?? 10,
      speed: json['speed'] ?? 30,
      strength: json['strength'] ?? 10,
      dexterity: json['dexterity'] ?? 10,
      constitution: json['constitution'] ?? 10,
      intelligence: json['intelligence'] ?? 10,
      wisdom: json['wisdom'] ?? 10,
      charisma: json['charisma'] ?? 10,
      ownerId: (json['ownerId'] as num?)?.toInt(),
      ownerName: json['ownerName']?.toString(), 
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id.isEmpty ? null : id,
      'name': name,
      'x': position.dx,
      'y': position.dy,
      'color': colorName,
      'maxHp': maxHp,
      'currentHp': currentHp,
      'armorClass': armorClass,
      'speed': speed,
      'strength': strength,
      'dexterity': dexterity,
      'constitution': constitution,
      'intelligence': intelligence,
      'wisdom': wisdom,
      'charisma': charisma,
      'ownerId': ownerId,
      'ownerName': ownerName,
    };
  }
}