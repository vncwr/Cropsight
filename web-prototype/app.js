/* ========================================
   CropSight Web Prototype — Application Logic
   ======================================== */

// ===== HARDCODED DATA =====
const DISEASES = {
  Bacterialblight: {
    key: "Bacterialblight",
    name: "Bacterial Leaf Blight",
    scientific: "Xanthomonas oryzae pv. oryzae",
    sampleImage: "assets/samples/blight_sample.jpg",
    description: "Bacterial disease caused by Xanthomonas oryzae pv. oryzae. Appears as water-soaked to yellowish stripes on leaf blades, starting from leaf tips and margins. Leaves may turn grayish-white and wilt in severe cases.",
    treatment: "No effective chemical cure once infected. Use resistant varieties (e.g., IR64, NSIC Rc222). Avoid excessive nitrogen fertilization which increases susceptibility. Ensure proper field drainage. Remove and destroy infected crop residues. Use balanced fertilization with potassium to strengthen plant resistance.",
    emoji: "🦠",
    thumbClass: "blight",
    color: "#EF5350"
  },
  Brownspot: {
    key: "Brownspot",
    name: "Brown Spot",
    scientific: "Bipolaris oryzae (Cochliobolus miyabeanus)",
    sampleImage: "assets/samples/brownspot_sample.jpg",
    description: "Fungal disease caused by Bipolaris oryzae (Cochliobolus miyabeanus). Characterized by oval to circular brown lesions with gray or whitish centers on leaves. Often indicates nutrient-deficient or stressed plants.",
    treatment: "Apply fungicides containing mancozeb, iprodione, or propiconazole at early symptom onset. Address underlying soil nutrient deficiencies, particularly potassium and silicon. Use certified disease-free seeds. Improve soil fertility with balanced NPK fertilization. Ensure proper spacing for air circulation.",
    emoji: "🍂",
    thumbClass: "brownspot",
    color: "#FFA726"
  },
  Leafsmut: {
    key: "Leafsmut",
    name: "Leaf Smut",
    scientific: "Entyloma oryzae",
    sampleImage: "assets/samples/leafsmut_sample.jpg",
    description: "Fungal disease caused by Entyloma oryzae. Appears as small, angular, slightly raised dark brown to black spots on leaves. Individual spots may be inconspicuous, but heavy infection gives leaves a dusty or sooty appearance.",
    treatment: "Apply fungicides containing propiconazole or azoxystrobin if infection is severe. Typically a minor disease that rarely causes significant yield loss. Maintain balanced fertilization. Remove infected plant debris after harvest. Use resistant varieties where available.",
    emoji: "🍄",
    thumbClass: "leafsmut",
    color: "#AB47BC"
  }
};

const SEVERITY_COLORS = {
  Mild: "#66BB6A",
  Moderate: "#FFA726",
  Severe: "#EF5350",
  Critical: "#C62828"
};

