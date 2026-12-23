import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/ai_ram_tier.dart';
import '../../bloc/ai_assistant_bloc.dart';
import 'widget/ai_model_manager_modal.dart';
import 'widget/ai_sessions_sidebar.dart';

class AiAssistantActions {
  AiAssistantActions._();

  static void handleBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(core.AppRoutePath.homeRoute);
    }
  }

  static void openModelManager(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    final bloc = context.read<AiAssistantBloc>()
      ..add(const RefreshAiDeviceMetricsEvent());
    shared.showResponsiveModal<void>(
      context: context,
      title:
          context.tr(
            shared.LocaleKeys.aiAssistantModelManagerTitle,
            track: shared.TrackConstants.aiAssistantPageTrack,
          ) ??
          'Local AI Model Manager',
      maxWidth: 740,
      fullScreenOnMobile: true,
      child: BlocProvider<AiAssistantBloc>.value(
        value: bloc,
        child: const AiModelManagerModal(),
      ),
    );
  }

  static void openSessionsSheet(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    final bloc = context.read<AiAssistantBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => BlocProvider<AiAssistantBloc>.value(
        value: bloc,
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.75,
          child: BlocBuilder<AiAssistantBloc, AiAssistantState>(
            builder: (ctx, state) {
              if (state is! AiAssistantLoaded) {
                return const SizedBox.shrink();
              }
              return AiSessionsSidebar(
                sessions: state.sessions,
                activeSessionId: state.activeSessionId,
                onSelectSession: (id) {
                  bloc.add(SelectAiSessionEvent(id));
                  Navigator.of(sheetContext).pop();
                },
                onCreateNewSession: () {
                  bloc.add(const CreateNewAiSessionEvent());
                  Navigator.of(sheetContext).pop();
                },
                onDeleteSession: (id) => bloc.add(DeleteAiSessionEvent(id)),
              );
            },
          ),
        ),
      ),
    );
  }

  static Future<void> importLocalModel(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await FilePicker.pickFiles(type: FileType.any);
    if (picked.isEmpty || !context.mounted) return;
    final path = picked.first.path;
    if (path == null || path.trim().isEmpty) return;

    final selectedFamily = await showDialog<AiModelFamily>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(
          context.tr(
                shared.LocaleKeys.aiAssistantFamilyDialogTitle,
                track: shared.TrackConstants.aiAssistantPageTrack,
              ) ??
              'Select Prompt Family for Imported Model',
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
            child: Text(
              context.tr(
                    shared.LocaleKeys.aiAssistantImportFamilyHint,
                    track: shared.TrackConstants.aiAssistantPageTrack,
                  ) ??
                  'Choose the prompt template matching your .litertlm file',
              style: Theme.of(dialogContext).textTheme.bodySmall?.copyWith(
                color: Theme.of(dialogContext).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          for (final family in AiModelFamily.values)
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(family),
              child: Text(_familyDisplayName(family)),
            ),
        ],
      ),
    );

    if (selectedFamily == null || !context.mounted) return;
    context.read<AiAssistantBloc>().add(
      ImportLocalModelEvent(filePath: path, modelFamily: selectedFamily),
    );
  }

  static String _familyDisplayName(AiModelFamily family) {
    switch (family) {
      case AiModelFamily.functionGemma:
        return 'FunctionGemma (270M)';
      case AiModelFamily.qwen3:
        return 'Qwen 3';
      case AiModelFamily.qwen:
        return 'Qwen 2.5';
      case AiModelFamily.deepSeek:
        return 'DeepSeek R1';
      case AiModelFamily.gemma4:
        return 'Gemma 4';
      case AiModelFamily.phi:
        return 'Phi 4 Mini';
      case AiModelFamily.gemmaIt:
        return 'Gemma IT';
      case AiModelFamily.general:
        return 'General (.litertlm)';
    }
  }
}
