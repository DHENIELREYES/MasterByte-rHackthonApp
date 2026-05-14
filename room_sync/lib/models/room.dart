// lib/models/room.dart

import 'package:cloud_firestore/cloud_firestore.dart';

enum RoomType { lecture, laboratory, seminar }

class Room {
  final String id;
  final String name;
  final int capacity;
  final RoomType type;
  final bool hasProjector;
  final bool hasAC;
  final bool isLab;
  final String building;
  final int floor;
  final bool isAvailable;

  const Room({
    required this.id,
    required this.name,
    required this.capacity,
    required this.type,
    required this.hasProjector,
    required this.hasAC,
    required this.isLab,
    required this.building,
    required this.floor,
    this.isAvailable = true,
  });

  Room copyWith({
    String? id,
    String? name,
    int? capacity,
    RoomType? type,
    bool? hasProjector,
    bool? hasAC,
    bool? isLab,
    String? building,
    int? floor,
    bool? isAvailable,
  }) {
    return Room(
      id: id ?? this.id,
      name: name ?? this.name,
      capacity: capacity ?? this.capacity,
      type: type ?? this.type,
      hasProjector: hasProjector ?? this.hasProjector,
      hasAC: hasAC ?? this.hasAC,
      isLab: isLab ?? this.isLab,
      building: building ?? this.building,
      floor: floor ?? this.floor,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'capacity': capacity,
    'type': type.name,
    'hasProjector': hasProjector,
    'hasAC': hasAC,
    'isLab': isLab,
    'building': building,
    'floor': floor,
    'isAvailable': isAvailable,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  static Room fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return Room(
      id: doc.id,
      name: d['name'] as String? ?? '',
      capacity: (d['capacity'] as num?)?.toInt() ?? 0,
      type: RoomType.values.firstWhere(
            (e) => e.name == (d['type'] as String? ?? 'lecture'),
        orElse: () => RoomType.lecture,
      ),
      hasProjector: d['hasProjector'] as bool? ?? false,
      hasAC: d['hasAC'] as bool? ?? false,
      isLab: d['isLab'] as bool? ?? false,
      building: d['building'] as String? ?? '',
      floor: (d['floor'] as num?)?.toInt() ?? 1,
      isAvailable: d['isAvailable'] as bool? ?? true,
    );
  }
}