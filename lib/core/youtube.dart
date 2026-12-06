/// Lay ma video YouTube (11 ky tu) tu mot duong link hoac chinh ma do.
/// Ho tro: youtu.be/ID, youtube.com/watch?v=ID, /embed/ID, /shorts/ID, /live/ID.
/// Tra ve null neu khong hop le.
String? parseYoutubeId(String input) {
  final s = input.trim();
  if (s.isEmpty) return null;

  final idPattern = RegExp(r'^[A-Za-z0-9_-]{11}$');
  if (idPattern.hasMatch(s)) return s;

  final uri = Uri.tryParse(s);
  if (uri == null) return null;

  String? candidate;
  final host = uri.host.toLowerCase();
  if (host.contains('youtu.be')) {
    candidate = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
  } else if (host.contains('youtube.com')) {
    if (uri.queryParameters['v'] != null) {
      candidate = uri.queryParameters['v'];
    } else if (uri.pathSegments.length >= 2 &&
        const ['embed', 'shorts', 'live', 'v'].contains(uri.pathSegments.first)) {
      candidate = uri.pathSegments[1];
    }
  }
  return (candidate != null && idPattern.hasMatch(candidate)) ? candidate : null;
}
