import 'dart:io';
import 'dart:typed_data';

import 'package:fitness_app/main.dart';
import 'package:fitness_app/src/iron_vibe_zip_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<Client> savedClients;
  late Directory root;

  setUp(() async {
    savedClients = [for (final client in clients) client.copy()];
    clients = [];
    root = await Directory.systemTemp.createTemp('ironvibe_files_');
    ironVibeClientFilesRootOverride = root;
  });

  tearDown(() async {
    clients = savedClients;
    ironVibeClientFilesRootOverride = null;
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('crc32 matches the known check value', () {
    expect(ironVibeCrc32Of('123456789'.codeUnits), 0xCBF43926);
  });

  test('zip entry names reject traversal', () {
    expect(ironVibeZipEntryNameOk('data.json'), isTrue);
    expect(ironVibeZipEntryNameOk('avatars/client-1.jpg'), isTrue);
    expect(
      ironVibeZipEntryNameOk('files/client-1/file_1.pdf'),
      isTrue,
    );
    expect(ironVibeZipEntryNameOk('../evil.txt'), isFalse);
    expect(ironVibeZipEntryNameOk('files/../../evil.txt'), isFalse);
    expect(ironVibeZipEntryNameOk('/files/a/b.pdf'), isFalse);
  });

  test('client json keeps attachment names and not file bytes', () {
    final client = Client(
      'Masha',
      'strength',
      id: 'client-1',
      attachments: [
        ClientAttachment(
          id: 'file-1',
          name: 'InBody.pdf',
          ext: 'pdf',
          mime: 'application/pdf',
          size: 1200,
          addedAt: DateTime.utc(2026, 11, 30, 12),
        ),
      ],
    );
    final json = client.toJson();
    expect(json.containsKey('attachments'), isTrue);
    expect(json.toString().contains('InBody.pdf'), isTrue);
    final restored = Client.fromJson(json);
    expect(restored.attachments, hasLength(1));
    expect(restored.attachments.single.name, 'InBody.pdf');
    expect(restored.attachments.single.size, 1200);
    expect(Client('Empty', '').toJson().containsKey('attachments'), isFalse);
  });

  test('merge adds a missing document onto an existing client', () {
    final existing = Client('Masha', 'keep this', id: 'client-1');
    clients.add(existing);
    final incoming = Client(
      'Masha',
      'other goal',
      id: 'client-1',
      attachments: [
        ClientAttachment(
          id: 'file-1',
          name: 'labs.pdf',
          ext: 'pdf',
          mime: 'application/pdf',
          size: 10,
          addedAt: DateTime.utc(2026, 1, 2),
        ),
      ],
    );
    final found = ironVibeFindClientForBackupMerge(incoming);
    expect(found, same(existing));
    expect(ironVibeMergeClientAttachments(existing, incoming.attachments), 1);
    expect(ironVibeMergeClientAttachments(existing, incoming.attachments), 0);
    expect(existing.goal, 'keep this');
    expect(existing.attachments, hasLength(1));
  });

  test('stored zip roundtrips a document without loading it as json', () async {
    final source = File('${root.path}/source.pdf');
    final payload = Uint8List.fromList(List<int>.generate(4000, (i) => i % 251));
    await source.writeAsBytes(payload);
    final zipPath = '${root.path}/backup.zip';
    final journal = Uint8List.fromList('{"version":1,"clients":[]}'.codeUnits);
    await ironVibeWriteStoredZip(
      destPath: zipPath,
      journalJson: journal,
      entryNames: ['files/client-1/file-1.pdf'],
      filePaths: [source.path],
    );

    final zip = File(zipPath);
    final entries = await ironVibeZipListEntries(zip);
    expect(entries.map((entry) => entry.name), [
      'data.json',
      'files/client-1/file-1.pdf',
    ]);
    final readJournal = await ironVibeReadZipJournal(zip);
    expect(readJournal['version'], 1);

    final client = Client(
      'Masha',
      '',
      id: 'client-1',
      attachments: [
        ClientAttachment(
          id: 'file-1',
          name: 'InBody.pdf',
          ext: 'pdf',
          mime: 'application/pdf',
          size: payload.length,
          addedAt: DateTime.utc(2026, 11, 30),
        ),
      ],
    );
    clients.add(client);
    final copied = await ironVibeImportAttachmentFilesFromZip(zip, {
      'clients': [client.toJson()],
    });
    expect(copied, hasLength(1));
    expect(await copied.single.readAsBytes(), payload);

    final again = await ironVibeImportAttachmentFilesFromZip(zip, {
      'clients': [client.toJson()],
    });
    expect(again, isEmpty);

    final hostile = File('${root.path}/hostile.zip');
    await _writeHostileZip(hostile, root);
    clients.add(
      Client(
        'Other',
        '',
        id: 'other-1',
        attachments: [
          ClientAttachment(
            id: 'file-9',
            name: 'note.pdf',
            ext: 'pdf',
            mime: 'application/pdf',
            size: 4,
            addedAt: DateTime.utc(2026, 11, 30),
          ),
        ],
      ),
    );
    final fromHostile = await ironVibeImportAttachmentFilesFromZip(
      hostile,
      {
        'clients': [clients.last.toJson()],
      },
    );
    expect(fromHostile, hasLength(1));
    expect(await File('${root.path}/evil.txt').exists(), isFalse);
    expect(
      await File('${root.path}/other-1/file-9.pdf').readAsString(),
      'ok\n',
    );
  });

  test('a damaged zip entry is not left on disk', () async {
    final source = File('${root.path}/source.pdf');
    await source.writeAsBytes(const [1, 2, 3, 4, 5, 6, 7, 8]);
    final zipPath = '${root.path}/backup.zip';
    await ironVibeWriteStoredZip(
      destPath: zipPath,
      journalJson: Uint8List.fromList('{}'.codeUnits),
      entryNames: ['files/client-1/file-1.pdf'],
      filePaths: [source.path],
    );
    final zip = File(zipPath);
    final entries = await ironVibeZipListEntries(zip);
    final entry = entries.singleWhere(
      (item) => item.name == 'files/client-1/file-1.pdf',
    );
    final bytes = await zip.readAsBytes();
    bytes[entry.dataOffset] ^= 0xff;
    await zip.writeAsBytes(bytes);
    final broken = (await ironVibeZipListEntries(zip)).singleWhere(
      (item) => item.name == 'files/client-1/file-1.pdf',
    );
    final dest = File('${root.path}/out.pdf');
    expect(
      () => ironVibeZipExtractEntry(
        zip,
        broken,
        dest,
        maxBytes: kIronVibeClientFileMaxBytes,
      ),
      throwsA(isA<FormatException>()),
    );
    expect(await dest.exists(), isFalse);
  });

  test('full backup import copies a client photo', () async {
    final avatar = File('${root.path}/face.jpg');
    await avatar.writeAsBytes(const [9, 8, 7, 6, 5]);
    final zipPath = '${root.path}/with-avatar.zip';
    await ironVibeWriteStoredZip(
      destPath: zipPath,
      journalJson: Uint8List.fromList('{}'.codeUnits),
      entryNames: ['avatars/client-1.jpg'],
      filePaths: [avatar.path],
    );
    clients.add(Client('Masha', '', id: 'client-1'));
    final copied = await ironVibeImportAvatarsFromZip(File(zipPath), {
      'clients': [
        {'name': 'Masha', 'goal': '', 'id': 'client-1'},
      ],
    });
    expect(copied, hasLength(1));
    expect(await copied.single.readAsBytes(), [9, 8, 7, 6, 5]);
    final again = await ironVibeImportAvatarsFromZip(File(zipPath), {
      'clients': [
        {'name': 'Masha', 'goal': '', 'id': 'client-1'},
      ],
    });
    expect(again, isEmpty);
  });
}

Future<void> _writeHostileZip(File dest, Directory scratch) async {
  final good = File('${scratch.path}/good.pdf');
  await good.writeAsString('ok\n');
  final zipPath = '${scratch.path}/partial.zip';
  await ironVibeWriteStoredZip(
    destPath: zipPath,
    journalJson: Uint8List.fromList('{}'.codeUnits),
    entryNames: ['files/other-1/file-9.pdf'],
    filePaths: [good.path],
  );
  final built = await File(zipPath).readAsBytes();
  final evilName = '../evil.txt'.codeUnits;
  final evilBody = 'nope'.codeUnits;
  final crc = ironVibeCrc32Of(evilBody);
  final header = BytesBuilder(copy: false);
  void u16(int value) {
    header.addByte(value & 0xff);
    header.addByte((value >> 8) & 0xff);
  }

  void u32(int value) {
    header.addByte(value & 0xff);
    header.addByte((value >> 8) & 0xff);
    header.addByte((value >> 16) & 0xff);
    header.addByte((value >> 24) & 0xff);
  }

  u32(0x04034b50);
  u16(20);
  u16(0x0800);
  u16(0);
  u16(0);
  u16(0x21);
  u32(crc);
  u32(evilBody.length);
  u32(evilBody.length);
  u16(evilName.length);
  u16(0);
  header.add(evilName);
  header.add(evilBody);
  final extra = header.takeBytes();
  // Local headers are scanned until the central directory. Put the hostile
  // entry first so a reader that used names as paths would write it, then
  // the real archive. The central directory of the second zip is enough for
  // our reader because it stops at the first central signature only after
  // the local headers it already saw. Rebuild as one local-header stream:
  // hostile local header, then the original local headers, dropping the
  // original central directory.
  final originalEntries = await ironVibeZipListEntries(File(zipPath));
  final kept = BytesBuilder(copy: false);
  kept.add(extra);
  for (final entry in originalEntries) {
    final start = entry.dataOffset - (30 + entry.name.length);
    final end = entry.dataOffset + entry.size;
    kept.add(built.sublist(start, end));
  }
  await dest.writeAsBytes(kept.takeBytes());
}
