# Posta · Base de Datos I

Prototipo web local de la Entrega 4 del proyecto de comercio electrónico. El navegador llama a un backend ASP.NET Core 10, que se conecta a SQL Server con autenticación integrada de Windows. El backend accede a la base exclusivamente mediante procedimientos almacenados con parámetros tipados.

## Ejecutar en Windows

Requisitos: SDK de .NET 10, SQL Server 2022 o posterior con LocalDB, y `sqlcmd` disponible en PowerShell. Ejecuta la web con la cuenta de Windows que tiene acceso a `(localdb)\MSSQLLocalDB`. [Microsoft Learn sobre LocalDB](https://learn.microsoft.com/en-us/sql/connect/ado-net/sql/sqlclient-support-localdb?view=sql-server-ver16)

Desde la carpeta del repositorio, prepara la base de demostración una sola vez y arranca la web.

```powershell
.\scripts\Preparar-Demo.ps1
dotnet run
```

Abre [Posta en el navegador](http://127.0.0.1:5080). Si `BD1_Web` ya existe y está preparada, ejecuta solo `dotnet run`. Usa Ctrl+C para detener la aplicación.

El script ejecuta los cuatro SQL de la Entrega 4 incluidos en `scripts/entrega4`, instala los SP de Posta y carga los datos ficticios adicionales. Puedes indicar otra copia de los SQL mediante `-Entregables 'C:\ruta\Entrega_4_Gonzales_Pascual'`. El script crea una base nueva y se detiene si el nombre ya existe. Para una copia adicional, pasa `-Base BD1_Web_Pruebas`.

Si ya creaste `BD1_Web` con una versión anterior, actualiza los procedimientos, carga los datos de Posta y reinicia la aplicación.

```powershell
sqlcmd -S '(localdb)\MSSQLLocalDB' -E -d BD1_Web -b -f 65001 -i '.\scripts\04_Procedimientos_Web.sql'
sqlcmd -S '(localdb)\MSSQLLocalDB' -E -d BD1_Web -b -f 65001 -i '.\scripts\05_Datos_Demo_Posta.sql'
sqlcmd -S '(localdb)\MSSQLLocalDB' -E -d BD1_Web -b -f 65001 -i '.\scripts\06_Horas_Demo_Posta.sql'
```

Puedes volver a ejecutar los scripts. La carga agrega una sola vez 8 clientes, 12 productos, 36 pedidos, 108 líneas y 18 envíos. El script de horas separa los cambios de la carga ficticia y completa las preparaciones faltantes. SQL Server identifica las fechas de ejemplo con `fecha_simulada = 1` en `dbo.ENVIO_AUDITORIA`. El script solo se aplica a copias de demostración.

## Elegir otra base local

La conexión predeterminada apunta a `BD1_Web`. Para cambiarla durante una sesión de PowerShell, configura la variable antes de arrancar la web.

```powershell
$env:ConnectionStrings__Bd1 = 'Server=(localdb)\MSSQLLocalDB;Database=BD1_Web_Pruebas;Integrated Security=True;Encrypt=True;TrustServerCertificate=True;Connect Timeout=7'
dotnet run
```

También puedes usar un `appsettings.Local.json` en la raíz con la clave `ConnectionStrings:Bd1`. Git ignora ese archivo. Para usar una `BD1` existente, aplica `01_Auditoria_Envio.sql` y `02_Procedimientos.sql` de la Entrega 4 si faltan sus objetos. Luego instala `04_Procedimientos_Web.sql` en esa misma base y configura el nombre de la base en la conexión.

## Procedimientos que llama la web

| Procedimiento | Operación |
| --- | --- |
| `dbo.usp_ConsultarPanelWeb` | Devuelve el catálogo, los 100 pedidos recientes, la cola, los transportistas, los indicadores y los últimos 50 cambios de estado. |
| `dbo.usp_RegistrarPedido` | Registra el pedido y sus líneas en una transacción. Devuelve el ID del pedido. |
| `dbo.usp_ConsultarTotalPedido` | Recibe el ID del pedido y devuelve su total desde `dbo.vw_TotalPedido`. |
| `dbo.usp_ConsultarDetallePedido` | Devuelve la cabecera, las líneas y los datos del envío de un pedido. |
| `dbo.usp_PrepararEnvioWeb` | Marca el pedido como listo, crea el envío preparado y registra su fecha y hora UTC en auditoría en una sola transacción. |
| `dbo.usp_ConfirmarDespacho` | Confirma el despacho y devuelve la fecha aplicada. El trigger registra el cambio de estado. |

## Flujo de sustentación

1. En **Pedidos**, elige un cliente y agrega dos líneas. Prueba 2 unidades a S/ 25.00 y 1 unidad a S/ 40.00. El formulario muestra el ID devuelto por `dbo.usp_RegistrarPedido` y el total de S/ 90.00 devuelto por `dbo.usp_ConsultarTotalPedido`.
2. En el registro de **Pedidos**, abre el detalle del pedido nuevo. Para preparar el envío, asigna un transportista y una fecha estimada cuando el pedido esté listo físicamente.
3. En **Despachos**, localiza el envío preparado. El formulario indica el intervalo de fechas válido y propone una fecha dentro de ese rango. Confirma el despacho mediante `dbo.usp_ConfirmarDespacho`.
4. En **Auditoría**, busca el número de envío y comprueba el cambio de `preparado` a `despachado` con su fecha UTC. El trigger `dbo.trg_ENVIO_AuditarEstado` registra el evento y el usuario SQL en la misma transacción del despacho. El usuario SQL se consulta directamente en la base. El envío confirmado sale de la cola.

Para demostrar el rollback con los datos ficticios, consulta primero los conteos de `dbo.PEDIDO` y `dbo.DETALLE_PEDIDO` en SSMS. Envía una solicitud con una línea válida y otra con un producto inexistente, como en este ejemplo para una copia recién preparada.

```powershell
$body = @'
{
  "idCliente": 1,
  "fechaPedido": "2026-11-20",
  "lineas": [
    { "idProducto": 1, "cantidad": 2, "precioUnitario": 25.00 },
    { "idProducto": 2147483647, "cantidad": 1, "precioUnitario": 40.00 }
  ]
}
'@
try {
    Invoke-RestMethod http://127.0.0.1:5080/api/pedidos -Method Post -ContentType 'application/json' -Body $body
}
catch {
    $_.ErrorDetails.Message
}
```

El procedimiento devuelve un error de clave foránea y la API responde HTTP 409. Consulta de nuevo los conteos durante la prueba sin otras escrituras. Ambos deben coincidir con sus valores anteriores.
