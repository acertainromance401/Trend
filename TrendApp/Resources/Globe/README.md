# WAVY Globe Resources

The SwiftUI globe screen loads these resources locally in WKWebView. No CDN,
remote map service, tracking script, or location permission is required.
Only country totals are passed to the renderer; keyword details stay in SwiftUI.

- Three.js 0.160.1 and OrbitControls: MIT, notices in vendor/THREE-LICENSE.txt.
- d3-array 3.2.4 and d3-geo 3.1.1: ISC, notices in vendor/.
- Country boundaries: Natural Earth 1:50m admin-0 countries, v5.1.2,
  https://github.com/nvkelso/natural-earth-vector/tree/v5.1.2.
  Natural Earth data is public domain: https://www.naturalearthdata.com/about/terms-of-use/.

Regenerate the checked-in renderer bundle from the repository root:

```sh
npx --yes esbuild@0.25.11 TrendApp/Resources/Globe/globe.js --bundle --format=iife --minify --alias:three=./TrendApp/Resources/Globe/vendor/three.module.js --outfile=TrendApp/Resources/Globe/globe.bundle.js
```

The globe uses ISO_A2_EH country codes, Natural Earth's label coordinates, and
D3 spherical polygon hit testing. Boundaries represent Natural Earth's map data,
not an assertion about disputed borders. Country totals use device region codes,
not GPS or unique physical visitors. The day key follows the existing app's
local calendar-date convention, not a globally synchronized 24-hour window.

The CloudKit query requires the existing DailySubmission.dateKey Queryable
index. All cursors are processed, review-seed records are excluded, and only
the top five input-count keywords per country are returned to the screen.
Counts are cached for five minutes; explicit refresh bypasses the cache.
Growing global traffic will eventually require server-side country aggregates.