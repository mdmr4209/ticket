import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stageseat/di/injection_container.dart';
import 'package:stageseat/presentation/feature/app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  InjectionContainer.init();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFFF8F9FB),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const StageSeatApp());
}
