import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stageseat/app/app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
