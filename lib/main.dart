import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kopi_nusantara/providers/auth_provider.dart';
import 'package:kopi_nusantara/providers/coffee_provider.dart';
import 'package:kopi_nusantara/screens/explore_screen.dart';
import 'package:kopi_nusantara/screens/favorite_screen.dart';
import 'package:kopi_nusantara/screens/home_screen.dart';
import 'package:kopi_nusantara/screens/login_screen.dart';
import 'package:kopi_nusantara/screens/main_screen.dart';
import 'package:kopi_nusantara/screens/note_screen.dart';
import 'package:kopi_nusantara/screens/profile_screen.dart';
import 'package:kopi_nusantara/screens/register_screen.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => CoffeeProvider()),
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
      home: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          final hasAccess = authProvider.isAuthenticated || authProvider.isGuest;
          return hasAccess ? const MainScreen() : const LoginScreen();
        },
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/main': (context) => const MainScreen(),
        '/home': (context) => const HomeScreen(),
        '/explore': (context) => const ExploreScreen(),
        '/favorites': (context) => const FavoriteScreen(),
        '/notes': (context) => const NoteScreen(),
        '/profile': (context) => const ProfileScreen(),
      },
    );
  }
}