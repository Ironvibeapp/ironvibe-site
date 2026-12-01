part of 'package:fitness_app/main.dart';

const int kIronVibeClientFileMaxBytes = 32 * 1024 * 1024;
const int kIronVibeJournalJsonMaxBytes = 32 * 1024 * 1024;

const Set<String> ironVibeClientAttachmentExtensions = {
  'pdf',
  'png',
  'jpg',
  'jpeg',
  'webp',
  'gif',
  'heic',
  'heif',
};

final RegExp _kStorageId = RegExp(r'^[A-Za-z0-9_-]{1,80}$');

bool ironVibeStorageIdOk(String id) => _kStorageId.hasMatch(id);

Directory? ironVibeClientFilesRootOverride;

String ironVibeSanitizeAttachmentName(String raw) {
  var name = raw.trim();
  final slash = name.lastIndexOf(RegExp(r'[/\\]'));
  if (slash >= 0) name = name.substring(slash + 1);
  name = name.replaceAll(RegExp(r'[\x00-\x1f]'), '');
  name = name.trim();
  if (name.length > 120) name = name.substring(name.length - 120);
  return name;
}

String? ironVibeAttachmentExtOf(String name) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return null;
  final ext = name.substring(dot + 1).toLowerCase();
  if (!ironVibeClientAttachmentExtensions.contains(ext)) return null;
  return ext;
}

String ironVibeMimeForAttachmentExt(String ext) {
  switch (ext) {
    case 'pdf':
      return 'application/pdf';
    case 'png':
      return 'image/png';
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'webp':
      return 'image/webp';
    case 'gif':
      return 'image/gif';
    case 'heic':
      return 'image/heic';
    case 'heif':
      return 'image/heif';
    default:
      return 'application/octet-stream';
  }
}

bool ironVibeAttachmentPreviewsInApp(String ext) {
  switch (ext) {
    case 'png':
    case 'jpg':
    case 'jpeg':
    case 'webp':
    case 'gif':
      return true;
    default:
      return false;
  }
}

String ironVibeFormatByteSize(int bytes) {
  if (bytes <= 0) return '0 KB';
  const kb = 1024;
  const mb = 1024 * 1024;
  const gb = 1024 * 1024 * 1024;
  if (bytes < kb) return '$bytes B';
  if (bytes < mb) return '${(bytes / kb).round()} KB';
  if (bytes < gb) {
    final value = bytes / mb;
    if (value >= 10) return '${value.round()} MB';
    final text = value.toStringAsFixed(1);
    return text.endsWith('.0') ? '${value.round()} MB' : '$text MB';
  }
  return '${(bytes / gb).toStringAsFixed(1)} GB';
}

String ironVibeFormatAttachmentDate(DateTime when) {
  final local = when.toLocal();
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day.$month.${local.year}';
}

String ironVibeAttachmentZipName(String clientId, ClientAttachment attachment) {
  return 'files/$clientId/${attachment.id}.${attachment.ext}';
}

Future<Directory> ironVibeClientFilesRoot() async {
  final override = ironVibeClientFilesRootOverride;
  if (override != null) return override;
  final docs = await getApplicationDocumentsDirectory();
  return Directory('${docs.path}/client_files');
}

Future<File> ironVibeClientAttachmentFile(
  String clientId,
  ClientAttachment attachment,
) async {
  final root = await ironVibeClientFilesRoot();
  return File(
    '${root.path}/$clientId/${attachment.id}.${attachment.ext}',
  );
}

const int kIronVibeAvatarMaxBytes = 2 * 1024 * 1024;

String ironVibeAvatarZipName(String clientId) => 'avatars/$clientId.jpg';

Future<File> ironVibeClientAvatarFile(String clientId) async {
  final root = await ironVibeClientFilesRoot();
  return File('${root.path}/avatars/$clientId.jpg');
}

Future<void> ironVibeSaveClientAvatar({
  required String clientId,
  required String sourcePath,
}) async {
  if (!ironVibeStorageIdOk(clientId)) {
    throw ArgumentError('client id');
  }
  final dest = await ironVibeClientAvatarFile(clientId);
  final parent = dest.parent;
  if (!await parent.exists()) await parent.create(recursive: true);
  final part = File('${dest.path}.part');
  final source = File(sourcePath);
  await source.openRead().pipe(part.openWrite());
  if (await dest.exists()) await dest.delete();
  await part.rename(dest.path);
}

Future<void> ironVibeDeleteClientAvatar(String? clientId) async {
  final id = clientId?.trim() ?? '';
  if (!ironVibeStorageIdOk(id)) return;
  final file = await ironVibeClientAvatarFile(id);
  if (await file.exists()) await file.delete();
}