// Hardcoded diagnosis records matching Hive local storage
const RECORDS = [
  {
    id: "a1b2c3d4",
    timestamp: new Date(2026, 10, 3, 14, 34),
    diseaseClass: "Bacterialblight",
    confidence: 0.87,
    severity: "Moderate",
    riskScore: 62,
    imagePath: "assets/samples/blight_sample.jpg",
    spreadRisk: "Gradual spread expected over 1-2 weeks",
    lat: 14.5995,
    lon: 120.9842,
    weatherStatus: "synced",
    summaryStatus: "synced",
    summaryText: "Action plan for Bacterial Leaf Blight: Inspect nearby crops within 200m radius for early signs of infection, reduce standing water in paddies to lower humidity at canopy level, and avoid any nitrogen top-dressing until disease pressure subsides.",
    forensicNarrative: "The detection of Bacterial Leaf Blight at this location correlates with elevated humidity (78%) and temperatures within the pathogen's optimal virulence range (25-35°C). Wind trajectory from the SSW at 3.2 m/s suggests potential inoculum dispersal from neighboring fields. The moderate severity assessment indicates the infection is at a manageable stage, but immediate intervention is recommended to prevent escalation to critical levels within 48-72 hours.",
    weatherData: { temp: 32, humidity: 78, wind_speed: 3.2, wind_deg: 200, condition: "Partly Cloudy", clouds: 45, pressure: 1010 }
  },
  {
    id: "e5f6g7h8",
    timestamp: new Date(2026, 10, 3, 10, 12),
    diseaseClass: "Brownspot",
    confidence: 0.92,
    severity: "Severe",
    riskScore: 74,
    imagePath: "assets/samples/brownspot_sample.jpg",
    spreadRisk: "Rapid spread likely within 48-72 hours if untreated",
    lat: 14.6012,
    lon: 120.9856,
    weatherStatus: "synced",
    summaryStatus: "synced",
    summaryText: "Severe Brown Spot detected: Apply mancozeb-based fungicide immediately. Check soil nutrient levels — potassium and silicon deficiency often exacerbates this condition.",
    forensicNarrative: "Brown Spot presence at severe levels strongly suggests underlying nutrient stress, particularly potassium deficiency. The high humidity (82%) and recent rainfall have created ideal conditions for Bipolaris oryzae sporulation and rapid infection spread.",
    weatherData: { temp: 30, humidity: 82, wind_speed: 4.5, wind_deg: 180, condition: "Overcast", clouds: 75, pressure: 1008 }
  },
  {
    id: "i9j0k1l2",
    timestamp: new Date(2026, 10, 2, 16, 45),
    diseaseClass: "Leafsmut",
    confidence: 0.78,
    severity: "Mild",
    riskScore: 35,
    imagePath: "assets/samples/leafsmut_sample.jpg",
    spreadRisk: "Limited spread risk under current conditions",
    lat: 14.5978,
    lon: 120.9830,
    weatherStatus: "synced",
    summaryStatus: "synced",
    summaryText: "Leaf Smut detected at mild levels. Monitor but no immediate action required. Maintain balanced fertilization schedule.",
    forensicNarrative: "Leaf Smut detection at mild severity is consistent with typical low-level field infection. Entyloma oryzae spore dispersal is limited under current wind conditions. This disease rarely causes significant yield loss and monitoring is the recommended approach.",
    weatherData: { temp: 31, humidity: 72, wind_speed: 2.1, wind_deg: 150, condition: "Sunny", clouds: 20, pressure: 1012 }
  },
  {
    id: "m3n4o5p6",
    timestamp: new Date(2026, 10, 2, 9, 20),
    diseaseClass: "Bacterialblight",
    confidence: 0.95,
    severity: "Critical",
    riskScore: 88,
    imagePath: "assets/samples/blight_sample.jpg",
    spreadRisk: "Rapid spread likely within 48-72 hours if untreated",
    lat: 14.6001,
    lon: 120.9810,
    weatherStatus: "synced",
    summaryStatus: "synced",
    summaryText: "CRITICAL: Bacterial Leaf Blight at high confidence. Isolate affected area immediately. Consider removing severely infected plants. Contact agricultural extension office.",
    forensicNarrative: "Critical-level Bacterial Leaf Blight infection detected with 95% confidence. The combination of high humidity (85%), optimal temperature for Xanthomonas oryzae proliferation, and strong wind vectors create an extremely high-risk scenario for rapid field-wide transmission. Immediate quarantine and intervention are essential.",
    weatherData: { temp: 33, humidity: 85, wind_speed: 5.8, wind_deg: 220, condition: "Humid", clouds: 60, pressure: 1006 }
  },
  {
    id: "q7r8s9t0",
    timestamp: new Date(2026, 10, 1, 14, 10),
    diseaseClass: "Brownspot",
    confidence: 0.81,
    severity: "Moderate",
    riskScore: 55,
    imagePath: "assets/samples/brownspot_sample.jpg",
    spreadRisk: "Gradual spread expected over 1-2 weeks",
    lat: 14.5990,
    lon: 120.9850,
    weatherStatus: "synced",
    summaryStatus: "synced",
    summaryText: "Brown Spot at moderate severity. Apply fungicide and address soil nutrition. Consider foliar potassium application.",
    forensicNarrative: "Moderate Brown Spot infection aligns with nutrient-stressed conditions in this field section. Soil amendment with potassium and silicon is recommended alongside fungicide application.",
    weatherData: { temp: 29, humidity: 75, wind_speed: 3.0, wind_deg: 170, condition: "Partly Cloudy", clouds: 35, pressure: 1011 }
  },
  {
    id: "u1v2w3x4",
    timestamp: new Date(2026, 10, 1, 8, 30),
    diseaseClass: "Bacterialblight",
    confidence: 0.73,
    severity: "Moderate",
    riskScore: 58,
    imagePath: "assets/samples/blight_sample.jpg",
    spreadRisk: "Gradual spread expected over 1-2 weeks",
    lat: 14.5985,
    lon: 120.9820,
    weatherStatus: "synced",
    summaryStatus: "pending",
    summaryText: null,
    forensicNarrative: null,
    weatherData: { temp: 28, humidity: 80, wind_speed: 2.5, wind_deg: 190, condition: "Morning Haze", clouds: 50, pressure: 1009 }
  },
  {
    id: "y5z6a7b8",
    timestamp: new Date(2026, 9, 31, 15, 22),
    diseaseClass: "Brownspot",
    confidence: 0.89,
    severity: "Moderate",
    riskScore: 52,
    imagePath: "assets/samples/brownspot_sample.jpg",
    spreadRisk: "Gradual spread expected over 1-2 weeks",
    lat: 14.6008,
    lon: 120.9838,
    weatherStatus: "synced",
    summaryStatus: "synced",
    summaryText: "Brown Spot confirmed. Balanced NPK fertilization and proper plant spacing should help reduce further infection.",
    forensicNarrative: "Consistent Brown Spot patterns in this area suggest systemic soil nutrient issues. Comprehensive soil testing recommended.",
    weatherData: { temp: 30, humidity: 76, wind_speed: 3.5, wind_deg: 165, condition: "Partly Cloudy", clouds: 40, pressure: 1010 }
  },
  {
    id: "c9d0e1f2",
    timestamp: new Date(2026, 9, 30, 11, 15),
    diseaseClass: "Leafsmut",
    confidence: 0.84,
    severity: "Mild",
    riskScore: 32,
    imagePath: "assets/samples/leafsmut_sample.jpg",
    spreadRisk: "Limited spread risk under current conditions",
    lat: 14.5972,
    lon: 120.9845,
    weatherStatus: "synced",
    summaryStatus: "synced",
    summaryText: "Mild Leaf Smut — no immediate treatment needed. Continue monitoring weekly.",
    forensicNarrative: "Low-level Leaf Smut presence is expected in tropical rice cultivation environments. Current conditions do not favor aggressive spread.",
    weatherData: { temp: 31, humidity: 70, wind_speed: 2.0, wind_deg: 140, condition: "Clear", clouds: 15, pressure: 1013 }
  }
];

// Localization Dictionary (Matching LanguageProvider)
const TRANSLATIONS = {
  en: {
    app_title: "CropSight",
    new_diagnosis: "New Diagnosis",
    view_history: "View History",
    dashboard: "Dashboard",
    settings: "Settings",
    diagnosis_results: "Diagnosis Results",
    disease_bacterial: "Bacterial Leaf Blight",
    disease_brownspot: "Brown Spot",
    disease_leafsmut: "Leaf Smut",
    treatment: "Treatment Recommendations",
    ai_advice: "AI Field Advice",
    chat_title: "CropSight Field Agronomist"
  },
  tl: {
    app_title: "CropSight",
    new_diagnosis: "Bagong Pagsusuri",
    view_history: "Tingnan ang Kasaysayan",
    dashboard: "Dashboard",
    settings: "Mga Setting",
    diagnosis_results: "Resulta ng Pagsusuri",
    disease_bacterial: "Kuping / Hawang Bakterya (Bacterial Blight)",
    disease_brownspot: "Batik Kayumanggi (Brown Spot)",
    disease_leafsmut: "Paltak / Ulikba (Leaf Smut)",
    treatment: "Inirerekomendang Lunas",
    ai_advice: "Payo ng AI Agronomist",
    chat_title: "CropSight Agronomist sa Bukid"
  }
};

