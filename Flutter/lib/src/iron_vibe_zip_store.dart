import 'dart:io';
import 'dart:typed_data';

/// Uncompressed zip (method 0). PDFs and photos are already compressed, and
/// store lets a backup of hundreds of megabytes be written and read without
/// holding the whole archive in memory.

const int _kSigLocal = 0x04034b50;
const int _kSigCentral = 0x02014b50;
const int _kSigEocd = 0x06054b50;
const int _kUtf8Flag = 0x0800;

final List<int> _crc32Table = _buildCrc32Table();

List<int> _buildCrc32Table() {
  final table = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >> 1)) : (c >> 1);
    }
    table[n] = c;
  }
  return table;
}

int ironVibeCrc32Start() => 0xFFFFFFFF;

int ironVibeCrc32Update(int crc, List<int> data, [int? length]) {
  final n = length ?? data.length;
  var c = crc;
  for (var i = 0; i < n; i++) {
    c = _crc32Table[(c ^ data[i]) & 0xff] ^ (c >> 8);
  }
  return c;
}

int ironVibeCrc32End(int crc) => (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;

int ironVibeCrc32Of(List<int> data) =>
    ironVibeCrc32End(ironVibeCrc32Update(ironVibeCrc32Start(), data));

/// `data.json`, `avatars/<id>.jpg`, or `files/<id>/<id>.<ext>`.
bool ironVibeZipEntryNameOk(String name) {
  if (name == 'data.json') return true;
  if (RegExp(r'^avatars/[A-Za-z0-9_-]{1,80}\.jpg$').hasMatch(name)) {
    return true;
  }
  return RegExp(
    r'^files/[A-Za-z0-9_-]{1,80}/[A-Za-z0-9_-]{1,80}\.[a-z0-9]{1,8}$',
  ).hasMatch(name);
}

class IronVibeZipEntry {
  final String name;
  final int method;
  final int size;
  final int crc;
  final int dataOffset;

  const IronVibeZipEntry({
    required this.name,
    required this.method,
    required this.size,
    required this.crc,
    required this.dataOffset,
  });
}

class _CentralRecord {
  final int offset;
  final String name;
  final int crc;
  final int size;
  final int time;
  final int date;

  const _CentralRecord({
    required this.offset,
    required this.name,
    required this.crc,
    required this.size,
    required this.time,
    required this.date,
  });
}

/// Writes [journalJson] as `data.json`, then each file under [entryNames].
/// Names must pass [ironVibeZipEntryNameOk].
Future<void> ironVibeWriteStoredZip({
  required String destPath,
  required Uint8List journalJson,
  required List<String> entryNames,
  required List<String> filePaths,
}) async {
  if (entryNames.length != filePaths.length) {
    throw ArgumentError('zip entry names and paths differ');
  }
  for (final name in entryNames) {
    if (!ironVibeZipEntryNameOk(name)) {
      throw ArgumentError('unsafe zip entry name');
    }
  }

  final dest = File(destPath);
  final raf = await dest.open(mode: FileMode.write);
  try {
    await raf.truncate(0);
    final now = DateTime.now();
    final records = <_CentralRecord>[];
    await _writeStoredBytes(
      raf,
      records,
      name: 'data.json',
      bytes: journalJson,
      when: now,
    );
    for (var i = 0; i < entryNames.length; i++) {
      await _writeStoredFile(
        raf,
        records,
        name: entryNames[i],
        file: File(filePaths[i]),
        when: now,
      );
    }
    await _writeCentralDirectory(raf, records);
    await raf.flush();
  } catch (e) {
    try {
      await raf.close();
    } catch (_) {}
    try {
      if (await dest.exists()) await dest.delete();
    } catch (_) {}
    rethrow;
  }
  await raf.close();
}

Future<void> _writeStoredBytes(
  RandomAccessFile raf,
  List<_CentralRecord> records, {
  required String name,
  required Uint8List bytes,
  required DateTime when,
}) async {
  final crc = ironVibeCrc32Of(bytes);
  final offset = await raf.position();
  final dos = _dosTimeDate(when);
  await raf.writeFrom(_localHeader(name, crc, bytes.length, dos.$1, dos.$2));
  await raf.writeFrom(bytes);
  records.add(
    _CentralRecord(
      offset: offset,
      name: name,
      crc: crc,
      size: bytes.length,
      time: dos.$1,
      date: dos.$2,
    ),
  );
}

Future<void> _writeStoredFile(
  RandomAccessFile raf,
  List<_CentralRecord> records, {
  required String name,
  required File file,
  required DateTime when,
}) async {
  var crc = ironVibeCrc32Start();
  var size = 0;
  await for (final chunk in file.openRead()) {
    crc = ironVibeCrc32Update(crc, chunk);
    size += chunk.length;
  }
  final finished = ironVibeCrc32End(crc);
  final offset = await raf.position();
  final dos = _dosTimeDate(when);
  await raf.writeFrom(_localHeader(name, finished, size, dos.$1, dos.$2));
  await for (final chunk in file.openRead()) {
    await raf.writeFrom(chunk);
  }
  records.add(
    _CentralRecord(
      offset: offset,
      name: name,
      crc: finished,
      size: size,
      time: dos.$1,
      date: dos.$2,
    ),
  );
}

Future<void> _writeCentralDirectory(
  RandomAccessFile raf,
  List<_CentralRecord> records,
) async {
  if (records.length > 0xFFFF) {
    throw StateError('too many zip entries');
  }
  final cdOffset = await raf.position();
  for (final record in records) {
    final nameBytes = _nameBytes(record.name);
    final header = BytesBuilder(copy: false);
    _u32(header, _kSigCentral);
    _u16(header, 20);
    _u16(header, 20);
    _u16(header, _kUtf8Flag);
    _u16(header, 0);
    _u16(header, record.time);
    _u16(header, record.date);
    _u32(header, record.crc);
    _u32(header, record.size);
    _u32(header, record.size);
    _u16(header, nameBytes.length);
    _u16(header, 0);
    _u16(header, 0);
    _u16(header, 0);
    _u16(header, 0);
    _u32(header, 0);
    _u32(header, record.offset);
    header.add(nameBytes);
    await raf.writeFrom(header.takeBytes());
  }
  final cdEnd = await raf.position();
  final cdSize = cdEnd - cdOffset;
  final eocd = BytesBuilder(copy: false);
  _u32(eocd, _kSigEocd);
  _u16(eocd, 0);
  _u16(eocd, 0);
  _u16(eocd, records.length);
  _u16(eocd, records.length);
  _u32(eocd, cdSize);
  _u32(eocd, cdOffset);
  _u16(eocd, 0);
  await raf.writeFrom(eocd.takeBytes());
}

Uint8List _localHeader(String name, int crc, int size, int time, int date) {
  final nameBytes = _nameBytes(name);
  final header = BytesBuilder(copy: false);
  _u32(header, _kSigLocal);
  _u16(header, 20);
  _u16(header, _kUtf8Flag);
  _u16(header, 0);
  _u16(header, time);
  _u16(header, date);
  _u32(header, crc);
  _u32(header, size);
  _u32(header, size);
  _u16(header, nameBytes.length);
  _u16(header, 0);
  header.add(nameBytes);
  return header.takeBytes();
}

Uint8List _nameBytes(String name) {
  final bytes = Uint8List.fromList(name.codeUnits);
  for (final unit in name.codeUnits) {
    if (unit > 127) {
      throw ArgumentError('zip entry name must be ascii');
    }
  }
  if (bytes.length > 240) throw ArgumentError('zip entry name is too long');
  return bytes;
}

(int, int) _dosTimeDate(DateTime when) {
  final local = when.toLocal();
  var year = local.year;
  if (year < 1980) year = 1980;
  if (year > 2107) year = 2107;
  final time = (local.hour << 11) | (local.minute << 5) | (local.second >> 1);
  final date = ((year - 1980) << 9) | (local.month << 5) | local.day;
  return (time, date);
}

void _u16(BytesBuilder out, int value) {
  out.addByte(value & 0xff);
  out.addByte((value >> 8) & 0xff);
}

void _u32(BytesBuilder out, int value) {
  out.addByte(value & 0xff);
  out.addByte((value >> 8) & 0xff);
  out.addByte((value >> 16) & 0xff);
  out.addByte((value >> 24) & 0xff);
}

int _readU16(Uint8List bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

int _readU32(Uint8List bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);

Future<List<IronVibeZipEntry>> ironVibeZipListEntries(File zip) async {
  final raf = await zip.open();
  final entries = <IronVibeZipEntry>[];
  try {
    while (true) {
      final sigBytes = await _tryRead(raf, 4);
      if (sigBytes == null) break;
      final sig = _readU32(sigBytes, 0);
      if (sig == _kSigCentral || sig == _kSigEocd) break;
      if (sig != _kSigLocal) throw const FormatException('bad zip');
      final fixed = await _readExact(raf, 26);
      final flags = _readU16(fixed, 2);
      final method = _readU16(fixed, 4);
      final crc = _readU32(fixed, 10);
      final compressed = _readU32(fixed, 14);
      final uncompressed = _readU32(fixed, 18);
      final nameLen = _readU16(fixed, 22);
      final extraLen = _readU16(fixed, 24);
      if ((flags & 0x1) != 0 || (flags & 0x8) != 0) {
        throw const FormatException('unsupported zip');
      }
      if (nameLen > 8192 || extraLen > 8192) {
        throw const FormatException('bad zip');
      }
      final nameBytes = await _readExact(raf, nameLen);
      if (extraLen > 0) await _readExact(raf, extraLen);
      final name = String.fromCharCodes(nameBytes);
      final dataOffset = await raf.position();
      final stored = method == 0;
      if (stored && compressed != uncompressed) {
        throw const FormatException('bad zip');
      }
      final skip = stored ? uncompressed : compressed;
      entries.add(
        IronVibeZipEntry(
          name: name,
          method: method,
          size: stored ? uncompressed : compressed,
          crc: crc,
          dataOffset: dataOffset,
        ),
      );
      await raf.setPosition(dataOffset + skip);
    }
  } finally {
    await raf.close();
  }
  return entries;
}

Future<Uint8List> ironVibeZipReadEntryBytes(
  File zip,
  IronVibeZipEntry entry, {
  required int maxBytes,
}) async {
  if (entry.method != 0) throw const FormatException('compressed zip entry');
  if (entry.size < 0 || entry.size > maxBytes) {
    throw const FormatException('zip entry is too large');
  }
  final raf = await zip.open();
  try {
    await raf.setPosition(entry.dataOffset);
    final bytes = await _readExact(raf, entry.size);
    if (ironVibeCrc32Of(bytes) != entry.crc) {
      throw const FormatException('zip crc mismatch');
    }
    return bytes;
  } finally {
    await raf.close();
  }
}

/// Copies one stored entry to [dest]. The destination path is chosen by the
/// caller; the entry name is never used as a filesystem path.
Future<void> ironVibeZipExtractEntry(
  File zip,
  IronVibeZipEntry entry,
  File dest, {
  required int maxBytes,
}) async {
  if (entry.method != 0) throw const FormatException('compressed zip entry');
  if (entry.size <= 0 || entry.size > maxBytes) {
    throw const FormatException('zip entry is too large');
  }
  final parent = dest.parent;
  if (!await parent.exists()) await parent.create(recursive: true);
  final part = File('${dest.path}.part');
  final input = await zip.open();
  RandomAccessFile? output;
  var crc = ironVibeCrc32Start();
  try {
    output = await part.open(mode: FileMode.write);
    await output.truncate(0);
    await input.setPosition(entry.dataOffset);
    var left = entry.size;
    final buf = Uint8List(64 * 1024);
    while (left > 0) {
      final want = left > buf.length ? buf.length : left;
      final read = await input.readInto(buf, 0, want);
      if (read != want) throw const FormatException('truncated zip');
      crc = ironVibeCrc32Update(crc, buf, read);
      await output.writeFrom(buf, 0, read);
      left -= read;
    }
    await output.close();
    output = null;
  } catch (e) {
    try {
      await output?.close();
    } catch (_) {}
    try {
      if (await part.exists()) await part.delete();
    } catch (_) {}
    rethrow;
  } finally {
    await input.close();
  }
  if (ironVibeCrc32End(crc) != entry.crc) {
    try {
      if (await part.exists()) await part.delete();
    } catch (_) {}
    throw const FormatException('zip crc mismatch');
  }
  if (await dest.exists()) await dest.delete();
  await part.rename(dest.path);
}

Future<Uint8List?> _tryRead(RandomAccessFile raf, int n) async {
  final out = Uint8List(n);
  var got = 0;
  while (got < n) {
    final read = await raf.readInto(out, got, n);
    if (read <= 0) {
      if (got == 0) return null;
      throw const FormatException('truncated zip');
    }
    got += read;
  }
  return out;
}

Future<Uint8List> _readExact(RandomAccessFile raf, int n) async {
  final bytes = await _tryRead(raf, n);
  if (bytes == null) throw const FormatException('truncated zip');
  return bytes;
}
