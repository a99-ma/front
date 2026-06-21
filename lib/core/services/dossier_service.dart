// lib/core/services/dossier_service.dart
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../network/dio_client.dart';
import '../constants/api_constants.dart';

class DossierService {
  final DioClient _dio = DioClient.instance;

  // GET /api/Dossiers
  Future<List<dynamic>> getAllDossiers() async {
    final response = await _dio.get(ApiConstants.dossiers);
    return response.data as List<dynamic>;
  }

  // GET /api/Dossiers/{id}
  Future<Map<String, dynamic>> getDossierById(int id) async {
    final response = await _dio.get('${ApiConstants.dossiers}/$id');
    return response.data as Map<String, dynamic>;
  }

  // ✅ POST /api/Dossiers — multipart/form-data (Web + Mobile)
  Future<Map<String, dynamic>> createDossier({
    required int candidatureId,
    required String nom,
    required String prenom,
    PlatformFile? cin,
    PlatformFile? diplome,
    PlatformFile? cv,
    PlatformFile? photo,
  }) async {
    try {
      final formData = FormData();

      formData.fields.add(MapEntry('CandidatureId', candidatureId.toString()));
      formData.fields.add(MapEntry('Nom', nom));
      formData.fields.add(MapEntry('Prenom', prenom));

      if (cin != null)     formData.files.add(MapEntry('CIN',     await _toMultipart(cin)));
      if (diplome != null) formData.files.add(MapEntry('Diplome', await _toMultipart(diplome)));
      if (cv != null)      formData.files.add(MapEntry('CV',      await _toMultipart(cv)));
      if (photo != null)   formData.files.add(MapEntry('Photo',   await _toMultipart(photo)));

      print('📡 Envoi createDossier (multipart):');
      print('   candidatureId: $candidatureId');
      print('   nom: $nom, prenom: $prenom');
      print('   CIN: ${cin?.name ?? "non fourni"}');
      print('   CV: ${cv?.name ?? "non fourni"}');
      print('   Photo: ${photo?.name ?? "non fourni"}');
      print('   Diplome: ${diplome?.name ?? "non fourni"}');

      final response = await _dio.post(
        ApiConstants.dossiers,
        data: formData,
      );

      print('✅ Dossier créé: ${response.data}');
      return response.data as Map<String, dynamic>;

    } on DioException catch (e) {
      print('❌ Erreur Dio createDossier:');
      print('   Status: ${e.response?.statusCode}');
      print('   Response: ${e.response?.data}');
      rethrow;
    } catch (e) {
      print('❌ Erreur createDossier: $e');
      rethrow;
    }
  }

  // ✅ Convertit PlatformFile → MultipartFile (Web = bytes, Mobile = path)
  Future<MultipartFile> _toMultipart(PlatformFile file) async {
    if (kIsWeb) {
      return MultipartFile.fromBytes(file.bytes!, filename: file.name);
    } else {
      return await MultipartFile.fromFile(file.path!, filename: file.name);
    }
  }

  // PUT /api/Dossiers/{id}
  Future<Map<String, dynamic>> updateDossier({
    required int id,
    required String nom,
    required String prenom,
    PlatformFile? cin,
    PlatformFile? diplome,
    PlatformFile? cv,
    PlatformFile? photo,
  }) async {
    try {
      final formData = FormData();
      formData.fields.add(MapEntry('Nom', nom));
      formData.fields.add(MapEntry('Prenom', prenom));

      if (cin != null)     formData.files.add(MapEntry('CIN',     await _toMultipart(cin)));
      if (diplome != null) formData.files.add(MapEntry('Diplome', await _toMultipart(diplome)));
      if (cv != null)      formData.files.add(MapEntry('CV',      await _toMultipart(cv)));
      if (photo != null)   formData.files.add(MapEntry('Photo',   await _toMultipart(photo)));

      final response = await _dio.put(
        '${ApiConstants.dossiers}/$id',
        data: formData,
      );

      return response.data as Map<String, dynamic>;
    } catch (e) {
      print('❌ Erreur updateDossier: $e');
      rethrow;
    }
  }

  // DELETE /api/Dossiers/{id}
  Future<Map<String, dynamic>> deleteDossier(int id) async {
    final response = await _dio.delete('${ApiConstants.dossiers}/$id');
    return response.data as Map<String, dynamic>;
  }
}