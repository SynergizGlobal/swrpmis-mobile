import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/document_repository.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_compose.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_dashboard.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_list.dart';
import 'package:swr_pmis_mobile/src/features/mail/domain/mail_thread.dart';

List<MailLabel> parseMailLabels(dynamic data) {
  final List<MailLabel> out = <MailLabel>[];
  for (final Map<String, dynamic> json in _maps(data)) {
    final String name = _display(json['name']);
    if (name.isEmpty) {
      continue;
    }
    out.add(
      MailLabel(
        id: _int(json['id']) ?? 0,
        name: name,
        colorHex: _display(json['color']).isEmpty
            ? '#2563EB'
            : _display(json['color']),
      ),
    );
  }
  return out;
}

List<MailMessage> parseMailInboxList(dynamic data) {
  return _parseMessages(data, _inboxMessage);
}

List<MailMessage> parseMailDraftList(dynamic data) {
  return _parseMessages(data, _draftMessage);
}

List<MailMessage> parseMailSentList(dynamic data) {
  return _parseMessages(data, _sentMessage);
}

List<MailMessage> parseMailTrashList(dynamic data) {
  return _parseMessages(data, _trashMessage);
}

List<MailMessage> parseMailStarredList(dynamic data) {
  return _parseMessages(data, _starredMessage);
}

List<MailMessage> parseMailLabelList(dynamic data) {
  return _parseMessages(data, _inboxMessage);
}

String? mailApiMessage(dynamic data) {
  if (data is Map) {
    final dynamic message = data['message'] ?? data['error'];
    if (message != null) {
      final String text = message.toString().trim();
      if (text.isNotEmpty) {
        return text;
      }
    }
  }
  if (data is String && data.trim().isNotEmpty) {
    return data.trim();
  }
  return null;
}

List<MailRecipient> parseMailRecipients(dynamic data) {
  final Map<String, MailRecipient> byId = <String, MailRecipient>{};
  final List<String> order = <String>[];
  for (final Map<String, dynamic> json in _maps(data)) {
    final String userId = _display(
      json['user_id'] ?? json['userId'] ?? json['id'],
    );
    final String email = _display(
      json['email_id'] ?? json['emailId'] ?? json['email'],
    );
    final String username = _display(
      json['user_name'] ?? json['username'] ?? json['userName'] ?? json['name'],
    );
    if (userId.isEmpty && email.isEmpty) {
      continue;
    }
    final String canonicalId = userId.isNotEmpty ? userId : email;
    final String key = canonicalId.toLowerCase();
    final MailRecipient? existing = byId[key];
    if (existing == null) {
      order.add(key);
      byId[key] = MailRecipient(
        emailId: email,
        userId: canonicalId,
        username: username,
      );
    } else {
      byId[key] = MailRecipient(
        emailId: existing.emailId.isNotEmpty ? existing.emailId : email,
        userId: existing.userId,
        username: existing.username.isNotEmpty ? existing.username : username,
      );
    }
  }
  return order.map((String k) => byId[k]!).toList(growable: false);
}

List<MailComposeProject> parseMailComposeProjects(dynamic data) {
  final List<MailComposeProject> out = <MailComposeProject>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> json in _maps(data)) {
    final String projectId = _display(
      json['project_id_fk'] ??
          json['project_id'] ??
          json['projectId'] ??
          json['id'],
    );
    if (projectId.isEmpty || !seen.add(projectId)) {
      continue;
    }
    out.add(
      MailComposeProject(
        projectId: projectId,
        projectName: _display(
          json['project_name'] ?? json['projectName'] ?? json['name'],
        ),
      ),
    );
  }
  return out;
}

List<MailComposeContract> parseMailComposeContracts(dynamic data) {
  final List<MailComposeContract> out = <MailComposeContract>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> json in _maps(data)) {
    final String rawContractId = _display(
      json['contract_id'] ??
          json['contract_id_fk'] ??
          json['contractId'] ??
          json['id'],
    );
    final String shortName = _display(
      json['contract_short_name'] ?? json['contractShortName'],
    );
    final String name = _display(json['contract_name'] ?? json['contractName']);
    final String projectId = _display(
      json['project_id_fk'] ?? json['project_id'] ?? json['projectId'],
    );
    final String contractId = rawContractId.isNotEmpty
        ? rawContractId
        : (shortName.isNotEmpty ? shortName : name);
    if (contractId.isEmpty || !seen.add(contractId)) {
      continue;
    }
    out.add(
      MailComposeContract(
        contractId: contractId,
        contractShortName: shortName,
        contractName: name,
        projectId: projectId,
      ),
    );
  }
  return out;
}

String? resolveComposeProjectId({
  required List<MailComposeProject> projects,
  String? projectId,
  String? projectName,
  String? contractId,
  String? referenceId,
}) {
  if (projects.isEmpty) {
    return null;
  }
  final String pid = (projectId ?? '').trim();
  if (pid.isNotEmpty) {
    for (final MailComposeProject p in projects) {
      if (p.projectId == pid) {
        return p.projectId;
      }
    }
    final String pidLower = pid.toLowerCase();
    for (final MailComposeProject p in projects) {
      if (p.projectId.toLowerCase() == pidLower) {
        return p.projectId;
      }
    }
  }

  final String pname = (projectName ?? '').trim().toLowerCase();
  if (pname.isNotEmpty) {
    for (final MailComposeProject p in projects) {
      if (p.projectName.trim().toLowerCase() == pname ||
          p.label.trim().toLowerCase() == pname) {
        return p.projectId;
      }
    }
  }

  // Infer from contractId (e.g. "P03CN01" -> "P03") or referenceId prefix
  // (e.g. "P03CN01/KRC/CONHQ/00006" -> "P03"), preferring the longest match.
  final String refHead = _referenceContractPrefix(referenceId);
  for (final String probe in <String>[(contractId ?? '').trim(), refHead]) {
    if (probe.isEmpty) {
      continue;
    }
    final String probeLower = probe.toLowerCase();
    MailComposeProject? best;
    for (final MailComposeProject p in projects) {
      final String idLower = p.projectId.trim().toLowerCase();
      if (idLower.isEmpty) {
        continue;
      }
      if (probeLower.startsWith(idLower)) {
        if (best == null || p.projectId.length > best.projectId.length) {
          best = p;
        }
      }
    }
    if (best != null) {
      return best.projectId;
    }
  }
  return null;
}

