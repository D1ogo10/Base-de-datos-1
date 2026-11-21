-- Ejecutar en la base seleccionada para la web, después de los scripts de la Entrega 4.
IF COL_LENGTH(N'dbo.ENVIO_AUDITORIA', N'fecha_simulada') IS NULL
    ALTER TABLE dbo.ENVIO_AUDITORIA ADD fecha_simulada bit NOT NULL
        CONSTRAINT DF_ENVIO_AUDITORIA_FechaSimulada DEFAULT (0);
GO

CREATE OR ALTER PROCEDURE dbo.usp_ConsultarPanelWeb
AS
BEGIN
    SET NOCOUNT ON;

    IF OBJECT_ID(N'dbo.usp_RegistrarPedido', N'P') IS NULL
        OR OBJECT_ID(N'dbo.usp_ConfirmarDespacho', N'P') IS NULL
        OR OBJECT_ID(N'dbo.usp_ConsultarTotalPedido', N'P') IS NULL
        OR OBJECT_ID(N'dbo.usp_ConsultarDetallePedido', N'P') IS NULL
        OR OBJECT_ID(N'dbo.usp_PrepararEnvioWeb', N'P') IS NULL
        OR OBJECT_ID(N'dbo.ENVIO_AUDITORIA', N'U') IS NULL
        OR OBJECT_ID(N'dbo.vw_TotalPedido', N'V') IS NULL
        OR NOT EXISTS (
            SELECT 1
            FROM sys.triggers
            WHERE object_id = OBJECT_ID(N'dbo.trg_ENVIO_AuditarEstado', N'TR')
                AND parent_id = OBJECT_ID(N'dbo.ENVIO', N'U')
                AND is_disabled = 0
        )
        THROW 52008, N'Faltan objetos del prototipo o el trigger de auditoría está deshabilitado.', 1;

    -- El backend consume los resultados en este orden.
    SELECT c.id_persona,
           CONCAT(p.nombres, N' ', p.apellido_paterno, N' ', p.apellido_materno) AS nombre
    FROM dbo.CLIENTE AS c
    INNER JOIN dbo.PERSONA AS p ON p.id_persona = c.id_persona
    ORDER BY p.apellido_paterno, p.apellido_materno, p.nombres, c.id_persona;

    SELECT id_producto, nombre
    FROM dbo.PRODUCTO
    ORDER BY nombre, id_producto;

    SELECT e.id_envio, e.id_pedido, t.razon_social, p.fecha_pedido, e.fecha_entrega_estimada,
           CONCAT(persona.nombres, N' ', persona.apellido_paterno, N' ', persona.apellido_materno) AS cliente
    FROM dbo.ENVIO AS e
    INNER JOIN dbo.PEDIDO AS p ON p.id_pedido = e.id_pedido
    INNER JOIN dbo.TRANSPORTISTA AS t ON t.id_transportista = e.id_transportista
    INNER JOIN dbo.PERSONA AS persona ON persona.id_persona = p.id_cliente
    WHERE e.estado = N'preparado' AND p.estado = N'listo'
        AND p.fecha_pedido <= e.fecha_entrega_estimada
    ORDER BY e.fecha_entrega_estimada, e.id_envio;

    SELECT TOP (50) id_envio, estado_anterior, estado_nuevo, fecha_cambio_utc, usuario_sql
    FROM dbo.ENVIO_AUDITORIA
    ORDER BY fecha_cambio_utc DESC, id_auditoria DESC;

    SELECT TOP (100) p.id_pedido,
           CONCAT(c.nombres, N' ', c.apellido_paterno, N' ', c.apellido_materno) AS cliente,
           p.fecha_pedido, p.estado, p.total_pedido, e.id_envio, e.estado AS estado_envio
    FROM dbo.vw_TotalPedido AS p
    INNER JOIN dbo.PERSONA AS c ON c.id_persona = p.id_cliente
    LEFT JOIN dbo.ENVIO AS e ON e.id_pedido = p.id_pedido
    ORDER BY p.fecha_pedido DESC, p.id_pedido DESC;

    SELECT id_transportista, razon_social
    FROM dbo.TRANSPORTISTA
    ORDER BY razon_social, id_transportista;

    SELECT COUNT(*) AS pedidos,
        COUNT(CASE WHEN estado = N'registrado' THEN 1 END) AS registrados,
        COUNT(CASE WHEN estado = N'en_preparacion' THEN 1 END) AS en_preparacion,
        COUNT(CASE WHEN estado = N'listo' THEN 1 END) AS listos,
        COUNT(CASE WHEN estado = N'cancelado' THEN 1 END) AS cancelados
    FROM dbo.PEDIDO;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_ConsultarTotalPedido
    @id_pedido int
