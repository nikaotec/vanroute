import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/responsive_size.dart';
import '../../../core/models/vehicle.dart';
import '../../../core/providers/vehicle_provider.dart';
import '../../../core/providers/settings_provider.dart';

/// Vehicle Profile Screen - Detailed view and edit
class VehicleProfileScreen extends StatefulWidget {
  final String? vehicleId;

  const VehicleProfileScreen({super.key, this.vehicleId});

  @override
  State<VehicleProfileScreen> createState() => _VehicleProfileScreenState();
}

class _VehicleProfileScreenState extends State<VehicleProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _heightController;
  late TextEditingController _widthController;
  late TextEditingController _lengthController;
  late TextEditingController _wheelbaseController;
  late TextEditingController _gvwrController;
  late TextEditingController _currentWeightController;

  // State
  VehicleType _selectedType = VehicleType.motorhome;
  int _numberOfAxles = 2;
  bool _hasTrailer = false;
  UnitSystem _unitSystem = UnitSystem.metric;
  Vehicle? _vehicle;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    _loadVehicle();
  }

  void _initializeControllers() {
    _nameController = TextEditingController();
    _heightController = TextEditingController();
    _widthController = TextEditingController();
    _lengthController = TextEditingController();
    _wheelbaseController = TextEditingController();
    _gvwrController = TextEditingController();
    _currentWeightController = TextEditingController();
  }

  void _loadVehicle() {
    final settingsProvider = context.read<SettingsProvider>();
    _unitSystem = settingsProvider.unitSystem;

    if (widget.vehicleId != null) {
      final vehicleProvider = context.read<VehicleProvider>();
      _vehicle = vehicleProvider.vehicles
          .where((v) => v.id == widget.vehicleId)
          .firstOrNull;

      if (_vehicle != null) {
        _nameController.text = _vehicle!.name;
        _selectedType = _vehicle!.type;
        _numberOfAxles = _vehicle!.numberOfAxles;
        _hasTrailer = _vehicle!.hasTrailer;

        // Set values based on unit system
        if (_unitSystem == UnitSystem.metric) {
          _heightController.text = _vehicle!.height.toStringAsFixed(2);
          _widthController.text = _vehicle!.width.toStringAsFixed(2);
          _lengthController.text = _vehicle!.length.toStringAsFixed(2);
          _wheelbaseController.text = '25'; // Example
          _gvwrController.text = _vehicle!.weight.toStringAsFixed(0);
          _currentWeightController.text = ''; // Optional
        }
      }
    } else {
      // Default values for Mercedes Sprinter 4x4
      _nameController.text = 'Mercedes Sprinter 4×4';
      _heightController.text = '3.20';
      _widthController.text = '2.30';
      _lengthController.text = '7.50';
      _wheelbaseController.text = '25';
      _gvwrController.text = '3500';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _widthController.dispose();
    _lengthController.dispose();
    _wheelbaseController.dispose();
    _gvwrController.dispose();
    _currentWeightController.dispose();
    super.dispose();
  }

  Future<void> _saveVehicle() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final vehicleProvider = context.read<VehicleProvider>();

    final vehicle = vehicleProvider.createVehicle(
      name: _nameController.text.trim(),
      type: _selectedType,
      height: double.parse(_heightController.text),
      width: double.parse(_widthController.text),
      length: double.parse(_lengthController.text),
      weight: double.parse(_gvwrController.text),
      numberOfAxles: _numberOfAxles,
      hasTrailer: _hasTrailer,
      isDefault: _vehicle?.isDefault ?? false,
    );

    if (_vehicle != null) {
      await vehicleProvider.updateVehicle(
        _vehicle!.copyWith(
          name: vehicle.name,
          type: vehicle.type,
          height: vehicle.height,
          width: vehicle.width,
          length: vehicle.length,
          weight: vehicle.weight,
          numberOfAxles: vehicle.numberOfAxles,
          hasTrailer: vehicle.hasTrailer,
        ),
      );
    } else {
      await vehicleProvider.addVehicle(vehicle);
    }

    if (!mounted) return;

    // If the user has no vehicles, they were redirected here, so go to home
    // Otherwise, pop back to where they came from (e.g., settings)
    if (vehicleProvider.vehicles.length <= 1 && _vehicle == null) {
      context.go('/home');
    } else {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final responsive = context.responsive;

    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundDark,
        elevation: 0,
        leading: context.watch<VehicleProvider>().hasVehicles
            ? IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => context.pop(),
              )
            : null,
        title: Text(
          widget.vehicleId == null ? 'Cadastre Seu Veículo' : 'Editar Veículo',
          style: TextStyle(
            color: Colors.white,
            fontSize: responsive.sp(18),
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(responsive.wp(5.3)),
          children: [
            // Critical Warning
            _buildCriticalWarning(responsive),

            SizedBox(height: responsive.hp(2.5)),

            // Vehicle Name
            _buildVehicleName(responsive),

            SizedBox(height: responsive.hp(2.5)),

            // Vehicle Illustration
            _buildVehicleIllustration(responsive),

            SizedBox(height: responsive.hp(3)),

            // Section 1: Physical Dimensions
            _buildSection1PhysicalDimensions(responsive),

            SizedBox(height: responsive.hp(3)),

            // Section 2: Weight & Load
            _buildSection2WeightLoad(responsive),

            SizedBox(height: responsive.hp(3)),

            // Section 3: Road & Legality
            _buildSection3RoadLegality(responsive),

            SizedBox(height: responsive.hp(3)),

            // Action Buttons
            _buildActionButtons(responsive),

            SizedBox(height: responsive.hp(2)),
          ],
        ),
      ),
    );
  }

  Widget _buildCriticalWarning(ResponsiveSize responsive) {
    return Container(
      padding: EdgeInsets.all(responsive.hp(2)),
      decoration: BoxDecoration(
        color: AppColors.danger.withOpacity(0.1),
        borderRadius: BorderRadius.circular(responsive.hp(1.5)),
        border: Border.all(color: AppColors.danger.withOpacity(0.3), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning, color: AppColors.danger, size: responsive.sp(24)),
          SizedBox(width: responsive.wp(3)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Atenção Crítica',
                  style: TextStyle(
                    color: AppColors.danger,
                    fontSize: responsive.sp(14),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: responsive.hp(0.5)),
                Text(
                  'Incorrect vehicle dimensions may lead to unsafe or illegal routes. Verifique o manual do proprietário.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: responsive.sp(12),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVehicleName(ResponsiveSize responsive) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: responsive.wp(4),
        vertical: responsive.hp(1.5),
      ),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(responsive.hp(1)),
      ),
      child: Text(
        _nameController.text,
        style: TextStyle(
          color: Colors.white,
          fontSize: responsive.sp(16),
          fontWeight: FontWeight.w600,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildVehicleIllustration(ResponsiveSize responsive) {
    return Container(
      height: responsive.hp(15),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(responsive.hp(1.5)),
      ),
      child: Stack(
        children: [
          // Vehicle Illustration Image
          Center(
            child: Image.asset(
              'assets/images/vehicle_illustration.png',
              height: responsive.hp(12),
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.rv_hookup,
                  size: responsive.sp(80),
                  color: AppColors.textSecondary.withOpacity(0.5),
                );
              },
            ),
          ),
          // Height Label - Top Right
          Positioned(
            top: responsive.hp(1.5),
            right: responsive.wp(3),
            child: _buildDimensionLabel(
              '${_heightController.text}m',
              Icons.height,
              responsive,
            ),
          ),
          // Length Label - Bottom Left
          Positioned(
            bottom: responsive.hp(1.5),
            left: responsive.wp(3),
            child: _buildDimensionLabel(
              '${_lengthController.text}m',
              Icons.straighten,
              responsive,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDimensionLabel(
    String text,
    IconData icon,
    ResponsiveSize responsive,
  ) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: responsive.wp(2.5),
        vertical: responsive.hp(0.6),
      ),
      decoration: BoxDecoration(
        color: AppColors.accentBlue,
        borderRadius: BorderRadius.circular(responsive.hp(0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: responsive.sp(11), color: Colors.white),
          SizedBox(width: responsive.wp(1.5)),
          Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontSize: responsive.sp(11),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection1PhysicalDimensions(ResponsiveSize responsive) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('1. DIMENSÕES FÍSICAS', responsive),
        SizedBox(height: responsive.hp(2)),
        Row(
          children: [
            Expanded(
              child: _buildDimensionField(
                label: 'Altura',
                controller: _heightController,
                unit: 'm',
                icon: Icons.height,
                responsive: responsive,
              ),
            ),
            SizedBox(width: responsive.wp(3)),
            Expanded(
              child: _buildDimensionField(
                label: 'Largura',
                controller: _widthController,
                unit: 'm',
                icon: Icons.width_normal,
                responsive: responsive,
              ),
            ),
          ],
        ),
        SizedBox(height: responsive.hp(2)),
        Row(
          children: [
            Expanded(
              child: _buildDimensionField(
                label: 'Comprimento',
                controller: _lengthController,
                unit: 'm',
                icon: Icons.straighten,
                responsive: responsive,
              ),
            ),
            SizedBox(width: responsive.wp(3)),
            Expanded(
              child: _buildDimensionField(
                label: 'Vão Livre',
                controller: _wheelbaseController,
                unit: 'cm',
                icon: Icons.unfold_more,
                responsive: responsive,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSection2WeightLoad(ResponsiveSize responsive) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('2. PESO & CARGA', responsive),
        SizedBox(height: responsive.hp(2)),
        _buildWeightField(
          label: 'Peso Total Legal (GVWR)',
          sublabel: 'Limite máximo permitido do fabricante',
          controller: _gvwrController,
          unit: 'kg',
          responsive: responsive,
        ),
        SizedBox(height: responsive.hp(2)),
        // European Warning
        Container(
          padding: EdgeInsets.all(responsive.hp(1.5)),
          decoration: BoxDecoration(
            color: AppColors.warning.withOpacity(0.1),
            borderRadius: BorderRadius.circular(responsive.hp(1)),
            border: Border.all(
              color: AppColors.warning.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.warning_amber,
                color: AppColors.warning,
                size: responsive.sp(20),
              ),
              SizedBox(width: responsive.wp(3)),
              Expanded(
                child: Text(
                  'Aviso Europa: Veículos acima de 3,500 kg podem requerer carteira C e pagar pedágios mais caros (Suíça, etc)',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: responsive.sp(11),
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: responsive.hp(2)),
        _buildWeightField(
          label: 'Peso Atual (Estimado)',
          sublabel: 'OPCIONAL',
          controller: _currentWeightController,
          unit: 'kg',
          responsive: responsive,
          isOptional: true,
        ),
      ],
    );
  }

  Widget _buildSection3RoadLegality(ResponsiveSize responsive) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('3. ESTRADA E LEGALIDADE', responsive),
        SizedBox(height: responsive.hp(2)),
        Text(
          'TIPO DE VEÍCULO',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: responsive.sp(11),
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        SizedBox(height: responsive.hp(1.5)),
        Row(
          children: [
            Expanded(
              child: _buildVehicleTypeButton(
                'VAN',
                Icons.local_shipping,
                VehicleType.van,
                responsive,
              ),
            ),
            SizedBox(width: responsive.wp(2)),
            Expanded(
              child: _buildVehicleTypeButton(
                'MOTORHOME',
                Icons.rv_hookup,
                VehicleType.motorhome,
                responsive,
              ),
            ),
            SizedBox(width: responsive.wp(2)),
            Expanded(
              child: _buildVehicleTypeButton(
                'TRAILER',
                Icons.airport_shuttle,
                VehicleType.trailer,
                responsive,
              ),
            ),
          ],
        ),
        SizedBox(height: responsive.hp(2)),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildAxlesCounter(responsive)),
              SizedBox(width: responsive.wp(3)),
              Expanded(child: _buildTrailerToggle(responsive)),
            ],
          ),
        ),
        SizedBox(height: responsive.hp(1)),
        Text(
          '*Avisos futuros e rotas na Europa não assumem que caminhões podem automaticamente',
          style: TextStyle(
            color: AppColors.textTertiary,
            fontSize: responsive.sp(10),
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, ResponsiveSize responsive) {
    return Text(
      title,
      style: TextStyle(
        color: AppColors.accentBlue,
        fontSize: responsive.sp(12),
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildDimensionField({
    required String label,
    required TextEditingController controller,
    required String unit,
    required IconData icon,
    required ResponsiveSize responsive,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: responsive.sp(11),
                fontWeight: FontWeight.w500,
              ),
            ),
            SizedBox(width: responsive.wp(1.5)),
            Icon(
              Icons.help_outline,
              size: responsive.sp(13),
              color: AppColors.textTertiary,
            ),
          ],
        ),
        SizedBox(height: responsive.hp(0.8)),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: responsive.wp(3.5),
            vertical: responsive.hp(1.3),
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
            children: [
              Icon(icon, size: responsive.sp(18), color: AppColors.accentBlue),
              SizedBox(width: responsive.wp(2.5)),
              Expanded(
                child: Text(
                  controller.text,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: responsive.sp(20),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                unit,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: responsive.sp(13),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWeightField({
    required String label,
    required String sublabel,
    required TextEditingController controller,
    required String unit,
    required ResponsiveSize responsive,
    bool isOptional = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: responsive.sp(12),
                fontWeight: FontWeight.w600,
              ),
            ),
            if (!isOptional) ...[
              SizedBox(width: responsive.wp(1)),
              Icon(
                Icons.info_outline,
                size: responsive.sp(14),
                color: AppColors.accentBlue,
              ),
            ],
          ],
        ),
        Text(
          sublabel,
          style: TextStyle(
            color: AppColors.textTertiary,
            fontSize: responsive.sp(10),
          ),
        ),
        SizedBox(height: responsive.hp(1)),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: responsive.wp(4),
            vertical: responsive.hp(2),
          ),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(responsive.hp(1)),
            border: Border.all(
              color: isOptional
                  ? AppColors.textTertiary.withOpacity(0.2)
                  : AppColors.accentBlue.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                controller.text.isEmpty ? '—' : controller.text,
                style: TextStyle(
                  color: controller.text.isEmpty
                      ? AppColors.textTertiary
                      : Colors.white,
                  fontSize: responsive.sp(20),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                unit,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: responsive.sp(14),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVehicleTypeButton(
    String label,
    IconData icon,
    VehicleType type,
    ResponsiveSize responsive,
  ) {
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: Container(
        padding: EdgeInsets.symmetric(
          vertical: responsive.hp(1.8),
          horizontal: responsive.wp(2),
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentBlue : AppColors.cardDark,
          borderRadius: BorderRadius.circular(responsive.hp(1.2)),
          border: Border.all(
            color: isSelected
                ? AppColors.accentBlue
                : AppColors.textTertiary.withOpacity(0.2),
            width: 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: responsive.sp(28),
              color: isSelected ? Colors.white : AppColors.textSecondary,
            ),
            SizedBox(height: responsive.hp(0.6)),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontSize: responsive.sp(10),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAxlesCounter(ResponsiveSize responsive) {
    return Container(
      padding: EdgeInsets.all(responsive.hp(1.5)),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(responsive.hp(1.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Número de Eixos',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: responsive.sp(11),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: responsive.hp(1.5)),
          Row(
            children: [
              IconButton(
                onPressed: _numberOfAxles > 2
                    ? () => setState(() => _numberOfAxles--)
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
                color: _numberOfAxles > 2
                    ? AppColors.textSecondary
                    : AppColors.textTertiary,
                disabledColor: AppColors.textTertiary,
                iconSize: responsive.sp(24),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              Expanded(
                child: Text(
                  '$_numberOfAxles',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: responsive.sp(18),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: _numberOfAxles < 6
                    ? () => setState(() => _numberOfAxles++)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
                color: _numberOfAxles < 6
                    ? AppColors.textSecondary
                    : AppColors.textTertiary,
                disabledColor: AppColors.textTertiary,
                iconSize: responsive.sp(24),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrailerToggle(ResponsiveSize responsive) {
    return Container(
      padding: EdgeInsets.all(responsive.hp(1.5)),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(responsive.hp(1.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reboque Acoplado?',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: responsive.sp(11),
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: responsive.hp(1.5)),
          Row(
            children: [
              GestureDetector(
                onTap: () => setState(() => _hasTrailer = !_hasTrailer),
                child: Container(
                  width: responsive.wp(10),
                  height: responsive.hp(2.5),
                  padding: EdgeInsets.all(responsive.hp(0.3)),
                  decoration: BoxDecoration(
                    color: _hasTrailer ? AppColors.accentBlue : Colors.white,
                    borderRadius: BorderRadius.circular(responsive.hp(2)),
                  ),
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 200),
                    alignment: _hasTrailer
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      width: responsive.hp(1.9),
                      height: responsive.hp(1.9),
                      decoration: BoxDecoration(
                        color: _hasTrailer
                            ? Colors.white
                            : AppColors.backgroundDark,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: responsive.wp(2)),
              Text(
                _hasTrailer ? 'Sim' : 'Não',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: responsive.sp(12),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(ResponsiveSize responsive) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: responsive.hp(6),
            child: OutlinedButton(
              onPressed: () => context.pop(),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.textSecondary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(responsive.hp(1)),
                ),
              ),
              child: Text(
                'Cancelar',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: responsive.sp(14),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: responsive.wp(3)),
        Expanded(
          flex: 2,
          child: SizedBox(
            height: responsive.hp(6),
            child: ElevatedButton(
              onPressed: _saveVehicle,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accentBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(responsive.hp(1)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Salvar Perfil',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: responsive.sp(14),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(width: responsive.wp(2)),
                  Icon(Icons.check_circle, size: responsive.sp(18)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
