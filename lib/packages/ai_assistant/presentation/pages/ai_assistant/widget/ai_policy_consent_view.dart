import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/entities/ai_policy_consent.dart';
import 'ai_policy_html_view.dart';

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
              Expanded(
                child: Text(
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
                ),
              ),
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
          AiPolicyHtmlView(
            html:
                context.tr(
                  shared.LocaleKeys.aiAssistantPolicyHtml,
                  track: shared.TrackConstants.aiAssistantPageTrack,
                  params: {
                    'version': widget.consentStatus.currentPolicyVersion,
                  },
                ) ??
                '<blockquote><strong>Important Accuracy Notice:</strong> Coozy AI runs compact on-device language models that can make mistakes, misread date ranges, miscalculate margins, or generate false data (hallucinations). Always verify figures before relying on any response.</blockquote>'
                    '<h3>1. AI Accuracy &amp; Verification (Policy v${widget.consentStatus.currentPolicyVersion})</h3>'
                    '<p>AI outputs are informational summaries only and <strong>must not</strong> be treated as certified accounting, financial, tax, payroll, or legal advice. Always cross-check answers against the <strong>Verified Local DB</strong> metric cards and official Coozy reports before making financial, purchasing, pricing, or staffing decisions.</p>'
                    '<h3>2. Strictly Read-Only Scope</h3>'
                    '<ul><li>Coozy AI operates strictly in <strong>read-only</strong> mode across cafe sales, menu items, stock alerts, floor operations, and attendance summaries.</li><li>It cannot edit orders, prices, invoices, stock quantities, or employee records.</li><li>It must not be used for legal, tax, medical, disciplinary, or non-cafe tasks.</li></ul>'
                    '<h3>3. 100% Offline Privacy &amp; Shared POS Terminals</h3>'
                    '<ul><li>All prompts, local tool queries, and inference stay <strong>100% offline on this device</strong> and never leave to external cloud AI servers.</li><li>Chat history is saved locally until deleted or cleared on logout, and walk-in waitlist guest names are masked inside AI context.</li><li>On shared POS tablets, always log out when finishing a shift and never rely solely on AI outputs for HR or employment actions.</li></ul>'
                    '<h3>4. Third-Party Model Licenses &amp; Local Imports</h3>'
                    '<p>Downloadable models originate from third-party open-source publishers under their respective terms (<code>Gemma Terms of Use</code>, <code>Apache-2.0</code> for Qwen models, and <code>MIT</code> for DeepSeek and Phi models). Downloading preset weights or importing custom <code>.litertlm</code> files requires complying with upstream terms and running custom files at your own discretion.</p>',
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
