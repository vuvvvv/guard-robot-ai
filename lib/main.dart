import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'models/robot_state.dart';
import 'services/robot_service.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarBrightness: Brightness.dark,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const SpiderRobotApp());
}

class SpiderRobotApp extends StatelessWidget {
  const SpiderRobotApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => RobotState(),
      child: Builder(builder: (ctx) {
        final state = ctx.read<RobotState>();
        return Provider(
          create: (_) {
            final service = RobotService(state);
            service.connect();
            return service;
          },
          dispose: (_, service) => service.dispose(),
          child: MaterialApp(
            title: 'الراصد الذكي',
            theme: buildTheme(),
            debugShowCheckedModeBanner: false,
            home: const HomeScreen(),
          ),
        );
      }),
    );
  }
}
