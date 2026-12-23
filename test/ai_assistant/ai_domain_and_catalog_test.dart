import 'package:coozy_the_cafe/packages/ai_assistant/coozy_ai_assistant.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const catalogService = AiRamCatalogService();

  group('AiRamCatalogService', () {
    test('snaps physical RAM across all 9 RAM tiers (2 GB to 32 GB)', () {
      expect(catalogService.snapRamMbToTier(0), AiRamTier.ram2Gb);
      expect(catalogService.snapRamMbToTier(2048), AiRamTier.ram2Gb);
      expect(catalogService.snapRamMbToTier(2500), AiRamTier.ram3Gb);
      expect(catalogService.snapRamMbToTier(3500), AiRamTier.ram4Gb);
      expect(catalogService.snapRamMbToTier(5000), AiRamTier.ram6Gb);
      expect(catalogService.snapRamMbToTier(7000), AiRamTier.ram8Gb);
      expect(catalogService.snapRamMbToTier(10500), AiRamTier.ram12Gb);
      expect(catalogService.snapRamMbToTier(14000), AiRamTier.ram16Gb);
      expect(catalogService.snapRamMbToTier(20000), AiRamTier.ram24Gb);
      expect(catalogService.snapRamMbToTier(24576), AiRamTier.ram24Gb);
      expect(catalogService.snapRamMbToTier(27999), AiRamTier.ram24Gb);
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

    test(
      'preserves requiresGpuArtisanBuild and license metadata across presets',
      () {
        const allowedLicenses = {'Gemma Terms of Use', 'Apache-2.0', 'MIT'};
        for (final preset in AiModelCatalogData.defaultPresets) {
          expect(preset.fileName.endsWith('.litertlm'), isTrue);
          expect(allowedLicenses.contains(preset.licenseLabel), isTrue);
          expect(AiModelCatalogData.findByAnyKey(preset.id), preset);
          expect(AiModelCatalogData.findByAnyKey(preset.fileName), preset);
          expect(AiModelCatalogData.findByAnyKey(preset.catalogKey), preset);
        }
        expect(AiModelCatalogData.findByAnyKey('does-not-exist'), isNull);
        final gemma26b = AiModelCatalogData.findByAnyKey(
          'gemma-4-26b-a4b-it-gpu',
        );
        expect(gemma26b, isNotNull);
        expect(gemma26b!.requiresGpuArtisanBuild, isTrue);
      },
    );

    test(
      'computes safe RAM budgets and tier edge boundaries across 2 GB to 16 GB',
      () {
        expect(AiRamCatalogService.safeModelBudgetMb(null), isNull);
        expect(AiRamCatalogService.safeModelBudgetMb(0), 0);
        expect(AiRamCatalogService.safeModelBudgetMb(512), 0);
        expect(AiRamCatalogService.safeModelBudgetMb(513), 1);

        final fg = AiModelCatalogData.findByAnyKey('functiongemma-270m-it')!;
        expect(AiRamCatalogService.estimatedPeakRamMb(fg), 611);

        // 2 GB phone with 750 MB free -> 238 MB budget (< 284 MB file -> heavyWarning)
        final tight2Gb = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: AiRamTier.ram2Gb,
          installedIds: const {},
          activeModelId: null,
          availableRamMb: 750,
        );
        expect(
          tight2Gb
              .firstWhere((e) => e.preset.id == 'functiongemma-270m-it')
              .compatibility,
          AiModelCompatibility.heavyWarning,
        );

        // 2 GB phone with 850 MB free -> 338 MB budget (fits 284 MB file, < 611 peak -> compatible)
        final roomy2Gb = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: AiRamTier.ram2Gb,
          installedIds: const {},
          activeModelId: null,
          availableRamMb: 850,
        );
        expect(
          roomy2Gb
              .firstWhere((e) => e.preset.id == 'functiongemma-270m-it')
              .compatibility,
          AiModelCompatibility.compatible,
        );

        // 6 GB phone with 3,000 MB free -> 2,488 MB budget -> Qwen 2.5 Q8 recommended, DeepSeek R1 compatible
        final tier6Gb = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: AiRamTier.ram6Gb,
          installedIds: const {},
          activeModelId: null,
          availableRamMb: 3000,
        );
        expect(
          tier6Gb
              .firstWhere((e) => e.preset.id == 'qwen2.5-1.5b-instruct-q8')
              .compatibility,
          AiModelCompatibility.recommended,
        );
        expect(
          tier6Gb
              .firstWhere((e) => e.preset.id == 'deepseek-r1-distill-qwen-1.5b')
              .compatibility,
          AiModelCompatibility.compatible,
        );
      },
    );

    test(
      'AiPolicyConsentStatus maintains equality and current version contract',
      () {
        const a = AiPolicyConsentStatus(
          hasAcceptedCurrentVersion: true,
          currentPolicyVersion: AiPolicyConstants.currentPolicyVersion,
          acceptedVersion: AiPolicyConstants.currentPolicyVersion,
        );
        const b = AiPolicyConsentStatus(
          hasAcceptedCurrentVersion: true,
          currentPolicyVersion: AiPolicyConstants.currentPolicyVersion,
          acceptedVersion: AiPolicyConstants.currentPolicyVersion,
        );
        expect(a, equals(b));
        expect(AiPolicyConstants.currentPolicyVersion, '1.0');
      },
    );

    test(
      'applies 512 MB free-RAM reserve across 8 GB, 24 GB, and 32 GB tiers',
      () {
        // Busy 8 GB phone: ~3.8 GB (3,891 MB) free -> 3,379 MB safe budget
        expect(AiRamCatalogService.safeModelBudgetMb(3891), 3379);
        final busy8Gb = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: AiRamTier.ram8Gb,
          installedIds: const {},
          activeModelId: null,
          availableRamMb: 3891,
        );
        final qwen15 = busy8Gb.firstWhere(
          (e) => e.preset.id == 'qwen2.5-1.5b-instruct-q8',
        );
        final deepSeek = busy8Gb.firstWhere(
          (e) => e.preset.id == 'deepseek-r1-distill-qwen-1.5b',
        );
        final gemmaE2bBusy = busy8Gb.firstWhere(
          (e) => e.preset.id == 'gemma-4-e2b-it',
        );
        final gemmaE4bBusy = busy8Gb.firstWhere(
          (e) => e.preset.id == 'gemma-4-e4b-it',
        );
        expect(qwen15.compatibility, AiModelCompatibility.recommended);
        expect(deepSeek.compatibility, AiModelCompatibility.recommended);
        expect(gemmaE2bBusy.compatibility, AiModelCompatibility.compatible);
        expect(gemmaE4bBusy.compatibility, AiModelCompatibility.heavyWarning);

        // Clean 8 GB phone: 4.5 GB (4,608 MB) free -> Gemma 4 E2B becomes recommended
        final clean8Gb = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: AiRamTier.ram8Gb,
          installedIds: const {},
          activeModelId: null,
          availableRamMb: 4608,
        );
        final gemmaE2bClean = clean8Gb.firstWhere(
          (e) => e.preset.id == 'gemma-4-e2b-it',
        );
        expect(gemmaE2bClean.compatibility, AiModelCompatibility.recommended);

        // 24 GB tier: E4B & Phi-4 Mini recommended, 26B GPU heavyWarning
        final tier24Gb = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: AiRamTier.ram24Gb,
          installedIds: const {},
          activeModelId: null,
          availableRamMb: 17000,
        );
        expect(
          tier24Gb
              .firstWhere((e) => e.preset.id == 'gemma-4-e4b-it')
              .compatibility,
          AiModelCompatibility.recommended,
        );
        expect(
          tier24Gb
              .firstWhere((e) => e.preset.id == 'phi-4-mini-instruct-q8')
              .compatibility,
          AiModelCompatibility.recommended,
        );
        expect(
          tier24Gb
              .firstWhere((e) => e.preset.id == 'gemma-4-26b-a4b-it-gpu')
              .compatibility,
          AiModelCompatibility.heavyWarning,
        );

        // 32 GB standard build vs GPU-Artisan build gating
        final tier32Standard = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: AiRamTier.ram32Gb,
          installedIds: const {},
          activeModelId: null,
        );
        expect(
          tier32Standard
              .firstWhere((e) => e.preset.id == 'gemma-4-26b-a4b-it-gpu')
              .compatibility,
          AiModelCompatibility.compatible,
        );
        final tier32Artisan = catalogService.evaluatePresets(
          presets: AiModelCatalogData.defaultPresets,
          targetTier: AiRamTier.ram32Gb,
          installedIds: const {},
          activeModelId: null,
          gpuArtisanEnabled: true,
        );
        expect(
          tier32Artisan
              .firstWhere((e) => e.preset.id == 'gemma-4-26b-a4b-it-gpu')
              .compatibility,
          AiModelCompatibility.recommended,
        );
      },
    );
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
