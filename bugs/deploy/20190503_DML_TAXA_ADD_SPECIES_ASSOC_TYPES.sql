-- Deploy bugs: 20190503_DML_TAXA_ADD_SPECIES_ASSOC_TYPES

/****************************************************************************************************************
  Author        Roger Mähler
  Date          2019-05-03
  Description   Add new association type names to accomodate Bugs import
  Issue         https://github.com/humlab-sead/sead_change_control/issues/226
  Prerequisites
  Reviewer
  Approver
  Idempotent    Yes
  Notes
*****************************************************************************************************************/

begin;
do $$
begin
    begin
        perform sead_utility.sync_sequences('public', 'tbl_species_association_types', 'association_type_id');

        with new_species_association_types(association_type_id, association_type_name) as (
            values
                (96, 'dung in burrows parasitised by'),
                (98, 'found in same log as'),
                (97, 'found breeding in same log as'),
                (100, 'in same habitat as?'),
                (101, 'in same habitat, but not in burials, as'),
                (104, 'in same pools as'),
                (106, 'in same upland habitat as'),
                (107, 'in same upland pools as'),
                (108, 'in same wood as'),
                (112, 'is kleptoparasitic in burrows of'),
                (113, 'is kleptoparasitic in nests of'),
                (114, 'is kleptoparasitic on'),
                (115, 'is kleptoparasitised by'),
                (116, 'is loosely associated with'),
                (119, 'predated on by'),
		        (105, 'in same streams as'),
		        (103, 'in same ponds as'),
		        (111, 'is found with'),
		        (117, 'is predated in nests by'),
		        (109, 'in similar woodland pools as'),
		        (102, 'in same log as'),
		        (120, 'pupae parasitized by?'),
		        (99, 'inquiline with?'),
		        (118, 'on burnt ground with'),
		        (110, 'is endoparasite of pupae of')
        )
        insert into tbl_species_association_types (association_type_id, association_type_name, date_updated)
            select n.association_type_id, association_type_name, '2019-12-20 13:45:51.442946+00'
            from new_species_association_types n
            left join tbl_species_association_types x using (association_type_name)
            where x.association_type_id is null
            order by association_type_name;

        update tbl_species_association_types set association_type_name = 'has undefined association with' where association_type_name = 'undefined association with';
        update tbl_species_association_types set association_type_name = 'inquiline with' where association_type_name = 'inquiline';
        update tbl_species_association_types set association_type_name = 'found around nests of' where association_type_name = 'around nests of';
        update tbl_species_association_types set association_type_name = 'swarms with' where association_type_name = 'Swarming';
        update tbl_species_association_types set association_type_name = 'is cuckoo parasite in burrows of' where association_type_name = 'cuckoo parasite in burrows of';
        update tbl_species_association_types set association_type_name = 'is semi-parasitic with' where association_type_name = 'semi-parasitic with';
        update tbl_species_association_types set association_type_name = 'is parasite of' where association_type_name = 'parasite of';

        perform sead_utility.sync_sequences('public', 'tbl_species_association_types', 'association_type_id');

    exception when sqlstate 'GUARD' then
        raise notice 'ALREADY EXECUTED';
    end;

end $$;
commit;
