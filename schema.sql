create extension if not exists btree_gist;
create table public.admins(user_id uuid primary key references auth.users(id));
create function public.is_admin() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.admins where user_id=auth.uid()) $$;
alter table public.admins enable row level security;
create table public.rooms(id uuid primary key default gen_random_uuid(),name text not null,description text not null,price numeric not null check(price>0),capacity int not null check(capacity>0),image text not null,active boolean not null default true);
create table public.bookings(id uuid primary key default gen_random_uuid(),user_id uuid not null references auth.users(id),room_id uuid not null references public.rooms(id),check_in date not null,check_out date not null,guests int not null check(guests>0),total numeric not null check(total>0),status text not null default 'pending' check(status in ('pending','confirmed','cancelled','completed')),payment_status text not null default 'unpaid' check(payment_status in ('unpaid','paid','refunded')),created_at timestamptz default now(),check(check_out>check_in),exclude using gist(room_id with =,daterange(check_in,check_out,'[)') with &&) where(status in ('pending','confirmed')));
alter table public.rooms enable row level security;alter table public.bookings enable row level security;
create policy room_read on public.rooms for select using(active or public.is_admin());
create policy room_admin on public.rooms for all using(public.is_admin()) with check(public.is_admin());
create policy booking_read on public.bookings for select using(user_id=auth.uid() or public.is_admin());
create policy booking_admin on public.bookings for update using(public.is_admin()) with check(public.is_admin());
revoke all on public.admins from anon,authenticated;
revoke all on public.bookings from anon,authenticated;grant select on public.bookings to authenticated;grant update(status,payment_status) on public.bookings to authenticated;
create function public.reserve_room(p_room uuid,p_start date,p_end date,p_guests int) returns uuid language plpgsql security definer set search_path='' as $$ declare r public.rooms; b uuid; begin if auth.uid() is null then raise exception 'Sign in required';end if; select * into r from public.rooms where id=p_room and active for share; if not found or p_start is null or p_end is null or p_guests is null or p_start<current_date or p_end<=p_start or p_guests<1 or p_guests>r.capacity then raise exception 'Invalid reservation details';end if; insert into public.bookings(user_id,room_id,check_in,check_out,guests,total) values(auth.uid(),p_room,p_start,p_end,p_guests,r.price*(p_end-p_start)) returning id into b;return b;exception when exclusion_violation then raise exception 'These dates are already reserved';end $$;
revoke all on function public.reserve_room(uuid,date,date,int) from public;grant execute on function public.reserve_room(uuid,date,date,int) to authenticated;
insert into public.rooms(name,description,price,capacity,image) values ('The Garden Suite','Quiet mornings surrounded by tropical greens.',3500,2,'https://images.unsplash.com/photo-1611892440504-42a792e24d32?w=1000'),('Poolside Villa','A private retreat steps from the water.',6500,4,'https://images.unsplash.com/photo-1571896349842-33c89424de2d?w=1000'),('Family Pavilion','Space to reconnect.',8500,6,'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=1000');

-- Add eight accommodations without changing existing rooms or bookings.
-- Run in the Supabase SQL editor of an existing installation.
begin;
lock table public.rooms in share row exclusive mode;
insert into public.rooms(name,description,price,capacity,image)
select v.name,v.description,v.price,v.capacity,v.image
from (values
('Standard Deluxe Room','A comfortable hideaway with a king bed and modern essentials.',2500,2,'https://images.unsplash.com/photo-1566665797739-1674de7a421a?w=1000'),
('Ocean View Suite','Wake up to sweeping coastal views and a private balcony.',5500,2,'https://images.unsplash.com/photo-1618773928121-c32242e63f39?w=1000'),
('Bamboo Cottage','A nature-inspired cottage for a peaceful tropical escape.',3000,3,'https://images.unsplash.com/photo-1449844908441-8829872d2607?w=1000'),
('Honeymoon Villa','An intimate retreat for two with a romantic outdoor lounge.',7500,2,'https://images.unsplash.com/photo-1611892440504-42a792e24d32?w=1000'),
('Private Pool Villa','Enjoy your own pool and generous space for family and friends.',12000,6,'https://images.unsplash.com/photo-1613490493576-7fde63acd811?w=1000'),
('Glamping Tent','Sleep close to nature with comfortable bedding and a cozy deck.',2000,2,'https://images.unsplash.com/photo-1504280390367-361c6d9f38f4?w=1000'),
('Barkada Cabin','A spacious group retreat for shared meals and memorable nights.',9500,10,'https://images.unsplash.com/photo-1449844908441-8829872d2607?w=1000'),
('Presidential Villa','An expansive premium retreat for large groups and special occasions.',18000,12,'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=1000')
) as v(name,description,price,capacity,image)
where not exists (select 1 from public.rooms r where r.name=v.name);
commit;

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
