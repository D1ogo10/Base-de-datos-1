-- Preparación opcional para un servidor sin la base de demostración.
-- En SSMS, activar Consulta > Modo SQLCMD antes de ejecutar este archivo.
:ON ERROR EXIT
USE master;
GO
IF DB_ID(N'BD1') IS NOT NULL
    THROW 51000, N'La base ya existe. Para crear una copia, use otro nombre en todos los scripts.', 1;
GO
CREATE DATABASE BD1;
GO
USE BD1;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE TABLE dbo.PERSONA (
    id_persona int NOT NULL,
    nombres nvarchar(60) NOT NULL,
    apellido_paterno nvarchar(40) NOT NULL,
    apellido_materno nvarchar(40) NOT NULL,
    correo nvarchar(120) NOT NULL,
    CONSTRAINT PK_PERSONA PRIMARY KEY (id_persona)
);
CREATE TABLE dbo.CLIENTE (
    id_persona int NOT NULL,
    fecha_registro date NOT NULL
        CONSTRAINT DF_CLIENTE_Fecha DEFAULT (CONVERT(date, GETDATE())),
    nivel_cliente nvarchar(20) NOT NULL
        CONSTRAINT DF_CLIENTE_Nivel DEFAULT (N'regular'),
    CONSTRAINT PK_CLIENTE PRIMARY KEY (id_persona),
    CONSTRAINT FK_CLIENTE_PERSONA FOREIGN KEY (id_persona)
        REFERENCES dbo.PERSONA(id_persona)
        ON DELETE CASCADE ON UPDATE NO ACTION
);
CREATE TABLE dbo.EMPLEADO (
    id_persona int NOT NULL,
    fecha_ingreso date NOT NULL,
    cargo nvarchar(60) NOT NULL,
    CONSTRAINT PK_EMPLEADO PRIMARY KEY (id_persona),
    CONSTRAINT FK_EMPLEADO_PERSONA FOREIGN KEY (id_persona)
        REFERENCES dbo.PERSONA(id_persona)
        ON DELETE CASCADE ON UPDATE NO ACTION
);
CREATE TABLE dbo.PERSONA_TELEFONO (
    id_persona int NOT NULL,
    telefono varchar(20) NOT NULL,
    CONSTRAINT PK_PERSONA_TELEFONO PRIMARY KEY (id_persona, telefono),
    CONSTRAINT FK_TELEFONO_PERSONA FOREIGN KEY (id_persona)
        REFERENCES dbo.PERSONA(id_persona)
        ON DELETE CASCADE ON UPDATE NO ACTION
);
CREATE TABLE dbo.PRODUCTO (
    id_producto int NOT NULL,
    nombre nvarchar(100) NOT NULL,
    descripcion nvarchar(250) NOT NULL,
    alto decimal(8,2) NOT NULL,
    ancho decimal(8,2) NOT NULL,
    fondo decimal(8,2) NOT NULL,
    CONSTRAINT PK_PRODUCTO PRIMARY KEY (id_producto),
    CONSTRAINT CK_PRODUCTO_Dimensiones CHECK (alto > 0 AND ancho > 0 AND fondo > 0)
);
CREATE TABLE dbo.ALMACEN (
    id_almacen int NOT NULL,
    ubicacion nvarchar(150) NOT NULL,
    capacidad int NOT NULL,
    CONSTRAINT PK_ALMACEN PRIMARY KEY (id_almacen),
    CONSTRAINT CK_ALMACEN_Capacidad CHECK (capacidad > 0)
);
CREATE TABLE dbo.TRANSPORTISTA (
    id_transportista int NOT NULL,
    razon_social nvarchar(100) NOT NULL,
    telefono varchar(20) NOT NULL,
    tipo_servicio nvarchar(40) NOT NULL,
    CONSTRAINT PK_TRANSPORTISTA PRIMARY KEY (id_transportista)
);
CREATE TABLE dbo.PEDIDO (
    id_pedido int NOT NULL,
    id_cliente int NOT NULL,
    fecha_pedido date NOT NULL
        CONSTRAINT DF_PEDIDO_Fecha DEFAULT (CONVERT(date, GETDATE())),
    estado nvarchar(20) NOT NULL
        CONSTRAINT DF_PEDIDO_Estado DEFAULT (N'registrado'),
    CONSTRAINT PK_PEDIDO PRIMARY KEY (id_pedido),
    CONSTRAINT FK_PEDIDO_CLIENTE FOREIGN KEY (id_cliente)
        REFERENCES dbo.CLIENTE(id_persona)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_PEDIDO_Estado CHECK
        (estado IN (N'registrado',N'en_preparacion',N'listo',N'cancelado'))
);
CREATE TABLE dbo.DETALLE_PEDIDO (
    id_pedido int NOT NULL,
    nro_linea smallint NOT NULL,
    id_producto int NOT NULL,
    cantidad int NOT NULL,
    precio_unitario decimal(12,2) NOT NULL,
    CONSTRAINT PK_DETALLE_PEDIDO PRIMARY KEY (id_pedido, nro_linea),
    CONSTRAINT FK_DETALLE_PEDIDO FOREIGN KEY (id_pedido)
        REFERENCES dbo.PEDIDO(id_pedido)
        ON DELETE CASCADE ON UPDATE NO ACTION,
    CONSTRAINT FK_DETALLE_PRODUCTO FOREIGN KEY (id_producto)
        REFERENCES dbo.PRODUCTO(id_producto)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_DETALLE_Linea CHECK (nro_linea > 0),
    CONSTRAINT CK_DETALLE_Cantidad CHECK (cantidad > 0),
    CONSTRAINT CK_DETALLE_Precio CHECK (precio_unitario >= 0)
);
CREATE TABLE dbo.ENVIO (
    id_envio int NOT NULL,
    id_pedido int NOT NULL,
    id_transportista int NOT NULL,
    estado nvarchar(20) NOT NULL
        CONSTRAINT DF_ENVIO_Estado DEFAULT (N'preparado'),
    fecha_despacho date NULL,
    fecha_entrega_estimada date NOT NULL,
    CONSTRAINT PK_ENVIO PRIMARY KEY (id_envio),
    CONSTRAINT UQ_ENVIO_Pedido UNIQUE (id_pedido),
    CONSTRAINT FK_ENVIO_PEDIDO FOREIGN KEY (id_pedido)
        REFERENCES dbo.PEDIDO(id_pedido)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_ENVIO_TRANSPORTISTA FOREIGN KEY (id_transportista)
        REFERENCES dbo.TRANSPORTISTA(id_transportista)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_ENVIO_Estado CHECK
        (estado IN (N'preparado',N'despachado',N'entregado')),
    CONSTRAINT CK_ENVIO_Fechas CHECK
        (fecha_despacho IS NULL OR fecha_entrega_estimada >= fecha_despacho),
    CONSTRAINT CK_ENVIO_Despacho CHECK
        (estado = N'preparado' OR fecha_despacho IS NOT NULL)
);
CREATE TABLE dbo.INVENTARIO (
    id_producto int NOT NULL,
    id_almacen int NOT NULL,
    id_empleado int NOT NULL,
    cantidad_disponible int NOT NULL
        CONSTRAINT DF_INVENTARIO_Cantidad DEFAULT (0),
    punto_reorden int NOT NULL
        CONSTRAINT DF_INVENTARIO_Reorden DEFAULT (10),
    fecha_actualizacion datetime2(0) NOT NULL
        CONSTRAINT DF_INVENTARIO_Fecha DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_INVENTARIO PRIMARY KEY (id_producto, id_almacen),
    CONSTRAINT FK_INVENTARIO_PRODUCTO FOREIGN KEY (id_producto)
        REFERENCES dbo.PRODUCTO(id_producto)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_INVENTARIO_ALMACEN FOREIGN KEY (id_almacen)
        REFERENCES dbo.ALMACEN(id_almacen)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_INVENTARIO_EMPLEADO FOREIGN KEY (id_empleado)
        REFERENCES dbo.EMPLEADO(id_persona)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_INVENTARIO_Cantidad CHECK (cantidad_disponible >= 0),
    CONSTRAINT CK_INVENTARIO_Reorden CHECK (punto_reorden >= 0)
);
CREATE TABLE dbo.PRODUCTO_COMPATIBLE (
    id_producto_a int NOT NULL,
    id_producto_b int NOT NULL,
    CONSTRAINT PK_PRODUCTO_COMPATIBLE PRIMARY KEY (id_producto_a, id_producto_b),
    CONSTRAINT FK_COMPATIBLE_A FOREIGN KEY (id_producto_a)
        REFERENCES dbo.PRODUCTO(id_producto)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT FK_COMPATIBLE_B FOREIGN KEY (id_producto_b)
        REFERENCES dbo.PRODUCTO(id_producto)
        ON DELETE NO ACTION ON UPDATE NO ACTION,
    CONSTRAINT CK_COMPATIBLE_Orden CHECK (id_producto_a < id_producto_b)
);
GO
-- Índices de apoyo: no alteran las claves lógicas.
CREATE INDEX IX_PEDIDO_Cliente ON dbo.PEDIDO(id_cliente);
CREATE INDEX IX_DETALLE_Producto ON dbo.DETALLE_PEDIDO(id_producto);
CREATE INDEX IX_ENVIO_Transportista ON dbo.ENVIO(id_transportista);
CREATE INDEX IX_INVENTARIO_Almacen ON dbo.INVENTARIO(id_almacen);
CREATE INDEX IX_INVENTARIO_Empleado ON dbo.INVENTARIO(id_empleado);
CREATE INDEX IX_COMPATIBLE_B ON dbo.PRODUCTO_COMPATIBLE(id_producto_b);
GO
-- Total derivado: se calcula sin duplicarlo en PEDIDO.
CREATE VIEW dbo.vw_TotalPedido
AS
SELECT p.id_pedido, p.id_cliente, p.fecha_pedido, p.estado,
       CAST(COALESCE(SUM(d.cantidad * d.precio_unitario), 0)
            AS decimal(18,2)) AS total_pedido
FROM dbo.PEDIDO AS p
LEFT JOIN dbo.DETALLE_PEDIDO AS d ON d.id_pedido = p.id_pedido
GROUP BY p.id_pedido, p.id_cliente, p.fecha_pedido, p.estado;
GO
PRINT N'DDL finalizado: 12 tablas y vista vw_TotalPedido.';
