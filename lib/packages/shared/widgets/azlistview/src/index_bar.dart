import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// IndexHintBuilder.
typedef IndexHintBuilder = Widget Function(BuildContext context, String tag);

/// IndexBarDragListener.
abstract class IndexBarDragListener {
  /// Creates an [IndexBarDragListener] that can be used by a
  /// [IndexBar] to return the drag listener.
  factory IndexBarDragListener.create() => IndexBarDragNotifier();

  /// drag details.
  ValueListenable<IndexBarDragDetails> get dragDetails;
}

/// Internal implementation of [ItemPositionsListener].
class IndexBarDragNotifier implements IndexBarDragListener {
  @override
  final ValueNotifier<IndexBarDragDetails> dragDetails = ValueNotifier(
    IndexBarDragDetails(),
  );
}

/// IndexModel.
class IndexBarDragDetails {
  IndexBarDragDetails({
    this.action,
    this.index,
    this.tag,
    this.localPositionY,
    this.globalPositionY,
  });
  static const int actionDown = 0;
  static const int actionUp = 1;
  static const int actionUpdate = 2;
  static const int actionEnd = 3;
  static const int actionCancel = 4;

  int? action;
  int? index; //current touch index.
  String? tag; //current touch tag.

  double? localPositionY;
  double? globalPositionY;
}

///Default Index data.
const List<String> kIndexBarData = <String>[
  'A',
  'B',
  'C',
  'D',
  'E',
  'F',
  'G',
  'H',
  'I',
  'J',
  'K',
  'L',
  'M',
  'N',
  'O',
  'P',
  'Q',
  'R',
  'S',
  'T',
  'U',
  'V',
  'W',
  'X',
  'Y',
  'Z',
  '#',
];

const double kIndexBarWidth = 30;

const double kIndexBarItemHeight = 16;

/// IndexBar options.
class IndexBarOptions {
  /// Creates IndexBar options.
  /// Examples.
  /// needReBuild = true
  /// ignoreDragCancel = true
  /// color = Colors.transparent
  /// downColor = Color(0xFFEEEEEE)
  /// decoration
  /// downDecoration
  /// textStyle = TextStyle(fontSize: 12, color: Color(0xFF666666))
  /// downTextStyle = TextStyle(fontSize: 12, color: Colors.white)
  /// selectTextStyle = TextStyle(fontSize: 12, color: Colors.white)
  /// downItemDecoration = BoxDecoration(shape: BoxShape.circle, color: Colors.blueAccent)
  /// selectItemDecoration = BoxDecoration(shape: BoxShape.circle, color: Colors.blueAccent)
  /// indexHintWidth = 72
  /// indexHintHeight = 72
  /// indexHintDecoration = BoxDecoration(color: Colors.black87, shape: BoxShape.rectangle, borderRadius: BorderRadius.all(Radius.circular(6)),)
  /// indexHintTextStyle = TextStyle(fontSize: 24.0, color: Colors.white)
  /// indexHintChildAlignment = Alignment.center
  /// indexHintAlignment = Alignment.center
  /// indexHintPosition
  /// indexHintOffset
  /// localImages
  const IndexBarOptions({
    this.needRebuild = false,
    this.ignoreDragCancel = false,
    this.hapticFeedback = false,
    this.color,
    this.downColor,
    this.decoration,
    this.downDecoration,
    this.textStyle = const TextStyle(fontSize: 12, color: Color(0xFF666666)),
    this.downTextStyle,
    this.selectTextStyle,
    this.downItemDecoration,
    this.selectItemDecoration,
    this.indexHintWidth = 72,
    this.indexHintHeight = 72,
    this.indexHintDecoration = const BoxDecoration(
      color: Colors.black87,
      shape: BoxShape.rectangle,
      borderRadius: BorderRadius.all(Radius.circular(6)),
    ),
    this.indexHintTextStyle = const TextStyle(
      fontSize: 24.0,
      color: Colors.white,
    ),
    this.indexHintChildAlignment = Alignment.center,
    this.indexHintAlignment = Alignment.center,
    this.indexHintPosition,
    this.indexHintOffset = Offset.zero,
    this.localImages = const <String>[],
  });

  /// need to rebuild.
  final bool needRebuild;

  /// Ignore DragCancel.
  final bool ignoreDragCancel;

  /// Haptic feedback.
  final bool hapticFeedback;

  /// IndexBar background color.
  final Color? color;

