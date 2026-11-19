# Intouch build versions

`reserveBuildVersion: true` is enabled in the local deployment configuration for
`intouch-frontend-uat` and `intouch-frontend-prod`. Preserve this field when moving
these projects to another runner configuration.

After checkout, the runner imports `scripts/build-version.mjs` from that checkout
and calls the same `reserveGitHub` allocator as CI against the project repository.
GitHub atomically creates `build-version/YY.MM.DD/NNN` tags shared by UAT, PROD,
CI and the runner. Failed builds consume their number; never delete these tags.
The reserved value is logged and passed as Docker's `APP_BUILD_VERSION` build arg.
Reservation errors stop deployment before Docker build; there is no local fallback.

Authentication uses `GH_TOKEN`, then `GITHUB_TOKEN`, then the Git credential helper
for `https://github.com`. It needs repository Contents write permission and access
to create `build-version/*` tags. Tokens are not logged or passed to Docker.
Restart the runner after changing code or environment variables.
