import 'dart:async';
import 'package:conquest/data/models/activity_model.dart';
import 'package:conquest/data/sources/local/activity_local_source.dart';
import 'package:conquest/data/sources/remote/activity_remote_source.dart';
import 'package:conquest/presentation/viewmodels/quest_viewmodel.dart';
import 'package:conquest/presentation/views/profile/cards/steps_overview/tabs.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

DateTime _startOfWeek(DateTime date) =>
    date.subtract(Duration(days: date.weekday % 7));

DateTime _endOfWeek(DateTime date) =>
    _startOfWeek(date).add(const Duration(days: 6));

DateTime _startOfMonth(DateTime date) => DateTime(date.year, date.month, 1);

DateTime _endOfMonth(DateTime date) => DateTime(date.year, date.month + 1, 0);

class StepsStatsLoadingNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) => state = value;
}

final stepsStatsLoadingProvider =
    NotifierProvider<StepsStatsLoadingNotifier, bool>(
      StepsStatsLoadingNotifier.new,
    );

class StepsStatsViewModel extends AsyncNotifier<StepsStatsResponse> {
  final _source = ActivityRemoteSource();
  final _local = ActivityLocalSource();

  StatsPeriod _period = StatsPeriod.weekly;
  int _offset = 0;

  Timer? _debounce;
  int _gen = 0;

  StatsPeriod get period => _period;
  int get offset => _offset;
  bool get canGoNext => _offset < 0;
  ({DateTime start, DateTime end}) get currentRange =>
      _rangeFor(_period, _offset);

  @override
  Future<StepsStatsResponse> build() {
    ref.onDispose(() => _debounce?.cancel());
    return _fetch();
  }

  ({DateTime start, DateTime end}) _rangeFor(StatsPeriod period, int offset) {
    final now = DateTime.now();
    if (period == StatsPeriod.weekly) {
      final anchor = now.add(Duration(days: 7 * offset));
      return (start: _startOfWeek(anchor), end: _endOfWeek(anchor));
    } else {
      final anchor = DateTime(now.year, now.month + offset, 1);
      return (start: _startOfMonth(anchor), end: _endOfMonth(anchor));
    }
  }

  StepsStatsResponse _fillTodayGoal(StepsStatsResponse r) {
    final goal = ref.read(questProvider).value?.stepGoal;
    if (goal == null || goal <= 0) return r;
    final now = DateTime.now();
    final todayIso = DateTime(
      now.year,
      now.month,
      now.day,
    ).toIso8601String().substring(0, 10);
    final days = r.days
        .map(
          (d) => d.date == todayIso && d.goal == 0
              ? StepsStatsDay(date: d.date, steps: d.steps, goal: goal)
              : d,
        )
        .toList();
    return StepsStatsResponse(
      days: days,
      averageSteps: r.averageSteps,
      totalSteps: r.totalSteps,
    );
  }

  Future<StepsStatsResponse> _fetch() async {
    final range = _rangeFor(_period, _offset);

    final hasCache = await _local.hasFullRange(range.start, range.end);
    if (hasCache) {
      final rows = await _local.getRange(range.start, range.end);
      final days = rows
          .map(
            (r) => StepsStatsDay(
              date: r['date'] as String,
              steps: r['steps_achieved'] as int,
              goal: r['steps_goal'] as int,
            ),
          )
          .toList();

      final totalSteps = days.fold<int>(0, (sum, d) => sum + d.steps);
      final avgSteps = days.isEmpty ? 0 : totalSteps ~/ days.length;

      return _fillTodayGoal(
        StepsStatsResponse(
          days: days,
          averageSteps: avgSteps,
          totalSteps: totalSteps,
        ),
      );
    }

    final remote = await _source.getStepsStats(
      startDate: range.start,
      endDate: range.end,
    );
    await _local.upsertStatsDays(remote.days);
    return _fillTodayGoal(remote);
  }

  Future<void> _reload() async {
    final gen = ++_gen;
    ref.read(stepsStatsLoadingProvider.notifier).set(true);
    final result = await AsyncValue.guard(_fetch);

    if (gen != _gen) return;

    ref.read(stepsStatsLoadingProvider.notifier).set(false);

    if (result.hasValue || !state.hasValue) {
      state = result;
    }
  }

  void _scheduleReload() {
    _gen++;
    ref.read(stepsStatsLoadingProvider.notifier).set(true);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _reload);
  }

  Future<void> load(StatsPeriod period) async {
    _debounce?.cancel();
    _period = period;
    _offset = 0;
    await _reload();
  }

  Future<void> refresh() {
    _debounce?.cancel();
    return _reload();
  }

  void previous() {
    _offset -= 1;
    _scheduleReload();
  }

  void next() {
    if (!canGoNext) return;
    _offset += 1;
    _scheduleReload();
  }
}

final stepsStatsProvider =
    AsyncNotifierProvider<StepsStatsViewModel, StepsStatsResponse>(
      StepsStatsViewModel.new,
    );
