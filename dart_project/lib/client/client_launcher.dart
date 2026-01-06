import 'dart:io';

final buildLockFile = File('.flutter_build.lock');

void main(List<String> args) async {
  if (args.length < 2) {
    print('Error: Missing arguments.');
    print('Usage: dart run launch_client.dart <ip> <port>');
    return;
  }

  final String ip = args[0];
  final String port = args[1];

  print('Initializing Bomberman Client...');
  print('Target: $ip:$port');

  final bool buildExists = Directory('build/windows').existsSync();

  if (!buildExists) {
    print('Waiting for build lock...');
    await withBuildLock(() async {
      if (!Directory('build/windows').existsSync()) {
        print('Building and launching client...');
        await runFlutter(build: true, ip: ip, port: port);
      }
    });
  } else {
    print('Launching client...');
    await runFlutter(build: false, ip: ip, port: port);
  }
}

Future<void> runFlutter({
  required bool build,
  required String ip,
  required String port,
}) async {
  final executable = Platform.isWindows ? 'flutter.bat' : 'flutter';

  final args = [
    'run',
    if (!build) '--no-build',
    '-d',
    'windows',
    '-t',
    'lib/client/client_main.dart',
    '--dart-entrypoint-args',
    '$ip,$port',
  ];

  final process = await Process.start(
    executable,
    args,
    mode: ProcessStartMode.inheritStdio,
    runInShell: true,
  );

  await process.exitCode;
  print('\nClient closed with exit code $exitCode');
}

Future<void> withBuildLock(Future<void> Function() action) async {
  final raf = buildLockFile.openSync(mode: FileMode.write);

  try {
    await raf.lock(FileLock.exclusive);
    await action();
  } finally {
    await raf.unlock();
    await raf.close();
  }
}
