// lib/screens/dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../models/schedule.dart';
import '../theme.dart';
import '../widgets/stat_card.dart';

class DashboardScreen extends StatefulWidget {
  final String semester;
  const DashboardScreen({super.key, required this.semester});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _svc = FirestoreService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async => setState(() {}),
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            _buildSemesterHeader(),
            const SizedBox(height: 12),
            _buildStatsRow(),
            const SizedBox(height: 12),
            _buildConflictPanel(),
            const SizedBox(height: 12),
            _buildRoomAvailabilityGrid(),
            const SizedBox(height: 12),
            _buildTodaySchedule(),
          ],
        ),
      ),
    );
  }

  Widget _buildSemesterHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primary, Color(0xFF3949AB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.school_rounded, color: Colors.white, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('RoomSync',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5)),
                Text(widget.semester,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.8), fontSize: 13)),
              ],
            ),
          ),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('schedules')
                .where('semester', isEqualTo: widget.semester)
                .snapshots(),
            builder: (ctx, snap) {
              final count = snap.data?.docs.length ?? 0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$count',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900)),
                  Text('classes',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.7), fontSize: 12)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance.collection('rooms').snapshots(),
            builder: (ctx, snap) => StatCard(
              label: 'Total Rooms',
              value: '${snap.data?.docs.length ?? 0}',
              icon: Icons.meeting_room_rounded,
              color: AppTheme.secondary,
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream:
                FirebaseFirestore.instance.collection('teachers').snapshots(),
            builder: (ctx, snap) => StatCard(
              label: 'Teachers',
              value: '${snap.data?.docs.length ?? 0}',
              icon: Icons.person_rounded,
              color: AppTheme.primary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConflictPanel() {
    return FutureBuilder<List<ConflictInfo>>(
      future: _svc.detectConflicts(widget.semester),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Card(
              child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator())));
        }
        final conflicts = snap.data ?? [];
        return Card(
          color: conflicts.isEmpty
              ? AppTheme.success.withOpacity(0.06)
              : AppTheme.error.withOpacity(0.06),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      conflicts.isEmpty
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      color:
                          conflicts.isEmpty ? AppTheme.success : AppTheme.error,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      conflicts.isEmpty
                          ? 'No conflicts detected'
                          : '${conflicts.length} conflict${conflicts.length > 1 ? 's' : ''} detected',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: conflicts.isEmpty
                            ? AppTheme.success
                            : AppTheme.error,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                if (conflicts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ...conflicts.take(3).map((c) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('•  ',
                                style: TextStyle(color: AppTheme.error)),
                            Expanded(
                              child: Text(c.description,
                                  style: const TextStyle(
                                      fontSize: 12, color: AppTheme.error)),
                            ),
                          ],
                        ),
                      )),
                  if (conflicts.length > 3)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '+ ${conflicts.length - 3} more…',
                        style: const TextStyle(
                            fontSize: 12, color: AppTheme.error),
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRoomAvailabilityGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Room Availability Today'),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('rooms')
              .orderBy('name')
              .snapshots(),
          builder: (ctx, roomSnap) {
            if (!roomSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rooms = roomSnap.data!.docs;
            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('schedules')
                  .where('semester', isEqualTo: widget.semester)
                  .snapshots(),
              builder: (ctx, schedSnap) {
                final now = DateTime.now();
                final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
                final todayIndex = now.weekday - 1;
                final todayLabel =
                    todayIndex < days.length ? days[todayIndex] : 'Mon';

                final bookedRoomIds = (schedSnap.data?.docs ?? [])
                    .where((d) =>
                        (d.data() as Map)['timeSlot']['day'] == todayLabel)
                    .map((d) => (d.data() as Map)['roomId'] as String)
                    .toSet();

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 2.4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: rooms.length,
                  itemBuilder: (ctx, i) {
                    final r = rooms[i].data() as Map;
                    final id = rooms[i].id;
                    final isBooked = bookedRoomIds.contains(id);
                    return Container(
                      decoration: BoxDecoration(
                        color: isBooked
                            ? AppTheme.error.withOpacity(0.08)
                            : AppTheme.success.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isBooked
                              ? AppTheme.error.withOpacity(0.3)
                              : AppTheme.success.withOpacity(0.3),
                        ),
                      ),
                      padding: const EdgeInsets.all(10),
                      child: Row(
                        children: [
                          Icon(
                            isBooked
                                ? Icons.lock_rounded
                                : Icons.meeting_room_rounded,
                            color: isBooked
                                ? AppTheme.error
                                : AppTheme.success,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(r['name'] ?? '',
                                    style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700),
                                    overflow: TextOverflow.ellipsis),
                                Text(
                                  isBooked ? 'Occupied' : 'Available',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: isBooked
                                          ? AppTheme.error
                                          : AppTheme.success),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildTodaySchedule() {
    final now = DateTime.now();
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final todayIndex = now.weekday - 1;
    final todayLabel = todayIndex < days.length ? days[todayIndex] : 'Mon';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: 'Today\'s Schedule ($todayLabel)'),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('schedules')
              .where('semester', isEqualTo: widget.semester)
              .where('timeSlot.day', isEqualTo: todayLabel)
              .snapshots(),
          builder: (ctx, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final docs = snap.data!.docs;
            if (docs.isEmpty) {
              return const EmptyState(
                icon: Icons.event_available_rounded,
                title: 'No classes today',
              );
            }
            final schedules =
                docs.map(Schedule.fromFirestore).toList()
                  ..sort((a, b) => a.timeSlot.startTime
                      .compareTo(b.timeSlot.startTime));
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: schedules.length,
              itemBuilder: (ctx, i) {
                final s = schedules[i];
                return Card(
                  child: ListTile(
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.class_rounded,
                          color: AppTheme.primary, size: 20),
                    ),
                    title: Text('${s.subjectCode} – ${s.subjectName}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14)),
                    subtitle: Text(
                        '${s.timeSlot.startTime}–${s.timeSlot.endTime} · ${s.roomName} · ${s.teacherName}'),
                    trailing: s.hasConflict
                        ? const Icon(Icons.warning_rounded,
                            color: AppTheme.error, size: 18)
                        : null,
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
