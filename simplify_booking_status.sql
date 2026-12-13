begin;
lock table public.bookings in access exclusive mode;
-- Pending and confirmed already block overlapping dates. Preserve that protection.
update public.bookings set status='pending' where status='confirmed';
alter table public.bookings drop constraint if exists bookings_status_check;
alter table public.bookings add constraint bookings_status_check check (status in ('pending','completed','cancelled'));
-- Keep existing exclusion constraint and availability RPC: both already include pending.
alter table public.bookings enable row level security;
drop policy if exists secure_booking_read on public.bookings;
create policy secure_booking_read on public.bookings as restrictive for select to anon, authenticated using (user_id=auth.uid() or public.is_admin());
commit;
