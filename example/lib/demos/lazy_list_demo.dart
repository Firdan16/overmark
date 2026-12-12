// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:overmark/overmark.dart';

import '../shell/glass_nav_bar.dart';
import '../theme/still_motion.dart';

/// Sessions tab — a real-looking list that demos lazy readiness, scroll-follow,
/// and teach-by-doing without lab chrome competing with the tour.
class LazyListDemoPage extends StatefulWidget {
  const LazyListDemoPage({super.key, this.embedded = false});

  /// Hosted inside the home bottom-nav (second tab) instead of a pushed route.
  final bool embedded;

  @override
  State<LazyListDemoPage> createState() => _LazyListDemoPageState();
}

class _LazyListDemoPageState extends State<LazyListDemoPage> {
  static const int _focusIndex = 28;
  static const int _laterIndex = 39;
  static const int _itemCount = 42;

  static const List<String> _sessionTitles = <String>[
    'Morning writing',
    'Design critique',
    'Inbox zero',
    'Spec polish',
    'Research skim',
    'Walk & think',
    'API draft',
    'Quiet reading',
  ];

  final OvermarkController _controller = OvermarkController();
  final ScrollController _scroll = ScrollController();
  final GlobalKey _focusKey = GlobalKey();
  final GlobalKey _laterKey = GlobalKey();
  final GlobalKey _pinKey = GlobalKey();

  bool _pinned = false;
  bool _tourRunning = false;
  String _lastOutcome = '—';

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String _titleFor(int index) {
    if (index == _focusIndex) return 'Deep focus block';
    if (index == _laterIndex) return 'Evening review';
    return _sessionTitles[index % _sessionTitles.length];
  }

  String _metaFor(int index) {
    if (index == _focusIndex) return '50 min · later today';
    if (index == _laterIndex) return '25 min · tonight';
    final int minutes = 15 + (index % 5) * 5;
    final String when = index < 6 ? 'today' : 'yesterday';
    return '$minutes min · $when';
  }

  bool _isKeyVisible(GlobalKey key) {
    final BuildContext? ctx = key.currentContext;
    if (ctx == null) return false;
    final RenderObject? box = ctx.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final Offset topLeft = box.localToGlobal(Offset.zero);
    final Size size = box.size;
    final Size screen = MediaQuery.sizeOf(context);
    final double top = topLeft.dy;
    final double bottom = top + size.height;
    return top >= 0 && bottom <= screen.height;
  }

  Future<void> _scrollToRow(int index, GlobalKey key) async {
    if (!_scroll.hasClients) return;

    // Already on screen — avoid a re-scroll that fights the spotlight.
    if (_isKeyVisible(key)) return;

    final double extent = _scroll.position.maxScrollExtent;
    final double estimate = (index / _itemCount) * extent * 0.98;

    // One continuous scroll toward the lazy index.
    await _scroll.animateTo(
      estimate.clamp(0.0, extent),
      duration: const Duration(milliseconds: 520),
      curve: easeInOut,
    );
    await WidgetsBinding.instance.endOfFrame;

    // Tiny alignment correction only — never a second animated scroll.
    final BuildContext? targetContext = key.currentContext;
    if (targetContext != null && targetContext.mounted && !_isKeyVisible(key)) {
      await Scrollable.ensureVisible(
        targetContext,
        alignment: 0.35,
        duration: Duration.zero,
      );
    }
  }

  Future<void> _runTour() async {
    if (_tourRunning) return;
    setState(() {
      _tourRunning = true;
      _pinned = false;
    });
    HapticFeedback.selectionClick();

    // Start from the top so the first scroll-follow is obvious.
    if (_scroll.hasClients && _scroll.offset > 0) {
      await _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: easeOut,
      );
    }
    if (!mounted) return;

