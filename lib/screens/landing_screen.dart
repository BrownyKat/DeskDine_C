import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/deskdine_theme.dart';
import '../state/deskdine_controller.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;

  @override
  void initState() {
    super.initState();
    final savedProfile = context.read<DeskDineController>().profile;
    _nameController = TextEditingController(text: savedProfile?.name ?? '');
    _emailController = TextEditingController(text: savedProfile?.email ?? '');
    _phoneController = TextEditingController(text: savedProfile?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.bootstrap,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Stack(
                    children: <Widget>[
                      Positioned(
                        right: -14,
                        top: -22,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: const BoxDecoration(
                            color: DeskDineTheme.amberSoft,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: DeskDineTheme.amberTint,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFFFCD38D),
                              ),
                            ),
                            child: Text(
                              'CUSTOMER ORDERING',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: DeskDineTheme.orange,
                                letterSpacing: 2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Order what you want, right from the customer side.',
                            style: theme.textTheme.displaySmall,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Browse the same Daily Menu and Makerspace Cafe data used by DeskDine, then submit your cart through the shared Supabase backend.',
                            style: theme.textTheme.bodyLarge,
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: const <Widget>[
                              _LandingBadge(label: 'Live menu sync'),
                              _LandingBadge(label: 'Customer cart checkout'),
                              _LandingBadge(label: 'Cloud order history'),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Start ordering', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(
                        'Enter your name and email so your cart and customer orders can sync to the same DeskDine database.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: _nameController,
                        keyboardType: TextInputType.name,
                        decoration: const InputDecoration(
                          labelText: 'Your name',
                          hintText: 'Juan Dela Cruz',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'juan@example.com',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone (optional)',
                          hintText: '0917 123 4567',
                        ),
                      ),
                      if (controller.landingError != null) ...<Widget>[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            controller.landingError!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFF991B1B),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: controller.isResolvingSession
                              ? null
                              : () => controller.continueWithProfile(
                                  name: _nameController.text,
                                  email: _emailController.text,
                                  phone: _phoneController.text,
                                ),
                          child: Text(
                            controller.isResolvingSession
                                ? 'Connecting...'
                                : 'Continue to Ordering',
                          ),
                        ),
                      ),
                      if (controller.hasStoredProfile) ...<Widget>[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: controller.isRefreshing
                                ? null
                                : controller.continueWithStoredProfile,
                            child: Text(
                              controller.isRefreshing
                                  ? 'Loading saved customer...'
                                  : 'Continue as ${controller.profile?.name ?? 'saved customer'}',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'What this customer build checks before entry',
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 14),
                      const _ChecklistTile(
                        title: 'Supabase connection',
                        description:
                            'Verifies the app can reach the same live database used by the DeskDine admin panel.',
                      ),
                      const _ChecklistTile(
                        title: 'Shared tables',
                        description:
                            'Confirms users, orders, menus, and cafe items are available before checkout starts.',
                      ),
                      const _ChecklistTile(
                        title: 'Saved customer session',
                        description:
                            'Restores your last customer identity so order history stays attached to the same account.',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LandingBadge extends StatelessWidget {
  const _LandingBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      avatar: const Icon(
        Icons.check_rounded,
        size: 16,
        color: DeskDineTheme.orange,
      ),
    );
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: DeskDineTheme.amberTint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFFCD38D)),
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: DeskDineTheme.orange,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(description, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
