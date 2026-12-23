import 'package:coozy_the_cafe/packages/ai_assistant/coozy_ai_assistant.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const catalogService = AiRamCatalogService();

  group('AiRamCatalogService', () {
    test('snaps physical RAM across all 8 RAM tiers (2 GB to 32 GB)', () {
      expect(catalogService.snapRamMbToTier(0), AiRamTier.ram2Gb);
      expect(catalogService.snapRamMbToTier(2048), AiRamTier.ram2Gb);
      expect(catalogService.snapRamMbToTier(2500), AiRamTier.ram3Gb);
      expect(catalogService.snapRamMbToTier(3500), AiRamTier.ram4Gb);
      expect(catalogService.snapRamMbToTier(5000), AiRamTier.ram6Gb);
      expect(catalogService.snapRamMbToTier(7000), AiRamTier.ram8Gb);
      expect(catalogService.snapRamMbToTier(10500), AiRamTier.ram12Gb);
      expect(catalogService.snapRamMbToTier(14000), AiRamTier.ram16Gb);
      expect(catalogService.snapRamMbToTier(28000), AiRamTier.ram32Gb);
      expect(catalogService.snapRamMbToTier(32768), AiRamTier.ram32Gb);
    });

    test('evaluates and sorts presets recommended -> compatible -> heavy', () {
      final evaluated = catalogService.evaluatePresets(
        presets: AiModelCatalogData.defaultPresets,
        targetTier: AiRamTier.ram4Gb,
        installedIds: const {'Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm'},
        activeModelId: 'qwen3-0.6b-dynamic-int4',
      );

      expect(evaluated.length, AiModelCatalogData.defaultPresets.length);
      final qwen3 = evaluated.firstWhere(
        (e) => e.preset.id == 'qwen3-0.6b-dynamic-int4',
      );
      expect(qwen3.compatibility, AiModelCompatibility.recommended);
      expect(qwen3.isInstalled, isTrue);
      expect(qwen3.isActive, isTrue);

      final gemma4 = evaluated.firstWhere(
        (e) => e.preset.id == 'gemma-4-e2b-it',
      );
      expect(gemma4.compatibility, AiModelCompatibility.heavyWarning);

      final orderIndices = evaluated.map((e) => e.compatibility.index).toList();
      for (var i = 1; i < orderIndices.length; i++) {
        expect(orderIndices[i], greaterThanOrEqualTo(orderIndices[i - 1]));
      }
    });

    test('covers every RAM tier with at least one recommended preset', () {
      for (final tier in AiRamTier.values) {
        final evaluated = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: tier,
          installedIds: const {},
          activeModelId: null,
        );
        expect(
          evaluated.any(
            (e) => e.compatibility == AiModelCompatibility.recommended,
          ),
          isTrue,
          reason:
              'Tier ${tier.label} should have at least one recommended model',
        );
      }
    });

    test('preserves requiresGpuArtisanBuild and resolves keys cleanly', () {
      for (final preset in AiModelCatalogData.defaultPresets) {
        expect(preset.fileName.endsWith('.litertlm'), isTrue);
        expect(AiModelCatalogData.findByAnyKey(preset.id), preset);
        expect(AiModelCatalogData.findByAnyKey(preset.fileName), preset);
        expect(AiModelCatalogData.findByAnyKey(preset.catalogKey), preset);
      }
      final gemma26b = AiModelCatalogData.findByAnyKey(
        'gemma-4-26b-a4b-it-gpu',
      );
      expect(gemma26b, isNotNull);
      expect(gemma26b!.requiresGpuArtisanBuild, isTrue);
    });
  });

  group('AiAccessPolicy & Router Guard', () {
    const nativeCap = AiDeviceCapability(
      isSupportedPlatform: true,
      isWeb: false,
      physicalRamMb: 8192,
      detectedRamTier: AiRamTier.ram8Gb,
      supportsGpu: true,
      deviceSummary: 'Android 15 • Pixel',
      availableRamMb: 3400,
      freeDiskSpaceMb: 12000,
    );

    test('allows privileged roles only on supported non-Web devices', () {
      for (final role in ['owner', 'manager', 'admin', 'superUser']) {
        expect(
          AiAccessPolicy.canAccess(
            capability: nativeCap,
            userRole: role,
            isSuperUser: false,
          ),
          isTrue,
          reason: 'Expected $role to be allowed',
        );
      }

      for (final role in ['waiter', 'cashier', 'kitchen', 'staff', '', null]) {
        expect(
          AiAccessPolicy.canAccess(
            capability: nativeCap,
            userRole: role,
            isSuperUser: false,
          ),
          isFalse,
          reason: 'Expected $role to be blocked',
        );
      }

      expect(
        AiAccessPolicy.canAccess(
          capability: nativeCap,
          userRole: 'staff',
          isSuperUser: true,
        ),
        isTrue,
      );

      expect(
        AiAccessPolicy.canAccess(
          capability: const AiDeviceCapability(
            isSupportedPlatform: false,
            isWeb: true,
            unsupportedReasonKey: 'ai_assistant_unsupported_web',
            physicalRamMb: 0,
            detectedRamTier: AiRamTier.ram2Gb,
            supportsGpu: false,
            deviceSummary: 'Web',
          ),
          userRole: 'owner',
          isSuperUser: true,
        ),
        isFalse,
      );

      expect(
        AiAccessPolicy.canAccess(
          capability: const AiDeviceCapability(
            isSupportedPlatform: false,
            isWeb: false,
            unsupportedReasonKey: 'ai_assistant_unsupported_android_sdk',
            physicalRamMb: 4096,
            detectedRamTier: AiRamTier.ram4Gb,
            supportsGpu: false,
            deviceSummary: 'Android 9 (API 28)',
          ),
          userRole: 'owner',
          isSuperUser: true,
        ),
        isFalse,
      );
    });

    test(
      'AppRouter.evaluateRedirect blocks Web, unsupported hardware, and staff',
      () {
        expect(
          AppRouter.evaluateRedirect(
            matchedLocation: AppRoutePath.aiAssistantScreenRoute,
            isLoggedIn: false,
          ),
          AppRoutePath.loginRoute,
        );

        expect(
          AppRouter.evaluateRedirect(
            matchedLocation: AppRoutePath.aiAssistantScreenRoute,
            isLoggedIn: true,
            isWebPlatform: true,
            userRole: 'owner',
          ),
          AppRoutePath.homeRoute,
        );

        expect(
          AppRouter.evaluateRedirect(
            matchedLocation: AppRoutePath.aiAssistantScreenRoute,
            isLoggedIn: true,
            isWebPlatform: false,
            isHardwareSupported: false,
            userRole: 'owner',
          ),
          AppRoutePath.homeRoute,
        );

        expect(
          AppRouter.evaluateRedirect(
            matchedLocation: AppRoutePath.aiAssistantScreenRoute,
            isLoggedIn: true,
            isWebPlatform: false,
            isHardwareSupported: true,
            userRole: 'cashier',
          ),
          AppRoutePath.homeRoute,
        );

        expect(
          AppRouter.evaluateRedirect(
            matchedLocation: AppRoutePath.aiAssistantScreenRoute,
            isLoggedIn: true,
            isWebPlatform: false,
            isHardwareSupported: true,
            userRole: 'manager',
          ),
          isNull,
        );
      },
    );
  });
}
