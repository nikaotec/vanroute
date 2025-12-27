import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive_size.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/providers/vehicle_provider.dart';

/// Splash Screen with loading progress - Responsive design matching specifications
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _progressController;
  int _currentStep = 0;
  double _progress = 0.0;

  final List<LoadingStep> _steps = [
    LoadingStep('Downloading base maps', false),
    LoadingStep('Loading road restrictions', false),
    LoadingStep('Preparing offline routing', false),
    LoadingStep('Vehicle profile ready', false),
  ];

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Simulate loading steps
    for (int i = 0; i < _steps.length; i++) {
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      setState(() {
        _steps[i].isComplete = true;
        _currentStep = i + 1;
        _progress = (i + 1) / _steps.length;
      });
      _progressController.forward(from: 0);
    }

    // Wait a bit to show completion
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    // Navigate based on onboarding status
    final settingsProvider = context.read<SettingsProvider>();
    final vehicleProvider = context.read<VehicleProvider>();

    if (!settingsProvider.onboardingCompleted) {
      context.go('/onboarding');
    } else if (!vehicleProvider.hasVehicles) {
      context.go('/vehicle/create');
    } else {
      context.go('/home');
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final responsive = context.responsive;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: responsive.wp(7.5),
            vertical: responsive.hp(3),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Logo Container
              Container(
                width: responsive.wp(32),
                height: responsive.wp(32),
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(responsive.hp(3)),
                  border: Border.all(
                    color: AppColors.accentBlue.withOpacity(0.2),
                    width: 1,
                  ),
                ),
                child: Icon(
                  Icons.rv_hookup,
                  size: responsive.sp(64),
                  color: AppColors.accentBlue,
                ),
              ),

              SizedBox(height: responsive.hp(3)),

              // App Name
              Text(
                'VanRoute',
                style: TextStyle(
                  fontSize: responsive.sp(40),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),

              SizedBox(height: responsive.hp(1)),

              // Tagline
              Text(
                'Routes that fit your vehicle',
                style: TextStyle(
                  fontSize: responsive.sp(15),
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.3,
                ),
              ),

              const Spacer(),

              // Loading Steps Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(responsive.hp(2.5)),
                decoration: BoxDecoration(
                  color: AppColors.cardDark,
                  borderRadius: BorderRadius.circular(responsive.hp(2)),
                  border: Border.all(
                    color: AppColors.accentBlue.withOpacity(0.1),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ..._steps.asMap().entries.map((entry) {
                      final index = entry.key;
                      final step = entry.value;
                      final isLast = index == _steps.length - 1;

                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: isLast ? 0 : responsive.hp(2),
                        ),
                        child: Row(
                          children: [
                            // Status Icon
                            SizedBox(
                              width: responsive.sp(24),
                              height: responsive.sp(24),
                              child: step.isComplete
                                  ? Icon(
                                      Icons.check_circle,
                                      color: AppColors.success,
                                      size: responsive.sp(24),
                                    )
                                  : index == _currentStep
                                  ? SizedBox(
                                      width: responsive.sp(24),
                                      height: responsive.sp(24),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                              AppColors.accentBlue,
                                            ),
                                      ),
                                    )
                                  : Container(
                                      width: responsive.sp(24),
                                      height: responsive.sp(24),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppColors.textTertiary
                                              .withOpacity(0.3),
                                          width: 2,
                                        ),
                                      ),
                                    ),
                            ),

                            SizedBox(width: responsive.wp(3)),

                            // Step Text
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    step.title,
                                    style: TextStyle(
                                      color: step.isComplete
                                          ? AppColors.textPrimary
                                          : index == _currentStep
                                          ? AppColors.textPrimary
                                          : AppColors.textSecondary,
                                      fontSize: responsive.sp(14),
                                      fontWeight: index == _currentStep
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                  if (index == _currentStep && !step.isComplete)
                                    Padding(
                                      padding: EdgeInsets.only(
                                        top: responsive.hp(0.5),
                                      ),
                                      child: Text(
                                        'Processing offline data...',
                                        style: TextStyle(
                                          color: AppColors.accentBlue,
                                          fontSize: responsive.sp(12),
                                          fontWeight: FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),

              SizedBox(height: responsive.hp(4)),

              // Progress Bar Section
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'SYSTEM LOAD',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: responsive.sp(11),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.5,
                        ),
                      ),
                      Text(
                        '${(_progress * 100).toInt()}%',
                        style: TextStyle(
                          color: AppColors.accentBlue,
                          fontSize: responsive.sp(14),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: responsive.hp(1)),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(responsive.hp(0.5)),
                    child: SizedBox(
                      height: responsive.hp(0.8),
                      child: LinearProgressIndicator(
                        value: _progress,
                        backgroundColor: AppColors.cardLight,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.accentBlue,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: responsive.hp(4)),
            ],
          ),
        ),
      ),
    );
  }
}

class LoadingStep {
  final String title;
  bool isComplete;

  LoadingStep(this.title, this.isComplete);
}
