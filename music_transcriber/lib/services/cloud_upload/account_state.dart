import 'package:flutter/foundation.dart';

/// Who is signed in, shared by the top bar (account button) and the upload
/// panels so they always agree.
class AccountState extends ChangeNotifier {
  AccountState._();
  static final AccountState instance = AccountState._();

  String? _email;
  String? get email => _email;

  void set(String? email) {
    if (_email == email) return;
    _email = email;
    notifyListeners();
  }
}
