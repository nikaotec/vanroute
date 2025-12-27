import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'core/theme/app_theme.dart';
import 'core/models/vehicle.dart';
import 'features/offline/models/downloaded_map.dart';
import 'core/providers/vehicle_provider.dart';
import 'core/providers/settings_provider.dart';
import 'core/router/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();

  // Register Hive Adapters
  Hive.registerAdapter(VehicleAdapter());
  Hive.registerAdapter(VehicleTypeAdapter());
  Hive.registerAdapter(DownloadedMapAdapter());

  runApp(const VanRouteApp());
}

class VanRouteApp extends StatelessWidget {
  const VanRouteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()..initialize()),
        ChangeNotifierProvider(create: (_) => VehicleProvider()..initialize()),
      ],
      child: Consumer2<SettingsProvider, VehicleProvider>(
        builder: (context, settingsProvider, vehicleProvider, child) {
          final appRouter = AppRouter(
            settingsProvider: settingsProvider,
            vehicleProvider: vehicleProvider,
          );

          return MaterialApp.router(
            title: 'VanRoute',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.darkTheme,
            routerConfig: appRouter.router,
          );
        },
      ),
    );
  }
}

// Hive Type Adapters
class VehicleAdapter extends TypeAdapter<Vehicle> {
  @override
  final int typeId = 0;

  @override
  Vehicle read(BinaryReader reader) {
    return Vehicle(
      id: reader.readString(),
      name: reader.readString(),
      type: VehicleType.values[reader.readInt()],
      height: reader.readDouble(),
      width: reader.readDouble(),
      length: reader.readDouble(),
      weight: reader.readDouble(),
      numberOfAxles: reader.readInt(),
      hasTrailer: reader.readBool(),
      trailerLength: reader.readBool() ? reader.readDouble() : null,
      isDefault: reader.readBool(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
    );
  }

  @override
  void write(BinaryWriter writer, Vehicle obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeInt(obj.type.index);
    writer.writeDouble(obj.height);
    writer.writeDouble(obj.width);
    writer.writeDouble(obj.length);
    writer.writeDouble(obj.weight);
    writer.writeInt(obj.numberOfAxles);
    writer.writeBool(obj.hasTrailer);
    writer.writeBool(obj.trailerLength != null);
    if (obj.trailerLength != null) {
      writer.writeDouble(obj.trailerLength!);
    }
    writer.writeBool(obj.isDefault);
    writer.writeInt(obj.createdAt.millisecondsSinceEpoch);
    writer.writeInt(obj.updatedAt.millisecondsSinceEpoch);
  }
}

class VehicleTypeAdapter extends TypeAdapter<VehicleType> {
  @override
  final int typeId = 1;

  @override
  VehicleType read(BinaryReader reader) {
    return VehicleType.values[reader.readInt()];
  }

  @override
  void write(BinaryWriter writer, VehicleType obj) {
    writer.writeInt(obj.index);
  }
}
