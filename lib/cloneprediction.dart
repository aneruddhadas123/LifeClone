import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:aclhacks/navbar.dart';

class PredictionService {
  static final PredictionService _instance = PredictionService._internal();
  factory PredictionService() => _instance;
  PredictionService._internal();

  Map<String, dynamic>? _predictionData;
  Map<String, dynamic>? _followUpData;
  String? _selectedPath;
  DateTime? _lastFetch;

  Map<String, dynamic>? get predictionData => _predictionData;
  Map<String, dynamic>? get followUpData => _followUpData;
  String? get selectedPath => _selectedPath;

  void setSelectedPath(String? path) => _selectedPath = path;

  void reset() {
    _predictionData = null;
    _followUpData = null;
    _selectedPath = null;
    _lastFetch = null;
  }

  Future<Map<String, dynamic>> fetchPrediction(String contextData, {bool force = false}) async {
    final now = DateTime.now();
    if (_predictionData != null && !force && _lastFetch?.day == now.day) {
      return _predictionData!;
    }

    final model = FirebaseAI.googleAI().generativeModel(model: "gemini-2.5-flash-lite");

   // Prompt 
    final promptText = """
      You are a clone, a mirror of this person built from their own habits and patterns: 
      $contextData
      
      Speak as if you already know them well, because you are them. Use "you" naturally.
      
      CRITICAL INSTRUCTIONS:
      1. Look at the "Today's Tasks" in the context data. You MUST explicitly mention the specific assignment names and their scheduled times in your response.
      2. Offer two possible directions for today based on these tasks:
         - PATH A (Productive): A path where they actively tackle their assignments, stick to the times, and get things done.
         - PATH B (Less Productive): A path where they avoid the tasks, get distracted, procrastinate, or ignore the schedule.
         
      Respond ONLY with valid JSON.
      {
        "short_prediction": "2-3 casual sentences about today, referencing at least one specific task and its time.",
        "time": "e.g. 8:00 PM",
        "clone_insight": "2-3 sentences of something their clone notices about their work habits",
        "option_a": { "title": "The Productive Path", "outcomes": ["Out 1 (mention doing a task)", "Out 2", "Out 3"] },
        "option_b": { "title": "The Unproductive Path", "outcomes": ["Out 1 (mention avoiding a task)", "Out 2", "Out 3"] }
      }
    """;

    final response = await model.generateContent([Content.text(promptText)]);
    final rawJson = response.text?.replaceAll('```json', '').replaceAll('```', '').trim();
    
    if (rawJson != null) {
      _predictionData = jsonDecode(rawJson);
      _lastFetch = now;
      return _predictionData!;
    }
    throw Exception("Failed to parse prediction");
  }

  Future<Map<String, dynamic>> fetchFollowUp(String contextData, String pathTitle) async {
    final model = FirebaseAI.googleAI().generativeModel(model: "gemini-2.5-flash-lite");

    final promptText = """
      You are a clone — a mirror of this person: $contextData.
      They've chosen: "$pathTitle".
      Respond ONLY with valid JSON:
      {
        "positive_impact": "2-3 sentences on what opens up or what happens next based on their choice regarding their tasks",
        "clone_notice": "One short sentence the clone sees"
      }
    """;

    final response = await model.generateContent([Content.text(promptText)]);
    final rawJson = response.text?.replaceAll('```json', '').replaceAll('```', '').trim();

    if (rawJson != null) {
      _followUpData = jsonDecode(rawJson);
      return _followUpData!;
    }
    throw Exception("Failed to parse follow-up");
  }
}

class ClonePredictionPage extends StatefulWidget {
  const ClonePredictionPage({super.key});

  @override
  State<ClonePredictionPage> createState() => _ClonePredictionPageState();
}

