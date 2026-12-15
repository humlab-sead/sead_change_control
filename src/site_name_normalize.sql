
-- Classifies a site name or national site identifier by its shape (used for profiling, not for matching).
-- Returns 'Empty' for NULL, blank and the literal text 'NULL'.
create or replace function sead_utility.get_site_name_type(p_site_name text) returns text as $$
begin
    p_site_name := upper(trim(nullif(p_site_name, 'NULL')));
    if p_site_name is null or p_site_name = '' then
        return 'Empty';
    end if;
    -- a trailing '?' only marks an uncertain number
    p_site_name := regexp_replace(p_site_name, '\s*\?$', '');
    return case
        when p_site_name ~ '\mL\d+:\d+' then 'Lnnnn:mmmm'
        when p_site_name ~ '^\d+$' then 'nnn'
        when p_site_name ~ '^\d+\s*:\s*\d+$' then 'nnn:mm'
        when p_site_name ~ '^RAÄ \d+$' then 'RAÄ nnn'
        when p_site_name ~ '^RAÄ \d+\s*:\s*\d+$' then 'RAÄ nnn:mm'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+$' then 'Abc'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ RAÄ \d+$' then 'Abc RAÄ nnn'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ RAÄ \d+\s*[:_]\s*\d+$' then 'Abc RAÄ nnn:mm'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ \d+$' then 'Abc nnn'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ \d+\s*[:_]\s*\d+$' then 'Abc nnn:mm'
        when p_site_name ~ '^[A-ZÅÄÖÁÉÍÓÚ\- ]+ (RAÄ )?\d+(\s*[:_]\s*\d+)?(\s*(;|\+)\s*([A-ZÅÄÖÁÉÍÓÚ\- ]+ )?(RAÄ )?\d+(\s*[:_]\s*\d+)?)+$' then 'List of Abc nnn[:mm]'
        when p_site_name ~ '^\d+ [A-ZÅÄÖÁÉÍÓÚ\- ]+$' then 'nnn Abc'
        when p_site_name ~ '^BOTHNIA.+LINE.+$' then 'Bothnia line...'
        when p_site_name ~ '^MHM ?\d+' then 'MHM nnnnn'
        when p_site_name ~ '^KV\. [A-ZÅÄÖÁÉÍÓÚ,\- ]+$' then 'Kv. Abc'
        else 'Other'
    end;
end;
$$ language plpgsql immutable;

drop function if exists sead_utility.normalize_site_identifier(text, text, text);

-- Returns every RAÄ reference found in site_name and national_site_identifier, as an array of match keys.
--
--   * 'Lnnnn:mmmm'                  lämningsnummer, found anywhere in either field, returned first
--   * '<Socken> nnn' or '<Socken> nnn:mm'   raa_nummer; 'Raä ' is removed, '_' and ' :' are read as ':',
--                                   the socken is written with initial capitals (match with lower() on both sides)
--   * 'Raä nnn[:mm]' or 'nnn[:mm]'  has no socken in the text: p_socken is put in front when it is exactly one
--                                   socken (a ' socken' suffix is removed). With none or several sockens,
--                                   the bare 'nnn[:mm]' is returned.
--   * 'A nnn; B nnn' or 'A nnn + nnn'  one key per item
--
-- A key without ':mm' is dropped when the same text has the same key with ':mm'.
-- Keys from national_site_identifier come before keys from site_name. Returns an empty array if nothing is found.
-- Does not look anything up in the database.
create or replace function sead_utility.normalize_site_identifier(p_site_name text, p_national_site_identifier text, p_socken text)
returns text[] as $$
declare
    v_socken text;
    v_value text;
    v_item text;
    v_match text[];
    v_lamningsnummer text[] := '{}';
    v_keys text[] := '{}';
    v_result text[] := '{}';
    v_parish text;
    v_key text;
