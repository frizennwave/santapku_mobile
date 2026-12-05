import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/common.dart';

class AdminPlaceholderScreen extends StatelessWidget {
  const AdminPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const EmptyView(
                icon: Icons.admin_panel_settings_rounded,
                message:
                    'Akun ini adalah admin.\nAplikasi Admin dibuat pada tahap berikutnya.',
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => context.read<AuthProvider>().logout(),
                child: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
