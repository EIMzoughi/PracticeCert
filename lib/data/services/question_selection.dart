import 'dart:math';

import '../models/question_bank.dart';

/// User-selected filters for building a quiz. Empty sets mean "no filter".
class QuestionFilter {
  final Set<int> domainIds;
  final Set<Difficulty> difficulties;

  /// Matches a question whose `topic` is in this set.
  final Set<String> topics;

  /// Matches a question that lists at least one of these in `services`.
  final Set<String> services;

  final bool hideDisputed;

  const QuestionFilter({
    this.domainIds = const {},
    this.difficulties = const {},
    this.topics = const {},
    this.services = const {},
    this.hideDisputed = false,
  });

  bool get isEmpty =>
      domainIds.isEmpty &&
      difficulties.isEmpty &&
      topics.isEmpty &&
      services.isEmpty &&
      !hideDisputed;

  QuestionFilter copyWith({
    Set<int>? domainIds,
    Set<Difficulty>? difficulties,
    Set<String>? topics,
    Set<String>? services,
    bool? hideDisputed,
  }) =>
      QuestionFilter(
        domainIds: domainIds ?? this.domainIds,
        difficulties: difficulties ?? this.difficulties,
        topics: topics ?? this.topics,
        services: services ?? this.services,
        hideDisputed: hideDisputed ?? this.hideDisputed,
      );

  bool matches(Question q) {
    if (!q.isQuizEligible) return false;
    if (hideDisputed && q.isDisputed) return false;
    if (domainIds.isNotEmpty && !domainIds.contains(q.domainId)) return false;
    if (difficulties.isNotEmpty && !difficulties.contains(q.difficulty)) {
      return false;
    }
    // Topics and services are one "subject" filter: a question passes if it
    // matches any selected topic OR any selected service.
    if (topics.isNotEmpty || services.isNotEmpty) {
      final topicHit = topics.contains(q.topic);
      final serviceHit = q.services.any(services.contains);
      if (!topicHit && !serviceHit) return false;
    }
    return true;
  }

  /// Applies the filter. Questions that are not quiz-eligible
  /// (e.g. flagged `missing_options`) are always excluded.
  List<Question> apply(Iterable<Question> questions) =>
      questions.where(matches).toList();
}

/// Splits [total] across domains in proportion to their weights using the
/// largest-remainder method, so the counts always add up to [total].
/// [weights] maps domain_id -> weight.
Map<int, int> allocateByWeight(Map<int, int> weights, int total) {
  final weightSum = weights.values.fold<int>(0, (a, b) => a + b);
  if (weightSum == 0 || total <= 0) {
    return {for (final id in weights.keys) id: 0};
  }
  final exact = {
    for (final e in weights.entries) e.key: e.value * total / weightSum,
  };
  final result = {for (final e in exact.entries) e.key: e.value.floor()};
  var remaining = total - result.values.fold<int>(0, (a, b) => a + b);
  final byRemainder = exact.keys.toList()
    ..sort((a, b) {
      final cmp = (exact[b]! - result[b]!).compareTo(exact[a]! - result[a]!);
      return cmp != 0 ? cmp : a.compareTo(b);
    });
  for (final id in byRemainder) {
    if (remaining == 0) break;
    result[id] = result[id]! + 1;
    remaining--;
  }
  return result;
}

/// Picks [count] questions from [pool].
///
/// With [weightByDomain], questions are drawn per domain in proportion to
/// [domains]' exam weights. If a domain does not have enough questions, the
/// shortfall is filled from the remaining pool so the exam still has
/// [count] questions when possible.
List<Question> drawQuestions({
  required List<Question> pool,
  required int count,
  List<ExamDomain> domains = const [],
  bool weightByDomain = false,
  bool shuffle = true,
  Random? random,
}) {
  final rng = random ?? Random();
  final available = List<Question>.of(pool);
  if (shuffle) available.shuffle(rng);
  if (count >= available.length) return available;
  if (!weightByDomain || domains.isEmpty) {
    return available.take(count).toList();
  }

  final presentDomains = available.map((q) => q.domainId).toSet();
  final weights = {
    for (final d in domains)
      if (presentDomains.contains(d.domainId)) d.domainId: d.examWeightPercent,
  };
  final quota = allocateByWeight(weights, count);

  final picked = <Question>[];
  final leftovers = <Question>[];
  final taken = <int, int>{};
  for (final q in available) {
    final used = taken[q.domainId] ?? 0;
    if (used < (quota[q.domainId] ?? 0)) {
      picked.add(q);
      taken[q.domainId] = used + 1;
    } else {
      leftovers.add(q);
    }
  }
  picked.addAll(leftovers.take(count - picked.length));
  if (shuffle) picked.shuffle(rng);
  return picked;
}
