-- LA FONDA | Carga de almacén y recetas para demostración académica.
-- Datos propuestos, no constituyen inventario físico ni fichas técnicas verificadas.
-- Ejecutar solo con respaldo y sin ventas/producción en curso, en entorno de demostración.
-- Conserva IDs de ingredientes existentes, platos, precios, compras, pedidos y movimientos.
-- Instala familias compartidas y motor candidato; no carga producción ni crea promociones.
-- Los x50 existentes se mantienen por compatibilidad; nuevas opciones máximo x48.
-- Validar en clon de demostración antes de producción. No ejecutar migración candidata antigua.
BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL search_path = public, pg_catalog;
LOCK TABLE public.pedidos, public.pedido_detalles, public.platos,
 public.plato_stock_diario, public.plato_ingredientes, public.ingredientes
 IN SHARE ROW EXCLUSIVE MODE;
-- Cerrar exclusivamente los ocho pedidos de demostración autorizados.
DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM public.pedidos WHERE id IN (7,8,9,26,30,31,32,36) AND (origen <> 'WEB' OR estado NOT IN ('LISTO','EN_PROCESO','ENTREGADO') OR (estado='ENTREGADO' AND cerrado IS NOT TRUE))) THEN RAISE EXCEPTION 'Cambió el estado de un pedido autorizado; revisar.'; END IF;
 IF (SELECT count(*) FROM public.pedidos WHERE id IN (7,8,9,26,30,31,32,36)) <> 8 THEN RAISE EXCEPTION 'No se encontraron los ocho pedidos autorizados'; END IF;
END $$;
UPDATE public.pedido_detalles d SET estado='ENTREGADO'
FROM public.pedidos p WHERE d.pedido_id=p.id AND p.id IN (7,8,9,26,30,31,32,36) AND p.cerrado IS NOT TRUE AND p.estado IN ('LISTO','EN_PROCESO') AND d.estado NOT IN ('CANCELADO','ENTREGADO');
UPDATE public.pedidos SET estado='ENTREGADO',cerrado=true,fecha_cierre=localtimestamp
WHERE id IN (7,8,9,26,30,31,32,36) AND cerrado IS NOT TRUE AND estado IN ('LISTO','EN_PROCESO');
-- No se insertan pagos ni se cambian montos. El historial permanece.

DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM public.pedidos WHERE cerrado IS NOT TRUE AND estado <> 'CANCELADO') THEN
   RAISE EXCEPTION 'Carga detenida: existen pedidos sin cerrar. Resolver desde el sistema antes de continuar.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.plato_stock_diario WHERE fecha = (now() AT TIME ZONE 'America/Lima')::date AND (stock_inicial > 0 OR stock_actual > 0)) THEN
   RAISE EXCEPTION 'Carga detenida: ya existe producción hoy; revisar antes de cambiar recetas.';
 END IF;
