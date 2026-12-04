-----======INTEGRIDAD EN ACCION =====----------------------

-- 1. Intento con FK inexistente (clienteid que no existe en clientes)
INSERT INTO factura (clienteid, empleadoid, tipoventa, metodopago, total)
VALUES (99999, 1, 'Directa', 'QR', 500.00);

-- 2. Intento que viola CHECK (precio o valor inválido/negativo)
INSERT INTO productos (nombre, precio_compra, precio_venta, stock, requiere_imei)
VALUES ('Equipo Prueba Error', -150.00, 300.00, 2, FALSE);

-- 3. Intento que viola UNIQUE (duplicar un dato único, como un IMEI o código/CI único)
-- Revisamos primero un imei para colocarlo en el insert:
SELECT imei FROM imei LIMIT 1;
-- Luego prueba insertar ese mismo valor duplicado:
INSERT INTO imei (productoid, imei, estado)
VALUES (1, '867530913613002', 'Disponible');