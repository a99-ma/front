
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/services/reclamation_service.dart';
import '../../../core/services/candidature_service.dart';
import '../../candidatures/widgets/submit_reclamation_dialog.dart';
 
class ReclamationsScreen extends StatefulWidget {
  const ReclamationsScreen({super.key});
 
  @override
  State<ReclamationsScreen> createState() => _ReclamationsScreenState();
}
 
class _ReclamationsScreenState extends State<ReclamationsScreen> {
  final ReclamationService _reclamationService = ReclamationService();
  final CandidatureService _candidatureService = CandidatureService();
 
  bool _loading = true;
  String? _error;
  List<dynamic> _reclamations = [];
 
  @override
  void initState() {
    super.initState();
    _loadReclamations();
  }
 
  Future<void> _loadReclamations() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _reclamationService.getMesReclamations();
      setState(() {
        _reclamations = data;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Impossible de charger vos réclamations.";
        _loading = false;
      });
    }
  }
 
  // ── Couleurs / libellés selon le statut ──────────────────────
  Color _statutColor(String statut) {
    switch (statut) {
      case 'resolue':
        return AppColors.success;
      case 'rejetee':
        return AppColors.danger;
      case 'en_traitement':
        return AppColors.info;
      default: // en_attente
        return AppColors.warning;
    }
  }
 
  String _statutLabel(String statut) {
    switch (statut) {
      case 'resolue':
        return 'Résolue';
      case 'rejetee':
        return 'Rejetée';
      case 'en_traitement':
        return 'En traitement';
      default:
        return 'En attente';
    }
  }
 
  IconData _statutIcon(String statut) {
    switch (statut) {
      case 'resolue':
        return Icons.check_circle_rounded;
      case 'rejetee':
        return Icons.cancel_rounded;
      case 'en_traitement':
        return Icons.hourglass_top_rounded;
      default:
        return Icons.schedule_rounded;
    }
  }
 
  String _formatDate(String? raw) {
    if (raw == null) return '';
    try {
      final date = DateTime.parse(raw).toLocal();
      return DateFormat('dd/MM/yyyy à HH:mm').format(date);
    } catch (_) {
      return raw;
    }
  }
 
  // ── Ouvrir le formulaire de création, après choix de la candidature ──
  Future<void> _onCreatePressed() async {
    HapticFeedback.lightImpact();
 
    List<dynamic> candidatures = [];
    try {
      candidatures = await _candidatureService.getMesCandidatures();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Impossible de récupérer vos candidatures."),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }
 
    if (candidatures.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Vous devez avoir postulé à une offre avant de pouvoir faire une réclamation.",
          ),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }
 
    if (!mounted) return;
 
    // Une seule candidature → on ouvre directement le formulaire
    if (candidatures.length == 1) {
      final id = candidatures.first['Id'] ?? candidatures.first['id'];
      _openSubmitDialog(int.tryParse(id.toString()) ?? 0);
      return;
    }
 
    // Plusieurs candidatures → on demande laquelle est concernée
    final selectedId = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CandidaturePickerSheet(candidatures: candidatures),
    );
 
    if (selectedId != null) {
      _openSubmitDialog(selectedId);
    }
  }
 
  void _openSubmitDialog(int candidatureId) {
    showDialog(
      context: context,
      builder: (_) => SubmitReclamationDialog(candidatureId: candidatureId),
    ).then((success) {
      if (success == true) {
        _loadReclamations();
      }
    });
  }
 
  Future<void> _confirmAndDelete(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer la réclamation ?'),
        content: const Text(
          'Cette action est définitive et ne peut pas être annulée.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
 
    if (confirmed != true) return;
 
    try {
      await _reclamationService.deleteReclamation(id);
 
      if (!mounted) return;
      Navigator.pop(context); // ferme la bottom sheet de détail
      setState(() {
        _reclamations.removeWhere((r) => (r['Id'] ?? r['id']) == id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Réclamation supprimée'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Impossible de supprimer la réclamation."),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }
 
  void _showDetail(Map<String, dynamic> r) {
    final statut = (r['Statut'] ?? r['statut'] ?? 'en_attente').toString();
    final offre = r['Offre'] ?? r['offre'];
    final id = int.tryParse((r['Id'] ?? r['id']).toString()) ?? 0;
 
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _statutColor(statut).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_statutIcon(statut), color: _statutColor(statut), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      (r['Objet'] ?? r['objet'] ?? '').toString(),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 46),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statutColor(statut).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statutLabel(statut),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _statutColor(statut),
                    ),
                  ),
                ),
              ),
              if (offre != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.work_outline_rounded, size: 18, color: AppColors.textGrey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "${offre['Titre'] ?? offre['titre'] ?? ''} — ${offre['Entreprise'] ?? offre['entreprise'] ?? ''}",
                          style: const TextStyle(fontSize: 13, color: AppColors.textGrey),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const Text(
                "Votre message",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textGrey),
              ),
              const SizedBox(height: 6),
              Text(
                (r['Message'] ?? r['message'] ?? '').toString(),
                style: const TextStyle(fontSize: 14, color: AppColors.textDark, height: 1.4),
              ),
              const SizedBox(height: 8),
              Text(
                _formatDate((r['CreatedAt'] ?? r['createdAt'])?.toString()),
                style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 12),
              const Text(
                "Réponse de l'équipe",
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textGrey),
              ),
              const SizedBox(height: 8),
              if ((r['ReponseAdmin'] ?? r['reponseAdmin']) != null &&
                  (r['ReponseAdmin'] ?? r['reponseAdmin']).toString().isNotEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary.withOpacity(0.15)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (r['ReponseAdmin'] ?? r['reponseAdmin']).toString(),
                        style: const TextStyle(fontSize: 14, color: AppColors.textDark, height: 1.4),
                      ),
                      if ((r['DateReponse'] ?? r['dateReponse']) != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _formatDate((r['DateReponse'] ?? r['dateReponse']).toString()),
                          style: const TextStyle(fontSize: 11, color: AppColors.textGrey),
                        ),
                      ],
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.hourglass_empty_rounded, size: 18, color: AppColors.textGrey),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Votre réclamation est en cours d'examen. Vous recevrez une réponse prochainement.",
                          style: TextStyle(fontSize: 13, color: AppColors.textGrey),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmAndDelete(id),
                  icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                  label: const Text(
                    'Supprimer la réclamation',
                    style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.danger),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
 
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Mes réclamations",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadReclamations,
        child: _buildBody(),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _onCreatePressed,
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          "Nouvelle réclamation",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
 
  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
 
    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Icon(Icons.error_outline_rounded, size: 48, color: AppColors.textGrey.withOpacity(0.5)),
          const SizedBox(height: 12),
          Center(
            child: Text(_error!, style: const TextStyle(color: AppColors.textGrey)),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _loadReclamations,
              child: const Text("Réessayer"),
            ),
          ),
        ],
      );
    }
 
    if (_reclamations.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 120),
          Icon(Icons.inbox_outlined, size: 56, color: AppColors.textGrey.withOpacity(0.4)),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              "Aucune réclamation",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textDark),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                "Vous n'avez encore soumis aucune réclamation concernant vos candidatures.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textGrey.withOpacity(0.8)),
              ),
            ),
          ),
        ],
      );
    }
 
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      itemCount: _reclamations.length,
      itemBuilder: (context, index) {
        final r = _reclamations[index] as Map<String, dynamic>;
        final statut = (r['Statut'] ?? r['statut'] ?? 'en_attente').toString();
        final offre = r['Offre'] ?? r['offre'];
        final hasReponse = (r['ReponseAdmin'] ?? r['reponseAdmin']) != null &&
            (r['ReponseAdmin'] ?? r['reponseAdmin']).toString().isNotEmpty;
 
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => _showDetail(r),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _statutColor(statut).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(_statutIcon(statut), color: _statutColor(statut), size: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            (r['Objet'] ?? r['objet'] ?? '').toString(),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AppColors.textGrey, size: 20),
                      ],
                    ),
                    if (offre != null) ...[
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.only(left: 38),
                        child: Text(
                          "${offre['Titre'] ?? offre['titre'] ?? ''} — ${offre['Entreprise'] ?? offre['entreprise'] ?? ''}",
                          style: TextStyle(fontSize: 12, color: AppColors.textGrey.withOpacity(0.9)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.only(left: 38),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: _statutColor(statut).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _statutLabel(statut),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: _statutColor(statut),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (hasReponse)
                            const Row(
                              children: [
                                Icon(Icons.mark_chat_read_rounded, size: 13, color: AppColors.success),
                                SizedBox(width: 3),
                                Text(
                                  "Réponse reçue",
                                  style: TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          const Spacer(),
                          Text(
                            _formatDate((r['CreatedAt'] ?? r['createdAt'])?.toString()),
                            style: TextStyle(fontSize: 10, color: AppColors.textGrey.withOpacity(0.7)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
 
// ══════════════════════════════════════════════════════════════
// BOTTOM SHEET — Choix de la candidature concernée
// ══════════════════════════════════════════════════════════════
class _CandidaturePickerSheet extends StatelessWidget {
  final List<dynamic> candidatures;
 
  const _CandidaturePickerSheet({required this.candidatures});
 
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Quelle candidature est concernée ?",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: candidatures.length,
              itemBuilder: (context, index) {
                final c = candidatures[index] as Map<String, dynamic>;
                final offre = c['Offre'] ?? c['offre'] ?? {};
                final id = c['Id'] ?? c['id'];
 
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    leading: const Icon(Icons.work_outline_rounded, color: AppColors.primary),
                    title: Text(
                      (offre['Titre'] ?? offre['titre'] ?? 'Offre').toString(),
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    subtitle: Text(
                      (offre['Entreprise'] ?? offre['entreprise'] ?? '').toString(),
                      style: const TextStyle(fontSize: 12),
                    ),
                    onTap: () {
                      final parsedId = int.tryParse(id.toString()) ?? 0;
                      Navigator.pop(context, parsedId);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}