AS
BEGIN
    SET NOCOUNT ON;

    SELECT total_pedido
    FROM dbo.vw_TotalPedido
    WHERE id_pedido = @id_pedido;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_ConsultarDetallePedido
    @id_pedido int
AS
BEGIN
    SET NOCOUNT ON;

    SELECT p.id_pedido,
           CONCAT(c.nombres, N' ', c.apellido_paterno, N' ', c.apellido_materno) AS cliente,
           p.fecha_pedido, p.estado, p.total_pedido, e.id_envio, e.estado AS estado_envio,
           t.razon_social, e.fecha_entrega_estimada, e.fecha_despacho
    FROM dbo.vw_TotalPedido AS p
    INNER JOIN dbo.PERSONA AS c ON c.id_persona = p.id_cliente
    LEFT JOIN dbo.ENVIO AS e ON e.id_pedido = p.id_pedido
    LEFT JOIN dbo.TRANSPORTISTA AS t ON t.id_transportista = e.id_transportista
    WHERE p.id_pedido = @id_pedido;

    SELECT d.nro_linea, p.nombre, d.cantidad, d.precio_unitario
    FROM dbo.DETALLE_PEDIDO AS d
    INNER JOIN dbo.PRODUCTO AS p ON p.id_producto = d.id_producto
    WHERE d.id_pedido = @id_pedido
    ORDER BY d.nro_linea;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_PrepararEnvioWeb
    @id_pedido int,
    @id_transportista int,
    @fecha_estimada date,
    @id_envio int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @id_envio = NULL;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @fecha_pedido date, @estado nvarchar(20);
        SELECT @fecha_pedido = fecha_pedido, @estado = estado
        FROM dbo.PEDIDO WITH (UPDLOCK, HOLDLOCK)
        WHERE id_pedido = @id_pedido;

        IF @fecha_pedido IS NULL OR @estado = N'cancelado' OR @fecha_estimada IS NULL
            OR @fecha_estimada < @fecha_pedido
            THROW 52009, N'El pedido o la fecha estimada impiden preparar el envío.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.DETALLE_PEDIDO WHERE id_pedido = @id_pedido)
            THROW 52009, N'El pedido debe tener al menos un producto.', 1;

        IF EXISTS (SELECT 1 FROM dbo.ENVIO WITH (UPDLOCK, HOLDLOCK) WHERE id_pedido = @id_pedido)
            THROW 52009, N'El pedido ya tiene un envío asignado.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.TRANSPORTISTA WHERE id_transportista = @id_transportista)
            THROW 52009, N'Selecciona un transportista disponible.', 1;

        DECLARE @nuevo_envio int;
        SELECT @nuevo_envio = COALESCE(MAX(id_envio), 0) + 1 FROM dbo.ENVIO WITH (UPDLOCK, HOLDLOCK);

        UPDATE dbo.PEDIDO SET estado = N'listo' WHERE id_pedido = @id_pedido;
        INSERT dbo.ENVIO (id_envio, id_pedido, id_transportista, estado, fecha_entrega_estimada)
        VALUES (@nuevo_envio, @id_pedido, @id_transportista, N'preparado', @fecha_estimada);

        -- La preparación crea el envío. El trigger original audita cambios posteriores.
        INSERT dbo.ENVIO_AUDITORIA (id_envio, estado_anterior, estado_nuevo, fecha_cambio_utc, usuario_sql)
        VALUES (@nuevo_envio, N'sin_estado', N'preparado', SYSUTCDATETIME(), ORIGINAL_LOGIN());

        COMMIT TRANSACTION;
        SET @id_envio = @nuevo_envio;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
