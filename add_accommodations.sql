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
