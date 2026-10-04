using System.Globalization;
using System.Text.Json;

using Microsoft.Extensions.Options;

using StackExchange.Redis;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Cache.Redis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Persistence;

/// <summary>
/// Redis-кеш персонажів за складеним ключем «користувач + позиція».
/// </summary>
internal sealed class CharacterCache(
	IConnectionMultiplexer connectionMultiplexer,
	JsonSerializerOptions jsonSerializerOptions,
	IOptions<CacheOptions> cacheOptions)
	: RedisCache<CharacterModel>(connectionMultiplexer, jsonSerializerOptions, cacheOptions)
{
	private const string KeyPrefix = "characters:v6:slot:";

	internal Task<CharacterModel?> FindAsync(
		long userId,
		short slot,
		CancellationToken cancellationToken = default)
	{
		return GetAsync(ComposeCharacterKey(userId, slot), cancellationToken);
	}

	internal Task StoreAsync(
		CharacterModel model,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(model);
		return StoreModelAsync(model, cancellationToken: cancellationToken);
	}

	protected override string GetModelKey(CharacterModel model)
	{
		ArgumentNullException.ThrowIfNull(model);
		return ComposeCharacterKey(model.UserId, model.Slot);
	}

	protected override string GetModelKeyPrefix()
	{
		return KeyPrefix;
	}

	private string ComposeCharacterKey(long userId, short slot)
	{
		return ComposeKey(
			$"{KeyPrefix}{userId.ToString(CultureInfo.InvariantCulture)}:{slot.ToString(CultureInfo.InvariantCulture)}");
	}
}
