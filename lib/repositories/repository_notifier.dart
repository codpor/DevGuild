import 'package:flutter/foundation.dart';

import 'app_repository.dart';

/// Menjadwalkan penyimpanan setiap perubahan provider dan meneruskan pembaruan remote.
class RepositoryNotifier extends ChangeNotifier {
  final AppRepository repository;

  RepositoryNotifier(this.repository) {
    repository.addRemoteListener(_handleRemoteChange);
  }

  void _handleRemoteChange() {
    super.notifyListeners();
  }

  @override
  void notifyListeners() {
    repository.markChanged();
    super.notifyListeners();
  }

  @override
  void dispose() {
    repository.removeRemoteListener(_handleRemoteChange);
    super.dispose();
  }
}
