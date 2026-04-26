import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:aclhacks/navbar.dart';

// Data Mod
class _ChatMessage {
  final String text;
  final bool isUser;
  final List<String> quickReplies;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.quickReplies = const [],
  });
}


class CloneChatPage extends StatefulWidget {
  const CloneChatPage({super.key});

  @override
  State<CloneChatPage> createState() => _CloneChatPageState();
}

class _CloneChatPageState extends State<CloneChatPage> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  final List<Map<String, String>> _history = [];

  bool _isTyping = false;
  String _userContext = 'User likes to work late but gets tired.';

  static const Color brandPurple = Color(0xFF7B3FE4);

  late final _model =
      FirebaseAI.googleAI().generativeModel(model: 'gemini-2.5-flash-lite');

  @override
  void initState() {
    super.initState();
    _loadUserContextThenGreet();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadUserContextThenGreet() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final ref = FirebaseDatabase.instance.ref('users/${user.uid}/onboarding');
        final snapshot = await ref.get();
        if (snapshot.exists) {
          final data = snapshot.value as Map<dynamic, dynamic>;
          _userContext = data.entries.map((e) => '${e.key}: ${e.value}').join(', ');
        }
      }
    } catch (_) {}
    _sendGreeting();
  }

  Future<void> _sendGreeting() async {
    setState(() => _isTyping = true);

    const greetingPrompt = '''
You are an AI Clone assistant. Generate a short, warm opening greeting for the user.
Keep it to 1 sentence. Sound proactive and personal.
Also suggest 3 short quick-reply chips (3-5 words each) the user might tap.
Respond ONLY in this JSON format:
{"greeting": "...", "chips": ["...", "...", "..."]}
''';

    try {
      final response = await _model.generateContent([Content.text(greetingPrompt)]);
      final raw = response.text?.replaceAll('```json', '').replaceAll('```', '').trim() ?? '';
      final decoded = jsonDecode(raw);
      final greeting = decoded['greeting'] as String? ?? "Hey! Ready to make today count?";
      final chips = List<String>.from(decoded['chips'] ?? []);

      if (mounted) {
        setState(() {
          _messages.add(_ChatMessage(text: greeting, isUser: false, quickReplies: chips));
          _history.add({'role': 'model', 'content': greeting});
          _isTyping = false;
        });
        _scrollToBottom();
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _messages.add(const _ChatMessage(
            text: "Hey! I've analysed your routine. What's on your mind?",
            isUser: false,
            quickReplies: ["What's my plan?", "I need a break", "Catch me up"],
          ));
          _isTyping = false;
        });
        _scrollToBottom();
      }
    }
  }

  Future<void> _handleSend(String text) async {
    text = text.trim();
    if (text.isEmpty || _isTyping) return;
    _controller.clear();

    setState(() {
      _messages.add(_ChatMessage(text: text, isUser: true));
      _history.add({'role': 'user', 'content': text});
      _isTyping = true;
    });
    _scrollToBottom();

    try {
      final historyBlock = _history
          .map((m) => '${m['role'] == 'user' ? 'User' : 'Clone'}: ${m['content']}')
          .join('\n');

      final prompt = '''
You are an AI Clone assistant. User context: $_userContext.
Conversation so far: $historyBlock
Reply concisely (2-4 sentences). Suggest up to 3 short chips.
Respond ONLY in JSON format: {"reply": "...", "chips": ["...", "...", "..."]}
''';

      final response = await _model.generateContent([Content.text(prompt)]);
      final raw = response.text?.replaceAll('```json', '').replaceAll('```', '').trim() ?? '';

      String reply;
      List<String> chips = [];

      try {
        final decoded = jsonDecode(raw);
        reply = decoded['reply'] as String? ?? raw;
        chips = List<String>.from(decoded['chips'] ?? []);
      } catch (_) {
        reply = raw.isNotEmpty ? raw : "I didn't quite catch that.";
      }

      if (mounted) {
        setState(() {
          _messages.add(_ChatMessage(text: reply, isUser: false, quickReplies: chips));
          _history.add({'role': 'model', 'content': reply});
          _isTyping = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isTyping = false);
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      bottomNavigationBar: const CustomNavBar(selectedIndex: 2),

      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 20), 
                itemCount: _messages.length + (_isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_isTyping && index == _messages.length) {
                    return _buildTypingIndicator();
                  }
                  return _buildMessageItem(_messages[index]);
                },
              ),
            ),
            _buildBottomArea(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageItem(_ChatMessage msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: msg.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!msg.isUser) _buildAvatar(),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: msg.isUser ? null : Colors.white,
                    gradient: msg.isUser
                        ? const LinearGradient(colors: [brandPurple, Color(0xFF9D6CFF)])
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(20),
                      topRight: const Radius.circular(20),
                      bottomLeft: Radius.circular(msg.isUser ? 20 : 4),
                      bottomRight: Radius.circular(msg.isUser ? 4 : 20),
                    ),
                  ),
                  child: Text(
                    msg.text,
                    style: TextStyle(
                      color: msg.isUser ? Colors.white : Colors.black87,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (!msg.isUser && msg.quickReplies.isNotEmpty) _buildQuickReplies(msg.quickReplies),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    return CircleAvatar(
      radius: 16,
      backgroundColor: brandPurple.withOpacity(0.15),
      child: const Text(
        'AI',
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: brandPurple),
      ),
    );
  }

  Widget _buildQuickReplies(List<String> replies) {
    return Padding(
      padding: const EdgeInsets.only(left: 42, top: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: replies
            .map((text) => ActionChip(
                  label: Text(text),
                  labelStyle: const TextStyle(color: brandPurple, fontWeight: FontWeight.bold, fontSize: 12),
                  backgroundColor: Colors.white,
                  side: BorderSide(color: brandPurple.withOpacity(0.25)),
                  onPressed: () => _handleSend(text),
                ))
            .toList(),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildAvatar(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
              ),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) => _TypingDot(delay: Duration(milliseconds: i * 180))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.send,
                onSubmitted: _handleSend,
                decoration: const InputDecoration(
                  hintText: 'Type a message...',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            backgroundColor: brandPurple,
            child: IconButton(
              icon: const Icon(Icons.arrow_upward, color: Colors.white),
              onPressed: () => _handleSend(_controller.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingDot extends StatefulWidget {
  final Duration delay;
  const _TypingDot({required this.delay});
  @override
  State<_TypingDot> createState() => _TypingDotState();
}

class _TypingDotState extends State<_TypingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..repeat(reverse: true);
  late final Animation<double> _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        width: 7,
        height: 7 + _anim.value * 5,
        decoration: BoxDecoration(
          color: const Color(0xFF7B3FE4).withOpacity(0.5 + _anim.value * 0.5),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}