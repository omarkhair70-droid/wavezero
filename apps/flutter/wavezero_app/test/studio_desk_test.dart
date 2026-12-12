import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wavezero_app/studio/studio_desk.dart';

// Widget/channel contract tests only. No device audio or microphone claim.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('wavezero/studio');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <String>[];
  final heard = <String>[];
  final messages = <String, Map<dynamic, dynamic>>{};
  var projects = <Map<String, dynamic>>[];
  var denied = false;
  var cancelExport = false;
  var interrupted = false;
  var missing = false;
  var dismissPicker = false;
  var duplicate = false;
  const clean = {'start': 0, 'end': 0, 'offset': 0, 'gain': 1.0, 'mute': false};
  const source = {
    'id': 'session',
    'title': 'ليلة القاهرة',
    'kind': 'BENCH_TEST',
    'hash': 'a123',
    'duration': 30500,
  };
  const project = {
    ...source,
    'takes': [],
    'selected': '',
    'backing': clean,
    'vocal': clean,
    'mix': '',
    'review': '',
    'source': '/fixture/source.wav',
  };
  const take = {
    'id': 't',
    'title': 'Voice',
    'duration': 2000,
    'path': '/fixture/t.wav'
  };
  final withTake = {
    ...project,
    'takes': [take],
    'selected': 't'
  };
  final rendered = {...withTake, 'mix': '/fixture/master.wav'};
  setUp(() {
    calls.clear();
    heard.clear();
    messages.clear();
    projects = [];
    denied = cancelExport =
        interrupted = missing = dismissPicker = duplicate = false;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      messages[call.method] = call.arguments as Map;
      switch (call.method) {
        case 'list':
          return {'projects': projects};
        case 'inspect':
          if (dismissPicker) return null;
          return {...source, 'duplicate': duplicate};
        case 'open':
          if (missing) throw PlatformException(code: 'MISSING');
          return projects.first;
        case 'commit':
          return project;
        case 'edit':
          return {...withTake, ...messages['edit']!.cast<String, dynamic>()};
        case 'record':
          if (denied) throw PlatformException(code: 'PERMISSION_DENIED');
          return null;
        case 'status':
          return {
            'recording': !interrupted,
            'elapsed': 1080,
            'error': interrupted ? 'focus' : ''
          };
        case 'stop':
        case 'importTake':
          return withTake;
        case 'renameTake':
          return withTake;
        case 'deleteTake':
          return project;
        case 'render':
          return rendered;
        case 'export':
          if (cancelExport) throw PlatformException(code: 'CANCELLED');
          return null;
        case 'bundle':
          return {...rendered, 'review': '/fixture/review.zip'};
        case 'withdraw':
          return rendered;
        case 'share':
        case 'discard':
        case 'cancelRecord':
          return null;
        default:
          throw StateError('Unexpected method ${call.method}');
      }
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> launch(WidgetTester tester, {double scale = 1}) async {
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: StudioDesk(
          beforeRecord: () async {
            calls.add('pauseHost');
          },
          onListen: (path, title) async {
            heard.add(path);
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Finder key(String name) => find.byKey(Key('studio.$name'));
  Future<void> open(WidgetTester tester) =>
      tap(tester, find.byKey(const Key('project-session')));

  testWidgets('No automatic permission, no project until confirmed',
      (tester) async {
    await launch(tester);
    expect(calls, ['list']);
    dismissPicker = true;
    await tap(tester, key('inspect'));
    expect(key('commit'), findsNothing);
    dismissPicker = false;
    await tap(tester, key('inspect'));
    expect(tester.widget<TextButton>(key('commit')).onPressed, isNull);
    await tap(tester, find.text('Cancel import'));
    expect(calls.last, 'discard');
    await tap(tester, key('inspect'));
    await tap(tester, find.byType(CheckboxListTile));
    await tap(tester, key('commit'));
    await tap(tester, key('listen'));
    expect(heard, ['/fixture/source.wav']);
    expect(
        calls, ['list', 'inspect', 'inspect', 'discard', 'inspect', 'commit']);
  });

  testWidgets('Unavailable source keeps recovery picker and duplicate path',
      (tester) async {
    projects = [project];
    missing = duplicate = true;
    await launch(tester);
    await open(tester);
    expect(find.textContaining('MISSING'), findsOneWidget);
    await tap(tester, key('inspect'));
    expect(find.text('Open existing project'), findsOneWidget);
    await tap(tester, key('commit'));
    expect(key('listen'), findsOneWidget);
  });

  testWidgets(
      'Record pauses host, handles denial and reports native sample time',
      (tester) async {
    projects = [project];
    await launch(tester);
    await open(tester);
    await tap(tester, key('booth'));
    expect(calls, ['list', 'open']);
    denied = true;
    await tap(tester, key('record'));
    expect(find.textContaining('Microphone unavailable'), findsOneWidget);
    expect(calls, ['list', 'open', 'pauseHost', 'record']);
    denied = false;
    await tap(tester, key('record'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(find.text('0:01.080'), findsOneWidget);
    final capture = tester.widget<LinearProgressIndicator>(
        find.byKey(const Key('studio.captureProgress')));
    expect(capture.value, closeTo(1080 / 60000, 0.000001));

    await tap(tester, key('stop'));
    expect(find.text('Selected for the mix'), findsOneWidget);
    await tap(tester, find.text('Play take'));
    expect(heard, ['/fixture/t.wav']);
  });

  testWidgets('Interruption reopens the project without restarting capture',
      (tester) async {
    projects = [project];
    await launch(tester);
    await open(tester);
    await tap(tester, key('booth'));
    await tap(tester, key('record'));
    interrupted = true;
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.textContaining('Recording interrupted'), findsOneWidget);
    expect(calls.where((m) => m == 'record'), hasLength(1));
    expect(key('stop'), findsNothing);
  });

  testWidgets('Arrangement saves on command and keeps lane identity',
      (tester) async {
    projects = [project];
    await launch(tester);
    await open(tester);
    await tap(tester, find.text('Import a WAV take'));
    await tap(tester, find.textContaining('Edit take'));
    await tap(tester, find.byIcon(Icons.add).at(0));
    await tap(tester, find.byIcon(Icons.remove).at(2));
    await tap(tester, find.byType(CheckboxListTile));
    expect(calls.contains('edit'), isFalse);
    await tap(tester, key('saveArrangement'));
    expect(messages['edit']!['vocal'],
        {...clean, 'start': 5, 'offset': -5, 'mute': true});
    expect(messages['edit']!['backing'], clean);
    expect(messages['edit']!['selected'], 't');
    await tap(tester, find.text('Delete take…'));
    await tap(tester, find.text('Cancel'));
    expect(calls.contains('deleteTake'), isFalse);
    await tap(tester, find.text('Delete take…'));
    await tap(tester, find.text('Delete'));
    expect(messages['deleteTake']!['takeId'], 't');
  });

  testWidgets(
      'Preview via host, cancel export, grant consent, withdraw local ZIP',
      (tester) async {
    projects = [withTake];
    await launch(tester);
    await open(tester);
    await tap(tester, key('render'));
    await tap(tester, find.text('Play mix in WaveZero'));
    expect(heard, ['/fixture/master.wav']);
    cancelExport = true;
    await tap(tester, find.text('Save WAV as…'));
    expect(find.text('Cancelled'), findsOneWidget);
    expect(find.text('Export complete'), findsNothing);
    await tap(tester, find.textContaining('Artist Discovery'));
    expect(calls.contains('bundle'), isFalse);
    await tap(tester, find.byType(CheckboxListTile));
    await tap(tester, find.text('Create local package'));
    expect(messages['bundle']!['consent'], isTrue);
    expect(messages['bundle']!['credit'], isEmpty);
    expect(calls.contains('share'), isFalse);
    await tap(tester, find.text('Share ZIP…'));
    expect(messages['share']!['review'], isTrue);
    await tap(tester, find.text('Delete local package…'));
    await tap(tester, find.text('Delete'));
    expect(calls.last, 'withdraw');
  });

  testWidgets('Discard take releases capture and leaves project unchanged',
      (tester) async {
    projects = [project];
    await launch(tester);
    await open(tester);
    await tap(tester, key('booth'));
    await tap(tester, key('record'));
    await tap(tester, find.text('Discard recording'));
    expect(calls.last, 'cancelRecord');
    expect(calls.contains('stop'), isFalse);
    expect(find.text('Take discarded'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(calls.last, 'cancelRecord');
  });

  testWidgets(
      'Saving over a rendered arrangement requires explicit confirmation',
      (tester) async {
    projects = [rendered];
    await launch(tester);
    await open(tester);
    await tap(tester, find.text('Edit source'));
    await tap(tester, find.byIcon(Icons.add).first);
    await tap(tester, key('saveArrangement'));
    await tap(tester, find.text('Cancel'));
    expect(calls.contains('edit'), isFalse);
    await tap(tester, key('saveArrangement'));
    await tap(tester, find.text('Continue'));
    expect(messages['edit']!['backing'], {...clean, 'start': 5});
  });

  testWidgets(
      'Missing item offers a new user-selected file, never autoloads it',
      (tester) async {
    projects = [
      {...project, 'missing': true}
    ];
    await launch(tester);
    expect(calls, ['list']);
    await tap(tester, find.textContaining('Source unavailable'));
    expect(calls, ['list', 'inspect']);
    await tap(tester, find.text('Cancel import'));
    expect(calls.last, 'discard');
  });

  testWidgets(
      'Measured desk spans reflect saved trim offset and gain, not simulated playback',
      (tester) async {
    projects = [
      {
        ...withTake,
        'backing': {...clean, 'start': 500, 'end': 1000, 'gain': .8},
        'vocal': {
          ...clean,
          'start': 200,
          'end': 300,
          'offset': 1000,
          'gain': .65
        },
      }
    ];
    await launch(tester);
    await open(tester);
    final source = find.byKey(const Key('studio.span.source'));
    final voice = find.byKey(const Key('studio.span.take'));
    expect(source, findsOneWidget);
    expect(voice, findsOneWidget);
    expect(tester.getSize(voice).width / tester.getSize(source).width,
        closeTo(1500 / 29000, .001));
    expect(
        (tester.getTopLeft(voice).dx - tester.getTopLeft(source).dx) /
            tester.getSize(source).width,
        closeTo(1000 / 29000, .001));
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('65%'), findsOneWidget);
    expect(find.text('0:29.000'), findsOneWidget);
    expect(calls, ['list', 'open']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Studio shelf opens saved project without importing or starting capture',
      (tester) async {
    projects = [project];
    await launch(tester);
    expect(find.text('Continue the memory.'), findsOneWidget);
    expect(find.text('Open project'), findsOneWidget);
    await open(tester);
    expect(find.byKey(const Key('studio.span.source')), findsOneWidget);
    expect(find.byKey(const Key('studio.span.take')), findsNothing);
    expect(calls, ['list', 'open']);
  });

  testWidgets('320 dp, 200% type, Arabic labels and LTR timeline',
      (tester) async {
    projects = [rendered];
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await launch(tester, scale: 2);
    await tap(tester, find.byIcon(Icons.translate));
    await open(tester);
    expect(find.text('تشغيل الأصل في WaveZero'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('0:00'))),
        TextDirection.ltr);
    expect(tester.takeException(), isNull);
    await tap(tester, find.byIcon(Icons.translate));
  });
}
