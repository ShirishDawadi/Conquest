import 'package:conquest/core/theme/app_colors.dart';
import 'package:conquest/core/utils/tracking_utils.dart';
import 'package:conquest/data/models/gps_model.dart';
import 'package:conquest/presentation/views/shared_widgets/error_state_view.dart';
import 'package:conquest/presentation/views/shared_widgets/route_preview.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class SessionsExpanded extends StatelessWidget {
  final Color mutedColor;
  final List<GpsSession> sessions;
  final ValueChanged<GpsSession>? onSessionTap;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;

  const SessionsExpanded({
    super.key,
    required this.mutedColor,
    required this.sessions,
    this.onSessionTap,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
  });

  String _formatDuration(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final hours = two(d.inHours);
    final minutes = two(d.inMinutes.remainder(60));
    final seconds = two(d.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CupertinoActivityIndicator(radius: 10)),
      );
    }

    if (errorMessage == 'No internet connection' && onRetry != null) {
      return NoInternetStateView(onRetry: onRetry!);
    }
    if (errorMessage != null && onRetry != null) {
      return ErrorStateView(onRetry: onRetry!);
    }

    if (sessions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'No sessions on this day',
            style: TextStyle(fontSize: 12, color: mutedColor),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Row(
          children: [
            SizedBox(
              width: 24,
              child: Text(
                'No.',
                style: TextStyle(fontSize: 10, color: mutedColor),
              ),
            ),
            Expanded(
              child: Text(
                'Route',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: mutedColor),
              ),
            ),
            Expanded(
              child: Text(
                'Pace',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: mutedColor),
              ),
            ),
            Expanded(
              child: Text(
                'Distance',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: mutedColor),
              ),
            ),
            Expanded(
              child: Text(
                'Time',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10, color: mutedColor),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...List.generate(sessions.length, (i) {
          final s = sessions[i];
          final isLast = i == sessions.length - 1;

          final row = Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text('${i + 1}', style: const TextStyle(fontSize: 12)),
                ),
                Expanded(
                  child: Center(
                    child: RoutePreview(
                      session: s,
                      size: 40,
                      strokeWidth: 2.5,
                      color: AppColors.greenish_3,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${s.paceString}/km',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                Expanded(
                  child: Text(
                    TrackingUtils.formatDistance(s.distanceKm),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                Expanded(
                  child: Text(
                    _formatDuration(s.duration),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          );

          final tappableRow = onSessionTap != null
              ? GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSessionTap!(s),
                  child: row,
                )
              : row;

          return Column(
            children: [
              tappableRow,
              if (!isLast)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.10),
                  indent: 10,
                  endIndent: 10,
                ),
            ],
          );
        }),
      ],
    );
  }
}
