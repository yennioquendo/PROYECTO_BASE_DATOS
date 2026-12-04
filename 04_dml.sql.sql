------------==================Aqui los casos Limites============------------------------
--ESTAS PRUEBAS LO REALICE EN UNA BASE DE DATOS DE RESPALDO 
--BAJO LA MISMA ESTRUCTURA DE MI BASE DE DATOS DEL PROYECTO CON LOS MISMOS DATOS
--ESTO CON EL FIN DE NO CORRER EL RIESGO DE QUE SE BORRE LA BASE DE DATOS
--PRINCIPAL 

-- 1. PRUEBA DE INSERT (caso límite: cliente nuevo sin compras)
SELECT * FROM clientes WHERE ci = '8841205'; -- ANTES (debería salir 0 filas)

INSERT INTO clientes (nombre, apellido, ci, telefono1, telefono2)
VALUES ('Lucia', 'Paz', '8841205', '71234567', NULL);

SELECT * FROM clientes WHERE ci = '8841205'; -- DESPUÉS (debería salir 1 fila)


-- 2. PRUEBA DE UPDATE CON WHERE (caso límite: producto sin stock)
SELECT productoid, nombre, stock FROM productos WHERE productoid = 1; -- ANTES

UPDATE productos
SET stock = 0
WHERE productoid = 1;

SELECT productoid, nombre, stock FROM productos WHERE productoid = 1; -- DESPUÉS (stock = 0)


-- 3. PRUEBA DE DELETE CON WHERE (borrar el cliente de prueba)
SELECT * FROM clientes WHERE ci = '8841205'; -- ANTES (1 fila)

DELETE FROM clientes
WHERE ci = '8841205' AND nombre = 'Lucia';

SELECT * FROM clientes WHERE ci = '8841205'; -- DESPUÉS (0 filas)
