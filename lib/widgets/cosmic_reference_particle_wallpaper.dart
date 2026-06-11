import 'dart:math';

import 'package:flutter/material.dart';

const _wallpaperCycleSeconds = 72.0;
const _inwardParticleLifeSeconds = 24.0;

class CosmicReferenceParticleWallpaper extends StatefulWidget {
  const CosmicReferenceParticleWallpaper({
    super.key,
    this.glowIntensity = .7,
    this.particleDensity = 1,
    this.orbitalMotion = 1,
    this.dantianPulse = 1,
  });

  final double glowIntensity;
  final double particleDensity;
  final double orbitalMotion;
  final double dantianPulse;

  @override
  State<CosmicReferenceParticleWallpaper> createState() =>
      _CosmicReferenceParticleWallpaperState();
}

class _CosmicReferenceParticleWallpaperState
    extends State<CosmicReferenceParticleWallpaper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<_OverlayParticle> _particles;

  @override
  void initState() {
    super.initState();
    _particles = _createParticles(widget.particleDensity);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _wallpaperCycleSeconds ~/ 1),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant CosmicReferenceParticleWallpaper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.particleDensity != widget.particleDensity) {
      _particles = _createParticles(widget.particleDensity);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Colors.black),
        Opacity(
          opacity: .49,
          child: Image.asset(
            'assets/images/cosmic_meditation_bw.png',
            fit: BoxFit.cover,
            color: Colors.white,
            colorBlendMode: BlendMode.modulate,
            filterQuality: FilterQuality.medium,
          ),
        ),
        const ColoredBox(color: Color(0x59000000)),
        CustomPaint(
          painter: _ReferenceParticlePainter(
            progress: _controller,
            particles: _particles,
            glowIntensity: widget.glowIntensity,
            orbitalMotion: widget.orbitalMotion,
            dantianPulse: widget.dantianPulse,
          ),
        ),
      ],
    );
  }

  List<_OverlayParticle> _createParticles(double density) {
    final multiplier = density.clamp(.7, 1.5);
    final random = Random(2903 + (density * 100).round());
    return <_OverlayParticle>[
      ..._bodyShimmer(random, (126 * multiplier).round()),
      ..._centralRise(random, (58 * multiplier).round()),
      ..._inwardFlow(random, (240 * multiplier).round()),
      ..._cosmicDust(random, (76 * multiplier).round()),
      ..._rippleDust(random, (82 * multiplier).round()),
    ];
  }
}

enum _ParticleLayer { body, axis, inward, dust, ripple }

class _OverlayParticle {
  const _OverlayParticle({
    required this.position,
    required this.size,
    required this.phase,
    required this.brightness,
    required this.drift,
    required this.glow,
    required this.layer,
    this.speed = 1,
    this.startDelay = 0,
    this.lifespan = 1,
  });

  final Offset position;
  final double size;
  final double phase;
  final double brightness;
  final double drift;
  final double glow;
  final double speed;
  final double startDelay;
  final double lifespan;
  final _ParticleLayer layer;
}

class _ReferenceParticlePainter extends CustomPainter {
  _ReferenceParticlePainter({
    required this.progress,
    required this.particles,
    required this.glowIntensity,
    required this.orbitalMotion,
    required this.dantianPulse,
  }) : super(repaint: progress);

  final Animation<double> progress;
  final List<_OverlayParticle> particles;
  final double glowIntensity;
  final double orbitalMotion;
  final double dantianPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final cycle = progress.value * pi * 2;
    final intensity = glowIntensity.clamp(.3, 1).toDouble();
    final motion = orbitalMotion.clamp(.25, 2).toDouble();

