
create or replace function sead_utility.get_site_name_type(p_site_name text) returns text as $$
begin
    p_site_name := upper(trim(p_site_name));
    return case
        when p_site_name ~ '^RAÄ \d+$' then 'RAÄ nnn'
        when p_site_name ~ '^RAÄ \d+:\d+$' then 'RAÄ nnn:mm'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+$' then 'Abc'
        when p_site_name ~ 'L\d+:\d+' then 'Lnnnn:mmmm'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ RAÄ \d+$' then 'Abc RAÄ nnn'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ RAÄ \d+:\d+$' then 'Abc RAÄ nnn:mm'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ \d+$' then 'Abc nnn'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ \d+:\d+$' then 'Abc nnn:mm'
        when p_site_name ~ '^\d+ [A-ZÅÄÖÁÉÍÓÚ\- ]+$' then 'nnn Abc'
        when p_site_name ~ '^BOTHNIA.+LINE.+$' then 'Bothnia line...'
        when p_site_name ~ '^KV\. [A-ZÅÄÖÁÉÍÓÚ,\- ]+$' then 'Kv. Abc'
        else 'Other'
    end;
end;
$$ language plpgsql;

create or replace function sead_utility.normalize_site_identifier(p_site_name text, p_national_site_identifier text, parish text) returns text as $$
declare
    v_site_type text;
    v_national_site_identifier_type text;
begin
    /*
    -- combinations of types for site_name and national_site_identifier
    select sead_utility.get_site_name_type(s.site_name) as site_name_type, sead_utility.get_site_name_type(s.national_site_identifier) as national_site_identifier_type, count(*)
    from tbl_sites s
    group by sead_utility.get_site_name_type(s.site_name), sead_utility.get_site_name_type(s.national_site_identifier)

    | site_name_type  | national_site_identifier_type | count |
    |-----------------|-------------------------------|-------|
    | nnn Abc         | Other                         | 74    |
    | Abc             | RAÄ nnn:mm                    | 1     |
    | Abc             | Abc nnn                       | 423   |
    | Abc             | Other                         | 1809  |
    | Abc nnn         | RAÄ nnn:mm                    | 2     |
    | Abc             | Abc nnn:mm                    | 4     |
    | Bothnia line... | Abc nnn:mm                    | 5     |
    | Abc nnn:mm      | RAÄ nnn:mm                    | 6     |
    | Abc nnn:mm      | Abc RAÄ nnn:mm                | 1     |
    | Abc nnn         | Abc nnn:mm                    | 3     |
    | Abc RAÄ nnn     | Abc nnn                       | 39    |
    | Abc RAÄ nnn     | Abc nnn:mm                    | 100   |
    | Abc RAÄ nnn     | RAÄ nnn                       | 16    |
    | Other           | Lnnnn:mmmm                    | 1     |
    | Abc nnn         | RAÄ nnn                       | 10    |
    | Abc nnn         | Other                         | 36    |
    | Kv. Abc         | Abc nnn                       | 13    |
    | Abc nnn:mm      | Abc nnn:mm                    | 4     |
    | Abc nnn         | Lnnnn:mmmm                    | 22    |
    | Abc nnn         | Abc RAÄ nnn                   | 5     |
    | Abc RAÄ nnn     | RAÄ nnn:mm                    | 6     |
    | Abc nnn         | Abc RAÄ nnn:mm                | 2     |
    | Abc             | RAÄ nnn                       | 1     |
    | Abc nnn:mm      | RAÄ nnn                       | 2     |
    | Abc nnn:mm      | Abc nnn                       | 1     |
    | Abc             | Lnnnn:mmmm                    | 103   |
    | Abc nnn:mm      | Lnnnn:mmmm                    | 67    |
    | Abc             | Abc RAÄ nnn:mm                | 2     |
    | Abc RAÄ nnn     | Other                         | 14    |
    | Other           | Other                         | 376   |
    | Other           | Abc nnn                       | 182   |
    | Bothnia line... | Other                         | 55    |
    | Abc nnn:mm      | Other                         | 9     |
    | Abc RAÄ nnn:mm  | Abc nnn:mm                    | 5     |
    | Other           | Abc nnn:mm                    | 2     |
    | Abc nnn         | Abc nnn                       | 58    |
    | Abc RAÄ nnn:mm  | RAÄ nnn:mm                    | 3     |

    */
    v_site_type := sead_utility.get_site_name_type(p_site_name);
    v_national_site_identifier_type := sead_utility.get_site_name_type(p_national_site_identifier);
    if v_site_type = 'Other' then
        return p_national_site_identifier;
    end if;
    if v_national_site_identifier_type = 'Other' then
        return p_site_name;
    end if;
    if v_site_type = v_national_site_identifier_type then
        return p_site_name;
    end if;
    if v_site_type = 'Lnnnn:mmmm' then
        return p_site_name;
    end if;
    if v_national_site_identifier_type = 'Lnnnn:mmmm' then
        return p_national_site_identifier;
    end if;

    if v_site_type in ('Abc', 'Abc nnn') and v_national_site_identifier_type in ('Abc nnn', 'Abc nnn:mm', 'Abc RAÄ nnn:mm') then
        return regexp_replace(p_national_site_identifier, 'RAÄ ', '', 'gi');
    end if;
    if v_national_site_identifier_type in ('Abc nnn:mm', 'Abc RAÄ nnn:mm') then
        return regexp_replace(p_national_site_identifier, 'RAÄ ', '', 'gi');
    end if;
    if v_site_type in ('Abc nnn:mm', 'Abc RAÄ nnn:mm') then
        return regexp_replace(p_site_name, 'RAÄ ', '', 'gi');
    end if;
    if v_national_site_identifier_type = 'Abc nnn' then
        return p_national_site_identifier;
    end if;
    if p_site_name is null then
        return regexp_replace(p_national_site_identifier, 'RAÄ ', '', 'gi');
    end if;
    return regexp_replace(p_site_name, 'RAÄ ', '', 'gi');
