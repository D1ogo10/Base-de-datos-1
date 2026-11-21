-- Carga opcional de datos ficticios en una base recién creada.
USE BD1;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;
BEGIN TRY
    BEGIN TRANSACTION;

    -- PERSONA: 30 registros.
    INSERT INTO dbo.PERSONA (id_persona,nombres,apellido_paterno,apellido_materno,correo)
    VALUES
        (1, N'Lucía', N'Torres', N'Ramos', N'persona01@example.com'),
        (2, N'Mateo', N'Vargas', N'Flores', N'persona02@example.com'),
        (3, N'Valeria', N'Rojas', N'Silva', N'persona03@example.com'),
        (4, N'Diego', N'Castro', N'Mendoza', N'persona04@example.com'),
        (5, N'Camila', N'Paredes', N'León', N'persona05@example.com'),
        (6, N'Sebastián', N'Ruiz', N'Vega', N'persona06@example.com'),
        (7, N'Sofía', N'García', N'Campos', N'persona07@example.com'),
        (8, N'Nicolás', N'Reyes', N'Luna', N'persona08@example.com'),
        (9, N'Adriana', N'Díaz', N'Salas', N'persona09@example.com'),
        (10, N'Gabriel', N'Navarro', N'Peña', N'persona10@example.com'),
        (11, N'Mariana', N'Soto', N'Cruz', N'persona11@example.com'),
        (12, N'Joaquín', N'Medina', N'Ríos', N'persona12@example.com'),
        (13, N'Daniela', N'Herrera', N'Paz', N'persona13@example.com'),
        (14, N'Andrés', N'Morales', N'Gil', N'persona14@example.com'),
        (15, N'Paula', N'Romero', N'Lara', N'persona15@example.com'),
        (16, N'Luis', N'Aguilar', N'Dávila', N'persona16@example.com'),
        (17, N'Ana', N'Sánchez', N'Ortiz', N'persona17@example.com'),
        (18, N'Carlos', N'Flores', N'Ponce', N'persona18@example.com'),
        (19, N'Elena', N'Ramírez', N'Rivas', N'persona19@example.com'),
        (20, N'José', N'Vega', N'Arias', N'persona20@example.com'),
        (21, N'Rosa', N'Mendoza', N'Cano', N'persona21@example.com'),
        (22, N'Pedro', N'León', N'Vidal', N'persona22@example.com'),
        (23, N'Carmen', N'Salazar', N'Vera', N'persona23@example.com'),
        (24, N'Miguel', N'Paz', N'Núñez', N'persona24@example.com'),
        (25, N'Diana', N'Cruz', N'Pino', N'persona25@example.com'),
        (26, N'Jorge', N'Ramos', N'Mora', N'persona26@example.com'),
        (27, N'Patricia', N'Campos', N'Solís', N'persona27@example.com'),
        (28, N'Raúl', N'Silva', N'López', N'persona28@example.com'),
        (29, N'Natalia', N'Ponce', N'Reyes', N'persona29@example.com'),
        (30, N'Óscar', N'Ríos', N'Soto', N'persona30@example.com');

    -- CLIENTE: 15 registros.
    INSERT INTO dbo.CLIENTE (id_persona,fecha_registro,nivel_cliente)
    VALUES
        (1, N'2026-09-01', N'regular'),
        (2, N'2026-09-02', N'regular'),
        (3, N'2026-09-03', N'preferente'),
        (4, N'2026-09-04', N'regular'),
        (5, N'2026-09-05', N'regular'),
        (6, N'2026-09-06', N'preferente'),
        (7, N'2026-09-07', N'regular'),
        (8, N'2026-09-08', N'regular'),
        (9, N'2026-09-09', N'preferente'),
        (10, N'2026-09-10', N'regular'),
        (11, N'2026-09-11', N'regular'),
        (12, N'2026-09-12', N'preferente'),
        (13, N'2026-09-13', N'regular'),
        (14, N'2026-09-14', N'regular'),
        (15, N'2026-09-15', N'preferente');

    -- EMPLEADO: 15 registros.
    INSERT INTO dbo.EMPLEADO (id_persona,fecha_ingreso,cargo)
    VALUES
        (16, N'2025-08-01', N'Operador de almacén'),
        (17, N'2025-08-02', N'Supervisor de inventario'),
        (18, N'2025-08-03', N'Coordinador logístico'),
        (19, N'2025-08-04', N'Operador de almacén'),
        (20, N'2025-08-05', N'Supervisor de inventario'),
        (21, N'2025-08-06', N'Coordinador logístico'),
        (22, N'2025-08-07', N'Operador de almacén'),
        (23, N'2025-08-08', N'Supervisor de inventario'),
        (24, N'2025-08-09', N'Coordinador logístico'),
        (25, N'2025-08-10', N'Operador de almacén'),
        (26, N'2025-08-11', N'Supervisor de inventario'),
        (27, N'2025-08-12', N'Coordinador logístico'),
        (28, N'2025-08-13', N'Operador de almacén'),
        (29, N'2025-08-14', N'Supervisor de inventario'),
        (30, N'2025-08-15', N'Coordinador logístico');

    -- PERSONA_TELEFONO: 36 registros.
    INSERT INTO dbo.PERSONA_TELEFONO (id_persona,telefono)
    VALUES
        (1, N'+51900000001'),
        (2, N'+51900000002'),
        (3, N'+51900000003'),
        (4, N'+51900000004'),
        (5, N'+51900000005'),
        (6, N'+51900000006'),
        (7, N'+51900000007'),
        (8, N'+51900000008'),
        (9, N'+51900000009'),
        (10, N'+51900000010'),
        (11, N'+51900000011'),
        (12, N'+51900000012'),
        (13, N'+51900000013'),
        (14, N'+51900000014'),
        (15, N'+51900000015'),
        (16, N'+51900000016'),
        (17, N'+51900000017'),
        (18, N'+51900000018'),
        (19, N'+51900000019'),
        (20, N'+51900000020'),
        (21, N'+51900000021'),
        (22, N'+51900000022'),
        (23, N'+51900000023'),
        (24, N'+51900000024'),
        (25, N'+51900000025'),
        (26, N'+51900000026'),
        (27, N'+51900000027'),
        (28, N'+51900000028'),
        (29, N'+51900000029'),
        (30, N'+51900000030'),
        (1, N'+51910000001'),
        (2, N'+51910000002'),
        (3, N'+51910000003'),
        (4, N'+51910000004'),
        (5, N'+51910000005'),
        (6, N'+51910000006');

    -- PRODUCTO: 18 registros.
    INSERT INTO dbo.PRODUCTO (id_producto,nombre,descripcion,alto,ancho,fondo)
    VALUES
        (1, N'Cable A USB C', N'Cable de carga USB tipo C', 2.3, 3.5, 4.7),
        (2, N'Cable B USB micro', N'Cable USB para dispositivos micro', 2.6, 4.0, 5.4),
        (3, N'Cable C USB C', N'Cable USB de dos metros', 2.9, 4.5, 6.1),
        (4, N'Cargador USB 20W', N'Cargador de pared', 3.2, 5.0, 6.8),
        (5, N'Hub USB cuatro puertos', N'Concentrador USB', 3.5, 5.5, 7.5),
        (6, N'Mouse inalámbrico', N'Mouse óptico', 3.8, 6.0, 8.2),
        (7, N'Teclado compacto', N'Teclado para oficina', 4.1, 6.5, 8.9),
        (8, N'Audífonos estéreo', N'Audífonos con cable', 4.4, 7.0, 9.6),
        (9, N'Soporte para laptop', N'Soporte ajustable', 4.7, 7.5, 10.3),
        (10, N'Funda para tablet', N'Funda protectora', 5.0, 8.0, 11.0),
        (11, N'Adaptador HDMI', N'Adaptador de video', 5.3, 8.5, 11.7),
        (12, N'Memoria USB 64GB', N'Almacenamiento portátil', 5.6, 9.0, 12.4),
        (13, N'Cámara web HD', N'Cámara para videollamadas', 5.9, 9.5, 13.1),
        (14, N'Micrófono USB', N'Micrófono de escritorio', 6.2, 10.0, 13.8),
        (15, N'Base refrigerante', N'Base ventilada para laptop', 6.5, 10.5, 14.5),
        (16, N'Protector de pantalla', N'Accesorio de catálogo sin stock', 6.8, 11.0, 15.2),
        (17, N'Organizador de cables', N'Accesorio de catálogo sin stock', 7.1, 11.5, 15.9),
        (18, N'Lápiz para tablet', N'Accesorio de catálogo sin stock', 7.4, 12.0, 16.6);

    -- ALMACEN: 15 registros.
    INSERT INTO dbo.ALMACEN (id_almacen,ubicacion,capacidad)
    VALUES
        (1, N'Ate, Lima - módulo 01', 600),
        (2, N'Lurín, Lima - módulo 02', 700),
        (3, N'Callao, Lima - módulo 03', 800),
        (4, N'Los Olivos, Lima - módulo 04', 900),
        (5, N'Surco, Lima - módulo 05', 1000),
        (6, N'Chorrillos, Lima - módulo 06', 1100),
        (7, N'San Luis, Lima - módulo 07', 1200),
        (8, N'La Victoria, Lima - módulo 08', 1300),
        (9, N'San Miguel, Lima - módulo 09', 1400),
        (10, N'Comas, Lima - módulo 10', 1500),
        (11, N'Breña, Lima - módulo 11', 1600),
        (12, N'Santa Anita, Lima - módulo 12', 1700),
        (13, N'Independencia, Lima - módulo 13', 1800),
        (14, N'Puente Piedra, Lima - módulo 14', 1900),
        (15, N'Villa El Salvador, Lima - módulo 15', 2000);

    -- TRANSPORTISTA: 15 registros.
    INSERT INTO dbo.TRANSPORTISTA (id_transportista,razon_social,telefono,tipo_servicio)
    VALUES
        (1, N'Logística Demo 01 SAC', N'+5116000001', N'estandar'),
        (2, N'Logística Demo 02 SAC', N'+5116000002', N'express'),
        (3, N'Logística Demo 03 SAC', N'+5116000003', N'programado'),
        (4, N'Logística Demo 04 SAC', N'+5116000004', N'estandar'),
        (5, N'Logística Demo 05 SAC', N'+5116000005', N'express'),
        (6, N'Logística Demo 06 SAC', N'+5116000006', N'programado'),
        (7, N'Logística Demo 07 SAC', N'+5116000007', N'estandar'),
        (8, N'Logística Demo 08 SAC', N'+5116000008', N'express'),
        (9, N'Logística Demo 09 SAC', N'+5116000009', N'programado'),
        (10, N'Logística Demo 10 SAC', N'+5116000010', N'estandar'),
        (11, N'Logística Demo 11 SAC', N'+5116000011', N'express'),
        (12, N'Logística Demo 12 SAC', N'+5116000012', N'programado'),
        (13, N'Logística Demo 13 SAC', N'+5116000013', N'estandar'),
        (14, N'Logística Demo 14 SAC', N'+5116000014', N'express'),
        (15, N'Logística Demo 15 SAC', N'+5116000015', N'programado');

    -- PEDIDO: 20 registros.
    INSERT INTO dbo.PEDIDO (id_pedido,id_cliente,fecha_pedido,estado)
    VALUES
        (1, 1, N'2026-10-02', N'listo'),
        (2, 2, N'2026-10-03', N'listo'),
        (3, 3, N'2026-10-04', N'listo'),
        (4, 4, N'2026-10-05', N'listo'),
        (5, 5, N'2026-10-06', N'listo'),
        (6, 6, N'2026-10-07', N'listo'),
        (7, 7, N'2026-10-08', N'listo'),
        (8, 8, N'2026-10-09', N'listo'),
        (9, 9, N'2026-10-10', N'listo'),
        (10, 10, N'2026-10-11', N'listo'),
        (11, 11, N'2026-10-12', N'listo'),
        (12, 12, N'2026-10-13', N'listo'),
        (13, 1, N'2026-10-14', N'listo'),
        (14, 2, N'2026-10-15', N'listo'),
        (15, 3, N'2026-10-16', N'listo'),
        (16, 4, N'2026-10-17', N'en_preparacion'),
        (17, 5, N'2026-10-18', N'en_preparacion'),
        (18, 6, N'2026-10-19', N'en_preparacion'),
        (19, 7, N'2026-10-20', N'registrado'),
        (20, 8, N'2026-10-21', N'cancelado');

    -- DETALLE_PEDIDO: 40 registros.
    INSERT INTO dbo.DETALLE_PEDIDO (id_pedido,nro_linea,id_producto,cantidad,precio_unitario)
    VALUES
        (1, 1, 1, 3, 22.5),
        (1, 2, 2, 4, 30.0),
        (2, 1, 3, 4, 37.5),
        (2, 2, 4, 1, 45.0),
        (3, 1, 5, 1, 52.5),
        (3, 2, 6, 2, 60.0),
        (4, 1, 7, 2, 67.5),
        (4, 2, 8, 3, 75.0),
        (5, 1, 9, 3, 82.5),
        (5, 2, 10, 4, 90.0),
        (6, 1, 11, 4, 97.5),
        (6, 2, 12, 1, 105.0),
        (7, 1, 13, 1, 112.5),
        (7, 2, 14, 2, 120.0),
        (8, 1, 15, 2, 127.5),
        (8, 2, 1, 3, 22.5),
        (9, 1, 2, 3, 30.0),
        (9, 2, 3, 4, 37.5),
        (10, 1, 4, 4, 45.0),
        (10, 2, 5, 1, 52.5),
        (11, 1, 6, 1, 60.0),
        (11, 2, 7, 2, 67.5),
        (12, 1, 8, 2, 75.0),
        (12, 2, 9, 3, 82.5),
        (13, 1, 10, 3, 90.0),
        (13, 2, 11, 4, 97.5),
        (14, 1, 12, 4, 105.0),
        (14, 2, 13, 1, 112.5),
        (15, 1, 14, 1, 120.0),
        (15, 2, 15, 2, 127.5),
        (16, 1, 1, 2, 22.5),
        (16, 2, 2, 3, 30.0),
        (17, 1, 3, 3, 37.5),
        (17, 2, 4, 4, 45.0),
        (18, 1, 5, 4, 52.5),
        (18, 2, 6, 1, 60.0),
        (19, 1, 7, 1, 67.5),
        (19, 2, 8, 2, 75.0),
        (20, 1, 9, 2, 82.5),
        (20, 2, 10, 3, 90.0);

    -- ENVIO: 15 registros.
    INSERT INTO dbo.ENVIO (id_envio,id_pedido,id_transportista,estado,fecha_despacho,fecha_entrega_estimada)
    VALUES
        (1, 1, 1, N'entregado', N'2026-10-04', N'2026-10-07'),
        (2, 2, 2, N'entregado', N'2026-10-05', N'2026-10-08'),
        (3, 3, 3, N'entregado', N'2026-10-06', N'2026-10-09'),
        (4, 4, 4, N'entregado', N'2026-10-07', N'2026-10-10'),
        (5, 5, 5, N'entregado', N'2026-10-08', N'2026-10-11'),
        (6, 6, 6, N'entregado', N'2026-10-09', N'2026-10-12'),
        (7, 7, 7, N'entregado', N'2026-10-10', N'2026-10-13'),
        (8, 8, 8, N'entregado', N'2026-10-11', N'2026-10-14'),
        (9, 9, 9, N'despachado', N'2026-10-12', N'2026-10-15'),
        (10, 10, 10, N'despachado', N'2026-10-13', N'2026-10-16'),
        (11, 11, 11, N'despachado', N'2026-10-14', N'2026-10-17'),
        (12, 12, 12, N'despachado', N'2026-10-15', N'2026-10-18'),
        (13, 13, 1, N'preparado', NULL, N'2026-10-19'),
        (14, 14, 2, N'preparado', NULL, N'2026-10-20'),
        (15, 15, 3, N'preparado', NULL, N'2026-10-21');

    -- INVENTARIO: 30 registros.
    INSERT INTO dbo.INVENTARIO (id_producto,id_almacen,id_empleado,cantidad_disponible,punto_reorden,fecha_actualizacion)
    VALUES
        (1, 1, 16, 7, 20, N'2026-10-25T08:00:00'),
        (1, 6, 17, 18, 20, N'2026-10-25T09:00:00'),
        (2, 2, 17, 14, 20, N'2026-10-25T08:00:00'),
        (2, 7, 18, 25, 20, N'2026-10-25T09:00:00'),
        (3, 3, 18, 21, 20, N'2026-10-25T08:00:00'),
        (3, 8, 19, 32, 20, N'2026-10-25T09:00:00'),
        (4, 4, 19, 28, 20, N'2026-10-25T08:00:00'),
        (4, 9, 20, 39, 20, N'2026-10-25T09:00:00'),
        (5, 5, 20, 35, 20, N'2026-10-25T08:00:00'),
        (5, 10, 21, 46, 20, N'2026-10-25T09:00:00'),
        (6, 6, 21, 42, 20, N'2026-10-25T08:00:00'),
        (6, 11, 22, 53, 20, N'2026-10-25T09:00:00'),
        (7, 7, 22, 49, 20, N'2026-10-25T08:00:00'),
        (7, 12, 23, 60, 20, N'2026-10-25T09:00:00'),
        (8, 8, 23, 56, 20, N'2026-10-25T08:00:00'),
        (8, 13, 24, 67, 20, N'2026-10-25T09:00:00'),
        (9, 9, 24, 63, 20, N'2026-10-25T08:00:00'),
        (9, 14, 25, 74, 20, N'2026-10-25T09:00:00'),
        (10, 10, 25, 70, 20, N'2026-10-25T08:00:00'),
        (10, 15, 26, 81, 20, N'2026-10-25T09:00:00'),
        (11, 11, 26, 77, 20, N'2026-10-25T08:00:00'),
        (11, 1, 27, 88, 20, N'2026-10-25T09:00:00'),
        (12, 12, 27, 84, 20, N'2026-10-25T08:00:00'),
        (12, 2, 28, 95, 20, N'2026-10-25T09:00:00'),
        (13, 13, 28, 91, 20, N'2026-10-25T08:00:00'),
        (13, 3, 29, 2, 20, N'2026-10-25T09:00:00'),
        (14, 14, 29, 98, 20, N'2026-10-25T08:00:00'),
        (14, 4, 30, 9, 20, N'2026-10-25T09:00:00'),
        (15, 15, 30, 5, 20, N'2026-10-25T08:00:00'),
        (15, 5, 16, 16, 20, N'2026-10-25T09:00:00');

    -- PRODUCTO_COMPATIBLE: 18 registros.
    INSERT INTO dbo.PRODUCTO_COMPATIBLE (id_producto_a,id_producto_b)
    VALUES
        (1, 4),
        (1, 5),
        (1, 12),
        (2, 4),
        (2, 5),
        (3, 4),
        (3, 5),
        (4, 10),
        (5, 6),
        (5, 7),
        (5, 11),
        (5, 12),
        (5, 13),
        (5, 14),
        (6, 7),
        (7, 9),
        (9, 15),
        (10, 18);

    -- Reglas entre tablas: comprobación explícita al cierre de esta carga.
    IF EXISTS (
        SELECT 1 FROM dbo.PERSONA AS p
        LEFT JOIN dbo.CLIENTE AS c ON c.id_persona = p.id_persona
        LEFT JOIN dbo.EMPLEADO AS e ON e.id_persona = p.id_persona
        WHERE (CASE WHEN c.id_persona IS NULL THEN 0 ELSE 1 END
             + CASE WHEN e.id_persona IS NULL THEN 0 ELSE 1 END) <> 1
    ) THROW 51001, N'Cada persona debe pertenecer a exactamente un subtipo.', 1;
    IF EXISTS (
        SELECT 1 FROM dbo.PEDIDO AS p
        WHERE NOT EXISTS (SELECT 1 FROM dbo.DETALLE_PEDIDO AS d
                          WHERE d.id_pedido = p.id_pedido)
    ) THROW 51002, N'Todo pedido debe tener por lo menos un detalle.', 1;
    COMMIT TRANSACTION;
    PRINT N'DML finalizado: datos cargados y reglas entre tablas comprobadas.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
