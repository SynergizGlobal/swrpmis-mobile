import 'package:flutter/foundation.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_list.dart';

@immutable
class MailThreadAttachment {
  const MailThreadAttachment({
    required this.name,
    this.id,
    this.repositoryDocumentId,
  });

  final String name;
  final int? id;
  final int? repositoryDocumentId;

  bool get canOpenFromServer => id != null && id! > 0;

  bool get canOpenFromRepository =>
      repositoryDocumentId != null && repositoryDocumentId! > 0;

  bool get canPreviewOrDownload => canOpenFromServer || canOpenFromRepository;
}

@immutable
class MailThreadMessage {
  const MailThreadMessage({
    required this.id,
    required this.mailId,
    required this.threadId,
    required this.parentMessageId,
    required this.senderId,
    required this.senderName,
    required this.subject,
    required this.body,
    required this.action,
    required this.sentAt,
    required this.toUserIds,
    required this.ccUserIds,
    required this.bccUserIds,
    required this.attachments,
    this.toUserNames = const <String>[],
    this.ccUserNames = const <String>[],
    this.projectId = '',
    this.projectName = '',
    this.contractId = '',
    this.contractShortName = '',
    this.contractName = '',
    this.referenceId = '',
    this.correspondenceLetterNo = '',
    this.category = '',
    this.priority = '',
    this.requiredResponse,
    this.targetResponseDate,
    this.tags = const <String>[],
  });

  final int id;
  final int mailId;
  final int? threadId;
  final int? parentMessageId;
  final String senderId;
  final String senderName;
  final String subject;
  final String body;
  final String action;
  final DateTime? sentAt;
  final List<String> toUserIds;
  final List<String> ccUserIds;
  final List<String> bccUserIds;
  final List<String> toUserNames;
  final List<String> ccUserNames;
  final List<MailThreadAttachment> attachments;
  final String projectId;
  final String projectName;
  final String contractId;
  final String contractShortName;
  final String contractName;
  final String referenceId;
  final String correspondenceLetterNo;
  final String category;
  final String priority;
  final bool? requiredResponse;
  final DateTime? targetResponseDate;
  final List<String> tags;

  String get displaySender {
    final String name = senderName.trim();
    final String id = senderId.trim();
    if (name.isNotEmpty && id.isNotEmpty && name != id) {
      return '$name ($id)';
    }
    if (name.isNotEmpty) {
      return name;
    }
    if (id.isNotEmpty) {
      return id;
    }
    return 'Unknown';
  }

  /// Prefer display names when API provides `*UserNames`; fall back to ids.
  List<String> get toDisplayLabels =>
      mailRecipientDisplayLabels(names: toUserNames, ids: toUserIds);

  List<String> get ccDisplayLabels =>
      mailRecipientDisplayLabels(names: ccUserNames, ids: ccUserIds);

  String get displaySubject =>
      subject.trim().isEmpty ? '(No Subject)' : subject.trim();

  String get actionLabel {
    final String raw = action.trim().toUpperCase();
    if (raw.isEmpty) {
      return 'MESSAGE';
    }
    return raw;
  }

  String get avatarLetter {
    final String source = senderName.trim().isNotEmpty
        ? senderName.trim()
        : senderId.trim();
    if (source.isEmpty) {
      return '?';
    }
    return source.substring(0, 1).toUpperCase();
  }

  MailThreadMessage copyWith({
    List<MailThreadAttachment>? attachments,
    List<String>? toUserIds,
    List<String>? ccUserIds,
    List<String>? toUserNames,
    List<String>? ccUserNames,
    String? referenceId,
    String? correspondenceLetterNo,
    String? senderName,
  }) {
    return MailThreadMessage(
      id: id,
      mailId: mailId,
      threadId: threadId,
      parentMessageId: parentMessageId,
      senderId: senderId,
      senderName: senderName ?? this.senderName,
      subject: subject,
      body: body,
      action: action,
      sentAt: sentAt,
      toUserIds: toUserIds ?? this.toUserIds,
      ccUserIds: ccUserIds ?? this.ccUserIds,
      bccUserIds: bccUserIds,
      toUserNames: toUserNames ?? this.toUserNames,
      ccUserNames: ccUserNames ?? this.ccUserNames,
      attachments: attachments ?? this.attachments,
      projectId: projectId,
      projectName: projectName,
      contractId: contractId,
      contractShortName: contractShortName,
      contractName: contractName,
      referenceId: referenceId ?? this.referenceId,
      correspondenceLetterNo:
          correspondenceLetterNo ?? this.correspondenceLetterNo,
      category: category,
      priority: priority,
      requiredResponse: requiredResponse,
      targetResponseDate: targetResponseDate,
      tags: tags,
    );
  }
}