// AI Chat responses
const AI_RESPONSES = {
  "What are the best resistant varieties?": "For Bacterial Leaf Blight resistance, I recommend:\n\n• <strong>IR64</strong> — widely adapted, moderate resistance\n• <strong>NSIC Rc222</strong> — excellent field resistance, high yield potential\n• <strong>NSIC Rc160</strong> — strong BLB resistance gene Xa21\n• <strong>PSB Rc82</strong> — good resistance with stress tolerance\n\nConsult your local DA-PhilRice station for varieties best suited to your region.",
  "How to prevent spreading?": "To prevent BLB from spreading:\n\n1. <strong>Isolate affected areas</strong> — avoid walking through infected plots then healthy ones\n2. <strong>Drain standing water</strong> — bacteria spread rapidly through irrigation water\n3. <strong>Sanitize tools</strong> — clean cutting tools between fields\n4. <strong>Reduce nitrogen</strong> — excess N makes plants more susceptible\n5. <strong>Remove infected debris</strong> — burn or bury after harvest\n\nMost critically, avoid overhead irrigation which splashes bacteria to new plants.",
  "Organic treatment options?": "While there's no organic cure for BLB, these practices help manage it:\n\n• <strong>Neem oil spray</strong> — may reduce secondary infections\n• <strong>Trichoderma harzianum</strong> — beneficial fungus that strengthens plant immunity\n• <strong>Compost tea foliar spray</strong> — boosts microbial diversity on leaf surfaces\n• <strong>Silica amendments</strong> — strengthens cell walls against pathogen entry\n• <strong>Balanced organic fertilization</strong> — avoid excess nitrogen from manure\n\nPrevention through resistant varieties remains the most effective organic strategy.",
  "default": "Based on my analysis of this diagnosis, I'd recommend focusing on integrated pest management (IPM) practices. The current environmental conditions — temperature of 32°C with 78% humidity — are conducive to disease spread.\n\nKey immediate actions:\n1. Inspect all crops within a 200m radius\n2. Improve field drainage to reduce canopy humidity\n3. Consult your local agricultural extension officer for approved treatment options specific to your region\n\nWould you like more specific guidance on any of these steps?"
};

// ===== STATE =====
let currentScreen = 'home';
let currentRecord = null;
let currentLanguage = 'en';
let flashOn = false;
let activeFilter = 'all';
let selectedCameraDisease = 'Bacterialblight';
let customUploadedImage = null;
let heatmapActive = false;

// ===== NAVIGATION =====
function navigateTo(screen, data) {
  document.querySelectorAll('.screen').forEach(s => s.classList.remove('active'));
  
  const target = document.getElementById(`screen-${screen}`);
  if (target) {
    target.classList.add('active');
    target.scrollTop = 0;
  }
  
  currentScreen = screen;
  
  // Update bottom nav active indicator
  document.querySelectorAll('.nav-item').forEach(n => {
    n.classList.remove('active');
    if (n.getAttribute('onclick')?.includes(`'${screen}'`)) {
      n.classList.add('active');
    }
  });
  
  if (screen === 'home') {
    document.querySelector('.nav-item:first-child')?.classList.add('active');
  } else if (screen === 'history') {
    renderHistoryList();
  } else if (screen === 'record-detail' && data) {
    renderRecordDetail(data);
  } else if (screen === 'results' && data) {
    showResults(data);
  }
}

// ===== HOME SCREEN =====
function renderRecentList() {
  const container = document.getElementById('recent-list');
  const recent = RECORDS.slice(0, 4);
  
  container.innerHTML = recent.map(record => {
    const disease = DISEASES[record.diseaseClass];
    const confClass = record.confidence >= 0.85 ? 'high' : record.confidence >= 0.7 ? 'medium' : 'low';
    const timeStr = formatDate(record.timestamp);
    const imgSrc = record.imagePath || disease.sampleImage;
    
    return `
      <div class="record-card animate-in" onclick="navigateTo('record-detail', '${record.id}')">
        <div class="record-thumb ${disease.thumbClass}" style="overflow:hidden;padding:0">
          <img src="${imgSrc}" alt="${disease.name}" style="width:100%;height:100%;object-fit:cover;border-radius:8px;" onerror="this.outerHTML='${disease.emoji}'">
        </div>
        <div class="record-info">
          <div class="record-disease">${disease.name}</div>
          <div class="record-meta">${timeStr} · ${record.severity}</div>
        </div>
        <div class="record-confidence ${confClass}">${Math.round(record.confidence * 100)}%</div>
      </div>
    `;
  }).join('');
}

// ===== CAMERA SCREEN =====
function selectCameraSample(diseaseKey, btn) {
  selectedCameraDisease = diseaseKey;
  customUploadedImage = null;
  
  document.querySelectorAll('.sample-pill').forEach(p => p.classList.remove('active'));
  if (btn) btn.classList.add('active');
  
  const imgEl = document.getElementById('camera-sample-img');
  if (imgEl) {
    imgEl.src = DISEASES[diseaseKey].sampleImage;
  }
}

function cycleCameraSample() {
  const keys = Object.keys(DISEASES);
  const nextIdx = (keys.indexOf(selectedCameraDisease) + 1) % keys.length;
  const nextKey = keys[nextIdx];
  const pills = document.querySelectorAll('.sample-pill');
  selectCameraSample(nextKey, pills[nextIdx]);
  showToast(`Switched to ${DISEASES[nextKey].name} sample`);
}

function toggleFlash() {
  flashOn = !flashOn;
  document.getElementById('flash-icon').textContent = flashOn ? 'flash_on' : 'flash_off';
  showToast(flashOn ? 'Camera flash enabled' : 'Camera flash disabled');
}

function switchCamera() {
  cycleCameraSample();
}

function handleImageUpload(event) {
  const file = event.target.files[0];
  if (!file) return;
  
  const reader = new FileReader();
  reader.onload = function(e) {
    customUploadedImage = e.target.result;
    const imgEl = document.getElementById('camera-sample-img');
    if (imgEl) imgEl.src = customUploadedImage;
    showToast('Custom leaf photo selected');
    showProcessing();
  };
  reader.readAsDataURL(file);
}

function pickFromGallery() {
  document.getElementById('leaf-file-input').click();
}

function capturePhoto() {
  showProcessing();
}

