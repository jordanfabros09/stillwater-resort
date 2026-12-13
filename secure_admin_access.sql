-- Run as database owner in Supabase SQL Editor. Review admin membership separately.
begin;
alter table public.admins enable row level security;
alter table public.rooms enable row level security;
alter table public.bookings enable row level security;
revoke all on public.admins from public, anon, authenticated;
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path='' as $$
 select auth.uid() is not null and exists(select 1 from public.admins a where a.user_id=auth.uid())
$$;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to anon, authenticated;
-- Restrictive policies also constrain any existing permissive policies.
drop policy if exists secure_room_read on public.rooms;
create policy secure_room_read on public.rooms as restrictive for select to anon, authenticated using (active or public.is_admin());
drop policy if exists secure_room_update on public.rooms;
create policy secure_room_update on public.rooms as restrictive for update to anon, authenticated using (public.is_admin()) with check (public.is_admin());
drop policy if exists secure_booking_read on public.bookings;
create policy secure_booking_read on public.bookings as restrictive for select to anon, authenticated using (user_id=auth.uid() or public.is_admin());
drop policy if exists secure_booking_update on public.bookings;
create policy secure_booking_update on public.bookings as restrictive for update to anon, authenticated using (public.is_admin()) with check (public.is_admin());
revoke insert, delete on public.rooms from public, anon, authenticated;
revoke update on public.rooms from public, anon, authenticated;
grant select on public.rooms to anon, authenticated;
grant update(price,active) on public.rooms to authenticated;
revoke all on public.bookings from public, anon, authenticated;
grant select on public.bookings to authenticated;
grant update(status,payment_status) on public.bookings to authenticated;
commit;
-- Inspect existing administrators; remove only confirmed unauthorized memberships.
select a.user_id,u.email from public.admins a join auth.users u on u.id=a.user_id;
