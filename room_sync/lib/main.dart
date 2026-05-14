import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'theme.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/rooms_screen.dart';
import 'screens/schedule_screen.dart';
import 'screens/teachers_screen.dart';
import 'screens/subjects_screen.dart';
import 'screens/teacher_load_screen.dart';
import 'screens/ai_insights_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const RoomSyncApp());
}

class RoomSyncApp extends StatelessWidget {
  const RoomSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RoomSync',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService().authStateChanges,
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snap.data != null ? const HomeShell() : const LoginScreen();
      },
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  String _semester = '1st Sem 2024-2025';

  static const _semesters = [
    '1st Sem 2024-2025', '2nd Sem 2024-2025', 'Summer 2025', '1st Sem 2025-2026',
  ];

  // Define screens once to keep them in memory
  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _updateScreens();
  }

  // Call this whenever _semester changes to refresh screen parameters
  void _updateScreens() {
    _screens = [
      DashboardScreen(semester: _semester),
      ScheduleScreen(semester: _semester),
      const RoomsScreen(),
      const TeachersScreen(),
      const SubjectsScreen(),
      TeacherLoadScreen(semester: _semester),
      AIInsightsScreen(semester: _semester),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 720;
    final labels = ['Dashboard', 'Schedule', 'Rooms', 'Teachers', 'Subjects', 'Load Report', 'AI Insights'];
    final icons = [Icons.dashboard_rounded, Icons.calendar_month_rounded, Icons.meeting_room_rounded, Icons.people_rounded, Icons.book_rounded, Icons.bar_chart_rounded, Icons.psychology_rounded];

    return Scaffold(
      appBar: AppBar(
        title: const Text('RoomSync'),
        actions: [
          _buildSemesterDropdown(),
          _buildUserMenu(context),
        ],
      ),
      body: isWide
          ? Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (i) => setState(() => _selectedIndex = i),
            labelType: NavigationRailLabelType.all,
            destinations: List.generate(labels.length, (i) => NavigationRailDestination(icon: Icon(icons[i]), label: Text(labels[i]))),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: IndexedStack(index: _selectedIndex, children: _screens)),
        ],
      )
          : IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: isWide ? null : NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (i) => setState(() => _selectedIndex = i),
        destinations: List.generate(labels.length, (i) => NavigationDestination(icon: Icon(icons[i]), label: labels[i])),
      ),
    );
  }

  // Update _updateScreens when semester changes
  Widget _buildSemesterDropdown() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: DropdownButton<String>(
      value: _semester,
      dropdownColor: AppTheme.primary,
      underline: const SizedBox(),
      items: _semesters.map((s) => DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(color: Colors.white)))).toList(),
      onChanged: (v) => setState(() {
        _semester = v!;
        _updateScreens(); // Refresh screens with new semester
      }),
    ),
  );

  Widget _buildUserMenu(BuildContext context) => PopupMenuButton<String>(
    icon: const CircleAvatar(backgroundColor: Colors.white24, child: Icon(Icons.person, color: Colors.white)),
    onSelected: (v) async {
      if (v == 'signout') await AuthService().signOut();
    },
    itemBuilder: (_) => [
      PopupMenuItem(enabled: false, child: Text(AuthService().currentUser?.email ?? 'User')),
      const PopupMenuItem(value: 'signout', child: Text('Sign Out', style: TextStyle(color: AppTheme.error))),
    ],
  );
}