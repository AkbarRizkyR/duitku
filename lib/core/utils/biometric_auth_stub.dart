Future<bool> hasWebFaceBiometric() async => false;

Future<({bool authenticated, String? errorMessage})> authenticateWeb({
  required bool isRegistration,
  String? userEmail,
}) async {
  return (
    authenticated: false,
    errorMessage: 'Biometrik web tidak tersedia di platform ini.',
  );
}
