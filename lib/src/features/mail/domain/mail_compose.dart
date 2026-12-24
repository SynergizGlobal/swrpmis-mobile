import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_list.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_thread.dart';

enum MailComposeMode { compose, reply, replyAll, forward }

@immutable
class MailComposeProject {
  const MailComposeProject({
    required this.projectId,
    required this.projectName,
  });

  final String projectId;
  final String projectName;

  String get label {
    final String name = projectName.trim();
    if (name.isEmpty || name == projectId) {
      return projectId;
    }
    return name;
  }
}

@immutable
class MailComposeContract {
  const MailComposeContract({
    required this.contractId,
    required this.contractShortName,
    required this.contractName,
    this.projectId = '',
  });

  final String contractId;
  final String contractShortName;
  final String contractName;
  final String projectId;

  String get label {
    final String shortName = contractShortName.trim();
    if (shortName.isNotEmpty) {
      return shortName;
    }
    final String name = contractName.trim();
    if (name.isNotEmpty) {
      return name;
    }
    return contractId;
  }
}

@immutable
class MailRecipient {
  const MailRecipient({
    required this.emailId,
    required this.userId,
    required this.username,
  });

  final String emailId;
  final String userId;
  final String username;

  String get displayName {
    if (username.trim().isNotEmpty) {
      return username.trim();
    }
    if (emailId.trim().isNotEmpty) {
      return emailId.trim();
    }
    return userId.trim();
  }

  String get chipLabel {
    final String name = displayName;
    if (userId.isEmpty || name == userId) {
      return name;
    }
    return name;
  }

  String get initial {
    final String source = displayName;
    if (source.isEmpty) {
      return '?';
    }
    return source.substring(0, 1).toUpperCase();
  }
}

@immutable
class MailComposeAttachment {
  const MailComposeAttachment({required this.name, this.path, this.bytes});

  final String name;
  final String? path;
  final List<int>? bytes;
}

@immutable
class MailDraftSaveResult {
  const MailDraftSaveResult({required this.message, this.draftId});

  final int? draftId;
  final String message;
}

@immutable
class MailComposePayload {
  const MailComposePayload({
    required this.toUserIds,
    required this.ccUserIds,
    required this.bccUserIds,
    required this.subject,
    required this.body,
    required this.projectId,
    required this.contractId,
    required this.contractShortName,
    required this.referenceId,
    required this.category,
    required this.requiredResponse,
    required this.targetResponseDate,
    required this.correspondenceLetterNo,
    required this.priority,
    required this.tags,
    required this.repositoryDocumentIds,
    this.linkedDocumentIds = const <int>[],
    this.parentMailId,
    this.threadId,
  });

  final List<String> toUserIds;
  final List<String> ccUserIds;
  final List<String> bccUserIds;
  final String subject;
  final String body;
  final String projectId;
  final String contractId;
  final String contractShortName;
  final String referenceId;
  final String category;
  final bool requiredResponse;
  final DateTime? targetResponseDate;
  final String correspondenceLetterNo;
  final String priority;
  final List<String> tags;
  final List<int> repositoryDocumentIds;
  final List<int> linkedDocumentIds;
  final int? parentMailId;
  final int? threadId;

  Map<String, dynamic> toJson() {
    final String? target = targetResponseDate == null
        ? null
        : DateFormat('yyyy-MM-dd').format(targetResponseDate!);
    return <String, dynamic>{
      'toUserIds': toUserIds,
      'ccUserIds': ccUserIds,
      'bccUserIds': bccUserIds,
      'subject': subject,
      'body': body,
      'contractId': contractId,
      'contractShortName': contractShortName,
      'projectId': projectId,
      'referenceId': referenceId,
      'category': category,
      'requiredResponse': requiredResponse,
      'targetResponseDate': target,
      'correspondenceLetterNo': correspondenceLetterNo,
      'priority': priority,
      'tags': tags,
      'repositoryDocumentIds': repositoryDocumentIds,
      'linkedDocumentIds': linkedDocumentIds,
      'parentMailId': parentMailId,
      'threadId': threadId,
    };
  }
}

