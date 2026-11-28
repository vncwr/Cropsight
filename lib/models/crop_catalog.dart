import 'package:flutter/material.dart';

enum CropStatus { validated, beta }

class CropModule {
  final String id;
  final String nameEn;
  final String nameTl;
  final IconData icon;
  final Color accentColor;
  final Color softColor;
  final CropStatus status;
  final List<String> diseaseIds;
  final String? sampleAsset;
  final String? modelAssetPath;
  final String? labelsAssetPath;

  const CropModule({
    required this.id,
    required this.nameEn,
    required this.nameTl,
    required this.icon,
    required this.accentColor,
    required this.softColor,
    required this.status,
    required this.diseaseIds,
    this.sampleAsset,
    this.modelAssetPath,
    this.labelsAssetPath,
  });

  bool get isBeta => status == CropStatus.beta;
  bool get isValidated => status == CropStatus.validated;
  bool get hasTfliteModel =>
      modelAssetPath != null && labelsAssetPath != null;

  /// Number of actual disease classes (excluding healthy class if present).
  int get pathologyCount => diseaseIds
      .where((id) => !(CropCatalog.diseases[id]?.isHealthy ?? false))
      .length;

  String label(bool isTagalog) => isTagalog ? nameTl : nameEn;
}

class DiseaseInfo {
  final String id;
  final String cropId;
  final String nameEn;
  final String nameTl;
  final String filterLabel;
  final String pathogen;
  final String defaultTreatment;
  final bool isHealthy;

  const DiseaseInfo({
    required this.id,
    required this.cropId,
    required this.nameEn,
    required this.nameTl,
    required this.filterLabel,
    required this.pathogen,
    required this.defaultTreatment,
    this.isHealthy = false,
  });

  String label(bool isTagalog) => isTagalog ? nameTl : nameEn;
}

class SampleGalleryItem {
  final String assetPath;
  final String cropId;
  final String labelEn;
  final String labelTl;

  const SampleGalleryItem({
    required this.assetPath,
    required this.cropId,
    required this.labelEn,
    required this.labelTl,
  });
}

class CropCatalog {
  static const List<CropModule> crops = [
    CropModule(
      id: 'rice',
      nameEn: 'Rice',
      nameTl: 'Palay',
      icon: Icons.grass,
      accentColor: Color(0xFF2E7D32),
      softColor: Color(0xFFE8F5E9),
      status: CropStatus.validated,
      diseaseIds: [
        'Bacterialblight',
        'RiceBlast',
        'Brownspot',
        'RiceTungro',
        'Leafsmut',
      ],
      sampleAsset: 'assets/samples/brownspot_sample.jpg',
      modelAssetPath: 'assets/model/model.tflite',
      labelsAssetPath: 'assets/model/labels.txt',
    ),
    CropModule(
      id: 'corn',
      nameEn: 'Corn',
      nameTl: 'Mais',
      icon: Icons.agriculture,
      accentColor: Color(0xFFF9A825),
      softColor: Color(0xFFFFF8E1),
      status: CropStatus.validated,
      diseaseIds: ['Blight', 'Common_Rust', 'Gray_Leaf_Spot', 'Healthy'],
      sampleAsset: 'assets/samples/corn_blight_sample.jpg',
      modelAssetPath: 'assets/model/corn_model.tflite',
      labelsAssetPath: 'assets/model/corn_labels.txt',
    ),
    CropModule(
      id: 'banana',
      nameEn: 'Banana',
      nameTl: 'Saging',
      icon: Icons.park,
      accentColor: Color(0xFF558B2F),
      softColor: Color(0xFFF1F8E9),
      status: CropStatus.validated,
      diseaseIds: [
        'BlackSigatoka',
        'BananaCordana',
        'BananaPestalotiopsis',
        'BananaHealthy',
      ],
      sampleAsset: 'assets/samples/banana_sigatoka_sample.jpg',
    ),
    CropModule(
      id: 'sweetpotato',
      nameEn: 'Sweet Potato',
      nameTl: 'Kamote',
      icon: Icons.eco,
      accentColor: Color(0xFF8E24AA),
      softColor: Color(0xFFF3E5F5),
      status: CropStatus.beta,
      diseaseIds: ['SweetPotatoScab'],
    ),
    CropModule(
      id: 'tomato',
      nameEn: 'Tomato',
      nameTl: 'Kamatis',
      icon: Icons.local_florist,
      accentColor: Color(0xFFD32F2F),
      softColor: Color(0xFFFFEBEE),
      status: CropStatus.validated,
      diseaseIds: [
        'TomatoBacterialSpot',
        'EarlyBlight',
        'TomatoLateBlight',
        'TomatoLeafMold',
        'TomatoSeptoriaLeafSpot',
        'TomatoSpiderMites',
        'TomatoTargetSpot',
        'TomatoMosaicVirus',
        'TomatoYellowLeafCurl',
        'TomatoHealthy',
      ],
      sampleAsset: 'assets/samples/tomato_early_blight_sample.jpg',
    ),
    CropModule(
      id: 'cassava',
      nameEn: 'Cassava',
      nameTl: 'Kamoteng Kahoy',
      icon: Icons.yard,
      accentColor: Color(0xFF6D4C41),
      softColor: Color(0xFFEFEBE9),
      status: CropStatus.validated,
      diseaseIds: [
        'CassavaBacterialBlight',
        'CassavaBrownStreak',
        'CassavaGreenMottle',
        'CassavaMosaic',
        'CassavaHealthy',
      ],
      sampleAsset: 'assets/samples/cassava_healthy_sample.jpg',
    ),
    CropModule(
      id: 'mango',
      nameEn: 'Mango',
      nameTl: 'Mangga',
      icon: Icons.forest,
      accentColor: Color(0xFFEF6C00),
      softColor: Color(0xFFFFF3E0),
      status: CropStatus.validated,
      diseaseIds: [
        'Anthracnose',
        'MangoBacterialCanker',
        'MangoCuttingWeevil',
        'MangoDieBack',
        'MangoGallMidge',
        'MangoPowderyMildew',
        'MangoSootyMould',
        'MangoHealthy',
      ],
      sampleAsset: 'assets/samples/mango_powdery_mildew_sample.jpg',
    ),
  ];

