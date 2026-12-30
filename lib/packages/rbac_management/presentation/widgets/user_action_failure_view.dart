import 'dart:async';

import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_floating_particles/flutter_floating_particles.dart';
import 'package:lottie/lottie.dart';

import '../bloc/rbac_state.dart';

/// Responsive failure screen paired with [UserCreatedSuccessView] using
/// Coozy's red-cross Lottie asset and subtle falling alert particles.
class UserActionFailureView extends StatefulWidget {
  const UserActionFailureView({
    super.key,
    required this.failure,
    required this.onRetry,
    required this.onDismiss,
  });

  final RbacFailureDetail failure;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  static final ParticleConfig failureParticlesConfig = ParticleConfig(
    particleType: ParticleType.circle,
    direction: ParticleDirection.topToBottom,
    particleCoverage: ParticleCoverage.semiFull,
    particleCount: 24,
    minSize: 3.0,
    maxSize: 6.0,
    gradientColors: const [Colors.red, Colors.redAccent, Colors.orange],
    enableRotation: false,
    velocityMultiplier: 0.75,
    animationDuration: const Duration(seconds: 8),
    minOpacity: 0.35,
    maxOpacity: 0.75,
  );

  @override
  State<UserActionFailureView> createState() => _UserActionFailureViewState();
}

class _UserActionFailureViewState extends State<UserActionFailureView> {
  final ValueNotifier<bool> _particlesEnabled = ValueNotifier<bool>(true);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        _particlesEnabled.value = false;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _particlesEnabled.dispose();
    super.dispose();
  }

  Widget _buildContent(
    BuildContext context, {
    required double maxWidth,
    required bool isElevatedCard,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isShortLandscape = context.isLandscape && context.safeHeight < 500;
    final animSize = isShortLandscape
        ? 100.0
        : (isElevatedCard ? 160.0 : 140.0);

    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: isShortLandscape ? 10 : 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Lottie.asset(
                'assets/lottie/red_circled_white_cross_error.json',
                width: animSize,
                height: animSize,
                repeat: false,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: isShortLandscape ? 84 : 104,
                    height: isShortLandscape ? 84 : 104,
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.error, width: 4),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: isShortLandscape ? 46 : 60,
                      color: colorScheme.error,
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  widget.failure.code,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onErrorContainer,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.failure.title,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.error,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.failure.message,
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
              if (widget.failure.hint.isUsable) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline_rounded,
                        color: colorScheme.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.failure.hint!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: widget.onRetry,
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text(
              'FIX DETAILS & TRY AGAIN',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: widget.onDismiss,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'BACK TO USERS',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );

    final inner = isElevatedCard
        ? Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: column,
                ),
              ),
            ),
          )
        : ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: column,
          );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 16,
      ).copyWith(bottom: shared.BottomPadding.of(context, minimum: 20)),
      child: inner,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLandscape = context.isLandscape;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) widget.onRetry();
      },
      child: ValueListenableBuilder<bool>(
        valueListenable: _particlesEnabled,
        builder: (context, enabled, childWidget) {
          return ParticleEffects(
            config: UserActionFailureView.failureParticlesConfig,
            isEnabled: enabled,
            child: childWidget!,
          );
        },
        child: Container(
          color: colorScheme.surface,
          width: double.infinity,
          height: double.infinity,
          child: SafeArea(
            top: true,
            bottom: false,
            left: isLandscape,
            right: isLandscape,
            child: shared.ResponsiveLayout(
              mobile: _buildContent(
                context,
                maxWidth: double.infinity,
                isElevatedCard: false,
              ),
              tablet: _buildContent(
                context,
                maxWidth: 560,
                isElevatedCard: true,
              ),
              desktop: _buildContent(
                context,
                maxWidth: 640,
                isElevatedCard: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
