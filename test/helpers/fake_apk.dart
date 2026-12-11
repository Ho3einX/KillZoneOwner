import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Builds a compiled (binary) AndroidManifest.xml with a `<manifest>` root
/// carrying `package`, `android:versionCode` and `android:versionName`, the
/// way aapt2 writes them (resource-id mapped attributes, typed int code).
Uint8List binaryManifest({
  required String package,
  required int versionCode,
  required String versionName,
  bool utf8Pool = true,
}) {
  // String pool order: attribute names first so the resource map lines up.
  final strings = [
    'versionCode',
    'versionName',
    'package',
    'manifest',
    'http://schemas.android.com/apk/res/android',
    'android',
    package,
    versionName,
  ];
  final resIds = [0x0101021b, 0x0101021c];

  final pool = BytesBuilder();
  final offsets = <int>[];
  for (final s in strings) {
    offsets.add(pool.length);
    if (utf8Pool) {
      final b = utf8.encode(s);
      pool
        ..addByte(s.length)
        ..addByte(b.length)
        ..add(b)
        ..addByte(0);
    } else {
      pool.add(_u16(s.length));
      for (final c in s.codeUnits) {
        pool.add(_u16(c));
      }
      pool.add(_u16(0));
    }
  }
  while (pool.length % 4 != 0) {
    pool.addByte(0);
  }
  final poolBytes = pool.takeBytes();
  const poolHeader = 28;
  final stringsStart = poolHeader + offsets.length * 4;
  final poolChunk = BytesBuilder()
    ..add(_u16(0x0001))
    ..add(_u16(poolHeader))
    ..add(_u32(stringsStart + poolBytes.length))
    ..add(_u32(strings.length))
    ..add(_u32(0))
    ..add(_u32(utf8Pool ? 1 << 8 : 0))
    ..add(_u32(stringsStart))
    ..add(_u32(0));
  for (final o in offsets) {
    poolChunk.add(_u32(o));
  }
  poolChunk.add(poolBytes);

  final resMap = BytesBuilder()
    ..add(_u16(0x0180))
    ..add(_u16(8))
    ..add(_u32(8 + resIds.length * 4));
  for (final id in resIds) {
    resMap.add(_u32(id));
  }

  const ns = 4;
  List<int> attr(int name, int raw, int type, int data, {int nsIdx = ns}) => [
    ..._u32(nsIdx),
    ..._u32(name),
    ..._u32(raw),
    ..._u16(8),
    0,
    type,
    ..._u32(data),
  ];
  final attrs = [
    ...attr(0, 0xffffffff, 0x10, versionCode),
    ...attr(1, 7, 0x03, 7),
    ...attr(2, 6, 0x03, 6, nsIdx: 0xffffffff),
  ];
  final element = BytesBuilder()
    ..add(_u16(0x0102))
    ..add(_u16(16))
    ..add(_u32(16 + 20 + attrs.length))
    ..add(_u32(1))
    ..add(_u32(0xffffffff))
    ..add(_u32(0xffffffff))
    ..add(_u32(3))
    ..add(_u16(20))
    ..add(_u16(20))
    ..add(_u16(3))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(_u16(0))
    ..add(attrs);

  final body = BytesBuilder()
    ..add(poolChunk.takeBytes())
    ..add(resMap.takeBytes())
    ..add(element.takeBytes());
  final bodyBytes = body.takeBytes();
  return (BytesBuilder()
        ..add(_u16(0x0003))
        ..add(_u16(8))
        ..add(_u32(8 + bodyBytes.length))
        ..add(bodyBytes))
      .takeBytes();
}

/// A zip with an AndroidManifest.xml and a filler entry: enough of an APK for
/// the Owner console's inspector.
Uint8List fakeApk({
  String package = 'ir.killzone.killzone',
  int versionCode = 14,
  String versionName = '1.4.0',
  bool utf8Pool = true,
}) {
  final archive = Archive()
    ..addFile(
      ArchiveFile.bytes(
        'AndroidManifest.xml',
        binaryManifest(
          package: package,
          versionCode: versionCode,
          versionName: versionName,
          utf8Pool: utf8Pool,
        ),
      ),
    )
    ..addFile(ArchiveFile.bytes('classes.dex', Uint8List(4096)));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

List<int> _u16(int v) => [v & 0xff, (v >> 8) & 0xff];
List<int> _u32(int v) => [
  v & 0xff,
  (v >> 8) & 0xff,
  (v >> 16) & 0xff,
  (v >> 24) & 0xff,
];
