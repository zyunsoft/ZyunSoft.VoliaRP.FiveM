using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Modules.Items.Data.Definition.Persistence;

/// <summary>
/// Кеш каталожних визначень предметів.
/// </summary>
internal sealed class InventoryItemDefinitionCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<InventoryItemDefinitionModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "inventory:item-definitions:v1:id:";

	internal Task<InventoryItemDefinitionModel?> FindByIdAsync(
		long id,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	internal Task<InventoryItemDefinitionModel?> FindByCodeAsync(
		string code,
		CancellationToken cancellationToken = default)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(code);

		return GetByAliasAsync(
			ComposeCodeKey(code),
			KeyPrefix,
			cancellationToken);
	}

	internal Task StoreAsync(
		InventoryItemDefinitionModel model,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(model);
		return StoreModelAsync(model, cancellationToken: cancellationToken);
	}

	internal Task<bool> RemoveAsync(
		long id,
		CancellationToken cancellationToken = default)
	{
		return RemoveModelAsync(ComposeIdKey(id), cancellationToken);
	}

	protected override string GetModelKey(InventoryItemDefinitionModel model)
	{
		return ComposeIdKey(model.Id);
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	protected override string? GetAliasValue(InventoryItemDefinitionModel model)
	{
		return model.Id.ToString(CultureInfo.InvariantCulture);
	}

	protected override IEnumerable<string> GetAliases(InventoryItemDefinitionModel model)
	{
		return [ComposeCodeKey(model.Code)];
	}

	private string ComposeIdKey(long id)
	{
		return ComposeKey(KeyPrefix) + id.ToString(CultureInfo.InvariantCulture);
	}

	private string ComposeCodeKey(string code)
	{
		return ComposeKey($"inventory:item-definitions:v1:code:{Uri.EscapeDataString(code.Trim())}");
	}
}
