import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../domain/entities/ai_policy_consent.dart';

class AiPolicyConsentView extends StatefulWidget {
  const AiPolicyConsentView({
    super.key,
    required this.consentStatus,
    this.isReadOnlyModal = false,
    this.errorMessage,
    this.onAccept,
    this.onDecline,
  });

  final AiPolicyConsentStatus consentStatus;
  final bool isReadOnlyModal;
  final String? errorMessage;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  @override
  State<AiPolicyConsentView> createState() => _AiPolicyConsentViewState();
}

class _AiPolicyConsentViewState extends State<AiPolicyConsentView> {
  late final ValueNotifier<bool> _agreedNotifier;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _agreedNotifier = ValueNotifier<bool>(
      widget.consentStatus.hasAcceptedCurrentVersion,
    );
    _scrollController = ScrollController();
  }

  @override
  void dispose() {
    _agreedNotifier.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = shared.ResponsiveLayout.isMobile(context);
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final acceptedDate = widget.consentStatus.acceptedAt != null
        ? (core.DateUtil.localFormatDateTime(
                widget.consentStatus.acceptedAt!,
                'dd MMM yyyy, hh:mm a',
              ) ??
              '')
        : '';

    final bodyContent = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.policy_outlined,
                  size: 24,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                context.tr(
                      shared.LocaleKeys.aiAssistantPolicyTitle,
                      track: shared.TrackConstants.aiAssistantPageTrack,
                    ) ??
                    'AI Assistant Policy & Consent',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ).inExpandedRow(),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantPolicyVersionBadge,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                        params: {
                          'version': widget.consentStatus.currentPolicyVersion,
                        },
                      ) ??
                      'Policy v${widget.consentStatus.currentPolicyVersion}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSecondaryContainer,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (widget.consentStatus.hasAcceptedCurrentVersion &&
                  acceptedDate.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantPolicyLastAccepted,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                          params: {
                            'version':
                                widget.consentStatus.acceptedVersion ??
                                widget.consentStatus.currentPolicyVersion,
                            'date': acceptedDate,
                          },
                        ) ??
                        'Accepted v${widget.consentStatus.acceptedVersion ?? widget.consentStatus.currentPolicyVersion} on $acceptedDate',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onPrimaryContainer,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
          if (!widget.isReadOnlyModal) ...[
            const SizedBox(height: 10),
            Text(
              context.tr(
                    shared.LocaleKeys.aiAssistantPolicySubtitle,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Please review and accept these terms and accuracy limits before opening the AI chatbot.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (widget.errorMessage != null &&
              widget.errorMessage!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onErrorContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colorScheme.error.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 20,
                  color: colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr(
                          shared.LocaleKeys.aiAssistantPolicyWarningBanner,
                          track: shared.TrackConstants.aiAssistantPageTrack,
                        ) ??
                        'Important: Compact on-device AI models can produce false data or miscalculations. Always verify figures against official Coozy reports.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _PolicySectionCard(
            icon: Icons.fact_check_outlined,
            title:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyWarningTitle,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'AI Accuracy & Verification Requirement',
            body:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyWarningBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'On-device language models can misread date ranges, miscalculate margins, or invent details (hallucinations). Always verify answers against the Verified Local DB cards and official Coozy reports before financial, tax, purchasing, or HR decisions.',
          ),
          const SizedBox(height: 10),
          _PolicySectionCard(
            icon: Icons.lock_outline,
            title:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyReadonlyTitle,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Strictly Read-Only Operational Scope',
            body:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyReadonlyBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Coozy AI runs strictly in read-only mode scoped to cafe analytics, inventory, menu, and floor operations. It cannot modify orders, prices, invoices, stock, or staff data, and must not be used for legal, tax, medical, or non-cafe tasks.',
          ),
          const SizedBox(height: 10),
          _PolicySectionCard(
            icon: Icons.privacy_tip_outlined,
            title:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyPrivacyTitle,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                '100% Offline Privacy & Shared POS Care',
            body:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyPrivacyBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Prompts, analytics tool results, and chat logs stay 100% offline on this device and are never sent to external AI cloud servers. Tool queries may read local waitlist guest names and staff attendance counts; always log out on shared POS terminals and never use AI outputs alone for employment decisions.',
          ),
          const SizedBox(height: 10),
          _PolicySectionCard(
            icon: Icons.description_outlined,
            title:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyTermsTitle,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Third-Party Model Licenses & Imports',
            body:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyTermsBody,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                ) ??
                'Downloadable weights come from third-party open-source publishers (including Google Gemma Terms of Use, Apache-2.0 Qwen models, and MIT DeepSeek/Phi models). Downloading models or importing local .litertlm files requires complying with their upstream terms.',
          ),
          if (!widget.isReadOnlyModal) ...[
            const SizedBox(height: 16),
            ValueListenableBuilder<bool>(
              valueListenable: _agreedNotifier,
              builder: (context, agreed, _) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: agreed
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                        ),
                      ),
                      child: CheckboxListTile(
                        value: agreed,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        title: Text(
                          context.tr(
                                shared
                                    .LocaleKeys
                                    .aiAssistantPolicyAgreeCheckbox,
                                track:
                                    shared.TrackConstants.aiAssistantPageTrack,
                              ) ??
                              'I understand that on-device AI may generate false or inaccurate data, and I agree to verify numbers independently before making financial, tax, purchasing, or HR decisions.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        onChanged: (val) {
                          HapticFeedback.selectionClick();
                          _agreedNotifier.value = val ?? false;
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            widget.onDecline?.call();
                          },
                          child: Text(
                            context.tr(
                                  shared.LocaleKeys.aiAssistantPolicyDeclineBtn,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Decline & Return',
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: agreed
                              ? () {
                                  HapticFeedback.mediumImpact();
                                  widget.onAccept?.call();
                                }
                              : null,
                          icon: const Icon(Icons.verified_user_outlined),
                          label: Text(
                            context.tr(
                                  shared.LocaleKeys.aiAssistantPolicyAcceptBtn,
                                  track: shared
                                      .TrackConstants
                                      .aiAssistantPageTrack,
                                ) ??
                                'Accept & Open AI Assistant',
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ] else ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  context.tr(
                        shared.LocaleKeys.aiAssistantPolicyCloseBtn,
                        track: shared.TrackConstants.aiAssistantPageTrack,
                      ) ??
                      'Close',
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (widget.isReadOnlyModal) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          16 + (bottomPadding > 0 ? bottomPadding : 4),
        ),
        child: bodyContent,
      );
    }

    return SafeArea(
      bottom: false,
      child: PrimaryScrollController(
        controller: _scrollController,
        child: Scrollbar(
          controller: _scrollController,
          child: Center(
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(
                isMobile ? 16.0 : 28.0,
                isMobile ? 16.0 : 28.0,
                isMobile ? 16.0 : 28.0,
                (isMobile ? 20.0 : 28.0) + bottomPadding,
              ),
              child: bodyContent,
            ),
          ),
        ),
      ),
    );
  }
}

class _PolicySectionCard extends StatelessWidget {
  const _PolicySectionCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ).inExpandedRow(),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
