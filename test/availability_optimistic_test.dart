import 'dart:async';

import 'package:courier/core/constants/app_strings.dart';
import 'package:courier/core/location/location_service.dart';
import 'package:courier/features/home/domain/courier_repo.dart';
import 'package:courier/features/home/state/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// سويتش الاستلام: بيتغيّر فورًا عند الضغط، بيرجع لحاله الصح لو السيرفر فشل،
/// والدوسة التانية السريعة بتتجاهل بدل ما تعمل flip-flop.
class _Repo implements CourierRepo {
  _Repo({required this.serverAvailable, this.failSet = false});

  bool serverAvailable;
  bool failSet;
  int setCalls = 0;
  Completer<void>? gate;

  @override
  Future<Map<String, dynamic>> me() async => {
    'courier': {'id': 'c1', 'is_available': serverAvailable},
    'location_seconds': 45,
  };

  @override
  Future<void> setAvailable(bool available) async {
    setCalls++;
    if (gate != null) await gate!.future;
    if (failSet) throw Exception('network');
    serverAvailable = available;
  }

  @override
  Future<void> offerAction(String orderId, String action) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('السويتش بيتغيّر فورًا قبل رد السيرفر', () async {
    final repo = _Repo(serverAvailable: false)..gate = Completer<void>();
    final cubit = HomeCubit(
      repo: repo,
      preview: {
        'courier': {'id': 'c1', 'is_available': false},
      },
      sendLocationFn: () async => LocationSend.sent,
      autoStart: false,
    );
    expect(cubit.state.available, isFalse);

    final pending = cubit.toggleAvailable(true);
    // لسه السيرفر ماردش، والسويتش لازم يبان متاح.
    expect(cubit.state.available, isTrue);
    expect(cubit.state.pendingAvailable, isTrue);
    expect(cubit.state.busy, isTrue);

    repo.gate!.complete();
    await pending;
    expect(repo.serverAvailable, isTrue);
    expect(cubit.state.available, isTrue);
    expect(cubit.state.pendingAvailable, isNull);
    expect(cubit.state.busy, isFalse);
    await cubit.close();
  });

  test('فشل السيرفر: السويتش بيرجع للحالة الصح ورسالة قصيرة', () async {
    final repo = _Repo(serverAvailable: false, failSet: true);
    final cubit = HomeCubit(
      repo: repo,
      preview: {
        'courier': {'id': 'c1', 'is_available': false},
      },
      sendLocationFn: () async => LocationSend.sent,
      autoStart: false,
    );

    final pending = cubit.toggleAvailable(true);
    expect(cubit.state.available, isTrue); // متفائل
    await pending;
    expect(cubit.state.available, isFalse); // رجع لحاله الصح
    expect(cubit.state.pendingAvailable, isNull);
    expect(cubit.state.toast, kAvailableFailed);
    expect(cubit.state.busy, isFalse);
    await cubit.close();
  });

  test('دوسة تانية بسرعة بتتجاهل: مفيش flip-flop ولا طلب زيادة', () async {
    final repo = _Repo(serverAvailable: false)..gate = Completer<void>();
    final cubit = HomeCubit(
      repo: repo,
      preview: {
        'courier': {'id': 'c1', 'is_available': false},
      },
      sendLocationFn: () async => LocationSend.sent,
      autoStart: false,
    );

    final first = cubit.toggleAvailable(true);
    // المندوب داس تاني وهو لسه مستني: تتجاهل خالص.
    await cubit.toggleAvailable(false);
    expect(cubit.state.available, isTrue);
    expect(repo.setCalls, 1);

    repo.gate!.complete();
    await first;
    expect(repo.setCalls, 1);
    expect(cubit.state.available, isTrue);
    expect(repo.serverAvailable, isTrue);
    await cubit.close();
  });
}
