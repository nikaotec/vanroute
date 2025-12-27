import 'package:flutter/material.dart';

/// Responsive utility class for consistent sizing across devices
class ResponsiveSize {
  final BuildContext context;

  ResponsiveSize(this.context);

  /// Get screen width
  double get width => MediaQuery.of(context).size.width;

  /// Get screen height
  double get height => MediaQuery.of(context).size.height;

  /// Get safe area top padding
  double get topPadding => MediaQuery.of(context).padding.top;

  /// Get safe area bottom padding
  double get bottomPadding => MediaQuery.of(context).padding.bottom;

  /// Responsive width based on design width (375px base)
  double wp(double percentage) => width * percentage / 100;

  /// Responsive height based on design height (812px base)
  double hp(double percentage) => height * percentage / 100;

  /// Responsive font size
  double sp(double size) => size * width / 375;

  /// Check if device is small (width < 360)
  bool get isSmallDevice => width < 360;

  /// Check if device is tablet (width > 600)
  bool get isTablet => width > 600;

  /// Get responsive padding
  EdgeInsets get screenPadding => EdgeInsets.symmetric(
    horizontal: wp(6.4), // 24px on 375px width
    vertical: hp(2.5), // 20px on 812px height
  );

  /// Get responsive margin
  EdgeInsets get screenMargin => EdgeInsets.symmetric(
    horizontal: wp(5.3), // 20px on 375px width
    vertical: hp(1.2), // 10px on 812px height
  );
}

/// Extension to easily access responsive sizes
extension ResponsiveContext on BuildContext {
  ResponsiveSize get responsive => ResponsiveSize(this);
}