@immutable
class MailComposeInitialData {
  const MailComposeInitialData({
    required this.mode,
    this.parentMailId,
    this.threadId,
    this.projectId = '',
    this.projectName = '',
    this.contractId = '',
    this.contractShortName = '',
    this.contractName = '',
    this.toUserIds = const <String>[],
    this.ccUserIds = const <String>[],
    this.bccUserIds = const <String>[],
    this.knownRecipients = const <MailRecipient>[],
    this.subject = '',
    this.body = '',
    this.referenceId = '',
    this.correspondenceLetterNo = '',
    this.category = '',
    this.requiredResponse,
    this.targetResponseDate,
    this.priority = '',
    this.tags = const <String>[],
  });

  final MailComposeMode mode;
  final int? parentMailId;
  final int? threadId;
  final String projectId;
  final String projectName;
  final String contractId;
  final String contractShortName;
  final String contractName;
  final List<String> toUserIds;
  final List<String> ccUserIds;
  final List<String> bccUserIds;
  final List<MailRecipient> knownRecipients;
  final String subject;
  final String body;
  final String referenceId;
  final String correspondenceLetterNo;
  final String category;
  final bool? requiredResponse;
  final DateTime? targetResponseDate;
  final String priority;
  final List<String> tags;
}

/// Pairs recipient user ids with parallel display-name lists from mail detail.
List<MailRecipient> mailRecipientsFromIdsAndNames({
  required List<String> ids,
  List<String> names = const <String>[],
}) {
  final List<MailRecipient> out = <MailRecipient>[];
  final Set<String> seen = <String>{};
  for (int i = 0; i < ids.length; i++) {
    final String id = ids[i].trim();
    if (id.isEmpty || !seen.add(id.toLowerCase())) {
      continue;
    }
    final String name = i < names.length ? names[i].trim() : '';
    out.add(
      MailRecipient(
        userId: id,
        username: name.isNotEmpty ? name : id,
        emailId: '',
      ),
    );
  }
  return out;
}

/// Prefill for editing an existing draft from `GET /api/mail/{id}` detail.
MailComposeInitialData buildMailDraftComposeInitialData(
  MailThreadMessage detail,
) {
  final List<MailRecipient> known = <MailRecipient>[
    ...mailRecipientsFromIdsAndNames(
      ids: detail.toUserIds,
      names: detail.toUserNames,
    ),
    ...mailRecipientsFromIdsAndNames(
      ids: detail.ccUserIds,
      names: detail.ccUserNames,
    ),
    ...mailRecipientsFromIdsAndNames(ids: detail.bccUserIds),
  ];
  final Map<String, MailRecipient> byId = <String, MailRecipient>{};
  for (final MailRecipient recipient in known) {
    byId.putIfAbsent(recipient.userId.toLowerCase(), () => recipient);
  }

  return MailComposeInitialData(
    mode: MailComposeMode.compose,
    threadId: detail.threadId ?? detail.mailId,
    projectId: detail.projectId,
    projectName: detail.projectName,
    contractId: detail.contractId,
    contractShortName: detail.contractShortName,
    contractName: detail.contractName,
    toUserIds: List<String>.from(detail.toUserIds),
    ccUserIds: List<String>.from(detail.ccUserIds),
    bccUserIds: List<String>.from(detail.bccUserIds),
    knownRecipients: byId.values.toList(growable: false),
    subject: detail.subject,
    body: detail.body,
    referenceId: detail.referenceId,
    correspondenceLetterNo: detail.correspondenceLetterNo,
    category: detail.category,
    requiredResponse: detail.requiredResponse,
    targetResponseDate: detail.targetResponseDate,
    priority: detail.priority,
    tags: List<String>.from(detail.tags),
  );
}

