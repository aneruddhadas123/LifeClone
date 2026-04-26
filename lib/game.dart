import 'package:aclhacks/navbar.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';


class StreakRepository {
  static const _key = 'streak_dates';

  static DateTime _normalise(DateTime d) => DateTime(d.year, d.month, d.day);

  static Future<Set<DateTime>> loadDates() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key) ?? '';
    if (raw.isEmpty) return {};
    return raw
        .split(',')
        .where((s) => s.isNotEmpty)
        .map((s) => _normalise(DateTime.parse(s)))
        .toSet();
  }

  static Future<void> saveDates(Set<DateTime> dates) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded =
        dates.map((d) => d.toIso8601String().split('T').first).join(',');
    await prefs.setString(_key, encoded);
  }

  static Future<Set<DateTime>> markTodayComplete() async {
    final dates = await loadDates();
    dates.add(_normalise(DateTime.now()));
    await saveDates(dates);
    return dates;
  }


  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

class StreakData {
  final Set<DateTime> completedDates;

  const StreakData({required this.completedDates});

  static DateTime _normalise(DateTime d) => DateTime(d.year, d.month, d.day);

  bool get completedToday =>
      completedDates.contains(_normalise(DateTime.now()));


  int get currentStreak {
    int streak = 0;
    DateTime cursor = _normalise(DateTime.now());
    if (!completedDates.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    while (completedDates.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }


  int get longestStreak {
    if (completedDates.isEmpty) return 0;
    final sorted = completedDates.toList()..sort();
    int best = 1, current = 1;
    for (int i = 1; i < sorted.length; i++) {
      final diff = sorted[i].difference(sorted[i - 1]).inDays;
      if (diff == 1) {
        current++;
        if (current > best) best = current;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return best;
  }

 
  List<bool> get weekCompletion {
    final today = _normalise(DateTime.now());
    return List.generate(
      7,
      (i) => completedDates.contains(today.subtract(Duration(days: 6 - i))),
    );
  }

  
  List<String> get weekLabels {
    const abbr = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final today = DateTime.now();
    return List.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      return abbr[day.weekday - 1];
    });
  }


  int get totalDaysCompleted => completedDates.length;
}


class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: const CustomNavBar(selectedIndex: 3,),
      backgroundColor:const Color.fromRGBO(246, 245, 242, 1),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Achievements',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Celebrate your growth and milestones.',
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF8A8FAB),
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 24),
              const StreakCard(),
              const SizedBox(height: 24),
              const Text(
                'Your Badges',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A2E),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 14),
              const BadgesGrid(),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class StreakCard extends StatefulWidget {
  const StreakCard({super.key});

  @override
  State<StreakCard> createState() => _StreakCardState();
}

