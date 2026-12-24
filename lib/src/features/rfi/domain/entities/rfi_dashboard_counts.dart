class RfiDashboardCounts {
  const RfiDashboardCounts({
    required this.created,
    required this.reopened,
    required this.scheduled,
    required this.rescheduled,
    required this.submitted,
    required this.validationPending,
    required this.approved,
    required this.rejected,
    required this.closed,
  });

  static const RfiDashboardCounts zero = RfiDashboardCounts(
    created: 0,
    reopened: 0,
    scheduled: 0,
    rescheduled: 0,
    submitted: 0,
    validationPending: 0,
    approved: 0,
    rejected: 0,
    closed: 0,
  );

  final int created;
  final int reopened;
  final int scheduled;
  final int rescheduled;
  final int submitted;
  final int validationPending;
  final int approved;
  final int rejected;
  final int closed;

  List<({String label, int count})> get metrics =>
      <({String label, int count})>[
        (label: 'RFI Created', count: created),
        (label: 'RFI Reopened', count: reopened),
        (label: 'RFI Scheduled', count: scheduled),
        (label: 'RFI Rescheduled', count: rescheduled),
        (label: 'RFI Submitted', count: submitted),
        (label: 'Validation Pending', count: validationPending),
        (label: 'RFI Approved', count: approved),
        (label: 'RFI Rejected', count: rejected),
        (label: 'RFI Closed', count: closed),
      ];

  int countForLabel(String label) {
    for (final ({String label, int count}) metric in metrics) {
      if (metric.label == label) {
        return metric.count;
      }
    }
    return 0;
  }

  factory RfiDashboardCounts.fromResponses({
    required Object? inspectionCount,
    required Object? statusCounts,
  }) {
    final Map<String, int> status = _statusCounts(statusCounts);
    final int scheduled = status.containsKey('SCHEDULED')
        ? status['SCHEDULED']!
        : status['PENDING'] ?? 0;
    return RfiDashboardCounts(
      created: _count(inspectionCount),
      reopened: status['REOPENED'] ?? 0,
      scheduled: scheduled,
      rescheduled: status['RESCHEDULED'] ?? 0,
      submitted: status['SUBMITTED'] ?? 0,
      validationPending: status['VALIDATION_PENDING'] ?? 0,
      approved: status['APPROVED'] ?? 0,
      rejected: status['REJECTED'] ?? 0,
      closed: status['CLOSED'] ?? 0,
    );
  }
}

Map<String, int> _statusCounts(Object? data) {
  if (data is! Map) {
    return const <String, int>{};
  }
  final Map<String, int> counts = <String, int>{};
  data.forEach((Object? key, Object? value) {
    final String name = key.toString().trim().toUpperCase();
    if (name.isEmpty) {
      return;
    }
    counts[name] = _count(value);
  });
  return counts;
}

int _count(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    final String text = value.trim();
    if (text.isEmpty) {
      return 0;
    }
    return int.tryParse(text) ?? double.tryParse(text)?.toInt() ?? 0;
  }
  if (value is Map && value.length == 1) {
    return _count(value.values.single);
  }
  return 0;
}
