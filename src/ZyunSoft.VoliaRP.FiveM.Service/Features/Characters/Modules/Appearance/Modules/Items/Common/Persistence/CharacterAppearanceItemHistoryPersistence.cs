using System.Text.Json;

using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.OperationHistory.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Items.Common.Persistence;

/// <summary>
/// Зберігає типізовані зміни зовнішності у таблиці фічі персонажів.
/// </summary>
internal sealed class CharacterAppearanceItemHistoryPersistence(
	PostgreSqlTransaction postgreSqlTransaction) : CharacterAppearanceItemHistoryRepository
{
	private const string InsertSql = """
		INSERT INTO character_appearance_item_changes (
			operation_id,
			item_instance_id,
			item_type,
			previous_data,
			current_data,
			created_at
		)
		VALUES (
			@OperationId,
			@ItemInstanceId,
			@ItemType,
			@PreviousData::jsonb,
			@CurrentData::jsonb,
			@CreatedAt
		);
		""";

	public override async Task AppendAsync(
		OperationId operationId,
		CharacterAppearanceItem? previous,
		CharacterAppearanceItem? current,
		CancellationToken cancellationToken = default)
	{
		if (previous is null && current is null)
		{
			throw new ArgumentException("Потрібно вказати попередній або поточний стан предмета.");
		}

		if (previous is not null && current is not null &&
			(previous.Id != current.Id || previous.Data.Definition.Type != current.Data.Definition.Type))
		{
			throw new CharacterAppearanceItemValueInvalidException(nameof(current));
		}

		CharacterAppearanceItem item = current ?? previous!;
		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Журналювання змін зовнішності має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Журналювання змін зовнішності має виконуватися в PostgreSQL-транзакції.");

		_ = await connection.ExecuteAsync(new CommandDefinition(
			InsertSql,
			new
			{
				OperationId = operationId.Value,
				ItemInstanceId = item.Id.Value,
				ItemType = item.Data.Definition.Type.Value,
				PreviousData = Serialize(previous),
				CurrentData = Serialize(current),
				CreatedAt = DateTimeOffset.UtcNow
			},
			transaction,
			cancellationToken: cancellationToken));
	}

	private static string? Serialize(CharacterAppearanceItem? item)
	{
		if (item is null)
		{
			return null;
		}

		var snapshot = item.GetHistorySnapshot();
		return JsonSerializer.Serialize(snapshot, snapshot.GetType());
	}
}