MailComposeContract? resolveComposeContract({
  required List<MailComposeContract> contracts,
  String? contractId,
  String? contractShortName,
  String? contractName,
  String? referenceId,
}) {
  if (contracts.isEmpty) {
    return null;
  }
  final String cid = (contractId ?? '').trim();
  if (cid.isNotEmpty) {
    for (final MailComposeContract c in contracts) {
      if (c.contractId == cid) {
        return c;
      }
    }
    final String cidLower = cid.toLowerCase();
    for (final MailComposeContract c in contracts) {
      if (c.contractId.toLowerCase() == cidLower) {
        return c;
      }
    }
  }

  final String shortLower = (contractShortName ?? '').trim().toLowerCase();
  if (shortLower.isNotEmpty) {
    for (final MailComposeContract c in contracts) {
      if (c.contractShortName.trim().toLowerCase() == shortLower) {
        return c;
      }
    }
  }

  final String nameLower = (contractName ?? '').trim().toLowerCase();
  if (nameLower.isNotEmpty) {
    for (final MailComposeContract c in contracts) {
      if (c.contractName.trim().toLowerCase() == nameLower ||
          c.contractShortName.trim().toLowerCase() == nameLower ||
          c.label.trim().toLowerCase() == nameLower) {
        return c;
      }
    }
  }

  final String refHead = _referenceContractPrefix(referenceId).toLowerCase();
  if (refHead.isNotEmpty) {
    for (final MailComposeContract c in contracts) {
      if (c.contractId.trim().toLowerCase() == refHead) {
        return c;
      }
    }
  }
  return null;
}

String _referenceContractPrefix(String? referenceId) {
  final String raw = (referenceId ?? '').trim();
  if (raw.isEmpty || !raw.contains('/')) {
    return '';
  }
  final String head = raw.split('/').first.trim();
  if (head.startsWith('#')) {
    return '';
  }
  return head;
}

/// Resolves prefilled recipient tokens (which may be userIds, display names,
/// or emails) against the contract's loaded recipient directory.
List<String> reconcileRecipientTokens({
  required List<String> tokens,
  required List<MailRecipient> recipients,
  Set<String> excludeIds = const <String>{},
}) {
  final Set<String> excludedLower = excludeIds
      .map((String e) => e.trim().toLowerCase())
      .toSet();
  final Map<String, String> byId = <String, String>{};
  final Map<String, String> byEmail = <String, String>{};
  final Map<String, String> byName = <String, String>{};
  for (final MailRecipient r in recipients) {
    final String id = r.userId.trim();
    if (id.isEmpty) {
      continue;
    }
    byId[id.toLowerCase()] = id;
    final String email = r.emailId.trim().toLowerCase();
    if (email.isNotEmpty) {
      byEmail.putIfAbsent(email, () => id);
    }
    final String name = r.username.trim().toLowerCase();
    if (name.isNotEmpty) {
      byName.putIfAbsent(name, () => id);
    }
  }

  final List<String> out = <String>[];
  final Set<String> seen = <String>{};
  for (final String raw in tokens) {
    final String token = raw.trim();
    if (token.isEmpty) {
      continue;
    }
    final String lower = token.toLowerCase();
    final String resolved =
        byId[lower] ?? byEmail[lower] ?? byName[lower] ?? token;
    final String resolvedLower = resolved.toLowerCase();
    if (excludedLower.contains(resolvedLower)) {
      continue;
    }
    if (seen.add(resolvedLower)) {
      out.add(resolved);
    }
  }
  return out;
}

int? parseMailDraftId(dynamic data) {
  if (data is Map) {
    final dynamic nested = data['data'];
    final dynamic raw =
        data['id'] ??
        data['mailId'] ??
        data['draftId'] ??
        (nested is Map
            ? (nested['id'] ?? nested['mailId'] ?? nested['draftId'])
            : null);
    return _int(raw);
  }
  return _int(data);
}

String parseMailReference(dynamic data) {
  if (data is String) {
    return data.trim();
  }
  if (data is Map) {
    final String fromKeys = _display(
      data['referenceId'] ??
          data['reference'] ??
          data['data'] ??
          data['message'],
    );
    if (fromKeys.isNotEmpty) {
      return fromKeys;
    }
  }
  return data?.toString().trim() ?? '';
}

DateTime? parseMailDateTime(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is String) {
    return DateTime.tryParse(value);
  }
  if (value is List && value.isNotEmpty) {
    final int year = _int(value[0]) ?? 1970;
    final int month = value.length > 1 ? (_int(value[1]) ?? 1) : 1;
    final int day = value.length > 2 ? (_int(value[2]) ?? 1) : 1;
    final int hour = value.length > 3 ? (_int(value[3]) ?? 0) : 0;
    final int minute = value.length > 4 ? (_int(value[4]) ?? 0) : 0;
    final int second = value.length > 5 ? (_int(value[5]) ?? 0) : 0;
    final int millis = value.length > 6
        ? ((_int(value[6]) ?? 0) ~/ 1000000)
        : 0;
    return DateTime(year, month, day, hour, minute, second, millis);
  }
  return null;
}

String formatMailDate(DateTime? date, {bool includeTime = true}) {
  if (date == null) {
    return '—';
  }
  if (includeTime) {
    return DateFormat('dd MMM yyyy, hh:mm a').format(date.toLocal());
  }
  return DateFormat('dd MMM yyyy').format(date.toLocal());
}

String formatMailDateShort(DateTime? date) {
  if (date == null) {
    return '—';
  }
  return DateFormat('dd MMM yyyy').format(date.toLocal());
}

String formatMailTime(DateTime? date) {
  if (date == null) {
    return '';
  }
  return DateFormat('hh:mm:ss a').format(date.toLocal());
}

String formatMailDatePicker(DateTime? date) {
  if (date == null) {
    return '';
  }
  return DateFormat('dd/MM/yyyy').format(date.toLocal());
}

