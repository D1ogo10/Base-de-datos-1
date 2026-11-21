using System.Data;
using System.Text.Json;
using Microsoft.Data.SqlClient;

sealed class Bd1Database(IConfiguration config, ILogger<Bd1Database> logger)
{
    private readonly string connectionString = config.GetConnectionString("Bd1")
        ?? throw new InvalidOperationException("Configura ConnectionStrings:Bd1.");

    public async Task<object> LeerPanel(CancellationToken ct)
    {
        await using var connection = new SqlConnection(connectionString);
        await connection.OpenAsync(ct);

        using var command = new SqlCommand("dbo.usp_ConsultarPanelWeb", connection)
        {
            CommandType = CommandType.StoredProcedure
        };

        await using var reader = await command.ExecuteReaderAsync(ct);
        var clientes = new List<Opcion>();
        while (await reader.ReadAsync(ct))
            clientes.Add(new Opcion(reader.GetInt32(0), reader.GetString(1)));

        await reader.NextResultAsync(ct);
        var productos = new List<Opcion>();
        while (await reader.ReadAsync(ct))
            productos.Add(new Opcion(reader.GetInt32(0), reader.GetString(1)));

        await reader.NextResultAsync(ct);
        var envios = new List<Envio>();
        while (await reader.ReadAsync(ct))
            envios.Add(new Envio(reader.GetInt32(0), reader.GetInt32(1), reader.GetString(2),
                ReadDate(reader, 3), ReadDate(reader, 4), reader.GetString(5)));

        await reader.NextResultAsync(ct);
        var auditoria = new List<CambioEstado>();
        while (await reader.ReadAsync(ct))
            auditoria.Add(new CambioEstado(reader.GetInt32(0), reader.GetString(1), reader.GetString(2),
                DateTime.SpecifyKind(reader.GetDateTime(3), DateTimeKind.Utc)));

        await reader.NextResultAsync(ct);
        var pedidos = new List<PedidoResumen>();
        while (await reader.ReadAsync(ct))
            pedidos.Add(ReadPedido(reader));

        await reader.NextResultAsync(ct);
        var transportistas = new List<Opcion>();
        while (await reader.ReadAsync(ct))
            transportistas.Add(new Opcion(reader.GetInt32(0), reader.GetString(1)));

        await reader.NextResultAsync(ct);
        await reader.ReadAsync(ct);
        var indicadores = new {
            pedidos = reader.GetInt32(0), registrados = reader.GetInt32(1),
            enPreparacion = reader.GetInt32(2), listos = reader.GetInt32(3), cancelados = reader.GetInt32(4)
        };

        return new { baseDatos = connection.Database, clientes, productos, envios, auditoria, pedidos, transportistas, indicadores };
    }

    public async Task<object?> ConsultarPedido(int id, CancellationToken ct)
    {
        await using var connection = new SqlConnection(connectionString);
        await connection.OpenAsync(ct);
        using var procedure = new SqlCommand("dbo.usp_ConsultarDetallePedido", connection)
        {
            CommandType = CommandType.StoredProcedure
        };
        procedure.Parameters.Add("@id_pedido", SqlDbType.Int).Value = id;

        await using var reader = await procedure.ExecuteReaderAsync(ct);
        if (!await reader.ReadAsync(ct))
            return null;

        var pedido = ReadPedido(reader);
        var transportista = reader.IsDBNull(7) ? null : reader.GetString(7);
        DateOnly? fechaEstimada = reader.IsDBNull(8) ? null : ReadDate(reader, 8);
        DateOnly? fechaDespacho = reader.IsDBNull(9) ? null : ReadDate(reader, 9);
        await reader.NextResultAsync(ct);
        var lineas = new List<LineaDetalle>();
        while (await reader.ReadAsync(ct))
            lineas.Add(new LineaDetalle(reader.GetInt16(0), reader.GetString(1), reader.GetInt32(2), reader.GetDecimal(3)));

        return new { pedido, transportista, fechaEstimada, fechaDespacho, lineas };
    }

    public async Task<object> PrepararEnvio(int idPedido, PreparacionEnvio envio, CancellationToken ct)
    {
        await using var connection = new SqlConnection(connectionString);
        await connection.OpenAsync(ct);
        using var procedure = new SqlCommand("dbo.usp_PrepararEnvioWeb", connection)
        {
            CommandType = CommandType.StoredProcedure
        };
        procedure.Parameters.Add("@id_pedido", SqlDbType.Int).Value = idPedido;
        procedure.Parameters.Add("@id_transportista", SqlDbType.Int).Value = envio.IdTransportista;
        procedure.Parameters.Add("@fecha_estimada", SqlDbType.Date).Value = envio.FechaEstimada;
        var output = procedure.Parameters.Add("@id_envio", SqlDbType.Int);
        output.Direction = ParameterDirection.Output;
        await procedure.ExecuteNonQueryAsync(ct);
        return new { idEnvio = (int)output.Value };
    }

