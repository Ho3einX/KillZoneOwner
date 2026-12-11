import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

/// What the Owner console learns from a signed APK before publishing it:
/// the values `POST /admin/app-releases` needs (`file_size`, `sha256`) and the
/// manifest values that must match the form (`build_number` = versionCode,
/// `version_name` = versionName).
class ApkInfo {
  const ApkInfo({
    required this.fileName,
    required this.size,
    required this.sha256,
    this.packageName,
    this.versionCode,
    this.versionName,
  });

  final String fileName;

  /// Bytes, sent as `file_size`.
  final int size;

  /// Lower-case hex SHA-256 of the whole file, sent as `sha256`.
  final String sha256;

  /// `package` of the manifest, or null if it could not be read.
  final String? packageName;

  /// `android:versionCode`, or null if it could not be read.
  final int? versionCode;

  /// `android:versionName`, or null if it could not be read (or is a resource
  /// reference rather than a literal).
  final String? versionName;

  bool get hasManifest => versionCode != null;
}

/// Thrown when the picked file is not a readable APK.
class ApkInspectException implements Exception {
  const ApkInspectException(this.reason);
  final String reason;

  @override
  String toString() => 'ApkInspectException($reason)';
}

/// Hashes an APK and reads its binary `AndroidManifest.xml`.
abstract final class ApkInspector {
  /// Reads [bytes] once, hashing as it goes, then parses the manifest.
  static Future<ApkInfo> inspect(
    String fileName,
    Stream<List<int>> bytes,
  ) async {
    final buffer = BytesBuilder(copy: false);
    final hashOut = _DigestSink();
    final hasher = sha256.startChunkedConversion(hashOut);
    await for (final chunk in bytes) {
      hasher.add(chunk);
      buffer.add(chunk);
    }
    hasher.close();
    final data = buffer.takeBytes();
    if (data.isEmpty) throw const ApkInspectException('empty');
    final manifest = _manifestOf(data);
    return ApkInfo(
      fileName: fileName,
      size: data.length,
      sha256: hashOut.value.toString(),
      packageName: manifest?.packageName,
      versionCode: manifest?.versionCode,
      versionName: manifest?.versionName,
    );
  }

  static ManifestInfo? _manifestOf(Uint8List apk) {
    // An APK is a zip; anything else is rejected outright.
    if (apk.length < 4 || apk[0] != 0x50 || apk[1] != 0x4b) {
      throw const ApkInspectException('not_zip');
    }
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(apk);
    } catch (_) {
      throw const ApkInspectException('not_zip');
    }
    final entry = archive.findFile('AndroidManifest.xml');
    if (entry == null) throw const ApkInspectException('no_manifest');
    try {
      return BinaryManifest.parse(entry.content);
    } catch (_) {
      return null;
    }
  }
}

class _DigestSink implements Sink<Digest> {
  late Digest value;
  @override
  void add(Digest data) => value = data;
  @override
  void close() {}
}

/// Values read from the `<manifest>` element.
class ManifestInfo {
  const ManifestInfo({this.packageName, this.versionCode, this.versionName});
  final String? packageName;
  final int? versionCode;
  final String? versionName;
}

/// Minimal reader for Android's compiled (binary) XML, enough to read the
/// attributes of the root `<manifest>` element.
abstract final class BinaryManifest {
  static const _resXml = 0x0003;
  static const _stringPool = 0x0001;
  static const _resourceMap = 0x0180;
  static const _startElement = 0x0102;

  static const _attrVersionCode = 0x0101021b;
  static const _attrVersionName = 0x0101021c;

  static const _typeString = 0x03;
  static const _typeIntDec = 0x10;
  static const _typeIntHex = 0x11;

