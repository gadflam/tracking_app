import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'models.dart';
import 'services.dart';
import 'theme.dart';


void showMsg(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.width = 38, this.accent = AppColors.blue});
  final double width;
  final Color accent;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Poseidon Shipping logo',
        child: CustomPaint(size: Size(width, width * 183 / 232), painter: _LogoPainter(accent)),
      );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 232, sy = size.height / 183;
    void poly(List<double> pts, Color color) {
      final path = Path();
      for (var i = 0; i < pts.length; i += 2) {
        final x = (pts[i] - 335) * sx, y = (pts[i + 1] - 462) * sy;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color);
    }

    poly([335, 590, 367, 535, 427, 535, 395, 590, 427, 645, 367, 645], AppColors.light);
    poly([433, 495, 493, 495, 470, 612, 408, 612], AppColors.sky);
    poly([475, 462, 535, 462, 567, 517, 535, 572, 475, 572, 507, 517], accent);
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.accent != accent;
}

class AppHeader extends StatelessWidget {
  const AppHeader(this.roleLabel, {super.key});
  final String roleLabel;

  @override
  Widget build(BuildContext context) => Row(children: [
        const LogoMark(),
        const SizedBox(width: 10),
        const Expanded(
          child: Text('Poseidon\nShipping',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.1)),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: AppColors.chip, borderRadius: BorderRadius.circular(20)),
          child: Text(roleLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
        IconButton(
          tooltip: 'Sign out',
          icon: const Icon(Icons.logout_rounded),
          onPressed: AuthService.signOut,
        ),
      ]);
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18)});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: child,
      );
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key, this.solid = false});
  final ShipmentStatus status;
  final bool solid;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: solid ? AppColors.blue : AppColors.chip,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(status.label,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: solid ? Colors.white : AppColors.navy)),
      );
}


/// Thermometer-style progress: filled circle + coloured line for finished stages.
class StatusProgress extends StatelessWidget {
  const StatusProgress({super.key, required this.current, required this.times});
  final ShipmentStatus current;
  final Map<ShipmentStatus, DateTime> times;

  @override
  Widget build(BuildContext context) {
    final all = ShipmentStatus.values;
    return Column(children: [
      for (final s in all)
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Column(children: [
              _dot(_stateOf(s)),
              if (s != all.last)
                Expanded(
                  child: Container(
                    width: 3,
                    color: s.index < current.index ? AppColors.sky : AppColors.border,
                  ),
                ),
            ]),
            const SizedBox(width: 14),
            Padding(
              padding: EdgeInsets.only(bottom: s == all.last ? 0 : 26),
              child: _label(s, _stateOf(s)),
            ),
          ]),
        ),
    ]);
  }

  // 0 = done, 1 = current, 2 = waiting. The last stage counts as done once reached.
  int _stateOf(ShipmentStatus s) {
    if (s.index < current.index) return 0;
    if (s.index == current.index) return s == ShipmentStatus.values.last ? 0 : 1;
    return 2;
  }

  Widget _dot(int state) {
    final fill = switch (state) { 0 => AppColors.sky, 1 => AppColors.blue, _ => Colors.white };
    final ring = switch (state) { 0 => AppColors.sky, 1 => const Color(0xFFB9D0FF), _ => AppColors.border };
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill, border: Border.all(color: ring, width: 2)),
      child: state == 0 ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
    );
  }

  Widget _label(ShipmentStatus s, int state) {
    final fmt = DateFormat('MMM d, yyyy · HH:mm');
    final start = times[s];
    DateTime? end;
    if (state == 0) {
      // finished stage: it ended when the next recorded stage started
      for (final n in ShipmentStatus.values.where((x) => x.index > s.index)) {
        if (times[n] != null) {
          end = times[n];
          break;
        }
      }
    }
    final lines = <String>[];
    if (s == ShipmentStatus.values.last) {
      if (start != null) lines.add('Completed ${fmt.format(start)}');
    } else {
      if (start != null) lines.add('Started ${fmt.format(start)}');
      if (end != null) lines.add('Finished ${fmt.format(end)}');
    }
    if (state == 2) lines.add('Waiting');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(s.label,
          style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: state == 2 ? AppColors.muted : (state == 1 ? AppColors.blue : AppColors.navy))),
      for (final l in lines) Text(l, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
    ]);
  }
}