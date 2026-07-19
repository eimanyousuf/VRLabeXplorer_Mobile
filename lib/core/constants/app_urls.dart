class AppUrls {
  AppUrls._();

  static const String websiteBaseUrl =
      'https://vr-labexplorer-e6f8d.web.app';

  static String resolveWebsiteUrl(String link) {
    final cleanLink = link.trim();

    if (cleanLink.isEmpty) {
      return '';
    }

    if (cleanLink.startsWith('https://') ||
        cleanLink.startsWith('http://')) {
      return cleanLink;
    }

    if (cleanLink.startsWith('/')) {
      return '$websiteBaseUrl$cleanLink';
    }

    return '$websiteBaseUrl/$cleanLink';
  }
}