String formatMailThreadTimestamp(DateTime? date) {
  if (date == null) {
    return '—';
  }
  return DateFormat('dd/MM/yyyy - HH:mm').format(date.toLocal());
}

List<MailThreadMessage> parseMailThread(dynamic data) {
  final List<MailThreadMessage> out = <MailThreadMessage>[];
  for (final Map<String, dynamic> json in _maps(data)) {
    final MailThreadMessage? message = _threadMessage(json);
    if (message != null) {
      out.add(message);
    }
  }
  return out;
}

/// Parses `GET /api/mail/{id}` (single object or `{ data: {...} }`).
MailThreadMessage? parseMailDetail(dynamic data) {
  final Map<String, dynamic>? json = _singleMailMap(data);
  if (json == null) {
    return null;
  }
  return _threadMessage(json);
}

/// Merges attachments / recipient names from mail detail into the thread.
///
/// Thread endpoints often omit `attachments` and `*UserNames`; detail has them.
List<MailThreadMessage> mergeMailDetailIntoThread(
  List<MailThreadMessage> messages,
  MailThreadMessage? detail,
) {
  if (detail == null) {
    return messages;
  }
  if (messages.isEmpty) {
    return <MailThreadMessage>[detail];
  }

  int matchIndex = -1;
  for (int i = 0; i < messages.length; i++) {
    final MailThreadMessage message = messages[i];
    if (message.mailId == detail.mailId ||
        message.id == detail.mailId ||
        message.id == detail.id ||
        message.mailId == detail.id) {
      matchIndex = i;
      break;
    }
  }
  if (matchIndex < 0 && messages.length == 1) {
    matchIndex = 0;
  } else if (matchIndex < 0) {
    matchIndex = messages.length - 1;
  }

  final MailThreadMessage target = messages[matchIndex];
  final MailThreadMessage updated = target.copyWith(
    attachments: _mergeThreadAttachments(
      target.attachments,
      detail.attachments,
    ),
    toUserIds: target.toUserIds.isNotEmpty ? null : detail.toUserIds,
    ccUserIds: target.ccUserIds.isNotEmpty ? null : detail.ccUserIds,
    toUserNames: target.toUserNames.isNotEmpty ? null : detail.toUserNames,
    ccUserNames: target.ccUserNames.isNotEmpty ? null : detail.ccUserNames,
    senderName: target.senderName.trim().isNotEmpty ? null : detail.senderName,
    referenceId: target.referenceId.trim().isNotEmpty
        ? null
        : detail.referenceId,
    correspondenceLetterNo: target.correspondenceLetterNo.trim().isNotEmpty
        ? null
        : detail.correspondenceLetterNo,
  );
  if (_sameAttachments(target.attachments, updated.attachments) &&
      _sameStringLists(target.toUserNames, updated.toUserNames) &&
      _sameStringLists(target.ccUserNames, updated.ccUserNames) &&
      _sameStringLists(target.toUserIds, updated.toUserIds) &&
      _sameStringLists(target.ccUserIds, updated.ccUserIds) &&
      updated.senderName == target.senderName &&
      updated.referenceId == target.referenceId &&
      updated.correspondenceLetterNo == target.correspondenceLetterNo) {
    return messages;
  }
  final List<MailThreadMessage> out = List<MailThreadMessage>.from(messages);
  out[matchIndex] = updated;
  return out;
}

MailThreadMessage? _threadMessage(Map<String, dynamic> json) {
  final int id = _int(json['id']) ?? _int(json['mailId']) ?? 0;
  final String subject = _display(json['subject']);
  final String body = _display(json['body']);
  final String senderId = _display(json['senderId']);
  if (id == 0 && subject.isEmpty && body.isEmpty && senderId.isEmpty) {
    return null;
  }
  final Map<String, dynamic>? nestedMail = json['mail'] is Map
      ? Map<String, dynamic>.from(json['mail'] as Map)
      : null;
  dynamic field(List<String> keys) => _firstField(json, nestedMail, keys);
  final dynamic reqRaw = field(const <String>[
    'requiredResponse',
    'required_response',
  ]);
  return MailThreadMessage(
    id: id,
    mailId: _int(json['mailId']) ?? id,
    threadId: _int(json['threadId']),
    parentMessageId: _int(json['parentMessageId'] ?? json['parentMailId']),
    senderId: senderId,
    senderName: _display(json['senderName']),
    subject: subject,
    body: body,
    action: _display(json['action']).isEmpty
        ? 'ORIGINAL'
        : _display(json['action']),
    sentAt: parseMailDateTime(json['sentAt']),
    toUserIds: _recipientIds(json, primaryKey: 'toUserIds', fallbackKey: 'to'),
    ccUserIds: _recipientIds(json, primaryKey: 'ccUserIds', fallbackKey: 'cc'),
    bccUserIds: _recipientIds(
      json,
      primaryKey: 'bccUserIds',
      fallbackKey: 'bcc',
    ),
    toUserNames: _stringList(json['toUserNames'] ?? json['toNames']),
    ccUserNames: _stringList(json['ccUserNames'] ?? json['ccNames']),
    attachments: _allThreadAttachments(json, nestedMail),
    projectId: _display(
      field(const <String>['projectId', 'project_id_fk', 'project_id']),
    ),
    projectName: _display(field(const <String>['projectName', 'project_name'])),
    contractId: _display(
      field(const <String>['contractId', 'contract_id_fk', 'contract_id']),
    ),
    contractShortName: _display(
      field(const <String>['contractShortName', 'contract_short_name']),
    ),
    contractName: _display(
      field(const <String>['contractName', 'contract_name']),
    ),
    referenceId: _display(field(const <String>['referenceId', 'reference_id'])),
    correspondenceLetterNo: _display(
      field(const <String>[
        'correspondenceLetterNo',
        'correspondence_letter_no',
      ]),
    ),
    category: _display(field(const <String>['category'])),
    priority: _display(field(const <String>['priority'])),
    requiredResponse: reqRaw == null ? null : _bool(reqRaw),
    targetResponseDate: parseMailDateTime(
      field(const <String>[
        'targetResponseDate',
        'target_response_date',
        'responseDate',
      ]),
    ),
    tags: _stringList(field(const <String>['tags'])),
  );
}

