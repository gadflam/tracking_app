import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.navy,
        body: SafeArea(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: const [
                        LogoMark(width: 140, accent: Color(0xFF3D82FF)),
                        SizedBox(height: 22),
                        Text(
                          'Poseidon\nShipping',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white, fontSize: 32, fontWeight: FontWeight.w700, height: 1.1),
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Track every shipment, anywhere.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFFC9D8FF), fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(bottom: 56),
                  child: SizedBox(
                    width: 96,
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                      color: AppColors.light,
                      backgroundColor: Color(0xFF2A3C85),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}