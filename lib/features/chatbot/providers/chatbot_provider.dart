// lib/features/chatbot/providers/chatbot_provider.dart
import 'package:flutter/material.dart';
import 'package:dio/dio.dart'; // 👉 Ajout obligatoire pour lire la source du plantage !
import '../../../core/network/dio_client.dart';
import '../../../core/services/storage_service.dart';
import '../models/chat_message.dart';

class ChatbotProvider extends ChangeNotifier {
  final DioClient _dio;
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isInitialized = false;

  ChatbotProvider(this._dio);

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;

  void ajouterMessageBienvenue() {
    if (!_isInitialized) {
      _messages.add(ChatMessage(
        role: 'model',
        content: 'Bonjour ! 👋 Je suis l\'Assistant GoPostule.\n\n'
            'Je peux t\'aider avec :\n'
            '• 📋 Le suivi de tes candidatures actuelles\n'
            '• 💼 L\'explication de nos offres d\'emploi actives\n\n'
            'Comment puis-je t\'aider aujourd\'hui ?',
      ));
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<void> envoyerMessage(String texte) async {
    final token = StorageService.getToken();
    if (token == null || token.isEmpty) {
      _messages.add(ChatMessage(
        role: 'model',
        content: '⚠️ Vous devez être connecté pour utiliser le chatbot.',
      ));
      notifyListeners();
      return;
    }

    _messages.add(ChatMessage(role: 'user', content: texte));
    _isLoading = true;
    notifyListeners();

    try {
      final historique = _messages
          .where((m) => m != _messages.last && m != _messages.first) // On ignore l'intro
          .map((m) => {
                'role': m.role,
                'content': m.content,
              })
          .toList();

      final response = await _dio.post(
        '/chatbot/message',
        data: {
          'message': texte,
          'historique': historique,
        },
      );

      final data = response.data;
      String reponse;

      if (data is Map) {
        reponse = data['reponse']?.toString() ?? 'Je n\'ai pas reçu de réponse précise.';
      } else {
        reponse = 'Format de réponse inattendu.';
      }

      _messages.add(ChatMessage(role: 'model', content: reponse));

    } on DioException catch (e) {
      // ✅ LA MAGIE OPÈRE ICI ! ON RÉCUPÈRE LE TEXTE 500 CRÉÉ EN C# :
      String errorMessage = '⚠️ Oups, une erreur inattendue est survenue.';
      
      if (e.response != null && e.response?.data != null) {
        // e.response.data va contenir le texte { "reponse" : "🔥 Panne Serveur C#... " } !
        final erreurApi = e.response!.data;
        if (erreurApi is Map && erreurApi.containsKey('reponse')) {
           errorMessage = erreurApi['reponse'].toString();
        } else {
           errorMessage = 'Erreur Serveur: ${e.response?.statusCode}. Le format reçu n\'est pas celui attendu.';
        }
      } else {
        // Soucis local : serveur IIS coupé, mauvaise IP, coupure WiFi
        errorMessage = '⚠️ Serveur C# totalement injoignable (${e.type.name}). Le serveur est-il lancé ?';
      }

      _messages.add(ChatMessage(role: 'model', content: errorMessage));

    } catch (e) {
      // Pour n'importe quelle autre erreur Dart
      _messages.add(ChatMessage(role: 'model', content: '❌ Exception: $e'));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void effacerHistorique() {
    _messages.clear();
    _isInitialized = false;
    ajouterMessageBienvenue();
  }

  List<String> get suggestions => [
    '📋 Mon statut actuel ?',
    '💼 Offres à Casablanca',
    '❓ Le métier Développeur ?',
  ];
}