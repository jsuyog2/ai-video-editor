import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'screens/studio_screen.dart';
import 'theme/design_tokens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const FrameFlowApp());
}

class FrameFlowApp extends StatelessWidget {
  const FrameFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FrameFlow AI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const StudioScreen(),
    );
  }
}
