import 'package:flutter/material.dart';
import 'package:gallery/pages/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Simple Gallery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home:  HomePage(),
    );
  }
}
