using Dapper;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Data.Content.Persistence;

/// <summary>
/// Зберігає розміщення предметів у конкретному інвентарі.
/// </summary>
internal sealed class InventoryContentStore(
	NpgsqlDataSource dataSource,
	PostgreSqlTransaction postgreSqlTransaction)
{
	private const string SelectSql = """
		SELECT
			item_instance_id AS ItemInstanceId,
			slot_index AS SlotIndex,
			created_at AS CreatedAt,
			updated_at AS UpdatedAt
		FROM inventory_contents
		WHERE owner_type = @OwnerType
			AND owner_id = @OwnerId
			AND inventory_type = @Type
		ORDER BY slot_index;
		""";

	internal async Task<IReadOnlyList<InventoryContentModel>> FindAsync(
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		if (postgreSqlTransaction.Connection is { } transactionConnection)
		{
			return await FindAsyncInConnection(
				transactionConnection,
				postgreSqlTransaction.Transaction,
				id,
				cancellationToken);
		}

		await using NpgsqlConnection connection = await dataSource.OpenConnectionAsync(cancellationToken);
		return await FindAsyncInConnection(connection, null, id, cancellationToken);
	}

	private static async Task<IReadOnlyList<InventoryContentModel>> FindAsyncInConnection(
		NpgsqlConnection connection,
		NpgsqlTransaction? transaction,
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(connection);

		return [.. await connection.QueryAsync<InventoryContentModel>(new CommandDefinition(
			SelectSql,
			CreateInventoryParameters(id),
			transaction,
			cancellationToken: cancellationToken))];
	}

	internal async Task UpdateAsync(
		InventoryId id,
		IReadOnlyList<InventoryContentModel> contents,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(contents);

		NpgsqlConnection connection = postgreSqlTransaction.Connection
			?? throw new InvalidOperationException("Оновлення вмісту інвентаря має виконуватися в PostgreSQL-транзакції.");
		NpgsqlTransaction transaction = postgreSqlTransaction.Transaction
			?? throw new InvalidOperationException("Оновлення вмісту інвентаря має виконуватися в PostgreSQL-транзакції.");

		IReadOnlyList<InventoryContentModel> currentContents = await FindAsyncInConnection(
			connection,
			transaction,
			id,
			cancellationToken);
		Dictionary<int, InventoryContentModel> currentBySlot = currentContents.ToDictionary(
			content => content.SlotIndex);
		Dictionary<int, InventoryContentModel> desiredBySlot = contents.ToDictionary(
			content => content.SlotIndex);

		int[] slotsToDelete = [..
			currentContents
				.Where(current =>
					!desiredBySlot.TryGetValue(current.SlotIndex, out InventoryContentModel? desired)
					|| desired is null
					|| !AreEqual(current, desired))
				.Select(content => content.SlotIndex)];
		if (slotsToDelete.Length > 0)
		{
			DynamicParameters deleteParameters = new();
			deleteParameters.Add("OwnerType", (short)id.OwnerType);
			deleteParameters.Add("OwnerId", id.OwnerId);
			deleteParameters.Add("Type", (short)id.Type);
			var slotParameters = string.Join(", ", slotsToDelete.Select((_, index) => $"@SlotIndex{index}"));
			for (var index = 0; index < slotsToDelete.Length; index++)
			{
				deleteParameters.Add($"SlotIndex{index}", slotsToDelete[index]);
			}

			_ = await connection.ExecuteAsync(new CommandDefinition(
				$"""
					DELETE FROM inventory_contents
					WHERE owner_type = @OwnerType
						AND owner_id = @OwnerId
						AND inventory_type = @Type
						AND slot_index IN ({slotParameters});
					""",
				deleteParameters,
				transaction,
				cancellationToken: cancellationToken));
		}

		IReadOnlyList<InventoryContentModel> changedContents = [..
			contents.Where(content =>
				!currentBySlot.TryGetValue(content.SlotIndex, out InventoryContentModel? current)
				|| current is null
				|| !AreEqual(current, content))];
		if (changedContents.Count > 0)
		{
			await InsertAsync(
				connection,
				transaction,
				id,
				changedContents,
				cancellationToken);
		}
	}

	private static async Task InsertAsync(
		NpgsqlConnection connection,
		NpgsqlTransaction transaction,
		InventoryId id,
		IReadOnlyList<InventoryContentModel> contents,
		CancellationToken cancellationToken)
	{
		List<string> values = [];
		DynamicParameters parameters = new();

		for (var index = 0; index < contents.Count; index++)
		{
			InventoryContentModel content = contents[index];
			values.Add($"(@OwnerType{index}, @OwnerId{index}, @Type{index}, @SlotIndex{index}, @ItemInstanceId{index}, @CreatedAt{index}, @UpdatedAt{index})");
			parameters.Add($"OwnerType{index}", (short)id.OwnerType);
			parameters.Add($"OwnerId{index}", id.OwnerId);
			parameters.Add($"Type{index}", (short)id.Type);
			parameters.Add($"SlotIndex{index}", content.SlotIndex);
			parameters.Add($"ItemInstanceId{index}", content.ItemInstanceId);
			parameters.Add($"CreatedAt{index}", content.CreatedAt);
			parameters.Add($"UpdatedAt{index}", content.UpdatedAt);
		}

		var sql = $"""
			INSERT INTO inventory_contents (
				owner_type,
				owner_id,
				inventory_type,
				slot_index,
				item_instance_id,
				created_at,
				updated_at
			)
			VALUES {string.Join(",\n", values)};
			""";

		_ = await connection.ExecuteAsync(new CommandDefinition(
			sql,
			parameters,
			transaction,
			cancellationToken: cancellationToken));
	}

	private static bool AreEqual(
		InventoryContentModel left,
		InventoryContentModel right)
	{
		return left.ItemInstanceId == right.ItemInstanceId
			&& left.SlotIndex == right.SlotIndex
			&& left.CreatedAt == right.CreatedAt
			&& left.UpdatedAt == right.UpdatedAt;
	}

	private static object CreateInventoryParameters(InventoryId id)
	{
		return new
		{
			OwnerType = (short)id.OwnerType,
			id.OwnerId,
			Type = (short)id.Type
		};
	}
}
