import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const TomasickApp());
}

/// Root widget for the tomasick application.
class TomasickApp extends StatelessWidget {
  const TomasickApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'tomasick',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8CC63F)),
      ),
      home: const Scaffold(body: Center(child: Text('tomasick'))),
    );
  }
}
