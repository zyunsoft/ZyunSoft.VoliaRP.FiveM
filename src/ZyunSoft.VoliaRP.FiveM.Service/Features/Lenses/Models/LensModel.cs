using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Lenses.Models;

/// <summary>Предмет лінзи з кодом каталогу та кольором очей.</summary>
public sealed record LensModel : InventoryItemModel
{
	public string Code { get; init; } = string.Empty;

	public short EyeColorCode { get; init; }

	public long ExpiresAtUnixMilliseconds { get; init; }

	internal static LensModel FromDomain(Lens lens)
	{
		ArgumentNullException.ThrowIfNull(lens);

		return new LensModel
		{
			Code = lens.Code.Value,
			EyeColorCode = lens.EyeColor.Value,
			ExpiresAtUnixMilliseconds = lens.ExpiresAt.ToUnixTimeMilliseconds()
		};
	}
}
