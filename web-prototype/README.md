# CropSight Web Prototype

A standalone, fully interactive prototype of the **CropSight** on-device rice leaf disease diagnosis application.

## Overview

This prototype replicates the UI, screens, visual design, and workflows of the CropSight mobile application using responsive HTML5, CSS3, and modern vanilla JavaScript with hardcoded data and simulated inference routines.

### Key Features Implemented

1. **Home Screen**
   - Live weather preview widget (temperature, humidity, wind velocity).
   - Quick statistics cards (Total Scans, Diseases Found, Healthy).
   - Recent diagnosis record feed with disease thumbnails and confidence badges.
   - Quick action shortcuts and floating camera action button (FAB).
   - Bottom navigation bar with screen switching.

2. **Simulated Camera & Viewfinder**
   - Leaf viewfinder with framing guides and scanning laser animation beam.
   - Quick sample switcher (Bacterial Leaf Blight, Brown Spot, Leaf Smut) or upload custom leaf photos.
   - Flash toggle, camera switch, and gallery picker simulations.
   - Simulated 4-stage edge inference sequence:
     1. Image Preprocessing (224×224 normalization)
     2. MobileNetV2 Inference
     3. Severity & Spread Risk Assessment
     4. Environmental Evidence Collection

3. **Diagnosis Results Screen**
   - High-resolution leaf imagery with toggleable **AI Attention Heatmap** (mimics `LesionAttentionViewer` highlighting pathogen lesion clusters).
   - Confidence score circular gauge and multi-class probability breakdown bars.
   - Dynamic Severity Meter (Mild, Moderate, Severe, Critical) with risk score.
   - Curated agronomic disease descriptions and treatment recommendations.
   - Evidence metadata (GPS coordinates, UTC timestamp, weather).
   - PDF dossier export modal and sharing triggers.

4. **Interactive AI Agronomist Chat Sheet**
   - Slide-up bottom sheet with AI Agronomist conversational agent.
   - Pre-populated contextual greeting based on detected disease.
   - Quick prompt chips (resistant varieties, prevention, organic options).
   - Chat input with typing indicator and intelligent answers.

5. **Diagnosis History & Filtering**
   - Full list of historical records grouped by date.
   - Real-time search by diagnosis name, date, or severity.
   - Filter chips for all 3 rice disease classes (*Bacterial Leaf Blight*, *Brown Spot*, *Leaf Smut*).
   - Cloud synchronization status badges (Synced vs Pending).

6. **Record Detail Screen**
   - Two-tab layout:
     - **Treatment & Care**: Curated treatment instructions, AI field advice, and weather conditions.
     - **Forensic Analysis**: Forensic causation analysis, GPS coordinates, and interactive **Vector Radar Diagram** showing wind trajectory vectors and nearby contamination sources (mimicking `VectorRadarMap`).

7. **Dashboard & Analytics**
   - Summary statistics cards.
   - Disease distribution donut chart with case totals and color-coded legend.
   - Weekly scan activity bar charts.
   - Severity level breakdown progress indicators.
   - Geospatial dispersion radar map overview with interactive point clusters.

8. **Settings & Localization**
   - Language selector modal (English and Filipino / Tagalog).
   - Dark mode toggle with instant theme transition.
   - Full team credits card acknowledging lead architects, core researchers, and academic compliance.

## How to Run

You can open the prototype directly in any web browser without needing a server:

```bash
# Option 1: Double-click index.html or open via your browser
start web-prototype/index.html

# Option 2: Run with Python's built-in HTTP server
python -m http.server 8080 --directory web-prototype

# Option 3: Run with Node.js
npx serve web-prototype
```