Future<void> ironVibeDeleteStoredClientFiles(String? clientId) async {
  final id = clientId?.trim() ?? '';
  if (!ironVibeStorageIdOk(id)) return;
  final root = await ironVibeClientFilesRoot();
  final dir = Directory('${root.path}/$id');
  if (await dir.exists()) await dir.delete(recursive: true);
}

Future<void> ironVibeDeleteStoredAttachment(
  String clientId,
  ClientAttachment attachment,
) async {
  if (!ironVibeStorageIdOk(clientId)) return;
  final file = await ironVibeClientAttachmentFile(clientId, attachment);
  if (await file.exists()) await file.delete();
}

enum IronVibeAttachmentStoreIssue { unsupported, tooLarge, unreadable }

class IronVibeAttachmentStoreResult {
  final ClientAttachment? attachment;
  final IronVibeAttachmentStoreIssue? issue;
  const IronVibeAttachmentStoreResult._({this.attachment, this.issue});
  const IronVibeAttachmentStoreResult.saved(ClientAttachment attachment)
    : this._(attachment: attachment);
  const IronVibeAttachmentStoreResult.failed(IronVibeAttachmentStoreIssue issue)
    : this._(issue: issue);
}

Future<IronVibeAttachmentStoreResult> ironVibeStoreClientAttachment({
  required Client client,
  required String sourcePath,
  required String displayName,
}) async {
  final safeName = ironVibeSanitizeAttachmentName(displayName);
  final ext = ironVibeAttachmentExtOf(safeName);
  if (ext == null) {
    return const IronVibeAttachmentStoreResult.failed(
      IronVibeAttachmentStoreIssue.unsupported,
    );
  }
  final source = File(sourcePath);
  int length;
  try {
    if (!await source.exists()) {
      return const IronVibeAttachmentStoreResult.failed(
        IronVibeAttachmentStoreIssue.unreadable,
      );
    }
    length = await source.length();
  } catch (_) {
    return const IronVibeAttachmentStoreResult.failed(
      IronVibeAttachmentStoreIssue.unreadable,
    );
  }
  if (length <= 0) {
    return const IronVibeAttachmentStoreResult.failed(
      IronVibeAttachmentStoreIssue.unreadable,
    );
  }
  if (length > kIronVibeClientFileMaxBytes) {
    return const IronVibeAttachmentStoreResult.failed(
      IronVibeAttachmentStoreIssue.tooLarge,
    );
  }
  final id = client.id?.trim();
  if (id == null || !ironVibeStorageIdOk(id)) {
    return const IronVibeAttachmentStoreResult.failed(
      IronVibeAttachmentStoreIssue.unreadable,
    );
  }
  final attachment = ClientAttachment(
    id: ironVibeNewEntityId(),
    name: safeName,
    ext: ext,
    mime: ironVibeMimeForAttachmentExt(ext),
    size: length,
    addedAt: DateTime.now(),
  );
  final dest = await ironVibeClientAttachmentFile(id, attachment);
  final part = File('${dest.path}.part');
  try {
    final parent = dest.parent;
    if (!await parent.exists()) await parent.create(recursive: true);
    final sink = part.openWrite();
    await source.openRead().pipe(sink);
    final copied = await part.length();
    if (copied != length) {
      await part.delete();
      return const IronVibeAttachmentStoreResult.failed(
        IronVibeAttachmentStoreIssue.unreadable,
      );
    }
    if (await dest.exists()) await dest.delete();
    await part.rename(dest.path);
  } catch (_) {
    try {
      if (await part.exists()) await part.delete();
    } catch (_) {}
    return const IronVibeAttachmentStoreResult.failed(
      IronVibeAttachmentStoreIssue.unreadable,
    );
  }
  return IronVibeAttachmentStoreResult.saved(attachment);
}

int ironVibeMergeClientAttachments(
  Client target,
  List<ClientAttachment> incoming,
) {
  final have = target.attachments.map((item) => item.id).toSet();
  var added = 0;
  for (final attachment in incoming) {
    if (!have.add(attachment.id)) continue;
    target.attachments.add(attachment);
    added++;
  }
  return added;
}

Client? ironVibeFindClientForBackupMerge(Client incoming) {
  final id = incoming.id?.trim();
  if (id != null && id.isNotEmpty) {
    for (final client in clients) {
      if (client.id == id) return client;
    }
  }
  final identity = ironVibeClientIdentityKey(
    incoming.name,
    lastName: incoming.lastName,
  );
  for (final client in clients) {
    if (ironVibeClientIdentityKey(client.name, lastName: client.lastName) ==
        identity) {
      return client;
    }
  }
  return null;
}

