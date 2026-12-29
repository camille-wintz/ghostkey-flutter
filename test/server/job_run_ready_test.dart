import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ghostkey/server/dto/jobs.dart';
import 'package:ghostkey/server/jobs/job_run.dart';

class _Run extends JobRun {
  _Run() : super((projectId: 'p', kind: 'k', subject: null));

  @override
  JobRunState build() => const JobRunState();

  @override
  void onLanded() {}

  void show(JobRunState next) => state = next;
}

JobRunState _running({required bool ready}) => JobRunState(
  running: true,
  progress: JobProgress.fromJson({
    'label': 'Reading',
    'current': 0,
    'total': 0,
    'fraction': 0,
    'indeterminate': true,
    if (ready) 'ready': true,
  }),
);

void main() {
  late ProviderContainer container;
  late _Run run;

  setUp(() {
    final provider = NotifierProvider<_Run, JobRunState>(_Run.new);
    container = ProviderContainer();
    container.listen(provider, (_, _) {});
    run = container.read(provider.notifier);
  });
  tearDown(() => container.dispose());

  test('nothing running is no wait', () => run.untilReady());

  test('waits through a run until its main answer is saved', () async {
    var gone = false;
    run.show(_running(ready: false));
    final wait = run.untilReady().then((_) => gone = true);
    run.show(_running(ready: false));
    await pumpEventQueue();
    expect(gone, isFalse);
    run.show(_running(ready: true));
    await wait;
  });

  test('a run that settles without saying so ends the wait', () async {
    run.show(_running(ready: false));
    final wait = run.untilReady();
    run.show(const JobRunState(error: 'It broke.'));
    await wait;
  });
}
