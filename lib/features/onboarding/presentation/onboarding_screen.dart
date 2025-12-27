import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive_size.dart';
import '../../../core/providers/settings_provider.dart';

/// Onboarding Screen with 3-page carousel - Pixel-perfect responsive design
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: 'Navigate Safely,',
      titleHighlight: 'Even Offline.',
      description:
          'Avoid low bridges, restricted roads, and unsafe routes for your vehicle size — even offline.',
      imagePath: 'assets/images/onboarding_1.jpg',
      badges: [
        OnboardingBadge(icon: Icons.straighten, label: 'DIMENSIONS'),
        OnboardingBadge(icon: Icons.warning_amber, label: 'HAZARDS'),
        OnboardingBadge(icon: Icons.signal_wifi_off, label: 'NO SIGNAL'),
      ],
    ),
    OnboardingPage(
      title: 'Funciona 100%',
      titleHighlight: 'Offline',
      description:
          'Baixe mapas por região e navegue sem internet. Todos os pontos de apoio ficam salvos no seu dispositivo.',
      imagePath: 'assets/images/onboarding_2.jpg',
      badges: [],
    ),
    OnboardingPage(
      title: 'A Força da Comunidade',
      titleHighlight: '',
      description:
          'Junte-se a milhares de viajantes. Reporte perigos, atualize restrições de altura e ajude a manter as estradas seguras para todos.',
      imagePath: 'assets/images/onboarding_3.jpg',
      badges: [
        OnboardingBadge(icon: Icons.campaign, label: 'Reportar perigos'),
        OnboardingBadge(icon: Icons.add_a_photo, label: 'Adicionar fotos'),
        OnboardingBadge(icon: Icons.height, label: 'Verificar altura'),
      ],
    ),
  ];

  void _onPageChanged(int page) {
    setState(() {
      _currentPage = page;
    });
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _skip() {
    _completeOnboarding();
  }

  Future<void> _completeOnboarding() async {
    await context.read<SettingsProvider>().completeOnboarding();
    if (!mounted) return;
    context.go('/vehicle/create');
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final responsive = context.responsive;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      body: SafeArea(
        child: Column(
          children: [
            // Skip Button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: EdgeInsets.only(
                  top: responsive.hp(1),
                  right: responsive.wp(5.3),
                ),
                child: TextButton(
                  onPressed: _skip,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(
                      horizontal: responsive.wp(4),
                      vertical: responsive.hp(1),
                    ),
                  ),
                  child: Text(
                    _currentPage == 0 ? 'SKIP' : 'Pular',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: responsive.sp(14),
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),

            // Page View
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: _onPageChanged,
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  return _buildPage(_pages[index], responsive);
                },
              ),
            ),

            // Page Indicators
            Padding(
              padding: EdgeInsets.only(bottom: responsive.hp(2)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _pages.length,
                  (index) => AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: responsive.wp(1)),
                    width: _currentPage == index
                        ? responsive.wp(6)
                        : responsive.wp(2),
                    height: responsive.hp(0.5),
                    decoration: BoxDecoration(
                      color: _currentPage == index
                          ? AppColors.accentBlue
                          : AppColors.textTertiary.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            ),

            // Continue Button
            Padding(
              padding: EdgeInsets.fromLTRB(
                responsive.wp(7.5),
                0,
                responsive.wp(7.5),
                responsive.hp(3),
              ),
              child: SizedBox(
                width: double.infinity,
                height: responsive.hp(7),
                child: ElevatedButton(
                  onPressed: _nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accentBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(responsive.hp(1.5)),
                    ),
                    elevation: 0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _currentPage == _pages.length - 1 ? 'Começar' : 'Next',
                        style: TextStyle(
                          fontSize: responsive.sp(16),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(width: responsive.wp(2)),
                      Icon(Icons.arrow_forward, size: responsive.sp(20)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(OnboardingPage page, ResponsiveSize responsive) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: responsive.wp(7.5)),
        child: Column(
          children: [
            SizedBox(height: responsive.hp(2)),

            // Hero Image Container
            Container(
              width: double.infinity,
              height: responsive.hp(45),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(responsive.hp(3)),
                color: AppColors.cardDark,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Background Image
                  Image.asset(
                    page.imagePath,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: AppColors.cardDark,
                        child: Center(
                          child: Icon(
                            Icons.rv_hookup,
                            size: responsive.sp(80),
                            color: AppColors.accentBlue.withOpacity(0.3),
                          ),
                        ),
                      );
                    },
                  ),

                  // Gradient Overlay (for first page)
                  if (_currentPage == 0)
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.3),
                          ],
                        ),
                      ),
                    ),

                  // Alert Badge (for third page)
                  if (_currentPage == 2)
                    Positioned(
                      left: responsive.wp(4),
                      bottom: responsive.hp(2),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: responsive.wp(3),
                          vertical: responsive.hp(1),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.6),
                          borderRadius: BorderRadius.circular(responsive.hp(1)),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber,
                              color: AppColors.warning,
                              size: responsive.sp(18),
                            ),
                            SizedBox(width: responsive.wp(2)),
                            Text(
                              'Alerta de Altura',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: responsive.sp(12),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  // Download Icon (for first page)
                  if (_currentPage == 0)
                    Positioned(
                      right: responsive.wp(4),
                      bottom: responsive.hp(2),
                      child: Container(
                        padding: EdgeInsets.all(responsive.wp(3)),
                        decoration: BoxDecoration(
                          color: AppColors.accentBlue,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.download,
                          color: Colors.white,
                          size: responsive.sp(20),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            SizedBox(height: responsive.hp(4)),

            // Title
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(
                  fontSize: responsive.sp(32),
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: Colors.white,
                ),
                children: [
                  TextSpan(text: page.title),
                  if (page.titleHighlight.isNotEmpty)
                    TextSpan(
                      text: '\n${page.titleHighlight}',
                      style: TextStyle(color: AppColors.accentBlue),
                    ),
                ],
              ),
            ),

            SizedBox(height: responsive.hp(2)),

            // Description
            Text(
              page.description,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: responsive.sp(15),
                height: 1.5,
                fontWeight: FontWeight.w400,
              ),
            ),

            SizedBox(height: responsive.hp(3)),

            // Badges
            if (page.badges.isNotEmpty)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: responsive.wp(2),
                runSpacing: responsive.hp(1.5),
                children: page.badges.map((badge) {
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: responsive.wp(4),
                      vertical: responsive.hp(1.2),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardDark,
                      borderRadius: BorderRadius.circular(responsive.hp(1)),
                      border: Border.all(
                        color: AppColors.accentBlue.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          badge.icon,
                          color: AppColors.accentBlue,
                          size: responsive.sp(16),
                        ),
                        SizedBox(width: responsive.wp(2)),
                        Text(
                          badge.label,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: responsive.sp(12),
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),

            SizedBox(height: responsive.hp(2)),
          ],
        ),
      ),
    );
  }
}

class OnboardingPage {
  final String title;
  final String titleHighlight;
  final String description;
  final String imagePath;
  final List<OnboardingBadge> badges;

  OnboardingPage({
    required this.title,
    required this.titleHighlight,
    required this.description,
    required this.imagePath,
    required this.badges,
  });
}

class OnboardingBadge {
  final IconData icon;
  final String label;

  OnboardingBadge({required this.icon, required this.label});
}
