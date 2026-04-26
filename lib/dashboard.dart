import 'dart:convert';
import 'package:aclhacks/navbar.dart';
import 'package:flutter/material.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';

class InsightService {
  static final InsightService _instance = InsightService._internal();
  factory InsightService() => _instance;
  InsightService._internal();

  String? _cachedInsight;
  DateTime? _lastFetch;

  String? get cachedInsight => _cachedInsight;

  Future<String> fetchInsight(String contextData, {bool force = false}) async {
    final now = DateTime.now();
    
    if (_cachedInsight != null && !force && _lastFetch?.day == now.day) {
      return _cachedInsight!;
    }

    try {
      final model = FirebaseAI.googleAI().generativeModel(model: "gemini-2.5-flash-lite");

      final prompt = """
You are a personal clone — built from this person's habits: $contextData.
Give ONE ultra-short insight (max 20 words) that feels like something only they would recognise about themselves.
Be warm, specific, and surprising — not generic.
Respond ONLY with a plain string. No JSON, no quotes, no punctuation at the end.
""";

      final response = await model.generateContent([Content.text(prompt)]);
      _cachedInsight = response.text?.trim() ?? "You're building something great.";
      _lastFetch = now;
      return _cachedInsight!;
    } catch (_) {
      return _cachedInsight ?? "You do your best thinking right before you give up";
    }
  }
}


class Task {
  final String id;
  String title;
  bool done;
  final DateTime createdAt;
  final String time; 

  Task({
    required this.id,
    required this.title,
    this.done = false,
    required this.createdAt,
    required this.time,
  });

  Map<String, dynamic> toMap() => {
        'title': title,
        'done': done,
        'createdAt': createdAt.toIso8601String(),
        'time': time,
      };

  factory Task.fromMap(String id, Map<dynamic, dynamic> map) => Task(
        id: id,
        title: map['title'] as String? ?? '',
        done: map['done'] as bool? ?? false,
        createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
            DateTime.now(),
        time: map['time'] as String? ?? '',
      );
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {

  static const Color _ink = Color(0xFF0E0E12);
  static const Color _surface = Color(0xFFF6F5F2);
  static const Color _card = Colors.white;
  static const Color _accent = Color(0xFF5B4EE8);
  static const Color _accentSoft = Color(0xFFEEECFD);
  static const Color _muted = Color(0xFF9A99A6);

  final InsightService _service = InsightService();
  String? _avatarUrl;
  bool _isLoadingAvatar = true;

  String? _cloneInsight;
  bool _isLoadingInsight = true;

  List<Task> _tasks = [];
  bool _isLoadingTasks = true;

  final TextEditingController _taskCtrl = TextEditingController();
  String? _uid;

  TimeOfDay? _selectedTime;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid;
    _loadAvatar();
    _loadInsight();
    _listenTasks();
  }

  @override
  void dispose() {
    _taskCtrl.dispose();
    super.dispose();
  }



