// Until Overmark 1.0 adopts material_ui (lib/src/flutter_material.dart).
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:overmark/overmark.dart';

/// Lists the [OvermarkEvent]s a tour reported, the way an analytics
/// dashboard would receive them.
class EventLogSheet extends StatelessWidget {
  const EventLogSheet({required this.events, super.key});

  final List<OvermarkEvent> events;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextStyle detail = TextStyle(
      fontSize: 12.5,
      height: 1.35,
      color: colors.onSurface.withAlpha(150),
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                'onEvent log (${events.length})',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: colors.onSurface,
                ),
              ),
            ),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                itemCount: events.length,
                itemBuilder: (BuildContext context, int index) {
                  final OvermarkEvent event = events[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          event.type.name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(describeEvent(event), style: detail),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One line of detail for [event]: step, outcome and timing when present.
String describeEvent(OvermarkEvent event) {
  final List<String> parts = <String>[
    if (event.stepIndex != null)
      'step ${event.stepIndex! + 1}/${event.stepCount}'
          '${event.stepId == null ? '' : ' (${event.stepId})'}',
    if (event.outcome != null) 'outcome: ${event.outcome!.name}',
    if (event.elapsed != null)
      '${(event.elapsed!.inMilliseconds / 1000).toStringAsFixed(1)} s',
  ];
  return parts.join(' · ');
}
