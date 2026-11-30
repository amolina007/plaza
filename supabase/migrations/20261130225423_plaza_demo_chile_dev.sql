-- Membresías exclusivas de la vista dev. No escribe core.sala_miembros.
create table core.demo_sala_miembros_dev (
 sala_id uuid not null references core.salas(id),
 usuario_id uuid not null references core.demo_identidades(identidad_id),
 unido_en timestamptz not null default now(),
 primary key(sala_id,usuario_id),
 check(sala_id='50bcfd63-f2d2-46c5-a1b8-2c5252cfda32'::uuid)
);
alter table core.demo_sala_miembros_dev enable row level security;
revoke all on core.demo_sala_miembros_dev from public,anon,authenticated;
insert into core.demo_sala_miembros_dev(sala_id,usuario_id)
 select s.id,d.identidad_id from core.demo_identidades d
 join auth.users u on u.id=d.identidad_id
 cross join core.salas s
 where s.slug='chile' and s.activa and s.tipo='publica'
 and u.raw_app_meta_data->>'is_demo'='true'
 and u.raw_app_meta_data->>'demo_cohort'='convergencia_24_v1'
 and u.raw_app_meta_data->>'demo_key'=d.clave
 on conflict do nothing;

create function core.mis_salas_demo_dev()
returns table(sala_id uuid,slug text,nombre text,descripcion text,soy_miembro boolean,visibilidad text,total_miembros integer,unido_en timestamptz)
language sql stable security definer set search_path=pg_catalog as $$
 select b.sala_id,b.slug,b.nombre,b.descripcion,(b.soy_miembro or yo.usuario_id is not null),coalesce(b.visibilidad,case when yo.usuario_id is not null then 'publico' end),
 b.total_miembros+(select count(*)::int from core.demo_sala_miembros_dev d
 where d.sala_id=b.sala_id and not exists(select 1 from core.sala_miembros m where m.sala_id=d.sala_id and m.usuario_id=d.usuario_id)
 and not exists(select 1 from core.sala_expulsiones e where e.sala_id=d.sala_id and e.usuario_id=d.usuario_id)),coalesce(b.unido_en,yo.unido_en)
 from core.mis_salas() b left join core.demo_sala_miembros_dev yo on yo.sala_id=b.sala_id and yo.usuario_id=auth.uid() where auth.uid() is not null and core.revision_acceso_actual() and core.privacidad_acceso_sesion();
$$;
revoke all on function core.mis_salas_demo_dev() from public,anon;
grant execute on function core.mis_salas_demo_dev() to authenticated;

create function core.integrantes_sala_demo_dev(p_sala_id uuid)
returns table(usuario_id uuid,alias text,avatar_path text,es_amigo boolean,soy_yo boolean,es_demo boolean)
language sql stable security definer set search_path=pg_catalog as $$
 with miembros as (
 select b.*,exists(select 1 from core.demo_sala_miembros_dev d where d.sala_id=p_sala_id and d.usuario_id=b.usuario_id) es_demo
 from core.integrantes_sala(p_sala_id) b
 union all
 select p.id,p.alias,p.avatar_path,core.son_amigos(auth.uid(),p.id),p.id=auth.uid(),true
 from core.demo_sala_miembros_dev d join core.perfiles p on p.id=d.usuario_id
 where d.sala_id=p_sala_id and not core.revision_inactiva(p.id)
 and not core.hay_bloqueo(auth.uid(),p.id)
 and not exists(select 1 from core.sala_expulsiones e where e.sala_id=d.sala_id and e.usuario_id=d.usuario_id)
 and not exists(select 1 from core.integrantes_sala(p_sala_id) b where b.usuario_id=p.id)
 ) select * from miembros where auth.uid() is not null
 and core.revision_acceso_actual() and core.privacidad_acceso_sesion()
 and core.puedo_ver_sala(p_sala_id) and not core.sala_expulsado(p_sala_id)
 order by soy_yo desc,alias limit 200;
$$;
revoke all on function core.integrantes_sala_demo_dev(uuid) from public,anon;
grant execute on function core.integrantes_sala_demo_dev(uuid) to authenticated;

create function core.plaza_dev_explorar_demo_chile() returns jsonb
language sql stable security definer set search_path=pg_catalog as $$
 select coalesce(jsonb_agg(c || jsonb_build_object('integrantes',
 (c->>'integrantes')::bigint+(select count(*) from core.demo_sala_miembros_dev d
 where d.sala_id=(c->>'id')::uuid
 and not exists(select 1 from core.sala_miembros m where m.sala_id=d.sala_id and m.usuario_id=d.usuario_id)
 and not exists(select 1 from core.sala_expulsiones e where e.sala_id=d.sala_id and e.usuario_id=d.usuario_id))) order by c->>'nombre'),'[]'::jsonb)
 from jsonb_array_elements(core.plaza_dev_explorar_actividad()) c;
$$;
revoke all on function core.plaza_dev_explorar_demo_chile() from public;
grant execute on function core.plaza_dev_explorar_demo_chile() to anon,authenticated;
