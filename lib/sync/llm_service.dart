import 'package:dio/dio.dart';
import '../storage/diagnosis_record.dart';
import '../diagnosis/severity_service.dart';

class LLMService {
  final Dio _dio;
  final String _groqApiKey;
  final String _proxyUrl;

  LLMService({
    String? proxyUrl,
    String? groqApiKey,
    Dio? dio,
  })  : _proxyUrl = proxyUrl ?? 'https://cropsightbe.vercel.app/api/summarize',
        _groqApiKey = groqApiKey ?? const String.fromEnvironment('GROQ_API_KEY'),
        _dio = dio ?? Dio();

  /// Generates a plain-language summary for the farmer.
  Future<String> generateSummary(DiagnosisRecord record, {String language = 'en'}) async {
    try {
      return await _callGroqSummary(record, language: language);
    } catch (e) {
      print('LLMService summary error: $e');
      if (language == 'tl') {
        return 'Plano para sa ${record.diseaseClass}: Suriin ang mga kalapit na palay, bawasan ang nakaimbak na tubig sa pilapil, at iwasan ang sobrang patabang nitroheno.';
      }
      return 'Action plan for ${record.diseaseClass}: Inspect nearby crops, reduce standing water to lower humidity, and avoid excess nitrogen fertilization.';
    }
  }

  /// Generates a forensic contamination narrative connecting diagnosis,
  /// weather, severity, and nearby sources into a coherent causation analysis.
  Future<String> generateForensicNarrative({
    required DiagnosisRecord record,
    required SeverityResult severity,
    List<Map<String, dynamic>>? nearbySources,
    String language = 'en',
  }) async {
    try {
      return await _callGroqForensic(record, severity, nearbySources, language: language);
    } catch (e) {
      print('LLMService forensic error: $e');
      return _buildFallbackNarrative(record, severity, nearbySources);
    }
  }

