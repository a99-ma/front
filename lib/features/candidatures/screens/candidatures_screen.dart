// lib/features/candidatures/screens/candidatures_screen.dart

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/candidature_service.dart';
import '../../../core/services/reclamation_service.dart';

class CandidaturesScreen extends StatefulWidget {
  const CandidaturesScreen({super.key});

  @override
  State<CandidaturesScreen> createState() => _CandidaturesScreenState();
}

class _CandidaturesScreenState extends State<CandidaturesScreen>
    with SingleTickerProviderStateMixin {
  final _candidatureService = CandidatureService();
  final _reclamationService = ReclamationService();

  List<dynamic> _candidatures = [];
  bool _isLoading = true;
  String? _error;

  int? _hoveredCardIndex;

  final TextEditingController _searchController = TextEditingController();
  bool _showFilters = false;
  String? _selectedVille;
  String? _selectedStatut;

  late AnimationController _filterController;
  late Animation<double> _filterAnim;

  static const _villes = [
    'Casablanca', 'Rabat', 'Marrakech', 'Fès', 'Tanger',
    'Agadir', 'Meknès', 'Oujda', 'Kénitra', 'Tétouan', 'Safi',
    'Salé', 'Beni Mellal', 'Nador', 'Khouribga', 'El Jadida',
    'Berrechid', 'Settat', 'Taza', 'Al Hoceïma', 'Essaouira',
    'Khemisset', 'Guelmim', 'Laâyoune', 'Dakhla', 'Ouarzazate',
    'Taroudant', 'Tiznit', 'Errachidia', 'Mohammedia', 'Chefchaouen',
  ];

  static const _statuts = [
    'Soumise', 'Examen du dossier', 'Concours écrit', 'Entretien oral', 'Admise', 'Rejetée'
  ];

  @override
  void initState() {
    super.initState();
    _filterController = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 280),
    );
    _filterAnim = CurvedAnimation(parent: _filterController, curve: Curves.easeInOut);
    _loadCandidatures();

    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _loadCandidatures(); });
  }

  @override
  void dispose() {
    _filterController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCandidatures() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final candidatures = await _candidatureService.getMesCandidatures();
      if (!mounted) return;
      setState(() { _candidatures = candidatures; _isLoading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  List<dynamic> get _candidaturesFiltrees {
    return _candidatures.where((c) {
      final offre = c['Offre'] ?? {};
      final q = _searchController.text.toLowerCase();
      final matchSearch = q.isEmpty || (offre['Titre'] ?? '').toString().toLowerCase().contains(q);

      final matchVille = _selectedVille == null || offre['Localisation'] == _selectedVille;

      final phase = (c['PhaseActuelle']?.toString().toLowerCase() ?? '');
      bool matchStatut = true;
      if (_selectedStatut != null) {
        if (_selectedStatut == 'Soumise') matchStatut = phase == 'soumise';
        else if (_selectedStatut == 'Examen du dossier') matchStatut = phase == 'examen_dossier';
        else if (_selectedStatut == 'Concours écrit') matchStatut = phase == 'concours_ecrit';
        else if (_selectedStatut == 'Entretien oral') matchStatut = phase == 'entretien_oral';
        else if (_selectedStatut == 'Admise') matchStatut = phase == 'admise';
        else if (_selectedStatut == 'Rejetée') matchStatut = phase == 'rejetee';
      }
      return matchSearch && matchVille && matchStatut;
    }).toList();
  }

  bool get _hasActiveFilters => _selectedVille != null || _selectedStatut != null;

  void _toggleFilters() {
    setState(() => _showFilters = !_showFilters);
    _showFilters ? _filterController.forward() : _filterController.reverse();
  }

  void _resetFilters() => setState(() { _selectedVille = null; _selectedStatut = null; });

  Future<void> _deleteCandidature(int id) async {
    try {
      await _candidatureService.deleteCandidature(id);
      _loadCandidatures();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Candidature supprimée'), backgroundColor: AppColors.primary));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red));
    }
  }

  void _supprimerCandidature(int id) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer la candidature'),
        content: const Text('Cette action est irréversible. Confirmer la suppression ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger, foregroundColor: Colors.white),
            onPressed: () { Navigator.pop(ctx); _deleteCandidature(id); }, child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(children: [ _buildAppBar(), _buildFilterPanel(), _buildResultsBar(), Expanded(child: _buildBody()) ]),
    );
  }

  Widget _buildAppBar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0F2460), Color(0xFF1E40AF), Color(0xFF3B82F6)]),
      ),
      padding: const EdgeInsets.fromLTRB(16, 56, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Mes Candidatures', style: TextStyle(color: AppColors.textLight, fontSize: 22, fontWeight: FontWeight.w800)),
              const Spacer(),
              GestureDetector(
                onTap: _toggleFilters,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(color: _hasActiveFilters ? AppColors.accent : AppColors.textLight.withOpacity(0.15), borderRadius: BorderRadius.circular(12), border: Border.all(color: _hasActiveFilters ? AppColors.accent : AppColors.textLight.withOpacity(0.3))),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_showFilters ? Icons.filter_list_off_rounded : Icons.filter_list_rounded, color: _hasActiveFilters ? AppColors.textDark : AppColors.textLight, size: 18),
                      const SizedBox(width: 6),
                      Text(_hasActiveFilters ? 'Filtré' : 'Filtres', style: TextStyle(color: _hasActiveFilters ? AppColors.textDark : AppColors.textLight, fontSize: 13, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 48, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: TextField(
              controller: _searchController, onChanged: (_) => setState(() {}), style: const TextStyle(color: AppColors.textDark, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Rechercher par poste...', hintStyle: const TextStyle(color: AppColors.textGrey, fontSize: 14),
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textGrey, size: 20),
                suffixIcon: _searchController.text.isNotEmpty ? IconButton(icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textGrey), onPressed: () { _searchController.clear(); setState(() {}); }) : null,
                border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPanel() {
    return SizeTransition(
      sizeFactor: _filterAnim, axisAlignment: -1,
      child: FadeTransition(
        opacity: _filterAnim,
        child: Container(
          color: Colors.white, padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Affiner la vue', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                  if (_hasActiveFilters) GestureDetector(onTap: _resetFilters, child: const Text('Réinitialiser', style: TextStyle(color: AppColors.info, fontSize: 12, fontWeight: FontWeight.w600))),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _buildDropdown(label: 'Ville', icon: Icons.location_on_outlined, value: _selectedVille, items: _villes, onChanged: (v) => setState(() => _selectedVille = v), hint: 'Toutes')),
                  const SizedBox(width: 8),
                  Expanded(child: _buildDropdown(label: 'Statut de candidature', icon: Icons.checklist_rounded, value: _selectedStatut, items: _statuts, onChanged: (v) => setState(() => _selectedStatut = v), hint: 'Tous les statuts')),
                ],
              ),
              if (_hasActiveFilters) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: [
                    if (_selectedVille != null) _ActiveBadge(label: _selectedVille!, onRemove: () => setState(() => _selectedVille = null)),
                    if (_selectedStatut != null) _ActiveBadge(label: _selectedStatut!, onRemove: () => setState(() => _selectedStatut = null)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown({required String label, required IconData icon, required String? value, required List<String> items, required Function(String?) onChanged, required String hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textGrey, letterSpacing: 0.8)),
        const SizedBox(height: 6),
        Container(
          height: 42, padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: value != null ? AppColors.textDark : const Color(0xFFE2E8F0), width: value != null ? 1.5 : 1)),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value, isExpanded: true, icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppColors.textGrey, size: 18), style: const TextStyle(fontSize: 12, color: AppColors.textDark), dropdownColor: Colors.white, borderRadius: BorderRadius.circular(12),
              hint: Row(children: [Icon(icon, size: 13, color: AppColors.textGrey), const SizedBox(width: 4), Flexible(child: Text(hint, style: const TextStyle(fontSize: 11, color: AppColors.textGrey, overflow: TextOverflow.ellipsis)))]),
              items: items.map((item) => DropdownMenuItem(value: item, child: Text(item, style: const TextStyle(fontSize: 12)))).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultsBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(children: [Text('${_candidaturesFiltrees.length} candidature(s) affichée(s)', style: const TextStyle(fontSize: 13, color: AppColors.textGrey, fontWeight: FontWeight.w500))]),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: AppColors.danger.withOpacity(0.7)),
            const SizedBox(height: 16), const Text('Erreur de chargement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textDark)),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8), child: Text(_error ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textGrey), textAlign: TextAlign.center)),
            ElevatedButton.icon(onPressed: _loadCandidatures, icon: const Icon(Icons.refresh), label: const Text('Réessayer'), style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white)),
          ],
        ),
      );
    }
    
    final liste = _candidaturesFiltrees;

    if (liste.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 80, color: AppColors.textGrey.withOpacity(0.3)),
            const SizedBox(height: 16),
            Text((_hasActiveFilters || _searchController.text.isNotEmpty) ? 'Aucun résultat trouvé' : 'Aucune candidature déposée', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.textDark)),
            const SizedBox(height: 8),
            if (_hasActiveFilters) ...[const SizedBox(height: 16), ElevatedButton(onPressed: _resetFilters, style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white), child: const Text("Effacer les Filtres"))]
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCandidatures,
      color: AppColors.accent,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 16),
        itemCount: liste.length,
        itemBuilder: (context, index) {
          final c = liste[index];
          final isTerminee = c['PhaseActuelle'] == 'admise' || c['PhaseActuelle'] == 'rejetee';

          return MouseRegion(
            onEnter: (_) => setState(() => _hoveredCardIndex = index),
            onExit: (_) => setState(() => _hoveredCardIndex = null),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 12),
              transform: Matrix4.identity()..scale(_hoveredCardIndex == index ? 1.02 : 1.0),
              child: _CandidatureCard(
                candidature: c,
                isHovered: _hoveredCardIndex == index,
                onTap: () { Navigator.pushNamed(context, '/application-hub', arguments: c['Id'].toString()); },
                onDelete: isTerminee ? () => _supprimerCandidature(c['Id']) : null,
                onShowDetail: () => _showDetail(context, c),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showDetail(BuildContext context, dynamic c) {
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.7, minChildSize: 0.4, maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(
            children: [
              Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              Expanded(
                child: ListView(
                  controller: scrollController, padding: const EdgeInsets.all(24),
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52, height: 52,
                          decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.primary, AppColors.secondary]), borderRadius: BorderRadius.circular(14)),
                          child: Center(child: Text((c['Offre']?['Entreprise'] ?? '??').toString().substring(0, 2).toUpperCase(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white))),
                        ),
                        const SizedBox(width: 14),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(c['Offre']?['Titre'] ?? 'Offre inconnue', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textDark)), Text(c['Offre']?['Entreprise'] ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textGrey))])),
                      ],
                    ),
                    const SizedBox(height: 24), const Divider(height: 1), const SizedBox(height: 20),

                    _buildRecruitmentTimeline(c),

                    const SizedBox(height: 24), const Divider(height: 1),
                    const SizedBox(height: 30) // Plus d'historique en redondance bas puisqu'on les log bien aux etape . !
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✨ LA TIMELINE DU BAS COMPLETEMENT CALIBREE MATHEMATHIQUE DE BAS 
  Widget _buildRecruitmentTimeline(dynamic c) {
    final phaseActuelle = c['PhaseActuelle']?.toString().toLowerCase() ?? 'soumise';
    
    int currentPhaseIndex = 0;
    switch(phaseActuelle) {
      case 'soumise': currentPhaseIndex = 0; break;
      case 'examen_dossier': currentPhaseIndex = 1; break;
      case 'concours_ecrit': currentPhaseIndex = 2; break;
      case 'entretien_oral': currentPhaseIndex = 3; break;
      case 'admise': 
      case 'rejetee': currentPhaseIndex = 4; break;
      default: currentPhaseIndex = 0; break;
    }

    final allPathNames = ['soumise', 'examen_dossier', 'concours_ecrit', 'entretien_oral', 'admission'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Suivi du processus', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark)),
        const SizedBox(height: 16),

        ...allPathNames.asMap().entries.map((entry) {
          int i = entry.key;
          String keyStr = entry.value;

          String titreText = "";
          switch(keyStr){
             case 'soumise': titreText="Candidature Soumise"; break;
             case 'examen_dossier': titreText="Examen du Dossier"; break;
             case 'concours_ecrit': titreText="Concours Écrit"; break;
             case 'entretien_oral': titreText="Entretien Oral"; break;
             case 'admission': titreText=(phaseActuelle == 'rejetee') ? "Candidature Rejetée" : (phaseActuelle == 'admise' ? "Décision Finale: Admise" : "Décision Finale"); break;
          }

          bool isCurrent = false;
          bool isCompleted = false;

          if (i < currentPhaseIndex) {
              isCompleted = true; // Pasées = VERT!! (terminés, donc success)
          } else if (i == currentPhaseIndex) {
              if (currentPhaseIndex == 4) isCompleted = true; // phase finale touchée = Vert/ouRouge depend du mot "admise / reejettée
              else isCurrent = true;  
          }
          
          return _TimelineStep(
            number: i,
            title: titreText, 
            status: isCurrent ? EtapeStatus.active : (isCompleted ? (phaseActuelle=='rejetee' && i==4 ? EtapeStatus.failed : EtapeStatus.completed) : EtapeStatus.pending),
            isLast: i == allPathNames.length - 1
          );

        }).toList(),
      ],
    );
  }
}

