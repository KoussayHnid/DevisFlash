import 'dart:io';

final String apiBaseUrl = const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: '',
    ).isNotEmpty
        ? const String.fromEnvironment('API_BASE_URL')
        : (Platform.isAndroid
            ? 'http://10.0.2.2:5000'
            : 'http://127.0.0.1:5000');