  Future<String> _callGroqSummary(DiagnosisRecord record, {String language = 'en'}) async {
    final weatherInfo = record.weatherData != null
        ? 'Current weather: ${record.weatherData!['temp']}°C, humidity ${record.weatherData!['humidity']}%, condition ${record.weatherData!['condition']}.'
        : 'Weather data unavailable.';

    final langInstruction = language == 'tl'
        ? 'IMPORTANT: Write your response entirely in conversational Tagalog / Filipino that a local rice farmer in the Philippines can easily understand. Use simple words. Mention the local disease name if appropriate (e.g., Kuping for Bacterial Blight, Batik for Brown Spot).'
        : 'Write in clear, simple English for a farmer.';

    final prompt = '''
You are CropSight, an expert agricultural assistant in the Philippines.
A farmer has photographed a rice crop diagnosed with: "${record.diseaseClass}" (Confidence: ${(record.confidence * 100).toStringAsFixed(1)}%).
$weatherInfo

$langInstruction

Provide a concise, 2-3 sentence field summary.
Include:
1. What the disease means for their crop.
2. Immediate practical field steps to prevent spread.
Keep the language simple, encouraging, and actionable. Do NOT use markdown symbols.
''';

    // 1. Try Vercel Backend Proxy first (production secure cloud endpoint)
    try {
      final proxyResp = await _dio.post(
        _proxyUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 10),
        ),
        data: {
          'disease': record.diseaseClass,
          'confidence': record.confidence,
          'weather': record.weatherData,
          'language': language,
        },
      );
      if (proxyResp.statusCode == 200 && proxyResp.data != null) {
        final sum = proxyResp.data['summary'] ?? proxyResp.data['reply'];
        if (sum != null && sum.toString().trim().isNotEmpty) {
          return _stripMarkdown(sum.toString().trim());
        }
      }
    } catch (e) {
      print('Proxy summary error, trying direct or fallback: $e');
    }

    // 2. Direct Groq fallback if GROQ_API_KEY is available
    if (_groqApiKey.isNotEmpty) {
      final response = await _dio.post(
        'https://api.groq.com/openai/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer $_groqApiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'qwen/qwen3.8-27b',
          'messages': [
            {
              'role': 'system',
              'content': 'You are an agricultural plant pathologist summarizing rice diseases for farmers in simple, actionable terms.'
            },
            {'role': 'user', 'content': prompt}
          ],
          'max_tokens': 150,
          'temperature': 0.6,
        },
      );

      if (response.statusCode == 200) {
        final choices = response.data['choices'] as List;
        if (choices.isNotEmpty) {
          return (choices[0]['message']['content'] as String).trim();
        }
      }
    }
    throw Exception('Groq summary unavailable');
  }

  Future<String> _callGroqForensic(
    DiagnosisRecord record,
    SeverityResult severity,
    List<Map<String, dynamic>>? nearbySources, {
    String language = 'en',
  }) async {
    final weather = record.weatherData;
    final windDir = weather?['wind_deg'] != null
        ? SeverityService.windDegToDirection(weather!['wind_deg'])
        : 'unknown';
    final windDeg = weather?['wind_deg'] ?? 'N/A';

    // Build nearby sources context
    String sourcesContext = 'No significant sources detected within 2km radius.';
    if (nearbySources != null && nearbySources.isNotEmpty) {
      final sourceLines = nearbySources.map((s) =>
        '- ${s['type']}: "${s['name']}" at ${s['distance_m']}m, bearing ${s['bearing_deg']}° (${s['bearing_label']})'
      ).join('\n');
      sourcesContext = 'Detected sources within 2km:\n$sourceLines';
    }

    final langInstruction = language == 'tl'
        ? 'IMPORTANT: Write your analysis entirely in Tagalog / Filipino. Use clear, natural language that is still formal and analytical. Translate technical concepts into understandable Filipino.'
        : 'Write in clear, professional English.';

    final prompt = '''
You are CropSight Forensic Analyst, an expert in agricultural contamination tracing and crop disease epidemiology in the Philippines.

DIAGNOSIS DATA:
- Disease: ${record.diseaseClass}
- Confidence: ${(record.confidence * 100).toStringAsFixed(1)}%
- Severity: ${severity.level} (Risk Score: ${severity.riskScore}/100)
- Spread Rate: ${severity.spreadRate}
- Known Vectors: ${severity.vectors.join(', ')}

ENVIRONMENTAL CONDITIONS:
- Temperature: ${weather?['temp'] ?? 'N/A'}°C
- Humidity: ${weather?['humidity'] ?? 'N/A'}%
- Wind Speed: ${weather?['wind_speed'] ?? 'N/A'} m/s
- Wind Direction: $windDir ($windDeg°)
- Pressure: ${weather?['pressure'] ?? 'N/A'} hPa
- Conditions: ${weather?['condition'] ?? 'N/A'}

GPS: ${record.latitude?.toStringAsFixed(4) ?? 'N/A'}, ${record.longitude?.toStringAsFixed(4) ?? 'N/A'}

GEOSPATIAL CONTEXT:
$sourcesContext

$langInstruction

Generate a forensic contamination analysis in 3-4 paragraphs:
1. CAUSATION HYPOTHESIS: Based on the wind direction, nearby sources, and disease vectors, identify the most probable contamination origin. Correlate wind bearing with source bearings.
2. ENVIRONMENTAL FACTORS: How current weather conditions affect disease progression and spread probability.
3. SPREAD PREDICTION: Based on severity, wind, and disease characteristics, predict likely spread pattern and timeline.
4. EVIDENCE ASSESSMENT: Rate the strength of evidence (Strong/Moderate/Circumstantial) and note any gaps.

IMPORTANT: Write in plain text only. Do NOT use markdown, asterisks, hashtags, bullet points, bold, headers, or any special formatting symbols. Use regular sentences and paragraphs only.
Write in professional forensic report language suitable for insurance claims or regulatory filings.
''';

    // 1. Try Vercel Backend Proxy first (production secure cloud endpoint)
    try {
      final proxyResp = await _dio.post(
        _proxyUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 10),
        ),
        data: {
          'prompt': prompt,
          'systemPrompt': 'You are a forensic agricultural analyst producing professional contamination tracing reports. Be precise, evidence-based, and cite specific data points from the provided measurements.',
        },
      );
      if (proxyResp.statusCode == 200 && proxyResp.data != null) {
        final text = proxyResp.data['narrative'] ?? proxyResp.data['summary'] ?? proxyResp.data['reply'];
        if (text != null && text.toString().trim().isNotEmpty) {
          return _stripMarkdown(text.toString().trim());
        }
      }
    } catch (e) {
      print('Proxy forensic error, trying direct or fallback: $e');
    }

    // 2. Direct Groq fallback if GROQ_API_KEY is available
    if (_groqApiKey.isNotEmpty) {
      final response = await _dio.post(
        'https://api.groq.com/openai/v1/chat/completions',
        options: Options(
          headers: {
            'Authorization': 'Bearer $_groqApiKey',
            'Content-Type': 'application/json',
          },
        ),
        data: {
          'model': 'qwen/qwen3.8-27b',
          'messages': [
            {
              'role': 'system',
              'content': 'You are a forensic agricultural analyst producing professional contamination tracing reports. Be precise, evidence-based, and cite specific data points from the provided measurements.'
            },
            {'role': 'user', 'content': prompt}
          ],
          'max_tokens': 500,
          'temperature': 0.4,
        },
      );

      if (response.statusCode == 200) {
        final choices = response.data['choices'] as List;
        if (choices.isNotEmpty) {
          String content = (choices[0]['message']['content'] as String).trim();
          content = _stripMarkdown(content);
          return content;
        }
      }
    }
    throw Exception('Groq forensic unavailable');
  }

  /// Strip markdown formatting symbols from LLM output
  String _stripMarkdown(String text) {
    return text
        .replaceAll(RegExp(r'#{1,6}\s*'), '')    // headers
        .replaceAll(RegExp(r'\*{1,3}'), '')       // bold/italic
        .replaceAll(RegExp(r'_{1,3}'), ' ')       // underscores used as bold/italic
        .replaceAll(RegExp(r'`{1,3}'), '')        // code blocks
        .replaceAll(RegExp(r'^\s*[-*+]\s', multiLine: true), '') // bullet points
        .replaceAll(RegExp(r'^\s*\d+\.\s', multiLine: true), '') // numbered lists
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')    // excess newlines
        .trim();
  }

  /// Interactive agronomist chat query with diagnosis context and message history
  Future<String> chatWithAgronomist({
    required DiagnosisRecord record,
    required List<Map<String, String>> conversationHistory,
    required String userQuestion,
    String language = 'en',
  }) async {
    final weather = record.weatherData;
    final windDir = weather?['wind_deg'] != null
        ? SeverityService.windDegToDirection(weather!['wind_deg'])
        : 'N/A';

    final systemPrompt = language == 'tl'
        ? '''Ikaw si CropSight Agronomist, isang dalubhasang agronomist at plant pathologist para sa palayan sa Pilipinas.
Kasalukuyang sinusuri ng magsasaka ang sumusunod na rekord:
- Sakit: ${record.diseaseClass}
- Kumpiyansa: ${(record.confidence * 100).toStringAsFixed(1)}%
- Kalubhaan: ${record.severityData?['level'] ?? 'N/A'} (Risk Score: ${record.severityData?['riskScore'] ?? 'N/A'})
- Panahon: ${weather?['temp'] ?? 'N/A'}°C, Halumigmig ${weather?['humidity'] ?? 'N/A'}%, Hangin ${weather?['wind_speed'] ?? 'N/A'} m/s ($windDir)
- Inirerekomendang treatment: ${record.summaryText ?? 'Walang summary'}

PANUTO:
- Sumagot sa natural at magalang na Tagalog / Filipino na madaling maunawaan ng karaniwang magsasaka.
- Magbigay ng praktikal, ligtas, at epektibong payo (hal. tamang pataba, irigasyon, kemikal/organikong lunas ayon sa PhilRice).
- Huwag gumamit ng markdown symbols tulad ng asterisks, hashtags, o bullet points. Gumamit lamang ng malinis na mga pangungusap.
- Panatilihing maikli at diretso sa punto (2 hanggang 4 na pangungusap).'''
        : '''You are CropSight Agronomist, an expert plant pathologist and rice agronomist.
The user is inspecting a specific diagnosis record:
- Disease: ${record.diseaseClass}
- Confidence: ${(record.confidence * 100).toStringAsFixed(1)}%
- Severity: ${record.severityData?['level'] ?? 'N/A'} (Risk Score: ${record.severityData?['riskScore'] ?? 'N/A'})
- Weather: ${weather?['temp'] ?? 'N/A'}°C, Humidity ${weather?['humidity'] ?? 'N/A'}%, Wind ${weather?['wind_speed'] ?? 'N/A'} m/s ($windDir)

INSTRUCTIONS:
- Answer the farmer's question directly based on this specific diagnosis and environmental context.
- Provide practical, safe, actionable guidance.
- Do NOT use markdown symbols (no asterisks, bold, hashes, or bullet points). Plain sentences only.
- Keep it concise (2 to 4 sentences).''';

    final messages = <Map<String, String>>[
      {'role': 'system', 'content': systemPrompt},
      ...conversationHistory,
      {'role': 'user', 'content': userQuestion},
    ];

    // 1. Try Vercel Backend Proxy first (production secure cloud endpoint)
    try {
      final proxyResp = await _dio.post(
        _proxyUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 10),
        ),
        data: {
          'messages': messages,
          'max_tokens': 300,
        },
      );
      if (proxyResp.statusCode == 200 && proxyResp.data != null) {
        final reply = proxyResp.data['reply'] ?? (proxyResp.data['choices']?[0]?['message']?['content']);
        if (reply != null && reply.toString().trim().isNotEmpty) {
          return _stripMarkdown(reply.toString().trim());
        }
      }
    } catch (e) {
      print('Proxy agronomist chat error, trying direct or fallback: $e');
    }

    // 2. Direct Groq fallback if GROQ_API_KEY is available
    if (_groqApiKey.isNotEmpty) {
      try {
        final response = await _dio.post(
          'https://api.groq.com/openai/v1/chat/completions',
          options: Options(
            headers: {
              'Authorization': 'Bearer $_groqApiKey',
              'Content-Type': 'application/json',
            },
          ),
          data: {
            'model': 'qwen/qwen3.8-27b',
            'messages': messages,
            'max_tokens': 300,
            'temperature': 0.5,
          },
        );

        if (response.statusCode == 200) {
          final choices = response.data['choices'] as List;
          if (choices.isNotEmpty) {
            String reply = (choices[0]['message']['content'] as String).trim();
            reply = _stripMarkdown(reply);
            return reply;
          }
        }
      } catch (e) {
        print('Agronomist direct chat error: $e');
      }
    }

    return language == 'tl'
        ? 'Para sa sakit na ${record.diseaseClass}, inirerekomenda ang pagbabawas ng tubig sa pilapil at pagkonsulta sa lokal na Agricultural Extension Officer para sa tamang pamatay-sakit.'
        : 'For ${record.diseaseClass}, ensure proper field drainage and consult your local agricultural technician for approved foliar treatments.';
  }

  String _buildFallbackNarrative(
    DiagnosisRecord record,
    SeverityResult severity,
    List<Map<String, dynamic>>? nearbySources,
  ) {
    final buffer = StringBuffer();
    buffer.writeln('Forensic Analysis for ${record.diseaseClass}');
    buffer.writeln('Severity: ${severity.level} (Risk Score: ${severity.riskScore}/100)');
    buffer.writeln('Spread vectors: ${severity.vectors.join(', ')}');
    buffer.writeln('${severity.spreadRisk}.');
    if (nearbySources != null && nearbySources.isNotEmpty) {
      buffer.writeln('${nearbySources.length} potential source(s) detected nearby.');
    }
    return buffer.toString();
  }
}
