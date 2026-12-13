# Stillwater Resort
React + TypeScript + Vite + Supabase starter. Node 20+ recommended.
1. npm install
2. Copy .env.example to .env and set your Supabase project URL and public anon key (never service role).
3. Run schema.sql once in a new Supabase project's SQL editor.
4. Enable email authentication and configure confirmation redirect URLs in Supabase.
5. Register an admin account normally, confirm email, then run `insert into public.admins(user_id) values ('USER_UUID');` in SQL editor using its Auth user ID. Never expose admin assignment to clients.
6. npm run dev. Production build: npm run build. Configure hosting SPA fallback to index.html.

Public catalog, login/register, date-based reservation requests, personal booking history, admin booking/payment status and listing visibility. Database calculates price and prevents overlapping pending/confirmed bookings. Each listing represents one reservable unit. Payment statuses are manual records, not actual payment processing. Pending requests block dates until cancelled or confirmed. Demo photos are external placeholders. Figma reference could not be accessed; design is original. No live backend or browser testing performed. Test auth, RLS, booking conflicts, admin permissions and date handling before deployment. Customer directory, online payment, cancellation requests, inventory editing and automatic expiration are future extensions.


## Expanded accommodation catalog
The preview and fresh schema now include 11 accommodations. For an existing Supabase project, run only `add_accommodations.sql` in the SQL editor, then refresh the website. Do not rerun schema.sql on an existing database. The migration skips existing matching names and preserves reservations. Prices and external photo URLs are illustrative.

## Payment update
Existing installations: run add_payments.sql in Supabase SQL Editor, then replace src/main.tsx. Manual payment selection only; no gateway or automatic verification. Admin verifies transfers independently before marking paid. Existing bookings retain unspecified payment methods.