end;
$$ language plpgsql;

with swedish_sites as (
   select distinct s.site_id, s.site_name, s.national_site_identifier
   FROM tbl_sites s
   JOIN tbl_site_locations sl USING (site_id)
   JOIN tbl_locations l USING (location_id)
   JOIN tbl_location_types is_country
     ON is_country.location_type_id = 1
   WHERE l.location_name = 'Sweden'
), site_location_types as (
    SELECT s.site_id,
           s.site_name,
           sead_utility.get_site_name_type(s.site_name) as site_name_type,
           s.national_site_identifier,
           sead_utility.get_site_name_type(s.national_site_identifier) as national_site_identifier_type,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 1) AS country,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 2) AS sub_country_administrative_region,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 2 and l.location_name like '% socken') AS socken,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 2 and l.location_name like '% län') AS lan,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 2 and l.location_name like '% kommun') AS kommun,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 2 and l.location_name !~ '^.* (län|kommun|socken)$') AS other_administrative_region,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 4) AS settlement,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 7) AS aggregate_non_admin_geographical_region,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 10) AS street_address,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 14) AS historical_administrative_unit,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 18) AS island,
           string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 20) AS unprocessed_bugs_transfer
           -- string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 5) AS continent,
           -- string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 8) AS institution,
           -- string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 9) AS water_body,
           -- string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 16) AS geographical_area,
           -- string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 17) AS archaeological_site,
           -- string_agg(l.location_name, ', ') FILTER (WHERE lt.location_type_id = 19) AS historical_settlement,
    FROM tbl_sites s
    JOIN tbl_site_locations sl USING (site_id)
    JOIN tbl_locations l USING (location_id)
    JOIN tbl_location_types lt USING (location_type_id)
    GROUP BY s.site_id, s.site_name, s.national_site_identifier
    ORDER BY s.site_id
 ), site_with_normalized_identifiers as (
    select sead_utility.normalize_site_identifier(s.site_name, s.national_site_identifier, slt.socken) as normalized_site_identifier,
           slt.*
    from swedish_sites s
    join site_location_types slt using (site_id)
 )
select nsr.lamningsnummer, s.*
from site_with_normalized_identifiers s
left join national_heritage_register.sites_sweden nsr on s.normalized_site_identifier in (nsr.lamningsnummer, nsr.raa_nummer)
where nsr.lamningsnummer is not null;

/*
 select location_name ~ '^.* {län|kommun|socken}$', *
 from tbl_locations
 where location_name ~ '^.* {län|kommun|socken}$'
*/