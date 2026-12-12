import 'dart:ui';

// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/still_motion.dart';
import 'lab_controls.dart';

/// Compact spotlight lab — keep the demos that earn their place.
class OvermarkLab extends StatefulWidget {
  const OvermarkLab({
    required this.lastOutcome,
    required this.onReplay,
    required this.onAction,
    required this.onNoLeader,
    required this.onLockBack,
    required this.onMarkComplete,
    required this.onMarkAction,
    required this.onCustom,
    required this.onWhisper,
    required this.onEvents,
    required this.onLabels,
    required this.onAnchors,
    required this.onQueue,
    required this.onInput,
    required this.onSkipIfUsed,
    required this.onNextPage,
    required this.onTapHint,
    required this.onWhatsNew,
    super.key,
  });

  final String lastOutcome;
  final VoidCallback onReplay;
  final VoidCallback onAction;
  final VoidCallback onNoLeader;
  final VoidCallback onLockBack;
  final VoidCallback onMarkComplete;
  final VoidCallback onMarkAction;
  final VoidCallback onCustom;
  final VoidCallback onWhisper;
  final VoidCallback onEvents;
  final VoidCallback onLabels;
  final VoidCallback onAnchors;
  final VoidCallback onQueue;
  final VoidCallback onInput;
  final VoidCallback onSkipIfUsed;
  final VoidCallback onNextPage;
  final VoidCallback onTapHint;
  final VoidCallback onWhatsNew;

  @override
  State<OvermarkLab> createState() => _OvermarkLabState();
}

class _OvermarkLabState extends State<OvermarkLab> {
  bool _moreOpen = false;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool dark = Theme.of(context).brightness == Brightness.dark;
    final bool reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color:
                dark ? Colors.white.withAlpha(10) : Colors.white.withAlpha(140),
            border: Border.all(
              color: colors.onSurface.withAlpha(dark ? 32 : 14),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Try Overmark',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.1,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Full tour, whisper tips, and teach-by-doing.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                            color: colors.onSurface.withAlpha(150),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutcomeBadge(
                    outcome: widget.lastOutcome,
                    reduceMotion: reduceMotion,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LabSection(
                label: 'Primary',
                children: <Widget>[
                  LabTile(
                    label: 'Full tour',
                    hint: 'Multi-step',
                    emphasized: true,
                    onTap: widget.onReplay,
                  ),
                  LabTile(
                    label: 'Whisper',
                    hint: 'Soft tip',
                    emphasized: true,
                    onTap: widget.onWhisper,
                  ),
                  LabTile(
                    label: 'Action',
                    hint: 'Tap to go',
                    emphasized: true,
                    onTap: widget.onAction,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _MoreToggle(
                open: _moreOpen,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _moreOpen = !_moreOpen);
                },
              ),
              AnimatedSize(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                curve: easeOut,
                alignment: Alignment.topCenter,
                child: _moreOpen
                    ? Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            LabSection(
                              label: 'Options',
                              children: <Widget>[
                                LabTile(
                                  label: 'Custom',
                                  hint: 'Dark card',
                                  onTap: widget.onCustom,
                                ),
                                LabTile(
                                  label: 'No leader',
                                  hint: 'Hide arrow',
                                  onTap: widget.onNoLeader,
                                ),
                                LabTile(
                                  label: 'Lock back',
                                  hint: 'Gesture blocked',
                                  onTap: widget.onLockBack,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            LabSection(
                              label: 'New in 0.6',
                              children: <Widget>[
                                LabTile(
                                  label: 'Type to go',
                                  hint: 'Input step',
                                  onTap: widget.onInput,
                                ),
                                LabTile(
                                  label: 'Skip if used',
                                  hint: 'Knows you',
                                  onTap: widget.onSkipIfUsed,
                                ),
                                LabTile(
                                  label: 'Next page',
                                  hint: 'Tour follows',
                                  onTap: widget.onNextPage,
                                ),
                                LabTile(
                                  label: 'Tap hint',
                                  hint: 'Hand on Start',
                                  onTap: widget.onTapHint,
                                ),
                                LabTile(
                                  label: "What's new",
                                  hint: '1.2 → 1.4',
                                  onTap: widget.onWhatsNew,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            LabSection(
                              label: 'New in 0.4',
                              children: <Widget>[
                                LabTile(
                                  label: 'Anchor ids',
                                  hint: 'Tap finishes',
                                  onTap: widget.onAnchors,
                                ),
                                LabTile(
                                  label: 'Queue',
                                  hint: 'Priority order',
                                  onTap: widget.onQueue,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            LabSection(
                              label: 'New in 0.3',
                              children: <Widget>[
                                LabTile(
                                  label: 'Events',
                                  hint: 'onEvent log',
                                  onTap: widget.onEvents,
                                ),
                                LabTile(
                                  label: 'Labels',
                                  hint: 'Bahasa + a11y',
                                  onTap: widget.onLabels,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            LabSection(
                              label: 'Once-only',
                              children: <Widget>[
                                LabTile(
                                  label: 'onComplete',
                                  hint: 'Mark if done',
                                  onTap: widget.onMarkComplete,
                                ),
                                LabTile(
                                  label: 'onAction',
                                  hint: 'Mark on gate',
                                  onTap: widget.onMarkAction,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Reset once-only flags from You → Data.',
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                fontWeight: FontWeight.w500,
                                color: colors.onSurface.withAlpha(120),
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreToggle extends StatelessWidget {
  const _MoreToggle({required this.open, required this.onTap});

  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Text(
              open ? 'Hide demos' : 'More demos',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
                color: colors.primary,
              ),
            ),
            const SizedBox(width: 4),
            AnimatedRotation(
              turns: open ? 0.5 : 0,
              duration: const Duration(milliseconds: 180),
              curve: easeOut,
              child: Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: colors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
