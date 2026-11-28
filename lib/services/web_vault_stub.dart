// Outside the browser the platform's keychain keeps the secrets; there is no vault.
bool vaultHas(String name) => false;
Future<String?> vaultRead(String name) async => null;
Future<void> vaultWrite(String name, String value) async {}
void vaultDelete(String name) {}