END $$;
CREATE TEMP TABLE lf_demo_i (id bigint, nombre text PRIMARY KEY, categoria text, unidad text, objetivo numeric, minimo numeric, activo boolean, automatico boolean) ON COMMIT DROP;
INSERT INTO lf_demo_i VALUES
(1, 'Alitas de pollo', 'Pollo', 'UNIDAD', 600, 96, true, true),
(2, 'Papa', 'Verduras', 'GRAMO', 60000, 10000, true, true),
(3, 'Carne hamburguesa', 'Carnes', 'UNIDAD', 150, 25, true, true),
(4, 'Pan hamburguesa', 'Panadería', 'UNIDAD', 150, 25, true, true),
(5, 'Masa pizza', 'Panadería', 'UNIDAD', 0, 0, false, true),
(6, 'Queso mozzarella', 'Lácteos', 'GRAMO', 18000, 3000, true, true),
(7, 'Jamón', 'Carnes', 'GRAMO', 8000, 1000, true, true),
(8, 'Pepperoni', 'Carnes', 'GRAMO', 8000, 1000, true, true),
(9, 'Arroz sushi', 'Makis', 'GRAMO', 25000, 4000, true, true),
(10, 'Nori', 'Makis', 'UNIDAD', 150, 20, true, true),
(11, 'Kanikama', 'Makis', 'GRAMO', 8000, 1000, true, true),
(12, 'Palta', 'Verduras', 'GRAMO', 12000, 2000, true, true),
(13, 'Salsa BBQ', 'Salsas', 'MILILITRO', 10000, 1500, true, true),
(14, 'Salsa Buffalo', 'Salsas', 'MILILITRO', 10000, 1500, true, true),
(15, 'Salsa Miel Mostaza', 'Salsas', 'MILILITRO', 10000, 1500, true, true),
(16, 'Salsa Mango Habanero', 'Salsas', 'MILILITRO', 10000, 1500, true, true),
(17, 'Salsa Acevichada', 'Salsas', 'MILILITRO', 10000, 1500, true, true),
(18, 'Aceite de fritura', 'Insumo manual', 'MILILITRO', 20000, 4000, true, false),
(19, 'Coca-Cola personal', 'Bebidas', 'UNIDAD', 80, 15, true, true),
(20, 'Inca Kola1.5L', 'Bebidas', 'UNIDAD', 48, 8, true, true),
(21, 'Agua mineral personal', 'Bebidas', 'UNIDAD', 80, 15, true, true),
(22, 'Limón', 'Frutas', 'GRAMO', 15000, 2000, true, true),
(23, 'Maracuya', 'Frutas', 'GRAMO', 15000, 2000, true, true),
(24, 'Pecho', 'Pollo', 'UNIDAD', 50, 10, true, true),
(25, 'Pierna', 'Pollo', 'UNIDAD', 50, 10, true, true),
(26, 'Encuentro', 'Pollo', 'UNIDAD', 50, 10, true, true),
(27, 'Ala completa', 'Pollo', 'UNIDAD', 50, 10, true, true),
(28, 'Queso Cheddar', 'Lácteos', 'UNIDAD', 150, 25, true, true),
(29, 'Piña', 'Frutas', 'GRAMO', 8000, 1000, true, true),
(30, 'Tocino', 'Carnes', 'KILOGRAMO', 8, 1, true, true),
(31, 'Queso crema', 'Lácteos', 'GRAMO', 10000, 2000, true, true),
(32, 'Salmón', 'Carnes', 'GRAMO', 12000, 2000, true, true),
(33, 'Salsa teriyaki', 'Salsas', 'MILILITRO', 10000, 1500, true, true),
(34, 'Base pizza personal', 'Panadería', 'UNIDAD', 60, 10, true, true),
(35, 'Base pizza familiar', 'Panadería', 'UNIDAD', 30, 8, true, true),
(36, 'Salsa al ajo', 'Salsas', 'MILILITRO', 10000, 1500, true, true),
(37, 'Salsa pizza', 'Salsas', 'MILILITRO', 20000, 3000, true, true),
(38, 'Coca-Cola 1.5L', 'Bebidas', 'UNIDAD', 48, 8, true, true),
(39, 'maiz morado', 'Bebidas', 'KILOGRAMO', 12, 2, true, true),
(40, 'Inka-Cola personal', 'Bebidas', 'UNIDAD', 80, 15, true, true),
(NULL, 'Base pizza mediana', 'Panadería', 'UNIDAD', 40, 8, true, true),
(NULL, 'Base pizza grande', 'Panadería', 'UNIDAD', 35, 8, true, true),
(NULL, 'Pepsi personal', 'Bebidas', 'UNIDAD', 60, 10, true, true),
(NULL, 'Guaraná personal', 'Bebidas', 'UNIDAD', 60, 10, true, true),
(NULL, 'Cerveza personal', 'Bebidas', 'UNIDAD', 48, 8, true, true),
(NULL, 'Lechuga', 'Verduras', 'GRAMO', 6000, 1000, true, true),
(NULL, 'Tomate', 'Verduras', 'GRAMO', 10000, 1500, true, true),
(NULL, 'Cebolla', 'Verduras', 'GRAMO', 8000, 1000, true, true),
(NULL, 'Pimiento', 'Verduras', 'GRAMO', 5000, 800, true, true),
(NULL, 'Champiñones', 'Verduras', 'GRAMO', 5000, 800, true, true),
(NULL, 'Medallón vegetal', 'Verduras', 'UNIDAD', 50, 10, true, true),
(NULL, 'Queso parmesano', 'Lácteos', 'GRAMO', 5000, 800, true, true),
(NULL, 'Queso azul', 'Lácteos', 'GRAMO', 4000, 500, true, true),
(NULL, 'Queso edam', 'Lácteos', 'GRAMO', 6000, 1000, true, true),
(NULL, 'Azúcar', 'Insumos', 'GRAMO', 15000, 2000, true, true),
(NULL, 'Panko', 'Insumos', 'GRAMO', 10000, 1500, true, true),
(NULL, 'Agua potable', 'Insumos', 'MILILITRO', 100000, 10000, true, true);
CREATE TEMP TABLE lf_demo_p (id bigint PRIMARY KEY, nombre text) ON COMMIT DROP;
INSERT INTO lf_demo_p VALUES
(1, 'Alitas BBQ x6'),
(2, 'Alitas BBQ x12'),
(3, 'Alitas BBQ x24'),
(4, 'Alitas BBQ x50'),
(5, 'Alitas Picante Buffalo x6'),
(6, 'Alitas Picante Buffalo x12'),
(7, 'Alitas Picante Buffalo x24'),
(8, 'Alitas Picante Buffalo x50'),
(9, 'Alitas Miel Mostaza x6'),
(10, 'Alitas Miel Mostaza x12'),
(11, 'Alitas Miel Mostaza x24'),
(12, 'Alitas Miel Mostaza x50'),
(13, 'Alitas Parmesano Ajo x6'),
(14, 'Alitas Parmesano Ajo x12'),
(15, 'Alitas Parmesano Ajo x24'),
(16, 'Alitas Parmesano Ajo x50'),
(17, 'Alitas Broaster Natural x6'),
(18, 'Alitas Broaster Natural x12'),
(19, 'Alitas Broaster Natural x24'),
(20, 'Alitas Broaster Natural x50'),
(21, 'Alitas Mango Habanero x6'),
(22, 'Alitas Mango Habanero x12'),
(23, 'Alitas Mango Habanero x24'),
(24, 'Alitas Mango Habanero x50'),
(25, 'Maki California x10'),
(26, 'Maki California x20'),
(27, 'Maki California x30'),
(28, 'Maki California x40'),
(29, 'Maki Acevichado x10'),
(30, 'Maki Acevichado x20'),
(31, 'Maki Acevichado x30'),
(32, 'Maki Acevichado x40'),
(33, 'Maki Crispy x10'),
(34, 'Maki Crispy x20'),
(35, 'Maki Crispy x30'),
(36, 'Maki Crispy x40'),
(37, 'Maki Tempura x10'),
(38, 'Maki Tempura x20'),
(39, 'Maki Tempura x30'),
(40, 'Maki Tempura x40'),
(41, 'Maki Filadelfia x10'),
(42, 'Maki Filadelfia x20'),
(43, 'Maki Filadelfia x30'),
(44, 'Maki Filadelfia x40'),
(45, 'Hamburguesa Clasica Simple'),
(46, 'Hamburguesa Clasica Doble'),
(47, 'Hamburguesa BBQ Bacon Simple'),
(48, 'Hamburguesa BBQ Bacon Doble'),
(49, 'Hamburguesa Cheddar Especial Simple'),
(50, 'Hamburguesa Cheddar Especial Doble'),
(51, 'Hamburguesa Hawaiana Simple'),
(52, 'Hamburguesa Hawaiana Doble'),
(53, 'Hamburguesa Vegetariana'),
(54, 'Pizza Americana Personal'),
(55, 'Pizza Americana Mediana'),
(56, 'Pizza Americana Grande'),
(57, 'Pizza Americana Familiar'),
(58, 'Pizza Hawaiana Personal'),
(59, 'Pizza Hawaiana Mediana'),
(60, 'Pizza Hawaiana Grande'),
(61, 'Pizza Hawaiana Familiar'),
(62, 'Pizza Pepperoni Personal'),
(63, 'Pizza Pepperoni Mediana'),
(64, 'Pizza Pepperoni Grande'),
(65, 'Pizza Pepperoni Familiar'),
(66, 'Pizza Vegetariana Personal'),
(67, 'Pizza Vegetariana Mediana'),
(68, 'Pizza Vegetariana Grande'),
(69, 'Pizza Vegetariana Familiar'),
(70, 'Pizza Cuatro Quesos Personal'),
(71, 'Pizza Cuatro Quesos Mediana'),
(72, 'Pizza Cuatro Quesos Grande'),
(73, 'Pizza Cuatro Quesos Familiar'),
(74, 'Pizza Especial de la Casa Personal'),
(75, 'Pizza Especial de la Casa Mediana'),
(76, 'Pizza Especial de la Casa Grande'),
(77, 'Pizza Especial de la Casa Familiar'),
(78, 'Broaster 1 Presa - Pierna'),
(79, 'Broaster 1 Presa - Pecho'),
(80, 'Broaster 1 Presa - Encuentro'),
(81, 'Broaster 1 Presa - Ala'),
(82, 'Broaster 2 Presas + Papas'),
(83, 'Broaster 4 Presas Familiar + Papas'),
(84, 'Broaster 8 Presas Balde + Papas'),
(85, 'Gaseosa Inca Kola Personal'),
(86, 'Gaseosa Coca Cola Personal'),
(87, 'Gaseosa Pepsi Personal'),
(88, 'Gaseosa Guarana Personal'),
(89, 'Gaseosa Inca Kola 1.5L'),
(90, 'Gaseosa Coca Cola 1.5L'),
(91, 'Chicha Morada Vaso'),
(92, 'Jarra de Chicha Morada 1L'),
(93, 'Limonada Vaso'),
(94, 'Jarra de Limonada 1L'),
(95, 'Limonada Frozen Vaso'),
(96, 'Refresco de Maracuya Vaso'),
(97, 'Jarra de Maracuya 1L'),
(98, 'Agua Mineral Personal'),
(99, 'Cerveza Personal');
CREATE TEMP TABLE lf_demo_r (plato_id bigint, ingrediente text, cantidad numeric CHECK(cantidad>0), PRIMARY KEY(plato_id,ingrediente)) ON COMMIT DROP;
INSERT INTO lf_demo_r VALUES
(1, 'Alitas de pollo', 6.0),
(1, 'Panko', 24),
(1, 'Papa', 70.0),
(1, 'Salsa BBQ', 35.0),
(2, 'Alitas de pollo', 12.0),
(2, 'Panko', 48),
(2, 'Papa', 100.0),
(2, 'Salsa BBQ', 60.0),
(3, 'Alitas de pollo', 24.0),
(3, 'Panko', 96),
(3, 'Papa', 180.0),
(3, 'Salsa BBQ', 110.0),
(4, 'Alitas de pollo', 50.0),
(4, 'Panko', 200),
(4, 'Papa', 350.0),
(4, 'Salsa BBQ', 220.0),
(5, 'Alitas de pollo', 6.0),
(5, 'Panko', 24),
(5, 'Papa', 70.0),
(5, 'Salsa Buffalo', 35.0),
(6, 'Alitas de pollo', 12.0),
(6, 'Panko', 48),
(6, 'Papa', 100.0),
(6, 'Salsa Buffalo', 60.0),
(7, 'Alitas de pollo', 24.0),
(7, 'Panko', 96),
(7, 'Papa', 180.0),
(7, 'Salsa Buffalo', 110.0),
(8, 'Alitas de pollo', 50.0),
(8, 'Panko', 200),
(8, 'Papa', 350.0),
(8, 'Salsa Buffalo', 220.0),
(9, 'Alitas de pollo', 6.0),
(9, 'Panko', 24),
(9, 'Papa', 70.0),
(9, 'Salsa Miel Mostaza', 35.0),
(10, 'Alitas de pollo', 12.0),
(10, 'Panko', 48),
(10, 'Papa', 100.0),
(10, 'Salsa Miel Mostaza', 60.0),
(11, 'Alitas de pollo', 24.0),
(11, 'Panko', 96),
(11, 'Papa', 180.0),
(11, 'Salsa Miel Mostaza', 110.0),
(12, 'Alitas de pollo', 50.0),
(12, 'Panko', 200),
(12, 'Papa', 350.0),
(12, 'Salsa Miel Mostaza', 220.0),
(13, 'Alitas de pollo', 6.0),
(13, 'Panko', 24),
(13, 'Papa', 70.0),
(13, 'Salsa al ajo', 25.0),
(14, 'Alitas de pollo', 12.0),
(14, 'Panko', 48),
(14, 'Papa', 100.0),
(14, 'Salsa al ajo', 115.0),
(15, 'Alitas de pollo', 24.0),
(15, 'Panko', 96),
(15, 'Papa', 180.0),
(15, 'Salsa al ajo', 250.0),
(16, 'Alitas de pollo', 50.0),
(16, 'Panko', 200),
(16, 'Papa', 350.0),
(16, 'Salsa al ajo', 550.0),
(17, 'Alitas de pollo', 6.0),
(17, 'Panko', 24),
(17, 'Papa', 70.0),
(18, 'Alitas de pollo', 12.0),
(18, 'Panko', 48),
(18, 'Papa', 100.0),
(19, 'Alitas de pollo', 24.0),
(19, 'Panko', 96),
(19, 'Papa', 180.0),
(20, 'Alitas de pollo', 50.0),
(20, 'Panko', 200),
(20, 'Papa', 350.0),
(21, 'Alitas de pollo', 6.0),
(21, 'Panko', 24),
(21, 'Papa', 70.0),
(21, 'Salsa Mango Habanero', 35.0),
(22, 'Alitas de pollo', 12.0),
(22, 'Panko', 48),
(22, 'Papa', 100.0),
(22, 'Salsa Mango Habanero', 60.0),
(23, 'Alitas de pollo', 24.0),
(23, 'Panko', 96),
(23, 'Papa', 180.0),
(23, 'Salsa Mango Habanero', 110.0),
(24, 'Alitas de pollo', 50.0),
(24, 'Panko', 200),
(24, 'Papa', 350.0),
(24, 'Salsa Mango Habanero', 220.0),
(25, 'Arroz sushi', 180.0),
(25, 'Kanikama', 40),
(25, 'Nori', 1.0),
(25, 'Palta', 8.0),
(25, 'Queso crema', 5.0),
(26, 'Arroz sushi', 360.0),
(26, 'Kanikama', 80),
(26, 'Nori', 2.0),
(26, 'Palta', 25.0),
(26, 'Queso crema', 15.0),
(27, 'Arroz sushi', 540.0),
(27, 'Kanikama', 120),
(27, 'Nori', 3.0),
(27, 'Palta', 45.0),
(27, 'Queso crema', 40.0),
(28, 'Arroz sushi', 720.0),
(28, 'Kanikama', 160),
(28, 'Nori', 4.0),
(28, 'Palta', 75.0),
(28, 'Queso crema', 60.0),
(29, 'Arroz sushi', 180.0),
(29, 'Nori', 1.0),
(29, 'Palta', 30),
(29, 'Salmón', 35),
(29, 'Salsa Acevichada', 35.0),
(30, 'Arroz sushi', 360.0),
(30, 'Nori', 2.0),
(30, 'Palta', 60),
(30, 'Salmón', 70),
(30, 'Salsa Acevichada', 70.0),
(31, 'Arroz sushi', 540.0),
(31, 'Nori', 3.0),
(31, 'Palta', 90),
(31, 'Salmón', 105),
(31, 'Salsa Acevichada', 105.0),
(32, 'Arroz sushi', 720.0),
(32, 'Nori', 4.0),
(32, 'Palta', 120),
(32, 'Salmón', 140),
(32, 'Salsa Acevichada', 140.0),
(33, 'Arroz sushi', 180.0),
(33, 'Kanikama', 40),
(33, 'Nori', 1.0),
(33, 'Panko', 30),
(33, 'Queso crema', 20),
(34, 'Arroz sushi', 360.0),
(34, 'Kanikama', 80),
(34, 'Nori', 2.0),
(34, 'Panko', 60),
(34, 'Queso crema', 40),
(35, 'Arroz sushi', 540.0),
(35, 'Kanikama', 120),
(35, 'Nori', 3.0),
(35, 'Panko', 90),
(35, 'Queso crema', 60),
(36, 'Arroz sushi', 720.0),
(36, 'Kanikama', 160),
(36, 'Nori', 4.0),
(36, 'Panko', 120),
(36, 'Queso crema', 80),
(37, 'Arroz sushi', 180.0),
(37, 'Nori', 1.0),
(37, 'Panko', 30),
(37, 'Salmón', 40),
(38, 'Arroz sushi', 360.0),
(38, 'Nori', 2.0),
(38, 'Panko', 60),
(38, 'Salmón', 80),
(39, 'Arroz sushi', 540.0),
(39, 'Nori', 3.0),
(39, 'Panko', 90),
(39, 'Salmón', 120),
(40, 'Arroz sushi', 720.0),
(40, 'Nori', 4.0),
(40, 'Panko', 120),
(40, 'Salmón', 160),
(41, 'Arroz sushi', 180.0),
(41, 'Nori', 1.0),
(41, 'Queso crema', 30),
(41, 'Salmón', 45),
(42, 'Arroz sushi', 360.0),
(42, 'Nori', 2.0),
(42, 'Queso crema', 60),
(42, 'Salmón', 90),
(43, 'Arroz sushi', 540.0),
(43, 'Nori', 3.0),
(43, 'Queso crema', 90),
(43, 'Salmón', 135),
(44, 'Arroz sushi', 720.0),
(44, 'Nori', 4.0),
(44, 'Queso crema', 120),
(44, 'Salmón', 180),
(45, 'Carne hamburguesa', 1.0),
(45, 'Lechuga', 20),
(45, 'Pan hamburguesa', 1.0),
(45, 'Papa', 70.0),
(45, 'Tomate', 30),
(46, 'Carne hamburguesa', 2.0),
(46, 'Lechuga', 20),
(46, 'Pan hamburguesa', 1.0),
(46, 'Papa', 70.0),
(46, 'Tomate', 30),
(47, 'Carne hamburguesa', 1.0),
(47, 'Lechuga', 20),
(47, 'Pan hamburguesa', 1.0),
(47, 'Papa', 75.0),
(47, 'Salsa BBQ', 10.0),
(47, 'Tocino', 0.03),
(47, 'Tomate', 30),
(48, 'Carne hamburguesa', 2.0),
(48, 'Lechuga', 20),
(48, 'Pan hamburguesa', 1.0),
(48, 'Papa', 75.0),
(48, 'Salsa BBQ', 10.0),
(48, 'Tocino', 0.03),
(48, 'Tomate', 30),
(49, 'Carne hamburguesa', 1.0),
(49, 'Lechuga', 20),
(49, 'Pan hamburguesa', 1.0),
(49, 'Papa', 70.0),
(49, 'Queso Cheddar', 1.0),
(49, 'Tomate', 30),
(50, 'Carne hamburguesa', 2.0),
(50, 'Lechuga', 20),
(50, 'Pan hamburguesa', 1.0),
(50, 'Papa', 70.0),
(50, 'Queso Cheddar', 2.0),
(50, 'Tomate', 30),
(51, 'Carne hamburguesa', 1.0),
(51, 'Jamón', 30),
(51, 'Lechuga', 20),
(51, 'Pan hamburguesa', 1.0),
(51, 'Papa', 75.0),
(51, 'Piña', 40),
(51, 'Tomate', 30),
(52, 'Carne hamburguesa', 2.0),
(52, 'Jamón', 30),
(52, 'Lechuga', 20),
(52, 'Pan hamburguesa', 1.0),
(52, 'Papa', 75.0),
(52, 'Piña', 40),
(52, 'Tomate', 30),
(53, 'Lechuga', 20),
(53, 'Medallón vegetal', 1),
(53, 'Pan hamburguesa', 1.0),
(53, 'Papa', 75.0),
(53, 'Tomate', 30),
(54, 'Base pizza personal', 1),
(54, 'Jamón', 60),
(54, 'Queso mozzarella', 100.0),
(54, 'Salsa pizza', 40),
(55, 'Base pizza mediana', 1),
(55, 'Jamón', 90.0),
(55, 'Queso mozzarella', 180.0),
(55, 'Salsa pizza', 60),
(56, 'Base pizza grande', 1),
(56, 'Jamón', 120),
(56, 'Queso mozzarella', 260.0),
(56, 'Salsa pizza', 80),
(57, 'Base pizza familiar', 1),
(57, 'Jamón', 180),
(57, 'Queso mozzarella', 350.0),
(57, 'Salsa pizza', 120),
(58, 'Base pizza personal', 1),
(58, 'Jamón', 50),
(58, 'Piña', 40),
(58, 'Queso mozzarella', 100.0),
(58, 'Salsa pizza', 40),
(59, 'Base pizza mediana', 1),
(59, 'Jamón', 75.0),
(59, 'Piña', 60.0),
(59, 'Queso mozzarella', 180.0),
(59, 'Salsa pizza', 60),
(60, 'Base pizza grande', 1),
(60, 'Jamón', 100),
(60, 'Piña', 80),
(60, 'Queso mozzarella', 260.0),
(60, 'Salsa pizza', 80),
(61, 'Base pizza familiar', 1),
(61, 'Jamón', 150),
(61, 'Piña', 120),
(61, 'Queso mozzarella', 350.0),
(61, 'Salsa pizza', 120),
(62, 'Base pizza personal', 1),
(62, 'Pepperoni', 25.0),
(62, 'Queso mozzarella', 100.0),
(62, 'Salsa pizza', 40),
(63, 'Base pizza mediana', 1),
(63, 'Pepperoni', 60.0),
(63, 'Queso mozzarella', 180.0),
(63, 'Salsa pizza', 60),
(64, 'Base pizza grande', 1),
(64, 'Pepperoni', 125.0),
(64, 'Queso mozzarella', 260.0),
(64, 'Salsa pizza', 80),
(65, 'Base pizza familiar', 1),
(65, 'Pepperoni', 250.0),
(65, 'Queso mozzarella', 350.0),
(65, 'Salsa pizza', 120),
(66, 'Base pizza personal', 1),
(66, 'Cebolla', 20),
(66, 'Champiñones', 30),
(66, 'Pimiento', 25),
(66, 'Queso mozzarella', 100.0),
(66, 'Salsa pizza', 40),
(66, 'Tomate', 40),
(67, 'Base pizza mediana', 1),
(67, 'Cebolla', 30.0),
(67, 'Champiñones', 45.0),
(67, 'Pimiento', 37.5),
(67, 'Queso mozzarella', 180.0),
(67, 'Salsa pizza', 60),
(67, 'Tomate', 60.0),
(68, 'Base pizza grande', 1),
(68, 'Cebolla', 40),
(68, 'Champiñones', 60),
(68, 'Pimiento', 50),
(68, 'Queso mozzarella', 260.0),
(68, 'Salsa pizza', 80),
(68, 'Tomate', 80),
(69, 'Base pizza familiar', 1),
(69, 'Cebolla', 60),
(69, 'Champiñones', 90),
(69, 'Pimiento', 75),
(69, 'Queso mozzarella', 350.0),
(69, 'Salsa pizza', 120),
(69, 'Tomate', 120),
(70, 'Base pizza personal', 1),
(70, 'Queso azul', 20),
(70, 'Queso edam', 30),
(70, 'Queso mozzarella', 100.0),
(70, 'Queso parmesano', 20),
(70, 'Salsa pizza', 40),
(71, 'Base pizza mediana', 1),
(71, 'Queso azul', 30.0),
(71, 'Queso edam', 45.0),
(71, 'Queso mozzarella', 180.0),
(71, 'Queso parmesano', 30.0),
(71, 'Salsa pizza', 60),
(72, 'Base pizza grande', 1),
(72, 'Queso azul', 40),
(72, 'Queso edam', 60),
(72, 'Queso mozzarella', 260.0),
(72, 'Queso parmesano', 40),
(72, 'Salsa pizza', 80),
(73, 'Base pizza familiar', 1),
(73, 'Queso azul', 60),
(73, 'Queso edam', 90),
(73, 'Queso mozzarella', 350.0),
(73, 'Queso parmesano', 60),
(73, 'Salsa pizza', 120),
(74, 'Base pizza personal', 1),
(74, 'Champiñones', 30),
(74, 'Jamón', 40),
(74, 'Pepperoni', 35),
(74, 'Pimiento', 25),
(74, 'Queso mozzarella', 100.0),
(74, 'Salsa pizza', 40),
(75, 'Base pizza mediana', 1),
(75, 'Champiñones', 45.0),
(75, 'Jamón', 60.0),
(75, 'Pepperoni', 52.5),
(75, 'Pimiento', 37.5),
(75, 'Queso mozzarella', 180.0),
(75, 'Salsa pizza', 60),
(76, 'Base pizza grande', 1),
(76, 'Champiñones', 60),
(76, 'Jamón', 80),
(76, 'Pepperoni', 70),
(76, 'Pimiento', 50),
(76, 'Queso mozzarella', 260.0),
(76, 'Salsa pizza', 80),
(77, 'Base pizza familiar', 1),
(77, 'Champiñones', 90),
(77, 'Jamón', 120),
(77, 'Pepperoni', 105),
(77, 'Pimiento', 75),
(77, 'Queso mozzarella', 350.0),
(77, 'Salsa pizza', 120),
(78, 'Panko', 30.0),
(78, 'Papa', 150.0),
(78, 'Pierna', 1.0),
(79, 'Panko', 30.0),
(79, 'Papa', 150.0),
(79, 'Pecho', 1.0),
(80, 'Encuentro', 1.0),
(80, 'Panko', 30.0),
(80, 'Papa', 150.0),
(81, 'Ala completa', 1.0),
(81, 'Panko', 30.0),
(81, 'Papa', 150.0),
(82, 'Encuentro', 1),
(82, 'Panko', 60),
(82, 'Papa', 250),
(82, 'Pierna', 1),
(83, 'Ala completa', 1),
(83, 'Encuentro', 1),
(83, 'Panko', 120),
(83, 'Papa', 400),
(83, 'Pecho', 1),
(83, 'Pierna', 1),
(84, 'Ala completa', 3.0),
(84, 'Encuentro', 2.0),
(84, 'Panko', 240.0),
(84, 'Papa', 500.0),
(84, 'Pierna', 3.0),
(85, 'Inka-Cola personal', 1.0),
(86, 'Coca-Cola personal', 1.0),
(87, 'Pepsi personal', 1),
(88, 'Guaraná personal', 1),
(89, 'Inca Kola1.5L', 1.0),
(90, 'Coca-Cola 1.5L', 1.0),
(91, 'Agua potable', 300),
(91, 'Azúcar', 20),
(91, 'maiz morado', 0.05),
(92, 'Agua potable', 1000),
(92, 'Azúcar', 60),
(92, 'maiz morado', 0.15),
(93, 'Agua potable', 300),
(93, 'Azúcar', 20),
(93, 'Limón', 35),
(94, 'Agua potable', 1000),
(94, 'Azúcar', 60),
(94, 'Limón', 110),
(95, 'Agua potable', 300),
(95, 'Azúcar', 20),
(95, 'Limón', 35),
(96, 'Agua potable', 300),
(96, 'Azúcar', 20),
(96, 'Maracuya', 50),
(97, 'Agua potable', 1000),
(97, 'Azúcar', 60),
(97, 'Maracuya', 150),
(98, 'Agua mineral personal', 1.0),
(99, 'Cerveza personal', 1);
DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM lf_demo_p d LEFT JOIN public.platos p ON p.id=d.id WHERE p.id IS NULL OR p.nombre IS DISTINCT FROM d.nombre)
 OR EXISTS (SELECT 1 FROM public.platos p WHERE NOT EXISTS (SELECT 1 FROM lf_demo_p d WHERE d.id=p.id)) THEN
   RAISE EXCEPTION 'La carta cambió desde la exportación; revisar antes de cargar recetas.';
 END IF;
 IF EXISTS (SELECT 1 FROM lf_demo_i d LEFT JOIN public.ingredientes i ON i.id=d.id WHERE d.id IS NOT NULL AND (i.id IS NULL OR i.nombre IS DISTINCT FROM d.nombre OR i.unidad_base IS DISTINCT FROM d.unidad)) THEN
   RAISE EXCEPTION 'Un ingrediente existente cambió de nombre, unidad o ID; revisar.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.ingredientes i JOIN lf_demo_i d ON i.nombre=d.nombre WHERE (d.id IS NOT NULL AND d.id<>i.id) OR i.unidad_base IS DISTINCT FROM d.unidad)
 OR EXISTS (SELECT 1 FROM public.ingredientes GROUP BY nombre HAVING count(*)>1) THEN
   RAISE EXCEPTION 'Ingredientes duplicados o unidades incompatibles; revisar.';
 END IF;
 IF EXISTS (SELECT 1 FROM public.ingredientes i WHERE NOT EXISTS(SELECT 1 FROM lf_demo_i d WHERE d.nombre=i.nombre)) THEN
   RAISE EXCEPTION 'Se encontraron ingredientes no incluidos en la revisión; no se modificará el almacén.';
 END IF;
