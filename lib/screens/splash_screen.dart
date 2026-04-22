import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/deskdine_theme.dart';
import '../models/boot_step.dart';
import '../state/deskdine_controller.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();
    final theme = Theme.of(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              Color(0xFFFFF3DE),
              Color(0xFFFFF8EE),
              Color(0xFFFFF2D5),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: <Widget>[
            const Positioned(
              top: -90,
              right: -40,
              child: _AmbientCircle(size: 210, color: Color(0xFFFFD9A5)),
            ),
            const Positioned(
              bottom: 120,
              left: -40,
              child: _AmbientCircle(size: 160, color: Color(0xFFFFE6BF)),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: DeskDineTheme.orange,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: DeskDineTheme.stone,
                                  width: 2,
                                ),
                                boxShadow: const <BoxShadow>[
                                  BoxShadow(
                                    color: DeskDineTheme.stone,
                                    offset: Offset(4, 4),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.storefront_rounded,
                                color: Colors.white,
                                size: 36,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Text(
                              'DeskDine',
                              style: theme.textTheme.displaySmall,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Initializing Daily Menu and Makerspace Cafe, then syncing the live storefront and receipt flow.',
                              style: theme.textTheme.bodyLarge,
                            ),
                            const SizedBox(height: 24),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: controller.bootProgress.clamp(0, 1),
                                minHeight: 12,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${(controller.bootProgress * 100).round()}% ready',
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 22),
                            ...controller.bootSteps.map(_BootStepTile.new),
                            if (controller.bootError != null) ...<Widget>[
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFFFCA5A5),
                                  ),
                                ),
                                child: Text(
                                  controller.bootError!,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: const Color(0xFF991B1B),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: controller.bootstrap,
                                  child: const Text('Retry Startup Checks'),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BootStepTile extends StatelessWidget {
  const _BootStepTile(this.step);

  final BootStep step;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: _backgroundColor(step.state),
              shape: BoxShape.circle,
              border: Border.all(color: DeskDineTheme.stone, width: 1.5),
            ),
            child: Icon(
              _iconFor(step.state),
              size: 16,
              color: _foregroundColor(step.state),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(step.label, style: theme.textTheme.titleMedium),
                if (step.detail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(step.detail!, style: theme.textTheme.bodySmall),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(BootStepState state) {
    switch (state) {
      case BootStepState.pending:
        return Icons.more_horiz_rounded;
      case BootStepState.loading:
        return Icons.sync_rounded;
      case BootStepState.done:
        return Icons.check_rounded;
      case BootStepState.error:
        return Icons.close_rounded;
    }
  }

  Color _backgroundColor(BootStepState state) {
    switch (state) {
      case BootStepState.pending:
        return const Color(0xFFFFEDD5);
      case BootStepState.loading:
        return const Color(0xFFFED7AA);
      case BootStepState.done:
        return const Color(0xFFDCFCE7);
      case BootStepState.error:
        return const Color(0xFFFEE2E2);
    }
  }

  Color _foregroundColor(BootStepState state) {
    switch (state) {
      case BootStepState.pending:
        return const Color(0xFF9A3412);
      case BootStepState.loading:
        return DeskDineTheme.stone;
      case BootStepState.done:
        return const Color(0xFF166534);
      case BootStepState.error:
        return const Color(0xFF991B1B);
    }
  }
}

class _AmbientCircle extends StatelessWidget {
  const _AmbientCircle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.6),
        shape: BoxShape.circle,
      ),
    );
  }
}