dynamic _firstField(
  Map<String, dynamic> primary,
  Map<String, dynamic>? nested,
  List<String> keys,
) {
  for (final String key in keys) {
    final dynamic v = primary[key];
    if (v != null && _nullableText(v) != null) {
      return v;
    }
  }
  if (nested != null) {
    for (final String key in keys) {
      final dynamic v = nested[key];
      if (v != null && _nullableText(v) != null) {
        return v;
      }
    }
  }
  return null;
}

dynamic _attachmentListFromMessage(Map<String, dynamic> json) {
  final dynamic nested = json['mail'];
  return json['attachments'] ??
      json['mailAttachments'] ??
      json['attachmentList'] ??
      (nested is Map ? nested['attachments'] : null);
}

List<MailThreadAttachment> _allThreadAttachments(
  Map<String, dynamic> json,
  Map<String, dynamic>? nestedMail,
) {
  final List<MailThreadAttachment> primary = _parseMailAttachmentItems(
    _attachmentListFromMessage(json),
  );
  final List<MailThreadAttachment> fromNested = nestedMail == null
      ? const <MailThreadAttachment>[]
      : _parseMailAttachmentItems(_attachmentListFromMessage(nestedMail));
  final List<MailThreadAttachment> fromRepo = _parseMailAttachmentItems(
    json['repositoryDocuments'] ?? nestedMail?['repositoryDocuments'],
    forceRepository: true,
  );
  final List<MailThreadAttachment> fromLinked = _parseMailAttachmentItems(
    json['linkedDocuments'] ?? nestedMail?['linkedDocuments'],
    forceRepository: true,
  );
  return _dedupeThreadAttachments(<MailThreadAttachment>[
    ...primary,
    ...fromNested,
    ...fromRepo,
    ...fromLinked,
  ]);
}

List<MailThreadAttachment> _dedupeThreadAttachments(
  List<MailThreadAttachment> items,
) {
  if (items.length <= 1) {
    return items;
  }
  final Set<String> seen = <String>{};
  final List<MailThreadAttachment> out = <MailThreadAttachment>[];
  for (final MailThreadAttachment item in items) {
    final String key =
        '${item.id ?? 0}|${item.repositoryDocumentId ?? 0}|${item.name.toLowerCase()}';
    if (!seen.add(key)) {
      continue;
    }
    out.add(item);
  }
  return out;
}

Map<String, dynamic>? _singleMailMap(dynamic data) {
  dynamic normalized = data;
  if (normalized is String) {
    final String trimmed = normalized.trim();
    if (trimmed.startsWith('{')) {
      try {
        normalized = jsonDecode(trimmed);
      } on Object {
        return null;
      }
    }
  }
  if (normalized is! Map) {
    return null;
  }
  final Map<String, dynamic> root = Map<String, dynamic>.from(normalized);
  final dynamic nested = root['data'] ?? root['mail'] ?? root['item'];
  if (nested is Map) {
    final Map<String, dynamic> mail = Map<String, dynamic>.from(nested);
    // Prefer the nested object when it looks like a mail payload.
    if (mail.containsKey('id') ||
        mail.containsKey('mailId') ||
        mail.containsKey('subject') ||
        mail.containsKey('attachments')) {
      return mail;
    }
  }
  if (root.containsKey('id') ||
      root.containsKey('mailId') ||
      root.containsKey('subject') ||
      root.containsKey('attachments')) {
    return root;
  }
  return null;
}

