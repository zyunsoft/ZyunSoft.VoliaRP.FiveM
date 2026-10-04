using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common.Collection;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Persistence;

/// <summary>
/// Рядок каталогу зовнішності у форматі persistence-рівня.
/// </summary>
internal sealed class CharacterAppearanceCatalogModel
{
	public long Id { get; init; }
	public short Type { get; init; }
	public string Code { get; init; } = string.Empty;
	public string Name { get; init; } = string.Empty;
	public string CollectionCode { get; init; } = string.Empty;
	public string DataJson { get; init; } = string.Empty;
	public bool IsEnabled { get; init; }

	internal CharacterAppearanceCatalogOption<TDefinition> ToDomain<TDefinition>(
		CharacterAppearanceCatalogType<TDefinition> type,
		JsonSerializerOptions serializerOptions)
		where TDefinition : CharacterAppearanceCatalogOptionDefinition
	{
		ArgumentNullException.ThrowIfNull(type);
		ArgumentNullException.ThrowIfNull(serializerOptions);
		if (Type != type.Value)
		{
			throw new CharacterAppearanceCatalogOptionInvalidException();
		}

		TDefinition definition = JsonSerializer.Deserialize<TDefinition>(DataJson, serializerOptions)
			?? throw new JsonException("Збережене визначення варіанта зовнішності порожнє.");

		return new CharacterAppearanceCatalogOption<TDefinition>(
			type,
			Code,
			Name,
			new CharacterAppearanceCollectionCode(CollectionCode),
			definition,
			IsEnabled);
	}

	internal static CharacterAppearanceCatalogModel FromDomain<TDefinition>(
		CharacterAppearanceCatalogOption<TDefinition> option,
		JsonSerializerOptions serializerOptions)
		where TDefinition : CharacterAppearanceCatalogOptionDefinition
	{
		ArgumentNullException.ThrowIfNull(option);
		ArgumentNullException.ThrowIfNull(serializerOptions);
		return new CharacterAppearanceCatalogModel
		{
			Type = option.Type.Value,
			Code = option.Code,
			Name = option.Name,
			CollectionCode = option.CollectionCode.Value,
			DataJson = JsonSerializer.Serialize(option.Definition, serializerOptions),
			IsEnabled = option.IsEnabled
		};
	}
}
