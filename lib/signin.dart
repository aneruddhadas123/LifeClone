import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'signup.dart';
import 'dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;

  final Color _darkTextColor = const Color(0xFF1A1F36);
  final Color _subtextColor = const Color(0xFF4F566B);
  final Color _inputBgColor = const Color(0xFFF7F8FA);
  final Color _inputBorderColor = const Color(0xFFE3E8EE);
  
  final LinearGradient _buttonGradient = const LinearGradient(
    colors: [Color(0xFF7B3FE4), Color(0xFF5022D2)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );


  Future<void> _handleEmailLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter your email and password.');
      return;
    }

    setState(() => _isLoading = true);
    try {
 
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      
      _navigateToDashboard();
      
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "Authentication failed.");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateToDashboard() {
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const Dashboard()),
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 60),
              const Icon(Icons.bolt_rounded, color: Color(0xFF7B3FE4), size: 48),
              const SizedBox(height: 24),
              Text(
                'Welcome Back',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _darkTextColor,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Sign in to access your digital twin and\ncontinue your training.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: _subtextColor,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 48),
              
              _buildField(
                label: 'Email Address',
                controller: _emailController,
                hint: 'you@example.com',
                icon: Icons.mail_outline,
              ),
              const SizedBox(height: 24),
              _buildField(
                label: 'Password',
                controller: _passwordController,
                hint: '••••••••',
                icon: Icons.lock_outline,
                obscure: true,
              ),
              const SizedBox(height: 40),

              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  gradient: _buttonGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleEmailLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text(
                          'Sign In',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              
              const SizedBox(height: 32),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 14,
            color: _darkTextColor,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscure,
          style: TextStyle(color: _darkTextColor),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFFA5ACB8), size: 22),
            hintText: hint,
            hintStyle: const TextStyle(color: Color(0xFFA5ACB8)),
            filled: true,
            fillColor: _inputBgColor,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: _inputBorderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: const Color(0xFF7B3FE4), width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFooter() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('Don\'t have an account? ',
              style: TextStyle(color: _subtextColor)),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (context) => const SignupScreen())),
            child: const Text('Create Account',
                style: TextStyle(
                    color: Color(0xFF7B3FE4), fontWeight: FontWeight.bold)),
          )
        ],
      );
}