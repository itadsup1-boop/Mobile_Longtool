import 'package:flutter/material.dart';
import 'video_creation_wizard.dart';
import 'history_page.dart';
import 'template_editor_page.dart';
import 'asset_manager_page.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const VideoCreationWizard(), // TAB 1: TẠO VIDEO MỚI (WIZARD)
    const HistoryPage(),          // TAB 2: LỊCH SỬ VIDEO
    const TemplateEditorPage(),   // TAB 3: TẠO MẪU VIDEO
    const AssetManagerPage(),     // TAB 4: THƯ VIỆN DỮ LIỆU
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.deepPurpleAccent,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.video_call),
            label: 'Tạo Video',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'Lịch sử',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.edit_note),
            label: 'Mẫu Video',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.photo_library),
            label: 'Thư viện',
          ),
        ],
      ),
    );
  }
}
