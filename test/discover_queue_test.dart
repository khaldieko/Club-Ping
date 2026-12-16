import 'package:club_ping/models/ping_request.dart';
import 'package:club_ping/state/discover_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

PingRequest _ping(String fromUid, {String id = 'ping'}) {
  return PingRequest(
    id: id,
    fromUid: fromUid,
    toUid: 'me',
    venueId: 'venue',
    venueSessionId: 'session',
    status: PingRequestStatus.pending,
    createdAt: DateTime.utc(2026, 1, 1),
    expiresAt: DateTime.utc(2026, 1, 1, 6),
  );
}

Future<List<DiscoverItem>> _queue(
  ProviderContainer container,
) async {
  container.listen(discoverQueueProvider, (_, __) {});
  await container.read(inboundPingRequestsProvider.future);
  await container.read(venueRadarUidsProvider.future);
  await container.read(outboundPingUidsProvider.future);
  await container.read(skipCooldownsProvider.future);
  await Future<void>.delayed(Duration.zero);
  return container.read(discoverQueueProvider);
}

void main() {
  test('inbound pings lead the queue and radar profiles follow', () async {
    final container = ProviderContainer(overrides: [
      inboundPingRequestsProvider.overrideWith(
        (ref) => Stream.value([_ping('alice', id: 'p-alice')]),
      ),
      venueRadarUidsProvider.overrideWith(
        (ref) => Stream.value(['bob', 'cara']),
      ),
      outboundPingUidsProvider.overrideWith((ref) => Stream.value(<String>{})),
      skipCooldownsProvider.overrideWith((ref) => Stream.value(<String>{})),
      allBlockedUidsProvider.overrideWith((ref) => <String>{}),
      passedUidsProvider.overrideWith((ref) => <String>{}),
    ]);
    addTearDown(container.dispose);

    final queue = await _queue(container);
    expect(queue.map((item) => item.targetUid), ['alice', 'bob', 'cara']);
    expect(queue.first.type, DiscoverItemType.inboundPing);
    expect(queue.first.pingRequestId, 'p-alice');
    expect(queue[1].type, DiscoverItemType.venueProfile);
  });

  test('blocked, already pinged, passed, and cooled-down people are hidden',
      () async {
    final container = ProviderContainer(overrides: [
      inboundPingRequestsProvider.overrideWith(
        (ref) => Stream.value([
          _ping('alice', id: 'p-alice'),
          _ping('blocked-inbound', id: 'p-blocked'),
        ]),
      ),
      venueRadarUidsProvider.overrideWith(
        (ref) => Stream.value(['alice', 'bob', 'cara', 'dina', 'erin']),
      ),
      outboundPingUidsProvider.overrideWith((ref) => Stream.value({'bob'})),
      skipCooldownsProvider.overrideWith((ref) => Stream.value({'cara'})),
      allBlockedUidsProvider.overrideWith((ref) => {'blocked-inbound', 'dina'}),
      passedUidsProvider.overrideWith((ref) => {'erin'}),
    ]);
    addTearDown(container.dispose);

    final queue = await _queue(container);
    expect(queue.map((item) => item.targetUid), ['alice']);
    expect(queue.single.type, DiscoverItemType.inboundPing);
  });

  test('an empty venue produces an empty queue', () async {
    final container = ProviderContainer(overrides: [
      inboundPingRequestsProvider.overrideWith(
        (ref) => Stream.value(<PingRequest>[]),
      ),
      venueRadarUidsProvider.overrideWith((ref) => Stream.value(<String>[])),
      outboundPingUidsProvider.overrideWith((ref) => Stream.value(<String>{})),
      skipCooldownsProvider.overrideWith((ref) => Stream.value(<String>{})),
      allBlockedUidsProvider.overrideWith((ref) => <String>{}),
      passedUidsProvider.overrideWith((ref) => <String>{}),
    ]);
    addTearDown(container.dispose);

    expect(await _queue(container), isEmpty);
  });
}
