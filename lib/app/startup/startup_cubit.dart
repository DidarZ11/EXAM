import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_failure.dart';

sealed class StartupState {
  const StartupState();
}

final class Starting extends StartupState {
  const Starting();
}

final class Ready extends StartupState {
  const Ready();
}

final class StartupFailed extends StartupState {
  const StartupFailed(this.failure);
  final AppFailure failure;
}

class StartupCubit extends Cubit<StartupState> {
  StartupCubit(this._initialize) : super(const Starting());

  final Future<void> Function() _initialize;
  bool _running = false;

  Future<void> start() async {
    if (_running || isClosed || state is Ready) return;
    _running = true;
    emit(const Starting());
    try {
      await _initialize();
      if (!isClosed) emit(const Ready());
    } catch (error, trace) {
      if (!isClosed) {
        addError(error, trace);
        emit(StartupFailed(AppFailure.from(error)));
      }
    } finally {
      _running = false;
    }
  }
}