/// Prefer names when present; pair `Name (id)` when both lists align.
List<String> mailRecipientDisplayLabels({
  required List<String> names,
  required List<String> ids,
}) {
  final List<String> cleanNames = names
      .map((String s) => s.trim())
      .where((String s) => s.isNotEmpty)
      .toList(growable: false);
  final List<String> cleanIds = ids
      .map((String s) => s.trim())
      .where((String s) => s.isNotEmpty)
      .toList(growable: false);
  if (cleanNames.isEmpty) {
    return cleanIds;
  }
  if (cleanIds.isEmpty || cleanIds.length != cleanNames.length) {
    return cleanNames;
  }
  final List<String> out = <String>[];
  for (int i = 0; i < cleanNames.length; i++) {
    final String name = cleanNames[i];
    final String id = cleanIds[i];
    if (name == id) {
      out.add(name);
    } else {
      out.add('$name ($id)');
    }
  }
  return out;
}

/// Header metadata for the thread view (from list item / compose fields).
@immutable
class MailThreadHeaderMeta {
  const MailThreadHeaderMeta({
    required this.subject,
    required this.referenceId,
    required this.category,
    required this.priority,
    required this.requiredResponse,
    required this.targetResponseDate,
    required this.status,
    required this.senderName,
    required this.senderId,
    required this.to,
    required this.cc,
    this.projectId = '',
    this.projectName = '',
    this.contractId = '',
    this.contractShortName = '',
    this.contractName = '',
    this.correspondenceLetterNo = '',
    this.tags = const <String>[],
  });

  final String subject;
  final String referenceId;
  final String category;
  final String priority;
  final bool requiredResponse;
  final DateTime? targetResponseDate;
  final String status;
  final String senderName;
  final String senderId;
  final List<String> to;
  final List<String> cc;
  final String projectId;
  final String projectName;
  final String contractId;
  final String contractShortName;
  final String contractName;
  final String correspondenceLetterNo;
  final List<String> tags;

  factory MailThreadHeaderMeta.fromMessage(MailMessage message) {
    return MailThreadHeaderMeta(
      subject: message.displaySubject,
      referenceId: message.referenceId,
      category: message.category,
      priority: message.priority,
      requiredResponse: message.requiredResponse,
      targetResponseDate: message.targetResponseDate,
      status: message.status,
      senderName: message.senderEmail.isNotEmpty
          ? message.senderEmail
          : message.displaySender,
      senderId: message.senderId,
      to: message.to.isNotEmpty
          ? message.to
          : (message.recipientEmail.isEmpty
                ? const <String>[]
                : <String>[message.recipientEmail]),
      cc: message.cc,
      projectId: message.projectId,
      projectName: message.projectName,
      contractId: message.contractId,
      contractShortName: message.contractShortName,
      contractName: message.contractName,
      correspondenceLetterNo: message.correspondenceLetterNo,
      tags: message.tags,
    );
  }

  String get displaySubject =>
      subject.trim().isEmpty ? '(No Subject)' : subject.trim();

  String get displaySender {
    final String name = senderName.trim();
    final String id = senderId.trim();
    if (name.isNotEmpty && id.isNotEmpty && name != id) {
      return '$name ($id)';
    }
    if (name.isNotEmpty) {
      return name;
    }
    return id;
  }

  String get avatarLetter {
    final String source = senderName.trim().isNotEmpty
        ? senderName.trim()
        : senderId.trim();
    if (source.isEmpty) {
      return '?';
    }
    return source.substring(0, 1).toUpperCase();
  }
}