  /// IndexBar down background color.
  final Color? downColor;

  /// IndexBar decoration.
  final Decoration? decoration;

  /// IndexBar down decoration.
  final Decoration? downDecoration;

  /// IndexBar textStyle.
  final TextStyle textStyle;

  /// IndexBar down textStyle.
  final TextStyle? downTextStyle;

  /// IndexBar select textStyle.
  final TextStyle? selectTextStyle;

  /// IndexBar down item decoration.
  final Decoration? downItemDecoration;

  /// IndexBar select item decoration.
  final Decoration? selectItemDecoration;

  /// Index hint width.
  final double indexHintWidth;

  /// Index hint height.
  final double indexHintHeight;

  /// Index hint decoration.
  final Decoration indexHintDecoration;

  /// Index hint alignment.
  final Alignment indexHintAlignment;

  /// Index hint child alignment.
  final Alignment indexHintChildAlignment;

  /// Index hint textStyle.
  final TextStyle indexHintTextStyle;

  /// Index hint position.
  final Offset? indexHintPosition;

  /// Index hint offset.
  final Offset indexHintOffset;

  /// local images.
  final List<String> localImages;
}

/// IndexBarController.
class IndexBarController {
  _IndexBarState? _indexBarState;

  bool get isAttached => _indexBarState != null;

  void updateTagIndex(String tag) {
    _indexBarState?._updateTagIndex(tag);
  }

  void _attach(_IndexBarState state) {
    _indexBarState = state;
  }

  void _detach() {
    _indexBarState = null;
  }
}

/// IndexBar.
class IndexBar extends StatefulWidget {
  const IndexBar({
    super.key,
    this.data = kIndexBarData,
    this.width = kIndexBarWidth,
    this.height,
    this.itemHeight = kIndexBarItemHeight,
    this.margin,
    this.indexHintBuilder,
    IndexBarDragListener? indexBarDragListener,
    this.options = const IndexBarOptions(),
    this.controller,
  }) : indexBarDragNotifier = indexBarDragListener as IndexBarDragNotifier?;

  /// Index data.
  final List<String> data;

  /// IndexBar width(def:30).
  final double width;

  /// IndexBar height.
  final double? height;

  /// IndexBar item height(def:16).
  final double itemHeight;

  /// Empty space to surround the [decoration] and [child].
  final EdgeInsetsGeometry? margin;

  /// IndexHint Builder
  final IndexHintBuilder? indexHintBuilder;

  /// IndexBar drag listener.
  final IndexBarDragNotifier? indexBarDragNotifier;

  /// IndexBar options.
  final IndexBarOptions options;

  /// IndexBarController. If non-null, this can be used to control the state of the IndexBar.
  final IndexBarController? controller;

  @override
  State<IndexBar> createState() => _IndexBarState();
}

class _IndexBarState extends State<IndexBar> {
  /// overlay entry.
  static OverlayEntry? overlayEntry;

  double floatTop = 0;
  String indexTag = '';
  int selectIndex = 0;
  int action = IndexBarDragDetails.actionEnd;

  @override
  void initState() {
    super.initState();
    widget.indexBarDragNotifier?.dragDetails.addListener(_valueChanged);
    widget.controller?._attach(this);
  }

  void _valueChanged() {
    if (widget.indexBarDragNotifier == null) return;
    final IndexBarDragDetails details =
        widget.indexBarDragNotifier!.dragDetails.value;
    selectIndex = details.index!;
    indexTag = details.tag!;
    action = details.action!;
    floatTop =
        details.globalPositionY! +
        widget.itemHeight / 2 -
        widget.options.indexHintHeight / 2;

    if (_isActionDown()) {
      _addOverlay(context);
    } else {
      _removeOverlay();
    }

    if (widget.options.needRebuild) {
      if (widget.options.ignoreDragCancel &&
          action == IndexBarDragDetails.actionCancel) {
      } else {
        setState(() {});
      }
    }
  }

  bool _isActionDown() {
    return action == IndexBarDragDetails.actionDown ||
        action == IndexBarDragDetails.actionUpdate;
  }

  @override
  void dispose() {
    widget.controller?._detach();
    _removeOverlay();
    widget.indexBarDragNotifier?.dragDetails.removeListener(_valueChanged);
    super.dispose();
  }

