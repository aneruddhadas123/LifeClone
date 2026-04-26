import 'package:aclhacks/dashboard.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

enum QuestionType { singleSelect, multiSelect }

class OnboardingOption {
  final String label;
  final String? sublabel;

  const OnboardingOption({required this.label, this.sublabel});
}

class OnboardingQuestion {
  final String stepLabel;
  final String category;
  final String question;
  final String? subtitle;
  final List<OnboardingOption> options;
  final QuestionType type;

  const OnboardingQuestion({
    required this.stepLabel,
    required this.category,
    required this.question,
    this.subtitle,
    required this.options,
    this.type = QuestionType.singleSelect,
  });
}

const int kTotalSteps = 25;

final List<OnboardingQuestion> kQuestions = [
  OnboardingQuestion(
    stepLabel: 'STEP 1 OF $kTotalSteps',
    category: 'IDENTITY CORE',
    question: 'How do you honestly see yourself right now?',
    subtitle: 'Be real — your clone learns from truth, not ego.',
    options: [
      OnboardingOption(label: 'The Overthinker',   sublabel: 'Great plans, rarely executed'),
      OnboardingOption(label: 'The Starter',       sublabel: 'Begin everything, finish little'),
      OnboardingOption(label: 'The Last-Minuter',  sublabel: 'Deadline pressure is my engine'),
      OnboardingOption(label: 'The Avoider',       sublabel: 'If ignored, it might go away'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 2 OF $kTotalSteps',
    category: 'SLACK PATTERNS',
    question: 'When you should be working, what do you actually do?',
    subtitle: 'Select all that apply.',
    type: QuestionType.multiSelect,
    options: [
      OnboardingOption(label: 'Scroll social media',     sublabel: 'Instagram, TikTok, X — the loop'),
      OnboardingOption(label: 'Watch YouTube / Netflix', sublabel: '"Just one more video"'),
      OnboardingOption(label: 'Clean or reorganize',     sublabel: 'Productive procrastination'),
      OnboardingOption(label: 'Chat with friends',       sublabel: 'Texts, calls, Discord'),
      OnboardingOption(label: 'Play games',              sublabel: 'Console, phone, or PC'),
      OnboardingOption(label: 'Just lie in bed',         sublabel: 'Doing nothing, feeling worse'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 3 OF $kTotalSteps',
    category: 'PROCRASTINATION TRIGGER',
    question: 'What usually kicks off your procrastination spiral?',
    options: [
      OnboardingOption(label: 'Task feels too big',       sublabel: "Don't know where to start"),
      OnboardingOption(label: 'Fear of doing it wrong',   sublabel: 'Perfectionism paralysis'),
      OnboardingOption(label: 'The task is just boring',  sublabel: 'Zero interest, zero action'),
      OnboardingOption(label: 'I feel tired or low',      sublabel: 'Mood controls everything'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 4 OF $kTotalSteps',
    category: 'PHONE BEHAVIOR',
    question: 'How does your phone use look on a typical day?',
    options: [
      OnboardingOption(label: 'Under 2 hours',         sublabel: 'Disciplined usage'),
      OnboardingOption(label: '2–4 hours',             sublabel: 'Moderate, aware of it'),
      OnboardingOption(label: '4–6 hours',             sublabel: 'It\'s a problem, I know'),
      OnboardingOption(label: '6+ hours',              sublabel: 'Phone is basically my life'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 5 OF $kTotalSteps',
    category: 'INCOMPLETE TASKS',
    question: 'What kind of tasks do you keep putting off most?',
    subtitle: 'Select all that apply.',
    type: QuestionType.multiSelect,
    options: [
      OnboardingOption(label: 'Studying or coursework',   sublabel: 'School, exams, assignments'),
      OnboardingOption(label: 'Work or career goals',     sublabel: 'Projects, emails, deadlines'),
      OnboardingOption(label: 'Health & fitness',         sublabel: 'Gym, diet, sleep schedule'),
      OnboardingOption(label: 'Creative projects',        sublabel: 'Music, art, writing, building'),
      OnboardingOption(label: 'Life admin',               sublabel: 'Bills, appointments, replies'),
      OnboardingOption(label: 'Personal growth',          sublabel: 'Reading, habits, self-work'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 6 OF $kTotalSteps',
    category: 'BAD HABIT AUDIT',
    question: 'Which bad habits do you want to break?',
    subtitle: 'Select all that apply.',
    type: QuestionType.multiSelect,
    options: [
      OnboardingOption(label: 'Sleeping in too late',      sublabel: 'Mornings are wasted'),
      OnboardingOption(label: 'Doom scrolling at night',   sublabel: 'Screen before sleep'),
      OnboardingOption(label: 'Skipping workouts',         sublabel: '"I\'ll go tomorrow"'),
      OnboardingOption(label: 'Eating junk or skipping meals', sublabel: 'Bad fuel = bad focus'),
      OnboardingOption(label: 'Saying yes to everything',  sublabel: 'Overcommitting, then burning out'),
      OnboardingOption(label: 'Negative self-talk',        sublabel: '"I\'m lazy" "I can\'t"'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 7 OF $kTotalSteps',
    category: 'DEADLINE BEHAVIOR',
    question: 'When a deadline is approaching, you typically…',
    options: [
      OnboardingOption(label: 'Panic and cram it all',     sublabel: 'All-nighter mode activated'),
      OnboardingOption(label: 'Do just enough to pass',    sublabel: 'Minimum viable effort'),
      OnboardingOption(label: 'Ask for an extension',      sublabel: 'Buy more time, use it poorly'),
      OnboardingOption(label: 'Miss it and deal later',    sublabel: 'Consequences come, regret follows'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 8 OF $kTotalSteps',
    category: 'HABIT MAPPING',
    question: 'When do you usually do your most demanding tasks?',
    options: [
      OnboardingOption(label: 'Pre-dawn',            sublabel: '4AM – 7AM'),
      OnboardingOption(label: 'The Morning Sprint',  sublabel: '8AM – 11AM'),
      OnboardingOption(label: 'The Afternoon Slump', sublabel: '2PM – 5PM'),
      OnboardingOption(label: 'Night Owl',           sublabel: '9PM – 1AM'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 9 OF $kTotalSteps',
    category: 'SELF-SABOTAGE',
    question: 'How do you self-sabotage right before something important?',
    options: [
      OnboardingOption(label: 'Stay up too late the night before',  sublabel: 'Show up exhausted'),
      OnboardingOption(label: 'Suddenly do unrelated tasks',        sublabel: 'Cleaning instead of working'),
      OnboardingOption(label: 'Convince myself it\'s not worth it', sublabel: 'Talk myself out of it'),
      OnboardingOption(label: 'Just freeze and do nothing',         sublabel: 'Complete shutdown'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 10 OF $kTotalSteps',
    category: 'FOCUS KILLERS',
    question: 'What breaks your focus the fastest when you\'re working?',
    options: [
      OnboardingOption(label: 'Notification on my phone',   sublabel: 'One buzz = 20 min gone'),
      OnboardingOption(label: 'A random thought or idea',   sublabel: 'Brain goes off-script'),
      OnboardingOption(label: 'Noise or environment',       sublabel: 'Can\'t tune it out'),
      OnboardingOption(label: 'Hunger, tiredness, discomfort', sublabel: 'Body overrides brain'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 11 OF $kTotalSteps',
    category: 'AMBITION SCAN',
    question: 'What\'s the one thing you most want to accomplish in the next 90 days?',
    options: [
      OnboardingOption(label: 'Finish a specific project',  sublabel: 'App, business, creative work'),
      OnboardingOption(label: 'Build a daily routine',      sublabel: 'Consistent, structured days'),
      OnboardingOption(label: 'Get academic or career wins',sublabel: 'Grades, job, promotion'),
      OnboardingOption(label: 'Transform physically',       sublabel: 'Fitness, diet, energy'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 12 OF $kTotalSteps',
    category: 'EXCUSE PATTERNS',
    question: 'Which excuse do you tell yourself most often?',
    options: [
      OnboardingOption(label: '"I\'ll start tomorrow"',          sublabel: 'Tomorrow never comes'),
      OnboardingOption(label: '"I work better under pressure"',  sublabel: 'Justifying the delay'),
      OnboardingOption(label: '"I\'m not in the right mood"',    sublabel: 'Waiting for motivation'),
      OnboardingOption(label: '"I don\'t have enough time"',     sublabel: 'But hours get wasted'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 13 OF $kTotalSteps',
    category: 'DECISION ENGINE',
    question: 'How do you typically make big decisions?',
    options: [
      OnboardingOption(label: 'Research everything first',  sublabel: 'Pros, cons, data'),
      OnboardingOption(label: 'Ask people I trust',         sublabel: 'Other opinions matter'),
      OnboardingOption(label: 'Pure gut feeling',           sublabel: 'Instinct rarely lies'),
      OnboardingOption(label: 'Delay until forced',         sublabel: 'Avoid the decision entirely'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 14 OF $kTotalSteps',
    category: 'ENERGY PROFILE',
    question: 'What honestly kills your energy mid-day?',
    options: [
      OnboardingOption(label: 'Poor sleep the night before', sublabel: 'Deficit carries forward'),
      OnboardingOption(label: 'Bad eating or no eating',     sublabel: 'Crash from junk or skipping'),
      OnboardingOption(label: 'Mental overwhelm',            sublabel: 'Too many open loops'),
      OnboardingOption(label: 'Lack of movement',            sublabel: 'Sitting all day = low energy'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 15 OF $kTotalSteps',
    category: 'RESTART PATTERN',
    question: 'After you fall off track, how do you usually get back?',
    options: [
      OnboardingOption(label: 'I wait for a "fresh start" moment', sublabel: 'Monday, new month, birthday'),
      OnboardingOption(label: 'Someone pushes or checks on me',    sublabel: 'External accountability'),
      OnboardingOption(label: 'I just quietly restart alone',      sublabel: 'No announcement, just do it'),
      OnboardingOption(label: 'I rarely get back',                 sublabel: 'Drift continues for weeks'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 16 OF $kTotalSteps',
    category: 'STRESS RESPONSE',
    question: 'When you\'re completely overwhelmed, you usually…',
    options: [
      OnboardingOption(label: 'Push harder regardless',   sublabel: 'Stress is just fuel'),
      OnboardingOption(label: 'Pause and reset myself',   sublabel: 'Step back to move forward'),
      OnboardingOption(label: 'Vent to someone',          sublabel: 'Gotta let it out first'),
      OnboardingOption(label: 'Fully shut down',          sublabel: 'Crash and restart later'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 17 OF $kTotalSteps',
    category: 'TASK AVOIDANCE',
    question: 'When you open your to-do list but don\'t start, it\'s usually because…',
    options: [
      OnboardingOption(label: 'The list itself feels overwhelming', sublabel: 'Too many things, shutdown'),
      OnboardingOption(label: 'I don\'t know which task to start',  sublabel: 'No priority, so none'),
      OnboardingOption(label: 'I\'m not "mentally ready" yet',      sublabel: 'Waiting for the right state'),
      OnboardingOption(label: 'I just close the list and scroll',   sublabel: 'Avoid, distract, repeat'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 18 OF $kTotalSteps',
    category: 'SOCIAL WIRING',
    question: 'How do other people affect your productivity?',
    options: [
      OnboardingOption(label: 'Friends distract me constantly',  sublabel: 'Social > tasks, always'),
      OnboardingOption(label: 'I work better around others',     sublabel: 'Co-working or study halls'),
      OnboardingOption(label: 'I need total isolation to focus', sublabel: 'People = zero work done'),
      OnboardingOption(label: 'Depends completely on the day',   sublabel: 'No consistent pattern'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 19 OF $kTotalSteps',
    category: 'LEARNING STYLE',
    question: 'How do you absorb new information best?',
    options: [
      OnboardingOption(label: 'Video & visual',     sublabel: 'YouTube, diagrams, demos'),
      OnboardingOption(label: 'Reading & notes',    sublabel: 'Books, articles, deep dives'),
      OnboardingOption(label: 'Hands-on doing',     sublabel: 'Learn by building'),
      OnboardingOption(label: 'Teach someone else', sublabel: 'Explaining solidifies it'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 20 OF $kTotalSteps',
    category: 'MOTIVATION CORE',
    question: 'What actually motivates you when nothing else works?',
    options: [
      OnboardingOption(label: 'Imagining my future self judging me', sublabel: 'Future shame is real'),
      OnboardingOption(label: 'A friend holding me accountable',     sublabel: 'Don\'t want to let them down'),
      OnboardingOption(label: 'Remembering why I started',           sublabel: 'Reconnect to the vision'),
      OnboardingOption(label: 'Reward at the end',                   sublabel: 'Treat as the goal'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 21 OF $kTotalSteps',
    category: 'NIGHT BEHAVIOR',
    question: 'What does your typical night look like before a big day?',
    options: [
      OnboardingOption(label: 'Up late scrolling, sleep at 2AM+', sublabel: 'Regret at 7AM'),
      OnboardingOption(label: 'Watch something until I pass out', sublabel: 'TV or phone in bed'),
      OnboardingOption(label: 'Overthink everything, can\'t sleep', sublabel: 'Anxiety spiral at night'),
      OnboardingOption(label: 'Decent wind-down, reasonable sleep', sublabel: 'Works sometimes'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 22 OF $kTotalSteps',
    category: 'CONFLICT MODE',
    question: 'When something goes wrong with a plan, your first instinct is…',
    options: [
      OnboardingOption(label: 'Blame myself and spiral',   sublabel: '"I always mess up"'),
      OnboardingOption(label: 'Blame the circumstances',   sublabel: '"It wasn\'t my fault"'),
      OnboardingOption(label: 'Problem-solve immediately', sublabel: 'Fix it, don\'t feel it'),
      OnboardingOption(label: 'Quit and restart fresh',    sublabel: 'Abandon, don\'t adapt'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 23 OF $kTotalSteps',
    category: 'DAILY RITUALS',
    question: 'Which habits do you currently maintain consistently?',
    subtitle: 'Select all that apply. Be honest.',
    type: QuestionType.multiSelect,
    options: [
      OnboardingOption(label: 'Waking up at a consistent time', sublabel: 'Same alarm every day'),
      OnboardingOption(label: 'Journaling or reflection',       sublabel: 'Thinking on paper'),
      OnboardingOption(label: 'Exercise or movement',           sublabel: 'At least 3x a week'),
      OnboardingOption(label: 'Reading daily',                  sublabel: 'Even just 10 pages'),
      OnboardingOption(label: 'Planning my day the night before',sublabel: 'Tomorrow is ready'),
      OnboardingOption(label: 'None of these right now',        sublabel: 'Starting from zero'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 24 OF $kTotalSteps',
    category: 'VALUE SYSTEM',
    question: 'If you had 3 free hours today, you\'d most honestly spend them…',
    options: [
      OnboardingOption(label: 'On something productive I\'ve avoided', sublabel: 'Finally getting to it'),
      OnboardingOption(label: 'On entertainment or relaxing',          sublabel: 'Recharge, guilt-free'),
      OnboardingOption(label: 'Half-working, half-scrolling',          sublabel: 'The in-between state'),
      OnboardingOption(label: 'Planning without actually doing',       sublabel: 'Organizing ≠ acting'),
    ],
  ),
  OnboardingQuestion(
    stepLabel: 'STEP 25 OF $kTotalSteps',
    category: 'CLONE MISSION',
    question: 'What do you need your clone to call you out on most?',
    subtitle: 'Select all that apply.',
    type: QuestionType.multiSelect,
    options: [
      OnboardingOption(label: 'When I\'m about to procrastinate', sublabel: 'Catch me before the spiral'),
      OnboardingOption(label: 'When I\'m being inconsistent',     sublabel: 'Hold me to my word'),
      OnboardingOption(label: 'When I make excuses',              sublabel: 'No more "I\'ll do it later"'),
      OnboardingOption(label: 'When I\'m wasting time',           sublabel: 'Snap me out of the scroll'),
      OnboardingOption(label: 'When I give up too fast',          sublabel: 'Push me to keep going'),
    ],
  ),
];

class OnboardingFirebaseService {
  static final _db = FirebaseDatabase.instance;

  static Future<void> saveAnswers(Map<int, Set<int>> answers) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('No authenticated user found.');

    await _db.ref('users/$uid/onboarding').set({
      'completedAt': DateTime.now().toUtc().toIso8601String(),
      'answers': _buildAnswersMap(answers),
    });
  }

  static Map<String, dynamic> _buildAnswersMap(Map<int, Set<int>> answers) {
    final result = <String, dynamic>{};
    for (final entry in answers.entries) {
      final q   = kQuestions[entry.key];
      final key = q.category.toLowerCase().replaceAll(' ', '_').replaceAll('-', '_');
      result[key] = {
        'question': q.question,
        'selected': entry.value.map((i) => q.options[i].label).toList(),
      };
    }
    return result;
  }
}

const Color kPrimary       = Color(0xFF4338CA);
const Color kPrimaryLight  = Color(0xFFEEF2FF);
const Color kPrimaryBorder = Color(0xFF6366F1);
const Color kBg            = Color(0xFFF8F7FF);
const Color kCard          = Color(0xFFFFFFFF);
const Color kTextDark      = Color(0xFF1E1B4B);
const Color kTextMid       = Color(0xFF6B7280);
const Color kTextLight     = Color(0xFF9CA3AF);
const Color kChip          = Color(0xFFE0E7FF);
const Color kChipText      = Color(0xFF4338CA);

class OnboardingQuestionsPage extends StatefulWidget {
  final VoidCallback? onComplete;

  const OnboardingQuestionsPage({super.key, this.onComplete});

  @override
  State<OnboardingQuestionsPage> createState() =>
      _OnboardingQuestionsPageState();
}

class _OnboardingQuestionsPageState extends State<OnboardingQuestionsPage>
    with SingleTickerProviderStateMixin {
  int  _step     = 0;
  bool _isSaving = false;
  final Map<int, Set<int>> _answers = {};

  late AnimationController _animCtrl;
  late Animation<double>   _fadeAnim;
  late Animation<Offset>   _slideAnim;

  OnboardingQuestion get _q           => kQuestions[_step];
  double             get _progress    => (_step + 1) / kQuestions.length;
  Set<int>           get _selected    => _answers[_step] ?? {};
  bool               get _canContinue => _selected.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0.05, 0),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  void _toggleOption(int idx) {
    setState(() {
      final set = _answers.putIfAbsent(_step, () => {});
      if (_q.type == QuestionType.singleSelect) {
        set..clear()..add(idx);
      } else {
        set.contains(idx) ? set.remove(idx) : set.add(idx);
      }
    });
  }

  Future<void> _continue() async {
    if (!_canContinue || _isSaving) return;
    if (_step < kQuestions.length - 1) {
      await _animCtrl.reverse();
      setState(() => _step++);
      _animCtrl.forward();
    } else {
      await _saveAndFinish();
    }
  }

  Future<void> _back() async {
    if (_step == 0 || _isSaving) return;
    await _animCtrl.reverse();
    setState(() => _step--);
    _animCtrl.forward();
  }

  Future<void> _saveAndFinish() async {
    setState(() => _isSaving = true);
    try {
      await OnboardingFirebaseService.saveAnswers(_answers);

      if (!mounted) return;

      if (widget.onComplete != null) {
        widget.onComplete!();
      } else {
        // clear the back stack so the user can't swipe back to onboarding
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const Dashboard()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not save answers: $e'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: _buildBody(),
                ),
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_step > 0)
                GestureDetector(
                  onTap: _back,
                  child: const Icon(Icons.arrow_back_ios_new_rounded,
                      size: 18, color: kPrimary),
                )
              else
                const SizedBox(width: 18),
              const SizedBox(width: 8),
              Text(
                _q.stepLabel,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: kPrimary,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              Text(
                '${(_progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: kPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: _progress),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
              builder: (_, v, __) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: const Color(0xFFE0E7FF),
                valueColor: const AlwaysStoppedAnimation<Color>(kPrimary),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: kChip,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _q.category,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: kChipText,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _q.question,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: kTextDark,
              height: 1.3,
              letterSpacing: -0.3,
            ),
          ),
          if (_q.subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              _q.subtitle!,
              style: const TextStyle(
                fontSize: 13,
                color: kTextMid,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 24),
          ...List.generate(
            _q.options.length,
            (i) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _OptionCard(
                option:   _q.options[i],
                selected: _selected.contains(i),
                onTap:    () => _toggleOption(i),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    final isLast = _step == kQuestions.length - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: AnimatedOpacity(
          opacity: _canContinue ? 1.0 : 0.45,
          duration: const Duration(milliseconds: 200),
          child: ElevatedButton(
            onPressed: (_canContinue && !_isSaving) ? _continue : null,
            style: ElevatedButton.styleFrom(
              backgroundColor:         kPrimary,
              foregroundColor:         Colors.white,
              disabledBackgroundColor: kPrimary,
              disabledForegroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    isLast ? 'BUILD MY CLONE' : 'CONTINUE',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final OnboardingOption option;
  final bool             selected;
  final VoidCallback     onTap;

  const _OptionCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: BoxDecoration(
          color: selected ? kPrimaryLight : kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? kPrimaryBorder : const Color(0xFFE5E7EB),
            width: selected ? 2 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? kPrimary.withOpacity(0.10)
                  : Colors.black.withOpacity(0.04),
              blurRadius: selected ? 12 : 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    option.label,
                    style: TextStyle(
                      fontSize:      15,
                      fontWeight:    FontWeight.w700,
                      color:         selected ? kPrimary : kTextDark,
                      letterSpacing: -0.1,
                    ),
                  ),
                  if (option.sublabel != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      option.sublabel!,
                      style: TextStyle(
                        fontSize: 12,
                        color: selected
                            ? kPrimary.withOpacity(0.65)
                            : kTextLight,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 22, height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? kPrimary : Colors.transparent,
                border: Border.all(
                  color: selected ? kPrimary : const Color(0xFFD1D5DB),
                  width: 2,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check_rounded,
                      size: 14, color: Colors.white)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}