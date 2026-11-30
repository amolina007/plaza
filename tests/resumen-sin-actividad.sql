-- Prueba transaccional: no conserva fixtures ni altera publicaciones reales.
begin;
do $$
declare fecha date := date '1999-01-01'; datos jsonb;
begin
 if exists(select 1 from core.sala_mensajes where creado_en >= fecha::timestamp at time zone 'America/Santiago'
 and creado_en < (fecha+2)::timestamp at time zone 'America/Santiago') then raise exception 'Fecha de fixture ocupada'; end if;
 if core.plaza_dev_generar_resumen(fecha) then raise exception 'Publicó día sin actividad'; end if;
 if core.plaza_dev_generar_resumen(fecha+1) then raise exception 'Publicó segundo día vacío'; end if;
 if not exists(select 1 from core.plaza_dev_resumenes where dia=fecha+1 and canales='[]'::jsonb) then
 raise exception 'No conservó avance del cierre'; end if;
 -- Los resúmenes vacíos anteriores tampoco se presentan en el Feed.
 datos:=core.plaza_dev_feed(100);
 if exists(select 1 from jsonb_array_elements(datos) p where not exists(
 select 1 from jsonb_array_elements(p->'canales') c where (c->>'mensajes')::bigint>0)) then
 raise exception 'El Feed contiene una publicación sin actividad'; end if;
 if has_function_privilege('anon','core.plaza_dev_generar_resumen(date)','execute') then raise exception 'Generador expuesto'; end if;
end $$;
rollback;