  Widget _buildIndexHint(BuildContext context, String tag) {
    if (widget.indexHintBuilder != null) {
      return widget.indexHintBuilder!(context, tag);
    }
    Widget child;
    final TextStyle textStyle = widget.options.indexHintTextStyle;
    final List<String> localImages = widget.options.localImages;
    if (localImages.contains(tag)) {
      child = Image.asset(
        tag,
        width: textStyle.fontSize,
        height: textStyle.fontSize,
        color: textStyle.color,
      );
    } else {
      child = Text(tag, style: textStyle);
    }
    return Container(
      width: widget.options.indexHintWidth,
      height: widget.options.indexHintHeight,
      alignment: widget.options.indexHintChildAlignment,
      decoration: widget.options.indexHintDecoration,
      child: child,
    );
  }

  /// add overlay.
  void _addOverlay(BuildContext context) {
    final OverlayState overlayState = Overlay.of(context);
    if (overlayEntry == null) {
      overlayEntry = OverlayEntry(
        builder: (BuildContext ctx) {
          double left;
          double top;
          if (widget.options.indexHintPosition != null) {
            left = widget.options.indexHintPosition!.dx;
            top = widget.options.indexHintPosition!.dy;
          } else {
            if (widget.options.indexHintAlignment == Alignment.centerRight) {
              left =
                  MediaQuery.of(context).size.width -
                  kIndexBarWidth -
                  widget.options.indexHintWidth +
                  widget.options.indexHintOffset.dx;
              top = floatTop + widget.options.indexHintOffset.dy;
            } else if (widget.options.indexHintAlignment ==
                Alignment.centerLeft) {
              left = kIndexBarWidth + widget.options.indexHintOffset.dx;
              top = floatTop + widget.options.indexHintOffset.dy;
            } else {
              left =
                  MediaQuery.of(context).size.width / 2 -
                  widget.options.indexHintWidth / 2 +
                  widget.options.indexHintOffset.dx;
              top =
                  MediaQuery.of(context).size.height / 2 -
                  widget.options.indexHintHeight / 2 +
                  widget.options.indexHintOffset.dy;
            }
          }
          return PositionedDirectional(
            start: left,
            top: top,
            child: Material(
              color: Colors.transparent,
              child: _buildIndexHint(ctx, indexTag),
            ),
          );
        },
      );
      overlayState.insert(overlayEntry!);
    } else {
      //重新绘制UI，类似setState
      overlayEntry?.markNeedsBuild();
    }
  }

  /// remove overlay.
  void _removeOverlay() {
    overlayEntry?.remove();
    overlayEntry = null;
  }

  Widget _buildItem(BuildContext context, int index) {
    final String tag = widget.data[index];
    Decoration? decoration;
    TextStyle? textStyle;
    if (widget.options.downItemDecoration != null) {
      decoration = (_isActionDown() && selectIndex == index)
          ? widget.options.downItemDecoration
          : null;
      textStyle = (_isActionDown() && selectIndex == index)
          ? widget.options.downTextStyle
          : widget.options.textStyle;
    } else if (widget.options.selectItemDecoration != null) {
      decoration = (selectIndex == index)
          ? widget.options.selectItemDecoration
          : null;
      textStyle = (selectIndex == index)
          ? widget.options.selectTextStyle
          : widget.options.textStyle;
    } else {
      textStyle = _isActionDown()
          ? (widget.options.downTextStyle ?? widget.options.textStyle)
          : widget.options.textStyle;
    }

    Widget child;
    final List<String> localImages = widget.options.localImages;
    if (localImages.contains(tag)) {
      child = Image.asset(
        tag,
        width: textStyle?.fontSize,
        height: textStyle?.fontSize,
        color: textStyle?.color,
      );
    } else {
      child = Text(tag, style: textStyle);
    }

    return Container(
      alignment: Alignment.center,
      decoration: decoration,
      child: child,
    );
  }

  void _updateTagIndex(String tag) {
    if (_isActionDown()) return;
    selectIndex = widget.data.indexOf(tag);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _isActionDown() ? widget.options.downColor : widget.options.color,
      decoration: _isActionDown()
          ? widget.options.downDecoration
          : widget.options.decoration,
      width: widget.width,
      height: widget.height,
      margin: widget.margin,
      alignment: Alignment.center,
      child: BaseIndexBar(
        data: widget.data,
        width: widget.width,
        itemHeight: widget.itemHeight,
        hapticFeedback: widget.options.hapticFeedback,
        itemBuilder: (BuildContext context, int index) {
          return _buildItem(context, index);
        },
        indexBarDragNotifier: widget.indexBarDragNotifier,
      ),
    );
  }
}