class _ActiveBadge extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;
  const _ActiveBadge({required this.label, required this.onRemove});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: AppColors.textDark.withOpacity(0.08), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.textDark.withOpacity(0.25))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textDark)),
          const SizedBox(width: 6),
          GestureDetector(onTap: onRemove, child: const Icon(Icons.close_rounded, size: 14, color: AppColors.textDark)),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// ENUM POUR LES STATUTS D'ÉTAPE Modal  
// ══════════════════════════════════════════════════════════════
enum EtapeStatus { pending, active, completed, failed }

// ══════════════════════════════════════════════════════════════
// WIDGET TIMELINE STEP (Modal de détails bas)
// ══════════════════════════════════════════════════════════════
class _TimelineStep extends StatelessWidget {
  final int number;
  final String title;
  final EtapeStatus status;
  final bool isLast;

  const _TimelineStep({required this.number, required this.title, required this.status, required this.isLast});

  Color _getStatusColor() {
    switch (status) {
      case EtapeStatus.completed: return AppColors.success; 
      case EtapeStatus.active: return AppColors.primary;
      case EtapeStatus.failed: return AppColors.danger;
      case EtapeStatus.pending: return Colors.grey.shade400;
    }
  }

  IconData _getStatusIcon() {
    switch (status) {
      case EtapeStatus.completed: return Icons.check;
      case EtapeStatus.active: return Icons.circle; // cercle creux bleu en base app.
      case EtapeStatus.failed: return Icons.close;
      case EtapeStatus.pending: return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getStatusColor();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24, height: 24, // Leger et flat design comme un checkpoint d'apple app ! 
              decoration: BoxDecoration(color: status == EtapeStatus.active ? color : (status == EtapeStatus.pending ? Colors.grey.shade300 : color), shape: BoxShape.circle),
              child: Center(child: Icon(_getStatusIcon(), size: 12, color: status == EtapeStatus.pending ? Colors.transparent : Colors.white)),
            ),
            if (!isLast) Container(width: 2, height: 40, color: status == EtapeStatus.completed ? AppColors.success.withOpacity(0.5) : Colors.grey.shade200),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: status == EtapeStatus.pending ? AppColors.textGrey : (status == EtapeStatus.failed ? AppColors.danger : (status== EtapeStatus.completed ? AppColors.success : AppColors.primary)))),
                    if (status == EtapeStatus.active) ...[
                      const SizedBox(width: 6),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(10)), child: const Text('Actuel', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.textDark))),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════
