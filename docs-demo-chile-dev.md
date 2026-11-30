# Demo en Chile (dev)

Las 24 identidades verificadas de la cohorte `convergencia_24_v1` pertenecen a Chile en `core.demo_sala_miembros_dev`. La tabla no se expone directamente. Core del portal dev consulta `mis_salas_demo_dev` e `integrantes_sala_demo_dev`, y Plaza consulta `plaza_dev_explorar_demo_chile`. Los perfiles se muestran con la etiqueta Demo; bloqueos y expulsiones se respetan. No se escriben membresías de producción ni mensajes ficticios; no se incrementan métricas de actividad.

Verificación: `tests/demo-chile.sql` usa rollback y comprueba cohorte, cantidad, permisos y lista autenticada. El adaptador y el montaje tienen pruebas en el repositorio central.
