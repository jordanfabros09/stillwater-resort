begin;
alter table public.bookings add column if not exists payment_method text check (payment_method in ('cash','gcash','maya','bank'));
alter table public.bookings add column if not exists payment_reference text check (char_length(payment_reference)<=120);
create or replace function public.reserve_room_with_payment(p_room uuid,p_start date,p_end date,p_guests int,p_method text,p_reference text) returns uuid language plpgsql security definer set search_path='' as $$
declare b uuid;
begin
 if auth.uid() is null then raise exception 'Sign in required'; end if;
 if p_method is null or p_method not in ('cash','gcash','maya','bank') or char_length(p_reference)>120 then raise exception 'Invalid payment details'; end if;
 b := public.reserve_room(p_room,p_start,p_end,p_guests);
 update public.bookings set payment_method=p_method,payment_reference=case when p_method='cash' then null else nullif(trim(p_reference),'') end where id=b and user_id=auth.uid();
 return b;
end $$;
revoke all on function public.reserve_room_with_payment(uuid,date,date,int,text,text) from public,anon;
grant execute on function public.reserve_room_with_payment(uuid,date,date,int,text,text) to authenticated;
-- Restore least-privilege grants; existing RLS policies remain in effect.
grant usage on schema public to anon,authenticated;
grant select on public.rooms to anon,authenticated;
grant update(active) on public.rooms to authenticated;
revoke insert,update,delete on public.bookings from anon,authenticated;
grant select on public.bookings to authenticated;
grant update(status,payment_status) on public.bookings to authenticated;
commit;