END $$;
INSERT INTO public.ingredientes(nombre,categoria,unidad_base,stock_minimo,activo,descuento_automatico)
SELECT d.nombre,d.categoria,d.unidad,d.minimo,d.activo,d.automatico FROM lf_demo_i d
WHERE NOT EXISTS (SELECT 1 FROM public.ingredientes i WHERE i.nombre=d.nombre);
UPDATE public.ingredientes i SET categoria=d.categoria,stock_minimo=d.minimo,activo=d.activo,descuento_automatico=d.automatico,updated_at=now()
FROM lf_demo_i d WHERE i.nombre=d.nombre;
-- Registrar diferencias como ajustes, sin borrar movimientos ni compras anteriores.
DO $$ DECLARE r record; BEGIN
 FOR r IN SELECT i.id, d.objetivo-i.stock_actual AS delta FROM public.ingredientes i JOIN lf_demo_i d ON d.nombre=i.nombre WHERE d.objetivo<>i.stock_actual ORDER BY i.id LOOP
   PERFORM public.ajustar_stock_ingrediente(r.id,r.delta,'Carga de demostración académica La Fonda');
 END LOOP;
END $$;
-- Actualizar relaciones existentes y eliminar únicamente vínculos de receta sustituidos.
INSERT INTO public.plato_ingredientes(plato_id,ingrediente_id,cantidad_base)
SELECT r.plato_id,i.id,r.cantidad FROM lf_demo_r r JOIN public.ingredientes i ON i.nombre=r.ingrediente
ON CONFLICT (plato_id,ingrediente_id) DO UPDATE SET cantidad_base=EXCLUDED.cantidad_base;
DELETE FROM public.plato_ingredientes pi USING lf_demo_p p
WHERE pi.plato_id=p.id AND NOT EXISTS(SELECT 1 FROM lf_demo_r r JOIN public.ingredientes i ON i.nombre=r.ingrediente WHERE r.plato_id=pi.plato_id AND i.id=pi.ingrediente_id);
DO $$ BEGIN
 IF EXISTS (SELECT 1 FROM lf_demo_p p WHERE NOT EXISTS (SELECT 1 FROM public.plato_ingredientes pi JOIN public.ingredientes i ON i.id=pi.ingrediente_id WHERE pi.plato_id=p.id AND i.activo AND i.descuento_automatico)) THEN
   RAISE EXCEPTION 'Hay platos sin receta automática activa; se revierte toda la carga.';
 END IF;
 IF EXISTS (SELECT 1 FROM lf_demo_i d LEFT JOIN public.ingredientes i ON i.nombre=d.nombre WHERE i.id IS NULL OR i.stock_actual IS DISTINCT FROM d.objetivo) THEN
   RAISE EXCEPTION 'No coincide el stock objetivo; se revierte toda la carga.';
 END IF;