Future<int> ironVibeStoredClientAttachmentBytes() async {
  var total = 0;
  for (final client in clients) {
    final id = client.id?.trim();
    if (id == null || !ironVibeStorageIdOk(id)) continue;
    for (final attachment in client.attachments) {
      final file = await ironVibeClientAttachmentFile(id, attachment);
      if (await file.exists()) total += await file.length();
    }
    final avatar = await ironVibeClientAvatarFile(id);
    if (await avatar.exists()) total += await avatar.length();
  }
  return total;
}

Future<Map<String, dynamic>> ironVibeReadZipJournal(File zip) async {
  final entries = await ironVibeZipListEntries(zip);
  IronVibeZipEntry? journal;
  for (final entry in entries) {
    if (entry.name == 'data.json') {
      journal = entry;
      break;
    }
  }
  if (journal == null) throw const FormatException('missing journal');
  final bytes = await ironVibeZipReadEntryBytes(
    zip,
    journal,
    maxBytes: kIronVibeJournalJsonMaxBytes,
  );
  final decoded = jsonDecode(utf8.decode(bytes));
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('journal');
  }
  return decoded;
}

/// Copies attachment bytes listed in [journal] that are not already on disk.
/// The zip name uses the client id from the archive. The file is written
/// under the client who actually received that record, which is the same id
/// on a fresh import and the existing card when the person was already here.
/// Entry names are matched exactly and never used as filesystem paths.
Future<List<File>> ironVibeImportAttachmentFilesFromZip(
  File zip,
  Map<String, dynamic> journal,
) async {
  final entries = await ironVibeZipListEntries(zip);
  final byName = <String, IronVibeZipEntry>{};
  for (final entry in entries) {
    if (ironVibeZipEntryNameOk(entry.name)) byName[entry.name] = entry;
  }
  final rawClients = journal['clients'];
  final copied = <File>[];
  try {
    if (rawClients is List) {
      for (final item in rawClients) {
        final map = _jsonMap(item);
        if (map == null) continue;
        final incoming = Client.fromJson(map);
        final sourceId = incoming.id?.trim();
        if (sourceId == null || !ironVibeStorageIdOk(sourceId)) continue;
        final local = ironVibeFindClientForBackupMerge(incoming);
        final localId = local?.id?.trim();
        if (localId == null || !ironVibeStorageIdOk(localId)) continue;
        for (final attachment in incoming.attachments) {
          if (!ironVibeStorageIdOk(attachment.id)) continue;
          final expected = ironVibeAttachmentZipName(sourceId, attachment);
          final entry = byName[expected];
          if (entry == null) continue;
          final dest = await ironVibeClientAttachmentFile(localId, attachment);
          if (await dest.exists()) continue;
          await ironVibeZipExtractEntry(
            zip,
            entry,
            dest,
            maxBytes: kIronVibeClientFileMaxBytes,
          );
          copied.add(dest);
        }
      }
    }
  } catch (_) {
    for (final file in copied) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    rethrow;
  }
  return copied;
}

/// Copies client photos from `avatars/<id>.jpg`. A photo already on disk stays.
Future<List<File>> ironVibeImportAvatarsFromZip(
  File zip,
  Map<String, dynamic> journal,
) async {
  final entries = await ironVibeZipListEntries(zip);
  final byName = <String, IronVibeZipEntry>{};
  for (final entry in entries) {
    if (ironVibeZipEntryNameOk(entry.name)) byName[entry.name] = entry;
  }
  final rawClients = journal['clients'];
  final copied = <File>[];
  try {
    if (rawClients is List) {
      for (final item in rawClients) {
        final map = _jsonMap(item);
        if (map == null) continue;
        final incoming = Client.fromJson(map);
        final sourceId = incoming.id?.trim();
        if (sourceId == null || !ironVibeStorageIdOk(sourceId)) continue;
        final local = ironVibeFindClientForBackupMerge(incoming);
        final localId = local?.id?.trim();
        if (localId == null || !ironVibeStorageIdOk(localId)) continue;
        final entry = byName[ironVibeAvatarZipName(sourceId)];
        if (entry == null) continue;
        final dest = await ironVibeClientAvatarFile(localId);
        if (await dest.exists()) continue;
        await ironVibeZipExtractEntry(
          zip,
          entry,
          dest,
          maxBytes: kIronVibeAvatarMaxBytes,
        );
        copied.add(dest);
      }
    }
  } catch (_) {
    for (final file in copied) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    rethrow;
  }
  return copied;
}

class IronVibeClientDocumentImagePage extends StatelessWidget {
  final File file;
  final String title;
  const IronVibeClientDocumentImagePage({
    super.key,
    required this.file,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Semantics(
          label: title,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  child: Image.file(
                    file,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stack) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white70,
                      size: 48,
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
