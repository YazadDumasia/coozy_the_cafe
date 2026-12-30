import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../../../../domain/utils/report_date_utils.dart';
import '../../../services/report_export_service.dart';
import 'report_empty_view.dart';

class ReportDataTable extends StatefulWidget {
  const ReportDataTable({
    super.key,
    required this.headers,
    required this.rows,
    this.columnFormats,
    this.onRowTap,
    this.primarySectionTitle,
    this.extraSections = const [],
  });

  final List<String> headers;
  final List<List<dynamic>> rows;
  final List<ReportColumnFormat>? columnFormats;
  final ValueChanged<int>? onRowTap;
  final String? primarySectionTitle;
  final List<ReportExportSection> extraSections;

  @override
  State<ReportDataTable> createState() => _ReportDataTableState();
}

class _ReportDataTableState extends State<ReportDataTable> {
  static const int _rowsPerPage = 25;
  static const int _numericSampleSize = 20;
  static final RegExp _nonNumericCharRegExp = RegExp(r'[^0-9.-]');
  static final RegExp _commaPercentRegExp = RegExp(r'[%,]');

  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;
  late final ScrollController _verticalScrollController;
  late final ScrollController _horizontalScrollController;
  late final ScrollController _sectionScrollController;
  late final ValueNotifier<String> _queryNotifier;
  late final ValueNotifier<int?> _sortColumnIndexNotifier;
  late final ValueNotifier<bool> _sortAscendingNotifier;
  late final ValueNotifier<int> _pageIndexNotifier;
  late final ValueNotifier<int> _sectionIndexNotifier;
  Timer? _searchDebounceTimer;

  late List<bool> _numericColumnsCache;
  late Map<List<dynamic>, int> _rowIndexMap;
  late List<String> _searchableStringsCache;

