//start_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'dart:math';
import 'windows_setting.dart' as win;

void main() async {
  await win.init();
  runApp(MaterialApp(home: StartPage(next_page: Debug_widget())));
}

class StartPage extends StatefulWidget {
  final Widget? next_page;
  const StartPage({this.next_page, super.key});
  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  @override
  Widget build(BuildContext context) {
    return Home(next_page: widget.next_page);
  }
}

class Home extends StatelessWidget {
  final Widget? next_page;
  Home({this.next_page, super.key});
  @override
  Widget build(BuildContext context) {
    Widget logo = MyAnimation(next_page: next_page);
    return Container(
      alignment: Alignment.center,
      child: logo,
      decoration: BoxDecoration(color: Colors.grey[50]),
    );
  }
}

class MyAnimation extends StatefulWidget {
  final Widget? next_page;
  const MyAnimation({this.next_page, super.key});
  @override
  State<MyAnimation> createState() => _MyAnimationState(next_page);
}

class _MyAnimationState extends State<MyAnimation> {
  final SvgPicture background = SvgPicture.asset(
    "asset/svg/bg.svg",
    width: 300,
  );
  final SvgPicture start_logo = SvgPicture.asset("asset/svg/M0.svg", width: 32);
  final SvgPicture M1 = SvgPicture.asset("asset/svg/M1.svg", width: 50);
  final SvgPicture M2 = SvgPicture.asset("asset/svg/M25.svg", width: 9);
  final SvgPicture M3 = SvgPicture.asset("asset/svg/M3.svg", width: 160);
  final SvgPicture M4 = SvgPicture.asset("asset/svg/M4.svg", width: 9);
  final cubic_bezier = cubicBezierGenerator(0.42, 0.00, 0.31, 1.00);
  final Widget? next_page;