    final OvermarkOutcome outcome = await Overmark.show(
      context,
      controller: _controller,
      theme: const OvermarkTheme(
        showLeaderLine: true,
        cardGap: 18,
        cardMotion: OvermarkCardMotion.fadeSlide,
        cardMotionOffset: Offset(0, 8),
        cardMotionScaleBegin: 0.96,
      ),
      config: const OvermarkConfig(
        // prepare() owns scrolling — avoid a second ensureVisible from the overlay.
        ensureVisible: false,
        placement: OvermarkCardPlacement.auto,
        animationDuration: Duration(milliseconds: 280),
        animationCurve: Curves.easeOutCubic,
        cardMotionDuration: Duration(milliseconds: 200),
        haptics: OvermarkHaptics.selection,
      ),
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: _focusKey,
          title: 'Deep focus block',
          message: 'This session sits further down the list. Overmark scrolls '
              'until the row is ready, then lights it up.',
          prepare: (BuildContext context) =>
              _scrollToRow(_focusIndex, _focusKey),
        ),
        OvermarkStep(
          anchorKey: _laterKey,
          title: 'Evening review',
          message:
              'Further down the list. The coach mark steps aside, the list '
              'scrolls, then the spotlight settles here.',
          prepare: (BuildContext context) =>
              _scrollToRow(_laterIndex, _laterKey),
        ),
        OvermarkStep(
          anchorKey: _pinKey,
          title: 'Pin it',
          message: 'Tap Pin — the tour waits until you use the real control.',
          gate: OvermarkStepGate.action,
          prepare: (BuildContext context) =>
              _scrollToRow(_laterIndex, _laterKey),
        ),
      ],
    );

    if (!mounted) return;
    setState(() {
      _tourRunning = false;
      _lastOutcome = outcome.name;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final double navClearance =
        widget.embedded ? GlassNavMetrics.contentBottomInset(context) : 32;

    final Widget body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: EdgeInsets.fromLTRB(widget.embedded ? 24 : 8, 8, 20, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (!widget.embedded)
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Sessions',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        height: 1.1,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Recent focus blocks — scroll to revisit any one.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface.withAlpha(140),
                      ),
                    ),
                  ],
                ),
              ),
              if (!_tourRunning && _lastOutcome != '—')
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: AnimatedSwitcher(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    switchInCurve: easeOut,
                    child: Text(
                      _lastOutcome,
                      key: ValueKey<String>(_lastOutcome),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface.withAlpha(110),
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          // 0.6: the "Next page" lab demo opens this page as its own route
          // and highlights this button there.
          child: OvermarkAnchor(
            id: widget.embedded ? 'find_deep_focus_tab' : 'find_deep_focus',
            child: _FindSessionButton(
              busy: _tourRunning,
              onPressed: _runTour,
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(16, 8, 16, navClearance),
            itemCount: _itemCount,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final bool isFocus = index == _focusIndex;
              final bool isLater = index == _laterIndex;
              final bool highlighted = isFocus || isLater;
              return _SessionRow(
                key: isFocus
                    ? _focusKey
                    : (isLater ? _laterKey : ValueKey<int>(index)),
                index: index,
                title: _titleFor(index),
                meta: _metaFor(index),
                isTarget: highlighted,
                pinned: _pinned,
                pinKey: isLater ? _pinKey : null,
                dark: dark,
                onPin: () {
                  setState(() => _pinned = !_pinned);
                  _controller.completeAction();
                  HapticFeedback.lightImpact();
                },
              );
            },
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return SafeArea(bottom: false, child: body);
    }

    return Scaffold(body: SafeArea(child: body));
  }
}

class _FindSessionButton extends StatefulWidget {
  const _FindSessionButton({
    required this.onPressed,
    this.busy = false,
  });

  final VoidCallback onPressed;
  final bool busy;

  @override
  State<_FindSessionButton> createState() => _FindSessionButtonState();
}

class _FindSessionButtonState extends State<_FindSessionButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bool busy = widget.busy;

    return GestureDetector(
      onTapDown: busy ? null : (_) => setState(() => _pressed = true),
      onTapUp: busy
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onPressed();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: reduceMotion ? Duration.zero : pressScaleDuration(_pressed),
        curve: _pressed ? Curves.easeOut : easeOut,
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
          curve: easeOut,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: busy ? colors.onSurface.withAlpha(40) : colors.primary,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.my_location_outlined,
                size: 18,
                color:
                    busy ? colors.onSurface.withAlpha(140) : colors.onPrimary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  busy ? 'Finding deep focus…' : 'Find deep focus',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: busy
                        ? colors.onSurface.withAlpha(140)
                        : colors.onPrimary,
                  ),
                ),
              ),
              if (!busy)
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: colors.onPrimary.withAlpha(200),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    super.key,
    required this.index,
    required this.title,
    required this.meta,
    required this.isTarget,
    required this.pinned,
    required this.dark,
    required this.onPin,
    this.pinKey,
  });

  final int index;
  final String title;
  final String meta;
  final bool isTarget;
  final bool pinned;
  final bool dark;
  final VoidCallback onPin;
  final GlobalKey? pinKey;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isTarget
            ? colors.primary.withAlpha(dark ? 28 : 16)
            : (dark
                ? colors.onSurface.withAlpha(14)
                : colors.onSurface.withAlpha(8)),
        border: Border.all(
          color: isTarget
              ? colors.primary.withAlpha(90)
              : colors.onSurface.withAlpha(dark ? 20 : 10),
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.onSurface.withAlpha(dark ? 22 : 12),
            ),
            child: Text(
              '${index + 1}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: colors.onSurface.withAlpha(150),
                fontFeatures: const <FontFeature>[
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  meta,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurface.withAlpha(140),
                  ),
                ),
              ],
            ),
          ),
          if (pinKey != null)
            _PinButton(
              key: pinKey,
              pinned: pinned,
              onPressed: onPin,
            ),
        ],
      ),
    );
  }
}

class _PinButton extends StatefulWidget {
  const _PinButton({
    super.key,
    required this.pinned,
    required this.onPressed,
  });

  final bool pinned;
  final VoidCallback onPressed;

  @override
  State<_PinButton> createState() => _PinButtonState();
}

class _PinButtonState extends State<_PinButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1,
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 110),
        curve: easeOut,
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
          curve: easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: widget.pinned ? colors.primary : colors.onSurface,
          ),
          child: Text(
            widget.pinned ? 'Pinned' : 'Pin',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: widget.pinned ? colors.onPrimary : colors.surface,
            ),
          ),
        ),
      ),
    );
  }
}