    for (final particle in particles) {
      final travel = _travelProgress(particle);
      if (particle.layer == _ParticleLayer.inward && travel == null) {
        continue;
      }
      final point = _position(particle, size, cycle, motion, travel);
      final shimmer =
          .62 + (sin(cycle * particle.speed + particle.phase) + 1) * .19;
      final alpha =
          (particle.brightness * shimmer * intensity * _fadeFactor(particle))
              .clamp(0, 1)
              .toDouble();
      final radius = particle.size * size.shortestSide;
      if (particle.glow > 0) {
        canvas.drawCircle(
          point,
          radius * (2 + particle.glow * 2.4),
          Paint()
            ..color = Colors.white.withValues(alpha: alpha * particle.glow * .2)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawCircle(
        point,
        radius,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
    _drawPulse(canvas, size, cycle, intensity);
  }

  Offset _position(
    _OverlayParticle particle,
    Size size,
    double cycle,
    double motion,
    double? travel,
  ) {
    var position = particle.position;
    final drift = Offset(
      sin(cycle * particle.speed * .55 + particle.phase) * particle.drift,
      cos(cycle * particle.speed * .43 + particle.phase) * particle.drift,
    );

    if (particle.layer == _ParticleLayer.axis) {
      final rise =
          (progress.value * particle.speed + particle.phase / (pi * 2)) % 1;
      position = Offset(position.dx, .98 - rise * 1.08);
    } else if (particle.layer == _ParticleLayer.inward) {
      position = _inwardPosition(particle, cycle, motion, travel ?? 0);
    } else if (particle.layer == _ParticleLayer.ripple) {
      final pulse = 1 + sin(cycle * .5 + particle.phase) * .05;
      position = Offset(.5 + (position.dx - .5) * pulse, position.dy);
    } else if (particle.layer == _ParticleLayer.dust) {
      final angle = cycle * .012 * motion + particle.phase;
      position = position + Offset(cos(angle), sin(angle)) * particle.drift;
    }

    return Offset(
      (position.dx + drift.dx) * size.width,
      (position.dy + drift.dy) * size.height,
    );
  }

  Offset _inwardPosition(
    _OverlayParticle particle,
    double cycle,
    double motion,
    double raw,
  ) {
    final eased = Curves.easeInOutSine.transform(raw);
    final targetY = .48 + sin(particle.phase * 2.1) * .2;
    final target = Offset(.5 + cos(particle.phase) * .075, targetY);
    final start = particle.position;
    final curve = Offset(
      sin(raw * pi * 2 + particle.phase) * .045 * motion,
      cos(raw * pi + particle.phase) * .026,
    );

    return Offset.lerp(start, target, eased)! + curve * (1 - eased);
  }

  double _fadeFactor(_OverlayParticle particle) {
    if (particle.layer != _ParticleLayer.inward) {
      return 1;
    }
    final raw = _travelProgress(particle);
    if (raw == null) {
      return 0;
    }
    if (raw < .14) {
      return raw / .14;
    }
    if (raw > .78) {
      return (1 - raw) / .22;
    }
    return 1;
  }

  double? _travelProgress(_OverlayParticle particle) {
    if (particle.layer != _ParticleLayer.inward) {
      return null;
    }
    final time = progress.value * _wallpaperCycleSeconds;
    final age = (time - particle.startDelay) % particle.lifespan;
    return age / particle.lifespan;
  }

  void _drawPulse(Canvas canvas, Size size, double cycle, double intensity) {
    const nodes = <Offset>[
      Offset(.5, .373),
      Offset(.5, .532),
      Offset(.5, .642),
      Offset(.5, .77),
    ];
    for (var index = 0; index < nodes.length; index++) {
      final isHands = index == 2;
      final pulseAmount = isHands ? dantianPulse.clamp(.4, 2).toDouble() : 1;
      final pulse = 1 + sin(cycle + index * .8) * .14 * pulseAmount;
      final point = Offset(
        nodes[index].dx * size.width,
        nodes[index].dy * size.height,
      );
      final radius = size.shortestSide * (isHands ? .014 : .008) * pulse;
      canvas.drawCircle(
        point,
        radius * 3.5,
        Paint()
          ..color = Colors.white.withValues(alpha: .17 * intensity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
      );
      canvas.drawCircle(
        point,
        radius * .4,
        Paint()..color = Colors.white.withValues(alpha: .88),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ReferenceParticlePainter oldDelegate) {
    return oldDelegate.particles != particles ||
        oldDelegate.glowIntensity != glowIntensity ||
        oldDelegate.orbitalMotion != orbitalMotion ||
        oldDelegate.dantianPulse != dantianPulse;
  }
}

List<_OverlayParticle> _bodyShimmer(Random random, int count) {
  return List<_OverlayParticle>.generate(count, (index) {
    final upper = random.nextDouble() < .57;
    final center = upper ? const Offset(.5, .57) : const Offset(.5, .715);
    final radiusX = upper ? .17 : .3;
    final radiusY = upper ? .16 : .075;
    final angle = random.nextDouble() * pi * 2;
    final radius = sqrt(random.nextDouble());
    return _OverlayParticle(
      position:
          center +
          Offset(cos(angle) * radiusX * radius, sin(angle) * radiusY * radius),
      size: .0007 + random.nextDouble() * .0012,
      phase: random.nextDouble() * pi * 2,
      brightness: .25 + random.nextDouble() * .38,
      drift: .0007 + random.nextDouble() * .0012,
      glow: index % 19 == 0 ? .55 : 0,
      layer: _ParticleLayer.body,
      speed: .6 + random.nextDouble() * .8,
    );
  });
}

List<_OverlayParticle> _centralRise(Random random, int count) {
  return List<_OverlayParticle>.generate(count, (index) {
    return _OverlayParticle(
      position: Offset(.5 + (random.nextDouble() - .5) * .018, 0),
      size: .0008 + random.nextDouble() * .0012,
      phase: random.nextDouble() * pi * 2,
      brightness: .34 + random.nextDouble() * .5,
      drift: .0005,
      glow: index % 7 == 0 ? .85 : .2,
      layer: _ParticleLayer.axis,
      speed: .25 + random.nextDouble() * .45,
    );
  });
}

List<_OverlayParticle> _inwardFlow(Random random, int count) {
  return List<_OverlayParticle>.generate(count, (index) {
    final side = index % 4;
    final position = switch (side) {
      0 => Offset(
        -.02 - random.nextDouble() * .06,
        .12 + random.nextDouble() * .76,
      ),
      1 => Offset(
        1.02 + random.nextDouble() * .06,
        .12 + random.nextDouble() * .76,
      ),
      2 => Offset(
        .08 + random.nextDouble() * .84,
        -.02 - random.nextDouble() * .06,
      ),
      _ => Offset(
        .08 + random.nextDouble() * .84,
        1.02 + random.nextDouble() * .06,
      ),
    };
    final isBright = index % 11 == 0;
    return _OverlayParticle(
      position: position,
      size: .0008 + random.nextDouble() * .0012,
      phase: random.nextDouble() * pi * 2,
      brightness: .34 + random.nextDouble() * .5,
      drift: .0005,
      glow: isBright ? .85 : .2,
      layer: _ParticleLayer.inward,
      speed: .25 + random.nextDouble() * .45,
      startDelay: random.nextDouble() * _inwardParticleLifeSeconds,
      lifespan: _inwardParticleLifeSeconds,
    );
  });
}

List<_OverlayParticle> _cosmicDust(Random random, int count) {
  return List<_OverlayParticle>.generate(count, (index) {
    return _OverlayParticle(
      position: Offset(random.nextDouble(), random.nextDouble()),
      size: .00035 + random.nextDouble() * .0009,
      phase: random.nextDouble() * pi * 2,
      brightness: .08 + random.nextDouble() * .24,
      drift: .0002 + random.nextDouble() * .0007,
      glow: index % 27 == 0 ? .5 : 0,
      layer: _ParticleLayer.dust,
      speed: .2 + random.nextDouble() * .45,
    );
  });
}

List<_OverlayParticle> _rippleDust(Random random, int count) {
  return List<_OverlayParticle>.generate(count, (index) {
    final ring = index % 5;
    final angle = random.nextDouble() * pi * 2;
    final xRadius = .17 + ring * .072;
    final yRadius = .014 + ring * .008;
    return _OverlayParticle(
      position: Offset(
        .5 + cos(angle) * xRadius,
        .79 + ring * .013 + sin(angle) * yRadius,
      ),
      size: .00045 + random.nextDouble() * .00065,
      phase: ring * .7 + random.nextDouble() * .35,
      brightness: .12 + random.nextDouble() * .21,
      drift: .00015,
      glow: index % 29 == 0 ? .38 : 0,
      layer: _ParticleLayer.ripple,
      speed: .45,
    );
  });
}
