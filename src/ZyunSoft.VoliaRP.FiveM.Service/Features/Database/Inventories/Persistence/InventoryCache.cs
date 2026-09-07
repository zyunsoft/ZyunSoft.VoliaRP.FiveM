using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Enums.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Common.Identifiers.Inventory;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Persistence.Models;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Inventories.Persistence;

/// <summary>
/// Redis-кеш агрегатів інвентарів.
/// </summary>
internal sealed class InventoryCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<InventoryModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "inventories:v1:";

	internal Task<InventoryModel?> FindByIdAsync(
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeIdKey(id), cancellationToken);
	}

	internal Task StoreAsync(
		Inventory inventory,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(inventory);
		return StoreModelAsync(InventoryModel.FromDomain(inventory), cancellationToken: cancellationToken);
	}

	internal Task<bool> RemoveAsync(
		InventoryId id,
		CancellationToken cancellationToken = default)
	{
		return RemoveModelAsync(ComposeIdKey(id), cancellationToken);
	}

	private string ComposeIdKey(InventoryId id)
	{
		return ComposeKey(KeyPrefix)
			+ ((short)id.OwnerType).ToString(CultureInfo.InvariantCulture)
			+ ":"
			+ id.OwnerId.ToString(CultureInfo.InvariantCulture)
			+ ":"
			+ ((short)id.Type).ToString(CultureInfo.InvariantCulture);
	}

	protected override string GetModelKey(InventoryModel model)
	{
		return ComposeIdKey(new InventoryId(
			(InventoryOwnerType)model.Inventory.OwnerType,
			model.Inventory.OwnerId,
			(InventoryType)model.Inventory.Type));
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}
}
