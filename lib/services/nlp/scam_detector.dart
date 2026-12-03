import '../../models/scanned_document.dart';

/// Categories of scam indicators checked before reading (BA-11).
enum ScamIndicator {
  /// Message asks for a PIN, OTP, or verification code.
  pinOrOtp,

  /// Message contains an unknown or suspicious web link.
  unknownLink,

  /// Message claims the recipient won a prize, raffle, or cash reward.
  prizeClaim,
}

/// Result of running [ScamDetector] on a [ScannedDocument].
class ScamCheckResult {
  const ScamCheckResult({this.indicators = const []});

  const ScamCheckResult.safe() : indicators = const [];

  final List<ScamIndicator> indicators;

  bool get isScam => indicators.isNotEmpty;
}

/// Offline rule-based detector for common scam indicators (BA-11):
/// PIN/OTP requests, unknown links, and prize claims.
class ScamDetector {
  const ScamDetector();

  static final RegExp _pinOrOtp = RegExp(
    r'\b(otp|one[\s-]?time\s*(pin|password|code)|pin\s*code|mpin|atm\s*pin|'
    r'verification\s*code|ibigay\s+(ang|inyong|iyong|mo)?\s*(pin|otp|code)|'
    r'send\s+(your\s+)?(pin|otp|code)|share\s+(your\s+)?(pin|otp|code)|'
    r'enter\s+(your\s+)?(pin|otp))\b',
    caseSensitive: false,
  );

  static final RegExp _unknownLink = RegExp(
    r'(https?://\S+|www\.\S+|'
    r'\b[a-z0-9-]+\.(xyz|top|club|online|site|click|link|info|tk|ml|ga|cf|gq)\b|'
    r'\b(bit\.ly|tinyurl\.com|t\.co|goo\.gl|rb\.gy|cutt\.ly)/\S+)',
    caseSensitive: false,
  );

  static final RegExp _prizeClaim = RegExp(
    r'\b(nanalo\s+(ka|kayo|po\s+kayo)|you\s+(have\s+)?won|congratulations.*(won|prize|winner)|'
    r'claim\s+(your\s+)?(prize|reward|winnings|cash)|'
    r'kunin\s+(ang\s+)?(premyo|papremyo)|'
    r'(raffle|jackpot|lotto|grand\s+prize)\s*(winner|nanalo)?)\b',
    caseSensitive: false,
  );

  /// Checks [doc] for scam indicators. Returns [ScamCheckResult.safe] for
  /// empty documents.
  ScamCheckResult check(ScannedDocument doc) {
    final text = doc.fullText.trim();
    if (text.isEmpty) return const ScamCheckResult.safe();

    final found = <ScamIndicator>[];
    if (_pinOrOtp.hasMatch(text)) found.add(ScamIndicator.pinOrOtp);
    if (_unknownLink.hasMatch(text)) found.add(ScamIndicator.unknownLink);
    if (_prizeClaim.hasMatch(text)) found.add(ScamIndicator.prizeClaim);

    return ScamCheckResult(indicators: List.unmodifiable(found));
  }
}
