import 'package:firebase_ai/firebase_ai.dart';

class InsightService {

  static final InsightService _instance = InsightService._internal();
  factory InsightService() => _instance;
  InsightService._internal();

  String? _cachedInsight;
  DateTime? _lastFetch;

  Future<String> getDailyInsight(String contextData) async {

    if (_cachedInsight != null && _lastFetch?.day == DateTime.now().day) {
      return _cachedInsight!;
    }

    try {
      final model = FirebaseAI.googleAI().generativeModel(model: "gemini-2.5-flash-lite");
      final prompt = "...your prompt..."; 
      
      final response = await model.generateContent([Content.text(prompt)]);
      _cachedInsight = response.text?.trim() ?? "You're doing great.";
      _lastFetch = DateTime.now();
      
      return _cachedInsight!;
    } catch (e) {
      return _cachedInsight ?? "Stay focused on your goals.";
    }
  }
}