import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kopi_nusantara/providers/auth_provider.dart';
import 'package:kopi_nusantara/screens/detail_screen.dart';
import 'package:kopi_nusantara/screens/favorite_screen.dart';
import 'package:kopi_nusantara/screens/home_screen.dart';
import 'package:kopi_nusantara/screens/login_screen.dart';
import 'package:kopi_nusantara/screens/register_screen.dart';
import 'package:kopi_nusantara/data/coffe_data.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kopi Nusantara',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.brown),
        useMaterial3: true,
      ),
      home: const RegisterScreen(), // Atau ganti ke const RegisterScreen() jika ingin langsung buka halaman daftar
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(),
      },
    );
  }
}