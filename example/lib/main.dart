import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad_example/screen/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Secure Scramble Keypad',
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}
