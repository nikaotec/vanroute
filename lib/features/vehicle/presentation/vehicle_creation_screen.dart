import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/models/vehicle.dart';
import '../../../core/providers/vehicle_provider.dart';
import '../../../core/providers/settings_provider.dart';

/// Vehicle Creation/Edit Screen
class VehicleCreationScreen extends StatefulWidget {
  final String? vehicleId;

  const VehicleCreationScreen({super.key, this.vehicleId});

  @override
  State<VehicleCreationScreen> createState() => _VehicleCreationScreenState();
}

class _VehicleCreationScreenState extends State<VehicleCreationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _heightController = TextEditingController();
  final _widthController = TextEditingController();
  final _lengthController = TextEditingController();
  final _weightController = TextEditingController();
  final _trailerLengthController = TextEditingController();

  VehicleType _selectedType = VehicleType.van;
  int _numberOfAxles = 2;
  bool _hasTrailer = false;
  bool _isDefault = false;
  UnitSystem _unitSystem = UnitSystem.metric;

  bool _isEditing = false;
  Vehicle? _editingVehicle;

  @override
  void initState() {
    super.initState();
    _loadVehicle();
  }

  void _loadVehicle() {
    final settingsProvider = context.read<SettingsProvider>();
    _unitSystem = settingsProvider.unitSystem;

    if (widget.vehicleId != null) {
      final vehicleProvider = context.read<VehicleProvider>();
      _editingVehicle = vehicleProvider.vehicles
          .where((v) => v.id == widget.vehicleId)
          .firstOrNull;

      if (_editingVehicle != null) {
        _isEditing = true;
        _nameController.text = _editingVehicle!.name;
        _selectedType = _editingVehicle!.type;
        _numberOfAxles = _editingVehicle!.numberOfAxles;
        _hasTrailer = _editingVehicle!.hasTrailer;
        _isDefault = _editingVehicle!.isDefault;

        // Set values based on unit system
        if (_unitSystem == UnitSystem.metric) {
          _heightController.text = _editingVehicle!.height.toStringAsFixed(2);
          _widthController.text = _editingVehicle!.width.toStringAsFixed(2);
          _lengthController.text = _editingVehicle!.length.toStringAsFixed(2);
          _weightController.text = _editingVehicle!.weight.toStringAsFixed(0);
          if (_editingVehicle!.trailerLength != null) {
            _trailerLengthController.text = _editingVehicle!.trailerLength!
                .toStringAsFixed(2);
          }
        } else {
          _heightController.text = _editingVehicle!.heightInFeet
              .toStringAsFixed(2);
          _widthController.text = _editingVehicle!.widthInFeet.toStringAsFixed(
            2,
          );
          _lengthController.text = _editingVehicle!.lengthInFeet
              .toStringAsFixed(2);
          _weightController.text = _editingVehicle!.weightInPounds
              .toStringAsFixed(0);
          if (_editingVehicle!.trailerLength != null) {
            _trailerLengthController.text =
                (_editingVehicle!.trailerLength! * 3.28084).toStringAsFixed(2);
          }
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _heightController.dispose();
    _widthController.dispose();
    _lengthController.dispose();
    _weightController.dispose();
    _trailerLengthController.dispose();
    super.dispose();
  }

  Future<void> _saveVehicle() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final vehicleProvider = context.read<VehicleProvider>();

    // Convert values to metric if needed
    double height = double.parse(_heightController.text);
    double width = double.parse(_widthController.text);
    double length = double.parse(_lengthController.text);
    double weight = double.parse(_weightController.text);
    double? trailerLength =
        _hasTrailer && _trailerLengthController.text.isNotEmpty
        ? double.parse(_trailerLengthController.text)
        : null;

    if (_unitSystem == UnitSystem.imperial) {
      height = height / 3.28084;
      width = width / 3.28084;
      length = length / 3.28084;
      weight = weight / 2.20462;
      if (trailerLength != null) {
        trailerLength = trailerLength / 3.28084;
      }
    }

    final vehicle = vehicleProvider.createVehicle(
      name: _nameController.text.trim(),
      type: _selectedType,
      height: height,
      width: width,
      length: length,
      weight: weight,
      numberOfAxles: _numberOfAxles,
      hasTrailer: _hasTrailer,
      trailerLength: trailerLength,
      isDefault: _isDefault,
    );

    // Validate
    final error = vehicleProvider.validateVehicle(vehicle);
    if (error != null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.danger),
      );
      return;
    }

    // Save
    if (_isEditing && _editingVehicle != null) {
      await vehicleProvider.updateVehicle(
        _editingVehicle!.copyWith(
          name: vehicle.name,
          type: vehicle.type,
          height: vehicle.height,
          width: vehicle.width,
          length: vehicle.length,
          weight: vehicle.weight,
          numberOfAxles: vehicle.numberOfAxles,
          hasTrailer: vehicle.hasTrailer,
          trailerLength: vehicle.trailerLength,
          isDefault: vehicle.isDefault,
        ),
      );
    } else {
      await vehicleProvider.addVehicle(vehicle);
    }

    if (!mounted) return;
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundDark,
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar Veículo' : 'Cadastre Seu Veículo'),
        leading: context.read<VehicleProvider>().hasVehicles
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => context.pop(),
              )
            : null,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // Subtitle
            Text(
              'Dados precisos garantem rotas seguras',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),

            const SizedBox(height: AppSpacing.xl),

            // Vehicle Name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nome do Veículo',
                hintText: 'Ex: Minha Van Sprinter',
                prefixIcon: Icon(Icons.drive_eta),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nome é obrigatório';
                }
                return null;
              },
            ),

            const SizedBox(height: AppSpacing.lg),

            // Vehicle Type
            Text(
              'Tipo de Veículo',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<VehicleType>(
              segments: const [
                ButtonSegment(
                  value: VehicleType.van,
                  label: Text('Van'),
                  icon: Icon(Icons.local_shipping),
                ),
                ButtonSegment(
                  value: VehicleType.motorhome,
                  label: Text('Motorhome'),
                  icon: Icon(Icons.rv_hookup),
                ),
                ButtonSegment(
                  value: VehicleType.trailer,
                  label: Text('Trailer'),
                  icon: Icon(Icons.airport_shuttle),
                ),
              ],
              selected: {_selectedType},
              onSelectionChanged: (Set<VehicleType> newSelection) {
                setState(() {
                  _selectedType = newSelection.first;
                });
              },
            ),

            const SizedBox(height: AppSpacing.xl),

            // Dimensions Section
            _buildSectionHeader('Dimensões'),
            const SizedBox(height: AppSpacing.md),

            // Height
            _buildDimensionField(
              controller: _heightController,
              label: 'Altura Total',
              hint: _unitSystem == UnitSystem.metric ? '2.80' : '9.19',
              unit: _unitSystem == UnitSystem.metric ? 'm' : 'ft',
              tooltip: 'Inclua antenas, ar-condicionado e bagageiro',
              icon: Icons.height,
            ),

            const SizedBox(height: AppSpacing.md),

            // Width
            _buildDimensionField(
              controller: _widthController,
              label: 'Largura',
              hint: _unitSystem == UnitSystem.metric ? '2.10' : '6.89',
              unit: _unitSystem == UnitSystem.metric ? 'm' : 'ft',
              tooltip: 'Medida com retrovisores',
              icon: Icons.width_normal,
            ),

            const SizedBox(height: AppSpacing.md),

            // Length
            _buildDimensionField(
              controller: _lengthController,
              label: 'Comprimento',
              hint: _unitSystem == UnitSystem.metric ? '6.00' : '19.69',
              unit: _unitSystem == UnitSystem.metric ? 'm' : 'ft',
              tooltip: 'Inclua engate se houver',
              icon: Icons.straighten,
            ),

            const SizedBox(height: AppSpacing.md),

            // Weight
            _buildDimensionField(
              controller: _weightController,
              label: 'Peso Total (GVWR)',
              hint: _unitSystem == UnitSystem.metric ? '3500' : '7716',
              unit: _unitSystem == UnitSystem.metric ? 'kg' : 'lbs',
              tooltip: 'Peso Bruto Total Combinado',
              icon: Icons.scale,
            ),

            const SizedBox(height: AppSpacing.xl),

            // Number of Axles
            _buildSectionHeader('Configuração'),
            const SizedBox(height: AppSpacing.md),

            Row(
              children: [
                Expanded(
                  child: Text(
                    'Número de Eixos',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _numberOfAxles > 2
                      ? () => setState(() => _numberOfAxles--)
                      : null,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cardDark,
                    borderRadius: AppRadius.small,
                  ),
                  child: Text(
                    '$_numberOfAxles',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: _numberOfAxles < 6
                      ? () => setState(() => _numberOfAxles++)
                      : null,
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.md),

            // Has Trailer
            SwitchListTile(
              title: const Text('Reboque Acoplado'),
              value: _hasTrailer,
              onChanged: (value) {
                setState(() {
                  _hasTrailer = value;
                });
              },
              contentPadding: EdgeInsets.zero,
            ),

            if (_hasTrailer) ...[
              const SizedBox(height: AppSpacing.md),
              _buildDimensionField(
                controller: _trailerLengthController,
                label: 'Comprimento do Reboque',
                hint: _unitSystem == UnitSystem.metric ? '4.00' : '13.12',
                unit: _unitSystem == UnitSystem.metric ? 'm' : 'ft',
                tooltip: 'Comprimento total do reboque',
                icon: Icons.straighten,
              ),
            ],

            const SizedBox(height: AppSpacing.md),

            // Is Default
            SwitchListTile(
              title: const Text('Marcar como veículo padrão'),
              value: _isDefault,
              onChanged: (value) {
                setState(() {
                  _isDefault = value;
                });
              },
              contentPadding: EdgeInsets.zero,
            ),

            const SizedBox(height: AppSpacing.xl),

            // Warning Box
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                border: Border.all(color: AppColors.warning),
                borderRadius: AppRadius.medium,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.warning,
                    size: 24,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'IMPORTANTE',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: AppColors.warning),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Dados incorretos do veículo podem resultar em rotas inseguras ou ilegais. Verifique todas as medidas antes de continuar.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // Save Button
            ElevatedButton(
              onPressed: _saveVehicle,
              child: Text(_isEditing ? 'Atualizar Veículo' : 'Salvar Veículo'),
            ),

            if (_isEditing) ...[
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => context.pop(),
                child: const Text('Cancelar'),
              ),
            ],

            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );
  }

  Widget _buildDimensionField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String unit,
    required String tooltip,
    required IconData icon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: unit,
        prefixIcon: Icon(icon),
        suffixIcon: Tooltip(
          message: tooltip,
          child: const Icon(Icons.info_outline, size: 20),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'Campo obrigatório';
        }
        if (double.tryParse(value) == null) {
          return 'Valor inválido';
        }
        return null;
      },
    );
  }
}
