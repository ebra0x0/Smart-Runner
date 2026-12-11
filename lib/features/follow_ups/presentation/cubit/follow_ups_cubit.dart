import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/features/follow_ups/domain/entities/follow_up.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';
import 'package:smart_runner/features/follow_ups/presentation/cubit/follow_ups_state.dart';

class FollowUpsCubit extends Cubit<FollowUpsState> {
  FollowUpsCubit(this._repository) : super(const FollowUpsState());

  final FollowUpsRepository _repository;
  StreamSubscription<List<FollowUpReminder>>? _pendingSub;
  StreamSubscription<List<FollowUpReminder>>? _completedSub;
  int _startGeneration = 0;
  bool _pendingError = false;
  bool _completedError = false;

  Future<void> start() async {
    final generation = ++_startGeneration;
    await _pendingSub?.cancel();
    await _completedSub?.cancel();
    _pendingSub = null;
    _completedSub = null;
    _pendingError = false;
    _completedError = false;
    emit(const FollowUpsState());
    var pendingLoaded = false;
    var completedLoaded = false;
    List<FollowUpReminder>? pending;
    List<FollowUpReminder>? completed;
    void maybeEmit() {
      if (generation != _startGeneration) return;
      if (_pendingError || _completedError) {
        emit(const FollowUpsState(status: FollowUpsStatus.failure));
      } else if (pendingLoaded && completedLoaded) {
        emit(
          FollowUpsState(
            status: FollowUpsStatus.success,
            pending: pending!,
            completed: completed!,
          ),
        );
      }
    }

    _pendingSub = _repository
        .watchFollowUps(completed: false)
        .listen(
          (value) {
            if (generation != _startGeneration) return;
            pending = value;
            pendingLoaded = true;
            maybeEmit();
          },
          onError: (Object _, StackTrace __) {
            if (generation != _startGeneration) return;
            _pendingError = true;
            maybeEmit();
          },
        );
    _completedSub = _repository
        .watchFollowUps(completed: true)
        .listen(
          (value) {
            if (generation != _startGeneration) return;
            completed = value;
            completedLoaded = true;
            maybeEmit();
          },
          onError: (Object _, StackTrace __) {
            if (generation != _startGeneration) return;
            _completedError = true;
            maybeEmit();
          },
        );
  }

  Future<bool> create({
    required int cardId,
    required String title,
    required DateTime dueAt,
    String? note,
  }) async {
    try {
      await _repository.createFollowUp(
        cardId: cardId,
        title: title,
        dueAt: dueAt,
        note: note,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> update({
    required int id,
    required String title,
    required DateTime dueAt,
    String? note,
  }) async {
    try {
      await _repository.updateFollowUp(
        id: id,
        title: title,
        dueAt: dueAt,
        note: note,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> complete(int id) async {
    try {
      await _repository.completeFollowUp(id);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      await _repository.deleteFollowUp(id);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _pendingSub?.cancel();
    await _completedSub?.cancel();
    return super.close();
  }
}