END $$;
SELECT (SELECT count(*) FROM public.ingredientes WHERE activo) AS ingredientes_activos,
 (SELECT count(*) FROM public.platos) AS platos,
 (SELECT count(DISTINCT plato_id) FROM public.plato_ingredientes) AS platos_con_receta,
 (SELECT count(*) FROM public.plato_ingredientes) AS relaciones_receta;


-- Familias compartidas: una unidad base = una alita o una pieza de maki.
-- Reserva de ingrediente principal al producir; complementos al vender.
ALTER TABLE public.plato_familias ADD COLUMN stock_compartido boolean NOT NULL DEFAULT false,
 ADD COLUMN minimo_equivalente integer NOT NULL DEFAULT 0 CHECK(minimo_equivalente>=0),
 ADD COLUMN ingrediente_principal_id bigint REFERENCES public.ingredientes(id);
ALTER TABLE public.plato_familia_variantes ADD COLUMN unidades_equivalentes integer CHECK(unidades_equivalentes>0);
CREATE TABLE public.lf_equiv_pool (
 familia_id bigint NOT NULL REFERENCES public.plato_familias(id), fecha date NOT NULL,
 producidas bigint NOT NULL DEFAULT 0 CHECK(producidas>=0), unidades bigint NOT NULL DEFAULT 0 CHECK(unidades>=0 AND unidades<=producidas), PRIMARY KEY(familia_id,fecha));
CREATE TABLE public.lf_equiv_ventas (
 detalle_id bigint PRIMARY KEY REFERENCES public.pedido_detalles(id), familia_id bigint NOT NULL, fecha date NOT NULL,
 unidades bigint NOT NULL CHECK(unidades>0), reversado boolean NOT NULL DEFAULT false,
 FOREIGN KEY(familia_id,fecha) REFERENCES public.lf_equiv_pool(familia_id,fecha));
ALTER TABLE public.lf_equiv_pool ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.lf_equiv_ventas ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.lf_equiv_pool,public.lf_equiv_ventas FROM PUBLIC,anon,authenticated;
CREATE TEMP TABLE lf_demo_f (nombre text, plato_id bigint PRIMARY KEY, factor integer, principal text, minimo integer) ON COMMIT DROP;
INSERT INTO lf_demo_f VALUES
('Alitas BBQ',1,6,'Alitas de pollo',12),
('Alitas BBQ',2,12,'Alitas de pollo',12),
('Alitas BBQ',3,24,'Alitas de pollo',12),
('Alitas BBQ',4,50,'Alitas de pollo',12),
('Alitas Picante Buffalo',5,6,'Alitas de pollo',12),
('Alitas Picante Buffalo',6,12,'Alitas de pollo',12),
('Alitas Picante Buffalo',7,24,'Alitas de pollo',12),
('Alitas Picante Buffalo',8,50,'Alitas de pollo',12),
('Alitas Miel Mostaza',9,6,'Alitas de pollo',12),
('Alitas Miel Mostaza',10,12,'Alitas de pollo',12),
('Alitas Miel Mostaza',11,24,'Alitas de pollo',12),
('Alitas Miel Mostaza',12,50,'Alitas de pollo',12),
('Alitas Parmesano Ajo',13,6,'Alitas de pollo',12),
('Alitas Parmesano Ajo',14,12,'Alitas de pollo',12),
('Alitas Parmesano Ajo',15,24,'Alitas de pollo',12),
('Alitas Parmesano Ajo',16,50,'Alitas de pollo',12),
('Alitas Broaster Natural',17,6,'Alitas de pollo',12),
('Alitas Broaster Natural',18,12,'Alitas de pollo',12),
('Alitas Broaster Natural',19,24,'Alitas de pollo',12),
('Alitas Broaster Natural',20,50,'Alitas de pollo',12),
('Alitas Mango Habanero',21,6,'Alitas de pollo',12),
('Alitas Mango Habanero',22,12,'Alitas de pollo',12),
('Alitas Mango Habanero',23,24,'Alitas de pollo',12),
('Alitas Mango Habanero',24,50,'Alitas de pollo',12),
('Maki California',25,10,'Arroz sushi',10),
('Maki California',26,20,'Arroz sushi',10),
('Maki California',27,30,'Arroz sushi',10),
('Maki California',28,40,'Arroz sushi',10),
('Maki Acevichado',29,10,'Arroz sushi',10),
('Maki Acevichado',30,20,'Arroz sushi',10),
('Maki Acevichado',31,30,'Arroz sushi',10),
('Maki Acevichado',32,40,'Arroz sushi',10),
('Maki Crispy',33,10,'Arroz sushi',10),
('Maki Crispy',34,20,'Arroz sushi',10),
('Maki Crispy',35,30,'Arroz sushi',10),
('Maki Crispy',36,40,'Arroz sushi',10),
('Maki Tempura',37,10,'Arroz sushi',10),
('Maki Tempura',38,20,'Arroz sushi',10),
('Maki Tempura',39,30,'Arroz sushi',10),
('Maki Tempura',40,40,'Arroz sushi',10),
('Maki Filadelfia',41,10,'Arroz sushi',10),
('Maki Filadelfia',42,20,'Arroz sushi',10),
('Maki Filadelfia',43,30,'Arroz sushi',10),
('Maki Filadelfia',44,40,'Arroz sushi',10);
DO $$ DECLARE r record; fid bigint; BEGIN
 IF EXISTS(SELECT 1 FROM public.plato_familia_variantes) OR EXISTS(SELECT 1 FROM public.plato_familias) THEN RAISE EXCEPTION 'Ya existen familias; no se sobreescriben automáticamente'; END IF;
 FOR r IN SELECT nombre, min(plato_id) AS primero, min(principal) AS principal, min(minimo) AS minimo FROM lf_demo_f GROUP BY nombre LOOP
  INSERT INTO public.plato_familias(nombre,descripcion,categoria_id,activo,stock_compartido,minimo_equivalente,ingrediente_principal_id)
  SELECT r.nombre,p.descripcion,p.categoria_id,true,true,r.minimo,i.id FROM public.platos p CROSS JOIN public.ingredientes i WHERE p.id=r.primero AND i.nombre=r.principal RETURNING id INTO STRICT fid;
  INSERT INTO public.plato_familia_variantes(familia_id,plato_id,etiqueta,orden,activo,unidades_equivalentes)
  SELECT fid,d.plato_id,'x'||d.factor,d.factor,true,d.factor FROM lf_demo_f d WHERE d.nombre=r.nombre;
 END LOOP;
END $$;
CREATE VIEW public.lf_equiv_miembros AS SELECT v.familia_id,v.plato_id,v.unidades_equivalentes AS factor,v.activo AS variante_activa,f.activo AS familia_activa,f.ingrediente_principal_id
 FROM public.plato_familia_variantes v JOIN public.plato_familias f ON f.id=v.familia_id WHERE f.stock_compartido AND v.unidades_equivalentes IS NOT NULL;
CREATE VIEW public.lf_equiv_saldos AS SELECT f.id AS familia_id,coalesce(s.unidades,0)::bigint AS unidades,coalesce(s.producidas,0)::bigint AS producidas
 FROM public.plato_familias f LEFT JOIN public.lf_equiv_pool s ON s.familia_id=f.id AND s.fecha=(now() AT TIME ZONE 'America/Lima')::date WHERE f.stock_compartido;
CREATE VIEW public.lf_equiv_disponibilidad AS
 SELECT p.id AS plato_id, CASE WHEN NOT p.disponible OR (v.plato_id IS NOT NULL AND (NOT v.activo OR NOT f.activo)) THEN 0
 WHEN m.plato_id IS NOT NULL THEN least(coalesce(s.unidades,0)/m.factor,coalesce(c.maximo,2147483647),2147483647)::integer
 WHEN f.stock_compartido THEN 0 ELSE coalesce(d.stock_actual,0) END AS stock_disponible,
 m.familia_id AS grupo_stock,m.factor AS unidades_por_presentacion,s.unidades AS unidades_stock
 FROM public.platos p LEFT JOIN public.plato_familia_variantes v ON v.plato_id=p.id LEFT JOIN public.plato_familias f ON f.id=v.familia_id
 LEFT JOIN public.lf_equiv_miembros m ON m.plato_id=p.id LEFT JOIN public.lf_equiv_saldos s ON s.familia_id=m.familia_id
 LEFT JOIN public.plato_stock_diario d ON d.plato_id=p.id AND d.fecha=(now() AT TIME ZONE 'America/Lima')::date AND d.activo
 LEFT JOIN LATERAL (SELECT min(CASE WHEN i.activo THEN floor(i.stock_actual/pi.cantidad_base) ELSE 0 END) AS maximo FROM public.plato_ingredientes pi JOIN public.ingredientes i ON i.id=pi.ingrediente_id WHERE pi.plato_id=p.id AND i.descuento_automatico AND i.id<>m.ingrediente_principal_id) c ON true;
CREATE OR REPLACE VIEW public.vw_platos_stock_hoy AS SELECT plato_id,stock_disponible AS stock_diario,stock_disponible FROM public.lf_equiv_disponibilidad;
REVOKE ALL ON public.lf_equiv_miembros,public.lf_equiv_saldos,public.lf_equiv_disponibilidad FROM PUBLIC,anon,authenticated;
CREATE FUNCTION public.lf_equiv_bloquear() RETURNS void LANGUAGE sql SET search_path=pg_catalog,public AS $$ SELECT pg_advisory_xact_lock(763294812006::bigint) $$;
CREATE FUNCTION public.lf_equiv_sin_produccion(p_familia bigint) RETURNS void LANGUAGE plpgsql SET search_path=public,pg_catalog AS $$ BEGIN
 IF EXISTS(SELECT 1 FROM lf_equiv_pool WHERE familia_id=p_familia AND fecha=(now() AT TIME ZONE 'America/Lima')::date AND producidas>0)
 OR EXISTS(SELECT 1 FROM plato_stock_diario d JOIN plato_familia_variantes v ON v.plato_id=d.plato_id WHERE v.familia_id=p_familia AND d.fecha=(now() AT TIME ZONE 'America/Lima')::date AND d.stock_inicial>0)
 OR EXISTS(SELECT 1 FROM pedido_detalles d JOIN pedidos p ON p.id=d.pedido_id JOIN plato_familia_variantes v ON v.plato_id=d.plato_id WHERE v.familia_id=p_familia AND p.cerrado IS NOT TRUE AND p.estado NOT IN ('ENTREGADO','CANCELADO')) THEN RAISE EXCEPTION 'Configure antes de producir y sin pedidos abiertos'; END IF;
