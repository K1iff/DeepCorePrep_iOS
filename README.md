# RAG Assessment iOS App

A native iOS application built with SwiftUI that replicates the functionality of the Next.js RAG Assessment Prototype. This app provides role-based dashboards for Learners, Faculty, and Admins with full Supabase integration.

## Features

### Role-Based Access
- **Learner**: Dashboard with exam schedule, performance analytics, progress roadmap, and study materials
- **Faculty**: Exam management, analytics, material uploads, and cohort oversight
- **Admin**: System overview, user management, cohort management, RAG document management, and platform settings

### Core Functionality
- **Authentication**: Supabase Auth with email/password, session management, role-based routing
- **Real-time Updates**: Supabase Realtime for live exam status updates
- **Offline Support**: Local caching with SwiftData/Core Data
- **Push Notifications**: APNs integration for exam reminders and alerts

### UI/UX
- Native iOS design patterns with SwiftUI
- Dark/Light mode support
- Accessibility (VoiceOver, Dynamic Type)
- Pull-to-refresh, swipe actions, native navigation
- Charts using Swift Charts framework

## Architecture

```
RAGAssessmentApp/
├── RAGAssessmentApp/
│   ├── Models/           # Data models (User, Exam, Cohort, etc.)
│   ├── Services/         # Business logic (AuthService, ExamService)
│   ├── Views/            # SwiftUI views organized by role
│   │   ├── Learner/
│   │   ├── Faculty/
│   │   ├── Admin/
│   │   └── Shared/
│   ├── RAGAssessmentApp.swift  # App entry point
│   ├── Info.plist
│   └── RAGAssessmentApp.entitlements
├── Package.swift         # Swift Package Manager dependencies
├── project.yml           # XcodeGen project specification
└── README.md
```

## Requirements

- iOS 17.0+
- Xcode 15.0+
- Swift 5.9+
- Supabase project (for backend)

## Dependencies

- **supabase-swift**: Official Supabase Swift client
- **swift-composable-architecture**: State management (optional, for complex features)

## Setup

### 1. Clone and Install Dependencies

```bash
cd RAGAssessmentApp
swift package resolve
```

### 2. Generate Xcode Project (using XcodeGen)

```bash
brew install xcodegen
xcodegen generate
```

### 3. Configure Supabase

Edit `RAGAssessmentApp/Info.plist` with your Supabase credentials:

```xml
<key>SupabaseURL</key>
<string>https://your-project.supabase.co</string>
<key>SupabaseAnonKey</key>
<string>your-anon-key</string>
<key>SupabaseServiceKey</key>
<string>your-service-role-key</string>
<key>APIBaseURL</key>
<string>https://your-api.example.com</string>
```

### 4. Database Schema

Ensure your Supabase project has the following tables (matching the Next.js app):

- `Users` - User profiles with role_id, cohort_id
- `Exams` - Exam definitions
- `Exam_Cohorts` - Exam-Cohort relationships
- `Cohorts` - Cohort definitions
- `Cohort_Teachers` - Faculty-Cohort assignments
- `Student Attempts` - Exam attempt records
- `AuditLogs` - Security audit trail
- `Token_Logs` - AI token usage tracking
- `Worker_Health` - Backend worker status
- `Material Requests` - Document ingestion queue
- `Roles` - Role definitions
- `Platform_Settings` - Platform configuration

### 5. Storage Buckets

Create a Supabase Storage bucket named `textbooks` for PDF uploads.

### 6. Edge Functions

Deploy the following Supabase Edge Functions:
- `/api/telemetry` - System metrics endpoint
- `/api/v1/generate/blueprint` - Exam generation from blueprint
- `/api/v1/generate/custom_batch` - Custom batch generation
- `/api/ingest` - Document ingestion trigger

## Building & Running

### Xcode
1. Open `RAGAssessmentApp.xcodeproj`
2. Select your development team
3. Build and run on simulator or device

### Command Line
```bash
xcodebuild -project RAGAssessmentApp.xcodeproj \
  -scheme RAGAssessmentApp \
  -destination 'platform=iOS Simulator,name=iPhone 15' \
  build
```

## Project Structure Details

### Models
- `UserRole.swift` - Role enumeration with normalization logic
- `User.swift` - User profile with metadata parsing
- `Exam.swift` - Exam, StudentAttempt, Cohort models

### Services
- `SupabaseClient.swift` - Singleton Supabase client wrapper
- `AuthService.swift` - Authentication state management
- `ExamService.swift` - Exam data fetching for all roles

### Views
#### Learner
- `LearnerDashboardView` - Home with calendar, schedule, standing
- `LearnerExamsView` - Filterable exam list
- `LearnerPerformanceView` - Charts and analytics
- `LearnerRoadmapView` - Milestones and recommendations
- `LearnerMaterialsView` - Study materials library

#### Faculty
- `FacultyDashboardView` - Stats cards and exam table
- `FacultyExamsView` - CRUD for exams
- `FacultyMaterialsView` - Material upload and management
- `FacultyAnalyticsView` - Student performance analytics

#### Admin
- `AdminDashboardView` - System health, charts, quotas
- `AdminUsersView` - User management with search/filter
- `AdminCohortsView` - Cohort management
- `AdminRAGView` - Document processing status
- `AdminSettingsView` - Platform configuration

## Key Differences from Web App

| Web (Next.js) | iOS (SwiftUI) |
|---------------|---------------|
| Server-side rendering | Client-side only |
| Cookie-based auth | Keychain + Supabase Auth |
| Middleware routing | App-level role routing |
| Recharts | Swift Charts |
| React Context | ObservableObject/EnvironmentObject |
| CSS/Tailwind | Native SwiftUI styling |

## Supabase Integration

The app uses the official `supabase-swift` SDK for:
- **Auth**: `signIn`, `signOut`, `user()`, `session`, auth state listeners
- **Database**: PostgREST queries with type-safe models
- **Realtime**: Postgres changes subscriptions for live updates
- **Storage**: File uploads to `textbooks` bucket

## State Management

- `@MainActor` classes with `@Published` properties
- `ObservableObject` for view models
- `EnvironmentObject` for dependency injection
- SwiftData/Core Data for local persistence (planned)

## Testing

```bash
xcodebuild test -project RAGAssessmentApp.xcodeproj \
  -scheme RAGAssessmentApp \
  -destination 'platform=iOS Simulator,name=iPhone 15'
```

## Deployment

### TestFlight
1. Archive in Xcode (Product → Archive)
2. Distribute via App Store Connect
3. Add internal/external testers

### App Store
1. Configure App Store Connect
2. Submit for review
3. Handle review feedback

## License

Proprietary - DeepCore Prep Assessment Platform

## Support

For issues, contact the development team or check the Supabase documentation for backend-related questions.