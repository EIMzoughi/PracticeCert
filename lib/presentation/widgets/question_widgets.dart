import 'package:flutter/material.dart';

import '../../data/models/question_bank.dart';
import '../theme/app_theme.dart';

/// Small pill shown next to the explanation for answers that are not fully
/// verified. Returns an empty widget for verified/corrected questions.
class VerificationBadge extends StatelessWidget {
  final VerificationStatus status;

  const VerificationBadge({super.key, required this.status});

  static ({String label, String tooltip, IconData icon, Color color})? infoFor(
      VerificationStatus status) {
    switch (status) {
      case VerificationStatus.disputed:
        return (
          label: 'Disputed',
          tooltip: 'The correct answer to this question is debated.',
          icon: Icons.gavel,
          color: AppTheme.accentOrange,
        );
      case VerificationStatus.reviewerProposed:
        return (
          label: 'Reviewer answer',
          tooltip: 'This answer was not in the original source; '
              'it was supplied by a reviewer.',
          icon: Icons.rate_review_outlined,
          color: AppTheme.primaryColor,
        );
      case VerificationStatus.unverifiable:
        return (
          label: 'Unverifiable',
          tooltip: 'An exhibit this question depends on is missing '
              'from the source.',
          icon: Icons.image_not_supported_outlined,
          color: Colors.blueGrey,
        );
      case VerificationStatus.verified:
      case VerificationStatus.corrected:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = infoFor(status);
    if (info == null) return const SizedBox.shrink();
    return Tooltip(
      message: info.tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: info.color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: info.color.withOpacity(0.6)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(info.icon, size: 14, color: info.color),
            const SizedBox(width: 4),
            Text(
              info.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: info.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One-line description under the badge, plus the dispute note(s) for
/// disputed questions (other correction notes are audit history, not shown).
class VerificationDetails extends StatelessWidget {
  final Question question;

  const VerificationDetails({super.key, required this.question});

  @override
  Widget build(BuildContext context) {
    final info = VerificationBadge.infoFor(question.verificationStatus);
    if (info == null) return const SizedBox.shrink();

    final details = question.isDisputed
        ? question.disputeNotes
            .map((n) => n.detail.trim())
            .where((d) => d.isNotEmpty)
            .toList()
        : const <String>[];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: info.color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VerificationBadge(status: question.verificationStatus),
          const SizedBox(height: 8),
          Text(info.tooltip, style: Theme.of(context).textTheme.bodyMedium),
          for (final d in details) ...[
            const SizedBox(height: 6),
            Text(
              d,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ],
      ),
    );
  }
}

/// Styled box for the "Reviewer note:" paragraph of an explanation.
class ReviewerNoteBox extends StatelessWidget {
  final String note;

  const ReviewerNoteBox({super.key, required this.note});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.rate_review_outlined, size: 18, color: color),
              const SizedBox(width: 6),
              Text(
                'Reviewer note',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(note, style: Theme.of(context).textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// "Select N" hint for multiple-select questions.
class SelectCountHint extends StatelessWidget {
  final int selectCount;
  final int selectedCount;

  const SelectCountHint({
    super.key,
    required this.selectCount,
    required this.selectedCount,
  });

  @override
  Widget build(BuildContext context) {
    final tooMany = selectedCount > selectCount;
    final done = selectedCount == selectCount;
    final color = tooMany
        ? AppTheme.accentRed
        : done
            ? AppTheme.accentGreen
            : Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Icon(Icons.checklist, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          'Select $selectCount  ·  $selectedCount selected'
          '${tooMany ? ' (too many)' : ''}',
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
