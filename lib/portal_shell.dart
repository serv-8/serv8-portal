// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// The portal shell: a two-destination app so a requester sees the whole app at
/// a glance. Anything more is a desk, and a desk is a different app for a
/// different person (`serv8-portal/DESIGN.md` §2).
library;

import 'package:flutter/material.dart';

import 'app_context.dart';
import 'screens/home_page.dart';
import 'screens/help_page.dart';
import 'theme.dart';

class PortalShell extends StatefulWidget {
  const PortalShell({super.key});

  @override
  State<PortalShell> createState() => _PortalShellState();
}

class _PortalShellState extends State<PortalShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final ctx = PortalScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: serv8Accent,
                borderRadius: BorderRadius.circular(7),
              ),
              alignment: Alignment.center,
              child: const Text('S8',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 11)),
            ),
            const SizedBox(width: Sentin8Spacing.sm),
            const Text('Serv8:Portal'),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Sentin8Spacing.sm),
            child: Center(
              child: Text(
                ctx.user?.email ?? '',
                style: Sentin8Text.labelSmall
                    .copyWith(color: Sentin8Colors.textSecondary),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: ctx.signOut,
            icon: const Icon(Icons.logout, size: 16),
            label: const Text('Sign out'),
          ),
        ],
      ),
      body: Container(
        color: Sentin8Colors.background,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Sentin8Spacing.xl),
              child: KeyedSubtree(
                key: ValueKey(_index),
                child: _index == 0 ? const HomePage() : const HelpPage(),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.support_outlined),
            selectedIcon: Icon(Icons.support),
            label: 'My requests',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build),
            label: 'Fix it yourself',
          ),
        ],
      ),
    );
  }
}
