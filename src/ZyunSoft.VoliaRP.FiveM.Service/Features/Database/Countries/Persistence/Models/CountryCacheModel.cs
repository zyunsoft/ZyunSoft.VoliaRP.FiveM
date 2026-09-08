namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Persistence.Models;

/// <summary>
/// Кешований результат пошуку країни.
/// </summary>
internal sealed class CountryCacheModel : CountryModel
{
	public required bool IsFound { get; init; }
}
