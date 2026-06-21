// lib/core/services/candidature_service_enhanced.dart
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../shared/candidature_enhanced.dart';
import '../network/dio_client.dart';
import '../constants/api_constants.dart';

class CandidatureServiceEnhanced {
  final DioClient _dio = DioClient.instance;

  Future<CandidatureEnhanced> getCandidatureEnhanced(String id) async {
    try {
      final response = await _dio.get('${ApiConstants.candidatures}/$id');

      if (response.statusCode == 200) {
        return CandidatureEnhanced.fromJson(response.data);
      }
      throw Exception('Candidature non trouvée');
    } catch (e) {
      rethrow;
    }
  }

  Future<List<CandidatureEnhanced>> getMesCandidaturesEnhanced() async {
    try {
      final response = await _dio.get(ApiConstants.mesCandidatures);

      if (response.statusCode == 200) {
        final List<dynamic> data = response.data;
        return data
            .map((json) => CandidatureEnhanced.fromJson(json))
            .toList();
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateDocument(String candidatureId, String type, String filePath) async {
    try {
      print('Upload document: $type pour candidature $candidatureId');
    } catch (e) {
      rethrow;
    }
  }

  Future<void> submitReclamation({
    required String candidatureId,
    required String sujet,
    required String message,
  }) async {
    try {
      await _dio.post(
        '${ApiConstants.reclamations}',
        data: {
          'candidatureId': candidatureId,
          'sujet': sujet,
          'message': message,
        },
      );
    } catch (e) {
      rethrow;
    }
  }

  // ✅ NOUVEAU : Upload dynamique d'un document spécifique
  Future<void> uploadSingleDocument(String candidatureId, String type, PlatformFile file) async {
    try {
      FormData formData = FormData();
      formData.fields.add(MapEntry('CandidatureId', candidatureId));
      
      // Mapping du type pour le backend (ex: "cv" -> "CV", "cin" -> "CIN")
      String backendField;
      switch(type) {
        case 'cv': backendField = 'CV'; break;
        case 'cin': backendField = 'CIN'; break;
        case 'diplome': backendField = 'Diplome'; break;
        case 'photo': backendField = 'Photo'; break;
        case 'lettre': backendField = 'LettreMotivation'; break; // Si géré par ton API
        default: backendField = 'Document';
      }

      if (kIsWeb) {
        formData.files.add(MapEntry(backendField, MultipartFile.fromBytes(file.bytes!, filename: file.name)));
      } else {
        formData.files.add(MapEntry(backendField, await MultipartFile.fromFile(file.path!, filename: file.name)));
      }

      // Appel API (Ajuste l'URL selon la route de ton backoffice, par ex: PUT /api/dossiers/candidature/{id})
      await _dio.post(
        '${ApiConstants.candidatures}/$candidatureId/upload-$type', 
        data: formData
      );
    } catch (e) {
      print('Erreur upload $type: $e');
      rethrow;
    }
  }

  // ✅ NOUVEAU : Récupérer l'URL du CV pour le téléchargement
  Future<String?> getCvUrl(String candidatureId) async {
    try {
      // Suppose que l'API renvoie les détails du dossier incluant CheminCV
      final response = await _dio.get('${ApiConstants.dossiers}/candidature/$candidatureId');
      if (response.statusCode == 200 && response.data != null) {
        String chemin = response.data['cheminCV'] ?? response.data['CheminCV'];
        if (chemin.isNotEmpty) {
          // Remplace /api par l'url de base des fichiers statiques
          String baseUrl = ApiConstants.baseUrl.replaceAll('/api', '');
          return '$baseUrl$chemin';
        }
      }
      return null;
    } catch (e) {
      print('Erreur récupération CV: $e');
      return null;
    }
  }

}