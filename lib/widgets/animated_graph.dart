import 'package:flutter/material.dart';
import 'dart:math' as math;

class AnimatedGraph extends StatefulWidget {
  const AnimatedGraph({super.key});

  @override
  State<AnimatedGraph> createState() => _AnimatedGraphState();
}

class _AnimatedGraphState extends State<AnimatedGraph>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late List<AnimationController> _nodeControllers;
  late List<Animation<double>> _nodeAnimations;
  final List<Offset> _nodes = [];
  final List<Connection> _connections = [];
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _generateNodes();
    _generateConnections();
  }

  void _setupAnimations() {
    _controller = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat();

    _nodeControllers = List.generate(
      15,
      (index) => AnimationController(
        duration: Duration(milliseconds: 2000 + _random.nextInt(3000)),
        vsync: this,
      )..repeat(reverse: true),
    );

    _nodeAnimations = _nodeControllers.map((controller) {
      return Tween<double>(begin: 0.3, end: 1.0).animate(
        CurvedAnimation(parent: controller, curve: Curves.easeInOut),
      );
    }).toList();
  }

  void _generateNodes() {
    for (int i = 0; i < 15; i++) {
      _nodes.add(
        Offset(
          _random.nextDouble(),
          _random.nextDouble(),
        ),
      );
    }
  }

  void _generateConnections() {
    for (int i = 0; i < _nodes.length; i++) {
      for (int j = i + 1; j < _nodes.length; j++) {
        final distance = (_nodes[i] - _nodes[j]).distance;
        if (distance < 0.3) {
          _connections.add(Connection(i, j, distance));
        }
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    for (var controller in _nodeControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return CustomPaint(
          painter: GraphPainter(
            nodes: _nodes,
            connections: _connections,
            animationValue: _controller.value,
            nodeAnimations: _nodeAnimations,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class Connection {
  final int startIndex;
  final int endIndex;
  final double distance;

  Connection(this.startIndex, this.endIndex, this.distance);
}

class GraphPainter extends CustomPainter {
  final List<Offset> nodes;
  final List<Connection> connections;
  final double animationValue;
  final List<Animation<double>> nodeAnimations;

  GraphPainter({
    required this.nodes,
    required this.connections,
    required this.animationValue,
    required this.nodeAnimations,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw connections
    final connectionPaint = Paint()
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (final connection in connections) {
      final start = Offset(
        nodes[connection.startIndex].dx * size.width,
        nodes[connection.startIndex].dy * size.height,
      );
      final end = Offset(
        nodes[connection.endIndex].dx * size.width,
        nodes[connection.endIndex].dy * size.height,
      );

      // Animated connection opacity
      final opacity = (math.sin(animationValue * 2 * math.pi + connection.distance * 10) + 1) / 2;
      connectionPaint.color = Colors.green.withOpacity(opacity * 0.3);

      canvas.drawLine(start, end, connectionPaint);
    }

    // Draw nodes
    final nodePaint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < nodes.length; i++) {
      final position = Offset(
        nodes[i].dx * size.width,
        nodes[i].dy * size.height,
      );

      // Animated node size and color
      final animatedScale = nodeAnimations[i].value;
      final hue = (animationValue * 360 + i * 30) % 360;
      final color = HSVColor.fromAHSV(
        animatedScale * 0.8,
        hue,
        0.8,
        0.9,
      ).toColor();

      nodePaint.color = color;

      // Draw node with glow effect
      final glowPaint = Paint()
        ..color = color.withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

      canvas.drawCircle(position, 8 * animatedScale, glowPaint);
      canvas.drawCircle(position, 4 * animatedScale, nodePaint);
    }

    // Draw data packets
    _drawDataPackets(canvas, size);
  }

  void _drawDataPackets(Canvas canvas, Size size) {
    final packetPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.blue.withOpacity(0.8);

    for (final connection in connections.take(5)) {
      final start = Offset(
        nodes[connection.startIndex].dx * size.width,
        nodes[connection.startIndex].dy * size.height,
      );
      final end = Offset(
        nodes[connection.endIndex].dx * size.width,
        nodes[connection.endIndex].dy * size.height,
      );

      // Animated packet position
      final t = (animationValue + connection.distance) % 1.0;
      final packetPosition = Offset.lerp(start, end, t)!;

      canvas.drawCircle(packetPosition, 3, packetPaint);
    }
  }

  @override
  bool shouldRepaint(GraphPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}