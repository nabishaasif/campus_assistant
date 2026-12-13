import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController logoController;
  late final AnimationController innerController;
  late final Animation<double> fadeAnimation;
  late final List<AnimationController> textControllers;
  final List<Timer> _textStartTimers = [];
  Timer? _completionTimer;

  bool showAnimatedLogo = false;

  static const List<int> startOrder = [0, 5, 2, 7, 4, 1, 6, 3];
  static const int baseSeconds = 16;
  static const Duration displayDuration = Duration(seconds: 5);

  @override
  void initState() {
    super.initState();

    logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    fadeAnimation = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: logoController, curve: Curves.easeIn));

    innerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    textControllers = List.generate(
      8,
      (index) => AnimationController(
        vsync: this,
        duration: Duration(seconds: baseSeconds + (index % 3)),
      ),
    );

    _completionTimer = Timer(displayDuration, () {
      if (mounted) {
        widget.onComplete();
      }
    });

    logoController.forward().then((_) {
      if (mounted) {
        setState(() => showAnimatedLogo = true);
        innerController.repeat();
        startTextRows();
      }
    });
  }

  void startTextRows() {
    for (int i = 0; i < textControllers.length; i++) {
      final controller = textControllers[i];
      final int slot = startOrder.indexOf(i);

      _textStartTimers.add(
        Timer(Duration(milliseconds: slot * 2000), () {
          if (mounted) {
            controller.repeat();
          }
        }),
      );
    }
  }

  @override
  void dispose() {
    _completionTimer?.cancel();
    for (final timer in _textStartTimers) {
      timer.cancel();
    }
    logoController.dispose();
    innerController.dispose();

    for (final controller in textControllers) {
      controller.dispose();
    }

    super.dispose();
  }

  Widget buildMovingText(int index, double screenWidth) {
    return AnimatedBuilder(
      animation: textControllers[index],
      builder: (context, child) {
        final position = screenWidth * (1 - (4 * textControllers[index].value));
        return Transform.translate(offset: Offset(position, 0), child: child);
      },
      child: Text(
        List.filled(5, 'COMSATS UNIVERSITY WAH').join('     '),
        softWrap: false,
        style: TextStyle(
          color: Colors.black.withValues(alpha: 0.20),
          fontSize: 22,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final screenWidth = constraints.maxWidth;
          final screenHeight = constraints.maxHeight;
          final logoSize = min(
            280.0,
            min(screenWidth * 0.78, screenHeight * 0.42),
          );

          return Stack(
            alignment: Alignment.center,
            children: [
              Container(color: Colors.white),
              ...List.generate(8, (index) {
                return Positioned(
                  top: screenHeight * (index + 0.4) / 8,
                  left: 0,
                  child: buildMovingText(index, screenWidth),
                );
              }),
              SizedBox(
                width: logoSize,
                height: logoSize,
                child: showAnimatedLogo
                    ? Stack(
                        alignment: Alignment.center,
                        children: [
                          ClipOval(
                            child: Image.asset(
                              'assets/comsats_base_logo.png',
                              width: logoSize,
                              height: logoSize,
                              fit: BoxFit.contain,
                            ),
                          ),
                          AnimatedBuilder(
                            animation: innerController,
                            builder: (context, child) {
                              return Transform.rotate(
                                angle: innerController.value * 2 * pi,
                                alignment: const Alignment(-0.013, -0.097),
                                child: child,
                              );
                            },
                            child: Image.asset(
                              'assets/comsats_inner_transparent.png',
                              width: logoSize,
                              height: logoSize,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
                      )
                    : FadeTransition(
                        opacity: fadeAnimation,
                        child: ClipOval(
                          child: Image.asset(
                            'assets/comsats_logo.png',
                            width: logoSize,
                            height: logoSize,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
