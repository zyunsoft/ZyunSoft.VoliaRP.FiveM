using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.CompleteCreation.Outfits;

/// <summary>Спільні з FiveM та UI визначення стартового одягу.</summary>
internal static class StarterOutfitCatalog
{
	private sealed record Catalog(Item[] Items, Outfit[] Outfits);
	internal sealed record Item(string Code, string Slot, int Type, string Model, int Drawable, int Texture, long WeightGrams);
	internal sealed record Outfit(string Code, int Gender, string Label, Dictionary<string, string> Items);
	private static readonly JsonSerializerOptions SerializerOptions = new() { PropertyNameCaseInsensitive = true };
	private static readonly Catalog Definitions = Load();
	private static Catalog Load()
	{
		using Stream stream = typeof(StarterOutfitCatalog).Assembly.GetManifestResourceStream("Volia.StarterOutfits.json")
			?? throw new InvalidOperationException("Не знайдено каталог стартового одягу.");
		return JsonSerializer.Deserialize<Catalog>(stream, SerializerOptions)
			?? throw new InvalidOperationException("Некоректний каталог стартового одягу.");
	}
	internal static Outfit Find(string? code, CharacterGender gender)
	{
		return Definitions.Outfits.SingleOrDefault(item => item.Code == code && item.Gender == (int)gender)
		?? throw new CharacterStarterOutfitInvalidException();
	}

	internal static Item FindItem(string code)
	{
		return Definitions.Items.Single(item => item.Code == code);
	}
}