bool _sameStringLists(List<String> a, List<String> b) {
  if (a.length != b.length) {
    return false;
  }
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

List<MailThreadMessage> applyListMessageAttachmentsToThread(
  List<MailThreadMessage> messages,
  MailMessage? listMessage,
) {
  if (listMessage == null || listMessage.attachments.isEmpty) {
    return messages;
  }
  final List<MailThreadAttachment> fromInbox = listMessage.attachments
      .map(
        (MailAttachmentRef ref) => MailThreadAttachment(
          name: ref.name,
          id: ref.id,
          repositoryDocumentId: ref.repositoryDocumentId,
        ),
      )
      .toList(growable: false);
  if (fromInbox.isEmpty) {
    return messages;
  }

  int matchIndex = -1;
  for (int i = 0; i < messages.length; i++) {
    final MailThreadMessage message = messages[i];
    if (message.mailId == listMessage.mailId ||
        message.id == listMessage.mailId ||
        message.id == listMessage.id) {
      matchIndex = i;
      break;
    }
  }
  if (matchIndex < 0 && messages.length == 1) {
    matchIndex = 0;
  } else if (matchIndex < 0 && messages.isNotEmpty) {
    matchIndex = messages.length - 1;
  }
  if (matchIndex < 0) {
    return messages;
  }

  final MailThreadMessage target = messages[matchIndex];
  final List<MailThreadAttachment> merged = _mergeThreadAttachments(
    target.attachments,
    fromInbox,
  );
  if (_sameAttachments(target.attachments, merged)) {
    return messages;
  }
  final List<MailThreadMessage> out = List<MailThreadMessage>.from(messages);
  out[matchIndex] = target.copyWith(attachments: merged);
  return out;
}

List<MailThreadAttachment> _mergeThreadAttachments(
  List<MailThreadAttachment> fromThread,
  List<MailThreadAttachment> fromInbox,
) {
  if (fromThread.isEmpty) {
    return fromInbox;
  }
  if (fromInbox.isEmpty) {
    return fromThread;
  }
  final Map<String, MailThreadAttachment> inboxByName =
      <String, MailThreadAttachment>{
        for (final MailThreadAttachment file in fromInbox)
          file.name.toLowerCase(): file,
      };
  final List<MailThreadAttachment> enriched = fromThread
      .map((MailThreadAttachment file) {
        if (file.canPreviewOrDownload) {
          return file;
        }
        final MailThreadAttachment? match =
            inboxByName[file.name.toLowerCase()];
        if (match == null) {
          return file;
        }
        return MailThreadAttachment(
          name: file.name,
          id: file.id ?? match.id,
          repositoryDocumentId:
              file.repositoryDocumentId ?? match.repositoryDocumentId,
        );
      })
      .toList(growable: false);
  if (enriched.any((MailThreadAttachment a) => a.canPreviewOrDownload)) {
    return enriched;
  }
  return fromInbox;
}

bool _sameAttachments(
  List<MailThreadAttachment> a,
  List<MailThreadAttachment> b,
) {
  if (a.length != b.length) {
    return false;
  }
  for (int i = 0; i < a.length; i++) {
    if (a[i].name != b[i].name ||
        a[i].id != b[i].id ||
        a[i].repositoryDocumentId != b[i].repositoryDocumentId) {
      return false;
    }
  }
  return true;
}

List<MailThreadAttachment> _parseMailAttachmentItems(
  dynamic listValue, {
  bool forceRepository = false,
}) {
  if (listValue is! List || listValue.isEmpty) {
    return const <MailThreadAttachment>[];
  }
  final List<MailThreadAttachment> out = <MailThreadAttachment>[];
  for (final dynamic item in listValue) {
    if (item is Map) {
      final String name = _display(
        item['name'] ??
            item['fileName'] ??
            item['storageFileName'] ??
            item['title'],
      );
      if (name.isEmpty) {
        continue;
      }
      final String type = _display(
        item['attachmentType'] ?? item['type'],
      ).toUpperCase();
      final int? rawId =
          _int(item['id']) ??
          _int(item['attachmentId']) ??
          _int(item['attachment_id']);
      final int? repoId = _repositoryDocIdFromAttachment(item);
      final bool asRepository =
          forceRepository ||
          type == 'REPOSITORY' ||
          type == 'DOCUMENT' ||
          type == 'REPO';
      if (asRepository) {
        out.add(
          MailThreadAttachment(
            name: name,
            repositoryDocumentId: repoId ?? rawId,
          ),
        );
      } else {
        // LOCAL (and unknown) mail attachments download via attachment id.
        out.add(
          MailThreadAttachment(
            name: name,
            id: rawId,
            repositoryDocumentId: repoId,
          ),
        );
      }
    } else {
      final String name = item.toString().trim();
      if (name.isNotEmpty) {
        out.add(MailThreadAttachment(name: name));
      }
    }
  }
  return out;
}

int? _repositoryDocIdFromAttachment(Map<dynamic, dynamic> item) {
  final int? direct =
      _int(item['repositoryDocumentId']) ??
      _int(item['repository_document_id']);
  if (direct != null) {
    return direct;
  }
  for (final String key in <String>['repositoryDocuments', 'linkedDocuments']) {
    final dynamic docs = item[key];
    if (docs is List && docs.isNotEmpty) {
      final dynamic first = docs.first;
      if (first is Map) {
        final int? id = _int(first['id']);
        if (id != null) {
          return id;
        }
      }
    }
  }
  return null;
}

List<MailMessage> _parseMessages(
  dynamic data,
  MailMessage? Function(Map<String, dynamic> json) mapper,
) {
  final List<MailMessage> out = <MailMessage>[];
  for (final Map<String, dynamic> json in _maps(data)) {
    final MailMessage? message = mapper(json);
    if (message != null) {
      out.add(message);
    }
  }
  return out;
}

MailMessage? _inboxMessage(Map<String, dynamic> json) {
  final int mailId = _int(json['mailId']) ?? _int(json['id']) ?? 0;
  if (mailId == 0 && _display(json['subject']).isEmpty) {
    return null;
  }
  final int id = _int(json['id']) ?? mailId;
  return MailMessage(
    id: id,
    mailId: mailId,
    subject: _display(json['subject']),
    body: _display(json['body']),
    senderEmail: _display(json['senderEmail'] ?? json['emailId']),
    senderId: _display(json['senderId']),
    recipientEmail: _display(json['emailId']),
    read: _bool(json['read']),
    starred: _bool(json['starred']),
    draft: _bool(json['draft']),
    deleted: _bool(json['deleted']),
    referenceId: _display(json['referenceId']),
    category: _display(json['category']),
    priority: _display(json['priority']).isEmpty
        ? 'NORMAL'
        : _display(json['priority']),
    requiredResponse: _bool(json['requiredResponse']),
    targetResponseDate: parseMailDateTime(
      json['targetResponseDate'] ?? json['responseDate'],
    ),
    tags: _stringList(json['tags']),
    attachments: _attachments(json['attachments'], json['attachment']),
    to: _recipientIds(json, primaryKey: 'toUserIds', fallbackKey: 'to'),
    cc: _recipientIds(json, primaryKey: 'ccUserIds', fallbackKey: 'cc'),
    bcc: _recipientIds(json, primaryKey: 'bccUserIds', fallbackKey: 'bcc'),
    status: _display(json['status']).isEmpty
        ? 'Open'
        : _display(json['status']),
    createdAt: parseMailDateTime(json['createdAt']),
    sentAt: parseMailDateTime(json['sentAt']),
    threadId: _int(json['threadId']),
    threadCount: _int(json['threadCount'] ?? json['mailAction']),
    projectId: _display(
      json['projectId'] ?? json['project_id_fk'] ?? json['project_id'],
    ),
    projectName: _display(json['projectName'] ?? json['project_name']),
    contractId: _display(
      json['contractId'] ?? json['contract_id_fk'] ?? json['contract_id'],
    ),
    contractShortName: _display(
      json['contractShortName'] ?? json['contract_short_name'],
    ),
    contractName: _display(json['contractName'] ?? json['contract_name']),
    correspondenceLetterNo: _display(
      json['correspondenceLetterNo'] ?? json['correspondence_letter_no'],
    ),
  );
}

MailMessage? _draftMessage(Map<String, dynamic> json) {
  final int mailId = _int(json['id']) ?? _int(json['mailId']) ?? 0;
  if (mailId == 0) {
    return null;
  }
  return MailMessage(
    id: mailId,
    mailId: mailId,
    subject: _display(json['subject']),
    body: _display(json['body']),
    senderEmail: _display(json['senderEmail']),
    senderId: _display(json['senderId']),
    recipientEmail: '',
    read: true,
    starred: _bool(json['starred']),
    draft: true,
    deleted: false,
    referenceId: _display(json['referenceId']),
    category: _display(json['category']),
    priority: _display(json['priority']).isEmpty
        ? 'NORMAL'
        : _display(json['priority']),
    requiredResponse: _bool(json['requiredResponse']),
    targetResponseDate: parseMailDateTime(
      json['targetResponseDate'] ?? json['responseDate'],
    ),
    tags: _stringList(json['tags']),
    attachments: _attachments(json['attachments'], json['attachment']),
    to: _recipientIds(json, primaryKey: 'toUserIds', fallbackKey: 'to'),
    cc: _recipientIds(json, primaryKey: 'ccUserIds', fallbackKey: 'cc'),
    bcc: _recipientIds(json, primaryKey: 'bccUserIds', fallbackKey: 'bcc'),
    status: _display(json['status']).isEmpty
        ? 'DRAFT'
        : _display(json['status']),
    createdAt: parseMailDateTime(json['createdAt']),
    sentAt: parseMailDateTime(json['sentAt']),
    threadId: _int(json['threadId']),
    threadCount: null,
    projectId: _display(
      json['projectId'] ?? json['project_id_fk'] ?? json['project_id'],
    ),
    projectName: _display(json['projectName'] ?? json['project_name']),
    contractId: _display(
      json['contractId'] ?? json['contract_id_fk'] ?? json['contract_id'],
    ),
    contractShortName: _display(
      json['contractShortName'] ?? json['contract_short_name'],
    ),
    contractName: _display(json['contractName'] ?? json['contract_name']),
    correspondenceLetterNo: _display(
      json['correspondenceLetterNo'] ?? json['correspondence_letter_no'],
    ),
  );
}

MailMessage? _sentMessage(Map<String, dynamic> json) {
  final int mailId = _int(json['id']) ?? _int(json['mailId']) ?? 0;
  if (mailId == 0 && _display(json['subject']).isEmpty) {
    return null;
  }
  return MailMessage(
    id: mailId,
    mailId: mailId,
    subject: _display(json['subject']),
    body: _display(json['body']),
    senderEmail: _display(json['senderEmail']),
    senderId: _display(json['senderId']),
    recipientEmail: '',
    read: true,
    starred: _bool(json['starred']),
    draft: false,
    deleted: false,
    referenceId: _display(json['referenceId']),
    category: _display(json['category']),
    priority: _display(json['priority']).isEmpty
        ? 'NORMAL'
        : _display(json['priority']),
    requiredResponse: _bool(json['requiredResponse']),
    targetResponseDate: parseMailDateTime(
      json['targetResponseDate'] ?? json['responseDate'],
    ),
    tags: _stringList(json['tags']),
    attachments: _attachments(json['attachments'], json['attachment']),
    to: _recipientIds(json, primaryKey: 'toUserIds', fallbackKey: 'to'),
    cc: _recipientIds(json, primaryKey: 'ccUserIds', fallbackKey: 'cc'),
    bcc: _recipientIds(json, primaryKey: 'bccUserIds', fallbackKey: 'bcc'),
    status: _display(json['status']).isEmpty
        ? 'SENT'
        : _display(json['status']),
    createdAt: parseMailDateTime(json['createdAt']),
    sentAt: parseMailDateTime(json['sentAt'] ?? json['createdAt']),
    threadId: _int(json['threadId']),
    threadCount: null,
    projectId: _display(
      json['projectId'] ?? json['project_id_fk'] ?? json['project_id'],
    ),
    projectName: _display(json['projectName'] ?? json['project_name']),
    contractId: _display(
      json['contractId'] ?? json['contract_id_fk'] ?? json['contract_id'],
    ),
    contractShortName: _display(
      json['contractShortName'] ?? json['contract_short_name'],
    ),
    contractName: _display(json['contractName'] ?? json['contract_name']),
    correspondenceLetterNo: _display(
      json['correspondenceLetterNo'] ?? json['correspondence_letter_no'],
    ),
  );
}

MailMessage? _trashMessage(Map<String, dynamic> json) {
  final MailMessage? base = _sentMessage(json);
  if (base == null) {
    return _inboxMessage(json)?.copyWith();
  }
  return MailMessage(
    id: base.id,
    mailId: base.mailId,
    subject: base.subject,
    body: base.body,
    senderEmail: base.senderEmail,
    senderId: base.senderId,
    recipientEmail: base.recipientEmail,
    read: base.read,
    starred: base.starred,
    draft: base.draft,
    deleted: true,
    referenceId: base.referenceId,
    category: base.category,
    priority: base.priority,
    requiredResponse: base.requiredResponse,
    targetResponseDate:
        parseMailDateTime(json['targetResponseDate'] ?? json['responseDate']) ??
        base.targetResponseDate,
    tags: base.tags,
    attachments: base.attachments,
    to: base.to.isNotEmpty
        ? base.to
        : _recipientIds(json, primaryKey: 'toUserIds', fallbackKey: 'to'),
    cc: base.cc.isNotEmpty
        ? base.cc
        : _recipientIds(json, primaryKey: 'ccUserIds', fallbackKey: 'cc'),
    bcc: base.bcc.isNotEmpty
        ? base.bcc
        : _recipientIds(json, primaryKey: 'bccUserIds', fallbackKey: 'bcc'),
    status: base.status,
    createdAt: base.createdAt,
    sentAt: base.sentAt,
    threadId: base.threadId,
    threadCount: base.threadCount,
    projectId: base.projectId,
    projectName: base.projectName,
    contractId: base.contractId,
    contractShortName: base.contractShortName,
    contractName: base.contractName,
    correspondenceLetterNo: base.correspondenceLetterNo,
  );
}

MailMessage? _starredMessage(Map<String, dynamic> json) {
  final MailMessage? inbox = _inboxMessage(json);
  if (inbox != null) {
    return inbox.copyWith(starred: true);
  }
  final MailMessage? sent = _sentMessage(json);
  if (sent != null) {
    return sent.copyWith(starred: true);
  }
  return null;
}

List<MailAttachmentRef> _attachments(dynamic listValue, dynamic flag) {
  final List<MailThreadAttachment> parsed = _parseMailAttachmentItems(
    listValue,
  );
  if (parsed.isNotEmpty) {
    return parsed
        .map(
          (MailThreadAttachment item) => MailAttachmentRef(
            name: item.name,
            id: item.id,
            repositoryDocumentId: item.repositoryDocumentId,
          ),
        )
        .toList(growable: false);
  }
  if (_bool(flag)) {
    return const <MailAttachmentRef>[MailAttachmentRef(name: 'Attachment')];
  }
  return const <MailAttachmentRef>[];
}

/// Prefer `toUserIds`/`ccUserIds`/`bccUserIds` (compose save keys), fall back
/// to `to`/`cc`/`bcc`. Supports plain strings and recipient map objects.
List<String> _recipientIds(
  Map<String, dynamic> json, {
  required String primaryKey,
  required String fallbackKey,
}) {
  final List<String> primary = _stringList(json[primaryKey]);
  if (primary.isNotEmpty) {
    return primary;
  }
  return _stringList(json[fallbackKey]);
}

List<String> _stringList(dynamic value) {
  if (value == null) {
    return const <String>[];
  }
  if (value is List) {
    return value
        .map(_recipientToken)
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
  }
  if (value is Map) {
    final String fromMap = _recipientToken(value);
    if (fromMap.isNotEmpty) {
      return <String>[fromMap];
    }
    return const <String>[];
  }
  final String single = value.toString().trim();
  if (single.isEmpty) {
    return const <String>[];
  }
  return single
      .split(RegExp(r'[,;]'))
      .map((String s) => s.trim())
      .where((String s) => s.isNotEmpty)
      .toList(growable: false);
}

String _recipientToken(dynamic value) {
  if (value == null) {
    return '';
  }
  if (value is Map) {
    final Map<Object?, Object?> map = value;
    final dynamic raw =
        map['userId'] ??
        map['user_id'] ??
        map['id'] ??
        map['emailId'] ??
        map['email_id'] ??
        map['email'] ??
        map['username'] ??
        map['user_name'] ??
        map['userName'] ??
        map['name'];
    return raw == null ? '' : raw.toString().trim();
  }
  return value.toString().trim();
}

bool _bool(dynamic value) {
  if (value == null) {
    return false;
  }
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  final String text = value.toString().trim().toLowerCase();
  return text == 'true' || text == '1' || text == 'yes';
}

Iterable<Map<String, dynamic>> _maps(dynamic data) sync* {
  dynamic normalized = data;
  if (normalized is String) {
    final String trimmed = normalized.trim();
    if (trimmed.startsWith('[') || trimmed.startsWith('{')) {
      try {
        normalized = jsonDecode(trimmed);
      } on Object {
        return;
      }
    }
  }
  dynamic list = normalized is Map
      ? (normalized['items'] ??
            normalized['data'] ??
            normalized['mails'] ??
            normalized['aaData'] ??
            normalized['content'] ??
            normalized)
      : normalized;
  if (list is Map) {
    final Map<dynamic, dynamic> map = list;
    list =
        map['messages'] ??
        map['items'] ??
        map['mails'] ??
        map['content'] ??
        map['data'];
  }
  if (list is! List) {
    return;
  }
  for (final dynamic item in list) {
    if (item is Map<String, dynamic>) {
      yield item;
    } else if (item is Map) {
      yield Map<String, dynamic>.from(item);
    }
  }
}

String _display(dynamic value) {
  return _nullableText(value) ?? '';
}

String? _nullableText(dynamic value) {
  if (value == null) {
    return null;
  }
  final String text = value.toString().trim();
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return null;
  }
  return text;
}

