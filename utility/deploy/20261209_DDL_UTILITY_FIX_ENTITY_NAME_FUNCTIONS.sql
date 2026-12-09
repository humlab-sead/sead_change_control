-- Deploy utility: 20261209_DDL_UTILITY_FIX_ENTITY_NAME_FUNCTIONS
/****************************************************************************************************************
  Author        Roger Mähler
  Date          2026-12-09
  Description   Replace sead_utility.singularize_en and sead_utility.table_name_to_entity_name with the working
                versions that the Authority Service used until now.
                table_name_to_entity_name read the undefined name p_table instead of its parameter p_tablename,
                and singularize_en had no rule for 'genera'. Both functions were added to the deployed change
                20190401_DDL_UTILITY_SCHEMA in 2026-02, so this change also gives them to databases that deployed
                that change earlier.
  Issue         https://github.com/humlab-sead/sead_change_control/issues/483
  Prerequisites 
  Reviewer      
  Approver      
  Idempotent    Yes
*****************************************************************************************************************/

BEGIN;

CREATE OR REPLACE FUNCTION sead_utility.singularize_en(
	word text)
    RETURNS text
    LANGUAGE plpgsql
    COST 100
    IMMUTABLE STRICT PARALLEL UNSAFE
AS $BODY$
declare
  w text := lower(word);
begin
  -- hard exceptions (extend if needed)
  if w in ('species','series','news') then
    return w; -- unchanged singular/plural
  end if;
  -- don't touch words ending in -us or -ss (status, genus, class)
  if w ~ '(us|ss)$' then
    return w;
  end if;
  -- families -> family  (consonant + ies)
  if w ~ '[^aeiou]ies$' then
    return regexp_replace(w, 'ies$', 'y');
  end if;
  -- classes/boxes/churches/dishes/oes -> class/box/church/dish/o
  if w ~ '(xes|ches|shes|sses|zes|oes)$' then
    return regexp_replace(w, '(xes|ches|shes|sses|zes|oes)$', 
      case
        when w ~ 'xes$'   then 'x'
        when w ~ 'ches$'  then 'ch'
        when w ~ 'shes$'  then 'sh'
        when w ~ 'sses$'  then 'ss'
        when w ~ 'zes$'   then 'z'
        when w ~ 'oes$'   then 'o'
      end);
  end if;
  -- knives/leaves -> knife/leaf (common -ves rule)
  if w ~ '([aeioulf])ves$' then
    -- crude but useful: shelves -> shelf; leaves -> leaf; knives -> knif(e) → knife
    if w ~ '(?:[^f])ves$' then
      return regexp_replace(w, 'ves$', 'f');     -- leaves→leaf, shelves→shelf
    else
      return regexp_replace(w, 'ves$', 'fe');    -- knives→knife
    end if;
  end if;
  -- genera -> genus
  if w = 'genera' then
    return 'genus';
  end if;
  -- generic trailing -s
  if right(w,1) = 's' then
    return left(w, length(w)-1);
  end if;
  return w;
end;
$BODY$;

CREATE OR REPLACE FUNCTION sead_utility.table_name_to_entity_name(
	p_tablename text)
    RETURNS text
    LANGUAGE plpgsql
    COST 100
    IMMUTABLE STRICT PARALLEL UNSAFE
AS $BODY$
declare
  base   text;         -- without tbl_ prefix
  parts  text[];       -- split on _
  last   text;         -- last token to singularize
  result text;
begin
  base  := regexp_replace(lower(p_tablename), '^tbl_', '');
  parts := string_to_array(base, '_');
  if parts is null or array_length(parts,1) is null then
    return base;
  end if;
  last := parts[array_length(parts,1)];
  parts[array_length(parts,1)] := sead_utility.singularize_en(last);
  result := array_to_string(parts, '_');
  return result;
end;
$BODY$;

COMMIT;