  Future<void> _loadAvatar() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _isLoadingAvatar = false);
      return;
    }
    try {
      final url = await FirebaseStorage.instance
          .ref('avatars/${user.uid}/ai_avatar.jpg')
          .getDownloadURL();
      if (mounted) setState(() => _avatarUrl = url);
    } catch (_) {
      if (user.photoURL != null && mounted) {
        setState(() => _avatarUrl = user.photoURL);
      }
    } finally {
      if (mounted) setState(() => _isLoadingAvatar = false);
    }
  }

  Future<void> _loadInsight({bool force = false}) async {
    if (_service.cachedInsight != null && !force) {
      setState(() {
        _cloneInsight = _service.cachedInsight;
        _isLoadingInsight = false;
      });
      return;
    }
    setState(() => _isLoadingInsight = true);
    try {
      String contextData = "User is ambitious but often overwhelmed.";
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final snap = await FirebaseDatabase.instance.ref('users/${user.uid}/onboarding').get();
        if (snap.exists) {
          final data = snap.value as Map<dynamic, dynamic>;
          contextData = data.entries.map((e) => "${e.key}: ${e.value}").join(", ");
        }
      }
      final text = await _service.fetchInsight(contextData, force: force);
      if (mounted) setState(() => _cloneInsight = text);
    } finally {
      if (mounted) setState(() => _isLoadingInsight = false);
    }
  }

  void _listenTasks() {
    if (_uid == null) return;
    FirebaseDatabase.instance.ref('users/$_uid/tasks').onValue.listen((event) {
      if (!mounted) return;
      final raw = event.snapshot.value;
      if (raw == null) {
        setState(() { _tasks = []; _isLoadingTasks = false; });
        return;
      }
      final map = raw as Map<dynamic, dynamic>;
      final list = map.entries.map((e) => Task.fromMap(e.key, e.value)).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      setState(() { _tasks = list; _isLoadingTasks = false; });
    });
  }


  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: _accent)),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _addTask(String title) async {
    if (_uid == null || title.trim().isEmpty) return;

    final now = DateTime.now();
    final hourRaw = _selectedTime?.hour ?? now.hour;
    final minuteRaw = _selectedTime?.minute ?? now.minute;
    final period = hourRaw >= 12 ? "PM" : "AM";
    final hour = hourRaw > 12 ? hourRaw - 12 : (hourRaw == 0 ? 12 : hourRaw);
    final timeString = "$hour:${minuteRaw.toString().padLeft(2, '0')} $period";

    final ref = FirebaseDatabase.instance.ref('users/$_uid/tasks').push();
    final task = Task(
      id: ref.key!,
      title: title.trim(),
      createdAt: now,
      time: timeString,
    );
    await ref.set(task.toMap());
    _taskCtrl.clear();
    setState(() => _selectedTime = null);
  }

  Future<void> _updateTaskTitle(String taskId, String newTitle) async {
    if (_uid == null || newTitle.trim().isEmpty) return;
    await FirebaseDatabase.instance.ref('users/$_uid/tasks/$taskId/title').set(newTitle.trim());
  }

  Future<void> _clearCompletedTasks() async {
    if (_uid == null) return;
    final completed = _tasks.where((t) => t.done).toList();
    for (var task in completed) { await _deleteTask(task); }
  }

  Future<void> _toggleTask(Task task) async {
    if (_uid == null) return;
    await FirebaseDatabase.instance.ref('users/$_uid/tasks/${task.id}/done').set(!task.done);
  }

  Future<void> _deleteTask(Task task) async {
    if (_uid == null) return;
    await FirebaseDatabase.instance.ref('users/$_uid/tasks/${task.id}').remove();
  }


  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = now.hour < 12 ? 'Good morning' : now.hour < 17 ? 'Good afternoon' : 'Good evening';
    final doneTasks = _tasks.where((t) => t.done).length;
    final totalTasks = _tasks.length;
    final progress = totalTasks == 0 ? 0.0 : doneTasks / totalTasks;

    return Scaffold(
      backgroundColor: const Color.fromRGBO(246, 245, 242, 1),
      bottomNavigationBar: const CustomNavBar(selectedIndex: 0),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(greeting, style: const TextStyle(fontSize: 13, color: _muted, fontWeight: FontWeight.w600, letterSpacing: 0.3)),
                        ],
                      ),
                    ),
                    _buildAvatarChip(),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: _buildInsightCard())),
            if (totalTasks > 0) SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(24, 20, 24, 0), child: _buildProgressBar(progress))),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    const Text("Today's Tasks", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink, letterSpacing: -0.3)),
                    const Spacer(),
                    if (doneTasks > 0)
                      TextButton(
                        onPressed: _clearCompletedTasks,
                        child: const Text("Clear Done", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _muted)),
                      ),
                    if (totalTasks > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: doneTasks == totalTasks ? const Color(0xFFDCFCE7) : _accentSoft, borderRadius: BorderRadius.circular(20)),
                        child: Text("$doneTasks/$totalTasks", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: doneTasks == totalTasks ? const Color(0xFF16A34A) : _accent)),
                      ),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: _buildAddTaskInput())),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            if (_isLoadingTasks)
              const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.only(top: 32), child: Center(child: CircularProgressIndicator(color: _accent))))
            else if (_tasks.isEmpty)
              SliverToBoxAdapter(child: _buildEmptyTasks())
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final undone = _tasks.where((t) => !t.done).toList();
                      final done = _tasks.where((t) => t.done).toList();
                      final all = [...undone, ...done];
                      if (index >= all.length) return null;
                      final task = all[index];
                      final isFirstDone = done.isNotEmpty && task.id == done.first.id;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isFirstDone && undone.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const Padding(padding: EdgeInsets.only(left: 4, bottom: 8), child: Text("COMPLETED", style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: _muted))),
                          ],
                          _buildTaskTile(task),
                          const SizedBox(height: 8),
                        ],
                      );
                    },
                    childCount: _tasks.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }



  Widget _buildProgressBar(double percent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text("Daily Progress", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _muted)),
          Text("${(percent * 100).toInt()}%", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _accent)),
        ]),
        const SizedBox(height: 6),
        Stack(children: [
          Container(height: 6, width: double.infinity, decoration: BoxDecoration(color: _accentSoft, borderRadius: BorderRadius.circular(10))),
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            height: 6,
            width: (MediaQuery.of(context).size.width - 48) * percent,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [_accent, Color(0xFF8B5CF6)]),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [BoxShadow(color: _accent.withOpacity(0.3), blurRadius: 4, offset: const Offset(0, 2))],
            ),
          ),
        ]),
      ],
    );
  }

  Widget _buildAvatarChip() {
    return Container(
      width: 46, height: 46,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _accent.withOpacity(0.25), width: 2), color: _accentSoft),
      child: ClipOval(
        child: _isLoadingAvatar
            ? const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: _accent, strokeWidth: 2)))
            : _avatarUrl != null ? Image.network(_avatarUrl!, fit: BoxFit.cover) : const Icon(Icons.person_rounded, color: _accent, size: 24),
      ),
    );
  }

  Widget _buildInsightCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF5B4EE8), Color(0xFF8B5CF6)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: _accent.withOpacity(0.28), blurRadius: 20, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 16)),
            const SizedBox(width: 10),
            const Text("DAILY CLONE INSIGHT", style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            const Spacer(),
            GestureDetector(onTap: () => _loadInsight(force: true), child: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.refresh_rounded, color: Colors.white70, size: 14))),
          ]),
          const SizedBox(height: 16),
          if (_isLoadingInsight) Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_shimmerBar(width: double.infinity, height: 14), const SizedBox(height: 8), _shimmerBar(width: 200, height: 14)])
          else Text('"${_cloneInsight ?? ""}"', style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, height: 1.45, letterSpacing: -0.2)),
          const SizedBox(height: 14),
          Row(children: [
            Container(width: 22, height: 22, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withOpacity(0.5), width: 1.5), color: Colors.white.withOpacity(0.12)), child: ClipOval(child: _avatarUrl != null ? Image.network(_avatarUrl!, fit: BoxFit.cover) : const Icon(Icons.person_rounded, color: Colors.white, size: 13))),
            const SizedBox(width: 7),
            Text("Your clone sees this in you", style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 11, fontWeight: FontWeight.w500)),
          ]),
        ],
      ),
    );
  }

  Widget _shimmerBar({required double width, required double height}) {
    return Container(width: width, height: height, decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(6)));
  }

  Widget _buildAddTaskInput() {
    return Container(
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 3))]),
      child: Column(
        children: [
          Row(children: [
            const SizedBox(width: 16),
            const Icon(Icons.add_circle_outline_rounded, color: _accent, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _taskCtrl,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _ink),
                decoration: const InputDecoration(hintText: "Add a task...", hintStyle: TextStyle(color: _muted, fontSize: 14), border: InputBorder.none, contentPadding: EdgeInsets.symmetric(vertical: 16)),
                onSubmitted: _addTask,
              ),
            ),
            IconButton(
              icon: Icon(Icons.access_time_rounded, color: _selectedTime != null ? _accent : _muted, size: 20),
              onPressed: _pickTime,
            ),
            GestureDetector(
              onTap: () => _addTask(_taskCtrl.text),
              child: Container(margin: const EdgeInsets.all(8), padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 16)),
            ),
          ]),
          if (_selectedTime != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12, left: 46),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: _accentSoft, borderRadius: BorderRadius.circular(8)),
                  child: Row(children: [
                    const Icon(Icons.schedule, size: 12, color: _accent),
                    const SizedBox(width: 4),
                    Text("Scheduled: ${_selectedTime!.format(context)}", style: const TextStyle(fontSize: 11, color: _accent, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 4),
                    GestureDetector(onTap: () => setState(() => _selectedTime = null), child: const Icon(Icons.close, size: 12, color: _accent)),
                  ]),
                ),
              ]),
            ),
        ],
      ),
    );
  }

  void _showEditTaskDialog(Task task) {
    final editCtrl = TextEditingController(text: task.title);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Text("Edit Task", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
              onPressed: () {
                _deleteTask(task);
                Navigator.pop(context);
              },
            )
          ],
        ),
        content: TextField(controller: editCtrl, autofocus: true, decoration: const InputDecoration(hintText: "Update title...", border: UnderlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: _muted))),
          ElevatedButton(
            onPressed: () { _updateTaskTitle(task.id, editCtrl.text); Navigator.pop(context); },
            style: ElevatedButton.styleFrom(backgroundColor: _accent, foregroundColor: Colors.white),
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskTile(Task task) {
    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _deleteTask(task),
      background: Container(alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), decoration: BoxDecoration(color: const Color(0xFFFFE4E4), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE53935), size: 22)),
      child: GestureDetector(
        onTap: () => _toggleTask(task),
        onLongPress: () => _showEditTaskDialog(task),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: task.done ? const Color(0xFFF7F7F7) : _card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: task.done ? Colors.transparent : _accent.withOpacity(0.08)),
            boxShadow: task.done ? [] : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Row(
            children: [
              Icon(task.done ? Icons.check_circle : Icons.circle_outlined, color: _accent, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task.title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: task.done ? _muted : _ink, decoration: task.done ? TextDecoration.lineThrough : null)),
                    if (task.time.isNotEmpty) Text(task.time, style: TextStyle(fontSize: 10, color: _muted.withOpacity(0.8), fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              IconButton(icon: const Icon(Icons.more_vert_rounded, size: 18, color: _muted), onPressed: () => _showEditTaskDialog(task)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyTasks() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      child: Center(
        child: Column(children: [
          Container(width: 64, height: 64, decoration: BoxDecoration(color: _accentSoft, borderRadius: BorderRadius.circular(20)), child: const Icon(Icons.checklist_rounded, color: _accent, size: 32)),
          const SizedBox(height: 14),
          const Text("Nothing yet", style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: _ink)),
          const SizedBox(height: 6),
          Text("Add your first task above\nand start making today count.", textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 13, height: 1.5)),
        ]),
      ),
    );
  }
}