class _StreakCardState extends State<StreakCard> {
  StreakData? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStreak();
  }

  Future<void> _loadStreak() async {
    final dates = await StreakRepository.loadDates();
    if (mounted) {
      setState(() {
        _data = StreakData(completedDates: dates);
        _loading = false;
      });
    }
  }

  Future<void> markTodayComplete() async {
    final dates = await StreakRepository.markTodayComplete();
    if (mounted) {
      setState(() => _data = StreakData(completedDates: dates));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const _StreakCardShimmer();

    final data = _data!;
    final streak = data.currentStreak;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6C63FF).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
       
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF8C42), Color(0xFFFF5733)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.local_fire_department_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Daily Streaks',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                ],
              ),
             
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: streak > 0
                      ? const Color(0xFFEEEBFF)
                      : const Color(0xFFF0F2FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      streak > 0
                          ? Icons.bolt_rounded
                          : Icons.bolt_outlined,
                      size: 14,
                      color: streak > 0
                          ? const Color(0xFF6C63FF)
                          : const Color(0xFFB0B5CC),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _streakLabel(streak),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: streak > 0
                            ? const Color(0xFF6C63FF)
                            : const Color(0xFFB0B5CC),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),


          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (i) {
              return _DayDot(
                day: data.weekLabels[i],
                isCompleted: data.weekCompletion[i],
                isToday: i == 6, 
              );
            }),
          ),

          const SizedBox(height: 20),

    
          Row(
            children: [
              _StatChip(
                icon: Icons.local_fire_department_rounded,
                iconColor: const Color(0xFFFF5733),
                label: 'Current',
                value: '$streak ${streak == 1 ? 'day' : 'days'}',
              ),
              const SizedBox(width: 10),
              _StatChip(
                icon: Icons.emoji_events_rounded,
                iconColor: const Color(0xFFFFB347),
                label: 'Best',
                value:
                    '${data.longestStreak} ${data.longestStreak == 1 ? 'day' : 'days'}',
              ),
              const SizedBox(width: 10),
              _StatChip(
                icon: Icons.calendar_today_rounded,
                iconColor: const Color(0xFF6C63FF),
                label: 'Total',
                value:
                    '${data.totalDaysCompleted} ${data.totalDaysCompleted == 1 ? 'day' : 'days'}',
              ),
            ],
          ),


          if (!data.completedToday) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  vertical: 10, horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: const Color(0xFFFFDDB5), width: 1),
              ),
              child: const Row(
                children: [
                  Text('', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Complete a session today to keep your streak alive!',
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFFB45309),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  vertical: 10, horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border:
                    Border.all(color: const Color(0xFFBBF7D0), width: 1),
              ),
              child: const Row(
                children: [
                  Text('✅', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "You're done for today — great work!",
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF15803D),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _streakLabel(int streak) {
    if (streak == 0) return 'No Streak Yet';
    if (streak == 1) return '1 Day Strong';
    return '$streak Days Strong';
  }
}


class _StatChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _StatChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding:
            const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8FF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A2E),
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF8A8FAB),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreakCardShimmer extends StatelessWidget {
  const _StreakCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Color(0xFF6C63FF),
        ),
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  final String day;
  final bool isCompleted;
  final bool isToday;

  const _DayDot({
    required this.day,
    required this.isCompleted,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          day,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isCompleted || isToday
                ? const Color(0xFF6C63FF)
                : const Color(0xFFB0B5CC),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color:
                isCompleted ? const Color(0xFF6C63FF) : const Color(0xFFF0F2FF),
            borderRadius: BorderRadius.circular(12),
            border: isToday && !isCompleted
                ? Border.all(color: const Color(0xFF6C63FF), width: 2)
                : !isCompleted
                    ? Border.all(
                        color: const Color(0xFFDDE0F0), width: 1.5)
                    : null,
          ),
          child: isCompleted
              ? const Icon(Icons.check_rounded,
                  color: Colors.white, size: 20)
              : isToday
                  ? const Icon(Icons.circle,
                      color: Color(0xFF6C63FF), size: 8)
                  : Center(
                      child: Text(
                        day,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFB0B5CC),
                        ),
                      ),
                    ),
        ),
      ],
    );
  }
}

class BadgesGrid extends StatelessWidget {
  const BadgesGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final badges = [
      _BadgeData(label: '7 Day Focus', icon: Icons.emoji_events_rounded),
      _BadgeData(label: 'Early Bird', icon: Icons.auto_awesome_rounded),
      _BadgeData(label: 'Eco-Mode', icon: Icons.eco_rounded),
      _BadgeData(label: 'Social Butterfly', icon: Icons.people_rounded),
      _BadgeData(label: 'Memory Pro', icon: Icons.psychology_rounded),
      _BadgeData(label: 'Night Owl', icon: Icons.nightlight_round),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 16,
      childAspectRatio: 0.85,
      children: badges.map((b) => _BadgeTile(data: b)).toList(),
    );
  }
}

class _BadgeData {
  final String label;
  final IconData icon;
  const _BadgeData({required this.label, required this.icon});
}

class _BadgeTile extends StatelessWidget {
  final _BadgeData data;
  const _BadgeTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: const Color(0xFFE8EAF2),
            borderRadius: BorderRadius.circular(22),
          ),
          child: const Icon(
            Icons.lock_rounded,
            color: Color(0xFFB0B5CC),
            size: 28,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          data.label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFFB0B5CC),
            height: 1.2,
          ),
        ),
      ],
    );
  }
}