class BaseIndexBar extends StatefulWidget {
  const BaseIndexBar({
    super.key,
    this.data = kIndexBarData,
    this.width = kIndexBarWidth,
    this.itemHeight = kIndexBarItemHeight,
    this.hapticFeedback = false,
    this.textStyle = const TextStyle(fontSize: 12.0, color: Color(0xFF666666)),
    this.itemBuilder,
    this.indexBarDragNotifier,
  });

  /// index data.
  final List<String> data;

  /// IndexBar width(def:30).
  final double width;

  /// IndexBar item height(def:16).
  final double itemHeight;

  /// Haptic feedback.
  final bool hapticFeedback;

  /// IndexBar text style.
  final TextStyle textStyle;

  final IndexedWidgetBuilder? itemBuilder;

  final IndexBarDragNotifier? indexBarDragNotifier;

  @override
  State<BaseIndexBar> createState() => _BaseIndexBarState();
}

class _BaseIndexBarState extends State<BaseIndexBar> {
  int lastIndex = -1;
  int _widgetTop = 0;

  final ScrollController _scrollController = ScrollController();
  bool _canScrollUp = false;
  bool _canScrollDown = true;
  Timer? _scrollTimer;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScrollChanged);
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _scrollController.removeListener(_onScrollChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScrollChanged() {
    if (!_scrollController.hasClients) return;
    final canUp = _scrollController.offset > 0.5;
    final canDown =
        _scrollController.offset <
        _scrollController.position.maxScrollExtent - 0.5;
    if (canUp != _canScrollUp || canDown != _canScrollDown) {
      setState(() {
        _canScrollUp = canUp;
        _canScrollDown = canDown;
      });
    }
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final newOffset = (_scrollController.offset + delta).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      newOffset,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
    );
  }

  void _startRepeatScroll(double delta) {
    _scrollBy(delta);
    _scrollTimer?.cancel();
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 150), (_) {
      _scrollBy(delta);
    });
  }

  void _stopRepeatScroll() {
    _scrollTimer?.cancel();
    _scrollTimer = null;
  }

  int _getIndex(double localDy, bool needsScroll, double arrowHeight) {
    double adjustedDy = localDy;
    if (needsScroll) {
      adjustedDy -= arrowHeight;
    }
    if (needsScroll && _scrollController.hasClients) {
      adjustedDy += _scrollController.offset;
    }
    final int index = adjustedDy ~/ widget.itemHeight;
    return math.max(0, math.min(index, widget.data.length - 1));
  }

  bool _isInArrowZone(
    double localDy,
    double totalHeight,
    double arrowHeight,
    bool needsScroll,
  ) {
    if (!needsScroll) return false;
    return localDy < arrowHeight || localDy > (totalHeight - arrowHeight);
  }

  void _triggerDragEvent(int action, bool needsScroll, double arrowHeight) {
    if (widget.hapticFeedback &&
        (action == IndexBarDragDetails.actionDown ||
            action == IndexBarDragDetails.actionUpdate)) {
      HapticFeedback.vibrate();
    }

    double visualLocalY;
    if (needsScroll) {
      visualLocalY =
          arrowHeight +
          (lastIndex * widget.itemHeight) -
          (_scrollController.hasClients ? _scrollController.offset : 0);
    } else {
      visualLocalY = lastIndex * widget.itemHeight;
    }

    widget.indexBarDragNotifier?.dragDetails.value = IndexBarDragDetails(
      action: action,
      index: lastIndex,
      tag: widget.data[lastIndex],
      localPositionY: lastIndex * widget.itemHeight,
      globalPositionY: visualLocalY + _widgetTop,
    );
  }

  RenderBox? _getRenderBox(BuildContext context) {
    final RenderObject? renderObject = context.findRenderObject();
    RenderBox? box;
    if (renderObject != null) {
      box = renderObject as RenderBox;
    }
    return box;
  }

  Widget _buildArrow({
    required IconData icon,
    required bool enabled,
    required double delta,
  }) {
    final Color baseColor = widget.textStyle.color ?? const Color(0xFF666666);
    final Color color = enabled ? baseColor : baseColor.withValues(alpha: 0.3);
    return GestureDetector(
      onTap: enabled ? () => _scrollBy(delta) : null,
      onLongPressStart: enabled ? (_) => _startRepeatScroll(delta) : null,
      onLongPressEnd: (_) => _stopRepeatScroll(),
      onLongPressCancel: _stopRepeatScroll,
      child: SizedBox(
        width: widget.width,
        height: widget.itemHeight,
        child: Center(
          child: Icon(icon, size: widget.itemHeight, color: color),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double totalRequiredHeight =
            widget.data.length * widget.itemHeight;
        final double mediaQueryHeight = MediaQuery.of(context).size.height;
        final double availableHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : mediaQueryHeight;

        // Check if total required height is less/greater than available height
        final bool needsScroll = totalRequiredHeight > availableHeight;
        final double arrowHeight = needsScroll ? widget.itemHeight : 0;

        final double listHeight = needsScroll
            ? math.max(availableHeight - (2 * arrowHeight), widget.itemHeight)
            : totalRequiredHeight;

        if (needsScroll) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _onScrollChanged();
          });
        }

        Widget listView;
        if (needsScroll) {
          listView = SizedBox(
            height: listHeight,
            width: widget.width,
            child: ListView.builder(
              primary: false,
              controller: _scrollController,
              itemExtent: widget.itemHeight,
              itemCount: widget.data.length,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (context, index) {
                final Widget child = widget.itemBuilder == null
                    ? Center(
                        child: Text(
                          widget.data[index],
                          style: widget.textStyle,
                        ),
                      )
                    : widget.itemBuilder!(context, index);
                return SizedBox(
                  width: widget.width,
                  height: widget.itemHeight,
                  child: Center(child: child),
                );
              },
            ),
          );
        } else {
          final List<Widget> children = List.generate(widget.data.length, (
            index,
          ) {
            final Widget child = widget.itemBuilder == null
                ? Center(
                    child: Text(widget.data[index], style: widget.textStyle),
                  )
                : widget.itemBuilder!(context, index);
            return SizedBox(
              width: widget.width,
              height: widget.itemHeight,
              child: child,
            );
          });
          listView = Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: children,
          );
        }

        final Widget content = Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (needsScroll)
              _buildArrow(
                icon: Icons.keyboard_arrow_up,
                enabled: _canScrollUp,
                delta: -widget.itemHeight,
              ),
            listView,
            if (needsScroll)
              _buildArrow(
                icon: Icons.keyboard_arrow_down,
                enabled: _canScrollDown,
                delta: widget.itemHeight,
              ),
          ],
        );

        return GestureDetector(
          onVerticalDragDown: (DragDownDetails details) {
            if (_isInArrowZone(
              details.localPosition.dy,
              availableHeight,
              arrowHeight,
              needsScroll,
            )) {
              return;
            }
            final RenderBox? box = _getRenderBox(context);
            if (box == null) return;
            final Offset topLeftPosition = box.localToGlobal(Offset.zero);
            _widgetTop = topLeftPosition.dy.toInt();
            final int index = _getIndex(
              details.localPosition.dy,
              needsScroll,
              arrowHeight,
            );
            if (index >= 0) {
              lastIndex = index;
              _triggerDragEvent(
                IndexBarDragDetails.actionDown,
                needsScroll,
                arrowHeight,
              );
            }
          },
          onVerticalDragUpdate: (DragUpdateDetails details) {
            if (_isInArrowZone(
              details.localPosition.dy,
              availableHeight,
              arrowHeight,
              needsScroll,
            )) {
              return;
            }
            final int index = _getIndex(
              details.localPosition.dy,
              needsScroll,
              arrowHeight,
            );
            if (index >= 0 && lastIndex != index) {
              lastIndex = index;
              _triggerDragEvent(
                IndexBarDragDetails.actionUpdate,
                needsScroll,
                arrowHeight,
              );
            }
          },
          onVerticalDragEnd: (DragEndDetails details) {
            _triggerDragEvent(
              IndexBarDragDetails.actionEnd,
              needsScroll,
              arrowHeight,
            );
          },
          onVerticalDragCancel: () {
            _triggerDragEvent(
              IndexBarDragDetails.actionCancel,
              needsScroll,
              arrowHeight,
            );
          },
          onTapUp: (TapUpDetails details) {
            //_triggerDragEvent(IndexBarDragDetails.actionUp, needsScroll, arrowHeight);
          },
          behavior: HitTestBehavior.translucent,
          child: content,
        );
      },
    );
  }
}