    private static DateOnly ReadDate(SqlDataReader reader, int column) =>
        DateOnly.FromDateTime(reader.GetDateTime(column));

    private static PedidoResumen ReadPedido(SqlDataReader reader) =>
        new(reader.GetInt32(0), reader.GetString(1), ReadDate(reader, 2), reader.GetString(3),
            reader.GetDecimal(4), reader.IsDBNull(5) ? null : reader.GetInt32(5),
            reader.IsDBNull(6) ? null : reader.GetString(6));

    public async Task<object> RegistrarPedido(NuevoPedido pedido, CancellationToken ct)
    {
        await using var connection = new SqlConnection(connectionString);
        await connection.OpenAsync(ct);

        using var procedure = new SqlCommand("dbo.usp_RegistrarPedido", connection);
        procedure.CommandType = CommandType.StoredProcedure;
        procedure.Parameters.Add("@id_cliente", SqlDbType.Int).Value = pedido.IdCliente;
        procedure.Parameters.Add("@fecha_pedido", SqlDbType.Date).Value = pedido.FechaPedido;
        procedure.Parameters.Add("@detalle_json", SqlDbType.NVarChar, -1).Value =
            JsonSerializer.Serialize(pedido.Lineas!.Select((linea, index) => new
            {
                nro_linea = index + 1,
                id_producto = linea!.IdProducto,
                cantidad = linea.Cantidad,
                precio_unitario = linea.PrecioUnitario
            }));
        var output = procedure.Parameters.Add("@id_pedido", SqlDbType.Int);
        output.Direction = ParameterDirection.Output;
        await procedure.ExecuteNonQueryAsync(ct);
        var idPedido = (int)output.Value;

        using var totalProcedure = new SqlCommand("dbo.usp_ConsultarTotalPedido", connection)
        {
            CommandType = CommandType.StoredProcedure
        };
        totalProcedure.Parameters.Add("@id_pedido", SqlDbType.Int).Value = idPedido;
        decimal? total = null;
        try
        {
            total = await totalProcedure.ExecuteScalarAsync(ct) as decimal?;
        }
        catch (SqlException error)
        {
            logger.LogWarning(error, "No se pudo leer el total del pedido registrado {IdPedido}", idPedido);
        }

        return new { idPedido, total };
    }

    public async Task<object> ConfirmarDespacho(ConfirmacionDespacho despacho, CancellationToken ct)
    {
        await using var connection = new SqlConnection(connectionString);
        await connection.OpenAsync(ct);

        using var procedure = new SqlCommand("dbo.usp_ConfirmarDespacho", connection);
        procedure.CommandType = CommandType.StoredProcedure;
        procedure.Parameters.Add("@id_envio", SqlDbType.Int).Value = despacho.IdEnvio;
        procedure.Parameters.Add("@fecha_despacho", SqlDbType.Date).Value = despacho.FechaDespacho;
        var output = procedure.Parameters.Add("@fecha_confirmada", SqlDbType.Date);
        output.Direction = ParameterDirection.Output;
        await procedure.ExecuteNonQueryAsync(ct);
        return new { despacho.IdEnvio, fechaConfirmada = DateOnly.FromDateTime((DateTime)output.Value) };
    }
}

sealed record Opcion(int Id, string Nombre);
sealed record Envio(int Id, int IdPedido, string Transportista, DateOnly FechaPedido, DateOnly FechaEstimada, string Cliente);
sealed record CambioEstado(int IdEnvio, string Anterior, string Nuevo, DateTime FechaUtc);
sealed record PedidoResumen(int Id, string Cliente, DateOnly Fecha, string Estado, decimal Total, int? IdEnvio, string? EstadoEnvio);
sealed record LineaDetalle(short Numero, string Producto, int Cantidad, decimal Precio);
sealed record NuevoPedido(int? IdCliente, DateOnly? FechaPedido, List<LineaPedido?>? Lineas);
sealed record LineaPedido(int? IdProducto, int? Cantidad, decimal? PrecioUnitario);
sealed record ConfirmacionDespacho(int? IdEnvio, DateOnly? FechaDespacho);
sealed record PreparacionEnvio(int? IdTransportista, DateOnly? FechaEstimada);
