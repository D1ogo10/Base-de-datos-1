using Microsoft.Data.SqlClient;

var builder = WebApplication.CreateBuilder(args);
builder.Configuration.AddJsonFile("appsettings.Local.json", optional: true)
    .AddEnvironmentVariables()
    .AddCommandLine(args);
builder.Services.AddSingleton<Bd1Database>();

var app = builder.Build();
app.UseDefaultFiles();
app.UseStaticFiles();
var api = app.MapGroup("/api");
api.AddEndpointFilter(async (context, next) =>
{
    context.HttpContext.Response.Headers.CacheControl = "no-store";
    try
    {
        return await next(context);
    }
    catch (SqlException error) when (error.Number is >= 52002 and <= 52007 or 52009 or 547)
    {
        var message = error.Number == 547
            ? "El cliente o alguno de los productos ya no existe."
            : error.Message;
        return Results.Problem(message, statusCode: StatusCodes.Status409Conflict);
    }
    catch (SqlException error) when (error.Number is 2812 or 52008)
    {
        return Results.Problem("Faltan objetos del prototipo o el trigger está deshabilitado. Revisa la preparación de la base en el README.",
            statusCode: StatusCodes.Status503ServiceUnavailable);
    }
    catch (SqlException error)
    {
        app.Logger.LogError(error, "Error de SQL Server en {Path}", context.HttpContext.Request.Path);
        return Results.Problem("SQL Server no pudo completar la operación. Revisa LocalDB y la base configurada.",
            statusCode: StatusCodes.Status503ServiceUnavailable);
    }
});

api.MapGet("/panel", (Bd1Database db, CancellationToken ct) => db.LeerPanel(ct));

api.MapGet("/pedidos/{id:int:min(1)}", async (int id, Bd1Database db, CancellationToken ct) =>
{
    var pedido = await db.ConsultarPedido(id, ct);
    return pedido is null ? Results.NotFound(new { detail = "El pedido ya no está disponible." }) : Results.Ok(pedido);
});

api.MapPost("/pedidos/{id:int:min(1)}/envio", async (int id, PreparacionEnvio envio, Bd1Database db, CancellationToken ct) =>
{
    if (envio.IdTransportista is not > 0 || envio.FechaEstimada is null)
        return Results.BadRequest(new { detail = "Selecciona el transportista y la fecha estimada." });

    return Results.Ok(await db.PrepararEnvio(id, envio, ct));
});

api.MapPost("/pedidos", async (NuevoPedido pedido, Bd1Database db, CancellationToken ct) =>
{
    if (pedido.IdCliente is not > 0 || pedido.FechaPedido is null)
        return Results.BadRequest(new { detail = "Selecciona el cliente y la fecha del pedido." });
    if (pedido.Lineas is not { Count: > 0 and <= short.MaxValue }
        || pedido.Lineas.Any(linea => linea is null || linea.IdProducto is not > 0
            || linea.Cantidad is not > 0
            || linea.PrecioUnitario is not (>= 0 and <= 9_999_999_999.99m)
            || decimal.Round(linea.PrecioUnitario.Value, 2) != linea.PrecioUnitario.Value))
        return Results.BadRequest(new { detail = "Ingresa productos, cantidades enteras positivas y precios con hasta dos decimales." });
    if (pedido.Lineas.Sum(linea => linea!.Cantidad!.Value * linea.PrecioUnitario!.Value) > 9_999_999_999_999_999.99m)
        return Results.BadRequest(new { detail = "El total supera el máximo admitido por la vista de pedidos." });

    return Results.Ok(await db.RegistrarPedido(pedido, ct));
});

api.MapPost("/despachos", async (ConfirmacionDespacho despacho, Bd1Database db, CancellationToken ct) =>
{
    if (despacho.IdEnvio is not > 0 || despacho.FechaDespacho is null)
        return Results.BadRequest(new { detail = "Selecciona el envío y la fecha de despacho." });

    return Results.Ok(await db.ConfirmarDespacho(despacho, ct));
});

app.Run();
