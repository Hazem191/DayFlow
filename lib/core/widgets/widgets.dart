import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'photo_image.dart';

import '../../app/theme/app_theme.dart';
import '../models/models.dart';

/// Maps a stored icon key to a Material icon.
IconData appIcon(String key) => switch (key) {
      'book' => Icons.menu_book_rounded,
      'book_open' => Icons.auto_stories_rounded,
      'quran' => Icons.mosque_rounded,
      'headphones' => Icons.headphones_rounded,
      'dumbbell' => Icons.fitness_center_rounded,
      'briefcase' => Icons.work_outline_rounded,
      'user' => Icons.person_outline_rounded,
      'moon' => Icons.bedtime_outlined,
      'coffee' => Icons.local_cafe_outlined,
      'spark' => Icons.auto_awesome_rounded,
      'sun' => Icons.wb_sunny_outlined,
      'target' => Icons.adjust_rounded,
      'chart' => Icons.insights_rounded,
      'check' => Icons.check_circle_outline_rounded,
      'timer' => Icons.timer_outlined,
      'sleep' => Icons.nightlight_round,
      'read' => Icons.local_library_outlined,
      _ => Icons.circle_outlined,
    };

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.radius = AppRadius.card,
    this.border = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    // Material (not a plain Container) so ListTiles inside cards keep their ink.
    return Material(
      color: color ?? c.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: border
            ? BorderSide(color: c.border.withValues(alpha: c.isDark ? 0.9 : 1))
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}


/// Circular avatar: the person's photo when there is one, initials otherwise.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.profile,
    this.size = 40,
    this.ring = false,
  });

  final Profile profile;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final photo = profile.photoPath;
    Widget inner;
    // Show the initials until the first frame decodes, so the avatar is never
    // an empty circle. On the web there is no stored file and this is null.
    inner = photoImage(photo, size: size, placeholder: () => _initials(c), onError: () => _initials(c)) ?? _initials(c);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: ring ? Border.all(color: c.primary.withValues(alpha: 0.55), width: 2) : null,
      ),
      child: ClipOval(child: SizedBox(width: size, height: size, child: inner)),
    );
  }

  Widget _initials(AppPalette c) => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [c.primary.withValues(alpha: 0.9), c.primary.withValues(alpha: 0.45)],
          ),
        ),
        alignment: Alignment.center,
        child: profile.hasName
            ? Text(
                profile.initials,
                style: TextStyle(
                  fontSize: size * 0.38,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1,
                ),
              )
            : Icon(Icons.person_rounded, size: size * 0.5, color: Colors.white.withValues(alpha: 0.9)),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.action, this.padding});

  final String title;
  final Widget? action;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.only(bottom: 12, top: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (action != null) action!,
        ],
      ),
    );
  }
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 116,
    this.stroke = 12,
    this.color,
    this.trackColor,
    this.child,
    this.gradient,
  });

  final double progress;
  final double size;
  final double stroke;
  final Color? color;
  final Color? trackColor;
  final Widget? child;
  final List<Color>? gradient;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress.clamp(0.0, 1.0),
          stroke: stroke,
          color: color ?? c.primary,
          track: trackColor ?? c.surfaceAlt,
          gradient: gradient,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.stroke, required this.color, required this.track, this.gradient});

  final double progress;
  final double stroke;
  final Color color;
  final Color track;
  final List<Color>? gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    if (gradient != null && gradient!.length >= 2) {
      paint.shader = SweepGradient(colors: gradient!, startAngle: -math.pi / 2, endAngle: 3 * math.pi / 2)
          .createShader(rect);
    } else {
      paint.color = color;
    }
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track || old.stroke != stroke;
}

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.icon,
    this.accent,
    this.compact = false,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
  final Color? accent;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = accent ?? c.primary;
    return SurfaceCard(
      padding: EdgeInsets.all(compact ? 14 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: compact ? 20 : 24,
                    fontWeight: FontWeight.w700,
                    color: c.textPrimary,
                    letterSpacing: -0.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (unit != null) ...[
                const SizedBox(width: 3),
                Text(unit!, style: TextStyle(fontSize: 11.5, color: c.textMuted)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 22),
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(color: c.surfaceAlt, shape: BoxShape.circle),
            child: Icon(icon, color: c.textMuted, size: 24),
          ),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(subtitle!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          ],
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

class CategoryPill extends StatelessWidget {
  const CategoryPill({super.key, required this.label, required this.color, this.icon, this.dense = false});

  final String label;
  final Color color;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 11 : 12.5, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(fontSize: dense ? 10.5 : 11.5, fontWeight: FontWeight.w600, color: color),
          ),
        ],
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.status, this.size = 9});

  final ActivityStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final color = switch (status) {
      ActivityStatus.completed => c.success,
      ActivityStatus.inProgress => c.primary,
      ActivityStatus.skipped => c.textMuted,
      ActivityStatus.rescheduled => c.warning,
      ActivityStatus.notStarted => c.border,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: status == ActivityStatus.notStarted ? Colors.transparent : color,
        border: Border.all(color: color, width: 1.6),
        shape: BoxShape.circle,
      ),
    );
  }
}

/// 7-column dot heatmap for the last [days] days.
class Heatmap extends StatelessWidget {
  const Heatmap({
    super.key,
    required this.values,
    required this.days,
    this.color,
    this.weeks = 5,
  });

