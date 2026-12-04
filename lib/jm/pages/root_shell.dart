import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/jm_theme.dart';
import 'category_page.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'profile_page.dart';
import 'search_page.dart';

class JmRootShell extends StatefulWidget {
  const JmRootShell({super.key});

  @override
  State<JmRootShell> createState() => _JmRootShellState();
}

class _JmRootShellState extends State<JmRootShell> {
  int _index = 0;

  static const _pages = <Widget>[
    JmHomePage(),
    JmCategoryPage(),
    JmSearchPage(),
    JmLibraryPage(),
    JmProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor.withValues(alpha: 0.96),
          border: Border(
            top: BorderSide(color: theme.dividerColor.withValues(alpha: 0.55)),
          ),
        ),
        child: NavigationBar(
          height: 70,
          selectedIndex: _index,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          indicatorColor: JmColors.accent.withValues(alpha: 0.14),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (value) {
            if (value == _index) return;
            HapticFeedback.selectionClick();
            setState(() => _index = value);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: JmColors.accent),
              label: '首页',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(
                Icons.grid_view_rounded,
                color: JmColors.accent,
              ),
              label: '分类',
            ),
            NavigationDestination(
              icon: Icon(Icons.search_rounded),
              selectedIcon: Icon(Icons.search_rounded, color: JmColors.accent),
              label: '搜索',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded),
              selectedIcon: Icon(
                Icons.bookmark_rounded,
                color: JmColors.accent,
              ),
              label: '书架',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded, color: JmColors.accent),
              label: '我的',
            ),
          ],
        ),
      ),
    );
  }
}
