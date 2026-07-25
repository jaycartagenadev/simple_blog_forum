import 'package:flutter/material.dart';

class Responsive {
  static const double mobileMax = 600;
  static const double tabletMax = 1024;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < mobileMax;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= mobileMax && w < tabletMax;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= tabletMax;

  static double pagePadding(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= tabletMax) return 40;
    if (w >= mobileMax) return 28;
    return 16;
  }

  static double contentMaxWidth(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= tabletMax) return 720;
    if (w >= mobileMax) return 640;
    return w;
  }

  static double buttonHeight(BuildContext context) {
    if (isDesktop(context)) return 54;
    if (isTablet(context)) return 51;
    return 48;
  }

  static double buttonFontSize(BuildContext context) => isMobile(context) ? 15 : 16;

  static double h1(BuildContext context) => isMobile(context) ? 26 : (isTablet(context) ? 30 : 34);
  static double h2(BuildContext context) => isMobile(context) ? 20 : 22;
}