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
  final List<MailRecipient> out = <MailRecipient>[];
  for (final Map<String, dynamic> json in _maps(data)) {
    final String userId = _display(json['user_id'] ?? json['userId']);
    final String email = _display(json['emailId'] ?? json['email']);
    final String username = _display(
      json['user_name'] ?? json['username'] ?? json['name'],
    );
    if (userId.isEmpty && email.isEmpty) {
      continue;
    }
    out.add(
      MailRecipient(
        emailId: email,
        userId: userId.isNotEmpty ? userId : email,
        username: username,
      ),
    );
  }
  return out;
}

List<MailComposeProject> parseMailComposeProjects(dynamic data) {
  final List<MailComposeProject> out = <MailComposeProject>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> json in _maps(data)) {
    final String projectId = _display(
      json['project_id_fk'] ?? json['project_id'] ?? json['id'],
    );
    if (projectId.isEmpty || !seen.add(projectId)) {
      continue;
    }
    out.add(
      MailComposeProject(
        projectId: projectId,
        projectName: _display(json['project_name'] ?? json['name']),
      ),
    );
  }
  return out;
}

List<MailComposeContract> parseMailComposeContracts(dynamic data) {
  final List<MailComposeContract> out = <MailComposeContract>[];
  final Set<String> seen = <String>{};
  for (final Map<String, dynamic> json in _maps(data)) {
    final String contractId = _display(
      json['contract_id'] ??
          json['contract_id_fk'] ??
          json['contractId'] ??
          json['id'],
    );
    final String shortName = _display(
      json['contract_short_name'] ?? json['contractShortName'],
    );
    final String name = _display(
      json['contract_name'] ?? json['contractName'],
    );
    final String key =
        contractId.isNotEmpty ? contractId : '$shortName|$name';
    if (key.isEmpty || !seen.add(key)) {
      continue;
    }
    out.add(
      MailComposeContract(
        contractId: contractId,
        contractShortName: shortName,
        contractName: name,
      ),
    );
  }
  return out;
}