function showProcessing() {
  const overlay = document.getElementById('processing-overlay');
  overlay.classList.add('active');
  
  // Reset steps
  document.querySelectorAll('.processing-steps .step').forEach(s => {
    s.className = 'step';
    s.querySelector('.material-icons-outlined').textContent = 'radio_button_unchecked';
  });
  document.getElementById('step-preprocess').className = 'step done';
  document.getElementById('step-preprocess').querySelector('.material-icons-outlined').textContent = 'check_circle';
  document.getElementById('step-inference').className = 'step active';
  document.getElementById('step-inference').querySelector('.material-icons-outlined').textContent = 'hourglass_top';
  
  // Step 2
  setTimeout(() => {
    document.getElementById('step-inference').className = 'step done';
    document.getElementById('step-inference').querySelector('.material-icons-outlined').textContent = 'check_circle';
    document.getElementById('step-severity').className = 'step active';
    document.getElementById('step-severity').querySelector('.material-icons-outlined').textContent = 'hourglass_top';
  }, 1000);
  
  // Step 3
  setTimeout(() => {
    document.getElementById('step-severity').className = 'step done';
    document.getElementById('step-severity').querySelector('.material-icons-outlined').textContent = 'check_circle';
    document.getElementById('step-evidence').className = 'step active';
    document.getElementById('step-evidence').querySelector('.material-icons-outlined').textContent = 'hourglass_top';
  }, 1800);
  
  // Step 4
  setTimeout(() => {
    document.getElementById('step-evidence').className = 'step done';
    document.getElementById('step-evidence').querySelector('.material-icons-outlined').textContent = 'check_circle';
  }, 2400);
  
  // Final transition to results
  setTimeout(() => {
    overlay.classList.remove('active');
    const diseaseKey = selectedCameraDisease || 'Bacterialblight';
    const randomConfidence = (0.82 + Math.random() * 0.14).toFixed(2);
    
    showResults({
      diseaseClass: diseaseKey,
      confidence: parseFloat(randomConfidence),
      imageSrc: customUploadedImage || DISEASES[diseaseKey].sampleImage
    });
  }, 2900);
}

// ===== RESULTS SCREEN =====
function showResults(data) {
  const disease = DISEASES[data.diseaseClass];
  const confidence = data.confidence || 0.87;
  const confPercent = Math.round(confidence * 100);
  const imageSrc = data.imageSrc || disease.sampleImage;
  
  // Reset heatmap
  heatmapActive = false;
  const heatmapOverlay = document.getElementById('result-heatmap-overlay');
  const heatmapBtn = document.getElementById('result-heatmap-btn');
  const heatmapLabel = document.getElementById('result-heatmap-label');
  const heatmapIcon = document.getElementById('result-heatmap-icon');
  const heatmapText = document.getElementById('result-heatmap-text');
  
  if (heatmapOverlay) heatmapOverlay.classList.remove('active');
  if (heatmapBtn) heatmapBtn.classList.remove('active');
  if (heatmapLabel) heatmapLabel.style.display = 'none';
  if (heatmapIcon) heatmapIcon.textContent = 'track_changes';
  if (heatmapText) heatmapText.textContent = 'AI Attention Heatmap';
  
  // Set leaf image
  const imgEl = document.getElementById('result-leaf-img');
  if (imgEl) imgEl.src = imageSrc;
  
  // Severity calculations
  let severity, severityPercent, riskScore;
  if (confidence >= 0.90) {
    severity = "Severe"; severityPercent = 78; riskScore = 74;
  } else if (confidence >= 0.80) {
    severity = "Moderate"; severityPercent = 55; riskScore = 60;
  } else {
    severity = "Mild"; severityPercent = 32; riskScore = 36;
  }
  
  // Set disease details
  document.getElementById('result-disease-name').textContent = disease.name;
  document.getElementById('result-disease-scientific').textContent = disease.scientific;
  document.getElementById('result-description').textContent = disease.description;
  document.getElementById('result-treatment').textContent = disease.treatment;
  
  // Confidence ring
  document.getElementById('confidence-path').setAttribute('stroke-dasharray', `${confPercent}, 100`);
  document.getElementById('confidence-text').textContent = `${confPercent}%`;
  
  // Severity
  document.getElementById('severity-fill').style.width = `${severityPercent}%`;
  const severityBadge = document.getElementById('result-severity-badge');
  severityBadge.textContent = severity;
  severityBadge.className = `result-badge ${severity.toLowerCase()}`;
  
  document.getElementById('severity-detail').textContent = 
    severity === "Severe" ? `Severe infection detected. High pathogen density observed. Immediate chemical/biological treatment required within 24-48 hours.` :
    severity === "Moderate" ? `Moderate infection detected. Approximately 15-30% of leaf area affected. Treatment recommended within 3-5 days.` :
    `Mild infection detected. Less than 15% of leaf area affected. Monitor field drainage and apply preventive measures.`;
  
  // Breakdown bars
  const allDiseases = Object.keys(DISEASES);
  const otherKeys = allDiseases.filter(d => d !== data.diseaseClass);
  const remainder = 1.0 - confidence;
  const p1 = (remainder * 0.7).toFixed(2);
  const p2 = Math.max(0.01, (remainder - parseFloat(p1))).toFixed(2);
  const confMap = {
    [data.diseaseClass]: confidence,
    [otherKeys[0]]: parseFloat(p1),
    [otherKeys[1]]: parseFloat(p2)
  };
  
  document.getElementById('confidence-bars').innerHTML = allDiseases.map(key => {
    const d = DISEASES[key];
    const conf = confMap[key] || 0.05;
    const pct = Math.round(conf * 100);
    return `
      <div class="conf-bar-row">
        <span class="conf-bar-label">${d.name}</span>
        <div class="conf-bar-track">
          <div class="conf-bar-fill" style="width:${pct}%;background:${d.color}"></div>
        </div>
        <span class="conf-bar-value">${pct}%</span>
      </div>
    `;
  }).join('');
  
  // Timestamp
  document.getElementById('result-timestamp').textContent = formatDate(new Date());
  
  // Current active record cache
  currentRecord = {
    diseaseClass: data.diseaseClass,
    confidence: confidence,
    severity: severity,
    riskScore: riskScore,
    imagePath: imageSrc,
    disease: disease,
    timestamp: new Date(),
    lat: 14.5995,
    lon: 120.9842
  };
  
  navigateTo('results');
}

