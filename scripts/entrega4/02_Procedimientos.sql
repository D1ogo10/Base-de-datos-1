-- Entrega 4 | Procedimientos T-SQL.
USE [BD1];
GO

-- Registra una cabecera y sus líneas como una sola unidad.
-- Cada objeto del arreglo incluye nro_linea, id_producto, cantidad y precio_unitario.
CREATE OR ALTER PROCEDURE dbo.usp_RegistrarPedido
    @id_cliente int,
    @fecha_pedido date,
    @detalle_json nvarchar(max),
    @id_pedido int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @id_pedido = NULL;

    IF @@TRANCOUNT <> 0 OR (@@OPTIONS & 2) <> 0
        THROW 52001, N'Ejecute sin transacción abierta ni implícita.', 1;

    SET XACT_ABORT ON;

    DECLARE @nuevo_id int;
    DECLARE @lineas TABLE (
        nro_linea smallint NULL,
        id_producto int NULL,
        cantidad int NULL,
        precio_unitario decimal(12,2) NULL
    );

    BEGIN TRY
        IF @id_cliente IS NULL OR @fecha_pedido IS NULL
            THROW 52002, N'Indique el cliente y la fecha del pedido.', 1;

        IF COALESCE(ISJSON(@detalle_json, ARRAY), 0) <> 1
            THROW 52003, N'Los detalles deben ser un arreglo JSON.', 1;

        INSERT @lineas (nro_linea, id_producto, cantidad, precio_unitario)
        SELECT nro_linea, id_producto, cantidad, precio_unitario
        FROM OPENJSON(@detalle_json)
        WITH (
            nro_linea smallint '$.nro_linea',
            id_producto int '$.id_producto',
            cantidad int '$.cantidad',
            precio_unitario decimal(12,2) '$.precio_unitario'
        );

        IF NOT EXISTS (SELECT 1 FROM @lineas)
            THROW 52004, N'El pedido debe tener al menos una línea.', 1;

        IF EXISTS (
            SELECT 1 FROM @lineas
            WHERE nro_linea IS NULL OR nro_linea <= 0
               OR id_producto IS NULL OR id_producto <= 0
               OR cantidad IS NULL OR cantidad <= 0
               OR precio_unitario IS NULL OR precio_unitario < 0
        )
            THROW 52005, N'Revise número de línea, producto, cantidad y precio.', 1;

        BEGIN TRANSACTION;

        -- Las claves de PEDIDO se asignan manualmente en el esquema.
        -- HOLDLOCK protege el rango hasta el COMMIT y UPDLOCK serializa este cálculo.
        SELECT @nuevo_id = ISNULL(MAX(id_pedido), 0) + 1
        FROM dbo.PEDIDO WITH (UPDLOCK, HOLDLOCK);

        INSERT dbo.PEDIDO (id_pedido, id_cliente, fecha_pedido, estado)
        VALUES (@nuevo_id, @id_cliente, @fecha_pedido, N'registrado');

        -- Las FK y la PK original validan el producto y los números de línea.
        INSERT dbo.DETALLE_PEDIDO
            (id_pedido, nro_linea, id_producto, cantidad, precio_unitario)
        SELECT @nuevo_id, nro_linea, id_producto, cantidad, precio_unitario
        FROM @lineas;

        COMMIT TRANSACTION;
        SET @id_pedido = @nuevo_id;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        SET @id_pedido = NULL;
        THROW;
    END CATCH;
END;
GO

-- Confirma la transición preparado -> despachado y devuelve la fecha aplicada.
CREATE OR ALTER PROCEDURE dbo.usp_ConfirmarDespacho
    @id_envio int,
    @fecha_despacho date,
    @fecha_confirmada date OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @fecha_confirmada = NULL;

    IF @@TRANCOUNT <> 0 OR (@@OPTIONS & 2) <> 0
        THROW 52001, N'Ejecute sin transacción abierta ni implícita.', 1;

    SET XACT_ABORT ON;

    BEGIN TRY
        IF @id_envio IS NULL OR @fecha_despacho IS NULL
            THROW 52006, N'Indique el envío y la fecha del despacho.', 1;

        BEGIN TRANSACTION;

        -- La fecha debe estar entre la fecha del pedido y la estimada de entrega.
        -- La condición de estado evita confirmar dos veces el mismo envío.
        UPDATE e
        SET estado = N'despachado',
            fecha_despacho = @fecha_despacho
        FROM dbo.ENVIO AS e
        INNER JOIN dbo.PEDIDO AS p ON p.id_pedido = e.id_pedido
        WHERE e.id_envio = @id_envio
          AND e.estado = N'preparado'
          AND p.estado = N'listo'
          AND @fecha_despacho BETWEEN p.fecha_pedido AND e.fecha_entrega_estimada;

        IF @@ROWCOUNT <> 1
            THROW 52007, N'El envío no existe o el estado del envío, el pedido o la fecha impiden el despacho.', 1;

        -- El UPDATE y la auditoría del trigger confirman juntos.
        COMMIT TRANSACTION;
        SET @fecha_confirmada = @fecha_despacho;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        SET @fecha_confirmada = NULL;
        THROW;
    END CATCH;
END;
GO