int? _int(dynamic value) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value.toString().trim());
}

MailDashboardData parseMailDashboard(dynamic data) {
  final Map<String, dynamic> root = data is Map<String, dynamic>
      ? data
      : data is Map
      ? Map<String, dynamic>.from(data)
      : <String, dynamic>{};
  final Map<String, dynamic> summaryMap = root['summary'] is Map
      ? Map<String, dynamic>.from(root['summary'] as Map)
      : <String, dynamic>{};
  final MailDashboardSummary summary = MailDashboardSummary(
    totalMail: _int(summaryMap['totalMail']) ?? 0,
    replyRequired: _int(summaryMap['replyRequired']) ?? 0,
    replied: _int(summaryMap['replied']) ?? 0,
    pendingToReply: _int(summaryMap['pendingToReply']) ?? 0,
    pendingWithOthers: _int(summaryMap['pendingWithOthers']) ?? 0,
    overdueMails: _int(summaryMap['overdueMails']) ?? 0,
  );
  final List<MailCorrespondenceRow> rows = <MailCorrespondenceRow>[];
  for (final Map<String, dynamic> json in _maps(root['rows'] ?? root)) {
    final int id = _int(json['id']) ?? _int(json['mailId']) ?? 0;
    if (id == 0 && _display(json['mailNo']).isEmpty) {
      continue;
    }
    rows.add(
      MailCorrespondenceRow(
        id: id,
        mailId: _int(json['mailId']) ?? id,
        contract: _display(json['contract']),
        contractor: _display(json['contractor']),
        mailNo: _display(json['mailNo']),
        reference: _display(json['reference']),
        date: _display(json['date']),
        replyRequired: _display(json['replyRequired']),
        dueDate: _dash(_display(json['dueDate'])),
        person: _display(json['person']),
        replied: _dash(_display(json['replied'])),
        replyMailNo: _dash(_display(json['replyMailNo'])),
        replyDate: _dash(_display(json['replyDate'])),
        subject: _display(json['subject']),
        status: _display(json['status']),
        mailType: _display(json['mailType']),
      ),
    );
  }
  return MailDashboardData(summary: summary, rows: rows);
}

