import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:smart_runner/features/follow_ups/domain/repositories/follow_ups_repository.dart';
import 'package:smart_runner/features/follow_ups/presentation/cubit/follow_ups_state.dart';

class FollowUpsCubit extends Cubit<FollowUpsState> {
  FollowUpsCubit(this._repository) : super(const FollowUpsState());

  final FollowUpsRepository _repository;
  StreamSubscription<dynamic>? _pendingSub;
  StreamSubscription<dynamic>? _completedSub;

  void start() {
    emit(const FollowUpsState());
    _pendingSub?.cancel();
    _completedSub?.cancel();
    var pendingLoaded = false;
    var completedLoaded = false;
    void maybeEmit(List<dynamic>? pending, List<dynamic>? completed) {
      if (pendingLoaded && completedLoaded) {
        emit(
          FollowUpsState(
            status: FollowUpsStatus.success,
            pending: pending!.cast(),
            completed: completed!.cast(),
          ),
        );
      }
    }

    List<dynamic>? pending;
    List<dynamic>? completed;
    _pendingSub = _repository.watchFollowUps(completed: false).listen(
      (value) {
        pending = value;
        pendingLoaded = true;
        maybeEmit(pending, completed);
      },
      onError: (_) =>
          emit(const FollowUpsState(status: FollowUpsStatus.failure)),
    );
    _completedSub = _repository.watchFollowUps(completed: true).listen(
      (value) {
        completed = value;
        completedLoaded = true;
        maybeEmit(pending, completed);
      },
      onError: (_) =>
          emit(const FollowUpsState(status: FollowUpsStatus.failure)),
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

  Future<void> complete(int id) => _repository.completeFollowUp(id);
  Future<void> delete(int id) => _repository.deleteFollowUp(id);

  @override
  Future<void> close() async {
    await _pendingSub?.cancel();
    await _completedSub?.cancel();
    return super.close();
  }
}
