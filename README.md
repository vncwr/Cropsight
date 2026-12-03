# CropSight v2

**Offline-First Edge-AI Multi-Crop Disease Diagnostic & Forensic Agronomic Intelligence**

CropSight runs a unified **35-class, 6-crop `EfficientNetV2B2` float16** LiteRT model (`18.14 MB`, `260×260` RGB) directly on-device across **Web (WASM via `@litertjs/core`), Android, iOS, and Desktop**—requiring zero internet connection for leaf validation, automatic crop & disease detection, lesion attention heatmaps, severity risk scoring, and forensic PDF report generation.

---

## Supported Crops & Model Performance

Evaluated on a strictly leak-free held-out test split (`N = 3,327` unseen images across 6 crops / 35 classes; `1,181` MD5 duplicates removed before splitting):

| Crop Module | Classes | Crop ID Acc | Disease Acc (Single-Pass) | 3-View TTA |
| :--- | :---: | :---: | :---: | :---: |
| **Banana** (*OriginalSet*) | 4 | 100.00% | 100.00% | 100.00% |
| **Cassava** | 5 | 100.00% | 79.54% | 80.31% |
| **Corn / Maize** | 4 | 100.00% | 97.85% | 98.09% |
| **Mango** (*MangoLeafBD*) | 8 | 100.00% | 100.00% | 100.00% |
| **Rice** | 4 | 100.00% | 100.00% | 100.00% |
| **Tomato** (*PlantVillage*) | 10 | 100.00% | 99.54% | 99.63% |
| **Overall (6 Neural Crops)** | **35** | **100.00%** | **93.99%** | **94.26%** |

- **Macro Avg F1:** `0.9646` | **Float16 TFLite Parity (`n = 128`):** `100.0%` top-1 agreement (`max_prob_delta = 0.003573`).
- **Sweet Potato** is included as an explicitly labeled **Beta** foliar-heuristic module (`SweetPotatoScab`).

---

## 1-Click Setup & Multi-Platform Launcher

Clone the repo and run **one command** (or double-click the launcher). The setup script automatically installs missing **Git** and **Flutter SDK** (`winget`/official archive on Windows, Homebrew/`snap`/stable clone on macOS/Linux), enables **Web & Desktop**, and—if the target PC has no Android Studio or emulator yet—automatically downloads **JDK 17**, **Android SDK Command-Line Tools**, and an **Android 14 AVD Emulator (`CropSight_Pixel`)** on demand when you pick Android:

### Windows
Double-click **`setup.bat`** (or run in PowerShell / CMD):
```bat
setup.bat            :: Interactive menu (default: Build & Open Web App)
setup.bat web        :: Build & launch release Web App in Chrome/Edge
setup.bat web-dev    :: Run Flutter Web with hot reload in Chrome
setup.bat android    :: Auto-boot AVD / run on connected Android device
setup.bat windows    :: Run native Windows desktop app
setup.bat build-apk  :: Build release Android APK
setup.bat test       :: Run flutter analyze & flutter test
```

### macOS & Linux
Double-click **`setup.command`** (macOS) or run **`./setup.sh`**:
```bash
chmod +x setup.sh setup.command
./setup.sh            # Interactive menu
./setup.sh web        # Build & launch release Web App in browser
./setup.sh web-dev    # Run Flutter Web with hot reload in Chrome
./setup.sh android    # Run on Android device/emulator
./setup.sh ios        # Run on iOS Simulator / iPhone (macOS)
./setup.sh desktop    # Run on macOS / Linux desktop
./setup.sh test       # Run flutter analyze & flutter test
```

---

## Optional Live Telemetry Keys

CropSight works completely offline out of the box with deterministic weather and agronomic fallbacks. To enable live OpenWeatherMap telemetry or Groq LLM summaries, copy `.env.example` to `.env` (gitignored) or pass `--dart-define`:

```bash
flutter run --dart-define=OPENWEATHER_API_KEY=your_key --dart-define=GROQ_API_KEY=your_key
```

---

## Repository Structure

```text
├── setup.bat / scripts/setup.ps1   # Windows 1-click auto-installer & launcher
├── setup.sh / setup.command        # macOS / Linux 1-click auto-installer & launcher
├── tool/serve_web.dart             # Zero-dependency Dart static server for build/web
├── lib/
│   ├── diagnosis/                  # LeafValidationService, Preprocessing, LiteRtSession, InferenceService
│   ├── models/                     # 7-crop / 37-class catalog & label resolvers
│   ├── reports/                    # 2-page A4 forensic PDF builder & platform saver
│   ├── storage/                    # Hive CE local NoSQL diagnosis persistence
│   ├── sync/                       # OpenWeatherMap, OSM Overpass 2 km radar, Groq LLM proxy
│   ├── ui/                         # Home, Camera, Results, History, Dashboard, Settings, PDF Preview
│   └── utils/                      # Cross-platform IO / Web media & PDF helpers
├── assets/
│   ├── model/                      # Unified 35-class EfficientNetV2B2 fp16 LiteRT model & labels
│   ├── samples/                    # 14 bundled offline test leaf samples
│   └── treatments/                 # Bilingual EN/TL curated agronomic treatment database
├── ml/                             # EfficientNetV2B2 Colab training & float16 export notebook
├── backend/                        # Optional serverless Groq LLM proxy
├── android/  ios/  web/  windows/  # Cross-platform Flutter targets
└── test/                           # Automated unit & widget test suite
```

---

## Key Features

- **Pre-Inference Leaf Gate (`LeafValidationService`):** Blocks bare skin, blank walls, and dark/overexposed frames before neural execution.
- **Viewfinder-Aware Preprocessing (`Preprocessing`):** EXIF orientation baking, 72% central square crop on live camera shots, and anti-aliased `260×260` RGB scaling (`[-1.0, 1.0]`).
- **Intra-Crop Differential Alerts:** Surfaces runner-up same-crop disease candidates (`"Also consider"`) when probability mass is split.
- **Forensic Analysis & 2.0 km Radar:** Weather-coupled `0–100` Severity Risk Engine, OpenStreetMap Overpass 2 km waterway/farmland radar, toggleable lesion attention heatmap (`LesionAttentionViewer`), bilingual English/Tagalog UI, and 2-page A4 PDF export.