  String? _cachedQuery;
  int? _cachedSortCol;
  bool? _cachedSortAsc;
  List<List<dynamic>>? _cachedProcessedRows;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
    _verticalScrollController = ScrollController();
    _horizontalScrollController = ScrollController();
    _sectionScrollController = ScrollController();
    _queryNotifier = ValueNotifier<String>('');
    _sortColumnIndexNotifier = ValueNotifier<int?>(null);
    _sortAscendingNotifier = ValueNotifier<bool>(true);
    _pageIndexNotifier = ValueNotifier<int>(0);
    _sectionIndexNotifier = ValueNotifier<int>(0);
    _rebuildDataCaches();
  }

  List<String> get _activeHeaders {
    final idx = _sectionIndexNotifier.value;
    if (idx > 0 && idx - 1 < widget.extraSections.length) {
      return widget.extraSections[idx - 1].headers;
    }
    return widget.headers;
  }

  List<List<dynamic>> get _activeRows {
    final idx = _sectionIndexNotifier.value;
    if (idx > 0 && idx - 1 < widget.extraSections.length) {
      return widget.extraSections[idx - 1].rows;
    }
    return widget.rows;
  }

  List<ReportColumnFormat>? get _activeColumnFormats {
    final idx = _sectionIndexNotifier.value;
    if (idx > 0 && idx - 1 < widget.extraSections.length) {
      return widget.extraSections[idx - 1].columnFormats;
    }
    return widget.columnFormats;
  }

  @override
  void didUpdateWidget(covariant ReportDataTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.rows, widget.rows) ||
        !identical(oldWidget.headers, widget.headers) ||
        !identical(oldWidget.columnFormats, widget.columnFormats) ||
        !identical(oldWidget.extraSections, widget.extraSections)) {
      if (_sectionIndexNotifier.value > widget.extraSections.length) {
        _sectionIndexNotifier.value = 0;
      }
      _pageIndexNotifier.value = 0;
      _rebuildDataCaches();
    }
  }

  void _rebuildDataCaches() {
    final rows = _activeRows;
    final headers = _activeHeaders;
    final rowCount = rows.length;
    final colCount = headers.length;

    _rowIndexMap = Map<List<dynamic>, int>.identity();
    _searchableStringsCache = List<String>.filled(
      rowCount,
      '',
      growable: false,
    );
    for (int r = 0; r < rowCount; r++) {
      final row = rows[r];
      _rowIndexMap[row] = r;
      final buffer = StringBuffer();
      for (int c = 0; c < row.length; c++) {
        final cell = row[c];
        if (cell == null) continue;
        if (c > 0) buffer.write('\u0000');
        final fmt = _formatForColumn(c);
        buffer.write(
          ReportExportService.formatCellValue(cell, format: fmt).toLowerCase(),
        );
        buffer.write('\u0000');
        buffer.write(cell.toString().toLowerCase());
      }
      _searchableStringsCache[r] = buffer.toString();
    }

    _numericColumnsCache = List<bool>.generate(
      colCount,
      _computeIsColumnNumeric,
      growable: false,
    );
    _cachedProcessedRows = null;
  }

  bool _computeIsColumnNumeric(int colIndex) {
    final fmt = _formatForColumn(colIndex);
    if (fmt == ReportColumnFormat.currency ||
        fmt == ReportColumnFormat.count ||
        fmt == ReportColumnFormat.decimal ||
        fmt == ReportColumnFormat.percent) {
      return true;
    }
    final rows = _activeRows;
    if (rows.isEmpty) return false;
    final sampleCount = math.min(rows.length, _numericSampleSize);
    for (int i = 0; i < sampleCount; i++) {
      final row = rows[i];
      if (colIndex < row.length) {
        final val = row[colIndex];
        if (val == null) continue;
        if (val is num) return true;
        if (ReportDateUtils.parsePeriodDate(val) != null) return false;
        final cleanStr = val
            .toString()
            .replaceAll(_commaPercentRegExp, '')
            .trim();
        if (double.tryParse(cleanStr) != null) return true;
      }
    }
    return false;
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.clear();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    _sectionScrollController.dispose();
    _queryNotifier.dispose();
    _sortColumnIndexNotifier.dispose();
    _sortAscendingNotifier.dispose();
    _pageIndexNotifier.dispose();
    _sectionIndexNotifier.dispose();
    _cachedProcessedRows = null;
    _searchableStringsCache = const [];
    _rowIndexMap.clear();
    super.dispose();
  }

  ReportColumnFormat _formatForColumn(int colIndex) {
    final formats = _activeColumnFormats;
    if (formats != null && colIndex >= 0 && colIndex < formats.length) {
      return formats[colIndex];
    }
    return ReportColumnFormat.text;
  }

  bool _isColumnNumeric(int colIndex) {
    if (colIndex >= 0 && colIndex < _numericColumnsCache.length) {
      return _numericColumnsCache[colIndex];
    }
    return false;
  }

  List<List<dynamic>> _processRows(
    String query,
    int? sortIndex,
    bool ascending,
  ) {
    final normalizedQuery = query.trim().toLowerCase();
    if (_cachedProcessedRows != null &&
        _cachedQuery == normalizedQuery &&
        _cachedSortCol == sortIndex &&
        _cachedSortAsc == ascending) {
      return _cachedProcessedRows!;
    }

    final rows = _activeRows;
    final headers = _activeHeaders;
    List<List<dynamic>> result;
    if (normalizedQuery.isNotEmpty) {
      result = [];
      for (int i = 0; i < rows.length; i++) {
        if (_searchableStringsCache[i].contains(normalizedQuery)) {
          result.add(rows[i]);
        }
      }
    } else {
      result = List<List<dynamic>>.of(rows);
    }

    if (sortIndex != null &&
        sortIndex >= 0 &&
        sortIndex < headers.length &&
        result.length > 1) {
      final sortKeys = Map<List<dynamic>, _SortKey>.identity();
      for (final row in result) {
        final raw = sortIndex < row.length ? row[sortIndex] : null;
        sortKeys[row] = _buildSortKey(raw, row);
      }
      result.sort((a, b) {
        final cmp = sortKeys[a]!.compareTo(sortKeys[b]!);
        return ascending ? cmp : -cmp;
      });
    }

    _cachedQuery = normalizedQuery;
    _cachedSortCol = sortIndex;
    _cachedSortAsc = ascending;
    _cachedProcessedRows = result;
    return result;
  }

  _SortKey _buildSortKey(dynamic val, List<dynamic> row) {
    if (val == null) return const _SortKey.nullValue();
    if (val is num) return _SortKey.number(val.toDouble());

    final str = val.toString().trim();
    if (str.isEmpty || str == '—') return const _SortKey.nullValue();

    final parsedDate = ReportDateUtils.parsePeriodDate(str);
    if (parsedDate != null) {
      return _SortKey.date(parsedDate.millisecondsSinceEpoch, row.join('|'));
    }

    final clean = str.replaceAll(_nonNumericCharRegExp, '');
    if (clean.isNotEmpty) {
      final parsedNum = double.tryParse(clean);
      if (parsedNum != null) {
        return _SortKey.number(parsedNum);
      }
    }

    return _SortKey.text(str.toLowerCase());
  }

  Widget _buildFilterAndSortBar(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    int totalCount,
    int filteredCount,
  ) {
    final countFormatter = NumberFormat.decimalPattern();
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 550;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              isWide
                  ? SizedBox(
                      width: 280,
                      child: _buildSearchBox(context, theme, scheme),
                    )
                  : Expanded(child: _buildSearchBox(context, theme, scheme)),
              if (isWide) const Spacer() else const SizedBox(width: 8),
              ValueListenableBuilder<int?>(
                valueListenable: _sortColumnIndexNotifier,
                builder: (context, sortIndex, _) {
                  if (sortIndex == null) return const SizedBox.shrink();
                  return ValueListenableBuilder<bool>(
                    valueListenable: _sortAscendingNotifier,
                    builder: (context, ascending, _) {
                      final headers = _activeHeaders;
                      final colName = sortIndex < headers.length
                          ? headers[sortIndex]
                          : '';
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer.withValues(
                              alpha: 0.35,
                            ),
                            border: Border.all(
                              color: scheme.primary.withValues(alpha: 0.5),
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () {
                                  _sortAscendingNotifier.value = !ascending;
                                  _pageIndexNotifier.value = 0;
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        ascending
                                            ? Icons.arrow_upward_rounded
                                            : Icons.arrow_downward_rounded,
                                        size: 16,
                                        color: scheme.primary,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        colName,
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.bold,
                                              color: scheme.onSurface,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 2),
                              Tooltip(
                                message:
                                    context.tr(
                                      shared
                                          .LocaleKeys
                                          .reportPageTableClearSort,
                                      track:
                                          shared.TrackConstants.reportPageTrack,
                                    ) ??
                                    'Clear sort',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    _sortColumnIndexNotifier.value = null;
                                    _sortAscendingNotifier.value = true;
                                    _pageIndexNotifier.value = 0;
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 14,
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.4),
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.format_list_numbered_rounded,
                      size: 15,
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      filteredCount == totalCount
                          ? (context.tr(
                                  shared.LocaleKeys.reportPageTableRowsCount,
                                  track: shared.TrackConstants.reportPageTrack,
                                  params: {
                                    'count': countFormatter.format(totalCount),
                                  },
                                ) ??
                                '${countFormatter.format(totalCount)} rows')
                          : (context.tr(
                                  shared
                                      .LocaleKeys
                                      .reportPageTableRowsFilteredCount,
                                  track: shared.TrackConstants.reportPageTrack,
                                  params: {
                                    'filtered': countFormatter.format(
                                      filteredCount,
                                    ),
                                    'total': countFormatter.format(totalCount),
                                  },
                                ) ??
                                '${countFormatter.format(filteredCount)} / ${countFormatter.format(totalCount)} rows'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchBox(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
  ) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        autocorrect: false,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
        decoration: InputDecoration(
          isDense: true,
          hintText:
              context.tr(
                shared.LocaleKeys.commonSearchHint,
                track: shared.TrackConstants.commonTrack,
              ) ??
              'Search...',
          hintStyle: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurface.withValues(alpha: 0.45),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: 20,
            color: scheme.primary,
          ),
          suffixIcon: ValueListenableBuilder<String>(
            valueListenable: _queryNotifier,
            builder: (context, query, _) {
              if (query.isEmpty) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                tooltip:
                    context.tr(
                      shared.LocaleKeys.reportPageTableClearSearch,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Clear search',
                onPressed: _clearSearch,
              );
            },
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 10,
          ),
        ),
        onChanged: (val) {
          _searchDebounceTimer?.cancel();
          _searchDebounceTimer = Timer(const Duration(milliseconds: 200), () {
            if (!mounted) return;
            _queryNotifier.value = val;
            _pageIndexNotifier.value = 0;
          });
        },
      ),
    );
  }

  void _clearSearch() {
    _searchDebounceTimer?.cancel();
    _searchController.clear();
    _queryNotifier.value = '';
    _pageIndexNotifier.value = 0;
  }

  Widget _buildSectionSwitcher(
    BuildContext context,
    ThemeData theme,
    ColorScheme scheme,
    int selectedIdx,
  ) {
    final countFmt = NumberFormat.decimalPattern();
    final sections = <(String, int)>[
      (
        widget.primarySectionTitle ??
            (context.tr(
                  shared.LocaleKeys.reportPageExportSectionForecasts,
                  track: shared.TrackConstants.reportPageTrack,
                ) ??
                'Summary'),
        widget.rows.length,
      ),
      for (final extra in widget.extraSections)
        (extra.title, extra.rows.length),
    ];

    return SizedBox(
      height: 46,
      child: ListView.separated(
        controller: _sectionScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final (title, rowCount) = sections[idx];
          final selected = selectedIdx == idx;
          return ChoiceChip(
            label: Text(
              '$title (${countFmt.format(rowCount)})',
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected ? scheme.primary : scheme.onSurface,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            selected: selected,
            selectedColor: scheme.primary.withValues(alpha: 0.16),
            side: BorderSide(
              color: selected
                  ? scheme.primary
                  : scheme.outlineVariant.withValues(alpha: 0.6),
            ),
            onSelected: (_) {
              if (_sectionIndexNotifier.value == idx) return;
              _sectionIndexNotifier.value = idx;
              _sortColumnIndexNotifier.value = null;
              _sortAscendingNotifier.value = true;
              _pageIndexNotifier.value = 0;
              _rebuildDataCaches();
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final bottomPad = bottomInset > 16 ? bottomInset : 16.0;

    if (widget.rows.isEmpty &&
        widget.extraSections.every((s) => s.rows.isEmpty)) {
      return const ReportEmptyView();
    }

    return ValueListenableBuilder<int>(
      valueListenable: _sectionIndexNotifier,
      builder: (context, sectionIdx, _) {
        final activeRows = _activeRows;
        final activeHeaders = _activeHeaders;

        return Column(
          children: [
            if (widget.extraSections.isNotEmpty)
              _buildSectionSwitcher(context, theme, scheme, sectionIdx),
            Expanded(
              child: activeRows.isEmpty
                  ? const ReportEmptyView()
                  : ValueListenableBuilder<String>(
                      valueListenable: _queryNotifier,
                      builder: (context, query, _) {
                        return ValueListenableBuilder<int?>(
                          valueListenable: _sortColumnIndexNotifier,
                          builder: (context, sortIndex, _) {
                            return ValueListenableBuilder<bool>(
                              valueListenable: _sortAscendingNotifier,
                              builder: (context, ascending, _) {
                                final processedRows = _processRows(
                                  query,
                                  sortIndex,
                                  ascending,
                                );

                                return Column(
                                  children: [
                                    _buildFilterAndSortBar(
                                      context,
                                      theme,
                                      scheme,
                                      activeRows.length,
                                      processedRows.length,
                                    ),
                                    Expanded(
                                      child: processedRows.isEmpty
                                          ? ReportEmptyView(
                                              icon: Icons.search_off_rounded,
                                              title:
                                                  context.tr(
                                                    shared
                                                        .LocaleKeys
                                                        .reportPageTableNoMatches,
                                                    track: shared
                                                        .TrackConstants
                                                        .reportPageTrack,
                                                    params: {
                                                      'query': query.trim(),
                                                    },
                                                  ) ??
                                                  'No records matching "${query.trim()}"',
                                              subtitle:
                                                  context.tr(
                                                    shared
                                                        .LocaleKeys
                                                        .reportPageSearchEmptySubtitle,
                                                    track: shared
                                                        .TrackConstants
                                                        .reportPageTrack,
                                                  ) ??
                                                  'Try a different keyword or clear the search filter.',
                                              actionLabel:
                                                  context.tr(
                                                    shared
                                                        .LocaleKeys
                                                        .commonClear,
                                                    track: shared
                                                        .TrackConstants
                                                        .commonTrack,
                                                  ) ??
                                                  'Clear',
                                              onAction: _clearSearch,
                                            )
                                          : ValueListenableBuilder<int>(
                                              valueListenable:
                                                  _pageIndexNotifier,
                                              builder: (context, rawPageIndex, _) {
                                                final totalPages =
                                                    (processedRows.length /
                                                            _rowsPerPage)
                                                        .ceil()
                                                        .clamp(1, 999999);
                                                final currentPage = rawPageIndex
                                                    .clamp(0, totalPages - 1);
                                                final startIdx =
                                                    currentPage * _rowsPerPage;
                                                final endIdx = math.min(
                                                  startIdx + _rowsPerPage,
                                                  processedRows.length,
                                                );
                                                final pageRows = processedRows
                                                    .sublist(startIdx, endIdx);

                                                return Column(
                                                  children: [
                                                    Expanded(
                                                      child: LayoutBuilder(
                                                        builder: (context, constraints) {
                                                          return Scrollbar(
                                                            controller:
                                                                _verticalScrollController,
                                                            child: SingleChildScrollView(
                                                              controller:
                                                                  _verticalScrollController,
                                                              keyboardDismissBehavior:
                                                                  ScrollViewKeyboardDismissBehavior
                                                                      .onDrag,
                                                              padding:
                                                                  EdgeInsets.fromLTRB(
                                                                    16,
                                                                    4,
                                                                    16,
                                                                    totalPages >
                                                                            1
                                                                        ? 8
                                                                        : bottomPad,
                                                                  ),
                                                              scrollDirection:
                                                                  Axis.vertical,
                                                              child: Scrollbar(
                                                                controller:
                                                                    _horizontalScrollController,
                                                                child: SingleChildScrollView(
                                                                  controller:
                                                                      _horizontalScrollController,
                                                                  scrollDirection:
                                                                      Axis.horizontal,
                                                                  child: ConstrainedBox(
                                                                    constraints: BoxConstraints(
                                                                      minWidth: math.max(
                                                                        0,
                                                                        constraints.maxWidth -
                                                                            32,
                                                                      ),
                                                                    ),
                                                                    child: ClipRRect(
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                            12,
                                                                          ),
                                                                      child: Container(
                                                                        decoration: BoxDecoration(
                                                                          border: Border.all(
                                                                            color: scheme.outlineVariant.withValues(
                                                                              alpha: 0.5,
                                                                            ),
                                                                          ),
                                                                          borderRadius: BorderRadius.circular(
                                                                            12,
                                                                          ),
                                                                        ),
                                                                        child: DataTable(
                                                                          showCheckboxColumn:
                                                                              false,
                                                                          sortColumnIndex:
                                                                              sortIndex,
                                                                          sortAscending:
                                                                              ascending,
                                                                          headingRowColor: WidgetStateProperty.all(
                                                                            scheme.surfaceContainerHighest.withValues(
                                                                              alpha: 0.6,
                                                                            ),
                                                                          ),
                                                                          headingTextStyle: theme.textTheme.titleSmall?.copyWith(
                                                                            fontWeight:
                                                                                FontWeight.bold,
                                                                            color:
                                                                                scheme.onSurface,
                                                                          ),
                                                                          dataTextStyle: theme
                                                                              .textTheme
                                                                              .bodyMedium
                                                                              ?.copyWith(
                                                                                color: scheme.onSurface,
                                                                              ),
                                                                          horizontalMargin:
                                                                              16,
                                                                          columnSpacing:
                                                                              24,
                                                                          columns: activeHeaders.asMap().entries.map((
                                                                            entry,
                                                                          ) {
                                                                            final index =
                                                                                entry.key;
                                                                            final header =
                                                                                entry.value;
                                                                            final isSorted =
                                                                                sortIndex ==
                                                                                index;
                                                                            final isNumeric = _isColumnNumeric(
                                                                              index,
                                                                            );

                                                                            return DataColumn(
                                                                              numeric: isNumeric,
                                                                              tooltip:
                                                                                  context.tr(
                                                                                    shared.LocaleKeys.reportPageTableSortBy,
                                                                                    track: shared.TrackConstants.reportPageTrack,
                                                                                    params: {'header': header},
                                                                                  ) ??
                                                                                  'Sort by $header',
                                                                              label: Row(
                                                                                mainAxisSize: MainAxisSize.min,
                                                                                children: [
                                                                                  Text(header, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                                                                                  const SizedBox(width: 4),
                                                                                  if (!isSorted)
                                                                                    Icon(
                                                                                      Icons.unfold_more_rounded,
                                                                                      size: 16,
                                                                                      color: scheme.onSurface.withValues(alpha: 0.35),
                                                                                    ),
                                                                                ],
                                                                              ),
                                                                              onSort: (columnIndex, asc) {
                                                                                _sortColumnIndexNotifier.value = columnIndex;
                                                                                _sortAscendingNotifier.value = asc;
                                                                                _pageIndexNotifier.value = 0;
                                                                              },
                                                                            );
                                                                          }).toList(),
                                                                          rows: pageRows.map((
                                                                            row,
                                                                          ) {
                                                                            final originalIndex =
                                                                                _rowIndexMap[row] ??
                                                                                -1;
                                                                            final canTap =
                                                                                sectionIdx == 0 &&
                                                                                widget.onRowTap != null &&
                                                                                originalIndex >= 0;
                                                                            return DataRow(
                                                                              onSelectChanged: canTap ? (_) => widget.onRowTap!(originalIndex) : null,
                                                                              cells: row.asMap().entries.map((entry) {
                                                                                final c = entry.key;
                                                                                final cell = entry.value;
                                                                                final fmt = _formatForColumn(c);
                                                                                final isNumeric = _isColumnNumeric(c);
                                                                                final formatted = ReportExportService.formatCellValue(cell, format: fmt);
                                                                                return DataCell(
                                                                                  Text(
                                                                                    formatted,
                                                                                    style: isNumeric
                                                                                        ? theme.textTheme.bodyMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()])
                                                                                        : null,
                                                                                  ),
                                                                                );
                                                                              }).toList(),
                                                                            );
                                                                          }).toList(),
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                    ),
                                                    if (totalPages > 1)
                                                      _PaginationBar(
                                                        start: startIdx + 1,
                                                        end: endIdx,
                                                        total: processedRows
                                                            .length,
                                                        currentPage:
                                                            currentPage,
                                                        totalPages: totalPages,
                                                        bottomPadding:
                                                            bottomPad,
                                                        onPageChanged: (nextPage) {
                                                          _pageIndexNotifier
                                                                  .value =
                                                              nextPage;
                                                          if (_verticalScrollController
                                                              .hasClients) {
                                                            _verticalScrollController
                                                                .jumpTo(0);
                                                          }
                                                        },
                                                      ),
                                                  ],
                                                );
                                              },
                                            ),
                                    ),
                                  ],
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.start,
    required this.end,
    required this.total,
    required this.currentPage,
    required this.totalPages,
    required this.bottomPadding,
    required this.onPageChanged,
  });

  final int start;
  final int end;
  final int total;
  final int currentPage;
  final int totalPages;
  final double bottomPadding;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final numFmt = NumberFormat.decimalPattern();

    return Container(
      padding: EdgeInsets.fromLTRB(16, 6, 16, bottomPadding),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.4)),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              context.tr(
                    shared.LocaleKeys.reportPageTableShowingRange,
                    track: shared.TrackConstants.reportPageTrack,
                    params: {
                      'start': numFmt.format(start),
                      'end': numFmt.format(end),
                      'total': numFmt.format(total),
                    },
                  ) ??
                  'Showing ${numFmt.format(start)}-${numFmt.format(end)} of ${numFmt.format(total)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip:
                    context.tr(
                      shared.LocaleKeys.reportPageTablePrevPage,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Previous page',
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: currentPage > 0
                    ? () => onPageChanged(currentPage - 1)
                    : null,
              ),
              Text(
                '${currentPage + 1} / $totalPages',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              IconButton(
                tooltip:
                    context.tr(
                      shared.LocaleKeys.reportPageTableNextPage,
                      track: shared.TrackConstants.reportPageTrack,
                    ) ??
                    'Next page',
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: currentPage < totalPages - 1
                    ? () => onPageChanged(currentPage + 1)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _SortKind { nullValue, number, date, text }

class _SortKey implements Comparable<_SortKey> {
  const _SortKey.nullValue()
    : kind = _SortKind.nullValue,
      numVal = 0.0,
      dateMs = 0,
      textVal = '';

  const _SortKey.number(this.numVal)
    : kind = _SortKind.number,
      dateMs = 0,
      textVal = '';

  const _SortKey.date(this.dateMs, this.textVal)
    : kind = _SortKind.date,
      numVal = 0.0;

  const _SortKey.text(this.textVal)
    : kind = _SortKind.text,
      numVal = 0.0,
      dateMs = 0;

  final _SortKind kind;
  final double numVal;
  final int dateMs;
  final String textVal;

  @override
  int compareTo(_SortKey other) {
    if (kind == _SortKind.nullValue && other.kind == _SortKind.nullValue) {
      return 0;
    }
    if (kind == _SortKind.nullValue) return -1;
    if (other.kind == _SortKind.nullValue) return 1;
    if (kind == _SortKind.number && other.kind == _SortKind.number) {
      return numVal.compareTo(other.numVal);
    }
    if (kind == _SortKind.date && other.kind == _SortKind.date) {
      final cmp = dateMs.compareTo(other.dateMs);
      return cmp != 0 ? cmp : textVal.compareTo(other.textVal);
    }
    return textVal.compareTo(other.textVal);
  }
}
