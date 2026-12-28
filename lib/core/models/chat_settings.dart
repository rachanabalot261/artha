import 'dart:io';

/// Whether the chat may send anything, and to which computer.
class ChatSettings {
  /// False until the user has read the notice and agreed.
  final bool agreed;

  /// The laptop as the user typed it, for example "192.168.1.20"
  final String address;

  const ChatSettings({this.agreed = false, this.address = ''});

  /// Where Ollama listens, or null if [address] can't be used.
  Uri? get server => parseServer(address);

  /// Accepts only addresses that exist inside a home or office network. The
  /// connection isn't encrypted, so it must never lead into the internet.
  static Uri? parseServer(String text) {
    text = text.trim();
    final uri = Uri.tryParse(text.contains('://') ? text : 'http://$text');
    if (uri == null || uri.scheme != 'http') return null;
    final ip = InternetAddress.tryParse(uri.host);
    if (ip == null || ip.type != InternetAddressType.IPv4) return null;

    final [a, b, _, _] = ip.rawAddress;
    final private = a == 10 ||
        a == 127 ||
        (a == 172 && b >= 16 && b <= 31) ||
        (a == 192 && b == 168);
    if (!private) return null;
    return Uri(
        scheme: 'http', host: uri.host, port: uri.hasPort ? uri.port : 11434);
  }
}
