import 'dart:convert';
import 'package:flutter/services.dart';

class LocalDataService {
  static Future<List<dynamic>> loadWordLevels() async {
    final String response = await rootBundle.loadString('assets/data/words_tr.json');
    final data = json.decode(response);
    return data['levels'] as List<dynamic>;
  }

  static Future<List<dynamic>> loadMascots() async {
    final String response = await rootBundle.loadString('assets/data/mascots.json');
    return json.decode(response) as List<dynamic>;
  }

  static Future<List<dynamic>> loadKnowledgeCards() async {
    final String response = await rootBundle.loadString('assets/data/knowledge_cards.json');
    return json.decode(response) as List<dynamic>;
  }
}
