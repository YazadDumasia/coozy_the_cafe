import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../domain/entities/walk_in_waitlist_models.dart';

class WaitlistGuestFormResult {
  final String guestName;
  final int partySize;
  final String? phoneNumber;
  final SeatingPreference seatingPreference;
  final String? notes;

  const WaitlistGuestFormResult({
    required this.guestName,
    required this.partySize,
    this.phoneNumber,
    required this.seatingPreference,
    this.notes,
  });
}

class WaitlistGuestFormSheet extends StatefulWidget {
  final WaitlistEntryEntity? existingEntry;

  const WaitlistGuestFormSheet({super.key, this.existingEntry});

  static Future<WaitlistGuestFormResult?> show(
    BuildContext context, {
    WaitlistEntryEntity? existingEntry,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    final title = existingEntry != null
        ? (context.tr(
                shared.LocaleKeys.walkInWaitlistEditFormTitle,
                track: shared.TrackConstants.walkInWaitlistPageTrack,
              ) ??
              'Edit Walk-In Guest')
        : (context.tr(
                shared.LocaleKeys.walkInWaitlistAddFormTitle,
                track: shared.TrackConstants.walkInWaitlistPageTrack,
              ) ??
              'Add Walk-In Guest');

    return shared.showResponsiveModal<WaitlistGuestFormResult>(
      context: context,
      title: title,
      maxWidth: 560,
      child: WaitlistGuestFormSheet(existingEntry: existingEntry),
    );
  }

  @override
  State<WaitlistGuestFormSheet> createState() => _WaitlistGuestFormSheetState();
}

class _WaitlistGuestFormSheetState extends State<WaitlistGuestFormSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _notesController;
  late final FocusNode _nameFocusNode;
  late final FocusNode _phoneFocusNode;
  late final FocusNode _notesFocusNode;
  late final ValueNotifier<int> _partySizeNotifier;
  late final ValueNotifier<SeatingPreference> _preferenceNotifier;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    _nameController = TextEditingController(text: existing?.guestName ?? '');
    _phoneController = TextEditingController(text: existing?.phoneNumber ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _nameFocusNode = FocusNode();
    _phoneFocusNode = FocusNode();
    _notesFocusNode = FocusNode();
    _partySizeNotifier = ValueNotifier<int>(existing?.partySize ?? 2);
    _preferenceNotifier = ValueNotifier<SeatingPreference>(
      existing?.seatingPreference ?? SeatingPreference.any,
    );
  }

  @override
  void dispose() {
    _nameController.clear();
    _nameController.dispose();
    _phoneController.clear();
    _phoneController.dispose();
    _notesController.clear();
    _notesController.dispose();
    _nameFocusNode.dispose();
    _phoneFocusNode.dispose();
    _notesFocusNode.dispose();
    _partySizeNotifier.dispose();
    _preferenceNotifier.dispose();
    super.dispose();
  }

