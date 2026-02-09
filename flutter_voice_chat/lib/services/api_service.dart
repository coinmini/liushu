import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config.dart';
import '../models/message.dart';

class ApiService {
  String? _token;

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  // ---- Auth ----

  Future<Map<String, dynamic>> register(
      String phone, String password, String nickname) async {
    final resp = await http.post(
      Uri.parse('${AppConfig.authUrl}/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'phone': phone,
        'password': password,
        'nickname': nickname,
      }),
    );
    if (resp.statusCode == 200) {
      return jsonDecode(resp.body);
    }
    throw Exception(jsonDecode(resp.body)['detail'] ?? '注册失败');
  }

  Future<Map<String, dynamic>> login(String phone, String password) async {
    final resp = await http.post(
      Uri.parse('${AppConfig.authUrl}/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'phone': phone,
        'password': password,
      }),
    );
    if (resp.statusCode == 200) {
      return jsonDecode(resp.body);
    }
    throw Exception(jsonDecode(resp.body)['detail'] ?? '登录失败');
  }

  // ---- Chat ----

  Future<ChatMessage> sendVoice(String audioPath) async {
    final uri = Uri.parse('${AppConfig.chatUrl}/voice');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $_token';
    request.files.add(await http.MultipartFile.fromPath(
      'audio',
      audioPath,
      contentType: MediaType('audio', 'wav'),
    ));

    final streamedResp = await request.send();
    final resp = await http.Response.fromStream(streamedResp);

    if (resp.statusCode == 200) {
      return ChatMessage.fromJson(jsonDecode(resp.body));
    }
    throw Exception(jsonDecode(resp.body)['detail'] ?? '发送失败');
  }

  Future<ChatMessage> sendText(String text) async {
    final resp = await http.post(
      Uri.parse('${AppConfig.chatUrl}/text'),
      headers: _headers,
      body: jsonEncode({'text': text}),
    );
    if (resp.statusCode == 200) {
      return ChatMessage.fromJson(jsonDecode(resp.body));
    }
    throw Exception(jsonDecode(resp.body)['detail'] ?? '发送失败');
  }

  Future<List<ChatMessage>> getHistory({int page = 1, int size = 20}) async {
    final uri = Uri.parse('${AppConfig.chatUrl}/history?page=$page&size=$size');
    final resp = await http.get(uri, headers: _headers);

    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      final list = data['messages'] as List;
      return list.map((j) => ChatMessage.fromJson(j)).toList();
    }
    throw Exception('获取记录失败');
  }
}