END $$;
CREATE FUNCTION public.lf_equiv_recetas_validas(p_familia bigint) RETURNS void LANGUAGE plpgsql SET search_path=public,pg_catalog AS $$ DECLARE principal bigint; BEGIN
 SELECT ingrediente_principal_id INTO principal FROM plato_familias WHERE id=p_familia;
 IF principal IS NULL OR NOT EXISTS(SELECT 1 FROM ingredientes WHERE id=principal AND activo AND descuento_automatico) THEN RAISE EXCEPTION 'Falta ingrediente principal automático activo'; END IF;
 IF (SELECT count(*) FROM plato_familia_variantes WHERE familia_id=p_familia AND unidades_equivalentes IS NOT NULL AND activo)<1 THEN RAISE EXCEPTION 'Se requiere al menos una presentación activa con equivalencia'; END IF;
 IF EXISTS(SELECT 1 FROM plato_familia_variantes v LEFT JOIN plato_ingredientes pi ON pi.plato_id=v.plato_id AND pi.ingrediente_id=principal WHERE v.familia_id=p_familia AND v.activo AND (v.unidades_equivalentes IS NULL OR pi.cantidad_base IS NULL)) THEN RAISE EXCEPTION 'Presentación sin equivalencia o receta principal'; END IF;
 IF (SELECT count(DISTINCT pi.cantidad_base/v.unidades_equivalentes) FROM plato_familia_variantes v JOIN plato_ingredientes pi ON pi.plato_id=v.plato_id AND pi.ingrediente_id=principal WHERE v.familia_id=p_familia AND v.activo)>1 THEN RAISE EXCEPTION 'El ingrediente principal debe ser proporcional'; END IF;
END $$;
CREATE FUNCTION public.lf_equiv_configurar(p_familia bigint,p_compartido boolean,p_minimo integer) RETURNS void LANGUAGE plpgsql SET search_path=public,pg_catalog AS $$ DECLARE anterior boolean; principal bigint; BEGIN
 PERFORM lf_equiv_bloquear(); SELECT stock_compartido,ingrediente_principal_id INTO STRICT anterior,principal FROM plato_familias WHERE id=p_familia FOR UPDATE;
 IF p_minimo<0 OR p_minimo IS NULL OR p_compartido IS NULL THEN RAISE EXCEPTION 'Configuración inválida'; END IF;
 IF anterior IS DISTINCT FROM p_compartido THEN PERFORM lf_equiv_sin_produccion(p_familia); END IF;
 IF p_compartido AND NOT anterior THEN
  IF principal IS NULL THEN SELECT pi.ingrediente_id INTO principal FROM plato_familia_variantes v JOIN plato_ingredientes pi ON pi.plato_id=v.plato_id JOIN ingredientes i ON i.id=pi.ingrediente_id WHERE v.familia_id=p_familia AND v.activo AND v.unidades_equivalentes IS NOT NULL AND i.activo AND i.descuento_automatico GROUP BY pi.ingrediente_id HAVING count(*)=(SELECT count(*) FROM plato_familia_variantes WHERE familia_id=p_familia AND activo) AND count(DISTINCT pi.cantidad_base/v.unidades_equivalentes)=1 ORDER BY pi.ingrediente_id LIMIT 1; END IF;
  UPDATE plato_familias SET ingrediente_principal_id=principal WHERE id=p_familia;
  PERFORM lf_equiv_recetas_validas(p_familia);
 END IF;
 UPDATE plato_familias SET stock_compartido=p_compartido,minimo_equivalente=p_minimo,updated_at=now() WHERE id=p_familia;
END $$;
CREATE FUNCTION public.lf_equiv_factor(p_plato bigint,p_factor integer) RETURNS void LANGUAGE plpgsql SET search_path=public,pg_catalog AS $$ DECLARE f bigint; viejo integer; BEGIN
 PERFORM lf_equiv_bloquear(); SELECT familia_id,unidades_equivalentes INTO STRICT f,viejo FROM plato_familia_variantes WHERE plato_id=p_plato;
 IF viejo IS NOT DISTINCT FROM p_factor THEN RETURN; END IF;
 IF p_factor IS NOT NULL AND (p_factor<1 OR p_factor>48) THEN RAISE EXCEPTION 'Nuevas equivalencias entre 1 y 48'; END IF;
 PERFORM lf_equiv_sin_produccion(f); UPDATE plato_familia_variantes SET unidades_equivalentes=p_factor WHERE plato_id=p_plato;
END $$;
-- No modificar recetas ni equivalencias durante producción. Los precios sí pueden editarse.
CREATE FUNCTION public.lf_equiv_guardar_variante() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_catalog AS $$ BEGIN
 PERFORM lf_equiv_bloquear();
 IF TG_OP='INSERT' THEN PERFORM lf_equiv_sin_produccion(NEW.familia_id); RETURN NEW; END IF;
 IF TG_OP='DELETE' THEN PERFORM lf_equiv_sin_produccion(OLD.familia_id); RETURN OLD; END IF;
 IF NEW.familia_id IS DISTINCT FROM OLD.familia_id OR NEW.plato_id IS DISTINCT FROM OLD.plato_id OR NEW.unidades_equivalentes IS DISTINCT FROM OLD.unidades_equivalentes THEN PERFORM lf_equiv_sin_produccion(OLD.familia_id); IF NEW.familia_id<>OLD.familia_id THEN PERFORM lf_equiv_sin_produccion(NEW.familia_id); END IF; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER lf_equiv_guardar_variante BEFORE INSERT OR UPDATE OR DELETE ON public.plato_familia_variantes FOR EACH ROW EXECUTE FUNCTION public.lf_equiv_guardar_variante();
CREATE FUNCTION public.lf_equiv_guardar_receta() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_catalog AS $$ DECLARE f bigint; BEGIN
 PERFORM lf_equiv_bloquear(); SELECT familia_id INTO f FROM lf_equiv_miembros WHERE plato_id=CASE WHEN TG_OP='DELETE' THEN OLD.plato_id ELSE NEW.plato_id END;
 IF f IS NOT NULL THEN PERFORM lf_equiv_sin_produccion(f); END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END $$;
CREATE TRIGGER lf_equiv_guardar_receta BEFORE INSERT OR UPDATE OR DELETE ON public.plato_ingredientes FOR EACH ROW EXECUTE FUNCTION public.lf_equiv_guardar_receta();
CREATE FUNCTION public.lf_equiv_producir(p_plato bigint,p_fecha date,p_cantidad integer) RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=public,pg_catalog AS $$ DECLARE m record; cantidad_principal numeric; saldo bigint; BEGIN
 PERFORM lf_equiv_bloquear();
 IF p_fecha IS DISTINCT FROM (now() AT TIME ZONE 'America/Lima')::date OR p_cantidad IS NULL OR p_cantidad<=0 THEN RAISE EXCEPTION 'Producción de hoy y cantidad positiva requeridas'; END IF;
 SELECT * INTO STRICT m FROM lf_equiv_miembros WHERE plato_id=p_plato;
 IF NOT m.variante_activa OR NOT m.familia_activa OR NOT EXISTS(SELECT 1 FROM platos WHERE id=p_plato AND disponible) THEN RAISE EXCEPTION 'Presentación deshabilitada'; END IF;
 PERFORM lf_equiv_recetas_validas(m.familia_id);
 SELECT pi.cantidad_base INTO STRICT cantidad_principal FROM plato_ingredientes pi WHERE pi.plato_id=p_plato AND pi.ingrediente_id=m.ingrediente_principal_id;
 PERFORM ajustar_stock_ingrediente(m.ingrediente_principal_id,-cantidad_principal*p_cantidad,'Producción compartida: plato '||p_plato);
 INSERT INTO lf_equiv_pool(familia_id,fecha,producidas,unidades) VALUES(m.familia_id,p_fecha,m.factor::bigint*p_cantidad,m.factor::bigint*p_cantidad)
 ON CONFLICT(familia_id,fecha) DO UPDATE SET producidas=lf_equiv_pool.producidas+excluded.producidas,unidades=lf_equiv_pool.unidades+excluded.unidades RETURNING unidades INTO saldo;
 RETURN least(saldo/m.factor,2147483647)::integer;
END $$;
CREATE OR REPLACE FUNCTION public.agregar_stock_diario(p_plato_id bigint, p_fecha date, p_stock_inicial integer)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    v_hoy date := (now() AT TIME ZONE 'America/Lima')::date;
    v_anterior_inicial integer := 0;
    v_anterior_actual integer := 0;
    v_nuevo_inicial integer := 0;
    v_nuevo_actual integer := 0;
    v_stock_id bigint;
    v_rec record;
    v_stock numeric;
    v_requerido numeric;
BEGIN
    PERFORM public.lf_equiv_bloquear();
    IF EXISTS(SELECT 1 FROM public.lf_equiv_miembros WHERE plato_id=p_plato_id) THEN RETURN public.lf_equiv_producir(p_plato_id,coalesce(p_fecha,v_hoy),p_stock_inicial); END IF;
    IF EXISTS(SELECT 1 FROM public.plato_familia_variantes v JOIN public.plato_familias f ON f.id=v.familia_id WHERE v.plato_id=p_plato_id AND f.stock_compartido) THEN RAISE EXCEPTION 'Falta equivalencia'; END IF;
    IF p_fecha IS NULL THEN p_fecha := v_hoy; END IF;
    IF p_fecha <> v_hoy THEN
        RAISE EXCEPTION 'El stock operativo solo se puede agregar para hoy (%)', v_hoy;
    END IF;
    IF p_stock_inicial IS NULL OR p_stock_inicial <= 0 THEN
        RAISE EXCEPTION 'La cantidad a agregar debe ser mayor que 0';
    END IF;
    IF NOT EXISTS(SELECT 1 FROM public.platos WHERE id=p_plato_id AND disponible) THEN
        RAISE EXCEPTION 'El plato no existe o está deshabilitado';
    END IF;

    PERFORM pg_advisory_xact_lock(p_plato_id);

    SELECT stock_inicial, stock_actual
      INTO v_anterior_inicial, v_anterior_actual
      FROM public.plato_stock_diario
     WHERE plato_id=p_plato_id AND fecha=p_fecha
     FOR UPDATE;

    IF NOT FOUND THEN
        v_anterior_inicial := 0;
        v_anterior_actual := 0;
    END IF;

    IF NOT EXISTS (
        SELECT 1
          FROM public.plato_ingredientes pi
          JOIN public.ingredientes i ON i.id=pi.ingrediente_id
         WHERE pi.plato_id=p_plato_id
           AND i.activo
           AND COALESCE(i.descuento_automatico,true)
    ) THEN
        RAISE EXCEPTION 'Configura al menos un ingrediente automático en la receta antes de preparar stock';
    END IF;

    FOR v_rec IN
        SELECT pi.ingrediente_id, pi.cantidad_base, i.nombre, i.activo
          FROM public.plato_ingredientes pi
          JOIN public.ingredientes i ON i.id=pi.ingrediente_id
         WHERE pi.plato_id=p_plato_id
           AND COALESCE(i.descuento_automatico,true)
         ORDER BY pi.ingrediente_id
    LOOP
        IF NOT v_rec.activo THEN
            RAISE EXCEPTION 'Ingrediente % está inactivo', v_rec.nombre;
        END IF;

        SELECT stock_actual
          INTO v_stock
          FROM public.ingredientes
         WHERE id=v_rec.ingrediente_id
         FOR UPDATE;

        v_requerido := v_rec.cantidad_base * p_stock_inicial;
        IF v_stock < v_requerido THEN
            RAISE EXCEPTION 'No alcanza %: disponible %, requerido % para agregar % porciones',
                v_rec.nombre, v_stock, v_requerido, p_stock_inicial;
        END IF;

        UPDATE public.ingredientes
           SET stock_actual=stock_actual-v_requerido, updated_at=now()
         WHERE id=v_rec.ingrediente_id;

        INSERT INTO public.inventario_movimientos(
            ingrediente_id,tipo,cantidad,stock_anterior,stock_nuevo,motivo
        ) VALUES (
            v_rec.ingrediente_id,'AJUSTE_SALIDA',v_requerido,v_stock,v_stock-v_requerido,
            'Producción adicional de '||p_stock_inicial||' porciones del plato '||p_plato_id
        );
    END LOOP;

    v_nuevo_inicial := v_anterior_inicial + p_stock_inicial;
    v_nuevo_actual := v_anterior_actual + p_stock_inicial;

    INSERT INTO public.plato_stock_diario(
        plato_id,fecha,stock_inicial,stock_actual,activo,inventario_reservado,updated_at
    ) VALUES (
        p_plato_id,p_fecha,v_nuevo_inicial,v_nuevo_actual,true,true,now()
    )
    ON CONFLICT(plato_id,fecha) DO UPDATE SET
        stock_inicial=excluded.stock_inicial,
        stock_actual=excluded.stock_actual,
        activo=true,
        inventario_reservado=true,
        updated_at=now()
    RETURNING id INTO v_stock_id;

    INSERT INTO public.plato_stock_movimientos(
        plato_stock_id,pedido_detalle_id,tipo,cantidad,stock_anterior,stock_nuevo,reversado
    ) VALUES (
        v_stock_id,NULL,'AJUSTE_ENTRADA',p_stock_inicial,v_anterior_actual,v_nuevo_actual,false
    );

    RETURN v_nuevo_actual;
