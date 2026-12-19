import 'package:flutter/foundation.dart';

@immutable
class RepositoryItem {
  const RepositoryItem({
    required this.id,
    required this.documentName,
    required this.fileName,
    required this.filePath,
    required this.category,
    required this.parentId,
    required this.isFolder,
    required this.fileSize,
    required this.mimeType,
    this.isMailAttachment = false,
    this.mailDirection,
    this.virtualKey,
    this.mailId,
    this.mailDate,
    this.referenceId,
  });

  /// Synthetic root entries that mirror the web My Repository UI.
  static const List<RepositoryItem> mailVirtualFolders = <RepositoryItem>[
    RepositoryItem(
      id: 0,
      documentName: 'Incoming Attachments',
      fileName: null,
      filePath: null,
      category: 'Mail Attachments',
      parentId: null,
      isFolder: true,
      fileSize: null,
      mimeType: null,
      virtualKey: mailIncomingKey,
      mailDirection: 'incoming',
    ),
    RepositoryItem(
      id: 0,
      documentName: 'Outgoing Attachments',
      fileName: null,
      filePath: null,
      category: 'Mail Attachments',
      parentId: null,
      isFolder: true,
      fileSize: null,
      mimeType: null,
      virtualKey: mailOutgoingKey,
      mailDirection: 'outgoing',
    ),
  ];

  static const String mailIncomingKey = 'mail-incoming';
  static const String mailOutgoingKey = 'mail-outgoing';

  /// Client-side folder under Incoming/Outgoing (matches web `virtualType: mail-group`).
  static const String mailGroupKey = 'mail-group';

  final int id;
  final String documentName;
  final String? fileName;
  final String? filePath;
  final String category;
  final int? parentId;
  final bool isFolder;
  final int? fileSize;
  final String? mimeType;

  /// True for files loaded from `/api/documents/repository/mail/{direction}`.
  final bool isMailAttachment;

  /// `incoming` / `outgoing` for virtual mail folders and their files.
  final String? mailDirection;

  /// Non-null for synthetic folders (`mail-incoming` / `mail-outgoing` / `mail-group`).
  final String? virtualKey;

  /// Mail id used to group attachments under Incoming/Outgoing (web client grouping).
  final int? mailId;

  /// `yyyy-mm-dd` (or `unknown-date`) from attachment `createdAt`, part of group key.
  final String? mailDate;

  /// Mail reference / correspondence id; used in folder display name when present.
  final String? referenceId;

  bool get isVirtualFolder => virtualKey != null && isFolder;

  bool get isMailGroupFolder =>
      virtualKey == mailGroupKey && isFolder && mailId != null;

  String get displayName {
    final String name = documentName.trim();
    if (name.isNotEmpty) {
      return name;
    }
    return (fileName ?? '').trim().isEmpty ? 'Untitled' : fileName!.trim();
  }

  String get sizeLabel {
    final int? bytes = fileSize;
    if (bytes == null || bytes <= 0) {
      return isFolder ? 'Folder' : '—';
    }
    if (bytes < 1024) {
      return '$bytes B';
    }
    final double kb = bytes / 1024;
    if (kb < 1024) {
      return '${kb.toStringAsFixed(2)} KB';
    }
    return '${(kb / 1024).toStringAsFixed(2)} MB';
  }

  /// Maps folder titles like "Incoming" / "Incoming Attachments" to mail API
  /// direction segments used by the web app.
  static String? mailDirectionFromName(String? name) {
    final String normalized = (name ?? '').trim().toLowerCase();
    if (normalized == 'incoming' || normalized == 'incoming attachments') {
      return 'incoming';
    }
    if (normalized == 'outgoing' || normalized == 'outgoing attachments') {
      return 'outgoing';
    }
    return null;
  }
}