  /// day -> completion ratio 0..1 (missing days render empty).
  final Map<String, double> values;
  final List<DateTime> days;
  final Color? color;
  final int weeks;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final accent = color ?? c.primary;
    final shown = days.length > weeks * 7 ? days.sublist(days.length - weeks * 7) : days;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: shown.map((d) {
            final v = values[dateKey(d)] ?? 0;
            return Tooltip(
              message: dateKey(d),
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: v <= 0 ? c.surfaceAlt : accent.withValues(alpha: 0.25 + 0.7 * v.clamp(0, 1)),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class MiniBars extends StatelessWidget {
  const MiniBars({
    super.key,
    required this.values,
    required this.labels,
    this.height = 92,
    this.color,
    this.maxValue,
  });

  final List<double> values;
  final List<String> labels;
  final double height;
  final Color? color;
  final double? maxValue;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final accent = color ?? c.primary;
    final max = maxValue ?? (values.isEmpty ? 1 : values.reduce(math.max)).clamp(1, double.infinity);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(values.length, (i) {
          final v = values[i];
          final ratio = (v / max).clamp(0.0, 1.0);
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: ratio == 0 ? 0.02 : ratio,
                        child: Container(
                          decoration: BoxDecoration(
                            color: ratio == 0 ? c.surfaceAlt : accent.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    labels.length > i ? labels[i] : '',
                    style: TextStyle(fontSize: 9.5, color: c.textMuted),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class LabeledField extends StatelessWidget {
  const LabeledField({super.key, required this.label, required this.child, this.hint});

  final String label;
  final Widget child;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: c.textMuted)),
        const SizedBox(height: 7),
        child,
        if (hint != null) ...[
          const SizedBox(height: 5),
          Text(hint!, style: TextStyle(fontSize: 11.5, color: c.textMuted.withValues(alpha: 0.8))),
        ],
        const SizedBox(height: 16),
      ],
    );
  }
}

/// A tappable row that opens a time picker and reports minutes from midnight.
class TimeField extends StatelessWidget {
  const TimeField({super.key, required this.minutes, required this.onChanged, this.arabic = false, this.label});

  final int minutes;
  final ValueChanged<int> onChanged;
  final bool arabic;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.field),
      onTap: () async {
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: (minutes % 1440) ~/ 60, minute: minutes % 60),
          builder: (ctx, child) => MediaQuery(
            data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: false),
            child: child!,
          ),
        );
        if (picked != null) onChanged(picked.hour * 60 + picked.minute);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(color: c.surfaceAlt, borderRadius: BorderRadius.circular(AppRadius.field)),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, size: 17, color: c.textMuted),
            const SizedBox(width: 10),
            Text(
              timeLabel(minutes, arabic: arabic),
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: c.textPrimary),
            ),
            const Spacer(),
            if (label != null) Text(label!, style: TextStyle(fontSize: 12, color: c.textMuted)),
          ],
        ),
      ),
    );
  }
}

class ChipSelector<T> extends StatelessWidget {
  const ChipSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.labelOf,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T)? labelOf;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((o) {
        final isSel = o == selected;
        return GestureDetector(
          onTap: () => onSelected(o),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: isSel ? c.primary : c.surfaceAlt,
              borderRadius: BorderRadius.circular(100),
              border: Border.all(color: isSel ? c.primary : Colors.transparent),
            ),
            child: Text(
              labelOf?.call(o) ?? o.toString(),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isSel ? Colors.white : c.textPrimary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

Future<T?> showAppSheet<T>(BuildContext context, Widget child, {bool scrollable = true}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.c.surface,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.92),
        child: scrollable
            ? SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                child: child,
              )
            : Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 28), child: child),
      ),
    ),
  );
}

void showSnack(BuildContext context, String message, {bool error = false}) {
  final c = context.c;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message, style: TextStyle(color: error ? Colors.white : c.textPrimary)),
      backgroundColor: error ? c.danger : c.surfaceAlt,
    ),
  );
}

Future<bool> confirmDialog(BuildContext context, {required String title, required String message, String? confirmLabel, bool destructive = true}) async {
  final c = context.c;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      content: Text(message, style: TextStyle(fontSize: 14, height: 1.4, color: c.textMuted)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel ?? 'OK', style: TextStyle(color: destructive ? c.danger : c.primary, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return result ?? false;
}

String minutesLabel(int minutes, {bool arabic = false}) {
  if (!arabic) {
    if (minutes < 60) return '$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }
  // Full Arabic words: a lone "د" beside a digit gets reordered by bidi and
  // reads wrong inside an RTL layout.
  if (minutes < 60) return _arMinutes(minutes);
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (m == 0) return _arHours(h);
  return '${_arHours(h)} و${_arMinutes(m)}';
}

String _arMinutes(int m) {
  if (m == 1) return 'دقيقة واحدة';
  if (m == 2) return 'دقيقتان';
  if (m <= 10) return '$m دقائق';
  return '$m دقيقة';
}

String _arHours(int h) {
  if (h == 1) return 'ساعة';
  if (h == 2) return 'ساعتان';
  if (h <= 10) return '$h ساعات';
  return '$h ساعة';
}