END;
$function$;
CREATE OR REPLACE FUNCTION public.configurar_stock_diario(p_plato_id bigint, p_fecha date, p_stock_inicial integer)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    v_hoy date := (now() AT TIME ZONE 'America/Lima')::date;
    v_anterior_inicial integer := 0;
    v_anterior_actual integer := 0;
    v_vendido integer := 0;
    v_delta integer := 0;
    v_nuevo_actual integer := 0;
    v_reservado boolean := false;
    v_rec record;
    v_stock numeric;
    v_requerido numeric;
BEGIN
    PERFORM public.lf_equiv_bloquear();
    IF EXISTS(SELECT 1 FROM public.plato_familia_variantes v JOIN public.plato_familias f ON f.id=v.familia_id WHERE v.plato_id=p_plato_id AND f.stock_compartido) THEN RAISE EXCEPTION 'Use agregar producción para familias compartidas'; END IF;
    IF p_fecha IS NULL THEN p_fecha := v_hoy; END IF;
    IF p_fecha <> v_hoy THEN RAISE EXCEPTION 'El stock operativo solo se configura para hoy (%)',v_hoy; END IF;
    IF p_stock_inicial IS NULL OR p_stock_inicial < 0 THEN RAISE EXCEPTION 'El stock inicial debe ser 0 o mayor'; END IF;
    IF NOT EXISTS(SELECT 1 FROM public.platos WHERE id=p_plato_id AND disponible) THEN
        RAISE EXCEPTION 'El plato no existe o está deshabilitado';
    END IF;

    SELECT stock_inicial,stock_actual,inventario_reservado
      INTO v_anterior_inicial,v_anterior_actual,v_reservado
      FROM public.plato_stock_diario
     WHERE plato_id=p_plato_id AND fecha=p_fecha
     FOR UPDATE;

    IF NOT FOUND THEN
        v_anterior_inicial:=0; v_anterior_actual:=0; v_reservado:=true;
    END IF;

    v_vendido:=GREATEST(v_anterior_inicial-v_anterior_actual,0);
    IF p_stock_inicial < v_vendido THEN
        RAISE EXCEPTION 'No puedes bajar el stock inicial por debajo de lo ya vendido (% porciones)',v_vendido;
    END IF;

    v_nuevo_actual:=p_stock_inicial-v_vendido;
    v_delta:=CASE WHEN v_reservado THEN p_stock_inicial-v_anterior_inicial ELSE v_nuevo_actual END;

    IF v_delta > 0 AND NOT EXISTS (
        SELECT 1
          FROM public.plato_ingredientes pi
          JOIN public.ingredientes i ON i.id=pi.ingrediente_id
         WHERE pi.plato_id=p_plato_id
           AND i.activo
           AND COALESCE(i.descuento_automatico,true)
    ) THEN
        RAISE EXCEPTION 'Configura al menos un ingrediente automático en la receta antes de preparar stock';
    END IF;

    FOR v_rec IN
        SELECT pi.ingrediente_id,pi.cantidad_base,i.nombre,i.activo
          FROM public.plato_ingredientes pi
          JOIN public.ingredientes i ON i.id=pi.ingrediente_id
         WHERE pi.plato_id=p_plato_id
           AND COALESCE(i.descuento_automatico,true)
         ORDER BY pi.ingrediente_id
    LOOP
        IF NOT v_rec.activo THEN RAISE EXCEPTION 'Ingrediente % está inactivo',v_rec.nombre; END IF;
        SELECT stock_actual INTO v_stock FROM public.ingredientes WHERE id=v_rec.ingrediente_id FOR UPDATE;
        v_requerido:=v_rec.cantidad_base*abs(v_delta);

        IF v_delta > 0 THEN
            IF v_stock < v_requerido THEN
                RAISE EXCEPTION 'No alcanza %: disponible %, requerido % para preparar % porciones adicionales',v_rec.nombre,v_stock,v_requerido,v_delta;
            END IF;
            UPDATE public.ingredientes SET stock_actual=stock_actual-v_requerido,updated_at=now() WHERE id=v_rec.ingrediente_id;
            INSERT INTO public.inventario_movimientos(ingrediente_id,tipo,cantidad,stock_anterior,stock_nuevo,motivo)
            VALUES(v_rec.ingrediente_id,'AJUSTE_SALIDA',v_requerido,v_stock,v_stock-v_requerido,'Producción diaria del plato '||p_plato_id);
        ELSIF v_delta < 0 THEN
            UPDATE public.ingredientes SET stock_actual=stock_actual+v_requerido,updated_at=now() WHERE id=v_rec.ingrediente_id;
            INSERT INTO public.inventario_movimientos(ingrediente_id,tipo,cantidad,stock_anterior,stock_nuevo,motivo)
            VALUES(v_rec.ingrediente_id,'AJUSTE_ENTRADA',v_requerido,v_stock,v_stock+v_requerido,'Reducción de producción diaria del plato '||p_plato_id);
        END IF;
    END LOOP;

    INSERT INTO public.plato_stock_diario(plato_id,fecha,stock_inicial,stock_actual,activo,inventario_reservado,updated_at)
    VALUES(p_plato_id,p_fecha,p_stock_inicial,v_nuevo_actual,true,true,now())
    ON CONFLICT(plato_id,fecha) DO UPDATE SET
        stock_inicial=excluded.stock_inicial,stock_actual=excluded.stock_actual,
        activo=true,inventario_reservado=true,updated_at=now();

    RETURN v_nuevo_actual;
END;
$function$;
CREATE FUNCTION public.lf_equiv_reponer(p_plato bigint,p_fecha date,p_cantidad integer) RETURNS integer LANGUAGE sql SET search_path=public,pg_catalog AS $$ SELECT public.agregar_stock_diario(p_plato,p_fecha,p_cantidad) $$;
CREATE OR REPLACE FUNCTION public.fn_pedido_detalle_descontar_stock()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    m record; r record; anterior numeric;
    v_stock_id bigint;
    v_stock_actual integer;
    v_fecha date := (now() AT TIME ZONE 'America/Lima')::date;
BEGIN
    IF NEW.estado = 'CANCELADO' THEN RETURN NEW; END IF;
    PERFORM public.lf_equiv_bloquear();
    IF NOT EXISTS(SELECT 1 FROM public.platos WHERE id=NEW.plato_id AND disponible) THEN RAISE EXCEPTION 'Plato deshabilitado'; END IF;
    IF EXISTS(SELECT 1 FROM plato_familia_variantes v JOIN plato_familias f ON f.id=v.familia_id WHERE v.plato_id=NEW.plato_id AND (NOT v.activo OR NOT f.activo OR (f.stock_compartido AND v.unidades_equivalentes IS NULL))) THEN RAISE EXCEPTION 'Presentación no disponible'; END IF;
    SELECT * INTO m FROM public.lf_equiv_miembros WHERE plato_id=NEW.plato_id;
    IF FOUND THEN
      PERFORM public.lf_equiv_recetas_validas(m.familia_id);
      UPDATE lf_equiv_pool SET unidades=unidades-m.factor::bigint*NEW.cantidad WHERE familia_id=m.familia_id AND fecha=v_fecha AND unidades>=m.factor::bigint*NEW.cantidad;
      IF NOT FOUND THEN RAISE EXCEPTION 'Stock compartido insuficiente para el plato %',NEW.plato_id; END IF;
      INSERT INTO lf_equiv_ventas(detalle_id,familia_id,fecha,unidades) VALUES(NEW.id,m.familia_id,v_fecha,m.factor::bigint*NEW.cantidad);
      FOR r IN SELECT pi.ingrediente_id,pi.cantidad_base*NEW.cantidad AS requerido,i.activo,i.nombre FROM plato_ingredientes pi JOIN ingredientes i ON i.id=pi.ingrediente_id WHERE pi.plato_id=NEW.plato_id AND i.descuento_automatico AND i.id<>m.ingrediente_principal_id ORDER BY i.id LOOP
        SELECT stock_actual INTO STRICT anterior FROM ingredientes WHERE id=r.ingrediente_id FOR UPDATE;
        IF NOT r.activo OR anterior<r.requerido THEN RAISE EXCEPTION 'Ingrediente insuficiente o inactivo: %',r.nombre; END IF;
        UPDATE ingredientes SET stock_actual=anterior-r.requerido,updated_at=now() WHERE id=r.ingrediente_id;
        INSERT INTO inventario_movimientos(ingrediente_id,tipo,cantidad,stock_anterior,stock_nuevo,pedido_detalle_id,motivo) VALUES(r.ingrediente_id,'SALIDA_VENTA',r.requerido,anterior,anterior-r.requerido,NEW.id,'Complementos de presentación compartida');
      END LOOP;
      RETURN NEW;
    END IF;

    SELECT id, stock_actual INTO v_stock_id, v_stock_actual
      FROM plato_stock_diario
     WHERE plato_id=NEW.plato_id AND fecha=v_fecha AND activo
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'El plato % no tiene stock habilitado para hoy', NEW.plato_id;
    END IF;
    IF v_stock_actual < NEW.cantidad THEN
        RAISE EXCEPTION 'Stock diario insuficiente para el plato %. Disponible: %, solicitado: %',
            NEW.plato_id, v_stock_actual, NEW.cantidad;
    END IF;

    UPDATE plato_stock_diario SET stock_actual=stock_actual-NEW.cantidad, updated_at=now() WHERE id=v_stock_id;
    INSERT INTO plato_stock_movimientos(plato_stock_id,pedido_detalle_id,tipo,cantidad,stock_anterior,stock_nuevo)
    VALUES(v_stock_id,NEW.id,'SALIDA_VENTA',NEW.cantidad,v_stock_actual,v_stock_actual-NEW.cantidad);
    RETURN NEW;
END;
$function$;
CREATE OR REPLACE FUNCTION public.fn_pedido_detalle_reponer_stock()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    v_pool record;
    v_mov record;
    v_anterior numeric(14,3);
    v_stock_mov record;
    v_stock_anterior integer;
