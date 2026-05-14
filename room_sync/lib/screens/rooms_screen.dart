// lib/screens/rooms_screen.dart

import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/room.dart';
import '../theme.dart';
import '../widgets/stat_card.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  final _svc = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Room>>(
        stream: _svc.streamRooms(),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final rooms = snap.data ?? [];
          if (rooms.isEmpty) {
            return EmptyState(
              icon: Icons.meeting_room_rounded,
              title: 'No rooms yet',
              subtitle: 'Add your first room to get started',
              action: ElevatedButton.icon(
                onPressed: () => _showRoomDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add Room'),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: rooms.length,
            itemBuilder: (ctx, i) => _buildRoomCard(rooms[i]),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRoomDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add Room'),
      ),
    );
  }

  Widget _buildRoomCard(Room room) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    room.isLab ? Icons.computer_rounded : Icons.meeting_room_rounded,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(room.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 15)),
                      Text(
                          '${room.building}, Floor ${room.floor} · Capacity: ${room.capacity}',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade600)),
                    ],
                  ),
                ),
                Switch(
                  value: room.isAvailable,
                  onChanged: (v) =>
                      _svc.updateRoom(room.copyWith(isAvailable: v)),
                  activeColor: AppTheme.success,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _chip(room.type.name.toUpperCase(), AppTheme.primary),
                if (room.hasProjector)
                  _chip('Projector', AppTheme.secondary),
                if (room.hasAC) _chip('AC', AppTheme.success),
                if (room.isLab) _chip('Lab', AppTheme.warning),
              ],
            ),
            const Divider(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _showRoomDialog(room: room),
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _confirmDelete(room),
                  icon: const Icon(Icons.delete_rounded,
                      size: 16, color: AppTheme.error),
                  label: const Text('Delete',
                      style: TextStyle(color: AppTheme.error)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11, color: color, fontWeight: FontWeight.w600)),
      );

  Future<void> _showRoomDialog({Room? room}) async {
    final nameCtl = TextEditingController(text: room?.name);
    final capCtl =
        TextEditingController(text: room?.capacity.toString() ?? '30');
    final buildingCtl = TextEditingController(text: room?.building ?? '');
    final floorCtl =
        TextEditingController(text: room?.floor.toString() ?? '1');
    var type = room?.type ?? RoomType.lecture;
    var hasProjector = room?.hasProjector ?? false;
    var hasAC = room?.hasAC ?? false;
    var isLab = room?.isLab ?? false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
        return AlertDialog(
          title: Text(room == null ? 'Add Room' : 'Edit Room'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtl,
                  decoration: const InputDecoration(labelText: 'Room Name'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: capCtl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Capacity'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: floorCtl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Floor'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: buildingCtl,
                  decoration: const InputDecoration(labelText: 'Building'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<RoomType>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Room Type'),
                  items: RoomType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(t.name),
                          ))
                      .toList(),
                  onChanged: (v) => setS(() => type = v!),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  title: const Text('Has Projector'),
                  value: hasProjector,
                  onChanged: (v) => setS(() => hasProjector = v!),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  title: const Text('Has AC'),
                  value: hasAC,
                  onChanged: (v) => setS(() => hasAC = v!),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  title: const Text('Is Laboratory'),
                  value: isLab,
                  onChanged: (v) => setS(() => isLab = v!),
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final r = Room(
                  id: room?.id ?? '',
                  name: nameCtl.text.trim(),
                  capacity: int.tryParse(capCtl.text) ?? 30,
                  type: type,
                  hasProjector: hasProjector,
                  hasAC: hasAC,
                  isLab: isLab,
                  building: buildingCtl.text.trim(),
                  floor: int.tryParse(floorCtl.text) ?? 1,
                );
                if (room == null) {
                  await _svc.addRoom(r);
                } else {
                  await _svc.updateRoom(r);
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(room == null ? 'Add' : 'Save'),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _confirmDelete(Room room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Room?'),
        content: Text('Are you sure you want to delete "${room.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _svc.deleteRoom(room.id);
  }
}
