import 'package:dio/dio.dart';
import '../diagnosis/severity_service.dart';
import '../models/crop_catalog.dart';
import '../storage/diagnosis_record.dart';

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

  Future<String> generateSummary(
    DiagnosisRecord record, {
    String language = 'en',
  }) async {
    try {
      return await _callGroqSummary(record, language: language);
    } catch (e) {
      return _buildOfflineSummary(record, language: language);
    }
  }

  Future<String> generateForensicNarrative({
    required DiagnosisRecord record,
    required SeverityResult severity,
    List<Map<String, dynamic>>? nearbySources,
    String language = 'en',
  }) async {
    try {
      return await _callGroqForensic(
        record,
        severity,
        nearbySources,
        language: language,
      );
    } catch (e) {
      return _buildFallbackNarrative(
        record,
        severity,
        nearbySources,
        language: language,
      );
    }
  }

  Future<String> _callGroqSummary(
    DiagnosisRecord record, {
    String language = 'en',
  }) async {
    final crop = CropCatalog.cropForRecord(
      cropType: record.cropType,
      diseaseClass: record.diseaseClass,
    );
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    final diseaseLabel = disease?.nameEn ?? record.diseaseClass;

    final weatherInfo = record.weatherData != null
        ? 'Current weather: ${record.weatherData!['temp']}°C, humidity ${record.weatherData!['humidity']}%, wind ${record.weatherData!['wind_speed']} m/s, condition ${record.weatherData!['condition']}.'
        : 'Weather data unavailable.';

    final langInstruction = language == 'tl'
        ? 'IMPORTANT: Write your response entirely in conversational Tagalog / Filipino that a local farmer in the Philippines can easily understand. Use simple words.'
        : 'Write in clear, simple English for a farmer.';

    final prompt = '''
You are CropSight, an expert agricultural assistant in the Philippines.
A farmer has photographed a ${crop.nameEn} (${crop.nameTl}) crop diagnosed with: "$diseaseLabel" (Confidence: ${(record.confidence * 100).toStringAsFixed(1)}%).
$weatherInfo

$langInstruction

Provide a concise, 2-3 sentence field summary.
Include:
1. What the disease means for their ${crop.nameEn.toLowerCase()} crop.
2. Immediate practical field steps to prevent spread.
Keep the language simple, encouraging, and actionable. Do NOT use markdown symbols.
''';

    try {
      final proxyResp = await _dio.post(
        _proxyUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 10),
        ),
        data: {
          'crop': crop.nameEn,
          'disease': diseaseLabel,
          'confidence': record.confidence,
          'weather': record.weatherData,
          'language': language,
          'prompt': prompt,
        },
      );
      if (proxyResp.statusCode == 200 && proxyResp.data != null) {
        final sum = proxyResp.data['summary'] ?? proxyResp.data['reply'];
        if (sum != null && sum.toString().trim().isNotEmpty) {
          return _stripMarkdown(sum.toString().trim());
        }
      }
    } catch (_) {}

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
              'content':
                  'You are an agricultural plant pathologist summarizing crop diseases for Philippine farmers in simple, actionable terms.',
            },
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 160,
          'temperature': 0.6,
        },
      );

      if (response.statusCode == 200) {
        final choices = response.data['choices'] as List;
        if (choices.isNotEmpty) {
          return _stripMarkdown(
            (choices[0]['message']['content'] as String).trim(),
          );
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
    final crop = CropCatalog.cropForRecord(
      cropType: record.cropType,
      diseaseClass: record.diseaseClass,
    );
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    final diseaseLabel = disease?.nameEn ?? record.diseaseClass;
    final pathogen = disease?.pathogen ?? 'field pathogen';

    final weather = record.weatherData;
    final windDir = weather?['wind_deg'] != null
        ? SeverityService.windDegToDirection(weather!['wind_deg'])
        : 'unknown';
    final windDeg = weather?['wind_deg'] ?? 'N/A';

    String sourcesContext =
        'No significant sources detected within 2km radius.';
    if (nearbySources != null && nearbySources.isNotEmpty) {
      final sourceLines = nearbySources
          .map(
            (s) =>
                '- ${s['type']}: "${s['name']}" at ${s['distance_m']}m, bearing ${s['bearing_deg']}° (${s['bearing_label']})',
          )
          .join('\n');
      sourcesContext = 'Detected sources within 2km:\n$sourceLines';
    }

    final langInstruction = language == 'tl'
        ? 'IMPORTANT: Write your analysis entirely in Tagalog / Filipino. Use clear, natural language that is still formal and analytical.'
        : 'Write in clear, professional English.';

    final prompt = '''
You are CropSight Forensic Analyst, an expert in agricultural contamination tracing and crop disease epidemiology in the Philippines.

DIAGNOSIS DATA:
- Crop: ${crop.nameEn} (${crop.nameTl})${record.isBetaModel ? ' [Beta module]' : ''}
- Disease: $diseaseLabel ($pathogen)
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

Generate a forensic contamination analysis in 2-3 clear paragraphs covering causation hypothesis, environmental factors, spread prediction, and evidence strength.
IMPORTANT: Write in plain text only. Do NOT use markdown, asterisks, hashtags, bullet points, bold, headers, or special formatting symbols.
''';

    try {
      final proxyResp = await _dio.post(
        _proxyUrl,
        options: Options(
          receiveTimeout: const Duration(seconds: 20),
          sendTimeout: const Duration(seconds: 10),
        ),
        data: {
          'prompt': prompt,
          'systemPrompt':
              'You are a forensic agricultural analyst producing professional contamination tracing reports. Be precise, evidence-based, and cite specific data points.',
        },
      );
      if (proxyResp.statusCode == 200 && proxyResp.data != null) {
        final text = proxyResp.data['narrative'] ??
            proxyResp.data['summary'] ??
            proxyResp.data['reply'];
        if (text != null && text.toString().trim().isNotEmpty) {
          return _stripMarkdown(text.toString().trim());
        }
      }
    } catch (_) {}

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
              'content':
                  'You are a forensic agricultural analyst producing professional contamination tracing reports.',
            },
            {'role': 'user', 'content': prompt},
          ],
          'max_tokens': 500,
          'temperature': 0.4,
        },
      );

      if (response.statusCode == 200) {
        final choices = response.data['choices'] as List;
        if (choices.isNotEmpty) {
          return _stripMarkdown(
            (choices[0]['message']['content'] as String).trim(),
          );
        }
      }
    }
    throw Exception('Groq forensic unavailable');
  }

  String _stripMarkdown(String text) {
    return text
        .replaceAll(RegExp(r'#{1,6}\s*'), '')
        .replaceAll(RegExp(r'\*{1,3}'), '')
        .replaceAll(RegExp(r'_{1,3}'), ' ')
        .replaceAll(RegExp(r'`{1,3}'), '')
        .replaceAll(RegExp(r'^\s*[-*+]\s', multiLine: true), '')
        .replaceAll(RegExp(r'^\s*\d+\.\s', multiLine: true), '')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  /// Interactive agronomist chat query with diagnosis context and message history.
  Future<String> chatWithAgronomist({
    required DiagnosisRecord record,
    required List<Map<String, String>> conversationHistory,
    required String userQuestion,
    String language = 'en',
  }) async {
    final crop = CropCatalog.cropForRecord(
      cropType: record.cropType,
      diseaseClass: record.diseaseClass,
    );
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    final diseaseLabel = disease?.nameEn ?? record.diseaseClass;
    final weather = record.weatherData;
    final windDir = weather?['wind_deg'] != null
        ? SeverityService.windDegToDirection(weather!['wind_deg'])
        : 'N/A';

    final systemPrompt = language == 'tl'
        ? '''Ikaw si CropSight Agronomist, isang dalubhasang agronomist at plant pathologist para sa mga pananim sa Pilipinas.
Kasalukuyang sinusuri ng magsasaka ang sumusunod na rekord:
- Pananim: ${crop.nameTl} (${crop.nameEn})
- Sakit: ${disease?.nameTl ?? diseaseLabel}
- Kumpiyansa: ${(record.confidence * 100).toStringAsFixed(1)}%
- Kalubhaan: ${record.severityData?['level'] ?? 'N/A'} (Risk Score: ${record.severityData?['riskScore'] ?? 'N/A'})
- Panahon: ${weather?['temp'] ?? 'N/A'}°C, Halumigmig ${weather?['humidity'] ?? 'N/A'}%, Hangin ${weather?['wind_speed'] ?? 'N/A'} m/s ($windDir)
- Buod: ${record.summaryText ?? 'Walang buod'}

PANUTO:
- Sumagot sa natural at magalang na Tagalog / Filipino na madaling maunawaan ng magsasaka.
- Magbigay ng praktikal, ligtas, at epektibong payo.
- Huwag gumamit ng markdown symbols tulad ng asterisks, hashtags, o bullet points.
- Panatilihing maikli at diretso sa punto (2 hanggang 4 na pangungusap).'''
        : '''You are CropSight Agronomist, an expert plant pathologist and tropical crop agronomist in the Philippines.
The user is inspecting a specific diagnosis record:
- Crop: ${crop.nameEn} (${crop.nameTl})
- Disease: $diseaseLabel (${disease?.pathogen ?? 'unknown'})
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
        final reply = proxyResp.data['reply'] ??
            (proxyResp.data['choices']?[0]?['message']?['content']);
        if (reply != null && reply.toString().trim().isNotEmpty) {
          return _stripMarkdown(reply.toString().trim());
        }
      }
    } catch (_) {}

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
            return _stripMarkdown(
              (choices[0]['message']['content'] as String).trim(),
            );
          }
        }
      } catch (_) {}
    }

    return buildOfflineAgronomistReply(
      record: record,
      userQuestion: userQuestion,
      language: language,
    );
  }

  /// Context-aware offline agronomist reply so chat remains useful without internet.
  String buildOfflineAgronomistReply({
    required DiagnosisRecord record,
    required String userQuestion,
    String language = 'en',
  }) {
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    final crop = CropCatalog.cropForRecord(
      cropType: record.cropType,
      diseaseClass: record.diseaseClass,
    );
    if (disease?.isHealthy == true) {
      if (language == 'tl') {
        return 'Malusog ang dahon ng iyong ${crop.nameTl} (${(record.confidence * 100).toStringAsFixed(1)}% katiyakan) at walang nakitang palatandaan ng sakit. Ipagpatuloy ang balanseng pataba, tamang irigasyon, at lingguhang pag-inspeksyon sa bukid.';
      }
      return 'Your ${crop.nameEn.toLowerCase()} leaf looks healthy (${(record.confidence * 100).toStringAsFixed(1)}% confidence) with no active foliar disease detected. Keep up balanced fertilization, good field drainage, and routine weekly scouting.';
    }
    final diseaseName = language == 'tl'
        ? (disease?.nameTl ?? record.diseaseClass)
        : (disease?.nameEn ?? record.diseaseClass);
    final treatment =
        record.treatmentText ?? disease?.defaultTreatment ?? '';
    final severity = (record.severityData?['level'] as String?) ?? 'Moderate';
    final risk = (record.severityData?['riskScore'] as num?)?.round() ?? 50;
    final spread = (record.severityData?['spreadRisk'] as String?) ??
        'Moderate spread risk under current weather.';
    final weather = record.weatherData;
    final hum = weather?['humidity'] ?? 78;
    final temp = weather?['temp'] ?? 30;
    final wind = weather?['wind_speed'] ?? 3.0;
    final windDir = weather?['wind_deg'] != null
        ? SeverityService.windDegToDirection(weather!['wind_deg'])
        : 'local';
    final nearestTarget =
        (record.nearbySources != null && record.nearbySources!.isNotEmpty)
            ? record.nearbySources!.first['name']?.toString() ?? 'nearest plot'
            : 'nearest plot';

    final q = userQuestion.toLowerCase();

    if (q.contains('treat') ||
        q.contains('lunas') ||
        q.contains('gamot') ||
        q.contains('fungicide') ||
        q.contains('spray')) {
      final lead = treatment.split('. ').take(2).join('. ');
      if (language == 'tl') {
        return 'Para sa $diseaseName sa ${crop.nameTl} ($severity ang kalubhaan): $lead. Mag-spray nang maaga sa umaga kapag mahina ang hangin (mas mababa sa 3 m/s) at suriin muli pagkatapos ng 10–14 araw.';
      }
      return 'For $diseaseName on ${crop.nameEn} at ${severity.toLowerCase()} severity: $lead. Spray early morning when winds are below 3 m/s, and re-check after 10–14 days if new lesions appear.';
    }

    if (q.contains('spread') ||
        q.contains('fast') ||
        q.contains('kumalat') ||
        q.contains('kalat')) {
      if (language == 'tl') {
        return 'Sa $hum% na halumigmig at hanging $wind m/s ($windDir), maaaring kumalat ang sakit patungo sa $nearestTarget sa loob ng 3–5 araw. Ang risk score ay $risk/100 kaya mahalagang bantayan agad ang paligid.';
      }
      return 'With $hum% humidity and $wind m/s $windDir winds, inoculum can move toward $nearestTarget within 3–5 days. Risk score is $risk/100 — $spread';
    }

    if (q.contains('yield') || q.contains('ani') || q.contains('harvest')) {
      final impact = risk > 70
          ? '30–50%'
          : risk > 50
              ? '10–30%'
              : '5–10%';
      if (language == 'tl') {
        return 'Kung mapapabayaan ang $diseaseName sa ganitong kalubhaan, maaaring bumaba ang ani ng humigit-kumulang $impact. Kapag naagapan sa loob ng linggong ito, malaking bahagi ng ani ang maililigtas pa.';
      }
      return 'Untreated $diseaseName at this severity can reduce ${crop.nameEn.toLowerCase()} yield by roughly $impact. Acting within the next week prevents most of that loss.';
    }

    if (q.contains('prevent') ||
        q.contains('recur') ||
        q.contains('iwas') ||
        q.contains('susunod')) {
      if (language == 'tl') {
        return 'Upang maiwasan sa susunod na taniman: gumamit ng sertipikado at malinis na binhi o pananim, alisin at sunugin ang mga apektadong tira ng halaman pagkatapos ng ani, panatilihing balanse ang pataba, at magtanong sa municipal agriculturist tungkol sa matitibay na barayti.';
      }
      return 'To prevent recurrence: use certified disease-free seed or planting material, remove infected crop residue after harvest, keep NPK balanced (avoid excess nitrogen), rotate with non-host crops, and ask your municipal agriculturist about resistant varieties.';
    }

    if (language == 'tl') {
      return 'Batay sa rekord ng $diseaseName (${(record.confidence * 100).toStringAsFixed(1)}% katiyakan, $temp°C, $hum% halumigmig), suriin ang 10 random na halaman sa iyong bukid at makipag-ugnayan sa lokal na extension technician para sa aprubadong lunas.';
    }
    return 'Based on this $diseaseName record (${(record.confidence * 100).toStringAsFixed(1)}% confidence, $temp°C, $hum% RH), scout 10 random plants across the field and verify approved local treatments with your municipal agricultural office.';
  }

  String _buildOfflineSummary(
    DiagnosisRecord record, {
    required String language,
  }) {
    final crop = CropCatalog.cropForRecord(
      cropType: record.cropType,
      diseaseClass: record.diseaseClass,
    );
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    if (disease?.isHealthy == true) {
      if (language == 'tl') {
        return 'Malusog ang nasuring dahon ng iyong ${crop.nameTl} at walang natukoy na aktibong sakit. Ipagpatuloy ang tamang pag-aalaga, maayos na daluyan ng tubig, at regular na pagbisita sa taniman.';
      }
      return 'Your ${crop.nameEn.toLowerCase()} specimen appears healthy with no active foliar lesions detected. Continue balanced nutrition, good airflow, and weekly scouting after rainy or humid spells.';
    }
    final diseaseName = language == 'tl'
        ? (disease?.nameTl ?? record.diseaseClass)
        : (disease?.nameEn ?? record.diseaseClass);
    final hum = record.weatherData?['humidity'];
    final temp = record.weatherData?['temp'];

    if (language == 'tl') {
      return 'Natukoy ang $diseaseName sa iyong ${crop.nameTl}. ${hum != null ? 'Sa kasalukuyang $hum% na halumigmig, mabilis itong maaaring kumalat. ' : ''}Suriin agad ang mga katabing halaman, ayusin ang daluyan ng tubig, at sundin ang inirerekomendang lunas sa itaas.';
    }
    return '$diseaseName was detected on your ${crop.nameEn.toLowerCase()} specimen${temp != null && hum != null ? ' under $temp°C and $hum% humidity' : ''}. Inspect surrounding plants immediately, improve drainage and canopy airflow, and apply the recommended field treatment early to protect yield.';
  }

  String _buildFallbackNarrative(
    DiagnosisRecord record,
    SeverityResult severity,
    List<Map<String, dynamic>>? nearbySources, {
    String language = 'en',
  }) {
    final disease = CropCatalog.diseaseById(record.diseaseClass);
    if (disease?.isHealthy == true) {
      final confPct = (record.confidence * 100).toStringAsFixed(0);
      if (language == 'tl') {
        return 'Walang natukoy na sakit sa dahon ($confPct% katiyakan, Kalubhaan: Malusog, Panganib: 0/100). Walang aktibong banta ng pagkalat mula sa nasuring halaman; panatilihin ang lingguhang pagbabantay sa mga kalapit na plot.';
      }
      return 'No foliar pathogen detected ($confPct% confidence, Status: Healthy, Risk: 0/100). No active contamination source or dispersal threat is indicated from this specimen; maintain routine preventive monitoring.';
    }
    final pathogen = disease?.pathogen ?? record.diseaseClass;
    final confPct = (record.confidence * 100).toStringAsFixed(0);
    final weather = record.weatherData;
    final hum = weather?['humidity'] ?? 'N/A';
    final temp = weather?['temp'] ?? 'N/A';
    final wind = weather?['wind_speed'] ?? 'N/A';
    final windDir = weather?['wind_deg'] != null
        ? SeverityService.windDegToDirection(weather!['wind_deg'])
        : 'variable';
    final sourceCount = nearbySources?.length ?? 0;

    if (language == 'tl') {
      return 'Nakumpirma ang $pathogen sa $confPct% katiyakan na may kalubhaang ${severity.level} (Panganib: ${severity.riskScore.toStringAsFixed(0)}/100). Ang kasalukuyang kondisyon ($hum% halumigmig, $temp°C, hangin $wind m/s $windDir) ay nakaaapekto sa pagkalat sa pamamagitan ng ${severity.vectors.join(', ')}. ${sourceCount > 0 ? 'May $sourceCount kalapit na bukid o daluyan ng tubig sa loob ng 2 km radius na dapat bantayan laban sa kontaminasyon.' : 'Walang natukoy na malaking kalapit na pinagmulan sa loob ng 2 km radius.'}';
    }

    final firstSource =
        (nearbySources != null && nearbySources.isNotEmpty) ? nearbySources.first : null;
    final targetNote = firstSource != null
        ? '$sourceCount nearby site(s) detected within a 2 km radius, led by ${firstSource['name']} (${firstSource['distance_m']}m ${firstSource['bearing_label']}), presenting potential downwind or downstream exposure pathways.'
        : 'No major nearby farmland or waterway nodes were returned within 2 km; prioritize containment within the affected plot.';

    return '$pathogen detected at $confPct% confidence with ${severity.level} severity (Risk: ${severity.riskScore.toStringAsFixed(0)}/100). Environmental readings ($hum% RH, $temp°C, $windDir wind at $wind m/s) drive dispersal through ${severity.vectors.join(', ')}. ${severity.spreadRisk} $targetNote';
  }
}