BEGIN
    IF OLD.estado <> 'CANCELADO' AND NEW.estado = 'CANCELADO' THEN
        PERFORM public.lf_equiv_bloquear();
        UPDATE lf_equiv_ventas SET reversado=true WHERE detalle_id=NEW.id AND NOT reversado RETURNING familia_id,fecha,unidades INTO v_pool;
        IF FOUND THEN UPDATE lf_equiv_pool SET unidades=unidades+v_pool.unidades WHERE familia_id=v_pool.familia_id AND fecha=v_pool.fecha; END IF;
        FOR v_mov IN
            SELECT * FROM inventario_movimientos
             WHERE pedido_detalle_id = NEW.id
               AND tipo = 'SALIDA_VENTA'
               AND NOT reversado
             ORDER BY id
             FOR UPDATE
        LOOP
            SELECT stock_actual INTO v_anterior
              FROM ingredientes
             WHERE id = v_mov.ingrediente_id
             FOR UPDATE;

            UPDATE ingredientes
               SET stock_actual = stock_actual + v_mov.cantidad,
                   updated_at = now()
             WHERE id = v_mov.ingrediente_id;

            INSERT INTO inventario_movimientos(
                ingrediente_id, tipo, cantidad, stock_anterior, stock_nuevo,
                pedido_detalle_id, motivo
            ) VALUES (
                v_mov.ingrediente_id, 'DEVOLUCION_CANCELACION', v_mov.cantidad,
                v_anterior, v_anterior + v_mov.cantidad, NEW.id,
                'Reposición por cancelación de pedido'
            );

            UPDATE inventario_movimientos SET reversado = true WHERE id = v_mov.id;
        END LOOP;

        FOR v_stock_mov IN
            SELECT * FROM plato_stock_movimientos
             WHERE pedido_detalle_id = NEW.id
               AND tipo = 'SALIDA_VENTA'
               AND NOT reversado
             ORDER BY id
             FOR UPDATE
        LOOP
            SELECT stock_actual INTO v_stock_anterior
              FROM plato_stock_diario
             WHERE id = v_stock_mov.plato_stock_id
             FOR UPDATE;

            UPDATE plato_stock_diario
               SET stock_actual = stock_actual + v_stock_mov.cantidad,
                   updated_at = now()
             WHERE id = v_stock_mov.plato_stock_id;

            INSERT INTO plato_stock_movimientos(
                plato_stock_id, pedido_detalle_id, tipo, cantidad,
                stock_anterior, stock_nuevo
            ) VALUES (
                v_stock_mov.plato_stock_id, NEW.id, 'DEVOLUCION_CANCELACION',
                v_stock_mov.cantidad, v_stock_anterior,
                v_stock_anterior + v_stock_mov.cantidad
            );

            UPDATE plato_stock_movimientos SET reversado = true WHERE id = v_stock_mov.id;
        END LOOP;
    END IF;

    RETURN NEW;
END;
$function$;
CREATE FUNCTION public.lf_equiv_linea_inmutable() RETURNS trigger LANGUAGE plpgsql SET search_path=public,pg_catalog AS $$ BEGIN
 IF EXISTS(SELECT 1 FROM lf_equiv_ventas WHERE detalle_id=OLD.id) THEN
 IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Cancele la línea; no la elimine'; END IF;
 IF NEW.plato_id IS DISTINCT FROM OLD.plato_id OR NEW.cantidad IS DISTINCT FROM OLD.cantidad OR (OLD.estado='CANCELADO' AND NEW.estado<>'CANCELADO') THEN RAISE EXCEPTION 'Cancele y cree una línea nueva'; END IF;
 END IF;
 IF TG_OP='DELETE' THEN RETURN OLD; END IF; RETURN NEW;
