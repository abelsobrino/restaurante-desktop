-- SOLO LECTURA. Ejecutar en SQL Editor y exportar todas las filas como CSV.
-- No devuelve credenciales ni datos de clientes; devuelve definiciones SQL (revise antes de compartir).
WITH defs AS (
 SELECT 'FUNCION' AS tipo, p.oid::regprocedure::text AS objeto, pg_get_functiondef(p.oid) AS definicion
 FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
 WHERE n.nspname='public' AND p.prokind='f' AND (
 p.proname ~* 'stock|inventario|pedido|catalogo|receta|produccion|cancel|revers' OR
 p.oid IN (SELECT tgfoid FROM pg_trigger WHERE NOT tgisinternal AND tgrelid IN
 ('public.pedido_detalles'::regclass,'public.pedidos'::regclass,'public.plato_stock_diario'::regclass,'public.plato_ingredientes'::regclass)))
 UNION ALL SELECT 'TRIGGER',t.tgrelid::regclass::text||'.'||t.tgname,pg_get_triggerdef(t.oid)||' | enabled='||t.tgenabled
 FROM pg_trigger t WHERE NOT t.tgisinternal AND t.tgrelid IN
 ('public.pedido_detalles'::regclass,'public.pedidos'::regclass,'public.plato_stock_diario'::regclass,'public.plato_ingredientes'::regclass)
 UNION ALL SELECT 'VISTA',c.oid::regclass::text,pg_get_viewdef(c.oid,true) FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
 WHERE n.nspname='public' AND c.relkind='v' AND c.relname ~ 'stock|carta|plato'
 UNION ALL SELECT 'CONSTRAINT',conrelid::regclass::text||'.'||conname,pg_get_constraintdef(oid) FROM pg_constraint WHERE conrelid IN
 ('public.pedido_detalles'::regclass,'public.plato_stock_diario'::regclass,'public.plato_familia_variantes'::regclass,'public.plato_ingredientes'::regclass,'public.plato_stock_movimientos'::regclass)
 UNION ALL SELECT 'INDICE',tablename||'.'||indexname,indexdef FROM pg_indexes WHERE schemaname='public' AND tablename IN ('plato_stock_diario','plato_familia_variantes','pedido_detalles')
) SELECT * FROM defs ORDER BY tipo,objeto;
