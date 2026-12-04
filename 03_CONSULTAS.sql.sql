---LAS 12 CONSULTAS
-- ============================================================================
-- PROYECTO CELUSOFT - ARCHIVO 03_consultas.sql
-- ============================================================================

-- C-01 (Básica - filtro): "¿Cuántos micrófonos tengo disponibles ahorita en la tienda y cuáles son?"
SELECT
    productoid,
    nombre,
    marca,
    precio_venta,
    stock AS disponibles
FROM productos
WHERE (nombre ILIKE '%micrófono%' OR nombre ILIKE '%microfono%')
  AND stock > 0
ORDER BY stock DESC;

-- C-02 (Básica - filtro y orden): "¿Qué celulares tenemos ahorita que cuesten 3.000 bolivianos o más, ordenados del más caro al más barato?"
SELECT
    productoid,
    nombre,
    marca,
    precio_venta,
    stock
FROM productos
WHERE requiere_imei = TRUE
  AND precio_venta >= 3000.00
ORDER BY precio_venta DESC;

-- C-03 (Básica - función de fecha): "¿Qué ventas hicimos en octubre que pasaron de 1.000 bolivianos y qué día exacto cayeron?"
SELECT
    facturaid,
    TO_CHAR(fechahora, 'DD/MM/YYYY') AS fecha,
    tipoventa,
    metodopago,
    total
FROM factura
WHERE EXTRACT(YEAR FROM fechahora) = 2026
  AND EXTRACT(MONTH FROM fechahora) = 10
  AND total > 1000.00
ORDER BY fechahora ASC;


-- C-04 (JOIN): "¿Qué ventas atendió cada empleado y a qué cliente le vendió?"
SELECT
    f.facturaid,
    TO_CHAR(f.fechahora, 'YYYY-MM-DD') AS fecha_venta,
    CONCAT(e.nombre, ' ', e.apellido) AS empleado,
    e.rol,
    COALESCE(NULLIF(CONCAT_WS(' ', c.nombre, c.apellido), ''), 'Sin Nombre') AS cliente,
    f.tipoventa,
    f.metodopago,
    f.total
FROM factura f
INNER JOIN empleados e 
ON f.empleadoid = e.empleadoid
INNER JOIN clientes c 
ON f.clienteid = c.clienteid
ORDER BY f.facturaid ASC;
-- C-05 (JOIN): "¿Qué celulares salieron vendidos, en qué factura fue y qué número de IMEI tenía cada uno?"
SELECT
    f.facturaid,
    TO_CHAR(f.fechahora, 'YYYY-MM-DD') AS fecha_venta,
    pr.nombre AS celular,
    pr.marca,
    i.imei,
    df.preciounitario
FROM detalle_factura df
INNER JOIN factura f ON df.facturaid = f.facturaid
INNER JOIN productos pr ON df.productoid = pr.productoid
INNER JOIN imei i ON df.imeiid = i.imeiid
ORDER BY f.facturaid ASC;

-- C-06 (LEFT JOIN ... IS NULL): "¿Qué productos que tenemos registrados en la tienda que nunca se vendieron ni una sola vez?"
SELECT
    pr.productoid,
    c.nombre AS categoria,
    pr.nombre AS producto,
    pr.marca,
    pr.precio_venta,
    pr.stock
FROM productos pr
INNER JOIN categorias c ON pr.categoriaid = c.categoriaid
LEFT JOIN detalle_factura df ON pr.productoid = df.productoid
WHERE df.detalle_facturaid IS NULL
ORDER BY c.nombre, pr.nombre;

-- C-07 (JOIN + agregación): "¿Cuántos celulares se vendieron en total en octubre?"
SELECT
    COALESCE(SUM(df.cantidad), 0) AS celulares_vendidos_octubre
FROM detalle_factura df
INNER JOIN factura f 
ON df.facturaid = f.facturaid
INNER JOIN productos pr 
ON df.productoid = pr.productoid
WHERE pr.requiere_imei = TRUE
  AND EXTRACT(YEAR FROM f.fechahora) = 2026
  AND EXTRACT(MONTH FROM f.fechahora) = 10;

-- C-08 (GROUP BY + HAVING): "¿Cuánto entró por cada método de pago, pero muéstrame solo los que pasaron de 30.000 bolivianos?"
SELECT
    metodopago,
    COUNT(*) AS cantidad_ventas,
    SUM(total) AS total_recaudado
