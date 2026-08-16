import 'package:flutter/material.dart';

void SlideAndFadeTransition(BuildContext context, Widget? next_page, {bool? pushReplacement, Duration? duration}) {
  Function? Func;
  if (next_page == null) {
    return;
  }
  if (pushReplacement == true) {
    Func = Navigator.pushReplacement;
  } else {
    Func = Navigator.push;
  }
  duration ??= const Duration(milliseconds: 700);

  Func(
    context,
    PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => next_page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position:
              Tween<Offset>(
                begin: const Offset(1.0, 0.0),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(
                  parent: animation,
                  curve: const Cubic(0.42, 0.00, 0.31, 1.00),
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
      transitionDuration: duration,
    ),
  );
}

void FadeAndSlideTransition(BuildContext context, Widget? next_page, {bool? pushReplacement, Duration? duration}){
  SlideAndFadeTransition(context, next_page, pushReplacement: pushReplacement, duration: duration,);
}