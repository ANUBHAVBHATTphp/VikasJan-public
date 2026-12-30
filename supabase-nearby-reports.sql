-- Expose only approximate public report locations for the map.
-- Coordinates are rounded to 2 decimal places; personal and free-text fields
-- are intentionally excluded from this response.
create or replace function public.get_public_complaint_map_locations()
returns table (
  category text,
  severity text,
  status text,
  latitude double precision,
  longitude double precision
)
language sql
stable
security definer
set search_path = ''
as $$
  with parsed_reports as (
    select
      c.category,
      c.severity,
      c.status,
      c.created_at,
      regexp_match(
        c.location,
        'q=([-+]?[0-9]{1,3}([.][0-9]{1,8})?),([-+]?[0-9]{1,3}([.][0-9]{1,8})?)'
      ) as coordinates
    from public.complaints as c
    where c.location like 'https://www.google.com/maps?q=%'
    order by c.created_at desc
    limit 500
  ),
  located_reports as (
    select
      category,
      severity,
      status,
      coordinates[1]::numeric as exact_latitude,
      coordinates[3]::numeric as exact_longitude,
      created_at
    from parsed_reports
    where coordinates is not null
  )
  select
    category,
    severity,
    status,
    round(exact_latitude, 2)::double precision,
    round(exact_longitude, 2)::double precision
  from located_reports
  where exact_latitude between -90 and 90
    and exact_longitude between -180 and 180
  order by created_at desc;
$$;

revoke all on function public.get_public_complaint_map_locations() from public;
grant execute on function public.get_public_complaint_map_locations()
  to anon, authenticated;

notify pgrst, 'reload schema';
