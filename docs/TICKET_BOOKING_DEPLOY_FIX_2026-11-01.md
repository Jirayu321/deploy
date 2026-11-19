# Ticket Booking deployment correction — 2026-11-01

The runner referenced Swarm services that do not exist. Verified the production workflow in each source repository and the live service inventory before changing config/deployments.json.

- Backend: ticketbooking_backend → deedclub_ticket-booking-backend
- Frontend: ticketbooking_frontend → deedclub_deedclub-staff (not deedclub_ticket-booking-system, which is a different application)
- Frontend build arguments: VITE_BACKEND_URL, VITE_API_KEY, VITE_OMISE_PUBLIC_KEY, using the existing frontend local environment. VITE_OMISE_SECRET_KEY is excluded.
- Production API: https://deedclub-staff-backend.appsystemyou.com
- Production frontend: https://deedclub-staff.appsystemyou.com

The deployment config is git-ignored. Frontend build values are browser-visible; do not add server secrets to VITE variables.

Deployment jobs:
- Backend: 20261101022757324-ticket-booking-backend-prod
- Frontend: 20261101022757333-ticket-booking-frontend-prod

Verification: both deployment jobs succeeded; both services report UpdateStatus=completed and 1/1 replicas. Frontend HTTP 200; deployed bundle contains the production API URL and configured browser API key. API root returns 401 without a key and 404 with the configured key (no root route). Login, booking and payment flows were not exercised.