// Heatmap toggle function matching Flutter's LesionAttentionViewer
function toggleHeatmap(contextPrefix) {
  heatmapActive = !heatmapActive;
  
  const overlay = document.getElementById(`${contextPrefix}-heatmap-overlay`);
  const btn = document.getElementById(`${contextPrefix}-heatmap-btn`);
  const label = document.getElementById(`${contextPrefix}-heatmap-label`);
  const icon = document.getElementById(`${contextPrefix}-heatmap-icon`);
  const text = document.getElementById(`${contextPrefix}-heatmap-text`);
  
  if (heatmapActive) {
    overlay?.classList.add('active');
    btn?.classList.add('active');
    if (label) label.style.display = 'block';
    if (icon) icon.textContent = 'layers_clear';
    if (text) text.textContent = 'Standard View';
    showToast('AI Attention Heatmap active');
  } else {
    overlay?.classList.remove('active');
    btn?.classList.remove('active');
    if (label) label.style.display = 'none';
    if (icon) icon.textContent = 'track_changes';
    if (text) text.textContent = 'AI Attention Heatmap';
    showToast('Standard View restored');
  }
}

// ===== HISTORY SCREEN =====
function renderHistoryList(filter = 'all', searchQuery = '') {
  const container = document.getElementById('history-list');
  let filtered = RECORDS;
  
  if (filter !== 'all') {
    if (filter === 'healthy') {
      filtered = [];
    } else {
      filtered = filtered.filter(r => r.diseaseClass === filter);
    }
  }
  
  if (searchQuery) {
    const q = searchQuery.toLowerCase();
    filtered = filtered.filter(r => {
      const disease = DISEASES[r.diseaseClass];
      return disease.name.toLowerCase().includes(q) ||
             r.severity.toLowerCase().includes(q) ||
             formatDate(r.timestamp).toLowerCase().includes(q);
    });
  }
  
  if (filtered.length === 0) {
    container.innerHTML = `
      <div style="text-align:center;padding:60px 20px;color:var(--text-hint)">
        <span class="material-icons-outlined" style="font-size:48px;margin-bottom:12px;display:block">search_off</span>
        <p>No records match your filters.</p>
      </div>
    `;
    return;
  }
  
  const groups = {};
  filtered.forEach(record => {
    const dateKey = record.timestamp.toLocaleDateString('en-US', { month: 'long', day: 'numeric', year: 'numeric' });
    if (!groups[dateKey]) groups[dateKey] = [];
    groups[dateKey].push(record);
  });
  
  let html = '';
  Object.entries(groups).forEach(([date, records]) => {
    html += `<div class="history-date-header">${date}</div>`;
    records.forEach(record => {
      const disease = DISEASES[record.diseaseClass];
      const confClass = record.confidence >= 0.85 ? 'high' : record.confidence >= 0.7 ? 'medium' : 'low';
      const timeStr = record.timestamp.toLocaleTimeString('en-US', { hour: 'numeric', minute: '2-digit' });
      const imgSrc = record.imagePath || disease.sampleImage;
      
      const syncIcon = record.summaryStatus === 'synced' ? 
        '<span class="material-icons-outlined" style="font-size:14px;color:#66BB6A">cloud_done</span>' :
        '<span class="material-icons-outlined" style="font-size:14px;color:#42A5F5">sync</span>';
      
      html += `
        <div class="record-card" onclick="navigateTo('record-detail', '${record.id}')">
          <div class="record-thumb ${disease.thumbClass}" style="overflow:hidden;padding:0">
            <img src="${imgSrc}" alt="${disease.name}" style="width:100%;height:100%;object-fit:cover;border-radius:8px;" onerror="this.outerHTML='${disease.emoji}'">
          </div>
          <div class="record-info">
            <div class="record-disease">${disease.name}</div>
            <div class="record-meta">${timeStr} · <span style="color:${SEVERITY_COLORS[record.severity]};font-weight:600">${record.severity}</span> ${syncIcon}</div>
          </div>
          <div class="record-confidence ${confClass}">${Math.round(record.confidence * 100)}%</div>
        </div>
      `;
    });
  });
  
  container.innerHTML = html;
}

function filterHistory(filter, btn) {
  activeFilter = filter;
  document.querySelectorAll('.filter-bar .chip').forEach(c => c.classList.remove('active'));
  if (btn) btn.classList.add('active');
  const searchQuery = document.getElementById('history-search')?.value || '';
  renderHistoryList(filter, searchQuery);
}

function searchHistory() {
  const query = document.getElementById('history-search').value;
  renderHistoryList(activeFilter, query);
}

function toggleHistoryFilter() {
  showToast('Filters toggle');
}

