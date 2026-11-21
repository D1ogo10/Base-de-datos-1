-- Entrega 4 | Auditoría de cambios de estado de envío.
USE [BD1];
GO
IF OBJECT_ID(N'dbo.ENVIO_AUDITORIA', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ENVIO_AUDITORIA (
        id_auditoria bigint IDENTITY(1,1) NOT NULL,
        id_envio int NOT NULL,
        estado_anterior nvarchar(20) NOT NULL,
        estado_nuevo nvarchar(20) NOT NULL,
        fecha_cambio_utc datetime2(3) NOT NULL,
        usuario_sql sysname NOT NULL,
        CONSTRAINT PK_ENVIO_AUDITORIA PRIMARY KEY (id_auditoria),
        CONSTRAINT CK_ENVIO_AUDITORIA_Cambio
            CHECK (estado_anterior <> estado_nuevo)
    );
    -- Sin FK a ENVIO para conservar el historial si se retira el envío.
    CREATE INDEX IX_ENVIO_AUDITORIA_Envio
        ON dbo.ENVIO_AUDITORIA(id_envio, id_auditoria);
END;
GO

CREATE OR ALTER TRIGGER dbo.trg_ENVIO_AuditarEstado
ON dbo.ENVIO
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- El identificador es estable. Se registran solo cambios de estado.
    INSERT dbo.ENVIO_AUDITORIA
        (id_envio, estado_anterior, estado_nuevo, fecha_cambio_utc, usuario_sql)
    SELECT i.id_envio, d.estado, i.estado, SYSUTCDATETIME(), ORIGINAL_LOGIN()
    FROM inserted AS i
    INNER JOIN deleted AS d ON d.id_envio = i.id_envio
    WHERE d.estado <> i.estado;
END;
GO