List<RepositoryItem> parseRepositoryItems(dynamic data) {
  final List<RepositoryItem> out = <RepositoryItem>[];
  for (final Map<String, dynamic> json in _maps(data)) {
    final RepositoryItem? item = _repositoryItemFromMap(json);
    if (item != null) {
      out.add(item);
    }
  }
  return out;
}

/// Mail attachment rows from `/api/documents/repository/mail/{direction}`.
///
/// The API returns a **flat** file list. Web groups by `mailId` + `createdAt`
/// date into nested folders; use [groupRepositoryMailAttachments] /
/// [filterRepositoryMailAttachments] for that UI.
List<RepositoryItem> parseRepositoryMailAttachments(
  dynamic data, {
  required String direction,
}) {
  final List<RepositoryItem> out = <RepositoryItem>[];
  for (final Map<String, dynamic> json in _maps(data)) {
    final int id =
        _int(json['id']) ??
        _int(json['attachmentId']) ??
        _int(json['attachment_id']) ??
        0;
    if (id == 0) {
      continue;
    }
    final String fileName = _display(
      json['fileName'] ?? json['file_name'] ?? json['documentName'],
    );
    final int? mailId = _int(json['mailId'] ?? json['mail_id']);
    final String? referenceId = _nullableText(
      json['referenceId'] ?? json['reference_id'],
    );
    final String mailDate = mailAttachmentDateLabel(
      json['createdAt'] ?? json['created_at'],
    );
    out.add(
      RepositoryItem(
        id: id,
        documentName: fileName.isEmpty ? 'Attachment $id' : fileName,
        fileName: _nullableText(json['fileName'] ?? json['file_name']),
        filePath: _nullableText(json['filePath'] ?? json['file_path']),
        category: _display(json['category']).isEmpty
            ? 'Mail Attachments'
            : _display(json['category']),
        parentId: _int(json['parentId'] ?? json['parent_id']),
        isFolder: false,
        fileSize: _int(json['fileSize'] ?? json['file_size']),
        mimeType: _nullableText(
          json['mimeType'] ?? json['mime_type'] ?? json['fileType'],
        ),
        isMailAttachment: true,
        mailDirection: direction,
        mailId: mailId,
        mailDate: mailDate,
        referenceId: referenceId,
      ),
    );
  }
  return out;
}

