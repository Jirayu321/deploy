# BBBattery memory investigation and safeguards — 2026-10-31

## Evidence

- Affected service: `bb-battery-ai_bb-battery-ai` (frontend), Next.js 15.3.3 on Node 22.23.2.
- Failed container: `664721e29d3f` on DockerSwarmWorker1-NEW. Started 2026-09-19 22:32:55 and stopped 2026-10-31 09:34:07 Asia/Bangkok, after about 41 days.
- Logs show repeated major garbage collections near 3,950–3,960 MB and `Reached heap limit Allocation failed - JavaScript heap out of memory`. Docker records exit 139 and `OOMKilled=false`.
- This establishes V8 heap exhaustion, not a kernel/container OOM kill. No pre-crash heap snapshot exists, so the retained objects and exact leak source cannot be proven retrospectively.
- The previous service had no explicit memory resource limits and no container health check. Restart policy was already `any`, but it did not prevent the prolonged unavailable proxy path after rescheduling; that Nginx routing issue was repaired separately.
- Current replacement originally used approximately 86 MiB. The application is largely static pages with browser-side data fetching; source inspection found no server-side unbounded application Map/timer store. This does not exclude framework/proxy retention or traffic-specific allocation.
- Next.js disk cache was only 75.5 MB. Shared Nginx access logs lack a hostname and no dedicated BBBattery access log exists; traffic around the crash cannot reliably be attributed to BBBattery.

## Prepared changes

- Next.js dependency and lockfile updated from 15.3.3 to 15.5.28, keeping major version 15. This is a framework maintenance update, not proof of a particular leak fix.
- Frontend Node heap ceiling: 1,024 MiB.
- Frontend container memory limit: 1,536 MiB; memory reservation: 128 MiB, persisted in `deploy/bb-battery-ai-prod.yml` for frontend only.
- Health check every 30 seconds, timeout 5 seconds, start period 60 seconds, three failures: fail if PID 1 RSS reaches 896 MiB, or `/search` does not return successful HTTP within 3 seconds. Swarm can replace an unhealthy task before it reaches the old multi-gigabyte failure point. Rapid allocation can still exceed the threshold between checks; heap/container limits bound impact.
- Safeguards were applied to the existing running image first, using start-first update order and rollback on rollout failure. Protected server service-spec backup: `/var/backups/bbbattery-memory-20261031-121604.json` (mode 0600).

## Validation

- Assert-based tests cover healthy RSS, the exact threshold, over-threshold RSS and missing RSS data.
- Production Docker build passed, generating all 21 static pages.
- Local image smoke test: six application pages and all 10 referenced search-page JS/CSS assets returned HTTP 200.
- 1,500 requests with concurrency 5, alternating unique 404 routes and search query URLs: RSS approximately 106 MiB initially, then 122/120/122 MiB after each 500 requests. Health remained healthy. This short test cannot exclude a leak over many days.
- Live safeguard task healthy at 91.53 MiB with a 1.5 GiB container limit; effective V8 heap limit 1,048 MiB including V8 overhead.
- Public `/search`, `/search-battery`, and read-only `/api/master/car-brands/options` returned 200 after safeguards.
- Image pushed with explicit user approval: `ghcr.io/system-you/bb-battery-ai:memory-fix-20261031@sha256:9f775f106b4a9d07074af706b77d411d7cd5e41044bbbb93f0ecbbb7739f73cf`.

## Limits

Authenticated business workflows and long-duration soak testing were not performed. No database changes. Source edits remain uncommitted. Dependency installation reported existing moderate/high advisories; no broad audit-fix or major upgrade was performed in this memory-reliability task.

## Final production deployment

- User explicitly approved GHCR push and frontend deployment.
- New image submitted at 12:17:29 Asia/Bangkok with immutable digest recorded above.
- Production worker DockerSwarmWorker2-NEW reports Next.js 15.5.28, healthy status, and 48.75 MiB / 1.5 GiB shortly after startup.
- External post-deploy checks: root follows redirect to search (200), `/search` 200, `/search-battery` 200, `/api/master/car-brands/options` 200; all 10 search-page JS/CSS assets 200.
- Apichart replacement domain follows login redirect and returns 200. Naturally scheduled Swarm monitor run at 12:19:33 reports OK.
- Temporary local smoke-test container stopped and removed; no application data removed.
- Swarm rollout completed successfully at 12:20:03 Asia/Bangkok; no required rollout work remains.