// ===== RECORD DETAIL SCREEN =====
function renderRecordDetail(recordId) {
  const record = RECORDS.find(r => r.id === recordId);
  if (!record) return;
  
  currentRecord = record;
  const disease = DISEASES[record.diseaseClass];
  const container = document.getElementById('detail-content');
  const imgSrc = record.imagePath || disease.sampleImage;
  
  container.innerHTML = `
    <!-- Image with Heatmap toggle -->
    <div class="result-image-container">
      <div class="result-image">
        <img id="detail-leaf-img" src="${imgSrc}" alt="${disease.name}" class="result-actual-img">
        <div id="detail-heatmap-overlay" class="heatmap-overlay"></div>
      </div>
      <button class="heatmap-toggle-btn" id="detail-heatmap-btn" onclick="toggleHeatmap('detail')">
        <span class="material-icons-outlined" id="detail-heatmap-icon">track_changes</span>
        <span id="detail-heatmap-text">AI Attention Heatmap</span>
      </button>
      <div class="result-badge ${record.severity.toLowerCase()}">${record.severity}</div>
      <div class="heatmap-label" id="detail-heatmap-label" style="display:none">
        Highlighting Pathogen Lesion Clusters
      </div>
    </div>
    
    <!-- Disease Info -->
    <div class="result-disease-card">
      <div class="disease-header-row">
        <div>
          <h3 class="disease-name">${disease.name}</h3>
          <p class="disease-scientific">${disease.scientific}</p>
        </div>
        <div class="confidence-ring">
          <svg viewBox="0 0 36 36" class="circular-chart">
            <path class="circle-bg" d="M18 2.0845 a 15.9155 15.9155 0 0 1 0 31.831 a 15.9155 15.9155 0 0 1 0 -31.831"/>
            <path class="circle" stroke-dasharray="${Math.round(record.confidence * 100)}, 100" d="M18 2.0845 a 15.9155 15.9155 0 0 1 0 31.831 a 15.9155 15.9155 0 0 1 0 -31.831"/>
          </svg>
          <div class="confidence-text">${Math.round(record.confidence * 100)}%</div>
        </div>
      </div>
    </div>
    
    <!-- Severity -->
    <div class="info-card">
      <h4><span class="material-icons-outlined">speed</span> Severity Assessment</h4>
      <div style="display:flex;align-items:center;gap:8px;margin-bottom:8px">
        <span style="font-weight:700;color:${SEVERITY_COLORS[record.severity]}">${record.severity}</span>
        <span style="color:var(--text-secondary);font-size:13px">Risk Score: ${record.riskScore}/100</span>
      </div>
      <div class="severity-meter">
        <div class="severity-track">
          <div class="severity-fill" style="width:${record.riskScore}%"></div>
        </div>
      </div>
      <p class="severity-detail" style="margin-top:8px">${record.spreadRisk}</p>
    </div>
    
    <!-- Tab Switcher -->
    <div class="detail-tabs" style="display:flex;background:var(--surface-2);border-radius:10px;padding:4px;margin-bottom:12px">
      <button class="detail-tab active" onclick="switchDetailTab(0, this)" style="flex:1;padding:10px;border:none;border-radius:8px;font-size:12px;font-weight:700;letter-spacing:0.5px;cursor:pointer;background:var(--surface);color:var(--primary);box-shadow:var(--shadow-sm)">TREATMENT & CARE</button>
      <button class="detail-tab" onclick="switchDetailTab(1, this)" style="flex:1;padding:10px;border:none;border-radius:8px;font-size:12px;font-weight:700;letter-spacing:0.5px;cursor:pointer;background:transparent;color:var(--text-secondary)">FORENSIC ANALYSIS</button>
    </div>
    
    <!-- Tab 0: Treatment & Care -->
    <div id="detail-tab-0">
      <div class="info-card treatment-card">
        <h4><span class="material-icons-outlined">medical_services</span> Recommended Treatment</h4>
        <p>${disease.treatment}</p>
      </div>
      
      ${record.summaryText ? `
      <div class="info-card" style="border-left:4px solid var(--primary);background:rgba(46,125,50,0.05)">
        <h4><span class="material-icons-outlined">smart_toy</span> AI Field Advice</h4>
        <p>${record.summaryText}</p>
      </div>
      ` : `
      <div class="info-card">
        <h4><span class="material-icons-outlined">smart_toy</span> AI Field Advice</h4>
        <p style="font-style:italic;color:var(--text-hint)">AI summary syncing...</p>
      </div>
      `}
      
      ${record.weatherData ? `
      <div class="info-card">
        <h4><span class="material-icons-outlined">thermostat</span> Weather Conditions</h4>
        <div class="evidence-grid">
          <div class="evidence-item">
            <span class="material-icons-outlined">thermostat</span>
            <div>
              <div class="evidence-label">Temperature</div>
              <div class="evidence-value">${record.weatherData.temp}°C</div>
            </div>
          </div>
          <div class="evidence-item">
            <span class="material-icons-outlined">water_drop</span>
            <div>
              <div class="evidence-label">Humidity</div>
              <div class="evidence-value">${record.weatherData.humidity}%</div>
            </div>
          </div>
          <div class="evidence-item">
            <span class="material-icons-outlined">air</span>
            <div>
              <div class="evidence-label">Wind Velocity</div>
              <div class="evidence-value">${record.weatherData.wind_speed} m/s</div>
            </div>
          </div>
          <div class="evidence-item">
            <span class="material-icons-outlined">wb_sunny</span>
            <div>
              <div class="evidence-label">Conditions</div>
              <div class="evidence-value">${record.weatherData.condition}</div>
            </div>
          </div>
        </div>
      </div>
      ` : ''}
    </div>
    
    <!-- Tab 1: Forensic Analysis -->
    <div id="detail-tab-1" style="display:none">
      ${record.forensicNarrative ? `
      <div class="info-card" style="border-left:4px solid var(--warning);background:rgba(255,167,38,0.05)">
        <h4><span class="material-icons-outlined">biotech</span> Forensic Causation Analysis</h4>
        <p>${record.forensicNarrative}</p>
      </div>
      ` : ''}
      
      <div class="info-card">
        <h4><span class="material-icons-outlined">location_on</span> Evidence Data</h4>
        <div class="evidence-grid">
          <div class="evidence-item">
            <span class="material-icons-outlined">gps_fixed</span>
            <div>
              <div class="evidence-label">GPS Coordinates</div>
              <div class="evidence-value">${record.lat.toFixed(4)}° N, ${record.lon.toFixed(4)}° E</div>
            </div>
          </div>
          <div class="evidence-item">
            <span class="material-icons-outlined">schedule</span>
            <div>
              <div class="evidence-label">Timestamp</div>
              <div class="evidence-value">${formatDate(record.timestamp)}</div>
            </div>
          </div>
        </div>
      </div>
      
      <!-- Vector Radar Map -->
      <div class="info-card">
        <h4><span class="material-icons-outlined">radar</span> Geospatial Dispersion Diagram</h4>
        <div style="height:210px;background:var(--surface-2);border-radius:8px;display:flex;align-items:center;justify-content:center;position:relative;border:1px solid var(--border)">
          <canvas id="radar-canvas-${record.id}" width="280" height="200"></canvas>
        </div>
        <div style="display:flex;gap:12px;margin-top:8px;font-size:11px;color:var(--text-secondary);flex-wrap:wrap">
          <span><span class="legend-dot-sm" style="background:#2E7D32"></span> GPS Origin</span>
          <span><span class="legend-dot-sm" style="background:#1565C0"></span> Wind Trajectory (${record.weatherData?.wind_speed || 3.2} m/s)</span>
          <span><span class="legend-dot-sm" style="background:#C62828"></span> Nearby Target Site</span>
        </div>
      </div>
    </div>
    
    <!-- AI Disclaimer -->
    <p style="font-size:11px;color:var(--text-hint);text-align:center;font-style:italic;margin:16px 0 8px">
      AI can make mistakes. Verify important agricultural advice with an extension technician.
    </p>
    
    <!-- Ask Agronomist Button -->
    <button class="ai-summary-btn" onclick="openChatForRecord('${record.id}')">
      <span class="material-icons-outlined">smart_toy</span>
      Ask Agronomist
    </button>
  `;
  
  setTimeout(() => drawRadar(record), 100);
  
  navigateTo('record-detail');
}

