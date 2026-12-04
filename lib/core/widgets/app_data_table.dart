import 'package:flutter/material.dart';

import 'common_widgets.dart';

class AppDataTable extends StatefulWidget {
  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    required this.page,
    required this.totalPages,
    required this.totalEntries,
    this.perPage = 10,
    this.onPrevious,
    this.onNext,
    this.onPerPageChanged,
    this.paginationResetKey,
    this.emptyMessage = 'No records found.',
    this.emptyIcon = Icons.inbox_outlined,
    this.loading = false,
    this.showPerPage = true,
  });

  final List<String> columns;
  final List<List<Widget>> rows;
  final int page;
  final int totalPages;
  final int totalEntries;
  final int perPage;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final ValueChanged<int>? onPerPageChanged;
  final Object? paginationResetKey;
  final String emptyMessage;
  final IconData emptyIcon;
  final bool loading;
  final bool showPerPage;

  @override
  State<AppDataTable> createState() => _AppDataTableState();
}

class _AppDataTableState extends State<AppDataTable> {
  int _page = 1;
  int _perPage = 10;
  final ScrollController _horizontalController = ScrollController();

  bool get _externallyPaginated =>
      widget.onPrevious != null || widget.onNext != null;

  @override
  void dispose() {
    _horizontalController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AppDataTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.paginationResetKey != widget.paginationResetKey) {
      _page = 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (widget.loading) return const LoadingSkeleton();

    final entries =
        _externallyPaginated ? widget.totalEntries : widget.rows.length;
    final perPage = _externallyPaginated ? widget.perPage : _perPage;
    final totalPages = entries == 0 ? 1 : (entries + perPage - 1) ~/ perPage;
    final page = (_externallyPaginated ? widget.page : _page)
        .clamp(1, totalPages)
        .toInt();
    final visibleRows = _externallyPaginated
        ? widget.rows
        : widget.rows.skip((page - 1) * perPage).take(perPage).toList();
    final firstEntry = entries == 0 ? 0 : (page - 1) * perPage + 1;
    final lastEntry =
        entries == 0 ? 0 : (page * perPage).clamp(0, entries).toInt();

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          if (visibleRows.isEmpty)
            EmptyState(message: widget.emptyMessage, icon: widget.emptyIcon)
          else
            LayoutBuilder(
              builder: (context, constraints) {
                return Scrollbar(
                  controller: _horizontalController,
                  thumbVisibility: true,
                  notificationPredicate: (notification) =>
                      notification.metrics.axis == Axis.horizontal,
                  child: SingleChildScrollView(
                    controller: _horizontalController,
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minWidth: constraints.maxWidth),
                      child: DataTable(
                        headingRowHeight: 44,
                        dataRowMinHeight: 48,
                        dataRowMaxHeight: 64,
                        columnSpacing: 20,
                        columns: [
                          for (final c in widget.columns)
                            DataColumn(label: Text(c.toUpperCase())),
                        ],
                        rows: [
                          for (final row in visibleRows)
                            DataRow(
                              cells: [
                                for (final cell in row) DataCell(cell),
                              ],
                            ),
                          ],
                      ),
                    ),
                  ),
                );
              },
            ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Text(
                      'Showing $firstEntry-$lastEntry of $entries',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.showPerPage) ...[
                          Text('Per page',
                              style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(width: 8),
                          DropdownButton<int>(
                            value: perPage,
                            underline: const SizedBox.shrink(),
                            items: const [5, 10, 20, 50]
                                .map((n) => DropdownMenuItem(
                                      value: n,
                                      child: Text('$n'),
                                    ))
                                .toList(),
                            onChanged: _externallyPaginated &&
                                    widget.onPerPageChanged == null
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    if (!_externallyPaginated) {
                                      setState(() {
                                        _perPage = value;
                                        _page = 1;
                                      });
                                    }
                                    widget.onPerPageChanged?.call(value);
                                  },
                          ),
                          const SizedBox(width: 8),
                        ],
                        OutlinedButton(
                          onPressed: page > 1
                              ? (_externallyPaginated
                                  ? widget.onPrevious
                                  : () => setState(() => _page = page - 1))
                              : null,
                          child: const Text('Previous'),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: page < totalPages
                              ? (_externallyPaginated
                                  ? widget.onNext
                                  : () => setState(() => _page = page + 1))
                              : null,
                          child: const Text('Next'),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
          SizedBox(height: 0, child: ColoredBox(color: scheme.surface)),
        ],
      ),
    );
  }
}