/// Builds prefilled compose state for Reply, Reply All, or Forward from a
/// thread and its header/list metadata.
MailComposeInitialData buildMailReplyForwardInitialData({
  required MailComposeMode mode,
  List<MailThreadMessage> threadMessages = const <MailThreadMessage>[],
  MailMessage? listMessage,
  MailThreadHeaderMeta? meta,
  int? mailId,
  String currentUserId = '',
  String currentUserEmail = '',
  String currentUserName = '',
}) {
  final MailThreadMessage? latest = threadMessages.isNotEmpty
      ? threadMessages.last
      : null;
  final MailThreadMessage? root = threadMessages.isNotEmpty
      ? threadMessages.first
      : null;

  String firstNonEmpty(Iterable<String?> candidates) {
    for (final String? raw in candidates) {
      final String text = raw?.trim() ?? '';
      if (text.isNotEmpty) {
        return text;
      }
    }
    return '';
  }

  final String projectId = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map((MailThreadMessage m) => m.projectId),
    listMessage?.projectId,
    meta?.projectId,
  ]);
  final String projectName = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map((MailThreadMessage m) => m.projectName),
    listMessage?.projectName,
    meta?.projectName,
  ]);
  final String contractId = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map((MailThreadMessage m) => m.contractId),
    listMessage?.contractId,
    meta?.contractId,
  ]);
  final String contractShortName = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map(
      (MailThreadMessage m) => m.contractShortName,
    ),
    listMessage?.contractShortName,
    meta?.contractShortName,
  ]);
  final String contractName = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map((MailThreadMessage m) => m.contractName),
    listMessage?.contractName,
    meta?.contractName,
  ]);
  final String referenceId = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map((MailThreadMessage m) => m.referenceId),
    listMessage?.referenceId,
    meta?.referenceId,
  ]);
  final String correspondenceLetterNo = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map(
      (MailThreadMessage m) => m.correspondenceLetterNo,
    ),
    listMessage?.correspondenceLetterNo,
    meta?.correspondenceLetterNo,
  ]);
  final String category = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map((MailThreadMessage m) => m.category),
    listMessage?.category,
    meta?.category,
  ]);
  final String priority = firstNonEmpty(<String?>[
    ...threadMessages.reversed.map((MailThreadMessage m) => m.priority),
    listMessage?.priority,
    meta?.priority,
  ]);

  bool? requiredResponse = latest?.requiredResponse;
  if (requiredResponse == null) {
    for (final MailThreadMessage m in threadMessages.reversed) {
      if (m.requiredResponse != null) {
        requiredResponse = m.requiredResponse;
        break;
      }
    }
  }
  requiredResponse ??= listMessage?.requiredResponse ?? meta?.requiredResponse;

  DateTime? targetResponseDate = latest?.targetResponseDate;
  if (targetResponseDate == null) {
    for (final MailThreadMessage m in threadMessages.reversed) {
      if (m.targetResponseDate != null) {
        targetResponseDate = m.targetResponseDate;
        break;
      }
    }
  }
  targetResponseDate ??=
      listMessage?.targetResponseDate ?? meta?.targetResponseDate;

  List<String> tags = const <String>[];
  for (final MailThreadMessage m in threadMessages.reversed) {
    if (m.tags.isNotEmpty) {
      tags = m.tags;
      break;
    }
  }
  if (tags.isEmpty) {
    tags = listMessage != null && listMessage.tags.isNotEmpty
        ? listMessage.tags
        : (meta?.tags ?? const <String>[]);
  }

  String rawSubject = firstNonEmpty(<String?>[
    latest?.subject,
    meta?.subject,
    listMessage?.subject,
  ]);
  if (rawSubject == '(No Subject)') {
    rawSubject = '';
  }
  final String subject;
  if (rawSubject.isEmpty) {
    subject = '';
  } else if (mode == MailComposeMode.forward) {
    subject = RegExp(r'^fwd\s*:', caseSensitive: false).hasMatch(rawSubject)
        ? rawSubject
        : 'Fwd: $rawSubject';
  } else if (mode == MailComposeMode.reply ||
      mode == MailComposeMode.replyAll) {
    subject = RegExp(r'^re\s*:', caseSensitive: false).hasMatch(rawSubject)
        ? rawSubject
        : 'Re: $rawSubject';
  } else {
    subject = rawSubject;
  }

  final Map<String, MailRecipient> knownByKey = <String, MailRecipient>{};
  void remember(String userId, String username, String emailId) {
    final String id = userId.trim();
    final String name = username.trim();
    final String email = emailId.trim();
    final String key = id.isNotEmpty ? id : email;
    if (key.isEmpty) {
      return;
    }
    final MailRecipient? existing = knownByKey[key.toLowerCase()];
    knownByKey[key.toLowerCase()] = MailRecipient(
      userId: id.isNotEmpty ? id : (existing?.userId ?? key),
      username: name.isNotEmpty ? name : (existing?.username ?? ''),
      emailId: email.isNotEmpty ? email : (existing?.emailId ?? ''),
    );
  }

  for (final MailThreadMessage m in threadMessages) {
    remember(m.senderId, m.senderName, '');
  }
  if (listMessage != null) {
    remember(listMessage.senderId, '', listMessage.senderEmail);
  }
  if (meta != null) {
    remember(meta.senderId, meta.senderName, '');
  }

  final Set<String> selfKeys = <String>{
    if (currentUserId.trim().isNotEmpty) currentUserId.trim().toLowerCase(),
    if (currentUserEmail.trim().isNotEmpty)
      currentUserEmail.trim().toLowerCase(),
    if (currentUserName.trim().isNotEmpty) currentUserName.trim().toLowerCase(),
  };

  bool isSelf(String token) {
    final String norm = token.trim().toLowerCase();
    if (norm.isEmpty || selfKeys.isEmpty) {
      return false;
    }
    if (selfKeys.contains(norm)) {
      return true;
    }
    final MailRecipient? known = knownByKey[norm];
    if (known != null) {
      if (known.userId.trim().isNotEmpty &&
          selfKeys.contains(known.userId.trim().toLowerCase())) {
        return true;
      }
      if (known.emailId.trim().isNotEmpty &&
          selfKeys.contains(known.emailId.trim().toLowerCase())) {
        return true;
      }
      if (known.username.trim().isNotEmpty &&
          selfKeys.contains(known.username.trim().toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  List<String> dedupe(Iterable<String> raw, {Set<String>? excludeLower}) {
    final List<String> out = <String>[];
    final Set<String> seen = <String>{...?excludeLower};
    for (final String item in raw) {
      final String trimmed = item.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      final String lower = trimmed.toLowerCase();
      if (seen.add(lower)) {
        out.add(trimmed);
      }
    }
    return out;
  }

  final String senderToken = firstNonEmpty(<String?>[
    latest?.senderId,
    latest?.senderName,
    listMessage?.senderId,
    meta?.senderId,
    listMessage?.senderEmail,
    meta?.senderName,
  ]);
  final List<String> origTo = latest != null && latest.toUserIds.isNotEmpty
      ? latest.toUserIds
      : (listMessage != null && listMessage.to.isNotEmpty
            ? listMessage.to
            : (meta?.to ?? const <String>[]));
  final List<String> origCc = latest != null && latest.ccUserIds.isNotEmpty
      ? latest.ccUserIds
      : (listMessage != null && listMessage.cc.isNotEmpty
            ? listMessage.cc
            : (meta?.cc ?? const <String>[]));

  List<String> toIds = const <String>[];
  List<String> ccIds = const <String>[];

  if (mode == MailComposeMode.reply) {
    if (senderToken.isNotEmpty && !isSelf(senderToken)) {
      toIds = <String>[senderToken];
    } else {
      final List<String> fallback = dedupe(
        origTo.where((String t) => !isSelf(t)),
      );
      toIds = fallback.isNotEmpty
          ? fallback
          : (senderToken.isNotEmpty ? <String>[senderToken] : const <String>[]);
    }
  } else if (mode == MailComposeMode.replyAll) {
    final List<String> combinedTo = dedupe(
      <String>[
        ...origTo,
        if (senderToken.isNotEmpty) senderToken,
      ].where((String t) => !isSelf(t)),
    );
    toIds = combinedTo.isNotEmpty
        ? combinedTo
        : dedupe(<String>[if (senderToken.isNotEmpty) senderToken, ...origTo]);
    final Set<String> toLower = toIds
        .map((String e) => e.toLowerCase())
        .toSet();
    ccIds = dedupe(
      origCc.where((String t) => !isSelf(t)),
      excludeLower: toLower,
    );
  }
  // Forward leaves To and CC empty so the user picks new recipients.

  final int? parentMailId = latest?.mailId ?? mailId ?? listMessage?.mailId;
  final int? threadId =
      latest?.threadId ??
      root?.threadId ??
      listMessage?.threadId ??
      parentMailId;

  return MailComposeInitialData(
    mode: mode,
    parentMailId: parentMailId,
    threadId: threadId,
    projectId: projectId,
    projectName: projectName,
    contractId: contractId,
    contractShortName: contractShortName,
    contractName: contractName,
    toUserIds: toIds,
    ccUserIds: ccIds,
    bccUserIds: const <String>[],
    knownRecipients: knownByKey.values.toList(growable: false),
    subject: subject,
    body: '',
    referenceId: referenceId,
    correspondenceLetterNo: correspondenceLetterNo,
    category: category,
    requiredResponse: requiredResponse,
    targetResponseDate: targetResponseDate,
    priority: priority,
    tags: tags,
  );
}
