begin;
do $$ begin
 if (select count(*) from core.demo_sala_miembros_dev)<>24 then raise exception 'Faltan demo'; end if;
 if exists(select 1 from core.demo_sala_miembros_dev d join core.salas s on s.id=d.sala_id where s.slug<>'chile') then raise exception 'Sala incorrecta'; end if;
 if exists(select 1 from core.demo_sala_miembros_dev d join auth.users u on u.id=d.usuario_id where u.raw_app_meta_data->>'is_demo'<>'true' or u.raw_app_meta_data->>'demo_cohort'<>'convergencia_24_v1') then raise exception 'Identidad no demo'; end if;
 if has_table_privilege('anon','core.demo_sala_miembros_dev','select') or has_table_privilege('authenticated','core.demo_sala_miembros_dev','insert') then raise exception 'Tabla expuesta'; end if;
 if has_function_privilege('anon','core.integrantes_sala_demo_dev(uuid)','execute') then raise exception 'Roster anónimo'; end if;
end $$;
select set_config('request.jwt.claim.sub',(select id::text from core.perfiles where alias='00'),true);
set local role authenticated;
do $$ begin
 if (select count(*) from core.integrantes_sala_demo_dev('50bcfd63-f2d2-46c5-a1b8-2c5252cfda32') where es_demo)<>24 then raise exception 'Lista incompleta'; end if;
 if (select total_miembros from core.mis_salas_demo_dev() where slug='chile')<>(select total_miembros+24 from core.mis_salas() where slug='chile') then raise exception 'Conteo incorrecto'; end if;
end $$;
rollback;
