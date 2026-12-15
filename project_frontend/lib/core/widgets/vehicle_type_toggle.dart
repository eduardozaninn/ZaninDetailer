import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../constants/vehicle_type.dart';
import '../theme/app_theme.dart';

/// Car/motorcycle selector built as two "garage bays": the selected one widens,
/// its headlight turns on and the vehicle drives in over a moving road.
class VehicleTypeToggle extends StatelessWidget {
  final VehicleType selected;
  final ValueChanged<VehicleType> onChanged;

  const VehicleTypeToggle({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  static const double _height = 96;
  static const double _gap = 12;
  static const double _knob = 34;
  static const double _wide = 0.64;
  static const Duration _duration = Duration(milliseconds: 520);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    // A single value (0 = car, 1 = motorcycle) drives the whole choreography.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: selected.index.toDouble(),
        end: selected.index.toDouble(),
      ),
      duration: reduceMotion ? Duration.zero : _duration,
      curve: Curves.fastOutSlowIn,
      builder: (context, t, _) => LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.maxWidth - _gap;
          final carWidth = available * (_wide + (1 - 2 * _wide) * t);

          final other = selected == VehicleType.car
              ? VehicleType.motorcycle
              : VehicleType.car;

          return SizedBox(
            height: _height,
            child: Stack(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: carWidth,
                      child: _bay(VehicleType.car, 1 - t),
                    ),
                    const SizedBox(width: _gap),
                    Expanded(child: _bay(VehicleType.motorcycle, t)),
                  ],
                ),
                Positioned(
                  left: carWidth + (_gap - _knob) / 2,
                  top: (_height - _knob) / 2,
                  child: _SwapKnob(
                    size: _knob,
                    turns: t,
                    onTap: () => onChanged(other),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _bay(VehicleType type, double activation) {
    return _VehicleBay(
      type: type,
      activation: activation,
      isSelected: type == selected,
      onTap: () => onChanged(type),
    );
  }
}

class _VehicleBay extends StatelessWidget {
  final VehicleType type;

  /// 0 when parked in the dark, 1 when fully selected.
  final double activation;
  final bool isSelected;
  final VoidCallback onTap;

  const _VehicleBay({
    required this.type,
    required this.activation,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final a = activation.clamp(0.0, 1.0);
    final isCar = type == VehicleType.car;
    final radius = BorderRadius.circular(18);
    // The motorcycle lifts its front wheel while arriving.
    final wheelie = isCar ? 0.0 : -math.sin(a * math.pi) * 0.22;

    return Semantics(
      button: true,
      selected: isSelected,
      label: type.label,
      excludeSemantics: true,
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              color: AppTheme.surface,
              border: Border.all(
                color: Color.lerp(
                  Colors.white.withValues(alpha: 0.18),
                  AppTheme.primaryRed,
                  a,
                )!,
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryRed.withValues(alpha: 0.38 * a),
                  blurRadius: 22,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _RoadPainter(a)),
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Transform.translate(
                      offset: Offset(-4 * (1 - a) - 28 * math.sin(a * math.pi), 0),
                      child: Transform.rotate(
                        angle: wheelie,
                        child: Icon(
                          isCar
                              ? Icons.directions_car_filled_rounded
                              : Icons.two_wheeler_rounded,
                          size: 36 + 18 * a,
                          color: Color.lerp(
                            AppTheme.textSecondary,
                            Colors.white,
                            a,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: _SelectionDot(activation: a),
                  ),
                  Positioned(
                    left: 14,
                    bottom: 17,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          type.label,
                          maxLines: 1,
                          style:
                              Theme.of(context).textTheme.labelLarge?.copyWith(
                                    fontSize: 14 + 3 * a,
                                    height: 1.2,
                                    color: Colors.white
                                        .withValues(alpha: 0.78 + 0.22 * a),
                                  ),
                        ),
                        Text(
                          isSelected ? 'Selecionado' : 'Trocar',
                          maxLines: 1,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontSize: 11,
                                    height: 1.3,
                                    color: Colors.white
                                        .withValues(alpha: isSelected ? 0.6 : 0.45),
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Radio-style marker: hollow ring when parked, filled check when selected.
class _SelectionDot extends StatelessWidget {
  final double activation;

  const _SelectionDot({required this.activation});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppTheme.primaryRed.withValues(alpha: activation),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35 + 0.5 * activation),
          width: 1.5,
        ),
      ),
      child: Transform.scale(
        scale: activation,
        child: const Icon(Icons.check_rounded, size: 12, color: Colors.white),
      ),
    );
  }
}

/// Button between the bays that flips the selection and spins as it does.
class _SwapKnob extends StatelessWidget {
  final double size;
  final double turns;
  final VoidCallback onTap;

  const _SwapKnob({
    required this.size,
    required this.turns,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Alternar tipo de veículo',
      onTap: onTap,
      excludeSemantics: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppTheme.background,
              border: Border.all(color: AppTheme.primaryRed, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryRed.withValues(alpha: 0.45),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Transform.rotate(
              angle: turns * math.pi,
              child: const Icon(
                Icons.swap_horiz_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Headlight beam plus a dashed lane that scrolls as the bay lights up.
class _RoadPainter extends CustomPainter {
  final double activation;

  const _RoadPainter(this.activation);

  static const double _dash = 14;
  static const double _space = 10;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    if (activation > 0) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(0.75, -0.35),
            radius: 1.1,
            colors: [
              AppTheme.primaryRed.withValues(alpha: 0.75 * activation),
              AppTheme.primaryRed.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }

    final lane = Paint()
      ..color = Colors.white.withValues(alpha: 0.08 + 0.27 * activation)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final y = size.height - 10;
    const period = _dash + _space;
    final shift = (activation * period * 3) % period;

    for (var x = -shift; x < size.width; x += period) {
      canvas.drawLine(Offset(x, y), Offset(x + _dash, y), lane);
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) => old.activation != activation;
}