class _ClonePredictionPageState extends State<ClonePredictionPage>
    with AutomaticKeepAliveClientMixin {
  
  final PredictionService _service = PredictionService();
  
  bool _isGenerating = false;
  bool _isLoadingFollowUp = false;
  bool _isLoadingAvatar = true;
  
  Map<String, dynamic>? _predictionData;
  Map<String, dynamic>? _followUpData;
  String? _selectedPath;
  
  String _contextData = "";
  int _loopCount = 0;
  String? _avatarUrl;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
    

    _predictionData = _service.predictionData;
    _followUpData = _service.followUpData;
    _selectedPath = _service.selectedPath;

    if (_predictionData == null) {
      _generatePredictions();
    } else {
      _isGenerating = false;
    }
  }

  Future<void> _loadAvatar() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoadingAvatar = false);
      return;
    }

    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('avatars')
          .child(user.uid)
          .child('ai_avatar.jpg');

      final url = await ref.getDownloadURL();
      if (mounted) setState(() => _avatarUrl = url);
    } catch (_) {
      if (user.photoURL != null && mounted) {
        setState(() => _avatarUrl = user.photoURL);
      }
    } finally {
      if (mounted) setState(() => _isLoadingAvatar = false);
    }
  }

  Future<void> _generatePredictions({bool force = false}) async {
    setState(() {
      _isGenerating = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      String onboardingString = "User likes to work late but gets tired.";
      String tasksString = "No specific tasks scheduled for today.";

      if (user != null) {
      // Database managment
        final onboardingRef = FirebaseDatabase.instance.ref('users/${user.uid}/onboarding');
        final onboardingSnap = await onboardingRef.get();
        if (onboardingSnap.exists) {
          final data = onboardingSnap.value as Map<dynamic, dynamic>;
          onboardingString = data.entries.map((e) => "${e.key}: ${e.value}").join(", ");
        }

        final tasksRef = FirebaseDatabase.instance.ref('users/${user.uid}/tasks');
        final tasksSnap = await tasksRef.get();
        if (tasksSnap.exists) {
          final tasksData = tasksSnap.value as Map<dynamic, dynamic>;
          List<String> taskList = [];
          
          tasksData.forEach((key, value) {
            final title = value['title'] ?? 'Untitled Task';
            final time = value['time'] ?? 'No time specified';
            final done = value['done'] == true;
            
     
            if (!done) {
              taskList.add("- $title (Scheduled for: $time)");
            }
          });

          if (taskList.isNotEmpty) {
            tasksString = "Today's Tasks to complete:\n${taskList.join('\n')}";
          }
        }
      }


      _contextData = "Habits: $onboardingString\n\n$tasksString";

      final data = await _service.fetchPrediction(_contextData, force: force);
      if (mounted) {
        setState(() {
          _predictionData = data;
          _followUpData = _service.followUpData;
          _selectedPath = _service.selectedPath;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Something went wrong. Try again.")),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _onPathSelected(String path) async {
    setState(() {
      _selectedPath = path;
      _isLoadingFollowUp = true;
      _service.setSelectedPath(path);
    });

    try {
      final chosenTitle = path == 'a'
          ? (_predictionData!['option_a']?['title'] as String? ?? '')
          : (_predictionData!['option_b']?['title'] as String? ?? '');

      final data = await _service.fetchFollowUp(_contextData, chosenTitle);
      
      if (mounted) {
        setState(() {
          _followUpData = data;
          _loopCount++;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't load what your clone sees.")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingFollowUp = false);
    }
  }

  void _resetLoop() {
    _service.setSelectedPath(null);
    setState(() {
      _selectedPath = null;
      _followUpData = null;
    });
  }

  void _restartFull() {
    _service.reset();
    setState(() {
      _predictionData = null;
      _selectedPath = null;
      _followUpData = null;
    });
    _generatePredictions(force: true);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    const Color brandPurple = Color(0xFF7B3FE4);
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'You';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      bottomNavigationBar: const CustomNavBar(selectedIndex: 1),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 10,
      ),
      body: _isGenerating || _predictionData == null
          ? const Center(child: CircularProgressIndicator(color: brandPurple))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCloneHeader(displayName, brandPurple),
                  const SizedBox(height: 24),
                  _cardLabel("HOW TODAY PROBABLY GOES"),
                  _buildSimpleCard(
                    title: _predictionData!['short_prediction'] as String? ?? '',
                    subtitle: "Something shifts around ${_predictionData!['time'] as String? ?? ''}",
                    icon: Icons.bolt_rounded,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  _cardLabel("WHAT YOUR CLONE NOTICES"),
                  _buildSimpleCard(
                    title: (_predictionData!['clone_insight'] ?? _predictionData!['clone_tip'] ?? '') as String,
                    subtitle: "Recognised from your patterns",
                    icon: Icons.person_outline_rounded,
                    color: const Color(0xFFF3E8FF),
                    accent: brandPurple,
                  ),
                  const SizedBox(height: 32),

                  if (_selectedPath == null) ...[
                    const Text("Two directions today:", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 16),
                    _buildPath(
                      data: (_predictionData!['option_a'] as Map<dynamic, dynamic>?)?.cast<String, dynamic>() ?? {},
                      label: "PATH A", color: brandPurple, isMain: true, onSelect: () => _onPathSelected('a'),
                    ),
                    const SizedBox(height: 12),
                    _buildPath(
                      data: (_predictionData!['option_b'] as Map<dynamic, dynamic>?)?.cast<String, dynamic>() ?? {},
                      label: "PATH B", color: Colors.grey.shade600, isMain: false, onSelect: () => _onPathSelected('b'),
                    ),
                    const SizedBox(height: 24),
       
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _restartFull,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text("REDO GENERATION", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 0.5)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: brandPurple,
                          side: BorderSide(color: brandPurple.withOpacity(0.3), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ] else ...[
                    _buildFollowUpSection(brandPurple),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildCloneHeader(String displayName, Color brandPurple) {
    return Center(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildAvatar(url: _avatarUrl, isLoading: _isLoadingAvatar, label: "YOU", brandPurple: brandPurple, isClone: false),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Icon(Icons.compare_arrows_rounded, color: brandPurple.withOpacity(0.5), size: 28),
                    const SizedBox(height: 4),
                  ],
                ),
              ),
              _buildAvatar(url: _avatarUrl, isLoading: _isLoadingAvatar, label: "CLONE", brandPurple: brandPurple, isClone: true),
            ],
          ),
          const SizedBox(height: 14),
          const Text('Your Clone', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
          const SizedBox(height: 4),
          Text('A mirror of your patterns', style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildAvatar({required String? url, required bool isLoading, required String label, required Color brandPurple, required bool isClone}) {
    return Column(
      children: [
        Stack(
          children: [
            if (isClone)
              Container(width: 76, height: 76, decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [brandPurple.withOpacity(0.3), brandPurple.withOpacity(0.0)]))),
            Container(
              width: 72, height: 72, margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: isClone ? brandPurple.withOpacity(0.6) : Colors.grey.shade300, width: 2.5), color: const Color(0xFFF3E8FF)),
              child: ClipOval(
                child: isLoading
                    ? Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: brandPurple, strokeWidth: 2)))
                    : url != null
                        ? ColorFiltered(
                            colorFilter: isClone
                                ? const ColorFilter.matrix([0.85, 0, 0, 0, 20, 0, 0.75, 0, 0, 10, 0, 0, 1, 0, 30, 0, 0, 0, 1, 0])
                                : const ColorFilter.matrix([1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]),
                            child: Image.network(url, fit: BoxFit.cover, width: 72, height: 72, errorBuilder: (_, __, ___) => _placeholderIcon(brandPurple)),
                          )
                        : _placeholderIcon(brandPurple),
              ),
            ),
            if (isClone)
              Positioned(bottom: 2, right: 2, child: Container(width: 20, height: 20, decoration: BoxDecoration(color: brandPurple, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)), child: const Icon(Icons.auto_awesome_rounded, size: 10, color: Colors.white))),
          ],
        ),
        const SizedBox(height: 6),
        Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: isClone ? brandPurple : Colors.grey.shade500)),
      ],
    );
  }

  Widget _placeholderIcon(Color brandPurple) => Center(child: Icon(Icons.person_rounded, color: brandPurple, size: 36));

  Widget _buildFollowUpSection(Color brandPurple) {
    final isPathA = _selectedPath == 'a';
    final pathColor = isPathA ? brandPurple : Colors.grey.shade600;
    final chosenTitle = isPathA
        ? (_predictionData!['option_a']?['title'] as String? ?? '')
        : (_predictionData!['option_b']?['title'] as String? ?? '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: pathColor.withOpacity(0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: pathColor.withOpacity(0.2))),
          child: Row(children: [Icon(Icons.route_rounded, color: pathColor, size: 18), const SizedBox(width: 8), Expanded(child: Text(chosenTitle, style: TextStyle(color: pathColor, fontWeight: FontWeight.w700, fontSize: 13)))]),
        ),
        const SizedBox(height: 20),
        _cardLabel("WHAT OPENS UP"),
        if (_isLoadingFollowUp)
          Container(height: 120, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)), child: const Center(child: CircularProgressIndicator(color: Color(0xFF7B3FE4))))
        else if (_followUpData != null) ...[
          _buildSimpleCard(title: (_followUpData!['positive_impact'] ?? '') as String, subtitle: "What this path feels like for you", icon: Icons.wb_sunny_outlined, color: Colors.white, accent: pathColor),
          const SizedBox(height: 16),
          _cardLabel("YOUR CLONE SEES"),
          _buildSimpleCard(title: (_followUpData!['clone_notice'] ?? '') as String, subtitle: "A small thing worth noticing", icon: Icons.visibility_outlined, color: const Color(0xFFF3E8FF), accent: brandPurple),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(child: OutlinedButton.icon(onPressed: _resetLoop, icon: const Icon(Icons.swap_horiz_rounded, size: 16), label: const Text("SEE OTHER PATH", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)), style: OutlinedButton.styleFrom(foregroundColor: pathColor, side: BorderSide(color: pathColor.withOpacity(0.4)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 14)))),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton.icon(onPressed: _restartFull, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text("NEW DAY", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)), style: ElevatedButton.styleFrom(backgroundColor: brandPurple, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 14)))),
            ],
          ),
        ],
      ],
    );
  }

  Widget _cardLabel(String text) => Padding(padding: const EdgeInsets.only(left: 4, bottom: 6), child: Text(text, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Colors.grey, letterSpacing: 1)));

  Widget _buildSimpleCard({required String title, required String subtitle, required IconData icon, required Color color, Color accent = Colors.black}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20), border: Border.all(color: accent.withOpacity(0.05))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, color: accent, size: 24)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.4)), const SizedBox(height: 4), Text(subtitle, style: TextStyle(color: Colors.grey.shade500, fontSize: 11))]))]),
    );
  }

  Widget _buildPath({required Map<String, dynamic> data, required String label, required Color color, required bool isMain, required VoidCallback onSelect}) {
    final title = data['title'] as String? ?? '';
    final outcomes = (data['outcomes'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: isMain ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(24), border: Border.all(color: isMain ? color.withOpacity(0.2) : Colors.grey.shade300)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 10)), const Spacer(), Icon(Icons.radio_button_unchecked_rounded, size: 16, color: color)]),
        const SizedBox(height: 4),
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ...List.generate(outcomes.length, (i) => Padding(padding: const EdgeInsets.only(bottom: 4), child: Text("• ${outcomes[i]}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)))),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, height: 44, child: ElevatedButton(onPressed: onSelect, style: ElevatedButton.styleFrom(backgroundColor: isMain ? color : Colors.white, foregroundColor: isMain ? Colors.white : color, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: isMain ? BorderSide.none : BorderSide(color: color.withOpacity(0.5)))), child: const Text('THIS ONE', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12)))),
      ]),
    );
  }
}