# WAVY - 2026-10-05 Update

The app is already released, as confirmed by the owner. This document prepares
the next update; it does not claim an upload, review submission, or approval.

## Changes Included

- Today's submission unlocks Rankings, Globe, History, and My log.
- Rankings show the country name and country code used by CloudKit queries.
- Like buttons add visible selected states, heart/count animations, pending
  feedback, and request-scoped haptics. Like rank changes animate row positions.
- Existing likes remain visible while refreshing, with a stale-data warning
  on failure rather than replacing the entire list.
- A new Globe tab provides a rotatable and zoomable local Three.js earth.
- Country polygons use pale-to-deep indigo based on relative daily submissions.
  Boundaries remain visible; selected countries have an illuminated outline.
- The globe viewport is separate from page scrolling.
- Country detail sheets show submission totals and up to five top keywords.
- Active countries opens submission-count standings with shared tie ranks;
  selecting a ranking row opens its country detail sheet.
- Country search, reduced motion, larger text layouts, and 10 UI languages
  are supported. Country means device region, not physical location.

The existing regional default ranking is still submission count, not likes.
Country standings use submissions, not likes or unique physical visitors.
No new location permission, backend schema, or production demo feed was added.

## App Store Connect Fields

Use `app-store-metadata-20261005.json` as a draft for Korean, English (U.S.),
and Japanese. It contains the full proposed values for:

| Field | Action |
| --- | --- |
| What's New | Add the supplied update notes to the new version |
| Description | Replace: add Globe and correct the submission gate |
| Promotional Text | Replace with the supplied Globe-focused text |
| Subtitle | Optional: supplied alternatives highlight the globe |
| Keywords | Optional: supplied alternatives add globe/country terms |
| Review Notes | Replace with the current five-tab review flow |
| Screenshots / Preview | Update to the actual current UI |
| App name / category / support URL | No change proposed |
| Privacy policy URL / age rating / App Privacy | No automatic change; confirm actual data handling remains consistent |

The previous description and review notes allowed History before submission.
That is no longer true and must not remain in this update's metadata.
Do not describe likes as the new default, GPS locations, unique visitor counts,
or worldwide real-time rankings. Globe colors are relative, not fixed thresholds.

## Version And Submission

1. Choose a marketing version newer than the currently released App Store
   version. If the released version is 1.0.0, 1.1.0 is a reasonable option for
   this feature update. Do not reuse an already released version.
2. Set the chosen MARKETING_VERSION and an unused CURRENT_PROJECT_VERSION in
   both project.yml and the Xcode project. Current local settings are 1.0.0 / 13;
   neither setting was automatically incremented by this metadata preparation.
3. Upload and select the matching release build, then use the proposed metadata.
4. Replace screenshots showing the old ranking UI and four-tab navigation.
   Include Globe, selected-country detail, and country standings. Any example
   data must be clearly labeled and must not imply live participation.
5. Confirm the release build can query DailySubmission.dateKey in Production,
   load country details, handle empty countries, and preserve the submission gate.
6. Review the screenshot languages and metadata limits before requesting review.

No App Store Connect fields or release settings were changed remotely.
No new archive, iOS build, installation, or Production CloudKit query was run
for these changes. Swift syntax, existing localization validation, and browser
globe rendering/rotation/country selection checks were performed. These do not
establish iOS compilation or release readiness.