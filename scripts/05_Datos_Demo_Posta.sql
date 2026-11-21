-- Carga ficticia, una vez por copia de demostración.
SET NOCOUNT ON;
SET XACT_ABORT ON;

IF DB_NAME() <> N'BD1_Web' AND DB_NAME() NOT LIKE N'BD1[_]Web[_]%'
    THROW 52100, N'Ejecuta los datos de Posta en una copia BD1_Web.', 1;

BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @bloqueo int;
    EXEC @bloqueo = sys.sp_getapplock
        @Resource = N'Posta_Demo_2026', @LockMode = N'Exclusive', @LockTimeout = 10000;
    IF @bloqueo < 0
        THROW 52101, N'No fue posible bloquear la carga de demostración.', 1;

    IF EXISTS (SELECT 1 FROM sys.extended_properties WHERE class = 0 AND name = N'Posta_Demo_2026')
    BEGIN
        COMMIT TRANSACTION;
        PRINT N'Los datos de demostración de Posta ya están instalados.';
        RETURN;
    END;

    DECLARE @hoy date = CONVERT(date, SYSDATETIMEOFFSET() AT TIME ZONE 'SA Pacific Standard Time');
    DECLARE @persona int, @producto int, @pedido int, @envio int;
    SELECT @persona = COALESCE(MAX(id_persona), 0) FROM dbo.PERSONA WITH (UPDLOCK, HOLDLOCK);
    SELECT @producto = COALESCE(MAX(id_producto), 0) FROM dbo.PRODUCTO WITH (UPDLOCK, HOLDLOCK);
    SELECT @pedido = COALESCE(MAX(id_pedido), 0) FROM dbo.PEDIDO WITH (UPDLOCK, HOLDLOCK);
    SELECT @envio = COALESCE(MAX(id_envio), 0) FROM dbo.ENVIO WITH (UPDLOCK, HOLDLOCK);

    INSERT dbo.PERSONA (id_persona, nombres, apellido_paterno, apellido_materno, correo)
    SELECT @persona + n, nombres, paterno, materno, CONCAT(N'cliente.', @persona + n, N'@posta.example')
    FROM (VALUES
        (1,N'Alba',N'Quiroz',N'Reátegui'), (2,N'Julián',N'Aguilar',N'Vega'),
        (3,N'Emma',N'Figueroa',N'Paz'), (4,N'Mauro',N'Chávez',N'Ponce'),
        (5,N'Isabel',N'Cabrera',N'Torres'), (6,N'Bruno',N'Valdez',N'Ruiz'),
        (7,N'Luciana',N'Campos',N'Dávila'), (8,N'Álex',N'Solís',N'Morán')
    ) AS datos(n, nombres, paterno, materno);

    INSERT dbo.CLIENTE (id_persona, fecha_registro)
    SELECT id_persona, DATEADD(day, -30, @hoy) FROM dbo.PERSONA
    WHERE id_persona BETWEEN @persona + 1 AND @persona + 8;

    INSERT dbo.PRODUCTO (id_producto, nombre, descripcion, alto, ancho, fondo)
    SELECT @producto + n, nombre, descripcion, alto, ancho, fondo
    FROM (VALUES
        (1,N'Power bank 10 000 mAh',N'Batería portátil USB C',3,8,14),
        (2,N'Cable trenzado USB C',N'Cable de carga de dos metros',2,6,10),
        (3,N'Adaptador de viaje',N'Adaptador universal de corriente',6,7,8),
        (4,N'Funda impermeable 14″',N'Funda acolchada para portátil',4,26,36),
        (5,N'Reposamuñecas de gel',N'Soporte ergonómico para teclado',3,8,43),
        (6,N'Audífonos con micrófono',N'Audífonos USB para reuniones',9,16,19),
        (7,N'Mouse vertical',N'Mouse inalámbrico de oficina',7,9,13),
        (8,N'Base plegable de aluminio',N'Base ligera para portátil',4,6,25),
        (9,N'Cargador dual 35 W',N'Adaptador USB de dos puertos',4,5,7),
        (10,N'Lectura SD por USB C',N'Lector compacto de tarjetas',2,3,7),
        (11,N'Kit de limpieza de pantalla',N'Paño de microfibra y limpiador',5,8,12),
        (12,N'Lámpara de escritorio USB',N'Luz regulable con brazo flexible',5,14,28)
    ) AS datos(n, nombre, descripcion, alto, ancho, fondo);

    DECLARE @ordenes TABLE (
        n int PRIMARY KEY, fecha date NOT NULL, estado nvarchar(20) NOT NULL
    );
    ;WITH digitos AS (SELECT n FROM (VALUES (0),(1),(2),(3),(4),(5)) AS d(n))
    INSERT @ordenes
    SELECT numero.n, DATEADD(day, -(36 - numero.n) / 3, @hoy),
        CASE
            WHEN numero.n <= 18 THEN N'listo'
            WHEN numero.n % 11 = 0 THEN N'cancelado'
            WHEN numero.n % 3 = 0 THEN N'en_preparacion'
            ELSE N'registrado'
        END
    FROM digitos AS decenas CROSS JOIN digitos AS unidades
    CROSS APPLY (VALUES (decenas.n * 6 + unidades.n + 1)) AS numero(n);

    INSERT dbo.PEDIDO (id_pedido, id_cliente, fecha_pedido, estado)
    SELECT @pedido + n, @persona + 1 + (n - 1) % 8, fecha, estado FROM @ordenes;

    INSERT dbo.DETALLE_PEDIDO (id_pedido, nro_linea, id_producto, cantidad, precio_unitario)
    SELECT @pedido + o.n, l.n, @producto + 1 + (o.n * 3 + l.n * 5) % 12,
        1 + (o.n + l.n) % 4, 19.90 + ((o.n * 7 + l.n * 13) % 26) * 5
    FROM @ordenes AS o CROSS JOIN (VALUES (1),(2),(3)) AS l(n);

    DECLARE @transportistas TABLE (n int PRIMARY KEY, id int NOT NULL);
    INSERT @transportistas
    SELECT ROW_NUMBER() OVER (ORDER BY id_transportista), id_transportista FROM dbo.TRANSPORTISTA;
    DECLARE @num_transportistas int = (SELECT COUNT(*) FROM @transportistas);
    IF @num_transportistas = 0
        THROW 52102, N'Carga primero los transportistas de la Entrega 4.', 1;

    INSERT dbo.ENVIO (id_envio, id_pedido, id_transportista, estado, fecha_entrega_estimada)
    SELECT @envio + o.n, @pedido + o.n, t.id, N'preparado',
        CASE WHEN o.n <= 8 THEN DATEADD(day, 4, o.fecha) ELSE DATEADD(day, o.n % 5, @hoy) END
    FROM @ordenes AS o INNER JOIN @transportistas AS t ON t.n = 1 + (o.n - 1) % @num_transportistas
    WHERE o.n <= 18;

    -- Los eventos de demostración pasan por el trigger original.
    UPDATE e
    SET estado = N'despachado', fecha_despacho = DATEADD(day, 1, o.fecha)
    FROM dbo.ENVIO AS e INNER JOIN @ordenes AS o ON e.id_envio = @envio + o.n
    WHERE o.n <= 8;

    UPDATE dbo.ENVIO SET estado = N'entregado'
    WHERE id_envio BETWEEN @envio + 1 AND @envio + 4;

    DECLARE @primer_evento bigint = (
        SELECT MIN(id_auditoria) FROM dbo.ENVIO_AUDITORIA
        WHERE id_envio BETWEEN @envio + 1 AND @envio + 8
    );
    EXEC sys.sp_addextendedproperty @name = N'Posta_Demo_2026_PrimerEvento', @value = @primer_evento;
    EXEC sys.sp_addextendedproperty @name = N'Posta_Demo_2026', @value = N'1';
    COMMIT TRANSACTION;
    PRINT N'Posta: 8 clientes, 12 productos, 36 pedidos, 108 líneas y 18 envíos añadidos.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
