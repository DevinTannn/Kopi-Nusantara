import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kopi_nusantara/providers/auth_provider.dart';
import 'package:kopi_nusantara/screens/detail_screen.dart';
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4A2B18)),
        scaffoldBackgroundColor: const Color(0xFFF9F6F0),
        useMaterial3: true,
      ),
      
      // Ini kalo mau akses detail screen langsung dari main.dart, bisa dihapus kalo udah lengkap
      home: DetailScreen(coffee: coffeeList[0]),

      // Di uncomment kalo udah lengkap be
      
      // home: Consumer<AuthProvider>(
      //   builder: (context, authProvider, _) {
      //     return authProvider.isAuthenticated
      //         ? const HomeScreen()
      //         : const LoginScreen();
      //   },
      // ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(), // Karena HomeScreen belum dibuat
      },
    );
  }
}