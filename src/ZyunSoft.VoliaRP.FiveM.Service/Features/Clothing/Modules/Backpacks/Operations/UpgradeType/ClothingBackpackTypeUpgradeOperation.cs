using ZyunSoft.VoliaRP.FiveM.Service.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Operations.UpgradeType;

/// <summary>Підвищує тип рюкзака на один рівень.</summary>
public sealed class ClothingBackpackTypeUpgradeOperation(
	IClothingBackpackRepository repository,
	IUnitOfWork unitOfWork)
{
	/// <summary>Збільшує місткість рюкзака та зберігає новий тип.</summary>
	public Task ExecuteAsync(
		ClothingBackpack backpack,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(backpack);
		return unitOfWork.ExecuteAsync(async token =>
		{
			backpack.UpgradeType();
			await repository.SaveAsync(backpack, token);
		}, cancellationToken);
	}
}
