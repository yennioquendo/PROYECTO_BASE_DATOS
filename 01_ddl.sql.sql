CREATE TABLE clientes (
    clienteid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(60),
    apellido VARCHAR(60),
    ci VARCHAR(25),
    telefono1 VARCHAR(20),
    telefono2 VARCHAR(20)
);

CREATE TABLE empleados (
    empleadoid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(60) NOT NULL,
    apellido VARCHAR(60) NOT NULL,
    rol VARCHAR(30) NOT NULL,
    telefono VARCHAR(20) NOT NULL
);

CREATE TABLE categorias (
    categoriaid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    nombre VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE productos (
    productoid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    categoriaid INTEGER NOT NULL,
    nombre VARCHAR(60) NOT NULL,
    marca VARCHAR(30) NOT NULL,
    precio_compra NUMERIC(10,2) NOT NULL CHECK (precio_compra >= 0),
    precio_venta NUMERIC(10,2) NOT NULL CHECK (precio_venta >= 0),
    stock INTEGER NOT NULL DEFAULT 0 CHECK (stock >= 0),
    requiere_imei BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_productos_categoria
        FOREIGN KEY (categoriaid) REFERENCES categorias(categoriaid)
        ON DELETE RESTRICT
);

CREATE TABLE imei (
    imeiid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    productoid INTEGER NOT NULL,
    imei VARCHAR(20) NOT NULL UNIQUE,
    estado VARCHAR(15) NOT NULL DEFAULT 'Disponible'
        CHECK (estado IN ('Disponible', 'Vendido', 'En Garantía')),
    CONSTRAINT fk_imei_producto
        FOREIGN KEY (productoid) REFERENCES productos(productoid)
        ON DELETE RESTRICT
);

CREATE TABLE pedidos (
    pedidoid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    clienteid INTEGER NOT NULL,
    empleadoid INTEGER NOT NULL,
    fecha_pedido DATE NOT NULL DEFAULT CURRENT_DATE,
    fecha_entrega DATE,
    monto_anticipo NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (monto_anticipo >= 0),
    saldo_pendiente NUMERIC(15,2) NOT NULL DEFAULT 0 CHECK (saldo_pendiente >= 0),
    estado_venta VARCHAR(20) NOT NULL,
    monto_total NUMERIC(15,2) NOT NULL CHECK (monto_total >= 0),
    CONSTRAINT fk_pedido_cliente
        FOREIGN KEY (clienteid) REFERENCES clientes(clienteid)
        ON DELETE RESTRICT,
    CONSTRAINT fk_pedido_empleado
        FOREIGN KEY (empleadoid) REFERENCES empleados(empleadoid)
        ON DELETE RESTRICT
);

CREATE TABLE detalle_pedido (
    detalle_pedidoid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    pedidoid INTEGER NOT NULL,
    productoid INTEGER NOT NULL,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario NUMERIC(15,2) NOT NULL CHECK (precio_unitario >= 0),
    subtotal NUMERIC(15,2) NOT NULL CHECK (subtotal >= 0),
    CONSTRAINT fk_detalle_pedido_pedido
        FOREIGN KEY (pedidoid) REFERENCES pedidos(pedidoid)
        ON DELETE CASCADE,
    CONSTRAINT fk_detalle_pedido_producto
        FOREIGN KEY (productoid) REFERENCES productos(productoid)
        ON DELETE RESTRICT
);

CREATE TABLE factura (
    facturaid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    empleadoid INTEGER NOT NULL,
    clienteid INTEGER NOT NULL,
    pedidoid INTEGER,
    fechahora TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tipoventa VARCHAR(15) NOT NULL CHECK (tipoventa IN ('Directa', 'Pedido')),
    metodopago VARCHAR(10) NOT NULL CHECK (metodopago IN ('Efectivo', 'QR')),
    total NUMERIC(15,2) NOT NULL CHECK (total >= 0),
    CONSTRAINT fk_factura_empleado
        FOREIGN KEY (empleadoid) REFERENCES empleados(empleadoid)
        ON DELETE RESTRICT,
    CONSTRAINT fk_factura_cliente
        FOREIGN KEY (clienteid) REFERENCES clientes(clienteid)
        ON DELETE RESTRICT,
    CONSTRAINT fk_factura_pedido
        FOREIGN KEY (pedidoid) REFERENCES pedidos(pedidoid)
        ON DELETE SET NULL
);

CREATE TABLE detalle_factura (
    detalle_facturaid INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    facturaid INTEGER NOT NULL,
    productoid INTEGER NOT NULL,
    imeiid INTEGER UNIQUE,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    preciounitario NUMERIC(15,2) NOT NULL CHECK (preciounitario >= 0),
    subtotal NUMERIC(15,2) NOT NULL CHECK (subtotal >= 0),
    CONSTRAINT fk_detalle_factura_factura
        FOREIGN KEY (facturaid) REFERENCES factura(facturaid)
        ON DELETE CASCADE,
    CONSTRAINT fk_detalle_factura_producto
        FOREIGN KEY (productoid) REFERENCES productos(productoid)
        ON DELETE RESTRICT,
    CONSTRAINT fk_detalle_factura_imei
        FOREIGN KEY (imeiid) REFERENCES imei(imeiid)
        ON DELETE RESTRICT
);

