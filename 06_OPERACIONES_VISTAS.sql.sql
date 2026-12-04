

-----------------OPERACIONES VISTAS-----------------------

-- OPERACIÓN 1: Registrar una venta con su detalle y descontar stock

--  Insertar la factura por el micrófono (140.00)
INSERT INTO factura (clienteid, empleadoid, tipoventa, metodopago, total)
VALUES (1, 1, 'Directa', 'QR', 140.00);

--  Insertar el detalle 
INSERT INTO detalle_factura (facturaid, productoid, cantidad, preciounitario, subtotal)
VALUES (40, 33, 1, 140.00, 140.00);

--  Descontar 1 unidad del stock del producto 33 (de 4 pasará a 3)
UPDATE productos
SET stock = stock - 1
WHERE productoid = 33;

-- VERIFICACION Operacion 1:
SELECT * FROM factura ORDER BY facturaid DESC LIMIT 1;
SELECT * FROM detalle_factura ORDER BY detalle_facturaid DESC LIMIT 1;
SELECT productoid, nombre, precio_venta, stock FROM productos WHERE productoid = 33;


---===================================================================================
-- OPERACIÓN 2: Completar saldo de un pedido reservado

-- 1. Insertar nuevo pedido con anticipo del 50% (sin tocar stock) 
--ya que solo estamos probando el completar saldo
INSERT INTO pedidos (clienteid, empleadoid, monto_total, monto_anticipo, saldo_pendiente, estado_venta)
VALUES (1, 1, 1200.00, 600.00, 600.00, 'Pendiente');

-- Ver el pedidoid nuevo creado
SELECT MAX(pedidoid) AS ultimo_pedido FROM pedidos;

-- LLENAMOS EL detalle pedido
INSERT INTO detalle_pedido (pedidoid, productoid, cantidad, precio_unitario, subtotal)
VALUES (3, 10, 1, 1200.00, 1200.00);
-- 2. Completar saldo del pedido reservado
UPDATE pedidos
SET monto_anticipo = monto_total,
    saldo_pendiente = 0.00,
    estado_venta = 'Completado'
WHERE pedidoid = 3;

--VERIFICACION Operacion 2:
SELECT pedidoid, monto_total, monto_anticipo, saldo_pendiente, estado_venta
FROM pedidos
WHERE pedidoid = 3;

--========================================================================
-- OPERACIÓN 3: Actualizar precio de venta de un producto del catálogo

UPDATE productos
SET precio_venta = 180.00
WHERE productoid = 38;

-- Verificación Operación 3
SELECT productoid, nombre, precio_compra, precio_venta
FROM productos
WHERE productoid = 38;

--========================================================================

-- VISTA: Catálogo y disponibilidad para ventas (sin costos internos)
CREATE OR REPLACE VIEW v_catalogo_ventas AS
SELECT
    p.productoid,
    c.nombre AS categoria,
    p.nombre AS producto,
    p.precio_venta,
    p.stock,
    p.requiere_imei
FROM productos p
LEFT JOIN categorias c ON p.categoriaid = c.categoriaid;

-- Consulta de prueba de la vista
SELECT * FROM v_catalogo_ventas;