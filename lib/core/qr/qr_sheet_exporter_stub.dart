Future<void> downloadHtmlSheet({
  required String filename,
  required String htmlContent,
}) {
  throw UnsupportedError(
    'QR sheet download is only supported on Flutter Web.',
  );
}

Future<void> printHtmlSheet({
  required String htmlContent,
}) {
  throw UnsupportedError(
    'QR sheet printing is only supported on Flutter Web.',
  );
}