// WIDGET CARTE CANDIDATURE LIGNE HORIZONTALES
// ══════════════════════════════════════════════════════════════
class _CandidatureCard extends StatelessWidget {
  final dynamic candidature;
  final bool isHovered;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final VoidCallback onShowDetail;

  const _CandidatureCard({required this.candidature, required this.isHovered, required this.onTap, this.onDelete, required this.onShowDetail});

  String _getPhaseLabel(String? phase) {
    switch (phase?.toString().toLowerCase()) {
      case 'soumise': return 'Soumise';
      case 'examen_dossier': return 'Examen du dossier';
      case 'concours_ecrit': return 'Concours écrit';
      case 'entretien_oral': return 'Entretien oral';
      case 'admise': return 'Admise';
      case 'rejetee': return 'Rejetée';
      default: return phase ?? 'Inconnue';
    }
  }

  Color _getPhaseColor(String? phase) {
    switch (phase?.toString().toLowerCase()) {
      case 'soumise': return AppColors.primary;
      case 'examen_dossier': return Colors.orange; 
      case 'concours_ecrit': return AppColors.info;
      case 'entretien_oral': return Colors.purple;
      case 'admise': return AppColors.success;
      case 'rejetee': return AppColors.danger;
      default: return AppColors.textGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final offre = candidature['Offre'] ?? {};
    final phase = candidature['PhaseActuelle']?.toString();
    final dateCandidature = candidature['DateCandidature'] != null ? DateTime.tryParse(candidature['DateCandidature']) : DateTime.now();

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isHovered ? Colors.white : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isHovered ? AppColors.primary.withOpacity(0.3) : Colors.transparent, width: isHovered ? 2 : 1),
          boxShadow: isHovered ? [BoxShadow(color: AppColors.primary.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 8))] : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [AppColors.primary, AppColors.secondary]), borderRadius: BorderRadius.circular(12)),
                  child: Center(child: Text((offre['Entreprise'] ?? '?').toString().substring(0, 2).toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(offre['Titre'] ?? 'Offre inconnue', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: isHovered ? AppColors.primary : AppColors.textDark), maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(offre['Entreprise'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
                    ],
                  ),
                ),
                if (onDelete != null) IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.danger, size: 20), onPressed: onDelete, tooltip: 'Supprimer'),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textGrey),
                const SizedBox(width: 4),
                Text(offre['Localisation'] ?? '', style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
                const SizedBox(width: 16),
                const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textGrey),
                const SizedBox(width: 4),
                Text(dateCandidature != null ? '${dateCandidature.day.toString().padLeft(2, '0')}/${dateCandidature.month.toString().padLeft(2, '0')}/${dateCandidature.year}' : '', style: const TextStyle(fontSize: 12, color: AppColors.textGrey)),
              ],
            ),
            const SizedBox(height: 16), 
            _buildMiniTimeline(phase),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniTimeline(String? phase) {
    final etapes = ['soumise', 'examen_dossier', 'concours_ecrit', 'entretien_oral', 'finale'];
    final currentPhase = phase?.toString().toLowerCase() ?? 'soumise';
    
    int currentIndex = 0;
    bool isRejetee = false;
    bool isAdmise = false;

    switch(currentPhase) {
      case 'soumise': currentIndex = 0; break;
      case 'examen_dossier': currentIndex = 1; break;
      case 'concours_ecrit': currentIndex = 2; break;
      case 'entretien_oral': currentIndex = 3; break;
      case 'admise': currentIndex = 4; isAdmise = true; break;
      case 'rejetee': currentIndex = 4; isRejetee = true; break;
      default: currentIndex = 0; break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (int i = 0; i < etapes.length; i++) ...[
              Expanded( 
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: i < currentIndex 
                        ? AppColors.success   // ETAPES PASSÉE = VERT !
                        : (i == currentIndex  // ETAPES COURANTE = ?
                             ? (isRejetee ? AppColors.danger : (isAdmise ? AppColors.success : AppColors.accent))
                             : Colors.grey.shade300), // PAS ATTEINTE = GRIS.
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (i < etapes.length - 1) const SizedBox(width: 4),
            ],
          ],
        ),
        const SizedBox(height: 10), 
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
             Row(
                children: [
                    const Text('Phase : ', style: TextStyle(fontSize: 12, color: AppColors.textGrey)),
                    Text(
                      _getPhaseLabel(phase), 
                      style: TextStyle(
                        fontSize: 12, 
                        fontWeight: FontWeight.w600, 
                        color: isRejetee ? AppColors.danger : (isAdmise ? AppColors.success : _getPhaseColor(phase))
                      )
                    ),
                ]
             ),
             GestureDetector(
                onTap: onShowDetail,
                child: const Text('Voir historique →', style: TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w500)),
             ),
          ]
        ),
      ]
    );
  }
}