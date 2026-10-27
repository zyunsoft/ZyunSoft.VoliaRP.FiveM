using System.Text.Json;

using Npgsql;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data.Operations;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Persistence;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Database.PostgreSql;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence;

/// <summary>
/// PostgreSQL persistence для користувачів.
/// </summary>
internal sealed class UserPersistence(
	NpgsqlDataSource dataSource,
	JsonSerializerOptions serializerOptions,
	UserCache userCache,
	ICharacterRepository characterRepository,
	PostgreSqlTransaction postgreSqlTransaction)
	: InventoryPersistenceBase(dataSource, postgreSqlTransaction), IUserRepository
{
	private const string SelectFields = """
		inventory_id AS UserId,
		fivem AS FiveM,
		license AS License,
		discord AS Discord,
		settings::text AS SettingsJson,
		created_at AS CreatedAt,
		updated_at AS UpdatedAt
		""";

	private const string SelectByIdSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE inventory_id = @Id;
		""";

	private const string SelectByLicenseSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE license = @License;
		""";

	private const string SelectByAnyIdentifierSql = $"""
		SELECT {SelectFields}
		FROM users
		WHERE (@FiveM IS NOT NULL AND fivem = @FiveM)
			OR (@License IS NOT NULL AND license = @License)
			OR (@Discord IS NOT NULL AND discord = @Discord);
		""";

	private const string InsertSql = """
		INSERT INTO users (
			inventory_id,
			fivem,
			license,
			discord,
			settings,
			created_at,
			updated_at
		)
		VALUES (
			@InventoryId,
			@FiveM,
			@License,
			@Discord,
			CAST(@SettingsJson AS jsonb),
			@CreatedAt,
			@UpdatedAt
		)
		RETURNING inventory_id;
		""";

	private const string UpdateSql = """
		UPDATE users
		SET
			fivem = @FiveM,
			license = @License,
			discord = @Discord,
			updated_at = @UpdatedAt
		WHERE inventory_id = @UserId
		RETURNING inventory_id;
		""";

	private const string DeleteSql = """
		DELETE FROM users
		WHERE inventory_id = @Id;
		""";

	private const string UpdateSettingSql = """
		UPDATE users
		SET
			settings = jsonb_set(
				COALESCE(settings, '{}'::jsonb),
				ARRAY[@SettingName]::text[],
				CAST(@ValueJson AS jsonb),
				true),
			updated_at = @UpdatedAt
		WHERE inventory_id = @UserId
			AND (CAST(@ExpectedValueJson AS text) IS NULL
				OR COALESCE(settings -> @SettingName, 'null'::jsonb) = CAST(@ExpectedValueJson AS jsonb)
				OR COALESCE(settings -> @SettingName, 'null'::jsonb) = CAST(@ValueJson AS jsonb))
		RETURNING settings::text;
		""";

	private const string DeleteInventoryRootSql = """
		DELETE FROM inventory_items
		WHERE id = @Id;
		""";

	public async Task<User?> FindByIdAsync(
		Guid id,
		CancellationToken cancellationToken = default)
	{
		UserModel? cachedModel = await userCache.FindByIdAsync(id, cancellationToken);
		return cachedModel is not null
			? await RestoreUserAsync(cachedModel, cancellationToken)
			: await FindAndCacheAsync(SelectByIdSql, new { Id = id }, cancellationToken);
	}

	public Task<User?> FindByLicenseAsync(
		string license,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(license);

		return FindAndCacheAsync(
			SelectByLicenseSql,
			new { License = license },
			cancellationToken);
	}

	public async Task<IReadOnlyList<User>> FindByAnyIdentifierAsync(
		string? fivem,
		string license,
		string? discord,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(license);

		IReadOnlyList<UserModel> models = await QueryManyAsync<UserModel>(
			SelectByAnyIdentifierSql,
			new
			{
				FiveM = fivem,
				License = license,
				Discord = discord
			},
			cancellationToken);

		foreach (UserModel model in models)
		{
			RestoreSettings(model);
			await userCache.StoreAsync(model, cancellationToken);
		}

		List<User> users = new(models.Count);
		foreach (UserModel model in models)
		{
			users.Add(await RestoreUserAsync(model, cancellationToken));
		}

		return users;
	}

	public Task<User> CreateAsync(
		UserData data,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(data);

		return ExecuteInTransactionAsync(
			(_, _, transactionCancellationToken) => CreateInTransactionAsync(data, transactionCancellationToken),
			cancellationToken);
	}

	public Task SaveAsync(
		User user,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);
		UserModel model = UserModel.FromDomain(user);

		return ExecuteInTransactionAsync(async (_, _, transactionCancellationToken) =>
		{
			try
			{
				_ = await QuerySingleAsync<Guid>(
					UpdateSql,
					model,
					transactionCancellationToken);
			}
			catch (PostgresException exception) when (
				exception.SqlState == PostgresErrorCodes.UniqueViolation
				&& exception.ConstraintName is "ux_users_fivem" or "ux_users_license" or "ux_users_discord")
			{
				throw new UserIdentifierAlreadyAssignedException();
			}

			UnitOfWork.RegisterPostCommit(() => userCache.RemoveByIdAsync(user.Id, CancellationToken.None));
		}, cancellationToken);
	}

	public async Task<Dictionary<string, JsonElement>?> UpdateSettingAsync(
		Guid userId,
		SettingName settingName,
		string valueJson,
		DateTimeOffset now,
		string? expectedValueJson = null,
		CancellationToken cancellationToken = default)
	{
		if (userId == Guid.Empty)
		{
			throw new ArgumentException("Ідентифікатор користувача не може бути порожнім.", nameof(userId));
		}

		ArgumentNullException.ThrowIfNull(settingName);
		ArgumentNullException.ThrowIfNull(valueJson);

		var settingsJson = await QuerySingleOrDefaultAsync<string>(
			UpdateSettingSql,
			new
			{
				UserId = userId,
				SettingName = settingName.Value,
				ValueJson = valueJson,
				ExpectedValueJson = expectedValueJson,
				UpdatedAt = now
			},
			cancellationToken);

		if (settingsJson is null)
		{
			return null;
		}

		_ = await userCache.RemoveByIdAsync(userId, cancellationToken);
		return JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(settingsJson, serializerOptions)
			?? new Dictionary<string, JsonElement>(StringComparer.Ordinal);
	}

	public Task SaveInventoryAsync(
		User user,
		IReadOnlyCollection<Inventory> changedInventories,
		InventoryOperationContext context,
		IReadOnlyCollection<InventoryOperationItemChange> changes,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);
		ArgumentNullException.ThrowIfNull(changedInventories);
		ArgumentNullException.ThrowIfNull(changes);
		if (changedInventories.Any(inventory => inventory.RootInventory.Id != user.Id))
		{
			throw new ArgumentException(
				"Зберігати через репозиторій користувача можна лише його дерево інвентаря.",
				nameof(changedInventories));
		}

		return ExecuteInTransactionAsync(
			(_, _, transactionCancellationToken) => SaveInventoriesAndOperationAsync(
				changedInventories,
				context,
				changes,
				transactionCancellationToken),
			cancellationToken);
	}

	public Task DeleteAsync(
		Guid id,
		CancellationToken cancellationToken = default)
	{
		return ExecuteInTransactionAsync(async (_, _, transactionCancellationToken) =>
		{
			await DeleteInventoryTreeItemsAsync(id, transactionCancellationToken);

			_ = await ExecuteAsync(
				DeleteSql,
				new { Id = id },
				transactionCancellationToken);
			_ = await ExecuteAsync(
				DeleteInventoryRootSql,
				new { Id = id },
				transactionCancellationToken);

			UnitOfWork.RegisterPostCommit(() => userCache.RemoveByIdAsync(id, CancellationToken.None));
		}, cancellationToken);
	}

	private async Task<User> CreateInTransactionAsync(
		UserData data,
		CancellationToken cancellationToken)
	{
		User user = new(data);
		await SaveInventoryAsync(user, cancellationToken);
		var parameters = new
		{
			InventoryId = user.Id,
			data.FiveM,
			data.License,
			data.Discord,
			SettingsJson = JsonSerializer.Serialize(user.Settings, serializerOptions),
			data.CreatedAt,
			data.UpdatedAt
		};

		try
		{
			_ = await QuerySingleAsync<Guid>(
				InsertSql,
				parameters,
				cancellationToken);
		}
		catch (PostgresException exception) when (
			exception.SqlState == PostgresErrorCodes.UniqueViolation
			&& exception.ConstraintName is "ux_users_fivem" or "ux_users_license" or "ux_users_discord")
		{
			throw new UserIdentifierAlreadyAssignedException();
		}

		UserModel savedModel = UserModel.FromDomain(user);
		UnitOfWork.RegisterPostCommit(() => userCache.StoreAsync(savedModel, CancellationToken.None));
		return user;
	}

	private async Task<User?> FindAndCacheAsync(
		string sql,
		object parameters,
		CancellationToken cancellationToken)
	{
		UserModel? model = await QuerySingleOrDefaultAsync<UserModel>(
			sql,
			parameters,
			cancellationToken);

		if (model is null)
		{
			return null;
		}

		RestoreSettings(model);
		await userCache.StoreAsync(model, cancellationToken);
		return await RestoreUserAsync(model, cancellationToken);
	}

	private void RestoreSettings(UserModel model)
	{
		model.Settings = string.IsNullOrWhiteSpace(model.SettingsJson)
			? new Dictionary<string, JsonElement>(StringComparer.Ordinal)
			: JsonSerializer.Deserialize<Dictionary<string, JsonElement>>(model.SettingsJson, serializerOptions)
				?? new Dictionary<string, JsonElement>(StringComparer.Ordinal);
		model.SettingsJson = null;
	}

	private async Task<User> RestoreUserAsync(
		UserModel model,
		CancellationToken cancellationToken)
	{
		User user = model.ToDomain();
		await LoadInventoryTreeAsync(user, async (itemId, _, token) =>
			await characterRepository.FindByIdAsync(itemId, token)
				?? throw new InvalidOperationException($"Персонаж-предмет {itemId} не знайдений."),
			cancellationToken);
		return user;
	}
}
