class AppConfig {
  // 后端 API 地址（阿里云公网）
  static const String baseUrl = 'http://39.96.114.213:8000';
  static const String apiPrefix = '/api';

  static String get authUrl => '$baseUrl$apiPrefix/auth';
  static String get chatUrl => '$baseUrl$apiPrefix/chat';
}