FROM factura
GROUP BY metodopago
HAVING SUM(total) > 30000.00
ORDER BY total_recaudado DESC;

-- C-09 (GROUP BY + HAVING): "¿Qué productos tuvieron más movimiento, o sea que se vendieron 2 o más unidades en total?"
SELECT
    pr.productoid,
    pr.nombre,
    pr.marca,
    SUM(df.cantidad) AS unidades_vendidas,
    SUM(df.subtotal) AS monto_vendido
FROM detalle_factura df
INNER JOIN productos pr 
ON df.productoid = pr.productoid
GROUP BY pr.productoid, pr.nombre, pr.marca
HAVING SUM(df.cantidad) >= 2
ORDER BY unidades_vendidas DESC;

-- C-10 (GROUP BY + HAVING): "¿Qué productos nos dejaron más de 100 bolivianos de ganancia en octubre?"
SELECT
    pr.productoid,
    pr.nombre,
    pr.marca,
    SUM(df.cantidad) AS unidades_octubre,
    SUM(df.subtotal - (pr.precio_compra * df.cantidad)) AS ganancia_octubre
FROM detalle_factura df
INNER JOIN factura f 
ON df.facturaid = f.facturaid
INNER JOIN productos pr 
ON df.productoid = pr.productoid
WHERE EXTRACT(YEAR FROM f.fechahora) = 2026
  AND EXTRACT(MONTH FROM f.fechahora) = 10
GROUP BY pr.productoid, pr.nombre, pr.marca
HAVING SUM(df.subtotal - (pr.precio_compra * df.cantidad)) > 100.00
ORDER BY ganancia_octubre DESC;

-- C-11 :
-- "¿Cuánto se ganó cada mes y cuál fue el mes en que más ganamos?"
SELECT
    UPPER(BTRIM(TO_CHAR(DATE_TRUNC('month', f.fechahora), 'Month YYYY'))) AS mes,
    SUM(df.subtotal - (pr.precio_compra * df.cantidad)) AS ganancia_mensual,
    CASE
        WHEN SUM(df.subtotal - (pr.precio_compra * df.cantidad)) = (
            SELECT MAX(ganancia_mes)
            FROM (
                SELECT SUM(df2.subtotal - (pr2.precio_compra * df2.cantidad)) AS ganancia_mes
                FROM detalle_factura df2
                INNER JOIN factura f2 ON df2.facturaid = f2.facturaid
                INNER JOIN productos pr2 ON df2.productoid = pr2.productoid
                GROUP BY DATE_TRUNC('month', f2.fechahora)
            ) sub_ganancias
        )
        THEN 'MES CON MAYOR GANANCIA'
        ELSE 'Mes regular'
    END AS observacion
FROM detalle_factura df
INNER JOIN factura f ON df.facturaid = f.facturaid
INNER JOIN productos pr ON df.productoid = pr.productoid
GROUP BY DATE_TRUNC('month', f.fechahora)
ORDER BY DATE_TRUNC('month', f.fechahora);
-- C-12 (Subconsulta): "¿Qué clientes nos hicieron compras que superaron el monto promedio de una venta normal en la tienda?"
SELECT DISTINCT
    c.clienteid,
    CONCAT(c.nombre, ' ', c.apellido) AS cliente,
    f.facturaid,
    f.total AS monto_compra
FROM factura f
INNER JOIN clientes c ON f.clienteid = c.clienteid
WHERE f.total > (
    SELECT AVG(total)
    FROM factura
)
ORDER BY f.total DESC;

-- C-013 (JOIN Y CASE): "¿Qué encargos o pedidos especiales nos hicieron, cuánto dieron de anticipo y cuánto deben todavía?"
SELECT
    p.pedidoid,
    CONCAT(c.nombre, ' ', c.apellido) AS cliente,
    c.telefono1,
    p.fecha_pedido,
    p.fecha_entrega,
    p.monto_total,
    p.monto_anticipo,
    CASE
        WHEN p.estado_venta = 'Completado' THEN 0.00
        ELSE p.saldo_pendiente
    END AS deuda_actual,
    p.estado_venta
FROM pedidos p
INNER JOIN clientes c ON p.clienteid = c.clienteid
ORDER BY p.fecha_pedido DESC;










