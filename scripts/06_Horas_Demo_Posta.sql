-- Normaliza exclusivamente fechas ficticias en una copia de demostración de Posta.
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() <> N'BD1_Web' AND DB_NAME() NOT LIKE N'BD1[_]Web[_]%'
    THROW 52103, N'Ejecuta este script en una copia de demostración BD1_Web.', 1;

BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @bloqueo int;
    EXEC @bloqueo = sys.sp_getapplock
        @Resource = N'Posta_Demo_2026', @LockMode = N'Exclusive', @LockTimeout = 10000;
    IF @bloqueo < 0
        THROW 52104, N'No fue posible bloquear las fechas de demostración.', 1;

    IF NOT EXISTS (SELECT 1 FROM sys.extended_properties WHERE class = 0 AND name = N'Posta_Demo_2026')
        THROW 52105, N'Carga primero los datos de demostración de Posta.', 1;

    DECLARE @primer_evento bigint = (
        SELECT TRY_CONVERT(bigint, value) FROM sys.extended_properties
        WHERE class = 0 AND name = N'Posta_Demo_2026_PrimerEvento'
    );
    DECLARE @copia_anterior bit = CASE WHEN @primer_evento IS NULL THEN 1 ELSE 0 END;

    -- Las versiones anteriores no guardaban el inicio del lote. Identificarlo
    -- por el cliente ficticio y las fechas exactas que genera el script 05.
    IF @copia_anterior = 1
        SELECT @primer_evento = MIN(a.id_auditoria)
        FROM dbo.ENVIO_AUDITORIA AS a
        INNER JOIN dbo.ENVIO AS e ON e.id_envio = a.id_envio
        INNER JOIN dbo.PEDIDO AS p ON p.id_pedido = e.id_pedido
        INNER JOIN dbo.PERSONA AS c ON c.id_persona = p.id_cliente
        WHERE c.correo = CONCAT(N'cliente.', c.id_persona, N'@posta.example')
            AND a.estado_anterior = N'preparado' AND a.estado_nuevo = N'despachado'
            AND e.fecha_despacho = DATEADD(day, 1, p.fecha_pedido)
            AND e.fecha_entrega_estimada = DATEADD(day, 4, p.fecha_pedido);

    DECLARE @lote TABLE (
        id_auditoria bigint PRIMARY KEY,
        id_envio int NOT NULL,
        estado_nuevo nvarchar(20) NOT NULL,
        fecha_actual datetime2(3) NOT NULL,
        fecha_demo datetime2(3) NOT NULL
    );
    INSERT @lote
    SELECT a.id_auditoria, a.id_envio, a.estado_nuevo, a.fecha_cambio_utc,
           CASE a.estado_nuevo
               WHEN N'despachado' THEN DATEADD(minute, 840 + e.id_envio % 47, CONVERT(datetime2(3), e.fecha_despacho))
               ELSE DATEADD(minute, 950 + e.id_envio % 43, CONVERT(datetime2(3), DATEADD(day, 2, e.fecha_despacho)))
           END
    FROM dbo.ENVIO_AUDITORIA AS a
    INNER JOIN dbo.ENVIO AS e ON e.id_envio = a.id_envio
    INNER JOIN dbo.PEDIDO AS p ON p.id_pedido = e.id_pedido
    INNER JOIN dbo.PERSONA AS c ON c.id_persona = p.id_cliente
    WHERE a.id_auditoria BETWEEN @primer_evento AND @primer_evento + 11
        AND c.correo = CONCAT(N'cliente.', c.id_persona, N'@posta.example')
        AND e.fecha_despacho = DATEADD(day, 1, p.fecha_pedido)
        AND e.fecha_entrega_estimada = DATEADD(day, 4, p.fecha_pedido)
        AND ((a.estado_anterior = N'preparado' AND a.estado_nuevo = N'despachado')
            OR (a.estado_anterior = N'despachado' AND a.estado_nuevo = N'entregado'));

    IF (SELECT COUNT(*) FROM @lote) = 12
        AND (SELECT COUNT(DISTINCT id_envio) FROM @lote WHERE estado_nuevo = N'despachado') = 8
        AND (SELECT COUNT(DISTINCT id_envio) FROM @lote WHERE estado_nuevo = N'entregado') = 4
        AND NOT EXISTS (
            SELECT 1 FROM @lote AS entrega
            WHERE entrega.estado_nuevo = N'entregado'
                AND NOT EXISTS (
                    SELECT 1 FROM @lote AS despacho
                    WHERE despacho.id_envio = entrega.id_envio AND despacho.estado_nuevo = N'despachado'
                )
        )
        AND (@copia_anterior = 0 OR (SELECT DATEDIFF(second, MIN(fecha_actual), MAX(fecha_actual)) FROM @lote) <= 10)
    BEGIN
        UPDATE a SET fecha_cambio_utc = l.fecha_demo, fecha_simulada = 1
        FROM dbo.ENVIO_AUDITORIA AS a INNER JOIN @lote AS l ON a.id_auditoria = l.id_auditoria
        WHERE a.fecha_simulada = 0;
        IF @copia_anterior = 1
            EXEC sys.sp_addextendedproperty @name = N'Posta_Demo_2026_PrimerEvento', @value = @primer_evento;
    END
    ELSE
        PRINT N'El lote original no coincidió. Se conservaron sus fechas de despacho y entrega.';

    -- Completar solo la preparación ausente, con una hora anterior al primer evento conocido.
    INSERT dbo.ENVIO_AUDITORIA (id_envio, estado_anterior, estado_nuevo, fecha_cambio_utc, usuario_sql, fecha_simulada)
    SELECT e.id_envio, N'sin_estado', N'preparado',
           CASE WHEN horario.propuesto < limite.fecha THEN horario.propuesto
                ELSE DATEADD(minute, -(45 + e.id_envio % 29), limite.fecha) END,
           ORIGINAL_LOGIN(), 1
    FROM dbo.ENVIO AS e
    INNER JOIN dbo.PEDIDO AS p ON p.id_pedido = e.id_pedido
    OUTER APPLY (
        SELECT TOP (1) a.estado_anterior, a.fecha_cambio_utc
        FROM dbo.ENVIO_AUDITORIA AS a WITH (UPDLOCK, HOLDLOCK)
        WHERE a.id_envio = e.id_envio
        ORDER BY a.fecha_cambio_utc, a.id_auditoria
    ) AS primero
    CROSS APPLY (VALUES (COALESCE(primero.fecha_cambio_utc, SYSUTCDATETIME()))) AS limite(fecha)
    CROSS APPLY (VALUES (DATEADD(minute, 765 + e.id_envio % 53, CONVERT(datetime2(3), p.fecha_pedido)))) AS horario(propuesto)
    WHERE primero.estado_anterior = N'preparado'
        OR (primero.estado_anterior IS NULL AND e.estado = N'preparado');

    DECLARE @preparaciones int = @@ROWCOUNT;
    COMMIT TRANSACTION;
    PRINT CONCAT(N'Preparaciones ficticias añadidas: ', @preparaciones, N'.');
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