  static const Map<String, DiseaseInfo> diseases = {
    // ── Rice (Unified + Legacy TFLite) ──
    'Bacterialblight': DiseaseInfo(
      id: 'Bacterialblight',
      cropId: 'rice',
      nameEn: 'Bacterial Leaf Blight',
      nameTl: 'Kuping / Hawang Bakterya (Bacterial Leaf Blight)',
      filterLabel: 'Bacterial Blight',
      pathogen: 'Xanthomonas oryzae pv. oryzae',
      defaultTreatment:
          'No effective chemical cure once infected. Drain flooded fields and avoid excessive nitrogen fertilization which increases susceptibility. Remove and destroy infected crop residues. Use resistant varieties (e.g., IR64, NSIC Rc222) and balanced potassium fertilization.',
    ),
    'RiceBlast': DiseaseInfo(
      id: 'RiceBlast',
      cropId: 'rice',
      nameEn: 'Rice Leaf Blast',
      nameTl: 'Blast ng Palay (Rice Leaf Blast)',
      filterLabel: 'Rice Blast',
      pathogen: 'Magnaporthe oryzae (Pyricularia oryzae)',
      defaultTreatment:
          'Apply systemic fungicides such as tricyclazole, azoxystrobin, or isoprothiolane at early diamond-shaped lesion onset. Split nitrogen applications instead of applying heavy single doses, keep fields evenly flooded to reduce drought stress, and plant blast-resistant varieties next season.',
    ),
    'Brownspot': DiseaseInfo(
      id: 'Brownspot',
      cropId: 'rice',
      nameEn: 'Brown Spot',
      nameTl: 'Batik Kayumanggi (Brown Spot)',
      filterLabel: 'Brown Spot',
      pathogen: 'Bipolaris oryzae',
      defaultTreatment:
          'Apply fungicides containing mancozeb, iprodione, or propiconazole at early symptom onset. Address underlying soil nutrient deficiencies, particularly potassium and silicon. Use certified disease-free seeds, balanced NPK fertilization, and proper spacing for air circulation.',
    ),
    'RiceTungro': DiseaseInfo(
      id: 'RiceTungro',
      cropId: 'rice',
      nameEn: 'Rice Tungro Disease',
      nameTl: 'Tungro ng Palay (Rice Tungro)',
      filterLabel: 'Rice Tungro',
      pathogen: 'Rice tungro bacilliform & spherical viruses (RTBV / RTSV)',
      defaultTreatment:
          'No chemical cure exists for viral infection. Rogue and bury severely stunted yellow-orange plants early to reduce inoculum, control green leafhopper vectors (Nephotettix virescens) using approved insecticides or light traps, practice synchronous planting, and use tungro-resistant varieties.',
    ),
    'Leafsmut': DiseaseInfo(
      id: 'Leafsmut',
      cropId: 'rice',
      nameEn: 'Leaf Smut',
      nameTl: 'Paltak / Ulikba (Leaf Smut)',
      filterLabel: 'Leaf Smut',
      pathogen: 'Entyloma oryzae',
      defaultTreatment:
          'Apply fungicides containing propiconazole or azoxystrobin only if infection is severe. Typically a minor disease that rarely causes significant yield loss. Maintain balanced fertilization, remove infected plant debris after harvest, and use resistant varieties where available.',
    ),

    // ── Corn (Unified + Corn TFLite) ──
    'Blight': DiseaseInfo(
      id: 'Blight',
      cropId: 'corn',
      nameEn: 'Northern Corn Leaf Blight',
      nameTl: 'Tizon ng Dahon ng Mais (Northern Corn Leaf Blight)',
      filterLabel: 'Corn Blight',
      pathogen: 'Exserohilum turcicum',
      defaultTreatment:
          'Apply foliar fungicides such as azoxystrobin, pyraclostrobin, or propiconazole at first lesion appearance, ideally before tasseling. Rotate with non-host crops for at least one season, bury or remove infected residue after harvest, and plant tolerant hybrids in the next cycle.',
    ),
    'Common_Rust': DiseaseInfo(
      id: 'Common_Rust',
      cropId: 'corn',
      nameEn: 'Common Rust',
      nameTl: 'Kalawang ng Mais (Common Rust)',
      filterLabel: 'Common Rust',
      pathogen: 'Puccinia sorghi',
      defaultTreatment:
          'Monitor lower leaves weekly; mild infections rarely require chemical sprays. If cinnamon-brown pustules spread rapidly onto upper leaves before silking, apply an approved strobilurin or triazole fungicide and plant rust-resistant corn hybrids next season.',
    ),
    'Gray_Leaf_Spot': DiseaseInfo(
      id: 'Gray_Leaf_Spot',
      cropId: 'corn',
      nameEn: 'Gray Leaf Spot',
      nameTl: 'Abuhing Batik ng Mais (Gray Leaf Spot)',
      filterLabel: 'Gray Leaf Spot',
      pathogen: 'Cercospora zeae-maydis',
      defaultTreatment:
          'Apply fungicides containing azoxystrobin, pyraclostrobin, or propiconazole at VT–R1 if rectangular gray-tan lesions reach the ear leaf. Practice crop rotation with non-host crops for 1–2 years, manage corn residue through tillage where appropriate, and choose resistant hybrids.',
    ),
    'Healthy': DiseaseInfo(
      id: 'Healthy',
      cropId: 'corn',
      nameEn: 'Healthy Corn Leaf',
      nameTl: 'Malusog na Dahon ng Mais (Healthy)',
      filterLabel: 'Healthy (Corn)',
      pathogen: 'No pathogen detected',
      defaultTreatment:
          'No disease treatment is required. Maintain balanced NPK fertilization, consistent soil moisture without waterlogging, proper weed control, and weekly field scouting—especially after heavy rain or humid nights.',
      isHealthy: true,
    ),

    // ── Banana (Unified TFLite: BananaLSD) ──
    'BlackSigatoka': DiseaseInfo(
      id: 'BlackSigatoka',
      cropId: 'banana',
      nameEn: 'Sigatoka Leaf Spot',
      nameTl: 'Sigatoka ng Saging (Sigatoka)',
      filterLabel: 'Sigatoka',
      pathogen: 'Pseudocercospora fijiensis / P. musae',
      defaultTreatment:
          'Remove and destroy leaves with more than 50% necrotic area (deleafing). Apply protectant fungicides like mancozeb in oil emulsion, alternating with systemic triazoles (propiconazole or difenoconazole). Improve field drainage and plant spacing to lower canopy humidity.',
    ),
    'BananaCordana': DiseaseInfo(
      id: 'BananaCordana',
      cropId: 'banana',
      nameEn: 'Cordana Leaf Spot',
      nameTl: 'Batik Cordana ng Saging (Cordana Leaf Spot)',
      filterLabel: 'Cordana Leaf Spot',
      pathogen: 'Neocordana musae (Cordana musae)',
      defaultTreatment:
          'Prune heavily spotted older leaves and clear fallen leaf debris around banana mats to reduce spore buildup. Apply protectant sprays such as mancozeb or chlorothalonil during wet months, improve drainage, and ensure adequate potassium nutrition.',
    ),
    'BananaPestalotiopsis': DiseaseInfo(
      id: 'BananaPestalotiopsis',
      cropId: 'banana',
      nameEn: 'Pestalotiopsis Leaf Spot',
      nameTl: 'Batik Pestalotiopsis ng Saging (Pestalotiopsis)',
      filterLabel: 'Pestalotiopsis Spot',
      pathogen: 'Pestalotiopsis microspora / P. palmarum',
      defaultTreatment:
          'Trim and burn severely necrotic leaf margins and avoid mechanical wounding during deleafing. Apply copper oxychloride, mancozeb, or carbendazim at early symptom stages, maintain balanced NPK fertilization, and improve airflow between mats.',
    ),
    'BananaHealthy': DiseaseInfo(
      id: 'BananaHealthy',
      cropId: 'banana',
      nameEn: 'Healthy Banana Leaf',
      nameTl: 'Malusog na Dahon ng Saging (Healthy)',
      filterLabel: 'Healthy (Banana)',
      pathogen: 'No pathogen detected',
      defaultTreatment:
          'No disease treatment is needed. Keep banana mats well-drained, remove senescent lower leaves routinely, maintain balanced potassium-rich fertilization, and scout weekly during rainy weather.',
      isHealthy: true,
    ),

    // ── Cassava (Unified TFLite) ──
    'CassavaBacterialBlight': DiseaseInfo(
      id: 'CassavaBacterialBlight',
      cropId: 'cassava',
      nameEn: 'Cassava Bacterial Blight',
      nameTl: 'Hawang Bakterya ng Kamoteng Kahoy (CBB)',
      filterLabel: 'Cassava Blight',
      pathogen: 'Xanthomonas axonopodis pv. manihotis',
      defaultTreatment:
          'Prune and destroy blighted shoots and sanitize cutting knives with bleach or alcohol between plants. Plant disease-free stem cuttings from resistant cultivars, avoid working in wet fields to prevent splash spread, and rotate out of cassava for at least one season.',
    ),
    'CassavaBrownStreak': DiseaseInfo(
      id: 'CassavaBrownStreak',
      cropId: 'cassava',
      nameEn: 'Cassava Brown Streak Disease',
      nameTl: 'Kayumangging Guhit ng Kamoteng Kahoy (CBSD)',
      filterLabel: 'Brown Streak',
      pathogen: 'Cassava brown streak ipomovirus (CBSV)',
      defaultTreatment:
          'No chemical cure exists for viral infection. Rogue and destroy symptomatic plants immediately, source certified virus-free stem cuttings from tolerant varieties, control whitefly vectors, and harvest early if root necrosis risk is high.',
    ),
    'CassavaGreenMottle': DiseaseInfo(
      id: 'CassavaGreenMottle',
      cropId: 'cassava',
      nameEn: 'Cassava Green Mottle',
      nameTl: 'Berdeng Batik ng Kamoteng Kahoy (CGM)',
      filterLabel: 'Green Mottle',
      pathogen: 'Cassava green mottle nepovirus (CGMV)',
      defaultTreatment:
          'Uproot and destroy severely mottled plants (roguing) and never take stem cuttings from symptomatic stools. Replant with clean, certified planting stakes, control sap-sucking insect vectors, and keep weeds cleared around field edges.',
    ),
    'CassavaMosaic': DiseaseInfo(
      id: 'CassavaMosaic',
      cropId: 'cassava',
      nameEn: 'Cassava Mosaic Disease',
      nameTl: 'Mosaic ng Kamoteng Kahoy (Cassava Mosaic)',
      filterLabel: 'Cassava Mosaic',
      pathogen: 'Cassava mosaic begomovirus',
      defaultTreatment:
          'Uproot and destroy infected plants (roguing) since viral infections have no chemical cure. Plant virus-free, resistant stem cuttings. Control whitefly vectors with yellow sticky traps or approved insecticides and avoid moving cuttings from affected plots.',
    ),
    'CassavaHealthy': DiseaseInfo(
      id: 'CassavaHealthy',
      cropId: 'cassava',
      nameEn: 'Healthy Cassava Leaf',
      nameTl: 'Malusog na Dahon ng Kamoteng Kahoy (Healthy)',
      filterLabel: 'Healthy (Cassava)',
      pathogen: 'No pathogen detected',
      defaultTreatment:
          'No disease treatment is needed. Continue selecting clean stakes from healthy plants, monitor weekly for whiteflies and mites, and maintain weed-free ridges with good drainage.',
      isHealthy: true,
    ),

    // ── Mango (Unified TFLite: MangoLeafBD) ──
    'Anthracnose': DiseaseInfo(
      id: 'Anthracnose',
      cropId: 'mango',
      nameEn: 'Mango Anthracnose',
      nameTl: 'Antraknos ng Mangga (Anthracnose)',
      filterLabel: 'Anthracnose',
      pathogen: 'Colletotrichum gloeosporioides',
      defaultTreatment:
          'Prune dense canopy to improve airflow and sunlight penetration. Apply protectant fungicides (mancozeb, copper oxychloride, or azoxystrobin) from flush and flower induction through fruit set. Remove fallen infected leaves and fruit, and avoid overhead irrigation.',
    ),
    'MangoBacterialCanker': DiseaseInfo(
      id: 'MangoBacterialCanker',
      cropId: 'mango',
      nameEn: 'Mango Bacterial Canker',
      nameTl: 'Kanser na Bakterya ng Mangga (Bacterial Canker)',
      filterLabel: 'Bacterial Canker',
      pathogen: 'Xanthomonas citri pv. mangiferaeindicae',
      defaultTreatment:
          'Prune and burn infected twigs and leaves during dry weather and disinfect pruning shears between cuts. Apply copper hydroxide or copper oxychloride sprays before rainy periods, and establish windbreaks to reduce leaf wounding.',
    ),
    'MangoCuttingWeevil': DiseaseInfo(
      id: 'MangoCuttingWeevil',
      cropId: 'mango',
      nameEn: 'Mango Leaf Cutting Weevil',
      nameTl: 'Bukbok na Pumuputol ng Dahon ng Mangga (Cutting Weevil)',
      filterLabel: 'Cutting Weevil',
      pathogen: 'Deporaus marginatus (insect pest)',
      defaultTreatment:
          'Collect and destroy freshly severed young leaves on the orchard floor before larvae pupate in the soil. During new leaf flush, apply an approved contact insecticide (such as lambda-cyhalothrin or carbaryl) or neem-based spray targeting adult weevils.',
    ),
    'MangoDieBack': DiseaseInfo(
      id: 'MangoDieBack',
      cropId: 'mango',
      nameEn: 'Mango Die Back',
      nameTl: 'Pagkatuyo ng Sanga ng Mangga (Die Back)',
      filterLabel: 'Mango Die Back',
      pathogen: 'Lasiodiplodia theobromae',
      defaultTreatment:
          'Prune affected branches 10–15 cm below visible brown wood discoloration and burn the prunings. Seal cut surfaces with copper oxychloride paste, apply systemic fungicide (thiophanate-methyl or carbendazim) if widespread, and prevent drought stress.',
    ),
    'MangoGallMidge': DiseaseInfo(
      id: 'MangoGallMidge',
      cropId: 'mango',
      nameEn: 'Mango Leaf Gall Midge',
      nameTl: 'Bukol sa Dahon ng Mangga (Gall Midge)',
      filterLabel: 'Gall Midge',
      pathogen: 'Procontarinia matteiana (insect pest)',
      defaultTreatment:
          'Prune heavily galled shoots and rake fallen leaves to reduce overwintering larvae. Time neem oil or approved systemic insecticide sprays right as new tender flushes emerge, and avoid excessive nitrogen that prolongs soft flush stages.',
    ),
    'MangoPowderyMildew': DiseaseInfo(
      id: 'MangoPowderyMildew',
      cropId: 'mango',
      nameEn: 'Mango Powdery Mildew',
      nameTl: 'Amag na Pulbos ng Mangga (Powdery Mildew)',
      filterLabel: 'Powdery Mildew',
      pathogen: 'Oidium mangiferae',
      defaultTreatment:
          'Apply wettable sulfur, potassium bicarbonate, or triazole fungicides (hexaconazole or myclobutanil) at first white powdery patches on young leaves or panicles. Prune overcrowded branches for sunlight and airflow, and avoid spraying sulfur during peak midday heat.',
    ),
    'MangoSootyMould': DiseaseInfo(
      id: 'MangoSootyMould',
      cropId: 'mango',
      nameEn: 'Mango Sooty Mould',
      nameTl: 'Itim na Amag ng Mangga (Sooty Mould)',
      filterLabel: 'Sooty Mould',
      pathogen: 'Capnodium / Meliola spp. (secondary to sap-sucking insects)',
      defaultTreatment:
          'Control the honeydew-producing insects first (mango hoppers, mealybugs, and scale insects) using horticultural oil, neem oil, or approved insecticides. Wash off black fungal crusts with mild soap or starch spray and prune canopy for better sunlight.',
    ),
    'MangoHealthy': DiseaseInfo(
      id: 'MangoHealthy',
      cropId: 'mango',
      nameEn: 'Healthy Mango Leaf',
      nameTl: 'Malusog na Dahon ng Mangga (Healthy)',
      filterLabel: 'Healthy (Mango)',
      pathogen: 'No pathogen detected',
      defaultTreatment:
          'No disease treatment is needed. Maintain annual post-harvest canopy pruning, orchard floor sanitation, balanced fertilization, and weekly scouting during new flush and flowering stages.',
      isHealthy: true,
    ),

    // ── Tomato (Unified TFLite: 10 classes) ──
    'TomatoBacterialSpot': DiseaseInfo(
      id: 'TomatoBacterialSpot',
      cropId: 'tomato',
      nameEn: 'Tomato Bacterial Spot',
      nameTl: 'Batik Bakterya ng Kamatis (Bacterial Spot)',
      filterLabel: 'Bacterial Spot',
      pathogen: 'Xanthomonas perforans / X. vesicatoria',
      defaultTreatment:
          'Remove lower infected leaves and avoid overhead watering or handling wet foliage. Apply fixed copper bactericide mixed with mancozeb on a 7-day protectant schedule, use certified disease-free seed, and rotate away from solanaceous crops for 2–3 years.',
    ),
    'EarlyBlight': DiseaseInfo(
      id: 'EarlyBlight',
      cropId: 'tomato',
      nameEn: 'Tomato Early Blight',
      nameTl: 'Maagang Tizon ng Kamatis (Early Blight)',
      filterLabel: 'Early Blight',
      pathogen: 'Alternaria solani',
      defaultTreatment:
          'Prune lower infected leaves and mulch the soil to prevent splash. Apply chlorothalonil, mancozeb, or copper fungicides every 7–10 days. Water at the base rather than overhead, and rotate away from solanaceous crops.',
    ),
    'TomatoLateBlight': DiseaseInfo(
      id: 'TomatoLateBlight',
      cropId: 'tomato',
      nameEn: 'Tomato Late Blight',
      nameTl: 'Huling Tizon ng Kamatis (Late Blight)',
      filterLabel: 'Late Blight',
      pathogen: 'Phytophthora infestans',
      defaultTreatment:
          'Act immediately: remove and bag heavily blighted foliage or whole plants so spores do not spread. Spray oomycete-targeted fungicides (mancozeb, chlorothalonil, cymoxanil, or metalaxyl-M mixtures) before rain, stake plants for airflow, and avoid wet foliage overnight.',
    ),
    'TomatoLeafMold': DiseaseInfo(
      id: 'TomatoLeafMold',
      cropId: 'tomato',
      nameEn: 'Tomato Leaf Mold',
      nameTl: 'Amag sa Dahon ng Kamatis (Leaf Mold)',
      filterLabel: 'Leaf Mold',
      pathogen: 'Passalora fulva (Fulvia fulva)',
      defaultTreatment:
          'Reduce canopy humidity by pruning lower suckers, widening spacing, and venting greenhouses or tunnels. Water at soil level in the morning and apply chlorothalonil, mancozeb, or copper fungicide if olive-green mold spreads upward.',
    ),
    'TomatoSeptoriaLeafSpot': DiseaseInfo(
      id: 'TomatoSeptoriaLeafSpot',
      cropId: 'tomato',
      nameEn: 'Tomato Septoria Leaf Spot',
      nameTl: 'Batik Septoria ng Kamatis (Septoria Leaf Spot)',
      filterLabel: 'Septoria Spot',
      pathogen: 'Septoria lycopersici',
      defaultTreatment:
          'Strip infected bottom leaves cleanly, mulch beds to block soil splash, and stake plants off the ground. Apply protectant fungicides (chlorothalonil, mancozeb, or copper) every 7–10 days during rainy weather and remove all crop debris after harvest.',
    ),
    'TomatoSpiderMites': DiseaseInfo(
      id: 'TomatoSpiderMites',
      cropId: 'tomato',
      nameEn: 'Two-Spotted Spider Mites',
      nameTl: 'Kuto / Pulang Gagamba sa Kamatis (Spider Mites)',
      filterLabel: 'Spider Mites',
      pathogen: 'Tetranychus urticae (mite pest)',
      defaultTreatment:
          'Wash leaf undersides thoroughly with a firm water spray and apply insecticidal soap, neem oil, or wettable sulfur targeting undersides of leaves. For heavy webbing outbreaks, use an approved miticide (abamectin or spiromesifen) and avoid drought stress.',
    ),
    'TomatoTargetSpot': DiseaseInfo(
      id: 'TomatoTargetSpot',
      cropId: 'tomato',
      nameEn: 'Tomato Target Spot',
      nameTl: 'Batik na Target ng Kamatis (Target Spot)',
      filterLabel: 'Target Spot',
      pathogen: 'Corynespora cassiicola',
      defaultTreatment:
          'Prune dense lower foliage to accelerate leaf drying and avoid overhead irrigation. Apply protectant or systemic fungicides (chlorothalonil, mancozeb, or azoxystrobin) on a 7–10 day rotation, and clear plant debris after harvest.',
    ),
    'TomatoMosaicVirus': DiseaseInfo(
      id: 'TomatoMosaicVirus',
      cropId: 'tomato',
      nameEn: 'Tomato Mosaic Virus',
      nameTl: 'Mosaic Virus ng Kamatis (ToMV)',
      filterLabel: 'Tomato Mosaic',
      pathogen: 'Tomato mosaic tobamovirus (ToMV)',
      defaultTreatment:
          'No chemical cure exists. Rogue and destroy infected plants immediately, wash hands and pruning tools with soap or 10% skim milk / bleach solution (avoid tobacco handling before touching plants), and plant ToMV-resistant tomato varieties next season.',
    ),
    'TomatoYellowLeafCurl': DiseaseInfo(
      id: 'TomatoYellowLeafCurl',
      cropId: 'tomato',
      nameEn: 'Tomato Yellow Leaf Curl Virus',
      nameTl: 'Kulot na Dilaw na Dahon ng Kamatis (TYLCV)',
      filterLabel: 'Yellow Leaf Curl',
      pathogen: 'Tomato yellow leaf curl begomovirus (TYLCV)',
      defaultTreatment:
          'No chemical cure exists once infected. Rogue young symptomatic plants early, suppress silverleaf whiteflies (Bemisia tabaci) with yellow sticky traps, insect-proof seedling nets, and approved insecticides, and choose TYLCV-tolerant hybrids.',
    ),
    'TomatoHealthy': DiseaseInfo(
      id: 'TomatoHealthy',
      cropId: 'tomato',
      nameEn: 'Healthy Tomato Leaf',
      nameTl: 'Malusog na Dahon ng Kamatis (Healthy)',
      filterLabel: 'Healthy (Tomato)',
      pathogen: 'No pathogen detected',
      defaultTreatment:
          'No disease treatment is needed. Keep plants trellised with good airflow, water at the soil base in the morning, mulch to limit soil splash, and scout leaf undersides weekly.',
      isHealthy: true,
    ),

    // ── Sweet Potato (Beta module) ──
    'SweetPotatoScab': DiseaseInfo(
      id: 'SweetPotatoScab',
      cropId: 'sweetpotato',
      nameEn: 'Sweet Potato Scab',
      nameTl: 'Langib ng Kamote (Scab)',
      filterLabel: 'Sweet Potato Scab',
      pathogen: 'Elsinoë batatas',
      defaultTreatment:
          'Use clean, scab-free vine cuttings from certified nurseries. Remove heavily infected vines. Apply copper-based or mancozeb fungicides during prolonged wet periods, and rotate with non-host crops for 2–3 seasons.',
    ),
  };

