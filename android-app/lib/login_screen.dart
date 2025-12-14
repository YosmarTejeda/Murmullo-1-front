import 'package:flutter/material.dart';
import 'auth_service.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthService _authService = AuthService();
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: Container(
          height: screenHeight,
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.white, Colors.greenAccent],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Logo grande centrado con margen de seguridad
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Image.asset(
                      'assets/4cc4203b-4416-44df-80b1-d415b5300293.png',
                      width: screenWidth * 0.8,
                      height: screenHeight * 0.35,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Texto descriptivo
                  const Text(
                    "Murmullo es una aplicación que permite evaluar la geo-habitabilidad del entorno en función del nivel de ruido ambiental. Para ello, se deben seguir los siguientes pasos:",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "• Iniciar sesión e iniciar grabación\n"
                        "• Grabar el ruido del entorno durante 30 segundos\n"
                        "• Seleccionar las casillas que describan tu entorno\n"
                        "• Indicar si se presenta un evento inoportuno (opcional)\n"
                        "• Enviar",
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontSize: 13.8,
                      height: 1.5,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "Con los datos recolectados, se podrá analizar y visualizar la geo-habitabilidad del entorno en el futuro.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.8,
                      color: Colors.black54,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 40),

                  // Botón de login con Google
                  ElevatedButton.icon(
                    onPressed: () async {
                      try {
                        final userCredential = await _authService.signInWithGoogle();
                        if (userCredential != null) {
                          Navigator.pushReplacementNamed(context, '/map');
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Inicio cancelado')),
                          );
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    },
                    icon: const Icon(Icons.login),
                    label: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14.0),
                      child: Text(
                        "Ingresar con Google",
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 60),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
