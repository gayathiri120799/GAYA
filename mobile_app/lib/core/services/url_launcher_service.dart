import 'package:url_launcher/url_launcher.dart';
import '../constants/seed_data.dart';

class ResolvedPortalLink {
  const ResolvedPortalLink({
    required this.url,
    required this.isDirectProductUrl,
    required this.bankName,
  });

  final String url;
  final bool isDirectProductUrl;
  final String bankName;
}

class UrlLauncherService {
  const UrlLauncherService._();

  /// Resolves the official bank loan application / KYC portal URL.
  /// Never appends personal data (name, phone, Aadhaar, PAN, amount) to URLs.
  static ResolvedPortalLink resolveLoanPortal({
    required String bankName,
    required String officialWebsite,
    String? loanType,
    String? dbLoanApplicationUrl,
  }) {
    if (dbLoanApplicationUrl != null &&
        dbLoanApplicationUrl.startsWith('https://')) {
      return ResolvedPortalLink(
        url: dbLoanApplicationUrl,
        isDirectProductUrl: true,
        bankName: bankName,
      );
    }

    final map = BankBridgeSeedData.officialLoanApplicationLinks[bankName];
    if (map != null) {
      final direct = (loanType != null ? map[loanType] : null) ?? map['default'];
      if (direct != null && direct.startsWith('https://')) {
        return ResolvedPortalLink(
          url: direct,
          isDirectProductUrl: true,
          bankName: bankName,
        );
      }
    }

    return ResolvedPortalLink(
      url: officialWebsite,
      isDirectProductUrl: false,
      bankName: bankName,
    );
  }

  /// Safely launches only HTTPS URLs in an external browser.
  static Future<bool> openSecureHttps(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https' || uri.host.isEmpty) {
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