int? parseMailDraftId(dynamic data) {
  if (data is Map) {
    final dynamic nested = data['data'];
    final dynamic raw = data['id'] ??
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
      data['referenceId'] ?? data['reference'] ?? data['data'] ?? data['message'],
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
    final int millis = value.length > 6 ? ((_int(value[6]) ?? 0) ~/ 1000000) : 0;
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

MailThreadMessage? _threadMessage(Map<String, dynamic> json) {
  final int id = _int(json['id']) ?? _int(json['mailId']) ?? 0;
  final String subject = _display(json['subject']);
  final String body = _display(json['body']);
  final String senderId = _display(json['senderId']);
  if (id == 0 && subject.isEmpty && body.isEmpty && senderId.isEmpty) {
    return null;
  }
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
    toUserIds: _stringList(json['toUserIds'] ?? json['to']),
    ccUserIds: _stringList(json['ccUserIds'] ?? json['cc']),
    bccUserIds: _stringList(json['bccUserIds'] ?? json['bcc']),
    attachments: _threadAttachments(_attachmentListFromMessage(json)),
  );
}

dynamic _attachmentListFromMessage(Map<String, dynamic> json) {
  final dynamic nested = json['mail'];
  return json['attachments'] ??
      json['mailAttachments'] ??
      json['attachmentList'] ??
      (nested is Map ? nested['attachments'] : null);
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
  final List<MailThreadAttachment> merged =
      _mergeThreadAttachments(target.attachments, fromInbox);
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
  final Map<String, MailThreadAttachment> inboxByName = <String, MailThreadAttachment>{
    for (final MailThreadAttachment file in fromInbox)
      file.name.toLowerCase(): file,
  };
  final List<MailThreadAttachment> enriched = fromThread
      .map((MailThreadAttachment file) {
        if (file.canPreviewOrDownload) {
          return file;
        }
        final MailThreadAttachment? match = inboxByName[file.name.toLowerCase()];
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

List<MailThreadAttachment> _threadAttachments(dynamic listValue) {
  return _parseMailAttachmentItems(listValue);
}

List<MailThreadAttachment> _parseMailAttachmentItems(dynamic listValue) {
  if (listValue is! List || listValue.isEmpty) {
    return const <MailThreadAttachment>[];
  }
  final List<MailThreadAttachment> out = <MailThreadAttachment>[];
  for (final dynamic item in listValue) {
    if (item is Map) {
      final String name = _display(
        item['name'] ?? item['fileName'] ?? item['title'],
      );
      if (name.isEmpty) {
        continue;
      }
      out.add(
        MailThreadAttachment(
          name: name,
          id: _int(item['id']) ??
              _int(item['attachmentId']) ??
              _int(item['attachment_id']),
          repositoryDocumentId: _repositoryDocIdFromAttachment(item),
        ),
      );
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
  final int? direct = _int(item['repositoryDocumentId']) ??
      _int(item['repository_document_id']);
  if (direct != null) {
    return direct;
  }
  for (final String key in <String>[
    'repositoryDocuments',
    'linkedDocuments',
  ]) {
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
    to: _stringList(json['to']),
    cc: _stringList(json['cc']),
    bcc: _stringList(json['bcc']),
    status: _display(json['status']).isEmpty ? 'Open' : _display(json['status']),
    createdAt: parseMailDateTime(json['createdAt']),
    sentAt: parseMailDateTime(json['sentAt']),
    threadId: _int(json['threadId']),
    threadCount: _int(json['threadCount'] ?? json['mailAction']),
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
    to: _stringList(json['to']),
    cc: _stringList(json['cc']),
    bcc: _stringList(json['bcc']),
    status: _display(json['status']).isEmpty ? 'DRAFT' : _display(json['status']),
    createdAt: parseMailDateTime(json['createdAt']),
    sentAt: parseMailDateTime(json['sentAt']),
    threadId: _int(json['threadId']),
    threadCount: null,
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
    to: _stringList(json['to']),
    cc: _stringList(json['cc']),
    bcc: _stringList(json['bcc']),
    status: _display(json['status']).isEmpty ? 'SENT' : _display(json['status']),
    createdAt: parseMailDateTime(json['createdAt']),
    sentAt: parseMailDateTime(json['sentAt'] ?? json['createdAt']),
    threadId: _int(json['threadId']),
    threadCount: null,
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
    targetResponseDate: parseMailDateTime(
      json['targetResponseDate'] ?? json['responseDate'],
    ) ?? base.targetResponseDate,
    tags: base.tags,
    attachments: base.attachments,
    to: base.to.isNotEmpty ? base.to : _stringList(json['to']),
    cc: base.cc.isNotEmpty ? base.cc : _stringList(json['cc']),
    bcc: base.bcc.isNotEmpty ? base.bcc : _stringList(json['bcc']),
    status: base.status,
    createdAt: base.createdAt,
    sentAt: base.sentAt,
    threadId: base.threadId,
    threadCount: base.threadCount,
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
  final List<MailThreadAttachment> parsed = _parseMailAttachmentItems(listValue);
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

List<String> _stringList(dynamic value) {
  if (value == null) {
    return const <String>[];
  }
  if (value is List) {
    return value
        .map((dynamic e) => e.toString().trim())
        .where((String s) => s.isNotEmpty)
        .toList(growable: false);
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
  dynamic list = data is Map
      ? (data['items'] ??
          data['data'] ??
          data['mails'] ??
          data['aaData'] ??
          data['content'] ??
          data)
      : data;
  if (list is Map) {
    final Map<dynamic, dynamic> map = list;
    list = map['messages'] ??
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
    final int id = _int(json['id']) ?? 0;
    if (id == 0) {
      continue;
    }
    out.add(
      RepositoryItem(
        id: id,
        documentName: _display(json['documentName']),
        fileName: _nullableText(json['fileName']),
        filePath: _nullableText(json['filePath']),
        category: _display(json['category']),
        parentId: _int(json['parentId']),
        isFolder: _bool(json['isFolder']),
        fileSize: _int(json['fileSize']),
        mimeType: _nullableText(json['mimeType']),
      ),
    );
  }
  return out;
}

RepositoryItem? parseRepositoryItem(dynamic data) {
  if (data is! Map) {
    return null;
  }
  final List<RepositoryItem> items = parseRepositoryItems(<dynamic>[data]);
  return items.isEmpty ? null : items.first;
}

String _dash(String value) {
  if (value.isEmpty || value == '—') {
    return '—';
  }
  return value;
}