  String _preferenceLabel(BuildContext context, SeatingPreference pref) {
    switch (pref) {
      case SeatingPreference.any:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefAny,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Any Table';
      case SeatingPreference.indoor:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefIndoor,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Indoor';
      case SeatingPreference.outdoor:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefOutdoor,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Outdoor / Patio';
      case SeatingPreference.window:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefWindow,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Window Seat';
      case SeatingPreference.quiet:
        return context.tr(
              shared.LocaleKeys.walkInWaitlistPrefQuiet,
              track: shared.TrackConstants.walkInWaitlistPageTrack,
            ) ??
            'Quiet Corner';
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final phone = _phoneController.text.trim();
    final notes = _notesController.text.trim();
    Navigator.of(context).pop(
      WaitlistGuestFormResult(
        guestName: _nameController.text.trim(),
        partySize: _partySizeNotifier.value,
        phoneNumber: phone.isEmpty ? null : phone,
        seatingPreference: _preferenceNotifier.value,
        notes: notes.isEmpty ? null : notes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isEdit = widget.existingEntry != null;
    final showCompactHeader = MediaQuery.sizeOf(context).width <= 560;
    final bottomPadding = 20.0 + MediaQuery.viewPaddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        showCompactHeader ? 8 : 20,
        20,
        bottomPadding,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showCompactHeader) ...[
              Row(
                children: [
                  Icon(Icons.person_add_alt_1, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isEdit
                          ? (context.tr(
                                  shared.LocaleKeys.walkInWaitlistEditFormTitle,
                                  track: shared
                                      .TrackConstants
                                      .walkInWaitlistPageTrack,
                                ) ??
                                'Edit Walk-In Guest')
                          : (context.tr(
                                  shared.LocaleKeys.walkInWaitlistAddFormTitle,
                                  track: shared
                                      .TrackConstants
                                      .walkInWaitlistPageTrack,
                                ) ??
                                'Add Walk-In Guest'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            TextFormField(
              controller: _nameController,
              focusNode: _nameFocusNode,
              autofocus: true,
              autocorrect: false,
              maxLength: 50,
              autofillHints: const [AutofillHints.name],
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'[0-9]')),
                FilteringTextInputFormatter.deny(RegExp(r'^\s+')),
                FilteringTextInputFormatter.deny(RegExp(r' {2,}')),
              ],
              onFieldSubmitted: (_) => _phoneFocusNode.requestFocus(),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return context.tr(
                        shared.LocaleKeys.walkInWaitlistGuestNameRequired,
                        track: shared.TrackConstants.walkInWaitlistPageTrack,
                      ) ??
                      "Please enter the guest's name";
                }
                return null;
              },
              decoration: InputDecoration(
                counterText: '',
                labelText:
                    context.tr(
                      shared.LocaleKeys.walkInWaitlistGuestNameLabel,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'Guest Name *',
                hintText:
                    context.tr(
                      shared.LocaleKeys.walkInWaitlistGuestNameHint,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'e.g. Aarav Patel',
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Party size stepper
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.groups_outlined, color: colorScheme.primary),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            context.tr(
                                  shared
                                      .LocaleKeys
                                      .walkInWaitlistPartySizeLabel,
                                  track: shared
                                      .TrackConstants
                                      .walkInWaitlistPageTrack,
                                ) ??
                                'Party Size',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<int>(
                    valueListenable: _partySizeNotifier,
                    builder: (context, size, _) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton.filledTonal(
                            onPressed: size > 1
                                ? () => _partySizeNotifier.value = size - 1
                                : null,
                            icon: const Icon(Icons.remove, size: 18),
                            visualDensity: VisualDensity.compact,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              '$size',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: size < 30
                                ? () => _partySizeNotifier.value = size + 1
                                : null,
                            icon: const Icon(Icons.add, size: 18),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _phoneController,
              focusNode: _phoneFocusNode,
              autocorrect: false,
              autofillHints: const [AutofillHints.telephoneNumber],
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s()]')),
              ],
              onFieldSubmitted: (_) => _notesFocusNode.requestFocus(),
              decoration: InputDecoration(
                labelText:
                    context.tr(
                      shared.LocaleKeys.walkInWaitlistPhoneLabel,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'Phone Number',
                hintText:
                    context.tr(
                      shared.LocaleKeys.walkInWaitlistPhoneHint,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'Optional contact number',
                prefixIcon: const Icon(Icons.phone_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),

            Text(
              context.tr(
                    shared.LocaleKeys.walkInWaitlistPreferenceLabel,
                    track: shared.TrackConstants.walkInWaitlistPageTrack,
                  ) ??
                  'Seating Preference',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<SeatingPreference>(
              valueListenable: _preferenceNotifier,
              builder: (context, selected, _) {
                return Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: SeatingPreference.values.map((pref) {
                    return ChoiceChip(
                      label: Text(_preferenceLabel(context, pref)),
                      selected: selected == pref,
                      onSelected: (_) => _preferenceNotifier.value = pref,
                    );
                  }).toList(),
                );
              },
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _notesController,
              focusNode: _notesFocusNode,
              maxLines: 2,
              maxLength: 200,
              decoration: InputDecoration(
                labelText:
                    context.tr(
                      shared.LocaleKeys.walkInWaitlistNotesLabel,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'Notes (Optional)',
                hintText:
                    context.tr(
                      shared.LocaleKeys.walkInWaitlistNotesHint,
                      track: shared.TrackConstants.walkInWaitlistPageTrack,
                    ) ??
                    'High chair, stroller, celebration, allergies...',
                prefixIcon: const Icon(Icons.notes_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      context.tr(
                            shared.LocaleKeys.commonCancel,
                            track: shared.TrackConstants.commonTrack,
                          ) ??
                          'Cancel',
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check),
                    label: Text(
                      context.tr(
                            shared.LocaleKeys.walkInWaitlistSaveGuestBtn,
                            track:
                                shared.TrackConstants.walkInWaitlistPageTrack,
                          ) ??
                          'Save Guest',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