  _MyAnimationState([this.next_page]);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 2.0),
      duration: Duration(milliseconds: 2000),
      builder: (context, value, child) {
        double progress1 = cubic_bezier(_calculateProgress(value, 0.0, 0.5));
        double progress2 = cubic_bezier(_calculateProgress(value, 0.1, 0.6));
        double progress3 = cubic_bezier(_calculateProgress(value, 0.3, 0.8));
        double progress4 = cubic_bezier(_calculateProgress(value, 0.5, 0.7));
        double progress5 = cubic_bezier(_calculateProgress(value, 0.5, 0.8));
        double progress6 = cubic_bezier(_calculateProgress(value, 0.6, 0.8));
        double progress7 = cubic_bezier(_calculateProgress(value, 1.5, 0.5));
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              height: 150,
              width: 400,
              child: Stack(
                alignment: AlignmentGeometry.center,
                children: [
                  Positioned(
                    top: -170,
                    left: 49,
                    child: Opacity(opacity: progress1, child: background),
                  ),
                  Positioned(
                    top: 100 - (100 - 18) * progress1, // 100 -> 18
                    left: 50,
                    child: Opacity(opacity: progress1, child: start_logo),
                  ),
                  Positioned(
                    top: 103 - (103 - 33) * progress2, // 103 -> 33
                    left: 100,
                    child: Opacity(opacity: progress2, child: M1),
                  ),
                  Positioned(
                    top: 103 - (103 - 28) * progress3, // 103 -> 28
                    left: 123,
                    child: Opacity(opacity: progress3, child: M2),
                  ),
                  Positioned(
                    top: 100 - (100 - 20) * progress4, // 100 -> 20
                    left: 180,
                    child: Opacity(opacity: progress4, child: M3),
                  ),
                  Positioned(
                    top: 100 - (100 - 20) * progress4, // 98 -> 20
                    left: 202,
                    child: Opacity(opacity: progress4, child: M2),
                  ),
                  Positioned(
                    top: 100 - (100 - 9) * progress5, // 100 -> 9
                    left: 287,
                    child: Opacity(opacity: progress5, child: M4),
                  ),

                  Positioned(
                    top: 150 - (150 - 100) * progress6, // 100 -> 9
                    child: Opacity(
                      opacity: progress6,
                      child: Text(
                        "By TemautXBXBSAA",
                        style: TextStyle(
                          color: const Color.fromARGB(192, 0, 0, 0),
                          fontSize: 14,
                          decoration: TextDecoration.none,
                          fontWeight: FontWeight.normal,
                          
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 30),
            Opacity(
              opacity: progress7,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.all(Radius.circular(30.0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey[400]!,
                      blurRadius: 5.0,
                      blurStyle: BlurStyle.normal,
                      offset: Offset(2, 2),
                    ),
                  ],
                ),
                child: TextButton(
                  onPressed: () {
                    if (next_page == null) {
                      return;
                    }
                    Navigator.pushReplacement(
                      context,
                      PageRouteBuilder(
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            next_page!,
                        transitionsBuilder:
                            (context, animation, secondaryAnimation, child) {
                              return SlideTransition(
                                position:
                                    Tween<Offset>(
                                      begin: const Offset(1.0, 0.0),
                                      end: Offset.zero,
                                    ).animate(
                                      CurvedAnimation(
                                        parent: animation,
                                        curve: const Cubic(
                                          0.42,
                                          0.00,
                                          0.31,
                                          1.00,
                                        ),
                                      ),
                                    ),
                                child: FadeTransition(
                                  opacity: CurvedAnimation(
                                    parent: animation,
                                    curve: const Cubic(0.42, 0.00, 0.31, 1.00),
                                  ),
                                  child: child,
                                ),
                              );
                            },
                        transitionDuration: const Duration(milliseconds: 700),
                      ),
                    );
                  }, // to next page
                  child: Padding(
                    padding: EdgeInsetsGeometry.symmetric(
                      vertical: 10,
                      horizontal: 30,
                    ),
                    child: Text(
                      "开始",
                      style: TextStyle(
                        fontSize: 20,
                        color: const Color.fromARGB(221, 19, 19, 19),
                        fontWeight: FontWeight.bold,
                        fontFamily: "MiSans",
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  double _calculateProgress(double value, double startDelay, double duration) {
    if (value < startDelay) {
      return 0.0;
    } else if (value > startDelay + duration) {
      return 1.0;
    } else {
      return min((value - startDelay) / duration, 1.0);
    }
  }
}

class Debug_widget extends StatelessWidget {
  const Debug_widget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.white,
        child: GestureDetector(
          onTap: () {
            Navigator.pop(context);
          },
          child: Text("123"),
        ),
      ),
    );
  }
}

Function cubicBezierGenerator(double x1, double y1, double x2, double y2) {
  final cx = 3.0 * x1;
  final bx = 3.0 * (x2 - x1) - cx;
  final ax = 1.0 - cx - bx;

  final cy = 3.0 * y1;
  final by = 3.0 * (y2 - y1) - cy;
  final ay = 1.0 - cy - by;
  double solveT(double targetX, {int maxIterations = 8}) {
    if (targetX <= 0.0) return 0.0;
    if (targetX >= 1.0) return 1.0;
    double t = targetX;

    for (int i = 0; i < maxIterations; i++) {
      final currentX = ((ax * t + bx) * t + cx) * t;
      final derivative = (3.0 * ax * t + 2.0 * bx) * t + cx;

      if (derivative.abs() < 1e-7) {
        break;
      }

      final error = currentX - targetX;
      t -= error / derivative;
      if (t < 0.0) t = 0.0;
      if (t > 1.0) t = 1.0;
      if (error.abs() < 1e-7) break;
    }

    return t;
  }

  double bezierInterpolator(double t) {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;
    final solvedT = solveT(t);
    return ((ay * solvedT + by) * solvedT + cy) * solvedT;
  }

  return bezierInterpolator;
}
