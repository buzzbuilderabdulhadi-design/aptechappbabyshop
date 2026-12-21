import "package:flutter/material.dart";
import "../../services/auth_service.dart";
import "../../widgets/common_widgets.dart";
import "../home/main_shell.dart";
import "login_screen.dart";

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    return StreamBuilder(
      stream: auth.authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: LoadingView(message: "Loading BabyShopHub..."));
        }
        if (snapshot.hasData) {
          return const MainShell();
        }
        return const LoginScreen();
      },
    );
  }
}