  /// Exact lookup from unified 35-class labels (`<crop_id>__<disease>`) to canonical DiseaseInfo IDs.
  /// Prevents collisions across shared names like `healthy` or `bacterial_blight`.
  static const Map<String, String> _unifiedLabelToCanonicalId = {
    // Banana (4)
    'banana__cordana': 'BananaCordana',
    'banana__healthy': 'BananaHealthy',
    'banana__pestalotiopsis': 'BananaPestalotiopsis',
    'banana__sigatoka': 'BlackSigatoka',
    // Cassava (5)
    'cassava__bacterial_blight': 'CassavaBacterialBlight',
    'cassava__brown_streak_disease': 'CassavaBrownStreak',
    'cassava__green_mottle': 'CassavaGreenMottle',
    'cassava__healthy': 'CassavaHealthy',
    'cassava__mosaic_disease': 'CassavaMosaic',
    // Corn (4)
    'corn__blight': 'Blight',
    'corn__common_rust': 'Common_Rust',
    'corn__gray_leaf_spot': 'Gray_Leaf_Spot',
    'corn__healthy': 'Healthy',
    // Mango (8)
    'mango__anthracnose': 'Anthracnose',
    'mango__bacterial_canker': 'MangoBacterialCanker',
    'mango__cutting_weevil': 'MangoCuttingWeevil',
    'mango__die_back': 'MangoDieBack',
    'mango__gall_midge': 'MangoGallMidge',
    'mango__healthy': 'MangoHealthy',
    'mango__powdery_mildew': 'MangoPowderyMildew',
    'mango__sooty_mould': 'MangoSootyMould',
    // Rice (4 + legacy leafsmut)
    'rice__bacterialblight': 'Bacterialblight',
    'rice__blast': 'RiceBlast',
    'rice__brownspot': 'Brownspot',
    'rice__tungro': 'RiceTungro',
    'rice__leafsmut': 'Leafsmut',
    // Tomato (10)
    'tomato__bacterial_spot': 'TomatoBacterialSpot',
    'tomato__early_blight': 'EarlyBlight',
    'tomato__healthy': 'TomatoHealthy',
    'tomato__late_blight': 'TomatoLateBlight',
    'tomato__leaf_mold': 'TomatoLeafMold',
    'tomato__septoria_leaf_spot': 'TomatoSeptoriaLeafSpot',
    'tomato__spider_mites_two_spotted_spider_mite': 'TomatoSpiderMites',
    'tomato__target_spot': 'TomatoTargetSpot',
    'tomato__tomato_mosaic_virus': 'TomatoMosaicVirus',
    'tomato__tomato_yellow_leaf_curl_virus': 'TomatoYellowLeafCurl',
    // Sweet Potato (future unified hook)
    'sweetpotato__scab': 'SweetPotatoScab',
  };

