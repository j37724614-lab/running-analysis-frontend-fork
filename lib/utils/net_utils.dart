import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum DioMethod { get, post, patch, put, delete }

class NetUtils {
  static NetUtils? _instance;
  late Dio _dio;

  static void Function()? onUnauthorized;

  _init() {
    BaseOptions options = BaseOptions(
      connectTimeout: Duration(seconds: 180),
      receiveTimeout: Duration(seconds: 180),
    );

    _dio = Dio(options);

    _dio.options.headers["Access-Control-Allow-Origin"] = "*";
    _dio.options.headers["Access-Control-Allow-Credentials"] = true;
    _dio.options.headers["Access-Control-Allow-Headers"] =
        "Origin,Content-Type,X-Amz-Date,Authorization,X-Api-Key,X-Amz-Security-Token,locale";
    _dio.options.headers["Access-Control-Allow-Methods"] = "GET, HEAD, POST, PATCH, OPTIONS";
  }

  NetUtils._internal() {
    _instance = this;
    _init();
  }

  factory NetUtils() => _instance ?? NetUtils._internal();

  Future<T> reqeustData<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    dynamic postData,
    String token = '',
    DioMethod method = DioMethod.get,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('auth_token');
      if (savedToken != null && savedToken.isNotEmpty) {
        _dio.options.headers['Authorization'] = 'Bearer $savedToken';
      } else if (token.isNotEmpty) {
        _dio.options.headers['Authorization'] = 'Token $token';
      } else {
        _dio.options.headers.remove('Authorization');
      }
      _dio.options.headers['ngrok-skip-browser-warning'] = true;

      Response response;
      if (method == DioMethod.get) {
        response = await _dio.get(path, queryParameters: queryParameters);
      } else if (method == DioMethod.post) {
        response = await _dio.post(
          path,
          data: postData,
          cancelToken: cancelToken,
          onSendProgress: onSendProgress,
        );
      } else if (method == DioMethod.patch) {
        response = await _dio.patch(path, data: postData);
      } else if (method == DioMethod.put) {
        response = await _dio.put(path, data: postData);
      } else if (method == DioMethod.delete) {
        response = await _dio.delete(path, data: postData);
      } else {
        throw Exception('Unknown DioMethod');
      }

      return response.data as T;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;
      // A 401 from login/register means wrong credentials, not an expired session.
      if (e.response?.statusCode == 401 &&
          !path.contains('/auth/login') &&
          !path.contains('/auth/register')) {
        onUnauthorized?.call();
      }
      // DioError only return error 500
      String? message;
      if (e.response?.data is Map) {
        final data = e.response!.data as Map;
        message = data['detail']?.toString() ?? data['message']?.toString();
      }
      message ??= e.message ?? "Unknown Network Error";
      if (e.type == DioExceptionType.connectionTimeout) {
        message = "Connection Timeout";
      } else if (e.type == DioExceptionType.receiveTimeout) {
        message = "Receive Timeout";
      }

      return Future.error(message);
    } catch (error) {
      return Future.error(error);
    }
  }

  /// Sends [bytes] in the background while the phone records. An expired login only throws here: it
  /// must not open the login page, which would end the recording.
  Future<void> putBytes(
    String path,
    Uint8List bytes, {
    required Map<String, String> headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) async {
    final token = (await SharedPreferences.getInstance()).getString('auth_token');
    await _dio.put<dynamic>(
      path,
      data: bytes,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      options: Options(headers: {...headers, if (token != null) 'Authorization': 'Bearer $token'}),
    );
  }

  Future<List<int>> requestBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
    String token = '',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('auth_token');
      if (savedToken != null && savedToken.isNotEmpty) {
        _dio.options.headers['Authorization'] = 'Bearer $savedToken';
      } else if (token.isNotEmpty) {
        _dio.options.headers['Authorization'] = 'Token $token';
      } else {
        _dio.options.headers.remove('Authorization');
      }
      _dio.options.headers['ngrok-skip-browser-warning'] = true;

      final response = await _dio.get<List<int>>(
        path,
        queryParameters: queryParameters,
        options: Options(responseType: ResponseType.bytes),
      );
      return response.data ?? [];
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        onUnauthorized?.call();
      }
      String? message;
      if (e.response?.data is Map) {
        final data = e.response!.data as Map;
        message = data['detail']?.toString() ?? data['message']?.toString();
      }
      message ??= e.message ?? "Unknown Network Error";
      return Future.error(message);
    } catch (error) {
      return Future.error(error);
    }
  }

  Stream<String> requestStream(
    String path, {
    Map<String, dynamic>? queryParameters,
    dynamic postData,
    String token = '',
    DioMethod method = DioMethod.get,
  }) async* {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('auth_token');
      if (savedToken != null && savedToken.isNotEmpty) {
        _dio.options.headers['Authorization'] = 'Bearer $savedToken';
      } else if (token.isNotEmpty) {
        _dio.options.headers['Authorization'] = 'Token $token';
      } else {
        _dio.options.headers.remove('Authorization');
      }

      Response<ResponseBody> response;
      if (method == DioMethod.get) {
        response = await _dio.get<ResponseBody>(
          path,
          queryParameters: queryParameters,
          options: Options(responseType: ResponseType.stream),
        );
      } else if (method == DioMethod.post) {
        response = await _dio.post<ResponseBody>(
          path,
          data: postData,
          options: Options(responseType: ResponseType.stream),
        );
      } else if (method == DioMethod.patch) {
        response = await _dio.patch<ResponseBody>(
          path,
          data: postData,
          options: Options(responseType: ResponseType.stream),
        );
      } else if (method == DioMethod.put) {
        response = await _dio.put<ResponseBody>(
          path,
          data: postData,
          options: Options(responseType: ResponseType.stream),
        );
      } else if (method == DioMethod.delete) {
        response = await _dio.delete<ResponseBody>(
          path,
          data: postData,
          options: Options(responseType: ResponseType.stream),
        );
      } else {
        throw Exception('Unknown DioMethod');
      }

      final stream = response.data?.stream;

      if (stream != null) {
        // 將 stream 轉換成文字
        await for (var chunk in utf8.decoder.bind(stream)) {
          for (var line in const LineSplitter().convert(chunk)) {
            if (line.startsWith("data:")) {
              final data = line.substring(5).trim();
              if (data.isNotEmpty && data != '[END]') {
                yield data;
              }
            }
          }
        }
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        onUnauthorized?.call();
      }
      yield* Stream.error(e.message ?? "Dio error");
    } catch (e) {
      yield* Stream.error(e);
    }
  }
}
