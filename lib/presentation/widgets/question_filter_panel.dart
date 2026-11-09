import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/question_bank.dart';
import '../../data/services/question_selection.dart';
import '../providers/exam_providers.dart';

/// Domain / difficulty / topic & service / "hide disputed" filters.
/// Reads and writes [questionFilterProvider].
class QuestionFilterPanel extends ConsumerWidget {
  const QuestionFilterPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(questionRepositoryProvider);
    final filter = ref.watch(questionFilterProvider);
    final matching = ref.watch(filteredQuestionsProvider).length;
    void update(QuestionFilter f) =>
        ref.read(questionFilterProvider.notifier).state = f;

    Set<T> toggled<T>(Set<T> set, T value) {
      final next = Set<T>.of(set);
      if (!next.remove(value)) next.add(value);
      return next;
    }

    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$matching questions match',
                    style: textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (!filter.isEmpty)
                  TextButton(
                    onPressed: () => update(const QuestionFilter()),
                    child: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Domain', style: textTheme.bodyMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final d in repo.domains)
                  FilterChip(
                    label: Text('${d.name} (${d.examWeightPercent}%)'),
                    selected: filter.domainIds.contains(d.domainId),
                    onSelected: (_) => update(filter.copyWith(
                        domainIds: toggled(filter.domainIds, d.domainId))),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Difficulty', style: textTheme.bodyMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final level in Difficulty.values)
                  FilterChip(
                    label: Text(level.label),
                    selected: filter.difficulties.contains(level),
                    onSelected: (_) => update(filter.copyWith(
                        difficulties: toggled(filter.difficulties, level))),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text('Topics & services', style: textTheme.bodyMedium),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text('Choose'),
                  onPressed: () async {
                    final result = await showDialog<_SubjectSelection>(
                      context: context,
                      builder: (_) => _SubjectPickerDialog(
                        topics: repo.topics,
                        services: repo.services,
                        initial: _SubjectSelection(
                            filter.topics, filter.services),
                      ),
                    );
                    if (result != null) {
                      update(filter.copyWith(
                          topics: result.topics, services: result.services));
                    }
                  },
                ),
              ],
            ),
            if (filter.topics.isEmpty && filter.services.isEmpty)
              Text('Any', style: textTheme.bodySmall)
            else
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final s in filter.services)
                    InputChip(
                      avatar: const Icon(Icons.cloud_outlined, size: 16),
                      label: Text(s),
                      onDeleted: () => update(filter.copyWith(
                          services: toggled(filter.services, s))),
                    ),
                  for (final t in filter.topics)
                    InputChip(
                      avatar: const Icon(Icons.label_outline, size: 16),
                      label: Text(t),
                      onDeleted: () => update(
                          filter.copyWith(topics: toggled(filter.topics, t))),
                    ),
                ],
              ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Hide disputed questions'),
              subtitle: const Text('Skip questions whose answer is debated'),
              value: filter.hideDisputed,
              onChanged: (v) => update(filter.copyWith(hideDisputed: v)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectSelection {
  final Set<String> topics;
  final Set<String> services;
  const _SubjectSelection(this.topics, this.services);
}

/// Searchable multi-select over services and topics.
class _SubjectPickerDialog extends StatefulWidget {
  final List<String> topics;
  final List<String> services;
  final _SubjectSelection initial;

  const _SubjectPickerDialog({
    required this.topics,
    required this.services,
    required this.initial,
  });

  @override
  State<_SubjectPickerDialog> createState() => _SubjectPickerDialogState();
}

class _SubjectPickerDialogState extends State<_SubjectPickerDialog> {
  late final Set<String> _topics = Set.of(widget.initial.topics);
  late final Set<String> _services = Set.of(widget.initial.services);
  String _query = '';

  bool _match(String s) => s.toLowerCase().contains(_query.toLowerCase());

  @override
  Widget build(BuildContext context) {
    final services = widget.services.where(_match).toList();
    final topics = widget.topics.where(_match).toList();
    final header = Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
        );

    return AlertDialog(
      title: const Text('Topics & services'),
      content: SizedBox(
        width: 480,
        height: 480,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search, e.g. S3, VPC, Aurora',
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  if (services.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('Services (${services.length})', style: header),
                    ),
                  for (final s in services)
                    CheckboxListTile(
                      dense: true,
                      title: Text(s),
                      value: _services.contains(s),
                      onChanged: (v) => setState(
                          () => v! ? _services.add(s) : _services.remove(s)),
                    ),
                  if (topics.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text('Topics (${topics.length})', style: header),
                    ),
                  for (final t in topics)
                    CheckboxListTile(
                      dense: true,
                      title: Text(t),
                      value: _topics.contains(t),
                      onChanged: (v) => setState(
                          () => v! ? _topics.add(t) : _topics.remove(t)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() {
            _topics.clear();
            _services.clear();
          }),
          child: const Text('Clear all'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, _SubjectSelection(_topics, _services)),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