  /// Backward-compatible label aliases for records saved before unified/corn TFLite labels.
  static const Map<String, String> _legacyAliases = {
    'northerncornleafblight': 'Blight',
    'commonrust': 'Common_Rust',
    'grayleafspot': 'Gray_Leaf_Spot',
    'healthy': 'Healthy',
    'sigatoka': 'BlackSigatoka',
    'cordana': 'BananaCordana',
    'pestalotiopsis': 'BananaPestalotiopsis',
    'blast': 'RiceBlast',
    'tungro': 'RiceTungro',
  };

  /// Resolves a unified label (`crop__disease`) to `(cropId, canonicalDiseaseId)`.
  static (String, String)? resolveUnifiedLabel(String rawLabel) {
    final lower = rawLabel.trim().toLowerCase();
    final directId = _unifiedLabelToCanonicalId[lower];
    if (directId != null) {
      final info = diseases[directId];
      if (info != null) return (info.cropId, info.id);
    }

    final sep = lower.indexOf('__');
    if (sep > 0 && sep + 2 < lower.length) {
      final cropId = lower.substring(0, sep);
      final suffix = lower.substring(sep + 2);
      // Match crop-scoped healthy class if present
      if (suffix == 'healthy') {
        for (final entry in diseases.entries) {
          if (entry.value.cropId == cropId && entry.value.isHealthy) {
            return (cropId, entry.key);
          }
        }
      }
      final compactSuffix = suffix.replaceAll(RegExp(r'[\s_-]+'), '');
      for (final entry in diseases.entries) {
        if (entry.value.cropId != cropId) continue;
        final keyCompact =
            entry.key.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
        if (keyCompact == compactSuffix ||
            keyCompact.endsWith(compactSuffix)) {
          return (cropId, entry.key);
        }
      }
      return (cropId, suffix);
    }
    return null;
  }

