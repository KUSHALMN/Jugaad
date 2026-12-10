# Changelog

All notable changes to the **Jugaad** platform will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.9.0] - 2026-12-10
### Changed
- **Animated Hero Offer Carousel**: Upgraded `TodaysOfferBanner` into a 3-slide auto-advancing promo carousel with story-style progress pills, rotating curved text stamp, `₹199 → ₹0` price reveal, dark studio-curtain `20 Minutes` arrival slide, and kinetic service category switcher.
- **Admin Ops Dashboard**: Updated `JugaadOpsDashboard.jsx` and `index.css` styling and layout refinements.
- **Dev Watcher**: Updated `scripts/watch_flutter.py` configuration.

---

## [1.8.0] - 2026-11-25
### Added
- **User Account Profile Redesign**: Upgraded `UserPortalScreen` with soft-mint hero card, Mysuru cityscape watermark, avatar camera edit badge, `Edit Profile` pill, and `Total Bookings` / `Your Rating` KPI cards.
- **Rich Portal Selector Cards**: Replaced flat segmented bar with interactive dual-card switcher (`User Portal` active emerald card + `Worker Portal` card).
- **Actionable My Bookings Empty State**: Added `View all →` header link and empty-state card featuring `Find & Book a Service` CTA button.
- **Automated Widget Tests**: Added `user_profile_redesign_test.dart` covering profile hero KPIs, portal switching callback, and bookings empty-state CTA.

---

## [1.7.0] - 2026-11-25
### Added
- **Jugaad Experts Directory Redesign**: Elevated `WorkerListScreen` with dual-tone brand header, live KPI trust pills (`120+ Verified Workers`, `4.8 ★ Avg. Rating`, `24/7 Service Available`), and responsive mobile/desktop layout.
- **Integrated City Filter & Icon Chips**: Added Mysuru/Bengaluru city selector inside the search bar and dedicated category icons across all filter chips.
- **Action-Driven Expert Cards**: Redesigned `_WorkerCard` with category-themed illustration badges, icon skill chips, bold `₹rate/hr` pricing, emerald `Book Now >` CTA, and 1-tap call button (`📞`).
- **Automated Widget Tests**: Added `jugaad_experts_redesign_test.dart` verifying header KPIs, city selector, icon chips, and card action controls.

---

## [1.6.0] - 2026-11-25
### Added
- **30s Video Diagnosis UI Redesign**: Modernized 30-second diagnosis hero card replacing legacy circular avatars with high-contrast pastel issue cards (AC Leaking, Fan Humming, Low Tap Water, MCB Tripping, Geyser Cold).
- **Tactile Camera & Slate Controls**: Added royal blue video camera trigger badge, verified emerald `GUIDES` indicator, and `30s` playback pill with instant AI video recording modal.
- **Multilingual Subtitle Support**: Added Kannada (`ಕನ್ನಡ`), Hindi (`हिंदी`), and English localized strings for diagnosis walkthroughs and descriptions.
- **Automated Widget Test Suite**: Integrated comprehensive widget tests in `video_diagnosis_redesign_test.dart` verifying all 5 issue cards, layout responsive rendering, and bottom sheet interactions.

---

## [1.5.0] - 2026-10-27
### Fixed
- **Google Play Services OAuth Certificate Alignment**: Configured Android Gradle `debug` build type to sign with production release keystore (`jugaad-release-key.jks`) matching registered Firebase / Google Cloud SHA-1 and SHA-256 fingerprints, eliminating `ApiException: 10`.
- **ProGuard / R8 Obfuscation Rules**: Added keep rules for `com.google.android.gms.auth.api.**` and `signin.**` preventing minification stripping during production builds.
- **Client Auth Flow Hardening**: Added explicit `email` and `profile` OAuth scopes, session cleanup with `signOut()` before login, and strict token presence assertions in `AuthService`.
- **Mobile UI Alignment & Center Brand Lockup**: Restructured top app bar using centered `Stack` on `LoginScreen` and `RoleSelectScreen` to prevent asymmetric shifts caused by `spaceBetween`.
- **Responsive Headlines & Non-Breaking Typography**: Adapted auth headlines to scale down smoothly on mobile screens with non-breaking `WidgetSpan` brand lockup preventing "Jugaad" from breaking across lines.
- **Trust Shield Vertical Alignment**: Restructured mobile trust props into a unified container with `Expanded` text columns, ensuring all category icons vertically align.
- **Worker Bottom Navigation Labels**: Added missing text labels and micro-indicators to Worker portal bottom navigation bar tabs.
- **Onboarding Signature Branding**: Updated onboarding header to use signature dual-color `JUG`/`AAD` brand typography.
- **Backend Tracking Telemetry Bounds**: Added strict latitude/longitude boundary checks (`-90..90`, `-180..180`) on public live worker telemetry polling.

