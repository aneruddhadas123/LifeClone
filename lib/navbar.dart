import 'package:aclhacks/chatbot.dart';
import 'package:aclhacks/cloneprediction.dart';
import 'package:aclhacks/dashboard.dart';
import 'package:aclhacks/game.dart';
import 'package:aclhacks/onboarding.dart' hide Dashboard;
import 'package:aclhacks/profile.dart';
import 'package:flutter/material.dart';

class CustomNavBar extends StatelessWidget {
  final int selectedIndex;

  const CustomNavBar({
    Key? key,
    required this.selectedIndex,
  }) : super(key: key);

  void _navigateToScreen(BuildContext context, int index) {
    if (index == selectedIndex) return;

 
    Widget targetScreen;
    switch (index) {
      case 0: targetScreen = const Dashboard(); break; 
      case 1: targetScreen = const ClonePredictionPage(); break; 
      case 2: targetScreen = const CloneChatPage(); break; 
      case 3: targetScreen = const AchievementsPage(); break; 
      case 4: targetScreen = const EnhancedProfilePage(); break; 
      default: return;
    }

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
  
    const Color primaryPurple = Color(0xFF7B3FE4);
    const Color deepPurple = Color(0xFF5022D2);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(50),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 25,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildNavItem(context, 0, Icons.dashboard_customize_rounded, "DASHBOARD"),
          _buildNavItem(context, 1, Icons.auto_awesome, "INSIGHTS"),
          _buildNavItem(context, 2, Icons.message, "CHAT"),
          _buildNavItem(context, 3, Icons.emoji_events, "ACHIEVE"),
          _buildNavItem(context, 4, Icons.person_rounded, "PROFILE"),
        ],
      ),
    );
  }

  Widget _buildNavItem(BuildContext context, int index, IconData icon, String label) {
    final bool isSelected = selectedIndex == index;


    const Color primaryPurple = Color(0xFF7B3FE4);
    const Color unselectedGrey = Color(0xFFA5ACB8);
    const Color darkTextColor = Color(0xFF1A1F36);

    if (index == 2) {
      return GestureDetector(
        onTap: () => _navigateToScreen(context, index),
        child: Transform.translate(
          offset: const Offset(0, -20),
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7B3FE4), Color(0xFF5022D2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: primaryPurple.withOpacity(0.3),
                  blurRadius: 15,
                  spreadRadius: 2,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.message,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
      );
    }


    return GestureDetector(
      onTap: () => _navigateToScreen(context, index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 60,
        height: 60,
        alignment: Alignment.center,
        child: isSelected
            ? Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: primaryPurple.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: primaryPurple,
                  size: 24,
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: unselectedGrey,
                    size: 22,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      color: unselectedGrey,
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}