  /// Bundled offline sample photos available inside the Camera gallery sheet.
  static const List<SampleGalleryItem> offlineSamples = [
    SampleGalleryItem(
      assetPath: 'assets/samples/brownspot_sample.jpg',
      cropId: 'rice',
      labelEn: 'Rice · Brown Spot',
      labelTl: 'Palay · Batik',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/blight_sample.jpg',
      cropId: 'rice',
      labelEn: 'Rice · Leaf Blight',
      labelTl: 'Palay · Kuping',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/leafsmut_sample.jpg',
      cropId: 'rice',
      labelEn: 'Rice · Leaf Smut',
      labelTl: 'Palay · Paltak',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/corn_blight_sample.jpg',
      cropId: 'corn',
      labelEn: 'Corn · Blight',
      labelTl: 'Mais · Tizon',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/corn_rust_sample.jpg',
      cropId: 'corn',
      labelEn: 'Corn · Rust',
      labelTl: 'Mais · Kalawang',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/corn_gray_leaf_spot_sample.png',
      cropId: 'corn',
      labelEn: 'Corn · Gray Spot',
      labelTl: 'Mais · Abuhing Batik',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/banana_sigatoka_sample.jpg',
      cropId: 'banana',
      labelEn: 'Banana · Sigatoka',
      labelTl: 'Saging · Sigatoka',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/banana_cordana_sample.jpg',
      cropId: 'banana',
      labelEn: 'Banana · Cordana',
      labelTl: 'Saging · Cordana',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/tomato_early_blight_sample.jpg',
      cropId: 'tomato',
      labelEn: 'Tomato · Early Blight',
      labelTl: 'Kamatis · Early Blight',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/tomato_late_blight_sample.jpg',
      cropId: 'tomato',
      labelEn: 'Tomato · Late Blight',
      labelTl: 'Kamatis · Late Blight',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/tomato_healthy_sample.jpg',
      cropId: 'tomato',
      labelEn: 'Tomato · Healthy',
      labelTl: 'Kamatis · Malusog',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/mango_powdery_mildew_sample.jpg',
      cropId: 'mango',
      labelEn: 'Mango · Mildew',
      labelTl: 'Mangga · Amag',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/mango_healthy_sample.jpg',
      cropId: 'mango',
      labelEn: 'Mango · Healthy',
      labelTl: 'Mangga · Malusog',
    ),
    SampleGalleryItem(
      assetPath: 'assets/samples/cassava_healthy_sample.jpg',
      cropId: 'cassava',
      labelEn: 'Cassava · Healthy',
      labelTl: 'Kamoteng Kahoy · Malusog',
    ),
  ];