---

## [1.4.0] - 2026-09-17
### Added
- **Multi-City & Division Geospatial Registry**: Comprehensive division-level bounding boxes and centroids for all divisions of Mysuru, Bengaluru, Mandya, Hassan, Hubli-Dharwad, Mangaluru, and dynamic upcoming expansion cities.
- **Citywide High-Rated Fallback Engine**: When no workers are available in a local neighborhood/division, the search engine automatically surfaces verified top-rated specialists (sorted by rating DESC, total completed jobs DESC) across the entire city.
- **Customer Region Busy Advisory**: Dynamic advisory messaging alerting customers when workers in their division are busy and enabling direct booking of top-rated citywide specialists.
- **Flutter UI Banners & Badges**: Integrated high-demand region advisory cards and "Top-Rated" badges across `WorkerSearchScreen`, `MatchingScreen`, and `WorkerListScreen`.
- **Automated Test Suite**: 7 comprehensive test suites in `test_universal_search_engine.py` validating division resolution, fallback contracts, and customer advisory messaging.

---

## [1.3.0] - 2026-09-01
### Added
- Response-level GZip compression (`GZipMiddleware`) for FastAPI responses reducing mobile payload sizes by 60–80%.
- In-memory TTL caching with write-through invalidation for service catalogs and platform configurations.
- Vite 8 / Rolldown manual chunk splitting for vendor modules (React, Supabase, Lucide) for optimal dashboard caching.
- Android JVM `largeHeap` configuration to eliminate OOM risks during media decoding.

### Fixed & Optimized
- Eliminated 60 FPS root-level widget rebuilds on `UserHomeScreen` and `WorkerHomeScreen` by isolating typewriter & particle animation timers into self-contained `RepaintBoundary` widgets.
- Resolved memory leaks and ticker lifecycle leaks across `MatchingScreen`, `TrackingScreen`, and `ActiveJobScreen` with full `dispose()` implementations.
- Implemented `BouncingScrollPhysics` and `cacheExtent: 500.0` with `RepaintBoundary` on `ServicesGridScreen` and `WorkerSearchScreen` for buttery 60/120Hz scrolling.

---

## [1.2.0] - 2026-08-26
### Added
- Comprehensive multi-portal documentation in `README.md` for User, Worker, and Admin systems.
- Docker containerization support for all 9 backend microservices.
- Multi-stage GitHub Actions CI/CD pipeline with build and code validation.
- Live platform configuration endpoints (`/v1/platform/config`) for dynamic surge fees and dispatch radius.

### Fixed
- Replaced client-side worker approval direct mutations with secure backend endpoints (`/v1/workers/{id}/approve`).
- Synchronous GoRouter redirect bridging with Riverpod `_AuthRefreshListenable` to eliminate redirect cycles.
- Flutter Web canvas bootloader with instant fadeout and dark/light splash screen animation timings.

---

## [1.1.0] - 2026-06-26
### Added
- Real-time online worker streaming in User Portal with dynamic category chips.
- Worker KYC 3-step registration wizard with Aadhaar image upload and verification queue.
- React Admin Operations Console with live KPI telemetry and KYC document review.

---

## [1.0.0] - 2026-05-23
### Added
- Initial release of Jugaad Hyperlocal Platform.
- PostGIS spatial radius queries for fast local worker matching.
- Firebase Authentication and Razorpay payment gateway integration.