END $$;
CREATE TRIGGER lf_equiv_linea_inmutable BEFORE UPDATE OR DELETE ON public.pedido_detalles FOR EACH ROW EXECUTE FUNCTION public.lf_equiv_linea_inmutable();
CREATE OR REPLACE FUNCTION public.web_crear_pedido(p_email text, p_password text, p_items jsonb, p_tipo text, p_direccion text DEFAULT NULL::text, p_latitud numeric DEFAULT NULL::numeric, p_longitud numeric DEFAULT NULL::numeric, p_telefono text DEFAULT NULL::text, p_cupon text DEFAULT NULL::text, p_observacion text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    v_cliente bigint; v_cliente_nombre text; v_item jsonb; v_tipo text; v_id bigint; v_qty integer;
    v_regular numeric(12,2):=0; v_combo_desc numeric(12,2):=0; v_cupon_desc numeric(12,2):=0;
    v_total_desc numeric(12,2):=0; v_envio numeric(10,2):=0; v_total numeric(12,2); v_pedido bigint;
    v_codigo text; v_precio numeric(10,2); v_nombre text; v_combo_precio numeric(10,2); v_combo_regular numeric(12,2); v_extra_code text; v_extra_price numeric(10,2);
    v_cupon_id bigint; q web_cupones%ROWTYPE; v_usos integer; d web_delivery_config%ROWTYPE; v_dist numeric(10,3); cp record;
    v_horario jsonb; v_stock integer;
BEGIN
    PERFORM public.lf_equiv_bloquear();
    v_cliente := _web_cliente_id(p_email,p_password);
    IF v_cliente IS NULL THEN RAISE EXCEPTION 'Sesion de cliente invalida'; END IF;
    IF p_items IS NULL OR jsonb_typeof(p_items)<>'array' OR jsonb_array_length(p_items)=0 THEN RAISE EXCEPTION 'El pedido esta vacio'; END IF;
    p_tipo := upper(coalesce(p_tipo,''));
    IF p_tipo NOT IN ('DELIVERY','RECOJO') THEN RAISE EXCEPTION 'Tipo de entrega invalido'; END IF;
    SELECT nombre||' '||apellido INTO v_cliente_nombre FROM clientes WHERE id=v_cliente;

    -- Horario de atencion: si esta gestionado y fuera de rango, no se
    -- acepta el pedido aunque el cliente haya saltado la validacion del
    -- navegador.
    v_horario := public._negocio_estado();
    IF NOT (v_horario->>'abierto')::boolean THEN
        RAISE EXCEPTION 'Cerrado por ahora. Abrimos hoy a las % hasta las %.', v_horario->>'hora_apertura', v_horario->>'hora_cierre';
    END IF;

    -- Calculo servidor: no se confia en precios enviados por JavaScript.
    -- Ademas se bloquea (FOR UPDATE) cada plato involucrado para que dos
    -- pedidos simultaneos no puedan dejar el stock en negativo.
    FOR v_item IN SELECT value FROM jsonb_array_elements(p_items) LOOP
        v_tipo := upper(coalesce(v_item->>'tipo',''));
        v_id := (v_item->>'id')::bigint;
        v_qty := greatest(1,least(50,(v_item->>'cantidad')::integer));
        IF v_tipo='PLATO' THEN
            SELECT p.precio,p.nombre,s.stock_disponible INTO v_precio,v_nombre,v_stock FROM platos p JOIN lf_equiv_disponibilidad s ON s.plato_id=p.id WHERE p.id=v_id AND p.disponible FOR UPDATE OF p;
            IF NOT FOUND THEN RAISE EXCEPTION 'Un plato ya no esta disponible'; END IF;
            IF v_stock IS NOT NULL AND v_stock<v_qty THEN RAISE EXCEPTION 'No hay stock suficiente de %', v_nombre; END IF;
            v_regular := v_regular + v_precio*v_qty;
        ELSIF v_tipo='PERSONALIZADO' THEN
            SELECT p.precio,p.nombre,s.stock_disponible INTO v_precio,v_nombre,v_stock FROM platos p JOIN lf_equiv_disponibilidad s ON s.plato_id=p.id WHERE p.id=v_id AND p.disponible FOR UPDATE OF p;
            IF NOT FOUND THEN RAISE EXCEPTION 'La base personalizada ya no esta disponible'; END IF;
            IF v_stock IS NOT NULL AND v_stock<v_qty THEN RAISE EXCEPTION 'No hay stock suficiente de %', v_nombre; END IF;
            v_extra_code := upper(coalesce(v_item->>'extra','NINGUNO'));
            v_extra_price := CASE v_extra_code WHEN 'TOCINO' THEN 3.00 WHEN 'QUESO' THEN 3.00 WHEN 'NINGUNO' THEN 0 ELSE NULL END;
            IF v_extra_price IS NULL THEN RAISE EXCEPTION 'Extra personalizado invalido'; END IF;
            v_regular := v_regular + (v_precio+v_extra_price)*v_qty;
        ELSIF v_tipo='COMBO' THEN
            SELECT precio,nombre INTO v_combo_precio,v_nombre FROM web_combos WHERE id=v_id AND _web_combo_vigente(id,now());
            IF NOT FOUND THEN RAISE EXCEPTION 'Un combo ya no esta vigente'; END IF;
            SELECT coalesce(sum(p.precio*cp.cantidad),0) INTO v_combo_regular
            FROM web_combo_platos cp JOIN platos p ON p.id=cp.plato_id AND p.disponible WHERE cp.combo_id=v_id;
            IF v_combo_regular<=0 THEN RAISE EXCEPTION 'Combo sin platos disponibles'; END IF;
            FOR cp IN SELECT p.id,p.nombre,s.stock_disponible AS stock,x.cantidad
                      FROM web_combo_platos x JOIN platos p ON p.id=x.plato_id JOIN lf_equiv_disponibilidad s ON s.plato_id=p.id
                      WHERE x.combo_id=v_id FOR UPDATE OF p LOOP
                IF cp.stock IS NOT NULL AND cp.stock<cp.cantidad*v_qty THEN
                    RAISE EXCEPTION 'No hay stock suficiente de % para el combo', cp.nombre;
                END IF;
            END LOOP;
            v_regular := v_regular + v_combo_regular*v_qty;
            v_combo_desc := v_combo_desc + (v_combo_regular-v_combo_precio)*v_qty;
        ELSE
            RAISE EXCEPTION 'Tipo de item invalido';
        END IF;
    END LOOP;

    IF v_combo_desc < 0 THEN RAISE EXCEPTION 'Existe un combo con precio superior al precio regular'; END IF;

    IF nullif(btrim(coalesce(p_cupon,'')),'') IS NOT NULL THEN
        SELECT * INTO q FROM web_cupones WHERE upper(codigo)=upper(btrim(p_cupon)) AND activo LIMIT 1;
        IF NOT FOUND THEN RAISE EXCEPTION 'Cupon invalido'; END IF;
        IF q.fecha_inicio IS NOT NULL AND now()<q.fecha_inicio THEN RAISE EXCEPTION 'Cupon aun no disponible'; END IF;
        IF q.fecha_fin IS NOT NULL AND now()>q.fecha_fin THEN RAISE EXCEPTION 'Cupon expirado'; END IF;
        IF (v_regular-v_combo_desc)<q.minimo_compra THEN RAISE EXCEPTION 'Compra minima de cupon no alcanzada'; END IF;
        IF EXISTS (SELECT 1 FROM web_cupon_usos WHERE cupon_id=q.id AND cliente_id=v_cliente) THEN RAISE EXCEPTION 'Cupon ya utilizado'; END IF;
        SELECT count(*) INTO v_usos FROM web_cupon_usos WHERE cupon_id=q.id;
        IF q.limite_usos IS NOT NULL AND v_usos>=q.limite_usos THEN RAISE EXCEPTION 'Cupon agotado'; END IF;
        v_cupon_id:=q.id;
        v_cupon_desc := CASE WHEN q.tipo='PORCENTAJE' THEN round((v_regular-v_combo_desc)*q.valor/100,2) ELSE least(q.valor,v_regular-v_combo_desc) END;
    END IF;

    IF p_tipo='DELIVERY' THEN
        SELECT * INTO d FROM web_delivery_config WHERE id=1;
        IF NOT d.activo OR d.latitud IS NULL OR d.longitud IS NULL THEN RAISE EXCEPTION 'Delivery no configurado por el administrador'; END IF;
        IF p_latitud IS NULL OR p_longitud IS NULL OR nullif(btrim(coalesce(p_direccion,'')),'') IS NULL THEN RAISE EXCEPTION 'Selecciona tu ubicacion exacta en el mapa'; END IF;
        v_dist := _web_distancia_km(d.latitud,d.longitud,p_latitud,p_longitud);
        IF v_dist>d.radio_maximo_km THEN RAISE EXCEPTION 'La ubicacion esta fuera del radio de delivery'; END IF;
        v_envio := round(greatest(d.tarifa_minima,v_dist*d.precio_km),2);
    ELSE
        p_direccion := 'Recojo en tienda';
    END IF;

    v_total_desc := round(v_combo_desc+v_cupon_desc,2);
    v_total := round(v_regular+v_envio-v_total_desc,2);
    IF v_total<=0 THEN RAISE EXCEPTION 'Total de pedido invalido'; END IF;
    v_codigo := 'WEB-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12));

    INSERT INTO pedidos(codigo,tipo,origen,cliente_id,cliente_nombre,cliente_telefono,direccion_entrega,estado,total,costo_envio,descuento,observacion_extra,clave_idempotencia)
    VALUES(v_codigo,p_tipo,'WEB',v_cliente,v_cliente_nombre,nullif(btrim(p_telefono),''),p_direccion,'EN_PROCESO',v_total,v_envio,v_total_desc,left(p_observacion,255),gen_random_uuid())
    RETURNING id INTO v_pedido;

    FOR v_item IN SELECT value FROM jsonb_array_elements(p_items) LOOP
        v_tipo := upper(v_item->>'tipo'); v_id := (v_item->>'id')::bigint; v_qty := greatest(1,least(50,(v_item->>'cantidad')::integer));
        IF v_tipo='PLATO' THEN
            SELECT precio INTO v_precio FROM platos WHERE id=v_id;
            INSERT INTO pedido_detalles(pedido_id,plato_id,cantidad,precio_unitario,subtotal,estado)
            VALUES(v_pedido,v_id,v_qty,v_precio,round(v_precio*v_qty,2),'PENDIENTE');

        ELSIF v_tipo='PERSONALIZADO' THEN
            SELECT precio INTO v_precio FROM platos WHERE id=v_id;
            v_extra_code := upper(coalesce(v_item->>'extra','NINGUNO'));
            v_extra_price := CASE v_extra_code WHEN 'TOCINO' THEN 3.00 WHEN 'QUESO' THEN 3.00 ELSE 0 END;
            INSERT INTO pedido_detalles(pedido_id,plato_id,cantidad,precio_unitario,subtotal,observacion_extra,estado)
            VALUES(v_pedido,v_id,v_qty,v_precio+v_extra_price,round((v_precio+v_extra_price)*v_qty,2),CASE v_extra_code WHEN 'TOCINO' THEN 'Personalizado: Tocino ahumado' WHEN 'QUESO' THEN 'Personalizado: Doble queso' ELSE 'Personalizado: sin extra' END,'PENDIENTE');

        ELSE
            FOR cp IN SELECT x.plato_id,x.cantidad,p.precio FROM web_combo_platos x JOIN platos p ON p.id=x.plato_id WHERE x.combo_id=v_id LOOP
                INSERT INTO pedido_detalles(pedido_id,plato_id,cantidad,precio_unitario,subtotal,observacion_extra,estado)
                VALUES(v_pedido,cp.plato_id,cp.cantidad*v_qty,cp.precio,round(cp.precio*cp.cantidad*v_qty,2),'Parte de combo web','PENDIENTE');

            END LOOP;
        END IF;
    END LOOP;

    INSERT INTO pedidos_entregas(pedido_id,estado,direccion_snapshot,receptor,telefono,latitud,longitud,distancia_km,costo_envio_snapshot)
    VALUES(v_pedido,'PREPARANDO',p_direccion,v_cliente_nombre,nullif(btrim(p_telefono),''),p_latitud,p_longitud,v_dist,v_envio)
    ON CONFLICT (pedido_id) DO UPDATE SET direccion_snapshot=excluded.direccion_snapshot,latitud=excluded.latitud,longitud=excluded.longitud,distancia_km=excluded.distancia_km,costo_envio_snapshot=excluded.costo_envio_snapshot,updated_at=now();

    INSERT INTO pagos(pedido_id,monto,metodo,referencia,proveedor,transaccion_externa)
    VALUES(v_pedido,v_total,'ONLINE','PAGO-WEB-SIMULADO','WEB-DEMO',v_codigo);

    IF v_cupon_id IS NOT NULL THEN
        INSERT INTO web_cupon_usos(cupon_id,cliente_id,pedido_id,descuento) VALUES(v_cupon_id,v_cliente,v_pedido,v_cupon_desc);
    END IF;

    RETURN jsonb_build_object('ok',true,'pedido_id',v_pedido,'codigo',v_codigo,'subtotal_regular',v_regular,'descuento',v_total_desc,'costo_envio',v_envio,'distancia_km',v_dist,'total',v_total,'estado','EN_PROCESO');
END $function$;
CREATE OR REPLACE FUNCTION public.web_catalogo()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT jsonb_build_object(
    'horario', (SELECT public._negocio_estado()),
    'categorias', COALESCE((
        SELECT jsonb_agg(jsonb_build_object('id',c.id,'nombre',c.nombre,'orden',c.orden) ORDER BY c.orden,c.nombre)
        FROM categorias c WHERE c.activo
    ), '[]'::jsonb),
    'platos', COALESCE((
        SELECT jsonb_agg(jsonb_build_object(
            'id',p.id,'nombre',p.nombre,'descripcion',p.descripcion,'precio',p.precio,
            'categoria_id',p.categoria_id,'categoria',c.nombre,'tiempo_preparacion',p.tiempo_preparacion,
            'stock', (SELECT stock_disponible FROM public.lf_equiv_disponibilidad WHERE plato_id=p.id),
            'imagen', CASE
                WHEN pi.url_publica IS NOT NULL THEN pi.url_publica
                WHEN pi.contenido_base64 IS NOT NULL THEN 'data:'||coalesce(pi.mime_type,'image/jpeg')||';base64,'||pi.contenido_base64
                ELSE NULL END
        ) ORDER BY c.orden,p.nombre)
        FROM platos p
        JOIN categorias c ON c.id=p.categoria_id AND c.activo
        JOIN LATERAL (
            SELECT x.url_publica,x.contenido_base64,x.mime_type
            FROM platos_imagenes x
            WHERE x.plato_id=p.id AND (x.url_publica IS NOT NULL OR x.contenido_base64 IS NOT NULL)
            ORDER BY x.principal DESC,x.orden,x.id
            LIMIT 1
        ) pi ON true
        WHERE p.disponible
    ), '[]'::jsonb),
    'combos', COALESCE((
        SELECT jsonb_agg(jsonb_build_object(
            'id',co.id,'nombre',co.nombre,'descripcion',co.descripcion,'precio',co.precio,
            'imagen','data:'||coalesce(co.imagen_mime,'image/jpeg')||';base64,'||co.imagen_base64,
            'items',(SELECT jsonb_agg(jsonb_build_object('plato_id',cp.plato_id,'nombre',p.nombre,'cantidad',cp.cantidad) ORDER BY p.nombre)
                     FROM web_combo_platos cp JOIN platos p ON p.id=cp.plato_id WHERE cp.combo_id=co.id)
        ) ORDER BY co.nombre)
        FROM web_combos co
        WHERE _web_combo_vigente(co.id,now())
    ), '[]'::jsonb),
    'cupones', COALESCE((
        SELECT jsonb_agg(jsonb_build_object('id',q.id,'codigo',q.codigo,'descripcion',q.descripcion,'tipo',q.tipo,'valor',q.valor,'minimo_compra',q.minimo_compra) ORDER BY q.id DESC)
        FROM web_cupones q
        WHERE q.activo AND q.visible_publico
          AND (q.fecha_inicio IS NULL OR now()>=q.fecha_inicio)
          AND (q.fecha_fin IS NULL OR now()<=q.fecha_fin)
          AND (q.limite_usos IS NULL OR (SELECT count(*) FROM web_cupon_usos u WHERE u.cupon_id=q.id) < q.limite_usos)
    ), '[]'::jsonb),
    'delivery', (SELECT jsonb_build_object('activo',d.activo,'precio_km',d.precio_km,'tarifa_minima',d.tarifa_minima,'radio_maximo_km',d.radio_maximo_km,'latitud',d.latitud,'longitud',d.longitud) FROM web_delivery_config d WHERE d.id=1)
);
$function$;
CREATE OR REPLACE FUNCTION public.lf_web_disponibilidad_v1() RETURNS jsonb LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,public AS $$
 SELECT coalesce(jsonb_agg(jsonb_build_object('id',p.id,'stock_hoy',CASE WHEN d.grupo_stock IS NOT NULL THEN d.stock_disponible ELSE coalesce(o.stock_hoy,0) END,
 'disponible_hoy',CASE WHEN d.grupo_stock IS NOT NULL THEN d.stock_disponible>0 ELSE coalesce(o.disponible_hoy,false) END,
 'grupo_stock',d.grupo_stock,'unidades_por_presentacion',d.unidades_por_presentacion,'unidades_stock',d.unidades_stock,
 'familia_id',v.familia_id,'familia_nombre',f.nombre,'variante_etiqueta',v.etiqueta,'variante_orden',v.orden,
 'familia_publicada',CASE WHEN v.plato_id IS NULL THEN NULL ELSE f.activo AND v.activo END) ORDER BY p.id),'[]'::jsonb)
 FROM public.platos p LEFT JOIN public.vw_carta_stock_publico o ON o.plato_id=p.id
 LEFT JOIN public.lf_equiv_disponibilidad d ON d.plato_id=p.id LEFT JOIN public.plato_familia_variantes v ON v.plato_id=p.id LEFT JOIN public.plato_familias f ON f.id=v.familia_id
 WHERE p.disponible;
$$;
REVOKE ALL ON FUNCTION public.lf_web_disponibilidad_v1() FROM PUBLIC,anon,authenticated;
GRANT EXECUTE ON FUNCTION public.lf_web_disponibilidad_v1() TO anon,authenticated;
-- Revocar EXECUTE por defecto de todas las funciones auxiliares; sólo propietario/rol DB autorizado.
DO $$ DECLARE r record; BEGIN FOR r IN SELECT p.oid::regprocedure AS firma FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace WHERE n.nspname='public' AND p.proname LIKE 'lf_equiv_%' LOOP EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC,anon,authenticated',r.firma); END LOOP; END $$;
DO $$ DECLARE f record; BEGIN FOR f IN SELECT id FROM plato_familias WHERE stock_compartido LOOP PERFORM lf_equiv_recetas_validas(f.id); END LOOP; END $$;
NOTIFY pgrst,'reload schema';
SELECT (SELECT count(*) FROM public.pedidos WHERE cerrado IS NOT TRUE AND estado<>'CANCELADO') AS pedidos_abiertos,
 (SELECT count(*) FROM public.plato_familias WHERE stock_compartido) AS familias_compartidas,
 (SELECT count(*) FROM public.plato_familia_variantes) AS variantes,
 (SELECT count(*) FROM public.ingredientes WHERE activo) AS ingredientes_activos,
 (SELECT count(*) FROM public.platos) AS platos,
 (SELECT count(*) FROM public.lf_equiv_pool) AS lotes_producidos;
COMMIT;
