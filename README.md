# CropSight (v1 — Rice Disease Diagnosis)

CropSight is an on-device mobile diagnosis and evidence logging app for rice crops. It runs offline deep-learning inference directly on mobile hardware to detect major rice leaf diseases, logs location/timestamp evidence, and provides plain-language treatment advice and exportable PDF reports.

---

## Key Features

- **Offline Inference**: On-device MobileNetV2 classification via TensorFlow Lite — fully operational in field conditions without cellular connection.
- **Disease Coverage**:
  - Bacterial Leaf Blight (*Xanthomonas oryzae*)
  - Brown Spot (*Bipolaris oryzae*)
  - Leaf Smut (*Entyloma oryzae*)
- **Evidence Integrity**: GPS coordinates, UTC timestamp tracking, and tamper-resistant local records stored via Hive CE.
- **Contextual Sync**: Background synchronization for historical weather conditions (OpenWeatherMap API) and AI treatment summaries when network is available.
- **Report Generation**: Exportable PDF diagnostic dossiers with image capture, weather records, and treatment recommendations.

---

## Project Structure

```
CropSight/
├── android/                 # Android native build files (minSdk 26)
├── assets/
│   ├── model/               # TFLite model and class labels
│   └── treatments/          # Curated disease treatment lookup JSON
├── backend/                 # Serverless proxy function (Gemini summary)
│   ├── functions/summarize.js
│   └── package.json
├── lib/
│   ├── diagnosis/           # Camera viewfinder, image preprocessing, TFLite inference
│   ├── storage/             # Hive CE models and local record storage
│   ├── sync/                # Weather service, LLM summary service, workmanager sync
│   ├── reports/             # PDF generation and sharing service
│   ├── ui/                  # Mobile screens and custom widgets
│   ├── app.dart
│   └── main.dart
├── ml/                      # Machine learning pipeline
│   ├── scripts/             # Python scripts (01-explore, 02-split, 03-train, 04-evaluate, 05-convert)
│   ├── CropSight_Training.ipynb # Ready-to-run Google Colab GPU training notebook
│   ├── data_card.md         # Dataset specification and class distribution
│   └── requirements.txt     # Python dependencies
└── pubspec.yaml             # Flutter dependencies
```

---

## Getting Started

### 1. Flutter App Setup
Ensure Flutter SDK (>= 3.13) and Android SDK (minSdk 26 / Android 8.0+) are configured:

```bash
flutter pub get
flutter run
```

### 2. Machine Learning Pipeline
To train or fine-tune the classification model:
- Open `ml/CropSight_Training.ipynb` in [Google Colab](https://colab.research.google.com/) with a GPU runtime (T4).
- Run all cells to split data, train MobileNetV2, evaluate on the test split, and export `model.tflite` + `labels.txt`.
- Place the exported model files into `assets/model/`.

---

## License

This project is licensed under the MIT License.
