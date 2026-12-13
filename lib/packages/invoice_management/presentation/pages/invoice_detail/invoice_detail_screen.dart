import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:coozy_the_cafe/packages/shared/gen/assets.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/coozy_core.dart' as core;
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../bloc/invoice_management_bloc.dart';
import '../../../domain/entities/invoice_management_entity.dart';
import '../../../domain/services/invoice_pdf_generator.dart';
import 'invoice_detail_screen_actions.dart';

class InvoiceDetailScreen extends StatefulWidget {
  final int invoiceId;
  final String? hashId;
  final String? orderHashId;
  final InvoiceEntity? initialInvoice;
  final bool fromCheckout;

  const InvoiceDetailScreen({
    super.key,
    this.invoiceId = 0,
    this.hashId,
    this.orderHashId,
    this.initialInvoice,
    this.fromCheckout = false,
  }) : assert(
         invoiceId != 0 || hashId != null || orderHashId != null,
         'Either invoiceId, hashId, or orderHashId must be provided',
       );

  @override
  State<InvoiceDetailScreen> createState() => _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends State<InvoiceDetailScreen> {
  bool _hasUpdated = false;
  Uint8List? _prebuiltThermalBytes;
  Uint8List? _prebuiltA4Bytes;
  bool _isPrebuildingPdf = false;
  int? _prebuiltInvoiceId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (widget.hashId != null) {
          // Load by invoice's own hashId
          context.read<InvoiceManagementBloc>().add(
            LoadInvoiceDetailsByHashIdEvent(widget.hashId!),
          );
        } else if (widget.orderHashId != null) {
          // Load by linked order's hashId
          context.read<InvoiceManagementBloc>().add(
            LoadInvoiceDetailsByOrderHashIdEvent(widget.orderHashId!),
          );
        } else {
          // Load by integer invoiceId
          context.read<InvoiceManagementBloc>().add(
            LoadInvoiceDetailsEvent(widget.invoiceId),
          );
        }
      }
    });
  }

  /// Pre-generates the invoice PDF (thermal and A4) in the background
  /// immediately after invoice details are loaded by the BLoC.
  Future<void> _prebuildPdf(InvoiceDetailsEntity details) async {
    if (_isPrebuildingPdf || _prebuiltInvoiceId == details.invoice.id) return;
    _isPrebuildingPdf = true;

    try {
      final thermalBytes = await InvoicePdfGenerator.generatePdf(
        details: details,
        isA4Format: false,
        is58mm: false,
      );
      if (mounted) {
        setState(() {
          _prebuiltThermalBytes = thermalBytes;
          _prebuiltInvoiceId = details.invoice.id;
        });
      }

      final a4Bytes = await InvoicePdfGenerator.generatePdf(
        details: details,
        isA4Format: true,
        is58mm: false,
      );
      if (mounted) {
        setState(() {
          _prebuiltA4Bytes = a4Bytes;
        });
      }
    } catch (e) {
      core.PlatformUtils.debugLog(
        InvoiceDetailScreen,
        'Background pre-build PDF failed: $e',
      );
    } finally {
      _isPrebuildingPdf = false;
    }
  }

  void _handleBackNavigation(BuildContext context) {
    if (widget.fromCheckout) {
      context.go(core.AppRoutePath.homeRoute);
    } else if (context.canPop()) {
      context.pop(_hasUpdated);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(_hasUpdated);
    } else {
      context.go(core.AppRoutePath.homeRoute);
    }
  }

  List<Widget> _buildAppBarActions(
    BuildContext context, {
    Uint8List? prebuiltThermalBytes,
    Uint8List? prebuiltA4Bytes,
  }) {
    final bool isMobile = shared.ResponsiveLayout.isMobile(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final thermal = prebuiltThermalBytes ?? _prebuiltThermalBytes;
    final a4 = prebuiltA4Bytes ?? _prebuiltA4Bytes;

    if (isMobile) {
      return [
        IconButton(
          icon: const Icon(Icons.share_outlined),
          tooltip:
              context.tr(
                shared.LocaleKeys.invoiceActionShare,
                track: shared.TrackConstants.invoicePageTrack,
              ) ??
              'Share',
          onPressed: () => InvoiceDetailScreenActions.onShare(context),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          tooltip:
              context.tr(
                shared.LocaleKeys.invoiceActionMoreOptions,
                track: shared.TrackConstants.invoicePageTrack,
              ) ??
              'More options',
          onSelected: (value) {
            switch (value) {
              case 'preview':
                InvoiceDetailScreenActions.onPreviewPdf(
                  context,
                  prebuiltThermalBytes: thermal,
                  prebuiltA4Bytes: a4,
                );
                break;
              case 'print':
                InvoiceDetailScreenActions.onPrint(context);
                break;
              case 'download':
                InvoiceDetailScreenActions.onDownload(context);
                break;
              case 'whatsapp':
                InvoiceDetailScreenActions.onWhatsApp(context);
                break;
              case 'sms':
                InvoiceDetailScreenActions.onSendSms(context);
                break;
            }
          },
          itemBuilder: (BuildContext popupContext) => [
            PopupMenuItem<String>(
              value: 'preview',
              child: Row(
                children: [
                  Icon(
                    Icons.picture_as_pdf_outlined,
                    size: 20,
                    color: colorScheme.onSurface,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.tr(
                          shared.LocaleKeys.invoiceActionPreviewPdf,
                          track: shared.TrackConstants.invoicePageTrack,
                        ) ??
                        'Preview PDF',
                  ),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'print',
              child: Row(
                children: [
                  Icon(
                    Icons.print_outlined,
                    size: 20,
                    color: colorScheme.onSurface,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.tr(
                          shared.LocaleKeys.invoiceActionPrint,
                          track: shared.TrackConstants.invoicePageTrack,
                        ) ??
                        'Print',
                  ),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'download',
              child: Row(
                children: [
                  Icon(
                    Icons.file_download_outlined,
                    size: 20,
                    color: colorScheme.onSurface,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.tr(
                          shared.LocaleKeys.invoiceActionDownload,
                          track: shared.TrackConstants.invoicePageTrack,
                        ) ??
                        'Download PDF',
                  ),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'whatsapp',
              child: Row(
                children: [
                  Icon(
                    FontAwesomeIcons.whatsapp.data,
                    size: 20,
                    color: const Color(0xFF25D366),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.tr(
                          shared.LocaleKeys.invoiceActionWhatsapp,
                          track: shared.TrackConstants.invoicePageTrack,
                        ) ??
                        'WhatsApp',
                  ),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'sms',
              child: Row(
                children: [
                  Icon(
                    Icons.sms_outlined,
                    size: 20,
                    color: colorScheme.onSurface,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    context.tr(
                          shared.LocaleKeys.invoiceActionSms,
                          track: shared.TrackConstants.invoicePageTrack,
                        ) ??
                        'Send SMS',
                  ),
                ],
              ),
            ),
          ],
        ),
      ];
    }

    // Tablet / Desktop / Web layout: show full action buttons
    return [
      IconButton(
        icon: const Icon(Icons.picture_as_pdf_outlined),
        tooltip:
            context.tr(
              shared.LocaleKeys.invoiceActionPreviewPdf,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'Preview PDF',
        onPressed: () => InvoiceDetailScreenActions.onPreviewPdf(
          context,
          prebuiltThermalBytes: thermal,
          prebuiltA4Bytes: a4,
        ),
      ),
      IconButton(
        icon: const Icon(Icons.share_outlined),
        tooltip:
            context.tr(
              shared.LocaleKeys.invoiceActionShare,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'Share',
        onPressed: () => InvoiceDetailScreenActions.onShare(context),
      ),
      IconButton(
        icon: const Icon(Icons.sms_outlined),
        tooltip:
            context.tr(
              shared.LocaleKeys.invoiceActionSms,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'Send SMS',
        onPressed: () => InvoiceDetailScreenActions.onSendSms(context),
      ),
      IconButton(
        icon: Icon(FontAwesomeIcons.whatsapp.data),
        tooltip:
            context.tr(
              shared.LocaleKeys.invoiceActionWhatsapp,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'WhatsApp',
        onPressed: () => InvoiceDetailScreenActions.onWhatsApp(context),
      ),
      IconButton(
        icon: const Icon(Icons.file_download_outlined),
        tooltip:
            context.tr(
              shared.LocaleKeys.invoiceActionDownload,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'Download PDF',
        onPressed: () => InvoiceDetailScreenActions.onDownload(context),
      ),
      IconButton(
        icon: const Icon(Icons.print_outlined),
        tooltip:
            context.tr(
              shared.LocaleKeys.invoiceActionPrint,
              track: shared.TrackConstants.invoicePageTrack,
            ) ??
            'Print',
        onPressed: () => InvoiceDetailScreenActions.onPrint(context),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final state = context.watch<InvoiceManagementBloc>().state;
    Uint8List? prebuiltThermal;
    Uint8List? prebuiltA4;
    if (state is InvoiceManagementLoadedState) {
      prebuiltThermal = state.prebuiltThermalBytes;
      prebuiltA4 = state.prebuiltA4Bytes;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackNavigation(context);
      },
      child: SafeArea(
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              context.tr(
                    shared.LocaleKeys.invoiceDetailTitle,
                    track: shared.TrackConstants.invoicePageTrack,
                  ) ??
                  'Invoice Details',
              style: const TextStyle(fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => _handleBackNavigation(context),
            ),
            actions: _buildAppBarActions(
              context,
              prebuiltThermalBytes: prebuiltThermal,
              prebuiltA4Bytes: prebuiltA4,
            ),
          ),
          body: BlocConsumer<InvoiceManagementBloc, InvoiceManagementState>(
            listener: (context, state) {
              if (state is InvoiceManagementLoadedState &&
                  state.selectedInvoiceDetails != null) {
                _prebuildPdf(state.selectedInvoiceDetails!);
              }
            },
            builder: (context, state) {
              InvoiceDetailsEntity? details;
              if (state is InvoiceManagementLoadedState) {
                details = state.selectedInvoiceDetails;
              }

              if (details == null &&
                  state is InvoiceManagementLoadedState &&
                  state.isLoadingDetails) {
                return const shared.LoadingPage();
              }

              if (state is InvoiceManagementLoadingState) {
                return const shared.LoadingPage();
              }

              final inv = details?.invoice ?? widget.initialInvoice;
              if (inv == null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 64,
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.tr(
                              shared.LocaleKeys.commonNoDataFoundMsg,
                              track: shared.TrackConstants.commonTrack,
                            ) ??
                            'Invoice details not found',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.arrow_back),
                        label: Text(
                          context.tr(
                                shared.LocaleKeys.commonBack,
                                track: shared.TrackConstants.commonTrack,
                              ) ??
                              'Go Back',
                        ),
                        onPressed: () => _handleBackNavigation(context),
                      ),
                    ],
                  ),
                );
              }

              final items = details?.items ?? [];

              final createdDateStr = inv.createdDate != null
                  ? (core.DateUtil.localFormat(
                          inv.createdDate,
                          'dd MMM yyyy - hh:mm a',
                        ) ??
                        '')
                  : '';

              return Column(
                children: [
                  Container(
                    color: colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.3,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: details != null
                                ? () => InvoiceDetailScreenActions.onReturn(
                                    context,
                                    details!,
                                  )
                                : null,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.tr(
                                      shared.LocaleKeys.invoiceActionReturn,
                                      track: shared
                                          .TrackConstants
                                          .invoicePageTrack,
                                    ) ??
                                    'RETURN',
                                maxLines: 1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.redAccent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: () =>
                                InvoiceDetailScreenActions.onDelete(
                                  context,
                                  inv.id,
                                  details: details,
                                  fromCheckout: widget.fromCheckout,
                                ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.tr(
                                      shared.LocaleKeys.invoiceActionDelete,
                                      track: shared
                                          .TrackConstants
                                          .invoicePageTrack,
                                    ) ??
                                    'DELETE',
                                maxLines: 1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            onPressed: details != null
                                ? () async {
                                    final updated =
                                        await InvoiceDetailScreenActions.onEdit(
                                          context,
                                          details!,
                                        );
                                    if (updated == true && mounted) {
                                      _hasUpdated = true;
                                    }
                                  }
                                : null,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                context.tr(
                                      shared.LocaleKeys.invoiceActionEdit,
                                      track: shared
                                          .TrackConstants
                                          .invoicePageTrack,
                                    ) ??
                                    'EDIT',
                                maxLines: 1,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundColor: const Color(0xFF6D4C41),
                              child: Image.asset(
                                Assets.images.appLogoClearBg.path,
                              ).paddingAll(5),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'COOZY THE CAFE',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Shop 24, Marvella business hub, pal adajan',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              '+919725002491',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const Divider(height: 24),
                            // Receipt No
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  context.tr(
                                        shared.LocaleKeys.invoiceReceiptNoLabel,
                                        track: shared
                                            .TrackConstants
                                            .invoicePageTrack,
                                      ) ??
                                      'Receipt No',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      inv.hashId.isNotEmpty
                                          ? inv.hashId
                                          : 'MD-${inv.id}',
                                      textAlign: TextAlign.end,
                                      maxLines: 1,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Date row
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  context.tr(
                                        shared.LocaleKeys.invoiceDateLabel,
                                        track: shared
                                            .TrackConstants
                                            .invoicePageTrack,
                                      ) ??
                                      'Date',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      createdDateStr,
                                      textAlign: TextAlign.end,
                                      maxLines: 1,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: colorScheme.onSurface,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            // Table row below Date
                            () {
                              final tableName =
                                  (details?.tableName != null &&
                                      details!.tableName!.isNotEmpty)
                                  ? details.tableName!
                                  : (inv.orderId != null
                                        ? (context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .invoiceTableNumberLabel,
                                                track: shared
                                                    .TrackConstants
                                                    .invoicePageTrack,
                                                params: {
                                                  'id': '${inv.orderId}',
                                                },
                                              ) ??
                                              'Table ${inv.orderId}')
                                        : (context.tr(
                                                shared
                                                    .LocaleKeys
                                                    .invoiceDineInLabel,
                                                track: shared
                                                    .TrackConstants
                                                    .invoicePageTrack,
                                              ) ??
                                              'Dine-In'));
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    context.tr(
                                          shared
                                              .LocaleKeys
                                              .invoiceTableDineInLabel,
                                          track: shared
                                              .TrackConstants
                                              .invoicePageTrack,
                                        ) ??
                                        'Table / Dine-In',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        tableName,
                                        textAlign: TextAlign.end,
                                        maxLines: 1,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.primary,
                                            ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }(),
                            const SizedBox(height: 6),
                            // Payment Mode row
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .invoicePaymentModeLabel,
                                        track: shared
                                            .TrackConstants
                                            .invoicePageTrack,
                                      ) ??
                                      'Payment Mode',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      inv.paymentMethodName ??
                                          context.tr(
                                            shared
                                                .LocaleKeys
                                                .invoiceDefaultPaymentCash,
                                            track: shared
                                                .TrackConstants
                                                .invoicePageTrack,
                                          ) ??
                                          'Cash',
                                      textAlign: TextAlign.end,
                                      maxLines: 1,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.onSurface,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const SizedBox(height: 8),
                            Container(
                              color: Colors.grey.shade100,
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 8,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Text(
                                      context.tr(
                                            shared.LocaleKeys.invoiceTableName,
                                            track: shared
                                                .TrackConstants
                                                .invoicePageTrack,
                                          ) ??
                                          'Name',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      context.tr(
                                            shared.LocaleKeys.invoiceTablePrice,
                                            track: shared
                                                .TrackConstants
                                                .invoicePageTrack,
                                          ) ??
                                          'Price',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      context.tr(
                                            shared.LocaleKeys.invoiceTableQty,
                                            track: shared
                                                .TrackConstants
                                                .invoicePageTrack,
                                          ) ??
                                          'Qty',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Text(
                                      context.tr(
                                            shared.LocaleKeys.invoiceTableTotal,
                                            track: shared
                                                .TrackConstants
                                                .invoicePageTrack,
                                          ) ??
                                          'Total',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ListView.separated(
                              shrinkWrap: true,
                              addAutomaticKeepAlives: false,
                              addRepaintBoundaries: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: items.isEmpty ? 1 : items.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, idx) {
                                if (items.isEmpty) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                      horizontal: 8,
                                    ),
                                    child: Text(
                                      context.tr(
                                            shared
                                                .LocaleKeys
                                                .invoiceEmptyReceiptItems,
                                            track: shared
                                                .TrackConstants
                                                .invoicePageTrack,
                                          ) ??
                                          'No items in receipt',
                                    ),
                                  );
                                }
                                final item = items[idx];
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                    horizontal: 8,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Text(item.itemName),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          core.CurrencyFormatter.format(
                                            value: item.unitPrice,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          '${item.quantity}',
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          core.CurrencyFormatter.format(
                                            value: item.totalPrice,
                                          ),
                                          textAlign: TextAlign.right,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                            const Divider(height: 24, thickness: 1),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  context.tr(
                                        shared.LocaleKeys.invoiceSubtotal,
                                        track: shared
                                            .TrackConstants
                                            .invoicePageTrack,
                                      ) ??
                                      'Subtotal',
                                  style: const TextStyle(color: Colors.grey),
                                ),
                                Text(
                                  core.CurrencyFormatter.format(
                                    value: inv.totalCost,
                                  ),
                                ),
                              ],
                            ),
                            if (inv.paymentMethodDetails != null &&
                                inv.paymentMethodDetails!.isNotEmpty) ...[
                              () {
                                try {
                                  final detailsMap = jsonDecode(
                                    inv.paymentMethodDetails!,
                                  ) as Map<String, dynamic>;
                                  final taxList =
                                      (detailsMap['taxDetails']
                                          as List<dynamic>?) ??
                                      [];
                                  final chargeList =
                                      (detailsMap['chargeDetails']
                                          as List<dynamic>?) ??
                                      [];
                                  final discountList =
                                      (detailsMap['discountDetails']
                                          as List<dynamic>?) ??
                                      [];
                                  final tipAmount =
                                      (detailsMap['tipAmount'] as num?)
                                          ?.toDouble() ??
                                      0.0;

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      ...discountList
                                          .where(
                                            (d) =>
                                                ((d['amount'] as num?)
                                                        ?.toDouble() ??
                                                    0.0) >
                                                0,
                                          )
                                          .map((d) {
                                            final name =
                                                d['name'] ??
                                                (context.tr(
                                                      shared
                                                          .LocaleKeys
                                                          .invoiceDiscountLabel,
                                                      track: shared
                                                          .TrackConstants
                                                          .invoicePageTrack,
                                                    ) ??
                                                    'Discount');
                                            final amt =
                                                (d['amount'] as num?)
                                                    ?.toDouble() ??
                                                0.0;
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    name.toString(),
                                                    style: const TextStyle(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  Text(
                                                    '-${core.CurrencyFormatter.format(value: amt)}',
                                                    style: const TextStyle(
                                                      color: Colors.green,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            );
                                          }),
                                      ...taxList
                                          .where(
                                            (t) =>
                                                ((t['amount'] as num?)
                                                        ?.toDouble() ??
                                                    0.0) >
                                                0,
                                          )
                                          .map((t) {
                                            final name =
                                                t['name'] ??
                                                (context.tr(
                                                      shared
                                                          .LocaleKeys
                                                          .invoiceTaxLabel,
                                                      track: shared
                                                          .TrackConstants
                                                          .invoicePageTrack,
                                                    ) ??
                                                    'Tax');
                                            final amt =
                                                (t['amount'] as num?)
                                                    ?.toDouble() ??
                                                0.0;
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    name.toString(),
                                                    style: const TextStyle(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  Text(
                                                    '+${core.CurrencyFormatter.format(value: amt)}',
                                                  ),
                                                ],
                                              ),
                                            );
                                          }),
                                      ...chargeList
                                          .where(
                                            (c) =>
                                                ((c['amount'] as num?)
                                                        ?.toDouble() ??
                                                    0.0) >
                                                0,
                                          )
                                          .map((c) {
                                            final name =
                                                c['name'] ??
                                                (context.tr(
                                                      shared
                                                          .LocaleKeys
                                                          .invoiceExtraChargeDefaultName,
                                                      track: shared
                                                          .TrackConstants
                                                          .invoicePageTrack,
                                                    ) ??
                                                    'Extra Charge');
                                            final amt =
                                                (c['amount'] as num?)
                                                    ?.toDouble() ??
                                                0.0;
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                top: 4,
                                              ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    name.toString(),
                                                    style: const TextStyle(
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  Text(
                                                    '+${core.CurrencyFormatter.format(value: amt)}',
                                                  ),
                                                ],
                                              ),
                                            );
                                          }),
                                      if (tipAmount > 0)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                context.tr(
                                                      shared
                                                          .LocaleKeys
                                                          .invoiceTipLabel,
                                                      track: shared
                                                          .TrackConstants
                                                          .invoicePageTrack,
                                                    ) ??
                                                    'Tip',
                                                style: TextStyle(
                                                  color: colorScheme.primary,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              Text(
                                                '+${core.CurrencyFormatter.format(value: tipAmount)}',
                                                style: TextStyle(
                                                  color: colorScheme.primary,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  );
                                } catch (_) {
                                  return const SizedBox.shrink();
                                }
                              }(),
                            ] else if (inv.taxCost > 0 ||
                                inv.discountAmount > 0) ...[
                              if (inv.discountAmount > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        context.tr(
                                              shared
                                                  .LocaleKeys
                                                  .invoiceDiscountLabel,
                                              track: shared
                                                  .TrackConstants
                                                  .invoicePageTrack,
                                            ) ??
                                            'Discount',
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        '-${core.CurrencyFormatter.format(value: inv.discountAmount)}',
                                        style: const TextStyle(
                                          color: Colors.green,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (inv.taxCost > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        context.tr(
                                              shared.LocaleKeys.invoiceTaxLabel,
                                              track: shared
                                                  .TrackConstants
                                                  .invoicePageTrack,
                                            ) ??
                                            'Tax',
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      ),
                                      Text(
                                        '+${core.CurrencyFormatter.format(value: inv.taxCost)}',
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  context.tr(
                                        shared.LocaleKeys.invoiceGrandTotal,
                                        track: shared
                                            .TrackConstants
                                            .invoicePageTrack,
                                      ) ??
                                      'Grand Total',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      core.CurrencyFormatter.format(
                                        value: inv.netPaymentAmount,
                                      ),
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .invoicePaymentMethodLabel,
                                        track: shared
                                            .TrackConstants
                                            .invoicePageTrack,
                                      ) ??
                                      'Payment Method',
                                ),
                                const SizedBox(width: 12),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      inv.paymentMethodName ??
                                          context.tr(
                                            shared
                                                .LocaleKeys
                                                .invoiceDefaultPaymentCash,
                                            track: shared
                                                .TrackConstants
                                                .invoicePageTrack,
                                          ) ??
                                          'Cash',
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if ((details?.paymentTransactions.length ?? 0) >
                                1) ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  context.tr(
                                        shared
                                            .LocaleKeys
                                            .invoicePaymentBreakdown,
                                        track: shared
                                            .TrackConstants
                                            .invoicePageTrack,
                                      ) ??
                                      'Payment Breakdown',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              ...details!.paymentTransactions.map((tx) {
                                final method =
                                    tx.paymentMethodName ??
                                    context.tr(
                                      shared
                                          .LocaleKeys
                                          .invoiceDefaultPaymentCash,
                                      track: shared
                                          .TrackConstants
                                          .invoicePageTrack,
                                    ) ??
                                    'Cash';
                                final amt = tx.amount ?? 0.0;
                                final ref = tx.transactionReference ?? '';
                                final shareToken = ref
                                    .split(' | ')
                                    .first
                                    .split(' - ')
                                    .first
                                    .replaceFirst('Split Guest ', '')
                                    .trim();
                                final guestTag =
                                    context.tr(
                                      shared.LocaleKeys.invoiceSplitGuestTag,
                                      track: shared
                                          .TrackConstants
                                          .invoicePageTrack,
                                      params: {'share': shareToken},
                                    ) ??
                                    'Guest $shareToken';
                                final label = ref.startsWith('Split Guest')
                                    ? '$method ($guestTag)'
                                    : method;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          label,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        core.CurrencyFormatter.format(
                                          value: amt,
                                        ),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                            if (inv.cashReceived != null &&
                                inv.cashReceived! > 0) ...[
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    context.tr(
                                          shared.LocaleKeys.invoiceCashReceived,
                                          track: shared
                                              .TrackConstants
                                              .invoicePageTrack,
                                        ) ??
                                        'Cash Received',
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        core.CurrencyFormatter.format(
                                          value: inv.cashReceived!,
                                        ),
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (inv.changeAmount != null &&
                                inv.changeAmount! > 0) ...[
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    context.tr(
                                          shared.LocaleKeys.invoiceChangeAmount,
                                          track: shared
                                              .TrackConstants
                                              .invoicePageTrack,
                                        ) ??
                                        'Change Amount',
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerRight,
                                      child: Text(
                                        core.CurrencyFormatter.format(
                                          value: inv.changeAmount!,
                                        ),
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 24),
                            Text(
                              context.tr(
                                    shared.LocaleKeys.invoiceFooterThankYou,
                                    track:
                                        shared.TrackConstants.invoicePageTrack,
                                  ) ??
                                  'Thank You , Visit Again.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontStyle: FontStyle.italic,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            // const SizedBox(height: 4),
                            // Text(
                            //   context.tr(
                            //         shared.LocaleKeys.invoiceFooterPoweredBy,
                            //         track:
                            //             shared.TrackConstants.invoicePageTrack,
                            //       ) ??
                            //       'Powered By Coozy The cafe POS',
                            //   style: theme.textTheme.bodyMedium?.copyWith(
                            //     fontStyle: FontStyle.italic,
                            //     color: colorScheme.onSurfaceVariant,
                            //   ),
                            // ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