  static ManifestInfo parse(Uint8List bytes) {
    final d = ByteData.sublistView(bytes);
    if (d.getUint16(0, Endian.little) != _resXml) {
      throw const FormatException('not binary xml');
    }
    var strings = const <String>[];
    var resIds = const <int>[];
    var offset = d.getUint16(2, Endian.little);
    while (offset + 8 <= d.lengthInBytes) {
      final type = d.getUint16(offset, Endian.little);
      final headerSize = d.getUint16(offset + 2, Endian.little);
      final size = d.getUint32(offset + 4, Endian.little);
      if (size < 8 || offset + size > d.lengthInBytes) break;
      switch (type) {
        case _stringPool:
          strings = _readStrings(d, offset);
        case _resourceMap:
          resIds = [
            for (var p = offset + headerSize; p + 4 <= offset + size; p += 4)
              d.getUint32(p, Endian.little),
          ];
        case _startElement:
          final name = _str(strings, d.getUint32(offset + 20, Endian.little));
          if (name == 'manifest') {
            return _manifest(d, offset, headerSize, strings, resIds);
          }
      }
      offset += size;
    }
    throw const FormatException('no manifest element');
  }

  static ManifestInfo _manifest(
    ByteData d,
    int chunk,
    int headerSize,
    List<String> strings,
    List<int> resIds,
  ) {
    final ext = chunk + headerSize;
    final attrStart = d.getUint16(ext + 8, Endian.little);
    final attrSize = d.getUint16(ext + 10, Endian.little);
    final attrCount = d.getUint16(ext + 12, Endian.little);
    String? pkg;
    int? code;
    String? versionName;
    for (var i = 0; i < attrCount; i++) {
      final a = ext + attrStart + i * attrSize;
      final nameIdx = d.getUint32(a + 4, Endian.little);
      final raw = d.getUint32(a + 8, Endian.little);
      final dataType = d.getUint8(a + 15);
      final data = d.getUint32(a + 16, Endian.little);
      final resId = nameIdx < resIds.length ? resIds[nameIdx] : null;
      final name = _str(strings, nameIdx);
      String? asString() => dataType == _typeString
          ? _str(strings, data)
          : (raw != 0xffffffff ? _str(strings, raw) : null);
      if (resId == _attrVersionCode || name == 'versionCode') {
        if (dataType == _typeIntDec || dataType == _typeIntHex) {
          code = data;
        } else {
          code = int.tryParse(asString() ?? '');
        }
      } else if (resId == _attrVersionName || name == 'versionName') {
        versionName = asString();
      } else if (name == 'package') {
        pkg = asString();
      }
    }
    return ManifestInfo(
      packageName: pkg,
      versionCode: code,
      versionName: versionName,
    );
  }

  static String? _str(List<String> strings, int index) =>
      index < strings.length ? strings[index] : null;

  static List<String> _readStrings(ByteData d, int chunk) {
    final count = d.getUint32(chunk + 8, Endian.little);
    final flags = d.getUint32(chunk + 16, Endian.little);
    final stringsStart = d.getUint32(chunk + 20, Endian.little);
    final utf8Pool = flags & (1 << 8) != 0;
    final headerSize = d.getUint16(chunk + 2, Endian.little);
    final out = <String>[];
    for (var i = 0; i < count; i++) {
      final rel = d.getUint32(chunk + headerSize + i * 4, Endian.little);
      var p = chunk + stringsStart + rel;
      if (utf8Pool) {
        // UTF-16 length (skipped), then UTF-8 byte length, then bytes.
        p += (d.getUint8(p) & 0x80) != 0 ? 2 : 1;
        var len = d.getUint8(p);
        if (len & 0x80 != 0) {
          len = ((len & 0x7f) << 8) | d.getUint8(p + 1);
          p += 2;
        } else {
          p += 1;
        }
        out.add(
          utf8.decode(
            Uint8List.sublistView(d, p, p + len),
            allowMalformed: true,
          ),
        );
      } else {
        var len = d.getUint16(p, Endian.little);
        if (len & 0x8000 != 0) {
          len = ((len & 0x7fff) << 16) | d.getUint16(p + 2, Endian.little);
          p += 4;
        } else {
          p += 2;
        }
        final units = [
          for (var k = 0; k < len; k++) d.getUint16(p + k * 2, Endian.little),
        ];
        out.add(String.fromCharCodes(units));
      }
    }
    return out;
  }
}
