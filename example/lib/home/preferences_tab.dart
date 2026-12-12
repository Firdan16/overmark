import 'dart:async';
import 'dart:ui';

// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:overmark/overmark.dart';
import 'package:overmark_prefs/overmark_prefs.dart';

import '../lab/home_tours.dart';
import '../shell/glass_nav_bar.dart';
import '../theme/still_colors.dart';
import '../theme/still_motion.dart';
import 'widgets/icon_press.dart';

/// Profile / preferences for Still — quiet settings with Overmark coaching
/// woven in where it earns its place (tips, tip style, guided tour).
class PreferencesTab extends StatefulWidget {
  const PreferencesTab({
    required this.onToggleBrightness,
    required this.storage,
    this.onResetHelp,
    super.key,
  });

  final VoidCallback onToggleBrightness;
  final PrefsOvermarkStorage storage;

  /// Also resets the onboarding checklist and beacons (0.5).
  final Future<void> Function()? onResetHelp;

  @override
  State<PreferencesTab> createState() => _PreferencesTabState();
}

class _PreferencesTabState extends State<PreferencesTab>
    with SingleTickerProviderStateMixin {
  static const String _prefsTourId = 'you_prefs_v1';
  static const String _whisperTipId = 'you_whisper_tip_v1';

  final OvermarkController _controller = OvermarkController();
  final GlobalKey _profileKey = GlobalKey();
  final GlobalKey _tipsKey = GlobalKey();
  final GlobalKey _styleKey = GlobalKey();
  final GlobalKey _tourKey = GlobalKey();

  late final AnimationController _enter;

  bool _tipsEnabled = true;
  bool _whisperTips = true;
  bool _sounds = true;
  int _sessionMinutes = 25;
  String _lastOutcome = '—';
  bool _tourRunning = false;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )..forward();
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  Animation<double> _stagger(double start, double end) {
    return CurvedAnimation(
      parent: _enter,
      curve: Interval(start, end, curve: easeOut),
    );
  }

  void _record(OvermarkOutcome outcome) {
    if (!mounted) return;
    setState(() {
      _lastOutcome = outcome.name;
      _tourRunning = false;
    });
  }

  Future<void> _runPrefsTour() async {
    if (_tourRunning) return;
    setState(() => _tourRunning = true);
    HapticFeedback.selectionClick();

    final OvermarkOutcome outcome = await Overmark.show(
      context,
      controller: _controller,
      theme: const OvermarkTheme(
        showLeaderLine: true,
        // Keep card clear of the hole on mid-screen rows.
        cardGap: 20,
      ),
      config: OvermarkConfig(
        pointerMode: _whisperTips && _tipsEnabled
            ? OvermarkPointerMode.whisper
            : OvermarkPointerMode.modal,
        advanceOnBarrierTap: !(_whisperTips && _tipsEnabled),
        placement: OvermarkCardPlacement.below,
        haptics: OvermarkHaptics.selection,
      ),
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: _profileKey,
          title: 'This is you',
          message: 'Profile, session defaults, and how Still coaches you.',
        ),
        OvermarkStep(
          anchorKey: _tipsKey,
          title: 'Coaching tips',
          message: _tipsEnabled
              ? 'Tips are on. Tap the switch to turn them off — the tour waits.'
              : 'Tips are off. Tap the switch to turn them on — the tour waits.',
          gate: OvermarkStepGate.action,
        ),
        if (_tipsEnabled)
          OvermarkStep(
            anchorKey: _styleKey,
            title: 'Whisper or Focused',
            message: _whisperTips
                ? 'Whisper keeps the rest of the UI tappable.'
                : 'Focused dims everything until you continue.',
          ),
        OvermarkStep(
          anchorKey: _tourKey,
          title: 'Replay anytime',
          message: 'Run this tour again when you want a refresher.',
        ),
      ],
    );
    _record(outcome);
  }

  Future<void> _maybeWhisperAfterEnable() async {
    if (!_tipsEnabled || !_whisperTips) return;
    final bool seen = await widget.storage.hasShown(_whisperTipId);
    if (seen || !mounted) return;

    await Overmark.showOnce(
      context,
      tourId: _whisperTipId,
      storage: widget.storage,
      theme: OvermarkTheme(
        scrimColor: Colors.black.withAlpha(48),
        showLeaderLine: false,
        cardGap: 20,
      ),
      config: const OvermarkConfig(
        pointerMode: OvermarkPointerMode.whisper,
        advanceOnBarrierTap: false,
        showPrevious: false,
        placement: OvermarkCardPlacement.below,
      ),
      steps: <OvermarkStep>[
        OvermarkStep(
          anchorKey: _styleKey,
          title: 'Whisper by default',
          message: 'Soft tips won’t freeze the screen. Switch to Focused for a '
              'fuller spotlight.',
        ),
      ],
    );
  }

  Future<void> _clearCoachingFlags() async {
    HapticFeedback.lightImpact();
    await widget.storage.reset(_prefsTourId);
    await widget.storage.reset(_whisperTipId);
    await widget.storage.reset(HomeTourDemos.tourId);
    await widget.storage.reset(HomeTourDemos.markCompleteId);
    await widget.storage.reset(HomeTourDemos.markActionId);
    await widget.onResetHelp?.call();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Coaching cleared. Tours, the checklist, and tips are back.',
        ),
        margin: GlassNavMetrics.snackBarMargin(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme text = Theme.of(context).textTheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);
    final double bottom = GlassNavMetrics.contentBottomInset(context);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(24, 8, 24, bottom),
        children: <Widget>[
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.0, 0.4),
            child: Row(
              children: <Widget>[
                Text('You', style: text.titleLarge),
                const Spacer(),
                IconPress(
                  onPressed: widget.onToggleBrightness,
                  tooltip: 'Toggle brightness',
                  child: Icon(
                    dark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                    size: 20,
                    color: colors.onSurface.withAlpha(180),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.08, 0.48),
            child: _ProfileHeader(
              key: _profileKey,
              dark: dark,
              outcome: _lastOutcome,
              reduceMotion: reduceMotion,
            ),
          ),
          const SizedBox(height: 28),
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.16, 0.55),
            child: const _SectionLabel('Coaching'),
          ),
          const SizedBox(height: 10),
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.2, 0.6),
            child: _SettingsCard(
              dark: dark,
              children: <Widget>[
                _ToggleRow(
                  key: _tipsKey,
                  title: 'Coaching tips',
                  subtitle: 'Short Overmark guides on key controls',
                  value: _tipsEnabled,
                  onChanged: (bool value) {
                    setState(() => _tipsEnabled = value);
                    _controller.completeAction();
                    HapticFeedback.selectionClick();
                    if (value) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        unawaited(_maybeWhisperAfterEnable());
                      });
                    }
                  },
                ),
                _Divider(dark: dark),
                _TipStyleRow(
                  key: _styleKey,
                  enabled: _tipsEnabled,
                  whisper: _whisperTips,
                  onChanged: (bool whisper) {
                    if (!_tipsEnabled) return;
                    setState(() => _whisperTips = whisper);
                    HapticFeedback.selectionClick();
                  },
                ),
                _Divider(dark: dark),
                _ActionRow(
                  key: _tourKey,
                  title: _tourRunning ? 'Tour running…' : 'Tour this screen',
                  subtitle: 'Profile, tips, and tip presence',
                  emphasized: true,
                  enabled: !_tourRunning,
                  onTap: _runPrefsTour,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.28, 0.68),
            child: const _SectionLabel('Session'),
          ),
          const SizedBox(height: 10),
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.32, 0.72),
            child: _SettingsCard(
              dark: dark,
              children: <Widget>[
                _StepperRow(
                  title: 'Focus length',
                  subtitle: 'Minutes per deep block',
                  valueLabel: '$_sessionMinutes min',
                  onMinus: () {
                    if (_sessionMinutes <= 15) return;
                    setState(() => _sessionMinutes -= 5);
                    HapticFeedback.selectionClick();
                  },
                  onPlus: () {
                    if (_sessionMinutes >= 50) return;
                    setState(() => _sessionMinutes += 5);
                    HapticFeedback.selectionClick();
                  },
                ),
                _Divider(dark: dark),
                _ToggleRow(
                  title: 'Session sounds',
                  subtitle: 'Soft chime when a block ends',
                  value: _sounds,
                  onChanged: (bool value) {
                    setState(() => _sounds = value);
                    HapticFeedback.selectionClick();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.4, 0.8),
            child: const _SectionLabel('Data'),
          ),
          const SizedBox(height: 10),
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.44, 0.85),
            child: _SettingsCard(
              dark: dark,
              children: <Widget>[
                _ActionRow(
                  title: 'Reset coaching history',
                  subtitle: 'Replay tours, the checklist, and tips',
                  onTap: _clearCoachingFlags,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FadeSlide(
            animation: reduceMotion
                ? const AlwaysStoppedAnimation<double>(1)
                : _stagger(0.5, 0.9),
            child: Text(
              'Still stays quiet. Overmark only speaks when it helps.',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(
                fontSize: 13,
                color: colors.onSurface.withAlpha(120),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.dark,
    required this.outcome,
    required this.reduceMotion,
    super.key,
  });

  final bool dark;
  final String outcome;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color:
                dark ? Colors.white.withAlpha(10) : Colors.white.withAlpha(150),
            border: Border.all(
              color: colors.onSurface.withAlpha(dark ? 32 : 14),
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: StillColors.accent.withAlpha(dark ? 50 : 28),
                  border: Border.all(
                    color: StillColors.accent.withAlpha(120),
                  ),
                ),
                child: const Text(
                  'AR',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: StillColors.accent,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Alex Rivera',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        height: 1.15,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Deep work · product',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface.withAlpha(140),
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                switchInCurve: easeOut,
                child: Text(
                  outcome,
                  key: ValueKey<String>(outcome),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface.withAlpha(120),
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Text(
      label.toUpperCase(),
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.85,
        color: colors.onSurface.withAlpha(120),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.dark,
    required this.children,
  });

  final bool dark;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color:
                dark ? Colors.white.withAlpha(8) : Colors.white.withAlpha(130),
            border: Border.all(
              color: colors.onSurface.withAlpha(dark ? 28 : 12),
            ),
          ),
          child: Column(
            children: children,
          ),
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider({required this.dark});

  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Divider(
      height: 1,
      thickness: 1,
      indent: 16,
      endIndent: 16,
      color: colors.onSurface.withAlpha(dark ? 22 : 10),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface.withAlpha(130),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeTrackColor: colors.primary.withAlpha(160),
            // thumbColor rather than activeThumbColor, which needs a newer
            // Flutter than the 3.27 this example supports.
            thumbColor: WidgetStateProperty.resolveWith(
              (Set<WidgetState> states) =>
                  states.contains(WidgetState.selected) ? colors.primary : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _TipStyleRow extends StatelessWidget {
  const _TipStyleRow({
    required this.enabled,
    required this.whisper,
    required this.onChanged,
    super.key,
  });

  final bool enabled;
  final bool whisper;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Tip presence',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              color: colors.onSurface.withAlpha(enabled ? 255 : 140),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            enabled
                ? 'Whisper: soft tip, UI stays usable. Focused: dim the rest until you continue.'
                : 'Turn coaching tips on to choose Whisper or Focused.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              fontWeight: FontWeight.w500,
              color: colors.onSurface.withAlpha(130),
            ),
          ),
          if (enabled) ...<Widget>[
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _SegmentChip(
                    label: 'Whisper',
                    selected: whisper,
                    onTap: () => onChanged(true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SegmentChip(
                    label: 'Focused',
                    selected: !whisper,
                    onTap: () => onChanged(false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentChip extends StatefulWidget {
  const _SegmentChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  State<_SegmentChip> createState() => _SegmentChipState();
}

class _SegmentChipState extends State<_SegmentChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      onTapDown:
          widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap!();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: reduceMotion ? Duration.zero : pressScaleDuration(_pressed),
        curve: easeOut,
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
          curve: easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: widget.selected
                ? colors.primary.withAlpha(dark ? 48 : 28)
                : colors.onSurface.withAlpha(dark ? 16 : 8),
            border: Border.all(
              color: widget.selected
                  ? colors.primary.withAlpha(120)
                  : colors.onSurface.withAlpha(dark ? 28 : 12),
            ),
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.15,
              color: widget.selected
                  ? colors.primary
                  : colors.onSurface.withAlpha(170),
            ),
          ),
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.title,
    required this.subtitle,
    required this.valueLabel,
    required this.onMinus,
    required this.onPlus,
  });

  final String title;
  final String subtitle;
  final String valueLabel;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: colors.onSurface.withAlpha(130),
                  ),
                ),
              ],
            ),
          ),
          _RoundIconButton(
            icon: Icons.remove_rounded,
            onTap: onMinus,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              valueLabel,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: colors.onSurface,
                fontFeatures: const <FontFeature>[
                  FontFeature.tabularFigures(),
                ],
              ),
            ),
          ),
          _RoundIconButton(
            icon: Icons.add_rounded,
            onTap: onPlus,
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatefulWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_RoundIconButton> createState() => _RoundIconButtonState();
}

class _RoundIconButtonState extends State<_RoundIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1,
        duration: reduceMotion ? Duration.zero : pressScaleDuration(_pressed),
        curve: easeOut,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.onSurface.withAlpha(dark ? 20 : 10),
              ),
              child: Icon(
                widget.icon,
                size: 18,
                color: colors.onSurface.withAlpha(180),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatefulWidget {
  const _ActionRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.emphasized = false,
    this.enabled = true,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool emphasized;
  final bool enabled;

  @override
  State<_ActionRow> createState() => _ActionRowState();
}

class _ActionRowState extends State<_ActionRow> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      onTapDown:
          !widget.enabled ? null : (_) => setState(() => _pressed = true),
      onTapUp: !widget.enabled
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap();
            },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: reduceMotion ? Duration.zero : pressScaleDuration(_pressed),
        curve: easeOut,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                        color: widget.emphasized
                            ? colors.primary
                            : colors.onSurface.withAlpha(
                                widget.enabled ? 255 : 120,
                              ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface.withAlpha(130),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.onSurface.withAlpha(90),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