  static CropModule cropById(String? id) {
    if (id == null || id.isEmpty) return crops.first;
    final normalized = id.toLowerCase().trim();
    for (final crop in crops) {
      if (crop.id == normalized) return crop;
    }
    return crops.first;
  }

  static DiseaseInfo? diseaseById(String? rawClass) {
    if (rawClass == null) return null;
    if (diseases.containsKey(rawClass)) return diseases[rawClass];
    final lower = rawClass.toLowerCase().trim();
    final unifiedDirect = _unifiedLabelToCanonicalId[lower];
    if (unifiedDirect != null && diseases.containsKey(unifiedDirect)) {
      return diseases[unifiedDirect];
    }
    final compact = lower.replaceAll(RegExp(r'[\s_-]+'), '');
    final aliasTarget = _legacyAliases[compact];
    if (aliasTarget != null && diseases.containsKey(aliasTarget)) {
      return diseases[aliasTarget];
    }
    for (final entry in diseases.entries) {
      if (entry.key.toLowerCase() == lower ||
          entry.value.nameEn.toLowerCase() == lower ||
          entry.value.filterLabel.toLowerCase() == lower) {
        return entry.value;
      }
    }
    return null;
  }

  static bool isHealthyClass(String? rawClass) {
    return diseaseById(rawClass)?.isHealthy ?? false;
  }

  static CropModule cropForRecord({String? cropType, String? diseaseClass}) {
    final disease = diseaseById(diseaseClass);
    if (cropType != null && cropType.isNotEmpty) {
      final explicitCrop = cropById(cropType);
      // Respect explicit cropType when disease is generic 'Healthy'.
      if (disease?.id == 'Healthy' ||
          (disease == null && isHealthyClass(diseaseClass))) {
        return explicitCrop;
      }
    }
    if (disease != null) return cropById(disease.cropId);
    return cropById(cropType);
  }

  static List<DiseaseInfo> diseasesForCrop(String cropId) {
    if (cropId == 'All' || cropId == 'all') {
      return diseases.values.toList();
    }
    final crop = cropById(cropId);
    return crop.diseaseIds
        .map((id) => diseases[id])
        .whereType<DiseaseInfo>()
        .toList();
  }
}
