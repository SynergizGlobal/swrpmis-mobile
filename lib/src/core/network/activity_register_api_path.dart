/// True for Activity Register API paths under `/api/activity-register`.
bool isActivityRegisterApiPath(String path) {
  final String normalized = path.trim().toLowerCase();
  return normalized.contains('/api/activity-register');
}