/// Formats attachment `createdAt` the same way as web My Repository (`fe`).
String mailAttachmentDateLabel(dynamic createdAt) {
  if (createdAt == null) {
    return 'unknown-date';
  }
  if (createdAt is List && createdAt.length >= 3) {
    final String y = createdAt[0].toString();
    final String m = createdAt[1].toString().padLeft(2, '0');
    final String d = createdAt[2].toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
  final Match? match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})',
  ).firstMatch(createdAt.toString());
  if (match != null) {
    return '${match.group(1)}-${match.group(2)}-${match.group(3)}';
  }
  return 'unknown-date';
}

String mailAttachmentGroupFolderName({
  required int? mailId,
  required String? referenceId,
  required String mailDate,
}) {
  final String ref = (referenceId ?? '').trim();
  final String base = ref.isNotEmpty
      ? ref
      : 'Mail-${mailId == null || mailId == 0 ? '0' : mailId}';
  return '${base}_$mailDate';
}

/// Client-side folders under Incoming/Outgoing — matches web grouping.
List<RepositoryItem> groupRepositoryMailAttachments(
  List<RepositoryItem> files,
) {
  final Map<String, RepositoryItem> groups = <String, RepositoryItem>{};
  for (final RepositoryItem file in files) {
    final int mailId = file.mailId ?? 0;
    if (mailId == 0) {
      continue;
    }
    final String mailDate = (file.mailDate ?? 'unknown-date').trim().isEmpty
        ? 'unknown-date'
        : file.mailDate!.trim();
    final String key = '${mailId}_$mailDate';
    if (groups.containsKey(key)) {
      continue;
    }
    final String? referenceId = file.referenceId;
    groups[key] = RepositoryItem(
      id: 0,
      documentName: mailAttachmentGroupFolderName(
        mailId: mailId,
        referenceId: referenceId,
        mailDate: mailDate,
      ),
      fileName: null,
      filePath: null,
      category: 'Mail Attachments',
      parentId: null,
      isFolder: true,
      fileSize: null,
      mimeType: null,
      virtualKey: RepositoryItem.mailGroupKey,
      mailDirection: file.mailDirection,
      mailId: mailId,
      mailDate: mailDate,
      referenceId: referenceId,
    );
  }
  return groups.values.toList(growable: false);
}

/// Files inside one web-style mail group folder.
List<RepositoryItem> filterRepositoryMailAttachments(
  List<RepositoryItem> files, {
  required int mailId,
  required String mailDate,
}) {
  final String date = mailDate.trim().isEmpty
      ? 'unknown-date'
      : mailDate.trim();
  return files
      .where(
        (RepositoryItem file) =>
            file.mailId == mailId && (file.mailDate ?? 'unknown-date') == date,
      )
      .toList(growable: false);
}

RepositoryItem? parseRepositoryItem(dynamic data) {
  if (data is Map<String, dynamic>) {
    return _repositoryItemFromMap(data);
  }
  if (data is Map) {
    return _repositoryItemFromMap(Map<String, dynamic>.from(data));
  }
  return null;
}

RepositoryItem? _repositoryItemFromMap(Map<String, dynamic> json) {
  final dynamic nested = json['data'];
  final Map<String, dynamic> source = nested is Map<String, dynamic>
      ? nested
      : nested is Map
      ? Map<String, dynamic>.from(nested)
      : json;
  final int id =
      _int(source['id']) ??
      _int(source['documentId']) ??
      _int(source['document_id']) ??
      0;
  if (id == 0) {
    return null;
  }
  return RepositoryItem(
    id: id,
    documentName: _display(
      source['documentName'] ?? source['document_name'] ?? source['name'],
    ),
    fileName: _nullableText(source['fileName'] ?? source['file_name']),
    filePath: _nullableText(source['filePath'] ?? source['file_path']),
    category: _display(source['category']),
    parentId: _int(source['parentId'] ?? source['parent_id']),
    isFolder: _bool(source['isFolder'] ?? source['is_folder']),
    fileSize: _int(source['fileSize'] ?? source['file_size']),
    mimeType: _nullableText(source['mimeType'] ?? source['mime_type']),
  );
}

String _dash(String value) {
  if (value.isEmpty || value == '—') {
    return '—';
  }
  return value;
}
