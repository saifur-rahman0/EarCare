import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/clinical_models.dart';

class BackendHealthStatus {
  final bool isOnline;
  final String device;
  final List<String> availableModels;
  final String? error;

  const BackendHealthStatus({
    required this.isOnline,
    this.device = 'unknown',
    this.availableModels = const [],
    this.error,
  });
}

class BilateralPredictionResponse {
  final OtoscopicResult? left;
  final OtoscopicResult? right;
  final String overallUrgency;
  final String suggestionHeadline;
  final String suggestionRationale;
  final List<String> recommendedTests;

  const BilateralPredictionResponse({
    this.left,
    this.right,
    required this.overallUrgency,
    required this.suggestionHeadline,
    required this.suggestionRationale,
    required this.recommendedTests,
  });
}

class OtoscopicApiService {
  const OtoscopicApiService();

  Future<BackendHealthStatus> checkHealth(String baseUrl) async {
    final uri = Uri.parse('$baseUrl/health');
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode != 200) {
        return BackendHealthStatus(
          isOnline: false,
          error: 'Server returned HTTP ${res.statusCode}',
        );
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      return BackendHealthStatus(
        isOnline: body['status'] == 'ok',
        device: body['device'] as String? ?? 'cpu',
        availableModels: (body['available_models'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toList(),
      );
    } catch (e) {
      return BackendHealthStatus(
        isOnline: false,
        error: 'Cannot reach $baseUrl ($e)',
      );
    }
  }

  Future<OtoscopicResult> predictSingleEar({
    required String baseUrl,
    required Uint8List imageBytes,
    required String filename,
    required EarSide ear,
    required String modelName,
  }) async {
    final uri = Uri.parse('$baseUrl/api/predict');
    final req = http.MultipartRequest('POST', uri)
      ..fields['ear'] = ear.shortCode
      ..fields['model_name'] = modelName
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          imageBytes,
          filename: filename.isEmpty ? '${ear.shortCode}_ear.jpg' : filename,
        ),
      );

    final streamed = await req.send().timeout(const Duration(seconds: 45));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode != 200) {
      throw Exception('Inference error (${streamed.statusCode}): $body');
    }
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    return OtoscopicResult.fromJson(decoded, ear);
  }

  Future<BilateralPredictionResponse> predictBilateral({
    required String baseUrl,
    Uint8List? leftBytes,
    String leftFilename = 'left_ear.jpg',
    Uint8List? rightBytes,
    String rightFilename = 'right_ear.jpg',
    required String modelName,
  }) async {
    final uri = Uri.parse('$baseUrl/api/predict-bilateral');
    final req = http.MultipartRequest('POST', uri)
      ..fields['model_name'] = modelName;

    if (leftBytes != null) {
      req.files.add(
        http.MultipartFile.fromBytes(
          'left_image',
          leftBytes,
          filename: leftFilename,
        ),
      );
    }
    if (rightBytes != null) {
      req.files.add(
        http.MultipartFile.fromBytes(
          'right_image',
          rightBytes,
          filename: rightFilename,
        ),
      );
    }

    final streamed = await req.send().timeout(const Duration(seconds: 60));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode != 200) {
      throw Exception('Bilateral inference error (${streamed.statusCode}): $body');
    }

    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final ears = decoded['ears'] as Map<String, dynamic>? ?? {};
    final leftJson = ears['left'] as Map<String, dynamic>?;
    final rightJson = ears['right'] as Map<String, dynamic>?;
    final suggestion =
        decoded['hearing_test_suggestion'] as Map<String, dynamic>? ?? {};

    return BilateralPredictionResponse(
      left: leftJson != null ? OtoscopicResult.fromJson(leftJson, EarSide.left) : null,
      right: rightJson != null ? OtoscopicResult.fromJson(rightJson, EarSide.right) : null,
      overallUrgency: decoded['overall_urgency'] as String? ?? 'Healthy',
      suggestionHeadline: suggestion['headline'] as String? ??
          'Recommended Next Step: Headset Hearing Test',
      suggestionRationale: suggestion['clinical_rationale'] as String? ?? '',
      recommendedTests: (suggestion['recommended_tests'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}
