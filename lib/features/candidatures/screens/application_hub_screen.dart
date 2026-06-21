// lib/features/candidatures/screens/application_hub_screen.dart
import 'package:flutter/material.dart';
import '../widgets/application_status_card.dart';
import '../widgets/application_timeline.dart';
import '../../../shared/candidature_enhanced.dart';
import '../../../core/services/candidature_service.dart';
import '../../../shared/offre.dart';
 
class ApplicationHubScreen extends StatefulWidget {
  final String candidatureId;
  const ApplicationHubScreen({super.key, required this.candidatureId});
 
  @override
  State<ApplicationHubScreen> createState() => _ApplicationHubScreenState();
}
 
class _ApplicationHubScreenState extends State<ApplicationHubScreen> {
  final CandidatureService _service = CandidatureService();
  CandidatureEnhanced? _candidature;
  bool _isLoading = true;
  String? _error;
 
  @override
  void initState() {
    super.initState();
    _loadCandidature();
  }
 
  Future<void> _loadCandidature() async {
    setState(() { _isLoading = true; _error = null; });
 
    try {
      final idParam = int.parse(widget.candidatureId);
      final apiData = await _service.getCandidatureById(idParam);
      
      final phaseActuelle = apiData['PhaseActuelle']?.toString().toLowerCase() ?? 'soumise';
      final createdStr = apiData['CreatedAt'];
      final dateSoumission = createdStr != null ? DateTime.tryParse(createdStr) ?? DateTime.now() : DateTime.now();
      final historiqueList = apiData['Historique'] as List? ?? [];
      
      final titre = apiData['Offre']?['Titre'] ?? 'Offre';
      final entreprise = apiData['Offre']?['Entreprise'] ?? 'Entreprise inconnue';
 
      final offreCreatedAtStr = apiData['Offre']?['CreatedAt'];
      final offreCreatedAtDate = offreCreatedAtStr != null ? DateTime.tryParse(offreCreatedAtStr) : null;
 
      CandidatureStatus statusEnum = CandidatureStatus.soumise;
      int progress = 20;
      
      int currentPhaseIndex = 0;
      switch (phaseActuelle) {
        case 'soumise': statusEnum = CandidatureStatus.soumise; progress = 20; currentPhaseIndex = 0; break;
        case 'examen_dossier': statusEnum = CandidatureStatus.examenRh; progress = 40; currentPhaseIndex = 1; break;
        case 'concours_ecrit': statusEnum = CandidatureStatus.concoursEcrit; progress = 60; currentPhaseIndex = 2; break;
        case 'entretien_oral': statusEnum = CandidatureStatus.concoursOral; progress = 80; currentPhaseIndex = 3; break;
        case 'admise': statusEnum = CandidatureStatus.admise; progress = 100; currentPhaseIndex = 4; break;
        case 'rejetee': statusEnum = CandidatureStatus.rejetee; progress = 100; currentPhaseIndex = 4; break;
        default: statusEnum = CandidatureStatus.soumise; progress = 20; currentPhaseIndex = 0; break;
      }
 
      // 💥 ALGO FINALISEE POUR RECADRAGE STIRCT : Seulement ces 5 cases fixes, quoi que retourne la db (pas de redondance UI !)
      List<TimelineEvent> dynamicTimeline = [];
      final allPathNames = ['soumise', 'examen_dossier', 'concours_ecrit', 'entretien_oral', 'finale'];
 
      for (int i = 0; i < allPathNames.length; i++) {
          String baseKey = allPathNames[i];
          
          List relevantHistory = historiqueList.where((h) {
              String hp = h['Phase']?.toString().toLowerCase() ?? '';
              if (baseKey == 'finale') return hp == 'admise' || hp == 'rejetee';
              return hp == baseKey;
          }).toList();
 
          // last empêchera 2 clics successifs (backoffice) de fausser la visibilité !
          Map? historyEntry = relevantHistory.isNotEmpty ? relevantHistory.last : null;
 
          String stepLabel = '';
          switch(baseKey) {
              case 'soumise': stepLabel = 'Candidature Soumise'; break;
              case 'examen_dossier': stepLabel = 'Examen du Dossier'; break;
              case 'concours_ecrit': stepLabel = 'Concours Écrit'; break;
              case 'entretien_oral': stepLabel = 'Entretien Oral'; break;
              case 'finale': 
                  stepLabel = (phaseActuelle == 'rejetee') ? 'Candidature Rejetée' : (phaseActuelle == 'admise' ? 'Décision Finale : Admise' : 'Décision Finale');
                  break;
          }
 
          bool isCurrent = false;
          bool isCompleted = false;
 
          // Chaque étape antérieure à sa positon actuele ETANT considérée Verte (Terminée) - Indéspensable meme si non enregistré un log . 
          if (i < currentPhaseIndex) {
              isCompleted = true; 
          } else if (i == currentPhaseIndex) {
              if (currentPhaseIndex == 4) { // on atteint bout du tunel (on a gagné on ne gagne plus !)
                  isCompleted = true; 
              } else {
                  isCurrent = true;  
              }
          }
 
          dynamicTimeline.add(TimelineEvent(
              phase: baseKey == 'finale' && phaseActuelle == 'rejetee' ? 'rejetee' : baseKey, // Transmis l'action rejetée par ce flag à application_timeline pour rouge
              label: stepLabel,
              // Faux horadatage (DateTime.2000) servira plus bas pour ne rien affiché si l'on vient tout bonement passé un index (Phase Passée) et ce de faèons gracieuse ! 
              date: historyEntry != null ? (DateTime.tryParse(historyEntry['Date'] ?? '') ?? DateTime.now()) : DateTime(2000), 
              commentaire: historyEntry != null && historyEntry['Commentaire'] != null ? historyEntry['Commentaire'].toString() : null, 
              isCompleted: isCompleted,
              isCurrent: isCurrent, 
          ));
      }
 
      final modelMappingToFrontEnd = CandidatureEnhanced(
        id: widget.candidatureId,
        offre: Offre(
          id: apiData['Offre']?['Id'] ?? 0, titre: titre, entreprise: entreprise, description: '', localisation: apiData['Offre']?['Localisation'] ?? 'Non communiquée', typeContrat: 'Non défini', secteur: 'Indéterminé', actif: true,
          createdAt: offreCreatedAtDate, 
        ),
        status: statusEnum,
        dateSoumission: dateSoumission,
        progressPercent: progress,
        phaseActuelle: phaseActuelle,
        timeline: dynamicTimeline,
        documentStatus: DocumentStatus(
            cvUploaded: true, cinUploaded: false, diplomeUploaded: true, photoUploaded: false, lettreMotivationUploaded: apiData['LettreMotivation'] != null, totalDocuments: 5, uploadedDocuments: 3, progressPercent: 60,
        ),
        insights: InsightsData(profileCompleteness: 75, tips: [], candidatsConcurrents: 0),
      );
 
      setState(() { _candidature = modelMappingToFrontEnd; _isLoading = false; });
    } catch (e) {
      setState(() { _error = 'Erreur Backend:\n$e'; _isLoading = false; });
    }
  }
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 0,
        title: const Text('Ma Candidature', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      ApplicationStatusCard(candidature: _candidature!),
                      const SizedBox(height: 16),
                      ApplicationTimeline(candidature: _candidature!),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
    );
  }
}