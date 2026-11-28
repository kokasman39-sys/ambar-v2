import 'package:flutter/material.dart';
import 'screens/cover_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AmbarApp());
}

class AmbarApp extends StatelessWidget {
  const AmbarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ئامبار باشقۇرۇش',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        scaffoldBackgroundColor: const Color(0xFFF6F8F9),
      ),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        );
      },
      home: const CoverScreen(),
    );
  }
}
