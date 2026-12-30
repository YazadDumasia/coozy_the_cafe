import 'dart:async';

import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_floating_particles/flutter_floating_particles.dart';
import 'package:lottie/lottie.dart';

import '../../domain/entities/rbac_models.dart';

/// Checkout-style celebratory particle screen displayed immediately after a
/// Superuser, Owner, or Manager creates an active user account.
class UserCreatedSuccessView extends StatefulWidget {
  const UserCreatedSuccessView({
    super.key,
    required this.createdUser,
    required this.totalPermissionsCount,
    required this.onReviewPermissions,
    required this.onDone,
  });

  final RbacUserEntity createdUser;
  final int totalPermissionsCount;
  final VoidCallback onReviewPermissions;
  final VoidCallback onDone;

  static final ParticleConfig confettiConfig = ParticleConfig(
    particleType: ParticleType.square,
    direction: ParticleDirection.topToBottom,
    particleCoverage: ParticleCoverage.semiFull,
    particleCount: 50,
    minSize: 4.0,
    maxSize: 8.0,
    gradientColors: const [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.purple,
      Colors.orange,
    ],
    enableRotation: true,
    velocityMultiplier: 1.0,
    animationDuration: const Duration(seconds: 10),
    minOpacity: 0.8,
    maxOpacity: 1.0,
  );

  static final ParticleConfig starsConfig = ParticleConfig(
    particleType: ParticleType.star,
    direction: ParticleDirection.topToBottom,
    particleCoverage: ParticleCoverage.semiFull,
    particleCount: 30,
    minSize: 3.0,
    maxSize: 8.0,
    gradientColors: const [Colors.white, Colors.yellow, Colors.lightBlue],
    enableGlow: true,
    glowRadius: 5.0,
    enableRotation: true,
    velocityMultiplier: 0.8,
    animationDuration: const Duration(seconds: 25),
    minOpacity: 0.5,
    maxOpacity: 1.0,
  );

  @override
  State<UserCreatedSuccessView> createState() => _UserCreatedSuccessViewState();
}

class _UserCreatedSuccessViewState extends State<UserCreatedSuccessView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lottieController;
  final ValueNotifier<bool> _isParticleEnabledNotifier = ValueNotifier<bool>(
    true,
  );
  Timer? _disableTimer;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
    _lottieController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _scheduleDisableTimer();
      }
    });
  }

  void _scheduleDisableTimer() {
    if (_disableTimer?.isActive ?? false) return;
    _disableTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) {
        _isParticleEnabledNotifier.value = false;
      }
    });
  }

  @override
  void dispose() {
    _disableTimer?.cancel();
    _lottieController.dispose();
    _isParticleEnabledNotifier.dispose();
    super.dispose();
  }

  Widget _buildContent(
    BuildContext context, {
    required double maxWidth,
    required bool isElevatedCard,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isShortLandscape = context.isLandscape && context.safeHeight < 500;
    final user = widget.createdUser;
    final lottieSize = isShortLandscape
        ? 110.0
        : (isElevatedCard ? 190.0 : 160.0);

    final lottieAssetPath = isDark
        ? 'assets/lottie/success_dark.json'
        : 'assets/lottie/success_light.json';

    final bodyColumn = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.symmetric(vertical: isShortLandscape ? 12 : 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Lottie.asset(
                lottieAssetPath,
                controller: _lottieController,
                onLoaded: (composition) {
                  _lottieController
                    ..duration = composition.duration
                    ..forward();
                },
                width: lottieSize,
                height: lottieSize,
                repeat: false,
                errorBuilder: (context, error, stackTrace) {
                  _scheduleDisableTimer();
                  return Container(
                    width: isShortLandscape ? 88 : 112,
                    height: isShortLandscape ? 88 : 112,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF5CB85C),
                        width: 4,
                      ),
                    ),
                    child: Icon(
                      Icons.check,
                      size: isShortLandscape ? 48 : 64,
                      color: const Color(0xFF5CB85C),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF5CB85C).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Active Immediately · No Approval Required',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                user.fullName,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '@${user.username} · ${user.email}',
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: isElevatedCard ? BorderRadius.circular(16) : null,
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'ROLES: ${user.roles.join(', ').toUpperCase()}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${user.effectivePermissions.length}/${widget.totalPermissionsCount} PERMISSIONS',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.onReviewPermissions,
                  icon: const Icon(Icons.verified_user_outlined),
                  label: const Text(
                    'REVIEW USER PERMISSIONS',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5CB85C),
                    foregroundColor: Colors.white,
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
                child: ElevatedButton(
                  onPressed: widget.onDone,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'DONE · BACK TO USERS',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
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
                  padding: const EdgeInsets.all(14),
                  child: bodyColumn,
                ),
              ),
            ),
          )
        : ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: bodyColumn,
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
        if (!didPop) widget.onDone();
      },
      child: ValueListenableBuilder<bool>(
        valueListenable: _isParticleEnabledNotifier,
        builder: (context, isEnabled, childWidget) {
          return ParticleEffects(
            config: UserCreatedSuccessView.confettiConfig,
            isEnabled: isEnabled,
            child: ParticleEffects(
              config: UserCreatedSuccessView.starsConfig,
              isEnabled: isEnabled,
              child: childWidget!,
            ),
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
