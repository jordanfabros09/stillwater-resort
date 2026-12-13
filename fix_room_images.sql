begin;
update public.rooms set image = 'https://images.unsplash.com/photo-1449844908441-8829872d2607?w=1000' where name = 'Bamboo Cottage';
update public.rooms set image = 'https://images.unsplash.com/photo-1611892440504-42a792e24d32?w=1000' where name = 'Honeymoon Villa';
commit;
