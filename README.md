<div align="center">

  <img src="docs/screenshots/app_logo.png" alt="AgroVision Logo" width="120" style="border-radius: 24px; box-shadow: 0 4px 12px rgba(0,0,0,0.15);" />

  # AgroVision
  ### Smart Crop Care for Sri Lankan Nightshade Farmers
  **SE303.3 / SE205.3 Mobile Application Development — NSBM Green University**

  [![Flutter Version](https://img.shields.io/badge/Flutter-3.24+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
  [![Dart](https://img.shields.io/badge/Dart-3.5+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
  [![Firebase](https://img.shields.io/badge/Firebase-Suite-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
  [![TensorFlow Lite](https://img.shields.io/badge/TFLite-On--Device%20ML-FF6F00?logo=tensorflow&logoColor=white)](https://www.tensorflow.org/lite)
  [![Architecture](https://img.shields.io/badge/Architecture-Feature--First%20%2B%20Riverpod-2E7D32)](https://riverpod.dev)
  [![Offline First](https://img.shields.io/badge/Offline--First-Enabled-4CAF50)](#offline-first-architecture)
  [![License](https://img.shields.io/badge/License-Academic%20Evaluation-gray.svg)](#acknowledgments)

  <p align="center">
    <b>AgroVision</b> is an offline-first, machine-learning-powered mobile application engineered to protect Sri Lankan farmers cultivating nightshade crops (<b>Tomato, Brinjal, Chilli</b>). Combining <b>on-device edge AI disease diagnosis</b>, <b>hyper-local GPS weather irrigation forecasting</b>, and <b>spatial outbreak community alert radii</b>, AgroVision bridges modern precision agriculture with the realities of rural connectivity.
  </p>

</div>

---

## 📑 Table of Contents

- [Executive Summary & Problem Statement](#-executive-summary--problem-statement)
- [Application Gallery (Screenshots)](#-application-gallery)
- [Key Features & Innovations](#-key-features--innovations)
- [System Architecture](#-system-architecture)
- [Machine Learning Pipeline](#-machine-learning-pipeline)
- [Offline-First Architecture & Data Flow](#-offline-first-architecture--data-flow)
- [Project Structure](#-project-structure)
- [Getting Started & Local Setup](#-getting-started--local-setup)
- [Verification & Quality Assurance](#-verification--quality-assurance)
- [Coursework & Team Contributions](#-coursework--team-contributions)

---

## 🌾 Executive Summary & Problem Statement

Smallholder farmers cultivating Solanaceae crops in Sri Lanka (Central Agriculture Zone, Kurunegala, Anuradhapura, Matale) face three critical agricultural hurdles:
1. **Devastating Disease Outbreaks**: Late blight, early blight, bacterial wilt, and leaf curl virus can destroy up to 80% of crop yields within 48–72 hours if not identified immediately.
2. **Intermittent Rural Connectivity**: Rural field plots often lack reliable 4G/LTE mobile signals, rendering cloud-only diagnostic tools completely unusable in the field.
3. **Climate & Water Volatility**: Erratic rainfall and sudden dry spells lead to either over-irrigation (root rot, leaching) or severe moisture stress.

**AgroVision's Solution**:
- **Zero-Latency, Zero-Internet Diagnosis**: A lightweight, quantized MobileNet convolutional neural network running directly on the device via **TensorFlow Lite**, delivering high-confidence diagnoses in under 200ms without internet access.
- **Micro-Climate Irrigation Engine**: Dynamically calculates daily liter requirements per plant based on crop variety, growth cycle (e.g., Vegetative, Flowering, Fruiting), soil texture, and live GPS weather data.
- **Geographic Outbreak Early-Warning System**: Cloud-aggregated disease detections trigger automated radius alerts (FCM) to warn neighbouring farms before airborne spores spread.

---

## 📱 Application Gallery

<div align="center">

### Home Dashboard & Offline Resilience
| Live Home & Weather | Offline Detection Banner |
|:---:|:---:|
| <img src="docs/screenshots/01_home_dashboard.png" width="300" alt="Home Dashboard" /> | <img src="docs/screenshots/02_home_offline.png" width="300" alt="Offline Mode" /> |
| *Real-time district weather, crop health & quick actions* | *Graceful degradation to cached local database* |

### On-Device TFLite Leaf Disease Diagnosis
| Healthy Leaf Diagnosis | Early Blight Detected with Action Plan |
|:---:|:---:|
| <img src="docs/screenshots/04_diagnosis_result_healthy.png" width="300" alt="Healthy Leaf" /> | <img src="docs/screenshots/05_diagnosis_result_blight.png" width="300" alt="Early Blight" /> |
| *High-confidence verification with preventive tips* | *Detected class, confidence bar, and immediate field steps* |

### Smart Irrigation & Spatial Community Alerts
| Smart Irrigation Planner | Community Alerts (List) | Outbreak Geospatial Map |
|:---:|:---:|:---:|
| <img src="docs/screenshots/06_irrigation_planner.png" width="260" alt="Irrigation Planner" /> | <img src="docs/screenshots/09_community_alerts_list.png" width="260" alt="Alerts List" /> | <img src="docs/screenshots/10_community_alerts_map.png" width="260" alt="Outbreak Map" /> |
| *Calculates daily litres/plant with 7-day weather forecast* | *Active regional quarantine & pest outbreaks* | *Interactive OpenStreetMap radius & proximity warning* |

### Farm History & Sync Records
| Farm History (Initial) | Synced Field Records & Treatments |
|:---:|:---:|
| <img src="docs/screenshots/07_crop_history_empty.png" width="300" alt="History Empty" /> | <img src="docs/screenshots/08_crop_history_records.png" width="300" alt="History Records" /> |
| *Clean empty state with prompt to scan* | *Timeline of previous scans, confidence & sync status* |

</div>

---

## 🚀 Key Features & Innovations

### 1. On-Device Plant Disease Diagnosis (Edge AI)
- Operates 100% offline using a quantized **TensorFlow Lite** model (`model.tflite`).
- Optimized RGB pixel preprocessing with background isolate multithreading via Flutter `compute()` to eliminate frame drops or UI stutters.
- Recognizes target Nightshade categories: Healthy, Early Blight, Late Blight, Bacterial Spot, and Leaf Mold.
- Provides actionable biological, cultural, and chemical mitigation recommendations curated specifically for Sri Lankan agronomy.

### 2. Micro-Climate Smart Irrigation Planner
- Computes evapotranspiration and soil moisture depletion using localized crop factors ($K_c$) matched to growth stages.
- Pulls live weather via device GPS using **OpenWeatherMap** with automated fallback to keyless **Open-Meteo API** and Firestore regional caches.
- Displays an intuitive 7-day interactive forecast strip allowing farmers to plan water schedules ahead of heavy rain.

### 3. Spatial Outbreak Early Warning Radar
- Interactive geospatial map view powered by **FlutterMap** and **OpenStreetMap**.
- Computes threat perimeters around confirmed infections ($5\text{ km}$, $10\text{ km}$, $25\text{ km}$ severity buffers).
- Notifies surrounding registered farmers via Firebase Cloud Messaging (FCM) when multiple matching reports occur in their agricultural division.

### 4. Comprehensive Farm & Plot Management
- Organize multiple plots by crop type (Tomato, Chilli, Brinjal), planting date, soil category, and acreage.
- Full decision logging and treatment tracking saved locally and synced to Cloud Firestore whenever internet is restored.

---

## 🏗 System Architecture

AgroVision follows a clean **Feature-First Architecture** with immutable state managed through **Riverpod 2.x**.

```
app/lib/
├── core/                         # Shared application infrastructure
│   ├── firebase/                 # Bootstrap, offline persistence settings
│   ├── router/                   # Declarative routing with GoRouter
│   ├── services/                 # ConnectivityService, LocationService
│   ├── theme/                    # Design tokens (Colors, Typography, Radius, Spacing)
│   └── widgets/                  # Shared components (Bottom Nav, Error Boundaries)
│
├── features/                     # Self-contained business capability slices
│   ├── advisor/                  # Agronomic guidance and crop calendar
│   ├── alerts/                   # Outbreak warnings, FlutterMap radius layers
│   ├── auth/                     # Firebase Auth state & profile lifecycle
│   ├── crop_plots/               # Plot CRUD, soil and growth stage management
│   ├── diagnosis/                # TFLite inference, camera capture, catalog mapping
│   ├── history/                  # Decision logs, treatment timeline, local cache
│   ├── home/                     # Overview dashboard, weather widget, quick scan
│   ├── planner/                  # Evapotranspiration calculator, 7-day water strip
│   └── weather/                  # GPS-based OpenWeather + Open-Meteo hybrid repository
```

### Technical Architecture Diagrams
For detailed engineering documentation, refer to the diagrams located in [docs/report/diagrams/](docs/report/diagrams/):
- **Deployment & Cloud Topology**: [docs/report/diagrams/04_deployment_architecture.png](docs/report/diagrams/04_deployment_architecture.png)
- **Scan-to-Alert Sequence Flow**: [docs/report/diagrams/05_sequence_scan_to_alert.png](docs/report/diagrams/05_sequence_scan_to_alert.png)
- **Data Model & Firestore Schema**: [docs/report/diagrams/02_data_model.png](docs/report/diagrams/02_data_model.png)
- **Domain Class Hierarchy**: [docs/report/diagrams/03_class_diagram.png](docs/report/diagrams/03_class_diagram.png)

---

## 🧠 Machine Learning Pipeline

```
[ Camera / Gallery Image ]
            │
            ▼
[ Background Isolate (compute) ] ──▶ EXIF orientation correction
            │                    ──▶ Bilinear resize to 224x224 RGB
            │                    ──▶ Raw RGB float values [0.0, 255.0]
            ▼
[ TensorFlow Lite Interpreter ]  ──▶ On-device forward pass (<200ms)
            │
            ▼
[ Softmax Probabilities ]        ──▶ Class mapping via labels.txt
            │
            ▼
[ Disease Catalog Matcher ]      ──▶ Confidence score + Agronomic treatment steps
```

> **Engineering Highlight**: The TFLite model natively contains a Keras preprocessing rescaling layer. The preprocessing pipeline accurately delivers unnormalized RGB floats `[0.0, 255.0]`, avoiding double-normalization degradation and delivering high accuracy predictions.

---

## 📡 Offline-First Architecture & Data Flow

AgroVision is built so that **no user is ever blocked by network drops**:
1. **Firestore Offline Persistence**: Configured with `cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED` for instant local cache reading and writing.
2. **Pending Upload Queue**: When a leaf diagnosis is recorded offline, it is persisted to a local pending queue.
3. **Automatic Network Resumption**: A real-time `ConnectivityService` listens to connectivity changes. The moment a signal is re-established, `MainShell` triggers a background flush to sync pending diagnoses and plots to the cloud.
4. **Global Crash Shields**: Configured with `PlatformDispatcher.instance.onError` and custom `ErrorWidget.builder` cards to prevent unexpected unhandled exceptions from terminating the app.

---

## 🛠 Getting Started & Local Setup

### Prerequisites
- **Flutter SDK**: `>= 3.24.0` ([Install Flutter](https://docs.flutter.dev/get-started/install))
- **Dart SDK**: `>= 3.5.0`
- **Android Studio** with Android SDK 34+ / Android Emulator (Recommended RAM: 4GB)
- **Git**

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/sahannavo/AgroVision.git
   cd AgroVision
   ```

2. **Install Flutter dependencies:**
   ```bash
   cd app
   flutter pub get
   ```

3. **Run the Application:**
   - **Default Live Firebase Mode:**
     ```bash
     flutter run
     ```
   - **Offline / Fake Data Demonstration Mode:**
     *(Allows comprehensive evaluation of all screens without requiring Firebase or live network connectivity)*
     ```bash
     flutter run --dart-define=USE_FAKES=true
     ```

---

## 🧪 Verification & Quality Assurance

AgroVision includes unit, widget, and integration test suites:

- **Run all unit & widget tests:**
  ```bash
  cd app
  flutter test --dart-define=USE_FAKES=true
  ```

- **Run static code analysis:**
  ```bash
  flutter analyze
  ```

---

## 👥 Coursework & Team Contributions

- **Institution**: NSBM Green University Town (Faculty of Computing)
- **Module**: SE303.3 / SE205.3 Mobile Application Development
- **Academic Year**: 2026 / 2026 3year 1 Semester Evaluation
- **Group No**:Group_102

| Team Member | Student ID | Core Role & Responsibilities |
|---|---|---|
| **MASN Weerasinghe** (Leader) | *35173* | System Architecture, ML Model Integration & TFLite Pipeline, Crash-proofing & Release Engineering |
| **AHMS Maneesha** | *35246* | Planner Screen & Offline Irrigation/Fertiliser Engine, Firestore & Storage Security Rules, FCM Outbreak Notifications |
| **PDS Sandawaruni** | *35512* | Data Contracts (Entities, Repository Interfaces, Fakes & Riverpod Providers), Splash / Login / Register Screens, Firebase Auth & Crop Plot Repositories, Emulator Tests, Deployment Documentation |
| **UGDS Munasinghe** | *34702* | ML Model Training (PlantVillage, MobileNetV2), TFLite Conversion & Benchmarking, Model v2 (Chilli, Eggplant, Deficiency Classes), On-Phone Validation, Shared Buttons, Capture & Analysing Screens |
| **KMCA Kumarasinghe** | *35464* | History & Analytics, Offline Banner & Connectivity Service, Decision Log, Test Plan, Integration Testing, UAT & Regression |
| **SDL Weerasinghe** | *35560* | Flutter Project Setup, Theme & Navigation, Home Dashboard, TFLite Leaf Disease Detection Integration, Disease Catalog Linking, Firebase Integration Support, UI & Navigation Fixes |
| **RMOP Purwa** | *TODO(client): Student ID* | Weather Cloud Functions (getWeatherForecast, refreshWeatherCache) & Weather Repository, Diagnosis Storage & Offline Upload Queue, Outbreak Detection Trigger (onDiagnosisCreated), Planting Advisor Engine, Functions Tests |
| **JKVC Kaveesha** | 35070 |Repository Setup & Git Workflow (.gitignore, README, CONTRIBUTING, PR Template, CODEOWNERS, CI Workflow, Issue & Schedule Docs), Outbreak Alerts Screen, Profile Screen & Add Crop Plot Sheet, Architecture & Report Diagrams, Report Outline & Contributions Matrix, Demo Script, User Guide & Submission Pack |

<div align="center">
  <sub>Built with ❤️ for the farming communities of Sri Lanka 🇱🇰</sub>
</div>