function switchDetailTab(tab, btn) {
  document.querySelectorAll('.detail-tab').forEach((t, i) => {
    if (i === tab) {
      t.classList.add('active');
      t.style.background = 'var(--surface)';
      t.style.color = 'var(--primary)';
      t.style.boxShadow = 'var(--shadow-sm)';
    } else {
      t.classList.remove('active');
      t.style.background = 'transparent';
      t.style.color = 'var(--text-secondary)';
      t.style.boxShadow = 'none';
    }
  });
  
  document.getElementById('detail-tab-0').style.display = tab === 0 ? 'block' : 'none';
  document.getElementById('detail-tab-1').style.display = tab === 1 ? 'block' : 'none';
}

// ===== RADAR CANVAS (Matching VectorRadarMap) =====
function drawRadar(record) {
  const canvas = document.getElementById(`radar-canvas-${record.id}`);
  if (!canvas) return;
  
  const ctx = canvas.getContext('2d');
  const cx = canvas.width / 2;
  const cy = canvas.height / 2;
  const maxR = 82;
  
  ctx.clearRect(0, 0, canvas.width, canvas.height);
  
  // Concentric range circles
  ctx.strokeStyle = '#D6D6D6';
  ctx.lineWidth = 0.8;
  for (let i = 1; i <= 4; i++) {
    ctx.beginPath();
    ctx.arc(cx, cy, (maxR * i) / 4, 0, Math.PI * 2);
    ctx.stroke();
  }
  
  // Crosshairs
  ctx.beginPath();
  ctx.moveTo(cx - maxR, cy);
  ctx.lineTo(cx + maxR, cy);
  ctx.moveTo(cx, cy - maxR);
  ctx.lineTo(cx, cy + maxR);
  ctx.stroke();
  
  // Cardinal Labels
  ctx.fillStyle = '#757575';
  ctx.font = 'bold 10px Inter, sans-serif';
  ctx.textAlign = 'center';
  ctx.fillText('N', cx, cy - maxR - 6);
  ctx.fillText('S', cx, cy + maxR + 13);
  ctx.fillText('E', cx + maxR + 12, cy + 4);
  ctx.fillText('W', cx - maxR - 12, cy + 4);
  
  // Range text
  ctx.fillStyle = '#BDBDBD';
  ctx.font = '8px Inter, sans-serif';
  ctx.fillText('1.0 km', cx + (maxR * 0.5) + 3, cy - 3);
  ctx.fillText('2.0 km', cx + maxR + 3, cy - 3);
  
  // Wind Vector
  if (record.weatherData) {
    const windRad = ((record.weatherData.wind_deg + 180) % 360) * (Math.PI / 180);
    const windLen = maxR * 0.78;
    const wx = cx + Math.sin(windRad) * windLen;
    const wy = cy - Math.cos(windRad) * windLen;
    
    ctx.strokeStyle = '#1565C0';
    ctx.lineWidth = 2.2;
    ctx.beginPath();
    ctx.moveTo(cx, cy);
    ctx.lineTo(wx, wy);
    ctx.stroke();
    
    // Arrowhead
    const angle = Math.atan2(wy - cy, wx - cx);
    ctx.fillStyle = '#1565C0';
    ctx.beginPath();
    ctx.moveTo(wx, wy);
    ctx.lineTo(wx - 9 * Math.cos(angle - 0.4), wy - 9 * Math.sin(angle - 0.4));
    ctx.lineTo(wx - 9 * Math.cos(angle + 0.4), wy - 9 * Math.sin(angle + 0.4));
    ctx.closePath();
    ctx.fill();
  }
  
  // Nearby Contamination Target Sites
  const sources = [
    { angle: 50, dist: 0.65 },
    { angle: 130, dist: 0.42 },
    { angle: 240, dist: 0.82 },
    { angle: 305, dist: 0.35 }
  ];
  
  ctx.fillStyle = '#C62828';
  sources.forEach(s => {
    const rad = s.angle * (Math.PI / 180);
    const sx = cx + Math.sin(rad) * maxR * s.dist;
    const sy = cy - Math.cos(rad) * maxR * s.dist;
    ctx.fillRect(sx - 3.5, sy - 3.5, 7, 7);
    ctx.strokeStyle = 'white';
    ctx.lineWidth = 1;
    ctx.strokeRect(sx - 3.5, sy - 3.5, 7, 7);
  });
  
  // Center GPS marker (green)
  ctx.fillStyle = '#2E7D32';
  ctx.beginPath();
  ctx.arc(cx, cy, 4.5, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = 'white';
  ctx.lineWidth = 1.5;
  ctx.stroke();
}

// ===== CHAT =====
function openChat() {
  document.getElementById('chat-overlay').classList.add('active');
  document.getElementById('chat-sheet').classList.add('active');
  
  const disease = currentRecord?.disease || (currentRecord?.diseaseClass ? DISEASES[currentRecord.diseaseClass] : DISEASES.Bacterialblight);
  
  const greeting = currentLanguage === 'tl' ?
    `Kumusta! Ako si CropSight Agronomist. Narito ako upang sumagot sa anumang katanungan mo tungkol sa pagsusuring ito para sa <strong>${disease.name}</strong> (${currentRecord?.severity || 'Moderate'}). Ano ang nais mong malaman?` :
    `Hello! I'm your AI Agronomist assistant. I have reviewed the full diagnostic and weather context for <strong>${disease.name}</strong> (${currentRecord?.severity || 'Moderate'} severity). What would you like to know about treatment or field management?`;
  
  document.getElementById('chat-messages').innerHTML = `
    <div class="chat-msg bot">
      <div class="chat-avatar"><span class="material-icons-outlined">smart_toy</span></div>
      <div class="chat-bubble">${greeting}</div>
    </div>
  `;
}

function openChatForRecord(recordId) {
  const record = RECORDS.find(r => r.id === recordId);
  if (record) {
    currentRecord = { ...record, disease: DISEASES[record.diseaseClass] };
  }
  openChat();
}

function closeChat() {
  document.getElementById('chat-overlay').classList.remove('active');
  document.getElementById('chat-sheet').classList.remove('active');
}

function sendSuggestion(text) {
  document.getElementById('chat-input').value = text;
  sendChat();
}

function sendChat() {
  const input = document.getElementById('chat-input');
  const message = input.value.trim();
  if (!message) return;
  
  const messagesContainer = document.getElementById('chat-messages');
  
  messagesContainer.innerHTML += `
    <div class="chat-msg user">
      <div class="chat-avatar"><span class="material-icons-outlined">person</span></div>
      <div class="chat-bubble">${escapeHtml(message)}</div>
    </div>
  `;
  
  input.value = '';
  document.getElementById('chat-suggestions').style.display = 'none';
  messagesContainer.scrollTop = messagesContainer.scrollHeight;
  
  messagesContainer.innerHTML += `
    <div class="chat-msg bot" id="typing-indicator">
      <div class="chat-avatar"><span class="material-icons-outlined">smart_toy</span></div>
      <div class="chat-bubble"><em style="color:var(--text-hint)">Agronomist is analyzing...</em></div>
    </div>
  `;
  messagesContainer.scrollTop = messagesContainer.scrollHeight;
  
  setTimeout(() => {
    const typing = document.getElementById('typing-indicator');
    if (typing) typing.remove();
    
    const response = AI_RESPONSES[message] || AI_RESPONSES['default'];
    
    messagesContainer.innerHTML += `
      <div class="chat-msg bot">
        <div class="chat-avatar"><span class="material-icons-outlined">smart_toy</span></div>
        <div class="chat-bubble">${response}</div>
      </div>
    `;
    
    messagesContainer.scrollTop = messagesContainer.scrollHeight;
  }, 1200);
}

// ===== SETTINGS & LOCALIZATION =====
function toggleDarkMode() {
  document.body.classList.toggle('dark');
  showToast(document.body.classList.contains('dark') ? 'Dark theme enabled' : 'Light theme enabled');
}

function toggleLanguageModal() {
  document.getElementById('lang-overlay').classList.toggle('active');
  document.getElementById('lang-modal').classList.toggle('active');
}

function selectLanguage(langName, el) {
  document.querySelectorAll('.lang-option').forEach(o => o.classList.remove('active'));
  el.classList.add('active');
  
  document.getElementById('current-language').textContent = langName;
  currentLanguage = langName.toLowerCase().startsWith('fil') || langName.toLowerCase().startsWith('tag') ? 'tl' : 'en';
  
  applyTranslations();
  toggleLanguageModal();
  showToast(`Language set to ${langName}`);
}

function applyTranslations() {
  const t = TRANSLATIONS[currentLanguage] || TRANSLATIONS.en;
  
  document.querySelectorAll('[data-i18n]').forEach(el => {
    const key = el.getAttribute('data-i18n');
    if (t[key]) el.textContent = t[key];
  });
}

function clearData() {
  if (confirm('Are you sure you want to delete all local diagnosis records?')) {
    showToast('Local database cleared');
  }
}

function showSyncStatus() {
  showToast('All 8 records are synced with cloud backend');
}

// ===== PDF EXPORT =====
function generatePDF() {
  const record = currentRecord || RECORDS[0];
  const disease = record?.disease || (record?.diseaseClass ? DISEASES[record.diseaseClass] : DISEASES.Bacterialblight);
  
  document.getElementById('pdf-disease').textContent = disease.name;
  document.getElementById('pdf-confidence').textContent = `${Math.round((record?.confidence || 0.87) * 100)}%`;
  document.getElementById('pdf-severity').textContent = record?.severity || 'Moderate';
  document.getElementById('pdf-date').textContent = formatDate(record?.timestamp || new Date());
  document.getElementById('pdf-location').textContent = `${(record?.lat || 14.5995).toFixed(4)}° N, ${(record?.lon || 120.9842).toFixed(4)}° E`;
  document.getElementById('pdf-treatment').textContent = disease.treatment;
  
  document.getElementById('pdf-overlay').classList.add('active');
  document.getElementById('pdf-modal').classList.add('active');
}

function closePDFModal() {
  document.getElementById('pdf-overlay').classList.remove('active');
  document.getElementById('pdf-modal').classList.remove('active');
}

// ===== ACTIONS =====
function saveRecord() {
  showToast('Diagnosis saved to local records', 'check_circle');
  setTimeout(() => navigateTo('home'), 750);
}

function shareResult() {
  showToast('Report shared successfully', 'share');
}

function deleteRecord() {
  if (confirm('Delete this diagnosis record?')) {
    showToast('Record deleted from storage');
    setTimeout(() => navigateTo('history'), 450);
  }
}

function refreshDashboard() {
  showToast('Dashboard metrics refreshed');
}

// ===== TOAST =====
function showToast(message, icon = 'check_circle') {
  const toast = document.getElementById('toast');
  document.getElementById('toast-msg').textContent = message;
  document.getElementById('toast-icon').textContent = icon;
  toast.classList.add('active');
  
  setTimeout(() => {
    toast.classList.remove('active');
  }, 2200);
}

// ===== UTILS =====
function formatDate(date) {
  if (!(date instanceof Date)) date = new Date(date);
  return date.toLocaleDateString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
    hour: 'numeric',
    minute: '2-digit'
  });
}

function escapeHtml(text) {
  const div = document.createElement('div');
  div.textContent = text;
  return div.innerHTML;
}

// ===== INITIALIZATION =====
document.addEventListener('DOMContentLoaded', () => {
  renderRecentList();
  
  // Interactive ripple / tap feedback
  document.querySelectorAll('.record-card, .stat-card, .action-card, .btn-primary, .btn-secondary').forEach(el => {
    el.addEventListener('click', function() {
      this.style.transform = 'scale(0.97)';
      setTimeout(() => this.style.transform = '', 140);
    });
  });
});
