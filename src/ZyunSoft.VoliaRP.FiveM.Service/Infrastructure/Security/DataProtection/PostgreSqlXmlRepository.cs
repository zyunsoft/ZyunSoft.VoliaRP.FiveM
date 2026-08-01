using System.Collections.ObjectModel;
using System.Xml.Linq;

using Microsoft.AspNetCore.DataProtection.Repositories;
using Microsoft.Extensions.Logging;

using Npgsql;
using NpgsqlTypes;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Security.DataProtection;

/// <summary>
/// Зберігає ключі ASP.NET Core Data Protection у PostgreSQL.
/// </summary>
internal sealed class PostgreSqlXmlRepository(
	NpgsqlDataSource dataSource,
	ILogger<PostgreSqlXmlRepository> logger) : IXmlRepository
{
	private const string SelectSql = """
		SELECT xml
		FROM data_protection_keys
		ORDER BY id;
		""";

	private const string InsertSql = """
		INSERT INTO data_protection_keys (
			friendly_name,
			xml
		)
		VALUES (
			@friendly_name,
			@xml
		);
		""";

	private static readonly Action<ILogger, int, Exception?> KeysLoaded = LoggerMessage.Define<int>(
		LogLevel.Debug,
		new EventId(1, nameof(KeysLoaded)),
		"Завантажено {Count} ключів Data Protection.");
	private static readonly Action<ILogger, string?, Exception?> KeyStored = LoggerMessage.Define<string?>(
		LogLevel.Information,
		new EventId(2, nameof(KeyStored)),
		"Збережено ключ Data Protection {FriendlyName}.");

	/// <inheritdoc />
	public IReadOnlyCollection<XElement> GetAllElements()
	{
		using NpgsqlCommand command = dataSource.CreateCommand(SelectSql);
		using NpgsqlDataReader reader = command.ExecuteReader();
		List<XElement> result = [];

		while (reader.Read())
		{
			result.Add(XElement.Parse(reader.GetString(0), LoadOptions.PreserveWhitespace));
		}

		KeysLoaded(logger, result.Count, null);

		return new ReadOnlyCollection<XElement>(result);
	}

	/// <inheritdoc />
	public void StoreElement(XElement element, string? friendlyName)
	{
		ArgumentNullException.ThrowIfNull(element);

		using NpgsqlCommand command = dataSource.CreateCommand(InsertSql);
		_ = command.Parameters.AddWithValue("friendly_name", NpgsqlDbType.Text, (object?)friendlyName ?? DBNull.Value);
		_ = command.Parameters.AddWithValue("xml", NpgsqlDbType.Text, element.ToString(SaveOptions.DisableFormatting));
		_ = command.ExecuteNonQuery();

		KeyStored(logger, friendlyName, null);
	}
}
