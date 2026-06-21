// lib/features/candidatures/widgets/application_timeline.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart'; 
import '../../../shared/candidature_enhanced.dart';

class ApplicationTimeline extends StatelessWidget {
  final CandidatureEnhanced candidature;

  const ApplicationTimeline({super.key, required this.candidature});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 20, offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.timeline_rounded, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              const Text('Parcours de recrutement', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark)),
            ],
          ),
          const SizedBox(height: 24),
          ...List.generate(
            candidature.timeline.length,
            (index) => _buildTimelineItem(event: candidature.timeline[index], isLast: index == candidature.timeline.length - 1),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({required TimelineEvent event, required bool isLast}) {
    final isCompleted = event.isCompleted;
    final isCurrent = event.isCurrent;
    final isRejectedEvent = event.phase == 'rejetee';

    // ✨ Toujours VERT à moins d'être Le bloc specifique à 'Rejected'
    Color stepColor = Colors.grey.shade300;
    if (isCurrent) {
        stepColor = AppColors.primary;
    } else if (isCompleted) {
        if (isRejectedEvent) {
            stepColor = AppColors.danger; 
        } else {
            stepColor = AppColors.success; 
        }
    }

    // Savoir la validation d'Evenements du Vrais Historique Database SQL.
    bool hasHappened = isCompleted || isCurrent;
    bool hasRealDate = event.date.year > 2000;
    bool hasComment = event.commentaire != null && event.commentaire!.isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              width: isCurrent ? 20 : 16, height: isCurrent ? 20 : 16,
              decoration: BoxDecoration(
                color: stepColor,
                shape: BoxShape.circle,
                boxShadow: isCurrent ? [BoxShadow(color: stepColor.withOpacity(0.4), blurRadius: 8, spreadRadius: 2)] : null,
              ),
              child: isCompleted ? (isRejectedEvent ? const Icon(Icons.close, size:10, color: Colors.white) : const Icon(Icons.check, size: 10, color: Colors.white)) : null,
            ),
            if (!isLast)
              Container(
                width: 2, 
                // Adaptable length pour relier bien aligné.  
                height: hasHappened ? ((hasComment ? 90.0 : 0.0) + (hasRealDate ? 56.0 : 42.0)) : 48.0, 
                color: isCompleted ? stepColor.withOpacity(0.5) : Colors.grey.shade200, // C'est fait expre la transition entre Vert (Ex. réussi !) Vers sa target line , Vert ou rouge! Super Design ! 
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: EdgeInsets.fromLTRB(16, isCurrent ? 14 : 0, 16, isCurrent ? 14 : 0),
            decoration: BoxDecoration(
              color: isCurrent ? AppColors.primary.withOpacity(0.04) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: isCurrent ? Border.all(color: AppColors.primary.withOpacity(0.2), width: 1.5) : Border.all(color: Colors.transparent),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      event.label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                        color: isCompleted
                            ? (isRejectedEvent ? AppColors.danger : AppColors.success)
                            : isCurrent
                                ? AppColors.primary
                                : Colors.grey.shade600,
                      ),
                    ),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(8)),
                        child: const Text('Actuel', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary)),
                      ),
                  ],
                ),
                
                if (hasHappened && hasRealDate) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.calendar_today_outlined, size: 12, color: Colors.grey.shade500),
                      const SizedBox(width: 4),
                      Text(
                         DateFormat("dd MMM yyyy - HH:mm").format(event.date),
                         style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ],
                
                // ✒ L'EXAMEN SPECIFIQUE DES COMMENTAIRE RECUREUR C# 
                if (hasHappened && hasComment) ...[
                   const SizedBox(height: 8),
                   Container(
                     width: double.infinity,
                     padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                     decoration: BoxDecoration(
                       color: stepColor.withOpacity(0.08),
                       borderRadius: BorderRadius.circular(6),
                       border: Border(left: BorderSide(color: stepColor, width: 3)),
                     ),
                     child: Text(
                        event.commentaire!.trim(),
                        style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic, color: AppColors.textDark.withOpacity(0.7)),
                     ),
                   ),
                ]
                
              ],
            ),
          ),
        ),
      ],
    );
  }
}