begin
    /*
    -- combinations of types for site_name and national_site_identifier
    select sead_utility.get_site_name_type(s.site_name) as site_name_type, sead_utility.get_site_name_type(s.national_site_identifier) as national_site_identifier_type, count(*)
    from tbl_sites s
    group by sead_utility.get_site_name_type(s.site_name), sead_utility.get_site_name_type(s.national_site_identifier)

    (The counts previously listed here were produced with the older classifier, which had no 'Empty', 'nnn', 'nnn:mm',
     'List of ...' and 'MHM' types; re-run the query for current counts.)
    */

    -- one single socken is usable as the parish for numbers written without parish
    if p_socken is not null and position(',' in p_socken) = 0 then
        v_socken := nullif(trim(regexp_replace(p_socken, '\s+socken$', '', 'i')), '');
    end if;

    foreach v_value in array array[p_national_site_identifier, p_site_name] loop
        v_value := nullif(trim(nullif(v_value, 'NULL')), '');
        continue when v_value is null;

        -- lämningsnummer, e.g. L1991:4570
        for v_match in select regexp_matches(upper(v_value), '\mL\d{4,}:\d+', 'g') loop
            v_lamningsnummer := v_lamningsnummer || v_match[1];
        end loop;

        -- raa_nummer: split lists like 'Nätra 307; Nätra 318' and 'Hogdal 444 + 445'
        foreach v_item in array regexp_split_to_array(v_value, '\s*(;|\+)\s*') loop
            v_item := trim(v_item);
            v_item := regexp_replace(v_item, '\s*\?$', '');                        -- uncertain number
            v_item := regexp_replace(v_item, '(\d)\s*[_:]\s*(\d)', '\1:\2', 'g');  -- '44_1', '14 :1' -> '44:1', '14:1'
            v_item := regexp_replace(v_item, '(^|\s)raä\s+', '\1', 'gi');          -- 'Slöinge Raä 114' -> 'Slöinge 114'
            if v_item ~ '^L\d' or position(',' in v_item) > 0 then
                continue;
            end if;
            v_match := regexp_match(v_item, '^(.*[^\s\d:])?\s*(\d+)(:\d+)?$');
            if v_match is null then
                continue;
            end if;
            v_parish := coalesce(nullif(initcap(trim(v_match[1])), ''), v_socken);
            v_key := case when v_parish is null then '' else v_parish || ' ' end || v_match[2] || coalesce(v_match[3], '');
            if not v_key = any(v_keys) then
                v_keys := v_keys || v_key;
            end if;
        end loop;
    end loop;

    v_result := (select coalesce(array_agg(distinct x), '{}') from unnest(v_lamningsnummer) x);

    -- keep the order of discovery, drop 'X nnn' when 'X nnn:mm' is also present
    foreach v_key in array v_keys loop
        if v_key !~ ':' and exists (select 1 from unnest(v_keys) o where o like v_key || ':%') then
            continue;
        end if;
        v_result := v_result || v_key;
    end loop;
    return v_result;
end;
$$ language plpgsql immutable;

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
 ), site_keys as (
    -- one row per match key; a site with a list of RAÄ numbers gets several rows
    select slt.site_id, k.key
    from swedish_sites s
    join site_location_types slt using (site_id)
    cross join lateral unnest(sead_utility.normalize_site_identifier(s.site_name, s.national_site_identifier, slt.socken)) as k(key)
 ), matches as (
    -- 1. lämningsnummer, 2. raa_nummer written exactly, 3. raa_nummer where SEAD has no ':mm' (may match several rows)
    select sk.site_id, sk.key, nsr.lamningsnummer, nsr.raa_nummer, 'lamningsnummer' as match_type
    from site_keys sk
    join national_heritage_register.sites_sweden nsr on nsr.lamningsnummer = sk.key
    union all
    select sk.site_id, sk.key, nsr.lamningsnummer, nsr.raa_nummer, 'raa_nummer'
    from site_keys sk
    join national_heritage_register.sites_sweden nsr on lower(nsr.raa_nummer) = lower(sk.key)
    union all
    select sk.site_id, sk.key, nsr.lamningsnummer, nsr.raa_nummer, 'raa_nummer without :mm'
    from site_keys sk
    join national_heritage_register.sites_sweden nsr on lower(split_part(nsr.raa_nummer, ':', 1)) = lower(sk.key)
    where sk.key !~ ':' and sk.key !~ '^L'
 )
select m.lamningsnummer, m.raa_nummer, m.match_type, m.key as matched_key, slt.*
from matches m
join site_location_types slt using (site_id)
order by slt.site_id, m.match_type;

-- Sites with no match key at all (nothing to reconcile on; check these by hand)
-- select s.site_id, s.site_name, s.national_site_identifier
-- from tbl_sites s
-- where cardinality(sead_utility.normalize_site_identifier(s.site_name, s.national_site_identifier, null)) = 0;

/*
 select location_name ~ '^.* {län|kommun|socken}$', *
 from tbl_locations
 where location_name ~ '^.* {län|kommun|socken}$'
*/