import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/backend/backend_interface.dart';
import 'package:frontend/backend/fake_backend_repo.dart';
import 'package:frontend/backend/rest_backend_repo.dart';
import 'package:frontend/entities/graph_data.dart';
import 'package:frontend/entities/runner_info.dart';
import 'package:frontend/entities/unanalyzed_run_session_info.dart';
import 'package:frontend/entities/run_session_info.dart';
import 'package:frontend/feature/auth/auth_provider.dart';
import 'package:frontend/utils/api_retry.dart';
import 'package:frontend/feature/auth/auth_state.dart';
import 'package:frontend/utils/config.dart';

final backendProvider = Provider<BackendInterface>((ref) {
  final backendRepo = kUseFakeRepos ? FakeBackendRepo() : RestBackendRepo();
  return backendRepo;
});

final runnerProvider = FutureProvider.autoDispose<List<RunnerInfo>>((ref) {
  final auth = ref.watch(authProvider);
  if (auth.status != AuthStatus.authenticated) {
    return [];
  }
  final backend = ref.watch(backendProvider);
  return backend.getRunners();
}, retry: apiRetry);

final graphDataProvider = FutureProvider.autoDispose.family<List<GraphData>, String>((
  ref,
  runSessionId,
) {
  final auth = ref.watch(authProvider);
  if (auth.status != AuthStatus.authenticated || runSessionId.isEmpty) {
    return [];
  }
  final backend = ref.watch(backendProvider);
  return backend.getGraphData(runSessionId);
}, retry: apiRetry);

final videoInfoProvider = FutureProvider.autoDispose.family<RunSessionInfo, String>((
  ref,
  runSessionId,
) async {
  final backend = ref.watch(backendProvider);
  final info = await backend.getRunSessionInfo(runSessionId);

  // If status is processing, poll every 5 seconds
  if (info.status == 'processing') {
    final timer = Timer(const Duration(seconds: 5), () {
      ref.invalidateSelf();
    });
    ref.onDispose(timer.cancel);
  }

  return info;
}, retry: apiRetry);

List<RunSessionInfo> newestSessionsFirst(List<RunSessionInfo> sessions) {
  final indexed = sessions.indexed.toList()
    ..sort((a, b) {
      final byDate = b.$2.date.compareTo(a.$2.date);
      return byDate == 0 ? a.$1.compareTo(b.$1) : byDate;
    });
  return indexed.map((entry) => entry.$2).toList();
}

final runnerHistoryProvider = FutureProvider.autoDispose.family<List<RunSessionInfo>, String>((
  ref,
  runnerId,
) async {
  final auth = ref.watch(authProvider);
  if (auth.status != AuthStatus.authenticated || runnerId.isEmpty) {
    return [];
  }
  final backend = ref.watch(backendProvider);
  final history = await backend.getRunnerHistory(runnerId);

  // If any video is processing, poll every 5 seconds
  if (history.any((info) => info.status == 'processing')) {
    final timer = Timer(const Duration(seconds: 5), () {
      ref.invalidateSelf();
    });
    ref.onDispose(timer.cancel);
  }

  return newestSessionsFirst(history);
}, retry: apiRetry);

final runnerUnanalyzedHistoryProvider = FutureProvider.autoDispose
    .family<List<UnanalyzedRunSessionInfo>, String>((ref, runnerId) {
      final auth = ref.watch(authProvider);
      if (auth.status != AuthStatus.authenticated || runnerId.isEmpty) {
        return [];
      }
      final backend = ref.watch(backendProvider);
      return backend.getRunnerUnanalyzedHistory(runnerId);
    }, retry: apiRetry);
