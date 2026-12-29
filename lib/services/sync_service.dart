import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

import '../data/app_database.dart';
import '../domain/models.dart';
import '../presentation/l10n.dart';

/// 同步服务。两种真实方式，两种都不伪装：
/// 1. 从可配置的同步 URL 拉取 updates.json（默认留空，未配置时不发起请求）；
/// 2. 从本机文件导入 updates.json（文件选择器）。
/// 任何失败都保留旧数据，并记录最后成功同步时间。
class SyncService {
  SyncService(this._db);
  final AppDatabase _db;

  static const keySyncUrl = 'sync_url';

  /// 默认同步地址：本仓库的 GitHub raw 地址，由 RR 每天更新
  /// （单词 07:09、早报 07:30）。未设置过时用它；显式留空则只用文件导入。
  static const defaultSyncUrl =
      'https://raw.githubusercontent.com/LXdstd/newsworld/main/updates/updates.json';
  static const keyLastSync = 'last_sync_at';
  static const keyAutoSync = 'auto_sync'; // '1' / '0'

  Future<String?> get syncUrl async {
    final v = await _db.getSetting(keySyncUrl);
    if (v == null) return defaultSyncUrl;
    if (v.trim().isEmpty) return null;
    return v.trim();
  }
  Future<void> setSyncUrl(String url) =>
      _db.setSetting(keySyncUrl, url.trim());
  Future<String?> get lastSyncAt async => _db.getSetting(keyLastSync);
  Future<bool> get autoSync async =>
      (await _db.getSetting(keyAutoSync)) == '1';
  Future<void> setAutoSync(bool v) =>
      _db.setSetting(keyAutoSync, v ? '1' : '0');

  /// 方式 1：从同步 URL 拉取。URL 为空时直接返回未配置，不发请求。
  Future<SyncResult> syncFromUrl({http.Client? client}) async {
    final url = await syncUrl;
    if (url == null || url.isEmpty) {
      return const SyncResult(ok: false, messageKey: 'sync.notConfigured');
    }
    final httpClient = client ?? http.Client();
    try {
      final resp = await httpClient
          .get(Uri.parse(url), headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 20));
      if (resp.statusCode != 200) {
        return SyncResult(
            ok: false,
            messageKey: 'sync.httpError',
            args: {'code': resp.statusCode});
      }
      return _applyJson(resp.body);
    } on SocketException {
      return const SyncResult(
          ok: false, messageKey: 'sync.networkUnavailable');
    } on FormatException catch (e) {
      return SyncResult(
          ok: false,
          messageKey: 'sync.formatError',
          args: {'error': e});
    } catch (e) {
      return SyncResult(
          ok: false, messageKey: 'sync.failed', args: {'error': e});
    } finally {
      if (client == null) httpClient.close();
    }
  }

  /// 方式 2：从本机文件导入 updates.json。
  Future<SyncResult> syncFromFile() async {
    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = picked?.files.single.path;
    if (path == null) {
      return const SyncResult(ok: false, messageKey: 'sync.noFile');
    }
    try {
      final text = await File(path).readAsString();
      return _applyJson(text);
    } on FormatException catch (e) {
      return SyncResult(
          ok: false,
          messageKey: 'sync.fileFormatError',
          args: {'error': e});
    } catch (e) {
      return SyncResult(
          ok: false, messageKey: 'sync.fileFailed', args: {'error': e});
    }
  }

  /// 供单元测试直接调用的纯合并入口。
  Future<SyncResult> applyPayload(SyncPayload payload) async {
    final added = await _db.applySync(payload);
    await _db.setSetting(keyLastSync, DateTime.now().toIso8601String());
    return SyncResult(
      ok: true,
      messageKey: 'sync.done',
      args: {'words': added.wordsAdded, 'news': added.newsAdded},
      wordsAdded: added.wordsAdded,
      newsAdded: added.newsAdded,
    );
  }

  Future<SyncResult> _applyJson(String text) async {
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      // 与 jsonDecode 抛出的英文技术信息保持一致：这是插进本地化句子的错误细节。
      throw const FormatException('top level is not a JSON object');
    }
    final payload = SyncPayload.fromJson(decoded);
    return applyPayload(payload);
  }
}

/// 同步结果：只带文案 key 与参数，不带写死的中文；
/// 显示时由调用方按当前语言取文案（见 messageFor）。
class SyncResult {
  final bool ok;
  final String messageKey;
  final Map<String, Object> args;
  final int wordsAdded;
  final int newsAdded;
  const SyncResult({
    required this.ok,
    required this.messageKey,
    this.args = const {},
    this.wordsAdded = 0,
    this.newsAdded = 0,
  });

  String messageFor(AppLanguage lang) =>
      AppStrings.translate(messageKey, lang, args);
}
